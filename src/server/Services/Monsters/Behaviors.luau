--!strict
-- Qué hace cada tipo de bicho. Dos reglas de oro:
--   * TODO ataque avisa antes (Windup) y se puede esquivar.
--   * Nadie ataca el barco: los bichos suben a cubierta a por la tripulación.
-- Los bichos de siempre llevan el nombre del animal que imitan. Lo que se ve es un trasto del puerto (View/Flotsam):
-- cangrejo = nasa, planta = bocina de barco, coquero = impermeable, tiburon = bote de remos, piranha = bota,
-- medusa = paraguas, arana = lámpara de araña, aranita = candelabro y gallina = el cofre que huye.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local Boat = require(script.Parent.Parent.Boat)
local Health = require(script.Parent.Parent.Health)
local Profiles = require(script.Parent.Parent.Profiles)
local Bosses = require(script.Parent.Bosses)
local Fight = require(script.Parent.Fight)
local Moves = require(script.Parent.Moves)
local Ring = require(script.Parent.Ring)
local State = require(script.Parent.Parent.State)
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
	Moves.attach(core)
	Bosses.attach(core)
end

local function setState(m: Monster, state: string, pose: number?)
	Monsters.setState(m, state, pose)
end

local prey: { Target } = {} -- a quién se puede atacar en este instante

local flat, unit, yawOf, face, age = Moves.flat, Moves.unit, Moves.yawOf, Moves.face, Moves.age
local seen, nearest, leading, kickFrom = Moves.seen, Moves.nearest, Moves.leading, Moves.kickFrom
local hurtAround, chain, explode = Moves.hurtAround, Moves.chain, Moves.explode
local clampToDeck, walk, toward = Moves.clampToDeck, Moves.walk, Moves.toward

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
		or kind == "Louse"
		or kind == "Lobber"
		or (kind == "Pouncer" and state ~= "Pounce")
		or (kind == "Leaper" and state ~= "Leap" and state ~= "Swim")
		or (kind == "Boarder" and (state == "Windup" or state == "Deck" or state == "BiteWindup"))
end

function Behaviors.isAquatic(m: Monster): boolean
	local kind = m.Def.Behavior
	return kind == "Boarder" or kind == "Drifter"
end

function Behaviors.isImmune(m: Monster): boolean
	local fight = Bosses.of(m)
	if fight then
		return fight.Immune
	end
	local kind, state = m.Def.Behavior, m.State
	return m.Memory.Shut == true
		or state == "Shield"
		or (kind == "Chaser" and state == "Fuse")
		or (kind == "Widow" and (state == "Idle" or state == "Intro"))
end

-- Le han disparado sin poder hacerle nada: algunos jefes se despiertan así.
function Behaviors.provoke(m: Monster)
	local fight = Bosses.of(m)
	if fight then
		fight.Provoked = true
	end
end

-- Vida de la que no baja hasta que empiece el siguiente tramo de su pelea.
function Behaviors.floor(m: Monster): number
	local fight = Bosses.of(m)
	return if fight then fight.Floor else 0
end

-- El punto débil de los jefes solo está a la vista a ratos. El de los demás, siempre.
function Behaviors.canCrit(m: Monster): boolean
	local fight = Bosses.of(m)
	if fight then
		return fight.Open
	end
	return m.Def.Behavior ~= "Widow" or m.State == "Rest"
end

-- Por cuánto se multiplica un golpe. A la Viuda el casco la cubre de frente, y la barriga le duele más que nada.
-- Una telaraña no la rompe quien está dentro.
function Behaviors.guard(m: Monster, info: Types.DamageInfo): number
	local fight = Bosses.of(m)
	if fight then
		return fight.Soft * (if fight.Plan.Guard then fight.Plan.Guard(fight, info) else 1)
	end
	local kind = m.Def.Behavior
	if kind == "Web" then
		return if info.By and info.By == m.Memory.Owner then 0 else 1
	elseif kind == "Marionette" then
		return if info.Fire then BossConfig.piojeza.Theatre.Fire else 1
	elseif kind ~= "Widow" then
		return 1
	elseif m.State == "Rest" then
		return MonsterConfig.Widow.Belly
	end
	local ahead = Vector3.new(-math.sin(m.Yaw), 0, -math.cos(m.Yaw))
	local blocked = info.Direction ~= nil and flat(info.Direction):Dot(ahead) < -0.4
	return if blocked then MonsterConfig.Widow.Helmet else 1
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

