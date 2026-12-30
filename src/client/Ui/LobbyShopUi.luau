--!strict
-- Tienda del lobby, en tres pestañas: las armas de LobbyShopConfig, y las auras y skins de pago de CosmeticConfig. Se abre
-- desde su mostrador, desde lo que hay a la vista y desde la taquilla (Ui/RewardUi).
-- La compra de un pase la pide siempre quien compra, desde su pantalla; quién lo tiene lo comprueba el
-- servidor (server/Services/LobbyShop).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local LobbyShopConfig = require(ReplicatedStorage.Shared.Config.LobbyShopConfig)
local Locker = require(ReplicatedStorage.Shared.Locker)
local Net = require(ReplicatedStorage.Shared.Net)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local AuraView = require(script.Parent.Parent.View.AuraView)
local CosmeticIcon = require(script.Parent.CosmeticIcon)
local Kit = require(script.Parent.Kit)
local Notices = require(script.Parent.Notices)
local Portrait = require(script.Parent.Portrait)
local WeaponIcon = require(script.Parent.WeaponIcon)

type Item = LobbyShopConfig.Item
type Card = { Item: Item, Frame: Frame, Button: TextButton }
type Look = { Item: CosmeticConfig.Cosmetic, Button: TextButton? } -- sin botón hasta que se abre su pestaña
type Tab = "Weapons" | "Auras" | "Skins"

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local LobbyShopUi = {}

local IS_STUDIO = RunService:IsStudio()
local PROMPT = "AbrirTiendaLobby"
local ROBUX = utf8.char(0xE002) -- el símbolo de Robux, incluido en las fuentes de Roblox
local WIDTH, HEIGHT = 780, 606
local FACE = 50 -- el retrato de quien atiende
local ROOM, TALL, GAP = 744, 250, 12 -- lo que hay para las fichas, su alto y lo que las separa
local TRIAL = 20 -- segundos que dura puesta un aura que se prueba
local TABS: { Tab } = { "Weapons", "Auras", "Skins" }
local COLUMNS: { [Tab]: number } = { Weapons = 3, Auras = 2, Skins = 3 } -- las auras, más anchas

local screen: ScreenGui
local plate: Frame
local panel: Frame
local fit: UIScale
local goalScale = 1
local tab: Tab = "Weapons"
local tabButtons: { [Tab]: TextButton } = {}
local lists: { [Tab]: ScrollingFrame } = {}
local cards: { Card } = {}
local looks: { Look } = {}
local turning: { [Tab]: { (dt: number) -> () } } = { Weapons = {}, Auras = {}, Skins = {} }
local open = false
local listeners: { (id: string, text: string, off: boolean) -> () } = {}
local prices: { [string]: number? } = {} -- lo que vale cada arma, aura y skin. Sin precio, no está a la venta
local openedAt = Vector3.zero

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position else nil
end

-- En qué pestaña va un aura o una skin.
local function tabOf(item: CosmeticConfig.Cosmetic): Tab
	return if item.Weapon then "Skins" else "Auras"
end

-- Suya para siempre sin pagarla: es quien creó el juego, o se la regaló (server/Services/Gifts).
local function given(item: Item): boolean
	return player:GetAttribute("Owner") == true or player:GetAttribute("Gift_" .. item.Weapon) == "Permanente"
end

local function owns(item: Item): boolean
	return given(item) or player:GetAttribute("Owns_" .. item.Id) == true
end

local function tagOf(price: number?): string
	return if price then `{ROBUX} {price}` else "Coming soon"
end

-- Un aura o una skin: si ya la tiene, se la pone o se la quita desde aquí.
local function refreshLooks()
	for _, look in looks do
		local item, button = look.Item, look.Button
		local owned, wears = Locker.owns(player, item.Id), Locker.wears(player, item.Id)
		-- Sin pase no se puede cobrar: que su cartel no prometa un precio
		local price = if item.Pass > 0 or IS_STUDIO then prices[item.Id] else nil
		for _, listener in listeners do
			listener(item.Id, if owned then "You own it" else tagOf(price), owned or not price)
		end
		if not button then
			continue
		elseif owned then
			button.Text = if wears then "Take off" else "Wear"
			button.BackgroundColor3 = if wears then C.Orange else C.Teal
		elseif item.Pass > 0 then
			button.Text = tagOf(price)
			button.BackgroundColor3 = if price then C.Green else C.Line
		else
			button.Text = if IS_STUDIO then "Get it free" else "Coming soon"
			button.BackgroundColor3 = if IS_STUDIO then C.Teal else C.Line
		end
	end
