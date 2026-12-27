--!strict
-- Bichos genéricos hechos con piezas y "huesos" muy simples que MonsterView anima por código.
--
-- Para usar un modelo de verdad: pon un Model en Assets/Monstruos con el Id de la especie como
-- nombre (cangrejo, planta, coquero, tiburon, piranha, medusa, minijefe, reycangrejo, muneco), con su
-- PrimaryPart y mirando hacia -Z. El origen del modelo (pivote) debe quedar a ras de suelo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local BALL = { Shape = Enum.PartType.Ball } :: Make.Look
local ROUND = { Ellipsoid = true, Shadow = true } :: Make.Look
local SOFT = { Ellipsoid = true } :: Make.Look
local WEDGE = { Shape = Enum.PartType.Wedge } :: Make.Look
local NEON = { Material = Enum.Material.Neon } :: Make.Look
local WHITE, BLACK = rgb(255, 255, 255), rgb(30, 30, 48)

export type Bone = { Pivot: CFrame, Pose: CFrame }
export type Piece = { Part: BasePart, Bone: Bone, Offset: CFrame, Color: Color3 }
export type Puppet = {
	Model: Model,
	Pieces: { Piece },
	Parts: { BasePart },
	Bones: { [string]: Bone },
	Weak: { Offset: Vector3, Radius: number }?, -- punto débil: disparos con premio
	Height: number, -- hasta dónde llega (para el cartel de vida)
}

local MonsterModels = {}

type Kit = {
	Puppet: Puppet,
	Scale: number,
	Bone: (name: string, pivot: CFrame) -> Bone,
	Add: (bone: Bone, size: Vector3, cframe: CFrame, color: Color3, look: Make.Look?) -> Part,
}

local function kit(scale: number): Kit
	local model = Instance.new("Model")
	model.Name = "Bicho"
	local puppet: Puppet = { Model = model, Pieces = {}, Parts = {}, Bones = {}, Weak = nil, Height = 6 }
	return {
		Puppet = puppet,
		Scale = scale,
		Bone = function(name, pivot)
			local bone: Bone = { Pivot = pivot.Rotation + pivot.Position * scale, Pose = CFrame.identity }
			puppet.Bones[name] = bone
			return bone
		end,
		Add = function(bone, size, cframe, raw, look)
			local glows = look ~= nil and look.Material == Enum.Material.Neon
			local color = if glows then raw else Make.mute(raw)
			local part = Make.part(model, size * scale, CFrame.identity, color, look)
			table.insert(puppet.Pieces, {
				Part = part,
				Bone = bone,
				Offset = cframe.Rotation + cframe.Position * scale,
				Color = color,
			})
			table.insert(puppet.Parts, part)
			return part
		end,
	}
end

local function eyes(k: Kit, bone: Bone, at: Vector3, gap: number, size: number, angry: boolean?)
	for _, side in { -1, 1 } do
		local spot = at + Vector3.new(side * gap, 0, 0)
		k.Add(bone, Vector3.one * size, CFrame.new(spot), WHITE, BALL)
		k.Add(bone, Vector3.one * size * 0.52, CFrame.new(spot + Vector3.new(0, 0, -size * 0.36)), BLACK, BALL)
		if angry then
			k.Add(
				bone,
				Vector3.new(size * 1.2, size * 0.26, size * 0.4),
				CFrame.new(spot + Vector3.new(0, size * 0.52, -size * 0.3)) * CFrame.Angles(0, 0, side * 0.45),
				BLACK
			)
		end
	end
end

type Builder = (Kit, MonsterConfig.Variant, number) -> ()
local builders: { [string]: Builder } = {}

