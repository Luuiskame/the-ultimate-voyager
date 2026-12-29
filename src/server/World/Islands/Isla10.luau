--!strict
-- Isla 10, Top Hat Isle: una feria de magia de puerto en la que todo salió regular. La casa serrada por la mitad sigue sin
-- pegar, el conejo dimitió y lo sustituye uno de madera, y del baúl de las fugas todavía no ha salido nadie. Aquí hasta las
-- casas llevan chistera.
--
-- La guarida es La Carpa, a rayas, donde actúa El Gran Pulpini. Se sube por una escalera de naipes gigantes.
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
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
local WEST, SOUTH = -Vector3.xAxis, Vector3.zAxis

local GROUND = 7
local ONE, TWO, THREE = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2, GROUND + Kit.STOREY * 3
local LAIR: Common.Lair = {
	At = Vector2.new(46, -20),
	Floor = 42,
	Rim = 50,
	Bowl = 66,
	In = 74,
	Out = 88,
	Cone = 104,
}
-- Los naipes, hasta el borde: ángulo desde el centro de la carpa, distancia y altura.
local CLIMB = { { 2.2, 132, 16 }, { 2.42, 126, 26 }, { 2.64, 118, 36 }, { 2.86, 110, 46 }, { 3.08, 98, 55 } }
local POLES, POLE_REACH, POLE_TOP = 12, 63, 27
-- La casa serrada son dos: la mitad de la izquierda y la de la derecha, según se mira desde el muelle.
local LEFT, RIGHT = 3, 4

local PLAN: Layout.Plan = {
	Slope = { Lair = LAIR, Tiers = { { 112, THREE }, { 134, TWO }, { 156, ONE } }, Open = { { 2.64, 0.64 } } },
	Blocks = {
		-- Al noroeste, al sureste, al norte y al este
		{ -84, -144, 96, 80, ONE },
		{ -84, -150, 64, 54, TWO },
		{ 156, 108, 76, 60, ONE },
		{ 162, 112, 48, 40, TWO },
		{ 10, -192, 40, 34, ONE },
		{ 208, -86, 54, 58, ONE },
		-- Medios escalones
		{ -62, -113, 20, 18, 28, ONE },
		{ 128, 108, 20, 22, 28, ONE },
		{ 208, -127, 26, 24, 14, GROUND },
	},
	Crags = {
		{ -226, 96, 26, 22, 8, 0.3 },
		{ -212, -124, 28, 22, 9, -0.24 },
		{ 104, 244, 28, 22, 8, 0.4 },
		{ 238, 112, 26, 22, 9, 0.2 },
	},
	Ramps = {
		{ -176, -118, -132, -118, 14 },
		{ 176, 34, 176, 78, 14 },
	},
	Bridges = {
		{ -36, -168, -10, -186 },
	},
	Lodges = {
		{
			X = -100,
			Z = -86.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Teal,
			Note = "HE PULLED US OUT OF A HAT.",
		},
		{
			X = -159,
			Z = -160,
			Door = WEST,
			Floors = 2,
			Wall = 2,
			Paint = Tones.Navy,
			Note = "MY SOCKS VANISHED FIRST.",
			Bridge = { -132, -168 },
		},
		{
			X = -92,
			Z = 112,
			Door = WEST,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Maroon,
			Note = "HALF PRICE. HALF HOUSE.",
		},
		{
			X = -92,
			Z = 170,
			Door = WEST,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "DIDN'T FEEL A THING.",
		},
		{
			X = 100.5,
			Z = 108,
			Door = WEST,
			Floors = 1,
			Wall = 5,
			Paint = Tones.Navy,
			Note = "THE HAT IS WATCHING.",
		},
		{
			X = 150,
			Z = 165,
			Door = SOUTH,
			Floors = 2,
			Wall = 3,
			Paint = Tones.Teal,
			Mirror = true,
			Note = "THE RABBIT OWES ME RENT.",
			Bridge = { 142, 138 },
		},
	},
	Loot = { { -106, -168 }, { 176, 122 }, { 222, -98 } },
	Paths = {
		{ -216, 30, -150, 44 },
		{ -150, 44, -62, 66 },
		{ -140, 40, -128, 0 },
		{ -128, 60, -128, 106 },
		{ -110, -4, -102, -62 },
	},
	Fences = {
		{ { -129, -130 }, { -129, -144 }, { -129, -158 } },
		{ { 154, 135 }, { 168, 135 }, { 180, 135 }, { 191, 135 } },
		{ { 124, 81 }, { 138, 81 }, { 152, 81 }, { 164, 81 } },
	},
	Beds = {
		{ -204, 46 },
		{ -118, 78 },
		{ -78, 48 },
		{ -76, -62 },
		{ -154, 22 },
		{ 60, 132 },
		{ 126, 194 },
		{ 214, -44 },
	},
	Pots = { { -212, -2, 3 }, { 236, 60, 3 }, { 16, 226, 4 } },
	Boats = { { -224, 68, 0.6, Tones.Teal, true }, { -206, -84, -0.8, Tones.Maroon } },
	Lamps = {
		{ -164, 20, 2.6 },
		{ -124, 90, 1.2 },
		{ -120, -50, 0 },
		{ 72, 118, 1.2 },
		{ 118, 190, 0.3 },
		{ 194, 44, 0.3 },
		{ -58, -128, 2.2 },
	},
	Barrels = { { -118, 188, 1.1 }, { 124, 122, 1.2 }, { 196, -50, 1.1 } },
	Crates = { { -70, -96, 4.2, 0.3 }, { 80, 86, 4.2, -0.3 }, { -112, -112, 4.2, 0.2 } },
	Clay = { { -126, 196, 1.1 }, { 176, 188, 1 } },
	Signs = {
		{ -196, 52, 1.9, "NOTHING UP OUR SLEEVES. JUST TENTACLES." },
		{ -64, 76, 1.7, "PICK A CARD. STEP ON IT." },
	},
}

