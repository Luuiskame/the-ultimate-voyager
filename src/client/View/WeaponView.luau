--!strict
-- Armas en las manos: sostenerlas, dispararlas, blandirlas y decidir a quién le diste.
--
-- La simulación decide CUÁNDO atacas (cadencia, munición...). Cada ataque sube el contador `Seq`
-- del Humanoid; aquí lo vemos cambiar, dibujamos el ataque y, si es nuestro, calculamos los
-- impactos y se los contamos al servidor para que los valide.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local SimInput = require(ReplicatedStorage.Shared.Simulation.SimInput)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local WeaponSim = require(ReplicatedStorage.Shared.Simulation.WeaponSim)
local WeaponStats = require(ReplicatedStorage.Shared.WeaponStats)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Glow = require(script.Parent.Glow)
local Input = require(script.Parent.Parent.Controllers.Input)
local Make = require(script.Parent.Make)
local MonsterView = require(script.Parent.MonsterView)
local Moon = require(script.Parent.Moon)
local Phoenix = require(script.Parent.Phoenix)
local Projectiles = require(script.Parent.Projectiles)
local Rigs = require(script.Parent.Rigs)
local Slash = require(script.Parent.Slash)
local WeaponModels = require(script.Parent.WeaponModels)
local WeaponMotion = require(script.Parent.WeaponMotion)

type Rig = Rigs.Rig
type Stats = WeaponStats.Stats

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local TAU = math.pi * 2
local PULL_RANGE = 90 -- más lejos, la mira ya no se deja llevar
local A = CFrame.Angles
local Kind = WeaponSim.Kind
local Bits = SimInput.Bits
local HAND = A(math.pi / 2, 0, 0) -- la mano "apunta" con su -Y
local GRIP = CFrame.new(0, -0.1, 0) * HAND:Inverse() -- cómo va el arma en una mano que no apunta

local WeaponView = {}
-- (crítico, posición) cuando uno de tus golpes conecta
WeaponView.Hit = {} :: { (crit: boolean) -> () }
-- Lo que hay bajo la mira en este instante (lo usa la interfaz)
WeaponView.Target = nil :: MonsterView.View?

type Swing = { Kind: string, At: number, Time: number }
type Held = {
	Slot: number,
	Id: string,
	Skin: string?,
	Weapon: WeaponModels.Weapon,
	Motion: WeaponMotion.Motion,
	Lamps: { Color3 }, -- el color de cada pieza "Brillo", tal como viene
	Halo: Beam?, -- el resplandor que envuelve la hoja
	Spine: { Beam }, -- el rayo que sujeta los pedazos de la espada morada cuando se abre
	Open: number, -- cuánto está abierta (de 0 a 1)
	Edge: Vector3, -- dónde acaba la hoja cuando no lo está
	ArcAt: number, -- cuándo le salta la siguiente chispa
	Tilt: number, -- el ladeo del último tajo
	Grip: Motor6D, -- de la mano al arma
	RightTarget: Attachment,
	LeftTarget: Attachment,
	RightIK: IKControl?,
	LeftIK: IKControl?,
	Seq: number,
	AttackAt: number,
	Ready: number,
	Kick: number,
	KickSpeed: number,
	Swing: Swing?,
	EquipAt: number,
	ReloadAt: number,
	Reloading: boolean,
	Hidden: boolean, -- ¿falta el arpón?
	Rope: { Beam: Beam, Hook: Part, End: Attachment }?,
	Slash: { From: Vector3, Until: number, Hit: { [number]: boolean }, Seq: number, Stats: Stats }?,
	Whirl: number, -- radianes girados en el trompo del hacha (0 = quieto)
	Aura: ParticleEmitter?, -- lo que desprende la hoja (ver AURAS)
}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function held(rig: Rig): Held?
	return rig.Data.Held
end

-- Poses ------------------------------------------------------------------------------------------
-- Posición de la mano en "brazos" respecto al hombro, y rotación del arma. Todo relativo a hacia
-- dónde apuntas (Ready) o al cuerpo (Relaxed).

type PoseDef = { At: Vector3, Turn: CFrame, Weight: number }
type HoldDef = { Ready: PoseDef, Relaxed: PoseDef }

-- Las de dos manos y culata larga se sostienen igual.
local LONG_GUN: HoldDef = {
	Ready = { At = Vector3.new(-0.3, -0.12, -0.66), Turn = CFrame.identity, Weight = 1 },
	Relaxed = { At = Vector3.new(-0.05, -0.62, -0.4), Turn = A(0.42, 0.85, 0), Weight = 1 },
}

-- La hoja hacia un lado y de plano a quien mira desde la espalda, que es como se ve jugando. `way`: hacia dónde apunta.
local function broad(way: Vector3): CFrame
	return CFrame.lookAlong(Vector3.zero, way, Vector3.new(-way.Y, way.X, 0))
end

-- Las espadas largas, en guardia baja: la hoja sale por la derecha, a la altura de la cintura. Se ve entera, con su guarda, y
-- queda por debajo de la mira.
local LONG_BLADE: HoldDef = {
	Ready = { At = Vector3.new(0.42, -0.6, -0.3), Turn = broad(Vector3.new(0.86, 0.04, -0.5)), Weight = 1 },
	Relaxed = { At = Vector3.new(0.4, -0.84, -0.05), Turn = broad(Vector3.new(0.84, -0.34, 0.2)), Weight = 1 },
}

local Holds: { [string]: HoldDef } = {
	pistola = {
		Ready = { At = Vector3.new(-0.2, 0.02, -0.94), Turn = CFrame.identity, Weight = 1 },
		Relaxed = { At = Vector3.new(0.1, -0.6, -0.55), Turn = A(0.5, 0.1, 0), Weight = 0 },
	},
	r15 = LONG_GUN,
	ak47 = LONG_GUN,
	rifle = LONG_GUN,
	espada = LONG_BLADE,
	espadafuego = LONG_BLADE,
	revolver = {
		Ready = { At = Vector3.new(-0.2, 0.02, -0.94), Turn = CFrame.identity, Weight = 1 },
		Relaxed = { At = Vector3.new(0.1, -0.6, -0.55), Turn = A(0.5, 0.1, 0), Weight = 0 },
	},
	trabuco = {
		Ready = { At = Vector3.new(-0.34, -0.2, -0.5), Turn = CFrame.identity, Weight = 1 },
		Relaxed = { At = Vector3.new(-0.1, -0.62, -0.32), Turn = A(0.35, 0.85, 0), Weight = 1 },
	},
	metralleta = {
		Ready = { At = Vector3.new(-0.32, -0.16, -0.62), Turn = CFrame.identity, Weight = 1 },
		Relaxed = { At = Vector3.new(-0.05, -0.6, -0.4), Turn = A(0.4, 0.8, 0), Weight = 1 },
	},
	arponera = {
		Ready = { At = Vector3.new(-0.2, 0.02, -0.4), Turn = CFrame.identity, Weight = 1 },
		Relaxed = { At = Vector3.new(-0.05, -0.62, -0.32), Turn = A(0.4, 0.85, 0), Weight = 1 },
	},
	sable = {
		-- En guardia, la hoja arriba y hacia fuera; en calma, colgando hacia atrás: es la única espada que se lleva así
		Ready = { At = Vector3.new(0.5, -0.42, -0.36), Turn = broad(Vector3.new(0.8, 0.42, -0.42)), Weight = 1 },
		Relaxed = { At = Vector3.new(0.42, -0.86, 0.12), Turn = broad(Vector3.new(0.8, -0.24, 0.55)), Weight = 1 },
	},
	ancla = {
		Ready = { At = Vector3.new(0.05, -0.25, -0.55), Turn = A(1, 0.25, 0), Weight = 1 },
		Relaxed = { At = Vector3.new(0.05, 0.02, -0.42), Turn = A(0.55, math.pi - 0.25, 0), Weight = 1 },
	},
	hacha = {
		Ready = { At = Vector3.new(0.46, -0.5, -0.4), Turn = broad(Vector3.new(0.72, 0.5, -0.48)), Weight = 1 },
		-- En reposo va erguida y de plano: que se vea entera también desde la espalda.
		Relaxed = {
			At = Vector3.new(0.34, -0.9, -0.16),
			Turn = A(0, 0, -0.14) * A(0, -0.95, 0) * A(1.24, 0, 0),
			Weight = 1,
		},
	},
}

