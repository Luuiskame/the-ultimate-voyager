--!strict
-- El Farolero (undécima isla): un pez abisal que espera a oscuras, disfrazado de cofre, con un farol colgando. Se pelea a su
-- manera, como en el escondite inglés:
--   semáforo    con luz verde hay que moverse (cae de todo); con luz roja, quien se mueva se lleva un latigazo. Mientras está
--               en rojo se queda con la boca abierta: es el momento de dispararle, sin dar un paso
--   aspirar     lo chupa todo y muerde; detrás de una roca no llega
--   emboscada   se entierra y sale justo debajo
-- Con menos vida va de farol: a veces enseña una luz naranja que no cuenta.
-- Sus arañas también juegan: con luz roja y mientras aspira no atacan, porque esquivarlas costaría un latigazo o la roca.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)
local Types = require(script.Parent.Parent.Types)

type Fight = Fight.Fight
type Target = Types.Target

local UP = Vector3.yAxis
local RULES = BossConfig.farolero
-- Qué luz lleva encendida (atributo Look); 0 = disfrazado de cofre.
local CHEST, GREEN, RED, ORANGE, DARK = 0, 1, 2, 3, 4
local flat, unit = Moves.flat, Moves.unit
local POUNCE = 1.1 -- lo que tarda en caer una araña que se acaba de agachar

local function between(range: { number }): number
	return range[1] + math.random() * (range[2] - range[1])
end

-- Morder a quien se pega demasiado -------------------------------------------------------------------------

local function bite(b: Fight)
	local m = b.Boss
	local rules = RULES.Bite
	local victim = b:closest()
	if not victim then
		return
	end
	local way = b:toward(victim.Position)
	b:warn(Pose.Windup, rules.Warn)
	b:cone(m.Position, way, rules.Length, rules.Warn, rules.Blow)
	b:wait(rules.Warn, function()
		b:face(m.Position + way, 14)
		return nil
	end)
	b:pose(Pose.Attack)
	b:event("Strike", m.Id)
	b:wait(0.45)
end

-- Semáforo ------------------------------------------------------------------------------------------------

local function red(b: Fight, seconds: number)
	local m = b.Boss
	local rules = RULES.Traffic
	b:look(RED)
	b:own("Light", RED, seconds)
	b:tip("¡QUIETO!")
	b:pose(Pose.Gape)
	b.Open, b.Still = true, "Freeze"
	local grace = rules.Grace[b.Chapter]
	local lashed: { [Player]: boolean } = {}
	local since: { [Player]: number } = {}
	b:wait(seconds, function(_, passed)
		for _, target in b.Present do
			local player = target.Player
			if b:grounded(target) then
				since[player] = since[player] or passed
			else
				since[player] = nil -- en el aire no cuenta: ya caerá
			end
			local still = flat(target.Velocity).Magnitude <= rules.Still
			local landed = since[player]
			if passed > grace and landed and passed - landed > 0.18 and not still and not lashed[player] then
				lashed[player] = true
				b:own("Lash", target.Position)
				b:hurt(target, rules.Lash, m.Position)
				b:say("Visto")
			end
		end
		return nil
	end)
	b.Open, b.Still = false, nil
end

local function green(b: Fight, seconds: number)
	local rules = RULES.Traffic
	b:look(GREEN)
	b:own("Light", GREEN, seconds)
	b:tip("¡MUÉVETE!")
	b:pose(Pose.Cast)
	local left, bluff = 0, nil :: number?
	if b.Chapter > 1 and math.random() < rules.Bluff then
		bluff = seconds * (0.35 + math.random() * 0.2)
	end
	b:wait(seconds, function(dt, passed)
		left -= dt
		-- Nada de lo que caiga en verde puede golpear ya en rojo: sería obligar a moverse
		if left <= 0 and passed + rules.Warn < seconds - 0.15 then
			left = rules.Every[b.Chapter]
			for _, victim in b:crowd(b:share(3)) do
				local at = b:inside(b:ahead(victim, math.random() * 0.5))
				b:circle(at, rules.Radius, rules.Warn, rules.Blow, "Shock")
			end
		end
		if passed > seconds - POUNCE then
			b.Still = "Freeze" -- lo mismo para sus arañas
		end
		if bluff then
			if passed > bluff + rules.BluffTime then
				bluff = nil
				b:look(GREEN)
				b:own("Light", GREEN, seconds - passed)
			elseif passed > bluff and passed - dt <= bluff then
				b:look(ORANGE)
				b:own("Light", ORANGE, rules.BluffTime)
			end
		end
		local near = b:closest()
		if near then
			b:face(near.Position, 5)
		end
		return nil
	end)
end

local function traffic(b: Fight)
	local rules = RULES.Traffic
	b:say("Luz")
	for _ = 1, rules.Rounds[b.Chapter] do
		green(b, between(rules.Green[b.Chapter]))
		red(b, between(rules.Red))
	end
	b:look(GREEN)
	b:own("Light", GREEN, 1)
	b:pose(Pose.Idle)
end

-- Aspirar -------------------------------------------------------------------------------------------------

-- ¿Tiene una roca entre él y la boca?
local function sheltered(b: Fight, target: Target): boolean
	local mouth = b.Boss.Position + UP * 4
	local offset = target.Position - mouth
	return Workspace:Raycast(mouth, offset, SimWorld.solidParams) ~= nil
end

