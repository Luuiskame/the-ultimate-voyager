--!strict
-- Cap'n Crabtree: un cangrejo pescador con su gorro de hule, su peto, bigotes de alga y seis botas de agua. Pesca personas: de
-- la caña cuelga una moneda de cebo, y el sedal es de verdad (un hilo del que tira).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
local BossFx = require(script.Parent.Parent.BossFx)
local Fx = require(script.Parent.Parent.Fx)
local Sculpt = require(script.Parent.Parent.Sculpt)

type View = Sculpt.View
type Kit = Sculpt.Kit

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local HALF = math.pi / 2
local M = Enum.Material
local Block, Ball = Enum.PartType.Block, Enum.PartType.Ball
local dark, octagon, eyes = Sculpt.dark, Sculpt.octagon, Sculpt.eyes
local pose, follow, pin, park = Sculpt.pose, Sculpt.follow, Sculpt.pin, Sculpt.park
local ROCK, STONE, SKIN, CLOTH, WOOD = Sculpt.ROCK, Sculpt.STONE, Sculpt.SKIN, Sculpt.CLOTH, Sculpt.WOOD
local ROCK_WEDGE = Sculpt.ROCK_WEDGE

local OILSKIN, BOOT, KELP = rgb(236, 180, 62), rgb(58, 88, 92), rgb(112, 152, 92)
local CORAL, CORD, FLOAT, COIN = rgb(178, 82, 60), rgb(206, 198, 176), rgb(166, 62, 58), rgb(217, 164, 65)

local ROD_TIP = v3(0, 0.6, -9.1) -- la punta de la caña, desde la mano
local DROP = 2.6 -- lo que cuelga el sedal cuando no pesca
local SUNK = 5.2 -- lo que se hunde para esconderse: solo asoman el gorro, los ojos y la caña

