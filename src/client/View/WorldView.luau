--!strict
-- Vida del mundo: faro, armas en exhibición, gaviotas, delfines, minas, bruma del final y las
-- celebraciones que pide el servidor (FxEvent). Del cielo y de la luz se ocupa SkyView.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local BoatView = require(script.Parent.BoatView)
local BossFx = require(script.Parent.BossFx)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local CombatText = require(script.Parent.Parent.Ui.CombatText)
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Make = require(script.Parent.Make)
local MonsterView = require(script.Parent.MonsterView)
local WeaponModels = require(script.Parent.WeaponModels)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local A = CFrame.Angles
local TAU = math.pi * 2

local WorldView = {}
local state: Instance

type Piece = { Part: BasePart, Offset: CFrame }

local function move(list: { Piece }, base: CFrame, parts: { BasePart }, frames: { CFrame })
	for _, piece in list do
		table.insert(parts, piece.Part)
		table.insert(frames, base * piece.Offset)
	end
end

-- Faro --------------------------------------------------------------------------------------------

local lampGlow: Part? = nil
local beams: { Part } = {}
local lampOn = false
local flare = 0

local function setLamp(on: boolean, position: Vector3?)
	lampOn = on
	if on and position and not lampGlow then
		local glow = Make.part(Make.Folder, Vector3.one * 5.4, CFrame.new(position), rgb(196, 142, 72), {
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.Neon,
		})
		lampGlow = glow
		Make.light(glow, rgb(255, 206, 124), 60, 1.1)
		for _ = 1, 2 do
			local beam = Make.part(Make.Folder, Vector3.new(7, 7, 260), CFrame.new(position), rgb(214, 164, 96), {
				Material = Enum.Material.Neon,
				Transparency = 0.72,
			})
			table.insert(beams, beam)
		end
		flare = 1
	elseif not on and lampGlow then
		lampGlow:Destroy()
		lampGlow = nil
		for _, beam in beams do
			beam:Destroy()
		end
		table.clear(beams)
	end
end

-- Qué farola se enciende: la del puerto o, al final del todo, la del Faro Viejo.
local LAMPS = { On = "LuzFaro", Old = "LuzVieja" }

local function refreshLamp()
	local name = LAMPS[state:GetAttribute("Lighthouse") :: string]
	local map = Workspace:FindFirstChild(GameConfig.Folders.Map)
	local lamp = if name and map then map:FindFirstChild(name, true) else nil
	setLamp(name ~= nil, if lamp and lamp:IsA("BasePart") then lamp.Position else nil)
end

-- Armas en exhibición ----------------------------------------------------------------------------

type Show = { Pedestal: BasePart, Pieces: { Piece }, Spin: number?, Lift: number, Pose: CFrame }
local shows: { [BasePart]: Show } = {}

local function exhibit(pedestal: BasePart)
	local id = pedestal:GetAttribute("Weapon")
	if type(id) ~= "string" or shows[pedestal] then
		return
	end
	local skin = pedestal:GetAttribute("Skin") :: string?
	local weapon = WeaponModels.create(id, true, skin)
	-- En la tienda del lobby, a lo largo que diga Length: colgada en la pared (Wall), de pie o, si es una skin, tumbada.
	local length = pedestal:GetAttribute("Length") :: number?
	local wall = pedestal:GetAttribute("Wall") == true
	if length then
		weapon.Model:ScaleTo(length / weapon.Model:GetExtentsSize().Z)
	end
	local center = weapon.Model:GetBoundingBox()
	local size = weapon.Model:GetExtentsSize()
	local list: { Piece } = {}
	for _, part in weapon.Model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			table.insert(list, { Part = part, Offset = CFrame.new(center.Position):ToObjectSpace(part.CFrame) })
		end
	end
	weapon.Model.Parent = Make.Folder
	shows[pedestal] = {
		Pedestal = pedestal,
		Pieces = list,
		Spin = if wall then nil else math.random() * TAU,
		Lift = if length then 0 else size.Y / 2 + 2.2,
		Pose = if skin then A(0.14, 0, 0) elseif length then A(math.pi / 2, 0, 0) else A(0, 0, 0.12),
	}
	if wall then
		for _, piece in list do
			piece.Part.CFrame = pedestal.CFrame * piece.Offset
		end
	end
	-- La vitrina puede descargarse al alejarse y volver después.
	pedestal.AncestryChanged:Connect(function()
		weapon.Model.Parent = if pedestal:IsDescendantOf(Workspace) then Make.Folder else nil
	end)
	pedestal.Destroying:Once(function()
		shows[pedestal] = nil
		weapon.Model:Destroy()
	end)
