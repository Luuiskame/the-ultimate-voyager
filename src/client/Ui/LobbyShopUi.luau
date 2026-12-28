--!strict
-- Tienda del lobby: las armas de LobbyShopConfig, todas al mismo precio. Se abre desde su mostrador.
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
local Portrait = require(script.Parent.Portrait)
local WeaponIcon = require(script.Parent.WeaponIcon)

type Item = LobbyShopConfig.Item
type Card = { Item: Item, Frame: Frame, Button: TextButton, Price: number }

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local LobbyShopUi = {}

local IS_STUDIO = RunService:IsStudio()
local PROMPT = "AbrirTiendaLobby"
local ROBUX = utf8.char(0xE002) -- el símbolo de Robux, incluido en las fuentes de Roblox
local WIDTH, HEIGHT = 780, 606
local FACE = 50 -- el retrato de quien atiende
local CELL, GAP, COLUMNS = Vector2.new(240, 250), 12, 3 -- las fichas, en filas de tres

local screen: ScreenGui
local plate: Frame
local titleText: TextLabel
local panel: Frame
local fit: UIScale
local goalScale = 1
local list: ScrollingFrame
local cards: { Card } = {}
local turning: { () -> () } = {}
local open = false
local listeners: { (weapon: string, text: string, owned: boolean) -> () } = {}
local openedAt = Vector3.zero

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position else nil
end

-- Suya para siempre sin pagarla: es quien creó el juego, o se la regaló (server/Services/Gifts).
local function given(item: Item): boolean
	return player:GetAttribute("Owner") == true or player:GetAttribute("Gift_" .. item.Weapon) == "Permanente"
end

local function owns(item: Item): boolean
	return given(item) or player:GetAttribute("Owns_" .. item.Id) == true
end

local function refresh()
	for _, card in cards do
		local item, button = card.Item, card.Button
		if given(item) then
			button.Text = "Ya es tuya"
			button.BackgroundColor3 = C.Line
		elseif item.Pass == 0 and not IS_STUDIO then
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
		for _, listener in listeners do
			listener(item.Weapon, if owns(item) then "Ya es tuya" else `{ROBUX} {card.Price}`, owns(item))
		end
	end
end

-- Avisa del precio de cada arma, o de que ya es suya, ahora y cada vez que cambie (client/View/ShopView).
function LobbyShopUi.watch(listener: (weapon: string, text: string, owned: boolean) -> ())
	table.insert(listeners, listener)
	refresh()
end

local function press(item: Item)
	Audio.play("Click")
	if item.Pass > 0 then
		if not owns(item) then
			MarketplaceService:PromptGamePassPurchase(player, item.Pass)
		end
	elseif IS_STUDIO and not given(item) then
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
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Parent = list,
	}, { Kit.corner(8), Kit.stroke(C.Line, 1.5, 0.1) })
	local window = make("Frame", {
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 0, 100),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = frame,
	}, { Kit.corner(6) })
	showcase(item.Weapon, window)
	label({
		Position = UDim2.fromOffset(14, 113),
		Size = UDim2.new(1, -28, 0, 24),
		Text = item.Name,
		TextSize = 18,
		Parent = frame,
	})
	if item.Pass == 0 then
		label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 14),
			Size = UDim2.fromOffset(90, 22),
			Text = `{ROBUX} {item.Robux}`,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Outline = 1.6,
			Parent = frame,
		})
	end
	label({
		Position = UDim2.fromOffset(14, 137),
		Size = UDim2.new(1, -28, 0, 48),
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
		Size = UDim2.new(1, -20, 0, 52),
		TextSize = 19,
		Parent = frame,
	}, function()
		press(item)
	end)
	local card: Card = { Item = item, Frame = frame, Button = button, Price = item.Robux }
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
	local scale = Kit.baseScale(fit)
	panel.Size = UDim2.fromOffset(WIDTH, math.clamp((screen.AbsoluteSize.Y - 12) / scale, 300, HEIGHT))
	local start = Kit.titleInset(screen, WIDTH, scale)
	plate.Position = UDim2.new(0, start, 0.5, 0)
	local inset = start + FACE + 14
	titleText.Position, titleText.Size = UDim2.fromOffset(inset, 0), UDim2.new(1, -96 - inset, 1, 0)
end

local function build()
	screen = Kit.menuScreen("TiendaLobby", 32)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 0.03,
		Visible = false,
		Parent = screen,
	})
	fit = Kit.scaled(panel, nil, nil, Vector2.new(WIDTH, 430))
	local header = make("Frame", {
		Size = UDim2.new(1, 0, 0, 66),
		BackgroundColor3 = Color3.fromRGB(58, 84, 100),
		BorderSizePixel = 0,
		Parent = panel,
	}, { Kit.corner(10) })
	local face: ViewportFrame
	plate, face = Portrait.create(FACE, { AnchorPoint = Vector2.new(0, 0.5), Parent = header })
	Portrait.set(face, LobbyShopConfig.Keeper)
	titleText = label({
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
			CellSize = UDim2.fromOffset(CELL.X, CELL.Y),
			CellPadding = UDim2.fromOffset(GAP, GAP),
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

-- `weapon` = el arma desde la que se abre: sale ya a la vista.
function LobbyShopUi.open(weapon: string?)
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
	local first = cards[1]
	for index, card in cards do
		if card.Item.Weapon == weapon then
			first = card
			list.CanvasPosition = Vector2.new(0, (index - 1) // COLUMNS * (CELL.Y + GAP) * goalScale)
		end
	end
	Kit.focus(first.Button)
	Audio.play("Objetivo", nil, 0.6, 1.3)
end

function LobbyShopUi.start()
	build()
	refresh()
	ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
		if prompt.Name == PROMPT then
			LobbyShopUi.open(prompt:GetAttribute("Weapon") :: string?)
		end
	end)
	for _, item in LobbyShopConfig.Items do
		player:GetAttributeChangedSignal("Owns_" .. item.Id):Connect(function()
			refresh()
			if open and owns(item) then
				Audio.play("Fiesta")
				task.wait(0.3)
				Input.selectSlot(WeaponConfig.Weapons[item.Weapon].Slot)
			end
		end)
		player:GetAttributeChangedSignal("Gift_" .. item.Weapon):Connect(refresh)
	end
	player:GetAttributeChangedSignal("Owner"):Connect(refresh)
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
