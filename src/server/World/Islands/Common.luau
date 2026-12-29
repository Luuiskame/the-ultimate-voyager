--!strict
-- Lo que comparten todas las islas: tipos, muelle, campana, tiendas, relieve y vegetación.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)
local Village = require(script.Parent.Parent.Village)

type Stop = RouteConfig.Stop

export type Refs = {
	Stop: Stop,
	Folder: Folder,
	Spawns: { CFrame }, -- dónde reaparece la tripulación (inicio y ciudades)
	Bell: BasePart?,
	Tower: Vector3?, -- luz del faro
	Plaza: Vector3?, -- donde despiertan los bichos del comienzo
	Sleepers: { Model }?, -- nasas de adorno que se levantan entonces (la primera, la que está más a la vista)
	Shops: { { Id: string, Counter: BasePart, Position: Vector3 } },
	Loot: { { Vector3 } }, -- sitios con botín, agrupados por casa (server/Services/Loot)
	-- Solo en la última parada (FaroViejo)
	Fangs: { Instance }?, -- los colmillos de la batalla en el mar, y la carpeta donde van
	Reef: Folder?,
	Supplies: Vector3?, -- donde aparecen las curaciones
	Threads: Model?, -- los hilos que se sueltan al vencer a Su Piojeza
	Chest: Vector3?, -- dónde está el cofre, para señalarlo
	Trail: { Vector3 }?, -- por dónde huyó Su Piojeza al bajar a tierra (View/TrailView)
}

-- Cada isla: hasta qué altura llega su terreno, su relieve y su decorado.
export type Island = {
	Top: number,
	OwnPier: boolean?, -- no lleva el muelle de siempre: tiene el suyo
	height: (Stop) -> T.HeightFn,
	decorate: (Stop, Folder, Refs) -> (),
}

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
-- El barco es largo: la cabeza del muelle tiene que dar para subir y bajar con holgura.
local PIER_TOP, PIER_WIDTH, PIER_HEAD = 3.6, 22, 70

local Common = {}

-- Paredes para las casas: cal, arena y barro.
Common.Walls = { rgb(208, 194, 160), rgb(186, 188, 184), rgb(196, 172, 138), rgb(166, 178, 184), rgb(188, 156, 134) }

-- Sitios --------------------------------------------------------------------------------------------

-- Punto del suelo a partir de coordenadas de la isla.
function Common.spot(stop: Stop, x: number, z: number, lift: number?): Vector3
	return Build.onGround(stop.Center.X + x, stop.Center.Z + z, lift)
end

-- De pie en `from`, mirando hacia `target` sin inclinarse.
function Common.facing(from: Vector3, target: Vector3): CFrame
	return CFrame.lookAt(from, Vector3.new(target.X, from.Y, target.Z))
end

-- Relieve -------------------------------------------------------------------------------------------

function Common.noise(x: number, z: number, scale: number, seed: number): number
	return math.noise(x * scale + seed, z * scale - seed, seed)
end

-- Meseta de paredes empinadas, con el borde algo irregular. El segundo valor dice si el punto cae en
-- la pared (para pintarla de roca).
function Common.mesa(height: number, x: number, z: number, at: Vector2, radius: number, top: number): (number, boolean)
	local inner = radius + math.noise(x * 0.045, z * 0.045, at.X * 0.01) * 8
	local mask = T.disc(x, z, at.X, at.Y, inner, inner + 7)
	return T.mix(height, top, mask), mask > 0.03 and mask < 0.97
end

-- Rampa de tierra entre dos alturas. El segundo valor dice si el punto cae en ella.
function Common.ramp(
	height: number,
	x: number,
	z: number,
	from: Vector2,
	to: Vector2,
	low: number,
	high: number,
	width: number
): (number, boolean)
	local mask = T.path(x, z, from, to, width / 2, width / 2 + 7)
	if mask <= 0 then
		return height, false
	end
	local along = to - from
	local t = math.clamp((Vector2.new(x, z) - from):Dot(along) / along:Dot(along), 0, 1)
	return T.mix(height, T.mix(low, high, t), mask), mask > 0.5
end

-- Guarida de un jefe: un suelo llano y redondo dentro de un anillo de roca. Las distancias son a su centro: hasta dónde
-- llega el suelo (Bowl), el borde de arriba (In y Out) y el pie por fuera (Cone).
export type Lair = { At: Vector2, Floor: number, Rim: number, Bowl: number, In: number, Out: number, Cone: number }

-- El segundo valor es la distancia al centro (para elegir el material).
function Common.lair(height: number, x: number, z: number, lair: Lair, bumps: number): (number, number)
	local dx, dz = x - lair.At.X, z - lair.At.Y
	local distance = math.sqrt(dx * dx + dz * dz) + math.noise(x * 0.05, z * 0.05, 3) * 4
	height = T.mix(height, lair.Rim + bumps, T.smooth((lair.Cone - distance) / (lair.Cone - lair.Out)))
	height = T.mix(height, lair.Floor, T.smooth((lair.In - distance) / (lair.In - lair.Bowl)))
	return height, distance
