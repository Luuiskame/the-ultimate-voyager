--!strict
-- El Faro Viejo, la última parada: el primer faro que hubo, roto y a oscuras, y a sus pies la plaza donde manda Su Piojeza.
-- Su trono es el cofre con la luz robada. Al llegar hay un botiquín (refs.Supplies): lo rellena su pelea.
--
-- También levanta lo que hace falta para la batalla de antes, en el mar: La Dentadura, cinco colmillos de roca de un gigante
-- del que ya nadie se acuerda, y unos cuantos naufragios alrededor. Las medidas de los colmillos y de las muelas de la plaza
-- están en BossConfig: las usan también los jefes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop

local C = Build.Colors
local rgb = Color3.fromRGB
local at = Vector2.new
local A = CFrame.Angles
local M = Enum.Material
local UP = Vector3.yAxis
local TAU = math.pi * 2

local BEACH, PLAZA, HILL = 5, 12, 24
local COURT, TOWER = at(0, 14), at(0, -98)
local FLOOR = 62 -- radio del suelo de piedra
local ROCK, WET, TOOTH = rgb(82, 84, 98), rgb(56, 62, 74), rgb(172, 162, 138)
local PALE, FADED = rgb(156, 154, 148), rgb(70, 92, 98)
local GOLD = rgb(150, 100, 26) -- los hilos: luz robada
local SOLID = { Material = M.Slate, CastShadow = true } :: Build.Options
local CARVED = { Material = M.Limestone, CastShadow = true } :: Build.Options
local THREAD = { Material = M.Neon, CanCollide = false, CastShadow = false } :: Build.Options

local Island: Common.Island = {} :: any

Island.Top = 34

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 30, 211.4)
		local bumps = Common.noise(x, z, 0.045, 71)
		h += bumps * 3.4 * T.smooth(edge / 40)
		h = T.mix(h, HILL + bumps * 2, T.disc(x, z, TOWER.X, TOWER.Y, 24, 50))
		local plaza = T.disc(x, z, COURT.X, COURT.Y, FLOOR + 8, FLOOR + 36)
		h = T.mix(h, PLAZA, plaza)
		h = Common.pierGround(stop, x, z, h)
		if plaza > 0.9 then
			return h, M.Slate
		elseif edge < 24 then
			return h, M.Sand
		end
		return h, if bumps > 0.05 then M.Basalt else M.Rock
	end
end

-- El mar de la batalla ---------------------------------------------------------------------------------------

-- Un colmillo: cinco bloques, cada uno más estrecho y más echado hacia el centro (6 piezas).
local function fang(parent: Instance, foot: Vector3, center: Vector3, tall: number, turn: number): Model
	local model = Build.model(parent, "Colmillo")
	local base = Common.facing(foot, center)
	local s = tall / 66
	Build.part(model, Vector3.new(37, 24, 33) * s, base * CFrame.new(0, -16 * s, 0) * A(0, turn, 0), WET, SOLID)
	local rise, lean = -7 * s, 0
	for index, piece in { { 30, 18, 26 }, { 25, 17, 21 }, { 19, 17, 16 }, { 13, 15, 11 } } do
		local size = Vector3.new(piece[1], piece[2], piece[3]) * s
		lean += 0.075 * (index - 1)
		rise += size.Y * 0.46
		Build.part(
			model,
			size,
			base * CFrame.new(0, rise, -lean * 26 * s) * A(-lean, turn * (1 - index * 0.2), 0),
			WET:Lerp(TOOTH, (index - 1) / 3.4),
			SOLID
		)
		rise += size.Y * 0.44
	end
	-- La punta, en cuña
	Build.part(
		model,
		Vector3.new(7, 15, 9) * s,
		base * CFrame.new(0, rise + 5 * s, -lean * 31 * s) * A(-lean - 0.12, 0, 0),
		TOOTH,
		{ Material = M.Slate, Shape = Enum.PartType.Wedge, CastShadow = true }
	)
	return model
end

