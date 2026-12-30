--!strict
-- El retrato de un aura o de una skin, para las fichas de la tienda y de la taquilla. Una skin sale en su arma; un aura, puesta
-- en Mopsy, la fregona de la tienda. Devuelve también con qué se mueve: se llama en cada cuadro mientras esté a la vista.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local Auras = require(script.Parent.Parent.View.Auras)
local Glow = require(script.Parent.Parent.View.Glow)
local Make = require(script.Parent.Parent.View.Make)
local Slash = require(script.Parent.Parent.View.Slash)
local EnergyIcon = require(script.Parent.EnergyIcon)
local WeaponIcon = require(script.Parent.WeaponIcon)

export type Icon = { View: ViewportFrame, Step: (dt: number) -> () }

local CosmeticIcon = {}

-- Lo que ocupa cada aura, en studs: cuánto sube y hasta dónde llega por el suelo. La cámara se aleja hasta que cabe. Las de pago
-- llevan además el color de su resplandor, porque en un retrato no se dibujan ni las luces ni los haces. Las de energía, que son
-- solo eso, se pintan aparte (Ui/EnergyIcon).
type Shot = { Tall: number, Wide: number, Color: Color3? }
local SHOTS: { [string]: Shot } = {
	farolillo = { Tall = 8.3, Wide = 4.2, Color = Color3.fromRGB(255, 140, 40) },
	tentaculos = { Tall = 9.2, Wide = 4.4, Color = Color3.fromRGB(30, 200, 140) },
	tormenta = { Tall = 10.6, Wide = 4.4, Color = Color3.fromRGB(70, 120, 255) },
	tesoro = { Tall = 7.8, Wide = 4.6, Color = Color3.fromRGB(255, 176, 40) },
	hondura = { Tall = 7.4, Wide = 1.4 },
	santelmo = { Tall = 7.4, Wide = 1.4 },
	dorada = { Tall = 7.4, Wide = 1.4 },
	bandera = { Tall = 7.4, Wide = 1.4 },
	barquitos = { Tall = 5.6, Wide = 4.8 },
	polillas = { Tall = 7, Wide = 2.6 },
	cadena = { Tall = 5.6, Wide = 3.6 },
}
local VIEW = 24 -- grados que abarca de arriba abajo
local SLOPE = 0.27 -- cuánto baja la mirada por cada stud que avanza

-- Un resplandor detrás de un retrato ya colocado, del color de lo que enseña.
local function halo(view: ViewportFrame, color: Color3)
	local anchor = view.AnchorPoint
	local wide, tall = view.Size.X, view.Size.Y
	local x, y = 0.5 - anchor.X, 0.52 - anchor.Y
	local made = Instance.new("ImageLabel")
	made.BackgroundTransparency = 1
	made.Image, made.ImageColor3, made.ImageTransparency = Glow.Soft, color, 0.4
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.Position = view.Position + UDim2.new(wide.Scale * x, wide.Offset * x, tall.Scale * y, tall.Offset * y)
	made.Size = UDim2.new(wide.Scale * 1.3, wide.Offset * 1.3, tall.Scale * 1.3, tall.Offset * 1.3)
	made.ZIndex = view.ZIndex - 1
	made.Parent = view.Parent
end

-- El de un arma, si es de filo: del color de sus tajos.
function CosmeticIcon.edge(id: string, view: ViewportFrame)
	local style = Slash.Styles[id]
	if style then
		halo(view, style.Halo)
	end
end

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
	camera.FieldOfView = VIEW
	-- Vista un poco desde arriba, el borde de delante baja más que los pies: se centra entre él y la punta de arriba
	local shot = SHOTS[id]
	local middle = (shot.Tall - shot.Wide * SLOPE) / 2
	local away = (shot.Tall + shot.Wide * SLOPE) / 2 * 1.1 / math.tan(math.rad(VIEW / 2))
	camera.CFrame = CFrame.lookAt(Vector3.new(0, middle + away * SLOPE, -away), Vector3.new(0, middle, 0))
	camera.Parent = view
	view.CurrentCamera = camera
	local stage = Auras.stage()
	stage.Turn = CFrame.Angles(0, 0.5, 0)
	stage.Shoulder = stage.Turn * Vector3.new(-1, 3.5, 0)
	stage.Eye = camera.CFrame.Position
	stage.Rest, stage.Age = 3, 9
	local energy: ((clock: number) -> ())? = nil
	local function step(dt: number)
		if not worn then
			return
		end
		stage.Now += dt
		if energy then
			energy(stage.Now)
		end
		stage.Rest += dt
		stage.Dt = dt
		worn.Step(stage)
		for index, part in worn.Parts do
			part.CFrame = worn.Frames[index]
		end
	end
	if props.Parent then
		view.Parent = props.Parent
		energy = EnergyIcon.paint(id, view, middle, (shot.Tall + shot.Wide * SLOPE) * 1.1)
		if shot.Color then
			halo(view, shot.Color)
		end
	end
	step(1 / 30)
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
