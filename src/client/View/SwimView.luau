--!strict
-- Nadar, visto y oído: el chapuzón al entrar, las ondas al ir a flor de agua, las burbujas al bucear y, con la cámara bajo
-- la superficie, el mundo apagado. Cómo se nada lo decide Simulation/MovementSim.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Fx = require(script.Parent.Fx)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local LEVEL = RouteConfig.WaterLevel
local PALE = rgb(214, 240, 244)
local RIPPLE = rgb(92, 142, 152)
local BUBBLES: Fx.BitOptions = {
	Colors = { rgb(176, 216, 224), rgb(140, 196, 208) },
	Speed = 1.6,
	Up = 4,
	Size = 0.13,
	Life = 0.8,
	Gravity = -9, -- suben
	Shape = Enum.PartType.Ball,
}
local DROPS: Fx.BitOptions = {
	Colors = { PALE, rgb(176, 220, 228) },
	Speed = 5,
	Up = 13,
	Size = 0.17,
	Life = 0.5,
	Gravity = 60,
	Shape = Enum.PartType.Ball,
}

local SwimView = {}

function SwimView.swimming(rig: Rig): boolean
	return rig.Humanoid:GetState() == Enum.HumanoidStateType.Swimming
end

local function step(rig: Rig, dt: number)
	local data = rig.Data
	local position, velocity = rig.Root.Position, rig.Root.AssemblyLinearVelocity
	local wet = SwimView.swimming(rig)
	if wet and not data.Wet and LEVEL - position.Y < 6 then
		-- El sonido ya lo pone Roblox
		Fx.splash(position, math.clamp(-(data.Plunge or 0) / 70, 0.35, 1.3), true)
	end
	data.Wet = wet
	data.Plunge = velocity.Y
	data.Stroke = (data.Stroke or 0) + dt
	if not wet then
		return
	end
	local depth, speed = LEVEL - position.Y, velocity.Magnitude
	if depth < 2 then
		-- Gotas a cada brazada; parado, una onda de vez en cuando
		if data.Stroke > (if speed > 36 then 0.09 elseif speed > 12 then 0.14 else 1.6) then
			data.Stroke = 0
			local at = Vector3.new(position.X, LEVEL + 0.25, position.Z)
			if speed > 12 then
				Fx.bits(at - velocity.Unit * 2.2, 4, DROPS)
			else
				Fx.ring(at, 0.8, 3.4, RIPPLE, 1, 0.22)
			end
		end
	elseif depth > 4 and data.Stroke > (if speed > 8 then 0.2 else 0.7) then
		data.Stroke = 0
		Fx.bits(position + UP * 0.8, if speed > 36 then 3 else 2, BUBBLES)
	end
end

function SwimView.start()
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "BajoElAgua"
	tint.Enabled = false
	local under = 0
	RunService:BindToRenderStep("Nadar", Enum.RenderPriority.Camera.Value + 4, function(dt)
		local camera = Workspace.CurrentCamera
		local eye = camera.CFrame.Position
		for _, rig in Rigs.All do
			if rig.IsLocal or (rig.Root.Position - eye).Magnitude < 300 then
				step(rig, dt)
			end
		end
		local goal = if eye.Y < LEVEL - 0.3 then 1 else 0
		if under ~= goal then
			under += math.clamp(goal - under, -7 * dt, 7 * dt)
			tint.Parent = camera
			tint.Enabled = under > 0
			tint.TintColor = Color3.new(1, 1, 1):Lerp(rgb(206, 240, 246), under)
			tint.Brightness = 0.05 * under
			tint.Contrast = 0.12 * under
			Audio.muffle(under)
		end
	end)
end

return SwimView
