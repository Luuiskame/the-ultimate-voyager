--!strict
-- Puerto Alegre, la primera ciudad segura, partida en dos por un canal: el barco entra por el sur, por debajo
-- del puente, y amarra dentro. En la orilla derecha, el muelle, el PUNTO SEGURO y lo del barco; en la
-- izquierda, las armas, los chalecos y el ancla dorada.
--
-- Vale de molde para las demás ciudades: canal, malecón, tiendas de frente al agua y, detrás, terrazas de
-- bloques con casas. Puerto 2 sale de aquí tal cual: lo que se cambie se cambia en las dos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local upper = require(ReplicatedStorage.Shared.Upper)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop

local C = Build.Colors
local rgb = Color3.fromRGB
local M = Enum.Material
local UP = Vector3.yAxis

local FLOOR = 5 -- a un paso del malecón
local CANAL = 60 -- media anchura: caben el barco, el malecón y sitio para maniobrar
local QUAY_TOP, QUAY_WIDTH = 3.9, 22
local FRONT = 104 -- fachadas, a esta distancia del centro del canal
-- El puente: por debajo pasa la chimenea del barco (27 studs sobre el agua).
local BRIDGE_Y, BRIDGE_Z = 33, 199
local SAFE = Vector2.new(84, 20)
local ANCHOR = Vector2.new(-108, 10)

