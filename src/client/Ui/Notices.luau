--!strict
-- Mensajes que aparecen y se van: avisos, títulos de isla, recompensas y cuenta atrás.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local GiftConfig = require(ReplicatedStorage.Shared.Config.GiftConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local ReviveConfig = require(ReplicatedStorage.Shared.Config.ReviveConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Input = require(script.Parent.Parent.Controllers.Input)
local Fx = require(script.Parent.Parent.View.Fx)
local Actions = require(script.Parent.Actions)
local CombatText = require(script.Parent.CombatText)
local CosmeticIcon = require(script.Parent.CosmeticIcon)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)
local TravelUi = require(script.Parent.TravelUi)
local WeaponIcon = require(script.Parent.WeaponIcon)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local Notices = {}
local screen: ScreenGui
local front: ScreenGui -- por encima de los menús: solo para los regalos
local toasts: Frame
local titleToken = 0
local titleHolder: Frame
local titleText: TextLabel
local subtitleText: TextLabel
local titleScale: UIScale
local tipText: TextLabel
local tipAt, toastsAt = 0, 0 -- a qué altura van el consejo y los avisos

-- Color de la letra; el fondo es siempre la misma franja oscura.
local STYLES: { [string]: Color3 } = {
	Info = C.White,
	Good = Color3.fromRGB(150, 214, 116),
	Error = Color3.fromRGB(240, 156, 76),
	Danger = Color3.fromRGB(236, 74, 64),
}

local order = 0

local function toast(text: string, style: string)
	order += 1
	local frame = Kit.strip({
		LayoutOrder = -order,
		Size = UDim2.fromOffset(0, 36),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = toasts,
	}, { Kit.padding(70, 0) })
	local text_ = label({
		Size = UDim2.fromScale(0, 1),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = text,
		TextSize = 22,
		FontFace = Kit.NumberFont,
		TextColor3 = STYLES[style] or C.White,
		Outline = 1.8,
		Parent = frame,
	})
	local scale = make("UIScale", { Scale = 0.4, Parent = frame })
	Kit.tween(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	local alive: { Instance } = {}
	for _, child in toasts:GetChildren() do
		if child:IsA("Frame") then
			table.insert(alive, child)
		end
	end
	if #alive > 4 then
		table.sort(alive, function(a, b)
			return (a :: Frame).LayoutOrder > (b :: Frame).LayoutOrder
		end)
		alive[1]:Destroy()
	end
	if style == "Error" then
		Audio.play("Error")
	elseif style == "Danger" then
		Audio.play("Objetivo", nil, 0.7, 0.7)
	elseif style == "Good" then
		Audio.play("Objetivo", nil, 0.7, 1.2)
	end
	task.delay(3.2 + #text * 0.02, function()
		if frame.Parent then
			Kit.tween(scale, 0.2, { Scale = 0.2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Kit.tween(text_, 0.2, { TextTransparency = 1 })
			task.wait(0.2)
			frame:Destroy()
		end
	end)
end

local function title(text: string, subtitle: string?)
	titleToken += 1
	local mine = titleToken
	titleText.Text = text
	subtitleText.Text = subtitle or ""
	titleHolder.Visible = true
	for _, item in { titleText, subtitleText } do
		item.TextTransparency = 0
		local outline = item:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Transparency = 0
		end
	end
	local fit = Kit.fit(0.6, 1)
	if fit < 0.75 then
		-- En pantallas pequeñas, más chico y pegado arriba: debajo va el cuadro de diálogo.
		titleHolder.Position = UDim2.new(0.5, 0, 0, titleHolder.Size.Y.Offset / 2 * fit)
		Hud.hush(3.6)
	else
		titleHolder.Position = UDim2.fromScale(0.5, 0.3)
	end
	titleScale.Scale = 0.3 * fit
	Kit.tween(titleScale, 0.55, { Scale = fit }, Enum.EasingStyle.Back)
	Audio.play("Objetivo", nil, 1.2, 0.8)
	task.delay(3.4, function()
		if titleToken ~= mine then
			return
		end
		for _, item in { titleText, subtitleText } do
			Kit.tween(item, 0.6, { TextTransparency = 1 })
			local outline = item:FindFirstChildOfClass("UIStroke")
			if outline then
				Kit.tween(outline, 0.6, { Transparency = 1 })
			end
		end
		task.wait(0.6)
		if titleToken == mine then
			titleHolder.Visible = false
		end
	end)
end

-- Consejo corto en plena pelea ("¡Salta las ondas!"): grande, arriba y poco rato.
local tipToken = 0
local function tip(text: string, seconds: number?)
	tipToken += 1
	local mine = tipToken
	local size = 40
	tipText.Text = text
	tipText.TextSize = size * 0.5
	tipText.TextTransparency = 0
	tipText.Visible = true
	Kit.tween(tipText, 0.25, { TextSize = size }, Enum.EasingStyle.Back)
	Audio.play("Objetivo", nil, 0.45, 1.5)
	task.delay(seconds or 1.5, function()
		if tipToken == mine then
			tipText.Visible = false
		end
	end)
end

local function build()
	tipText = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.22),
		Size = UDim2.fromOffset(700, 50),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 40,
		TextColor3 = C.Yellow,
		FontFace = Kit.NumberFont,
		Outline = 3,
		Visible = false,
		Parent = screen,
	})
	Kit.scaled(tipText)
	toasts = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 122),
		Size = UDim2.fromOffset(600, 200),
		BackgroundTransparency = 1,
		Parent = screen,
	}, { Kit.list(Enum.FillDirection.Vertical, 7, Enum.HorizontalAlignment.Center) })
	Kit.scaled(toasts)
	titleHolder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(1000, 160),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	})
	titleScale = make("UIScale", { Parent = titleHolder })
	titleText = label({
		Size = UDim2.new(1, 0, 0, 96),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 84,
		FontFace = Kit.NumberFont,
		Outline = 4,
		Parent = titleHolder,
	})
	subtitleText = label({
		Position = UDim2.fromOffset(0, 98),
		Size = UDim2.new(1, 0, 0, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 25,
		Outline = 2.6,
		Parent = titleHolder,
	})
end

-- Recompensas ---------------------------------------------------------------------------------------

local function chest(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position else nil
end

-- Tarjeta con el retrato de un arma, un aura o una skin y, a su derecha, unas filas: texto, tamaño, color, a qué altura, cuánto ocupa, letra y
-- hacia dónde se pega (arriba, si no se dice).
local function weaponCard(id: string, parent: ScreenGui, seconds: number, rows: { { any } }): Frame
	local card = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(520, 176),
		Parent = parent,
	})
	local fit = Kit.scaled(card)
	local props = { Position = UDim2.fromOffset(8, 14), Size = UDim2.fromOffset(190, 148), Parent = card }
	if CosmeticConfig.Items[id] then
		local icon = CosmeticIcon.create(id, props)
		local moving = RunService.RenderStepped:Connect(icon.Step)
		card.Destroying:Once(function()
			moving:Disconnect()
		end)
	else
		CosmeticIcon.edge(id, WeaponIcon.create(id, props))
	end
	for _, row in rows do
		label({
			Position = UDim2.fromOffset(206, row[4]),
			Size = UDim2.fromOffset(302, row[5]),
			Text = row[1],
			TextSize = row[2],
			TextColor3 = row[3],
			FontFace = row[6] or Kit.Font,
			TextWrapped = true,
			TextYAlignment = row[7] or Enum.TextYAlignment.Top,
			Parent = card,
		})
	end
	local goal = Kit.baseScale(fit)
	fit.Scale = goal * 0.3
	Kit.tween(fit, 0.45, { Scale = goal }, Enum.EasingStyle.Back)
	Audio.play("Fiesta")
	task.delay(seconds, function()
		Kit.tween(fit, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.25)
		card:Destroy()
	end)
	return card
