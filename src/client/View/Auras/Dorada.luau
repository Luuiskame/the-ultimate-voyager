--!strict
-- Golden Hour: la luz de los diez últimos minutos de sol, que sigue a quien la lleva. Polvo de oro que sube despacio, dos hilos de
-- luz que dan vueltas al cuerpo y una aureola finísima detrás de la cabeza. Quieto un rato, detrás de la aureola sale el sol.
local Glow = require(script.Parent.Parent.Glow)
local Energia = require(script.Parent.Energia)
local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local EVERY, LASTS = 8, 3.2
local GOLD, PALE = rgb(255, 160, 20), rgb(255, 226, 150)
-- Los hilos: a qué altura van, cuánto se apartan, lo que se inclinan y a qué paso giran
local THREADS = { { 1.7, 1.95, 0.32, 2.1 }, { 3.2, 1.8, -0.38, -1.7 } }

return function(draft: Kit.Draft): Kit.Step
	local body = Energia.body(draft)
	local edge = Energia.rim(
		draft,
		body,
		{ Color = rgb(255, 90, 0), Wide = 7.6, Low = -1.8, High = 7.4, Power = 2.8, Lit = 0.3 }
	)
	local core = Energia.rim(
		draft,
		body,
		{ Color = rgb(255, 180, 20), Wide = 6, Low = -1.2, High = 6.8, Power = 2.3, Lit = 0.45 }
	)
	Energia.flame(draft, body, {
		Texture = Glow.Wisps,
		From = rgb(255, 170, 30),
		To = rgb(255, 220, 120),
		Size = 1.7,
		Clear = 0.4,
		Rate = 9,
		Speed = 3,
		Lit = 0.6,
		Power = 1.6,
	})
	Energia.motes(draft, body, Glow.Star, rgb(255, 206, 90), 0.42, 20)
	Energia.motes(draft, body, Glow.Soft, rgb(255, 190, 70), 0.13, 16)
	Energia.veil(draft, body, rgb(255, 170, 30), 0.55, 5)

	-- Detrás de la cabeza, siempre de cara a quien mira: la aureola y, a ratos, el sol
	local crown, crownAt = Kit.anchor(draft)
	local ring = Glow.crescent(crown, 1.45, 5.7, {
		{ Width = 0.14, Out = 0.035, Color = GOLD, Clear = 0.5 },
		{ Width = 0.04, Color = PALE, Clear = 0 },
	})
	for _, beam in ring.Beams do
		beam.Brightness = 2
		Kit.lively(draft, beam)
	end
	local sun = Kit.lively(draft, Glow.halo(crown, Vector3.zero, 6, GOLD, 0, Glow.Star)) :: Beam
	sun.ZOffset = -0.6 * draft.Scale

	local threads: { { At: number, Arc: Glow.Crescent } } = {}
	for index, thread in THREADS do
		local holder, at = Kit.anchor(draft)
		local arc = Glow.crescent(holder, thread[2], 3, {
			{ Width = 0.13, Out = 0.03, Color = GOLD, Clear = 0.45 },
			{ Width = 0.035, Color = PALE, Clear = 0 },
		})
		for _, beam in arc.Beams do
			beam.Brightness = 2
			Kit.lively(draft, beam)
		end
		threads[index] = { At = at, Arc = arc }
	end

	return function(s)
		local feet = body.Pose(s)
		local rise = Kit.gesture(s.Rest, EVERY, LASTS)
		local level, clear = Energia.level(s)
		body.Flow(level + rise * 0.7, clear)
		local open = Kit.opening(s.Age) * (1 - clear)
		local light = open * (0.72 + 0.06 * math.sin(s.Now * 1.4))
		Glow.lit(edge, light)
		Glow.lit(core, light)
		local spot = feet * Vector3.new(0, 4.95, 0) + Kit.beyond(s) * 0.9
		local eye = if (s.Eye - spot).Magnitude > 1 then s.Eye else spot + Vector3.zAxis
		draft.Frames[crownAt] = CFrame.lookAt(spot, eye) * CFrame.Angles(math.pi / 2, 0, 0) * Kit.turn(s.Now * 0.5)
		local halo = open * (0.75 + 0.25 * rise) * (0.35 + 0.65 * s.Grand)
		for _, beam in ring.Beams do
			Glow.lit(beam, halo)
		end
		Glow.lit(sun, open * rise * 0.6)
		for index, thread in threads do
			local how = THREADS[index]
			local bob = math.sin(s.Now * 0.9 + index * 2) * 0.35
			draft.Frames[thread.At] = CFrame.new(feet * Vector3.new(0, how[1] + bob, 0))
				* CFrame.Angles(how[3], 0, how[3] * 0.6)
				* Kit.turn(s.Now * how[4])
			for _, beam in thread.Arc.Beams do
				Glow.lit(beam, open)
			end
		end
	end
end
