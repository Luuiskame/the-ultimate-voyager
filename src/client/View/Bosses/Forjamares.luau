--!strict
-- Forjamares: un tiburón martillo de pie, con mandil de cuero, guantes y barba de hollín. Empieza con un martillo de fragua;
-- a media pelea forja una espada al rojo en su yunque y pelea con ella.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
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
local TAU, HALF = math.pi * 2, math.pi / 2
local dark, octagon, eyes = Sculpt.dark, Sculpt.octagon, Sculpt.eyes
local pose, follow, pin, park = Sculpt.pose, Sculpt.follow, Sculpt.pin, Sculpt.park
local HIDE, SKIN, CLOTH, METAL, NEON = Sculpt.HIDE, Sculpt.SKIN, Sculpt.CLOTH, Sculpt.METAL, Sculpt.NEON
local EMBER, IVORY = Sculpt.EMBER, Sculpt.IVORY

local RULES = BossConfig.forjamares
local LEATHER, STEEL, SOOT = rgb(104, 70, 48), rgb(84, 86, 94), rgb(46, 42, 46)
local HOT = rgb(222, 120, 40)
-- Qué lleva en la mano (atributo Look)
local HAMMER, SWORD = 0, 2 -- con 1 no lleva nada

local function build(k: Kit, variant: MonsterConfig.Variant)
	local main, light = variant.Body, variant.Accent
	local shade = dark(main, 0.28)

	local body = k.Bone("Body", at(0, 3.8, 0))
	octagon(k, body, v3(4.3, 3.2, 3), at(0, 2, 0), main, HIDE)
	k.Add(body, v3(3.5, 2.3, 2.6), at(0, -0.3, 0), dark(main, 0.1), HIDE)
	k.Add(body, v3(2.9, 2.4, 0.4), at(0, 2.2, -1.5), light, SKIN)
	-- Mandil, tirantes y cinturón con sus herramientas
	k.Add(body, v3(3.5, 3.2, 0.36), at(0, 0.2, -1.68), LEATHER, HIDE)
	k.Add(body, v3(3.3, 1.8, 0.3), at(0, -2, -1.5) * turn(0.12, 0, 0), dark(LEATHER, 0.12), SKIN)
	for _, side in { -1, 1 } do
		k.Add(
			body,
			v3(0.42, 2.1, 0.3),
			at(side * 1.1, 2.6, -1.72) * turn(0, 0, side * -0.16),
			dark(LEATHER, 0.25),
			SKIN
		)
		-- Las agallas brillan como una fragua por dentro
		for index = 0, 1 do
			k.Add(
				body,
				v3(0.2, 1.1, 0.34),
				at(side * 2.2, 2.5 - index * 0.15, -0.5 + index * 0.8) * turn(0.2, 0, 0),
				rgb(150, 52, 20),
				NEON
			)
		end
	end
	k.Add(body, v3(3.9, 0.55, 3), at(0, -1.1, 0), dark(LEATHER, 0.35), SKIN)
	k.Add(body, v3(0.9, 0.8, 0.3), at(0, -1.1, -1.6), rgb(176, 140, 70), METAL)
	k.Add(body, v3(0.36, 1.7, 0.36), at(1.5, -1.6, -1.55) * turn(0, 0, 0.2), STEEL, METAL)
	k.Add(body, v3(0.6, 3, 2.4), at(0, 3, 2.3), shade, Sculpt.ROCK_WEDGE)

	-- La cabeza de martillo: los ojos, en las puntas
	local head = k.Bone("Head", at(0, 7.4, -0.3))
	k.Add(head, v3(2.6, 1.8, 3), at(0, 0.2, -0.1), main, HIDE)
	k.Add(head, v3(8, 1.35, 2), at(0, 0.8, -1), main, HIDE)
	k.Add(head, v3(6.8, 0.8, 0.8), at(0, 0.55, -2.1), dark(main, 0.12), HIDE)
	for _, side in { -1, 1 } do
		k.Add(head, v3(1.1, 2, 2.4), at(side * 4.1, 0.8, -1), STEEL, METAL)
	end
	eyes(k, head, v3(0, 1, -2.1), 3, 1, shade)
	k.Add(head, v3(2.6, 0.9, 1.6), at(0, -0.4, -1.5), light, SKIN)
	k.Add(head, v3(2.1, 0.4, 0.3), at(0, -0.45, -2.35), IVORY)
	-- Barba de hollín, recogida
	k.Add(head, v3(2.2, 1.7, 0.9), at(0, -1.4, -1.5) * turn(0.12, 0, 0), SOOT, CLOTH)
	k.Add(head, v3(1.1, 1.3, 0.7), at(0, -2.6, -1.4), dark(SOOT, 0.4), CLOTH)

	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * 2.5, 6.6, 0))
		k.Add(arm, v3(1.7, 2.6, 1.8), at(side * 0.5, -0.8, 0) * turn(0, 0, side * 0.16), main, HIDE)
		k.Add(arm, v3(1.6, 2.2, 1.6), at(side * 0.8, -2.7, -0.5) * turn(0.4, 0, 0), dark(main, 0.1), HIDE)
		k.Add(arm, v3(2, 0.7, 2), at(side * 0.82, -3.4, -0.85) * turn(0.4, 0, 0), dark(LEATHER, 0.25), SKIN)
		k.Add(arm, v3(1.8, 1.5, 1.9), at(side * 0.84, -4.2, -1.2) * turn(0.4, 0, 0), LEATHER, HIDE)

		local leg = k.Bone(if side < 0 then "LegL" else "LegR", at(side * 1.1, 2.6, 0.1))
		k.Add(leg, v3(1.6, 1.8, 1.7), at(0, -0.8, 0), dark(main, 0.16), HIDE)
		k.Add(leg, v3(1.8, 1, 2.6), at(side * 0.1, -2.1, -0.4), SOOT, HIDE)
	end

	local tail = k.Bone("Tail", at(0, 3.2, 1.5))
	k.Add(tail, v3(1.8, 1.7, 2.2), at(0, -0.2, 0.8) * turn(0.2, 0, 0), dark(main, 0.1), HIDE)
	k.Add(tail, v3(1.1, 1.2, 1.9), at(0, -0.6, 2.5) * turn(0.15, 0, 0), shade, HIDE)
	k.Add(tail, v3(0.4, 3, 1.3), at(0, 0.6, 3.7) * turn(0.5, 0, 0), shade, SKIN)
	k.Add(tail, v3(0.4, 1.8, 1), at(0, -1.6, 3.6) * turn(-0.5, 0, 0), shade, SKIN)

	-- Las armas: el mango va hacia delante, y la mano está en el origen
	local grip = at(3.34, 2.4, -1.2)
	local hammer = k.Bone("Hammer", grip)
	k.Add(hammer, v3(0.6, 0.6, 6.4), at(0, 0, -2), Sculpt.TIMBER, Sculpt.WOOD)
	k.Add(hammer, v3(2.2, 3.8, 2.2), at(0, 0, -5.4), STEEL, METAL)
	for _, way in { -1, 1 } do
		k.Add(hammer, v3(2.6, 0.9, 2.6), at(0, way * 1.9, -5.4), dark(STEEL, 0.4), METAL)
	end
	k.Add(hammer, v3(2.3, 0.5, 2.3), at(0, 0, -5.4), rgb(150, 52, 20), NEON)
	table.insert(k.Puppet.Lamps, Sculpt.last(k))

	local sword = k.Bone("Sword", grip)
	k.Add(sword, v3(0.5, 0.5, 1.8), at(0, 0, 0.3), dark(LEATHER, 0.3), HIDE)
	k.Add(sword, v3(0.7, 2.5, 0.6), at(0, 0, -0.8), rgb(150, 112, 58), METAL)
	k.Add(sword, v3(0.36, 1.5, 6.4), at(0, 0, -4.2), EMBER, NEON)
	k.Add(sword, v3(0.5, 0.6, 6.2), at(0, 0, -4.1), HOT, NEON)
	k.Add(sword, v3(0.36, 1.1, 1.3), at(0, 0, -7.8) * turn(0.5, 0, 0), EMBER, NEON)

	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 5.2, -1) * k.Scale,
		Radius = 2.7 * k.Scale,
		Poses = { Pose.Stuck, Pose.Rest },
	})
	k.Puppet.Height = 10.5 * k.Scale