local LILAC, FLAME = rgb(190, 140, 255), rgb(214, 74, 8)
-- Entre qué dos colores late el grabado de cada arma, y a qué ritmo.
local GLOWS: { [string]: { Color3 } } = {
	hacha = { rgb(44, 140, 226), rgb(120, 214, 255) },
	espada = { rgb(78, 18, 168), rgb(150, 70, 250) },
	espadafuego = { rgb(150, 34, 2), rgb(236, 112, 14) },
	sable = { rgb(10, 98, 104), rgb(64, 204, 196) },
	ancla = { rgb(12, 84, 116), rgb(56, 178, 204) },
}
local BEATS: { [string]: number } = { espada = 3.4, espadafuego = 5.2, sable = 2.4 }
-- Lo que desprende la hoja: qué partículas y cuántas por segundo, en calma y al atacar. `Power`: el modelo que saca su poder.
type Breath = { Kind: string, Color: Color3?, Calm: number, Lively: number, Light: Color3, Power: string }
local AURAS: { [string]: Breath } = {
	espada = { Kind = "Spark", Color = LILAC, Calm = 5, Lively = 26, Light = rgb(140, 70, 255), Power = "luna" },
	espadafuego = { Kind = "Flame", Calm = 26, Lively = 90, Light = rgb(255, 126, 44), Power = "fenix" },
}
local WHIRL_SPEED = 15 -- radianes por segundo
local function easeOut(t: number): number
	return 1 - (1 - t) ^ 3
end

local function direction(yaw: number, pitch: number): Vector3
	return Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch))
end

-- Devuelve posición de la mano (en brazos, desde el centro del pecho) y rotación del arma.
local function swingPose(kind: string, t: number): (Vector3, CFrame)
	local k = easeOut(math.clamp(t, 0, 1))
	if kind == "llamada" then
		-- Levanta la espada al cielo, la deja ahí un suspiro y corta en diagonal.
		local up, cut = easeOut(math.clamp(t / 0.16, 0, 1)), easeOut(math.clamp((t - 0.3) / 0.32, 0, 1))
		local yaw, pitch = math.rad(26 - 148 * cut), math.rad(20 + 58 * up - 116 * cut)
		return direction(yaw, pitch) * 0.96 + UP * 0.05,
			CFrame.lookAlong(Vector3.zero, direction(yaw - 0.3 * cut, math.min(pitch * 1.1, 1.45))) * A(
				0,
				0,
				math.rad(20 + 42 * cut)
			)
	elseif kind == "cruz" or kind == "reves" or kind == "luna" then
		-- Tajos en diagonal: de arriba a la derecha hacia abajo a la izquierda, y su vuelta. "luna" es el mismo
		-- gesto más amplio.
		local wide = if kind == "luna" then 1.25 else 1
		local along = if kind == "reves" then 1 - k else k
		local yaw = math.rad(108 - 212 * along) * wide
		local pitch = math.rad(52 - 92 * along)
		local side = if kind == "reves" then -1 else 1
		return direction(yaw, pitch * 0.75) * 0.92 + UP * 0.02,
			CFrame.lookAlong(Vector3.zero, direction(yaw - side * 0.35, pitch)) * A(0, 0, math.rad(62))
	elseif kind == "culata" then
		-- El arma cruzada delante del pecho, que sale empujando y vuelve.
		local out = math.sin(math.pi * math.min(t * 1.15, 1))
		return Vector3.new(0.12, 0.02, -0.5 - out * 0.5), A(0, 1.35, 0.12) * A(0.1, 0, 0)
	elseif kind == "derecha" or kind == "izquierda" then
		local side = if kind == "derecha" then 1 else -1
		local yaw = side * math.rad(118 - 225 * k)
		local lead = yaw - side * 0.35
		local along = direction(lead, 0.12)
		return direction(yaw, 0) * 0.9 + UP * (0.12 - 0.3 * k),
			CFrame.lookAlong(Vector3.zero, along) * A(0, 0, side * math.pi / 2)
	elseif kind == "giro" then
		local yaw = math.rad(62)
		return direction(yaw, 0) * 0.98 - UP * 0.12,
			CFrame.lookAlong(Vector3.zero, direction(yaw - 0.15, -0.05)) * A(0, 0, math.pi / 2)
	elseif kind == "arriba" then
		local pitch = math.rad(135 - 190 * k)
		return direction(0.12, pitch) * 0.95,
			CFrame.lookAlong(Vector3.zero, direction(0.05, pitch + 0.25), Vector3.zAxis * -1)
	elseif kind == "estocada" then
		return Vector3.new(0.05, 0, -1), A(0.02, 0, 0)
	elseif kind == "subir" then
		return Vector3.new(0.1, 1.1, 0.1), A(1.9, 0, 0)
	else -- "caer"
		return Vector3.new(0.05, 0.25, -0.95), A(-1.15, 0, 0)
	end
end

local function clearHeld(rig: Rig)
	local h = held(rig)
	if not h then
		return
	end
	rig.Data.Held = nil
	rig.Data.Spin = 0
	h.Weapon.Model:Destroy() -- con él se van también sus luces
	h.RightTarget:Destroy()
	h.LeftTarget:Destroy()
	if h.RightIK then
		h.RightIK:Destroy()
	end
	if h.LeftIK then
		h.LeftIK:Destroy()
	end
	if h.Rope then
		h.Rope.Hook:Destroy()
	end
end

local function reach(rig: Rig, hand: string, upper: string, target: Attachment): IKControl?
	local effector, root = rig.Character:FindFirstChild(hand), rig.Character:FindFirstChild(upper)
	if not effector or not root then
		return nil
	end
	local control = Instance.new("IKControl")
	control.Type = Enum.IKControlType.Transform
	control.EndEffector = effector
	control.ChainRoot = root
	control.Target = target
	control.SmoothTime = 0
	control.Weight = 0
	control.Parent = rig.Humanoid
	return control
end

-- La skin que lleva puesta esa arma (server/Services/Locker).
local function skinOf(rig: Rig, id: string): string?
	local skin = rig.Player:GetAttribute("Skin_" .. id)
	return if type(skin) == "string" and skin ~= "" then skin else nil
end

local function equip(rig: Rig, slot: number, previous: Held?)
	clearHeld(rig)
	local id = WeaponStats.idOfSlot(slot)
	local hand = rig.RightHand
	if not id or not hand then
		return
	end
	local skin = skinOf(rig, id)
	local weapon = WeaponModels.create(id, false, skin)
	local lamps: { Color3 } = {}
	for index, part in weapon.Glow do
		lamps[index] = part.Color
	end
	local grip = Make.joint(hand, weapon.Handle, GRIP)
	weapon.Model.Parent = Make.Folder

	-- Las armas cuerpo a cuerpo brillan: un resplandor a lo largo de la hoja. Las skins, no, que tienen su propia pinta.
	local halo: Beam?, spine: { Beam } = nil, {}
	local edge = if weapon.Edge1 then weapon.Edge1.Position else Vector3.zero
	if weapon.Edge0 and not skin then
		local from, color = weapon.Edge0.Position, Slash.Styles[id].Halo
		local along = (edge - from).Unit
		halo = Glow.streak(weapon.Handle, from - along * 1.4, edge + along * 1.5, 2.9, color, 0.45)
		if id == "espada" then
			for level, look in { { 1.1, color }, { 0.34, rgb(255, 236, 255) } } do
				local bolt = Glow.streak(weapon.Handle, from, edge, look[1] :: number, look[2] :: Color3)
				bolt.ZOffset = 0.1 * level
				Glow.lit(bolt, 0)
				spine[level] = bolt
			end
		end
	end
	local aura: ParticleEmitter? = nil
	local gives = AURAS[id]
	if gives then
		-- Sale de toda la hoja, no de un punto
		local from = if weapon.Edge0 then weapon.Edge0.Position else Vector3.zero
		local size, rest = Vector3.new(0.3, 0.8, (edge - from).Magnitude), CFrame.new((from + edge) / 2)
		local along = Make.part(weapon.Model, size, weapon.Handle.CFrame * rest, gives.Light, { Transparency = 1 })
		along.Anchored = false -- antes de pegarla: anclada frenaría en seco a quien cambia de arma corriendo
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0 = weapon.Handle, along, rest
		weld.Parent = along
		aura = Fx.stream(gives.Kind, along, gives.Calm, gives.Color)
		Make.light(along, gives.Light, 12, 1.1)
		if rig.IsLocal then
			Fx.warm("Golpes", gives.Power)
		end
	end
	local right = Make.attachment(rig.Root, CFrame.new(rig.RightShoulder), "ObjetivoDerecho")
	local left = Make.attachment(rig.Root, CFrame.new(rig.LeftShoulder), "ObjetivoIzquierdo")
	local now = os.clock()
	local h: Held = {
		Slot = slot,
		Id = id,
		Skin = skin,
		Weapon = weapon,
		Motion = WeaponMotion.new(id, skin, weapon, now),
		Lamps = lamps,
		Halo = halo,
		Spine = spine,
		Open = 0,
		Edge = edge,
		ArcAt = now + 1,
		Tilt = 0,
		Grip = grip,
		RightTarget = right,
		LeftTarget = left,
		RightIK = reach(rig, "RightHand", "RightUpperArm", right),
		LeftIK = if weapon.Left then reach(rig, "LeftHand", "LeftUpperArm", left) else nil,
		Seq = if previous then previous.Seq else (rig.Humanoid:GetAttribute("Seq") :: number? or 0),
		AttackAt = -9,
		Ready = 0,
		Kick = 0,
		KickSpeed = 0,
		Swing = nil,
		EquipAt = now,
		ReloadAt = 0,
		Reloading = false,
		Hidden = false,
		Rope = nil,
		Slash = nil,
		Whirl = 0,
		Aura = aura,
	}
	rig.Data.Held = h
	if rig.IsLocal and previous then
		Audio.play("Cambio")
	end
