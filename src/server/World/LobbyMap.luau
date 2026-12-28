--!strict
-- Lobby: explanada de césped con un camino de losas que lleva al muelle techado, donde se arman las
-- tripulaciones; detrás esperan los barcos. A un lado, el campo de tiro; al otro, la tienda y el Circuito
-- del Delfín. Todo es llano: lo que sube son bloques de piedra con césped en la cima.
--
-- Todo son piezas de Kit. Se llega por el sur (+Z) y el mar de los barcos queda al norte (-Z).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local LobbyShopConfig = require(ReplicatedStorage.Shared.Config.LobbyShopConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.Kit)
local T = require(script.Parent.TerrainBuilder)

local C = Build.Colors
local rgb = Color3.fromRGB
local M = Enum.Material
local UP = Vector3.yAxis
local A = CFrame.Angles
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local PLANK = { Material = M.WoodPlanks } :: Build.Options

local CENTER = RouteConfig.LobbyCenter
local RADIUS = RouteConfig.LobbyRadius
local LAWN = 7
-- Muelle techado: centro del piso y medidas.
local DOCK = Vector3.new(0, LAWN + 0.6, -168)
local DOCK_WIDTH, DOCK_DEPTH = 156, 44
local PAD_X, PAD_RADIUS = { -52, 0, 52 }, 13
-- Edificios: la tienda y dos casas al fondo.
local SHOP = Vector3.new(-112, LAWN, 58)
local HOUSES = { Vector3.new(66, LAWN, 128), Vector3.new(-34, LAWN, 146) }

-- Relieve en bloques: centro (x, z), ancho, fondo, y a cuánto sube del césped desde `From`. Los escalones van
-- de 14 en 14: se suben con un doble salto.
local RELIEF = {
	-- Detrás del tablón y del campo de tiro
	{ X = 142, Z = 38, W = 76, D = 44, From = 0, To = 14 },
	{ X = 156, Z = 40, W = 44, D = 30, From = 14, To = 28 },
	{ X = 150, Z = 104, W = 64, D = 88, From = 0, To = 28 },
	{ X = 160, Z = 116, W = 36, D = 52, From = 28, To = 42 },
	{ X = 108, Z = 92, W = 20, D = 26, From = 0, To = 14 },
	{ X = 193, Z = -46, W = 18, D = 100, From = 0, To = 20 },
	-- Detrás de la llegada y de la tienda
	{ X = 24, Z = 196, W = 72, D = 30, From = 0, To = 14 },
	{ X = 36, Z = 202, W = 34, D = 20, From = 14, To = 28 },
	{ X = -112, Z = 156, W = 84, D = 56, From = 0, To = 14 },
	{ X = -122, Z = 162, W = 54, D = 38, From = 14, To = 28 },
	{ X = -134, Z = 166, W = 26, D = 26, From = 28, To = 42 },
	{ X = -180, Z = 74, W = 34, D = 62, From = 0, To = 14 },
	-- Piedras sueltas en la orilla de los barcos
	{ X = 122, Z = -122, W = 34, D = 26, From = 0, To = 7 },
	{ X = 126, Z = -124, W = 18, D = 16, From = 7, To = 14 },
}

export type Pad = { Id: number, Position: Vector3, Radius: number, Ring: { Part }, Sign: TextLabel }
export type Refs = {
	Spawns: { CFrame },
	Pads: { Pad },
	Pedestals: { { Weapon: string, Part: Part } },
	Dummies: { Vector3 },
	Race: { Start: Vector3, Finish: Vector3, Board: TextLabel },
}

local LobbyMap = {}

local function height(x: number, z: number): (number, Enum.Material)
	local h, edge = T.coast(x, z, RADIUS, LAWN, 16, 3.3)
	h = T.mix(h, LAWN, T.disc(x, z, 0, -20, 128, 168))
	-- La orilla de los barcos es recta y baja rápido hacia el agua.
	h = T.mix(h, -24, T.smooth((-152 - z) / 34))
	return h, if edge < 30 or z < -140 then M.Sand else M.Grass
end

local function at(x: number, y: number, z: number): Vector3
	return CENTER + Vector3.new(x, y, z)
end

local function ground(x: number, z: number): Vector3
	return Build.onGround(CENTER.X + x, CENTER.Z + z)
end

