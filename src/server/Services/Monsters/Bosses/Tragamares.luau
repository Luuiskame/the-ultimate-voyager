--!strict
-- El Tragamares (batalla final, en el mar). Aquí el suelo es el barco: él nada a su alrededor y casi todo lo que hace se
-- esquiva con el timón. Los cañones disparan solos cuando lo tienen de costado, así que quien conduce también pelea.
--   salto       una sombra donde va a estar el barco: hay que virar, frenar o correr a la otra punta. En el aire enseña la panza
--   mordisco    se asoma por una borda y le da un bocado a la cubierta. Luego se queda apoyado, con la garganta a tiro
--   coletazo    franjas de la cubierta, una detrás de otra
--   escupitajo  lo que se ha tragado: anclas, barriles y media casa, en cubierta y por donde va a pasar el barco
--   oleaje      muros de agua con un hueco: se cuela el barco por él. A bordo, un dash a tiempo la atraviesa
--   embestida   se lanza en línea recta. Si por el camino hay un colmillo de roca, se estrella
--   remolino    el mar entero tira hacia su boca: hay que ir hacia fuera mientras se le dispara a la garganta
--   luz         la que se tragó, girando como un faro: se corre por delante de ella o se tapa uno con un colmillo
--   tormenta    en el último tramo, además, rayos: quien va a pie se aparta, y quien conduce frena, acelera o vira
-- Desde el segundo tramo se nota que lo manejan: antes de cada ataque, un tirón de los hilos (own.Tug). Y no va solo: además de
-- los piojitos de Su Piojeza, tose sobre la cubierta los Cachivaches que lleva en la panza, más cuanta más gente (Spill).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Boat = require(script.Parent.Parent.Parent.Boat)
local Fight = require(script.Parent.Parent.Fight)
local Moves = require(script.Parent.Parent.Moves)
local Types = require(script.Parent.Parent.Types)
local World = require(script.Parent.Parent.Parent.Parent.World)

type Fight = Fight.Fight
type Target = Types.Target

local UP = Vector3.yAxis
local TAU = math.pi * 2
local RULES = BossConfig.tragamares
local FANGS = RULES.Fangs
local HOME = RouteConfig.Arena.Center
local DECK = BoatConfig.DeckY
local HALF = BoatConfig.Hull.X / 2
-- Los avisos en el mar se pintan a la altura de la cubierta: más abajo, los taparía el barco.
local LEVEL = UP * (BoatConfig.RideHeight + DECK + 0.2)
local flat, unit = Moves.flat, Moves.unit

-- El barco ------------------------------------------------------------------------------------------------

local function middle(): Vector3
	local boat = Boat.Root
	return if boat then flat(boat.Position) else HOME
end

local function bow(): Vector3
	local boat = Boat.Root
	return if boat then unit(flat(boat.CFrame.LookVector)) else Vector3.new(0, 0, -1)
end

-- Cómo estará el barco dentro de un rato si sigue corriendo y virando igual.
local function coming(seconds: number): CFrame
	local boat = Boat.Root
	if not boat then
		return CFrame.new(HOME)
	end
	local spot, velocity = flat(boat.Position), flat(boat.AssemblyLinearVelocity)
	local spin, step = boat.AssemblyAngularVelocity.Y, 0.2
	local turn = CFrame.fromAxisAngle(UP, spin * step)
	for _ = step, seconds, step do
		velocity = turn:VectorToWorldSpace(velocity)
		spot += velocity * step
	end
	local look: Vector3 = CFrame.fromAxisAngle(UP, spin * seconds):VectorToWorldSpace(bow())
	return CFrame.lookAlong(spot, look)
end

local function course(seconds: number): Vector3
	return coming(seconds).Position
end

-- En qué punto de la cubierta está alguien.
local function onDeck(target: Target): Vector3
	local boat = Boat.Root
	return if boat then boat.CFrame:PointToObjectSpace(target.Position) else Vector3.zero
end

-- Y dónde estará quien va a bordo, si no se mueve de su sitio.
local function meet(target: Target, seconds: number): Vector3
	local place = onDeck(target)
	return flat((coming(seconds) * CFrame.new(place.X, 0, place.Z)).Position)
end

-- Quien va solo y al timón no puede correr por la cubierta.
local function alone(b: Fight): boolean
	return #b.Present == 1 and b.Present[1].Helm
end

-- Golpea una franja de la cubierta, de borda a borda.
local function deckStrip(b: Fight, side: number, z: number, width: number, blow: Fight.Blow)
	local boat = Boat.Root
	if boat then
		local from = boat.CFrame:PointToWorldSpace(Vector3.new(side * HALF, DECK, z))
		b:strip(from, unit(flat(boat.CFrame:VectorToWorldSpace(Vector3.new(-side, 0, 0)))), HALF * 2, width, blow)
	end
