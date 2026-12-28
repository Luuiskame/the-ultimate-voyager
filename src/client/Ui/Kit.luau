--!strict
-- Piezas de interfaz con el mismo estilo que las capturas de docs/referencias: oscuras y translúcidas, con
-- borde fino, letra blanca y pocos colores.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local upper = require(ReplicatedStorage.Shared.Upper)
local Icons = require(script.Parent.Icons)

local rgb = Color3.fromRGB
local Kit = {}

Kit.upper = upper

-- Paneles y botones que la flecha del objetivo no debe pisar, y por dónde los esquiva (Ui/AimUi).
Kit.Solid = {} :: { [GuiObject]: "Derecha" | "Izquierda" | "Encima" | "Debajo" }

-- Letreros y botones, números grandes, y textos de leer.
Kit.Font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
Kit.NumberFont = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
Kit.BodyFont = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)

Kit.Colors = {
	Ink = rgb(15, 16, 19),
	InkSoft = rgb(48, 50, 56),
	Line = rgb(104, 108, 118),
	White = rgb(255, 255, 255),
	Muted = rgb(188, 192, 200),
	Yellow = rgb(255, 203, 72),
	Orange = rgb(220, 126, 52),
	Red = rgb(212, 56, 50),
	Green = rgb(108, 176, 78),
	Teal = rgb(118, 176, 180),
	Blue = rgb(94, 138, 192),
	Pink = rgb(198, 126, 156),
	Purple = rgb(136, 114, 180),
}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

-- Crea una instancia con propiedades e hijos.
function Kit.make(class: string, props: { [string]: any }, children: { Instance }?): any
	local instance: any = Instance.new(class :: any)
	for name, value in props do
		if name ~= "Parent" then
			instance[name] = value
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local make = Kit.make

-- full = true: ocupa toda la pantalla, incluida la zona de la barra superior.
function Kit.screen(name: string, order: number, full: boolean?): ScreenGui
	return make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = if full then Enum.ScreenInsets.None else Enum.ScreenInsets.CoreUISafeInsets,
		Parent = playerGui,
	})
end

-- Pantalla para menús. Con el dedo aprovecha también la franja de la barra de arriba: en un teléfono
-- tumbado, cada píxel de alto cuenta.
function Kit.menuScreen(name: string, order: number): ScreenGui
	local screen = Kit.screen(name, order)
	local function fit()
		screen.ScreenInsets = if UserInputService.PreferredInput == Enum.PreferredInput.Touch
			then Enum.ScreenInsets.DeviceSafeInsets
			else Enum.ScreenInsets.CoreUISafeInsets
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
	fit()
	return screen
end

-- Escala automática: los paneles se diseñan para 1280x720 y se ajustan a cada pantalla.
-- Fit = lo que tiene que caber de un menú: con el dedo se hace tan grande como permita eso.
type Range = { Min: number, Max: number, Fit: Vector2?, Touch: number }
local scales: { [UIScale]: Range } = {}
local resized: { () -> () } = {}
local TOUCH_MIN = 0.72 -- en un teléfono, nada baja de aquí: las letras tienen que leerse

local function viewport(): Vector2
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1280, 720)
end

local function factor(): number
	local size = viewport()
	return math.min(size.X / 1280, size.Y / 720)
end

local function scaleOf(range: Range): number
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		return math.clamp(factor(), range.Min, range.Max)
	elseif range.Fit then
		local size = viewport()
		local fits = math.min((size.X - 20) / range.Fit.X, (size.Y - 16) / range.Fit.Y)
		return math.clamp(fits, 0.55, range.Max)
	end
	return math.clamp(factor(), math.max(range.Min, range.Touch), math.max(range.Max, range.Touch))
end

local function refresh()
	for scale, range in scales do
		scale.Scale = scaleOf(range)
	end
	for _, callback in resized do
		task.defer(callback)
	end
end

-- Avisa cuando cambia la pantalla. El marco y la cámara no cambian a la vez, y la escala sale de la cámara: hay
-- que escuchar a los dos o algo se queda colocado con la medida vieja.
function Kit.onResize(screen: ScreenGui, callback: () -> ())
	table.insert(resized, callback)
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(callback)
	end)
