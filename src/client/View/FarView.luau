--!strict
-- El horizonte: lo que se ve más allá de la zona que tiene cargada cada jugador. El tope lo pone
-- StreamingTargetRadius, pero un móvil con poca memoria puede tener cargado mucho menos, así que aquí
-- no se supone nada: se tantea con rayos qué parte del mapa ha llegado.
--   · Un mar liso que empieza donde se acaba el de verdad y llega hasta la raya del horizonte.
--   · La silueta de cada isla (server/World/FarModel), pieza a pieza, donde aún falta la de verdad.
-- Son pocas piezas, sin sombras ni física: así el mundo parece enorme también en un móvil.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Make = require(script.Parent.Make)

local player = Players.LocalPlayer
local TAU = math.pi * 2

-- Mar lejano: un anillo de planchas finísimas, algo inclinadas para que el canto de dentro quede bajo
-- el agua y no se vea.
local SIDES = 12
local LENGTH = 2048
local THICK = 0.001 -- con más grosor, los cantos (en sombra) asoman como puntitos oscuros
local EDGE, SLOPE = -0.3, 0.003
local WATER = Color3.fromRGB(9, 68, 78) -- casa con el agua de terreno vista desde cubierta y desde lo alto
local INNER_MIN, INNER_MAX, RING_STEP = 128, 960, 64

-- Islas
local SIGHT = 3600 -- más lejos no se enseñan
local REACH = 1250 -- más lejos no puede haber nada cargado: ni se mira
local CHECKS = 40 -- piezas que se revisan de cada isla en cada pasada
local BEAT = 0.1

local FarView = {}

type Piece = { Part: BasePart, Probe: Vector3, Shown: boolean }
type Far = {
	Model: Model,
	Center: Vector3,
	Radius: number,
	Pieces: { Piece },
	Cursor: number,
	Whole: boolean, -- se está viendo entera
}

local far: { Far } = {}
local folder: Folder
local plates: { Part } = {}
local ringAt = Vector3.zero
local inner = INNER_MIN

local sea = RaycastParams.new()
sea.FilterType = Enum.RaycastFilterType.Include
sea.FilterDescendantsInstances = { Workspace.Terrain }
sea.IgnoreWater = false

-- El mapa se carga alrededor del personaje, no de la cámara.
local function focus(): Vector3
	local character = player.Character
	local root = character and character.PrimaryPart
	if root then
		return root.Position
	end
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else Vector3.zero
end

local function flat(offset: Vector3): number
	return Vector3.new(offset.X, 0, offset.Z).Magnitude
end

-- Mar --------------------------------------------------------------------------------------------

local function placeRing()
	local center = CFrame.new(ringAt.X, EDGE + SLOPE * LENGTH / 2, ringAt.Z)
	-- El ancho justo para que las esquinas de fuera se toquen sin asomar.
	local width = 2 * (inner + LENGTH) * math.tan(math.pi / SIDES)
	for index, plate in plates do
		plate.Size = Vector3.new(width, THICK, LENGTH)
		plate.CFrame = center
			* CFrame.Angles(0, index / SIDES * TAU, 0)
			* CFrame.new(0, 0, inner + LENGTH / 2)
			* CFrame.Angles(-SLOPE, 0, 0)
	end
end

local function buildRing()
	for _ = 1, SIDES do
		table.insert(plates, Make.part(folder, Vector3.one, CFrame.identity, WATER))
	end
	placeRing()
end

-- ¿Hay mapa cargado a esa distancia, en todas direcciones?
local function covered(radius: number): boolean
	for index = 0, 7 do
		local angle = index / 8 * TAU
		local above = Vector3.new(ringAt.X + math.cos(angle) * radius, 200, ringAt.Z + math.sin(angle) * radius)
		if not Workspace:Raycast(above, Vector3.new(0, -206, 0), sea) then
			return false
		end
	end
	return true
end

local function stepRing(from: Vector3)
	local before, moved = inner, flat(from - ringAt) > 40
	if moved then
		ringAt = from
	end
	while inner > INNER_MIN and not covered(inner + 48) do
		inner -= RING_STEP
	end
	if inner < INNER_MAX and covered(inner + RING_STEP + 48) then
		inner += RING_STEP
	end
	if moved or inner ~= before then
		placeRing()
	end
end

-- Islas ------------------------------------------------------------------------------------------

local function show(piece: Piece, on: boolean)
	if piece.Shown ~= on then
		piece.Shown = on
		piece.Part.Transparency = if on then 0 else 1
	end
end

local function stepIsland(item: Far, from: Vector3)
	local distance = flat(item.Center - from)
	local visible = distance < SIGHT and player:GetAttribute("InVoyage") == true
	local parent = if visible then folder else nil
	if item.Model.Parent ~= parent then
		item.Model.Parent = parent
	end
	if not visible then
		return
	end
	if distance - item.Radius > REACH then
		if not item.Whole then
			item.Whole = true
			for _, piece in item.Pieces do
				show(piece, true)
			end
		end
		return
	end
	item.Whole = false
	for _ = 1, math.min(CHECKS, #item.Pieces) do
		item.Cursor = item.Cursor % #item.Pieces + 1
		local piece = item.Pieces[item.Cursor]
		local above = Vector3.new(piece.Probe.X, 300, piece.Probe.Z)
		show(piece, Workspace:Raycast(above, Vector3.new(0, -302, 0), SimWorld.solidParams) == nil)
	end
end

local function adopt(source: Instance)
	if not source:IsA("Model") then
		return
	end
	local count = source:GetAttribute("Pieces") :: number
	while #source:GetChildren() < count do
		task.wait(0.1) -- todavía está llegando
	end
	local model = source:Clone()
	local pieces: { Piece } = {}
	for _, part in model:GetChildren() do
		local probe = part:GetAttribute("Probe")
		if part:IsA("BasePart") and typeof(probe) == "Vector3" then
			table.insert(pieces, { Part = part, Probe = probe, Shown = true })
		end
	end
	table.insert(far, {
		Model = model,
		Center = source:GetAttribute("Center") :: Vector3,
		Radius = source:GetAttribute("Radius") :: number,
		Pieces = pieces,
		Cursor = 0,
		Whole = true,
	})
end

function FarView.start()
	folder = Instance.new("Folder")
	folder.Name = "Horizonte"
	folder.Parent = Make.Folder
	buildRing()
	task.spawn(function()
		local library = ReplicatedStorage:WaitForChild("Lejos", math.huge) :: Instance
		library.ChildAdded:Connect(adopt)
		for _, source in library:GetChildren() do
			task.spawn(adopt, source)
		end
	end)
	task.spawn(function()
		while true do
			local from = focus()
			stepRing(from)
			for _, item in far do
				stepIsland(item, from)
			end
			task.wait(BEAT)
		end
	end)
end

return FarView
