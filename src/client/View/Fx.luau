--!strict
-- Caja de efectos: partículas, trocitos, ondas, avisos en el suelo, trazadoras...
-- Todo es local, desechable y se actualiza en un único bucle.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local TAU = math.pi * 2

local Fx = {}
Fx.Folder = Make.Folder

Fx.Festive = {
	rgb(255, 92, 92),
	rgb(255, 215, 80),
	rgb(60, 205, 195),
	rgb(255, 135, 195),
	rgb(85, 165, 255),
	rgb(255, 160, 70),
	rgb(105, 210, 110),
	rgb(180, 125, 255),
}

-- Bucle ------------------------------------------------------------------------------------------

type Update = (dt: number) -> boolean? -- true = terminado
local running: { Update } = {}

function Fx.run(update: Update)
	table.insert(running, update)
end

local function easeOut(t: number): number
	return 1 - (1 - t) ^ 3
end

-- Un modelo de assets tarda un poco en verse la primera vez que sale. Enseñándolo antes, diminuto y casi transparente, ya está
-- listo cuando hace falta: así la primera luna violeta no llega tarde.
local warmed: { [string]: boolean } = {}
function Fx.warm(group: string, name: string)
	local source = Make.asset(group, name)
	if not source or warmed[name] then
		return
	end
	warmed[name] = true
	local copy = source:Clone()
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
				true, false, false, false, false
			part.Transparency = math.max(part.Transparency, 0.96)
		end
	end
	copy:ScaleTo(0.25 / copy:GetExtentsSize().Magnitude)
	copy.Parent = Make.Folder
	local age = 0
	Fx.run(function(dt)
		age += dt
		local camera = Workspace.CurrentCamera
		if age > 3 or not camera then
			copy:Destroy()
			return true
		end
		copy:PivotTo(camera.CFrame * CFrame.new(0, -4, -12))
		return nil
	end)
end

-- Reserva de piezas ------------------------------------------------------------------------------

local PARKED = CFrame.new(0, -4000, 0)
local spare: { [Enum.PartType]: { Part } } = {}

local function take(shape: Enum.PartType, color: Color3, material: Enum.Material, transparency: number): Part
	local list = spare[shape]
	local part = if list then table.remove(list) else nil
	if not part then
		return Make.part(Make.Folder, Vector3.one, PARKED, color, {
			Shape = shape,
			Material = material,
			Transparency = transparency,
		})
	end
	part.Color = color
	part.Material = material
	part.Transparency = transparency
	return part
end

local function give(part: Part)
	part.CFrame = PARKED
	part.Transparency = 1
	local list = spare[part.Shape]
	if not list then
		list = {}
		spare[part.Shape] = list
	end
	if #list > 300 then -- un remolino o tres olas a la vez piden más de cien bloques de golpe
		part:Destroy()
	else
		table.insert(list, part)
	end
end

Fx.take = take
Fx.give = give

-- Partículas -------------------------------------------------------------------------------------

type Template = {
	Texture: string,
	Size: NumberSequence,
	Transparency: NumberSequence,
	Color: ColorSequence,
	Lifetime: NumberRange,
	Speed: NumberRange,
	Spread: number,
	Acceleration: Vector3?,
	Drag: number?,
	Glow: number?,
	Lit: number?, -- cuánto le afecta la luz que haya (de 0 a 1)
	Spin: number?,
	Squash: NumberSequence?,
}

local function fade(from: number, hold: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, from),
		NumberSequenceKeypoint.new(hold, from),
		NumberSequenceKeypoint.new(1, 1),
	})
