--!strict
-- Isla Brisa: la Fiesta del Faro, al atardecer. La plaza en el centro, con el palo mayor de un barco por mástil; al norte,
-- sobre su peñasco, el faro que se traga el jefe; y alrededor, un pueblo hecho con cal, madera y restos de barcos.
-- Todas sus luces viven de la del faro: llevan la etiqueta LuzDelPueblo y se apagan con él (client/View/Lanterns).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)
local Village = require(script.Parent.Parent.Village)

type Stop = RouteConfig.Stop

local Tones = Village.Tones
local rgb = Color3.fromRGB
local at = Vector2.new
local at3, A = CFrame.new, CFrame.Angles
local M = Enum.Material
local UP = Vector3.yAxis
local TAU = math.pi * 2
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local PLANK = { Material = M.WoodPlanks, CastShadow = false } :: Build.Options
local IRON = { Material = M.Metal } :: Build.Options
local CAL = { Material = M.Plaster, CastShadow = true } :: Build.Options
local STONE = { Material = M.Slate, CastShadow = true } :: Build.Options
local GOLD = { Material = M.Metal, Reflectance = 0.12, CanCollide = false } :: Build.Options

local FLOOR, HILL = 6.5, 19
local PLAZA, TOWER = at(14, 30), at(20, -130)

local Island: Common.Island = {} :: any

Island.Top = 26

type Home = { At: Vector2, Kind: string, Wall: Color3, Paint: Color3, Mirror: boolean? }
local HOUSES: { Home } = {
	{ At = at(-84, 4), Kind = "Alta", Wall = Tones.Walls[1], Paint = Tones.Teal },
	{ At = at(-78, 80), Kind = "Baja", Wall = Tones.Walls[2], Paint = Tones.Maroon },
	{ At = at(-14, 128), Kind = "Alta", Wall = Tones.Walls[3], Paint = Tones.Maroon, Mirror = true },
	{ At = at(78, 108), Kind = "Baja", Wall = Tones.Walls[4], Paint = Tones.Teal, Mirror = true },
	{ At = at(100, -58), Kind = "Barco", Wall = Tones.Walls[4], Paint = Tones.Teal },
	{ At = at(-74, -70), Kind = "Alta", Wall = Tones.Walls[5], Paint = Tones.Navy, Mirror = true },
}

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, FLOOR, 16, 1.7)
		h += Common.noise(x, z, 0.03, 2) * 1.6 * T.smooth(edge / 40)
		h += T.dome(x, z, -130, 34, 56) * 17
		h = T.mix(h, FLOOR, T.disc(x, z, PLAZA.X, PLAZA.Y, 66, 92))
		h = T.mix(h, HILL, T.disc(x, z, TOWER.X, TOWER.Y, 27, 72))
		for _, house in HOUSES do
			h = T.mix(h, FLOOR, T.disc(x, z, house.At.X, house.At.Y, 25, 38))
		end
		h = Common.pierGround(stop, x, z, h)
		return h, if edge < 28 then M.Sand else M.Grass
	end
end

-- La veleta: un patito, como el del barco (7 piezas).
local function duck(parent: Instance, base: CFrame)
	Build.column(parent, 0.35, 7, base, Tones.Iron, { Material = M.Metal, CanCollide = false })
	Build.ball(parent, 2, (base * at3(0, 1.6, 0)).Position, Tones.Gold, GOLD)
	local body = base * at3(0, 8, 0)
	Build.part(parent, Vector3.new(0.7, 1.9, 4.2), body, Tones.Gold, GOLD)
	local tail = table.clone(GOLD)
	tail.Shape = Enum.PartType.Wedge
	Build.part(parent, Vector3.new(0.7, 1.5, 1.8), body * at3(0, 1.1, 1.9) * A(0.3, 0, 0), Tones.Gold, tail)
	Build.part(parent, Vector3.new(0.7, 2, 1.2), body * at3(0, 1.5, -1.6), Tones.Gold, GOLD)
	Build.part(parent, Vector3.new(0.7, 1.4, 1.8), body * at3(0, 2.8, -1.8), Tones.Gold, GOLD)
	Build.part(parent, Vector3.new(0.6, 0.5, 1.3), body * at3(0, 2.6, -3.2), rgb(196, 106, 52), GOLD)
