--!strict
-- Cortina de viaje. Al zarpar, cada tripulación se va a su propio servidor (server/Services/Travel):
-- esto tapa la salida, viaja con el jugador mientras carga y se abre cuando ya hay isla que pisar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Input = require(script.Parent.Parent.Controllers.Input)
local Icons = require(script.Parent.Icons)
local Kit = require(script.Parent.Kit)

local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local make = Kit.make

local TravelUi = {}

local PATIENCE = 40 -- pase lo que pase, la cortina no se queda más de esto

type Curtain = {
	Gui: ScreenGui,
	Group: CanvasGroup,
	Boat: Frame,
	Waves: { Frame },
	Title: TextLabel,
	Text: TextLabel,
}
local curtain: Curtain? = nil
local shownAt = 0

local TEXTS: { [string]: { string } } = {
	Mar = { "Setting sail!", "A whole sea just for your crew" },
	Puerto = { "Back to port", "The lobby is just past the next wave" },
	Llegada = { "Sea ahoy!", "Getting the island ready..." },
	Entrada = { "All aboard!", "Getting the port ready..." },
}

local function build(kind: string): Curtain
	local words = TEXTS[kind] or TEXTS.Mar
	local gui = Kit.screen("Viaje", 100, true)
	local group = make("CanvasGroup", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	-- El cielo va en su propio marco: puesto en el grupo, el degradado teñiría también el barco y las letras.
	make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = rgb(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = group,
	}, {
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(rgb(74, 128, 170), rgb(168, 194, 212)),
		}),
	})
	local boat = Icons.create("Boat", 150, {
		AnchorPoint = Vector2.new(0.5, 0.86),
		Position = UDim2.fromScale(0.5, 0.66),
		Parent = group,
	})
	-- Dos filas de olas redondas; la de delante, más oscura.
	local waves: { Frame } = {}
	for depth = 1, 2 do
		local color = if depth == 1 then rgb(22, 96, 112) else rgb(8, 66, 82)
		local line = make("Frame", {
			Position = UDim2.fromScale(0, 0.6 + depth * 0.05),
			Size = UDim2.fromScale(1, 0.5),
			BackgroundTransparency = 1,
			ZIndex = depth + 1,
			Parent = group,
		})
		make("Frame", {
			Position = UDim2.fromScale(-0.1, 0.09),
			Size = UDim2.fromScale(1.2, 1),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = line,
		})
		for index = 0, 9 do
			make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(-0.05 + index * 0.122, 0.1),
				Size = UDim2.fromScale(0.13, 0.17),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Parent = line,
			}, { make("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		table.insert(waves, line)
	end
	local title = Kit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.24),
		Size = UDim2.fromScale(1, 0.14),
		Text = words[1],
		TextSize = 74,
		FontFace = Kit.NumberFont,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 4,
		ZIndex = 5,
		Parent = group,
	})
	local text = Kit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.35),
		Size = UDim2.fromScale(1, 0.08),
		Text = words[2],
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 2.4,
		ZIndex = 5,
		Parent = group,
	})
	for _, item in { boat, title, text } do
		make("UIScale", { Scale = Kit.fit(0.5, 1.2), Parent = item })
	end
	return { Gui = gui, Group = group, Boat = boat, Waves = waves, Title = title, Text = text }
end

local function show(kind: string, instant: boolean?)
	if curtain then
		curtain.Gui:Destroy()
	end
	local made = build(kind)
	curtain = made
	shownAt = os.clock()
	Input.setMenu("Viaje", true)
	if not instant then
		made.Group.GroupTransparency = 1
		Kit.tween(made.Group, 0.35, { GroupTransparency = 0 })
	end
	local state = ReplicatedStorage:FindFirstChild("State")
	local leaving = kind == "Mar" or kind == "Puerto"
	if leaving and state and state:GetAttribute("Role") ~= "Both" then
		-- La misma cortina acompaña mientras Roblox abre el otro servidor.
		local copy = made.Gui:Clone()
		local group = copy:FindFirstChildOfClass("CanvasGroup")
		if group then
			group.GroupTransparency = 0
		end
		TeleportService:SetTeleportGui(copy :: any)
	end
end

local function hide()
	local old = curtain
	if not old then
		return
	end
	curtain = nil
	Input.setMenu("Viaje", false)
	Kit.tween(old.Group, 0.5, { GroupTransparency = 1 })
	task.delay(0.55, function()
		old.Gui:Destroy()
	end)
end

-- ¿Está puesta? (tapa todo lo demás: lo que no se puede perder, que espere)
function TravelUi.isUp(): boolean
	return curtain ~= nil
end

-- ¿Ya está de pie en alguna parte?
local function landed(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if player:GetAttribute("Traveling") ~= nil then
		return false
	end
	-- Quien vuelve a entrar sin vidas se queda mirando: no pisa nada.
	return player:GetAttribute("Out") == true
		or humanoid ~= nil and humanoid.Health > 0 and humanoid.FloorMaterial ~= Enum.Material.Air
end

function TravelUi.start()
	local arrived = TeleportService:GetArrivingTeleportGui()
	if arrived then
		arrived:Destroy()
	end
	local state = ReplicatedStorage:WaitForChild("State")
	-- Tapa la carga del mapa hasta que haya suelo que pisar.
	show(if state:GetAttribute("Role") == "Voyage" then "Llegada" else "Entrada", true)
	player:GetAttributeChangedSignal("Traveling"):Connect(function()
		local to = player:GetAttribute("Traveling")
		if type(to) == "string" then
			show(to)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local now = curtain
		if not now then
			return
		end
		local t = os.clock()
		now.Boat.Rotation = math.sin(t * 1.7) * 7
		now.Boat.Position = UDim2.fromScale(0.5 + math.sin(t * 0.6) * 0.03, 0.66 + math.sin(t * 2.1) * 0.012)
		for depth, line in now.Waves do
			line.Position = UDim2.fromScale(math.sin(t * (0.9 + depth * 0.3)) * 0.03, 0.6 + depth * 0.05)
		end
		if t - shownAt > 1 and landed() or t - shownAt > PATIENCE then
			hide()
		end
	end)
end

return TravelUi