end

-- Apuntar ----------------------------------------------------------------------------------------

local function lookOf(rig: Rig): Vector3
	if rig.IsLocal then
		return CameraController.Aim.LookVector
	end
	local pitch = rig.Humanoid:GetAttribute("AimY") :: number? or 0
	local forward = flat(rig.Root.CFrame.LookVector)
	forward = if forward.Magnitude > 0.05 then forward.Unit else Vector3.new(0, 0, -1)
	return (forward * math.sqrt(math.max(1 - pitch * pitch, 0)) + UP * pitch).Unit
end

-- Punto de partida del rayo: sobre la línea de la mira, a la altura del personaje.
local function aimOrigin(rig: Rig, look: Vector3): Vector3
	if not rig.IsLocal then
		return rig.Root.Position + UP * 1.5
	end
	local camera = CameraController.Aim.Position
	return camera + look * math.max((rig.Root.Position - camera):Dot(look), 0)
end

local function assistRadius(): number
	if Input.isTouch() then
		return 2.6
	elseif Input.isGamepad() then
		return 1.7
	end
	return 0.35
end

-- Con el dedo o el mando, adónde se deja llevar la mira: al bicho más cercano a ella que esté a la vista.
local function pullPoint(origin: Vector3, look: Vector3, range: number, melee: boolean): Vector3?
	if not Input.isTouch() and not Input.isGamepad() then
		return nil
	end
	local limit = if melee then range + 12 else math.min(range, PULL_RANGE)
	local point = MonsterView.near(origin, look, limit, if Input.isTouch() then 0.1 else 0.06)
	if point and not Workspace:Raycast(origin, point - origin, SimWorld.groundParams) then
		return point
	end
	return nil
end

local function spreadLook(look: Vector3, degrees: number): Vector3
	if degrees <= 0 then
		return look
	end
	local radius = math.rad(degrees) * math.sqrt(math.random())
	local angle = math.random() * TAU
	return (CFrame.lookAlong(Vector3.zero, look) * A(math.sin(angle) * radius, math.cos(angle) * radius, 0)).LookVector
end

local function carriedVelocity(rig: Rig): Vector3
	local _, boat = SimWorld.getBoat()
	if boat and rig.Root:GetAttribute("OnBoat") == true then
		return SimWorld.velocityAt(boat, rig.Root.Position)
	end
	return Vector3.zero
end

local function announce(crit: boolean)
	for _, listener in WeaponView.Hit do
		listener(crit)
	end
end

-- Cómo suena y cómo se ve cada arma de fuego al disparar.
type Voice = {
	Sound: string,
	Volume: number,
	Pitch: number,
	Flash: number, -- tamaño del fogonazo
	Tracer: Color3,
	Width: number?, -- grosor de la trazadora
	Smoke: number?,
	Quiet: boolean?, -- muchas balas por segundo: sus impactos suenan más bajito
	Also: { Sound: string, Volume: number, Pitch: number, Every: number }?, -- otro sonido encima, uno de cada tantos tiros
}
local VOICES: { [string]: Voice } = {
	revolver = { Sound = "Revolver", Volume = 1, Pitch = 1, Flash = 1.35, Tracer = rgb(255, 236, 150) },
	pistola = { Sound = "Revolver", Volume = 0.85, Pitch = 1.22, Flash = 1.15, Tracer = rgb(255, 236, 150) },
	trabuco = {
		Sound = "Trabuco",
		Volume = 1,
		Pitch = 1,
		Flash = 2.4,
		Tracer = rgb(255, 200, 110),
		Width = 0.2,
		Smoke = 5,
	},
	r15 = { Sound = "Metralleta", Volume = 1.5, Pitch = 0.82, Flash = 1.15, Tracer = rgb(255, 244, 180), Quiet = true },
	metralleta = { Sound = "Metralleta", Volume = 1, Pitch = 1, Flash = 1, Tracer = rgb(255, 248, 190), Quiet = true },
	ak47 = { Sound = "Metralleta", Volume = 2, Pitch = 0.62, Flash = 1.6, Tracer = rgb(255, 190, 90), Quiet = true },
	rifle = {
		Sound = "Trabuco",
		Volume = 0.9,
		Pitch = 1.35,
		Flash = 2,
		Tracer = rgb(220, 240, 255),
		Width = 0.4,
		Smoke = 3,
	},
}

-- Las skins que suenan o disparan a su manera. Lo que no digan, como el arma de siempre.
local SKIN_VOICES: { [string]: { [string]: any } } = {
	revolver_corcho = { Sound = "Pop", Volume = 1.7, Pitch = 1.15, Flash = 0.7, Tracer = rgb(228, 218, 192) },
	revolver_canon = { Sound = "Canonazo", Volume = 1.1, Pitch = 1.8, Flash = 2, Tracer = rgb(255, 176, 90), Smoke = 3 },
	pistola_botella = { Pitch = 1.34, Tracer = rgb(150, 224, 220) },
	trabuco_acordeon = { Volume = 0.8, Also = { Sound = "Bocinazo", Volume = 0.8, Pitch = 0.62, Every = 1 } },
	metralleta_pato = {
		Tracer = rgb(255, 226, 110),
		Also = { Sound = "Goma", Volume = 0.16, Pitch = 1.5, Every = 3 },
	},
	ak47_langosta = { Pitch = 0.7, Tracer = rgb(255, 150, 120) },
	rifle_espada = { Tracer = rgb(150, 224, 220) },
	r15_noche = { Tracer = rgb(255, 214, 120) },
}

local function voiceOf(h: Held): Voice
	local own = h.Skin and SKIN_VOICES[h.Skin]
	if not own then
		return VOICES[h.Id]
	end
	local voice: any = table.clone(VOICES[h.Id])
	for name, value in own do
		voice[name] = value
	end
	return voice
end

local function speak(voice: Voice, at: Vector3, volume: number, pitch: number, seq: number)
	Audio.play(voice.Sound, at, voice.Volume * volume, voice.Pitch * pitch)
	local also = voice.Also
	if also and seq % also.Every == 0 then
		Audio.play(also.Sound, at, also.Volume * volume, also.Pitch * pitch)
	end
end

type Reports = { [number]: { Count: number, Crits: number, View: MonsterView.View } }

