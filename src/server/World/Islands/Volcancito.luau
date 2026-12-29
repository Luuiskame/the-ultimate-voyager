--!strict
-- Volcancito: un balneario con el volcán enchufado a la fontanería. Del cono salen dos grifos de gigante, y de los dos sale
-- lava; el agua caliente baja de poza en poza hasta el muelle. Al cráter se sube por tinas, cada una más caliente que la
-- anterior, y arriba hay alguien que no piensa salir del baño: lo que se ve por ahí tirado es suyo.
--
-- Hay otra subida, escondida entre peñascos al oeste. En el cráter se baña Sir Sudsworth (R110), y dónde está cada una de sus
-- cuatro bañeras lo dice BossConfig.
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
local WEST, SOUTH, NORTH = -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND = 7
local ONE, TWO = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2
local LAIR: Common.Lair = {
	At = Vector2.new(0, 8),
	Floor = 68,
	Rim = 82,
	Bowl = 70,
	In = 84,
	Out = 98,
	Cone = 109,
}
-- Las tinas: ángulo desde el centro del cráter, distancia y altura. Y a cuánto está cada una.
local CLIMB = { { -2.05, 127, 48 }, { -1.83, 127, 58 }, { -1.61, 127, 68 }, { -1.39, 119, 78 } }
local HEAT = { "LUKEWARM", "WARM", "HOT", "SOUP" }
-- Los grifos, por su ángulo: el primero llena una bañera, y el segundo cae hasta el suelo.
local HOT, HOTTER = -0.62, 1.2
local BASIN, SHORE = 152, 213 -- distancias al cráter: de la bañera y de donde acaban los dos ríos
local GEYSER = Vector2.new(-146, 8)

-- Las pozas, de arriba abajo: x, z, ancho, fondo y altura. Cada una está a un salto de la siguiente.
local POOLS = {
	{ 112, 12, 28, 40, 49 },
	{ 133, 22, 18, 26, 42 },
	{ 136, -4, 24, 28, 35 },
	{ 154, 8, 18, 26, 28 },
	{ 156, 30, 22, 22, 21 },
	{ 174, 20, 18, 24, 14 },
}
-- Por dónde rebosa cada una: x, z y giro.
local FALLS = {
	{ 126, 22, -QUARTER },
	{ 133, 9, 0 },
	{ 148, 2, -QUARTER },
	{ 154, 21, math.pi },
	{ 167, 26, -QUARTER },
	{ 183, 20, -QUARTER },
}

local PLAN: Layout.Plan = {
	Slope = { Lair = LAIR, Tiers = { { 120, 49 }, { 142, TWO }, { 166, ONE } }, Open = {} },
	Blocks = {
		-- Las pozas
		{ 112, 12, 28, 40, 49, GROUND },
		{ 133, 22, 18, 26, 42, GROUND },
		{ 136, -4, 24, 28, 35, GROUND },
		{ 154, 8, 18, 26, 28, GROUND },
		{ 156, 30, 22, 22, 21, GROUND },
		{ 174, 20, 18, 24, 14, GROUND },
		-- Junto al muelle, al norte y al sur
		{ 190, -66, 52, 40, ONE },
		{ 128, 138, 64, 60, ONE },
		-- La terraza de las tinas y lo que lleva a ella
		{ -29.5, -117.5, 121, 67, TWO + 0.1, GROUND },
		{ -118, -108, 74, 64, ONE },
		{ -112, -102, 48, 46, TWO },
		{ 40, -180, 56, 44, ONE },
		{ -66, 156, 84, 64, ONE },
		{ -62, 150, 48, 44, TWO },
		-- Medios escalones
		{ 150, -62, 16, 16, 28, GROUND },
		{ -146, -96, 16, 20, 28, ONE },
		{ -97, 166, 20, 24, 28, ONE },
	},
	Crags = {
		{ -60, -232, 26, 22, 8, 0.4 },
		{ 210, -164, 28, 22, 9, 0.3 },
		{ -232, -34, 24, 28, 9, 0.2 },
		{ -150, 216, 26, 22, 8, -0.3 },
		{ 154, 214, 28, 22, 8, 0.3 },
	},
	Ramps = {
		{ 246, -66, 216, -66, 14 },
		{ 154.5, 78, 154.5, 108, 11 },
		{ 40, -128, 40, -158, 14 },
		{ -118, -46, -118, -76, 14 },
		{ 6, 144, -24, 144, 14 },
	},
	Bridges = {
		{ 176, -86, 68, -176 },
		{ 96, 156, -24, 172 },
	},
	Lodges = {
		{
			X = 190,
			Z = -28.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Teal,
			Note = "COLD TAP: STILL LOOKING.",
		},
		{
			X = 126,
			Z = 90.5,
			Door = NORTH,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "THE BUBBLES ARE NOT MINE.",
		},
		{
			X = -135,
			Z = 156,
			Door = WEST,
			Floors = 2,
			Wall = 2,
			Paint = Tones.Navy,
			Note = "DO NOT KICK THE BOILER AGAIN",
			Bridge = { -108, 148 },
		},
		{
			X = -182,
			Z = -108,
			Door = WEST,
			Floors = 2,
			Wall = 5,
			Paint = Tones.Maroon,
			Note = "FREE TOWELS. SLIGHTLY ON FIRE.",
			Bridge = { -155, -116 },
		},
		{
			X = -110,
			Z = -157.5,
			Door = NORTH,
			Floors = 1,
			Wall = 3,
			Paint = Tones.Teal,
			Mirror = true,
			Note = "WRINKLED, BUT RELAXED.",
		},
		{
			X = -5.5,
			Z = -180,
			Door = WEST,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Navy,
			Note = "WHO ATE THE SOAP?",
		},
	},
	Loot = { { 106, 0 }, { -100, -118 }, { -50, 164 } },
	Paths = {
		{ 212, 30, 198, 4 },
		{ 190, -2, 150, -26 },
		{ 142, -30, 110, -46 },
		{ 104, -52, 82, -78 },
		{ 76, -88, 50, -120 },
		{ 212, 38, 176, 52 },
		{ 166, 54, 108, 60 },
		{ 98, 68, 76, 102 },
	},
	Beds = { { 208, -8 }, { 100, 76 }, { -40, 198 }, { -162, -56 }, { 66, -128 }, { -204, 92 } },
	Boats = { { -250, 96, 0.8, Tones.Teal, true } },
	Lamps = {
		{ 168, -8, 0.6 },
		{ 113, -38, 2.4 },
		{ 94, 64, 0.8 },
		{ 60, -112, -0.6 },
		{ -60, -204, 0.4 },
		{ -164, 24, 1.2 },
		{ 14, 168, 1.6 },
	},
	Barrels = { { -76, -140, 1.2 }, { -140, -132, 1.1 }, { 24, -170, 1.1 }, { 172, -80, 1.2 } },
	Crates = { { -80, -134, 4.2, 0.3 }, { 104, 116, 4, 0.2 }, { -34, 130, 4.2, -0.3 } },
	Laundry = { { -78, -182, -38, -182 }, { -72, -140, -30, -140 } },
	Signs = {
		{ 148, -40, -1.2, "TUBS THIS WAY.\nBRING A TOWEL." },
		{ 196, -110, -1.9, "NO DIVING\nIN THE LAVA" },
	},
}

