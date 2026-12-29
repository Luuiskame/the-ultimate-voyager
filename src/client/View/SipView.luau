--!strict
-- Comer y beber para curarse (server/Services/Items): lo que cada quien se está tomando se le ve en la mano izquierda, camino de
-- la boca. Así también se sabe quién de la tripulación tiene las manos ocupadas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local LootModels = require(ReplicatedStorage.Shared.LootModels)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig

type Sip = {
	Id: string,
	Model: Model,
	Grip: Motor6D, -- de la mano al objeto
	Target: Attachment,
	IK: IKControl,
	At: number, -- cuándo empezó
	Weight: number, -- cuánto ha subido la mano, de 0 a 1
	Gulps: number, -- bocados o tragos que lleva
}

local SipView = {}

local A = CFrame.Angles
local SCALE = 0.62 -- los modelos del botín son grandes, para verse en el suelo
local LIFT = 9 -- lo deprisa que sube y baja la mano
local BEAT = 0.55 -- segundos entre bocado y bocado
local HAND = A(math.pi / 2, 0, 0) -- la mano, siguiendo la línea del brazo (como en WeaponView)

local function clear(rig: Rig)
	local sip = rig.Data.Sip :: Sip?
	if sip then
		rig.Data.Sip = nil
		sip.Model:Destroy()
		sip.Target:Destroy()
		sip.IK:Destroy()
	end
end

local function begin(rig: Rig, id: string): Sip?
	local hand, arm = rig.LeftHand, rig.Character:FindFirstChild("LeftUpperArm")
	if not hand or not arm or not LootModels.has(id) then
		return nil
	end
	local model = LootModels.create(id, CFrame.identity, SCALE)
	local bounds = model:GetBoundingBox()
	local grip = Make.part(model, Vector3.one * 0.2, bounds, Color3.new(), { Transparency = 1 })
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= grip then
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = grip, part
			weld.C0 = bounds:ToObjectSpace(part.CFrame)
			weld.Parent = part
			part.Anchored = false
		end
	end
	local joint = Make.joint(hand, grip, CFrame.identity)
	grip.Anchored = false
	model.Parent = Make.Folder

	local target = Make.attachment(rig.Root, CFrame.new(rig.LeftShoulder), "ObjetivoBoca")
	local control = Instance.new("IKControl")
	control.Type = Enum.IKControlType.Transform
	control.EndEffector, control.ChainRoot = hand, arm
	control.Target = target
	control.SmoothTime = 0
	control.Weight = 0
	control.Priority = 10 -- por encima del arma, si se lleva a dos manos
	control.Parent = rig.Humanoid
	local sip: Sip =
		{ Id = id, Model = model, Grip = joint, Target = target, IK = control, At = os.clock(), Weight = 0, Gulps = 0 }
	rig.Data.Sip = sip
	return sip
end

local function step(rig: Rig, now: number, dt: number)
	local humanoid = rig.Humanoid
	local id = humanoid:GetAttribute("SipId")
	local untilTime = humanoid:GetAttribute("SipUntil") :: number? or 0
	local active = type(id) == "string" and time() < untilTime
	local sip = rig.Data.Sip :: Sip?
	if active and (not sip or sip.Id ~= id) then
		clear(rig)
		sip = begin(rig, id :: string)
	end
	if not sip then
		return
	end
	sip.Weight += ((if active then 1 else 0) - sip.Weight) * (1 - math.exp(-LIFT * dt))
	if not active and sip.Weight < 0.06 then
		clear(rig)
		return
	end

	local item = ItemConfig.Items[sip.Id]
	local head = rig.Character:FindFirstChild("Head") :: BasePart?
	local mouth = if head
		then rig.Root.CFrame:PointToObjectSpace((head.CFrame * CFrame.new(0, -0.25, -head.Size.Z * 0.5)).Position)
		else rig.LeftShoulder + Vector3.new(0.8, 0.8, -0.7)
	-- Bocado a bocado la mano va y viene; bebiendo se queda arriba y la botella se inclina cada vez más.
	local elapsed = now - sip.At
	local beat = elapsed / BEAT
	local wave = math.sin(beat * math.pi * 2 - math.pi / 2) * 0.5 + 0.5
	local rest = Vector3.new(-0.15, -0.55, -0.62)
	local near = if item.Drink then Vector3.new(-0.06, -0.3, -0.42) else Vector3.new(-0.1, -0.16, -0.34)
	local offset = if item.Drink then rest:Lerp(near, math.min(elapsed * 3, 1)) else rest:Lerp(near, wave)
	local position = mouth + offset * (rig.Arm / 2)
	local tilt = if item.Drink then math.min(elapsed * 1.6, 1.5) + wave * 0.12 else 0.35 + wave * 0.35

	local along = position - rig.LeftShoulder
	along = if along.Magnitude > 0.05 then along.Unit else Vector3.new(0, 0, -1)
	local frame = CFrame.lookAlong(position, along, if math.abs(along.Y) > 0.98 then Vector3.zAxis else Vector3.yAxis)
		* HAND
	sip.Target.CFrame = frame
	sip.IK.Weight = sip.Weight
	-- El objeto se inclina hacia la boca, vaya como vaya la mano.
	sip.Grip.Transform = CFrame.new(0, -0.28, 0) * (frame.Rotation:Inverse() * A(tilt, 0, 0))

	local gulps = math.floor(beat)
	if active and gulps > sip.Gulps then
		sip.Gulps = gulps
		local at = rig.Root.CFrame:PointToWorldSpace(mouth)
		if item.Drink then
			Audio.play("Trago", at, 0.5, 1.7)
		else
			Audio.play("Mordisco", at, 0.35, 2.1)
			Fx.bits(at, 3, { Colors = { item.Color }, Speed = 5, Up = 6, Size = 0.2, Life = 0.5 })
		end
	end
end

function SipView.start()
	table.insert(Rigs.Removed, clear)
	RunService:BindToRenderStep("Bocados", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		for _, rig in Rigs.All do
			if rig.IsLocal or (rig.Root.Position - eye).Magnitude < 160 then
				step(rig, now, dt)
			elseif rig.Data.Sip then
				clear(rig)
			end
		end
	end)
end

return SipView
