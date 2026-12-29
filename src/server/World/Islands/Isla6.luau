--!strict
-- Isla 6 (nombre provisional): el pueblo de La Viuda Coronada. Aquí se ha casado seis veces, y las seis el novio salió
-- corriendo. En cada casa queda la nota de despedida de uno y la cuerda de sábanas por la que bajó; en el tejado, el mirador
-- desde el que ella los espera. Del último banquete nadie recogió ni la tarta, y ya tiene sitio guardado para el séptimo.
--
-- La guarida es lo de siempre: una corona de colmillos de roca con sus telas. Se sube por los regalos sin abrir.
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local Layout = require(script.Parent.Layout)
local T = require(script.Parent.Parent.TerrainBuilder)
local Village = require(script.Parent.Parent.Village)

type Stop = RouteConfig.Stop

local rgb = Color3.fromRGB
local M = Enum.Material
local Tones = Village.Tones
local at3, A = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local TAU, QUARTER = math.pi * 2, math.pi / 2
local WEST, SOUTH, NORTH = -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND = 7
local ONE, TWO = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2
local LAIR: Common.Lair = {
	At = Vector2.new(52, -26),
	Floor = 62,
	Rim = 73,
	Bowl = 64,
	In = 76,
	Out = 90,
	Cone = 101,
}
local FANGS, ROCK = 8, rgb(76, 74, 88)
-- Los regalos, hasta un hueco de la corona: ángulo desde el centro de la guarida, distancia y altura.
local CLIMB = { { -2.29, 118, 43 }, { -2.05, 118, 53 }, { -1.81, 118, 63 }, { -1.57, 110, 73 } }
local TAGS = { "GOOD LUCK, No. 3", "BETTER LUCK, No. 4", "TRY RUNNING, No. 5", "SO SORRY, No. 6" }
-- La cama escondida: salta desde ahí hasta otro hueco. Distancias al centro de la guarida, hacia el este.
local BED, LANDING = 148, 84
-- El pasillo de la boda, del muelle a la tarta
local GATE, CAKE = Vector2.new(-237, 35), Vector2.new(-114, 2)
local AISLE = (CAKE - GATE).Unit
local TURN = math.atan2(-AISLE.Y, AISLE.X) -- lo que se gira algo para que su X siga el pasillo

