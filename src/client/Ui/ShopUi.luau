--!strict
-- Tiendas de la ciudad. Solo pide cosas: precios, monedas y distancias los comprueba el servidor.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.Net)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Input = require(script.Parent.Parent.Controllers.Input)
local ItemIcon = require(script.Parent.ItemIcon)
local Kit = require(script.Parent.Kit)
local Portrait = require(script.Parent.Portrait)
local WeaponIcon = require(script.Parent.WeaponIcon)

type Item = ShopConfig.Item

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local ShopUi = {}

local WIDTH = 780
local HEADER = 76
local FACE = 60 -- el retrato de quien atiende

type Card = { Item: Item, Refresh: () -> () }

local screen: ScreenGui
local panel: Frame
local fit: UIScale
local goalScale = 1
local header: Frame
local plate: Frame
local face: ViewportFrame
local titleText: TextLabel
local greeting: TextLabel
local coinText: TextLabel
local list: ScrollingFrame
local welcome = "" -- lo que dice quien atiende cuando no contesta a una compra
local resultToken = 0
local cards: { Card } = {}
local current: string? = nil
local openedAt: Vector3? = nil
local shared: Instance

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root then root.Position else nil
end

local function boatNumber(name: string): number
	local _, boat = SimWorld.getBoat()
	local value = boat and boat:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- Para quien es dueño del juego, todo es gratis.
local function free(): boolean
	return player:GetAttribute("Owner") == true
end

-- Qué puerto es (1, 2 o 3).
local function port(): number
	return (shared.Parent :: Instance):GetAttribute("Checkpoint") :: number? or 0
end

-- ¿Se enseña hoy? Las armas, desde el puerto que les toca; la munición, solo de las armas que se llevan.
local function onSale(item: Item): boolean
	if item.Kind == "Weapon" then
		return (item.Checkpoint or 0) <= port()
	elseif item.Kind == "Ammo" then
		return player:GetAttribute("FreeAmmo") ~= true and Input.owns(WeaponConfig.Weapons[item.Weapon :: string].Slot)
	end
	return true
end

local function buy(item: Item, amount: number?)
	Audio.play("Click")
	Net.event("ShopBuy"):FireServer(item.Id, amount)
end

local function description(item: Item): string
	if item.Weapon and item.Kind == "Weapon" then
		local def = WeaponConfig.Weapons[item.Weapon]
		return `{def.Tagline}\n<font color="#FFCB48">{def.Alt.Name}:</font> {def.Alt.Text}`
	end
	return item.Text
end

