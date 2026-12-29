--!strict
-- Isla 5 (nombre provisional), la fábrica de velas y lámparas de araña. Un día el género parpadeó, se bajó de los ganchos y
-- se marchó andando: son las lámparas que ahora muerden por el cañón. Quedan los percheros, con sus cuarenta ganchos
-- vacíos, la cera rebosando por todas partes y una sola lámpara, la que pesaba demasiado para escapar. Cuelga de lado a
-- lado del cañón y hace de puente. Para el puesto vacante se presentó una medusa cantante, Dame Jellybell, y en mitad del
-- cañón se ha montado su teatro.
--
-- Del muelle se entra andando al cañón, y al fondo está la vela más grande de todas, con el cofre arriba, junto a la mecha.
-- Se sube dándole la vuelta, de vela en vela. También se llega por las crestas: la del norte tiene un puente que ahorra un
-- escalón, y la del sur, una lona que los ahorra todos.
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
local EAST, SOUTH, NORTH = Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND = 7
local ONE, TWO, TOP = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2, GROUND + Kit.STOREY * 4
local CANYON = 31 -- por dónde corre el cañón, de este a oeste
-- La vela mayor: centro y radio. Las que hacen de escalera: ángulo a su alrededor y altura.
local GREAT = { X = -118, Z = 26, Radius = 23 }
local STEPS = { { -0.72, ONE + 7 }, { -0.16, TWO }, { 0.4, TWO + 7 }, { 0.96, TWO + 14 }, { 1.52, TWO + 21 } }
local LABEL = 30.5 -- a qué altura lleva la etiqueta
local LAMP_X, WHEEL = 96, 14.5 -- la lámpara colgada, y el radio de su rueda
local JUMP_FROM, JUMP_TO = Vector2.new(0, 92), Vector2.new(-107, 37)
local STAGE = Vector2.new(24, 29) -- el centro del escenario: donde está Dame Jellybell en RouteConfig

