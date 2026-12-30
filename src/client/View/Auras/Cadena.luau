--!strict
-- Davy's Chain: el ancla de un barco que ya no está. Quieto, se queda clavada en el suelo y su cadena te sube enroscada hasta la
-- cintura, eslabón a eslabón; corriendo, la llevas a rastras, soltando chispas, y al caer de un salto golpea el suelo.
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local Glow = require(script.Parent.Parent.Glow)
local Kit = require(script.Parent.Kit)

type Draft = Kit.Draft
type Stage = Kit.Stage

local rgb = Color3.fromRGB
local A, UP, TAU = CFrame.Angles, Vector3.yAxis, math.pi * 2
local sin, cos = math.sin, math.cos

local LINKS, SIZE = 32, 1.62
local PITCH = 0.79 -- de un eslabón al siguiente
local ROPE = 3.9 -- lo que da de sí la cadena entre los pies y el ancla
local TURNS = 1.9 -- las vueltas que da alrededor

return function(draft: Draft): Kit.Step
	local links: { Kit.Piece } = {}
	for index = 1, LINKS do
		links[index] = Kit.piece(draft, "eslabon", SIZE)
	end
	local hook = Kit.piece(draft, "ancora", 1.3)
	local floorPart, floorAt = Kit.anchor(draft)
	local shade =
		Kit.lively(draft, Glow.disc(floorPart, CFrame.identity, 8, Glow.Soft, rgb(16, 20, 26), 0.35, true)) :: Beam

	local anchor: Vector3? = nil -- dónde está el ancla, a ras de suelo
	local lying, slip, scrape = 0, 0, 0
	local dots: { Vector3 } = table.create(64, Vector3.zero)
	return function(s: Stage)
		local open = Kit.opening(s.Age)
		local home = s.Feet + s.Turn * Vector3.new(-2.4, 0, 2.5)
		local at = anchor or home
		-- La cadena tira de ella cuando no da más de sí. Quieto un rato, vuelve sola a su sitio
		local gap = Vector3.new(at.X - s.Feet.X, 0, at.Z - s.Feet.Z)
		if gap.Magnitude > ROPE * 4 then
			gap = home - s.Feet
		end
		if gap.Magnitude > ROPE then
			gap = gap.Unit * ROPE
		elseif gap.Magnitude < 2.9 then
			gap = if gap.Magnitude > 0.2 then gap.Unit * 2.9 else home - s.Feet
		end
		local dragged = (s.Feet + gap - Vector3.new(at.X, s.Feet.Y, at.Z)).Magnitude
		at = Vector3.new(s.Feet.X + gap.X, 0, s.Feet.Z + gap.Z)
		if s.Rest > 2 then
			at = at:Lerp(Vector3.new(home.X, 0, home.Z), 1 - math.exp(-0.8 * s.Dt))
		end
		-- En el aire se levanta con quien la lleva
		local floor = Kit.ground(s, at, 0).Position.Y
		local high = math.max(floor, s.Feet.Y - 1.2)
		anchor = Vector3.new(at.X, high, at.Z)
		local spot = Vector3.new(at.X, high, at.Z)
		lying = Kit.ease(lying, if s.Pace > 0.25 then 1 else 0, if s.Pace > 0.25 then 9 else 5, s.Dt)

		local out = Vector3.new(at.X - s.Feet.X, 0, at.Z - s.Feet.Z).Unit
		local bump = lying * 0.12 * math.abs(sin(s.Now * 17))
		-- De pie, clavada de una uña; tumbada, con el arganeo hacia quien tira
		local stand = CFrame.lookAlong(spot + UP * 2.7 * open, out) * A(0.16, 0.5, 0.34)
		local flat = CFrame.lookAlong(spot + UP * (0.7 + bump) - out * 1.4, out)
			* A(math.pi / 2 - 0.2, 0, 0)
			* A(0, 0.5, 0)
		local frame = stand:Lerp(flat, Kit.smooth(lying))
		Kit.put(draft, hook, frame, {
			Alga = Kit.around(hook, "Alga", A(0.2 * sin(s.Now * 1.6) + lying * 0.4, 0, 0.1 * sin(s.Now * 1.1))),
		})
		scrape += dragged
		if lying > 0.5 and scrape > 2.4 and high <= floor + 0.1 then
			scrape = 0
			Kit.burst(draft, s, "Spark", spot + out * 0.9 + UP * 0.15, 3, rgb(255, 196, 120))
		end
		if s.Landed < 0.3 and Kit.just(s, s.Landed) then
			Kit.burst(draft, s, "Dust", spot + UP * 0.2, 7, rgb(190, 178, 160), 1)
			Kit.ring(draft, s, spot + UP * 0.1, 0.4, 2.6, rgb(120, 112, 100), 0.3, 0.5)
			if s.Own then
				Audio.play("Cadena", spot, 0.25, 1.2)
			end
		end

		-- El camino de la cadena: del arganeo al suelo, y de ahí en espiral hasta la cintura
		local ring = frame.Position
		local start = math.atan2(out.Z, out.X)
		local count = #dots
		local lag = s.Drag
		for index = 1, 64 do
			local t = (index - 1) / 63
			if t < 0.16 then
				local k = t / 0.16
				local enter = s.Feet + out * 2.35 + UP * 0.4
				local sag = -0.5 * sin(k * math.pi) * (1 - lying)
				dots[index] = ring:Lerp(enter, k) + UP * sag
			else
				local k = (t - 0.16) / 0.84
				local angle = start + k * TAU * TURNS
				local reach = (2.35 - 0.95 * k * k) * (0.4 + 0.6 * math.min(open, 1))
				local up = 0.4 + 3.1 * k ^ 1.15 + 0.07 * sin(s.Now * 1.5 + k * 9)
				dots[index] = s.Feet
					+ lag * (0.55 - 0.45 * k)
					+ Vector3.new(cos(angle) * reach, up * open, sin(angle) * reach)
			end
		end
		-- Los eslabones corren por él: todos son iguales, así que parece que no se acaba nunca
		slip = (slip + s.Dt * (0.5 + s.Pace * 1.6)) % (PITCH * 2)
		local index, walked = 1, 0
		local span = (dots[2] - dots[1]).Magnitude
		for number, link in links do
			local want = slip + (number - 1) * PITCH
			while index < count - 1 and walked + span < want do
				walked += span
				index += 1
				span = (dots[index + 1] - dots[index]).Magnitude
			end
			if want > walked + span then
				Kit.hide(draft, link)
				continue
			end
			local a, b = dots[index], dots[index + 1]
			local way = b - a
			local place = a:Lerp(b, (want - walked) / math.max(span, 0.001))
			local roll = if number % 2 == 0 then math.pi / 2 else 0
			Kit.put(
				draft,
				link,
				CFrame.lookAlong(place, if way.Magnitude > 0.001 then way else UP) * A(0, 0, roll + 0.3)
			)
		end
		draft.Frames[floorAt] = Kit.ground(s, s.Feet + s.Drag * 0.4, 0.07)
		Glow.lit(shade, Kit.near(s) * math.clamp(s.Age / 0.5, 0, 1))
	end
end
