--!strict
-- Da vida a la gente de las islas. El servidor solo pone una marca (etiqueta "Npc", World/Kit) con su nombre; aquí se
-- viste (NpcModels), respira, te sigue con la cabeza cuando te acercas y gesticula cuando le toca hablar.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Make = require(script.Parent.Make)
local NpcModels = require(script.Parent.NpcModels)

type View = {
	Name: string,
	Rig: NpcModels.Rig?,
	Phase: number,
	Yaw: number,
	Pitch: number,
	Wave: number, -- 0 = brazo abajo, 1 = saludando
	Still: boolean, -- ya quedó colocado y está lejos: no hace falta moverlo
}

local TAG = "Npc"
local SIGHT, LIVE = 240, 110 -- hasta dónde se dibuja y hasta dónde se mueve
local NOTICE = 26 -- desde aquí te mira
local FEET = -2.6 -- la marca está a media altura

local NpcView = {}
local views: { [BasePart]: View } = {}
local talking: { [string]: number } = {}
local parts: { BasePart }, frames: { CFrame } = {}, {}

-- Le toca hablar durante unos segundos (Ui/DialogueUi).
function NpcView.talk(name: string, seconds: number)
	talking[name] = os.clock() + seconds
end

local function add(mark: Instance)
	if mark:IsA("BasePart") and not views[mark] then
		views[mark] = {
			Name = mark:GetAttribute("Npc") :: string? or "",
			Rig = nil,
			Phase = math.random() * 6,
			Yaw = 0,
			Pitch = 0,
			Wave = 0,
			Still = false,
		}
	end
end

local function drop(view: View)
	if view.Rig then
		view.Rig.Model:Destroy()
		view.Rig = nil
	end
end

local function animate(view: View, rig: NpcModels.Rig, base: CFrame, distance: number, eye: Vector3, dt: number)
	local now = os.clock() + view.Phase
	-- Mira a quien se acerca, sin girar el cuello más de la cuenta.
	local yaw, pitch = 0, 0
	if distance < NOTICE then
		local to = base:PointToObjectSpace(eye) - Vector3.new(0, 4.7, 0)
		local angle = math.atan2(-to.X, -to.Z)
		if math.abs(angle) < 1.7 then
			yaw = math.clamp(angle, -1.05, 1.05)
			pitch = math.clamp(math.atan2(to.Y, Vector2.new(to.X, to.Z).Magnitude), -0.35, 0.3)
		end
	end
	local ease = 1 - math.exp(-6 * dt)
	view.Yaw += (yaw - view.Yaw) * ease
	view.Pitch += (pitch - view.Pitch) * ease
	local waves = rig.Waves and distance < NOTICE
	view.Wave += ((if waves then 1 else 0) - view.Wave) * ease

	local breath = math.sin(now * 1.7) * 0.03
	local sway = math.sin(now * 1.7 - 0.6) * 0.025
	local nod, gesture = 0, 0
	if (talking[view.Name] or 0) > os.clock() then
		nod = math.sin(now * 9) * 0.05 + math.sin(now * 5.3) * 0.05
		gesture = 0.16 + math.sin(now * 4.1) * 0.16
	end
	local raise = CFrame.Angles(2.5 * view.Wave, 0, math.sin(now * 7) * 0.35 * view.Wave)
	local limbs = NpcModels.pose(
		rig,
		base,
		breath,
		CFrame.Angles(0, view.Yaw, 0) * CFrame.Angles(view.Pitch + nod, 0, 0),
		CFrame.Angles(sway + gesture, 0, 0),
		CFrame.Angles(sway + gesture * 0.6, 0, 0) * raise
	)
	for _, piece in rig.Pieces do
		table.insert(parts, piece.Part)
		table.insert(frames, limbs[piece.Limb] * piece.Offset)
	end
end

local function step(dt: number)
	local eye = Workspace.CurrentCamera.CFrame.Position
	local character = Players.LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	local seen = if head and head:IsA("BasePart") then head.Position else eye
	table.clear(parts)
	table.clear(frames)
	for mark, view in views do
		local away = (mark.Position - eye).Magnitude
		if away > SIGHT + (if view.Rig then 20 else 0) then
			drop(view)
			continue
		end
		local rig = view.Rig
		if not rig then
			rig = NpcModels.create(view.Name)
			view.Rig, view.Still = rig, false
		end
		if away < LIVE or not view.Still then
			view.Still = away >= LIVE
			local base = mark.CFrame * CFrame.new(0, FEET, 0)
			animate(view, rig :: NpcModels.Rig, base, (mark.Position - seen).Magnitude, seen, dt)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- Los recién hechos entran en el mundo ya en su sitio.
	for _, view in views do
		local rig = view.Rig
		if rig and not rig.Model.Parent then
			rig.Model.Parent = Make.Folder
		end
	end
end

function NpcView.start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(mark)
		local view = views[mark :: BasePart]
		if view then
			views[mark :: BasePart] = nil
			drop(view)
		end
	end)
	for _, mark in CollectionService:GetTagged(TAG) do
		add(mark)
	end
	RunService:BindToRenderStep("Vecinos", Enum.RenderPriority.Camera.Value + 6, step)
end

return NpcView
