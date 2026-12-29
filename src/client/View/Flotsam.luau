--!strict
-- Los Cachivaches (the Flotsam): los bichos de siempre. El Tragamares mastica con la boca abierta, y cada miga de la luz del
-- faro que se le cae despierta un trasto del puerto. Los jefes son animales con oficio; estos, trastos que hacen de animal.
--
-- Reglas del dibujo (docs/estilo.md):
-- · Su cara es el sitio por donde se les escapa la luz: ámbar si solo muerden, brasa si queman o estallan.
-- · Están hechos de puerto: madera oscura, hierro, cuerda, y tela o pintura en vino, verde azulado y mostaza.
-- · El truco se ve antes de sufrirlo: dos nasas encima = se parte en dos; tres bocas = dispara tres; un tonel = estalla.
-- · Pocas piezas (de 17 a 45): en pantalla puede haber veinte a la vez. Las menudas no se dibujan de lejos (Piece.Fine).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Make = require(script.Parent.Make)
local Sculpt = require(script.Parent.Sculpt)

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local M = Enum.Material
local QUARTER, TAU = math.pi / 2, math.pi * 2
local Cylinder = Enum.PartType.Cylinder

local dark, pose = Sculpt.dark, Sculpt.pose
local INK, IVORY, EMBER = Sculpt.INK, Sculpt.IVORY, Sculpt.EMBER

type Kit = Sculpt.Kit
type Bone = Sculpt.Bone
type View = Sculpt.View
type Variant = MonsterConfig.Variant

local PLANK = { Material = M.WoodPlanks, Shadow = true } :: Make.Look
local WOOD = { Material = M.Wood } :: Make.Look
local WOOD_WEDGE = { Material = M.Wood, Shape = Enum.PartType.Wedge } :: Make.Look
local IRON_LOOK = { Material = M.Metal } :: Make.Look
local CLOTH = { Material = M.Fabric, Shadow = true } :: Make.Look
local CLOTH_WEDGE = { Material = M.Fabric, Shape = Enum.PartType.Wedge, Shadow = true } :: Make.Look
local HIDE = { Material = M.Leather, Shadow = true } :: Make.Look
-- El hule y la goma: lisos, sin trama
local OILSKIN = { Material = M.SmoothPlastic, Shadow = true } :: Make.Look
local OILSKIN_WEDGE = { Material = M.SmoothPlastic, Shape = Enum.PartType.Wedge, Shadow = true } :: Make.Look
local OILSKIN_ROUND = { Material = M.SmoothPlastic, Shape = Cylinder, Shadow = true } :: Make.Look
local GLOW = { Material = M.Neon } :: Make.Look
local GLOW_BALL = { Material = M.Neon, Shape = Enum.PartType.Ball } :: Make.Look
local GLASS_BALL = { Material = M.Glass, Shape = Enum.PartType.Ball } :: Make.Look
-- Los redondos: el eje del cilindro de Roblox va a lo largo de X (ver `tube` y `disc`).
local POLE = { Material = M.Wood, Shape = Cylinder } :: Make.Look
local PIPE = { Material = M.Metal, Shape = Cylinder, Shadow = true } :: Make.Look
local ENAMEL = OILSKIN_ROUND -- chapa pintada
local WAX = { Material = M.Plaster, Shape = Cylinder } :: Make.Look
local LAMP = { Material = M.Neon, Shape = Cylinder } :: Make.Look

local IRON, BRASS, ROPE = rgb(48, 52, 62), rgb(186, 142, 62), rgb(168, 142, 102)
local CREAM = rgb(222, 211, 184)
local AMBER = rgb(164, 109, 48)

local Flotsam = {}
Flotsam.AMBER = AMBER
Flotsam.Build = {} :: { [string]: (Kit, Variant, number) -> () }
Flotsam.Animate = {} :: { [string]: (View, number, number, number) -> CFrame }
local build, animate = Flotsam.Build, Flotsam.Animate

-- Cilindro de pie: `spot` es su centro y su eje va con la Y.
local function tube(k: Kit, bone: Bone, tall: number, wide: number, spot: CFrame, color: Color3, look: Make.Look)
	k.Add(bone, v3(tall, wide, wide), spot * turn(0, 0, QUARTER), color, look)
end

-- Cilindro que mira al frente (su eje va con la Z).
local function disc(k: Kit, bone: Bone, deep: number, wide: number, spot: CFrame, color: Color3, look: Make.Look)
	k.Add(bone, v3(deep, wide, wide), spot * turn(0, QUARTER, 0), color, look)
end

local function weak(k: Kit, spot: Vector3, radius: number)
	table.insert(k.Puppet.Weak, { Offset = spot * k.Scale, Radius = radius * k.Scale })
end

-- La luz de cada uno: brasa si su truco quema o estalla.
function Flotsam.glowOf(variant: Variant): Color3
	return variant.Glow or (if variant.Trait == "Explode" or variant.Trait == "Fire" then EMBER else AMBER)
end

-- La nasa ---------------------------------------------------------------------------------------------------
-- Una trampa de cangrejos que se cansó de esperar: ahora sale ella a pescar. Tapa de listones que se abre para morder,
-- pinzas de tablón y dos farolillos por ojos.

local function slats(k: Kit, bone: Bone, wide: number, deep: number, top: number, wood: Color3)
	for index = 0, 1 do
		k.Add(
			bone,
			v3(wide, 0.24, deep * 0.27),
			at(0, top, (index - 0.35) * deep * 0.34),
			if index == 0 then wood else dark(wood, 0.1),
			PLANK
		)
	end
	k.Add(bone, v3(wide, 0.24, deep * 0.3), at(0, top - 0.36, -deep * 0.38) * turn(-0.85, 0, 0), wood, PLANK)
end

