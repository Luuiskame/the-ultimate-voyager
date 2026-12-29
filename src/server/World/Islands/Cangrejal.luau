--!strict
-- Cangrejal: un pueblo que vivía de pescar cangrejos, hasta que las nasas se levantaron y se pusieron a pescar ellas. Los
-- vecinos se fueron con lo puesto: las luces siguen encendidas y las casas, abiertas. Se entra a buscar botín.
--
-- Una base amplia y llana, y todo lo que sube lo hace en bloques (docs/GDD.md, R39 a R41), con cimas a 21, 35 y 49. La terraza
-- del oeste es el pesquero de Cap'n Crabtree (R110), que pesca personas. Detrás de él, en lo más alto, el cofre hace de cebo
-- dentro de la nasa más grande de todas.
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
local EAST, WEST, SOUTH, NORTH = Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND = 7
local HALF = GROUND + Kit.STOREY / 2
local ONE, TWO, THREE = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2, GROUND + Kit.STOREY * 3

-- Donde se esconde Cap'n Crabtree (RouteConfig)
local HOME = Vector2.new(-102, -88)

local PLAN: Layout.Plan = {
	Blocks = {
		-- Macizo del oeste, en tres escalones: el de en medio es la arena
		{ -100, -64, 188, 156, ONE },
		{ -124, -88, 140, 96, TWO },
		{ -173, -88, 42, 56, THREE },
		-- Torre del norte
		{ 60, -90, 72, 64, ONE },
		{ 54, -98, 40, 40, TWO },
		{ 85, -108, 22, 16, TWO },
		-- Junto al muelle
		{ 150, -60, 48, 48, ONE },
		-- Sur y suroeste
		{ -70, 128, 60, 48, ONE },
		{ -84, 134, 32, 32, TWO },
		{ 120, 168, 44, 40, ONE },
		{ -186, 118, 40, 36, ONE },
		-- Medios escalones
		{ -206, -20, 26, 30, HALF, GROUND },
		{ -166, -126, 22, 20, TWO + 7, TWO },
		{ -132, -152, 32, 26, HALF, GROUND },
		{ -114, 142, 28, 22, HALF, GROUND },
		{ 184, -72, 24, 26, HALF, GROUND },
		{ 150, 162, 20, 26, HALF, GROUND },
		{ 108, -114, 26, 22, HALF, GROUND },
	},
	Crags = {
		{ 4, 24, 26, 22, 7, 0.24 },
		{ 206, 92, 26, 22, 9, -0.32 },
		{ 24, 224, 34, 24, 10, 0.2 },
		{ -226, -76, 22, 34, 12, 0.16 },
		{ 176, -146, 30, 24, 11, -0.24 },
		{ 14, -226, 28, 22, 8, 0.4 },
	},
	Ramps = {
		{ 26, -30, -6, -30, 20 },
		{ -24, -62, -54, -62, 16 },
		{ 50, -28, 50, -58, 18 },
		{ 85, -70, 85, -100, 14 },
		{ -52, 74, -52, 104, 16 },
	},
	Bridges = {
		{ -54, -92, 34, -92 }, -- del macizo a la torre
		{ 126, -66, 96, -66 }, -- de la torre al bloque del muelle
		{ -72, 104, -72, 14 }, -- del macizo al sur
	},
	Lodges = {
		{
			X = 150,
			Z = -18.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Teal,
			Note = "BACK SOON. PROBABLY.",
		},
		{
			X = -140,
			Z = -22.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Maroon,
			Note = "THE POTS STARTED IT",
		},
		{
			X = -22.5,
			Z = 126,
			Door = EAST,
			Floors = 1,
			Wall = 3,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "WE MOVED. SO DID THE TRAPS.",
		},
		{
			X = -148.5,
			Z = 118,
			Door = EAST,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Navy,
			Note = "SPARE KEY: UNDER THE CRAB",
		},
		{
			X = -60,
			Z = -169,
			Door = NORTH,
			Floors = 2,
			Wall = 5,
			Paint = Tones.Teal,
			Bridge = { -52, -142 },
			Note = "DO NOT FEED THE FURNITURE",
		},
		{
			X = 58,
			Z = 168,
			Door = WEST,
			Floors = 2,
			Wall = 4,
			Paint = Tones.Maroon,
			Mirror = true,
			Bridge = { 98, 160 },
			Note = "LAST ONE OUT: RUN",
		},
	},
	-- Premio por subir: algo en las dos cimas que no tienen casa
	Loot = { { 48, -106 }, { -86, 138 } },
	Paths = {
		{ 208, 30, 112, 22, 10 },
		{ 104, 18, 44, -20, 10 },
		-- Por las terrazas, de una rampa a la siguiente y hasta las puertas
		{ -14, -34, -26, -56, 8.4 },
		{ -30, -30, -128, 4, 8.4 },
		{ -72, 6, -74, -22, 8.4 },
		{ -62, -66, -64, -98, 8.4 },
		{ 52, -64, 78, -68, 8.4 },
		{ 134, -66, 150, -56, 8.4 },
		{ -70, 110, -56, 112, 8.4 },
	},
	Fences = {
		{ { -8, -44 }, { -8, -56 }, { -8, -68 }, { -8, -80 } },
		{ { -84, 12 }, { -96, 12 }, { -108, 12 } },
		{ { 36, -80 }, { 48, -80 }, { 60, -80 }, { 72, -80 } },
		{ { 172, -40 }, { 172, -52 }, { 172, -64 }, { 172, -76 } },
	},
	Beds = {
		{ -16, -52 },
		{ -46, 6 },
		{ -60, -50 },
		{ 64, -110 },
		{ 132, -78 },
		{ -54, 146 },
		{ 132, 154 },
		{ 172, 12 },
		{ 126, 2 },
		{ -6, 142 },
		{ -78, -196 },
	},
	Pots = {
		{ 200, -12, 5 },
		{ 128, 48, 6 },
		{ 66, 26, 4 },
		{ 34, 66, 5 },
		{ -60, 40, 6 },
		{ -140, 60, 5 },
		{ 118, -146, 5 },
		{ 24, 118, 4 },
		{ 30, -112, 3 },
		{ -152, -46, 4 },
	},
	Nets = { { 96, 62, 22, 0.3 }, { -20, 52, 20, -0.5 }, { -200, 88, 18, 1.2 } },
	Boats = {
		{ 236, -22, -1.19, Tones.Teal, false },
		{ 226, -44, -2.68, Tones.Maroon, true },
		{ -20, 246, -2.85, Tones.Mustard, false },
		{ -246, 30, 1.86, Tones.Teal, true },
	},
	Lamps = { { 186, 44, -0.4 }, { 134, 10, 2.8 }, { 74, 22, -0.6 }, { 6, 60, 0.5 }, { -170, 78, -1.4 } },
	Barrels = { { -14, 4, 1.1 }, { 140, -78, 1.2 } },
	Crates = { { -20, 2, 4.4, 0.4 }, { 146, -77, 3.8, -0.3 } },
	Clay = { { -54, 124, 1.1 } },
	Trees = { { 66, -86, 1.2 }, { -92, 126, 1 }, { 130, 178, 1.3 }, { -196, 124, 1.1 }, { -187, -129, 1.4 } }, -- arriba: hacen silueta
	Laundry = { { -96, 4, -122, 2 } }, -- se dejaron hasta la ropa tendida
	Signs = { { 182, 6, -2.13, "DAYS WITHOUT A PINCH: 0" }, { -30, -46, -1.5, "CATCH OF THE DAY: YOU" } },
}