-- Paseo tranquilo por su zona, hasta que ve a alguien.
local function roam(m: Monster, targets: { Target }, dt: number)
	local now = os.clock()
	local target = nearest(m, targets, m.Def.Aggro)
	if target and math.abs(target.Position.Y - m.Position.Y) < 26 and not target.OnBoat then
		m.Target = target.Player
		Behaviors.alert(m)
		return
	end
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
end

-- Cuánto avisa antes de pegar. Los secuaces de un jefe, algo más: ya hay bastante que mirar.
local function notice(m: Monster): number
	return m.Memory.Windup or m.Def.Windup
end

-- Nasas (cangrejo): persiguen y pegan con la pinza.
function think.Chaser(m, targets, dt)
	local now = os.clock()
	if m.State == "Idle" then
		roam(m, targets, dt)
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
			Monsters.event("Windup", m.Id, notice(m))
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
		if age(m) >= notice(m) then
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
		-- La que lleva un tonel con su mecha: al morir se hincha y explota.
		if age(m) > 0.6 then
			explode(m, targets, m.Def.BlastRadius, m.Damage * 1.4, "Ember")
			Monsters.kill(m, m.LastHitBy)
		end
	end
end

-- El cofre que huye (gallina): no pega a nadie. Corre a trompicones, con cada golpe suelta monedas para toda la tripulación y, si
-- no lo revientan a tiempo, escarba y desaparece.
local FLIGHT = MonsterConfig.Runaway
local COMPASS = 12

local function sailors(): { Player }
	local list: { Player } = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InVoyage") then
			table.insert(list, player)
		end
	end
	return list
end

-- Suelta lo que toque por lo que lleva perdido (1 = todo).
local function shed(m: Monster, lost: number)
	local due = math.min(math.floor(lost * (FLIGHT.Drops + 1)), FLIGHT.Drops) - (m.Memory.Shed or 0)
	if due <= 0 then
		return
	end
	m.Memory.Shed = (m.Memory.Shed or 0) + due
	local coins = math.max(1, FLIGHT.Spill * due * MonsterConfig.Tiers[m.Tier].Coins)
	for _, player in sailors() do
		Profiles.addCoins(player, coins, Monsters.center(m))
	end
end

-- Por dónde tirar: lejos de quien lo persigue, sin dar media vuelta porque sí, y por donde haya suelo y no tope con nada.
local function escape(m: Monster, from: Vector3): Vector3
	local away = unit(flat(m.Position - from))
	local best, high = away, -math.huge
	for index = 0, COMPASS - 1 do
		local way = CFrame.fromAxisAngle(UP, index / COMPASS * math.pi * 2):VectorToWorldSpace(away)
		local ahead = m.Position + way * FLIGHT.Look
		local y = Monsters.groundAt(ahead.X, m.Position.Y, ahead.Z, nil, 16)
		if not y or y < 1 or y - m.Position.Y > 5 or Monsters.blocked(m, way, FLIGHT.Look) then
			continue
		end
		local lost = math.max(flat(ahead - m.Home).Magnitude - FLIGHT.Roam, 0)
		local score = way:Dot(away) + way:Dot(m.Aim) * 0.6 - lost * 0.06 + math.random() * 0.3
		if score > high then
			best, high = way, score
		end
	end
	return best
end

function think.Runaway(m, targets, dt)
	local now = os.clock()
	if m.State == "Idle" then
		roam(m, targets, dt)
		return
	end
	local target, distance = nearest(m, targets, m.Def.Leash)
	shed(m, 1 - m.Health / m.MaxHealth)
	if m.State == "Alert" then
		-- Un respingo, mirando a quien lo ha encontrado
		m.Pose = Pose.Roar
		if target then
			face(m, flat(target.Position - m.Position), dt)
		end
		if age(m) > 0.6 then
			m.Memory.Until = now + FLIGHT.Seconds
			setState(m, "Run", Pose.Flee)
			State.noticeAll(sailors(), "A Chicken Chest! Crack it open before it runs off!", "Good")
		end
	elseif m.State == "Dig" then
		if now > (m.Memory.Puff or 0) then
			m.Memory.Puff = now + 0.35
			Monsters.event("Quake", m.Position, 0.05)
		end
		if age(m) > FLIGHT.Dig then
			State.noticeAll(sailors(), "The Chicken Chest buried itself. Bawk! Maybe next time...", "Info")
			Monsters.dispose(m)
		end
	elseif now > m.Memory.Until then
		setState(m, "Dig", Pose.Dive)
	elseif m.State == "Rest" then
		if age(m) > FLIGHT.Rest then
			setState(m, "Run", Pose.Flee)
			Monsters.event("Alert", m.Id)
			m.Memory.Turn = 0
		end
	else
		if age(m) > FLIGHT.Run then
			setState(m, "Rest", Pose.Rest)
			return
		end
		if target and now > (m.Memory.Turn or 0) then
			m.Memory.Turn = now + 0.35
			m.Aim = escape(m, target.Position)
		end
		face(m, m.Aim, dt, 14)
		local pace = if distance < FLIGHT.Near then 1 else 0.55
		if not walk(m, m.Aim, m.Speed * pace, dt) then
			m.Memory.Turn = 0
		end
	end