-- Va en una carpeta aparte: así no sale en la silueta lejana de la isla, y un colmillo roto no reaparece.
local function reef(folder: Folder, refs: Common.Refs)
	local arena = RouteConfig.Arena
	local rules = BossConfig.tragamares.Fangs
	local water = Instance.new("Folder")
	water.Name = "LaDentadura"
	water.Parent = folder.Parent
	refs.Reef = water
	local fangs: { Instance } = {}
	for index = 1, rules.Count do
		local angle = (index + rules.Turn) / rules.Count * TAU
		local foot = arena.Center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rules.Reach
		table.insert(fangs, fang(water, foot, arena.Center, rules.Tall, index * 0.7))
	end
	refs.Fangs = fangs
	-- Por fuera, lo que queda de otros barcos
	local rng = Random.new(31)
	for index, spot in { { 0.62, 545 }, { 2.5, 560 }, { 3.55, 520 }, { 5.8, 535 } } do
		local place = arena.Center + Vector3.new(math.cos(spot[1]), 0, math.sin(spot[1])) * spot[2]
		local lean = if index % 2 == 0 then -1 else 1
		Kit.barge(
			water,
			CFrame.new(place - UP * 9) * A(0, index * 1.9, 0) * A(0.42, 0, lean * 0.5),
			0.95,
			Build.Festive[index * 2]
		)
		for rock = 1, 2 do
			local beside = place + Vector3.new(rng:NextNumber(-60, 60), -8, rng:NextNumber(-60, 60))
			Kit.rock(water, beside, rng, 20 + rock * 6, WET)
		end
	end
end

-- La isla ----------------------------------------------------------------------------------------------------

-- El faro: ocho tramos que no acaban de estar rectos, una herida por la que se ve el cielo y la linterna, apagada.
local function lighthouse(parent: Instance, base: Vector3): (Model, Vector3)
	local model = Build.model(parent, "FaroViejo")
	local step = 11.5
	local crooked = CFrame.new(base - UP * 2)
	local wall = { Material = M.Brick, CastShadow = true } :: Build.Options
	for index = 0, 7 do
		local radius = 15 - index * 0.62
		if index == 5 then
			-- La herida: solo quedan tres trozos de pared
			for side = 0, 2 do
				local angle = side / 3 * TAU + 0.5
				Build.part(
					model,
					Vector3.new(10, step + 0.4, 4),
					crooked * A(0, angle, 0) * CFrame.new(0, step / 2, -radius + 2.4),
					PALE,
					wall
				)
			end
		else
			local tone = if index % 2 == 0 then PALE else FADED
			Build.column(model, radius, step + 0.3, crooked, tone, wall)
		end
		crooked *= CFrame.new(0, step, 0) * A(0.011, 0, if index % 2 == 0 then 0.03 else -0.012)
	end
	Build.part(model, Vector3.new(10, 15, 2), CFrame.new(base + Vector3.new(0, 6, 14.6)), C.WoodDark, SOLID)
	for index = -1, 1, 2 do
		Build.part(
			model,
			Vector3.new(15, 2, 0.9),
			CFrame.new(base + Vector3.new(0, 7 + index * 2.4, 16)) * A(0, 0, index * 0.3),
			C.Wood,
			{ Material = M.WoodPlanks, CanCollide = false }
		)
	end
	for index = 0, 2 do
		Build.part(
			model,
			Vector3.new(3.4, 5.6, 1.4),
			CFrame.new(base + UP * (20 + index * 23)) * A(0, 0.5 - index * 0.8, 0) * CFrame.new(0, 0, 14.2 - index),
			rgb(26, 28, 36),
			{ CanCollide = false }
		)
	end
	-- Balcón y linterna
	local iron = { Material = M.CorrodedMetal, CastShadow = true } :: Build.Options
	Build.column(model, 16, 1.6, crooked, C.Rust:Lerp(C.Iron, 0.5), iron)
	for index = 0, 5 do
		local spot = crooked * A(0, index / 6 * TAU, 0) * CFrame.new(0, 1.4, -7.4)
		Build.post(model, 1.1, 13, spot, C.Iron, iron)
	end
	Build.column(model, 6.4, 12, crooked * CFrame.new(0, 1.6, 0), rgb(58, 74, 84), {
		Material = M.Glass,
		Transparency = 0.45,
		CastShadow = false,
	})
	Kit.plate(model, crooked * CFrame.new(0, 14, 0), 11, 2, C.Iron, iron)
	Build.part(
		model,
		Vector3.new(13, 6, 13),
		crooked * CFrame.new(0, 18.6, 0) * A(0, 0.4, 0),
		C.Rust:Lerp(C.Iron, 0.3),
		iron
	)
	Build.post(model, 1.2, 12, crooked * CFrame.new(0, 21, 0) * A(0.2, 0, 0.14), C.Iron, iron)
	local lamp = Build.ball(model, 7, (crooked * CFrame.new(0, 7.6, 0)).Position, rgb(255, 214, 120), {
		CanCollide = false,
		Transparency = 1,
		CastShadow = false,
	})
	lamp.Name = "LuzVieja"
	return model, lamp.Position
