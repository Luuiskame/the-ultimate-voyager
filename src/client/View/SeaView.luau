--!strict
-- Lo que se ve sobre el agua: corrientes claras que serpentean y crestas blancas que asoman y se hunden.
-- No se mueven con el barco, así que además se nota lo rápido que navega. Solo existen alrededor de la
-- cámara: lo que queda atrás se recoloca delante.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local A = CFrame.Angles
local UP = Vector3.yAxis
local TAU = math.pi * 2

-- Corrientes: una por casilla del mar, siempre la misma en el mismo sitio.
local CELL, REACH = 260, 1 -- lado de la casilla y cuántas hay a cada lado de la cámara
local LEVEL = 0.35 -- por encima de las olas
local PALE = rgb(150, 205, 215)
local CLEAR = 0.82

-- Crestas
local CRESTS = 26
local NEAR, FAR = 45, 320
local FOAM = rgb(208, 230, 234)
local DRIFT = Vector3.new(2.2, 0, 1.1) -- studs por segundo
local LEAN = 0.6 -- algo tumbadas, para que también se vean desde arriba
local BELOW = CFrame.new(0, -400, 0)

type Current = { Holder: Part, Nodes: { Attachment }, Beams: { Beam }, X: number, Z: number }
type Crest = {
	Parts: { Part },
	Offsets: { CFrame },
	Height: number,
	Base: CFrame?, -- sin sitio: escondida, a la espera de probar otra vez
	Age: number,
	Life: number,
}

local SeaView = {}

local currents: { Current } = {}
local crests: { Crest } = {}

local function flat(angle: number): Vector3
	return Vector3.new(math.cos(angle), 0, math.sin(angle))
end

-- Corrientes --------------------------------------------------------------------------------------

local function fade(...: number): NumberSequence
	local points: { NumberSequenceKeypoint } = {}
	local values = { ... }
	for index = 1, #values, 2 do
		table.insert(points, NumberSequenceKeypoint.new(values[index], values[index + 1]))
	end
	return NumberSequence.new(points)
end

-- Tres cintas acostadas: la que llega al centro, la que sigue y un ramal que nace de él.
local function newCurrent(folder: Instance): Current
	local holder = Make.part(folder, Vector3.one, BELOW, PALE, { Transparency = 1 })
	local nodes: { Attachment }, beams: { Beam } = {}, {}
	for _ = 1, 4 do
		table.insert(nodes, Make.attachment(holder, CFrame.identity))
	end
	local function ribbon(from: number, to: number, transparency: NumberSequence)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = nodes[from], nodes[to]
		beam.FaceCamera = false
		beam.Segments = 12
		beam.Color = ColorSequence.new(PALE)
		beam.Transparency = transparency
		beam.LightInfluence = 1
		beam.Parent = holder
		table.insert(beams, beam)
	end
	ribbon(1, 2, fade(0, 1, 0.3, CLEAR, 1, CLEAR))
	ribbon(2, 3, fade(0, CLEAR, 0.7, CLEAR, 1, 1))
	ribbon(2, 4, fade(0, 1, 0.07, 1, 0.3, CLEAR, 0.7, CLEAR, 1, 1))
	return { Holder = holder, Nodes = nodes, Beams = beams, X = math.huge, Z = math.huge }
end

local function lay(current: Current, x: number, z: number)
	current.X, current.Z = x, z
	local random = Random.new(x * 7919 + z * 104729 + 11)
	local function turn(most: number): number
		return random:NextNumber(-most, most)
	end
	current.Holder.CFrame =
		CFrame.new((x + random:NextNumber(0.2, 0.8)) * CELL, LEVEL, (z + random:NextNumber(0.2, 0.8)) * CELL)
	local heading = random:NextNumber(0, TAU)
	local side = if random:NextNumber() < 0.5 then -1 else 1
	local reach = { random:NextNumber(150, 230), 0, random:NextNumber(150, 230), random:NextNumber(110, 170) }
	local toward = { heading + math.pi + turn(0.5), 0, heading + turn(0.5), heading + side * random:NextNumber(0.6, 1) }
	local tangent = { heading + turn(1), heading, heading + turn(1), toward[4] + side * random:NextNumber(0.2, 0.5) }
	for index, node in current.Nodes do
		-- El eje X marca la curva; el Y (vertical) deja la cinta acostada.
		node.CFrame = CFrame.fromMatrix(flat(toward[index]) * reach[index], flat(tangent[index]), UP)
	end
	local wide = random:NextNumber(6, 11)
	local widths = { { 1, wide }, { wide, 1 }, { wide * 0.7, 1 } }
	for index, beam in current.Beams do
		beam.Width0, beam.Width1 = widths[index][1], widths[index][2]
		local bend = 0.36 * reach[if index == 1 then 1 else index + 1]
		beam.CurveSize0, beam.CurveSize1 = bend, bend
	end
