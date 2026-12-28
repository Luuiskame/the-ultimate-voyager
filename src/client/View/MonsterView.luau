--!strict
-- Dibuja y anima los bichos, y responde a la pregunta "¿a quién le estoy dando?".
-- El servidor manda posiciones 15 veces por segundo; aquí se suavizan.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Bubble = require(script.Parent.Parent.Ui.Bubble)
local CombatText = require(script.Parent.Parent.Ui.CombatText)
local BossFx = require(script.Parent.BossFx)
local Bosses = require(script.Parent.Bosses)
local Fx = require(script.Parent.Fx)
local Kit = require(script.Parent.Parent.Ui.Kit)
local MonsterModels = require(script.Parent.MonsterModels)
local Sculpt = require(script.Parent.Sculpt)
local Thrown = require(script.Parent.Thrown)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local TAU = math.pi * 2
local PACKET = 17
local STEP = 1 / MonsterConfig.PoseRate
export type View = Sculpt.View

local MonsterView = {}
MonsterView.All = {} :: { [number]: View }
MonsterView.Killed = {} :: { (species: string, position: Vector3) -> () }

local views = MonsterView.All
local localPlayer = Players.LocalPlayer
local pending: { [number]: { Position: Vector3, Yaw: number, Space: number, Pose: number, Flip: boolean } } = {}
-- Mundo, cubierta (pisa el barco) o costado (nada a su lado: rumbo y posición del barco, sin balanceo).
local Space = { World = 0, Side = 1, Deck = 2 }

local function boatRoot(): BasePart?
	local _, root = SimWorld.getBoat()
	return root
end

local function frameOf(space: number): CFrame
	local root = if space == Space.World then nil else boatRoot()
	if not root then
		return CFrame.identity
	end
	return if space == Space.Deck then root.CFrame else SimWorld.heading(root)
end

local function yawOf(frame: CFrame): number
	local _, yaw = frame:ToOrientation()
	return yaw
end

-- Vida sobre la cabeza --------------------------------------------------------------------------

