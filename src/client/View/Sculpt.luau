--!strict
-- Herramientas para dibujar bichos con piezas y "huesos". Las usan los de siempre (MonsterModels) y los jefes (Bosses).
-- Mismo aspecto que el mundo: bloques y cuñas con textura, y colores apagados.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local M = Enum.Material
local EIGHTH = math.pi / 4

local Sculpt = {}

Sculpt.ROCK = { Material = M.Slate, Shadow = true } :: Make.Look
Sculpt.STONE = { Material = M.Slate } :: Make.Look
Sculpt.FUR = { Material = M.Fabric, Shadow = true } :: Make.Look
Sculpt.CLOTH = { Material = M.Fabric } :: Make.Look
Sculpt.HIDE = { Material = M.Leather, Shadow = true } :: Make.Look
Sculpt.SKIN = { Material = M.Leather } :: Make.Look
Sculpt.METAL = { Material = M.Metal } :: Make.Look
Sculpt.RUST = { Material = M.CorrodedMetal } :: Make.Look
Sculpt.WOOD = { Material = M.Wood } :: Make.Look
Sculpt.PLANKS = { Material = M.WoodPlanks, Shadow = true } :: Make.Look
-- La cuña de Roblox: alta por detrás y en filo por delante, abajo.
Sculpt.WEDGE = { Shape = Enum.PartType.Wedge } :: Make.Look
Sculpt.HIDE_WEDGE = { Material = M.Leather, Shape = Enum.PartType.Wedge } :: Make.Look
Sculpt.ROCK_WEDGE = { Material = M.Slate, Shape = Enum.PartType.Wedge } :: Make.Look
Sculpt.CLOTH_WEDGE = { Material = M.Fabric, Shape = Enum.PartType.Wedge } :: Make.Look
Sculpt.METAL_WEDGE = { Material = M.Metal, Shape = Enum.PartType.Wedge } :: Make.Look
-- El Neon sale mucho más claro de lo que dice su color: por eso las brasas son oscuras.
Sculpt.NEON = { Material = M.Neon } :: Make.Look
Sculpt.GLASS = { Material = M.Glass } :: Make.Look
-- Disco: el eje va a lo largo de X, así que se gira para que mire al frente.
Sculpt.DISC = { Material = M.Metal, Shape = Enum.PartType.Cylinder } :: Make.Look
Sculpt.PORTHOLE = { Material = M.Glass, Shape = Enum.PartType.Cylinder } :: Make.Look

Sculpt.EMBER = rgb(196, 78, 22)
Sculpt.IVORY = rgb(226, 220, 202)
Sculpt.INK = rgb(28, 27, 32)
Sculpt.TIMBER = rgb(116, 84, 62)

local IVORY, INK, STONE = Sculpt.IVORY, Sculpt.INK, Sculpt.STONE