local function crab(k: Kit, variant: MonsterConfig.Variant, tier: number, king: boolean)
	local body = k.Bone("Body", CFrame.new(0, 2.1, 0))
	local main, light = variant.Body, variant.Accent
	k.Add(body, Vector3.new(5.6, 2.9, 4.3), CFrame.identity, main, ROUND)
	k.Add(body, Vector3.new(4.6, 1.7, 3.6), CFrame.new(0, -0.7, -0.35), light, SOFT)
	for _, spot in { Vector3.new(-1.3, 1.1, 0.7), Vector3.new(1.4, 1, 0.9), Vector3.new(0.1, 1.3, 1.1) } do
		k.Add(body, Vector3.new(0.9, 0.4, 0.9), CFrame.new(spot), light, SOFT)
	end
	-- Ojos con antenas
	for _, side in { -1, 1 } do
		k.Add(body, Vector3.new(0.34, 1.3, 0.34), CFrame.new(side * 0.85, 1.7, -1.2), main)
	end
	eyes(k, body, Vector3.new(0, 2.5, -1.25), 0.85, 1.15, true)
	k.Add(body, Vector3.new(1.3, 0.28, 0.3), CFrame.new(0, 0.05, -2.12), BLACK)
	-- Pinzas
	for _, side in { -1, 1 } do
		local name = if side < 0 then "ClawL" else "ClawR"
		local claw = k.Bone(name, CFrame.new(side * 2.5, 2.3, -1.3))
		k.Add(
			claw,
			Vector3.new(0.7, 0.7, 1.5),
			CFrame.new(side * 0.35, 0, -0.5) * CFrame.Angles(0, side * -0.5, 0),
			light
		)
		k.Add(claw, Vector3.new(1.9, 1.7, 2.3), CFrame.new(side * 0.9, 0.15, -1.9), main, ROUND)
		k.Add(
			claw,
			Vector3.new(0.7, 0.8, 1.7),
			CFrame.new(side * 0.9 - 0.5, 0.35, -3.1) * CFrame.Angles(0, -0.25, 0),
			main,
			WEDGE
		)
		k.Add(
			claw,
			Vector3.new(0.7, 0.8, 1.5),
			CFrame.new(side * 0.9 + 0.5, 0.25, -3) * CFrame.Angles(0, 0.25, 0),
			light,
			WEDGE
		)
	end
	-- Patas
	for index = 1, 3 do
		for _, side in { -1, 1 } do
			local leg = k.Bone(
				"Leg" .. index .. (if side < 0 then "L" else "R"),
				CFrame.new(side * 2.2, 1.7, -0.9 + index * 0.75)
			)
			k.Add(
				leg,
				Vector3.new(1.7, 0.42, 0.42),
				CFrame.new(side * 0.75, 0.15, 0) * CFrame.Angles(0, 0, side * 0.35),
				main
			)
			k.Add(
				leg,
				Vector3.new(0.38, 1.9, 0.38),
				CFrame.new(side * 1.6, -0.65, 0) * CFrame.Angles(0, 0, side * 0.22),
				light
			)
		end
	end
	if variant.Trait == "Split" then
		-- Musgo y setas
		for _, spot in { Vector3.new(-0.9, 1.45, 0.4), Vector3.new(0.9, 1.4, 0.5) } do
			k.Add(body, Vector3.new(0.3, 0.7, 0.3), CFrame.new(spot), WHITE)
			k.Add(
				body,
				Vector3.new(1.1, 0.6, 1.1),
				CFrame.new(spot + Vector3.new(0, 0.45, 0)),
				rgb(255, 110, 130),
				SOFT
			)
		end
	elseif variant.Trait == "Explode" then
		for _, spot in { Vector3.new(-1.2, 1.15, 0.2), Vector3.new(1.1, 1.2, 0.5), Vector3.new(0, 1.25, 1.2) } do
			k.Add(
				body,
				Vector3.new(0.8, 0.8, 0.8),
				CFrame.new(spot) * CFrame.Angles(0.6, 0.4, 0.8),
				rgb(255, 150, 40),
				NEON
			)
		end
	end
	if king then
		local gold = rgb(255, 215, 70)
		k.Add(body, Vector3.new(2.6, 0.7, 2.2), CFrame.new(0, 1.55, 0.55), gold, { Material = Enum.Material.Metal })
		for index = 0, 4 do
			local x = (index - 2) * 0.58
			k.Add(
				body,
				Vector3.new(0.42, 1, 0.42),
				CFrame.new(x, 2.1 + (if index == 2 then 0.25 else 0), -0.35),
				gold,
				NEON
			)
		end
		k.Add(
			body,
			Vector3.one * 0.55,
			CFrame.new(0, 1.6, -0.62),
			rgb(255, 80, 120),
			{ Shape = Enum.PartType.Ball, Material = Enum.Material.Neon }
		)
		-- Capa
		k.Add(body, Vector3.new(3.6, 0.3, 2.6), CFrame.new(0, 0.5, 2.2) * CFrame.Angles(-0.7, 0, 0), rgb(190, 40, 80))
	end
	k.Puppet.Weak = { Offset = Vector3.new(0, 4.55, -1.25) * k.Scale, Radius = 1.35 * k.Scale }
	k.Puppet.Height = (if king then 5.6 else 5.2) * k.Scale
	return tier