function build.cangrejo(k, variant)
	local wood, paint, trim = variant.Body, variant.Accent, variant.Trim or rgb(74, 56, 48)
	local glow = Flotsam.glowOf(variant)
	local body = k.Bone("Body", at(0, 2.1, 0))
	-- Dentro está oscuro, con la miga de luz en medio: se cuela entre los listones, y con la tapa abierta se ve entera
	k.Add(body, v3(5.6, 0.42, 3.8), at(0, -0.72, 0), dark(trim, 0.2), PLANK)
	k.Add(body, v3(4.5, 1.5, 0.16), at(0, 0.25, -1.5), glow, GLOW)
	k.Add(body, v3(1.5, 1.5, 1.5), at(0, 0.35, 0.2), glow, GLOW_BALL)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.42, 2, 3.6), at(side * 2.45, 0.36, 0), trim, PLANK)
	end
	k.Add(body, v3(5.4, 0.55, 0.26), at(0, -0.25, -1.72), wood, PLANK)
	k.Add(body, v3(5.4, 0.55, 0.26), at(0, 0.58, -1.72) * turn(0, 0, 0.03), dark(wood, 0.12), PLANK)
	k.Add(body, v3(5, 1.7, 0.26), at(0, 0.3, 1.6), dark(wood, 0.16), PLANK)
	-- Tapa: gira por detrás
	local lid = k.Bone("Lid", at(0, 3.45, 1.4))
	slats(k, lid, 5.5, 3.6, 0.2, wood)
	for _, side in { -1, 1 } do
		k.Add(lid, v3(0.5, 0.3, 3), at(side * 1.5, 0.34, -1.1), trim, WOOD)
	end
	-- Ojos: dos farolillos en alto, con su visera
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.24, 1.8, 0.24), at(side * 0.95, 1.9, -1.45) * turn(0.05, 0, side * -0.12), trim, WOOD)
		k.Add(body, v3(0.92, 0.86, 0.86), at(side * 1.06, 2.85, -1.5), glow, GLOW)
		k.Add(body, v3(1.3, 0.32, 1.24), at(side * 1.06, 3.36, -1.52) * turn(0.12, 0, side * 0.34), trim, WOOD)
		k.Add(body, v3(0.24, 0.6, 0.1), at(side * 1, 2.8, -1.95), INK)
	end
	-- Pinzas de tablón pintado, con la punta de hierro
	for _, side in { -1, 1 } do
		local claw = k.Bone(if side < 0 then "ClawL" else "ClawR", at(side * 2.5, 2.3, -1.3))
		k.Add(claw, v3(0.5, 0.5, 1.9), at(side * 0.4, 0, -0.5) * turn(0, side * -0.5, 0), trim, WOOD)
		k.Add(claw, v3(2, 1.3, 1.5), at(side * 1.05, 0.2, -1.8), paint, PLANK)
		k.Add(claw, v3(0.9, 1.1, 1.7), at(side * 1.55, 0.24, -3.3), paint, PLANK)
		k.Add(claw, v3(1.1, 0.9, 1.2), at(side * 1.55, 0.24, -4.7) * turn(0, 0, side * -QUARTER), IRON, WOOD_WEDGE)
		k.Add(
			claw,
			v3(0.8, 0.6, 1.9),
			at(side * 0.3, 0.14, -3.3) * turn(0, 0, side * QUARTER),
			dark(paint, 0.2),
			WOOD_WEDGE
		)
	end
	for index = 1, 3 do
		for _, side in { -1, 1 } do
			local leg =
				k.Bone("Leg" .. index .. (if side < 0 then "L" else "R"), at(side * 2.2, 1.6, -1 + index * 0.75))
			k.Add(leg, v3(0.46, 2.5, 0.46), at(side * 0.75, -0.45, 0) * turn(0, 0, side * 0.62), trim, WOOD)
		end
	end
	if variant.Trait == "Split" then
		-- Lleva a cuestas a sus dos crías
		for _, side in { -1, 1 } do
			local nest = at(side * 1.95, 1.05, -0.8) * turn(0, side * 0.3, side * -0.16)
			k.Add(lid, v3(2, 1.1, 1.5), nest, glow, GLOW)
			k.Add(lid, v3(2.2, 0.34, 1.7), nest * at(0, 0.5, 0), wood, PLANK)
			k.Add(lid, v3(2.2, 0.34, 1.7), nest * at(0, -0.34, 0), dark(wood, 0.2), PLANK)
		end
	elseif variant.Trait == "Explode" then
		-- Pescó un tonel de pólvora
		tube(
			k,
			lid,
			2.1,
			1.9,
			at(0, 1.2, -0.8) * turn(0.2, 0, 0.16),
			paint,
			{ Material = M.WoodPlanks, Shape = Cylinder }
		)
		tube(k, lid, 0.34, 2.06, at(0, 1.2, -0.8) * turn(0.2, 0, 0.16), IRON, PIPE)
		k.Add(lid, v3(0.14, 0.9, 0.14), at(-0.3, 2.6, -0.6) * turn(0.3, 0, 0.3), ROPE)
		k.Add(lid, v3(0.4, 0.4, 0.4), at(-0.45, 3.1, -0.45) * turn(0.7, 0.4, 0.7), EMBER, GLOW)
	else
		-- La boya, colgando de su cabo
		k.Add(lid, v3(0.16, 0.16, 1.4), at(1.7, 0.5, 0.7) * turn(-0.5, 0.3, 0), ROPE)
		tube(k, lid, 1.5, 1.1, at(1.9, 0.65, 1.7) * turn(0.9, 0, 0.3), paint, POLE)
		tube(k, lid, 0.5, 1.16, at(1.9, 0.65, 1.7) * turn(0.9, 0, 0.3), CREAM, POLE)
	end
	weak(k, v3(0, 4.7, -1.5), 1.35)
	k.Puppet.Height = 5.6 * k.Scale
end

function animate.Chaser(view, t, walk, now)
	local pace = math.clamp(view.Speed / 14, 0, 1.4)
	for index = 1, 3 do
		for _, side in { "L", "R" } do
			local shift = index * 2.1 + (if side == "L" then 0 else math.pi)
			local lift = math.max(math.sin(walk + shift), 0) * 0.5 * pace
			local swing = math.cos(walk + shift) * 0.35 * pace
			local sign = if side == "L" then -1 else 1
			pose(view, "Leg" .. index .. side, turn(0, swing, lift * sign))
		end
	end
	local claw, spread, bob = math.sin(now * 2.4) * 0.12, 0, math.abs(math.sin(walk)) * 0.35 * pace
	-- La tapa tabletea al andar; al preparar el golpe se abre de par en par, y al darlo se cierra de golpe.
	local lid = math.abs(math.sin(walk + 0.6)) * 0.12 * pace + math.max(math.sin(now * 1.3 + view.Id), 0) * 0.05
	local body = at(0, bob, 0) * turn(0, 0, math.sin(walk) * 0.07 * pace)
	if view.Pose == Pose.Windup then
		local k = math.min(t / 0.18, 1)
		claw, spread, lid = 1.35 * k, 0.4 * k, 0.85 * k
		body = at(math.sin(now * 70) * 0.12, -0.35 * k, 0.9 * k) * turn(0.28 * k, 0, 0)
	elseif view.Pose == Pose.Attack then
		local k = math.min(t / 0.09, 1)
		claw, spread, lid = 1.35 - 2 * k, -0.35, 0.85 * (1 - k)
		body = at(0, 0.3, -1.2 * k) * turn(-0.3 * k, 0, 0)
	elseif view.Pose == Pose.Roar then
		claw, spread, lid = 1.5 + math.sin(now * 26) * 0.2, 0.7, 0.6 + math.sin(now * 30) * 0.3
		body = at(0, 0.5 + math.sin(now * 40) * 0.12, 0) * turn(0.25, 0, 0)
	elseif view.Pose == Pose.Stun then
		claw, spread, lid = -0.5, 0.6, 0.3 + math.sin(now * 14) * 0.25
		body = at(0, -0.5, 0) * turn(math.sin(now * 14) * 0.12, 0, math.cos(now * 11) * 0.16)
	elseif view.Pose == Pose.Air then
		claw, spread, lid = 1.1, 0.5, 0.5
		body = turn(math.sin(now * 9) * 0.15, 0, 0)
	end
	pose(view, "Lid", turn(lid, 0, 0))
	pose(view, "ClawL", turn(claw, spread, 0))
	pose(view, "ClawR", turn(claw + math.sin(now * 3.1) * 0.06, -spread, 0))
	return body
end

-- La bocina -------------------------------------------------------------------------------------------------
-- El respiradero de un barco hundido, atornillado al suelo. Coge aire... y lo devuelve con luz.

-- Boca acampanada. `mouth` es el centro de su borde, y mira a -Z.
local function horn(k: Kit, bone: Bone, mouth: CFrame, wide: number, shell: Color3, inside: Color3, glow: Color3)
	disc(k, bone, wide * 0.4, wide * 0.62, mouth * at(0, 0, wide * 0.52), shell, ENAMEL)
	disc(k, bone, wide * 0.26, wide * 0.84, mouth * at(0, 0, wide * 0.24), shell, ENAMEL)
	disc(k, bone, wide * 0.14, wide, mouth * at(0, 0, wide * 0.05), dark(shell, 0.14), ENAMEL)
	disc(k, bone, wide * 0.05, wide * 0.84, mouth * at(0, 0, -wide * 0.02), inside, ENAMEL)
	disc(k, bone, wide * 0.05, wide * 0.46, mouth * at(0, 0, -wide * 0.035), glow, LAMP)
