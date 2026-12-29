--!strict
-- La cara del jefe de la isla en un aro rojo: encima de donde está o, si no se ve, en el borde de la pantalla, señalando hacia
-- allá. Es opcional, así que no ocupa el sitio del objetivo; pero que nadie se marche sin saber que lo hay. Quién es y dónde
-- está lo dice el servidor (State.Quarry y State.QuarryKind, desde server/Services/Voyage).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Input = require(script.Parent.Parent.Controllers.Input)
local AimUi = require(script.Parent.AimUi)
local Edge = require(script.Parent.Edge)
local Kit = require(script.Parent.Kit)
local Portrait = require(script.Parent.Portrait)

local player = Players.LocalPlayer
local make, label = Kit.make, Kit.label
local RED = Color3.fromRGB(222, 72, 62)
local FACE = 46
local STUDS = 3.5 -- lo que mide un metro
local NEAR = 66 -- a menos studs ya está en su guarida: sobra
local LIFT = Vector3.new(0, 11, 0)

local HuntUi = {}
HuntUi.Marker = nil :: Frame? -- para que las caras de los compañeros no se le pongan encima (Ui/MateUi)

function HuntUi.start()
	local screen = Kit.screen("Presa", 7, true)
	local frame: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(FACE, FACE),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	})
	Kit.scaled(frame, 0.75, 1.15)
	HuntUi.Marker = frame
	-- La punta va detrás de la cara: un cuadrado girado, que asoma por donde queda él
	local tip: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = RED,
		BorderSizePixel = 0,
		Parent = frame,
	}, { Kit.stroke(Kit.Colors.Ink, 1.5, 0.3) })
	local plate, face = Portrait.create(FACE, { BackgroundColor3 = Kit.Colors.InkSoft, ZIndex = 2, Parent = frame })
	face.ZIndex = 3
	local ring = plate:FindFirstChildOfClass("UIStroke") :: UIStroke
	ring.Color, ring.Thickness, ring.Transparency = RED, 3, 0
	local name = label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -5),
		Size = UDim2.fromOffset(220, 20),
		TextSize = 17,
		TextColor3 = Color3.fromRGB(255, 156, 140),
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 2,
		Parent = frame,
	})
	local meters = label({
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 3),
		Size = UDim2.fromOffset(80, 18),
		FontFace = Kit.NumberFont,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 2,
		Parent = frame,
	})

	local state = ReplicatedStorage:WaitForChild(GameConfig.Folders.State)
	local shown = ""
	local aside = Vector2.zero -- cuánto se aparta ahora mismo
	RunService:BindToRenderStep("Presa", Enum.RenderPriority.Last.Value + 3, function(dt)
		local at, kind = state:GetAttribute("Quarry"), state:GetAttribute("QuarryKind")
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local species = if type(kind) == "string" then MonsterConfig.Species[kind] else nil
		if
			typeof(at) ~= "Vector3"
			or not species
			or not root
			or player:GetAttribute("InVoyage") ~= true
			or Input.MenuOpen
			or CameraController.Scene > 0
			or (at - root.Position).Magnitude < NEAR
		then
			frame.Visible = false
			return
		end
		if kind ~= shown then
			shown = kind :: string
			name.Text = species.Variants[#species.Variants].Name
			Portrait.set(face, name.Text)
		end
		local fresh = not frame.Visible
		frame.Visible = true
		local spot = Edge.find(screen, at + LIFT)
		local side = frame.AbsoluteSize.X / 2 + 5
		local above = if spot.Inside then side + name.AbsoluteSize.Y + 4 else side -- con el nombre encima
		local wanted = Edge.dodge(screen, spot.Place, side, above, side * 1.9)
		local marker = AimUi.Marker
		if marker and marker.Visible then
			-- Manda la flecha del objetivo: él se corre a lo largo del borde, hacia el centro
			local other = marker.AbsolutePosition + marker.AbsoluteSize / 2 - screen.AbsolutePosition
			if (wanted - other).Magnitude < side * 2.1 then
				local middle = screen.AbsoluteSize / 2
				local along = if math.abs(spot.Way.X) > math.abs(spot.Way.Y)
					then Vector2.new(0, if wanted.Y > middle.Y then -1 else 1)
					else Vector2.new(if wanted.X > middle.X then -1 else 1, 0)
				wanted = other + along * side * 2.15
			end
		end
		local apart = wanted - spot.Place
		aside = if fresh then apart else aside:Lerp(apart, 1 - math.exp(-14 * dt))
		local place = spot.Place + aside
		frame.Position = UDim2.fromOffset(place.X, place.Y)
		name.Visible = spot.Inside
		tip.Visible = not spot.Inside
		if not spot.Inside then
			tip.Rotation = math.deg(math.atan2(spot.Way.Y, spot.Way.X)) + 45
			local out = spot.Way * 0.42
			tip.Position = UDim2.fromScale(0.5 + out.X, 0.5 + out.Y)
		end
		meters.Text = `{math.floor((at - root.Position).Magnitude / STUDS)} m`
	end)
end

return HuntUi