local function inhale(b: Fight)
	local m = b.Boss
	local rules = RULES.Inhale
	b.Still = "Freeze"
	b:say("Hambre")
	b:look(ORANGE)
	b:run(b.Home, 1.6, m.Speed * 1.6)
	b:warn(Pose.Charge, rules.Warn)
	b:tip("¡Escóndete tras una roca!")
	b:watch(nil, rules.Warn, 5)
	b:pose(Pose.Gape)
	b.Open = true
	b:own("Inhale", rules.Seconds)
	local bitten: { [Player]: boolean } = {}
	b:wait(rules.Seconds, function(_, passed)
		local ramp = math.min(passed / 0.6, 1)
		for _, target in b.Present do
			local gap = flat(target.Position - m.Position).Magnitude
			if gap < rules.Mouth and not bitten[target.Player] then
				bitten[target.Player] = true
				b:pose(Pose.Attack)
				b:hurt(target, rules.Blow, m.Position)
				b:event("Strike", m.Id)
				b:pose(Pose.Gape)
			elseif not bitten[target.Player] and not sheltered(b, target) then
				b:pull(target, m.Position, rules.Speed[b.Chapter] * ramp)
			end
		end
		local near = b:closest()
		if near then
			b:face(near.Position, 1.4)
		end
		return nil
	end)
	b.Open, b.Still = false, nil
	b:pose(Pose.Attack)
	b:event("Quake", m.Position, 0.5)
	b:wait(0.3)
	b:say("Cansado")
	b:expose(rules.Rest)
end

-- Emboscada -----------------------------------------------------------------------------------------------

local function dive(b: Fight)
	b:pose(Pose.Dive)
	b:event("Quake", b.Boss.Position, 0.4)
	b:wait(0.5)
	b:vanish(true)
end

local function ambush(b: Fight)
	local m = b.Boss
	local rules = RULES.Ambush
	b:say("Emboscada")
	b:look(DARK)
	b:own("Light", DARK, 1)
	dive(b)
	for index = 1, rules.Times[b.Chapter] do
		b:wait(rules.Hide)
		local victim = b:pick()
		if not victim then
			break
		end
		-- Una por delante de quien corre y otra donde está
		local at = b:inside(b:ahead(victim, if index % 2 == 1 then rules.Warn * 0.75 else 0.1))
		b:event("Circle", at, rules.Radius, rules.Warn)
		b:own("Glow", at, rules.Warn)
		b:wait(rules.Warn)
		m.Position = at
		b:vanish(false)
		b:look(GREEN)
		b:pose(Pose.Air)
		b:event("Boom", at + UP * 2, rules.Radius * 0.9, "Slam")
		b:touch(at, rules.Radius, rules.Blow)
		b:leap(at, 0.55, 12)
		if b.Chapter == 3 then
			b:ring(at, 8, 34, 0.8, rules.Ring)
		end
		if index < rules.Times[b.Chapter] then
			b:look(DARK)
			dive(b)
		end
	end
	b:vanish(false)
	b:expose(rules.Rest)
end

-- Farolillos ----------------------------------------------------------------------------------------------

-- Bolas de luz lentas en todas direcciones: a oscuras es casi lo único que se ve.
local function lanterns(b: Fight)
	local m = b.Boss
	local rules = RULES.Lanterns
	b:warn(Pose.Charge, rules.Warn)
	b:watch(nil, rules.Warn, 5)
	for wave = 1, rules.Waves[b.Chapter] do
		b:pose(Pose.Cast)
		for index = 1, rules.Count do
			local angle = (index + wave * 0.5) / rules.Count * math.pi * 2
			local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
			b:shoot(m.Position + UP * 2.8 + way * 5, way, rules.Speed, rules.Blow, { Kind = "Lantern", Life = 3.4 })
		end
		b:wait(rules.Every)
	end
end

local MOVES: { [string]: (Fight) -> () } = { Inhale = inhale, Ambush = ambush, Lanterns = lanterns }

local function hunt(b: Fight)
	traffic(b)
	local _, gap = b:closest()
	if gap < RULES.Bite.Reach then
		bite(b)
	end
	MOVES[b:draw(RULES.Program[b.Chapter])](b)
	b:look(GREEN)
	b:chase(b:pick(), 22, 0.9)
end

return {
	Chapters = {
		{ Until = 0.66, Play = hunt },
		{
			Until = 0.33,
			Enter = function(b: Fight)
				b:look(GREEN)
				b:own("Light", GREEN, 0.3) -- por si estaba en rojo: fuera el tinte y vuelve la música
				b:vanish(false)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:say("Farol")
				b:watch(nil, 1.2, 6)
				lanterns(b)
			end,
			Play = hunt,
		},
		{
			Until = 0,
			Enter = function(b: Fight)
				b:look(GREEN)
				b:own("Light", GREEN, 0.3)
				b:vanish(false)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:say("Furia")
				b:watch(nil, 1, 6)
				ambush(b)
			end,
			Play = hunt,
		},
	},
	Ready = function(b: Fight)
		b:look(CHEST)
	end,
	-- Hay que acercarse a abrirlo (o pegarle un tiro, si no te fías).
	Wakes = function(b: Fight)
		local _, gap = b:closest()
		return gap < RULES.WakeReach
	end,
	Intro = function(b: Fight)
		b:look(GREEN)
		b:own("Reveal")
		b:pose(Pose.Attack)
		local victim = b:closest()
		if victim then
			local out = unit(flat(victim.Position - b.Boss.Position))
			b:face(b.Boss.Position + out, 60)
		end
		b:say("Hola")
		b:watch(nil, 0.8, 6)
		b:pose(Pose.Roar)
		b:event("Roar", b.Boss.Id)
		b:watch(nil, 1.2, 6)
	end,
} :: Fight.Plan
