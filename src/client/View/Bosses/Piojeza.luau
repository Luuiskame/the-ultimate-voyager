--!strict
-- Su Piojeza: una piojo de mar que mide como una persona y manda como si midiera cien metros. Corona enorme, capa de armiño y,
-- en cada mano, una cruceta de titiritera con sus hilos. La luz robada le flota sobre la corona hasta que se la traga
-- (atributo Look = 1): desde entonces brilla por dentro.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local BossFx = require(script.Parent.Parent.BossFx)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Sculpt = require(script.Parent.Parent.Sculpt)

type View = Sculpt.View
type Kit = Sculpt.Kit

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local TAU = math.pi * 2
local Block = Enum.PartType.Block
local M = Enum.Material
local dark, octagon, eyes = Sculpt.dark, Sculpt.octagon, Sculpt.eyes
local pose, pin, park = Sculpt.pose, Sculpt.pin, Sculpt.park
local HIDE, SKIN, CLOTH, FUR, METAL, NEON =
	Sculpt.HIDE, Sculpt.SKIN, Sculpt.CLOTH, Sculpt.FUR, Sculpt.METAL, Sculpt.NEON
local INK = Sculpt.INK

local PLUM, VELVET, LINING, ERMINE = rgb(122, 48, 84), rgb(142, 32, 46), rgb(70, 26, 50), rgb(226, 218, 202)
local THREAD, LIGHT, PALE = rgb(162, 112, 34), rgb(150, 108, 48), rgb(255, 226, 150)
local CORE = rgb(206, 186, 150) -- el corazón de la luz: casi blanco
local MIDDLE = 2.4 -- a qué altura tiene el centro: sobre él da las volteretas
local LEGS = { "Leg1L", "Leg1R", "Leg2L", "Leg2R" }

-- La estela que deja al correr (una por modelo).
local trails: { [Model]: Trail } = setmetatable({}, { __mode = "k" }) :: any