end

-- Faro de 15 personajes de alto. Al balcón se sube por la escalera de caracol o de un salto de trampolín.
local function lighthouse(parent: Instance, base: Vector3, jump: Vector3, refs: Common.Refs)
	local model = Build.model(parent, "Faro")
	local rng = Random.new(8)
	local tall, deck, rail = 62, 36, 15.4
	local arrive, landing = 2.06, 0.6 -- ángulos del balcón: donde llega la escalera y donde cae el salto
	local function around(angle: number, radius: number, y: number): Vector3
		return base + Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)
	end
	-- Punto de la pared, mirando hacia fuera
	local function wall(angle: number, radius: number, y: number): CFrame
		return CFrame.lookAlong(around(angle, radius, y), around(angle, 1, 0) - base)
	end

	-- La torre: tambores de cal cada vez más finos, con dos franjas color vino y anillos de pizarra
	local drums = {
		{ -3, 13, 11, 0 },
		{ 13, 18, 10.6, 1 },
		{ 18, 35, 10.2, 0 },
		{ 35, 49, 9.5, 0 },
		{ 49, 55, 9.1, 1 },
		{ 55, tall, 8.7, 0 },
	}
	for index, drum in drums do
		local low, high, radius = drum[1], drum[2], drum[3]
		local paint = if drum[4] == 1 then Tones.Maroon else Tones.Walls[4]
		Build.column(model, radius, high - low, at3(base + UP * low), paint, CAL)
		if index > 1 and low ~= 35 then
			Build.column(model, radius + 0.8, 1, at3(base + UP * (low - 0.5)), Tones.Sill, STONE)
		end
	end
	Build.column(model, 12.6, 5, at3(base - UP * 3.4), Tones.StoneDark, STONE)
	-- Sillares a la vista
	for _ = 1, 12 do
		local spot = wall(rng:NextNumber(0, TAU), 10.1, rng:NextNumber(3, 32))
		Build.part(
			model,
			Vector3.new(rng:NextNumber(2.2, 3.6), 1.3, 1.6),
			spot,
			Tones.Sill:Lerp(Tones.Walls[4], 0.35),
			STONE
		)
	end

	-- La puerta, con su porche, mirando a la plaza
	local porch = wall(math.pi / 2, 10.6, 0)
	Build.part(model, Vector3.new(11, 13, 4), porch * at3(0, 5.4, 0.2), Tones.Walls[4], CAL)
	for _, side in { -1, 1 } do
		Build.post(model, 1.3, 12.4, porch * at3(side * 5.2, 0, -1.8), Tones.Timber, TRIM)
	end
	Village.gable(model, porch * at3(0, 11.9, 0.6), 11, 5, 5, Tones.Walls[4], 1)
	Build.part(model, Vector3.new(7.4, 9.8, 0.9), porch * at3(0, 4.8, -2.1), Tones.Timber, TRIM)
	Build.part(
		model,
		Vector3.new(5.8, 9, 1.2),
		porch * at3(0, 4.4, -2.1),
		Tones.Teal,
		{ Material = M.WoodPlanks, CanCollide = false }
	)
	Village.porthole(model, porch * at3(0, 6.6, -2.6), 1.2)
	Build.part(model, Vector3.new(10, 1.6, 6), porch * at3(0, -0.5, -4.4), Tones.Slab, STONE)
	-- Ventanitas que siguen la escalera, y otras dos arriba
	for _, spot in { { 4, 10.9 }, { 11, 10.4 }, { 17, 10.4 } } do
		local step = spot[1]
		Village.window(model, wall(arrive - (23 - step) * 0.28, spot[2], step * 1.5 + 6.6), 2.6, 4, true)
	end
	Village.window(model, wall(-0.5, 9.7, 43), 3, 4.4, true)
	Village.window(model, wall(3.6, 9.7, 43), 3, 4.4, true)

	-- El balcón, sobre tornapuntas
	Build.column(
		model,
		16,
		1.4,
		at3(base + UP * (deck - 1.4)),
		Tones.Pale,
		{ Material = M.WoodPlanks, CastShadow = true }
	)
	Build.column(model, 16.3, 0.9, at3(base + UP * (deck - 1.9)), Tones.Timber, TRIM)
	for index = 0, 9 do
		local angle = (index + 0.5) / 10 * TAU
		Build.beam(model, around(angle, 9.6, deck - 9), around(angle, 14.8, deck - 2), 1, 1, Tones.Timber, TRIM)
	end
	local segments = 14
	for index = 0, segments - 1 do
		local from, to = index / segments * TAU, (index + 1) / segments * TAU
		local open = false
		for _, gap in { arrive, landing } do
			open = open or gap > from - 0.1 and gap < to + 0.1
		end
		Build.post(model, 0.6, 4.2, at3(around(from, rail, deck)), Tones.Iron, IRON)
		if not open then
			Build.beam(model, around(from, rail, deck + 0.9), around(to, rail, deck + 0.9), 0.5, 1.8, Tones.Timber, {
				Material = M.WoodPlanks,
			})
			Build.beam(model, around(from, rail, deck + 3.8), around(to, rail, deck + 3.8), 0.5, 0.5, Tones.Iron, IRON)
		end
	end

	-- La escalera se abre al final para no darse con el balcón en la cabeza. Por fuera lleva una cuerda.
	local steps, turn = 24, 0.28
	local before: Vector3? = nil
	for index = 0, steps - 1 do
		local angle = arrive - (steps - 1 - index) * turn
		local radius = 15.6 + 4.9 * T.smooth((index - 12) / 6)
		local y = (index + 1) * deck / steps
		Build.part(
			model,
			Vector3.new(8.4, 1, 6),
			at3(around(angle, radius, y - 0.5)) * A(0, -angle, 0),
			if index % 2 == 0 then Tones.Wood else Tones.Pale,
			PLANK
		)
		if index % 2 == 0 and index > 3 then
			local foot = around(angle, 9.8, math.max(y - 9, 0.5))
			Build.beam(model, foot, around(angle, radius + 2, y - 1.2), 0.9, 0.9, Tones.Timber, TRIM)
		end
		if index % 3 == 1 then
			local post = around(angle, radius + 3.8, y)
			Build.post(model, 0.6, 4, at3(post), Tones.Timber, TRIM)
			if before then
				Build.beam(model, before + UP * 3.4, post + UP * 3.4, 0.3, 0.3, Tones.Rope, TRIM)
			end
			before = post
		end
	end
	Village.trampoline(parent, jump, 6, around(landing, 12.4, deck))
	local hint = Build.part(parent, Vector3.one, at3(jump + UP * 13), Tones.Cream, {
		Transparency = 1,
		CanCollide = false,
	})
	Build.billboard(hint, "BOING!", UDim2.fromOffset(120, 40), Vector3.zero, 90)

	-- Linterna: jaula de hierro, cristal y tejado en punta
	Build.column(model, 10.4, 1.2, at3(base + UP * (tall - 1)), Tones.Sill, STONE)
	Build.column(model, 5.7, 9, at3(base + UP * tall), rgb(150, 178, 190), {
		Transparency = 0.65,
		CastShadow = false,
	})
	for index = 0, 7 do
		local angle = (index + 0.5) / 8 * TAU
		Build.post(model, 0.6, 9.4, at3(around(angle, 6, tall)) * A(0, -angle, 0), Tones.Iron, IRON)
		Build.beam(
			model,
			around(angle, 9.4, tall + 3),
			around(angle + TAU / 8, 9.4, tall + 3),
			0.4,
			0.4,
			Tones.Iron,
			{ Material = M.Metal, CanCollide = false }
		)
	end
	Build.column(model, 7.6, 1.2, at3(base + UP * (tall + 9)), Tones.Iron, IRON)
	Village.spire(model, at3(base + UP * (tall + 9.8)), 9.4, 9.6, 8)
	duck(model, at3(base + UP * (tall + 18.6)) * A(0, 0.7, 0))
	local light = Build.ball(model, 6, base + UP * (tall + 4.5), rgb(255, 214, 120), {
		CanCollide = false,
		Transparency = 1,
		CastShadow = false,
	})
	light.Name = "LuzFaro"
	refs.Tower = light.Position

	-- Campana, en el lado del balcón que da a la plaza, a contraluz de una ventana redonda
	Village.porthole(model, wall(math.pi / 2, 9.6, deck + 7), 3.6)
	local spot = base + Vector3.new(0, deck, 11.8)
	for _, x in { -3.8, 3.8 } do
		Build.post(model, 1, 10, at3(spot + Vector3.new(x, 0, 0)), Tones.Timber, { Material = M.Wood })
	end
	Build.part(model, Vector3.new(10.4, 1.1, 1.4), at3(spot + UP * 10), Tones.Timber, TRIM)
	local gold = { Material = M.Metal, Reflectance = 0.2, CanCollide = false } :: Build.Options
	local bell = Build.column(model, 2.4, 3.2, at3(spot + UP * 5.6), Tones.Gold, gold)
	bell.Name = "Campana"
	Build.column(model, 3, 0.8, at3(spot + UP * 5.2), Tones.Gold, gold)
	Common.addBell(refs, bell)

	-- El peñasco: rocas detrás y a los lados, sin tapar la puerta ni la escalera
	for _, rock in { { -1.6, 35, 25 }, { -0.75, 38, 21 }, { -2.5, 38, 23 }, { 3.3, 39, 17 }, { 0, 39, 15 } } do
		local place = around(rock[1], rock[2], 0)
		Village.crag(parent, Build.onGround(place.X, place.Z), rng, rock[3])
	end
	Village.ivy(model, wall(2.7, 11.4, 9.4), 6, 9, rng)
	Village.ivy(model, wall(-0.2, 11.2, 12), 5, 10, rng)
