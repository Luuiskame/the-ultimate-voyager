--!strict
-- El retrato de un aura o de una skin, para las fichas de la tienda y de la taquilla. Una skin sale en su arma; un aura, puesta
-- en Mopsy, la fregona de la tienda. Devuelve también con qué se mueve: se llama en cada cuadro mientras esté a la vista.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local Auras = require(script.Parent.Parent.View.Auras)
local Make = require(script.Parent.Parent.View.Make)
local WeaponIcon = require(script.Parent.WeaponIcon)

export type Icon = { View: ViewportFrame, Step: (dt: number) -> () }

local CosmeticIcon = {}

local function aura(id: string, props: { [string]: any }): Icon
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Ambient = Color3.fromRGB(196, 198, 210)
	view.LightColor = Color3.fromRGB(255, 246, 226)
	view.LightDirection = Vector3.new(-0.7, -1.2, 0.8)
	for name, value in props do
		if name ~= "Parent" then
			(view :: any)[name] = value
		end
	end
	local source = Make.asset("Auras", "maniqui")
	if source then
		local dummy = source:Clone()
		dummy:PivotTo(CFrame.Angles(0, 0.5, 0))
		dummy.Parent = view
	end
	local worn = Auras.create(id, view, false)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 24
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 6.4, -15.4), Vector3.new(0, 2.35, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	local stage: Auras.Stage = {
		Feet = Vector3.zero,
		Turn = CFrame.Angles(0, 0.5, 0),
		Shoulder = CFrame.Angles(0, 0.5, 0) * Vector3.new(-1, 3.5, 0),
		Drag = Vector3.zero,
		Pace = 0,
		Rest = 3,
		Age = 9,
		Now = 0,
		Dt = 0,
	}
	local function step(dt: number)
		if not worn then
			return
		end
		stage.Now += dt
		stage.Rest += dt
		stage.Dt = dt
		worn.Step(stage)
		for index, part in worn.Parts do
			part.CFrame = worn.Frames[index]
		end
	end
	step(1 / 30)
	if props.Parent then
		view.Parent = props.Parent
	end
	return { View = view, Step = step }
end

local function skin(id: string, weapon: string, props: { [string]: any }, aspect: number?): Icon
	local view = WeaponIcon.create(weapon, props, id, aspect)
	-- Se mueve la cámara, no el modelo
	local camera = view.CurrentCamera :: Camera
	local model = view:FindFirstChildOfClass("Model") :: Model
	local center = CFrame.new(model:GetBoundingBox().Position)
	local offset = center:ToObjectSpace(camera.CFrame)
	local clock = 0
	return {
		View = view,
		Step = function(dt)
			clock += dt
			camera.CFrame = center * CFrame.Angles(0, math.sin(clock * 0.7) * 0.9, 0) * offset
		end,
	}
end

-- `aspect` = cuántas veces es más ancho que alto el hueco.
function CosmeticIcon.create(id: string, props: { [string]: any }, aspect: number?): Icon
	local item = CosmeticConfig.Items[id]
	return if item.Weapon then skin(id, item.Weapon, props, aspect) else aura(id, props)
end

return CosmeticIcon