end

function build.planta(k, variant)
	local shell, inside, trim = variant.Body, variant.Accent, variant.Trim or rgb(74, 56, 48)
	local glow = Flotsam.glowOf(variant)
	local stem = k.Bone("Body", CFrame.identity)
	k.Add(stem, v3(4.2, 0.7, 4.2), at(0, 0.3, 0) * turn(0, 0.2, 0), trim, PLANK)
	tube(k, stem, 0.7, 3.1, at(0, 0.9, 0), IRON, PIPE)
	tube(k, stem, 0.5, 2.7, at(0.2, 1.3, 0.1) * turn(0, 0, 0.06), ROPE, { Material = M.Fabric, Shape = Cylinder })
	tube(k, stem, 3.8, 1.8, at(0, 2.6, 0.3) * turn(0.06, 0, 0), shell, ENAMEL)
	tube(k, stem, 0.4, 2.1, at(0, 3.1, 0.3), inside, ENAMEL)
	local head = k.Bone("Head", at(0, 5, 0))
	-- El codo del tubo
	k.Add(
		head,
		v3(2.2, 2.2, 2.2),
		at(0, -0.1, 0.6),
		shell,
		{ Material = M.SmoothPlastic, Shape = Enum.PartType.Ball, Shadow = true }
	)
	horn(k, head, at(0, 0.1, -2) * turn(0.08, 0, 0), 3.9, shell, inside, glow)
	-- Ojos de portilla, con párpado
	for _, side in { -1, 1 } do
		local eye = at(side * 1.05, 2.1, -0.75) * turn(0.05, side * -0.12, 0)
		disc(k, head, 0.9, 1.5, eye, IRON, PIPE)
		disc(k, head, 0.3, 1.1, eye * at(0, 0, -0.36), glow, LAMP)
		k.Add(head, v3(1.6, 0.6, 1.1), eye * at(0, 0.48, -0.16) * turn(0.1, 0, side * 0.3), dark(shell, 0.3), IRON_LOOK)
	end
	if variant.Trait == "Triple" then
		for _, side in { -1, 1 } do
			local arm = at(side * 2.5, -0.7, -0.6) * turn(0, side * -0.32, side * 0.1)
			horn(k, head, arm, 2.3, dark(shell, 0.08), inside, glow)
			k.Add(head, v3(2.2, 0.9, 0.9), at(side * 1.5, -0.8, 0.5) * turn(0, side * 0.3, 0), dark(shell, 0.2), PIPE)
		end
	end
	weak(k, v3(0, 5, -0.6), 1.9)
	k.Puppet.Height = 8 * k.Scale
end

function animate.Turret(view, t, _walk, now)
	local sway = turn(math.sin(now * 1.7 + view.Id) * 0.04, 0, math.cos(now * 1.3 + view.Id) * 0.05)
	local head = turn(math.sin(now * 2.2) * 0.08, math.sin(now * 1.1) * 0.12, 0)
	if view.Pose == Pose.Windup then
		-- Coge aire: se echa atrás y tiembla
		local k = math.min(t / 0.3, 1)
		head = at(0, 0.2 * k, 1.3 * k) * turn(0.35 * k, 0, math.sin(now * 60) * 0.05)
	elseif view.Pose == Pose.Attack and t < 0.35 then
		local k = 1 - t / 0.35
		head = at(0, -0.3 * k, -1.5 * k) * turn(-0.25 * k, 0, 0)
	end
	pose(view, "Head", head)
	return sway
end

-- El chubasquero --------------------------------------------------------------------------------------------
-- Dentro no hay nadie. Los guantes y las botas van sueltos, y bajo el gorro solo quedan dos luces.

function build.coquero(k, variant)
	local coat, paint = variant.Body, variant.Accent
	local shade, glow = dark(coat, 0.16), Flotsam.glowOf(variant)
	local rubber = variant.Trim or rgb(58, 62, 74)
	local fire = variant.Trait == "Fire"
	-- El abrigo, más ancho por abajo. Por delante va abierto, y no se ve a nadie.
	local body = k.Bone("Body", at(0, 2.8, 0))
	k.Add(body, v3(2.2, 2.9, 1.7), at(0, 0.05, 0.05), coat, OILSKIN)
	for _, side in { -1, 1 } do
		k.Add(body, v3(1.7, 2.7, 0.7), at(side * 1.44, -0.05, 0.05) * turn(0, side * -QUARTER, 0), coat, OILSKIN_WEDGE)
	end
	k.Add(body, v3(3.7, 0.34, 1.9), at(0, -1.35, 0.05), shade, OILSKIN)
	k.Add(body, v3(0.84, 2.9, 0.2), at(0, 0, -0.78), INK)
	for index = 0, 2 do
		k.Add(body, v3(1.2, 0.2, 0.2), at(0, 0.95 - index * 0.8, -0.88), BRASS, WOOD)
	end
	k.Add(body, v3(2.5, 0.75, 1.9), at(0, 1.55, 0.1) * turn(0.1, 0, 0), shade, OILSKIN)
	local head = k.Bone("Head", at(0, 4.7, -0.2))
	k.Add(head, v3(1.5, 1.2, 1.3), at(0, 0.1, 0.1), INK)
	for _, side in { -1, 1 } do
		k.Add(head, v3(0.46, 0.44, 0.16), at(side * 0.38, 0.12, -0.58) * turn(0, 0, side * 0.34), glow, GLOW)
	end
	-- Gorro de marinero: copa, ala y la solapa de la nuca
	tube(k, head, 0.24, 3.1, at(0, 0.62, -0.1) * turn(0.14, 0, 0), coat, OILSKIN_ROUND)
	k.Add(head, v3(2.3, 0.24, 1.7), at(0, 0.2, 1.65) * turn(0.62, 0, 0), shade, OILSKIN)
	tube(k, head, 0.9, 2, at(0, 1.1, 0) * turn(0.1, 0, 0), coat, OILSKIN_ROUND)
	tube(k, head, 0.5, 1.3, at(0, 1.7, 0.06) * turn(0.1, 0, 0), shade, OILSKIN_ROUND)
	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * 1.2, 3.9, 0))
		k.Add(arm, v3(0.95, 1.6, 1), at(side * 0.4, -0.62, 0) * turn(0, 0, side * 0.3), coat, OILSKIN)
		k.Add(arm, v3(1.2, 0.36, 1.25), at(side * 0.66, -1.42, 0) * turn(0, 0, side * 0.3), shade, OILSKIN)
		-- El guante no toca la manga
		k.Add(arm, v3(0.9, 0.85, 0.7), at(side * 0.86, -2.25, -0.05), paint, HIDE)
		k.Add(arm, v3(0.32, 0.56, 0.4), at(side * 0.34, -2.1, -0.2) * turn(0, 0, side * -0.4), paint, HIDE)
		local leg = k.Bone(if side < 0 then "LegL" else "LegR", at(side * 0.8, 1, 0))
		k.Add(leg, v3(0.95, 0.7, 1), at(0, -0.35, 0.1), rubber, OILSKIN)
		k.Add(leg, v3(1, 0.44, 1.7), at(0, -0.78, -0.25), dark(rubber, 0.3), OILSKIN)
	end
	-- Lo que va a tirar: una boya de cristal; si quema, un farol de aceite
	local right = k.Puppet.Bones.ArmR
	if fire then
		tube(k, right, 1.3, 1.2, at(0.9, -3.2, -0.2), IRON, PIPE)
		tube(k, right, 0.6, 1.32, at(0.9, -3.2, -0.2), EMBER, LAMP)
	else
		k.Add(right, v3(1.5, 1.5, 1.5), at(0.9, -3.2, -0.2), rgb(74, 134, 132), GLASS_BALL)
		k.Add(right, v3(0.24, 1.56, 1.56), at(0.9, -3.2, -0.2) * turn(0.3, 0, 0.5), ROPE, POLE)
	end
	-- Y las de repuesto, colgadas a la espalda
	local tail = k.Bone("Tail", at(0, 3, 1))
	for index = 0, 1 do
		k.Add(
			tail,
			v3(1, 1, 1),
			at(if index == 0 then -0.42 else 0.36, -0.7 - index * 0.55, 0.4),
			if fire then rgb(120, 56, 34) else rgb(74, 134, 132),
			GLASS_BALL
		)
	end
	weak(k, v3(0, 4.7, -0.3), 1.35)
	k.Puppet.Height = 7 * k.Scale
