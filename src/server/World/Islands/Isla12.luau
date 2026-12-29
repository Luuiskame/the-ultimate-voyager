--!strict
-- Isla 12: la fundición de anclas de toda la costa, con su astillero al lado. Las hacen tan buenas que ningún barco vuelve a
-- moverse: la última es más grande que el velero que la lleva, y eso que el velero va de regalo. El hierro baja del volcán
-- hasta un molde en el suelo, y los yunques que sobran sirven de escalera. Leña no queda: solo tocones, una palmera con
-- cartel y muchas ganas de que lleguen clientes. Secos, a ser posible.
--
-- Arriba del todo está La Fragua de Forjamares, con su yunque (dónde va lo dice BossConfig) y sus seis hornos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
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
local v3 = Vector3.new
local TAU, QUARTER = math.pi * 2, math.pi / 2
local EAST, WEST, SOUTH, NORTH = Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND = 7
local ONE, TWO = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2
local LAIR: Common.Lair = {
	At = Vector2.new(50, -26),
	Floor = 76,
	Rim = 85,
	Bowl = 72,
	In = 82,
	Out = 94,
	Cone = 116,
}
-- Las pilas de yunques: ángulo desde el centro de la fragua, distancia y altura. Cada una lleva un yunque más.
local CLIMB = { { 2.36, 132, 46 }, { 2.12, 127, 57 }, { 1.88, 122, 68 }, { 1.64, 115, 79 }, { 1.4, 101, 89 } }
local STEP = 11 -- lo que mide de alto cada yunque de las pilas
-- El velero en su grada: dónde está y hacia dónde mira la proa
local YARD, YARD_TURN = Vector2.new(-178, -76), 1.22
local KEEL = 18.9 -- del suelo a su cubierta
local CAST = Vector2.new(-102, -26) -- el molde
-- El río de escoria: de la pared del volcán a la playa del este
local SLAG = { { 117, 68 }, { 150, 100 }, { 198, 108 }, { 220, 120 }, { 242, 131 }, { 264, 142 } }

local PLAN: Layout.Plan = {
	Slope = { Lair = LAIR, Tiers = { { 128, 49 }, { 150, TWO }, { 174, ONE } }, Open = {} },
	Blocks = {
		-- La terraza de los yunques y lo que lleva a ella
		{ 5, 98, 160, 64, TWO + 0.1, GROUND },
		{ -112, 92, 74, 76, ONE },
		{ -97, 94, 44, 52, TWO, ONE },
		-- Al norte
		{ -84, -160, 60, 52, ONE },
		{ -76, -166, 36, 36, TWO },
		{ 30, -180, 56, 40, ONE },
		-- Al este y al sur
		{ 196, -84, 56, 60, ONE },
		{ 96, 170, 64, 52, ONE },
		{ 170, 62, 40, 36, ONE },
		-- Medios escalones
		{ -128.5, 100, 19, 22, 28, ONE },
		{ -102, -174, 16, 16, 28, ONE },
		{ 214, -96, 18, 20, 28, ONE },
	},
	Crags = {
		{ -166, 206, 26, 22, 8, 0.4 },
		{ 244, -132, 24, 28, 9, 0.2 },
		{ 90, -244, 28, 22, 8, -0.3 },
		{ 216, 188, 26, 24, 9, 0.2 },
	},
	Ramps = {
		{ -112, 24, -112, 54, 16 },
		{ -84, -104, -84, -134, 14 },
		{ 90, -180, 58, -180, 14 },
		{ 196, -24, 196, -54, 14 },
		{ 96, 226, 96, 196, 14 },
	},
	Bridges = {
		{ -54, -152, 2, -172 },
		{ 122, 146, 156, 80 },
	},
	Lodges = {
		{
			X = -100,
			Z = 147.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Teal,
			Note = "MY SPOON IS AN ANCHOR NOW.",
		},
		{
			X = -176,
			Z = 100,
			Door = WEST,
			Floors = 2,
			Wall = 4,
			Paint = Tones.Maroon,
			Note = "WHAT? SPEAK UP!",
			Bridge = { -147, 92 },
		},
		{
			X = -84,
			Z = -203.5,
			Door = NORTH,
			Floors = 1,
			Wall = 3,
			Paint = Tones.Navy,
			Mirror = true,
			Note = "GONE TO BUY EYEBROWS.",
		},
		{
			X = 196,
			Z = -131.5,
			Door = NORTH,
			Floors = 1,
			Wall = 5,
			Paint = Tones.Teal,
			Note = "WE JUST ASKED FOR A DOORKNOB.",
		},
		{
			X = 37,
			Z = 170,
			Door = WEST,
			Floors = 2,
			Wall = 2,
			Paint = Tones.Navy,
			Note = "I SOLD HIM THE MATCHES. SORRY.",
			Bridge = { 66, 162 },
		},
		{
			X = 145.5,
			Z = 170,
			Door = EAST,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "HE CALLED ME KINDLING.",
		},
	},
	Loot = { { -72, -172 }, { 108, 184 } },
	Paths = {
		{ -222, 32, -168, 28 },
		{ -160, 27, -128, 20 },
		{ -206, 46, -218, 104 },
		{ -214, 114, -178, 172 },
		{ -168, 178, -118, 184 },
		{ -138, 4, -128, -56 },
		{ -122, -64, -92, -96 },
	},
	Beds = { { -150, 40 } },
	Boats = { { -236, 90, 0.7, Tones.Teal, true } },
	Lamps = {
		{ -150, 12, 0.6 },
		{ -204, 128, 1.4 },
		{ -58, 176, 2.6 },
		{ -112, -112, -0.4 },
		{ 72, 212, 0.6 },
		{ 170, -40, 1.2 },
	},
	Barrels = {
		{ -134, 62, 1.2 },
		{ -132, 70, 1 },
		{ 178, -66, 1.2 },
		{ -60, -142, 1.1 },
		{ 74, 152, 1.1 },
		{ -112, 74, 1.1 },
		{ 48, 124, 1.2 },
	},
	Crates = {
		{ -82, 124, 4, 0.3 },
		{ 14, -190, 4.2, -0.3 },
		{ 80, 190, 4, 0.2 },
		{ 40, 122, 4.4, 0.2 },
		{ -56, 124, 4, -0.4 },
		{ 184, 50, 4.2, 0.3 },
	},
	Signs = {
		{ -186, 50, 1.45, "DRY CUSTOMERS\nSERVED FIRST" },
		{ -68, 74, 2.2, "STAIRS SOLD OUT.\nUSE THE STOCK." },
	},
}

