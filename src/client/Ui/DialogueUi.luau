--!strict
-- Diálogos cortos que no frenan el juego: aparecen abajo, se escriben solos y pasan solos.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(ReplicatedStorage.Shared.Net)
local StoryConfig = require(ReplicatedStorage.Shared.Config.StoryConfig)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Input = require(script.Parent.Parent.Controllers.Input)
local Bosses = require(script.Parent.Parent.View.Bosses)
local NpcView = require(script.Parent.Parent.View.NpcView)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)
local Portrait = require(script.Parent.Portrait)
local Thumbs = require(script.Parent.Thumbs)

type Line = StoryConfig.Line

local DialogueUi = {}
local queue: { Line } = {}
local running = false
local cut = false -- lo que se esté diciendo se deja a medias: lo que viene va con una escena

local BOTTOM = 128
local WIDTH, HEIGHT = 640, 104
-- En un teléfono va abajo, entre la palanca y los botones: así no tapa ni al personaje ni la mira.
type Shape = { Height: number, Face: number, Left: number, Top: number, Text: number }
local WIDE: Shape = { Height = HEIGHT, Face = 76, Left = 106, Top = 10, Text = 21 }
local NARROW: Shape = { Height = 114, Face = 58, Left = 84, Top = 7, Text = 19 }

local panel: Frame
local fit: UIScale
local face: ViewportFrame
local plate: Frame
local name: TextLabel
local text: TextLabel

local function speak(line: Line)
	cut = false
	local color = StoryConfig.Speakers[line.Who] or Kit.Colors.Teal
	plate.BackgroundColor3 = color:Lerp(Kit.Colors.Ink, 0.45)
	Portrait.set(face, line.Who)
	name.Text = line.Who
	name.TextColor3 = color
	text.Text = line.Text
	text.MaxVisibleGraphemes = 0
	local total = utf8.len(line.Text) or #line.Text
	local villain = line.Who == StoryConfig.Villain
	local boss = Portrait.boss(line.Who)
	local skin = if boss then Bosses.Skins[boss] else nil
	if skin then
		Audio.play(skin.Voice, nil, 0.4, skin.Pitch)
	elseif villain then
		Audio.play("Tragamares", nil, 0.35, 1.25)
	elseif line.Who == StoryConfig.Queen then
		Audio.play("Piojeza", nil, 0.5, 1.2)
	elseif line.Who == StoryConfig.Shadow then
		Audio.play("Piojeza", nil, 0.4, 0.75) -- se la oye desde dentro
	end
	NpcView.talk(line.Who, total * 0.017 + 0.6)
	local shown, beat, began = 0, 0, os.clock()
	while shown < total and not cut do
		shown = math.min(math.floor((os.clock() - began) * 59) + 2, total) -- por tiempo: a pocos cuadros por segundo tarda lo mismo
		text.MaxVisibleGraphemes = shown
		beat += 1
		if beat % 2 == 0 and not villain then
			Audio.play("Click", nil, 0.16, 1.5 + (shown % 5) * 0.08)
		end
		face.Rotation = math.sin(beat * 0.9) * 2.5 -- cabecea mientras habla
		task.wait(0.034)
	end
	face.Rotation = 0
	local ends = os.clock() + 1.5 + total * 0.028
	while os.clock() < ends and not cut do
		task.wait()
	end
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
		local ok, problem = pcall(speak, table.remove(queue, 1) :: Line)
		if not ok then
			warn(`[Diálogo] {problem}`)
		end
	end
	Kit.tween(fit, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.2)
	panel.Visible = false
	running = false
	if #queue > 0 then
		task.spawn(run)
	end
end

-- ¿Queda algo por decir?
function DialogueUi.busy(): boolean
	return running or #queue > 0
end

-- Cuántos píxeles ocupa desde abajo: 0 si no habla nadie.
function DialogueUi.edge(): number
	if not panel or not panel.Visible then
		return 0
	end
	local screen = panel:FindFirstAncestorWhichIsA("ScreenGui") :: ScreenGui
	return screen.AbsolutePosition.Y + screen.AbsoluteSize.Y - panel.AbsolutePosition.Y
end

function DialogueUi.start()
	local screen = Kit.screen("Dialogo", 15)
	local holder = Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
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
	Kit.Solid[panel] = "Encima"
	fit = Kit.make("UIScale", { Parent = panel })
	plate, face = Portrait.create(WIDE.Face, { AnchorPoint = Vector2.new(0, 0.5), Parent = panel })
	name = Kit.label({ TextSize = 18, Parent = panel })
	text = Kit.label({
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		FontFace = Kit.BodyFont,
		Parent = panel,
	})
	local function shape(to: Shape)
		plate.Size = UDim2.fromOffset(to.Face, to.Face)
		plate.Position = UDim2.new(0, (to.Left - to.Face) / 2, 0.5, 0)
		name.Position, name.Size = UDim2.fromOffset(to.Left, to.Top), UDim2.new(1, -to.Left - 14, 0, 24)
		text.Position, text.Size = UDim2.fromOffset(to.Left, to.Top + 25), UDim2.new(1, -to.Left - 12, 1, -to.Top - 30)
		text.TextSize = to.Text
	end
	local shaped: Shape? = nil
	RunService.RenderStepped:Connect(function()
		if not panel.Visible then
			return
		end
		local scale = holderScale.Scale
		local touch = Input.isTouch()
		local left = if touch then Thumbs.left() else 0
		local right = screen.AbsoluteSize.X - (if touch then Thumbs.right() else 0)
		local width = math.min(WIDTH, (right - left - 8) / scale)
		local wanted = if width < 560 then NARROW else WIDE
		if wanted ~= shaped then
			shaped = wanted
			shape(wanted)
		end
		holder.Size = UDim2.fromOffset(width, wanted.Height)
		-- En una escena no hay vida ni armas debajo: baja del todo, para no tapar a quien habla.
		local lift = math.max(if touch then 8 else BOTTOM, Hud.bottomEdge() + 10)
		lift += (12 - lift) * CameraController.Scene
		holder.Position = UDim2.new(
			0,
			math.clamp(screen.AbsoluteSize.X / 2, left + width * scale / 2, right - width * scale / 2),
			1,
			-lift
		)
	end)
	Net.event("Dialogue").OnClientEvent:Connect(function(lines: { Line }, now: boolean?)
		if now then
			table.clear(queue)
			cut = true
		end
		for _, line in lines do
			table.insert(queue, line)
		end
		task.spawn(run)
	end)
end

return DialogueUi
