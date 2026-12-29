--!strict
-- Las escenas del Tragamares: se traga la luz, se hunde, y al final queda panza arriba, sale quien lo manejaba, que enseña cómo
-- lo hacía hasta que se le parten los hilos, y salta de alegría. El servidor dice qué toca (atributos Boss* en State, ver server/Services/Boss); aquí se calcula cómo se ve.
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
local THREAD = rgb(162, 112, 34) -- los hilos con los que lo maneja (el Neon sale más claro)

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
local tied = false -- ya se le han visto los hilos en este salto
local filmed = false -- la escena ya tiene su cámara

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

-- Hilos de luz ------------------------------------------------------------------------------------------

local reins: { Part } = {}

local function spin(amount: number)
	for _ = #reins + 1, amount do
		table.insert(reins, Fx.take(Enum.PartType.Block, THREAD, Enum.Material.Neon, 0))
	end
end

local function untie()
	for _, part in reins do
		Fx.give(part)
	end
	table.clear(reins)
end

local function span(part: Part, from: Vector3, to: Vector3, wide: number)
	local length = (to - from).Magnitude
	part.Size = v3(wide, wide, length + 0.1)
	if length > 0.05 then
		part.CFrame = CFrame.lookAt((from + to) / 2, to)
	end
end

-- El comienzo -------------------------------------------------------------------------------------------

-- Se ve desde el aire, esté donde esté cada quien: cruza por encima del faro, unos hilos le cierran la boca sobre la luz y se va al
-- fondo con ella dentro. Quien toca la campana está ahí arriba, de cara a la pared, y se lo perdería.
local OPENING = 9.6
local watched = Vector3.zero -- por dónde va él

local function opening(from: Vector3, to: Vector3, apex: number)
	filmed = true
	local lantern = v3((from.X + to.X) / 2, from.Y + apex, (from.Z + to.Z) / 2)
	CameraController.stage(function(age)
		if mode ~= "Leap" and mode ~= "Sink" then
			return nil
		end
		-- Desde el lado de la plaza: se acerca al faro mientras llega y luego se va detrás de él
		local near, after = smooth(age / 2.3), smooth((age - 4.2) / 2.4)
		local eye = lantern + v3(-100 + 120 * near, -36 + 42 * near, 205 - 85 * near)
		eye = eye:Lerp(v3(to.X - 110, 34, to.Z + 140), after)
		local aim = lantern:Lerp(watched, math.max(0.5 * (1 - near), smooth((age - 2.8) / 1.3)))
		return CFrame.lookAt(eye, aim)
	end, OPENING, 50)
end