end

-- Punto a cierta distancia de su centro.
function Common.ring(lair: Lair, angle: number, distance: number): Vector2
	return lair.At + Vector2.new(math.cos(angle), math.sin(angle)) * distance
end

-- Camino de plataformas hasta el borde. Cada paso = { ángulo, distancia, altura }, y `place` pone la plataforma: recibe el
-- centro de arriba, cuánto hay hasta el suelo y qué número hace.
function Common.climb(
	stop: Stop,
	parent: Instance,
	lair: Lair,
	steps: { { number } },
	avoid: { Kit.Zone },
	place: (CFrame, number, number) -> (),
	light: ((Vector3) -> ())?
)
	for index, step in steps do
		local point = Common.ring(lair, step[1], step[2])
		local ground = Common.spot(stop, point.X, point.Y)
		place(CFrame.new(ground.X, step[3], ground.Z) * CFrame.Angles(0, -step[1], 0), step[3] - ground.Y, index)
		table.insert(avoid, { X = point.X, Z = point.Y, R = 18 })
	end
	-- Una luz al empezar, para encontrarlo
	local first = Common.ring(lair, steps[1][1] + 0.14, steps[1][2] + 12)
	local spot = Common.spot(stop, first.X, first.Y)
	if light then
		light(spot)
	else
		Village.lamp(parent, spot)
	end
end

-- Aplana la entrada del muelle para que las tablas queden justo encima de la arena. Más allá, donde la playa se meta por
-- debajo de las tablas, solo la rebaja.
function Common.pierGround(stop: Stop, x: number, z: number, height: number): number
	local level = PIER_TOP - 0.9
	local toward = (stop.PierTo - stop.PierFrom).Unit
	local entrance = T.path(x, z, stop.PierFrom - toward * 24, stop.PierFrom + toward * 14, 14, 38)
	local whole = T.path(x, z, stop.PierFrom - toward * 24, stop.PierTo, 14, 38)
	return math.min(T.mix(height, level, entrance), T.mix(height, level, whole))
end

-- Un camino por el suelo, punto a punto cada `step` studs. Encima del muelle, sus tablas.
function Common.trail(stop: Stop, path: { Vector2 }, step: number): { Vector3 }
	local list: { Vector3 } = {}
	local left = 0
	for index = 1, #path - 1 do
		local from, way = path[index], path[index + 1] - path[index]
		while left < way.Magnitude do
			local spot = from + way.Unit * left
			local ground = Common.spot(stop, spot.X, spot.Y)
			table.insert(list, Vector3.new(ground.X, math.max(ground.Y, PIER_TOP), ground.Z))
			left += step
		end
		left -= way.Magnitude
	end
	return list
end

-- Piezas con las que habla el juego -------------------------------------------------------------------

-- El cartel de «se busca» del jefe de la isla, mirando a quien desembarca (8 piezas). La cara, las letras y el sello los pinta
-- cada cliente (client/View/PosterView) con lo que dicen sus atributos. En la última isla no hay: destriparía quién espera allí.
local function wanted(stop: Stop, parent: Instance, base: CFrame)
	for _, group in stop.Monsters do
		if group.Boss and stop.Kind == "Island" then
			local coins = MonsterConfig.Species[group.Species].Coins * MonsterConfig.Tiers[stop.Tier].Coins
			local tones, board = Village.Tones, base * CFrame.new(0, 11.4, 0) * CFrame.Angles(0, 0, 0.02)
			for _, side in { -1, 1 } do
				Build.post(
					parent,
					1.3,
					20,
					base * CFrame.new(side * 6.4, -1, 0.7) * CFrame.Angles(0, 0, side * -0.02),
					tones.Timber
				)
				Build.part(parent, Vector3.new(0.7, 0.7, 0.5), board * CFrame.new(side * 5.2, 7.1, -0.7), tones.Gold)
			end
			Build.part(parent, Vector3.new(15, 17.4, 0.8), board, tones.Wood, { Material = Enum.Material.WoodPlanks })
			Build.part(
				parent,
				Vector3.new(17, 0.9, 4),
				board * CFrame.new(0, 9.4, -0.6) * CFrame.Angles(-0.2, 0, 0),
				tones.Timber
			)
			local paper = Build.part(
				parent,
				Vector3.new(12, 15.4, 0.3),
				board * CFrame.new(0, 0, -0.5),
				Color3.fromRGB(222, 204, 160),
				{
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
				}
			)
			paper:SetAttribute("Stop", stop.Id)
			paper:SetAttribute("Boss", group.Species)
			paper:SetAttribute("Reward", math.round(coins + (if stop.Chest then stop.Chest.Coins else 0)))
			paper:AddTag("SeBusca")
			return
		end
	end
end