end

local function warnDeck(b: Fight, side: number, z: number, width: number, warn: number)
	local from, way = Vector3.new(side * HALF, DECK + 0.1, z), Vector3.new(-side, 0, 0)
	b:event("Line", b.Boss.Id, from, way, HALF * 2, width, warn, true)
end

-- El sitio -------------------------------------------------------------------------------------------------

local function inside(point: Vector3, margin: number?): Vector3
	local offset = flat(point - HOME)
	local limit = RULES.Arena - (margin or 0)
	return HOME + (if offset.Magnitude > limit then offset.Unit * limit else offset)
end

local function fangSpot(index: number): Vector3
	local angle = (index + FANGS.Turn) / FANGS.Count * TAU
	return HOME + Vector3.new(math.cos(angle), 0, math.sin(angle)) * FANGS.Reach
end

local function fangModel(index: number): Instance?
	local refs = World.Stops.FaroViejo
	return if refs and refs.Fangs then refs.Fangs[index] else nil
end

local function standing(b: Fight, index: number): boolean
	return b.Data.Broken[index] ~= true
end

local function restoreFangs(b: Fight)
	b.Data.Broken = {}
	local refs = World.Stops.FaroViejo
	for index = 1, FANGS.Count do
		local fang = fangModel(index)
		if fang and refs then
			fang.Parent = refs.Reef
		end
	end
end

local function breakFang(b: Fight, index: number)
	b.Data.Broken[index] = true
	b:own("Shatter", fangSpot(index), FANGS.Radius, FANGS.Tall)
	local fang = fangModel(index)
	if fang then
		fang.Parent = nil -- vuelve a su sitio si hay que repetir la batalla
	end
end

-- ¿Hay un colmillo entre estos dos puntos?
local function shaded(b: Fight, from: Vector3, to: Vector3): boolean
	local ray = flat(to - from)
	local way, length = unit(ray), ray.Magnitude
	for index = 1, FANGS.Count do
		local offset = fangSpot(index) - flat(from)
		local along = offset:Dot(way)
		if standing(b, index) and along > 0 and along < length and (offset - way * along).Magnitude < FANGS.Radius then
			return true
		end
	end
	return false
end

-- Nadar ----------------------------------------------------------------------------------------------------

local function look(b: Fight): Vector3
	local yaw = b.Boss.Yaw
	return Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
end

-- Un paso hacia un punto, rodeando los colmillos. Devuelve lo que le faltaba.
local function swim(b: Fight, goal: Vector3, speed: number, depth: number, dt: number): number
	local m = b.Boss
	local here = flat(m.Position)
	local offset = flat(goal) - here
	local spot = here + unit(offset) * math.min(speed * dt, offset.Magnitude)
	for index = 1, FANGS.Count do
		local away = spot - fangSpot(index)
		local room = FANGS.Radius + 28
		if standing(b, index) and away.Magnitude < room then
			spot += unit(away) * (room - away.Magnitude) * math.min(dt * 6, 1)
		end
	end
	Moves.face(m, spot - here, dt, 3.4)
	local rise = math.clamp(depth - m.Position.Y, -80 * dt, 80 * dt)
	m.Position = Vector3.new(spot.X, m.Position.Y + rise, spot.Z)
	return offset.Magnitude
end

-- Ronda el barco con el lomo fuera.
local function prowl(b: Fight, seconds: number)
	local m = b.Boss
	b.Soft, b.Open = 1, false
	b:pose(Pose.Move)
	b:wait(seconds, function(dt)
		local center = middle()
		local offset = flat(m.Position) - center
		local angle = math.atan2(offset.Z, offset.X) + b.Data.Turn * 0.6
		local goal = inside(center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * RULES.Swim.Reach)
		if offset.Magnitude < 105 then
			goal = center + unit(offset) * RULES.Swim.Reach -- que no se suba encima del barco
		end
		swim(b, goal, RULES.Swim.Speed, RULES.Swim.Depth, dt)
		return nil
	end)
end

-- Al agua, si estaba apoyado en el barco.
local function leave(b: Fight)
	local m, boat = b.Boss, Boat.Root
	Boat.drag()
	if m.OnBoat and boat then
		local side = if m.Position.X < 0 then -1 else 1
		local from = m.Position
		b:pose(Pose.Dive)
		b:wait(0.45, function(_, passed)
			local t = math.min(passed / 0.45, 1)
			m.Position = from + Vector3.new(side * 26 * t, -24 * t * t, 0)
			return nil
		end)
		local frame = boat.CFrame * CFrame.new(m.Position)
		local way = flat(boat.CFrame:VectorToWorldSpace(look(b)))
		m.OnBoat = false
		m.Position, m.Yaw = frame.Position, Moves.yawOf(way)
	end
