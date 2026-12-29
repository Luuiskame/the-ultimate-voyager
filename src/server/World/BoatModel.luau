--!strict
-- La Patita Valiente: una barcaza de madera con la cubierta despejada, y a popa el timón, una silla de
-- plástico y la caldera. Un modelo con una raíz invisible (la que mueve BoatSim) y todo lo demás soldado
-- a ella.
--
-- Para usar un modelo de verdad: pon un Model llamado "Barco" en Assets/Barco, con el pivote en el centro
-- del casco (1.4 studs sobre el agua) y la proa hacia -Z. Tu modelo pone todo lo que se ve y se pisa; el
-- juego añade lo que se usa (timón, boca de la caldera, pasarelas, púas, tablones) en las posiciones de BoatConfig. Hijos opcionales:
-- "Timon" (gira), "Tubo" (se aparta al conducir), "Chimenea" (echa humo y también se aparta), "Fuego" (se
-- apaga sin combustible), "HeliceIzquierda" y "HeliceDerecha" (giran) y cualquier "Aguja" (marca el
-- combustible).
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.Kit)

local C = Build.Colors
local rgb = Color3.fromRGB
local A = CFrame.Angles
local QUARTER = math.pi / 2
local UP = Vector3.yAxis
local M = Enum.Material
local Shape = Enum.PartType
local SOFT = { CanCollide = false } :: Build.Options
local PLANK = { Material = M.WoodPlanks } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local RUSTY = { Material = M.CorrodedMetal, CanCollide = false } :: Build.Options

local DECK = BoatConfig.DeckY
local RAIL = DECK + BoatConfig.RailHeight
local KEEL = -3.4 -- hasta donde bajan los costados, bajo el agua
local THICK = 1.6 -- grueso de la borda

local BoatModel = {}

function BoatModel.setupCollisions()
	for _, name in { "Players", "Boat", "Mates" } do
		if not PhysicsService:IsCollisionGroupRegistered(name) then
			PhysicsService:RegisterCollisionGroup(name)
		end
	end
	-- El barco no choca con el mapa (lo frenan sus sensores) y la tripulación no se estorba.
	PhysicsService:CollisionGroupSetCollidable("Boat", "Default", false)
	PhysicsService:CollisionGroupSetCollidable("Boat", "Boat", false)
	PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)
	PhysicsService:CollisionGroupSetCollidable("Players", "Boat", true)
	-- Cada pantalla mete aquí el cuerpo de los demás (client/View/Mates): solo se dibuja, no empuja nada.
	for _, other in { "Default", "Players", "Boat", "Mates" } do
		PhysicsService:CollisionGroupSetCollidable("Mates", other, false)
	end
end

-- Tramo de costado entre dos puntos de la planta. Hay que ir de proa a popa por la derecha y volver por la
-- izquierda: así el grueso siempre queda hacia dentro.
local function side(parent: Instance, from: Vector2, to: Vector2, top: number, index: number)
	local a, b = Vector3.new(from.X, 0, from.Y), Vector3.new(to.X, 0, to.Y)
	local length = (b - a).Magnitude
	-- El X de la pieza va a lo largo: por ahí corre la veta de la madera.
	local frame = CFrame.fromMatrix((a + b) / 2, (b - a).Unit, UP)
	local railed = top > DECK
	-- El remate de la borda sobresale, y quien salta del agua pegado al casco se daría en la cabeza: solo se choca con el
	-- costado, que llega casi hasta arriba del remate.
	local wall = if railed then top + 0.4 else top
	Build.part(
		parent,
		Vector3.new(length, wall - KEEL, THICK),
		frame * CFrame.new(0, (wall + KEEL) / 2, THICK / 2),
		C.Wood:Lerp(C.WoodDark, 0.6),
		PLANK
	)
	if railed then
		Build.part(
			parent,
			Vector3.new(length + 0.5, 0.5, THICK + 0.8),
			frame * CFrame.new(0, top + 0.22 + index % 2 * 0.03, THICK / 2),
			C.Wood:Lerp(C.WoodDark, 0.1),
			{ Material = M.Wood, CanCollide = false, CastShadow = false }
		)
	end
