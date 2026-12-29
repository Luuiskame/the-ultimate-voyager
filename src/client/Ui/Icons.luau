--!strict
-- Iconos blancos propios para los botones. Se dibujan con trazos en una cuadrícula de 24 x 24: no hay
-- imágenes que subir ni que cargar. Para añadir uno, basta con otra entrada en DRAWINGS.
local rgb = Color3.fromRGB

type Shape = { Kind: "Line" | "Loop" | "Solid" | "Dot" | "Box", Width: number, Points: { number }, Color: Color3? }

local Icons = {}

local GRID = 24
local WHITE = rgb(255, 255, 255)
local RED = rgb(206, 66, 58)

-- Trazo abierto: x1, y1, x2, y2...
local function line(width: number, ...: number): Shape
	return { Kind = "Line", Width = width, Points = { ... } }
end

-- Contorno cerrado.
local function loop(width: number, ...: number): Shape
	return { Kind = "Loop", Width = width, Points = { ... } }
end

-- Figura rellena. Se rellena con contornos cada vez más chicos: sirve para formas sin huecos raros.
local function solid(width: number, ...: number): Shape
	return { Kind = "Solid", Width = width, Points = { ... } }
end

local function dot(radius: number, x: number, y: number): Shape
	return { Kind = "Dot", Width = radius, Points = { x, y } }
end

-- Rectángulo relleno: centro, ancho, alto y esquina.
local function box(x: number, y: number, width: number, height: number, corner: number): Shape
	return { Kind = "Box", Width = corner, Points = { x, y, width, height } }
end

-- Arco: centro, radio y grados de inicio y fin (0 = derecha, en el sentido del reloj).
local function arc(width: number, x: number, y: number, radius: number, from: number, to: number, color: Color3?): Shape
	local points = {}
	local steps = math.ceil(math.abs(to - from) / 15)
	for index = 0, steps do
		local angle = math.rad(from + (to - from) * index / steps)
		table.insert(points, x + math.cos(angle) * radius)
		table.insert(points, y + math.sin(angle) * radius)
	end
	return { Kind = "Line", Width = width, Points = points, Color = color }
end

local MUSIC = {
	dot(3, 6.8, 18),
	dot(3, 16.8, 16),
	line(2, 9, 18, 9, 5),
	line(2, 19, 16, 19, 3),
	line(3.6, 9, 6, 19, 4),
}

