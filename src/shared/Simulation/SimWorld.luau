--!strict
-- Lo que la simulación necesita saber del mundo: el barco, el mapa y con qué chocan los rayos.
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(script.Parent.Parent.Config.BoatConfig)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)

local SimWorld = {}

SimWorld.IsServer = RunService:IsServer()

-- Suelo pisable: mapa + terreno + barco.
SimWorld.groundParams = RaycastParams.new()
SimWorld.groundParams.FilterType = Enum.RaycastFilterType.Include
SimWorld.groundParams.IgnoreWater = true
-- Solo mapa + terreno (para que el barco no se detecte a sí mismo).
SimWorld.solidParams = RaycastParams.new()
SimWorld.solidParams.FilterType = Enum.RaycastFilterType.Include
SimWorld.solidParams.IgnoreWater = true

local knownMap: Instance?
local knownBoats: Instance?
local grouped = false

function SimWorld.refresh()
	-- El barco no choca con el grupo "Default", así que un rayo normal lo atravesaría: estos van con
	-- el grupo de los jugadores, que sí lo pisa. (Los grupos los registra el servidor al arrancar.)
	if not grouped and PhysicsService:IsCollisionGroupRegistered("Players") then
		grouped = true
		SimWorld.groundParams.CollisionGroup = "Players"
	end
	local map = Workspace:FindFirstChild(GameConfig.Folders.Map)
	local boats = Workspace:FindFirstChild(GameConfig.Folders.Boats)
	if map == knownMap and boats == knownBoats then
		return
	end
	knownMap, knownBoats = map, boats
	local solid: { Instance } = { Workspace.Terrain }
	if map then
		table.insert(solid, map)
	end
	local ground = table.clone(solid)
	if boats then
		table.insert(ground, boats)
	end
	SimWorld.solidParams.FilterDescendantsInstances = solid
	SimWorld.groundParams.FilterDescendantsInstances = ground
end

function SimWorld.getBoat(): (Model?, BasePart?)
	local boats = Workspace:FindFirstChild(GameConfig.Folders.Boats)
	local model = boats and boats:FindFirstChild("Boat")
	if model and model:IsA("Model") then
		return model, model.PrimaryPart
	end
	return nil, nil
end

function SimWorld.isSimulated(instance: Instance): boolean
	return RunService:GetPredictionStatus(instance) ~= Enum.PredictionStatus.None
end

-- Velocidad horizontal de un punto de la cubierta (avance + giro; el balanceo no cuenta).
function SimWorld.velocityAt(part: BasePart, position: Vector3): Vector3
	local arm = position - part.Position
	local yaw = part.AssemblyAngularVelocity.Y
	local linear = part.AssemblyLinearVelocity
	return Vector3.new(linear.X + yaw * arm.Z, 0, linear.Z - yaw * arm.X)
end

-- Media manga del casco a esa altura de la eslora (la planta de BoatConfig).
function SimWorld.beamAt(z: number): number
	local outline = BoatConfig.Outline
	for index = 2, #outline do
		local front, back = outline[index - 1], outline[index]
		if z <= back.Y then
			local t = math.clamp((z - front.Y) / (back.Y - front.Y), 0, 1)
			return front.X + (back.X - front.X) * t
		end
	end
	return outline[#outline].X
end

-- Marco "al costado" del barco: solo rumbo y posición horizontal, sin el balanceo.
function SimWorld.heading(part: BasePart): CFrame
	local position, look = part.Position, part.CFrame.LookVector
	return CFrame.lookAlong(Vector3.new(position.X, 0, position.Z), Vector3.new(look.X, 0, look.Z))
end

-- Escribe un atributo solo si cambia: menos tráfico y menos trabajo al re-simular.
function SimWorld.set(instance: Instance, name: string, value: any)
	if instance:GetAttribute(name) ~= value then
		instance:SetAttribute(name, value)
	end
end

function SimWorld.number(instance: Instance, name: string, default: number): number
	local value = instance:GetAttribute(name)
	return if type(value) == "number" then value else default
end

return SimWorld
