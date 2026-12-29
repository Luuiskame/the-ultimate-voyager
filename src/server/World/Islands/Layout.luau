--!strict
-- El montaje de una isla, dicho en tablas (docs/GDD.md, R39 a R41): suelo llano y, encima, bloques de un piso de alto con
-- rampas, puentes y casas con botín. Cada isla cuenta en su archivo qué lleva y dónde, y aquí se levanta con las piezas del
-- pueblo (World/Village). Para verla sin dar a Play: tools/isla.luau, que además avisa de lo que esté mal puesto.
--
-- Todo se mide desde el centro de la isla y sin alturas: cada cosa se apoya en lo que tenga debajo. Un piso son 14 studs:
-- se sube con el salto doble, y medio piso, con uno. Las paredes de los bloques se visten solas, con rocas al pie y hiedra
-- en el borde, lejos de puertas, rampas y puentes.
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)
local Village = require(script.Parent.Parent.Village)

type Stop = RouteConfig.Stop
type Row = { number }

local at3, A = CFrame.new, CFrame.Angles
local UP = Vector3.yAxis
local STOREY = Kit.STOREY
local Tones = Village.Tones
local EAST, WEST, SOUTH, NORTH = Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

-- Casa con botín. Las de un piso tienen azotea, que se pisa; las de dos, una puerta arriba, por detrás, para su puente.
export type Lodge = {
	X: number,
	Z: number,
	Door: Vector3, -- hacia dónde mira la puerta
	Floors: number,
	Wall: number, -- cuál de las paredes de Village.Tones
	Paint: Color3,
	Mirror: boolean?,
	Note: string, -- lo que dejaron escrito, clavado en la pared
	Bridge: { number }?, -- hasta dónde (x, z) va el puente que sale de su puerta de arriba
}

-- Ladera de la guarida de un jefe: bloques en cuadrícula que tapan el cono de tierra, más bajos cuanto más lejos. Se abre
-- sola donde haya otra cosa: casas, rampas, barriles o bichos.
export type Slope = {
	Lair: Common.Lair,
	Tiers: { Row }, -- hasta qué distancia del centro de la guarida llega cada altura, de dentro afuera
	Open: { Row }, -- por dónde sube el camino: ángulo y media anchura
}

-- Cada fila es una lista de números. Lo que significa cada uno, al lado.
export type Plan = {
	Slope: Slope?,
	Blocks: { Row }?, -- bloque: x, z, ancho, fondo, altura de la cima y, si no sale de un piso más abajo, de cuál
	Crags: { Row }?, -- peñasco suelto con su escalón: x, z, ancho, fondo, alto y giro
	Ramps: { Row }?, -- x, z del pie; x, z de arriba, y ancho
	Bridges: { Row }?, -- x, z de un lado; x, z del otro
	Lodges: { Lodge }?,
	Loot: { Row }?, -- botín suelto, por llegar hasta allí: x, z
	Paths: { Row }?, -- losas: x, z, x, z y, si no es 9, el tamaño
	Fences: { { Row } }?, -- vallas de cuerda, poste a poste: x, z
	Beds: { Row }?, -- matas de flores: x, z
	Pots: { Row }?, -- nasas: x, z y cuántas
	Nets: { Row }?, -- redes a secar: x, z, ancho y giro
	Boats: { { any } }?, -- barcas: x, z, giro, color y si está volcada
	Lamps: { Row }?, -- farol de poste: x, z y giro
	Posts: { Row }?, -- farol de hierro: x, z
	Barrels: { Row }?, -- x, z y tamaño
	Crates: { Row }?, -- x, z, tamaño y giro
	Clay: { Row }?, -- tiesto: x, z y tamaño
	Trees: { Row }?, -- árbol seco: x, z y tamaño
	Laundry: { Row }?, -- ropa tendida: x, z, x, z
	Signs: { { any } }?, -- letrero: x, z, giro y texto
}

type Fields = {
	Stop: Stop,
	Folder: Folder,
	Refs: Common.Refs,
	Rng: Random,
	Skin: Village.Skin,
	Avoid: { Kit.Zone },
	Walls: { Row }, -- los bloques ya puestos, para vestir sus paredes
	-- Lo que cada isla les pone a sus casas en el tejado: recibe el centro de la azotea, o de la base del tejado
	Crown: ((parent: Instance, roof: CFrame, lodge: Lodge, index: number) -> ())?,
}

local Layout = {}
Layout.__index = Layout