end

-- La plaza: losas en anillos, el mástil en el centro y guirnaldas hasta los faroles.
local function party(stop: Stop, folder: Instance, plaza: Vector3, rng: Random)
	local lawn = plaza + UP * 0.1
	Village.paving(folder, lawn, { { 19, 11 }, { 29, 17 }, { 39, 23 }, { 49, 29 } }, rng)
	Kit.plate(folder, at3(plaza - UP * 0.4), 14, 0.9, Tones.Slab, { Material = M.Slate })
	Kit.plate(folder, at3(plaza - UP * 0.4), 12, 1.6, Tones.Pale, { Material = M.WoodPlanks })
	local top = Village.mast(folder, at3(plaza + UP * 1.2) * A(0, 0.6, 0), 42)
	for index, degrees in { 26, 104, 151, 205, 248, 298 } do
		local angle = math.rad(degrees)
		local tip = Village.lamp(folder, plaza + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 53)
		Village.garland(folder, top, tip - UP * 0.6, 4.5, index % 2 == 0)
	end
	for index, degrees in { 128, 178, 226 } do
		local angle = math.rad(degrees)
		local spot = plaza + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 31
		Village.feast(folder, CFrame.lookAt(spot, plaza) * A(0, 0.2 * index - 0.4, 0) * at3(0, 0.3, 0), rng)
	end
	local stalls = {
		{ Angle = 173, Name = "Juice", Keeper = "Lola", Color = rgb(176, 92, 52), Goods = "Juice" },
		{ Angle = 129, Name = "Fish", Keeper = "Beto", Color = Tones.Teal, Goods = "Fish" },
		{ Angle = 79, Name = "Flowers", Keeper = "Daisy", Color = Tones.Maroon, Goods = "Flowers" },
	}
	for _, info in stalls do
		local angle = math.rad(info.Angle)
		local spot = Common.spot(stop, PLAZA.X + math.cos(angle) * 67, PLAZA.Y + math.sin(angle) * 67)
		local keeper = Village.stall(folder, Common.facing(spot, plaza), info.Name, info.Color, info.Goods)
		Kit.npc(folder, keeper, info.Keeper)
	end
	Kit.npc(folder, Common.facing(plaza + Vector3.new(17, 0.3, -12), plaza + Vector3.new(4, 0, 34)), "Granny Tide")
