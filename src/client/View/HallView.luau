--!strict
-- El Salón de la Fama del lobby: el Top 10 (dentro y también fuera, junto al muelle), las estatuas de las tres primeras
-- personas, con su avatar y la corona roja puesta, el Top 50 y quienes pasaron el juego antes que nadie.
-- El mapa solo pone las piezas (etiqueta "Fama", World/LobbyMap). Quién sale en cada sitio llega en State.Champions
-- (server/Services/Champions).
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local HallConfig = require(ReplicatedStorage.Shared.Config.HallConfig)
local TrophyConfig = require(ReplicatedStorage.Shared.Config.TrophyConfig)
local Kit = require(script.Parent.Parent.Ui.Kit)
local CrownView = require(script.Parent.CrownView)
local Make = require(script.Parent.Make)

type Entry = { Id: number, Name: string, Wins: number?, At: number? }
type Lists = { Top: { Entry }?, First: { Entry }? } -- Top trae hasta 50. Si falta, todavía no se ha podido leer
type Statue = { Id: number?, Model: Model? } -- Id = de quién es, o de quién va a ser

local TAG = "Fama"
local SCALE = 24 -- píxeles de cartel por cada stud
local SIZE = 1.35 -- cuántas veces más grandes que una persona son las estatuas
local STONE = Color3.fromRGB(150, 150, 156)
local INK, MAROON = Color3.fromRGB(32, 36, 44), Color3.fromRGB(92, 34, 46)
local PAPER, PAPER_DARK = Color3.fromRGB(236, 226, 200), Color3.fromRGB(224, 210, 176)
local BROWN, FADED = Color3.fromRGB(86, 58, 26), Color3.fromRGB(90, 95, 108)
local RED, GOLD = Color3.fromRGB(196, 38, 52), Color3.fromRGB(226, 182, 84)
local CROWNS: { [string]: TrophyConfig.Trophy } = {}
for _, trophy in TrophyConfig do
	CROWNS[trophy.Id] = trophy
end
-- En qué orden se dibuja un cartel (ZIndex). Con lo que se parece junto, son la mitad de dibujos.
local LAYER = { Frame = 2, Face = 3, Gem = 4, Band = 5, Number = 6, Text = 7 }

local make = Kit.make
local player = Players.LocalPlayer
local lists: Lists = {}
local statues: { [BasePart]: Statue } = {}

local HallView = {}

-- Carteles ------------------------------------------------------------------------------------------

-- Un texto que encoge si no cabe. `x`, `y`, `w` y `h` son la caja, en píxeles; `h` manda en el tamaño de la letra.
local function write(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	props: { [string]: any }
)
	local final: { [string]: any } = {
		BackgroundTransparency = 1,
		FontFace = Kit.Font,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = text,
		TextColor3 = INK,
		TextScaled = true,
		ZIndex = LAYER.Text,
		Parent = parent,
	}
	for name, value in props do
		final[name] = value
	end
	return make("TextLabel", final) :: TextLabel
end

-- Corona vista de frente: el aro y tres rombos. `x` = su centro; `y` = por dónde se apoya.
local function crown(parent: Instance, id: string, x: number, y: number, width: number, faded: boolean?)
	local trophy = CROWNS[id]
	local clear = if faded then 0.75 else 0
	local gem = width * 0.24
	for index = -1, 1 do
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x + index * width * 0.34, y - width * 0.36),
			Size = UDim2.fromOffset(gem, gem),
			Rotation = 45,
			BackgroundColor3 = trophy.Gems or trophy.Color,
			BackgroundTransparency = clear,
			BorderSizePixel = 0,
			ZIndex = LAYER.Gem,
			Parent = parent,
		})
	end
	make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, width * 0.36),
		BackgroundColor3 = trophy.Color,
		BackgroundTransparency = clear,
		BorderSizePixel = 0,
		ZIndex = LAYER.Band,
		Parent = parent,
	})
end

