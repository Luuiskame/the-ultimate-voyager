--!strict
-- Lo que comparten todas las islas: tipos, muelle, campana, tiendas, relieve y vegetación.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local Build = require(script.Parent.Parent.Build)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop

export type Refs = {
	Stop: Stop,
	Folder: Folder,
	Spawns: { CFrame }, -- dónde reaparece la tripulación (inicio y ciudades)
	Bell: BasePart?,
	Tower: Vector3?, -- luz del faro
	Plaza: Vector3?, -- donde aparecen los cangrejos del comienzo
	Shops: { { Id: string, Counter: BasePart, Position: Vector3 } },
	Loot: { { Vector3 } }, -- sitios con botín, agrupados por casa (server/Services/Loot)
}

-- Cada isla: hasta qué altura llega su terreno, su relieve y su decorado.
export type Island = {
	Top: number,
	OwnPier: boolean?, -- el muelle lo pone su decorado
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

-- Aplana la entrada del muelle para que las tablas queden justo encima de la arena.
function Common.pierGround(stop: Stop, x: number, z: number, height: number): number
	local toward = (stop.PierTo - stop.PierFrom).Unit
	local mask = T.path(x, z, stop.PierFrom - toward * 24, stop.PierFrom + toward * 14, 14, 38)
	return T.mix(height, PIER_TOP - 0.9, mask)
end

-- Piezas con las que habla el juego -------------------------------------------------------------------

function Common.pier(stop: Stop, parent: Instance)
	local from = stop.Center + Vector3.new(stop.PierFrom.X, PIER_TOP, stop.PierFrom.Y)
	local to = stop.Center + Vector3.new(stop.PierTo.X, PIER_TOP, stop.PierTo.Y)
	Kit.pier(parent, from, to, PIER_WIDTH, PIER_HEAD)
	local toward = (to - from).Unit
	local side = toward:Cross(UP)
	for _, sign in { -1, 1 } do
		Kit.lamp(parent, to - toward * 19 + side * sign * (PIER_HEAD / 2 - 3))
	end
	local post = from - toward * 8 + side * 20
	local ground = Build.groundY(post.X, post.Z) or 0
	Kit.sign(parent, CFrame.lookAlong(Vector3.new(post.X, ground, post.Z), toward), stop.Name)
end

function Common.addBell(refs: Refs, bell: BasePart)
	local prompt = Build.prompt(bell, "Tocar", "Campana del faro", 16)
	prompt.Name = "TocarCampana"
	prompt.Enabled = false
	refs.Bell = bell
end

function Common.addShop(refs: Refs, shopId: string, counter: BasePart)
	local shop = ShopConfig.Shops[shopId]
	local prompt = Build.prompt(counter, shop.Action or "Comprar", shop.Name, 15)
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

-- Peso de cada planta (se reparten hasta 1).
export type Plants = { Palm: number, Tree: number, Bush: number, Rock: Color3? }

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
		else
			Kit.rock(folder, spot, rng, rng:NextNumber(6, 13), plants.Rock)
		end
	end)
end

return Common
