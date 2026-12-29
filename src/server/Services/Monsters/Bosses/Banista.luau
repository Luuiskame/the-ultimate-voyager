--!strict
-- Sir Sudsworth (Volcancito): un elefante marino que no piensa salir del baño. El cráter es suyo, con sus cuatro bañeras.
--   ducha     un chorro recto que te manda por los aires
--   buceo     se mete en una bañera y revientan géiseres a los pies de cada uno. Sale por otra y cae en plancha: cuatro olas en
--             cruz, y el hueco está entre ellas
--   trago     aspira por la trompa: es su punto débil. Con daño suficiente se atraganta y queda panza arriba un buen rato; si
--             no, lo suelta todo de golpe en una ola que cruza el cráter
-- A media vida, además:
--   tapón     lo quita, y el desagüe arrastra a todo el mundo hacia el centro, donde da vueltas él. Acaba mareado
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)

type Fight = Fight.Fight

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.banista
local flat, unit = Moves.flat, Moves.unit

-- La bañera más cercana a un punto, sin contar aquella de la que viene.
local function pool(b: Fight, near: Vector3, except: Vector3?): Vector3
	local best, distance = b.Home, math.huge
	for _, spot in RULES.Pools do
		local at = b.Home + Vector3.new(spot.X, 0, spot.Y)
		local gap = flat(at - near).Magnitude
		if gap < distance and not (except and flat(at - except).Magnitude < 4) then
			best, distance = at, gap
		end
	end
	return best
end

local function shower(b: Fight, times: number)
	local m = b.Boss
	local rules = RULES.Shower
	b:say("Ducha")
	for _ = 1, times do
		local victim = b:pick()
		if not victim then
			return
		end
		b:warn(Pose.Windup, rules.Warn + rules.Lock)
		b:watch(victim, rules.Warn, 14)
		local from = m.Position
		local way = b:toward(b:ahead(b:fresh(victim) or victim, rules.Lead))
		b:line(from, way, rules.Length, rules.Width, rules.Lock)
		b:wait(rules.Lock, function()
			b:face(from + way * 20, 16)
			return nil
		end)
		b:pose(Pose.Throw)
		b:event("Jet", m.Id, from + way * 5 + UP * 5, way, rules.Length, rules.Width, rules.Seconds)
		local struck: { [Player]: boolean } = {}
		b:wait(rules.Seconds, function()
			b:strip(from, way, rules.Length, rules.Width, rules.Blow, struck)
			return nil
		end)
		b:wait(rules.Rest)
	end
end

-- Cae en plancha donde haya alguien: el golpe, y cuatro olas en cruz.
local function flop(b: Fight)
	local m = b.Boss
	local rules = RULES.Flop
	local victim = b:pick()
	local goal = b:inside(if victim then b:ahead(victim, rules.Lead) else b.Home, 10)
	b:pose(Pose.Air)
	b:say("Plancha")
	b:event("Circle", goal, rules.Radius, rules.Flight)
	b:leap(goal, rules.Flight, rules.Height)
	b:pose(Pose.Beat)
	b:own("Splat", goal)
	b:touch(goal, rules.Radius, rules.Blow)
	local start = math.random() * TAU
	for index = 0, 3 do
		local angle = start + index / 4 * TAU
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		b:wave(m.Position + way * 4, way, b:edge(goal, way) + 6, rules.Width, rules.Speed, rules.Wave, "Water")
	end
	b:wait(rules.Rest)
end

local function dive(b: Fight, rounds: number)
	local m = b.Boss
	local rules = RULES.Dive
	local into = pool(b, m.Position)
	b:say("Buceo")
	b:pose(Pose.Dive)
	b:leap(into, rules.Flight, 11)
	b:event("Splash", into + UP, 1.1)
	b:vanish(true)
	b:wait(0.3)
	for _ = 1, rounds do
		for _, target in b:crowd(b:share(4)) do
			-- Uno a sus pies y otro cerca: que correr sin mirar no baste
			local feet = b:ahead(target, rules.Lead)
			local angle = math.random() * TAU
			local beside = feet + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rules.Beside
			for _, spot in { feet, beside } do
				local at = b:inside(spot)
				b:own("Geyser", at, rules.Warn)
				b:circle(at, rules.Radius, rules.Warn, rules.Blow)
			end
		end
		b:wait(rules.Beat)
	end
	-- Las burbujas dicen por dónde va a salir
	local victim = b:pick()
	local out = pool(b, if victim then victim.Position else b.Home, into)
	b:event("Bubbles", out, rules.Bubbles)
	b:wait(rules.Bubbles)
	m.Position = out
	b:vanish(false)
	b:own("Rise")
	flop(b)
