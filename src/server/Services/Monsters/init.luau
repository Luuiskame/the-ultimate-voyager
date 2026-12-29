--!strict
-- Bichos en el servidor: son tablas (sin física ni Humanoid), así caben muchos y van fluidos.
--   * Aquí: crear, dañar, matar, empujar y mandar posiciones a los clientes.
--   * Behaviors: qué hace cada uno.
-- Cada bicho vivo tiene un objeto en ReplicatedStorage.State.Monsters con sus datos (vida, especie...).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Boat = require(script.Parent.Boat)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)
local behaviors = require(script.Behaviors)
local Moves = require(script.Moves)
local Ring = require(script.Ring)
local Types = require(script.Types)

type Monster = Types.Monster
type Target = Types.Target

local Pose = Types.Pose
local UP = Vector3.yAxis
local CHEST = 4.6 -- por encima de los escalones que sí pueden subir
local WALKERS = { Chaser = true, Lobber = true, King = true, Pouncer = true, Widow = true }

local Monsters = {}

Monsters.All = {} :: { [number]: Monster }
Monsters.CrewSize = 1
-- Avisos para otros servicios: (bicho, quién lo mató)
Monsters.Died = {} :: { (Monster, Player?) -> () }

local nextId = 0
local count = 0 -- sin contar a los jefes: los que quedan atrás siguen ahí, dormidos

local function tally(def: MonsterConfig.Species, change: number)
	if not MonsterConfig.Bosses[def.Behavior] then
		count += change
	end
end

function Monsters.center(m: Monster): Vector3
	return Monsters.worldPosition(m) + UP * (m.Def.Height * m.Scale)
end

function Monsters.worldPosition(m: Monster): Vector3
	local position = m.Position + UP * m.Air
	if m.OnBoat and Boat.Root then
		return (Boat.Root.CFrame:PointToWorldSpace(position))
	end
	return position
end

-- ¿Se le puede dar ahora en el punto débil?
function Monsters.canCrit(m: Monster): boolean
	return behaviors.canCrit(m)
end

-- ¿Ahora mismo no se le puede hacer nada?
function Monsters.untouchable(m: Monster): boolean
	return behaviors.isImmune(m)
end

function Monsters.radius(m: Monster): number
	return m.Def.Radius * m.Scale
end

-- Hasta dónde llega su cuerpo: para los enormes, más que su radio.
function Monsters.span(m: Monster): number
	return (m.Def.Span or m.Def.Radius) * m.Scale
end

function Monsters.event(kind: string, ...: any)
	Net.event("MonsterEvent"):FireAllClients(kind, ...)
end

function Monsters.setState(m: Monster, state: string, pose: number?)
	m.State = state
	m.StateAt = os.clock()
	if pose then
		m.Pose = pose
	end
end

-- Alguien está volviendo a la pelea: los jefes le esperan tal y como los dejó.
Monsters.hold = Moves.hold

-- Cuántos son ahora. A los jefes que ya estaban fuera se les quita la vida que ponía quien se ha ido, y siguen igual de
-- heridos. Si llega gente nueva, no se les suma.
function Monsters.setCrew(size: number)
	Monsters.CrewSize = size
	for _, m in Monsters.All do
		local before = m.Memory.Crew :: number?
		if m.Dead or not before or size >= before then
			continue
		end
		local share = m.Def.CrewHealth or GameConfig.CrewHealthScale
		local ratio = (1 + share * (size - 1)) / (1 + share * (before - 1))
		m.Memory.Crew = size
		m.MaxHealth = math.floor(m.MaxHealth * ratio)
		m.Health = math.clamp(m.Health * ratio, 1, m.MaxHealth)
		m.Holder:SetAttribute("MaxHealth", m.MaxHealth)
		m.Holder:SetAttribute("Health", m.Health)
		local fight = m.Memory.Fight
		if fight then
			fight.Floor *= ratio
		end
	end
end

export type SpawnOptions = Types.SpawnOptions

