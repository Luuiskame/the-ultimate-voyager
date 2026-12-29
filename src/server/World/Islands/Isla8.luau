--!strict
-- Isla 8, Tempo Isle: un pueblo de músicos de puerto. Los instrumentos se hacían con lo que traía el mar (violines de barca,
-- arpas de cuaderna, tubas de bocina) y cada casa lleva el suyo en el tejado. Hasta que llegó un director nuevo y los
-- despidió a todos, uno a uno, por toser.
--
-- Arriba, dentro de una concha, está El Tablado: 5 por 5 losas donde dirige Maestro Chasquido (sus medidas, en BossConfig).
-- Se sube por el teclado del órgano de vapor, que es justo lo que pide por favor que no se haga.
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
local ONE, TWO, THREE = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2, GROUND + Kit.STOREY * 3
local LAIR: Common.Lair = {
	At = Vector2.new(40, -24),
	Floor = 44,
	Rim = 55,
	Bowl = 74,
	In = 84,
	Out = 96,
	Cone = 112,
}
-- El teclado, hasta el borde: ángulo desde el centro del tablado, distancia y altura de cada tecla.
local CLIMB =
	{ { 2.42, 142, 15 }, { 2.6, 134, 24 }, { 2.78, 126, 33 }, { 2.96, 118, 42 }, { 3.14, 110, 51 }, { 3.32, 101, 60 } }
local TILES = BossConfig.chasquido.Tiles

local PLAN: Layout.Plan = {
	Slope = { Lair = LAIR, Tiers = { { 120, THREE }, { 142, TWO }, { 164, ONE } }, Open = { { 2.88, 0.62 } } },
	Blocks = {
		-- Al suroeste, junto al teclado
		{ -92, 140, 96, 88, ONE },
		{ -92, 140, 62, 56, TWO },
		{ 8, 104, 40, 34, ONE },
		-- Noroeste, sureste y este
		{ -110, -158, 64, 56, ONE },
		{ 140, 142, 68, 56, ONE },
		{ 196, -62, 56, 64, ONE },
		-- Medios escalones
		{ -92, 104, 20, 16, 28, ONE },
		{ -154, -150, 24, 26, 14, GROUND },
		{ 196, -106, 26, 24, 14, GROUND },
	},
	Crags = {
		{ -214, 88, 26, 22, 8, 0.3 },
		{ -206, -128, 28, 22, 9, -0.24 },
		{ 92, 236, 28, 22, 8, 0.4 },
		{ 208, 130, 26, 22, 9, 0.2 },
	},
	Ramps = {
		{ -184, 108, -140, 108, 12 },
		{ 156, 76, 156, 114, 12 },
	},
	Bridges = {
		{ -44, 112, -12, 108 },
	},
	Lodges = {
		{
			X = -118,
			Z = 78.5,
			Door = NORTH,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Maroon,
			Note = "I COUGHED ONCE. ONCE.",
		},
		{
			X = -157.5,
			Z = 141,
			Door = WEST,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Teal,
			Note = "WE ONLY KNOW ONE SONG.",
		},
		{
			X = -17,
			Z = 150,
			Door = EAST,
			Floors = 2,
			Wall = 3,
			Paint = Tones.Navy,
			Note = "PRACTICE QUIETLY. HE HEARS.",
			Bridge = { -44, 158 },
		},
		{
			X = -100,
			Z = -103,
			Door = SOUTH,
			Floors = 2,
			Wall = 2,
			Paint = Tones.Teal,
			Mirror = true,
			Note = "THE TRIANGLE WAS MY IDEA.",
			Bridge = { -108, -130 },
		},
		{
			X = 88.5,
			Z = 142,
			Door = WEST,
			Floors = 1,
			Wall = 5,
			Paint = Tones.Maroon,
			Note = "GONE SOLO.",
		},
		{
			X = 196,
			Z = -12.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Navy,
			Mirror = true,
			Note = "HE FIRED THE DRUMS FIRST.",
		},
	},
	Loot = { { -108, 156 }, { 160, 156 }, { 212, -80 } },
	Paths = {
		{ -206, 20, -142, 32 },
		{ -140, 32, -84, 58 },
		{ -196, 36, -194, 104 },
		{ -126, 22, -102, -62 },
	},
	Fences = {
		{ { -139, 118 }, { -139, 132 }, { -139, 150 }, { -139, 168 } },
		{ { -46, 128 }, { -46, 142 } },
		{ { 173, 122 }, { 173, 138 }, { 173, 154 } },
	},
	Beds = {
		{ -162, 40 },
		{ -98, 26 },
		{ -140, 62 },
		{ -76, -84 },
		{ 26, 142 },
		{ 214, 14 },
		{ 58, 122 },
		{ -204, 48 },
	},
	Pots = { { -204, -34, 3 }, { 236, 40, 3 }, { 18, 214, 4 } },
	Boats = { { -214, 60, 0.6, Tones.Teal, true }, { -196, -70, -0.8, Tones.Maroon } },
	Lamps = {
		{ -154, 12, 2.6 },
		{ -98, 62, 0.4 },
		{ -178, 96, 1.4 },
		{ -120, -66, 0 },
		{ -116, 162, 2.2 },
		{ 60, 128, 1.2 },
		{ 176, 22, 0.3 },
	},
	Barrels = { { -56, 104, 1.1 }, { 128, 122, 1.2 }, { 178, -40, 1.1 } },
	Crates = { { -132, 176, 4.2, 0.3 }, { 118, 128, 4, -0.3 }, { -90, -140, 4.2, 0.2 }, { -68, 118, 4.2, 0.3 } },
	Clay = { { -94, 70, 1.1 }, { 218, 4, 1 } },
	Signs = {
		{ -190, 46, 1.9, "TONIGHT: MAESTRO SNAP. ENCORE MANDATORY." },
		{ -92, 40, 1.6, "PLEASE DO NOT CLIMB THE PIANO" },
	},
}

