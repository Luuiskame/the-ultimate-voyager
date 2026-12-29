--!strict
-- El Inquilino (séptima isla): un cangrejo ermitaño que vive de prestado. Empieza dentro de un tonel; cuando se lo rompen
-- sale corriendo en cueros hasta la siguiente casa, y con cada una cambia su forma de pelear:
--   tonel    rueda de lado a lado y acaba mareado
--   cañón    cañonazos, metralla y un retroceso que lo manda por los aires
--   campana  ondas que se saltan y un eco que vuelve desde el borde
--   pato     ya no quedan casas: solo un patito de hule
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)

type Fight = Fight.Fight

local UP = Vector3.yAxis
local RULES = BossConfig.inquilino
-- Lo que lleva encima (atributo Look). Las de número mayor aún esperan en su sitio y las de número menor ya se rompieron:
-- entre dos casas (1,5) va en cueros.
local BARREL, CANNON, BELL, DUCK = 1, 2, 3, 4

local function houseSpot(b: Fight, house: number): Vector3
	return b:around(RULES.HouseSpots[house], RULES.HouseReach)
end

local function mouth(b: Fight): Vector3
	local m = b.Boss
	return m.Position + CFrame.Angles(0, m.Yaw, 0):VectorToWorldSpace(Vector3.new(0, 6.6, -5) * m.Scale)
end

-- Se le rompe la casa y corre a por la siguiente dando rodeos. Es el mejor momento para pegarle.
local function move(b: Fight, house: number, words: string)
	local m = b.Boss
	local rules = RULES.Naked
	b:own("Break", m.Position, house - 1)
	b:look(house - 0.5)
	b.Soft, b.Open = rules.Soft, true
	b:say("Roto")
	b:pose(Pose.Cower)
	b:event("Exposed", m.Id, 1)
	b:wait(0.7)
	b:pose(Pose.Flee)
	for _ = 1, rules.Detours do
		local threat = b:closest()
		local away = if threat then b:toward(m.Position * 2 - threat.Position) else Vector3.xAxis
		local turn = (math.random() - 0.5) * 2.2
		local way = CFrame.fromAxisAngle(UP, turn):VectorToWorldSpace(away)
		b:run(b:inside(m.Position + way * (26 + math.random() * 16), 4), 1, rules.Speed)
	end
	local goal = houseSpot(b, house)
	b:run(goal, 3, rules.Speed, 2)
	b.Soft, b.Open = 1, false
	m.Position = goal
	b:look(house)
	b:event("Quake", goal, 0.4)
	b:pose(Pose.Roar)
	b:event("Roar", m.Id)
	b:say(words)
	b:watch(nil, 1, 6)
end

local function claw(b: Fight)
	local m = b.Boss
	local rules = RULES.Claw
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
	b:event("Quake", m.Position + way * 12, 0.4)
	b:wait(0.45)
end

-- Tonel ---------------------------------------------------------------------------------------------------

local function planks(b: Fight)
	local m = b.Boss
	local rules = RULES.Planks
	b:warn(Pose.Spin, rules.Warn)
	b:wait(rules.Warn)
	for volley = 1, rules.Volleys do
		b:pose(Pose.Spin)
		for index = 1, rules.Count do
			local angle = (index + volley * 0.5) / rules.Count * math.pi * 2
			local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
			b:shoot(m.Position + UP * 2.6 + way * 5, way, rules.Speed, rules.Blow, { Kind = "Plank", Life = 1.9 })
		end
		b:event("Strike", m.Id)
		b:wait(rules.Every)
	end
end

local function roll(b: Fight)
	local m = b.Boss
	local rules = RULES.Roll
	b:say("Rueda")
	for bounce = 1, rules.Bounces do
		local victim = b:pick()
		if not victim then
			break
		end
		local warn = if bounce == 1 then rules.Warn else rules.Again
		b:warn(Pose.Spin, warn)
		b:watch(victim, warn * 0.3, 14)
		local now = b:fresh(victim) or victim
		local way = b:toward(b:ahead(now, rules.Lead))
		local length = b:edge(m.Position, way)
		b:line(m.Position, way, length, rules.Width, warn * 0.7)
		b:wait(warn * 0.7, function()
			b:face(m.Position + way, 18)
			return nil
		end)
		b:pose(Pose.Roll)
		b:own("Roll", true)
		b:slide(way, rules.Speed, length / rules.Speed + 0.1, rules.Width, rules.Blow)
		b:own("Roll", false)
		b:event("Quake", m.Position, 0.45)
	end
	b:expose(RULES.Dizzy)