-- No cierra la boca él: se la cierran. Es la primera pista de que alguien lo maneja.
local LACES = { v3(21.6, 1, -8), v3(21.6, 1, -20), v3(21.6, 1, -32) } -- de la mandíbula al labio de arriba, por los dos lados
local function lace(beast: View, t: number)
	if t < 0.38 or t > 0.63 then
		untie()
		return
	end
	spin(#LACES * 2)
	if t > 0.45 and not tied then
		tied = true
		local mouth = Sculpt.joint(beast, "Jaw", v3(0, 0, -34))
		BossFx.write(mouth + UP * 30, "TUG!", "Good", 72, 1)
		Audio.play("Latigazo", mouth, 1.6, 0.9)
		Audio.play("Cuerda", mouth, 1.4, 0.8)
		for _, spot in LACES do
			Fx.emit("Spark", Sculpt.joint(beast, "Jaw", spot), 10, LIGHT, 4)
		end
	end
	local drawn = math.clamp((t - 0.38) / 0.05, 0, 1)
	for index, spot in LACES do
		for side = 0, 1 do
			local flip = v3(1 - side * 2, 1, 1)
			local low: Vector3 = Sculpt.joint(beast, "Jaw", spot * flip)
			local high: Vector3 = beast.Whole:PointToWorldSpace((spot + v3(0, 1.5, -10)) * flip)
			span(reins[index * 2 - side], low, low:Lerp(high, drawn), 1.5)
		end
	end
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

	if not friend then
		watched = v3(mouth.X, math.max(mouth.Y, 6), mouth.Z)
		if not filmed then
			opening(from, to, apex)
		end
		lace(beast, t)
	end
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
	watched = v3(where.X, math.max(y, 0) + 8, where.Z)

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

-- Los tirones. En los dos primeros él abre la boca y la cierra de golpe (BITE después); el último lo aguanta (STRAIN antes) y entonces
-- se parten los hilos.
local TUGS = SCENE.Tugs
local SNAP = TUGS[#TUGS]
local BITE, STRAIN = 0.46, 0.95
local PICK = SCENE.Cough + 3.4 -- cuándo coge los hilos

local heading = Vector3.xAxis -- hacia dónde queda su morro: de lado, para que se vea entero desde el barco
local coughed = 0
local rose = false
local cued = 0 -- por qué tirón va la escena
local queen: View? = nil
local queenPose, queenAt = 0, 0

local function dismiss()
	if queen then
		queen.Puppet.Model:Destroy()
		queen = nil
	end
	untie()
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

-- Los hilos ---------------------------------------------------------------------------------------------

-- De las crucetas de ella a la boca, las aletas y la cola de él.
local REINS = {
	{ Hand = "ArmL", Bone = "Jaw", Spot = v3(-17, 0, -36) },
	{ Hand = "ArmR", Bone = "Jaw", Spot = v3(17, 0, -36) },
	{ Hand = "ArmL", Bone = "FinL", Spot = v3(-28, 1, 9) },
	{ Hand = "ArmR", Bone = "FinR", Spot = v3(28, 1, 9) },
	{ Hand = "ArmR", Bone = "Tip", Spot = v3(0, 4, 26) },
}

-- `drawn`: cuánto han llegado ya de una punta a otra. `tight`: 0 = flojos, 1 = tirantes.
local function tie(beast: View, view: View, drawn: number, tight: number, now: number)
	spin(#REINS * 2)
	local wide = 0.42 + tight * 0.3
	for index, rein in REINS do
		local side = if rein.Hand == "ArmL" then -1 else 1
		local hand: Vector3 = Sculpt.joint(view, rein.Hand, v3(side * 0.5, 0.5, -2.2) * view.Scale)
		local hook: Vector3 = hand:Lerp(Sculpt.joint(beast, rein.Bone, rein.Spot), drawn)
		local shake = if tight >= 1 then math.sin(now * 70 + index * 2) * 0.35 else math.sin(now * 3 + index) * 0.6
		local middle = (hand + hook) / 2 - UP * ((1 - tight) * 4 * drawn - shake)
		span(reins[index * 2 - 1], hand, middle, wide)
		span(reins[index * 2], middle, hook, wide)
	end
end

-- Lo que le hacen los hilos en ese momento: cuánto le abren la boca, cómo le mueven las aletas y cuánto está aguantando.
local function pulled(t: number): (number, number, number)
	local open, flap = 0, 0
	for index = 1, #TUGS - 1 do
		local since = t - TUGS[index]
		if since > 0 and since < 1 then
			open = math.min(since / 0.13, 1) * (1 - math.clamp((since - BITE) / 0.09, 0, 1))
			flap = math.sin(since * 16) * (1 - since)
		end
	end
	local strain = if t < SNAP then math.clamp((t - SNAP + STRAIN) / 0.4, 0, 1) else 0
	return open, flap, strain
end

local function shout(position: Vector3, text: string, size: number, tone: string?)
	BossFx.write(position, text, tone or "Note", size, 0.9)
end

-- Lo que suena y se escribe con cada tirón, a su hora.
type Cue = { At: number, Play: (beast: View, view: View) -> () }
local CUES: { Cue } = {}
for index = 1, #TUGS - 1 do
	table.insert(CUES, {
		At = TUGS[index],
		Play = function(beast: View, view: View)
			local spot = view.Base.Position
			shout(spot + UP * 13, "TUG!", 44, "Good")
			Audio.play("Latigazo", spot, 1.2, 1.3)
			Audio.play("Cuerda", spot, 1.2, 0.8)
			for _, rein in REINS do
				Fx.emit("Spark", Sculpt.joint(beast, rein.Bone, rein.Spot), 8, LIGHT, 3)
			end
		end,
	})
	table.insert(CUES, {
		At = TUGS[index] + BITE,
		Play = function(beast: View)
			local mouth = Sculpt.joint(beast, "Jaw", v3(0, 0, -34))
			shout(mouth + UP * 12, if index == 1 then "CHOMP!" else "GULP!", 58)
			Audio.play("Mordisco", mouth)
			Audio.play("Pop", mouth, 1.4, 0.5)
			Fx.emit("Foam", mouth, 16, nil, 4)
			CameraController.shakeFrom(mouth, 0.4, 300)
		end,
	})
end
table.insert(CUES, {
	At = SNAP - STRAIN,
	Play = function(_: View, view: View)
		Audio.play("Cuerda", view.Base.Position, 1.4, 1.4)
	end,
})
table.insert(CUES, {
	At = SNAP,
	Play = function(beast: View, view: View)
		-- Se acabó: se parten, ella se cae de culo y él abre los ojos
		local hands = view.Base.Position + UP * 4
		shout(hands + UP * 10, "SNAP!!", 72, "Bad")
		Audio.play("Latigazo", hands, 1.6, 0.8)
		Audio.play("Cristal", hands, 1.2, 0.8)
		Fx.ring(hands, 1, 34, LIGHT, 0.5, 3)
		for _, rein in REINS do
			local hook = Sculpt.joint(beast, rein.Bone, rein.Spot)
			for step = 1, 4 do
				local spot = hands:Lerp(hook, step / 4)
				Fx.emit("Spark", spot, 6, LIGHT, 3)
				Fx.bits(
					spot,
					2,
					{ Colors = { THREAD, LIGHT }, Speed = 14, Up = 16, Size = 0.7, Life = 1.1, Glow = true }
				)
			end
		end
		untie()
		Beast.sleep(beast.Puppet, false)
		CameraController.shakeFrom(hands, 0.5, 300)
	end,
})

-- La cámara se va al otro lado de la panza: primero de lejos, para ver la tos, y luego casi encima de ella. Mientras tira de los
-- hilos se aparta hacia la cola: así se ve a la vez quién tira y la boca que se abre y se cierra, sin que una tape a la otra.
local function film(root: CFrame, facing: Vector3)
	filmed = true
	local stand = root:PointToWorldSpace(BELLY)
	local along = v3(root.LookVector.X, 0, root.LookVector.Z).Unit
	CameraController.stage(function(age)
		if mode ~= "Beaten" then
			return nil
		end
		local t = age + FILM
		local apart = smooth((t - PICK) / 0.9) * (1 - smooth((t - SNAP - 0.35) / 0.7))
		local near = smooth((age - 2) / 0.9) * (1 - 0.5 * apart)
		local far = 96 - 62 * near
		local eye = stand + facing * far + along * (26 - 14 * near - 40 * apart) + UP * (24 - 15 * near)
		return CFrame.lookAt(eye, stand + along * (20 * (1 - near) + 5 * apart) + UP * (4 + 5 * near))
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
					if last then "PTOOEY!!" else "COUGH!",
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
	local open, flap, strain = pulled(t)
	local tremble = strain * math.sin(now * 60)
	local y = -46 + 41 * rise + math.sin(now * 1.1) * 1.1 + jolt * 2 + open * 1.6
	local root = CFrame.lookAlong(v3(spot.X, y, spot.Z), heading)
		* A(jolt * 0.08 + open * 0.05, 0, math.pi + math.sin(now * 0.8) * 0.05 + tremble * 0.006)
	Beast.limbs(
		beast,
		A((-0.3 - jolt * 0.62 - math.sin(now * 1.1) * 0.03) * (1 - strain * 0.8) - open * 0.75 + tremble * 0.02, 0, 0),
		A(0.12 + math.sin(now * 1.2) * 0.05 + jolt * 0.2 + open * 0.3, 0, 0),
		A(0.2 + math.sin(now * 1.2 - 0.8) * 0.08 + open * 0.4, 0, 0),
		0.55 + math.sin(now * 1.3) * 0.12 + flap * 0.8 + strain * 0.4
	)
	place(beast, root)
	if now > dripAt then
		dripAt = now + 0.4
		local angle = math.random() * TAU
		Fx.emit("Foam", surface(spot) + v3(math.cos(angle) * 34, 0, math.sin(angle) * 34), 2, nil, 4)
	end
	return root
end

-- La postura de ella en cada momento: se enfada, coge los hilos, tira de ellos, se ríe... y se le rompen.
local function mood(t: number): number
	if t < PICK then
		return Pose.Roar
	elseif t < SNAP then
		for _, clock in TUGS do
			local since = t - clock
			local before = if clock == SNAP then STRAIN else 0.12
			if since > -before and since < BITE + 0.1 then
				return Pose.Aim
			end
		end
		return if t < TUGS[1] then Pose.Beat else Pose.Laugh
	elseif t < SNAP + 0.9 then
		return Pose.Stun
	elseif t < SNAP + 2.6 then
		return Pose.Roar
	end
	return if t < SCENE.Flee - 0.45 then Pose.Laugh else Pose.Windup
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
		act(view, mood(t), base, now)
		while CUES[cued + 1] and t >= CUES[cued + 1].At do
			cued += 1
			if t - CUES[cued].At < 0.4 then
				CUES[cued].Play(beast, view)
			end
		end
		if t >= SNAP and #reins > 0 then
			-- Con un parón justo entonces, ese momento se ha saltado
			untie()
			Beast.sleep(beast.Puppet, false)
		end
		if t > PICK and t < SNAP then
			local open, _, strain = pulled(t)
			tie(beast, view, smooth((t - PICK) / 0.7), math.max(open, strain), now)
		end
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

-- Un jefe quieto, en su postura de siempre.
local function still(view: View): Model
	local move = Bosses.Animate[view.Def.Behavior]
	local body = if move then move(view, 0.5, 0, 0.4) else CFrame.identity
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

-- Y la de ella, que mide mucho menos.
function BossView.queen(): Model
	local view = monarch()
	view.Look = 1 -- sin la luz flotando encima
	return still(view)
end

-- La de cualquier otro jefe, a tamaño 1 (dónde tiene la cara: Bosses.Faces).
function BossView.bust(species: string): Model
	local view = stage(MonsterModels.create(species, #MonsterConfig.Species[species].Variants, 1), species, 1)
	view.Look = Bosses.Faces[species].Look or 0
	return still(view)
end

-- Y la de ella antes de saber quién es: una sombra con corona, y los ojos que brillan.
function BossView.shadow(): Model
	local model = BossView.queen()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local eye = part.Color == Sculpt.IVORY
			part.Material = if eye then Enum.Material.Neon else Enum.Material.SmoothPlastic
			part.Color = if eye then LIGHT else rgb(16, 13, 24)
		end
	end
	return model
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
			cued, tied = 0, false
			if lamp then
				lamp.Brightness = 3
			end
			untie()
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
