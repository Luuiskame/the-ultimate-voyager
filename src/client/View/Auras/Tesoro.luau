--!strict
-- Treasure Tide: un cofre abierto flota detrás, y de él sale un río de monedas y joyas que da la vuelta a las piernas y vuelve a
-- caer dentro. Por el camino sube y rompe como una ola, siempre al otro lado de quien mira: le hace de telón a quien lo lleva y
-- nunca lo tapa. Quieto, el cofre lo lanza todo en surtidor: llueve, rebota y se lo vuelve a tragar.
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local Glow = require(script.Parent.Parent.Glow)
local Kit = require(script.Parent.Kit)

type Draft = Kit.Draft
type Stage = Kit.Stage
type Loot = {
	Piece: Kit.Piece,
	At: number,
	Lane: number,
	Lift: number,
	Spin: number,
	Way: Vector3,
	Late: number,
	Heap: boolean,
}

local rgb = Color3.fromRGB
local A, UP, TAU = CFrame.Angles, Vector3.yAxis, math.pi * 2
local sin, cos = math.sin, math.cos

local GOLD, PALE = rgb(255, 176, 40), rgb(255, 226, 140)
local HEAPS = 22 -- los puñados: hacen el río. Lo demás va suelto por encima
local LOOSE = { "moneda", "rubi", "moneda", "esmeralda", "moneda", "caliz", "moneda", "rubi", "moneda", "esmeralda" }
local CHEST = Vector3.new(-2.8, 0.25, 2.3) -- detrás del hombro izquierdo
local MOUTH = Vector3.new(0, 1.35, -0.3) -- la boca, desde el cofre
local LASTS = 4.6

local MOUTH_HIGH = 1.7 -- a qué altura sale del cofre y vuelve a él
local CREST = 5.4 -- lo que sube la ola

-- La ola, según lo lejos que se está de su cresta (en radianes): sube despacio y cae de golpe
local function surge(from: number): number
	if from < 0.25 then
		return Kit.smooth((from + 1.7) / 1.95)
	end
	return 1 - Kit.smooth((from - 0.25) / 0.85)
end

