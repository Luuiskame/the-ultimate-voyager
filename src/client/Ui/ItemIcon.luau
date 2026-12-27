--!strict
-- Retrato de un objeto hecho con su propio modelo (shared/LootModels), como los de las armas: si cambia el
-- modelo, cambia el icono.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LootModels = require(ReplicatedStorage.Shared.LootModels)

local ItemIcon = {}

-- Cambia lo que enseña. nil = nada.
function ItemIcon.set(frame: ViewportFrame, kind: string?)
	if frame:GetAttribute("Kind") == kind then
		return
	end
	frame:SetAttribute("Kind", kind)
	local before = frame:FindFirstChildOfClass("Model")
	if before then
		before:Destroy()
	end
	if not kind or not LootModels.has(kind) then
		return
	end
	local model = LootModels.create(kind, CFrame.identity)
	local bounds, size = model:GetBoundingBox()
	local reach = math.max(size.Y, math.max(size.X, size.Z) * 0.92) / 2 / math.tan(math.rad(10)) * 1.18 + size.Z / 2
	-- De frente, un poco desde la derecha y desde arriba: ahí tienen todos su etiqueta.
	local from = CFrame.new(bounds.Position) * CFrame.Angles(0, 0.42, 0) * CFrame.Angles(0.3, 0, 0)
	model.Parent = frame
	local camera = frame.CurrentCamera :: Camera
	camera.CFrame = CFrame.lookAt(from * Vector3.new(0, 0, -reach), bounds.Position)
end

function ItemIcon.create(kind: string?, props: { [string]: any }): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(190, 190, 200)
	frame.LightColor = Color3.fromRGB(255, 250, 235)
	frame.LightDirection = Vector3.new(0.5, -1.4, 1)
	local anyFrame: any = frame
	for name, value in props do
		if name ~= "Parent" then
			anyFrame[name] = value
		end
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 20
	camera.Parent = frame
	frame.CurrentCamera = camera
	ItemIcon.set(frame, kind)
	if props.Parent then
		frame.Parent = props.Parent
	end
	return frame
end

return ItemIcon