end

function builders.cangrejo(k, variant, tier)
	crab(k, variant, tier, false)
end

function builders.reycangrejo(k, variant, tier)
	crab(k, variant, tier, true)
end

function builders.planta(k, variant)
	local stem = k.Bone("Body", CFrame.new(0, 0, 0))
	local head = k.Bone("Head", CFrame.new(0, 5, 0))
	local green, petal = variant.Body, variant.Accent
	k.Add(stem, Vector3.new(4.4, 1.5, 4.4), CFrame.new(0, 0.4, 0), rgb(120, 86, 60), ROUND)
	for index = 0, 4 do
		local cf = CFrame.Angles(0, index / 5 * math.pi * 2, 0)
		k.Add(stem, Vector3.new(1.5, 0.3, 3.4), cf * CFrame.new(0, 1.1, -2) * CFrame.Angles(0.35, 0, 0), green, SOFT)
	end
	k.Add(stem, Vector3.new(0.95, 2.6, 0.95), CFrame.new(0, 2, 0.35) * CFrame.Angles(0.2, 0, 0), green)
	k.Add(stem, Vector3.new(0.85, 2.3, 0.85), CFrame.new(0, 4, 0.3) * CFrame.Angles(-0.22, 0, 0), green)
	for index = 0, 7 do
		local angle = index / 8 * math.pi * 2
		k.Add(
			head,
			Vector3.new(1.5, 2.5, 0.5),
			CFrame.new(math.cos(angle) * 1.95, math.sin(angle) * 1.95, 0.25) * CFrame.Angles(0, 0, angle - math.pi / 2),
			if index % 2 == 0 then petal else petal:Lerp(WHITE, 0.35),
			SOFT
		)
	end
	k.Add(head, Vector3.new(3.4, 3.4, 2.6), CFrame.new(0, 0, -0.2), green:Lerp(WHITE, 0.15), ROUND)
	eyes(k, head, Vector3.new(0, 0.85, -1.15), 0.72, 0.85, true)
	-- Trompetilla
	k.Add(
		head,
		Vector3.new(1.5, 1.6, 1.6),
		CFrame.new(0, -0.5, -1.6) * CFrame.Angles(0, math.pi / 2, 0),
		petal,
		{ Shape = Enum.PartType.Cylinder }
	)
	k.Add(
		head,
		Vector3.new(0.3, 2.1, 2.1),
		CFrame.new(0, -0.5, -2.35) * CFrame.Angles(0, math.pi / 2, 0),
		petal:Lerp(WHITE, 0.4),
		{ Shape = Enum.PartType.Cylinder }
	)
	k.Add(
		head,
		Vector3.new(0.34, 1.4, 1.4),
		CFrame.new(0, -0.5, -2.4) * CFrame.Angles(0, math.pi / 2, 0),
		BLACK,
		{ Shape = Enum.PartType.Cylinder }
	)
	k.Puppet.Weak = { Offset = Vector3.new(0, 5, -0.6) * k.Scale, Radius = 1.9 * k.Scale }
	k.Puppet.Height = 8 * k.Scale
