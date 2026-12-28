--!strict
-- Regalar armas: el panel de quien creó el juego (G, o el botón del regalo). Se elige a quién, qué arma y por cuánto, y
-- abajo se lee el aviso tal como va a llegar. A los demás no les sale el botón, y el permiso lo comprueba siempre el
-- servidor (server/Services/Gifts).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local GiftConfig = require(ReplicatedStorage.Shared.Config.GiftConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local Kit = require(script.Parent.Kit)
local Notices = require(script.Parent.Notices)
local WeaponIcon = require(script.Parent.WeaponIcon)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

type Row = { Button: TextButton, Border: UIStroke, Dot: Frame }
type Cell = { Button: TextButton, Border: UIStroke, Badge: TextLabel }

local GiftUi = {}

local WIDTH, HEIGHT = 880, 452
local TOP = 80 -- donde empiezan las tres columnas
local PEOPLE, GRID = 238, 384 -- ancho de las dos primeras
local BODY = 292 -- lo que miden de alto
local WAIT = 40 -- segundos: si el servidor no contesta en este tiempo, se puede volver a intentar

local MODES = {
	{ Id = "Permanente", Text = "Permanente", Hint = "en todas sus partidas" },
	{ Id = "Temporal", Text = "Temporal", Hint = "hasta que pase el tiempo" },
	{ Id = "Partida", Text = "Solo una partida", Hint = "se acaba con el viaje" },
}

local screen: ScreenGui
local panel: Frame
local fit: UIScale
local goalScale = 1
local titleText: TextLabel
local people: ScrollingFrame
local everyone: TextButton
local alone: TextLabel
local rows: { [Player]: Row } = {}
local cells: { [string]: Cell } = {}
local modeButtons: { [string]: TextButton } = {}
local spanHolder: Frame
local spanButtons: { TextButton } = {}
local infoText: TextLabel
local takeButton: TextButton
local giveButton: TextButton

local open = false
local chosen: { [Player]: boolean } = {}
local weapon: string? = nil
local mode: string? = nil
local span = 1
local request = 0 -- cuenta los envíos: la respuesta de uno viejo no desbloquea al siguiente
local waiting = false
local result: { Text: string, Ok: boolean, Until: number }? = nil

local function picked(): { Player }
	local list: { Player } = {}
	for _, other in Players:GetPlayers() do
		if chosen[other] then
			table.insert(list, other)
		end
	end
	return list
end

-- Lo que tiene esa persona de regalo, en corto: "siempre", "3 días", "1 partida".
local function owned(other: Player, id: string): string?
	local gift = other:GetAttribute("Gift_" .. id)
	if gift == "Permanente" then
		return "siempre"
	elseif gift == "Partida" then
		return "1 partida"
	elseif gift == "Temporal" then
		local ends = other:GetAttribute("GiftUntil_" .. id) :: number? or 0
		return GiftConfig.left(ends - Workspace:GetServerTimeNow())
	end
	return nil
end

-- Con una persona, qué tiene de regalo; con varias, cuántas.
local function badge(list: { Player }, id: string): string
	local count, text = 0, nil :: string?
	for _, other in list do
		local has = owned(other, id)
		if has then
			count, text = count + 1, has
		end
	end
	if count == 0 then
		return ""
	end
	return if #list == 1 then text or "" else `{count} de {#list}`
end

local function mark(border: UIStroke, on: boolean)
	border.Color = if on then C.Yellow else C.Line
	border.Thickness = if on then 2.5 else 1.5
end

local function preview(list: { Player }): string
	local id, howLong = weapon, mode
	if #list == 0 then
		return "Elige a quién se la regalas."
	elseif not id then
		return "Elige un arma."
	elseif not howLong then
		return "Elige por cuánto tiempo."
	end
	local how = GiftConfig.describe(howLong, GiftConfig.Spans[span], list[1]:GetAttribute("InVoyage") == true)
	local words = GiftConfig.message(player.Name, WeaponConfig.Weapons[id].Name, how)
	return `{if #list == 1 then "Le" else "Les"} llegará: <font color="#FFFFFF">{table.concat(words, " ")}</font>`
end

local function refresh()
	local list = picked()
	local others = 0
	for other, row in rows do
		mark(row.Border, chosen[other] == true)
		row.Dot.BackgroundTransparency = if chosen[other] then 0 else 1
		others += if other == player then 0 else 1
	end
	everyone.Visible = others > 1
	alone.Visible = others == 0
	for id, cell in cells do
		mark(cell.Border, id == weapon)
		cell.Badge.Text = badge(list, id)
	end
	for id, button in modeButtons do
		button.BackgroundColor3 = if id == mode then C.Orange else C.InkSoft
	end
	spanHolder.Visible = mode == "Temporal"
	for index, button in spanButtons do
		button.BackgroundColor3 = if index == span then C.Orange else C.InkSoft
	end
	local ready = #list > 0 and weapon ~= nil and mode ~= nil and not waiting
	giveButton.Text = if waiting then "..." else "REGALAR"
	giveButton.BackgroundColor3 = if ready then C.Green else C.Line
	takeButton.Visible = weapon ~= nil and badge(list, weapon) ~= "" and not waiting
	if result and os.clock() > result.Until then
		result = nil
	end
	infoText.Text = if result then result.Text else preview(list)
	infoText.TextColor3 = if not result
		then C.Muted
		elseif result.Ok then Color3.fromRGB(150, 214, 116)
		else Color3.fromRGB(240, 156, 76)
end

-- Tocar cualquier cosa es seguir con otro regalo: lo que dijo el anterior ya no hace falta.
local function press(change: () -> ())
	Audio.play("Click")
	result = nil
	change()
	refresh()
end

local function send(action: "Give" | "Take")
	local list = picked()
	if waiting or #list == 0 or not weapon or (action == "Give" and not mode) then
		return
	end
	Audio.play("Click")
	local ids: { number } = {}
	for _, other in list do
		table.insert(ids, other.UserId)
	end
	request += 1
	local mine = request
	waiting, result = true, nil
	refresh()
	Net.event("GiftAction"):FireServer(action, ids, weapon, mode, span)
	task.delay(WAIT, function()
		if waiting and request == mine then
			waiting = false
			result = { Text = "El servidor no contesta. Prueba otra vez.", Ok = false, Until = os.clock() + 6 }
		end
	end)
end

-- Construir ------------------------------------------------------------------------------------------

local arrived = 0

local function addPerson(other: Player)
	local me = other == player
	arrived += 1
	local button = make("TextButton", {
		LayoutOrder = if me then 1000000 else arrived, -- quien regala, al final
		Size = UDim2.new(1, -12, 0, 54),
		BackgroundColor3 = C.InkSoft,
		BackgroundTransparency = 0.35,
		AutoButtonColor = false,
		Text = "",
		Parent = people,
	}, { Kit.corner(7) })
	local border = Kit.stroke(C.Line, 1.5)
	border.Parent = button
	local face = make("ImageLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 7, 0.5, 0),
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = C.Line,
		BackgroundTransparency = 0.4,
		Parent = button,
	}, { Kit.corner(20) })
	Kit.photo(other.UserId, face)
	label({
		Position = UDim2.fromOffset(56, 8),
		Size = UDim2.new(1, -90, 0, 20),
		Text = if me then `{other.DisplayName} (tú)` else other.DisplayName,
		TextSize = 16,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = button,
	})
	label({
		Position = UDim2.fromOffset(56, 28),
		Size = UDim2.new(1, -90, 0, 18),
		Text = "@" .. other.Name,
		TextSize = 14,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = button,
	})
	local dot = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -11, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = C.Yellow,
		Parent = button,
	}, { Kit.corner(8), Kit.stroke(C.Muted, 1.5, 0.3) })
	button.Activated:Connect(function()
		press(function()
			chosen[other] = if chosen[other] then nil else true
		end)
	end)
	rows[other] = { Button = button, Border = border, Dot = dot }
