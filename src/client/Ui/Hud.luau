--!strict
-- Información permanente en pantalla, colocada como en las capturas de docs/referencias: vida y armas abajo en
-- el centro; dash, poder y curarse a la derecha, en botones redondos; monedas, tripulación y combustible a la
-- izquierda. En táctil las esquinas de abajo son de los pulgares: entre los dos quedan las armas, a mano de cualquiera, y
-- todo lo demás sube (ver arrange()).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Bag = require(ReplicatedStorage.Shared.Bag)
local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local WeaponStats = require(ReplicatedStorage.Shared.WeaponStats)
local Fingers = require(script.Parent.Parent.Controllers.Fingers)
local Input = require(script.Parent.Parent.Controllers.Input)
local Actions = require(script.Parent.Actions)
local CrewColors = require(script.Parent.CrewColors)
local Icons = require(script.Parent.Icons)
local ItemIcon = require(script.Parent.ItemIcon)
local Kit = require(script.Parent.Kit)
local Thumbs = require(script.Parent.Thumbs)
local WeaponIcon = require(script.Parent.WeaponIcon)

local player = Players.LocalPlayer
local C = Kit.Colors
local rgb = Color3.fromRGB
local make, label = Kit.make, Kit.label

local Hud = {}
Hud.Screen = nil :: ScreenGui?
Hud.Guide = nil :: Frame? -- flecha a la siguiente isla (Ui/GuideUi)
Hud.Revive = nil :: Frame? -- la tarjeta de volver (Ui/ReviveUi)
Hud.Crew = nil :: Frame? -- la lista de la tripulación: de ahí cuelga el botón de traer a alguien de vuelta
Hud.ROW = 106 -- alto de la fila de botones redondos de abajo, con sus nombres

local screen: ScreenGui

local function attribute(instance: Instance?, name: string, default: number): number
	local value = instance and instance:GetAttribute(name)
	return if type(value) == "number" then value else default
end

local function holder(name: string, width: number, height: number, children: { Instance }?): Frame
	return make("Frame", {
		Name = name,
		Size = UDim2.fromOffset(width, height),
		BackgroundTransparency = 1,
		Parent = screen,
	}, children)
end

-- Vida ---------------------------------------------------------------------------------------------

local BAR_WIDTH = 300
local NUMBER = 86 -- lo que ocupa "100/100"
local vitals: Frame
local vitalsScale: UIScale
local health: Kit.Bar
local armor: Kit.Bar
local heart: TextLabel
local hurt = false

local function buildVitals()
	vitals = holder("Vida", BAR_WIDTH, 52)
	vitalsScale = Kit.scaled(vitals)
	armor = Kit.bar({ Size = UDim2.fromOffset(BAR_WIDTH, 13), Parent = vitals }, C.Blue, 13)
	health = Kit.bar(
		{ Position = UDim2.fromOffset(0, 18), Size = UDim2.fromOffset(BAR_WIDTH, 34), Parent = vitals },
		C.Green,
		27
	)
	heart = label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(40, 40),
		Text = "❤️",
		TextSize = 27,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
		Parent = health.Frame,
	})
	-- Una caja fija y centrada: solo cambia de lado, así el número no parpadea fuera de la barra.
	health.Text.Size = UDim2.new(0, NUMBER, 1, 0)
end

local function stepVitals(humanoid: Humanoid?, now: number)
	local value = if humanoid then humanoid.Health else 0
	local maximum = if humanoid then math.max(humanoid.MaxHealth, 1) else 100
	local ratio = math.clamp(value / maximum, 0, 1)
	hurt = ratio < 1
	health.Set(ratio, `{math.ceil(value)}/{math.round(maximum)}`)
	local color = if ratio > 0.6 then C.Green elseif ratio > 0.28 then C.Yellow else C.Red
	-- Mientras le hace efecto lo que se ha tomado, la barra respira.
	local soothed = player:GetAttribute("Soothed") == true
	health.Fill.BackgroundColor3 = if soothed then color:Lerp(C.White, 0.3 + math.sin(now * 6) * 0.25) else color
	-- El corazón va donde acaba la vida, con el número al lado que tenga sitio.
	local spot = math.clamp(ratio * BAR_WIDTH + 16, 20, BAR_WIDTH - 20)
	local before = spot > 130
	heart.Position = UDim2.new(0, spot, 0.5, 0)
	heart.TextSize = 27 * (if ratio < 0.28 and ratio > 0 then 1 + math.abs(math.sin(now * 7)) * 0.28 else 1)
	health.Text.Position = UDim2.fromOffset(if before then spot - 18 - NUMBER else spot + 18, 0)
	local shield, shieldMax = attribute(player, "Armor", 0), attribute(player, "ArmorMax", 0)
	armor.Frame.Visible = shield > 0
	armor.Set(if shieldMax > 0 then shield / shieldMax else 0, `{math.ceil(shield)}`)
end

-- Botones de acción (teclado y mando; en táctil están en Controllers/Touch) ------------------------------

local actions: Frame
local dashButton: Kit.Round
local powerButton: Kit.Round
local healButton: Kit.Round
local healIcon: ViewportFrame
local DIM = rgb(150, 153, 160)