end

function builders.coquero(k, variant)
	local fur, face = variant.Body, variant.Accent
	local body = k.Bone("Body", CFrame.new(0, 2.3, 0))
	k.Add(body, Vector3.new(2.7, 2.9, 2.3), CFrame.identity, fur, ROUND)
	k.Add(body, Vector3.new(1.9, 2.1, 1.2), CFrame.new(0, -0.1, -0.75), face, SOFT)
	local head = k.Bone("Head", CFrame.new(0, 4.3, -0.2))
	k.Add(head, Vector3.new(2.7, 2.5, 2.4), CFrame.identity, fur, ROUND)
	k.Add(head, Vector3.new(2.1, 1.7, 1.1), CFrame.new(0, -0.15, -0.85), face, SOFT)
	eyes(k, head, Vector3.new(0, 0.3, -1.2), 0.5, 0.66, true)
	k.Add(head, Vector3.new(1, 0.22, 0.2), CFrame.new(0, -0.6, -1.36), BLACK)
	for _, side in { -1, 1 } do
		k.Add(head, Vector3.new(0.9, 1, 0.5), CFrame.new(side * 1.4, 0.2, 0), face, SOFT)
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", CFrame.new(side * 1.35, 3.1, 0))
		k.Add(
			arm,
			Vector3.new(0.72, 2.3, 0.72),
			CFrame.new(side * 0.35, -0.95, 0) * CFrame.Angles(0, 0, side * 0.25),
			fur
		)
		k.Add(arm, Vector3.one * 1, CFrame.new(side * 0.65, -2.1, 0), face, BALL)
		local leg = k.Bone(if side < 0 then "LegL" else "LegR", CFrame.new(side * 0.75, 1.2, 0))
		k.Add(leg, Vector3.new(0.8, 1.4, 0.8), CFrame.new(0, -0.5, 0), fur)
		k.Add(leg, Vector3.new(0.95, 0.5, 1.4), CFrame.new(0, -1, -0.3), face, SOFT)
	end
	-- Coco en la mano
	local right = k.Puppet.Bones.ArmR
	k.Add(
		right,
		Vector3.one * 1.5,
		CFrame.new(0.65, -2.7, -0.4),
		if variant.Trait == "Fire" then rgb(255, 130, 40) else rgb(120, 78, 50),
		{
			Shape = Enum.PartType.Ball,
			Material = if variant.Trait == "Fire" then Enum.Material.Neon else Enum.Material.SmoothPlastic,
		}
	)
	local tail = k.Bone("Tail", CFrame.new(0, 1.6, 1))
	for index = 1, 4 do
		k.Add(
			tail,
			Vector3.new(0.4, 0.4, 0.9),
			CFrame.new(0, (index - 1) ^ 1.6 * 0.32, index * 0.6) * CFrame.Angles(index * 0.32, 0, 0),
			fur
		)
	end
	k.Puppet.Weak = { Offset = Vector3.new(0, 4.3, -0.3) * k.Scale, Radius = 1.35 * k.Scale }
	k.Puppet.Height = 6.4 * k.Scale
end