end

local function refresh()
	refreshLooks()
	for _, card in cards do
		local item, button = card.Item, card.Button
		local price = prices[item.Id]
		if given(item) then
			button.Text = "You own it"
			button.BackgroundColor3 = C.Line
		elseif item.Pass == 0 and not IS_STUDIO then
			button.Text = "Coming soon"
			button.BackgroundColor3 = C.Line
		elseif item.Pass > 0 then
			button.Text = if owns(item) then "You own it" else tagOf(price)
			button.BackgroundColor3 = if owns(item) or not price then C.Line else C.Green
		else
			-- Sin pase creado no se puede cobrar; en Studio se prueba gratis.
			button.Text = if owns(item) then "Put away" else "Try for free"
			button.BackgroundColor3 = if owns(item) then C.Orange else C.Teal
		end
		for _, listener in listeners do
			listener(item.Weapon, if owns(item) then "You own it" else tagOf(price), owns(item) or not price)
		end
	end
end

-- Avisa de lo que vale cada arma, aura y skin, ahora y cada vez que cambie (client/View/ShopView). `off` = no hay nada que
-- comprar: ya es suya, o no está a la venta.
function LobbyShopUi.watch(listener: (id: string, text: string, off: boolean) -> ())
	table.insert(listeners, listener)
	refresh()
end

local function press(item: Item)
	Audio.play("Click")
	if item.Pass > 0 then
		if prices[item.Id] and not owns(item) then
			MarketplaceService:PromptGamePassPurchase(player, item.Pass)
		end
	elseif IS_STUDIO and not given(item) then
		Net.event("LobbyShopTry"):FireServer(item.Id)
	end
end

local function pressLook(item: CosmeticConfig.Cosmetic)
	Audio.play("Click")
	if Locker.owns(player, item.Id) then
		Net.event("LockerAction"):FireServer("Wear", item.Id, not Locker.wears(player, item.Id))
	elseif item.Pass > 0 then
		if prices[item.Id] then
			MarketplaceService:PromptGamePassPurchase(player, item.Pass)
		end
	elseif IS_STUDIO then
		Net.event("LobbyShopTry"):FireServer(item.Id)
	end
end

-- Se la ve puesta un rato, sin comprarla. La tienda se aparta: en un teléfono taparía a quien se la prueba.
local function try(item: CosmeticConfig.Cosmetic)
	Audio.play("Click")
	LobbyShopUi.close()
	AuraView.try(item.Id, TRIAL)
	Notices.show(`Trying on <b>{item.Name}</b> for {TRIAL} seconds. Go on, run around!`, "Good")
end

-- El arma da vueltas despacio en su vitrina: se mueve la cámara, no el modelo.
local function showcase(id: string, parent: Instance)
	local view = WeaponIcon.create(id, { Size = UDim2.fromScale(1, 1), Parent = parent }, "", 2.2)
	CosmeticIcon.edge(id, view)
	local camera = view.CurrentCamera :: Camera
	local model = view:FindFirstChildOfClass("Model") :: Model
	local center = CFrame.new(model:GetBoundingBox().Position)
	local offset = center:ToObjectSpace(camera.CFrame)
	table.insert(turning.Weapons, function()
		camera.CFrame = center * CFrame.Angles(0, math.sin(os.clock() * 0.7) * 0.9, 0) * offset
	end)
end