-- Retrato de la curación que se va a gastar, en lugar de la cruz.
function Hud.healIcon(round: Kit.Round): ViewportFrame
	return ItemIcon.create(nil, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromScale(0.72, 0.72),
		ZIndex = 2,
		Parent = round.Button,
	})
end

local function buildActions()
	actions = holder("Acciones", 290, 92)
	Kit.scaled(actions)
	local function place(look: Kit.RoundLook, right: number): Kit.Round
		return Kit.round(look, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(1, -right - look.Size / 2, 1, 0),
			Parent = actions,
		})
	end
	dashButton = place({ Name = "Dash", Icon = "Dash", Size = 92, Ring = MovementConfig.Dash.Charges }, 0)
	powerButton = place({ Name = "Power", Icon = "Power", Size = 76, Ring = 1 }, 116)
	healButton = place({ Name = "Heal", Icon = "Heal", Size = 68, Ring = 1 }, 222)
	healIcon = Hud.healIcon(healButton)
end

local function stepActions(voyage: boolean)
	if not actions.Visible then
		return
	end
	local pad = Input.isGamepad()
	local dash, ready = Actions.dash()
	dashButton.Ring(dash)
	dashButton.Key(if pad then "B" else "Q")
	Icons.tint(dashButton.Icon, if ready then C.White else DIM)
	local power, name = Actions.power()
	powerButton.Ring(power)
	powerButton.Key(if pad then "L2" else "RATÓN")
	powerButton.Name.Text = Kit.upper(name)
	Icons.tint(powerButton.Icon, if power >= 1 then C.White else DIM)
	healButton.Button.Visible = voyage
	if voyage then
		local heal, id, count = Actions.heal()
		healButton.Ring(heal)
		healButton.Key(if pad then "Y" else "F")
		healButton.Name.Text = if id then Kit.upper(ItemConfig.Items[id].Name) else "NO HEALS"
		healButton.Count.Text = if id then tostring(count) else ""
		healButton.Icon.Visible = id == nil
		Icons.tint(healButton.Icon, DIM)
		ItemIcon.set(healIcon, id)
		healIcon.ImageTransparency = if heal >= 1 then 0 else 0.55
	end
end

-- Arma ---------------------------------------------------------------------------------------------

type SlotView = {
	Button: TextButton,
	Border: UIStroke,
	Number: TextLabel,
	Scale: UIScale,
	Index: number, -- su posición entre las armas que se llevan (0 = no la tiene)
}
local SLOT = 56
local PITCH = SLOT + 7 -- de una casilla a la siguiente
local PER_ROW = 6
local FINGER = 0.79 -- escala mínima de las casillas: 44 píxeles, lo que pide un dedo
local cells = PER_ROW -- con el dedo, las que caben entre los dos pulgares
local row: Frame
local rowScale: UIScale
local flip: TextButton -- táctil, con más armas de las que caben: pasa a las siguientes
local slots: { SlotView } = {}
local owned = 0
local page, shownSlot = 0, 0
local placed = ""
local card: Frame
local weaponName: TextLabel
local ammoText: TextLabel
local reserveText: TextLabel
local ammoScale: UIScale
local lastMag = -1

local function buildWeapon()
	row = holder("Arma", PER_ROW * PITCH - 7, SLOT)
	rowScale = Kit.touchable(Kit.scaled(row), FINGER)
	flip = Kit.button({
		Name = "MasArmas",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(SLOT, SLOT),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.5,
		TextSize = 17,
		Selectable = false,
		Visible = false,
		Parent = row,
	}, function() end)
	Fingers.watch(flip, {
		Tap = function()
			page += 1
		end,
	})
	for slot, id in WeaponConfig.Order do
		local button = make("TextButton", {
			Name = "Ranura" .. slot,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(SLOT, SLOT),
			BackgroundColor3 = C.Ink,
			AutoButtonColor = false,
			Text = "",
			Selectable = false,
			Parent = row,
		}, { Kit.corner(7) })
		local border = Kit.stroke(C.Ink, 1.5)
		border.Parent = button
		WeaponIcon.live(id, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.48),
			Size = UDim2.fromScale(0.94, 0.94),
			Parent = button,
		})
		local number = label({
			Position = UDim2.fromOffset(5, 1),
			Size = UDim2.fromOffset(20, 18),
			Text = "",
			TextSize = 13,
			ZIndex = 3,
			Outline = 1.6,
			Parent = button,
		})
		-- Con el dedo hace falta un toque de verdad: si arrastra, está girando la cámara.
		Fingers.watch(button, {
			Tap = function()
				Input.selectSlot(slot)
			end,
		})
		button.Activated:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch then
				Input.selectSlot(slot)
			end
		end)
		slots[slot] = {
			Button = button,
			Border = border,
			Number = number,
			Scale = make("UIScale", { Parent = button }) :: UIScale,
			Index = 0,
		}
	end

	-- Balas del arma en la mano
	card = holder("Balas", 260, 76)
	Kit.scaled(card)
	weaponName = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(260, 22),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 18,
		Outline = 2,
		Parent = card,
	})
	ammoText = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -62, 0, 20),
		Size = UDim2.fromOffset(160, 54),
		FontFace = Kit.NumberFont,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 50,
		Outline = 3,
		Parent = card,
	})
	ammoScale = make("UIScale", { Parent = ammoText })
	reserveText = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 38),
		Size = UDim2.fromOffset(56, 28),
		FontFace = Kit.NumberFont,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextSize = 25,
		TextColor3 = C.Muted,
		Outline = 2.2,
		Parent = card,
	})
