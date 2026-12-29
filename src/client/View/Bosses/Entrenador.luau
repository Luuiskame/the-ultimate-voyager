--!strict
-- Coach Puffer: un pez globo profesor de gimnasia, con su silbato, su cinta en la frente y sus zapatillas. Se hincha de verdad:
-- sus piezas crecen y se separan, y las púas salen con ellas (inflate, más abajo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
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
local HALF, TAU = math.pi / 2, math.pi * 2
local M = Enum.Material
local Block, Ball = Enum.PartType.Block, Enum.PartType.Ball
local dark, pose = Sculpt.dark, Sculpt.pose
local HIDE, SKIN, CLOTH, METAL = Sculpt.HIDE, Sculpt.SKIN, Sculpt.CLOTH, Sculpt.METAL
local IVORY, INK = Sculpt.IVORY, Sculpt.INK

local BAND, SHORTS, SHOE = rgb(150, 52, 60), rgb(54, 76, 104), rgb(70, 128, 130)
local CHEEK, LIP, BRASS = rgb(206, 112, 88), rgb(150, 78, 66), rgb(217, 164, 65)
local RUBBER, STRIPE = rgb(196, 58, 48), rgb(239, 230, 207)

local LEGS = 1.45 -- a qué altura empieza el cuerpo
local THIN, WIDE = 1.7, 3.5 -- medio cuerpo, desinflado e hinchado
local BROW = 0.36

-- Lo que cambia al hincharse. Spot = dónde va, con el cuerpo de radio 1. Grow = cuánto crece con él (1 = lo mismo).
-- Fold = cuánto se esconde al desinflarse (las púas). Rest = lo que sobresale de ahí, en studs. Brow = es una ceja: cuánto se
-- inclina, enfadado; al quedarse sin aire se inclina al revés.
type Grown = {
	Piece: Sculpt.Piece,
	Size: Vector3,
	Turn: CFrame,
	Spot: Vector3,
	Grow: number,
	Fold: number,
	Rest: Vector3,
	Brow: number?,
}
type Balloon = { Parts: { Grown }, Radius: number, Squash: number, Worry: number }
local balloons = setmetatable({}, { __mode = "k" }) :: { [Sculpt.Puppet]: Balloon }

-- Hacia dónde apunta cada púa
local SPIKES = {
	v3(0.52, 0.86, 0.2),
	v3(-0.52, 0.86, 0.2),
	v3(0, 1, 0.3),
	v3(0, 0.72, 0.8),
	v3(0.98, 0.42, 0.1),
	v3(-0.98, 0.42, 0.1),
	v3(1, -0.02, 0.42),
	v3(-1, -0.02, 0.42),
	v3(0.92, 0.1, -0.5),
	v3(-0.92, 0.1, -0.5),
	v3(0.5, 0.3, 0.96),
	v3(-0.5, 0.3, 0.96),
	v3(0.72, -0.4, 0.72),
	v3(-0.72, -0.4, 0.72),
}

local function build(k: Kit, variant: MonsterConfig.Variant)
	local main, light = variant.Body, variant.Accent
	local shade = dark(main, 0.3)
	local grown: { Grown } = {}

	-- `size` es la de cuando está desinflado
	local function add(
		bone: Sculpt.Bone,
		size: Vector3,
		spot: Vector3,
		color: Color3,
		look: Make.Look?,
		o: { Turn: CFrame?, Grow: number?, Fold: number?, Rest: Vector3?, Brow: number? }?
	)
		local spin = if o and o.Turn then o.Turn else CFrame.identity
		local rest = if o and o.Rest then o.Rest else Vector3.zero
		k.Add(bone, size, spin + spot * THIN + rest, color, look)
		table.insert(grown, {
			Piece = Sculpt.last(k),
			Size = size,
			Turn = spin,
			Spot = spot,
			Grow = if o and o.Grow then o.Grow else 1,
			Fold = if o and o.Fold then o.Fold else 0,
			Rest = rest,
			Brow = o and o.Brow,
		})
	end

	local body = k.Bone("Body", at(0, LEGS + THIN, 0))
	-- Una bola hecha con seis cajas: tres barras cruzadas y tres planchas que redondean las esquinas
	add(body, v3(1.94, 1, 1) * THIN, Vector3.zero, main, HIDE)
	add(body, v3(1, 1.94, 1) * THIN, Vector3.zero, main, HIDE)
	add(body, v3(1, 1, 1.94) * THIN, Vector3.zero, main, HIDE)
	add(body, v3(1.54, 1.54, 1) * THIN, Vector3.zero, dark(main, 0.06), HIDE)
	add(body, v3(1.54, 1, 1.54) * THIN, Vector3.zero, dark(main, 0.03), HIDE)
	add(body, v3(1, 1.54, 1.54) * THIN, Vector3.zero, dark(main, 0.09), HIDE)
	-- La barriga
	add(body, v3(1.6, 0.6, 1.6) * THIN, v3(0, -0.34, -0.02), light, SKIN)
	add(body, v3(1.06, 0.66, 0.4) * THIN, v3(0, -0.3, -0.81), light, SKIN)
	-- Manchas en el lomo
	add(body, v3(0.5, 0.08, 0.6) * THIN, v3(0.12, 0.97, 0.12), shade, SKIN)
	add(body, v3(0.08, 0.5, 0.56) * THIN, v3(0.97, 0.2, 0.1), shade, SKIN)
	add(body, v3(0.08, 0.42, 0.42) * THIN, v3(-0.97, 0.14, -0.06), shade, SKIN)
	-- Pantalón corto, con su raya
	add(body, v3(1.3, 0.5, 1.3) * THIN, v3(0, -0.72, 0), SHORTS, CLOTH)
	for _, side in { -1, 1 } do
		add(body, v3(0.08, 0.5, 0.3) * THIN, v3(side * 0.65, -0.72, 0), STRIPE, CLOTH)
	end
	-- La cinta de la frente y su lazo
	add(body, v3(1.6, 0.22, 1.6) * THIN, v3(0, 0.62, 0), BAND, SKIN)
	for _, side in { -1, 1 } do
		add(body, v3(0.4, 1.1, 0.16), v3(side * 0.14, 0.5, 0.92), dark(BAND, if side < 0 then 0.2 else 0), SKIN, {
			Turn = turn(-0.55, 0, side * 0.45),
			Grow = 0.5,
		})
	end
	-- La cola
	add(body, v3(0.26, 1.5, 1.2), v3(0, -0.06, 1.02), shade, SKIN, { Rest = v3(0, 0, 0.4), Grow = 0.6 })
	for _, way in SPIKES do
		local out = way.Unit
		add(body, v3(0.34, 1.6, 0.34), out * 1.16, IVORY, nil, {
			Turn = CFrame.lookAlong(Vector3.zero, out) * turn(-HALF, 0, 0),
			Grow = 0.6,
			Fold = 0.36,
		})
	end

	-- La cara gira por su cuenta alrededor del cuerpo
	local face = k.Bone("Face", at(0, LEGS + THIN, 0))
	for _, side in { -1, 1 } do
		local eye = v3(side * 0.37, 0.36, -1)
		add(face, v3(1, 1.05, 0.44), eye, IVORY, nil, { Grow = 0.5 })
		add(face, v3(0.42, 0.6, 0.12), eye, INK, nil, { Rest = v3(side * -0.1, -0.05, -0.22), Grow = 0.5 })
		add(face, v3(1.24, 0.38, 0.7), eye, dark(shade, 0.4), CLOTH, {
			Turn = turn(0, 0, side * BROW),
			Rest = v3(0, 0.54, -0.08),
			Grow = 0.5,
			Brow = side * BROW,
		})
		add(face, v3(0.4, 0.36, 0.26) * THIN, v3(side * 0.62, -0.1, -0.78), CHEEK, SKIN)
		add(
			face,
			v3(0.4, 0.5, 0.18),
			v3(0, -0.14, -1.02),
			IVORY,
			nil,
			{ Rest = v3(side * 0.21, -0.34, -0.2), Grow = 0.3 }
		)
	end
	add(face, v3(1.3, 0.5, 0.5), v3(0, -0.14, -1.02), LIP, SKIN, { Grow = 0.3 })
	add(face, v3(0.3, 0.26, 0.9), v3(0, -0.14, -1.02), BRASS, METAL, { Rest = v3(0.52, 0, -0.6), Grow = 0 })
	add(face, v3(0.44, 0.8, 0.8), v3(0, -0.14, -1.02), BRASS, Sculpt.DISC, { Rest = v3(0.52, -0.16, -1.2), Grow = 0 })
	balloons[k.Puppet] = { Parts = grown, Radius = THIN, Squash = 1, Worry = 0 }
	k.Add(k.Bone("Tongue", at()), v3(0.5, 0.95, 0.2), at(0, -0.4, 0), rgb(196, 96, 104), SKIN)

	-- Los brazos son aletas con muñequera. En la izquierda, la lista de clase
	for _, side in { -1, 1 } do
		local fin = k.Bone(if side < 0 then "FinL" else "FinR", at(side * THIN, LEGS + THIN, -0.2))
		k.Add(fin, v3(1.4, 0.56, 0.96), at(side * 0.6, 0, 0), dark(main, 0.12), SKIN)
		k.Add(fin, v3(0.44, 0.7, 1.08), at(side * 1.25, 0, 0), BAND, CLOTH)
		k.Add(fin, v3(1.1, 0.42, 1.3), at(side * 1.95, 0, -0.1), main, SKIN)
		if side < 0 then
			k.Add(fin, v3(1.1, 0.14, 1.5), at(-2.2, 0.3, -0.5), Sculpt.TIMBER, Sculpt.WOOD)
			k.Add(fin, v3(0.9, 0.06, 1.2), at(-2.2, 0.4, -0.46), STRIPE)
		end
		local leg = k.Bone(if side < 0 then "LegL" else "LegR", at(side * 0.72, 1.6, 0.05))
		k.Add(leg, v3(0.6, 0.9, 0.6), at(0, -0.3, 0), dark(main, 0.16), SKIN)
		k.Add(leg, v3(0.74, 0.56, 0.74), at(0, -0.76, 0), STRIPE, CLOTH)
		k.Add(leg, v3(0.78, 0.15, 0.78), at(0, -0.66, 0), BAND, CLOTH)
		k.Add(leg, v3(1, 0.56, 1.75), at(0, -1.16, -0.26), SHOE, SKIN)
		k.Add(leg, v3(1.06, 0.2, 1.84), at(0, -1.5, -0.26), IVORY)
	end

	local ball = k.Bone("Ball", at())
	k.Add(ball, v3(1.7, 1.7, 1.7), at(), RUBBER, { Shape = Ball })
	k.Add(ball, v3(0.2, 1.74, 1.74), at(), STRIPE, { Shape = Enum.PartType.Cylinder })

	table.insert(k.Puppet.Weak, { Offset = v3(0, 2.1, -0.9) * k.Scale, Radius = 2.2 * k.Scale, Poses = { Pose.Rest } })
	k.Puppet.Height = 7.6 * k.Scale
end

-- Hincharse ------------------------------------------------------------------------------------------------

-- Pone el cuerpo a ese tamaño. `squash` = lo que se aplasta al caer (1 = nada). `worry` = de 0 (enfadado) a 1 (agobiado).
local function inflate(view: View, radius: number, squash: number, worry: number)
	local balloon = balloons[view.Puppet]
	if
		not balloon
		or (
			math.abs(balloon.Radius - radius) < 0.004
			and math.abs(balloon.Squash - squash) < 0.004
			and balloon.Worry == worry
		)
	then
		return
	end
	balloon.Radius, balloon.Squash, balloon.Worry = radius, squash, worry
	local times, folded = radius / THIN, 1 - (radius - THIN) / (WIDE - THIN)
	for _, part in balloon.Parts do
		local grow = 1 + part.Grow * (times - 1)
		local size = part.Size * grow
		if part.Grow == 1 then
			size = v3(size.X, size.Y * squash, size.Z)
		end
		local reach = radius * (1 - part.Fold * math.clamp(folded, 0, 1))
		part.Piece.Part.Size = size * view.Scale
		local spin = if part.Brow then turn(0, 0, part.Brow * (1 - 2 * worry)) else part.Turn
		part.Piece.Offset = spin
			+ (v3(part.Spot.X * reach, part.Spot.Y * reach * squash, part.Spot.Z * reach) + part.Rest * grow)
				* view.Scale
	end
end

-- Lo que recuerda entre un cuadro y otro: cómo está de hinchado (-1 = aún no se sabe) y a qué altura iba botando.
type Air = { At: number, Swell: number, High: number }
local airs = setmetatable({}, { __mode = "k" }) :: { [Sculpt.Puppet]: Air }

-- Movimiento -----------------------------------------------------------------------------------------------

local BEAT = 1.9 -- segundos de cada bote, mientras espera
local LEAP = 14 -- y hasta dónde llega

local function animate(view: View, t: number, walk: number, now: number): CFrame
	local state = view.Pose
	local air = airs[view.Puppet]
	if not air then
		air = { At = now, Swell = -1, High = 0 }
		airs[view.Puppet] = air
	end
	local dt = math.clamp(now - air.At, 0, 0.1)
	air.At = now

	local pace = math.clamp(view.Speed / 24, 0, 1.4)
	local swell, rate, squash = 0.1 + math.sin(now * 2.4) * 0.05, 9, 1
	local lift, spin = math.abs(math.sin(walk)) * 0.5 * pace, CFrame.identity
	local stare = turn(math.sin(now * 1.3) * 0.05, math.sin(now * 0.9) * 0.22, 0)
	local left: CFrame = turn(math.sin(walk) * 0.8 * pace, 0, 0.55 + math.sin(now * 2.2) * 0.06)
	local right: CFrame = turn(-math.sin(walk) * 0.8 * pace, 0, -0.55 - math.sin(now * 2.2) * 0.06)
	local legL: CFrame, legR: CFrame = turn(-math.sin(walk) * 0.9 * pace, 0, 0), turn(math.sin(walk) * 0.9 * pace, 0, 0)
	local holds, worry = false, 0

	if state == Pose.Hidden then
		-- Entrena sin parar: bote normal, voltereta, bote en estrella, voltereta...
		local u, count = now % BEAT / BEAT, math.floor(now / BEAT) % 4
		local open = math.sin(u * math.pi)
		lift = 4 * u * (1 - u) * LEAP
		air.High = lift
		swell, rate = 0.42, 30
		squash = 1 - 0.34 * math.exp(-u * 16) - 0.24 * math.exp(-(1 - u) * 22)
		stare = CFrame.identity
		if count == 1 or count == 3 then
			spin = turn((if count == 1 then -1 else 1) * TAU * (u * u * (3 - 2 * u)), 0, 0)
			left = turn(1.2 * open, 0, 0.4)
			right = turn(1.2 * open, 0, -0.4)
			legL = turn(1.3 * open, 0, 0)
			legR = turn(1.3 * open, 0, 0)
		else
			local wide = if count == 2 then 1.1 * open else 0.3 * open
			left = turn(0, 0, 0.4 - 1.5 * open)
			right = turn(0, 0, -0.4 + 1.5 * open)
			legL = turn(0, 0, -wide)
			legR = turn(0, 0, wide)
		end
	elseif state == Pose.Roar then
		-- Baja de golpe, saca pecho y pita
		local k = math.min(t / 0.22, 1)
		local blow = if t > 0.4 and t < 1.3 then 1 else 0
		lift = air.High * (1 - k * k)
		swell = 0.5 + blow * 0.12
		squash = 1 - 0.3 * math.exp(-math.max(t - 0.22, 0) * 9) * k
		stare = turn(0.2 * k, 0, 0)
		left = turn(0, 0.5, 0.95 * k)
		right = turn(0, -0.5, -0.95 * k)
		spin = turn(0.1 * k + math.sin(now * 44) * 0.03 * blow, 0, math.sin(now * 38) * 0.03 * blow)
	elseif state == Pose.Windup then
		-- Balón arriba
		local k = 1 - (1 - math.min(t / 0.35, 1)) ^ 2
		holds = true
		right = at(-0.2 * k, 1.2 * k, 0.5 * k) * turn(0.2, 0, 0.5 + 0.8 * k)
		left = turn(0.3 * k, 0, 0.2)
		spin = turn(0.2 * k, -0.3 * k, 0)
		lift = math.abs(math.sin(now * 14)) * 0.2
	elseif state == Pose.Throw then
		local k = math.min(t / 0.12, 1)
		right = at(0, 0.6 * (1 - k), -0.8 * k) * turn(0, 0.9 * k, 1.3 - 1.7 * k)
		spin = turn(0.2 - 0.46 * k, -0.3 + 0.6 * k, 0)
		legL = turn(0.4 * k, 0, 0)
	elseif state == Pose.Charge then
		-- Coge aire
		local k = math.min(t / 0.95, 1)
		swell, rate = 0.1 + 0.9 * k ^ 0.7, 16
		squash = 1 + math.sin(now * 32) * 0.025 * k
		stare = turn(0.2, 0, 0)
		left = turn(0, 0, 0.5 - 1.1 * k)
		right = turn(0, 0, -0.5 + 1.1 * k)
		spin = turn(0.14 * k, 0, math.sin(now * 40) * 0.03 * k)
	elseif state == Pose.Air then
		swell, rate = 1, 16
		spin = turn(-t * 9.5, 0, 0)
		left = turn(1.1, 0, 0.2)
		right = turn(1.1, 0, -0.2)
		legL = turn(1.2, 0, 0)
		legR = turn(1.2, 0, 0)
		stare = CFrame.identity
	elseif state == Pose.Beat then
		swell, rate = 1, 16
		squash = 1 - 0.44 * math.exp(-t * 8) * math.cos(t * 20)
		left = turn(0, 0, -0.7 * math.exp(-t * 5))
		right = turn(0, 0, 0.7 * math.exp(-t * 5))
	elseif state == Pose.Spin then
		-- Se le escapa el aire y sale volando sin control
		swell, rate = math.max(1 - t / 2.1, 0), 14
		lift = 1.6
		squash = 1 + math.sin(now * 46) * 0.07
		spin = turn(t * 13, t * 9, math.sin(now * 21) * 0.5)
		left = turn(0, 0, math.sin(now * 40) * 0.8)
		right = turn(0, 0, math.cos(now * 37) * 0.8)
		legL = turn(math.sin(now * 35) * 0.8, 0, 0)
		legR = turn(math.cos(now * 33) * 0.8, 0, 0)
	elseif state == Pose.Rest then
		-- Sentado en el suelo, sin aire y sin aliento
		local pant = math.sin(now * 11)
		swell, rate = 0, 12
		squash = 0.74 + pant * 0.05
		lift = -1.25 + math.max(1 - t / 0.25, 0) * 2
		stare = turn(0.12 + pant * 0.05, math.sin(now * 2.6) * 0.3, math.sin(now * 3.1) * 0.12)
		spin = turn(0.16, 0, math.sin(now * 2.4) * 0.08)
		left = at(0, -0.5, 0) * turn(0, 0.3, 0.9)
		right = at(0, -0.5, 0) * turn(0, -0.3, -0.9)
		legL = at(-0.7, 0.25, 0) * turn(0, 1.05, 0) * turn(1.45, 0, 0)
		legR = at(0.7, 0.25, 0) * turn(0, -1.05, 0) * turn(1.45, 0, 0)
		worry = 1
	elseif state == Pose.Cast then
		-- Señala el suelo con las dos aletas y pita
		local k = 1 - (1 - math.min(t / 0.25, 1)) ^ 2
		swell = 0.45
		left = turn(0.5 * k, 0, 0.55 + 0.6 * k)
		right = turn(0.5 * k, 0, -0.55 - 0.6 * k)
		lift = math.abs(math.sin(now * 11)) * 0.7
		spin = turn(-0.1 * k, 0, math.sin(now * 42) * 0.03)
	elseif state == Pose.Laugh then
		-- Bota en el sitio mientras los demás huyen del suelo
		local bob = math.abs(math.sin(now * 6.5))
		swell, squash = 0.5, 0.86 + bob * 0.18
		lift = bob * 2
		right = turn(0, 0.8 + math.sin(now * 13) * 0.3, 0.2)
		left = turn(0, 0, 0.9)
		stare = turn(0.1, math.sin(now * 5) * 0.2, 0)
	elseif state == Pose.Slash then
		-- Una flexión: abajo del todo, golpea el suelo con la barriga
		local dip = math.sin(math.clamp(t / 0.92, 0, 1) * math.pi)
		swell = 0.34
		squash = 1 - 0.2 * dip
		lift = -0.5 - 1.05 * dip
		spin = turn(-1.15, 0, 0)
		stare = turn(0.75, 0, 0)
		left = at(0.3, 0.2 + 0.5 * dip, -1.2) * turn(0, -1.1, 0.5 - 0.9 * dip)
		right = at(-0.3, 0.2 + 0.5 * dip, -1.2) * turn(0, 1.1, -0.5 + 0.9 * dip)
		legL, legR = at(0, 0, 0.7) * turn(-0.2, 0, 0), at(0, 0, 0.7) * turn(-0.2, 0, 0)
	end

	air.Swell = if air.Swell < 0 then swell else air.Swell + (swell - air.Swell) * math.min(dt * rate, 1)
	local radius = THIN + (WIDE - THIN) * air.Swell
	inflate(view, radius, squash, worry)
	-- El cuerpo crece hacia arriba desde las piernas, y las aletas se apartan con él
	local rise = radius * squash * 0.97 - THIN + air.Swell * 0.5
	pose(view, "Body", at(0, rise, 0))
	pose(view, "Face", at(0, rise, 0) * stare)
	pose(view, "FinL", at(THIN - radius, rise, 0) * left)
	pose(view, "FinR", at(radius - THIN, rise, 0) * right)
	pose(view, "LegL", at((THIN - radius) * 0.45, 0, 0) * legL)
	pose(view, "LegR", at((radius - THIN) * 0.45, 0, 0) * legR)
	if holds then
		Sculpt.follow(view, "Ball", "FinR", at(v3(THIN + 2.1, LEGS + THIN + 1.15, -0.2) * view.Scale))
	else
		Sculpt.park(view, "Ball")
	end
	if worry > 0 then
		local mouth = v3(-0.2, LEGS + THIN - 0.34 * squash, -radius * 1.02 - 0.36)
		Sculpt.follow(view, "Tongue", "Face", at(mouth * view.Scale) * turn(-0.35 + math.sin(now * 11) * 0.16, 0, 0.1))
	else
		Sculpt.park(view, "Tongue")
	end
	local heart = at(0, LEGS + THIN + rise, 0)
	return at(0, lift, 0) * heart * spin * heart:Inverse()
end

local beat = 0
local function frame(view: View, dt: number, _now: number)
	beat += dt
	if beat < 0.05 then
		return
	end
	beat = 0
	local state = view.Pose
	if state == Pose.Spin then
		Fx.emit("Smoke", view.Center, 2, STRIPE, 1.3)
	elseif state == Pose.Rest and math.random() < 0.3 then
		Fx.emit("Foam", Sculpt.point(view, v3(math.random(-1, 1), 5, -1)), 1) -- suda
	elseif state == Pose.Charge then
		local spot = view.Center + v3(math.random(-9, 9), math.random(-2, 8), math.random(-9, 9))
		Fx.tracer(spot, spot:Lerp(view.Center, 0.6), STRIPE, 0.2)
	end
end

local own: { [string]: (View, ...any) -> () } = {}

function own.Whistle(view)
	Audio.play("Silbato", view.Center)
	Fx.ring(view.Center + UP * 3, 3, 16, STRIPE, 0.4, 0.5)
end

function own.Inhale(view)
	Audio.play("Aspirar", view.Center, 0.5, 1.9)
end

-- Cae a plomo y rebota.
function own.Boing(view, last: boolean)
	local spot = view.Base.Position
	Audio.play("Rebote", spot, 2, if last then 0.5 else 0.62)
	Fx.emit("Dust", spot + UP, 10, nil, 2.2)
	CameraController.shakeFrom(spot, 0.6, 130)
end

-- Se le escapa el aire.
function own.Zoom(view)
	Audio.play("Vapor", view.Center, 1.6, 1.5)
	Audio.play("Goma", view.Center, 1.2, 1.5)
end

function own.Flop(view)
	local spot = view.Base.Position
	Fx.emit("Dust", spot + UP, 8, nil, 2)
	Audio.play("Goma", spot, 1.4, 0.55)
end

-- Cuenta las flexiones a su manera.
function own.Count(view, words: string)
	BossFx.write(view.Base.Position + UP * (view.Puppet.Height * 0.8), words, "Note", 44, 0.8)
	Audio.play("Anclazo", view.Base.Position, 0.7, 1.3)
	Fx.emit("Dust", view.Base.Position + UP, 6, nil, 2)
end

-- Un balón que va botando en línea recta. Donde bota lo marca el guion, con círculos.
function own.Ball(view, from: Vector3, way: Vector3, step: number, hops: number, tempo: number)
	local ball = Fx.take(Ball, RUBBER, M.SmoothPlastic, 0)
	local band = Fx.take(Enum.PartType.Cylinder, STRIPE, M.SmoothPlastic, 0)
	ball.Size, band.Size = v3(3.4, 3.4, 3.4), v3(0.4, 3.5, 3.5)
	Audio.play("Latigazo", view.Center, 0.6, 1.5)
	local facing = CFrame.lookAlong(Vector3.zero, way)
	local age, landed = 0, 0
	Fx.run(function(dt)
		age += dt
		local hop = math.floor(age / tempo)
		if hop > landed then
			landed = hop
			local spot = from + way * step * hop
			Audio.play("Rebote", spot, 1.1, 1.5)
			Fx.emit("Dust", spot + UP * 0.5, 4, nil, 1.4)
		end
		if hop >= hops then
			Fx.emit("Smoke", ball.Position, 3, RUBBER, 1)
			Fx.give(ball)
			Fx.give(band)
			return true
		end
		local u = age / tempo - hop
		local high = if hop == 0 then 7 * (1 - u) + math.sin(u * math.pi) * 3 else math.sin(u * math.pi) * 6.5
		local spot = from + way * step * (hop + u) + UP * (1.7 + high)
		ball.CFrame = at(spot) * facing * turn(-age * 9, 0, 0)
		band.CFrame = ball.CFrame
		return nil
	end)
end

-- El suelo es lava: parpadea, sube y se vuelve a ir. `floor` = lo que mide.
function own.Lava(_view, center: Vector3, floor: Vector3, warn: number, seconds: number)
	local glow = Fx.take(Block, Sculpt.EMBER, M.Neon, 1)
	local crust = Fx.take(Block, rgb(214, 84, 30), M.CrackedLava, 0)
	glow.Size, crust.Size = v3(floor.X, 0.3, floor.Z), v3(floor.X, 1.4, floor.Z)
	local age, ticks, bubble = 0, 0, 0
	Fx.run(function(dt)
		age += dt
		if age < warn then
			-- Tres avisos, cada uno más fuerte
			local step = math.floor(age / warn * 3)
			if step >= ticks then
				ticks = step + 1
				Audio.play("Tac", center, 1.6, 0.8 + step * 0.2)
			end
			local u = age / warn * 3 % 1
			glow.Transparency = 0.35 + 0.6 * u
			glow.CFrame = at(center + UP * 0.2)
			crust.CFrame = Sculpt.PARKED
			return nil
		end
		local hot = age - warn
		if ticks < 9 then
			ticks = 9
			Audio.play("LlamaGrande", center, 0.9)
			BossFx.wash(rgb(255, 214, 178), seconds)
			CameraController.shakeFrom(center, 0.5, 160)
		end
		local up = math.min(hot / 0.18, 1, math.max((seconds + 0.35 - hot) / 0.35, 0))
		glow.CFrame = Sculpt.PARKED
		crust.CFrame = at(center + UP * (-0.8 + 0.75 * up + math.sin(hot * 5) * 0.06))
		bubble += dt
		if bubble > 0.05 and hot < seconds then
			bubble = 0
			local x, z = (math.random() - 0.5) * floor.X, (math.random() - 0.5) * floor.Z
			Fx.emit("Fire", center + v3(x, 0.8, z), 2, nil, 1.5)
		end
		if hot > seconds + 0.35 then
			Fx.give(glow)
			Fx.give(crust)
			return true
		end
		return nil
	end)
end

return {
	{
		Species = "entrenador",
		Face = { At = Vector3.new(0, 3.5, -1), Size = 5.4 },
		Behavior = "Coach",
		Voice = "Goma",
		Pitch = 0.5,
		Exposed = "He's out of air!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
