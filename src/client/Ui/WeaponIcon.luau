--!strict
-- Retrato de un arma hecho con su propio modelo: si mañana cambias el modelo, el icono cambia solo.
local WeaponModels = require(script.Parent.Parent.View.WeaponModels)

local WeaponIcon = {}

function WeaponIcon.create(id: string, props: { [string]: any }): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(205, 205, 215)
	frame.LightColor = Color3.fromRGB(255, 250, 235)
	frame.LightDirection = Vector3.new(-1, -1.4, -0.6)
	local anyFrame: any = frame
	for name, value in props do
		if name ~= "Parent" then
			anyFrame[name] = value
		end
	end
	local weapon = WeaponModels.create(id, true)
	local bounds, size = weapon.Model:GetBoundingBox()
	weapon.Model.Parent = frame
	local camera = Instance.new("Camera")
	camera.FieldOfView = 20
	-- De perfil, con la boca del arma hacia la derecha y un poquito desde arriba.
	local reach = math.max(size.Z, size.Y * 1.5) * 0.5 / math.tan(math.rad(10)) * 1.08 + size.X
	local tilt = CFrame.new(bounds.Position) * CFrame.Angles(0, 0, 0) * CFrame.Angles(math.rad(22), 0, 0)
	camera.CFrame = CFrame.lookAt(tilt * Vector3.new(reach, reach * 0.18, 0), bounds.Position, tilt.UpVector)
	camera.Parent = frame
	frame.CurrentCamera = camera
	if props.Parent then
		frame.Parent = props.Parent
	end
	return frame
end

return WeaponIcon