local function card(item: Item, order: number): Card
	local tall = if item.Shared then 128 else 104
	local frame = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, tall),
		BackgroundColor3 = C.InkSoft,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Parent = list,
	}, { Kit.corner(8) })
	local badge = make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(104, 84),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Parent = frame,
	}, { Kit.corner(7) })
	if item.Weapon then
		WeaponIcon.create(item.Weapon, { Size = UDim2.fromScale(1, 1), Parent = badge })
	end
	if item.Kind ~= "Weapon" then
		-- La munición, pequeña y en la esquina del arma a la que le va.
		local corner = item.Weapon ~= nil
		ItemIcon.create(item.Icon, {
			AnchorPoint = if corner then Vector2.new(1, 1) else Vector2.new(0.5, 0.5),
			Position = if corner then UDim2.new(1, -2, 1, -2) else UDim2.fromScale(0.5, 0.5),
			Size = if corner then UDim2.fromOffset(46, 46) else UDim2.fromScale(0.94, 0.94),
			ZIndex = 3,
			Parent = badge,
		})
	end
	local name = label({
		Position = UDim2.fromOffset(126, 8),
		Size = UDim2.new(1, -310, 0, 26),
		TextSize = 19,
		Text = item.Name,
		Parent = frame,
	})
	label({
		Position = UDim2.fromOffset(126, 36),
		Size = UDim2.new(1, -316, 0, 62),
		TextSize = 17,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = description(item),
		Parent = frame,
	})

	if not item.Shared then
		local button = Kit.button({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -14, 0.5, 0),
			Size = UDim2.fromOffset(160, 62),
			TextSize = 22,
			Parent = frame,
		}, function()
			buy(item)
		end)
		return {
			Item = item,
			Refresh = function()
				local coins = player:GetAttribute("Coins") :: number? or 0
				local owned = item.Kind == "Weapon" and Input.owns(WeaponConfig.Weapons[item.Weapon :: string].Slot)
				local worn = item.Kind == "Vest" and (player:GetAttribute("Armor") :: number? or 0) >= (item.Armor or 0)
				if owned or worn then
					button.Text = if owned then "Ya la tienes" else "Puesto"
					button.BackgroundColor3 = C.Line
				elseif free() then
					button.Text = "GRATIS"
					button.BackgroundColor3 = C.Green
				else
					button.Text = `{Kit.CoinGlyph} {item.Price}`
					button.BackgroundColor3 = if coins >= item.Price then C.Green else C.Line
				end
			end,
		}
	end

	-- Compra de la tripulación: barra de aportes.
	local bar = Kit.bar({
		Position = UDim2.fromOffset(126, 98),
		Size = UDim2.new(1, -316, 0, 20),
		Parent = frame,
	}, C.Yellow, 14)
	local price = 0
	local row = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(160, 104),
		BackgroundTransparency = 1,
		Parent = frame,
	})
	local all = Kit.button({
		Size = UDim2.fromOffset(160, 54),
		Text = "Pagar",
		Parent = row,
	}, function()
		buy(item, 1e6)
	end)
	local some = Kit.button({
		Position = UDim2.fromOffset(0, 60),
		Size = UDim2.fromOffset(160, 44),
		Text = "Aportar 50",
		TextSize = 16,
		BackgroundColor3 = C.Blue,
		Parent = row,
	}, function()
		buy(item, 50)
	end)
	return {
		Item = item,
		Refresh = function()
			local coins = player:GetAttribute("Coins") :: number? or 0
			local level = if item.Upgrade then boatNumber(item.Upgrade) else 0
			local top = if item.Prices then #item.Prices else 0
			local maxed = item.Prices ~= nil and level >= top
			local crew = (shared.Parent :: Instance):GetAttribute("PriceCrew") :: number? or 1
			price = ShopConfig.sharedPrice(item, level, crew) or 0
			local paid = shared:GetAttribute(item.Id) :: number? or 0
			name.Text = if top > 1
				then `{item.Name}  <font color="#BCC0C8" size="16">{level}/{top}</font>`
				else item.Name
			row.Visible = not maxed
			if maxed then
				bar.Set(1, "¡Instalado!")
			else
				bar.Set(paid / math.max(price, 1), `{paid} / {price}`)
				local missing = if free() then 0 else price - paid
				all.Text = if free() then "GRATIS" elseif coins >= missing then `Pagar {missing}` else `Aportar {coins}`
				all.BackgroundColor3 = if coins >= missing then C.Green elseif coins > 0 then C.Orange else C.Line
				some.Visible = not free()
				some.BackgroundColor3 = if coins >= 50 then C.Blue else C.Line
			end
		end,
	}
end

local function refresh()
	coinText.Text = tostring(player:GetAttribute("Coins") or 0)
	for _, entry in cards do
		entry.Refresh()
	end
end

function ShopUi.close()
	if not current then
		return
	end
	current = nil
	Input.setMenu("Tienda", false)
	Kit.focus(nil)
	panel.Visible = false
	fit.Scale = goalScale
end

-- El panel mide lo que ocupan sus cosas. Con teclado o mando deja a la vista la vida, que está debajo; en pantallas
-- bajitas (teléfonos) se acorta, y la lista ya se desplaza.
local function fitHeight()
	local scale = Kit.baseScale(fit)
	local touch = Input.isTouch()
	local top, bottom = if touch then 6 else 60, if touch then 6 else 146
	local room = screen.AbsoluteSize.Y / scale - top - bottom
	local content = HEADER + 24
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			content += child.Size.Y.Offset + 9
		end
	end
	panel.Size = UDim2.fromOffset(WIDTH, math.min(content, math.clamp(room, 300, 590)))
	panel.Position = UDim2.new(0.5, 0, 0, (top + room / 2) * scale)
	local start = Kit.titleInset(screen, WIDTH, scale)
	plate.Position = UDim2.new(0, start, 0.5, 0)
	local inset = start + FACE + 14
	titleText.Position, greeting.Position = UDim2.fromOffset(inset, 6), UDim2.fromOffset(inset, 44)
	titleText.Size, greeting.Size = UDim2.new(1, -230 - inset, 0, 40), UDim2.new(1, -230 - inset, 0, 26)
end