local DRAWINGS: { [string]: { Shape } } = {
	Dash = {
		dot(2.4, 16.2, 4.3),
		line(3.6, 14.2, 8.6, 11.4, 13.6),
		line(2.3, 14, 8.4, 17.2, 11.4, 20.6, 10),
		line(2.3, 13.4, 8, 9, 8.4, 7.2, 11.8),
		line(2.8, 11.6, 13.8, 15.4, 16.2, 14.2, 21.4),
		line(2.8, 11.2, 13.8, 8.8, 18, 4, 18.6),
		line(1.6, 1.6, 6, 6, 6),
		line(1.6, 1, 11, 4.4, 11),
	},
	Slide = {
		dot(2.4, 6.6, 6.6),
		line(3.6, 8, 10.6, 11.4, 15),
		line(2.8, 11.6, 15.2, 21.4, 17.8),
		line(2.8, 11.6, 15, 15.8, 11.8, 18.6, 14.4),
		line(2.3, 8, 10.6, 4, 14.2, 4.6, 17.4),
		line(1.6, 2, 21.4, 22, 21.4),
	},
	-- Olas y una flecha hacia el fondo: bucear.
	Dive = {
		line(2, 2.4, 5.6, 5.6, 3.6, 8.8, 5.6, 12, 3.6, 15.2, 5.6, 18.4, 3.6, 21.6, 5.6),
		line(3.2, 12, 9, 12, 16),
		solid(1.6, 6.2, 14.6, 17.8, 14.6, 12, 21.6),
	},
	Fire = {
		arc(2, 12, 12, 6.8, 0, 360),
		line(2.2, 12, 1.8, 12, 7),
		line(2.2, 12, 17, 12, 22.2),
		line(2.2, 1.8, 12, 7, 12),
		line(2.2, 17, 12, 22.2, 12),
		dot(1.6, 12, 12),
	},
	Power = { solid(1.9, 13.8, 2.6, 5.4, 13.6, 11, 13.6, 10, 21.4, 18.6, 9.8, 13, 9.8) },
	Reload = {
		arc(2.6, 12, 12.4, 7.2, -30, 250),
		solid(1.6, 9.2, 1.6, 15.8, 5.2, 9.6, 9.2),
	},
	Heal = { box(12, 12, 6.4, 18, 1.4), box(12, 12, 18, 6.4, 1.4) },
	-- Dos flechas que se cruzan: cambiar de arma.
	Swap = {
		line(2.8, 3.4, 8, 16, 8),
		solid(1.5, 15, 3.4, 21, 8, 15, 12.6),
		line(2.8, 20.6, 16.4, 8, 16.4),
		solid(1.5, 9, 11.8, 3, 16.4, 9, 21),
	},
	Bag = {
		loop(2.1, 6, 20.6, 6, 11, 8, 7.4, 16, 7.4, 18, 11, 18, 20.6),
		line(2, 9.2, 7, 9.2, 4.4, 10.6, 3, 13.4, 3, 14.8, 4.4, 14.8, 7),
		line(2, 9.4, 20, 9.4, 14.4, 14.6, 14.4, 14.6, 20),
		line(1.8, 3.4, 13.4, 3.4, 18.6),
		line(1.8, 20.6, 13.4, 20.6, 18.6),
	},
	-- Caja con su lazo: regalar armas.
	Gift = {
		loop(2, 4.6, 12.6, 19.4, 12.6, 19.4, 21, 4.6, 21),
		loop(2, 3, 8.2, 21, 8.2, 21, 12.4, 3, 12.4),
		line(2.2, 12, 8.4, 12, 20.8),
		loop(1.9, 12, 7.8, 8, 7.2, 6.4, 5, 7.6, 2.9, 10, 3.6),
		loop(1.9, 12, 7.8, 16, 7.2, 17.6, 5, 16.4, 2.9, 14, 3.6),
	},
	-- Cofre abierto: recompensas y taquilla.
	Reward = {
		loop(2, 3.4, 12.6, 20.6, 12.6, 20.6, 20.6, 3.4, 20.6),
		loop(2, 4.6, 9, 6.6, 4.2, 17.4, 4.2, 19.4, 9),
		box(12, 14.6, 4.4, 5, 1),
		line(1.8, 8.6, 10.6, 9.6, 8.2),
		line(1.8, 12, 10.4, 12, 7.4),
		line(1.8, 15.4, 10.6, 14.4, 8.2),
	},
	Check = { line(3.4, 4, 12.8, 9.8, 18.6, 20.4, 5.8) },
	Music = MUSIC,
	MusicOff = { MUSIC[1], MUSIC[2], MUSIC[3], MUSIC[4], MUSIC[5], line(2.6, 3, 3, 21.5, 21.5) },
	Help = {
		line(
			2.9,
			7.4,
			8.4,
			7.9,
			6.2,
			9.6,
			4.5,
			12,
			3.9,
			14.4,
			4.5,
			16.1,
			6.2,
			16.3,
			8.4,
			15.2,
			10.4,
			13,
			12,
			12,
			13.6,
			12,
			15.6
		),
		dot(1.9, 12, 20),
	},
	Close = { line(3, 6, 6, 18, 18), line(3, 18, 6, 6, 18) },
	-- El barco de la casa: casco, caldera y chimenea con humo.
	Boat = {
		loop(1.4, 2.6, 14.8, 21.4, 14.8, 18.4, 20.4, 5.6, 20.4),
		line(2, 4, 16, 20, 16),
		line(2, 4.9, 17.6, 19.1, 17.6),
		line(2, 5.7, 19.2, 18.3, 19.2),
		box(9.6, 11.4, 8, 4.4, 0.6),
		box(16.4, 9.2, 2.8, 8.4, 0.5),
		dot(1.5, 18.4, 3.4),
		dot(1, 21.2, 1.9),
	},
	Fuel = {
		loop(2, 4.4, 20.4, 4.4, 4.4, 13.6, 4.4, 13.6, 20.4),
		box(9, 15.6, 9.4, 9.6, 0.4),
		line(2, 2.6, 21, 15.4, 21),
		line(1.8, 14, 12.4, 17, 12.4, 17, 17.6, 18.2, 18.8, 19.8, 17.6, 19.8, 9, 16.6, 5.6),
	},
	Buoy = {
		arc(5, 12, 12, 7.6, 0, 360),
		arc(5, 12, 12, 7.6, 28, 62, RED),
		arc(5, 12, 12, 7.6, 118, 152, RED),
		arc(5, 12, 12, 7.6, 208, 242, RED),
		arc(5, 12, 12, 7.6, 298, 332, RED),
	},
	-- Ratón con el botón derecho marcado: la "tecla" del poder.
	MouseRight = {
		loop(1.8, 6.4, 9, 7.4, 5, 10, 2.8, 14, 2.8, 16.6, 5, 17.6, 9, 17.6, 16, 16, 19.6, 12, 21.2, 8, 19.6, 6.4, 16),
		solid(1.6, 12.8, 3.6, 14.6, 3.8, 16.2, 6, 16.8, 10, 12.8, 10),
	},
}

