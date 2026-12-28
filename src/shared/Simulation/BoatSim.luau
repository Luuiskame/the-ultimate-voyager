--!strict
-- Física del barco: flota, acelera, gira, gasta combustible, frena contra las islas y se arrima
-- solo al muelle cuando nadie conduce.
--
-- Atributos en el casco (PrimaryPart):
--   Driver (UserId, 0 = nadie) · Throttle · Steer · Boosting · Fuel · FuelMax · SpeedMul · Frozen
-- Y los de la batalla final, que pone el servidor:
--   Endless (la caldera no se apaga) · Drag (0 a 1: lo que lo frena quien se le echa encima)
--   LeashAt y LeashReach (de ahí no sale) · WhirlAt, WhirlReach, WhirlPull y WhirlSpin (el remolino)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(script.Parent.Parent.Config.BoatConfig)
local RouteConfig = require(script.Parent.Parent.Config.RouteConfig)
local SimInput = require(script.Parent.SimInput)
local SimWorld = require(script.Parent.SimWorld)

local HANDLING = BoatConfig.Handling
local FUEL = BoatConfig.Fuel
local UP = Vector3.yAxis

local DOCK_RADIUS = 80 -- a esta distancia del amarre, el barco se acomoda solo
local BUMPER_TOP = 16
local BUMPER_BOTTOM = -3

local docks: { Vector3 } = {}
for _, stop in RouteConfig.Stops do
	table.insert(docks, Vector3.new(stop.Center.X + stop.BoatSpot.X, 0, stop.Center.Z + stop.BoatSpot.Y))
end

local BoatSim = {}

function BoatSim.nearestDock(position: Vector3): (Vector3?, number)
	local best: Vector3?, bestDistance = nil, math.huge
	for _, dock in docks do
		local distance = (Vector3.new(position.X, 0, position.Z) - dock).Magnitude
		if distance < bestDistance then
			best, bestDistance = dock, distance
		end
	end
	return best, bestDistance
end

local function round(value: number): number
	return math.round(value * 100) / 100
end

local function readDriver(root: BasePart): (boolean, number, number, boolean)
	local driverId = SimWorld.number(root, "Driver", 0)
	if driverId == 0 then
		return false, 0, 0, false
	end
	local player = Players:GetPlayerByUserId(driverId)
	local knowsInput = player and (SimWorld.IsServer or player == Players.LocalPlayer)
	if player and knowsInput then
		local move = SimInput.move(player)
		local context = player:FindFirstChild(SimInput.CONTEXT)
		local sprint = context and context:FindFirstChild("SprintAction") :: InputAction?
		return true, round(move.Y), round(move.X), sprint ~= nil and sprint:GetState() == true
	end
	-- Conduce otra persona: seguimos con lo último que supimos de su timón.
	return true,
		SimWorld.number(root, "Throttle", 0),
		SimWorld.number(root, "Steer", 0),
		root:GetAttribute("Boosting") == true
end

-- Rayos hacia abajo alrededor del casco: si "tocan" isla o muelle, empujan hacia el lado contrario.
local function probeShore(frame: CFrame): (Vector3, number)
	local push, twist = Vector3.zero, 0
	for _, offset in BoatConfig.Bumpers do
		local point = frame:PointToWorldSpace(offset)
		local origin = Vector3.new(point.X, BUMPER_TOP, point.Z)
		local hit = Workspace:Raycast(origin, UP * (BUMPER_BOTTOM - BUMPER_TOP), SimWorld.solidParams)
		if hit then
			local depth = math.clamp((hit.Position.Y - BUMPER_BOTTOM) / 4, 0.25, 1)
			local arm = Vector3.new(point.X - frame.Position.X, 0, point.Z - frame.Position.Z)
			local away = if arm.Magnitude > 0.1 then -arm.Unit else Vector3.zero
			push += away * depth
			twist += arm:Cross(away * depth).Y
			-- El empuje lateral separa; el giro lo aporta la proa o la popa que tocó.
			local side = frame.RightVector * (if offset.X >= 0 then -1 else 1)
			twist += arm:Cross(Vector3.new(side.X, 0, side.Z) * depth).Y * 0.03
		end
	end
	return push, twist
