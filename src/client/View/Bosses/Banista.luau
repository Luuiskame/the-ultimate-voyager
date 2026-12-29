--!strict
-- Sir Sudsworth: un elefante marino muy fino que no piensa salir del baño. Lleva gorro de ducha, monóculo, toalla al cuello y
-- su pato. La trompa es su manguera: se levanta para apuntar, se estira para escupir y se hincha cuando traga.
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
local UP = Vector3.yAxis
local HALF, TAU = math.pi / 2, math.pi * 2
local M = Enum.Material
local Block, Ball, Cylinder = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local dark, pose, follow = Sculpt.dark, Sculpt.pose, Sculpt.follow
local HIDE, SKIN, WOOD, METAL = Sculpt.HIDE, Sculpt.SKIN, Sculpt.WOOD, Sculpt.METAL
local IVORY, INK = Sculpt.IVORY, Sculpt.INK
local RULES = BossConfig.banista

local CAP, SPOT = rgb(226, 214, 186), rgb(70, 136, 138)
local TOWEL, STRIPE = rgb(158, 56, 62), rgb(236, 226, 204)
local DUCK, BEAK = rgb(232, 178, 52), rgb(214, 112, 46)
local BRASS, FOAM, WATER = rgb(217, 164, 65), rgb(228, 238, 238), rgb(96, 164, 172)

-- Las piezas de la trompa, con su tamaño: se hinchan al tragar
type Fat = { Piece: Sculpt.Piece, Size: Vector3, Along: number }
local trunks = setmetatable({}, { __mode = "k" }) :: { [Sculpt.Puppet]: { Fat } }