end

-- Mientras forja, la espada está en el yunque; al caérsele, por el suelo.
local forging: { [number]: boolean } = {}

local function anvilTop(view: View): CFrame?
	local home = view.Holder:GetAttribute("Home")
	return if typeof(home) == "Vector3"
		then at(home + RULES.Anvil + v3(0, 7.4, 0)) * turn(0, HALF, 0) * at(0, 0, 6) * turn(0, 0, HALF)
		else nil
end

local function animate(view: View, t: number, walk: number, now: number): CFrame
	local state, look = view.Pose, view.Look
	local pace = math.clamp(view.Speed / 26, 0, 1.3)
	local step = math.sin(walk)
	local breath = math.sin(now * 2.1)
	local armL: CFrame = turn(0.1 + step * -0.5 * pace, 0, -0.12 - breath * 0.03)
	local armR: CFrame = turn(0.35 + step * 0.35 * pace, 0, 0.1 + breath * 0.03)
	local wrist: CFrame = turn(0.5, 0, 0)
	local head: CFrame = turn(breath * 0.03, math.sin(now * 1.1) * 0.14, 0)
	local whole: CFrame = at(0, math.abs(step) * 0.3 * pace + breath * 0.04, 0)
		* turn(-0.1 * pace, 0, step * 0.05 * pace)
	pose(view, "Body", CFrame.identity)
	pose(view, "LegL", turn(step * 0.7 * pace, 0, 0))
	pose(view, "LegR", turn(-step * 0.7 * pace, 0, 0))
	pose(view, "Tail", turn(0, math.sin(now * 2.3) * 0.2 + step * 0.2 * pace, 0))

	if state == Pose.Hidden or state == Pose.Forge then
		-- Martillea: sube despacio y cae de golpe
		local slow = state == Pose.Hidden
		local beat = if slow then now * 0.75 % 1 else math.min(t / 0.45, 1)
		local lift = if beat < 0.78 then (beat / 0.78) ^ 0.7 else 1 - ((beat - 0.78) / 0.22) ^ 2
		if not slow and t > 0.45 then
			lift = math.min((t - 0.45) / 0.55, 1) * 0.6
		end
		armR = turn(0.75 + 2.1 * lift, 0, 0.15)
		wrist = turn(0.2 - 0.5 * (1 - lift), 0, 0)
		armL = turn(0.95, 0, 0.25)
		head = turn(-0.25 + lift * 0.12, 0, 0)
		whole = at(0, 0.15 * lift, 0) * turn(0.1 * lift - 0.1, 0, 0)
	elseif state == Pose.Roar then
		local k = math.min(t / 0.22, 1)
		armR = turn(2.7 * k, 0, 0.3 * k + math.sin(now * 28) * 0.05)
		armL = turn(1.2 * k, 0, -1 * k)
		wrist = turn(0.9 * k, 0, 0)
		head = turn(0.35 * k, math.sin(now * 24) * 0.08, 0)
		whole = at(0, 0.5 * k, 0.4 * k) * turn(0.16 * k, 0, 0)
	elseif state == Pose.Windup then
		local k = math.min(t / 0.25, 1)
		if look == SWORD then
			-- Agachado y con la espada atrás: va a embestir
			armR = turn(-0.9 * k, 0, 0.5 * k)
			wrist = turn(0.4 * k, 0, 0)
			whole = at(0, -0.8 * k, 0.9 * k) * turn(-0.28 * k, 0.35 * k, math.sin(now * 60) * 0.01)
		else
			armR = turn(2.9 * k, 0, 0.12)
			armL = turn(2.5 * k, 0, 0.35 * k)
			wrist = turn(0.5, 0, 0)
			whole = at(0, -0.4 * k, 0.6 * k) * turn(0.24 * k, 0, math.sin(now * 60) * 0.01)
		end
	elseif state == Pose.Air then
		armR = turn(3, 0, 0.1)
		armL = turn(2.6, 0, 0.3)
		wrist = turn(0.6, 0, 0)
		pose(view, "LegL", turn(0.6, 0, 0))
		pose(view, "LegR", turn(0.3, 0, 0))
		whole = turn(0.25 - math.min(t / 0.4, 1) * 0.5, 0, 0)
	elseif state == Pose.Attack then
		-- Golpe de arriba abajo
		local k = 1 - (1 - math.min(t / 0.12, 1)) ^ 2
		local back = math.clamp((t - 0.35) / 0.3, 0, 1)
		armR = turn(2.9 - 2.15 * k, 0, 0.1)
		armL = turn(2.3 - 1.6 * k, 0, 0.3)
		wrist = turn(0.5 - 1.1 * k, 0, 0)
		whole = at(0, -0.6 * k * (1 - back), -0.8 * k * (1 - back)) * turn(-0.4 * k * (1 - back), 0, 0)
	elseif state == Pose.Slash then
		-- Tajo de lado a lado
		local k = 1 - (1 - math.min(t / 0.16, 1)) ^ 2
		armR = turn(1.25, 1.2 - 2.5 * k, 0.1)
		wrist = turn(0.1, 0, 0)
		armL = turn(0.4, 0, -0.6)
		whole = at(0, -0.5, 0) * turn(-0.12, 0.7 - 1.4 * k, 0)
	elseif state == Pose.Throw then
		-- Da media vuelta para coger impulso
		local k = math.min(t / 0.5, 1)
		armR = turn(1.5, -1.2 * k, 0.2)
		armL = turn(1.2, 0.4, 0)
		wrist = turn(0.2, 0, 0)
		whole = at(0, -0.3 * k, 0.4 * k) * turn(0.08, -0.8 * k, 0)
	elseif state == Pose.Charge then
		local k = math.min(t / 0.5, 1)
		armR = turn(2.9 * k, 0, 0.15)
		armL = turn(2.8 * k, 0, 0.2)
		wrist = turn(0.8, 0, 0)
		whole = at(math.sin(now * 60) * 0.05, 0.2 * k, 0.3 * k) * turn(0.2 * k, 0, 0)
	elseif state == Pose.Aim then
		-- En guardia, la espada por delante
		local k = math.min(t / 0.25, 1)
		armR = turn(1.3 * k, 0.5 * k, 0.1)
		wrist = turn(0.35 * k, 0, 0)
		armL = turn(-0.2, 0, -0.7 * k)
		whole = at(0, -0.5 * k, 0) * turn(-0.06, 0.45 * k, 0)
	elseif state == Pose.Spin then
		armR = turn(1.5, -0.6, 0.2)
		armL = turn(1.4, 0.7, -0.2)
		wrist = CFrame.identity
		whole = at(0, -0.3, 0) * turn(0, t * 19, 0)
	elseif state == Pose.Stuck then
		-- Tira con las dos manos y no sale
		local k = math.min(t / 0.15, 1)
		local pull = math.max(math.sin(now * 7), 0)
		armR = turn(0.85 * k, -0.25 * k, 0)
		armL = turn(0.9 * k, 0.45 * k, 0)
		wrist = turn(-1.05 * k, 0, 0)
		head = turn(0.25 * pull, math.sin(now * 3) * 0.2, 0)
		whole = at(0, -0.7 * k, 0.7 * pull) * turn(-0.3 * k + 0.24 * pull, 0, 0)
	elseif state == Pose.Rest then
		-- Se le ha caído: manos a la cabeza
		local k = 1 - (1 - math.min(t / 0.3, 1)) ^ 3
		armR = turn(2.5 * k, -0.5 * k, 0)
		armL = turn(2.5 * k, 0.5 * k, 0)
		wrist = turn(1.4 * k, 0, 0)
		head = turn(-0.35 * k, math.sin(now * 6) * 0.22, 0)
		whole = at(0, -0.6 * k, 0) * turn(-0.12 * k, 0, math.sin(now * 4) * 0.05)
	end
	pose(view, "ArmL", armL)
	pose(view, "ArmR", armR)
	pose(view, "Head", head)
	if look == HAMMER then
		follow(view, "Hammer", "ArmR", wrist)
	else
		park(view, "Hammer")
	end
	if look == SWORD then
		follow(view, "Sword", "ArmR", wrist)
	else
		local top = if forging[view.Id] then anvilTop(view) else nil
		if top then
			pin(view, "Sword", top)
		else
			park(view, "Sword")
		end
	end
	return whole