end

-- Piojitos: se suben a un cañón y lo atascan a mordiscos. Si alguien se les acerca, bajan a morderle. A quien lleva el
-- timón lo dejan en paz: desde ahí no podría ni apuntarles.
local PERCH = UP * 4.2 -- lo alto de un cañón
local HOP = 0.4 -- segundos que tarda en subir o en bajar

local function freeCannon(m: Monster): number?
	local best: number?, gap = nil, math.huge
	for slot, spot in BoatConfig.CannonSlots do
		local taken = false
		for _, other in Monsters.All do
			taken = taken or (other ~= m and other.Memory.Slot == slot)
		end
		local distance = (spot - m.Position).Magnitude
		if not taken and distance < gap then
			best, gap = slot, distance
		end
	end
	return best
end

local function vault(m: Monster, to: Vector3)
	m.Memory.From, m.Memory.To = m.Position, to
	setState(m, "Hop", Pose.Air)
end

function think.Louse(m, targets, dt)
	local memory = m.Memory
	local crew: { Target } = {}
	for _, target in targets do
		if not target.Helm then
			table.insert(crew, target)
		end
	end
	if m.State == "Hop" then
		local t = math.min(age(m) / HOP, 1)
		m.Push = Vector3.zero
		m.Position = (memory.From :: Vector3):Lerp(memory.To, t) + UP * math.sin(t * math.pi) * 5
		if t >= 1 then
			setState(m, if memory.Slot then "Jam" else "Chase", if memory.Slot then Pose.Roar else Pose.Move)
		end
		return
	elseif m.State == "Jam" then
		m.Push = Vector3.zero
		if nearest(m, crew, 11) then
			memory.Slot = nil
			vault(m, clampToDeck(m.Position * Vector3.new(0.6, 1, 1)))
		end
		return
	elseif m.State == "Stagger" and m.Position.Y > BoatConfig.DeckY + 0.5 then
		-- De un buen golpe, abajo
		memory.Slot = nil
		m.Air += m.Position.Y - BoatConfig.DeckY
		m.Position = clampToDeck(m.Position * Vector3.new(0.7, 1, 1))
	end
	local busy = m.State ~= "Chase"
	if not busy and not nearest(m, crew, 18) then
		memory.Slot = memory.Slot or freeCannon(m)
		local slot = memory.Slot and BoatConfig.CannonSlots[memory.Slot]
		local offset = if slot then flat(slot - m.Position) else Vector3.zero
		if slot and offset.Magnitude < 6 then
			m.Yaw = yawOf(Vector3.new(-slot.X, 0, 0)) -- de cara a la mecha
			vault(m, slot + PERCH)
		elseif slot then
			face(m, offset, dt)
			walk(m, offset.Unit, m.Speed, dt)
			m.Pose = Pose.Move
		else
			m.Pose = Pose.Idle
		end
		return
	end
	memory.Slot = nil
	think.Chaser(m, crew, dt)
end

-- Lámparas de araña (arana) y candelabros (aranita): corren hacia ti, se agachan, saltan al círculo que marcan y
-- descansan un momento.
local POUNCE = 0.42 -- segundos en el aire