local Island: Common.Island = {} :: any

Island.Top = 58

function Island.height(stop: Stop): T.HeightFn
	return Layout.ground(stop, {
		Level = GROUND,
		Wobble = 27,
		Seed = 143.9,
		Beach = 34,
		Land = M.Grass,
		Lair = LAIR,
		Floor = M.Sandstone,
		Rim = M.Rock,
	})
end

local WOOD = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local SOFT = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local FELT = { Material = M.SmoothPlastic, CastShadow = true } :: Build.Options
-- La lona de la carpa no estorba a la cámara ni a los tiros
local CLOTH = { Material = M.SmoothPlastic, CanCollide = false, CanQuery = false, CastShadow = false } :: Build.Options

local RED = Tones.Red:Lerp(Tones.Maroon, 0.4)
local CREAM = Tones.Cream:Lerp(Tones.Pale, 0.3)
local STEEL = Tones.Cream:Lerp(Tones.Stone, 0.7)
local GILT = Tones.Gold:Lerp(Tones.Timber, 0.34)
local FESTIVE = { Tones.Maroon, Tones.Mustard, Tones.Teal, Tones.Cream }

-- Piezas de feria -------------------------------------------------------------------------------------------

-- Chistera (4 piezas). `base` = centro del ala, por debajo.
local function topHat(parent: Instance, base: CFrame, radius: number, band: Color3, o: Build.Options)
	Build.column(parent, radius * 1.65, radius * 0.16, base, Tones.Navy, o)
	Build.column(parent, radius, radius * 1.5, base, Tones.Navy, o)
	Build.column(parent, radius * 1.08, radius * 0.7, base * at3(0, radius * 1.4, 0), Tones.Navy, o)
	Build.column(parent, radius * 1.05, radius * 0.42, base * at3(0, radius * 0.16, 0), band, o)
end

-- Ojo que mira a -Z (2 piezas)
local function eye(parent: Instance, spot: CFrame, radius: number)
	local face = spot * A(-QUARTER, 0, 0)
	Build.column(parent, radius, 0.4, face, Tones.Cream, SOFT)
	Build.column(parent, radius * 0.5, 0.6, face * at3(radius * 0.3, 0, 0), Tones.Ink, SOFT)
end

