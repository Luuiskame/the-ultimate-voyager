--!strict
-- Moth Club: ocho polillas revolotean sin orden alrededor, porque van a la luz y esta noche la luz eres tú. Quieto, se te ponen
-- detrás de la espalda y, entre todas, hacen dos alas que baten despacio.
local Glow = require(script.Parent.Parent.Glow)
local Kit = require(script.Parent.Kit)

type Draft = Kit.Draft
type Stage = Kit.Stage

local rgb = Color3.fromRGB
local A, UP = CFrame.Angles, Vector3.yAxis
local sin, cos = math.sin, math.cos

-- Dónde se pone cada una para hacer el ala derecha: a cuánto de la espalda, a qué altura y cuánto se ladea
local WING = {
	{ 1.15, 4.4, 0.7 },
	{ 2.4, 5.3, 0.95 },
	{ 2.55, 3.8, 1.45 },
	{ 1.4, 2.7, 2.05 },
}

return function(draft: Draft): Kit.Step
	local moths: { { Piece: Kit.Piece, Turns: { [string]: CFrame }, Sit: number } } = {}
	for index = 1, 8 do
		moths[index] = { Piece = Kit.piece(draft, "polilla", 1.4), Turns = {}, Sit = 0 }
	end
	local floorPart, floorAt = Kit.anchor(draft)
	local warm =
		Kit.lively(draft, Glow.disc(floorPart, CFrame.identity, 8, Glow.Soft, rgb(214, 168, 110), 0.62)) :: Beam

	local clock = 0
	return function(s: Stage)
		clock += s.Dt * (1 + s.Pace * 0.8)
		local calm = s.Rest > 3.2 and s.Grand > 0.6
		local back = CFrame.new(s.Feet) * s.Turn
		local beat = 0.5 + 0.5 * sin(s.Now * 2.1)
		for index, moth in moths do
			local open = Kit.opening(s.Age, index * 0.07)
			local function where(t: number): Vector3
				local a = t * (0.8 + 0.07 * index) * (if index % 2 == 0 then -1 else 1) + index * 1.9
				local reach = (2.7 + 0.5 * sin(a * 2.3 + index)) * open
				return s.Feet
					+ s.Drag * (0.6 + index * 0.1)
					+ Vector3.new(
						cos(a) * reach + 0.12 * sin(t * 7 + index * 3),
						2.6 + 1.6 * sin(a * 0.8 + index * 2.4) + 0.14 * sin(t * 9 + index),
						sin(a) * reach + 0.12 * cos(t * 6 + index * 2)
					)
			end
			local at = where(clock)
			local ahead = where(clock + 0.06) - at
			local frame = CFrame.lookAlong(at, if ahead.Magnitude > 0.001 then ahead else Vector3.zAxis) * A(0.35, 0, 0)
			local flap = 0.15 + 1.05 * math.abs(sin(clock * 12 + index * 1.3))
			-- Llegan de una en una, y se van todas de golpe
			local goal = if calm and s.Rest > 3.2 + index * 0.16 then 1 else 0
			moth.Sit = Kit.ease(moth.Sit, goal, if goal == 1 then 3.2 else 7, s.Dt)
			if moth.Sit > 0.01 then
				local side = if index % 2 == 0 then 1 else -1
				local spot = WING[(index + 1) // 2]
				local fold = 0.2 + 0.5 * beat -- las alas, enteras, baten
				local out = spot[1] * cos(fold)
				local seat = back
					* CFrame.new(side * out, spot[2] + 0.06 * sin(s.Now * 1.7 + index), 0.75 + spot[1] * sin(fold))
					* A(0, side * -fold, 0)
					* A(0, 0, side * -spot[3])
					* A(math.pi / 2, 0, 0)
				frame = frame:Lerp(seat, Kit.smooth(moth.Sit))
				flap += (0.08 + 0.16 * sin(s.Now * 2.1 + index) - flap) * moth.Sit
			end
			moth.Turns.AlaI = Kit.around(moth.Piece, "AlaI", A(0, 0, -flap))
			moth.Turns.AlaD = Kit.around(moth.Piece, "AlaD", A(0, 0, flap))
			Kit.put(draft, moth.Piece, frame, moth.Turns)
		end
		draft.Frames[floorAt] = Kit.ground(s, s.Feet + UP * 0, 0.08)
		Glow.lit(warm, Kit.near(s) * math.clamp(s.Age / 0.5, 0, 1) * (0.8 + 0.2 * sin(s.Now * 7) * sin(s.Now * 2.3)))
	end
end
