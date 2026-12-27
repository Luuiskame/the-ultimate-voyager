--!strict
-- El Tragamares, dibujado con piezas. Diseño provisional: para usar el modelo definitivo pon un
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
local ROUND = { Ellipsoid = true, Shadow = true } :: Make.Look
local SOFT = { Ellipsoid = true } :: Make.Look
local BALL = { Shape = Enum.PartType.Ball } :: Make.Look

local PURPLE, DEEP, LILAC = rgb(112, 72, 196), rgb(72, 44, 140), rgb(206, 178, 255)
local GLOW = rgb(255, 226, 110)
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

	-- Cuerpo
	add(body, Vector3.new(46, 38, 82), CFrame.new(0, 0, 0), PURPLE, ROUND)
	table.insert(belly, add(body, Vector3.new(39, 28, 70), CFrame.new(0, -7.5, 1), LILAC, SOFT))
	add(body, Vector3.new(47, 27, 48), CFrame.new(0, 5, -27), PURPLE, ROUND)
	add(body, Vector3.new(40, 15, 40), CFrame.new(0, -4, -31), rgb(64, 18, 72), SOFT) -- garganta
	for index = 0, 6 do
		local angle = (index - 3) * 0.33
		local at = CFrame.new(0, 0.5, -27) * A(0, angle, 0) * CFrame.new(0, -4.4, -21.5)
		add(body, Vector3.new(3.8, 6.5, 2.6), at * A(math.pi, 0, 0), rgb(255, 252, 240), SOFT)
	end
	-- Manchas
	for _, spot in
		{
			CFrame.new(16, 12, 4),
			CFrame.new(-15, 13, 12),
			CFrame.new(9, 17, 18),
			CFrame.new(-19, 7, -4),
			CFrame.new(20, 5, 16),
		}
	do
		add(body, Vector3.one * 8, spot, rgb(140, 100, 224), SOFT)
	end
	-- Cresta
	for index = 0, 5 do
		local z = -22 + index * 11
		local size = 11 - math.abs(index - 2) * 1.6
		add(
			body,
			Vector3.new(2.6, size, size),
			CFrame.new(0, 18.4 - math.abs(z) * 0.09, z) * A(-0.5, 0, 0),
			if index % 2 == 0 then rgb(255, 120, 160) else rgb(255, 160, 90),
			SOFT
		)
	end
	-- Ojos con cara de pocos amigos
	for _, side in { -1, 1 } do
		add(body, Vector3.one * 11, CFrame.new(side * 15.5, 12.5, -39), rgb(255, 250, 225), BALL)
		add(body, Vector3.one * 5.4, CFrame.new(side * 16.4, 12.8, -42.6), rgb(35, 20, 50), BALL)
		add(body, Vector3.one * 1.8, CFrame.new(side * 15.6, 14.4, -44.9), rgb(255, 255, 255), {
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.Neon,
		})
		add(body, Vector3.new(13, 4, 9), CFrame.new(side * 15.2, 18.2, -39.5) * A(-0.2, 0, side * 0.42), DEEP, SOFT)
		add(
			body,
			Vector3.new(4, 13, 4),
			CFrame.new(side * 12, 22, -24) * A(0.6, 0, -side * 0.45),
			rgb(255, 236, 200),
			SOFT
		)
	end

	-- Mandíbula
	local jaw = bone("Jaw", body, CFrame.new(0, -5, -10))
	add(jaw, Vector3.new(44, 13, 46), CFrame.new(0, -4, -19), DEEP, ROUND)
	table.insert(belly, add(jaw, Vector3.new(38, 10, 40), CFrame.new(0, -7, -17), LILAC, SOFT))
	add(jaw, Vector3.new(34, 3, 34), CFrame.new(0, 1.6, -19), rgb(255, 120, 150), SOFT) -- lengua
	for index = 0, 5 do
		local angle = (index - 2.5) * 0.36
		add(
			jaw,
			Vector3.new(4.2, 7, 2.8),
			CFrame.new(0, 1, -17) * A(0, angle, 0) * CFrame.new(0, 2, -21),
			rgb(255, 252, 240),
			SOFT
		)
	end

	-- Aletas
	for _, side in { -1, 1 } do
		local fin = bone(if side < 0 then "FinL" else "FinR", body, CFrame.new(side * 20, -6, -4))
		add(fin, Vector3.new(36, 4, 17), CFrame.new(side * 16, 0, 5) * A(0, -side * 0.45, 0), DEEP, ROUND)
	end
	-- Cola en dos tramos
	local tail = bone("Tail", body, CFrame.new(0, 0, 32))
	add(tail, Vector3.new(29, 24, 44), CFrame.new(0, 0, 14), PURPLE, ROUND)
	table.insert(belly, add(tail, Vector3.new(23, 16, 34), CFrame.new(0, -5, 12), LILAC, SOFT))
	local tip = bone("Tip", tail, CFrame.new(0, 0, 30))
	add(tip, Vector3.new(14, 12, 34), CFrame.new(0, 0, 11), PURPLE, ROUND)
	for _, side in { -1, 1 } do
		add(tip, Vector3.new(34, 4, 15), CFrame.new(side * 14, 0, 30) * A(0, side * 0.5, 0), DEEP, ROUND)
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
		part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = if on then GLOW else LILAC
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
	local function at(alpha: number): Vector3
		return from:Lerp(to, alpha) + UP * apex * 4 * alpha * (1 - alpha)
	end
	local mouth = at(t)
	local heading = (at(t + 0.01) - at(t - 0.01)).Unit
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
	local at = state:GetAttribute("BossTo")
	local duration = state:GetAttribute("BossTime") :: number? or 7
	local began = state:GetAttribute("BossAt") :: number? or 0
	if typeof(at) ~= "Vector3" then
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
	local frame = CFrame.lookAlong(Vector3.new(at.X, y, at.Z), Vector3.new(-0.35, 0, -1).Unit)
		* A(pitch, 0, math.sin(now * 1.3) * 0.07)
	place(frame)

	local tail = (frame * CFrame.new(0, 0, 74)).Position
	local top = math.max(tail.Y, y + 18)
	if (lastY < 0) ~= (top < 0) then
		bigSplash(at, if top < 0 then 6 else 4)
		Audio.play(if top < 0 then "TragamaresRugido" else "Tragamares", at, 1, if top < 0 then 0.75 else 1)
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
			local spot = surface(at) + Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
			Fx.emit("Foam", spot, 2, if glowing then rgb(255, 244, 200) else nil, 4)
		end
	end
	if now > suckAt then
		suckAt = now + 0.7
		Fx.ring(surface(at), 78, 14, rgb(225, 250, 255), 1.1, 4)
	end
	return true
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
				part.Color = GLOW:Lerp(rgb(255, 170, 60), 1 - pulse)
			end
		end
	end)
end

return BossView