local function build(k: Kit, variant: MonsterConfig.Variant)
	local main, light = variant.Body, variant.Accent
	local shade = dark(main, 0.3)

	local body = k.Bone("Body", at(0, 2.9, 0))
	octagon(k, body, v3(5.4, 2.5, 3.6), at(0, 0.3, 0.1), main, ROCK)
	k.Add(body, v3(4.2, 0.8, 2.6), at(0, 1.75, 0.25), main:Lerp(light, 0.16), STONE)
	k.Add(body, v3(3.7, 1.5, 0.5), at(0, -0.35, -1.75), light, SKIN)
	k.Add(body, v3(3.9, 0.6, 2.9), at(0, -1.05, 0), light:Lerp(main, 0.12), SKIN)
	-- Peto de hule, con su bolsillo y sus tirantes
	k.Add(body, v3(2.7, 1.5, 0.3), at(0, -0.5, -1.98), OILSKIN, SKIN)
	k.Add(body, v3(1.1, 0.6, 0.2), at(0, -0.7, -2.16), dark(OILSKIN, 0.24), SKIN)
	for _, side in { -1, 1 } do
		k.Add(
			body,
			v3(0.42, 1.5, 0.26),
			at(side * 1.4, 0.75, -1.82) * turn(0, 0, side * -0.3),
			dark(OILSKIN, 0.2),
			SKIN
		)
		-- Los picos del caparazón
		k.Add(body, v3(1.6, 0.9, 1.3), at(side * 3.1, 0.4, 0.1) * turn(0, side * HALF, 0), shade, ROCK_WEDGE)
		-- Bigotes de alga
		k.Add(body, v3(1.5, 0.6, 0.6), at(side * 0.7, 0.5, -2.1) * turn(0, 0, side * -0.26), KELP, CLOTH)
		k.Add(body, v3(0.6, 1.1, 0.46), at(side * 1.45, 0.02, -2.08) * turn(0, 0, side * 0.3), dark(KELP, 0.2), CLOTH)
	end

	-- Los ojos y, encima, el gorro: es lo que asoma cuando se esconde
	local look = k.Bone("Eyes", at(0, 4.4, -0.9))
	for _, side in { -1, 1 } do
		k.Add(look, v3(0.5, 1.6, 0.5), at(side * 0.95, 0.5, 0), main, STONE)
	end
	eyes(k, look, v3(0, 1.7, -0.1), 0.95, 1.3, shade)
	k.Add(look, v3(3, 1.2, 2.5), at(0, 3.05, 0.2), OILSKIN, SKIN)
	k.Add(look, v3(3.2, 0.4, 2.7), at(0, 2.6, 0.2), dark(OILSKIN, 0.3), SKIN)
	k.Add(look, v3(4.2, 0.32, 1.6), at(0, 2.42, -1.4) * turn(-0.2, 0, 0), OILSKIN, SKIN)
	k.Add(look, v3(3.9, 0.32, 2.2), at(0, 2.2, 1.9) * turn(0.42, 0, 0), dark(OILSKIN, 0.1), SKIN)

	-- La pinza de pellizcar y la de la caña
	local big = k.Bone("ClawL", at(-2.6, 3.1, -0.9))
	k.Add(big, v3(1, 1, 1.8), at(-0.5, 0, -0.6) * turn(0, 0.4, 0), main, STONE)
	k.Add(big, v3(2.5, 2.2, 2.3), at(-1.1, 0.2, -2.2), CORAL, ROCK)
	k.Add(big, v3(1.1, 1.4, 2.2), at(-1.7, 0.5, -4.2), CORAL, ROCK)
	k.Add(big, v3(1.4, 1.1, 1.5), at(-1.7, 0.5, -5.9) * turn(0, 0, HALF), dark(CORAL, 0.3), ROCK_WEDGE)
	k.Add(big, v3(0.8, 1, 1.8), at(-0.3, -0.1, -3.9), dark(CORAL, 0.12), STONE)
	k.Add(big, v3(1, 0.8, 1.2), at(-0.3, -0.1, -5.2) * turn(0, 0, -HALF), dark(CORAL, 0.3), ROCK_WEDGE)
	local small = k.Bone("ClawR", at(2.6, 3.1, -0.9))
	k.Add(small, v3(0.9, 0.9, 1.7), at(0.4, 0, -0.6) * turn(0, -0.4, 0), main, STONE)
	k.Add(small, v3(1.7, 1.6, 1.5), at(0.9, 0.1, -1.9), CORAL, ROCK)
	k.Add(small, v3(0.6, 0.7, 1.3), at(1.35, 0.4, -3), dark(CORAL, 0.12), STONE)
	k.Add(small, v3(0.5, 0.6, 1.2), at(0.5, -0.2, -2.9), dark(CORAL, 0.2), STONE)

	-- La caña va hacia delante, y la mano está en el origen
	local rod = k.Bone("Rod", at(3.5, 3.2, -3))
	k.Add(rod, v3(0.46, 0.46, 2.6), at(0, 0, 0.5), Sculpt.TIMBER, WOOD)
	k.Add(rod, v3(0.6, 1.2, 1.2), at(0, -0.5, 0.3), rgb(150, 122, 74), Sculpt.DISC)
	k.Add(rod, v3(0.3, 0.3, 4.6), at(0, 0.05, -2.9), dark(Sculpt.TIMBER, 0.12), WOOD)
	k.Add(rod, v3(0.18, 0.18, 4.2), at(0, 0.32, -7.1) * turn(0.13, 0, 0), dark(Sculpt.TIMBER, 0.3), WOOD)

	-- Lo que cuelga: el sedal, el corcho y una moneda de cebo
	local bait = k.Bone("Bait", at())
	k.Add(bait, v3(0.09, DROP, 0.09), at(0, -DROP / 2, 0), CORD)
	k.Add(bait, v3(0.7, 0.7, 0.7), at(0, -DROP, 0), FLOAT, { Shape = Ball })
	k.Add(bait, v3(0.24, 1.2, 1.2), at(0, -DROP - 1.1, 0), COIN, Sculpt.DISC)

	for index = 1, 3 do
		for _, side in { -1, 1 } do
			local name = "Leg" .. index .. (if side < 0 then "L" else "R")
			local spread = side * (0.9 - index * 0.45)
			local leg = k.Bone(name, at(side * 2.1, 2.4, -2.5 + index * 1.25) * turn(0, spread, 0))
			k.Add(leg, v3(2, 0.62, 0.66), at(side * 0.8, 0.25, 0) * turn(0, 0, side * -0.32), main, STONE)
			k.Add(leg, v3(0.86, 1.8, 0.86), at(side * 1.75, -0.95, 0), BOOT, SKIN)
			k.Add(leg, v3(0.95, 0.55, 1.4), at(side * 1.75, -2.12, -0.24), dark(BOOT, 0.2), SKIN)
		end
	end

	table.insert(k.Puppet.Weak, { Offset = v3(0, 4.1, 0) * k.Scale, Radius = 2.6 * k.Scale, Poses = { Pose.Rest } })
	table.insert(k.Puppet.Weak, { Offset = v3(0, 2.9, -1.6) * k.Scale, Radius = 2.1 * k.Scale, Poses = { Pose.Stun } })
	k.Puppet.Height = 8.6 * k.Scale