-- La ficha, sin sus botones: la vitrina, el nombre, el precio y lo que cuenta de ella. Devuelve también la vitrina. Con
-- `beside`, la vitrina no va encima del texto, sino a su derecha y más alta: las auras suben mucho.
local function sheet(
	parent: Instance,
	order: number,
	name: string,
	text: string,
	price: number?,
	beside: boolean?
): (Frame, Frame)
	local frame: Frame = make("Frame", {
		LayoutOrder = order,
		BackgroundColor3 = C.InkSoft,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Parent = parent,
	}, { Kit.corner(8), Kit.stroke(C.Line, 1.5, 0.1) })
	local window: Frame = make("Frame", {
		Position = if beside then UDim2.new(0.44, 0, 0, 10) else UDim2.fromOffset(10, 10),
		Size = if beside then UDim2.new(0.56, -10, 0, 168) else UDim2.new(1, -20, 0, 100),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = frame,
	}, { Kit.corner(6) })
	label({
		Position = UDim2.fromOffset(14, if beside then 14 else 113),
		Size = if beside then UDim2.new(0.44, -20, 0, 24) else UDim2.new(1, -28, 0, 24),
		Text = name,
		TextSize = 18,
		Parent = frame,
	})
	if price then
		label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 14),
			Size = UDim2.fromOffset(90, 22),
			Text = `{ROBUX} {price}`,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 3,
			Outline = 1.6,
			Parent = frame,
		})
	end
	label({
		Position = UDim2.fromOffset(14, if beside then 42 else 137),
		Size = if beside then UDim2.new(0.44, -22, 0, 136) else UDim2.new(1, -28, 0, 48),
		Text = text,
		TextSize = 15,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = frame,
	})
	return frame, window
end

-- El precio de verdad es el que diga Roblox (puede haber descuento o precio por región).
local function askPrice(id: string, pass: number)
	if pass <= 0 then
		return
	end
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(pass, Enum.InfoType.GamePass)
		end)
		if ok and type(info) == "table" then
			prices[id] = if info.IsForSale then info.PriceInRobux else nil
			refresh()
		end
	end)
end

local function addCard(item: Item, order: number)
	local frame, window = sheet(lists.Weapons, order, item.Name, item.Text, if item.Pass == 0 then item.Robux else nil)
	showcase(item.Weapon, window)
	local button = Kit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 52),
		TextSize = 19,
		Parent = frame,
	}, function()
		press(item)
	end)
	table.insert(cards, { Item = item, Frame = frame, Button = button })
	prices[item.Id] = item.Robux
	askPrice(item.Id, item.Pass)
end

-- Un aura o una skin. Un aura, además, se puede probar.
local function addLook(look: Look, order: number)
	local item = look.Item
	local which = tabOf(item)
	local about = if item.Weapon
		then `<font color="#FFFFFF">{WeaponConfig.Weapons[item.Weapon].Name}.</font> {item.Text}`
		else item.Text
	local half = item.Weapon == nil
	local price = if item.Pass == 0 and IS_STUDIO then item.Robux else nil
	local frame, window = sheet(lists[which], order, item.Name, about, price, half)
	-- Los retratos, de uno en uno: abrir la pestaña no da un tirón
	task.delay(order / 30, function()
		local icon = CosmeticIcon.create(item.Id, { Size = UDim2.fromScale(1, 1), Parent = window }, 2.2)
		table.insert(turning[which], icon.Step)
	end)
	if half then
		Kit.button({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 10, 1, -10),
			Size = UDim2.new(0.5, -14, 0, 52),
			Text = "Try it on",
			TextSize = 17,
			BackgroundColor3 = C.Blue,
			Parent = frame,
		}, function()
			try(item)
		end)
	end
	look.Button = Kit.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -10, 1, -10),
		Size = UDim2.new(if half then 0.5 else 1, if half then -14 else -20, 0, 52),
		TextSize = if half then 17 else 19,
		Parent = frame,
	}, function()
		pressLook(item)
	end)
end

