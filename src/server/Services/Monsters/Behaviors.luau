--!strict
-- Qué hace cada tipo de bicho. Dos reglas de oro:
--   * TODO ataque avisa antes (Windup) y se puede esquivar.
--   * Nadie ataca el barco: los bichos suben a cubierta a por la tripulación.
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Boat = require(script.Parent.Parent.Boat)
local Health = require(script.Parent.Parent.Health)
local Types = require(script.Parent.Types)

type Monster = Types.Monster
type Target = Types.Target

local Pose = Types.Pose
local UP = Vector3.yAxis
local HALF_BEAM, HALF_LENGTH = BoatConfig.Hull.X / 2, BoatConfig.Hull.Z / 2
local AFLOAT = -BoatConfig.RideHeight - 0.6 -- a flor de agua, en coordenadas de la cubierta

local Monsters: Types.Core = nil :: any

local Behaviors = {}

function Behaviors.attach(core: Types.Core)
	Monsters = core
end

local function setState(m: Monster, state: string, pose: number?)
	Monsters.setState(m, state, pose)
end

type Shot = {
	Id: number,
	Position: Vector3,
	Velocity: Vector3,
	Dies: number,
	Damage: number,
	Burn: boolean,
}
type Lob = { At: Vector3, Lands: number, Radius: number, Damage: number, Burn: boolean, OnBoat: boolean }

local shots: { [number]: Shot } = {}
local lobs: { Lob } = {}
local nextShot = 0
local prey: { Target } = {} -- a quién se puede atacar en este instante

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function unit(v: Vector3): Vector3
	return if v.Magnitude > 0.01 then v.Unit else Vector3.new(0, 0, -1)
end