local function bullets(rig: Rig, h: Held, stats: Stats, seq: number, count: number, degrees: number, range: number)
	local look = lookOf(rig)
	local origin = aimOrigin(rig, look)
	local muzzle = h.Weapon.Muzzle.WorldPosition
	local assist = if rig.IsLocal then assistRadius() else 0.35
	local reports: Reports = {}
	local voice = voiceOf(h)
	local dusted = 0
	for index = 1, count do
		local heading =
			spreadLook(look, if count == 1 and index == 1 and stats.Id == "revolver" then degrees * 0.5 else degrees)
		local wall = Workspace:Raycast(origin, heading * range, SimWorld.groundParams)
		local limit = if wall then wall.Distance else range
		local hit = MonsterView.raycast(origin, heading, limit, assist)
		local finish = origin + heading * limit
		if hit then
			finish = hit.Point
			local entry = reports[hit.View.Id]
			if not entry then
				entry = { Count = 0, Crits = 0, View = hit.View }
				reports[hit.View.Id] = entry
			end
			entry.Count += 1
			entry.Crits += if hit.Crit then 1 else 0
			if entry.Count <= 2 then
				Fx.emit("Spark", hit.Point, if hit.Crit then 7 else 4, if hit.Crit then rgb(255, 220, 90) else nil)
			end
		elseif wall then
			dusted += 1
			if dusted <= 5 then
				Fx.emit("Dust", wall.Position, 2)
				if dusted <= 2 then
					Fx.bits(
						wall.Position,
						2,
						{ Colors = { wall.Instance.Color }, Speed = 10, Up = 14, Size = 0.35, Life = 0.5 }
					)
				end
			end
		elseif finish.Y < 0 and origin.Y > 0 then
			local water = origin + heading * (origin.Y / -heading.Y)
			if index <= 2 then
				Fx.emit("Foam", water, 3)
			end
		end
		if index <= 6 then
			Fx.tracer(muzzle, finish, voice.Tracer, voice.Width or 0.3)
		end
	end
	if not rig.IsLocal then
		return
	end
	local list: { { number | boolean } } = {}
	local critical = false
	for id, entry in reports do
		local crit = entry.Crits * 2 >= entry.Count
		critical = critical or crit
		table.insert(list, { id, entry.Count, crit })
		MonsterView.react(entry.View, look, stats.Knockback * math.min(entry.Count, 5) * 0.6)
	end
	if #list > 0 then
		Net.event("WeaponHit"):FireServer(seq, list)
		announce(critical)
		Audio.play(if critical then "Critico" else "Golpe", nil, if voice.Quiet then 0.6 else 1)
	end
end

local function muzzleFlash(rig: Rig, h: Held, size: number)
	local muzzle = h.Weapon.Muzzle.WorldPosition
	Fx.flash(CFrame.lookAlong(muzzle, lookOf(rig)), size, rgb(255, 190, 80))
end

local function kick(rig: Rig, h: Held, amount: number)
	h.KickSpeed += amount * 5
	if rig.IsLocal then
		CameraController.kick(amount)
	end
end

-- Reporta golpes cuerpo a cuerpo una sola vez por bicho.
local function meleeHits(
	rig: Rig,
	seq: number,
	targets: { MonsterView.View },
	look: Vector3,
	force: number,
	already: { [number]: boolean }?
)
	local list: { { number | boolean } } = {}
	for _, view in targets do
		if already and already[view.Id] then
			continue
		end
		if already then
			already[view.Id] = true
		end
		table.insert(list, { view.Id, 1, false })
		local away = flat(view.Center - rig.Root.Position)
		MonsterView.react(view, if away.Magnitude > 0.1 then away.Unit else flat(look), force)
		local h = held(rig)
		if h and Slash.Styles[h.Id] then
			Slash.hit(h.Id, view.Center:Lerp(rig.Root.Position, 0.15), h.Tilt, force >= 40)
		else
			Fx.emit("Spark", view.Center:Lerp(rig.Root.Position, 0.25), 9)
			Fx.emit("Star", view.Center, 3, rgb(255, 255, 255))
		end
	end
	if #list > 0 then
		Net.event("WeaponHit"):FireServer(seq, list)
		announce(force >= 40)
		Audio.play("Golpe", nil, 1.2, if force >= 40 then 0.75 else 1.05)
		if force >= 40 then
			Audio.play("Critico", nil, 0.8, 0.7)
		end
		CameraController.shake(if force >= 40 then 0.42 else 0.2)
	end
end

-- Hasta dónde llega el dibujo del tajo, respecto a su alcance de verdad.
local REACH: { [string]: number } = { espada = 0.95, sable = 0.86, hacha = 0.84, ancla = 0.86, espadafuego = 0.88 }
-- Cuánto se levanta por delante el trazo de cada tajo (ver Slash.Cut).
local SWEEP_LEAN: { [string]: number } =
	{ derecha = -0.52, izquierda = 0.52, arriba = -0.7, cruz = -0.62, reves = 0.62 }
-- Inclinación del trazo de cada tajo.
local SWEEP_TILT: { [string]: number } = {
	derecha = 0.28 - math.pi,
	izquierda = -0.28,
	arriba = -math.pi / 2,
	cruz = 0.72 - math.pi,
	reves = 0.72,
}

local function swing(rig: Rig, h: Held, stats: Stats, seq: number, step: number)
	local combo = stats.Combo[math.max(step, 1)]
	local now = os.clock()
	local duration = math.min(combo.Delay * 1.05, if combo.Swing == "giro" then 0.42 else 0.3)
	h.Swing = { Kind = combo.Swing, At = now, Time = duration }
	local heavy = h.Id == "ancla"
	local last = step == #stats.Combo
	Audio.play(if heavy then "AnclaGiro" else "Tajo", rig.Root.Position, nil, if last then 0.8 else 1)
	if h.Id == "espada" then
		Audio.play("Chispazo", rig.Root.Position, if last then 0.6 else 0.25, 1.5 + step * 0.1)
		if h.Weapon.Edge1 then
			Fx.emit("Spark", h.Weapon.Edge1.WorldPosition, if last then 12 else 5, LILAC, if last then 1.5 else 1)
		end
	elseif h.Id == "espadafuego" then
		Audio.play("Llamarada", rig.Root.Position, if last then 0.9 else 0.45, 1.2 + step * 0.1)
		if h.Weapon.Edge1 then
			Fx.emit("Fire", h.Weapon.Edge1.WorldPosition, if last then 9 else 4, nil, if last then 1.5 else 1)
		end
	end
	local root = rig.Root
	local look = lookOf(rig)
	local pitch = math.asin(math.clamp(look.Y, -0.7, 0.7))
	local lift = if combo.Swing == "giro" then -0.9 else 0.6
	local function frame(): CFrame
		local facing = flat(lookOf(rig))
		facing = if facing.Magnitude > 0.05 then facing.Unit else flat(root.CFrame.LookVector)
		return CFrame.lookAlong(root.Position + UP * lift, facing) * A(pitch * 0.8, 0, 0)
	end
	-- El trazo sale de donde empieza el gesto y sigue al filo.
	local radius = combo.Reach * REACH[h.Id]
	local arc, lasts, tilt = combo.Arc + 24, 0.3, SWEEP_TILT[combo.Swing] or 0
	local lean = SWEEP_LEAN[combo.Swing] or 0
	if combo.Swing == "giro" then
		arc, lasts, tilt = 290, 0.42, 0.06
		radius *= 0.8 -- y a la altura de la cintura: más arriba o más ancho pasaría por delante de la cámara
	elseif combo.Swing == "arriba" then
		arc, lasts = 160, 0.36
	end
	h.Tilt = tilt
	Slash.cut(h.Id, {
		Frame = frame,
		Radius = radius,
		Arc = arc,
		Tilt = tilt,
		Lean = lean,
		Time = lasts,
		Power = if last then 1.25 else 1,
	})
	if last then
		-- El que cierra el combo deja eco: otro trazo más fino, un poco después y un poco más allá
		Slash.cut(h.Id, {
			Frame = frame,
			Radius = radius * 1.1,
			Arc = arc,
			Tilt = tilt + 0.3,
			Lean = lean,
			Time = lasts,
			Power = 0.55,
			Delay = 0.07,
		})
	end
	if not rig.IsLocal then
		return
	end
	CameraController.kick(if heavy then -1.6 else -0.6)
	if last then
		CameraController.punch(5)
	end
	-- El golpe conecta a mitad del movimiento.
	task.delay(if heavy then 0.11 else 0.045, function()
		if root.Parent then
			local facing = lookOf(rig)
			local struck = MonsterView.inArc(root.Position, facing, combo.Reach, combo.Arc)
			meleeHits(rig, seq, struck, facing, combo.Knockback)
			local burst = stats.Burst
			if burst and step == burst.Step and #struck > 0 then
				Fx.explosion(struck[1].Center, burst.Radius, "Blaze")
			end
		end
	end)
end

