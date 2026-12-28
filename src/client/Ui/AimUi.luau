--!strict
-- Lo que vive alrededor de la mira: cruz, marca de impacto, de dónde te pegan, viñeta de daño y la
-- flecha que señala el objetivo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local WeaponStats = require(ReplicatedStorage.Shared.WeaponStats)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Input = require(script.Parent.Parent.Controllers.Input)
local WeaponView = require(script.Parent.Parent.View.WeaponView)
local Kit = require(script.Parent.Kit)

local player = Players.LocalPlayer
local C = Kit.Colors
local make = Kit.make

local AimUi = {}

local screen: ScreenGui
local cross: { Frame } = {}
local dot: Frame
local hits: { Frame } = {}
local hitAt, hitCrit = -9, false
local bloom = 0
local lastSeq = 0

local function line(parent: Instance, size: Vector2, color: Color3): Frame
	return make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = parent,
	}, { Kit.corner(2), make("UIStroke", { Color = C.Ink, Thickness = 1.4, Transparency = 0.25 }) })
end

local function buildCross()
	for index = 1, 4 do
		cross[index] = line(screen, if index <= 2 then Vector2.new(11, 3) else Vector2.new(3, 11), C.White)
	end
	dot = line(screen, Vector2.new(4, 4), C.White)
	for index = 1, 4 do
		local mark = line(screen, Vector2.new(15, 3.5), C.White)
		mark.Rotation = if index % 2 == 0 then 45 else -45
		mark.Visible = false
		mark.ZIndex = 4
		hits[index] = mark
	end
end

local function stepCross(now: number, dt: number)
	local humanoid = Input.humanoid()
	local slot = humanoid and (humanoid:GetAttribute("Slot") :: number?) or 0
	local id = WeaponStats.idOfSlot(slot)
	local alive = humanoid ~= nil and humanoid.Health > 0
	local show = alive and not Input.MenuOpen and id ~= nil
	local stats = id and WeaponStats.base(id)
	local melee = stats ~= nil and stats.Kind == "Melee"
	local seq = humanoid and (humanoid:GetAttribute("Seq") :: number?) or 0
	if seq ~= lastSeq then
		lastSeq = seq
		bloom = math.min(bloom + (if stats then 3 + stats.Kick * 2.2 else 4), 26)
	end
	bloom *= math.exp(-9 * dt)
	local base = if stats and stats.Kind == "Hitscan" then 6 + stats.Spread * 3.2 else 9
	local gap = base + bloom
	local target = WeaponView.Target
	local prop = target ~= nil and MonsterConfig.Props[target.Def.Behavior] == true
	local color = if prop then C.Orange elseif target then C.Red else C.White
	local offsets =
		{ Vector2.new(-gap - 5, 0), Vector2.new(gap + 5, 0), Vector2.new(0, -gap - 5), Vector2.new(0, gap + 5) }
	for index, frame in cross do
		frame.Visible = show and not melee
		frame.Position = UDim2.new(0.5, offsets[index].X, 0.5, offsets[index].Y)
		frame.BackgroundColor3 = color
	end
	dot.Visible = show
	dot.Size = if melee then UDim2.fromOffset(9, 9) else UDim2.fromOffset(4, 4)
	dot.BackgroundColor3 = color

	local age = now - hitAt
	local life = if hitCrit then 0.28 else 0.18
	for index, mark in hits do
		mark.Visible = age < life
		if age < life then
			local t = age / life
			local reach = (if hitCrit then 19 else 14) + (1 - t) * 8
			local x = if index <= 2 then reach else -reach
			local y = if index == 1 or index == 4 then -reach else reach
			mark.Position = UDim2.new(0.5, x, 0.5, y)
			mark.Rotation = if x * y > 0 then 45 else -45
			mark.BackgroundColor3 = if hitCrit then C.Yellow else C.White
			mark.BackgroundTransparency = t * t
		end
	end
end

-- Daño recibido ------------------------------------------------------------------------------------

type Pain = { Frame: Frame, From: Vector3, Age: number }
local pains: { Pain } = {}
local edges: { Frame } = {}
local red = 0
local vignetteColor = C.Red