local Island: Common.Island = {} :: any

Island.Top = 88

function Island.height(stop: Stop): T.HeightFn
	local ground = Layout.ground(stop, {
		Level = GROUND,
		Wobble = 24,
		Seed = 11.9,
		Beach = 54,
		Land = M.Ground,
		Lair = LAIR,
		Floor = M.Slate,
		Rim = M.Basalt,
	})
	return function(x, z)
		local height, material = ground(x, z)
		-- Tierra quemada, con hierba donde todavía se atreve
		if material == M.Ground and Common.noise(x, z, 0.035, 9) > 0.05 then
			return height, M.Grass
		end
		return height, material
	end
end

local WOOD = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local PIPE = { Material = M.Metal, CastShadow = true } :: Build.Options
local CLOTH = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local SOLID = { Material = M.SmoothPlastic, CastShadow = true } :: Build.Options
local LIME = { Material = M.Slate, CastShadow = false } :: Build.Options
local WATER =
	{ Material = M.SmoothPlastic, Transparency = 0.16, CanCollide = false, CastShadow = false } :: Build.Options
local BRASS, CRUST = Tones.Gold:Lerp(Tones.Timber, 0.34), Tones.Walls[4]
local FOAM = Tones.Teal:Lerp(Tones.Cream, 0.55)

-- Agua y vapor ----------------------------------------------------------------------------------------------

-- Vapor que sale de una pieza. `up` = cuál de sus caras mira hacia arriba (los cilindros están acostados).
local function steam(part: BasePart, size: number, up: Enum.NormalId): ParticleEmitter
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.EmissionDirection = up
	puff.Rate, puff.Speed, puff.Lifetime = 1.6, NumberRange.new(2, 4), NumberRange.new(2.4, 3.6)
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 2.4) })
	puff.Color = ColorSequence.new(Tones.Cream)
	puff.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.6),
		NumberSequenceKeypoint.new(1, 1),
	})
	puff.SpreadAngle = Vector2.new(12, 12)
	puff.Parent = part
	return puff
end