local function build(k: Kit, variant: MonsterConfig.Variant)
	local skin, gold = variant.Body, variant.Accent
	local shade = dark(PLUM, 0.3)

	local body = k.Bone("Body", at(0, 1.9, 0))
	octagon(k, body, v3(2.1, 1.9, 1.8), at(0, 0.15, 0), skin, HIDE)
	local torso = Sculpt.last(k).Part
	octagon(k, body, v3(2.6, 1.7, 2.5), at(0, -0.3, 0.8) * turn(-0.16, 0, 0), PLUM, Sculpt.ROCK)
	k.Add(body, v3(2.74, 0.36, 1.2), at(0, 0.42, 1.4) * turn(-0.5, 0, 0), shade, Sculpt.STONE)
	k.Add(body, v3(1.5, 1.4, 0.3), at(0, -0.05, -0.95), skin:Lerp(ERMINE, 0.5), SKIN)
	octagon(k, body, v3(2.5, 0.56, 2.1), at(0, 1.08, 0.05), ERMINE, FUR)
	k.Add(body, v3(0.56, 0.56, 0.26), at(0, 0.94, -1.2), gold, METAL)

	local head = k.Bone("Head", at(0, 3.25, -0.15))
	octagon(k, head, v3(2.6, 1.9, 2.2), at(0, 0.65, 0), skin, HIDE)
	k.Add(head, v3(1.7, 0.7, 0.6), at(0, 0.1, -1.15), skin:Lerp(ERMINE, 0.4), SKIN)
	k.Add(head, v3(0.85, 0.16, 0.12), at(0, 0.02, -1.46), INK)
	eyes(k, head, v3(0, 0.98, -1.12), 0.68, 1.04, PLUM)
	for _, side in { -1, 1 } do
		for index = 0, 1 do
			k.Add(
				head,
				v3(0.62, 0.1, 0.1),
				at(side * (1.36 + index * 0.02), 1.12 + index * 0.24, -1.2) * turn(0, 0, side * (0.3 + index * 0.34)),
				INK
			)
		end
		k.Add(head, v3(0.52, 0.34, 0.12), at(side * 1.08, 0.36, -1.13), rgb(204, 112, 118), SKIN)
		k.Add(head, v3(0.16, 1.9, 0.16), at(side * 1.42, 1.9, -0.7) * turn(-0.45, 0, side * -0.55), shade)
		k.Add(head, v3(0.46, 0.46, 0.46), at(side * 1.98, 2.72, -1.1), gold, METAL)
	end

	-- La corona, tan ancha como ella
	local crown = k.Bone("Crown", at(0, 4.7, -0.1))
	octagon(k, crown, v3(2.95, 0.78, 2.95), at(0, 0.32, 0), gold, METAL)
	octagon(k, crown, v3(2.3, 1.25, 2.3), at(0, 1.05, 0), VELVET, FUR)
	for index = 0, 5 do
		local spin = turn(0, index / 6 * TAU, 0)
		k.Add(crown, v3(0.78, 1.7, 0.3), spin * at(0, 1.22, -1.52) * turn(0.16, 0, 0), gold, METAL)
		if index % 2 == 0 then
			k.Add(crown, v3(0.42, 0.42, 0.42), spin * at(0, 2.2, -1.68), ERMINE)
		end
	end
	k.Add(crown, v3(0.66, 0.66, 0.24), at(0, 0.34, -1.62) * turn(0, 0, math.pi / 4), rgb(176, 34, 46), Sculpt.GLASS)
	k.Add(crown, v3(0.3, 1, 0.3), at(0, 2, 0), gold, METAL)
	k.Add(crown, v3(0.9, 0.3, 0.3), at(0, 2.1, 0), gold, METAL)

	-- La capa: cuelga hacia atrás. En la animación, un giro negativo la levanta por detrás
	local cape = k.Bone("Cape", at(0, 3, 0.95))
	k.Add(cape, v3(2.9, 3, 0.22), at(0, -1.35, 0.5) * turn(-0.22, 0, 0), VELVET, CLOTH)
	k.Add(cape, v3(2.6, 2.8, 0.12), at(0, -1.35, 0.32) * turn(-0.22, 0, 0), LINING, CLOTH)
	k.Add(cape, v3(3.1, 0.55, 0.44), at(0, -2.75, 0.8) * turn(-0.22, 0, 0), ERMINE, FUR)
	for _, side in { -1, 1 } do
		k.Add(cape, v3(0.9, 0.5, 1.4), at(side * 1.25, 0.06, -0.75) * turn(0, 0, side * -0.3), VELVET, CLOTH)
	end

	-- Los brazos, con una cruceta en cada mano
	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * 1.15, 2.75, -0.35))
		k.Add(arm, v3(0.46, 0.46, 1.3), at(side * 0.26, -0.1, -0.5) * turn(0, side * -0.3, 0), skin, HIDE)
		k.Add(arm, v3(0.62, 0.6, 0.72), at(side * 0.46, 0, -1.28), PLUM, HIDE)
		k.Add(arm, v3(0.24, 0.24, 2.3), at(side * 0.5, 0.34, -1.7), Sculpt.TIMBER, Sculpt.WOOD)
		k.Add(arm, v3(1.9, 0.24, 0.24), at(side * 0.5, 0.34, -2.1), Sculpt.TIMBER, Sculpt.WOOD)
		for _, way in { -1, 1 } do
			k.Add(arm, v3(0.08, 1.5, 0.08), at(side * 0.5 + way * 0.84, -0.42, -2.1), THREAD, NEON)
		end
	end

	for index, name in LEGS do
		local side = if index % 2 == 1 then -1 else 1
		local front = if index <= 2 then -1 else 1
		local leg = k.Bone(name, at(side * 0.7, 1.25, front * 0.5))
		k.Add(leg, v3(0.44, 1.1, 0.44), at(side * 0.22, -0.4, 0) * turn(0, 0, side * 0.35), PLUM, HIDE)
		k.Add(leg, v3(0.58, 0.34, 1), at(side * 0.42, -1.06, -0.18), shade, HIDE)
	end

	local tail = k.Bone("Tail", at(0, 1.2, 1.8))
	for index = -1, 1 do
		k.Add(
			tail,
			v3(0.76, 0.2, 1.4),
			at(index * 0.62, 0, 0.55) * turn(0.15, index * -0.45, 0),
			if index == 0 then PLUM else shade,
			Sculpt.STONE
		)
	end

	-- La luz del faro, por fuera y por dentro
	local light = k.Bone("Light", at(0, 8, 0))
	k.Add(light, v3(1.7, 1.7, 1.7), at(), CORE, { Material = M.Neon, Shape = Enum.PartType.Ball })
	Make.light(Sculpt.last(k).Part, PALE, 26, 0.8)
	k.Add(
		light,
		v3(3.3, 3.3, 3.3),
		at(),
		THREAD,
		{ Material = M.Neon, Shape = Enum.PartType.Ball, Transparency = 0.72 }
	)
	for _, spin in { CFrame.identity, turn(math.pi / 2, 0, 0), turn(0, 0, math.pi / 2) } do
		k.Add(light, v3(0.26, 4.1, 0.26), spin, THREAD, NEON)
	end
	local glow = k.Bone("Glow", at(0, 1.9, 0))
	k.Add(glow, v3(1.62, 1.5, 0.34), at(0, -0.05, -0.96), LIGHT, NEON)
	Make.light(Sculpt.last(k).Part, PALE, 22, 1)
	-- De lo que se cuelga en el teatro
	local ropes = k.Bone("Ropes", at(0, 3.4, 0))
	for _, side in { -1, 1 } do
		k.Add(ropes, v3(0.14, 60, 0.14), at(side * 1.15, 30, 0.4), THREAD, NEON)
	end

	local trail = Instance.new("Trail")
	trail.Attachment0 = Make.attachment(torso, at(0, 1.1 * k.Scale, 0.8 * k.Scale))
	trail.Attachment1 = Make.attachment(torso, at(0, -0.9 * k.Scale, 0.8 * k.Scale))
	trail.Color = ColorSequence.new(rgb(255, 206, 110), rgb(150, 34, 60))
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.Lifetime = 0.28
	trail.LightEmission = 0.5
	trail.LightInfluence = 0.2
	trail.FaceCamera = true
	trail.Enabled = false
	trail.Parent = torso
	trails[k.Puppet.Model] = trail

	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 1, 0) * k.Scale,
		Radius = 1.9 * k.Scale,
		Bone = "Head",
		Poses = { Pose.Stuck, Pose.Rest },
	})
	k.Puppet.Height = 10.6 * k.Scale -- por encima de la luz
