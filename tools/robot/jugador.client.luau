-- Robot de pruebas, la mitad del jugador: mira, apunta, dispara y esquiva con los mismos controles y los mismos avisos
-- que cualquiera. Lo dirige servidor.server.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return -- por si este lugar se publica por error: en el juego de verdad no hace nada
end

local player = Players.LocalPlayer
local Client = player:WaitForChild("PlayerScripts"):WaitForChild("Client")
local Actions = require(Client:WaitForChild("Ui"):WaitForChild("Actions"))
local CameraController = require(Client:WaitForChild("Controllers"):WaitForChild("CameraController"))
local Input = require(Client.Controllers:WaitForChild("Input"))
local MonsterView = require(Client:WaitForChild("View"):WaitForChild("MonsterView"))
local Sculpt = require(Client.View:WaitForChild("Sculpt"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoatConfig = require(Shared.Config.BoatConfig)
local BossConfig = require(Shared.Config.BossConfig)
local MonsterConfig = require(Shared.Config.MonsterConfig)
local Pose = require(Shared.Config.PoseConfig)
local Net = require(Shared.Net)
local SimWorld = require(Shared.Simulation.SimWorld)
local WeaponStats = require(Shared.WeaponStats)

-- React = segundos en reaccionar a un aviso · Dodge = de cada aviso, probabilidad de verlo venir · Spread = grados que
-- falla al apuntar · Free = segundos en soltarse de una telaraña · Still = parte del tiempo que se para a apuntar
local LEVELS = {
	novato = { React = 0.7, Dodge = 0.4, Spread = 3.5, Free = 1.4, Still = 0.4 },
	medio = { React = 0.5, Dodge = 0.7, Spread = 2.6, Free = 0.8, Still = 0.25 },
	bueno = { React = 0.35, Dodge = 0.9, Spread = 1.6, Free = 0.4, Still = 0.1 },
}
local TURN = math.rad(260) -- lo que gira la cámara por segundo, como mucho
local UP = Vector3.yAxis

local skill = LEVELS.medio
-- "fight" = pelear · "sail" = pelear llevando el timón · "shoot" = tirar al muñeco · nil = quieto
local mode: string? = nil
local center, reach = Vector3.zero, 40 -- la guarida, o la zona del mar
local wantsWeak = false

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function between(low: number, high: number): number
	return low + math.random() * (high - low)
end

-- Los secuaces que acuden a ayudar a cada jefe: { jefe = { especie = true } }
local HELPERS: { [string]: { [string]: boolean } } = {}
for boss, rules in BossConfig do
	HELPERS[boss] = {}
	for _, species in if rules.Minions then rules.Minions.Species else {} do
		HELPERS[boss][species] = true
	end
	for _, kind in if rules.Spill then rules.Spill.Kinds else {} do
		HELPERS[boss][kind.Species] = true
	end
end

-- Controles ----------------------------------------------------------------------------------------
-- Un "dedo" propio en cada acción, para no pelearse con el teclado.

local fingers: { [string]: InputBinding } = {}

local function press(name: string, value: any)
	local finger = fingers[name]
	if not finger or not finger:IsDescendantOf(game) then
		local builtin = player:FindFirstChild("InputContexts")
		local action = player:FindFirstChild(name, true)
			or (builtin and builtin:FindFirstChild(name, true)) :: Instance?
		if not action then
			return
		end
		finger = Instance.new("InputBinding")
		finger.Name = "Robot"
		finger.Type = Enum.InputBindingType.Scriptable
		finger.Parent = action
		fingers[name] = finger
	end
	finger:Fire(value)
end

local function tap(name: string)
	press(name, true)
	task.delay(0.06, press, name, false)
end

-- Empuja la palanca hacia una dirección del mundo.
local function steer(direction: Vector3)
	local look = flat(CameraController.Aim.LookVector).Unit
	local stick = Vector2.new(direction:Dot(look:Cross(UP)), direction:Dot(look))
	press("MoveAction", if stick.Magnitude > 1 then stick.Unit else stick)
end

local function release()
	press("MoveAction", Vector2.zero)
	press("FireAction", false)
	press("SprintAction", false)
end

-- Avisos -------------------------------------------------------------------------------------------
-- Los mismos que ve todo el mundo. Cada uno que ve venir se apunta como un peligro: a qué hora golpea y dónde. Al jefe nuevo
-- que avise con otro mensaje de MonsterEvent hay que añadirle aquí su entrada: si no, el robot no lo esquiva.

type Threat = {
	Hit: number, -- cuándo golpea (o empieza a golpear)
	To: number?, -- hasta cuándo sigue golpeando. Sin esto, es un solo golpe
	Inside: (point: Vector3, clock: number) -> boolean, -- ¿le daría a quien esté ahí a esa hora?
	Jump: boolean?, -- se esquiva saltando
	Deck: boolean?, -- va con el barco: `Inside` recibe el punto visto desde el casco
	Again: number?, -- vuelve a pasar: cada cuánto se puede saltar
	Once: boolean?, -- una bala: solo da una vez
	-- Los pone el robot
	From: number, -- cuándo se da cuenta
	Lead: number, -- con cuánta antelación salta
	Next: number, -- desde cuándo puede volver a saltarla
}
local threats: { Threat } = {}
local MARGIN = 3 -- medio cuerpo de más, por si acaso

local function strip(from: Vector3, way: Vector3, length: number, half: number): (Vector3) -> boolean
	return function(point)
		local offset = flat(point - from)
		local along = offset:Dot(way)
		return along > -MARGIN and along < length + MARGIN and (offset - way * along).Magnitude < half + MARGIN
	end
end

local function disc(at: Vector3, radius: number): (Vector3) -> boolean
	return function(point)
		return flat(point - at).Magnitude < radius + MARGIN
	end
end

-- `now` = la hora a la que llega el aviso
local read: { [string]: (now: number, ...any) -> any } = {
	Circle = function(now, at, radius, time, onBoat)
		return { Hit = now + time, Inside = disc(at, radius), Deck = onBoat }
	end,
	Lob = function(now, _, at, flight, radius, _, onBoat, kind)
		return if kind == "Louse" then nil else { Hit = now + flight, Inside = disc(at, radius), Deck = onBoat }
	end,
	Bubbles = function(now, at, time)
		return { Hit = now + time, Inside = disc(at, 9) }
	end,
	-- Detrás de una línea suele venir alguien corriendo por ella: no se fía hasta que pasa.
	Line = function(now, _, from, way, length, width, time, onBoat)
		local after = if mode == "sail" and not onBoat then length / BossConfig.tragamares.Ram.Speed else 0.6
		return {
			Hit = now + time,
			To = now + time + (if onBoat then 0.1 else after),
			Inside = strip(from, way, length, width / 2),
			Deck = onBoat,
		}
	end,
	Cone = function(now, _, from, way, length, time)
		return { Hit = now + time, Inside = disc(from + way * length / 2, length * 0.6) }
	end,
	Ring = function(now, at, distance, time, from)
		local start = from or 0
		return {
			Hit = now,
			To = now + time,
			Jump = true,
			Inside = function(point, clock)
				local edge = start + (distance - start) * (clock - now) / time
				return clock < now + time and math.abs(flat(point - at).Magnitude - edge) < 3
			end,
		}
	end,
	Wave = function(now, from, way, length, width, speed, tall)
		local inside = strip(from, way, length, width / 2)
		return {
			Hit = now,
			To = now + length / speed,
			Jump = tall <= 5,
			Once = true,
			Inside = function(point, clock)
				return inside(point) and math.abs(flat(point - from):Dot(way) - speed * (clock - now)) < 4
			end,
		}
	end,
	Patch = function(now, at, radius, seconds)
		return { Hit = now, To = now + seconds, Inside = disc(at, radius - 1) }
	end,
	Scorch = function(now, from, way, length, width, seconds)
		return { Hit = now, To = now + seconds, Inside = strip(from, way, length, width / 2 - 1) }
	end,
	Wire = function(now, a, b, warn, live)
		local along = flat(b - a)
		return {
			Hit = now + warn,
			To = now + warn + live,
			Inside = strip(a, along.Unit, along.Magnitude, 1),
		}
	end,
	Tiles = function(now, middle, size, count, mask, clock, style)
		if style == "Safe" then
			return nil -- solo las enseña
		end
		return {
			Hit = now + math.max(clock - workspace:GetServerTimeNow(), 0),
			Inside = function(point)
				local half = (count - 1) / 2
				local offset = (point - middle) / size
				local column = math.clamp(math.round(offset.X + half), 0, count - 1)
				local row = math.clamp(math.round(offset.Z + half), 0, count - 1)
				return bit32.btest(mask, bit32.lshift(1, row * count + column))
			end,
		}
	end,
	Shot = function(now, _, from, velocity, _, _, life)
		return {
			Hit = now,
			To = now + (life or 2.6),
			Once = true,
			Inside = function(point, clock)
				return flat(point - from - velocity * (clock - now)).Magnitude < 3.4
			end,
		}
	end,
}

-- Lo que cada jefe avisa a su manera (Fight:own).
local frozen, thaw = 0, 0 -- entre estas horas se queda quieto (la luz roja del Farolero)
local hideUntil = 0 -- hasta cuándo busca una roca (el Farolero aspira, o Su Piojeza le echa el hilo)
local markedUntil = 0 -- hasta cuándo lo persigue un rayo (Manta): se lo lleva a un mástil
local climbFrom, climbUntil = 0, 0 -- entre estas horas se sube a un cajón (Coach Puffer: el suelo es lava)
local climbReady = 0 -- cuándo puede volver a saltar para subirse
local burnt: { [number]: number } = {} -- mástiles que ya no sirven, y hasta cuándo
local readOwn: { [string]: (now: number, ...any) -> any } = {
	Light = function(now, color, seconds)
		if color == 2 then
			frozen, thaw = now + skill.React * between(0.6, 1.1), now + seconds + 0.05
		elseif color == 1 then
			thaw = math.min(thaw, now + skill.React * 0.5)
		end
		return nil
	end,
	Inhale = function(now, seconds)
		hideUntil = now + seconds
		return nil
	end,
	Lava = function(now, _, _, warn, seconds)
		if math.random() < skill.Dodge then
			climbFrom, climbUntil = now + skill.React * between(0.8, 1.6), now + warn + seconds + 0.2
		end
		return nil
	end,
	-- El desagüe (Sir Sudsworth): nadie quiere acabar en el centro
	Plug = function(now, middle, warn, seconds)
		return { Hit = now + warn, To = now + warn + seconds, Inside = disc(middle, 17) }
	end,
	Rope = function(now, home, start, speed, length, warn, seconds)
		return {
			Hit = now + warn,
			To = now + warn + seconds,
			Jump = true,
			Again = 0.8,
			Inside = function(point, clock)
				local angle = start + speed * (clock - now - warn)
				local offset = flat(point - home)
				local along = offset.X * math.cos(angle) + offset.Z * math.sin(angle)
				local aside = math.abs(offset.X * math.sin(angle) - offset.Z * math.cos(angle))
				return clock > now + warn - 0.1 and math.abs(along) < length and aside < 2.4
			end,
		}
	end,
	-- El carrusel (Dame Jellybell): tiras de luces que dan vueltas (la misma cuenta que su guion)
	Carousel = function(now, home, start, speed, arms, reach, warn, seconds)
		local gap = math.pi * 2 / arms
		return {
			Hit = now + warn,
			To = now + warn + seconds,
			Jump = true,
			Again = 0.8,
			Inside = function(point, clock)
				local offset = flat(point - home)
				local angle = start + speed * (clock - now - warn)
				local away = (math.atan2(offset.Z, offset.X) - angle + gap / 2) % gap - gap / 2
				return clock > now + warn - 0.1 and offset.Magnitude < reach and math.abs(away) * offset.Magnitude < 2.4
			end,
		}
	end,
	Short = function(now, mast, seconds)
		burnt[mast] = now + seconds
		return nil
	end,
	-- Una ola con su hueco: solo da al cruzarla
	Swell = function(now, from, way, length, width, gap, hole, speed)
		local side = way:Cross(UP)
		return {
			Hit = now,
			To = now + length / speed,
			Once = true,
			Inside = function(point, clock)
				local offset = flat(point - from)
				local aside = offset:Dot(side)
				return math.abs(offset:Dot(way) - speed * (clock - now)) < 9
					and math.abs(aside) < width / 2
					and math.abs(aside - gap) > hole / 2 - 6
			end,
		}
	end,
	-- La luz que gira como un faro (la misma cuenta que su guion)
	Beam = function(now, eye, start, turn, flip)
		local rules = BossConfig.tragamares.Beam
		return {
			Hit = now + rules.Warn,
			To = now + rules.Warn + rules.Seconds,
			Inside = function(point, clock)
				local passed = clock - now - rules.Warn
				local swept = if passed < flip then passed else flip - math.max(passed - flip - rules.Hold, 0)
				local angle = start + turn * swept
				local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
				local offset = flat(point - eye)
				local along = offset:Dot(way)
				return along > 0
					and along < rules.Length
					and (offset - way * along).Magnitude < rules.Width / 2 + MARGIN
			end,
		}
	end,
}

local function notice(now: number, threat: Threat?)
	if threat then
		local delay = if threat.Jump then 0.2 else skill.React
		threat.From = now + delay * between(0.8, 1.3)
		threat.Lead = between(0.13, 0.36)
		threat.Next = 0
		table.insert(threats, threat)
	end
end

-- Una tanda de balas (o de olas en abanico) se ve venir entera o no se ve.
local volleyKind, volleyAt, volleySeen = "", 0, false
local function sees(kind: string, now: number): boolean
	if kind ~= volleyKind or now > volleyAt + 0.12 then
		volleyKind, volleySeen = kind, math.random() < skill.Dodge
	end
	volleyAt = now
	return volleySeen
end

Net.event("MonsterEvent").OnClientEvent:Connect(function(kind: string, ...)
	local now = os.clock()
	if mode ~= "fight" and mode ~= "sail" then
		return
	elseif kind == "Mark" then
		local user, seconds, _, style = ...
		if user == player.UserId and style == "Bolt" then
			markedUntil = now + seconds
		elseif user == player.UserId and style == "Thread" and math.random() < skill.Dodge then
			hideUntil = now + seconds
		end
	elseif kind == "Own" then
		local args = { ... }
		local own = readOwn[args[2]]
		local threat = if own then own(now, table.unpack(args, 3)) else nil
		-- Lo que vuelve a pasar (la comba) lo ve siempre: acierte o no, se decide en cada vuelta (hop)
		if threat and (args[2] == "Short" or threat.Again or math.random() < skill.Dodge) then
			notice(now, threat)
		end
	elseif kind == "Windup" then
		-- El tajo de una nasa (cangrejo): levanta la pinza y se lanza hacia delante. A los jefes se les lee por lo que marcan en el suelo
		local id, seconds = ...
		local view = MonsterView.All[id]
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if view and root and view.Def.Behavior == "Chaser" and math.random() < skill.Dodge then
			local claw = view.Def.Radius * view.Scale + 5.5 - MARGIN
			local way = flat(root.Position - view.Center)
			if way.Magnitude > 0.1 then
				notice(
					now,
					{
						Hit = now + seconds,
						To = now + seconds + 0.2,
						Once = true,
						Inside = strip(view.Center, way.Unit, claw + 10, claw),
					} :: any
				)
			end
		end
	elseif read[kind] and sees(kind, now) then
		notice(now, read[kind](now, ...))
	end
end)

local AHEAD = 1.1 -- segundos que mira por delante
local STEP = 0.07

-- Lo que le va a doler ir hacia `goal` y quedarse ahí (0 = nada), y cuánto falta para el primer golpe.
local function danger(body: Vector3, goal: Vector3, speed: number, now: number): (number, number)
	local offset = flat(goal - body)
	local distance = offset.Magnitude
	local way = if distance > 0.1 then offset.Unit else Vector3.zero
	local function place(clock: number): Vector3
		return body + way * math.min(speed * (clock - now), distance)
	end
	local cost, soonest = 0, math.huge
	for _, threat in threats do
		if now < threat.From or threat.Jump then
			continue
		end
		local ends = threat.To
		if not ends then
			if threat.Inside(place(threat.Hit), threat.Hit) then
				cost += 1 / (1 + math.max(threat.Hit - now - 0.8, 0))
				soonest = math.min(soonest, threat.Hit - now)
			end
			continue
		end
		local clock = math.max(now, threat.Hit)
		while clock <= math.min(ends, now + AHEAD) do
			if threat.Inside(place(clock), clock) then
				cost += if threat.Once then 0.8 else 0.22
				soonest = math.min(soonest, clock - now)
				if threat.Once then
					break
				end
			end
			clock += STEP
		end
	end
	return cost, soonest
end

-- Lo que se salta: justo antes de que llegue.
local function hop(body: Vector3, velocity: Vector3, now: number)
	for _, threat in threats do
		if threat.Jump and now >= threat.From and now >= threat.Next then
			local clock = now + threat.Lead
			if threat.Inside(body + velocity * threat.Lead, clock) then
				threat.Next = if threat.Again then now + threat.Again else math.huge
				if not threat.Again or math.random() < skill.Dodge then
					tap("JumpAction")
				end
			end
		end
	end
end

local function forget(now: number)
	for index = #threats, 1, -1 do
		if now > (threats[index].To or threats[index].Hit) + 0.05 then
			table.remove(threats, index)
		end
	end
end

-- Un paso del robot --------------------------------------------------------------------------------

local strafe, strafeUntil = 1, 0
local still, stillUntil = false, 0
local wobble, wobbleUntil = Vector3.zero, 0
local dashReady = 0
local caughtAt: number? = nil

-- Los vasos de Pulpini: se fija en qué chistera se mete y no la pierde de vista... casi nunca.
local lastSeen = Vector3.zero
local chosen: any = nil
local function pickCup(): any
	local cups = {}
	for _, view in MonsterView.All do
		if view.Species == "pulpini" and not view.Gone then
			lastSeen = view.Center
			chosen = nil
			return nil
		elseif view.Species == "chistera" and view.Ready then
			table.insert(cups, view)
		end
	end
	if #cups == 0 then
		return nil
	elseif not chosen or not table.find(cups, chosen) then
		table.sort(cups, function(a, b)
			return (a.Center - lastSeen).Magnitude < (b.Center - lastSeen).Magnitude
		end)
		chosen = if math.random() < skill.Dodge then cups[1] else cups[math.random(#cups)]
	end
	return chosen
end

-- El jefe con el que está peleando, aunque ahora mismo no se le vea.
local function findBoss(): any
	for _, view in MonsterView.All do
		if view.Ready and view.Holder:GetAttribute("Elite") and view.Holder:GetAttribute("Awake") ~= false then
			return view
		end
	end
	return nil
end

local function reachable(view: any): boolean
	return view.Ready and not view.Mine and not view.Gone and view.Pose ~= Pose.Hidden
end

-- ¿Es el momento de darle solo a él? Enseña el punto débil o, si es Forjamares, está forjando la espada.
local function exposed(view: any): boolean
	if view.Pose == Pose.Forge then
		return true
	end
	for _, weak in view.Puppet.Weak do
		if weak.Poses and table.find(weak.Poses, view.Pose) then
			return true
		end
	end
	return false
end

local CROWDED = 18 -- un secuaz más cerca que esto estorba
local cleaning, cleanUntil = false, 0 -- a ratos se dedica a despejar, aunque estén lejos
local helper: any, helperAt = nil, 0 -- a qué secuaz dispara, y desde cuándo
local snubbed: { [number]: number } = {} -- los que no hay manera de derribar (algo los tapa): hasta cuándo los deja

-- A quién dispara. Lo que saca un jefe en sus trucos (arañitas, piojitos, marionetas) estorba, así que va antes que él. Con los
-- secuaces hace lo que cualquiera: aparta al que se le echa encima, despeja a ratos y, si el jefe enseña el punto débil, se
-- olvida de ellos. Solo si no hay jefe a la vista va a por todos.
local function pickTarget(from: Vector3, boss: any?): any
	local cup = pickCup()
	if cup then
		return cup
	end
	local now = os.clock()
	if now > cleanUntil then
		cleanUntil = now + between(2.5, 5)
		cleaning = math.random() < 0.5
	end
	local helpers = if boss then HELPERS[boss.Species] else nil
	local near = CROWDED
	if not boss or not reachable(boss) then
		near = math.huge
	elseif exposed(boss) then
		near = 0
	elseif cleaning then
		near = math.huge
	end
	local best, score = nil, math.huge
	local nuisance = nil
	for _, view in MonsterView.All do
		if not reachable(view) then
			continue
		end
		local distance = (view.Center - from).Magnitude
		if helpers and helpers[view.Species] then
			distance *= if view == helper then 0.7 else 1 -- no va saltando de uno a otro
			if distance < near and now > (snubbed[view.Id] or 0) then
				nuisance, near = view, distance
			end
			continue
		elseif not MonsterConfig.Bosses[view.Def.Behavior] then
			distance *= 0.5
		end
		if distance < score then
			best, score = view, distance
		end
	end
	if nuisance ~= helper then
		helper, helperAt = nuisance, now
	elseif helper and now > helperAt + 5 then
		snubbed[helper.Id] = now + 4
	end
	return nuisance or best
end

-- Un jefe que aún duerme (Manta, estirada en el suelo; el Farolero, vestido de cofre): se despierta al acercarse.
local function sleeper(): any
	for _, view in MonsterView.All do
		if view.Ready and view.Holder:GetAttribute("Elite") and view.Holder:GetAttribute("Awake") ~= true then
			return view
		end
	end
	return nil
end

-- Lleva la mira hacia el bicho, con pulso de persona. Devuelve a cuántos grados se quedó y cuántos ocupa el bicho.
local function aimAt(view: any, from: Vector3, dt: number): (number, number)
	local now, eye = os.clock(), CameraController.Aim
	local point, size = view.Center, view.Def.Radius * view.Scale
	-- Al punto débil, solo si se lo piden o si el bicho acaba de enseñarlo.
	for _, weak in view.Puppet.Weak do
		if if weak.Poses then table.find(weak.Poses, view.Pose) else wantsWeak then
			point = if weak.Bone
				then Sculpt.joint(view, weak.Bone, weak.Offset)
				else (view.Base * CFrame.new(weak.Offset)).Position
			size = weak.Radius
			break
		end
	end
	if now > wobbleUntil then
		wobbleUntil = now + between(0.25, 0.55)
		wobble = Vector3.new(between(-1, 1), between(-1, 1), between(-1, 1)) * math.tan(math.rad(skill.Spread))
	end
	local direct = point - from
	local goal = direct + wobble * direct.Magnitude
	local pitch, yaw = eye:ToEulerAnglesYXZ()
	local turn = (math.atan2(-goal.X, -goal.Z) - yaw + math.pi) % (2 * math.pi) - math.pi
	local ease, cap = 1 - math.exp(-9 * dt), TURN * dt
	CameraController.turn(
		math.clamp(turn * ease, -cap, cap),
		math.clamp((math.asin(goal.Unit.Y) - pitch) * ease, -cap, cap)
	)
	return math.deg(eye.LookVector:Angle(direct)), math.deg(math.atan2(size, direct.Magnitude))
end

-- A qué distancia le va bien al arma que lleva: entre la primera y la segunda.
local function comfort(view: any): (number, number, boolean)
	local radius = view.Def.Radius * view.Scale
	local stats = WeaponStats.base(WeaponStats.idOfSlot(Input.currentSlot()) :: string) :: any
	if stats.Kind == "Melee" then
		return radius + 2, radius + stats.Range * 0.6, true
	end
	-- El trabuco reparte sus perdigones: hay que pegarse más.
	local far = math.min(stats.FalloffStart * (if stats.Pellets > 1 then 0.5 else 0.8), 34)
	return far * 0.47, far, false
end

local planned: Vector3?, planAt = nil, 0
local RUN = 40 -- studs por segundo a la carrera

-- Hacia dónde ir sin que le den, y si solo se libra con un dash. `wish` es hacia donde iría si no hubiera peligro.
local function route(body: Vector3, wish: Vector3, now: number): (Vector3, boolean)
	local cost, soonest = danger(body, body + wish * 22, RUN, now)
	if cost < 0.05 then
		return wish, false
	end
	local best, bestWay = cost + 0.05, wish
	local urgent = cost >= 0.6 and soonest < 0.24
	local rest, restSoon = danger(body, body, RUN, now)
	if rest + 0.1 < best then
		best, bestWay = rest + 0.1, Vector3.zero
		urgent = rest >= 0.6 and restSoon < 0.24
	end
	for index = 0, 15 do
		local angle = index / 16 * math.pi * 2
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		for _, distance in { 9, 18, 32 } do
			local goal = body + way * distance
			local toll, soon = danger(body, goal, RUN, now)
			local price = toll
				+ 0.1 * (1 - way:Dot(wish))
				+ math.max(flat(goal - center).Magnitude - reach - 5, 0) * 0.05
			if price < best then
				best, bestWay = price, way
				urgent = toll >= 0.6 and soon < 0.24
			end
		end
	end
	return bestWay, urgent
end

-- El mástil más cercano que aún funciona (Manta) o el abrigo de una roca (Farolero, Su Piojeza).
local function shelter(species: string, body: Vector3, foe: Vector3, now: number): Vector3?
	local rules = BossConfig[species]
	local posts = rules.Masts or rules.Rocks or rules.Stones
	local best: Vector3?, distance = nil, math.huge
	for index = 1, posts.Count do
		local angle = (index + (posts.Turn or -0.5)) / posts.Count * math.pi * 2
		local spot = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * posts.Reach
		if species == "manta" then
			spot -= flat(spot - center).Unit * 6
		else
			spot += flat(spot - foe).Unit * (posts.Width / 2 + 5)
		end
		local gap = flat(spot - body).Magnitude
		if now > (burnt[index] or 0) and gap < distance then
			best, distance = spot, gap
		end
	end
	return best
end

-- Adónde ir para subirse al cajón más cercano (Coach Puffer). Salta al llegar, y arriba se queda quieto.
local function climb(species: string, body: Vector3, now: number): Vector3
	local boxes = BossConfig[species].Boxes
	local best, distance = body, math.huge
	for index = 1, boxes.Count do
		local angle = (index + boxes.Turn) / boxes.Count * math.pi * 2
		local spot = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * boxes.Reach
		local gap = flat(spot - body).Magnitude
		if gap < distance then
			best, distance = spot, gap
		end
	end
	local above = body.Y - center.Y > boxes.Tall + 1.5
	if not above and distance < 13 and now > climbReady then
		climbReady = now + 0.75
		tap("JumpAction")
	end
	return if distance > 2 then flat(best - body).Unit else Vector3.zero
end

local function step(dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = Input.humanoid()
	if not root or not humanoid or humanoid.Health <= 0 then
		release()
		return
	end
	local now, body = os.clock(), root.Position
	forget(now)
	local boss = findBoss()
	local view = pickTarget(body, boss)
	local asleep = if view then nil else sleeper()
	local toward = flat((if view then view.Center elseif asleep then asleep.Center else center) - body)
	local distance = toward.Magnitude
	local ahead = if distance > 0.1 then toward.Unit else Vector3.zAxis
	local near, far, melee = 16, 34, false
	if view then
		near, far, melee = comfort(view)
		-- Con una de filo se apunta desde el cuerpo: la cámara va detrás, y el bicho puede quedar en medio. Con las de
		-- fuego se dispara solo con la mira encima, como hace el juego en móvil.
		local off, size = aimAt(view, if melee then body else CameraController.Aim.Position, dt)
		press("FireAction", if melee then distance < far + 4 and off < 50 else off < size)
	else
		press("FireAction", false)
	end
	if asleep then
		steer(if distance > 4 then ahead else Vector3.zero)
		return
	end
	if mode == "shoot" then
		steer(if distance > far then ahead elseif distance < near then -ahead else Vector3.zero)
		return
	end
	local spinning = boss ~= nil and boss.Pose == Pose.Spin
	if spinning and view == boss then
		near, far = math.max(near, 26), math.max(far, 34) -- da vueltas: ni acercarse
	end

	-- Moverse: vueltas a media distancia, cambiando de lado y parándose a ratos para apuntar.
	if now > strafeUntil then
		strafeUntil = now + between(0.7, 1.8)
		strafe = if math.random() < 0.5 then -1 else 1
	end
	if now > stillUntil then
		stillUntil = now + between(1.2, 2.8)
		still = math.random() < skill.Still
	end
	local side = ahead:Cross(UP) * strafe
	local way = side * 0.8
	if still then
		way = Vector3.zero
	elseif distance > far then
		way = ahead + side * 0.3
	elseif distance < near then
		way = -ahead + side * 0.6
	end
	if spinning and view ~= boss then
		local gap = flat(body - boss.Center)
		if gap.Magnitude < 26 and gap.Magnitude > 0.1 then
			way = gap.Unit + side * 0.6 -- tampoco persiguiendo a un secuaz
		end
	end
	-- Sin salirse de la guarida, tampoco al esquivar.
	local out = flat(body - center)
	if out.Magnitude > reach then
		way = side * 0.4 - out.Unit
	end
	local species = if boss then boss.Species else ""
	local hiding = (species == "farolero" or species == "piojeza") and now < hideUntil
	if hiding or (species == "manta" and now < markedUntil) then
		local spot = shelter(species, body, boss.Center, now)
		if spot then
			local offset = flat(spot - body)
			way = if offset.Magnitude > 3 then offset.Unit else Vector3.zero
		end
	end
	local urgent = false
	if now >= frozen and now < thaw then
		-- Luz roja: ni un paso
		release()
		press("FireAction", view ~= nil)
		return
	end
	local climbing = species == "entrenador" and now > climbFrom and now < climbUntil
	if climbing then
		planned = climb(species, body, now)
	elseif now > planAt or not planned then
		planAt = now + 0.06
		planned, urgent = route(body, way, now)
	end
	hop(body, flat(root.AssemblyLinearVelocity), now)

	-- El dash: para soltarse de una telaraña, o si andando no llega.
	if Actions.web() > 0 then
		caughtAt = caughtAt or now + skill.Free * between(0.7, 1.3)
		urgent = now > (caughtAt :: number)
	else
		caughtAt = nil
	end
	-- Si tiran de él, otro dash hacia fuera
	if (root:GetAttribute("PullUntil") :: number? or 0) > time() and math.random() < skill.Dodge * dt * 6 then
		planned, urgent = -ahead, true
	end
	local _, charged = Actions.dash()
	press("SprintAction", true)
	steer(planned :: Vector3)
	if urgent and charged and now > dashReady then
		dashReady = now + 0.6
		tap("DashAction")
	end
end

-- El capitán (la batalla en el mar) ------------------------------------------------------------------
-- Lleva el timón y dispara desde él. Cada poco imagina adónde lo llevaría cada postura del timón y se queda con la que menos
-- duele; a igualdad, con la que deja al Tragamares de costado, que es cuando disparan los cañones. Si lo que viene es a la
-- cubierta, suelta el timón, corre y vuelve.

local HELM = BoatConfig.Helm + UP * 3
local HANDLING = BoatConfig.Handling
local HORIZON, TICK = 3, 0.15
local DECK = { Side = 15, Front = -48, Back = 40 } -- por dónde se corre
local COURSES: { { number } } = {} -- { gas, timón, turbo }
for _, throttle in { 1, 0, -1 } do
	for _, wheel in { 0, -1, 1 } do
		table.insert(COURSES, { throttle, wheel, 0 })
		if throttle > 0 then
			table.insert(COURSES, { throttle, wheel, 1 })
		end
	end
end

-- El agua del remolino, como la mueve BoatSim.
local function current(boat: BasePart, at: Vector3): Vector3
	local whirl = boat:GetAttribute("WhirlAt")
	if typeof(whirl) ~= "Vector3" then
		return Vector3.zero
	end
	local offset = flat(whirl - at)
	local depth = 1 - offset.Magnitude / SimWorld.number(boat, "WhirlReach", 1)
	if depth <= 0 or offset.Magnitude < 1 then
		return Vector3.zero
	end
	local strength = math.min(depth * 5, 1) * (0.35 + 0.65 * depth)
	local pull, spin = SimWorld.number(boat, "WhirlPull", 0), SimWorld.number(boat, "WhirlSpin", 0)
	return (offset.Unit * pull + offset.Unit:Cross(UP) * spin) * strength
end

-- Lo que costaría mantener esa postura del timón los próximos segundos.
local function toll(boat: BasePart, course: { number }, foe: Vector3?, now: number): number
	-- Con gas y timón a la vez, la palanca va en diagonal
	local lean = if course[1] ~= 0 and course[2] ~= 0 then math.sqrt(0.5) else 1
	local throttle, wheel, boost = course[1] * lean, course[2] * lean, course[3] == 1
	local look = flat(boat.CFrame.LookVector).Unit
	local at, yaw = flat(boat.Position), math.atan2(-look.X, -look.Z)
	local speed = (boat.AssemblyLinearVelocity - current(boat, at)):Dot(look)
	local gear = SimWorld.number(boat, "SpeedMul", 1) * (1 - SimWorld.number(boat, "Drag", 0))
	local top = throttle * (if throttle < 0 then HANDLING.ReverseSpeed else gear * HANDLING.MaxSpeed)
	if boost then
		top = throttle * gear * HANDLING.BoostSpeed
	end
	local whirl = boat:GetAttribute("WhirlAt")
	local arena, fangs = BossConfig.tragamares.Arena, BossConfig.tragamares.Fangs
	-- Ciar o pararse, solo si de verdad hace falta: nadie navega así
	local cost = if throttle < 0 then 0.5 elseif throttle == 0 then 0.35 else 0
	local struck: { [Threat]: boolean } = {}
	for passed = TICK, HORIZON, TICK do
		local rate = if math.abs(top) > math.abs(speed)
			then HANDLING.Accel * (if boost then 1.5 else 1)
			else HANDLING.Brake
		speed += math.clamp(top - speed, -rate * TICK, rate * TICK)
		local agility = math.clamp(math.abs(speed) / 26, 0.35, 1)
		yaw -= wheel * HANDLING.TurnRate * agility * (if speed < -2 then -1 else 1) * TICK
		local frame = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
		at += (frame.LookVector * speed + current(boat, at)) * TICK
		local body, clock = (frame * CFrame.new(HELM)).Position, now + passed
		for _, threat in threats do
			local live = if threat.To
				then clock >= threat.Hit and clock <= threat.To
				else math.abs(clock - threat.Hit) <= TICK / 2
			if live and not threat.Jump and not threat.Deck and not struck[threat] and now >= threat.From then
				if threat.Inside(body, clock) then
					struck[threat] = threat.Once or threat.To == nil
					cost += if threat.Once or not threat.To then 1 else 0.3
				end
			end
		end
		-- Que no se acerque al borde, ni a una roca, ni a la boca del remolino
		cost += math.max((at - center).Magnitude - arena * 0.72, 0) * 0.0012
		for index = 1, fangs.Count do
			local angle = (index + fangs.Turn) / fangs.Count * math.pi * 2
			local spot = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * fangs.Reach
			cost += math.max(75 - flat(at - spot).Magnitude, 0) * 0.002
		end
		if typeof(whirl) == "Vector3" then
			cost += math.max(210 - flat(at - whirl).Magnitude, 0) * 0.0016
		end
		if foe then
			local offset = frame:PointToObjectSpace(Vector3.new(foe.X, 0, foe.Z))
			local aside = math.deg(math.atan2(math.abs(offset.Z), math.abs(offset.X)))
			cost += math.max(aside - BoatConfig.Cannon.Arc * 0.8, 0) * 0.0005
			cost += math.max(offset.Magnitude - 190, 0) * 0.0003
		end
	end
	return cost
end

local bearing, bearingAt = COURSES[1], 0
local grabAt = 0
local evading = 0 -- hasta cuándo no vuelve al timón

-- Lo que va a caer en ese punto de la cubierta dentro de un rato.
local function deckDanger(point: Vector3, now: number, ahead: number): (boolean, number)
	local soonest = math.huge
	for _, threat in threats do
		if threat.Deck and now >= threat.From and threat.Hit < now + ahead and threat.Inside(point, threat.Hit) then
			soonest = math.min(soonest, threat.Hit - now)
		end
	end
	return soonest < math.huge, soonest
end

local function sail(dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = Input.humanoid()
	local model, boat = SimWorld.getBoat()
	if not root or not humanoid or humanoid.Health <= 0 or not model or not boat then
		release()
		return
	end
	local now, body = os.clock(), root.Position
	forget(now)
	local view = pickTarget(body)
	if view then
		local off, size = aimAt(view, CameraController.Aim.Position, dt)
		press("FireAction", off < size)
	else
		press("FireAction", false)
	end
	local spot = boat.CFrame:PointToObjectSpace(body)
	local platform = SimWorld.velocityAt(boat, body)
	local helm = root:GetAttribute("Helm") == true
	local hot, soon = deckDanger(spot, now, 1.6)
	if helm then
		if hot then
			evading = now + soon + 0.15
			tap("JumpAction")
			return
		end
		if now > bearingAt then
			bearingAt = now + 0.12
			local best = math.huge
			for _, course in COURSES do
				local cost = toll(boat, course, if view then view.Center else nil, now)
					+ (if course == bearing then -0.02 else 0)
				if cost < best then
					best, bearing = cost, course
				end
			end
		end
		press("MoveAction", Vector2.new(bearing[2], bearing[1]))
		press("SprintAction", bearing[3] == 1)
		hop(body, flat(root.AssemblyLinearVelocity), now)
		return
	end

	-- A pie por la cubierta
	local goal = BoatConfig.Helm
	if hot or now < evading then
		local near = math.huge
		for x = -1, 1 do
			for z = DECK.Front, DECK.Back, 11 do
				local point = Vector3.new(x * DECK.Side * 0.7, spot.Y, z)
				local gap = (point - spot).Magnitude
				if gap < near and not deckDanger(point, now, 2) then
					near, goal = gap, point
				end
			end
		end
	end
	local offset = flat(boat.CFrame:VectorToWorldSpace(goal - spot))
	press("SprintAction", true)
	steer(if offset.Magnitude > 2 then offset.Unit else Vector3.zero)
	hop(body, flat(root.AssemblyLinearVelocity) - platform, now)
	local _, charged = Actions.dash()
	if hot and soon < 0.3 and charged and now > dashReady then
		dashReady = now + 0.6
		tap("DashAction")
	end
	local prompt = model:FindFirstChild("TomarTimon", true)
	if now > evading and now > grabAt and prompt and prompt:IsA("ProximityPrompt") then
		if (spot - BoatConfig.Helm).Magnitude < prompt.MaxActivationDistance - 2 then
			grabAt = now + prompt.HoldDuration + 0.4
			prompt:InputHoldBegin()
			task.delay(prompt.HoldDuration + 0.05, function()
				prompt:InputHoldEnd()
			end)
		end
	end
end

-- Antes que CameraController, que lee el giro en Camera - 1: si va después, la mira no se mueve.
RunService:BindToRenderStep("Robot", Enum.RenderPriority.Camera.Value - 2, function(dt)
	if mode == "sail" then
		sail(dt)
	elseif mode then
		step(dt)
	end
end)

-- Lo que pide el servidor ---------------------------------------------------------------------------

local orders: { [string]: (...any) -> any } = {}

function orders.equip(slot: number)
	while Input.currentSlot() ~= slot do
		Input.selectSlot(slot)
		task.wait(0.1)
	end
end

function orders.fight(level: string, home: Vector3, limit: number)
	skill, center, reach, wantsWeak = LEVELS[level], home, limit, false
	frozen, thaw, hideUntil, markedUntil = 0, 0, 0, 0
	climbFrom, climbUntil = 0, 0
	helper, cleanUntil = nil, 0
	table.clear(snubbed)
	table.clear(burnt)
	table.clear(threats)
	mode = "fight"
end

function orders.sail(level: string, home: Vector3)
	orders.fight(level, home, 0)
	bearingAt, grabAt, evading = 0, 0, 0
	mode = "sail"
end

function orders.shoot(level: string, weak: boolean)
	skill, wantsWeak = LEVELS[level], weak
	mode = "shoot"
end

function orders.rest()
	mode = nil
	release()
end

-- Camina por unos puntos, como quien juega: si se queda atascado, salta. Devuelve lo que fue pasando.
function orders.walk(points: { Vector3 }): { string }
	local lines: { string } = {}
	local root = (player.Character :: Model):WaitForChild("HumanoidRootPart") :: BasePart
	local began, jumps = os.clock(), 0
	for index, point in points do
		local best, bestAt = math.huge, os.clock()
		while true do
			task.wait()
			local offset = flat(point - root.Position)
			local distance = offset.Magnitude
			if distance < 4 then
				break
			elseif distance < best - 0.8 then
				best, bestAt = distance, os.clock()
			end
			local stuck = os.clock() - bestAt
			if stuck > 6 then
				release()
				local at = root.Position
				table.insert(
					lines,
					string.format(
						"ATASCADO camino del punto %d, en x = %.0f, y = %.0f, z = %.0f",
						index,
						at.X,
						at.Y,
						at.Z
					)
				)
				return lines
			elseif stuck > 1 then
				tap("JumpAction")
				jumps += 1
				task.wait(0.4)
			end
			local _, yaw = CameraController.Aim:ToEulerAnglesYXZ()
			local turn = (math.atan2(-offset.X, -offset.Z) - yaw + math.pi) % (2 * math.pi) - math.pi
			CameraController.turn(turn * 0.2, 0)
			steer(offset.Unit)
		end
		table.insert(
			lines,
			string.format("Punto %d: %.0f s, a %.0f de altura", index, os.clock() - began, root.Position.Y)
		)
	end
	release()
	table.insert(lines, `Llegó al final. Saltos: {jumps}`)
	return lines
end

local remote = ReplicatedStorage:WaitForChild("Robot") :: RemoteFunction
remote.OnClientInvoke = function(name: string, ...)
	return orders[name](...)
end