local PLAN: Layout.Plan = {
	-- Escalones de 20 o más: por la ladera no se llega arriba
	Slope = {
		Lair = LAIR,
		Tiers = { { 112, 60 }, { 134, 38 }, { 150, 18 } },
		Open = { { -1.93, 0.55 }, { 0, 0.2 } },
	},
	Blocks = {
		{ -100, 98, 112, 80, ONE },
		{ -88, 98, 64, 52, TWO },
		{ -100, -100, 112, 92, ONE },
		{ -78, -102, 68, 60, TWO },
		{ 130, 180, 64, 52, ONE },
		{ 178, -138, 56, 48, ONE },
		-- El acantilado de detrás de la tarta
		{ -58, -7, 36, 130, 38, GROUND },
		{ -44, -12, 28, 96, 60, 38 },
		-- Medios escalones
		{ -129, 90, 18, 22, 28, ONE },
		{ -121, -96, 18, 22, 28, ONE },
	},
	Crags = {
		{ 224, 128, 28, 22, 9, 0.3 },
		{ 236, -70, 24, 26, 8, -0.24 },
		{ 40, -232, 28, 22, 8, 0.4 },
		{ -170, 196, 26, 22, 9, 0.2 },
	},
	Ramps = {
		{ -149, 28, -149, 58, 14 },
		{ -149, -14, -149, -54, 14 },
	},
	Bridges = { { -84, 72, -84, -72 } },
	Lodges = {
		{
			X = -173.5,
			Z = 98,
			Door = WEST,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Navy,
			Note = "GONE FISHING. FOREVER.",
		},
		{
			X = -173.5,
			Z = -92,
			Door = WEST,
			Floors = 1,
			Wall = 5,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "OUT FOR MILK. DON'T WAIT.",
		},
		{
			X = -96,
			Z = 165,
			Door = SOUTH,
			Floors = 2,
			Wall = 2,
			Paint = Tones.Teal,
			Note = "IT'S NOT YOU. IT'S THE LEGS.",
			Bridge = { -104, 138 },
		},
		{
			X = -84,
			Z = -173,
			Door = NORTH,
			Floors = 2,
			Wall = 3,
			Paint = Tones.Maroon,
			Note = "I LEFT BY THE WINDOW. SORRY.",
			Bridge = { -76, -146 },
		},
		{
			X = 80.5,
			Z = 180,
			Door = WEST,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Teal,
			Note = "SWAM HOME. WORTH IT.",
		},
		{
			X = 132.5,
			Z = -138,
			Door = WEST,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Navy,
			Mirror = true,
			Note = "TELL No. 7 TO RUN.",
		},
	},
	-- El tercero está en la tarta
	Loot = { { 142, 190 }, { 190, -130 } },
	Paths = {
		{ -52, 196, 44, 184 },
		{ -40, -194, 84, -148 },
	},
	Beds = { { -206, 60 }, { -204, -2 }, { -56, 186 }, { -46, -200 }, { 52, 158 }, { 92, -166 } },
	Pots = { { -220, -62, 3 }, { 172, 176, 3 } },
	Nets = { { 214, 34, 26, 1.2 } },
	Boats = { { -222, 66, 0.6, Tones.Teal, true } },
	Lamps = {
		{ -166, 48, 0 },
		{ -166, -34, 3 },
		{ -40, 176, 0.3 },
		{ 30, 200, -0.4 },
		{ -24, -196, 2.8 },
		{ 72, -160, 2.6 },
	},
	Barrels = { { -140, 124, 1.2 }, { 150, 166, 1.1 }, { 198, -150, 1.1 } },
	Crates = { { -148, -130, 4.2, 0.3 }, { 164, -122, 4, -0.2 } },
	Clay = { { -198, 116, 1.1 }, { -198, -74, 1.1 } },
	Signs = {
		{ -194, 59, 1.8, "GROOM WANTED. SLOW RUNNERS ONLY." },
		{ -49, -127, 2.1, "THE BRIDE WILL SEE YOU NOW" },
	},
}

local Island: Common.Island = {} :: any

Island.Top = 80

function Island.height(stop: Stop): T.HeightFn
	return Layout.ground(stop, {
		Level = GROUND,
		Wobble = 26,
		Seed = 91.38,
		Beach = 30,
		Land = M.LeafyGrass,
		Lair = LAIR,
		Floor = M.Slate,
		Rim = M.Basalt,
	})
end

local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local WOOD = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local ICING = { Material = M.SmoothPlastic, CastShadow = true } :: Build.Options
local SOFT = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local GLOW = { Material = M.Neon, CanCollide = false, CastShadow = false } :: Build.Options

-- Colmillo de roca: dos bloques y una punta, cada uno más echado hacia dentro que el de abajo (4 piezas).
-- `foot` = su pie, mirando al centro de la guarida.
local function fang(parent: Instance, foot: CFrame, tall: number, wide: number)
	local cf = foot * at3(0, -5, 0)
	local lean = A(-0.13, 0, 0)
	for index, part in { { 1, 0.46 }, { 0.72, 0.32 } } do
		local width, height = wide * part[1], tall * part[2]
		cf *= lean
		Build.part(
			parent,
			v3(width, height + 3, width * 0.86),
			cf * at3(0, height / 2, 0) * A(0, (index - 1) * 0.5, 0),
			ROCK:Lerp(Tones.StoneDark, (index - 1) * 0.3),
			{ Material = M.Slate, CastShadow = true }
		)
		cf *= at3(0, height, 0)
	end
	-- La punta: dos cuñas espalda con espalda
	local width, height = wide * 0.46, tall * 0.34
	cf *= lean
	for _, turn in { 0, math.pi } do
		Build.part(
			parent,
			v3(width, height, width / 2),
			cf * A(0, turn, 0) * at3(0, height / 2, -width / 4),
			ROCK:Lerp(Tones.StoneDark, 0.5),
			{ Material = M.Slate, Shape = Enum.PartType.Wedge, CastShadow = true }
		)
	end