end

-- Animación -------------------------------------------------------------------------------------------------

-- Gira sobre su centro en vez de sobre los pies.
local function around(frame: CFrame): CFrame
	return at(0, MIDDLE, 0) * frame * at(0, -MIDDLE, 0)
end

local function animate(view: View, t: number, _walk: number, now: number): CFrame
	local state = view.Pose
	local pace = math.clamp(view.Speed / 40, 0, 1.3)
	local quick = now * 10 + view.Id
	local breath = math.sin(now * 3)
	local head: CFrame = turn(breath * 0.04, math.sin(now * 1.7) * 0.22, math.sin(now * 2.3) * 0.05)
	local crown: CFrame = turn(0, 0, math.sin(now * 2.3) * 0.05)
	local armL: CFrame = turn(0.25 + math.sin(now * 2.6) * 0.16, 0, 0)
	local armR: CFrame = turn(0.25 + math.sin(now * 2.6 + 2) * 0.16, 0, 0)
	local cape: CFrame = turn(-0.05 - math.sin(now * 2.1) * 0.05, 0, 0)
	local whole: CFrame = at(0, breath * 0.05, 0)
	local ropes, orb = false, true
	local step, reach = now * 34, math.min(pace, 1) * 0.95 -- las patas, tan deprisa que casi no se ven
	pose(view, "Body", CFrame.identity)
	pose(view, "Tail", turn(math.sin(now * 5) * 0.1, math.sin(now * 3.4) * 0.16, 0))

	if state == Pose.Hidden then
		-- En su trono: una mano en la mejilla y las patas colgando, muerta de aburrimiento
		armL = at(0.3, 0.1, 0.2) * turn(1.25, 0.75, 0)
		armR = turn(-0.35 + math.max(math.sin(now * 6), 0) * 0.12, 0, 0)
		head = turn(-0.06 + math.sin(now * 1.2) * 0.04, 0.12, 0.2)
		crown = turn(0, 0, 0.1)
		cape = turn(-0.35, 0, 0)
		whole = at(0, -0.95 + breath * 0.03, 0.2) * turn(0.1, 0, 0)
	elseif state == Pose.Move or state == Pose.Flee then
		-- A la carrera: echada hacia delante y con la capa volando
		local away = state == Pose.Flee
		armL = if away then turn(2.1 + math.sin(quick * 3) * 0.3, 0, 0.3) else turn(-2 * pace, 0.3, 0)
		armR = if away then turn(2.1 - math.sin(quick * 3) * 0.3, 0, -0.3) else turn(-2 * pace, -0.3, 0)
		head = turn(0.3 * pace, 0, math.sin(now * 17) * 0.06 * pace)
		cape = turn(-1.15 * pace - math.sin(now * 23) * 0.12 * pace, 0, math.sin(now * 19) * 0.08)
		whole = at(0, math.abs(math.sin(step)) * 0.22 * pace, 0) * turn(-0.42 * pace, 0, math.sin(step) * 0.05 * pace)
		if away then
			reach = 1
			whole = at(0, math.abs(math.sin(step)) * 0.3, 0) * turn(-0.2, 0, math.sin(step) * 0.12)
		end
	elseif state == Pose.Windup then
		-- Agachada, la corona por delante, temblando de ganas
		local k = math.min(t / 0.16, 1)
		armL = turn(-1.9 * k, 0.5 * k, 0)
		armR = turn(-1.9 * k, -0.5 * k, 0)
		head = turn(-0.5 * k, 0, 0)
		cape = turn(-0.7 * k, 0, 0)
		whole = at(math.sin(now * 70) * 0.05, -0.75 * k, 0.7 * k) * turn(-0.42 * k, 0, 0)
	elseif state == Pose.Attack then
		-- Un taladro con corona
		armL = turn(-2.4, 0.3, 0)
		armR = turn(-2.4, -0.3, 0)
		cape = turn(-0.25, 0, 0)
		whole = around(turn(-1.42, 0, 0) * turn(0, t * 34, 0))
		orb = false
	elseif state == Pose.Air then
		armL = turn(1.1, 0.5, 0)
		armR = turn(1.1, -0.5, 0)
		cape = turn(-0.9, 0, 0)
		whole = around(turn(-t * 13, 0, 0))
		reach = 0
		orb = false
	elseif state == Pose.Stuck then
		-- La corona, en la muela; ella, detrás, pataleando
		local tug = math.max(math.sin(now * 9), 0)
		armL = turn(0.9 + math.sin(now * 18) * 0.3, 0.4, 0)
		armR = turn(0.9 - math.sin(now * 18) * 0.3, -0.4, 0)
		cape = turn(-0.5 - math.sin(now * 12) * 0.1, 0, 0)
		whole = around(at(0, 0, 0.5 * tug) * turn(-1.4 + 0.08 * tug, math.sin(now * 7) * 0.12, 0))
		step = now * 20
		reach = 1.1
	elseif state == Pose.Roar then
		local k = math.min(t / 0.16, 1)
		armL = turn(1.75 * k + math.sin(now * 30) * 0.08, 0.7 * k, 0)
		armR = turn(1.75 * k - math.sin(now * 30) * 0.08, -0.7 * k, 0)
		head = turn(0.34 * k, math.sin(now * 26) * 0.07, 0)
		crown = at(0, math.max(math.sin(math.min(t / 0.5, 1) * math.pi), 0) * 1.1, 0)
		cape = turn(-0.9 * k - math.sin(now * 20) * 0.1, 0, 0)
		whole = at(0, 0.35 * k, 0) * turn(0.14 * k, 0, 0)
	elseif state == Pose.Laugh then
		local shake = math.abs(math.sin(now * 14))
		armL = at(0.35, 0.1, 0.35) * turn(0.75, 0.95, 0)
		armR = turn(0.2 + shake * 0.2, -0.5, 0)
		head = turn(0.36 + shake * 0.08, 0, 0.08)
		crown = at(0, shake * 0.22, 0) * turn(-0.1, 0, 0.08)
		cape = turn(-0.25 - shake * 0.12, 0, 0)
		whole = at(0, shake * 0.34, 0) * turn(0.12, 0, 0)
	elseif state == Pose.Cast then
		-- Colgada de sus hilos, moviendo a los demás
		armL = turn(0.15 + math.sin(now * 7) * 0.55, 0.25 + math.cos(now * 4.3) * 0.25, 0)
		armR = turn(0.15 - math.sin(now * 7) * 0.55, -0.25 + math.cos(now * 5.1) * 0.25, 0)
		head = turn(-0.34, math.sin(now * 2) * 0.3, 0)
		cape = turn(-0.3 - math.sin(now * 2.6) * 0.14, 0, 0)
		whole = at(0, math.sin(now * 2.2) * 0.3, 0) * turn(-0.2, 0, math.sin(now * 1.7) * 0.12)
		step = now * 3
		reach = 0.3
		ropes = true
	elseif state == Pose.Beat then
		-- Teje, tira y vuelve a tejer
		armL = turn(0.45 + math.sin(now * 13) * 0.75, 0.35 + math.cos(now * 13) * 0.4, 0)
		armR = turn(0.45 - math.sin(now * 13) * 0.75, -0.35 + math.cos(now * 13) * 0.4, 0)
		head = turn(-0.12, math.sin(now * 6.5) * 0.24, 0)
		cape = turn(-0.35, 0, 0)
		whole = at(0, math.abs(math.sin(now * 13)) * 0.1, 0) * turn(0.06, math.sin(now * 6.5) * 0.14, 0)
	elseif state == Pose.Aim then
		-- El hilo, tirante: se echa hacia atrás para aguantarlo
		local k = math.min(t / 0.18, 1)
		armR = turn(0.1 * k + math.sin(now * 46) * 0.04, 0.1, 0)
		armL = turn(-1.5 * k, 0.7 * k, 0)
		head = turn(-0.1, 0, 0)
		cape = turn(-0.35 * k, 0, 0)
		whole = at(math.sin(now * 52) * 0.03, -0.25 * k, 0.35 * k) * turn(0.24 * k, -0.35 * k, 0)
	elseif state == Pose.Throw then
		local k = 1 - (1 - math.min(t / 0.15, 1)) ^ 2
		armR = turn(2.2 - 2.5 * k, -0.3 + 0.5 * k, 0)
		armL = turn(-0.6, 0.5, 0)
		cape = turn(-0.5, 0, 0)
		whole = at(0, 0, -0.3 * k) * turn(-0.16 * k, 0.4 - 0.7 * k, 0)
	elseif state == Pose.Slash then
		-- Coge impulso con la cruceta y barre
		local swing = 1 - (1 - math.clamp((t - 0.38) / 0.12, 0, 1)) ^ 2
		local k = math.min(t / 0.2, 1)
		armR = turn(0.5 * k - 0.3 * swing, -1.5 * k + 2.7 * swing, 0)
		armL = turn(-0.8, 0.5, 0)
		cape = turn(-0.7 * swing - 0.2, 0, 0)
		whole = at(0, -0.3 * k, -0.7 * swing) * turn(-0.1 - 0.12 * swing, -0.7 * k + 1.5 * swing, 0)
	elseif state == Pose.Gape then
		-- La luz baja, abre la boca y… glup
		local k = math.min(t / 0.3, 1)
		local gulp = if t > 1.5 then math.max(math.sin(math.min((t - 1.5) / 0.3, 1) * math.pi), 0) else 0
		armL = turn(1.3 * k, 0.9 * k, 0)
		armR = turn(1.3 * k, -0.9 * k, 0)
		head = turn(0.75 * k * (1 - gulp), 0, 0)
		crown = turn(0.12 * k, 0, 0)
		whole = at(0, 0.3 * k - 0.7 * gulp, 0.3 * k) * turn(0.16 * k, 0, 0)
	elseif state == Pose.Charge then
		local k = math.min(t / 0.5, 1)
		armL = at(0.4, 0, 0.4) * turn(0.3, 1 * k, 0)
		armR = at(-0.4, 0, 0.4) * turn(0.3, -1 * k, 0)
		head = turn(-0.45 * k, 0, math.sin(now * 60) * 0.04)
		cape = turn(-0.2, 0, 0)
		whole = at(math.sin(now * 64) * 0.06 * k, -0.55 * k, 0) * turn(-0.14 * k, 0, 0)
	elseif state == Pose.Stun then
		-- Cae, y agita todo lo que tiene
		armL = turn(1.9 + math.sin(now * 27) * 0.5, 0.4, 0)
		armR = turn(1.9 - math.sin(now * 27) * 0.5, -0.4, 0)
		cape = turn(-2.2, 0, 0)
		whole = around(turn(math.sin(now * 9) * 0.5, 0, math.sin(now * 7) * 0.4))
		step = now * 26
		reach = 1
	elseif state == Pose.Rest then
		-- Sentada en el suelo, viendo estrellas y con la corona en los ojos
		local k = 1 - (1 - math.min(t / 0.25, 1)) ^ 3
		armL = turn(-1.1 * k, 0.4, 0)
		armR = turn(-1.1 * k, -0.4, 0)
		head = turn(math.sin(now * 4) * 0.16, math.cos(now * 4) * 0.2, math.sin(now * 4 + 1) * 0.14)
		crown = at(0, -0.55 * k, -0.22 * k) * turn(-0.16 * k, 0, 0.2 * k)
		cape = turn(-0.4 * k, 0, 0)
		whole = at(0, -0.85 * k, 0) * turn(0.2 * k, 0, math.sin(now * 2.6) * 0.07)
	end

	pose(view, "ArmL", armL)
	pose(view, "ArmR", armR)
	pose(view, "Head", head)
	Sculpt.follow(view, "Crown", "Head", crown)
	pose(view, "Cape", cape)
	local seated = state == Pose.Hidden or state == Pose.Rest
	for index, name in LEGS do
		local side = if index % 2 == 1 then -1 else 1
		if seated then
			local swing = if state == Pose.Hidden then math.sin(now * 2.4 + index) * 0.16 else 0
			pose(view, name, turn((if index <= 2 then 1.35 else 0.9) + swing, side * -0.2, 0))
		else
			local phase = step + (if index == 1 or index == 4 then 0 else math.pi)
			pose(view, name, turn(math.sin(phase) * reach, 0, 0))
		end
	end
	if ropes then
		pose(view, "Ropes", CFrame.identity)
	else
		park(view, "Ropes")
	end

	-- La luz
	if view.Look == 1 then
		park(view, "Light")
		pose(view, "Glow", CFrame.identity)
	else
		park(view, "Glow")
		local float = view.Base.Position + UP * (8.3 + math.sin(now * 2.2) * 0.25) * view.Scale
		if state == Pose.Gape then
			local mouth = Sculpt.joint(view, "Head", v3(0, 0.4, -0.5) * view.Scale)
			float = float:Lerp(mouth, math.clamp((t - 0.35) / 1.15, 0, 1) ^ 2)
		elseif not orb then
			float -= UP * 1.5 * view.Scale
		end
		pin(view, "Light", at(float) * turn(0.4, now * 1.6, 0.3))
	end
	local trail = trails[view.Puppet.Model]
	if trail then
		trail.Enabled = view.Shown and (state == Pose.Attack or view.Speed > 38)
	end
	return whole