local function fitHeight()
	local scale = Kit.baseScale(fit)
	panel.Size = UDim2.fromOffset(WIDTH, math.clamp((screen.AbsoluteSize.Y - 12) / scale, 300, HEIGHT))
	local start = Kit.titleInset(screen, WIDTH, scale)
	plate.Position = UDim2.new(0, start, 0.5, 0)
	-- Las pestañas, desde el retrato hasta la X
	local from = start + FACE + 14
	local wide = math.min((WIDTH - 66 - from) / #TABS, 178)
	for index, which in TABS do
		tabButtons[which].Position = UDim2.new(0, from + (index - 1) * wide, 0.5, 0)
		tabButtons[which].Size = UDim2.fromOffset(wide - 8, 48)
	end
end

local function show(which: Tab)
	tab = which
	if not lists[which] then
		lists[which] = make("ScrollingFrame", {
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
				CellSize = UDim2.fromOffset((ROOM - GAP * (COLUMNS[which] - 1)) / COLUMNS[which], TALL),
				CellPadding = UDim2.fromOffset(GAP, GAP),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Kit.padding(3, 3),
		})
		if which == "Weapons" then
			for order, item in LobbyShopConfig.Items do
				addCard(item, order)
			end
		else
			local order = 0
			for _, look in looks do
				if tabOf(look.Item) == which then
					order += 1
					addLook(look, order)
				end
			end
		end
	end
	for id, list in lists do
		list.Visible = id == which
	end
	for id, button in tabButtons do
		button.BackgroundColor3 = if id == which then C.Teal else C.Ink
		button.BackgroundTransparency = if id == which then 0.25 else 0.45
	end
	refresh()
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
	for _, which in TABS do
		tabButtons[which] = Kit.button({
			AnchorPoint = Vector2.new(0, 0.5),
			Text = Kit.upper(which),
			TextSize = 22,
			FontFace = Kit.NumberFont,
			Parent = header,
		}, function()
			Audio.play("Click")
			show(which)
			Kit.focus(tabButtons[which])
		end)
	end
	Kit.close({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Parent = header,
	}, function()
		Audio.play("Click")
		LobbyShopUi.close()
	end)
	show("Weapons")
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

-- `target` = el arma, el aura o la skin desde la que se abre: sale ya a la vista.
function LobbyShopUi.open(target: string?)
	if open then
		return
	end
	open = true
	openedAt = rootPosition() or Vector3.zero
	local look = if target then CosmeticConfig.Items[target] else nil
	show(if look then tabOf(look) else "Weapons")
	fitHeight()
	panel.Visible = true
	goalScale = Kit.baseScale(fit)
	fit.Scale = goalScale * 0.4
	Kit.tween(fit, 0.3, { Scale = goalScale }, Enum.EasingStyle.Back)
	Input.setMenu("TiendaLobby", true)
	local shown: { { Id: string, Button: TextButton } } = {}
	if look then
		for _, item in looks do
			if item.Button and tabOf(item.Item) == tab then
				table.insert(shown, { Id = item.Item.Id, Button = item.Button })
			end
		end
	else
		for _, card in cards do
			table.insert(shown, { Id = card.Item.Weapon, Button = card.Button })
		end
	end
	local first = shown[1]
	lists[tab].CanvasPosition = Vector2.zero
	for index, item in shown do
		if item.Id == target then
			first = item
			lists[tab].CanvasPosition = Vector2.new(0, (index - 1) // COLUMNS[tab] * (TALL + GAP) * goalScale)
		end
	end
	Kit.focus(first.Button)
	Audio.play("Objetivo", nil, 0.6, 1.3)
end

function LobbyShopUi.start()
	for _, item in CosmeticConfig.List do
		if item.Robux then
			prices[item.Id] = item.Robux
			table.insert(looks, { Item = item, Button = nil })
			askPrice(item.Id, item.Pass)
		end
	end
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
	-- Las auras y las skins: lo que tiene y lo que lleva
	task.spawn(function()
		player:WaitForChild(Locker.NAME).AttributeChanged:Connect(function(name)
			local id = string.match(name, "^Has_(.+)$")
			if id then
				refreshLooks()
				if open and Locker.has(player, id) then
					Audio.play("Fiesta")
				end
			end
		end)
	end)
	player.AttributeChanged:Connect(function(name)
		if name == "Aura" or string.sub(name, 1, 5) == "Skin_" then
			refreshLooks()
		end
	end)
	RunService.RenderStepped:Connect(function(dt)
		if not open then
			return
		end
		for _, turn in turning[tab] do
			turn(dt)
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
