--!strict
-- La Manta Eléctrica (novena isla): vuela, y desde el aire solo le llegan los tiros. Cuatro mástiles rodean su sitio: si uno
-- de sus rayos cae al lado de un mástil, la descarga le vuelve por el cable y se cae al suelo. Ese mástil tarda en
-- recuperarse, así que hay que ir cambiando.
--   rayo      te persigue una marca y cae donde estés un momento antes
--   picado    cruza la arena a ras de suelo
--   granizo   círculos por todas partes
--   cables    se encienden entre los mástiles: se saltan
--   comba     un cable que da vueltas alrededor del centro: también se salta
--   arropar   se deja caer encima, abierta del todo
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)

type Fight = Fight.Fight

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.manta
local MASTS = RULES.Masts
local flat, unit = Moves.flat, Moves.unit

local function mastSpot(b: Fight, index: number): Vector3
	local angle = (index - 0.5) / MASTS.Count * TAU
	return b.Home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * MASTS.Reach
end

local function burnt(b: Fight, index: number): boolean
	return os.clock() < (b.Data.Burnt[index] or 0)
end

local function mastNear(b: Fight, at: Vector3): number?
	for index = 1, MASTS.Count do
		if not burnt(b, index) and flat(at - mastSpot(b, index)).Magnitude <= RULES.Bolt.Near then
			return index
		end
	end
	return nil
end

-- Volar ---------------------------------------------------------------------------------------------------

local function glide(b: Fight, goal: Vector3, speed: number, dt: number)
	local m = b.Boss
	local offset = goal - m.Position
	local step = math.min(speed * dt, offset.Magnitude)
	if offset.Magnitude > 0.1 then
		m.Position += offset.Unit * step
	end
end

-- Da vueltas sobre la arena.
local function hover(b: Fight, seconds: number, each: ((number) -> boolean?)?)
	local m = b.Boss
	b:wait(seconds, function(dt, passed)
		b.Data.Turn = (b.Data.Turn or 0) + dt * RULES.Fly.Turn
		local angle = b.Data.Turn
		local reach = RULES.Fly.Reach
		local height = RULES.Fly.Height + math.sin(angle * 2.3) * 2
		local goal = b.Home + Vector3.new(math.cos(angle) * reach, height, math.sin(angle) * reach)
		local before = m.Position
		glide(b, goal, RULES.Fly.Speed, dt)
		Moves.face(m, flat(m.Position - before), dt, 5)
		return if each then each(passed) else nil
	end)
end

local function flyTo(b: Fight, goal: Vector3, limit: number, speed: number, look: Vector3?)
	local m = b.Boss
	b:wait(limit, function(dt)
		glide(b, goal, speed, dt)
		Moves.face(m, flat((look or goal) - m.Position), dt, 8)
		return (goal - m.Position).Magnitude < 1.5
	end)
end

local function rise(b: Fight)
	b.Soft, b.Open = RULES.Fly.Soft, false
	b:pose(Pose.Air)
	flyTo(b, b.Boss.Position + UP * RULES.Fly.Height, 0.7, 30)
	b:pose(Pose.Idle)
end

local function fall(b: Fight, seconds: number): Vector3
	local m = b.Boss
	local from = m.Position
	local spot = b:inside(from, 8)
	b:wait(seconds, function(_, passed)
		m.Position = from:Lerp(spot, math.min(passed / seconds, 1) ^ 2)
		return nil
	end)
	m.Position = spot
	return spot
end

-- Ataques -------------------------------------------------------------------------------------------------

-- El mástil le devuelve la descarga.
local function short(b: Fight, mast: number)
	local rules = RULES.Short
	b.Data.Burnt[mast] = os.clock() + rules.Burnt
	b:own("Short", mast, rules.Burnt)
	b:say("Calambre")
	b:pose(Pose.Stun)
	b:event("Quake", fall(b, 0.5), 0.7)
	b.Soft = rules.Soft
	b:expose(rules.Rest)
	rise(b)
end

local function bolts(b: Fight)
	local rules = RULES.Bolt
	if not b.Data.Taught then
		b.Data.Taught = true
		b:tip("Make the lightning strike next to a mast!")
	end
	for _ = 1, rules.Count[b.Chapter] do
		local victims = b:crowd(b:share(3))
		b:pose(Pose.Charge)
		for _, victim in victims do
			b:mark(victim, rules.Follow, rules.Radius, "Bolt")
		end
		hover(b, rules.Follow)
		local points: { Vector3 } = {}
		for _, victim in victims do
			local now = b:fresh(victim)
			if now and now.Player == victim.Player then
				local at = Vector3.new(now.Position.X, b:floor(now.Position.X, now.Position.Z), now.Position.Z)
				b:event("Circle", at, rules.Radius, rules.Lock)
				table.insert(points, at)
			end
		end
		b:wait(rules.Lock)
		local hit: number? = nil
		b:pose(Pose.Cast)
		for _, at in points do
			local mast = mastNear(b, at)
			b:own("Bolt", at, mast or 0)
			b:touch(at, rules.Radius, rules.Blow)
			hit = hit or mast
		end
		if hit then
			short(b, hit)
			return
		end
		hover(b, rules.Every)
	end