local function relief(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Relieve"
	folder.Parent = parent
	for index, block in RELIEF do
		-- Los de abajo empiezan bien hondos: alguno asoma por la costa.
		local foot = if block.From == 0 then LAWN - 10 else LAWN + block.From
		Kit.block(
			folder,
			CFrame.new(at(block.X, foot, block.Z)),
			Vector3.new(block.W, LAWN + block.To - foot, block.D),
			index % 3 * 0.22
		)
	end
	Build.solidGround(folder)
end

-- Muelle techado ------------------------------------------------------------------------------------

local function dock(parent: Instance): { Pad }
	local floor = CFrame.new(CENTER + DOCK)
	Kit.pavilion(parent, floor, DOCK_WIDTH, DOCK_DEPTH)
	-- Cartel colgado del alero, de cara a la explanada
	Kit.hangingSign(
		parent,
		floor * CFrame.new(0, 22, DOCK_DEPTH / 2 + 3) * A(0, math.pi, 0),
		46,
		6.4,
		1.6,
		"ELIGE TU TRIPULACIÓN"
	)

	local pads: { Pad } = {}
	local colors = { C.Red, C.Yellow, C.Teal }
	for index = 1, GameConfig.CrewPads do
		local x, color = PAD_X[index], colors[index]
		local center = CENTER + DOCK + Vector3.new(x, 0, 1)
		local ring = Kit.plate(parent, CFrame.new(center - UP * 0.1), PAD_RADIUS, 0.3, color:Lerp(C.Panel, 0.4), {
			Name = "Aro",
			Material = M.Neon,
			Transparency = 0.45,
			CanCollide = false,
			CastShadow = false,
		})
		Kit.plate(parent, CFrame.new(center), PAD_RADIUS - 0.9, 0.32, C.WoodLight, {
			Material = M.WoodPlanks,
			CanCollide = false,
			CastShadow = false,
		})
		-- Cartel con el estado de la tripulación, colgado del techo; detrás, su barco
		local sign = Kit.hangingSign(
			parent,
			CFrame.new(center + Vector3.new(0, 22, -DOCK_DEPTH / 2 + 3)) * A(0, math.pi, 0),
			30,
			8,
			5.5,
			"TRIPULACIÓN " .. index
		)
		Kit.barge(parent, CFrame.new(at(x, 0, -264)), 1, color)
		table.insert(pads, { Id = index, Position = center, Radius = PAD_RADIUS, Ring = ring, Sign = sign })
	end
	Kit.anchor(parent, CFrame.new(ground(94, -132)) * A(0, 0.5, 0), 0.8, C.Yellow)
	return pads
end

-- Explanada -----------------------------------------------------------------------------------------

local function lawn(parent: Instance)
	local rng = Random.new(4)
	local path = { at(0, LAWN, 78), at(9, LAWN, 8), at(-7, LAWN, -66), at(0, LAWN, -140) }
	for index = 2, #path do
		Kit.stones(parent, path[index - 1], path[index], rng)
	end
	for index = 0, 4 do
		Kit.lamp(parent, at(if index % 2 == 0 then -22 else 24, LAWN, 20 - index * 36))
	end
	Kit.arch(parent, CFrame.new(at(0, LAWN, 44)) * A(0, math.pi, 0), 48, "THE ULTIMATE VOYAGER", "¡BUEN VIAJE!")
	-- La capitana de la explanada
	local duck = at(-60, LAWN, -44)
	Kit.duck(parent, CFrame.lookAt(duck, at(0, LAWN, 60)), 0.85)
end

-- La tienda es un edificio en el que se entra. En la calle se exhiben las dos armas más vistosas, y desde
-- cualquiera de los tres sitios se abre.
local function shop(parent: Instance)
	local _, counter, keeper =
		Kit.shop(parent, CFrame.lookAlong(CENTER + SHOP, Vector3.xAxis), "TIENDA DEL LOBBY", C.Teal)
	Kit.npc(parent, keeper, LobbyShopConfig.Keeper)
	Build.prompt(counter, "Ver", "Tienda", 15).Name = "AbrirTiendaLobby"
	for index, id in LobbyShopConfig.Showcase do
		local name = WeaponConfig.Weapons[id].Name
		local base = CFrame.new(at(-74, LAWN, 32 - (index - 1) * 14))
		Kit.plate(parent, base * CFrame.new(0, -0.4, 0), 4.6, 1.4, C.Slab, { Material = M.Slate })
		Build.post(parent, 4.6, 4, base, C.Stone, { Material = M.Slate })
		local top = Build.part(parent, Vector3.new(5.6, 0.6, 5.6), base * CFrame.new(0, 4.3, 0), C.WoodDark, TIMBER)
		top.Name = "Pedestal_" .. id
		top:SetAttribute("Weapon", id)
		top:SetAttribute("Show", 2) -- de pie y al doble de su tamaño
		Build.billboard(top, name, UDim2.new(4, 60, 0.8, 12), Vector3.new(0, 18, 0), 90)
		Build.prompt(top, "Ver", name, 11).Name = "AbrirTiendaLobby"
	end
end

-- Campo de tiro -------------------------------------------------------------------------------------

local function shootingRange(parent: Instance): ({ { Weapon: string, Part: Part } }, { Vector3 })
	local z0 = -46
	Build.part(parent, Vector3.new(80, 1, 24), CFrame.new(at(96, LAWN, z0)) * A(0, math.pi / 2, 0), C.WoodLight, PLANK)
	Build.part(parent, Vector3.new(1.2, 0.8, 80), CFrame.new(at(108.6, LAWN + 3.6, z0)), C.WoodDark, TRIM)
	for index = 0, 5 do
		Build.post(parent, 1.2, 4, CFrame.new(at(108.6, LAWN, z0 - 39 + index * 15.6)), C.WoodDark, TRIM)
	end
	for _, z in { -42, 42 } do
		Build.post(parent, 1.8, 29, CFrame.new(at(82, LAWN - 1, z0 + z)), C.WoodDark, TIMBER)
	end
	Build.part(parent, Vector3.new(2.2, 1.8, 92), CFrame.new(at(82, LAWN + 26.6, z0)), C.WoodDark, TIMBER)
	local hook = CFrame.lookAlong(at(82, LAWN + 25.7, z0), -Vector3.xAxis)
	local _, board = Kit.hangingSign(parent, hook, 52, 7, 1.6, "CAMPO DE TIRO")
	Build.label(board, Enum.NormalId.Back, "¡PRUÉBALAS TODAS!", C.White)

	local pedestals: { { Weapon: string, Part: Part } } = {}
	for _, id in WeaponConfig.Order do
		-- Dos filas al tresbolillo: la de delante deja sitio para tirar.
		local def = WeaponConfig.Weapons[id]
		if def.Prize then
			continue
		end
		local index = #pedestals
		local row, column = index // 6, index % 6
		local spot = at(100 - row * 11, LAWN + 0.5, z0 - 36 + column * 13 + row * 6.5)
		Build.post(parent, 3.6, 2.6, CFrame.new(spot), C.Stone, { Material = M.Slate })
		local top = Build.part(
			parent,
			Vector3.new(4.4, 0.5, 4.4),
			CFrame.new(spot + UP * 2.85),
			Build.Festive[index % #Build.Festive + 1],
			{ Material = M.WoodPlanks }
		)
		top.Name = "Pedestal_" .. id
		top:SetAttribute("Weapon", id)
		Build.billboard(
			top,
			`{def.Name}\n<font color="#D8BE84">{def.Class}</font>`,
			UDim2.new(3.4, 40, 1.05, 12),
			Vector3.new(0, 8.4 - row * 2.6, 0), -- los de atrás, más altos: no se pisan
			34
		)
		local prompt = Build.prompt(top, "Equipar", def.Name, 9)
		prompt.Name = "EquiparArma"
		table.insert(pedestals, { Weapon = id, Part = top })
	end
	local dummies: { Vector3 } = {}
	for _, spot in
		{ { 128, -22 }, { 128, 0 }, { 128, 22 }, { 146, -32 }, { 146, 32 }, { 156, -11 }, { 156, 11 }, { 172, 0 } }
	do
		table.insert(dummies, ground(spot[1], z0 + spot[2]))
	end
	return pedestals, dummies
end

-- Circuito del Delfín -------------------------------------------------------------------------------

local function platform(parent: Instance, spot: Vector3, size: number, color: Color3)
	Build.part(parent, Vector3.new(size, 1.4, size), CFrame.new(spot - UP * 0.7), color, PLANK)
	Build.part(parent, Vector3.new(size + 1, 1.2, size + 1), CFrame.new(spot - UP * 1.9), C.WoodDark, TRIM)
	local low = CENTER.Y - 26
	Build.post(parent, 2.4, spot.Y - 2.4 - low, CFrame.new(spot.X, low, spot.Z), C.WoodDark, {
		Material = M.Wood,
		CastShadow = false,
	})
end

local function race(parent: Instance): { Start: Vector3, Finish: Vector3, Board: TextLabel }
	local colors = Build.Festive
	local start, finish = at(-98, 9, 2), at(-116, 10, -128)
	platform(parent, start, 18, C.Yellow)
	Kit.arch(parent, CFrame.new(start - UP * 1) * A(0, math.pi / 2, 0), 20, "SALIDA", "SALIDA")
	local steps = {
		{ At = at(-122, 12, 0), Size = 12 },
		{ At = at(-142, 16, -8), Size = 12 },
		{ At = at(-168, 22, -18), Size = 12 }, -- doble salto
		{ At = at(-208, 22, -30), Size = 15 }, -- dash
	}
	for index, step in steps do
		platform(parent, step.At, step.Size, colors[index])
	end
	-- Hongo hacia la torre
	local tower = at(-210, 54, -64)
	Kit.mushroom(parent, at(-210, 22, -31), 5, C.Red, tower)
	platform(parent, tower, 17, C.Purple)
	-- Tobogán: aquí se luce deslizarse
	local top, bottom = at(-207, 54, -73), at(-162, 14, -138)
	local length = (bottom - top).Magnitude
	local ramp = CFrame.lookAt(top, bottom) * CFrame.new(0, -0.6, -length / 2)
	Build.part(parent, Vector3.new(14, 1.2, length), ramp, C.Blue, { Material = M.Metal })
	for _, side in { -1, 1 } do
		Build.part(parent, Vector3.new(1.2, 2.8, length), ramp * CFrame.new(side * 7.4, 1, 0), C.WoodDark, TIMBER)
	end
	platform(parent, at(-157, 14, -147), 18, C.Teal)
	platform(parent, finish, 19, C.Yellow)
	Kit.arch(parent, CFrame.new(finish - UP * 1) * A(0, -math.pi / 4, 0), 22, "META", "META")

	-- Tablón gigante con los mejores tiempos, y dos curiosas que lo leen
	local frame = CFrame.lookAt(at(70, LAWN, 20), at(0, LAWN, 92))
	local board = Kit.board(parent, frame, 48, 27)
	Kit.gull(parent, frame * CFrame.new(-38, 0, -8) * A(0, -0.7, 0), 3.6)
	Kit.gull(parent, frame * CFrame.new(36, 0, -4) * A(0, 0.5, 0), 3)
	return { Start = start, Finish = finish, Board = board }
end

local function scenery(parent: Instance)
	for index, yaw in { 0.55, -0.2 } do
		local house = HOUSES[index]
		Kit.house(parent, CFrame.new(CENTER + house) * A(0, yaw, 0), {
			Wall = ({ C.Cream, rgb(186, 188, 184) })[index],
			Accent = Build.Festive[index * 3],
			Floors = 3 - index,
		})
	end
	local rng = Random.new(77)
	for _, tree in
		{ { 168, 28, 34 }, { 164, 42, 128 }, { 40, 28, 204 }, { -138, 42, 170 }, { -98, 14, 138 }, { 128, 14, -126 } }
	do
		Kit.deadTree(parent, at(tree[1], LAWN + tree[2], tree[3]), rng, rng:NextNumber(1.05, 1.4))
	end
	local avoid: { Kit.Zone } = {
		{ X = 0, Z = 92, R = 44 },
		{ X = 0, Z = -168, R = 104 },
		{ X = -60, Z = -44, R = 26 },
		{ X = -104, Z = 58, R = 48 },
		{ X = 70, Z = 20, R = 44 },
		{ X = 66, Z = 128, R = 34 },
		{ X = -34, Z = 146, R = 34 },
		{ X = 94, Z = -132, R = 16 },
	}
	for step = 0, 5 do
		table.insert(avoid, { X = 0, Z = 80 - step * 36, R = 36 }) -- camino
		table.insert(avoid, { X = 92 + step * 19, Z = -46, R = 54 }) -- campo de tiro
		table.insert(avoid, { X = -98 - step * 22, Z = 2 - step * 7, R = 24 }) -- circuito
		table.insert(avoid, { X = -207 + step * 14, Z = -64 - step * 14, R = 26 })
	end
	Kit.scatter(CENTER, RADIUS - 14, 412, 38, 20, avoid, function(spot, r)
		local roll = r:NextNumber()
		if spot.Y < 4.6 or roll < 0.46 then
			Kit.palm(parent, spot, r)
		elseif roll < 0.86 then
			Kit.bush(parent, spot, r)
		else
			Kit.rock(parent, spot, r, r:NextNumber(6, 10))
		end
	end)
end

function LobbyMap.build(map: Instance): Refs
	T.island(CENTER, RADIUS + 40, 34, height)
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = map

	relief(folder)
	local pads = dock(folder)
	lawn(folder)
	shop(folder)
	local pedestals, dummies = shootingRange(folder)
	local circuit = race(folder)
	scenery(folder)

	local spawns: { CFrame } = {}
	for index = 0, 9 do
		table.insert(spawns, CFrame.new(at((index % 5 - 2) * 8, LAWN, 84 + math.floor(index / 5) * 8)))
	end
	return { Spawns = spawns, Pads = pads, Pedestals = pedestals, Dummies = dummies, Race = circuit }
end

return LobbyMap
