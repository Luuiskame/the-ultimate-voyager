--!strict
-- Deep End: lo que hay donde ya no se hace pie. Un resplandor violeta pegado a la silueta, llamas que se afinan sobre la cabeza y
-- agujas claras y oscuras que salen hacia arriba. Quieto un rato, da una subida, como si respirara.
local Glow = require(script.Parent.Parent.Glow)
local Energia = require(script.Parent.Energia)
local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local EVERY, LASTS = 7, 2.4

return function(draft: Kit.Draft): Kit.Step
	local body = Energia.body(draft)
	local edge =
		Energia.rim(draft, body, { Color = rgb(60, 10, 255), Wide = 8.4, Low = -2, High = 8, Power = 4, Lit = 0.25 })
	local core = Energia.rim(
		draft,
		body,
		{ Color = rgb(255, 0, 230), Wide = 6.8, Low = -1.7, High = 7.2, Power = 3.4, Lit = 0.35 }
	)
	Energia.flame(draft, body, {
		Texture = Glow.Cloud,
		From = rgb(255, 40, 240),
		To = rgb(170, 90, 255),
		Size = 1.8,
		Clear = 0.45,
		Rate = 24,
		Speed = 4.8,
		Lit = 0.25,
		Power = 1.5,
	})
	Energia.flame(draft, body, {
		Texture = Glow.Wisps,
		From = rgb(255, 80, 250),
		To = rgb(190, 130, 255),
		Size = 1.9,
		Clear = 0.15,
		Rate = 11,
		Speed = 5.2,
		Lit = 0.6,
		Power = 1.8,
	})
	Energia.needles(draft, body, rgb(255, 150, 250), 0.34, 26, 14, 22)
	Energia.needles(draft, body, rgb(24, 6, 38), 0.32, 20, 13, 26, true)
	Energia.motes(draft, body, Glow.Soft, rgb(214, 160, 255), 0.2, 4)
	Energia.veil(draft, body, rgb(230, 40, 255), 0.25, 7)
	return function(s)
		body.Pose(s)
		local surge = Kit.gesture(s.Rest, EVERY, LASTS)
		local level, clear = Energia.level(s)
		body.Flow(level + surge * 0.9, clear)
		local light = Kit.opening(s.Age) * (0.66 + 0.08 * math.sin(s.Now * 2.3) + 0.24 * surge) * (1 - clear)
		Glow.lit(edge, light)
		Glow.lit(core, light)
	end
end
