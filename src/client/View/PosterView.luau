--!strict
-- Los carteles con la cara de los jefes (etiqueta "SeBusca"). El servidor pone el papel y dice en sus atributos de quién es (Boss)
-- y si ya ha caído (Caught); aquí se pinta. Hay de dos clases:
--   * El de «se busca» del muelle de cada isla: la cara, de qué se le acusa y la recompensa (World/Islands/Common).
--   * Los pequeños (Small) de los tablones del barco, con todos los de la ruta: en sombra hasta que caen (World/BoatModel).
--
-- Viven en PlayerGui y se apoyan en el papel (Adornee): dentro del mundo, su retrato (ViewportFrame) no se dibujaría.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local StoryConfig = require(ReplicatedStorage.Shared.Config.StoryConfig)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Portrait = require(script.Parent.Parent.Ui.Portrait)

local TAG = "SeBusca"
local SCALE = 36 -- píxeles de cartel por cada stud
local rgb = Color3.fromRGB
local PAPER, SHADE, INK = rgb(222, 204, 160), rgb(186, 164, 118), rgb(58, 40, 30)
local RED = rgb(158, 34, 34)
local make = Kit.make

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local posters: { [Instance]: SurfaceGui } = {}
local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any -- el mismo papel puede irse y volver
local waiting: { Instance } = {} -- los pequeños llegan todos a la vez: se pintan de uno en uno

local PosterView = {}

local function remove(paper: Instance)
	local gui = posters[paper]
	if gui then
		posters[paper] = nil
		gui:Destroy()
	end
end

local function write(gui: Instance, text: string, y: number, tall: number, color: Color3): TextLabel
	return make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Kit.NumberFont,
		Position = UDim2.new(0.05, 0, 0, y),
		Size = UDim2.new(0.9, 0, 0, tall),
		Text = text,
		TextColor3 = color,
		TextScaled = true, -- hay nombres muy largos
		Parent = gui,
	})
end

-- El retrato, cuadrado y con marco.
local function photo(gui: Instance, name: string, y: number, side: number, frame: number): ViewportFrame
	local plate, face = Portrait.create(side, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, y),
		BackgroundColor3 = SHADE,
		Parent = gui,
	})
	for _, round in plate:GetDescendants() do
		if round:IsA("UICorner") then
			round:Destroy()
		elseif round:IsA("UIStroke") then
			round.Color, round.Thickness, round.Transparency = INK, frame, 0
		end
	end
	Portrait.set(face, name)
	return face
end

-- El sello de goma, torcido.
local function seal(gui: Instance, y: number, wide: number, tall: number, edge: number)
	make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, y),
		Size = UDim2.new(wide, 0, 0, tall),
		Rotation = -14,
		BackgroundColor3 = PAPER,
		BackgroundTransparency = 0.12,
		FontFace = Kit.NumberFont,
		Text = "CAUGHT!",
		TextColor3 = RED,
		TextScaled = true,
		ZIndex = 5,
		Parent = gui,
	}, { Kit.stroke(RED, edge), Kit.corner(edge * 2) })
end

local function paint(paper: Instance)
	local species = paper:GetAttribute("Boss")
	local def = if type(species) == "string" then MonsterConfig.Species[species] else nil
	if not def or not paper:IsA("BasePart") then
		return
	end
	remove(paper)
	local name = def.Variants[#def.Variants].Name
	local caught, small = paper:GetAttribute("Caught") == true, paper:GetAttribute("Small") == true
	local gui: SurfaceGui = make("SurfaceGui", {
		Name = "Cartel",
		Adornee = paper,
		ResetOnSpawn = false,
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = SCALE,
		LightInfluence = 0.3,
		MaxDistance = if small then 110 else 320,
		ClipsDescendants = true,
	})
	local width = paper.Size.X * SCALE
	if small then
		local side = math.floor(width * 0.84)
		local face = photo(gui, name, 5, side, 2)
		write(gui, if caught then string.upper(name) else "? ? ?", side + 7, 24, if caught then RED else INK)
		if caught then
			seal(gui, 5 + side * 0.78, 0.8, 28, 2)
		else
			face.ImageColor3 = rgb(34, 24, 20) -- solo la sombra: a saber quién es
		end
	else
		local side = math.floor(width * 0.68)
		local under = 116 + side + 8
		write(gui, "WANTED", 6, 104, INK)
		local face = photo(gui, name, 116, side, 5)
		write(gui, string.upper(name), under, 50, INK)
		write(gui, "FOR " .. (StoryConfig.Crimes[species :: string] or "MAKING A MESS"), under + 50, 28, INK)
		write(gui, `REWARD: {paper:GetAttribute("Reward") or 0} COINS`, under + 82, 48, RED)
		if caught then
			face.ImageColor3 = rgb(206, 190, 158) -- ya es agua pasada: descolorido
			seal(gui, 116 + side * 0.62, 0.9, 100, 6)
		end
	end
	gui.Parent = playerGui
	posters[paper] = gui
end

local function drain()
	while #waiting > 0 do
		local paper = table.remove(waiting, 1) :: Instance
		if paper:IsDescendantOf(game) then
			paint(paper)
			task.wait(0.15)
		end
	end
end

local function add(paper: Instance)
	if paper:GetAttribute("Small") then
		table.insert(waiting, paper)
		if #waiting == 1 then
			task.delay(2, drain) -- que antes acabe de cargar lo importante
		end
	else
		paint(paper)
	end
	if not watched[paper] then
		watched[paper] = true
		paper:GetAttributeChangedSignal("Caught"):Connect(function()
			if posters[paper] then
				paint(paper)
			end
		end)
	end
end

function PosterView.start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, paper in CollectionService:GetTagged(TAG) do
		add(paper)
	end
end

return PosterView