local function build(k: Kit, variant: MonsterConfig.Variant)
	local main, light = variant.Body, variant.Accent
	local shade = dark(main, 0.28)

	-- El corpachón, cada vez más fino, y la cola
	local body = k.Bone("Body", at(0, 1.5, 1.4))
	k.Add(body, v3(3.9, 2.3, 3.2), at(0, 0, 0.2), main, HIDE)
	k.Add(body, v3(3.1, 3, 3), at(0, 0.02, 0.1), dark(main, 0.05), HIDE)
	k.Add(body, v3(2.9, 2.1, 2), at(0, -0.25, 2.4), dark(main, 0.08), HIDE)
	k.Add(body, v3(1.7, 1.5, 1.5), at(0, -0.5, 3.8), shade, HIDE)
	local tail = k.Bone("Tail", at(0, 0.9, 5.6))
	for _, side in { -1, 1 } do
		k.Add(tail, v3(1.1, 0.3, 1.9), at(side * 0.7, 0, 0.6) * turn(0, side * -0.5, 0), shade, SKIN)
	end

	-- El pecho, levantado, con la barriga clara y la toalla
	local chest = k.Bone("Chest", at(0, 1.2, 0))
	k.Add(chest, v3(4.1, 2.9, 2.9), at(0, 0.7, -0.5), main, HIDE)
	k.Add(chest, v3(3.4, 3.9, 3.1), at(0, 1, -0.4), dark(main, 0.04), HIDE)
	k.Add(chest, v3(2.7, 3, 0.5), at(0, 0.8, -1.95), light, SKIN)
	k.Add(chest, v3(3.6, 0.5, 3.2), at(0, 2.4, -0.4), shade, SKIN)
	k.Add(chest, v3(3.8, 0.8, 3.5), at(0, 2.95, -0.45), TOWEL, SKIN)
	for _, side in { -1, 1 } do
		local hang = at(side * 1.1, 1.9, -2.3) * turn(0.05, 0, side * 0.08)
		k.Add(chest, v3(0.95, 2.1, 0.32), hang, TOWEL, SKIN)
		k.Add(chest, v3(0.98, 0.4, 0.36), hang * at(0, -0.6, 0), STRIPE, SKIN)
	end

	-- La cabeza: hocico, bigotes, monóculo y párpados de quien se cree más que nadie
	local head = k.Bone("Head", at(0, 4.2, -0.6))
	k.Add(head, v3(2.7, 2.1, 2.5), at(0, 0.9, -0.2), main, HIDE)
	k.Add(head, v3(2.3, 2.5, 2.2), at(0, 0.9, -0.2), dark(main, 0.05), HIDE)
	k.Add(head, v3(2.5, 1.1, 1.1), at(0, 0.3, -1.6), light, SKIN)
	k.Add(head, v3(1.5, 0.34, 0.5), at(0, -0.36, -1.7), rgb(124, 62, 62), SKIN)
	for _, side in { -1, 1 } do
		k.Add(head, v3(1.3, 0.42, 0.4), at(side * 0.95, 0.06, -2.25) * turn(0, 0, side * 0.26), IVORY)
		k.Add(head, v3(0.36, 0.74, 0.36), at(side * 1.62, 0.5, -2.2) * turn(0, 0, side * -0.2), IVORY)
		local eye = at(side * 0.78, 1.32, -1.52)
		if side > 0 then
			k.Add(head, v3(0.14, 1.3, 1.3), eye * at(0, 0, 0.02) * turn(0, HALF, 0), BRASS, Sculpt.DISC)
			k.Add(head, v3(0.1, 1.7, 0.1), at(1.42, 0.5, -1.5) * turn(0, 0, 0.12), BRASS, METAL)
		end
		k.Add(head, v3(0.84, 0.74, 0.3), eye * at(0, 0, -0.1), IVORY)
		k.Add(head, v3(0.34, 0.42, 0.1), eye * at(side * -0.1, -0.08, -0.28), INK)
		k.Add(head, v3(0.96, 0.4, 0.44), eye * at(0, 0.24, -0.12) * turn(0, 0, side * 0.1), dark(main, 0.14), SKIN)
	end
	-- Gorro de ducha con lunares
	k.Add(head, v3(3.1, 0.36, 2.9), at(0, 1.98, -0.1), SPOT, SKIN)
	k.Add(head, v3(2.95, 1.1, 2.75), at(0, 2.6, -0.05), CAP, SKIN)
	k.Add(head, v3(2.1, 0.6, 2), at(0, 3.4, -0.05), CAP, SKIN)
	for _, spot in { v3(-0.8, 2.7, -1.4), v3(0.6, 2.5, -1.4), v3(1.45, 2.8, 0.3), v3(-1.45, 2.5, 0.5) } do
		local size = if math.abs(spot.X) > 1.2 then v3(0.14, 0.6, 0.6) else v3(0.6, 0.6, 0.14)
		k.Add(head, size, at(spot), SPOT, SKIN)
	end
	-- Su pato, en lo más alto
	local duck = k.Bone("Duck", at(0, 8, -0.65))
	k.Add(duck, v3(1.05, 0.7, 1.4), at(0, 0.25, 0), DUCK)
	k.Add(duck, v3(0.7, 0.64, 0.7), at(0, 0.85, -0.42), DUCK)
	k.Add(duck, v3(0.42, 0.16, 0.36), at(0, 0.8, -0.88), BEAK)
	k.Add(duck, v3(0.6, 0.4, 0.45), at(0, 0.5, 0.75) * turn(0.5, 0, 0), DUCK)

	-- La trompa cuelga de tres tramos
	local fats: { Fat } = {}
	local function fat(bone: Sculpt.Bone, size: Vector3, spot: CFrame, color: Color3, along: number)
		k.Add(bone, size, spot, color, SKIN)
		table.insert(fats, { Piece = Sculpt.last(k), Size = size, Along = along })
	end
	local first = k.Bone("TrunkA", at(0, 5, -2.2))
	fat(first, v3(1.5, 1.4, 1.4), at(0, 0, -0.45), main, 0)
	fat(first, v3(1.64, 1.54, 0.26), at(0, 0, -1), shade, 0.6)
	local second = k.Bone("TrunkB", at(0, 4.8, -3.2))
	fat(second, v3(1.34, 1.5, 1.24), at(0, -0.6, 0), dark(main, 0.04), 1.2)
	fat(second, v3(1.46, 0.26, 1.36), at(0, -1.24, 0), shade, 1.8)
	local third = k.Bone("TrunkC", at(0, 3.45, -3.2))
	fat(third, v3(1.16, 1.2, 1.08), at(0, -0.45, 0), main, 2.4)
	fat(third, v3(1.32, 0.36, 1.24), at(0, -1.1, 0), shade, 3)
	k.Add(third, v3(0.84, 0.1, 0.78), at(0, -1.3, 0), INK)
	trunks[k.Puppet] = fats

	for _, side in { -1, 1 } do
		local flipper = k.Bone(if side < 0 then "FlipL" else "FlipR", at(side * 1.9, 1.9, -0.9))
		k.Add(flipper, v3(0.9, 0.9, 1.5), at(side * 0.15, -0.1, 0), dark(main, 0.08), SKIN)
		k.Add(
			flipper,
			v3(2.3, 0.44, 1.5),
			at(side * 0.95, -0.85, -0.2) * turn(0, 0, side * -0.82),
			dark(main, 0.1),
			SKIN
		)
		k.Add(flipper, v3(1.1, 0.34, 1.7), at(side * 1.95, -1.7, -0.35), shade, SKIN)
	end

	-- Solo en el baño: el cepillo de la espalda y la espuma
	local brush = k.Bone("Brush", at())
	k.Add(brush, v3(0.34, 4.6, 0.34), at(), Sculpt.TIMBER, WOOD)
	k.Add(brush, v3(0.9, 1.5, 0.4), at(0, 2.7, 0), Sculpt.TIMBER, WOOD)
	k.Add(brush, v3(0.8, 1.4, 0.44), at(0, 2.7, -0.4), STRIPE)
	local foam = k.Bone("Foam", at())
	for index = 0, 8 do
		local angle, size = index / 9 * TAU + 0.3, 1.9 + index * 7 % 4 * 0.34
		local spot = at(math.cos(angle) * 3.2, size * 0.2, math.sin(angle) * 3.4 - 0.2)
		k.Add(foam, v3(size, size, size), spot, FOAM, { Shape = Ball })
	end

	local scale = k.Scale
	table.insert(k.Puppet.Weak, {
		Offset = v3(0, -0.9, 0) * scale,
		Radius = 2.2 * scale,
		Bone = "TrunkB",
		Poses = { Pose.Gape },
	})
	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 0.9, -1.4) * scale,
		Radius = 2.3 * scale,
		Bone = "Chest",
		Poses = { Pose.Rest },
	})
	for _, zone in
		{
			{ "Chest", v3(0, 1, -0.5), 2.6 },
			{ "Body", v3(0, 0, 1), 2.3 },
			{ "Head", v3(0, 1.2, -0.3), 2 },
		} :: { { any } }
	do
		table.insert(k.Puppet.Body, { Bone = zone[1], Offset = zone[2] * scale, Radius = zone[3] * scale })
	end
	k.Puppet.Height = 9 * scale
