--!strict
-- El Gran Pulpini: un pulpo mago con chistera, monóculo, bigote y capa. En un tentáculo lleva la varita; en otro, las cartas.
-- También están aquí sus trucos: la chistera de los vasos y los dobles, que son él con la chistera al revés.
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
local dark, octagon, eyes = Sculpt.dark, Sculpt.octagon, Sculpt.eyes
local pose, place = Sculpt.pose, Sculpt.place
local HIDE, SKIN, FUR, CLOTH, METAL = Sculpt.HIDE, Sculpt.SKIN, Sculpt.FUR, Sculpt.CLOTH, Sculpt.METAL
local IVORY, INK = Sculpt.IVORY, Sculpt.INK

local FELT, BAND, LINING, GOLD = rgb(44, 40, 54), rgb(140, 46, 52), rgb(134, 40, 50), rgb(190, 150, 74)
local MAGIC, CARDS = rgb(140, 84, 190), { IVORY, rgb(168, 56, 54), rgb(56, 54, 66) }

-- La chistera, de pie sobre el ala. Sirve de sombrero y de vaso.
local function hat(k: Kit, bone: Sculpt.Bone, brim: number, tall: number, upside: boolean)
	local function y(height: number): number
		return if upside then tall + 0.4 - height else height
	end
	octagon(k, bone, v3(brim, 0.42, brim), at(0, y(0.2), 0), FELT, FUR)
	octagon(k, bone, v3(brim * 0.68, tall, brim * 0.68), at(0, y(0.3 + tall / 2), 0), FELT, FUR)
	octagon(k, bone, v3(brim * 0.72, tall * 0.2, brim * 0.72), at(0, y(0.45 + tall * 0.12), 0), BAND, CLOTH)
end

local LEGS = { "Leg1L", "Leg1R", "Leg2L", "Leg2R" }

