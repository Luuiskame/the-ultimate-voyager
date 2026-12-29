--!strict
-- Isla 7, Scrap Bay: donde acaban los barcos y empieza el negocio inmobiliario. Aquí se alquila todo lo que tenga techo, y
-- sobre cada casa han subarrendado otra. A la cala se sube por las viviendas que El Inquilino visitó antes de quedarse con
-- las de abajo: cada una lleva puesta su queja.
--
-- La guarida es la Cala de los Restos, una hondonada entre rocas. Sus tres casas las dibuja él mismo
-- (client/View/Bosses/Inquilino).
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
local QUARTER = math.pi / 2
local EAST, WEST, SOUTH, NORTH = Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND = 7
local ONE, TWO = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2
local LAIR: Common.Lair = {
	At = Vector2.new(-46, -30),
	Floor = 10,
	Rim = 36,
	Bowl = 66,
	In = 76,
	Out = 88,
	Cone = 100,
}
-- Las viviendas descartadas, hasta el borde: ángulo desde el centro de la cala, distancia y altura.
local CLIMB = { { 0.62, 128, 16 }, { 0.42, 120, 25 }, { 0.2, 112, 34 }, { -0.02, 100, 42 } }
local COMPLAINTS = { "TOO SMALL", "TOO SQUARE", "TOO LOUD", "TOO WINDY" }

local PLAN: Layout.Plan = {
	Slope = { Lair = LAIR, Tiers = { { 114, TWO }, { 144, ONE } }, Open = { { 0.32, 0.52 } } },
	Blocks = {
		{ 118, -126, 100, 84, ONE },
		{ 122, -132, 68, 60, TWO },
		{ 86, 158, 88, 64, ONE },
		{ 78, 164, 60, 46, TWO },
		{ -210, -40, 56, 60, ONE },
		{ -112, 168, 60, 48, ONE },
		-- Medios escalones
		{ 78, -112, 18, 20, 28, ONE },
		{ 118, 150, 20, 22, 28, ONE },
		{ -210, -82, 24, 24, 14, GROUND },
		{ -112, 204, 26, 22, 14, GROUND },
	},
	Crags = {
		{ 218, 142, 28, 22, 8, 0.3 },
		{ 196, -190, 30, 24, 11, -0.24 },
		{ -76, -236, 26, 22, 8, 0.4 },
		{ -236, 110, 26, 22, 9, 0.2 },
	},
	Ramps = {
		{ 150, -38, 150, -84, 16 },
		{ 120, 84, 120, 126, 14 },
	},
	Lodges = {
		{
			X = 100,
			Z = -66.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Maroon,
			Note = "HE LEFT WITH THE HOUSE ON.",
		},
		{
			X = 88,
			Z = 108.5,
			Door = NORTH,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Teal,
			Mirror = true,
			Note = "RENT DUE: EVERY TIDE",
		},
		{
			X = 15,
			Z = 156,
			Door = WEST,
			Floors = 2,
			Wall = 1,
			Paint = Tones.Navy,
			Note = "NO CLAWS ON THE WALLS",
			Bridge = { 42, 148 },
		},
		{
			X = 195,
			Z = -130,
			Door = EAST,
			Floors = 2,
			Wall = 3,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "WE MOVED OUT. IT MOVED IN.",
			Bridge = { 168, -122 },
		},
		{
			X = -206,
			Z = 7.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 5,
			Paint = Tones.Teal,
			Note = "DO NOT SELL HIM A FOURTH.",
		},
		{
			X = -55,
			Z = 164,
			Door = EAST,
			Floors = 2,
			Wall = 2,
			Paint = Tones.Navy,
			Note = "THE WALLS HAVE BARNACLES",
			Bridge = { -82, 172 },
		},
	},
	Loot = { { 140, -112 }, { -222, -56 }, { -126, 156 } },
	Paths = {
		{ 212, 30, 84, 38 },
		{ 146, 24, 150, -28 },
		{ 132, 40, 122, 76 },
		{ 60, 74, 36, 116 },
	},
	Fences = {
		{ { 92, -101 }, { 110, -101 }, { 128, -101 }, { 146, -101 } },
		{ { 131, 130 }, { 131, 144 }, { 131, 158 }, { 131, 172 } },
	},
	Beds = { { 176, 52 }, { 120, 12 }, { 176, -46 }, { 66, 92 }, { 44, 196 }, { -176, 14 }, { -24, 142 } },
	Pots = { { 188, 6, 4 }, { 172, 60, 3 }, { -172, 96, 3 } },
	Nets = { { 196, 62, 24, 1.2 } },
	Boats = { { 214, 74, 0.5, Tones.Maroon, true }, { 206, -28, -0.7, Tones.Teal } },
	Lamps = {
		{ 170, 46, 0 },
		{ 92, 58, 0.6 },
		{ 126, 6, 2.6 },
		{ -26, 122, 1.2 },
		{ -170, 30, 1.4 },
		{ 40, -170, -0.6 },
	},
	Barrels = { { 72, -96, 1.1 }, { 124, 170, 1.2 }, { 182, 14, 1.2 } },
	Crates = { { 162, -92, 4.2, 0.4 }, { 50, 132, 4.4, 0.2 }, { 186, 20, 3.8, -0.3 } },
	Clay = { { 126, -50, 1.1 }, { 114, 88, 1 } },
	Laundry = { { 52, 134, 92, 134 }, { -140, 150, -140, 186 } },
	Signs = {
		{ 176, 12, 1.9, "SCRAP BAY HOMES. EVERY LEAK A FEATURE." },
		{ 104, 62, 1.9, "HOUSE HUNTING? HE WAS TOO." },
	},
}
-- Lo que cuelga de cada casa
local OFFERS = {
	"FOR RENT. SLIGHTLY DAMP.",
	"ROOF RENTED SEPARATELY",
	"SEA VIEW (INSIDE)",
	"NO PETS. NO CRABS.",
	"RENTED. SEND HELP.",
	"HALF A HOUSE, HALF PRICE",
}

