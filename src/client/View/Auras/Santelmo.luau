--!strict
-- St. Elmo's Fire: el fuego azul que prende en la punta de los mástiles antes de la tormenta, y que no quema. Aquí el mástil es
-- quien la lleva: tres llamitas frías, en la cabeza y en los hombros, y chispas que le corren por la ropa. No hay llama que suba:
-- todo son chasquidos. Quieto un rato, las tres llamas crecen a la vez.
local Glow = require(script.Parent.Parent.Glow)
local Make = require(script.Parent.Parent.Make)
local Energia = require(script.Parent.Energia)
local Kit = require(script.Parent.Kit)

type Arc = { Spots: { Attachment }, Beams: { Beam }, Next: number, Dies: number, Walk: () -> () }

local rgb = Color3.fromRGB
local EVERY, LASTS = 6.5, 2.2
local BLUE, ICE = rgb(20, 120, 255), rgb(150, 230, 255)
local ARCS, STEPS = 3, 5
-- Dónde prende cada llama (desde los pies, de cara) y cuánto sube
local TIPS = { { 0, 5, 2.3 }, { -1.3, 3.35, 1.7 }, { 1.3, 3.35, 1.7 } }

return function(draft: Kit.Draft): Kit.Step
	local body = Energia.body(draft)
	local scale = draft.Scale
	local edge = Energia.rim(
		draft,
		body,
		{ Color = rgb(0, 60, 255), Wide = 7.8, Low = -1.8, High = 7.4, Power = 3.6, Lit = 0.3 }
	)
	local core = Energia.rim(
		draft,
		body,
		{ Color = rgb(0, 200, 255), Wide = 5.8, Low = -1.2, High = 6.6, Power = 2.4, Lit = 0.4 }
	)
	Energia.needles(draft, body, ICE, 0.3, 26, 12, 80)
	Energia.needles(draft, body, BLUE, 0.4, 14, 9, 80)
	Energia.veil(draft, body, rgb(40, 150, 255), 0.3, 8)

	-- Las llamas: dos haces cada una, fuertes en la raíz y perdidos en la punta; el de dentro, casi blanco
	local tips: { { Outer: Beam, Inner: Beam, Tall: number, Base: Vector3 } } = {}
	for _, tip in TIPS do
		local base = Vector3.new(tip[1], tip[2] - Energia.MIDDLE, 0)
		local top = base + Vector3.yAxis * tip[3]
		table.insert(tips, {
			Outer = Kit.lively(draft, Glow.ray(body.Part, base, top, 0.9, 0.3, BLUE, 0)),
			Inner = Kit.lively(draft, Glow.ray(body.Part, base, top, 0.45, 0.1, ICE, 0)),
			Tall = tip[3],
			Base = base,
		})
	end

	-- Las chispas: caminos quebrados que saltan de un punto a otro del cuerpo
	local arcs: { Arc } = {}
	for index = 1, if draft.World then ARCS else 0 do
		local spots: { Attachment }, beams: { Beam } = {}, {}
		for step = 0, STEPS do
			spots[step + 1] = Make.attachment(body.Part, CFrame.identity)
		end
		for step = 1, STEPS do
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = spots[step], spots[step + 1]
			beam.Color = ColorSequence.new(ICE)
			beam.Width0, beam.Width1 = 0.08, if step == STEPS then 0.02 else 0.08
			beam.FaceCamera, beam.Segments = true, 1
			beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 2.4
			beam.ZOffset = 0.15
			beam.Parent = body.Part
			beams[step] = Kit.fine(draft, beam)
		end
		arcs[index] = {
			Spots = spots,
			Beams = beams,
			Next = 0,
			Dies = 0,
			Walk = function()
				local angle, height = math.random() * math.pi * 2, 0.6 + math.random() * 3
				local way = if math.random() < 0.5 then -1 else 1
				for _, spot in spots do
					-- Más ancho que hondo, como una persona
					local at = Vector3.new(math.cos(angle) * 1.75, height - Energia.MIDDLE, math.sin(angle) * 0.95)
					spot.Position = at * scale
					angle += way * (0.2 + math.random() * 0.45)
					height = math.clamp(height + (math.random() - 0.42) * 1.5, 0.3, 4)
				end
			end,
		}
	end

	return function(s)
		body.Pose(s)
		local surge = Kit.gesture(s.Rest, EVERY, LASTS)
		local level, clear = Energia.level(s)
		body.Flow(level + surge * 0.8, clear)
		local open = Kit.opening(s.Age) * (1 - clear)
		-- Tiembla como un tubo que no acaba de encender
		local flicker = 0.8 + 0.2 * math.noise(s.Now * 9, 3)
		Glow.lit(edge, open * flicker * 0.9)
		Glow.lit(core, open * flicker * 0.9)
		for index, tip in tips do
			local shake = 0.75 + 0.5 * math.noise(s.Now * 6, index * 7.3)
			local tall = tip.Tall * (shake + surge * 0.8) * (0.55 + 0.45 * s.Grand) * scale
			local top = tip.Base * scale + Vector3.yAxis * tall
			for _, beam in { tip.Outer, tip.Inner } do
				local upper = beam.Attachment0 :: Attachment
				upper.Position = top
				Glow.lit(beam, open)
			end
		end
		if s.Fine then
			for _, arc in arcs do
				if s.Now > arc.Next then
					arc.Walk()
					arc.Dies = s.Now + 0.07 + math.random() * 0.1
					local rest = if surge > 0.3 or s.Struck < 0.4 then 0.05 else 0.15 + math.random() * 0.7
					arc.Next = arc.Dies + rest
				end
				local on = s.Now < arc.Dies and clear < 0.6
				for _, beam in arc.Beams do
					beam.Enabled = on
				end
			end
		end
	end
end
