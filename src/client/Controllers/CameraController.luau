--!strict
-- Cámara al hombro encima de la cámara normal de Roblox: esta la mueve como siempre y, justo
-- después, le sumamos el desplazamiento, las sacudidas y el retroceso (y los quitamos antes del
-- siguiente cuadro para no acumularlos).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Input = require(script.Parent.Input)
local Settings = require(script.Parent.Settings)

local player = Players.LocalPlayer
local settings: any = UserSettings():GetService("UserGameSettings")

local IS_STUDIO = RunService:IsStudio()
local ZOOM = 11
local HELM_ZOOM = 52 -- lejos: el barco mide 130 studs
local WATCH_ZOOM = 17 -- mirando a otra persona
local WATCH_TILT = math.rad(13) -- y más abajo, para que no la tape la tarjeta de volver
local FOV = 74
local STEEP = math.rad(78)
local PULL_TOUCH, PULL_GAMEPAD = 3.6, 2.2 -- por segundo
local PULL_TOP = math.rad(24) -- por segundo, como mucho
local LET_GO = math.rad(16) -- girando a más de esto por segundo, la ayuda se apaga del todo
-- Cuánto gira la cámara de Roblox por cada píxel que se mueve el dedo (su TouchBinding), y lo que le queda al mirar del todo
-- hacia arriba o hacia abajo.
local TOUCH_TURN = Vector2.new(0.01745, 0.01152)
local STIFF = 0.25

local CameraController = {}

-- Cámara sin sacudidas: con esta se apunta.
CameraController.Aim = CFrame.identity
CameraController.AtHelm = false
-- Los efectos visuales piden mirar a cámara mientras se pelea (ver WeaponView).
CameraController.FaceCamera = false
-- Ayuda de apuntado con el dedo o el mando: hacia dónde se deja llevar la mira (lo decide WeaponView).
CameraController.Pull = nil :: Vector3?
-- A quién se mira, si no es a uno mismo: a otra persona, mientras se está fuera (Ui/ReviveUi, que también pone el CameraSubject).
CameraController.Watching = nil :: BasePart?
-- Cuánto manda ahora la cámara de una escena, de 0 a 1 (ver stage).
CameraController.Scene = 0
-- A cuánto está girando la mirada quien juega, en radianes por segundo (sin contar la ayuda).
CameraController.Turning = 0

local clean: CFrame? = nil
local dragged = 0 -- lo girado con drag desde el último cuadro
local finger: InputBinding? = nil -- el dedo, para la cámara de Roblox: aquí se le dice cuánto gira
local trauma = 0
local kickPitch, kickVelocity = 0, 0
local zoom = ZOOM
local fov = FOV
local fovPunch = 0
local shoulder = Vector3.new(2.6, 1, 0)
local tilt = 0
local drawn = false -- la cámara que se ve no es con la que se apunta: hay una foto o una escena

type Scene = { View: (age: number) -> CFrame?, Began: number, Seconds: number, Fov: number }
local scene: Scene? = nil

function CameraController.shake(amount: number)
	trauma = math.min(trauma + amount, 1)
end

-- Sacudida según lo lejos que pasó.
function CameraController.shakeFrom(position: Vector3, amount: number, range: number)
	local distance = (CameraController.Aim.Position - position).Magnitude
	if distance < range then
		CameraController.shake(amount * (1 - distance / range))
	end
end

function CameraController.kick(degrees: number)
	kickVelocity += degrees * 26
end

function CameraController.punch(degrees: number)
	-- En negativo, acerca: para coger impulso
	fovPunch = if degrees < 0 then math.min(fovPunch, degrees) else math.max(fovPunch, degrees)
end

function CameraController.look(direction: Vector3)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude > 0.05 then
		local position = Workspace.CurrentCamera.CFrame.Position
		clean = CFrame.lookAlong(position, (flat.Unit + Vector3.new(0, -0.12, 0)).Unit)
	end
end

-- Una escena: durante unos segundos se ve lo que diga `view` (que recibe los segundos que lleva; nil = se acabó). Es solo lo
-- que se dibuja: quien juega puede seguir moviéndose y apuntando igual que siempre.
function CameraController.stage(view: (age: number) -> CFrame?, seconds: number, wide: number?)
	scene = { View = view, Began = os.clock(), Seconds = seconds, Fov = wide or 50 }