end

local ember = 0
local function frame(view: View, dt: number, _now: number)
	ember += dt
	if ember < 0.07 then
		return
	end
	ember = 0
	local sword = view.Puppet.Bones.Sword
	if view.Look == SWORD and view.Shown then
		-- La espada va echando llamas
		local spot = view.Puppet.Pieces[#view.Puppet.Pieces - 1].Part
		Fx.emit("Fire", (spot.CFrame * at(0, 0, (math.random() - 0.5) * 8)).Position, 1, nil, 1)
	elseif forging[view.Id] and sword.World then
		Fx.emit("Fire", (sword.World * at(0, 0, -4 - math.random() * 6)).Position, 1, nil, 0.9)
	end
	if view.Pose == Pose.Spin then
		local angle = math.random() * TAU
		Fx.emit(
			"Fire",
			view.Base.Position + v3(math.cos(angle) * 15, 2 + math.random() * 4, math.sin(angle) * 15),
			3,
			nil,
			2
		)
	elseif math.random() < 0.12 then
		Fx.emit("Smoke", Sculpt.point(view, v3(0, 8, 0.6)), 1, rgb(70, 66, 70), 1)
	end
end

-- Efectos ---------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}

-- Un martillazo de los suyos.
function own.Clang(_view, spot: Vector3, big: boolean)
	local tip = spot + UP * (if big then 7 else 3)
	Fx.emit("Spark", tip, if big then 34 else 16, HOT, if big then 2 else 1.2)
	Fx.bits(
		tip,
		if big then 14 else 6,
		{ Colors = { EMBER, HOT }, Speed = 30, Up = 40, Size = 0.6, Life = 0.8, Glow = true }
	)
	Audio.play("Yunque", spot, if big then 1.3 else 0.9, if big then 0.85 else 1.05)
	CameraController.shakeFrom(spot, if big then 0.5 else 0.25, 130)
