--!strict
-- Las dos franjas negras de las escenas: entran y salen con la cámara (ver CameraController.stage). Van por detrás del resto
-- de la pantalla, así que no tapan los diálogos. Mientras dura una escena se esconden la vida, las armas y la mira; los
-- controles táctiles se quedan, porque se puede seguir jugando.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Kit = require(script.Parent.Kit)

local CineUi = {}

local TALL = 0.11 -- de la altura de la pantalla
local HIDDEN = { "Hud", "Ayuda", "Mira", "Rumbo" }

function CineUi.start()
	local screen = Kit.screen("Cine", -20, true)
	screen.Enabled = false
	local bars: { Frame } = {}
	for index = 1, 2 do
		local top = index == 1
		table.insert(
			bars,
			Kit.make("Frame", {
				AnchorPoint = Vector2.new(0, if top then 0 else 1),
				Position = UDim2.fromScale(0, if top then 0 else 1),
				Size = UDim2.fromScale(1, 0),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BorderSizePixel = 0,
				Parent = screen,
			}) :: Frame
		)
	end
	local shown, quiet = 0, false
	RunService:BindToRenderStep("Cine", Enum.RenderPriority.Last.Value, function()
		local wanted = CameraController.Scene
		if wanted == shown then
			return
		end
		shown = wanted
		screen.Enabled = shown > 0
		for _, bar in bars do
			bar.Size = UDim2.fromScale(1, TALL * shown)
		end
		if quiet ~= (shown > 0.4) then
			quiet = not quiet
			for _, name in HIDDEN do
				local gui = Players.LocalPlayer.PlayerGui:FindFirstChild(name)
				if gui and gui:IsA("ScreenGui") then
					gui.Enabled = not quiet
				end
			end
		end
	end)
end

return CineUi
