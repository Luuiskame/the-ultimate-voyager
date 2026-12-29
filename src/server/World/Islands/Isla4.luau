--!strict
-- Isla 4 (nombre provisional): un pueblo de remendadores que ya no sabe qué redes son suyas y cuáles son telarañas. La más
-- grande cuelga en medio y ha pescado de todo menos peces: media es de cuerda, con sus corchos, y la otra media la está
-- terminando alguien con ocho patas. La sujeta un solo cabo, y lo que lo pisa para que no se suelte es el cofre.
--
-- Debajo, donde nace el arroyo, está el bastidor de Madame Bobbin (R110): daba clases de costura, y su mejor alumna tenía
-- ocho patas. Lo que borda es un encargo a medias, de una clienta muy pequeña.
--
-- Es la primera con telarañas de verdad. Son de adorno: ni frenan ni paran los tiros.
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
local UP = Vector3.yAxis
local TAU, QUARTER = math.pi * 2, math.pi / 2
local EAST, WEST, SOUTH, NORTH = Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND, BED = 7, -6
local ONE, TWO = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2
-- El centro: arriba, la red; abajo, el bastidor. De ahí nace el arroyo, que sale al mar por el sureste.
local MIDDLE = Vector2.new(16, 46)
local CREEK = { MIDDLE, Vector2.new(92, 128), Vector2.new(118, 330) }
-- La red colosal: sus dos palos, uno a cada lado, lo que miden y a qué altura queda el centro.
local MAST_NORTH, MAST_SOUTH = Vector2.new(16, -20), Vector2.new(16, 112)
local MAST, HEART = 112, 64

local PLAN: Layout.Plan = {
	Blocks = {
		{ -78, -84, 96, 84, ONE },
		{ -72, -88, 66, 60, TWO },
		{ 128, -62, 104, 92, ONE },
		{ 132, -66, 72, 64, TWO },
		{ 168, 134, 64, 60, ONE },
		{ 174, 138, 40, 36, TWO },
		{ -64, 150, 80, 56, ONE },
		-- Medios escalones
		{ -96, -50, 20, 16, 28, ONE },
		{ 86, -42, 20, 22, 28, ONE },
		{ 146, 146, 16, 20, 28, ONE },
	},
	Crags = {
		{ -198, -152, 26, 22, 9, 0.3 },
		{ 20, -232, 28, 22, 8, -0.24 },
		{ 214, 158, 24, 26, 10, 0.4 },
		{ -170, 178, 28, 22, 8, 0.2 },
	},
	Ramps = {
		{ -48, 0, -48, -42, 14 },
		{ 160, 28, 160, -16, 14 },
		{ -88, 80, -88, 122, 14 },
	},
	Bridges = {
		{ -39, -84, 96, -66 },
		{ 70, 146, 124, 118 },
	},
	Lodges = {
		{
			X = -88,
			Z = -24.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 3,
			Paint = Tones.Teal,
			Note = "MENDED MONDAY. TORN TUESDAY.",
		},
		{
			X = -153,
			Z = -76,
			Door = WEST,
			Floors = 2,
			Wall = 1,
			Paint = Tones.Maroon,
			Note = "WHO TAUGHT IT TO KNIT?",
			Bridge = { -126, -84 },
		},
		{
			X = 120,
			Z = 1.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 5,
			Paint = Tones.Navy,
			Mirror = true,
			Note = "DO NOT PULL ANY THREAD",
		},
		{
			X = 150,
			Z = 86.5,
			Door = NORTH,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Maroon,
			Note = "IF IT STICKS, IT ISN'T OURS",
		},
		{
			X = 207,
			Z = -62,
			Door = EAST,
			Floors = 2,
			Wall = 4,
			Paint = Tones.Teal,
			Mirror = true,
			Note = "GRANDPA CAUGHT. THROWN BACK.",
			Bridge = { 180, -54 },
		},
		{
			X = -56,
			Z = 104.5,
			Door = NORTH,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Navy,
			Mirror = true,
			Note = "LOST THE END. STARTED AGAIN.",
		},
	},
	Loot = { { 176, 144 }, { -40, 164 }, { -52, -106 } },
	Paths = {
		{ -204, 20, -120, 22 },
		{ -112, 20, -54, 8 },
		{ -108, 32, -90, 72 },
		{ -38, -4, 12, -40 },
		{ 24, -38, 74, 0 },
		{ 84, 8, 152, 36 },
		{ 106, 46, 118, 110 },
	},
	Fences = {
		{ { -48, 32 }, { -47, 48 }, { -42, 64 } },
	},
	Beds = { { -136, 4 }, { -70, 30 }, { 88, 28 }, { 176, 40 }, { -30, 132 } },
	Pots = { { -190, -18, 4 }, { 64, 172, 3 }, { 186, 18, 3 } },
	Nets = { { -186, 92, 26, 0.5 }, { -84, 160, 26, 0.2 }, { 152, -122, 26, 0 } },
	Boats = { { -212, 60, 0.6, Tones.Maroon, true }, { -204, -30, -0.6, Tones.Teal } },
	Lamps = {
		{ -174, 66, 0 },
		{ -120, 0, 3 },
		{ -30, -22, 0.7 },
		{ 70, 14, -0.7 },
		{ 110, 60, 1.2 },
		{ 62, 134, -2.2 },
	},
	Barrels = { { -110, -52, 1.1 }, { 66, 154, 1.2 }, { 186, 116, 1.1 } },
	Crates = { { 104, -24, 4.2, 0.3 }, { -98, 128, 4, -0.2 } },
	Clay = { { -106, 2, 1.1 }, { 100, 24, 1 } },
	Signs = {
		{ -158, 2, 2, "NET OR WEB? LICK IT." },
		{ 190, -6, 0.6, "TESTED ON GRANDPA" },
	},
}
-- De un salto, a lo alto del macizo del cofre: x, z y adónde
local JUMP = { 210, -10, 158, -44 }