end

-- Coloca las casillas de las armas que se llevan. Con teclado o mando, en filas de seis centradas. Con el dedo,
-- una sola fila; si no caben, por páginas, y se enseña la del arma que llevas en la mano.
local function placeSlots(current: number)
	local touch = Input.isTouch()
	local room = if touch then cells else PER_ROW
	local paged = touch and owned > room
	local perPage = if paged then room - 1 else room
	local pages = math.max(math.ceil(owned / perPage), 1)
	if current ~= shownSlot then
		shownSlot = current
		page = if slots[current] then math.max(slots[current].Index - 1, 0) // perPage else 0
	end
	page %= pages
	local key = `{owned}|{touch}|{page}|{room}`
	if key == placed then
		return
	end
	placed = key
	local rows = if touch then 1 else pages
	local columns = if touch then math.clamp(owned, 1, room) else PER_ROW
	row.Size = UDim2.fromOffset(columns * PITCH - 7, rows * PITCH - 7)
	local function cell(line: number, column: number): UDim2
		return UDim2.fromOffset(column * PITCH + SLOT / 2, line * PITCH + SLOT / 2)
	end
	for _, view in slots do
		local line, column = (view.Index - 1) // perPage, (view.Index - 1) % perPage
		local inLine = math.min(owned - line * perPage, perPage)
		view.Button.Visible = view.Index > 0 and (not paged or line == page)
		view.Number.Text = if touch or view.Index > 10 then "" else tostring(view.Index % 10)
		view.Button.Position = if touch then cell(0, column) else cell(line, column + (PER_ROW - inLine) / 2)
	end
	flip.Visible = paged
	flip.Text = `{page + 1}/{pages}\n<font size="13">MORE</font>`
	flip.Position = cell(0, columns - 1)
end

local function stepWeapon(humanoid: Humanoid?, dt: number)
	local current = attribute(humanoid, "Slot", 0)
	local count = 0
	for slot in WeaponConfig.Order do
		count += if Input.owns(slot) then 1 else 0
		slots[slot].Index = if Input.owns(slot) then count else 0
	end
	owned = count
	placeSlots(current)
	local loadout = player:FindFirstChild("Loadout")
	for slot, id in WeaponConfig.Order do
		local view = slots[slot]
		local item = loadout and loadout:FindFirstChild(id)
		if item and view.Button.Visible then
			local active = slot == current
			view.Border.Color = if active then C.White else C.Ink
			view.Border.Thickness = if active then 2.5 else 1.5
			view.Button.BackgroundTransparency = if active then 0.25 else 0.5
			local goal = if active then 1.06 else 0.96
			view.Scale.Scale += (goal - view.Scale.Scale) * (1 - math.exp(-16 * dt))
		end
	end
	local id = WeaponStats.idOfSlot(current)
	local item = id and loadout and loadout:FindFirstChild(id)
	if not id or not item then
		return
	end
	local stats = WeaponStats.resolve(id, item)
	weaponName.Text = stats.Name
	-- Sin balas que contar, el nombre baja a su sitio.
	weaponName.Position = UDim2.new(1, 0, 0, if stats.Mag > 0 then 0 else 48)
	ammoScale.Scale += (1 - ammoScale.Scale) * (1 - math.exp(-14 * dt))
	if stats.Mag <= 0 then
		ammoText.Text, reserveText.Text = "", ""
		return
	end
	local mag = attribute(humanoid, "Mag" .. current, 0)
	if mag ~= lastMag then
		if mag < lastMag then
			ammoScale.Scale = 1.14
		end
		lastMag = mag
	end
	ammoText.Text = if attribute(humanoid, "ReloadEnd", 0) > 0 then "···" else tostring(mag)
	ammoText.TextColor3 = if mag <= math.max(1, stats.Mag * 0.2) then C.Red else C.White
	reserveText.Text = "/ ∞"
end

-- Monedas y vidas ----------------------------------------------------------------------------------

local purse: Frame
local coinText: TextLabel
local coinScale: UIScale
local shownCoins = 0
local livesText: TextLabel
local cargoText: TextLabel

