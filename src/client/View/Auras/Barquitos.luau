--!strict
-- Paper Fleet: un teatrillo de papel a los pies. Dos corros de olas recortadas giran cada uno para un lado y, entre ellos, navegan
-- tres barquitos. Quieto, una ballena de papel salta de lado a lado.
local Glow = require(script.Parent.Parent.Glow)
local Kit = require(script.Parent.Kit)

type Draft = Kit.Draft
type Stage = Kit.Stage

local rgb = Color3.fromRGB
local A, UP, TAU = CFrame.Angles, Vector3.yAxis, math.pi * 2
local sin, cos = math.sin, math.cos

local LEAP = 1.9 -- lo que dura el salto de la ballena

return function(draft: Draft): Kit.Step
	local outer, inner = Kit.piece(draft, "olas", 1.24), Kit.piece(draft, "olas", 0.94)
	local boats: { Kit.Piece } = {}
	for index = 1, 3 do
		boats[index] = Kit.piece(draft, "barquito", 1)
	end
	local whale = Kit.piece(draft, "ballena", 1.25)
	local floorPart, floorAt = Kit.anchor(draft)
	local water =
		Kit.lively(draft, Glow.disc(floorPart, CFrame.identity, 10.5, Glow.Soft, rgb(30, 72, 82), 0.1, true)) :: Beam
	local foam =
		Kit.lively(draft, Glow.disc(floorPart, CFrame.new(0, 0.03, 0), 8.6, Glow.Ring, rgb(120, 140, 138), 0.6)) :: Beam

	local way = 0
	return function(s: Stage)
		local open = Kit.opening(s.Age)
		way += s.Dt * (0.5 + s.Pace * 1.3)
		local splash = math.clamp(1 - s.Landed / 0.6, 0, 1)
		local swell = splash * sin(splash * math.pi) * 0.5
		local at = s.Feet + s.Drag * 0.45
		local lean = A(s.Drag.Z * 0.1, 0, -s.Drag.X * 0.1)
		-- Suben y bajan a destiempo, como las olas de un teatro
		local sunk = (1 - open) * 1.2
		Kit.put(
			draft,
			outer,
			CFrame.new(at + UP * (-0.1 + 0.13 * sin(s.Now * 1.7) - sunk + swell)) * lean * Kit.turn(way * 0.55)
		)
		Kit.put(
			draft,
			inner,
			CFrame.new(at + UP * (0.06 + 0.13 * sin(s.Now * 1.7 + 2.4) - sunk + swell * 0.6))
				* lean
				* Kit.turn(-way * 0.75)
		)
		for index, boat in boats do
			local grown = Kit.opening(s.Age, index * 0.12)
			local angle = way + index * TAU / 3 + 0.2 * sin(s.Now * 0.6 + index * 2)
			local wave = s.Now * 1.9 + index * 2.1
			local reach = 3 * grown
			local place = s.Feet
				+ s.Drag * (0.6 + index * 0.1)
				+ Vector3.new(cos(angle) * reach, 0.6 * grown + 0.2 * sin(wave) + swell * 1.6, sin(angle) * reach)
			Kit.put(
				draft,
				boat,
				CFrame.lookAlong(place, Vector3.new(-sin(angle), 0, cos(angle)))
					* A(0.2 * cos(wave), 0, 0.17 * sin(wave + 0.8))
			)
		end

		-- La ballena: un arco por delante, cada vez hacia un lado
		local up, turn, along = Kit.gesture(s.Rest, 7, LEAP)
		if up > 0 then
			local side = if turn % 2 == 0 then 1 else -1
			local base = CFrame.new(s.Feet) * s.Turn
			local function where(t: number): Vector3
				local a = (t - 0.5) * 2.1 * side
				return base * Vector3.new(sin(a) * 3.1, -0.9 + 3.6 * sin(t * math.pi), -cos(a) * 3.1)
			end
			local here = where(along)
			Kit.put(draft, whale, CFrame.lookAt(here, where(along + 0.03)) * A(0, 0, side * 0.25), {
				Cola = Kit.around(whale, "Cola", A(0.35 * sin(s.Now * 11), 0, 0)),
			})
			local now = along * LEAP
			if Kit.just(s, now - 0.24) and now > 0.24 or Kit.just(s, now - LEAP + 0.24) and now > LEAP - 0.24 then
				Kit.burst(draft, s, "Foam", Vector3.new(here.X, s.Feet.Y + 0.3, here.Z), 4, nil, 0.5)
			end
		else
			Kit.hide(draft, whale)
		end

		draft.Frames[floorAt] = Kit.ground(s, at, 0.07)
		local near = Kit.near(s) * math.clamp(s.Age / 0.5, 0, 1)
		Glow.lit(water, near)
		Glow.lit(foam, near * (0.7 + 0.3 * sin(s.Now * 1.7)))
	end
end