end

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local Templates: { [string]: Template } = {
	Smoke = {
		Texture = SMOKE,
		Size = NumberSequence.new(1.6, 5),
		Transparency = fade(0.35, 0.2),
		Color = ColorSequence.new(rgb(255, 252, 245)),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(4, 11),
		Spread = 180,
		Drag = 3,
		Spin = 60,
	},
	Dust = {
		Texture = SMOKE,
		Size = NumberSequence.new(0.8, 2.6),
		Transparency = fade(0.45, 0.1),
		Color = ColorSequence.new(rgb(255, 240, 210)),
		Lifetime = NumberRange.new(0.3, 0.55),
		Speed = NumberRange.new(4, 9),
		Spread = 70,
		Drag = 4,
		Spin = 60,
	},
	Foam = {
		Texture = SMOKE,
		Size = NumberSequence.new(1.6, 4.5),
		Transparency = fade(0.15, 0.3),
		Color = ColorSequence.new(rgb(235, 252, 255)),
		Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(10, 26),
		Spread = 38,
		Acceleration = Vector3.new(0, -52, 0),
		Drag = 0.6,
		Glow = 0.12,
		Lit = 0.8,
		Spin = 40,
	},
	Spark = {
		Texture = SPARK,
		Size = NumberSequence.new(1.1, 0),
		Transparency = fade(0, 0.5),
		Color = ColorSequence.new(rgb(255, 235, 150)),
		Lifetime = NumberRange.new(0.25, 0.5),
		Speed = NumberRange.new(14, 34),
		Spread = 180,
		Drag = 4,
		Glow = 1,
		Spin = 200,
	},
	Star = {
		Texture = SPARK,
		Size = NumberSequence.new(2.2, 0),
		Transparency = fade(0, 0.6),
		Color = ColorSequence.new(rgb(255, 240, 140)),
		Lifetime = NumberRange.new(0.5, 1),
		Speed = NumberRange.new(8, 20),
		Spread = 180,
		Drag = 2.5,
		Glow = 0.8,
		Spin = 120,
	},
	Fire = {
		Texture = FIRE,
		Size = NumberSequence.new(3.4, 0.6),
		Transparency = fade(0.05, 0.4),
		Color = ColorSequence.new(rgb(255, 220, 120), rgb(255, 90, 40)),
		Lifetime = NumberRange.new(0.3, 0.65),
		Speed = NumberRange.new(8, 22),
		Spread = 180,
		Drag = 3,
		Glow = 0.8,
		Spin = 120,
	},
	Flame = { -- lengüetas que suben de la hoja de una espada
		Texture = FIRE,
		Size = NumberSequence.new(1.05, 0.1),
		Transparency = fade(0.1, 0.35),
		Color = ColorSequence.new(rgb(255, 214, 110), rgb(255, 84, 26)),
		Lifetime = NumberRange.new(0.2, 0.46),
		Speed = NumberRange.new(0.4, 1.6),
		Spread = 60,
		Acceleration = Vector3.new(0, 15, 0),
		Drag = 1,
		Glow = 0.85,
		Spin = 160,
	},
	Heart = {
		Texture = SPARK,
		Size = NumberSequence.new(1.6, 0.4),
		Transparency = fade(0, 0.6),
		Color = ColorSequence.new(rgb(120, 255, 160)),
		Lifetime = NumberRange.new(0.7, 1.2),
		Speed = NumberRange.new(3, 8),
		Spread = 60,
		Acceleration = Vector3.new(0, 8, 0),
		Drag = 1.5,
		Glow = 0.7,
		Spin = 60,
	},
}

type Rack = { Spots: { Attachment }, Next: number }
local racks: { [string]: Rack } = {}
local PER_RACK = 7

local function newEmitter(template: Template, parent: Instance): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = template.Texture
	emitter.Size = template.Size
	emitter.Transparency = template.Transparency
	emitter.Color = template.Color
	emitter.Lifetime = template.Lifetime
	emitter.Speed = template.Speed
	emitter.SpreadAngle = Vector2.new(template.Spread, template.Spread)
	emitter.Acceleration = template.Acceleration or Vector3.zero
	emitter.Drag = template.Drag or 0
	emitter.LightEmission = template.Glow or 0
	emitter.LightInfluence = template.Lit or (if template.Glow then 0 else 0.4)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-(template.Spin or 0), template.Spin or 0)
	emitter.Parent = parent
	return emitter
end

-- Emisor continuo colgado de un attachment o de una pieza entera (humo de la chimenea, estelas, llamas...).
function Fx.stream(kind: string, parent: Instance, rate: number, color: Color3?): ParticleEmitter
	local emitter = newEmitter(Templates[kind], parent)
	emitter.Rate = rate
	if color then
		emitter.Color = ColorSequence.new(color)
	end
	emitter.Enabled = true
	return emitter
end

local function scaled(sequence: NumberSequence, factor: number): NumberSequence
	local points: { NumberSequenceKeypoint } = {}
	for _, point in sequence.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(point.Time, point.Value * factor))
	end
	return NumberSequence.new(points)
end

function Fx.emit(kind: string, position: Vector3, count: number, color: Color3?, scale: number?)
	local camera = Workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > 700 then
		return
	end
	local template = Templates[kind]
	-- Cada combinación de tamaño lleva su propio juego de emisores para no alterar partículas vivas.
	local size = math.round((scale or 1) * 2) / 2
	local key = kind .. size
	local rack = racks[key]
	if not rack then
		rack = { Spots = {}, Next = 0 }
		for _ = 1, PER_RACK do
			local spot = Instance.new("Attachment")
			spot.Name = "Emisor"
			local emitter = newEmitter(template, spot)
			if size ~= 1 then
				emitter.Size = scaled(template.Size, size)
				emitter.Speed = NumberRange.new(template.Speed.Min * size ^ 0.7, template.Speed.Max * size ^ 0.7)
			end
			spot.Parent = Workspace.Terrain
			table.insert(rack.Spots, spot)
		end
		racks[key] = rack
	end
	rack.Next = rack.Next % PER_RACK + 1
	local spot = rack.Spots[rack.Next]
	spot.WorldPosition = position
	local emitter = spot:FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter
	emitter.Color = if color then ColorSequence.new(color) else template.Color
	emitter:Emit(count)