end

local function barrel(b: Fight)
	b:chase(b:pick(), 24, 1.2)
	local _, gap = b:closest()
	if gap < RULES.Claw.Reach then
		claw(b)
	else
		planks(b)
	end
	roll(b)
end

-- Cañón ---------------------------------------------------------------------------------------------------

local function volley(b: Fight)
	local m = b.Boss
	local rules = RULES.Volley
	local victim = b:pick()
	b:warn(Pose.Aim, rules.Warn)
	b:watch(victim, rules.Warn, 10)
	for index = 1, rules.Count do
		local now = b:pick()
		if not now then
			break
		end
		-- Una por delante de quien corre y otra encima: ni pararse ni seguir recto.
		local goal = b:inside(b:ahead(now, if index % 2 == 1 then rules.Flight * 0.85 else 0.1))
		b:face(goal, 60)
		b:pose(Pose.Attack)
		b:own("Muzzle", 1)
		b:lob(mouth(b), goal, rules.Flight, rules.Radius, rules.Blow, "Ball")
		b:wait(rules.Every, function()
			b:face(goal, 12)
			return nil
		end)
	end
	b:pose(Pose.Move)
	b:wait(0.5)
	return m
end

local function grape(b: Fight)
	local m = b.Boss
	local rules = RULES.Grape
	local victim = b:pick()
	b:warn(Pose.Aim, rules.Warn)
	b:watch(victim, rules.Warn, 10)
	for shot = 1, rules.Volleys do
		local now = b:fresh(victim)
		if not now then
			break
		end
		local way = b:toward(now.Position)
		b:face(now.Position, 60)
		b:pose(Pose.Attack)
		b:own("Muzzle", 1.4)
		-- Cada descarga pasa por los huecos de la anterior.
		local count = rules.Count - (shot + 1) % 2
		local from = m.Position + UP * 2.8 + way * 7
		b:fan(from, way, count, rules.Spread, rules.Speed, rules.Blow, { Kind = "Ball", Life = 1.8 })
		b:watch(victim, rules.Every, 10)
	end
	b:wait(0.3)
end

-- Apunta para el otro lado, dispara y el retroceso lo lanza contra alguien.
local function recoil(b: Fight)
	local m = b.Boss
	local rules = RULES.Recoil
	local victim = b:pick()
	if not victim then
		return
	end
	b:say("Atras")
	b:warn(Pose.Charge, rules.Warn)
	b:wait(rules.Warn * 0.55, function()
		local now = b:fresh(victim)
		if now then
			b:face(m.Position * 2 - now.Position, 12) -- de espaldas
		end
		return nil
	end)
	local now = b:fresh(victim) or victim
	local rest = rules.Warn * 0.45
	local goal = b:inside(b:ahead(now, 0.7))
	b:event("Circle", goal, rules.Radius, rest + rules.Flight)
	b:wait(rest, function()
		b:face(m.Position * 2 - goal, 16)
		return nil
	end)
	b:own("Muzzle", 2.4)
	b:pose(Pose.Air)
	local yaw = m.Yaw
	b:leap(goal, rules.Flight, 24, function()
		m.Yaw = yaw -- vuela de espaldas
	end)
	b:touch(goal, rules.Radius, rules.Blow)
	b:ring(goal, 10, rules.Ring.Reach, rules.Ring.Time, rules.Ring.Blow)
	b:expose(RULES.Dizzy)
end

local function cannon(b: Fight)
	for _ = 1, 2 do
		local _, gap = b:closest()
		if gap < RULES.Claw.Reach then
			claw(b)
		end
		local moves = { Volley = volley, Grape = grape }
		moves[b:draw({ "Volley", "Grape" })](b)
		b:chase(b:pick(), 34, 0.7)
	end
	recoil(b)
end

-- Campana -------------------------------------------------------------------------------------------------