end

-- El martillo por el aire. Si no va a ninguna parte, se queda girando donde está. `waits` = al llegar, sigue girando hasta
-- el siguiente aviso.
local throws = 0
function own.Hammer(_view, from: Vector3, to: Vector3, seconds: number, waits: boolean?)
	throws += 1
	local mine = throws
	local parts = {
		Fx.take(Enum.PartType.Block, Sculpt.TIMBER, Enum.Material.Wood, 0),
		Fx.take(Enum.PartType.Block, STEEL, Enum.Material.Metal, 0),
		Fx.take(Enum.PartType.Block, EMBER, Enum.Material.Neon, 0),
	}
	parts[1].Size, parts[2].Size, parts[3].Size = v3(1.1, 1.1, 11), v3(4, 7.4, 4), v3(4.3, 1, 4.3)
	local still = (to - from).Magnitude < 1
	local age, spark = 0, 0
	Audio.play(if still then "Cambio" else "AnclaGiro", from, 1.3, 0.8)
	Fx.run(function(dt)
		age += dt
		if age >= seconds and (not waits or mine ~= throws or age > seconds + 1) then
			for _, part in parts do
				Fx.give(part)
			end
			return true
		end
		local place = at(from:Lerp(to, math.min(age / seconds, 1)) + UP * 5)
			* turn(0, age * (if still then 9 else 24), 0)
			* turn(0, 0, HALF)
		parts[1].CFrame = place
		parts[2].CFrame = place * at(0, 0, -5.4)
		parts[3].CFrame = place * at(0, 0, -5.4)
		spark += dt
		if spark > 0.04 then
			spark = 0
			Fx.emit("Fire", place.Position - UP * 2, 2, nil, 1.5)
		end
		return nil
	end)