end

-- Trocitos que saltan ----------------------------------------------------------------------------

export type BitOptions = {
	Colors: { Color3 },
	Speed: number?,
	Up: number?,
	Size: number?,
	Life: number?,
	Gravity: number?,
	Shape: Enum.PartType?,
	Glow: boolean?,
	Floor: number?, -- altura en la que rebotan
}

type Bit = {
	Part: Part,
	Position: Vector3,
	Velocity: Vector3,
	Rotation: CFrame,
	Spin: Vector3,
	Age: number,
	Life: number,
	Size: number,
	Gravity: number,
	Floor: number?,
}
local bits: { Bit } = {}

function Fx.bits(position: Vector3, count: number, options: BitOptions)
	if #bits > 220 then
		count = math.ceil(count / 3)
	end
	local speed, size = options.Speed or 26, options.Size or 0.8
	for _ = 1, count do
		local angle, tilt = math.random() * TAU, math.random()
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (0.35 + tilt * 0.65)
		local grain = size * (0.6 + math.random() * 0.8)
		local part = take(
			options.Shape or Enum.PartType.Block,
			options.Colors[math.random(#options.Colors)],
			if options.Glow then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			0
		)
		part.Size = Vector3.one * grain
		table.insert(bits, {
			Part = part,
			Position = position,
			Velocity = direction * speed + UP * (options.Up or 24) * (0.5 + math.random() * 0.8),
			Rotation = CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22,
			Age = 0,
			Life = (options.Life or 0.8) * (0.7 + math.random() * 0.6),
			Size = grain,
			Gravity = options.Gravity or 90,
			Floor = options.Floor,
		})
	end
end

local function stepBits(dt: number)
	if #bits == 0 then
		return
	end
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else UP * 9999
	for index = #bits, 1, -1 do
		local bit = bits[index]
		bit.Age += dt
		if bit.Age >= bit.Life then
			give(bit.Part)
			bits[index] = bits[#bits]
			table.remove(bits)
			continue
		end
		bit.Velocity -= UP * bit.Gravity * dt
		bit.Position += bit.Velocity * dt
		local floor = bit.Floor
		if floor and bit.Position.Y < floor and bit.Velocity.Y < 0 then
			bit.Position = Vector3.new(bit.Position.X, floor, bit.Position.Z)
			bit.Velocity = Vector3.new(bit.Velocity.X * 0.6, -bit.Velocity.Y * 0.45, bit.Velocity.Z * 0.6)
		end
		bit.Rotation *= CFrame.Angles(bit.Spin.X * dt, bit.Spin.Y * dt, bit.Spin.Z * dt)
		-- Al acabar se encogen. También al venirse a la cámara: una piedra pegada a ella taparía la pantalla
		local fit =
			math.min((1 - bit.Age / bit.Life) / 0.35, math.clamp((bit.Position - eye).Magnitude / 7 - 0.3, 0, 1), 1)
		if fit < 1 or bit.Part.Size.X < bit.Size then
			bit.Part.Size = Vector3.one * math.max(bit.Size * fit, 0.05)
		end
		table.insert(parts, bit.Part)
		table.insert(frames, bit.Rotation + bit.Position)
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Formas -----------------------------------------------------------------------------------------

function Fx.sphere(position: Vector3, from: number, to: number, color: Color3, duration: number, transparency: number?)
	local start = transparency or 0.15
	local part = take(Enum.PartType.Ball, color, Enum.Material.Neon, start)
	local age = 0
	part.CFrame = CFrame.new(position)
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / duration, 1)
		part.Size = Vector3.one * math.max((from + (to - from) * easeOut(t)) * 2, 0.05)
		part.Transparency = start + (1 - start) * t * t
		if t >= 1 then
			give(part)
			return true
		end
		return nil
	end)
end

-- Aro de verdad (4 curvas) que se expande pegado al suelo.
type Ring = { Holder: Part, Beams: { Beam }, Spots: { Attachment } }
local spareRings: { Ring } = {}

local function takeRing(color: Color3): Ring
	local ring = table.remove(spareRings)
	if not ring then
		local holder = Make.part(Make.Folder, Vector3.one * 0.2, PARKED, color, { Transparency = 1 })
		local spots: { Attachment }, beams: { Beam } = {}, {}
		for _ = 1, 4 do
			table.insert(spots, Make.attachment(holder, CFrame.identity))
		end
		for index = 1, 4 do
			local beam = Instance.new("Beam")
			beam.Attachment0 = spots[index]
			beam.Attachment1 = spots[index % 4 + 1]
			beam.Segments = 14
			beam.FaceCamera = false
			beam.LightEmission = 0.6
			beam.LightInfluence = 0
			beam.Parent = holder
			table.insert(beams, beam)
		end
		ring = { Holder = holder, Beams = beams, Spots = spots }
	end
	local found = ring :: Ring
	for _, beam in found.Beams do
		beam.Color = ColorSequence.new(color)
		beam.Enabled = true
	end
	return found
end

local function shapeRing(ring: Ring, radius: number, width: number, transparency: number)
	for index, spot in ring.Spots do
		local angle = (index - 1) / 4 * TAU
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		-- El eje X marca la curva; el Y (vertical) deja la cinta acostada.
		spot.CFrame = CFrame.fromMatrix(out * radius, tangent, out)
	end
	for _, beam in ring.Beams do
		beam.CurveSize0 = radius * 0.5523
		beam.CurveSize1 = radius * 0.5523
		beam.Width0, beam.Width1 = width, width
		beam.Transparency = NumberSequence.new(transparency)
	end
end

local function giveRing(ring: Ring)
	for _, beam in ring.Beams do
		beam.Enabled = false
	end
	ring.Holder.CFrame = PARKED
	table.insert(spareRings, ring)
end

-- Con `turn`, no va tumbado: un aro de aire alrededor de quien sale disparado.
function Fx.ring(
	position: Vector3,
	from: number,
	to: number,
	color: Color3,
	duration: number,
	width: number?,
	turn: CFrame?
)
	local ring = takeRing(color)
	ring.Holder.CFrame = CFrame.new(position) * (turn or CFrame.identity)
	local age, thick = 0, width or 2
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / duration, 1)
		local shown = 1 - t * t
		local camera = Workspace.CurrentCamera
		if turn and camera then
			-- La cámara lo cruza detrás de quien corre: al llegar a ella ya no tiene que verse
			shown *= math.clamp(((camera.CFrame.Position - position).Magnitude - 7) / 5, 0, 1)
		end
		shapeRing(ring, math.max(from + (to - from) * easeOut(t), 0.1), thick * (1 - t * 0.6), 1 - shown)
		if t >= 1 then
			giveRing(ring)
			return true
		end
		return nil
	end)