end

-- Quien entra y quien se va.
local function syncPeople()
	for other, row in rows do
		if other.Parent ~= Players then
			row.Button:Destroy()
			rows[other], chosen[other] = nil, nil
		end
	end
	for _, other in Players:GetPlayers() do
		if not rows[other] then
			addPerson(other)
		end
	end
end

local function heading(text: string, x: number)
	label({
		Position = UDim2.fromOffset(x, TOP - 26),
		Size = UDim2.fromOffset(200, 22),
		Text = text,
		TextSize = 15,
		TextColor3 = C.Muted,
		Parent = panel,
	})
end

-- Una columna que se desplaza si no cabe todo.
local function scroller(x: number, width: number): ScrollingFrame
	return make("ScrollingFrame", {
		Position = UDim2.fromOffset(x - 2, TOP - 2), -- 2 de margen: si no, corta el borde de lo elegido
		Size = UDim2.fromOffset(width + 4, BODY + 4),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Line,
		Parent = panel,
	}, { Kit.padding(2, 2) })
end

local function buildPeople(x: number)
	heading("¿A QUIÉN?", x)
	everyone = make("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(x + PEOPLE - 10, TOP - 34),
		Size = UDim2.fromOffset(110, 38),
		BackgroundTransparency = 1,
		FontFace = Kit.Font,
		Text = "Marcar todos",
		TextSize = 14,
		TextColor3 = C.Yellow,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = panel,
	})
	everyone.Activated:Connect(function()
		press(function()
			-- Todos menos quien regala; si ya estaban todos, ninguno.
			local all = true
			for other in rows do
				all = all and (other == player or chosen[other] == true)
			end
			for other in rows do
				if other ~= player then
					chosen[other] = if all then nil else true
				end
			end
		end)
	end)
	people = scroller(x, PEOPLE)
	Kit.list(Enum.FillDirection.Vertical, 6).Parent = people
	alone = label({
		LayoutOrder = 1000001,
		Size = UDim2.new(1, -12, 0, 64),
		Text = "Aquí sale quien esté en tu mismo servidor.",
		TextSize = 15,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = people,
	})