end

-- Bota con su vuelta (4 piezas). La puntera mira a -Z.
local function boot(parent: Instance, base: CFrame, size: number)
	local s = size
	Build.column(parent, 0.8 * s, 2.6 * s, base * at3(0, 0.2 * s, 0), Tones.Ink, SOFT)
	Build.column(parent, 0.95 * s, 0.7 * s, base * at3(0, 2.4 * s, 0), Tones.Pale, SOFT)
	Build.part(parent, v3(1.5, 1.1, 2) * s, base * at3(0, 0.75 * s, -1.1 * s), Tones.Ink, SOFT)
	Build.part(parent, v3(1.7, 0.4, 3.6) * s, base * at3(0, 0.2 * s, -0.7 * s), Tones.Pale, SOFT)
end

-- La novia de la tarta, con más piernas de la cuenta, y lo que queda del novio (25 piezas). Mira a -Z.
local function topper(parent: Instance, base: CFrame)
	local bride = base * at3(-1, 0, 0)
	for index, layer in { { 2.5, 2.6 }, { 1.7, 2.4 }, { 1.1, 2.2 } } do
		Build.column(parent, layer[1], layer[2], bride * at3(0, (index - 1) * 2.3, 0), Tones.Cream, SOFT)
	end
	local head = bride * at3(0, 7.8, 0)
	Build.ball(parent, 2.7, head.Position, Tones.Navy, SOFT)
	Build.column(parent, 1.1, 0.8, head * at3(0, 0.9, 0), Tones.Gold, IRON)
	for index = -1, 1 do
		Build.part(parent, v3(0.5, 1.5, 0.5), head * at3(index * 0.7, 2.1, 0), Tones.Gold, IRON)
	end
	Build.part(parent, v3(3.4, 8, 0.3), bride * at3(0, 5, 1.9) * A(-0.2, 0, 0), Tones.Cream, SOFT)
	for _, side in { -1, 1 } do
		Build.part(parent, v3(0.6, 0.5, 0.3), head * at3(side * 0.6, 0.2, -1.3), Tones.Cream, SOFT)
		for leg = 0, 2 do
			local from = (bride * at3(side * 0.7, 3 + leg * 1.4, -0.4)).Position
			local to = (bride * at3(side * 4, 1.4 + leg * 2.6, -1.8)).Position
			Build.beam(parent, from, to, 0.45, 0.45, Tones.Navy, SOFT)
		end
		boot(parent, base * at3(3.8 + side, 0, -0.4 - side * 0.3) * A(0, side * 0.2, 0), 0.9)
	end
end

