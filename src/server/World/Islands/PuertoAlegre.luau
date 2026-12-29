--!strict
-- Puerto Alegre, la primera ciudad segura, partida en dos por un canal: el barco entra por el sur, por debajo del puente, y
-- amarra dentro. En la orilla derecha, el muelle, el PUNTO SEGURO y lo del barco; en la izquierda, las armas, los chalecos y
-- el ancla dorada.
--
-- Vale de molde para las cuatro ciudades: canal, malecón, tiendas de frente al agua y, detrás, terrazas de bloques con
-- casas. Lo que se cambie aquí se cambia en todas. Cada una pone sus colores, el barco que tiene amarrado y su letrero.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local upper = require(ReplicatedStorage.Shared.Upper)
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
local UP = Vector3.yAxis

local FLOOR = 5 -- a un paso del malecón
local ONE, TWO = FLOOR + Kit.STOREY, FLOOR + Kit.STOREY * 2
local DEEP = -8 -- los bloques de la orilla salen de debajo del agua
local CANAL = 60 -- media anchura: caben el barco, el malecón y sitio para maniobrar
local QUAY_TOP, QUAY_WIDTH = 3.9, 22
local FRONT = 104 -- fachadas, a esta distancia del centro del canal
-- El puente: por debajo pasa la chimenea del barco (27 studs sobre el agua).
local BRIDGE_Y, BRIDGE_Z = TWO, 199
local SAFE = Vector2.new(84, 20)
local ANCHOR = Vector2.new(-108, 10)

-- Tiendas: orilla (1 = derecha), posición a lo largo del canal y de qué color va pintada
local SHOPS = {
	{ Id = "gasolinera", Side = 1, Z = 76, Paint = Tones.Red },
	{ Id = "enfermeria", Side = 1, Z = 20, Paint = Tones.Teal },
	{ Id = "astillero", Side = 1, Z = -36, Paint = Tones.Mustard },
	{ Id = "armeria", Side = -1, Z = 58, Paint = Tones.Maroon },
	{ Id = "blindajes", Side = -1, Z = -38, Paint = Tones.Navy },
}
-- Casas de las terrazas: tipo, x, z
local HOUSES: { { any } } = {
	{ "Tall", 188, -42 },
	{ "Low", 190, -5 },
	{ "Tall", 188, 34 },
	{ "Low", -190, -12 },
	{ "Tall", -188, 26 },
	{ "Tall", -188, 58 },
	{ "Tall", 204, -84 },
	{ "Low", -192, -78 },
}
local PAINTS = { Tones.Maroon, Tones.Teal, Tones.Mustard, Tones.Navy }
-- Lo que cambia de una ciudad a otra, en orden de ruta: el barco amarrado, el letrero de la plaza y lo que se vende en los
-- puestos.
local CITIES = {
	{ Ship = "SECOND HELPING", Sign = "NO MONSTERS PAST HERE. WE ASKED NICELY.", Stalls = { "Fish", "Flowers" } },
	{ Ship = "DOWN PAYMENT", Sign = "HALFWAY THERE. PROBABLY.", Stalls = { "Juice", "Fish" } },
	{ Ship = "OVERDUE", Sign = "FREE ADVICE: TURN AROUND", Stalls = { "Flowers", "Juice" } },
	{ Ship = "LAST RESORT", Sign = "LAST PORT. SERIOUSLY.", Stalls = { "Fish", "Juice" } },
}
local STALLS = { Fish = "FRESH FISH (IT WAS)", Flowers = "I'M SORRY FLOWERS", Juice = "BACK IN FIVE" }