end

-- Cuánto se salió del pasillo de la ruta, apuntando hacia dentro. Cero si va bien.
function BoatSim.astray(position: Vector3): Vector3
	local lane = RouteConfig.Sea.Lane
	local side = math.max(math.abs(position.X) - lane.Side, 0) * -math.sign(position.X)
	return Vector3.new(side, 0, math.min(lane.Back - position.Z, 0))
end

-- Lo mismo con la zona de la batalla final: el agua no deja salir de ella.
local function leashed(root: BasePart, position: Vector3): Vector3
	local center = root:GetAttribute("LeashAt")
	if typeof(center) ~= "Vector3" then
		return Vector3.zero
	end
	local offset = Vector3.new(center.X - position.X, 0, center.Z - position.Z)
	local beyond = offset.Magnitude - SimWorld.number(root, "LeashReach", 400)
	return if beyond > 0 then offset.Unit * beyond else Vector3.zero
end

-- A qué velocidad corre el agua donde está el barco: solo se mueve en el remolino, más cuanto más cerca del centro.
local function current(root: BasePart, position: Vector3): Vector3
	local center = root:GetAttribute("WhirlAt")
	if typeof(center) ~= "Vector3" then
		return Vector3.zero
	end
	local offset = Vector3.new(center.X - position.X, 0, center.Z - position.Z)
	local distance = offset.Magnitude
	local depth = 1 - distance / SimWorld.number(root, "WhirlReach", 1)
	if depth <= 0 or distance < 1 then
		return Vector3.zero
	end
	local inward = offset / distance
	local strength = math.min(depth * 5, 1) * (0.35 + 0.65 * depth)
	return (inward * SimWorld.number(root, "WhirlPull", 0) + inward:Cross(UP) * SimWorld.number(root, "WhirlSpin", 0))
		* strength
end