end

-- El sedal -------------------------------------------------------------------------------------------------

local function tipOf(view: View): Vector3
	return Sculpt.joint(view, "Rod", ROD_TIP * view.Scale)
end

-- Dónde está el anzuelo mientras pesca: volando, en el suelo o enganchado a alguien.
type Cast = { Age: number, From: Vector3, Goal: Vector3, Flight: number, Until: number, Catch: Player?, Boot: number? }
local casts: { [number]: Cast } = {}

local function hookAt(cast: Cast, tip: Vector3): Vector3
	local catch = cast.Catch
	local body = catch and catch.Character and catch.Character.PrimaryPart
	if body then
		return body.Position
	elseif cast.Age < cast.Flight then
		local t = cast.Age / cast.Flight
		return cast.From:Lerp(cast.Goal, t) + UP * math.sin(t * math.pi) * 9
	elseif cast.Boot then
		-- De vuelta a sus manos, con lo que haya picado
		local t = math.clamp((cast.Age - cast.Boot) / 0.45, 0, 1)
		return cast.Goal:Lerp(tip - UP * 3, t) + UP * math.sin(t * math.pi) * 7
	end
	return cast.Goal + UP * 0.5
end

local function throwLine(view: View, goal: Vector3, flight: number)
	local cast: Cast = {
		Age = 0,
		From = tipOf(view),
		Goal = goal,
		Flight = flight,
		Until = flight + 0.5,
		Catch = nil,
		Boot = nil,
	}
	casts[view.Id] = cast
	local cord = Fx.take(Block, CORD, M.SmoothPlastic, 0)
	local float = Fx.take(Ball, FLOAT, M.SmoothPlastic, 0)
	local boot = { Fx.take(Block, BOOT, M.Leather, 0), Fx.take(Block, dark(BOOT, 0.2), M.Leather, 0) }
	float.Size = v3(1.3, 1.3, 1.3)
	boot[1].Size, boot[2].Size = v3(1.5, 2.6, 1.5), v3(1.6, 1, 2.6)
	Fx.run(function(dt)
		cast.Age += dt
		local tip = tipOf(view)
		local hook = hookAt(cast, tip)
		local gone = cast.Age > cast.Until or view.Holder.Parent == nil or casts[view.Id] ~= cast
		if gone then
			for _, part in { cord, float, boot[1], boot[2] } do
				Fx.give(part)
			end
			if casts[view.Id] == cast then
				casts[view.Id] = nil
			end
			return true
		end
		cord.Size = v3(0.16, 0.16, math.max((hook - tip).Magnitude, 0.1))
		cord.CFrame = CFrame.lookAt((tip + hook) / 2, hook + v3(0, 0, 0.01))
		float.CFrame = at(hook)
		local shown = if cast.Boot and cast.Age >= cast.Boot
			then at(hook - UP * 1.6) * turn(0, cast.Age * 9, 0.4)
			else Sculpt.PARKED
		boot[1].CFrame = shown
		boot[2].CFrame = shown * at(0, -1.4, -0.5)
		return nil
	end)
end

-- Movimiento -----------------------------------------------------------------------------------------------

-- Anda de lado, como los cangrejos: cuánto tiene girado el cuerpo, para que no dé tirones al cambiar de postura.
type Gait = { At: number, Side: number }
local gaits: { [number]: Gait } = {}

local function sideways(view: View, now: number, goal: number): number
	local gait = gaits[view.Id]
	if not gait then
		gait = { At = now, Side = goal }
		gaits[view.Id] = gait
	end
	local dt = math.clamp(now - gait.At, 0, 0.1)
	gait.At = now
	gait.Side += (goal - gait.Side) * math.min(dt * 14, 1)
	return gait.Side
end