-- La tarta, de cuatro pisos y en su pie de loza (unas 100 piezas): se sube de salto doble en salto doble o, más fácil,
-- tirándose del puente. Devuelve la repisa del tercer piso.
local function cake(parent: Instance, base: CFrame): Vector3
	local model = Build.model(parent, "Tarta")
	Build.column(model, 12, 3.4, base * at3(0, -2, 0), Tones.Teal, ICING)
	Build.column(model, 5.6, 11, base, Tones.Teal, ICING)
	Build.column(model, 9, 1.4, base * at3(0, 9.6, 0), Tones.Teal, ICING)
	Build.column(model, 20, 2, base * at3(0, 11, 0), Tones.Teal, ICING)
	Build.column(model, 20.5, 0.7, base * at3(0, 12, 0), Tones.Cream, SOFT)
	local spot, shelf = base * at3(0, 13, 0), base.Position
	for index, tier in { { 17, 10 }, { 13, 9 }, { 9, 9 }, { 4.8, 7 } } do
		local radius, tall = tier[1], tier[2]
		Build.column(model, radius, tall, spot, Tones.Cream, ICING)
		-- La cobertura, con sus chorretones
		Build.column(model, radius + 0.5, 1.3, spot * at3(0, tall - 1.2, 0), Tones.Maroon, SOFT)
		local drips = 13 - index * 2
		for drip = 1, drips do
			local long = 1.6 + (drip * 7 % 5) * 0.9
			local side = spot * A(0, drip / drips * TAU, 0) * at3(0, tall - 1 - long / 2, -radius - 0.1)
			Build.part(model, v3(radius * 0.17 + 0.5, long, 0.9), side, Tones.Maroon, SOFT)
		end
		if index < 3 then
			for candle = 1, 5 - index do
				local foot = spot * A(0, candle * 1.4 + index, 0) * at3(0, tall, -radius + 1.6)
				Build.post(model, 0.9, 3.6, foot, Tones.Teal, SOFT)
				Build.part(model, v3(0.7, 1.2, 0.7), foot * at3(0, 4.2, 0), Tones.Lamp, GLOW)
			end
		end
		spot *= at3(0.5, tall, -0.4) * A(0.01, 0.7, -0.012)
		if index == 3 then
			shelf = (spot * at3(0, 0.2, 0)).Position - base.LookVector * 6.8
		end
	end
	topper(model, CFrame.new(spot.Position) * base.Rotation)
	Kit.web(model, base * A(0, -1.1, 0) * at3(0, 25, -16) * A(0, QUARTER, 0.3), 8)
	return shelf
end

-- Arco de boda con las flores ya secas (38 piezas). Es bajo a propósito: por encima se ven la tarta y la guarida. Se lee
-- desde -Z.
local function flowerArch(parent: Instance, base: CFrame, width: number, front: string, back: string)
	local model = Build.model(parent, "ArcoDeBoda")
	local peak = base * at3(0, 18, 0)
	for _, side in { -1, 1 } do
		local corner = base * at3(side * width / 2, 14.6, 0)
		Build.post(model, 1.5, 17, base * at3(side * width / 2, -2, 0) * A(0, 0, side * 0.03), Tones.Timber, WOOD)
		Build.beam(model, corner.Position, peak.Position, 1.3, 1.3, Tones.Timber, TRIM)
		-- Matas de hiedra con una rosa cada una, del pie a lo alto
		for index = 0, 3 do
			local spot = if index == 0
				then base * at3(side * width / 2, 8.4, 0)
				else at3(corner.Position:Lerp(peak.Position, (index - 1) / 2.4)) * base.Rotation
			local tilt = A(index * 0.7, side * index, 0.4)
			Build.part(model, v3(3.4, 2.4, 3), spot * tilt, Tones.Ivy, { Material = M.Grass, CanCollide = false })
			local rose = if index % 2 == 0 then Tones.Cream else Tones.Maroon
			Build.part(model, v3(1.8, 1.8, 1.8), spot * at3(side * 0.4, 0.7, -1.4) * tilt, rose, SOFT)
		end
	end
	Build.part(model, v3(width + 1, 0.9, 1), base * at3(0, 13.8, 0), Tones.Timber, TRIM)
	Village.plaque(model, base * at3(0, 11.4, 0) * A(0, 0, -0.02), 19, 3.4, front, Tones.Maroon, back)
	Kit.web(model, base * at3(width / 2 - 3.4, 7, 0.6), 4)
end

