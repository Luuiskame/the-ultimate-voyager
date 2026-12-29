--!strict
-- Madame Bobbin: una pez espada modista. La nariz es su aguja, y la bobina de la espalda le da el hilo: cose el suelo a
-- embestidas. Lleva un alfiletero de tomate por sombrero, la vela abierta como un cuello de reina y una falda de retales.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Audio = require(script.Parent.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Parent.Controllers.CameraController)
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
local Block, Cylinder = Enum.PartType.Block, Enum.PartType.Cylinder
local dark, pose, follow = Sculpt.dark, Sculpt.pose, Sculpt.follow
local HIDE, SKIN, METAL = Sculpt.HIDE, Sculpt.SKIN, Sculpt.METAL
local IVORY, INK = Sculpt.IVORY, Sculpt.INK

local WINE, SEA, CREAM = rgb(150, 50, 62), rgb(62, 126, 130), rgb(236, 226, 204)
local MUSTARD, TOMATO, LEAF = rgb(214, 160, 62), rgb(188, 58, 46), rgb(86, 122, 66)
local STEEL, BRASS = rgb(196, 202, 206), rgb(217, 164, 65)
local THREAD = rgb(186, 44, 60)
local REEL = { Material = M.Wood, Shape = Cylinder } :: Make.Look
local COIL = { Material = M.Leather, Shape = Cylinder } :: Make.Look