local Island: Common.Island = {} :: any

Island.Top = 12

-- Cuánto hay de arroyo en ese punto, de 0 a 1.
local function water(x: number, z: number): number
	local creek = 0
	for index = 1, #CREEK - 1 do
		creek = math.max(creek, T.path(x, z, CREEK[index], CREEK[index + 1], 9, 23))
	end
	return creek
end

function Island.height(stop: Stop): T.HeightFn
	local land = Layout.ground(stop, { Level = GROUND, Wobble = 30, Seed = 163.53, Beach = 30, Land = M.LeafyGrass })
	return function(x, z)
		local h, material = land(x, z)
		local wet = water(x, z)
		if h > BED then
			h = T.mix(h, BED, wet)
		end
		return h, if wet > 0.06 and material == M.LeafyGrass then M.Ground else material
	end
end

local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local WOOD = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local CORD = { Material = M.Fabric, CanCollide = false, CastShadow = false } :: Build.Options
-- La seda, del color de las telarañas de Kit
local SILK = { Material = M.SmoothPlastic, CanCollide = false, CastShadow = false } :: Build.Options
local PEARL = Tones.Cream:Lerp(Tones.Stone, 0.3)

-- Tejido en rombos dentro de un marco (de 14 a 26 cuerdas). `middle` = su centro, en el plano de X e Y.
local function weave(parent: Instance, middle: CFrame, wide: number, tall: number, step: number, thick: number)
	local w, h = wide / 2, tall / 2
	local count = math.floor((w + h) / step)
	for index = -count, count do
		local shift = index * step
		-- La cuerda x - y = shift, recortada; la otra es su reflejo
		local from, to = math.max(-w, shift - h), math.min(w, shift + h)
		if to - from < 1 then
			continue
		end
		for _, side in { -1, 1 } do
			local a = (middle * at3(side * from, from - shift, 0)).Position
			local b = (middle * at3(side * to, to - shift, 0)).Position
			Build.beam(parent, a, b, thick, thick, Tones.Rope, CORD)
		end
	end
	for _, side in { -1, 1 } do
		Build.part(parent, v3(wide, thick * 1.7, thick * 1.7), middle * at3(0, side * h, 0), Tones.Rope, CORD)
		Build.part(parent, v3(thick * 1.7, tall, thick * 1.7), middle * at3(side * w, 0, 0), Tones.Rope, CORD)
	end
end