-- La mesa de los novios (20 piezas): el trono de ella y el taburete del siguiente. Mira a -Z.
local function headTable(parent: Instance, base: CFrame)
	local model = Build.model(parent, "MesaDeLosNovios")
	Build.part(model, v3(20, 0.8, 5.4), base * at3(0, 4, 0), Tones.Pale, WOOD)
	Build.part(model, v3(20.4, 0.2, 5.8), base * at3(0, 4.46, 0), Tones.Cream, SOFT)
	Build.part(model, v3(20.4, 3.6, 0.3), base * at3(0, 2.7, -2.9), Tones.Cream, SOFT)
	for _, side in { -1, 1 } do
		Build.part(model, v3(1.2, 4, 4.4), base * at3(side * 8.6, 2, 0.3), Tones.Timber, TRIM)
		Build.column(model, 1.1, 0.2, base * at3(side * 5, 4.5, -0.4), Tones.Teal, SOFT)
		-- Los postes del trono, con su bola
		local post = base * at3(-5 + side * 3, 0, 6.4)
		Build.post(model, 0.9, 13, post, Tones.Timber, TRIM)
		Build.ball(model, 1.7, (post * at3(0, 13.4, 0)).Position, Tones.Gold, IRON)
	end
	Village.plaque(model, base * at3(0, 2.7, -3.3), 18, 2.6, "RESERVED FOR HUSBAND No. 7", Tones.Maroon)
	Build.part(model, v3(5.4, 10, 0.8), base * at3(-5, 7.4, 6.4), Tones.Maroon, SOFT)
	Build.part(model, v3(6, 1.2, 4.4), base * at3(-5, 2.8, 5), Tones.Timber, WOOD)
	for index = -1, 1 do
		local prong = base * at3(-5 + index * 1.7, 13.2 - math.abs(index) * 0.5, 6.4) * A(0, 0, index * -0.2)
		Build.part(model, v3(1, 2.6, 0.6), prong, Tones.Gold, IRON)
	end
	Build.column(model, 1.5, 0.7, base * at3(5, 2.4, 5), Tones.Pale, WOOD)
	Build.post(model, 0.8, 2.6, base * at3(5, 0, 5), Tones.Timber, TRIM)
end

-- Una pila de regalos (4 piezas cada uno): sus tapas son los escalones a la guarida. `top` = centro de donde se pisa.
local function presents(parent: Instance, top: CFrame, drop: number, index: number)
	local model = Build.model(parent, "Regalos")
	local papers = { Tones.Teal, Tones.Maroon, Tones.Mustard:Lerp(Tones.Timber, 0.3), Tones.Navy }
	local count = math.round(drop / 13)
	local tall = drop / count
	for box = 1, count do
		local wide = 15 + (box - 1) * 1.1
		local paper = papers[(index + box) % 4 + 1]
		local ribbon = if (index + box) % 2 == 0 then Tones.Cream else Tones.Gold
		-- El de abajo, un poco hundido; el de arriba, recto
		local twist = if box == 1 then 0 else (box * 7 % 5 - 2) * 0.12
		local foot = top * at3(twist * 5, -box * tall, twist * -4) * A(0, twist, 0)
		local sunk = if box == count then 2 else 0
		Build.part(model, v3(wide, tall + sunk, wide), foot * at3(0, (tall - sunk) / 2, 0), paper, WOOD)
		Build.part(
			model,
			v3(wide + 0.8, 2, wide + 0.8),
			foot * at3(0, tall - 1.1, 0),
			paper:Lerp(Tones.Ink, 0.25),
			TRIM
		)
		for _, turn in { 0, QUARTER } do
			local band = foot * at3(0, tall / 2, 0) * A(0, turn, 0)
			Build.part(model, v3(2, tall + 0.1, wide + 1.1), band, ribbon, SOFT)
		end
	end
end

