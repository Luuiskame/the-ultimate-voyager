--!strict
-- Monta cualquier bicho con piezas y "huesos" muy simples que MonsterView anima por código. Los de siempre están en
-- Flotsam y los jefes con guion, en Bosses. Aquí van los demás: la Viuda y su tela, los secuaces y el muñeco.
--
-- Para usar un modelo de verdad: pon un Model en Assets/Monstruos con el Id de la especie como
-- nombre (cangrejo, planta, coquero, tiburon, piranha, medusa, arana, aranita, gallina, viuda, tela,
-- reycangrejo, piojito, muneco), con su PrimaryPart y mirando hacia -Z. El origen del modelo (pivote) debe quedar a
-- ras de suelo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local Bosses = require(script.Parent.Bosses)
local Flotsam = require(script.Parent.Flotsam)
local Make = require(script.Parent.Make)
local Sculpt = require(script.Parent.Sculpt)

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local M = Enum.Material
local EIGHTH, HALF, TAU = math.pi / 4, math.pi, math.pi * 2

local ROCK, STONE, FUR, CLOTH, HIDE, SKIN =
	Sculpt.ROCK, Sculpt.STONE, Sculpt.FUR, Sculpt.CLOTH, Sculpt.HIDE, Sculpt.SKIN
local METAL, WOOD, NEON, GLASS = Sculpt.METAL, Sculpt.WOOD, Sculpt.NEON, Sculpt.GLASS
local ROCK_WEDGE = Sculpt.ROCK_WEDGE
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
	local trinket = Flotsam.Build[species]
	local build = trinket or builders[species] or Bosses.Build[species]
	build(k, variant, tier)
	if trinket then
		local top = 0
		for _, piece in k.Puppet.Pieces do
			local size, spot = piece.Part.Size, piece.Bone.Pivot * piece.Offset
			-- Lo menudo no se ve de lejos, y mover piezas es lo que más cuesta. La luz se queda: es su cara.
			piece.Fine = piece.Part.Material ~= M.Neon and math.max(size.X, size.Y, size.Z) < 1.3 * scale
			local tall = math.abs(spot.RightVector.Y) * size.X
				+ math.abs(spot.UpVector.Y) * size.Y
				+ math.abs(spot.LookVector.Y) * size.Z
			top = math.max(top, spot.Y + tall / 2)
		end
		-- Su barra de vida, por encima de todo: también de lo que llevan de más en los niveles altos.
		k.Puppet.Height = math.max(k.Puppet.Height, top + 0.6 * scale)
	end
	return k.Puppet
end

return MonsterModels
