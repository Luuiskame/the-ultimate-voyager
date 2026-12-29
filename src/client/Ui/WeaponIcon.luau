--!strict
-- Retrato de un arma hecho con su propio modelo: si mañana cambias el modelo, el icono cambia solo.
-- Sale con la skin que lleve puesta quien mira, salvo que se pida otra (skin; "" = sin ninguna).
-- `aspect` = cuántas veces es más ancho que alto el hueco: en uno apaisado, un arma larga sale más grande.
local Players = game:GetService("Players")

local WeaponModels = require(script.Parent.Parent.View.WeaponModels)

local WeaponIcon = {}

local TILT = math.rad(22) -- lo que se inclina el arma

function WeaponIcon.create(id: string, props: { [string]: any }, skin: string?, aspect: number?): ViewportFrame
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
	local worn = skin or Players.LocalPlayer:GetAttribute("Skin_" .. id)
	local weapon = WeaponModels.create(id, true, if type(worn) == "string" and worn ~= "" then worn else nil)
	local bounds, size = weapon.Model:GetBoundingBox()
	weapon.Model.Parent = frame
	local camera = Instance.new("Camera")
	camera.FieldOfView = 20
	-- De perfil, con la boca del arma hacia la derecha y un poquito desde arriba. Las que son más anchas que altas, como el
	-- ancla, por su cara ancha.
	local turn = if size.X > size.Y * 1.5 then CFrame.Angles(0, 0, math.rad(90)) else CFrame.identity
	local deep, high = size.X, size.Y
	if turn ~= CFrame.identity then
		deep, high = high, deep
	end
	-- Lo que ocupa así de inclinada, a lo alto y a lo ancho del hueco
	local c, s = math.cos(TILT), math.sin(TILT)
	local tall = math.max((c * size.Z + s * high) / (aspect or 1), s * size.Z + c * high)
	local reach = tall * 0.5 / math.tan(math.rad(10)) * 1.06 + deep / 2
	local tilt = CFrame.new(bounds.Position) * turn * CFrame.Angles(TILT, 0, 0)
	camera.CFrame = CFrame.lookAt(tilt * Vector3.new(reach, reach * 0.18, 0), bounds.Position, tilt.UpVector)
	camera.Parent = frame
	frame.CurrentCamera = camera
	if props.Parent then
		frame.Parent = props.Parent
	end
	return frame
end

-- El de algo que está siempre a la vista: se rehace solo si quien mira cambia de skin.
function WeaponIcon.live(id: string, props: { [string]: any })
	local icon = WeaponIcon.create(id, props)
	Players.LocalPlayer:GetAttributeChangedSignal("Skin_" .. id):Connect(function()
		icon:Destroy()
		icon = WeaponIcon.create(id, props)
	end)
end

return WeaponIcon
