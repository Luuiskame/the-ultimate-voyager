--!strict
-- Kraken's Hug: el suelo se vuelve tinta y de ella salen los brazos. Los dos grandes, con ventosas que brillan, hacen de alas; los
-- pequeños se mecen alrededor. A un lado asoman dos ojos que miran a quien mira. Quieto, la cabeza entera se alza por detrás y
-- entre todos te dan un abrazo. Corriendo, te sigue nadando por dentro del suelo: brazada va, brazada viene.
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local Glow = require(script.Parent.Parent.Glow)
local Kit = require(script.Parent.Kit)

type Draft = Kit.Draft
type Stage = Kit.Stage
type Arm = {
	Piece: Kit.Piece,
	Links: number,
	Angle: number, -- desde el frente de quien lo lleva
	Reach: number,
	Deep: number, -- cuánto se hunde
	Big: boolean,
	Up: number,
	Was: number,
	Turns: { [string]: CFrame },
}

local rgb = Color3.fromRGB
local A, UP, TAU = CFrame.Angles, Vector3.yAxis, math.pi * 2
local sin, cos = math.sin, math.cos

local SEA, INK, FOAM = rgb(40, 220, 160), rgb(12, 9, 20), rgb(74, 92, 104)
local HEAD = 1.32
local TALL = 4.6 -- cuánto sube la cabeza en su momento: los ojos, por encima del sombrero de quien lo lleva
-- Cómo se dobla cada tramo: los grandes salen hacia fuera y se enroscan por encima de la cabeza
local WING = { 0.34, 0.2, 0.02, -0.2, -0.36, -0.5, -0.56 }
local SMALL = { 0.26, 0.16, -0.3, -0.5 }