local Island: Common.Island = {} :: any

Island.Top = 62

function Island.height(stop: Stop): T.HeightFn
	return Layout.ground(stop, {
		Level = GROUND,
		Wobble = 26,
		Seed = 118.4,
		Beach = 34,
		Land = M.Grass,
		Lair = LAIR,
		Floor = M.Slate,
		Rim = M.Rock,
	})
end

local WOOD = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local BRASS = { Material = M.Metal, CastShadow = true } :: Build.Options
local SMOOTH = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options

local GILT = Tones.Gold:Lerp(Tones.Timber, 0.34)
local VARNISH = Tones.Wood:Lerp(Tones.Maroon, 0.36)
local IVORY, EBONY = Tones.Cream:Lerp(Tones.Pale, 0.3), Tones.Timber:Lerp(Tones.Ink, 0.4)

-- Instrumentos ----------------------------------------------------------------------------------------------

-- Tambor con sus dos palillos encima (16 piezas).
local function drum(parent: Instance, base: CFrame, paint: Color3)
	local model = Build.model(parent, "Tambor")
	local radius, tall = 7, 7.4
	Build.column(model, radius, tall, base, paint, { Material = M.WoodPlanks, CastShadow = true })
	for _, height in { 0, tall - 1.1 } do
		Build.column(model, radius + 0.5, 1.2, base * at3(0, height, 0), Tones.Timber, TRIM)
	end
	Build.column(model, radius - 0.3, 0.4, base * at3(0, tall, 0), IVORY, { Material = M.SmoothPlastic })
	-- Las cuerdas, en zigzag
	for index = 0, 7 do
		local side = base * A(0, index / 8 * TAU, 0) * at3(0, tall / 2, -radius - 0.2)
		local lean = if index % 2 == 0 then 0.75 else -0.75
		Build.part(model, v3(0.4, 8.7, 0.4), side * A(0, 0, lean), Tones.Rope, SMOOTH)
	end
	for _, side in { -1, 1 } do
		local stick = base * at3(side * 2.6, tall + 0.9, 1) * A(0, side * -0.2, 0) * A(QUARTER, 0, 0)
		Build.post(model, 0.8, 12, stick * at3(0, -6, 0), Tones.Pale, TRIM)
		Build.ball(model, 2, (stick * at3(0, -6, 0)).Position, Tones.Maroon, TRIM)
	end
