--!strict
-- El corro de un jefe: la raya que hay en el suelo mientras pelea y los hilos que bajan a por quien se queda fuera. Las reglas,
-- en server/Services/Monsters/Ring; el vuelo, en la simulación (MovementSim). Aquí solo se dibuja.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Fx = require(script.Parent.Fx)
local Rigs = require(script.Parent.Rigs)

type Rig = Rigs.Rig

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local TAU = math.pi * 2
local Block = Enum.PartType.Block

local THREAD = rgb(162, 112, 34) -- como los hilos del Tragamares
local ALERT = rgb(196, 78, 24)
local GAP = 11 -- studs de una raya a la siguiente
local SKY = 70 -- desde qué altura bajan los hilos
-- De dónde cuelga: las dos manos, los dos pies y la nuca.
local HANGS = {
	Vector3.new(-1.4, 0.6, 0),
	Vector3.new(1.4, 0.6, 0),
	Vector3.new(-0.6, -2.4, 0),
	Vector3.new(0.6, -2.4, 0),
	Vector3.new(0, 1.8, 0.3),
}

local RingView = {}

-- La raya -----------------------------------------------------------------------------------------------------

type Dash = { Part: Part, At: CFrame, Angle: number }
type Circle = { Dashes: { Dash }, Home: Vector3, Edge: number, Alert: number, Shown: number }
local circles: { [Instance]: Circle } = {}

local function draw(home: Vector3, edge: number): Circle
	local dashes: { Dash } = {}
	local count = math.max(math.floor(edge * TAU / GAP), 8)
	for index = 1, count do
		local angle = index / count * TAU
		local spot = home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * edge
		-- Se pega al suelo que haya; donde no lo hay (una rampa, un hueco) o sube una roca, no se pinta
		local hit = Workspace:Raycast(spot + UP * 14, UP * -30, SimWorld.groundParams)
		if hit and math.abs(hit.Position.Y - home.Y) < 12 then
			local along = CFrame.lookAlong(hit.Position, Vector3.new(-math.sin(angle), 0, math.cos(angle)))
			local tilt = hit.Normal:Lerp(UP, 0.2).Unit
			local look = along.LookVector - tilt * along.LookVector:Dot(tilt)
			table.insert(dashes, {
				Part = Fx.take(Block, THREAD, Enum.Material.Neon, 1),
				At = CFrame.lookAlong(hit.Position + tilt * 0.12, look, tilt),
				Angle = angle,
			})
		end
	end
	return { Dashes = dashes, Home = home, Edge = edge, Alert = 0, Shown = 0 }
end

local function erase(circle: Circle)
	for _, dash in circle.Dashes do
		Fx.give(dash.Part)
	end
end

local function stepCircle(circle: Circle, now: number, dt: number, outside: boolean)
	circle.Shown = math.min(circle.Shown + dt * 1.6, 1)
	circle.Alert += ((if outside then 1 else 0) - circle.Alert) * (1 - math.exp(-8 * dt))
	local alert = circle.Alert
	local color = THREAD:Lerp(ALERT, alert)
	for _, dash in circle.Dashes do
		-- Al empezar la pelea se pinta dando la vuelta; a quien está fuera, la raya le late
		local drawn = math.clamp(circle.Shown * 1.4 - dash.Angle / TAU * 0.4, 0, 1)
		local beat = 0.5 + 0.5 * math.sin(now * (3 + alert * 5) - dash.Angle * 6)
		local part = dash.Part
		part.Size = Vector3.new(0.7 + alert * (0.5 + beat * 0.7), 0.16, (5 + alert * 2) * drawn + 0.05)
		part.CFrame = dash.At
		part.Color = color
		part.Transparency = 1 - drawn * (0.55 + beat * 0.2 + alert * 0.25)
	end
end

-- Los hilos ---------------------------------------------------------------------------------------------------

type Strings = { Parts: { Part }, Age: number, Sky: Vector3 }
local hung: { [Rig]: Strings } = {}

local function unhook(rig: Rig)
	local strings = hung[rig]
	if strings then
		hung[rig] = nil
		for _, part in strings.Parts do
			Fx.give(part)
		end
	end
end

-- A quien van a soltar: hasta cuándo lo llevan en vilo.
local function lifted(rig: Rig): boolean
	local finish = rig.Root:GetAttribute("HaulUntil")
	return type(finish) == "number" and finish > 0 and time() < finish + 0.1
end

local function stepStrings(rig: Rig, dt: number)
	if not lifted(rig) then
		if hung[rig] then
			local root = rig.Root
			unhook(rig)
			Fx.emit("Star", root.Position, 10, rgb(255, 214, 120))
			Audio.play("Cuerda", root.Position, 1, 1.7)
		end
		return
	end
	local root = rig.Root
	local strings = hung[rig]
	if not strings then
		local parts: { Part } = {}
		for _ = 1, #HANGS do
			table.insert(parts, Fx.take(Block, THREAD, Enum.Material.Neon, 0))
		end
		strings = { Parts = parts, Age = 0, Sky = root.Position + UP * SKY }
		hung[rig] = strings
		Fx.emit("Spark", root.Position, 14, rgb(255, 214, 120), 2)
		Audio.play("Latigazo", root.Position, 1, 1.2)
		Audio.play("Cuerda", root.Position, 1.2, 0.9)
		if rig.IsLocal then
			CameraController.shake(0.5)
		end
	end
	local held = strings :: Strings
	held.Age += dt
	-- La mano que tira va por delante: los hilos se inclinan hacia donde lo llevan
	local ahead = rig.Root:GetAttribute("HaulTo")
	local goal = (if typeof(ahead) == "Vector3" then ahead else root.Position) + UP * SKY
	held.Sky = held.Sky:Lerp(goal, 1 - math.exp(-2.4 * dt))
	local reach = math.min(held.Age / 0.12, 1) -- bajan de golpe
	for index, part in held.Parts do
		local hang = root.CFrame * HANGS[index]
		local top = held.Sky + (hang - root.Position) * 2.4
		local foot = top:Lerp(hang, reach)
		local shake = math.sin(held.Age * 46 + index * 2) * 0.12
		part.Size = Vector3.new(0.16, 0.16, math.max((foot - top).Magnitude, 0.05))
		part.CFrame = CFrame.lookAt((foot + top) / 2 + Vector3.new(shake, 0, -shake), foot)
	end
end

function RingView.start()
	local monsters = ReplicatedStorage:WaitForChild("State"):WaitForChild("Monsters")
	table.insert(Rigs.Removed, unhook)
	RunService:BindToRenderStep("Corro", Enum.RenderPriority.Camera.Value + 6, function(dt)
		local now = os.clock()
		for holder, circle in circles do
			if holder.Parent ~= monsters or holder:GetAttribute("Awake") ~= true then
				circles[holder] = nil
				erase(circle)
			end
		end
		local outside = Players.LocalPlayer:GetAttribute("Ring") ~= nil
		for _, holder in monsters:GetChildren() do
			local edge, home = holder:GetAttribute("Edge"), holder:GetAttribute("Home")
			if holder:GetAttribute("Awake") == true and type(edge) == "number" and typeof(home) == "Vector3" then
				local circle = circles[holder]
				if not circle then
					circle = draw(home, edge)
					circles[holder] = circle
				end
				stepCircle(circle, now, dt, outside)
			end
		end
		for _, rig in Rigs.All do
			stepStrings(rig, dt)
		end
	end)
end

return RingView
