--!strict
-- Forjamares (duodécima isla): un tiburón martillo que hace de herrero, y de martillo. Es la última pelea antes del
-- Tragamares y suelta la espada de fuego, que forja delante de todos:
--   martillo   golpes seguidos con onda, un lanzamiento que va y vuelve, y medio suelo al rojo
--   la forja   se pone a martillear en el yunque: con bastante daño se le cae y se queda vendido
--   espada     muros de fuego (los bajos se saltan, los altos se esquivan), embestidas que dejan rastro y un remolino
-- Al final, además, no para de llover brasa.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)

type Fight = Fight.Fight

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.forjamares
-- Qué lleva en la mano (atributo Look)
local HAMMER, EMPTY, SWORD = 0, 1, 2
local flat, unit = Moves.flat, Moves.unit

local function turned(way: Vector3, degrees: number): Vector3
	return (CFrame.fromAxisAngle(UP, math.rad(degrees)):VectorToWorldSpace(way))
end

-- Con el martillo -------------------------------------------------------------------------------------------

local function pound(b: Fight)
	local rules = RULES.Pound
	b:chase(b:pick(), 26, 0.8)
	local victim = b:pick()
	for index, warn in rules.Warn do
		local now = b:fresh(victim)
		if not now then
			return
		end
		local last = index == #rules.Warn
		local goal = b:inside(b:ahead(now, warn * 0.6))
		local flight = warn * 0.45
		b:warn(Pose.Windup, warn)
		b:event("Circle", goal, rules.Radius, warn)
		b:wait(warn - flight, function()
			b:face(goal, 16)
			return nil
		end)
		b:leap(goal, flight, 10)
		b:pose(Pose.Attack)
		b:own("Clang", goal, last)
		b:event("Boom", goal + UP, rules.Radius * 0.8, "Fire")
		b:touch(goal, rules.Radius, rules.Blow)
		if last then
			b:ring(goal, 10, rules.Ring.Reach, rules.Ring.Time, rules.Ring.Blow, "Fire")
		end
		b:wait(0.22)
	end
end