-- Un rectángulo liso.
local function plain(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, clear: number?): Frame
	return make("Frame", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color,
		BackgroundTransparency = clear or 0,
		BorderSizePixel = 0,
		ZIndex = LAYER.Frame,
		Parent = parent,
	}) :: Frame
end

-- El retrato de alguien o, si ese puesto está libre, solo su fondo.
local function face(parent: Instance, entry: Entry?, x: number, y: number, size: number, color: Color3, clear: number?)
	return make("ImageLabel", {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = if entry then STONE else color,
		BackgroundTransparency = if entry then 0 else clear or 0,
		BorderSizePixel = 0,
		Image = if entry then `rbxthumb://type=AvatarHeadShot&id={entry.Id}&w=150&h=150` else "",
		ZIndex = LAYER.Face,
		Parent = parent,
	}) :: ImageLabel
end

local function victories(count: number): string
	return if count == 1 then "1 victoria" else `{count} victorias`
end

local function placeOf(entries: { Entry }, id: number): number?
	for index, entry in entries do
		if entry.Id == id then
			return index
		end
	end
	return nil
end

-- Quién va en ese puesto, si hay alguien.
local function winner(place: number): Entry?
	local entries = lists.Top
	return if entries then entries[place] else nil
end

-- Lo que se pone donde no hay nadie. Mientras no se hayan podido leer las listas, no se sabe.
local function vacant(): string
	return if lists.Top then "Libre" else "..."
end

local paint: { [string]: (gui: SurfaceGui, width: number, height: number, place: number) -> () } = {}

-- El título de la tabla, entre dos coronas.
function paint.Title(gui, width, height)
	Kit.corner(height * 0.14).Parent = plain(gui, 0, 0, width, height, Color3.fromRGB(32, 36, 44))
	write(gui, `TOP {HallConfig.Top}`, 0, height * 0.05, width, height * 0.9, { TextColor3 = PAPER })
	for _, side in { -1, 1 } do
		crown(gui, "Red", width / 2 + side * width * 0.36, height * 0.8, height * 0.92)
	end
end