local Island: Common.Island = {} :: any

Island.Top = 48

function Island.height(stop: Stop): T.HeightFn
	return Layout.ground(stop, {
		Level = GROUND,
		Wobble = 28,
		Seed = 107.21,
		Beach = 54,
		Land = M.Grass,
		Lair = LAIR,
		Floor = M.Ground,
		Rim = M.Rock,
	})
end

local WOOD = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local BRASS = { Material = M.Metal, CastShadow = true } :: Build.Options

-- Vivienda en un tonel tumbado (14 piezas). La puerta mira a -Z.
local function barrelHome(parent: Instance, base: CFrame, radius: number, long: number, paint: Color3)
	local model = Build.model(parent, "Tonel")
	local axis = base * at3(0, radius + 0.4, long / 2) * A(-QUARTER, 0, 0)
	Build.column(model, radius, long, axis, Tones.Wood, WOOD)
	Build.column(model, radius - 0.8, 0.5, axis * at3(0, long - 0.2, 0), Tones.Crate, TRIM)
	for _, along in { 0.16, 0.84 } do
		Build.column(model, radius + 0.35, 1, axis * at3(0, long * along - 0.5, 0), Tones.Iron, IRON)
	end
	for _, side in { -1, 1 } do
		Build.part(model, v3(2, 2.6, long * 0.7), base * at3(side * radius * 0.72, 0.8, 0), Tones.Timber, TRIM)
	end
	local face = base * at3(0, 0, -long / 2 - 0.3)
	Village.door(model, face * at3(-radius * 0.3, 1, 0), 3.2, 5.6, paint, true)
	Village.window(model, face * at3(radius * 0.42, radius + 1, -0.1), 2.4, 2.4, true)
	Build.post(model, 1.1, 6, base * at3(radius * 0.3, radius * 2 - 0.4, long * 0.2) * A(0, 0, 0.08), Tones.Iron, IRON)
end

