--!strict
-- Pocket Storm: un huracán de andar por casa. Una corona de nubes gira a la altura de las rodillas, con chispas que la recorren,
-- lluvia sobre los zapatos y rayos de verdad; encima flota su nubarrón, y entre los dos el viento hace un embudo. Quieto un rato,
-- el nubarrón se va detrás y descarga tres relámpagos: en cada uno se ve, más cerca que en el anterior, la sombra de lo que
-- ronda ahí dentro. Al atacar, salta un rayo a la mano; con el dash, deja uno detrás.
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Parent.Controllers.Input)
local Glow = require(script.Parent.Parent.Glow)
local Kit = require(script.Parent.Kit)

type Draft = Kit.Draft
type Stage = Kit.Stage
type Gust = { At: number, Beams: { Beam }, Up: number, Speed: number, Tall: boolean }

local rgb = Color3.fromRGB
local A, UP, TAU = CFrame.Angles, Vector3.yAxis, math.pi * 2
local sin, cos = math.sin, math.cos

local BLUE, WHITE = rgb(70, 140, 255), rgb(200, 226, 255)
local BOLT = rgb(120, 160, 214) -- el Neon sale mucho más claro que su color
local MIST = rgb(58, 74, 142)
local LOW, HIGH = 0.8, 8.1
-- El embudo: a qué altura va cada racha y a cuánto queda. Las altas solo salen cuando el nubarrón está arriba
local GUSTS = { { 0.4, 3.7 }, { 1.3, 4.2 }, { 2.7, 3.5 }, { 4.2, 3.2 }, { 5.8, 3.5 } }

-- Su momento: cuándo cae cada relámpago (en partes de lo que dura) y dónde está la sombra en cada uno (lejos, altura)
local EVERY, LASTS = 11, 5
local FLASHES = { 0.18, 0.44, 0.7 }
local PROWL = { { 8.6, 5.4 }, { 6.6, 6 }, { 4.6, 6.6 } }
local GLIMPSE = 0.85 -- segundos que se le ve

local function around(angle: number, reach: number): Vector3
	return Vector3.new(cos(angle) * reach, 0, sin(angle) * reach)
end

