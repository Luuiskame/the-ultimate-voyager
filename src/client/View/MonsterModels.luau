--!strict
-- Bichos genéricos hechos con piezas y "huesos" muy simples que MonsterView anima por código. Mismo aspecto que el
-- mundo: bloques y cuñas con textura (caparazones de pizarra, pelo de tela, piel de cuero) y colores apagados.
--
-- Para usar un modelo de verdad: pon un Model en Assets/Monstruos con el Id de la especie como
-- nombre (cangrejo, planta, coquero, tiburon, piranha, medusa, arana, aranita, minijefe, viuda, tela,
-- reycangrejo, piojito, muneco), con su PrimaryPart y mirando hacia -Z. El origen del modelo (pivote) debe quedar a
-- ras de suelo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Bosses = require(script.Parent.Bosses)
local Make = require(script.Parent.Make)
local Sculpt = require(script.Parent.Sculpt)

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local M = Enum.Material
local EIGHTH, HALF, TAU = math.pi / 4, math.pi, math.pi * 2

local ROCK, STONE, FUR, CLOTH, HIDE, SKIN =
	Sculpt.ROCK, Sculpt.STONE, Sculpt.FUR, Sculpt.CLOTH, Sculpt.HIDE, Sculpt.SKIN
local METAL, RUST, WOOD, NEON, GLASS = Sculpt.METAL, Sculpt.RUST, Sculpt.WOOD, Sculpt.NEON, Sculpt.GLASS
local WEDGE, HIDE_WEDGE, ROCK_WEDGE = Sculpt.WEDGE, Sculpt.HIDE_WEDGE, Sculpt.ROCK_WEDGE
local DISC, PORTHOLE = Sculpt.DISC, Sculpt.PORTHOLE
local EMBER, IVORY, INK, TIMBER = Sculpt.EMBER, Sculpt.IVORY, Sculpt.INK, Sculpt.TIMBER
local dark, octagon, eyes = Sculpt.dark, Sculpt.octagon, Sculpt.eyes

type Kit = Sculpt.Kit
type Bone = Sculpt.Bone
type Piece = Sculpt.Piece
export type Puppet = Sculpt.Puppet

local MonsterModels = {}

type Builder = (Kit, MonsterConfig.Variant, number) -> ()
local builders: { [string]: Builder } = {}

