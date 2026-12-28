--!strict
-- El Gran Pulpini (décima isla): un pulpo mago. Nada es lo que parece:
--   baraja     abanicos de cartas y, más adelante, una espiral
--   cambiazo   marca a alguien y le cambia el sitio, con las bombas ya encendidas
--   partir     parte el escenario por la mitad: primero golpea un lado y luego el otro
--   dobles     se esconde entre copias que también tiran cartas. Se distinguen por la chistera, que la llevan al revés
--   vasos      se mete en una chistera y las baraja: hay que darle a la buena. Es su única forma de quedar vendido
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)
local Spawner = require(script.Parent.Parent.Parent.Spawner)
local Types = require(script.Parent.Parent.Types)

type Fight = Fight.Fight
type Monster = Types.Monster

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.pulpini
local CARD: Moves.ShotLook = { Kind = "Card", Life = 2.2 }
local flat, unit = Moves.flat, Moves.unit

local function chest(m: Monster): Vector3
	return m.Position + UP * 3
end

local function doubles(b: Fight): { Monster }
	return b:minions("doble")
end

-- Los dobles hacen lo mismo que él.
local function mimic(b: Fight, pose: number)
	for _, double in doubles(b) do
		if double.Pose == pose then
			double.Flip = not double.Flip
		end
		double.Pose = pose
		if pose == Pose.Cast then
			b:event("Windup", double.Id, RULES.Cards.Warn) -- el "!" también: si no, se sabría cuál es el bueno
		end
	end
end

local function turnAll(b: Fight, dt: number)
	for _, double in doubles(b) do
		local target = b.Present[1]
		if target then
			Moves.face(double, flat(target.Position - double.Position), dt, 8)
		end
	end
end

-- Desaparece en una nube y sale en otro sitio.
local function blink(b: Fight, to: Vector3)
	local m = b.Boss
	b:own("Poof", m.Position)
	b:vanish(true)
	b:wait(0.35)
	m.Position = to
	b:own("Poof", to)
	b:vanish(false)
end

local function elsewhere(b: Fight): Vector3
	local victim = b:closest()
	local best, score = b.Home, -1
	for _ = 1, 6 do
		local spot = b:around(math.random(), 14 + math.random() * 26)
		local gap = if victim then flat(spot - victim.Position).Magnitude else 0
		local worth = -math.abs(gap - 32)
		if score == -1 or worth > score then
			best, score = spot, worth
		end
	end
	return best
end

-- Cartas ----------------------------------------------------------------------------------------------------

local function cards(b: Fight)
	local m = b.Boss
	local rules = RULES.Cards
	local victim = b:pick()
	b:warn(Pose.Cast, rules.Warn)
	mimic(b, Pose.Cast)
	b:watch(victim, rules.Warn, 10)
	for volley = 1, rules.Volleys[b.Chapter] do
		local now = b:fresh(victim)
		if not now then
			return
		end
		b:pose(Pose.Throw)
		mimic(b, Pose.Throw)
		b:face(now.Position, 60)
		-- Una con hueco en el centro y otra sin él: hay que moverse cada vez
		local count = rules.Count - volley % 2
		b:fan(chest(m), b:toward(now.Position), count, rules.Spread, rules.Speed, rules.Blow, CARD)
		b:own("Flick")
		for _, double in doubles(b) do
			local way = unit(flat(now.Position - double.Position))
			b:fan(chest(double), way, 3, 40, rules.Speed, rules.Blow, CARD)
		end
		b:wait(rules.Every, function(dt)
			local here = b:fresh(victim)
			if here then
				b:face(here.Position, 10)
			end
			turnAll(b, dt)
			return nil
		end)
	end
end

local function spiral(b: Fight)
	local m = b.Boss
	local rules = RULES.Spiral
	blink(b, b.Home)
	b:say("Baraja")
	b:warn(Pose.Spin, rules.Warn)
	b:wait(rules.Warn)
	b:pose(Pose.Spin)
	local angle, turn = math.random() * TAU, if math.random() < 0.5 then 1 else -1
	local left = 0
	b:wait(rules.Seconds, function(dt)
		left -= dt
		if left <= 0 then
			left = rules.Every
			angle += rules.Turn * turn
			for arm = 1, rules.Arms do
				local at = angle + arm / rules.Arms * TAU
				local way = Vector3.new(math.cos(at), 0, math.sin(at))
				b:shoot(chest(m) + way * 3, way, rules.Speed, rules.Blow, CARD)
			end
			b:own("Flick")
		end
		return nil
	end)