local PLAN: Layout.Plan = {
	Blocks = {
		-- Cresta norte
		{ 118, -52, 104, 92, ONE },
		{ 11, -58, 110, 100, ONE },
		{ 112, -44, 76, 78, TWO },
		{ 38, -35, 56, 56, TWO },
		-- Cresta sur
		{ 116, 114, 108, 96, ONE },
		{ 14, 116, 96, 100, ONE },
		{ 112, 107, 72, 84, TWO },
		{ 22, 105, 68, 80, TWO },
		-- El pie de la vela
		{ -110, 26, 116, 112, ONE },
		-- Medios escalones
		{ 157, 126, 18, 20, 28, ONE },
		{ 160, -70, 18, 20, 28, ONE },
		{ -110, -40, 26, 20, 14, GROUND },
	},
	Crags = {
		{ 226, -96, 28, 22, 9, 0.3 },
		{ -176, 158, 30, 24, 10, -0.24 },
		{ 118, 226, 26, 22, 8, 0.4 },
		{ -98, -224, 28, 22, 9, 0.2 },
	},
	Ramps = {
		{ 206, 112, 170, 112, 16 },
		{ -10, CANYON, -52, CANYON, 16 },
	},
	Bridges = {
		{ 10, -20, -84, 20 },
		{ 56, 100, 76, 100 },
	},
	Lodges = {
		{
			X = 187.5,
			Z = -46,
			Door = EAST,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Maroon,
			Note = "THE ORDERS LEFT ON FOOT",
		},
		{
			X = -20,
			Z = -60,
			Door = SOUTH,
			Floors = 1,
			Wall = 5,
			Paint = Tones.Mustard,
			Mirror = true,
			Note = "DAY 3: THE STOCK BLINKED",
		},
		{
			X = 124,
			Z = -115.5,
			Door = NORTH,
			Floors = 1,
			Wall = 3,
			Paint = Tones.Teal,
			Note = "REFUNDS: ASK THE CEILING",
		},
		{
			X = -112,
			Z = 99.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Navy,
			Mirror = true,
			Note = "WAX ON. WAX OFF. WAX BITES.",
		},
		{
			X = 24,
			Z = -135,
			Door = NORTH,
			Floors = 2,
			Wall = 4,
			Paint = Tones.Maroon,
			Note = "NEVER HANG WHAT CAN CLIMB",
			Bridge = { 32, -108 },
		},
		{
			X = -4,
			Z = 193,
			Door = SOUTH,
			Floors = 2,
			Wall = 1,
			Paint = Tones.Teal,
			Mirror = true,
			Note = "GONE OUT. SO HAS THE CANDLE.",
			Bridge = { -12, 166 },
		},
	},
	Loot = { { 130, 134 }, { 10, 132 }, { -152, -8 } },
	Paths = {
		{ 212, 30, 60, CANYON },
		{ 206, 44, 208, 98 },
	},
	Fences = {
		{ { 84, -78 }, { 84, -62 }, { 84, -46 } },
		{ { -40, -14 }, { -40, -30 } },
	},
	Beds = { { 186, 74 }, { 212, -8 }, { -82, 122 }, { 58, 184 }, { 86, -118 } },
	Boats = { { 226, 84, 0.6, Tones.Teal, true } },
	Barrels = { { 208, -70, 1.2 }, { 154, 96, 1.1 }, { 60, -98, 1.2 }, { -90, 118, 1.1 } },
	Crates = { { 204, -20, 4.2, 0.3 }, { 210, -14, 3.6, -0.3 }, { 4, -96, 4.4, 0.2 }, { 50, 152, 4, 0.4 } },
	Clay = { { 170, 50, 1.1 }, { -136, 122, 1 } },
	Signs = {
		{ 176, 56, -1.34, "WAX WORKS. MIND YOUR ANKLES." },
		{ 176, 6, -1.8, "HOOKS: 40. CHANDELIERS: 0" },
		{ 72, 8, -1.8, "HIRING: ONE CHANDELIER. NO LEGS." },
		{ 4, 110, -1.3, "EXPRESS DELIVERY: JUMP" },
	},
}
-- Percheros de ocho ganchos: x, z y giro. Cinco: los cuarenta del letrero.
local RACKS = { { 142, 6, 0 }, { -32, 9, 0 }, { 142, 56, 0 }, { -32, 53, 0 }, { 196, 82, 0.5 } }
-- Velas recién bañadas, a secar: x, z y giro
local DRYERS = { { 120, 94, 0.1 }, { 104, 126, 1.2 }, { 34, 128, 1.3 }, { 34, -54, 1.1 }, { 130, -28, 0.1 } }
-- Velas en los bordes: x, z, radio, alto y si está encendida
local CANDLES: { { any } } = {
	{ 132, -13, 4, 14, true },
	{ 124, -16, 2.8, 8 },
	{ 139, -12, 2.2, 6 },
	{ 38, -14, 3.4, 12, true },
	{ 45, -12, 2.2, 6 },
	{ 130, 73, 3.6, 12, true },
	{ 137, 72, 2.4, 7 },
	{ 8, 75, 4, 15, true },
	{ 15, 72, 2.6, 8 },
	{ 162, -14, 3, 10, true },
	{ 162, 150, 3.4, 12, true },
	{ 154, 154, 2.4, 7 },
	{ 38, 158, 3, 9 },
	{ -36, -98, 3.4, 11, true },
	{ -28, -101, 2.2, 6 },
	{ -156, 74, 3, 9 },
}
-- Cera que rebosa: x, z del borde, giro (hacia fuera), ancho y cuánto cae
local DRIPS = {
	{ 132, -5, math.pi, 22, 17 },
	{ 28, -7, math.pi, 17, 13 },
	{ 132, 65, 0, 20, 15 },
	{ 20, 65, 0, 24, 18 },
	{ -28, -8, math.pi, 10, 14 },
	{ -52, 6, -QUARTER, 20, 12 },
	{ -52, 58, -QUARTER, 16, 11 },
	{ -146, 82, math.pi, 18, 12 },
	{ -140, -30, 0, 24, 12 },
	{ -168, 36, QUARTER, 28, 12 },
	{ 170, -14, -QUARTER, 14, 12 },
	{ 170, 148, -QUARTER, 16, 12 },
	{ 40, 166, math.pi, 16, 11 },
	{ -34, -108, 0, 18, 12 },
}
-- Por dónde se marcharon
local TRAIL = {
	Vector2.new(146, 14),
	Vector2.new(174, 26),
	Vector2.new(206, 6),
	Vector2.new(228, -26),
	Vector2.new(250, -60),
}
-- Palmatorias de poste: x y z
local STANDS =
	{ { 184, 20 }, { 150, 42 }, { 112, 20 }, { 54, 56 }, { 54, 2 }, { 196, 126 }, { -76, 128 }, { 60, -128 } }

