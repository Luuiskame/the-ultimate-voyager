--!strict
-- Recompensas y taquilla (botón redondo del lobby, B o cruceta abajo). Tres pestañas:
--   Daily      una por día que se entra: catorce banderas en dos cabos. Faltar un día no hace perder nada
--   Play time  según lo que se ha jugado en total: seis nudos de un cabo que se va llenando
--   Locker     todas las auras y skins: ponerse las que se tienen y ver cómo se consiguen las demás. Y qué enseñar sobre la
--              cabeza, para quien tenga corona o puesto en el Top 10
-- Qué hay en cada casilla está en RewardConfig; aquí solo se pide, y lo da el servidor (server/Services/Lockers).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local Locker = require(ReplicatedStorage.Shared.Locker)
local Net = require(ReplicatedStorage.Shared.Net)
local RewardConfig = require(ReplicatedStorage.Shared.Config.RewardConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local CosmeticIcon = require(script.Parent.CosmeticIcon)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local LobbyShopUi = require(script.Parent.LobbyShopUi)
local WeaponIcon = require(script.Parent.WeaponIcon)

type Tab = "Daily" | "Hours" | "Locker"
type Cell = {
	Button: TextButton,
	Border: UIStroke,
	Window: Frame,
	Showing: string?, -- qué icono tiene ahora
	Name: TextLabel,
	Kind: TextLabel,
	Check: Frame,
}
type Slot = {
	Item: CosmeticConfig.Cosmetic,
	Order: number,
	Frame: Frame,
	Button: TextButton,
	Border: UIStroke,
	Icon: CosmeticIcon.Icon?,
}
type Foot = { Text: TextLabel, Button: TextButton }

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label
local rgb = Color3.fromRGB

local RewardUi = {}
RewardUi.Changed = {} :: { () -> () } -- hay algo nuevo que cobrar, o ya no

local MENU = "Recompensas"
local WIDTH, HEIGHT = 880, 462
local HEAD = 66
local ROPE = rgb(172, 146, 104)
local FLAGS = { rgb(116, 42, 56), rgb(50, 104, 110), rgb(150, 112, 40), rgb(48, 68, 96) } -- los paños del puerto
local LOOKS = { Aura = true, Owner = true, Show = true, Rank = true, Crown = true } :: { [string]: boolean }
local TABS: { { Id: Tab, Text: string } } = {
	{ Id = "Daily", Text = "DAILY" },
	{ Id = "Hours", Text = "PLAY TIME" },
	{ Id = "Locker", Text = "LOCKER" },
}

local screen: ScreenGui
local panel: Frame
local fit: UIScale
local goalScale = 1
local open = false
local tab: Tab = "Daily"
local pages: { [Tab]: Frame } = {}
local tabButtons: { [Tab]: TextButton } = {}
local days: { Cell } = {}
local dayFoot: Foot
local hours: { Cell } = {}
local hourFoot: Foot
local hourFill: Frame
local knots: { Frame } = {}
local slots: { Slot } = {}
local headTitle: TextLabel -- qué se enseña sobre la cabeza
local headRow: Frame
local headButtons: { [Locker.Show]: TextButton } = {}
local lockerList: ScrollingFrame
local waiting = 0 -- hasta cuándo se espera la respuesta del servidor
local wasReady = false

-- Qué toca -------------------------------------------------------------------------------------------

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function dayReady(): boolean
	return Locker.ready(player) and Locker.number(player, "Day") < RewardConfig.day(now())
end

local function hourReady(): boolean
	local milestone = RewardConfig.Hours[Locker.number(player, "Hours") + 1]
	return milestone ~= nil and Locker.ready(player) and Locker.number(player, "Seconds") >= milestone.Minutes * 60
end

-- ¿Hay algo que cobrar? Lo marca el botón redondo.
function RewardUi.ready(): boolean
	return dayReady() or hourReady()
end

-- Cómo se consigue lo que no se tiene.
local ways: { [string]: string } = {}
for index, prize in RewardConfig.Daily do
	if prize.Cosmetic then
		ways[prize.Cosmetic] = `Day {index}`
	end
end
for _, milestone in RewardConfig.Hours do
	if milestone.Prize.Cosmetic then
		ways[milestone.Prize.Cosmetic] = `Play {RewardConfig.clock(milestone.Minutes)}`
	end
end

-- Piezas ----------------------------------------------------------------------------------------------

-- Una bandera colgada del cabo: cuándo toca, qué es y si ya se cobró.
local function flag(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	heading: string,
	color: Color3,
	onClick: () -> ()
): Cell
	local border = Kit.stroke(C.Line, 1.5, 0.1)
	local button: TextButton = make("TextButton", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = C.InkSoft,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = parent,
	}, { Kit.corner(6), border })
	make("Frame", { -- el nudo del que cuelga
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = ROPE,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = button,
	}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Kit.stroke(C.Ink, 1.5, 0.2) })
	make("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = button,
	}, { Kit.corner(6) })
	label({
		Position = UDim2.fromOffset(0, 5),
		Size = UDim2.new(1, 0, 0, 18),
		Text = Kit.upper(heading),
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
		Parent = button,
	})
	local check: Frame = make("Frame", {
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 1, -24),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.34,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
		Parent = button,
	}, { Kit.corner(6) })
	Icons.tint(Icons.create("Check", 46, { Position = UDim2.fromScale(0.5, 0.42), Parent = check }), C.Green)
	button.Activated:Connect(function()
		onClick()
	end)
	return {
		Button = button,
		Border = border,
		Window = make("Frame", {
			Position = UDim2.fromOffset(4, 26),
			Size = UDim2.new(1, -8, 1, -82),
			BackgroundTransparency = 1,
			Parent = button,
		}),
		Showing = nil,
		Name = label({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 4, 1, -22),
			Size = UDim2.new(1, -8, 0, 34),
			TextSize = 15,
			LineHeight = 0.92,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = button,
		}),
		Kind = label({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 2, 1, -4),
			Size = UDim2.new(1, -4, 0, 17),
			TextSize = 14,
			FontFace = Kit.BodyFont,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = button,
		}),
		Check = check,
	}
