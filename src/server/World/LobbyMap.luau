--!strict
-- Lobby: una explanada de césped, despejada a propósito. Se aparece en un mirador, y lo primero que se ve es quién ha
-- pasado el juego más veces: encima del arco, las estatuas de las tres personas que van por delante; a la derecha, la
-- tabla de las diez primeras; y a la izquierda, el Salón de la Fama. Por debajo del arco pasa el camino que lleva al
-- muelle techado, donde se arman las tripulaciones, con los barcos detrás. El campo de tiro queda a la derecha, y la
-- tienda y el Circuito del Delfín, a la izquierda. Todo es llano: lo que sube son bloques de piedra con césped encima.
--
-- Todo son piezas de Kit. Se llega por el sur (+Z) y el mar de los barcos queda al norte (-Z).
-- Los tableros y las estatuas solo llevan la etiqueta "Fama": lo que enseñan lo pone el cliente (client/View/HallView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local LobbyShopConfig = require(ReplicatedStorage.Shared.Config.LobbyShopConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.Kit)
local T = require(script.Parent.TerrainBuilder)

local C = Build.Colors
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
-- Edificios: la tienda y una casa al fondo.
local SHOP = Vector3.new(-112, LAWN, 58)
local HOUSE = Vector3.new(80, LAWN, 130)
-- Los monumentos: a qué altura del camino están, a cuánto de él queda el centro de cada tablero y cuánto se giran hacia
-- quien llega.
local HALL_Z, HALL_X, HALL_TURN = 12, 45, 0.12
-- Se aparece en un mirador, del que se baja por una rampa: desde ahí arriba, los monumentos quedan en mitad de la
-- pantalla. A ras de suelo saldrían pegados al borde de arriba, y en un teléfono los taparían la barra de vida y las armas.
local TERRACE = { X = 0, Z = 90, W = 72, D = 56, From = 0, To = 20 }
local RAMP = Vector3.new(26, TERRACE.To, 36)

-- Relieve en bloques: centro (x, z), ancho, fondo, y a cuánto sube del césped desde `From`. Los escalones van
-- de 14 en 14: se suben con un doble salto.
local RELIEF = {
	TERRACE,
	-- A la derecha, por detrás de la tabla y del campo de tiro
	{ X = 150, Z = 38, W = 76, D = 44, From = 0, To = 14 },
	{ X = 158, Z = 104, W = 64, D = 88, From = 0, To = 28 },
	{ X = 193, Z = -46, W = 18, D = 100, From = 0, To = 20 },
	-- Por detrás de la llegada
	{ X = 14, Z = 196, W = 96, D = 30, From = 0, To = 14 },
	{ X = -112, Z = 156, W = 84, D = 56, From = 0, To = 14 },
	{ X = -122, Z = 162, W = 54, D = 38, From = 14, To = 28 },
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
	return pads
end

-- Explanada -----------------------------------------------------------------------------------------

local function lawn(parent: Instance)
	-- La rampa del mirador llega hasta el arco, y de ahí sale el camino.
	local edge = TERRACE.Z - TERRACE.D / 2
	Build.part(parent, RAMP, CFrame.new(at(0, LAWN + RAMP.Y / 2, edge - RAMP.Z / 2)), C.Slab, {
		Material = M.Slate,
		Shape = Enum.PartType.Wedge,
	})
	local rng = Random.new(4)
	local path = { at(2, LAWN, HALL_Z), at(-6, LAWN, -66), at(0, LAWN, -140) }
	for index = 2, #path do
		Kit.stones(parent, path[index - 1], path[index], rng)
	end
	for _, z in { -36, -104 } do
		for _, side in { -1, 1 } do
			Kit.lamp(parent, at(side * 25, LAWN, z))
		end
	end
end

-- Los que más han ganado ------------------------------------------------------------------------------

-- Para el cliente: aquí va un tablero ("Top" o "First") o la estatua de un puesto (1, 2 o 3).
local function fame(part: BasePart, what: string, place: number?)
	part:SetAttribute("Fama", what)
	part:SetAttribute("Place", place)
	part:AddTag("Fama")
end

-- Arco de piedra sobre el camino, con los nombres en el dintel y, encima, los tres pedestales: el del primer puesto, en
-- medio y más alto (8 piezas).
local function arch(parent: Instance)
	local model = Build.model(parent, "Arco")
	local base = CFrame.new(at(0, LAWN, HALL_Z)) * A(0, math.pi, 0)
	local stone = { Material = M.Slate } :: Build.Options
	for _, side in { -1, 1 } do
		local foot = base * CFrame.new(side * 17.7, -1, 0)
		Build.post(model, 5.6, 27.5, foot, C.Stone, stone)
		Build.part(model, Vector3.new(7, 2.6, 7), foot * CFrame.new(0, 2, 0), C.StoneDark, stone)
	end
	local lintel = Build.part(model, Vector3.new(42, 5, 6.6), base * CFrame.new(0, 29, 0), C.StoneDark, stone)
	Build.label(lintel, Enum.NormalId.Back, "THE ULTIMATE VOYAGER", C.White)
	fame(lintel, "Names")
	for place, spot in { { 0, 3.6 }, { 13.8, 2.2 }, { -13.8, 1.4 } } do
		local size = Vector3.new(9, spot[2], 5.4)
		local top = base * CFrame.new(spot[1], 31.5 + size.Y / 2, 0)
		fame(Build.part(model, size, top, C.Stone, stone), "Statue", place)
	end
end

-- La tabla de las diez personas con más victorias: un tablón granate con bombillas.
local function ranking(parent: Instance)
	local base = CFrame.new(at(HALL_X, LAWN, HALL_Z)) * A(0, math.pi - HALL_TURN, 0)
	local paper, plate = Kit.board(parent, base, 40, 25.5, 3, true)
	fame(paper, "Top")
	fame(plate :: Part, "Title")
	-- Por detrás, el título en grande: es lo que se ve desde el muelle, mientras se espera a la tripulación.
	local back = base * CFrame.new(0, 23, 1.9) * A(0, math.pi, 0)
	fame(
		Build.part(parent, Vector3.new(38, 8, 0.6), back, C.Panel, { CanCollide = false, CastShadow = false }),
		"Title"
	)
end

-- El Salón de la Fama: la fachada de un templo, con los retratos en la pared (12 piezas).
local function hall(parent: Instance)
	local model = Build.model(parent, "SalonDeLaFama")
	local base = CFrame.new(at(-HALL_X, LAWN, HALL_Z)) * A(0, math.pi + HALL_TURN, 0)
	local slate = { Material = M.Slate } :: Build.Options
	local marble = { Material = M.Limestone } :: Build.Options
	Build.part(model, Vector3.new(44, 2.6, 15), base * CFrame.new(0, 0.3, 0), C.StoneDark, slate)
	Build.part(model, Vector3.new(41, 1.4, 12), base * CFrame.new(0, 2.3, 0), C.Stone, slate)
	fame(Build.part(model, Vector3.new(34, 24, 1.6), base * CFrame.new(0, 15, 1), C.Panel, slate), "First")
	for _, side in { -1, 1 } do
		local foot = base * CFrame.new(side * 18.3, 3, -1)
		Build.post(model, 3, 24, foot, C.Cream, marble)
		for _, y in { 0.7, 23.3 } do
			Build.part(model, Vector3.new(4.4, 1.4, 4.4), foot * CFrame.new(0, y, 0), C.Cream, marble)
		end
		-- Media cubierta: la parte alta, hacia el centro
		Build.part(
			model,
			Vector3.new(7, 5, 21.5),
			base * CFrame.new(side * 10.75, 34, 0) * A(0, -side * math.pi / 2, 0),
			C.Roof,
			{ Material = M.Slate, Shape = Enum.PartType.Wedge }
		)
	end
	local lintel = Build.part(model, Vector3.new(42, 4.5, 8), base * CFrame.new(0, 29.25, 0), C.Cream, marble)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		Build.label(lintel, face, "SALÓN DE LA FAMA", C.Maroon)
	end
end

-- La tienda es un edificio en el que se entra. A los lados de su puerta se exhiben las dos armas más vistosas, y
-- desde cualquiera de los tres sitios se abre.
local function shop(parent: Instance)
	local _, counter, keeper =
		Kit.shop(parent, CFrame.lookAlong(CENTER + SHOP, Vector3.xAxis), "TIENDA DEL LOBBY", C.Teal)
	Kit.npc(parent, keeper, LobbyShopConfig.Keeper)
	Build.prompt(counter, "Ver", "Tienda", 15).Name = "AbrirTiendaLobby"
	for index, id in LobbyShopConfig.Showcase do
		local name = WeaponConfig.Weapons[id].Name
		local base = CFrame.new(at(-84, LAWN, 78 - (index - 1) * 40)) -- a los lados de la entrada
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

	-- Los mejores tiempos, junto a la salida
	local frame = CFrame.lookAt(at(-84, LAWN, -20), at(-62, LAWN, 12))
	local board = Build.label(Kit.board(parent, frame, 24, 13, 4), Enum.NormalId.Front, "", C.Panel)
	return { Start = start, Finish = finish, Board = board }
end

-- Lo justo para que no parezca un campo vacío: una casa y unas pocas palmeras y matas, siempre por los bordes.
local function scenery(parent: Instance)
	Kit.house(parent, CFrame.new(CENTER + HOUSE) * A(0, 0.55, 0), { Wall = C.Cream, Accent = Build.Festive[3] })
	local rng = Random.new(77)
	for _, palm in
		{ { -66, -62, 1.1 }, { 58, -104, 1 }, { 104, 58, 1.2 }, { -88, 118, 1.15 }, { -30, 158, 1.2 }, { -190, 40, 1 } }
	do
		Kit.palm(parent, ground(palm[1], palm[2]), rng, palm[3])
	end
	for _, bush in { { -70, -56 }, { 64, -98 }, { 98, 50 }, { -80, 122 }, { 40, 172 }, { -38, 152 } } do
		Kit.bush(parent, ground(bush[1], bush[2]), rng)
	end
end

function LobbyMap.build(map: Instance): Refs
	T.island(CENTER, RADIUS + 40, 34, height)
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = map

	relief(folder)
	local pads = dock(folder)
	lawn(folder)
	arch(folder)
	ranking(folder)
	hall(folder)
	shop(folder)
	local pedestals, dummies = shootingRange(folder)
	local circuit = race(folder)
	scenery(folder)

	local spawns: { CFrame } = {}
	local floor = LAWN + TERRACE.To
	for row = 0, 1 do
		for _, x in { 0, -5, 5, -10, 10 } do -- los primeros en llegar, en el centro
			-- Casi al borde: más atrás, el propio mirador taparía los pies de los tableros.
			local spot = at(x, floor, TERRACE.Z - 22 + row * 5)
			-- Mirando algo más allá del arco, para que quepan los tres monumentos, y un poco a su derecha: en un
			-- teléfono, las armas tapan ese lado, y así los nombres del arco quedan libres.
			table.insert(spawns, CFrame.lookAt(spot, at(11, floor, -72)))
		end
	end
	return { Spawns = spawns, Pads = pads, Pedestals = pedestals, Dummies = dummies, Race = circuit }
end

return LobbyMap