local PLAN: Layout.Plan = {
	Blocks = {
		{ 196, 4, 64, 124, ONE, DEEP },
		{ 204, -84, 52, 52, TWO, DEEP },
		{ 180, 92, 48, 44, 12, DEEP },
		{ -196, 22, 64, 124, ONE, DEEP },
		{ -194, -80, 58, 60, ONE, DEEP },
		{ -182, 106, 48, 40, 12, DEEP },
		{ 116, -152, 44, 34, 12, DEEP },
		{ -120, -150, 44, 28, ONE, DEEP },
		-- Las torres del puente
		{ 80, 166, 26, 40, ONE, DEEP },
		{ 80, BRIDGE_Z, 26, 27, BRIDGE_Y, DEEP },
		{ -80, 166, 26, 40, ONE, DEEP },
		{ -80, BRIDGE_Z, 26, 27, BRIDGE_Y, DEEP },
	},
	Ramps = {
		{ 80, 116, 80, 146, 16 },
		{ 80, 157, 80, 185.5, 14 },
		{ -80, 116, -80, 146, 16 },
		{ -80, 157, -80, 185.5, 14 },
		{ 128, 48, 164, 48, 10 },
		{ -134, 10, -164, 10, 12 },
	},
	Paths = {
		{ 84, 104, 84, 46 },
		{ 84, -6, 84, -130 },
		{ -84, 104, -84, 40 },
		{ -84, -20, -84, -130 },
	},
	Beds = {
		{ 100, 48 },
		{ 100, -8 },
		{ -100, 32 },
		{ -128, 26 },
		{ -128, -8 },
		{ 160, 74 },
		{ 170, -62 },
		{ -170, 80 },
		{ 104, -78 },
	},
	Clay = { { 98, 98, 1.1 }, { 98, 41, 1 }, { 98, -14, 1.2 }, { -98, 81, 1.1 }, { -98, 35, 1 }, { -98, -61, 1.1 } },
	Barrels = { { 100, 101, 1.2 }, { 102, -61, 1.1 }, { -100, -14, 1.2 }, { 74, -132, 1.1 } },
	Crates = { { 95, 103, 4.2, 0.3 }, { 97, -63, 3.8, -0.2 }, { -66, 88, 4.4, 0.4 }, { -72, 92, 3.4, -0.3 } },
	Pots = { { -100, -72, 4 }, { 74, 96, 3 }, { -74, -136, 5 } },
	Nets = { { -104, -92, 22, 1.57 } },
	Laundry = { { 176, 14, 176, 54 }, { -176, 44, -176, 72 } },
	Trees = { { 218, -98, 1.4 }, { -214, -98, 1.3 }, { 188, 100, 1.2 }, { -186, 112, 1.3 }, { 122, -156, 1.2 } },
}

local Island: Common.Island = {} :: any

Island.Top = 12
Island.OwnPier = true

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, FLOOR, 12, 14.2)
		local bank = math.abs(x)
		h = T.mix(-24, h, T.smooth((bank - CANAL + 1) / 5))
		if bank < 106 and math.abs(z) < 142 then
			return h, M.Cobblestone
		end
		return h, if edge < 28 then M.Sand else M.Grass
	end
end

-- Muros del canal: piedra hasta el fondo y un remate de losas, a tramos algo desiguales.
local function walls(parent: Instance, center: Vector3)
	local pieces, reach = 4, 204
	local long = reach * 2 / pieces
	for _, side in { -1, 1 } do
		for index = 1, pieces do
			local z = -reach + (index - 0.5) * long
			local out = if index % 2 == 0 then 0.8 else 0
			local x = side * (CANAL + 3.5 - out)
			local tone = Tones.Stone:Lerp(Tones.StoneDark, index % 3 * 0.4)
			Build.part(parent, Vector3.new(11, 24, long), at3(center + Vector3.new(x, FLOOR - 12.6, z)), tone, {
				Material = M.Slate,
			})
			Build.part(parent, Vector3.new(12, 0.8, long), at3(center + Vector3.new(x, FLOOR - 0.2, z)), Tones.Slab, {
				Material = M.Slate,
				CastShadow = false,
			})
		end
	end
end

