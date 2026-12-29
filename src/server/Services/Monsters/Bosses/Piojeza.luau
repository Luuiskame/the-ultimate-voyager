--!strict
-- Su Piojeza (el Faro Viejo): la reina de los piojos de mar, la que llevaba al Tragamares de la lengua. Es pequeña, no para
-- quieta y no hay quien le siga el paso: hay que hacer que se pare.
--   embestidas  líneas relámpago. Si detrás de quien la esquiva hay una muela, se clava en ella de cabeza
--   hilos       tensa hilos de muela a muela mientras tira agujas desde lo alto
--   pulga       saltos encima de la gente y, al final, un aro
--   tirón       le echa el hilo a alguien y se lo trae. Se corta con una muela en medio, o pegándole con la espada de fuego
--   telar       hilos que barren la plaza, a lo largo y a lo ancho
--   teatro      se cuelga de sus hilos, donde nadie la alcanza, y pelea con marionetas de los otros jefes. Al romperlas, se cae
-- Con un tercio de la vida se traga la luz del faro: deja rastros que queman y revienta en destellos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)
local Types = require(script.Parent.Parent.Types)

type Fight = Fight.Fight
type Monster = Types.Monster
type Target = Types.Target

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.piojeza
local NEEDLE: Moves.ShotLook = { Kind = "Needle", Life = 1.6 }
local CARD: Moves.ShotLook = { Kind = "Card", Life = 2 }
local GLINT: Moves.ShotLook = { Kind = "Light", Life = 2.8 }
local CLIMBED = 9 -- más alto que esto, se ha subido a una muela
local flat, unit = Moves.flat, Moves.unit

local function around(angle: number): Vector3
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

local function lit(b: Fight): boolean
	return b.Data.Lit == true
end

-- Las muelas ------------------------------------------------------------------------------------------------

-- El pie de una muela (las levanta la isla, con estas mismas medidas).
local function stone(b: Fight, index: number): Vector3
	local rules = RULES.Stones
	return b.Home + around((index + rules.Turn) / rules.Count * TAU) * rules.Reach
end

-- ¿Hay alguna muela en medio?
local function hidden(b: Fight, from: Vector3, to: Vector3): boolean
	local along = flat(to - from)
	local way = unit(along)
	for index = 1, RULES.Stones.Count do
		local offset = flat(stone(b, index) - from)
		local at = offset:Dot(way)
		if at > 0 and at < along.Magnitude and (offset - way * at).Magnitude < RULES.Stones.Width / 2 then
			return true
		end
	end
	return false
end

-- El mismo sitio, pero sin meterse dentro de una muela ni salirse de la plaza.
local function clear(b: Fight, spot: Vector3): Vector3
	local room = RULES.Stones.Width / 2 + 4
	for index = 1, RULES.Stones.Count do
		local foot = stone(b, index)
		local offset = flat(spot - foot)
		if offset.Magnitude < room then
			local out = if offset.Magnitude > 1 then offset.Unit else unit(flat(b.Home - foot))
			return b:inside(foot + out * room)
		end
	end
	return b:inside(spot)
end

-- Quien se ha subido a una muela a mirar la pelea desde arriba.
local function climber(b: Fight): Target?
	for _, target in b.Present do
		if target.Position.Y - b.Home.Y > CLIMBED and b:grounded(target) then
			return target
		end
	end
	return nil
end

-- Baja de un salto a donde pueda correr.
local function down(b: Fight)
	local m = b.Boss
	local spot = clear(b, m.Position)
	if m.Position.Y - spot.Y > 1 or flat(spot - m.Position).Magnitude > 1 then
		b:pose(Pose.Air)
		b:leap(spot, 0.35, 5)
		b:own("Land")
	end
end

-- Sube a la muela que quede más lejos de la gente.
local function perch(b: Fight)
	local near = b:closest()
	local best, score = b.Home, -1
	for index = 1, RULES.Stones.Count do
		local foot = stone(b, index)
		local gap = if near then flat(foot - near.Position).Magnitude else 0
		local worth = math.min(gap, 44) + math.random() * 16
		if worth > score then
			best, score = foot, worth
		end
	end
	local top = b.Core.groundAt(best.X, b.Home.Y + 40, best.Z, 0, 45) or best.Y
	b:pose(Pose.Air)
	b:leap(Vector3.new(best.X, top, best.Z), 0.5, 9)
	b:own("Land")