end

-- Violín de pie: por detrás es una barca; por delante, dos tapas de tonel, un remo por mástil y maromas por cuerdas (unas
-- 35 piezas). Mira a -Z.
local function fiddle(parent: Instance, base: CFrame, paint: Color3)
	local model = Build.model(parent, "Violin")
	local body = base * A(0.12, 0, 0)
	Village.dinghy(model, body * at3(0, 6.6, 2.6) * A(0, math.pi, 0) * A(QUARTER, 0, 0), paint)
	for _, belly in { { 4.4, 4.6 }, { 10.8, 3.6 } } do
		local disc = body * at3(0, belly[1], 0) * A(-QUARTER, 0, 0)
		Build.column(model, belly[2] + 0.5, 1, disc, Tones.Timber, TRIM)
		Build.column(model, belly[2], 1.3, disc, VARNISH, WOOD)
	end
	for _, side in { -1, 1 } do
		Build.part(model, v3(0.5, 2.8, 0.4), body * at3(side * 1.7, 7.4, -1.3) * A(0, 0, side * 0.14), Tones.Ink, TRIM)
		Build.part(model, v3(2.2, 0.5, 0.5), body * at3(side * 1.2, 21.6, -1), Tones.Timber, TRIM)
	end
	Build.part(model, v3(1.4, 11, 0.9), body * at3(0, 17.4, -1), Tones.Timber, WOOD)
	Build.part(model, v3(2.4, 2.4, 1.4), body * at3(0, 23.6, -0.8) * A(0, 0, QUARTER / 2), Tones.Timber, TRIM)
	Build.part(model, v3(3.4, 0.8, 0.9), body * at3(0, 5.6, -1.6), Tones.Pale, TRIM)
	Build.part(model, v3(1.8, 3.4, 0.7), body * at3(0, 2.2, -1.5), Tones.Timber, TRIM)
	for index = -1, 1 do
		Build.part(model, v3(0.16, 19, 0.16), body * at3(index * 0.4, 12.6, -2), Tones.Cream, SMOOTH)
	end
	-- El arco, apoyado
	local bow = body * at3(6, 8.8, -1.4) * A(0, 0, 0.3)
	Build.part(model, v3(0.5, 19, 0.5), bow, Tones.Pale, TRIM)
	Build.part(model, v3(0.2, 18, 0.2), bow * at3(-0.9, 0, 0), Tones.Cream, SMOOTH)
end

-- Bocina de latón, dormida y a oscuras (8 piezas). Suena hacia -Z.
local function horn(parent: Instance, base: CFrame, tall: number)
	local model = Build.model(parent, "Bocina")
	Build.column(model, 1.3, tall, base, GILT, BRASS)
	Build.column(model, 1.9, 1, base * at3(0, tall * 0.4, 0), Tones.Iron, IRON)
	local bell = base * at3(0, tall, 0) * A(-1.02, 0, 0)
	Build.ball(model, 3.2, bell.Position, GILT, IRON)
	for index, ring in { { 1.6, 3.6 }, { 2.7, 2.6 }, { 4.2, 2 }, { 5.8, 1.4 } } do
		local along = ({ 0.8, 4.2, 6.6, 8.4 })[index]
		Build.column(model, ring[1], ring[2], bell * at3(0, along, 0), GILT, BRASS)
	end
	Build.column(model, 4.8, 0.4, bell * at3(0, 9.6, 0), Tones.Ink, IRON)
end