end

-- Movimiento -----------------------------------------------------------------------------------------------

local GULP = RULES.Gulp.Seconds

local function animate(view: View, t: number, walk: number, now: number): CFrame
	local state = view.Pose
	local pace = math.clamp(view.Speed / 22, 0, 1.3)
	local wave = math.sin(walk)
	-- Inclinaciones: positivo = hacia atrás (la trompa, hacia delante y arriba)
	local chest = -0.08 * pace + 0.17 * wave * pace + math.sin(now * 1.6) * 0.03
	local nod: CFrame = turn(-chest * 0.6, math.sin(now * 0.8) * 0.18, 0)
	local a, b, c = 0, 0.12 + math.sin(now * 1.8) * 0.14, 0.28 + math.sin(now * 1.8 - 0.8) * 0.2
	local aside = math.sin(now * 1.3) * 0.12
	local swell, bulge = 0, 0
	local rear: CFrame = at(0, math.max(-wave, 0) * 0.4 * pace, 0) * turn(-0.1 * wave * pace, 0, 0)
	local fin: CFrame = turn(math.sin(now * 2) * 0.05, 0, 0)
	local reach, raise = 0.5 * math.cos(walk) * pace, 0.35 * math.max(wave, 0) * pace
	local left: CFrame, right: CFrame = turn(0, -reach, -raise), turn(0, reach, raise)
	local whole: CFrame = at(0, math.max(wave, 0) * 0.7 * pace, 0)
	local bathing, floating = false, false

	if state == Pose.Hidden then
		-- En remojo, frotándose la espalda y tarareando
		bathing = true
		local scrub = math.sin(now * 5)
		chest = math.sin(now * 1.25) * 0.05
		nod = turn(0.05, math.sin(now * 0.7) * 0.2, math.sin(now * 2.5) * 0.12)
		b, c = 0.5 + math.sin(now * 2.5) * 0.25, 0.7 + math.sin(now * 2.5 - 0.7) * 0.3
		right = at(-0.3, 2.2 + scrub * 0.3, 0.9) * turn(-0.4, 0, 2.2)
		left = turn(0, 0, -0.5 + math.sin(now * 2.5) * 0.1)
		whole = at(0, -1.7, 0)
		Sculpt.place(view, "Brush", at(1.3, 3.6 + scrub * 0.7, 2.6) * turn(-0.24, 0, 0.42))
	elseif state == Pose.Roar then
		local k = 1 - (1 - math.min(t / 0.3, 1)) ^ 2
		chest = 0.3 * k
		nod = turn(0.12 * k, math.sin(now * 26) * 0.12 * k, 0)
		a, b, c = 0.2 * k, 2.4 * k + math.sin(now * 30) * 0.12, 0.5 * k + math.sin(now * 30 - 0.8) * 0.2
		left = turn(0, 0, -0.9 * k + math.sin(now * 20) * 0.2)
		right = turn(0, 0, 0.9 * k - math.sin(now * 20) * 0.2)
		whole = at(0, 0.3 * k + math.abs(math.sin(now * 15)) * 0.3, 0)
	elseif state == Pose.Windup then
		-- Carga la manguera: la trompa arriba y hacia atrás
		local k = 1 - (1 - math.min(t / 0.35, 1)) ^ 2
		chest = 0.26 * k
		nod = turn(0.06 * k, 0, 0)
		a, b, c, aside = 0.25 * k, 2.5 * k, 0.7 * k, 0
		swell, bulge = 0.18 * k, 0.12 * k
		whole = at(math.sin(now * 50) * 0.05 * k, 0, 0.5 * k)
	elseif state == Pose.Throw then
		-- Y la suelta: recta y temblando
		local kick = math.exp(-t * 5)
		chest = -0.16 - 0.1 * kick
		nod = turn(0.08, 0, 0)
		a, b, c, aside = 0.05, 1.5, 0.06, math.sin(now * 60) * 0.03
		swell, bulge = 0.1 * kick, 0.16 * kick
		whole = at(0, 0, 0.9 * kick) * turn(0.06 * kick, 0, 0)
	elseif state == Pose.Dive then
		local k = math.clamp(t / 0.7, 0, 1)
		chest, b, c = -0.6, -0.4, -0.2
		nod = turn(0.5, 0, 0)
		left = turn(0, 0.9, -0.5)
		right = turn(0, -0.9, 0.5)
		whole = at(0, 2, 0) * turn(0.55 - 1.9 * k, 0, 0) * at(0, -2, 0)
	elseif state == Pose.Air then
		-- ¡Al agua! Panza por delante, con todo abierto
		chest, a, b, c = -0.95, 0.3, 1.9 + math.sin(now * 24) * 0.2, 0.4 + math.sin(now * 24 - 1) * 0.3
		nod = turn(0.75, 0, 0)
		left = at(0, 0.5, 0) * turn(0, 0, -1.25 + math.sin(now * 22) * 0.2)
		right = at(0, 0.5, 0) * turn(0, 0, 1.25 - math.sin(now * 22) * 0.2)
		fin = turn(0.5, 0, 0)
		whole = turn(0.22 - t * 0.35, 0, 0)
	elseif state == Pose.Beat then
		local bounce = math.exp(-t * 5) * math.cos(t * 17)
		chest = -0.95 + 0.12 * bounce
		nod = turn(0.7, 0, 0)
		b, c = 0.8 + 0.6 * bounce, 0.4
		left = at(0, 0.2, 0) * turn(0, 0, -1)
		right = at(0, 0.2, 0) * turn(0, 0, 1)
		whole = at(0, -0.35 + 0.5 * math.abs(bounce) * math.min(t * 8, 1), 0)
	elseif state == Pose.Gape then
		-- Aspira: la trompa en el suelo, y los tragos que suben por ella
		local k, fill = math.min(t / 0.3, 1), math.min(t / GULP, 1)
		chest = -0.22 * k + 0.24 * fill
		nod = turn(-0.14 * k, 0, 0)
		a, b, c, aside = -0.35 * k, 0.16 * k, -0.1 * k, math.sin(now * 9) * 0.05
		swell, bulge = 0.75 * fill, 0.32 * k
		left = turn(0, 0, -0.25 * fill)
		right = turn(0, 0, 0.25 * fill)
		whole = at(math.sin(now * 55) * 0.09 * fill, 0.25 * fill, 0)
	elseif state == Pose.Spin then
		-- Da vueltas en el desagüe
		chest, a, b, c = 0.2, 0, 1.45, 0.1
		nod = turn(0.25, 0, math.sin(now * 13) * 0.2)
		left = turn(0, 0, -1.1)
		right = turn(0, 0, 1.1)
		whole = at(0, -0.8, 0) * turn(0, t * 11 * math.min(t / 0.6, 1), 0) * turn(0.16, 0, 0)
	elseif state == Pose.Cast then
		-- Tira de la cadena con la trompa
		local tug = math.max(math.sin(t * 11), 0) ^ 2
		chest = 0.3 - 0.28 * tug
		nod = turn(0.15 - 0.2 * tug, 0, 0)
		a, b, c, aside = 0.2, 2.7 - 0.9 * tug, -0.5, 0
		left = turn(0, 0, -0.5)
		right = turn(0, 0, 0.5)
		whole = at(0, -0.35 * tug, 0)
	elseif state == Pose.Rest then
		-- Panza arriba, pataleando, con el pato encima
		local k = 1 - (1 - math.min(t / 0.45, 1)) ^ 3
		floating = k > 0.6
		chest = -1 * k
		nod = turn(0.7 * k, math.sin(now * 3) * 0.2, 0)
		a, b, c = 0, -0.5 * k + math.sin(now * 4) * 0.15, -0.4 * k
		left = turn(0, 0, 0.5 + math.sin(now * 9) * 0.45)
		right = turn(0, 0, -0.5 + math.sin(now * 9 + 1.4) * 0.45)
		fin = turn(math.sin(now * 8) * 0.35, 0, 0)
		whole = at(0, 3.1 * k, 0) * turn(0, 0, (math.pi - 0.16) * k + math.sin(now * 4.4) * 0.1)
	end

	pose(view, "Body", rear)
	pose(view, "Tail", rear * fin)
	pose(view, "Chest", turn(chest, 0, 0))
	follow(view, "Head", "Chest", nod)
	follow(view, "TrunkA", "Head", turn(a, aside, 0))
	follow(view, "TrunkB", "TrunkA", turn(b, 0, aside))
	follow(view, "TrunkC", "TrunkB", turn(c, 0, aside))
	pose(view, "FlipL", left)
	pose(view, "FlipR", right)
	if floating then
		Sculpt.place(view, "Duck", at(0, -0.2 + math.sin(now * 5) * 0.12, -0.8) * turn(0, 0, math.pi))
	else
		follow(view, "Duck", "Head", turn(math.sin(now * 3) * 0.08, 0, math.sin(now * 2.3) * 0.1))
	end
	if bathing then
		Sculpt.place(view, "Foam", at(0, 2 + math.sin(now * 1.3) * 0.08, 0) * turn(0, now * 0.06, 0))
	else
		Sculpt.park(view, "Foam")
		Sculpt.park(view, "Brush")
	end
	for _, part in trunks[view.Puppet] or {} do
		local size = 1 + swell + bulge * math.max(math.sin(now * 13 + part.Along * 1.5), 0)
		part.Piece.Part.Size = part.Size * v3(size, 1, size) * view.Scale
	end
	return whole
