--!strict
-- Simulación predicha (Server Authority).
--
-- Este módulo corre IGUAL en el servidor y en cada cliente, a 60 pasos por segundo. El cliente se
-- adelanta y juega al instante; el servidor tiene la última palabra y, si difieren, el cliente
-- rebobina y repite los pasos. Por eso dentro de esta carpeta hay reglas estrictas:
--   * Todo estado que cambia va en ATRIBUTOS (raíz del personaje, Humanoid o raíz del barco).
--     Nada de variables Luau que recuerden cosas entre pasos.
--   * La única entrada son los InputActions (SimInput) y la cámara del jugador.
--   * Nada de math.random, os.clock, esperas, sonidos ni RemoteEvents. Para el tiempo, time().
-- Efectos, sonidos y daño viven fuera: el cliente los pinta leyendo los atributos.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(script.Parent.Config.GameConfig)
local BoatSim = require(script.BoatSim)
local MovementSim = require(script.MovementSim)
local SimInput = require(script.SimInput)
local SimWorld = require(script.SimWorld)
local Types = require(script.SimTypes)
local WeaponSim = require(script.WeaponSim)

local Simulation = {}
local started = false

local function setupCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	-- Un tropezón no debe quitarte el control. No se replica: se hace en ambos lados.
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
end

local function watchPlayer(player: Player)
	if SimWorld.IsServer then
		SimInput.createContext(player)
	end
	player.CharacterAdded:Connect(setupCharacter)
	if player.Character then
		task.spawn(setupCharacter, player.Character)
	end
end

-- Personaje listo para simular, o nil. En un cliente, solo el suyo: la cámara de los demás solo la
-- conoce el servidor.
local function simulated(player: Player): (BasePart?, Humanoid?)
	if not SimWorld.IsServer and player ~= Players.LocalPlayer then
		return nil, nil
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) or humanoid.Health <= 0 or not SimWorld.isSimulated(root) then
		return nil, nil
	end
	return root, humanoid
end

-- El barco en el que viajas se predice SIEMPRE. En modo automático Roblox puede tardar un minuto
-- largo en empezar a predecirlo, y mientras tanto el timón responde tarde y tú, que sí vas
-- adelantado, das tirones sobre una cubierta que no lo va (unas 30 correcciones por segundo).
local function predictBoat(player: Player)
	local boats = Workspace:WaitForChild(GameConfig.Folders.Boats)
	local function apply()
		local _, root = SimWorld.getBoat()
		if root then
			local aboard = player:GetAttribute("InVoyage") == true
			RunService:SetPredictionMode(root, if aboard then Enum.PredictionMode.On else Enum.PredictionMode.Automatic)
		end
	end
	local function watch(model: Instance)
		if model:IsA("Model") then
			-- El casco puede llegar un instante después que el modelo.
			model:GetPropertyChangedSignal("PrimaryPart"):Connect(apply)
		end
		apply()
	end
	boats.ChildAdded:Connect(watch)
	for _, model in boats:GetChildren() do
		watch(model)
	end
	player:GetAttributeChangedSignal("InVoyage"):Connect(apply)
end

local function step(dt: number)
	SimWorld.refresh()
	BoatSim.step(dt)

	-- Al terminar el viaje el barco se congela y la tripulación también: quien llevaba el timón todavía
	-- tiene pulsado "adelante" y, si no, se caería por la proa detrás del cartel del final.
	local _, boat = SimWorld.getBoat()
	local over = boat ~= nil and boat:GetAttribute("Frozen") == true

	local now = time()
	for _, player in Players:GetPlayers() do
		local root, humanoid = simulated(player)
		local context = player:FindFirstChild(SimInput.CONTEXT)
		if not (root and humanoid and context) then
			continue
		end

		local still = over and player:GetAttribute("InVoyage") == true
		local held = if still then 0 else SimInput.heldMask(player, context, humanoid)
		local before = SimWorld.number(root, "InHeld", 0)
		SimWorld.set(root, "InHeld", held)

		local cameraState = player:GetCameraState() :: any
		local camera: CFrame = if cameraState then cameraState.CFrame else root.CFrame

		-- Hacia dónde apunta (arriba/abajo): los demás lo usan para dibujar tu arma.
		SimWorld.set(humanoid, "AimY", math.round(camera.LookVector.Y * 20) / 20)

		local frame: Types.Frame = {
			Player = player,
			Humanoid = humanoid,
			Root = root,
			Context = context,
			Now = now,
			Camera = camera,
			Look = camera.LookVector,
			Held = held,
			Pressed = bit32.band(held, bit32.bnot(before)),
			Move = if still then Vector3.zero else SimInput.direction(player, camera.LookVector),
			Airborne = false,
			Swimming = false,
			Stroke = nil,
			Climbing = false,
			AtHelm = false,
			Caught = false,
			Platform = Vector3.zero,
			Driven = false,
		}
		MovementSim.step(frame, dt)
		WeaponSim.step(frame, dt)
		MovementSim.finish(frame)
	end
end

function Simulation.start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	if RunService:IsClient() then
		task.spawn(predictBoat, Players.LocalPlayer)
	end
	-- Orden de cada paso: controles de Roblox (prioridad 2000) → nosotros (2500) → el Humanoid calcula
	-- sus fuerzas → física. Con BindToSimulation llegaríamos DESPUÉS del Humanoid: frenaría en seco
	-- al soltar las teclas en el aire y resistiría cada cambio de velocidad. También se re-simula.
	RunService:BindToAnimation(step, Enum.StepFrequency.Hz60, 2500)
end

return Simulation