function builders.tiburon(k, variant, tier)
	local top, belly = variant.Body, variant.Accent
	local body = k.Bone("Body", CFrame.new(0, -0.7, 0))
	k.Add(body, Vector3.new(5, 4.4, 12), CFrame.identity, top, ROUND)
	k.Add(body, Vector3.new(4.2, 3, 10.4), CFrame.new(0, -1, -0.4), belly, SOFT)
	k.Add(body, Vector3.new(0.7, 4.4, 3.6), CFrame.new(0, 3.1, 0.7) * CFrame.Angles(0.25, 0, 0), top, WEDGE)
	for _, side in { -1, 1 } do
		k.Add(
			body,
			Vector3.new(4, 0.5, 2.2),
			CFrame.new(side * 3.2, -0.7, -0.8) * CFrame.Angles(0, side * -0.5, side * -0.35),
			top
		)
	end
	if tier == 2 then
		k.Add(body, Vector3.new(9, 1.3, 2.2), CFrame.new(0, 0.6, -5), top, ROUND)
		eyes(k, body, Vector3.new(0, 0.9, -5.7), 3.8, 1.2, true)
	else
		eyes(k, body, Vector3.new(0, 1.1, -4.4), 1.6, 1.25, true)
	end
	-- Sonrisa con dientes
	k.Add(body, Vector3.new(3.4, 1.1, 1.6), CFrame.new(0, -0.6, -5.1), rgb(170, 40, 70), SOFT)
	for index = -2, 2 do
		k.Add(
			body,
			Vector3.new(0.5, 0.7, 0.4),
			CFrame.new(index * 0.62, -0.3, -5.75 + math.abs(index) * 0.22) * CFrame.Angles(0, 0, math.pi / 4),
			WHITE
		)
	end
	local tail = k.Bone("Tail", CFrame.new(0, -0.7, 5.2))
	k.Add(tail, Vector3.new(1.6, 1.9, 3.4), CFrame.new(0, 0, 0.8), top, SOFT)
	k.Add(tail, Vector3.new(0.6, 4, 1.6), CFrame.new(0, 1.3, 2.6) * CFrame.Angles(-0.5, 0, 0), top)
	k.Add(tail, Vector3.new(0.6, 2.6, 1.4), CFrame.new(0, -0.9, 2.4) * CFrame.Angles(0.5, 0, 0), top)
	if variant.Trait == "Armored" then
		for index = 0, 2 do
			k.Add(
				body,
				Vector3.new(4.6, 1.2, 2.2),
				CFrame.new(0, 1.7 - index * 0.2, -2.6 + index * 2.9),
				rgb(255, 160, 70),
				{
					Ellipsoid = true,
					Material = Enum.Material.Metal,
				}
			)
		end
	end
	k.Puppet.Weak = { Offset = Vector3.new(0, 2.4, 0.5) * k.Scale, Radius = 2.2 * k.Scale }
	k.Puppet.Height = 6 * k.Scale
end

function builders.piranha(k, variant)
	local body = k.Bone("Body", CFrame.new(0, 1.9, 0))
	k.Add(body, Vector3.new(2, 2.7, 3.2), CFrame.identity, variant.Body, ROUND)
	k.Add(body, Vector3.new(1.7, 1.7, 2.6), CFrame.new(0, -0.5, -0.2), variant.Accent, SOFT)
	eyes(k, body, Vector3.new(0, 0.7, -1.1), 0.62, 0.9, true)
	k.Add(body, Vector3.new(1.4, 0.7, 0.8), CFrame.new(0, -0.3, -1.4), rgb(150, 30, 60), SOFT)
	for index = -1, 1 do
		k.Add(
			body,
			Vector3.new(0.4, 0.45, 0.25),
			CFrame.new(index * 0.42, -0.08, -1.75) * CFrame.Angles(0, 0, math.pi / 4),
			WHITE
		)
		k.Add(
			body,
			Vector3.new(0.35, 0.4, 0.25),
			CFrame.new(index * 0.42 + 0.2, -0.6, -1.68) * CFrame.Angles(0, 0, math.pi / 4),
			WHITE
		)
	end
	k.Add(body, Vector3.new(0.3, 1.3, 1.6), CFrame.new(0, 1.6, 0.3) * CFrame.Angles(0.3, 0, 0), variant.Accent)
	for _, side in { -1, 1 } do
		local fin = k.Bone(if side < 0 then "FinL" else "FinR", CFrame.new(side * 0.9, 1.8, 0))
		k.Add(fin, Vector3.new(1.5, 0.22, 1.2), CFrame.new(side * 0.7, 0, 0.1), variant.Accent)
	end
	local tail = k.Bone("Tail", CFrame.new(0, 1.9, 1.5))
	k.Add(tail, Vector3.new(0.3, 2.1, 1.3), CFrame.new(0, 0, 0.6), variant.Accent)
	if variant.Trait == "Explode" then
		k.Add(body, Vector3.new(0.3, 0.9, 0.3), CFrame.new(0, 2.4, 0.4), WHITE)
		k.Add(
			body,
			Vector3.one * 0.6,
			CFrame.new(0, 2.9, 0.4),
			rgb(255, 200, 60),
			{ Shape = Enum.PartType.Ball, Material = Enum.Material.Neon }
		)
	end
	k.Puppet.Height = 4.4 * k.Scale