-- Tiendas: orilla (1 = derecha) y posición a lo largo del canal
local SHOPS = {
	{ Id = "gasolinera", Side = 1, Z = 76 },
	{ Id = "enfermeria", Side = 1, Z = 20 },
	{ Id = "astillero", Side = 1, Z = -36 },
	{ Id = "armeria", Side = -1, Z = 58 },
	{ Id = "blindajes", Side = -1, Z = -38 },
}
-- Terrazas de bloques: centro (x, z), ancho, fondo y altura de la cima
local TERRACES = {
	{ 196, 4, 64, 124, 19 },
	{ 200, -84, 56, 52, 33 },
	{ 180, 92, 48, 44, 26 },
	{ -196, 14, 64, 104, 19 },
	{ -188, -74, 60, 60, 33 },
	{ -178, 92, 48, 44, 26 },
	{ 116, -146, 40, 30, 14 },
	{ -120, -150, 44, 28, 19 },
}
local HOUSES = {
	{ X = 190, Z = -26, Floors = 2 },
	{ X = 190, Z = 34, Floors = 1 },
	{ X = -190, Z = -8, Floors = 1 },
	{ X = -190, Z = 40, Floors = 2 },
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

-- Muros del canal: piedra hasta el fondo y un remate claro, a tramos algo desiguales.
local function walls(parent: Instance, center: Vector3)
	local pieces, reach = 4, 204
	local long = reach * 2 / pieces
	for _, side in { -1, 1 } do
		for index = 1, pieces do
			local z = -reach + (index - 0.5) * long
			local out = if index % 2 == 0 then 0.8 else 0
			Build.part(
				parent,
				Vector3.new(11, 24, long),
				CFrame.new(center + Vector3.new(side * (CANAL + 3.5 - out), FLOOR - 12.6, z)),
				C.Stone:Lerp(C.StoneDark, index % 3 * 0.3),
				{ Material = M.Slate }
			)
			Build.part(
				parent,
				Vector3.new(12, 0.8, long),
				CFrame.new(center + Vector3.new(side * (CANAL + 3.5 - out), FLOOR - 0.2, z)),
				C.Slab,
				{ Material = M.Slate, CastShadow = false }
			)
		end
	end
end

-- Dos torres de bloques unidas por un puente: la puerta de la ciudad. Se sube por el lado de tierra.
local function gate(parent: Instance, relief: Instance, center: Vector3, name: string)
	for _, side in { -1, 1 } do
		local x = side * 80
		local function at(y: number, z: number): Vector3
			return center + Vector3.new(x, y, z)
		end
		Kit.block(relief, CFrame.new(at(-6, 166)), Vector3.new(26, 25, 40), 0.2)
		Kit.block(relief, CFrame.new(at(-6, BRIDGE_Z)), Vector3.new(26, BRIDGE_Y + 6, 27), 0.45)
		Kit.stairs(parent, at(FLOOR, 116), at(19, 146), 16)
		Kit.stairs(parent, at(19, 157), at(BRIDGE_Y, 186), 14)
		Kit.lamp(parent, at(BRIDGE_Y, BRIDGE_Z + 8) + Vector3.new(side * 7, 0, 0))
	end
	local span = 80 - 13
	local from = center + Vector3.new(-span, BRIDGE_Y, BRIDGE_Z)
	local to = center + Vector3.new(span, BRIDGE_Y, BRIDGE_Z)
	Kit.bridge(parent, from, to, 14)
	-- El cartel, por encima de la baranda: hacia el mar da la bienvenida y hacia dentro se despide
	local sign = CFrame.new(center + Vector3.new(0, BRIDGE_Y + 5, BRIDGE_Z + 7.6)) * CFrame.Angles(0, math.pi, 0)
	Build.part(parent, Vector3.new(62, 11, 0.9), sign, C.Wood, { Material = M.Wood, CanCollide = false })
	local panel = Build.part(parent, Vector3.new(60, 9, 1.3), sign, C.Panel, { CanCollide = false })
	Build.label(panel, Enum.NormalId.Front, upper(name), C.White)
	Build.label(panel, Enum.NormalId.Back, "¡BUEN VIAJE!", C.White)
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local center = stop.Center
	local function at(x: number, y: number, z: number): Vector3
		return center + Vector3.new(x, y, z)
	end
	-- De cara al canal desde su orilla
	local function facing(side: number): Vector3
		return Vector3.new(-side, 0, 0)
	end
	local avoid: { Kit.Zone } = { { X = SAFE.X, Z = SAFE.Y, R = 26 }, { X = ANCHOR.X, Z = ANCHOR.Y, R = 30 } }
	local function keep(x: number, z: number, radius: number)
		table.insert(avoid, { X = x, Z = z, R = radius })
	end

	local relief = Instance.new("Folder")
	relief.Name = "Relieve"
	relief.Parent = folder
	for index, block in TERRACES do
		-- Desde bajo el agua: algunos asoman por la costa.
		Kit.block(
			relief,
			CFrame.new(at(block[1], -6, block[2])),
			Vector3.new(block[3], block[5] + 6, block[4]),
			index % 3 * 0.2
		)
	end
	walls(folder, center)
	gate(folder, relief, center, stop.Name)
	Build.solidGround(relief)

	-- Malecón de tablas, donde amarra el barco. En la otra orilla, una rampa para salir del agua
	local pier = CFrame.new(at(CANAL - QUAY_WIDTH / 2, QUAY_TOP, stop.PierTo.Y)) * CFrame.Angles(0, math.pi, 0)
	Kit.quay(folder, pier, QUAY_WIDTH, 152)
	Kit.stairs(folder, at(-34, -4, 10), at(-CANAL + 2, FLOOR + 0.3, 10), 18)

	for _, place in SHOPS do
		local shop = ShopConfig.Shops[place.Id]
		local base = CFrame.lookAlong(at(place.Side * (FRONT + 17), FLOOR, place.Z), facing(place.Side))
		local _, counter, keeper, roof = Kit.shop(folder, base, shop.Name, shop.Color)
		Kit.emblem(folder, roof, place.Id, shop.Color)
		Kit.npc(folder, keeper, shop.Keeper)
		-- Cartel perpendicular en la esquina: se lee al llegar por el canal
		Kit.bracketSign(folder, base * CFrame.new(-20, 28, -17.6), string.match(shop.Name, "^%S+") or "", shop.Color)
		Common.addShop(refs, place.Id, counter)
		keep(place.Side * (FRONT + 17), place.Z, 34)
	end

	-- El ancla dorada, entre las dos tiendas de la izquierda
	local plaza = at(ANCHOR.X, FLOOR, ANCHOR.Y)
	Kit.plate(folder, CFrame.new(plaza - UP * 0.6), 13, 1.8, C.Slab, { Material = M.Slate })
	Kit.plate(folder, CFrame.new(plaza + UP * 1.2), 9, 1.6, C.Stone, { Material = M.Slate })
	Kit.anchor(folder, CFrame.new(plaza + UP * 2.8) * CFrame.Angles(0, math.pi / 2, 0), 0.8, C.Yellow)

	for index, house in HOUSES do
		local side = math.sign(house.X)
		Kit.house(folder, CFrame.lookAlong(at(house.X, 19, house.Z), facing(side)), {
			Wall = Common.Walls[index % #Common.Walls + 1],
			Accent = Build.Festive[index * 2],
			Floors = house.Floors,
		})
		keep(house.X, house.Z, 34)
	end

	-- Farolas a lo largo del canal. Sin nada colgado entre ellas: taparía los letreros de las tiendas
	for _, side in { -1, 1 } do
		for _, z in { -120, -66, -9, 48, 104 } do
			Kit.lamp(folder, at(side * 71, FLOOR, z))
		end
		for step = 0, 6 do
			keep(side * 84, -126 + step * 42, 26)
		end
		keep(side * 80, 166, 34)
		keep(side * 80, 204, 30)
	end

	local neighbors = {
		{ Name = "Nube", At = at(80, FLOOR, -72), Look = at(40, FLOOR, -40) },
		{ Name = "Chuy", At = at(46, QUAY_TOP, 88), Look = at(0, QUAY_TOP, 60) },
		{ Name = "Perla", At = at(-86, FLOOR, 22), Look = plaza },
	}
	for _, info in neighbors do
		Kit.npc(folder, Common.facing(info.At, info.Look), info.Name)
	end
	for index, spot in { at(42, QUAY_TOP, -44), at(52, QUAY_TOP, 60), at(-62, FLOOR, -80) } do
		Kit.gull(folder, CFrame.new(spot) * CFrame.Angles(0, index * 1.9, 0), 1)
	end
	Kit.barge(folder, CFrame.new(at(-42, 1, -112)) * CFrame.Angles(0, 0.12, 0), 0.42, C.Maroon)

	-- Punto seguro: aquí se vuelve si todo sale mal. Se aparece mirando al barco
	local safe = at(SAFE.X, FLOOR, SAFE.Y)
	local stone = { Material = M.Slate, CastShadow = false } :: Build.Options
	Kit.plate(folder, CFrame.new(safe - UP * 0.3), 12, 0.5, C.Slab, stone)
	Kit.plate(folder, CFrame.new(safe - UP * 0.3), 10, 0.6, rgb(40, 82, 86), {
		Material = M.Neon,
		CanCollide = false,
		CastShadow = false,
	})
	local pads = Kit.plate(folder, CFrame.new(safe - UP * 0.3), 9.3, 0.7, C.Stone, stone)
	Build.billboard(pads[1], "PUNTO SEGURO", UDim2.fromOffset(190, 40), Vector3.new(0, 9, 0), 140)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		local place = safe + Vector3.new(math.cos(angle) * 6, 0.6, math.sin(angle) * 6)
		table.insert(refs.Spawns, CFrame.lookAlong(place, -Vector3.xAxis))
	end

	local rng = Random.new(8)
	for _, spot in { at(212, 33, -98), at(-200, 33, -88), at(188, 26, 100), at(-186, 26, 84), at(122, 14, -150) } do
		Kit.deadTree(folder, spot, rng, 1.3)
	end
	Common.plant(stop, folder, 61, 30, 24, Common.busy(stop, avoid), { Palm = 0.44, Tree = 0, Bush = 0.4 })
end

return Island
