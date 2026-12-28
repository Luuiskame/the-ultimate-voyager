--!strict
-- Movilidad: correr, doble salto, dash, deslizarse, nadar, gancho y timón.
--
-- El Humanoid se ocupa de caminar (pendientes, escalones, ir montado en el barco) y aquí se manda
-- sobre todo lo demás. En el aire la velocidad se calcula RELATIVA al barco: saltar en cubierta a
-- toda máquina se siente igual que saltar en tierra.
--
-- `step` decide la velocidad de cada paso y `finish` le cuenta ese plan al Humanoid para que sus
-- fuerzas no lo estropeen (si no, frenaría en seco al soltar las teclas en el aire).
--
-- Atributos en HumanoidRootPart: ver ATTRIBUTES al final del archivo.
local Workspace = game:GetService("Workspace")

local BoatConfig = require(script.Parent.Parent.Config.BoatConfig)
local MovementConfig = require(script.Parent.Parent.Config.MovementConfig)
local SimInput = require(script.Parent.SimInput)
local SimWorld = require(script.Parent.SimWorld)
local Types = require(script.Parent.SimTypes)

type Frame = Types.Frame

local Bits = SimInput.Bits
local HumanoidState = Enum.HumanoidStateType
local DASH = MovementConfig.Dash
local SLIDE = MovementConfig.Slide
local UP = Vector3.yAxis
local set, number = SimWorld.set, SimWorld.number

local GRAPPLE_STOP = 7
local JUMP_LOCK = 0.12 -- tras despegar, ignora el suelo un instante

local MovementSim = {}

-- El servidor se apunta aquí para quemar a quien pise lava.
MovementSim.onBounce = nil :: ((Player, BasePart) -> ())?

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function unitOr(vector: Vector3, fallback: Vector3): Vector3
	return if vector.Magnitude > 0.05 then vector.Unit else fallback
end

local function limit(vector: Vector3, maximum: number): Vector3
	return if vector.Magnitude > maximum then vector.Unit * maximum else vector
end

local function vectorOf(instance: Instance, name: string): Vector3
	local value = instance:GetAttribute(name)
	return if typeof(value) == "Vector3" then value else Vector3.zero
end

-- Contadores que el cliente observa para lanzar efectos y sonidos.
local function bump(root: BasePart, name: string)
	root:SetAttribute(name, (number(root, name, 0) + 1) % 1024)
end

-- Fija la velocidad horizontal (relativa a la plataforma) y la vertical.
local function drive(frame: Frame, relative: Vector3, vertical: number)
	local planar = limit(flat(frame.Platform) + relative, MovementConfig.MaxSpeed + 60)
	frame.Root.AssemblyLinearVelocity = Vector3.new(planar.X, vertical, planar.Z)
	frame.Driven = true
end

-- Le dice al Humanoid "ve por ahí a esta velocidad" (relativa a lo que pisa).
local function ask(humanoid: Humanoid, velocity: Vector3)
	humanoid:Move(unitOr(velocity, Vector3.zero), false)
	humanoid.WalkSpeed = velocity.Magnitude
end

-- Despega con esta velocidad (relativa a la plataforma). La usan saltos, trampolines y armas.
-- `fling`: sales volando y conservas el impulso aunque no toques nada.
function MovementSim.launch(frame: Frame, velocity: Vector3, fling: boolean?)
	local root, humanoid = frame.Root, frame.Humanoid
	humanoid:ChangeState(HumanoidState.Jumping)
	set(root, "JumpLock", frame.Now + JUMP_LOCK)
	set(root, "GroundAt", -1)
	set(root, "SlideOn", false)
	set(root, "Fling", fling == true)
	frame.Airborne = true
	drive(frame, flat(velocity), velocity.Y + math.max(frame.Platform.Y, 0))
end

-- Impulso corto que manda sobre todo lo demás (estocadas, tajo relámpago).
function MovementSim.burst(frame: Frame, velocity: Vector3, duration: number)
	set(frame.Root, "BurstVel", velocity)
	set(frame.Root, "BurstUntil", frame.Now + duration)
	set(frame.Root, "SlideOn", false)