end

-- A la mano. El arma llega un instante después que el aviso.
local function draw(id: string)
	local slot = WeaponConfig.Weapons[id].Slot
	task.spawn(function()
		for _ = 1, 20 do
			if Input.owns(slot) then
				Input.selectSlot(slot)
				return
			end
			task.wait(0.1)
		end
	end)
end

local reward: { [string]: (...any) -> () } = {}
local GOLD = Color3.fromRGB(240, 192, 88) -- el metal de las monedas, claro para que se vea a contraluz

function reward.Coins(amount: number, at: Vector3?)
	local from = at or chest()
	if not from then
		return
	end
	CombatText.show(from + Vector3.new(0, 3, 0), `+{amount} ●`, C.Yellow, 26, 1.1)
	Fx.fly(from + Vector3.new(0, 2, 0), math.clamp(math.ceil(amount / 4), 2, 14), GOLD, chest, 1.1, function()
		Audio.play("Moneda")
		Hud.bumpCoins()
	end)
end

function reward.Weapon(id: string)
	local def = WeaponConfig.Weapons[id]
	weaponCard(id, screen, 4.6, {
		{ "NEW WEAPON", 14, C.Yellow, 16, 22 },
		{ def.Name, 36, C.White, 34, 46, Kit.NumberFont },
		{ def.Tagline, 18, C.White, 82, 40, Kit.BodyFont },
		{ `<b>{def.Alt.Name}:</b> {def.Alt.Text}`, 17, C.Muted, 124, 40, Kit.BodyFont },
	})
	draw(id)
