--!strict
-- Lo vistoso del barco: estela, humo, timón y hélices que giran, aguja del combustible, fuego de la
-- caldera, chimenea que se aparta cuando conduces, torretas, cañones y motor. El casco lo mueve la simulación.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local SimInput = require(ReplicatedStorage.Shared.Simulation.SimInput)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Input = require(script.Parent.Parent.Controllers.Input)
local Cannons = require(script.Parent.Cannons)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local MonsterView = require(script.Parent.MonsterView)

local rgb = Color3.fromRGB
local A = CFrame.Angles
local METAL = { Material = Enum.Material.Metal } :: Make.Look
local player = Players.LocalPlayer

type Piece = { Part: BasePart, Offset: CFrame }
type Turret = { Slot: CFrame, Fixed: { Piece }, Head: { Piece }, Look: Vector3, FiredAt: number, Side: number }

type View = {
	Model: Model,
	Root: BasePart,
	Folder: Folder,
	Tall: { BasePart }, -- lo que taparía la vista a quien conduce
	TallFade: number,
	Wheel: { Piece },
	WheelPivot: CFrame,
	WheelAngle: number,
	Screws: { { Pieces: { Piece }, Pivot: CFrame } },
	ScrewAngle: number,
	Needles: { GuiObject },
	Needle: number,
	Fire: BasePart?,
	Lit: boolean?,
	Smoke: ParticleEmitter?,
	Engine: AudioPlayer?,
	Wake: { Holder: Part, Trails: { Trail } },
	Turrets: { Turret },
	Guns: Cannons.Battery?,
	Foam: number,
}

local BoatView = {}
local view: View? = nil
local parts: { BasePart }, frames: { CFrame } = {}, {}

local function push(list: { Piece }, base: CFrame)
	for _, piece in list do
		table.insert(parts, piece.Part)
		table.insert(frames, base * piece.Offset)
	end
end

-- Copia local de un grupo de piezas soldadas al casco, para poder animarlas sin tocar la física.
local function lift(source: Instance?, root: BasePart, folder: Folder): ({ Piece }, CFrame)
	local list: { Piece } = {}
	local center, count = Vector3.zero, 0
	for _, part in if source then source:GetDescendants() else {} do
		if part:IsA("BasePart") then
			local offset = root.CFrame:ToObjectSpace(part.CFrame)
			center += offset.Position
			count += 1
			local copy = part:Clone()
			for _, child in copy:GetChildren() do
				if child:IsA("WeldConstraint") then
					child:Destroy() -- las texturas se quedan
				end
			end
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanQuery = false
			copy.CanTouch = false
			copy.Parent = folder
			part.LocalTransparencyModifier = 1
			table.insert(list, { Part = copy, Offset = offset })
		end
	end
	local pivot = CFrame.new(if count > 0 then center / count else Vector3.zero)
	for _, piece in list do
		piece.Offset = pivot:ToObjectSpace(piece.Offset)
	end
	return list, pivot
end

local function buildTurret(folder: Folder, slot: Vector3): Turret
	local fixed: { Piece }, head: { Piece } = {}, {}
	local function add(list: { Piece }, size: Vector3, offset: CFrame, color: Color3, look: Make.Look?)
		table.insert(list, { Part = Make.part(folder, size, CFrame.identity, color, look), Offset = offset })
	end
	add(fixed, Vector3.new(4, 0.9, 4), CFrame.new(0, 0.45, 0), rgb(54, 58, 70), METAL)
	add(fixed, Vector3.new(1.4, 2, 1.4), CFrame.new(0, 1.8, 0), rgb(122, 130, 138), METAL)
	add(
		head,
		Vector3.new(2.8, 2, 3.2),
		CFrame.new(0, 0.2, 0.2),
		rgb(70, 104, 112),
		{ Material = Enum.Material.Metal, Shadow = true }
	)
	add(head, Vector3.new(3, 0.5, 3.4), CFrame.new(0, 1.35, 0.2), rgb(142, 84, 56), METAL)
	for _, side in { -1, 1 } do
		add(head, Vector3.new(0.7, 0.7, 3), CFrame.new(side * 0.7, 0.1, -2.6), rgb(48, 52, 64), METAL)
		add(head, Vector3.new(0.95, 0.95, 0.4), CFrame.new(side * 0.7, 0.1, -4.1), rgb(142, 84, 56), METAL)
		-- Ojitos: también es de la tripulación.
		add(head, Vector3.new(0.7, 0.8, 0.2), CFrame.new(side * 0.6, 0.72, -1.45), rgb(232, 230, 222))
		add(head, Vector3.new(0.3, 0.4, 0.2), CFrame.new(side * 0.55, 0.66, -1.52), rgb(30, 30, 40))
	end
	return { Slot = CFrame.new(slot), Fixed = fixed, Head = head, Look = Vector3.new(0, 0, -1), FiredAt = 0, Side = 1 }