end

function Kit.scaled(object: GuiObject, minimum: number?, maximum: number?, fit: Vector2?): UIScale
	local scale = Instance.new("UIScale")
	scales[scale] = { Min = minimum or 0.62, Max = maximum or 1.35, Fit = fit, Touch = TOUCH_MIN }
	scale.Scale = scaleOf(scales[scale])
	scale.Parent = object
	scale.Destroying:Once(function()
		scales[scale] = nil
	end)
	return scale
end

-- Para lo que se toca mientras se juega: con el dedo, esa escala no baja de `minimum`.
function Kit.touchable(scale: UIScale, minimum: number): UIScale
	scales[scale].Touch = minimum
	scale.Scale = scaleOf(scales[scale])
	return scale
end

-- Escala de esta pantalla, acotada (para lo que se anima a mano).
function Kit.fit(minimum: number, maximum: number): number
	return math.clamp(factor(), minimum, maximum)
end

-- Dónde empieza el título de un menú centrado de `width`. Con el dedo los menús llegan hasta arriba, y ahí a la
-- izquierda Roblox pone sus botones: el título va después de ellos.
local ROBLOX_BUTTONS = 122

function Kit.titleInset(screen: ScreenGui, width: number, scale: number): number
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
		return 24
	end
	local left = (screen.AbsoluteSize.X - width * scale) / 2
	return math.max(24, (ROBLOX_BUTTONS - left) / scale)
end

-- Unidad con la que se colocan los controles táctiles: el lado del botón de salto de Roblox, o algo
-- menos en teléfonos muy bajitos, donde la fila de armas los taparía.
function Kit.touchUnit(): number
	local size = viewport()
	local short = math.min(size.X, size.Y)
	return if short <= 360 then 57 elseif short <= 500 then 70 else 110
end

-- La escala que le toca a un panel ahora mismo (para animarlo sin que se vaya quedando grande).
function Kit.baseScale(scale: UIScale): number
	local range = scales[scale]
	return if range then scaleOf(range) else 1
end

local function watchCamera()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
	end
end
watchCamera()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	watchCamera()
	refresh()
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)

