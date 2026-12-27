--!strict
-- El Tragamares, dibujado con piezas: una mole de piel de pizarra, percebes y colmillos de hueso. Diseño
-- provisional: para usar el modelo definitivo pon un
-- Model llamado "Tragamares" en Assets/Jefe (PrimaryPart, mirando a -Z, unos 100 studs de largo).
-- El servidor dice qué hace (atributos Boss* en State); aquí se calcula cómo se ve.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local A = CFrame.Angles
local at, v3 = CFrame.new, Vector3.new
local M = Enum.Material
local ROCK = { Material = M.Slate, Shadow = true } :: Make.Look
local HIDE = { Material = M.Leather } :: Make.Look
local FANG = { Material = M.Slate, Shape = Enum.PartType.Wedge } :: Make.Look
local GLOWING = { Material = M.Neon } :: Make.Look

local HULL, SHADE, PALE = rgb(84, 66, 114), rgb(60, 49, 84), rgb(146, 134, 156)
local BONE, INK = rgb(212, 202, 178), rgb(24, 22, 30)
local GLOW, DIM_GLOW = rgb(172, 104, 34), rgb(116, 62, 18) -- luz de faro en la panza (el Neon sale más claro)
-- De la boca (lo que sigue la trayectoria) al centro del cuerpo.
local BODY_FROM_MOUTH = CFrame.new(0, 9, 40)

type Bone = { Parent: Bone?, Pivot: CFrame, Pose: CFrame, World: CFrame }
type Piece = { Part: BasePart, Bone: Bone, Offset: CFrame }

local BossView = {}

local model: Model? = nil
local pieces: { Piece } = {}
local bones: { [string]: Bone } = {}
local order: { Bone } = {}
local belly: { BasePart } = {}
local lamp: PointLight? = nil
local parts: { BasePart }, frames: { CFrame } = {}, {}

local function bone(name: string, parent: Bone?, pivot: CFrame): Bone
	local created: Bone = { Parent = parent, Pivot = pivot, Pose = CFrame.identity, World = CFrame.identity }
	bones[name] = created
	table.insert(order, created)
	return created
end

local function add(target: Bone, size: Vector3, offset: CFrame, color: Color3, look: Make.Look?): Part
	local part = Make.part(model, size, CFrame.new(0, -2000, 0), color, look)
	table.insert(pieces, { Part = part :: BasePart, Bone = target, Offset = offset })
	return part
end

local function custom(): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Jefe")
	local found = folder and folder:FindFirstChild("Tragamares")
	return if found and found:IsA("Model") and found.PrimaryPart then found else nil
end