end

function animate.Lobber(view, t, walk, now)
	local pace = math.clamp(view.Speed / 14, 0, 1.3)
	local swing = math.sin(walk) * 0.8 * pace
	-- Flota: el abrigo se mece y las botas van a su aire
	local float = math.sin(now * 2.6 + view.Id) * 0.16
	pose(view, "LegL", at(0, math.max(-math.sin(walk), 0) * 0.5 * pace, 0) * turn(swing, 0, 0))
	pose(view, "LegR", at(0, math.max(math.sin(walk), 0) * 0.5 * pace, 0) * turn(-swing, 0, 0))
	pose(view, "ArmL", turn(-swing, 0, -0.14 - float * 0.4))
	pose(view, "Tail", turn(math.sin(walk) * 0.2 * pace, math.sin(now * 4) * 0.3, 0))
	local arm = turn(0.3 + math.sin(now * 3) * 0.1, 0, 0.1)
	local head = at(0, float * 0.6, 0) * turn(math.sin(now * 2.3) * 0.08, math.sin(now * 1.4) * 0.16, 0)
	local body = at(0, math.abs(math.sin(walk)) * 0.5 * pace + float, 0)
	if view.Pose == Pose.Windup then
		local k = math.min(t / 0.25, 1)
		arm = turn(-2.7 * k, 0, 0.2)
		head = at(0, 0.5 * k, 0) * turn(0.2 * k, 0, 0)
		body = turn(0.25 * k, 0, 0)
	elseif view.Pose == Pose.Attack and t < 0.35 then
		arm = turn(1.5 - t * 2, 0, 0)
		body = turn(-0.3 * (1 - t / 0.35), 0, 0)
	elseif view.Pose == Pose.Stun then
		-- Se le va el gorro por un lado y el abrigo por otro
		body = turn(math.sin(now * 14) * 0.2, now * 5, 0)
		arm = turn(-2.4, 0, 0.6)
		head = at(0, 1 + math.sin(now * 9) * 0.4, 0) * turn(0, now * -7, 0.2)
	end
	pose(view, "ArmR", arm)
	pose(view, "Head", head)
	return body
end

-- El bote ---------------------------------------------------------------------------------------------------
-- Una barca sin nadie a bordo, con sus ojos pintados en la proa. Hasta que la proa se abre.

local BOW = 0.46 -- lo que se cierra la proa por cada banda
function build.tiburon(k, variant, tier)
	local hull, paint, trim = variant.Body, variant.Accent, variant.Trim or rgb(74, 56, 48)
	local glow = Flotsam.glowOf(variant)
	local armored = variant.Trait == "Armored"
	local skin = if armored then IRON_LOOK else PLANK
	local stripe = if armored then dark(hull, 0.16) else CREAM
	local body = k.Bone("Body", at(0, -0.7, 0))
	-- Casco de dos tablas por banda, abiertas hacia arriba
	k.Add(body, v3(2.9, 0.4, 8.6), at(0, -1.15, 1), dark(hull, 0.34), skin)
	k.Add(body, v3(4, 0.3, 8.4), at(0, -0.3, 1), rgb(120, 90, 66), PLANK)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.4, 1.7, 8.8), at(side * 1.9, -0.45, 1) * turn(0, 0, side * -0.4), hull, skin)
		k.Add(body, v3(0.44, 1.2, 8.8), at(side * 2.34, 0.75, 1) * turn(0, 0, side * -0.12), stripe, skin)
		k.Add(body, v3(0.7, 0.4, 9), at(side * 2.42, 1.45, 1), trim, WOOD)
		-- La proa se cierra hacia el centro
		local bow = at(side * 1.24, 0.75, -5.4) * turn(0, side * BOW, 0)
		k.Add(body, v3(0.44, 1.5, 4.9), bow, stripe, skin)
		k.Add(body, v3(0.7, 0.4, 5), bow * at(0, 0.8, 0), trim, WOOD)
		-- Ojos pintados, como los de las barcas de verdad, con la pupila encendida
		local eye = bow * at(side * 0.2, 0.08, 0.7)
		k.Add(body, v3(0.3, 1.36, 1.36), eye, IVORY, POLE)
		k.Add(body, v3(0.44, 0.7, 0.7), eye * at(0, -0.06, -0.12), glow, LAMP)
		k.Add(body, v3(0.6, 0.36, 2), eye * at(0, 0.6, 0) * turn(-0.3, 0, 0), trim, WOOD)
		-- Remos: rema solo
		local oar = k.Bone(if side < 0 then "FinL" else "FinR", at(side * 2.5, 0.95, 0.8))
		k.Add(oar, v3(4, 0.3, 0.3), at(side * 1.5, 0, 0), trim, WOOD)
		k.Add(oar, v3(2, 0.22, 1.1), at(side * 4.3, 0, 0), paint, PLANK)
	end
	k.Add(body, v3(4.4, 2.3, 0.44), at(0, 0.35, 5.4), hull, skin)
	k.Add(body, v3(4.4, 0.3, 1.2), at(0, 0.75, 3.2), trim, PLANK)
	k.Add(body, v3(0.6, 2.4, 0.6), at(0, 1.05, -7.7) * turn(0.16, 0, 0), trim, WOOD)
	-- Garganta: paladar de tela, la luz al fondo y dientes de tabla rota
	k.Add(body, v3(1.7, 0.3, 3.4), at(0, 0.2, -4.6), rgb(112, 36, 42), OILSKIN)
	k.Add(body, v3(2.6, 1, 0.5), at(0, -0.5, -2.9), glow, GLOW)
	for index = -2, 2 do
		local back = math.abs(index)
		k.Add(
			body,
			v3(0.46, 0.9 - back * 0.1, 0.24),
			at(index * 0.42, -0.36, -6.9 + back * 0.85) * turn(math.pi, 0, 0),
			IVORY,
			WOOD_WEDGE
		)
	end
	local jaw = k.Bone("Jaw", at(0, -1.2, -3))
	for _, side in { -1, 1 } do
		k.Add(jaw, v3(0.5, 1, 4), at(side * 0.95, 0.15, -1.9) * turn(0, side * 0.4, 0), hull, skin)
		k.Add(jaw, v3(0.24, 0.8, 0.5), at(side * 0.62, 0.95, -2.7) * turn(0, side * 0.4, 0), IVORY, WOOD_WEDGE)
	end
	k.Add(jaw, v3(1.8, 0.4, 3.3), at(0, -0.24, -1.4), dark(hull, 0.34), skin)
	-- Aleta: un palo con la vela rota
	k.Add(body, v3(0.4, 4.6, 0.4), at(0, 2.7, 1.9), trim, WOOD)
	k.Add(body, v3(0.22, 3.6, 3), at(0, 3, 0.3), paint, CLOTH_WEDGE)
	local tail = k.Bone("Tail", at(0, -0.7, 5.7))
	k.Add(tail, v3(0.4, 3.4, 1.7), at(0, -0.1, 0.8), paint, PLANK)
	k.Add(tail, v3(0.34, 0.34, 2.4), at(0, 1.9, -0.4), trim, WOOD)
	if tier == 2 then
		-- El ancla de través: la cabeza del martillo
		k.Add(body, v3(8.6, 0.6, 0.6), at(0, 1.9, -6.2), IRON, IRON_LOOK)
		k.Add(body, v3(0.6, 0.6, 4), at(0, 1.9, -4.6), IRON, IRON_LOOK)
		for _, side in { -1, 1 } do
			k.Add(body, v3(0.6, 1.5, 1.7), at(side * 4.2, 1.9, -5.9) * turn(0, side * 0.5, 0), IRON, IRON_LOOK)
		end
	elseif armored then
		-- Chapas remachadas por el lomo
		for index = 0, 2 do
			k.Add(body, v3(4.9 - index * 0.2, 0.3, 1.9), at(0, 1.66, -1.4 + index * 2.3), paint, Sculpt.RUST)
		end
	end
	weak(k, v3(0, 2.4, 0.5), 2.2)
	k.Puppet.Height = 6 * k.Scale
