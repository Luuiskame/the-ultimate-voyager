--!strict
-- Flecha grande arriba en el centro: hacia dónde queda la siguiente isla y a cuánto.
-- El rumbo lo pone la historia (State.Guide y State.GuideName, desde server/Services/Voyage).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Make = require(script.Parent.Parent.View.Make)
local Input = require(script.Parent.Parent.Controllers.Input)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)

local player = Players.LocalPlayer
local C = Kit.Colors
local rgb = Color3.fromRGB
local A = CFrame.Angles
local WEDGE = { Shape = Enum.PartType.Wedge } :: Make.Look

local GuideUi = {}

-- Flecha tumbada que mira hacia -Z: palo y punta (dos cuñas espalda con espalda).
local function shape(parent: Model, grow: number, height: number, color: Color3): { BasePart }
	local half, head = 1.5 + grow, 2 + grow * 1.6
	local tip = CFrame.new(0, height, -0.9 - grow * 0.35)
	return {
		Make.part(
			parent,
			Vector3.new(1.35 + grow * 2, 0.5, 2.1 + grow),
			CFrame.new(0, height, 1.1 + grow * 0.5),
			color
		),
		Make.part(
			parent,
			Vector3.new(0.5, half, head),
			tip * CFrame.new(half / 2, 0, 0) * A(0, 0, -math.pi / 2),
			color,
			WEDGE
		),
		Make.part(
			parent,
			Vector3.new(0.5, half, head),
			tip * CFrame.new(-half / 2, 0, 0) * A(0, 0, math.pi / 2),
			color,
			WEDGE
		),
	}
end

function GuideUi.start()
	local screen = Kit.screen("Rumbo", 9)
	local holder = Kit.make("Frame", {
		Name = "Guia",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 56),
		Size = UDim2.fromOffset(300, 116),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	})
	local fit = Kit.scaled(holder)
	Hud.Guide = holder
	Kit.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(150, 45),
		Size = UDim2.fromOffset(88, 88),
		BackgroundColor3 = C.Ink,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Parent = holder,
	}, { Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), Kit.stroke(C.White, 1.5, 0.45) })
	local view: ViewportFrame = Kit.make("ViewportFrame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(150, 92),
		BackgroundTransparency = 1,
		Ambient = rgb(200, 200, 215),
		LightColor = rgb(255, 255, 255),
		LightDirection = Vector3.new(-0.5, -1, -0.6),
		Parent = holder,
	})
	local text = Kit.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.new(1, 0, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextSize = 18,
		Outline = 2,
		Parent = holder,
	})
	local arrow = Instance.new("Model")
	shape(arrow, 0.24, -0.3, C.Ink) -- borde oscuro, como el resto de la interfaz
	local face = shape(arrow, 0, 0.1, C.Yellow)
	arrow.WorldPivot = CFrame.identity
	arrow.Parent = view
	local camera = Instance.new("Camera")
	camera.FieldOfView = 34
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 6, 5.4), Vector3.new(0, 0, 0.1))
	camera.Parent = view
	view.CurrentCamera = camera

	local state = ReplicatedStorage:WaitForChild("State")
	RunService.RenderStepped:Connect(function()
		local target = state:GetAttribute("Guide")
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local sailing = player:GetAttribute("InVoyage") == true
		-- Es para navegar: en tierra confundiría, porque ahí lo que toca lo dice la marca del objetivo.
		local aboard = root ~= nil and (root:GetAttribute("OnBoat") == true or root:GetAttribute("Helm") == true)
		if typeof(target) ~= "Vector3" or not root or not sailing or not aboard or Input.MenuOpen then
			holder.Visible = false
			return
		end
		holder.Visible = true
		-- Justo debajo del objetivo, que cambia de tamaño con la pantalla.
		holder.Position = UDim2.new(0.5, 0, 0, 8 + 48 * Kit.baseScale(fit))
		local away = (target - root.Position) * Vector3.new(1, 0, 1)
		local look = Workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if away.Magnitude > 1 and look.Magnitude > 0.01 then
			local ahead = CFrame.lookAlong(Vector3.zero, look):VectorToObjectSpace(away.Unit)
			local nudge = math.abs(math.sin(os.clock() * 3)) * 0.3
			arrow:PivotTo(CFrame.lookAlong(ahead * nudge, ahead))
			-- De frente al rumbo se pone verde: vas bien.
			local color = C.Orange:Lerp(C.Green, math.clamp(-ahead.Z * 2 - 0.8, 0, 1))
			for _, part in face do
				part.Color = color
			end
		end
		text.Text =
			`{state:GetAttribute("GuideName") or ""}  <font color="#FFCB48">{math.floor(away.Magnitude / 3.5)} m</font>`
	end)
end

return GuideUi