end

local beat = 0
local function frame(view: View, dt: number, _now: number)
	beat += dt
	if beat < 0.08 then
		return
	end
	beat = 0
	local state = view.Pose
	if state == Pose.Hidden and math.random() < 0.35 then
		local angle = math.random() * TAU
		Fx.emit("Foam", view.Center + v3(math.cos(angle) * 6, 1, math.sin(angle) * 6), 1)
	elseif state == Pose.Rest and math.random() < 0.4 then
		Fx.emit("Star", view.Center + UP * 5, 1)
	elseif (state == Pose.Air or state == Pose.Spin) and math.random() < 0.8 then
		Fx.emit("Foam", view.Center, 2, nil, 1.4)
	end
end

-- Efectos --------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}

local function nozzle(view: View): Vector3
	return Sculpt.joint(view, "TrunkC", v3(0, -1.3, 0) * view.Scale)
end

-- Sale disparado del baño.
function own.Rise(view)
	Fx.splash(view.Base.Position + UP * 2, 1.2, true)
	Audio.play("ChapuzonGrande", view.Center, 1.2)
	CameraController.shakeFrom(view.Center, 0.7, 170)
end

-- La plancha.
function own.Splat(_view, spot: Vector3)
	Fx.splash(spot + UP, 1.3, true)
	Fx.shockwave(spot + UP * 0.4, 4, 17, 0.4, FOAM)
	Audio.play("ChapuzonGrande", spot, 1.4, 0.85)
	CameraController.shakeFrom(spot, 0.8, 170)