-- Una fila de cualquiera de las tablas: puesto, retrato, nombre y victorias, todo en una línea.
local function line(gui: Instance, index: number, x: number, y: number, w: number, h: number, dark: boolean)
	local entries = lists.Top
	local entry = if entries then entries[index] else nil
	local mine = entry ~= nil and entry.Id == player.UserId
	local best = index <= HallConfig.Top
	local color = if mine then GOLD elseif dark then PAPER_DARK else PAPER
	Kit.corner(h * 0.12).Parent = plain(gui, x, y, w, h, color)
	write(gui, tostring(index), x + h * 0.1, y + h * 0.16, h * 0.9, h * 0.68, {
		FontFace = Kit.NumberFont,
		TextColor3 = if best then RED else FADED,
		ZIndex = LAYER.Number,
	})
	local size = h * 0.78
	local left = x + h * 1.1
	Kit.corner(size * 0.16).Parent = face(gui, entry, left, y + h * 0.11, size, INK, 0.85)
	if best then
		crown(gui, "Red", left + size / 2, y + h * 0.2, size * 0.56, not entry)
	end
	local wins = h * 0.95
	local from = left + size + h * 0.16
	local name, room = if entry then entry.Name else vacant(), x + w - wins - from
	write(gui, name, from, y + h * 0.1, room, h * 0.8, {
		TextScaled = false,
		TextSize = math.clamp(room / (utf8.len(name) or 1) / 0.58, h * 0.27, h * 0.5), -- los largos, más pequeños
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextTransparency = if entry then 0 else 0.6,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	if entry then
		write(gui, tostring(entry.Wins or 0), x + w - wins, y + h * 0.16, wins - h * 0.18, h * 0.68, {
			FontFace = Kit.NumberFont,
			TextColor3 = if best then RED else INK,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = LAYER.Number,
		})
	end
end

-- Lo que le falta a quien mira para llevar la corona roja, o en qué puesto va.
local function standing(): string
	local entries, wins = lists.Top, player:GetAttribute("Wins") :: number?
	if not entries then
		return "Buscando a los mejores..."
	elseif not wins then
		return `Los {HallConfig.Top} con más victorias llevan la corona roja`
	end
	local mine, place = `Tú: {victories(wins)}  ·  `, placeOf(entries, player.UserId)
	if place and place <= HallConfig.Top then
		return mine .. `Vas en el puesto {place}: la corona roja es tuya`
	elseif #entries < HallConfig.Top then
		return mine .. "Pasa el juego y la corona roja es tuya"
	end
	local left = (entries[HallConfig.Top].Wins or 0) + 1 - wins -- los empates los gana quien llegó antes
	return mine .. (if left == 1 then "Te falta una para la corona roja" else `Te faltan {left} para la corona roja`)
end

-- El Top 10. El del Salón es apaisado: dos columnas y, abajo, lo tuyo. El de fuera, una sola.
function paint.Top(gui, width, height)
	local columns = if width > height * 1.6 then 2 else 1
	local foot = if columns == 2 then height * 0.13 else 0
	local rows = math.ceil(HallConfig.Top / columns)
	local w, h = width / columns, (height - foot) / rows
	for index = 1, HallConfig.Top do
		local column, row = (index - 1) // rows, (index - 1) % rows
		line(gui, index, column * w + 6, row * h + 3, w - 12, h - 6, (row + column) % 2 == 1)
	end
	if foot > 0 then
		Kit.corner(8).Parent = plain(gui, 6, height - foot + 3, width - 12, foot - 6, MAROON)
		write(gui, standing(), 20, height - foot + foot * 0.2, width - 40, foot * 0.6, { TextColor3 = PAPER })
	end
end

-- El Top 50, en cinco columnas.
function paint.Board(gui, width, height)
	local rows = 10
	local columns = math.ceil(HallConfig.Board / rows)
	local w, h = width / columns, height / rows
	for index = 1, HallConfig.Board do
		local column, row = (index - 1) // rows, (index - 1) % rows
		line(gui, index, column * w + 4, row * h + 3, w - 8, h - 6, row % 2 == 1)
	end
end

-- Las primeras personas que pasaron el juego. Los marcos dorados y las placas ya están en la pared (blender/edificios.py,
-- `primeros`): aquí van el retrato, el nombre y la fecha, a sus mismas medidas.
function paint.First(gui, width, _height)
	local entries = lists.First or {}
	local stud = width / 51.5
	for index = 1, HallConfig.First do
		local entry = entries[index]
		local x = width / 2 + ((index - 1) % 5 - 2) * 10.3 * stud
		local y = (4.4 + (index - 1) // 5 * 12.8) * stud
		local size = 7.2 * stud
		face(gui, entry, x - size / 2, y - size / 2, size, Kit.Colors.InkSoft)
		local badge = 2.1 * stud
		Kit.corner(100).Parent = plain(gui, x - size / 2 - 4, y - size / 2 - 4, badge, badge, MAROON)
		local number = write(gui, tostring(index), x - size / 2 - 4, y - size / 2 + 1, badge, badge - 10, {
			FontFace = Kit.NumberFont,
			TextColor3 = PAPER,
		})
		for _, item in gui:GetChildren() do
			if item:IsA("Frame") and item.BackgroundColor3 == MAROON then
				item.ZIndex = LAYER.Band
			end
		end
		number.ZIndex = LAYER.Text
		local wide = 8.1 * stud
		write(gui, if entry then entry.Name else vacant(), x - wide / 2, y + 4.75 * stud, wide, 1.3 * stud, {
			TextColor3 = Kit.Colors.White,
			TextTransparency = if entry then 0 else 0.6,
		})
		if entry then
			local day = DateTime.fromUnixTimestamp(entry.At or 0):FormatLocalTime("D MMM YYYY", "es-es")
			write(gui, day, x - wide / 2, y + 6.1 * stud, wide, 0.95 * stud, { TextColor3 = GOLD })
		end
	end
end

-- El nombre de quien va en cada pedestal, en el mármol.
function paint.Name(gui, width, height, place)
	local entry = winner(place)
	write(gui, if entry then entry.Name else vacant(), 8, height * 0.04, width - 16, height * 0.52, {
		TextColor3 = BROWN,
		TextTransparency = if entry then 0 else 0.4,
	})
	local text = if entry then `{place}.º  ·  {victories(entry.Wins or 0)}` else `{place}.º`
	write(gui, text, 8, height * 0.58, width - 16, height * 0.36, { TextColor3 = MAROON })
end

-- Estatuas ------------------------------------------------------------------------------------------

-- Los modelos de Roblox llegan con las piezas desperdigadas: las juntan sus articulaciones cuando entran en el mundo.
-- Aquí no las va a mover nadie, así que se junta el cuerpo a mano, desde la raíz, y de paso se le pone la postura:
-- `pose` = cuánto se gira cada articulación, por su nombre.
local function assemble(model: Model, pose: { [string]: CFrame })
	local links: { [Instance]: { { Part: BasePart, At: CFrame } } } = {}
	local function link(from: any, to: any, at: CFrame)
		if from and to then
			links[from] = links[from] or {}
			table.insert(links[from], { Part = to, At = at })
		end
	end
	for _, joint in model:GetDescendants() do
		local from: any, to: any, before, after = nil, nil, CFrame.identity, CFrame.identity
		if joint:IsA("JointInstance") then
			from, to, before, after = joint.Part0, joint.Part1, joint.C0, joint.C1
		elseif joint:IsA("AnimationConstraint") and joint.Attachment0 and joint.Attachment1 then
			from, to = joint.Attachment0.Parent, joint.Attachment1.Parent
			before, after = joint.Attachment0.CFrame, joint.Attachment1.CFrame
		else
			continue
		end
		local turn = pose[(string.gsub(joint.Name, " ", ""))] or CFrame.identity
		local at = CFrame.new(before.Position) * turn * before.Rotation * after:Inverse()
		link(from, to, at)
		link(to, from, at:Inverse())
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	root.CFrame = CFrame.identity
	local queue: { BasePart }, done: { [Instance]: boolean } = { root }, { [root] = true }
	while #queue > 0 do
		local part = table.remove(queue) :: BasePart
		for _, next in links[part] or {} do
			if not done[next.Part] then
				done[next.Part] = true
				next.Part.CFrame = part.CFrame * next.At
				table.insert(queue, next.Part)
			end
		end
	end
end

-- El avatar de esa persona, o nil si Roblox no lo da.
local function avatar(id: number): Model?
	for try = 1, if id > 0 then 3 else 0 do
		local ok, model = pcall(function()
			return Players:CreateHumanoidModelFromUserIdAsync(id)
		end)
		if ok then
			return model
		end
		task.wait(try * 2)
	end
	return nil
end

-- Quien aún no tiene estatua: un maniquí de piedra.
local function dummy(): Model
	local model = Instance.new("Model")
	for _, piece in
		{
			{ "Left Leg", Vector3.new(0.95, 2, 1), Vector3.new(-0.5, 1, 0) },
			{ "Right Leg", Vector3.new(0.95, 2, 1), Vector3.new(0.5, 1, 0) },
			{ "Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0) },
			{ "Left Arm", Vector3.new(0.95, 2, 1), Vector3.new(-1.5, 3, 0) },
			{ "Right Arm", Vector3.new(0.95, 2, 1), Vector3.new(1.5, 3, 0) },
			{ "Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0) },
		} :: { { any } }
	do
		local part = Make.part(model, piece[2], CFrame.new(piece[3]), STONE, { Material = Enum.Material.Slate })
		part.Name = piece[1]
	end
	model.PrimaryPart = model:FindFirstChild("Torso") :: BasePart
	return model
end

-- Un brazo en alto, un poco hacia fuera.
local function raised(side: number): CFrame
	return CFrame.Angles(0, 0, side * 0.32) * CFrame.Angles(math.pi, 0, 0)
end

-- Lo planta en su pedestal: quieto, sin física, con los pies en la piedra y la corona roja.
local function plant(mark: BasePart, model: Model, place: number)
	-- La primera, con los dos brazos en alto; a sus lados, cada una levanta el de fuera.
	assemble(
		model,
		{
			RightShoulder = if place ~= 3 then raised(-1) else nil,
			LeftShoulder = if place ~= 2 then raised(1) else nil,
		} :: { [string]: CFrame }
	)
	model:ScaleTo(SIZE)
	local sole = math.huge
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			item.CastShadow = false -- la sombra costaría tanto como la propia estatua
			if string.find(item.Name, "Foot") or string.find(item.Name, "Leg") then
				sole = math.min(sole, item.Position.Y - item.Size.Y / 2)
			end
		elseif item:IsA("LuaSourceContainer") then
			item:Destroy()
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.EvaluateStateMachine = false
		end
	end
	local pivot = model:GetPivot()
	model:PivotTo(mark.CFrame * CFrame.new(-pivot.X, mark.Size.Y / 2 - sole, -pivot.Z) * pivot)
	model.Name = "Estatua"
	model.Parent = mark
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		CrownView.fix(model, head, "Red", SIZE)
	end
end

local function sculpt(mark: BasePart, place: number)
	local statue: Statue = statues[mark] or {}
	statues[mark] = statue
	local entry = winner(place)
	local id = if entry then entry.Id else 0
	if statue.Id == id then
		return
	end
	statue.Id = id
	local loaded = avatar(id)
	local model = loaded or dummy()
	if statue.Id ~= id or not mark.Parent then
		model:Destroy() -- mientras se cargaba ha cambiado quién va aquí
		return
	end
	if statue.Model then
		statue.Model:Destroy()
	end
	statue.Model = model
	plant(mark, model, place)
	if id > 0 and not loaded then
		-- Mala conexión: de momento, un maniquí. Dentro de un rato lo pide otra vez
		task.wait(60)
		if statue.Id == id and statues[mark] == statue then
			statue.Id = nil
			sculpt(mark, place)
		end
	end
end

-- Arranque ------------------------------------------------------------------------------------------

local function show(mark: Instance)
	local what = mark:GetAttribute("Fama")
	if not mark:IsA("BasePart") or type(what) ~= "string" then
		return
	end
	if what == "Statue" then
		task.spawn(sculpt, mark, mark:GetAttribute("Place") :: number)
		return
	end
	local old = mark:FindFirstChild("Fama")
	local gui = make("SurfaceGui", {
		Name = "Fama",
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = SCALE,
		LightInfluence = 0.2,
		-- Lo que solo está dentro del Salón no se dibuja desde lejos.
		MaxDistance = if what == "Top" or what == "Title" then 600 else 150,
		ClipsDescendants = true,
	})
	paint[what](gui, mark.Size.X * SCALE, mark.Size.Y * SCALE, mark:GetAttribute("Place") :: number? or 0)
	gui.Parent = mark
	if old then
		old:Destroy()
	end
end

local function refresh()
	for _, mark in CollectionService:GetTagged(TAG) do
		show(mark)
	end
end

function HallView.start()
	local board = ReplicatedStorage:WaitForChild(GameConfig.Folders.State):WaitForChild("Champions") :: StringValue
	local function read()
		if board.Value ~= "" then
			lists = HttpService:JSONDecode(board.Value)
		end
		refresh()
	end
	board.Changed:Connect(read)
	player:GetAttributeChangedSignal("Wins"):Connect(refresh)
	CollectionService:GetInstanceAddedSignal(TAG):Connect(show)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(mark)
		local statue = statues[mark :: BasePart]
		if statue and statue.Model then
			statue.Model:Destroy()
		end
		statues[mark :: BasePart] = nil
	end)
	read()
end

return HallView