end

local function buildWeapons(x: number)
	heading("¿QUÉ ARMA?", x)
	local grid = scroller(x, GRID + 8) -- 8 de sobra: ahí va la barra si algún día hay más de 12
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(90, 92),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = grid,
	})
	for order, id in GiftConfig.Weapons do
		local button = make("TextButton", {
			LayoutOrder = order,
			BackgroundColor3 = C.InkSoft,
			BackgroundTransparency = 0.35,
			AutoButtonColor = false,
			Text = "",
			Parent = grid,
		}, { Kit.corner(7) })
		local border = Kit.stroke(C.Line, 1.5)
		border.Parent = button
		-- El retrato deja mucho aire arriba y abajo: cuadrado, el arma llena la casilla y no llega al nombre.
		WeaponIcon.create(id, {
			Position = UDim2.fromOffset(2, -9),
			Size = UDim2.fromOffset(86, 86),
			Parent = button,
		})
		label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -3),
			Size = UDim2.new(1, -6, 0, 32),
			Text = WeaponConfig.Weapons[id].Name,
			TextSize = 15,
			LineHeight = 0.86,
			FontFace = Kit.BodyFont,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = button,
		})
		local note = label({
			Position = UDim2.fromOffset(6, 3),
			Size = UDim2.new(1, -10, 0, 18),
			Text = "",
			TextSize = 14,
			FontFace = Kit.BodyFont,
			TextColor3 = C.Yellow,
			ZIndex = 3,
			Outline = 2,
			Parent = button,
		})
		button.Activated:Connect(function()
			press(function()
				weapon = id
			end)
		end)
		cells[id] = { Button = button, Border = border, Badge = note }
	end
end