local function buildVignette()
	local spots = {
		{ UDim2.fromScale(0.16, 1), UDim2.fromScale(0, 0), 0 },
		{ UDim2.fromScale(0.16, 1), UDim2.fromScale(0.84, 0), 180 },
		{ UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0), 90 },
		{ UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.8), 270 },
	}
	for _, spot in spots do
		local frame = make("Frame", {
			Size = spot[1],
			Position = spot[2],
			BackgroundColor3 = C.Red,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 0,
			Parent = screen,
		}, { make("UIGradient", { Rotation = spot[3], Transparency = NumberSequence.new(0, 1) }) })
		table.insert(edges, frame)
	end
end

local function hurt(amount: number, from: Vector3?, kind: string)
	if kind == "Dodge" then
		Audio.play("Dash", nil, 0.6, 1.6)
		return
	end
	local strength = math.clamp(amount / 30, 0.25, 1)
	red = math.max(red, strength)
	vignetteColor = if kind == "Armor" then C.Blue elseif kind == "Burn" or kind == "Lava" then C.Orange else C.Red
	Audio.play(if kind == "Armor" then "Chaleco" else "Herido")
	CameraController.shake(0.25 + strength * 0.4)
	if from and kind ~= "Burn" and kind ~= "Lava" then
		local holder = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(330, 330),
			BackgroundTransparency = 1,
			Parent = screen,
		})
		make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(110, 10),
			BackgroundColor3 = vignetteColor,
			BorderSizePixel = 0,
			Parent = holder,
		}, { Kit.corner(5), make("UIStroke", { Color = C.Ink, Thickness = 2, Transparency = 0.4 }) })
		table.insert(pains, { Frame = holder, From = from, Age = 0 })
	end
end

local function stepPain(dt: number)
	red = math.max(red - dt * 1.5, 0)
	local humanoid = Input.humanoid()
	local ratio = if humanoid then humanoid.Health / math.max(humanoid.MaxHealth, 1) else 1
	-- Con poca vida queda un latido rojo suave.
	local low = if ratio > 0 and ratio < 0.28 then 0.22 + math.sin(os.clock() * 7) * 0.1 else 0
	local shown = math.max(red * 0.75, low)
	for _, frame in edges do
		frame.BackgroundTransparency = 1 - shown
		frame.BackgroundColor3 = if red > 0.02 then vignetteColor else C.Red
	end
	local look = CameraController.Aim
	for index = #pains, 1, -1 do
		local pain = pains[index]
		pain.Age += dt
		if pain.Age > 1 then
			pain.Frame:Destroy()
			table.remove(pains, index)
			continue
		end
		local side = look:PointToObjectSpace(pain.From)
		pain.Frame.Rotation = math.deg(math.atan2(side.X, -side.Z))
		local bar = pain.Frame:FindFirstChildOfClass("Frame") :: Frame
		bar.BackgroundTransparency = pain.Age ^ 2
	end
end

-- Flecha del objetivo -------------------------------------------------------------------------------

local marker: Frame
local arrow: TextLabel
local distanceText: TextLabel

local function buildMarker()
	marker = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(60, 60),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	})
	Kit.scaled(marker, 0.75, 1.2)
	arrow = Kit.label({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(40, 40),
		Text = "▼",
		TextSize = 32,
		TextColor3 = C.Yellow,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 3,
		Parent = marker,
	})
	distanceText = Kit.label({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromOffset(120, 20),
		TextSize = 18,
		FontFace = Kit.NumberFont,
		TextXAlignment = Enum.TextXAlignment.Center,
		Outline = 2,
		Parent = marker,
	})
end

-- Aparta la flecha de los paneles y botones que pisaría (Kit.Solid).
local function dodge(spot: Vector2): Vector2
	local x, y = spot.X, spot.Y
	local side = marker.AbsoluteSize.X / 2
	local above, below = side * 1.35, side * 0.8 -- los metros van encima de la punta
	for _ = 1, 5 do
		local moved = false
		for panel, way in Kit.Solid do
			local corner = panel.AbsolutePosition - screen.AbsolutePosition
			local far = corner + panel.AbsoluteSize
			local across = x > corner.X - side and x < far.X + side
			if panel.Visible and across and y > corner.Y - below and y < far.Y + above then
				moved = true
				if way == "Derecha" then
					x = far.X + side
				elseif way == "Izquierda" then
					x = corner.X - side
				elseif way == "Encima" then
					y = corner.Y - below
				else
					y = far.Y + above
				end
			end
		end
		if not moved then
			break
		end
	end
	return Vector2.new(x, y)