end

-- Gaviotas ---------------------------------------------------------------------------------------

type Gull = {
	Body: Part,
	Left: Part,
	Right: Part,
	Beak: Part,
	Radius: number,
	Height: number,
	Phase: number,
	Speed: number,
}
local gulls: { Gull } = {}
local flock = Vector3.zero

local function inLobby(): boolean
	return Players.LocalPlayer:GetAttribute("InVoyage") ~= true
end

local function hatchGulls()
	for index = 1, 6 do
		local feather, wing = { Material = Enum.Material.Fabric } :: Make.Look, rgb(128, 136, 148)
		table.insert(gulls, {
			Body = Make.part(
				Make.Folder,
				Vector3.new(0.8, 0.7, 2.4),
				CFrame.new(0, -900, 0),
				rgb(222, 220, 212),
				feather
			),
			Left = Make.part(Make.Folder, Vector3.new(2.6, 0.16, 1), CFrame.new(0, -900, 0), wing, feather),
			Right = Make.part(Make.Folder, Vector3.new(2.6, 0.16, 1), CFrame.new(0, -900, 0), wing, feather),
			Beak = Make.part(Make.Folder, Vector3.new(0.25, 0.22, 0.6), CFrame.new(0, -900, 0), rgb(196, 132, 58)),
			Radius = 34 + index * 9,
			Height = 42 + (index * 17) % 34,
			Phase = index * 0.9,
			Speed = 0.24 + (index % 4) * 0.05,
		})
	end
end

-- Delfines ---------------------------------------------------------------------------------------

local nextDolphin = 12

local function dolphin(root: BasePart, side: number, delay: number)
	local blue, pale = rgb(82, 106, 126), rgb(192, 200, 204)
	local hide = Enum.Material.Leather
	local list: { Piece } = {}
	local model = Instance.new("Model")
	model.Name = "Delfin"
	local function add(size: Vector3, offset: CFrame, color: Color3, wedge: boolean?)
		table.insert(list, {
			Part = Make.part(model, size, CFrame.new(0, -900, 0), color, {
				Material = hide,
				Shape = if wedge then Enum.PartType.Wedge else nil,
			}) :: BasePart,
			Offset = offset,
		})
	end
	add(Vector3.new(1.9, 2.4, 4.6), CFrame.identity, blue)
	add(Vector3.new(2.4, 1.5, 4.2), CFrame.new(0, 0, 0), blue)
	add(Vector3.new(1.7, 0.7, 5), CFrame.new(0, -1.1, -0.2), pale)
	add(Vector3.new(1.6, 1.6, 1.7), CFrame.new(0, 0.1, -3), blue, true)
	add(Vector3.new(0.8, 0.6, 1.9), CFrame.new(0, -0.55, -3.9), blue)
	add(Vector3.new(0.4, 1.7, 1.7), CFrame.new(0, 1.9, 0.6), blue, true)
	add(Vector3.new(4.4, 0.34, 1.3), CFrame.new(0, -0.7, -1.2), blue)
	add(Vector3.new(1.1, 1.2, 2.6), CFrame.new(0, 0, 3.4), blue)
	add(Vector3.new(3.8, 0.34, 1.4), CFrame.new(0, 0, 4.9), blue)
	model.Parent = Make.Folder
	local age = -delay
	local duration = 1.35
	local wasUnder = true
	Fx.run(function(dt)
		age += dt
		if age < 0 then
			return nil
		end
		local t = age / duration
		if t >= 1 or not root.Parent then
			model:Destroy()
			return true
		end
		local forward = root.CFrame.LookVector
		local ahead = CFrame.lookAlong(root.Position, Vector3.new(forward.X, 0, forward.Z).Unit)
		local position = (ahead * CFrame.new(side * 52, 0, 6 - t * 34)).Position
		local y = -5 + math.sin(t * math.pi) * 17
		local pitch = math.cos(t * math.pi) * 0.95
		local parts: { BasePart }, frames: { CFrame } = {}, {}
		move(list, CFrame.new(position.X, y, position.Z) * ahead.Rotation * A(pitch, 0, 0), parts, frames)
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		if (y < 0) ~= wasUnder then
			wasUnder = y < 0
			Fx.splash(Vector3.new(position.X, 0.3, position.Z), 0.7)
		end
		return nil
	end)