end

-- Borbotea y revienta hacia arriba.
function own.Geyser(_view, spot: Vector3, delay: number)
	local age, bubble = 0, 0
	Audio.play("Chapuzon", spot, 0.4, 1.7)
	Fx.run(function(dt)
		age += dt
		bubble += dt
		if age < delay then
			if bubble > 0.08 then
				bubble = 0
				local angle, reach = math.random() * TAU, math.random() * 5
				Fx.emit("Foam", spot + v3(math.cos(angle) * reach, 0.6, math.sin(angle) * reach), 2, nil, 1.3)
			end
			return nil
		end
		Fx.jet(spot - UP * 2, v3(0.01, 1, 0.01).Unit, 24, 8, 0.35)
		Fx.splash(spot + UP, 0.45, true)
		Audio.play("Geiser", spot, 0.8, 1.25)
		return true
	end)
end

-- Se bebe el suelo: el agua viene de todas partes a la trompa.
function own.Gulp(view, seconds: number)
	Audio.play("Aspirar", view.Center, 1, 0.8)
	local age, drop, gurgle = 0, 0, 0
	Fx.run(function(dt)
		age += dt
		drop += dt
		gurgle += dt
		if age > seconds or (age > 0.3 and view.Pose ~= Pose.Gape) then
			return true
		end
		if gurgle > 0.45 then
			gurgle = 0
			Audio.play("Chapuzon", view.Center, 0.5, 0.7 + age / seconds * 0.5)
		end
		if drop > 0.04 then
			drop = 0
			local tip, angle, reach = nozzle(view), math.random() * TAU, 8 + math.random() * 14
			local from =
				v3(tip.X + math.cos(angle) * reach, view.Base.Position.Y + 0.6, tip.Z + math.sin(angle) * reach)
			Fx.tracer(from, tip, FOAM, 0.5)
			Fx.emit("Foam", from, 1)
		end
		return nil
	end)
