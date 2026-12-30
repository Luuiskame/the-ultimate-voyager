--!strict
-- Black Flag: humo negro con el filo rojo. No sube como los demás: se queda atrás, ondeando como la bandera que era, y suelta
-- brasas. Quieto un rato, el humo se junta sobre la cabeza y dentro se abren dos ojos.
local Glow = require(script.Parent.Parent.Glow)
local Energia = require(script.Parent.Energia)
local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local key = NumberSequenceKeypoint.new
local EVERY, LASTS = 9, 3
local INK, RED = rgb(14, 8, 14), rgb(255, 20, 30)

return function(draft: Kit.Draft): Kit.Step
	local body = Energia.body(draft)
	local scale = draft.Scale
	local core =
		Energia.rim(draft, body, { Color = rgb(255, 0, 20), Wide = 7, Low = -1.7, High = 7.3, Power = 3.6, Lit = 0.35 })
	local shade = Energia.rim(draft, body, {
		Color = INK,
		Wide = 4.4,
		Low = -0.5,
		High = 6.3,
		Power = 1,
		Lit = 0,
		Clear = 0.1,
	})
	Energia.flame(draft, body, {
		Texture = Glow.Cloud,
		From = INK,
		To = rgb(46, 6, 12),
		Size = 1.8,
		Clear = 0.2,
		Rate = 26,
		Speed = 4,
		Lit = 0,
		Power = 1,
	})
	Energia.flame(draft, body, {
		Texture = Glow.Wisps,
		From = RED,
		To = rgb(255, 70, 20),
		Size = 1.9,
		Clear = 0.2,
		Rate = 9,
		Speed = 4.4,
		Lit = 0.6,
		Power = 1.8,
	})
	Energia.needles(draft, body, rgb(255, 60, 30), 0.3, 14, 9, 30)
	Energia.needles(draft, body, INK, 0.34, 16, 9, 30, true)
	Energia.veil(draft, body, rgb(255, 20, 30), 0.35, 6)

	-- La bandera: sale de la espalda y se queda donde estaba, así que al correr se estira
	local pole, poleAt = Kit.anchor(draft, Vector3.new(1.6, 2.4, 0.2))
	Energia.grains(draft, body, {
		Texture = Glow.Cloud,
		Color = INK,
		Size = NumberSequence.new({ key(0, 0.7), key(0.4, 1.5), key(1, 0.5) }),
		Clear = NumberSequence.new({ key(0, 1), key(0.15, 0.25), key(0.6, 0.55), key(1, 1) }),
		Way = Enum.NormalId.Back,
		Life = NumberRange.new(0.4, 0.7),
		Speed = NumberRange.new(1.4, 2.6),
		Spread = 14,
		Rate = 22,
		Glow = 0,
		Spin = 60,
		Push = Vector3.yAxis * 1.5,
	}, pole)

	local face, faceAt = Kit.anchor(draft)
	local eyes: { Beam } = {}
	for _, side in { -1, 1 } do
		-- Sesgados hacia el centro: miran mal
		local inner, outer = Vector3.new(side * 0.2, -0.1, 0), Vector3.new(side * 0.78, 0.2, 0)
		table.insert(eyes, Kit.lively(draft, Glow.streak(face, inner, outer, 0.42, RED)))
		table.insert(eyes, Kit.lively(draft, Glow.streak(face, inner, outer, 0.18, rgb(255, 190, 120))))
	end
	local hood = Kit.lively(draft, Glow.halo(face, Vector3.zero, 3.6, INK, 0.05, Glow.Cloud)) :: Beam
	hood.LightEmission, hood.Brightness, hood.ZOffset = 0, 1, -0.4 * scale

	return function(s)
		local feet = body.Pose(s)
		local wake = Kit.gesture(s.Rest, EVERY, LASTS)
		local level, clear = Energia.level(s)
		body.Flow(level + wake * 0.6, clear)
		local open = Kit.opening(s.Age) * (1 - clear)
		Glow.lit(core, open * (0.82 + 0.1 * math.sin(s.Now * 3.1)))
		Glow.lit(shade, open * 0.8)
		draft.Frames[poleAt] = feet * CFrame.new(0, 3.1, 0.5) * CFrame.Angles(0, math.sin(s.Now * 3) * 0.25, 0)
		-- Los ojos, siempre de cara a quien mira y por detrás de la cabeza
		local spot = s.Feet + Vector3.yAxis * (6.3 + 0.12 * math.sin(s.Now * 2)) + Kit.beyond(s) * 0.7
		local eye = Vector3.new(s.Eye.X, spot.Y, s.Eye.Z)
		if (eye - spot).Magnitude > 1 then
			draft.Frames[faceAt] = CFrame.lookAt(spot, eye)
		end
		local blink = if s.Now % 1.9 < 0.09 then 0 else 1
		Glow.lit(hood, open * wake * 0.85)
		for _, beam in eyes do
			Glow.lit(beam, open * math.clamp(wake * 2 - 1, 0, 1) * blink)
		end
	end
end