end

-- Bruma del final -------------------------------------------------------------------------------

-- Bruma donde acaba el mapa: tres telones anchos que se deshacen hacia arriba, cada uno más alto que el
-- anterior. Roblox no dibuja un Beam a más de unos 1300 studs, así que de lejos esperan más cerca, casi
-- transparentes, y van cuajando según te acercas.
local FOG_TONES = { rgb(214, 222, 230), rgb(196, 208, 220), rgb(176, 192, 208) }
local FOG_REACH, FOG_GAP = 1050, 90
type Veil = { Holder: Part, Beam: Beam }
local veils: { Veil } = {}

local function refreshFog(eye: Vector3)
	local first = RouteConfig.Sea.Route.Min.Y + 1000 -- siempre queda agua de sobra detrás
	local gap = eye.Z - first
	local thick = 1 - math.clamp((gap - 500) / 1200, 0, 1)
	if thick <= 0 and #veils == 0 then
		return
	end
	for row, tone in FOG_TONES do
		local veil = veils[row]
		if not veil then
			local holder = Make.part(Make.Folder, Vector3.one, CFrame.identity, tone, { Transparency = 1 })
			local beam = Instance.new("Beam")
			beam.Attachment0 = Make.attachment(holder, CFrame.new(0, -6, 0))
			beam.Attachment1 = Make.attachment(holder, CFrame.new(0, 90 + row * 60, 0))
			beam.Color = ColorSequence.new(tone)
			beam.Width0, beam.Width1 = 3200, 3200
			beam.FaceCamera = true
			beam.Segments = 12
			beam.LightInfluence = 0
			beam.Parent = holder
			veil = { Holder = holder, Beam = beam }
			veils[row] = veil
		end
		local z = math.max(first - row * FOG_GAP, eye.Z - FOG_REACH - row * 20)
		veil.Holder.CFrame = CFrame.new(eye.X, 0, z)
		veil.Beam.Enabled = thick > 0
		veil.Beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1 - 0.95 * thick),
			NumberSequenceKeypoint.new(0.35, 1 - 0.7 * thick),
			NumberSequenceKeypoint.new(1, 1),
		})
	end
end

-- Celebraciones y sustos que manda el servidor -----------------------------------------------------

local on: { [string]: (...any) -> () } = {}

function on.Blast(position: Vector3, radius: number, style: string?)
	Fx.explosion(position, radius, style or "Blast")
end

-- Mina de popa: vuela en arco hacia un bote que salta y revienta donde esté al llegar.
function on.Mine(from: Vector3, targetId: number, flight: number)
	local part = Fx.take(Enum.PartType.Ball, rgb(62, 68, 92), Enum.Material.SmoothPlastic, 0)
	part.Size = Vector3.one * 3.2
	local spark = Fx.take(Enum.PartType.Ball, rgb(255, 90, 80), Enum.Material.Neon, 0)
	spark.Size = Vector3.one * 1.3
	Audio.play("Arpon", from, 0.7, 0.8)
	local age, goal = 0, from
	Fx.run(function(dt)
		age += dt
		local view = MonsterView.All[targetId]
		if view then
			goal = view.Center
		end
		local t = math.min(age / flight, 1)
		local position = from:Lerp(goal, t) + UP * math.sin(t * math.pi) * 16
		part.CFrame = CFrame.new(position)
		spark.CFrame = CFrame.new(position + UP * 1.7)
		if t >= 1 then
			Fx.give(part)
			Fx.give(spark)
			return true
		end
		return nil
	end)
end

function on.MineBoom(position: Vector3)
	Fx.explosion(position, 20, "Mine")
end

function on.Chest(position: Vector3)
	Audio.play("Cofre", position)
	Fx.confetti(position + UP * 2, 46)
	Fx.ring(position + UP, 2, 16, rgb(255, 230, 120), 0.7, 3)
end