function Monsters.spawn(species: string, tier: number, position: Vector3, options: SpawnOptions?): Monster?
	local o: SpawnOptions = options or {}
	local def = MonsterConfig.Species[species]
	local isBoss = MonsterConfig.Bosses[def.Behavior] == true
	if count >= MonsterConfig.MaxAlive and not isBoss then
		return nil -- un jefe nunca puede faltar: abre el cofre
	end
	local variant = def.Variants[math.clamp(tier, 1, #def.Variants)]
	local multiplier = MonsterConfig.Tiers[math.clamp(tier, 1, #MonsterConfig.Tiers)]
	local crew = 1 + (def.CrewHealth or GameConfig.CrewHealthScale) * (Monsters.CrewSize - 1)
	local tough = if isBoss
		then (multiplier.Boss or multiplier.Health) * MonsterConfig.BossHealth
		else multiplier.Health
	local health = o.Health or math.floor(def.Health * tough * crew * (o.HealthScale or 1))
	if MonsterConfig.Props[def.Behavior] then
		health = def.Health
	end
	nextId = nextId % 60000 + 1
	local id = nextId
	tally(def, 1)

	local holder = Instance.new("Configuration")
	holder.Name = tostring(id)
	holder:SetAttribute("Species", species)
	holder:SetAttribute("Tier", tier)
	holder:SetAttribute("Scale", variant.Scale * (o.Scale or 1))
	holder:SetAttribute("MaxHealth", health)
	holder:SetAttribute("Health", health)
	holder:SetAttribute("Elite", isBoss)
	if o.Owner then
		holder:SetAttribute("Owner", o.Owner.UserId)
	end

	local m: Monster = {
		Id = id,
		Species = species,
		Def = def,
		Variant = variant,
		Tier = tier,
		Group = o.Group or "",
		Holder = holder,
		Dead = false,
		Health = health,
		MaxHealth = health,
		Damage = o.Damage or def.Damage * multiplier.Damage,
		Speed = def.Speed * multiplier.Speed,
		Scale = variant.Scale * (o.Scale or 1),
		Position = position,
		OnBoat = o.OnBoat == true,
		Yaw = math.random() * math.pi * 2,
		Air = 0,
		AirVelocity = 0,
		Push = Vector3.zero,
		Home = position,
		State = o.State or "Idle",
		StateAt = os.clock(),
		NextAttack = os.clock() + 0.6 + math.random() * 0.8,
		Target = nil,
		Aim = Vector3.zero,
		Memory = { Owner = o.Owner, Crew = if isBoss then Monsters.CrewSize else nil },
		Pose = Pose.Idle,
		Flip = false,
		LastHitBy = nil,
		Minion = o.Minion == true,
		Worth = o.Worth or (if o.Minion then 0.4 else 1),
	}
	Monsters.All[id] = m
	holder.Parent = State.Monsters
	return m
end

local function dispose(m: Monster)
	if Monsters.All[m.Id] then
		Monsters.All[m.Id] = nil
		tally(m.Def, -1)
	end
	m.Dead = true
	m.Holder:Destroy()
end

Monsters.dispose = dispose

-- Le corta el salto a un bote (tiburon) que aún esté en el agua.
function Monsters.scare(m: Monster)
	behaviors.scare(m)
end

function Monsters.kill(m: Monster, by: Player?)
	if m.Dead then
		return
	end
	m.Dead = true
	Monsters.event("Die", m.Id, Monsters.center(m), m.Species, m.Tier)
	behaviors.onDeath(m)
	for _, listener in Monsters.Died do
		task.spawn(listener, m, by)
	end
	-- El objeto espera un pelín para que el cliente alcance a leer sus datos al reventar.
	Monsters.All[m.Id] = nil
	tally(m.Def, -1)
	task.delay(0.4, function()
		m.Holder:Destroy()
	end)
end

-- Devuelve (daño aplicado, murió)
function Monsters.damage(m: Monster, amount: number, info: Types.DamageInfo): (number, boolean)
	if m.Dead or amount <= 0 then
		return 0, false
	end
	if behaviors.isImmune(m) then
		behaviors.provoke(m)
		Monsters.event("Immune", m.Id)
		return 0, false
	end
	if info.Kind ~= "Burn" and Ring.refuses(m, info.By) then
		behaviors.provoke(m)
		return 0, false
	end
	if m.Variant.Trait == "Armored" and m.Health > m.MaxHealth * 0.5 then
		amount *= 0.65
	end
	local guard = behaviors.guard(m, info)
	if guard <= 0 then
		return 0, false
	end
	amount *= guard
	-- Un jefe no se salta ningún tramo de su pelea: el golpe que lo acaba se queda justo ahí.
	amount = math.min(math.max(1, math.floor(amount + 0.5)), m.Health - behaviors.floor(m))
	if amount <= 0 then
		return 0, false
	end
	m.Health -= amount
	m.LastHitBy = info.By or m.LastHitBy
	m.Holder:SetAttribute("Health", math.max(m.Health, 0))
	local by = info.By and info.By.UserId or 0
	Monsters.event("Hit", m.Id, amount, info.Crit == true, by, info.Kind or "", guard <= 0.6)

	if info.Direction and info.Knockback then
		local push = info.Direction * info.Knockback / m.Def.Weight
		push = Vector3.new(push.X, 0, push.Z)
		if m.OnBoat and Boat.Root then
			push = Boat.Root.CFrame:VectorToObjectSpace(push)
		end
		m.Push += push
		if m.Push.Magnitude > 120 then
			m.Push = m.Push.Unit * 120
		end
		local lift = (info.Lift or 0) / m.Def.Weight
		if lift > 8 and m.Def.Behavior ~= "Turret" and not MonsterConfig.Bosses[m.Def.Behavior] then
			m.AirVelocity = math.max(m.AirVelocity, lift)
			m.Air = math.max(m.Air, 0.1)
		end
		-- Un golpe fuerte interrumpe lo que estuviera preparando.
		if info.Knockback / m.Def.Weight >= 30 and behaviors.canStagger(m) then
			Monsters.setState(m, "Stagger", Pose.Stun)
		end
	end
	if m.State == "Idle" and info.By then
		m.Target = info.By
		behaviors.alert(m)
	end
	if m.Health <= 0 then
		-- Algunos se guardan un último truco (la nasa con el tonel enciende la mecha).
		if behaviors.onLastBreath(m) then
			m.Health = 1
			return amount, false
		end
		Monsters.kill(m, m.LastHitBy)
		return amount, true
	end
	return amount, false
end

-- Lo que corta la espada de fuego sigue ardiendo un rato. Un golpe nuevo vuelve a empezar la cuenta.
type Blaze = { By: Player, Rule: WeaponConfig.Burn, Left: number, Next: number }
local blazes: { [Monster]: Blaze } = {}

function Monsters.ignite(m: Monster, by: Player, rule: WeaponConfig.Burn)
	if m.Dead or MonsterConfig.Props[m.Def.Behavior] or Ring.refuses(m, by) then
		return
	end
	local blaze = blazes[m]
	if blaze then
		blaze.By, blaze.Left = by, rule.Ticks
		return
	end
	blazes[m] = { By = by, Rule = rule, Left = rule.Ticks, Next = os.clock() + rule.Interval }
	m.Holder:SetAttribute("Ablaze", true) -- las llamas las pone cada cliente
end

local function stepBlazes()
	local now = os.clock()
	for m, blaze in table.clone(blazes) do
		if not m.Dead and now >= blaze.Next then
			blaze.Next = now + blaze.Rule.Interval
			blaze.Left -= 1
			if not behaviors.isImmune(m) then
				Monsters.damage(m, blaze.Rule.Damage, { By = blaze.By, Kind = "Burn" })
			end
		end
		if m.Dead or blaze.Left <= 0 then
			blazes[m] = nil
			m.Holder:SetAttribute("Ablaze", nil)
		end
	end
end

function Monsters.inRadius(position: Vector3, radius: number): { Monster }
	local found: { Monster } = {}
	for _, m in Monsters.All do
		if (Monsters.center(m) - position).Magnitude <= radius + Monsters.radius(m) then
			table.insert(found, m)
		end
	end
	return found
end

function Monsters.countGroup(group: string): number
	local total = 0
	for _, m in Monsters.All do
		if m.Group == group then
			total += 1
		end
	end
	return total
end

-- El jefe de ese grupo, si sigue en pie.
function Monsters.chief(group: string): Monster?
	for _, m in Monsters.All do
		if m.Group == group and not m.Minion then
			return m
		end
	end
	return nil
end

-- Por qué tramo va la pelea del jefe de ese grupo. 0 = todavía no ha empezado.
function Monsters.chapter(group: string): number
	for _, m in Monsters.All do
		local fight = m.Memory.Fight
		if m.Group == group and fight then
			return fight.Chapter
		end
	end
	return 0
end

-- El tema del jefe que esté despierto, si tiene uno propio.
function Monsters.theme(): string?
	for _, m in Monsters.All do
		local rules = BossConfig[m.Species]
		if rules and m.State ~= "Idle" and m.State ~= "Return" then
			return m.Memory.Theme or rules.Music -- alguno cambia de música en su último tramo
		end
	end
	return nil
end

function Monsters.clearGroup(group: string?)
	for _, m in table.clone(Monsters.All) do
		if group == nil and m.Def.Behavior ~= "Dummy" or m.Group == group then
			dispose(m)
		end
	end
end

-- Suelo bajo un punto (nil = agua o vacío).
function Monsters.groundAt(x: number, y: number, z: number, up: number?, down: number?): number?
	local high = up or 7
	local hit = Workspace:Raycast(Vector3.new(x, y + high, z), UP * -(high + (down or 14)), SimWorld.solidParams)
	return if hit then hit.Position.Y else nil
end

-- ¿Hay una pared delante? Se mira por encima de los escalones que sí puede subir.
function Monsters.blocked(m: Monster, direction: Vector3, distance: number): boolean
	local hit = Workspace:Raycast(m.Position + UP * CHEST, direction * distance, SimWorld.solidParams)
	return hit ~= nil and hit.Normal.Y < 0.6
end

local function gatherTargets(): { Target }
	local list: { Target } = {}
	for _, player in Players:GetPlayers() do
		local root, humanoid = Profiles.root(player), Profiles.humanoid(player)
		if
			player:GetAttribute("InVoyage")
			and root
			and humanoid
			and humanoid.Health > 0
			and not player:GetAttribute("Safe")
		then
			table.insert(list, {
				Player = player,
				Root = root,
				Position = root.Position,
				Velocity = root.AssemblyLinearVelocity,
				OnBoat = root:GetAttribute("OnBoat") == true,
				Helm = root:GetAttribute("Helm") == true,
				Swimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming,
				Caught = time() < (root:GetAttribute("WebUntil") :: number? or 0),
			})
		end
	end
	return list
end

-- Cuánto hay que apartarlo para que el cuerpo no asome por una pared que le queda al lado.
function Monsters.clearance(m: Monster, heading: Vector3): Vector3
	local body = Monsters.radius(m) * 0.85
	local side = heading:Cross(UP)
	local out = Vector3.zero
	for _, direction in { side, -side } do
		local hit = Workspace:Raycast(m.Position + UP * CHEST, direction * body, SimWorld.solidParams)
		if hit and hit.Normal.Y < 0.6 then
			out -= direction * (body - hit.Distance)
		end
	end
	return out
end

-- Lo aparta de otro bicho, pero nunca contra una pared ni al vacío.
local function nudge(m: Monster, push: Vector3)
	local moved = m.Position + push
	if not m.OnBoat and WALKERS[m.Def.Behavior] then
		local size = push.Magnitude
		local y = Monsters.groundAt(moved.X, m.Position.Y, moved.Z, 4, 5)
		if not y or Monsters.blocked(m, push / size, size + Monsters.radius(m) * 0.6 + 1) then
			return
		end
	end
	m.Position = moved
end

-- Empujones, saltos y caída: igual para todos.
local function physics(m: Monster, dt: number)
	if m.Push.Magnitude > 1 then
		local moved = m.Position + m.Push * dt
		if m.OnBoat then
			m.Position = moved
		elseif m.Def.Behavior ~= "Turret" then
			local y = Monsters.groundAt(moved.X, m.Position.Y, moved.Z, nil, 60)
			local clear = not Monsters.blocked(m, m.Push.Unit, m.Push.Magnitude * dt + Monsters.radius(m) * 0.6 + 1)
			local level = y ~= nil and y - m.Position.Y < 4 and (y > -0.5 or m.Def.Behavior == "Dummy")
			if clear and level and y then
				local drop = m.Position.Y - y
				if drop > 2 then
					m.Air += drop -- lo han tirado de un bloque: que se le vea caer
				end
				m.Position = Vector3.new(moved.X, y, moved.Z)
			elseif clear and behaviors.isAquatic(m) then
				m.Position = moved
			else
				m.Push = Vector3.zero
			end
		end
		m.Push *= math.exp(-7 * dt)
	else
		m.Push = Vector3.zero
	end
	if m.Air > 0 or m.AirVelocity > 0 then
		m.AirVelocity -= 150 * dt
		m.Air = math.max(m.Air + m.AirVelocity * dt, 0)
		if m.Air <= 0 then
			m.AirVelocity = 0
		end
	end
end

local function movable(m: Monster): boolean
	return m.Def.Behavior ~= "Turret" and m.Def.Weight < 1000
end

local function separate(list: { Monster }, dt: number)
	for index = 1, #list do
		local a = list[index]
		for other = index + 1, #list do
			local b = list[other]
			if a.OnBoat == b.OnBoat and movable(a) and movable(b) then
				local offset = Vector3.new(a.Position.X - b.Position.X, 0, a.Position.Z - b.Position.Z)
				local minimum = Monsters.radius(a) + Monsters.radius(b)
				local distance = offset.Magnitude
				if distance < minimum and distance > 0.01 and math.abs(a.Position.Y - b.Position.Y) < 8 then
					local push = offset.Unit * (minimum - distance) * math.min(dt * 5, 0.5)
					local share = b.Def.Weight / (a.Def.Weight + b.Def.Weight)
					nudge(a, push * share)
					nudge(b, push * (share - 1))
				end
			end
		end
	end
end

-- Paquete de posiciones: 17 bytes por bicho.
-- Marcas junto a la pose: 32 = vuelve a empezar la misma; 128 = va en coordenadas de la cubierta (pisa el barco);
-- 64 = respecto al costado. Lo que persigue al barco se manda así porque cada cliente ve su barco adelantado: en
-- coordenadas del mundo, un bote pegado al casco se dibujaría varios studs por detrás.
local STRIDE = 17
local DECK, SIDE, FLIP = 128, 64, 32
local SIDE_DISTANCE = 220
local CHASERS = { Boarder = true, Leaper = true }
local function sendPoses()
	local _, boat = SimWorld.getBoat()
	local side = if boat then SimWorld.heading(boat) else nil
	local sideYaw = 0
	if side then
		local _, yaw = side:ToOrientation()
		sideYaw = yaw
	end
	local list: { Monster } = {}
	for _, m in Monsters.All do
		table.insert(list, m)
	end
	local remote = Net.unreliable("MonsterPoses")
	local perPacket = 50
	for start = 1, #list, perPacket do
		local amount = math.min(perPacket, #list - start + 1)
		local packet = buffer.create(amount * STRIDE)
		for index = 0, amount - 1 do
			local m = list[start + index]
			local at = index * STRIDE
			local position, yaw, flags = m.Position, m.Yaw, m.Pose + (if m.Flip then FLIP else 0)
			if m.OnBoat then
				flags += DECK
			elseif side and CHASERS[m.Def.Behavior] and (position - side.Position).Magnitude < SIDE_DISTANCE then
				flags += SIDE
				position = side:PointToObjectSpace(position)
				yaw -= sideYaw
			end
			buffer.writeu16(packet, at, m.Id)
			buffer.writeu8(packet, at + 2, flags)
			buffer.writef32(packet, at + 3, position.X)
			buffer.writef32(packet, at + 7, position.Y + m.Air)
			buffer.writef32(packet, at + 11, position.Z)
			buffer.writeu16(packet, at + 15, math.floor(yaw % (math.pi * 2) / (math.pi * 2) * 65535))
		end
		remote:FireAllClients(packet)
	end
end

function Monsters.start()
	behaviors.attach(Monsters :: any)
	local accumulated = 0
	RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		SimWorld.refresh()
		local targets = gatherTargets()
		local active: { Monster } = {}
		for _, m in Monsters.All do
			if not m.Dead then
				behaviors.step(m, targets, dt)
			end
			if not m.Dead then
				physics(m, dt)
				table.insert(active, m)
			end
		end
		separate(active, dt)
		behaviors.stepShots(targets, dt)
		stepBlazes()

		accumulated += dt
		if accumulated >= 1 / MonsterConfig.PoseRate then
			accumulated = 0
			sendPoses()
		end
	end)
end

return Monsters
