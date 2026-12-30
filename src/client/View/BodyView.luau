--!strict
-- Cuerpo y movimiento: volteretas, deslizarse, inclinarse al correr y los efectos de cada acción.
-- Solo LEE los atributos de la simulación; nunca escribe en ellos.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Glow = require(script.Parent.Glow)
local Make = require(script.Parent.Make)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local A = CFrame.Angles
local TAU = math.pi * 2
local COUNTERS = { "JumpSeq", "AirJumpSeq", "DashSeq", "SlideSeq", "BounceSeq", "LeapSeq", "LandSeq" }

local BodyView = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function feet(rig: Rig): Vector3
	return rig.Root.Position - UP * (rig.Humanoid.HipHeight + rig.Root.Size.Y / 2 - 0.2)
end

local on: { [string]: (Rig, number) -> () } = {}

function on.JumpSeq(rig)
	Fx.emit("Dust", feet(rig), 5)
	Audio.play("Salto", rig.Root.Position)
end

function on.AirJumpSeq(rig, now)
	rig.Data.FlipAt = now
	-- Voltereta hacia donde te mueves.
	local direction = rig.Root.CFrame:VectorToObjectSpace(flat(Rigs.velocity(rig)))
	rig.Data.FlipAxis = if direction.Magnitude > 6
		then Vector3.new(direction.Z, 0, -direction.X).Unit
		else Vector3.new(-1, 0, 0)
	local at = feet(rig)
	Fx.ring(at, 0.6, 5.5, rgb(255, 255, 255), 0.32, 1.2)
	Fx.emit("Star", at, 6, rgb(170, 240, 255))
	Audio.play("DobleSalto", rig.Root.Position)
end

function on.DashSeq(rig, now)
	rig.Data.DashAt = now
	local direction = rig.Root:GetAttribute("DashDir")
	if typeof(direction) == "Vector3" and direction.Magnitude > 0.1 then
		rig.Data.DashLean = rig.Root.CFrame:VectorToObjectSpace(direction)
	end
	Fx.emit("Dust", feet(rig), 9, nil, 1.5)
	Audio.play("Dash", rig.Root.Position)
	if rig.IsLocal then
		CameraController.punch(9)
	end
end

function on.SlideSeq(rig)
	Audio.play("Dash", rig.Root.Position, 0.5, 0.7)
end

function on.BounceSeq(rig, now)
	local at = feet(rig)
	Fx.ring(at, 1, 9, rgb(255, 170, 210), 0.4, 2)
	Fx.emit("Star", at, 12)
	Audio.play("Rebote", at)
	rig.Data.FlipAt = now
	rig.Data.FlipAxis = Vector3.new(-1, 0, 0)
	if rig.IsLocal then
		CameraController.punch(7)
	end
end

function on.LeapSeq(rig, now)
	Fx.splash(rig.Root.Position, 0.8)
	rig.Data.RollAt = now
end

function on.LandSeq(rig, now)
	local fall = rig.Data.Fall or 0
	if fall < -30 then
		rig.Data.LandAt = now
		rig.Data.LandForce = math.clamp(-fall / 110, 0.25, 1)
		Fx.emit("Dust", feet(rig), math.ceil(-fall / 14), nil, 1 + rig.Data.LandForce)
		if rig.IsLocal and fall < -90 then
			CameraController.shake(0.25)
		end
	end
end

local function trail(parent: BasePart, top: Vector3, bottom: Vector3, color: Color3, life: number): Trail
	local item = Instance.new("Trail")
	item.Attachment0 = Make.attachment(parent, CFrame.new(top), "Estela0")
	item.Attachment1 = Make.attachment(parent, CFrame.new(bottom), "Estela1")
	item.Color = ColorSequence.new(color)
	item.Transparency = NumberSequence.new(0.2, 1)
	-- Con un resplandor por textura es una estela; sin ella, un polígono que en las carreras largas llega hasta la cámara
	item.Texture, item.TextureMode = Glow.Soft, Enum.TextureMode.Stretch
	item.Lifetime = life
	item.LightEmission = 0.5
	item.LightInfluence = 0
	item.FaceCamera = true
	item.Enabled = false
	item.Parent = parent
	return item
end

local function added(rig: Rig)
	local data = rig.Data
	for _, name in COUNTERS do
		data[name] = rig.Root:GetAttribute(name) or 0
	end
	data.Lean = Vector2.zero
	data.Slide = 0
	data.Dust = 0
	data.Trail = trail(rig.Root, Vector3.new(0, 1.2, 0), Vector3.new(0, -1.6, 0), rgb(200, 250, 255), 0.22)
end

local function ease(t: number): number
	return 1 - (1 - t) ^ 2
end