end

function animate.Boarder(view, t, _walk, now)
	local biting = view.Pose == Pose.Attack
	local beat = now * (if biting then 17 else 7) + view.Id
	local jaw = 0.12 + math.sin(now * 1.7 + view.Id) * 0.08
	local row, dip = now * 5 + view.Id, 0.35
	local rudder = math.sin(beat) * 0.5
	local frame: CFrame
	if view.Pose == Pose.Air then
		-- Salto a cubierta (o de vuelta al agua): sigue el arco, con la boca abierta.
		rudder = math.sin(now * 22) * 0.6
		jaw, row, dip = 0.75, now * 20, 0.6
		frame = at(0, 2, 0) * turn(0.95 - math.min(t / 0.85, 1) * 1.8, 0, math.sin(now * 11) * 0.12)
	elseif view.OnBoat then
		-- Fuera del agua: rema en las tablas, que no es lo suyo.
		rudder = math.sin(now * 13 + view.Id) * 0.75
		row, dip = now * 12, 0.5
		if view.Pose == Pose.Windup then
			local k = math.min(t / 0.25, 1)
			jaw = 0.95 * k
			frame = at(math.sin(now * 60) * 0.15, 3 + k * 0.6, 1.6 * k) * turn(0.42 * k, 0, 0)
		elseif biting then
			jaw = 0.8 * math.max(1 - t / 0.12, 0)
			frame = at(0, 2.7, 0) * turn(-0.08, math.sin(now * 20) * 0.08, 0)
		elseif view.Pose == Pose.Stun then
			jaw = 0.5 + math.sin(now * 9) * 0.2
			frame = at(0, 2.9, 0) * turn(0, math.sin(now * 4) * 0.12, math.sin(now * 6) * 0.45)
		else
			local hop = math.abs(math.sin(now * 8 + view.Id))
			jaw = 0.25 + hop * 0.3
			frame = at(0, 2.8 + hop * 0.9, 0) * turn(hop * 0.16, math.sin(now * 8) * 0.22, math.sin(now * 5) * 0.12)
		end
	else
		-- En el agua parece una barca a la deriva.
		local depth = 0.35 + math.sin(now * 2 + view.Id) * 0.25
		local tilt = turn(0, math.sin(beat - 0.8) * 0.06, math.sin(now * 1.6) * 0.09)
		if view.Pose == Pose.Windup then
			local k = math.min(t / 0.4, 1)
			jaw = 0.9 * k
			frame = at(math.sin(now * 55) * 0.2, depth + 1.2 * k, 0) * turn(0.38 * k, 0, 0) * tilt
		elseif biting then
			jaw = 0.45 + math.sin(now * 18) * 0.4
			frame = at(0, depth + 0.6 + math.abs(math.sin(now * 9)) * 1.4, 0)
				* turn(math.cos(now * 9) * 0.22, 0, 0)
				* tilt
		elseif view.Pose == Pose.Stun then
			frame = at(0, depth + 1, 0) * turn(0, 0, t * 9)
		else
			frame = at(0, depth, 0) * tilt
		end
	end
	pose(view, "Jaw", turn(-jaw, 0, 0))
	pose(view, "Tail", turn(0, rudder, 0))
	for side, name in { [-1] = "FinL", [1] = "FinR" } do
		pose(view, name, turn(0, math.cos(row) * 0.5 * side, (math.sin(row) * 0.3 - dip) * side))
	end
	return frame
end

-- La bota ---------------------------------------------------------------------------------------------------
-- Lo primero que pesca todo el mundo. Se le ha despegado la suela, y ahora tiene dientes: los clavos.

function build.piranha(k, variant)
	local leather, paint, trim = variant.Body, variant.Accent, variant.Trim or rgb(52, 44, 44)
	local shade, glow = dark(leather, 0.2), Flotsam.glowOf(variant)
	local lean = turn(-0.14, 0, 0)
	local body = k.Bone("Body", at(0, 1.9, 0))
	-- Puntera redonda, empeine en cuesta y caña
	k.Add(
		body,
		v3(1.9, 1.3, 1.3),
		at(0, -0.36, -1.75),
		shade,
		{ Material = M.Leather, Shape = Cylinder, Shadow = true }
	)
	k.Add(body, v3(1.74, 0.9, 2.6), at(0, -0.42, -0.3), leather, HIDE)
	k.Add(body, v3(1.5, 1, 1.5), at(0, 0.4, -0.75), leather, { Material = M.Leather, Shape = Enum.PartType.Wedge })
	k.Add(body, v3(1.6, 2.6, 1.6), at(0, 0.7, 0.75) * lean, leather, HIDE)
	k.Add(body, v3(1.96, 0.6, 1.96), at(0, 2, 0.95) * lean, paint, CLOTH)
	k.Add(body, v3(1.3, 0.1, 1.3), at(0, 2.3, 0.98) * lean, INK)
	k.Add(body, v3(1.7, 0.7, 1.3), at(0, -1.15, 0.85), trim, HIDE)
	-- Un cordón cruzado, y los ojales de arriba encendidos
	k.Add(body, v3(1.2, 0.16, 0.16), at(0, 0.62, -0.42) * turn(0, 0, 0.24), ROPE)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.6, 0.6, 0.24), at(side * 0.42, 1.3, -0.16) * lean, glow, GLOW)
		k.Add(body, v3(0.86, 0.28, 0.5), at(side * 0.44, 1.7, -0.24) * lean * turn(0, 0, side * 0.4), trim, HIDE)
		local lace = k.Bone(if side < 0 then "FinL" else "FinR", at(side * 0.7, 2.6, -0.2))
		k.Add(lace, v3(1.6, 0.18, 0.18), at(side * 0.75, 0, 0) * turn(0, 0, side * 0.3), ROPE)
	end
	-- Clavos arriba y abajo; la lengüeta hace de lengua
	for index = -1, 1 do
		k.Add(body, v3(0.26, 0.5, 0.26), at(index * 0.56, -1.05, -2 + math.abs(index) * 0.16), IVORY, IRON_LOOK)
	end
	local jaw = k.Bone("Jaw", at(0, 0.8, 0.3))
	k.Add(jaw, v3(1.86, 0.4, 2.8), at(0, -0.1, -1.3), trim, HIDE)
	k.Add(jaw, v3(1, 0.2, 2.5), at(0, 0.18, -1.6), rgb(150, 52, 56), OILSKIN)
	for _, side in { -1, 1 } do
		k.Add(jaw, v3(0.26, 0.6, 0.26), at(side * 0.72, 0.3, -2.4), IVORY, IRON_LOOK)
	end
	local tail = k.Bone("Tail", at(0, 4, 1.9))
	k.Add(tail, v3(0.5, 1.1, 0.2), at(0, -0.1, 0.3) * turn(0.5, 0, 0), paint, CLOTH)
	if variant.Trait == "Explode" then
		-- Un cartucho en la caña, con la mecha encendida
		tube(k, body, 1.8, 0.7, at(0.25, 2.9, 0.95) * turn(-0.2, 0, -0.14), rgb(158, 48, 42), POLE)
		k.Add(body, v3(0.12, 0.6, 0.12), at(0.4, 4.05, 0.75) * turn(0.2, 0, -0.4), ROPE)
		k.Add(body, v3(0.4, 0.4, 0.4), at(0.52, 4.45, 0.7) * turn(0.7, 0, 0.7), EMBER, GLOW)
	end
	k.Puppet.Height = 5 * k.Scale