-- Banderines entre dos puntos (1 pieza más 1 cada 9 studs)
local function bunting(parent: Instance, from: Vector3, to: Vector3)
	Build.beam(parent, from, to, 0.3, 0.3, Tones.Rope, SOFT)
	local count = math.floor((to - from).Magnitude / 9)
	for index = 1, count do
		local spot = CFrame.lookAt(from:Lerp(to, (index - 0.5) / count), to)
		Build.part(parent, v3(0.3, 3.8, 4), spot * at3(0, -1.9, 0) * A(math.pi, 0, 0), FESTIVE[index % 4 + 1], {
			Material = M.SmoothPlastic,
			Shape = Enum.PartType.Wedge,
			CanCollide = false,
			CastShadow = false,
		})
	end
end

-- Pañuelos anudados que no se acaban nunca (1 pieza cada 5 studs)
local function scarf(parent: Instance, from: Vector3, to: Vector3, sag: number)
	local count = math.round((to - from).Magnitude / 5)
	local function point(t: number): Vector3
		return from:Lerp(to, t) - v3(0, sag * 4 * t * (1 - t), 0)
	end
	for index = 1, count do
		Build.beam(parent, point((index - 1) / count), point(index / count), 0.4, 2.4, FESTIVE[index % 4 + 1], SOFT)
	end
end

-- Lona a rayas acabada en pico: el tejado de pizarra del pueblo, repintado (2 piezas por lado)
local function canopy(parent: Instance, frame: CFrame, radius: number, rise: number, sides: number, paint: Color3)
	local model = Build.model(parent, "Lona")
	Village.spire(model, frame, radius, rise, sides)
	for index, child in model:GetChildren() do
		local sheet = child :: BasePart
		sheet.Material = M.SmoothPlastic
		sheet.Color = if math.ceil(index / 2) % 2 == 0 then CREAM else paint
	end
end

-- Carpita de seis palos con su cartel (unas 30 piezas). Se entra por -Z.
local function booth(parent: Instance, base: CFrame, paint: Color3, text: string): Model
	local model = Build.model(parent, "Carpita")
	Build.column(model, 9, 1, base * at3(0, -0.6, 0), Tones.Pale, { Material = M.WoodPlanks })
	local feet: { Vector3 } = {}
	for index = 0, 5 do
		local foot = base * A(0, (index + 0.5) / 6 * TAU, 0) * at3(0, 0.4, -8.2)
		Build.post(model, 0.9, 11.6, foot, if index % 2 == 0 then paint else CREAM, TIMBER)
		table.insert(feet, foot.Position)
	end
	for index, from in feet do
		local to = feet[index % 6 + 1]
		Build.beam(
			model,
			from + v3(0, 10.8, 0),
			to + v3(0, 10.8, 0),
			0.4,
			1.8,
			if index % 2 == 0 then paint else CREAM,
			SOFT
		)
		-- Por detrás, cerrada
		if index >= 2 and index <= 4 then
			local wall = if index % 2 == 0 then CREAM else paint
			Build.beam(model, from + v3(0, 5, 0), to + v3(0, 5, 0), 0.4, 10, wall, { Material = M.SmoothPlastic })
		end
	end
	canopy(model, base * at3(0, 12, 0), 10.6, 8, 6, paint)
	Build.ball(model, 1.6, (base * at3(0, 20.4, 0)).Position, GILT, IRON)
	Village.plaque(model, base * at3(0, 9.2, -9) * A(0, 0, 0.02), 13.6, 3.6, text, Tones.Teal)
	return model
end