-- Aguja de remendar redes, clavada como un poste (6 piezas).
local function needle(parent: Instance, base: CFrame, tall: number, twine: Color3)
	for _, side in { -1, 1 } do
		Build.post(parent, 0.9, tall * 0.84 + 2, base * at3(side * 1.5, -2, 0), Tones.Pale, TRIM)
	end
	Build.part(parent, v3(3.9, 1.3, 0.9), base * at3(0, tall * 0.3, 0), Tones.Pale, TRIM)
	Build.part(parent, v3(2.8, 2.8, 0.9), base * at3(0, tall * 0.84, 0) * A(0, 0, QUARTER / 2), Tones.Pale, TRIM)
	Build.post(parent, 0.8, tall * 0.34, base * at3(0, tall * 0.34, 0), Tones.Pale, TRIM)
	Build.part(parent, v3(4.4, tall * 0.2, 1.7), base * at3(0, tall * 0.42, 0), twine, CORD)
end

-- Bobina de cuerda gigante, puesta de pie (6 piezas). Encima se puede andar.
local function spool(parent: Instance, base: CFrame, radius: number, tall: number, twine: Color3)
	Build.column(parent, radius, 3.6, base * at3(0, -2, 0), Tones.Pale, WOOD)
	Build.column(parent, radius * 0.74, tall - 1.6, base, twine, { Material = M.Fabric, CastShadow = true })
	Build.column(parent, radius, 1.6, base * at3(0, tall - 1.6, 0), Tones.Pale, WOOD)
	Build.column(parent, radius * 0.4, 0.3, base * at3(0, tall, 0), Tones.Timber, TRIM)
	for _, height in { 0.36, 0.64 } do
		local loop = base * at3(0, tall * height, 0) * A(0.05, 0, 0.04)
		Build.column(parent, radius * 0.78, 0.8, loop, twine:Lerp(Tones.Ink, 0.24), CORD)
	end
end

-- Un retrete de tablas, con la luz puesta (9 piezas). La puerta mira a -Z.
local function outhouse(parent: Instance, base: CFrame)
	Build.part(parent, v3(8, 12, 8), base * at3(0, 6, 0), Tones.Teal:Lerp(Tones.Timber, 0.2), WOOD)
	Build.part(parent, v3(10.6, 1.2, 10.6), base * at3(0, 12.6, 0) * A(0.12, 0, 0), Tones.Roof[1], TRIM)
	Village.door(parent, base * at3(0, 0.6, -4.1), 4, 7.6, Tones.Maroon, true)
	Build.part(parent, v3(1.5, 1.5, 0.6), base * at3(0, 10.2, -4.1) * A(0, 0, QUARTER / 2), Tones.Pane, {
		Material = M.Neon,
		CanCollide = false,
		CastShadow = false,
	})
end