local function blast(seq: number, position: Vector3, radius: number, monster: MonsterView.View?)
	Fx.explosion(position, radius, "Blast")
	Net.event("WeaponBlast"):FireServer(seq, position, if monster then monster.Id else nil)
	local struck = MonsterView.inRadius(position, radius)
	for _, view in struck do
		local away = flat(view.Center - position)
		MonsterView.react(view, if away.Magnitude > 0.1 then away.Unit else UP, 40)
	end
	if #struck > 0 then
		announce(monster ~= nil)
		Audio.play("Critico")
	end
end

local attack: { [number]: (Rig, Held, Stats, number, number) -> () } = {}

attack[Kind.Primary] = function(rig: Rig, h: Held, stats: Stats, seq: number, step: number)
	if stats.Kind == "Melee" then
		swing(rig, h, stats, seq, step)
	elseif stats.Kind == "Projectile" then
		local look = lookOf(rig)
		local origin = aimOrigin(rig, look)
		local muzzle = h.Weapon.Muzzle.WorldPosition
		-- Converge en el punto que marca la mira.
		local wall = Workspace:Raycast(origin, look * stats.Range, SimWorld.groundParams)
		local target = MonsterView.raycast(origin, look, if wall then wall.Distance else stats.Range, assistRadius())
		local point = if target then target.Point elseif wall then wall.Position else origin + look * stats.Range
		local heading = point - muzzle
		heading = if heading.Magnitude > 5 and heading:Dot(look) > 0 then heading.Unit else look
		muzzleFlash(rig, h, 1.5)
		Fx.emit("Smoke", muzzle, 4)
		Audio.play("Arpon", muzzle)
		kick(rig, h, stats.Kick)
		Projectiles.harpoon(
			muzzle,
			heading,
			stats.ProjectileSpeed,
			stats.Range,
			carriedVelocity(rig),
			if rig.IsLocal then assistRadius() else 0,
			if rig.IsLocal
				then function(position, monster)
					blast(seq, position, stats.Radius, monster)
				end
				else nil
		)
	else
		local voice = voiceOf(h)
		local muzzle = h.Weapon.Muzzle.WorldPosition
		bullets(rig, h, stats, seq, stats.Pellets, stats.Spread, stats.Range)
		muzzleFlash(rig, h, voice.Flash)
		speak(voice, muzzle, 1, 1, seq)
		if voice.Smoke then
			Fx.emit("Smoke", muzzle, voice.Smoke)
		end
		kick(rig, h, stats.Kick)
	end
end

attack[Kind.Alt] = function(rig: Rig, h: Held, stats: Stats, seq: number, step: number)
	local alt = stats.Alt
	local muzzle = h.Weapon.Muzzle.WorldPosition
	if alt.Kind == "Fan" then
		local voice = voiceOf(h)
		bullets(rig, h, stats, seq, 1, alt.Radius, alt.Range)
		muzzleFlash(rig, h, voice.Flash * 1.1)
		speak(voice, muzzle, 0.85, 1.12, seq)
		kick(rig, h, stats.Kick * 0.8)
	elseif alt.Kind == "Pierce" then
		-- Atraviesa a todos los que haya en línea hasta la primera pared.
		local look = lookOf(rig)
		local origin = aimOrigin(rig, look)
		local wall = Workspace:Raycast(origin, look * alt.Range, SimWorld.groundParams)
		local limit = if wall then wall.Distance else alt.Range
		Fx.beam(muzzle, origin + look * limit, rgb(120, 190, 255), 1.3, 0.4)
		muzzleFlash(rig, h, 3)
		Fx.emit("Smoke", muzzle, 8, nil, 1.5)
		if wall then
			Fx.emit("Dust", wall.Position, 8, nil, 1.5)
		end
		Audio.play("TrabucoDoble", muzzle, 0.9, 1.25)
		kick(rig, h, stats.Kick * 1.8)
		if rig.IsLocal then
			CameraController.shake(0.45)
			CameraController.punch(8)
			meleeHits(rig, seq, MonsterView.inLine(origin, look, limit, alt.Radius + assistRadius() * 0.5), look, 45)
		end
	elseif alt.Kind == "Bash" then
		local root = rig.Root
		h.Swing = { Kind = "culata", At = os.clock(), Time = 0.32 }
		Audio.play("AnclaGiro", root.Position, 0.8, 1.7)
		Fx.slash(function()
			return CFrame.lookAlong(root.Position + UP * 0.6, flat(lookOf(rig)))
		end, alt.Range * 0.7, alt.Radius, rgb(200, 196, 184), 0.2, -0.05, true)
		if rig.IsLocal then
			CameraController.kick(-1.4)
			task.delay(0.05, function()
				if root.Parent then
					local facing = lookOf(rig)
					meleeHits(
						rig,
						seq,
						MonsterView.inArc(root.Position, facing, alt.Range, alt.Radius),
						facing,
						alt.Knockback
					)
				end
			end)
		end
	elseif alt.Kind == "Wave" then
		-- Luna violeta (View/Moon): la llama, la parte y lo que falta sale volando.
		local root = rig.Root
		h.Swing = { Kind = "llamada", At = os.clock(), Time = 0.56 }
		h.Tilt = Moon.TILT
		local cut = Moon.rise(root, function()
			local edge = h.Weapon.Edge1
			return if edge and edge.Parent then edge.WorldPosition else nil
		end, rig.IsLocal)
		task.delay(Moon.WAIT, function()
			cut()
			if not root.Parent then
				return
			end
			local look = lookOf(rig)
			-- Un poco hacia el suelo o hacia arriba sí; en picado, no.
			local heading = Vector3.new(look.X, 0, look.Z)
			heading = if heading.Magnitude > 0.05 then heading.Unit else flat(root.CFrame.LookVector).Unit
			heading = (heading + UP * math.clamp(look.Y, -0.3, 0.7)).Unit
			local struck: { [number]: boolean } = {}
			Audio.play("TajoRelampago", root.Position, 1, 0.82)
			Fx.ring(root.Position - UP * 2.4, 2, 10, LILAC, 0.35, 1)
			Moon.fly({
				From = root.Position + UP * 0.4 + heading * 2,
				Heading = heading,
				Speed = alt.Speed,
				Range = alt.Range,
				Radius = alt.Radius,
				Carry = carriedVelocity(rig),
				Own = rig.IsLocal,
				Touch = if rig.IsLocal
					then function(views: { MonsterView.View })
						if #views > 0 then
							meleeHits(rig, seq, views, heading, alt.Knockback, struck)
						end
					end
					else nil,
			})
			if rig.IsLocal then
				CameraController.shake(0.5)
				CameraController.punch(13)
			end
		end)
	elseif alt.Kind == "Phoenix" then
		-- Fénix (View/Phoenix): se levanta detrás, sale hacia donde miras, da la vuelta y vuelve a tu mano.
		local root = rig.Root
		h.Swing = { Kind = "llamada", At = os.clock(), Time = 0.56 }
		h.Tilt = Moon.TILT
		local launch = Phoenix.rise(root, rig.IsLocal)
		task.delay(Phoenix.WAIT, function()
			if not root.Parent then
				return
			end
			local heading = lookOf(rig)
			local going: { [number]: boolean }, coming: { [number]: boolean } = {}, {}
			Audio.play("Tajo", root.Position, 1, 0.7)
			Fx.ring(root.Position - UP * 2.4, 2, 12, FLAME, 0.35, 1.2)
			launch({
				From = root.Position + UP * 0.6 + heading * 3,
				Heading = heading,
				Speed = alt.Speed,
				Range = alt.Range,
				Radius = alt.Radius,
				Carry = carriedVelocity(rig),
				Home = function(): Vector3?
					return if root.Parent then root.Position + UP * 0.5 else nil
				end,
				Touch = if rig.IsLocal
					then function(views: { MonsterView.View }, back: boolean)
						meleeHits(rig, seq, views, heading, alt.Knockback, if back then coming else going)
					end
					else nil,
			})
			if rig.IsLocal then
				CameraController.shake(0.4)
				CameraController.punch(12)
			end
		end)
	elseif alt.Kind == "Blast" then
		bullets(rig, h, stats, seq, stats.Pellets * math.max(step, 1), alt.Radius, alt.Range)
		muzzleFlash(rig, h, 3.6)
		Fx.emit("Smoke", muzzle, 10, nil, 1.5)
		Fx.emit("Fire", muzzle, 9)
		Audio.play("TrabucoDoble", muzzle)
		kick(rig, h, stats.Kick * 1.7)
		if rig.IsLocal then
			CameraController.shake(0.4)
			CameraController.punch(8)
		end
	elseif alt.Kind == "Duck" then
		local look = lookOf(rig)
		local velocity = look * alt.Speed + UP * 20 + carriedVelocity(rig)
		kick(rig, h, 2.4)
		Projectiles.duck(
			muzzle,
			velocity,
			if rig.IsLocal
				then function(position, monster)
					blast(seq, position, alt.Radius, monster)
					Fx.bits(position, 16, {
						Colors = { rgb(255, 222, 70), rgb(255, 250, 220) },
						Speed = 26,
						Up = 34,
						Size = 0.6,
						Life = 1.3,
						Gravity = 45,
					})
				end
				else nil
		)
	elseif alt.Kind == "Grapple" then
		Audio.play("Gancho", muzzle)
		kick(rig, h, 2)
		if rig.IsLocal then
			CameraController.punch(10)
		end
	elseif alt.Kind == "DashSlash" then
		h.Swing = { Kind = "estocada", At = os.clock(), Time = alt.Range / alt.Speed + 0.12 }
		local root, lasts = rig.Root, alt.Range / alt.Speed
		h.Slash = { From = root.Position, Until = os.clock() + lasts + 0.05, Hit = {}, Seq = seq, Stats = stats }
		h.Tilt = 0.4
		Audio.play("TajoRelampago", root.Position)
		-- Rompe el aire: un aro donde arranca y dos rachas que se enroscan mientras dura
		local way = flat(lookOf(rig))
		way = if way.Magnitude > 0.05 then way.Unit else root.CFrame.LookVector
		local across = CFrame.lookAlong(Vector3.zero, way) * A(math.pi / 2, 0, 0)
		Fx.ring(root.Position + way * 5, 1.2, 6, rgb(170, 255, 246), 0.26, 0.9, across)
		Fx.ring(root.Position + way * 13, 0.8, 4.6, rgb(120, 236, 226), 0.3, 0.6, across)
		Fx.emit("Dust", root.Position - UP * 2.4, 10, nil, 1.5)
		for index = 0, 1 do
			Slash.cut("sable", {
				Frame = function()
					return across * A(0, index * 2.6, 0) + (root.Position + way * (1.5 - index * 3))
				end,
				Radius = 4.6 - index * 0.8,
				Arc = 330,
				Tilt = 0,
				Time = 0.26,
				Power = 0.8,
				Delay = index * 0.07,
			})
		end
		if rig.IsLocal then
			CameraController.punch(16)
		end
	elseif alt.Kind == "Slam" then
		-- Salta con la marea: el agua sube con él
		local feet = rig.Root.Position - UP * 2.5
		Audio.play("AnclaGiro", rig.Root.Position, 1, 0.8)
		Audio.play("Geiser", feet, 0.45, 1.2)
		Fx.emit("Dust", feet, 5, nil, 1.3)
		Slash.spout(feet - UP, UP, 14, 3.4, 0.6)
		Slash.spout(feet - UP, (UP + rig.Root.CFrame.RightVector * 0.35).Unit, 8, 2, 0.5, 0.04)
		Slash.spout(feet - UP, (UP - rig.Root.CFrame.RightVector * 0.35).Unit, 8, 2, 0.5, 0.04)
		Fx.ring(feet + UP * 0.3, 1.5, 9, rgb(120, 220, 232), 0.4, 2)
	elseif alt.Kind == "Whirl" then
		-- Un golpe por vuelta: `step` cuenta las vueltas.
		local root = rig.Root
		Audio.play("AnclaGiro", root.Position, 0.8, 1.25 + step * 0.05)
		-- Un remolino de tres pisos: cada vuelta, más ancho por arriba
		for floor = 0, 2 do
			Slash.cut("hacha", {
				Frame = function()
					return CFrame.new(root.Position + UP * (floor * 1.9 - 1.5)) * A(0, step * 1.7 + floor * 2.1, 0)
				end,
				Radius = alt.Radius * (0.44 + floor * 0.22),
				Arc = 330,
				Tilt = 0.05 + floor * 0.05,
				Time = 0.36,
				Power = 0.72 - floor * 0.12,
				Delay = floor * 0.035,
			})
		end
		Fx.ring(root.Position - UP * 2.4, alt.Radius * 0.5, alt.Radius, rgb(120, 206, 255), 0.3, 0.7)
		h.Tilt = 0.1
		Fx.emit("Foam", root.Position - UP * 2, 1, rgb(120, 170, 205), 0.9)
		if rig.IsLocal then
			CameraController.shake(0.1)
			meleeHits(rig, seq, MonsterView.inRadius(root.Position, alt.Radius), lookOf(rig), alt.Knockback)
		end
	end