local Island: Common.Island = {} :: any

Island.Top = 94

function Island.height(stop: Stop): T.HeightFn
	local ground = Layout.ground(stop, {
		Level = GROUND,
		Wobble = 27,
		Seed = 169.2,
		Beach = 50,
		Land = M.Ground,
		Lair = LAIR,
		Floor = M.Slate,
		Rim = M.Basalt,
	})
	return function(x, z)
		local height, material = ground(x, z)
		if material == M.Ground and Common.noise(x, z, 0.03, 59) > 0.02 then
			return height, M.Basalt
		end
		return height, material
	end
end

local WOOD = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local TIMBER = { Material = M.Wood, CastShadow = true } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local METAL = { Material = M.Metal, CastShadow = true } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local BRICK = { Material = M.Cobblestone, CastShadow = true } :: Build.Options
local CLOTH = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local GLOW = { Material = M.Neon, CanCollide = false, CastShadow = false } :: Build.Options
local STEEL = Tones.Iron:Lerp(Tones.StoneDark, 0.5)
local SOOT = Tones.Ink:Lerp(Tones.Stone, 0.42)

-- Hierro ----------------------------------------------------------------------------------------------------

-- Yunque (4 piezas): `top` = el centro de la cara de arriba, con el cuerno hacia -Z.
local function anvil(parent: Instance, top: CFrame, scale: Vector3)
	local function piece(size: Vector3, spot: Vector3, shape: Enum.PartType?, turn: CFrame?)
		Build.part(
			parent,
			size * scale,
			top * at3(spot * scale) * (turn or CFrame.identity),
			STEEL,
			{ Material = M.Metal, Shape = shape, CastShadow = true }
		)
	end
	piece(v3(7, 2.6, 13), v3(0, -1.3, 0))
	piece(v3(6, 2.4, 6), v3(0, -1.2, -9.4), Enum.PartType.Wedge, A(0, 0, math.pi))
	piece(v3(4.4, 3.4, 7), v3(0, -4.2, 0.4))
	piece(v3(8, 2, 10), v3(0, -6.8, 0.4))
end

-- Al rojo vivo: quema como la lava.
local function redHot(part: BasePart)
	part.Material, part.Color, part.CastShadow = M.Neon, Tones.Ember, false
	part:SetAttribute("Bounce", 74)
	part:SetAttribute("Hazard", 12)
end