local function crab(k: Kit, variant: MonsterConfig.Variant, king: boolean)
	local body = k.Bone("Body", at(0, 2.1, 0))
	local main, light = variant.Body, variant.Accent
	local shade = dark(main, 0.28)
	-- Caparazón por capas, con las esquinas cortadas, y púas en el borde
	k.Add(body, v3(5.5, 1.5, 3.1), at(0, 0.3, 0.1), main, ROCK)
	k.Add(body, v3(4.3, 1.7, 4.3), at(0, 0.24, 0), dark(main, 0.08), ROCK)
	k.Add(body, v3(3.5, 0.8, 2.7), at(0, 1.3, 0.3), main:Lerp(light, 0.16), STONE)
	k.Add(body, v3(4.2, 0.9, 3.5), at(0, -0.85, -0.05), light, SKIN)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.9, 0.7, 0.9), at(side * 2.3, 0.75, 1.1) * turn(0, EIGHTH, side * 0.4), shade, STONE)
		k.Add(body, v3(0.8, 0.8, 0.8), at(side * 1, 1.75, 0.6) * turn(EIGHTH, 0, EIGHTH), shade, STONE)
		-- Mandíbulas
		k.Add(body, v3(0.5, 0.9, 0.34), at(side * 0.42, -0.62, -2.1) * turn(0.1, 0, side * 0.3), shade, STONE)
	end
	k.Add(body, v3(2.7, 0.44, 0.5), at(0, 0.06, -2.2), shade, STONE)
	-- Ojos sobre pedúnculos
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.36, 1.7, 0.36), at(side * 0.85, 1.55, -1.3) * turn(0.06, 0, side * -0.05), main, STONE)
	end
	eyes(k, body, v3(0, 2.5, -1.35), 0.85, 0.95, shade)
	-- Pinzas: palma, dedo gordo por fuera y dedo corto por dentro, con las puntas oscuras y hacia el centro
	for _, side in { -1, 1 } do
		local claw = k.Bone(if side < 0 then "ClawL" else "ClawR", at(side * 2.5, 2.3, -1.3))
		k.Add(claw, v3(0.8, 0.8, 1.6), at(side * 0.35, 0, -0.5) * turn(0, side * -0.5, 0), light, SKIN)
		k.Add(claw, v3(2.1, 1.6, 1.7), at(side * 1, 0.2, -1.75), main, ROCK)
		k.Add(claw, v3(0.95, 1.3, 1.4), at(side * 1.6, 0.26, -3.2), main, ROCK)
		k.Add(claw, v3(1.3, 0.95, 1.4), at(side * 1.6, 0.26, -4.6) * turn(0, 0, side * -HALF / 2), shade, ROCK_WEDGE)
		k.Add(claw, v3(0.2, 0.7, 1.3), at(side * 1.04, 0.2, -3.2), light, SKIN)
		k.Add(claw, v3(0.64, 0.95, 0.9), at(side * 0.26, 0.1, -3), dark(main, 0.1), STONE)
		k.Add(claw, v3(0.95, 0.64, 1.1), at(side * 0.26, 0.1, -4) * turn(0, 0, side * HALF / 2), shade, ROCK_WEDGE)
	end
	for index = 1, 3 do
		for _, side in { -1, 1 } do
			local leg =
				k.Bone("Leg" .. index .. (if side < 0 then "L" else "R"), at(side * 2.2, 1.7, -0.9 + index * 0.75))
			k.Add(leg, v3(1.9, 0.52, 0.56), at(side * 0.75, 0.2, 0) * turn(0, 0, side * 0.4), main, STONE)
			k.Add(leg, v3(0.44, 2.1, 0.44), at(side * 1.62, -0.6, 0) * turn(0, 0, side * 0.24), shade, STONE)
		end
	end
	if variant.Trait == "Split" then
		-- Musgo y setas
		k.Add(body, v3(2.6, 0.24, 2), at(-0.2, 1.74, 0.5) * turn(0, 0.3, 0), rgb(78, 104, 58), CLOTH)
		for _, spot in { v3(-0.9, 1.9, 0.9), v3(1, 1.8, 0.4) } do
			k.Add(body, v3(0.32, 0.8, 0.32), at(spot), IVORY, SKIN)
			octagon(k, body, v3(1.1, 0.4, 1.1), at(spot + v3(0, 0.5, 0)), rgb(158, 74, 66), SKIN)
		end
	elseif variant.Trait == "Explode" then
		-- Grietas de lava
		for _, crack in
			{
				at(-1.2, 1.72, 0.3) * turn(0, 0.6, 0),
				at(0.9, 1.72, 0.7) * turn(0, -0.8, 0),
				at(0, 1.72, -0.4) * turn(0, 1.4, 0),
				at(0, 0.7, -2.18),
			}
		do
			k.Add(body, v3(1.9, 0.12, 0.26), crack, EMBER, NEON)
		end
	end
	if king then
		local gold = rgb(196, 152, 64)
		octagon(k, body, v3(2.2, 0.6, 2.2), at(0, 1.9, 0.5), gold, METAL)
		for index = -1, 1 do
			local tall = if index == 0 then 1.5 else 1.1
			k.Add(body, v3(0.56, tall, 0.5), at(index * 0.8, 2 + tall / 2, -0.45), gold, METAL)
		end
		k.Add(body, v3(0.6, 0.6, 0.3), at(0, 2.1, -0.76) * turn(0, 0, EIGHTH), rgb(150, 40, 48), { Material = M.Glass })
		k.Add(body, v3(3.6, 0.3, 2.8), at(0, 0.6, 2.4) * turn(-0.7, 0, 0), rgb(112, 34, 48), CLOTH)
	end
	table.insert(k.Puppet.Weak, { Offset = v3(0, 4.55, -1.25) * k.Scale, Radius = 1.35 * k.Scale })
	k.Puppet.Height = (if king then 6 else 5.2) * k.Scale
end

function builders.cangrejo(k, variant)
	crab(k, variant, false)
end

function builders.reycangrejo(k, variant)
	crab(k, variant, true)
end

-- Un piojito de la corte de Su Piojeza: todo ojos, con su corona de latón y el hilo del que tiran de él.
function builders.piojito(k, variant)
	local main, gold = variant.Body, variant.Accent
	local shade, belly = dark(main, 0.34), main:Lerp(IVORY, 0.4)
	local body = k.Bone("Body", at(0, 1.9, 0))
	k.Add(body, v3(3.6, 2.2, 4.6), at(0, 0.2, 1.1), main, HIDE)
	k.Add(body, v3(4.4, 1.6, 3.4), at(0, 0.1, 1.2), dark(main, 0.1), HIDE)
	k.Add(body, v3(2.8, 1, 3.4), at(0, 1.2, 1.3), shade, HIDE)
	k.Add(body, v3(3, 1, 3.6), at(0, -0.9, 0.9), belly, SKIN)
	k.Add(body, v3(2.6, 0.24, 0.5), at(0, 1.76, 0.7), belly, CLOTH)
	k.Add(body, v3(2.4, 0.24, 0.5), at(0, 1.76, 1.9), belly, CLOTH)
	-- Cabezota
	k.Add(body, v3(3, 2.4, 2.2), at(0, 0.5, -1.9), main, HIDE)
	k.Add(body, v3(2.2, 0.5, 0.4), at(0, -0.3, -3), INK, SKIN)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.34, 0.6, 0.3), at(side * 0.5, -0.24, -3.1), IVORY)
	end
	eyes(k, body, v3(0, 1.1, -3), 0.95, 1.5, shade)
	-- Corona torcida y su hilo
	octagon(k, body, v3(1.9, 0.6, 1.9), at(0.3, 2, -1.7) * turn(0, 0, -0.16), gold, METAL)
	for index = 0, 2 do
		local angle = index / 3 * TAU + 0.5
		k.Add(
			body,
			v3(0.4, 0.8, 0.4),
			at(0.35 + math.cos(angle) * 0.7, 2.6, -1.7 + math.sin(angle) * 0.7) * turn(0, 0, -0.16),
			gold,
			METAL
		)
	end
	k.Add(body, v3(0.14, 9, 0.14), at(0, 6, 1.4) * turn(0.12, 0, 0), rgb(150, 100, 26), NEON)
	for _, side in { -1, 1 } do
		-- Pinzas de garrapata
		local claw = k.Bone(if side < 0 then "ClawL" else "ClawR", at(side * 1.5, 1.7, -2.2))
		k.Add(claw, v3(0.7, 0.7, 2), at(side * 0.5, 0, -0.8) * turn(0, side * -0.4, 0), shade, HIDE)
		k.Add(claw, v3(0.5, 1, 1.4), at(side * 0.7, 0.1, -2.2) * turn(-0.3, side * 0.5, 0), IVORY, ROCK_WEDGE)
	end
	for index = 1, 3 do
		for _, side in { -1, 1 } do
			local leg =
				k.Bone("Leg" .. index .. (if side < 0 then "L" else "R"), at(side * 1.6, 1.6, -1.2 + index * 1.05))
			k.Add(leg, v3(1.7, 0.46, 0.5), at(side * 0.7, 0.24, 0) * turn(0, 0, side * 0.5), shade, HIDE)
			k.Add(leg, v3(0.36, 1.9, 0.36), at(side * 1.5, -0.5, 0) * turn(0, 0, side * 0.2), dark(shade, 0.2), HIDE)
		end
	end
	k.Puppet.Height = 5.4 * k.Scale
