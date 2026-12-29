--!strict
-- Lo que comparten todos los bichos y jefes al moverse y al pegar: mirar, caminar, buscar a quién atacar, explotar,
-- disparar y lanzar cosas. Qué hace cada uno está en Behaviors (los de siempre) y en Bosses (los jefes con guion).
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Boat = require(script.Parent.Parent.Boat)
local Health = require(script.Parent.Parent.Health)
local Types = require(script.Parent.Types)

type Monster = Types.Monster
type Target = Types.Target

local UP = Vector3.yAxis
local HALF_LENGTH = BoatConfig.Hull.Z / 2
local MAX_DROP = 16 -- un piso: de más alto no se tiran

local Monsters: Types.Core = nil :: any

local Moves = {}

function Moves.attach(core: Types.Core)
	Monsters = core
end

-- Alguien está volviendo a la pelea (Voyage): durante esos segundos, un jefe que se quede solo no se cura ni se duerme.
local patience = 0

function Moves.hold(seconds: number)
	patience = math.max(patience, os.clock() + seconds)
end

function Moves.patient(): boolean
	return os.clock() < patience
end

-- Direcciones ----------------------------------------------------------------------------------------

function Moves.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Moves.unit(v: Vector3): Vector3
	return if v.Magnitude > 0.01 then v.Unit else Vector3.new(0, 0, -1)
end

function Moves.yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

local flat, unit, yawOf = Moves.flat, Moves.unit, Moves.yawOf

function Moves.face(m: Monster, direction: Vector3, dt: number, speed: number?)
	if direction.Magnitude < 0.05 then
		return
	end
	local difference = (yawOf(direction) - m.Yaw + math.pi) % (math.pi * 2) - math.pi
	m.Yaw += difference * math.min((speed or 10) * dt, 1)
end

function Moves.age(m: Monster): number
	return os.clock() - m.StateAt
end

-- Objetivos ------------------------------------------------------------------------------------------

-- Posición del objetivo en el mismo sistema que el bicho (mundo o cubierta).
function Moves.seen(m: Monster, target: Target): Vector3
	if m.OnBoat and Boat.Root then
		return (Boat.Root.CFrame:PointToObjectSpace(target.Position))
	end
	return target.Position
end

function Moves.nearest(
	m: Monster,
	targets: { Target },
	range: number,
	filter: ((Target) -> boolean)?
): (Target?, number)
	local best: Target?, bestDistance, bestScore = nil, range, math.huge
	for _, target in targets do
		if filter and not filter(target) then
			continue
		end
		local distance = (flat(Moves.seen(m, target)) - flat(m.Position)).Magnitude
		-- Se queda con quien ya perseguía salvo que otro esté claramente más cerca.
		if m.Target == target.Player then
			distance *= 0.8
		end
		-- Quien lleva el timón no puede esquivar: antes van a por alguien que sí.
		local score = if target.Helm then distance * 2 + 12 else distance
		if distance < range and score < bestScore then
			best, bestDistance, bestScore = target, distance, score
		end
	end
	return best, bestDistance
end

-- Dónde estará alguien dentro de un momento si sigue corriendo igual. Quien pelea mira al bicho, así que al moverse
-- de lado va en círculo a su alrededor.
function Moves.leading(m: Monster, target: Target, seconds: number): Vector3
	local velocity = flat(target.Velocity)
	if velocity.Magnitude > 44 then
		velocity = velocity.Unit * 44 -- en pleno dash no cuenta más que corriendo
	end
	local offset = flat(target.Position - m.Position)
	local distance = offset.Magnitude
	if distance < 6 then
		return target.Position + velocity * seconds
	end
	local out = offset / distance
	local outward = velocity:Dot(out)
	local aside = velocity - out * outward
	local turn = math.min(aside.Magnitude * seconds / distance, 1.5)
	local way = out * math.cos(turn) + unit(aside) * math.sin(turn)
	return target.Position - offset + way * math.max(distance + outward * seconds, 0)
end

function Moves.kickFrom(m: Monster, target: Target, force: number, up: number): Vector3
	local away = unit(flat(target.Position - Monsters.worldPosition(m)))
	return away * force + UP * up
end

-- Daña a los jugadores en un radio alrededor de un punto del mundo.
function Moves.hurtAround(
	m: Monster?,
	targets: { Target },
	point: Vector3,
	radius: number,
	damage: number,
	force: number,
	up: number,
	burn: boolean?
)
	for _, target in targets do
		local offset = target.Position - point
		if flat(offset).Magnitude <= radius and math.abs(offset.Y) < radius * 0.7 + 4 then
			local away = unit(flat(offset))
			local hit = Health.damage(target.Player, damage, { From = point, Kick = away * force + UP * up })
			if hit and burn then
				Health.burn(target.Player)
			end
		end
	end
	return m