end

-- Hay alguna carga: cada dash suma su recarga y no se puede deber más de una.
local function dashReady(root: BasePart, now: number): boolean
	return number(root, "DashTat", 0) - now <= DASH.Recharge * (DASH.Charges - 1) + 0.001
end

-- Pegado a una telaraña: quieto y sin empujones, hasta soltarse con el dash o hasta que se rompa sola.
-- Si lo pilló en el aire, cae.
local function heldByWeb(frame: Frame): boolean
	local root = frame.Root
	local untilTime = number(root, "WebUntil", 0)
	if untilTime <= 0 then
		return false
	end
	set(root, "Kick", Vector3.zero)
	if frame.Now >= untilTime or bit32.btest(frame.Pressed, Bits.Dash) and dashReady(root, frame.Now) then
		set(root, "WebUntil", 0)
		return false
	end
	for _, name in { "GrapUntil", "DashUntil", "BurstUntil", "Slam", "Boost" } do
		set(root, name, 0)
	end
	set(root, "SlideOn", false)
	set(root, "Fling", false)
	set(root, "Air", frame.Airborne)
	frame.Caught = true
	local fall = root.AssemblyLinearVelocity.Y
	drive(frame, Vector3.zero, if frame.Airborne then fall else math.min(fall, 0))
	return true
end

-- Algo lo chupa hacia un punto (la boca de El Farolero, un hilo de Su Piojeza): velocidad que se suma a la suya. Se puede
-- correr en contra y el dash lo ignora.
local function pullOf(frame: Frame): Vector3
	local root = frame.Root
	if frame.Now >= number(root, "PullUntil", 0) then
		return Vector3.zero
	end
	local offset = flat(vectorOf(root, "PullTo") - root.Position)
	return if offset.Magnitude > 3 then offset.Unit * number(root, "PullSpeed", 0) else Vector3.zero
end

local function insideBoat(boatRoot: BasePart, position: Vector3, already: boolean): boolean
	local point = boatRoot.CFrame:PointToObjectSpace(position)
	local margin = if already then 14 else 2
	local half = BoatConfig.Hull / 2
	return math.abs(point.X) < half.X + margin
		and math.abs(point.Z) < half.Z + margin
		and point.Y > 0
		and point.Y < (if already then 70 else 45)
end

local function helmSpot(boatRoot: BasePart, root: BasePart, humanoid: Humanoid): Vector3
	local height = humanoid.HipHeight + root.Size.Y / 2
	return boatRoot.CFrame * (BoatConfig.Helm + UP * height)
end

local function helmStep(frame: Frame, boatRoot: BasePart): boolean
	local root = frame.Root
	if bit32.btest(frame.Pressed, Bits.Jump) then
		set(boatRoot, "Driver", 0)
		set(root, "Helm", false)
		return false
	end
	local spot = helmSpot(boatRoot, root, frame.Humanoid)
	frame.AtHelm = true
	frame.Platform = SimWorld.velocityAt(boatRoot, spot)
	-- Mira a proa, salvo que esté disparando.
	local shooting = bit32.btest(frame.Held, Bits.Fire) or bit32.btest(frame.Held, Bits.Alt)
	local facing = unitOr(flat(if shooting then frame.Look else boatRoot.CFrame.LookVector), Vector3.new(0, 0, -1))
	if (spot - root.Position).Magnitude > 5 then
		root.CFrame = CFrame.lookAlong(spot, facing)
		root.AssemblyLinearVelocity = frame.Platform
	else
		root.CFrame = CFrame.lookAlong(root.Position, facing)
	end
	-- Gira con el barco: si no, el Humanoid querría mirar a la cámara y el cuerpo vibraría.
	frame.Humanoid.AutoRotate = false
	root.AssemblyAngularVelocity = UP * boatRoot.AssemblyAngularVelocity.Y
	set(root, "Helm", true)
	set(root, "OnBoat", true)
	set(root, "Air", false)
	set(root, "SlideOn", false)
	set(root, "GrapUntil", 0)
	set(root, "BurstUntil", 0)
	set(root, "GroundAt", frame.Now)
	return true
