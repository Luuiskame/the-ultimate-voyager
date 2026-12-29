--!strict
-- Ayudantes para levantar el mundo con piezas sencillas.
--
-- Aspecto (docs/GDD.md, sección 3): colores apagados, superficies con textura y formas angulosas. La
-- textura la ponen los materiales de Roblox, que casi no pesan en un celular. Los colores vivos se
-- guardan para los adornos y para lo que hay que ver de lejos.
local Workspace = game:GetService("Workspace")

export type Options = {
	Name: string?,
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	CanCollide: boolean?,
	CastShadow: boolean?,
	CanQuery: boolean?,
	Reflectance: number?,
}

local Build = {}

local rgb = Color3.fromRGB

Build.Colors = {
	-- Madera
	Wood = rgb(116, 84, 62),
	WoodDark = rgb(72, 54, 46),
	WoodLight = rgb(186, 164, 122), -- pisos, rampas y puentes de tablones
	Plank = rgb(80, 74, 86), -- muelles y cubiertas: madera mojada, casi azul
	-- Piedra y metal
	Stone = rgb(134, 136, 144),
	StoneDark = rgb(98, 102, 114),
	Slab = rgb(84, 90, 108), -- losas de los caminos
	Metal = rgb(122, 130, 138),
	Iron = rgb(40, 44, 52),
	Rust = rgb(142, 84, 56),
	-- Edificios
	Cream = rgb(208, 194, 160),
	Roof = rgb(62, 88, 106),
	Maroon = rgb(92, 34, 46),
	Panel = rgb(32, 36, 44), -- fondo de carteles
	-- Verde
	Grass = rgb(62, 112, 64),
	Leaf = rgb(52, 92, 56),
	-- Acentos
	White = rgb(232, 230, 222),
	Red = rgb(166, 62, 58),
	Orange = rgb(194, 116, 62),
	Yellow = rgb(214, 172, 74),
	Green = rgb(88, 138, 88),
	Teal = rgb(70, 130, 132),
	Blue = rgb(74, 110, 150),
	Purple = rgb(112, 92, 142),
	Pink = rgb(182, 116, 132),
	Rope = rgb(172, 146, 104),
}
Build.Festive = {
	Build.Colors.Red,
	Build.Colors.Yellow,
	Build.Colors.Teal,
	Build.Colors.Pink,
	Build.Colors.Blue,
	Build.Colors.Orange,
	Build.Colors.Green,
	Build.Colors.Purple,
}

local surfaceParams = RaycastParams.new()
surfaceParams.FilterType = Enum.RaycastFilterType.Include
surfaceParams.IgnoreWater = true
surfaceParams.RespectCanCollide = true -- las hojas y los adornos no son suelo
surfaceParams.FilterDescendantsInstances = { Workspace.Terrain }

-- Suelo hecho con piezas (los bloques de Kit.block): cofres, barriles, casas y plantas también se apoyan
-- en él. Vale con registrar la carpeta que los contiene.
function Build.solidGround(container: Instance)
	surfaceParams:AddToFilter(container)
end

function Build.part(parent: Instance?, size: Vector3, cframe: CFrame, color: Color3, options: Options?): Part
	local o: Options = options or {}
	local part = Instance.new("Part")
	part.Name = o.Name or "Pieza"
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = o.Material or Enum.Material.Concrete
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if o.Shape then
		part.Shape = o.Shape
	end
	if o.Transparency then
		part.Transparency = o.Transparency
	end
	if o.Reflectance then
		part.Reflectance = o.Reflectance
	end
	if o.CanCollide == false then
		part.CanCollide = false
		part.CanTouch = false
	end
	part.CanTouch = false
	if o.CanQuery ~= nil then
		part.CanQuery = o.CanQuery
	elseif o.CanCollide == false then
		part.CanQuery = false
	end
	-- Las piezas pequeñas no proyectan sombra: no se nota y rinde mucho mejor.
	part.CastShadow = if o.CastShadow ~= nil then o.CastShadow else size.X * size.Y * size.Z > 60
	part.Parent = parent
	return part
end

