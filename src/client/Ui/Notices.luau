--!strict
-- Mensajes que aparecen y se van: avisos, títulos de isla, recompensas, cuenta atrás y el final.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local Fx = require(script.Parent.Parent.View.Fx)
local CombatText = require(script.Parent.CombatText)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local WeaponIcon = require(script.Parent.WeaponIcon)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local Notices = {}
local screen: ScreenGui
local toasts: Frame
local titleToken = 0
local titleHolder: Frame
local titleText: TextLabel
local subtitleText: TextLabel
local titleScale: UIScale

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

local function build()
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

local function weaponCard(id: string)
	local def = WeaponConfig.Weapons[id]
	if not def then
		return
	end
	local card = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(520, 176),
		Parent = screen,
	})
	local fit = Kit.scaled(card)
	WeaponIcon.create(id, {
		Position = UDim2.fromOffset(8, 14),
		Size = UDim2.fromOffset(190, 148),
		Parent = card,
	})
	local rows: { { any } } = {
		{ "NUEVA ARMA", 14, C.Yellow, 16, 22 },
		{ def.Name, 36, C.White, 34, 46, Kit.NumberFont },
		{ def.Tagline, 18, C.White, 82, 40, Kit.BodyFont },
		{ `<b>{def.Alt.Name}:</b> {def.Alt.Text}`, 17, C.Muted, 124, 40, Kit.BodyFont },
	}
	for _, row in rows do
		label({
			Position = UDim2.fromOffset(206, row[4]),
			Size = UDim2.fromOffset(302, row[5]),
			Text = row[1],
			TextSize = row[2],
			TextColor3 = row[3],
			FontFace = row[6] or Kit.Font,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = card,
		})
	end
	local goal = Kit.baseScale(fit)
	fit.Scale = goal * 0.3
	Kit.tween(fit, 0.45, { Scale = goal }, Enum.EasingStyle.Back)
	Audio.play("Fiesta")
	task.delay(4.6, function()
		Kit.tween(fit, 0.25, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		task.wait(0.25)
		card:Destroy()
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
	weaponCard(id)
	local def = WeaponConfig.Weapons[id]
	-- El arma llega un instante después que el aviso.
	task.spawn(function()
		for _ = 1, 20 do
			if Input.owns(def.Slot) then
				Input.selectSlot(def.Slot)
				return
			end
			task.wait(0.1)
		end
	end)
end

function reward.Equip(slot: number)
	Input.selectSlot(slot)
	local id = WeaponConfig.Order[slot]
	if id then
		local def = WeaponConfig.Weapons[id]
		toast(`<b>{def.Name}</b> — {def.Alt.Name}: {def.Alt.Text}`, "Info")
	end
end

-- `id` = lo que se gastó de la bolsa (nada si fue la enfermería).
function reward.Healed(amount: number, id: string?)
	local position = chest()
	local item = if id then ItemConfig.Items[id] else nil
	local regen = item and item.Regen
	if position then
		Fx.emit("Heart", position, 12)
		local text = if regen then `+{regen.PerSecond} por segundo` else `+{amount}`
		CombatText.show(position + Vector3.new(0, 2, 0), text, C.Green, 30, 1.1)
	end
	Audio.play("Curar", nil, 1, if regen then 0.8 else 1)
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

function reward.Ammo(weaponId: string, at: Vector3?)
	local position = at or chest()
	local def = WeaponConfig.Weapons[weaponId]
	if position and def then
		CombatText.show(position + Vector3.new(0, 2, 0), `Munición: {def.Name}`, C.Blue, 24, 1.2)
	end
	Audio.play("Recarga", nil, 0.8, 1.3)
end

-- Caído, a la deriva y final -------------------------------------------------------------------------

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

local function stepOverlay(state: Instance)
	local respawnAt = player:GetAttribute("RespawnAt")
	local rescue = player:GetAttribute("Rescue")
	local humanoid = Input.humanoid()
	if type(respawnAt) == "number" then
		local left = math.max(respawnAt - Workspace:GetServerTimeNow(), 0)
		overlay.Visible = true
		overlayTitle.Text = "¡Al agua!"
		overlayTitle.TextColor3 = C.Orange
		overlayText.Text = `Vuelves en {math.ceil(left)}...`
	elseif type(rescue) == "number" then
		overlay.Visible = true
		overlayTitle.Text = "¡Hombre al agua!"
		overlayTitle.TextColor3 = C.Teal
		overlayText.Text = `Te lanzan una cuerda en {math.max(math.ceil(rescue), 0)}...`
	elseif humanoid and humanoid.Health <= 0 and state:GetAttribute("Wipe") == nil then
		overlay.Visible = true
		overlayTitle.Text = "¡Glup!"
		overlayTitle.TextColor3 = C.Orange
		overlayText.Text = "Volviendo a flote..."
	else
		overlay.Visible = false
	end
end

local ending: Frame? = nil
local veil: ScreenGui? = nil -- velo de niebla detrás de la tarjeta final

local function finale(show: boolean)
	if not show then
		if veil then
			veil:Destroy()
			veil = nil
		end
		if ending then
			ending:Destroy()
			ending = nil
			Input.setMenu("Final", false)
		end
	elseif not ending and player:GetAttribute("InVoyage") == true then
		if not veil then
			local cover = Kit.screen("Velo", 5, true)
			local fog = make("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(196, 206, 216),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Parent = cover,
			})
			Kit.tween(fog, 5, { BackgroundTransparency = 0.25 })
			veil = cover
		end
		task.delay(3.5, function()
			local state = ReplicatedStorage:FindFirstChild("State")
			if ending or not state or state:GetAttribute("Phase") ~= "End" then
				return
			end
			local card = Kit.panel({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(640, 330),
				Parent = screen,
			})
			ending = card
			local fit = Kit.scaled(card)
			local rows: { { any } } = {
				{ "CONTINUARÁ...", 64, C.White, 34, 80, Kit.NumberFont },
				{ "Más allá de la niebla no hay mapas.", 22, C.White, 126, 60 },
				{
					"El Tragamares sigue ahí abajo, con la luz del faro en la panza.",
					20,
					C.Muted,
					190,
					50,
					Kit.BodyFont,
				},
			}
			for _, row in rows do
				label({
					Position = UDim2.fromOffset(30, row[4]),
					Size = UDim2.new(1, -60, 0, row[5]),
					Text = row[1],
					TextSize = row[2],
					TextColor3 = row[3],
					FontFace = row[6] or Kit.Font,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Center,
					Outline = 2,
					Parent = card,
				})
			end
			local back = Kit.button({
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -22),
				Size = UDim2.fromOffset(280, 54),
				Text = "Volver al puerto",
				Parent = card,
			}, function()
				Net.event("VoyageAction"):FireServer("Leave")
			end)
			local goal = Kit.baseScale(fit)
			fit.Scale = goal * 0.3
			Kit.tween(fit, 0.5, { Scale = goal }, Enum.EasingStyle.Back)
			Input.setMenu("Final", true)
			Kit.focus(back)
			Audio.play("Fiesta")
		end)
	end
end

function Notices.show(text: string, style: string?)
	toast(text, style or "Info")
end

function Notices.start()
	screen = Kit.screen("Avisos", 20)
	build()
	buildOverlay()
	Net.event("Notice").OnClientEvent:Connect(function(text: string, style: string, subtitle: string?)
		if style == "Title" then
			title(text, subtitle)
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
	RunService.RenderStepped:Connect(function()
		stepOverlay(state)
		toasts.Position = UDim2.new(0.5, 0, 0, Hud.topEdge())
	end)
	local function phase()
		finale(state:GetAttribute("Phase") == "End")
	end
	state:GetAttributeChangedSignal("Phase"):Connect(phase)
	player:GetAttributeChangedSignal("InVoyage"):Connect(function()
		if player:GetAttribute("InVoyage") ~= true then
			finale(false)
		end
	end)
end

return Notices