local function buildPurse()
	purse = Kit.strip({
		Name = "Monedas",
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		Visible = false,
		Parent = screen,
	}, {
		Kit.list(Enum.FillDirection.Horizontal, 9, nil, Enum.VerticalAlignment.Center),
		make("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 56) }),
		Kit.coin(32),
	}, true)
	Kit.scaled(purse)
	coinText = label({
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Kit.NumberFont,
		TextSize = 37,
		Outline = 2.6,
		Parent = purse,
	})
	coinScale = make("UIScale", { Parent = coinText })
	make("Frame", { LayoutOrder = 2, Size = UDim2.fromOffset(6, 1), BackgroundTransparency = 1, Parent = purse })
	Icons.create("Buoy", 27, { LayoutOrder = 3, Parent = purse })
	livesText = label({
		LayoutOrder = 4,
		Size = UDim2.fromOffset(0, 46),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Kit.NumberFont,
		TextSize = 28,
		Outline = 2.4,
		Parent = purse,
	})
	cargoText = label({
		Name = "Carga",
		Size = UDim2.fromOffset(330, 24),
		TextSize = 16,
		TextColor3 = C.Yellow,
		Outline = 2,
		Visible = false,
		Parent = screen,
	})
	Kit.scaled(cargoText)
end

function Hud.bumpCoins()
	coinScale.Scale = 1.2
end

local function stepPurse(voyage: boolean, now: number, dt: number)
	local coins = attribute(player, "Coins", 0)
	local gap = coins - shownCoins
	if math.abs(gap) < 1 then
		shownCoins = coins
	else
		shownCoins += gap * (1 - math.exp(-9 * dt))
	end
	coinScale.Scale += (1 - coinScale.Scale) * (1 - math.exp(-10 * dt))
	coinText.Text = tostring(math.round(shownCoins))
	purse.Visible = voyage
	-- La última vida late: a la siguiente caída, fuera
	local lives = attribute(player, "Lives", 0)
	livesText.Text = tostring(lives)
	livesText.TextColor3 = if lives > 1 then C.White elseif lives == 1 then C.Orange else C.Red
	livesText.TextTransparency = if lives == 1 then 0.2 + math.sin(now * 3) * 0.2 else 0
	local cargo = Bag.count(player, "barril")
	cargoText.Visible = voyage and cargo > 0
	cargoText.Text = `{cargo} {if cargo == 1 then "barrel" else "barrels"} on you: off to the boat's boiler`
end

-- Objetivo y jefe ----------------------------------------------------------------------------------

local objective: Frame
local objectiveText: TextLabel
local objectiveScale: UIScale
local lastObjective = ""
local objectiveRoom, lastRoom = math.huge, math.huge -- píxeles que tiene a lo ancho
local LETTER = 8.8 -- lo que ocupa una letra del objetivo, de media
local BOSS_WIDTH = 480
local bossHolder: Frame
local bossScale: UIScale
local bossName: TextLabel
local bossBar: Kit.Bar
local bossMarks: { Frame } = {} -- rayas donde el jefe cambia de forma de pelear
local markedBy = ""
local raceText: TextLabel
local hushUntil = 0

-- Guarda el objetivo un momento: en un móvil, el título de la isla ocupa ese mismo sitio.
function Hud.hush(seconds: number)
	hushUntil = os.clock() + seconds
end

local function buildTop()
	objective = Kit.strip({
		Name = "Objetivo",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(0, 42),
		AutomaticSize = Enum.AutomaticSize.X,
		Visible = false,
		Parent = screen,
	}, { Kit.padding(64, 0) })
	objectiveScale = Kit.scaled(objective)
	objectiveText = label({
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 19,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 1.6,
		Parent = objective,
	})
	bossHolder = holder("Jefe", BOSS_WIDTH, 54)
	bossHolder.Visible = false
	bossScale = Kit.scaled(bossHolder)
	bossName = label({
		Size = UDim2.new(1, 0, 0, 28),
		FontFace = Kit.NumberFont,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 25,
		Outline = 2.4,
		Parent = bossHolder,
	})
	bossBar =
		Kit.bar({ Position = UDim2.fromOffset(0, 31), Size = UDim2.new(1, 0, 0, 20), Parent = bossHolder }, C.Red, 16)
	raceText = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 62),
		Size = UDim2.fromOffset(300, 50),
		FontFace = Kit.NumberFont,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 42,
		Outline = 3,
		Visible = false,
		Parent = screen,
	})
end

-- `marks` = en qué parte de la vida va cada raya, separadas por espacios ("0.66 0.33").
local function markBar(marks: string)
	if marks == markedBy then
		return
	end
	markedBy = marks
	for _, mark in bossMarks do
		mark:Destroy()
	end
	table.clear(bossMarks)
	for _, text in string.split(marks, " ") do
		local ratio = tonumber(text)
		if ratio and ratio > 0.01 and ratio < 0.99 then
			table.insert(
				bossMarks,
				Kit.make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.fromScale(ratio, 0),
					Size = UDim2.new(0, 3, 1, 0),
					BackgroundColor3 = C.Ink,
					BorderSizePixel = 0,
					ZIndex = 3,
					Parent = bossBar.Frame,
				})
			)
		end
	end
end

-- Parte un texto en dos líneas por el espacio más cercano a la mitad.
local function inTwo(text: string): string
	local middle, best = #text / 2, 0
	for at in string.gmatch(text, "() ") do
		if math.abs(at :: any - middle) < math.abs(best - middle) then
			best = at :: any
		end
	end
	return if best > 0 then string.sub(text, 1, best - 1) .. "\n" .. string.sub(text, best + 1) else text