end

-- Pone en una bandera lo que da: el aura o la skin, si aún no la tenía, o el arma prestada.
local function fill(cell: Cell, prize: RewardConfig.Prize, keep: boolean, aspect: number)
	local id = if keep and prize.Cosmetic then prize.Cosmetic else prize.Loan
	if cell.Showing == id then
		return
	end
	cell.Showing = id
	cell.Window:ClearAllChildren()
	local item = CosmeticConfig.Items[id]
	local props = { Size = UDim2.fromScale(1, 1), Parent = cell.Window }
	if item then
		CosmeticIcon.create(id, props, aspect)
	else
		WeaponIcon.create(id, props, "", aspect)
	end
	cell.Name.Text = if item then item.Name else WeaponConfig.Weapons[id].Name
	cell.Kind.Text = if item then "yours to keep" else "1 voyage"
	cell.Kind.TextColor3 = if item then C.Yellow else C.Muted
end

local function mark(cell: Cell, claimed: boolean, ready: boolean)
	cell.Check.Visible = claimed
	cell.Border.Color = if ready then C.Yellow else C.Line
	cell.Border.Thickness = if ready then 3 else 1.5
	cell.Button.Selectable = ready
end

local function rope(parent: Instance, x: number, y: number, w: number): Frame
	return make("Frame", {
		Position = UDim2.fromOffset(x, y - 3),
		Size = UDim2.fromOffset(w, 6),
		BackgroundColor3 = ROPE,
		BorderSizePixel = 0,
		Parent = parent,
	}, { Kit.corner(3), Kit.stroke(C.Ink, 1.5, 0.3) }) :: Frame
end

-- Lo que va abajo: qué pasa ahora y el botón de cobrar.
local function foot(parent: Instance, onClick: () -> ()): Foot
	return {
		Text = label({
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 20, 1, -12),
			Size = UDim2.new(1, -320, 0, 52),
			TextSize = 18,
			FontFace = Kit.BodyFont,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Center,
			Parent = parent,
		}),
		Button = Kit.button({
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -16, 1, -12),
			Size = UDim2.fromOffset(264, 52),
			TextSize = 21,
			Parent = parent,
		}, onClick),
	}
end

local function ask(action: "Daily" | "Hours")
	local ready = if action == "Daily" then dayReady() else hourReady()
	if not ready or os.clock() < waiting then
		return
	end
	waiting = os.clock() + 8
	Net.event("LockerAction"):FireServer(action)
	RewardUi.refresh()