-- World = clavado en ese sitio del mundo, en vez de seguir al bicho.
export type Bone = { Pivot: CFrame, Pose: CFrame, World: CFrame? }
-- Fine = detalle menudo: de lejos no se dibuja (MonsterView).
export type Piece = { Part: BasePart, Bone: Bone, Offset: CFrame, Color: Color3, Fine: boolean? }
-- Un punto débil: disparos con premio. Con `Poses`, solo mientras esté en una de ellas; con `Bone`, va con ese hueso.
export type Weak = { Offset: Vector3, Radius: number, Poses: { number }?, Bone: string? }
export type Puppet = {
	Model: Model,
	Pieces: { Piece },
	Parts: { BasePart },
	Bones: { [string]: Bone },
	Weak: { Weak },
	-- Dónde se le puede dar, si no basta la esfera de su ficha (Radius): el Tragamares, que mide cien studs.
	Body: { { Bone: string, Offset: Vector3, Radius: number } },
	Span: number?, -- hasta dónde llega desde su centro, si es mucho más largo que alto
	Lamps: { Piece }, -- se encienden cuando va a disparar (el casco de la jefa)
	Height: number, -- hasta dónde llega (para el cartel de vida)
}
export type View = {
	Id: number,
	Holder: Instance,
	Species: string,
	Def: MonsterConfig.Species,
	Tier: number,
	Scale: number,
	Puppet: Puppet,
	Skin: Skin?, -- los jefes con guion (View/Bosses)
	Look: number, -- qué lleva puesto
	Gone: boolean, -- escondido: ni se dibuja ni se le puede dar
	Ready: boolean, -- ya llegó su primera posición
	Shown: boolean, -- el modelo ya está en el mundo, con sus piezas en su sitio
	Space: number, -- en qué coordenadas llegan sus posiciones (ver Space)
	OnBoat: boolean, -- pisa la cubierta
	Mine: boolean, -- la telaraña que te atrapa a ti: tus propios golpes no la rompen
	From: Vector3,
	To: Vector3,
	FromYaw: number,
	ToYaw: number,
	At: number,
	Base: CFrame, -- pies, en el mundo
	Whole: CFrame, -- lo mismo, con el movimiento de todo el cuerpo
	Center: Vector3,
	Spheres: { { At: Vector3, Radius: number } }, -- dónde se le puede dar
	Speed: number,
	Pose: number, -- PoseConfig
	Flip: boolean,
	PoseAt: number,
	PoseTime: number,
	Phase: number,
	Tilt: Vector2, -- bamboleo por los golpes
	TiltSpeed: Vector2,
	Flash: number,
	Alarm: number, -- hasta cuándo parpadea en rojo
	Broken: boolean?, -- su animación ha fallado: se avisa una sola vez
	Tinted: boolean,
	Lit: boolean, -- tiene encendidas sus luces (Puppet.Lamps)
	Faded: boolean, -- se cruzó entre la cámara y el personaje
	Plain: boolean, -- está tan lejos que va sin sus detalles menudos
	FuseEnd: number?,
	Splashed: number,
	Smoulder: number, -- cuándo le toca otra llama, si arde
	Bar: BillboardGui?,
	BarFill: Frame?,
	BarUntil: number,
	LastHit: Vector3, -- dirección del último golpe
}
-- Un jefe con guion, visto desde el cliente.
export type Skin = {
	Species: string,
	Behavior: string,
	Voice: string, -- sonido (AudioConfig)
	Pitch: number?,
	Exposed: string?, -- lo que sale al quedarse cansado
	Build: (Kit, MonsterConfig.Variant, number) -> (),
	-- (vista, segundos en la postura, fase de los pasos, reloj) -> movimiento de todo el cuerpo
	Animate: (View, number, number, number) -> CFrame,
	Frame: ((View, number, number) -> ())?, -- en cada cuadro, si está cerca: (vista, segundos del cuadro, reloj)
	Farewell: ((View) -> ())?, -- cómo se va al vencerlo, si no es estallando. Tiene que quitar su modelo
	Own: { [string]: (View, ...any) -> () }?, -- efectos que solo entiende él (Fight:own)
	Face: Face?, -- para su retrato
}
-- Dónde tiene la cara y cuánto abarca el retrato, a tamaño 1. Look, si para verlo hace falta (View.Look).
export type Face = { At: Vector3, Size: number, Look: number? }
export type Kit = {
	Puppet: Puppet,
	Scale: number,
	Bone: (name: string, pivot: CFrame) -> Bone,
	Add: (bone: Bone, size: Vector3, cframe: CFrame, color: Color3, look: Make.Look?) -> Part,
}