end

-- Se hunde: desde ahí abajo no se le puede dar.
local function dive(b: Fight)
	local m = b.Boss
	leave(b)
	b.Open, b.Soft = false, 1
	b:pose(Pose.Dive)
	b:own("Plunge")
	local way = look(b)
	b:wait(0.8, function(dt)
		m.Position += (way * 44 - UP * 62) * dt
		return nil
	end)
	b:vanish(true)
end

-- Aparece en un sitio, mirando hacia donde se diga.
local function appear(b: Fight, spot: Vector3, depth: number, way: Vector3)
	local m = b.Boss
	m.OnBoat = false
	m.Position = Vector3.new(spot.X, depth, spot.Z)
	m.Yaw = Moves.yawOf(way)
	b:vanish(false)
end

-- Vuelve a asomar cerca del barco y se pone a rondarlo.
local function surface(b: Fight)
	local m = b.Boss
	local center = middle()
	local offset = unit(flat(m.Position) - center)
	local spot = inside(center + offset * RULES.Swim.Reach)
	if (spot - center).Magnitude < 120 then
		spot = inside(center - offset * RULES.Swim.Reach) -- ahí se acaba el sitio: por la otra banda
	end
	b.Data.Turn = if math.random() < 0.5 then -1 else 1
	b:event("Bubbles", spot, 0.5)
	b:wait(0.4)
	appear(b, spot, -34, unit(spot - center):Cross(UP) * -b.Data.Turn)
	b:own("Breach", 1)
	b:pose(Pose.Move)
	b:wait(0.5, function(dt)
		m.Position += UP * math.min(60 * dt, RULES.Swim.Depth - m.Position.Y)
		return nil
	end)
end

-- Ataques ---------------------------------------------------------------------------------------------------

-- Vuela de `from` a `to`. En el aire se le ve la panza.
local function fly(b: Fight, from: Vector3, to: Vector3, seconds: number, apex: number)
	local m = b.Boss
	appear(b, from, -26, to - from)
	b:pose(Pose.Air)
	b:own("Breach", 2)
	b:wait(seconds, function(_, passed)
		local t = math.min(passed / seconds, 1)
		m.Position = from:Lerp(to, t) + UP * (4 * apex * t * (1 - t) - 26 + 8 * t)
		return nil
	end)
end

local function leap(b: Fight)
	local rules = RULES.Leap
	for jump = 1, rules.Count[b.Chapter] do
		if jump == 1 then
			dive(b)
			b:say(if b.Chapter == 1 then "Hambre" else "Hilo")
		end
		local warn = rules.Warn[b.Chapter]
		local spot = inside(course(warn + rules.Flight), 40)
		-- De una banda a la otra, para que pase por encima
		local side = if jump % 2 == 0 then -1 else 1
		local way = CFrame.fromAxisAngle(UP, (math.random() - 0.5) * 1.1):VectorToWorldSpace(bow():Cross(UP) * side)
		b:event("Circle", spot + LEVEL, rules.Radius, warn + rules.Flight)
		b:own("Shadow", spot, rules.Radius, warn + rules.Flight)
		b:wait(warn)
		b.Soft, b.Open = rules.Soft, true
		fly(b, spot - way * rules.Run, spot, rules.Flight, rules.Apex)
		b.Soft, b.Open = 1, false
		b:own("Crash", spot, rules.Radius)
		b:touch(spot, rules.Radius, rules.Blow)
		b:ring(spot + LEVEL, rules.Radius * 0.7, rules.Ring.Reach, rules.Ring.Time, rules.Ring.Blow, "Water")
		local away = middle() - spot
		if away.Magnitude < rules.Radius + 90 then
			Boat.shove(unit(away) * rules.Shove)
		end
		dive(b)
	end
	surface(b)
end