function BoatSim.step(dt: number)
	local _, root = SimWorld.getBoat()
	if not root or root.Anchored or not SimWorld.isSimulated(root) then
		return
	end

	local cf = root.CFrame
	local flatLook = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	if flatLook.Magnitude < 0.05 then
		flatLook = Vector3.new(0, 0, -1)
	end
	local forward = flatLook.Unit
	local right = Vector3.new(-forward.Z, 0, forward.X)
	-- Todo se calcula respecto al agua, y al final se suma lo que corre ella.
	local flow = current(root, cf.Position)
	local velocity = root.AssemblyLinearVelocity - flow
	local speed, drift = velocity:Dot(forward), velocity:Dot(right)

	local hasDriver, throttle, steer, wantsBoost = readDriver(root)
	local endless = root:GetAttribute("Endless") == true
	local fuel = if endless then BoatConfig.Fuel.Max else SimWorld.number(root, "Fuel", 0)
	local speedMul = SimWorld.number(root, "SpeedMul", 1) * (1 - SimWorld.number(root, "Drag", 0))
	local boosting = hasDriver and wantsBoost and throttle > 0.1 and fuel > 0
	SimWorld.set(root, "Throttle", throttle)
	SimWorld.set(root, "Steer", steer)
	SimWorld.set(root, "Boosting", boosting)

	-- Motor
	local target = 0
	if throttle > 0 then
		local top = if fuel <= 0
			then HANDLING.RowSpeed
			elseif boosting then HANDLING.BoostSpeed * speedMul
			else HANDLING.MaxSpeed * speedMul
		target = throttle * top
	elseif throttle < 0 then
		target = throttle * (if fuel <= 0 then HANDLING.RowSpeed else HANDLING.ReverseSpeed)
	end
	local rate = if math.abs(target) > math.abs(speed) then HANDLING.Accel else HANDLING.Brake
	if boosting then
		rate *= 1.5
	end
	speed += math.clamp(target - speed, -rate * dt, rate * dt)
	drift *= math.exp(-HANDLING.SideGrip * dt)

	if fuel > 0 and not endless and math.abs(throttle) > 0.05 then
		local use = FUEL.PerSecond * math.abs(throttle) * (if boosting then FUEL.BoostMultiplier else 1)
		SimWorld.set(root, "Fuel", math.max(fuel - use * dt, 0))
	end

	-- Giro: siempre gira algo aunque vaya lento, y más cuando corre.
	local agility = math.clamp(math.abs(speed) / 26, 0.35, 1)
	local direction = if speed < -2 then -1 else 1
	local yawRate = -steer * HANDLING.TurnRate * agility * direction

	-- Costa y muelles
	local push, twist = probeShore(cf)
	local planar = forward * speed + right * drift
	if push.Magnitude > 0.01 then
		local away = push.Unit
		local into = planar:Dot(away)
		if into < 0 then
			planar -= away * into * 1.15
		end
		planar += away * math.min(push.Magnitude, 2) * 40 * dt
		yawRate += math.clamp(twist * 0.02, -0.5, 0.5)
	end

	-- La corriente: cuanto más lejos, menos deja alejarse.
	local pull = BoatSim.astray(cf.Position) + leashed(root, cf.Position)
	if pull.Magnitude > 0.01 then
		local inward = pull.Unit
		local grip = math.min(pull.Magnitude / 80, 1)
		planar -= inward * math.min(planar:Dot(inward), 0) * grip
		planar += inward * 34 * grip * dt
	end

	-- Atraque automático
	if math.abs(throttle) < 0.05 and push.Magnitude < 0.01 then
		local dock, distance = BoatSim.nearestDock(cf.Position)
		if dock and distance < DOCK_RADIUS then
			local offset = Vector3.new(dock.X - cf.Position.X, 0, dock.Z - cf.Position.Z)
			local wanted = offset * 0.8
			if wanted.Magnitude > 12 then
				wanted = wanted.Unit * 12
			end
			-- Desde la velocidad real, sin el freno del motor: si no, llegaría a paso de tortuga.
			planar = Vector3.new(velocity.X, 0, velocity.Z):Lerp(wanted, 1 - math.exp(-1.6 * dt))
			if not hasDriver or math.abs(steer) < 0.05 then
				-- Se alinea con el muelle (proa hacia -Z, el rumbo de la ruta).
				local yawError = math.atan2(forward.X, -forward.Z)
				yawRate += math.clamp(yawError * 0.9, -0.6, 0.6)
			end
		end
	end

	-- Fin de la travesía: se detiene suave. Si se clavara en seco, la tripulación saldría despedida.
	if root:GetAttribute("Frozen") == true then
		planar = Vector3.new(velocity.X, 0, velocity.Z) * math.exp(-1.3 * dt)
		yawRate = 0
	end

	-- Flotación con un balanceo suave
	local now = time()
	local floatY = RouteConfig.WaterLevel + BoatConfig.RideHeight + math.sin(now * 1.25) * 0.28
	local rise = math.clamp((floatY - cf.Position.Y) * 6, -30, 30)
	root.AssemblyLinearVelocity = planar + flow + UP * rise

	local cruise = math.clamp(speed / HANDLING.MaxSpeed, 0, 1.4)
	-- Poco ángulo: con 65 studs de media eslora, un grado ya son más de un stud en la punta.
	local pitch = math.sin(now * 0.9) * 0.005 + cruise * 0.011
	local roll = math.sin(now * 0.7) * 0.01 - steer * cruise * 0.04
	local level = CFrame.lookAlong(cf.Position, forward) * CFrame.Angles(pitch, 0, roll)
	local axis, angle = (cf.Rotation:Inverse() * level.Rotation):ToAxisAngle()
	local spin = cf:VectorToWorldSpace(axis * angle) * 6
	root.AssemblyAngularVelocity = Vector3.new(spin.X, yawRate, spin.Z)
end

return BoatSim