local function draw(k: Kit, variant: MonsterConfig.Variant, upside: boolean)
	local main, light = variant.Body, variant.Accent
	local shade = dark(main, 0.22)

	local body = k.Bone("Body", at(0, 3.4, 0))
	octagon(k, body, v3(4, 3.3, 3.8), at(0, 1.8, 0.35), main, HIDE)
	octagon(k, body, v3(3, 1.2, 2.9), at(0, 3.7, 0.35), dark(main, 0.08), HIDE)
	k.Add(body, v3(3.2, 1.6, 2.4), at(0, 0.3, -0.7), main:Lerp(light, 0.16), SKIN)
	octagon(k, body, v3(4.2, 0.9, 4), at(0, -0.6, 0.1), shade, SKIN)
	-- Pechera, pajarita y botón
	k.Add(body, v3(1.8, 1.3, 0.4), at(0, -0.6, -2.02), rgb(214, 208, 194), CLOTH)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.85, 0.62, 0.36), at(side * 0.48, 0.05, -2.18) * turn(0, 0, side * 0.32), BAND, CLOTH)
		-- El bigote, con la punta rizada
		k.Add(body, v3(1.25, 0.34, 0.4), at(side * 0.68, 0.98, -2.12) * turn(0, 0, side * -0.18), INK, FUR)
		k.Add(body, v3(0.34, 0.72, 0.36), at(side * 1.36, 1.24, -2.06) * turn(0, 0, side * -0.4), INK, FUR)
	end
	k.Add(body, v3(0.34, 0.34, 0.2), at(0, 0.05, -2.36), GOLD)
	eyes(k, body, v3(0, 2.05, -1.72), 0.9, 1.05, shade)
	-- El monóculo: aro por detrás del ojo y cadenita
	k.Add(body, v3(0.2, 1.75, 1.75), at(0.9, 2.05, -1.62) * turn(0, HALF, 0), GOLD, Sculpt.DISC)
	k.Add(body, v3(0.12, 1.9, 0.12), at(1.72, 1.05, -1.66) * turn(0, 0, -0.16), GOLD, METAL)

	local top = k.Bone("Hat", at(0, 7.45, 0.3))
	hat(k, top, 4.2, 2.9, upside)
	if not upside then
		k.Add(top, v3(0.8, 1.2, 0.12), at(1.15, 1.2, -1.45) * turn(0, 0, -0.3), IVORY)
	end

	-- La capa, roja por dentro y con el cuello alto
	local cape = k.Bone("Cape", at(0, 5.5, 2.1))
	k.Add(cape, v3(4.8, 5, 0.3), at(0, -2.2, 0.5) * turn(-0.14, 0, 0), FELT, CLOTH)
	k.Add(cape, v3(4.4, 4.8, 0.2), at(0, -2.2, 0.24) * turn(-0.14, 0, 0), LINING, CLOTH)
	for _, side in { -1, 1 } do
		k.Add(cape, v3(1.5, 2.1, 0.3), at(side * 2, 0.5, -0.4) * turn(0, side * 0.6, side * -0.2), LINING, CLOTH)
	end

	-- Los dos tentáculos de trabajar, con guantes blancos
	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * 2, 3.7, -0.4))
		k.Add(arm, v3(0.95, 0.95, 1.9), at(side * 0.45, 0, -0.8) * turn(0, side * -0.45, 0), main, HIDE)
		k.Add(arm, v3(0.8, 0.8, 1.7), at(side * 0.95, 0.2, -2.3) * turn(0.25, side * -0.1, 0), shade, HIDE)
		k.Add(arm, v3(1, 1, 1), at(side * 1, 0.55, -3.4) * turn(0.3, 0, 0), rgb(214, 208, 194), CLOTH)
		if side < 0 then
			for index = -1, 1 do
				k.Add(
					arm,
					v3(0.95, 1.4, 0.1),
					at(-1 + index * 0.42, 1.5 - math.abs(index) * 0.14, -3.65 + index * 0.06)
						* turn(0, 0, index * -0.34),
					if index == 0 then IVORY else rgb(206, 196, 178)
				)
			end
			k.Add(arm, v3(0.36, 0.36, 0.12), at(-1, 1.5, -3.75) * turn(0, 0, HALF / 2), CARDS[2])
		else
			k.Add(arm, v3(0.24, 0.24, 2.7), at(1, 1.4, -4.3) * turn(0.75, 0, 0), INK)
			k.Add(arm, v3(0.3, 0.3, 0.55), at(1, 2.4, -5.35) * turn(0.75, 0, 0), IVORY, Sculpt.NEON)
		end
	end

	-- Los cuatro de estar de pie
	for index, name in LEGS do
		local side = if index % 2 == 1 then -1 else 1
		local front = if index <= 2 then -1 else 1
		local leg = k.Bone(name, at(side * 1.25, 2.6, front * 0.9) * turn(0, side * front * -0.5, 0))
		k.Add(leg, v3(1.25, 2, 1.25), at(side * 0.5, -0.9, 0) * turn(0, 0, side * 0.4), main, HIDE)
		k.Add(leg, v3(2.2, 0.85, 1.05), at(side * 1.7, -2.1, 0), shade, HIDE)
		k.Add(leg, v3(1.1, 0.7, 0.8), at(side * 3, -1.75, 0) * turn(0, 0, side * 0.7), light, SKIN)
	end

	k.Puppet.Height = 11.5 * k.Scale
end

local function build(k: Kit, variant: MonsterConfig.Variant)
	draw(k, variant, false)
	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 4.6, -1) * k.Scale,
		Radius = 2.7 * k.Scale,
		Poses = { Pose.Rest },
	})
end

local function buildDouble(k: Kit, variant: MonsterConfig.Variant)
	draw(k, variant, true)
end

local function buildCup(k: Kit, _variant: MonsterConfig.Variant)
	local bone = k.Bone("Body", at())
	hat(k, bone, 6.4, 4.8, false)
	k.Add(bone, v3(4.5, 0.3, 4.5), at(0, 5.2, 0), dark(FELT, 0.4), CLOTH)
	for index = 0, 1 do
		k.Add(bone, v3(1.3, 1.3, 0.16), at(0, 3.1, -2.26) * turn(0, 0, index * HALF / 2), GOLD, METAL)
	end
	k.Puppet.Height = 6.5 * k.Scale