end

local beat = 0
local function frame(view: View, dt: number, now: number)
	beat += dt
	if beat < 0.06 then
		return
	end
	beat = 0
	local center = view.Center
	if view.Pose == Pose.Rest or view.Pose == Pose.Stuck then
		local spot = Sculpt.joint(view, "Head", v3(0, 2.4, 0) * view.Scale)
		local angle = now * 6
		Fx.emit("Star", spot + v3(math.cos(angle) * 2.6, 0.6, math.sin(angle) * 2.6), 1, nil, 0.5)
	elseif view.Speed > 34 then
		Fx.emit("Dust", view.Base.Position + UP * 0.4, 1)
	end
	if view.Look == 1 and math.random() < 0.6 then
		local angle = math.random() * TAU
		Fx.emit("Spark", center + v3(math.cos(angle) * 2.4, math.random() * 4 - 1, math.sin(angle) * 2.4), 1, PALE)
	end
end

-- Efectos ---------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}

local function gold(view: View): Color3
	return if view.Look == 1 then PALE else rgb(255, 206, 110)
end

function own.Hop(view)
	Fx.emit("Dust", view.Base.Position + UP * 0.6, 6, nil, 1.4)
	Audio.play("Rebote", view.Base.Position, 1, 1.5)
end

function own.Land(view)
	-- En este instante el cliente aún la ve llegando: el polvo, donde va a caer
	local spot = view.To
	Fx.emit("Dust", spot + UP * 0.6, 8, nil, 1.6)
	Fx.ring(spot + UP * 0.5, 1, 9, gold(view), 0.3, 1.6)
	Audio.play("Pop", spot, 0.8, 1.3)