end

-- Esquina achaflanada de la proa: una cuña acostada a cada lado.
local function corner(parent: Instance, front: Vector2, back: Vector2)
	local wide, long = back.X - front.X, back.Y - front.Y
	for _, turn in { -1, 1 } do
		Build.part(
			parent,
			Vector3.new(0.6, wide, long),
			CFrame.new(turn * (front.X + wide / 2 - 0.6), DECK - 0.3, (front.Y + back.Y) / 2) * A(0, 0, -turn * QUARTER),
			C.Plank,
			{ Material = M.WoodPlanks, Shape = Shape.Wedge }
		)
	end
end

local function hull(model: Model)
	local outline = BoatConfig.Outline
	-- La vuelta completa, con la borda abierta a los dos lados para las pasarelas
	local gap = BoatConfig.GangwayHalf
	local loop: { Vector2 } = {}
	for _, point in outline do
		if point == outline[#outline] then
			table.insert(loop, Vector2.new(point.X, -gap))
			table.insert(loop, Vector2.new(point.X, gap))
		end
		table.insert(loop, point)
	end
	for index = #loop, 1, -1 do
		table.insert(loop, Vector2.new(-loop[index].X, loop[index].Y))
	end
	for index, point in loop do
		local after = loop[index % #loop + 1]
		local open = math.abs(point.Y) == gap and math.abs(after.Y) == gap
		side(model, point, after, if open then DECK - 0.05 else RAIL, index)
	end
	-- Cubierta, a tablas de proa a popa
	for index = 1, #outline - 1 do
		local front, back = outline[index], outline[index + 1]
		local long = back.Y - front.Y
		Build.part(
			model,
			Vector3.new(long, 0.6, front.X * 2 - 1.2),
			CFrame.new(0, DECK - 0.3, (front.Y + back.Y) / 2) * A(0, QUARTER, 0),
			C.Plank,
			PLANK
		)
		if back.X > front.X then
			corner(model, front, back)
		end
	end
	-- Fondo, para quien bucee por debajo
	Build.part(model, Vector3.new(42, 2, 102), CFrame.new(0, KEEL + 0.8, 13.5), C.WoodDark, SOFT)
	Build.part(model, Vector3.new(28, 2, 17), CFrame.new(0, KEEL + 0.8, -46), C.WoodDark, SOFT)
	Build.part(model, Vector3.new(0.8, 5, 6), CFrame.new(0, KEEL - 0.4, 67), C.Rust, RUSTY)
	-- Nombre pintado en la popa
	local plate =
		Build.part(model, Vector3.new(26, 3.2, 0.3), CFrame.new(0, 2.6, BoatConfig.Hull.Z / 2 + 0.1), C.WoodDark, TRIM)
	Build.label(plate, Enum.NormalId.Back, string.upper(BoatConfig.Name), C.Cream)
end

-- Hélice oxidada, medio fuera del agua (5 piezas).
local function propeller(parent: Instance, name: string, x: number)
	local model = Build.model(parent, name)
	local center = CFrame.new(x, -1.2, BoatConfig.Hull.Z / 2 + 2.2)
	Build.part(model, Vector3.new(1.8, 1.8, 3), center * A(0, 0, math.pi / 4), C.Rust, RUSTY)
	for index = 0, 3 do
		Build.part(
			model,
			Vector3.new(3.8, 4.4, 0.5),
			center * A(0, 0, index * QUARTER) * CFrame.new(0, 3, 0) * A(0, 0.5, 0),
			C.Rust:Lerp(C.Metal, 0.2 + index % 2 * 0.25),
			RUSTY
		)
	end
end

local function chair(parent: Instance, at: CFrame)
	local plastic = { Material = M.SmoothPlastic, CanCollide = false, CastShadow = false } :: Build.Options
	Build.part(parent, Vector3.new(2.6, 0.3, 2.6), at * CFrame.new(0, 2, 0), C.White, plastic)
	Build.part(parent, Vector3.new(2.5, 2.9, 0.3), at * CFrame.new(0, 3.5, 1.5) * A(0.18, 0, 0), C.White, plastic)
	for _, x in { -1, 1 } do
		Build.part(parent, Vector3.new(0.4, 0.25, 2.5), at * CFrame.new(x * 1.4, 3.1, 0.2), C.White, plastic)
		for _, z in { -1, 1 } do
			local tall = if z < 0 then 3 else 2
			Build.part(
				parent,
				Vector3.new(0.35, tall, 0.35),
				at * CFrame.new(x * 1.3, tall / 2, z * 1.15) * A(z * -0.06, 0, x * 0.05),
				C.White,
				plastic
			)
		end
	end
end

local function helm(parent: Instance)
	local spot = BoatConfig.Helm
	if not parent:FindFirstChild("Timon") then
		local hub = CFrame.new(spot + Vector3.new(0, 4, -2.8))
		Build.part(
			parent,
			Vector3.new(3.4, 5.4, 6),
			CFrame.new(spot + Vector3.new(0, 2.7, -6.4)),
			C.Wood:Lerp(C.WoodDark, 0.5),
			{ Material = M.WoodPlanks, Shape = Shape.Wedge }
		)
		local wheel = Build.model(parent, "Timon")
		local red = rgb(78, 44, 38)
		Build.part(wheel, Vector3.new(1.3, 1.3, 1), hub * A(0, 0, math.pi / 4), C.Rust, RUSTY)
		for index = 0, 3 do
			local spoke = hub * A(0, 0, index / 4 * math.pi)
			Build.part(wheel, Vector3.new(0.4, 7.6, 0.4), spoke, red, TRIM)
		end
		for index = 0, 7 do
			local rim = hub * A(0, 0, (index + 0.5) / 8 * math.pi * 2)
			Build.part(wheel, Vector3.new(2.4, 0.6, 0.65), rim * CFrame.new(0, 2.6, 0), red, TRIM)
		end
		chair(parent, CFrame.new(spot + Vector3.new(0, 0, 3.4)))
	end
	local seat = Build.part(
		parent,
		Vector3.new(4.4, 0.16, 4),
		CFrame.new(spot + Vector3.new(0, 0.08, 0)),
		C.Maroon,
		{ Name = "PuestoTimon", Material = M.Fabric, CanCollide = false }
	)
	local prompt = Build.prompt(seat, "Take the helm", BoatConfig.Name, 9)
	prompt.Name = "TomarTimon"
end

-- Delante de la boca de la caldera: ahí se echan los barriles.
local function hatch(parent: Instance)
	local spot = Build.part(
		parent,
		Vector3.new(5, 5, 1),
		CFrame.new(BoatConfig.FuelTank + Vector3.new(0, 3, 3)),
		C.Iron,
		{ Name = "BocaCaldera", Transparency = 1, CanCollide = false }
	)
	local prompt = Build.prompt(spot, "Add fuel", "Boiler", 12)
	prompt.Name = "EcharCombustible"
	-- Cada cliente lo enseña solo a quien lleva barriles (client/View/DropView).
	prompt.Enabled = true
end

-- Medidor: disco negro con marcas y aguja roja, legible por las dos caras (proa y popa).
local function gauge(parent: Instance, at: CFrame)
	local size = 6
	local disc = Build.part(
		parent,
		Vector3.new(0.5, size, size),
		at * A(0, QUARTER, 0),
		rgb(18, 18, 22),
		{ Name = "Medidor", Shape = Shape.Cylinder, Material = M.SmoothPlastic, CanCollide = false }
	)
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 0
		gui.MaxDistance = 90
		local function mark(name: string, angle: number, reach: number, long: number, color: Color3)
			-- Marco girado sobre el centro del disco: solo se pinta el trozo de fuera.
			local arm = Instance.new("Frame")
			arm.Name = name
			arm.AnchorPoint = Vector2.new(0.5, 0.5)
			arm.Position = UDim2.fromScale(0.5, 0.5)
			arm.Size = UDim2.fromScale(0.035, reach * 2)
			arm.BackgroundTransparency = 1
			arm.Rotation = angle
			local line = Instance.new("Frame")
			line.Size = UDim2.fromScale(1, long / (reach * 2))
			line.BackgroundColor3 = color
			line.BorderSizePixel = 0
			line.Parent = arm
			arm.Parent = gui
		end
		for index = -2, 2 do
			mark("Marca", index * 32, 0.44, 0.09, C.White)
		end
		mark("Aguja", -64, 0.38, 0.38, rgb(214, 48, 44))
		for _, letter in { "E", "F" } do
			local label = Instance.new("TextLabel")
			label.AnchorPoint = Vector2.new(0.5, 0.5)
			label.Position = UDim2.fromScale(if letter == "E" then 0.2 else 0.8, 0.41)
			label.Size = UDim2.fromScale(0.14, 0.14)
			label.BackgroundTransparency = 1
			label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
			label.TextScaled = true
			label.TextColor3 = C.White
			label.Text = letter
			label.Parent = gui
		end
		gui.Parent = disc
	end
end

-- Caldera de piedra con marco oxidado, sobre patas: la boca encendida mira a proa (unas 24 piezas).
local function boiler(parent: Instance)
	local base = CFrame.new(BoatConfig.Boiler)
	local w, h, d = 10, 6.4, 8
	local lift = 1.2
	local rust = C.Rust
	local iron = { Material = M.CorrodedMetal } :: Build.Options
	Build.part(
		parent,
		Vector3.new(w, h, d),
		base * CFrame.new(0, lift + h / 2, 0),
		C.StoneDark:Lerp(C.Slab, 0.4),
		{ Material = M.Cobblestone }
	)
	Build.part(parent, Vector3.new(w + 1.6, 0.7, d + 1.6), base * CFrame.new(0, lift + h + 0.3, 0), rust, iron)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local post = base * CFrame.new(x * (w / 2 - 0.2), 0, z * (d / 2 - 0.2))
			Build.post(parent, 1.2, lift + h, post, rust, iron)
		end
		Build.part(parent, Vector3.new(1, 0.9, d), base * CFrame.new(x * (w / 2 - 0.2), lift + 0.4, 0), rust, RUSTY)
	end
	Build.part(parent, Vector3.new(w, 0.9, 1), base * CFrame.new(0, lift + 0.4, -d / 2 + 0.2), rust, RUSTY)
	-- Boca: marco, fondo encendido y dos barrotes
	local mouth = base * CFrame.new(0, lift + 3.3, -d / 2)
	Build.part(parent, Vector3.new(5.2, 4.2, 0.6), mouth, rust:Lerp(C.Iron, 0.4), RUSTY)
	Build.part(
		parent,
		Vector3.new(4, 3, 0.8),
		mouth,
		rgb(236, 104, 40),
		{ Name = "Fuego", Material = M.Neon, CanCollide = false, CastShadow = false }
	)
	for _, x in { -1, 1 } do
		Build.part(parent, Vector3.new(0.35, 3.2, 1), mouth * CFrame.new(x * 0.8, 0, -0.05), C.Iron, RUSTY)
	end
	-- Tubo que sale por el costado y baja a la cubierta
	local pipe = base * CFrame.new(w / 2, lift + 3.6, 0.4)
	Build.part(
		parent,
		Vector3.new(0.6, 4.4, 4.4),
		pipe,
		C.Teal:Lerp(C.Metal, 0.5),
		{ Material = M.CorrodedMetal, Shape = Shape.Cylinder, CanCollide = false }
	)
	Build.part(parent, Vector3.new(2.6, 1.9, 1.9), pipe * CFrame.new(1.2, 0, 0), rust, RUSTY)
	Build.part(parent, Vector3.new(1.9, 4.6, 1.9), pipe * CFrame.new(2.1, -2.3, 0), rust, RUSTY)
	Build.part(parent, Vector3.new(3.2, 0.4, 3.2), pipe * CFrame.new(2.1, -4.6, 0), C.Teal:Lerp(C.Metal, 0.5), RUSTY)
	gauge(parent, base * CFrame.new(-2, lift + h + 0.6, -d / 2 - 0.3))
	-- Chimenea alta, algo torcida, con tres aros rojos
	local tube = Build.model(parent, "Tubo")
	local stack = base * CFrame.new(2.6, lift + h + 0.4, 1) * A(0, 0, -0.07)
	Build.column(tube, 1, 13, stack, C.Metal:Lerp(C.White, 0.45), { Material = M.CorrodedMetal, CanCollide = false })
	Build.column(tube, 1.15, 2, stack, rust, RUSTY)
	for index = 0, 2 do
		Build.column(tube, 1.14, 0.35, stack * CFrame.new(0, 5.4 + index * 1.7, 0), C.Red, SOFT)
	end
	local cap = Build.column(parent, 1.25, 1.8, stack * CFrame.new(0, 12.2, 0), rust, RUSTY)
	cap.Name = "Chimenea"
end

local function planks(parent: Instance)
	for _, turn in { -1, 1 } do
		-- De la cubierta al muelle, que queda un poco más abajo. Asoma 4 studs dentro de él.
		local inner = Vector3.new(turn * 20.6, DECK + 0.12, 0)
		local outer = Vector3.new(turn * 32.4, DECK - 0.4, 0)
		local plank = Build.beam(
			parent,
			inner,
			outer,
			BoatConfig.GangwayHalf * 2 - 1,
			0.4,
			C.WoodLight,
			{ Material = M.WoodPlanks }
		)
		plank.Name = "Pasarela"
	end
end

-- Púas en la borda: apuntan hacia fuera y pinchan a lo que intenta subir (mejora de la tienda).
local function spikes(parent: Instance)
	local folder = Build.model(parent, "Puas")
	local half = BoatConfig.Hull.X / 2
	for _, turn in { -1, 1 } do
		for index = 0, 9 do
			local z = -33 + index * 10
			if math.abs(z) > BoatConfig.GangwayHalf + 1 then
				Build.part(
					folder,
					Vector3.new(1.4, 1.8, 6),
					CFrame.new(turn * (half - 0.2), RAIL - 1.2, z)
						* A(0, turn * -QUARTER, 0)
						* A(0.35, 0, 0)
						* CFrame.new(0, 0, -2.6),
					rgb(128, 136, 152),
					{ Shape = Shape.Wedge, Material = M.Metal, Transparency = 1, CanCollide = false }
				)
			end
		end
	end
end

-- Los dos tablones de popa, uno a cada lado de la caldera, con los doce jefes de las islas: en sombra hasta que caen. La del
-- faro no sale, para no destripar el final. Las caras y el sello los pinta cada cliente (client/View/PosterView); al timón se
-- transparentan, como la chimenea.
local CATCH = { "TODAY'S CATCH", "BIGGER FISH" }
local function boards(parent: Instance)
	local wanted: { { Stop: string, Species: string } } = {}
	for _, stop in RouteConfig.Stops do
		for _, group in stop.Monsters do
			if group.Boss and stop.Kind == "Island" then
				table.insert(wanted, { Stop = stop.Id, Species = group.Species })
			end
		end
	end
	local folder = Build.model(parent, "Tablones")
	local half = math.ceil(#wanted / 2)
	for place, title in CATCH do
		local board = CFrame.new((3 - place * 2) * 13.6, DECK + 7.4, BoatConfig.Hull.Z / 2 - 2.4)
		Build.part(folder, Vector3.new(13, 10.6, 0.5), board, C.Wood, { Material = M.WoodPlanks, CanCollide = false })
		for _, x in { -1, 1 } do
			Build.post(folder, 0.9, 14, board * CFrame.new(x * 6.3, -7.4, 0.5), C.WoodDark, TRIM)
		end
		Build.part(
			folder,
			Vector3.new(14.6, 0.7, 2.2),
			board * CFrame.new(0, 5.6, -0.5) * A(-0.16, 0, 0),
			C.WoodDark,
			TRIM
		)
		local plate = Build.part(folder, Vector3.new(11.6, 1.7, 0.2), board * CFrame.new(0, 4.2, -0.35), C.Maroon, TRIM)
		Build.label(plate, Enum.NormalId.Front, title, C.Cream)
		for index = 1, half do
			local boss = wanted[index + (place - 1) * half]
			if not boss then
				break
			end
			-- De frente (mirando a popa), el primero queda arriba a la izquierda
			local column, row = (index - 1) % 3, (index - 1) // 3
			local paper = Build.part(
				folder,
				Vector3.new(3.7, 4, 0.2),
				board * CFrame.new(4.1 - column * 4.1, 1.1 - row * 4.2, -0.35) * A(0, 0, (index % 3 - 1) * 0.03),
				rgb(222, 204, 160),
				{ Material = M.SmoothPlastic, CanCollide = false, CastShadow = false }
			)
			paper:SetAttribute("Stop", boss.Stop)
			paper:SetAttribute("Boss", boss.Species)
			paper:SetAttribute("Small", true)
			paper:AddTag("SeBusca")
		end
	end
end

local function assemble(model: Model, root: BasePart)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Boat"
			if part ~= root then
				part.Massless = true
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = root, part
				weld.Parent = part
			end
		end
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end
end

-- Lo que se ve y se pisa: casco, cubierta, borda, caldera y adornos.
local function vessel(model: Model)
	hull(model)
	propeller(model, "HeliceIzquierda", -10)
	propeller(model, "HeliceDerecha", 10)
	boiler(model)
	-- Mascarón: la patita valiente, con su gorra
	Kit.duck(model, CFrame.new(0, DECK - 0.3, -57), 0.26)
	-- Marcas de los sitios para torretas
	for _, spot in BoatConfig.TurretSlots do
		Build.part(model, Vector3.new(4.6, 0.12, 4.6), CFrame.new(spot + UP * 0.06), C.WoodLight, {
			Material = M.WoodPlanks,
			CanCollide = false,
			CastShadow = false,
		})
	end
end

local function custom(): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Barco")
	local found = folder and folder:FindFirstChild("Barco")
	return if found and found:IsA("Model") then found else nil
end

function BoatModel.build(cframe: CFrame): Model
	local model = Instance.new("Model")
	local root = Build.part(
		model,
		BoatConfig.Hull,
		CFrame.identity,
		C.Wood,
		{ Name = "Casco", Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false }
	)
	root.CustomPhysicalProperties = PhysicalProperties.new(2, 0.6, 0)
	model.PrimaryPart = root

	local source = custom()
	if source then
		local copy = source:Clone()
		copy:PivotTo(CFrame.identity)
		for _, child in copy:GetChildren() do
			child.Parent = model
		end
		copy:Destroy()
	else
		vessel(model)
	end
	-- Lo que se usa: igual con cualquier modelo.
	helm(model)
	hatch(model)
	planks(model)
	spikes(model)
	boards(model)
	assemble(model, root)

	model.Name = "Boat"
	-- Siempre cerca y completo: el barco no se transmite a trozos.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:PivotTo(cframe)
	return model
end

return BoatModel