end

-- Del centro de cada casa a su pared: los trastos van justo por fuera.
local HALF: { [string]: number } = { Alta = 13.5, Baja = 19, Barco = 16.4 }

-- Una casa con su entrada: camino hasta la plaza, flores a los lados y los trastos de cada quien.
local function home(folder: Instance, house: Home, spot: Vector3, plaza: Vector3, index: number, rng: Random)
	local base = Common.facing(spot, plaza)
	local options = { Wall = house.Wall, Paint = house.Paint, Seed = index, Mirror = house.Mirror }
	local front = 14
	if house.Kind == "Barco" then
		base *= at3(0, 0, -17)
		front = 2
		Village.boatHouse(folder, base, options, "UNSINKABLE")
	elseif house.Kind == "Baja" then
		Village.lowHouse(folder, base, options)
	else
		Village.tallHouse(folder, base, options)
	end
	local step = base * at3(0, 0, -front - 6)
	local toward = (plaza - step.Position).Unit
	Village.path(folder, step.Position, plaza - toward * 58, rng, 8)
	for _, side in { -1, 1 } do
		local bed = base * at3(side * rng:NextNumber(9, 13), 0, -front - rng:NextNumber(4, 7))
		Village.flowers(folder, Build.onGround(bed.X, bed.Z), rng)
	end
	local aside = HALF[house.Kind] + 4.5
	local junk = base * at3(if house.Mirror then aside else -aside, 0, -front + 5)
	local foot = CFrame.lookAlong(Build.onGround(junk.X, junk.Z), base.LookVector)
	if index % 3 == 0 then
		Village.barrel(folder, foot, 1)
		Village.crate(folder, foot * at3(0.6, 0, 5) * A(0, 0.4, 0), 3.4)
	elseif index % 3 == 1 then
		Village.pots(folder, foot * A(0, 1.4, 0), 3, rng) -- a lo largo de la pared
	else
		Village.clayPot(folder, foot, 1.2)
		Village.clayPot(folder, foot * at3(0.4, 0, 4.6), 0.9)
	end
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local function spot(x: number, z: number): Vector3
		return Common.spot(stop, x, z)
	end
	local rng = Random.new(5)
	local plaza = spot(PLAZA.X, PLAZA.Y)
	refs.Plaza = plaza
	lighthouse(folder, spot(TOWER.X, TOWER.Y), spot(54, -104), refs)
	Kit.npc(folder, Common.facing(spot(-2, -96), plaza), "Keeper Lucio")
	party(stop, folder, plaza, rng)

	local avoid: { Kit.Zone } = {
		{ X = PLAZA.X, Z = PLAZA.Y, R = 90 },
		{ X = TOWER.X, Z = TOWER.Y, R = 62 },
		{ X = 17, Z = -70, R = 28 },
		{ X = 100, Z = 24, R = 32 },
		{ X = 172, Z = -26, R = 26 },
		{ X = 160, Z = 66, R = 34 },
	}
	for index, house in HOUSES do
		home(folder, house, spot(house.At.X, house.At.Y), plaza, index, rng)
		table.insert(avoid, { X = house.At.X, Z = house.At.Y, R = 36 })
	end

	-- Camino del faro, entre peñascos y con un farol en cada recodo
	Village.path(folder, spot(15, -26), spot(18, -104), rng, 10)
	for _, info in { { -4, -44, 1 }, { 32, -66, -1 }, { 2, -88, 1 } } do
		local lamp = spot(info[1], info[2])
		Village.hookLamp(folder, CFrame.lookAlong(lamp, Vector3.new(info[3], 0, 0)))
	end
	for _, rock in { { -16, -74, 9 }, { 44, -78, 11 }, { -8, -56, 5 }, { 36, -48, 6 } } do
		Village.boulder(folder, spot(rock[1], rock[2]), rng, rock[3])
	end
	-- Y el del muelle
	Village.path(folder, spot(72, 27), spot(146, 20), rng, 10)
	Village.arch(folder, CFrame.lookAlong(spot(104, 24), -Vector3.xAxis), 36, "FAIR WINDS!", string.upper(stop.Name))

	-- La playa: barcas, redes y nasas junto al muelle
	Village.dinghy(folder, CFrame.lookAlong(spot(176, -16), Vector3.new(1, 0, -0.5)), Tones.Teal)
	Village.dinghy(folder, CFrame.lookAlong(spot(170, -34), Vector3.new(0.4, 0, 1)), Tones.Maroon, true)
	Village.dinghy(folder, CFrame.lookAlong(spot(174, 62), Vector3.new(1, 0, 0.3)), Tones.Mustard)
	Village.net(folder, CFrame.lookAlong(spot(160, -38), Vector3.new(1, 0, 0.3)), 20, 9)
	Village.net(folder, CFrame.lookAlong(spot(160, 78), Vector3.new(1, 0, -0.4)), 18, 9)
	Village.pots(folder, CFrame.lookAlong(spot(150, 66), Vector3.new(-1, 0, 0.4)), 5, rng)
	Village.pots(folder, CFrame.lookAlong(spot(152, -8), Vector3.new(-1, 0, -0.2)), 6, rng)
	Village.barrel(folder, at3(spot(138, 50)), 1.1)
	Village.barrel(folder, at3(spot(141, 54)), 0.9)
	Village.crate(folder, at3(spot(134, 55)) * A(0, 0.5, 0), 4)
	Village.laundry(folder, spot(-60, 34) + UP * 9, spot(-66, 58) + UP * 9, rng)
	for _, post in { at(-60, 34), at(-66, 58) } do
		Build.post(folder, 1, 11, at3(spot(post.X, post.Y) - UP), Tones.Timber, { Material = M.Wood })
	end

	Common.plant(stop, folder, 21, 40, 22, Common.busy(stop, avoid), {
		Palm = 0.4,
		Tree = 0,
		Bush = 0.4,
		Dead = 0.06,
		Rock = Tones.Stone,
	})

	-- Se aparece a un lado del mástil, mirando al faro: es lo primero que tienen que ver.
	local tower = spot(TOWER.X, TOWER.Y)
	for index = 0, 5 do
		local place = plaza + Vector3.new(22 + (index % 3 - 1) * 8, 0.8, 28 + math.floor(index / 3) * 8)
		table.insert(refs.Spawns, CFrame.lookAt(place, Vector3.new(tower.X, place.Y, tower.Z)))
	end

	-- Las nasas de la plaza, que parecen de adorno. La miga de luz que cae sobre cada una la despierta.
	local sleepers: { Model } = {}
	for _, degrees in { 300, 336, 246, 8, 206, 82, 152, 112 } do
		local angle = math.rad(degrees)
		local place = plaza + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 43
		local pot = Build.model(folder, "NasaDormida")
		local frame = CFrame.lookAt(place + UP * 0.4, plaza) * A(0, rng:NextNumber(-0.7, 0.7), 0)
		Village.pot(pot, frame, 1, rgb(142, 110, 78))
		Village.buoy(pot, frame * at3(2.2, 2.9, 0.6) * A(1.3, 0.4, 0), Tones.Maroon)
		pot.WorldPivot = frame
		table.insert(sleepers, pot)
	end
	refs.Sleepers = sleepers

	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and part.Material == M.Neon then
			CollectionService:AddTag(part, "LuzDelPueblo")
		end
	end
end

return Island
