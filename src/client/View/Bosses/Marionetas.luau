--!strict
-- Las marionetas del teatro de Su Piojeza: los seis jefes de isla, tallados en madera y colgados de una cruceta. Todas
-- comparten cuerpo, movimientos e hilos; cambian el disfraz y su truco. De dónde cuelgan lo dice el atributo Rig.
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
type Bone = Sculpt.Bone

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local HALF = math.pi / 2
local M = Enum.Material
local dark, octagon = Sculpt.dark, Sculpt.octagon
local pose = Sculpt.pose
local WOOD: Make.Look = { Material = M.Wood, Shadow = true }
local GRAIN, CLOTH, METAL, NEON = Sculpt.WOOD, Sculpt.CLOTH, Sculpt.METAL, Sculpt.NEON
local TIMBER, INK, IVORY = Sculpt.TIMBER, Sculpt.INK, Sculpt.IVORY
local THREAD = rgb(162, 112, 34)
local MIDDLE = 3.4

-- Lo común ------------------------------------------------------------------------------------------------------

type Doll = { Kit: Kit, Body: Bone, Head: Bone, Left: Bone, Right: Bone, Paint: Color3, Accent: Color3 }

-- Tronco, brazos y piernas con sus articulaciones, cara de botones, mandíbula de cascanueces y la cruceta.
local function carve(k: Kit, variant: MonsterConfig.Variant, head: Vector3, wide: number): Doll
	local paint, accent = variant.Body, variant.Accent
	local shade = dark(paint, 0.22)

	local body = k.Bone("Body", at(0, 3.2, 0))
	k.Add(body, v3(2.1 * wide, 2.1, 1.4), at(0, 0.5, 0), paint, WOOD)
	k.Add(body, v3(1.5 * wide, 0.8, 1.1), at(0, -0.85, 0), shade, GRAIN)

	local skull = k.Bone("Head", at(0, 4.9, 0))
	k.Add(skull, head, at(0, head.Y / 2, 0), paint, WOOD)
	local gap = math.min(head.X * 0.26, 0.62)
	for _, side in { -1, 1 } do
		k.Add(
			skull,
			v3(0.18, 0.66, 0.66),
			at(side * gap, head.Y * 0.62, -head.Z / 2) * turn(0, HALF, 0),
			INK,
			Sculpt.DISC
		)
	end
	local jaw = k.Bone("Jaw", at(0, 4.9 + head.Y * 0.22, -head.Z / 2 + 0.1))
	k.Add(jaw, v3(1.05, 0.62, 0.5), at(0, -0.26, -0.1), shade, GRAIN)

	local arms: { Bone } = {}
	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * (1.05 * wide + 0.3), 4.2, 0))
		k.Add(arm, v3(0.46, 1.5, 0.46), at(side * 0.12, -0.7, 0), paint, GRAIN)
		k.Add(arm, v3(0.66, 0.66, 0.66), at(side * 0.12, -1.7, 0), TIMBER, GRAIN)
		table.insert(arms, arm)
		local leg = k.Bone(if side < 0 then "LegL" else "LegR", at(side * 0.5 * wide, 2.1, 0))
		k.Add(leg, v3(0.52, 1.4, 0.52), at(0, -0.65, 0), shade, GRAIN)
		k.Add(leg, v3(0.7, 0.44, 1.15), at(0, -1.5, -0.2), TIMBER, GRAIN)
	end

	-- La cruceta y los hilos cortos
	local bar = k.Bone("Bar", at(0, 9.4, 0))
	k.Add(bar, v3(4, 0.28, 0.44), at(), TIMBER, GRAIN)
	k.Add(bar, v3(0.44, 0.28, 2.6), at(0, 0.02, 0), dark(TIMBER, 0.2), GRAIN)
	for _, side in { -1, 1 } do
		k.Add(bar, v3(0.08, 3.6, 0.08), at(side * 1.8, -1.8, 0), THREAD, NEON)
	end
	k.Puppet.Height = 8 * k.Scale
	table.insert(k.Puppet.Weak, { Offset = v3(0, head.Y / 2, 0) * k.Scale, Radius = 1.2 * k.Scale, Bone = "Head" })
	return { Kit = k, Body = body, Head = skull, Left = arms[1], Right = arms[2], Paint = paint, Accent = accent }
end