end

local function buildWake(folder: Folder): { Holder: Part, Trails: { Trail } }
	local holder = Make.part(folder, Vector3.one, CFrame.new(0, -500, 0), Color3.new(1, 1, 1), { Transparency = 1 })
	local trails: { Trail } = {}
	local function ribbon(a: Vector3, b: Vector3, life: number, transparency: number)
		local trail = Instance.new("Trail")
		trail.Attachment0 = Make.attachment(holder, CFrame.new(a))
		trail.Attachment1 = Make.attachment(holder, CFrame.new(b))
		trail.Color = ColorSequence.new(rgb(240, 253, 255))
		trail.Transparency = NumberSequence.new(transparency, 1)
		trail.WidthScale = NumberSequence.new(1, 2)
		trail.Lifetime = life
		trail.LightInfluence = 0.3
		trail.MinLength = 1.5
		trail.Enabled = false
		trail.Parent = holder
		table.insert(trails, trail)
	end
	ribbon(Vector3.new(-26, 0, -34), Vector3.new(-21.5, 0, -34), 2.6, 0.3)
	ribbon(Vector3.new(21.5, 0, -34), Vector3.new(26, 0, -34), 2.6, 0.3)
	-- Una por hélice
	ribbon(Vector3.new(-15, 0, 68), Vector3.new(-5, 0, 68), 2.2, 0.4)
	ribbon(Vector3.new(5, 0, 68), Vector3.new(15, 0, 68), 2.2, 0.4)
	return { Holder = holder, Trails = trails }
end

local function destroy()
	if view then
		view.Folder:Destroy()
		view = nil
	end
end

local function create(model: Model, root: BasePart): View
	local folder = Instance.new("Folder")
	folder.Name = "Barco"
	folder.Parent = Make.Folder
	local tall: { BasePart } = {}
	for _, name in { "Tubo", "Tablones" } do
		local group = model:FindFirstChild(name)
		for _, part in if group then group:GetDescendants() else {} do
			if part:IsA("BasePart") then
				table.insert(tall, part)
			end
		end
	end
	local wheel, pivot = lift(model:FindFirstChild("Timon"), root, folder)
	local screws: { { Pieces: { Piece }, Pivot: CFrame } } = {}
	for _, name in { "HeliceIzquierda", "HeliceDerecha" } do
		local pieces, center = lift(model:FindFirstChild(name), root, folder)
		if #pieces > 0 then
			table.insert(screws, { Pieces = pieces, Pivot = center })
		end
	end
	local needles: { GuiObject } = {}
	for _, item in model:GetDescendants() do
		if item.Name == "Aguja" and item:IsA("GuiObject") then
			table.insert(needles, item)
		end
	end
	local fire = model:FindFirstChild("Fuego")
	local chimney = model:FindFirstChild("Chimenea")
	local smoke: ParticleEmitter? = nil
	if chimney and chimney:IsA("BasePart") then
		table.insert(tall, chimney)
		local spot = Make.attachment(chimney, CFrame.new(1, 0, 0))
		smoke = Fx.stream("Smoke", spot, 0)
		local emitter = smoke :: ParticleEmitter
		emitter.Acceleration = Vector3.new(0, 14, 0)
		emitter.Lifetime = NumberRange.new(0.9, 1.6)
	end
	return {
		Model = model,
		Root = root,
		Folder = folder,
		Tall = tall,
		TallFade = 0,
		Wheel = wheel,
		WheelPivot = pivot,
		WheelAngle = 0,
		Screws = screws,
		ScrewAngle = 0,
		Needles = needles,
		Needle = 0,
		Fire = if fire and fire:IsA("BasePart") then fire else nil,
		Lit = nil,
		Smoke = smoke,
		Engine = Audio.loop("Motor", root),
		Wake = buildWake(folder),
		Turrets = {},
		Guns = nil,
		Foam = 0,
	}