end

function builders.planta(k, variant)
	local stem = k.Bone("Body", CFrame.identity)
	local head = k.Bone("Head", at(0, 5, 0))
	local green, petal = variant.Body, variant.Accent
	octagon(k, stem, v3(3.9, 1.2, 3.9), at(0, 0.3, 0), rgb(92, 72, 56), ROCK)
	for index = 0, 4 do
		local leaf = turn(0, index / 5 * TAU, 0) * at(0, 1.1, -2) * turn(0.35, 0, 0)
		k.Add(stem, v3(1.4, 0.26, 3.2), leaf, if index % 2 == 0 then green else dark(green, 0.2), CLOTH)
	end
	k.Add(stem, v3(0.95, 2.6, 0.95), at(0, 2, 0.35) * turn(0.2, 0, 0), dark(green, 0.14), SKIN)
	k.Add(stem, v3(0.85, 2.3, 0.85), at(0, 4, 0.3) * turn(-0.22, 0, 0), dark(green, 0.08), SKIN)
	for _, side in { -1, 1 } do
		k.Add(stem, v3(0.8, 0.24, 0.24), at(side * 0.6, 2.7 + side * 0.5, 0.2) * turn(0, 0, side * 0.6), IVORY)
	end
	-- Corola de rombos
	for index = 0, 7 do
		local angle = index / 8 * TAU
		k.Add(
			head,
			v3(1.55, 1.55, 0.42),
			at(math.cos(angle) * 2, math.sin(angle) * 2, 0.3) * turn(0, 0, angle + EIGHTH) * turn(0.14, 0.14, 0),
			if index % 2 == 0 then petal else dark(petal, 0.24),
			CLOTH
		)
	end
	octagon(k, head, v3(3, 3, 2.3), at(0, 0, -0.2), green, HIDE, true)
	eyes(k, head, v3(0, 0.9, -1.4), 0.72, 0.8, dark(green, 0.4))
	-- Trompeta por la que escupe
	octagon(k, head, v3(1.3, 1.3, 1.4), at(0, -0.5, -1.7), dark(petal, 0.12), SKIN, true)
	octagon(k, head, v3(1.8, 1.8, 0.34), at(0, -0.5, -2.45), petal, SKIN, true)
	octagon(k, head, v3(1.15, 1.15, 0.1), at(0, -0.5, -2.62), INK, nil, true)
	if variant.Name == "Planta ígnea" then
		k.Add(head, v3(0.8, 0.8, 0.1), at(0, -0.5, -2.7) * turn(0, 0, EIGHTH), EMBER, NEON)
		k.Add(stem, v3(2.6, 0.14, 0.24), at(0, 0.96, 0) * turn(0, 0.7, 0), EMBER, NEON)
	end
	table.insert(k.Puppet.Weak, { Offset = v3(0, 5, -0.6) * k.Scale, Radius = 1.9 * k.Scale })
	k.Puppet.Height = 8 * k.Scale
end