end

local function stepTop(state: Instance, voyage: boolean)
	local goal = state:FindFirstChild("Objective") :: StringValue?
	-- Con toda la tripulación caída no hay nada que hacer ahí fuera: manda la tarjeta de volver (Ui/ReviveUi)
	local text = if voyage and goal and state:GetAttribute("LastCall") == nil then goal.Value else ""
	if text ~= lastObjective or objectiveRoom ~= lastRoom then
		lastObjective, lastRoom = text, objectiveRoom
		local base = Kit.baseScale(objectiveScale)
		local tight = (utf8.len(text) or #text) * LETTER * base > objectiveRoom
		objective.Size = UDim2.fromOffset(0, if tight then 52 else 42)
		objectiveText.Text = `<font color="#FFCB48">★</font>  {if tight then inTwo(text) else text}`
		-- Saltito para que se note que cambió.
		objectiveScale.Scale = base * 1.16
		Kit.tween(objectiveScale, 0.4, { Scale = base }, Enum.EasingStyle.Back)
	end
	bossHolder.Visible = false
	local monsters = state:FindFirstChild("Monsters")
	for _, monster in if voyage and monsters then monsters:GetChildren() else {} do
		if monster:GetAttribute("Elite") ~= true or monster:GetAttribute("Awake") ~= true then
			continue
		end
		local species = MonsterConfig.Species[monster:GetAttribute("Species") :: string]
		if species then
			bossHolder.Visible = true
			bossName.Text = species.Variants[math.clamp(attribute(monster, "Tier", 1), 1, #species.Variants)].Name
			local value = attribute(monster, "Health", 0)
			bossBar.Set(value / math.max(attribute(monster, "MaxHealth", 1), 1), tostring(math.ceil(value)))
			local marks = monster:GetAttribute("Marks")
			markBar(if type(marks) == "string" then marks else "")
		end
	end
	local quiet = os.clock() < hushUntil -- el título del jefe ocupa ese mismo sitio
	objective.Visible = text ~= "" and not quiet
	bossHolder.Visible = bossHolder.Visible and not quiet
	local began = player:GetAttribute("RaceStart")
	raceText.Visible = type(began) == "number" and not voyage
	if type(began) == "number" then
		local elapsed = if began == 0 then 0 else math.max(workspace:GetServerTimeNow() - began, 0)
		raceText.Text = string.format("%.2f", elapsed)
	end
end

-- Barco: medidor de combustible y velocidad ------------------------------------------------------------

local GAUGE = 204 -- ancho del medidor; se ve algo más de su mitad de arriba
local TALL = 130 -- alto a la vista
local HUB = Vector2.new(GAUGE / 2, GAUGE / 2)
local SWEEP = math.rad(48) -- de vertical a cada extremo
local HOLE = 13 -- radio del aro del centro

local boatPanel: Frame
local needle: Path2D
local pump: Frame
local speedText: TextLabel
local fuelText: TextLabel
local hint: Frame
local hintText: TextLabel

-- Punto del medidor: 0 = vacío, 1 = lleno, a `reach` del centro. En proporción: un Path2D no escala los píxeles.
local function dial(ratio: number, reach: number): UDim2
	local angle = (ratio * 2 - 1) * SWEEP
	return UDim2.fromScale((HUB.X + math.sin(angle) * reach) / GAUGE, (HUB.Y - math.cos(angle) * reach) / TALL)
end

local function stroke(parent: Instance, thickness: number, color: Color3, from: UDim2, to: UDim2): Path2D
	local path = Instance.new("Path2D")
	path.Color3, path.Thickness = color, thickness
	path:SetControlPoints({ Path2DControlPoint.new(from), Path2DControlPoint.new(to) })
	path.Parent = parent
	return path
end

local function buildBoat()
	boatPanel = holder("Barco", GAUGE + 104, TALL)
	boatPanel.Visible = false
	Kit.touchable(Kit.scaled(boatPanel), 0.62) -- en un teléfono va en una esquina, sin pisar los botones
	local face = make("Frame", {
		Size = UDim2.fromOffset(GAUGE, TALL),
		ClipsDescendants = true,
		BackgroundTransparency = 1,
		Parent = boatPanel,
	})
	make("Frame", {
		Size = UDim2.fromOffset(GAUGE, GAUGE),
		BackgroundColor3 = rgb(8, 8, 10),
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Parent = face,
	}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local marks = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = face })
	for index = 0, 4 do
		stroke(marks, 2.4, C.White, dial(index / 4, GAUGE * 0.39), dial(index / 4, GAUGE * 0.455))
	end
	for index, letter in { "E", "F" } do
		label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = dial(if index == 1 then 0.04 else 0.96, GAUGE * 0.32) + UDim2.fromOffset(0, 8),
			Size = UDim2.fromOffset(20, 20),
			Text = letter,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = marks,
		})
	end
	pump = Icons.create("Fuel", 30, { Position = UDim2.fromOffset(HUB.X, HUB.Y - 40), Parent = marks })
	needle = stroke(marks, 3.4, C.Red, dial(0, HOLE), dial(0, GAUGE * 0.42))
	make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(HUB.X, HUB.Y),
		Size = UDim2.fromOffset(HOLE * 2 - 3, HOLE * 2 - 3),
		BackgroundTransparency = 1,
		Parent = marks,
	}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Kit.stroke(C.Red, 3) })
	speedText = label({
		Position = UDim2.fromOffset(GAUGE + 10, 58),
		Size = UDim2.fromOffset(96, 40),
		FontFace = Kit.NumberFont,
		TextSize = 37,
		Outline = 2.6,
		Parent = boatPanel,
	})
	fuelText = label({
		Position = UDim2.fromOffset(GAUGE + 10, 100),
		Size = UDim2.fromOffset(96, 24),
		FontFace = Kit.NumberFont,
		TextSize = 23,
		TextColor3 = C.Muted,
		Outline = 2,
		Parent = boatPanel,
	})
	hint = Kit.strip({
		Name = "Pista",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(0, 32),
		AutomaticSize = Enum.AutomaticSize.X,
		Visible = false,
		Parent = screen,
	}, { Kit.padding(64, 0) })
	Kit.scaled(hint)
	hintText = label({
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 1.6,
		Parent = hint,
	})