return function(draft: Draft): Kit.Step
	local chest = Kit.piece(draft, "cofre", 1.28)
	local seal = Kit.piece(draft, "doblon", 1)
	local list: { Loot } = {}
	local function add(name: string, scale: number, at: number, heap: boolean)
		local index = #list + 1
		local turn = index * 2.399 -- el ángulo de las pipas de girasol: reparte sin que se note el orden
		list[index] = {
			Piece = Kit.piece(draft, name, scale),
			At = at,
			Lane = if heap then sin(index * 5.3) * 0.3 else sin(index * 5.3) * 0.7,
			Lift = if heap then cos(index * 3.7) * 0.16 else 0.45 + cos(index * 3.7) * 0.25,
			Spin = 1.6 + sin(index * 1.9) * 1.1,
			Way = Vector3.new(cos(turn), 0, sin(turn)) * (1.6 + 2.2 * (index * 0.618 % 1)),
			Late = index * 0.382 % 1 * 1.2,
			Heap = heap,
		}
	end
	for index = 1, HEAPS do
		add(if index % 2 == 0 then "punado1" else "punado2", 0.98, index / HEAPS, true)
	end
	for index, name in LOOSE do
		add(name, if name == "moneda" then 1.2 else 1.35, (index + 0.4) / #LOOSE, false)
	end

	-- El oro que brilla dentro del cofre
	local glow, glowAt = Kit.anchor(draft)
	local halo = Kit.lively(draft, Glow.halo(glow, Vector3.zero, 6.4, GOLD, 0.1)) :: Beam
	local light = Kit.light(draft, glow, GOLD, 18, 1.6)
	local rays: { Beam } = {}
	for index, lean in { -0.75, -0.25, 0.3, 0.8 } do
		local way = Vector3.new(lean, 1, -0.25).Unit
		rays[index] =
			Kit.lively(draft, Glow.ray(glow, way * 0.1, way * (6.2 - math.abs(lean) * 1.6), 0.7, 2.6, GOLD, 0.1))
	end
	-- El polvo de oro que deja el río: dos cintas
	local wakes: { number } = {}
	local fade = ColorSequence.new(GOLD)
	for index = 1, 2 do
		local holder, at = Kit.anchor(draft)
		wakes[index] = at
		local wake = Kit.trail(draft, holder, Vector3.new(1.1, 0, 0), fade, 0.35, 1.3)
		wake.Texture, wake.TextureMode, wake.TextureLength = Glow.Soft, Enum.TextureMode.Stretch, 1
		wake.LightEmission = 1
		wake.FaceCamera = true
	end

	local floorPart, floorAt = Kit.anchor(draft)
	local shine =
		Kit.lively(draft, Glow.disc(floorPart, CFrame.identity, 13, Glow.Soft, rgb(255, 140, 24), 0.3)) :: Beam
	local marks = Kit.marks(draft, 6, Glow.Star, GOLD, 2.6)
	local glints, glintsAt = Kit.anchor(draft, Vector3.new(7.6, 0.1, 7.6))
	Kit.grains(draft, glints, {
		Texture = Glow.Star,
		Color = PALE,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 1.3),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Clear = NumberSequence.new(0),
		Life = NumberRange.new(0.4, 0.8),
		Speed = NumberRange.new(0.6, 4),
		Rate = 13,
		Spread = 12,
		Spin = 90,
		Locked = true, -- si se quedaran atrás, al correr pasarían pegadas a la cámara
	})

	local way, bounce, crest = 0, 0, Vector3.zAxis
	local start = math.atan2(CHEST.Z, CHEST.X)
	return function(s: Stage)
		local open = Kit.opening(s.Age)
		local moment, _, along = Kit.gesture(s.Rest, 11, LASTS)
		if s.First and s.Own and Kit.just(s, s.Age) then
			Audio.play("Cofre", s.Feet, 0.5)
		end
		way += s.Dt * (0.13 + s.Pace * 0.13)
		local base = CFrame.new(s.Feet) * s.Turn
		local jump = math.clamp(1 - s.Landed / 0.7, 0, 1)

		-- El cofre: flota, da un bote con cada puñado que le cae y se abre del todo para el surtidor
		bounce = Kit.ease(bounce, 0, 7, s.Dt)
		local shake = moment * 0.05 * sin(s.Now * 34)
		local home = CHEST + UP * (0.2 * sin(s.Now * 1.5) - bounce * 0.14 - 0.15 * (1 - s.Grand))
		local seat = base
			* CFrame.new(home * Vector3.new(open, 1, open) + s.Turn:VectorToObjectSpace(s.Drag * 1.1))
			* A(0.12 + 0.04 * sin(s.Now * 1.2), -0.55, 0.05 * cos(s.Now) + shake)
		local lid = (0.95 + 0.1 * sin(s.Now * 1.9) + bounce * 0.12 + moment * 0.5) * math.clamp(s.Age * 1.6 - 0.2, 0, 1)
		Kit.put(draft, chest, seat, { Tapa = Kit.around(chest, "Tapa", A(lid, 0, 0)) })
		local mouth = seat * MOUTH
		draft.Frames[glowAt] = CFrame.new(mouth) * seat.Rotation
		local flicker = 0.85 + 0.15 * sin(s.Now * 5) * sin(s.Now * 3.3)
		Glow.lit(halo, open * (flicker * 0.8 + moment * 0.2))
		light.Brightness = 1.6 * flicker + moment * 1.8
		for index, ray in rays do
			Glow.lit(ray, open * (0.45 + 0.25 * sin(s.Now * 1.6 + index * 2.1) + moment * 0.3))
		end

		-- Peleando no rompe: se queda a la altura de las rodillas. La propia, tampoco al correr
		local wave = if s.Own then math.max(s.Grand - 0.45, 0) / 0.55 else s.Grand
		crest = crest:Lerp(s.Turn:VectorToObjectSpace(Kit.beyond(s)), 1 - math.exp(-5 * s.Dt))
		local peak = math.atan2(crest.Z, crest.X)
		local function flow(t: number, lane: number, up: number): Vector3
			local angle = start + t * TAU
			local lift = surge((angle - peak + math.pi) % TAU - math.pi) * wave
			local high = 1 + 0.3 * sin(t * TAU * 2 - s.Now * 2) + lift * CREST
			local out = 3.3 - lift * 0.7
			-- Cerca del cofre, sale de su boca o cae en ella
			high += (MOUTH_HIGH - high) * (1 - Kit.smooth(math.min(t, 1 - t) / 0.1))
			local reach = (out + lane) * open
			local there = base * Vector3.new(cos(angle) * reach, (high + up) * open, sin(angle) * reach)
			return there + s.Drag * (0.5 + 0.6 * t)
		end
		for index, wake in wakes do
			local t = (way + index / 2) % 1
			local here, next_ = flow(t, 0, 0), flow((t + 0.01) % 1, 0, 0)
			local ahead = next_ - here
			draft.Frames[wake] = if ahead.Magnitude > 0.001 then CFrame.lookAlong(here, ahead) else CFrame.new(here)
		end

		-- Cada cosa va por su carril. En el surtidor sale del cofre, cae, rebota y vuelve al río
		local clock = along * LASTS
		local floorY = s.Floor.Y + 0.3
		for index, loot in list do
			local grown = math.clamp((s.Age - index * 0.025) / 0.5, 0, 1)
			local t = (way + loot.At) % 1
			local lift = loot.Lift + 0.1 * sin(s.Now * 2.3 + index)
			local at = flow(t, loot.Lane, lift)
			local ahead = flow((t + 0.012) % 1, loot.Lane, lift) - at
			at = mouth:Lerp(at, Kit.smooth(grown))
			-- Al caer al suelo, salta todo
			at += UP * jump * sin(jump * math.pi) * (0.9 + loot.Lift)
			local fly = clock - loot.Late
			if moment > 0 and fly > 0 then
				local up = 15 + sin(index * 4.1) * 3
				local fall = mouth + loot.Way * math.min(fly, 1.6) + UP * (up * fly - 13 * fly * fly)
				if fall.Y < floorY then
					-- Un bote pequeño, y se queda en el suelo
					local rest = fly - (up + math.sqrt(math.max(up * up + 52 * (mouth.Y - floorY), 0))) / 26
					fall = Vector3.new(fall.X, floorY + math.max(3 * rest - 10 * rest * rest, 0), fall.Z)
				end
				local weight = math.min(Kit.smooth(fly / 0.18), Kit.smooth((LASTS - clock - loot.Late * 0.4) / 0.7))
				at = at:Lerp(fall, weight)
			end
			local facing = if ahead.Magnitude > 0.001 then CFrame.lookAlong(at, ahead) else CFrame.new(at)
			Kit.put(
				draft,
				loot.Piece,
				if loot.Heap
					then facing * A(0.2 * sin(s.Now * 1.7 + index), 0, s.Now * 0.8 + index)
					else CFrame.new(at) * A(0, s.Now * loot.Spin + index, 0) * A(
						0.4 * sin(s.Now * 1.7 + index),
						0,
						0.3
					)
			)
			if t < s.Dt * 0.3 then
				bounce = 1
			end
		end
		if Kit.just(s, s.Struck) then
			Kit.burst(draft, s, "Spark", mouth + UP * 0.5, 8, PALE, 1)
		end
		if moment > 0 and Kit.just(s, clock) then
			Kit.burst(draft, s, "Spark", mouth + UP * 0.6, 16, PALE, 1.5)
			if s.Own then
				Audio.play("Moneda", mouth, 0.5, 0.8)
			end
		end

		local near = Kit.near(s) * Kit.smooth(s.Age / 0.6)
		local floor = Kit.ground(s, s.Feet + s.Drag * 0.4, 0.08)
		draft.Frames[floorAt] = floor
		draft.Frames[glintsAt] = floor * CFrame.new(0, 0.2, 0)
		Glow.lit(shine, near * (0.75 + 0.15 * sin(s.Now * 1.4) + moment * 0.1))
		if near > 0.1 then
			Kit.put(draft, seal, floor * CFrame.new(0, 0.03, 0) * Kit.turn(s.Now * 0.2))
			Kit.clear(draft, seal, 1 - near * (0.55 + 0.15 * sin(s.Now * 2.1) + moment * 0.2))
		else
			Kit.hide(draft, seal)
		end
		local step = marks(s, 3.2, 1.3)
		if step then
			Kit.burst(draft, s, "Spark", step.Position + UP * 0.3, 2, PALE, 0.5)
		end
	end
end
