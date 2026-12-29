--!strict
-- El Inquilino: un cangrejo ermitaño con una pinza grande y otra chica, la barriga blanda y rosada y cuatro casas (tonel,
-- cañón, campana y pato de hule). Las que aún no ha usado esperan en la arena: son huesos clavados en el mundo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Parent.Fx)
local Sculpt = require(script.Parent.Parent.Sculpt)

type View = Sculpt.View
type Kit = Sculpt.Kit

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local TAU, HALF = math.pi * 2, math.pi / 2
local dark, octagon, round, eyes = Sculpt.dark, Sculpt.octagon, Sculpt.round, Sculpt.eyes
local pose, place, pin, park = Sculpt.pose, Sculpt.place, Sculpt.pin, Sculpt.park
local ROCK, STONE, SKIN, METAL, RUST = Sculpt.ROCK, Sculpt.STONE, Sculpt.SKIN, Sculpt.METAL, Sculpt.RUST
local IVORY, INK = Sculpt.IVORY, Sculpt.INK

local RULES = BossConfig.inquilino
local HOUSES = { "Tonel", "Canon", "Campana", "Pato" }
-- Cómo está cada casa mientras espera: su centro respecto al suelo.
local WAITING = {
	at(0, 3.3, 0) * turn(0, 0.6, 0),
	at(0, 2.3, 0) * turn(0.3, 1.1, 0.12),
	at(0, 2.6, 0) * turn(0.42, 0.4, 0.2),
	at(0, 0.8, 0) * turn(0, 2.4, 0.08),
}
local WOOD, IRON, BRONZE, DUCK = rgb(124, 88, 58), rgb(66, 68, 74), rgb(124, 108, 66), rgb(222, 178, 58)
local DEBRIS = {
	{ WOOD, dark(WOOD, 0.3), rgb(104, 92, 82) },
	{ IRON, dark(IRON, 0.3), rgb(110, 96, 74) },
	{ BRONZE, dark(BRONZE, 0.3), rgb(86, 112, 98) },
	{ DUCK, IVORY },
}

