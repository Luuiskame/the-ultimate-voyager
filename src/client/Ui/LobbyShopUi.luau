--!strict
-- Tienda del lobby: los 6 objetos de LobbyShopConfig. Se abre desde su mostrador.
-- La compra de un pase la pide siempre quien compra, desde su pantalla; quién lo tiene lo comprueba el
-- servidor (server/Services/LobbyShop).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LobbyShopConfig = require(ReplicatedStorage.Shared.Config.LobbyShopConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local Kit = require(script.Parent.Kit)
local WeaponIcon = require(script.Parent.WeaponIcon)

type Item = LobbyShopConfig.Item
type Card = { Item: Item, Button: TextButton, Price: number }

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local LobbyShopUi = {}

local IS_STUDIO = RunService:IsStudio()
local PROMPT = "AbrirTiendaLobby"
local ROBUX = utf8.char(0xE002) -- el símbolo de Robux, incluido en las fuentes de Roblox
local WIDTH, HEIGHT = 780, 606

local panel: Frame
local fit: UIScale
local goalScale = 1
local list: ScrollingFrame
local cards: { Card } = {}
local turning: { () -> () } = {}
local open = false
local openedAt = Vector3.zero

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position else nil
end

local function owns(item: Item): boolean
	return player:GetAttribute("Owns_" .. item.Id) == true
end

local function refresh()
	for _, card in cards do
		local item, button = card.Item, card.Button
		if item.Soon or item.Pass == 0 and not IS_STUDIO then
			button.Text = "Muy pronto"
			button.BackgroundColor3 = C.Line
		elseif item.Pass > 0 then
			button.Text = if owns(item) then "Ya es tuya" else `{ROBUX} {card.Price}`
			button.BackgroundColor3 = if owns(item) then C.Line else C.Green
		else
			-- Sin pase creado no se puede cobrar; en Studio se prueba gratis.
			button.Text = if owns(item) then "Quitar" else "Probar gratis"
			button.BackgroundColor3 = if owns(item) then C.Orange else C.Teal
		end
	end
end

local function press(item: Item)
	Audio.play("Click")
	if item.Pass > 0 then
		if not owns(item) then
			MarketplaceService:PromptGamePassPurchase(player, item.Pass)
		end
	elseif item.Weapon and IS_STUDIO then
		Net.event("LobbyShopTry"):FireServer(item.Id)
	end
end

-- El arma da vueltas despacio en su vitrina: se mueve la cámara, no el modelo.
local function showcase(id: string, parent: Instance)
	local view = WeaponIcon.create(id, { Size = UDim2.fromScale(1, 1), Parent = parent })
	local camera = view.CurrentCamera :: Camera
	local model = view:FindFirstChildOfClass("Model") :: Model
	local center = CFrame.new(model:GetBoundingBox().Position)
	local offset = center:ToObjectSpace(camera.CFrame)
	table.insert(turning, function()
		camera.CFrame = center * CFrame.Angles(0, math.sin(os.clock() * 0.7) * 0.9, 0) * offset
	end)
end

local function addCard(item: Item, order: number)
	local frame = make("Frame", {
		LayoutOrder = order,
		BackgroundColor3 = C.InkSoft,
		BackgroundTransparency = if item.Soon then 0.45 else 0.1,
		BorderSizePixel = 0,
		Parent = list,
	}, { Kit.corner(8), Kit.stroke(if item.Soon then C.Line else C.Yellow, 1.5, if item.Soon then 0.5 else 0.1) })
	local window = make("Frame", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 0, 108),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = frame,
	}, { Kit.corner(6) })
	if item.Weapon then
		showcase(item.Weapon, window)
	else
		label({
			Size = UDim2.fromScale(1, 1),
			Text = "?",
			TextSize = 64,
			TextColor3 = C.Line,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = window,
		})
	end
	label({
		Position = UDim2.fromOffset(14, 122),
		Size = UDim2.new(1, -28, 0, 26),
		Text = if item.Soon or item.Pass > 0
			then item.Name
			else `{item.Name}  <font color="#BCC0C8" size="16">{ROBUX} {item.Robux}</font>`,
		TextSize = 18,
		TextColor3 = if item.Soon then C.Muted else C.White,
		Parent = frame,
	})
	label({
		Position = UDim2.fromOffset(14, 148),
		Size = UDim2.new(1, -28, 0, 50),
		Text = item.Text,
		TextSize = 15,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = frame,
	})
	local button = Kit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -24, 0, 38),
		TextSize = 17,
		Selectable = not item.Soon,
		Parent = frame,
	}, function()
		press(item)
	end)
	local card: Card = { Item = item, Button = button, Price = item.Robux }
	table.insert(cards, card)
	if item.Pass > 0 then
		-- El precio de verdad es el que diga Roblox (puede haber descuento o precio por región).
		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(item.Pass, Enum.InfoType.GamePass)
			end)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				card.Price = info.PriceInRobux
				refresh()
			end
		end)
	end