end

function animate.Leaper(view, t, _walk, now)
	local flap = math.sin(now * 16 + view.Id) * 0.6
	local jaw = 0.25 + math.max(math.sin(now * 9 + view.Id), 0) * 0.3
	local frame = turn(math.sin(now * 9) * 0.12, 0, math.sin(now * 7) * 0.1)
	if view.Pose == Pose.Air then
		-- Gira siguiendo el arco del salto, con la suela abierta.
		jaw = 0.7
		frame = turn(1 - math.min(t / 0.95, 1) * 2, 0, math.sin(now * 12) * 0.2)
	elseif view.Pose == Pose.Windup then
		local k = math.min(t / 0.2, 1)
		jaw = 0.85 * k
		frame = at(math.sin(now * 80) * 0.1, 0.2, 0.7 * k) * turn(0.4 * k, 0, 0)
	elseif view.Pose == Pose.Attack then
		jaw = 0.7 * math.max(1 - t / 0.1, 0)
		frame = at(0, 0.4, -1.1) * turn(-0.35, 0, 0)
	elseif view.Pose == Pose.Stun then
		frame = turn(0, 0, math.pi / 2 + math.sin(now * 20) * 0.3)
	elseif view.Pose == Pose.Move and view.OnBoat then
		-- A saltos, como quien va a la pata coja
		local hop = math.abs(math.sin(now * 11 + view.Id))
		frame = at(0, hop * 0.9, 0) * turn(0.2 - hop * 0.35, 0, 0)
	end
	pose(view, "FinL", turn(0, flap * 0.5, -flap))
	pose(view, "FinR", turn(0, -flap * 0.5, flap))
	pose(view, "Tail", turn(math.sin(now * 14 + view.Id) * 0.4, 0, 0))
	pose(view, "Jaw", turn(-jaw, 0, 0))
	return frame
end

-- El paraguas -----------------------------------------------------------------------------------------------
-- Se le voló a alguien y anda a la deriva, abriéndose y cerrándose. Lo que cuelga de su mango es un farol a punto de reventar.

local PANELS = 8
-- Un gajo: dos cuñas finas que juntas hacen un triángulo, del centro (el hueso) a su borde. Así no se pisan unos a otros.
local function gore(k: Kit, bone: Bone, reach: number, drop: number, color: Color3)
	local half = math.pi / PANELS
	local out, side = reach * math.cos(half), reach * math.sin(half)
	local slant = v3(0, -drop, -out)
	for _, hand in { -1, 1 } do
		local edge = v3(hand, 0, 0)
		local frame = CFrame.fromMatrix(slant / 2 + edge * side / 2, edge:Cross(slant.Unit), edge, slant.Unit)
		k.Add(bone, v3(0.16, side, slant.Magnitude), frame, color, OILSKIN_WEDGE)
	end
end

function build.medusa(k, variant)
	local cloth, other, trim = variant.Body, variant.Accent, variant.Trim or rgb(74, 56, 48)
	local glow = Flotsam.glowOf(variant)
	local body = k.Bone("Body", at(0, -0.4, 0))
	tube(k, body, 4.2, 0.3, at(0, 0.6, 0), trim, POLE)
	tube(k, body, 0.5, 0.7, at(0, 2.7, 0), IRON, PIPE)
	-- Mango curvo
	k.Add(body, v3(1, 0.4, 0.4), at(0.4, -1.5, 0), trim, WOOD)
	k.Add(body, v3(0.4, 0.8, 0.4), at(0.9, -1.2, 0), trim, WOOD)
	-- El farol, con dos barrotes y su cara
	tube(k, body, 1.4, 1.7, at(0, 0.1, 0), glow, LAMP)
	tube(k, body, 0.3, 2.1, at(0, 0.9, 0), IRON, PIPE)
	tube(k, body, 0.36, 2, at(0, -0.7, 0), IRON, PIPE)
	k.Add(body, v3(1.94, 1.4, 0.2), at(0, 0.1, 0) * turn(0, 0.4, 0), IRON, IRON_LOOK)
	k.Add(body, v3(0.2, 1.4, 1.94), at(0, 0.1, 0) * turn(0, 0.4, 0), IRON, IRON_LOOK)
	-- Ocho gajos de tela. Cada uno es un hueso: el paraguas late como una medusa.
	for index = 0, PANELS - 1 do
		local even = index % 2 == 0
		local bone = k.Bone("Gore" .. index, at(0, 2.2, 0) * turn(0, index / PANELS * TAU, 0))
		gore(k, bone, 3.3, 1.35, if even then cloth else other)
		-- Las cintas, que hacen de tentáculos
		if even then
			k.Add(bone, v3(0.4, 1.8, 0.12), at(0, -2.1, -3), other, OILSKIN)
		end
	end
	-- Dos agujeros quemados en la tela, por los que mira
	local front = k.Puppet.Bones.Gore0
	for _, side in { -1, 1 } do
		local hole = at(side * 0.46, -0.68, -1.72) * turn(-0.42, 0, side * 0.34)
		k.Add(front, v3(0.62, 0.3, 0.56), hole, glow, GLOW)
		k.Add(front, v3(0.86, 0.36, 0.3), hole * at(0, 0.06, 0.4), trim, WOOD)
	end
	k.Puppet.Height = 5 * k.Scale
end

function animate.Drifter(view, t, _walk, now)
	-- Late: se cierra deprisa y se abre despacio.
	local beat = (now * 0.55 + view.Id * 0.37) % 1
	local shut = if beat < 0.25 then beat / 0.25 else 1 - (beat - 0.25) / 0.75
	shut = shut * shut * (3 - 2 * shut)
	local lift = if view.OnBoat then 2.1 else 0.9 -- en cubierta flota por encima de las tablas
	local fold = shut * 0.42
	local frame = at(0, lift + math.sin(now * 2.6 + view.Id) * 0.35 + shut * 0.5, 0)
		* turn(math.sin(now * 1.4) * 0.07, math.sin(now * 0.7) * 0.2, math.cos(now * 1.9) * 0.1)
	if view.Pose == Pose.Windup then
		-- Se cierra del todo, girando cada vez más deprisa... y ya se sabe
		fold = 0.85 * math.min(t / 0.6, 1)
		frame = at(math.sin(now * 60) * 0.25, lift + 1, math.cos(now * 47) * 0.25) * turn(0, 9 * t * t, 0)
	end
	for index = 0, PANELS - 1 do
		pose(view, "Gore" .. index, turn(-fold - math.sin(now * 3 + index * 1.7) * 0.04, 0, 0))
	end
	return frame