local function build(k: Kit, variant: MonsterConfig.Variant)
	local main, light = variant.Body, variant.Accent
	local shade, pink = dark(main, 0.3), rgb(192, 128, 118)

	local body = k.Bone("Body", at(0, 2.1, -1.4))
	octagon(k, body, v3(4, 1.9, 3.4), at(0, 0.2, 0), main, ROCK)
	k.Add(body, v3(3, 0.7, 2.4), at(0, 1.3, -0.1), main:Lerp(light, 0.2), STONE)
	k.Add(body, v3(3.1, 0.7, 0.6), at(0, -0.1, -1.9), shade, STONE)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.42, 1, 0.34), at(side * 0.46, -0.8, -1.8) * turn(0.15, 0, side * 0.25), light, SKIN)
		k.Add(body, v3(0.18, 3.4, 0.18), at(side * 0.75, 1.9, -2.5) * turn(-0.85, 0, side * -0.4), shade, SKIN)
	end

	-- Los ojos, aparte: los estira para mirar y los esconde dentro de la casa.
	local look = k.Bone("Eyes", at(0, 3.1, -2.5))
	for _, side in { -1, 1 } do
		k.Add(look, v3(0.38, 1.9, 0.38), at(side * 0.8, 0.7, 0.1) * turn(0.05, 0, side * -0.06), main, STONE)
	end
	eyes(k, look, v3(0, 1.8, 0), 0.82, 1.1, shade)

	-- La pinza grande, para pegar, y la chica, para contar el alquiler
	local big = k.Bone("ClawL", at(-2, 2.2, -2.1))
	k.Add(big, v3(0.9, 0.9, 1.7), at(-0.3, 0, -0.5) * turn(0, 0.4, 0), light, SKIN)
	k.Add(big, v3(2.6, 2.3, 2.2), at(-0.9, 0.2, -2), main, ROCK)
	k.Add(big, v3(1.2, 1.5, 2.2), at(-1.5, 0.5, -4), main, ROCK)
	k.Add(big, v3(1.5, 1.2, 1.5), at(-1.5, 0.5, -5.7) * turn(0, 0, HALF), shade, Sculpt.ROCK_WEDGE)
	k.Add(big, v3(0.8, 1, 1.7), at(0, -0.1, -3.7), dark(main, 0.1), STONE)
	k.Add(big, v3(1, 0.8, 1.2), at(0, -0.1, -5) * turn(0, 0, -HALF), shade, Sculpt.ROCK_WEDGE)
	for index = 0, 2 do
		k.Add(
			big,
			v3(0.5, 0.6, 0.5),
			at(-1.9, 1.5 - index * 0.1, -1.3 - index * 0.95) * turn(0.7, 0, 0.5),
			light,
			STONE
		)
	end
	local small = k.Bone("ClawR", at(2, 2, -2.1))
	k.Add(small, v3(0.7, 0.7, 1.5), at(0.2, 0, -0.5) * turn(0, -0.4, 0), light, SKIN)
	k.Add(small, v3(1.3, 1.1, 1.3), at(0.6, 0, -1.7), light, ROCK)
	k.Add(small, v3(0.5, 0.6, 1.3), at(0.9, 0.15, -2.9), dark(light, 0.2), STONE)
	k.Add(small, v3(0.4, 0.5, 1.1), at(0.25, -0.05, -2.8), dark(light, 0.2), STONE)

	for index = 1, 3 do
		for _, side in { -1, 1 } do
			local name = "Leg" .. index .. (if side < 0 then "L" else "R")
			local leg = k.Bone(name, at(side * 1.8, 1.8, -1.9 + index * 0.8) * turn(0, side * (0.5 - index * 0.35), 0))
			k.Add(leg, v3(2, 0.5, 0.56), at(side * 0.8, 0.25, 0) * turn(0, 0, side * 0.4), main, STONE)
			k.Add(leg, v3(0.42, 2.3, 0.42), at(side * 1.75, -0.7, 0) * turn(0, 0, side * 0.24), shade, STONE)
		end
	end

	-- La barriga al aire, con su parche
	local tail = k.Bone("Tail", at(0, 2.1, 0.4))
	k.Add(tail, v3(2.5, 2.1, 1.9), at(0, 0.1, 0.8), pink, SKIN)
	k.Add(tail, v3(2, 1.7, 1.6), at(0.15, 0.6, 2.2) * turn(0.3, 0, 0), pink:Lerp(IVORY, 0.12), SKIN)
	k.Add(tail, v3(1.4, 1.2, 1.3), at(0.35, 1.3, 3.2) * turn(0.7, 0.2, 0), pink, SKIN)
	k.Add(tail, v3(0.8, 0.8, 0.9), at(0.5, 2, 3.6) * turn(1.1, 0.3, 0), pink:Lerp(IVORY, 0.12), SKIN)
	k.Add(tail, v3(0.9, 0.12, 0.9), at(-0.4, 1.18, 0.9) * turn(0, 0.5, 0), rgb(94, 118, 142), Sculpt.CLOTH)

	-- Tonel: la boca, hacia delante
	local barrel = k.Bone("Tonel", at(0, 3.4, 1.7))
	round(k, barrel, v3(5.9, 5.9, 6.6), at(), WOOD, Sculpt.PLANKS)
	round(k, barrel, v3(6.7, 6.7, 3), at(), dark(WOOD, 0.06), Sculpt.PLANKS)
	for _, z in { -2.3, 2.3 } do
		round(k, barrel, v3(6.4, 6.4, 0.5), at(0, 0, z), rgb(94, 72, 60), RUST)
	end
	k.Add(barrel, v3(0.3, 5.2, 5.2), at(0, 0, 3.3) * turn(0, HALF, 0), dark(WOOD, 0.35), Sculpt.PORTHOLE)
	k.Add(barrel, v3(0.3, 5.2, 5.2), at(0, 0, -3.3) * turn(0, HALF, 0), INK, Sculpt.PORTHOLE)

	-- Cañón: apunta por encima de sus ojos
	local cannon = k.Bone("Canon", at(0, 6.6, 0.6))
	round(k, cannon, v3(3.5, 3.5, 7.4), at(0, 0, -0.4), IRON, METAL)
	round(k, cannon, v3(4.2, 4.2, 1.5), at(0, 0, 3.4), dark(IRON, 0.2), METAL)
	round(k, cannon, v3(4.3, 4.3, 0.9), at(0, 0, -4), dark(IRON, 0.12), METAL)
	k.Add(cannon, v3(1.3, 1.3, 1.3), at(0, 0, 4.7) * turn(0.6, 0.6, 0), dark(IRON, 0.25), METAL)
	k.Add(cannon, v3(0.3, 2.9, 2.9), at(0, 0, -4.42) * turn(0, HALF, 0), INK, Sculpt.PORTHOLE)
	table.insert(k.Puppet.Lamps, Sculpt.last(k))
	k.Add(cannon, v3(5.4, 0.8, 0.8), at(0, -0.4, 0.8), dark(IRON, 0.2), METAL)

	-- Campana: se mete debajo y asoma los ojos
	local bell = k.Bone("Campana", at(0, 6.4, -0.2))
	octagon(k, bell, v3(7.2, 1, 7.2), at(0, -3, 0), dark(BRONZE, 0.15), METAL)
	octagon(k, bell, v3(6.2, 2.8, 6.2), at(0, -1.4, 0), BRONZE, METAL)
	octagon(k, bell, v3(5, 2.2, 5), at(0, 0.8, 0), BRONZE, METAL)
	k.Add(bell, v3(3.4, 0.9, 3.4), at(0, 2.2, 0), rgb(96, 112, 88), METAL)
	k.Add(bell, v3(1.5, 1.3, 0.5), at(0, 3.1, 0), dark(BRONZE, 0.3), METAL)

	-- Pato de hule, bastante más chico que él
	local duck = k.Bone("Pato", at(0, 4.1, 2.2))
	k.Add(duck, v3(1.9, 1.3, 2.6), at(0, 0, 0), DUCK)
	k.Add(duck, v3(1.2, 1.1, 1.2), at(0, 1.05, -0.8), DUCK)
	k.Add(duck, v3(0.7, 0.26, 0.6), at(0, 0.95, -1.6), rgb(214, 112, 46))
	k.Add(duck, v3(1, 0.7, 0.8), at(0, 0.5, 1.4) * turn(0.5, 0, 0), DUCK)
	for _, side in { -1, 1 } do
		k.Add(duck, v3(0.14, 0.24, 0.24), at(side * 0.6, 1.2, -1.1), INK)
	end

	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 3, 0.8) * k.Scale,
		Radius = 2.6 * k.Scale,
		Poses = { Pose.Rest, Pose.Cower, Pose.Flee },
	})
	k.Puppet.Height = 9.5 * k.Scale
