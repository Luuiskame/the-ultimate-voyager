--!strict
-- Tarjeta de controles (H, cruceta arriba o su botón en táctil), los botones redondos de ayuda, música, bolsa y, para
-- quien creó el juego, regalar armas. Solo dentro de Studio, también el panel de pruebas (P).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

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

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local HelpUi = {}

local KEYBOARD = {
	{ "W A S D", "Moverte" },
	{ "SHIFT", "Correr" },
	{ "ESPACIO", "Saltar · otra vez en el aire" },
	{ "Q", "Dash (2 cargas)" },
	{ "C / CTRL", "Deslizarte · nadando, bucear" },
	{ "CLIC", "Atacar" },
	{ "CLIC DER.", "Poder del arma" },
	{ "R", "Recargar" },
	{ "1-9 / RUEDA", "Cambiar de arma" },
	{ "F", "Curarte" },
	{ "B", "Bolsa: usar, ordenar y soltar" },
	{ "E", "Usar · recoger barriles" },
	{ "M", "Música" },
	{ "H", "Ver u ocultar esto" },
}
local GAMEPAD = {
	{ "PALANCA", "Moverte · a fondo, correr" },
	{ "A", "Saltar · otra vez en el aire" },
	{ "B", "Dash (2 cargas)" },
	{ "L1", "Deslizarte · nadando, bucear" },
	{ "R2", "Atacar" },
	{ "L2", "Poder del arma" },
	{ "R1", "Recargar" },
	{ "CRUCETA ◄ ►", "Cambiar de arma" },
	{ "Y", "Curarte" },
	{ "CRUCETA ▼", "Bolsa: usar, ordenar y soltar" },
	{ "X", "Usar · recoger barriles" },
	{ "CRUCETA ▲", "Ver u ocultar esto" },
	{ "SELECT", "Música" },
}
-- Con @, el icono de ese botón.
local TOUCH = {
	{ "PALANCA", "Moverte · a fondo, correr" },
	{ "ARRASTRAR", "Mirar, también desde un botón" },
	{ "FLECHA", "Saltar · otra vez en el aire" },
	{ "@Dash", "Dash (2 cargas)" },
	{ "@Slide", "Deslizarte · nadando, bucear" },
	{ "@Fire", "Atacar · si apuntas, dispara solo" },
	{ "@Power", "Poder del arma" },
	{ "@Reload", "Recargar" },
	{ "@Heal", "Curarte" },
	{ "CASILLAS", "Toca un arma para sacarla" },
	{ "@Bag", "Bolsa: usar, ordenar y soltar" },
	{ "CARTELES", "Tócalos: usar, recoger barriles" },
	{ "@Music", "Música" },
	{ "@Help", "Ver u ocultar esto" },
}

local screen: ScreenGui
local help: Frame
local titleText: TextLabel
local helpScale: UIScale
local rows: Frame
local tuning: Frame -- táctil: los ajustes, debajo de los controles
local fireButton: TextButton
local speedButton: TextButton
local leaveButton: TextButton
local closeButton: TextButton
local bar: ScreenGui -- táctil: en la barra de arriba
local menu: Frame -- teclado y mando: abajo a la izquierda
-- Place = lleva un botón a su sitio en la fila.
type Set = { Help: Kit.Round, Music: Kit.Round, Bag: Kit.Round, Gift: Kit.Round, Place: (Kit.Round, number) -> () }
local sets: { Set } = {}
local DARK = Color3.fromRGB(58, 60, 66)
local ROW = 26
local COLUMN = 320
local TOP = 46 -- lo que ocupa el título
local TUNING = 54 -- y los ajustes
local SPEEDS = { { 0.7, "lenta" }, { 1, "normal" }, { 1.4, "rápida" }, { 1.9, "muy rápida" } } :: { { any } }
local grid: UIGridLayout
local cardSize = Vector2.zero -- de la tarjeta, sin el botón de abandonar
local pinned = false -- abierta a propósito con H
local dismissed = Settings.Welcomed
local WELCOME = 14 -- segundos que se enseña sola al llegar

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
	tuning.Visible = Input.isTouch()
	tuning.Position = UDim2.fromOffset(16, tall)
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
	fireButton.Text = `Disparo automático: {if Settings.AutoFire then "sí" else "no"}`
	fireButton.BackgroundColor3 = if Settings.AutoFire then C.Green else C.InkSoft
	speedButton.Text = `Cámara: {SPEEDS[speedIndex()][2]}`