end

-- Regalos de quien creó el juego (server/Services/Gifts) y recompensas (server/Services/Lockers). Que no se pierdan: van de uno
-- en uno, por encima de los menús, y esperan a que se levante la cortina de viaje o termine la escena.
type Parcel = { Id: string, Icon: string, Seconds: number, Rows: { { any } } }
local parcels: { Parcel } = {}
local unwrapping = false

local function deliver(parcel: Parcel)
	table.insert(parcels, parcel)
	if unwrapping then
		return
	end
	unwrapping = true
	while parcels[1] do
		while TravelUi.isUp() or CameraController.Scene > 0 do
			task.wait(0.2)
		end
		local next = table.remove(parcels, 1) :: Parcel
		local card = weaponCard(next.Id, front, next.Seconds, next.Rows)
		card.BackgroundTransparency = 0.04 -- debajo puede haber un menú
		card.AnchorPoint, card.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 0.5, -16) -- justo encima de la mira
		Icons.tint(Icons.create(next.Icon, 34, { Position = UDim2.fromOffset(30, 30), Parent = card }), C.Yellow)
		task.wait(next.Seconds + 0.4)
	end
	unwrapping = false
end

function reward.Gift(id: string, from: string, how: string)
	draw(id)
	local words = GiftConfig.message(from, WeaponConfig.Weapons[id].Name, how)
	deliver({
		Id = id,
		Icon = "Gift",
		Seconds = 6,
		Rows = {
			{ words[1], 20, C.White, 12, 44, Kit.BodyFont, Enum.TextYAlignment.Bottom },
			{ words[2], 36, C.Yellow, 60, 44, Kit.NumberFont },
			{ words[3], 21, C.White, 110, 52, Kit.BodyFont },
		},
	})
end

-- Recompensa diaria o por tiempo de juego. `from` = "Day" o "Time".
local FROM = { Day = "TODAY'S REWARD", Time = "PLAY TIME REWARD" } :: { [string]: string }

function reward.Loan(id: string, from: string)
	draw(id)
	local voyage = player:GetAttribute("InVoyage") == true
	deliver({
		Id = id,
		Icon = "Reward",
		Seconds = 4,
		Rows = {
			{ FROM[from], 18, C.White, 26, 26 },
			{ WeaponConfig.Weapons[id].Name, 36, C.Yellow, 54, 44, Kit.NumberFont },
			{
				if voyage then "Yours until this voyage ends." else "On loan for your next voyage.\nGo break it in!",
				19,
				C.White,
				104,
				52,
				Kit.BodyFont,
			},
		},
	})
end

function reward.Cosmetic(id: string, from: string)
	local item = CosmeticConfig.Items[id]
	deliver({
		Id = id,
		Icon = "Reward",
		Seconds = 5,
		Rows = {
			{ `{FROM[from]} · YOURS TO KEEP`, 16, C.White, 18, 24 },
			{ item.Name, 34, C.Yellow, 42, 44, Kit.NumberFont },
			{ item.Text, 18, C.White, 88, 62, Kit.BodyFont },
		},
	})
end