end

attack[Kind.Impact] = function(rig: Rig, h: Held, stats: Stats, _seq: number, _step: number)
	local alt = stats.Alt
	local ground = rig.Root.Position - UP * 2.6
	h.Swing = { Kind = "caer", At = os.clock(), Time = 0.3 }
	Audio.play("Anclazo", ground)
	Audio.play("Explosion", ground, 0.7, 0.85)
	Audio.play("OlaGrande", ground, 0.35, 1.3)
	-- El suelo se abre y la marea sale por las grietas, primero cerca y luego en las puntas
	local ends = Slash.crack(ground, alt.Radius, rgb(10, 22, 30), rgb(96, 226, 240), 1.5)
	for index, tip in ends do
		local out = tip - ground
		out = if out.Magnitude > 0.1 then out.Unit else UP
		local way, late = (UP * 3 + out).Unit, 0.04 + index % 3 * 0.05
		Slash.spout(ground:Lerp(tip, 0.92) - UP, way, 9 + index % 3 * 3.5, 2.2, 0.6, late)
		Slash.spout(ground:Lerp(tip, 0.5) - UP, way, 5 + index % 2 * 2, 1.5, 0.45, late * 0.5)
	end
	for index = 0, 1 do
		Slash.cut("ancla", {
			Frame = function()
				return CFrame.new(ground + UP * (0.8 + index * 0.9)) * A(0, index * 2.4, 0)
			end,
			Radius = alt.Radius * (0.92 - index * 0.25),
			Arc = 340,
			Tilt = 0,
			Time = 0.5,
			Power = 0.8,
			Delay = index * 0.05,
		})
	end
	Fx.ring(ground + UP * 0.4, alt.Radius * 0.2, alt.Radius * 1.2, rgb(120, 220, 232), 0.42, 2)
	Fx.emit("Spark", ground + UP, 16, rgb(170, 240, 250), 2)
	Fx.emit("Dust", ground + UP * 0.5, 6, rgb(150, 164, 160), 2)
	if ground.Y < 1 then
		Fx.splash(ground, 1.6, true) -- cayó al agua
	end
	Fx.bits(ground, 9, {
		Colors = { rgb(108, 104, 112), rgb(84, 78, 88), rgb(132, 122, 116) },
		Speed = 34,
		Up = 42,
		Size = 1.1,
		Life = 1.1,
		Floor = ground.Y,
	})
	if rig.IsLocal then
		CameraController.shake(0.85)
		CameraController.kick(-4)
		local struck = MonsterView.inRadius(ground, alt.Radius)
		for _, view in struck do
			MonsterView.react(view, UP, 40)
		end
		if #struck > 0 then
			announce(true)
		end
	end
end

-- Cuerda del gancho ------------------------------------------------------------------------------

local function rope(rig: Rig, h: Held)
	local untilTime = rig.Root:GetAttribute("GrapUntil") :: number? or 0
	if untilTime <= 0 or h.Id ~= "arponera" then
		if h.Rope then
			h.Rope.Hook:Destroy()
			h.Rope = nil
		end
		return
	end
	local anchor = rig.Root:GetAttribute("GrapPos")
	if typeof(anchor) ~= "Vector3" then
		return
	end
	local point = anchor
	if rig.Root:GetAttribute("GrapBoat") == true then
		local _, boat = SimWorld.getBoat()
		if boat then
			point = boat.CFrame:PointToWorldSpace(anchor)
		end
	end
	local line = h.Rope
	if not line then
		local hook = Make.part(Make.Folder, Vector3.one * 1.1, CFrame.new(point), rgb(255, 208, 74), {
			Shape = Enum.PartType.Ball,
			Material = Enum.Material.Neon,
		})
		local finish = Make.attachment(hook, CFrame.identity)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = h.Weapon.Muzzle, finish
		beam.Width0, beam.Width1 = 0.35, 0.35
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(rgb(255, 240, 200))
		beam.LightInfluence = 0.2
		beam.Segments = 1
		beam.Transparency = NumberSequence.new(0)
		beam.Parent = hook
		line = { Beam = beam, Hook = hook, End = finish }
		h.Rope = line
		Fx.emit("Spark", point, 10)
	end
	(line :: any).Hook.CFrame = CFrame.new(point)
