--!strict
-- Madame Bobbin (isla 4): una modista con aguja por nariz. Su arena es un bastidor de bordar.
--   botones   rueda dos puñados de botones; el segundo va por los huecos del primero
--   costura   cruza la arena a embestidas y deja un hilo flojo en cada una. Un tirón los tensa todos: se saltan. Entonces
--             embiste por última vez y se le clava la nariz en el aro: la bobina de la espalda queda a la vista
--   tijeras   andan solas y cortan de lado a lado, por donde haya alguien
-- A media vida, además:
--   sábana    se va al borde y sacude la tela: tres olas que cruzan toda la arena, a saltos
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)

type Fight = Fight.Fight

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.costurera
local flat, unit = Moves.flat, Moves.unit

-- Un puñado de botones. Salen ya separados: así, a quien está cerca no le dan todos a la vez.
local function handful(b: Fight, way: Vector3, count: number)
	local rules = RULES.Buttons
	for index = 1, count do
		local angle = math.rad(rules.Gap) * (index - (count + 1) / 2)
		local out = CFrame.fromAxisAngle(UP, angle):VectorToWorldSpace(way)
		b:shoot(b.Boss.Position + out * rules.From + UP * 2.2, out, rules.Speed, rules.Blow, {
			Kind = "Button",
			Life = rules.Life,
			Reach = rules.Reach,
		})
	end
end

local function buttons(b: Fight, handfuls: number)
	local m = b.Boss
	local rules = RULES.Buttons
	b:say("Botones")
	for index = 1, handfuls do
		b:warn(Pose.Windup, rules.Warn)
		b:watch(b:pick(), rules.Warn, 12)
		local victim = b:closest()
		local way = if victim then b:toward(b:ahead(victim, 0.2)) else m.Aim
		b:pose(Pose.Throw)
		handful(b, way, rules.Count - (index + 1) % 2) -- los pares van por los huecos de los impares
		b:wait(rules.Rest)
	end
end

-- Una embestida de lado a lado (o hasta `short` studs antes). Devuelve de dónde a dónde.
local function dash(b: Fight, warn: number, short: number?): (Vector3, Vector3)
	local m = b.Boss
	local rules = RULES.Stitch
	local from = m.Position
	local victim = b:pick()
	local way = b:toward(if victim then b:ahead(victim, rules.Lead) else b.Home)
	if b:edge(from, way) < RULES.Arena * 0.8 then
		-- Quien está entre ella y el borde no va a hacerle dar una puntada de nada: cruza por el centro
		way = unit(flat(b:around(math.random(), RULES.Arena * 0.25) - from))
	end
	local length = b:edge(from, way)
	b:warn(Pose.Windup, warn)
	b:line(from, way, length + 6, rules.Width, warn)
	b:wait(warn, function()
		b:face(from + way * 20, 20)
		return nil
	end)
	b:pose(Pose.Charge)
	b:own("Zip")
	b:slide(way, rules.Speed, (length - (short or 0)) / rules.Speed + 0.1, rules.Width, rules.Blow)
	return from, m.Position
end

local function stitch(b: Fight, count: number)
	local m = b.Boss
	local rules = RULES.Stitch
	b:say("Costura")
	local threads: { { Vector3 } } = {}
	for index = 1, count do
		local from, to = dash(b, if index == 1 then rules.Warn else rules.Again)
		b:own("Stitch", from, to)
		table.insert(threads, { from, to })
		b:pose(Pose.Move)
		b:wait(rules.Rest)
	end
	b:pose(Pose.Cast)
	b:say("Tiron")
	b:own("Pull")
	b:tip("Jump over the threads!")
	for _, thread in threads do
		b:wire(thread[1], thread[2], rules.Pull, rules.Live, rules.Thread, "Stitch")
	end
	b:watch(nil, rules.Pull, 8)
	-- La última puntada, en el aro
	dash(b, rules.Last, rules.Short)
	b:pose(Pose.Stuck)
	b.Open = true
	b:own("Stab")
	b:say("Clavada")
	b:event("Exposed", m.Id, rules.Down)
	b:wait(rules.Down)
	b.Open = false
	b:own("Free")
	b:pose(Pose.Move)
	b:wait(0.3)
end

local function cut(b: Fight, count: number)
	local rules = RULES.Cut
	b:say("Corte")
	b:pose(Pose.Slash)
	b:own("Snip", count * rules.Beat + 2 * RULES.Arena / rules.Speed)
	local start = math.random() * TAU
	for index = 1, count do
		for order, victim in b:crowd(b:share(2)) do
			local angle = start + index * 1.9 + order * 2.4
			local way = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local spot = b:inside(b:ahead(victim, rules.Lead), 4)
			local from = spot - way * b:edge(spot, -way)
			local length = b:edge(from, way) + 4
			b:line(from, way, length, rules.Width, rules.Warn)
			b:later(rules.Warn, function()
				b:wave(from, way, length, rules.Width, rules.Speed, rules.Blow, "Snip")
			end)
		end
		b:watch(nil, rules.Beat, 6)
	end
	b:wait(rules.Rest)
end

local function shake(b: Fight)
	local rules = RULES.Shake
	local victim = b:pick()
	local out = if victim then flat(b.Home - victim.Position) else Vector3.zero
	local spot = b.Home + unit(out) * RULES.Arena * 0.9
	b:pose(Pose.Air)
	b:leap(b:inside(spot), 0.7, 14)
	b:say("Sabana")
	b:tip("Jump the waves!")
	local way = unit(flat(b.Home - spot))
	for index = 1, rules.Count do
		b:warn(Pose.Beat, rules.Warn)
		b:wait(rules.Warn, function()
			b:face(b.Home, 14)
			return nil
		end)
		b:own("Flap")
		local from = b.Home - way * (RULES.Arena + 2)
		b:wave(from, way, RULES.Arena * 2 + 8, RULES.Arena * 2 + 12, rules.Speed, rules.Blow, "Cloth")
		b:wait(if index < rules.Count then rules.Beat else rules.Rest)
	end
end

local function calm(b: Fight)
	b:chase(b:pick(), 24, 1)
	buttons(b, 2)
	stitch(b, 3)
	cut(b, 2)
	b:chase(b:pick(), 26, 0.8)
	stitch(b, 2)
end

local function angry(b: Fight)
	cut(b, 3)
	stitch(b, 4)
	buttons(b, 3)
	shake(b)
	stitch(b, 3)
end

return {
	Chapters = {
		{ Until = 0.5, Play = calm },
		{
			Until = 0,
			Enter = function(b: Fight)
				b:own("Pull") -- fuera las puntadas a medias
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:say("Enfado")
				b:watch(nil, 1.3, 8)
				shake(b)
				stitch(b, 3)
			end,
			Play = angry,
		},
	},
	Ready = function(b: Fight)
		b.Boss.Yaw = Moves.yawOf(RULES.Face)
	end,
	-- No levanta la vista de la labor hasta que alguien pisa la tela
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
		b:event("Roar", b.Boss.Id)
		b:say("Hola")
		b:watch(nil, 1.9, 8)
	end,
} :: Fight.Plan