local Island: Common.Island = {} :: any

Island.Top = 12

function Island.height(stop: Stop): T.HeightFn
	return Layout.ground(stop, { Level = GROUND, Wobble = 34, Seed = 5.1, Beach = 58, Land = M.Grass })
end

-- La nasa más grande de todas, con el cofre de cebo (unas 40 piezas). `base` = su centro; la boca mira a -Z.
local function bait(parent: Instance, base: CFrame)
	local model = Build.model(parent, "NasaGigante")
	local w, d, tall = 27, 25, 15
	local plank = { Material = M.WoodPlanks } :: Build.Options
	local loose = { Material = M.WoodPlanks, CanCollide = false } :: Build.Options
	local timber = { Material = M.Wood } :: Build.Options
	local cord = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
	local wood = Color3.fromRGB(142, 110, 78)
	Build.part(model, Vector3.new(w, 1.4, d), base * at3(0, 0, 0), wood:Lerp(Tones.Ink, 0.3), plank)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Build.post(model, 1.9, tall, base * at3(x * (w / 2 - 1), 0, z * (d / 2 - 1)), Tones.Timber, timber)
		end
		-- Listones de los costados, con sus huecos
		for row = 0, 2 do
			local tone = if row % 2 == 0 then wood else wood:Lerp(Tones.Ink, 0.12)
			local slat = base * at3(x * (w / 2 - 0.6), 3.4 + row * 4.4, 0) * A(0, 0, x * 0.03)
			Build.part(model, Vector3.new(0.9, 2.4, d + 0.8), slat * A(row * 0.01 - 0.01, 0, 0), tone, plank)
		end
	end
	for row = 0, 2 do
		local tone = if row % 2 == 0 then wood else wood:Lerp(Tones.Ink, 0.12)
		Build.part(model, Vector3.new(w + 0.8, 2.4, 0.9), base * at3(0, 3.4 + row * 4.4, d / 2 - 0.6), tone, plank)
	end
	Build.part(model, Vector3.new(w + 1.4, 1.5, 1.5), base * at3(0, tall - 0.4, -d / 2 + 1), Tones.Timber, loose)
	-- La tapa, abierta y sujeta con un palo
	local lid = base * at3(0, tall + 0.4, d / 2 - 0.6) * A(0.62, 0, 0)
	for index = 0, 3 do
		local tone = if index % 2 == 0 then wood else wood:Lerp(Tones.Ink, 0.12)
		Build.part(model, Vector3.new(w + 2, 1, 5.8), lid * at3(0, 0.4, -3.2 - index * 6.5), tone, loose)
	end
	for _, side in { -1, 1 } do
		Build.part(model, Vector3.new(1.8, 1, d + 1), lid * at3(side * 8, 1.3, -d / 2), Tones.Timber, loose)
	end
	local prop = lid * at3(w / 2 - 3, 0, -d + 1.6)
	local foot = base * at3(w / 2 - 1, tall - 0.4, -d / 2 + 1)
	Build.beam(model, foot.Position, prop.Position, 0.9, 0.9, Tones.Pale, loose)
	-- De la tapa sale una cuerda muy sospechosa
	local stake = base * at3(-w / 2 - 7, 0, -d / 2 - 4)
	Build.post(model, 1.2, 5, stake * at3(0, -1, 0), Tones.Timber, timber)
	local knot = (lid * at3(-w / 2 + 2, 0.4, -d + 1.6)).Position
	Build.beam(model, knot, (stake * at3(0, 3.4, 0)).Position, 0.35, 0.35, Tones.Rope, cord)
	-- Boya, faroles y el letrero
	Village.buoy(model, base * at3(w / 2 + 1.2, 8, -d / 2 + 1) * A(0, 0, 0.2), Tones.Maroon)
	for _, side in { -1, 1 } do
		Village.lantern(model, base * at3(side * (w / 2 - 3.4), tall - 1, -d / 2 + 1), 1.4)
	end
	Village.plaque(model, base * at3(0, tall - 3.6, -d / 2 - 0.2) * A(0, 0, -0.05), 13, 3.6, "NOT A TRAP", Tones.Maroon)