local function animate(view: View, t: number, walk: number, now: number): CFrame
	local state = view.Pose
	local pace = math.clamp(view.Speed / 26, 0, 1.4)
	local shuffle = 0 -- patas a toda prisa sin moverse del sitio
	local big = turn(math.sin(now * 2.1) * 0.1, 0, 0)
	local small = turn(math.sin(now * 2.4) * 0.06, 0, 0)
	local rod = turn(1 + math.sin(now * 1.7) * 0.05, 0, 0)
	local stare = turn(math.sin(now * 1.6) * 0.04, math.sin(now * 1.1) * 0.14, 0)
	local whole = at(0, math.abs(math.sin(walk)) * 0.26 * pace, 0) * turn(0, 0, math.sin(walk) * 0.05 * pace)
	local side = sideways(
		view,
		now,
		if state == Pose.Spin or state == Pose.Slash
			then HALF
			elseif state == Pose.Move then 0.9 * math.min(pace, 1)
			else 0
	)
	pose(view, "Body", CFrame.identity)

	if state == Pose.Hidden then
		-- Enterrado: parpadea de vez en cuando
		local peek = if now % 4.2 < 0.16 then -1.3 else 0
		whole = at(0, -SUNK + peek + math.sin(now * 1.3) * 0.06, 0)
		rod = turn(1.22 + math.sin(now * 1.1) * 0.04, 0, 0)
		stare = turn(0, math.sin(now * 0.7) * 0.5, 0)
	elseif state == Pose.Roar then
		-- Sale de un brinco, con las pinzas arriba
		local k = math.min(t / 0.32, 1)
		local up = 1 - (1 - k) ^ 3
		big = at(0, 1.8 * k, 0.4) * turn(1.3 * k + math.sin(now * 23) * 0.16, 0, -0.3 * k)
		small = at(0, 0.8 * k, 0) * turn(0.5 * k, 0, 0)
		rod = turn(1.35 + math.sin(now * 19) * 0.1, 0, 0)
		whole = at(0, -SUNK * (1 - up) + math.sin(k * math.pi) * 1.8 + math.sin(now * 38) * 0.05, 0)
			* turn(0.12 * k, 0, 0)
	elseif state == Pose.Cast then
		-- Echa la caña atrás
		local k = 1 - (1 - math.min(t / 0.5, 1)) ^ 2
		small = at(0, 0.9 * k, 0.6 * k) * turn(0.9 * k, 0, 0)
		rod = turn(1 + 1.5 * k + math.sin(now * 30) * 0.02, 0, 0)
		big = at(0, 0.3 * k, -0.3 * k) * turn(0.3 * k, 0.4 * k, 0) -- con la otra señala
		whole = at(0, -0.2 * k, 0.6 * k) * turn(0.18 * k, 0, 0)
	elseif state == Pose.Throw then
		local k = math.min(t / 0.13, 1)
		small = turn(0.9 - 1.3 * k, 0, 0)
		rod = turn(2.5 - 2.25 * k, 0, 0)
		whole = at(0, 0, 0.6 - 1.4 * k) * turn(0.18 - 0.3 * k, 0, 0)
	elseif state == Pose.Aim then
		-- Tira y le da al carrete
		local k = math.min(t / 0.15, 1)
		rod = turn(1.25 * k + math.sin(now * 34) * 0.07, 0, 0)
		small = at(0, 0.5 * k, 0.7 * k) * turn(0.35 * k, 0, 0)
		big = at(1.7 * k + math.cos(now * 18) * 0.4, math.sin(now * 18) * 0.45, 0.2) * turn(0, -0.8 * k, 0)
		whole = at(0, -0.3 * k, 0.8 * k) * turn(0.22 * k, 0, math.sin(now * 15) * 0.04)
	elseif state == Pose.Bow then
		-- Pesa lo que ha pescado y lo mira de cerca
		local k = math.min(t / 0.2, 1)
		rod = turn(1.25 + 0.2 * k, 0, 0)
		big = at(0.8 * k, 1.1 * k, -0.4 * k) * turn(0.7 * k, -0.5 * k, 0)
		stare = at(0, 0.1, -0.5 * k) * turn(-0.24 * k, math.sin(now * 5) * 0.12, 0)
		whole = turn(-0.08 * k, 0, 0)
	elseif state == Pose.Attack then
		local k = 1 - math.min(t / 0.35, 1)
		big = at(0, 0.5 * k, -1.6 * k) * turn(-0.7 * k, 0, 0)
		small = at(0, 0, -0.5 * k)
		whole = at(0, 0, -0.9 * k) * turn(-0.2 * k, 0, 0)
	elseif state == Pose.Windup then
		local k = math.min(t / 0.25, 1)
		big = at(0, 1.6 * k, 0.8 * k) * turn(1.4 * k, 0, 0)
		whole = at(math.sin(now * 60) * 0.07, -0.3 * k, 0.7 * k) * turn(0.14 * k, 0, 0)
	elseif state == Pose.Spin then
		shuffle = 1.3
		big = at(0, 0.9, 0) * turn(0.8 + math.sin(now * 26) * 0.2, 0, 0)
		stare = turn(0, -HALF * 0.9, 0)
		whole = at(math.sin(now * 50) * 0.08, math.abs(math.sin(now * 19)) * 0.35, 0)
	elseif state == Pose.Slash then
		shuffle = 1.6
		big = at(0, 1.2, 0) * turn(1.1 + math.sin(now * 30) * 0.25, 0, 0)
		small = at(0, 0.6, 0) * turn(0.4, 0, 0)
		stare = turn(0, -HALF * 0.9, 0)
		whole = at(0, math.abs(math.sin(now * 24)) * 0.5, 0) * turn(0, 0, -0.2)
	elseif state == Pose.Air then
		-- Tropieza y da la voltereta
		local k = math.min(t / 0.5, 1)
		shuffle = 1.6
		whole = at(0, 5.4 * k ^ 2 + math.sin(k * math.pi) * 1.4, 0) * turn(0, 0, math.pi * k)
	elseif state == Pose.Rest then
		-- Panza arriba, pataleando
		local k = math.max(1 - t / 0.3, 0)
		shuffle = 1.1
		big = at(-0.7, 0.2, 0.4) * turn(math.sin(now * 13) * 0.35, 0.6, -0.5)
		small = at(0.6, 0.2, 0.4) * turn(math.cos(now * 12) * 0.35, -0.5, 0.5)
		rod = turn(0.1, 0.5, 0)
		stare = at(0, -1.2, -1) * turn(-1.35, math.sin(now * 6) * 0.3, 0)
		whole = at(0, 5.4 + math.sin(k * math.pi) * 0.8, 0)
			* turn(math.sin(now * 3.4) * 0.07, 0, math.pi + math.sin(now * 5) * 0.12)
	elseif state == Pose.Stun then
		-- Una bota. Otra vez.
		local k = math.min(t / 0.25, 1)
		rod = turn(1.1, 0, 0)
		big = at(0.4 * k, -0.7 * k, 0.3 * k) * turn(-0.3 * k, 0, 0)
		small = at(0, 0.5 * k, 0) * turn(0.2 * k, 0.3 * k, 0)
		stare = turn(-0.22 * k, math.sin(now * 2.6) * 0.26, 0.12 * k)
		whole = at(0, -0.5 * k, 0) * turn(-0.06 * k, 0, 0)
	elseif state == Pose.Laugh then
		big = at(0, 0.7, 0) * turn(0.7 + math.sin(now * 21) * 0.2, 0, 0)
		stare = turn(0.2, 0, 0)
		whole = at(0, math.abs(math.sin(now * 13)) * 0.5, 0) * turn(0.12, 0, 0)
	elseif state == Pose.Charge then
		-- Las dos pinzas arriba, para golpear el suelo
		local k = 1 - (1 - math.min(t / 0.4, 1)) ^ 2
		big = at(0.2, 2 * k, 0.6 * k) * turn(1.9 * k, 0, 0)
		small = at(-0.2, 1.7 * k, 0.6 * k) * turn(1.6 * k, 0, 0)
		rod = turn(1 + 0.6 * k, 0, 0)
		whole = at(math.sin(now * 56) * 0.07 * k, 0.5 * k, 0.5 * k) * turn(0.24 * k, 0, 0)
	elseif state == Pose.Beat then
		local k = math.exp(-t * 5)
		big, small = at(0, -1 * k, -0.6 * k) * turn(-0.8 * k, 0, 0), at(0, -0.8 * k, -0.6 * k) * turn(-0.7 * k, 0, 0)
		whole = at(0, -0.8 * k, -0.4 * k) * turn(-0.2 * k, 0, 0)
	end

	for index = 1, 3 do
		for _, name in { "L", "R" } do
			local sign = if name == "L" then -1 else 1
			local phase = walk + index * 2.1 + (if name == "L" then 0 else math.pi)
			local stride = pace
			if shuffle > 0 then
				phase, stride = now * 25 + index * 2.1 + (if name == "L" then 0 else math.pi), shuffle
			end
			pose(
				view,
				`Leg{index}{name}`,
				turn(0, math.cos(phase) * 0.32 * stride, math.max(math.sin(phase), 0) * 0.5 * stride * sign)
			)
		end
	end
	pose(view, "ClawL", big)
	pose(view, "ClawR", small)
	pose(view, "Eyes", turn(0, -side * 0.7, 0) * stare)
	follow(view, "Rod", "ClawR", rod)
	if casts[view.Id] or state == Pose.Rest or state == Pose.Air then
		park(view, "Bait")
	else
		-- Cuelga de la punta y se bambolea
		local tip = (
			view.Base
			* (whole.Rotation + whole.Position * view.Scale)
			* view.Puppet.Bones.Rod.Pivot
			* view.Puppet.Bones.Rod.Pose
			* at(ROD_TIP * view.Scale)
		).Position
		pin(view, "Bait", at(tip) * turn(math.sin(now * 2.3) * 0.1, now * 0.8, math.cos(now * 1.9) * 0.1))
	end
	return whole * turn(0, side, 0)