local function build()
	local source = custom()
	local body = bone("Body", nil, CFrame.identity)
	if source then
		local copy = source:Clone()
		copy.Name = "Tragamares"
		local pivot = copy:GetPivot()
		for _, part in copy:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				table.insert(pieces, { Part = part, Bone = body, Offset = pivot:ToObjectSpace(part.CFrame) })
				if part.Name == "Panza" then
					table.insert(belly, part)
				end
			end
		end
		model = copy
		return
	end
	local created = Instance.new("Model")
	created.Name = "Tragamares"
	model = created

	-- Cuerpo: tres moles cruzadas que cortan las esquinas
	add(body, v3(40, 30, 58), at(0, 0, 6), HULL, ROCK)
	add(body, v3(47, 19, 52), at(0, 0, 4), SHADE, ROCK)
	add(body, v3(27, 38, 50), at(0, 1, 6), HULL, ROCK)
	table.insert(belly, add(body, v3(33, 6, 56), at(0, -15.5, 2), PALE, HIDE))
	table.insert(belly, add(body, v3(23, 5, 46), at(0, -18.6, 4), PALE, HIDE))
	-- Cabeza, con el morro en cuña, y la garganta
	add(body, v3(44, 20, 26), at(0, 6.5, -31), HULL, ROCK)
	add(body, v3(30, 10, 22), at(0, 15, -27), SHADE, ROCK)
	add(
		body,
		v3(40, 12, 9),
		at(0, 6.6, -46.5),
		SHADE,
		{ Material = M.Slate, Shape = Enum.PartType.Wedge, Shadow = true }
	)
	add(body, v3(38, 12, 36), at(0, -4, -28), rgb(52, 22, 34), HIDE)
	for index = -3, 3 do
		-- Colmillos: en cuña, con la punta hacia abajo
		local back = math.abs(index) * 1.4
		add(body, v3(4, 8.4 - math.abs(index), 3), at(index * 5.7, -6.6, -46.5 + back) * A(math.pi, 0, 0), BONE, FANG)
	end
	-- Percebes y cicatrices
	for _, spot in { { 17, 11, 6 }, { -16, 13, 14 }, { 11, 19, 22 }, { -22, 5, -2 }, { 22, 6, 18 } } do
		local place = at(spot[1], spot[2], spot[3])
		add(body, v3(6, 4, 6), place * A(0.4, 0.5, 0.3), rgb(132, 128, 122), ROCK)
		add(body, v3(3, 3, 3), place * at(3, 1.4, 2) * A(0.7, 0.2, 0.5), rgb(160, 154, 142), ROCK)
	end
	-- Cresta de espinas
	for index = 0, 5 do
		local size = 12 - math.abs(index - 2) * 1.6
		add(
			body,
			v3(2.4, size, size * 0.9),
			at(0, 19 + size * 0.32, -20 + index * 10),
			if index % 2 == 0 then rgb(112, 52, 62) else rgb(92, 44, 58),
			{ Material = M.Slate, Shape = Enum.PartType.Wedge }
		)
	end
	-- Ojos con cara de pocos amigos, y cuernos
	for _, side in { -1, 1 } do
		-- El ojo da la vuelta a la esquina: se ve igual de frente que de perfil.
		add(body, v3(11, 7.6, 11), at(side * 17.2, 12.4, -39.4), INK, ROCK)
		add(body, v3(9.6, 4.8, 9.6), at(side * 18.2, 12.2, -40.4), rgb(150, 98, 30), GLOWING)
		add(body, v3(3, 5.2, 3), at(side * 21.2, 12.2, -43.4) * A(0, math.pi / 4, 0), INK)
		add(body, v3(14, 4, 11), at(side * 16.6, 17.4, -39.6) * A(-0.1, 0, side * 0.42), SHADE, ROCK)
		add(body, v3(4.6, 11, 4.6), at(side * 13, 23, -24) * A(0.6, 0, -side * 0.45), BONE, ROCK)
		add(body, v3(3, 8, 3), at(side * 17, 30.6, -18.6) * A(0.9, 0, -side * 0.5), BONE, ROCK)
	end

	-- Mandíbula
	local jaw = bone("Jaw", body, at(0, -5, -10))
	add(jaw, v3(42, 8, 42), at(0, -3.6, -17), SHADE, ROCK)
	table.insert(belly, add(jaw, v3(34, 6, 36), at(0, -8.6, -15), PALE, HIDE))
	add(jaw, v3(30, 2, 32), at(0, 1.2, -17), rgb(128, 54, 62), HIDE) -- lengua
	for index = -2, 2 do
		local back = math.abs(index) * 1.4
		add(jaw, v3(4.2, 7.6, 3), at(index * 7.6, 3.6, -35.6 + back), BONE, FANG)
	end

	-- Aletas
	for _, side in { -1, 1 } do
		local fin = bone(if side < 0 then "FinL" else "FinR", body, at(side * 20, -6, -4))
		add(fin, v3(20, 4, 16), at(side * 9, 0, 3) * A(0, -side * 0.35, 0), SHADE, ROCK)
		add(fin, v3(20, 2.6, 10), at(side * 24, 0, 10) * A(0, -side * 0.6, 0), SHADE, ROCK)
	end
	-- Cola en dos tramos
	local tail = bone("Tail", body, at(0, 0, 32))
	add(tail, v3(26, 18, 36), at(0, 0, 12), HULL, ROCK)
	add(tail, v3(18, 25, 32), at(0, 0, 11), SHADE, ROCK)
	table.insert(belly, add(tail, v3(17, 4, 30), at(0, -11.6, 10), PALE, HIDE))
	local tip = bone("Tip", tail, at(0, 0, 30))
	add(tip, v3(14, 13, 32), at(0, 0, 10), HULL, ROCK)
	for _, side in { -1, 1 } do
		add(tip, v3(32, 3.4, 14), at(side * 14, 0, 30) * A(0, side * 0.5, 0), SHADE, ROCK)
	end
	for _, part in belly do
		part.Name = "Panza"
	end
