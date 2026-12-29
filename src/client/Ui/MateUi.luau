--!strict
-- Dónde están tus compañeros durante el viaje. Cerca y a la vista, su nombre sobre la cabeza; lejos o fuera de la pantalla, su
-- cara en un círculo de su color, con los metros y, si no se ven, una punta hacia donde están. Se ve a través de las paredes.
--
-- La posición sale del personaje, si está cargado. A cada jugador solo se le carga lo que tiene cerca: de los demás la manda el
-- servidor (server/Services/CrewPoses, "CrewSpots").
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Input = require(script.Parent.Parent.Controllers.Input)
local NameView = require(script.Parent.Parent.View.NameView)
local Rigs = require(script.Parent.Parent.View.Rigs)
local AimUi = require(script.Parent.AimUi)
local CrewColors = require(script.Parent.CrewColors)
local Edge = require(script.Parent.Edge)
local HuntUi = require(script.Parent.HuntUi)
local Kit = require(script.Parent.Kit)

type Chip = {
	Frame: Frame,
	Scale: UIScale,
	Face: Frame,
	Photo: ImageLabel,
	Ring: UIStroke,
	Tip: Frame,
	Meters: TextLabel,
	Name: TextLabel,
	Aside: Vector2,
	Far: boolean,
	Clear: number, -- cuánto se transparenta ahora mismo
}
type Spot = { At: Vector3, Shown: Vector3, Heard: number }
type Badge = { Chip: Chip, Spot: Edge.Spot, Fresh: boolean }
type Word = { At: Vector2, Half: number, Tall: number } -- un nombre ya puesto: dónde apoya, medio ancho y su altura

local player = Players.LocalPlayer
local make, label = Kit.make, Kit.label
local UP = Vector3.yAxis
local FACE = 38
local STUDS = 3.5 -- lo que mide un metro
local NEAR, LEAVE = 80, 95 -- a cuántos studs pasa de nombre a cara, y al revés
local FRESH = 3 -- segundos sin noticias de alguien antes de dejar de señalarlo
local STRIDE = 20

local screen: ScreenGui
local chips: { [Player]: Chip } = {}
local spots: { [number]: Spot } = {}

local MateUi = {}

local function build(other: Player): Chip
	local color = CrewColors.of(other)
	local round = UDim.new(0.5, 0)
	local frame: Frame = make("Frame", {
		Name = other.Name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(FACE, FACE),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = screen,
	})
	local scale = Kit.scaled(frame, 0.75, 1.15)
	-- La punta va detrás de la cara y gira alrededor de su centro.
	local tip: Frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = frame,
	}, { Kit.stroke(Kit.Colors.Ink, 1.5, 0.3) })
	local ring = Kit.stroke(color, 3)
	local face: Frame = make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Kit.Colors.InkSoft,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = frame,
	}, { make("UICorner", { CornerRadius = round }), ring })
	local photo: ImageLabel = make("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = face,
	}, { make("UICorner", { CornerRadius = round }) })
	Kit.photo(other.UserId, photo)
	local chip: Chip = {
		Frame = frame,
		Scale = scale,
		Face = face,
		Photo = photo,
		Ring = ring,
		Tip = tip,
		Meters = label({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, 3),
			Size = UDim2.fromOffset(80, 18),
			FontFace = Kit.NumberFont,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Center,
			Outline = 2,
			ZIndex = 3,
			Parent = frame,
		}),
		Name = label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(190, 20),
			Text = other.DisplayName,
			TextSize = 17,
			TextColor3 = color,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Center,
			Outline = 2,
			Parent = frame,
		}),
		Aside = Vector2.zero,
		Far = false,
		Clear = 0,
	}
	return chip
end

local function forget(other: Player)
	local chip = chips[other]
	if chip then
		chips[other] = nil
		chip.Frame:Destroy()
	end
end

-- Dónde va su nombre: encima de su cabeza y de lo que lleve en ella.
local function overhead(other: Player, at: Vector3): Vector3
	local rig = Rigs.All[other]
	local head = rig and rig.Character:FindFirstChild("Head")
	if rig and head and head:IsA("BasePart") then
		return head.Position + UP * NameView.height(rig, head)
	end
	return at + UP * 3.7