end

-- Animación -----------------------------------------------------------------------------------------------

local function animate(view: View, t: number, walk: number, now: number): CFrame
	local state = view.Pose
	local wave = math.sin(now * 2.2)
	local left: CFrame = turn(0.15 + wave * 0.12, 0, 0)
	local right: CFrame = turn(0.2 + math.sin(now * 2.7) * 0.14, 0, math.sin(now * 1.9) * 0.1)
	local cape: CFrame = turn(0.06 + math.sin(now * 1.8) * 0.05, 0, 0)
	local top: CFrame = turn(0, 0, math.sin(now * 1.3) * 0.04)
	local whole: CFrame = at(0, math.sin(now * 2.6) * 0.14, 0) * turn(0, 0, wave * 0.025)
	pose(view, "Body", CFrame.identity)
	local pace = math.clamp(view.Speed / 26, 0, 1.3)
	for index, name in LEGS do
		local side = if index % 2 == 1 then -1 else 1
		local curl = math.sin(now * 2.4 + index * 1.7) * 0.07
		pose(view, name, turn(math.sin(walk + index * HALF) * 0.4 * pace, curl, side * math.abs(curl)))
	end

	if state == Pose.Hidden then
		-- Echando la siesta: la chistera sobre los ojos
		local breath = math.sin(now * 1.5)
		top = at(0, -1.7 + breath * 0.08, -0.9) * turn(-0.35, 0, 0.08)
		left = turn(-0.7, 0.5, 0)
		right = turn(-0.7, -0.5, 0)
		whole = at(0, -0.7 + breath * 0.06, 0)
	elseif state == Pose.Bow then
		-- Se quita la chistera y se inclina
		local k = math.min(t / 0.35, 1)
		left = at(0, 0, 0) * turn(-0.2 * k, 0.9 * k, 0)
		right = turn(0.4 * k, -0.7 * k, 0)
		top = at(2.6 * k, -2.6 * k, -3.4 * k) * turn(-1.4 * k, 0, -0.3 * k)
		cape = turn(0.5 * k, 0, 0)
		whole = at(0, -0.4 * k, 0.4 * k) * turn(-0.45 * k, 0, 0)
	elseif state == Pose.Roar then
		-- ¡Tachán!
		local k = math.min(t / 0.18, 1)
		left = at(0, 1 * k, 0.6 * k) * turn(1.5 * k + math.sin(now * 22) * 0.08, 0.9 * k, 0)
		right = at(0, 1 * k, 0.6 * k) * turn(1.5 * k + math.sin(now * 25) * 0.08, -0.9 * k, 0)
		cape = turn(0.75 * k + math.sin(now * 16) * 0.06, 0, 0)
		top = at(0, 1.6 * math.max(math.sin(math.min(t / 0.6, 1) * math.pi), 0), 0)
		whole = at(0, 0.5 * k, 0) * turn(0.16 * k, 0, 0)
	elseif state == Pose.Cast then
		-- Dibuja círculos con la varita
		local k = math.min(t / 0.2, 1)
		right = at(0, 0.9 * k, 0) * turn((0.9 + math.sin(now * 14) * 0.35) * k, math.cos(now * 14) * 0.4 * k, 0)
		left = turn(0.75 * k, 0.35 * k, 0)
		cape = turn(0.3 * k, 0, 0)
		whole = at(0, 0.2 * k, 0) * turn(0.08 * k, 0, math.sin(now * 7) * 0.04)
	elseif state == Pose.Throw then
		-- Barre con la mano de las cartas
		local k = math.min(t / 0.16, 1)
		left = at(0, 0.6, 0) * turn(0.5, 1.1 - 2.1 * k, 0)
		right = turn(0.3, -0.5, 0)
		cape = turn(0.35, (1 - k) * 0.3, 0)
		whole = turn(-0.08, 0.45 - 0.8 * k, 0)
	elseif state == Pose.Spin then
		local k = math.min(t / 0.4, 1)
		left = turn(0.5, 1.2 * k, 0)
		right = turn(0.5, -1.2 * k, 0)
		cape = turn(1.05 * k, 0, 0)
		whole = at(0, 0.6 * k, 0) * turn(0, t * (6 + 8 * k), 0)
	elseif state == Pose.Laugh then
		local shake = math.abs(math.sin(now * 15))
		left = turn(-0.5, -0.5, 0)
		right = turn(-0.5, 0.5, 0)
		top = at(0, shake * 0.5, 0) * turn(0, 0, 0.1)
		whole = at(0, shake * 0.45, 0) * turn(0.26 + shake * 0.06, 0, 0)
	elseif state == Pose.Charge then
		local k = math.min(t / 0.3, 1)
		left = at(0, 1.1 * k, 0.8 * k) * turn(1.7 * k + math.sin(now * 50) * 0.02, 0.35 * k, 0)
		right = at(0, 1.1 * k, 0.8 * k) * turn(1.7 * k + math.sin(now * 47) * 0.02, -0.35 * k, 0)
		cape = turn(0.5 * k, 0, 0)
		whole = at(0, -0.2 * k, 0.3 * k) * turn(0.14 * k, 0, 0)
	elseif state == Pose.Attack then
		local k = 1 - math.min(t / 0.4, 1)
		left = turn(-0.5 * k, 0, 0)
		right = turn(-0.5 * k, 0, 0)
		cape = turn(0.9 * k, 0, 0)
		whole = at(0, -0.5 * k, -0.4 * k) * turn(-0.24 * k, 0, 0)
	elseif state == Pose.Dive or state == Pose.Air then
		-- De cabeza a la chistera
		left = turn(1.7, 0.2, 0)
		right = turn(1.7, -0.2, 0)
		cape = turn(1.1, 0, 0)
		whole = turn(-math.min(t / 0.6, 1) * 2.6, 0, 0)
	elseif state == Pose.Rest then
		-- Pillado: panza arriba, con la chistera rodando a un lado
		local k = 1 - (1 - math.min(t / 0.4, 1)) ^ 3
		local dizzy = math.sin(now * 5)
		left = turn(0.2, 1.1 * k + dizzy * 0.1, 0)
		right = turn(0.2, -1.1 * k + dizzy * 0.1, 0)
		cape = turn(-0.1, 0, 0)
		whole = at(0, -0.9 * k, 0) * turn(0.32 * k, math.sin(now * 2.2) * 0.1, math.cos(now * 2.6) * 0.12)
		for index, name in LEGS do
			local side = if index % 2 == 1 then -1 else 1
			pose(view, name, turn(0, 0, side * (0.55 * k + math.sin(now * 6 + index) * 0.08)))
		end
	end
	pose(view, "ArmL", left)
	pose(view, "ArmR", right)
	pose(view, "Cape", cape)
	if state == Pose.Rest then
		local k = math.min(t / 0.35, 1)
		place(view, "Hat", at(-3.6 * k, 7.45 * (1 - k) + 1.6, 2.4 * k) * turn(0, now * 0.6, 1.45 * k))
	else
		pose(view, "Hat", top)
	end
	return whole
