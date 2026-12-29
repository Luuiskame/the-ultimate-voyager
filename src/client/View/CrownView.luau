--!strict
-- Corona de quien la haya ganado (atributo "Crown", lo pone server/Services/Trophies). Va sobre la
-- cabeza, por encima del pelo o del sombrero que lleve. Quien está en el Top 10 enseña su puesto en vez de la corona
-- (View/RankView), y en los ajustes se elige entre lo uno, lo otro o nada (shared/Locker).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Locker = require(ReplicatedStorage.Shared.Locker)
local TrophyConfig = require(ReplicatedStorage.Shared.Config.TrophyConfig)
local Make = require(script.Parent.Make)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig
type Piece = { Size: Vector3, At: CFrame, Color: Color3 }
type Crown = { Id: string, Folder: Folder, Parts: { BasePart }, Offsets: { CFrame }, Height: number }

local A = CFrame.Angles
local SHINE: Make.Look = { Material = Enum.Material.Metal, Reflectance = 0.1 }
local CROWNS: { [Player]: Crown } = {}
local RADIUS, POINTS = 0.62, 6
local SIGHT = 220

local CrownView = {}

-- A qué altura del centro de la cabeza se apoya, según lo que suba el peinado.
function CrownView.rest(character: Model, head: BasePart, scale: number): number
	local height = head.Size.Y / 2
	for _, item in character:GetChildren() do
		local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			local at = head.CFrame:PointToObjectSpace(handle.Position)
			if at.Y > 0 then
				height = math.max(height, at.Y + handle.Size.Y / 2)
			end
		end
	end
	return math.min(height, 2.6 * scale) - 0.15 * scale
end

-- Las piezas de una corona, alrededor del centro del aro: seis placas y, encima de cada una, un rombo.
local function pieces(id: string): { Piece }
	local color = Color3.fromRGB(255, 205, 66)
	local gems = color
	for _, trophy in TrophyConfig do
		if trophy.Id == id then
			color, gems = trophy.Color, trophy.Gems or trophy.Color
		end
	end
	local list: { Piece } = {}
	local side = 2 * RADIUS * math.tan(math.pi / POINTS)
	for index = 1, POINTS do
		local face = A(0, index / POINTS * math.pi * 2, 0) * CFrame.new(0, 0, -RADIUS)
		table.insert(list, { Size = Vector3.new(side + 0.05, 0.3, 0.12), At = face, Color = color })
		table.insert(list, {
			Size = Vector3.new(side * 0.6, side * 0.6, 0.1),
			At = face * CFrame.new(0, 0.22, 0) * A(0, 0, math.pi / 4),
			Color = gems,
		})
	end
	return list
end

-- Le pone una corona a quien no se va a mover, como las estatuas del lobby (View/HallView).
function CrownView.fix(character: Model, head: BasePart, id: string, scale: number)
	local base = head.CFrame * CFrame.new(0, CrownView.rest(character, head, scale), 0)
	for _, piece in pieces(id) do
		local at = CFrame.new(piece.At.Position * scale) * piece.At.Rotation
		Make.part(character, piece.Size * scale, base * at, piece.Color, SHINE)
	end
end

local function build(rig: Rig, head: BasePart, id: string): Crown
	local folder = Instance.new("Folder")
	folder.Name = "Corona"
	folder.Parent = Make.Folder
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	for _, piece in pieces(id) do
		table.insert(parts, Make.part(folder, piece.Size, CFrame.identity, piece.Color, SHINE))
		table.insert(offsets, piece.At)
	end
	return {
		Id = id,
		Folder = folder,
		Parts = parts,
		Offsets = offsets,
		Height = CrownView.rest(rig.Character, head, 1),
	}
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
			local _, id = Locker.above(player)
			local head = rig.Character:FindFirstChild("Head")
			local crown = CROWNS[player]
			if not id or not head or not head:IsA("BasePart") then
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