local function build(k: Kit, variant: MonsterConfig.Variant)
	local main, light = variant.Body, variant.Accent
	local shade = dark(main, 0.26)

	-- La falda, a pliegues y con parches
	local skirt = k.Bone("Skirt", at())
	Sculpt.octagon(k, skirt, v3(5.2, 0.5, 5.2), at(0, 0.3, 0), CREAM, SKIN)
	Sculpt.octagon(k, skirt, v3(4.9, 1.6, 4.9), at(0, 1.2, 0), WINE, HIDE)
	Sculpt.octagon(k, skirt, v3(4, 1.5, 4), at(0, 2.6, 0), SEA, HIDE)
	Sculpt.octagon(k, skirt, v3(3, 1.2, 3), at(0, 3.8, 0), WINE, HIDE)
	for _, patch in
		{
			{ v3(-1.1, 1.2, -2.5), 0.2, MUSTARD },
			{ v3(1.2, 2.5, -2.05), -0.24, CREAM },
			{ v3(0.9, 1, -2.52), -0.1, SEA },
		} :: { { any } }
	do
		k.Add(skirt, v3(1.15, 1.05, 0.16), at(patch[1]) * turn(0, 0, patch[2]), patch[3], SKIN)
	end

	-- El talle, con la cinta de medir de cinturón
	local body = k.Bone("Body", at(0, 4.3, 0))
	k.Add(body, v3(2.2, 2.7, 1.9), at(0, 1.25, 0), main, HIDE)
	k.Add(body, v3(1.6, 2.4, 0.4), at(0, 1.2, -0.9), light, SKIN)
	k.Add(body, v3(2.5, 0.5, 2.2), at(0, 0.2, 0), MUSTARD, SKIN)
	local tape = at(0.75, -1.1, -1.75) * turn(-0.24, 0, 0.06)
	k.Add(body, v3(0.55, 2.6, 0.16), tape, MUSTARD, SKIN)
	for index = -1, 1 do
		k.Add(body, v3(0.34, 0.1, 0.2), tape * at(-0.1, index * 0.7, 0), INK)
	end
	k.Add(body, v3(2.9, 0.7, 2.1), at(0, 2.3, 0), WINE, SKIN)
	Sculpt.octagon(k, body, v3(2.7, 0.36, 2.7), at(0, 2.85, 0), CREAM, SKIN)

	-- La vela, abierta detrás de la cabeza
	local fan = k.Bone("Fan", at(0, 6.7, 0.95))
	for index = -2, 2 do
		local blade = turn(0, 0, index * -0.52) * at(0, 2.2, math.abs(index) * 0.05)
		k.Add(fan, v3(1.5, 3.5, 0.16), blade, if index % 2 == 0 then main else SEA, SKIN)
		k.Add(fan, v3(0.18, 4, 0.26), blade * at(0, 0.2, -0.04), CREAM, SKIN)
	end

	-- La cabeza: gafas de coser, labios pintados y el alfiletero
	local head = k.Bone("Head", at(0, 7.3, 0))
	k.Add(head, v3(1.9, 1.9, 2.3), at(0, 0.8, -0.1), main, HIDE)
	k.Add(head, v3(2.1, 1.1, 1.8), at(0, 0.5, 0), dark(main, 0.06), HIDE)
	k.Add(head, v3(1.4, 0.6, 2), at(0, -0.15, -0.5), light, SKIN)
	k.Add(head, v3(1.15, 0.9, 1.2), at(0, 0.45, -1.7), main, HIDE)
	k.Add(head, v3(0.9, 0.26, 0.3), at(0, -0.2, -1.6), THREAD, SKIN)
	for _, side in { -1, 1 } do
		local eye = at(side * 0.62, 1.14, -1.28)
		k.Add(head, v3(0.1, 1.06, 1.06), eye * turn(0, HALF, 0), BRASS, Sculpt.DISC)
		k.Add(head, v3(0.74, 0.66, 0.26), eye * at(0, 0, -0.1), IVORY)
		k.Add(head, v3(0.3, 0.4, 0.1), eye * at(side * -0.08, -0.04, -0.24), INK)
		k.Add(head, v3(0.96, 0.32, 0.36), eye * at(side * 0.06, 0.3, -0.12) * turn(0, 0, side * 0.2), SEA, SKIN)
	end
	k.Add(head, v3(0.4, 0.1, 0.1), at(0, 1.2, -1.3), BRASS, METAL)
	Sculpt.octagon(k, head, v3(2.1, 1.1, 2.1), at(0, 2.25, 0.1), TOMATO, HIDE)
	k.Add(head, v3(1.3, 0.2, 1.3), at(0, 2.86, 0.1) * turn(0, 0.4, 0), LEAF, SKIN)
	for index, pin in { v3(-0.6, 3.2, -0.3), v3(0.1, 3.4, 0.3), v3(0.7, 3.1, -0.2) } do
		local lean = at(pin) * turn(-0.1, 0, pin.X * -0.5)
		k.Add(head, v3(0.1, 1.2, 0.1), lean, STEEL, METAL)
		k.Add(head, Vector3.one * 0.4, lean * at(0, 0.6, 0), ({ MUSTARD, SEA, CREAM })[index])
	end

	-- La aguja, enhebrada
	local nose = k.Bone("Nose", at(0, 7.8, -2.2))
	k.Add(nose, v3(0.62, 0.62, 2.2), at(0, 0, -0.9), STEEL, METAL)
	k.Add(nose, v3(0.44, 0.44, 2.6), at(0, 0, -3), dark(STEEL, 0.08), METAL)
	k.Add(nose, v3(0.24, 0.24, 1.6), at(0, 0, -4.8), STEEL, METAL)
	k.Add(nose, v3(0.74, 0.74, 0.6), at(0, 0, -2), THREAD, SKIN)
	k.Add(nose, v3(0.14, 0.14, 3.3), at(0, 0.9, -0.4) * turn(-0.38, 0, 0), THREAD, SKIN)

	-- La bobina, a la espalda
	local spool = k.Bone("Spool", at(0, 5.5, 1.9))
	for _, side in { -1, 1 } do
		k.Add(spool, v3(0.36, 2.8, 2.8), at(side * 1.25, 0, 0), rgb(176, 138, 96), REEL)
	end
	k.Add(spool, v3(2.2, 2.1, 2.1), at(), THREAD, COIL)
	k.Add(spool, v3(2.24, 0.4, 2.16), at(), dark(THREAD, 0.3), SKIN)

	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * 1.35, 6.5, 0))
		k.Add(arm, v3(1.1, 1.1, 1.2), at(side * 0.25, -0.2, 0), WINE, SKIN)
		k.Add(arm, v3(0.6, 1.6, 0.6), at(side * 0.42, -1.3, -0.1), main, SKIN)
		k.Add(arm, v3(0.95, 0.3, 0.95), at(side * 0.45, -2.1, -0.15), CREAM, SKIN)
		k.Add(arm, v3(0.34, 1.2, 0.95), at(side * 0.5, -2.8, -0.2), shade, SKIN)
	end
	-- Las tijeras, en la aleta derecha: dos hojas con el mismo tornillo
	for _, side in { -1, 1 } do
		local blade = k.Bone(if side < 0 then "BladeA" else "BladeB", at(1.9, 3.5, -1.6))
		k.Add(blade, v3(0.26, 0.74, 3.2), at(side * 0.14, 0, -1.9), STEEL, METAL)
		k.Add(blade, v3(0.26, 0.5, 1.3), at(side * 0.14, side * 0.2, 0.7), WINE, SKIN)
		k.Add(blade, v3(0.34, 1.1, 1.1), at(side * 0.14, side * 0.46, 1.6), WINE, Sculpt.DISC)
	end

	local scale = k.Scale
	table.insert(k.Puppet.Weak, {
		Offset = v3(0, 0.2, 0.2) * scale,
		Radius = 2 * scale,
		Bone = "Spool",
		Poses = { Pose.Stuck },
	})
	for _, zone in
		{
			{ "Skirt", v3(0, 2, 0), 2.7 },
			{ "Body", v3(0, 1.6, 0.4), 2 },
			{ "Head", v3(0, 1, 0), 1.9 },
		} :: { { any } }
	do
		table.insert(k.Puppet.Body, { Bone = zone[1], Offset = zone[2] * scale, Radius = zone[3] * scale })
	end
	k.Puppet.Height = 11 * scale
