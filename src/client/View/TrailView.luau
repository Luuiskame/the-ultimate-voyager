--!strict
-- El rastro de luz de Su Piojeza: al partírsele los hilos, uno se quedó enganchado y se fue desenrollando detrás de ella. Lleva
-- hasta su escenario: por el mar, del sitio donde cayó el Tragamares al muelle de El Faro Viejo, y por tierra, del muelle a la plaza.
--
-- Los puntos los pone el servidor (State.Trail, desde Services/Voyage) y están mientras ella siga en pie. Aquí se enseña solo el
-- trozo que le queda por delante a cada persona: lo que ya ha pasado se apaga.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Sculpt = require(script.Parent.Sculpt)

local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local M = Enum.Material

local AHEAD = 16 -- cuántas migas se ven a la vez
local END = 34 -- a esta distancia de la última ya no hace falta
local PACE = 0.045 -- al aparecer, el hilo se va tendiendo: segundos entre una miga y la siguiente
local GEM, THREAD, SPARK = rgb(160, 108, 52), rgb(150, 104, 30), rgb(255, 214, 120)

local TrailView = {}

type Crumb = { Gem: Part, Thread: Part }
local crumbs: { Crumb } = {}
local points: { Vector3 } = {}
local born = 0
local shown = false

local function level(position: Vector3): Vector3
	return Vector3.new(position.X, 0, position.Z)
end

local function read(text: string)
	table.clear(points)
	for x, y, z in string.gmatch(text, "([^%s;]+) ([^%s;]+) ([^%s;]+)") do
		table.insert(points, Vector3.new(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0))
	end
	born = os.clock()
end

local function hide()
	if not shown then
		return
	end
	shown = false
	for _, crumb in crumbs do
		crumb.Gem.CFrame, crumb.Thread.CFrame = Sculpt.PARKED, Sculpt.PARKED
	end
end

-- Desde dónde se mira: los pies de quien juega o, si está fuera de combate, los de quien esté siguiendo.
local function eyes(): Vector3?
	local character = player.Character
	local root: any = CameraController.Watching or (character and character:FindFirstChild("HumanoidRootPart"))
	return if root then root.Position else nil
end

local function closest(from: Vector3): number
	local best, distance = 1, math.huge
	for index, point in points do
		local gap = level(point - from).Magnitude
		if gap < distance then
			best, distance = index, gap
		end
	end
	return best
end

-- Las que ya han quedado debajo del barco atravesarían la cubierta.
local function under(hull: BasePart?, point: Vector3): boolean
	if not hull then
		return false
	end
	local offset = hull.CFrame:PointToObjectSpace(point)
	return math.abs(offset.X) < BoatConfig.Hull.X / 2 + 3 and math.abs(offset.Z) < BoatConfig.Hull.Z / 2 + 6
end

local parts: { BasePart }, frames: { CFrame } = {}, {}
local twinkle = 0

local function step(dt: number)
	local from = eyes()
	local count = #points
	if count == 0 or not from or player:GetAttribute("InVoyage") ~= true or CameraController.Scene > 0.2 then
		hide()
		return
	end
	if level(points[count] - from).Magnitude < END then
		hide()
		return
	end
	shown = true
	table.clear(parts)
	table.clear(frames)
	local now = os.clock()
	local eye = Workspace.CurrentCamera.CFrame.Position
	local _, hull = SimWorld.getBoat()
	local first = closest(from)
	if level(points[first] - from).Magnitude < 16 then
		first += 1 -- esa ya está
	end
	twinkle -= dt
	local spark = twinkle <= 0
	if spark then
		twinkle = 0.09
	end
	local before: Vector3? = nil
	for index = 1, AHEAD do
		local crumb = crumbs[index]
		local at = first + index - 1
		local point = points[at]
		local age = now - born - at * PACE
		if not point or age <= 0 or under(hull, point) then
			table.insert(parts, crumb.Gem)
			table.insert(frames, Sculpt.PARKED)
			table.insert(parts, crumb.Thread)
			table.insert(frames, Sculpt.PARKED)
			before = nil
			continue
		end
		-- Una onda que corre hacia ella: dice hacia dónde hay que ir
		local wave = math.max(math.sin(now * 5 - at * 0.75), 0) ^ 4
		local here = point + UP * (2.6 + math.sin(now * 2 + at) * 0.35 + wave * 0.8)
		-- De lejos se dibujan más grandes: tienen que verse desde el timón, pero sin llegar a tocarse
		local size = math.clamp((here - eye).Magnitude * 0.012, 1.1, 3.4)
		size *= math.min(age / 0.3, 1) * (1 + wave * 0.7)
		crumb.Gem.Size = Vector3.one * size
		table.insert(parts, crumb.Gem)
		table.insert(frames, CFrame.new(here) * CFrame.Angles(0.96, now * 1.4 + at, 0.78))
		local last = before
		if last and (here - last).Magnitude > 0.5 then
			local wide = size * 0.13
			crumb.Thread.Size = Vector3.new(wide, wide, (here - last).Magnitude)
			table.insert(parts, crumb.Thread)
			table.insert(frames, CFrame.lookAt((here + last) / 2, here))
		else
			table.insert(parts, crumb.Thread)
			table.insert(frames, Sculpt.PARKED)
		end
		before = here
		if spark and wave > 0.8 then
			Fx.emit("Spark", here, 1, SPARK, math.min(size, 3))
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function TrailView.start()
	for _ = 1, AHEAD do
		table.insert(crumbs, {
			Gem = Make.part(Make.Folder, Vector3.one, Sculpt.PARKED, GEM, { Material = M.Neon }),
			Thread = Make.part(Make.Folder, Vector3.one * 0.2, Sculpt.PARKED, THREAD, { Material = M.Neon }),
		})
	end
	local trail = ReplicatedStorage:WaitForChild("State"):WaitForChild("Trail") :: StringValue
	trail.Changed:Connect(read)
	read(trail.Value)
	RunService:BindToRenderStep("Rastro", Enum.RenderPriority.Camera.Value + 8, step)
end

return TrailView