end

local function number(root: BasePart, name: string): number
	local value = root:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function step(v: View, dt: number)
	local root = v.Root
	local now = os.clock()
	local frame = root.CFrame
	table.clear(parts)
	table.clear(frames)

	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local fuel, fuelMax = number(root, "Fuel"), math.max(number(root, "FuelMax"), 1)
	local throttle = math.abs(number(root, "Throttle"))
	local boosting = root:GetAttribute("Boosting") == true

	-- Timón: a quien lo lleva le contesta al momento, aunque el barco tarde un poco en obedecer.
	local steer = if Input.atHelm() then SimInput.move(player).X else number(root, "Rudder")
	v.WheelAngle += (-steer * 2.6 - v.WheelAngle) * (1 - math.exp(-9 * dt))
	push(v.Wheel, frame * v.WheelPivot * A(0, 0, v.WheelAngle))

	-- Hélices
	local spin = number(root, "Throttle") * (if fuel <= 0 then 0 elseif boosting then 13 else 8)
	v.ScrewAngle = (v.ScrewAngle + spin * dt) % (math.pi * 2)
	for index, screw in v.Screws do
		push(screw.Pieces, frame * screw.Pivot * A(0, 0, if index == 1 then v.ScrewAngle else -v.ScrewAngle))
	end

	-- Medidor: de E a F, y tiembla cuando queda poco
	local ratio = math.clamp(fuel / fuelMax, 0, 1)
	local shiver = if ratio < BoatConfig.Fuel.LowWarning then math.sin(now * 22) * 2.4 else 0
	local needle = math.round((-64 + ratio * 128 + shiver) * 4) / 4
	if needle ~= v.Needle then
		v.Needle = needle
		for _, item in v.Needles do
			item.Rotation = needle
		end
	end
	-- Sin combustible, la caldera se apaga.
	local lit = fuel > 0
	if v.Fire and lit ~= v.Lit then
		v.Lit = lit
		v.Fire.Material = if lit then Enum.Material.Neon else Enum.Material.Slate
		v.Fire.Color = if lit then rgb(236, 104, 40) else rgb(44, 42, 46)
	end

	-- La chimenea se aparta para que quien conduce vea el mar.
	local fade = if CameraController.AtHelm then 0.8 else 0
	if math.abs(fade - v.TallFade) > 0.005 then
		v.TallFade += (fade - v.TallFade) * (1 - math.exp(-8 * dt))
		if math.abs(fade - v.TallFade) <= 0.005 then
			v.TallFade = fade
		end
		for _, part in v.Tall do
			part.LocalTransparencyModifier = v.TallFade
		end
	end

	if v.Smoke then
		local busy = if fuel > 0 then throttle else 0
		v.Smoke.Rate = if boosting then 34 else busy * 13
	end
	if v.Engine then
		local wanted = if fuel > 0 then 0.1 + throttle * 0.22 + (if boosting then 0.14 else 0) else 0
		if root:GetAttribute("Driver") == 0 and speed < 3 then
			wanted = 0
		end
		v.Engine.Volume += (wanted - v.Engine.Volume) * (1 - math.exp(-4 * dt))
		v.Engine.PlaybackSpeed = 0.42 + math.clamp(speed / 100, 0, 1) * 0.55
	end

	-- Estela y espuma
	local flat = Vector3.new(frame.LookVector.X, 0, frame.LookVector.Z)
	flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
	v.Wake.Holder.CFrame = CFrame.lookAlong(Vector3.new(frame.X, 0.75, frame.Z), flat)
	local moving = speed > 9
	for _, trail in v.Wake.Trails do
		trail.Enabled = moving
	end
	v.Foam += dt * math.clamp(speed / 30, 0, 3)
	if v.Foam > 0.07 then
		v.Foam = 0
		local scale = math.clamp(speed / 45, 0.5, 2)
		for _, side in { -1, 1 } do
			Fx.emit("Foam", (frame * CFrame.new(side * 19, -1.4, -47)).Position, 1, nil, scale * 1.4)
			Fx.emit("Foam", (frame * CFrame.new(side * 10, -1.4, 69)).Position, 1, nil, scale * 1.4)
		end
	end

	-- Torretas
	local count = math.min(number(root, "Turret"), #BoatConfig.TurretSlots)
	while #v.Turrets < count do
		local turret = buildTurret(v.Folder, BoatConfig.TurretSlots[#v.Turrets + 1])
		table.insert(v.Turrets, turret)
	end
	for index, turret in v.Turrets do
		local base = frame * turret.Slot
		push(turret.Fixed, base)
		local look = turret.Look
		if now - turret.FiredAt > 1.6 then
			-- Sin blancos: vigila.
			look = frame:VectorToWorldSpace(A(0, math.sin(now * 0.8 + index) * 1.2, 0).LookVector)
			turret.Look = turret.Look:Lerp(look, 1 - math.exp(-3 * dt))
			look = turret.Look
		end
		local head =
			CFrame.lookAlong(base.Position + base.UpVector * 3.4, if look.Magnitude > 0.05 then look.Unit else flat)
		local recoil = math.max(1 - (now - turret.FiredAt) / 0.12, 0)
		push(turret.Head, head * CFrame.new(0, 0, recoil * 0.55))
	end
	if number(root, "Cannons") > 0 then
		local guns = v.Guns or Cannons.create(v.Folder)
		v.Guns = guns
		Cannons.step(guns, frame, now, dt, push)
	end

	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Dispara un cañón: `flight` = lo que tarda su bala en llegar al bicho `id`.
function BoatView.cannon(slot: number, id: number, flight: number)
	if view and view.Guns then
		Cannons.fire(view.Guns, view.Root.CFrame, slot, id, flight)
	end
end

-- Le tocaba disparar, pero está atascado. Devuelve dónde está el cañón.
function BoatView.jam(slot: number): Vector3?
	return if view and view.Guns then Cannons.jam(view.Guns, view.Root.CFrame, slot) else nil
end

function BoatView.start()
	RunService:BindToRenderStep("Barco", Enum.RenderPriority.Camera.Value + 4, function(dt)
		local model, root = SimWorld.getBoat()
		if view and (view.Model ~= model or not view.Root.Parent) then
			destroy()
		end
		if not view and model and root and model:FindFirstChild("Timon") then
			view = create(model, root)
		end
		if view then
			step(view, dt)
		end
	end)

	Net.unreliable("TurretShot").OnClientEvent:Connect(function(index: number, id: number, position: Vector3)
		local turret = view and view.Turrets[index]
		if not view or not turret then
			return
		end
		local target = MonsterView.All[id]
		local aim = if target and target.Ready then target.Center else position
		local base = view.Root.CFrame * turret.Slot
		local eye = base.Position + base.UpVector * 3.4
		turret.Look = (aim - eye).Unit
		turret.FiredAt = os.clock()
		turret.Side = -turret.Side
		local head = CFrame.lookAlong(eye, turret.Look)
		local muzzle = head * CFrame.new(turret.Side * 0.7, 0.1, -4.2)
		Fx.flash(muzzle, 1.1, rgb(255, 200, 90))
		Fx.tracer(muzzle.Position, aim, rgb(255, 230, 120), 0.32)
		Fx.emit("Spark", aim, 3)
		Audio.play("Torreta", eye)
		if target and target.Ready then
			MonsterView.react(target, turret.Look, 6)
		end
	end)
end

return BoatView