end

-- Bucle ------------------------------------------------------------------------------------------

local function hold(rig: Rig, h: Held, now: number, dt: number, near: boolean)
	local root = rig.Root
	local poses = Holds[h.Id]
	local buttons = root:GetAttribute("InHeld") :: number? or 0
	local busy = rig.Data.Sip ~= nil -- comiendo o bebiendo (SipView): la mano izquierda no está para el arma
	local pressing = bit32.btest(buttons, Bits.Fire) and not bit32.btest(buttons, Bits.Menu) and not busy
	local wantsReady = pressing or now - h.AttackAt < 1.3 or h.Reloading
	local rate = if wantsReady then 22 else 5
	h.Ready += ((if wantsReady then 1 else 0) - h.Ready) * (1 - math.exp(-rate * dt))

	-- Muelle del retroceso
	local step = math.min(dt, 1 / 30)
	h.KickSpeed += (-h.Kick * 320 - h.KickSpeed * 24) * step
	h.Kick += h.KickSpeed * step

	local arm = rig.Arm
	local shoulder = rig.RightShoulder
	local look = root.CFrame:VectorToObjectSpace(lookOf(rig))
	local aim = CFrame.lookAlong(Vector3.zero, look)
	local ready, relaxed = poses.Ready, poses.Relaxed

	-- El hombro de referencia baja y se inclina con el cuerpo (deslizarse, etc.).
	local readyAt = shoulder + aim:VectorToWorldSpace(ready.At * arm)
	local relaxedAt = shoulder + relaxed.At * arm
	local bob = math.sin(now * 9) * math.clamp(root.AssemblyLinearVelocity.Magnitude / 60, 0, 1) * 0.12 * (1 - h.Ready)
	local position = relaxedAt:Lerp(readyAt, h.Ready) + UP * bob
	local rotation = relaxed.Turn:Lerp(aim.Rotation * ready.Turn, h.Ready)
	local weight = relaxed.Weight + (ready.Weight - relaxed.Weight) * h.Ready

	-- Golpes cuerpo a cuerpo
	local spin = 0
	local current = h.Swing
	if current then
		local t = (now - current.At) / current.Time
		if t >= 1 then
			h.Swing = nil
		else
			local yawed = flat(look)
			local facing =
				CFrame.lookAlong(Vector3.zero, if yawed.Magnitude > 0.05 then yawed.Unit else Vector3.new(0, 0, -1))
			local tilt = facing * A(math.asin(math.clamp(look.Y, -0.6, 0.6)) * 0.7, 0, 0)
			local at, turn = swingPose(current.Kind, t)
			local chest = Vector3.new(shoulder.X * 0.35, shoulder.Y - 0.1, 0)
			position = chest + tilt:VectorToWorldSpace(at * arm)
			rotation = tilt.Rotation * turn
			weight = 1
			if current.Kind == "giro" then
				spin = -easeOut(t) * TAU
			end
		end
	end
	-- Trompo: gira mientras dure y, al acabar, completa la vuelta para no dar un tirón.
	if (rig.Humanoid:GetAttribute("SpinUntil") :: number? or 0) > 0 then
		h.Whirl += WHIRL_SPEED * dt
	elseif h.Whirl > 0 then
		local goal = math.ceil(h.Whirl / TAU) * TAU
		h.Whirl += WHIRL_SPEED * 0.8 * dt
		if h.Whirl >= goal then
			h.Whirl = 0
		end
	end
	if h.Whirl > 0 then
		local at, turn = swingPose("giro", 0)
		position = Vector3.new(shoulder.X * 0.35, shoulder.Y - 0.1, 0) + at * arm
		rotation = turn
		weight = 1
		spin = -h.Whirl
	end
	local slam = root:GetAttribute("Slam") :: number? or 0
	if h.Id == "ancla" and slam ~= 0 then
		local at, turn = swingPose(if slam == 1 then "subir" else "caer", 0)
		position = Vector3.new(0, shoulder.Y, 0) + at * arm
		rotation = turn
		weight = 1
	end
	rig.Data.Spin = spin
	if spin ~= 0 then
		local turned = A(0, spin, 0)
		position = turned:VectorToWorldSpace(position)
		rotation = turned * rotation
	end

	local swimming = rig.Humanoid:GetState() == Enum.HumanoidStateType.Swimming

	-- Respira, lo que cuelga se balancea y, en calma, hace su gracia.
	local velocity = root.AssemblyLinearVelocity - carriedVelocity(rig)
	local speed = flat(velocity).Magnitude
	-- La hoja de la espada morada se abre mientras corta, y luego se recoge
	local cutting = false
	if h.Swing then
		local along = (now - h.Swing.At) / h.Swing.Time
		cutting = along < 0.8 and (h.Swing.Kind ~= "llamada" or along > 0.28)
	end
	h.Open += ((if cutting then 1 else 0) - h.Open) * (1 - math.exp((if cutting then -34 else -13) * dt))
	local motion = WeaponMotion.step(h.Motion, {
		Now = now,
		Open = h.Open,
		Dt = dt,
		Ready = h.Ready,
		Shot = now - h.AttackAt,
		Shots = h.Seq,
		Load = if h.Reloading then now - h.ReloadAt else nil,
		Quiet = not wantsReady
			and not busy
			and not swimming
			and h.Swing == nil
			and h.Whirl == 0
			and slam == 0
			and speed < 3
			and now - h.EquipAt > 1,
		Speed = speed,
		Velocity = velocity,
		Near = near,
	})
	if motion.Pose then
		rotation = rotation:Lerp(motion.Pose, motion.Blend)
	end
	position += motion.At * arm
	rotation *= motion.Turn
	weight = math.max(weight, motion.Weight)

	-- El grabado de las que lo llevan late; las luces de las demás parpadean como un farol.
	local glows = if h.Skin then nil else GLOWS[h.Id]
	if not glows and near then
		for index, part in h.Weapon.Glow do
			local flame = 0.86 + math.sin(now * 7 + index) * 0.06 + math.sin(now * 17 + index * 3) * 0.05
			local base = h.Lamps[index]
			part.Color = Color3.new(base.R * flame, base.G * flame, base.B * flame)
		end
	elseif glows then
		local lively = h.Whirl > 0 or h.Swing ~= nil
		-- Los de las espadas chisporrotean: cada tramo va a su aire.
		local beat = BEATS[h.Id] or 1.8
		for index, part in h.Weapon.Glow do
			if part:GetAttribute("Hueso") == "Farola" then
				continue -- el farol del ancla conserva su luz
			end
			part.Color = glows[1]:Lerp(glows[2], if lively then 1 else 0.5 + math.sin(now * beat + index * 1.9) * 0.5)
		end
	end
	local halo, edge = h.Halo, h.Weapon.Edge1
	if halo and edge then
		local lively = if h.Whirl > 0 or h.Swing ~= nil or slam ~= 0 then 1 else 0.5 + h.Ready * 0.2
		Glow.lit(halo, if near then lively + 0.1 * math.sin(now * (BEATS[h.Id] or 1.8)) else 0)
		if h.Id == "espada" then
			local tip = h.Edge - Vector3.zAxis * (WeaponMotion.STRETCH * h.Open)
			edge.Position = tip
			for level, bolt in h.Spine do
				(bolt.Attachment1 :: Attachment).Position = tip
				Glow.lit(
					bolt,
					if h.Open > 0.04 then math.min(h.Open * 1.5, 1) * (0.75 + 0.25 * math.sin(now * 70 + level)) else 0
				)
			end
			(halo.Attachment1 :: Attachment).Position = tip - Vector3.zAxis * 1.5
			-- El rayo de dentro se le escapa: salta de la luna de la guarda a la hoja o al suelo
			if near and now > h.ArcAt and speed < 40 then
				h.ArcAt = now
					+ (if h.Ready > 0.5 then 0.12 else 0.3)
					+ math.random() * (if h.Ready > 0.5 then 0.25 else 0.9)
				local pole = h.Weapon.Handle:FindFirstChild(if math.random() < 0.5 then "Polo1" else "Polo2")
				if pole and pole:IsA("Attachment") then
					local down = math.random()
					local goal = h.Weapon.Handle.CFrame * Vector3.new(0, 0, -3 - down * 4.4)
					Fx.bolt(pole.WorldPosition, goal, LILAC, 0.1, 0.09)
				end
			end
		end
	end
	local gives = AURAS[h.Id]
	if h.Aura and gives then
		h.Aura.Rate = if h.Whirl > 0 or h.Swing ~= nil then gives.Lively else gives.Calm
	end

	-- Sacar el arma: sube desde la cadera con un giro.
	local drawing = math.clamp((now - h.EquipAt) / 0.2, 0, 1)
	if drawing < 1 then
		position += UP * -(1 - easeOut(drawing)) * arm * 0.8
		rotation *= A((1 - drawing) * 1.6, 0, 0)
	end
	-- Recargar: el arma baja y da vueltas.
	if h.Reloading then
		local t = now - h.ReloadAt
		position += UP * -0.14 * arm
		if h.Id == "revolver" then
			rotation *= A(t * 15, 0, 0)
		else
			rotation *= A(0.55 + math.sin(t * 13) * 0.12, 0, math.sin(t * 8) * 0.25)
		end
	end
	-- Retroceso
	rotation *= A(math.rad(math.clamp(h.Kick, -40, 60)) * 1.6, 0, 0)
	position -= rotation.LookVector * math.clamp(h.Kick, -10, 30) * 0.02

	-- Nadando se guarda la pose salvo que estés atacando.
	if swimming then
		weight *= h.Ready
	end

	local along = position - shoulder
	along = if along.Magnitude > 0.05 then along.Unit else Vector3.new(0, 0, -1)
	local handFrame = CFrame.lookAlong(position, along, if math.abs(along.Y) > 0.98 then Vector3.zAxis else UP) * HAND
	h.RightTarget.CFrame = handFrame
	if h.RightIK then
		h.RightIK.Weight = weight
		h.RightIK.Enabled = weight > 0.01
	end
	-- La muñeca sigue al brazo; el arma, al objetivo.
	local locked = CFrame.new(0, -0.1, 0) * (handFrame.Rotation:Inverse() * rotation)
	h.Grip.Transform = GRIP:Inverse() * (GRIP:Lerp(locked, weight) * motion.Loose)

	local leftSpot = h.Weapon.Left
	if h.LeftIK and leftSpot then
		local grip = (rotation + position) * leftSpot.CFrame
		local reachLeft = grip.Position - rig.LeftShoulder
		local toward = if reachLeft.Magnitude > 0.05 then reachLeft.Unit else Vector3.new(0, 0, -1)
		h.LeftTarget.CFrame = CFrame.lookAlong(
			grip.Position,
			toward,
			if math.abs(toward.Y) > 0.98 then Vector3.zAxis else UP
		) * HAND
		local both = if busy
			then 0
			elseif h.Id == "ancla" then (if h.Swing ~= nil or slam ~= 0 then 1 else h.Ready * 0.6)
			else weight
		h.LeftIK.Weight = both
		h.LeftIK.Enabled = both > 0.01
	end

	-- El arpón puesto solo se ve si hay uno cargado.
	if #h.Weapon.Loaded > 0 then
		local empty = (rig.Humanoid:GetAttribute("Mag" .. h.Slot) :: number? or 0) <= 0
		if empty ~= h.Hidden then
			h.Hidden = empty
			for _, part in h.Weapon.Loaded do
				part.Transparency = if empty then 1 else 0
			end
		end
	end