end

local function stepCurrents(eye: Vector3)
	local x, z = math.floor(eye.X / CELL), math.floor(eye.Z / CELL)
	local free: { Current } = {}
	local taken: { [string]: boolean } = {}
	for _, current in currents do
		if math.abs(current.X - x) <= REACH and math.abs(current.Z - z) <= REACH then
			taken[`{current.X},{current.Z}`] = true
		else
			table.insert(free, current)
		end
	end
	if #free == 0 then
		return
	end
	for cellX = x - REACH, x + REACH do
		for cellZ = z - REACH, z + REACH do
			if not taken[`{cellX},{cellZ}`] then
				lay(table.remove(free) :: Current, cellX, cellZ)
			end
		end
	end
end

-- Crestas ------------------------------------------------------------------------------------------

-- Dos cuñas finas que se juntan en el pico.
local function newCrest(folder: Instance): Crest
	local half, height = 4 + math.random() * 4.5, 0.5 + math.random() * 0.35
	local pieces: { Part } = {}
	for _ = 1, 2 do
		table.insert(
			pieces,
			Make.part(folder, Vector3.new(0.12, height, half), BELOW, FOAM, { Shape = Enum.PartType.Wedge })
		)
	end
	return {
		Parts = pieces,
		Offsets = { CFrame.new(0, height / 2, -half / 2), CFrame.new(0, height / 2, half / 2) * A(0, math.pi, 0) },
		Height = height,
		Base = nil,
		Age = -math.random() * 5,
		Life = 0,
	}
end

-- Busca un trozo de mar abierto, casi siempre por donde se está mirando.
local function launch(crest: Crest, eye: Vector3, look: Vector3)
	local angle = math.atan2(look.Z, look.X) + (math.random() - 0.5) * 2.8
	local spot = Vector3.new(eye.X, 0, eye.Z) + flat(angle) * (NEAR + (FAR - NEAR) * math.sqrt(math.random()))
	if Workspace:Raycast(spot + UP * 90, UP * -94, SimWorld.groundParams) then
		crest.Base = nil
		crest.Age, crest.Life = -0.6 - math.random(), 0
		return
	end
	local toEye = Vector3.new(eye.X - spot.X, 0, eye.Z - spot.Z).Unit
	crest.Base = CFrame.fromMatrix(spot, toEye, UP) * A(0, (math.random() - 0.5) * 0.9, 0) * A(0, 0, LEAN)
	crest.Age = 0
	crest.Life = 3.5 + math.random() * 3
end

local parts: { BasePart }, frames: { CFrame } = {}, {}

local function step(dt: number)
	local view = Workspace.CurrentCamera.CFrame
	table.clear(parts)
	table.clear(frames)
	for _, crest in crests do
		crest.Age += dt
		if crest.Age >= crest.Life then
			launch(crest, view.Position, view.LookVector)
		end
		local base = crest.Base
		local frame = BELOW
		if base then
			local rise = math.sin(crest.Age / crest.Life * math.pi)
			frame = CFrame.new(DRIFT * crest.Age + UP * (rise - 1) * crest.Height * 1.3) * base
		end
		for index, part in crest.Parts do
			table.insert(parts, part)
			table.insert(frames, frame * crest.Offsets[index])
		end
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

function SeaView.start()
	local folder = Instance.new("Folder")
	folder.Name = "Mar"
	folder.Parent = Make.Folder
	for _ = 1, (REACH * 2 + 1) ^ 2 do
		table.insert(currents, newCurrent(folder))
	end
	for _ = 1, CRESTS do
		table.insert(crests, newCrest(folder))
	end
	RunService:BindToRenderStep("Mar", Enum.RenderPriority.Camera.Value + 8, step)
	task.spawn(function()
		while true do
			stepCurrents(Workspace.CurrentCamera.CFrame.Position)
			task.wait(0.4)
		end
	end)
end

return SeaView