end

-- La plaza: suelo de piedra, muelas, columnas rotas y, al fondo, la tarima con el timón de su trono.
local function court(stop: Stop, folder: Folder): { Vector3 }
	local home = stop.Center + Vector3.new(COURT.X, PLAZA, COURT.Y)
	local ground = Build.model(folder, "Plaza")
	Build.column(ground, FLOOR + 5, 3, CFrame.new(home - UP * 2.5), C.Slab, SOLID)
	Build.column(ground, FLOOR, 3, CFrame.new(home - UP * 2.1), PALE, CARVED)
	Build.column(ground, 17, 3, CFrame.new(home - UP * 1.9), C.Slab, SOLID)
	-- Tarima
	local north = home + Vector3.new(0, 0, -FLOOR - 4)
	for index = 0, 2 do
		local size = Vector3.new(42 - index * 9, 3, 30 - index * 6)
		Build.part(
			ground,
			size,
			CFrame.new(north + UP * (index * 1.6 - 0.5)),
			if index == 1 then FADED else PALE,
			CARVED
		)
	end
	Build.solidGround(ground)

	local stones = BossConfig.piojeza.Stones
	for index = 1, stones.Count do
		local angle = (index + stones.Turn) / stones.Count * TAU
		local foot = home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * stones.Reach
		local frame = Common.facing(foot, home) * A(0, index * 0.9, 0)
		local wide, tall = stones.Width, stones.Tall * (0.9 + (index % 3) * 0.12)
		local muela = Build.model(folder, "Muela")
		-- La raíz, la corona y cuatro puntas, con sitio para subirse en medio
		Build.part(
			muela,
			Vector3.new(wide * 0.84, tall * 0.64, wide * 0.76),
			frame * CFrame.new(0, tall * 0.29, 0),
			TOOTH:Lerp(ROCK, 0.45),
			CARVED
		)
		Build.part(
			muela,
			Vector3.new(wide + 0.8, tall * 0.48, wide),
			frame * CFrame.new(0, tall * 0.76, 0),
			TOOTH,
			CARVED
		)
		for corner = 0, 3 do
			local x, z = if corner % 2 == 0 then 1 else -1, if corner < 2 then 1 else -1
			Build.part(
				muela,
				Vector3.new(wide * 0.38, 4.6, wide * 0.36),
				frame * CFrame.new(x * wide * 0.35, tall + 0.3, z * wide * 0.32) * A(z * 0.14, 0, x * -0.14),
				TOOTH:Lerp(C.White, 0.14),
				CARVED
			)
		end
		if index == 2 then
			-- Esta tiene caries
			Build.part(
				muela,
				Vector3.new(3.2, 3.8, 0.5),
				frame * CFrame.new(-1.2, tall * 0.8, -wide / 2) * A(0, 0, 0.3),
				rgb(82, 66, 56),
				{ Material = M.Slate, CanCollide = false }
			)
		end
		Build.part(
			muela,
			Vector3.new(wide * 0.7, 2.4, wide * 0.3),
			frame * CFrame.new(0, 0.6, -wide * 0.42),
			rgb(66, 88, 70),
			{ Material = M.Grass, CanCollide = false }
		)
	end

	-- Columnas alrededor, salvo por donde se entra y donde está el trono
	local tops: { Vector3 } = {}
	local heights = { 27, 27, 14, 27, 9, 27, 27, 19 }
	for index, tall in heights do
		local angle = 0.62 + (index - 1) / 7 * 4.35 -- de la entrada, por el sur y el oeste, hasta cerca del trono
		if angle > 4.05 then
			angle += 1.25 -- salta el trono
		end
		local foot = home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (FLOOR + 10)
		local frame = Common.facing(foot, home)
		Build.part(folder, Vector3.new(8, 3, 8), frame * CFrame.new(0, 0.6, 0), PALE, CARVED)
		Build.column(folder, 2.9, tall, frame * CFrame.new(0, 1.6, 0), PALE, CARVED)
		if tall == 27 then
			Build.part(folder, Vector3.new(8, 2.6, 8), frame * CFrame.new(0, tall + 2.6, 0), PALE, CARVED)
			table.insert(tops, foot + UP * (tall + 4))
		else
			-- El trozo que falta, tirado al lado
			Build.column(
				folder,
				2.9,
				13,
				frame * CFrame.new(9, 1.6, 5) * A(math.pi / 2, 0.6, 0),
				PALE:Lerp(FADED, 0.3),
				CARVED
			)
		end
	end
	Build.beam(folder, tops[1], tops[2], 6, 3.4, PALE, CARVED)

	-- El respaldo del trono: el timón de un barco que no llegó
	local wheel = CFrame.new(north + Vector3.new(0, 15, -10)) * A(0.1, 0, 0)
	for index = 0, 3 do
		Build.part(
			folder,
			Vector3.new(27, 1.5, 1.3),
			wheel * A(0, 0, index / 4 * math.pi),
			C.WoodDark,
			{ Material = M.Wood, CanCollide = false }
		)
	end
	for index = 0, 7 do
		Build.part(
			folder,
			Vector3.new(8.4, 2, 1.9),
			wheel * A(0, 0, (index + 0.5) / 8 * TAU) * CFrame.new(0, 9.4, 0),
			C.Wood,
			{ Material = M.Wood, CanCollide = false, CastShadow = true }
		)
	end
	Build.column(folder, 2.6, 2.4, wheel * CFrame.new(0, 0, 1.2) * A(math.pi / 2, 0, 0), C.Yellow, {
		Material = M.Metal,
		CanCollide = false,
	})
	return tops