-- Conejo de madera en una chistera boca arriba, grande como una casa (unas 30 piezas). Mira a -Z.
local function rabbit(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Conejo")
	Build.column(model, 11, 9, base * at3(0, -1.4, 0), Tones.Navy, FELT)
	Build.column(model, 10, 16, base * at3(0, 6, 0), Tones.Navy, FELT)
	Build.column(model, 10.5, 4.2, base * at3(0, 16.4, 0), RED, FELT)
	Build.column(model, 16.5, 1.8, base * at3(0, 20.6, 0), Tones.Navy, FELT)
	Build.column(model, 9.6, 0.3, base * at3(0, 22.3, 0), Tones.Ink, SOFT)
	local head = base * at3(0, 28, 0) * A(0.06, 0, 0.05)
	local fur, inner = Tones.Cream:Lerp(Tones.Pale, 0.4), Tones.Clay:Lerp(Tones.Maroon, 0.3)
	Build.part(model, v3(11.4, 11, 9.4), head, fur, WOOD)
	Build.part(model, v3(8, 4.6, 2.4), head * at3(0, -2.4, -5.4), fur, WOOD)
	Build.part(model, v3(1.8, 1.3, 1.2), head * at3(0, -0.6, -6.6), Tones.Maroon, SOFT)
	for _, side in { -1, 1 } do
		eye(model, head * at3(side * 3, 2.2, -4.7), 1.5)
		Build.part(model, v3(1.3, 2.4, 0.6), head * at3(side * 0.75, -5.2, -6), Tones.Cream, SOFT)
		-- Las manos, en el ala
		Build.part(model, v3(3.4, 2.6, 4.6), base * at3(side * 7.6, 23.4, -12), fur, WOOD)
	end
	-- Una oreja tiesa y la otra doblada
	local ear = head * at3(-3.2, 5, 0.6) * A(0, 0, 0.1)
	Build.part(model, v3(3.8, 17, 1.8), ear * at3(0, 8.5, 0), fur, WOOD)
	Build.part(model, v3(2, 13, 0.6), ear * at3(0, 8.6, -0.8), inner, SOFT)
	local bent = head * at3(3.2, 5, 0.6) * A(0, 0, -0.16)
	Build.part(model, v3(3.8, 10, 1.8), bent * at3(0, 5, 0), fur, WOOD)
	Build.part(model, v3(2, 8.4, 0.6), bent * at3(0, 5.2, -0.8), inner, SOFT)
	Build.part(model, v3(3.8, 8.4, 1.8), bent * at3(0, 9.8, 0) * A(0, 0, -1.9) * at3(0, 4, 0), fur, WOOD)
	-- El clavo que se ve, para que quede claro que es de madera
	Build.part(model, v3(5, 3, 0.5), head * at3(3.2, -3.4, -4.9) * A(0, 0, 0.3), Tones.Crate, TRIM)
	Village.sign(model, base * at3(0, 0, -15.6), "TEMPORARY RABBIT. REAL ONE QUIT.")
	scarf(model, (base * at3(-15, 21.6, 3)).Position, (base * at3(-40, 11, -16)).Position, 7)
	Build.post(model, 1.2, 12, base * at3(-40, -0.6, -16), Tones.Timber, TIMBER)
end

-- Baúl de las fugas, con sus cadenas y su escapista dentro (unas 25 piezas). Mira a -Z.
local function trunk(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Baul")
	Build.part(model, v3(20, 9, 12), base * at3(0, 4, 0), Tones.Maroon, WOOD)
	Build.part(model, v3(19, 1.6, 11), base * at3(0, 9, 0), Tones.Ink, SOFT)
	local lid = base * at3(0, 11.4, 0.4) * A(0.05, 0, 0)
	Build.part(model, v3(20.4, 3.6, 12.4), lid, Tones.Maroon, WOOD)
	Build.part(model, v3(20.4, 1.6, 8.6), lid * at3(0, 2.4, 0), Tones.Maroon, WOOD)
	for _, x in { -8.6, 0, 8.6 } do
		Build.part(model, v3(1.6, 9.2, 12.5), base * at3(x, 4, 0), Tones.Iron, IRON)
		Build.part(model, v3(1.6, 3.8, 12.9), lid * at3(x, 0, 0), Tones.Iron, IRON)
	end
	for _, side in { -1, 1 } do
		eye(model, base * at3(6.2 + side * 0.8, 9.1, -5.7), 0.76)
		-- Las cadenas, en cruz
		local from, to = base * at3(side * -10.4, 1, -6.6), base * at3(side * 10.4, 13, -6.6)
		Build.beam(model, from.Position, to.Position, 0.9, 0.9, STEEL, IRON)
	end
	Build.part(model, v3(4, 3.8, 1.6), base * at3(0, 6.6, -7.4), GILT, IRON)
	Build.part(model, v3(0.8, 1.6, 0.4), base * at3(0, 6.2, -8.2), Tones.Ink, SOFT)
	for _, side in { -1, 1 } do
		Build.post(model, 1.1, 6, base * at3(side * 6, 14, 0), Tones.Timber, TIMBER)
	end
	Village.plaque(model, base * at3(0, 19.4, -0.6) * A(0, 0, -0.04), 17, 4.6, "ESCAPE ACT. STILL INSIDE.", Tones.Teal)
end

-- Peana vacía con su cordón y su único admirador (unas 20 piezas). Se lee desde -Z.
local function nobody(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Peana")
	Build.part(model, v3(5, 6.4, 5), base * at3(0, 2.6, 0), Tones.Stone, { Material = M.Slate })
	Build.part(model, v3(6, 0.8, 6), base * at3(0, 6.2, 0), Tones.Slab, { Material = M.Slate })
	local corners = { v3(-6, 0, -6), v3(6, 0, -6), v3(6, 0, 6), v3(-6, 0, 6) }
	for index, corner in corners do
		local foot = base * at3(corner)
		local near = base * at3(corners[index % 4 + 1])
		Build.post(model, 0.6, 3.6, foot, Tones.Timber, TIMBER)
		Build.beam(model, foot.Position + v3(0, 3, 0), near.Position + v3(0, 3, 0), 0.4, 0.4, RED, SOFT)
	end
	Village.plaque(model, base * at3(0, 4.5, -2.9), 8, 2.4, "THE INVISIBLE GULL", Tones.Navy)
	Kit.gull(model, base * at3(-8.4, 0, -9) * A(0, -2.4, 0), 1.4)
end

-- Varita clavada en el suelo (4 piezas)
local function wand(parent: Instance, base: CFrame)
	Build.column(parent, 1.1, 26, base, Tones.Ink, FELT)
	for _, height in { 3, 21.6 } do
		Build.column(parent, 1.25, 4.6, base * at3(0, height, 0), Tones.Cream, FELT)
	end
	Build.column(parent, 2.6, 0.8, at3(base.Position + v3(0, 1.6, 0)), Tones.Clay, { Material = M.Ground })
end

-- Serrucho del tamaño de un mástil (unas 20 piezas). `base` = la punta; se ve de plano desde -Z.
local function saw(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Serrucho")
	local tall = 36
	Build.part(model, v3(5, tall, 0.6), base * at3(0, tall / 2, 0), STEEL, { Material = M.Metal, CastShadow = true })
	-- Una cuña boca abajo la ensancha hacia el mango
	local flare = CFrame.fromMatrix(v3(4.5, tall / 2, 0), -Vector3.zAxis, -Vector3.yAxis, -Vector3.xAxis)
	Build.part(model, v3(0.6, tall, 4), base * flare, STEEL, {
		Material = M.Metal,
		Shape = Enum.PartType.Wedge,
		CastShadow = true,
	})
	for index = 0, 10 do
		local tooth = base * at3(-2.6, 2 + index * 3.2, 0) * A(0, 0, QUARTER / 2)
		Build.part(model, v3(1.9, 1.9, 0.5), tooth, STEEL, IRON)
	end
	local grip = base * at3(1.6, tall + 4, 0)
	for _, bar in { { -3.8, 0, 2.6, 10.6 }, { 3.8, 0, 2.6, 10.6 }, { 0, -4.2, 6, 2.8 }, { 0, 4.2, 6, 2.6 } } do
		Build.part(model, v3(bar[3], bar[4], 2.2), grip * at3(bar[1], bar[2], 0), Tones.Wood, WOOD)
	end
	for _, side in { -1, 1 } do
		Build.column(model, 0.7, 2.8, grip * at3(side * 1.8, -4.2, -1.4) * A(QUARTER, 0, 0), GILT, IRON)
	end
end

-- Media casa: su cartel, el canto recién serrado y, en la azotea, media caja de mago. En una mitad asoma la cabeza y en la
-- otra, los pies (unas 35 piezas).
local function halfHouse(parent: Instance, roof: CFrame, left: boolean)
	local model = Build.model(parent, "MediaCasa")
	-- El corte cae a la derecha de la mitad izquierda: en su marco, hacia -X
	local cut = if left then -1 else 1
	for index = 0, 4 do
		local tooth = roof * at3(cut * 20.6, -12.4 + index * 2.9, 0) * A(0, 0, QUARTER / 2)
		Build.part(model, v3(2.1, 2.1, 33.6), tooth, Tones.Crate, TRIM)
	end
	local text = if left then "THE OTHER HALF →" else "← THE OTHER HALF"
	Village.plaque(model, roof * at3(0, -0.6, -17.4) * A(0, 0, cut * -0.02), 18, 3, text, Tones.Teal)

	local box = roof * at3(cut * 10.6, 5.6, -8)
	Build.part(model, v3(19, 7.4, 8), box, Tones.Navy, WOOD)
	for _, height in { -3.6, 3.6 } do
		Build.part(model, v3(19.6, 1, 8.8), box * at3(0, height, 0), GILT, TRIM)
	end
	for _, x in { -6, 6 } do
		Build.part(model, v3(1.6, 2, 7), box * at3(x, -4.8, 0), Tones.Timber, TIMBER)
		for turn = 0, 1 do
			local star = box * at3(x * 0.75, 0, -4.1) * A(0, 0, turn * QUARTER / 2)
			Build.part(model, v3(2.8, 2.8, 0.4), star, Tones.Mustard, SOFT)
		end
	end
	for index = -1, 1 do
		local tooth = box * at3(cut * 9.6, index * 2.4, 0) * A(0, 0, QUARTER / 2)
		Build.part(model, v3(1.7, 1.7, 8.2), tooth, Tones.Crate, TRIM)
	end
	local out = box * at3(cut * -9.5, 0, 0)
	if left then
		local head = out * at3(4.4, 1, -0.4) * A(0, -0.2, 0.1)
		Build.part(model, v3(3, 3.6, 3.6), out * at3(1.2, 0.2, 0), Tones.Cream, SOFT)
		Build.part(model, v3(5, 5, 5.4), head, Tones.Cream, FELT)
		Build.part(model, v3(1.8, 1.6, 4), head * at3(0, -0.7, -4.4), Tones.Mustard, SOFT)
		for _, side in { -1, 1 } do
			Build.part(model, v3(0.9, 1.1, 0.4), head * at3(side * 1.5, 0.9, -2.7), Tones.Ink, SOFT)
			Build.part(model, v3(0.8, 2.6, 2), out * at3(1.4, -1.6, -2.4 + side * 1.1) * A(side * 0.4, 0, 0), RED, SOFT)
		end
		topHat(model, head * at3(0.3, 2.4, 0) * A(0, 0, -0.16), 1.9, RED, SOFT)
	else
		for _, side in { -1, 1 } do
			local foot = out
				* at3(side * 0.8 - 5.8, 1.4 + side * 1.2, side * 2.6)
				* A(side * 0.2, 0, 0)
				* A(0, side * -0.5, 0)
			Build.part(model, v3(5.4, 1.4, 1.4), out * at3(-2.4, -1, side * 2), Tones.Mustard, SOFT)
			Build.part(model, v3(1.2, 5, 4), foot, Tones.Mustard, FELT)
			for toe = -1, 1 do
				Build.part(
					model,
					v3(1.2, 3.2, 1.2),
					foot * at3(0, 3.4, toe * 1.6) * A(toe * 0.26, 0, 0),
					Tones.Mustard,
					SOFT
				)
			end
		end
	end
end

-- Sitio del jefe --------------------------------------------------------------------------------------------

local function bigTop(stop: Stop, folder: Instance)
	local home = stop.Center + v3(LAIR.At.X, LAIR.Floor, LAIR.At.Y)
	local tent = Build.model(folder, "Carpa")
	local tops: { Vector3 } = {}
	for index = 0, POLES - 1 do
		local color = if index % 2 == 0 then RED else CREAM
		local angle = index / POLES * TAU
		local foot = home + v3(math.cos(angle), 0, math.sin(angle)) * POLE_REACH
		Build.post(tent, 1.8, POLE_TOP + 6, at3(foot - v3(0, 5, 0)), color, TIMBER)
		table.insert(tops, foot + v3(0, POLE_TOP + 1, 0))
		-- Cada paño va de un palo al siguiente, en dos trozos
		local middle = (index + 0.5) / POLES * TAU
		local way = v3(math.cos(middle), 0, math.sin(middle))
		for _, piece in { { 65, 27, 42, 37, 35 }, { 42, 37, 17, 50, 23 } } do
			local low = home + way * piece[1] + v3(0, piece[2], 0)
			local high = home + way * piece[3] + v3(0, piece[4], 0)
			Build.beam(tent, low, high, piece[5], 0.5, color, CLOTH)
		end
	end
	for index = 1, POLES, 2 do
		bunting(tent, tops[index], tops[index % POLES + 1])
	end
	-- La carpa también lleva la suya: tapa el agujero de arriba
	topHat(tent, at3(home + v3(0, 50, 0)) * A(0.05, 0, 0.07), 13, RED, CLOTH)
end

-- Dibujo de cada naipe, del as al cinco (de 3 a 6 piezas). `face` = centro de la carta, por arriba.
local function suit(parent: Instance, face: CFrame, index: number)
	local ink = if index % 2 == 0 then Tones.Ink else RED
	local function dot(x: number, z: number, radius: number)
		Build.column(parent, radius, 0.3, face * at3(x, -0.1, z), ink, SOFT)
	end
	local diamond = face * at3(0, 0.05, 0) * A(0, QUARTER / 2, 0)
	if index == 2 then
		-- Trébol
		dot(-1.9, 0, 1.7)
		dot(0.6, -1.9, 1.7)
		dot(0.6, 1.9, 1.7)
		Build.part(parent, v3(4.4, 0.3, 0.9), face * at3(2, 0.05, 0), ink, SOFT)
	elseif index == 3 or index == 4 then
		-- Corazón, y del revés, pica
		local way = if index == 3 then -1 else 1
		Build.part(parent, v3(3.8, 0.3, 3.8), diamond, ink, SOFT)
		dot(way * 1.35, -1.35, 1.9)
		dot(way * 1.35, 1.35, 1.9)
		if index == 4 then
			Build.part(parent, v3(3.4, 0.3, 0.9), face * at3(3, 0.05, 0), ink, SOFT)
		end
	else
		Build.part(parent, v3(4.8, 0.3, 4.8), diamond, ink, SOFT)
	end
	for _, corner in { -1, 1 } do
		local tag = face * at3(corner * 7, 0.02, corner * 4.6) * A(0, (1 - corner) * QUARTER, 0)
		local paper = Build.part(parent, v3(3, 0.2, 3.4), tag, CREAM, SOFT)
		Build.label(paper, Enum.NormalId.Top, if index == 1 then "A" else tostring(index), ink)
	end
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 103)
	for _, spot in
		{
			{ -140, -30, 22 },
			{ -184, -2, 14 },
			{ -176, 82, 22 },
			{ -104, 30, 12 },
			{ -92, 141, 14 },
			{ 212, 66, 14 },
			{ 66, -216, 18 },
			{ -66, -168, 9 },
		}
	do
		place:keep(spot[1], spot[2], spot[3])
	end
	-- Que nada tape los naipes, el conejo ni la casa serrada
	place:clear(place:at(-214, 0, 30), place:at(-60, 0, 60), 18)
	place:keep(-88, 24, 38)
	place:clear(place:at(-206, 0, 12), place:at(-150, 0, -20), 16)
	place:clear(place:at(-190, 0, 70), place:at(-120, 0, 141), 22)
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
		if index == LEFT or index == RIGHT then
			halfHouse(parent, roof, index == LEFT)
			return
		end
		local spot = roof * at3(if house.Mirror then 9.4 else -9.4, 0, 3) * A(0.04, 0, 0.1)
		if house.Floors > 1 then
			spot = roof * at3(0, 15.1, -5) * A(-0.06, 0, if house.Mirror then -0.14 else 0.14)
		end
		local radius = if house.Floors > 1 then 5.8 else 4.6
		if index == 5 then
			-- Alguien mira por debajo del ala
			spot = roof * at3(-9.4, 2.4, 3) * A(0.24, 0, 0)
			Build.column(parent, 4, 3, roof * at3(-9.4, 0, 3), Tones.Ink, SOFT)
			for _, side in { -1, 1 } do
				eye(parent, roof * at3(-9.4 + side * 1.7, 1.7, -1.1), 1.2)
			end
		end
		topHat(parent, spot, radius, if house.Paint == Tones.Navy then Tones.Mustard else house.Paint, FELT)
		if index == 1 then
			Kit.gull(parent, spot * at3(0, radius * 2.1, 0), 1.5)
		end
	end
	place:build(PLAN)

	bigTop(stop, folder)
	Common.climb(stop, folder, LAIR, CLIMB, place.Avoid, function(frame, drop, index)
		Build.part(folder, v3(19, 1.4, 14), frame * at3(0, -0.7, 0), CREAM, {
			Material = M.SmoothPlastic,
			CastShadow = true,
		})
		suit(folder, frame, index)
		Build.post(folder, 2.2, drop, frame * at3(0, -drop - 1.4, 0), Tones.Timber, TIMBER)
	end)
	local gate = Common.ring(LAIR, 3.08, 81)
	local inward = Common.facing(place:spot(gate.X, gate.Y), place:spot(LAIR.At.X, LAIR.At.Y))
	Village.arch(folder, inward * A(0, math.pi, 0), 28, "ONE NIGHT ONLY. EVERY NIGHT.", "EXIT. CHECK YOUR POCKETS.")

	rabbit(folder, place:frame(-140, -30, 2.1))
	saw(folder, place:frame(-93, 141, 1.57) * at3(-3, -2, 0) * A(0, 0, -0.1))
	Build.column(folder, 7, 0.9, place:frame(-93, 141) * at3(0, -0.2, 0), Tones.Crate, { Material = M.Sand })
	Build.column(folder, 4.4, 1.8, place:frame(-92, 140) * at3(0, -0.2, 0), Tones.Crate, { Material = M.Sand })
	nobody(folder, place:frame(-104, 30, 2.3))
	trunk(folder, place:frame(66, -216, 1.2))
	wand(folder, place:frame(-66, -168, 0.6) * at3(0, -2, 0) * A(0, 0, 0.3))
	Village.stall(
		folder,
		CFrame.lookAlong(place:spot(-176, 82), v3(-0.3, 0, -1).Unit),
		"BAIT AND OTHER SNACKS",
		RED,
		"Fish"
	)
	-- Dos carpitas: la adivina, con un flotador de red por bola, y el trilero
	local teller = place:frame(-184, -2, 2.6)
	booth(folder, teller, Tones.Navy, "FORTUNES TOLD. MOSTLY WET.")
	Build.column(folder, 2.4, 2.8, teller * at3(0, 0.4, 1), Tones.Wood, { Material = M.WoodPlanks })
	Build.column(folder, 3, 0.4, teller * at3(0, 3.2, 1), RED, SOFT)
	Build.ball(folder, 2.8, (teller * at3(0, 4.8, 1)).Position, Tones.Teal, { Material = M.Glass, CanCollide = false })
	Village.barrel(folder, teller * at3(0, 0.4, 5), 0.8)
	local hustler = place:frame(212, 66, 1.5)
	booth(folder, hustler, RED, "FIND THE PEARL. WE CAN'T.")
	Build.part(folder, v3(8, 3, 3.4), hustler * at3(0, 1.9, -1), Tones.Wood, WOOD)
	for index = -1, 1 do
		Build.column(folder, 0.9, 1.8, hustler * at3(index * 2.5, 3.4, -1), Tones.Clay, SOFT)
	end

	place:plant(103, 40, 27, { Palm = 0.42, Tree = 0, Bush = 0.44, Rock = Tones.Stone })
end

return Island