end

local function grappleStep(frame: Frame, boatRoot: BasePart?, dt: number): boolean
	local root = frame.Root
	local untilTime = number(root, "GrapUntil", 0)
	if untilTime <= 0 then
		return false
	end
	local anchor = vectorOf(root, "GrapPos")
	if root:GetAttribute("GrapBoat") == true and boatRoot then
		anchor = boatRoot.CFrame:PointToWorldSpace(anchor)
	end
	local offset = anchor - root.Position
	local velocity = root.AssemblyLinearVelocity
	local jumped = bit32.btest(frame.Pressed, Bits.Jump)
	if frame.Now >= untilTime or offset.Magnitude < GRAPPLE_STOP or jumped then
		set(root, "GrapUntil", 0)
		set(root, "AirJumps", 0)
		-- Al soltarse, un empujón extra hacia arriba para subir a lo que sea.
		local relative = velocity - frame.Platform
		MovementSim.launch(
			frame,
			flat(relative) * 0.8 + UP * math.max(relative.Y * 0.5, if jumped then 62 else 46),
			true
		)
		return true
	end
	local pull = number(root, "GrapSpeed", 110)
	local wanted = frame.Platform + offset.Unit * pull
	local blended = velocity:Lerp(wanted, 1 - math.exp(-9 * dt))
	frame.Airborne = true
	frame.Humanoid:ChangeState(HumanoidState.Freefall)
	drive(frame, flat(blended - frame.Platform), blended.Y)
	return true
end

-- Cierra el paso (después de las armas): qué se le pide al Humanoid.
function MovementSim.finish(frame: Frame)
	local root, humanoid = frame.Root, frame.Humanoid
	if not frame.Swimming and not frame.Climbing then
		humanoid.Jump = false -- los saltos los decide `step`
	end
	local _, boatRoot = SimWorld.getBoat()
	if frame.AtHelm and boatRoot then
		-- Lo sostiene su propio Humanoid; solo se le pide que no se aleje del timón.
		ask(humanoid, limit(flat(helmSpot(boatRoot, root, humanoid) - root.Position) * 10, 40))
	elseif frame.Driven then
		-- Ya lleva la velocidad que queremos: que pida exactamente esa y así no empuja ni frena.
		local velocity = flat(root.AssemblyLinearVelocity)
		ask(humanoid, if frame.Airborne then velocity else velocity - flat(frame.Platform))
	elseif root:GetAttribute("SlideOn") == true then
		ask(humanoid, vectorOf(root, "SlideVel"))
	end
end