function on.Fuel(position: Vector3, amount: number)
	Audio.play("Repostar", position)
	Fx.emit("Heart", position + UP * 3, 16)
	CombatText.show(position + UP * 6, `+{math.floor(amount)} fuel`, Kit.Colors.Green, 30, 1.6)
end

function on.Upgrade(position: Vector3)
	Audio.play("Fiesta", position)
	for index = 0, 3 do
		task.delay(index * 0.16, Fx.confetti, position + Vector3.new(math.random(-12, 12), 9, math.random(-24, 20)), 30)
	end
end

function on.Confetti(position: Vector3)
	Audio.play("Fiesta", position)
	Fx.confetti(position, 60)
end

function on.Bell(position: Vector3)
	for index = 0, 2 do
		task.delay(index * 0.75, function()
			Audio.play("Campana", position)
			Fx.ring(position, 2, 34, rgb(255, 236, 150), 0.9, 2)
		end)
	end
	CameraController.shake(0.2)
end

function on.Quake(position: Vector3, strength: number)
	CameraController.shakeFrom(position, strength, 700)
	Audio.play("TragamaresRugido", position, 0.7, 0.8)
	task.delay(0.5, CameraController.shakeFrom, position, strength * 0.8, 700)
	task.delay(1, CameraController.shakeFrom, position, strength * 0.6, 700)
end

function on.Swallow(tower: Vector3)
	Audio.play("TragamaresRugido", tower)
	Audio.play("Pop", nil, 1.4, 0.45)
	Fx.sphere(tower, 26, 0.5, rgb(214, 164, 96), 0.45, 0.1)
	Fx.bits(tower, 40, {
		Colors = { rgb(196, 142, 72), rgb(232, 196, 138) },
		Speed = 40,
		Up = 36,
		Size = 0.8,
		Life = 1.6,
		Glow = true,
	})
	CameraController.shake(1)
	CombatText.show(tower + UP * 12, "GULP!", Kit.Colors.Yellow, 62, 1.8)
end

-- El Tragamares come con la boca abierta: las migas de luz caen sobre los trastos de la fiesta y se quedan brillando
-- dentro `stay` segundos, hasta que el servidor los despierta (Voyage).
function on.Crumbs(from: Vector3, points: { Vector3 }, flight: number, stay: number)
	local amber = rgb(214, 150, 70)
	for index, point in points do
		local crumb = Make.part(nil, Vector3.one * 2, CFrame.new(from), rgb(164, 109, 48), {
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.Neon,
		})
		local age, trail, landed = -index * 0.09, 0, false
		local top = 14 + (index % 3) * 7
		Fx.run(function(dt)
			age += dt
			if age < 0 then
				return nil
			elseif age < flight then
				local t = age / flight
				local here = from:Lerp(point, t) + UP * math.sin(t * math.pi) * top
				crumb.Parent = Make.Folder
				crumb.CFrame = CFrame.new(here)
				trail -= dt
				if trail <= 0 then
					trail = 0.05
					Fx.emit("Spark", here, 1, amber, 2)
				end
				return nil
			elseif not landed then
				landed = true
				Fx.ring(point + UP * 0.4, 1, 11, amber, 0.55, 1.6)
				Fx.emit("Spark", point + UP * 2, 12, amber, 2.5)
				Audio.play("Cristal", point, 0.6, 1.3 + index * 0.05)
			end
			-- Dentro del trasto, latiendo cada vez más deprisa
			local rest = age - flight
			if rest > stay then
				crumb:Destroy()
				return true
			end
			local beat = math.sin(rest * (5 + rest * 3))
			crumb.Size = Vector3.one * (4.2 + beat * 0.5)
			crumb.CFrame = CFrame.new(point + UP * (1.5 + math.max(beat, 0) * 0.3 * rest / stay))
			return nil
		end)
	end
end

-- Descarga de la espada morada: salta de bicho en bicho.
function on.Chain(from: Vector3, points: { Vector3 })
	Audio.play("Chispazo", from, 0.8, 1.25)
	for index = 2, #points do
		task.delay((index - 2) * 0.05, function()
			Fx.bolt(points[index - 1], points[index], rgb(120, 60, 235), 0.26, 0.42)
			Fx.emit("Spark", points[index], 9, rgb(190, 140, 255), 1.5)
		end)
	end
end