end

-- Movimiento -----------------------------------------------------------------------------------------------

local lent = setmetatable({}, { __mode = "k" }) :: { [Sculpt.Puppet]: number } -- hasta cuándo andan solas las tijeras

local function animate(view: View, t: number, walk: number, now: number): CFrame
	local state = view.Pose
	local pace = math.clamp(view.Speed / 22, 0, 1.4)
	-- Inclinaciones: positivo = hacia atrás (los brazos, hacia delante)
	local lean, nod, twist = -0.04 - 0.12 * pace, 0, math.sin(now * 0.9) * 0.16
	local lift, spin, open = 0, 2, 0.1 + math.max(math.sin(now * 3.4), 0) ^ 3 * 0.35
	local skirt: CFrame = turn(math.sin(walk) * 0.07 * pace, 0, math.sin(now * 1.9) * 0.035)
	local left: CFrame = turn(0.2 + math.sin(now * 1.7) * 0.06, 0, -0.5)
	local right: CFrame = turn(0.35 + math.sin(now * 1.7 + 1) * 0.06, 0, 0.3)
	local fan: CFrame = turn(math.sin(now * 1.6) * 0.05, 0, 0)
	local whole: CFrame = at(0, math.abs(math.sin(walk)) * 0.3 * pace, 0)

	if state == Pose.Hidden then
		-- A lo suyo: una máquina de coser
		local stab = math.abs(math.sin(now * 8))
		lean, nod, twist, lift, spin = -0.5, -1, 0, -0.7 + stab * 0.9, 12
		left = turn(1.1, 0, -0.15)
		right = turn(1.1, 0, 0.15)
		skirt = turn(0, 0, math.sin(now * 16) * 0.01)
	elseif state == Pose.Roar then
		local k = 1 - (1 - math.min(t / 0.3, 1)) ^ 2
		lean, nod, twist, spin = 0.2 * k, 0.3 * k, math.sin(now * 24) * 0.08 * k, 16
		left = turn(0.4, 0, -2.2 * k + math.sin(now * 17) * 0.15)
		right = turn(0.4, 0, 2.2 * k - math.sin(now * 17) * 0.15)
		fan = turn(math.sin(now * 30) * 0.1 * k, 0, 0)
		open = 0.5 * math.abs(math.sin(now * 12))
		whole = at(0, 0.5 * k, 0)
	elseif state == Pose.Windup then
		-- Se recoge las faldas y apunta con la nariz
		local k = 1 - (1 - math.min(t / 0.35, 1)) ^ 2
		lean, nod, twist, spin = 0.28 * k, -0.34 * k, 0, 16
		left = turn(-0.7 * k, 0, -0.5)
		right = turn(-0.7 * k, 0, 0.5)
		skirt = turn(0.12 * k, 0, 0)
		whole = at(math.sin(now * 48) * 0.06 * k, 0, 0.9 * k)
	elseif state == Pose.Charge then
		-- Como una flecha: tumbada, con la nariz por delante y la falda al viento
		local k = math.min(t / 0.1, 1)
		lean, nod, twist, spin = 0, 1.2 * k, 0, 24
		left = turn(-0.5 * k, 0, -0.25)
		right = turn(-0.5 * k, 0, 0.25)
		skirt = turn(math.sin(now * 30) * 0.09, 0, math.sin(now * 23) * 0.07)
		fan = turn(-0.5 * k, 0, 0)
		whole = at(0, 1.6 * k, 3.6 * k) * turn(-1.2 * k, 0, 0)
	elseif state == Pose.Stuck then
		-- Clavada hasta las cejas, pataleando
		local tug = math.max(math.sin(now * 6.5), 0)
		lean, nod, twist, spin, open = 0.06 * tug, 0.34 - 0.1 * tug, 0, 1, 0.5 * tug
		left = turn(1.5 + math.sin(now * 13) * 0.6, 0, -0.9)
		right = turn(1.5 + math.sin(now * 13 + 2) * 0.6, 0, 0.9)
		skirt = turn(math.sin(now * 13) * 0.24, 0, math.sin(now * 9) * 0.22)
		whole = at(0, 1.3 + 0.3 * tug, 2.4 + 0.7 * tug) * turn(-1 + 0.1 * tug, 0, math.sin(now * 9) * 0.07)
	elseif state == Pose.Cast then
		-- Tira del hilo con todo el cuerpo
		local tug = math.max(math.sin(t * 7.5), 0) ^ 2
		lean, nod, twist, spin = 0.1 + 0.3 * tug, 0.06 - 0.2 * tug, 0, -14
		left = turn(1.75 - 1.3 * tug, 0, 0.1)
		right = turn(1.75 - 1.3 * tug, 0, -0.1)
		whole = at(0, 0, 0.9 * tug)
	elseif state == Pose.Throw then
		-- Un puñado de botones, a todo vuelo
		local k = math.clamp(t / 0.22, 0, 1)
		lean, nod, twist = 0.2 - 0.5 * k, 0.1 * k, 0.5 - 0.9 * k
		right = turn(2.6 - 1.7 * k, 0, 1.2 - 1.3 * k)
		left = turn(-0.4, 0, -0.9)
		whole = turn(0, 0.3 - 0.5 * k, 0)
	elseif state == Pose.Slash then
		-- Manda a las tijeras
		local k = 1 - (1 - math.min(t / 0.25, 1)) ^ 2
		lean, nod, open = 0.12 * k, 0.12 * k, 0.55 * math.abs(math.sin(t * 11))
		right = turn(2.7 * k, 0, 0.35)
		left = turn(0.2, 0, -1.1 * k)
	elseif state == Pose.Beat then
		-- Sacude la sábana
		local up = math.min(t / 0.3, 1)
		local down = math.clamp((t - 0.36) / 0.12, 0, 1)
		lean, nod, twist = 0.3 * up - 0.66 * down, 0.1 * up - 0.1 * down, 0
		left = turn(2.9 * up - 2 * down, 0, -0.2)
		right = turn(2.9 * up - 2 * down, 0, 0.2)
		whole = at(0, 0.9 * up - 1.1 * down, 0)
		skirt = turn(0.1 * up - 0.2 * down, 0, 0)
	elseif state == Pose.Air then
		-- La falda, de paracaídas
		lean, nod = -0.1, 0.1
		left = turn(0.3, 0, -1.9 + math.sin(now * 20) * 0.1)
		right = turn(0.3, 0, 1.9 - math.sin(now * 20) * 0.1)
		skirt = turn(math.sin(now * 14) * 0.1, now * 3, 0)
	elseif state == Pose.Laugh then
		lean, nod, twist = 0.14, 0.14 + math.sin(now * 16) * 0.05, 0.25
		left = turn(2.3, 0, 0.75)
		whole = at(0, math.abs(math.sin(now * 8)) * 0.25, 0)
	end

	pose(view, "Skirt", skirt)
	pose(view, "Body", at(0, lift, 0) * turn(lean, twist * 0.4, 0))
	follow(view, "Head", "Body", turn(nod, twist, 0))
	follow(view, "Nose", "Head", CFrame.identity)
	follow(view, "Fan", "Body", fan)
	follow(view, "Spool", "Body", turn(now * spin, 0, 0))
	follow(view, "ArmL", "Body", left)
	follow(view, "ArmR", "Body", right)
	if now < (lent[view.Puppet] or 0) then
		Sculpt.park(view, "BladeA")
		Sculpt.park(view, "BladeB")
	else
		follow(view, "BladeA", "ArmR", turn(-open, 0, 0))
		follow(view, "BladeB", "ArmR", turn(open, 0, 0))
	end
	return whole