function builders.coquero(k, variant)
	local fur, face = variant.Body, variant.Accent
	local shade = dark(fur, 0.22)
	local fire = variant.Trait == "Fire"
	local body = k.Bone("Body", at(0, 2.3, 0))
	k.Add(body, v3(2.4, 2.7, 1.9), at(0, 0, 0), fur, FUR)
	k.Add(body, v3(3, 1, 1.7), at(0, 0.95, 0), shade, FUR)
	k.Add(body, v3(1.6, 1.9, 0.3), at(0, -0.2, -0.95), face, SKIN)
	local head = k.Bone("Head", at(0, 4.3, -0.2))
	k.Add(head, v3(2.3, 2.1, 2), CFrame.identity, fur, FUR)
	k.Add(head, v3(1.7, 1.4, 0.36), at(0, -0.12, -1.02), face, SKIN)
	k.Add(head, v3(1.2, 0.76, 0.6), at(0, -0.56, -1.34), face:Lerp(IVORY, 0.25), SKIN)
	k.Add(head, v3(0.8, 0.1, 0.06), at(0, -0.68, -1.66), INK)
	k.Add(head, v3(1.1, 0.8, 1.3), at(0, 1.25, 0) * turn(0.3, EIGHTH, 0), shade, FUR)
	eyes(k, head, v3(0, 0.24, -1.16), 0.44, 0.52, shade)
	for _, side in { -1, 1 } do
		k.Add(head, v3(0.4, 0.95, 0.75), at(side * 1.3, 0.1, 0.1) * turn(0, side * 0.3, 0), face, SKIN)
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * 1.35, 3.1, 0))
		k.Add(arm, v3(0.76, 1.5, 0.76), at(side * 0.28, -0.6, 0) * turn(0, 0, side * 0.2), shade, FUR)
		k.Add(arm, v3(0.95, 1.4, 0.95), at(side * 0.52, -1.75, 0), fur, FUR)
		k.Add(arm, v3(0.86, 0.6, 0.96), at(side * 0.55, -2.6, -0.06), face, SKIN)
		local leg = k.Bone(if side < 0 then "LegL" else "LegR", at(side * 0.75, 1.2, 0))
		k.Add(leg, v3(0.9, 1.3, 0.95), at(0, -0.4, 0), shade, FUR)
		k.Add(leg, v3(1, 0.42, 1.5), at(0, -1, -0.3), face, SKIN)
	end
	-- Coco en la mano; el del mono volcánico está al rojo.
	local right = k.Puppet.Bones.ArmR
	octagon(k, right, v3(1.2, 1.25, 1.2), at(0.6, -3.2, -0.25), if fire then rgb(52, 44, 44) else rgb(92, 64, 44), FUR)
	if fire then
		k.Add(right, v3(1.36, 0.24, 1.36), at(0.6, -3.2, -0.25), EMBER, NEON)
		k.Add(body, v3(0.24, 1.6, 0.1), at(0.5, 0.1, 0.98) * turn(0, 0, 0.5), EMBER, NEON)
		k.Add(body, v3(0.24, 1.2, 0.1), at(-0.5, -0.2, 0.98) * turn(0, 0, -0.4), EMBER, NEON)
	end
	local tail = k.Bone("Tail", at(0, 1.6, 1))
	for index = 1, 4 do
		k.Add(
			tail,
			v3(0.42, 0.42, 0.95),
			at(0, (index - 1) ^ 1.6 * 0.32, index * 0.6) * turn(index * 0.32, 0, 0),
			if index == 4 then face else shade,
			CLOTH
		)
	end
	table.insert(k.Puppet.Weak, { Offset = v3(0, 4.3, -0.3) * k.Scale, Radius = 1.35 * k.Scale })
	k.Puppet.Height = 6.4 * k.Scale
end

function builders.tiburon(k, variant, tier)
	local top, belly = variant.Body, variant.Accent
	local shade = dark(top, 0.25)
	local body = k.Bone("Body", at(0, -0.7, 0))
	-- Lomo por tramos: el del medio, el más gordo
	k.Add(body, v3(3.8, 3.8, 6.6), at(0, 0.2, 0.4), top, HIDE)
	k.Add(body, v3(4.8, 2.4, 6), at(0, 0, 0.2), dark(top, 0.06), HIDE)
	k.Add(body, v3(2.8, 2.7, 3), at(0, 0.1, 4.6), top, HIDE)
	k.Add(body, v3(3.6, 1, 8.4), at(0, -1.7, 0.4), belly, SKIN)
	-- Hocico en cuña, boca abierta y dos filas de dientes
	k.Add(body, v3(4, 2.4, 3.8), at(0, 0.8, -4.7), top, HIDE_WEDGE)
	k.Add(body, v3(3.4, 0.9, 3), at(0, -0.8, -4), rgb(96, 34, 42), SKIN)
	k.Add(body, v3(3.2, 0.7, 3.4), at(0, -1.65, -4.4) * turn(0.12, 0, 0), belly, SKIN)
	for index = -2, 2 do
		local back = math.abs(index) * 0.3
		k.Add(body, v3(0.44, 0.6, 0.4), at(index * 0.72, -0.55, -6.2 + back) * turn(HALF, 0, 0), IVORY, WEDGE)
		if index ~= 0 then
			k.Add(body, v3(0.4, 0.5, 0.36), at(index * 0.6, -1.1, -5.9 + back), IVORY, WEDGE)
		end
	end
	k.Add(body, v3(0.6, 3.6, 3.4), at(0, 3.5, 0.8), shade, HIDE_WEDGE)
	for _, side in { -1, 1 } do
		k.Add(body, v3(4, 0.44, 2.2), at(side * 3.2, -0.7, -0.6) * turn(0, side * -0.5, side * -0.35), shade, HIDE)
		for index = 0, 1 do
			k.Add(body, v3(0.12, 1.5, 0.24), at(side * 2.42, 0.1, -1.9 + index * 0.7) * turn(0.2, 0, 0), INK)
		end
	end
	if tier == 2 then
		-- Martillo: los ojos van en las puntas
		k.Add(body, v3(9, 1.1, 2.1), at(0, 0.7, -5.4), top, HIDE)
		k.Add(body, v3(7, 1.3, 1.3), at(0, 0.7, -5.2), shade, HIDE)
		eyes(k, body, v3(0, 0.9, -6.4), 3.8, 0.9, shade)
	else
		eyes(k, body, v3(0, 1.4, -4.6), 1.6, 0.95, shade)
	end
	local tail = k.Bone("Tail", at(0, -0.7, 5.2))
	k.Add(tail, v3(1.6, 1.8, 3.4), at(0, 0, 1.2), top, HIDE)
	k.Add(tail, v3(0.6, 4, 1.6), at(0, 1.4, 3) * turn(-0.5, 0, 0), shade, HIDE)
	k.Add(tail, v3(0.6, 2.6, 1.4), at(0, -0.9, 2.8) * turn(0.5, 0, 0), shade, HIDE)
	if variant.Trait == "Armored" then
		-- Coraza de chapa remachada
		for index = 0, 2 do
			local plate = at(0, 2.1 - index * 0.12, -2.2 + index * 2.4)
			k.Add(body, v3(4.3, 0.5, 2.2), plate, rgb(142, 84, 56), RUST)
			k.Add(body, v3(5.2, 1.4, 1.8), plate * at(0, -0.9, 0), rgb(110, 68, 50), RUST)
		end
	end
	table.insert(k.Puppet.Weak, { Offset = v3(0, 2.4, 0.5) * k.Scale, Radius = 2.2 * k.Scale })
	k.Puppet.Height = 6 * k.Scale