function on.Splash(position: Vector3, size: number)
	Fx.splash(position, size)
end

-- Sin Su Piojeza nadie tira de los hilos: se parten todos a la vez y lo que colgaba de ellos cae y se desarma, empezando por el
-- títere del Tragamares. El servidor quita el de verdad un instante después (Services/Voyage); lo que cae es una copia.
local FALL = 3.4
function on.Curtain(stopId: string)
	local map = Workspace:FindFirstChild(GameConfig.Folders.Map)
	local island = map and map:FindFirstChild(stopId, true)
	local source = island and island:FindFirstChild("Hilos", true)
	if not source then
		return
	end
	type Bit = { Part: BasePart, At: CFrame, Speed: Vector3, Spin: Vector3, Floor: number, Wait: number, Down: boolean }
	local bits: { Bit } = {}
	local copy = source:Clone()
	local puppet = copy:FindFirstChild("Titere")
	local heart = if puppet and puppet:IsA("Model") then puppet:GetPivot().Position else Vector3.zero
	for _, item in source:GetDescendants() do
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = 1
		end
	end
	for _, item in copy:GetDescendants() do
		if not item:IsA("BasePart") then
			continue
		end
		item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch = true, false, false, false
		if item.Material == Enum.Material.Neon then
			-- Un hilo: se deshace en chispas
			Fx.emit("Spark", item.Position, 3, rgb(255, 214, 120), 3)
			item:Destroy()
			continue
		end
		local below = Workspace:Raycast(item.Position, UP * -240, SimWorld.solidParams)
		local whole = puppet ~= nil and item:IsDescendantOf(puppet)
		local out = if whole then item.Position - heart else Vector3.zero
		table.insert(bits, {
			Part = item,
			At = item.CFrame,
			Speed = Vector3.new(out.X * 0.5 + math.random(-7, 7), math.random(2, 12), out.Z * 0.5 + math.random(-7, 7)),
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 5,
			Floor = if below then below.Position.Y else -6,
			Wait = if whole then 0.35 else math.random() * 0.4,
			Down = false,
		})
	end
	copy.Parent = Make.Folder
	Audio.play("Latigazo", nil, 1, 0.8)
	local age, thud = 0, 0
	local list: { BasePart }, places: { CFrame } = {}, {}
	Fx.run(function(dt)
		age += dt
		if age >= FALL then
			copy:Destroy()
			return true
		end
		thud -= dt
		table.clear(list)
		table.clear(places)
		for _, bit in bits do
			if age > bit.Wait then
				bit.Speed -= UP * 110 * dt
				local spot = bit.At.Position + bit.Speed * dt
				if spot.Y < bit.Floor + 1 and bit.Speed.Y < 0 then
					spot = Vector3.new(spot.X, bit.Floor + 1, spot.Z)
					bit.Speed = Vector3.new(bit.Speed.X * 0.5, -bit.Speed.Y * 0.26, bit.Speed.Z * 0.5)
					bit.Spin *= 0.4
					if not bit.Down then
						bit.Down = true
						if thud <= 0 then
							thud = 0.12
							Fx.emit("Dust", spot, 8, nil, 4)
							Audio.play("Astillas", spot, 1.2, 0.7 + math.random() * 0.3)
							CameraController.shakeFrom(spot, 0.35, 220)
						end
					end
				end
				bit.At = CFrame.new(spot) * A(bit.Spin.X * dt, bit.Spin.Y * dt, bit.Spin.Z * dt) * bit.At.Rotation
			end
			bit.Part.Transparency = math.clamp((age - FALL + 0.8) / 0.8, 0, 1)
			table.insert(list, bit.Part)
			table.insert(places, bit.At)
		end
		Workspace:BulkMoveTo(list, places, Enum.BulkMoveMode.FireCFrameChanged)
		return nil
	end)
end

-- Alguien se ha quedado sin vidas: su cuerpo se va en un soplo.
function on.Gone(position: Vector3)
	Fx.emit("Smoke", position, 10, nil, 2)
	Fx.emit("Star", position, 8, nil, 2)
	Audio.play("Pop", position, 0.8, 0.7)
end

on.Cannon = BoatView.cannon

function on.Jam(slot: number)
	local spot = BoatView.jam(slot)
	if spot then
		CombatText.show(spot + UP * 5, "Jammed!", Kit.Colors.Red, 26, 0.9)
	end