function MovementSim.step(frame: Frame, dt: number)
	local root, humanoid, now = frame.Root, frame.Humanoid, frame.Now
	local boatModel, boatRoot = SimWorld.getBoat()

	if boatRoot and number(boatRoot, "Driver", 0) == frame.Player.UserId and helmStep(frame, boatRoot) then
		return
	end
	set(root, "Helm", false)
	if not humanoid.AutoRotate then
		humanoid.AutoRotate = true
	end

	local state = humanoid:GetState()
	local swimming = state == HumanoidState.Swimming
	local climbing = state == HumanoidState.Climbing
	local locked = now < number(root, "JumpLock", 0)
	local grounded = not locked
		and (state == HumanoidState.Running or state == HumanoidState.Landed or state == HumanoidState.RunningNoPhysics)
	local wasAir = root:GetAttribute("Air") == true

	local reach = root.Size.Y / 2 + humanoid.HipHeight
	local hit = Workspace:Raycast(root.Position, UP * -(reach + 1.6), SimWorld.groundParams)

	-- ¿Sobre el barco?
	local onBoat = root:GetAttribute("OnBoat") == true
	if not boatRoot or not boatModel or swimming then
		onBoat = false
	elseif grounded then
		if hit then
			onBoat = hit.Instance:IsDescendantOf(boatModel)
		end
	else
		onBoat = insideBoat(boatRoot, root.Position, onBoat)
	end
	set(root, "OnBoat", onBoat)
	frame.Platform = if onBoat and boatRoot then SimWorld.velocityAt(boatRoot, root.Position) else Vector3.zero

	frame.Swimming = swimming
	frame.Climbing = climbing
	frame.Airborne = not grounded and not swimming and not climbing

	local velocity = root.AssemblyLinearVelocity
	local relative = flat(velocity - frame.Platform)
	local move = frame.Move
	local lookFlat = unitOr(flat(frame.Look), flat(root.CFrame.LookVector))
	local sprinting = bit32.btest(frame.Held, Bits.Sprint)
	local wishSpeed = if sprinting then MovementConfig.SprintSpeed else MovementConfig.RunSpeed

	-- El salto lo decidimos nosotros (margen de borde, memoria de salto y doble salto).
	local holdingJump = bit32.btest(frame.Held, Bits.Jump)
	local pressedJump = bit32.btest(frame.Pressed, Bits.Jump)

	if heldByWeb(frame) then
		return
	end

	-- Empujón que manda el servidor (golpes de bichos, explosiones...)
	local kick = vectorOf(root, "Kick")
	if kick ~= Vector3.zero then
		set(root, "Kick", Vector3.zero)
		set(root, "GrapUntil", 0)
		set(root, "DashUntil", 0)
		set(root, "BurstUntil", 0)
		MovementSim.launch(frame, relative * 0.3 + kick)
		set(root, "Air", true)
		return
	end

	if grappleStep(frame, boatRoot, dt) then
		set(root, "Air", true)
		return
	end

	if grounded or swimming or climbing then
		set(root, "GroundAt", now)
		set(root, "AirJumps", 0)
	end

	-- Trampolines (hongos, géiseres): rebotan aunque solo los roces al caer.
	local bounce = hit and hit.Instance:GetAttribute("Bounce")
	if type(bounce) == "number" and hit and velocity.Y <= 4 and hit.Distance <= reach + 1.2 then
		local push = hit.Instance:GetAttribute("BounceDir")
		local sideways = if typeof(push) == "Vector3" then push else relative
		set(root, "AirJumps", 0)
		set(root, "DashTat", 0)
		set(root, "DashUntil", 0)
		set(root, "BurstUntil", 0)
		bump(root, "BounceSeq")
		if SimWorld.IsServer and MovementSim.onBounce then
			MovementSim.onBounce(frame.Player, hit.Instance :: BasePart)
		end
		MovementSim.launch(frame, sideways + UP * bounce, true)
		set(root, "Air", true)
		return
	end

	-- Dash: 2 cargas que se recuperan solas.
	if bit32.btest(frame.Pressed, Bits.Dash) and dashReady(root, now) then
		set(root, "DashTat", math.max(number(root, "DashTat", 0), now) + DASH.Recharge)
		set(root, "DashDir", if move.Magnitude > 0.1 then move.Unit else lookFlat)
		set(root, "DashUntil", now + DASH.Time)
		set(root, "Invuln", now + DASH.Invulnerable)
		set(root, "BurstUntil", 0)
		set(root, "SlideOn", false)
		bump(root, "DashSeq")
	end
	local dashUntil = number(root, "DashUntil", 0)
	if dashUntil > 0 then
		local direction = vectorOf(root, "DashDir")
		if pressedJump then
			-- Dash + salto = salto larguísimo
			set(root, "DashUntil", 0)
			bump(root, "JumpSeq")
			MovementSim.launch(frame, direction * DASH.Speed * 0.78 + UP * MovementConfig.JumpPower, true)
			set(root, "Air", true)
			return
		elseif now < dashUntil then
			local vertical = if swimming
				then velocity.Y
				elseif grounded then math.min(velocity.Y, frame.Platform.Y)
				else 0
			drive(frame, direction * DASH.Speed, vertical)
			set(root, "Air", frame.Airborne)
			return
		end
		set(root, "DashUntil", 0)
		relative = direction * DASH.Speed * DASH.Keep
		if grounded then
			set(root, "Boost", math.max(relative.Magnitude - wishSpeed, 0))
		else
			drive(frame, relative, velocity.Y)
		end
	end

	-- Impulsos de armas
	if now < number(root, "BurstUntil", 0) then
		local burst = vectorOf(root, "BurstVel")
		local vertical = if burst.Y ~= 0 then burst.Y + frame.Platform.Y else velocity.Y
		drive(frame, flat(burst), vertical)
		set(root, "Air", frame.Airborne)
		return
	end

	-- Caída en picada del ancla
	if number(root, "Slam", 0) == 2 and frame.Airborne then
		drive(frame, relative * 0.9 ^ (dt * 60), math.min(velocity.Y, -170))
		set(root, "Air", true)
		return
	end

	-- Deslizarse
	local sliding = root:GetAttribute("SlideOn") == true
	local wantsSlide = bit32.btest(frame.Held, Bits.Slide)
	if not sliding and wantsSlide and grounded and relative.Magnitude >= SLIDE.MinStart then
		local fresh = bit32.btest(frame.Pressed, Bits.Slide) and now >= number(root, "SlideNext", 0)
		if fresh or wasAir then
			local speed = relative.Magnitude
			if fresh then
				speed = math.max(speed, wishSpeed) + SLIDE.Boost
				set(root, "SlideNext", now + SLIDE.Cooldown + 0.5)
			end
			set(root, "SlideVel", relative.Unit * math.min(speed, SLIDE.MaxSpeed))
			set(root, "SlideOn", true)
			bump(root, "SlideSeq")
			sliding = true
		end
	end
	if sliding then
		local slide = vectorOf(root, "SlideVel")
		if not wantsSlide or not grounded or slide.Magnitude < SLIDE.MinSpeed then
			set(root, "SlideOn", false)
			set(root, "Boost", math.max(slide.Magnitude - wishSpeed, 0))
			sliding = false
		else
			local normal = if hit then hit.Normal else UP
			slide += flat(normal) * SLIDE.SlopeAccel * dt
			local speed = math.min(math.max(slide.Magnitude - SLIDE.Friction * dt, 0), SLIDE.MaxSpeed)
			local direction = unitOr(slide, lookFlat)
			if move.Magnitude > 0.1 then
				local angle = math.atan2(direction:Cross(move.Unit).Y, direction:Dot(move.Unit))
				local turn = math.clamp(angle, -SLIDE.TurnRate * dt, SLIDE.TurnRate * dt)
				direction = CFrame.fromAxisAngle(UP, turn):VectorToWorldSpace(direction)
			end
			slide = direction * speed
			set(root, "SlideVel", slide)
			if not pressedJump then
				set(root, "Air", false)
				return
			end
			relative = slide
		end
	end

	-- Saltos
	if pressedJump then
		set(root, "JumpBuf", now + MovementConfig.JumpBuffer)
	end
	if swimming then
		local depth = -root.Position.Y
		if pressedJump and depth < MovementConfig.SwimLeap.MaxDepth then
			local direction = if move.Magnitude > 0.1 then unitOr(move, lookFlat) else lookFlat
			bump(root, "LeapSeq")
			MovementSim.launch(frame, direction * MovementConfig.SwimLeap.Forward + UP * MovementConfig.SwimLeap.Up)
			set(root, "Air", true)
			return
		end
		humanoid.WalkSpeed = MovementConfig.SwimSpeed * (if sprinting then 1.2 else 1)
		set(root, "Air", false)
		return
	end
	if not climbing then
		local buffered = now <= number(root, "JumpBuf", -1)
		local canGround = now - number(root, "GroundAt", -1) <= MovementConfig.CoyoteTime
		if canGround and (buffered or (holdingJump and grounded)) and not locked then
			set(root, "JumpBuf", -1)
			bump(root, "JumpSeq")
			MovementSim.launch(frame, relative + UP * MovementConfig.JumpPower)
			set(root, "Air", true)
			return
		end
		local aboutToLand = hit ~= nil and velocity.Y < 0
		local airJumps = number(root, "AirJumps", 0)
		if pressedJump and frame.Airborne and not aboutToLand and airJumps < MovementConfig.AirJumps then
			set(root, "AirJumps", airJumps + 1)
			set(root, "JumpBuf", -1)
			bump(root, "AirJumpSeq")
			-- El doble salto también sirve para cambiar de dirección de golpe.
			local speed = math.max(relative.Magnitude, wishSpeed)
			local redirected = if move.Magnitude > 0.1 then move.Unit * speed else relative
			MovementSim.launch(frame, redirected + UP * MovementConfig.AirJumpPower)
			set(root, "Air", true)
			return
		end
	end

	local pull = pullOf(frame)
	if frame.Airborne then
		-- Aire: se conserva el impulso y se puede dirigir.
		relative += pull * dt * 1.8
		local before = relative.Magnitude
		if move.Magnitude > 0.1 then
			relative += limit(move * wishSpeed - relative, MovementConfig.AirAccel * dt)
			if before > wishSpeed and relative:Dot(move) > 0 then
				local kept = math.max(before * math.exp(-MovementConfig.AirDrag * dt), wishSpeed)
				relative = unitOr(relative, move.Unit) * math.max(relative.Magnitude, kept)
			end
		else
			local drag = if root:GetAttribute("Fling") == true
				then MovementConfig.FlingDrag
				else MovementConfig.CoastDrag
			relative *= math.exp(-drag * dt)
		end
		local vertical = velocity.Y
		if vertical < 0 then
			vertical -= MovementConfig.FallGravity * dt
		end
		drive(frame, relative, math.max(vertical, -190))
	elseif not climbing then
		-- Suelo: camina el Humanoid; nosotros solo sumamos el impulso que traías.
		local boost = number(root, "Boost", 0)
		if wasAir then
			boost = math.max(boost, relative.Magnitude - wishSpeed)
			bump(root, "LandSeq")
		end
		boost = if move.Magnitude > 0.1 and boost > 0.5 then boost * math.exp(-MovementConfig.MomentumDecay * dt) else 0
		set(root, "Boost", boost)
		humanoid.WalkSpeed = wishSpeed + boost
		if pull ~= Vector3.zero then
			drive(frame, move * (wishSpeed + boost) + pull, math.min(velocity.Y, frame.Platform.Y))
		end
	else
		humanoid.WalkSpeed = wishSpeed
	end
	set(root, "Air", frame.Airborne)
end

--[[ ATTRIBUTES (HumanoidRootPart)
	InHeld      botones pulsados en el paso anterior
	Air         ¿estaba en el aire?          OnBoat    ¿va sobre el barco?     Helm    ¿lleva el timón?
	GroundAt    última vez en el suelo       JumpBuf   salto recordado hasta   JumpLock despegando
	AirJumps    saltos aéreos usados         Boost     impulso extra en suelo
	Fling       vuela por un trampolín, dash-salto o gancho: conserva el impulso sin tocar teclas
	DashTat     recarga del dash             DashUntil / DashDir               Invuln  intocable hasta
	SlideOn / SlideVel / SlideNext           BurstUntil / BurstVel             Kick    empujón del servidor
	GrapUntil / GrapPos / GrapBoat / GrapSpeed                                 Slam    1 subiendo, 2 cayendo
	WebUntil    pegado a una telaraña hasta (lo pone el servidor; se suelta con el dash)
	PullUntil / PullTo / PullSpeed          algo lo chupa hacia un punto (también lo pone el servidor)
	JumpSeq AirJumpSeq DashSeq SlideSeq BounceSeq LeapSeq LandSeq: contadores para efectos
]]

return MovementSim