end

function builders.piranha(k, variant)
	local main, accent = variant.Body, variant.Accent
	local shade = dark(main, 0.28)
	local body = k.Bone("Body", at(0, 1.9, 0))
	k.Add(body, v3(1.7, 2.1, 2.7), at(0, 0.1, 0.1), main, HIDE)
	k.Add(body, v3(1.3, 2.7, 1.9), at(0, 0.1, 0.2), dark(main, 0.08), HIDE)
	k.Add(body, v3(1.5, 0.8, 2.2), at(0, -0.95, 0), accent, SKIN)
	-- Mandíbula salida, con los dientes de abajo por fuera
	k.Add(body, v3(1.4, 0.6, 0.9), at(0, -0.3, -1.3), rgb(92, 32, 40), SKIN)
	k.Add(body, v3(1.6, 0.5, 1.4), at(0, -0.8, -1.5) * turn(0.18, 0, 0), shade, HIDE)
	for index = -1, 1 do
		k.Add(body, v3(0.36, 0.44, 0.3), at(index * 0.46, 0, -1.72) * turn(HALF, 0, 0), IVORY, WEDGE)
		k.Add(body, v3(0.36, 0.56, 0.3), at(index * 0.5, -0.36, -2.06), IVORY, WEDGE)
	end
	eyes(k, body, v3(0, 0.72, -1.3), 0.56, 0.66, shade)
	k.Add(body, v3(0.3, 1.3, 1.7), at(0, 1.8, 0.4), accent, HIDE_WEDGE)
	for _, side in { -1, 1 } do
		local fin = k.Bone(if side < 0 then "FinL" else "FinR", at(side * 0.9, 1.8, 0))
		k.Add(fin, v3(1.6, 0.18, 1.2), at(side * 0.7, 0, 0.1) * turn(0, side * -0.25, 0), accent, SKIN)
	end
	local tail = k.Bone("Tail", at(0, 1.9, 1.5))
	k.Add(tail, v3(0.6, 1, 0.8), at(0, 0, 0.1), shade, HIDE)
	k.Add(tail, v3(0.26, 2.2, 1), at(0, 0, 0.9), accent, SKIN)
	if variant.Trait == "Explode" then
		-- Lleva el petardo atado al lomo
		k.Add(body, v3(0.6, 0.6, 1.7), at(0, 1.5, 0.3), rgb(150, 46, 42), CLOTH)
		k.Add(body, v3(0.1, 0.7, 0.1), at(0, 1.9, -0.6) * turn(-0.5, 0, 0), rgb(172, 146, 104))
		k.Add(body, v3(0.3, 0.3, 0.3), at(0, 2.2, -0.8) * turn(EIGHTH, 0, EIGHTH), EMBER, NEON)
	end
	k.Puppet.Height = 4.4 * k.Scale
end

function builders.medusa(k, variant)
	local body = k.Bone("Body", at(0, 0.9, 0))
	local jelly = { Material = M.Glass, Transparency = 0.22, Shadow = true } :: Make.Look
	octagon(k, body, v3(4.3, 1.7, 4.3), at(0, 0.1, 0), variant.Body, jelly)
	octagon(k, body, v3(2.9, 1, 2.9), at(0, 1.3, 0), variant.Body, jelly)
	k.Add(body, v3(2, 1.5, 2), at(0, 0.3, 0) * turn(0, 0.4, 0), dark(variant.Accent, 0.5), NEON)
	octagon(k, body, v3(4.7, 0.5, 4.7), at(0, -0.9, 0), variant.Accent, CLOTH)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.44, 0.7, 0.14), at(side * 0.8, 0.1, -2.2), INK)
	end
	for index = 0, 5 do
		local angle = index / 6 * TAU
		local arm = k.Bone("Arm" .. index, at(math.cos(angle) * 1.8, -0.4, math.sin(angle) * 1.8))
		k.Add(arm, v3(0.5, 2.2, 0.5), at(0, -1.2, 0), dark(variant.Body, 0.15), SKIN)
		k.Add(arm, v3(0.32, 1.9, 0.32), at(0, -3.1, 0), variant.Accent, SKIN)
	end
	k.Puppet.Height = 5 * k.Scale