end

-- Onda que avanza a velocidad constante (hay que saltarla).
function Fx.shockwave(position: Vector3, from: number, to: number, duration: number, color: Color3)
	local ring = takeRing(color)
	local glow = takeRing(rgb(255, 255, 255))
	ring.Holder.CFrame = CFrame.new(position + UP * 0.8)
	glow.Holder.CFrame = CFrame.new(position + UP * 1.6)
	local age, dust = 0, 0
	Fx.run(function(dt)
		age += dt
		dust += dt
		local t = math.min(age / duration, 1)
		local radius = from + (to - from) * t
		shapeRing(ring, radius, 5, t * 0.5)
		shapeRing(glow, radius, 1.6, 0.1 + t * 0.6)
		if dust > 0.05 then
			dust = 0
			for _ = 1, 4 do
				local angle = math.random() * TAU
				Fx.emit("Dust", position + Vector3.new(math.cos(angle) * radius, 0.6, math.sin(angle) * radius), 1)
			end
		end
		if t >= 1 then
			giveRing(ring)
			giveRing(glow)
			return true
		end
		return nil
	end)
end

-- Avisos en el suelo -----------------------------------------------------------------------------

local WARNING = rgb(255, 70, 70)

local function follow(onBoat: boolean?): () -> CFrame
	if onBoat then
		local _, boat = SimWorld.getBoat()
		if boat then
			return function()
				return boat.CFrame
			end
		end
	end
	return function()
		return CFrame.identity
	end
end

-- Círculo que se llena: cuando llega al borde, golpea.
function Fx.warnCircle(position: Vector3, radius: number, duration: number, onBoat: boolean?)
	local ring = takeRing(WARNING)
	local disc = take(Enum.PartType.Cylinder, WARNING, Enum.Material.Neon, 0.75)
	local frame = follow(onBoat)
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / duration, 1)
		local base = frame() * CFrame.new(position + UP * 0.35)
		ring.Holder.CFrame = base
		shapeRing(ring, radius, 0.9, 0.05)
		local inner = math.max(radius * t, 0.2)
		disc.Size = Vector3.new(0.3, inner * 2, inner * 2)
		disc.CFrame = base * CFrame.Angles(0, 0, math.pi / 2)
		disc.Transparency = 0.8 - t * 0.35
		if t >= 1 then
			giveRing(ring)
			give(disc)
			return true
		end
		return nil
	end)
end