end

local LIMBS = { "ClawL", "ClawR", "Leg1L", "Leg1R", "Leg2L", "Leg2R", "Leg3L", "Leg3R", "Tail" }

-- Lo que esconde dentro de la casa.
local function tuck(view: View)
	for _, name in LIMBS do
		park(view, name)
	end
end

local function animate(view: View, t: number, walk: number, now: number): CFrame
	local look, state = view.Look, view.Pose
	local home = view.Holder:GetAttribute("Home")
	for index, name in HOUSES do
		if index == look then
			pose(view, name, CFrame.identity)
		elseif index > look and typeof(home) == "Vector3" then
			local angle = RULES.HouseSpots[index] * TAU
			local spot = home + v3(math.cos(angle), 0, math.sin(angle)) * RULES.HouseReach
			local stand = WAITING[index]
			pin(view, name, at(spot) * (stand.Rotation + stand.Position * view.Scale))
		else
			park(view, name)
		end
	end

	local barrel, cannon, bell = look == 1, look == 2, look == 3
	local pace = math.clamp(view.Speed / 26, 0, 1.4)
	for index = 1, 3 do
		for _, side in { "L", "R" } do
			local phase = walk + index * 2.1 + (if side == "L" then 0 else math.pi)
			local sign = if side == "L" then -1 else 1
			pose(
				view,
				"Leg" .. index .. side,
				turn(0, math.cos(phase) * 0.34 * pace, math.max(math.sin(phase), 0) * 0.5 * pace * sign)
			)
		end
	end
	local bob = math.abs(math.sin(walk)) * 0.3 * pace
	local big, small = turn(math.sin(now * 2.2) * 0.1, 0, 0), turn(math.sin(now * 2.7) * 0.12, 0, 0)
	-- Debajo del cañón o de la campana, los ojos van bajos y hacia delante.
	local rest = if cannon then at(0, -0.7, -0.9) elseif bell then at(0, -1.6, -2.2) else CFrame.identity
	local stare = rest * turn(math.sin(now * 1.7) * 0.05, math.sin(now * 1.1) * 0.16, 0)
	pose(view, "Body", CFrame.identity)
	pose(view, "Tail", turn(math.sin(now * 3) * 0.06, math.sin(now * 2.1) * 0.1, 0))
	local whole = at(0, bob, 0) * turn(0, 0, math.sin(walk) * 0.05 * pace)

	if state == Pose.Hidden then
		-- Dormido en el tonel: solo asoman los ojos, que parpadean.
		tuck(view)
		pose(view, "Body", at(0, 0.6, 3))
		local peek = if now % 4.2 < 0.16 then -1.4 else 0
		pose(view, "Eyes", at(0, -0.6 + peek, 0.6) * turn(0, math.sin(now * 0.8) * 0.3, 0))
		return at(0, -0.1, 0)
	elseif state == Pose.Cower then
		-- Se tapa como puede.
		pose(view, "ClawL", at(0.6, 0.2, 2.4) * turn(0, 0.3, 0) * turn(0, math.pi, 0))
		pose(view, "ClawR", at(-0.4, 0.4, 1.8) * turn(0, -0.3, 0) * turn(0, math.pi, 0))
		pose(view, "Eyes", rest * at(0, 0.5, 0) * turn(0, math.sin(now * 9) * 0.5, 0))
		return at(math.sin(now * 46) * 0.12, 0.1, 0)
	elseif state == Pose.Flee then
		pose(view, "ClawL", at(0.8, 1.6, 1.2) * turn(1.9 + math.sin(now * 22) * 0.4, 0, 0))
		pose(view, "ClawR", at(-0.6, 1.6, 1.2) * turn(1.9 - math.sin(now * 22) * 0.4, 0, 0))
		pose(view, "Tail", turn(math.sin(now * 19) * 0.25, math.sin(now * 15) * 0.3, 0))
		pose(view, "Eyes", at(0, 0.5, 0) * turn(-0.2, math.sin(now * 6) * 0.6, 0))
		return at(0, math.abs(math.sin(now * 17)) * 0.8, 0) * turn(-0.12, 0, math.sin(now * 17) * 0.12)
	elseif state == Pose.Roll and barrel then
		-- De lado y dando vueltas: dentro no se ve nada.
		tuck(view)
		park(view, "Body")
		park(view, "Eyes")
		place(view, "Tonel", at(0, 3.35, 0) * turn(-t * 98 / (3.35 * view.Scale), 0, 0) * turn(0, HALF, 0))
		return CFrame.identity
	elseif state == Pose.Spin and barrel then
		tuck(view)
		pose(view, "Body", at(0, 0.6, 3))
		pose(view, "Eyes", at(0, -0.9, 0.8))
		local quick = math.min(t / 0.25, 1)
		place(view, "Tonel", at(0, 3.4 + math.abs(math.sin(now * 20)) * 0.4, 1.7) * turn(0, 0, t * 16 * quick))
		return at(math.sin(now * 60) * 0.1, 0, 0)
	elseif state == Pose.Windup then
		local k = math.min(t / 0.25, 1)
		big = at(0, 1.6 * k, 0.8 * k) * turn(1.5 * k, 0, 0)
		whole = at(math.sin(now * 60) * 0.08, -0.3 * k, 0.8 * k) * turn(0.16 * k, 0, 0)
	elseif state == Pose.Attack then
		local k = 1 - math.min(t / 0.35, 1)
		if cannon then
			-- El cañonazo lo echa hacia atrás.
			pose(view, "Canon", at(0, 0.3 * k, 1.9 * k) * turn(0.2 * k, 0, 0))
			whole = at(0, 0, 1.1 * k) * turn(0.12 * k, 0, 0)
		else
			big = at(0, -0.6 * k, -1.4 * k) * turn(-0.8 * k, 0, 0)
			whole = at(0, 0, -1 * k) * turn(-0.2 * k, 0, 0)
		end
	elseif state == Pose.Aim then
		local k = math.min(t / 0.3, 1)
		whole = at(0, -0.35 * k, 0.4 * k)
		if cannon then
			pose(view, "Canon", turn(0.12 * k + math.sin(now * 30) * 0.015, 0, 0))
		end
	elseif state == Pose.Charge then
		local k = math.min(t / 0.5, 1)
		whole = at(math.sin(now * 70) * 0.1 * k, -0.3 * k, 0)
		if bell then
			pose(view, "Campana", at(0, 1.1 * k, 0) * turn(math.sin(now * 40) * 0.05, 0, 0))
		end
	elseif state == Pose.Beat then
		-- Campanada: el bronce se balancea y él encoge los ojos.
		local swing = math.exp(-t * 2.4)
		pose(
			view,
			"Campana",
			at(0, 0.5 * swing, 0) * turn(math.cos(t * 13) * 0.24 * swing, 0, math.sin(t * 13) * 0.3 * swing)
		)
		stare = rest * at(0, -0.5 * swing, 0.3 * swing)
		whole = at(0, -0.5 * swing, 0)
	elseif state == Pose.Air then
		tuck(view)
		whole = if cannon then turn(t * -2.4, 0, 0) else turn(math.sin(t * 5) * 0.35, 0, 0)
	elseif state == Pose.Roar then
		local k = math.min(t / 0.25, 1)
		big = at(0, 1.8 * k, 0.4) * turn(1.3 * k + math.sin(now * 24) * 0.15, 0, -0.3 * k)
		small = at(0, 1.4 * k, 0.4) * turn(1.3 * k + math.sin(now * 27) * 0.15, 0, 0.3 * k)
		whole = at(0, 0.6 * k + math.sin(now * 40) * 0.08, 0) * turn(0.18 * k, 0, 0)
	elseif state == Pose.Rest then
		-- Mareado: los ojos dan vueltas y las patas no lo sostienen.
		local k = 1 - (1 - math.min(t / 0.4, 1)) ^ 3
		stare = rest
			* at(math.cos(now * 7) * 0.35, 0.3 + math.sin(now * 7) * 0.25, -0.3)
			* turn(0, 0, math.sin(now * 7) * 0.3)
		big, small =
			at(-0.6 * k, -1.1 * k, 0.2) * turn(-0.2, 0.7 * k, 0), at(0.6 * k, -1 * k, 0.2) * turn(-0.2, -0.7 * k, 0)
		whole = at(0, -0.8 * k, 0) * turn(math.sin(now * 3.1) * 0.1, 0, math.cos(now * 2.6) * 0.14)
		if barrel then
			pose(view, "Tonel", at(0.5 * k, 0.4 * k, 0.9 * k) * turn(0.5 * k, 0.3 * k, 0))
		elseif cannon then
			pose(view, "Canon", at(0, -0.4 * k, 1.6 * k) * turn(0.7 * k, 0.2, 0))
		elseif bell then
			pose(view, "Campana", at(0.4, 0.9 * k, 1.2 * k) * turn(0.55 * k, 0, 0.2 * k))
		end
	end
	pose(view, "ClawL", big)
	pose(view, "ClawR", small)
	pose(view, "Eyes", stare)
	return whole