end

-- Cubierta -------------------------------------------------------------------------------------------

-- Media manga de la cubierta a esa altura de la eslora, sin contar la borda.
function Moves.deckHalf(z: number): number
	return SimWorld.beamAt(z) - 3
end

function Moves.clampToDeck(position: Vector3): Vector3
	local boiler = BoatConfig.Boiler
	local z = math.clamp(position.Z, -HALF_LENGTH + 4, HALF_LENGTH - 4)
	local half = Moves.deckHalf(z)
	local x = math.clamp(position.X, -half, half)
	if math.abs(x - boiler.X) < 7 and math.abs(z - boiler.Z) < 6 then
		z = boiler.Z - 6 -- la caldera no se atraviesa
	end
	return Vector3.new(x, BoatConfig.DeckY, z)
end

-- Caminar --------------------------------------------------------------------------------------------

-- Camina por el suelo rodeando agua, paredes y desniveles. Sube escalones bajos y se deja caer de los
-- altos (un tejado, un mostrador), salvo que vaya con cuidado. Devuelve false si no pudo.
function Moves.walk(m: Monster, direction: Vector3, speed: number, dt: number, careful: boolean?): boolean
	if m.OnBoat then
		m.Position = Moves.clampToDeck(m.Position + direction * speed * dt)
		return true
	end
	for _, turn in { 0, 0.7, -0.7, 1.4, -1.4 } do
		local heading = if turn == 0 then direction else CFrame.fromAxisAngle(UP, turn):VectorToWorldSpace(direction)
		local step = m.Position + heading * speed * dt
		local reach = Monsters.radius(m) * 0.6 + 1
		local ahead = m.Position + heading * reach
		local y = Monsters.groundAt(ahead.X, m.Position.Y, ahead.Z, nil, if careful then 5 else MAX_DROP)
		if y and y > -0.4 and y - m.Position.Y < 4.2 and not Monsters.blocked(m, heading, reach + 0.6) then
			step += Monsters.clearance(m, heading) * math.min(dt * 8, 1)
			local here = Monsters.groundAt(step.X, m.Position.Y, step.Z, nil, MAX_DROP) or y
			m.Position = Vector3.new(step.X, m.Position.Y + (here - m.Position.Y) * math.min(dt * 14, 1), step.Z)
			return true
		end
	end
	return false
end

-- Rutas por rampas y puertas, para alcanzar lo que está en lo alto o dentro de una casa. Solo se piden
-- cuando en línea recta no se llega, y pocas a la vez.
local AGENT = {
	AgentRadius = 2,
	AgentHeight = 5,
	AgentCanJump = false,
	WaypointSpacing = 10,
	Costs = { Water = math.huge },
}
local planning = 0

local function plan(m: Monster, goal: Vector3)
	local now = os.clock()
	if planning >= 3 or now < (m.Memory.PlanAt or 0) then
		return
	end
	m.Memory.PlanAt = now + 1.4 + math.random() * 0.8
	local y = Monsters.groundAt(goal.X, goal.Y, goal.Z, 0, 30)
	if not y then
		return
	end
	planning += 1
	task.spawn(function()
		local path = PathfindingService:CreatePath(AGENT)
		local ok = pcall(path.ComputeAsync, path, m.Position + UP, Vector3.new(goal.X, y + 1, goal.Z))
		planning -= 1
		if ok and path.Status == Enum.PathStatus.Success then
			m.Memory.Route, m.Memory.Next = path:GetWaypoints(), 2
		else
			m.Memory.Route = nil
			m.Memory.PlanAt = os.clock() + 4 -- ahí no se sube andando: que no insista
		end
	end)
end

-- ¿Se llega yendo derecho? No si hay una pared en medio, si está en alto o si lo tapa un techo. A lo que
-- queda un piso más abajo, al aire libre, se tiran.
local function direct(m: Monster, goal: Vector3, straight: Vector3): boolean
	local climb = goal.Y - 3 - m.Position.Y
	if climb > 5 or climb < -MAX_DROP or Monsters.blocked(m, unit(straight), straight.Magnitude) then
		return false
	end
	return climb > -5 or Workspace:Raycast(goal, UP * (3 - climb), SimWorld.solidParams) == nil
end

-- Hacia dónde andar para llegar a un punto: derecho si se puede; si no, por la ruta.
function Moves.toward(m: Monster, goal: Vector3): Vector3
	local straight = flat(goal - m.Position)
	if m.OnBoat then
		return straight
	end
	if direct(m, goal, straight) then
		m.Memory.Route = nil
		return straight
	end
	plan(m, goal)
	local route = m.Memory.Route :: { PathWaypoint }?
	while route do
		local point = route[m.Memory.Next]
		if not point then
			m.Memory.Route = nil
			break
		end
		local left = flat(point.Position - m.Position)
		if left.Magnitude > 2.5 then
			return left
		end
		m.Memory.Next += 1
	end
	return straight
