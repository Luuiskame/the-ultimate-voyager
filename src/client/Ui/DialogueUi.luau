--!strict
-- Diálogos cortos que no frenan el juego: aparecen abajo, se escriben solos y pasan solos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.Net)
local StoryConfig = require(ReplicatedStorage.Shared.Config.StoryConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Touch = require(script.Parent.Parent.Controllers.Touch)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)

type Line = StoryConfig.Line

local FACES: { [string]: string } = {
	["Abuela Marea"] = "👵",
	["Farero Lucio"] = "🧔",
	["Tragamares"] = "🐋",
}

local DialogueUi = {}
local queue: { Line } = {}
local running = false

local BOTTOM = 128
local WIDTH, HEIGHT = 640, 104

local panel: Frame
local fit: UIScale
local face: TextLabel
local plate: Frame
local name: TextLabel
local text: TextLabel

local function speak(line: Line)
	local color = StoryConfig.Speakers[line.Who] or Kit.Colors.Teal
	plate.BackgroundColor3 = color
	face.Text = FACES[line.Who] or "💬"
	name.Text = line.Who
	name.TextColor3 = color
	text.Text = line.Text
	text.MaxVisibleGraphemes = 0
	local total = utf8.len(line.Text) or #line.Text
	local villain = line.Who == StoryConfig.Villain
	if villain then
		Audio.play("Tragamares", nil, 0.35, 1.25)
	end
	local shown, beat = 0, 0
	while shown < total do
		shown = math.min(shown + 2, total)
		text.MaxVisibleGraphemes = shown
		beat += 1
		if beat % 2 == 0 and not villain then
			Audio.play("Click", nil, 0.16, 1.5 + (shown % 5) * 0.08)
		end
		task.wait(0.034)
	end
	task.wait(1.5 + total * 0.028)
end

local function run()
	if running then
		return
	end
	running = true
	panel.Visible = true
	local goal = 1
	fit.Scale = 0.5
	Kit.tween(fit, 0.3, { Scale = goal }, Enum.EasingStyle.Back)
	while #queue > 0 do
		speak(table.remove(queue, 1) :: Line)
	end
	Kit.tween(fit, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.2)
	panel.Visible = false
	running = false
	if #queue > 0 then
		task.spawn(run)
	end
end

function DialogueUi.start()
	local screen = Kit.screen("Dialogo", 15)
	local holder = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -BOTTOM),
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
		BackgroundTransparency = 1,
		Parent = screen,
	})
	local holderScale = Kit.scaled(holder)
	panel = Kit.panel({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		Parent = holder,
	})
	fit = Kit.make("UIScale", { Parent = panel })
	plate = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.fromOffset(76, 76),
		BorderSizePixel = 0,
		Parent = panel,
	}, { Kit.corner(38), Kit.stroke(Kit.Colors.White, 1.5, 0.3) })
	face = Kit.label({
		Size = UDim2.fromScale(1, 1),
		TextSize = 48,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = plate,
	})
	name = Kit.label({
		Position = UDim2.fromOffset(106, 10),
		Size = UDim2.new(1, -120, 0, 24),
		TextSize = 18,
		Parent = panel,
	})
	text = Kit.label({
		Position = UDim2.fromOffset(106, 36),
		Size = UDim2.new(1, -122, 1, -44),
		TextSize = 21,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		FontFace = Kit.BodyFont,
		Parent = panel,
	})
	RunService.RenderStepped:Connect(function()
		if not panel.Visible then
			return
		end
		-- En táctil se corre a la izquierda (y si hace falta se estrecha): a la derecha están los botones.
		local scale = holderScale.Scale
		local free = screen.AbsoluteSize.X - Touch.edge()
		local width = math.min(WIDTH, (free - 8) / scale)
		holder.Size = UDim2.fromOffset(width, HEIGHT)
		holder.Position = UDim2.new(
			0,
			math.min(screen.AbsoluteSize.X / 2, free - width * scale / 2),
			1,
			-math.max(BOTTOM, Hud.bottomEdge() + 10)
		)
	end)
	Net.event("Dialogue").OnClientEvent:Connect(function(lines: { Line })
		for _, line in lines do
			table.insert(queue, line)
		end
		task.spawn(run)
	end)
end

return DialogueUi