-- Poste de sección cuadrada: lo normal para postes, patas y torres. `base` = centro de la base.
function Build.post(
	parent: Instance?,
	width: number,
	height: number,
	base: CFrame,
	color: Color3,
	options: Options?
): Part
	return Build.part(parent, Vector3.new(width, height, width), base * CFrame.new(0, height / 2, 0), color, options)
end

-- Cilindro vertical (los de Roblox están acostados). Solo para lo que de verdad es redondo.
function Build.column(
	parent: Instance?,
	radius: number,
	height: number,
	base: CFrame,
	color: Color3,
	options: Options?
): Part
	local o: Options = if options then table.clone(options) else {}
	o.Shape = Enum.PartType.Cylinder
	return Build.part(
		parent,
		Vector3.new(height, radius * 2, radius * 2),
		base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		o
	)
end

function Build.ball(parent: Instance?, diameter: number, position: Vector3, color: Color3, options: Options?): Part
	local o: Options = if options then table.clone(options) else {}
	o.Shape = Enum.PartType.Ball
	return Build.part(parent, Vector3.one * diameter, CFrame.new(position), color, o)
end

-- Barra entre dos puntos.
function Build.beam(
	parent: Instance?,
	from: Vector3,
	to: Vector3,
	width: number,
	height: number,
	color: Color3,
	options: Options?
): Part
	local middle = (from + to) / 2
	local up = if math.abs((to - from).Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	return Build.part(
		parent,
		Vector3.new(width, height, (to - from).Magnitude),
		CFrame.lookAt(middle, to, up),
		color,
		options
	)
end

function Build.model(parent: Instance?, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

-- Altura del suelo en un punto (nil si solo hay agua). Con `gentle`, también nil en las cuestas.
function Build.groundY(x: number, z: number, gentle: boolean?): number?
	local hit = Workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -240, 0), surfaceParams)
	if not hit or gentle and hit.Normal.Y < 0.85 then
		return nil
	end
	return hit.Position.Y
end

function Build.onGround(x: number, z: number, lift: number?): Vector3
	return Vector3.new(x, (Build.groundY(x, z) or 0) + (lift or 0), z)
end

function Build.light(part: Instance, color: Color3, range: number, brightness: number): PointLight
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = part
	return light
end

function Build.prompt(part: Instance, action: string, object: string, distance: number?): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = distance or 12
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.Parent = part
	return prompt
end

local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)

-- Texto pintado sobre una cara de una pieza.
function Build.label(part: BasePart, face: Enum.NormalId, text: string, color: Color3?, stroke: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Texto"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0.2
	-- Los carteles grandes se leen desde más lejos.
	gui.MaxDistance = math.clamp(part.Size.Y * 45, 260, 800)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.TextScaled = true
	label.RichText = true
	label.TextColor3 = color or Build.Colors.White
	label.Text = text
	local padding = Instance.new("UIPadding")
	padding.PaddingTop, padding.PaddingBottom = UDim.new(0.08, 0), UDim.new(0.08, 0)
	padding.PaddingLeft, padding.PaddingRight = UDim.new(0.04, 0), UDim.new(0.04, 0)
	padding.Parent = label
	if stroke then
		local outline = Instance.new("UIStroke")
		outline.Color = stroke
		outline.Thickness = 3
		outline.Parent = label
	end
	label.Parent = gui
	gui.Parent = part
	return label
end

-- Cartel flotante que siempre mira al jugador.
-- `size`: la parte Scale son studs (encoge con la distancia) y la Offset, píxeles (lo mínimo para leerlo).
function Build.billboard(
	part: BasePart,
	text: string,
	size: UDim2,
	offset: Vector3,
	distance: number,
	color: Color3?
): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = "Cartel"
	gui.Size = size
	-- Pese a su nombre, el motor lo aplica girado con la pieza (y los cilindros están acostados).
	gui.StudsOffsetWorldSpace = part.CFrame:VectorToObjectSpace(offset)
	gui.MaxDistance = distance
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.TextScaled = true
	label.RichText = true
	label.TextColor3 = color or Build.Colors.White
	label.Text = text
	local outline = Instance.new("UIStroke")
	outline.Color = Color3.fromRGB(16, 18, 24)
	outline.Thickness = 2
	outline.Parent = label
	label.Parent = gui
	gui.Parent = part
	return label
end

return Build