local function showBar(view: View)
	if MonsterConfig.Bosses[view.Def.Behavior] then
		return -- los jefes tienen su barra grande en pantalla
	end
	view.BarUntil = os.clock() + 4
	if not view.Bar then
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(5.2, 0.75)
		gui.LightInfluence = 0
		gui.MaxDistance = 170
		gui.AlwaysOnTop = false
		local back = Kit.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Kit.Colors.Ink,
			BorderSizePixel = 0,
			Parent = gui,
		}, {
			Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Kit.make("UISizeConstraint", { MaxSize = Vector2.new(150, 22) }), -- pegado a la cámara no crece más
		})
		local fill = Kit.make("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0.02, 0.5),
			Size = UDim2.fromScale(0.96, 0.66),
			BackgroundColor3 = Kit.Colors.Green,
			BorderSizePixel = 0,
			Parent = back,
		}, { Kit.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
		local body = view.Puppet.Parts[1]
		local lift = UP * (view.Puppet.Height - view.Def.Height * view.Scale)
		gui.StudsOffsetWorldSpace = body.CFrame:VectorToObjectSpace(lift)
		gui.Adornee = body
		gui.Parent = body
		view.Bar, view.BarFill = gui, fill
	end
	local health = view.Holder:GetAttribute("Health") :: number? or 0
	local maximum = view.Holder:GetAttribute("MaxHealth") :: number? or 1
	local ratio = math.clamp(health / maximum, 0, 1)
	local fill = view.BarFill :: Frame
	fill.Size = UDim2.fromScale(0.96 * ratio, 0.66)
	fill.BackgroundColor3 = if ratio > 0.5
		then Kit.Colors.Green
		elseif ratio > 0.25 then Kit.Colors.Yellow
		else Kit.Colors.Red
	local bar = view.Bar :: BillboardGui
	bar.Enabled = ratio > 0
end

-- Aparecer y desaparecer -------------------------------------------------------------------------

local function apply(view: View, position: Vector3, yaw: number, space: number, pose: number, flip: boolean)
	local now = os.clock()
	if not view.Ready then
		view.Ready = true
		view.Space, view.OnBoat = space, space == Space.Deck
		view.From, view.To = position, position
		view.FromYaw, view.ToYaw = yaw, yaw
	else
		-- Desde donde se ve ahora mismo hasta el dato nuevo.
		local alpha = math.min((now - view.At) / (STEP * 1.15), 1.2)
		local shown = view.From:Lerp(view.To, alpha)
		local turn = (view.ToYaw - view.FromYaw + math.pi) % TAU - math.pi
		view.FromYaw += turn * math.min(alpha, 1)
		if space ~= view.Space then
			-- Cambia de coordenadas sin que se note en pantalla.
			local before, after = frameOf(view.Space), frameOf(space)
			shown = after:PointToObjectSpace(before:PointToWorldSpace(shown))
			view.FromYaw += yawOf(before) - yawOf(after)
			view.Space, view.OnBoat = space, space == Space.Deck
		end
		view.From = if (shown - position).Magnitude > 40 then position else shown
		view.To, view.ToYaw = position, yaw
	end
	view.At = now
	if pose ~= view.Pose or flip ~= view.Flip then
		view.Pose, view.Flip = pose, flip
		view.PoseAt = now
	end
end

local function create(holder: Instance)
	local id = tonumber(holder.Name)
	local species = holder:GetAttribute("Species")
	if not id or type(species) ~= "string" or views[id] then
		return
	end
	local tier = holder:GetAttribute("Tier") :: number? or 1
	local scale = holder:GetAttribute("Scale") :: number? or 1
	local def = MonsterConfig.Species[species]
	local puppet = MonsterModels.create(species, tier, scale)
	local spheres: { { At: Vector3, Radius: number } } = {}
	for _, ball in puppet.Body do
		table.insert(spheres, { At = Vector3.new(0, -500, 0), Radius = ball.Radius })
	end
	if #spheres == 0 then
		spheres = { { At = Vector3.new(0, -500, 0), Radius = def.Radius * scale } }
	end
	local view: View = {
		Id = id,
		Holder = holder,
		Species = species,
		Def = def,
		Tier = tier,
		Scale = scale,
		Puppet = puppet,
		Skin = Bosses.Skins[species],
		Look = holder:GetAttribute("Look") :: number? or 0,
		Gone = false,
		Ready = false,
		Shown = false,
		Space = Space.World,
		OnBoat = false,
		Mine = holder:GetAttribute("Owner") == localPlayer.UserId,
		From = Vector3.zero,
		To = Vector3.zero,
		FromYaw = 0,
		ToYaw = 0,
		At = 0,
		Base = CFrame.new(0, -500, 0),
		Whole = CFrame.new(0, -500, 0),
		Center = Vector3.new(0, -500, 0),
		Spheres = spheres,
		Speed = 0,
		Pose = 0,
		Flip = false,
		PoseAt = 0,
		PoseTime = 0.5,
		Phase = math.random() * 10,
		Tilt = Vector2.zero,
		TiltSpeed = Vector2.zero,
		Flash = 0,
		Alarm = 0,
		Tinted = false,
		Lit = false,
		Faded = false,
		FuseEnd = nil,
		Splashed = 0,
		Smoulder = 0,
		Bar = nil,
		BarFill = nil,
		BarUntil = 0,
		LastHit = Vector3.zero,
	}
	views[id] = view
	local early = pending[id]
	if early then
		pending[id] = nil
		apply(view, early.Position, early.Yaw, early.Space, early.Pose, early.Flip)
	end
end

local function destroy(id: number)
	local view = views[id]
	if view then
		views[id] = nil
		view.Puppet.Model:Destroy()
	end
end

local function onPoses(packet: buffer)
	for index = 0, buffer.len(packet) // PACKET - 1 do
		local at = index * PACKET
		local id = buffer.readu16(packet, at)
		local flags = buffer.readu8(packet, at + 2)
		local position =
			Vector3.new(buffer.readf32(packet, at + 3), buffer.readf32(packet, at + 7), buffer.readf32(packet, at + 11))
		local yaw = buffer.readu16(packet, at + 15) / 65535 * TAU
		local space = if flags >= 128 then Space.Deck elseif flags >= 64 then Space.Side else Space.World
		local pose, flip = flags % 32, flags % 64 >= 32
		local view = views[id]
		if view then
			apply(view, position, yaw, space, pose, flip)
		else
			pending[id] = { Position = position, Yaw = yaw, Space = space, Pose = pose, Flip = flip }
		end
	end
end

-- Animación --------------------------------------------------------------------------------------

local pose = Sculpt.pose
local A = CFrame.Angles

local animate: { [string]: (View, number, number, number) -> CFrame } = table.clone(Bosses.Animate)

-- Cada función coloca los huesos y devuelve un movimiento extra para todo el cuerpo.
-- t = segundos en la pose actual · walk = fase de los pasos · now = reloj
function animate.Chaser(view, t, walk, now)
	local pace = math.clamp(view.Speed / 14, 0, 1.4)
	for index = 1, 3 do
		for _, side in { "L", "R" } do
			local shift = index * 2.1 + (if side == "L" then 0 else math.pi)
			local lift = math.max(math.sin(walk + shift), 0) * 0.5 * pace
			local swing = math.cos(walk + shift) * 0.35 * pace
			local sign = if side == "L" then -1 else 1
			pose(view, "Leg" .. index .. side, A(0, swing, lift * sign))
		end
	end
	local claw, spread, bob = math.sin(now * 2.4) * 0.12, 0, math.abs(math.sin(walk)) * 0.35 * pace
	local body = CFrame.new(0, bob, 0) * A(0, 0, math.sin(walk) * 0.07 * pace)
	if view.Pose == Pose.Windup then
		local k = math.min(t / 0.18, 1)
		claw, spread = 1.35 * k, 0.4 * k
		body = CFrame.new(math.sin(now * 70) * 0.12, -0.35 * k, 0.9 * k) * A(0.28 * k, 0, 0)
	elseif view.Pose == Pose.Attack then
		local k = math.min(t / 0.09, 1)
		claw, spread = 1.35 - 2 * k, -0.35
		body = CFrame.new(0, 0.3, -1.2 * k) * A(-0.3 * k, 0, 0)
	elseif view.Pose == Pose.Roar then
		claw, spread = 1.5 + math.sin(now * 26) * 0.2, 0.7
		body = CFrame.new(0, 0.5 + math.sin(now * 40) * 0.12, 0) * A(0.25, 0, 0)
	elseif view.Pose == Pose.Stun then
		claw, spread = -0.5, 0.6
		body = CFrame.new(0, -0.5, 0) * A(math.sin(now * 14) * 0.12, 0, math.cos(now * 11) * 0.16)
	elseif view.Pose == Pose.Air then
		claw, spread = 1.1, 0.5
		body = A(math.sin(now * 9) * 0.15, 0, 0)
	end
	pose(view, "ClawL", A(claw, spread, 0))
	pose(view, "ClawR", A(claw + math.sin(now * 3.1) * 0.06, -spread, 0))
	return body
end
animate.King = animate.Chaser
animate.Louse = animate.Chaser

function animate.Turret(view, t, _walk, now)
	local sway = A(math.sin(now * 1.7 + view.Id) * 0.05, 0, math.cos(now * 1.3 + view.Id) * 0.07)
	local head = A(math.sin(now * 2.2) * 0.08, math.sin(now * 1.1) * 0.12, 0)
	if view.Pose == Pose.Windup then
		local k = math.min(t / 0.3, 1)
		head = CFrame.new(0, 0.2 * k, 1.3 * k) * A(0.35 * k, 0, math.sin(now * 60) * 0.05)
	elseif view.Pose == Pose.Attack and t < 0.35 then
		local k = 1 - t / 0.35
		head = CFrame.new(0, -0.3 * k, -1.5 * k) * A(-0.25 * k, 0, 0)
	end
	pose(view, "Head", head)
	return sway
end

function animate.Lobber(view, t, walk, now)
	local pace = math.clamp(view.Speed / 14, 0, 1.3)
	local swing = math.sin(walk) * 0.8 * pace
	pose(view, "LegL", A(swing, 0, 0))
	pose(view, "LegR", A(-swing, 0, 0))
	pose(view, "ArmL", A(-swing, 0, -0.1))
	pose(view, "Tail", A(0, math.sin(now * 4) * 0.4, 0))
	local arm = A(0.3 + math.sin(now * 3) * 0.1, 0, 0.1)
	local body = CFrame.new(0, math.abs(math.sin(walk)) * 0.5 * pace, 0)
	if view.Pose == Pose.Windup then
		local k = math.min(t / 0.25, 1)
		arm = A(-2.7 * k, 0, 0.2)
		body = A(0.25 * k, 0, 0)
	elseif view.Pose == Pose.Attack and t < 0.35 then
		arm = A(1.5 - t * 2, 0, 0)
		body = A(-0.3 * (1 - t / 0.35), 0, 0)
	elseif view.Pose == Pose.Stun then
		body = A(math.sin(now * 14) * 0.2, now * 5, 0)
		arm = A(-2.4, 0, 0.6)
	end
	pose(view, "ArmR", arm)
	pose(view, "Head", A(math.sin(now * 2.3) * 0.08, math.sin(now * 1.4) * 0.16, 0))
	return body
end

function animate.Boarder(view, t, _walk, now)
	local beat = now * (if view.Pose == Pose.Attack then 17 else 7) + view.Id
	pose(view, "Tail", A(0, math.sin(beat) * 0.5, 0))
	if view.Pose == Pose.Air then
		-- Salto a cubierta (o de vuelta al agua): sigue el arco y sacude la cola.
		pose(view, "Tail", A(0, math.sin(now * 22) * 0.6, 0))
		return CFrame.new(0, 2, 0) * A(0.95 - math.min(t / 0.85, 1) * 1.8, 0, math.sin(now * 11) * 0.12)
	elseif view.OnBoat then
		-- Fuera del agua: panza abajo sobre las tablas, a coletazos.
		pose(view, "Tail", A(0, math.sin(now * 13 + view.Id) * 0.75, 0))
		if view.Pose == Pose.Windup then
			local k = math.min(t / 0.25, 1)
			return CFrame.new(math.sin(now * 60) * 0.15, 3 + k * 0.6, 1.6 * k) * A(0.42 * k, 0, 0)
		elseif view.Pose == Pose.Attack then
			return CFrame.new(0, 2.7, 0) * A(-0.08, math.sin(now * 20) * 0.08, 0)
		elseif view.Pose == Pose.Stun then
			return CFrame.new(0, 2.9, 0) * A(0, math.sin(now * 4) * 0.12, math.sin(now * 6) * 0.45)
		end
		local hop = math.abs(math.sin(now * 8 + view.Id))
		return CFrame.new(0, 2.8 + hop * 0.9, 0) * A(hop * 0.16, math.sin(now * 8) * 0.22, math.sin(now * 5) * 0.12)
	end
	local depth = -1.1 + math.sin(now * 2 + view.Id) * 0.3
	local tilt = A(0, math.sin(beat - 0.8) * 0.09, math.sin(now * 1.6) * 0.08)
	if view.Pose == Pose.Windup then
		-- Asoma la cabeza y tiembla: va a saltar.
		local k = math.min(t / 0.4, 1)
		return CFrame.new(math.sin(now * 55) * 0.2, depth + 2.4 * k, 0) * A(0.38 * k, 0, 0) * tilt
	elseif view.Pose == Pose.Attack then
		return CFrame.new(0, depth + 1.6 + math.abs(math.sin(now * 9)) * 1.6, 0)
			* A(math.cos(now * 9) * 0.22, 0, 0)
			* tilt
	elseif view.Pose == Pose.Stun then
		return CFrame.new(0, depth + 1, 0) * A(0, 0, t * 9)
	end
	return CFrame.new(0, depth, 0) * tilt
end

function animate.Leaper(view, t, _walk, now)
	local flap = math.sin(now * 34 + view.Id) * 0.75
	pose(view, "FinL", A(0, 0, -flap))
	pose(view, "FinR", A(0, 0, flap))
	pose(view, "Tail", A(0, math.sin(now * 20 + view.Id) * 0.6, 0))
	if view.Pose == Pose.Air then
		-- Gira siguiendo el arco del salto.
		return A(1 - math.min(t / 0.95, 1) * 2, 0, math.sin(now * 12) * 0.2)
	elseif view.Pose == Pose.Windup then
		local k = math.min(t / 0.2, 1)
		return CFrame.new(math.sin(now * 80) * 0.1, 0.2, 0.7 * k) * A(0.4 * k, 0, 0)
	elseif view.Pose == Pose.Attack then
		return CFrame.new(0, 0.4, -1.1) * A(-0.35, 0, 0)
	elseif view.Pose == Pose.Stun then
		return A(0, 0, math.pi / 2 + math.sin(now * 20) * 0.3)
	end
	return A(math.sin(now * 9) * 0.12, 0, math.sin(now * 7) * 0.1)
end

function animate.Drifter(view, _t, _walk, now)
	for index = 0, 5 do
		pose(view, "Arm" .. index, A(math.sin(now * 2.4 + index) * 0.35, 0, math.cos(now * 2.1 + index) * 0.35))
	end
	local pulse = math.sin(now * 2.6 + view.Id)
	local lift = if view.OnBoat then 3.4 else 0 -- en cubierta flota por encima de las tablas
	if view.Pose == Pose.Windup then
		return CFrame.new(math.sin(now * 60) * 0.25, lift + 1, math.cos(now * 47) * 0.25)
	end
	return CFrame.new(0, lift + pulse * 0.6, 0) * A(pulse * 0.06, 0, math.cos(now * 1.9) * 0.08)
end

-- Mini jefe de los charcos. Hidden = bajo el agua.
function animate.Spouter(view, t, _walk, now)
	local swing = math.sin(now * 2.2)
	pose(view, "ArmL", A(swing * 0.2, 0, -0.35 - math.sin(now * 2.8) * 0.15))
	pose(view, "ArmR", A(-swing * 0.2, 0, 0.35 + math.sin(now * 2.8) * 0.15))
	if view.Pose == Pose.Hidden then
		return CFrame.new(0, -15 * math.min(t / 0.45, 1), 0) * A(0, t * 6, 0)
	elseif view.Pose == Pose.Roar then
		local k = math.min(t / 0.4, 1)
		local up = 1 - (1 - k) ^ 3
		pose(view, "ArmL", A(0, 0, -2.3 * k))
		pose(view, "ArmR", A(0, 0, 2.3 * k))
		return CFrame.new(0, -15 * (1 - up) + math.sin(k * math.pi) * 1.6, 0) * A(0, (1 - k) * 5, 0)
	elseif view.Pose == Pose.Windup then
		local k = math.min(t / 0.35, 1)
		pose(view, "ArmR", A(-2.6 * k, 0, 0.3))
		return CFrame.new(math.sin(now * 60) * 0.12, 0.3 * k, 0.9 * k) * A(0.3 * k, 0, 0)
	elseif view.Pose == Pose.Attack and t < 0.5 then
		local k = 1 - t / 0.5
		pose(view, "ArmR", A(1.2 * k, 0, 0.3))
		return CFrame.new(0, 0, -0.8 * k) * A(-0.3 * k, 0, 0)
	elseif view.Pose == Pose.Stun then
		return A(math.sin(now * 5) * 0.12, 0, math.cos(now * 4) * 0.14)
	end
	return CFrame.new(0, math.sin(now * 2.6) * 0.35, 0) * A(0, 0, swing * 0.06)
end

-- Patas de araña: andan en dos grupos de cuatro. `open` las levanta hacia los lados.
local function crawl(view: View, walk: number, pace: number, open: number)
	for index = 1, 4 do
		for side, name in { "L", "R" } do
			local sign = if side == 1 then -1 else 1
			local phase = walk + (index + side) % 2 * math.pi
			local lift = math.max(math.sin(phase), 0) * 0.42 * pace
			pose(view, "Leg" .. index .. name, A(0, math.cos(phase) * -0.3 * pace * sign, (lift + open) * sign))
		end
	end
end

-- Arañas: Windup = agachada para saltar.
function animate.Pouncer(view, t, walk, now)
	local pace = math.clamp(view.Speed / 16, 0, 1.3)
	local open = 0
	local belly = A(math.sin(now * 3 + view.Id) * 0.05, 0, math.sin(walk * 0.5) * 0.06 * pace)
	local body = CFrame.new(0, math.abs(math.sin(walk)) * 0.16 * pace, 0)
	if view.Pose == Pose.Windup then
		local k = math.min(t / 0.22, 1)
		open = 0.34 * k
		belly = A(-0.45 * k, 0, 0)
		body = CFrame.new(math.sin(now * 65) * 0.07, -0.85 * k, 0.5 * k)
	elseif view.Pose == Pose.Air then
		open = 0.5
		body = A(0.55 - math.min(t / 0.42, 1) * 1.1, 0, 0)
	elseif view.Pose == Pose.Attack then
		local k = 1 - math.min(t / 0.25, 1)
		open = 0.3 * k
		body = CFrame.new(0, -0.6 * k, -0.5 * k) * A(-0.22 * k, 0, 0)
	elseif view.Pose == Pose.Stun then
		open = 0.3
		body = A(math.sin(now * 14) * 0.12, 0, math.cos(now * 11) * 0.2)
	end
	crawl(view, walk, pace, open)
	pose(view, "Belly", belly)
	return body
end

-- La Viuda Coronada. Hidden = dormida; Charge = el casco al rojo; Rest = sentada, con la barriga al aire.
function animate.Widow(view, t, walk, now)
	local pace = math.clamp(view.Speed / 26, 0, 1.3)
	local open = 0
	local head = A(math.sin(now * 1.9) * 0.05, math.sin(now * 1.2) * 0.1, 0)
	local belly = A(math.sin(now * 2.6) * 0.04, 0, math.sin(walk * 0.5) * 0.05 * pace)
	local body = CFrame.new(0, math.abs(math.sin(walk)) * 0.2 * pace, 0) * A(0, 0, math.sin(walk) * 0.03 * pace)
	if view.Pose == Pose.Hidden then
		open = 0.44
		head = A(-0.35, 0, 0)
		body = CFrame.new(0, -1.35 + math.sin(now * 1.5) * 0.08, 0)
	elseif view.Pose == Pose.Roar then
		local k = math.min(t / 0.3, 1)
		head = A(0.1 * k, math.sin(now * 24) * 0.14 * k, 0)
		body = CFrame.new(0, 1.1 * k + math.sin(now * 38) * 0.06, 0.6 * k) * A(0.4 * k, 0, 0)
	elseif view.Pose == Pose.Windup then
		local k = math.min(t / 0.3, 1)
		open = 0.4 * k
		belly = A(-0.5 * k, 0, 0)
		body = CFrame.new(math.sin(now * 60) * 0.06, -1.25 * k, 0.5 * k)
	elseif view.Pose == Pose.Charge then
		local k = math.min(t / 0.35, 1)
		open = 0.14 * k
		head = CFrame.new(0, 0, -0.3 * k) * A(-0.12 * k, 0, 0)
		body = CFrame.new(math.sin(now * 70) * 0.05 * k, -0.45 * k, 0.5 * k)
	elseif view.Pose == Pose.Attack then
		local k = 1 - math.min(t / 0.3, 1)
		open = 0.25 * k
		body = CFrame.new(0, -0.7 * k, -0.6 * k) * A(-0.14 * k, 0, 0)
	elseif view.Pose == Pose.Air then
		open = 0.5
		body = A(0.5 - math.min(t / 0.55, 1), 0, 0)
	end
	crawl(view, walk, pace, open)
	if view.Pose == Pose.Roar then
		-- Amenaza con las patas de delante
		local k = math.min(t / 0.25, 1)
		pose(view, "Leg1L", A(0, -0.3 * k, -0.95 * k + math.sin(now * 20) * 0.08))
		pose(view, "Leg1R", A(0, 0.3 * k, 0.95 * k + math.sin(now * 23) * 0.08))
	elseif view.Pose == Pose.Rest then
		local k = 1 - (1 - math.min(t / 0.35, 1)) ^ 3
		local breath = math.sin(now * 5.5)
		for index, wide in { 0.75, 0.55, 0.4, 0.3 } do
			local sway = math.sin(now * 2.4 + index) * 0.06
			pose(view, "Leg" .. index .. "L", A(0, 0, -(wide + sway) * k))
			pose(view, "Leg" .. index .. "R", A(0, 0, (wide - sway) * k))
		end
		head = A(-1.1 * k + breath * 0.05, math.sin(now * 1.7) * 0.12, 0)
		belly = A(0.5 * k + breath * 0.03, 0, 0)
		body = CFrame.new(0, (3.9 + breath * 0.08) * k, -1.5 * k) * A(1.3 * k, 0, 0)
	end
	pose(view, "Head", head)
	pose(view, "Belly", belly)
	return body
end

-- La telaraña tiembla con los tirones de quien está dentro.
function animate.Web(_view, t, _walk, now)
	local grow = math.min(t / 0.12, 1)
	return CFrame.new(math.sin(now * 24) * 0.07, (grow - 1) * 3, math.cos(now * 19) * 0.07)
end

function animate.Dummy(_view, _t, _walk, _now)
	return CFrame.identity
end

-- Rojo oscuro porque el Neon lo aclara mucho.
local HOT = rgb(150, 14, 10)
local function light(view: View, on: boolean)
	view.Lit = on
	for _, piece in view.Puppet.Lamps do
		piece.Part.Material = if on then Enum.Material.Neon else Enum.Material.Glass
		piece.Part.Color = if on then HOT else piece.Color
	end
end

local function tint(view: View, color: Color3?, amount: number)
	for _, piece in view.Puppet.Pieces do
		-- Lo que tiene clavado por la arena no lo nota: solo brilla él
		piece.Part.Color = if color and not piece.Bone.World then piece.Color:Lerp(color, amount) else piece.Color
	end
	view.Tinted = color ~= nil
	if view.Lit then
		light(view, true)
	end
end

local function wake(view: View, now: number)
	-- Le han dado con la espada de fuego: arde unos segundos.
	if now > view.Smoulder and view.Holder:GetAttribute("Ablaze") == true then
		view.Smoulder = now + 0.06
		local radius = view.Def.Radius * view.Scale
		local spot = Vector3.new(math.random() - 0.5, math.random() * 0.9 - 0.35, math.random() - 0.5) * radius * 1.7
		Fx.emit("Fire", view.Center + spot, 1, nil, math.clamp(radius / 4, 0.5, 2))
	end
	-- Los que van por el agua dejan espuma.
	local kind = view.Def.Behavior
	if
		((kind == "Boarder" and not view.OnBoat) or (kind == "Leaper" and view.Pose == Pose.Move and view.From.Y < 0))
		and now > view.Splashed
	then
		view.Splashed = now + 0.09
		local world = view.Base.Position
		Fx.emit("Foam", Vector3.new(world.X, 0.3, world.Z), if view.Pose == Pose.Attack then 4 else 1, nil, view.Scale)
	end
end

local moveParts: { BasePart }, moveFrames: { CFrame } = {}, {}
local frame = 0

-- Recolocar piezas es lo más caro que hacen nuestros scripts en un móvil: de cerca, en todos los
-- cuadros; de lejos, uno de cada dos o cuatro; y fuera de cámara, nunca. Apuntar y golpear no
-- dependen de las piezas (usan Base y Center), así que siguen exactos.
local NEAR, FAR = 80, 200
local CLEAR = 10 -- la cámara va a 11 studs del personaje: lo que quede antes, estorba

-- Un jefe que se esconde: fuera de la vista hasta que vuelva a salir.
local function hidden(view: View): boolean
	if not view.Skin then
		return false
	end
	local gone = view.Holder:GetAttribute("Gone") == true
	if gone and not view.Gone and view.Shown then
		for _, piece in view.Puppet.Pieces do
			table.insert(moveParts, piece.Part)
			table.insert(moveFrames, Sculpt.PARKED)
		end
	end
	view.Gone = gone
	return gone
end

-- De un bicho enorme solo se aclaran las piezas que caen entre la cámara y quien juega.
local function peek(view: View, eye: Vector3, look: Vector3)
	for _, piece in view.Puppet.Pieces do
		local part = piece.Part
		local half = part.Size / 2 + Vector3.one * 1.5
		local inside = false
		for step = 0, CLEAR, 2.5 do
			local spot = part.CFrame:PointToObjectSpace(eye + look * step)
			if math.abs(spot.X) < half.X and math.abs(spot.Y) < half.Y and math.abs(spot.Z) < half.Z then
				inside = true
				break
			end
		end
		local wanted = if inside then 0.8 else 0
		if part.LocalTransparencyModifier ~= wanted then
			part.LocalTransparencyModifier = wanted
		end
	end
end

local function restAt(distance: number): number
	return if distance < NEAR then 1 elseif distance < FAR then 2 else 4
end

local function render(dt: number)
	local now = os.clock()
	frame += 1
	local camera = Workspace.CurrentCamera
	local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	-- Cono que envuelve lo que se ve, hasta las esquinas de la pantalla.
	local tall = math.tan(math.rad(camera.FieldOfView) / 2)
	local corner = tall * math.sqrt(1 + (camera.ViewportSize.X / math.max(camera.ViewportSize.Y, 1)) ^ 2)
	local edgeCos = 1 / math.sqrt(1 + corner * corner)
	local edgeSin = corner * edgeCos
	table.clear(moveParts)
	table.clear(moveFrames)
	for id, view in views do
		if not view.Ready then
			continue
		end
		local alpha = math.min((now - view.At) / (STEP * 1.15), 1.2)
		if now - view.At > 1.5 then
			alpha = 1
		end
		local localPosition = view.From:Lerp(view.To, alpha)
		local turn = (view.ToYaw - view.FromYaw + math.pi) % TAU - math.pi
		local yaw = view.FromYaw + turn * math.min(alpha, 1)
		local base = CFrame.new(localPosition) * A(0, yaw, 0)
		if view.Space ~= Space.World then
			base = frameOf(view.Space) * base
		end
		view.Base = base
		view.Center = base.Position + UP * view.Def.Height * view.Scale
		local span, shape = view.Puppet.Span, view.Puppet.Body
		if #shape == 0 then
			view.Spheres[1].At = view.Center
		end
		if hidden(view) then
			continue
		end
		local toCenter = view.Center - eye
		local distance = toCenter.Magnitude
		if distance > 650 then
			if view.Shown and distance > 1000 then -- un jefe que se quedó atrás
				view.Shown = false
				view.Puppet.Model.Parent = nil
			end
			continue
		end
		local depth = toCenter:Dot(look)
		local aside = (toCenter - look * depth).Magnitude
		local unseen = aside * edgeCos - depth * edgeSin > (span or view.Puppet.Height * 1.4 + 4)
		-- Rodeado de bichos hay que seguir viendo la pelea: los de delante de la cámara se transparentan.
		local wide = view.Def.Radius * view.Scale
		local slack = if view.Faded then 1 else 0
		local close = math.max(6 - depth, 0) * 0.8 -- pegado a la cámara tapa aunque quede a un lado
		local faded = depth > -wide and depth < CLEAR + slack and aside < wide + 1.4 + slack + close
		if span then
			if distance < span + CLEAR then
				peek(view, eye, look)
			end
		elseif faded ~= view.Faded then
			view.Faded = faded
			for _, piece in view.Puppet.Pieces do
				piece.Part.LocalTransparencyModifier = if faded then 0.75 else 0
			end
		end
		local speed = (view.To - view.From).Magnitude / STEP
		if view.Space == Space.Side then
			speed += 24 -- nada para seguir al barco aunque respecto a él apenas se mueva
		end
		view.Speed += (math.min(speed, 60) - view.Speed) * math.min(dt * 8, 1)
		view.Phase += dt * (3 + view.Speed * 0.62 / math.max(view.Scale, 0.6))

		-- Bamboleo de los golpes: un muelle.
		local step = math.min(dt, 1 / 30)
		view.TiltSpeed += (-view.Tilt * 260 - view.TiltSpeed * 11) * step
		view.Tilt += view.TiltSpeed * step

		local skin = view.Skin
		local redraw = false
		if skin then
			local wears = view.Holder:GetAttribute("Look") :: number? or 0
			redraw = wears ~= view.Look -- lo que suelta por ahí hay que recolocarlo aunque él no se vea
			view.Look = wears
		end
		local fine, body = pcall(animate[view.Def.Behavior], view, now - view.PoseAt, view.Phase, now)
		if not fine then
			-- Que un dibujo que falla no deje sin dibujar a los demás
			if not view.Broken then
				view.Broken = true
				warn(`[Bichos] {view.Species}: {body}`)
			end
			continue
		end
		local lean = A(view.Tilt.Y, 0, -view.Tilt.X)
		local whole = base * lean * (body.Rotation + body.Position * view.Scale)
		view.Whole = whole
		for index, ball in shape do
			view.Spheres[index].At = Sculpt.joint(view, ball.Bone, ball.Offset)
		end

		-- Destellos: blanco al recibir golpe, rojo al preparar ataque, parpadeo de mecha.
		local fuse = view.FuseEnd
		if now < view.Flash then
			if not view.Tinted then
				tint(view, rgb(255, 255, 255), if MonsterConfig.Bosses[view.Def.Behavior] then 0.4 else 0.75)
			end
		elseif fuse or view.Pose == Pose.Windup or now < view.Alarm then
			local rate = if fuse then 14 else 9
			local on = math.floor(now * rate) % 2 == 0
			if on ~= view.Tinted then
				tint(view, if on then rgb(255, 60, 60) else nil, 0.45)
			end
		elseif view.Tinted then
			tint(view, nil, 0)
		end
		if (view.Pose == Pose.Charge) ~= view.Lit then
			light(view, not view.Lit)
		end

		local rest = if span then 1 else restAt(distance) -- a los enormes se les notan los tirones hasta de lejos
		if not view.Shown or redraw or (not unseen and (frame + id) % rest == 0) then
			if not view.Shown then
				view.Shown = true
				view.Puppet.Model.Parent = Fx.Folder
			end
			for _, piece in view.Puppet.Pieces do
				local bone = piece.Bone
				local spot = bone.World or whole * bone.Pivot * bone.Pose
				table.insert(moveParts, piece.Part)
				table.insert(moveFrames, spot * piece.Offset)
			end
		end
		if distance < 260 and not unseen then
			wake(view, now)
			if skin and skin.Frame then
				skin.Frame(view, dt, now)
			end
		end
		if view.Bar and now > view.BarUntil then
			view.Bar.Enabled = false
		end
		if not view.Holder.Parent and now - view.At > 1 then
			destroy(id)
		end
	end
	Workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- ¿A quién le doy? -------------------------------------------------------------------------------

export type RayHit = { View: View, Distance: number, Point: Vector3, Crit: boolean }

local function hittable(view: View): boolean
	return view.Ready and not view.Mine and not view.Gone
end

-- ¿Pasa la línea por un punto débil que tenga ahora a la vista?
local function weakHit(view: View, origin: Vector3, direction: Vector3): boolean
	for _, weak in view.Puppet.Weak do
		if weak.Poses == nil or table.find(weak.Poses, view.Pose) then
			local spot = if weak.Bone
				then Sculpt.joint(view, weak.Bone, weak.Offset)
				else view.Base:PointToWorldSpace(weak.Offset)
			local toSpot = spot - origin
			if (toSpot - direction * toSpot:Dot(direction)).Magnitude <= weak.Radius + 0.25 then
				return true
			end
		end
	end
	return false
end

function MonsterView.raycast(origin: Vector3, direction: Vector3, range: number, assist: number): RayHit?
	local best: RayHit?, bestScore = nil, math.huge
	for _, view in views do
		if not hittable(view) then
			continue
		end
		for _, sphere in view.Spheres do
			local offset, radius = sphere.At - origin, sphere.Radius
			local along = offset:Dot(direction)
			if along < -radius or along > range + radius then
				continue
			end
			local miss = (offset - direction * along).Magnitude
			if miss > radius + assist then
				continue
			end
			local depth = if miss < radius then math.sqrt(radius * radius - miss * miss) else 0
			local distance = math.max(along - depth, 0.1)
			if distance > range then
				continue
			end
			-- Los aciertos limpios van antes que los "ayudados".
			local score = distance + (if miss > radius then 500 + miss * 10 else 0)
			if score < bestScore then
				local hit: RayHit =
					{ View = view, Distance = distance, Point = origin + direction * distance, Crit = false }
				best, bestScore = hit, score
			end
		end
	end
	if best then
		best.Crit = weakHit(best.View, origin, direction)
	end
	return best
end

-- Para la ayuda de apuntado: el bicho que pasa más cerca de la línea, si está casi en la mira. Devuelve adónde
-- llevarla: al borde de su centro, y nada si ya está dentro, para que la mira no se quede clavada en él.
function MonsterView.near(origin: Vector3, direction: Vector3, range: number, cone: number): Vector3?
	local best: Vector3?, bestScore = nil, math.huge
	for _, view in views do
		if not hittable(view) then
			continue
		end
		for _, sphere in view.Spheres do
			local offset, radius = sphere.At - origin, sphere.Radius
			local along = offset:Dot(direction)
			if along < 2 or along > range + radius then
				continue
			end
			local side = offset - direction * along
			local miss = side.Magnitude
			local gap = math.max(miss - radius, 0)
			if gap > 0.3 + along * cone then
				continue
			end
			local score = gap / along * 40 + along * 0.02
			if score < bestScore then
				bestScore = score
				local calm = radius * 0.45
				best = if miss > calm then sphere.At - side.Unit * calm else nil
			end
		end
	end
	return best
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function MonsterView.inArc(origin: Vector3, look: Vector3, reach: number, arc: number): { View }
	local found: { View } = {}
	local forward = flat(look)
	forward = if forward.Magnitude > 0.05 then forward.Unit else Vector3.new(0, 0, -1)
	for _, view in views do
		for _, sphere in if hittable(view) then view.Spheres else {} do
			local offset, radius = sphere.At - origin, sphere.Radius
			local distance = flat(offset).Magnitude
			if distance <= reach + radius and math.abs(offset.Y) <= reach * 0.75 + radius then
				local close = distance < radius + 3
				local angle =
					math.deg(math.acos(math.clamp(forward:Dot(flat(offset) / math.max(distance, 0.01)), -1, 1)))
				if close or angle <= arc / 2 + math.deg(math.asin(math.min(radius / distance, 1))) then
					table.insert(found, view)
					break
				end
			end
		end
	end
	return found
end

-- Todos los que atraviesa una línea recta, del más cercano al más lejano.
function MonsterView.inLine(origin: Vector3, direction: Vector3, range: number, width: number): { View }
	type Found = { View: View, Along: number }
	local found: { Found } = {}
	for _, view in views do
		for _, sphere in if hittable(view) then view.Spheres else {} do
			local offset, radius = sphere.At - origin, sphere.Radius
			local along = offset:Dot(direction)
			if along > -radius and along < range + radius then
				if (offset - direction * along).Magnitude <= radius + width then
					table.insert(found, { View = view, Along = along })
					break
				end
			end
		end
	end
	table.sort(found, function(a: Found, b: Found)
		return a.Along < b.Along
	end)
	local list: { View } = {}
	for index, entry in found do
		list[index] = entry.View
	end
	return list
end

function MonsterView.inRadius(position: Vector3, radius: number): { View }
	local found: { View } = {}
	for _, view in views do
		for _, sphere in if hittable(view) then view.Spheres else {} do
			if (sphere.At - position).Magnitude <= radius + sphere.Radius then
				table.insert(found, view)
				break
			end
		end
	end
	return found
end

-- Reacción inmediata al golpe propio (el servidor confirma el daño un instante después).
function MonsterView.react(view: View, direction: Vector3, force: number)
	local now = os.clock()
	-- A un jefe le disparan todos sin parar: si cada bala lo encendiera, no se le vería nunca el color.
	if not MonsterConfig.Bosses[view.Def.Behavior] or now > view.Flash + 0.14 then
		view.Flash = now + 0.07
		view.Tinted = false
	end
	view.LastHit = direction
	if view.Puppet.Span then
		return -- a uno enorme una bala no lo tambalea
	end
	local side = view.Base:VectorToObjectSpace(direction)
	local push = force / math.max(view.Def.Weight, 0.5)
	view.TiltSpeed += Vector2.new(side.X, side.Z) * math.clamp(push * 0.35, 1.5, 11)
end

-- Avisos del servidor ----------------------------------------------------------------------------

local VOICES: { [string]: string } = {
	cangrejo = "Cangrejo",
	planta = "Planta",
	coquero = "Mono",
	arana = "Cangrejo",
	aranita = "Cangrejo",
	viuda = "Rey",
	reycangrejo = "Rey",
	piojito = "Piojito",
}
-- Las arañas usan voces de otros, más agudas.
local PITCH: { [string]: number } = { arana = 1.5, aranita = 1.9, viuda = 1.4 }
for species, skin in Bosses.Skins do
	VOICES[species], PITCH[species] = skin.Voice, skin.Pitch or 1
end
local POPS = { "¡POP!", "¡PUM!", "¡ZAS!", "¡PLOP!", "¡PAF!", "¡CRACK!" }

local on: { [string]: (...any) -> () } = {}

-- guarded = lo paró el casco: suena a metal y saltan chispas, para que se note que ahí no es.
local nextClang = 0
function on.Hit(id: number, amount: number, crit: boolean, userId: number, kind: string, guarded: boolean?)
	local view = views[id]
	if not view then
		return
	end
	local mine = userId == localPlayer.UserId
	if guarded and mine and os.clock() > nextClang then
		nextClang = os.clock() + 0.16
		local front = view.Base:PointToWorldSpace(Vector3.new(0, view.Def.Height, -view.Def.Radius) * view.Scale)
		Fx.emit("Spark", front, 4)
		Audio.play("Inmune", front, 0.45, 1.3)
	end
	if not mine and kind ~= "Burn" then
		MonsterView.react(view, view.LastHit, 10)
	elseif kind == "Slam" or kind == "Blast" or kind == "Chain" then
		MonsterView.react(view, UP, 24)
	end
	showBar(view)
	if mine then
		local spot = view.Center + UP * view.Def.Radius * view.Scale
		if view.Puppet.Span then
			-- De los enormes, en la parte que quede más cerca
			local eye = Workspace.CurrentCamera.CFrame.Position
			local near = math.huge
			for _, sphere in view.Spheres do
				local offset = eye - sphere.At
				if offset.Magnitude < near then
					near = offset.Magnitude
					spot = sphere.At + offset.Unit * math.min(sphere.Radius, near * 0.6)
				end
			end
		end
		CombatText.damage(id, spot, amount, crit)
	end
end

function on.Immune(id: number)
	local view = views[id]
	if view then
		CombatText.show(view.Center + UP * 4, "¡INMUNE!", Kit.Colors.Muted, 24)
		Audio.play("Inmune", view.Center)
	end
end

function on.Alert(id: number)
	local view = views[id]
	if view and view.Def.Behavior ~= "Dummy" then
		CombatText.show(view.Base.Position + UP * view.Puppet.Height, "!", Kit.Colors.Yellow, 46, 0.7)
		local voice = VOICES[view.Species]
		if voice then
			Audio.play(voice, view.Center, 0.7, PITCH[view.Species])
		end
	end
end

-- El sitio de cada bicho viaja aparte, 15 veces por segundo, y llega un pelín después que sus avisos. Si un jefe acaba de
-- cambiar de sitio, el texto saldría donde estaba antes.
local function soon(view: View, show: () -> ())
	if not view.Skin then
		show()
		return
	end
	task.delay(0.12, function()
		if views[view.Id] == view then
			show()
		end
	end)
end

function on.Windup(id: number, duration: number)
	local view = views[id]
	if view then
		if view.Skin then
			view.Alarm = os.clock() + duration
		end
		soon(view, function()
			CombatText.show(view.Base.Position + UP * view.Puppet.Height, "!", Kit.Colors.Red, 40, 0.45)
		end)
	end
end

function on.Strike(id: number)
	local view = views[id]
	if not view then
		return
	end
	local voice = VOICES[view.Species]
	if voice then
		Audio.play(voice, view.Center, 1, 1.15 * (PITCH[view.Species] or 1))
	elseif view.Def.Behavior == "Boarder" and not view.OnBoat then
		Fx.splash(view.Base.Position, 0.9)
	else
		Audio.play("Tajo", view.Center, 0.6, 1.3)
	end
end

-- Los jefes con guion no salen volando: les revienta todo por dentro y al final estallan. Lo que tengan clavado en el mundo
-- (las casas de El Inquilino, los mástiles de La Manta) se queda donde está hasta entonces.
local FAREWELL = 1.6
local function farewell(view: View, pop: (Vector3) -> ())
	local puppet, base, center = view.Puppet, view.Base, view.Center
	local radius = view.Def.Radius * view.Scale
	local age, beat, blink = 0, 0, false
	Audio.play(VOICES[view.Species] or "Rey", center, 1.2, 0.8 * (PITCH[view.Species] or 1))
	Fx.run(function(dt)
		age += dt
		beat -= dt
		local t = age / FAREWELL
		if t >= 1 then
			Fx.explosion(center, radius * 2.2, "Fire")
			Fx.ring(base.Position + UP * 2, 6, 80, rgb(255, 214, 120), 0.9, 4)
			pop(center)
			puppet.Model:Destroy()
			return true
		end
		if beat <= 0 then
			beat = 0.24 - 0.16 * t
			blink = not blink
			tint(view, if blink then rgb(255, 255, 255) else rgb(255, 90, 60), 0.35 + 0.4 * t)
			local angle, tilt = math.random() * TAU, math.random() * 2 - 1
			local spot = center + Vector3.new(math.cos(angle), tilt, math.sin(angle)) * radius * 0.8
			Fx.sphere(spot, 0.6, 3 + 4 * t, rgb(255, 236, 170), 0.24, 0.1)
			Fx.emit("Spark", spot, 8, nil, 1.6)
			Audio.play("Pop", spot, 0.7, 0.7 + t * 0.7)
			CameraController.shakeFrom(center, 0.16 + 0.2 * t, 140)
		end
		local shake = 0.15 + 0.6 * t
		local whole = base
			* CFrame.new((math.random() - 0.5) * shake, t * 1.6, (math.random() - 0.5) * shake)
			* A((math.random() - 0.5) * 0.08 * t, 0, (math.random() - 0.5) * 0.08 * t)
		for _, piece in puppet.Pieces do
			local bone = piece.Bone
			if not bone.World then
				piece.Part.CFrame = whole * bone.Pivot * bone.Pose * piece.Offset
			end
		end
		return nil
	end)
end

function on.Die(id: number, center: Vector3, species: string, tier: number)
	local view = views[id]
	local def = MonsterConfig.Species[species]
	local variant = def.Variants[math.clamp(tier, 1, #def.Variants)]
	local scale = if view then view.Scale else variant.Scale
	local function pop(position: Vector3)
		Fx.bits(position, math.ceil(12 + scale * 4), {
			Colors = { variant.Body, variant.Accent, variant.Body },
			Speed = 24 + scale * 5,
			Up = 34,
			Size = 0.85 * scale,
			Life = 0.95,
		})
		Fx.emit("Smoke", position, 9, nil, scale)
		Fx.emit("Star", position, 7, nil, scale)
		Audio.play("Pop", position, 1, 1.15 - scale * 0.1)
		if MonsterConfig.Bosses[def.Behavior] then
			for index = 1, 5 do
				task.delay(
					index * 0.22,
					Fx.confetti,
					position + Vector3.new(math.random(-9, 9), 3, math.random(-9, 9)),
					30
				)
			end
			Audio.play("Fiesta", position)
			CameraController.shake(0.9)
		end
	end
	if math.random() < 0.55 then
		CombatText.show(center + UP * 3, POPS[math.random(#POPS)], Fx.Festive[math.random(#Fx.Festive)], 38, 0.9)
	end
	for _, listener in MonsterView.Killed do
		task.spawn(listener, species, center)
	end
	if not view then
		pop(center)
		return
	end
	views[id] = nil
	if view.Skin and view.Skin.Farewell then
		view.Skin.Farewell(view)
		return
	elseif view.Skin and MonsterConfig.Bosses[def.Behavior] then
		farewell(view, pop)
		return
	end
	-- Sale volando un momento y revienta.
	local puppet = view.Puppet
	tint(view, rgb(255, 255, 255), 0.6)
	if view.Bar then
		view.Bar.Enabled = false
	end
	local away = if view.LastHit.Magnitude > 0.05 then flat(view.LastHit) else Vector3.zero
	local velocity = away * 46 + UP * 40
	local start = view.Base
	local lift = UP * view.Def.Height * scale
	local offset, age = Vector3.zero, 0
	local spin = CFrame.identity
	Fx.run(function(dt)
		age += dt
		velocity -= UP * 80 * dt
		offset += velocity * dt
		spin *= A(-13 * dt, 5 * dt, 0)
		if age > 0.27 then
			pop(start.Position + lift + offset)
			puppet.Model:Destroy()
			return true
		end
		local whole = (start.Rotation * spin) + start.Position + lift + offset
		for _, piece in puppet.Pieces do
			piece.Part.CFrame = whole * CFrame.new(-lift) * piece.Bone.Pivot * piece.Bone.Pose * piece.Offset
		end
		return nil
	end)
end

-- Proyectiles de bichos
type Shot = {
	Part: Part,
	Position: Vector3,
	Velocity: Vector3,
	Born: number,
	Dies: number,
	Trail: number,
	Spin: Vector3?,
	Smoke: boolean,
}
local shots: { [number]: Shot } = {}

-- Los disparos de los jefes. Spin = vueltas que da por el camino.
type ShotLook = {
	Shape: Enum.PartType,
	Size: Vector3,
	Color: Color3,
	Material: Enum.Material,
	Spin: Vector3?,
	Smoke: boolean?, -- deja humo en vez de chispas
	Sound: string,
	Pitch: number,
}
local Ball, Block = Enum.PartType.Ball, Enum.PartType.Block
local SHOTS: { [string]: ShotLook } = {
	Plank = {
		Shape = Block,
		Size = Vector3.new(1, 0.5, 4.4),
		Color = rgb(124, 88, 58),
		Material = Enum.Material.WoodPlanks,
		Spin = Vector3.new(0, 0, 9),
		Smoke = true,
		Sound = "Tajo",
		Pitch = 0.8,
	},
	Ball = {
		Shape = Ball,
		Size = Vector3.one * 2.4,
		Color = rgb(52, 52, 58),
		Material = Enum.Material.Metal,
		Smoke = true,
		Sound = "Pop",
		Pitch = 0.7,
	},
	Card = {
		Shape = Block,
		Size = Vector3.new(1.9, 0.22, 2.7),
		Color = rgb(232, 224, 204),
		Material = Enum.Material.SmoothPlastic,
		Spin = Vector3.new(0, 16, 0),
		Sound = "Cartas",
		Pitch = 1.2,
	},
	Lantern = {
		Shape = Ball,
		Size = Vector3.one * 2.8,
		Color = rgb(112, 164, 62),
		Material = Enum.Material.Neon,
		Sound = "Pop",
		Pitch = 0.8,
	},
	Needle = {
		Shape = Block,
		Size = Vector3.new(0.34, 0.34, 4.2),
		Color = rgb(216, 206, 176),
		Material = Enum.Material.Metal,
		Sound = "Tajo",
		Pitch = 1.9,
	},
	Light = {
		Shape = Ball,
		Size = Vector3.one * 2.4,
		Color = rgb(158, 122, 72),
		Material = Enum.Material.Neon,
		Sound = "Magia",
		Pitch = 1.6,
	},
	Ember = {
		Shape = Ball,
		Size = Vector3.one * 2,
		Color = rgb(196, 78, 24),
		Material = Enum.Material.Neon,
		Sound = "Llamarada",
		Pitch = 1.5,
	},
}
-- Un abanico de cartas son ocho disparos a la vez: con uno que suene, basta.
local lastShot: { [string]: number } = {}

function on.Shot(id: number, from: Vector3, velocity: Vector3, burn: boolean, kind: string?, life: number?)
	local now = os.clock()
	local look = if kind then SHOTS[kind] else nil
	local color = if look then look.Color elseif burn then rgb(206, 88, 26) else rgb(116, 156, 44)
	local part =
		Fx.take(if look then look.Shape else Ball, color, if look then look.Material else Enum.Material.Neon, 0)
	part.Size = if look then look.Size else Vector3.one * 2
	shots[id] = {
		Part = part,
		Position = from,
		Velocity = velocity,
		Born = now,
		Dies = now + (life or 2.6) + 0.4,
		Trail = 0,
		Spin = if look then look.Spin else nil,
		Smoke = look ~= nil and look.Smoke == true,
	}
	Fx.emit("Spark", from, 5, color)
	local sound = if look then look.Sound else "Pop"
	if now - (lastShot[sound] or 0) > 0.03 then
		lastShot[sound] = now
		Audio.play(sound, from, 0.5, if look then look.Pitch else 1.5)
	end
end

local function endShot(id: number, position: Vector3?)
	local shot = shots[id]
	if shot then
		shots[id] = nil
		local color = shot.Part.Color
		Fx.give(shot.Part)
		if position then
			Fx.bits(position, 5, {
				Colors = { color },
				Speed = 14,
				Up = 12,
				Size = 0.5,
				Life = 0.4,
				Shape = Enum.PartType.Ball,
				Glow = true,
			})
		end
	end
end

function on.ShotEnd(id: number, position: Vector3)
	endShot(id, position)
end

on.Lob = Thrown.play

function on.Boom(center: Vector3, radius: number, style: string)
	Fx.explosion(center, radius, style)
end

function on.Splash(position: Vector3, size: number)
	Fx.splash(position, size)
end

function on.Fuse(id: number, duration: number, radius: number)
	local view = views[id]
	if view then
		view.FuseEnd = os.clock() + duration
		local position = if view.OnBoat then view.To else view.Base.Position
		Fx.warnCircle(position, radius, duration, view.OnBoat)
		Audio.play("Chispazo", view.Center)
	end
end

function on.Roar(id: number)
	local view = views[id]
	if view then
		soon(view, function()
			Audio.play(VOICES[view.Species] or "Geiser", view.Center, 1, PITCH[view.Species])
			CameraController.shakeFrom(view.Center, 0.7, 160)
			Fx.ring(view.Base.Position + UP * 2, 4, 40, rgb(255, 230, 150), 0.8, 3)
		end)
	end
end

function on.Cone(_id: number, position: Vector3, direction: Vector3, length: number, duration: number)
	Fx.warnCone(position, direction, length, duration)
end

function on.Line(
	_id: number,
	position: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	duration: number,
	onBoat: boolean?
)
	Fx.warnLine(position, direction, length, width, duration, onBoat)
end

function on.Circle(position: Vector3, radius: number, duration: number, onBoat: boolean?)
	Fx.warnCircle(position, radius, duration, onBoat)
end

-- Se pinchó con las púas de la borda.
function on.Spiked(id: number)
	local view = views[id]
	if view then
		Fx.emit("Spark", view.Center, 12)
		Audio.play("Inmune", view.Center, 0.8, 1.2)
		MonsterView.react(view, UP, 24)
	end
end

-- Burbujas donde va a asomarse alguien.
function on.Bubbles(position: Vector3, duration: number)
	Audio.play("Chapuzon", position, 0.5, 1.5)
	local age, beat = 0, 0
	Fx.run(function(dt)
		age += dt
		beat += dt
		if beat > 0.07 then
			beat = 0
			local angle = math.random() * TAU
			local reach = math.random() * 6
			Fx.emit("Foam", position + Vector3.new(math.cos(angle) * reach, 1, math.sin(angle) * reach), 2, nil, 1.6)
		end
		return if age > duration then true else nil
	end)
end

function on.Jet(_id: number, from: Vector3, direction: Vector3, length: number, width: number, duration: number)
	Fx.jet(from, direction, length, width, duration)
	Audio.play("Geiser", from, 1.3, 0.8)
	CameraController.shakeFrom(from, 0.5, 130)
end

function on.Laser(from: Vector3, to: Vector3, width: number, duration: number)
	Fx.laser(from, to, width, duration)
	Audio.play("TajoRelampago", from, 1.6, 0.6)
	Audio.play("Chispazo", from, 1.6, 0.7)
	CameraController.shakeFrom(from, 0.45, 130)
end

-- Se queda cansado y enseña el punto débil: es el momento de pegarle.
function on.Exposed(id: number)
	local view = views[id]
	if view then
		local text = if view.Skin then view.Skin.Exposed or "¡Ahora!" else "¡A la barriga!"
		soon(view, function()
			CombatText.banner(view.Base.Position + UP * view.Puppet.Height, text, Kit.Colors.Yellow, 44, 1.5)
			Audio.play("Objetivo", nil, 0.5, 1.3)
		end)
	end
end

-- Lo que dice un jefe, en un bocadillo sobre su cabeza.
function on.Say(id: number, text: string)
	local view = views[id]
	if view then
		local spot, stays = view.Base.Position + UP * (view.Puppet.Height + 1.5), false
		Bubble.say(function()
			if views[id] ~= view then
				return nil
			end
			-- Si se esfuma, el bocadillo se queda donde lo dijo: que no señale dónde vuelve a salir
			stays = stays or view.Gone
			if not stays then
				spot = view.Base.Position + UP * (view.Puppet.Height + 1.5)
			end
			return spot
		end, text)
	end
end

-- Un efecto que solo entiende ese jefe (View/Bosses).
function on.Own(id: number, name: string, ...: any)
	local view = views[id]
	local own = if view and view.Skin then view.Skin.Own else nil
	local play = own and own[name]
	if view and play then
		play(view, ...)
	end
end

-- Onda que se salta. style = de qué es (sin él, el golpe de siempre). quiet = sin golpe en el centro.
type RingLook = { Color: Color3, Sound: string, Volume: number, Pitch: number, Shake: number }
local RINGS: { [string]: RingLook } = {
	Bell = { Color = rgb(226, 182, 96), Sound = "Campana", Volume = 1, Pitch = 1.5, Shake = 0.35 },
	Echo = { Color = rgb(150, 190, 196), Sound = "Campana", Volume = 0.5, Pitch = 2.1, Shake = 0.1 },
	Fire = { Color = rgb(236, 116, 42), Sound = "Explosion", Volume = 0.8, Pitch = 0.8, Shake = 0.6 },
	Bolt = { Color = rgb(120, 190, 240), Sound = "Chispazo", Volume = 1.4, Pitch = 0.7, Shake = 0.4 },
	Water = { Color = rgb(206, 234, 240), Sound = "Ola", Volume = 1, Pitch = 1.2, Shake = 0.3 },
	Light = { Color = rgb(255, 214, 120), Sound = "Destello", Volume = 1, Pitch = 1, Shake = 0.3 },
}
function on.Ring(position: Vector3, radius: number, duration: number, from: number?, style: string?, quiet: boolean?)
	local look = if style then RINGS[style] else nil
	if look then
		Fx.shockwave(position, from or 14, radius, duration, look.Color)
		Audio.play(look.Sound, position, look.Volume, look.Pitch)
		CameraController.shakeFrom(position, look.Shake, 160)
		return
	end
	if not quiet then
		Fx.explosion(position + UP, 14, "Slam")
		CameraController.shakeFrom(position, 0.8, 180)
		Audio.play("Anclazo", position)
	end
	Fx.shockwave(position, from or 14, radius, duration, rgb(255, 210, 120))
end

function on.Quake(position: Vector3, strength: number)
	CameraController.shakeFrom(position, strength, 160)
	Fx.emit("Dust", position, 12, nil, 2)
	Audio.play("Anclazo", position, 0.8)
end

local TONES = { Good = Kit.Colors.Yellow, Bad = Kit.Colors.Red, Note = Kit.Colors.Green }
function BossFx.write(position: Vector3, text: string, tone: string, size: number, life: number)
	CombatText.banner(position, text, TONES[tone], size, life)
end

for name, play in BossFx.On do
	on[name] = play
end

function MonsterView.start()
	local state = ReplicatedStorage:WaitForChild("State")
	local folder = state:WaitForChild("Monsters")
	folder.ChildAdded:Connect(create)
	folder.ChildRemoved:Connect(function(holder)
		local id = tonumber(holder.Name)
		if id then
			pending[id] = nil
			destroy(id)
		end
	end)
	for _, holder in folder:GetChildren() do
		create(holder)
	end
	Net.unreliable("MonsterPoses").OnClientEvent:Connect(onPoses)
	Net.event("MonsterEvent").OnClientEvent:Connect(function(kind: string, ...)
		local handler = on[kind]
		if handler then
			handler(...)
		end
	end)

	-- Antes que las armas: así apuntas a lo que ves.
	RunService:BindToRenderStep("Bichos", Enum.RenderPriority.Camera.Value + 5, function(dt)
		render(dt)
		local now = os.clock()
		for id, shot in shots do
			shot.Position += shot.Velocity * dt
			local spin = shot.Spin
			local age = now - shot.Born
			shot.Part.CFrame = CFrame.lookAlong(shot.Position, shot.Velocity)
				* (if spin then A(spin.X * age, spin.Y * age, spin.Z * age) else CFrame.identity)
			if now > shot.Trail then
				shot.Trail = now + (if shot.Smoke then 0.12 else 0.05)
				if shot.Smoke then
					Fx.emit("Dust", shot.Position, 1)
				else
					Fx.emit("Spark", shot.Position, 1, shot.Part.Color)
				end
			end
			if now > shot.Dies then
				endShot(id)
			end
		end
	end)
end

return MonsterView