end

-- Cómo se nada: se recuerda unos segundos al caer al agua, y solo las primeras veces.
local SWIM_HINTS = 4
local dips, dipAt, wasWet = 0, -99, false

local function stepHint(helm: boolean, empty: boolean, humanoid: Humanoid?, now: number)
	local wet = humanoid ~= nil and humanoid:GetState() == Enum.HumanoidStateType.Swimming
	if wet and not wasWet and now - dipAt > 12 then
		dips += 1
		dipAt = now
	end
	wasWet = wet
	local swim = wet and dips <= SWIM_HINTS and now - dipAt < 7
	hint.Visible = (helm or swim) and not Input.MenuOpen
	if not hint.Visible then
		return
	end
	hintText.TextColor3 = if empty then rgb(236, 74, 64) else C.White
	local text = {
		"W A S D: steer  ·  SHIFT: turbo  ·  SPACE: let go of the helm",
		"SPACE: climb and jump  ·  C: dive",
	}
	if Input.isGamepad() then
		text = { "Stick: steer  ·  L3: turbo  ·  A: let go of the helm", "A: climb and jump  ·  L1: dive" }
	elseif Input.isTouch() then
		text = {
			"Stick: steer  ·  Dash: turbo  ·  Jump: let go of the helm",
			"Jump: climb and jump  ·  Dive: go down",
		}
	end
	hintText.Text = if empty
		then "Out of fuel! Time to row... look for barrels on the islands"
		elseif helm then text[1]
		else text[2]
end

local shownFuel = 0

local function stepBoat(root: BasePart?, humanoid: Humanoid?, voyage: boolean, now: number, dt: number)
	local _, boat = SimWorld.getBoat()
	local helm = root ~= nil and root:GetAttribute("Helm") == true
	local aboard = root ~= nil and (root:GetAttribute("OnBoat") == true or helm)
	boatPanel.Visible = voyage and boat ~= nil and aboard and not player:GetAttribute("Out")
	if not boat or not boatPanel.Visible then
		stepHint(false, false, humanoid, now)
		return
	end
	local fuel, fuelMax = attribute(boat, "Fuel", 0), math.max(attribute(boat, "FuelMax", 100), 1)
	-- En la batalla final la caldera no se gasta
	local endless = boat:GetAttribute("Endless") == true
	local ratio = if endless then 1 else math.clamp(fuel / fuelMax, 0, 1)
	-- La aguja llega con un poco de inercia.
	shownFuel += (ratio - shownFuel) * (1 - math.exp(-6 * dt))
	needle:SetControlPoints({
		Path2DControlPoint.new(dial(shownFuel, HOLE)),
		Path2DControlPoint.new(dial(shownFuel, GAUGE * 0.42)),
	})
	fuelText.Text = if endless then "∞" else `{math.ceil(fuel)} / {math.floor(fuelMax)}`
	local low = ratio < BoatConfig.Fuel.LowWarning
	Icons.tint(pump, if low and math.floor(now * 4) % 2 == 0 then C.Red else C.White)
	fuelText.TextColor3 = if low then C.Red else C.Muted
	local velocity = boat.AssemblyLinearVelocity
	local knots = math.round(Vector3.new(velocity.X, 0, velocity.Z).Magnitude * 0.5)
	speedText.Text = `{knots}<font size="20"> {if knots == 1 then "knot" else "knots"}</font>`
	stepHint(helm, helm and fuel <= 0 and not endless, humanoid, now)
end

-- Cuántos píxeles ocupa desde abajo lo que hay en el centro: los diálogos van encima.
function Hud.bottomEdge(): number
	local top = math.huge
	for _, frame in { vitals, row, hint, boatPanel, Hud.Revive } do
		if frame and frame.Visible and frame.AnchorPoint.Y == 1 and frame.AnchorPoint.X == 0.5 then
			top = math.min(top, frame.AbsolutePosition.Y)
		end
	end
	return if top == math.huge then 0 else screen.AbsolutePosition.Y + screen.AbsoluteSize.Y - top