-- Cogida de un pedestal del campo de tiro.
function reward.Equip(id: string)
	draw(id)
	local def = WeaponConfig.Weapons[id]
	toast(`<b>{def.Name}</b> — {def.Alt.Name}: {def.Alt.Text}`, "Info")
end

-- `id` = lo que se gastó de la bolsa (nada si fue la enfermería).
function reward.Healed(amount: number, id: string?)
	local position = chest()
	local over = if id then ItemConfig.Items[id].Over else 0
	local slow = over > 4
	if position then
		Fx.emit("Heart", position, 12)
		local text = if slow then `+{math.round(amount / over)} per second` else `+{math.round(amount)}`
		CombatText.show(position + Vector3.new(0, 2, 0), text, C.Green, 30, 1.1)
	end
	Audio.play("Curar", nil, 1, if slow then 0.8 else 1)
end

-- Corazón de jefe: más vida máxima lo que queda de viaje.
function reward.Heart(amount: number, at: Vector3?)
	local from = at or chest()
	if from then
		Fx.emit("Heart", from + Vector3.new(0, 4, 0), 18, nil, 2)
		CombatText.show(from + Vector3.new(0, 7, 0), `+{amount} max health`, C.Green, 32, 2)
	end
	toast(`<b>Boss heart!</b> +{amount} max health until the voyage ends`, "Good")
	Audio.play("Curar", nil, 1.2, 0.8)
end

function reward.Item(id: string, at: Vector3?, count: number?)
	local position = at or chest()
	local item = ItemConfig.Items[id]
	if position and item then
		local text = if count and count > 1 then `+ {item.Name} ×{count}` else `+ {item.Name}`
		-- El color del objeto, más claro: encima del mundo tiene que leerse.
		CombatText.show(position + Vector3.new(0, 2, 0), text, item.Color:Lerp(C.White, 0.45), 26, 1.3)
	end
	Audio.play("Moneda", nil, 1, if item and item.Fuel then 0.55 else 0.85)
end

-- Caído, a la deriva, atrapado y final ---------------------------------------------------------------

local overlay: Frame
local overlayTitle: TextLabel
local overlayText: TextLabel

local function buildOverlay()
	overlay = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(700, 130),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	})
	Kit.scaled(overlay)
	overlayTitle = label({
		Size = UDim2.new(1, 0, 0, 70),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 58,
		FontFace = Kit.NumberFont,
		Outline = 3.4,
		Parent = overlay,
	})
	overlayText = label({
		Position = UDim2.fromOffset(0, 74),
		Size = UDim2.new(1, 0, 0, 34),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 22,
		Outline = 2.4,
		Parent = overlay,
	})
end

-- Lo que dice de las vidas el cartel de quien acaba de caer. Hasta zarpar de la primera isla no se gastan.
local function livesLeft(state: Instance): string
	local lives = player:GetAttribute("Lives")
	if type(lives) ~= "number" or ReviveConfig.Free[state:GetAttribute("Stage") :: string] then
		return ""
	end
	return if lives == 1 then "  ·  this is your last life" else `  ·  {lives} lives left`
end