end

local function setFoot(item: Foot, text: string, ready: boolean, idle: string)
	item.Text.Text = text
	item.Button.Text = if ready then (if os.clock() < waiting then "..." else "Claim") else idle
	item.Button.BackgroundColor3 = if ready then C.Green else C.InkSoft
	item.Button.Selectable = ready
end

-- Páginas ---------------------------------------------------------------------------------------------

local function duration(seconds: number): string
	local minutes = math.max(math.ceil(seconds / 60), 1)
	return RewardConfig.clock(minutes)
end

local function buildDaily(page: Frame)
	local columns, gap = 7, 8
	local w = (WIDTH - 32 - gap * (columns - 1)) / columns
	for row = 0, 1 do
		rope(page, 6, 10 + row * 154, WIDTH - 12)
	end
	for index in RewardConfig.Daily do
		local column, row = (index - 1) % columns, (index - 1) // columns
		days[index] = flag(
			page,
			16 + column * (w + gap),
			10 + row * 154,
			w,
			145,
			`Day {index}`,
			FLAGS[(index - 1) % #FLAGS + 1],
			function()
				ask("Daily")
			end
		)
	end
	dayFoot = foot(page, function()
		ask("Daily")
	end)
end

local function refreshDaily()
	local ready, claims = dayReady(), Locker.number(player, "Claims")
	local count = #RewardConfig.Daily
	-- Las catorce de ahora. Recién cobrada la última, se siguen viendo todas marcadas hasta mañana.
	local start = (if ready then claims else math.max(claims - 1, 0)) // count * count
	for index, prize in RewardConfig.Daily do
		local claimed = index <= claims - start
		local had = prize.Cosmetic ~= nil and Locker.has(player, prize.Cosmetic)
		fill(days[index], prize, not had or (claimed and start == 0), 1.75)
		mark(days[index], claimed, ready and index == claims - start + 1)
	end
	setFoot(
		dayFoot,
		if ready
			then "The tide brought you something. Come back every day for the next flag."
			elseif
				Locker.ready(player)
			then `Next one in {duration(RewardConfig.untilNext(now()))}. Miss a day? No worries: you pick up right where you left off.`
			else "Opening your locker...",
		ready,
		"See you tomorrow"
	)
end

local function buildHours(page: Frame)
	local count, gap = #RewardConfig.Hours, 12
	local w = (WIDTH - 32 - gap * (count - 1)) / count
	local y = 64
	local line = rope(page, 6, y, WIDTH - 12)
	hourFill = make("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.Yellow,
		BorderSizePixel = 0,
		Parent = line,
	}, { Kit.corner(3) })
	for index, milestone in RewardConfig.Hours do
		local x = 16 + (index - 1) * (w + gap)
		hours[index] = flag(
			page,
			x,
			y,
			w,
			206,
			RewardConfig.clock(milestone.Minutes),
			FLAGS[index % #FLAGS + 1],
			function()
				ask("Hours")
			end
		)
		knots[index] = hours[index].Button:FindFirstChildOfClass("Frame") :: Frame
	end
	label({
		Name = "Jugado",
		Position = UDim2.fromOffset(20, 12),
		Size = UDim2.new(1, -40, 0, 32),
		TextSize = 22,
		Parent = page,
	})
	hourFoot = foot(page, function()
		ask("Hours")
	end)
end

local function refreshHours()
	local ready, claimed = hourReady(), Locker.number(player, "Hours")
	local played = Locker.number(player, "Seconds")
	-- El cabo se llena de nudo en nudo, aunque entre unos y otros no haya las mismas horas
	local reach, before = 0, 0
	for index, milestone in RewardConfig.Hours do
		local prize, goal = milestone.Prize, milestone.Minutes * 60
		local has = prize.Cosmetic ~= nil and Locker.has(player, prize.Cosmetic)
		fill(hours[index], prize, not has or index <= claimed, 1.1)
		mark(hours[index], index <= claimed, ready and index == claimed + 1)
		knots[index].BackgroundColor3 = if played >= goal then C.Yellow else ROPE
		reach += math.clamp((played - before) / (goal - before), 0, 1)
		before = goal
	end
	local w = (WIDTH - 32 - 12 * (#RewardConfig.Hours - 1)) / #RewardConfig.Hours + 12
	hourFill.Size =
		UDim2.new(0, math.max(0, 10 + reach * w - w / 2 + (if reach < 1 then (1 - reach) * w / 2 else 0)), 1, 0)
	local title = pages.Hours:FindFirstChild("Jugado") :: TextLabel
	title.Text = `Time at sea: <font color="#FFCB48">{RewardConfig.clock(math.floor(played / 60))}</font>`
	local next = RewardConfig.Hours[claimed + 1]
	setFoot(
		hourFoot,
		if ready
			then "You've earned it. The lobby counts too, by the way."
			elseif next then `{duration(next.Minutes * 60 - played)} to go. The lobby counts too.`
			else "That's all of them! You've spent more time here than the seagulls.",
		ready,
		if next then "Keep playing" else "All claimed"
	)
end

local function buildLocker(page: Frame)
	lockerList = make("ScrollingFrame", {
		Position = UDim2.fromOffset(14, 4),
		Size = UDim2.new(1, -20, 1, -12),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.Line,
		Parent = page,
	}, { Kit.list(Enum.FillDirection.Vertical, 8), Kit.padding(3, 3) })
	local function title(order: number, text: string): TextLabel
		return label({
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 26),
			Text = text,
			TextSize = 19,
			FontFace = Kit.NumberFont,
			TextColor3 = C.Muted,
			Parent = lockerList,
		})
	end
	headTitle = title(0, "OVER YOUR HEAD")
	headRow = make("Frame", {
		LayoutOrder = 1,
		Size = UDim2.new(1, -8, 0, 46),
		BackgroundTransparency = 1,
		Parent = lockerList,
	}, { Kit.list(Enum.FillDirection.Horizontal, 9) })
	for order, show in Locker.SHOWS do
		headButtons[show] = Kit.button({
			LayoutOrder = order,
			Size = UDim2.fromOffset(202, 44),
			TextSize = 18,
			Parent = headRow,
		}, function()
			Audio.play("Click")
			Net.event("LockerAction"):FireServer("Show", show)
		end)
	end
	for order, kind in { "Aura", "Skin" } do
		title(order * 2, if kind == "Aura" then "AURAS" else "WEAPON SKINS")
		local grid: Frame = make("Frame", {
			LayoutOrder = order * 2 + 1,
			Size = UDim2.new(1, -8, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = lockerList,
		}, {
			make("UIGridLayout", {
				CellSize = UDim2.fromOffset(202, 186),
				CellPadding = UDim2.fromOffset(9, 9),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
		for index, item in CosmeticConfig.List do
			if item.Kind ~= kind then
				continue
			end
			local border = Kit.stroke(C.Line, 1.5, 0.1)
			local frame: Frame = make("Frame", {
				LayoutOrder = index,
				BackgroundColor3 = C.InkSoft,
				BackgroundTransparency = 0.1,
				BorderSizePixel = 0,
				Parent = grid,
			}, { Kit.corner(8), border })
			local window: Frame = make("Frame", {
				Name = "Ventana",
				Position = UDim2.fromOffset(6, 6),
				Size = UDim2.new(1, -12, 0, 92),
				BackgroundColor3 = C.Ink,
				BackgroundTransparency = 0.4,
				BorderSizePixel = 0,
				Parent = frame,
			}, { Kit.corner(6) })
			label({
				Position = UDim2.fromOffset(10, 100),
				Size = UDim2.new(1, -20, 0, 20),
				Text = item.Name,
				TextSize = 16,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = frame,
			})
			label({
				Position = UDim2.fromOffset(10, 119),
				Size = UDim2.new(1, -20, 0, 17),
				Text = if item.Weapon then `for the {WeaponConfig.Weapons[item.Weapon].Name}` else "aura",
				TextSize = 14,
				FontFace = Kit.BodyFont,
				TextColor3 = C.Muted,
				Parent = frame,
			})
			local slot: Slot = {
				Item = item,
				Order = index,
				Frame = frame,
				Border = border,
				Icon = nil,
				Button = Kit.button({
					AnchorPoint = Vector2.new(0.5, 1),
					Position = UDim2.new(0.5, 0, 1, -7),
					Size = UDim2.new(1, -14, 0, 38),
					TextSize = 17,
					Parent = frame,
				}, function()
					RewardUi.press(item)
				end),
			}
			table.insert(slots, slot)
			-- En un teléfono el botón es pequeño: vale tocar toda la ficha.
			local whole = make("TextButton", {
				Size = UDim2.new(1, 0, 1, -48),
				BackgroundTransparency = 1,
				Text = "",
				Selectable = false,
				ZIndex = 4,
				Parent = frame,
			}) :: TextButton
			whole.Activated:Connect(function()
				RewardUi.press(item)
			end)
			-- Los retratos, de dos en dos para que abrir la taquilla no dé un tirón
			task.delay(#slots // 2 / 30, function()
				slot.Icon = CosmeticIcon.create(item.Id, { Size = UDim2.fromScale(1, 1), Parent = window }, 2)
			end)
		end
	end
end

-- Primero lo que ya tiene; luego, lo que se gana jugando; y al final, lo de la tienda. Solo al abrir: que no se muevan bajo el dedo.
local function sortLocker()
	for _, slot in slots do
		local rank = if Locker.owns(player, slot.Item.Id) then 0 elseif slot.Item.Robux then 200 else 100
		slot.Frame.LayoutOrder = rank + slot.Order
	end
	lockerList.CanvasPosition = Vector2.zero
end

local function refreshLocker()
	local shows, showing = Locker.shows(player), Locker.showing(player)
	headTitle.Visible, headRow.Visible = #shows > 0, #shows > 0
	for show, button in headButtons do
		button.Visible = table.find(shows, show) ~= nil
		button.Text = Kit.upper(Locker.showName(player, show))
		button.BackgroundColor3 = if show == showing then C.Orange else C.InkSoft
	end
	for _, slot in slots do
		local item, button = slot.Item, slot.Button
		local owns, wears = Locker.owns(player, item.Id), Locker.wears(player, item.Id)
		button.Text = if wears
			then "Take off"
			elseif owns then "Wear"
			elseif item.Robux then "See it in the shop"
			else ways[item.Id] or "Coming soon"
		button.BackgroundColor3 = if wears then C.Orange elseif owns then C.Green elseif item.Robux then C.Blue else C.Ink
		slot.Border.Color = if wears then C.Yellow else C.Line
		slot.Border.Thickness = if wears then 2.5 else 1.5
	end
end

function RewardUi.press(item: CosmeticConfig.Cosmetic)
	Audio.play("Click")
	if Locker.owns(player, item.Id) then
		Net.event("LockerAction"):FireServer("Wear", item.Id, not Locker.wears(player, item.Id))
	elseif item.Robux then
		RewardUi.close()
		LobbyShopUi.open(item.Id)
	else
		RewardUi.show(if string.find(ways[item.Id] or "", "Day") then "Daily" else "Hours")
	end
end

-- Panel -----------------------------------------------------------------------------------------------

local BUILD: { [Tab]: (Frame) -> () } = { Daily = buildDaily, Hours = buildHours, Locker = buildLocker }
local REFRESH: { [Tab]: () -> () } = { Daily = refreshDaily, Hours = refreshHours, Locker = refreshLocker }

function RewardUi.refresh()
	local ready = RewardUi.ready()
	if ready ~= wasReady then
		wasReady = ready
		for _, listener in RewardUi.Changed do
			listener()
		end
	end
	if not open then
		return
	end
	for _, info in TABS do
		local button, on = tabButtons[info.Id], info.Id == tab
		local news = (info.Id == "Daily" and dayReady()) or (info.Id == "Hours" and hourReady())
		button.Text = if news then `{info.Text} <font color="#FFCB48">●</font>` else info.Text
		button.BackgroundColor3 = if on then C.Teal else C.Ink
		button.BackgroundTransparency = if on then 0.25 else 0.45
	end
	REFRESH[tab]()
end

function RewardUi.show(which: Tab)
	tab = which
	local page = pages[which]
	if not page then
		page = make("Frame", {
			Position = UDim2.fromOffset(0, HEAD + 12),
			Size = UDim2.new(1, 0, 1, -HEAD - 12),
			BackgroundTransparency = 1,
			Parent = panel,
		})
		pages[which] = page
		BUILD[which](page)
	end
	for id, other in pages do
		other.Visible = id == which
	end
	if which == "Locker" then
		sortLocker()
	end
	RewardUi.refresh()
	Kit.focus(tabButtons[which])
end

local function place()
	local start = Kit.titleInset(screen, WIDTH, Kit.baseScale(fit))
	for index, info in TABS do
		tabButtons[info.Id].Position = UDim2.new(0, start + (index - 1) * 186, 0.5, 0)
	end
end

local function build()
	screen = Kit.menuScreen("Recompensas", 34)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 0.03,
		Visible = false,
		Parent = screen,
	})
	fit = Kit.scaled(panel, nil, nil, Vector2.new(WIDTH, HEIGHT))
	local header: Frame = make("Frame", {
		Size = UDim2.new(1, 0, 0, HEAD),
		BackgroundColor3 = rgb(58, 84, 100),
		BorderSizePixel = 0,
		Parent = panel,
	}, { Kit.corner(10) })
	for _, info in TABS do
		tabButtons[info.Id] = Kit.button({
			AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.fromOffset(178, 48),
			Text = info.Text,
			TextSize = 22,
			FontFace = Kit.NumberFont,
			Parent = header,
		}, function()
			Audio.play("Click")
			RewardUi.show(info.Id)
		end)
	end
	Kit.close({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Parent = header,
	}, function()
		Audio.play("Click")
		RewardUi.close()
	end)
	Kit.onResize(screen, place)
	place()
end

function RewardUi.close()
	if not open then
		return
	end
	open = false
	Input.setMenu(MENU, false)
	Kit.focus(nil)
	panel.Visible = false
	fit.Scale = goalScale
end

function RewardUi.open(which: Tab?)
	-- Es cosa del lobby, y ahí el centro de la pantalla puede ser del panel de tripulación.
	local boarding = (player:GetAttribute("CrewId") :: number? or 0) ~= 0
	if open or boarding or player:GetAttribute("InVoyage") == true then
		return
	end
	open = true
	panel.Visible = true
	place()
	RewardUi.show(which or (if dayReady() then "Daily" elseif hourReady() then "Hours" else tab))
	goalScale = Kit.baseScale(fit)
	fit.Scale = goalScale * 0.4
	Kit.tween(fit, 0.3, { Scale = goalScale }, Enum.EasingStyle.Back)
	Input.setMenu(MENU, true)
	Audio.play("Objetivo", nil, 0.6, 1.3)
end

function RewardUi.toggle()
	if open then
		RewardUi.close()
	else
		RewardUi.open()
	end
end

function RewardUi.start()
	build()
	-- Lo suyo llega y cambia como atributos (shared/Locker)
	task.spawn(function()
		local folder = player:WaitForChild(Locker.NAME)
		folder.AttributeChanged:Connect(function(name)
			if name == "Claims" or name == "Hours" then
				waiting = 0
			end
			if name ~= "Seconds" then
				RewardUi.refresh()
			end
		end)
		RewardUi.refresh()
	end)
	player.AttributeChanged:Connect(function(name)
		if open and (LOOKS[name] or string.sub(name, 1, 5) == "Skin_") then
			RewardUi.refresh()
		end
	end)
	for _, name in { "CrewId", "InVoyage" } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if (player:GetAttribute("CrewId") :: number? or 0) ~= 0 or player:GetAttribute("InVoyage") == true then
				RewardUi.close()
			end
		end)
	end
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.X then
			RewardUi.close()
		elseif not processed and (input.KeyCode == Enum.KeyCode.B or input.KeyCode == Enum.KeyCode.DPadDown) then
			RewardUi.toggle() -- la tecla de la bolsa, que en el lobby no hay
		end
	end)
	local since = 0
	RunService.RenderStepped:Connect(function(dt)
		since += dt
		if since > 1 then
			since = 0
			RewardUi.refresh() -- el reloj corre, y a medianoche cambia el día
		end
		if open and tab == "Locker" then
			-- Solo se mueven los que están a la vista
			local top = lockerList.AbsolutePosition.Y
			local bottom = top + lockerList.AbsoluteSize.Y
			for _, slot in slots do
				local icon = slot.Icon
				if icon then
					local y = icon.View.AbsolutePosition.Y
					if y < bottom and y + icon.View.AbsoluteSize.Y > top then
						icon.Step(dt)
					end
				end
			end
		end
	end)
end

return RewardUi