-- El foco que las alumbra y los dos hilos largos: siempre las tres últimas piezas (las coloca `hang`).
local function rig(k: Kit)
	local spot = k.Bone("Spot", at())
	k.Add(spot, v3(0.1, 8.5, 8.5), turn(0, 0, HALF), rgb(170, 134, 78), {
		Material = M.Neon,
		Shape = Enum.PartType.Cylinder,
		Transparency = 0.72,
	})
	for index = 1, 2 do
		k.Add(k.Bone("Thread" .. index, at()), v3(0.14, 0.14, 1), at(), THREAD, NEON)
	end
end

local function hang(view: View, whole: CFrame)
	view.Whole = view.Base * (whole.Rotation + whole.Position * view.Scale)
	local pieces = view.Puppet.Pieces
	local hook = view.Holder:GetAttribute("Rig")
	local top = if typeof(hook) == "Vector3" then hook else view.Base.Position + UP * 26
	for index = 1, 2 do
		local side = if index == 1 then -1 else 1
		local piece = pieces[#pieces - 2 + index]
		local tip = Sculpt.joint(view, "Bar", v3(side * 1.8, 0.1, 0) * view.Scale)
		local hand = top + v3(side * 1.4, 2, 0)
		piece.Part.Size = v3(0.14, 0.14, math.max((hand - tip).Magnitude, 0.2))
		piece.Bone.World = CFrame.lookAt((tip + hand) / 2, hand)
	end
	Sculpt.pin(view, "Spot", at(view.Base.Position.X, view.Base.Position.Y + 0.24, view.Base.Position.Z))
end

-- Los seis disfraces -----------------------------------------------------------------------------------------------

local function inquilino(k: Kit, variant: MonsterConfig.Variant)
	local doll = carve(k, variant, v3(1.9, 1.2, 1.4), 1.1)
	-- El tonel a cuestas, los ojos en alto y dos pinzas
	octagon(k, doll.Body, v3(2.9, 3, 2.9), at(0, 0.7, 1.7) * turn(-0.2, 0, 0), doll.Accent, Sculpt.PLANKS)
	k.Add(doll.Body, v3(3.2, 0.34, 3.2), at(0, 1.5, 1.86) * turn(-0.2, 0, 0), rgb(84, 80, 78), METAL)
	k.Add(doll.Body, v3(3.2, 0.34, 3.2), at(0, -0.1, 1.54) * turn(-0.2, 0, 0), rgb(84, 80, 78), METAL)
	for side, hand in { [-1] = doll.Left, [1] = doll.Right } do
		k.Add(doll.Head, v3(0.26, 1, 0.26), at(side * 0.55, 1.6, -0.3), doll.Paint, GRAIN)
		k.Add(doll.Head, v3(0.56, 0.56, 0.56), at(side * 0.55, 2.2, -0.3), IVORY)
		k.Add(hand, v3(1.1, 1.5, 0.8), at(side * 0.12, -2.3, -0.1), doll.Paint, WOOD)
		k.Add(
			hand,
			v3(0.5, 0.9, 0.6),
			at(side * 0.5, -3.3, -0.1) * turn(0, 0, side * -0.3),
			dark(doll.Paint, 0.2),
			GRAIN
		)
	end
	rig(k)
end

local function chasquido(k: Kit, variant: MonsterConfig.Variant)
	local doll = carve(k, variant, v3(1.6, 1.5, 1.5), 0.95)
	local wig = rgb(206, 202, 194)
	k.Add(doll.Body, v3(1, 1.8, 0.2), at(0, 0.6, -0.76), rgb(214, 208, 194), CLOTH)
	for _, side in { -1, 1 } do
		k.Add(
			doll.Body,
			v3(0.62, 0.42, 0.26),
			at(side * 0.34, 1.3, -0.9) * turn(0, 0, side * 0.3),
			rgb(150, 50, 50),
			CLOTH
		)
		k.Add(doll.Body, v3(0.8, 1.7, 0.3), at(side * 0.5, -1, 0.8) * turn(0.3, 0, 0), doll.Paint, CLOTH)
		k.Add(doll.Head, v3(0.62, 1.5, 1), at(side * 0.98, 0.9, 0.2), wig, CLOTH)
	end
	octagon(k, doll.Head, v3(1.9, 0.8, 1.9), at(0, 1.7, 0.1), wig, Sculpt.FUR)
	-- La pinza de chasquear
	k.Add(doll.Left, v3(1.5, 2.2, 1.3), at(-0.4, -2.4, 0), doll.Accent, WOOD)
	k.Add(doll.Left, v3(0.6, 1.4, 0.9), at(-0.9, -3.8, 0) * turn(0, 0, 0.3), dark(doll.Accent, 0.2), GRAIN)
	k.Add(doll.Left, v3(0.6, 1.1, 0.9), at(0, -3.7, 0) * turn(0, 0, -0.35), doll.Accent, GRAIN)
	rig(k)
end

local function manta(k: Kit, variant: MonsterConfig.Variant)
	local doll = carve(k, variant, v3(2, 1, 1.3), 1)
	-- Las alas, de lado a lado, y un rayo de latón en el pecho
	for _, side in { -1, 1 } do
		k.Add(
			doll.Body,
			v3(2.8, 0.34, 3.2),
			at(side * 2.1, 1.2, 0.5) * turn(0, side * 0.24, side * 0.2),
			doll.Paint,
			WOOD
		)
		k.Add(
			doll.Body,
			v3(1.5, 0.3, 1.9),
			at(side * 3.9, 1.66, 1) * turn(0, side * 0.5, side * 0.34),
			dark(doll.Paint, 0.2),
			GRAIN
		)
		k.Add(doll.Head, v3(0.4, 0.5, 1.2), at(side * 0.8, 0.5, -1), dark(doll.Paint, 0.25), GRAIN)
	end
	k.Add(doll.Body, v3(0.4, 1, 0.2), at(0.16, 0.85, -0.78) * turn(0, 0, -0.5), doll.Accent, METAL)
	k.Add(doll.Body, v3(0.4, 1, 0.2), at(-0.12, 0.2, -0.78) * turn(0, 0, -0.5), doll.Accent, METAL)
	k.Add(doll.Body, v3(0.34, 0.34, 3.4), at(0, -0.4, 2.2) * turn(0.2, 0, 0), dark(doll.Paint, 0.3), GRAIN)
	rig(k)
end

local function pulpini(k: Kit, variant: MonsterConfig.Variant)
	local doll = carve(k, variant, v3(1.9, 1.7, 1.7), 1)
	local felt = rgb(44, 40, 54)
	octagon(k, doll.Head, v3(2.7, 0.3, 2.7), at(0, 1.84, 0), felt, Sculpt.FUR)
	octagon(k, doll.Head, v3(1.8, 1.8, 1.8), at(0, 2.8, 0), felt, Sculpt.FUR)
	k.Add(doll.Head, v3(1.94, 0.4, 1.94), at(0, 2.2, 0), doll.Accent, CLOTH)
	k.Add(doll.Body, v3(2.8, 3, 0.24), at(0, 0, 0.95) * turn(-0.14, 0, 0), doll.Accent, CLOTH)
	for _, side in { -1, 1 } do
		k.Add(doll.Head, v3(0.8, 0.24, 0.24), at(side * 0.42, 0.62, -0.96) * turn(0, 0, side * -0.3), INK, Sculpt.FUR)
	end
	-- Un abanico de cartas en la mano
	for index = -1, 1 do
		k.Add(
			doll.Left,
			v3(0.8, 1.2, 0.1),
			at(-0.12 + index * 0.4, -2.5 - math.abs(index) * -0.1, -0.1 - index * 0.08) * turn(0, 0, index * 0.34),
			if index == 0 then IVORY else rgb(206, 196, 178)
		)
	end
	rig(k)
end

local function farolero(k: Kit, variant: MonsterConfig.Variant)
	local doll = carve(k, variant, v3(2.6, 1.7, 2), 1.1)
	-- La caña con su farolillo y una boca llena de dientes
	k.Add(doll.Head, v3(0.24, 2, 0.24), at(0, 2.4, 0.1) * turn(0.5, 0, 0), dark(doll.Paint, 0.3), GRAIN)
	k.Add(doll.Head, v3(0.22, 0.22, 1.9), at(0, 3.3, -1.3) * turn(-0.2, 0, 0), dark(doll.Paint, 0.3), GRAIN)
	k.Add(doll.Head, v3(0.9, 1.1, 0.9), at(0, 2.7, -2.2), doll.Accent, NEON)
	Make.light(Sculpt.last(k).Part, doll.Accent, 12, 1)
	k.Add(doll.Head, v3(1.1, 0.24, 1.1), at(0, 3.36, -2.2), rgb(84, 80, 78), METAL)
	for index = 0, 3 do
		k.Add(
			doll.Head,
			v3(0.36, 0.62, 0.24),
			at((index - 1.5) * 0.6, 0.2 + (index % 2) * 0.1, -1.08),
			IVORY,
			Sculpt.WEDGE
		)
	end
	k.Add(doll.Body, v3(0.3, 1.6, 1.6), at(0, 1, 1.2) * turn(-0.4, 0, 0), dark(doll.Paint, 0.2), GRAIN)
	rig(k)
end

local function forjamares(k: Kit, variant: MonsterConfig.Variant)
	local doll = carve(k, variant, v3(1.7, 1.4, 1.6), 1.2)
	local steel = rgb(84, 86, 94)
	k.Add(doll.Head, v3(4.6, 0.9, 1.3), at(0, 1.1, -0.5), doll.Paint, WOOD)
	for _, side in { -1, 1 } do
		k.Add(doll.Head, v3(0.7, 1.3, 1.6), at(side * 2.4, 1.1, -0.5), steel, METAL)
	end
	k.Add(doll.Body, v3(1.9, 2.6, 0.24), at(0, -0.1, -0.8), doll.Accent, Sculpt.SKIN)
	k.Add(doll.Head, v3(1.2, 1.1, 0.5), at(0, -0.4, -0.8), rgb(46, 42, 46), CLOTH)
	-- El martillo, más grande que él
	k.Add(doll.Right, v3(0.36, 0.36, 3.6), at(0.12, -1.8, -1.2), TIMBER, GRAIN)
	k.Add(doll.Right, v3(1.5, 2.3, 1.4), at(0.12, -1.8, -3.1), steel, METAL)
	k.Add(doll.Right, v3(1.6, 0.4, 1.5), at(0.12, -1.8, -3.1), rgb(150, 52, 20), NEON)
	rig(k)
end

-- Movimiento -------------------------------------------------------------------------------------------------------

local function around(frame: CFrame): CFrame
	return at(0, MIDDLE, 0) * frame * at(0, -MIDDLE, 0)
end

local function animate(view: View, t: number, _walk: number, now: number): CFrame
	local state = view.Pose
	local own = now + view.Id * 1.7
	-- Nada en ella se mueve solo: todo son tirones y vaivenes
	local jerk = math.floor(own * 5) * 1.9
	local sway = math.sin(own * 2.3)
	local pace = math.clamp(view.Speed / 13, 0, 1)
	local hop = math.abs(math.sin(own * 7)) * pace
	local armL: CFrame = turn(0.2 + math.sin(jerk) * 0.25, 0, -0.5 - math.sin(own * 3) * 0.14)
	local armR: CFrame = turn(0.2 + math.cos(jerk) * 0.25, 0, 0.5 + math.cos(own * 3.3) * 0.14)
	local legL: CFrame = turn(math.sin(own * 7) * (0.18 + 0.7 * pace), 0, -0.06)
	local legR: CFrame = turn(math.sin(own * 7 + math.pi) * (0.18 + 0.7 * pace), 0, 0.06)
	local head: CFrame = turn(-0.08, math.sin(own * 1.4) * 0.24, math.sin(jerk) * 0.16)
	local jaw = math.max(math.sin(own * 11), 0) * 0.3
	local bar: CFrame = turn(math.sin(own * 2.3) * 0.12, 0, sway * 0.16)
	local whole: CFrame = at(0, 0.5 + sway * 0.12 + hop * 0.7, 0) * turn(-0.06 - 0.12 * pace, 0, sway * 0.08)

	if state == Pose.Windup then
		-- Le tiran de los dos brazos a la vez
		local k = math.min(t / 0.18, 1)
		armL = turn(2.5 * k + math.sin(now * 40) * 0.08, 0, -0.35)
		armR = turn(2.5 * k - math.sin(now * 40) * 0.08, 0, 0.35)
		head = turn(0.25 * k, 0, math.sin(now * 34) * 0.06)
		jaw = 0.55 * k
		bar = turn(0.35 * k, 0, 0)
		whole = at(0, 0.5 + 0.8 * k, 0.4 * k) * turn(0.18 * k, 0, math.sin(now * 50) * 0.02)
	elseif state == Pose.Attack then
		local k = 1 - (1 - math.min(t / 0.12, 1)) ^ 2
		local back = math.clamp((t - 0.25) / 0.25, 0, 1)
		armL = turn(2.5 - 1.5 * k, 0, -0.1)
		armR = turn(2.5 - 1.5 * k, 0, 0.1)
		head = turn(-0.3 * k * (1 - back), 0, 0)
		bar = turn(-0.4 * k * (1 - back), 0, 0)
		whole = at(0, 0.4, -0.6 * k * (1 - back)) * turn(-0.4 * k * (1 - back), 0, 0)
	elseif state == Pose.Roll then
		armL = turn(1.2, 0, -0.2)
		armR = turn(1.2, 0, 0.2)
		legL = turn(1.3, 0, 0)
		legR = turn(1.3, 0, 0)
		whole = around(turn(-t * 17, 0, 0))
	elseif state == Pose.Air then
		local k = math.min(t / 0.5, 1)
		armL = turn(2.9, 0, -0.2)
		armR = turn(2.9 - 0.4 * k, 0, 0.1)
		legL = turn(-0.6, 0, 0)
		legR = turn(0.7, 0, 0)
		bar = turn(0.5, 0, 0)
		whole = around(turn(0.5 - 1.1 * k, 0, 0))
	elseif state == Pose.Gape then
		armL = turn(1.4, 0.5, -0.4)
		armR = turn(1.4, -0.5, 0.4)
		head = turn(0.4 + math.sin(now * 30) * 0.05, 0, 0)
		jaw = 1
		whole = at(0, 0.7, 0) * turn(0.12, 0, 0)
	end
	pose(view, "Body", CFrame.identity)
	pose(view, "ArmL", armL)
	pose(view, "ArmR", armR)
	pose(view, "LegL", legL)
	pose(view, "LegR", legR)
	pose(view, "Head", head)
	Sculpt.follow(view, "Jaw", "Head", turn(-jaw, 0, 0))
	if state == Pose.Roll or state == Pose.Air then
		-- La cruceta no da vueltas con ella
		Sculpt.pin(view, "Bar", at(view.Base.Position + UP * 9.4 * view.Scale) * view.Base.Rotation * bar)
	else
		pose(view, "Bar", bar)
	end
	hang(view, whole)
	return whole
end

-- Efectos ----------------------------------------------------------------------------------------------------------

local own: { [string]: (View, ...any) -> () } = {}

function own.Snap(view, from: Vector3, way: Vector3, length: number)
	local start = from + UP * 3
	Fx.beam(start, start + way * length, rgb(214, 236, 240), 3.4, 0.22)
	Fx.beam(start, start + way * length, rgb(255, 255, 255), 1.2, 0.3)
	Fx.emit("Foam", start + way * 3, 16, nil, 1.8)
	Audio.play("Chasquido", from, 1.2, 1.2)
	CameraController.shakeFrom(view.Center, 0.3, 90)
end

function own.Bolt(_view, spot: Vector3)
	Fx.bolt(spot + UP * 60, spot, rgb(150, 200, 236), 0.28, 1.5)
	Fx.explosion(spot + UP, 6, "Shock")
	Fx.emit("Spark", spot + UP, 18, rgb(150, 200, 236), 1.6)
	Audio.play("Rayo", spot, 1.1, 1.2)
	CameraController.shakeFrom(spot, 0.3, 90)
end

-- Se le cortan los hilos y se desarma.
local function farewell(view: View)
	local center = view.Center
	local variant = view.Def.Variants[1]
	Fx.bits(center, 16, {
		Colors = { variant.Body, variant.Accent, TIMBER, TIMBER },
		Speed = 24,
		Up = 34,
		Size = 1.05,
		Life = 1.3,
		Floor = view.Base.Position.Y + 0.4,
	})
	Fx.bits(center + UP * 6, 8, { Colors = { THREAD }, Speed = 16, Up = 10, Size = 0.4, Life = 1, Glow = true })
	Fx.emit("Dust", center, 10, nil, 1.8)
	Fx.emit("Star", center, 8, nil, 1.4)
	Audio.play("Astillas", center, 1.1)
	Audio.play("Corte", center, 1.2)
	BossFx.write(center + UP * 6, "¡CRAC!", "Good", 44, 0.9)
	view.Puppet.Model:Destroy()
end

local skins: { Sculpt.Skin } = {}
for name, build in
	{
		Roll = inquilino,
		Snap = chasquido,
		Bolt = manta,
		Cards = pulpini,
		Gulp = farolero,
		Slam = forjamares,
	} :: { [string]: any }
do
	table.insert(skins, {
		Species = "titere" .. name,
		Behavior = "Marionette",
		Voice = "Carraca",
		Build = build,
		Animate = animate,
		Farewell = farewell,
		Own = own,
	})
end
return skins