export type Layout = typeof(setmetatable({} :: Fields, Layout))

function Layout.new(stop: Stop, folder: Folder, refs: Common.Refs, seed: number, skin: Village.Skin?): Layout
	return setmetatable(
		{
			Stop = stop,
			Folder = folder,
			Refs = refs,
			Rng = Random.new(seed),
			Skin = skin or Village.Skins.Meadow,
			Avoid = Common.busy(stop, {}),
			Walls = {},
		} :: Fields,
		Layout
	)
end

-- Sitios ----------------------------------------------------------------------------------------------------

function Layout.at(self: Layout, x: number, y: number, z: number): Vector3
	return self.Stop.Center + Vector3.new(x, y, z)
end

-- Encima de lo que haya en ese punto.
function Layout.spot(self: Layout, x: number, z: number, lift: number?): Vector3
	return Common.spot(self.Stop, x, z, lift)
end

function Layout.frame(self: Layout, x: number, z: number, turn: number?): CFrame
	return at3(self:spot(x, z)) * A(0, turn or 0, 0)
end

-- Aquí no se siembra ni se pone nada más.
function Layout.keep(self: Layout, x: number, z: number, radius: number)
	table.insert(self.Avoid, { X = x, Z = z, R = radius })
end

function Layout.free(self: Layout, x: number, z: number, margin: number): boolean
	for _, zone in self.Avoid do
		if (x - zone.X) ^ 2 + (z - zone.Z) ^ 2 < (zone.R + margin) ^ 2 then
			return false
		end
	end
	return true
end

-- Lo mismo, a lo largo de una línea.
function Layout.clear(self: Layout, from: Vector3, to: Vector3, radius: number)
	local steps = math.max(1, math.ceil((to - from).Magnitude / radius))
	for index = 0, steps do
		local point = from:Lerp(to, index / steps) - self.Stop.Center
		self:keep(point.X, point.Z, radius)
	end
end

-- Relieve ---------------------------------------------------------------------------------------------------

-- Carpeta nueva de bloques. Después de llenarla, Build.solidGround: así lo demás se apoya en ellos.
local function reliefFolder(self: Layout): Folder
	local relief = Instance.new("Folder")
	relief.Name = "Relieve"
	relief.Parent = self.Folder
	return relief
end

local function block(self: Layout, relief: Folder, row: Row, shade: number)
	local foot = row[6] or row[5] - STOREY
	local size = Vector3.new(row[3], row[5] - foot, row[4])
	Village.cliff(relief, at3(self:at(row[1], foot, row[2])), size, shade, self.Skin)
	table.insert(self.Walls, row)
end

-- Lo que hay que dejar libre alrededor de lo que diga el plan: { x, z, radio }.
local function planned(self: Layout, plan: Plan): { Row }
	local zones: { Row } = {}
	for _, house in plan.Lodges or {} do
		table.insert(zones, { house.X, house.Z, 24 })
		table.insert(zones, { house.X + house.Door.X * 30, house.Z + house.Door.Z * 30, 14 })
	end
	for _, list in { plan.Ramps or {}, plan.Paths or {}, plan.Laundry or {} } do
		for _, row in list do
			for step = 0, 4 do
				local t = step / 4
				table.insert(zones, { row[1] + (row[3] - row[1]) * t, row[2] + (row[4] - row[2]) * t, 12 })
			end
		end
	end
	for _, row in plan.Crags or {} do
		table.insert(zones, { row[1], row[2], math.max(row[3], row[4]) * 0.7 })
	end
	for _, list in { plan.Nets or {}, plan.Loot or {}, plan.Pots or {}, plan.Trees or {}, plan.Lamps or {} } do
		for _, row in list do
			table.insert(zones, { row[1], row[2], 8 })
		end
	end
	-- Los bichos, con todo el sitio por el que se reparten
	for _, group in self.Stop.Monsters do
		if not group.Boss then
			table.insert(zones, { group.At.X, group.At.Y, group.Spread + 5 })
		end
	end
	return zones
end