-- El perchero de los novios (23 piezas): seis chisteras, cada una del color de la casa de su dueño, y una percha libre.
-- Mira a -Z.
local function hats(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Perchero")
	local owners = PLAN.Lodges or {}
	for _, side in { -1, 1 } do
		Build.post(model, 1, 8.4, base * at3(side * 11, -1, 0), Tones.Timber, WOOD)
	end
	Build.part(model, v3(23, 1.4, 0.8), base * at3(0, 6.2, 0), Tones.Pale, WOOD)
	for index = 1, 7 do
		local peg = base * at3((4 - index) * 3, 6.2, -0.4) * A(-QUARTER, 0, 0)
		local owner = owners[index]
		Build.post(model, 0.5, if owner then 1.2 else 2.6, peg, Tones.Gold, IRON)
		if owner then
			local brim = peg * at3(0, 0.6, 0) * A(-0.3, 0, (index * 3 % 5 - 2) * 0.12)
			Build.column(model, 1.5, 0.35, brim, owner.Paint, SOFT)
			Build.column(model, 0.95, 2.4, brim, owner.Paint, SOFT)
		else
			local plate =
				Build.part(model, v3(3, 1.5, 0.4), peg * at3(0, 0, 1.8) * A(QUARTER, 0, 0), Tones.Maroon, SOFT)
			Build.label(plate, Enum.NormalId.Front, "No. 7", Tones.Cream)
		end
	end
end

-- Cuerda de sábanas anudadas (1 pieza cada 4 studs).
local function sheets(parent: Instance, hook: CFrame, long: number)
	local count = math.round(long / 4)
	local step = long / count
	for index = 1, count do
		local tone = if index % 2 == 0 then Tones.Cream else Tones.Maroon:Lerp(Tones.Cream, 0.5)
		local lean = if index % 2 == 0 then 0.16 else -0.16
		Build.part(parent, v3(1.9, step + 0.8, 0.5), hook * at3(0, (0.5 - index) * step, 0) * A(0, 0, lean), tone, SOFT)
	end
end

-- El mirador de la viuda (unas 16 piezas): una caseta, o un pedestal sobre el caballete, con su barandilla y su catalejo.
local function lookout(parent: Instance, base: CFrame, tall: number, wall: Color3)
	Build.part(parent, v3(11, tall + 2, 11), base * at3(0, tall / 2 - 1, 0), wall, { Material = M.Plaster })
	Build.part(parent, v3(15, 1, 15), base * at3(0, tall + 0.5, 0), Tones.Timber, WOOD)
	local deck = base * at3(0, tall + 1, 0)
	for turn = 0, 3 do
		local side = deck * A(0, turn * QUARTER, 0)
		Build.post(parent, 0.9, 4.6, side * at3(-7, 0, -7), Tones.Timber, TRIM)
		Build.part(parent, v3(15, 0.6, 0.6), side * at3(0, 4.2, -7), Tones.Timber, TRIM)
	end
	Build.post(parent, 0.7, 4.6, deck * at3(1.6, 0, -3), Tones.Iron, IRON)
	local glass = deck * at3(1.6, 4.8, -2.4) * A(0.16 - QUARTER, 0, 0)
	Build.column(parent, 0.8, 4, glass, Tones.Gold, IRON)
	Build.column(parent, 0.55, 7, glass * at3(0, -2, 0), Tones.Gold:Lerp(Tones.Timber, 0.3), IRON)
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 59, Village.Skins.Gloom)
	-- Punto del pasillo: cuánto se ha andado desde el muelle y cuánto queda a un lado
	local function aisle(along: number, side: number): (number, number)
		local point = GATE + AISLE * along + Vector2.new(-AISLE.Y, AISLE.X) * side
		return point.X, point.Y
	end
	local jump = Common.ring(LAIR, 0, BED)
	place:keep(CAKE.X, CAKE.Y, 22)
	place:keep(jump.X, jump.Y, 18)
	place:clear(place:at(GATE.X, 0, GATE.Y), place:at(CAKE.X, 0, CAKE.Y), 32)
	place:clear(place:at(-216, 0, 98), place:at(-216, 0, -92), 18)
	place:clear(place:at(-121, 0, -96), place:at(-46, 0, -112), 14)
	place:clear(place:at(-84, 0, 72), place:at(-84, 0, -72), 7)
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
		local model = Build.model(parent, "Mirador")
		local side = if house.Mirror then -1 else 1
		local high = house.Floors > 1
		if high then
			lookout(model, roof * at3(0, 12, -4), 4.4, Tones.Walls[house.Wall])
			sheets(model, roof * at3(side * 11.4, -9.6, -16.6), 17)
		else
			local spot = roof * at3(side * -9, 0, 4)
			lookout(model, spot, 8, Tones.Walls[house.Wall])
			Village.porthole(model, spot * at3(0, 4.4, -5.6), 1.9)
			sheets(model, roof * at3(side * 18.4, 0.6, -17.6), 13)
		end
		local board = roof * at3(0, if high then -Kit.STOREY - 0.6 else -0.6, -17.4) * A(0, 0, 0.02)
		Village.plaque(model, board, 15, 2.8, `HUSBAND No. {index}`, Tones.Maroon)
	end
	place:build(PLAN)

	-- La corona, con una tela en un hueco sí y otro no
	local home = place:spot(LAIR.At.X, LAIR.At.Y)
	for index = 0, FANGS - 1 do
		local angle = (index + 0.5) / FANGS * TAU
		local root = Common.ring(LAIR, angle, 87)
		fang(folder, Common.facing(place:spot(root.X, root.Y), home), if index % 2 == 0 then 54 else 42, 17)
		if index % 2 == 0 then
			local gap = Common.ring(LAIR, angle + 0.5 / FANGS * TAU, 80)
			local web = Common.facing(place:at(gap.X, LAIR.Rim + 17, gap.Y), home)
			Kit.web(folder, web * A(0, 0, 0.3 * index), 24, 3)
		end
	end
	-- Y la grande, vieja y pegada al suelo: más apagada, para no confundirla con las que lanza la jefa
	local flat = at3(home.X, LAIR.Floor + 0.12, home.Z) * A(QUARTER, 0, 0.2)
	for _, thread in Kit.web(folder, flat, 54, 5):GetChildren() :: { any } do
		thread.Size = v3(thread.Size.X, thread.Size.Y, 0.15)
		thread.Color = rgb(126, 128, 136)
	end

	-- Subida a la guarida
	Common.climb(stop, folder, LAIR, CLIMB, place.Avoid, function(frame, drop, index)
		local top = frame * A(0, -QUARTER, 0)
		presents(folder, top, drop, index)
		local tag = top * at3(0, 5.4, 6.6) * A(0, 0.4, 0.03)
		Build.post(folder, 0.8, 5, tag * at3(0, -5.4, 0.5), Tones.Timber, TRIM)
		Village.plaque(folder, tag, 13, 3.2, TAGS[index], Tones.Teal)
	end, function()
		-- Al primero se salta desde la terraza, no desde abajo
		Village.lamp(folder, place:spot(-49, -103))
	end)
	local gap = Common.ring(LAIR, -QUARTER, 86)
	local crest = Common.facing(place:spot(gap.X, gap.Y), home) * A(0, math.pi, 0)
	for _, side in { -1, 1 } do
		Build.post(folder, 1.6, 21, crest * at3(side * 12.9, -4, 0), Tones.Timber, { Material = M.Wood })
	end
	Village.plaque(
		folder,
		crest * at3(0, 13, 0) * A(0, 0, -0.03),
		24,
		5.4,
		"WELCOME, No. 7!",
		Tones.Maroon,
		"LEAVING SO SOON?"
	)

	-- El atajo: la cama del viaje de novios, entre peñascos. Se entra por el nordeste
	local bed = CFrame.lookAlong(place:spot(jump.X, jump.Y), WEST)
	local landing = Common.ring(LAIR, 0, LANDING)
	Village.trampoline(folder, bed.Position, 7, place:spot(landing.X, landing.Y))
	Build.part(folder, v3(16, 9, 1), bed * at3(0, 8.6, 9), Tones.Maroon, WOOD)
	for _, side in { -1, 1 } do
		Build.post(folder, 1.5, 19.4, bed * at3(side * 8.8, -2, 9), Tones.Timber, TRIM)
		Build.ball(folder, 2.4, (bed * at3(side * 8.8, 18, 9)).Position, Tones.Gold, IRON)
		Build.part(folder, v3(5.6, 1.7, 3.4), bed * at3(side * 3.2, 7.8, 6.6) * A(0.3, 0, 0), Tones.Cream, SOFT)
	end
	local rule = "NO JUMPING\nON THE BED"
	Village.plaque(folder, bed * at3(0, 15.2, 9) * A(0, 0, 0.03), 13.6, 4, rule, Tones.Navy, rule)
	for index, angle in { -1.3, 0.3, 1.1 } do
		local spot = place:spot(jump.X + math.cos(angle) * 21, jump.Y + math.sin(angle) * 21)
		Kit.rock(folder, spot, Random.new(index + 70), 15, ROCK)
	end

	-- La boda, tal como la dejaron
	local x, z = aisle(24, 0)
	local gate = place:frame(x, z, TURN + QUARTER)
	flowerArch(folder, gate, 25, "JUST MARRIED. AGAIN.", "HONEYMOON CANCELLED")
	for index = 0, 7 do
		x, z = aisle(29 + index * 8.4, 0)
		local rug = place:frame(x, z, TURN + (index * 5 % 3 - 1) * 0.02) * at3(0, 0.1, 0)
		Build.part(folder, v3(8.6, 0.8, 8), rug, Tones.Maroon, { Material = M.Fabric, CastShadow = false })
	end
	for index, spot in { { 45, -19 }, { 45, 20 }, { 69, -20 }, { 69, 19 } } do
		x, z = aisle(spot[1], spot[2])
		local seat = place:frame(x, z, TURN + (index % 3 - 1) * 0.06)
		Village.feast(folder, seat, place.Rng)
	end
	x, z = aisle(94, 0)
	headTable(folder, place:frame(x, z, TURN + QUARTER))
	local party = place:frame(CAKE.X, CAKE.Y, TURN + QUARTER)
	table.insert(refs.Loot, { cake(folder, party) })
	for _, side in { -1, 1 } do
		local from = (gate * at3(side * 12.5, 14.6, 0)).Position
		Village.garland(folder, from, (party * at3(side * 14, 29, -4)).Position, 5)
	end
	-- Lo que perdió el último al salir
	for index, spot in { { 62, 2 }, { 50, -1.4 } } do
		x, z = aisle(spot[1], spot[2])
		boot(folder, place:frame(x, z, TURN + QUARTER + index * 0.5) * at3(0, 0.3, 0), 1.2)
	end
	x, z = aisle(37, 1.6)
	local hat = place:frame(x, z) * at3(0, 0.4, 0) * A(0.1, 0, 0.16)
	Build.column(folder, 2, 0.4, hat, Tones.Ink, SOFT)
	Build.column(folder, 1.3, 2.4, hat, Tones.Ink, SOFT)
	hats(folder, CFrame.lookAlong(place:at(122, ONE, 200), NORTH))
	-- Y ahí va, remando
	local boat = at3(place:at(-296, -0.6, 126)) * A(0, 2.5, 0.04)
	Village.dinghy(folder, boat, Tones.Maroon)
	Build.post(folder, 0.8, 11, boat * at3(0, 0, 2), Tones.Timber, TRIM)
	Village.plaque(
		folder,
		boat * at3(0, 8.4, 2) * A(0, QUARTER, 0),
		13,
		3.4,
		"NOT GOING BACK",
		Tones.Navy,
		"NOT GOING BACK"
	)

	for _, web in { { -200, 160, 0.9, 20 }, { -34, 214, 0.4, 20 }, { 244, 0, 0.3, 20 } } do
		table.insert(place.Avoid, Common.webTrees(stop, folder, web[1], web[2], web[3], web[4]))
	end
	Kit.web(folder, at3(place:at(-84, TWO - 13, 30)) * A(0, 1.57, 0.3), 11)
	place:plant(59, 32, 28, { Palm = 0.04, Tree = 0, Bush = 0.36, Dead = 0.3, Rock = place.Skin.Stone })
end

return Island