local Island: Common.Island = {} :: any

Island.Top = 12

function Island.height(stop: Stop): T.HeightFn
	local ground = Layout.ground(stop, {
		Level = GROUND,
		Wobble = 28,
		Seed = 205.34,
		Beach = 34,
		Land = M.Grass,
	})
	return function(x, z)
		local h, material = ground(x, z)
		if material == M.Grass and math.abs(z - CANYON) < 38 and x > -54 and x < 186 then
			return h, M.Ground
		end
		return h, material
	end
end

local WAX, OLD_WAX = Tones.Cream, Tones.Cream:Lerp(Tones.Crate, 0.32)
local DYES = { WAX, Tones.Red, WAX, Tones.Mustard, Tones.Teal }
local SOLID = { Material = M.SmoothPlastic, CastShadow = true } :: Build.Options
local SOFT = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local PLANK = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local FORGED = { Material = M.Metal, CastShadow = true } :: Build.Options
local GLASS = { Material = M.Glass, CanCollide = false, CastShadow = false } :: Build.Options
local GLOW = { Material = M.Neon, CanCollide = false, CastShadow = false } :: Build.Options

-- Vela con tres chorretones (6 piezas; apagada, 5).
local function candle(parent: Instance, base: CFrame, radius: number, tall: number, rng: Random, lit: boolean?)
	Build.column(parent, radius, tall + 1, base * at3(0, -1, 0), WAX, SOLID)
	for index = 1, 3 do
		local long = tall * rng:NextNumber(0.3, 0.75)
		local side = base * A(0, index * 2.1 + rng:NextNumber(0, 0.8), 0)
		local drip = side * at3(0, tall - long / 2 + radius * 0.08, -radius * 0.94)
		Build.part(parent, v3(radius * 0.66, long, radius * 0.4), drip, if index == 2 then OLD_WAX else WAX, SOFT)
	end
	local wick = base * at3(0, tall - 0.2, 0) * A(0.12, 0.4, 0.1)
	Build.post(parent, math.max(radius * 0.2, 0.25), radius * 0.9 + 0.4, wick, Tones.Ink, SOFT)
	if lit then
		local flame = base * at3(0, tall + radius * 1.35 + 0.4, 0) * A(0, 0.7, 0)
		Build.part(parent, v3(radius * 0.8, radius * 1.7, radius * 0.8), flame, Tones.Lamp, GLOW)
	end
end

-- Cera que se sale por un borde (1 pieza y otra cada 3 studs). `edge` = el borde, mirando hacia fuera (-Z).
local function wax(parent: Instance, edge: CFrame, wide: number, drop: number, rng: Random)
	Build.part(parent, v3(wide, 1.3, 4.4), edge * at3(0, 0.15, 0.9), WAX, SOFT)
	local count = math.max(2, math.round(wide / 3.1))
	for index = 1, count do
		local long = drop * rng:NextNumber(0.28, 1)
		local spot = edge * at3((index - 0.5) / count * wide - wide / 2, 0.7 - long / 2, -0.75)
		Build.part(parent, v3(wide / count * 0.84, long, 1.5), spot, if index % 3 == 0 then OLD_WAX else WAX, SOFT)
	end
end

-- Perchero con sus ocho ganchos vacíos (19 piezas). Corre a lo largo de X.
local function rack(parent: Instance, base: CFrame)
	local long = 35
	for _, side in { -1, 1 } do
		Build.post(parent, 1.5, 14, base * at3(side * long / 2, -1, 0) * A(0, 0, side * -0.03), Tones.Timber, TIMBER)
	end
	Build.part(parent, v3(long + 5, 1.4, 1.4), base * at3(0, 12.6, 0) * A(0, 0, 0.012), Tones.Timber, TRIM)
	for index = 0, 7 do
		local drop = 2.6 + index % 3 * 0.9
		local rod = base * at3((index - 3.5) * 4.2, 12, 0)
		Build.part(parent, v3(0.4, drop, 0.4), rod * at3(0, -drop / 2, 0), Tones.Iron, IRON)
		Build.part(parent, v3(0.4, 0.4, 1.7), rod * at3(0, -drop + 0.3, -0.7) * A(0.6, 0, 0), Tones.Iron, IRON)
	end
