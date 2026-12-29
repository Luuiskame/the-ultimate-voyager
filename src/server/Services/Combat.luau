--!strict
-- Valida y aplica los golpes de los jugadores.
--
-- La simulación (WeaponSim) registra cada ataque LEGAL con un número de secuencia: arma correcta,
-- cadencia, munición... El cliente solo dice "con el ataque N le di a estos bichos" y aquí se
-- comprueba que ese ataque existió, que quedaban balas por repartir y que el blanco estaba a tiro.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local WeaponSim = require(ReplicatedStorage.Shared.Simulation.WeaponSim)
local WeaponStats = require(ReplicatedStorage.Shared.WeaponStats)
local Boat = require(script.Parent.Boat)
local Monsters = require(script.Parent.Monsters)
local Profiles = require(script.Parent.Profiles)

type Shot = WeaponSim.Shot
type Record = {
	Shot: Shot,
	At: number,
	Budget: number, -- impactos que aún puede reclamar
	Hits: { [number]: number }, -- a quién le dio ya, y cuándo
	Back: { [number]: boolean }, -- a quién le dio otra vez el Fénix, al volver
	Blasted: boolean,
	Chained: boolean, -- ¿ya saltó la descarga de este golpe?
}
type HitReport = { number | boolean }

local Kind = WeaponSim.Kind
local Combat = {}

local KEEP = 6 -- segundos que se recuerda un ataque (lo que tarda en explotar un pato)
local LAG_SLACK = 12 -- margen por el retraso de red
local MAX_MELEE = 14
-- Poderes que le dan una sola vez a cada bicho que pillan, como un golpe de filo.
local SWEEPS = { Bash = true, Pierce = true }
local TURN = 0.15 -- lo que tarda como poco el Fénix en volver sobre alguien al que ya atravesó

local records: { [Player]: { [number]: Record } } = {}
local waiting: { [Player]: { [number]: { () -> () } } } = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function angleBetween(a: Vector3, b: Vector3): number
	if a.Magnitude < 0.01 or b.Magnitude < 0.01 then
		return 0
	end
	return math.deg(math.acos(math.clamp(a.Unit:Dot(b.Unit), -1, 1)))
end

-- Daño en área. La usan arpones, patos, anclazos, minas...
function Combat.explode(
	position: Vector3,
	radius: number,
	damage: number,
	knockback: number,
	by: Player?,
	kind: string?
): boolean
	local killed = false
	for _, m in Monsters.inRadius(position, radius) do
		local center = Monsters.center(m)
		local offset = center - position
		local edge = math.clamp((offset.Magnitude - Monsters.radius(m)) / radius, 0, 1)
		local direction = if flat(offset).Magnitude > 0.5 then flat(offset).Unit else Vector3.new(0, 0, -1)
		local _, died = Monsters.damage(m, damage * (1 - edge * 0.45), {
			By = by,
			Direction = direction,
			Knockback = knockback * (1 - edge * 0.4),
			Lift = knockback * 0.8,
			Kind = kind,
		})
		killed = killed or died
	end
	return killed
end

local function onShot(shot: Shot)
	local list = records[shot.Player]
	if not list then
		return
	end
	local now = os.clock()
	local budget = 0
	if shot.Kind == Kind.Impact then
		-- El anclazo no necesita aviso del cliente: explota donde cae.
		local root = Profiles.root(shot.Player)
		task.defer(function()
			local position = (if root then root.Position else shot.Origin) - Vector3.new(0, 2, 0)
			local alt = shot.Stats.Alt
			Combat.explode(position, alt.Radius, alt.Damage, alt.Knockback, shot.Player, "Slam")
		end)
	elseif shot.Stats.Kind == "Melee" or shot.Kind == Kind.Alt and SWEEPS[shot.Stats.Alt.Kind] then
		budget = if shot.Stats.Alt.Kind == "Phoenix" then MAX_MELEE * 2 else MAX_MELEE
	elseif shot.Kind == Kind.Primary then
		budget = shot.Stats.Pellets
	elseif shot.Stats.Alt.Kind == "Fan" then
		budget = 1
	elseif shot.Stats.Alt.Kind == "Blast" then
		budget = shot.Stats.Pellets * math.max(shot.Step, 1)
	end
	for seq, record in list do
		if now - record.At > KEEP then
			list[seq] = nil
		end
	end
	list[shot.Seq] = { Shot = shot, At = now, Budget = budget, Hits = {}, Back = {}, Blasted = false, Chained = false }

	-- ¿El aviso del cliente llegó antes que su propio disparo? Ahora sí se atiende.
	local pending = waiting[shot.Player] and waiting[shot.Player][shot.Seq]
	if pending then
		waiting[shot.Player][shot.Seq] = nil
		for _, callback in pending do
			task.defer(callback)
		end
	end
end

