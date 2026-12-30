--!strict
-- Las fichas de la tienda del lobby: qué hace cada arma, en grande, debajo de ella; y los maniquíes, con las
-- auras de pago. El mapa solo pone la pieza (etiquetas "Ficha" y "Maniqui", World/LobbyMap); los números salen de WeaponConfig,
-- y el precio, de Ui/LobbyShopUi.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Kit = require(script.Parent.Parent.Ui.Kit)
local LobbyShopUi = require(script.Parent.Parent.Ui.LobbyShopUi)
local AuraView = require(script.Parent.AuraView)

local TAG, DUMMY = "Ficha", "Maniqui"
local SCALE = 36 -- píxeles por stud
local WIDTH, HEIGHT = 14, 8.6 -- la ficha, en sus propias medidas: las pequeñas son la misma, encogida
local PLATE_W, PLATE_H = 14, 14 * 2.1 / 8.6 -- el cartel de un aura o de una skin
local rgb = Color3.fromRGB
local BACK, HEAD, EMPTY, RULE = rgb(27, 32, 41), rgb(43, 51, 64), rgb(57, 65, 79), rgb(70, 80, 98)
local GREY, SAND, GOLD, WHITE = rgb(185, 194, 208), rgb(201, 208, 219), rgb(240, 200, 104), rgb(255, 255, 255)
local FIRE, STEEL = rgb(224, 128, 58), rgb(63, 166, 160)
local GREEN, OFF = rgb(76, 154, 82), rgb(84, 92, 108)
-- Lo que llena las diez casillas de cada barra. Se llenan con la raíz: así se distinguen también las armas flojas.
local MOST = { Damage = 250, Rate = 14, Range = 420 }

local make = Kit.make
type Price = { Label: TextLabel, Button: Frame }
local prices: { [string]: { [Instance]: Price } } = {}
local texts: { [string]: { Text: string, Off: boolean } } = {}

local ShopView = {}

-- `x` e `y` son el centro, en studs desde la esquina de arriba a la izquierda.
local function box(gui: Instance, x: number, y: number, w: number, h: number, color: Color3, round: number?): Frame
	return make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x * SCALE, y * SCALE),
		Size = UDim2.fromOffset(w * SCALE, h * SCALE),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = gui,
	}, if round then { Kit.corner(round * SCALE) } else nil) :: Frame
end

-- `x` = por dónde empieza (o acaba, a la derecha); `y`, su centro; `size`, el alto de la letra.
local function write(
	gui: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	size: number,
	props: { [string]: any }
)
	local final: { [string]: any } = {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(x * SCALE, y * SCALE),
		Size = UDim2.fromOffset(w * SCALE, size * SCALE),
		BackgroundTransparency = 1,
		FontFace = Kit.Font,
		Text = text,
		TextColor3 = WHITE,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
		Parent = gui,
	}
	for name, value in props do
		final[name] = value
	end
	return make("TextLabel", final) :: TextLabel
end

-- Lo que pega de una vez, cuántas veces por segundo y hasta dónde llega.
local function numbers(def: WeaponConfig.WeaponDef): (number, number, number)
	if #def.Combo == 0 then
		return def.Damage * def.Pellets, 1 / def.FireDelay, def.Range
	end
	local damage, delay = 0, 0
	for _, step in def.Combo do
		damage += step.Damage
		delay += step.Delay
	end
	return damage / #def.Combo, #def.Combo / delay, def.Range
end