end

-- Hasta dónde llega por arriba lo que hay en el centro: los avisos empiezan debajo.
function Hud.topEdge(): number
	local edge = 0
	for _, frame in { objective, bossHolder, Hud.Guide } do
		if frame and frame.Visible then
			edge = math.max(edge, frame.AbsolutePosition.Y + frame.AbsoluteSize.Y - screen.AbsolutePosition.Y)
		end
	end
	return math.max(edge + 10, 62)
end

-- Tripulación --------------------------------------------------------------------------------------

type Mate = { Frame: Frame, Bar: Kit.Bar, Name: TextLabel, Out: TextLabel, Color: Color3, Ratio: number }
local crewHolder: Frame
local mates: { [Player]: Mate } = {}

local function buildCrew()
	crewHolder = holder("Tripulacion", 200, 180, { Kit.list(Enum.FillDirection.Vertical, 4) })
	Kit.scaled(crewHolder)
	Hud.Crew = crewHolder
end

local function forget(other: Player)
	local mate = mates[other]
	if mate then
		Kit.Solid[mate.Frame] = nil
		mate.Frame:Destroy()
		mates[other] = nil
	end
end

local function stepCrew(voyage: boolean)
	for _, other in Players:GetPlayers() do
		local show = voyage and other ~= player and other:GetAttribute("InVoyage") == true
		local mate = mates[other]
		if show and not mate then
			local color = CrewColors.of(other)
			local frame = make("Frame", {
				Size = UDim2.fromOffset(38 + 150, 31),
				BackgroundTransparency = 1,
				Parent = crewHolder,
			})
			-- Su cara, con el aro de su color: la misma con la que se le señala (MateUi)
			local face: ImageLabel = make("ImageLabel", {
				Position = UDim2.fromOffset(2, 1),
				Size = UDim2.fromOffset(28, 28),
				BackgroundColor3 = C.InkSoft,
				BorderSizePixel = 0,
				Parent = frame,
			}, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Kit.stroke(color, 2.5) })
			Kit.photo(other.UserId, face)
			mate = {
				Frame = frame,
				Color = color,
				Name = label({
					Position = UDim2.fromOffset(38, 0),
					Size = UDim2.new(1, -38, 0, 18),
					Text = other.DisplayName,
					TextSize = 14,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Outline = 1.8,
					Parent = frame,
				}),
				Bar = Kit.bar(
					{ Position = UDim2.fromOffset(38, 20), Size = UDim2.fromOffset(150, 8), Parent = frame },
					C.Green,
					10
				),
				Out = label({
					Position = UDim2.fromOffset(38, 15),
					Size = UDim2.new(1, -38, 0, 18),
					Text = "OUT OF LIVES",
					TextSize = 15,
					TextColor3 = C.Orange,
					Outline = 1.6,
					Visible = false,
					Parent = frame,
				}),
				Ratio = 1,
			}
			mates[other] = mate :: Mate
			Kit.Solid[frame] = "Derecha"
		elseif mate and not show then
			forget(other)
			mate = nil
		end
		if mate then
			local character = other.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			-- Sin personaje puede ser que esté muy lejos (su zona no está cargada): vale lo último que se supo.
			local out = other:GetAttribute("Out") == true
			local ratio = if out
				then 0
				elseif humanoid then humanoid.Health / math.max(humanoid.MaxHealth, 1)
				elseif other:GetAttribute("RespawnAt") then 0
				else mate.Ratio
			mate.Ratio = ratio
			mate.Bar.Set(ratio)
			mate.Bar.Fill.BackgroundColor3 = if ratio > 0.5 then C.Green elseif ratio > 0.25 then C.Yellow else C.Red
			mate.Bar.Frame.Visible, mate.Out.Visible = not out, out
			mate.Name.TextColor3 = if out then C.Muted elseif ratio <= 0 then C.Red else mate.Color
		end
	end
	for other in mates do
		if not other.Parent then
			forget(other)
		end
	end
end