end

-- Cambiazo --------------------------------------------------------------------------------------------------

local function swap(b: Fight)
	local m = b.Boss
	local rules = RULES.Swap
	b:say("Cambiazo")
	for _ = 1, rules.Times[b.Chapter] do
		local victim = b:pick()
		if not victim then
			return
		end
		b:warn(Pose.Cast, rules.Warn)
		b:mark(victim, rules.Warn, 5, "Swap")
		b:watch(victim, rules.Warn, 10)
		local now = b:fresh(victim)
		if not now or now.Player ~= victim.Player then
			return
		end
		local here = m.Position
		local there = b:inside(now.Position)
		b:own("Swap", here, there)
		task.spawn(Spawner.move, now.Player, CFrame.lookAlong(here, unit(flat(there - here))))
		m.Position = there
		b:pose(Pose.Laugh)
		-- Bombas alrededor de donde aparece, con un solo hueco por donde salir
		local slots = rules.Bombs + 1
		local first = math.random()
		b:circle(here, rules.Radius, rules.Fuse, rules.Blow, "Fire")
		for index = 1, rules.Bombs do
			local angle = (first + index / slots) * TAU
			local at = b:inside(here + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rules.Reach)
			b:circle(at, rules.Radius, rules.Fuse, rules.Blow, "Fire")
		end
		b:wait(rules.Fuse + 0.35)
	end
end

-- Partir el escenario -----------------------------------------------------------------------------------------

local function saw(b: Fight)
	local rules = RULES.Saw
	blink(b, b.Home)
	b:say("Partir")
	b:pose(Pose.Charge)
	local victim = b:closest()
	local angle = math.random() * TAU
	if victim then
		-- La raya pasa cerca de la gente: siempre hay poco que correr
		local offset = victim.Position - b.Home
		angle = math.atan2(offset.Z, offset.X) + (math.random() - 0.5) * 1.6
	end
	local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
	for index, warn in rules.Warn[b.Chapter] do
		local side = if index % 2 == 1 then way else -way
		b:warn(Pose.Charge, warn)
		b:line(b.Home, side, b.Arena + 5, b.Arena * 2 + 10, warn, rules.Blow, function()
			b:own("Saw", b.Home, side)
		end)
		b:wait(warn)
		b:pose(Pose.Attack)
	end
	b:wait(0.4)
end

-- Dobles ----------------------------------------------------------------------------------------------------

local function copies(b: Fight)
	local m = b.Boss
	local rules = RULES.Doubles
	b:say("Dobles")
	b:own("Poof", m.Position)
	b:vanish(true)
	b:wait(0.4)
	b:dismiss("doble")
	local count = rules.Count[b.Chapter]
	local first, mine = math.random(), math.random(0, count)
	for index = 0, count do
		local spot = b:around(first + index / (count + 1), rules.Reach)
		b:own("Poof", spot)
		if index == mine then
			m.Position = spot
		else
			b:summon("doble", spot)
		end
	end
	b:vanish(false)
	b:tip("Los falsos llevan la chistera al revés")
	for _ = 1, rules.Rounds do
		cards(b)
	end
end

-- Vasos -----------------------------------------------------------------------------------------------------

type Hat = { Monster: Monster, Alive: boolean }

-- Dos chisteras se cambian el sitio, cada una por un lado.
local function cross(b: Fight, one: Monster, other: Monster, seconds: number)
	local a, c = one.Position, other.Position
	local middle = (a + c) / 2
	local half = flat(a - middle)
	b:wait(seconds, function(_, passed)
		local t = math.min(passed / seconds, 1)
		local eased = t * t * (3 - 2 * t)
		local turn = CFrame.fromAxisAngle(UP, eased * math.pi)
		local wide = 1 - math.sin(t * math.pi) * 0.45
		one.Position = middle + turn:VectorToWorldSpace(half) * wide
		other.Position = middle - turn:VectorToWorldSpace(half) * wide
		return nil
	end)
	one.Position, other.Position = c, a
end