end

-- Juguetes para colgar de un hilo. `top` = de dónde cuelgan.
local TOY = { Material = M.SmoothPlastic, CanCollide = false, CastShadow = true } :: Build.Options
local TOY_WEDGE = { Material = M.SmoothPlastic, Shape = Enum.PartType.Wedge, CanCollide = false } :: Build.Options

local function toyDuck(model: Instance, top: CFrame)
	Kit.duck(model, top * CFrame.new(0, -8.6, 0), 0.2)
end

local function toyBoat(model: Instance, top: CFrame, tone: Color3)
	Build.part(model, Vector3.new(3.6, 2, 6), top * CFrame.new(0, -8, 0.8), tone, TOY)
	Build.part(model, Vector3.new(3.6, 2, 3), top * CFrame.new(0, -8, -3.7) * A(0, 0, math.pi), tone, TOY_WEDGE)
	Build.part(model, Vector3.new(0.5, 7.4, 0.5), top * CFrame.new(0, -3.6, 0), C.WoodDark, TOY)
	Build.part(model, Vector3.new(0.3, 5.4, 3.8), top * CFrame.new(0, -3.6, -2.2), C.Cream, TOY_WEDGE)
end

local function toyFish(model: Instance, top: CFrame, tone: Color3)
	Build.part(model, Vector3.new(2, 4.2, 4.6), top * CFrame.new(0, -2.4, 0), tone, TOY)
	Build.part(model, Vector3.new(2, 2.1, 2), top * CFrame.new(0, -1.35, -3.3), tone, TOY_WEDGE)
	Build.part(model, Vector3.new(2, 2.1, 2), top * CFrame.new(0, -3.45, -3.3) * A(0, 0, math.pi), tone, TOY_WEDGE)
	for _, way in { -1, 1 } do
		Build.part(
			model,
			Vector3.new(0.9, 3.4, 1.7),
			top * CFrame.new(0, -2.4 + way * 1.1, 3.4) * A(way * -0.6, 0, 0),
			tone:Lerp(C.Cream, 0.4),
			TOY
		)
		Build.part(model, Vector3.new(0.4, 1.1, 1), top * CFrame.new(way * 1.05, -1.8, -1.5), rgb(30, 30, 40), TOY)
	end