-- Coloca cada bloque. Los bloques se escalan solos, así que las separaciones también van escaladas.
local function arrange()
	local touch = Input.isTouch()
	local fit = Kit.baseScale(vitalsScale)
	local function put(frame: GuiObject, anchorX: number, anchorY: number, position: UDim2)
		frame.AnchorPoint = Vector2.new(anchorX, anchorY)
		frame.Position = position
	end
	-- El panel de la tripulación (lobby) ocupa el centro de abajo. En un teléfono, al timón las armas dejan ver el mar.
	local choosing = attribute(player, "CrewId", 0) ~= 0
	-- En el lobby nada hace daño: ahí la vida solo sale si falta (en un teléfono taparía el Salón de la Fama).
	-- Fuera, sin vidas, no hay nada que manejar: ahí va la tarjeta de volver.
	local idle = choosing or player:GetAttribute("Out") == true
	vitals.Visible = (touch or not choosing)
		and (hurt or player:GetAttribute("InVoyage") == true)
		and not player:GetAttribute("Out")
	row.Visible = not idle and not (touch and Input.atHelm())
	card.Visible = not idle and not touch -- con el dedo, las balas van en el botón de disparar
	actions.Visible = not touch and not idle
	-- Por dónde los esquiva la flecha del objetivo
	Kit.Solid[purse] = "Derecha"
	Kit.Solid[vitals] = if touch then "Derecha" else "Encima"
	Kit.Solid[row] = "Encima"
	Kit.Solid[boatPanel] = if touch then "Debajo" else "Derecha"
	Kit.Solid[objective], Kit.Solid[bossHolder] = "Debajo", "Debajo"
	if touch then
		-- Tamaño de pantalla de móvil: lo tuyo arriba a la izquierda y el medidor del barco arriba a la derecha.
		put(purse, 0, 0, UDim2.fromOffset(0, 2))
		put(vitals, 0, 0, UDim2.fromOffset(18, 4 + 38 * fit))
		put(cargoText, 0, 0, UDim2.fromOffset(20, 8 + 94 * fit))
		put(crewHolder, 0, 0, UDim2.fromOffset(20, 10 + 122 * fit))
		put(boatPanel, 1, 0, UDim2.new(1, -8, 0, 4))
		-- Las armas, abajo: centradas si caben entre los dos pulgares y, si no, pegadas a los botones. La palanca sale donde se
		-- apoya el dedo, hasta casi la mitad de la pantalla: cuanto más a la izquierda, más sitio le quitarían.
		local width = screen.AbsoluteSize.X
		local near, far = math.max(Thumbs.left(), width * 0.3), width - Thumbs.right()
		cells = math.clamp((far - near + 6) // (PITCH * Kit.baseScale(rowScale)), 4, 10)
		local reach = row.AbsoluteSize.X / 2
		put(row, 0.5, 1, UDim2.new(0, math.min(width / 2, far - reach), 1, -8))
		put(hint, 0.5, 1, UDim2.new(0.5, 0, 1, if row.Visible then -16 - row.AbsoluteSize.Y else -12))
		-- El objetivo, entre la vida y el medidor, y centrado si cabe.
		local left = 28 + vitals.AbsoluteSize.X
		local right = width - 8 - (if boatPanel.Visible then boatPanel.AbsoluteSize.X + 6 else 0)
		objectiveRoom = math.floor(right - left)
		local function middle(size: number): number
			local half = math.min(objectiveRoom, size) / 2
			return math.clamp(width / 2, left + half, right - half)
		end
		put(objective, 0.5, 0, UDim2.fromOffset(middle(objectiveText.AbsoluteSize.X), 4))
		-- La vida del jefe, justo debajo: tan ancha como se pueda sin descentrarla.
		local bossFit = Kit.baseScale(bossScale)
		local even = 2 * math.min(width / 2 - left, right - width / 2)
		local bossWidth = math.min(BOSS_WIDTH * bossFit, math.max(even, 230), objectiveRoom)
		bossHolder.Size = UDim2.fromOffset(bossWidth / bossFit, 54)
		put(bossHolder, 0.5, 0, UDim2.fromOffset(middle(bossWidth), 4 + 54 * bossFit))
		return
	end
	objectiveRoom = math.huge
	put(objective, 0.5, 0, UDim2.new(0.5, 0, 0, 8))
	bossHolder.Size = UDim2.fromOffset(BOSS_WIDTH, 54)
	put(bossHolder, 0.5, 0, UDim2.new(0.5, 0, 0, 58))
	put(row, 0.5, 1, UDim2.new(0.5, 0, 1, -16))
	local above = 16 + (row.Size.Y.Offset + 10) * Kit.baseScale(rowScale)
	put(vitals, 0.5, 1, UDim2.new(0.5, 0, 1, -above))
	put(hint, 0.5, 1, UDim2.new(0.5, 0, 1, -above - 60 * fit))
	put(actions, 1, 1, UDim2.new(1, -26, 1, -12 - 20 * fit))
	put(card, 1, 1, UDim2.new(1, -28, 1, -12 - 130 * fit))
	put(boatPanel, 0, 1, UDim2.new(0, 18, 1, -10 - Hud.ROW * fit))
	put(purse, 0, 0.5, UDim2.fromScale(0, 0.42))
	put(cargoText, 0, 1, UDim2.new(0, 20, 0.42, -28 * fit))
	put(crewHolder, 0, 0, UDim2.new(0, 20, 0.42, 34 * fit))
end

function Hud.start()
	screen = Kit.screen("Hud", 10)
	Hud.Screen = screen
	buildVitals()
	buildActions()
	buildWeapon()
	buildPurse()
	buildTop()
	buildBoat()
	buildCrew()
	arrange()
	local state = ReplicatedStorage:WaitForChild("State")
	local slow = 0
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local voyage = player:GetAttribute("InVoyage") == true
		stepVitals(humanoid, now)
		stepActions(voyage)
		stepWeapon(humanoid, dt)
		stepPurse(voyage, now, dt)
		stepTop(state, voyage)
		stepBoat(root, humanoid, voyage, now, dt)
		slow += dt
		if slow > 0.2 then
			slow = 0
			stepCrew(voyage)
			arrange()
		end
	end)
end

return Hud