end

-- Dónde está ahora mismo, o nil si no se sabe o no hay a quién buscar.
local function whereIs(other: Player, now: number, dt: number): Vector3?
	local rig = Rigs.All[other]
	if rig then
		return rig.Root.Position
	end
	local spot = spots[other.UserId]
	if not spot or now - spot.Heard > FRESH then
		return nil
	end
	spot.Shown = spot.Shown:Lerp(spot.At, 1 - math.exp(-GameConfig.CrewSpotRate * dt))
	return spot.Shown
end

local function setClear(chip: Chip, clear: number)
	if math.abs(chip.Clear - clear) < 0.01 then
		return
	end
	chip.Clear = clear
	chip.Photo.ImageTransparency, chip.Ring.Transparency = clear, clear
	chip.Face.BackgroundTransparency, chip.Tip.BackgroundTransparency = clear, clear
	chip.Meters.TextTransparency, chip.Name.TextTransparency = clear, clear
	for _, text in { chip.Meters, chip.Name } do
		local outline = text:FindFirstChildOfClass("UIStroke")
		if outline then
			outline.Transparency = clear
		end
	end
end

-- Lleva la marca a su sitio, corriéndola poco a poco si tiene que apartarse de otra. Devuelve dónde ha quedado.
local function settle(chip: Chip, place: Vector2, wanted: Vector2, fresh: boolean, dt: number): Vector2
	local apart = wanted - place
	chip.Aside = if fresh then apart else chip.Aside:Lerp(apart, 1 - math.exp(-14 * dt))
	local at = place + chip.Aside
	chip.Frame.Position = UDim2.fromOffset(at.X, at.Y)
	-- Cerca de la mira se transparenta: no tiene que tapar a lo que se apunta.
	local off = (at - screen.AbsoluteSize / 2).Magnitude / screen.AbsoluteSize.Y
	setClear(chip, 0.7 * (1 - math.clamp((off - 0.06) / 0.1, 0, 1)))
	return at
end

-- Aparta algo de los nombres que pisaría: hacia arriba o, si se pide, hacia el lado que tenga más cerca. Mide `half` a cada
-- lado, `up` hacia arriba y `down` hacia abajo.
local function avoid(words: { Word }, at: Vector2, half: number, up: number, down: number, sideways: boolean?): Vector2
	for _ = 1, #words do
		for _, word in words do
			local gap, room = at.X - word.At.X, half + word.Half
			if math.abs(gap) < room and at.Y + down > word.At.Y - word.Tall and at.Y - up < word.At.Y then
				at = if sideways
					then Vector2.new(word.At.X + (if gap < 0 then -room else room), at.Y)
					else Vector2.new(at.X, word.At.Y - word.Tall - down - 1)
			end
		end
	end
	return at
end