end

-- Explosiones ----------------------------------------------------------------------------------------

-- Reacción en cadena: una explosión también daña a los demás bichos.
function Moves.chain(m: Monster, center: Vector3, radius: number)
	for _, other in Monsters.inRadius(center, radius) do
		if other ~= m and not other.Dead then
			task.delay(0.12, function()
				Monsters.damage(other, 60, {
					By = m.LastHitBy,
					Direction = unit(flat(Monsters.center(other) - center)),
					Knockback = 50,
					Lift = 40,
					Kind = "Chain",
				})
			end)
		end
	end
end

function Moves.explode(m: Monster, targets: { Target }, radius: number, damage: number, style: string)
	local center = Monsters.center(m)
	Monsters.event("Boom", center, radius, style)
	Moves.hurtAround(m, targets, center, radius, damage, 46, 34)
	Moves.chain(m, center, radius)
end

-- Lo que vuela ---------------------------------------------------------------------------------------

type Shot = {
	Id: number,
	Position: Vector3,
	Velocity: Vector3,
	Dies: number,
	Damage: number,
	Burn: boolean,
	Reach: number, -- a qué distancia te da
	Owner: number?, -- qué jefe la lanzó
}
-- OnLand sustituye al daño (la telaraña, que atrapa).
export type Lob = {
	At: Vector3, -- local al barco si OnBoat
	Lands: number,
	Radius: number,
	Damage: number,
	Burn: boolean,
	OnBoat: boolean,
	OnLand: (({ Target }, Vector3) -> ())?,
}
-- Kind = cómo se dibuja (client/View/MonsterView). Life = segundos que vuela.
export type ShotLook = { Kind: string?, Life: number?, Reach: number? }

local shots: { [number]: Shot } = {}
local lobs: { Lob } = {}
local nextShot = 0

-- Una bala recta. Se esquiva a un lado, con el dash o de un salto si va baja.
function Moves.fire(from: Vector3, velocity: Vector3, damage: number, burn: boolean, look: ShotLook?, owner: number?)
	nextShot = nextShot % 60000 + 1
	local life = if look then look.Life or 2.6 else 2.6
	shots[nextShot] = {
		Id = nextShot,
		Position = from,
		Velocity = velocity,
		Dies = os.clock() + life,
		Damage = damage,
		Burn = burn,
		Reach = if look then look.Reach or 2.6 else 2.6,
		Owner = owner,
	}
	Monsters.event("Shot", nextShot, from, velocity, burn, if look then look.Kind else nil, life)
end

-- Retira las balas de un jefe que ya no pelea.
function Moves.forget(owner: number)
	for id, shot in shots do
		if shot.Owner == owner then
			shots[id] = nil
			Monsters.event("ShotEnd", id, shot.Position)
		end
	end
end

-- Algo que cae en parábola: el círculo lo marca el cliente con el aviso "Lob".
function Moves.lob(lob: Lob)
	table.insert(lobs, lob)
end

function Moves.stepShots(targets: { Target }, dt: number)
	local now = os.clock()
	for id, shot in shots do
		local travel = shot.Velocity * dt
		local wall = Workspace:Raycast(shot.Position, travel, SimWorld.groundParams)
		local ended = wall ~= nil or now > shot.Dies
		shot.Position += travel
		for _, target in targets do
			local offset = target.Position - shot.Position
			if flat(offset).Magnitude < shot.Reach and math.abs(offset.Y) < 3.8 then
				local kick = unit(flat(shot.Velocity)) * 22 + UP * 16
				local hit = Health.damage(
					target.Player,
					shot.Damage,
					{ From = shot.Position - shot.Velocity * 0.2, Kick = kick }
				)
				if hit then
					ended = true
					if shot.Burn then
						Health.burn(target.Player)
					end
					break
				end
			end
		end
		if ended then
			shots[id] = nil
			Monsters.event("ShotEnd", id, shot.Position)
		end
	end
	for index = #lobs, 1, -1 do
		local lob = lobs[index]
		if now >= lob.Lands then
			table.remove(lobs, index)
			local point = lob.At
			if lob.OnBoat then
				local boat = Boat.Root
				if not boat then
					continue
				end
				point = boat.CFrame:PointToWorldSpace(lob.At)
			end
			if lob.OnLand then
				lob.OnLand(targets, point)
			else
				Moves.hurtAround(nil, targets, point, lob.Radius, lob.Damage, 34, 30, lob.Burn)
			end
		end
	end
end

return Moves