end

-- Los vasos dan saltitos al cambiarse.
local function animateCup(view: View, _t: number, _walk: number, now: number): CFrame
	pose(view, "Body", CFrame.identity)
	local pace = math.clamp(view.Speed / 40, 0, 1)
	local hop = math.abs(math.sin(now * 16 + view.Id))
	return at(0, hop * 0.5 * pace, 0) * turn(-0.14 * pace, 0, math.sin(now * 16 + view.Id) * 0.12 * pace)
end

local dust = 0
local function frame(view: View, dt: number, _now: number)
	dust += dt
	if dust < 0.08 then
		return
	end
	dust = 0
	if view.Pose == Pose.Cast or view.Pose == Pose.Charge or view.Pose == Pose.Spin then
		Fx.emit("Star", Sculpt.point(view, v3(3, 6.4, -5)), 1, MAGIC, 0.8)
	elseif view.Pose == Pose.Rest and math.random() < 0.5 then
		Fx.emit("Star", Sculpt.point(view, v3(0, 9, -0.5)), 1)
	end
end

-- Efectos ---------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}

local function shower(spot: Vector3, count: number, speed: number)
	Fx.bits(spot, count, { Colors = CARDS, Speed = speed, Up = speed, Size = 0.8, Life = 1, Gravity = 60 })