local function step(dt: number)
	local now = os.clock()
	local idle = player:GetAttribute("InVoyage") ~= true or Input.MenuOpen or CameraController.Scene > 0
	local eye = Workspace.CurrentCamera.CFrame.Position
	local mine = Rigs.localRig()
	local from = if mine then mine.Root.Position else eye
	-- Lo que ya hay en el borde: no se ponen unas encima de otras.
	local taken: { Vector2 } = {}
	-- Primero, los nombres de quien está cerca; las caras se apartan de ellos.
	local words: { Word } = {}
	local badges: { Badge } = {}
	for _, marker in { AimUi.Marker, HuntUi.Marker } :: { Frame } do
		if marker.Visible then
			table.insert(taken, marker.AbsolutePosition + marker.AbsoluteSize / 2 - screen.AbsolutePosition)
		end
	end
	for _, other in Players:GetPlayers() do
		if other == player then
			continue
		end
		local at = if idle
				or other:GetAttribute("InVoyage") ~= true
				or other:GetAttribute("Out") == true
			then nil
			else whereIs(other, now, dt)
		local chip = chips[other]
		if not at then
			if chip then
				chip.Frame.Visible = false
			end
			continue
		end
		if not chip then
			chip = build(other)
			chips[other] = chip
		end
		local distance = (at - from).Magnitude
		chip.Far = distance > (if chip.Far then NEAR else LEAVE)
		local spot = Edge.find(screen, if chip.Far then at + UP * 4.5 else overhead(other, at))
		local badge = chip.Far or not spot.Inside
		local fresh = not chip.Frame.Visible
		chip.Frame.Visible = true
		chip.Face.Visible, chip.Meters.Visible, chip.Name.Visible = badge, badge, not badge
		chip.Tip.Visible = badge and not spot.Inside
		if badge then
			chip.Meters.Text = `{math.floor(distance / STUDS)} m`
			table.insert(badges, { Chip = chip, Spot = spot, Fresh = fresh })
		else
			local half, tall = chip.Name.TextBounds.X / 2 + 3, chip.Name.AbsoluteSize.Y
			-- Si asoma por detrás de un panel, sale a su lado; si está del todo detrás, ahí se queda: lejos de su dueño no sirve.
			local free = Edge.dodge(screen, spot.Place, half, tall, 2)
			local wanted = if (free - spot.Place).Magnitude < half * 1.3 then free else spot.Place
			local rests = settle(chip, spot.Place, avoid(words, wanted, half, tall, 0), fresh, dt)
			table.insert(words, { At = rests, Half = half, Tall = tall })
		end
	end
	for _, badge in badges do
		local chip, spot = badge.Chip, badge.Spot
		local side = chip.Frame.AbsoluteSize.X / 2 + 5
		local below = side * 1.9
		local wanted = Edge.dodge(screen, spot.Place, side, side, below)
		for _ = 1, #taken do
			for _, other in taken do
				local gap = wanted - other
				if gap.Magnitude < side * 2 then
					-- Se corre a lo largo del borde, hacia el centro
					local along = if math.abs(spot.Way.X) > math.abs(spot.Way.Y)
						then Vector2.new(0, if wanted.Y > screen.AbsoluteSize.Y / 2 then -1 else 1)
						else Vector2.new(if wanted.X > screen.AbsoluteSize.X / 2 then -1 else 1, 0)
					wanted = other + along * side * 2.05
				end
			end
		end
		if spot.Inside then
			local over = avoid(words, wanted, side, side, below)
			-- ¿Arriba hay un panel? Pues a un lado.
			local free = Edge.dodge(screen, over, side, side, below) == over
			wanted = if free then over else avoid(words, wanted, side, side, below, true)
		else
			-- Un cuadrado girado 45 grados: asoma la esquina que mira hacia allá
			chip.Tip.Rotation = math.deg(math.atan2(spot.Way.Y, spot.Way.X)) + 45
			local out = spot.Way * 0.42
			chip.Tip.Position = UDim2.fromScale(0.5 + out.X, 0.5 + out.Y)
		end
		table.insert(taken, settle(chip, spot.Place, wanted, badge.Fresh, dt))
	end
end

function MateUi.start()
	screen = Kit.screen("Companeros", 7, true)
	Net.unreliable("CrewSpots").OnClientEvent:Connect(function(packet: buffer)
		local now = os.clock()
		for index = 0, buffer.len(packet) // STRIDE - 1 do
			local from = index * STRIDE
			local id = buffer.readf64(packet, from)
			local at = Vector3.new(
				buffer.readf32(packet, from + 8),
				buffer.readf32(packet, from + 12),
				buffer.readf32(packet, from + 16)
			)
			local spot = spots[id]
			if spot and now - spot.Heard < FRESH and (spot.At - at).Magnitude < 200 then
				spot.At, spot.Heard = at, now
			else
				spots[id] = { At = at, Shown = at, Heard = now }
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(other)
		forget(other)
		spots[other.UserId] = nil
	end)
	RunService:BindToRenderStep("Companeros", Enum.RenderPriority.Last.Value + 4, step)
end

return MateUi