end

-- El pesquero: el hoyo desde donde pesca, su silla con sombrilla, la cuerda con las botas que lleva pescadas y la tabla de
-- medir (unas 45 piezas). Todo, por fuera del corro.
local function camp(place: Layout.Layout, folder: Folder, home: Vector2)
	local model = Build.model(folder, "Pesquero")
	local flat = { CanCollide = false, Material = M.Sand } :: Build.Options
	local wood = { Material = M.Wood } :: Build.Options
	local cloth = { CanCollide = false, Material = M.Fabric } :: Build.Options
	local hole = place:frame(home.X, home.Y)
	for index = 0, 2 do
		local size = 15 - index * 3.4
		local tone = Color3.fromRGB(172, 152, 116):Lerp(Tones.Ink, index * 0.16)
		Build.part(
			model,
			Vector3.new(size, 0.2, size),
			hole * at3(0, 0.06 + index * 0.05, 0) * A(0, index * 0.5, 0),
			tone,
			flat
		)
	end

	-- La silla, de cara a la arena, con su nevera
	local seat = CFrame.lookAt(place:spot(home.X - 22, home.Y - 52), place:spot(home.X, home.Y))
	local chair = CFrame.new(seat.Position) * A(0, 2.72, 0)
	for _, side in { -1, 1 } do
		Build.part(model, Vector3.new(0.5, 5, 0.5), chair * at3(side * 2, 2, 0) * A(0.5, 0, 0), Tones.Timber, wood)
		Build.part(model, Vector3.new(0.5, 5, 0.5), chair * at3(side * 2, 2, 0) * A(-0.5, 0, 0), Tones.Timber, wood)
	end
	Build.part(model, Vector3.new(4.4, 0.4, 3), chair * at3(0, 2.6, -0.4), Tones.Teal, cloth)
	Build.part(model, Vector3.new(4.4, 4, 0.4), chair * at3(0, 4.8, 1.6) * A(0.3, 0, 0), Tones.Teal, cloth)
	Village.crate(model, chair * at3(5, 0, 0), 3)
	Village.barrel(model, chair * at3(-5.4, 0, 1), 1.1)
	Village.pots(model, chair * at3(-11, 0, 2), 3, Random.new(4))
	place:keep(home.X - 22, home.Y - 52, 12)

	-- Las botas que lleva pescadas, a secar
	local tips = { place:spot(home.X - 6, home.Y + 45, 9), place:spot(home.X + 26, home.Y + 43, 9) }
	for _, tip in tips do
		Build.post(model, 1, 10.4, at3(tip - Vector3.yAxis * 10), Tones.Timber, wood)
	end
	Build.beam(model, tips[1], tips[2], 0.24, 0.24, Tones.Rope, { CanCollide = false })
	for index = 1, 6 do
		local tone = if index % 3 == 0 then Tones.Maroon elseif index % 2 == 0 then Tones.Teal else Tones.Iron
		local hang = at3(tips[1]:Lerp(tips[2], index / 7)) * A(0, 1.5 + index * 0.3, 0)
		Build.part(model, Vector3.new(1.4, 2.4, 1.4), hang * at3(0, -1.3, 0), tone, cloth)
		Build.part(model, Vector3.new(1.5, 0.9, 2.4), hang * at3(0, -2.7, -0.5), tone:Lerp(Tones.Ink, 0.25), cloth)
	end
	place:clear(tips[1], tips[2], 9)

	-- La tabla de medir: nadie da la talla
	local board = place:frame(home.X + 38, home.Y + 38, -0.93)
	Build.post(model, 1.4, 13, board * at3(0, -1, 0), Tones.Timber, wood)
	for index = 0, 5 do
		local tone = if index % 2 == 0 then Tones.Cream else Tones.Maroon
		Build.part(
			model,
			Vector3.new(2.2, 1.7, 0.5),
			board * at3(0, 1.6 + index * 1.7, -0.8),
			tone,
			{ Material = M.WoodPlanks, CanCollide = false }
		)
	end
	Village.plaque(model, board * at3(0, 12.6, -0.9), 9, 2.8, "KEEPERS START HERE", Tones.Maroon)
	place:keep(home.X + 38, home.Y + 38, 6)
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 12)
	place:keep(HOME.X, HOME.Y, 50)
	place:keep(-175, -88, 20)
	place:keep(214, 74, 16)
	place:build(PLAN)
	camp(place, folder, HOME)
	bait(folder, CFrame.lookAlong(place:at(-176, THREE, -88), EAST))
	Village.derrick(folder, CFrame.lookAlong(place:spot(214, 74), Vector3.new(1, 0, 0.2)))
	place:plant(32, 44, 26, { Palm = 0.42, Tree = 0, Bush = 0.32, Dead = 0.08, Rock = Tones.Stone })
end

return Island