end

-- Gira la mirada sin pasar por la cámara de Roblox.
function CameraController.turn(yaw: number, pitch: number)
	if clean then
		dragged += math.abs(yaw) + math.abs(pitch)
		local x, y = clean:ToEulerAnglesYXZ()
		clean = CFrame.new(clean.Position) * CFrame.fromEulerAnglesYXZ(math.clamp(x + pitch, -STEEP, STEEP), y + yaw, 0)
	end
end

-- La gira lo mismo que lo haría esa cámara si el dedo se mueve `moved` píxeles: es para los que empezaron en un botón, que ella
-- no ve (Controllers/Fingers).
function CameraController.drag(moved: Vector2)
	local turn = moved * (if finger then finger.Vector2Scale * finger.Scale else TOUCH_TURN)
	local pitch = CameraController.Aim:ToEulerAnglesYXZ()
	if turn.Y * pitch < 0 then
		-- Alejarse del horizonte cuesta cada vez más
		turn *= Vector2.new(1, STIFF + (1 - STIFF) * (1 - (2 * math.abs(pitch) / math.pi) ^ 0.75))
	end
	CameraController.turn(-turn.X, -turn.Y)
end

-- La mira se deja llevar hacia Pull, pero manda quien juega: en cuanto gira la cámara, ya no tira nada.
local function pulled(from: CFrame, turned: number, dt: number): CFrame
	local point = CameraController.Pull
	if not point or Input.MenuOpen or CameraController.AtHelm then
		return from
	end
	local wanted = point - CameraController.Aim.Position
	local angle = from.LookVector:Angle(wanted)
	local free = 1 - math.min(turned / math.max(dt, 1 / 240) / LET_GO, 1)
	local force = if Input.isTouch() then PULL_TOUCH else PULL_GAMEPAD
	local step = math.min(angle * force, PULL_TOP) * free * dt
	if angle < 0.002 or step <= 0 then
		return from
	end
	return CFrame.lookAlong(from.Position, from.LookVector:Lerp(wanted.Unit, math.min(step / angle, 1)))
end

local function before()
	local camera = Workspace.CurrentCamera
	if clean then
		camera.CFrame = clean
	end
end

local function setZoom(value: number)
	if value > player.CameraMaxZoomDistance then
		player.CameraMaxZoomDistance = value
		player.CameraMinZoomDistance = value
	else
		player.CameraMinZoomDistance = value
		player.CameraMaxZoomDistance = value
	end
end