end

local TOYS: { (Instance, CFrame, Color3) -> () } = { toyDuck, toyBoat, toyFish }

-- Los hilos de Su Piojeza: de la linterna a las columnas. De cada uno cuelga una percha con sus juguetes, como un móvil de
-- cuna. Al vencerla se sueltan (server/Services/Voyage).
local function threads(folder: Folder, lamp: Vector3, tops: { Vector3 }): Model
	local model = Build.model(folder, "Hilos")
	for index, top in tops do
		Build.beam(model, lamp, top, 0.4, 0.4, GOLD, THREAD)
		local hook = lamp:Lerp(top, 0.62 + (index % 2) * 0.14)
		local drop = 9 + index * 2.6
		Build.beam(model, hook, hook - UP * drop, 0.25, 0.25, GOLD, THREAD)
		local rack = CFrame.new(hook - UP * drop) * A(0, index * 1.3, if index % 2 == 0 then 0.1 else -0.1)
		Build.part(model, Vector3.new(15, 0.8, 0.8), rack, C.WoodDark, { Material = M.Wood, CanCollide = false })
		for way = 0, 1 do
			local tip = (rack * CFrame.new(way * 13.6 - 6.8, 0, 0)).Position
			local foot = tip - UP * (3 + (index + way) % 3 * 2.4)
			Build.beam(model, tip, foot, 0.2, 0.2, GOLD, THREAD)
			local toy = TOYS[(index + way) % #TOYS + 1]
			toy(
				model,
				CFrame.new(foot) * A(0, index * 2.1 + way * 1.7, 0),
				Build.Festive[(index * 3 + way * 5) % #Build.Festive + 1]
			)
		end
	end
	return model
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local function spot(x: number, z: number, lift: number?): Vector3
		return Common.spot(stop, x, z, lift)
	end
	reef(folder, refs)
	local _, lamp = lighthouse(folder, spot(TOWER.X, TOWER.Y))
	refs.Tower = lamp
	local tops = court(stop, folder)
	refs.Threads = threads(folder, lamp, tops)

	local chest = (stop.Chest :: any).At :: Vector2
	refs.Chest = spot(chest.X, chest.Y)

	-- El botiquín, a la entrada
	local home = stop.Center + Vector3.new(COURT.X, PLAZA, COURT.Y)
	local stall = Common.facing(spot(54, 93), home)
	Kit.stall(folder, stall, "Botiquín", C.Green)
	refs.Supplies = home + Vector3.new(math.cos(0.93), 0, math.sin(0.93)) * (FLOOR - 1) -- entre dos columnas
	for _, point in { at(98, 4), at(98, 56), at(-70, 78), at(-86, -26), at(40, -66), at(-40, -66) } do
		Kit.lamp(folder, spot(point.X, point.Y))
	end
	Kit.anchor(folder, CFrame.new(spot(-116, 40, -4)) * A(0.3, 0.8, 0.5), 0.9, C.Rust)
	Kit.barge(folder, CFrame.new(spot(-92, 116, 2)) * A(0, 2.1, 0) * A(0.12, 0, 0.38), 0.55, C.Maroon)

	local avoid: { Kit.Zone } = {
		{ X = COURT.X, Z = COURT.Y, R = FLOOR + 18 },
		{ X = TOWER.X, Z = TOWER.Y, R = 34 },
		{ X = 0, Z = -52, R = 30 },
		{ X = 48, Z = 82, R = 32 },
		{ X = -116, Z = 40, R = 20 },
		{ X = -92, Z = 116, R = 44 },
	}
	Common.plant(
		stop,
		folder,
		53,
		24,
		20,
		Common.busy(stop, avoid),
		{ Palm = 0, Tree = 0, Bush = 0.08, Dead = 0.42, Rock = ROCK }
	)

	-- Se vuelve a la entrada de la plaza, por el lado del muelle
	for index = 0, 5 do
		local place = spot(100 + math.floor(index / 3) * 8, 30 + (index % 3 - 1) * 9, 0.4)
		table.insert(refs.Spawns, Common.facing(place, home))
	end
end

return Island