-- Tina: medio tonel con el agua por el tobillo (14 piezas). `top` = por dónde se pisa. Devuelve el tonel y su vapor.
local function tub(parent: Instance, top: CFrame, radius: number, tall: number): (Part, ParticleEmitter)
	local cask = Build.column(parent, radius, tall, top * at3(0, -tall, 0), Tones.Wood, WOOD)
	for _, height in { 0.6, tall - 2.6 } do
		Build.column(parent, radius + 0.4, 1, top * at3(0, height - tall, 0), Tones.Iron, IRON)
	end
	local wide = radius * 2 * math.tan(math.pi / 10) + 0.2
	for index = 1, 10 do
		local stave = top * A(0, index / 10 * TAU, 0) * at3(0, 0.4, 0.4 - radius)
		local tone = if index % 2 == 0 then Tones.Wood else Tones.Pale
		Build.part(parent, v3(wide, 2.4 + index % 3 * 0.4, 0.9), stave, tone, TRIM)
	end
	local water = Build.column(parent, radius - 0.7, 0.8, top, Tones.Teal, WATER)
	return cask, steam(water, radius * 0.5, Enum.NormalId.Right)
end

-- Poza: el agua y su borde de cal, sobre un bloque (5 piezas). `top` = centro de su cima.
local function spring(parent: Instance, top: CFrame, wide: number, deep: number)
	for _, side in { -1, 1 } do
		Build.part(parent, v3(3.4, 2.8, deep + 2.4), top * at3(side * (wide / 2 - 0.5), 0, 0), CRUST, LIME)
		Build.part(parent, v3(wide + 2, 2.6, 3.4), top * at3(0, 0, side * (deep / 2 - 0.5)), CRUST, LIME)
	end
	local water = Build.part(parent, v3(wide - 3, 0.8, deep - 3), top * at3(0, 0.5, 0), Tones.Teal, WATER)
	steam(water, 5, Enum.NormalId.Top)
end

-- Caída de agua: el paño, dos vetas de espuma y el borbotón de abajo (5 piezas). `lip` = por donde rebosa, de cara a -Z.
local function fall(parent: Instance, lip: CFrame, wide: number, drop: number)
	Build.part(parent, v3(wide, drop + 1.8, 0.9), lip * at3(0, 0.9 - drop / 2, -1.2), Tones.Teal, WATER)
	Build.part(parent, v3(wide, 0.5, 4.4), lip * at3(0, 1.5, 0.6), Tones.Teal, WATER)
	for _, side in { -1, 1 } do
		local streak = lip * at3(side * wide * 0.27, 0.8 - drop / 2, -1.5)
		Build.part(parent, v3(wide * 0.16, drop + 1.6, 0.6), streak, FOAM, CLOTH)
	end
	Build.part(parent, v3(wide + 1.4, 1.5, 2.6), lip * at3(0, 0.9 - drop, -2.2), FOAM, CLOTH)
end

-- Rebosadero de latón, como el de una bañera (6 piezas). `wall` = en la pared, de cara a -Z.
local function overflow(parent: Instance, wall: CFrame)
	local out = wall * A(-QUARTER, 0, 0)
	Build.column(parent, 7.4, 6, out * at3(0, -4, 0), BRASS, PIPE)
	Build.column(parent, 5.6, 6.4, out * at3(0, -4, 0), Tones.Ink, PIPE)
	for index = -1, 1 do
		Build.part(parent, v3(1.1, 11, 1), wall * at3(index * 3.2, 0, -2.4), BRASS, IRON)
	end
end

-- Lo que flota en la última tina: dos zanahorias y el cucharón (6 piezas).
local function soup(parent: Instance, top: CFrame)
	local carrot = Tones.Clay:Lerp(Tones.Mustard, 0.5)
	for _, spot in { { -3.6, 2, 0.5 }, { 2.8, 4, -0.9 } } do
		local body = top * at3(spot[1], 0.9, spot[2]) * A(0.2, spot[3], 1.2)
		Build.post(parent, 1.5, 5, body, carrot, CLOTH)
		Build.post(parent, 1.1, 2.2, body * at3(0, -2, 0), Tones.IvyLight, CLOTH)
	end
	local ladle = top * at3(4.4, 1, -3) * A(0.3, 0.6, -0.5)
	Build.post(parent, 0.7, 13, ladle, Tones.Iron, IRON)
	Build.column(parent, 2, 1.6, ladle * at3(0, -0.6, 0), Tones.Iron, IRON)
end

-- Lava ------------------------------------------------------------------------------------------------------

