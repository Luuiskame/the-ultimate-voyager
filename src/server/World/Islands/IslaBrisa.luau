--!strict
-- Isla Brisa: la Fiesta del Faro. La plaza en el centro y, sobre su loma al norte, el faro que se
-- traga el jefe.
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop

local C = Build.Colors
local rgb = Color3.fromRGB
local at = Vector2.new
local M = Enum.Material
local UP = Vector3.yAxis
local TAU = math.pi * 2
local SOFT = { CanCollide = false } :: Build.Options

local FLOOR, HILL = 6.5, 19
local PLAZA, TOWER = at(14, 30), at(20, -130)
local HOUSES = { at(-84, 4), at(-78, 80), at(-14, 128), at(78, 108), at(100, -58), at(-74, -70) }

local Island = {}

Island.Top = 26

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, FLOOR, 16, 1.7)
		h += Common.noise(x, z, 0.03, 2) * 1.6 * T.smooth(edge / 40)
		h += T.dome(x, z, -130, 34, 56) * 17
		h = T.mix(h, FLOOR, T.disc(x, z, PLAZA.X, PLAZA.Y, 66, 92))
		h = T.mix(h, HILL, T.disc(x, z, TOWER.X, TOWER.Y, 27, 72))
		for _, house in HOUSES do
			h = T.mix(h, FLOOR, T.disc(x, z, house.X, house.Y, 25, 38))
		end
		h = Common.pierGround(stop, x, z, h)
		local material = if edge < 28 then M.Sand else M.Grass
		if T.disc(x, z, PLAZA.X, PLAZA.Y, 48, 54) > 0.5 then
			material = M.Cobblestone
		end
		return h, material
	end
end

-- Faro de 15 personajes de alto. Al balcón se sube por la escalera de caracol o de un salto de hongo.
local function lighthouse(parent: Instance, base: Vector3, jump: Vector3, refs: Common.Refs)
	local model = Build.model(parent, "Faro")
	local tall, deck, rail = 62, 36, 15.4
	local arrive, landing = 2.06, 0.6 -- ángulos del balcón: donde llega la escalera y donde cae el hongo
	local function around(angle: number, radius: number, y: number): Vector3
		return base + Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)
	end
	for index = 0, 7 do
		Build.column(
			model,
			11 - index * 0.4,
			tall / 8 + 0.1,
			CFrame.new(base + UP * (index * tall / 8 - 1)),
			if index % 2 == 0 then C.White else C.Red,
			{ Material = M.Brick, CastShadow = true }
		)
	end
	Build.part(model, Vector3.new(7, 11, 1.4), CFrame.new(base + Vector3.new(0, 5, 10.8)), C.WoodDark, SOFT)

	Build.column(
		model,
		16,
		1.4,
		CFrame.new(base + UP * (deck - 1.4)),
		C.WoodLight,
		{ Material = M.WoodPlanks, CastShadow = true }
	)
	local segments = 14
	for index = 0, segments - 1 do
		local from, to = index / segments * TAU, (index + 1) / segments * TAU
		local open = false
		for _, gap in { arrive, landing } do
			open = open or gap > from - 0.1 and gap < to + 0.1
		end
		if not open then
			Build.beam(model, around(from, rail, deck + 1.4), around(to, rail, deck + 1.4), 0.7, 2.8, C.White)
		end
	end
	-- La escalera se abre al final para no darse con el balcón en la cabeza.
	local steps, turn = 24, 0.28
	for index = 0, steps - 1 do
		local angle = arrive - (steps - 1 - index) * turn
		local radius = 15.6 + 4.9 * T.smooth((index - 12) / 6)
		Build.part(
			model,
			Vector3.new(8.4, 1, 6),
			CFrame.new(around(angle, radius, (index + 1) * deck / steps - 0.5)) * CFrame.Angles(0, -angle, 0),
			if index % 2 == 0 then C.Wood else C.WoodLight,
			{ Material = M.WoodPlanks, CastShadow = false }
		)
	end
	Kit.mushroom(parent, jump, 6, C.Red, around(landing, 12.4, deck))
	local hint = Build.part(parent, Vector3.one, CFrame.new(jump + UP * 15), C.Red, {
		Transparency = 1,
		CanCollide = false,
	})
	Build.billboard(hint, "¡BOING!", UDim2.fromOffset(120, 40), Vector3.zero, 90)

	-- Linterna
	local dark = C.Iron
	Build.column(model, 9.6, 1.2, CFrame.new(base + UP * (tall - 1)), dark)
	Build.column(model, 6, 9, CFrame.new(base + UP * tall), rgb(150, 178, 190), {
		Transparency = 0.65,
		CastShadow = false,
	})
	Build.column(model, 7.4, 1.2, CFrame.new(base + UP * (tall + 9)), dark)
	Build.part(model, Vector3.new(9, 4.4, 9), CFrame.new(base + UP * (tall + 12.2)), C.Red, { Material = M.Metal })
	Build.part(model, Vector3.new(4.6, 3, 4.6), CFrame.new(base + UP * (tall + 15.8)), C.Iron, { Material = M.Metal })
	local light = Build.ball(model, 6, base + UP * (tall + 4.5), rgb(255, 214, 120), {
		CanCollide = false,
		Transparency = 1,
		CastShadow = false,
	})
	light.Name = "LuzFaro"
	refs.Tower = light.Position

	-- Campana, en el lado del balcón que da a la plaza
	local spot = base + Vector3.new(0, deck, 11.8)
	for _, x in { -3.8, 3.8 } do
		Build.post(model, 1, 10, CFrame.new(spot + Vector3.new(x, 0, 0)), C.WoodDark, { Material = M.Wood })
	end
	Build.part(model, Vector3.new(9.4, 0.9, 1.2), CFrame.new(spot + UP * 10), C.WoodDark, SOFT)
	local gold = { Material = M.Metal, Reflectance = 0.2, CanCollide = false } :: Build.Options
	local bell = Build.column(model, 2.4, 3.2, CFrame.new(spot + UP * 5.6), C.Yellow, gold)
	bell.Name = "Campana"
	Build.column(model, 3, 0.8, CFrame.new(spot + UP * 5.2), C.Yellow, gold)
	Common.addBell(refs, bell)