end

function own.Stuck(view)
	local spot = view.Base.Position + view.Base.LookVector * 11
	Fx.emit("Spark", spot + UP, 26, HOT, 1.8)
	Fx.ring(spot + UP * 0.4, 1, 12, IVORY, 0.4, 2)
	Audio.play("Yunque", spot, 1.4, 1.35)
	BossFx.write(spot + UP * 14, "IT'S STUCK!", "Good", 48, 1.6)
end

function own.Forge(view, on: boolean)
	forging[view.Id] = if on then true else nil
	if on then
		Audio.play("Llamarada", view.Center, 1.2, 0.7)
	end
end

function own.Drop(view)
	local top = anvilTop(view)
	local spot = if top then top.Position else view.Center
	Fx.bits(spot, 26, { Colors = { EMBER, HOT, IVORY }, Speed = 34, Up = 46, Size = 0.9, Life = 1.1, Glow = true })
	Fx.emit("Smoke", spot, 18, nil, 2.4)
	Audio.play("Cristal", spot, 1.2, 0.8)
	Audio.play("Vapor", spot, 1.4)
	BossFx.write(spot + UP * 10, "HE DROPPED IT!", "Good", 52, 1.8)
	CameraController.shakeFrom(spot, 0.6, 150)
end

function own.Ignite(view)
	local spot = Sculpt.point(view, v3(3, 10, -1))
	Fx.sphere(spot, 2, 14, HOT, 0.5, 0.25)
	Fx.emit("Fire", spot, 40, nil, 3)
	Fx.emit("Spark", spot, 30, HOT, 2)
	Audio.play("LlamaGrande", spot, 1.4)
	CameraController.shakeFrom(spot, 0.7, 160)