end

-- La lámpara ------------------------------------------------------------------------------------------------
-- Una araña... de luces. Se descolgó del salón de baile de un barco y anda sobre los brazos, con las velas en las rodillas.

local LEG_AIMS = { 0.92, 0.32, -0.3, -0.86 }
local function candle(k: Kit, bone: Bone, foot: CFrame, tall: number, wide: number, glow: Color3)
	tube(k, bone, tall, wide, foot * at(0, tall / 2, 0), CREAM, WAX)
	k.Add(
		bone,
		v3(wide * 0.6, wide * 1.1, wide * 0.6),
		foot * at(0, tall + wide * 0.5, 0) * turn(0, 0.6, 0),
		glow,
		GLOW
	)
end

function build.arana(k, variant)
	local metal, cloth = variant.Body, variant.Accent
	local shade, glow = dark(metal, 0.3), Flotsam.glowOf(variant)
	local body = k.Bone("Body", at(0, 2, 0))
	-- La rueda, el cubo y lo que queda de la cadena
	tube(k, body, 0.5, 3.1, at(0, 0.1, -0.1), metal, PIPE)
	tube(k, body, 1.5, 1.5, at(0, 0.5, 0), shade, PIPE)
	tube(k, body, 0.4, 2, at(0, 1.2, 0), metal, PIPE)
	k.Add(body, v3(0.26, 0.9, 0.66), at(0, 1.8, 0.1) * turn(0.2, 0, 0), shade, IRON_LOOK)
	k.Add(body, v3(0.66, 0.9, 0.26), at(0, 2.5, 0.34) * turn(0.4, 0, 0), shade, IRON_LOOK)
	-- Tulipa por cabeza: la luz se asoma por debajo del ceño
	k.Add(body, v3(1.7, 1.3, 1.1), at(0, 0.2, -1.95), shade, IRON_LOOK)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.56, 0.5, 0.24), at(side * 0.42, 0.3, -2.5), glow, GLOW)
		k.Add(body, v3(0.9, 0.3, 0.5), at(side * 0.44, 0.66, -2.5) * turn(0, 0, side * 0.36), metal, IRON_LOOK)
		k.Add(body, v3(0.26, 0.8, 0.26), at(side * 0.44, -0.66, -2.35) * turn(-0.2, 0, side * -0.14), CREAM, IRON_LOOK)
	end
	-- Lágrimas de cristal
	local belly = k.Bone("Belly", at(0, 1.9, 0.6))
	k.Add(belly, v3(1.5, 1.5, 1.5), at(0, -0.3, 0.6) * turn(0.6, 0.3, 0.7), cloth, { Material = M.Glass })
	k.Add(belly, v3(0.7, 0.7, 0.7), at(0, -0.2, 1.7) * turn(0.6, 0.3, 0.7), dark(cloth, 0.2), { Material = M.Glass })
	local hip, reach, thick = v3(0.95, 2, -0.3), 3.6, 0.36
	local up, out = hip.Y * 0.78, reach * 0.48
	local thigh, shin = math.sqrt(up * up + out * out), v3(reach - out, hip.Y + up, 0)
	for index, aim in LEG_AIMS do
		for _, side in { -1, 1 } do
			local spot = at(side * hip.X, hip.Y, hip.Z + (index - 2.5) * 0.7) * turn(0, side * aim, 0)
			local leg = k.Bone("Leg" .. index .. (if side < 0 then "L" else "R"), spot)
			k.Add(
				leg,
				v3(thigh + thick * 0.6, thick, thick),
				at(side * out / 2, up / 2, 0) * turn(0, 0, side * math.atan2(up, out)),
				metal,
				IRON_LOOK
			)
			k.Add(
				leg,
				v3(thick * 0.8, shin.Magnitude, thick * 0.8),
				at(side * (out + shin.X / 2), up - shin.Y / 2, 0) * turn(0, 0, side * math.atan2(shin.X, shin.Y)),
				shade,
				IRON_LOOK
			)
			if (index + side) % 2 == 0 then
				candle(k, leg, at(side * out, up + 0.1, 0), 1, 0.5, glow)
			else
				tube(k, leg, 0.5, 0.5, at(side * out, up + 0.3, 0), CREAM, WAX)
			end
		end
	end
	weak(k, v3(0, 2.3, -2.4), 1.15)
	k.Puppet.Height = 5.4 * k.Scale
end

-- Una palmatoria con patas: las crías.
function build.aranita(k, variant)
	local metal, glow = variant.Body, Flotsam.glowOf(variant)
	local shade = dark(metal, 0.3)
	local body = k.Bone("Body", at(0, 1.7, 0))
	tube(k, body, 0.5, 3.4, at(0, 0, 0), metal, PIPE)
	tube(k, body, 0.6, 1.8, at(0, 0.4, 0), shade, PIPE)
	candle(k, body, at(0, 0.6, 0), 2, 1.3, glow)
	for _, side in { -1, 1 } do
		-- Dos agujeros en la cera por los que se ve la llama
		k.Add(body, v3(0.4, 0.44, 0.16), at(side * 0.32, 1.7, -0.6), glow, GLOW)
		k.Add(body, v3(0.6, 0.2, 0.3), at(side * 0.32, 2, -0.62) * turn(0, 0, side * 0.36), shade, IRON_LOOK)
	end
	local belly = k.Bone("Belly", at(0, 1.7, 1.6))
	k.Add(belly, v3(0.4, 1.2, 1.3), at(0, 0, 0.6), shade, IRON_LOOK)
	for index, aim in LEG_AIMS do
		for _, side in { -1, 1 } do
			local leg = k.Bone(
				"Leg" .. index .. (if side < 0 then "L" else "R"),
				at(side * 1.1, 1.6, (index - 2.5) * 0.6) * turn(0, side * aim, 0)
			)
			k.Add(leg, v3(0.4, 2.7, 0.4), at(side * 0.95, -0.55, 0) * turn(0, 0, side * 0.86), shade, IRON_LOOK)
		end
	end
	weak(k, v3(0, 3.4, -0.4), 1.3)
	k.Puppet.Height = 5.6 * k.Scale
end

-- El cofre que huye -----------------------------------------------------------------------------------------
-- Se tragó una miga de luz y, con ella, un montón de monedas. No quiere pelear con nadie: corre como una gallina, con la tapa
-- dando palmas y las cejas de quien ya se ve asado.

