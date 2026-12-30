--!strict
-- Night Watch: un faro entero, con su roca, flota detrás del hombro y hace la guardia. Sus dos haces barren el suelo y, al pasar,
-- descubren lo que ronda de noche: una ballena, un galeón y un banco de peces, que se quedan brillando un momento. Debajo, una
-- rosa de los vientos que siempre señala al norte. Quieto, el faro se pone detrás de la cabeza y abre todos sus rayos.
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local Glow = require(script.Parent.Parent.Glow)
local Kit = require(script.Parent.Kit)

type Draft = Kit.Draft
type Stage = Kit.Stage

local rgb = Color3.fromRGB
local A, UP, TAU = CFrame.Angles, Vector3.yAxis, math.pi * 2
local sin, cos = math.sin, math.cos

local AMBER, HONEY = rgb(255, 146, 46), rgb(255, 206, 120)
local SHADE, BRIGHT = rgb(136, 80, 26), rgb(186, 124, 60) -- el Neon sale mucho más claro que su color
local SCALE = 0.95
local REACH = 8 -- a qué distancia del faro tocan el suelo los haces
local ROUND = 4.9 -- por dónde rondan las siluetas
local RAYS = 9 -- los del momento de quieto

return function(draft: Draft): Kit.Step
	local lamp = Kit.piece(draft, "farolillo", SCALE)
	local rose = Kit.piece(draft, "rosa", 0.96)
	local cone = if draft.World then nil else Kit.piece(draft, "haz", 0.95)
	if cone then
		Kit.clear(draft, cone, 0.72)
	end
	local shades =
		{ Kit.piece(draft, "sombra1", 0.98), Kit.piece(draft, "sombra2", 1.15), Kit.piece(draft, "sombra3", 1.2) }
	local glows = { 0, 0, 0 }
	local haloes: { { Glow: Beam, At: number } } = {}
	for index = 1, 3 do
		local holder, at = Kit.anchor(draft)
		local lit = Kit.lively(draft, Glow.halo(holder, Vector3.zero, 5.6, AMBER, 0.5)) :: Beam
		haloes[index] = { Glow = lit, At = at }
	end

	-- La lámpara: su halo, su luz y los haces, que giran con ella
	local heart, heartAt = Kit.anchor(draft)
	local halo = Kit.lively(draft, Glow.halo(heart, Vector3.zero, 5.6, AMBER, 0.15)) :: Beam
	local light = Kit.light(draft, heart, AMBER, 20, 1.7)
	local eye, eyeAt = Kit.anchor(draft)
	local rays: { Beam } = {}
	local pools: { { Glow: Beam, At: number } } = {}
	for index, side in { -1, 1 } do
		local from, to = Vector3.new(0, 0, side * 0.35), Vector3.new(0, -7.2, side * (REACH + 3.4))
		rays[index] = Kit.lively(draft, Glow.ray(eye, from, to, 1.1, 6, AMBER, 0.15))
		local holder, at = Kit.anchor(draft)
		local pool = Kit.lively(draft, Glow.disc(holder, CFrame.identity, 8.4, Glow.Soft, AMBER, 0.1)) :: Beam
		pool.Width0, pool.Width1 = 5.2, 5.2
		pools[index] = { Glow = pool, At = at }
	end

	-- El suelo: el resplandor de la rosa y un poco de bruma
	local floorPart, floorAt = Kit.anchor(draft)
	local shine = Kit.lively(draft, Glow.disc(floorPart, CFrame.identity, 13, Glow.Soft, AMBER, 0.2)) :: Beam
	local mist, mistAt = Kit.anchor(draft)
	local fog = Kit.lively(draft, Glow.disc(mist, CFrame.identity, 13, Glow.Cloud, rgb(190, 120, 70), 0.82)) :: Beam
	local marks = Kit.marks(draft, 6, Glow.Star, HONEY, 2.4)

	-- El momento: los rayos de detrás de la cabeza
	local burst, burstAt = Kit.anchor(draft)
	local crown: { Beam } = {}
	for index = 1, RAYS do
		local a = index / RAYS * TAU
		local way = Vector3.new(cos(a), sin(a), 0)
		local long = if index % 2 == 0 then 8 else 10.5
		crown[index] = Kit.lively(draft, Glow.ray(burst, way * 0.4, way * long, 0.6, 3.2, AMBER, 0.1))
	end

	local dustBox, dustAt = Kit.anchor(draft, Vector3.new(8, 0.4, 8))
	Kit.grains(draft, dustBox, {
		Texture = Glow.Soft,
		Color = HONEY,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, 0.3),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Clear = NumberSequence.new(0),
		Life = NumberRange.new(1.8, 3.2),
		Speed = NumberRange.new(0.8, 2.2),
		Rate = 11,
		Spread = 25,
	})

	local sweep, hurry = 0, 0
	local at: Vector3? = nil
	return function(s: Stage)
		local open = Kit.opening(s.Age)
		local moment, _, along = Kit.gesture(s.Rest, 11, 5.5)
		if s.First and s.Own and Kit.just(s, s.Age) then
			Audio.play("Interruptor", s.Feet, 0.7)
			Audio.play("Bocina", s.Feet, 0.22, 0.9)
		end
		-- Al atacar, da una vuelta de golpe
		hurry = if s.Struck < 0.3 then 1 else Kit.ease(hurry, 0, 3, s.Dt)
		sweep += s.Dt * (1.05 + hurry * 6)

		-- Va detrás del hombro, con un poco de pereza; en su momento, justo detrás de la cabeza de quien se mira
		local side = s.Turn * Vector3.new(-3, 0, 1.6) + UP * (3.7 + 2.3 * s.Grand)
		local behind = Kit.beyond(s) * 2.3 + UP * 6.2
		local goal = side:Lerp(behind, moment) * open + s.Drag * 0.9 + UP * (0.18 * sin(s.Now * 1.6))
		local from = at or goal
		at = from:Lerp(goal, 1 - math.exp(-6 * s.Dt))
		local spot = s.Feet + (at :: Vector3)
		local base = CFrame.new(spot)
			* A(s.Drag.Z * 0.16 + 0.05 * sin(s.Now * 1.1), 0, -s.Drag.X * 0.16)
			* s.Turn
			* A(0, 0.5, 0)
		local turning = CFrame.new(spot) * Kit.turn(sweep)
		Kit.put(draft, lamp, base, { Luz = base.Rotation:Inverse() * turning.Rotation })
		if cone then
			Kit.put(draft, cone, turning)
		end
		draft.Frames[eyeAt], draft.Frames[heartAt] = turning, CFrame.new(spot)

		-- Los haces y donde dan
		local near = Kit.near(s) * open
		local flare = 1 - moment * 0.75
		for index, ray in rays do
			Glow.lit(ray, open * flare)
			local pool = pools[index]
			local hit = turning * Vector3.new(0, 0, (if index == 1 then -1 else 1) * REACH)
			local floor = Kit.ground(s, hit, 0.12)
			local way = floor:VectorToObjectSpace(turning.LookVector)
			draft.Frames[pool.At] = floor * CFrame.lookAlong(Vector3.zero, Vector3.new(way.Z, 0, -way.X))
			Glow.lit(pool.Glow, near * flare)
		end
		Glow.lit(halo, open * (0.85 + 0.15 * sin(s.Now * 9) * sin(s.Now * 3.1)) + moment * 0.15)
		light.Brightness = 1.7 + moment * 1.4 + hurry * 0.8

		-- Lo que ronda alrededor: solo se ve cuando le da la luz, y tarda un poco en apagarse
		local calm = 0.3 + 0.7 * s.Grand
		for index, shade in shades do
			local angle = index / 3 * TAU - s.Now * 0.2
			local off = math.abs((sweep + angle + math.pi / 2) % math.pi - math.pi / 2)
			local seen = math.clamp(1.3 - off / 0.34, 0, 1)
			glows[index] = math.max(seen, glows[index] - s.Dt * 0.75, moment * 0.75)
			-- Por delante de quien lo lleva no se ven: taparían
			local beyond = Kit.beyond(s)
			local ahead = -(beyond.X * cos(angle) + beyond.Z * sin(angle))
			local clear = 1 - Kit.smooth((ahead - 0.15) / 0.45)
			local shown = if draft.World then glows[index] * calm * open * clear else 0.85
			local place = s.Feet
				+ s.Drag * 0.6
				+ Vector3.new(
					cos(angle) * ROUND,
					1.9 + index * 0.45 + 0.25 * sin(s.Now * 1.2 + index * 2),
					sin(angle) * ROUND
				)
			local swim = CFrame.lookAlong(place, Vector3.new(sin(angle), 0, -cos(angle)))
				* A(0.1 * sin(s.Now * 1.4 + index), 0.12 * sin(s.Now * 2 + index), 0)
			if shown > 0.03 then
				Kit.put(draft, shade, swim)
				Kit.clear(draft, shade, 1 - 0.85 * shown)
				local tint = SHADE:Lerp(BRIGHT, shown * shown)
				for part = 1, shade.Count do
					Kit.paint(draft.Parts[shade.From + part], tint)
				end
				draft.Frames[haloes[index].At] = CFrame.new(place)
			else
				Kit.hide(draft, shade)
			end
			Glow.lit(haloes[index].Glow, shown * 0.55)
		end

		-- El suelo. La rosa no gira: señala al norte
		local floor = Kit.ground(s, s.Feet + s.Drag * 0.3, 0.09)
		local breath = 0.75 + 0.25 * sin(s.Now * 1.3)
		local grown = Kit.smooth(s.Age / 0.6)
		if near * grown > 0.05 then
			Kit.put(draft, rose, floor)
			Kit.clear(draft, rose, 1 - near * grown * (0.42 + 0.2 * breath + 0.25 * moment + 0.2 * hurry))
		else
			Kit.hide(draft, rose)
		end
		draft.Frames[floorAt] = floor
		draft.Frames[mistAt] = floor * CFrame.new(0, 0.12, 0) * Kit.turn(s.Now * 0.13)
		draft.Frames[dustAt] = floor * CFrame.new(0, 0.3, 0)
		Glow.lit(shine, near * breath)
		Glow.lit(fog, near)
		marks(s, 3.4, 1.5)

		-- Todos los rayos
		if moment > 0 then
			local face = CFrame.lookAt(spot, Vector3.new(s.Eye.X, spot.Y, s.Eye.Z))
			draft.Frames[burstAt] = face * A(0, 0, along * 1.3)
		end
		for index, ray in crown do
			Glow.lit(ray, moment * (0.75 + 0.25 * sin(s.Now * 2.2 + index * 1.7)))
		end
	end
end