-- Vueltas de cuerda (o de seda) alrededor de un barco de Village.ship, para que no se caiga (12 piezas).
local function wrap(parent: Instance, deck: CFrame, scale: number, tone: Color3, options: Build.Options)
	local outline = { { -12.8, 4 }, { 12.8, 4 }, { 12.8, -3.6 }, { 4, -15.6 }, { -4, -15.6 }, { -12.8, -3.6 } }
	for _, z in { -9, 9 } do
		for index, corner in outline do
			local next = outline[index % #outline + 1]
			-- Un poco de través: así se nota que está enrollada
			local a = v3(corner[1], corner[2], z + corner[1] * 0.2) * scale
			local b = v3(next[1], next[2], z + next[1] * 0.2) * scale
			Build.beam(parent, deck * a, deck * b, 0.9, 0.9, tone, options)
		end
	end
end

-- La red colosal, entre dos palos y de cara al muelle: a la izquierda, de cuerda; a la derecha, de seda. Devuelve la punta
-- del palo del norte.
local function bigNet(place: Layout.Layout, folder: Folder): Vector3
	local model = Build.model(folder, "RedColosal")
	local north, south = place:spot(MAST_NORTH.X, MAST_NORTH.Y), place:spot(MAST_SOUTH.X, MAST_SOUTH.Y)
	for index, foot in { north, south } do
		local out = if index == 1 then -1 else 1
		local pole = at3(foot) * A(out * 0.03, 0, 0)
		Build.column(model, 3.2, MAST * 0.56 + 4, pole * at3(0, -4, 0), Tones.Wood, WOOD)
		Build.column(model, 2.2, MAST * 0.5, pole * at3(0, MAST * 0.52, 0), Tones.Wood:Lerp(Tones.Pale, 0.4), WOOD)
		for _, height in { 0.04, 0.5, 0.86 } do
			Build.column(model, 3.7, 1.3, pole * at3(0, MAST * height, 0), Tones.Iron, IRON)
		end
		Build.column(model, 6, 1.2, pole * at3(0, MAST * 0.92, 0), Tones.Pale, TRIM)
		Build.column(model, 6.4, 2.6, pole * at3(0, MAST * 0.92 + 1.2, 0), Tones.Timber, TRIM)
		-- Sus vientos
		for _, side in { -1, 1 } do
			local peg = Build.onGround(foot.X + side * 30, foot.Z + out * 14)
			Build.beam(model, foot + UP * MAST * 0.8, peg, 0.5, 0.5, Tones.Rope, CORD)
			Build.post(model, 1.4, 4, at3(peg - UP * 2) * A(0, 0, side * 0.3), Tones.Timber, TRIM)
		end
	end

	local heart = place:at(MIDDLE.X, HEART, MIDDLE.Y)
	local reach = (south.Z - north.Z) / 2
	local function tip(height: number, side: number): Vector3
		return v3(heart.X, GROUND + height, heart.Z + side * reach)
	end
	-- De un cabo a otro, `rings` hilos con su comba hacia el centro
	local function panel(from: Vector3, to: Vector3, rings: number, silk: boolean)
		local tone, options, thick = Tones.Rope, CORD, 1
		if silk then
			tone, options, thick = PEARL, SILK, 0.6
		end
		for ring = 1, rings do
			local share = 0.14 + 0.78 * ring / rings
			local a, b = heart:Lerp(from, share), heart:Lerp(to, share)
			local middle = heart:Lerp((a + b) / 2, if silk then 0.93 else 1)
			if silk then
				Build.beam(model, a, middle, thick, thick, tone, options)
				Build.beam(model, middle, b, thick, thick, tone, options)
			else
				Build.beam(model, a, b, thick, thick, tone, options)
			end
		end
	end
	local top, bottom = tip(MAST * 0.88, 0), tip(13, 0)
	local ours = { bottom, tip(16, -0.95), tip(HEART, -0.96), tip(MAST * 0.96, -0.97), top }
	local theirs = { top, tip(MAST * 0.96, 0.97), tip(HEART, 0.96), tip(16, 0.95), bottom }
	for index = 1, 4 do
		panel(ours[index], ours[index + 1], 4, false)
		panel(theirs[index], theirs[index + 1], 6, true)
		Build.beam(model, heart, ours[index], 1.4, 1.4, Tones.Rope, CORD)
		for _, share in { 0.335, 0.725 } do
			local cork = at3(heart:Lerp(ours[index], share) - UP * 1.6) * A(0.2, index, 0.3)
			Village.buoy(model, cork, Layout.paint(index))
		end
		if index > 1 then
			Build.beam(model, heart, theirs[index], 0.9, 0.9, PEARL, SILK)
		end
	end
	Build.beam(model, heart, top, 1.4, 1.4, Tones.Rope, CORD)
	Build.beam(model, ours[4], top, 1.2, 1.2, Tones.Rope, CORD)
	Build.beam(model, top, theirs[2], 1.2, 1.2, Tones.Rope, CORD)

	-- Lo que ha pescado, un poco por delante
	local front = heart - EAST * 8
	local big = at3(front + v3(0, 19, -22)) * A(0.42, 0, 0.42)
	Village.ship(model, big, { Paint = Tones.Maroon, Name = "LUCKY CATCH", Scale = 0.82, Mast = 26 })
	wrap(model, big, 0.82, Tones.Rope, CORD)
	local small = at3(front + v3(0, -16, 27)) * A(0, math.pi, 0) * A(-0.5, 0, -0.5)
	Village.ship(model, small, { Paint = Tones.Teal, Name = "JUST LOOKING", Scale = 0.56, Mast = 28 })
	wrap(model, small, 0.56, PEARL, SILK)
	Village.dinghy(model, at3(front + v3(2, 26, 36)) * A(0.5, 0.4, 1.1), Tones.Mustard)
	outhouse(model, at3(front + v3(3, -24, -32)) * A(0, QUARTER, 0) * A(-0.12, 0, 0.3))
	local sign = CFrame.lookAlong(place:at(MIDDLE.X - 3, 35, MIDDLE.Y), WEST) * A(0, 0, 0.03)
	Village.plaque(model, sign, 48, 9.4, "NET LOSS", Tones.Maroon, "NET LOSS")
	for _, side in { -1, 1 } do
		local hook = (sign * at3(side * 21, 5, 0)).Position
		Build.beam(model, hook, hook + v3(3, 11, 0), 0.7, 0.7, Tones.Rope, CORD)
	end
	return north + UP * MAST * 0.9
end

-- Maniquí de modista, con lo que lleva puesto (6 piezas).
local function mannequin(parent: Instance, base: CFrame, gown: Color3)
	Build.column(parent, 2.2, 0.6, base, Tones.Timber, TRIM)
	Build.post(parent, 0.7, 5, base, Tones.Timber, TRIM)
	Build.part(parent, v3(5.4, 3.2, 4.2), base * at3(0, 5, 0), gown, CORD)
	Build.part(parent, v3(3, 2, 2.4), base * at3(0, 7.4, 0), Tones.Cream, CORD)
	Build.part(parent, v3(4, 1.8, 2.7), base * at3(0, 9.2, 0), Tones.Cream, CORD)
	Build.column(parent, 0.7, 1.4, base * at3(0, 10, 0), Tones.Timber, TRIM)
end

-- El bastidor de Madame Bobbin: la tela, el aro con su tornillo y un bordado a medias. Lo que mide lo dice BossConfig.
local HOOP = BossConfig.costurera.Hoop
local function hoop(place: Layout.Layout, folder: Folder)
	local model = Build.model(folder, "Bastidor")
	local middle = at3(place:at(MIDDLE.X, GROUND + HOOP.Tall, MIDDLE.Y))
	Build.column(model, HOOP.Radius, 1, middle * at3(0, -1, 0), Tones.Cream, { Material = M.Fabric })
	-- Macizo hasta el fondo del arroyo: nadie tiene que poder meterse debajo
	Build.column(model, HOOP.Radius + 1.4, 16, middle * at3(0, -16.2, 0), Tones.Timber, WOOD)
	local rim, sides = HOOP.Radius + 1.6, 20
	for index = 0, sides - 1 do
		local side = middle * A(0, (index + 0.5) / sides * TAU, 0) * at3(0, -0.4, -rim)
		local size = v3(2 * rim * math.tan(math.pi / sides) + 0.3, 1.9, 3.4)
		Build.part(model, size, side, if index % 2 == 0 then Tones.Wood else Tones.Pale:Lerp(Tones.Wood, 0.5), WOOD)
	end
	-- El tornillo que lo aprieta, mirando al muelle
	local screw = middle * A(0, QUARTER, 0) * at3(0, 1.2, -rim - 2.6)
	for _, side in { -1, 1 } do
		Build.part(model, v3(2.4, 4.4, 5), screw * at3(side * 2.8, 0, 0), Tones.Gold, IRON)
	end
	Build.column(model, 0.9, 15, screw * A(0, 0, QUARTER) * at3(0, -7.5, 0), Tones.Iron, IRON)
	Build.part(model, v3(1.2, 6.4, 2.6), screw * at3(7.4, 0, 0) * A(0.5, 0, 0), Tones.Gold, IRON)

	-- El encargo: una corona, y unas letras a las que les falta el final
	local floss = { Material = M.SmoothPlastic, CanCollide = false, CastShadow = false } :: Build.Options
	local cloth = middle * A(0, -QUARTER, 0)
	local crown = { { -15, 6 }, { -17, -9 }, { -8, -1 }, { 0, -13 }, { 8, -1 }, { 17, -9 }, { 15, 6 }, { -15, 6 } }
	for index = 1, #crown - 1 do
		local a, b = crown[index], crown[index + 1]
		Build.beam(model, cloth * v3(a[1], 0.06, a[2]), cloth * v3(b[1], 0.06, b[2]), 1, 0.16, Tones.Maroon, floss)
	end
	for _, jewel in { { -17, -9 }, { 0, -13 }, { 17, -9 } } do
		Build.column(model, 1.7, 0.16, cloth * at3(jewel[1], 0, jewel[2]), Tones.Teal, floss)
	end
	-- En la cara de arriba, lo escrito corre a lo largo de Z
	local words = Build.part(
		model,
		v3(9, 0.1, 56),
		cloth * at3(0, 0.06, 17) * A(0, -QUARTER, 0),
		Tones.Cream,
		{ Transparency = 1, CanCollide = false }
	)
	Build.label(words, Enum.NormalId.Top, "LONG LIVE THE QU", Tones.Maroon)
	Build.solidGround(model)

	-- A los lados, su taller: la entrada queda libre
	for index, spot in { { -2.5, Tones.Maroon }, { -2.85, Tones.Teal }, { -0.5, Tones.Mustard } } :: { { any } } do
		local out = v3(math.sin(spot[1] :: number), 0, math.cos(spot[1] :: number)) * (HOOP.Radius + 11)
		local foot = place:spot(MIDDLE.X + out.X, MIDDLE.Y + out.Z)
		mannequin(folder, Common.facing(foot, middle.Position) * A(0, index * 0.2 - 0.4, 0), spot[2])
	end
	Village.sign(folder, place:frame(MIDDLE.X - 58, MIDDLE.Y - 24, QUARTER - 0.4), "SEWING LESSONS.\nNO MORE SPIDERS")
end

-- Lo que cayó en la red de cada tejado
local CATCHES: { (parent: Instance, spot: CFrame) -> () } = {
	function(parent, spot)
		Village.dinghy(parent, spot * at3(0, 1, 0) * A(0.2, 0.5, 0), Tones.Maroon)
	end,
	function(parent, spot)
		Kit.anchor(parent, spot * A(-1.2, 0.4, 0), 0.34, Tones.Iron)
	end,
	-- El único pez de la isla
	function(parent, spot)
		local body = spot * at3(0, 2.4, 0) * A(0, 0.6, 0.3)
		Build.part(parent, v3(12, 5.6, 2.6), body, Tones.Teal, TRIM)
		Build.part(parent, v3(4.4, 4.4, 2.2), body * at3(-6, 0, 0) * A(0, 0, QUARTER / 2), Tones.Teal, TRIM)
		Build.part(parent, v3(4.6, 4.6, 1), body * at3(8.4, 0, 0) * A(0, 0, QUARTER / 2), Tones.Navy, TRIM)
		for _, side in { -1, 1 } do
			local eye = body * at3(-5.6, 1, side * 1.3) * A(QUARTER, 0, 0)
			Build.column(parent, 0.8, 0.3, eye, Tones.Cream, TRIM)
			Build.column(parent, 0.36, 0.6, eye * at3(0, -0.15, 0), Tones.Ink, TRIM)
		end
	end,
}

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 43, Village.Skins.Gloom)
	place:keep(MIDDLE.X, MIDDLE.Y, HOOP.Radius + 12)
	place:keep(MAST_NORTH.X, MAST_NORTH.Y, 12)
	place:keep(MAST_SOUTH.X, MAST_SOUTH.Y, 12)
	place:keep(JUMP[1], JUMP[2], 14)
	place:keep(JUMP[3], JUMP[4], 10)
	-- Que desde el muelle se vea la red entera
	place:clear(place:at(-206, 0, 26), place:at(-40, 0, 44), 27)
	place:clear(place:at(96, 0, -66), place:at(146, 0, -66), 16)
	-- Una red tendida en cada tejado, con su pesca
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
		local model = Build.model(parent, "RedDeTejado")
		local catch = CATCHES[index % #CATCHES + 1]
		if house.Floors > 1 then
			-- Echada sobre las dos aguas
			local slope = math.atan2(15, 19)
			for _, side in { -1, 1 } do
				local sheet = roof * at3(side * 11.4, 8.6, 0) * A(0, side * QUARTER, 0) * A(slope - QUARTER, 0, 0)
				weave(model, sheet, 30, 27, 8, 0.34)
			end
			catch(model, roof * at3(0, 16.6, 3))
		else
			-- De dos agujas, atrás, a la barandilla
			local back, front = 19, 3.8
			for _, side in { -1, 1 } do
				needle(model, roof * at3(side * 15, 0, 12), back + 4, Layout.paint(index))
			end
			local rise, run = back - front, 28
			local sheet = roof * at3(0, (back + front) / 2, -2.4) * A(math.atan2(run, rise), 0, 0)
			weave(model, sheet, 30, math.sqrt(rise * rise + run * run), 8, 0.34)
			catch(model, roof * at3(if house.Mirror then 6 else -6, 13, 1) * A(-0.4, 0, 0))
		end
	end
	place:build(PLAN)

	-- El cabo que la sujeta pasa por debajo del cofre y acaba en un nudo
	local cable = bigNet(place, folder)
	local chest = place:spot(146, -66) + UP * 0.4
	local along = v3(chest.X - cable.X, 0, chest.Z - cable.Z).Unit
	local tail = chest + along * 9
	Build.beam(folder, cable, chest - along * 9, 1.3, 1.3, Tones.Rope, CORD)
	Build.beam(folder, chest - along * 9.4, tail, 1.3, 1.3, Tones.Rope, CORD)
	Build.part(folder, v3(2.8, 2.8, 2.8), at3(tail + UP * 0.6) * A(0.4, 0.5, 0.3), Tones.Rope, CORD)
	Village.sign(folder, CFrame.lookAlong(place:spot(160, -80), WEST) * A(0, -0.3, 0), "LOAD-BEARING\nCHEST")

	hoop(place, folder)

	-- A la entrada, tres bastidores. El tercero ya no lo tiene claro nadie
	for index, name in { "OURS", "NOT OURS", "???" } do
		local spot = place:frame(-170 + index * 19, 46 + index * 3, 0.5)
		local middle = spot * at3(0, 9.4, 0)
		for _, side in { -1, 1 } do
			Build.post(folder, 1, 17, spot * at3(side * 7.6, -1, 0), Tones.Timber, TRIM)
		end
		if index ~= 2 then
			weave(folder, middle, 14, 12, 4.6, 0.26)
		end
		if index ~= 1 then
			Kit.web(folder, middle * at3(0, 0, -0.3), 6.4)
		end
		Village.plaque(folder, spot * at3(0, 1.8, -0.8), 9, 2.4, name, Tones.Teal)
	end

	-- Bobinas y agujas por el pueblo. La primera sirve de escalón
	for _, spot in
		{ { 127, 150, 8.6, 7 }, { -134, -14, 7, 9 }, { 90, 84, 6, 8 }, { -8, -60, 7, 9 }, { 60, -140, 8, 10 } }
	do
		spool(
			folder,
			place:frame(spot[1], spot[2]),
			spot[3],
			spot[4],
			if spot[3] > 7 then Tones.Rope else Tones.Mustard
		)
		place:keep(spot[1], spot[2], spot[3] + 4)
	end
	for _, spot in { { -210, 4, 1.5 }, { -210, 40, 1.7 }, { -26, -30, 0.6 }, { 186, 40, 0.9 }, { -18, 150, 0.2 } } do
		needle(folder, place:frame(spot[1], spot[2], spot[3]) * A(0.05, 0, 0.06), 24, Tones.Maroon)
	end
	Village.trampoline(folder, place:spot(JUMP[1], JUMP[2]), 7, place:spot(JUMP[3], JUMP[4]))

	-- Y las que no son suyas: entre árboles secos y bajo el puente
	for _, gate in { { -150, 148, 0.5, 20 }, { 86, -178, 1.5, 21 }, { 222, 118, 0.3, 19 } } do
		table.insert(place.Avoid, Common.webTrees(stop, folder, gate[1], gate[2], gate[3], gate[4]))
	end
	Kit.web(folder, at3(place:at(20, TWO - 13, -76)) * A(0, 0.13, 0.2), 12)

	place:plant(43, 42, 26, { Palm = 0.04, Tree = 0, Bush = 0.36, Dead = 0.34, Rock = place.Skin.Stone })
end

return Island