end

function builders.medusa(k, variant)
	local body = k.Bone("Body", CFrame.new(0, 0.9, 0))
	k.Add(body, Vector3.new(5.4, 3.9, 5.4), CFrame.identity, variant.Body, { Ellipsoid = true, Transparency = 0.2 })
	k.Add(
		body,
		Vector3.new(3, 2.2, 3),
		CFrame.new(0, 0.2, 0),
		variant.Accent,
		{ Ellipsoid = true, Material = Enum.Material.Neon }
	)
	k.Add(body, Vector3.new(5.7, 0.9, 5.7), CFrame.new(0, -1, 0), variant.Accent, SOFT)
	eyes(k, body, Vector3.new(0, 0.2, -2.5), 0.8, 0.9)
	k.Add(body, Vector3.new(0.7, 0.24, 0.2), CFrame.new(0, -0.55, -2.65), BLACK)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		local arm = k.Bone("Arm" .. index, CFrame.new(math.cos(angle) * 1.8, -0.4, math.sin(angle) * 1.8))
		k.Add(arm, Vector3.new(0.45, 2.4, 0.45), CFrame.new(0, -1.2, 0), variant.Body)
		k.Add(arm, Vector3.new(0.35, 1.8, 0.35), CFrame.new(0, -3, 0), variant.Accent)
	end
	k.Puppet.Height = 5 * k.Scale
end

-- Muñeco neutro con un "?": el nombre y el aspecto del mini jefe están por decidir.
function builders.minijefe(k, variant)
	local body = k.Bone("Body", CFrame.new(0, 0, 0))
	local grey, water = variant.Body, variant.Accent
	k.Add(body, Vector3.new(7.4, 10, 6.6), CFrame.new(0, 5.6, 0), grey, ROUND)
	k.Add(body, Vector3.new(5.6, 6.6, 1.6), CFrame.new(0, 4.6, -2.7), grey:Lerp(WHITE, 0.5), SOFT)
	eyes(k, body, Vector3.new(0, 8.1, -2.6), 1.35, 1.7)
	-- Surtidor en la coronilla: de ahí sale el agua.
	k.Add(body, Vector3.new(1.4, 2.4, 2.4), CFrame.new(0, 10.6, 0) * CFrame.Angles(0, 0, math.pi / 2), grey, {
		Shape = Enum.PartType.Cylinder,
	})
	k.Add(body, Vector3.new(0.5, 2, 2), CFrame.new(0, 11.4, 0) * CFrame.Angles(0, 0, math.pi / 2), water, {
		Shape = Enum.PartType.Cylinder,
		Material = Enum.Material.Neon,
	})
	for _, side in { -1, 1 } do
		local arm = k.Bone(if side < 0 then "ArmL" else "ArmR", CFrame.new(side * 3.2, 6.4, 0))
		k.Add(arm, Vector3.new(1.6, 4.6, 1.6), CFrame.new(side * 0.6, -2, 0), grey, SOFT)
	end
	local plate = k.Add(body, Vector3.new(4, 4, 0.2), CFrame.new(0, 4.6, -3.65), WHITE, { Transparency = 1 })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0.4
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 20
	local mark = Instance.new("TextLabel")
	mark.Size = UDim2.fromScale(1, 1)
	mark.BackgroundTransparency = 1
	mark.Font = Enum.Font.FredokaOne
	mark.Text = "?"
	mark.TextScaled = true
	mark.TextColor3 = rgb(86, 96, 120)
	mark.Parent = gui
	gui.Parent = plate
	k.Puppet.Weak = { Offset = Vector3.new(0, 8.4, -1.6) * k.Scale, Radius = 2.1 * k.Scale }
	k.Puppet.Height = 13 * k.Scale