return function(draft: Draft): Kit.Step
	local arms: { Arm } = {}
	local function arm(name: string, scale: number, links: number, angle: number, reach: number, big: boolean)
		local one: Arm = {
			Piece = Kit.piece(draft, name, scale),
			Links = links,
			Angle = angle,
			Reach = reach,
			Deep = (if big then 6.9 else 3.1) * scale,
			Big = big,
			Up = 0,
			Was = 0,
			Turns = {},
		}
		table.insert(arms, one)
	end
	for _, side in { -1, 1 } do
		arm("tentaculon", 1.18, 7, side * 2, 3.3, true)
		arm("tentaculo", 1.1, 4, side * 0.74, 3, false)
		arm("tentaculo", 0.92, 4, side * 1.4, 3.3, false)
	end
	local head = Kit.piece(draft, "kraken", HEAD)
	local seal = Kit.piece(draft, "ventosas", 1.04)

	-- La tinta: una mancha oscura, otra encima y el borde, que respira
	local pool, poolAt = Kit.anchor(draft)
	local ink = Kit.lively(draft, Glow.disc(pool, CFrame.identity, 14, Glow.Soft, INK, 0, true)) :: Beam
	local deep = Kit.lively(draft, Glow.disc(pool, CFrame.new(0, 0.02, 0), 10.5, Glow.Soft, INK, 0, true)) :: Beam
	local shine = Kit.lively(draft, Glow.disc(pool, CFrame.new(0, 0.05, 0), 13, Glow.Ring, SEA, 0.35)) :: Beam
	local gaze, gazeAt = Kit.anchor(draft)
	local glare = Kit.lively(draft, Glow.halo(gaze, Vector3.zero, 6, rgb(10, 120, 80), 0.6)) :: Beam
	local marks = Kit.marks(draft, 6, Glow.Soft, INK, 3.4, true)
	local bath, bathAt = Kit.anchor(draft, Vector3.new(7, 0.2, 7))
	Kit.light(draft, bath, SEA, 15, 1.3)
	Kit.grains(draft, bath, {
		Texture = Glow.Circle,
		Color = SEA,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.12),
			NumberSequenceKeypoint.new(0.8, 0.55),
			NumberSequenceKeypoint.new(1, 0.8),
		}),
		Clear = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.8, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Life = NumberRange.new(0.9, 2),
		Speed = NumberRange.new(1, 2.6),
		Rate = 11,
		Spread = 8,
	})

	local yaw: CFrame? = nil
	local rise, dive, place, heading = 0, 0, Vector3.zAxis, Vector3.zAxis
	local blink, look, wait = 3, Vector3.zero, 0
	return function(s: Stage)
		local open = Kit.opening(s.Age)
		local hug, _, along = Kit.gesture(s.Rest, 10, 5.5)
		if s.First and s.Own and Kit.just(s, s.Age) then
			Audio.play("Trago", s.Feet, 0.6, 0.75)
		end
		local turn = (yaw or s.Turn):Lerp(s.Turn, 1 - math.exp(-2.6 * s.Dt))
		yaw = turn
		local whip = math.clamp(1 - s.Struck / 0.4, 0, 1)
		local jolt = math.clamp(1 - s.Landed / 0.5, 0, 1)

		for index, one in arms do
			local grown = Kit.opening(s.Age, 0.12 + index * 0.11)
			-- Corriendo, los pequeños se zambullen y vuelven a salir por turnos, y los grandes nadan: una brazada cada uno
			local turnOf = 0.5 + 0.5 * sin(s.Now * 6 + index * TAU / 6)
			local side = if one.Angle < 0 then -1 else 1
			local beat = s.Now * 6.5 + (if side < 0 then 0 else math.pi)
			local goal = 1 - s.Pace * (1 - turnOf * 0.75)
			if one.Big then
				goal = (1 - s.Pace * (0.42 - 0.16 * sin(beat))) * (1 - 0.88 * s.Fight)
			end
			one.Up = Kit.ease(one.Up, goal, if one.Big then 9 else 11, s.Dt)
			local up = one.Up * grown
			local lean = one.Angle + 0.1 * sin(s.Now * 0.6 + index * 2)
			if one.Big then
				lean += side * s.Pace * (0.5 * cos(beat) - 0.35)
			end
			local out = turn * Vector3.new(sin(lean), 0, -cos(lean))
			local reach = one.Reach - hug * (if one.Big then 0.5 else 0.9)
			local foot = Kit.ground(s, s.Feet + s.Drag * 0.6 + out * reach, 0).Position
			if up > 0.04 then
				local base = CFrame.lookAlong(foot - UP * (1 - math.min(up, 1.05)) * one.Deep, -out)
				local bends = if one.Big then WING else SMALL
				Kit.bend(one.Piece, one.Links, one.Turns, function(link)
					local sway = (if one.Big then 0.1 else 0.16) * sin(s.Now * 1.6 + index * 1.9 - link * 0.7)
					local curl = bends[link] - hug * (if one.Big then 0.02 + link * 0.03 else 0.1 + link * 0.12) + sway
					-- Al atacar dan un latigazo hacia fuera; al caer, se encogen
					curl += whip * 0.3 * sin(whip * math.pi) * (if link < 3 then 1 else -0.6) - jolt * 0.12
					-- Al nadar, cada brazo se tumba hacia atrás según lo echa
					local lay = if one.Big then side * s.Pace * (0.1 + 0.1 * sin(beat)) else 0
					return curl + s.Pace * 0.12, 0.09 * sin(s.Now * 1.1 + index - link * 0.5) + lay
				end)
				Kit.put(draft, one.Piece, base, one.Turns)
			else
				Kit.hide(draft, one.Piece)
			end
			if one.Up > 0.55 and one.Was <= 0.55 then
				Kit.burst(draft, s, "Foam", foot, if one.Big then 3 else 1, FOAM, if one.Big then 1 else 0.5)
			end
			one.Was = one.Up
		end

		-- La cabeza: a un lado, con los ojos a ras de tinta; en su momento se pone detrás de quien se mira y se alza entera.
		-- Corriendo nada detrás, con los ojos fuera, como un cocodrilo; la propia, a la izquierda de la pantalla y algo más allá:
		-- así la ves y no te tapa, vayas hacia donde vayas. Peleando se hunde
		local beyond = Kit.beyond(s)
		local left = Vector3.new(beyond.Z, 0, -beyond.X)
		local aside = beyond:Lerp(left, 0.9 * (1 - hug))
		local chase = if s.Own
			then left + beyond * 0.3
			else (if s.Drag.Magnitude > 0.05 then Vector3.new(s.Drag.X, 0, s.Drag.Z) else -s.Turn.LookVector)
		local way = aside:Lerp(chase, math.clamp(s.Pace * 1.4, 0, 1))
		if way.Magnitude > 0.01 then
			local pull = place:Lerp(way.Unit, 1 - math.exp(-4 * s.Dt))
			place = if pull.Magnitude > 0.05 then pull.Unit else way.Unit
		end
		rise = Kit.ease(rise, hug * s.Grand, 4, s.Dt)
		dive = Kit.ease(dive, math.max(s.Fight, s.Pace * (if s.Own then 0.27 else 0.1)), 5, s.Dt)
		local far = 4.1 - rise * 1.3 + (if s.Own then s.Pace * 1.2 else 0)
		local neck = Kit.ground(s, s.Feet + s.Drag * (if s.Own then 0.6 else 1.6) + place * far, 0).Position
		-- Al nadar cabecea
		local stroke = s.Pace * sin(s.Now * 6.5)
		local sunk = -0.6 * HEAD + rise * (TALL + 0.6 * HEAD) + 0.08 * sin(s.Now * 1.4) - (1 - math.min(open, 1)) * 5
		sunk += stroke * 0.22 - dive * HEAD * (if s.Own then 4.6 else 3)
		local stare = Vector3.new(s.Eye.X - neck.X, 0, s.Eye.Z - neck.Z)
		local facing = if s.Pace > 0.3 then s.Turn.LookVector elseif stare.Magnitude < 1 then -place else stare.Unit
		heading = heading:Lerp(facing, 1 - math.exp(-7 * s.Dt))
		facing = if heading.Magnitude > 0.05 then heading.Unit else facing
		local watch = CFrame.lookAlong(neck + UP * (sunk - jolt * 0.3), facing)
			* A(
				-0.1 * rise + 0.03 * sin(s.Now * 1.1) - s.Pace * 0.22 + 0.08 * stroke,
				0.08 * sin(s.Now * 0.7),
				0.05 * sin(s.Now * 0.9) + rise * 0.1 * sin(s.Now * 1.7)
			)
		wait -= s.Dt
		if wait <= 0 then
			wait = 0.7 + math.random() * 1.9
			look = Vector3.new((math.random() - 0.5) * 0.36, (math.random() - 0.5) * 0.3, 0) * HEAD
		end
		blink -= s.Dt
		if blink < -0.2 then
			blink = 1.6 + math.random() * 3.4
		end
		-- Los párpados: casi abiertos, cerrados al parpadear y achinados de gusto durante el abrazo
		local lid = 0.62 - hug * 0.5
		if blink < 0 then
			lid = 0.62 - 2 * sin(math.clamp(-blink / 0.2, 0, 1) * math.pi)
		end
		Kit.put(draft, head, watch, {
			Pupilas = CFrame.new(look),
			Parpados = Kit.around(head, "Parpados", A(lid, 0, 0)),
		})
		draft.Frames[gazeAt] = watch * CFrame.new(0, 1.1 * HEAD, -1.25 * HEAD)

		-- La tinta crece al salir. La marca de las ventosas da la vuelta despacio por el borde
		local near = Kit.near(s)
		local spread = Kit.smooth(s.Age / 0.6)
		local floor = Kit.ground(s, s.Feet + s.Drag * 0.5, 0.06)
		draft.Frames[poolAt] = floor
		draft.Frames[bathAt] = floor * CFrame.new(0, 0.5, 0)
		if s.Age < 0.7 then
			Kit.grow(draft, ink, 14 * spread)
			Kit.grow(draft, deep, 10.5 * spread)
		end
		local breath = 0.7 + 0.3 * sin(s.Now * 1.5)
		-- El hueco oscuro de cada ventosa no se transparenta: si no, la luz lo taparía
		if near * spread > 0.2 then
			Kit.put(draft, seal, floor * CFrame.new(0, 0.05, 0) * Kit.turn(-s.Now * 0.22))
			Kit.clear(draft, seal, 1 - near * spread * (0.6 + 0.3 * breath))
		else
			Kit.hide(draft, seal)
		end
		Glow.lit(ink, near)
		Glow.lit(deep, near)
		Glow.lit(shine, near * spread * breath + jolt * 0.3)
		Glow.lit(glare, near * spread * (0.3 + 0.2 * breath) * (1 - dive))
		marks(s, 3, 1.4)
		if hug > 0 and Kit.just(s, along * 5.5) then
			Kit.burst(draft, s, "Foam", neck, 6, FOAM, 1.5)
			if s.Own then
				Audio.play("Trago", neck, 0.35, 0.6)
			end
		end
	end
end
