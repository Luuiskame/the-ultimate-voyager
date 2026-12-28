--!strict
-- Las fichas de la tienda del lobby: qué hace cada arma, en grande, debajo de ella. El mapa solo pone la pieza
-- (etiqueta "Ficha", World/LobbyMap); los números salen de WeaponConfig, y el precio, de Ui/LobbyShopUi.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Kit = require(script.Parent.Parent.Ui.Kit)
local LobbyShopUi = require(script.Parent.Parent.Ui.LobbyShopUi)

local TAG = "Ficha"
local SCALE = 36 -- píxeles por stud
local WIDTH, HEIGHT = 14, 8.6 -- la ficha, en sus propias medidas: las pequeñas son la misma, encogida
local rgb = Color3.fromRGB
local BACK, HEAD, EMPTY, RULE = rgb(27, 32, 41), rgb(43, 51, 64), rgb(57, 65, 79), rgb(70, 80, 98)
local GREY, SAND, GOLD, WHITE = rgb(185, 194, 208), rgb(201, 208, 219), rgb(240, 200, 104), rgb(255, 255, 255)
local FIRE, STEEL = rgb(224, 128, 58), rgb(63, 166, 160)
local GREEN, OWNED = rgb(76, 154, 82), rgb(84, 92, 108)
-- Lo que llena las diez casillas de cada barra. Se llenan con la raíz: así se distinguen también las armas flojas.
local MOST = { Damage = 130, Rate = 14, Range = 420 }

local make = Kit.make
type Price = { Label: TextLabel, Button: Frame }
local prices: { [string]: { [Instance]: Price } } = {}
local texts: { [string]: { Text: string, Owned: boolean } } = {}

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

local function comma(value: number): string
	return (string.gsub(string.format("%.1f", value), "%.", ","))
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
	local gun = def.Class == "Fuego"
	local tone = if gun then FIRE else STEEL
	box(gui, WIDTH / 2, HEIGHT / 2, WIDTH, HEIGHT, BACK, 0.4)
	box(gui, WIDTH / 2, 1.15, WIDTH - 0.5, 1.9, HEAD, 0.3)
	box(gui, 0.55, 1.15, 0.42, 1.5, tone, 0.12)
	write(gui, def.Name, 1.05, 1.15, WIDTH - 6.2, 1.4, {})
	box(gui, WIDTH - 2.55, 1.15, 4.2, 1.1, tone, 0.5)
	write(gui, if gun then "FUEGO" else "CUERPO", WIDTH - 4.4, 1.15, 3.7, 0.8, {
		TextColor3 = BACK,
		TextXAlignment = Enum.TextXAlignment.Center,
	})

	local damage, rate, range = numbers(def)
	for index, row in
		{
			{ Name = "DAÑO", Value = damage, Most = MOST.Damage, Text = string.format("%.0f", damage) },
			{ Name = "RITMO", Value = rate, Most = MOST.Rate, Text = comma(rate) .. "/s" },
			{ Name = "ALCANCE", Value = range, Most = MOST.Range, Text = string.format("%.0f", range) },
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

local function refresh(id: string)
	local now = texts[id]
	for _, price in prices[id] or {} do
		price.Label.Text = if now then now.Text else ""
		price.Button.BackgroundColor3 = if now and now.Owned then OWNED else GREEN
	end
end

local function show(mark: Instance)
	local id = mark:GetAttribute("Weapon")
	local def = if type(id) == "string" then WeaponConfig.Weapons[id] else nil
	if not mark:IsA("BasePart") or not def or mark:FindFirstChild(TAG) then
		return
	end
	local gui = make("SurfaceGui", {
		Name = TAG,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.FixedSize,
		CanvasSize = Vector2.new(WIDTH * SCALE, HEIGHT * SCALE),
		LightInfluence = 0.2,
		MaxDistance = 130, -- dentro de la tienda y poco más
	})
	prices[id :: string] = prices[id :: string] or {}
	prices[id :: string][mark] = paint(gui, def)
	gui.Parent = mark
	refresh(id :: string)
end

function ShopView.start()
	for _, mark in CollectionService:GetTagged(TAG) do
		show(mark)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(show)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(mark)
		for _, list in prices do
			list[mark] = nil
		end
	end)
	LobbyShopUi.watch(function(weapon, text, owned)
		texts[weapon] = { Text = text, Owned = owned }
		refresh(weapon)
	end)
end

return ShopView