-- Grifo de gigante (22 piezas). `wall` = de dónde sale, en la pared del cono, de cara a -Z. Devuelve su boca.
local function tap(parent: Instance, wall: CFrame, text: string): Vector3
	local model = Build.model(parent, "Grifo")
	local dark = BRASS:Lerp(Tones.Ink, 0.25)
	local out = wall * A(-QUARTER, 0, 0)
	Build.column(model, 11, 5, out * at3(0, -3, 0), dark, PIPE)
	Build.column(model, 5.8, 38, out, BRASS, PIPE)
	Build.column(model, 6.9, 2.4, out * at3(0, 10, 0), dark, PIPE)
	-- El cuerpo, con su llave en cruz
	local body = wall * at3(0, 0, -23)
	Build.column(model, 8, 15, body * at3(0, -7.6, 0), BRASS, PIPE)
	Build.column(model, 8.8, 2.2, body * at3(0, 5.6, 0), dark, PIPE)
	Build.column(model, 3.2, 10, body * at3(0, 7.4, 0), BRASS, PIPE)
	local wheel = body * at3(0, 18.4, 0) * A(0, 0.5, 0)
	for index = 0, 1 do
		local bar = wheel * A(0, index * QUARTER, 0)
		Build.part(model, v3(27, 3.8, 3.8), bar, BRASS, PIPE)
		for _, side in { -1, 1 } do
			Build.ball(model, 6.6, (bar * at3(side * 13.6, 0, 0)).Position, Tones.Maroon, SOLID)
		end
	end
	Build.column(model, 5, 3, wheel * at3(0, 0.8, 0), Tones.Cream, SOLID)
	Build.column(model, 3.2, 3.6, wheel * at3(0, 0.8, 0), Tones.Maroon, SOLID)
	-- El codo y la boca
	local elbow = wall * at3(0, 0, -38)
	Build.ball(model, 12.4, elbow.Position, BRASS, PIPE)
	Build.column(model, 5.8, 11, elbow * at3(0, -11, 0), BRASS, PIPE)
	Build.column(model, 7, 2.6, elbow * at3(0, -12.4, 0), dark, PIPE)
	Build.beam(model, (wall * at3(0, -19, 2)).Position, (wall * at3(0, -6, -17)).Position, 3, 3, Tones.Iron, IRON)
	Village.plaque(model, elbow * at3(0, 1.4, -7), 21, 6.4, text, Tones.Maroon)
	return (elbow * at3(0, -11, 0)).Position
end

-- Chorro de lava, de dos hebras: quema igual que los ríos.
local function jet(parent: Instance, mouth: Vector3, floor: number)
	for _, strand in { { 0, 0, 9 }, { 1, 1.6, 5.4 }, { -1, -1.2, 5 } } do
		local from = mouth + v3(strand[1], 0, strand[2])
		Kit.lavaRiver(parent, from, v3(from.X, floor, from.Z), strand[3])
	end
end