-- La puerta de la ciudad: el puente entre las dos torres, con su letrero por encima de la baranda. Hacia el mar da la
-- bienvenida y hacia dentro se despide.
local function gate(parent: Instance, center: Vector3, name: string)
	local span = 80 - 13
	local from = center + Vector3.new(-span, BRIDGE_Y, BRIDGE_Z)
	local to = center + Vector3.new(span, BRIDGE_Y, BRIDGE_Z)
	Village.bridge(parent, from, to, 14)
	local sign = at3(center + Vector3.new(0, BRIDGE_Y + 5.4, BRIDGE_Z + 7.8)) * A(0, math.pi, 0)
	Village.plaque(parent, sign, 58, 8.4, upper(name), Tones.Maroon, "FAIR WINDS!")
	for _, side in { -1, 1 } do
		local slope = sign * at3(0, 6.6, side * 1.5) * A(side * 0.6, 0, 0)
		Build.part(parent, Vector3.new(63, 0.9, 4), slope, Tones.Roof[1], { Material = M.Slate, CanCollide = false })
		Village.lantern(parent, sign * at3(side * 31.6, 4, 0), 1.4)
	end
	Build.part(parent, Vector3.new(63.6, 1, 1.2), sign * at3(0, 7.8, 0), Tones.Timber, {
		Material = M.Wood,
		CanCollide = false,
	})
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local city = stop.Checkpoint or 1
	local look = CITIES[city] or CITIES[1]
	local place = Layout.new(stop, folder, refs, 8)
	local function at(x: number, y: number, z: number): Vector3
		return place:at(x, y, z)
	end
	-- De cara al canal desde su orilla
	local function facing(side: number): Vector3
		return Vector3.new(-side, 0, 0)
	end
	place:keep(SAFE.X, SAFE.Y, 26)
	place:keep(ANCHOR.X, ANCHOR.Y, 34)
	for _, side in { -1, 1 } do
		for step = 0, 6 do
			place:keep(side * 84, -126 + step * 42, 26)
		end
	end
	for _, spot in SHOPS do
		place:keep(spot.Side * (FRONT + 17), spot.Z, 34)
	end
	for _, house in HOUSES do
		place:keep(house[2], house[3], 24)
	end

	walls(folder, stop.Center)
	place:build(PLAN)
	gate(folder, stop.Center, stop.Name)

	-- Malecón de tablas, donde amarra el barco. En la otra orilla, una rampa para salir del agua
	local pier = at3(at(CANAL - QUAY_WIDTH / 2, QUAY_TOP, stop.PierTo.Y)) * A(0, math.pi, 0)
	Kit.quay(folder, pier, QUAY_WIDTH, 152)
	Kit.stairs(folder, at(-34, -4, 10), at(-CANAL + 2, FLOOR + 0.3, 10), 18)

	for index, spot in SHOPS do
		local shop = ShopConfig.Shops[spot.Id]
		local base = CFrame.lookAlong(at(spot.Side * (FRONT + 17), FLOOR, spot.Z), facing(spot.Side))
		local counter, keeper, roof = Village.shop(folder, base, shop.Name, {
			Wall = Tones.Walls[(index + city) % 5 + 1],
			Paint = spot.Paint,
			Seed = index + city,
			Mirror = index % 2 == 0,
		})
		Kit.emblem(folder, roof, spot.Id, spot.Paint)
		Kit.npc(folder, keeper, shop.Keeper)
		-- Tabla perpendicular en la esquina: se lee al llegar por el canal
		Village.bracket(folder, base * at3(-21, 29, -20.4), shop.Sign, spot.Paint)
		Common.addShop(refs, spot.Id, counter)
	end
	for index, house in HOUSES do
		local side = math.sign(house[2])
		local base = CFrame.lookAlong(place:spot(house[2], house[3]), facing(side))
		local o: Village.HouseOptions = {
			Wall = Tones.Walls[(index + city * 2) % 5 + 1],
			Paint = PAINTS[(index + city) % 4 + 1],
			Seed = index + city * 10,
			Mirror = index % 2 == 0,
		}
		if house[1] == "Tall" then
			Village.tallHouse(folder, base, o)
		else
			Village.lowHouse(folder, base, o)
		end
	end

	-- El ancla dorada, entre las dos tiendas de la izquierda, con su corro de losas y sus guirnaldas
	local plaza = at(ANCHOR.X, FLOOR, ANCHOR.Y)
	Village.paving(folder, plaza, { { 13, 10 }, { 20, 15 } }, place.Rng)
	local stone = { Material = M.Slate } :: Build.Options
	Kit.plate(folder, at3(plaza - UP * 0.6), 9, 2.2, Tones.Slab, stone)
	Kit.plate(folder, at3(plaza + UP * 1.6), 6.4, 1.6, Tones.Stone, stone)
	Kit.anchor(folder, at3(plaza + UP * 3) * A(0, math.pi / 2, 0), 0.72, Tones.Gold)
	local tips: { Vector3 } = {}
	for _, corner in { { -24, -21 }, { -24, 21 }, { 12, 21 }, { 12, -21 } } do
		table.insert(tips, Village.lamp(folder, plaza + Vector3.new(corner[1], 0, corner[2])))
	end
	for index, tip in tips do
		Village.garland(folder, tip - UP, tips[index % 4 + 1] - UP, 3.4, index % 2 == 0)
	end

	-- Farolas a lo largo del canal. Sin nada colgado entre ellas: taparía los letreros de las tiendas
	for _, side in { -1, 1 } do
		for _, z in { -120, -66, -9, 48, 104 } do
			Village.lamp(folder, at(side * 71, FLOOR, z))
		end
	end

	-- La punta norte de la orilla derecha: los puestos y una mesa
	for index, goods in look.Stalls do
		local base = CFrame.lookAlong(at(118, FLOOR, -76 - index * 36 + 36), facing(1))
		Village.stall(folder, base, STALLS[goods], PAINTS[(index + city) % 4 + 1], goods)
		place:keep(118, -76 - index * 36 + 36, 22)
	end
	Village.feast(folder, at3(at(82, FLOOR, -100)) * A(0, 1.4, 0), place.Rng)
	Village.sign(folder, CFrame.lookAlong(at(66, FLOOR, 62), Vector3.new(-1, 0, 0.5)), look.Sign)

	local neighbors = {
		{ Name = "Misty", At = at(80, FLOOR, -72), Look = at(40, FLOOR, -40) },
		{ Name = "Chuy", At = at(46, QUAY_TOP, 88), Look = at(0, QUAY_TOP, 60) },
		{ Name = "Pearl", At = at(-86, FLOOR, 22), Look = plaza },
	}
	for _, info in neighbors do
		Kit.npc(folder, Common.facing(info.At, info.Look), info.Name)
	end
	for index, spot in { at(42, QUAY_TOP, -44), at(52, QUAY_TOP, 60), at(-62, FLOOR, -80) } do
		Kit.gull(folder, at3(spot) * A(0, index * 1.9, 0), 1)
	end

	-- En el agua: el barco de la casa y unas barcas
	Village.ship(folder, at3(at(-47, 4.4, -112)) * A(0, 0.04, 0.02), {
		Paint = PAINTS[city % 4 + 1],
		Name = look.Ship,
		Scale = 0.7,
		Mast = 34,
	})
	for _, boat in { { -52, 66, 0.1 }, { -51, 84, -0.14 }, { 32, 108, 3.2 } } do
		Village.dinghy(folder, at3(at(boat[1], -0.6, boat[2])) * A(0, boat[3], 0), PAINTS[(boat[2] + city) % 4 + 1])
	end
	Village.derrick(folder, CFrame.lookAlong(at(74, FLOOR, -88), facing(1)))

	-- La plataforma donde se aparece si se empieza en este puerto (EmpezarEn, o el salto del panel de pruebas), mirando al barco
	local safe = at(SAFE.X, FLOOR, SAFE.Y)
	local flat = { Material = M.Slate, CastShadow = false } :: Build.Options
	Kit.plate(folder, at3(safe - UP * 0.3), 12, 0.5, Tones.Slab, flat)
	Kit.plate(folder, at3(safe - UP * 0.3), 10, 0.6, Tones.Pane, {
		Material = M.Neon,
		CanCollide = false,
		CastShadow = false,
	})
	Kit.plate(folder, at3(safe - UP * 0.3), 9.3, 0.7, Tones.Stone, flat)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		local spot = safe + Vector3.new(math.cos(angle) * 6, 0.6, math.sin(angle) * 6)
		table.insert(refs.Spawns, CFrame.lookAlong(spot, -Vector3.xAxis))
	end

	place:plant(61, 30, 24, { Palm = 0.44, Tree = 0, Bush = 0.4, Rock = Tones.Stone })
end

return Island