end

local beat = 0
local function frame(view: View, dt: number, _now: number)
	beat += dt
	if beat < 0.1 then
		return
	end
	beat = 0
	if view.Pose == Pose.Charge then
		Fx.emit("Dust", view.Base.Position + UP, 2, nil, 1.2)
	elseif view.Pose == Pose.Stuck and math.random() < 0.4 then
		Fx.emit("Star", view.Center + UP * 5, 1)
	end
end

-- Efectos --------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}
local pulls = setmetatable({}, { __mode = "k" }) :: { [Sculpt.Puppet]: number } -- cuántos tirones ha dado

local function tip(view: View): Vector3
	return Sculpt.joint(view, "Nose", v3(0, 0, -5.4) * view.Scale)
end

function own.Zip(view)
	Audio.play("Dash", view.Center, 1.2, 0.8)
	Audio.play("Cuerda", view.Center, 0.9, 1.4)
	CameraController.shakeFrom(view.Center, 0.3, 110)
end

-- Una costura en el suelo, por donde ha pasado. Aún está floja: no hace nada hasta el tirón.
function own.Stitch(view, from: Vector3, to: Vector3)
	local puppet = view.Puppet
	local mark = pulls[puppet] or 0
	local length = (to - from).Magnitude
	if length < 4 then
		return
	end
	local count = math.clamp(math.floor(length / 6), 1, 14)
	local line = CFrame.lookAt(from, to)
	local parts: { Part } = {}
	for index = 1, count do
		local part = Fx.take(Block, THREAD, M.SmoothPlastic, 0)
		part.Size = v3(0.6, 0.3, length / count * 0.62)
		part.CFrame = line * at(0, 0.2, -(index - 0.5) / count * length)
		table.insert(parts, part)
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		if age > 9 or (pulls[puppet] or 0) ~= mark then
			for _, part in parts do
				Fx.give(part)
			end
			return true
		end
		return nil
	end)