-- Franja recta (embestidas) o abanico (pinzazos).
function Fx.warnLine(
	position: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	duration: number,
	onBoat: boolean?
)
	local strip = take(Enum.PartType.Block, WARNING, Enum.Material.Neon, 0.7)
	local fill = take(Enum.PartType.Block, WARNING, Enum.Material.Neon, 0.5)
	local frame = follow(onBoat)
	local at = CFrame.lookAlong(position + UP * 0.4, direction)
	strip.Size = Vector3.new(width, 0.25, length)
	strip.CFrame = frame() * at * CFrame.new(0, 0, -length / 2)
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / duration, 1)
		local reach = math.max(length * t, 0.2)
		local base = frame() * at
		strip.CFrame = base * CFrame.new(0, 0, -length / 2)
		fill.Size = Vector3.new(width, 0.35, reach)
		fill.CFrame = base * CFrame.new(0, 0.05, -reach / 2)
		if t >= 1 then
			give(strip)
			give(fill)
			return true
		end
		return nil
	end)
end

function Fx.warnCone(position: Vector3, direction: Vector3, length: number, duration: number)
	local slices: { Part } = {}
	local base = CFrame.lookAlong(position + UP * 0.4, direction)
	for index = -2, 2 do
		local slice = take(Enum.PartType.Block, WARNING, Enum.Material.Neon, 0.65)
		slice.Size = Vector3.new(length * 0.42, 0.25, length)
		slice.CFrame = base * CFrame.Angles(0, math.rad(index * 23), 0) * CFrame.new(0, 0, -length / 2)
		table.insert(slices, slice)
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / duration, 1)
		for _, slice in slices do
			slice.Transparency = 0.82 - t * 0.4 + math.sin(age * 40) * 0.05
		end
		if t >= 1 then
			for _, slice in slices do
				give(slice)
			end
			return true
		end
		return nil
	end)
end

-- Disparos ---------------------------------------------------------------------------------------

function Fx.tracer(from: Vector3, to: Vector3, color: Color3, width: number?)
	local distance = (to - from).Magnitude
	if distance < 4 then
		return
	end
	local direction = (to - from).Unit
	local size = width or 0.28
	local length = math.min(distance * 0.5, 26)
	local part = take(Enum.PartType.Block, color, Enum.Material.Neon, 0.1)
	local travelled, speed = 0, math.max(distance / 0.07, 700)
	Fx.run(function(dt)
		travelled += speed * dt
		local head = math.min(travelled, distance)
		local tail = math.clamp(travelled - length, 0, distance)
		if tail >= distance - 0.1 then
			give(part)
			return true
		end
		local center = from + direction * (head + tail) / 2
		part.Size = Vector3.new(size, size, math.max(head - tail, 0.2))
		part.CFrame = CFrame.lookAlong(center, direction)
		return nil
	end)
end

-- Raya que cruza de golpe y se afina hasta desaparecer (el tiro perforante).
function Fx.beam(from: Vector3, to: Vector3, color: Color3, width: number, duration: number)
	local distance = (to - from).Magnitude
	if distance < 1 then
		return
	end
	local part = take(Enum.PartType.Block, color, Enum.Material.Neon, 0.1)
	local frame = CFrame.lookAt((from + to) / 2, to)
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / duration, 1)
		local thick = width * (1 - t) ^ 2 + 0.03
		part.Size = Vector3.new(thick, thick, distance)
		part.CFrame = frame
		part.Transparency = 0.1 + t * 0.8
		if t >= 1 then
			give(part)
			return true
		end
		return nil
	end)
end

-- Rayo quebrado entre dos puntos: tiembla un instante y se apaga.
function Fx.bolt(from: Vector3, to: Vector3, color: Color3, duration: number, width: number?)
	local distance = (to - from).Magnitude
	if distance < 1 then
		return
	end
	local thick = width or 0.35
	local count = math.clamp(math.ceil(distance / 3.2), 3, 9)
	local pieces: { Part } = {}
	for _ = 1, count do
		table.insert(pieces, take(Enum.PartType.Block, color, Enum.Material.Neon, 0))
	end
	local axis = CFrame.lookAt(from, to)
	local age, next_ = 0, 0
	Fx.run(function(dt)
		age += dt
		if age >= duration then
			for _, piece in pieces do
				give(piece)
			end
			return true
		end
		if age >= next_ then
			next_ += 0.045
			local jitter = math.min(distance * 0.09, 1.5)
			local before = from
			for index, piece in pieces do
				local point = to
				if index < count then
					local along = distance * index / count
					local side, lift = (math.random() - 0.5) * 2 * jitter, (math.random() - 0.5) * 2 * jitter
					point = (axis * CFrame.new(side, lift, -along)).Position
				end
				local fine = thick * (1 - age / duration * 0.6)
				piece.Size = Vector3.new(fine, fine, (point - before).Magnitude + fine * 0.5)
				piece.CFrame = CFrame.lookAt((before + point) / 2, point)
				before = point
			end
		end
		return nil
	end)
end