end

local beat = 0
local function frame(view: View, dt: number, _now: number)
	beat += dt
	if beat < 0.07 then
		return
	end
	beat = 0
	local state = view.Pose
	if state == Pose.Slash or state == Pose.Spin then
		Fx.emit("Dust", view.Base.Position + v3(math.random(-4, 4), 0.6, math.random(-4, 4)), 2, nil, 1.6)
	elseif state == Pose.Rest and math.random() < 0.4 then
		Fx.emit("Star", Sculpt.point(view, v3(0, 7, -1)), 1)
	elseif state == Pose.Hidden and math.random() < 0.16 then
		Fx.emit("Spark", Sculpt.joint(view, "Bait", v3(0, -DROP - 1.1, 0) * view.Scale), 1, COIN) -- el cebo reluce
	end
end

local own: { [string]: (View, ...any) -> () } = {}

-- Rompe el suelo al salir.
function own.Burst(view)
	local spot = view.Base.Position
	Fx.bits(spot + UP * 2, 22, {
		Colors = { rgb(150, 132, 104), rgb(118, 104, 86), rgb(96, 80, 66) },
		Speed = 32,
		Up = 46,
		Size = 1.7,
		Life = 1.2,
		Floor = spot.Y,
	})
	Fx.emit("Dust", spot + UP, 12, nil, 2.4)
	Audio.play("Derrumbe", spot, 1, 1.1)
	CameraController.shakeFrom(spot, 0.7, 140)