-- Vivienda bajo un casco del revés (13 piezas). La puerta mira a -Z.
local function hullHome(parent: Instance, base: CFrame, paint: Color3)
	local model = Build.model(parent, "Casco")
	local long, half, tall = 21, 6.4, 9.4
	local slope = math.atan2(tall, half)
	local plank = math.sqrt(tall * tall + half * half)
	for _, side in { -1, 1 } do
		local flank = base * at3(side * half / 2, tall / 2, 0) * A(0, 0, side * (QUARTER - slope))
		Build.part(model, v3(0.9, plank, long), flank, paint, WOOD)
		Build.part(model, v3(1.2, 1.6, long + 0.4), flank * at3(0, -plank * 0.3, 0), Tones.Cream, TRIM)
		Build.part(
			model,
			v3(0.8, tall - 0.6, half - 0.4),
			base
				* at3(side * half / 2, tall / 2 - 0.4, -long / 2 + 1.4)
				* A(0, if side > 0 then QUARTER else -QUARTER, 0)
				* A(0, math.pi, 0),
			Tones.Walls[2],
			{
				Material = M.WoodPlanks,
				Shape = Enum.PartType.Wedge,
			}
		)
	end
	Build.part(model, v3(1.5, 1.6, long + 3), base * at3(0, tall, 0), Tones.Timber, TRIM)
	Village.door(model, base * at3(0, 0, -long / 2 + 0.8), 3, 5, Tones.Maroon, true)
	Village.lantern(model, base * at3(0, tall, -long / 2 - 1), 0.6)
end