end

local function swoop(b: Fight)
	local m = b.Boss
	local rules = RULES.Swoop
	b:say("Picado")
	for pass = 1, rules.Passes[b.Chapter] do
		local victim = b:pick()
		if not victim then
			return
		end
		-- Se aleja hasta el borde y desde ahí se lanza
		local away = unit(flat(m.Position - victim.Position))
		local start = b:inside(b.Home + away * b.Arena)
		b:pose(Pose.Move)
		flyTo(b, start + UP * RULES.Fly.Height, 1.1, 74, victim.Position)
		local now = b:fresh(victim) or victim
		start = b:inside(m.Position)
		local way = unit(flat(b:ahead(now, 0.35) - start))
		local length = b:edge(start, way)
		local warn = if pass == 1 then rules.Warn else rules.Again
		b:warn(Pose.Windup, warn)
		b:line(start, way, length, rules.Width, warn)
		b:wait(warn, function(dt)
			Moves.face(m, way, dt, 14)
			return nil
		end)
		b:pose(Pose.Attack)
		b:event("Strike", m.Id)
		local struck: { [Player]: boolean } = {}
		local high = m.Position.Y - start.Y
		b:wait(length / rules.Speed, function(_, passed)
			local along = passed * rules.Speed
			local curve = (2 * along / length - 1) ^ 4
			m.Position = start + way * along + UP * (1.5 + (high - 1.5) * curve)
			m.Yaw = Moves.yawOf(way)
			if curve < 0.4 then
				b:touch(start + way * along, rules.Width / 2, rules.Blow, struck, way)
			end
			return nil
		end)
		b:pose(Pose.Idle)
	end
	hover(b, 0.5)
end