function build.gallina(k, variant)
	local wood, paint, trim = variant.Body, variant.Accent, variant.Trim or IRON
	local glow = Flotsam.glowOf(variant)
	local body = k.Bone("Body", at(0, 3.3, 0))
	k.Add(body, v3(3.9, 1.7, 2.8), at(0, -0.2, 0), wood, PLANK)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.5, 1.86, 2.96), at(side * 1.35, -0.2, 0), trim, IRON_LOOK)
	end
	-- Lo que lleva dentro: la luz y las monedas
	k.Add(body, v3(3.3, 0.3, 2.2), at(0, 0.66, 0), glow, GLOW)
	for index, spot in { v3(-0.9, 0.94, -0.4), v3(0.5, 1, -0.7), v3(0.9, 0.96, 0.4) } do
		tube(k, body, 0.24, 1.15, at(spot) * turn(0.32, 0, 0.3 * (index - 2)), BRASS, PIPE)
	end
	-- El cerrojo hace de pico, y el candado, de barba
	k.Add(body, v3(0.9, 1.3, 0.7), at(0, 0.34, -1.95) * turn(-QUARTER, 0, 0), BRASS, WOOD_WEDGE)
	k.Add(body, v3(0.66, 0.8, 0.4), at(0, -0.6, -1.66), paint, IRON_LOOK)
	-- La cola: dos tablas en abanico
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.24, 1.7, 1), at(side * 0.5, 0.9, 1.8) * turn(0.5, 0, side * -0.34), paint, PLANK)
	end
	-- La tapa, que gira por detrás, con la cresta y los ojos
	local lid = k.Bone("Lid", at(0, 4.1, 1.35))
	k.Add(lid, v3(4, 0.5, 2.9), at(0, 0.24, -1.35), dark(wood, 0.16), PLANK)
	k.Add(lid, v3(3.8, 0.6, 1.9), at(0, 0.74, -1.35), wood, PLANK)
	for _, side in { -1, 1 } do
		k.Add(lid, v3(0.54, 0.64, 3.04), at(side * 1.35, 0.26, -1.35), trim, IRON_LOOK)
		disc(k, lid, 0.3, 1.24, at(side * 0.8, 0.98, -2.62), CREAM, ENAMEL)
		disc(k, lid, 0.12, 0.8, at(side * 0.8, 0.98, -2.8), glow, LAMP)
		k.Add(lid, v3(0.24, 0.42, 0.12), at(side * 0.72, 0.94, -2.88), INK)
		-- Cejas de susto: por dentro, para arriba
		k.Add(lid, v3(1.1, 0.26, 0.4), at(side * 0.86, 1.78, -2.6) * turn(0, 0, side * -0.36), trim, WOOD)
	end
	for index, tall in { 0.7, 1, 0.76 } do
		k.Add(lid, v3(0.4, tall, 0.62), at(0, 1 + tall / 2, -2.5 + index * 0.66), paint, PLANK)
	end
	for _, side in { -1, 1 } do
		local letter = if side < 0 then "L" else "R"
		local wing = k.Bone("Wing" .. letter, at(side * 2, 3.7, 0.1))
		k.Add(wing, v3(0.22, 1.2, 1.8), at(side * 0.12, -0.5, 0.1), dark(wood, 0.24), PLANK)
		-- Patas de mesa, con sus tres dedos de hierro
		local leg = k.Bone("Leg" .. letter, at(side * 0.95, 2.4, 0.1))
		k.Add(leg, v3(0.4, 1.3, 0.4), at(0, -0.6, 0.2) * turn(-0.3, 0, 0), trim, WOOD)
		k.Add(leg, v3(0.28, 1.4, 0.28), at(0, -1.65, 0.16) * turn(0.32, 0, 0), BRASS, IRON_LOOK)
		for toe = -1, 1 do
			k.Add(leg, v3(0.22, 0.2, 1.1), at(toe * 0.24, -2.28, -0.42) * turn(0, toe * -0.44, 0), BRASS, IRON_LOOK)
		end
	end
	weak(k, v3(0, 5, -1.3), 1.5)
	k.Puppet.Height = 7.4 * k.Scale
end

function animate.Runaway(view, t, walk, now)
	local pace = math.clamp(view.Speed / 20, 0, 1.3)
	local stride = math.sin(walk) * 0.95 * pace
	-- Parado picotea el suelo de vez en cuando, y la tapa se le abre un dedo para mirar
	local peck = math.max(math.sin(now * 1.7 + view.Id) - 0.55, 0) * 1.1 * (1 - math.min(pace, 1))
	local lid = 0.06
		+ math.max(math.sin(now * 1.1 + view.Id * 2), 0) * 0.12
		+ math.abs(math.sin(walk + 0.7)) * 0.3 * pace
	local flap = 0.1 + math.abs(math.sin(walk)) * 0.3 * pace
	local body = at(0, math.abs(math.cos(walk)) * 0.5 * pace, 0) * turn(-peck * 0.8, 0, math.sin(walk) * 0.13 * pace)
	if view.Pose == Pose.Roar then
		-- El respingo: un salto con todo abierto
		local hop = math.sin(math.min(t / 0.45, 1) * math.pi)
		lid, flap = 0.3 + 0.8 * hop, 1.5 * hop
		body = at(math.sin(now * 60) * 0.08, 2.6 * hop, 0) * turn(0.2 * hop, 0, 0)
	elseif view.Pose == Pose.Flee then
		lid = 0.25 + math.abs(math.sin(walk + 0.7)) * 0.6
		flap = 0.5 + math.abs(math.sin(now * 26)) * 1.1
		body *= turn(-0.16, 0, 0)
	elseif view.Pose == Pose.Rest then
		-- Sin aliento
		local puff = math.sin(now * 13)
		lid, flap = 0.42 + puff * 0.2, -0.05
		body = at(0, -0.35 + puff * 0.12, 0) * turn(-0.2, 0, 0)
	elseif view.Pose == Pose.Dive then
		local k = math.min(t / 1.1, 1)
		lid, flap = 0, 1.2 + math.sin(now * 40) * 0.3
		body = at(0, -7 * k * k, 0) * turn(0, now * 22, 0)
	end
	pose(view, "Lid", turn(lid, 0, 0))
	pose(view, "WingL", turn(0, 0, -flap))
	pose(view, "WingR", turn(0, 0, flap))
	pose(view, "LegL", turn(stride, 0, 0))
	pose(view, "LegR", turn(-stride, 0, 0))
	return body
end

-- Andan en dos grupos de cuatro patas. `open` las levanta hacia los lados.
function animate.Pouncer(view, t, walk, now)
	local pace = math.clamp(view.Speed / 16, 0, 1.3)
	local open = 0
	local belly = turn(math.sin(now * 3 + view.Id) * 0.12, 0, math.sin(walk * 0.5) * 0.12 * pace)
	local body = at(0, math.abs(math.sin(walk)) * 0.16 * pace, 0)
	if view.Pose == Pose.Windup then
		local k = math.min(t / 0.22, 1)
		open = 0.34 * k
		belly = turn(-0.45 * k, 0, 0)
		body = at(math.sin(now * 65) * 0.07, -0.85 * k, 0.5 * k)
	elseif view.Pose == Pose.Air then
		open = 0.5
		body = turn(0.55 - math.min(t / 0.42, 1) * 1.1, 0, 0)
	elseif view.Pose == Pose.Attack then
		local k = 1 - math.min(t / 0.25, 1)
		open = 0.3 * k
		body = at(0, -0.6 * k, -0.5 * k) * turn(-0.22 * k, 0, 0)
	elseif view.Pose == Pose.Stun then
		open = 0.3
		body = turn(math.sin(now * 14) * 0.12, 0, math.cos(now * 11) * 0.2)
	end
	for index = 1, 4 do
		for side, name in { "L", "R" } do
			local sign = if side == 1 then -1 else 1
			local phase = walk + (index + side) % 2 * math.pi
			local lift = math.max(math.sin(phase), 0) * 0.42 * pace
			pose(view, "Leg" .. index .. name, turn(0, math.cos(phase) * -0.3 * pace * sign, (lift + open) * sign))
		end
	end
	pose(view, "Belly", belly)
	return body
end

return Flotsam
