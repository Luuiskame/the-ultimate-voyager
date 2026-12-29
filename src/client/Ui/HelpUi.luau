--!strict
-- Tarjeta de controles (H, cruceta arriba o su botón en táctil), con los ajustes, y los botones redondos: ayuda, música, la
-- bolsa (en el lobby, las recompensas) y, para quien creó el juego, regalar armas. Solo dentro de Studio, también el panel de
-- pruebas (P).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Locker = require(ReplicatedStorage.Shared.Locker)
local Net = require(ReplicatedStorage.Shared.Net)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Input = require(script.Parent.Parent.Controllers.Input)
local Settings = require(script.Parent.Parent.Controllers.Settings)
local BagUi = require(script.Parent.BagUi)
local GiftUi = require(script.Parent.GiftUi)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local Notices = require(script.Parent.Notices)
local RewardUi = require(script.Parent.RewardUi)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local HelpUi = {}

local KEYBOARD = {
	{ "W A S D", "Move" },
	{ "SHIFT", "Sprint" },
	{ "SPACE", "Jump · again in midair" },
	{ "Q", "Dash (2 charges)" },
	{ "C / CTRL", "Slide · dive when swimming" },
	{ "CLICK", "Attack" },
	{ "RIGHT CLICK", "Weapon power" },
	{ "R", "Reload" },
	{ "1-9 / WHEEL", "Switch weapon" },
	{ "F", "Heal" },
	{ "B", "Bag · in the lobby, rewards" },
	{ "E", "Use · pick things up" },
	{ "V", "Bring a crewmate back" },
	{ "M", "Music" },
	{ "H", "Show or hide this" },
}
local GAMEPAD = {
	{ "STICK", "Move · all the way to sprint" },
	{ "A", "Jump · again in midair" },
	{ "B", "Dash (2 charges)" },
	{ "L1", "Slide · dive when swimming" },
	{ "R2", "Attack" },
	{ "L2", "Weapon power" },
	{ "R1", "Reload" },
	{ "D-PAD ◄ ►", "Switch weapon" },
	{ "Y", "Heal" },
	{ "D-PAD ▼", "Bag · in the lobby, rewards" },
	{ "X", "Use · pick things up" },
	{ "R3", "Bring a crewmate back" },
	{ "D-PAD ▲", "Show or hide this" },
	{ "SELECT", "Music" },
}
-- Con @, el icono de ese botón.
local TOUCH = {
	{ "STICK", "Move · all the way to sprint" },
	{ "DRAG", "Look around, buttons included" },
	{ "ARROW", "Jump · again in midair" },
	{ "@Dash", "Dash (2 charges)" },
	{ "@Slide", "Slide · dive when swimming" },
	{ "@Fire", "Attack · aim and it fires itself" },
	{ "@Power", "Weapon power" },
	{ "@Reload", "Reload" },
	{ "@Heal", "Heal" },
	{ "SLOTS", "Tap a weapon to draw it" },
	{ "@Bag", "Bag: use, sort and drop" },
	{ "PROMPTS", "Tap them: use, pick things up" },
	{ "@Music", "Music" },
	{ "@Help", "Show or hide this" },
}

local screen: ScreenGui
local help: Frame
local titleText: TextLabel
local helpScale: UIScale
local rows: Frame
local tuning: Frame -- los ajustes, debajo de los controles
local fireButton: TextButton -- táctil
local speedButton: TextButton -- táctil
local showButton: TextButton -- qué se lleva sobre la cabeza: solo para quien tiene algo que llevar
local leaveButton: TextButton
local closeButton: TextButton
local bar: ScreenGui -- táctil: en la barra de arriba
local menu: Frame -- teclado y mando: abajo a la izquierda
-- Place = lleva un botón a su sitio en la fila.
type Set = {
	Help: Kit.Round,
	Music: Kit.Round,
	Bag: Kit.Round,
	Reward: Kit.Round,
	Gift: Kit.Round,
	News: Frame,
	Place: (Kit.Round, number) -> (),
}
local sets: { Set } = {}
local DARK = Color3.fromRGB(58, 60, 66)
local ROW = 26
local COLUMN = 320
local TOP = 46 -- lo que ocupa el título
local TUNING = 54 -- y los ajustes
local SPEEDS = { { 0.7, "slow" }, { 1, "normal" }, { 1.4, "fast" }, { 1.9, "very fast" } } :: { { any } }
local grid: UIGridLayout
local cardSize = Vector2.zero -- de la tarjeta, sin el botón de abandonar
local pinned = false -- abierta a propósito con H
local dismissed = Settings.Welcomed
local WELCOME = 14 -- segundos que se enseña sola al llegar

