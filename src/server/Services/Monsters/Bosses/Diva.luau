--!strict
-- Dame Jellybell (isla 5): una medusa cantante de ópera que se coló en el puesto de lámpara cuando las de verdad se marcharon.
-- Cuelga de una cadena, y todo lo hace desde ahí: al apartarse del centro sube, como un columpio.
--   aria      canta en abanico, y empuja
--   columpio  cruza la arena colgada, siempre por el centro, hacia donde haya alguien
--   escala    do, re, mi...: ocho lágrimas de cristal que persiguen, y un do final que se salta
--   caída     la suben, busca a alguien desde arriba y se deja caer. Se queda tumbada, con la bombilla al aire
-- A media vida, además:
--   carrusel  da vueltas en el centro con tres tiras de luces: se corre con ellas o se saltan. Luego cambian de sentido
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)

type Fight = Fight.Fight

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.diva
local ROPE = RULES.Beam - RULES.Low
local flat, unit = Moves.flat, Moves.unit

-- Colgar --------------------------------------------------------------------------------------------------

-- Donde queda al apartarse `out` del centro: la cadena no da más de sí, así que sube.
local function hung(b: Fight, out: Vector3): Vector3
	local reach = math.min(out.Magnitude, RULES.Reach)
	local way = if out.Magnitude > 0.01 then out.Unit else Vector3.zero
	return b.Home + way * reach + UP * (RULES.Beam - math.sqrt(ROPE * ROPE - reach * reach))
end

-- Se balancea hasta `goal` (contado desde el centro). Al otro lado llega dando la vuelta por el borde.
local function drift(b: Fight, goal: Vector3, seconds: number, each: (() -> ())?)
	local m = b.Boss
	local from = flat(m.Position - b.Home)
	local lift = m.Position.Y - hung(b, from).Y -- si venía de más arriba o del suelo, lo recupera por el camino
	local around = from.Magnitude > 8 and goal.Magnitude > 8
	local start = math.atan2(from.Z, from.X)
	local turn = (math.atan2(goal.Z, goal.X) - start + math.pi) % TAU - math.pi
	b:wait(seconds, function(_, passed)
		local t = math.min(passed / seconds, 1)
		local eased = t * t * (3 - 2 * t)
		local out = from:Lerp(goal, eased)
		if around then
			local angle = start + turn * eased
			local reach = from.Magnitude + (goal.Magnitude - from.Magnitude) * eased
			out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * reach
		end
		m.Position = hung(b, out) + UP * lift * (1 - eased)
		if each then
			each()
		end
		return nil
	end)
	m.Position = hung(b, goal)
end

local function ground(b: Fight, spot: Vector3): Vector3
	return Vector3.new(spot.X, b:floor(spot.X, spot.Z), spot.Z)
end

-- Se acerca a alguien, sin echársele encima.
local function approach(b: Fight, seconds: number)
	local victim = b:pick()
	if not victim then
		return
	end
	local out = flat(victim.Position - b.Home)
	b:pose(Pose.Move)
	drift(b, unit(out) * math.clamp(out.Magnitude - 14, 0, 16), seconds, function()
		local now = b:fresh(victim)
		if now then
			b:face(now.Position, 8)
		end
	end)
end

-- Ataques -------------------------------------------------------------------------------------------------

local function aria(b: Fight, count: number)
	local m = b.Boss
	local rules = RULES.Aria
	for index = 1, count do
		approach(b, rules.Near)
		local victim = b:pick()
		local way = if victim then b:toward(victim.Position) else m.Aim
		b:warn(Pose.Windup, rules.Warn)
		b:cone(ground(b, m.Position), way, rules.Length, rules.Warn, rules.Blow)
		b:wait(rules.Warn, function()
			b:face(m.Position + way * 20, 16)
			return nil
		end)
		b:pose(Pose.Gape)
		b:own("Sing", way, rules.Length, index)
		if index == 1 then
			b:say("Aria")
		end
		b:wait(rules.Rest)
	end
end

