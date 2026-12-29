--!strict
-- Selva Rebote: aquí se hacían las velas de media flota, y con las que salían mal se montaron el transporte público. Los
-- árboles son futuros mástiles, las casas crecen a su sombra y se va a todas partes de un salto. En la cima solo se entra
-- volando, y no fueron los primeros: allí arriba sigue el barco que rebotó... y quien da las clases de aterrizaje: un pez
-- globo que bota sin parar en su gimnasio (Coach Puffer, R110). Se le ve desde el barco.
--
-- Es la única isla que es un bosque (docs/GDD.md, R41).
local Config = game:GetService("ReplicatedStorage").Shared.Config
local BossConfig = require(Config.BossConfig)
local RouteConfig = require(Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local Layout = require(script.Parent.Layout)
local T = require(script.Parent.Parent.TerrainBuilder)
local Village = require(script.Parent.Parent.Village)

type Stop = RouteConfig.Stop

local M = Enum.Material
local Tones = Village.Tones
local at3, A = CFrame.new, CFrame.Angles
local UP = Vector3.yAxis
local TAU, HALF = math.pi * 2, math.pi / 2
local EAST, WEST, SOUTH, NORTH = Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND = 7
local ONE, TWO, TOP = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2, GROUND + Kit.STOREY * 4

local PLAN: Layout.Plan = {
	Blocks = {
		-- El oeste, junto al muelle, y el macizo del centro
		{ -112, -20, 80, 84, ONE },
		{ 2, 4, 164, 116, ONE },
		{ -114, -22, 60, 62, TWO },
		{ 20, 4, 112, 96, TWO },
		{ 20, 4, 100, 88, TOP, TWO },
		-- Norte y sur
		{ 110, -112, 88, 80, ONE },
		{ 112, -114, 64, 58, TWO },
		{ 106, 116, 88, 84, ONE },
		{ 106, 116, 62, 60, TWO },
		-- Medios escalones
		{ -160, -34, 24, 26, 14, GROUND },
		{ 162, -136, 24, 26, 14, GROUND },
		{ 92, 164, 28, 20, 14, GROUND },
		{ -66, -60, 26, 20, 14, GROUND },
	},
	Crags = {
		{ -204, 128, 28, 22, 9, 0.3 },
		{ 196, -176, 30, 24, 11, -0.24 },
		{ -40, -222, 26, 22, 8, 0.4 },
		{ 176, 208, 30, 22, 10, 0.2 },
		{ -96, 212, 26, 20, 7, -0.3 },
		{ 238, 78, 22, 28, 8, 0.2 },
	},
	Ramps = {
		{ -56, 98, -56, 62, 18 },
		{ -48, -20, -84, -20, 14 },
	},
	Bridges = {
		{ 112, -85, 106, 86 },
	},
	Lodges = {
		{
			X = -118,
			Z = 39.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Teal,
			Note = "JUMP. TRUST THE CLOTH.",
		},
		{
			X = -112,
			Z = -79.5,
			Door = NORTH,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "LANDING LESSONS: CANCELLED",
		},
		{
			X = 48.5,
			Z = -118,
			Door = WEST,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Navy,
			Note = "GRANDMA WENT UP. STILL WAITING.",
		},
		{
			X = 167.5,
			Z = 116,
			Door = EAST,
			Floors = 1,
			Wall = 3,
			Paint = Tones.Maroon,
			Note = "WE FIX SAILS. NOT KNEES.",
		},
		{
			X = -20,
			Z = -81,
			Door = NORTH,
			Floors = 2,
			Wall = 5,
			Paint = Tones.Teal,
			Note = "NO BOUNCING INDOORS",
			Bridge = { -12, -54 },
		},
		{
			X = 20,
			Z = 89,
			Door = SOUTH,
			Floors = 2,
			Wall = 1,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "WHAT GOES UP: OUR RENT",
			Bridge = { 12, 62 },
		},
	},
	Loot = { { 126, -130 }, { 122, 134 }, { -132, -42 } },
	Paths = {
		{ -206, 20, -150, 62 },
		{ -140, 66, -72, 104 },
		{ -48, 40, -50, -6 },
		{ -94, -22, -112, -24 },
		{ -40, 120, 6, 122 },
	},
	Fences = {
		{ { -74, 60 }, { -92, 20 } },
		{ { 70, 60 }, { 82, 60 }, { 82, 46 }, { 82, 32 } },
		{ { 82, -138 }, { 82, -126 }, { 82, -114 }, { 82, -102 } },
		{ { 135, 92 }, { 135, 104 }, { 135, 116 }, { 135, 128 } },
	},
	Beds = { { -74, 30 }, { -58, 50 }, { 80, -30 }, { -94, 4 }, { 142, -140 }, { 66, 108 }, { -176, 40 }, { 40, 126 } },
	Pots = { { 188, 44, 3 }, { -12, -148, 4 } },
	Lamps = { { -196, 36, 2.2 }, { -88, 88, 0.6 }, { -20, 116, 0.4 }, { 172, -72, -0.8 }, { 88, 196, 1.4 } },
	Barrels = { { -70, 40, 1.1 }, { 80, 8, 1.2 }, { 136, -96, 1.1 } },
	Crates = { { -66, 46, 4.2, 0.4 }, { 80, -8, 4, -0.3 }, { 80, 140, 4.2, 0.2 } },
	Clay = { { -80, 44, 1.1 }, { -42, 6, 1 } },
	Signs = {
		{ -25, 75, 0.3, "STAIRS ARE FOR QUITTERS" },
		{ -190, -22, 1.2, "BUS STOP: BOUNCE HERE" },
	},
}
-- Lonas: { x, z } y adónde lanzan. Las tres primeras suben del suelo a un macizo; las otras tres, de cada macizo a la cima.
local JUMPS = {
	{ -174, -4, -126, -20 },
	{ 184, -100, 124, -106 },
	{ 62, 188, 98, 130 },
	{ -92, -38, -22, 4 },
	{ 90, -94, 46, -33 },
	{ 84, 94, 46, 41 },
}
-- Futuros mástiles: x, z y alto. El primero es el del barco.
local GIANTS = {
	{ 59, -30, 62 },
	{ -40, 146, 66 },
	{ -190, -84, 58 },
	{ 214, -52, 64 },
	{ 150, 176, 60 },
	{ -44, -148, 62 },
	{ 26, -196, 56 },
}
-- Velas a secar, de árbol a árbol: { de, a, a qué altura }
local LINES = { { 5, 4, 30 }, { 6, 7, 28 }, { 2, 5, 32 } }

local Island: Common.Island = {} :: any

Island.Top = 12

function Island.height(stop: Stop): T.HeightFn
	return Layout.ground(stop, { Level = GROUND, Wobble = 32, Seed = 33.4, Beach = 38, Land = M.Grass })
end

local BARK, LEAVES = Color3.fromRGB(96, 76, 66), { Color3.fromRGB(58, 112, 70), Color3.fromRGB(48, 96, 66) }

-- Copa de tres bloques, uno encima de otro y girados (3 piezas).
local function crown(parent: Instance, middle: CFrame, wide: number, rng: Random)
	for index, leaf in { { 0, 0, 0, 1, 0.42 }, { 0.42, -0.2, 0.2, 0.7, 0.34 }, { -0.36, 0.2, -0.24, 0.62, 0.3 } } do
		Build.part(
			parent,
			Vector3.new(leaf[4], leaf[5], leaf[4] * 0.9) * wide,
			middle
				* at3(Vector3.new(leaf[1], leaf[2], leaf[3]) * wide)
				* A(rng:NextNumber(-0.1, 0.1), rng:NextNumber(0, TAU), rng:NextNumber(-0.1, 0.1)),
			LEAVES[index % 2 + 1],
			{ Material = M.Grass, CanCollide = false, CastShadow = index == 1 }
		)
	end
end

-- Árbol gigante, recto como un mástil y con sus aros de hierro (unas 18 piezas).
local function giant(parent: Instance, base: Vector3, tall: number, rng: Random)
	local model = Build.model(parent, "Gigante")
	local trunk = at3(base) * A(0, rng:NextNumber(0, TAU), 0)
	Build.post(model, 7.4, tall * 0.55 + 4, trunk * at3(0, -4, 0), BARK, { Material = M.Wood, CastShadow = true })
	Build.post(model, 5.4, tall * 0.5, trunk * at3(0, tall * 0.5, 0) * A(0, 0.4, 0), BARK, { Material = M.Wood })
	for index = 0, 3 do
		local root = trunk * A(0, index / 4 * TAU + 0.4, 0) * at3(0, 2.4, -5.4)
		Build.part(model, Vector3.new(2.6, 8.4, 6), root * A(0, math.pi, 0), BARK, {
			Material = M.Wood,
			Shape = Enum.PartType.Wedge,
		})
	end
	for _, height in { 0.16, 0.44 } do
		local ring = trunk * at3(0, tall * height, 0)
		Build.part(model, Vector3.new(8, 1.2, 8), ring, Tones.Iron, { Material = M.Metal, CanCollide = false })
	end
	for index = 0, 2 do
		local limb = trunk * at3(0, tall * (0.66 + index * 0.1), 0) * A(0, index * 2.2, 0) * A(1.1, 0, 0)
		Build.post(model, 2.4, 17, limb, BARK, { Material = M.Wood, CanCollide = false })
		crown(model, limb * at3(0, 19, 0) * A(-1.1, 0, 0), 20, rng)
	end
	crown(model, trunk * at3(0, tall + 4, 0), 34, rng)
end

-- Tres velas triangulares tendidas a secar (7 piezas).
local function sails(parent: Instance, from: Vector3, to: Vector3)
	Build.beam(parent, from, to, 0.4, 0.4, Tones.Rope, { Material = M.Wood, CanCollide = false })
	local along = CFrame.lookAt(from, to)
	local length = (to - from).Magnitude
	for index, paint in { Tones.Cream, Tones.Maroon, Tones.Mustard } do
		local hook = along * at3(0, 0, -(index / 4) * length)
		for _, side in { -1, 1 } do
			Build.part(
				parent,
				Vector3.new(0.4, 17, 8),
				hook * at3(0, -8.7, side * 4) * A(math.pi, if side > 0 then 0 else math.pi, 0),
				if side > 0 then paint else paint:Lerp(Tones.Ink, 0.14),
				{ Material = M.Fabric, Shape = Enum.PartType.Wedge, CanCollide = false, CastShadow = true }
			)
		end
	end
end

local HOME = Vector2.new(20, 4) -- donde bota Coach Puffer
local CLASS = BossConfig.entrenador
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local PAINT = { Material = M.SmoothPlastic, CanCollide = false, CastShadow = false } :: Build.Options

-- Los cajones y las camas elásticas van en corro alrededor de Coach Puffer, donde dice BossConfig: cuando el suelo es lava,
-- hay que estar encima de algo.
local function around(ring: { Count: number, Reach: number, Turn: number }, index: number): (Vector2, number)
	local angle = (index + ring.Turn) / ring.Count * TAU
	return HOME + Vector2.new(math.cos(angle), math.sin(angle)) * ring.Reach, angle
end

-- Potro de gimnasia: dos cajones y un cojín de cuero (6 piezas)
local function vault(parent: Instance, base: CFrame, wide: number, tall: number)
	Build.part(parent, Vector3.new(wide, tall * 0.42, wide * 0.72), base * at3(0, tall * 0.21, 0), Tones.Wood, {
		Material = M.WoodPlanks,
	})
	Build.part(parent, Vector3.new(wide * 0.94, tall * 0.36, wide * 0.66), base * at3(0, tall * 0.6, 0), Tones.Pale, {
		Material = M.WoodPlanks,
	})
	Build.part(parent, Vector3.new(wide, tall * 0.22, wide * 0.74), base * at3(0, tall * 0.89, 0), Tones.Maroon, {
		Material = M.Leather,
	})
	for _, side in { -1, 1 } do
		Build.part(
			parent,
			Vector3.new(0.3, tall * 0.7, 1),
			base * at3(side * wide * 0.5, tall * 0.42, 0),
			Tones.Cream,
			TRIM
		)
	end
	Build.part(parent, Vector3.new(wide * 1.03, 0.4, wide * 0.76), base * at3(0, tall * 0.42, 0), Tones.Timber, TRIM)
end

-- El gimnasio: pista pintada, cuerdas alrededor (con sus puertas), una jaula de balones y el marcador
local function gym(place: Layout.Layout)
	local folder = place.Folder
	place:keep(HOME.X, HOME.Y, CLASS.Arena + 12)
	-- La red donde bota, a ras de suelo
	local heart = at3(place:at(HOME.X, TOP, HOME.Y))
	Kit.plate(folder, heart, 8.6, 0.24, Tones.Timber, TRIM)
	Kit.plate(folder, heart, 7.6, 0.32, Tones.Cream, PAINT)
	Kit.plate(folder, heart, 3.4, 0.4, Tones.Maroon, PAINT)
	-- Rayas de la pista
	for index = 0, 11 do
		local line = heart * A(0, index / 12 * TAU, 0) * at3(0, 0.08, -19)
		Build.part(folder, Vector3.new(10.4, 0.18, 0.9), line, Tones.Cream, PAINT)
	end
	for _, side in { -1, 1 } do
		Build.part(folder, Vector3.new(88, 0.18, 0.9), heart * at3(0, 0.08, side * 37.6), Tones.Cream, PAINT)
		Build.part(folder, Vector3.new(0.9, 0.18, 76), heart * at3(side * 43.6, 0.08, 0), Tones.Cream, PAINT)
	end
	for index = 1, CLASS.Boxes.Count do
		local spot, angle = around(CLASS.Boxes, index)
		vault(folder, place:frame(spot.X, spot.Y, HALF - angle), CLASS.Boxes.Width, CLASS.Boxes.Tall)
	end
	for index = 1, CLASS.Nets.Count do
		local spot = around(CLASS.Nets, index)
		local foot = place:spot(spot.X, spot.Y)
		Village.trampoline(folder, foot, CLASS.Nets.Radius, foot)
	end
	-- Las cuerdas, con una puerta por cada lado al que se llega volando
	for _, line in
		{
			{ { -28, 13 }, { -28, 29 }, { -28, 46 }, { -10, 46 }, { 8, 46 }, { 26, 46 }, { 38, 46 } },
			{ { 54, 46 }, { 68, 46 }, { 68, 28 }, { 68, 10 }, { 68, -10 }, { 68, -38 }, { 54, -38 } },
			{ { 38, -38 }, { 20, -38 }, { 2, -38 }, { -14, -38 }, { -28, -38 }, { -28, -22 }, { -28, -5 } },
		}
	do
		local points = {}
		for _, spot in line do
			table.insert(points, place:spot(spot[1], spot[2]))
		end
		Village.fence(folder, points)
	end
	-- La jaula de los balones, abierta
	local cage = place:frame(60, 30, -0.3)
	Build.part(folder, Vector3.new(7, 0.6, 7), cage * at3(0, 0.3, 0), Tones.Timber, { Material = M.WoodPlanks })
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Build.part(folder, Vector3.new(0.6, 6, 0.6), cage * at3(x * 3.2, 3, z * 3.2), Tones.Timber, TRIM)
		end
	end
	for _, height in { 2.2, 5.6 } do
		Build.part(folder, Vector3.new(7, 0.4, 0.4), cage * at3(0, height, 3.2), Tones.Rope, TRIM)
		Build.part(folder, Vector3.new(0.4, 0.4, 7), cage * at3(3.2, height, 0), Tones.Rope, TRIM)
	end
	for index, spot in
		{ { -1.5, 2.3, 1.4 }, { 1.7, 2.3, 1.2 }, { 0.1, 2.3, -1.6 }, { 0.2, 4.9, 0.4 }, { -6.4, 1.6, -3 } }
	do
		Build.ball(
			folder,
			3.3,
			(cage * at3(spot[1], spot[2], spot[3])).Position,
			if index % 2 == 0 then Tones.Mustard else Tones.Red,
			{ CanCollide = false }
		)
	end
	-- El marcador, a la vista de quien llega
	local board = at3(place:at(62, TOP, 4)) * A(0, HALF, 0)
	for _, side in { -1, 1 } do
		Build.post(folder, 1.3, 17, board * at3(side * 11, -1, 0.5), Tones.Timber, { Material = M.Wood })
	end
	Village.plaque(folder, board * at3(0, 12, 0), 24, 6.4, "GYM 9,999 - YOU 0", Tones.Navy)
	Village.plaque(folder, board * at3(0, 6.8, 0), 15, 2.8, "CLASS NEVER ENDS", Tones.Maroon)
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 21)
	for _, jump in JUMPS do
		place:keep(jump[1], jump[2], 14)
		place:keep(jump[3], jump[4], 10)
	end
	for _, tree in GIANTS do
		place:keep(tree[1], tree[2], 12)
	end
	-- Cada casa, a la sombra del árbol que tenía al lado... y ahora encima
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge)
		local side = if house.Mirror then 1 else -1
		local model = Build.model(parent, "Copa")
		local foot = roof * at3(side * 12, -1, 8)
		Build.post(model, 4.4, 26, foot * A(0.05, 0.3, side * 0.04), BARK, { Material = M.Wood })
		crown(model, foot * at3(0, 28, 0), 26, place.Rng)
	end
	place:build(PLAN)
	gym(place)

	for index, jump in JUMPS do
		Village.trampoline(
			folder,
			place:spot(jump[1], jump[2]),
			if index > 3 then 7 else 8,
			place:spot(jump[3], jump[4])
		)
	end
	for _, tree in GIANTS do
		giant(folder, place:spot(tree[1], tree[2]), tree[3], place.Rng)
	end
	for _, line in LINES do
		local a, b = GIANTS[line[1]], GIANTS[line[2]]
		sails(folder, place:spot(a[1], a[2], line[3]), place:spot(b[1], b[2], line[3]))
	end

	-- El barco que rebotó, encajado en la copa, y su explicación
	local ship = at3(place:at(GIANTS[1][1] - 3, TOP + 45, GIANTS[1][2] + 5)) * A(0.24, 0.8, 0.2)
	Village.ship(
		folder,
		ship,
		{ Paint = Tones.Maroon, Name = "UPSY DAISY", Scale = 0.86, Mast = 34, Sail = Tones.Cream }
	)
	local trunk = place:spot(GIANTS[1][1], GIANTS[1][2])
	Village.plaque(
		folder,
		CFrame.lookAlong(trunk + UP * 9 + WEST * 4.4, WEST) * A(0, 0, 0.05),
		12,
		3.4,
		"IT BOUNCED.",
		Tones.Maroon
	)
	Build.beam(folder, trunk + UP * 44 + EAST * 9, trunk + UP * 5 + EAST * 9 + NORTH * 4, 0.4, 0.4, Tones.Rope, {
		Material = M.Wood,
		CanCollide = false,
	})

	place:plant(41, 74, 22, { Palm = 0.08, Tree = 0.52, Bush = 0.34, Rock = Tones.Stone })
end

return Island