end

function builders.muneco(k, variant)
	local body = k.Bone("Body", CFrame.new(0, 0, 0))
	local straw = variant.Body
	k.Add(body, Vector3.new(3, 0.8, 3), CFrame.new(0, 0.3, 0), rgb(140, 90, 58), SOFT)
	k.Add(body, Vector3.new(0.6, 2.4, 0.6), CFrame.new(0, 1.3, 0), rgb(190, 130, 80))
	k.Add(body, Vector3.new(2.9, 3, 2.2), CFrame.new(0, 3.2, 0), straw, ROUND)
	k.Add(
		body,
		Vector3.new(0.2, 1.9, 1.9),
		CFrame.new(0, 3.2, -1.05) * CFrame.Angles(0, math.pi / 2, 0),
		WHITE,
		{ Shape = Enum.PartType.Cylinder }
	)
	k.Add(
		body,
		Vector3.new(0.24, 1.25, 1.25),
		CFrame.new(0, 3.2, -1.08) * CFrame.Angles(0, math.pi / 2, 0),
		variant.Accent,
		{ Shape = Enum.PartType.Cylinder }
	)
	k.Add(
		body,
		Vector3.new(0.28, 0.6, 0.6),
		CFrame.new(0, 3.2, -1.1) * CFrame.Angles(0, math.pi / 2, 0),
		WHITE,
		{ Shape = Enum.PartType.Cylinder }
	)
	k.Add(body, Vector3.new(4.8, 0.55, 0.55), CFrame.new(0, 3.9, 0), rgb(190, 130, 80))
	local head = k.Bone("Head", CFrame.new(0, 5.6, 0))
	k.Add(head, Vector3.new(2.1, 2, 2), CFrame.identity, straw:Lerp(WHITE, 0.25), ROUND)
	eyes(k, head, Vector3.new(0, 0.15, -0.85), 0.45, 0.5)
	k.Add(head, Vector3.new(0.9, 0.2, 0.2), CFrame.new(0, -0.45, -0.95), BLACK)
	k.Add(head, Vector3.new(3.2, 0.35, 3.2), CFrame.new(0, 0.85, 0), rgb(255, 205, 90), SOFT)
	k.Add(head, Vector3.new(1.7, 1.3, 1.7), CFrame.new(0, 1.2, 0), rgb(255, 205, 90), SOFT)
	k.Puppet.Weak = { Offset = Vector3.new(0, 5.6, 0), Radius = 1.15 }
	k.Puppet.Height = 7.6
end

local function custom(species: string, scale: number): Puppet?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Monstruos")
	local found = folder and folder:FindFirstChild(species)
	if not found or not found:IsA("Model") or not found.PrimaryPart then
		return nil
	end
	local model = found:Clone()
	model:ScaleTo(model:GetScale() * scale)
	local bone: Bone = { Pivot = CFrame.identity, Pose = CFrame.identity }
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
	return { Model = model, Pieces = pieces, Parts = parts, Bones = { Body = bone }, Weak = nil, Height = size.Y + 1 }
end

function MonsterModels.create(species: string, tier: number, scale: number): Puppet
	local def = MonsterConfig.Species[species]
	local variant = def.Variants[math.clamp(tier, 1, #def.Variants)]
	local puppet = custom(species, scale)
	if puppet then
		return puppet
	end
	local k = kit(scale)
	builders[species](k, variant, tier)
	return k.Puppet
end

return MonsterModels
