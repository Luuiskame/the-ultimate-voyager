--!strict
-- El final del viaje: "FIN" arriba y, abajo, la tripulación con sus coronas y el botón de volver. El centro queda libre: ahí
-- amanece y saluda el Tragamares.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local TrophyConfig = require(ReplicatedStorage.Shared.Config.TrophyConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Input = require(script.Parent.Parent.Controllers.Input)
local DialogueUi = require(script.Parent.DialogueUi)
local Kit = require(script.Parent.Kit)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local EndingUi = {}

local FACE, CELL = 72, 112
local PATIENCE = 6 -- segundos que espera, como mucho, a que acaben de hablar
local shown: ScreenGui? = nil
local filming = false

-- La foto, la corona que se lleva y su nombre.
local function member(mate: Player, order: number): Frame
	local color, crown = C.Line, ""
	for _, trophy in TrophyConfig do
		if trophy.Id == mate:GetAttribute("Crown") then
			color, crown = trophy.Color, trophy.Name
		end
	end
	local cell = make("Frame", {
		Size = UDim2.fromOffset(CELL, 124),
		BackgroundTransparency = 1,
		LayoutOrder = order,
	}) :: Frame
	make("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 4),
		Size = UDim2.fromOffset(FACE, FACE),
		BackgroundColor3 = color:Lerp(C.Ink, 0.55),
		BorderSizePixel = 0,
		Image = `rbxthumb://type=AvatarHeadShot&id={mate.UserId}&w=150&h=150`,
		Parent = cell,
	}, { Kit.corner(FACE), Kit.stroke(color, 3) })
	label({
		Position = UDim2.fromOffset(2, FACE + 8),
		Size = UDim2.new(1, -4, 0, 22),
		Text = mate.DisplayName,
		RichText = false,
		TextSize = 17,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = cell,
	})
	label({
		Position = UDim2.fromOffset(2, FACE + 28),
		Size = UDim2.new(1, -4, 0, 20),
		Text = crown,
		TextSize = 15,
		TextColor3 = color,
		FontFace = Kit.BodyFont,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = cell,
	})
	return cell
end

-- Aparece con un rebote.
local function pop(object: GuiObject, delay: number)
	local scale = Kit.scaled(object)
	local goal = Kit.baseScale(scale)
	scale.Scale = 0
	task.delay(delay, function()
		if object.Parent then
			Kit.tween(scale, 0.5, { Scale = goal }, Enum.EasingStyle.Back)
		end
	end)
end

local function close()
	if filming then
		filming = false
		CameraController.stage(function()
			return nil
		end, 0)
	end
	if shown then
		shown:Destroy()
		shown = nil
		Input.setMenu("Final", false)
		GuiService.TouchControlsEnabled = true
	end
end

-- La postal: desde el mar, con el Tragamares saludando delante y, detrás, el Faro Viejo encendido.
local function postcard()
	local state = ReplicatedStorage:WaitForChild("State")
	CameraController.stage(function(age)
		local friend, isle = state:GetAttribute("BossTo"), state:GetAttribute("BossFrom")
		if typeof(friend) ~= "Vector3" or typeof(isle) ~= "Vector3" then
			return nil
		end
		local out = Vector3.new(friend.X - isle.X, 0, friend.Z - isle.Z).Unit
		local side = Vector3.new(out.Z, 0, -out.X)
		local eye = isle
			+ out * (306 + math.min(age, 20))
			+ side * 186
			+ Vector3.yAxis * (34 + math.sin(age * 0.5) * 1.5)
		return CFrame.lookAt(eye, isle + out * 96 - side * 14 + Vector3.yAxis * 44)
	end, 3600, 50)
end

local function open()
	if shown or player:GetAttribute("InVoyage") ~= true then
		return
	end
	local screen = Kit.screen("Final", 22)
	shown = screen
	Input.setMenu("Final", true)
	GuiService.TouchControlsEnabled = false -- ni palanca ni salto encima de la postal
	Audio.play("Fiesta")

	local head = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.03, 10), -- por debajo de la franja de cine
		Size = UDim2.fromOffset(620, 128),
		BackgroundTransparency = 1,
		Parent = screen,
	}) :: Frame
	label({
		Size = UDim2.new(1, 0, 0, 86),
		Text = "THE END",
		TextSize = 92,
		FontFace = Kit.NumberFont,
		TextColor3 = C.Yellow,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 4,
		Parent = head,
	})
	label({
		Position = UDim2.fromOffset(0, 86),
		Size = UDim2.new(1, 0, 0, 32),
		Text = "The light is home again",
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 2,
		Parent = head,
	})
	pop(head, 0)

	local crew: { Player } = {}
	for _, mate in Players:GetPlayers() do
		if mate:GetAttribute("InVoyage") == true then
			table.insert(crew, mate)
		end
	end
	local card = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(math.max(#crew * CELL + 40, 340), 210),
		Parent = screen,
	})
	local row = make("Frame", {
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.new(1, 0, 0, 124),
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	for index, mate in crew do
		member(mate, index).Parent = row
	end
	local back = Kit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(270, 52),
		Text = "Back to port",
		Parent = card,
	}, function()
		Net.event("VoyageAction"):FireServer("Leave")
	end)
	pop(card, 0.35)
	Kit.focus(back)
end

function EndingUi.start()
	local state = ReplicatedStorage:WaitForChild("State")
	local latest = 0
	local function refresh()
		latest += 1
		local mine = latest
		if state:GetAttribute("Phase") ~= "End" or player:GetAttribute("InVoyage") ~= true then
			close()
			return
		end
		if not filming then
			filming = true
			postcard()
		end
		-- La tarjeta tapa el cuadro de diálogo: que terminen antes la frase
		local limit = os.clock() + PATIENCE
		while DialogueUi.busy() and os.clock() < limit do
			task.wait(0.1)
		end
		if mine == latest then
			open()
		end
	end
	state:GetAttributeChangedSignal("Phase"):Connect(refresh)
	player:GetAttributeChangedSignal("InVoyage"):Connect(refresh)
	task.spawn(refresh) -- por si entra cuando ya ha salido el final
end

return EndingUi