end

local function gulp(b: Fight)
	local m = b.Boss
	local rules = RULES.Gulp
	local victim = b:pick()
	b:say("Trago")
	b:pose(Pose.Gape)
	b:own("Gulp", rules.Seconds)
	if not b.Data.Told then
		b.Data.Told = true
		b:tip("Shoot his trunk before he's full!")
	end
	local before, limit = m.Health, m.MaxHealth * rules.Choke
	local choked = b:wait(rules.Seconds, function()
		local now = b:fresh(victim)
		if now then
			b:face(now.Position, 3)
		end
		return before - m.Health > limit
	end)
	if choked then
		b:own("Choke")
		b:say("Atragantado")
		b:expose(rules.Down)
		return
	end
	local now = b:fresh(victim)
	local way = if now then b:toward(now.Position) else unit(flat(b.Home - m.Position))
	b:warn(Pose.Windup, rules.Warn)
	b:tip("Jump the big wave!")
	b:wait(rules.Warn, function()
		b:face(m.Position + way * 20, 12)
		return nil
	end)
	b:pose(Pose.Throw)
	b:event("Quake", m.Position, 0.5)
	b:wave(m.Position - way * 4, way, b:edge(m.Position, way) + 12, rules.Width, rules.Speed, rules.Blow, "Water")
	b:wait(1.1)
	b:expose(rules.Short)
end

local function drain(b: Fight)
	local m = b.Boss
	local rules = RULES.Drain
	local home = b.Home
	b:pose(Pose.Dive)
	b:leap(home, 0.7, 12)
	b:say("Tapon")
	b:warn(Pose.Cast, rules.Warn)
	b:own("Plug", home, rules.Warn, rules.Seconds)
	b:tip("Run away from the drain!")
	b:watch(nil, rules.Warn, 6)
	b:pose(Pose.Spin)
	b:linger(rules.Seconds, 0.9, rules.Blow, function(feet)
		return flat(feet - home).Magnitude < rules.Radius and math.abs(feet.Y - home.Y) < 9
	end, home)
	local next = rules.Every
	b:wait(rules.Seconds, function(_, passed)
		for _, target in b.Present do
			local offset = flat(target.Position - home)
			if target.Position.Y - home.Y < 9 and offset.Magnitude < rules.Reach then
				-- En espiral: hacia dentro y dando la vuelta
				local swirl = CFrame.fromAxisAngle(UP, -0.7):VectorToWorldSpace(offset) * 0.6
				b:pull(target, home + swirl, rules.Speed)
			end
		end
		if passed > next then
			next += rules.Every
			for _, target in b:crowd(b:share(2)) do
				local spot = b:inside(b:ahead(target, 0.6))
				b:own("Geyser", spot, RULES.Dive.Warn)
				b:circle(spot, RULES.Dive.Radius, RULES.Dive.Warn, RULES.Dive.Blow)
			end
		end
		return nil
	end)
	m.Position = home
	b:say("Mareado")
	b:expose(rules.Down)
end

local function calm(b: Fight)
	b:chase(b:pick(), 26, 1.2)
	shower(b, 2)
	dive(b, 2)
	b:watch(nil, 0.4, 8)
	gulp(b)
end

local function angry(b: Fight)
	shower(b, 3)
	dive(b, 3)
	flop(b)
	b:watch(nil, 0.3, 8)
	gulp(b)
	b:chase(b:pick(), 24, 0.8)
	drain(b)
end

return {
	Chapters = {
		{ Until = 0.5, Play = calm },
		{
			Until = 0,
			Enter = function(b: Fight)
				b:vanish(false)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:say("Enfado")
				b:watch(nil, 1.3, 8)
				drain(b)
			end,
			Play = angry,
		},
	},
	Ready = function(b: Fight)
		b.Data.Told = nil
		b.Boss.Yaw = Moves.yawOf(RULES.Face) -- mira hacia por donde se entra
	end,
	-- Hasta que alguien no baja al cráter, sigue a lo suyo
	Wakes = function(b: Fight)
		for _, target in b.Present do
			if flat(target.Position - b.Home).Magnitude < RULES.Wake then
				return true
			end
		end
		return false
	end,
	Intro = function(b: Fight)
		b:pose(Pose.Roar)
		b:own("Rise")
		b:event("Roar", b.Boss.Id)
		b:say("Hola")
		b:watch(nil, 1.9, 8)
	end,
} :: Fight.Plan