-- Cadena tirante entre dos puntos (4 piezas por eslabón). `size` = lo que mide de ancho cada uno.
local function chain(parent: Instance, from: Vector3, to: Vector3, size: number)
	local length = (to - from).Magnitude
	local up = if math.abs((to - from).Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	local line = CFrame.lookAt(from, to, up)
	local count = math.max(1, math.round(length / (size * 1.3)))
	local long, bar = length / count + size * 0.36, size * 0.3
	for index = 1, count do
		local link = line * at3(0, 0, (0.5 - index) / count * length) * A(0, 0, index % 2 * QUARTER)
		for _, side in { -1, 1 } do
			Build.part(parent, v3(bar, bar, long), link * at3(side * size * 0.36, 0, 0), STEEL, IRON)
			Build.part(parent, v3(size, bar, bar), link * at3(0, 0, side * (long - bar) / 2), STEEL, IRON)
		end
	end
end

-- Herradura de pie, para pasar por debajo (17 piezas). Mira a -Z.
local function horseshoe(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Herradura")
	local hub = base * at3(0, 16, 0)
	for index = -4, 4 do
		local spoke = hub * A(0, 0, index * math.pi / 6) * at3(0, 13, 0)
		Build.part(model, v3(8.6, 5, 4), spoke, STEEL, METAL)
		if index % 2 == 1 then
			Build.part(model, v3(1.5, 1.5, 4.6), spoke, Tones.Ink, CLOTH)
		end
	end
	for _, side in { -1, 1 } do
		Build.part(model, v3(5, 15, 4), base * at3(side * 10.6, 4, 0) * A(0, 0, side * 0.12), STEEL, METAL)
		Build.part(model, v3(6.4, 3, 5), base * at3(side * 9.8, -2, 0), STEEL, METAL)
	end
end

-- El astillero ----------------------------------------------------------------------------------------------

-- Velero a medio hacer con un ancla que no le cabe, colgada de una cabria (unas 90 piezas con la grada). `yard` = en el
-- suelo, bajo el centro de la cubierta; la proa mira a -Z. Devuelve el casco.
local function shipyard(parent: Instance, yard: CFrame): Model
	local model = Build.model(parent, "Astillero")
	local deck = yard * at3(0, KEEL, 0)
	local hull = Village.ship(model, deck, { Paint = Tones.Teal, Scale = 1.1, Ribs = true })
	-- El nombre va por encima del timón, que si no lo tapa
	local stern = deck * at3(0, 1, 29.6) * A(0, math.pi, 0)
	Village.plaque(model, stern, 16, 3.2, "UNSINKABLE IV", Tones.Maroon)
	for _, side in { -1, 1 } do
		-- Raíles y puntales
		Build.part(model, v3(3, 1.6, 74), yard * at3(side * 5, 1.8, -4), Tones.Timber, TIMBER)
		for _, along in { -16, -1, 26 } do
			local low, high = yard * at3(side * 25, 0, along), yard * at3(side * 10.4, 12, along)
			Build.beam(model, low.Position, high.Position, 1.7, 1.7, Tones.Pale, TRIM)
		end
	end
	for index = 0, 7 do
		Build.part(model, v3(20, 1.4, 2.6), yard * at3(0, 0.5, 32 - index * 10.4), Tones.Wood, WOOD)
	end

	-- El ancla, recién sacada del horno: los brazos todavía queman, y la cubierta lo nota
	local iron = deck * at3(0, -1, 2) * A(0, QUARTER, 0) * A(0, 0, 0.05)
	for index, piece in Kit.anchor(model, iron, 1.1, STEEL):GetChildren() do
		if index > 6 then
			redHot(piece :: BasePart)
		end
	end
	local scorch = Build.part(model, v3(15, 0.3, 26), deck * at3(0, -0.05, 2), Tones.Ink, TRIM)
	Kit.smoke(scorch, 6, SOOT)
	local tag = iron * at3(0, 24, -3.4) * A(0, 0, -0.09)
	Village.plaque(model, tag, 26, 7.4, "FREE SHIP\nINCLUDED", Tones.Maroon)
	for _, side in { -1, 1 } do
		local knot = (iron * at3(side * 7, 37, -2)).Position
		Build.beam(model, knot, (tag * at3(side * 9, 4, 0)).Position, 0.4, 0.4, Tones.Rope, CLOTH)
	end

	-- La cabria: dos palos y sus vientos
	local tip = yard * at3(0, 104, 2)
	for _, side in { -1, 1 } do
		Build.beam(model, (yard * at3(31, 0, 2 + side * 18)).Position, tip.Position, 3.4, 3.4, Tones.Wood, TRIM)
		Build.beam(model, tip.Position, (yard * at3(68, 0, 2 + side * 16)).Position, 0.6, 0.6, Tones.Rope, CLOTH)
		Build.post(model, 3, 5, yard * at3(68, -1, 2 + side * 16), Tones.Timber, TRIM)
	end
	for _, up in { 0.3, 0.62 } do
		local x, y, half = 31 * (1 - up), 104 * up, 18 * (1 - up) + 2
		Build.part(model, v3(2.4, 2.4, half * 2), yard * at3(x, y, 2), Tones.Timber, TRIM)
	end
	Build.part(model, v3(6, 7, 7), tip * at3(0, -1, 0), Tones.Iron, METAL)
	chain(model, (tip * at3(0, -4, 0)).Position, (iron * at3(0, 56, 0)).Position, 4.6)
	return hull
end

-- Pila de tablones (7 piezas).
local function planks(parent: Instance, base: CFrame)
	for _, z in { -7, 7 } do
		Build.part(parent, v3(8, 1, 1.2), base * at3(0, 0.5, z), Tones.Timber, TRIM)
	end
	for index = 0, 4 do
		local tone = if index % 2 == 0 then Tones.Pale else Tones.Crate
		local row = base
			* at3(index % 2 * 0.8 - 0.4, 1.5 + index * 1.15, index % 3 - 1)
			* A(0, index % 3 * 0.05 - 0.05, 0)
		Build.part(parent, v3(8 - index * 0.6, 1.1, 25 - index % 3 * 3), row, tone, WOOD)
	end
end

-- La fundición ----------------------------------------------------------------------------------------------

-- La boca por donde sangra el volcán y el canalón que baja el hierro (10 piezas). `mouth` = en la pared, de cara a -Z.
local function furnace(parent: Instance, mouth: CFrame, foot: Vector3)
	local model = Build.model(parent, "Piquera")
	for _, side in { -1, 1 } do
		Build.part(model, v3(6, 22, 16), mouth * at3(side * 9, 5, 4), Tones.StoneDark, BRICK)
	end
	Build.part(model, v3(28, 6, 18), mouth * at3(0, 17, 3.4), Tones.Stone, BRICK)
	Build.part(model, v3(12, 16, 1), mouth * at3(0, 6, -3), Tones.Ember, GLOW)
	local lip = mouth * at3(0, 1.4, -3)
	local slide = CFrame.lookAt(lip.Position, foot)
	local length = (foot - lip.Position).Magnitude
	for _, side in { -1, 1 } do
		Build.part(model, v3(1.6, 4.4, length + 2), slide * at3(side * 5.4, 0.4, -length / 2), STEEL, METAL)
	end
	Build.part(model, v3(11, 1.6, length + 2), slide * at3(0, -1.8, -length / 2), STEEL, METAL)
	Kit.lavaRiver(model, lip.Position, foot, 9)
	for _, share in { 0.36, 0.72 } do
		local under = slide * at3(0, -2.4, -length * share)
		local tall = under.Y - GROUND + 1
		Build.post(model, 3, tall, at3(under.Position - v3(0, tall, 0)), Tones.Timber, TIMBER)
	end
end

-- Molde de un ancla en la arena, recién colado (17 piezas): `bed` = en el suelo; la argolla mira a +X, por donde llega.
local MOULD = {
	{ 33, 0, 20, 0, 5 },
	{ 20.6, 0, 16, 5, 2.6 },
	{ 20.6, 0, 16, -5, 2.6 },
	{ 11.4, 0, 16, 5, 2.6 },
	{ 11.4, 0, 16, -5, 2.6 },
	{ 12, 0, -19, 0, 5.4 },
	{ 5, -11, 5, 11, 4 },
	{ -19, 0, -10, -15, 5.4 },
	{ -19, 0, -10, 15, 5.4 },
	{ -13, -13.6, -4, -17, 8 },
	{ -13, 13.6, -4, 17, 8 },
}
local function mould(parent: Instance, bed: CFrame)
	local model = Build.model(parent, "Molde")
	Build.part(model, v3(54, 1.4, 48), bed * at3(0, 0.1, 0), Tones.Ink:Lerp(Tones.Wood, 0.4), { Material = M.Sand })
	for _, side in { -1, 1 } do
		Build.part(model, v3(56, 2.6, 2), bed * at3(0, 0.3, side * 24.6), Tones.Timber, TIMBER)
		Build.part(model, v3(2, 2.6, 19), bed * at3(27, 0.3, side * 15), Tones.Timber, TIMBER)
	end
	Build.part(model, v3(2, 2.6, 49), bed * at3(-27, 0.3, 0), Tones.Timber, TIMBER)
	for _, row in MOULD do
		local from, to = bed * at3(row[1], 0, row[2]), bed * at3(row[3], 0, row[4])
		Kit.lavaRiver(model, from.Position, to.Position, row[5])
	end
end

-- Lo que hay en la fragua entre horno y horno: cuatro cosas, al pie de la pared. `base` = de cara al centro (-Z).
local WORKSHOP: { (parent: Instance, base: CFrame) -> () } = {
	-- La leñera, casi vacía
	function(parent, base)
		for _, side in { -1, 1 } do
			Build.part(parent, v3(2, 15, 9), base * at3(side * 11, 6.4, 0), Tones.Timber, TIMBER)
		end
		Build.part(parent, v3(22, 1.6, 9), base * at3(0, 0.8, 0), Tones.Wood, WOOD)
		for index = 0, 2 do
			local log = base * at3(index * 4 - 8, 3.6, 4) * A(-QUARTER, 0, 0)
			Build.column(parent, 1.9, 8.6, log, if index == 1 then Tones.Pale else Tones.Wood, WOOD)
		end
		Village.plaque(parent, base * at3(0, 13, -4.8), 20, 5, "CUSTOMERS\nGO HERE", Tones.Maroon)
	end,
	-- El agua de templar, que no da abasto
	function(parent, base)
		Build.part(parent, v3(18, 6, 9), base * at3(0, 2.6, 0), Tones.Wood, WOOD)
		for _, x in { -6, 6 } do
			Build.part(parent, v3(1.2, 6.3, 9.4), base * at3(x, 2.6, 0), Tones.Iron, IRON)
		end
		local water = Build.part(parent, v3(16, 0.6, 7), base * at3(0, 5.6, 0), Tones.Teal, CLOTH)
		Kit.smoke(water, 5, Tones.Cream)
		-- Una herradura a medio enfriar
		for index = -1, 1 do
			local bend = base * at3(3, 8, 0) * A(0, 0, index * 1.05) * at3(0, 2.2, 0)
			Build.part(parent, v3(3.2, 1.2, 1.2), bend, STEEL, IRON)
		end
	end,
	-- El empleado del mes
	function(parent, base)
		local frame = base * at3(0, 8.4, 0)
		Village.plaque(parent, frame * at3(0, 8.6, 0), 20, 5.4, "EMPLOYEE\nOF THE MONTH", Tones.Navy)
		Build.part(parent, v3(17, 10, 1), frame, Tones.Gold, WOOD)
		Build.part(parent, v3(14.6, 7.8, 1.4), frame, Tones.Cream, CLOTH)
		anvil(parent, frame * at3(0.8, 2.3, -1) * A(0, QUARTER, 0), v3(0.3, 0.62, 0.52))
	end,
	-- Sus obras maestras: una espada que se arrepintió, un cuchillo de untar y una cuchara
	function(parent, base)
		local wall = base * at3(0, 4, 0)
		Build.part(parent, v3(26, 13, 1.2), wall * at3(0, 6, 0), Tones.Crate, WOOD)
		local rack = wall * at3(-7.4, 1.6, -1)
		Build.part(parent, v3(1, 3, 0.8), rack, Tones.Timber, TRIM)
		Build.part(parent, v3(4.6, 0.9, 0.9), rack * at3(0, 1.6, 0), Tones.Gold, IRON)
		for index = 0, 2 do
			local bend = if index % 2 == 0 then 0.62 else -0.62
			local blade = rack * at3(if index % 2 == 0 then -0.8 else 0.8, 3.4 + index * 2.7, 0) * A(0, 0, bend)
			Build.part(parent, v3(1.6, 3.9, 0.5), blade, STEEL, IRON)
		end
		Build.part(parent, v3(1, 3.4, 0.8), wall * at3(0, 4, -1), Tones.Timber, TRIM)
		Build.part(parent, v3(1.5, 3, 0.4), wall * at3(0, 7, -1), STEEL, IRON)
		Build.part(parent, v3(0.8, 6.4, 0.6), wall * at3(7.4, 4.6, -1), STEEL, IRON)
		Build.part(parent, v3(2.8, 3.6, 0.8), wall * at3(7.4, 9, -1), STEEL, IRON)
	end,
}

-- La tienda -------------------------------------------------------------------------------------------------

-- Trampa para clientes con hambre: un bocadillo en una cruz y un yunque justo encima (17 piezas). De cara a -Z.
local function trap(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Trampa")
	for index, turn in { QUARTER / 2, -QUARTER / 2 } do
		Build.part(model, v3(11, 0.3, 2), base * at3(0, 0.1 + index * 0.05, 0) * A(0, turn, 0), Tones.Red, TRIM)
	end
	Build.column(model, 2.4, 0.4, base * at3(0, 0.2, 0), Tones.Cream, CLOTH)
	for index, layer in { Tones.Crate, Tones.IvyLight, Tones.Red, Tones.Crate } do
		local slice = base * at3(0, 0.4 + index * 0.36, 0) * A(0, 0.4 + index * 0.05, 0)
		Build.part(model, v3(2.6, 0.36, 2.6), slice, layer, CLOTH)
	end
	local post = base * at3(9, 0, 1)
	Build.post(model, 1.8, 30, post * at3(0, -1, 0), Tones.Timber, TIMBER)
	Build.beam(model, (post * at3(0, 27, 0)).Position, (base * at3(-3, 28, 0)).Position, 1.5, 1.5, Tones.Timber, TRIM)
	Build.beam(model, (post * at3(0, 19, 0)).Position, (base * at3(3, 27, 0)).Position, 1.1, 1.1, Tones.Timber, TRIM)
	Build.part(model, v3(0.4, 9, 0.4), base * at3(0, 23.4, 0), Tones.Rope, CLOTH)
	anvil(model, base * at3(0, 19.4, 0) * A(0, 0.9, 0.05), Vector3.one * 0.86)
	Village.plaque(
		model,
		base * at3(9, 8.4, -0.4) * A(0, 0, 0.04),
		14,
		5,
		"FREE SANDWICH.\nSTAND ON THE X.",
		Tones.Teal
	)
end

-- La prueba de caída: el ancla, intacta; la caseta, no tanto (24 piezas). El letrero se lee por los dos lados.
local function dropTest(parent: Instance, base: CFrame, notice: CFrame)
	local model = Build.model(parent, "Prueba")
	for index = 0, 3 do
		-- Las paredes, abiertas como una flor
		local wall = base * A(0, index * QUARTER + 0.1, 0) * at3(0, 0.5, -9.2) * A(0.06 + index % 2 * 0.1, 0, 0)
		Build.part(model, v3(9, 0.8, 8), wall, if index % 2 == 0 then Tones.Cream else Tones.Pale, WOOD)
		if index == 0 then
			Build.part(model, v3(3.6, 0.5, 6), wall * at3(0, 0.4, 1), Tones.Teal, TRIM)
			Build.ball(model, 0.7, (wall * at3(1.2, 0.8, 1)).Position, Tones.Gold, IRON)
		elseif index == 2 then
			Build.part(model, v3(4, 0.5, 4), wall * at3(0, 0.4, 0), Tones.Timber, TRIM)
			Build.part(model, v3(3, 0.7, 3), wall * at3(0, 0.4, 0), Tones.Pane, CLOTH)
		end
	end
	for _, side in { -1, 1 } do
		Build.part(model, v3(9, 1, 12), base * at3(side * 4, 2.6, 0) * A(0, 0, side * 0.42), Tones.Stone, WOOD)
	end
	Kit.anchor(model, base * at3(0, 0.6, 0) * A(0.08, 0.7, 0.06), 0.62, STEEL)
	for _, x in { -6, 6 } do
		Build.post(model, 1.1, 11, notice * at3(x, -1, 0), Tones.Timber, TRIM)
	end
	local text = "DROP TEST: PASSED.\nSHED: FAILED."
	Village.plaque(model, notice * at3(0, 8.4, 0) * A(0, 0, 0.03), 17, 5.4, text, Tones.Maroon, text)
end

-- Alguien quiso devolver la suya: el ancla y lo que era un carro (25 piezas). De cara a -Z.
local function returns(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Devoluciones")
	for _, side in { -1, 1 } do
		local bed = base * at3(0, 1.8, side * 5) * A(side * -0.3, 0, side * 0.05)
		Build.part(model, v3(11, 1, 11), bed, Tones.Crate, WOOD)
		Build.part(model, v3(1, 2.4, 11), bed * at3(-5.4, 1.4, 0), Tones.Wood, TRIM)
		Build.part(model, v3(1, 2.4, 11), bed * at3(5.4, 1.4, 0), Tones.Wood, TRIM)
		-- Las ruedas, cada una por su lado
		local wheel = base * at3(side * 11, 0.4, side * 2) * A(side * 0.12, 0, side * -0.16)
		Build.column(model, 4.4, 1, wheel, Tones.Timber, TIMBER)
		Build.column(model, 3.3, 1.2, wheel, Tones.Pale, TRIM)
		Build.column(model, 1, 1.8, wheel, Tones.Iron, IRON)
		-- Y las varas, al cielo
		local shaft = base * at3(side * 4.4, 3, -9) * A(0.7 + side * 0.1, side * 0.2, 0)
		Build.part(model, v3(0.9, 0.9, 15), shaft * at3(0, 0, -6), Tones.Wood, TRIM)
	end
	Kit.anchor(model, base * at3(0, 0, 1) * A(0.42, 0.24, 0), 0.8, STEEL)
end

-- Cejas perdidas en la fragua, por si alguien necesita un par (17 piezas). De cara a -Z.
local function eyebrows(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Cejas")
	for _, x in { -9, 9 } do
		Build.post(model, 1.2, 16, base * at3(x, -1, 0.6), Tones.Timber, TRIM)
	end
	Build.part(model, v3(18, 8.6, 0.8), base * at3(0, 6, 0), Tones.Pale, WOOD)
	local hairs = { Tones.Ink, Tones.Cream, Tones.Gold, Tones.Stone, Tones.Red, Tones.Ink }
	for index, hair in hairs do
		local pair = base * at3(((index - 1) % 3 - 1) * 5.6, if index > 3 then 4 else 7.8, -0.6)
		local tilt = ({ 0.4, -0.35, 0.1, 0.55, -0.2, 0 })[index]
		for _, side in { -1, 1 } do
			local size = v3(2.1, if index == 6 then 1.3 else 0.8, 0.5)
			Build.part(model, size, pair * at3(side * 1.35, 0, 0) * A(0, 0, side * tilt), hair, CLOTH)
		end
	end
	Village.plaque(model, base * at3(0, 13, 0) * A(0, 0, 0.03), 18, 5, "LOST EYEBROWS.\nTAKE A PAIR.", Tones.Navy)
end

-- Tocón (3 piezas; con el hacha todavía clavada, 5).
local function stump(parent: Instance, spot: Vector3, rng: Random)
	local thick, tall = rng:NextNumber(1.5, 2.6), rng:NextNumber(1.6, 3.4)
	local base = at3(spot) * A(0, rng:NextNumber(0, TAU), 0) * A(rng:NextNumber(-0.1, 0.1), 0, 0)
	Build.column(parent, thick * 1.35, tall * 0.7, base * at3(0, -tall * 0.4, 0), Tones.Wood, WOOD)
	Build.column(parent, thick, tall, base, Tones.Wood, WOOD)
	local cut = base * at3(0, tall, 0)
	Build.column(parent, thick * 0.8, 0.12, cut, Tones.Pale, CLOTH)
	if rng:NextNumber() < 0.3 then
		local axe = cut * at3(0, 0.3, 0) * A(0.3, 0, 0.7)
		Build.part(parent, v3(0.5, 2, 2.8), axe, STEEL, IRON)
		Build.post(parent, 0.55, 5.6, axe, Tones.Pale, TRIM)
	end
end

-- En los tejados: un ancla que se entregó desde arriba o, en las azoteas, una fragua de andar por casa (de 10 a 12 piezas).
local function crown(parent: Instance, roof: CFrame, house: Layout.Lodge)
	local side = if house.Mirror then 1 else -1
	local model = Build.model(parent, "Tejado")
	if house.Floors == 2 then
		Kit.anchor(model, roof * at3(-side * 3, 7, 1) * A(0.1, 0.5, side * 0.24), 0.5, STEEL)
		return
	end
	local corner = roof * at3(side * 11, 0, 6)
	for index, pipe in { { 0, 3, 13 }, { 4.6, 1.4, 9 } } do
		local foot = corner * at3(-side * pipe[1], -1, pipe[2]) * A(0, 0, side * (0.1 - index * 0.12))
		Build.post(model, 2.6 - index * 0.4, pipe[3], foot, STEEL, METAL)
		local hat = foot * at3(0, pipe[3] + 1.2, 0)
		Build.part(model, v3(4.4, 0.8, 4.4), hat, Tones.Iron, METAL)
		Build.part(model, v3(1.2, 1.6, 1.2), hat * at3(0, -1, 0), Tones.Iron, IRON)
		if index == 1 then
			Kit.smoke(Build.part(model, v3(2, 0.4, 2), hat * at3(0, 0.6, 0), Tones.Iron, IRON), 3, SOOT)
		end
	end
	local block = corner * at3(-side * 5.6, 0, -4.6)
	Build.post(model, 3.4, 2.6, block, Tones.Wood, WOOD)
	anvil(model, block * at3(0, 5.4, 0) * A(0, 0.6, 0), Vector3.one * 0.36)
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 127, Village.Skins.Ash)
	-- De espaldas a la fragua, a cierta distancia de su centro. Sin altura, en el suelo
	local function outward(angle: number, distance: number, y: number?): CFrame
		local point = Common.ring(LAIR, angle, distance)
		local spot = if y then place:at(point.X, y, point.Y) else place:spot(point.X, point.Y)
		return CFrame.lookAlong(spot, v3(math.cos(angle), 0, math.sin(angle)))
	end

	local yard = place:frame(YARD.X, YARD.Y, YARD_TURN)
	place:clear((yard * at3(0, 0, -62)).Position, (yard * at3(0, 0, 36)).Position, 24)
	place:clear((yard * at3(20, 0, 2)).Position, (yard * at3(68, 0, 2)).Position, 22)
	place:clear(place:at(-66, 0, CAST.Y), place:at(CAST.X - 20, 0, CAST.Y), 27)
	place:clear(place:at(-70, 0, 140), place:at(16, 0, 140), 10)
	for index = 2, #SLAG do
		local from, to = SLAG[index - 1], SLAG[index]
		place:clear(place:at(from[1], 0, from[2]), place:at(to[1], 0, to[2]), 14)
	end
	place:clear(place:at(-54, 0, -152), place:at(2, 0, -172), 12)
	place:keep(-22, 112, 13)
	local hull = shipyard(folder, yard)
	Build.solidGround(hull)
	place.Crown = crown
	place:build(PLAN)

	-- Por la pasarela se sube al velero, y en la proa quedó algo
	local quay, plank = yard * at3(-52, 0.2, 15.8), yard * at3(-12.4, KEEL - 0.3, 15.8)
	Village.ramp(folder, quay.Position, plank.Position, 5)
	place:clear(quay.Position, plank.Position, 11)
	table.insert(refs.Loot, { (yard * at3(0, KEEL - 0.3, -26)).Position })
	for _, spot in { { -140, -88, 0.5 }, { -216, -40, 1.3 }, { -130, 116, 0.2 }, { 118, 158, 1.4 } } do
		planks(folder, place:frame(spot[1], spot[2], spot[3]))
		place:keep(spot[1], spot[2], 13)
	end

	-- El ancla que devolvieron, junto al muelle: es de corcho
	local float = at3(place:at(-288, 0.4, 2)) * A(0, 0.24, 0) * A(-1.16, 0, 0.1)
	for _, piece in Kit.anchor(folder, float, 0.56, Tones.Crate):GetChildren() do
		(piece :: BasePart).Material = M.Wood
	end
	local notice = at3(place:at(-266, 0, -26)) * A(0, math.pi - 0.3, 0)
	for _, x in { -8, 8 } do
		Build.post(folder, 1.2, 20, notice * at3(x, -6, 0.6), Tones.Timber, TRIM)
	end
	Village.plaque(folder, notice * at3(0, 12.4, 0) * A(0, 0, 0.03), 19, 5.4, "REJECTED:\nIT FLOATS", Tones.Maroon)

	-- La última palmera
	local palm = place:spot(-228, 70)
	Kit.palm(folder, palm, Random.new(5), 1.2)
	local ring = {}
	for index = 0, 5 do
		local point = Vector2.new(-228 + math.cos(index * TAU / 5) * 6, 70 + math.sin(index * TAU / 5) * 6)
		table.insert(ring, place:spot(point.X, point.Y))
	end
	Village.fence(folder, ring)
	Village.plaque(folder, at3(palm + v3(-6.4, 4.4, 0)) * A(0, QUARTER, 0.05), 12, 3.4, "NOT FIREWOOD", Tones.Maroon)
	place:keep(-228, 70, 14)
	place:keep(-256, 66, 24)

	-- El hierro, del volcán al molde
	local foot = place:at(CAST.X + 34, GROUND + 1, CAST.Y)
	furnace(folder, outward(math.pi, 106, 37), foot)
	mould(folder, at3(place:at(CAST.X, GROUND, CAST.Y)))
	Village.plaque(folder, outward(math.pi, 109, 64), 42, 8.4, "HOT. ALL OF IT.", Tones.Maroon)
	for _, side in { -1, 1 } do
		local stay = outward(math.pi, 108.6, 64) * at3(side * 14, 0, 0)
		Build.beam(folder, stay.Position, (stay * at3(0, -3, 12)).Position, 1.6, 1.6, Tones.Iron, IRON)
	end
	local wet = at3(place:at(CAST.X - 30, GROUND, CAST.Y + 17)) * A(0, 1.9, 0)
	Build.post(folder, 1, 7, wet * at3(0, -1, 0.6), Tones.Timber, TRIM)
	Village.plaque(folder, wet * at3(0, 6.4, 0) * A(-0.1, 0, -0.04), 12, 4.6, "WET ANCHOR.\nDO NOT SIT.", Tones.Navy)

	-- La escoria, hacia el este
	for index = 2, #SLAG do
		local from, to = SLAG[index - 1], SLAG[index]
		Kit.lavaRiver(folder, place:spot(from[1], from[2]), place:spot(to[1], to[2]), 11)
	end
	for index, radius in { 11, 14 } do
		local bend = SLAG[index + 1]
		Kit.lavaPool(folder, place:spot(bend[1], bend[2], -0.4), radius)
	end
	local shore = Build.part(folder, v3(14, 0.4, 14), at3(place:at(268, 0.4, 144)), Tones.Cream, CLOTH)
	shore.Transparency = 1
	Kit.smoke(shore, 8, Tones.Cream)

	-- La tienda: tres tallas contra la pared
	place:keep(-26, 142, 40)
	place:keep(-34, 184, 34)
	for index, size in { "S", "M", "OOPS" } do
		local row = ({ { -60, 0.3, 1, 0.1 }, { -28, 0.54, 1, -0.05 }, { 6, 1, -7, 0.2 } })[index]
		local scale = row[2]
		local base = CFrame.lookAlong(place:spot(row[1], 139, row[3]), SOUTH) * A(0.09, 0, row[4])
		Kit.anchor(folder, base, scale, ({ Tones.Gold, Tones.Teal, Tones.Stone })[index])
		local tag = base * at3(0, 20 * scale + 3, -3 * scale - 0.6) * A(0, 0, 0.06)
		Village.plaque(folder, tag, 5 + scale * 9, 3 + scale * 3.4, size, Tones.Maroon)
	end
	local wall = CFrame.lookAlong(place:at(-50, TWO - 5.6, 130.6), SOUTH)
	Village.plaque(folder, wall * A(0, 0, -0.02), 40, 8.4, "BUY ONE,\nSINK ONE FREE", Tones.Teal)
	for index = 0, 4 do
		local rubble = place:spot(6 + math.cos(index * 1.3) * 11, 144 + math.sin(index * 1.3) * 6)
		Kit.rock(folder, rubble, Random.new(index + 3), 4 + index % 3 * 2, place.Skin.Dark)
	end

	-- La fragua: el yunque y, alrededor, seis hornos encendidos con sus chimeneas
	local home = place:at(LAIR.At.X, LAIR.Floor, LAIR.At.Y)
	local forge = Build.model(folder, "Fragua")
	local throne = at3(home + BossConfig.forjamares.Anvil + v3(0, 7, 0))
	anvil(forge, throne * A(0, QUARTER, 0), Vector3.one * 0.92)
	for index = 0, 5 do
		local base = Common.facing(outward((index + 0.5) / 6 * TAU, 78, LAIR.Floor + 3).Position, home)
		Build.part(forge, v3(17, 20, 9), base * at3(0, 6, 0), Tones.StoneDark, BRICK)
		Build.part(forge, v3(9, 8, 1), base * at3(0, 3.6, -4.4), Tones.Ember, GLOW)
		Build.part(forge, v3(13, 2.4, 2), base * at3(0, 9, -4.6), STEEL, METAL)
		Build.post(forge, 6, 26, base * at3(0, 14, 1), Tones.StoneDark:Lerp(Tones.Ink, 0.24), BRICK)
		local tall = 8 + index * 7 % 5 * 5
		Build.post(forge, 4.8, tall, base * at3(0, 40, 1), Tones.StoneDark:Lerp(Tones.Ink, 0.24), BRICK)
		Build.part(forge, v3(7, 1.8, 7), base * at3(0, 40, 1), Tones.Maroon, WOOD)
		local cap = Build.part(forge, v3(6.6, 1.8, 6.6), base * at3(0, 40 + tall, 1), Tones.Iron, METAL)
		Kit.smoke(cap, 7, SOOT)
	end
	for index, thing in WORKSHOP do
		local spot = outward((index + 1) / 6 * TAU, 77, LAIR.Floor).Position
		thing(Build.model(forge, "Taller"), Common.facing(spot, home))
	end

	-- Se sube por las existencias: cada pila, con un yunque más
	Common.climb(stop, folder, LAIR, CLIMB, place.Avoid, function(frame, _drop, index)
		local model = Build.model(folder, "Yunques")
		for level = 0, index - 1 do
			local turn = (index + level) % 2 * QUARTER + (if level > 0 then math.sin(level * 2.6 + index) * 0.16 else 0)
			anvil(model, frame * at3(0, -level * STEP, 0) * A(0, turn, 0), v3(1.7, STEP / 7.8, 1.7))
		end
	end)
	local gate = outward(CLIMB[#CLIMB][1], 88, LAIR.Rim)
	horseshoe(folder, gate)
	local bill = gate * at3(0, 18, 0)
	Village.plaque(folder, bill, 15, 6, "CUSTOMERS\nTHIS WAY", Tones.Teal, "NO REFUNDS.\nNO EYEBROWS.")
	for _, side in { -1, 1 } do
		Build.part(folder, v3(0.4, 8, 0.4), bill * at3(side * 6, 6, 0), Tones.Rope, CLOTH)
	end
	trap(folder, place:frame(-22, 112, QUARTER))
	for index, spot in { { -106, 76, 0.7 }, { -84, 112, 2.2 }, { 30, 118, 0.3 }, { 62, 110, 1.9 }, { 74, 120, 1 } } do
		local size = 0.6 + index % 3 * 0.16
		local small = place:frame(spot[1], spot[2], spot[3])
		anvil(folder, small * at3(0, 7.8 * size, 0), Vector3.one * size)
	end

	-- Al norte, el control de calidad; al este, las devoluciones
	place:keep(36, -184, 15)
	place:keep(32, -167, 9)
	local lane = CFrame.lookAlong(place:at(32, ONE, -167), WEST)
	dropTest(folder, at3(place:at(36, ONE, -184)) * A(0, math.pi, 0), lane)
	returns(folder, CFrame.lookAlong(place:spot(234, -36), SOUTH))
	place:keep(234, -36, 24)
	place:clear(place:at(232, 0, -36), place:at(224, 0, 24), 14)
	eyebrows(folder, CFrame.lookAlong(place:spot(-30, -208), v3(-0.4, 0, -1)))
	place:keep(-30, -208, 12)

	-- Nada delante de las puertas
	for _, house in PLAN.Lodges :: { Layout.Lodge } do
		local sill = place:at(house.X, 0, house.Z)
		place:clear(sill, sill + house.Door * 56, 15)
	end

	-- Lo que queda del bosque
	place:clear(place:at(-100, 0, 98), place:at(76, 0, 98), 34)
	place:keep(LAIR.At.X, LAIR.At.Y, LAIR.Cone)
	local woods = Instance.new("Folder")
	woods.Name = "Tocones"
	woods.Parent = folder
	Kit.scatter(stop.Center, stop.Radius - 16, 127, 58, 22, place.Avoid, function(spot, rng)
		local roll = rng:NextNumber()
		if roll < 0.62 or spot.Y < 5 then
			stump(woods, spot, rng)
		elseif roll < 0.86 then
			Kit.rock(woods, spot, rng, rng:NextNumber(4, 8), place.Skin.Stone)
		else
			Kit.bush(woods, spot, rng)
		end
	end)
end

return Island