end

local function pose(name: string, frame: CFrame)
	local target = bones[name]
	if target then
		target.Pose = frame
	end
end

local function place(root: CFrame)
	table.clear(parts)
	table.clear(frames)
	for _, item in order do
		local base = if item.Parent then item.Parent.World else root
		item.World = base * item.Pivot * item.Pose
	end
	for _, piece in pieces do
		table.insert(parts, piece.Part)
		table.insert(frames, piece.Bone.World * piece.Offset)
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Estado ------------------------------------------------------------------------------------------

local mode = "Hidden"
local lastY = 0
local glowing = false
local dripAt = 0
local suckAt = 0

local function setGlow(on: boolean)
	glowing = on
	for _, part in belly do
		part.Material = if on then M.Neon else M.Leather
		part.Color = if on then GLOW else PALE
	end
	if lamp then
		lamp.Enabled = on
	end
end

local function show(visible: boolean)
	if model then
		model.Parent = if visible then Make.Folder else nil
	end
end

local function surface(position: Vector3): Vector3
	return Vector3.new(position.X, 0.4, position.Z)
end

local function bigSplash(position: Vector3, size: number)
	Fx.splash(position, size)
	Fx.ring(surface(position), 8, 95, rgb(235, 252, 255), 1.4, 6)
	CameraController.shakeFrom(position, 0.9, 520)
end

local function leap(state: Instance, now: number): boolean
	local from, to = state:GetAttribute("BossFrom"), state:GetAttribute("BossTo")
	local apex = state:GetAttribute("BossApex") :: number? or 100
	local duration = state:GetAttribute("BossTime") :: number? or 5
	local began = state:GetAttribute("BossAt") :: number? or 0
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return false
	end
	local t = (Workspace:GetServerTimeNow() - began) / duration
	if t < 0 or t > 1.12 then
		return false
	end
	local function arc(alpha: number): Vector3
		return from:Lerp(to, alpha) + UP * apex * 4 * alpha * (1 - alpha)
	end
	local mouth = arc(t)
	local heading = (arc(t + 0.01) - arc(t - 0.01)).Unit
	local roll = math.sin(t * math.pi) * 0.22
	-- Abre la bocota al subir y la cierra justo en lo más alto: ¡glup!
	local open = math.clamp((t - 0.16) / 0.2, 0, 1) * (1 - math.clamp((t - 0.49) / 0.05, 0, 1))
	pose("Jaw", A(-0.75 * open - 0.05, 0, 0))
	pose("Tail", A(math.sin(now * 4.5) * 0.28, 0, 0))
	pose("Tip", A(math.sin(now * 4.5 - 0.9) * 0.42, 0, 0))
	local flap = math.sin(now * 5) * 0.4
	pose("FinL", A(0, 0, flap))
	pose("FinR", A(0, 0, -flap))
	place(CFrame.lookAlong(mouth, heading) * A(0, 0, roll) * BODY_FROM_MOUTH)

	if (lastY < 0) ~= (mouth.Y < 0) then
		bigSplash(mouth, if mouth.Y < 0 then 6 else 5)
		if mouth.Y > 0 then
			Audio.play("TragamaresRugido", mouth)
		end
	end
	lastY = mouth.Y
	if mouth.Y > 0 and now > dripAt then
		dripAt = now + 0.05
		local spot = mouth - heading * math.random(0, 80) + Vector3.new(math.random(-18, 18), -10, math.random(-18, 18))
		Fx.emit("Foam", spot, 2, if glowing then rgb(255, 240, 180) else nil, 4)
	end
	return true
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- La despedida: se asoma con la panza brillando, levanta la cola y se va derecho al fondo.
local function sink(state: Instance, now: number): boolean
	local where = state:GetAttribute("BossTo")
	local duration = state:GetAttribute("BossTime") :: number? or 7
	local began = state:GetAttribute("BossAt") :: number? or 0
	if typeof(where) ~= "Vector3" then
		return false
	end
	local t = (Workspace:GetServerTimeNow() - began) / duration
	if t < 0 or t > 1 then
		return false
	end
	local rise, tip = smooth(t / 0.2), smooth((t - 0.25) / 0.25)
	local dive = math.clamp((t - 0.44) / 0.56, 0, 1)
	local pitch = 0.32 * rise * (1 - tip) - 1.45 * tip
	local y = -36 + 38 * rise - 26 * tip - 140 * dive ^ 1.7
	local beat = now * 3.4
	pose("Jaw", A(-0.28 * rise * (1 - tip) - 0.05, 0, 0))
	pose("Tail", A(math.sin(beat) * 0.24, 0, 0))
	pose("Tip", A(math.sin(beat - 0.9) * 0.45, 0, 0))
	local flap = math.sin(now * 3) * 0.35
	pose("FinL", A(0, 0, flap))
	pose("FinR", A(0, 0, -flap))
	-- De perfil a la isla: se ve bien la panza encendida.
	local frame = CFrame.lookAlong(Vector3.new(where.X, y, where.Z), Vector3.new(-0.35, 0, -1).Unit)
		* A(pitch, 0, math.sin(now * 1.3) * 0.07)
	place(frame)

	local tail = (frame * CFrame.new(0, 0, 74)).Position
	local top = math.max(tail.Y, y + 18)
	if (lastY < 0) ~= (top < 0) then
		bigSplash(where, if top < 0 then 6 else 4)
		Audio.play(if top < 0 then "TragamaresRugido" else "Tragamares", where, 1, if top < 0 then 0.75 else 1)
	end
	lastY = top
	if lamp then
		lamp.Brightness = 3 * (1 - dive)
	end
	-- Remolino y burbujas
	if now > dripAt then
		dripAt = now + 0.06
		local radius = 34 - 18 * tip
		for index = 0, 1 do
			local angle = now * 5 + index * math.pi
			local spot = surface(where) + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
			Fx.emit("Foam", spot, 2, if glowing then rgb(255, 244, 200) else nil, 4)
		end
	end
	if now > suckAt then
		suckAt = now + 0.7
		Fx.ring(surface(where), 78, 14, rgb(170, 196, 206), 1.1, 4)
	end
	return true