end

function own.Swing(view, low: boolean)
	local function spot(): CFrame
		return at(view.Base.Position + UP * (if low then 5 else 8)) * view.Base.Rotation
	end
	Fx.slash(spot, 13, 170, HOT, 0.3, if low then 0.06 else 1.35)
	Audio.play("Tajo", view.Center, 1.4, 0.7)
	Audio.play("Llamarada", view.Center, 0.8, 1.2)
end

function own.Whirl(view, seconds: number)
	local age, tick = 0, 0
	Audio.play("LlamaGrande", view.Center, 1.2, 1.3)
	Fx.run(function(dt)
		age += dt
		if age >= seconds or not view.Holder.Parent then
			return true
		end
		tick -= dt
		if tick <= 0 then
			tick = 0.22
			local angle = age * 19
			local function spot(): CFrame
				return at(view.Base.Position + UP * 5) * turn(0, angle, 0)
			end
			Fx.slash(spot, 14, 200, if math.random() < 0.5 then HOT else EMBER, 0.3, 0.05)
			Audio.play("AnclaGiro", view.Center, 1.1, 1.1)
		end
		return nil
	end)
end

return {
	{
		Species = "forjamares",
		Face = { At = Vector3.new(0, 7.2, -0.8), Size = 7 },
		Behavior = "Smith",
		Voice = "Fragua",
		Exposed = "He's unarmed!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