-- Ejecuta `callback` con el registro del ataque, esperando un poco si todavía no existe.
local function withRecord(player: Player, seq: any, callback: (Record) -> ())
	if type(seq) ~= "number" or seq ~= seq or not records[player] then
		return
	end
	local function run()
		local record = records[player] and records[player][seq]
		if record then
			callback(record)
		end
	end
	if records[player][seq] then
		run()
		return
	end
	local queue = waiting[player]
	local size = 0
	for _ in queue do
		size += 1
	end
	if size > 40 then
		return
	end
	queue[seq] = queue[seq] or {}
	table.insert(queue[seq], run)
	task.delay(0.8, function()
		if waiting[player] then
			waiting[player][seq] = nil
		end
	end)
end

-- El que ataca ya vio su explosión; se la contamos a los demás.
local function showBlast(player: Player, position: Vector3, radius: number, style: string?)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			Net.event("FxEvent"):FireClient(other, "Blast", position, radius, style)
		end
	end
end

-- Descarga de la espada morada: del bicho golpeado salta a los que tenga más cerca.
local function chain(player: Player, record: Record, from: Vector3)
	local def = record.Shot.Stats.Chain
	if not def or record.Chained then
		return
	end
	record.Chained = true
	type Near = { Center: Vector3, Distance: number, Monster: any }
	local near: { Near } = {}
	for _, m in Monsters.inRadius(from, def.Radius) do
		if not record.Hits[m.Id] and not m.Dead then
			local center = Monsters.center(m)
			table.insert(near, { Center = center, Distance = (center - from).Magnitude, Monster = m })
		end
	end
	table.sort(near, function(a: Near, b: Near)
		return a.Distance < b.Distance
	end)
	local points: { Vector3 } = { from }
	for index = 1, math.min(#near, def.Count) do
		local target = near[index]
		table.insert(points, target.Center)
		Monsters.damage(target.Monster, def.Damage, { By = player, Kind = "Melee" })
	end
	if #points > 1 then
		Net.event("FxEvent"):FireAllClients("Chain", from, points)
	end
end

local function applyHits(player: Player, record: Record, reports: { HitReport })
	local shot, stats = record.Shot, record.Shot.Stats
	local root = Profiles.root(player)
	local origin = if root then root.Position else shot.Origin
	local alt = shot.Kind == Kind.Alt
	-- ¿Le da una sola vez a cada bicho?
	local melee = stats.Kind == "Melee" or (alt and SWEEPS[stats.Alt.Kind] == true)
	local bird = alt and stats.Alt.Kind == "Phoenix"
	local now = os.clock()
	if melee and now - record.At > 1.2 + (if bird then stats.Alt.Range / stats.Alt.Speed * 2.5 else 0) then
		return
	end

	-- `spread` son grados a cada lado de la mira; `width`, studs a cada lado.
	local range, spread, damage, knockback = stats.Range, stats.Spread, stats.Damage, stats.Knockback
	local width = 0
	if alt then
		local power = stats.Alt
		damage, knockback = power.Damage, power.Knockback
		if power.Kind == "Wave" or power.Kind == "Pierce" then
			range, spread, width = power.Range + power.Radius, 0, power.Radius
		elseif bird then
			range, spread, width = power.Range + power.Radius, 15, power.Radius -- 15: lo que corres mientras vuela
		elseif power.Kind == "Bash" then
			range, spread = power.Range, power.Radius / 2 + 25
		elseif melee then
			range, spread = power.Range + power.Radius, 180
		else
			range, spread = power.Range, power.Radius
		end
	elseif melee then
		local step = stats.Combo[math.max(shot.Step, 1)]
		range, spread, damage, knockback = step.Reach, step.Arc / 2 + 25, step.Damage, step.Knockback
	end

	local first: Vector3? = nil
	local killedAny = false
	for index, report in reports do
		if index > MAX_MELEE or record.Budget <= 0 then
			break
		end
		local id, amount, crit = report[1], report[2], report[3] == true
		if type(id) ~= "number" or type(amount) ~= "number" or amount ~= amount then
			continue
		end
		local m = Monsters.All[id]
		if not m or m.Dead then
			continue
		end
		-- El Fénix pasa dos veces: al ir y, desde donde estés, al volver.
		local before = if melee then record.Hits[id] else nil
		local back = before ~= nil and bird and not record.Back[id] and now - before > TURN
		if before and not back then
			continue
		end
		crit = crit and Monsters.canCrit(m)
		local center = Monsters.center(m)
		local offset = center - origin
		local distance = offset.Magnitude
		local size = Monsters.span(m)
		local slack = LAG_SLACK + m.Speed * 0.3
		if distance > range + size + slack then
			continue
		end
		if distance > size + 14 and not back then
			local allowed = spread + math.deg(math.atan2(size + width + slack * 0.5, distance)) + 8
			local aim: Vector3, toward: Vector3 = shot.Look, offset
			if alt and stats.Alt.Kind == "Wave" then
				aim, toward = flat(aim), flat(toward) -- corre pegada al suelo aunque se mire hacia abajo
			end
			if angleBetween(aim, toward) > allowed then
				continue
			end
		end
		local count = if melee then 1 else math.clamp(math.floor(amount), 1, record.Budget)
		record.Budget -= count
		if back then
			record.Back[id] = true
		else
			record.Hits[id] = now
		end
		first = first or center
		local total = damage * count * (if crit then stats.CritMultiplier else 1)
		if not melee then
			-- A un bicho enorme se le da en lo que tenga más cerca
			total *= WeaponStats.falloff(stats, if m.Def.Span then math.max(distance - size * 0.6, 0) else distance)
		end
		local direction = if flat(offset).Magnitude > 0.5 then flat(offset).Unit else flat(shot.Look)
		local _, died = Monsters.damage(m, total, {
			By = player,
			Crit = crit,
			Direction = direction,
			Knockback = knockback * (if melee then 1 else math.min(count, 6)),
			Lift = if melee and (shot.Step >= 2 or alt) then knockback * 0.6 else 0,
			Kind = if melee then "Melee" else "Gun",
			Fire = stats.Burn ~= nil,
		})
		killedAny = killedAny or died
		if stats.Burn and not died then
			Monsters.ignite(m, player, stats.Burn)
		end
	end

	if first and not alt and stats.Chain and shot.Step == stats.Chain.Step then
		chain(player, record, first)
	end
	local burst = stats.Burst
	if first and not alt and burst and shot.Step == burst.Step and not record.Blasted then
		record.Blasted = true
		Combat.explode(first, burst.Radius, burst.Damage, burst.Knockback, player, "Blast")
		showBlast(player, first, burst.Radius, "Blaze")
	end

	-- Tajo relámpago: si derribas a alguien, puedes repetir.
	if killedAny and alt and stats.Alt.Kind == "DashSlash" then
		local humanoid = Profiles.humanoid(player)
		if humanoid then
			humanoid:SetAttribute("Alt" .. shot.Slot, 0)
		end
	end
end

local function applyBlast(player: Player, record: Record, position: Vector3, directId: any)
	local shot, stats = record.Shot, record.Shot.Stats
	if record.Blasted then
		return
	end
	local radius, damage, knockback, range, speed
	if stats.Kind == "Projectile" and shot.Kind == Kind.Primary then
		radius, damage, knockback, range, speed =
			stats.Radius, stats.Damage, stats.Knockback, stats.Range, stats.ProjectileSpeed
	elseif stats.Alt.Kind == "Duck" and shot.Kind == Kind.Alt then
		local alt = stats.Alt
		radius, damage, knockback, range, speed = alt.Radius, alt.Damage, alt.Knockback, alt.Range, alt.Speed
	else
		return
	end
	local elapsed = os.clock() - record.At
	local carried = if Boat.Root then Boat.Root.AssemblyLinearVelocity.Magnitude * elapsed else 0
	local distance = (position - shot.Origin).Magnitude
	if distance > range + 40 + carried or distance > (elapsed + 0.5) * speed * 1.4 + 30 + carried then
		return
	end
	record.Blasted = true

	-- Impacto directo: daño completo garantizado y con derecho a "crítico" del arpón.
	local direct = if type(directId) == "number" then Monsters.All[directId] else nil
	if
		direct
		and (Monsters.center(direct) - position).Magnitude < Monsters.span(direct) + LAG_SLACK + direct.Speed * 0.3
	then
		local look = flat(shot.Look)
		Monsters.damage(direct, damage, {
			By = player,
			Crit = true,
			Direction = if look.Magnitude > 0.05 then look.Unit else Vector3.zAxis,
			Knockback = knockback,
			Lift = knockback * 0.6,
			Kind = "Blast",
		})
		damage *= 0.55
	end
	Combat.explode(position, radius, damage, knockback, player, "Blast")
	showBlast(player, position, radius)
end

function Combat.start()
	WeaponSim.onShot = onShot

	local function add(player: Player)
		records[player] = {}
		waiting[player] = {}
	end
	Players.PlayerAdded:Connect(add)
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		records[player] = nil
		waiting[player] = nil
	end)

	Net.event("WeaponHit").OnServerEvent:Connect(function(player: Player, seq: any, reports: any)
		if type(reports) ~= "table" or #reports == 0 or #reports > MAX_MELEE then
			return
		end
		for _, report in reports do
			if type(report) ~= "table" then
				return
			end
		end
		withRecord(player, seq, function(record)
			applyHits(player, record, reports)
		end)
	end)

	Net.event("WeaponBlast").OnServerEvent:Connect(function(player: Player, seq: any, position: any, directId: any)
		if typeof(position) ~= "Vector3" or position ~= position then
			return
		end
		withRecord(player, seq, function(record)
			applyBlast(player, record, position, directId)
		end)
	end)
end

return Combat