local function bite(b: Fight)
	local rules = RULES.Bite
	local m = b.Boss
	dive(b)
	local count = rules.Count[b.Chapter]
	local side = 0
	for turn = 1, count do
		local victim = b:pick()
		if not victim then
			break
		end
		local place = onDeck(victim)
		local z = math.clamp(place.Z, -32, 42)
		side = if turn == 1 then (if place.X < 0 then -1 else 1) else -side
		b:own("Boil", side, z, rules.Rise)
		b:wait(rules.Rise)
		local warn = rules.Warn[b.Chapter] + (if alone(b) then rules.Alone else 0)
		m.OnBoat = true
		m.Position = Vector3.new(side * rules.Out, -34, z)
		m.Yaw = Moves.yawOf(Vector3.new(-side, 0, 0))
		b:vanish(false)
		b:warn(Pose.Gape, warn)
		b:own("Breach", 1)
		warnDeck(b, side, z, rules.Width, warn)
		b:wait(warn, function(_, passed)
			local t = 1 - (1 - math.min(passed / 0.55, 1)) ^ 3
			m.Position = Vector3.new(side * rules.Out, -34 + 48 * t, z)
			return nil
		end)
		b:pose(Pose.Attack)
		b:event("Strike", m.Id)
		b:wait(0.16, function(_, passed)
			local t = math.min(passed / 0.16, 1)
			m.Position = Vector3.new(side * (rules.Out + (rules.Lean - rules.Out) * t), 14 - 2 * t, z)
			return nil
		end)
		deckStrip(b, side, z, rules.Width, rules.Blow)
		b:own("Chomp")
		Boat.shove(bow():Cross(UP) * -side * 20)
		if turn == count then
			b.Soft = rules.Soft
			b.Open = true
			Boat.drag(rules.Drag)
			b:pose(Pose.Rest)
			b:event("Exposed", m.Id, rules.Rest)
			b:wait(rules.Rest)
			b.Open = false
		else
			b:wait(0.35)
		end
		dive(b)
	end
	surface(b)
end

local function tail(b: Fight)
	local rules = RULES.Tail
	local m = b.Boss
	dive(b)
	local side = if math.random() < 0.5 then -1 else 1
	for slap = 1, rules.Count[b.Chapter] do
		local victim = b:pick()
		if not victim then
			break
		end
		local z = math.clamp(onDeck(victim).Z, -48, 54)
		local warn = if slap == 1 then rules.Warn else rules.Again
		if slap == 1 then
			-- De espaldas al barco: lo que asoma es la cola
			m.OnBoat = true
			m.Position = Vector3.new(side * rules.Out, -30, z)
			m.Yaw = Moves.yawOf(Vector3.new(side, 0, 0))
			b:vanish(false)
			b:own("Breach", 1)
		end
		b:warn(Pose.Slash, warn)
		warnDeck(b, side, z, rules.Width, warn)
		local from = m.Position
		b:wait(warn, function(_, passed)
			local t = math.min(passed / math.min(warn, 0.5), 1)
			m.Position = from:Lerp(Vector3.new(side * rules.Out, -4, z), t)
			return nil
		end)
		b:pose(Pose.Beat)
		deckStrip(b, side, z, rules.Width, rules.Blow)
		b:own("Slap", side, z)
		b:wait(0.24)
	end
	b:wait(0.5)
	dive(b)
	surface(b)
end

-- Lo mismo que Fight:lob, pero a un punto de la cubierta: el aviso va con el barco.
local function lobDeck(
	b: Fight,
	from: Vector3,
	spot: Vector3,
	flight: number,
	radius: number,
	blow: Fight.Blow,
	kind: string
)
	b:event("Lob", from, spot, flight, radius, false, true, kind)
	b:later(flight, function()
		local boat = Boat.Root
		if boat then
			b:touch(boat.CFrame:PointToWorldSpace(spot), radius, blow)
		end
	end)
end