function Fx.flash(frame: CFrame, size: number, color: Color3)
	local core = take(Enum.PartType.Ball, rgb(255, 255, 235), Enum.Material.Neon, 0)
	local spikes: { Part } = {}
	for index = 1, 3 do
		local spike = take(Enum.PartType.Block, color, Enum.Material.Neon, 0.1)
		spike.Size = Vector3.new(size * 0.28, size * 0.28, size * (1.2 + math.random()))
		spike.CFrame = frame
			* CFrame.Angles(math.random() * 0.9 - 0.45, math.random() * 0.9 - 0.45, index)
			* CFrame.new(0, 0, -size * 0.6)
		table.insert(spikes, spike)
	end
	core.Size = Vector3.one * size
	core.CFrame = frame * CFrame.new(0, 0, -size * 0.3)
	local age = 0
	Fx.run(function(dt)
		age += dt
		if age >= 0.05 then
			give(core)
			for _, spike in spikes do
				give(spike)
			end
			return true
		end
		return nil
	end)
end

-- Media luna del tajo.
-- `fine` = trazo delgado y continuo (el trompo del hacha) en vez del tajo grueso de siempre.
function Fx.slash(
	frame: () -> CFrame,
	radius: number,
	arc: number,
	color: Color3,
	duration: number,
	tilt: number,
	fine: boolean?
)
	local blades: { Part } = {}
	local count = 16
	local width, strength = if fine then 0.05 else 0.16, if fine then 0.55 else 0.8
	for _ = 1, count do
		table.insert(blades, take(Enum.PartType.Block, color, Enum.Material.Neon, 0.2))
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / duration, 1)
		local base = frame() * CFrame.Angles(0, 0, tilt)
		for index, blade in blades do
			local alpha = (index - 1) / (count - 1)
			-- La estela persigue al filo: aparece por la punta y se apaga por la cola.
			local shown = math.clamp((easeOut(math.min(t * 1.8, 1)) - alpha) * 8, 0, 1)
			local gone = math.clamp((t - 0.35) * 2.2 - alpha * 0.6, 0, 1)
			local angle = math.rad(arc) * (alpha - 0.5)
			local size = radius * math.rad(arc) / count * (if fine then 1.04 else 1.12)
			local thick = math.sin(alpha * math.pi) * radius * width + 0.1
			blade.Size = Vector3.new(size, if fine then 0.08 else 0.14, thick)
			blade.CFrame = base * CFrame.Angles(0, -angle, 0) * CFrame.new(0, 0, -radius)
			blade.Transparency = 1 - shown * (1 - gone) * strength
		end
		if t >= 1 then
			for _, blade in blades do
				give(blade)
			end
			return true
		end
		return nil
	end)
end

-- Conjuntos --------------------------------------------------------------------------------------

local function groundUnder(position: Vector3): number?
	local hit = Workspace:Raycast(position + UP * 3, UP * -14, SimWorld.groundParams)
	return if hit then hit.Position.Y else nil
end

function Fx.splash(position: Vector3, size: number, quiet: boolean?)
	local at = Vector3.new(position.X, math.max(position.Y, 0.2), position.Z)
	Fx.emit("Foam", at, math.ceil(10 + size * 14), nil, math.clamp(size * 1.6, 0.5, 6))
	Fx.ring(at + UP * 0.2, 1, 6 + size * 10, rgb(225, 250, 255), 0.7, 1.2 + size)
	Fx.bits(at, math.ceil(5 + size * 5), {
		Colors = { rgb(150, 225, 245), rgb(230, 250, 255) },
		Speed = 10 + size * 10,
		Up = 24 + size * 20,
		Size = 0.5 + size * 0.5,
		Life = 0.8,
		Shape = Enum.PartType.Ball,
	})
	if not quiet then
		Audio.play(if size > 1.6 then "ChapuzonGrande" else "Chapuzon", at, math.clamp(size, 0.4, 1.4))
	end
end

-- Chorro de agua recto: sale disparado, golpea y se deshace. Sin Neon y con poca espuma: de cerca dejaba la pantalla en blanco.
function Fx.jet(from: Vector3, direction: Vector3, length: number, width: number, duration: number)
	local core = take(Enum.PartType.Cylinder, rgb(214, 234, 236), Enum.Material.SmoothPlastic, 0.1)
	local shell = take(Enum.PartType.Cylinder, rgb(92, 164, 180), Enum.Material.SmoothPlastic, 0.45)
	local base = CFrame.lookAlong(from, direction) * CFrame.Angles(0, math.pi / 2, 0)
	local age, foam = 0, 0
	Fx.run(function(dt)
		age += dt
		foam += dt
		local reach = length * math.min(age / 0.14, 1)
		local gone = math.clamp((age - duration) / 0.25, 0, 1)
		local thick = width * (0.7 + math.sin(age * 60) * 0.06) * (1 - gone)
		local frame = base * CFrame.new(reach / 2, 0, 0)
		core.Size = Vector3.new(reach, thick * 0.55, thick * 0.55)
		shell.Size = Vector3.new(reach, thick, thick)
		core.CFrame, shell.CFrame = frame, frame
		core.Transparency = 0.1 + gone * 0.9
		shell.Transparency = 0.45 + gone * 0.55
		if foam > 0.06 and gone == 0 then
			foam = 0
			Fx.emit("Foam", from + direction * reach * math.random(), 1, nil, 1.2)
			Fx.emit("Foam", from + direction * reach, 2, nil, 1.5)
		end
		if gone >= 1 then
			give(core)
			give(shell)
			return true
		end
		return nil
	end)
