--!strict
-- Cap'n Crabtree (Cangrejal): un cangrejo que pesca personas. Es el primer jefe del viaje, y con él se aprende lo de todos: salir
-- del círculo, apartarse de la franja y disparar a la barriga cuando enseña el punto débil.
--   caña    marca un círculo y lanza el anzuelo. A quien pilla lo arrastra (con el dash se suelta), lo pesa y lo tira al aire.
--           Si no pica nadie, saca una bota y se la queda mirando
--   nasas   lanza unas cuantas; de alguna sale una nasa con patas
--   lado    corre de lado, tropieza y se queda panza arriba
-- A media vida golpea también el suelo: un aro que se salta.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)
local Types = require(script.Parent.Parent.Types)

type Fight = Fight.Fight
type Target = Types.Target

local UP = Vector3.yAxis
local RULES = BossConfig.pescador
local flat = Moves.flat

local function pinch(b: Fight)
	local m = b.Boss
	local rules = RULES.Pinch
	local victim = b:closest()
	if not victim then
		return
	end
	b:warn(Pose.Windup, rules.Warn)
	local way = b:toward(victim.Position)
	b:cone(m.Position, way, rules.Length, rules.Warn, rules.Blow)
	b:wait(rules.Warn, function()
		b:face(m.Position + way, 16)
		return nil
	end)
	b:pose(Pose.Attack)
	b:event("Strike", m.Id)
	b:wait(0.45)
end

-- La caña -------------------------------------------------------------------------------------------------

-- Quién está debajo del anzuelo cuando cae.
local function bite(b: Fight, at: Vector3, radius: number): Target?
	local best: Target?, distance = nil, radius + 1
	for _, target in b.Present do
		local offset = target.Position - UP * 3 - at
		local gap = flat(offset).Magnitude
		if gap < distance and math.abs(offset.Y) < 11 then
			best, distance = target, gap
		end
	end
	return best
end

-- Lo arrastra hasta sus pinzas. Devuelve a quien haya pescado, si no se soltó por el camino.
local function reel(b: Fight, victim: Target): Target?
	local m = b.Boss
	local rules = RULES.Cast
	b:own("Hooked", victim.Player.UserId, rules.Reel + 0.6)
	b:pose(Pose.Aim)
	if not b.Data.Told then
		b.Data.Told = true
		b:tip("Hooked! DASH to break the line!")
	end
	local caught: Target? = nil
	b:wait(rules.Reel, function()
		local now = b:fresh(victim)
		if not now or now.Player ~= victim.Player then
			return true
		end
		b:face(now.Position, 12)
		local gap = flat(now.Position - m.Position).Magnitude
		if gap < rules.Near then
			caught = now
			return true
		elseif (now.Root:GetAttribute("DashUntil") :: number? or 0) > time() then
			return true -- se soltó
		end
		b:pull(now, m.Position, rules.Pull)
		return nil
	end)
	return caught
end