-- Bañera con patas de león (15 piezas). `base` = en el suelo; mide 44 a lo largo de Z y 20 de alto.
local function bath(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Banera")
	for _, layer in { { 5, 13, 8.6, 0.05 }, { 18, 2, 9.8, 0 } } do
		local y, tall, radius = layer[1], layer[2], layer[3]
		local tone = Tones.Cream:Lerp(Tones.Pale, layer[4])
		Build.part(model, v3(radius * 2, tall, 24), base * at3(0, y + tall / 2, 0), tone, SOLID)
		for _, side in { -1, 1 } do
			Build.column(model, radius, tall, base * at3(0, y, side * 12), tone, SOLID)
		end
	end
	Build.part(model, v3(13, 2.4, 30), base * at3(0, 4.4, 0), Tones.Cream:Lerp(Tones.Pale, 0.34), SOLID)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local foot = base * at3(x * 6.4, 0, z * 13)
			Build.part(model, v3(2.8, 6, 2.8), foot * at3(0, 3.6, 0) * A(0, 0, x * 0.3), Tones.Gold, IRON)
			Build.ball(model, 4.4, (foot * at3(x * 0.8, 1.6, 0)).Position, Tones.Gold, IRON)
		end
	end
end

-- Lo que sobró del baño: seis cosas de alguien enorme, al pie de la pared del cráter. `base` = de cara al centro (-Z).
local LEFTOVERS: { (parent: Instance, base: CFrame) -> () } = {
	-- El jabón, mordido
	function(parent, base)
		Build.part(parent, v3(20, 7, 7), base * at3(0, 3.4, 2.4), Tones.Teal, SOLID)
		Build.part(parent, v3(12, 7, 5), base * at3(-4, 3.4, -3.4), Tones.Teal, SOLID)
		for index = 0, 3 do
			local bubble = base * at3(index * 3.6 - 8, 7 + index % 2 * 1.6, index % 3 - 1)
			Build.ball(parent, 2.6 + index % 3, bubble.Position, FOAM, CLOTH)
		end
		Village.plaque(parent, base * at3(-4, 3.6, -5.8), 9, 3, "SOAP", Tones.Navy)
	end,
	-- La esponja
	function(parent, base)
		Build.part(parent, v3(17, 10, 10), base * at3(0, 5, 0) * A(0, 0.2, 0.06), Tones.Mustard, SOLID)
		for index, hole in { { -5, 7, 3 }, { 0, 4, 2.4 }, { 5, 7.6, 2.2 }, { 4, 3, 3 }, { -4, 2.6, 2 } } do
			local spot = base * at3(hole[1], hole[2], 0) * A(0, 0.2, 0.06) * at3(0, 0, -4.9)
			Build.part(
				parent,
				v3(hole[3], hole[3], 0.6),
				spot * A(0, 0, index),
				Tones.Mustard:Lerp(Tones.Timber, 0.5),
				CLOTH
			)
		end
	end,
	-- El cepillo de la espalda
	function(parent, base)
		local handle = base * at3(-4, 0, 0) * A(-0.62, 0, 0.18)
		Build.part(parent, v3(3, 40, 2.4), handle * at3(0, 24, 0), Tones.Pale, WOOD)
		Build.part(parent, v3(9, 15, 3.4), handle * at3(0, 6.6, 0), Tones.Pale, WOOD)
		Build.part(parent, v3(8, 14, 3), handle * at3(0, 6.6, -3), Tones.Cream, SOLID)
	end,
	-- El champú
	function(parent, base)
		Build.column(parent, 5.6, 15, base, Tones.Maroon, SOLID)
		Build.column(parent, 3.6, 2, base * at3(0, 15, 0), Tones.Maroon, SOLID)
		Build.column(parent, 2.6, 4.4, base * at3(0, 17, 0), Tones.Cream, SOLID)
		Village.plaque(parent, base * at3(0, 8, -5.8), 9, 5, "NO TEARS", Tones.Teal)
	end,
	-- Las toallas
	function(parent, base)
		for index, tone in { Tones.Teal, Tones.Cream, Tones.Maroon, Tones.Mustard } do
			local fold = base * at3(0, index * 3 - 1.5, 0) * A(0, index % 2 * 0.16 - 0.08, 0)
			Build.part(parent, v3(19, 2.9, 12), fold, tone, SOLID)
			Build.part(parent, v3(2, 3, 12.2), fold * at3(6.6, 0, 0), Tones.Cream:Lerp(tone, 0.2), CLOTH)
		end
	end,
	-- El tapón, con su cadena pared arriba
	function(parent, base)
		local plug = base * at3(0, 6.4, -1) * A(QUARTER - 0.5, 0, 0)
		Build.column(parent, 7.4, 3, plug, Tones.Ink, SOLID)
		Build.column(parent, 5.6, 5, plug, Tones.Ink, SOLID)
		for index = 0, 7 do
			local link = base * at3(0, 7.4 + index * 1.7, 3.6 + index * 2.1) * A(-0.68, 0, index % 2 * QUARTER)
			Build.part(parent, v3(2.6, 3.4, 0.8), link, Tones.Iron, IRON)
		end
		Village.plaque(parent, base * at3(11, 6, 0) * A(0, 0, 0.05), 11, 4.4, "DO NOT PULL", Tones.Maroon)
	end,
}

-- La playa --------------------------------------------------------------------------------------------------

-- Caseta de baño con ruedas, de las de antes (22 piezas). La puerta mira a -Z.
local function hut(parent: Instance, base: CFrame, paint: Color3)
	local model = Build.model(parent, "Caseta")
	local body = base * at3(0, 6.8, 0)
	Build.part(model, v3(8.6, 9, 8.6), body, paint, WOOD)
	for _, side in { -1, 1 } do
		Build.part(model, v3(8.9, 8.8, 1.7), body * at3(0, 0, side * 2.4), Tones.Cream, TRIM)
		Build.part(model, v3(1.4, 8.8, 8.9), body * at3(side * 3.5, 0, 0), Tones.Cream, TRIM)
		-- El tejado
		local slab = body * at3(side * 2.7, 6.3, 0) * A(0, 0, -side * 0.72)
		Build.part(model, v3(7.4, 0.8, 11), slab, Tones.Roof[if side > 0 then 1 else 3], WOOD)
		Build.part(
			model,
			v3(8.4, 3.8, 4.3),
			body * at3(side * 2.15, 6.3, 0) * A(0, side * -QUARTER, 0),
			paint,
			{ Material = M.WoodPlanks, Shape = Enum.PartType.Wedge, CanCollide = false }
		)
		for _, z in { -2.6, 2.6 } do
			local axle = base * at3(side * 4.3, 2, z) * A(0, 0, QUARTER)
			Build.column(model, 2.2, 1, axle * at3(0, -0.5, 0), Tones.Timber, TRIM)
		end
	end
	Build.part(model, v3(0.9, 0.9, 11.4), body * at3(0, 8.9, 0), Tones.Timber, TRIM)
	Village.door(model, body * at3(0, -4.4, -4.5), 2.8, 6, Tones.Timber, true)
end

-- Sombrilla cuadrada con su toalla (8 piezas).
local function shade(parent: Instance, base: CFrame, paint: Color3)
	local pole = base * at3(3.4, 0, 0) * A(0.06, 0, -0.1)
	Build.post(parent, 0.6, 11, pole * at3(0, -1, 0), Tones.Pale, TRIM)
	local top = pole * at3(0, 9.6, 0)
	Build.part(parent, v3(9, 0.6, 9), top, paint, SOLID)
	Build.part(parent, v3(9.2, 0.8, 2.4), top, Tones.Cream, CLOTH)
	Build.part(parent, v3(2.4, 0.9, 9.2), top, Tones.Cream, CLOTH)
	Build.part(parent, v3(4.4, 1.2, 4.4), top * at3(0, 0.6, 0), paint, CLOTH)
	local towel = base * at3(-2.4, 0.15, 0) * A(0, 0.12, 0)
	Build.part(parent, v3(4.4, 0.3, 8.6), towel, paint, CLOTH)
	Build.part(parent, v3(4.5, 0.36, 1.4), towel * at3(0, 0, -2.6), Tones.Cream, CLOTH)
end

-- Chancla de gigante, humeando (5 piezas). La punta mira a -Z.
local function flipFlop(parent: Instance, base: CFrame, side: number)
	Build.part(parent, v3(7, 1.6, 11), base * at3(0, 0.8, -3), Tones.Teal, SOLID)
	Build.part(parent, v3(5.6, 1.6, 9), base * at3(side * 0.5, 0.8, 5), Tones.Teal, SOLID)
	local toe = base * at3(0, 1.6, -5.6)
	Build.post(parent, 0.9, 1.6, toe, Tones.Maroon, CLOTH)
	for _, reach in { -3.2, 3.2 } do
		Build.beam(
			parent,
			(toe * at3(0, 1.4, 0)).Position,
			(base * at3(reach, 1.4, 1.6)).Position,
			1.1,
			0.8,
			Tones.Maroon,
			CLOTH
		)
	end
end

-- En los tejados: una tina con toalla o, en las casas altas, la caldera (unas 16 piezas).
local function crown(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
	local side = if house.Mirror then 1 else -1
	local model = Build.model(parent, "Tejado")
	if house.Floors == 1 then
		local spot = roof * at3(side * 10, 0, 5)
		tub(model, spot * at3(0, 4.4, 0), 5.4, 4.4)
		Village.crate(model, spot * at3(-side * 7.6, 0, 0) * A(0, 0.2, 0), 2.6)
		Build.part(model, v3(0.3, 4, 3), spot * at3(0, 4, -5.8) * A(0, QUARTER, 0), Layout.paint(index), CLOTH)
		return
	end
	local boiler = roof * at3(0, 21, 2) * A(QUARTER, 0, 0)
	Build.column(model, 5, 15, boiler * at3(0, -7.5, 0), Tones.Iron:Lerp(Tones.StoneDark, 0.4), PIPE)
	for _, along in { -5, 0, 5 } do
		Build.column(model, 5.4, 1, boiler * at3(0, along - 0.5, 0), BRASS, IRON)
	end
	local front = roof * at3(0, 21, -5.7)
	Build.column(model, 2.4, 0.8, front * at3(0, 1.6, 0) * A(-QUARTER, 0, 0), Tones.Cream, CLOTH)
	Build.part(model, v3(0.5, 2, 0.4), front * at3(0.5, 2, -0.9) * A(0, 0, -0.8), Tones.Maroon, CLOTH)
	Build.part(
		model,
		v3(4, 1.6, 0.6),
		front * at3(0, -2.4, -0.2),
		Tones.Ember,
		{ Material = M.Neon, CanCollide = false }
	)
	local stack = Build.post(model, 2.4, 13, roof * at3(0, 24, 6) * A(0, 0, side * 0.12), Tones.Iron, PIPE)
	steam(stack, 3, Enum.NormalId.Top)
	for _, x in { -1, 1 } do
		Build.beam(
			model,
			(roof * at3(x * 4.4, 21, 3)).Position,
			(roof * at3(x * 13, 9, 3)).Position,
			1.4,
			1.4,
			BRASS,
			IRON
		)
	end
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 51, Village.Skins.Ash)
	-- De cara al mar, a cierta distancia del cráter. Sin altura, en el suelo
	local function outward(angle: number, distance: number, y: number?): CFrame
		local point = Common.ring(LAIR, angle, distance)
		local spot = if y then place:at(point.X, y, point.Y) else place:spot(point.X, point.Y)
		return CFrame.lookAlong(spot, v3(math.cos(angle), 0, math.sin(angle)))
	end

	place:keep(GEYSER.X, GEYSER.Y, 26)
	for _, angle in { HOT, HOTTER } do
		place:clear(outward(angle, 100, 0).Position, outward(angle, SHORE + 8, 0).Position, 13)
	end
	for _, row in FALLS do
		place:keep(row[1], row[2], 9)
	end
	-- Delante del cartel grande y al pie de las tinas, nada
	place:clear(place:at(166, 0, 112), place:at(166, 0, 162), 8)
	place:clear(place:at(-80, 0, -122), place:at(24, 0, -122), 14)
	-- El pedestal de la bañera
	local relief = Instance.new("Folder")
	relief.Name = "Relieve"
	relief.Parent = folder
	Village.cliff(relief, outward(HOT, BASIN, GROUND), v3(34, TWO - GROUND, 46), 0.3, place.Skin)
	Build.solidGround(relief)
	local seat = Common.ring(LAIR, HOT, BASIN)
	place:keep(seat.X, seat.Y, 24)
	place.Crown = crown
	place:build(PLAN)

	-- Las pozas, del rebosadero del cráter a la tina del muelle
	local source = math.atan2(POOLS[1][2] - LAIR.At.Y, POOLS[1][1] - LAIR.At.X)
	overflow(folder, outward(source, 101.6, 63))
	fall(folder, outward(source, 103.6, 62), 9, 62 - POOLS[1][5])
	for index, row in POOLS do
		spring(folder, at3(place:at(row[1], row[5], row[2])), row[3], row[4])
		local lip, below = FALLS[index], POOLS[index + 1]
		local drop = row[5] - (if below then below[5] else GROUND + 2)
		fall(folder, at3(place:at(lip[1], row[5], lip[2])) * A(0, lip[3], 0), 9, drop)
	end
	local welcome = at3(place:at(192.6, GROUND + 2.4, 20))
	tub(folder, welcome, 8.4, 4)
	-- Alguien se esconde en la de abajo: asoma el tubo
	local snorkel = welcome * at3(3, -1, 2.6) * A(0.08, 0.6, 0.1)
	Build.column(folder, 0.5, 5, snorkel, Tones.Maroon, CLOTH)
	Build.column(folder, 0.56, 1.2, snorkel * at3(0, 4.4, 0), Tones.Cream, CLOTH)
	Build.column(folder, 1.8, 0.9, snorkel * at3(0, 0.8, 0), FOAM, CLOTH)
	Kit.duck(folder, outward(source, 91) * at3(0, -1, 0), 0.86)
	Village.plaque(folder, outward(source, 105.4, 74.6) * A(0, 0, 0.03), 27, 5, "LIFEGUARD ON DUTY", Tones.Maroon)

	-- Los grifos. El primero llena la bañera, que rebosa hasta la playa; el segundo cae al suelo
	local first = tap(folder, outward(HOT, 98, 74), "HOT")
	bath(folder, outward(HOT, BASIN, TWO))
	jet(folder, first, TWO + 19)
	local brim = TWO + 19.6
	local river = {
		outward(HOT, BASIN - 18, brim).Position,
		outward(HOT, BASIN + 18, brim).Position,
		outward(HOT, BASIN + 23, brim - 0.8).Position,
		outward(HOT, BASIN + 24.6).Position,
		outward(HOT, SHORE).Position,
	}
	for index = 1, 4 do
		Kit.lavaRiver(folder, river[index], river[index + 1], if index == 4 then 13 elseif index == 1 then 13 else 9)
	end
	local second = tap(folder, outward(HOTTER, 98, 74), "ALSO HOT")
	jet(folder, second, GROUND)
	local splash = outward(HOTTER, 136)
	Kit.lavaPool(folder, splash.Position - UP * 0.4, 10)
	Kit.lavaRiver(folder, splash.Position, outward(HOTTER, SHORE).Position, 13)
	for index = 0, 5 do
		local rock = splash * A(0, index * 1.05 + 0.5, 0) * at3(0, 0, 13)
		if index ~= 2 and index ~= 3 then
			Kit.rock(folder, rock.Position, Random.new(index + 7), 6 + index % 3 * 2, place.Skin.Dark)
		end
	end
	for _, angle in { HOT, HOTTER } do
		Kit.lavaPool(folder, outward(angle, SHORE).Position - UP * 0.4, 11)
	end
	-- Alguien se quitó las chanclas junto al segundo
	local beach = outward(HOTTER, SHORE + 2)
	flipFlop(folder, beach * at3(-19, 0, 2) * A(0, -1.3, 0), 1)
	flipFlop(folder, beach * at3(-20, 0, -7) * A(0, -1, 0), -1)

	-- Subida al cráter, de tina en tina
	Common.climb(stop, folder, LAIR, CLIMB, place.Avoid, function(frame, drop, index)
		local top = frame * A(0, -QUARTER, 0)
		local model = Build.model(folder, "Tina")
		tub(model, top, 8.4, 9)
		Village.plaque(model, top * at3(0, -4.6, -8.8), 12, 3.4, HEAT[index], Tones.Maroon)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				Build.post(model, 1.8, drop - 7, top * at3(x * 5.6, -drop - 1, z * 5.6), Tones.Timber, TIMBER)
			end
		end
		Build.column(model, 1.1, drop - 8, top * at3(0, -drop, 2), BRASS, PIPE)
		for level = 1, math.floor((drop - 8) / 10) do
			local low = level * 10 - drop - 9
			for turn = 0, 3 do
				local flank = top * A(0, turn * QUARTER, 0) * at3(0, 0, -5.6)
				local lean = if (level + turn) % 2 == 0 then 1 else -1
				Build.beam(
					model,
					(flank * at3(lean * -5.6, low, 0)).Position,
					(flank * at3(lean * 5.6, low + 9, 0)).Position,
					0.9,
					0.9,
					Tones.Timber,
					TRIM
				)
			end
		end
		if index == #CLIMB then
			soup(model, top)
		end
	end)

	-- El cráter: la cortina, las bañeras y lo que dejaron por medio
	local home = place:spot(LAIR.At.X, LAIR.At.Y)
	local gate = outward(CLIMB[#CLIMB][1], 90)
	for _, side in { -1, 1 } do
		Build.post(folder, 1.6, 24, gate * at3(side * 14, -4, 0), Tones.Timber, TIMBER)
		for index = 0, 4 do
			local strip = gate * at3(side * (12.6 - index * 1.7), 9.6, index % 2 * 1.2 - 0.6)
			local tone = if index % 2 == 0 then Tones.Maroon else Tones.Cream
			Build.part(folder, v3(2.1, 15, 0.5), strip * A(0, 0, side * 0.02 * index), tone, CLOTH)
		end
	end
	Build.part(folder, v3(31, 1, 1), gate * at3(0, 17.6, 0), BRASS, IRON)
	local ears = "DID YOU WASH\nYOUR EARS?"
	Village.plaque(folder, gate * at3(0, 22.4, 0), 24, 7, "BATH BUSY.\nTRY THE SEA.", Tones.Teal, ears)
	local pools = { Vector2.zero } -- la del centro es donde se baña él
	table.move(BossConfig.banista.Pools, 1, #BossConfig.banista.Pools, 2, pools)
	for index, pool in pools do
		local base = at3(home + v3(pool.X, -0.9, pool.Y))
		local wide = if index == 1 then 14 else 12
		Kit.plate(folder, base, wide, 1.7, CRUST, LIME)
		steam(Kit.plate(folder, base, wide - 2.6, 1.9, Tones.Teal:Lerp(FOAM, 0.2), CLOTH)[1], 5, Enum.NormalId.Top)
	end
	for index, leave in LEFTOVERS do
		local spot = outward(index / 6 * TAU + 0.4, 70).Position
		leave(Build.model(folder, "Olvidado"), Common.facing(spot, home))
	end
	local plume = Build.part(folder, v3(30, 1, 30), at3(home + UP * 24), Tones.Cream, {
		Transparency = 1,
		CanCollide = false,
	})
	local puff = steam(plume, 22, Enum.NormalId.Top)
	puff.Speed, puff.Lifetime = NumberRange.new(9, 14), NumberRange.new(8, 11)

	-- La otra subida: una tina reventada, que te suelta en el borde del cráter
	local pit = place:spot(GEYSER.X, GEYSER.Y, 2)
	local landing = outward(math.pi, 91).Position
	local cask, burst = tub(folder, at3(pit), 6.4, 4)
	local power = Kit.powerFor(pit, landing)
	cask.Name = "Geiser"
	cask:SetAttribute("Bounce", power)
	cask:SetAttribute("BounceDir", Kit.aim(pit, power, landing))
	burst.Rate, burst.Speed, burst.Lifetime = 8, NumberRange.new(24, 38), NumberRange.new(0.8, 1.3)
	for index = 0, 3 do
		local angle = index * 0.9 + 1.8
		local rock = place:spot(GEYSER.X + math.cos(angle) * 18, GEYSER.Y + math.sin(angle) * 18)
		Kit.rock(folder, rock, Random.new(index + 40), 15, place.Skin.Stone)
	end

	-- La playa y las azoteas
	local paints = { Tones.Maroon, Tones.Teal, Tones.Navy }
	for index, spot in { { 244, 84, -1.7 }, { 239, 100, -1.5 }, { 232, 116, -1.7 }, { 228, -98, -1.3 } } do
		hut(folder, place:frame(spot[1], spot[2], spot[3]), paints[index % 3 + 1])
		place:keep(spot[1], spot[2], 12)
	end
	for index, spot in
		{
			{ 262, 90, -1.4 },
			{ 256, 110, -1.7 },
			{ 262, -20, -1.4 },
			{ 142, 128, 2.6 },
			{ 116, 146, 2.2 },
			{ 204, -72, 2.9 },
			{ 52, -188, 0.4 },
			{ 10, -138, 0.4 },
			{ -36, 180, 2.8 },
		}
	do
		shade(folder, place:frame(spot[1], spot[2], spot[3]), paints[index % 3 + 1])
		place:keep(spot[1], spot[2], 9)
	end
	Village.plaque(
		folder,
		CFrame.lookAlong(place:at(161, GROUND + 7.4, 136), Vector3.xAxis) * A(0, 0, 0.01),
		46,
		7.4,
		"WATER: HOT. LAVA: HOTTER.",
		Tones.Maroon
	)

	tub(folder, at3(place:spot(-97, 134, 4.4)), 5.4, 4.4)

	-- En el volcán no crece nada
	place:keep(LAIR.At.X, LAIR.At.Y, LAIR.Cone)

	place:plant(51, 40, 27, { Palm = 0.34, Tree = 0, Bush = 0.3, Dead = 0.2, Rock = place.Skin.Stone })
end

return Island