end

-- Muñeco neutro con un "?": el nombre y el aspecto del mini jefe están por decidir.
function builders.minijefe(k, variant)
	local body = k.Bone("Body", CFrame.identity)
	local grey, water = variant.Body, variant.Accent
	k.Add(body, v3(6.4, 9, 4.6), at(0, 5.2, 0), dark(grey, 0.07), ROCK)
	k.Add(body, v3(4.6, 9.3, 6.4), at(0, 5.3, 0), grey, ROCK)
	k.Add(body, v3(3.9, 5, 0.5), at(0, 4.4, -3.2), grey:Lerp(IVORY, 0.4), STONE)
	eyes(k, body, v3(0, 8.3, -3.3), 1.15, 1.5)
	-- Surtidor en la coronilla: de ahí sale el agua.
	octagon(k, body, v3(2.2, 1.6, 2.2), at(0, 10.4, 0), dark(grey, 0.2), STONE)
	k.Add(body, v3(1.6, 0.4, 1.6), at(0, 11.2, 0), dark(water, 0.45), NEON)
	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", at(side * 3.2, 6.4, 0))
		k.Add(arm, v3(1.6, 4.4, 1.6), at(side * 0.6, -1.9, 0), dark(grey, 0.12), ROCK)
	end
	local plate = k.Add(body, v3(3.9, 4.4, 0.2), at(0, 4.4, -3.5), IVORY, { Transparency = 1 })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0.4
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	local mark = Instance.new("TextLabel")
	mark.Size = UDim2.fromScale(1, 1)
	mark.BackgroundTransparency = 1
	mark.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
	mark.Text = "?"
	mark.TextScaled = true
	mark.TextColor3 = rgb(62, 66, 78)
	mark.Parent = gui
	gui.Parent = plate
	table.insert(k.Puppet.Weak, { Offset = v3(0, 8.4, -1.6) * k.Scale, Radius = 2.1 * k.Scale })
	k.Puppet.Height = 13 * k.Scale
end

-- Las ocho patas de una araña, de delante a atrás: Leg1L, Leg1R, Leg2L... Cada una sube hasta la rodilla y baja
-- en punta hasta el suelo. `hip` = dónde se enganchan (X hacia el lado, Y de alto); `reach` = lo que se abren.
local LEG_AIMS = { 0.92, 0.32, -0.3, -0.86 }
local function spiderLegs(k: Kit, hip: Vector3, reach: number, thick: number, color: Color3, knee: Color3?)
	for index, aim in LEG_AIMS do
		for _, side in { -1, 1 } do
			local spot = at(side * hip.X, hip.Y, hip.Z + (index - 2.5) * 0.7) * turn(0, side * aim, 0)
			local leg = k.Bone("Leg" .. index .. (if side < 0 then "L" else "R"), spot)
			local up, out = hip.Y * 0.78, reach * 0.48
			local thigh, shin = math.sqrt(up * up + out * out), v3(reach - out, hip.Y + up, 0)
			k.Add(
				leg,
				v3(thigh + thick * 0.6, thick, thick * 1.1),
				at(side * out / 2, up / 2, 0) * turn(0, 0, side * math.atan2(up, out)),
				color,
				ROCK
			)
			k.Add(
				leg,
				v3(thick * 0.8, shin.Magnitude, thick * 0.86),
				at(side * (out + shin.X / 2), up - shin.Y / 2, 0) * turn(0, 0, side * math.atan2(shin.X, shin.Y)),
				dark(color, 0.3),
				STONE
			)
			if knee then
				k.Add(
					leg,
					v3(thick * 1.16, thick * 1.16, thick * 1.3),
					at(side * out, up, 0) * turn(0, 0, EIGHTH),
					knee,
					STONE
				)
			end
		end
	end
end