local function cast(b: Fight, throws: number)
	local m = b.Boss
	local rules = RULES.Cast
	for throw = 1, throws do
		local victim = b:pick()
		if not victim then
			return
		end
		local warn = if throw == 1 then rules.Warn else rules.Again
		local goal = b:inside(b:ahead(victim, rules.Lead))
		b:warn(Pose.Cast, warn)
		b:event("Circle", goal, rules.Radius, warn + rules.Flight)
		b:wait(warn, function()
			b:face(goal, 14)
			return nil
		end)
		b:pose(Pose.Throw)
		b:own("Cast", goal, rules.Flight)
		b:wait(rules.Flight)
		local hooked = bite(b, goal, rules.Radius)
		if not hooked then
			if throw == throws then
				-- Una bota. Otra vez.
				b:own("Boot")
				b:pose(Pose.Aim)
				b:wait(0.45)
				b:say("Bota")
				b:expose(rules.Sulk, Pose.Stun)
			else
				b:own("Slack")
			end
			continue
		end
		local caught = reel(b, hooked)
		if caught then
			b:pose(Pose.Bow)
			b:own("Weigh", caught.Player.UserId, rules.Weights[math.random(#rules.Weights)])
			b:say("Chico")
			b:wait(rules.Look, function()
				local now = b:fresh(caught)
				if now and now.Player == caught.Player then
					b:pull(now, m.Position + b:toward(now.Position) * 9, 20)
					b:face(now.Position, 12)
				end
				return nil
			end)
			b:own("Slack")
			b:pose(Pose.Attack)
			b:event("Strike", m.Id)
			local now = b:fresh(caught)
			if now and now.Player == caught.Player and flat(now.Position - m.Position).Magnitude < rules.Near + 8 then
				-- Lejos de él, pero nunca fuera de la arena
				local out = b:toward(now.Position)
				local limit = b:edge(m.Position, out)
				b:hurt(now, rules.Toss, m.Position, if limit < 30 then b:toward(b.Home) else out)
			end
			b:wait(0.35)
			b:pose(Pose.Laugh)
			b:wait(0.7)
		else
			b:own("Slack")
			b:say("Suelta")
			b:expose(rules.Sulk, Pose.Stun)
		end
	end
end

-- Nasas ---------------------------------------------------------------------------------------------------

-- La nasa se rompe y sale andando lo que llevaba dentro.
local function hatch(b: Fight, at: Vector3)
	local rules = RULES.Pots
	local minion = b:summon(
		rules.Species,
		at,
		{ State = "Alert", Scale = rules.Scale, Health = rules.Health, Damage = rules.Damage }
	)
	if minion then
		b:enlist(minion)
		minion.Home = b.Home
		minion.Air, minion.AirVelocity = 0.5, 40
	end
end

local function pots(b: Fight, count: number)
	local m = b.Boss
	local rules = RULES.Pots
	local first = b:pick()
	b:say("Nasas")
	b:warn(Pose.Windup, rules.Warn)
	b:watch(first, rules.Warn, 12)
	local room = b:many(rules.Alone, rules.Each, rules.Most) - #b:minions(rules.Species)
	for index = 1, count do
		local victim = b:pick()
		if not victim then
			break
		end
		-- Una por delante de quien corre y otra a un lado
		local goal = b:ahead(victim, rules.Flight * 0.8)
		if index % 2 == 0 then
			local angle = math.random() * math.pi * 2
			goal = victim.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (rules.Radius + 4)
		end
		goal = b:inside(goal)
		b:face(goal, 60)
		b:pose(Pose.Attack)
		local full = room > 0
		if full then
			room -= 1
		end
		b:lob(
			m.Position + UP * 9,
			goal,
			rules.Flight,
			rules.Radius,
			rules.Blow,
			"Pot",
			if full
				then function(at)
					hatch(b, at)
				end
				else nil
		)
		b:wait(rules.Every, function()
			b:face(goal, 12)
			return nil
		end)
	end
	b:pose(Pose.Idle)
	b:wait(0.5)
end

-- De lado -------------------------------------------------------------------------------------------------

local function scuttle(b: Fight, passes: number)
	local m = b.Boss
	local rules = RULES.Scuttle
	b:say("Lado")
	local last = Vector3.zAxis
	for pass = 1, passes do
		local victim = b:pick()
		if not victim then
			break
		end
		local warn = if pass == 1 then rules.Warn else rules.Again
		b:warn(Pose.Spin, warn)
		b:watch(victim, warn * 0.25, 16)
		local now = b:fresh(victim) or victim
		local way = b:toward(b:ahead(now, rules.Lead))
		local length = b:edge(m.Position, way)
		b:line(m.Position, way, length, rules.Width, warn * 0.75)
		b:wait(warn * 0.75, function()
			b:face(m.Position + way, 18)
			return nil
		end)
		b:pose(Pose.Slash)
		b:event("Strike", m.Id)
		b:slide(way, rules.Speed, length / rules.Speed + 0.1, rules.Width, rules.Blow)
		b:event("Quake", m.Position, 0.35)
		last = way
	end
	-- No le da tiempo a frenar
	b:pose(Pose.Air)
	b:leap(b:inside(m.Position - last * 9, 4), 0.5, 5)
	b:own("Fall")
	b:say("Panza")
	b:expose(RULES.Down)
end

-- A dos pinzas ---------------------------------------------------------------------------------------------

local function slam(b: Fight)
	local m = b.Boss
	local rules = RULES.Slam
	b:warn(Pose.Charge, rules.Warn)
	b:tip("Jump over the shockwave!")
	b:wait(rules.Warn)
	for _ = 1, rules.Count do
		b:pose(Pose.Beat)
		b:own("Slam")
		b:ring(m.Position, 5, rules.Reach, rules.Time, rules.Blow)
		b:wait(rules.Every)
	end
	b:pose(Pose.Idle)
	b:wait(0.3)
end

-- La pelea -------------------------------------------------------------------------------------------------

-- Quien se le pega se lleva un pellizco.
local function approach(b: Fight)
	b:chase(b:pick(), 26, 1)
	local _, gap = b:closest()
	if gap < RULES.Pinch.Reach then
		pinch(b)
	end
end

local function calm(b: Fight)
	approach(b)
	cast(b, 1)
	approach(b)
	pots(b, RULES.Pots.Count[1])
	scuttle(b, RULES.Scuttle.Passes[1])
end

local function angry(b: Fight)
	approach(b)
	if b:draw({ "Slam", "Pots" }) == "Slam" then
		slam(b)
	else
		pots(b, RULES.Pots.Count[2])
	end
	cast(b, 2)
	slam(b)
	scuttle(b, RULES.Scuttle.Passes[2])
end

return {
	Chapters = {
		{ Until = 0.5, Play = calm },
		{
			Until = 0,
			Enter = function(b)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:say("Enfado")
				b:watch(nil, 1.2, 8)
			end,
			Play = angry,
		},
	},
	Ready = function(b)
		b.Data.Told = nil
		b.Boss.Yaw = Moves.yawOf(RULES.Face) -- mira hacia por donde se sube
	end,
	-- Pican los que se acercan a mirar la moneda
	Wakes = function(b: Fight)
		for _, target in b.Present do
			if flat(target.Position - b.Home).Magnitude < RULES.Bait then
				return true
			end
		end
		return false
	end,
	Intro = function(b)
		b:pose(Pose.Roar)
		b:own("Burst")
		b:event("Roar", b.Boss.Id)
		b:say("Hola")
		b:watch(nil, 1.9, 8)
	end,
} :: Fight.Plan