end

local staged = false -- hay una escena de cine: la ayuda y sus botones se esconden (ver CineUi)

local function refresh()
	local voyage = player:GetAttribute("InVoyage") == true
	-- La primera vez que se llega al lobby se enseña sola un rato (luego estorbaría para ver los monumentos). Después, y en
	-- el viaje, solo si la pides.
	local boarding = (player:GetAttribute("CrewId") :: number? or 0) ~= 0 -- ahí manda el panel de tripulación
	local touch = Input.isTouch()
	-- En el lobby acompaña desde la esquina, y se aparta si se abre un panel. En el viaje (y en táctil)
	-- es un menú y va al centro.
	local central = voyage or touch
	local show = pinned
	if not central then
		show = not Input.MenuOpen and (pinned or not boarding and not dismissed)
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
		set.Bag.Button.Visible = voyage
		set.Gift.Button.Visible = player:GetAttribute("Admin") == true
		set.Place(set.Gift, if voyage then 4 else 3) -- en el lobby no hay bolsa: ocupa su hueco
		Icons.set(set.Music.Icon, if Audio.MusicEnabled then "Music" else "MusicOff")
	end
	local keys = sets[2]
	keys.Help.Key(if pad then "▲" else "H")
	keys.Music.Key(if pad then "SELECT" else "M")
	keys.Bag.Key(if pad then "▼" else "B")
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
	Notices.show(if Audio.toggleMusic() then "Música: sí" else "Música: no")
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
	table.insert(sets, {
		Help = add(1, "Ayuda", "Help", HelpUi.toggle),
		Music = add(2, "Música", "Music", toggleMusic),
		Bag = add(3, "Bolsa", "Bag", BagUi.toggle),
		Gift = add(4, "Regalar", "Gift", GiftUi.toggle),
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
		Text = "CONTROLES",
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
	local function option(x: number, onClick: () -> ()): TextButton
		return Kit.button({
			Position = UDim2.new(x, if x > 0 then 6 else 0, 0, 0),
			Size = UDim2.new(0.5, -6, 1, 0),
			TextSize = 17,
			BackgroundColor3 = C.InkSoft,
			Parent = tuning,
		}, function()
			Audio.play("Click")
			onClick()
			showSettings()
		end)
	end
	fireButton = option(0, function()
		Settings.set("AutoFire", not Settings.AutoFire)
	end)
	speedButton = option(0.5, function()
		Settings.set("LookSpeed", SPEEDS[speedIndex() % #SPEEDS + 1][1])
	end)
	showSettings()
	leaveButton = Kit.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.fromOffset(300, 46),
		Text = "Abandonar el viaje",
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
		Text = `PRUEBAS <font size="14" color="#BCC0C8">solo en Studio · P</font>`,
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
		table.insert(options, { `Ir a {RouteConfig.Stops[index].Name}`, "Go", index, C.Teal })
	end
	for _, option in
		{
			{ "+2000 monedas", "Coins", nil, C.Yellow },
			{ "Modo dueño sí / no", "Owner", nil, C.Yellow },
			{ "Todas las armas", "Weapons", nil, C.Orange },
			{ "Curaciones", "Items", nil, C.Green },
			{ "Tanque lleno", "Fuel", nil, C.Green },
			{ "Inmortal sí / no", "God", nil, C.Purple },
			-- Una lista: en cada toque, lo siguiente.
			{ "Otra corona", "Crown", { "Gold", "Bosses", "Red", "" }, C.Pink },
			{ "Una victoria más", "Win", nil, C.Pink },
			{ "Ganar con todos los jefes", "Win", "Bosses", C.Pink },
			{ "Tablas llenas, a medias, vacías", "Hall", { 10, 4, 0 }, C.Pink },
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
			if option[2] == "Go" then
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