local function cups(b: Fight)
	local m = b.Boss
	local rules = RULES.Cups
	local count = rules.Count[b.Chapter]
	b:dismiss("doble")
	b.Still = "Aside" -- sus monos, al borde: si no, no habría manera de seguir la chistera con la vista
	b:say("Vasos")
	b:pose(Pose.Cast)
	local hats: { Hat } = {}
	local first = math.random()
	local picked: Hat? = nil
	for index = 1, count do
		local spot = b:around(first + index / count, rules.Reach)
		local hat = b:summon("chistera", spot)
		if hat then
			local entry: Hat = { Monster = hat, Alive = true }
			hat.Memory.Shut = true
			hat.Yaw = 0
			hat.Memory.Fell = function()
				if entry.Alive then
					entry.Alive = false
					picked = entry
				end
			end
			b:own("Poof", spot)
			table.insert(hats, entry)
		end
	end
	if #hats < 2 then
		b:dismiss("chistera")
		b.Still = nil
		return
	end
	local mine = hats[math.random(#hats)]
	b:wait(0.7, function(dt)
		Moves.face(m, flat(mine.Monster.Position - m.Position), dt, 8)
		return nil
	end)
	-- Se mete delante de todos: lo que hay que hacer es no perderla de vista
	b:pose(Pose.Dive)
	b:leap(mine.Monster.Position, 0.65, 18)
	b:vanish(true)
	b:own("Poof", m.Position)
	b:wait(0.45)
	m.Position = b.Home -- su bocadillo sale de aquí, no de la chistera en la que se metió
	for turn = 1, rules.Swaps[b.Chapter] do
		local one = if math.random() < 0.6 then mine else hats[math.random(#hats)]
		local other = one
		while other == one do
			other = hats[math.random(#hats)]
		end
		b:own("Shuffle", (one.Monster.Position + other.Monster.Position) / 2)
		local seconds = math.max(rules.Slow[b.Chapter] - turn * 0.04, 0.24)
		cross(b, one.Monster, other.Monster, seconds)
		b:wait(0.06)
	end
	for _, hat in hats do
		hat.Monster.Memory.Shut = nil
	end
	b:say("Elige")
	b:tip("¡Dale a la chistera buena!")
	local found = false
	b:wait(rules.Choose, function()
		local hat = picked
		if hat then
			picked = nil
			if hat == mine then
				found = true
				return true
			end
			b:own("Wrong", hat.Monster.Position)
			b:circle(hat.Monster.Position, rules.Radius, rules.Fuse, rules.Blow, "Fire")
		end
		return nil
	end)
	m.Position = mine.Monster.Position
	b:vanish(false)
	for _, hat in hats do
		if hat.Alive then
			hat.Alive = false
			if not found then
				b:circle(hat.Monster.Position, rules.Radius, rules.Fuse, rules.Blow, "Fire")
			end
		end
	end
	b:dismiss("chistera")
	b.Still = nil
	b:own("Poof", m.Position)
	if found then
		b:say("Pillado")
		b.Soft = rules.Soft
		b:expose(rules.Rest)
		b.Soft = 1
	else
		b:own("Tada")
		b:say("Tachan")
		b:pose(Pose.Roar)
		b:ring(m.Position, 6, b.Arena, 1.1, rules.Ring)
		b:wait(1)
		cards(b)
	end
end

-- Si el tramo cambia en pleno truco, sus dobles y sus chisteras se quedarían por ahí.
local function clean(b: Fight)
	b:dismiss("doble")
	b:dismiss("chistera")
end

-- La función --------------------------------------------------------------------------------------------------

local MOVES: { [string]: (Fight) -> () } = { Cards = cards, Spiral = spiral, Swap = swap, Saw = saw, Copies = copies }

local function show(b: Fight)
	for _ = 1, 3 do
		local name = b:draw(RULES.Program[b.Chapter])
		MOVES[name](b)
		if name == "Cards" or name == "Swap" then
			blink(b, elsewhere(b))
		end
	end
	cups(b)
end

return {
	Chapters = {
		{ Until = 0.66, Play = show },
		{
			Until = 0.33,
			Enter = function(b: Fight)
				clean(b)
				b:pose(Pose.Laugh)
				b:say("Segundo")
				b:watch(nil, 1.2, 6)
				spiral(b)
			end,
			Play = show,
		},
		{
			Until = 0,
			Enter = function(b: Fight)
				clean(b)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:say("Final")
				b:watch(nil, 1.2, 6)
				copies(b)
			end,
			Play = show,
		},
	},
	Intro = function(b: Fight)
		b:pose(Pose.Bow)
		b:say("Hola")
		b:watch(nil, 1.5, 5)
		b:own("Tada")
		b:pose(Pose.Roar)
		b:event("Roar", b.Boss.Id)
		b:watch(nil, 1, 6)
	end,
} :: Fight.Plan
