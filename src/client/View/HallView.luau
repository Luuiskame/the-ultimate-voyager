--!strict
-- Los monumentos del lobby: la tabla de las 10 personas con más victorias, las estatuas de las tres primeras, con su
-- avatar y la corona roja puesta, y el Salón de la Fama, con quienes pasaron el juego antes que nadie.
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
type Lists = { Top: { Entry }?, First: { Entry }? } -- sin Top: todavía no se ha podido leer
type Statue = { Id: number?, Model: Model? } -- Id = de quién es, o de quién va a ser

local TAG = "Fama"
local SCALE = 20 -- píxeles de cartel por cada stud
local SIZE = 2 -- cuántas veces más grandes que una persona son las estatuas
local STONE = Color3.fromRGB(150, 150, 156)
local INK, MAROON = Color3.fromRGB(32, 36, 44), Color3.fromRGB(92, 34, 46)
local PAPER = Color3.fromRGB(238, 230, 210)
local RED, GOLD = Color3.fromRGB(196, 38, 52), Color3.fromRGB(226, 182, 84)
local CROWNS: { [string]: TrophyConfig.Trophy } = {}
for _, trophy in TrophyConfig do
	CROWNS[trophy.Id] = trophy
end
-- En qué orden se dibuja un cartel (ZIndex). Con lo que se parece junto, son la mitad de dibujos.
local LAYER = { Paper = 1, Frame = 2, Face = 3, Gem = 4, Band = 5, Number = 6, Text = 7 }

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

local paint: { [string]: (SurfaceGui, number, number) -> () } = {}

-- El título de la tabla, entre dos coronas.
function paint.Title(gui, width, height)
	write(gui, `TOP {HallConfig.Top}`, 0, height * 0.06, width, height * 0.88, { TextColor3 = PAPER })
	for _, side in { -1, 1 } do
		crown(gui, "Red", width / 2 + side * width * 0.38, height * 0.76, height * 0.9)
	end
end

-- La tabla, en dos columnas, y abajo lo tuyo.
function paint.Top(gui, width, height)
	plain(gui, 0, 0, width, height, PAPER).ZIndex = LAYER.Paper
	local rule = `Los {HallConfig.Top} con más victorias llevan la corona roja`
	write(gui, rule, 20, 8, width - 40, 34, { TextColor3 = MAROON })
	local entries = lists.Top
	if not entries then
		write(gui, "Buscando a los mejores...", 20, height / 2 - 20, width - 40, 40, {})
		return
	end
	local top, foot, rows = 50, 60, math.ceil(HallConfig.Top / 2)
	local column, row = (width - 24) / 2, (height - top - foot) / rows
	for index = 1, HallConfig.Top do
		local entry = entries[index]
		local x = 12 + (if index > rows then column else 0)
		local y = top + (index - 1) % rows * row
		if entry and entry.Id == player.UserId then
			plain(gui, x, y, column - 8, row - 4, GOLD, 0.55)
		end
		local size = row - 20
		write(gui, tostring(index), x, y + 10, 46, row - 20, {
			FontFace = Kit.NumberFont,
			TextColor3 = if index <= 3 then RED else INK,
			ZIndex = LAYER.Number,
		})
		Kit.corner(100).Parent = face(gui, entry, x + 54, y + 14, size, INK, 0.85)
		crown(gui, "Red", x + 54 + size / 2, y + 20, size * 0.72, not entry)
		local left = x + 54 + size + 12
		local room = column - 8 - (left - x) - 6
		write(gui, if entry then entry.Name else "Libre", left, y + 8, room, row * 0.52, {
			TextTransparency = if entry then 0 else 0.6,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		if entry then
			write(gui, victories(entry.Wins or 0), left, y + 8 + row * 0.52, room, row * 0.34, {
				TextColor3 = RED,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
		end
	end

	local wins = player:GetAttribute("Wins") :: number?
	local mine = ""
	if wins then
		local place = placeOf(entries, player.UserId)
		mine = `Tú: {victories(wins)}. `
		if place then
			mine ..= `Vas en el puesto {place}`
		elseif #entries < HallConfig.Top then
			mine ..= "Pasa el juego y la corona roja es tuya"
		else
			local left = (entries[#entries].Wins or 0) + 1 - wins -- los empates los gana quien llegó antes
			mine ..= if left == 1 then "Te falta una para la corona roja" else `Te faltan {left} para la corona roja`
		end
	end
	local band = foot - 6
	plain(gui, 0, height - band, width, band, MAROON)
	write(gui, mine, 20, height - band + 10, width - 40, band - 20, { TextColor3 = Kit.Colors.White })
end

-- El Salón de la Fama: diez retratos en la pared.
function paint.First(gui, width, height)
	write(gui, "Los primeros en pasar el juego", 20, 34, width - 40, 50, { TextColor3 = GOLD })
	local entries = lists.First or {}
	local top = 130
	local margin = 20 -- de lado, las columnas del templo tapan los bordes
	local column, row = (width - margin * 2) / 5, (height - top) / 2
	local size = math.min(column - 28, row - 78)
	for index = 1, HallConfig.First do
		local entry = entries[index]
		local x = margin + (index - 1) % 5 * column
		local y = top + (index - 1) // 5 * row + 18
		local left = x + (column - size) / 2
		plain(gui, left - 6, y - 6, size + 12, size + 12, GOLD, if entry then 0 else 0.6)
		face(gui, entry, left, y, size, Kit.Colors.InkSoft)
		if entry then
			local red = lists.Top and placeOf(lists.Top, entry.Id)
			crown(gui, if red then "Red" else "Gold", x + column / 2, y + 8, size * 0.6)
		end
		write(gui, if entry then entry.Name else vacant(), x + 6, y + size + 8, column - 12, 28, {
			TextColor3 = Kit.Colors.White,
			TextTransparency = if entry then 0 else 0.6,
		})
		if entry then
			local day = DateTime.fromUnixTimestamp(entry.At or 0):FormatLocalTime("D MMM YYYY", "es-es")
			write(gui, day, x + 6, y + size + 36, column - 12, 22, { TextColor3 = GOLD })
		end
	end
end

-- Los nombres de las tres estatuas, en la piedra del arco: la segunda queda a la izquierda.
function paint.Names(gui, width, height)
	local column = width / 3
	for spot, place in { 2, 1, 3 } do
		local entry = winner(place)
		local x = (spot - 1) * column + 10
		write(gui, if entry then entry.Name else vacant(), x, height * 0.08, column - 20, height * 0.5, {
			TextColor3 = Kit.Colors.White,
			TextTransparency = if entry then 0 else 0.5,
		})
		if entry then
			write(gui, `{place}.º · {victories(entry.Wins or 0)}`, x, height * 0.58, column - 20, height * 0.34, {
				TextColor3 = GOLD,
			})
		end
	end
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
		MaxDistance = 600,
		ClipsDescendants = true,
	})
	paint[what](gui, mark.Size.X * SCALE, mark.Size.Y * SCALE)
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