local function spider(k: Kit, variant: MonsterConfig.Variant)
	local main, mark = variant.Body, variant.Accent
	local shade = dark(main, 0.28)
	local body = k.Bone("Body", at(0, 2, 0))
	k.Add(body, v3(2.3, 1.2, 2.5), at(0, 0, -0.5), main, FUR)
	k.Add(body, v3(1.8, 1.2, 1.3), at(0, 0.05, -2.1), shade, FUR)
	eyes(k, body, v3(0, 0.3, -2.8), 0.5, 0.66, shade)
	for _, side in { -1, 1 } do
		k.Add(body, v3(0.3, 0.3, 0.12), at(side * 0.28, 0.8, -2.74), mark)
		k.Add(body, v3(0.4, 0.95, 0.4), at(side * 0.42, -0.72, -2.65) * turn(-0.25, 0, side * -0.12), IVORY, STONE)
	end
	local belly = k.Bone("Belly", at(0, 2.2, 0.8))
	octagon(k, belly, v3(3, 2.4, 3.2), at(0, 0.5, 1.6) * turn(0.16, 0, 0), main, FUR)
	k.Add(belly, v3(1.9, 0.5, 2), at(0, 1.8, 1.5) * turn(0.16, 0, 0), shade, FUR)
	k.Add(belly, v3(1.1, 0.24, 1.1), at(0, 2.12, 0.95) * turn(0.16, EIGHTH, 0), mark, CLOTH)
	k.Add(belly, v3(0.8, 0.24, 0.8), at(0, 1.96, 2.05) * turn(0.16, EIGHTH, 0), mark, CLOTH)
	spiderLegs(k, v3(0.95, 2, -0.3), 3.6, 0.46, main)
	table.insert(k.Puppet.Weak, { Offset = v3(0, 2.3, -2.4) * k.Scale, Radius = 1.15 * k.Scale })
	k.Puppet.Height = 5.4 * k.Scale
end

function builders.arana(k, variant)
	spider(k, variant)
end

function builders.aranita(k, variant)
	spider(k, variant)
end