end

local function party(stop: Stop, folder: Instance, plaza: Vector3)
	-- Tarima, mástil y banderines
	Kit.plate(folder, CFrame.new(plaza - UP * 0.4), 14, 0.9, C.Slab, { Material = M.Slate })
	Kit.plate(folder, CFrame.new(plaza - UP * 0.4), 12, 1.6, C.WoodLight, { Material = M.WoodPlanks })
	local mast = Kit.post(folder, plaza, 34)
	for index = 0, 5 do
		local angle = (index + 0.5) / 6 * TAU
		local side = Vector3.new(math.cos(angle), 0, math.sin(angle))
		Kit.flags(folder, Kit.post(folder, plaza + side * 47, 18), mast)
		Kit.lamp(folder, plaza + side * 54)
	end
	local stalls = {
		{ Angle = 173, Name = "Jugos", Keeper = "Lola", Color = C.Orange },
		{ Angle = 129, Name = "Pescado", Keeper = "Beto", Color = C.Blue },
		{ Angle = 79, Name = "Flores", Keeper = "Margarita", Color = C.Pink },
	}
	for index, info in stalls do
		local angle = math.rad(info.Angle)
		local spot = Common.spot(stop, PLAZA.X + math.cos(angle) * 66, PLAZA.Y + math.sin(angle) * 66)
		local keeper = Kit.stall(folder, Common.facing(spot, plaza), info.Name, info.Color)
		Kit.npc(folder, keeper, info.Keeper, info.Color, Build.Festive[index + 3])
	end
	Kit.npc(
		folder,
		Common.facing(plaza + Vector3.new(17, 0, -12), plaza + Vector3.new(4, 0, 34)),
		"Abuela Marea",
		C.Blue,
		C.White
	)
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local function spot(x: number, z: number): Vector3
		return Common.spot(stop, x, z)
	end
	local plaza = spot(PLAZA.X, PLAZA.Y)
	refs.Plaza = plaza
	lighthouse(folder, spot(TOWER.X, TOWER.Y), spot(54, -104), refs)
	Kit.npc(folder, Common.facing(spot(-2, -96), plaza), "Farero Lucio", C.Yellow, C.Roof)
	party(stop, folder, plaza)

	local avoid: { Kit.Zone } = {
		{ X = PLAZA.X, Z = PLAZA.Y, R = 88 },
		{ X = TOWER.X, Z = TOWER.Y, R = 48 },
		{ X = 17, Z = -70, R = 26 },
		{ X = 100, Z = 24, R = 30 },
	}
	for index, house in HOUSES do
		Kit.house(folder, Common.facing(spot(house.X, house.Y), plaza), {
			Wall = Common.Walls[index % #Common.Walls + 1],
			Accent = Build.Festive[(index * 3) % 8 + 1],
			Floors = if index % 3 == 0 then 1 else 2,
		})
		table.insert(avoid, { X = house.X, Z = house.Y, R = 34 })
	end
	local rng = Random.new(5)
	Kit.stones(folder, spot(15, -28), spot(16, -98), rng)
	Kit.stones(folder, spot(74, 27), spot(146, 20), rng)
	Kit.arch(folder, CFrame.lookAlong(spot(104, 24), -Vector3.xAxis), 38, "¡BUEN VIAJE!", "ISLA BRISA")
	Common.plant(stop, folder, 21, 40, 22, Common.busy(stop, avoid), { Palm = 0.42, Tree = 0, Bush = 0.44 })

	-- Se aparece a un lado del mástil, mirando al faro: es lo primero que tienen que ver.
	local tower = spot(TOWER.X, TOWER.Y)
	for index = 0, 5 do
		local place = plaza + Vector3.new(22 + (index % 3 - 1) * 8, 0.4, 28 + math.floor(index / 3) * 8)
		table.insert(refs.Spawns, CFrame.lookAt(place, Vector3.new(tower.X, place.Y, tower.Z)))
	end
end

return Island
