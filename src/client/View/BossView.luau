--!strict
-- Las escenas del Tragamares: se traga la luz, se hunde, y al final queda panza arriba, sale quien lo manejaba y salta de
-- alegría. El servidor dice qué toca (atributos Boss* en State, ver server/Services/Boss); aquí se calcula cómo se ve.
-- Su dibujo está en View/Beast, y la batalla, en View/Bosses/Tragamares.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Pose = require(ReplicatedStorage.Shared.Config.PoseConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Beast = require(script.Parent.Beast)
local BossFx = require(script.Parent.BossFx)
local Bosses = require(script.Parent.Bosses)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local MonsterModels = require(script.Parent.MonsterModels)
local Sculpt = require(script.Parent.Sculpt)

type View = Sculpt.View

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local A = CFrame.Angles
local v3 = Vector3.new
local TAU = math.pi * 2
-- De la boca (lo que sigue la trayectoria) al centro del cuerpo.
local BODY_FROM_MOUTH = CFrame.new(0, 9, 40)
local SCENE = BossConfig.tragamares.Scene
local LIGHT = rgb(236, 206, 132)

local BossView = {}

local lamp: PointLight? = nil
local parts: { BasePart }, frames: { CFrame } = {}, {}
local turnTaken = 0 -- a quién le toca moverse: cuenta cuadros

-- Un dibujo suelto, que no es ningún bicho de la pelea.
local function stage(puppet: Sculpt.Puppet, species: string, scale: number): View
	local def = MonsterConfig.Species[species]
	return {
		Id = 0,
		Holder = Instance.new("Configuration"),
		Species = species,
		Def = def,
		Tier = #def.Variants,
		Scale = scale,
		Puppet = puppet,
		Look = 0,
		Speed = 0,
		Pose = Pose.Idle,
		Base = CFrame.identity,
		Whole = CFrame.identity,
		From = Vector3.zero,
		To = Vector3.zero,
		OnBoat = false,
	} :: any
end

local function build(): View
	local kit = Sculpt.kit(1)
	Beast.build(kit)
	return stage(kit.Puppet, "tragamares", 1)
end

local function place(view: View, root: CFrame)
	view.Whole = root
	for _, piece in view.Puppet.Pieces do
		local bone = piece.Bone
		table.insert(parts, piece.Part)
		table.insert(frames, (bone.World or root * bone.Pivot * bone.Pose) * piece.Offset)
	end
end

-- Estado ------------------------------------------------------------------------------------------

local mode = "Hidden"
local lastY = 0
local glowing = false
local dripAt = 0
local suckAt = 0

local function surface(position: Vector3): Vector3
	return v3(position.X, 0.4, position.Z)
end

local function bigSplash(position: Vector3, size: number)
	Fx.splash(position, size)
	Fx.ring(surface(position), 8, 95, rgb(235, 252, 255), 1.4, 6)
	CameraController.shakeFrom(position, 0.9, 520)
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function elapsed(state: Instance): number
	local began = state:GetAttribute("BossAt") :: number? or 0
	return Workspace:GetServerTimeNow() - began
end

local function leap(beast: View, state: Instance, now: number): boolean
	local from, to = state:GetAttribute("BossFrom"), state:GetAttribute("BossTo")
	local apex = state:GetAttribute("BossApex") :: number? or 100
	local duration = state:GetAttribute("BossTime") :: number? or 5
	local friend = state:GetAttribute("BossFriend") == true
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return false
	end
	local t = elapsed(state) / duration
	if t < 0 or t > 1.12 then
		return false
	end
	local function arc(alpha: number): Vector3
		return from:Lerp(to, alpha) + UP * apex * 4 * alpha * (1 - alpha)
	end
	local mouth = arc(t)
	local heading = (arc(t + 0.01) - arc(t - 0.01)).Unit
	-- Abre la bocota al subir y la cierra justo en lo más alto: ¡glup! Si ya es amigo, va sonriendo y dando la voltereta.
	local open = math.clamp((t - 0.16) / 0.2, 0, 1) * (1 - math.clamp((t - 0.49) / 0.05, 0, 1))
	local roll = if friend then smooth((t - 0.2) / 0.6) * TAU else math.sin(t * math.pi) * 0.22
	Beast.limbs(
		beast,
		A(if friend then -0.3 else -0.75 * open - 0.05, 0, 0),
		A(math.sin(now * 4.5) * 0.28, 0, 0),
		A(math.sin(now * 4.5 - 0.9) * 0.42, 0, 0),
		math.sin(now * 5) * 0.4
	)
	place(
		beast,
		CFrame.lookAlong(mouth, heading) * BODY_FROM_MOUTH * CFrame.new(0, -9, 0) * A(0, 0, roll) * CFrame.new(0, 9, 0)
	)

	if (lastY < 0) ~= (mouth.Y < 0) then
		bigSplash(mouth, if mouth.Y < 0 then 6 else 5)
		if mouth.Y > 0 then
			Audio.play(if friend then "Ballena" else "TragamaresRugido", mouth)
			if friend then
				Beast.geyser(mouth, 26, 44)
			end
		end
	end
	lastY = mouth.Y
	if mouth.Y > 0 and now > dripAt then
		dripAt = now + 0.05
		local spot = mouth - heading * math.random(0, 80) + v3(math.random(-18, 18), -10, math.random(-18, 18))
		Fx.emit("Foam", spot, 2, if glowing then rgb(255, 240, 180) else nil, 4)
		if friend and math.random() < 0.3 then
			Fx.emit("Heart", spot + UP * 14, 1, nil, 4)
		end
	end
	return true
end

-- La despedida: se asoma con la panza brillando, levanta la cola y se va derecho al fondo.
local function sink(beast: View, state: Instance, now: number): boolean
	local where = state:GetAttribute("BossTo")
	local duration = state:GetAttribute("BossTime") :: number? or 7
	if typeof(where) ~= "Vector3" then
		return false
	end
	local t = elapsed(state) / duration
	if t < 0 or t > 1 then
		return false
	end
	local rise, tip = smooth(t / 0.2), smooth((t - 0.25) / 0.25)
	local dive = math.clamp((t - 0.44) / 0.56, 0, 1)
	local pitch = 0.32 * rise * (1 - tip) - 1.45 * tip
	local y = -36 + 38 * rise - 26 * tip - 140 * dive ^ 1.7
	local beat = now * 3.4
	Beast.limbs(
		beast,
		A(-0.28 * rise * (1 - tip) - 0.05, 0, 0),
		A(math.sin(beat) * 0.24, 0, 0),
		A(math.sin(beat - 0.9) * 0.45, 0, 0),
		math.sin(now * 3) * 0.35
	)
	-- De perfil a la isla: se ve bien la panza encendida.
	local frame = CFrame.lookAlong(v3(where.X, y, where.Z), v3(-0.35, 0, -1).Unit)
		* A(pitch, 0, math.sin(now * 1.3) * 0.07)
	place(beast, frame)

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
			local spot = surface(where) + v3(math.cos(angle), 0, math.sin(angle)) * radius
			Fx.emit("Foam", spot, 2, if glowing then rgb(255, 244, 200) else nil, 4)
		end
	end
	if now > suckAt then
		suckAt = now + 0.7
		Fx.ring(surface(where), 78, 14, rgb(170, 196, 206), 1.1, 4)
	end
	return true
end

-- Panza arriba ---------------------------------------------------------------------------------------

local COUGHS = { 2.3, 3.1, 3.8, SCENE.Cough }
local BELLY = v3(0, -21, -2) -- boca arriba, lo más alto que tiene
local JUMP, FLIGHT = 0.85, 1.7 -- de la boca a la panza, y de la panza a la isla
local FILM = SCENE.Cough - 1.4 -- desde cuándo se ve en primer plano

local heading = Vector3.xAxis -- hacia dónde queda su morro: de lado, para que se vea entero desde el barco
local coughed = 0
local rose = false
local filmed = false
local queen: View? = nil
local queenPose, queenAt = 0, 0

local function dismiss()
	if queen then
		queen.Puppet.Model:Destroy()
		queen = nil
	end
end

-- Quien lo manejaba, con la luz a cuestas.
local function monarch(): View
	local def = MonsterConfig.Species.piojeza
	local scale = def.Variants[#def.Variants].Scale
	return stage(MonsterModels.create("piojeza", #def.Variants, scale), "piojeza", scale)
end

local function summon(): View
	local found = queen
	if found then
		return found
	end
	local created = monarch()
	created.Shown = true
	created.Puppet.Model.Parent = Make.Folder
	queen = created
	return created
end

local function act(view: View, pose: number, base: CFrame, now: number)
	if pose ~= queenPose then
		queenPose, queenAt = pose, now
	end
	view.Pose, view.Base = pose, base
	view.Speed = if pose == Pose.Flee then 60 else 0
	local body = Bosses.Animate[view.Def.Behavior](view, now - queenAt, now * 3, now)
	place(view, base * (body.Rotation + body.Position * view.Scale))
end

-- La cámara se va al otro lado de la panza: primero de lejos, para ver la tos, y luego casi encima de ella.
local function film(root: CFrame, facing: Vector3)
	filmed = true
	local stand = root:PointToWorldSpace(BELLY)
	local along = v3(root.LookVector.X, 0, root.LookVector.Z).Unit
	CameraController.stage(function(age)
		if mode ~= "Beaten" then
			return nil
		end
		local near = smooth((age - 2) / 0.9)
		local far = 96 - 62 * near
		local eye = stand + facing * far + along * (26 - 14 * near) + UP * (24 - 15 * near)
		return CFrame.lookAt(eye, stand + along * 20 * (1 - near) + UP * (4 + 5 * near))
	end, SCENE.Flee - FILM - 0.1, 50)
end

local function float(beast: View, spot: Vector3, t: number, now: number): CFrame
	-- Cada tos le sacude de punta a punta
	local jolt = 0
	for index, clock in COUGHS do
		local since = t - clock
		if since >= 0 and since < 0.6 then
			jolt = math.max(jolt, math.min(since / 0.09, 1) * (1 - math.clamp((since - 0.12) / 0.45, 0, 1)))
			if index > coughed then
				coughed = index
				local last = index == #COUGHS
				local mouth = beast.Whole:PointToWorldSpace(v3(0, -4, -48))
				Fx.emit("Foam", mouth, if last then 40 else 18, nil, 5)
				Fx.emit("Smoke", mouth, 8, nil, 4)
				Audio.play("Geiser", mouth, 1, if last then 0.7 else 1.1)
				Audio.play("Pop", mouth, 1.6, if last then 0.4 else 0.6)
				BossFx.write(
					mouth + UP * 14,
					if last then "¡¡PTUÉ!!" else "¡COF!",
					"Note",
					if last then 72 else 46,
					0.9
				)
				CameraController.shakeFrom(mouth, if last then 0.7 else 0.3, 320)
			end
		end
	end
	local rise = smooth(t / 1.7)
	if t > 0.5 and not rose then
		rose = true
		bigSplash(spot, 5)
		Audio.play("Ballena", spot, 1, 0.8)
	end
	local y = -46 + 41 * rise + math.sin(now * 1.1) * 1.1 + jolt * 2
	local root = CFrame.lookAlong(v3(spot.X, y, spot.Z), heading)
		* A(jolt * 0.08, 0, math.pi + math.sin(now * 0.8) * 0.05)
	Beast.limbs(
		beast,
		A(-0.3 - jolt * 0.62 - math.sin(now * 1.1) * 0.03, 0, 0),
		A(0.12 + math.sin(now * 1.2) * 0.05 + jolt * 0.2, 0, 0),
		A(0.2 + math.sin(now * 1.2 - 0.8) * 0.08, 0, 0),
		0.55 + math.sin(now * 1.3) * 0.12
	)
	place(beast, root)
	if now > dripAt then
		dripAt = now + 0.4
		local angle = math.random() * TAU
		Fx.emit("Foam", surface(spot) + v3(math.cos(angle) * 34, 0, math.sin(angle) * 34), 2, nil, 4)
	end
	return root
end

local function beaten(beast: View, state: Instance, now: number): boolean
	local spot, escape = state:GetAttribute("BossTo"), state:GetAttribute("BossFrom")
	if typeof(spot) ~= "Vector3" or typeof(escape) ~= "Vector3" then
		return false
	end
	local t = elapsed(state)
	if t < 0 then
		return false
	end
	local root = float(beast, spot, t, now)
	local stand = root:PointToWorldSpace(BELLY)
	local _, hull = SimWorld.getBoat()
	local watch = if hull then hull.Position - stand else -root.LookVector
	watch = v3(watch.X, 0, watch.Z)
	local facing = if watch.Magnitude > 1 then watch.Unit else Vector3.zAxis
	if t > FILM and t < SCENE.Cough and not filmed then
		film(root, facing)
	end
	if t < SCENE.Cough or t > SCENE.Flee + FLIGHT then
		if queen and t > SCENE.Flee then
			-- Un destello en lo alto: ahí ha ido a parar
			Fx.sphere(escape, 4, 30, LIGHT, 0.7, 0.1)
			Fx.ring(escape, 4, 70, LIGHT, 1, 5)
			Fx.emit("Star", escape, 24, nil, 6)
		end
		dismiss()
		return true
	end

	local view = summon()
	local since = t - SCENE.Cough
	if since < JUMP then
		-- Sale disparada de la boca, dando vueltas, y cae de pie en la panza
		local k = since / JUMP
		local from = root:PointToWorldSpace(v3(0, -5, -46))
		local center = CFrame.lookAlong(from:Lerp(stand, k) + UP * math.sin(k * math.pi) * 26, facing)
		act(view, Pose.Air, center, now)
		Fx.emit("Spark", center.Position, 2, LIGHT, 2)
	elseif t < SCENE.Flee then
		local base = CFrame.lookAlong(stand, facing)
		if queenPose == Pose.Air then
			Fx.emit("Star", stand, 14, nil, 3)
			Fx.ring(stand, 1, 16, LIGHT, 0.5, 3)
			Audio.play("Piojeza", stand)
			CameraController.shakeFrom(stand, 0.3, 260)
		end
		act(
			view,
			if since < 4.4 then Pose.Roar elseif t < SCENE.Flee - 0.45 then Pose.Laugh else Pose.Windup,
			base,
			now
		)
	else
		-- Y de un salto, a la isla
		local k = (t - SCENE.Flee) / FLIGHT
		if queenPose ~= Pose.Flee then
			Audio.play("Piojeza", stand, 1, 1.2)
			Audio.play("Latigazo", stand, 1.4, 1.4)
			Fx.ring(stand, 2, 30, LIGHT, 0.5, 4)
			Fx.splash(stand, 1.6)
		end
		local function path(alpha: number): Vector3
			return stand:Lerp(escape, alpha) + UP * math.sin(alpha * math.pi) * 90
		end
		local here = path(k)
		local way = path(math.min(k + 0.02, 1.02)) - here
		act(view, Pose.Flee, CFrame.lookAlong(here, if way.Magnitude > 0.1 then way.Unit else facing), now)
		Fx.beam(here, path(math.max(k - 0.035, 0)), LIGHT, 3.4, 0.5)
		Fx.emit("Spark", here, 4, LIGHT, 4)
	end
	return true
end

-- Saluda: medio cuerpo fuera, sonriente, con una aleta en alto y soltando chorros de alegría.
local function wave(beast: View, state: Instance, now: number): boolean
	local spot, watch = state:GetAttribute("BossTo"), state:GetAttribute("BossFrom")
	if typeof(spot) ~= "Vector3" or typeof(watch) ~= "Vector3" then
		return false
	end
	local t = elapsed(state)
	local rise = smooth(t / 1.6)
	if t > 0.4 and not rose then
		rose = true
		bigSplash(spot, 5)
		Audio.play("Ballena", spot)
	end
	local way = v3(watch.X - spot.X, 0, watch.Z - spot.Z).Unit
	local y = -44 + 40 * rise + math.sin(now * 1.3) * 1.2
	local side = way:Cross(UP) * 1.3 -- de tres cuartos hacia la postal del final (Ui/EndingUi)
	local root = CFrame.lookAlong(v3(spot.X, y, spot.Z), (way + side).Unit)
		* A(0.2 * rise + math.sin(now * 1.3) * 0.03, 0, math.sin(now * 2.2) * 0.09)
	Beast.limbs(
		beast,
		A(-0.26 - math.max(math.sin(now * 2.2), 0) * 0.16, 0, 0),
		A(-0.34 + math.sin(now * 2) * 0.16, 0, 0),
		A(-0.3 + math.sin(now * 2 - 0.8) * 0.3, 0, 0),
		-0.75 + math.sin(now * 6.5) * 0.4
	)
	place(beast, root)
	if now > dripAt then
		dripAt = now + 0.35
		Fx.emit("Foam", surface(spot) + v3(math.random(-26, 26), 0, math.random(-40, 40)), 2, nil, 4)
		Fx.emit("Heart", root:PointToWorldSpace(v3(math.random(-16, 16), 24, -30)), 1, nil, 5)
	end
	if now > suckAt and rise >= 1 then
		suckAt = now + 4
		local spout = root:PointToWorldSpace(v3(0, 18, -14))
		Beast.geyser(spout, 7, 46)
		Fx.emit("Star", spout + UP * 30, 14, nil, 5)
		Audio.play("Geiser", spout, 1, 0.8)
	end
	return true
end

-- Una copia quieta, con la boca entreabierta: su retrato en los diálogos y en la vitrina (tools/showcase.luau).
function BossView.portrait(): Model
	local copy = build()
	Beast.limbs(copy, A(-0.3, 0, 0), CFrame.identity, CFrame.identity, 0)
	for _, piece in copy.Puppet.Pieces do
		piece.Part.CFrame = piece.Bone.Pivot * piece.Bone.Pose * piece.Offset
	end
	return copy.Puppet.Model
end

-- Y la de ella, que mide mucho menos.
function BossView.queen(): Model
	local view = monarch()
	view.Look = 1 -- sin la luz flotando encima
	local body = Bosses.Animate[view.Def.Behavior](view, 0.5, 0, 0.4)
	view.Whole = body.Rotation + body.Position * view.Scale
	for _, piece in view.Puppet.Pieces do
		local bone = piece.Bone
		if bone == view.Puppet.Bones.Glow then
			piece.Part:Destroy()
		else
			piece.Part.CFrame = (bone.World or view.Whole * bone.Pivot * bone.Pose) * piece.Offset
		end
	end
	return view.Puppet.Model
end

function BossView.start()
	local beast = build()
	local model = beast.Puppet.Model
	local core = Make.part(model, Vector3.one, Sculpt.PARKED, Beast.Glow, { Transparency = 1 })
	table.insert(beast.Puppet.Pieces, {
		Part = core :: BasePart,
		Bone = beast.Puppet.Bones.Body,
		Offset = CFrame.new(0, -14, -6),
		Color = Beast.Glow,
	})
	lamp = Make.light(core, Beast.Glow, 60, 3)

	local state = ReplicatedStorage:WaitForChild("State")
	local function refreshGlow()
		local light = state:GetAttribute("Lighthouse")
		glowing = light == "Eaten"
		Beast.glow(beast.Puppet, glowing)
		if lamp then
			lamp.Enabled = glowing
		end
		-- Sin quien tiraba de su lengua
		local rider = beast.Puppet.Bones.Rider
		if rider then
			rider.World = if light == "Stolen" or light == "Old" then Sculpt.PARKED else nil
		end
	end
	state:GetAttributeChangedSignal("Lighthouse"):Connect(refreshGlow)
	refreshGlow()

	RunService:BindToRenderStep("Jefe", Enum.RenderPriority.Camera.Value + 7, function()
		local now = os.clock()
		local wanted = state:GetAttribute("BossMode") :: string? or "Hidden"
		if wanted ~= mode then
			mode = wanted
			lastY = -50
			coughed, rose, filmed = 0, false, false
			if lamp then
				lamp.Brightness = 3
			end
			if mode ~= "Beaten" then
				dismiss()
			end
			Beast.sleep(beast.Puppet, mode == "Beaten" or mode == "Adrift")
			local spot = state:GetAttribute("BossTo")
			local _, hull = SimWorld.getBoat()
			if hull and typeof(spot) == "Vector3" then
				local away = spot - hull.Position
				local flat = v3(away.X, 0, away.Z)
				if flat.Magnitude > 1 then
					heading = (flat.Unit:Cross(UP) - flat.Unit * 0.35).Unit
				end
			end
		end
		table.clear(parts)
		table.clear(frames)
		local visible = false
		if mode == "Leap" then
			visible = leap(beast, state, now)
		elseif mode == "Sink" then
			visible = sink(beast, state, now)
		elseif mode == "Beaten" then
			visible = beaten(beast, state, now)
		elseif mode == "Wave" then
			visible = wave(beast, state, now)
		elseif mode == "Adrift" then
			-- Solo flota, lejos, mientras se pelea en la plaza: se mueve uno de cada cuatro cuadros, y ninguno si queda a la espalda
			local spot = state:GetAttribute("BossTo")
			if typeof(spot) == "Vector3" then
				coughed = #COUGHS
				visible = true
				turnTaken = (turnTaken + 1) % 4
				local camera = Workspace.CurrentCamera.CFrame
				local ahead = camera.LookVector:Dot(spot - camera.Position) > -80
				if model.Parent == nil or ahead and turnTaken == 0 then
					float(beast, spot, 100, now)
				end
			end
		end
		if visible ~= (model.Parent ~= nil) then
			model.Parent = if visible then Make.Folder else nil
		end
		if visible and glowing then
			Beast.pulse(beast.Puppet, 0.75 + math.sin(now * 3) * 0.25)
		end
		if visible then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return BossView