local function shower(b: Fight, waves: number)
	local rules = RULES.Hail
	for _ = 1, waves do
		for index = 1, rules.Count do
			local at = b:around(math.random(), math.sqrt(math.random()) * b.Arena * 0.94)
			local near = b.Present[(index - 1) // 2 % math.max(#b.Present, 1) + 1]
			if index % 2 == 1 and near then
				-- La mitad, cerca de alguien
				at = b:inside(near.Position + Vector3.new(math.random(-12, 12), 0, math.random(-12, 12)))
			end
			-- Una detrás de otra: repiquetea, y al móvil no le llegan todas en el mismo cuadro
			b:later((index - 1) * 0.045, function()
				b:own("Stone", at, rules.Warn)
				b:circle(at, rules.Radius, rules.Warn, rules.Blow, "Hail")
			end)
		end
		b:wait(rules.Every)
	end
end

local function hail(b: Fight)
	b:say("Granizo")
	b:pose(Pose.Cast)
	b:also(function()
		shower(b, RULES.Hail.Waves[b.Chapter])
	end)
	hover(b, RULES.Hail.Waves[b.Chapter] * RULES.Hail.Every + RULES.Hail.Warn)
end

-- De fondo: no deja de granizar en lo que queda de tramo.
local function storming(b: Fight)
	b:also(function()
		while true do
			b:wait(RULES.Hail.Always[b.Chapter])
			shower(b, 1)
		end
	end)
end

local function cables(b: Fight)
	local rules = RULES.Cables
	b:tip("Jump over the cords!")
	b:pose(Pose.Charge)
	for round = 1, rules.Rounds[b.Chapter] do
		-- Unas veces los lados y otras la equis del centro
		local crossed = b.Chapter > 1 and round % 2 == 0
		local first = math.random(MASTS.Count)
		for index = 0, (if crossed then 1 else rules.Sides[b.Chapter] - 1) do
			local from = (first + index - 1) % MASTS.Count + 1
			local to = (from + (if crossed then 2 else 1) - 1) % MASTS.Count + 1
			b:wire(mastSpot(b, from), mastSpot(b, to), rules.Warn, rules.Live, rules.Blow)
		end
		if b.Chapter > 1 then
			b:also(function()
				b:wait(rules.Warn)
				shower(b, 1)
			end)
		end
		hover(b, rules.Warn + rules.Live + 0.2)
	end
end

local function rope(b: Fight)
	local rules = RULES.Rope
	b.Still = "Aside" -- sus arañas miran: saltar la comba esquivándolas a la vez sería demasiado
	b:say("Comba")
	b:pose(Pose.Move)
	flyTo(b, b.Home + UP * rules.Height, 1.6, 60)
	b:warn(Pose.Charge, rules.Warn)
	b:tip("Jump the rope!")
	local start = math.random() * TAU
	local victim = b:closest()
	if victim then
		-- Empieza a un cuarto de vuelta de quien tiene más cerca: da tiempo a verla venir
		local offset = victim.Position - b.Home
		start = math.atan2(offset.Z, offset.X) + math.pi / 2
	end
	local speed = rules.Speed[b.Chapter] * (if math.random() < 0.5 then 1 else -1)
	b:own("Rope", b.Home, start, speed, b.Arena + 4, rules.Warn, rules.Seconds)
	b:wait(rules.Warn)
	b:pose(Pose.Spin)
	local next: { [Player]: number } = {}
	b:wait(rules.Seconds, function(dt, passed)
		local angle = start + speed * passed
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		for _, target in b.Targets do
			local plane = flat(target.Position - b.Home)
			local along = plane:Dot(way)
			local sweep = 1.8 + math.abs(along * speed) * dt * 0.5
			local close = math.abs(along) < b.Arena + 5 and (plane - way * along).Magnitude < sweep
			local low = target.Position.Y - 3 - b.Home.Y < 4 and b:grounded(target)
			if close and low and passed >= (next[target.Player] or 0) then
				next[target.Player] = passed + 0.7
				b:hurt(target, rules.Blow, b.Home)
			end
		end
		return nil
	end)
	b.Still = nil
	b:pose(Pose.Idle)
end

local function tuck(b: Fight)
	local m = b.Boss
	local rules = RULES.Tuck
	local victim = b:pick()
	if not victim then
		return
	end
	b:say("Dormir")
	b:pose(Pose.Move)
	b:wait(0.9, function(dt)
		local now = b:fresh(victim)
		if now then
			glide(b, b:inside(now.Position, 10) + UP * rules.Height, 80, dt)
			Moves.face(m, flat(now.Position - m.Position), dt, 5)
		end
		return nil
	end)
	local at = b:inside(m.Position, 10)
	b:warn(Pose.Air, rules.Warn)
	b:event("Circle", at, rules.Radius, rules.Warn + 0.22)
	b:wait(rules.Warn, function(dt)
		glide(b, at + UP * (rules.Height + 4), 20, dt)
		return nil
	end)
	b:pose(Pose.Attack)
	b:wait(0.22, function(_, passed)
		m.Position = at + UP * (rules.Height + 4) * (1 - math.min(passed / 0.22, 1) ^ 2)
		return nil
	end)
	m.Position = at
	b:event("Quake", at, 1)
	b:own("Flop")
	b:touch(at, rules.Radius, rules.Blow)
	b.Soft = 1.15
	b:expose(rules.Rest, Pose.Under)
	rise(b)
end

local MOVES: { [string]: (Fight) -> () } =
	{ Bolts = bolts, Swoop = swoop, Hail = hail, Cables = cables, Rope = rope, Tuck = tuck }

local function storm(b: Fight)
	-- Los rayos salen una vez de cada dos: son la forma de derribarla
	bolts(b)
	MOVES[b:draw(RULES.Program[b.Chapter])](b)
end

return {
	Chapters = {
		{
			Until = 0.66,
			Enter = function(b: Fight)
				rise(b)
			end,
			Play = storm,
		},
		{
			Until = 0.33,
			Enter = function(b: Fight)
				rise(b)
				b:event("Roar", b.Boss.Id)
				storming(b)
				rope(b)
			end,
			Play = storm,
		},
		{
			Until = 0,
			Enter = function(b: Fight)
				rise(b)
				b:say("Furia")
				b:event("Roar", b.Boss.Id)
				storming(b)
				rope(b)
			end,
			Play = storm,
		},
	},
	Ready = function(b: Fight)
		b.Data.Burnt = {}
		b.Data.Turn = math.random() * TAU
	end,
	-- Parece una manta de excursión olvidada en el suelo.
	Wakes = function(b: Fight)
		local _, gap = b:closest()
		return gap < RULES.WakeReach
	end,
	Intro = function(b: Fight)
		b:pose(Pose.Cower)
		b:say("Hola")
		b:wait(1)
		b:pose(Pose.Roar)
		b:event("Roar", b.Boss.Id)
		b:own("Light")
		b:wait(0.9)
	end,
} :: Fight.Plan
