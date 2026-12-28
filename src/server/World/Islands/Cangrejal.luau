--!strict
-- Cangrejal: una base amplia y plana, y todo lo que sube lo hace en bloques, con cimas a 21, 35 y 49.
-- Los vecinos se fueron por los cangrejos y dejaron las casas abiertas: se entra a buscar botín.
--
-- Se sube por rampas de tablones, por dentro de las casas de dos pisos o a saltos; y arriba todo está
-- unido con puentes. En lo más alto del macizo del oeste, el cofre.
--
-- Es la isla de prueba de este relieve (docs/GDD.md, R39 a R41): las demás siguen como estaban.
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop

local M = Enum.Material

local GROUND = 7
local STOREY = Kit.STOREY
-- Altura de cada nivel de cimas.
local ONE, TWO, THREE = GROUND + STOREY, GROUND + STOREY * 2, GROUND + STOREY * 3

-- Bloques grandes: centro (x, z), ancho, fondo y nivel de su cima. Los de nivel 2 y 3 van encima de otro.
local BLOCKS = {
	-- Macizo del oeste, en tres escalones
	{ -90, -64, 168, 156, 1 },
	{ -108, -88, 108, 96, 2 },
	{ -120, -100, 60, 60, 3 },
	-- Torre del norte
	{ 60, -90, 72, 64, 1 },
	{ 54, -98, 40, 40, 2 },
	{ 85, -108, 22, 16, 2 },
	-- Junto al muelle
	{ 150, -60, 48, 48, 1 },
	-- Sur
	{ -70, 128, 60, 48, 1 },
	{ -84, 134, 32, 32, 2 },
	{ 120, 168, 44, 40, 1 },
	-- Suroeste
	{ -186, 118, 40, 36, 1 },
}
-- Medios escalones y piedras sueltas: centro, ancho, fondo y alto desde el suelo. Los de 7 pegados a un
-- bloque grande sirven para subirlo de dos saltos.
local STEPS = {
	{ 4, 22, 26, 22, 7 },
	{ -184, -20, 26, 30, 7 },
	{ -132, -152, 32, 26, 7 },
	{ -114, 142, 28, 22, 7 },
	{ 184, -72, 24, 26, 7 },
	{ 150, 162, 20, 26, 7 },
	{ 108, -114, 26, 22, 7 },
	{ 206, 92, 26, 22, 9 },
	{ 24, 224, 34, 24, 10 },
	{ -226, -76, 22, 34, 12 },
	{ 176, -146, 30, 24, 11 },
	{ 14, -226, 28, 22, 8 },
}

local Island: Common.Island = {} :: any