local function after(dt: number)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local watching = CameraController.Watching
	local root = watching or character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local turned = dragged + (if clean then clean.LookVector:Angle(camera.CFrame.LookVector) else 0)
	dragged = 0
	clean = camera.CFrame
	CameraController.Turning += (turned / math.max(dt, 1 / 240) - CameraController.Turning) * (1 - math.exp(-18 * dt))

	local menu = Input.MenuOpen
	if not Input.isTouch() then
		UserInputService.MouseBehavior = if menu then Enum.MouseBehavior.Default else Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = menu
	end
	settings.RotationType = if CameraController.FaceCamera
		then Enum.RotationType.CameraRelative
		else Enum.RotationType.MovementRelative

	local helm = root ~= nil and root:GetAttribute("Helm") == true
	CameraController.AtHelm = helm
	local far = if helm then HELM_ZOOM elseif watching then WATCH_ZOOM else ZOOM
	zoom += (far - zoom) * (1 - math.exp(-5 * dt))
	setZoom(zoom)

	local wanted = if helm then Vector3.new(0, 12, 0) else Vector3.new(2.6, 1, 0)
	shoulder = shoulder:Lerp(wanted, 1 - math.exp(-7 * dt))
	tilt += ((if watching then WATCH_TILT else 0) - tilt) * (1 - math.exp(-7 * dt))

	local base = camera.CFrame
	local target = base:PointToWorldSpace(shoulder)
	if root and not helm then
		-- Que el hombro no atraviese paredes.
		local from = root.Position + Vector3.new(0, 1.5, 0)
		local hit = Workspace:Raycast(from, target - from, SimWorld.groundParams)
		if hit then
			target = hit.Position + hit.Normal * 0.35
		end
	end
	local aim = CFrame.lookAlong(target, base.LookVector)
	CameraController.Aim = aim
	clean = pulled(base, turned, dt)

	-- Velocidad = más campo de visión
	local speed = 0
	if root then
		local platform = Vector3.zero
		local _, boat = SimWorld.getBoat()
		if boat and root:GetAttribute("OnBoat") == true then
			platform = SimWorld.velocityAt(boat, root.Position)
		end
		local relative = root.AssemblyLinearVelocity - platform
		speed = Vector3.new(relative.X, 0, relative.Z).Magnitude
		if helm then
			speed = platform.Magnitude * 0.6
		end
	end
	fovPunch *= math.exp(-6 * dt)
	local wantedFov = FOV + math.clamp((speed - 28) * 0.22, 0, 14) + fovPunch
	fov += (wantedFov - fov) * (1 - math.exp(-9 * dt))
	camera.FieldOfView = fov

	-- Retroceso (muelle) y sacudida
	kickVelocity += (-kickPitch * 210 - kickVelocity * 22) * math.min(dt, 1 / 30)
	kickPitch += kickVelocity * math.min(dt, 1 / 30)
	trauma = math.max(trauma - dt * 1.7, 0)
	local shake = CFrame.identity
	if trauma > 0 then
		local power = trauma * trauma
		local t = os.clock() * 23
		shake = CFrame.Angles(
			math.rad(math.noise(t, 1) * 5 * power),
			math.rad(math.noise(t, 2) * 5 * power),
			math.rad(math.noise(t, 3) * 7 * power)
		) + Vector3.new(math.noise(t, 4), math.noise(t, 5), 0) * power * 1.6
	end
	camera.CFrame = aim * CFrame.Angles(math.rad(kickPitch) - tilt, 0, 0) * shake

	drawn = false
	local show, share = scene, 0
	if show then
		local age = os.clock() - show.Began
		local frame = if age < show.Seconds then show.View(age) else nil
		if frame then
			-- Entra y sale con suavidad
			share = math.clamp(math.min(age / 0.7, (show.Seconds - age) / 0.6), 0, 1)
			share = share * share * (3 - 2 * share)
			camera.CFrame = camera.CFrame:Lerp(frame * shake, share)
			camera.FieldOfView = fov + (show.Fov - fov) * share
			drawn = true
		else
			scene = nil
		end
	end
	CameraController.Scene = share

	-- Modo foto para pruebas: workspace:SetAttribute("FotoCam", CFrame) desde la consola de Studio.
	local photo = if IS_STUDIO then Workspace:GetAttribute("FotoCam") else nil
	if typeof(photo) == "CFrame" then
		drawn = true
		camera.CFrame = photo
		camera.Focus = photo -- Roblox dibuja el terreno con detalle alrededor de este punto
	end
end

-- La velocidad elegida en los ajustes.
local function tune()
	if finger then
		finger.Scale = Settings.LookSpeed
	end
end

-- La cámara lee el dedo de los InputContexts de su PlayerModule. Los que hay en LocalPlayer se llaman igual, pero no mueven nada.
local function findFinger()
	local found: Instance? = StarterPlayer
	for _, name in { "PlayerModule", "InputContexts", "CameraContext", "CameraRotationAction", "TouchBinding" } do
		found = found and found:WaitForChild(name, 30)
	end
	if found and found:IsA("InputBinding") then
		finger = found
		tune()
	end
end

function CameraController.start()
	task.spawn(findFinger)
	table.insert(Settings.Changed, tune)
	RunService:BindToRenderStep("CamaraAntes", Enum.RenderPriority.Camera.Value - 1, before)
	RunService:BindToRenderStep("CamaraDespues", Enum.RenderPriority.Camera.Value + 1, after)
	player.CharacterAdded:Connect(function()
		trauma, kickPitch, kickVelocity = 0, 0, 0
	end)
	-- Las escenas y la foto solo se dibujan: la simulación sigue apuntando con la cámara de verdad.
	RunService.PreAnimation:Connect(function()
		if drawn then
			Workspace.CurrentCamera.CFrame = CameraController.Aim
		end
	end)
end

return CameraController
