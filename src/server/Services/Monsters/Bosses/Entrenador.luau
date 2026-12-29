--!strict
-- Coach Puffer (Selva Rebote): un pez globo que da clase de gimnasia en la cima. Con él se aprende a saltar a tiempo.
--   balones   tiros que van botando en línea recta: cada círculo es un bote
--   botes     se hincha (los tiros le hacen la mitad) y cae encima de alguien, una y otra vez, con un aro que se salta. Al
--             acabar se le escapa el aire, sale volando sin control y se queda sentado, sin aliento
-- A media vida, además:
--   lava      el suelo quema un rato: hay que subirse a un cajón o a una cama elástica (BossConfig, Boxes y Nets)
--   flexiones cada una golpea el suelo con la barriga: aros a compás
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)

type Fight = Fight.Fight

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.entrenador
local flat, unit = Moves.flat, Moves.unit

local function dodgeball(b: Fight, volleys: number)
	local m = b.Boss
	local rules = RULES.Dodge
	b:say("Balon")
	for volley = 1, volleys do
		local victim = b:pick()
		if not victim then
			return
		end
		local warn = if volley == 1 then rules.Warn else rules.Again
		b:warn(Pose.Windup, warn)
		b:watch(victim, warn, 14)
		local now = b:fresh(victim) or victim
		local way = b:toward(now.Position)
		b:pose(Pose.Throw)
		for index = 1, rules.Count do
			-- La segunda tanda va por los huecos de la primera
			local share = (index - 1) / (rules.Count - 1)
				- 0.5
				+ (if volley % 2 == 0 then 0.5 / (rules.Count - 1) else 0)
			local line = CFrame.fromAxisAngle(UP, math.rad(rules.Spread) * share):VectorToWorldSpace(way)
			local hops = math.clamp(math.floor((b:edge(m.Position, line) + 5) / rules.Step), 1, rules.Hops)
			b:own("Ball", m.Position, line, rules.Step, hops, rules.Beat)
			for hop = 1, hops do
				b:circle(m.Position + line * rules.Step * hop, rules.Radius, rules.Beat * hop, rules.Blow)
			end
		end
		b:wait(if volley < volleys then 0.55 else 0.9)
	end
end

-- Se le escapa el aire: va dando tumbos de un lado a otro, por donde ya ha avisado, y acaba cerca del centro.
local function zoom(b: Fight)
	local m = b.Boss
	local rules = RULES.Zoom
	local points: { Vector3 } = {}
	local from, warn = m.Position, rules.Warn
	local angle = math.random() * TAU
	for leg = 1, rules.Legs do
		angle += 2.1 + math.random() * 0.8
		local reach = if leg == rules.Legs then 9 else b.Arena * 0.78
		local goal = b:inside(b.Home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * reach)
		local offset = flat(goal - from)
		b:line(from, unit(offset), offset.Magnitude, rules.Width, warn)
		table.insert(points, goal)
		warn += offset.Magnitude / rules.Speed
		from = goal
	end
	b:pose(Pose.Beat)
	b:wait(rules.Warn)
	b:pose(Pose.Spin)
	b:own("Zoom")
	b.Soft = 1
	for _, goal in points do
		local struck: { [Player]: boolean } = {}
		local seconds = flat(goal - m.Position).Magnitude / rules.Speed
		b:leap(goal, seconds, 2, function()
			b:touch(m.Position, rules.Width / 2, rules.Blow, struck)
		end)
	end
	b:own("Flop")
	b:say("Agotado")
	b:expose(RULES.Down)
end

local function bounce(b: Fight, times: number)
	local rules = RULES.Bounce
	b:warn(Pose.Charge, rules.Warn)
	b:own("Inhale")
	b:watch(nil, rules.Warn, 8)
	b.Soft = rules.Soft
	b:say("Bota")
	if not b.Data.Told then
		b.Data.Told = true
		b:tip("Jump over the shockwave!")
	end
	for index = 1, times do
		local victim = b:pick()
		if not victim then
			break
		end
		local goal = b:inside(b:ahead(victim, rules.Lead), 4)
		b:pose(Pose.Air)
		b:event("Circle", goal, rules.Radius, rules.Flight)
		b:leap(goal, rules.Flight, rules.Height)
		b:pose(Pose.Beat)
		b:own("Boing", index == times)
		b:touch(goal, rules.Radius, rules.Blow)
		b:later(rules.Rise, function()
			b:ring(goal, 2, rules.Reach, rules.Time, rules.Wave, nil, true)
		end)
		b:wait(rules.Pause)
	end
	zoom(b)
end

local function lava(b: Fight)
	local rules = RULES.Lava
	local home = b.Home
	b:say("Lava")
	b:warn(Pose.Cast, rules.Warn)
	b:own("Whistle")
	b:own("Lava", home, rules.Floor, rules.Warn, rules.Seconds)
	b:tip("Get on something! Boxes and nets are safe")
	b:watch(nil, rules.Warn, 8)
	b:pose(Pose.Laugh)
	b:linger(rules.Seconds, rules.Every, rules.Blow, function(feet)
		local offset = feet - home
		return math.abs(offset.Y) < rules.Tall
			and math.abs(offset.X) < rules.Floor.X / 2
			and math.abs(offset.Z) < rules.Floor.Z / 2
	end, home)
	b:watch(nil, rules.Seconds, 6)
end

local function pushups(b: Fight)
	local m = b.Boss
	local rules = RULES.Pushups
	b:say("Flexiones")
	b:warn(Pose.Slash, rules.Warn)
	b:wait(rules.Warn)
	for _, words in rules.Count do
		b:pose(Pose.Slash)
		b:wait(rules.Every * 0.5)
		b:own("Count", words)
		b:ring(m.Position, 5, rules.Reach, rules.Time, rules.Blow, nil, true)
		b:wait(rules.Every * 0.5)
	end
	b:pose(Pose.Idle)
	b:wait(0.4)
end

local function calm(b: Fight)
	b:chase(b:pick(), 22, 1.1)
	dodgeball(b, 1)
	bounce(b, RULES.Bounce.Times[1])
	b:chase(b:pick(), 24, 0.8)
end

local function angry(b: Fight)
	pushups(b)
	b:chase(b:pick(), 22, 0.8)
	dodgeball(b, 2)
	bounce(b, RULES.Bounce.Times[2])
	lava(b)
end

return {
	Chapters = {
		{ Until = 0.55, Play = calm },
		{
			Until = 0,
			Enter = function(b: Fight)
				b.Soft = 1
				b:pose(Pose.Roar)
				b:own("Whistle")
				b:say("Enfado")
				b:watch(nil, 1.3, 8)
				lava(b)
			end,
			Play = angry,
		},
	},
	Ready = function(b)
		b.Data.Told = nil
	end,
	Intro = function(b)
		b:pose(Pose.Roar)
		b:wait(0.35)
		b:own("Whistle")
		b:event("Roar", b.Boss.Id)
		b:say("Hola")
		b:watch(nil, 1.7, 8)
	end,
} :: Fight.Plan
