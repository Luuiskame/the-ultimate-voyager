--!strict
-- Panel de tripulación: aparece al subirte a uno de los muelles del lobby.
-- Quien llega primero es capitán: elige cuántos caben (1 a 6) y da la orden de zarpar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local ReviveConfig = require(ReplicatedStorage.Shared.Config.ReviveConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local Kit = require(script.Parent.Kit)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local CrewUi = {}

type Seat = { Frame: Frame, Photo: ImageLabel, Name: TextLabel, Star: TextLabel, UserId: number }

local panel: Frame
local fit: UIScale
local goalScale = 1
local titleText: TextLabel
local infoText: TextLabel
local rulesText: TextLabel
local leaveButton: TextButton
local seats: { Seat } = {}
local sizeRow: Frame
local sizeButtons: { TextButton } = {}
local launchButton: TextButton
local countText: TextLabel
local open = false
local enteredAt = 0
local lastCount = -1

local function send(action: string, value: any)
	Net.event("CrewAction"):FireServer(action, value)
end

local function build()
	local screen = Kit.screen("Tripulacion", 30)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(700, 336),
		BackgroundTransparency = 0.06,
		Visible = false,
		Parent = screen,
	})
	fit = Kit.scaled(panel, nil, nil, Vector2.new(700, 400))
	titleText = label({
		Position = UDim2.fromOffset(26, 10),
		Size = UDim2.new(1, -52, 0, 34),
		TextSize = 31,
		FontFace = Kit.NumberFont,
		Parent = panel,
	})
	infoText = label({
		Position = UDim2.fromOffset(26, 14),
		Size = UDim2.new(1, -52, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 16,
		TextColor3 = C.Muted,
		Parent = panel,
	})
	-- En un teléfono el panel tapa la palanca: ahí se sale con esto.
	leaveButton = Kit.close({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Visible = false,
		Parent = panel,
	}, function()
		Audio.play("Click")
		send("Leave")
	end)
	rulesText = label({
		Position = UDim2.fromOffset(26, 43),
		Size = UDim2.new(1, -52, 0, 20),
		TextSize = 17,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		Parent = panel,
	})
	local row = make("Frame", {
		Position = UDim2.fromOffset(20, 72),
		Size = UDim2.new(1, -40, 0, 112),
		BackgroundTransparency = 1,
		Parent = panel,
	}, { Kit.list(Enum.FillDirection.Horizontal, 10, Enum.HorizontalAlignment.Center) })
	for index = 1, GameConfig.MaxCrew do
		local frame = make("Frame", {
			LayoutOrder = index,
			Size = UDim2.fromOffset(100, 112),
			BackgroundColor3 = C.InkSoft,
			BackgroundTransparency = 0.3,
			BorderSizePixel = 0,
			Parent = row,
		}, { Kit.corner(8) })
		local image = make("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 8),
			Size = UDim2.fromOffset(72, 72),
			BackgroundColor3 = C.Line,
			BackgroundTransparency = 0.4,
			Parent = frame,
		}, { Kit.corner(36) })
		local star = label({
			Position = UDim2.fromOffset(4, 0),
			Size = UDim2.fromOffset(28, 28),
			Text = "👑",
			TextSize = 22,
			Visible = false,
			ZIndex = 3,
			Parent = frame,
		})
		local name = label({
			Position = UDim2.fromOffset(4, 84),
			Size = UDim2.new(1, -8, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = frame,
		})
		seats[index] = { Frame = frame, Photo = image, Name = name, Star = star, UserId = -1 }
	end
	sizeRow = make("Frame", {
		Position = UDim2.fromOffset(26, 198),
		Size = UDim2.new(1, -52, 0, 52),
		BackgroundTransparency = 1,
		Parent = panel,
	}, { Kit.list(Enum.FillDirection.Horizontal, 9, nil, Enum.VerticalAlignment.Center) })
	label({
		LayoutOrder = 0,
		Size = UDim2.fromOffset(196, 40),
		Text = "How big a crew?",
		TextSize = 16,
		Parent = sizeRow,
	})
	for size = 1, GameConfig.MaxCrew do
		sizeButtons[size] = Kit.button({
			LayoutOrder = size,
			Size = UDim2.fromOffset(64, 52),
			Text = tostring(size),
			BackgroundColor3 = C.InkSoft,
			Parent = sizeRow,
		}, function()
			Audio.play("Click")
			send("Size", size)
		end)
	end
	launchButton = Kit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(330, 60),
		Text = "SET SAIL!",
		TextSize = 30,
		FontFace = Kit.NumberFont,
		Parent = panel,
	}, function()
		Audio.play("Click")
		send(if lastCount >= 0 then "Cancel" else "Launch")
	end)
	countText = label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(600, 50),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 21,
		Visible = false,
		Parent = panel,
	})