end

-- Una copia quieta, con la boca entreabierta: su retrato en los diálogos.
function BossView.portrait(): Model
	pose("Jaw", A(-0.3, 0, 0))
	place(CFrame.identity)
	local copy = (model :: Model):Clone()
	pose("Jaw", CFrame.identity)
	place(CFrame.new(0, -2000, 0))
	return copy
end

function BossView.start()
	build()
	local created = model :: Model
	local core = Make.part(created, Vector3.one, CFrame.new(0, -2000, 0), GLOW, { Transparency = 1 })
	table.insert(pieces, { Part = core :: BasePart, Bone = bones.Body, Offset = CFrame.new(0, -14, -6) })
	lamp = Make.light(core, GLOW, 60, 3)

	local state = ReplicatedStorage:WaitForChild("State")
	local function refreshGlow()
		setGlow(state:GetAttribute("Lighthouse") == "Eaten")
	end
	state:GetAttributeChangedSignal("Lighthouse"):Connect(refreshGlow)
	refreshGlow()

	RunService:BindToRenderStep("Jefe", Enum.RenderPriority.Camera.Value + 7, function()
		local now = os.clock()
		local wanted = state:GetAttribute("BossMode") :: string? or "Hidden"
		if wanted ~= mode then
			mode = wanted
			lastY = -50
			if lamp then
				lamp.Brightness = 3
			end
		end
		local visible = false
		if mode == "Leap" then
			visible = leap(state, now)
		elseif mode == "Sink" then
			visible = sink(state, now)
		end
		if visible ~= (created.Parent ~= nil) then
			show(visible)
		end
		if visible and glowing then
			local pulse = 0.75 + math.sin(now * 3) * 0.25
			for _, part in belly do
				part.Color = GLOW:Lerp(DIM_GLOW, 1 - pulse)
			end
		end
	end)
end

return BossView