local function paint(gui: Instance, def: WeaponConfig.WeaponDef): Price
	local gun = def.Class == "Ranged"
	local tone = if gun then FIRE else STEEL
	box(gui, WIDTH / 2, HEIGHT / 2, WIDTH, HEIGHT, BACK, 0.4)
	box(gui, WIDTH / 2, 1.15, WIDTH - 0.5, 1.9, HEAD, 0.3)
	box(gui, 0.55, 1.15, 0.42, 1.5, tone, 0.12)
	write(gui, def.Name, 1.05, 1.15, WIDTH - 6.2, 1.4, {})
	box(gui, WIDTH - 2.55, 1.15, 4.2, 1.1, tone, 0.5)
	write(gui, if gun then "RANGED" else "MELEE", WIDTH - 4.4, 1.15, 3.7, 0.8, {
		TextColor3 = BACK,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local damage, rate, range = numbers(def)
	for index, row in
		{
			{ Name = "DAMAGE", Value = damage, Most = MOST.Damage, Text = string.format("%.0f", damage) },
			{ Name = "RATE", Value = rate, Most = MOST.Rate, Text = string.format("%.1f/s", rate) },
			{ Name = "RANGE", Value = range, Most = MOST.Range, Text = string.format("%.0f", range) },
		}
	do
		local y = 2.85 + (index - 1) * 1.08
		write(gui, row.Name, 0.75, y, 3.5, 0.8, { TextColor3 = GREY })
		local filled = math.clamp(math.round(math.sqrt(row.Value / row.Most) * 10), 1, 10)
		for cell = 1, 10 do
			box(gui, 4.1 + cell * 0.63, y, 0.52, 0.7, if cell <= filled then tone else EMPTY)
		end
		write(gui, row.Text, WIDTH - 2.95, y, 2.3, 0.88, { TextXAlignment = Enum.TextXAlignment.Right })
	end

	box(gui, WIDTH / 2, 5.66, WIDTH - 1.3, 0.06, RULE)
	write(gui, def.Alt.Name, 0.75, 6.25, 8.2, 0.9, { TextColor3 = GOLD })
	write(gui, def.Alt.Text, 0.75, 7.55, 8.2, 1.5, {
		FontFace = Kit.BodyFont,
		TextColor3 = SAND,
		TextScaled = false,
		TextSize = 0.68 * SCALE,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local button = box(gui, WIDTH - 2.55, HEIGHT - 1.35, 4.2, 1.7, GREEN, 0.4)
	local label = write(gui, "", WIDTH - 4.45, HEIGHT - 1.35, 3.8, 1.1, { TextXAlignment = Enum.TextXAlignment.Center })
	return { Label = label, Button = button }
end

-- El cartel de un aura o de una skin: cómo se llama y cuánto vale.
local function plate(gui: Instance, item: CosmeticConfig.Cosmetic): Price
	local middle = PLATE_H / 2
	box(gui, PLATE_W / 2, middle, PLATE_W, PLATE_H, BACK, 0.4)
	box(gui, 0.6, middle, 0.42, PLATE_H - 0.9, GOLD, 0.12)
	write(gui, item.Name, 1.15, middle - 0.45, PLATE_W - 6.2, 1.45, {})
	local kind = if item.Weapon then Kit.upper(`{WeaponConfig.Weapons[item.Weapon].Name} skin`) else "AURA"
	write(gui, kind, 1.15, middle + 0.8, PLATE_W - 6.2, 0.8, { TextColor3 = GREY })
	local button = box(gui, PLATE_W - 2.75, middle, 4.4, 1.9, GREEN, 0.4)
	local label = write(gui, "", PLATE_W - 4.75, middle, 4, 1.15, { TextXAlignment = Enum.TextXAlignment.Center })
	return { Label = label, Button = button }
end

local function refresh(id: string)
	local now = texts[id]
	for _, price in prices[id] or {} do
		price.Label.Text = if now then now.Text else ""
		price.Button.BackgroundColor3 = if now and now.Off then OFF else GREEN
	end
end

local function show(mark: Instance)
	local id = mark:GetAttribute("Weapon")
	if type(id) ~= "string" or not mark:IsA("BasePart") or mark:FindFirstChild(TAG) then
		return
	end
	local item = CosmeticConfig.Items[id]
	local gui = make("SurfaceGui", {
		Name = TAG,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = if item
			then Vector2.new(PLATE_W * SCALE, PLATE_H * SCALE)
			else Vector2.new(WIDTH * SCALE, HEIGHT * SCALE),
		LightInfluence = 0.2,
		MaxDistance = mark:GetAttribute("Sight") or 130, -- dentro de la tienda y poco más
	})
	prices[id] = prices[id] or {}
	prices[id][mark] = if item then plate(gui, item) else paint(gui, WeaponConfig.Weapons[id])
	gui.Parent = mark
	refresh(id)
end

local function dress(mark: Instance)
	if mark:IsA("BasePart") then
		local feet = mark.CFrame * CFrame.new(0, -mark.Size.Y / 2, 0)
		AuraView.stand(
			feet,
			mark:GetAttribute("Aura") :: string,
			mark:GetAttribute("Scale") :: number,
			mark:GetAttribute("Sight") :: number?
		)
	end
end

function ShopView.start()
	for _, mark in CollectionService:GetTagged(TAG) do
		show(mark)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(show)
	for _, mark in CollectionService:GetTagged(DUMMY) do
		dress(mark)
	end
	CollectionService:GetInstanceAddedSignal(DUMMY):Connect(dress)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(mark)
		for _, list in prices do
			list[mark] = nil
		end
	end)
	LobbyShopUi.watch(function(id, text, off)
		texts[id] = { Text = text, Off = off }
		refresh(id)
	end)
end

return ShopView