end

-- Velas recién bañadas, colgadas a secar (17 piezas). Corre a lo largo de X.
local function dryer(parent: Instance, base: CFrame, rng: Random)
	for _, side in { -1, 1 } do
		Build.post(parent, 1, 10, base * at3(side * 7, -0.6, 0) * A(0, 0, side * -0.05), Tones.Timber, TIMBER)
		Build.part(parent, v3(1.2, 0.8, 6), base * at3(side * 7.2, 0.3, 0), Tones.Timber, TRIM)
	end
	Build.part(parent, v3(17, 0.9, 0.9), base * at3(0, 9, 0), Tones.Timber, TRIM)
	for index = 0, 5 do
		local long = rng:NextNumber(3.6, 5.2)
		local hang = base * at3((index - 2.5) * 2.1, 8.6, 0) * A(rng:NextNumber(-0.08, 0.08), 0, 0)
		Build.part(parent, v3(0.2, 1.2, 0.2), hang * at3(0, -0.5, 0), Tones.Ink, SOFT)
		Build.column(parent, 0.75, long, hang * at3(0, -1 - long, 0), DYES[index % #DYES + 1], SOFT)
	end
end

-- Palmatoria de poste: aquí no usan faroles (9 piezas).
local function stand(parent: Instance, base: Vector3, rng: Random)
	local foot = at3(base) * A(0.02, 0, 0.03)
	Build.column(parent, 1.5, 1.6, foot * at3(0, -0.6, 0), Tones.Iron, IRON)
	Build.column(parent, 0.45, 11.6, foot * at3(0, -0.6, 0), Tones.Iron, { Material = M.Metal })
	Build.column(parent, 2.5, 0.8, foot * at3(0, 11, 0), Tones.Iron, IRON)
	candle(parent, foot * at3(0, 11.8, 0), 1.2, 4.4, rng, true)
end

-- Caldera de cera al fuego (9 piezas).
local function vat(parent: Instance, base: CFrame)
	for index = 0, 2 do
		local stone = base * A(0, index / 3 * TAU, 0) * at3(0, 0.8, -4)
		Build.part(parent, v3(3.4, 3, 2.6), stone, Tones.StoneDark, { Material = M.Slate })
	end
	Build.part(parent, v3(5, 1.6, 5), base * at3(0, 0.7, 0) * A(0, 0.5, 0), Tones.Ember, GLOW)
	Build.column(parent, 5.4, 6.4, base * at3(0, 2.2, 0), Tones.Iron, FORGED)
	Build.column(parent, 6, 1, base * at3(0, 7.8, 0), Tones.Iron:Lerp(Tones.Stone, 0.2), IRON)
	Build.column(parent, 5.2, 0.5, base * at3(0, 8.5, 0), WAX, SOFT)
	Build.part(parent, v3(3, 6.4, 0.8), base * at3(1, 5.4, -5.5), WAX, SOFT)
	Build.post(parent, 0.7, 11, base * at3(-1, 5, 1) * A(0.3, 0, 0.34), Tones.Pale, TRIM)
end

-- La vela mayor, con su etiqueta: se anda por encima. `base` = el centro de su pie (unas 30 piezas).
local function greatCandle(parent: Instance, base: CFrame, tall: number, rng: Random)
	local radius = GREAT.Radius
	Build.column(parent, radius, tall + 1, base * at3(0, -1, 0), WAX, SOLID)
	Build.column(parent, radius + 3.6, 1.8, base * at3(0, -0.6, 0), OLD_WAX, SOFT)
	Build.column(parent, radius + 0.35, 7.6, base * at3(0, LABEL - 3.8, 0), Tones.Maroon, SOFT)
	for _, side in { -1, 1 } do
		Build.column(parent, radius + 0.55, 0.8, base * at3(0, LABEL - 0.4 + side * 3.6, 0), Tones.Gold, IRON)
	end
	for index = 1, 17 do
		local side = base * A(0, index / 17 * TAU + rng:NextNumber(-0.1, 0.1), 0)
		local long = tall * rng:NextNumber(0.12, 0.6)
		local spot = side * at3(0, tall - long / 2 + 0.5, -radius + 0.1)
		Build.part(parent, v3(rng:NextNumber(3.6, 6.6), long, 2.4), spot, if index % 3 == 0 then OLD_WAX else WAX, SOFT)
	end
	Village.plaque(
		parent,
		base * A(0, -QUARTER, 0) * at3(0, LABEL, -radius - 1.6),
		25,
		5.4,
		"PLEASE DO NOT BLOW",
		Tones.Teal
	)
	-- La mecha, torcida, y la llama: se ve desde el mar
	local wick = base * at3(0, tall - 1, 0) * A(0.06, 0, 0.05)
	Build.post(parent, 2.6, 9, wick, Tones.Ink, TIMBER)
	Build.post(parent, 2.2, 5, wick * at3(0, 8.2, 0) * A(0.24, 0, 0.1), Tones.Ink, TRIM)
	local flame = wick * at3(0, 14.4, 1.4) * A(0, 0.6, 0)
	for index, size in { { 8, 5, 0 }, { 11, 9, 5.4 }, { 7.4, 8, 12 }, { 3.6, 6, 18 } } do
		local spot = flame * at3(0, size[3], 0) * A(0, index * 0.5, 0)
		Build.part(parent, v3(size[1], size[2], size[1]), spot, Tones.Lamp, GLOW)
	end
end

-- La lámpara descomunal (unas 90 piezas). `wheel` = centro de la rueda por la que se anda; la cabeza mira a -Z, dormida.
local function chandelier(parent: Instance, wheel: CFrame, rng: Random)
	local metal, shade = Tones.Iron:Lerp(Tones.Stone, 0.16), Tones.Iron
	Build.column(parent, WHEEL, 1.6, wheel * at3(0, -1.6, 0), Tones.Pale, PLANK)
	Build.column(parent, WHEEL + 0.8, 1.7, wheel * at3(0, -2.1, 0), metal, FORGED)
	Build.column(parent, 5, 13, wheel * at3(0, -2, 0), metal, FORGED)
	Build.column(parent, 7.6, 1.8, wheel * at3(0, 10.6, 0), shade, IRON)
	Build.column(parent, 5.5, 1, wheel * at3(0, 3.6, 0), Tones.Gold, IRON)
	Build.column(parent, 2, 6, wheel * at3(0, 12, 0), shade, IRON)
	-- La cabeza, con los ojos cerrados
	local head = wheel * at3(0, -1.6, -WHEEL - 3.4)
	Build.part(parent, v3(12, 8.4, 7), head, shade, FORGED)
	for _, side in { -1, 1 } do
		local eye = head * at3(side * 3, 0.8, -3.6)
		Build.part(parent, v3(4.4, 2.6, 0.6), eye, metal:Lerp(Tones.Stone, 0.4), IRON)
		Build.part(parent, v3(4.8, 0.6, 0.9), eye * at3(0, -1.5, 0) * A(0, 0, side * -0.1), Tones.Ink, IRON)
		Build.part(parent, v3(1.2, 3.4, 1.2), head * at3(side * 2.6, -5.4, -2) * A(0, 0, side * -0.1), WAX, SOFT)
	end
	-- Ocho brazos con su vela en el codo. Dejan libre el paso de los puentes, que llegan por los costados
	for _, turn in { 0.42, 1.06, 2.08, 2.72 } do
		for _, side in { -1, 1 } do
			local arm = wheel * A(0, side * turn, 0)
			local hip = (arm * at3(0, 0.6, -WHEEL + 1.6)).Position
			local knee = (arm * at3(0, 10, -24)).Position
			local foot = (arm * at3(0, -15, -31)).Position
			Build.beam(parent, hip, knee, 1.8, 1.8, metal, FORGED)
			Build.beam(parent, knee, foot, 1.5, 1.5, shade, FORGED)
			local cup = at3(knee)
			Build.column(parent, 2.8, 1.2, cup * at3(0, 0.6, 0), Tones.Gold, IRON)
			candle(parent, cup * at3(0, 1.8, 0), 1.7, 6, rng, true)
		end
	end
	for index, drop in { { 0, 0, 7 }, { 8, 0, 4 }, { -8, 0, 4 }, { 0, 8, 4 }, { 0, -7, 4 } } do
		local tear = wheel * at3(drop[1], -3.4 - drop[3] * 0.7, drop[2]) * A(0.6, index, 0.7)
		Build.part(parent, Vector3.one * drop[3], tear, if index == 1 then Tones.Teal else Tones.Cream, GLASS)
	end
end

-- El teatro que se ha montado Dame Jellybell (unas 65 piezas): un escenario redondo con sus candilejas, el telón, recogido a
-- los lados de la rampa, y la viga de la que cuelga, que cruza el cañón. Las medidas son las de su pelea.
local function theatre(place: Layout.Layout, folder: Folder)
	local rules = BossConfig.diva
	local middle = at3(place:at(STAGE.X, GROUND, STAGE.Y))
	local boards = Build.model(folder, "Escenario")
	Build.column(boards, rules.Arena + 1.4, 6, middle * at3(0, -5.3, 0), Tones.Pale, PLANK)
	Build.column(boards, rules.Arena + 2.6, 6, middle * at3(0, -5.6, 0), Tones.Maroon, SOLID)
	Build.solidGround(boards)

	local model = Build.model(folder, "Teatro")
	-- Candilejas: velas detrás de una concha, a los dos lados de la entrada
	for _, step in { -4, -3, -2, 2, 3, 4 } do
		local spot = middle * A(0, -QUARTER + step * 0.24, 0) * at3(0, 0.3, -rules.Arena - 1.9)
		Build.part(model, v3(3.6, 2.4, 0.6), spot * at3(0, 1, -0.9) * A(-0.3, 0, 0), Tones.Gold, IRON)
		Build.column(model, 0.6, 1.3, spot, WAX, SOFT)
		Build.part(model, v3(0.7, 1.1, 0.7), spot * at3(0, 1.8, 0) * A(0, 0.7, 0), Tones.Lamp, GLOW)
	end

	-- El telón, abierto por el medio: por ahí se sube a la vela mayor
	local red = Tones.Red
	local back = middle * at3(-rules.Arena - 4, 0, 0) * A(0, -QUARTER, 0)
	for _, side in { -1, 1 } do
		Build.post(model, 2, 29, back * at3(side * 35.4, -1, 0), Tones.Timber, TIMBER)
		for fold = 0, 4 do
			local deep = if fold % 2 == 0 then 2.6 else 1.5
			local color = if fold % 2 == 0 then red else red:Lerp(Tones.Ink, 0.22)
			local spot = back * at3(side * (15.6 + fold * 4.1), 11.4, 0) * A(0, 0, side * (4 - fold) * 0.012)
			Build.part(model, v3(4.3, 23.4, deep), spot, color, { Material = M.Fabric, CastShadow = true })
		end
		Build.part(model, v3(14, 1.4, 3.2), back * at3(side * 21, 7.4, 0) * A(0, 0, side * -0.16), Tones.Gold, SOFT)
	end
	Build.part(model, v3(76, 2.6, 3), back * at3(0, 26, 0), Tones.Timber, TIMBER)
	for index = 0, 8 do
		local long = if index % 2 == 0 then 6.8 else 5
		local color = if index % 2 == 0 then red else red:Lerp(Tones.Ink, 0.22)
		local spot = back * at3((index - 4) * 8.2, 25 - long / 2, -1.7)
		Build.part(model, v3(8.4, long, 0.8), spot, color, { Material = M.Fabric, CanCollide = false })
	end
	Build.part(model, v3(74, 0.9, 1), back * at3(0, 24.6, -2), Tones.Gold, SOFT)
	Village.plaque(model, back * at3(0, 30, -0.4), 36, 5, "TONIGHT: DAME JELLYBELL", Tones.Maroon)

	-- La viga, sobre las dos crestas. Su cadena sale justo de debajo (rules.Beam, contado desde las tablas)
	local under = 0.7 + rules.Beam
	Build.part(model, v3(3.4, 3.4, 92), middle * at3(0, under + 1.7, 0), Tones.Timber, TIMBER)
	Build.part(model, v3(4.4, 4.6, 3), middle * at3(0, under + 1.8, 0), Tones.Iron, FORGED)
	for _, side in { -1, 1 } do
		local foot = middle * at3(0, TWO - GROUND, side * 40.5)
		local tall = under - (TWO - GROUND)
		Build.post(model, 3.2, tall + 2, foot * at3(0, -2, 0), Tones.Timber, TIMBER)
		Build.beam(
			model,
			(foot * at3(0, tall - 12, 0)).Position,
			(middle * at3(0, under + 0.6, side * 27)).Position,
			1.8,
			1.8,
			Tones.Timber,
			TRIM
		)
		Build.column(model, 2.4, 1, foot * at3(0, 0, 0), Tones.Iron, IRON)
	end
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	-- La piedra de las islas tristes, pero sin hiedra: aquí lo que cuelga es cera
	local skin = table.clone(Village.Skins.Gloom)
	skin.Ivy = false
	local place = Layout.new(stop, folder, refs, 47, skin)
	local rng = place.Rng
	for _, row in RACKS do
		for step = -1, 1 do
			place:keep(row[1] + step * 14, row[2], 9)
		end
	end
	for _, row in DRIPS do
		place:keep(row[1], row[2], row[4] / 2)
	end
	for _, list in { CANDLES, DRYERS } do
		for _, row in list do
			place:keep(row[1], row[2], 9)
		end
	end
	-- La salida de los puentes, sin piedras delante
	place:keep(44, 96, 18)
	place:keep(86, 100, 12)
	place:keep(20, -22, 14)
	-- Desde el mar se tiene que ver la lámpara
	place:keep(224, 60, 32)
	place:keep(224, 2, 30)
	place:keep(LAMP_X, 65, 14)
	place:keep(LAMP_X, -5, 14)
	place:keep(JUMP_FROM.X, JUMP_FROM.Y, 14)
	place:keep(STAGE.X, STAGE.Y, BossConfig.diva.Arena + 12)

	-- La vela mayor y su escalera van antes que nada: encima se apoyan el cofre, los bichos y un puente
	local tower = Build.model(folder, "VelaMayor")
	local foot = place:at(GREAT.X, ONE, GREAT.Z)
	greatCandle(tower, at3(foot), TOP - ONE, rng)
	for index, step in STEPS do
		local out = v3(math.cos(step[1]), 0, math.sin(step[1]))
		local spot = at3(foot + out * (GREAT.Radius + 6.6))
		local tall = step[2] - ONE
		Build.column(tower, 7.2, tall + 1, spot * at3(0, -1, 0), if index % 2 == 0 then OLD_WAX else WAX, SOLID)
		-- Entre vela y vela, cera cuajada: sin ella queda un pozo del que no se sale
		local before = STEPS[index - 1]
		if before then
			local high = before[2] - ONE - 1
			local gap = at3(foot) * A(0, -(before[1] + step[1]) / 2, 0) * at3(GREAT.Radius + 3.5, (high - 1) / 2, 0)
			Build.part(tower, v3(9, high + 1, 9), gap, WAX, SOLID)
		end
		for drip = 0, 3 do
			local long = math.min(tall, 3 + (index + drip) % 3 * 2.6)
			local side = spot * A(0, drip * 1.6 - step[1], 0) * at3(0, tall - long / 2 + 0.05, -6.9)
			Build.part(tower, v3(3.6, long, 1.2), side, WAX, SOFT)
		end
		Build.post(
			tower,
			0.9,
			2.6,
			spot * at3(out.X * 4.6, tall - 0.2, out.Z * 4.6) * A(0.2, index, 0.1),
			Tones.Ink,
			SOFT
		)
	end
	Build.solidGround(tower)
	place:keep(GREAT.X, GREAT.Z, 42)

	-- Velas en los tejados
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
		local side = if house.Mirror then -1 else 1
		if house.Floors > 1 then
			local ridge = roof * at3(0, 15.6, -9)
			Build.part(parent, v3(9, 2.4, 9), ridge, WAX, SOFT)
			candle(parent, ridge * at3(0, 1, 0), 3, 13, rng, true)
			candle(parent, ridge * at3(side, 1, 7), 1.8, 6, rng)
			return
		end
		candle(parent, roof * at3(side * 12, 0, -9), 3, 9 + index % 3 * 2, rng, true)
		candle(parent, roof * at3(side * 6, 0, -11), 2, 5, rng)
		candle(parent, roof * at3(side * 15, 0, -2), 1.8, 7, rng)
		wax(parent, roof * at3(side * 12, 0, -17.4), 11, 6, rng)
	end
	place:build(PLAN)

	-- La lámpara: dos pasarelas hasta la rueda y cuatro cables a los palos de las crestas
	local wheel = place:at(LAMP_X, TWO, CANYON)
	local model = Build.model(folder, "LamparaMayor")
	chandelier(model, at3(wheel) * A(0, -QUARTER, 0), rng)
	place:bridge(place:at(LAMP_X, TWO, 65), wheel + v3(0, 0, WHEEL - 0.6))
	place:bridge(place:at(LAMP_X, TWO, -5), wheel - v3(0, 0, WHEEL - 0.6))
	for _, x in { -13, 13 } do
		for _, z in { -46, 45 } do
			local mast = at3(wheel + v3(x, 0, z)) * A(math.sign(z) * 0.1, 0, 0)
			Build.post(model, 2.4, 28, mast * at3(0, -2, 0), Tones.Timber, TIMBER)
			Build.column(model, 1.9, 1.2, mast * at3(0, 23.4, 0), Tones.Iron, IRON)
			local tip = (mast * at3(0, 24, 0)).Position
			Build.beam(model, tip, wheel + v3(0, 17, 0), 0.8, 0.8, Tones.Iron, IRON)
		end
	end
	local plate = at3(wheel + v3(WHEEL + 7.6, -9.6, 0)) * A(0, -QUARTER, 0.03)
	Village.plaque(model, plate, 26, 4.6, "THE ONLY ONE THAT STAYED", Tones.Maroon)

	theatre(place, folder)
	for _, row in RACKS do
		rack(folder, place:frame(row[1], row[2], row[3]))
	end
	for _, row in DRYERS do
		dryer(folder, place:frame(row[1], row[2], row[3]), rng)
	end
	for _, row in CANDLES do
		candle(folder, place:frame(row[1], row[2]), row[3], row[4], rng, row[5])
	end
	for _, row in DRIPS do
		local turn = A(0, row[3], 0)
		local inside = v3(row[1], 0, row[2]) - turn.LookVector * 3
		local edge = place:at(row[1], place:spot(inside.X, inside.Z).Y - stop.Center.Y, row[2])
		wax(folder, at3(edge) * turn, row[4], row[5], rng)
	end
	for _, row in STANDS do
		stand(folder, place:spot(row[1], row[2]), rng)
		place:keep(row[1], row[2], 8)
	end
	-- El taller: dos calderas y el charco de lo que se derrama
	vat(folder, place:frame(-28, -20, 0))
	vat(folder, place:frame(-6, -26, 0.8))
	Build.column(folder, 8, 0.7, at3(place:spot(-28, 0)), WAX, SOFT)
	Village.trampoline(folder, place:spot(JUMP_FROM.X, JUMP_FROM.Y), 7, place:spot(JUMP_TO.X, JUMP_TO.Y))

	-- Las gotas de cera de los que se fueron: de los ganchos al mar
	for index = 1, #TRAIL - 1 do
		local from, to = TRAIL[index], TRAIL[index + 1]
		local count = math.round((to - from).Magnitude / 5)
		local side = (to - from).Unit
		for step = 1, count do
			local lean = if step % 2 == 0 then 2.4 else -2.4
			local spot = from:Lerp(to, step / count) + Vector2.new(-side.Y, side.X) * lean
			Build.column(folder, rng:NextNumber(0.7, 1.5), 0.4, at3(place:spot(spot.X, spot.Y, -0.15)), WAX, SOFT)
		end
	end

	-- Telarañas, de adorno: en la lámpara y entre árboles secos
	Kit.web(model, at3(wheel) * A(0, -QUARTER - 0.74, 0) * at3(0, 1, -21) * A(-0.3, 0, 0.3), 6.5)
	for _, gate in { { -74, 204, 1.3, 20 }, { -204, -20, 0.2, 21 }, { -110, -170, 1.4, 19 } } do
		table.insert(place.Avoid, Common.webTrees(stop, folder, gate[1], gate[2], gate[3], gate[4]))
	end

	place:plant(47, 46, 25, { Palm = 0.16, Tree = 0, Bush = 0.36, Dead = 0.24, Rock = skin.Stone })
end

return Island
