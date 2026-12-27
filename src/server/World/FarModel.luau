--!strict
-- Siluetas lejanas. A cada jugador solo se le carga el mapa que tiene cerca (StreamingTargetRadius en
-- default.project.json, para que vaya bien en móvil), así que cada isla tiene un doble baratísimo que
-- el cliente enseña donde todavía no está cargada la de verdad (client/View/FarView).
--
-- Cada pieza lleva el atributo "Probe": un punto con suelo debajo. Si el cliente ya lo tiene cargado,
-- esa pieza sobra.
--
-- Se saca solo del mapa ya construido: el perfil del relieve y las piezas más grandes. No hay que
-- mantenerlo a mano, y sirve igual para las islas hechas en Studio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)

type Stop = RouteConfig.Stop

local COLUMNS, LAYERS = 14, 3 -- el relieve se resume en tres tiras de catorce tramos
local SAMPLES = 5 -- medidas de fondo en cada tira
local LANDMARKS = 46 -- cuántas piezas grandes se copian
local BASE = -5 -- por debajo del agua
local SAND = Color3.fromRGB(178, 160, 124)
local DOWN = Vector3.new(0, -302, 0) -- de 300 studs de alto hasta justo bajo el agua

local FarModel = {}

local function library(): Folder
	local found = ReplicatedStorage:FindFirstChild("Lejos")
	if found then
		return found :: Folder
	end
	local created = Instance.new("Folder")
	created.Name = "Lejos"
	created.Parent = ReplicatedStorage
	return created
end

local function strip(part: BasePart)
	for _, child in part:GetChildren() do
		if not child:IsA("DataModelMesh") then
			child:Destroy()
		end
	end
	for name in part:GetAttributes() do
		part:SetAttribute(name, nil)
	end
	part.Name = "Lejos"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Reflectance = 0
	part.CollisionGroup = "Default"
end

local function block(model: Model, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType, probe: Vector3)
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	strip(part)
	part:SetAttribute("Probe", probe)
	part.Parent = model
end

type Rays = { Ground: RaycastParams, All: RaycastParams }

-- Perfil del relieve en tiras. Devuelve los puntos con suelo que fue encontrando.
local function relief(model: Model, stop: Stop, rays: Rays): { Vector3 }
	local reach = stop.Radius
	local width, depth = reach * 2 / COLUMNS, reach * 2 / LAYERS
	local found: { Vector3 } = {}
	local function measure(x: number, z: number): (number, Color3, Vector3?)
		local origin = stop.Center + Vector3.new(x, 300, z)
		local hit = Workspace:Raycast(origin, DOWN, rays.Ground)
		local natural = hit ~= nil and hit.Position.Y > 1
		if not natural then
			hit = Workspace:Raycast(origin, DOWN, rays.All)
		end
		if not hit or hit.Position.Y <= 1 then
			return BASE, SAND, nil
		end
		table.insert(found, hit.Position)
		local color = if natural
			then Workspace.Terrain:GetMaterialColor(hit.Material)
			else (hit.Instance :: BasePart).Color
		return hit.Position.Y, color, hit.Position
	end

	for layer = 1, LAYERS do
		local middle = -reach + (layer - 0.5) * depth
		local tops: { number }, colors: { Color3 }, probes: { Vector3 } = {}, {}, {}
		for index = 0, COLUMNS do
			local top, color, probe = BASE, SAND, stop.Center
			for sample = 1, SAMPLES do
				local z = middle + ((sample - 0.5) / SAMPLES - 0.5) * depth
				local y, tint, point = measure(-reach + index * width, z)
				if point and y > top then
					top, color, probe = y, tint, point
				end
			end
			-- Un pelín más baja que la real, para quedar escondida dentro cuando esta aparece.
			tops[index + 1] = if top > 1 then top * 0.94 - 1 else BASE
			colors[index + 1] = color
			probes[index + 1] = probe
		end
		for index = 1, COLUMNS do
			local a, b = tops[index], tops[index + 1]
			local low, high = math.min(a, b), math.max(a, b)
			local side = if a > b then index else index + 1 -- el lado alto manda
			local x = -reach + (index - 0.5) * width
			local thick = depth * 0.5
			if low > BASE then
				block(
					model,
					Vector3.new(width, low - BASE, thick),
					CFrame.new(stop.Center + Vector3.new(x, (low + BASE) / 2, middle)),
					colors[side],
					Enum.PartType.Block,
					probes[side]
				)
			end
			if high - low > 0.6 then
				-- La cuña sube hacia su espalda (+Z local): se gira para que mire al lado bajo.
				local downhill = if a > b then Vector3.xAxis else -Vector3.xAxis
				block(
					model,
					Vector3.new(thick, high - low, width),
					CFrame.lookAlong(stop.Center + Vector3.new(x, (low + high) / 2, middle), downhill),
					colors[side],
					Enum.PartType.Wedge,
					probes[side]
				)
			end
		end
	end
	return found
end

-- Lo que abulta de verdad una pieza girada (alto, y el mayor de los otros dos lados).
local function bulk(part: BasePart): (number, number)
	local frame, size = part.CFrame, part.Size
	local right, up, look = frame.RightVector * size.X, frame.UpVector * size.Y, frame.LookVector * size.Z
	local tall = math.abs(right.Y) + math.abs(up.Y) + math.abs(look.Y)
	local wide = math.max(
		math.abs(right.X) + math.abs(up.X) + math.abs(look.X),
		math.abs(right.Z) + math.abs(up.Z) + math.abs(look.Z)
	)
	return tall, wide
end

type Landmark = { Part: BasePart, Score: number }

local function landmarks(model: Model, folder: Instance, rays: Rays, found: { Vector3 })
	local list: { Landmark } = {}
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 0.4 then
			local tall, wide = bulk(part)
			if part.Position.Y + tall / 2 > 14 and tall * wide > 90 then
				table.insert(list, { Part = part, Score = tall * wide })
			end
		end
	end
	table.sort(list, function(a: Landmark, b: Landmark)
		return a.Score > b.Score
	end)
	for index = 1, math.min(#list, LANDMARKS) do
		local part = list[index].Part
		local at = part.Position
		local probe = Vector3.new(at.X, 0, at.Z)
		if not Workspace:Raycast(Vector3.new(at.X, 300, at.Z), DOWN, rays.All) then
			-- Sobresale por encima del mar: vale el suelo más cercano.
			local nearest = math.huge
			for _, point in found do
				local distance = (point - at).Magnitude
				if distance < nearest then
					nearest, probe = distance, point
				end
			end
		end
		local copy = part:Clone()
		strip(copy)
		copy.Transparency = 0
		copy.Material = Enum.Material.SmoothPlastic
		copy:SetAttribute("Probe", probe)
		copy.Parent = model
	end
end

local function rayParams(targets: { Instance }): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = targets
	params.IgnoreWater = true
	return params
end

function FarModel.build(stop: Stop, folder: Instance)
	local rays = { Ground = rayParams({ Workspace.Terrain }), All = rayParams({ Workspace.Terrain, folder }) }
	local model = Instance.new("Model")
	model.Name = stop.Id
	local found = relief(model, stop, rays)
	landmarks(model, folder, rays, found)
	model:SetAttribute("Center", stop.Center)
	model:SetAttribute("Radius", stop.Radius)
	model:SetAttribute("Pieces", #model:GetChildren())
	model.Parent = library()
end

return FarModel