end

function own.Zap(view, from: Vector3, way: Vector3, length: number)
	local color = gold(view)
	Fx.beam(from + UP * 3.4, from + way * length + UP * 3.4, color, 2.2, 0.34)
	Fx.ring(from + UP * 0.6, 1, 11, color, 0.3, 2)
	Fx.emit("Dust", from + UP, 10, nil, 1.8)
	Audio.play("Latigazo", from, 1.2, 1.25)
	CameraController.shakeFrom(from, 0.2, 70)
end

function own.Stuck(view, seconds: number)
	local spot = view.To + view.Base.LookVector * 5.4 * (view.Scale / 1.5) + UP * 3.6
	Fx.emit("Spark", spot, 26, nil, 1.8)
	Fx.bits(spot, 18, { Colors = { rgb(82, 84, 98), rgb(120, 118, 116) }, Speed = 26, Up = 30, Size = 1.1, Life = 1 })
	Fx.emit("Smoke", spot, 8, rgb(190, 186, 178), 1.6)
	Audio.play("RocaRota", spot, 0.8, 1.3)
	Audio.play("Yunque", spot, 1, 1.5)
	CameraController.shakeFrom(spot, 0.7, 140)
	BossFx.write(spot + UP * 24, "¡CLONC!", "Good", 58, math.min(seconds, 1.4))