function Kit.corner(radius: number): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Kit.stroke(color: Color3, thickness: number, transparency: number?): UIStroke
	return make("UIStroke", {
		Color = color,
		Thickness = thickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Kit.outline(thickness: number?, color: Color3?): UIStroke
	return make("UIStroke", {
		Color = color or Kit.Colors.Ink,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
	})
end

function Kit.padding(x: number, y: number): UIPadding
	return make("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	})
end

function Kit.list(
	direction: Enum.FillDirection,
	gap: number,
	horizontal: Enum.HorizontalAlignment?,
	vertical: Enum.VerticalAlignment?
): UIListLayout
	return make("UIListLayout", {
		FillDirection = direction,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = horizontal or Enum.HorizontalAlignment.Left,
		VerticalAlignment = vertical or Enum.VerticalAlignment.Top,
	})
end

function Kit.panel(props: { [string]: any }, children: { Instance }?): Frame
	local final: { [string]: any } = {
		BackgroundColor3 = Kit.Colors.Ink,
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
	}
	for name, value in props do
		final[name] = value
	end
	local frame = make("Frame", final, children)
	if not frame:FindFirstChildOfClass("UICorner") then
		Kit.corner(10).Parent = frame
	end
	Kit.stroke(Kit.Colors.Line, 1.5, 0.4).Parent = frame
	return frame
end

-- Franja oscura que se desvanece: fondo de avisos y letreros sueltos. `left` = nace en el borde izquierdo.
function Kit.strip(props: { [string]: any }, children: { Instance }?, left: boolean?): Frame
	local final: { [string]: any } = {
		BackgroundColor3 = Kit.Colors.Ink,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	}
	for name, value in props do
		final[name] = value
	end
	local frame = make("Frame", final, children)
	local key = NumberSequenceKeypoint.new
	make("UIGradient", {
		Transparency = NumberSequence.new(
			if left
				then { key(0, 0.3), key(0.5, 0.42), key(1, 1) }
				else { key(0, 1), key(0.22, 0.34), key(0.78, 0.34), key(1, 1) }
		),
		Parent = frame,
	})
	return frame
end

function Kit.label(props: { [string]: any }): TextLabel
	local final: { [string]: any } = {
		BackgroundTransparency = 1,
		FontFace = Kit.Font,
		TextColor3 = Kit.Colors.White,
		TextSize = 20,
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for name, value in props do
		if name ~= "Outline" then
			final[name] = value
		end
	end
	local label = make("TextLabel", final)
	if props.Outline then
		Kit.outline(props.Outline).Parent = label
	end
	return label
end

function Kit.tween(
	object: Instance,
	duration: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	local tween = TweenService:Create(object, info, goal)
	tween:Play()
	return tween
end

-- Moneda dibujada con piezas. El emoji de la bolsa a veces pierde alguna de sus capas al dibujarse;
-- esto no. Dentro de un texto se usa Kit.CoinGlyph.
Kit.CoinGlyph = '<font color="#FFCB48">●</font>'

function Kit.coin(size: number, props: { [string]: any }?): Frame
	local final: { [string]: any } = {
		Name = "Moneda",
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Kit.Colors.Yellow,
		BorderSizePixel = 0,
	}
	for name, value in props or {} do
		final[name] = value
	end
	local round = UDim.new(0.5, 0)
	return make("Frame", final, {
		make("UICorner", { CornerRadius = round }),
		Kit.stroke(Kit.Colors.Ink, size / 11),
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.56, 0.56),
			BackgroundColor3 = rgb(255, 238, 160),
			BorderSizePixel = 0,
		}, { make("UICorner", { CornerRadius = round }), Kit.stroke(rgb(226, 160, 40), size / 14) }),
	})
end

-- Botón de los paneles: plano, con borde fino. Se hunde al pulsarlo.
function Kit.button(props: { [string]: any }, onClick: () -> ()): TextButton
	local color: Color3 = props.BackgroundColor3 or Kit.Colors.Green
	local final: { [string]: any } = {
		AutoButtonColor = false,
		BorderSizePixel = 0,
		FontFace = Kit.Font,
		TextColor3 = Kit.Colors.White,
		TextSize = 20,
		RichText = true,
		BackgroundColor3 = color,
	}
	for name, value in props do
		final[name] = value
	end
	local button: TextButton = make("TextButton", final)
	Kit.corner(7).Parent = button
	Kit.stroke(Kit.Colors.White, 1.5, 0.62).Parent = button
	Kit.outline(1.4, rgb(0, 0, 0)).Parent = button
	local scale = Instance.new("UIScale")
	scale.Parent = button
	button.MouseEnter:Connect(function()
		Kit.tween(scale, 0.12, { Scale = 1.05 })
	end)
	button.MouseLeave:Connect(function()
		Kit.tween(scale, 0.12, { Scale = 1 })
	end)
	button.SelectionGained:Connect(function()
		Kit.tween(scale, 0.12, { Scale = 1.06 })
	end)
	button.SelectionLost:Connect(function()
		Kit.tween(scale, 0.12, { Scale = 1 })
	end)
	button.Activated:Connect(function()
		scale.Scale = 0.92
		Kit.tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		onClick()
	end)
	return button
end

-- Tecla de teclado: clara, con la letra oscura. `Icons.MouseRight` se pide con el texto "RATÓN".
local MOUSE = "RATÓN"

local function keycap(parent: Instance): (string) -> ()
	local cap: Frame = make("Frame", {
		Name = "Tecla",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.88, 0.1),
		BackgroundColor3 = rgb(236, 237, 240),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
		Parent = parent,
	}, { Kit.corner(4), Kit.stroke(rgb(148, 151, 158), 1.5) })
	local letter = Kit.label({
		Size = UDim2.fromScale(1, 1),
		TextSize = 14,
		TextColor3 = rgb(58, 60, 66),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = cap,
	})
	local mouse = Icons.create("MouseRight", 18, { Visible = false, Parent = cap })
	Icons.tint(mouse, rgb(58, 60, 66))
	return function(text: string)
		if letter.Text == text and cap.Visible == (text ~= "") then
			return
		end
		letter.Text = text
		letter.Visible = text ~= MOUSE
		mouse.Visible = text == MOUSE
		cap.Visible = text ~= ""
		local long = if text == MOUSE then 1 else utf8.len(text) or #text
		cap.Size = UDim2.fromOffset(if long < 2 then 24 else 12 + long * 9, 24)
	end
end

export type RoundLook = { Name: string, Icon: string, Size: number, Key: string?, Ring: number? }
export type Round = {
	Button: TextButton,
	Icon: Frame,
	Name: TextLabel,
	Count: TextLabel,
	Scale: UIScale,
	Key: (text: string) -> (),
	Ring: (ratio: number) -> (),
}

-- Botón redondo: oscuro y translúcido, con borde fino, icono blanco, nombre debajo y la tecla en una esquina.
-- Con `Ring` lleva además un aro blanco grueso que se vacía al usarlo y se va llenando; el número dice en
-- cuántas cargas se divide.
function Kit.round(look: RoundLook, props: { [string]: any }, onClick: (() -> ())?): Round
	local size = look.Size
	local final: { [string]: any } = {
		Name = look.Name,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Kit.Colors.Ink,
		BackgroundTransparency = 0.36,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
	}
	for name, value in props do
		final[name] = value
	end
	local circle = UDim.new(0.5, 0)
	local button: TextButton = make("TextButton", final, {
		make("UICorner", { CornerRadius = circle }),
		Kit.stroke(if look.Ring then Kit.Colors.Ink else Kit.Colors.White, 1.5, if look.Ring then 0.3 else 0.5),
	})
	local scale: UIScale = make("UIScale", { Parent = button })
	local icon = Icons.create(look.Icon, math.round(size * 0.61), {
		Position = UDim2.fromScale(0.5, 0.48),
		Parent = button,
	})
	local ring = function(_: number) end
	if look.Ring then
		local thick = size * 0.05
		local inset = thick + 1
		-- Un Path2D no escala los píxeles de sus puntos: van en proporción al botón.
		local reach = 0.5 - inset / size
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -inset * 2 - thick, 1, -inset * 2 - thick),
			BackgroundTransparency = 1,
			Parent = button,
		}, { make("UICorner", { CornerRadius = circle }), Kit.stroke(Kit.Colors.Muted, thick, 0.66) })
		local arc = Instance.new("Path2D")
		arc.Color3 = rgb(240, 242, 245)
		arc.Thickness = thick
		arc.Parent = button
		-- Cortes entre cargas
		for index = 1, if look.Ring > 1 then look.Ring else 0 do
			local angle = index / look.Ring * math.pi * 2 - math.pi / 2
			make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(
					0.5 + math.cos(angle) * 0.5,
					-math.cos(angle) * inset,
					0.5 + math.sin(angle) * 0.5,
					-math.sin(angle) * inset
				),
				Size = UDim2.fromOffset(thick, thick * 1.7),
				Rotation = math.deg(angle) + 90,
				BackgroundColor3 = Kit.Colors.Ink,
				BorderSizePixel = 0,
				ZIndex = 3,
				Parent = button,
			})
		end
		local shown = -1
		ring = function(ratio: number)
			ratio = math.clamp(ratio, 0, 1)
			if math.abs(ratio - shown) < 0.004 and (ratio < 1 or shown == 1) then
				return
			end
			shown = ratio
			arc.Visible = ratio > 0.01
			local steps = math.max(2, math.ceil(40 * ratio))
			local points = table.create(steps + 1)
			for index = 0, steps do
				local angle = ratio * index / steps * math.pi * 2 - math.pi / 2
				points[index + 1] = Path2DControlPoint.new(
					UDim2.fromScale(0.5 + math.cos(angle) * reach, 0.5 + math.sin(angle) * reach)
				)
			end
			arc:SetControlPoints(points)
		end
		ring(1)
	end
	local name = Kit.label({
		Name = "Nombre",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.fromOffset(size + 36, 36),
		Text = Kit.upper(look.Name),
		TextSize = math.clamp(math.round(size * 0.2), 13, 16),
		LineHeight = 0.9,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 4,
		Outline = 2,
		Parent = button,
	})
	local count = Kit.label({
		Name = "Cuantos",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.98, 0.5),
		Size = UDim2.fromOffset(40, 24),
		Text = "",
		FontFace = Kit.NumberFont,
		TextSize = 21,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 4,
		Outline = 2,
		Parent = button,
	})
	local key = keycap(button)
	key(look.Key or "")
	if onClick then
		button.Activated:Connect(function()
			scale.Scale = 0.92
			Kit.tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			onClick()
		end)
	end
	return { Button = button, Icon = icon, Name = name, Count = count, Scale = scale, Key = key, Ring = ring }