Island.Top = 12

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, GROUND, 34, 5.1)
		h = Common.pierGround(stop, x, z, h)
		return h, if edge < 58 then M.Sand else M.Grass
	end
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local function at(x: number, y: number, z: number): Vector3
		return stop.Center + Vector3.new(x, y, z)
	end
	local avoid: { Kit.Zone } = {}
	local function keep(x: number, z: number, radius: number)
		table.insert(avoid, { X = x, Z = z, R = radius })
	end
	-- Nada de palmeras a lo largo de una rampa o de un puente.
	local function clear(from: Vector3, to: Vector3, radius: number)
		local steps = math.ceil((to - from).Magnitude / radius)
		for index = 0, steps do
			local point = from:Lerp(to, index / steps) - stop.Center
			keep(point.X, point.Z, radius)
		end
	end

	-- Relieve
	local relief = Instance.new("Folder")
	relief.Name = "Relieve"
	relief.Parent = folder
	for index, block in BLOCKS do
		local foot = GROUND + (block[5] - 1) * STOREY
		Kit.block(
			relief,
			CFrame.new(at(block[1], foot, block[2])),
			Vector3.new(block[3], STOREY, block[4]),
			index % 3 * 0.22
		)
	end
	for index, block in STEPS do
		Kit.block(
			relief,
			CFrame.new(at(block[1], GROUND, block[2])),
			Vector3.new(block[3], block[5], block[4]),
			0.15 + index % 2 * 0.3
		)
	end
	Build.solidGround(relief)

	-- Rampas
	local function ramp(from: Vector3, to: Vector3, width: number)
		Kit.stairs(folder, from, to, width)
		clear(from, to, width)
	end
	ramp(at(26, GROUND, -30), at(-6, ONE, -30), 20)
	ramp(at(-24, ONE, -62), at(-54, TWO, -62), 16)
	ramp(at(-60, TWO, -104), at(-90, THREE, -104), 14)
	ramp(at(50, GROUND, -28), at(50, ONE, -58), 18)
	ramp(at(85, ONE, -70), at(85, TWO, -100), 14)
	ramp(at(-52, GROUND, 74), at(-52, ONE, 104), 16)

	-- Puentes
	local function bridge(from: Vector3, to: Vector3)
		Kit.bridge(folder, from, to, 10)
		clear(from, to, 13)
	end
	bridge(at(-54, TWO, -92), at(34, TWO, -92)) -- del macizo a la torre
	bridge(at(126, ONE, -66), at(96, ONE, -66)) -- de la torre al bloque del muelle
	bridge(at(-72, ONE, 104), at(-72, ONE, 14)) -- del macizo al sur

	-- Casas: { x, z, altura del suelo, hacia dónde mira la puerta, pisos }. Las de un piso tienen el tejado a ras
	-- del bloque que llevan detrás; las de dos, una puerta arriba con su puente.
	local east, west, south, north = Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis
	local houses = {
		{ X = 150, Z = -18.5, Y = GROUND, Door = south, Floors = 1 },
		{ X = -140, Z = -22.5, Y = ONE, Door = south, Floors = 1 },
		{ X = -22.5, Z = 126, Y = GROUND, Door = east, Floors = 1 },
		{ X = -148.5, Z = 118, Y = GROUND, Door = east, Floors = 1 },
		{ X = -60, Z = -169, Y = GROUND, Door = north, Floors = 2 },
		{ X = 58, Z = 168, Y = GROUND, Door = west, Floors = 2 },
	}
	for index, house in houses do
		local base = CFrame.lookAlong(at(house.X, house.Y, house.Z), house.Door)
		local cabin = Kit.cabin(folder, base, house.Floors, Common.Walls[(index - 1) % #Common.Walls + 1])
		table.insert(refs.Loot, cabin.Loot)
		keep(house.X, house.Z, 30)
		local front = base * CFrame.new(0, 0, -30)
		keep(front.X - stop.Center.X, front.Z - stop.Center.Z, 16)
	end
	bridge(at(-52, ONE, -154), at(-52, ONE, -142))
	bridge(at(73, ONE, 160), at(98, ONE, 160))
	-- Premio por subir: algo en las dos cimas que no tienen casa
	table.insert(refs.Loot, { at(48, TWO, -106) })
	table.insert(refs.Loot, { at(-86, TWO, 138) })

	-- Adornos: pocos, y arriba, que es donde hacen silueta
	local rng = Random.new(12)
	for _, tree in { { -138, THREE, -118 }, { 66, TWO, -86 }, { -92, TWO, 126 }, { 130, ONE, 178 }, { -196, ONE, 124 } } do
		Kit.deadTree(folder, at(tree[1], tree[2], tree[3]), rng, rng:NextNumber(1, 1.4))
	end
	Kit.gull(folder, CFrame.new(at(158, ONE, -68)) * CFrame.Angles(0, -1.9, 0), 5)
	Kit.stones(folder, at(212, GROUND, 30), at(112, GROUND, 22), rng)
	Kit.stones(folder, at(112, GROUND, 22), at(46, GROUND, -16), rng)
	keep(162, 26, 18)
	keep(112, 22, 18)
	keep(78, 4, 16)

	Common.plant(stop, folder, 32, 44, 26, Common.busy(stop, avoid), { Palm = 0.42, Tree = 0, Bush = 0.36 })
end

return Island