end

local beat = 0
local function frame(view: View, dt: number, _now: number)
	beat += dt
	if beat < 0.07 then
		return
	end
	beat = 0
	if view.Pose == Pose.Roll or view.Pose == Pose.Flee then
		Fx.emit("Dust", view.Base.Position + v3(0, 0.6, 0), 2, nil, 1.6)
	elseif view.Pose == Pose.Rest and math.random() < 0.4 then
		Fx.emit("Star", Sculpt.point(view, v3(0, 7, -2)), 1)
	end
end

local own: { [string]: (View, ...any) -> () } = {}

-- Se le rompe la casa.
function own.Break(view, spot: Vector3, house: number)
	local colors = DEBRIS[house] or DEBRIS[1]
	local center = spot + v3(0, 4 * view.Scale, 0)
	Fx.bits(center, 26, { Colors = colors, Speed = 40, Up = 46, Size = 2, Life = 1.3, Floor = spot.Y })
	Fx.emit("Smoke", center, 14, nil, 2.4)
	Audio.play(if house == 1 then "Astillas" elseif house == 3 then "Campana" else "Anclazo", center, 1.4)
	CameraController.shakeFrom(center, 0.9, 160)
end

function own.Roll(view, on: boolean)
	if on then
		Audio.play("Barril", view.Center, 1)
	end
end

function own.Muzzle(view, size: number)
	local spot = Sculpt.point(view, v3(0, 6.6, -5))
	Fx.flash(CFrame.lookAlong(spot, view.Base.LookVector), 2.4 * size, rgb(255, 190, 90))
	Fx.emit("Smoke", spot, math.ceil(5 * size), nil, 1.4 * size)
	Audio.play("Canonazo", spot, 0.6 + size * 0.3, 1.15 - size * 0.08)
	CameraController.shakeFrom(spot, 0.22 * size, 120)
end

function own.Note(view, index: number)
	Audio.play("Campana", view.Center, 0.7, 1.7 + index % 4 * 0.24)
end

function own.Squeak(view)
	Audio.play("Pato", view.Center, 1, 0.9 + math.random() * 0.4)
end

return {
	{
		Species = "inquilino",
		Face = { At = Vector3.new(0, 3.9, -2), Size = 6.2 },
		Behavior = "Tenant",
		Voice = "Rey",
		Pitch = 1.25,
		Exposed = "Hit him now!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