-- Lo que visitó y no quiso: cuatro escalones con puerta. `top` = centro de donde se pisa; el camino llega desde -Z.
local REJECTED: { (parent: Instance, top: CFrame, drop: number) -> () } = {
	-- Medio tonel
	function(parent, top, drop)
		local foot = top * at3(0, -drop - 2, 0)
		Build.column(parent, 8.6, drop + 2, foot, Tones.Wood, WOOD)
		Build.column(parent, 9, 1.1, top * at3(0, -2.4, 0), Tones.Iron, IRON)
		Build.column(parent, 9, 1.1, foot * at3(0, 3.4, 0), Tones.Iron, IRON)
		Village.door(parent, top * at3(0, -drop, -8.5), 3.4, 5, Tones.Teal, true)
	end,
	-- Una caja
	function(parent, top, drop)
		Build.part(parent, v3(16, drop + 2, 16), top * at3(0, -drop / 2 - 1, 0), Tones.Crate, WOOD)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				Build.post(parent, 1.6, drop + 1.6, top * at3(x * 7.6, -drop - 2, z * 7.6), Tones.Timber, TRIM)
			end
		end
		Village.door(parent, top * at3(-3, -drop, -8.1), 4, 7, Tones.Maroon, true)
		Village.window(parent, top * at3(3.6, -drop + 11, -8.1), 4, 4)
	end,
	-- Una campana
	function(parent, top, drop)
		local bronze = Tones.Gold:Lerp(Tones.Timber, 0.45)
		Build.column(parent, 8.2, drop * 0.72, top * at3(0, -drop * 0.72, 0), bronze, BRASS)
		Build.column(parent, 9.6, drop * 0.3, top * at3(0, -drop * 0.78, 0), bronze:Lerp(Tones.Ink, 0.1), BRASS)
		Build.column(parent, 11, drop * 0.22 + 2, top * at3(0, -drop - 2, 0), bronze, BRASS)
		Build.column(parent, 8.6, 1, top * at3(0, -2.6, 0), Tones.Gold, IRON)
		Village.door(parent, top * at3(0, -drop, -10.9), 4, 6.4, Tones.Navy, true)
		Village.porthole(parent, top * at3(0, -drop * 0.36, -8.3), 2)
	end,
	-- Una cofa
	function(parent, top, drop)
		Build.post(parent, 4.4, drop + 1, top * at3(0, -drop - 2, 0), Tones.Wood, WOOD)
		Build.column(parent, 8.6, 1.6, top * at3(0, -1.6, 0), Tones.Pale, WOOD)
		Build.column(parent, 9, 0.8, top * at3(0, -1.3, 0), Tones.Iron, IRON)
		for index = 0, 3 do
			local brace = top * A(0, index * QUARTER, 0)
			Build.beam(
				parent,
				(brace * at3(0, -9, 0)).Position,
				(brace * at3(0, -1.6, -7)).Position,
				1,
				1,
				Tones.Timber,
				TRIM
			)
		end
		for rung = 1, math.floor(drop / 4) do
			Build.part(parent, v3(5, 0.5, 0.8), top * at3(0, -rung * 4, -2.4), Tones.Pale, TRIM)
		end
	end,
}

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 71, Village.Skins.Dune)
	-- Encima de cada casa, otra
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
		local tall = house.Floors > 1
		local spot = if tall then roof * at3(0, 15.4, 1) else roof * at3(if house.Mirror then 9 else -9, 0, 3)
		if index % 2 == 0 then
			hullHome(parent, spot, Layout.paint(index))
		else
			barrelHome(parent, spot, 5.6, 17, Layout.paint(index))
		end
		local board = roof * at3(0, if tall then -Kit.STOREY - 0.6 else -0.6, -17.4) * A(0, 0, 0.02)
		Village.plaque(parent, board, 17, 2.8, OFFERS[index], Tones.Maroon)
	end
	-- Que nada tape la hilera de viviendas al llegar por el camino
	place:clear(place:at(150, 0, 16), place:at(76, 0, 0), 18)
	place:build(PLAN)

	-- Subida a la cala
	Common.climb(stop, folder, LAIR, CLIMB, place.Avoid, function(frame, drop, index)
		local top = frame * A(0, -QUARTER, 0)
		REJECTED[index](Build.model(folder, "Descartada"), top, drop)
		for _, side in { -1, 1 } do
			Build.post(folder, 0.7, 5, top * at3(side * 4.4, 0, 6.6), Tones.Timber, TRIM)
		end
		Village.plaque(folder, top * at3(0, 5.4, 6.4) * A(0, 0, 0.03), 12, 3.2, COMPLAINTS[index], Tones.Teal)
	end)
	local home = place:spot(LAIR.At.X, LAIR.At.Y)
	local gate = Common.ring(LAIR, -0.2, 84)
	local crest = Common.facing(place:spot(gate.X, gate.Y), home) * A(0, math.pi, 0)
	for _, side in { -1, 1 } do
		Build.post(folder, 1.4, 17, crest * at3(side * 9, -4, 0), Tones.Timber, { Material = M.Wood })
	end
	Village.plaque(folder, crest * at3(0, 12, 0) * A(0, 0, -0.04), 22, 5.4, "OCCUPIED!", Tones.Maroon, "OCCUPIED!")

	-- Barcos: uno asomado a la cala, el ático de la isla, otro de bloque de pisos en la playa y otro medio hundido
	local rim = Common.ring(LAIR, 2.3, 90)
	local peek = Common.facing(place:spot(rim.X, rim.Y), home) * at3(0, 9, 2) * A(-0.28, 0.2, 0.14)
	Village.ship(folder, peek, { Paint = Tones.Maroon, Scale = 0.86, Mast = 30, Sail = Tones.Pale })
	local attic = at3(place:at(80, TWO + 12.4, 164)) * A(0, -QUARTER + 0.1, 0.03)
	Village.ship(folder, attic, { Paint = Tones.Teal, Scale = 0.86, Mast = 32, Name = "PENTHOUSE", Sail = Tones.Cream })
	for _, x in { -15, 15 } do
		for _, side in { -1, 1 } do
			local prop = attic * at3(side * 9, -8, x)
			Build.beam(
				folder,
				prop.Position,
				v3(prop.X, stop.Center.Y + TWO, prop.Z) + prop.RightVector * side * 4,
				1.4,
				1.4,
				Tones.Timber,
				TRIM
			)
		end
	end
	Village.plaque(folder, attic * at3(-11.6, -2.6, 2) * A(0, QUARTER, 0), 20, 3.4, "SEA VIEW. NO SEA.", Tones.Maroon)
	local wreck = at3(place:spot(-190, 146, 9.6)) * A(0.16, 0.7, 0.12)
	Village.ship(folder, wreck, { Paint = Tones.Navy, Scale = 0.94, Mast = 26, Name = "ROOMS" })
	place:keep(-190, 146, 40)
	local sunk = at3(place:at(150, 0, 268)) * A(0.24, 2.4, 0.4)
	Village.ship(folder, sunk, { Paint = Tones.Maroon, Scale = 0.9, Mast = 30, Sail = Tones.Pale })
	Kit.anchor(folder, place:frame(-226, -118, 0.8) * A(0.3, 0, 0.24), 0.8, Color3.fromRGB(122, 82, 68))
	place:keep(-226, -118, 20)
	for index = 0, 9 do
		local spot = Common.ring(LAIR, index * 0.63 + 0.3, 71)
		Kit.rock(folder, place:spot(spot.X, spot.Y), Random.new(index + 11), 8 + index % 3 * 3, place.Skin.Dark)
	end

	place:plant(71, 46, 27, { Palm = 0.34, Tree = 0, Bush = 0.3, Dead = 0.2, Rock = place.Skin.Stone })
end

return Island