end

function own.Free(view)
	local spot = view.Center + view.Base.LookVector * 4
	Fx.emit("Smoke", spot, 10, nil, 1.6)
	Audio.play("Pop", spot, 1.4, 0.7)
end

function own.Strum(view)
	Audio.play("Cuerda", view.Center, 1.2)
end

-- El hilo que le echa a alguien. Uno a la vez: al empezar otro, o al cortarse, se va el que hubiera.
local line = 0
local function stretch(view: View, userId: number, seconds: number, thick: number, slack: number)
	line += 1
	local mine = line
	local player = Players:GetPlayerByUserId(userId)
	local count = 9
	local parts: { Part } = {}
	for _ = 1, count do
		table.insert(parts, Fx.take(Block, THREAD, M.Neon, 0))
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		local character = player and player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if age >= seconds or line ~= mine or not view.Holder.Parent or not root or not root:IsA("BasePart") then
			for _, part in parts do
				Fx.give(part)
			end
			return true
		end
		local from = Sculpt.joint(view, "ArmR", v3(0.5, 0.34, -2.8) * view.Scale)
		local to = root.Position
		local t = age / seconds
		-- Al echarlo llega en un suspiro; luego se va tensando
		local shown = math.min(age / 0.16, 1)
		local sag = slack * (1 - t) ^ 1.5
		local tremble = 0.12 + 0.5 * t
		local before = from
		for index, part in parts do
			local share = index / count * shown
			local point = from:Lerp(to, share)
				- UP * math.sin(share * math.pi) * sag
				+ v3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
					* tremble
					* math.sin(share * math.pi)
			local size = thick * (0.7 + 0.6 * t)
			part.Size = v3(size, size, (point - before).Magnitude + 0.1)
			part.CFrame = if (point - before).Magnitude > 0.05
				then CFrame.lookAt((before + point) / 2, point)
				else at(point)
			part.Color = THREAD:Lerp(rgb(236, 74, 40), t * 0.8)
			before = point
		end
		return nil
	end)
end

function own.Thread(view, userId: number, seconds: number)
	stretch(view, userId, seconds, 0.24, 5)
	Audio.play("Latigazo", view.Center, 1.2, 1.5)
	Audio.play("Cuerda", view.Center, 1, 0.8)
end

function own.Reel(view, userId: number, seconds: number)
	stretch(view, userId, seconds, 0.42, 0)
	Audio.play("Gancho", view.Center, 1.4, 1.2)
	Audio.play("Latigazo", view.Center, 1.4, 0.9)
end

function own.Cut(view)
	line += 1
	local spot = view.Center + view.Base.LookVector * 6
	Fx.bits(spot, 16, { Colors = { THREAD, PALE }, Speed = 24, Up = 26, Size = 0.4, Life = 1, Glow = true })
	Fx.emit("Spark", spot, 16, PALE, 1.4)
	Audio.play("Corte", spot, 1.4)
	Audio.play("Cuerda", spot, 1.2, 1.7)
	BossFx.write(spot + UP * 6, "¡HILO CORTADO!", "Good", 50, 1.4)
end

function own.Slash(view)
	Fx.slash(function()
		return at(view.Base.Position + UP * 3.6) * view.Base.Rotation
	end, 15, 150, gold(view), 0.24, 0.12)
	Audio.play("Tajo", view.Center, 1.5, 1.1)
end

-- Por dónde va a entrar el siguiente hilo del telar: una raya que se estira de lado a lado.
function own.Shuttle(_view, from: Vector3, way: Vector3, reach: number, seconds: number)
	local bar = Fx.take(Block, rgb(255, 70, 70), M.Neon, 0.2)
	local base = CFrame.lookAlong(from + way * 7 + UP * 1.6, way)
	local age = 0
	Audio.play("Cuerda", from + way * reach * 0.6, 1, 1.3)
	Fx.run(function(dt)
		age += dt
		local t = age / seconds
		if t >= 1 then
			Fx.give(bar)
			return true
		end
		bar.Size = v3(reach * 2 * math.min(t * 2.4, 1), 0.5, 0.5) -- lo mismo que mide el hilo que va a salir
		bar.Color = rgb(255, 70, 70):Lerp(THREAD, t)
		bar.CFrame = base * at((math.random() - 0.5) * 0.3, (math.random() - 0.5) * 0.5 * t, 0)
		return nil
	end)
end

