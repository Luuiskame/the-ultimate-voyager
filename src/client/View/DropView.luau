--!strict
-- Lo que hay soltado en el suelo (State.Drops): objetos, armas y barriles. Solo el dibujo; recogerlo lo
-- decide el servidor (server/Services/Items) cuando alguien pasa por encima.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local WeaponModels = require(script.Parent.WeaponModels)

local rgb = Color3.fromRGB
local A = CFrame.Angles
local BALL = { Shape = Enum.PartType.Ball, Transparency = 0.6 } :: Make.Look
local CYLINDER = { Shape = Enum.PartType.Cylinder, Material = Enum.Material.CorrodedMetal } :: Make.Look
local UPRIGHT = A(0, 0, math.pi / 2)
local SIGHT = 260 -- más lejos ni se mueve

type View = { Model: Model, Holder: Instance, Lift: number, Turn: number, Born: number }

local DropView = {}
local views: { [Instance]: View } = {}

local function sticker(part: BasePart, text: string, size: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(size, size)
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Parent = gui
end

-- Cada modelo se arma alrededor del origen y se coloca con PivotTo.
local function build(holder: Instance): (Model, number)
	local kind, id = holder:GetAttribute("Kind"), holder:GetAttribute("Item") :: string? or ""
	local model = Instance.new("Model")
	model.Name = "Soltado"
	model.WorldPivot = CFrame.identity
	if kind == "Weapon" then
		local weapon = WeaponModels.create(id, true).Model
		-- Tumbada de lado y centrada, para que gire sobre sí misma.
		weapon:PivotTo(CFrame.identity)
		weapon:PivotTo(CFrame.new(-weapon:GetBoundingBox().Position))
		weapon.Parent = model
		return model, 2.6
	elseif kind == "Fuel" then
		Make.part(model, Vector3.new(3.2, 2.7, 2.7), UPRIGHT, rgb(98, 150, 88), CYLINDER)
		Make.part(model, Vector3.new(0.4, 2.95, 2.95), UPRIGHT, rgb(66, 68, 74), CYLINDER)
		return model, 2
	end
	local item = ItemConfig.Items[id]
	local ball =
		Make.part(model, Vector3.one * 2.6, CFrame.identity, if item then item.Color else rgb(255, 255, 255), BALL)
	sticker(ball, if item then item.Icon else "?", 2.1)
	return model, 2
end

local function add(holder: Instance)
	if views[holder] then
		return
	end
	local model, lift = build(holder)
	model.Parent = Make.Folder
	views[holder] = { Model = model, Holder = holder, Lift = lift, Turn = math.random() * 6, Born = os.clock() }
end

local function remove(holder: Instance)
	local view = views[holder]
	if view then
		views[holder] = nil
		Fx.emit("Star", view.Model:GetPivot().Position, 6)
		view.Model:Destroy()
	end
end

function DropView.start()
	local drops = ReplicatedStorage:WaitForChild("State"):WaitForChild("Drops")
	drops.ChildAdded:Connect(function(holder)
		add(holder)
		local view = views[holder]
		if view then
			Audio.play("Cambio")
		end
	end)
	drops.ChildRemoved:Connect(remove)
	for _, holder in drops:GetChildren() do
		add(holder)
	end
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		local _, boat = SimWorld.getBoat()
		for holder, view in views do
			local at = holder:GetAttribute("At")
			if typeof(at) ~= "Vector3" then
				continue
			end
			local base = CFrame.new(at)
			if holder:GetAttribute("OnBoat") == true then
				if not boat then
					continue
				end
				base = boat.CFrame * base
			end
			if (base.Position - eye).Magnitude > SIGHT then
				continue
			end
			-- Cae con un saltito y se queda flotando.
			local age = math.min((now - view.Born) / 0.45, 1)
			local hop = math.sin(age * math.pi) * 2.5
			local bob = math.sin(now * 2.4 + view.Turn) * 0.25
			view.Model:PivotTo(base * CFrame.new(0, view.Lift + hop + bob, 0) * A(0, now * 1.4 + view.Turn, 0))
		end
	end)
end

return DropView