end

-- Se atraganta: le sale todo por donde entró.
function own.Choke(view)
	local tip = nozzle(view)
	Fx.splash(tip, 0.9)
	Fx.jet(tip, (UP * 0.8 + view.Base.LookVector).Unit, 16, 5, 0.4)
	Audio.play("Pop", tip, 1.4, 0.6)
	Audio.play("Foca", tip, 1, 1.3)
	CameraController.shakeFrom(tip, 0.6, 150)
end

-- Tira del tapón: sale volando con su cadena, y el suelo se convierte en un desagüe.
function own.Plug(view, center: Vector3, warn: number, seconds: number)
	local plug = Fx.take(Cylinder, INK, M.SmoothPlastic, 0)
	local hole = Fx.take(Cylinder, dark(WATER, 0.75), M.SmoothPlastic, 1)
	plug.Size, hole.Size = v3(2.4, 11, 11), v3(0.4, 18, 18)
	local links: { Part } = {}
	for _ = 1, 7 do
		local link = Fx.take(Block, rgb(110, 112, 118), M.Metal, 0)
		link.Size = v3(1.6, 2.4, 0.5)
		table.insert(links, link)
	end
	local arms: { Part } = {}
	for index = 1, 24 do
		table.insert(arms, Fx.take(Block, if index % 2 == 0 then FOAM else WATER, M.SmoothPlastic, 1))
	end
	local flat = turn(0, 0, HALF)
	local age, popped, drain = 0, false, 0
	Fx.run(function(dt)
		age += dt
		local rise = if age < warn
			then math.max(math.sin(age * 11), 0) * 1.2
			else (age - warn) * 46 - (age - warn) ^ 2 * 34
		local spin = if age < warn then 0 else (age - warn) * 7
		plug.CFrame = at(center + UP * (0.4 + rise)) * turn(spin, 0, spin * 0.6) * flat
		local grip = if age < warn then nozzle(view) else center + UP * (14 + rise)
		for index, link in links do
			link.CFrame = at((center + UP * (1.5 + rise)):Lerp(grip, index / 8)) * turn(0, index % 2 * HALF, 0)
		end
		if age < warn then
			return nil
		elseif not popped then
			popped = true
			Audio.play("Pop", center, 2, 0.45)
			Audio.play("Aspirar", center, 1.4, 0.6)
			Fx.splash(center + UP, 1.1)
			CameraController.shakeFrom(center, 0.8, 180)
		end
		local gone = age - warn
		local shown = math.min(gone / 0.4, 1, math.max((seconds - gone) / 0.4, 0))
		hole.CFrame = at(center + UP * 1.05) * flat
		hole.Transparency = 1 - 0.85 * shown
		for index, arm in arms do
			-- Tres brazos que giran y se cierran hacia el centro
			local along = ((index - 1) // 3 + 1 - gone * 1.5 % 1) / 8
			local angle = (index % 3) / 3 * TAU + along * 3.4 + gone * 2.6
			local spot = center + v3(math.cos(angle), 0, math.sin(angle)) * (6 + along * 46) + UP * (1 - along * 0.5)
			arm.Size = v3(3 + along * 13, 0.3, 1.6 + along * 2)
			arm.CFrame = at(spot) * turn(0, -angle - HALF + 0.35, 0)
			arm.Transparency = 1 - 0.7 * shown * math.min(along * 5, 1)
		end
		drain += dt
		if drain > 0.06 and gone < seconds then
			drain = 0
			local angle = math.random() * TAU
			Fx.emit("Foam", center + v3(math.cos(angle) * 9, 1.4, math.sin(angle) * 9), 2, nil, 1.5)
		end
		if gone > seconds + 0.1 then
			Fx.give(plug)
			Fx.give(hole)
			for _, list in { links, arms } do
				for _, part in list do
					Fx.give(part)
				end
			end
			return true
		end
		return nil
	end)
end

return {
	{
		Species = "banista",
		Face = { At = Vector3.new(0, 4.9, -1.2), Size = 5.8 },
		Behavior = "Bather",
		Voice = "Foca",
		Pitch = 0.8,
		Exposed = "Belly up!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
