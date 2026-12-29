--!strict
-- Piezas decorativas del cliente: sin física, sin consultas y sin coste para la simulación.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

export type Look = {
	Material: Enum.Material?,
	Transparency: number?,
	Shape: Enum.PartType?,
	Ellipsoid: boolean?, -- esfera que se estira a la medida de la pieza
	Shadow: boolean?,
	Reflectance: number?,
}

local Make = {}

local folder = Instance.new("Folder")
folder.Name = "Efectos"
folder.Parent = Workspace
Make.Folder = folder

function Make.part(parent: Instance?, size: Vector3, cframe: CFrame, color: Color3, look: Look?): Part
	local o: Look = look or {}
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = o.Shadow == true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = o.Material or Enum.Material.SmoothPlastic
	part.Color = color
	part.Transparency = o.Transparency or 0
	part.Reflectance = o.Reflectance or 0
	if o.Shape then
		part.Shape = o.Shape
	end
	part.Size = size
	part.CFrame = cframe
	if o.Ellipsoid then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	part.Parent = parent
	return part
end

-- El mismo color, más apagado: el aspecto del juego es sobrio.
function Make.mute(color: Color3): Color3
	local grey = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	local dull = color:Lerp(Color3.new(grey, grey, grey), 0.32)
	return Color3.new(dull.R * 0.92, dull.G * 0.92, dull.B * 0.92)
end

function Make.attachment(parent: Instance, cframe: CFrame, name: string?): Attachment
	local attachment = Instance.new("Attachment")
	attachment.CFrame = cframe
	if name then
		attachment.Name = name
	end
	attachment.Parent = parent
	return attachment
end

-- Une dos piezas para girarlas en marcha con `joint.Transform` (`rest` = dónde va la segunda, en reposo). Si van en la mano de
-- alguien, no vale un Weld: al cambiarle la C0, Roblox rehace el cuerpo entero y, nadando, la predicción se cree fuera del agua en
-- cada cuadro (chapotea sin parar).
function Make.joint(from: BasePart, to: BasePart, rest: CFrame): Motor6D
	local joint = Instance.new("Motor6D")
	joint.Part0, joint.Part1, joint.C0 = from, to, rest
	joint.Parent = to
	return joint
end

function Make.light(parent: Instance, color: Color3, range: number, brightness: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

-- Modelo propio de la carpeta assets, o nil si toca dibujar el genérico.
local warned: { [string]: boolean } = {}
function Make.asset(group: string, name: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local shelf = assets and assets:FindFirstChild(group)
	local found = shelf and shelf:FindFirstChild(name)
	if not found or not found:IsA("Model") then
		return nil
	end
	-- Rojo, en vivo, pierde el PrimaryPart: los de blender/taller lo tienen siempre en la pieza "Mango".
	local grip = found:FindFirstChild("Mango")
	if not found.PrimaryPart and grip and grip:IsA("BasePart") then
		found.PrimaryPart = grip
	end
	if found.PrimaryPart then
		return found
	end
	local key = `{group}/{name}`
	if not warned[key] then
		warned[key] = true
		warn(
			`[Modelos] assets/{key} no tiene PrimaryPart: se ve el genérico. `
				.. "Si en su archivo sí lo tiene, pulsa Disconnect y Connect en el plugin de Rojo."
		)
	end
	return nil
end

return Make