end

function own.Cast(view, goal: Vector3, flight: number)
	throwLine(view, goal, flight)
	Audio.play("Latigazo", view.Center, 0.8, 1.25)
end

-- Ha picado alguien: el sedal va con esa persona hasta que la suelta.
function own.Hooked(view, userId: number, seconds: number)
	local cast = casts[view.Id]
	if not cast then
		return
	end
	local catch = Players:GetPlayerByUserId(userId)
	cast.Catch, cast.Until = catch, cast.Age + seconds
	Audio.play("Carraca", view.Center, 1.3, 1.1)
	if catch == Players.LocalPlayer then
		CameraController.shake(0.4)
	end
end

-- Se soltó, o la ha tirado al agua otra vez.
function own.Slack(view)
	casts[view.Id] = nil
end

-- No ha picado nadie: recoge una bota.
function own.Boot(view)
	local cast = casts[view.Id]
	if cast then
		cast.Boot, cast.Until = cast.Age, cast.Age + 1.9
		Audio.play("Goma", view.Center, 0.7, 0.8)
	end
end

-- Lo que marca la báscula.
function own.Weigh(_view, userId: number, words: string)
	local catch = Players:GetPlayerByUserId(userId)
	local body = catch and catch.Character and catch.Character.PrimaryPart
	if body then
		BossFx.write(body.Position + UP * 6, words, "Note", 40, 1.3)
		Audio.play("Campana", body.Position, 0.5, 2.6)
	end
end

function own.Slam(view)
	local spot = view.Base.Position + view.Base.LookVector * 5
	Fx.emit("Dust", spot + UP, 10, nil, 2.2)
	Audio.play("Anclazo", spot, 1, 1.2)
	CameraController.shakeFrom(spot, 0.7, 130)
end

function own.Fall(view)
	local spot = view.Base.Position
	Fx.emit("Dust", spot + UP, 12, nil, 2.4)
	Audio.play("Tablas", spot, 1.4, 0.7)
	CameraController.shakeFrom(spot, 0.5, 120)
end

return {
	{
		Species = "pescador",
		Face = { At = Vector3.new(0, 5, -0.8), Size = 6.6 },
		Behavior = "Angler",
		Voice = "Cangrejo",
		Pitch = 0.62,
		Exposed = "Hit him now!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