end

-- Corretear -------------------------------------------------------------------------------------------------

-- Da vueltas alrededor de alguien, cambiando de idea a cada momento. A ratos se para y se ríe.
local function scurry(b: Fight)
	local m = b.Boss
	local rules = RULES.Scurry
	local victim = b:closest()
	local turn = if math.random() < 0.5 then 1 else -1
	local goal, left = m.Position, 0
	b:pose(Pose.Move)
	b:wait(rules.Seconds[b.Chapter], function(dt)
		local now = b:fresh(victim)
		if not now then
			return true
		end
		left -= dt
		if left <= 0 or flat(goal - m.Position).Magnitude < 4 then
			left = 0.3 + math.random() * 0.3
			if math.random() < 0.3 then
				turn = -turn
			end
			local out = flat(m.Position - now.Position)
			local angle = math.atan2(out.Z, out.X) + turn * (0.6 + math.random() * 0.8)
			goal = clear(b, now.Position + around(angle) * rules.Far)
		end
		local offset = flat(goal - m.Position)
		Moves.walk(m, unit(offset), math.min(rules.Speed[b.Chapter], offset.Magnitude / dt), dt)
		Moves.face(m, offset, dt, 18)
		return nil
	end)
	if math.random() < rules.Taunt[b.Chapter] then
		b:pose(Pose.Laugh)
		b:say("Risa")
		b:watch(victim, rules.Rest, 12)
	end
end

-- Embestidas ------------------------------------------------------------------------------------------------

-- Busca desde dónde lanzarse sobre alguien, sin nada en medio, y corre hasta allí.
local function sight(b: Fight, victim: Target)
	local m = b.Boss
	local gap = flat(victim.Position - m.Position).Magnitude
	if gap > 16 and gap < 44 and not hidden(b, m.Position, victim.Position) then
		return
	end
	local best: Vector3?, score = nil, math.huge
	for _ = 1, 12 do
		local spot = clear(b, victim.Position + around(math.random() * TAU) * (22 + math.random() * 12))
		local far = flat(spot - m.Position).Magnitude
		local room = flat(spot - victim.Position).Magnitude
		if room > 16 and far < score and not hidden(b, spot, victim.Position) then
			best, score = spot, far
		end
	end
	if best then
		b:pose(Pose.Move)
		b:run(best, 0.9, RULES.Scurry.Speed[b.Chapter] * 1.2)
	end
end

-- Clavada en una muela, de cabeza.
local function stuck(b: Fight)
	local rules = RULES.Zigzag
	b:own("Stuck", rules.Stuck)
	b:say("Clavada")
	b:event("Exposed", b.Boss.Id, rules.Stuck)
	b:pose(Pose.Stuck)
	b.Open, b.Soft = true, rules.Soft
	b:wait(rules.Stuck)
	b.Open, b.Soft = false, 1
	b:own("Free")
	b:pose(Pose.Idle)
	b:wait(0.35)
end

local function zigzag(b: Fight)
	local m = b.Boss
	local rules = RULES.Zigzag
	local victim = b:pick()
	if not victim then
		return
	end
	sight(b, victim)
	b:say("Zigzag")
	for dash = 1, rules.Count[b.Chapter] do
		local now = b:fresh(victim)
		if not now then
			return
		end
		local warn = if dash == 1 then rules.Warn else rules.Again
		local goal = b:ahead(now, rules.Lead)
		local way = b:toward(goal)
		local length = math.min(flat(goal - m.Position).Magnitude + rules.Over, b:edge(m.Position, way))
		if dash == 1 then
			b:warn(Pose.Windup, warn)
		else
			b:pose(Pose.Windup)
		end
		b:line(m.Position, way, length, rules.Width, warn)
		b:wait(warn, function()
			b:face(m.Position + way * 10, 22)
			return nil
		end)
		local from = m.Position
		b:pose(Pose.Attack)
		b:own("Zap", from, way, length)
		local stopped = b:slide(way, rules.Speed, length / rules.Speed, rules.Width, rules.Blow, {})
		if lit(b) then
			local trail = rules.Trail
			for step = 1, math.floor(flat(m.Position - from).Magnitude / trail.Every) do
				b:patch(b:inside(from + way * step * trail.Every), trail.Radius, trail.Seconds, trail.Blow, "Light")
			end
		end
		if stopped and b.Core.blocked(m, way, 8) then
			stuck(b)
			return
		end
	end
	b:pose(Pose.Idle)
	b:wait(0.3)