local JUNK = { "Anchor", "Barrel", "Crate" }
local function spit(b: Fight)
	local rules = RULES.Spit
	local m = b.Boss
	-- Se le cruza por delante
	b:pose(Pose.Move)
	local lean = (math.random() - 0.5) * 1.3
	b:wait(1.8, function(dt)
		local ahead = CFrame.fromAxisAngle(UP, lean):VectorToWorldSpace(bow())
		return swim(b, inside(middle() + ahead * rules.Reach), 120, RULES.Swim.Depth, dt) < 24
	end)
	local volleys = rules.Volleys[b.Chapter]
	for volley = 1, volleys do
		b:warn(Pose.Gape, rules.Warn)
		b.Open = true
		b:wait(rules.Warn, function(dt)
			Moves.face(m, middle() - flat(m.Position), dt, 4)
			return nil
		end)
		if volley == 1 then
			b:say("Escupe")
		end
		b:pose(Pose.Throw)
		b:own("Spit")
		local mouth = m.Position + look(b) * 46 + UP * 8
		local count = rules.Count[b.Chapter]
		local solo = alone(b)
		for index = 1, count do
			local helm = b.Present[1] -- a media andanada puede caer
			local flight = rules.Flight + math.random() * 0.4
			local kind = JUNK[math.random(#JUNK)]
			if volley == volleys and index == count then
				local victim = b:pick()
				local spot = if victim and victim.OnBoat then meet(victim, flight + 0.3) else course(flight + 0.3)
				b:lob(mouth, spot + LEVEL, flight + 0.3, rules.House.Radius, rules.House.Blow, "House")
			elseif solo and helm and index % 3 == 1 then
				-- Al timón, que tiene cómo librarse: freno, gas o viraje
				b:lob(mouth, meet(helm, flight) + LEVEL, flight, rules.Radius, rules.Blow, kind)
			elseif index % 2 == 0 and not solo then
				local victim = b:pick()
				if victim then
					local near = onDeck(victim) + Vector3.new(math.random(-7, 7), 0, math.random(-9, 9))
					local spot = Vector3.new(math.clamp(near.X, -18, 18), DECK, math.clamp(near.Z, -52, 58))
					lobDeck(b, mouth, spot, flight, rules.Radius, rules.Blow, kind)
				end
			else
				-- A lo largo del barco, contando con lo que va a avanzar
				local along = bow() * math.random(-58, 58) + bow():Cross(UP) * math.random(-22, 22)
				b:lob(mouth, course(flight) + along + LEVEL, flight, rules.Radius, rules.Blow, kind)
			end
			b:wait(0.1)
		end
		b.Open = false
		b:wait(rules.Every)
	end
end

-- Una ola: `gap` = dónde queda el centro del hueco, a un lado o a otro del rumbo.
local function roll(b: Fight, from: Vector3, way: Vector3, gap: number)
	local rules = RULES.Swell
	local speed = rules.Speed[b.Chapter]
	local side = way:Cross(UP)
	b:own("Swell", from, way, rules.Length, rules.Width, gap, rules.Gap, speed)
	local function catches(point: Vector3): boolean
		local aside = (point - from):Dot(side)
		return math.abs(aside) < rules.Width / 2 and math.abs(aside - gap) > rules.Gap / 2
	end
	b:also(function()
		-- Le pasa por encima a quien antes la tenía delante y ahora detrás: el barco también corre hacia ella.
		local ahead: { [Player]: number } = {}
		local boatAhead = math.huge
		b:wait(rules.Length / speed, function(_, passed)
			local front = speed * passed
			for _, target in b.Targets do
				local left = (target.Position - from):Dot(way) - front
				local before = ahead[target.Player]
				ahead[target.Player] = left
				local crossed = before ~= nil and before > 0 and left <= 0
				if crossed and target.Position.Y - 3 < rules.Blow.Tall and catches(target.Position) then
					b:hurt(target, rules.Blow, target.Position - way * 6, way)
				end
			end
			local left = (middle() - from):Dot(way) - front
			if boatAhead > 0 and left <= 0 and catches(middle()) then
				Boat.shove(way * rules.Shove)
			end
			boatAhead = left
			return nil
		end)
	end)
end

local function swell(b: Fight)
	local rules = RULES.Swell
	for wave = 1, rules.Count[b.Chapter] do
		dive(b)
		if wave == 1 then
			b:tip("A giant wave! Go through the gap!")
		end
		-- Se asoma lejos, por la proa y de espaldas: la ola la levanta de un coletazo
		local way = CFrame.fromAxisAngle(UP, (math.random() - 0.5) * 1.2):VectorToWorldSpace(bow())
		local from = course(rules.Warn) + way * rules.Run
		appear(b, from + way * 70, -12, way)
		b:own("Breach", 1)
		b:warn(Pose.Slash, rules.Warn)
		b:wait(rules.Warn)
		b:pose(Pose.Beat)
		b:own("Slap", 0, 0)
		roll(b, from, -way, (math.random() * 2 - 1) * rules.Drift)
		b:wait(rules.Every)
	end
	dive(b)
	surface(b)
end

local function ram(b: Fight)
	local rules = RULES.Ram
	local m = b.Boss
	for pass = 1, rules.Count[b.Chapter] do
		dive(b)
		if not b.Data.Taught then
			b.Data.Taught = true
			b:tip("Make him crash into a rock!")
		end
		local warn = rules.Warn[b.Chapter]
		local spot = course(warn + rules.Run / rules.Speed)
		local angle = math.random() * TAU
		local start = inside(spot + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rules.Run)
		if (start - spot).Magnitude < rules.Run * 0.7 then
			start = spot + unit(HOME - spot) * rules.Run
		end
		local way = unit(spot - start)
		appear(b, start, -30, way)
		b:own("Breach", 1)
		b:warn(Pose.Charge, warn)
		b:event("Line", m.Id, start + LEVEL, way, rules.Length, rules.Width, warn, false)
		b:wait(warn, function(dt)
			m.Position += UP * math.min(40 * dt, RULES.Swim.Depth - m.Position.Y)
			return nil
		end)
		b:pose(Pose.Attack)
		b:event("Strike", m.Id)
		b:own("Charge", rules.Length / rules.Speed)
		local struck: { [Player]: boolean } = {}
		local rammed, crashed = false, 0
		b:wait(rules.Length / rules.Speed, function(dt)
			m.Position += way * rules.Speed * dt
			local nose = flat(m.Position) + way * 34
			b:touch(nose, rules.Width / 2 + 3, rules.Blow, struck, way)
			if not rammed and Boat.hullDistance(nose) < 14 then
				rammed = true
				Boat.shove(way * rules.Shove)
				b:own("Chomp")
			end
			for index = 1, FANGS.Count do
				if standing(b, index) and (fangSpot(index) - nose).Magnitude < FANGS.Radius + 12 then
					crashed = index
					return true
				end
			end
			return nil
		end)
		if crashed > 0 then
			breakFang(b, crashed)
			b:event("Quake", m.Position, 1)
			b:say("Golpe")
			b.Soft, b.Open = rules.Soft, true
			b:pose(Pose.Stun)
			b:event("Exposed", m.Id, rules.Crash)
			b:wait(rules.Crash)
			b.Soft, b.Open = 1, false
			break
		elseif pass < rules.Count[b.Chapter] then
			b:wait(0.2)
		end
	end
	prowl(b, 0.6)
end

local function whirl(b: Fight)
	local rules = RULES.Whirl
	local m = b.Boss
	dive(b)
	local inward = unit(HOME - middle())
	local center = inside(middle() + inward * rules.Away, 110)
	b:tip("A whirlpool! Steer outwards!")
	b:own("Whirl", center, rules.Reach, rules.Warn, rules.Seconds)
	local function churn(strength: number)
		Boat.whirl(center, rules.Reach, rules.Pull * strength, rules.Spin * strength)
	end
	b:wait(rules.Warn, function(_, passed)
		churn(0.5 * passed / rules.Warn)
		return nil
	end)
	appear(b, center, rules.Depth - 40, inward)
	b:pose(Pose.Spin)
	b:event("Roar", m.Id)
	b.Soft, b.Open = rules.Soft, true
	b:event("Exposed", m.Id, rules.Seconds)
	local next: { [Player]: number } = {}
	local thrown = 0
	b:wait(rules.Seconds, function(dt, passed)
		m.Position += UP * math.min(70 * dt, rules.Depth - m.Position.Y)
		m.Yaw += dt * 0.7
		-- Afloja al final: que quien haya aguantado, salga
		churn(math.min(0.5 + passed / 2.5, 1, (rules.Seconds - passed) / 1.5))
		for _, target in b.Targets do
			local near = flat(target.Position - center).Magnitude < rules.Mouth
			if near and passed >= (next[target.Player] or 0) then
				next[target.Player] = passed + rules.Every
				b:hurt(target, rules.Blow, center)
			end
		end
		local away = middle() - center
		if away.Magnitude < rules.Mouth + 26 and passed > thrown then
			-- Se le atraganta el barco y lo escupe
			thrown = passed + 2.4
			b:own("Chomp")
			b:event("Quake", center, 1)
			Boat.shove(unit(away) * rules.Shove)
		end
		return nil
	end)
	Boat.whirl()
	b.Open, b.Soft = false, 1
	dive(b)
	surface(b)
end

-- A cuánto del principio está la luz. Lo mismo calcula su dibujo (client/View/Bosses/Tragamares).
local function swept(passed: number, flip: number): number
	local hold = RULES.Beam.Hold
	if passed < flip then
		return passed
	end
	return flip - math.max(passed - flip - hold, 0)
end

local function beam(b: Fight)
	local rules = RULES.Beam
	local m = b.Boss
	b:pose(Pose.Move)
	-- Sin colmillos ni barco encima
	b:wait(1.4, function(dt)
		local away = flat(m.Position) - middle()
		return swim(b, inside(middle() + unit(away) * 140), 90, RULES.Swim.Depth, dt) < 8
	end)
	local eye = flat(m.Position)
	local offset = middle() - eye
	local sign = if math.random() < 0.5 then -1 else 1
	local start = math.atan2(offset.Z, offset.X) - sign * rules.Lead
	local flip = rules.Seconds * (0.42 + math.random() * 0.16)
	b:say("Luz")
	b:tip("The light burns! Stay ahead of it!")
	b:warn(Pose.Cast, rules.Warn)
	b:own("Beam", eye, start, sign * rules.Turn, flip)
	local function aim(passed: number): Vector3
		local angle = start + sign * rules.Turn * swept(passed, flip)
		return Vector3.new(math.cos(angle), 0, math.sin(angle))
	end
	b:wait(rules.Warn, function(dt)
		Moves.face(m, aim(0), dt, 5)
		return nil
	end)
	b.Soft, b.Open = rules.Soft, true
	local next: { [Player]: number } = {}
	b:wait(rules.Seconds, function(_, passed)
		local way = aim(passed)
		m.Yaw = Moves.yawOf(way)
		for _, target in b.Targets do
			local plane = flat(target.Position) - eye
			local along = plane:Dot(way)
			local lit = along > 0 and along < rules.Length and (plane - way * along).Magnitude < rules.Width / 2 + 1
			if lit and passed >= (next[target.Player] or 0) and not shaded(b, eye, target.Position) then
				next[target.Player] = passed + rules.Every
				b:hurt(target, rules.Blow, eye)
			end
		end
		return nil
	end)
	b.Soft, b.Open = 1, false
end

-- Piojitos a bordo: saltan de su boca a la cubierta y se suben a los cañones (think.Louse).
local function lice(b: Fight)
	local rules = RULES.Lice
	local room = rules.Most + #b.Present - #b:minions("piojito")
	local mouth = b.Boss.Position + look(b) * 46 + UP * 6
	for index = 1, b:many(rules.Count[b.Chapter], rules.Each, room) do
		local spot = Vector3.new(math.random(-16, 16), DECK, -44 + index * 11)
		b:event("Lob", mouth, spot, 1.3, 5, false, true, "Louse")
		b:later(1.3, function()
			b:summon("piojito", spot, { OnBoat = true, State = "Chase" })
		end)
	end
	b:later(2.6, function()
		b:tip("Lice on the cannons! They're jamming them!")
	end)
end

-- Sus secuaces: lo que llevaba en la panza, tosido sobre la cubierta. Cuántos faltan para los que tocan en este tramo.
local function lacking(b: Fight): number
	local rules = RULES.Spill
	local few = rules.Alone[b.Chapter]
	if few == 0 then
		return 0
	end
	local aboard = 0
	for _, kind in rules.Kinds do
		aboard += #b:minions(kind.Species)
	end
	return b:many(few, rules.Each, rules.Most) - aboard
end

-- Un hueco de la cubierta, lejos de la gente y de los que ya caen: que a nadie le aterrice uno encima.
local ROOM = 26
local function landing(b: Fight, taken: { Vector3 }): Vector3
	local best, room = Vector3.new(0, DECK, 0), -1
	for _ = 1, 12 do
		local spot = Moves.clampToDeck(Vector3.new(math.random(-15, 15), DECK, math.random(-48, 46)))
		local near = math.huge
		for _, target in b.Present do
			near = math.min(near, flat(onDeck(target) - spot).Magnitude)
		end
		for _, other in taken do
			near = math.min(near, flat(other - spot).Magnitude * 2) -- entre ellos, la mitad de sitio
		end
		if near > room then
			best, room = spot, near
		end
		if room > ROOM then
			break
		end
	end
	return best
end

-- Para toser abre la boca: es un buen momento para darle en la garganta.
local function cough(b: Fight)
	local rules = RULES.Spill
	local m = b.Boss
	b.Data.Spill = os.clock() + rules.Every
	b:warn(Pose.Gape, rules.Warn)
	b.Open = true
	b:wait(rules.Warn, function(dt)
		Moves.face(m, middle() - flat(m.Position), dt, 4)
		return nil
	end)
	b:say("Escupe")
	b:pose(Pose.Throw)
	b:own("Spit")
	local mouth = m.Position + look(b) * 46 + UP * 8
	local taken: { Vector3 } = {}
	for index = 1, lacking(b) do
		local kind = rules.Kinds[index % #rules.Kinds + 1]
		local spot = landing(b, taken)
		table.insert(taken, spot)
		local flight = rules.Flight + index * 0.08
		b:event("Lob", mouth, spot, flight, 5, false, true, kind.Thrown)
		b:later(flight, function()
			local minion = b:summon(kind.Species, spot, {
				OnBoat = true,
				State = "Chase",
				Scale = kind.Scale,
				Health = kind.Health,
				Damage = kind.Damage,
				Worth = 0,
			})
			if minion then
				b:enlist(minion)
			end
		end)
	end
	if not b.Data.Spilled then
		b.Data.Spilled = true
		b:later(rules.Flight + 0.6, function()
			b:tip("He's coughing up the Flotsam! Clear the deck!")
		end)
	end
	b:wait(0.9)
	b.Open = false
end

-- La tormenta: va por su cuenta, mientras él hace lo suyo.
local function storm(b: Fight)
	local rules = RULES.Storm
	b:also(function()
		while true do
			b:wait(rules.Every * (0.8 + math.random() * 0.4))
			for index, target in b:crowd(b:share(rules.Most)) do
				b:later((index - 1) * 0.4, function()
					local onFoot = target.OnBoat and not target.Helm
					-- A quien va a pie, en su sitio de la cubierta; a quien conduce, donde lo va a llevar el barco
					local spot = meet(target, rules.Warn) + LEVEL
					if onFoot then
						spot = flat(onDeck(target)) + UP * (DECK + 0.1)
					elseif not target.OnBoat then
						spot = flat(target.Position) + LEVEL
					end
					b:event("Circle", spot, rules.Radius, rules.Warn, onFoot)
					b:own("Bolt", spot, rules.Radius, rules.Warn, onFoot)
					b:wait(rules.Warn)
					local boat = Boat.Root
					local foot = if onFoot and boat then boat.CFrame:PointToWorldSpace(spot) else spot
					b:touch(foot, rules.Radius, rules.Blow)
				end)
			end
		end
	end)
end

local MOVES: { [string]: (Fight) -> () } = {
	Leap = leap,
	Bite = bite,
	Tail = tail,
	Spit = spit,
	Swell = swell,
	Ram = ram,
	Whirl = whirl,
	Beam = beam,
}

local function fight(b: Fight)
	local tug = if b.Chapter > 1 then RULES.Tug else 0
	prowl(b, RULES.Breath[b.Chapter] - tug)
	if os.clock() >= b.Data.Spill and lacking(b) > 0 then
		cough(b)
		prowl(b, 0.8)
	end
	if tug > 0 then
		b:own("Tug")
		prowl(b, tug)
	end
	local move = b:draw(RULES.Program[b.Chapter])
	if move == "Tail" and alone(b) then
		move = "Leap" -- a quien va solo, lo que se esquiva con el timón
	end
	MOVES[move](b)
end

local function fury(b: Fight)
	local m = b.Boss
	b:pose(Pose.Roar)
	b:event("Roar", m.Id)
	b:own("Fury", b.Chapter)
	b:say("Hilo")
	b.Data.Spill = 0 -- los suyos, en cuanto pueda
	b:wait(1.5, function(dt)
		Moves.face(m, middle() - flat(m.Position), dt, 4)
		m.Position += UP * math.clamp(4 - m.Position.Y, -30 * dt, 30 * dt)
		return nil
	end)
	lice(b)
end

-- Suelta lo que tenga agarrado.
local function calm()
	Boat.drag()
	Boat.whirl()
end

return {
	Shy = true,
	Open = true,
	Forget = 14, -- lo que tarda en reaparecer quien va solo, y un poco más
	Chapters = {
		{ Until = 0.66, Play = fight },
		{
			Until = 0.33,
			Enter = function(b: Fight)
				fury(b)
				whirl(b)
			end,
			Play = fight,
		},
		{
			Until = 0,
			Enter = function(b: Fight)
				b.Boss.Memory.Theme = RULES.MusicEnd
				fury(b)
				b:tip("The storm! Watch out for the lightning!")
				storm(b)
				beam(b)
			end,
			Play = fight,
		},
	},
	Ready = function(b: Fight)
		local m = b.Boss
		m.OnBoat = false
		m.Memory.Theme = nil
		m.Position = HOME - UP * 60 -- duerme en el fondo
		b:vanish(true)
		b.Data.Turn = 1
		b.Data.Spill, b.Data.Spilled = 0, false
		restoreFangs(b)
	end,
	Intro = function(b: Fight)
		local m = b.Boss
		-- Pasa por debajo, de popa a proa
		b:vanish(true)
		b:own("Glide", 3)
		b:wait(2.6)
		-- y salta por encima del barco, rugiendo
		local spot = course(1.4) + bow() * 20
		local way = bow():Cross(UP)
		b:event("Roar", m.Id)
		fly(b, spot - way * 190, spot + way * 190, 2.8, 150)
		b:own("Crash", flat(m.Position), 40)
		dive(b)
		b:wait(0.5)
		-- Se planta delante
		local front = inside(middle() + bow() * 175)
		appear(b, front, -34, middle() - front)
		b:own("Breach", 2)
		b:pose(Pose.Roar)
		b:wait(0.6, function(dt)
			m.Position += UP * math.min(76 * dt, 6 - m.Position.Y)
			return nil
		end)
		b:title()
		b:event("Roar", m.Id)
		b:say("Hambre")
		b:wait(1.9)
	end,
	-- Al cambiar de tramo: del barco o del aire, al agua.
	Land = function(b: Fight)
		local m = b.Boss
		calm()
		leave(b)
		local from = m.Position
		if from.Y > 6 then
			b:wait(0.5, function(_, passed)
				m.Position =
					Vector3.new(from.X, from.Y + (RULES.Swim.Depth - from.Y) * math.min(passed / 0.5, 1) ^ 2, from.Z)
				return nil
			end)
			b:own("Crash", flat(from), 36)
		end
	end,
	Guard = function(_b: Fight, info: Types.DamageInfo): number
		return if info.Kind == "Turret" then RULES.Turret else 1
	end,
	Ended = calm,
} :: Fight.Plan