function own.Glow(view, seconds: number)
	local age, tick = 0, 0
	Audio.play("Zumbido", view.Center, 1.2, 1.4)
	Fx.run(function(dt)
		age += dt
		if age >= seconds or not view.Holder.Parent then
			return true
		end
		tick += dt
		if tick > 0.05 then
			tick = 0
			local angle = math.random() * TAU
			local spot = view.Center + v3(math.cos(angle) * 9, math.random() * 7 - 2, math.sin(angle) * 9)
			Fx.beam(spot, spot:Lerp(view.Center, 0.55), PALE, 0.3, 0.2)
			Fx.sphere(view.Center, 1, 2.4 + 3 * age / seconds, PALE, 0.14, 0.6)
		end
		return nil
	end)
end

function own.Burst(view)
	Fx.sphere(view.Center, 2, 15, PALE, 0.35, 0.2)
	Fx.ring(view.Base.Position + UP, 3, 34, PALE, 0.5, 4)
	Fx.emit("Star", view.Center, 20, PALE, 2)
	Audio.play("Destello", view.Center, 1.2, 1.2)
	CameraController.shakeFrom(view.Center, 0.35, 120)
end

function own.Swallow(view)
	BossFx.wash(rgb(255, 226, 170), 1.7, 0.02)
	Audio.play("Aspirar", view.Center, 1.2, 1.3)
	task.delay(1.5, function()
		if not view.Holder.Parent then
			return
		end
		local mouth = Sculpt.joint(view, "Head", v3(0, 0.4, -1.4) * view.Scale)
		BossFx.write(mouth + UP * 7, "¡GLUP!", "Bad", 62, 1.2)
		Fx.sphere(mouth, 1, 18, PALE, 0.6, 0.1)
		Fx.emit("Star", mouth, 30, PALE, 2.4)
		Audio.play("Trago", mouth, 1.6)
		Audio.play("Destello", mouth, 1.2, 0.9)
		CameraController.shakeFrom(mouth, 0.7, 200)
	end)
end

-- ¡Arriba el telón! Cae al fondo de la plaza (al otro lado de quien mira), y se abre. Sin `home`, se recoge.
local curtain = 0
function own.Curtain(view, home: Vector3?)
	curtain += 1
	local mine = curtain
	if not home then
		BossFx.wash(nil, 0.4)
		return
	end
	local eye = Workspace.CurrentCamera.CFrame.Position
	local away = v3(home.X - eye.X, 0, home.Z - eye.Z)
	if away.Magnitude > 220 then
		return
	end
	local back = if away.Magnitude > 1 then away.Unit else -Vector3.zAxis
	local base = CFrame.lookAlong(home + back * 48, -back)
	local tall, folds = 40, 7
	type Fold = { Part: Part, Side: number, Index: number }
	local strips: { Fold } = {}
	for index = 0, folds - 1 do
		for _, side in { -1, 1 } do
			local part = Fx.take(Block, if index % 2 == 0 then VELVET else dark(VELVET, 0.28), M.Fabric, 0)
			table.insert(strips, { Part = part, Side = side, Index = index })
		end
	end
	local top = Fx.take(Block, rgb(176, 130, 50), M.Fabric, 0)
	top.Size = v3(folds * 12.6, 5, 4)
	BossFx.wash(rgb(232, 218, 240), BossConfig.piojeza.Theatre.Limit + 4, -0.01)
	Audio.play("Redoble", nil, 1)
	local opened = false
	local age = 0
	Fx.run(function(dt)
		age += dt
		local leave = math.clamp((age - 4.4) / 0.6, 0, 1)
		if leave >= 1 or curtain ~= mine then
			for _, strip in strips do
				Fx.give(strip.Part)
			end
			Fx.give(top)
			return true
		end
		local fall = 1 - (1 - math.min(age / 0.4, 1)) ^ 3
		local open = math.clamp((age - 1.1) / 0.7, 0, 1)
		open = open * open * (3 - 2 * open)
		if open > 0 and not opened then
			opened = true
			Audio.play("Tachan", nil, 1)
			Fx.confetti(home + UP * 22, 26)
		end
		local lift = UP * ((1 - fall) * 60 + leave * leave * 60)
		for _, strip in strips do
			local wide = 6.2 - 4 * open
			local across = (strip.Index + 0.5) * wide + open * (folds * 6.2 - folds * 2.2)
			local wave = math.sin(age * 5 + strip.Index * 1.3) * (0.7 + open * 0.6)
			strip.Part.Size = v3(wide + 0.3, tall, 1.8)
			strip.Part.CFrame = (base + lift) * at(strip.Side * across, tall / 2, wave)
		end
		top.CFrame = (base + lift) * at(0, tall + 1, -1)
		return nil
	end)
	local spot = view.Center
	task.delay(1.1, function()
		Fx.emit("Star", spot, 12, PALE, 1.6)
	end)
end

function own.Fall(view)
	BossFx.wash(nil, 0.3)
	Fx.bits(
		view.Center + UP * 8,
		14,
		{ Colors = { THREAD, PALE }, Speed = 14, Up = 8, Size = 0.4, Life = 1.2, Glow = true }
	)
	Audio.play("Corte", view.Center, 1.4, 0.8)
	Audio.play("Piojeza", view.Center, 1.3, 1.3)
	Audio.play("Cuerda", view.Center, 1.2, 0.6)
end

