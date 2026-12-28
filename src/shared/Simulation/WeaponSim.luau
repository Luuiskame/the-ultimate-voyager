--!strict
-- Armas dentro de la simulación: cadencia, munición, recarga, combos y los poderes que te mueven.
-- Aquí NO se decide a quién le pegas: eso lo ve el cliente (View/WeaponView) y lo valida el
-- servidor (server/Services/Combat) contra el registro de disparos que sale de aquí.
--
-- Atributos en el Humanoid:
--   Slot · EquipAt · NextFire · ReloadEnd · Mag<n> · Res<n> · Alt<n> (enfriamientos), con n = hueco del arma
--   Combo · ComboUntil · Fan (balas que faltan de la ráfaga) · SpinUntil · SpinHit
-- Una instancia admite 64 atributos. Con 8 armas de fuego (3 cada una) y 5 de filo (1) van unos 41.
--   Seq  (número de ataque)  y  Shot = tipo*10 + paso del combo   -> los leen los efectos
local Workspace = game:GetService("Workspace")

local MovementSim = require(script.Parent.MovementSim)
local SimInput = require(script.Parent.SimInput)
local SimWorld = require(script.Parent.SimWorld)
local Types = require(script.Parent.SimTypes)
local WeaponStats = require(script.Parent.Parent.WeaponStats)

type Frame = Types.Frame
type Stats = WeaponStats.Stats

local Bits = SimInput.Bits
local set, number = SimWorld.set, SimWorld.number
local UP = Vector3.yAxis

local WeaponSim = {}