-- Lo lanza, se mueve y el martillo vuelve a donde esté.
local function throw(b: Fight)
	local m = b.Boss
	local rules = RULES.Throw
	for _ = 1, rules.Times[math.min(b.Chapter, #rules.Times)] do
		local victim = b:pick()
		if not victim then
			return
		end
		b:warn(Pose.Throw, rules.Warn)
		b:watch(victim, rules.Warn * 0.35, 14)
		local now = b:fresh(victim) or victim
		local way = b:toward(b:ahead(now, 0.5))
		local from = m.Position
		local length = math.min(b:edge(from, way) + 6, rules.Length)
		b:line(from, way, length, rules.Width, rules.Warn * 0.65)
		b:wait(rules.Warn * 0.65, function()
			b:face(from + way, 16)
			return nil
		end)
		b:pose(Pose.Attack)
		b:look(EMPTY)
		local far = from + way * length
		b:own("Hammer", from, far, rules.Flight, true)
		local struck: { [Player]: boolean } = {}
		local function fly(start: Vector3, finish: Vector3)
			b:wait(rules.Flight, function(_, passed)
				local at = start:Lerp(finish, math.min(passed / rules.Flight, 1))
				b:touch(at, rules.Width / 2, rules.Blow, struck, unit(flat(finish - start)))
				return nil
			end)
		end
		fly(from, far)
		-- Mientras el martillo da la vuelta, corre a otro lado: la vuelta va por otro camino
		local side = b:inside(m.Position + turned(way, if math.random() < 0.5 then 90 else -90) * 30, 6)
		b:pose(Pose.Move)
		b:run(side, 0.55, 60)
		table.clear(struck)
		local back = unit(flat(m.Position - far))
		local distance = flat(m.Position - far).Magnitude
		b:line(far, back, distance, rules.Width, rules.Again)
		b:own("Hammer", far, far, rules.Again)
		b:wait(rules.Again, function()
			b:face(far, 14)
			return nil
		end)
		b:own("Hammer", far, m.Position, rules.Flight)
		fly(far, m.Position)
		b:look(HAMMER)
		b:pose(Pose.Idle)
		b:wait(0.2)
	end
end

local function halfHot(b: Fight)
	local m = b.Boss
	local rules = RULES.Hot
	b:say("Rojo")
	b:run(b.Home, 1.4, m.Speed * 1.6)
	local victim = b:closest()
	local angle = math.random() * TAU
	if victim then
		local offset = victim.Position - b.Home
		angle = math.atan2(offset.Z, offset.X) + (math.random() - 0.5) * 1.4
	end
	local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
	b:warn(Pose.Charge, rules.Warn)
	b:scorch(b.Home, way, b.Arena + 5, b.Arena * 2 + 10, rules.Warn, rules.Seconds, rules.Blow)
	b:wait(rules.Warn)
	b:pose(Pose.Attack)
	b:own("Clang", m.Position, true)
	-- Y en el lado que queda, más golpes: poco sitio y sin poder salir
	local ends = rules.Seconds - 0.6
	b:wait(ends, function(dt, passed)
		if (passed - dt) // rules.Every ~= passed // rules.Every then
			for _, target in b:crowd(b:share(2)) do
				b:circle(b:inside(b:ahead(target, 0.4)), rules.Radius, rules.Fuse, rules.Slam, "Fire")
			end
		end
		return nil
	end)
end

-- Se le queda el arma clavada en el suelo.
local function stuck(b: Fight)
	b:say("Clavado")
	b:own("Stuck")
	b:expose(RULES.Stuck, Pose.Stuck)
end

local HAMMERS: { [string]: (Fight) -> () } = { Pound = pound, Throw = throw, Hot = halfHot }

local function hammering(b: Fight)
	for _ = 1, 2 do
		HAMMERS[b:draw({ "Pound", "Throw", "Hot" })](b)
	end
	pound(b)
	stuck(b)
end

-- La forja --------------------------------------------------------------------------------------------------

local function forge(b: Fight)
	local m = b.Boss
	local rules = RULES.Forge
	local anvil = b.Home + RULES.Anvil
	local spot = b.Home + RULES.Anvil + Vector3.new(0, 0, 9)
	b.Still = "Aside" -- los aprendices se apartan a mirar: aquí hay que poder dispararle a él
	b:look(HAMMER)
	b:say("Forja")
	b:pose(Pose.Air)
	b:leap(spot, 0.8, 24)
	b:event("Quake", spot, 0.6)
	b:tip("Don't let him finish the sword!")
	local before = m.Health
	local goal = m.MaxHealth * rules.Damage
	local dropped = false
	b:own("Forge", true)
	for _ = 1, rules.Strikes do
		b:pose(Pose.Forge)
		dropped = b:wait(rules.Every * 0.45, function()
			b:face(anvil, 14)
			return before - m.Health >= goal
		end)
		if dropped then
			break
		end
		b:own("Clang", anvil, true)
		b:ring(Vector3.new(anvil.X, b.Home.Y, anvil.Z), 9, 104, rules.Ring.Time, rules.Ring.Blow, "Fire", true)
		dropped = b:wait(rules.Every * 0.55, function()
			return before - m.Health >= goal
		end)
		if dropped then
			break
		end
	end
	b:own("Forge", false)
	b.Still = nil
	if dropped then
		b:say("Caida")
		b:own("Drop")
		b.Soft = rules.Soft
		b:expose(rules.Rest)
		b.Soft = 1
	end
	b:look(SWORD)
	b:pose(Pose.Roar)
	b:event("Roar", m.Id)
	b:own("Ignite")
	b:say("Espada")
	b:watch(nil, 1.4, 6)
end

-- Con la espada -----------------------------------------------------------------------------------------------

local function waves(b: Fight)
	local m = b.Boss
	local rules = RULES.Waves
	local victim = b:pick()
	b:warn(Pose.Aim, rules.Warn)
	b:watch(victim, rules.Warn, 10)
	local last = ""
	for _ = 1, rules.Count[b.Chapter] do
		local now = b:fresh(victim)
		if not now then
			return
		end
		-- Nunca tres iguales seguidas
		local low = math.random() < 0.5
		if last == "LL" then
			low = false
		elseif last == "HH" then
			low = true
		end
		last = string.sub(last .. (if low then "L" else "H"), -2)
		local way = b:toward(now.Position)
		b:face(now.Position, 60)
		b:pose(if low then Pose.Slash else Pose.Attack)
		b:own("Swing", low)
		if low then
			b:wave(m.Position + way * 4, way, rules.Length, rules.Low.Width, rules.Low.Speed, rules.Low.Blow, "Fire")
		else
			for side = -1, 1 do
				local aim = turned(way, side * rules.High.Spread)
				b:wave(
					m.Position + aim * 4,
					aim,
					rules.Length,
					rules.High.Width,
					rules.High.Speed,
					rules.High.Blow,
					"Fire"
				)
			end
		end
		b:watch(victim, rules.Every, 10)
	end
	b:wait(0.4)
end

local function dash(b: Fight)
	local m = b.Boss
	local rules = RULES.Dash
	b:say("Embestida")
	for index = 1, rules.Count[b.Chapter] do
		local victim = b:pick()
		if not victim then
			return
		end
		local warn = if index == 1 then rules.Warn else rules.Again
		b:warn(Pose.Windup, warn)
		local way = b:toward(b:ahead(victim, warn * 0.7))
		local length = math.min(b:edge(m.Position, way), rules.Length)
		b:line(m.Position, way, length, rules.Width, warn)
		b:wait(warn, function()
			b:face(m.Position + way, 20)
			return nil
		end)
		b:pose(Pose.Slash)
		b:own("Swing", true)
		local start, laid = m.Position, 0
		local struck: { [Player]: boolean } = {}
		b:wait(length / rules.Speed, function(_, passed)
			local along = math.min(passed * rules.Speed, length)
			local at = start + way * along
			m.Position = Vector3.new(at.X, b:floor(at.X, at.Z), at.Z)
			m.Yaw = Moves.yawOf(way)
			b:touch(m.Position, rules.Width / 2, rules.Blow, struck, way)
			if along - laid > rules.Trail.Every then
				laid = along
				b:patch(m.Position, rules.Trail.Radius, rules.Trail.Seconds, rules.Trail.Blow)
			end
			return nil
		end)
	end
end

local function whirl(b: Fight)
	local m = b.Boss
	local rules = RULES.Whirl
	b:chase(b:pick(), 16, 1)
	b:warn(Pose.Charge, rules.Warn)
	b:event("Circle", m.Position, rules.Radius, rules.Warn)
	b:wait(rules.Warn)
	b:pose(Pose.Spin)
	b:own("Whirl", rules.Seconds)
	local struck: { [Player]: boolean } = {}
	-- Gira persiguiendo a quien tiene más cerca, más despacio que quien corre
	b:wait(rules.Seconds, function(dt)
		local near = b:closest()
		if near then
			local way = flat(b:inside(near.Position) - m.Position)
			if way.Magnitude > 3 then
				Moves.walk(m, way.Unit, rules.Speed, dt)
			end
		end
		b:touch(m.Position, rules.Radius * 0.72, rules.Blow, struck)
		return nil
	end)
	for index = 0, rules.Sparks - 1 do
		local angle = index / rules.Sparks * TAU
		local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
		b:shoot(m.Position + UP * 2.8 + way * 4, way, 54, rules.Spark, { Kind = "Ember", Life = 1.6 })
	end
end

local function embers(b: Fight)
	local rules = RULES.Embers
	for index = 1, rules.Count do
		local near = b.Present[(index - 1) % math.max(#b.Present, 1) + 1]
		local at = b:around(math.random(), math.sqrt(math.random()) * b.Arena * 0.95)
		if near and index % 2 == 1 then
			at = b:inside(near.Position + Vector3.new(math.random(-14, 14), 0, math.random(-14, 14)))
		end
		b:lob(
			at + Vector3.new(math.random(-10, 10), 70, math.random(-10, 10)),
			at,
			rules.Flight,
			rules.Radius,
			rules.Blow,
			"Ember"
		)
	end
end

local SWORDS: { [string]: (Fight) -> () } = { Waves = waves, Dash = dash, Whirl = whirl }

local function fencing(b: Fight)
	for _ = 1, 3 do
		SWORDS[b:draw({ "Waves", "Dash", "Whirl", "Waves" })](b)
	end
	stuck(b)
end

return {
	Chapters = {
		{ Until = 0.62, Play = hammering },
		{ Until = 0.26, Enter = forge, Play = fencing },
		{
			Until = 0,
			Enter = function(b: Fight)
				b:look(SWORD)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:own("Ignite")
				b:say("Final")
				b:watch(nil, 1.3, 6)
				b:also(function()
					while true do
						embers(b)
						b:wait(RULES.Embers.Every)
					end
				end)
			end,
			Play = fencing,
		},
	},
	Ready = function(b: Fight)
		b:look(HAMMER)
		b:own("Forge", false) -- ni la espada a medio hacer en el yunque
	end,
	Intro = function(b: Fight)
		b:pose(Pose.Forge)
		b:own("Clang", b.Boss.Position, false)
		b:say("Hola")
		b:watch(nil, 1.2, 4)
		b:pose(Pose.Roar)
		b:event("Roar", b.Boss.Id)
		b:watch(nil, 1.2, 6)
	end,
} :: Fight.Plan