function Sculpt.kit(scale: number): Kit
	local model = Instance.new("Model")
	model.Name = "Bicho"
	local puppet: Puppet = {
		Model = model,
		Pieces = {},
		Parts = {},
		Bones = {},
		Weak = {},
		Body = {},
		Span = nil,
		Lamps = {},
		Height = 6,
	}
	return {
		Puppet = puppet,
		Scale = scale,
		Bone = function(name, pivot)
			local bone: Bone = { Pivot = pivot.Rotation + pivot.Position * scale, Pose = CFrame.identity, World = nil }
			puppet.Bones[name] = bone
			return bone
		end,
		Add = function(bone, size, cframe, color, look)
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

function Sculpt.dark(color: Color3, amount: number): Color3
	return color:Lerp(INK, amount)
end

-- Bloque de ocho lados visto desde arriba (o de frente, con `face`): dos cajas cruzadas a 45 grados.
function Sculpt.octagon(
	k: Kit,
	bone: Bone,
	size: Vector3,
	spot: CFrame,
	color: Color3,
	look: Make.Look?,
	face: boolean?
)
	local spin = if face then turn(0, 0, EIGHTH) else turn(0, EIGHTH, 0)
	k.Add(bone, size, spot, color, look)
	k.Add(bone, size, spot * spin, Sculpt.dark(color, 0.07), look)
end

-- Redondo de verdad (ocho lados iguales): cuatro tablas en abanico. Para toneles y cañones; `octagon` hace picos de estrella.
function Sculpt.round(k: Kit, bone: Bone, size: Vector3, spot: CFrame, color: Color3, look: Make.Look?)
	for index = 0, 3 do
		k.Add(
			bone,
			v3(size.X, size.Y * 0.414, size.Z - index * 0.03),
			spot * turn(0, 0, EIGHTH * index),
			if index % 2 == 0 then color else Sculpt.dark(color, 0.06),
			look
		)
	end
end

-- Dos ojos cuadrados que miran al frente. Con ceño, enfadados.
function Sculpt.eyes(k: Kit, bone: Bone, spot: Vector3, gap: number, size: number, brow: Color3?)
	for _, side in { -1, 1 } do
		local center = spot + v3(side * gap, 0, 0)
		k.Add(bone, v3(size, size * 0.86, size * 0.5), at(center), IVORY)
		k.Add(bone, v3(size * 0.4, size * 0.58, size * 0.1), at(center + v3(side * size * -0.1, 0, size * -0.27)), INK)
		if brow then
			k.Add(
				bone,
				v3(size * 1.4, size * 0.36, size * 0.8),
				at(center + v3(0, size * 0.46, size * -0.08)) * turn(0, 0, side * 0.42),
				brow,
				STONE
			)
		end
	end
end

-- Animar --------------------------------------------------------------------------------------------------

-- Mueve un hueso respecto a su sitio (en studs, sin contar el tamaño del bicho).
function Sculpt.pose(view: View, name: string, frame: CFrame)
	local bone = view.Puppet.Bones[name]
	if bone then
		bone.Pose = frame
		bone.World = nil
	end
end

-- Lo pone en un punto del cuerpo, en las medidas del dibujo (a tamaño 1).
function Sculpt.place(view: View, name: string, frame: CFrame)
	local bone = view.Puppet.Bones[name]
	if bone then
		bone.Pose = bone.Pivot:Inverse() * (frame.Rotation + frame.Position * view.Scale)
		bone.World = nil
	end
end

-- Lo lleva pegado a otro hueso, que ya tiene que estar colocado. `frame` es su propio giro.
function Sculpt.follow(view: View, name: string, parent: string, frame: CFrame)
	local bone, lead = view.Puppet.Bones[name], view.Puppet.Bones[parent]
	if bone and lead then
		bone.World = lead.World
		bone.Pose = bone.Pivot:Inverse() * lead.Pivot * lead.Pose * lead.Pivot:Inverse() * bone.Pivot * frame
	end
end

-- Lo clava en un sitio del mundo.
function Sculpt.pin(view: View, name: string, frame: CFrame)
	local bone = view.Puppet.Bones[name]
	if bone then
		bone.World = frame
	end
end

-- Lo quita de en medio.
Sculpt.PARKED = CFrame.new(0, -4000, 0)
function Sculpt.park(view: View, name: string)
	Sculpt.pin(view, name, Sculpt.PARKED)
end

-- Un punto del dibujo (a tamaño 1), en el mundo.
function Sculpt.point(view: View, spot: Vector3): Vector3
	return (view.Base * CFrame.new(spot * view.Scale)).Position
end

-- Un punto pegado a un hueso, tal como está ahora. `offset` va ya con el tamaño del bicho.
function Sculpt.joint(view: View, name: string, offset: Vector3): Vector3
	local bone = view.Puppet.Bones[name] or view.Puppet.Bones.Body -- un modelo propio solo tiene el del cuerpo
	local frame = bone.World or view.Whole * bone.Pivot * bone.Pose
	return (frame * CFrame.new(offset)).Position
end

-- La última pieza puesta (para guardarla en Lamps, por ejemplo).
function Sculpt.last(k: Kit): Piece
	return k.Puppet.Pieces[#k.Puppet.Pieces]
end

return Sculpt