-- Ondas que salen de él y, después, el eco: las mismas, del borde hacia dentro.
local function toll(b: Fight)
	local m = b.Boss
	local rules = RULES.Toll
	b:warn(Pose.Charge, rules.Warn)
	b:tip("Jump over the shockwaves!")
	b:wait(rules.Warn)
	for _ = 1, rules.Count do
		b:pose(Pose.Beat)
		b:ring(m.Position, 5, rules.Reach, rules.Time, rules.Blow, "Bell")
		b:wait(rules.Every)
	end
	b:wait(rules.EchoWait)
	b:say("Eco")
	for _ = 1, rules.Count do
		b:ring(m.Position, rules.Reach, 4, rules.Time, rules.Blow, "Echo")
		b:wait(rules.Every)
	end
end

local function clapper(b: Fight)
	local m = b.Boss
	local rules = RULES.Clapper
	for jump = 1, rules.Count do
		local victim = b:pick()
		if not victim then
			break
		end
		local goal = b:inside(b:ahead(victim, if jump == rules.Count then 0.15 else rules.Lead))
		b:warn(Pose.Windup, rules.Warn)
		b:event("Circle", goal, rules.Radius, rules.Warn + rules.Flight)
		b:wait(rules.Warn, function()
			b:face(goal, 14)
			return nil
		end)
		b:pose(Pose.Air)
		b:leap(goal, rules.Flight, 20)
		b:pose(Pose.Beat)
		b:touch(goal, rules.Radius, rules.Blow)
		b:ring(goal, 8, 26, 0.75, rules.Blow, "Bell")
		b:wait(0.3)
	end
	return m
end

local function chime(b: Fight)
	local rules = RULES.Chime
	b:pose(Pose.Beat)
	for index = 1, rules.Count do
		for _, victim in b:crowd(b:share(3)) do
			local goal = b:inside(b:ahead(victim, if index % 3 == 0 then 0 else rules.Warn * 0.8))
			b:circle(goal, rules.Radius, rules.Warn, rules.Blow, "Shock")
		end
		if index % 2 == 0 then
			b:pose(Pose.Beat)
		end
		b:own("Note", index)
		b:wait(rules.Every)
	end
	b:wait(rules.Warn)
end

local function bell(b: Fight)
	b:chase(b:pick(), 20, 0.9)
	local moves = { Clapper = clapper, Chime = chime }
	moves[b:draw({ "Clapper", "Chime" })](b)
	toll(b)
	b:expose(RULES.Dizzy)
end

-- Pato ----------------------------------------------------------------------------------------------------

local function duck(b: Fight)
	local rules = RULES.Duck
	b.Soft = rules.Soft
	b.Open = true
	local victim = b:pick()
	if victim then
		local goal = b:inside(b:ahead(victim, 0.2))
		b:warn(Pose.Windup, rules.Warn)
		b:event("Circle", goal, rules.Radius, rules.Warn + rules.Flight)
		b:wait(rules.Warn, function()
			b:face(goal, 14)
			return nil
		end)
		b:pose(Pose.Air)
		b:leap(goal, rules.Flight, 10)
		b:own("Squeak")
		b:touch(goal, rules.Radius, rules.Blow)
		if math.random() < 0.4 then
			b:say("Cua")
		end
	end
	b:pose(Pose.Idle)
	b:wait(0.35)
end

return {
	Chapters = {
		{ Until = 0.68, Play = barrel },
		{
			Until = 0.38,
			Enter = function(b)
				move(b, CANNON, "Canon")
			end,
			Play = cannon,
		},
		{
			Until = 0.1,
			Enter = function(b)
				move(b, BELL, "Campana")
			end,
			Play = bell,
		},
		{
			Until = 0,
			Enter = function(b)
				move(b, DUCK, "Pato")
			end,
			Play = duck,
		},
	},
	Ready = function(b)
		b:look(BARREL)
	end,
	Intro = function(b)
		b:pose(Pose.Cower)
		b:say("Hola")
		b:watch(nil, 1.1, 5)
		b:pose(Pose.Roar)
		b:event("Roar", b.Boss.Id)
		b:watch(nil, 1.1, 6)
	end,
} :: Fight.Plan