local function yawOf(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

local function face(m: Monster, direction: Vector3, dt: number, speed: number?)
	if direction.Magnitude < 0.05 then
		return
	end
	local difference = (yawOf(direction) - m.Yaw + math.pi) % (math.pi * 2) - math.pi
	m.Yaw += difference * math.min((speed or 10) * dt, 1)
end

local function age(m: Monster): number
	return os.clock() - m.StateAt
end

-- Posición del objetivo en el mismo sistema que el bicho (mundo o cubierta).
local function seen(m: Monster, target: Target): Vector3
	if m.OnBoat and Boat.Root then
		return (Boat.Root.CFrame:PointToObjectSpace(target.Position))
	end
	return target.Position
end

local function nearest(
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
		local distance = (flat(seen(m, target)) - flat(m.Position)).Magnitude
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

local function kickFrom(m: Monster, target: Target, force: number, up: number): Vector3
	local away = unit(flat(target.Position - Monsters.worldPosition(m)))
	return away * force + UP * up
end

-- Daña a los jugadores en un radio alrededor de un punto del mundo.
local function hurtAround(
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

-- Media manga de la cubierta a esa altura de la eslora, sin contar la borda.
local function deckHalf(z: number): number
	local outline = BoatConfig.Outline
	for index = 2, #outline do
		local front, back = outline[index - 1], outline[index]
		if z <= back.Y then
			local t = math.clamp((z - front.Y) / (back.Y - front.Y), 0, 1)
			return front.X + (back.X - front.X) * t - 3
		end
	end
	return outline[#outline].X - 3
end

local function clampToDeck(position: Vector3): Vector3
	local boiler = BoatConfig.Boiler
	local z = math.clamp(position.Z, -HALF_LENGTH + 4, HALF_LENGTH - 4)
	local half = deckHalf(z)
	local x = math.clamp(position.X, -half, half)
	if math.abs(x - boiler.X) < 7 and math.abs(z - boiler.Z) < 6 then
		z = boiler.Z - 6 -- la caldera no se atraviesa
	end
	return Vector3.new(x, BoatConfig.DeckY, z)
end

local MAX_DROP = 16 -- un piso: de más alto no se tiran

-- Camina por el suelo rodeando agua, paredes y desniveles. Sube escalones bajos y se deja caer de los
-- altos (un tejado, un mostrador), salvo que vaya con cuidado. Devuelve false si no pudo.
local function walk(m: Monster, direction: Vector3, speed: number, dt: number, careful: boolean?): boolean
	if m.OnBoat then
		m.Position = clampToDeck(m.Position + direction * speed * dt)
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
local function toward(m: Monster, goal: Vector3): Vector3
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

-- Reacción en cadena: una explosión también daña a los demás bichos.
local function chain(m: Monster, center: Vector3, radius: number)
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

local function explode(m: Monster, targets: { Target }, radius: number, damage: number, style: string)
	local center = Monsters.center(m)
	Monsters.event("Boom", center, radius, style)
	hurtAround(m, targets, center, radius, damage, 46, 34)
	chain(m, center, radius)
end

local function onDeck(target: Target): boolean
	return target.OnBoat
end

-- Pasa un bicho del mar a la cubierta (desde aquí su posición es relativa al barco), o al revés.
local function board(m: Monster, boat: BasePart)
	m.Position = boat.CFrame:PointToObjectSpace(m.Position)
	m.Yaw -= yawOf(boat.CFrame.LookVector)
	m.Push = Vector3.zero
	m.OnBoat = true
end

local function unboard(m: Monster, boat: BasePart)
	local position = boat.CFrame:PointToWorldSpace(m.Position)
	m.Position = Vector3.new(position.X, 0, position.Z)
	m.Yaw += yawOf(boat.CFrame.LookVector)
	m.Push = Vector3.zero
	m.OnBoat = false
end

-- Salto o trepada en curso hacia cubierta: mueve al bicho y lo pincha si hay púas en la borda.
-- Devuelve true al terminar.
local function crossing(m: Monster, duration: number, arc: number): boolean
	local t = math.min(age(m) / duration, 1)
	local from, to = m.Memory.From :: Vector3, m.Memory.To :: Vector3
	m.Push = Vector3.zero
	m.Position = from:Lerp(to, t) + UP * math.sin(t * math.pi) * arc
	if not m.Memory.Crossed and math.abs(m.Position.X) < HALF_BEAM + 1 then
		m.Memory.Crossed = true
		if Boat.number("Spikes") > 0 then
			Monsters.event("Spiked", m.Id)
			Monsters.damage(m, ShopConfig.Spikes.Damage, { By = m.LastHitBy, Kind = "Spikes" })
		end
	end
	return t >= 1 and not m.Dead
end

-- ¿Un golpe fuerte le corta lo que estuviera preparando?
function Behaviors.canStagger(m: Monster): boolean
	local kind, state = m.Def.Behavior, m.State
	return kind == "Chaser"
		or kind == "Lobber"
		or (kind == "Leaper" and state ~= "Leap" and state ~= "Swim")
		or (kind == "Boarder" and (state == "Windup" or state == "Deck" or state == "BiteWindup"))
end

function Behaviors.isAquatic(m: Monster): boolean
	local kind = m.Def.Behavior
	return kind == "Boarder" or kind == "Drifter"
end

function Behaviors.isImmune(m: Monster): boolean
	local kind, state = m.Def.Behavior, m.State
	return state == "Shield"
		or (kind == "Chaser" and state == "Fuse")
		or (kind == "Spouter" and (state == "Idle" or state == "Dive" or state == "Under"))
end

-- Una mina le quita las ganas de saltar.
function Behaviors.scare(m: Monster)
	if m.Def.Behavior == "Boarder" and not m.OnBoat then
		setState(m, "Retreat", Pose.Stun)
	end
end

function Behaviors.alert(m: Monster)
	if MonsterConfig.Bosses[m.Def.Behavior] then
		return
	end
	setState(m, if m.Def.Behavior == "Dummy" then "Idle" else "Alert", Pose.Idle)
	Monsters.event("Alert", m.Id)
end

local think: { [string]: (Monster, { Target }, number) -> () } = {}

function think.Dummy(m, _targets, dt)
	local offset = flat(m.Home - m.Position)
	if offset.Magnitude > 0.2 and m.Push.Magnitude < 2 then
		m.Position += offset * math.min(dt * 5, 1)
	end
	m.Yaw = math.pi / 2
end

-- De vuelta a su sitio, por la misma ruta de rampas si hace falta. Si se atasca, se queda donde está.
local function goHome(m: Monster, dt: number)
	local way = toward(m, m.Home + UP * 3)
	face(m, way, dt)
	if flat(m.Home - m.Position).Magnitude < 4 or age(m) > 12 then
		setState(m, "Idle", Pose.Idle)
	elseif not walk(m, unit(way), m.Speed, dt) then
		m.Pose = Pose.Idle
	else
		m.Pose = Pose.Move
	end
end

-- Cangrejos: persiguen y pegan con la pinza.
function think.Chaser(m, targets, dt)
	local now = os.clock()
	if m.State == "Idle" then
		local target = nearest(m, targets, m.Def.Aggro)
		if target and math.abs(target.Position.Y - m.Position.Y) < 26 and not target.OnBoat then
			m.Target = target.Player
			Behaviors.alert(m)
			return
		end
		-- Paseo tranquilo
		local goal = m.Memory.Wander
		if not goal or now > (m.Memory.WanderUntil or 0) then
			goal = m.Home + Vector3.new(math.random(-14, 14), 0, math.random(-14, 14))
			m.Memory.Wander = goal
			m.Memory.WanderUntil = now + math.random(2, 5)
		end
		local offset = flat(goal - m.Position)
		if offset.Magnitude > 2 then
			walk(m, offset.Unit, m.Speed * 0.35, dt, true)
			face(m, offset, dt)
			m.Pose = Pose.Move
		else
			m.Pose = Pose.Idle
		end
	elseif m.State == "Alert" then
		if age(m) > 0.35 then
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Chase" then
		local target, distance = nearest(m, targets, m.Def.Leash)
		if not target or flat(m.Position - m.Home).Magnitude > m.Def.Leash then
			setState(m, "Return", Pose.Move)
			return
		end
		m.Target = target.Player
		local goal = seen(m, target)
		local offset = flat(goal - m.Position)
		local reach = m.Def.Range * math.max(m.Scale, 0.8)
		-- A través de una pared no pega: primero tiene que llegar por la puerta.
		local open = distance < reach
			and math.abs(goal.Y - m.Position.Y) < 9
			and (m.OnBoat or not Monsters.blocked(m, unit(offset), offset.Magnitude))
		if open then
			face(m, offset, dt)
		end
		if open and now >= m.NextAttack then
			m.Aim = unit(offset)
			setState(m, "Windup", Pose.Windup)
			Monsters.event("Windup", m.Id, m.Def.Windup)
			return
		end
		if distance > reach * 0.7 or not open then
			-- Rodea un poco para no venir todos en fila; por una rampa o una puerta, casi nada.
			local way = unit(toward(m, goal))
			local side = way:Cross(UP) * math.sin(now * 1.3 + m.Id) * (if m.Memory.Route then 0.1 else 0.35)
			face(m, way, dt)
			m.Pose = if walk(m, unit(way + side), m.Speed, dt) then Pose.Move else Pose.Idle
		elseif distance < Monsters.radius(m) + 1.4 then
			-- Que no se te meta encima: se separa un poco mientras prepara el siguiente golpe.
			walk(m, -unit(offset), m.Speed * 0.6, dt)
			m.Pose = Pose.Move
		else
			m.Pose = Pose.Idle
		end
	elseif m.State == "Windup" then
		if age(m) >= m.Def.Windup then
			setState(m, "Strike", Pose.Attack)
			m.Memory.Struck = false
			Monsters.event("Strike", m.Id)
		end
	elseif m.State == "Strike" then
		if age(m) < 0.2 then
			walk(m, m.Aim, 52, dt)
			if not m.Memory.Struck then
				for _, target in targets do
					local offset = seen(m, target) - m.Position
					local close = flat(offset).Magnitude < Monsters.radius(m) + 5.5
					if close and math.abs(offset.Y - 3) < 6 and unit(flat(offset)):Dot(m.Aim) > 0.1 then
						m.Memory.Struck = true
						Health.damage(
							target.Player,
							m.Damage,
							{ From = Monsters.worldPosition(m), Kick = kickFrom(m, target, 34, 24) }
						)
					end
				end
			end
		else
			m.NextAttack = now + m.Def.Cooldown * (0.85 + math.random() * 0.4)
			setState(m, "Chase", Pose.Idle)
		end
	elseif m.State == "Stagger" then
		if age(m) > 0.5 and m.Air <= 0 then
			m.NextAttack = math.max(m.NextAttack, now + 0.35)
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Return" then
		goHome(m, dt)
	elseif m.State == "Fuse" then
		-- Variante magma: al morir se hincha y explota.
		if age(m) > 0.6 then
			explode(m, targets, m.Def.BlastRadius, m.Damage * 1.4, "Fire")
			Monsters.kill(m, m.LastHitBy)
		end
	end
end

local function fire(from: Vector3, velocity: Vector3, damage: number, burn: boolean)
	nextShot = nextShot % 60000 + 1
	shots[nextShot] =
		{ Id = nextShot, Position = from, Velocity = velocity, Dies = os.clock() + 2.6, Damage = damage, Burn = burn }
	Monsters.event("Shot", nextShot, from, velocity, burn)
end

-- Plantas: clavadas en el sitio, escupen semillas.
function think.Turret(m, targets, dt)
	local now = os.clock()
	local target, distance = nearest(m, targets, m.Def.Range)
	if m.State == "Idle" then
		if target and math.abs(target.Position.Y - m.Position.Y) < 40 then
			m.Target = target.Player
			Behaviors.alert(m)
		end
	elseif m.State == "Alert" then
		if age(m) > 0.5 then
			setState(m, "Chase", Pose.Idle)
		end
	elseif m.State == "Chase" then
		if not target then
			setState(m, "Idle", Pose.Idle)
			return
		end
		face(m, flat(target.Position - m.Position), dt, 6)
		if now >= m.NextAttack and distance < m.Def.Range then
			setState(m, "Windup", Pose.Windup)
			m.Target = target.Player
			Monsters.event("Windup", m.Id, m.Def.Windup)
		end
	elseif m.State == "Windup" then
		if target then
			face(m, flat(target.Position - m.Position), dt, 8)
		end
		if age(m) >= m.Def.Windup then
			if target then
				local mouth = m.Position + UP * (5.4 * m.Scale)
				local travel = (target.Position - mouth).Magnitude / m.Def.ShotSpeed
				local lead = target.Position + flat(target.Velocity) * travel * 0.45
				local direction = unit(lead - mouth)
				local burn = m.Tier >= 3
				local spread = if m.Variant.Trait == "Triple" then { -0.17, 0, 0.17 } else { 0 }
				for _, turn in spread do
					local heading = CFrame.fromAxisAngle(UP, turn):VectorToWorldSpace(direction)
					fire(mouth + heading * 2.5, heading * m.Def.ShotSpeed, m.Damage, burn)
				end
			end
			m.NextAttack = now + m.Def.Cooldown * (0.8 + math.random() * 0.4)
			setState(m, "Chase", Pose.Attack)
			Monsters.event("Strike", m.Id)
		end
	else
		setState(m, "Chase", Pose.Idle)
	end
end

-- Monos: guardan distancia y lanzan cocos en parábola.
function think.Lobber(m, targets, dt)
	local now = os.clock()
	if m.State == "Idle" then
		local target = nearest(m, targets, m.Def.Aggro)
		if target then
			m.Target = target.Player
			Behaviors.alert(m)
		else
			m.Pose = Pose.Idle
		end
	elseif m.State == "Alert" then
		if age(m) > 0.4 then
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Chase" then
		local target, distance = nearest(m, targets, m.Def.Leash)
		if not target or flat(m.Position - m.Home).Magnitude > m.Def.Leash then
			setState(m, "Return", Pose.Move)
			return
		end
		m.Target = target.Player
		local offset = flat(seen(m, target) - m.Position)
		local direction = unit(offset)
		face(m, offset, dt)
		if now >= m.NextAttack and distance < m.Def.Range then
			setState(m, "Windup", Pose.Windup)
			Monsters.event("Windup", m.Id, m.Def.Windup)
			return
		end
		local strafe = direction:Cross(UP) * (if math.sin(now * 0.7 + m.Id * 2) > 0 then 1 else -1)
		local heading = if distance < 26
			then unit(strafe * 0.5 - direction)
			elseif distance > 52 then direction
			else strafe
		walk(m, heading, m.Speed, dt)
		m.Pose = Pose.Move
	elseif m.State == "Windup" then
		if age(m) >= m.Def.Windup then
			local target = nearest(m, targets, m.Def.Leash)
			if target then
				local flight = 1.05
				local aim = target.Position + flat(target.Velocity) * 0.4
				-- Cae sobre lo primero que encuentre: a cubierto bajo un techo no te da.
				local y = Monsters.groundAt(aim.X, target.Position.Y, aim.Z, 40, 40) or 0
				local from = Monsters.worldPosition(m) + UP * (5 * m.Scale)
				local onBoat = target.OnBoat and Boat.Root ~= nil
				local at = Vector3.new(aim.X, y, aim.Z)
				if onBoat and Boat.Root then
					at = clampToDeck(Boat.Root.CFrame:PointToObjectSpace(target.Position))
				end
				local burn = m.Variant.Trait == "Fire"
				table.insert(lobs, {
					At = at,
					Lands = now + flight,
					Radius = m.Def.BlastRadius,
					Damage = m.Damage,
					Burn = burn,
					OnBoat = onBoat,
				})
				Monsters.event("Lob", from, at, flight, m.Def.BlastRadius, burn, onBoat)
			end
			m.NextAttack = now + m.Def.Cooldown * (0.8 + math.random() * 0.4)
			setState(m, "Chase", Pose.Attack)
			Monsters.event("Strike", m.Id)
		end
	elseif m.State == "Stagger" then
		if age(m) > 0.5 and m.Air <= 0 then
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Return" then
		goHome(m, dt)
	end
end

local function seaClear(position: Vector3): boolean
	return Monsters.groundAt(position.X, 0, position.Z, 12, 18) == nil
end

-- Tiburones: rodean el barco, avisan con la aleta y saltan a cubierta. Ahí muerden un rato y vuelven al
-- agua. A quien esté nadando lo embisten directamente.
local LEAP_TIME, DECK_TIME, MAX_ABOARD = 0.85, 9, 2
local LEAP_REACH = 46 -- la cubierta es larga: cae cerca de por donde saltó, no en la otra punta

-- Nunca hay más tiburones en cubierta que tripulantes para atenderlos.
local function deckIsFree(targets: { Target }): boolean
	local crew, aboard = 0, 0
	for _, target in targets do
		if target.OnBoat then
			crew += 1
		end
	end
	for _, other in Monsters.All do
		if other.Def.Behavior == "Boarder" and other.OnBoat then
			aboard += 1
		end
	end
	return aboard < math.min(crew, MAX_ABOARD)
end

local function boarderAboard(m: Monster, targets: { Target }, dt: number, boat: BasePart)
	local now = os.clock()
	if m.State == "Leap" then
		if crossing(m, LEAP_TIME, 17) then
			-- El planchazo: el círculo de la cubierta ya avisaba dónde caería.
			local point = boat.CFrame:PointToWorldSpace(m.Position)
			Monsters.event("Quake", point, 0.45)
			hurtAround(m, targets, point, 7.5, m.Damage * 0.6, 34, 30)
			m.Memory.Boarded = now
			m.NextAttack = now + 0.7
			setState(m, "Recover", Pose.Stun)
		end
		return
	elseif m.State == "LeapOut" then
		m.Memory.Crossed = true -- las púas solo pinchan a quien sube
		if crossing(m, 0.8, 11) then
			unboard(m, boat)
			Monsters.event("Splash", m.Position, 1)
			m.Memory.Wait = 3 + math.random() * 3
			setState(m, "Stalk", Pose.Move)
		end
		return
	end

	m.Position = clampToDeck(m.Position)
	if m.State == "Deck" then
		local target, distance = nearest(m, targets, 200, onDeck)
		if not target or now - m.Memory.Boarded > DECK_TIME then
			local side = if m.Position.X >= 0 then 1 else -1
			m.Memory.From = m.Position
			m.Memory.To = Vector3.new(side * (HALF_BEAM + 14 + math.random() * 8), AFLOAT, m.Position.Z)
			setState(m, "LeapOut", Pose.Air)
			return
		end
		m.Target = target.Player
		local offset = flat(seen(m, target) - m.Position)
		face(m, offset, dt, 6)
		if now >= m.NextAttack and distance < 26 then
			m.Aim = unit(offset)
			setState(m, "BiteWindup", Pose.Windup)
			Monsters.event("Line", m.Id, m.Position, m.Aim, 25, 9, 0.6, true)
			return
		end
		-- Fuera del agua se arrastra a coletazos.
		walk(m, unit(offset), 15, dt)
		m.Pose = Pose.Move
	elseif m.State == "BiteWindup" then
		if age(m) > 0.6 then
			m.Memory.Hit = {}
			setState(m, "Slide", Pose.Attack)
			Monsters.event("Strike", m.Id)
		end
	elseif m.State == "Slide" then
		walk(m, m.Aim, 46, dt)
		for _, target in targets do
			local offset = seen(m, target) - m.Position
			local close = flat(offset).Magnitude < 7 and math.abs(offset.Y - 3) < 7
			if target.OnBoat and close and not m.Memory.Hit[target.Player] then
				m.Memory.Hit[target.Player] = true
				Health.damage(
					target.Player,
					m.Damage,
					{ From = Monsters.worldPosition(m), Kick = kickFrom(m, target, 34, 30) }
				)
			end
		end
		if age(m) > 0.5 then
			m.NextAttack = now + m.Def.Cooldown * (0.8 + math.random() * 0.4)
			setState(m, "Recover", Pose.Stun)
		end
	else
		-- Recover, Stagger: boqueando en cubierta. El mejor momento para pegarle.
		if age(m) > 1 then
			setState(m, "Deck", Pose.Move)
		end
	end
end

-- Distancia del centro del barco a su borda en esa dirección.
local function hullEdge(boat: BasePart, direction: Vector3): number
	local d = boat.CFrame:VectorToObjectSpace(direction)
	return math.min(HALF_BEAM / math.max(math.abs(d.X), 0.01), HALF_LENGTH / math.max(math.abs(d.Z), 0.01))
end

-- Hacia el costado más cercano: apunta a la línea central del barco, no a su centro.
local function towardHull(boat: BasePart, position: Vector3): Vector3
	local point = boat.CFrame:PointToObjectSpace(position)
	local spine = Vector3.new(0, point.Y, math.clamp(point.Z, -HALF_LENGTH + 20, HALF_LENGTH - 12))
	return unit(flat(boat.CFrame:VectorToWorldSpace(spine - point)))
end

function think.Boarder(m, targets, dt)
	local boat = Boat.Root
	if not boat then
		Monsters.dispose(m)
		return
	end
	if m.OnBoat then
		boarderAboard(m, targets, dt, boat)
		return
	end
	local swimmer = nearest(m, targets, 130, function(target)
		return target.Swimming
	end)
	local boatVelocity = flat(boat.AssemblyLinearVelocity)
	local center = flat(boat.Position)
	local position = flat(m.Position)
	local goalPoint = if swimmer then flat(swimmer.Position) else center
	local toGoal = goalPoint - position
	if toGoal.Magnitude > m.Def.Leash then
		Monsters.dispose(m)
		return
	end
	if m.State == "Idle" then
		setState(m, "Stalk", Pose.Move)
		m.Memory.Side = if math.random() < 0.5 then 1 else -1
		m.Memory.Wait = 1.6 + math.random() * 1.8
	elseif m.State == "Stalk" then
		-- Gira alrededor, siguiéndole el paso al barco.
		local around = unit(position - goalPoint)
		local radius = if swimmer then 26 else hullEdge(boat, around) + 32
		local tangent = around:Cross(UP) * (m.Memory.Side or 1)
		local wanted = goalPoint + (around + tangent * 0.55).Unit * radius
		local base = if swimmer then Vector3.zero else boatVelocity
		local move = base + (wanted - position) * 1.8
		local limit = m.Speed * 0.75 + base.Magnitude
		if move.Magnitude > limit then
			move = move.Unit * limit
		end
		local step = position + move * dt
		if seaClear(step) then
			m.Position = Vector3.new(step.X, 0, step.Z)
		else
			m.Memory.Side = -(m.Memory.Side or 1)
			m.Position = Vector3.new(position.X + boatVelocity.X * dt, 0, position.Z + boatVelocity.Z * dt)
		end
		face(m, if (move - base).Magnitude > 4 then move else toGoal, dt, 6)
		m.Pose = Pose.Move
		local near = if swimmer then toGoal.Magnitude < 130 else Boat.hullDistance(position) < 60
		if age(m) > (m.Memory.Wait or 2) and near then
			local target = nearest(m, targets, 400, onDeck)
			if swimmer or target and deckIsFree(targets) then
				m.Target = if swimmer then swimmer.Player elseif target then target.Player else nil
				setState(m, "Windup", Pose.Windup)
				Monsters.event("Windup", m.Id, m.Def.Windup)
			else
				m.Memory.Wait += 0.8 -- la cubierta está llena, o no hay nadie a bordo
			end
		end
	elseif m.State == "Windup" then
		-- Se pega al costado para saltar.
		local gap = Boat.hullDistance(position)
		local close = boatVelocity + (if gap > 12 then towardHull(boat, position) * 28 else Vector3.zero)
		local step = position + (if swimmer then Vector3.zero else close) * dt
		m.Position = Vector3.new(step.X, 0, step.Z)
		face(m, toGoal, dt, 9)
		if age(m) < m.Def.Windup then
			return
		end
		if swimmer then
			setState(m, "Charge", Pose.Attack)
			Monsters.event("Strike", m.Id)
			return
		end
		local target = nearest(m, targets, 400, onDeck)
		if not target or not deckIsFree(targets) then
			setState(m, "Retreat", Pose.Move)
			return
		end
		Monsters.event("Splash", m.Position, 1)
		board(m, boat)
		m.Memory.From = m.Position
		local jump = flat(boat.CFrame:PointToObjectSpace(target.Position) - m.Position)
		if jump.Magnitude > LEAP_REACH then
			jump = jump.Unit * LEAP_REACH
		end
		m.Memory.To = clampToDeck(m.Position + jump)
		m.Memory.Crossed = false
		m.Yaw = yawOf(flat(m.Memory.To - m.Position))
		Monsters.event("Circle", m.Memory.To, 7.5, LEAP_TIME, true)
		setState(m, "Leap", Pose.Air)
	elseif m.State == "Charge" then
		local direction = unit(toGoal)
		local step = position + direction * m.Speed * dt
		if seaClear(step) then
			m.Position = Vector3.new(step.X, 0, step.Z)
		end
		face(m, direction, dt, 12)
		if swimmer and toGoal.Magnitude < 8 then
			Health.damage(swimmer.Player, m.Damage, { From = m.Position, Kick = kickFrom(m, swimmer, 40, 40) })
			setState(m, "Retreat", Pose.Move)
		elseif not swimmer or age(m) > 3 then
			setState(m, "Retreat", Pose.Move)
		end
	elseif m.State == "Retreat" then
		local away = unit(position - goalPoint)
		local step = position + (away * m.Speed * 0.6 + boatVelocity) * dt
		if seaClear(step) then
			m.Position = Vector3.new(step.X, 0, step.Z)
		end
		face(m, away, dt, 5)
		if age(m) > 1.1 then
			m.Memory.Wait = m.Def.Cooldown * (0.4 + math.random() * 0.5)
			m.Memory.Side = -(m.Memory.Side or 1)
			setState(m, "Stalk", Pose.Move)
		end
	else
		setState(m, "Retreat", Pose.Stun)
	end
end

-- Pirañas: siguen al barco, saltan a cubierta y muerden.
function think.Leaper(m, targets, dt)
	local now = os.clock()
	local boat = Boat.Root
	if not boat then
		Monsters.dispose(m)
		return
	end
	if m.State == "Idle" then
		-- Pasa a moverse con el barco desde ya.
		if not m.OnBoat then
			board(m, boat)
		end
		local side = if m.Position.X >= 0 then 1 else -1
		m.Memory.Side = side
		-- A la altura de quien vayan a morder: el barco es largo.
		local victim = nearest(m, targets, 400, onDeck)
		local z = (if victim then seen(m, victim).Z else 0) + math.random(-16, 16)
		m.Memory.Spot = Vector3.new(
			side * (HALF_BEAM + 9 + math.random() * 10),
			AFLOAT,
			math.clamp(z, -HALF_LENGTH + 12, HALF_LENGTH - 10)
		)
		m.Memory.Wait = 1.2 + math.random() * 2.6
		setState(m, "Swim", Pose.Move)
	elseif m.State == "Swim" then
		local spot = m.Memory.Spot :: Vector3
		m.Position = m.Position:Lerp(spot + Vector3.new(0, 0, math.sin(now * 2 + m.Id) * 4), math.min(dt * 1.6, 1))
		m.Position = Vector3.new(m.Position.X, AFLOAT, m.Position.Z)
		m.Yaw = if m.Memory.Side > 0 then math.pi / 2 else -math.pi / 2
		if age(m) > m.Memory.Wait and (flat(m.Position) - flat(spot)).Magnitude < 14 then
			m.Memory.From = m.Position
			local target = nearest(m, targets, 200, onDeck)
			local goal = if target then seen(m, target) else Vector3.new(0, 0, m.Position.Z)
			local z = math.clamp(goal.Z + math.random(-5, 5), m.Position.Z - 30, m.Position.Z + 30)
			m.Memory.To = clampToDeck(Vector3.new(goal.X + math.random(-5, 5), 0, z))
			setState(m, "Leap", Pose.Air)
			Monsters.event("Splash", Monsters.worldPosition(m), 0.6)
		end
	elseif m.State == "Leap" then
		if crossing(m, 0.95, 15) then
			m.NextAttack = now + 0.4
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Chase" or m.State == "Alert" then
		local target, distance = nearest(m, targets, 200, onDeck)
		if not target then
			m.Pose = Pose.Idle
			return
		end
		m.Target = target.Player
		local offset = flat(seen(m, target) - m.Position)
		face(m, offset, dt)
		if distance < m.Def.Range + 1 and now >= m.NextAttack then
			m.Aim = unit(offset)
			if m.Variant.Trait == "Explode" then
				setState(m, "Fuse", Pose.Windup)
				Monsters.event("Fuse", m.Id, 0.7, m.Def.BlastRadius)
			else
				setState(m, "Windup", Pose.Windup)
				Monsters.event("Windup", m.Id, m.Def.Windup)
			end
			return
		end
		-- Avanza a saltitos
		local hop = (now * 2.6 + m.Id * 0.37) % 1
		if hop < 0.6 then
			walk(m, unit(offset), m.Speed * 1.5, dt)
		end
		m.Air = math.max(0, math.sin(math.min(hop / 0.6, 1) * math.pi) * 2.2)
		m.Pose = Pose.Move
	elseif m.State == "Windup" then
		if age(m) >= m.Def.Windup then
			setState(m, "Strike", Pose.Attack)
			m.Memory.Struck = false
			Monsters.event("Strike", m.Id)
		end
	elseif m.State == "Strike" then
		if age(m) < 0.18 then
			walk(m, m.Aim, 46, dt)
			if not m.Memory.Struck then
				for _, target in targets do
					if
						target.OnBoat
						and (seen(m, target) - m.Position - UP * 3).Magnitude < Monsters.radius(m) + 3.6
					then
						m.Memory.Struck = true
						Health.damage(
							target.Player,
							m.Damage,
							{ From = Monsters.worldPosition(m), Kick = kickFrom(m, target, 16, 20) }
						)
					end
				end
			end
		else
			m.NextAttack = now + m.Def.Cooldown * (0.8 + math.random() * 0.5)
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Stagger" then
		m.Position = clampToDeck(m.Position)
		if age(m) > 0.45 and m.Air <= 0 then
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Fuse" then
		if age(m) > 0.7 then
			explode(m, targets, m.Def.BlastRadius, m.Damage * 1.8, "Fire")
			Monsters.kill(m, m.LastHitBy)
		end
	end
end

-- Medusas: flotan en tu camino. Si el barco las roza trepan por la borda y van, despacito, a por alguien
-- de la tripulación. Reventarlas de lejos no duele; de cerca, un poco.
function think.Drifter(m, targets, dt)
	local boat = Boat.Root
	if m.State == "Idle" then
		local best: Vector3?, bestDistance = nil, m.Def.Aggro
		local touching = false
		for _, target in targets do
			local distance = (target.Position - m.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = target.Position, distance
			end
			touching = touching or (distance < m.Def.Range and not target.OnBoat)
		end
		if best then
			local step = m.Position + unit(flat(best - m.Position)) * m.Speed * dt
			if seaClear(step) then
				m.Position = Vector3.new(step.X, 0, step.Z)
			end
		end
		m.Yaw += dt * 0.6
		m.Pose = Pose.Idle
		if touching then
			setState(m, "Fuse", Pose.Windup)
			Monsters.event("Fuse", m.Id, m.Def.Windup, m.Def.BlastRadius)
		elseif boat and Boat.hullDistance(m.Position) < 3 and nearest(m, targets, 400, onDeck) then
			board(m, boat)
			local side = if m.Position.X >= 0 then 1 else -1
			m.Memory.From = Vector3.new(m.Position.X, 0, m.Position.Z)
			m.Memory.To = clampToDeck(Vector3.new(side * (HALF_BEAM - 6), 0, m.Position.Z))
			m.Memory.Crossed = false
			setState(m, "Climb", Pose.Move)
			Monsters.event("Splash", Monsters.worldPosition(m), 0.6)
		elseif boat and m.Position.Z > boat.Position.Z + 320 then
			Monsters.dispose(m)
		end
	elseif m.State == "Climb" then
		if crossing(m, 1, 5) then
			setState(m, "Drift", Pose.Idle)
		end
	elseif m.State == "Drift" then
		local target, distance = nearest(m, targets, 200, onDeck)
		m.Yaw += dt * 0.6
		if target then
			m.Position = clampToDeck(m.Position + unit(flat(seen(m, target) - m.Position)) * m.Speed * 1.2 * dt)
		end
		if age(m) > 0.5 and target and distance < m.Def.Range or age(m) > 8 then
			setState(m, "Fuse", Pose.Windup)
			Monsters.event("Fuse", m.Id, m.Def.Windup, m.Def.BlastRadius)
		end
	elseif m.State == "Fuse" then
		if age(m) >= m.Def.Windup then
			explode(m, targets, m.Def.BlastRadius, m.Damage, "Shock")
			Monsters.kill(m, m.LastHitBy)
		end
	else
		setState(m, if m.OnBoat then "Drift" else "Idle", Pose.Idle)
	end
end

-- El mini jefe de Volcancito: vive en los charcos del cráter y salta de uno a otro por debajo.
-- Lanza globos de agua y, cada tercer ataque, un chorro recto que te manda por los aires.
function think.Spouter(m, targets, dt)
	local now = os.clock()
	local function inCrater(target: Target): boolean
		return flat(target.Position - m.Home).Magnitude < m.Def.Aggro and target.Position.Y > m.Home.Y - 10
	end
	local target = nearest(m, targets, 300, inCrater)
	local memory = m.Memory
	local function dive()
		setState(m, "Dive", Pose.Hidden)
		Monsters.event("Splash", m.Position + UP, 1.2)
	end
	if target then
		memory.Alone = 0
	elseif m.State ~= "Idle" then
		-- Se quedó sin nadie: se esconde y se recupera.
		memory.Alone = (memory.Alone or 0) + dt
		if memory.Alone > 6 then
			m.Health = m.MaxHealth
			m.Holder:SetAttribute("Health", m.Health)
			m.Holder:SetAttribute("Awake", false)
			setState(m, "Idle", Pose.Hidden)
			return
		end
	end
	local tired = m.Health < m.MaxHealth * 0.5 -- con media vida se apura un poco

	if m.State == "Idle" then
		m.Pose = Pose.Hidden
		if target then
			memory.Pool = memory.Pool or 1
			setState(m, "Under", Pose.Hidden)
			m.Holder:SetAttribute("Awake", true)
		end
	elseif m.State == "Dive" then
		if age(m) > 0.6 then
			-- Las burbujas avisan por qué charco va a salir.
			local pools = MonsterConfig.Pools
			memory.Pool = ((memory.Pool or 1) - 1 + math.random(1, #pools - 1)) % #pools + 1
			setState(m, "Under", Pose.Hidden)
		end
	elseif m.State == "Under" then
		if not memory.Bubbling then
			memory.Bubbling = true
			local spot = MonsterConfig.Pools[memory.Pool]
			m.Position = m.Home + Vector3.new(spot.X, 0, spot.Y)
			Monsters.event("Bubbles", m.Position, 1.1)
		end
		if age(m) > 1.1 then
			memory.Bubbling = false
			memory.Attacks = 0
			memory.Surface = m.Health
			setState(m, "Rise", Pose.Roar)
			Monsters.event("Roar", m.Id)
			Monsters.event("Splash", m.Position + UP, 1.4)
			hurtAround(m, targets, m.Position + UP * 2, 9, m.Damage * 0.4, 40, 60)
		end
	elseif m.State == "Rise" then
		if target then
			face(m, flat(target.Position - m.Position), dt, 6)
		end
		if age(m) > 0.9 then
			m.NextAttack = now + 0.4
			setState(m, "Fight", Pose.Idle)
		end
	elseif m.State == "Fight" then
		if not target then
			return
		end
		local offset = flat(target.Position - m.Position)
		face(m, offset, dt, 5)
		if memory.Attacks >= 4 or memory.Surface - m.Health > m.MaxHealth * 0.24 then
			dive()
		elseif now >= m.NextAttack then
			memory.Attacks += 1
			m.Aim = unit(offset)
			if memory.Attacks % 3 == 0 then
				setState(m, "JetWindup", Pose.Windup)
				Monsters.event("Line", m.Id, m.Position, m.Aim, m.Def.Range, 13, m.Def.Windup, false)
			else
				setState(m, "ThrowWindup", Pose.Windup)
				Monsters.event("Windup", m.Id, 0.45)
			end
		end
	elseif m.State == "ThrowWindup" then
		if age(m) > 0.45 then
			local count = if tired then 4 else 3
			for index = 1, count do
				-- Uno va directo a alguien; los demás caen alrededor.
				local victim = targets[(index - 1) % math.max(#targets, 1) + 1] or target
				if not victim then
					break
				end
				local spread = if index == 1 then 0 else 13
				local angle = math.random() * math.pi * 2
				local goal = victim.Position + flat(victim.Velocity) * 0.35
				local x, z = goal.X + math.cos(angle) * spread, goal.Z + math.sin(angle) * spread
				local y = Monsters.groundAt(x, victim.Position.Y, z, 6, 40) or m.Home.Y
				local at = Vector3.new(x, y, z)
				local flight = 1.05 + index * 0.12
				table.insert(lobs, {
					At = at,
					Lands = now + flight,
					Radius = m.Def.BlastRadius,
					Damage = m.Damage,
					Burn = false,
					OnBoat = false,
				})
				Monsters.event("Lob", Monsters.center(m) + UP * 4, at, flight, m.Def.BlastRadius, false, false, "Water")
			end
			Monsters.event("Strike", m.Id)
			m.NextAttack = now + m.Def.Cooldown * (if tired then 0.75 else 1)
			setState(m, "Fight", Pose.Attack)
		end
	elseif m.State == "JetWindup" then
		if age(m) > m.Def.Windup then
			setState(m, "Jet", Pose.Attack)
			memory.Hit = {}
			Monsters.event("Jet", m.Id, m.Position + UP * 5, m.Aim, m.Def.Range, 13, 0.55)
		end
	elseif m.State == "Jet" then
		for _, other in targets do
			local offset = flat(other.Position - m.Position)
			local along = offset:Dot(m.Aim)
			local aside = (offset - m.Aim * along).Magnitude
			local inside = along > 0 and along < m.Def.Range and aside < 7.5
			if inside and math.abs(other.Position.Y - m.Position.Y) < 12 and not memory.Hit[other.Player] then
				memory.Hit[other.Player] = true
				Health.damage(
					other.Player,
					m.Damage * 0.8,
					{ From = m.Position, Kick = m.Aim * 34 + UP * 112, Kind = "Water" }
				)
			end
		end
		if age(m) > 0.55 then
			m.NextAttack = now + m.Def.Cooldown * 1.3
			setState(m, "Fight", Pose.Stun)
		end
	else
		setState(m, "Fight", Pose.Idle)
	end
end

-- Rey Cangrejo: pinzazo, embestida, salto con onda y refuerzos.
function think.King(m, targets, dt)
	local now = os.clock()
	local arena = 40
	local function inArena(target: Target): boolean
		return flat(target.Position - m.Home).Magnitude < arena + 14 and target.Position.Y > m.Home.Y - 12
	end
	local target, distance = nearest(m, targets, 200, inArena)
	if m.State == "Idle" then
		m.Pose = Pose.Idle
		if target and distance < 46 then
			setState(m, "Intro", Pose.Roar)
			Monsters.event("Roar", m.Id)
			m.Holder:SetAttribute("Awake", true)
		end
		return
	end
	if not target and m.State ~= "Jump" and m.State ~= "Charge" then
		-- Todos huyeron o cayeron: vuelve al trono y se cura.
		m.Memory.Alone = (m.Memory.Alone or 0) + dt
		if m.Memory.Alone > 6 then
			m.Memory.Alone = 0
			m.Position = m.Home
			m.Health = m.MaxHealth
			m.Memory.Phase = 0
			m.Holder:SetAttribute("Health", m.Health)
			m.Holder:SetAttribute("Awake", false)
			setState(m, "Idle", Pose.Idle)
		end
		m.Pose = Pose.Idle
		return
	end
	m.Memory.Alone = 0

	local phase = m.Memory.Phase or 0
	local ratio = m.Health / m.MaxHealth
	if (phase == 0 and ratio < 0.66 or phase == 1 and ratio < 0.33) and m.State == "Chase" then
		m.Memory.Phase = phase + 1
		setState(m, "Shield", Pose.Roar)
		Monsters.event("Roar", m.Id)
		for index = 1, 2 + Monsters.CrewSize // 2 do
			local angle = index * 2.1
			local spot = m.Home + Vector3.new(math.cos(angle) * 20, 0, math.sin(angle) * 20)
			local y = Monsters.groundAt(spot.X, m.Home.Y, spot.Z) or m.Home.Y
			local minion = Monsters.spawn(
				"cangrejo",
				math.max(m.Tier - 1, 1),
				Vector3.new(spot.X, y, spot.Z),
				{ Group = m.Group, Minion = true, Scale = 0.75, HealthScale = 0.6 }
			)
			if minion then
				Monsters.event("Splash", spot, 0.8)
			end
		end
		return
	end

	if m.State == "Intro" then
		if age(m) > 1.5 then
			setState(m, "Chase", Pose.Move)
			m.NextAttack = now + 0.6
		end
	elseif m.State == "Shield" then
		if age(m) > 1.8 then
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Chase" and target then
		local offset = flat(target.Position - m.Position)
		face(m, offset, dt, 5)
		if now >= m.NextAttack then
			local roll = math.random()
			m.Aim = unit(offset)
			if distance < m.Def.Range + 6 and roll < 0.6 then
				setState(m, "ClawWindup", Pose.Windup)
				Monsters.event("Cone", m.Id, m.Position, m.Aim, 24, 0.6)
			elseif roll < 0.55 then
				setState(m, "ChargeWindup", Pose.Windup)
				Monsters.event("Line", m.Id, m.Position, m.Aim, 58, 14, 0.8)
			else
				m.Memory.From = m.Position
				local goal = flat(target.Position)
				local fromHome = goal - flat(m.Home)
				if fromHome.Magnitude > arena - 8 then
					goal = flat(m.Home) + fromHome.Unit * (arena - 8)
				end
				local y = Monsters.groundAt(goal.X, m.Home.Y, goal.Z, 12, 24) or m.Home.Y
				m.Memory.To = Vector3.new(goal.X, y, goal.Z)
				setState(m, "Jump", Pose.Air)
				Monsters.event("Circle", m.Memory.To, m.Def.BlastRadius, 1.05)
			end
			return
		end
		if distance > 11 then
			walk(m, unit(offset), m.Speed, dt)
			m.Pose = Pose.Move
		else
			m.Pose = Pose.Idle
		end
	elseif m.State == "ClawWindup" then
		if age(m) > 0.6 then
			setState(m, "Recover", Pose.Attack)
			Monsters.event("Strike", m.Id)
			Monsters.event("Quake", m.Position + m.Aim * 12, 0.5)
			for _, other in targets do
				local offset = flat(other.Position - m.Position)
				local close = offset.Magnitude < 25 and math.abs(other.Position.Y - m.Position.Y) < 12
				if close and (offset.Magnitude < 9 or unit(offset):Dot(m.Aim) > 0.45) then
					Health.damage(other.Player, m.Damage, { From = m.Position, Kick = kickFrom(m, other, 60, 34) })
				end
			end
		end
	elseif m.State == "ChargeWindup" then
		if age(m) > 0.8 then
			setState(m, "Charge", Pose.Attack)
			m.Memory.Hit = {}
			Monsters.event("Strike", m.Id)
		end
	elseif m.State == "Charge" then
		local ahead = m.Position + m.Aim * 88 * dt
		local inside = flat(ahead - m.Home).Magnitude < arena
		if inside then
			walk(m, m.Aim, 88, dt)
		end
		for _, other in targets do
			local offset = other.Position - m.Position
			if not m.Memory.Hit[other.Player] and flat(offset).Magnitude < 11 and math.abs(offset.Y) < 11 then
				m.Memory.Hit[other.Player] = true
				Health.damage(other.Player, m.Damage * 1.2, { From = m.Position, Kick = kickFrom(m, other, 74, 48) })
			end
		end
		if age(m) > 0.7 or not inside then
			setState(m, "Recover", Pose.Stun)
		end
	elseif m.State == "Jump" then
		local t = math.min(age(m) / 1.05, 1)
		local from, to = m.Memory.From :: Vector3, m.Memory.To :: Vector3
		m.Position = from:Lerp(to, t) + UP * math.sin(t * math.pi) * 30
		if t >= 1 then
			m.Position = to
			setState(m, "Recover", Pose.Stun)
			Monsters.event("Ring", to, 46, 0.95)
			hurtAround(m, targets, to, m.Def.BlastRadius, m.Damage * 1.3, 58, 46)
			-- Onda expansiva: se esquiva saltando.
			m.Memory.RingAt = now
			m.Memory.RingHit = {}
		end
	elseif m.State == "Recover" then
		if age(m) > 0.9 then
			m.NextAttack = now + m.Def.Cooldown * (if ratio < 0.33 then 0.4 else 0.75)
			setState(m, "Chase", Pose.Move)
		end
	else
		setState(m, "Chase", Pose.Move)
	end

	local ringAt = m.Memory.RingAt
	if ringAt then
		local radius = 14 + (now - ringAt) / 0.95 * 32
		if radius > 46 then
			m.Memory.RingAt = nil
		else
			local center = m.Memory.To :: Vector3
			for _, other in targets do
				local offset = other.Position - center
				local grounded = other.Root:GetAttribute("Air") ~= true
				if
					grounded
					and not m.Memory.RingHit[other.Player]
					and math.abs(flat(offset).Magnitude - radius) < 3.2
					and math.abs(offset.Y) < 8
				then
					m.Memory.RingHit[other.Player] = true
					Health.damage(
						other.Player,
						m.Damage * 0.8,
						{ From = center, Kick = unit(flat(offset)) * 40 + UP * 40 }
					)
				end
			end
		end
	end
end

function Behaviors.step(m: Monster, targets: { Target }, dt: number)
	prey = targets
	-- Dormidos si no hay nadie cerca.
	if
		m.State == "Idle"
		and not m.OnBoat
		and m.Def.Behavior ~= "Dummy"
		and m.Def.Behavior ~= "Boarder"
		and m.Def.Behavior ~= "Leaper"
	then
		local close = false
		for _, target in targets do
			if (target.Position - m.Position).Magnitude < MonsterConfig.ActivationDistance then
				close = true
				break
			end
		end
		if not close then
			return
		end
	end
	think[m.Def.Behavior](m, targets, dt)
end

function Behaviors.stepShots(targets: { Target }, dt: number)
	local now = os.clock()
	for id, shot in shots do
		local travel = shot.Velocity * dt
		local wall = Workspace:Raycast(shot.Position, travel, SimWorld.groundParams)
		local ended = wall ~= nil or now > shot.Dies
		shot.Position += travel
		for _, target in targets do
			local offset = target.Position - shot.Position
			if flat(offset).Magnitude < 2.6 and math.abs(offset.Y) < 3.8 then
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
			hurtAround(nil, targets, point, lob.Radius, lob.Damage, 34, 30, lob.Burn)
		end
	end
end

-- Lo que pasa justo al morir (dividirse, mecha...). true = todavía no muere.
function Behaviors.onLastBreath(m: Monster): boolean
	if m.Def.Behavior == "Chaser" and m.Variant.Trait == "Explode" and not m.Minion and m.State ~= "Fuse" then
		setState(m, "Fuse", Pose.Windup)
		Monsters.event("Fuse", m.Id, 0.6, m.Def.BlastRadius)
		return true
	end
	return false
end

function Behaviors.onDeath(m: Monster)
	if m.Variant.Trait == "Split" and not m.Minion then
		for side = -1, 1, 2 do
			local mini = Monsters.spawn(
				m.Species,
				m.Tier,
				m.Position + Vector3.new(side * 3, 0, 0),
				{ Group = m.Group, Minion = true, Scale = 0.55, HealthScale = 0.3, State = "Alert" }
			)
			if mini then
				mini.Speed *= 1.3
				mini.AirVelocity = 46
				mini.Air = 0.5
				mini.Push = Vector3.new(side * 40, 0, 0)
			end
		end
	elseif m.Def.Behavior == "Drifter" and m.State ~= "Fuse" then
		-- Reventada antes de tiempo: explota donde está, y a la tripulación solo le duele muy de cerca.
		local center = Monsters.center(m)
		Monsters.event("Boom", center, m.Def.BlastRadius, "Shock")
		hurtAround(m, prey, center, 6, m.Damage * 0.4, 26, 22)
		chain(m, center, m.Def.BlastRadius)
	end
end

return Behaviors