-- La despedida: la luz se le escapa de un hipo y vuelve al cofre, la corona se queda dando vueltas en el suelo y ella sale
-- corriendo hacia el agua, mucho más pequeña de lo que parecía.
local GONE = 5.6
local function ground(x: number, y: number, z: number): number
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { Make.Folder }
	local hit = Workspace:Raycast(v3(x, y + 34, z), UP * -90, params)
	return if hit then math.max(hit.Position.Y, 0) else 0
end

local function farewell(view: View)
	local puppet, scale = view.Puppet, view.Scale
	local home = view.Holder:GetAttribute("Home")
	local start = view.Base
	local center = if typeof(home) == "Vector3" then home else start.Position
	local throne = center + BossConfig.piojeza.Throne
	-- Hacia el mar por el lado contrario al faro
	local out = v3(start.X - center.X, 0, start.Z - center.Z)
	local way = if out.Magnitude > 4 then out.Unit else v3(-0.8, 0, 0.6)
	if way.Z < -0.3 then
		way = v3(if way.X < 0 then -1 else 1, 0, 0.3).Unit
	end
	local crownAt, crownFloor = start.Position + UP * 7 * scale, ground(start.X, start.Y, start.Z)
	local crown = puppet.Bones.Crown
	local light = puppet.Bones.Light
	local age, tick = 0, 0
	local said, freed, gone = false, false, false
	view.Pose = Pose.Rest
	Audio.play("Piojeza", start.Position, 1.4, 1.2)
	BossFx.wash(nil, 0.2)
	Fx.explosion(view.Center, 9, "Slam")
	CameraController.shake(0.8)

	Fx.run(function(dt)
		age += dt
		tick += dt
		local now = os.clock()
		if age >= GONE then
			Fx.emit("Star", crownAt, 14, nil, 1.4)
			puppet.Model:Destroy()
			return true
		end
		local base = start
		local flee = age - 1.7
		local body: CFrame
		if flee < 0 then
			-- Hip… hip… ¡HIC!
			view.Look = if freed then 0 else view.Look
			body = animate(view, age, 0, now)
			if age > 0.9 and not freed then
				freed = true
				local mouth = start.Position + UP * 4.4 * scale
				BossFx.write(mouth + UP * 6, "¡HIC!", "Good", 60, 1.2)
				Fx.sphere(mouth, 1, 16, PALE, 0.5, 0.1)
				Fx.emit("Star", mouth, 30, PALE, 2.2)
				Audio.play("Pop", mouth, 1.6, 0.6)
				Audio.play("Destello", mouth, 1.3)
			end
		else
			-- Con los brazos en alto, a saltos hasta el agua
			local hop = 0.3
			local count = flee / hop
			local far = math.min(count, 9) * 20
			local spot = start.Position + way * far
			local floor = ground(spot.X, start.Y, spot.Z)
			local lift = math.sin(count % 1 * math.pi) * 6
			view.Pose = Pose.Flee
			view.Look = 0
			base = CFrame.lookAlong(v3(spot.X, floor + lift, spot.Z), way)
			body = animate(view, flee, 0, now)
			if not said then
				said = true
				BossFx.write(start.Position + UP * 12, "¡ME LAS PAGARÁN, PLEBEYOS!", "Note", 44, 2)
				Audio.play("Piojeza", start.Position, 1.4, 1.5)
			end
			if tick > 0.1 then
				tick = 0
				Fx.emit("Dust", base.Position, 3, nil, 1.4)
			end
			if count >= 9 or floor < 1 and count > 3 then
				if not gone then
					gone = true
					Fx.splash(v3(spot.X, 0, spot.Z), 1.6)
				end
				base = Sculpt.PARKED
			end
		end
		-- La corona cae, rebota y gira como una moneda
		local fall = math.max(age - 0.5, 0)
		local drop = math.max(crownAt.Y - 40 * fall * fall, crownFloor + 0.4)
		local spin = math.max(1 - fall / 4.4, 0)
		if age > 0.5 then
			crown.World = at(start.X, drop, start.Z)
				* turn(0, fall * (9 + 14 * (1 - spin)), 0)
				* turn(0.62 * spin * math.min(fall * 2, 1), 0, 0)
		end
		-- La luz sale despacio y luego vuela al cofre
		if freed then
			local k = math.clamp((age - 0.9) / 1.7, 0, 1)
			local from = start.Position + UP * 5 * scale
			local spot = from:Lerp(throne, k * k * (3 - 2 * k)) + UP * math.sin(k * math.pi) * 20
			light.World = at(spot)
			if k < 1 then
				Fx.emit("Spark", spot, 1, PALE, 1.4)
			elseif light.World and age < 2.7 then
				Fx.sphere(throne, 2, 14, PALE, 0.5, 0.2)
			end
			if k >= 1 then
				light.World = Sculpt.PARKED
			end
		end
		local whole = base * (body.Rotation + body.Position * scale)
		view.Base, view.Whole = base, whole
		for _, piece in puppet.Pieces do
			local bone = piece.Bone
			piece.Part.CFrame = (bone.World or whole * bone.Pivot * bone.Pose) * piece.Offset
		end
		return nil
	end)
end

return {
	{
		Species = "piojeza",
		Behavior = "Puppeteer",
		Voice = "Piojeza",
		Exposed = "¡Ahora, dale!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Farewell = farewell,
		Own = own,
	},
} :: { Sculpt.Skin }