function think.Pouncer(m, targets, dt)
	local now = os.clock()
	if m.State == "Idle" then
		roam(m, targets, dt)
	elseif m.State == "Alert" then
		if age(m) > 0.35 and m.Air <= 0 then
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Chase" then
		local target, distance = nearest(m, targets, m.Def.Leash)
		if not target or flat(m.Position - m.Home).Magnitude > m.Def.Leash then
			setState(m, "Return", Pose.Move)
			return
		end
		m.Target = target.Player
		local goal = target.Position
		local offset = flat(goal - m.Position)
		local open = distance < m.Def.Range
			and math.abs(goal.Y - m.Position.Y) < 14
			and not Monsters.blocked(m, unit(offset), offset.Magnitude)
		if open and now >= m.NextAttack then
			-- Se adelanta un poco a quien corre, si no hay nada en medio.
			local spot = leading(m, target, 0.45)
			local jump = flat(spot - m.Position)
			if Monsters.blocked(m, unit(jump), jump.Magnitude) then
				spot, jump = goal, offset
			end
			local y = Monsters.groundAt(spot.X, spot.Y, spot.Z, 2, 18)
			if y and y > -0.4 then
				m.Aim = unit(jump)
				m.Memory.To = Vector3.new(spot.X, y, spot.Z)
				setState(m, "Crouch", Pose.Windup)
				Monsters.event("Windup", m.Id, m.Def.Windup)
				Monsters.event("Circle", m.Memory.To, m.Def.BlastRadius, m.Def.Windup + POUNCE)
				return
			end
		end
		-- De cerca, mientras no le toca saltar, da vueltas alrededor sin meterse encima.
		local way = unit(toward(m, goal))
		local side = way:Cross(UP) * (if m.Id % 2 == 0 then 1 else -1)
		local near = open and distance < 15
		local heading = if not near
			then way + side * (if m.Memory.Route then 0.1 else 0.3)
			elseif distance < 8 then side - way
			else side
		face(m, if open then offset else way, dt)
		m.Pose = if walk(m, unit(heading), m.Speed * (if near then 0.6 else 1), dt) then Pose.Move else Pose.Idle
	elseif m.State == "Crouch" then
		face(m, m.Aim, dt, 14)
		if age(m) >= m.Def.Windup then
			m.Memory.From = m.Position
			setState(m, "Pounce", Pose.Air)
		end
	elseif m.State == "Pounce" then
		local t = math.min(age(m) / POUNCE, 1)
		local from, to = m.Memory.From :: Vector3, m.Memory.To :: Vector3
		m.Push = Vector3.zero
		m.Position = from:Lerp(to, t) + UP * math.sin(t * math.pi) * 9
		if t >= 1 then
			hurtAround(m, targets, to, m.Def.BlastRadius, m.Damage, 24, 20)
			m.NextAttack = now + m.Def.Cooldown * (0.85 + math.random() * 0.4)
			setState(m, "Settle", Pose.Attack)
			Monsters.event("Strike", m.Id)
		end
	elseif m.State == "Settle" then
		if age(m) > 0.8 then
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Stagger" then
		if age(m) > 0.5 and m.Air <= 0 then
			m.NextAttack = math.max(m.NextAttack, now + 0.35)
			setState(m, "Chase", Pose.Move)
		end
	elseif m.State == "Return" then
		goHome(m, dt)
	end
end

-- Bocinas de barco (planta): clavadas en el sitio, escupen bolas de vapor.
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
					Moves.fire(mouth + heading * 2.5, heading * m.Def.ShotSpeed, m.Damage, burn)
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

