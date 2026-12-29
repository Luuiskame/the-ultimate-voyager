--!strict
-- El nombre de cada persona, sobre su cabeza, en el lobby. Por encima de su corona o de su puesto. Las de tu tripulación, en su
-- color. No atraviesa paredes, solo salen los más cercanos y ninguno pisa a otro, para que la plaza llena no sea una sopa de
-- letras.
-- Durante el viaje, de los nombres se encarga Ui/MateUi.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Locker = require(ReplicatedStorage.Shared.Locker)
local CrewColors = require(script.Parent.Parent.Ui.CrewColors)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Input = require(script.Parent.Parent.Controllers.Input)
local CrownView = require(script.Parent.CrownView)
local RankView = require(script.Parent.RankView)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig
type Tag = {
	Gui: BillboardGui,
	Text: TextLabel,
	Outline: UIStroke,
	Goal: number, -- cuánto se tiene que ver, de 0 a 1, y cuánto se ve ahora mismo
	Seen: number,
}
type Choice = { Rig: Rig, Far: number, Order: number }
type Place = { At: Vector2, Half: Vector2 }

local SIGHT, SOFT = 85, 55 -- studs: a partir de SOFT se va borrando
local MOST, MOST_TOUCH = 22, 14
local EVERY = 0.2
local STAY = 6 -- ventaja, en studs, de los que ya se ven: si no, dos a la misma distancia se turnarían
local LETTER = 17 -- en una pantalla de ordenador; en un teléfono, algo menos

local localPlayer = Players.LocalPlayer
local tags: { [Player]: Tag } = {}

local NameView = {}

local function build(player: Player): Tag
	local gui: BillboardGui = Kit.make("BillboardGui", {
		Name = "Nombre",
		Size = UDim2.fromOffset(220, 26),
		LightInfluence = 0,
		MaxDistance = SIGHT,
		ResetOnSpawn = false,
		Parent = localPlayer:WaitForChild("PlayerGui"),
	})
	local text = Kit.label({
		Size = UDim2.fromScale(1, 1),
		Text = player.DisplayName,
		RichText = false,
		TextSize = LETTER,
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Outline = 2,
		Parent = gui,
	})
	local outline = text:FindFirstChildOfClass("UIStroke") :: UIStroke
	outline.Transparency = 1
	return { Gui = gui, Text = text, Outline = outline, Goal = 0, Seen = 0 }
end

local function drop(player: Player)
	local tag = tags[player]
	if tag then
		tags[player] = nil
		tag.Gui:Destroy()
	end
end

-- Cuánto sube el nombre sobre el centro de la cabeza, según lo que lleve encima. También lo usa Ui/MateUi.
function NameView.height(rig: Rig, head: BasePart): number
	local rank, crown = Locker.above(rig.Player)
	return CrownView.rest(rig.Character, head, 1)
		+ (if rank then RankView.top(rank) + 0.35 elseif crown then 1.15 else 0.6)
end

local function crewOf(player: Player): number
	local id = player:GetAttribute("CrewId")
	return if type(id) == "number" then id else 0
end

local function refresh()
	local camera = Workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local list: { Choice } = {}
	if localPlayer:GetAttribute("InVoyage") ~= true then
		for player, rig in Rigs.All do
			local far = (rig.Root.Position - eye).Magnitude
			if player ~= localPlayer and player:GetAttribute("InVoyage") ~= true and far < SIGHT then
				local tag = tags[player]
				table.insert(list, { Rig = rig, Far = far, Order = far - (if tag and tag.Goal > 0 then STAY else 0) })
			end
		end
	end
	table.sort(list, function(a: Choice, b: Choice)
		return a.Order < b.Order
	end)
	local shown: { [Player]: boolean } = {}
	local mine = crewOf(localPlayer)
	local placed: { Place } = {}
	local letter = math.round(LETTER * math.clamp(camera.ViewportSize.Y / 640, 0.76, 1))
	for index = 1, math.min(#list, if Input.isTouch() then MOST_TOUCH else MOST) do
		local rig, far = list[index].Rig, list[index].Far
		local player = rig.Player
		local head = rig.Character:FindFirstChild("Head")
		if not head or not head:IsA("BasePart") then
			continue
		end
		local tag = tags[player]
		if not tag then
			tag = build(player)
			tags[player] = tag
		end
		shown[player] = true
		tag.Gui.Adornee = head
		local up = Vector3.new(0, NameView.height(rig, head), 0)
		tag.Gui.StudsOffsetWorldSpace = up
		tag.Text.TextSize = letter
		tag.Text.TextColor3 = if mine ~= 0 and crewOf(player) == mine then CrewColors.of(player) else Kit.Colors.White
		-- Si pisa el de alguien más cercano, no sale.
		local bounds = tag.Text.TextBounds
		local point, inside = camera:WorldToViewportPoint(head.Position + up)
		local place = { At = Vector2.new(point.X, point.Y), Half = bounds / 2 + Vector2.new(4, 1) }
		local free = inside and bounds.X > 1
		for _, other in placed do
			local gap, room = place.At - other.At, place.Half + other.Half
			if math.abs(gap.X) < room.X and math.abs(gap.Y) < room.Y then
				free = false
				break
			end
		end
		if free then
			table.insert(placed, place)
		end
		tag.Goal = if free then 1 - math.clamp((far - SOFT) / (SIGHT - SOFT), 0, 1) else 0
	end
	for player in tags do
		if not shown[player] then
			drop(player)
		end
	end
end

function NameView.start()
	Players.PlayerRemoving:Connect(drop)
	local since = 0
	RunService.RenderStepped:Connect(function(dt)
		since += dt
		if since > EVERY then
			since = 0
			refresh()
		end
		for _, tag in tags do
			if math.abs(tag.Goal - tag.Seen) > 0.01 then
				tag.Seen += (tag.Goal - tag.Seen) * (1 - math.exp(-9 * dt))
				tag.Text.TextTransparency, tag.Outline.Transparency = 1 - tag.Seen, 1 - tag.Seen
			end
		end
	end)
end

return NameView