end

-- La nube de humo de los magos.
function own.Poof(_view, spot: Vector3)
	local center = spot + UP * 5
	Fx.emit("Smoke", center, 16, rgb(168, 150, 184), 2.6)
	Fx.emit("Star", center, 10, MAGIC, 1.4)
	Fx.sphere(center, 1, 8, MAGIC, 0.3, 0.45)
	Audio.play("Humo", center, 1)
end

function own.Flick(view)
	Audio.play("Cartas", view.Center, 1)
end

function own.Swap(_view, here: Vector3, there: Vector3)
	for _, spot in { here, there } do
		Fx.sphere(spot + UP * 4, 1, 9, MAGIC, 0.4, 0.35)
		Fx.emit("Star", spot + UP * 4, 14, MAGIC, 1.6)
	end
	Fx.bolt(here + UP * 4, there + UP * 4, rgb(190, 140, 226), 0.35, 1)
	Audio.play("Magia", there, 1.2)
	Audio.play("Humo", here, 0.8, 1.2)
end

-- Medio escenario salta por los aires, justo hasta la raya.
function own.Saw(view, home: Vector3, way: Vector3)
	local side = v3(-way.Z, 0, way.X)
	local reach = 58
	Fx.beam(home - side * reach + UP * 1.5, home + side * reach + UP * 1.5, IVORY, 2.4, 0.4)
	for index = 1, 12 do
		local along, across = math.random() * reach * 0.85 + 4, (math.random() * 2 - 1) * reach * 0.8
		local spot = home + way * along + side * across
		if (spot - home).Magnitude < reach then
			task.delay(index * 0.015, function()
				Fx.emit("Smoke", spot + UP * 2, 4, nil, 2.6)
				shower(spot + UP, 3, 34)
			end)
		end
	end
	Audio.play("Serrucho", home, 1.2)
	Audio.play("Explosion", home + way * 24, 1, 0.8)
	CameraController.shakeFrom(home, 0.8, 170)
	view.TiltSpeed += Vector2.new(0, 3)
end

function own.Shuffle(_view, spot: Vector3)
	Audio.play("Barajar", spot, 1, 0.9 + math.random() * 0.2)
	Fx.emit("Dust", spot + UP, 4, nil, 2)
end

-- Esa no era.
function own.Wrong(view, spot: Vector3)
	BossFx.write(spot + UP * 10, "WRONG ONE!", "Bad", 46, 1.2)
	Audio.play("Risa", view.Center, 1.2)
	shower(spot + UP * 5, 12, 26)
end

function own.Tada(view)
	Audio.play("Tachan", nil, 1)
	Fx.confetti(Sculpt.point(view, v3(0, 10, 0)), 26)
	shower(Sculpt.point(view, v3(0, 7, -2)), 14, 32)
end

return {
	{
		Species = "pulpini",
		Face = { At = Vector3.new(0, 5, -0.6), Size = 6 },
		Behavior = "Magician",
		Voice = "Risa",
		Exposed = "You saw through the trick!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
	{
		Species = "doble",
		Behavior = "Double",
		Voice = "Risa",
		Pitch = 1.3,
		Build = buildDouble,
		Animate = animate,
	},
	{
		Species = "chistera",
		Behavior = "Cup",
		Voice = "Humo",
		Build = buildCup,
		Animate = animateCup,
	},
} :: { Sculpt.Skin }
