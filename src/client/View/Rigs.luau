--!strict
-- Un "rig" por personaje: articulaciones, medidas de los brazos y poses extra que se suman a las
-- animaciones normales. Lo comparten BodyView (cuerpo) y WeaponView (armas).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Mates = require(script.Parent.Mates)

export type Rig = {
	Player: Player,
	IsLocal: boolean,
	Character: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	RightHand: BasePart?,
	LeftHand: BasePart?,
	-- En reposo, relativos a la raíz
	RightShoulder: Vector3,
	LeftShoulder: Vector3,
	Arm: number, -- largo del brazo estirado
	Joints: { [string]: AnimationConstraint },
	-- Poses extra por articulación (identidad = nada)
	Extra: { [string]: CFrame },
	Override: { [string]: CFrame }, -- sustituyen a la animación en vez de sumarse
	Data: { [string]: any }, -- lo que quiera recordar cada vista
}

local Rigs = {}
Rigs.All = {} :: { [Player]: Rig }
Rigs.Added = {} :: { (Rig) -> () }
Rigs.Removed = {} :: { (Rig) -> () }

local JOINTS = { "Root", "Waist", "Neck", "RightHip", "LeftHip", "RightKnee", "LeftKnee", "RightAnkle", "LeftAnkle" }

local function spot(part: Instance?, name: string): Vector3
	local attachment = part and part:FindFirstChild(name)
	return if attachment and attachment:IsA("Attachment") then attachment.Position else Vector3.zero
end

local function measure(character: Model, side: string): (Vector3, number)
	local root = character:FindFirstChild("HumanoidRootPart")
	local lower, upper = character:FindFirstChild("LowerTorso"), character:FindFirstChild("UpperTorso")
	if not lower or not upper then
		return Vector3.new(if side == "Right" then 1.3 else -1.3, 0.6, 0), 2
	end
	-- Suma de los puntos de anclaje: así da igual la talla del avatar o la animación en curso.
	local shoulder = spot(root, "RootRigAttachment")
		- spot(lower, "RootRigAttachment")
		+ spot(lower, "WaistRigAttachment")
		- spot(upper, "WaistRigAttachment")
		+ spot(upper, side .. "ShoulderRigAttachment")
	local arm, forearm = character:FindFirstChild(side .. "UpperArm"), character:FindFirstChild(side .. "LowerArm")
	local hand = character:FindFirstChild(side .. "Hand")
	local length = (spot(arm, side .. "ShoulderRigAttachment") - spot(arm, side .. "ElbowRigAttachment")).Magnitude
		+ (spot(forearm, side .. "ElbowRigAttachment") - spot(forearm, side .. "WristRigAttachment")).Magnitude
		+ spot(hand, side .. "WristRigAttachment").Magnitude
	return shoulder, math.max(length, 1)
end

local function build(player: Player, character: Model): Rig?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return nil
	end
	local r15 = humanoid.RigType == Enum.HumanoidRigType.R15
	local right = character:FindFirstChild(if r15 then "RightHand" else "Right Arm")
	local left = character:FindFirstChild(if r15 then "LeftHand" else "Left Arm")
	if not right or not left or (r15 and not character:FindFirstChild("Head")) then
		return nil -- todavía está cargando
	end
	local joints: { [string]: AnimationConstraint } = {}
	for _, item in character:GetDescendants() do
		if item:IsA("AnimationConstraint") and table.find(JOINTS, item.Name) then
			joints[item.Name] = item
		end
	end
	local rightShoulder, arm = measure(character, "Right")
	local leftShoulder = measure(character, "Left")
	return {
		Player = player,
		IsLocal = player == Players.LocalPlayer,
		Character = character,
		Humanoid = humanoid,
		Root = root,
		RightHand = right :: BasePart,
		LeftHand = left :: BasePart,
		RightShoulder = rightShoulder,
		LeftShoulder = leftShoulder,
		Arm = arm,
		Joints = joints,
		Extra = {},
		Override = {},
		Data = {},
	}
end

local function drop(player: Player)
	local rig = Rigs.All[player]
	if rig then
		Rigs.All[player] = nil
		for _, listener in Rigs.Removed do
			listener(rig)
		end
	end
end

function Rigs.localRig(): Rig?
	return Rigs.All[Players.LocalPlayer]
end

-- A qué velocidad se mueve; si va en el barco, respecto a la cubierta.
function Rigs.velocity(rig: Rig): Vector3
	local velocity = rig.Root.AssemblyLinearVelocity
	local _, boat = SimWorld.getBoat()
	if boat and rig.Root:GetAttribute("OnBoat") == true then
		velocity -= SimWorld.velocityAt(boat, rig.Root.Position)
	end
	return velocity
end

function Rigs.start()
	RunService:BindToRenderStep("Rigs", Enum.RenderPriority.Camera.Value + 2, function(dt)
		for _, player in Players:GetPlayers() do
			local rig = Rigs.All[player]
			local character = player.Character
			if rig and (rig.Character ~= character or not rig.Root.Parent or rig.Humanoid.Health <= 0) then
				drop(player)
				rig = nil
			end
			if not rig and character and character.Parent then
				local created = build(player, character)
				if created then
					Rigs.All[player] = created
					for _, listener in Rigs.Added do
						listener(created)
					end
				end
				rig = created
			end
			if rig and not rig.IsLocal then
				Mates.place(player, rig.Root, dt)
			end
		end
	end)
	Players.PlayerRemoving:Connect(drop)

	-- Desde que aparece, sin esperar a tener todas sus piezas.
	local function watch(player: Player)
		if player ~= Players.LocalPlayer then
			player.CharacterAdded:Connect(Mates.ghost)
			if player.Character then
				Mates.ghost(player.Character)
			end
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	-- Aplica las poses justo después de que las animaciones colocan las articulaciones.
	-- Es solo apariencia: no toca nada de lo que decide la simulación.
	local bases: { [AnimationConstraint]: CFrame } = {}
	local applied: { [AnimationConstraint]: CFrame } = {}
	RunService:BindToSimulation(function()
		for _, rig in Rigs.All do
			for name, joint in rig.Joints do
				local extra, override = rig.Extra[name], rig.Override[name]
				if not extra and not override then
					if applied[joint] then
						applied[joint], bases[joint] = nil, nil
					end
					continue
				end
				local current = joint.Transform
				-- Si la animación no refrescó la articulación, partimos de su último valor limpio.
				local base = if applied[joint] == current then bases[joint] else current
				bases[joint] = base
				local final = (extra or CFrame.identity) * (override or base)
				joint.Transform = final
				applied[joint] = joint.Transform
			end
		end
	end, Enum.StepFrequency.Hz60, 3000)
	table.insert(Rigs.Removed, function(rig)
		for _, joint in rig.Joints do
			bases[joint], applied[joint] = nil, nil
		end
	end)
end

return Rigs