local function open(shopId: string)
	local shop = ShopConfig.Shops[shopId]
	if not shop then
		return
	end
	ShopUi.close()
	current = shopId
	openedAt = rootPosition()
	titleText.Text = shop.Name
	header.BackgroundColor3 = shop.Color
	plate.BackgroundColor3 = shop.Color:Lerp(C.Ink, 0.45)
	Portrait.set(face, shop.Keeper)
	welcome = `«{shop.Greeting}»`
	greeting.Text, greeting.TextColor3 = welcome, C.White
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	cards = {}
	local later, last = 0, 0 -- armas que aún no se venden, y en qué puerto acaban
	local earlier: { Item } = {} -- armas de puertos anteriores: al final, detrás de lo nuevo y de la munición
	for _, item in shop.Items do
		if not onSale(item) then
			later += if item.Kind == "Weapon" then 1 else 0
			last = math.max(last, item.Checkpoint or 0)
		elseif item.Kind == "Weapon" and (item.Checkpoint or 0) < port() then
			table.insert(earlier, item)
		else
			table.insert(cards, card(item, #cards + 1))
		end
	end
	for _, item in earlier do
		table.insert(cards, card(item, #cards + 1))
	end
	if later > 0 then
		label({
			LayoutOrder = 999,
			Size = UDim2.new(1, -10, 0, 30),
			Text = `{if last > port() + 1 then "En los próximos puertos" else "En el próximo puerto"} hay {later} armas más`,
			TextSize = 16,
			TextColor3 = C.Muted,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = list,
		})
	end
	list.CanvasPosition = Vector2.zero
	fitHeight()
	refresh()
	panel.Visible = true
	goalScale = Kit.baseScale(fit)
	fit.Scale = goalScale * 0.4
	Kit.tween(fit, 0.3, { Scale = goalScale }, Enum.EasingStyle.Back)
	Input.setMenu("Tienda", true)
	local first = list:FindFirstChildWhichIsA("TextButton", true)
	Kit.focus(first)
	Audio.play("Objetivo", nil, 0.6, 1.3)
end

local function build()
	screen = Kit.menuScreen("Tienda", 32)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WIDTH, 590),
		BackgroundTransparency = 0.03,
		Visible = false,
		Parent = screen,
	})
	fit = Kit.scaled(panel, nil, nil, Vector2.new(WIDTH, 440))
	Kit.onResize(screen, fitHeight)
	header = make("Frame", {
		Size = UDim2.new(1, 0, 0, HEADER),
		BorderSizePixel = 0,
		Parent = panel,
	}, { Kit.corner(10) })
	plate, face = Portrait.create(FACE, { AnchorPoint = Vector2.new(0, 0.5), Parent = header })
	titleText = label({
		TextSize = 33,
		TextTruncate = Enum.TextTruncate.AtEnd,
		FontFace = Kit.NumberFont,
		Outline = 2,
		Parent = header,
	})
	greeting = label({
		TextSize = 18,
		TextTruncate = Enum.TextTruncate.AtEnd,
		FontFace = Kit.BodyFont,
		Outline = 1.5,
		Parent = header,
	})
	local purse: Frame = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -86, 0.5, 0),
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = header,
	}, {
		Kit.list(Enum.FillDirection.Horizontal, 8, nil, Enum.VerticalAlignment.Center),
		Kit.coin(24),
	})
	coinText = label({
		LayoutOrder = 1,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		TextSize = 32,
		FontFace = Kit.NumberFont,
		Outline = 2.4,
		Parent = purse,
	})
	Kit.close({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		Parent = header,
	}, function()
		Audio.play("Click")
		ShopUi.close()
	end)
	list = make("ScrollingFrame", {
		Position = UDim2.fromOffset(16, HEADER + 11),
		Size = UDim2.new(1, -26, 1, -HEADER - 20),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.Line,
		Parent = panel,
	}, { Kit.list(Enum.FillDirection.Vertical, 9) })
end

function ShopUi.start()
	build()
	shared = ReplicatedStorage:WaitForChild("State"):WaitForChild("Shared")
	Net.event("ShopOpen").OnClientEvent:Connect(open)
	Net.event("ShopResult").OnClientEvent:Connect(function(ok: boolean, text: string)
		resultToken += 1
		local mine = resultToken
		-- Contesta quien atiende, y a los tres segundos vuelve a su saludo.
		greeting.Text = `<b>{text}</b>`
		greeting.TextColor3 = if ok then Color3.fromRGB(186, 236, 150) else Color3.fromRGB(255, 196, 120)
		Audio.play(if ok then "Compra" else "Error")
		refresh()
		task.delay(3, function()
			if resultToken == mine then
				greeting.Text, greeting.TextColor3 = welcome, C.White
			end
		end)
	end)
	local slow = 0
	RunService.Heartbeat:Connect(function(dt)
		if not current then
			return
		end
		slow += dt
		if slow > 0.15 then
			slow = 0
			refresh()
			-- Si te alejas del mostrador, se cierra sola.
			local here = rootPosition()
			if not here or (openedAt and (here - openedAt).Magnitude > 16) then
				ShopUi.close()
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.X then
			ShopUi.close()
		end
	end)
end

return ShopUi
