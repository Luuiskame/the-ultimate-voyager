--!strict
-- Lo que hay en el suelo para llevarse (State.Drops): curaciones y barriles. Aquí solo se dibuja y se pide; quién se lo
-- lleva lo decide el servidor (server/Services/Items). Todo se recoge pulsando su aviso, nada por pasar por encima. Los
-- barriles, además, hay que llevarlos hasta la caldera del barco.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Bag = require(ReplicatedStorage.Shared.Bag)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local LootModels = require(ReplicatedStorage.Shared.LootModels)
local Net = require(ReplicatedStorage.Shared.Net)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local A = CFrame.Angles
local SIGHT = 260 -- más lejos ni se dibuja

type View = {
	Model: Model?,
	Id: string,
	Heavy: boolean,
	Turn: number,
	Born: number,
	Placed: CFrame?, -- dónde está el modelo, si es de los que no se mueven
}

local DropView = {}
local player = Players.LocalPlayer
local views: { [Instance]: View } = {}

-- Un haz de luz suave que se deshace hacia arriba: para encontrarlo desde lejos.
local function beacon(model: Model)
	local foot = Make.part(model, Vector3.one, CFrame.new(0, 4, 0), rgb(196, 132, 60), { Transparency = 1 })
	local beam = Instance.new("Beam")
	beam.Attachment0 = Make.attachment(foot, CFrame.identity)
	beam.Attachment1 = Make.attachment(foot, CFrame.new(0, 46, 0))
	beam.Width0, beam.Width1 = 1.6, 1.6
	beam.FaceCamera = true
	beam.Segments = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(rgb(236, 176, 92))
	beam.Transparency = NumberSequence.new(0.55, 1)
	beam.Parent = foot
end

-- Cada modelo se arma sobre el origen y se coloca con PivotTo.
local function build(holder: Instance, view: View): Model
	local model = LootModels.create(view.Id, CFrame.identity, if view.Heavy then 1 else 1.2)
	if view.Heavy and holder:GetAttribute("OnBoat") ~= true then
		beacon(model)
	end
	local spot = Make.part(model, Vector3.one, CFrame.new(0, 3, 0), rgb(0, 0, 0), { Transparency = 1 })
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = ItemConfig.Items[view.Id].Name
	prompt.MaxActivationDistance = ItemConfig.ReachRadius - 3
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Triggered:Connect(function()
		Net.event("ItemAction"):FireServer("Pick", holder.Name)
	end)
	prompt.Parent = spot
	model.WorldPivot = CFrame.identity
	model.Parent = Make.Folder
	return model
end

local function add(holder: Instance)
	local id = holder:GetAttribute("Item")
	local item = if type(id) == "string" then ItemConfig.Items[id] else nil
	if views[holder] or not item then
		return
	end
	views[holder] = {
		Model = nil,
		Id = id :: string,
		Heavy = item.Heavy == true,
		Turn = math.random() * 6,
		Born = os.clock(),
		Placed = nil,
	}
end

local function remove(holder: Instance)
	local view = views[holder]
	if not view then
		return
	end
	views[holder] = nil
	if view.Model then
		Fx.emit("Star", view.Model:GetPivot().Position + Vector3.yAxis * 1.5, 6)
		view.Model:Destroy()
	end
end

-- Dónde está ahora mismo, o de dónde salió ("From"): lo que hay en cubierta viaja con el barco.
local function where(holder: Instance, boat: BasePart?, name: string?): CFrame?
	local at = holder:GetAttribute(name or "At")
	if typeof(at) ~= "Vector3" then
		return nil
	elseif holder:GetAttribute("OnBoat") ~= true then
		return CFrame.new(at)
	end
	return boat and boat.CFrame * CFrame.new(at)
end

local function step()
	local now = os.clock()
	local eye = Workspace.CurrentCamera.CFrame.Position
	local _, boat = SimWorld.getBoat()
	for holder, view in views do
		local base = where(holder, boat)
		if not base then
			continue
		end
		if (base.Position - eye).Magnitude > SIGHT then
			if view.Model then
				view.Model:Destroy()
				view.Model, view.Placed = nil, nil
			end
			continue
		end
		local model = view.Model or build(holder, view)
		view.Model = model
		if view.Heavy then
			-- Pesa: se queda donde está.
			local frame = base * A(0, view.Turn, 0)
			if view.Placed ~= frame then
				view.Placed = frame
				model:PivotTo(frame)
			end
		else
			-- Cae de un salto, desde donde salga (un cofre, un bicho), y se queda flotando.
			local age = math.min((now - view.Born) / 0.55, 1)
			local from = where(holder, boat, "From")
			local start = if from and age < 1 then (from.Position - base.Position) * (1 - age) else Vector3.zero
			local hop = math.sin(age * math.pi) * (if from then 5 else 2.5)
			local bob = math.sin(now * 2.4 + view.Turn) * 0.25
			model:PivotTo((base + start + Vector3.yAxis * (0.9 + hop + bob)) * A(0, now * 1.4 + view.Turn, 0))
		end
	end
end

-- El aviso de la caldera solo se le enseña a quien lleva barriles.
local boiler: ProximityPrompt? = nil

local function refreshBoiler()
	if not boiler or not boiler:IsDescendantOf(Workspace) then
		local boat = SimWorld.getBoat()
		local found = boat and boat:FindFirstChild("EcharCombustible", true)
		boiler = if found and found:IsA("ProximityPrompt") then found else nil
	end
	if boiler then
		boiler.Enabled = Bag.count(player, "barril") > 0
	end
end

function DropView.start()
	local drops = ReplicatedStorage:WaitForChild("State"):WaitForChild("Drops")
	drops.ChildAdded:Connect(function(holder)
		add(holder)
		local view = views[holder]
		if view and not view.Heavy then
			local _, boat = SimWorld.getBoat()
			local base = where(holder, boat)
			if base then
				Audio.play("Cambio", base.Position)
			end
		end
	end)
	drops.ChildRemoved:Connect(remove)
	for _, holder in drops:GetChildren() do
		add(holder)
	end
	RunService.RenderStepped:Connect(step)
	task.spawn(function()
		while true do
			refreshBoiler()
			task.wait(0.2)
		end
	end)
end

return DropView