-- La Viuda Coronada. El casco (bronce, coral y aletas) le tapa la cabeza; su visor se enciende antes del láser.
-- El punto débil es la barriga, con su reloj de arena rojo: solo queda a la vista cuando se alza a descansar.
function builders.viuda(k, variant)
	local main, blood = variant.Body, variant.Accent
	local shade = dark(main, 0.35)
	local bronze, patina = rgb(148, 112, 66), rgb(70, 104, 100)
	local coral, gold = rgb(172, 88, 80), rgb(196, 152, 64)

	local body = k.Bone("Body", at(0, 2.7, 0))
	octagon(k, body, v3(2.9, 1.7, 3), at(0, 0, -0.5), main, HIDE)
	k.Add(body, v3(1.5, 0.5, 1.9), at(0, 1, -0.4), shade, SKIN)

	local belly = k.Bone("Belly", at(0, 2.9, 0.9))
	octagon(k, belly, v3(4, 3.2, 4), at(0, 0.6, 2.2), main, HIDE)
	k.Add(belly, v3(2.8, 0.7, 2.9), at(0, 2.4, 2.1), shade, HIDE)
	k.Add(belly, v3(3, 0.6, 3), at(0, -1.2, 2.2), shade, SKIN)
	k.Add(belly, v3(1, 1, 0.8), at(0, 0.3, 4.4), shade, SKIN)
	-- Reloj de arena, a escalones, por debajo
	for index, wide in { 2, 1.25, 0.6, 1.25, 2 } do
		k.Add(belly, v3(wide, 0.24, 0.56), at(0, -1.56, 1.1 + index * 0.52 - 0.46), rgb(218, 52, 46), CLOTH)
	end

	local head = k.Bone("Head", at(0, 2.9, -2.1))
	octagon(k, head, v3(2.7, 2.7, 2.4), at(0, 0.3, -0.5), bronze, METAL, true)
	k.Add(head, v3(0.6, 2.9, 2.9), at(0, 0.2, -1.8) * turn(0, HALF / 2, 0), patina, DISC)
	k.Add(head, v3(0.3, 2.2, 2.2), at(0, 0.2, -2.05) * turn(0, HALF / 2, 0), INK, PORTHOLE)
	table.insert(k.Puppet.Lamps, k.Puppet.Pieces[#k.Puppet.Pieces])
	for _, side in { -1, 1 } do
		-- Ojos tras el visor, quijadas, coral y aletas
		k.Add(head, v3(0.7, 0.3, 0.1), at(side * 0.46, 0.3, -2.2) * turn(0, 0, side * 0.42), blood)
		k.Add(head, v3(0.6, 1.1, 0.6), at(side * 0.55, -1.3, -1.25) * turn(-0.2, 0, side * -0.1), shade, SKIN)
		k.Add(head, v3(0.34, 0.9, 0.34), at(side * 0.48, -2.05, -1.35) * turn(-0.1, 0, side * -0.2), IVORY, STONE)
		k.Add(head, v3(0.56, 2.1, 0.56), at(side * 1.75, 1.35, -0.4) * turn(0, 0, side * -0.7), coral, STONE)
		k.Add(head, v3(0.46, 1.7, 0.46), at(side * 2.45, 2.6, -0.4) * turn(0, 0, side * 0.1), coral, STONE)
		k.Add(head, v3(0.38, 1.1, 0.38), at(side * 1.75, 2.45, -0.4) * turn(0, 0, side * 0.35), coral, STONE)
		k.Add(head, v3(0.22, 2, 2.2), at(side * 1.7, 0, 0.6) * turn(0, side * 0.55, 0), patina, CLOTH)
	end
	-- Corona: cinco puntas, más altas hacia el centro
	for index = -2, 2 do
		local tall = 2 - math.abs(index) * 0.42
		k.Add(
			head,
			v3(0.44, tall, 0.44),
			at(index * 0.56, 1.5 + tall / 2 - math.abs(index) * 0.16, -0.7) * turn(-0.12, EIGHTH, index * -0.14),
			gold,
			METAL
		)
	end
	k.Add(head, v3(0.6, 0.6, 0.3), at(0, 1.75, -1.55) * turn(0, 0, EIGHTH), blood, GLASS)

	spiderLegs(k, v3(1.25, 2.7, -0.4), 5.2, 0.62, main, blood)
	table.insert(k.Puppet.Weak, { Offset = v3(0, 2.3, -0.7) * k.Scale, Radius = 2.2 * k.Scale, Poses = { Pose.Rest } })
	k.Puppet.Height = 7.6 * k.Scale
end

-- Telaraña alrededor de alguien: seis hilos hasta el suelo y dos vueltas que los cosen.
function builders.tela(k, variant)
	local body = k.Bone("Body", CFrame.identity)
	local silk, thin = variant.Body, 0.2
	local top = v3(0, 6.6, 0)
	local function strand(from: Vector3, to: Vector3)
		k.Add(body, v3(thin, thin, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), silk)
	end
	local function around(index: number, share: number): Vector3
		local angle = index / 6 * TAU
		return top:Lerp(v3(math.cos(angle) * 3.6, 0.2, math.sin(angle) * 3.6), share)
	end
	for index = 1, 6 do
		strand(top, around(index, 1))
		strand(around(index, 0.42), around(index + 1, 0.42))
		strand(around(index, 0.72), around(index + 1, 0.72))
	end
	k.Puppet.Height = 7
end

function builders.muneco(k, variant)
	local body = k.Bone("Body", CFrame.identity)
	local straw = variant.Body
	k.Add(body, v3(3.2, 0.4, 0.8), at(0, 0.2, 0), TIMBER, WOOD)
	k.Add(body, v3(0.8, 0.4, 3.2), at(0, 0.2, 0), dark(TIMBER, 0.15), WOOD)
	k.Add(body, v3(0.6, 2.4, 0.6), at(0, 1.3, 0), TIMBER, WOOD)
	k.Add(body, v3(5, 0.5, 0.5), at(0, 3.9, 0.1), TIMBER, WOOD)
	octagon(k, body, v3(2.3, 2.8, 1.9), at(0, 3.2, 0), straw, FUR)
	k.Add(body, v3(2.7, 0.26, 2.3), at(0, 2.5, 0), rgb(110, 84, 58), CLOTH)
	-- Diana pintada
	for index, tone in { IVORY, variant.Accent, IVORY } do
		k.Add(
			body,
			v3(0.12, 2 - (index - 1) * 0.68, 2 - (index - 1) * 0.68),
			at(0, 3.3, -1.36 - index * 0.04) * turn(0, HALF / 2, 0),
			tone,
			{ Shape = Enum.PartType.Cylinder, Material = M.Wood }
		)
	end
	local head = k.Bone("Head", at(0, 5.6, 0))
	k.Add(head, v3(1.8, 1.8, 1.7), CFrame.identity, straw:Lerp(IVORY, 0.2), FUR)
	k.Add(head, v3(2, 0.24, 1.9), at(0, -0.8, 0), rgb(110, 84, 58), CLOTH)
	-- Ojos de botón y boca cosida
	for _, side in { -1, 1 } do
		k.Add(head, v3(0.4, 0.4, 0.1), at(side * 0.42, 0.16, -0.88) * turn(0, 0, EIGHTH), INK)
		k.Add(head, v3(0.1, 0.34, 0.08), at(side * 0.3, -0.38, -0.88), INK)
	end
	k.Add(head, v3(1, 0.1, 0.08), at(0, -0.38, -0.88), INK)
	octagon(k, head, v3(2.6, 0.2, 2.6), at(0, 0.9, 0), rgb(178, 150, 100), CLOTH)
	k.Add(head, v3(1.5, 0.9, 1.5), at(0, 1.35, 0), rgb(168, 140, 92), CLOTH)
	table.insert(k.Puppet.Weak, { Offset = v3(0, 5.6, 0), Radius = 1.15 })
	k.Puppet.Height = 7.6
end

local function custom(species: string, scale: number): Puppet?
	local found = Make.asset("Monstruos", species)
	if not found then
		return nil
	end
	local model = found:Clone()
	model:ScaleTo(model:GetScale() * scale)
	local bone: Bone = { Pivot = CFrame.identity, Pose = CFrame.identity, World = nil }
	local pivot = model:GetPivot()
	local pieces: { Piece }, parts: { BasePart } = {}, {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			table.insert(
				pieces,
				{ Part = part, Bone = bone, Offset = pivot:ToObjectSpace(part.CFrame), Color = part.Color }
			)
			table.insert(parts, part)
		end
	end
	local size = model:GetExtentsSize()
	return {
		Model = model,
		Pieces = pieces,
		Parts = parts,
		Bones = { Body = bone },
		Weak = {},
		Body = {},
		Span = nil,
		Lamps = {},
		Height = size.Y + 1,
	}
end

function MonsterModels.create(species: string, tier: number, scale: number): Puppet
	local def = MonsterConfig.Species[species]
	local variant = def.Variants[math.clamp(tier, 1, #def.Variants)]
	local puppet = custom(species, scale)
	if puppet then
		return puppet
	end
	local k = Sculpt.kit(scale)
	local build = builders[species] or Bosses.Build[species]
	build(k, variant, tier)
	return k.Puppet
end

return MonsterModels