-- Tipos de ataque (Shot // 10)
WeaponSim.Kind = { Primary = 1, Alt = 2, Impact = 3 }

-- Poderes que te mueven: pegado a una telaraña no salen.
local LEAPS = { Bash = true, Grapple = true, DashSlash = true, Slam = true }

export type Shot = {
	Player: Player,
	Seq: number,
	WeaponId: string,
	Slot: number,
	Kind: number,
	Step: number,
	Origin: Vector3,
	Look: Vector3,
	Stats: Stats,
}

-- El servidor se apunta aquí para registrar cada ataque legal.
WeaponSim.onShot = nil :: ((Shot) -> ())?

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function WeaponSim.item(player: Player, slot: number): Instance?
	local id = WeaponStats.idOfSlot(slot)
	local loadout = player:FindFirstChild("Loadout")
	return if id and loadout then loadout:FindFirstChild(id) else nil
end

local function register(frame: Frame, stats: Stats, kind: number, step: number)
	local humanoid = frame.Humanoid
	local seq = (number(humanoid, "Seq", 0) + 1) % 100000
	humanoid:SetAttribute("Seq", seq)
	humanoid:SetAttribute("Shot", kind * 10 + step)
	if SimWorld.IsServer and WeaponSim.onShot then
		WeaponSim.onShot({
			Player = frame.Player,
			Seq = seq,
			WeaponId = stats.Id,
			Slot = stats.Slot,
			Kind = kind,
			Step = step,
			Origin = frame.Root.Position,
			Look = frame.Look,
			Stats = stats,
		})
	end
end

local function push(frame: Frame, delta: Vector3)
	frame.Root.AssemblyLinearVelocity += delta
end

local function startReload(frame: Frame, stats: Stats, delay: number)
	local humanoid = frame.Humanoid
	if stats.Mag <= 0 or number(humanoid, "ReloadEnd", 0) > 0 then
		return
	end
	if number(humanoid, "Mag" .. stats.Slot, 0) >= stats.Mag then
		return
	end
	local infinite = stats.InfiniteReserve or frame.Player:GetAttribute("FreeAmmo") == true
	if not infinite and number(humanoid, "Res" .. stats.Slot, 0) <= 0 then
		return
	end
	set(humanoid, "ReloadEnd", frame.Now + delay + stats.ReloadTime)
	set(humanoid, "Fan", 0)
end

local function finishReload(frame: Frame, stats: Stats)
	local humanoid = frame.Humanoid
	local magName, reserveName = "Mag" .. stats.Slot, "Res" .. stats.Slot
	local missing = stats.Mag - number(humanoid, magName, 0)
	if stats.InfiniteReserve or frame.Player:GetAttribute("FreeAmmo") == true then
		set(humanoid, magName, stats.Mag)
	else
		local reserve = number(humanoid, reserveName, 0)
		local taken = math.min(missing, reserve)
		set(humanoid, magName, stats.Mag - missing + taken)
		set(humanoid, reserveName, reserve - taken)
	end
	set(humanoid, "ReloadEnd", 0)
end

-- El retroceso solo te mueve en el aire: en el suelo sería molesto.
local function recoil(frame: Frame, stats: Stats)
	if not frame.Airborne or frame.AtHelm or frame.Caught then
		return
	end
	local delta = -frame.Look * stats.SelfPush
	if stats.Hover > 0 and frame.Look.Y < -0.35 then
		local falling = frame.Root.AssemblyLinearVelocity.Y
		if falling < 16 then
			delta += UP * math.min(stats.Hover * -frame.Look.Y * 1.35, 16 - falling)
		end
	end
	push(frame, delta)
end

local function firePrimary(frame: Frame, stats: Stats)
	local humanoid = frame.Humanoid
	local magName = "Mag" .. stats.Slot
	local mag = number(humanoid, magName, 0)
	if mag <= 0 then
		startReload(frame, stats, 0)
		return
	end
	set(humanoid, magName, mag - 1)
	set(humanoid, "NextFire", frame.Now + stats.FireDelay)
	set(humanoid, "ReloadEnd", 0)
	register(frame, stats, WeaponSim.Kind.Primary, 0)
	recoil(frame, stats)
	if mag - 1 <= 0 then
		startReload(frame, stats, math.min(stats.FireDelay, 0.15))
	end
end

local function swing(frame: Frame, stats: Stats)
	local humanoid = frame.Humanoid
	local combo = number(humanoid, "Combo", 0)
	if frame.Now > number(humanoid, "ComboUntil", 0) then
		combo = 0
	end
	local step = stats.Combo[combo + 1]
	set(humanoid, "Combo", (combo + 1) % #stats.Combo)
	set(humanoid, "ComboUntil", frame.Now + step.Delay + 0.55)
	set(humanoid, "NextFire", frame.Now + step.Delay)
	register(frame, stats, WeaponSim.Kind.Primary, combo + 1)

	-- Estocada: fuerte si avanzas, suave si estás quieto (para no tirarte del barco).
	local moving = frame.Move.Magnitude > 0.1
	local look = flat(frame.Look)
	if look.Magnitude > 0.05 and not frame.Swimming and not frame.Caught then
		local strength = step.Lunge * (if moving then 1 else 0.3)
		MovementSim.burst(frame, look.Unit * strength, 0.11)
		if frame.Airborne and frame.Root.AssemblyLinearVelocity.Y < 12 then
			-- Golpear en el aire te sostiene un poco: se pueden encadenar combos aéreos.
			local velocity = frame.Root.AssemblyLinearVelocity
			frame.Root.AssemblyLinearVelocity = Vector3.new(velocity.X, 12, velocity.Z)
		end
	end
end

local function altReady(frame: Frame, stats: Stats): boolean
	return frame.Now >= number(frame.Humanoid, "Alt" .. stats.Slot, 0)
end

local function altUsed(frame: Frame, stats: Stats)
	set(frame.Humanoid, "Alt" .. stats.Slot, frame.Now + stats.Alt.Cooldown)
end

local ALT: { [string]: (Frame, Stats) -> () } = {}

-- Ráfaga: suelta de corrido las balas que diga el arma (o todas las que queden).
function ALT.Fan(frame, stats)
	local mag = number(frame.Humanoid, "Mag" .. stats.Slot, 0)
	if mag > 0 then
		altUsed(frame, stats)
		set(frame.Humanoid, "Fan", math.min(mag, stats.Alt.Count or mag))
		set(frame.Humanoid, "ReloadEnd", 0)
	else
		startReload(frame, stats, 0)
	end
end

-- Tiro perforante: gasta una bala.
function ALT.Pierce(frame, stats)
	local humanoid = frame.Humanoid
	local magName = "Mag" .. stats.Slot
	local mag = number(humanoid, magName, 0)
	if mag <= 0 then
		startReload(frame, stats, 0)
		return
	end
	altUsed(frame, stats)
	set(humanoid, magName, mag - 1)
	set(humanoid, "ReloadEnd", 0)
	set(humanoid, "NextFire", frame.Now + stats.FireDelay)
	register(frame, stats, WeaponSim.Kind.Alt, 0)
	recoil(frame, stats)
	if mag - 1 <= 0 then
		startReload(frame, stats, 0.15)
	end
end

-- Culatazo: un empujón hacia delante con el arma por delante.
function ALT.Bash(frame, stats)
	if frame.AtHelm then
		return
	end
	altUsed(frame, stats)
	set(frame.Humanoid, "NextFire", frame.Now + 0.3)
	register(frame, stats, WeaponSim.Kind.Alt, 0)
	local look = flat(frame.Look)
	if look.Magnitude > 0.05 and not frame.Swimming then
		MovementSim.burst(frame, look.Unit * stats.Alt.Speed, 0.12)
	end
end

-- Tajo que sale volando. En el aire te sostiene un instante mientras lo lanzas.
function ALT.Wave(frame, stats)
	altUsed(frame, stats)
	set(frame.Humanoid, "NextFire", frame.Now + 0.42)
	set(frame.Humanoid, "Combo", 0)
	register(frame, stats, WeaponSim.Kind.Alt, 0)
	local velocity = frame.Root.AssemblyLinearVelocity
	if frame.Airborne and velocity.Y < 18 and not frame.Caught then
		frame.Root.AssemblyLinearVelocity = Vector3.new(velocity.X, 18, velocity.Z)
	end
end

-- El Fénix se lanza igual que la luna; que además vuelva es cosa de quien lo dibuja y de Combat.
ALT.Phoenix = ALT.Wave

function ALT.Blast(frame, stats)
	local humanoid = frame.Humanoid
	local magName = "Mag" .. stats.Slot
	local shells = number(humanoid, magName, 0)
	if shells <= 0 then
		startReload(frame, stats, 0)
		return
	end
	altUsed(frame, stats)
	set(humanoid, magName, 0)
	set(humanoid, "ReloadEnd", 0)
	set(humanoid, "NextFire", frame.Now + stats.FireDelay)
	register(frame, stats, WeaponSim.Kind.Alt, shells)
	if not frame.AtHelm and not frame.Caught then
		-- Sales disparado en sentido contrario al disparo.
		local power = stats.Alt.Speed * (if shells >= 2 then 1 else 0.7)
		local relative = frame.Root.AssemblyLinearVelocity - frame.Platform
		local kick = -frame.Look * power
		local lift = math.max(kick.Y, if frame.Airborne then 14 else 26)
		MovementSim.launch(frame, flat(relative) * 0.6 + flat(kick) + UP * lift, true)
		set(frame.Root, "Air", true)
		set(frame.Root, "AirJumps", 0)
		set(frame.Root, "BurstUntil", 0)
	end
	startReload(frame, stats, 0.2)
end

function ALT.Duck(frame, stats)
	altUsed(frame, stats)
	set(frame.Humanoid, "NextFire", frame.Now + 0.25)
	register(frame, stats, WeaponSim.Kind.Alt, 0)
end

function ALT.Grapple(frame, stats)
	if frame.AtHelm then
		return
	end
	local boatModel, boatRoot = SimWorld.getBoat()
	local hit = Workspace:Raycast(frame.Camera.Position, frame.Look * (stats.Alt.Range + 14), SimWorld.groundParams)
	if not hit or (hit.Position - frame.Root.Position).Magnitude > stats.Alt.Range then
		return
	end
	local root = frame.Root
	local onBoat = boatModel ~= nil and hit.Instance:IsDescendantOf(boatModel)
	-- Apunta un poco por encima del punto: así acabas encima y no estrellado contra la pared.
	local anchor = hit.Position + hit.Normal * 2 + UP * 3
	altUsed(frame, stats)
	set(root, "GrapBoat", onBoat)
	set(root, "GrapPos", if onBoat and boatRoot then boatRoot.CFrame:PointToObjectSpace(anchor) else anchor)
	set(root, "GrapSpeed", stats.Alt.Speed)
	set(root, "GrapUntil", frame.Now + 0.35 + hit.Distance / stats.Alt.Speed)
	set(root, "SlideOn", false)
	set(root, "JumpLock", frame.Now + 0.15)
	register(frame, stats, WeaponSim.Kind.Alt, 0)
end

function ALT.DashSlash(frame, stats)
	if frame.AtHelm then
		return
	end
	altUsed(frame, stats)
	local look = frame.Look
	if not frame.Airborne then
		look = Vector3.new(look.X, math.max(look.Y, 0.04), look.Z)
	end
	local duration = stats.Alt.Range / stats.Alt.Speed
	set(frame.Root, "Invuln", frame.Now + duration + 0.12)
	set(frame.Root, "DashUntil", 0)
	set(frame.Humanoid, "NextFire", frame.Now + duration)
	MovementSim.burst(frame, look.Unit * stats.Alt.Speed, duration)
	register(frame, stats, WeaponSim.Kind.Alt, 0)
end

function ALT.Slam(frame, stats)
	if frame.AtHelm or frame.Swimming or number(frame.Root, "Slam", 0) ~= 0 then
		return
	end
	altUsed(frame, stats)
	local root = frame.Root
	set(frame.Humanoid, "NextFire", frame.Now + 0.7)
	register(frame, stats, WeaponSim.Kind.Alt, 0)
	local highUp = frame.Airborne and Workspace:Raycast(root.Position, UP * -14, SimWorld.groundParams) == nil
	if highUp then
		set(root, "Slam", 2)
		set(root, "SlamAt", frame.Now)
	else
		local look = flat(frame.Look)
		local forward = if look.Magnitude > 0.05 then look.Unit * 42 else Vector3.zero
		set(root, "Slam", 1)
		set(root, "SlamAt", frame.Now)
		MovementSim.launch(frame, forward + UP * stats.Alt.Speed, true)
		set(root, "Air", true)
	end
	set(root, "Invuln", frame.Now + 0.3)
end

-- Trompo del hacha: mientras dura te mueves con libertad y golpea alrededor a cada vuelta.
function ALT.Whirl(frame, stats)
	if frame.AtHelm or frame.Swimming then
		return
	end
	altUsed(frame, stats)
	set(frame.Humanoid, "SpinUntil", frame.Now + (stats.Alt.Time or 1))
	set(frame.Humanoid, "SpinHit", 0)
	set(frame.Humanoid, "NextFire", frame.Now)
end

local function whirlStep(frame: Frame, stats: Stats): boolean
	local humanoid = frame.Humanoid
	local finish = number(humanoid, "SpinUntil", 0)
	if finish <= 0 then
		return false
	end
	if frame.Now >= finish or frame.Swimming or stats.Alt.Kind ~= "Whirl" then
		set(humanoid, "SpinUntil", 0)
		return false
	end
	if frame.Now >= number(humanoid, "NextFire", 0) then
		local hit = number(humanoid, "SpinHit", 0) + 1
		set(humanoid, "SpinHit", hit)
		set(humanoid, "NextFire", frame.Now + (stats.Alt.Tick or 0.25))
		register(frame, stats, WeaponSim.Kind.Alt, math.min(hit, 9))
	end
	return true
end

local function slamStep(frame: Frame)
	local root = frame.Root
	local phase = number(root, "Slam", 0)
	if phase == 0 then
		return
	end
	local elapsed = frame.Now - number(root, "SlamAt", 0)
	if phase == 1 and (elapsed > 0.42 or (elapsed > 0.2 and root.AssemblyLinearVelocity.Y < 20)) then
		set(root, "Slam", 2)
		phase = 2
	end
	local landed = not frame.Airborne and elapsed > 0.1
	if landed and phase >= 1 then
		set(root, "Slam", 0)
		set(root, "Boost", 0)
		if not frame.Swimming then
			local stats = WeaponStats.resolve("ancla", WeaponSim.item(frame.Player, WeaponStats.slotOf("ancla")))
			register(frame, stats, WeaponSim.Kind.Impact, 0)
		end
	elseif elapsed > 4 then
		set(root, "Slam", 0)
	end
end

function WeaponSim.step(frame: Frame, _dt: number)
	local humanoid, now = frame.Humanoid, frame.Now
	slamStep(frame)

	-- Cambio de arma
	local slot = number(humanoid, "Slot", 0)
	local wanted = SimInput.weaponSlot(frame.Context)
	if wanted ~= 0 and wanted ~= slot and WeaponSim.item(frame.Player, wanted) then
		local stats = WeaponStats.resolve(WeaponStats.idOfSlot(wanted) :: string, WeaponSim.item(frame.Player, wanted))
		slot = wanted
		set(humanoid, "Slot", slot)
		set(humanoid, "EquipAt", now + stats.EquipTime)
		set(humanoid, "ReloadEnd", 0)
		set(humanoid, "Fan", 0)
		set(humanoid, "SpinUntil", 0)
		set(humanoid, "Combo", 0)
	end
	local item = WeaponSim.item(frame.Player, slot)
	local id = WeaponStats.idOfSlot(slot)
	if not item or not id then
		return
	end
	local stats = WeaponStats.resolve(id, item)

	local reloadEnd = number(humanoid, "ReloadEnd", 0)
	if reloadEnd > 0 and now >= reloadEnd then
		finishReload(frame, stats)
		reloadEnd = 0
	end

	if now < number(humanoid, "EquipAt", 0) or bit32.btest(frame.Held, Bits.Menu) then
		return
	end
	if bit32.btest(frame.Pressed, Bits.Reload) then
		startReload(frame, stats, 0)
	end

	local melee = stats.Kind == "Melee"
	if frame.AtHelm and melee then
		set(humanoid, "SpinUntil", 0)
		return
	end
	if whirlStep(frame, stats) then
		return
	end

	-- Ráfaga en marcha: suelta las balas que faltan.
	local burst = number(humanoid, "Fan", 0)
	if burst > 0 then
		if now >= number(humanoid, "NextFire", 0) then
			local mag = number(humanoid, "Mag" .. slot, 0) - 1
			burst = if mag <= 0 then 0 else burst - 1
			set(humanoid, "Mag" .. slot, math.max(mag, 0))
			set(humanoid, "Fan", burst)
			set(humanoid, "NextFire", now + (if burst > 0 then stats.Alt.Tick or 0.07 else stats.FireDelay))
			register(frame, stats, WeaponSim.Kind.Alt, 0)
			recoil(frame, stats)
			if mag <= 0 then
				startReload(frame, stats, 0.2)
			end
		end
		return
	end

	local ready = now >= number(humanoid, "NextFire", 0)
	local stuck = frame.Caught and LEAPS[stats.Alt.Kind] == true
	if bit32.btest(frame.Pressed, Bits.Alt) and altReady(frame, stats) and (ready or not melee) and not stuck then
		ALT[stats.Alt.Kind](frame, stats)
		return
	end

	local trigger = bit32.btest(if stats.Auto then frame.Held else frame.Pressed, Bits.Fire)
	if trigger and ready then
		if melee then
			if number(frame.Root, "Slam", 0) == 0 then
				swing(frame, stats)
			end
		elseif reloadEnd <= 0 or bit32.btest(frame.Pressed, Bits.Fire) then
			firePrimary(frame, stats)
		end
	end
end

return WeaponSim