local tints: { [Frame]: Color3 } = setmetatable({}, { __mode = "k" }) :: any

local function path(parent: Frame, size: number, shape: Shape, shrink: number)
	local source = shape.Points
	local count = #source / 2
	local x, y = 0, 0
	for index = 1, #source, 2 do
		x += source[index] / count
		y += source[index + 1] / count
	end
	local points = table.create(count)
	for index = 1, #source, 2 do
		local px, py = x + (source[index] - x) * shrink, y + (source[index + 1] - y) * shrink
		table.insert(points, Path2DControlPoint.new(UDim2.fromScale(px / GRID, py / GRID)))
	end
	local stroke = Instance.new("Path2D")
	stroke.Color3 = shape.Color or WHITE
	stroke.Thickness = shape.Width / GRID * size
	stroke.Closed = shape.Kind ~= "Line"
	stroke:SetControlPoints(points)
	stroke.Parent = parent
end

local function plate(parent: Frame, size: number, shape: Shape)
	local p = shape.Points
	local round = shape.Kind == "Dot"
	local width, height = if round then shape.Width * 2 else p[3], if round then shape.Width * 2 else p[4]
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(p[1] / GRID, p[2] / GRID)
	frame.Size = UDim2.fromScale(width / GRID, height / GRID)
	frame.BackgroundColor3 = shape.Color or WHITE
	frame.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = if round then UDim.new(0.5, 0) else UDim.new(0, shape.Width / GRID * size)
	corner.Parent = frame
	frame.Parent = parent
end

-- Cambia el dibujo de un icono ya creado.
function Icons.set(icon: Frame, name: string)
	if icon:GetAttribute("Icon") == name then
		return
	end
	icon:SetAttribute("Icon", name)
	icon:ClearAllChildren()
	local size = icon.Size.X.Offset
	for _, shape in DRAWINGS[name] or DRAWINGS.Help do
		if shape.Kind == "Dot" or shape.Kind == "Box" then
			plate(icon, size, shape)
		elseif shape.Kind == "Solid" then
			for _, shrink in { 1, 0.74, 0.5, 0.26 } do
				path(icon, size, shape, shrink)
			end
		else
			path(icon, size, shape, 1)
		end
	end
	local tint = tints[icon]
	if tint then
		tints[icon] = nil
		Icons.tint(icon, tint)
	end
end

-- Tiñe el icono entero (los trazos de Roblox no admiten transparencia: para apagarlo, gris).
function Icons.tint(icon: Frame, color: Color3)
	if tints[icon] == color then
		return
	end
	tints[icon] = color
	for _, child in icon:GetChildren() do
		if child:IsA("Path2D") then
			child.Color3 = color
		elseif child:IsA("Frame") then
			child.BackgroundColor3 = color
		end
	end
end

-- `size` en píxeles de diseño: el grosor de los trazos sale de ahí, y luego todo sigue a su UIScale.
function Icons.create(name: string, size: number, props: { [string]: any }?): Frame
	local icon = Instance.new("Frame")
	icon.Name = "Icono"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromOffset(size, size)
	local any: any = icon
	for key, value in props or {} do
		if key ~= "Parent" then
			any[key] = value
		end
	end
	Icons.set(icon, name)
	if props and props.Parent then
		any.Parent = props.Parent
	end
	return icon
end

return Icons