-- En el lobby, con teclado o mando, acompaña desde la esquina y el ratón sigue apuntando. En el viaje, en táctil o si hay algo
-- que elegir en los ajustes, es un menú y va al centro.
local function isCentral(): boolean
	local choosing = pinned and #Locker.shows(player) > 0
	return player:GetAttribute("InVoyage") == true or Input.isTouch() or choosing
end

local function fill()
	for _, child in rows:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local entries = if Input.isGamepad() then GAMEPAD elseif Input.isTouch() then TOUCH else KEYBOARD
	-- Un teléfono tumbado es bajito: ahí, en dos columnas y con la letra más grande.
	local columns = if Input.isTouch() then 2 else 1
	local lines = math.ceil(#entries / columns)
	grid.FillDirectionMaxCells = lines
	local tall = TOP + lines * ROW + 10
	local touch = Input.isTouch()
	local proud = isCentral() and #Locker.shows(player) > 0
	tuning.Visible = touch or proud
	tuning.Position = UDim2.fromOffset(16, tall)
	fireButton.Visible, speedButton.Visible, showButton.Visible = touch, touch, proud
	local options: { TextButton } = {}
	for _, button in { fireButton, speedButton, showButton } do
		if button.Visible then
			table.insert(options, button)
		end
	end
	for index, button in options do
		button.Position = UDim2.new((index - 1) / #options, if index > 1 then 5 else 0, 0, 0)
		button.Size = UDim2.new(1 / #options, if #options > 1 then -5 else 0, 1, 0)
	end
	cardSize = Vector2.new(columns * (COLUMN + 16) + 16, tall + (if tuning.Visible then TUNING else 0))
	for index, entry in entries do
		local row = make("Frame", {
			LayoutOrder = index,
			BackgroundTransparency = 1,
			Parent = rows,
		})
		local cap = make("Frame", {
			Size = UDim2.fromOffset(104, 21),
			BackgroundColor3 = Color3.fromRGB(236, 237, 240),
			BorderSizePixel = 0,
			Parent = row,
		}, { Kit.corner(4) })
		local icon = string.match(entry[1], "^@(%w+)")
		if icon then
			Icons.tint(Icons.create(icon, 18, { Parent = cap }), DARK)
		else
			label({
				Size = UDim2.fromScale(1, 1),
				Text = entry[1],
				TextSize = 12,
				TextColor3 = DARK,
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = cap,
			})
		end
		label({
			Position = UDim2.fromOffset(114, 0),
			Size = UDim2.new(1, -114, 0, 22),
			Text = entry[2],
			TextSize = 17,
			FontFace = Kit.BodyFont,
			Parent = row,
		})
	end
end

local function speedIndex(): number
	for index, speed in SPEEDS do
		if speed[1] >= Settings.LookSpeed - 0.01 then
			return index
		end
	end
	return #SPEEDS
end

local function showSettings()
	fireButton.Text = `Auto-fire: {if Settings.AutoFire then "on" else "off"}`
	fireButton.BackgroundColor3 = if Settings.AutoFire then C.Green else C.InkSoft
	speedButton.Text = `Camera: {SPEEDS[speedIndex()][2]}`
	local what = Locker.showing(player)
	showButton.Text = `Show off: {Locker.showName(player, what)}`
	showButton.BackgroundColor3 = if what == "None" then C.InkSoft else C.Orange
end

local wasCentral = false
local staged = false -- hay una escena de cine: la ayuda y sus botones se esconden (ver CineUi)

local function refresh()
	local voyage = player:GetAttribute("InVoyage") == true
	-- La primera vez que se llega al lobby se enseña sola un rato (luego estorbaría para ver los monumentos). Después, y en
	-- el viaje, solo si la pides.
	local boarding = (player:GetAttribute("CrewId") :: number? or 0) ~= 0 -- ahí manda el panel de tripulación
	local touch = Input.isTouch()
	local central = isCentral()
	if central ~= wasCentral then
		wasCentral = central
		fill()
	end
	local show = pinned
	if not central then
		show = not Input.MenuOpen and (pinned or not boarding and not dismissed) -- se aparta si se abre un panel
	end
	local fit = Kit.baseScale(helpScale)
	help.Visible = show
	help.BackgroundTransparency = if central then 0.06 else 0.3
	help.AnchorPoint = if central then Vector2.new(0.5, 0.5) else Vector2.new(0, 1)
	help.Position = if central then UDim2.fromScale(0.5, 0.5) else UDim2.new(0, 18, 1, -14 - Hud.ROW * fit)
	Input.setMenu("Ayuda", pinned and central)
	bar.Enabled = touch and not Input.MenuOpen and not staged
	menu.Visible = not touch and not boarding
	menu.Position = UDim2.new(0, 20, 1, -12 - 10 * fit)
	local pad = Input.isGamepad()
	for _, set in sets do
		local out = player:GetAttribute("Out") == true -- sin vidas: ahí va la tarjeta de volver
		set.Bag.Button.Visible = voyage and not out
		set.Reward.Button.Visible = not voyage -- en el lobby no hay bolsa: ocupa su hueco
		set.News.Visible = RewardUi.ready()
		set.Gift.Button.Visible = player:GetAttribute("Admin") == true and not out
		Icons.set(set.Music.Icon, if Audio.MusicEnabled then "Music" else "MusicOff")
	end
	local keys = sets[2]
	keys.Help.Key(if pad then "▲" else "H")
	keys.Music.Key(if pad then "SELECT" else "M")
	keys.Bag.Key(if pad then "▼" else "B")
	keys.Reward.Key(if pad then "▼" else "B")
	keys.Gift.Key(if pad then "" else "G")
	closeButton.Visible = pinned and central
	leaveButton.Visible = pinned and voyage
	help.Size = UDim2.fromOffset(cardSize.X, if pinned and voyage then cardSize.Y + 58 else cardSize.Y)
	titleText.Position = UDim2.fromOffset(if central then Kit.titleInset(screen, cardSize.X, fit) else 18, 10)
end

function HelpUi.toggle()
	if staged then
		return
	elseif pinned then
		pinned = false
	elseif help.Visible then
		dismissed = true
	else
		pinned = true
	end
	refresh()
	Kit.focus(if closeButton.Visible then closeButton else nil)
end

local function toggleMusic()
	Notices.show(if Audio.toggleMusic() then "Music: on" else "Music: off")
	refresh()
end

-- Los botones de menú. En táctil van en la barra de arriba, junto a los de Roblox, sin nombre ni tecla.
local function buildButtons(parent: Instance, size: number, step: number, topbar: boolean)
	local function place(round: Kit.Round, index: number)
		round.Button.Position = if topbar
			then UDim2.new(1, -12 - (index - 1) * step, 0.5, 0)
			else UDim2.new(0, (index - 1) * step, 1, 0)
	end
	local function add(index: number, name: string, icon: string, onClick: () -> ()): Kit.Round
		local round = Kit.round({ Name = name, Icon = icon, Size = size }, {
			AnchorPoint = if topbar then Vector2.new(1, 0.5) else Vector2.new(0, 1),
			Parent = parent,
		}, onClick)
		place(round, index)
		if topbar then
			round.Name.Visible = false
			round.Icon.Position = UDim2.fromScale(0.5, 0.5)
		end
		return round
	end
	local reward = add(3, "Rewards", "Reward", RewardUi.toggle)
	table.insert(sets, {
		Help = add(1, "Help", "Help", HelpUi.toggle),
		Music = add(2, "Music", "Music", toggleMusic),
		Bag = add(3, "Bag", "Bag", BagUi.toggle),
		Reward = reward,
		News = make("Frame", { -- hay algo que cobrar
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(if topbar then 0.86 else 0.12, 0.14), -- al otro lado va la tecla
			Size = UDim2.fromScale(0.36, 0.36),
			BackgroundColor3 = C.Orange,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 5,
			Parent = reward.Button,
		}, {
			make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Kit.stroke(C.White, 1.5, 0.1),
			label({
				Size = UDim2.fromScale(1, 1),
				Text = "!",
				TextScaled = true,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 6,
			}),
		}),
		Gift = add(4, "Gift", "Gift", GiftUi.toggle),
		Place = place,
	})
end

local function buildMenus()
	bar = Kit.screen("Barra", 40)
	bar.ScreenInsets = Enum.ScreenInsets.TopbarSafeInsets
	buildButtons(bar, 40, 48, true)
	menu = make("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.fromOffset(365, 74),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	Kit.scaled(menu)
	buildButtons(menu, 74, 95, false)
end

local function buildHelp()
	help = Kit.panel({
		BackgroundTransparency = 0.3,
		Parent = screen,
	})
	-- Con el dedo tiene que caber la tarjeta de dos columnas con sus ajustes y su botón de abandonar.
	helpScale = Kit.scaled(help, nil, 1.2, Vector2.new(2 * (COLUMN + 16) + 16, TOP + 7 * ROW + 68 + TUNING))
	titleText = label({
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.fromOffset(300, 26),
		Text = "CONTROLS",
		TextSize = 24,
		FontFace = Kit.NumberFont,
		Parent = help,
	})
	closeButton = Kit.close({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6),
		Visible = false,
		Parent = help,
	}, HelpUi.toggle)
	grid = make("UIGridLayout", {
		CellSize = UDim2.fromOffset(COLUMN, ROW),
		CellPadding = UDim2.fromOffset(16, 0),
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	rows = make("Frame", {
		Position = UDim2.fromOffset(16, TOP),
		Size = UDim2.new(1, -16, 1, -TOP),
		BackgroundTransparency = 1,
		Parent = help,
	}, { grid })
	tuning = make("Frame", {
		Size = UDim2.new(1, -32, 0, 44),
		BackgroundTransparency = 1,
		Parent = help,
	})
	local function option(onClick: () -> ()): TextButton
		return Kit.button({
			TextSize = 17,
			BackgroundColor3 = C.InkSoft,
			Parent = tuning,
		}, function()
			Audio.play("Click")
			onClick()
			showSettings()
		end)
	end
	fireButton = option(function()
		Settings.set("AutoFire", not Settings.AutoFire)
	end)
	speedButton = option(function()
		Settings.set("LookSpeed", SPEEDS[speedIndex() % #SPEEDS + 1][1])
	end)
	showButton = option(function()
		local options = Locker.shows(player)
		local at = table.find(options, Locker.showing(player)) or #options
		Net.event("LockerAction"):FireServer("Show", options[at % #options + 1])
	end)
	showSettings()
	leaveButton = Kit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.fromOffset(300, 46),
		Text = "Leave the voyage",
		TextSize = 17,
		BackgroundColor3 = C.Red,
		Visible = false,
		Parent = help,
	}, function()
		pinned = false
		refresh()
		Net.event("VoyageAction"):FireServer("Leave")
	end)
	fill()
	refresh()
end

-- Panel de pruebas (solo Studio) --------------------------------------------------------------------

local function buildDev()
	local remote = ReplicatedStorage:WaitForChild("DevCommand", 20) :: RemoteEvent?
	if not remote then
		return
	end
	local panel = Kit.panel({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -20, 0.5, -20),
		Size = UDim2.fromOffset(430, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = screen,
	}, { Kit.padding(14, 12), Kit.list(Enum.FillDirection.Vertical, 6) })
	Kit.scaled(panel)
	label({
		LayoutOrder = 0,
		Size = UDim2.new(1, 0, 0, 40),
		Text = `TESTING <font size="14" color="#BCC0C8">Studio only · P</font>`,
		TextSize = 18,
		Parent = panel,
	})
	local buttons = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = panel,
	}, {
		make("UIGridLayout", {
			CellSize = UDim2.new(0.5, -3, 0, 34),
			CellPadding = UDim2.fromOffset(6, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local options: { { any } } = {}
	for index = 2, #RouteConfig.Stops do
		table.insert(options, { `Go to {RouteConfig.Stops[index].Name}`, "Go", index, C.Teal })
	end
	for _, option in
		{
			{ "+2000 coins", "Coins", nil, C.Yellow },
			{ "Owner mode on / off", "Owner", nil, C.Yellow },
			{ "Every weapon", "Weapons", nil, C.Orange },
			{ "Healing items", "Items", nil, C.Green },
			{ "Full tank", "Fuel", nil, C.Green },
			{ "Invincible on / off", "God", nil, C.Purple },
			{ "Lose a life", "Down", nil, C.Red },
			-- Una lista: en cada toque, lo siguiente.
			{ "Next crown", "Crown", { "Gold", "Bosses", "Red", "" }, C.Pink },
			{ "Next top place", "Rank", { 1, 2, 3, 4, 10, 0 }, C.Pink },
			{ "Next day", "Locker", "Day", C.Blue },
			{ "+1 h of play time", "Locker", "Hour", C.Blue },
			{ "Every aura and skin", "Locker", "All", C.Blue },
			{ "One more win", "Win", nil, C.Pink },
			{ "Win with every boss", "Win", "Bosses", C.Pink },
			{ "Boards full, half, empty", "Hall", { 10, 4, 0 }, C.Pink },
		} :: { { any } }
	do
		table.insert(options, option)
	end
	local turns: { [number]: number } = {}
	for index, option in options do
		Kit.button({
			LayoutOrder = index,
			Size = UDim2.new(1, 0, 0, 34),
			Text = option[1],
			TextSize = 14,
			BackgroundColor3 = option[4],
			Parent = buttons,
		}, function()
			Audio.play("Click")
			local value = option[3]
			if type(value) == "table" then
				turns[index] = (turns[index] or 0) % #value + 1
				value = value[turns[index]]
			end
			remote:FireServer(option[2], value)
			if option[2] == "Go" or option[2] == "Down" then
				panel.Visible = false
				Input.setMenu("Pruebas", false)
			end
		end)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.P and not processed then
			panel.Visible = not panel.Visible
			Input.setMenu("Pruebas", panel.Visible)
		end
	end)
end

function HelpUi.start()
	screen = Kit.menuScreen("Ayuda", 12)
	buildMenus()
	buildHelp()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.H or input.KeyCode == Enum.KeyCode.DPadUp then
			HelpUi.toggle()
		elseif input.KeyCode == Enum.KeyCode.M or input.KeyCode == Enum.KeyCode.ButtonSelect then
			toggleMusic()
		end
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		fill()
		refresh()
	end)
	player:GetAttributeChangedSignal("InVoyage"):Connect(function()
		pinned = false
		refresh()
	end)
	player:GetAttributeChangedSignal("CrewId"):Connect(refresh)
	player:GetAttributeChangedSignal("Admin"):Connect(refresh)
	player:GetAttributeChangedSignal("Out"):Connect(refresh)
	table.insert(RewardUi.Changed, refresh)
	for _, name in { "Rank", "Crown", "Show" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			showSettings()
			fill()
			refresh()
		end)
	end
	table.insert(Input.MenuChanged, refresh)
	Kit.onResize(screen, refresh)
	task.spawn(function()
		if not player.Character then
			player.CharacterAdded:Wait()
		end
		Settings.set("Welcomed", true)
		task.wait(WELCOME)
		dismissed = true
		refresh()
	end)
	RunService.RenderStepped:Connect(function()
		local scene = CameraController.Scene > 0.4
		if scene ~= staged then
			staged = scene
			pinned = pinned and not scene
			refresh()
		end
	end)
	if RunService:IsStudio() then
		task.spawn(buildDev)
	end
end

return HelpUi