end

local function fitHeight()
	local room = (panel.Parent :: ScreenGui).AbsoluteSize.Y - 12
	panel.Size = UDim2.fromOffset(WIDTH, math.clamp(room / Kit.baseScale(fit), 300, HEIGHT))
end

local function build()
	local screen = Kit.screen("TiendaLobby", 32)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 0.03,
		Visible = false,
		Parent = screen,
	})
	fit = Kit.scaled(panel)
	local header = make("Frame", {
		Size = UDim2.new(1, 0, 0, 66),
		BackgroundColor3 = Color3.fromRGB(58, 84, 100),
		BorderSizePixel = 0,
		Parent = panel,
	}, { Kit.corner(10) })
	label({
		Position = UDim2.fromOffset(24, 0),
		Size = UDim2.new(1, -120, 1, 0),
		Text = "TIENDA DEL LOBBY",
		TextSize = 33,
		FontFace = Kit.NumberFont,
		Outline = 2,
		Parent = header,
	})
	Kit.close({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Parent = header,
	}, function()
		Audio.play("Click")
		LobbyShopUi.close()
	end)
	list = make("ScrollingFrame", {
		Position = UDim2.fromOffset(14, 78),
		Size = UDim2.new(1, -20, 1, -88),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.Line,
		Parent = panel,
	}, {
		make("UIGridLayout", {
			CellSize = UDim2.fromOffset(240, 250),
			CellPadding = UDim2.fromOffset(12, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		Kit.padding(3, 3),
	})
	for order, item in LobbyShopConfig.Items do
		addCard(item, order)
	end
	Kit.onResize(screen, fitHeight)
end

function LobbyShopUi.close()
	if not open then
		return
	end
	open = false
	Input.setMenu("TiendaLobby", false)
	Kit.focus(nil)
	panel.Visible = false
	fit.Scale = goalScale
end

function LobbyShopUi.open()
	if open then
		return
	end
	open = true
	openedAt = rootPosition() or Vector3.zero
	refresh()
	fitHeight()
	panel.Visible = true
	goalScale = Kit.baseScale(fit)
	fit.Scale = goalScale * 0.4
	Kit.tween(fit, 0.3, { Scale = goalScale }, Enum.EasingStyle.Back)
	Input.setMenu("TiendaLobby", true)
	Kit.focus(cards[1].Button)
	Audio.play("Objetivo", nil, 0.6, 1.3)
end

function LobbyShopUi.start()
	build()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == PROMPT then
			LobbyShopUi.open()
		end
	end)
	for _, item in LobbyShopConfig.Items do
		player:GetAttributeChangedSignal("Owns_" .. item.Id):Connect(function()
			refresh()
			local weapon = item.Weapon
			if open and weapon and owns(item) then
				Audio.play("Fiesta")
				task.wait(0.3)
				Input.selectSlot(WeaponConfig.Weapons[weapon].Slot)
			end
		end)
	end
	RunService.RenderStepped:Connect(function()
		if not open then
			return
		end
		for _, turn in turning do
			turn()
		end
		local here = rootPosition()
		if not here or (here - openedAt).Magnitude > 16 then
			LobbyShopUi.close()
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.X then
			LobbyShopUi.close()
		end
	end)
end

return LobbyShopUi