end

-- Hilos -----------------------------------------------------------------------------------------------------

type Pair = { From: Vector3, To: Vector3, Gap: number }

-- Tensa hilos entre muelas: el primero, el que pase más cerca de alguien; los demás, al azar.
local function weave(b: Fight, count: number)
	local rules, total = RULES.Threads, RULES.Stones.Count
	local victim = b:pick()
	local list: { Pair } = {}
	for one = 1, total - 1 do
		for other = one + 1, total do
			local from, to = stone(b, one), stone(b, other)
			local along = flat(to - from)
			local offset = flat((if victim then victim.Position else b.Home) - from)
			local at = math.clamp(offset:Dot(along.Unit), 0, along.Magnitude)
			table.insert(list, { From = from, To = to, Gap = (offset - along.Unit * at).Magnitude })
		end
	end
	table.sort(list, function(a: Pair, c: Pair)
		return a.Gap < c.Gap
	end)
	for index = 1, count do
		local pair = table.remove(list, if index == 1 then 1 else math.random(#list)) :: Pair
		b:wire(pair.From, pair.To, rules.Warn, rules.Live, rules.Blow, "Thread")
	end
	b:own("Strum")
end

local function needles(b: Fight)
	local rules = RULES.Needles
	local victim = b:pick()
	if not victim then
		return
	end
	local from = b.Boss.Position + UP * 5
	b:face(victim.Position, 60)
	b:pose(Pose.Throw)
	b:fan(
		from,
		(b:ahead(victim, 0.25) - from).Unit,
		rules.Count[b.Chapter],
		rules.Spread[b.Chapter],
		rules.Speed,
		rules.Blow,
		NEEDLE
	)
end

local function threads(b: Fight)
	local rules = RULES.Threads
	perch(b)
	b:say("Hilos")
	b:tip("Jump over the threads!")
	for _ = 1, rules.Rounds[b.Chapter] do
		b:warn(Pose.Beat, rules.Warn)
		weave(b, rules.Count[b.Chapter])
		b:watch(nil, rules.Warn, 10)
		for _ = 1, math.floor(rules.Live / RULES.Needles.Every) do
			needles(b)
			b:watch(nil, RULES.Needles.Every, 8)
		end
	end
	down(b)
end

-- Pulga -----------------------------------------------------------------------------------------------------

-- Dónde caerle encima a alguien, aunque se haya subido a una muela.
local function under(b: Fight, target: Target, lead: number): Vector3
	local at = target.Position
	if at.Y - b.Home.Y > CLIMBED then
		return Vector3.new(at.X, b.Core.groundAt(at.X, at.Y, at.Z, 0, 30) or b.Home.Y, at.Z)
	end
	return clear(b, b:ahead(target, lead))
end

local function flea(b: Fight)
	local m = b.Boss
	local rules = RULES.Flea
	b:say("Pulga")
	for hop = 1, rules.Hops[b.Chapter] do
		local victim = b:pick()
		if not victim then
			return
		end
		local spot = under(b, victim, rules.Lead)
		b:circle(spot, rules.Radius, rules.Warn + rules.Flight, rules.Blow, "Slam")
		if hop == 1 then
			b:warn(Pose.Windup, rules.Warn)
		else
			b:pose(Pose.Windup)
		end
		b:wait(rules.Warn, function()
			b:face(spot, 14)
			return nil
		end)
		b:pose(Pose.Air)
		b:own("Hop")
		b:leap(spot, rules.Flight, rules.Height)
		b:own("Land")
		if lit(b) then
			b:patch(spot, RULES.Zigzag.Trail.Radius, RULES.Zigzag.Trail.Seconds, RULES.Zigzag.Trail.Blow, "Light")
		end
	end
	local ring = rules.Ring
	b:ring(m.Position, 5, ring.Reach, ring.Time, ring.Blow)
	down(b)
	b:pose(Pose.Laugh)
	b:watch(nil, 1, 8)
end

-- Tirón -----------------------------------------------------------------------------------------------------

-- Se corta el hilo: da vueltas como una peonza y se cae sentada.
local function dizzy(b: Fight)
	b:own("Cut")
	b:say("Corte")
	b.Soft = RULES.Theatre.Soft
	b:expose(RULES.Yank.Dizzy, Pose.Rest)
	b.Soft = 1
end

-- Le echa el hilo a alguien. Con `chosen`, a quien se ha subido a una muela.
local function yank(b: Fight, chosen: Target?)
	local m = b.Boss
	local rules = RULES.Yank
	local claw = rules.Claw
	for _ = 1, if chosen then 1 else rules.Times[b.Chapter] do
		local victim = chosen or b:pick()
		if not victim then
			return
		end
		local player = victim.Player
		b:say(if chosen then "Muela" else "Tiron")
		b.Data.Taut, b.Data.Cut = true, false -- mientras está tenso, el fuego lo quema (Guard)
		b:warn(Pose.Aim, rules.Warn)
		b:mark(victim, rules.Warn, 4, "Thread")
		b:own("Thread", player.UserId, rules.Warn)
		b:wait(rules.Warn, function()
			local now = b:fresh(victim)
			if now and now.Player == player then
				b:face(now.Position, 14)
			end
			return if b.Data.Cut then true else nil
		end)
		b.Data.Taut = false
		local now = b:fresh(victim)
		if not now or now.Player ~= player then
			return
		end
		if b.Data.Cut or not chosen and hidden(b, m.Position, now.Position) then
			dizzy(b)
			return
		end
		b:pose(Pose.Beat)
		b:own("Reel", player.UserId, rules.Pull)
		b:wait(rules.Pull, function()
			local here = b:fresh(victim)
			if not here or here.Player ~= player then
				return true
			end
			b:face(here.Position, 16)
			if flat(here.Position - m.Position).Magnitude < claw.Reach then
				return true
			end
			b:pull(here, m.Position + b:toward(here.Position) * 6 + UP * 3, rules.Speed)
			return nil
		end)
		local caught = b:fresh(victim)
		if caught then
			local way = b:toward(caught.Position)
			b:warn(Pose.Slash, claw.Warn)
			b:cone(m.Position, way, claw.Length, claw.Warn, claw.Blow)
			b:wait(claw.Warn)
			b:own("Slash")
			b:wait(0.4)
		end
	end
end

-- Telar -----------------------------------------------------------------------------------------------------

local function loom(b: Fight)
	local rules = RULES.Loom
	local reach = b.Arena + 6
	perch(b)
	b:say("Telar")
	b:tip("Jump over the threads!")
	b:warn(Pose.Beat, rules.Warn)
	local angle = math.random() * TAU
	for _ = 1, rules.Waves[b.Chapter] do
		local way = around(angle)
		local from = b.Home - way * reach
		b:own("Shuttle", from, way, reach, rules.Warn)
		b:later(rules.Warn, function()
			b:wave(from, way, reach * 2, reach * 2, rules.Speed[b.Chapter], rules.Blow, "Thread")
		end)
		-- Urdimbre y trama: el siguiente, siempre cruzado con este
		angle += (if math.random() < 0.5 then 1 else -1) * TAU / 4 + (math.random() - 0.5) * 0.5
		b:watch(nil, rules.Every[b.Chapter], 6)
	end
	b:watch(nil, rules.Warn + 0.8, 6)
	down(b)
end

-- Destellos -------------------------------------------------------------------------------------------------

local function burst(b: Fight)
	local m = b.Boss
	local rules = RULES.Burst
	b:warn(Pose.Charge, rules.Warn)
	b:own("Glow", rules.Warn)
	b:wait(rules.Warn)
	b:pose(Pose.Roar)
	local first = math.random() * TAU
	for ring = 1, rules.Rings do
		b:own("Burst")
		for index = 1, rules.Count do
			local way = around(first + (index + ring / 2) / rules.Count * TAU)
			b:shoot(m.Position + UP * 3 + way * 2, way, rules.Speed, rules.Blow, GLINT)
		end
		b:wait(0.55)
	end
end

-- Teatro ----------------------------------------------------------------------------------------------------

local function act(doll: Monster, pose: number)
	if doll.Pose == pose then
		doll.Flip = not doll.Flip
	end
	doll.Pose = pose
end

-- La marioneta levanta los brazos y avisa. Devuelve si sigue entera al acabar.
local function prepare(b: Fight, doll: Monster, way: Vector3, seconds: number): boolean
	act(doll, Pose.Windup)
	b:event("Windup", doll.Id, seconds)
	return not b:wait(seconds, function(dt)
		Moves.face(doll, way, dt, 14)
		return if doll.Dead then true else nil
	end)
end

-- Lo que hace cada una: el ataque de su jefe, en pequeño.
local acts: { [string]: (Fight, Monster, Target) -> () } = {}

-- El Inquilino: rueda.
function acts.Roll(b: Fight, doll: Monster, victim: Target)
	local rules = RULES.Theatre.Roll
	local way = unit(flat(b:ahead(victim, 0.35) - doll.Position))
	b:event("Line", doll.Id, doll.Position, way, rules.Length, rules.Width, rules.Warn, false)
	if not prepare(b, doll, way, rules.Warn) then
		return
	end
	act(doll, Pose.Roll)
	local struck: { [Player]: boolean } = {}
	b:wait(rules.Length / rules.Speed, function(dt)
		local ahead = doll.Position + way * rules.Speed * dt
		local out = flat(ahead - b.Home)
		local leaving = out.Magnitude > b.Arena and out:Dot(way) > 0
		if doll.Dead or leaving or b.Core.blocked(doll, way, 4) then
			return true
		end
		doll.Position = Vector3.new(ahead.X, b:floor(ahead.X, ahead.Z), ahead.Z)
		b:touch(doll.Position, rules.Width / 2, rules.Blow, struck, way)
		return nil
	end)
end

-- Maestro Chasquido: un chasquido en línea recta.
function acts.Snap(b: Fight, doll: Monster, victim: Target)
	local rules = RULES.Theatre.Snap
	local way = unit(flat(b:ahead(victim, 0.35) - doll.Position))
	b:event("Line", doll.Id, doll.Position, way, rules.Length, rules.Width, rules.Warn, false)
	if prepare(b, doll, way, rules.Warn) then
		act(doll, Pose.Attack)
		b:event("Own", doll.Id, "Snap", doll.Position, way, rules.Length)
		b:strip(doll.Position, way, rules.Length, rules.Width, rules.Blow)
		b:wait(0.5)
	end
end

-- La Manta Eléctrica: dos rayos, uno encima y otro un paso por delante.
function acts.Bolt(b: Fight, doll: Monster, victim: Target)
	local rules = RULES.Theatre.Bolt
	for _, lead in { 0, 0.7 } do
		local now = b:fresh(victim)
		if not now or doll.Dead then
			return
		end
		local spot = clear(b, b:ahead(now, lead))
		b:event("Circle", spot, rules.Radius, rules.Warn)
		if prepare(b, doll, unit(flat(spot - doll.Position)), rules.Warn) then
			act(doll, Pose.Attack)
			b:event("Own", doll.Id, "Bolt", spot)
			b:touch(spot, rules.Radius, rules.Blow)
		end
	end
	b:wait(0.4)
end

-- El Gran Pulpini: un abanico de cartas.
function acts.Cards(b: Fight, doll: Monster, victim: Target)
	local rules = RULES.Theatre.Cards
	local way = unit(flat(victim.Position - doll.Position))
	if prepare(b, doll, way, rules.Warn) then
		act(doll, Pose.Attack)
		b:fan(doll.Position + UP * 3, way, rules.Count, rules.Spread, rules.Speed, rules.Blow, CARD)
		b:wait(0.4)
	end
end

-- El Farolero: aspira, y el aro se cierra.
function acts.Gulp(b: Fight, doll: Monster, victim: Target)
	local rules = RULES.Theatre.Gulp
	if prepare(b, doll, unit(flat(victim.Position - doll.Position)), rules.Warn) then
		act(doll, Pose.Gape)
		b:ring(doll.Position, rules.Reach, 4, rules.Time, rules.Blow, "Light", true)
		b:wait(rules.Time, function()
			return if doll.Dead then true else nil
		end)
	end
end

-- Forjamares: un martillazo desde el aire.
function acts.Slam(b: Fight, doll: Monster, victim: Target)
	local rules = RULES.Theatre.Slam
	local from, flight = doll.Position, 0.5
	local spot = clear(b, b:ahead(victim, 0.4))
	b:event("Circle", spot, rules.Radius, rules.Warn + flight)
	if not prepare(b, doll, unit(flat(spot - from)), rules.Warn) then
		return
	end
	act(doll, Pose.Air)
	b:wait(flight, function(_, passed)
		local t = math.min(passed / flight, 1)
		doll.Position = from:Lerp(spot, t) + UP * math.sin(t * math.pi) * 13
		return if doll.Dead then true else nil
	end)
	if not doll.Dead then
		doll.Position = spot
		act(doll, Pose.Attack)
		b:event("Boom", spot + UP, rules.Radius * 0.8, "Fire")
		b:touch(spot, rules.Radius, rules.Blow)
		b:wait(0.5)
	end
end

-- Una marioneta, por su cuenta: se acerca a saltitos y ataca cada cierto tiempo.
local function perform(b: Fight, doll: Monster, name: string, first: number)
	b:also(function()
		local rules = RULES.Theatre
		local pause = first
		while not doll.Dead do
			local victim = b:pick()
			act(doll, Pose.Move)
			b:wait(pause, function(dt)
				local now = b:fresh(victim)
				if now then
					local offset = flat(now.Position - doll.Position)
					Moves.face(doll, offset, dt, 6)
					if offset.Magnitude > 18 then
						Moves.walk(doll, unit(offset), rules.Walk, dt)
					end
				end
				return if doll.Dead then true else nil
			end)
			local now = b:fresh(victim)
			if now and not doll.Dead then
				acts[name](b, doll, now)
			end
			pause = rules.Every
		end
	end)
end

local function theatre(b: Fight)
	local m = b.Boss
	local rules = RULES.Theatre
	b.Data.Turns = 0
	down(b)
	b:pose(Pose.Windup)
	b:wait(0.35)
	b.Immune = true
	b:pose(Pose.Air)
	local top = b.Home + UP * rules.Height
	b:leap(top, 0.7, 8)
	b:pose(Pose.Cast)
	b:say("Teatro")
	b:own("Curtain", b.Home)
	b:watch(nil, 1.5, 4)

	-- El reparto: salen todas antes de que se repita ninguna
	local bag: { string } = b.Data.Bag or {}
	b.Data.Bag = bag
	local count = b:many(rules.Dolls[b.Chapter], rules.Each, rules.Most)
	local first, left = math.random(), 0
	for index = 1, count do
		if #bag == 0 then
			for _, name in rules.Cast do
				table.insert(bag, name)
			end
		end
		local name = table.remove(bag, math.random(#bag)) :: string
		local doll = b:summon("titere" .. name, b:around(first + index / count, rules.Reach), { State = "Puppet" })
		if doll then
			left += 1
			doll.Holder:SetAttribute("Rig", top)
			doll.Memory.Fell = function()
				left -= 1
				if left > 0 and b.Awake then
					b:say("Rota")
				end
			end
			perform(b, doll, name, 0.7 + index * rules.Every / count)
		end
	end
	b:tip("Break her puppets!")
	local tired = not b:wait(rules.Limit, function()
		local near = b:closest()
		if near then
			b:face(near.Position, 3)
		end
		return if left <= 0 then true else nil
	end)

	if tired then
		-- Demasiado tiempo: recoge las que queden y baja ella
		b:dismiss()
		b:pose(Pose.Air)
		b:leap(b.Home, 0.4, 0)
		b.Immune = false
		b:own("Curtain", nil)
		b:ring(m.Position, 5, RULES.Flea.Ring.Reach, RULES.Flea.Ring.Time, RULES.Flea.Ring.Blow)
		b:wait(0.6)
		return
	end
	b:own("Fall")
	b:say("Caida")
	b:pose(Pose.Stun)
	b:leap(b.Home, 0.55, 2)
	b:event("Quake", b.Home, 0.6)
	b.Immune, b.Soft = false, rules.Soft
	b:expose(rules.Fall, Pose.Rest)
	b.Soft = 1
end

-- La función ------------------------------------------------------------------------------------------------

local MOVES: { [string]: (Fight) -> () } = {
	Zigzag = zigzag,
	Threads = threads,
	Flea = flea,
	Yank = function(b: Fight)
		yank(b)
	end,
	Loom = loom,
	Burst = burst,
	["Threads+Flea"] = function(b: Fight)
		local rules = RULES.Threads
		b:say("Hilos")
		b:tip("Jump over the threads!")
		b:also(function()
			for _ = 1, rules.Rounds[b.Chapter] do
				weave(b, rules.Count[b.Chapter])
				b:wait(rules.Warn + rules.Live + 0.3)
			end
		end)
		b:wait(rules.Warn * 0.6)
		flea(b)
	end,
}

local function play(b: Fight)
	local turns = b.Data.Turns or 0
	if RULES.Theatre.Dolls[b.Chapter] > 0 and turns >= RULES.Encore then
		theatre(b)
		return
	end
	scurry(b)
	local high = climber(b)
	if high then
		yank(b, high)
	else
		MOVES[b:draw(RULES.Program[b.Chapter])](b)
	end
	b.Data.Turns = turns + 1
end

return {
	Forget = 14, -- quien va solo tarda en reaparecer y volver: que no se encuentre a la reina curada
	Chapters = {
		{ Until = 0.66, Play = play },
		{
			Until = 0.33,
			Enter = function(b: Fight)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:watch(nil, 1, 6)
				theatre(b)
			end,
			Play = play,
		},
		{
			Until = 0,
			Enter = function(b: Fight)
				-- Se traga la luz
				b.Immune = true
				b:pose(Pose.Gape)
				b:say("Luz")
				b:own("Swallow")
				b:watch(nil, 1.9, 6)
				b.Data.Lit = true
				b:look(1)
				b:pose(Pose.Roar)
				b:event("Roar", b.Boss.Id)
				b:ring(b.Boss.Position, 5, b.Arena, 1.2, RULES.Flea.Ring.Blow, "Light")
				b:watch(nil, 1.1, 6)
				b.Immune = false
				burst(b)
				theatre(b)
			end,
			Play = play,
		},
	},
	-- Espera sentada en el cofre, con la luz flotando sobre la corona.
	Ready = function(b: Fight)
		table.clear(b.Data)
		b:look(0)
		b:own("Curtain") -- si la dejaron a media función, que no se quede puesta la luz del teatro
		b.Boss.Position = b.Home + RULES.Throne
		b.Boss.Yaw = math.pi
	end,
	Wakes = function(b: Fight): boolean
		for _, target in b.Present do
			if flat(target.Position - b.Home).Magnitude < RULES.Wake then
				return true
			end
		end
		return false
	end,
	Land = down,
	Intro = function(b: Fight)
		b:pose(Pose.Laugh)
		b:watch(nil, 1, 6)
		b:say("Hola")
		b:pose(Pose.Roar)
		b:event("Roar", b.Boss.Id)
		b:watch(nil, 1.3, 6)
		b:pose(Pose.Air)
		b:own("Hop")
		b:leap(b.Home + Vector3.new(0, 0, -26), 0.7, 14)
		b:own("Land")
	end,
	-- El fuego quema el hilo mientras tira de alguien.
	Guard = function(b: Fight, info: Types.DamageInfo): number
		if info.Fire and b.Data.Taut then
			b.Data.Cut = true
		end
		return 1
	end,
} :: Fight.Plan