function Common.pier(stop: Stop, parent: Instance)
	local from = stop.Center + Vector3.new(stop.PierFrom.X, PIER_TOP, stop.PierFrom.Y)
	local to = stop.Center + Vector3.new(stop.PierTo.X, PIER_TOP, stop.PierTo.Y)
	Kit.pier(parent, from, to, PIER_WIDTH, PIER_HEAD)
	local toward = (to - from).Unit
	local side = toward:Cross(UP)
	for _, sign in { -1, 1 } do
		Village.lamp(parent, to - toward * 19 + side * sign * (PIER_HEAD / 2 - 3))
	end
	local post = from - toward * 8 + side * 20
	local ground = Build.groundY(post.X, post.Z) or 0
	Village.sign(parent, CFrame.lookAlong(Vector3.new(post.X, ground, post.Z), toward), stop.Name)
	post = from - toward * 8 - side * 21
	ground = Build.groundY(post.X, post.Z) or 0
	wanted(stop, parent, CFrame.lookAlong(Vector3.new(post.X, ground, post.Z), toward))
end

function Common.addBell(refs: Refs, bell: BasePart)
	local prompt = Build.prompt(bell, "Ring", "Lighthouse bell", 16)
	prompt.Name = "TocarCampana"
	prompt.Enabled = false
	refs.Bell = bell
end

function Common.addShop(refs: Refs, shopId: string, counter: BasePart)
	local shop = ShopConfig.Shops[shopId]
	local prompt = Build.prompt(counter, shop.Action or "Shop", shop.Name, 15)
	prompt.Name = "AbrirTienda"
	counter:SetAttribute("Shop", shopId)
	table.insert(refs.Shops, { Id = shopId, Counter = counter, Position = counter.Position })
end

-- Naturaleza ----------------------------------------------------------------------------------------

-- Sitios donde no se siembra nada: `extra` más barriles, cofre, bichos, y el muelle con su entrada.
function Common.busy(stop: Stop, extra: { Kit.Zone }): { Kit.Zone }
	local zones = table.clone(extra)
	for _, fuel in stop.Fuel do
		table.insert(zones, { X = fuel.X, Z = fuel.Y, R = 12 })
	end
	if stop.Chest then
		table.insert(zones, { X = stop.Chest.At.X, Z = stop.Chest.At.Y, R = 16 })
	end
	for _, group in stop.Monsters do
		table.insert(zones, { X = group.At.X, Z = group.At.Y, R = 14 })
	end
	local inland = (stop.PierFrom - stop.PierTo).Unit
	for step = -4, 3 do
		local point = stop.PierFrom + inland * step * 20
		table.insert(zones, { X = point.X, Z = point.Y, R = 20 })
	end
	return zones
end

-- Dos árboles secos con una telaraña en medio, para pasar por debajo o rodearla (25 piezas). `turn` = giro:
-- con 0, los árboles quedan a los lados de quien camina hacia Z. Devuelve la zona que ocupa.
function Common.webTrees(stop: Stop, parent: Instance, x: number, z: number, turn: number, gap: number): Kit.Zone
	local rng = Random.new(math.floor(x * 7 + z * 13))
	local side = Vector2.new(math.cos(turn), -math.sin(turn)) * gap / 2
	local scale = rng:NextNumber(1.25, 1.5)
	local left = Common.spot(stop, x - side.X, z - side.Y)
	local right = Common.spot(stop, x + side.X, z + side.Y)
	Kit.deadTree(parent, left, rng, scale)
	Kit.deadTree(parent, right, rng, scale)
	local middle = (left + right) / 2 + UP * (gap * 0.5 + 2.5)
	Kit.web(parent, CFrame.new(middle) * CFrame.Angles(0, turn, 0.3), gap * 0.52)
	return { X = x, Z = z, R = gap * 0.5 + 6 }
end

-- Peso de cada planta (se reparten hasta 1). Dead = árboles secos, solo donde hagan falta.
export type Plants = { Palm: number, Tree: number, Bush: number, Dead: number?, Rock: Color3? }

-- Siembra `count` cosas. En la playa solo salen palmeras y peñascos.
function Common.plant(
	stop: Stop,
	parent: Instance,
	seed: number,
	count: number,
	gap: number,
	avoid: { Kit.Zone },
	plants: Plants
)
	local folder = Instance.new("Folder")
	folder.Name = "Plantas"
	folder.Parent = parent
	local dead = plants.Dead or 0
	Kit.scatter(stop.Center, stop.Radius - 14, seed, count, gap, avoid, function(spot, rng)
		local roll = rng:NextNumber()
		if spot.Y < 4.6 then
			if roll < 0.62 then
				Kit.palm(folder, spot, rng)
			else
				Kit.rock(folder, spot, rng, rng:NextNumber(5, 9), plants.Rock)
			end
		elseif roll < plants.Palm then
			Kit.palm(folder, spot, rng)
		elseif roll < plants.Palm + plants.Tree then
			Kit.tree(folder, spot, rng)
		elseif roll < plants.Palm + plants.Tree + plants.Bush then
			Kit.bush(folder, spot, rng)
		elseif roll < plants.Palm + plants.Tree + plants.Bush + dead then
			Kit.deadTree(folder, spot, rng)
		else
			Kit.rock(folder, spot, rng, rng:NextNumber(6, 13), plants.Rock)
		end
	end)
end

return Common