end

-- Láser del casco: cruza de golpe, vibra y se apaga. Deja chispas por el suelo.
function Fx.laser(from: Vector3, to: Vector3, width: number, duration: number)
	local core = take(Enum.PartType.Cylinder, rgb(255, 150, 120), Enum.Material.Neon, 0)
	local shell = take(Enum.PartType.Cylinder, rgb(150, 14, 10), Enum.Material.Neon, 0.35)
	local length = (to - from).Magnitude
	local base = CFrame.lookAt(from, to) * CFrame.Angles(0, math.pi / 2, 0)
	local age, spark = 0, 0
	Fx.run(function(dt)
		age += dt
		spark += dt
		local reach = length * math.min(age / 0.07, 1)
		local gone = math.clamp((age - duration) / 0.18, 0, 1)
		local thick = width * (0.52 + math.sin(age * 90) * 0.06) * (1 - gone) + 0.05
		local frame = base * CFrame.new(reach / 2, 0, 0)
		core.Size = Vector3.new(reach, thick * 0.45, thick * 0.45)
		shell.Size = Vector3.new(reach, thick, thick)
		core.CFrame, shell.CFrame = frame, frame
		shell.Transparency = 0.35 + gone * 0.65
		if spark > 0.04 and gone == 0 then
			spark = 0
			local point = from:Lerp(to, math.random())
			Fx.emit("Spark", Vector3.new(point.X, to.Y - 1.6, point.Z), 3, rgb(255, 110, 70))
		end
		if gone >= 1 then
			give(core)
			give(shell)
			return true
		end
		return nil
	end)
end

-- Telaraña que se abre en el suelo y se deshace.
function Fx.web(position: Vector3, radius: number, duration: number)
	local floor = CFrame.new(position + UP * 0.35) * CFrame.Angles(0, math.random() * TAU, 0)
	local function corner(index: number, share: number): Vector3
		local angle = index / 6 * TAU
		return Vector3.new(math.cos(angle), 0, math.sin(angle)) * share
	end
	type Strand = { Part: Part, From: Vector3, To: Vector3 }
	local strands: { Strand } = {}
	local function strand(from: Vector3, to: Vector3)
		local part = take(Enum.PartType.Block, rgb(206, 210, 216), Enum.Material.SmoothPlastic, 0)
		table.insert(strands, { Part = part, From = from, To = to })
	end
	for index = 1, 6 do
		if index <= 3 then
			strand(corner(index, 1), corner(index + 3, 1))
		end
		strand(corner(index, 0.45), corner(index + 1, 0.45))
		strand(corner(index, 0.85), corner(index + 1, 0.85))
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / duration, 1)
		local reach = radius * easeOut(math.min(age / 0.16, 1))
		for _, entry in strands do
			local from, to = floor * (entry.From * reach), floor * (entry.To * reach)
			entry.Part.Size = Vector3.new(0.24, 0.12, math.max((to - from).Magnitude, 0.05))
			entry.Part.CFrame = CFrame.lookAt((from + to) / 2, to)
			entry.Part.Transparency = math.clamp((t - 0.6) / 0.4, 0, 1)
		end
		if t >= 1 then
			for _, entry in strands do
				give(entry.Part)
			end
			return true
		end
		return nil
	end)
	Fx.emit("Smoke", position + UP, 5, nil, radius / 9)
end