local function swing(b: Fight, count: number)
	local m = b.Boss
	local rules = RULES.Swing
	b:say("Columpio")
	for index = 1, count do
		local warn = if index == 1 then rules.Warn else rules.Again
		local victim = b:pick()
		local goal = if victim then b:ahead(victim, rules.Lead) else b.Home + m.Aim * 10
		local way = unit(flat(goal - b.Home))
		if way:Dot(flat(m.Position - b.Home)) > 0 then
			way = -way -- arranca por el lado en el que ya está
		end
		b:warn(Pose.Windup, warn)
		b:line(b.Home - way * (RULES.Reach + 4), way, RULES.Reach * 2 + 8, rules.Width, warn)
		drift(b, way * -RULES.Reach, warn, function()
			b:face(b.Home, 12)
		end)
		b:pose(Pose.Charge)
		b:own("Swing")
		local struck: { [Player]: boolean } = {}
		b:wait(rules.Time, function(_, passed)
			local t = math.min(passed / rules.Time, 1)
			m.Position = hung(b, way * (-RULES.Reach * math.cos(t * math.pi)))
			m.Yaw = Moves.yawOf(way)
			b:touch(m.Position, rules.Width / 2, rules.Blow, struck, way)
			return nil
		end)
		b:pose(Pose.Move)
		b:wait(rules.Rest)
	end
end

local function scale(b: Fight)
	local rules = RULES.Scale
	b:say("Escala")
	b:pose(Pose.Cast)
	drift(b, Vector3.zero, 0.5)
	for note = 1, rules.Notes do
		for _, victim in b:crowd(b:share(2)) do
			local spot = if note % 2 == 0 then b:ahead(victim, rules.Lead) else victim.Position
			local at = ground(b, b:inside(spot))
			b:own("Note", note, at, rules.Warn)
			b:circle(at, rules.Radius, rules.Warn, rules.Blow)
		end
		b:watch(nil, rules.Beat, 5)
	end
	-- El do de pecho
	b:tip("Jump the high note!")
	b:warn(Pose.Windup, rules.High.Warn)
	b:wait(rules.High.Warn)
	b:pose(Pose.Gape)
	b:own("Sing", b.Boss.Aim, 0, 4)
	b:ring(b.Home, 6, RULES.Arena + 8, rules.High.Time, rules.High.Blow, "Bell")
	b:wait(rules.Rest)
end

-- `stay` = se queda tumbada; si no, la vuelven a subir enseguida.
local function crash(b: Fight, stay: boolean)
	local m = b.Boss
	local rules = RULES.Crash
	b:say("Caida")
	b:pose(Pose.Air)
	b:own("Hoist")
	local from = m.Position
	local top = b.Home.Y + rules.Height
	b:wait(rules.Rise, function(_, passed)
		m.Position = Vector3.new(from.X, from.Y + (top - from.Y) * (passed / rules.Rise) ^ 2, from.Z)
		return nil
	end)
	local victim = b:pick()
	if victim then
		b:mark(victim, rules.Follow, rules.Radius)
	end
	b:wait(rules.Follow, function(dt)
		local now = b:fresh(victim)
		if now then
			local gap = flat(b:inside(now.Position, 4) - m.Position)
			m.Position += unit(gap) * math.min(rules.Speed * dt, gap.Magnitude)
		end
		return nil
	end)
	local now = b:fresh(victim)
	local spot = ground(b, b:inside(if now then now.Position else m.Position, 4))
	b:event("Circle", spot, rules.Radius, rules.Lock)
	b:pose(Pose.Dive)
	local start = m.Position
	b:wait(rules.Lock, function(_, passed)
		-- Se coloca encima y, en el último tramo, cae a plomo
		local t = math.min(passed / rules.Lock, 1)
		local over = start:Lerp(Vector3.new(spot.X, start.Y, spot.Z), math.min(t * 2.5, 1))
		m.Position = over:Lerp(spot, math.max((t - 0.55) / 0.45, 0) ^ 2)
		return nil
	end)
	m.Position = spot
	b:own("Crash")
	b:touch(spot, rules.Radius, rules.Blow)
	b:ring(spot, rules.Radius, rules.Radius + rules.Ring.Reach, rules.Ring.Time, rules.Ring.Blow, "Echo", true)
	if stay then
		b:say("Clavada")
		b:expose(rules.Down, Pose.Stuck)
	else
		b:pose(Pose.Stun)
		b:wait(rules.Bounce)
	end
	b:pose(Pose.Air)
	b:own("Hoist")
	drift(b, flat(m.Position - b.Home) * 0.5, 0.6)
	b:pose(Pose.Move)