end

local emptyAt = 0

local function step(rig: Rig, now: number, dt: number, near: boolean)
	local humanoid = rig.Humanoid
	local slot = humanoid:GetAttribute("Slot") :: number? or 0
	local h = held(rig)
	if slot > 0 and (not h or h.Slot ~= slot or h.Skin ~= skinOf(rig, h.Id)) then
		equip(rig, slot, h)
		h = held(rig)
	end
	if not h then
		return
	end
	local item = WeaponSim.item(rig.Player, slot)
	local stats = WeaponStats.resolve(h.Id, item)

	-- Ataques nuevos (si la predicción retrocede, no se repiten).
	local seq = humanoid:GetAttribute("Seq") :: number? or 0
	local ahead = (seq - h.Seq) % 100000
	if ahead > 0 and ahead < 50000 then
		local shot = humanoid:GetAttribute("Shot") :: number? or 10
		local kind, comboStep = shot // 10, shot % 10
		for index = math.max(1, ahead - 2), ahead do
			local handler = attack[kind]
			if handler then
				handler(rig, h, stats, (h.Seq + index) % 100000, comboStep)
			end
		end
		h.Seq = seq
		h.AttackAt = now
		rig.Data.StruckAt = now -- lo miran las auras
	end

	local reloading = (humanoid:GetAttribute("ReloadEnd") :: number? or 0) > 0
	if reloading ~= h.Reloading then
		h.Reloading = reloading
		h.ReloadAt = now
		if reloading and rig.IsLocal then
			Audio.play("Recarga", nil, 1, math.clamp(1 / stats.ReloadTime, 0.8, 1.3))
		end
	end

	rope(rig, h)
	hold(rig, h, now, dt, near)

	-- Tajo relámpago: golpea a todo lo que atraviesa.
	local slash = h.Slash
	if slash then
		if now > slash.Until then
			h.Slash = nil
			-- Y cuando ya ha pasado, todos los cortes a la vez
			Slash.flurry("sable", slash.From, rig.Root.Position, 9, 0.05)
			Audio.play("Corte", rig.Root.Position, 0.8, 1.2)
			Audio.play("Tajo", rig.Root.Position, 0.7, 1.4)
		else
			-- En la propia no: la cámara pasa por donde se quedan, y de cerca son enormes
			if not rig.IsLocal then
				Fx.emit("Star", rig.Root.Position, 1, rgb(150, 255, 245), 0.5)
			else
				local struck = MonsterView.inRadius(rig.Root.Position, slash.Stats.Alt.Radius)
				if #struck > 0 then
					meleeHits(rig, slash.Seq, struck, lookOf(rig), 45, slash.Hit)
				end
			end
		end
	end

	if rig.IsLocal then
		CameraController.FaceCamera = now - h.AttackAt < 0.8
			or bit32.btest(rig.Root:GetAttribute("InHeld") :: number? or 0, Bits.Fire)
		-- Clic en seco
		local pressing = bit32.btest(rig.Root:GetAttribute("InHeld") :: number? or 0, Bits.Fire)
		local dry = stats.Mag > 0 and (humanoid:GetAttribute("Mag" .. slot) :: number? or 0) <= 0 and not reloading
		if pressing and dry and now > emptyAt then
			emptyAt = now + 0.35
			Audio.play("Vacio")
		end
		-- ¿Qué hay bajo la mira?
		local look = lookOf(rig)
		local range = if stats.Kind == "Melee" then stats.Combo[1].Reach else stats.Range
		local origin = aimOrigin(rig, look)
		local wall = Workspace:Raycast(origin, look * range, SimWorld.groundParams)
		local under = MonsterView.raycast(origin, look, if wall then wall.Distance else range, assistRadius())
		WeaponView.Target = if under then under.View else nil
		CameraController.Pull = pullPoint(origin, look, range, stats.Kind == "Melee")
	end
end

function WeaponView.start()
	table.insert(Rigs.Removed, clearHeld)
	RunService:BindToRenderStep("Armas", Enum.RenderPriority.Camera.Value + 6, function(dt)
		local now = os.clock()
		local eye = Workspace.CurrentCamera.CFrame.Position
		for _, rig in Rigs.All do
			local away = (rig.Root.Position - eye).Magnitude
			if rig.IsLocal or away < 450 then
				step(rig, now, dt, away < 90)
			elseif held(rig) then
				clearHeld(rig)
			end
		end
		if not Rigs.All[Players.LocalPlayer] then
			WeaponView.Target = nil
			CameraController.FaceCamera = false
			CameraController.Pull = nil
		end
	end)
end

return WeaponView