local function slope(self: Layout, relief: Folder, plan: Plan, o: Slope)
	local CELL = 28
	local lair, tiers = o.Lair, o.Tiers
	local reach = tiers[#tiers][1]
	local count = math.ceil((reach + 16) / CELL)
	local zones = planned(self, plan)
	local fixed = table.clone(self.Walls)
	local function top(column: number, row: number): number?
		local x, z = column * CELL, row * CELL
		local distance = math.sqrt(x * x + z * z)
		-- Ni un pico dentro de la guarida
		local nearX, nearZ = math.max(math.abs(x) - CELL / 2, 0), math.max(math.abs(z) - CELL / 2, 0)
		if math.sqrt(nearX * nearX + nearZ * nearZ) < lair.In - 1 then
			return nil
		end
		local angle = math.atan2(z, x)
		for _, gap in o.Open do
			local off = math.abs((angle - gap[1] + math.pi) % (math.pi * 2) - math.pi)
			if off < gap[2] then
				return nil
			end
		end
		x, z = lair.At.X + x, lair.At.Y + z
		if not self:free(x, z, CELL * 0.5) then
			return nil
		end
		for _, zone in zones do
			local dx, dz = math.max(math.abs(x - zone[1]) - CELL / 2, 0), math.max(math.abs(z - zone[2]) - CELL / 2, 0)
			if dx * dx + dz * dz < zone[3] * zone[3] then
				return nil
			end
		end
		for _, other in fixed do
			if math.abs(x - other[1]) < (CELL + other[3]) / 2 and math.abs(z - other[2]) < (CELL + other[4]) / 2 then
				return nil
			end
		end
		local wavy = distance + math.noise(column * 0.7 + lair.At.X, row * 0.7, 2.5) * 22
		for _, tier in tiers do
			if wavy <= tier[1] then
				return tier[2]
			end
		end
		return nil
	end
	for row = -count, count do
		local column = -count
		while column <= count do
			local here = top(column, row)
			if not here then
				column += 1
				continue
			end
			-- Los vecinos de la misma altura se juntan de dos en dos
			local long = 1
			while long < 2 and column + long <= count and top(column + long, row) == here do
				long += 1
			end
			local x = lair.At.X + (column + (long - 1) / 2) * CELL
			block(self, relief, { x, lair.At.Y + row * CELL, long * CELL, CELL, here, 0 }, (row * 2 + column) % 3 * 0.3)
			column += long
		end
	end
	self:keep(lair.At.X, lair.At.Y, lair.In)
end

-- Rocas al pie de cada pared y hiedra en su borde.
local function dress(self: Layout)
	local folder = Build.model(self.Folder, "Paredes")
	local rocky = if self.Skin.Ivy then 0.4 else 0.6 -- donde no crece hiedra, más rocas
	for _, row in self.Walls do
		for _, normal in { EAST, WEST, SOUTH, NORTH } do
			local flat = normal.X ~= 0
			local length = if flat then row[4] else row[3]
			local reach = (if flat then row[3] else row[4]) / 2
			local along = if flat then SOUTH else EAST
			local count = math.floor(length / 17)
			for index = 1, count do
				local shift = (index - 0.5) / count * length - length / 2 + self.Rng:NextNumber(-3, 3)
				local roll, size, turn = self.Rng:NextNumber(), self.Rng:NextNumber(), self.Rng:NextNumber()
				local edge = Vector3.new(row[1], 0, row[2]) + normal * reach + along * shift
				local out = edge + normal * 2.6
				local ground = Build.groundY(self.Stop.Center.X + out.X, self.Stop.Center.Z + out.Z)
				local tall = if ground then row[5] - ground else 0
				if not ground or ground < 1 or tall < 5 then
					continue
				elseif roll < rocky and self:free(out.X, out.Z, 8) then
					local wide = 9 + size * 8
					local foot = CFrame.lookAlong(self:at(edge.X, ground, edge.Z), normal)
					local rise = math.clamp(tall * (0.42 + turn * 0.34), 4, 13)
					Village.buttress(folder, foot, wide, rise, self.Rng, self.Skin)
				elseif roll > 0.62 and self.Skin.Ivy and self:free(out.X, out.Z, 4) then
					local spot = CFrame.lookAlong(self:at(edge.X, row[5] - 0.2, edge.Z) + normal * 0.7, normal)
					Village.ivy(folder, spot, 6 + size * 8, math.min(tall * 0.8, 7 + turn * 6), self.Rng)
				end
			end
		end
	end
end

-- Subidas ---------------------------------------------------------------------------------------------------

-- Los dos extremos, a la altura del suelo que hay justo antes y justo después.
local function ends(self: Layout, row: Row): (Vector3, Vector3)
	local along = Vector3.new(row[3] - row[1], 0, row[4] - row[2]).Unit * 2
	local from = self:spot(row[1] - along.X, row[2] - along.Z) + along
	local to = self:spot(row[3] + along.X, row[4] + along.Z) - along
	return from, to
end

function Layout.bridge(self: Layout, from: Vector3, to: Vector3)
	if (to - from).Magnitude > 28 then
		Village.bridge(self.Folder, from, to, 10)
	else
		Kit.bridge(self.Folder, from, to, 10)
	end
	self:clear(from, to, 13)
end

-- Casas -----------------------------------------------------------------------------------------------------

function Layout.lodge(self: Layout, house: Lodge, index: number)
	local base = CFrame.lookAlong(self:spot(house.X, house.Z), house.Door)
	local cabin = Village.cabin(self.Folder, base, house.Floors, {
		Wall = Tones.Walls[house.Wall],
		Paint = house.Paint,
		Mirror = house.Mirror,
		Seed = index,
	}, house.Note)
	table.insert(self.Refs.Loot, cabin.Loot)
	self:keep(house.X, house.Z, 30)
	local front = base * at3(0, 0, -30)
	self:keep(front.X - self.Stop.Center.X, front.Z - self.Stop.Center.Z, 16)
	if self.Crown then
		self.Crown(self.Folder, base * at3(0, house.Floors * STOREY, 0), house, index)
	end
	-- Lo que dejaron en la puerta
	local side = if house.Mirror then -1 else 1
	Village.pots(self.Folder, base * at3(side * -15, 0, -22) * A(0, 0.4 * side, 0), 2 + index % 3, self.Rng)
	if index % 2 == 0 then
		Village.barrel(self.Folder, base * at3(side * 14, 0, -20), 1.1)
	else
		Village.clayPot(self.Folder, base * at3(side * 8.4, 0, -18.4), 1)
	end
	local far = house.Bridge
	if far and cabin.Exit then
		local out = base * at3(8, STOREY, 15)
		local along = Vector3.new(far[1], 0, far[2]) + self.Stop.Center - out.Position
		local toward = Vector3.new(along.X, 0, along.Z).Unit * 2
		self:bridge(out.Position, self:spot(far[1] + toward.X, far[2] + toward.Z) - toward)
	end
end

-- La isla entera --------------------------------------------------------------------------------------------

local PAINTS = { Tones.Maroon, Tones.Teal, Tones.Mustard }

-- Primero el relieve, luego lo que se apoya en él y al final los detalles. Lo que la isla tenga de propio (su pieza grande,
-- el muelle) se pone antes o después, con `keep` para que no se le siembre nada encima.
function Layout.build(self: Layout, plan: Plan)
	local folder, rng = self.Folder, self.Rng
	local relief = reliefFolder(self)
	for index, row in plan.Blocks or {} do
		block(self, relief, row, index % 3 * 0.3)
	end
	if plan.Slope then
		slope(self, relief, plan, plan.Slope)
	end
	Build.solidGround(relief)
	-- Los peñascos, en otra carpeta: se apoyan en el suelo de verdad, no unos en otros
	local loose = reliefFolder(self)
	for index, rock in plan.Crags or {} do
		local foot = self:frame(rock[1], rock[2], rock[6])
		local size = Vector3.new(rock[3], rock[5], rock[4])
		Village.cliff(loose, foot, size, 0.1, self.Skin)
		local side = if index % 2 == 0 then 1 else -1
		local ledge = foot * at3(side * size.X * 0.46, 0, size.Z * 0.34) * A(0, side * 0.6, 0)
		Village.cliff(loose, ledge, Vector3.new(size.X * 0.6, size.Y * 0.52, size.Z * 0.66), 0.7, self.Skin)
		self:keep(rock[1], rock[2], math.max(rock[3], rock[4]) * 0.8)
	end
	Build.solidGround(loose)

	for _, row in plan.Ramps or {} do
		local from, to = ends(self, row)
		Village.ramp(folder, from, to, row[5])
		self:clear(from, to, row[5])
	end
	for _, row in plan.Bridges or {} do
		self:bridge(ends(self, row))
	end
	for index, house in plan.Lodges or {} do
		self:lodge(house, index)
	end
	dress(self)

	for _, spot in plan.Loot or {} do
		table.insert(self.Refs.Loot, { self:spot(spot[1], spot[2]) })
		self:keep(spot[1], spot[2], 8)
	end
	for _, row in plan.Paths or {} do
		local from, to = self:at(row[1], 0, row[2]), self:at(row[3], 0, row[4])
		Village.path(folder, from, to, rng, row[5])
		self:clear(from, to, 11)
	end
	for _, line in plan.Fences or {} do
		local points = {}
		for _, spot in line do
			table.insert(points, self:spot(spot[1], spot[2]))
		end
		Village.fence(folder, points)
	end
	for _, spot in plan.Beds or {} do
		Village.flowers(folder, self:spot(spot[1], spot[2]), rng)
	end
	for _, spot in plan.Pots or {} do
		Village.pots(folder, self:frame(spot[1], spot[2], rng:NextNumber(0, math.pi * 2)), spot[3], rng)
		self:keep(spot[1], spot[2], 10)
	end
	for _, spot in plan.Nets or {} do
		Village.net(folder, self:frame(spot[1], spot[2], spot[4]), spot[3], 9)
		self:keep(spot[1], spot[2], spot[3] * 0.6)
	end
	for _, spot in plan.Boats or {} do
		Village.dinghy(folder, self:frame(spot[1], spot[2], spot[3]), spot[4], spot[5])
		self:keep(spot[1], spot[2], 12)
	end
	for _, spot in plan.Lamps or {} do
		Village.hookLamp(folder, self:frame(spot[1], spot[2], spot[3]))
		self:keep(spot[1], spot[2], 8)
	end
	for _, spot in plan.Posts or {} do
		Village.lamp(folder, self:spot(spot[1], spot[2]))
		self:keep(spot[1], spot[2], 8)
	end
	for _, spot in plan.Barrels or {} do
		Village.barrel(folder, self:frame(spot[1], spot[2]), spot[3])
		self:keep(spot[1], spot[2], 5)
	end
	for _, spot in plan.Crates or {} do
		Village.crate(folder, self:frame(spot[1], spot[2], spot[4]), spot[3])
		self:keep(spot[1], spot[2], 6)
	end
	for _, spot in plan.Clay or {} do
		Village.clayPot(folder, self:frame(spot[1], spot[2]), spot[3])
	end
	for _, spot in plan.Trees or {} do
		Kit.deadTree(folder, self:spot(spot[1], spot[2]), rng, spot[3])
		self:keep(spot[1], spot[2], 8)
	end
	for _, row in plan.Laundry or {} do
		local tips = { self:spot(row[1], row[2], 9), self:spot(row[3], row[4], 9) }
		for _, tip in tips do
			Build.post(folder, 1, 10.4, at3(tip - UP * 10), Tones.Timber, { Material = Enum.Material.Wood })
		end
		Village.laundry(folder, tips[1], tips[2], rng)
		self:clear(tips[1], tips[2], 9)
	end
	for _, sign in plan.Signs or {} do
		Village.sign(folder, self:frame(sign[1], sign[2], sign[3]), sign[4])
		self:keep(sign[1], sign[2], 12)
	end
end

function Layout.paint(index: number): Color3
	return PAINTS[index % #PAINTS + 1]
end

-- Siembra lo que quede libre. En la playa solo salen palmeras y peñascos.
function Layout.plant(self: Layout, seed: number, count: number, gap: number, plants: Common.Plants)
	Common.plant(self.Stop, self.Folder, seed, count, gap, self.Avoid, plants)
end

-- Terreno ---------------------------------------------------------------------------------------------------

-- Suelo llano con su playa y, si la hay, la guarida del jefe, que es lo único de tierra que sube: el resto del relieve va en
-- bloques. `Beach` = ancho de la playa.
export type Ground = {
	Level: number,
	Wobble: number, -- cuánto se retuerce la costa
	Seed: number,
	Beach: number,
	Land: Enum.Material,
	Lair: Common.Lair?,
	Floor: Enum.Material?, -- de qué es el suelo de la guarida
	Rim: Enum.Material?, -- y sus paredes
}

function Layout.ground(stop: Stop, o: Ground): T.HeightFn
	local lair = o.Lair
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, o.Level, o.Wobble, o.Seed)
		h = Common.pierGround(stop, x, z, h)
		if lair then
			local distance
			h, distance = Common.lair(h, x, z, lair, Common.noise(x, z, 0.03, o.Seed) * 1.6)
			if distance < lair.Bowl then
				return h, o.Floor or Enum.Material.Slate
			elseif distance < lair.Cone + 2 then
				return h, o.Rim or Enum.Material.Rock
			end
		end
		return h, if edge < o.Beach then Enum.Material.Sand else o.Land
	end
end

return Layout