return function(draft: Draft): Kit.Step
	local low, high = Kit.piece(draft, "nubes", 1.06), Kit.piece(draft, "nubes2", 1.12)
	local seal = Kit.piece(draft, "remolino", 1.08)
	local mark = Kit.piece(draft, "rayo", 1.3) -- en las fichas, donde no se dibujan rayos
	local beast = if draft.World then Kit.piece(draft, "bestia", 1.2) else nil

	-- Dentro de las nubes: la luz de los relámpagos
	local core, coreAt = Kit.anchor(draft)
	local light = Kit.light(draft, core, rgb(110, 160, 255), 22, 0.8)
	local flash = Kit.lively(draft, Glow.halo(core, Vector3.zero, 12, BLUE, 0.2)) :: Beam
	local top, topAt = Kit.anchor(draft)
	local spark = Kit.lively(draft, Glow.halo(top, Vector3.zero, 10, BLUE, 0.2)) :: Beam
	-- Y detrás de la sombra: un resplandor inmenso y otro casi blanco
	local sky, skyAt = Kit.anchor(draft)
	local glare = Kit.lively(draft, Glow.halo(sky, Vector3.zero, 27, rgb(60, 116, 255), 0)) :: Beam
	local blaze = Kit.lively(draft, Glow.halo(sky, Vector3.zero, 15, rgb(170, 204, 255), 0.1)) :: Beam

	local gusts: { Gust } = {}
	local layers: { Glow.Layer } = {
		{ Width = 0.42, Out = 0.05, Color = MIST, Clear = 0.35, Lit = 0.7, Texture = Glow.Cloud },
		{ Width = 0.05, Color = WHITE, Clear = 0.1 },
	}
	if not Input.isTouch() then -- cada capa son veinte haces: con el dedo, dos bastan
		table.insert(layers, 2, { Width = 0.16, Out = 0.015, Color = BLUE, Clear = 0.6 })
	end
	for index, gust in GUSTS do
		local holder, at = Kit.anchor(draft)
		local arcs: { Beam } = Glow.crescent(holder, gust[2], 3.3, layers).Beams
		for _, arc in arcs do
			Kit.lively(draft, arc)
		end
		gusts[index] = { At = at, Beams = arcs, Up = gust[1], Speed = 3.8 - index * 0.2, Tall = index > 2 }
	end

	-- La bruma que arrastran: gira con ellas y les quita el canto
	local function mist(size: number, rate: number, puff: number): number
		local box, at = Kit.anchor(draft, Vector3.new(size, 0.4, size))
		Kit.grains(draft, box, {
			Texture = Glow.Cloud,
			Color = MIST,
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, puff * 0.5),
				NumberSequenceKeypoint.new(0.4, puff),
				NumberSequenceKeypoint.new(1, puff * 1.3),
			}),
			Clear = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.25, 0.3),
				NumberSequenceKeypoint.new(0.7, 0.45),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Life = NumberRange.new(1.1, 1.7),
			Speed = NumberRange.new(0.2, 0.7),
			Rate = rate,
			Glow = 0.25,
			Locked = true,
			Ring = 0.78,
			Spin = 30,
		})
		return at
	end
	local lowMist, highMist = mist(6.6, 17, 2.2), mist(6, 9, 2.6)

	-- El suelo: mojado, con el resplandor y las gotas que caen
	local floorPart, floorAt = Kit.anchor(draft)
	local wet =
		Kit.lively(draft, Glow.disc(floorPart, CFrame.identity, 12.5, Glow.Soft, rgb(12, 16, 34), 0.05, true)) :: Beam
	local shine = Kit.lively(draft, Glow.disc(floorPart, CFrame.new(0, 0.03, 0), 15, Glow.Soft, BLUE, 0)) :: Beam
	local marks = Kit.marks(draft, 5, Glow.Ring, BLUE, 3)
	local rain, rainAt = Kit.anchor(draft, Vector3.new(6.4, 0.1, 6.4))
	Kit.grains(draft, rain, {
		Texture = Glow.Star,
		Color = rgb(170, 204, 240),
		Size = NumberSequence.new(0.24),
		Squash = NumberSequence.new(2.8),
		Clear = NumberSequence.new(0, 0.5),
		Lying = Enum.ParticleOrientation.VelocityParallel,
		Way = Enum.NormalId.Bottom,
		Life = NumberRange.new(0.1, 0.15),
		Speed = NumberRange.new(8, 9),
		Rate = 46,
		Glow = 0.6,
		Locked = true,
	})
	local puddle, puddleAt = Kit.anchor(draft, Vector3.new(7, 0.05, 7))
	Kit.grains(draft, puddle, {
		Texture = Glow.Ring,
		Color = rgb(150, 190, 235),
		Size = NumberSequence.new(0.1, 1.3),
		Clear = NumberSequence.new(0.2, 1),
		Lying = Enum.ParticleOrientation.VelocityPerpendicular,
		Life = NumberRange.new(0.3, 0.5),
		Speed = NumberRange.new(0.02, 0.03),
		Rate = 18,
		Glow = 0.6,
	})

	local spin, wait, tickle, lit = 0, 0.9, 0.4, 0
	local grown = if draft.World then 0 else 1
	local before, angle, shown = Vector3.zero, 0.5, 0
	local seen = 0 -- qué relámpago se está viendo
	return function(s: Stage)
		local open = Kit.opening(s.Age)
		local moment, _, along = Kit.gesture(s.Rest, EVERY, LASTS)
		if not draft.World then
			moment = 0
		end
		if s.First and s.Own and Kit.just(s, s.Age) then
			Audio.play("Trueno", s.Feet, 0.3, 1.25)
		end
		-- El nubarrón va siempre encima de la cabeza. Corriendo, el propio se encoge, para que se vea por dónde se va; peleando se
		-- guarda, y el de los demás se queda en la mitad
		local goal = if s.Own then (if s.Rest > 1 then 1 else 0.58) * (1 - s.Fight) else 1 - 0.5 * s.Fight
		grown = if draft.World then Kit.ease(grown, goal, 3.2, s.Dt) else 1
		spin -= s.Dt * (0.75 + s.Pace * 1.9 + grown * 0.3)

		local lag = s.Drag * (if s.Own then 0.25 else 0.5)
		local tilt = A(0.05 * sin(s.Now * 0.8) + s.Drag.Z * 0.12, 0, 0.05 * cos(s.Now * 0.7) - s.Drag.X * 0.12)
		local at = CFrame.new(s.Feet + lag + UP * ((LOW - 0.3 * (1 - s.Grand)) * open + 0.06 * sin(s.Now * 1.2))) * tilt
		local up = LOW + (HIGH - LOW) * Kit.smooth(grown * 1.75)
		local above = Vector3.new(0, up + 0.07 * sin(s.Now * 1.5 + 1), 0) + lag * 2.2
		-- En su momento se va detrás de quien lo lleva, a la altura de los hombros: de ahí asoma la sombra
		local beyond = Kit.beyond(s)
		above = above:Lerp(beyond * 4.4 + UP * 3.6, moment)
		local over = CFrame.new(s.Feet + above) * tilt
		Kit.put(draft, low, at * Kit.turn(spin))
		local shut = grown < 0.06
		if shut then
			Kit.hide(draft, high)
		else
			Kit.size(draft, high, grown)
			Kit.put(draft, high, over * Kit.turn(spin * 0.7 + 1))
		end
		draft.Frames[coreAt], draft.Frames[topAt] = at, over
		draft.Frames[lowMist] = at * Kit.turn(spin * 1.5)
		draft.Frames[highMist] = if shut then Kit.PARKED else over * Kit.turn(spin)
		draft.Frames[rainAt] = at * CFrame.new(0, -0.2, 0)
		for index, gust in gusts do
			local ride = CFrame.new(s.Feet + s.Drag * (0.4 + index * 0.18) + UP * gust.Up * open)
				* A(0.16 * sin(s.Now * 0.9 + index), 0, 0.16 * cos(s.Now * 0.8 + index * 2))
			draft.Frames[gust.At] = ride * Kit.turn(-s.Now * gust.Speed + index * 2)
			-- De lejos no se aprecia, y es la mitad de lo que cuesta dibujarla
			local windy = if not s.Fine
				then 0
				elseif gust.Tall then math.max(grown - 0.4, 0) / 0.6 * (1 - moment)
				else 0.65 + 0.35 * math.max(s.Pace, grown)
			for _, arc in gust.Beams do
				Glow.lit(arc, open * windy * (0.8 + 0.2 * sin(s.Now * 1.7 + index * 2)))
			end
		end

		-- Las chispas que recorren la corona
		tickle -= s.Dt
		if tickle <= 0 and s.Age > 0.5 then
			tickle = 0.1 + math.random() * 0.24
			local from = math.random() * TAU
			local to = from + 0.45 + math.random() * 0.5
			local reach = 2.9 + math.random() * 0.7
			local lift = UP * (0.35 + math.random() * 0.4)
			Kit.bolt(draft, s, at * (around(from, reach) + lift), at * (around(to, reach) + lift), BOLT, 0.12, 0.08)
			lit = math.max(lit, 0.22)
		end

		-- Los rayos: de la nube al suelo, cada poco, y más seguidos al correr
		wait -= s.Dt * (1 + s.Pace * 1.2)
		if wait <= 0 and s.Age > 0.5 and moment == 0 then
			local tall = grown > 0.45
			wait = (0.6 + math.random() * 1.2) * (1 - grown * 0.3)
			angle = math.random() * TAU
			lit, shown = 1, 0.24
			local reach = if tall then 2.8 + math.random() * 1.6 else 2.7 + math.random() * 1.3
			local from = (if tall then over else at).Position
				+ around(angle, reach * (if tall then 0.75 * grown else 0.9))
			local to = Kit.ground(s, s.Feet + s.Drag * 0.5 + around(angle + 0.12, reach), 0.05).Position
			Kit.bolt(draft, s, from, to, BOLT, 0.24, if tall then 0.34 else 0.22)
			Kit.bolt(draft, s, from, to + around(angle + 1.2, 1), BOLT, 0.14, 0.1)
			Kit.ring(draft, s, to, 0.2, if tall then 2.4 else 1.5, BOLT, 0.3, 0.3)
			Kit.burst(draft, s, "Spark", to, if tall then 5 else 3, WHITE, if tall then 1 else 0.6)
		end
		if Kit.just(s, s.Struck) then
			local hand = s.Feet + s.Turn * Vector3.new(1.3, 3, -1)
			Kit.bolt(draft, s, at.Position + s.Turn * Vector3.new(1.9, 0.2, -1.6), hand, BOLT, 0.18, 0.16)
			lit = 1
		end
		if Kit.just(s, s.Dashed) then
			lit = 1
		elseif s.Dashed < 0.24 and (s.Feet - before).Magnitude < 12 and s.Dt > 0 then
			Kit.bolt(draft, s, before + UP * 1.1, s.Feet + UP * 1.1, BOLT, 0.3, 0.2)
		end
		if Kit.just(s, s.Landed) then
			lit = 1
			for index = 1, 5 do
				local out = around(index / 5 * TAU + spin, 4.4)
				Kit.bolt(draft, s, s.Feet + UP * 0.6, Kit.ground(s, s.Feet + out, 0.1).Position, BOLT, 0.22, 0.15)
			end
		end
		before = s.Feet

		-- Los tres relámpagos de su momento, y lo que enseñan
		local glimpse, linger, number = 0, 0, 0
		if beast and moment > 0 then
			for index, when in FLASHES do
				local since = (along - when) * LASTS
				if since >= 0 and since < GLIMPSE + 0.6 then
					number = index
					-- Un parpadeo y luego se apaga despacio; el ojo tarda un poco más
					glimpse = if since < 0.07
						then 1
						elseif since < 0.13 then 0.15
						else 1 - (since - 0.13) / (GLIMPSE - 0.13)
					glimpse = math.clamp(glimpse * 1.6, 0, 1)
					linger = math.clamp((GLIMPSE + 0.6 - since) / 0.5, 0, 1)
				end
			end
		end
		if beast then
			if number > 0 and linger > 0 then
				local far, tall = PROWL[number][1], PROWL[number][2]
				local place = s.Feet + beyond * far + UP * tall
				local eye = Vector3.new(s.Eye.X, place.Y, s.Eye.Z)
				local facing = CFrame.lookAt(place, if (eye - place).Magnitude > 1 then eye else place - beyond)
				-- En el último abre la boca
				local bite = if number == 3 then 0.12 + 0.5 * Kit.smooth((1 - glimpse) * 1.4) else 0.06 * number
				Kit.put(draft, beast, facing, { Quijada = Kit.around(beast, "Quijada", A(0, 0, bite)) })
				for index = beast.From + 1, beast.From + beast.Count do
					local part = draft.Parts[index]
					part.Transparency = 1 - (if part.Material == Enum.Material.Neon then linger else glimpse)
				end
				draft.Frames[skyAt] = CFrame.new(place + beyond * 1.6 + UP * 1.2)
			else
				Kit.hide(draft, beast)
			end
			Glow.lit(glare, glimpse * 0.95)
			Glow.lit(blaze, glimpse)
			if number ~= seen then
				seen = number
				if number > 0 then
					lit = 1.6
					for index = 1, 3 do
						local out = around(index / 3 * TAU + number + math.random() * 0.8, 3.6)
						local to = Kit.ground(s, s.Feet + out, 0.05).Position
						Kit.bolt(draft, s, over.Position + out * 0.5, to, BOLT, 0.26, 0.34)
						Kit.ring(draft, s, to, 0.2, 2.6, BOLT, 0.34, 0.35)
						Kit.burst(draft, s, "Spark", to, 4, WHITE, 1)
					end
					if s.Own then
						Audio.play("Trueno", s.Feet, 0.2 + number * 0.1, 1.2 - number * 0.12)
					end
				end
			end
		end

		-- El destello tiembla y se apaga
		lit = math.max(lit - s.Dt * 3.4, 0)
		shown -= s.Dt
		local pulse = math.min(lit, 1) * (0.7 + 0.3 * sin(s.Now * 60))
		local near = Kit.near(s) * Kit.smooth(s.Age / 0.6)
		light.Brightness = 0.35 + pulse * 3.8 + glimpse * 3
		Glow.lit(flash, open * (0.12 + pulse * 0.45))
		Glow.lit(spark, open * pulse * (0.15 + grown * 0.35) + grown * 0.12)
		local floor = Kit.ground(s, s.Feet + s.Drag * 0.4, 0.07)
		draft.Frames[floorAt] = floor
		draft.Frames[puddleAt] = floor * CFrame.new(0, 0.05, 0)
		Glow.lit(wet, near)
		Glow.lit(shine, near * (0.3 + pulse * 0.6 + moment * 0.15))
		if near > 0.1 then
			Kit.put(draft, seal, floor * CFrame.new(0, 0.05, 0) * Kit.turn(spin * 1.3))
			Kit.clear(draft, seal, 1 - near * (0.5 + 0.15 * sin(s.Now * 2) + pulse * 0.35))
		else
			Kit.hide(draft, seal)
		end
		marks(s, 3.2, 0.9)
		if draft.World then
			Kit.hide(draft, mark)
		else
			-- En la ficha, un rayo que baja del nubarrón y cambia de sitio
			angle = s.Now // 0.6 * 2.1 + 0.5
			Kit.put(draft, mark, over * CFrame.new(cos(angle) * 2.7, -0.6, sin(angle) * 2.7) * A(0, -angle, 0))
		end
	end
end