-- Impermeables (coquero): guardan distancia y lanzan boyas en parábola.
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
				local burn = m.Variant.Trait == "Fire" and not m.Memory.Chief
				Moves.lob({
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

-- Botes de remos (tiburon): rodean el barco, avisan con la proa y saltan a cubierta. Ahí muerden un rato y vuelven al
-- agua. A quien esté nadando lo embisten directamente.
local LEAP_TIME, DECK_TIME, MAX_ABOARD = 0.85, 9, 2
local LEAP_REACH = 46 -- la cubierta es larga: cae cerca de por donde saltó, no en la otra punta

-- Nunca hay más botes en cubierta que tripulantes para atenderlos.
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

-- Botas (piranha): siguen al barco, saltan a cubierta y muerden.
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
			if m.Variant.Trait == "Explode" and not m.Minion then
				setState(m, "Fuse", Pose.Windup)
				Monsters.event("Fuse", m.Id, 0.7, m.Def.BlastRadius)
			else
				setState(m, "Windup", Pose.Windup)
				Monsters.event("Windup", m.Id, notice(m))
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
		if age(m) >= notice(m) then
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
			explode(m, targets, m.Def.BlastRadius, m.Damage * 1.8, "Ember")
			Monsters.kill(m, m.LastHitBy)
		end
	end
end

-- Paraguas (medusa): flotan en tu camino. Si el barco las roza trepan por la borda y van, despacito, a por alguien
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
		m.Memory.Alone = if Moves.patient() then 0 else (m.Memory.Alone or 0) + dt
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

-- Arañas pequeñas que se descuelgan alrededor de quien quedó atrapado.
local function brood(m: Monster, target: Target)
	local web = MonsterConfig.Widow.Web
	local alive = 0
	for _, other in Monsters.All do
		if other.Group == m.Group and other.Species == "aranita" then
			alive += 1
		end
	end
	local turn = math.random() * math.pi * 2
	for index = 1, math.min(web.Spiders, web.MaxSpiders - alive) do
		local angle = turn + index / web.Spiders * math.pi * 2
		local x, z = target.Position.X + math.cos(angle) * 13, target.Position.Z + math.sin(angle) * 13
		local y = Monsters.groundAt(x, target.Position.Y, z, 8, 20)
		local small = y
			and Monsters.spawn(
				"aranita",
				m.Tier,
				Vector3.new(x, y, z),
				{ Group = m.Group, Minion = true, State = "Alert" }
			)
		if small then
			small.Air = 16
			small.NextAttack = os.clock() + 0.7 + index * 0.35 -- de una en una
		end
	end
end

-- Cae una telaraña: quien esté debajo se queda pegado, salvo que la esquive con el dash.
local function snare(m: Monster, targets: { Target }, point: Vector3, radius: number)
	local web, now = MonsterConfig.Widow.Web, os.clock()
	local free = m.Memory.Free or {}
	m.Memory.Free = free
	for _, target in targets do
		local offset = target.Position - point
		if flat(offset).Magnitude > radius or math.abs(offset.Y - 3) > 6 or target.Caught or target.Helm then
			continue
		end
		if m.Dead or now < (free[target.Player] or 0) or Health.dodges(target.Player, point) then
			continue
		end
		free[target.Player] = now + web.Free
		target.Root:SetAttribute("WebUntil", time() + web.Hold)
		Monsters.spawn(
			"tela",
			m.Tier,
			target.Position - UP * 3,
			{ Group = m.Group, Minion = true, State = "Hold", Owner = target.Player }
		)
		brood(m, target)
	end
end

-- La telaraña que envuelve a alguien. Se va cuando se suelta (con su dash o al vencer el tiempo); si la rompen sus
-- compañeros, lo suelta ella.
function think.Web(m, _targets, _dt)
	local owner = m.Memory.Owner :: Player
	local root = Profiles.root(owner)
	if root and Profiles.isAlive(owner) and time() < (root:GetAttribute("WebUntil") :: number? or 0) then
		m.Position = root.Position - UP * 3
	else
		Monsters.kill(m, nil)
	end
end

-- Al caer o dormirse la jefa, se van con ella sus arañas pequeñas y sus telas.
local function scatter(m: Monster)
	for _, other in table.clone(Monsters.All) do
		if other ~= m and other.Group == m.Group and not other.Dead then
			Monsters.kill(other, nil)
		end
	end
end

-- La Viuda Coronada, la jefa opcional de la sexta isla. Corre más que nadie, pero avisa de todo: se agacha antes de
-- saltar, se le pone rojo el casco antes del láser y un círculo marca dónde cae la telaraña. Tras uno de cada, se
-- sienta a descansar y enseña la barriga. A quien atrapa no lo remata ella: van las arañas pequeñas.
-- Los números están en MonsterConfig.Widow.
function think.Widow(m, targets, dt)
	local now, memory, rules = os.clock(), m.Memory, MonsterConfig.Widow
	local ring: Ring.Ring = memory.Ring or Ring.new(m, rules.Arena + MonsterConfig.Ring.Margin, m.Def.Aggro)
	local within, near = Ring.sort(ring, targets)
	-- Si hay alguien dentro del corro, no pierde el tiempo con quien se queda fuera
	local present = if #within > 0 then within else near
	local free: { Target } = {}
	for _, other in present do
		if not other.Caught then
			table.insert(free, other)
		end
	end

	if m.State == "Idle" then
		m.Pose = Pose.Hidden
		if #present > 0 then
			memory.Alone, memory.Moves = 0, {}
			setState(m, "Intro", Pose.Roar)
			Monsters.event("Roar", m.Id)
			m.Holder:SetAttribute("Awake", true)
		end
		return
	end
	memory.Alone = if #present > 0 or Moves.patient() then 0 else (memory.Alone or 0) + dt
	if memory.Alone > rules.Forget then
		scatter(m)
		Ring.clear(ring)
		m.Position, m.Health = m.Home, m.MaxHealth
		m.Holder:SetAttribute("Health", m.Health)
		m.Holder:SetAttribute("Awake", false)
		setState(m, "Idle", Pose.Hidden)
		return
	end

	Ring.step(ring, Monsters, near, dt)

	local extra = if m.Health < m.MaxHealth * 0.5 then 1 else 0 -- con media vida, un láser y una telaraña más
	local target = free[1]
	for _, other in free do
		if other.Player == m.Target then
			target = other
		end
	end
	local function inside(point: Vector3): Vector3
		local offset = flat(point - m.Home)
		if offset.Magnitude > rules.Arena then
			offset = offset.Unit * rules.Arena
		end
		local x, z = m.Home.X + offset.X, m.Home.Z + offset.Z
		return Vector3.new(x, Monsters.groundAt(x, m.Home.Y, z, 12, 24) or m.Home.Y, z)
	end
	-- Otra carrera, siempre a otro lado de alguien: ni encima ni lejos.
	local function run()
		local victim = if #free > 0 then free[math.random(#free)] else present[1]
		m.Target = if victim then victim.Player else nil
		local center = if victim then victim.Position else m.Home
		local turn = (0.6 + math.random() * 0.9) * (if math.random() < 0.5 then 1 else -1)
		local out = CFrame.fromAxisAngle(UP, turn):VectorToWorldSpace(unit(flat(m.Position - center)))
		memory.Goal = inside(center + out * (24 + math.random() * 12))
		setState(m, "Run", Pose.Move)
	end
	local function attack()
		if #memory.Moves == 0 then
			memory.Moves = { "Crouch", "Glow", "Cast" }
		end
		local move = table.remove(memory.Moves, math.random(#memory.Moves))
		if move == "Crouch" then
			setState(m, move, Pose.Windup)
			Monsters.event("Windup", m.Id, rules.Jump.Crouch + rules.Jump.Warn)
		elseif move == "Glow" then
			memory.Shots = rules.Laser.Shots + extra
			memory.Glow, memory.Lead = rules.Laser.Glow, rules.Laser.Lead
			setState(m, move, Pose.Charge)
			Monsters.event("Windup", m.Id, rules.Laser.Glow)
		else
			setState(m, move, Pose.Windup)
			Monsters.event("Windup", m.Id, rules.Web.Warn)
		end
	end

	if m.State == "Intro" then
		if target then
			face(m, flat(target.Position - m.Position), dt, 6)
		end
		if age(m) > 1.4 then
			run()
		end
	elseif m.State == "Run" then
		local offset = flat(memory.Goal - m.Position)
		local arrived = offset.Magnitude < 3 or age(m) > rules.Run
		if not arrived and walk(m, unit(offset), m.Speed, dt) then
			face(m, offset, dt, 14)
		elseif target then
			attack()
		else
			run() -- los tiene a todos atrapados: da vueltas mientras acuden las pequeñas
		end
	elseif m.State == "Crouch" then
		if target then
			face(m, flat(target.Position - m.Position), dt, 12)
		end
		if age(m) > rules.Jump.Crouch then
			local jump = rules.Jump
			memory.To = inside(if target then leading(m, target, jump.Lead) else m.Position)
			setState(m, "Mark", Pose.Windup)
			Monsters.event("Circle", memory.To, m.Def.BlastRadius, jump.Warn + jump.Flight)
		end
	elseif m.State == "Mark" then
		face(m, flat(memory.To - m.Position), dt, 12)
		if age(m) > rules.Jump.Warn then
			memory.From = m.Position
			setState(m, "Leap", Pose.Air)
		end
	elseif m.State == "Leap" then
		local t = math.min(age(m) / rules.Jump.Flight, 1)
		m.Position = (memory.From :: Vector3):Lerp(memory.To, t) + UP * math.sin(t * math.pi) * 24
		if t >= 1 then
			Monsters.event("Quake", m.Position, 0.55)
			hurtAround(m, targets, m.Position, m.Def.BlastRadius, m.Damage * rules.Jump.Damage, 42, 32)
			setState(m, "Recover", Pose.Attack)
		end
	elseif m.State == "Glow" then
		if target then
			face(m, flat(target.Position - m.Position), dt, 7)
		end
		if age(m) > memory.Glow then
			-- Fija la línea: desde aquí ya no gira.
			m.Aim = if target then unit(flat(leading(m, target, memory.Lead) - m.Position)) else m.Aim
			setState(m, "Aim", Pose.Charge)
			local laser = rules.Laser
			Monsters.event("Line", m.Id, m.Position, m.Aim, laser.Length, laser.Width, laser.Warn, false)
		end
	elseif m.State == "Aim" then
		face(m, m.Aim, dt, 16)
		if age(m) > rules.Laser.Warn then
			memory.Hit = {}
			setState(m, "Beam", Pose.Charge)
			local visor = m.Position + m.Aim * (4.2 * m.Scale) + UP * (2.8 * m.Scale)
			local finish = m.Position + m.Aim * rules.Laser.Length + UP * 2.2
			Monsters.event("Laser", visor, finish, rules.Laser.Width, rules.Laser.Time)
		end
	elseif m.State == "Beam" then
		-- Barre a la altura del pecho: se esquiva a un lado, con el dash o de un salto.
		local laser = rules.Laser
		for _, other in targets do
			local offset = flat(other.Position - m.Position)
			local along = offset:Dot(m.Aim)
			local aside = (offset - m.Aim * along).Magnitude
			local feet = other.Position.Y - 3 - m.Position.Y
			local inside_ = along > 0 and along < laser.Length and aside < laser.Width / 2 + 1 and math.abs(feet) < 4
			if inside_ and not other.Caught and not memory.Hit[other.Player] then
				memory.Hit[other.Player] = true
				Health.damage(other.Player, m.Damage * laser.Damage, { From = m.Position, Kick = m.Aim * 40 + UP * 26 })
			end
		end
		if age(m) > laser.Time then
			memory.Shots -= 1
			if memory.Shots > 0 and target then
				memory.Glow, memory.Lead = laser.Again, laser.AgainLead
				setState(m, "Glow", Pose.Charge)
			else
				setState(m, "Recover", Pose.Attack)
			end
		end
	elseif m.State == "Cast" then
		if target then
			face(m, flat(target.Position - m.Position), dt, 12)
		end
		if age(m) > rules.Web.Warn then
			for index = 1, if #free > 0 then rules.Web.Count + extra else 0 do
				local victim = free[(index - 1) % #free + 1]
				-- La primera, adonde va; si vuelve a tocarle, encima, y la siguiente, al otro lado.
				local turn = (index - 1) // #free
				local spot = leading(m, victim, rules.Web.Lead * (1 - turn))
				local y = Monsters.groundAt(spot.X, victim.Position.Y, spot.Z, 8, 40) or m.Home.Y
				local at, flight = Vector3.new(spot.X, y, spot.Z), rules.Web.Flight + (index - 1) * 0.15
				Moves.lob({
					At = at,
					Lands = now + flight,
					Radius = rules.Web.Radius,
					Damage = 0,
					Burn = false,
					OnBoat = false,
					OnLand = function(caught, point)
						snare(m, caught, point, rules.Web.Radius)
					end,
				})
				local from = m.Position + UP * (4.6 * m.Scale)
				Monsters.event("Lob", from, at, flight, rules.Web.Radius, false, false, "Web")
			end
			Monsters.event("Strike", m.Id)
			setState(m, "Recover", Pose.Attack)
		end
	elseif m.State == "Recover" then
		if age(m) > m.Def.Cooldown then
			if #memory.Moves > 0 then
				run()
			else
				setState(m, "Rest", Pose.Rest)
				Monsters.event("Exposed", m.Id)
			end
		end
	elseif m.State == "Rest" then
		-- Se sienta de cara a alguien y casi no se mueve: es el rato de apuntar.
		local viewer = target or present[1]
		if viewer then
			face(m, flat(viewer.Position - m.Position), dt, if age(m) < 0.4 then 12 else 1.5)
		end
		if age(m) > rules.Rest then
			run()
		end
	else
		run()
	end
end

-- En la cubierta van a por quien esté a pie, que puede defenderse; a por quien lleva el timón, solo si no hay nadie más.
local function afoot(targets: { Target }): { Target }
	local crew: { Target } = {}
	for _, target in targets do
		if target.OnBoat and not target.Helm then
			table.insert(crew, target)
		end
	end
	return if #crew > 0 then crew else targets
end

-- Y quien espera su turno se aparta hacia proa: desde el timón, lo que está a los pies ni se ve ni se le puede apuntar.
-- Devuelve si se está apartando.
local ASIDE = 15
local function standBy(m: Monster, crew: { Target }, wait: number, dt: number): boolean
	local target, distance = nearest(m, crew, 200, onDeck)
	if wait < 0.9 or not target or distance > ASIDE then
		return false
	end
	local offset = flat(m.Position - seen(m, target))
	walk(m, unit(unit(offset) - Vector3.zAxis), m.Speed, dt)
	face(m, -offset, dt)
	m.Pose = Pose.Move
	return true
end

-- Un secuaz pelea como los de su especie, pero a las órdenes de su jefe (Fight): solo persigue a quien está en la arena, no
-- pega hasta que le toca y, si el jefe lo manda, se queda quieto o se aparta. Lo que ya haya empezado, lo acaba.
local function follow(m: Monster, chief: Fight.Fight, dt: number)
	if chief.Boss.Dead or not chief.Awake then
		Monsters.dispose(m) -- por si acaso: al caer o dormirse, su jefe ya se los lleva (Fight.close)
		return
	end
	local out = if m.OnBoat then Vector3.zero else flat(m.Position - chief.Home) -- de la cubierta no se sale
	if out.Magnitude > chief.Boss.Def.Aggro + 10 then
		Monsters.kill(m, m.LastHitBy) -- de un buen golpe ha salido volando de la arena
		return
	end
	local now = os.clock()
	local free = m.State == "Chase" or m.State == "Idle" or m.State == "Return"
	if chief.Still and free then
		if chief.Still == "Aside" and out.Magnitude < chief.Arena * 0.82 and walk(m, unit(out), m.Speed, dt) then
			face(m, out, dt)
			m.Pose = Pose.Move
		else
			m.Pose = Pose.Idle
		end
		m.NextAttack = math.max(m.NextAttack, now + (if chief.Still == "Aside" then 0.7 else 0.2))
		return
	end
	m.NextAttack = math.max(m.NextAttack, chief.Turn)
	local crew = if m.OnBoat then afoot(chief.Near) else chief.Near
	if m.OnBoat and (m.State == "Idle" or m.State == "Return") then
		-- Se quedó sin nadie a quien perseguir. De la cubierta no hay adónde volver: en cuanto suba alguien, a por esa persona.
		for _, target in crew do
			if target.OnBoat then
				setState(m, "Chase", Pose.Move)
				break
			end
		end
	end
	if m.OnBoat and m.State == "Chase" and standBy(m, crew, chief.Turn - now, dt) then
		return
	end
	think[m.Def.Behavior](m, crew, dt)
	if free and (m.State == "Windup" or m.State == "Crouch") then
		local boss = BossConfig[chief.Boss.Species]
		local rules: any = boss.Minions or boss.Spill or MonsterConfig.Ring
		-- Quien timonea no puede esquivar: el doble de tregua
		local gap = rules.Gap * (if #crew == 1 and crew[1].Helm then 2 else 1)
		chief.Turn = now + gap / math.max(#chief.Present, 1)
	elseif m.State == "Chase" and out.Magnitude > chief.Arena then
		-- Los monos dan vueltas de lejos: que no se vayan más allá que la gente a la que rodean
		local far = chief.Arena
		for _, target in chief.Near do
			far = math.max(far, flat(target.Position - chief.Home).Magnitude + 2)
		end
		if out.Magnitude > far then
			walk(m, -unit(out), m.Speed * 1.3, dt)
		end
	end
end

function Behaviors.step(m: Monster, targets: { Target }, dt: number)
	prey = targets
	local chief = m.Memory.Chief :: Fight.Fight?
	if chief then
		follow(m, chief, dt)
		return
	end
	-- Dormidos si no hay nadie cerca.
	if
		m.State == "Idle"
		and not m.OnBoat
		and m.Def.Behavior ~= "Dummy"
		and m.Def.Behavior ~= "Boarder"
		and m.Def.Behavior ~= "Leaper"
	then
		local close, reach = false, math.max(MonsterConfig.ActivationDistance, m.Def.Aggro)
		for _, target in targets do
			if (target.Position - m.Position).Magnitude < reach then
				close = true
				break
			end
		end
		if not close then
			Bosses.of(m) -- desde lejos ya se ve a los jefes como esperan: botando, disfrazados...
			return
		end
	end
	if Bosses.has(m) then
		Bosses.step(m, targets, dt)
	elseif think[m.Def.Behavior] then -- los trucos de un jefe (chisteras, copias) los mueve él
		think[m.Def.Behavior](m, targets, dt)
	end
end

Behaviors.stepShots = Moves.stepShots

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
	local fight = Bosses.of(m)
	local fell = m.Memory.Fell :: ((Player?) -> ())?
	if fell then
		fell(m.LastHitBy)
	end
	if fight then
		fight:close()
	elseif m.Def.Behavior == "Widow" then
		if m.Memory.Ring then
			Ring.clear(m.Memory.Ring)
		end
		scatter(m)
	elseif m.Def.Behavior == "Runaway" then
		shed(m, 1) -- si cae de un solo golpe, no se pierde nada
	elseif m.Def.Behavior == "Web" then
		local root = Profiles.root(m.Memory.Owner)
		if root then
			root:SetAttribute("WebUntil", 0)
		end
	elseif m.Variant.Trait == "Split" and not m.Minion then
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