local function step(rig: Rig, now: number, dt: number)
	local root, data = rig.Root, rig.Data
	-- Acciones nuevas. Si la predicción se corrige y el contador retrocede, no se repite nada.
	for _, name in COUNTERS do
		local value = root:GetAttribute(name)
		if type(value) == "number" and value ~= data[name] then
			local ahead = (value - data[name]) % 1024
			if ahead < 512 then
				data[name] = value
				on[name](rig, now)
			end
		end
	end
	local velocity = Rigs.velocity(rig)
	local airborne = root:GetAttribute("Air") == true
	if airborne then
		data.Fall = velocity.Y
	end
	local sliding = root:GetAttribute("SlideOn") == true
	local helm = root:GetAttribute("Helm") == true
	local speed = flat(velocity).Magnitude

	-- Estela al ir muy rápido
	data.Trail.Enabled = speed > 60 and not helm

	-- Inclinación: hacia delante al correr y hacia dentro en las curvas.
	local side = root.CFrame:VectorToObjectSpace(flat(velocity))
	local wanted = Vector2.zero
	if not helm and rig.Humanoid:GetState() ~= Enum.HumanoidStateType.Swimming then
		local amount = math.clamp((speed - 24) / 60, 0, 0.55)
		if speed > 1 then
			wanted = Vector2.new(side.X, side.Z).Unit * amount * (if airborne then 0.45 else 0.62)
		end
	end
	data.Lean = data.Lean:Lerp(wanted, 1 - math.exp(-10 * dt))
	data.Slide += ((if sliding then 1 else 0) - data.Slide) * (1 - math.exp(-20 * dt))

	local pose = A(data.Lean.Y, 0, -data.Lean.X)
	local pivot = 0.9

	-- Colgado de unos hilos (View/RingView): patalea como un títere.
	local haul = root:GetAttribute("HaulUntil")
	local hanging = type(haul) == "number" and haul > 0 and time() < haul
	if hanging then
		pose = A(0.25 + math.sin(now * 9) * 0.12, 0, math.sin(now * 13) * 0.3)
	end

	-- Dash: se tira de cabeza hacia ese lado.
	local dashAge = now - (data.DashAt or -9)
	if dashAge < 0.32 then
		local lean: Vector3 = data.DashLean or Vector3.new(0, 0, -1)
		local power = math.sin(math.clamp(dashAge / 0.32, 0, 1) * math.pi) * 0.75
		pose *= A(lean.Z * power, 0, -lean.X * power)
	end
	-- Voltereta del doble salto
	local flipAge = now - (data.FlipAt or -9)
	if flipAge < 0.44 and airborne then
		pose *= CFrame.fromAxisAngle(data.FlipAxis, ease(flipAge / 0.44) * TAU)
	end
	-- Tirabuzón al salir del agua
	local rollAge = now - (data.RollAt or -9)
	if rollAge < 0.6 and airborne then
		pose *= A(0, ease(rollAge / 0.6) * TAU * 2, 0)
	end
	-- Giro completo del ancla (lo pide WeaponView)
	local spin: number = data.Spin or 0
	if spin ~= 0 then
		pose *= A(0, spin, 0)
	end
	-- Aterrizaje: se agacha un instante.
	local drop = 0
	local landAge = now - (data.LandAt or -9)
	if landAge < 0.2 and not airborne then
		drop = math.sin(landAge / 0.2 * math.pi) * 0.55 * (data.LandForce or 0.3)
	end

	local slide: number = data.Slide
	if slide > 0.02 then
		pose = pose:Lerp(CFrame.new(0, -1.25, 0.5) * A(1.05, 0, 0.12), slide)
		rig.Override.RightHip = A(0.45, 0, 0.05)
		rig.Override.LeftHip = A(1.0, 0, -0.05)
		rig.Override.RightKnee = A(-0.15, 0, 0)
		rig.Override.LeftKnee = A(-1.35, 0, 0)
		data.Dust += dt
		if sliding and data.Dust > 0.045 then
			data.Dust = 0
			Fx.emit("Dust", feet(rig), 2, nil, 1.5)
		end
	elseif hanging then
		local kick = math.sin(now * 21)
		rig.Override.RightHip = A(0.5 + kick * 0.8, 0, 0.15)
		rig.Override.LeftHip = A(0.5 - kick * 0.8, 0, -0.15)
		rig.Override.RightKnee = A(-0.7 + kick * 0.4, 0, 0)
		rig.Override.LeftKnee = A(-0.7 - kick * 0.4, 0, 0)
	elseif rig.Override.RightHip then
		table.clear(rig.Override)
	end

	local final = CFrame.new(0, pivot - drop, 0) * pose * CFrame.new(0, -pivot, 0)
	rig.Extra.Root = if final == CFrame.identity then nil else final
end

function BodyView.start()
	table.insert(Rigs.Added, added)
	for _, rig in Rigs.All do
		added(rig)
	end
	RunService:BindToRenderStep("Cuerpos", Enum.RenderPriority.Camera.Value + 3, function(dt)
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		for _, rig in Rigs.All do
			if rig.IsLocal or (rig.Root.Position - eye).Magnitude < 400 then
				step(rig, now, dt)
			end
		end
	end)
	-- Llamas si te estás quemando
	local function watch(player: Player)
		local fire: { ParticleEmitter } = {}
		player:GetAttributeChangedSignal("Burning"):Connect(function()
			for _, emitter in fire do
				emitter:Destroy()
			end
			table.clear(fire)
			local rig = Rigs.All[player]
			if player:GetAttribute("Burning") and rig then
				table.insert(fire, Fx.stream("Fire", rig.Root, 22))
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return BodyView