end

local function firework(position: Vector3)
	local first = Fx.Festive[math.random(#Fx.Festive)]
	local second = Fx.Festive[math.random(#Fx.Festive)]
	Fx.sphere(position, 3, 26, first, 0.35, 0.35)
	Fx.emit("Star", position, 22, first, 7)
	Fx.emit("Spark", position, 26, second, 7)
	Fx.bits(position, 18, {
		Colors = { first, second },
		Speed = 62,
		Up = 26,
		Size = 1.7,
		Life = 1.5,
		Gravity = 34,
		Glow = true,
	})
end

-- La luz vuelve a su primer faro: sube desde el cofre dando vueltas, prende la linterna y hay fiesta para rato.
function on.OldLight(from: Vector3, tower: Vector3, flight: number)
	local gold = rgb(236, 206, 132)
	local ball = { Shape = Enum.PartType.Ball, Material = Enum.Material.Neon } :: Make.Look
	local orb = Make.part(Make.Folder, Vector3.one * 5, CFrame.new(from), rgb(206, 186, 150), ball)
	local halo = Make.part(Make.Folder, Vector3.one * 9, CFrame.new(from), rgb(162, 112, 34), ball)
	halo.Transparency = 0.7
	Make.light(orb, gold, 60, 3)
	Audio.play("Magia", from, 1.4, 0.8)
	-- Se ve de cine: la luz subiendo a la torre y, al otro lado, el primer salto del Tragamares
	local south = Vector3.new(from.X - tower.X, 0, from.Z - tower.Z).Unit
	local sea = Vector3.new(tower.X, from.Y, tower.Z) + south * 327 + UP * 48
	CameraController.stage(function(seconds)
		if seconds > flight + 1.7 then
			return CFrame.lookAt(from + south * 92 + UP * 20, sea)
		end
		local back = 74 + seconds * 9
		return CFrame.lookAt(from + south * back + UP * 12, from:Lerp(tower, 0.62))
	end, flight + 6.4, 66)
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / flight, 1)
		local ease = t * t * (3 - 2 * t)
		local angle, wide = t * TAU * 2.5, 16 * math.sin(t * math.pi)
		local here = from:Lerp(tower, ease) + Vector3.new(math.cos(angle) * wide, 0, math.sin(angle) * wide)
		orb.CFrame, halo.CFrame = CFrame.new(here), CFrame.new(here)
		orb.Size = Vector3.one * (5 + math.sin(age * 30) * 0.6)
		Fx.emit("Spark", here, 3, gold, 4)
		if t < 1 then
			return nil
		end
		orb:Destroy()
		halo:Destroy()
		Fx.sphere(tower, 6, 46, gold, 0.7, 0.45)
		Fx.ring(tower, 10, 300, gold, 1.6, 9)
		Fx.emit("Star", tower, 40, gold, 9)
		BossFx.wash(rgb(255, 240, 206), 0.35, 0.16)
		Audio.play("Campana", nil, 0.7)
		CameraController.shakeFrom(tower, 0.5, 600)
		return true
	end)
	for index = 0, 13 do
		task.delay(flight + 0.5 + index * 0.75 + math.random() * 0.4, function()
			local angle, far = math.random() * TAU, 50 + math.random() * 90
			firework(tower + Vector3.new(math.cos(angle) * far, 20 + math.random() * 50, math.sin(angle) * far))
			if index % 3 == 0 then
				Audio.play("Fuegos", tower)
			end
		end)
	end
end

-- Bucle -------------------------------------------------------------------------------------------

local parts: { BasePart }, frames: { CFrame } = {}, {}
local nextFog = 0

local function step(dt: number)
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local eye = camera.CFrame.Position
	table.clear(parts)
	table.clear(frames)

	nextFog -= dt
	if nextFog <= 0 then
		nextFog = 0.2
		refreshFog(eye)
	end

	-- Faro
	local glow = lampGlow
	if lampOn and glow then
		flare = math.max(flare - dt * 0.7, 0)
		local center = CFrame.new(glow.Position)
		glow.Size = Vector3.one * (5.4 + math.sin(now * 6) * 0.3 + flare * 14)
		for index, beam in beams do
			table.insert(parts, beam)
			table.insert(frames, center * A(0, now * 0.9 + index * math.pi, 0) * CFrame.new(0, 0, -132))
		end
	end

	-- Exhibición
	for _, show in shows do
		local spin = show.Spin
		if spin and (show.Pedestal.Position - eye).Magnitude < 260 then
			show.Spin = spin + dt * 1.1
			local base = CFrame.new(show.Pedestal.Position + UP * (show.Lift + math.sin(now * 1.8 + spin) * 0.25))
			move(show.Pieces, base * A(0, spin, 0) * show.Pose, parts, frames)
		end
	end

	-- Gaviotas: siempre rondando cerca de ti. En el lobby solo se ven dos.
	local seen = if inLobby() then 2 else #gulls
	local goal = Vector3.new(eye.X, 0, eye.Z)
	flock = if (flock - goal).Magnitude > 700 then goal else flock:Lerp(goal, 1 - math.exp(-0.25 * dt))
	for index, gull in gulls do
		local angle = now * gull.Speed + gull.Phase
		local position = flock
			+ Vector3.new(
				math.cos(angle) * gull.Radius,
				if index > seen then -900 else gull.Height + math.sin(now * 0.7 + index) * 5,
				math.sin(angle) * gull.Radius
			)
		local heading = Vector3.new(-math.sin(angle), math.cos(now * 0.7 + index) * 0.15, math.cos(angle))
		local base = CFrame.lookAlong(position, heading) * A(0, 0, 0.35)
		-- Aletea un rato y luego planea.
		local gliding = math.sin(now * 0.5 + index * 1.7) > 0.2
		local flap = if gliding then 0.12 + math.sin(now * 2) * 0.05 else math.sin(now * 11 + index) * 0.6
		table.insert(parts, gull.Body)
		table.insert(frames, base)
		table.insert(parts, gull.Beak)
		table.insert(frames, base * CFrame.new(0, 0, -1.5))
		table.insert(parts, gull.Left)
		table.insert(frames, base * CFrame.new(-0.35, 0.1, 0) * A(0, 0, -flap) * CFrame.new(-1.3, 0, 0))
		table.insert(parts, gull.Right)
		table.insert(frames, base * CFrame.new(0.35, 0.1, 0) * A(0, 0, flap) * CFrame.new(1.3, 0, 0))
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	-- Delfines junto al barco cuando el mar está tranquilo
	nextDolphin -= dt
	if nextDolphin <= 0 then
		nextDolphin = 14 + math.random() * 14
		local _, boat = SimWorld.getBoat()
		if
			boat
			and state:GetAttribute("Stage") == "Mar"
			and state:GetAttribute("Music") ~= "Combate"
			and boat.AssemblyLinearVelocity.Magnitude > 22
			and (boat.Position - eye).Magnitude < 160
		then
			local side = if math.random() < 0.5 then 1 else -1
			for index = 0, 2 do
				dolphin(boat, side * (1 + index * 0.16), index * 0.32)
			end
		end
	end
end

function WorldView.start()
	state = ReplicatedStorage:WaitForChild("State")
	hatchGulls()
	state:GetAttributeChangedSignal("Lighthouse"):Connect(refreshLamp)
	refreshLamp()

	local map = Workspace:WaitForChild(GameConfig.Folders.Map)
	local function check(item: Instance)
		if item:IsA("BasePart") and string.sub(item.Name, 1, 9) == "Pedestal_" then
			exhibit(item)
		elseif item.Name == LAMPS.On or item.Name == LAMPS.Old then
			refreshLamp()
		end
	end
	map.DescendantAdded:Connect(function(item)
		task.defer(check, item)
	end)
	for _, item in map:GetDescendants() do
		check(item)
	end

	Net.event("FxEvent").OnClientEvent:Connect(function(kind: string, ...)
		local handler = on[kind]
		if handler then
			handler(...)
		end
	end)
	RunService:BindToRenderStep("Mundo", Enum.RenderPriority.Camera.Value + 8, step)
	task.spawn(function()
		while true do
			-- En el lobby, de tarde en tarde y flojito.
			task.wait(if inLobby() then 70 + math.random() * 60 else 18 + math.random() * 20)
			Audio.play("Gaviotas", flock + UP * 40, if inLobby() then 0.35 else 1)
		end
	end)
end

return WorldView
