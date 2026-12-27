--!strict
-- Corona de quien la haya ganado (atributo "Crown", lo pone server/Services/Trophies). Va sobre la
-- cabeza, por encima del pelo o del sombrero que lleve.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TrophyConfig = require(ReplicatedStorage.Shared.Config.TrophyConfig)
local Make = require(script.Parent.Make)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig
type Crown = { Id: string, Folder: Folder, Parts: { BasePart }, Offsets: { CFrame }, Height: number }

local A = CFrame.Angles
local SHINE: Make.Look = { Material = Enum.Material.Metal, Reflectance = 0.1 }
local CROWNS: { [Player]: Crown } = {}
local RADIUS, POINTS = 0.62, 6
local SIGHT = 220

local CrownView = {}

-- Hasta dónde sube el peinado, desde el centro de la cabeza.
local function top(rig: Rig, head: BasePart): number
	local height = head.Size.Y / 2
	for _, item in rig.Character:GetChildren() do
		local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			local at = head.CFrame:PointToObjectSpace(handle.Position)
			if at.Y > 0 then
				height = math.max(height, at.Y + handle.Size.Y / 2)
			end
		end
	end
	return math.min(height, 2.6)
end

local function build(rig: Rig, head: BasePart, id: string): Crown
	local color = Color3.fromRGB(255, 205, 66)
	for _, trophy in TrophyConfig do
		if trophy.Id == id then
			color = trophy.Color
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "Corona"
	folder.Parent = Make.Folder
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	local side = 2 * RADIUS * math.tan(math.pi / POINTS)
	for index = 1, POINTS do
		local face = A(0, index / POINTS * math.pi * 2, 0) * CFrame.new(0, 0, -RADIUS)
		-- Un aro de placas y, encima de cada una, un rombo.
		for _, piece in
			{
				{ Vector3.new(side + 0.05, 0.3, 0.12), face },
				{ Vector3.new(side * 0.6, side * 0.6, 0.1), face * CFrame.new(0, 0.22, 0) * A(0, 0, math.pi / 4) },
			} :: { { any } }
		do
			table.insert(parts, Make.part(folder, piece[1], CFrame.identity, color, SHINE))
			table.insert(offsets, piece[2])
		end
	end
	return { Id = id, Folder = folder, Parts = parts, Offsets = offsets, Height = top(rig, head) - 0.15 }
end

local function drop(player: Player)
	local crown = CROWNS[player]
	if crown then
		CROWNS[player] = nil
		crown.Folder:Destroy()
	end
end

function CrownView.start()
	table.insert(Rigs.Removed, function(rig: Rig)
		drop(rig.Player)
	end)
	RunService:BindToRenderStep("Coronas", Enum.RenderPriority.Camera.Value + 5, function()
		local eye = Workspace.CurrentCamera.CFrame.Position
		local parts: { BasePart }, frames: { CFrame } = {}, {}
		for player, rig in Rigs.All do
			local id = player:GetAttribute("Crown")
			local head = rig.Character:FindFirstChild("Head")
			local crown = CROWNS[player]
			if type(id) ~= "string" or not head or not head:IsA("BasePart") then
				if crown then
					drop(player)
				end
				continue
			end
			if not crown or crown.Id ~= id then
				drop(player)
				crown = build(rig, head, id)
				CROWNS[player] = crown
			end
			local worn = crown :: Crown
			if (head.Position - eye).Magnitude > SIGHT then
				continue
			end
			local base = head.CFrame * CFrame.new(0, worn.Height, 0)
			for index, part in worn.Parts do
				table.insert(parts, part)
				table.insert(frames, base * worn.Offsets[index])
			end
		end
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return CrownView