-- style: "Ember" | "Blast" | "Mine" (brasa) | "Fire" (la de los jefes) | "Shock" | "Slam" | "Blaze" | "Hail"
function Fx.explosion(position: Vector3, radius: number, style: string)
	local floor = groundUnder(position)
	local wet = floor == nil and position.Y < 3
	if style == "Blaze" then
		-- La espada de fuego lo hace en cada combo: una corona de llamas, sin nada que tape la vista
		Fx.sphere(position, radius * 0.1, radius * 0.3, rgb(196, 78, 16), 0.2, 0.55)
		for index = 1, 8 do
			local angle = index / 8 * TAU
			local spot = position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius * 0.6
			Fx.emit("Flame", spot, 4, nil, radius / 9)
		end
		Fx.emit("Spark", position, 12, nil, radius / 9)
		local low = Vector3.new(position.X, (floor or 0) + 0.5, position.Z)
		Fx.ring(low, radius * 0.2, radius, rgb(255, 104, 28), 0.34, 2)
		Audio.play("Explosion", position, 0.55, 1.3)
		CameraController.shakeFrom(position, 0.3, radius * 4)
		return
	elseif style == "Hail" then
		-- El granizo cae de once en once: cada piedra, poca cosa
		local ice = rgb(176, 214, 230)
		Fx.sphere(position, radius * 0.2, radius * 0.75, rgb(206, 232, 244), 0.18, 0.25)
		Fx.emit("Spark", position, 8, ice, radius / 9)
		Fx.ring(Vector3.new(position.X, (floor or 0) + 0.5, position.Z), radius * 0.2, radius * 1.15, ice, 0.32, 2)
		Fx.bits(
			position,
			4,
			{ Colors = { ice, rgb(214, 232, 240) }, Speed = radius * 2, Up = 26, Size = 0.9, Life = 0.6, Floor = floor }
		)
		Audio.play("Cristal", position, 0.5, 1.2 + math.random() * 0.3)
		CameraController.shakeFrom(position, 0.22, radius * 5)
		return
	end
	local main, second = rgb(172, 106, 42), rgb(152, 62, 18) -- brasa: Neon los aclara mucho
	if style == "Fire" then
		main, second = rgb(255, 205, 90), rgb(255, 120, 60)
	elseif style == "Shock" then
		main, second = rgb(255, 190, 240), rgb(190, 130, 255)
	elseif style == "Slam" then
		main, second = rgb(255, 245, 200), rgb(120, 220, 230)
	end
	if style ~= "Slam" then
		Fx.sphere(position, radius * 0.2, radius * 0.8, rgb(255, 255, 240), 0.14, 0)
		Fx.sphere(position, radius * 0.25, radius, main, 0.3, 0.2)
		Fx.sphere(position, radius * 0.2, radius * 0.72, second, 0.42, 0.1)
		Fx.emit(
			if style == "Shock" then "Star" else "Fire",
			position,
			16,
			if style == "Shock" then main else nil,
			radius / 9
		)
	end
	Fx.emit("Smoke", position, 12, nil, radius / 7)
	Fx.emit("Spark", position, 18, nil, radius / 9)
	Fx.ring(Vector3.new(position.X, (floor or 0) + 0.5, position.Z), radius * 0.2, radius * 1.25, main, 0.4, 2.4)
	Fx.bits(position, 12, {
		Colors = { main, second, rgb(110, 90, 100) },
		Speed = radius * 2.4,
		Up = 30 + radius,
		Size = 0.9,
		Life = 0.9,
		Floor = floor,
	})
	if wet then
		Fx.splash(Vector3.new(position.X, 0, position.Z), radius / 10, true)
	end
	Audio.play("Explosion", position, math.clamp(radius / 14, 0.5, 1.3), 1 + (14 - radius) * 0.02)
	CameraController.shakeFrom(position, 0.75, radius * 5 + 30)
end

function Fx.confetti(position: Vector3, count: number?)
	Fx.bits(position, count or 40, {
		Colors = Fx.Festive,
		Speed = 26,
		Up = 48,
		Size = 0.55,
		Life = 1.9,
		Gravity = 46,
	})
	Fx.emit("Star", position, 18)
end

-- Botín que salta, espera un instante y corre hacia quien lo ganó.
function Fx.fly(
	from: Vector3,
	count: number,
	color: Color3,
	target: () -> Vector3?,
	size: number?,
	onArrive: (() -> ())?
)
	for index = 1, count do
		local part = take(Enum.PartType.Cylinder, color, Enum.Material.Metal, 0)
		local grain = size or 1
		part.Size = Vector3.new(grain * 0.3, grain, grain)
		local position = from
		local angle = math.random() * TAU
		local velocity = Vector3.new(math.cos(angle) * 13, 30 + math.random() * 14, math.sin(angle) * 13)
		local age, wait = 0, 0.32 + index * 0.05
		Fx.run(function(dt)
			age += dt
			if age < wait then
				velocity -= UP * 90 * dt
				position += velocity * dt
			else
				local goal = target()
				if not goal or age > 2.5 then
					give(part)
					return true
				end
				local offset = goal - position
				local step = (60 + (age - wait) * 240) * dt
				if offset.Magnitude <= step + 1.5 then
					give(part)
					if onArrive then
						onArrive()
					end
					return true
				end
				position += offset.Unit * step
			end
			part.CFrame = CFrame.new(position) * CFrame.Angles(0, age * 14, 0)
			return nil
		end)
	end
end

function Fx.start()
	RunService:BindToRenderStep("Efectos", Enum.RenderPriority.Last.Value, function(dt)
		for index = #running, 1, -1 do
			-- Si uno falla, se quita: los demás tienen que seguir
			local ok, over = pcall(running[index], dt)
			if not ok then
				warn(`[Efectos] {over}`)
			end
			if over then
				running[index] = running[#running]
				table.remove(running)
			end
		end
		stepBits(dt)
	end)
end

return Fx