end

-- La X de cerrar de los paneles.
function Kit.close(props: { [string]: any }, onClick: () -> ()): TextButton
	local cross = Kit.round({ Name = "Cerrar", Icon = "Close", Size = 40 }, props, onClick)
	cross.Name.Visible = false
	cross.Icon.Position = UDim2.fromScale(0.5, 0.5)
	cross.Button.Selectable = true
	-- El dedo tiene más sitio del que se ve.
	local reach: TextButton = make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.6, 1.6),
		BackgroundTransparency = 1,
		Text = "",
		Selectable = false,
		ZIndex = 6,
		Parent = cross.Button,
	})
	reach.Activated:Connect(function()
		onClick()
	end)
	return cross.Button
end

export type Bar =
	{ Frame: Frame, Fill: Frame, Ghost: Frame, Text: TextLabel, Set: (ratio: number, text: string?) -> () }

-- Barra recta con "fantasma": lo que acabas de perder se queda un instante en blanco.
function Kit.bar(props: { [string]: any }, color: Color3, textSize: number?): Bar
	local final: { [string]: any } = {
		BackgroundColor3 = rgb(70, 72, 78),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
	}
	for name, value in props do
		final[name] = value
	end
	local radius = 2
	local frame: Frame = make("Frame", final, { Kit.corner(radius), Kit.stroke(rgb(0, 0, 0), 2) })
	local ghost: Frame = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Kit.Colors.White,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Parent = frame,
	}, { Kit.corner(radius) })
	local fill: Frame = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = frame,
	}, {
		Kit.corner(radius),
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(rgb(255, 255, 255), rgb(206, 206, 206)),
		}),
	})
	local text = Kit.label({
		Size = UDim2.fromScale(1, 1),
		FontFace = Kit.NumberFont,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = textSize or 16,
		ZIndex = 3,
		Text = "",
		Outline = 2,
		Parent = frame,
	})
	local shown = 1
	local bar: Bar
	bar = {
		Frame = frame,
		Fill = fill,
		Ghost = ghost,
		Text = text,
		Set = function(ratio: number, value: string?)
			ratio = math.clamp(ratio, 0, 1)
			if value then
				text.Text = value
			end
			if math.abs(ratio - shown) < 0.0005 then
				return
			end
			fill.Size = UDim2.fromScale(ratio, 1)
			fill.Visible = ratio > 0.002
			if ratio < shown then
				Kit.tween(
					ghost,
					0.5,
					{ Size = UDim2.fromScale(ratio, 1) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			else
				ghost.Size = UDim2.fromScale(ratio, 1)
			end
			shown = ratio
		end,
	}
	return bar
end

-- La cara de alguien, redonda si `image` lo es. Tarda un poco la primera vez.
local photos: { [number]: string } = {}

function Kit.photo(userId: number, image: ImageLabel)
	if photos[userId] then
		image.Image = photos[userId]
		return
	end
	task.spawn(function()
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok then
			photos[userId] = url
			image.Image = url
		end
	end)
end

-- Con mando: deja seleccionado este botón.
function Kit.focus(object: GuiObject?)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = object
	elseif object == nil then
		GuiService.SelectedObject = nil
	end
end

return Kit