end

local function setOpen(value: boolean)
	if open == value then
		return
	end
	open = value
	Input.setMenu("Tripulacion", value)
	if value then
		panel.Visible = true
		goalScale = Kit.baseScale(fit)
		fit.Scale = goalScale * 0.4
		Kit.tween(fit, 0.32, { Scale = goalScale }, Enum.EasingStyle.Back)
		Kit.focus(launchButton)
	else
		Kit.focus(nil)
		panel.Visible = false
		fit.Scale = goalScale
	end
end

local function step(crews: Instance)
	local id = player:GetAttribute("CrewId")
	local holder = type(id) == "number" and id > 0 and crews:FindFirstChild("Crew" .. id) or nil
	if not holder or player:GetAttribute("InVoyage") then
		enteredAt = 0
		lastCount = -1
		setOpen(false)
		return
	end
	if enteredAt == 0 then
		enteredAt = os.clock()
	end
	-- Un respiro antes de abrir: quien solo pasa corriendo no se topa con el menú.
	if os.clock() - enteredAt > 0.35 then
		setOpen(true)
	end
	local list = holder:FindFirstChild("Members") :: StringValue?
	local members = string.split(if list then list.Value else "", ",")
	if members[1] == "" then
		members = {}
	end
	local size = holder:GetAttribute("Size") :: number? or GameConfig.DefaultCrewSize
	local captain = tonumber(members[1]) == player.UserId
	titleText.Text = `CREW {id}`
	local touch = Input.isTouch()
	infoText.Text = if touch then `{#members}/{size} aboard` else `{#members}/{size} aboard  ·  walk out to leave`
	infoText.Size = UDim2.new(1, if touch then -90 else -52, 0, 28)
	leaveButton.Visible = touch
	-- Las vidas que tendrá cada quien, para todo el viaje, si zarpan ahora
	local big = #members >= ReviveConfig.BigCrew
	local lives = if big then ReviveConfig.BigCrewLives else ReviveConfig.Lives
	local each = if lives == 1 then "1 life each" else `{lives} lives each`
	local why = if big then ` in crews of {ReviveConfig.BigCrew} or more` else ""
	rulesText.Text = `♥ {each} for the whole voyage{why}  ·  nobody from outside can join`
	for index, seat in seats do
		local userId = tonumber(members[index]) or 0
		seat.Frame.Visible = index <= size
		seat.Star.Visible = index == 1 and userId ~= 0
		if userId ~= seat.UserId then
			seat.UserId = userId
			if userId ~= 0 then
				local other = Players:GetPlayerByUserId(userId)
				seat.Name.Text = if other then other.DisplayName else "..."
				seat.Name.TextColor3 = C.White
				Kit.photo(userId, seat.Photo)
			else
				seat.Name.Text = "open"
				seat.Name.TextColor3 = C.Muted
				seat.Photo.Image = ""
			end
		end
	end
	sizeRow.Visible = captain
	for value, button in sizeButtons do
		local allowed = value >= #members
		button.BackgroundColor3 = if value == size then C.Yellow elseif allowed then C.InkSoft else C.Ink
		button.TextTransparency = if allowed then 0 else 0.6
	end
	local count = holder:GetAttribute("Countdown")
	if type(count) == "number" then
		if count ~= lastCount then
			lastCount = count
			Audio.play(if count <= 0 then "Bocina" else "Objetivo", nil, 0.8, 1 + (5 - count) * 0.08)
		end
		launchButton.Text = `Setting sail in {count}  ·  Cancel`
		launchButton.BackgroundColor3 = C.Orange
		countText.Text = `Setting sail in {count}!`
	else
		lastCount = -1
		launchButton.Text = "SET SAIL!"
		launchButton.BackgroundColor3 = C.Green
		countText.Text = "Waiting for the captain's order..."
	end
	launchButton.Visible = captain
	countText.Visible = not captain
end

function CrewUi.start()
	build()
	local crews = ReplicatedStorage:WaitForChild("State"):WaitForChild("Crews")
	RunService.Heartbeat:Connect(function()
		step(crews)
	end)
end

return CrewUi