end

function own.Pull(view)
	pulls[view.Puppet] = (pulls[view.Puppet] or 0) + 1
	Audio.play("Cuerda", view.Center, 1.4, 0.6)
end

-- La nariz, clavada en el aro.
function own.Stab(view)
	local spot = tip(view)
	Fx.bits(v3(spot.X, view.Base.Position.Y + 1, spot.Z), 12, {
		Colors = { rgb(150, 112, 76), rgb(190, 152, 108) },
		Speed = 16,
		Up = 22,
		Size = 0.8,
		Life = 0.8,
	})
	Audio.play("Tablas", spot, 1.3, 0.8)
	Audio.play("Goma", spot, 1.4, 0.7)
	CameraController.shakeFrom(spot, 0.7, 150)
end

function own.Free(view)
	Audio.play("Pop", view.Center, 1.4, 0.7)
	Fx.emit("Dust", view.Base.Position + UP * 2, 6, nil, 1.6)
end

-- Suelta las tijeras: durante un rato andan solas (las dibuja BossFx, con la ola "Snip").
function own.Snip(view, seconds: number)
	lent[view.Puppet] = os.clock() + seconds
	Audio.play("Corte", view.Center, 1.2, 1.3)
end

function own.Flap(view)
	Audio.play("Latigazo", view.Center, 1.3, 0.6)
	CameraController.shakeFrom(view.Center, 0.35, 120)
	for index = 0, 5 do
		local angle = index / 6 * TAU
		Fx.emit("Dust", view.Base.Position + v3(math.cos(angle) * 4, 1, math.sin(angle) * 4), 1, nil, 1.4)
	end
end

return {
	{
		Species = "costurera",
		Face = { At = Vector3.new(0, 7.5, -0.6), Size = 5.4 },
		Behavior = "Seamstress",
		Voice = "Cuerda",
		Pitch = 0.5,
		Exposed = "Her nose is stuck!",
		Build = build,
		Animate = animate,
		Frame = frame,
		Own = own,
	},
} :: { Sculpt.Skin }