-- Arpa: una cuaderna de barco, un palo y ocho maromas (14 piezas). Se ve de frente desde -Z.
local function harp(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Arpa")
	local function point(x: number, y: number): Vector3
		return (base * at3(x, y, 0)).Position
	end
	Build.part(model, v3(22, 2.4, 8), base * at3(0, 1, 0), Tones.Timber, WOOD)
	Build.beam(model, point(-8.6, 1), point(-9.4, 30), 2.4, 2.4, GILT, BRASS)
	Build.beam(model, point(8.6, 1), point(4, 22), 3, 3.4, Tones.Maroon, WOOD)
	Build.beam(model, point(-10, 29.6), point(-3, 25.6), 2.2, 2.6, Tones.Timber, WOOD)
	Build.beam(model, point(-3.4, 25.4), point(4.8, 23), 2.2, 2.6, Tones.Timber, WOOD)
	Build.part(model, v3(4, 4, 2.8), base * at3(-9.6, 31, 0) * A(0, 0, QUARTER / 2), GILT, BRASS)
	for index = 0, 7 do
		local t = (index + 0.6) / 8
		local x = -7.6 + t * 12.6
		local low, high = 2 + math.max(0, x - 4) * 4.4, 28.6 - t * 5.6
		Build.beam(model, point(x + 1.4, low), point(x, high), 0.24, 0.24, Tones.Cream, SMOOTH)
	end
end

-- Atril de hierro con su partitura (6 piezas). Se lee desde -Z.
local function stand(parent: Instance, base: CFrame)
	Build.part(parent, v3(3.4, 0.4, 0.5), base * at3(0, 0.2, 0) * A(0, 0.6, 0), Tones.Iron, IRON)
	Build.part(parent, v3(3.4, 0.4, 0.5), base * at3(0, 0.2, 0) * A(0, -0.9, 0), Tones.Iron, IRON)
	Build.post(parent, 0.5, 5.4, base, Tones.Iron, IRON)
	local desk = base * at3(0, 5.8, 0) * A(0.5, 0, 0)
	Build.part(parent, v3(4.8, 3.4, 0.3), desk, Tones.Timber, TRIM)
	Build.part(parent, v3(4.2, 2.8, 0.3), desk * at3(0, 0, -0.12), Tones.Cream, SMOOTH)
	Build.part(parent, v3(3.4, 0.24, 0.3), desk * at3(0, 0.4, -0.2), Tones.Ink, SMOOTH)
end

-- Metrónomo: el palo mayor de un barco hace de péndulo, parado a medio compás y señalando el camino (unas 25 piezas). Mira
-- a -Z.
local function metronome(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Metronomo")
	local tall = 46
	Build.part(model, v3(36, 7, 26), base * at3(0, 1.5, 0), Tones.StoneDark, { Material = M.Slate })
	Build.part(model, v3(31, 3, 21), base * at3(0, 6.4, 0), Tones.Timber, WOOD)
	local body = base * at3(0, 7.9, 0)
	Build.part(model, v3(10, tall, 16), body * at3(0, tall / 2, 0), Tones.Maroon, WOOD)
	local face = body * at3(0, 0, -8.3)
	for _, side in { -1, 1 } do
		Build.part(model, v3(16, tall, 8), body * at3(side * 9, tall / 2, 0) * A(0, side * -QUARTER, 0), Tones.Maroon, {
			Material = M.WoodPlanks,
			Shape = Enum.PartType.Wedge,
			CastShadow = true,
		})
		Village.strut(model, face, side * 13.4, 0, side * 5, tall, 1.8)
	end
	Village.strut(model, face, -12.6, 2, 12.6, 2, 1.8)
	Build.part(model, v3(14, 3, 19), body * at3(0, tall + 1, 0), Tones.Timber, WOOD)
	Build.part(model, v3(4, 4, 4), body * at3(0, tall + 4, 0) * A(0, QUARTER / 2, 0), GILT, BRASS)
	-- La escala
	Build.part(model, v3(5, tall - 9, 0.4), face * at3(0, tall / 2 + 1.6, 0), Tones.Ink, TRIM)
	for index = 0, 5 do
		local mark = face * at3(0, 8 + index * 6.4, -0.2)
		Build.part(model, v3(if index % 2 == 0 then 3.6 else 2, 0.7, 0.4), mark, Tones.Cream, SMOOTH)
	end
	-- El péndulo, con su pesa y un farol en la punta
	local arm = body * at3(0, 3, -11) * A(0, 0, 0.44)
	Build.part(model, v3(4, 4, 6), body * at3(0, 3, -9.6) * A(0, 0, QUARTER / 2), Tones.Iron, IRON)
	Build.post(model, 2, 56, arm, Tones.Pale, WOOD)
	Build.part(model, v3(9, 8, 3.6), arm * at3(0, 35, 0), GILT, BRASS)
	Build.part(model, v3(10, 1.6, 4.2), arm * at3(0, 38.6, 0), Tones.Iron, IRON)
	Village.lantern(model, at3((arm * at3(0, 55, 0)).Position), 3)
	Village.plaque(model, base * at3(0, 3.2, -13.4), 25, 3.8, "TICK. (TOCK IS BROKEN.)", Tones.Teal)
end

-- Quiosco de la música, con lo único que no se llevaron: el triángulo (unas 30 piezas). Se entra por -Z.
local function bandstand(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Quiosco")
	Build.column(model, 12, 5, base * at3(0, -4, 0), Tones.Stone, { Material = M.Slate })
	Build.column(model, 11.2, 0.4, base * at3(0, 1, 0), Tones.Wood, { Material = M.WoodPlanks })
	local posts: { Vector3 } = {}
	for index = 0, 5 do
		local corner = base * A(0, (index + 0.5) / 6 * TAU, 0) * at3(0, 1.4, -10)
		Build.post(model, 1.2, 13, corner, Tones.Timber, TIMBER)
		table.insert(posts, corner.Position)
	end
	for index, from in posts do
		local to = posts[index % 6 + 1]
		Build.beam(model, from + v3(0, 12.4, 0), to + v3(0, 12.4, 0), 1, 1.4, Tones.Timber, TRIM)
		if index < 6 then
			Build.beam(model, from + v3(0, 3, 0), to + v3(0, 3, 0), 0.5, 0.5, Tones.Rope, SMOOTH)
		end
	end
	Village.spire(model, base * at3(0, 14.4, 0), 13, 8, 6)
	Build.ball(model, 2.2, (base * at3(0, 22.8, 0)).Position, GILT, IRON)
	local function point(x: number, y: number): Vector3
		return (base * at3(x, y, 0)).Position
	end
	Build.beam(model, point(0, 11.4), point(0, 17), 0.3, 0.3, Tones.Rope, SMOOTH)
	for _, bar in { { 0, 11.4, -3.8, 5 }, { -3.8, 5, 2.6, 5 }, { 3.8, 5, 0, 11.4 } } do
		Build.beam(model, point(bar[1], bar[2]), point(bar[3], bar[4]), 0.8, 0.8, Tones.Iron, IRON)
	end
	Village.plaque(model, base * at3(0, 12.4, -9.6), 15, 3.6, "4-HOUR TRIANGLE SOLO. NO BREAK.", Tones.Navy)
end

-- Gaviota que toca por la voluntad, con la funda abierta y sus monedas (unas 25 piezas). Mira a -Z.
local function busker(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Funda")
	Village.crate(model, base * at3(0, 0, 4.4), 3.6)
	Kit.gull(model, base * at3(0, 3.6, 4.4), 1.4)
	Build.part(model, v3(9.6, 1.2, 4.4), base * at3(0, 0.6, 0), Tones.Timber, WOOD)
	Build.part(model, v3(8.8, 0.3, 3.6), base * at3(0, 1.2, 0), Tones.Maroon, SMOOTH)
	local lid = base * at3(0, 2.9, 2.6) * A(0.3, 0, 0)
	Build.part(model, v3(9.6, 4.2, 0.8), lid, Tones.Timber, WOOD)
	Village.plaque(model, lid * at3(0, 0.1, -0.5), 7.6, 2.2, "WILL PLAY FOR FISH", Tones.Navy)
	for index, spot in { { -2.6, 0.4 }, { -0.8, -0.7 }, { 0.6, 0.5 }, { 2.7, -0.3 } } do
		Build.column(model, 0.6, 0.24, base * at3(spot[1], 1.3, spot[2]) * A(0, index, 0.14), Tones.Gold, IRON)
	end
end

-- Sitio del jefe --------------------------------------------------------------------------------------------

local function theater(stop: Stop, folder: Instance, place: Layout.Layout)
	local home = stop.Center + v3(LAIR.At.X, LAIR.Floor, LAIR.At.Y)
	local stage = Build.model(folder, "Tablado")
	local size = TILES.Size
	local half = (TILES.Count - 1) / 2
	for row = 0, TILES.Count - 1 do
		for column = 0, TILES.Count - 1 do
			Build.part(
				stage,
				v3(size - 0.4, 3, size - 0.4),
				at3(home + v3((column - half) * size, -0.3, (row - half) * size)),
				if (row + column) % 2 == 0 then EBONY else IVORY,
				{ Material = M.WoodPlanks }
			)
		end
	end
	local side = size * TILES.Count
	Build.part(stage, v3(side + 5, 2.6, side + 5), at3(home - v3(0, 0.6, 0)), Tones.Timber, TIMBER)
	Build.solidGround(stage)

	-- La concha: cinco paneles detrás, con sus varas
	for index = -2, 2 do
		local angle = -QUARTER + index * 0.34
		local foot = home + v3(math.cos(angle) * 82, 8, math.sin(angle) * 82)
		local frame = Common.facing(foot, home) * at3(0, 12, 0) * A(-0.2, 0, 0)
		local tall = 46 - math.abs(index) * 7
		Build.part(folder, v3(29, tall, 4), frame, if index % 2 == 0 then Tones.Maroon else IVORY, WOOD)
		Build.part(folder, v3(30, 2.4, 5.4), frame * at3(0, tall / 2, 0), GILT, IRON)
		for _, edge in { -1, 1 } do
			Build.part(folder, v3(1.6, tall, 5), frame * at3(edge * 14.4, 0, 0), Tones.Timber, TRIM)
		end
	end
	-- El público: gaviotas en sus bancos
	for index = 0, 6 do
		local seat = Common.ring(LAIR, 0.55 + index * 0.34, 86)
		local frame = Common.facing(place:spot(seat.X, seat.Y), home)
		Build.part(folder, v3(20, 2, 5), frame * at3(0, 0.6, 0), Tones.Wood, TIMBER)
		if index % 2 == 0 then
			Kit.gull(folder, frame * at3(-5, 1.6, 0), 1.5)
			Kit.gull(folder, frame * at3(4, 1.6, 0) * A(0, 0.4, 0), 1.2)
		end
	end
end

-- El órgano de vapor: detrás del teclado, la caja y sus tubos, cada uno más alto que el anterior.
local function organ(folder: Instance, place: Layout.Layout)
	local model = Build.model(folder, "Organo")
	local function outward(angle: number, distance: number): CFrame
		local spot = Common.ring(LAIR, angle, distance)
		return at3(place:at(spot.X, 0, spot.Y)) * A(0, -angle - QUARTER, 0)
	end
	for index = 0, 3 do
		local top = 50 + index * 4
		local frame = outward(2.3 + index * 0.16, 105)
		Build.part(model, v3(17.6, top - 14, 7), frame * at3(0, (top + 14) / 2, 0), Tones.Maroon, WOOD)
		Build.part(model, v3(19, 2, 8.6), frame * at3(0, top, 0), GILT, BRASS)
		Build.part(model, v3(1.8, top - 14, 8), frame * at3(-9, (top + 14) / 2, 0), Tones.Timber, TRIM)
	end
	for index = 0, 8 do
		local top = 66 + index * 3.6 + index % 2 * 5
		local radius = 2.5 + index * 0.16
		local frame = outward(2.25 + index * 0.075, 101)
		Build.column(model, radius, top - 40, frame * at3(0, 40, 0), GILT, BRASS)
		Build.column(model, radius + 0.5, 1.8, frame * at3(0, top - 1.8, 0), Tones.Iron, IRON)
		local mouth = frame * at3(0, 58 + index * 1.4, -radius)
		Build.part(model, v3(radius * 1.3, 3.4, 0.8), mouth, Tones.Ink, IRON)
		local lip = Build.part(model, v3(radius * 1.5, 0.8, 1.4), mouth * at3(0, -2, 0), Tones.Cream, IRON)
		if index % 4 == 2 then
			Kit.smoke(lip, 2.6, Tones.Cream:Lerp(Tones.Stone, 0.4))
		end
	end
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 83)
	for _, spot in
		{
			{ -142, -36, 26 },
			{ -184, -28, 22 },
			{ -164, 4, 10 },
			{ -170, 68, 22 },
			{ -116, -166, 14 },
			{ 44, -222, 16 },
		}
	do
		place:keep(spot[1], spot[2], spot[3])
	end
	-- Que nada tape el teclado, el metrónomo ni las puertas que dan al campo
	place:clear(place:at(-150, 0, 30), place:at(-96, 0, 10), 16)
	place:clear(place:at(-212, 0, 14), place:at(-150, 0, -26), 20)
	place:clear(place:at(196, 0, 10), place:at(192, 0, 52), 16)
	place:clear(place:at(-176, 0, 141), place:at(-208, 0, 141), 14)
	-- Cada casa, con su instrumento
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
		if house.Floors > 1 then
			horn(parent, roof * at3(0, 15.6, -6) * A(0, if house.Mirror then -0.4 else 0.4, 0), 6)
			return
		end
		local spot = roof * at3(if house.Mirror then 9.4 else -9.4, 0, 4)
		if index == 1 or index == 6 then
			drum(parent, spot, house.Paint)
		else
			fiddle(parent, spot * A(0, if house.Mirror then 0.3 else -0.3, 0), Layout.paint(index))
		end
	end
	place:build(PLAN)

	theater(stop, folder, place)
	organ(folder, place)
	Common.climb(stop, folder, LAIR, CLIMB, place.Avoid, function(frame, drop, index)
		local black = index % 2 == 0
		local width = if black then 11 else 15
		Build.part(folder, v3(24, 2.4, width), frame * at3(0, -1.2, 0), if black then Tones.Ink else IVORY, {
			Material = M.SmoothPlastic,
			CastShadow = true,
		})
		Build.post(folder, 3, drop, frame * at3(0, -drop - 2.4, 0), Tones.Timber, TIMBER)
	end)
	local gate = Common.ring(LAIR, 3.32, 86)
	local inward = Common.facing(place:spot(gate.X, gate.Y), place:spot(LAIR.At.X, LAIR.At.Y))
	Village.arch(folder, inward * A(0, math.pi, 0), 26, "NO COUGHING", "EXIT. CLAP FIRST.")

	metronome(folder, place:frame(-142, -36, 2.12))
	-- El foso de la orquesta: atriles, toneles por banqueta y una suplente
	local pit = place:frame(-184, -28, 2.5)
	Village.crate(folder, pit * at3(0, 0, -9), 4)
	Kit.gull(folder, pit * at3(0, 4, -9) * A(0, math.pi, 0), 1.4)
	stand(folder, pit * at3(0, 0, -5) * A(0, math.pi, 0))
	for index = -2, 2 do
		local seat = pit * A(0, index * 0.62, 0) * at3(0, 0, 9)
		stand(folder, seat)
		Village.barrel(folder, seat * at3(0.6, 0, 4.4), 0.8)
	end
	Village.stall(
		folder,
		CFrame.lookAlong(place:spot(-170, 68), v3(-0.3, 0, -1).Unit),
		"FLOWERS. NO TOMATOES.",
		Tones.Mustard,
		"Flowers"
	)
	harp(folder, place:frame(-116, -166, 2.5))
	bandstand(folder, place:frame(44, -222, 1.9))
	busker(folder, place:frame(-164, 4, 2.1))

	place:plant(83, 40, 27, { Palm = 0.42, Tree = 0, Bush = 0.44, Rock = Tones.Stone })
end

return Island