local function stepOverlay(state: Instance)
	local respawnAt = player:GetAttribute("RespawnAt")
	local rescue = player:GetAttribute("Rescue")
	local humanoid = Input.humanoid()
	local web = if humanoid and humanoid.Health > 0 then Actions.web() else 0
	local ring = if humanoid and humanoid.Health > 0 then player:GetAttribute("Ring") else nil
	-- Pegado a una telaraña o fuera del corro se puede disparar: el cartel sube para no tapar la mira, justo debajo de la
	-- barra del jefe.
	local fighting = web > 0 or ring ~= nil
	overlay.AnchorPoint = Vector2.new(0.5, if fighting then 0 else 0.5)
	overlay.Position = if fighting then UDim2.new(0.5, 0, 0, Hud.topEdge()) else UDim2.fromScale(0.5, 0.42)
	overlayTitle.TextSize = if fighting then 38 else 58
	overlayTitle.Size = UDim2.new(1, 0, 0, if fighting then 38 else 70)
	overlayText.Position = UDim2.fromOffset(0, if fighting then 38 else 74)
	if type(ring) == "number" and web <= 0 then
		overlay.Visible = true
		overlayTitle.Text = "Back in the ring!"
		overlayTitle.TextColor3 = C.Orange
		overlayText.Text = `The strings come for you in {ring}...`
	elseif web > 0 then
		local _, ready = Actions.dash()
		overlay.Visible = true
		overlayTitle.Text = "Webbed!"
		overlayTitle.TextColor3 = C.White
		overlayText.Text = if not ready
			then `It breaks in {math.ceil(web)}...`
			elseif Input.isTouch() then "Tap DASH to break free"
			elseif Input.isGamepad() then "B: dash to break free"
			else "Q: dash to break free"
	elseif type(respawnAt) == "number" then
		local left = math.max(respawnAt - Workspace:GetServerTimeNow(), 0)
		overlay.Visible = true
		overlayTitle.Text = "Overboard!"
		overlayTitle.TextColor3 = C.Orange
		overlayText.Text = `Back in {math.ceil(left)}...{livesLeft(state)}`
	elseif type(rescue) == "number" then
		overlay.Visible = true
		overlayTitle.Text = "Crew overboard!"
		overlayTitle.TextColor3 = C.Teal
		overlayText.Text = `They'll throw you a rope in {math.max(math.ceil(rescue), 0)}...`
	elseif
		humanoid
		and humanoid.Health <= 0
		and state:GetAttribute("Wipe") == nil
		and player:GetAttribute("Lives") ~= 0 -- sin vidas, lo cuenta la tarjeta de volver (Ui/ReviveUi)
	then
		overlay.Visible = true
		overlayTitle.Text = "Glug!"
		overlayTitle.TextColor3 = C.Orange
		overlayText.Text = "Floating back up..."
	else
		overlay.Visible = false
	end
end

function Notices.show(text: string, style: string?)
	toast(text, style or "Info")
end

function Notices.start()
	screen = Kit.screen("Avisos", 20)
	front = Kit.screen("Regalo", 45, true)
	build()
	buildOverlay()
	Net.event("Notice").OnClientEvent:Connect(function(text: string, style: string, subtitle: string?)
		if style == "Title" then
			title(text, subtitle)
		elseif style == "Tip" then
			tip(text)
		elseif style == "Halt" then
			tip(text, 2.6) -- no se puede, y por qué: fuera de una pelea, con tiempo para leerlo
			Audio.play("Error")
		else
			toast(text, style)
		end
	end)
	Net.event("Reward").OnClientEvent:Connect(function(kind: string, ...)
		local handler = reward[kind]
		if handler then
			handler(...)
		end
	end)
	local state = ReplicatedStorage:WaitForChild("State")
	RunService.RenderStepped:Connect(function(dt)
		stepOverlay(state)
		local top = Hud.topEdge()
		if overlay.Visible and overlay.AnchorPoint.Y == 0 then -- en plena pelea va arriba: lo demás, debajo
			top = overlayText.AbsolutePosition.Y + overlayText.AbsoluteSize.Y - screen.AbsolutePosition.Y
		end
		local free = top
		if titleHolder.Visible then
			free =
				math.max(top, titleHolder.AbsolutePosition.Y + titleHolder.AbsoluteSize.Y - screen.AbsolutePosition.Y)
			if titleHolder.Position.Y.Scale == 0 then
				top = free -- pegado arriba, en pantallas pequeñas
			end
		end
		-- El consejo, por debajo del título y de la barra del jefe; los avisos, por debajo del consejo. Si ya se ven, se
		-- apartan poco a poco.
		local glide = 1 - math.exp(-14 * dt)
		local tipTop = math.max(free, screen.AbsoluteSize.Y * 0.15)
		tipAt += (tipTop - tipAt) * (if tipText.Visible then glide else 1)
		tipText.Position = UDim2.new(0.5, 0, 0, tipAt)
		local toastsTop = if tipText.Visible then tipTop + tipText.AbsoluteSize.Y + 4 else free
		toastsAt += (toastsTop - toastsAt) * (if toasts:FindFirstChildOfClass("Frame") then glide else 1)
		toasts.Position = UDim2.new(0.5, 0, 0, toastsAt)
		CombatText.Top = screen.AbsolutePosition.Y + top
	end)
end

return Notices