end

local aside = Vector2.zero -- cuánto se aparta ahora mismo

local function stepMarker(state: Instance, now: number, dt: number)
	local target = state:GetAttribute("Marker")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if typeof(target) ~= "Vector3" or not root or player:GetAttribute("InVoyage") ~= true or Input.MenuOpen then
		marker.Visible = false
		return
	end
	local point = target
	if state:GetAttribute("MarkerBoat") == true then
		local _, boat = SimWorld.getBoat()
		if not boat then
			marker.Visible = false
			return
		end
		point = boat.CFrame:PointToWorldSpace(target)
	end
	local distance = (point - root.Position).Magnitude
	if distance < 7 then
		marker.Visible = false
		return
	end
	local fresh = not marker.Visible
	marker.Visible = true
	-- En un teléfono con muesca, esta pantalla empieza antes que la que mide la cámara.
	local camera = Workspace.CurrentCamera
	local origin, size, view = screen.AbsolutePosition, screen.AbsoluteSize, camera.ViewportSize
	local spot = camera:WorldToScreenPoint(point)
	local x, y = spot.X - origin.X, spot.Y - origin.Y
	local center = size / 2
	local margin = Vector2.new((size.X - view.X) / 2 + view.X * 0.08, size.Y * 0.14)
	local inside = spot.Z > 0 and x > margin.X and x < size.X - margin.X and y > margin.Y and y < size.Y - margin.Y
	local place: Vector2, facing: Vector2
	if inside then
		place = Vector2.new(x, y - 22)
	else
		-- Fuera de pantalla: se queda en el borde señalando hacia allá.
		local offset = Vector2.new(x, y) - center
		if spot.Z <= 0 then
			offset = -offset
			if math.abs(offset.Y) < size.Y * 0.3 then
				offset = Vector2.new(offset.X, size.Y * 0.4)
			end
		end
		local direction = if offset.Magnitude > 1 then offset.Unit else Vector2.new(0, 1)
		-- Por abajo se queda más arriba: ahí están la vida, las armas y los botones.
		local limit = center - Vector2.new(margin.X, if direction.Y > 0 then size.Y * 0.28 else margin.Y)
		local reach =
			math.min(limit.X / math.max(math.abs(direction.X), 0.001), limit.Y / math.max(math.abs(direction.Y), 0.001))
		place = center + direction * reach
		facing = direction
	end
	local apart = dodge(place) - place
	aside = if fresh then apart else aside:Lerp(apart, 1 - math.exp(-14 * dt))
	place += aside
	if inside then
		facing = Vector2.new(x, y) - place -- si se aparta, sigue señalando al sitio
		place -= Vector2.new(0, math.sin(now * 5) * 5)
	end
	arrow.Rotation = math.deg(math.atan2(facing.Y, facing.X)) - 90
	marker.Position = UDim2.fromOffset(place.X, place.Y)
	-- La flecha del rumbo (GuideUi) ya dice los metros cuando las dos señalan lo mismo.
	local guide = state:GetAttribute("Guide")
	local repeated = typeof(guide) == "Vector3" and (guide - target).Magnitude < 60
	distanceText.Text = if repeated then "" else `{math.floor(distance / 3.5)} m`
end

function AimUi.start()
	screen = Kit.screen("Mira", 6, true)
	buildVignette()
	buildCross()
	buildMarker()
	table.insert(WeaponView.Hit, function(crit: boolean)
		if crit or os.clock() - hitAt > 0.12 then
			hitCrit = crit
		end
		hitAt = os.clock()
	end)
	Net.event("Hurt").OnClientEvent:Connect(hurt)
	local state = ReplicatedStorage:WaitForChild("State")
	RunService:BindToRenderStep("Mira", Enum.RenderPriority.Last.Value + 2, function(dt)
		local now = os.clock()
		stepCross(now, dt)
		stepPain(dt)
		stepMarker(state, now, dt)
	end)
end

return AimUi