local function buildModes(x: number, width: number)
	heading("¿POR CUÁNTO?", x)
	local function option(text: string, size: Vector2, at: Vector2, parent: Instance, onClick: () -> ()): TextButton
		return Kit.button({
			Position = UDim2.fromOffset(at.X, at.Y),
			Size = UDim2.fromOffset(size.X, size.Y),
			Text = text,
			TextSize = 18,
			BackgroundColor3 = C.InkSoft,
			Parent = parent,
		}, function()
			press(onClick)
		end)
	end
	for index, info in MODES do
		modeButtons[info.Id] = option(
			`{info.Text}\n<font size="13">{info.Hint}</font>`,
			Vector2.new(width, 54),
			Vector2.new(x, TOP + (index - 1) * 61),
			panel,
			function()
				mode = info.Id
			end
		)
	end
	spanHolder = make("Frame", {
		Position = UDim2.fromOffset(x, TOP + 190),
		Size = UDim2.fromOffset(width, 102),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	local half = (width - 8) / 2
	for index, info in GiftConfig.Spans do
		local column, line = (index - 1) % 2, (index - 1) // 2
		spanButtons[index] = option(
			info.Name,
			Vector2.new(half, 47),
			Vector2.new(column * (half + 8), line * 55),
			spanHolder,
			function()
				span = index
			end
		)
	end
end

local function build()
	screen = Kit.menuScreen("Regalos", 33)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 0.04,
		Visible = false,
		Parent = screen,
	})
	fit = Kit.scaled(panel, nil, nil, Vector2.new(WIDTH, HEIGHT))
	titleText = label({
		Size = UDim2.fromOffset(300, 36),
		Text = "REGALAR ARMAS",
		TextSize = 32,
		FontFace = Kit.NumberFont,
		Parent = panel,
	})
	Kit.close({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 10),
		Parent = panel,
	}, function()
		Audio.play("Click")
		GiftUi.close()
	end)
	local second = 20 + PEOPLE + 14
	local third = second + GRID + 14
	buildPeople(20)
	buildWeapons(second)
	buildModes(third, WIDTH - third - 20)
	infoText = label({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 20, 1, -10),
		Size = UDim2.fromOffset(WIDTH - 40 - 346, 58),
		TextSize = 17,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		TextWrapped = true,
		Parent = panel,
	})
	giveButton = Kit.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -12),
		Size = UDim2.fromOffset(200, 56),
		TextSize = 25,
		FontFace = Kit.NumberFont,
		Parent = panel,
	}, function()
		send("Give")
	end)
	takeButton = Kit.button({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -230, 1, -12),
		Size = UDim2.fromOffset(120, 56),
		Text = "Quitar",
		TextSize = 18,
		BackgroundColor3 = C.Red,
		Parent = panel,
	}, function()
		send("Take")
	end)
end

function GiftUi.close()
	if not open then
		return
	end
	open = false
	Input.setMenu("Regalos", false)
	Kit.focus(nil)
	panel.Visible = false
	fit.Scale = goalScale
end

function GiftUi.toggle()
	if open then
		GiftUi.close()
		return
	elseif player:GetAttribute("Admin") ~= true or Input.MenuOpen then
		return
	end
	if not panel then
		build() -- la primera vez: a casi nadie le hace falta
	end
	open = true
	syncPeople()
	refresh()
	panel.Visible = true
	goalScale = Kit.baseScale(fit)
	titleText.Position = UDim2.fromOffset(Kit.titleInset(screen, WIDTH, goalScale), 8)
	fit.Scale = goalScale * 0.5
	Kit.tween(fit, 0.25, { Scale = goalScale }, Enum.EasingStyle.Back)
	Input.setMenu("Regalos", true)
	Audio.play("Click")
end

function GiftUi.start()
	Input.bind("Gift", { Enum.KeyCode.G }, GiftUi.toggle)
	Net.event("GiftResult").OnClientEvent:Connect(function(ok: boolean, text: string)
		waiting = false
		Audio.play(if ok then "Compra" else "Error")
		if open then
			result = { Text = text, Ok = ok, Until = os.clock() + 8 }
			refresh()
		else
			Notices.show(text, if ok then "Good" else "Error")
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then
			GiftUi.close()
		end
	end)
	local slow = 0
	RunService.Heartbeat:Connect(function(dt)
		slow += dt
		if open and slow > 0.2 then
			slow = 0
			syncPeople()
			refresh()
		end
	end)
end

return GiftUi