end

local function carousel(b: Fight)
	local rules = RULES.Carousel
	b:pose(Pose.Move)
	drift(b, Vector3.zero, 0.6)
	b:say("Carrusel")
	b:tip("Run with the lights... or jump!")
	b:pose(Pose.Spin)
	local gap = TAU / rules.Arms
	for turn = 1, 2 do
		local speed = if turn == 1 then rules.Speed else -rules.Speed
		-- Las tiras se despliegan por los huecos, no encima de nadie
		local victim = b:closest()
		local out = if victim then flat(victim.Position - b.Home) else Vector3.xAxis
		local start = math.atan2(out.Z, out.X) + gap / 2
		b:own("Carousel", b.Home, start, speed, rules.Arms, rules.Reach, rules.Warn, rules.Time)
		b:wait(rules.Warn)
		local next: { [Player]: number } = {}
		b:wait(rules.Time, function(dt, passed)
			local angle = start + speed * passed
			for _, target in b.Targets do
				local offset = flat(target.Position - b.Home)
				local reach = offset.Magnitude
				local away = (math.atan2(offset.Z, offset.X) - angle + gap / 2) % gap - gap / 2
				if
					passed >= (next[target.Player] or 0)
					and reach > 5
					and reach < rules.Reach
					and math.abs(away) * reach < 1.6 + rules.Speed * reach * dt
					and b:grounded(target)
					and math.abs(target.Position.Y - 3 - b.Home.Y) < 5
				then
					next[target.Player] = passed + 1
					local side = CFrame.fromAxisAngle(UP, if speed > 0 then -math.pi / 2 else math.pi / 2)
					b:hurt(target, rules.Blow, b.Home, side:VectorToWorldSpace(unit(offset)))
				end
			end
			return nil
		end)
	end
	b:pose(Pose.Move)
	b:wait(rules.Rest)
end

local function calm(b: Fight)
	aria(b, 2)
	swing(b, 3)
	scale(b)
	crash(b, true)
	aria(b, 1)
	swing(b, 2)
	crash(b, true)
end

local function angry(b: Fight)
	swing(b, 4)
	crash(b, false)
	crash(b, true)
	carousel(b)
	aria(b, 3)
	scale(b)
	crash(b, true)
end

return {
	Chapters = {
		{ Until = 0.5, Play = calm },
		{
			Until = 0,
			Enter = function(b: Fight)
				b:pose(Pose.Gape)
				b:event("Roar", b.Boss.Id)
				b:say("Enfado")
				b:watch(nil, 1.3, 8)
				carousel(b)
			end,
			Play = angry,
		},
	},
	-- Hasta que alguien se pone debajo, es una lámpara como otra cualquiera
	Ready = function(b: Fight)
		b.Boss.Yaw = Moves.yawOf(RULES.Face)
		b.Boss.Position = hung(b, Vector3.zero)
	end,
	Wakes = function(b: Fight)
		for _, target in b.Present do
			if flat(target.Position - b.Home).Magnitude < RULES.Wake then
				return true
			end
		end
		return false
	end,
	Intro = function(b: Fight)
		b:pose(Pose.Gape)
		b:event("Roar", b.Boss.Id)
		b:own("Sing", b.Boss.Aim, 0, 1)
		b:say("Hola")
		b:watch(nil, 2, 8)
	end,
	Land = function(b: Fight)
		b:pose(Pose.Move)
		drift(b, Vector3.zero, 0.5)
	end,
} :: Fight.Plan
