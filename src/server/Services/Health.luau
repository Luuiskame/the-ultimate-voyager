--!strict
-- Vida de los jugadores: daño, chaleco, esquivas, quemaduras, regeneración y curaciones, que entran poco a poco.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local MovementSim = require(ReplicatedStorage.Shared.Simulation.MovementSim)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local Profiles = require(script.Parent.Profiles)

export type Source = {
	From: Vector3?, -- de dónde viene (indicador de daño)
	Kick: Vector3?, -- empujón
	Kind: string?, -- "Burn", "Lava"...
}

local Health = {}

local lastHurt: { [Player]: number } = {}
local burning: { [Player]: number } = {}
-- Lo que cada quien se ha tomado y todavía le está haciendo efecto.
type Dose = { Left: number, PerSecond: number }
local soothing: { [Player]: { Humanoid: Humanoid, Doses: { [string]: Dose } } } = {}

-- Cura `amount` poco a poco, en `seconds`, aunque le peguen mientras tanto. Dos cosas distintas se suman; otra igual (`id`)
-- alarga la que ya haya: así no se apilan cuatro pociones verdes.
function Health.soothe(player: Player, id: string, amount: number, seconds: number)
	local humanoid = Profiles.humanoid(player)
	if not humanoid then
		return
	end
	local active = soothing[player]
	if not active or active.Humanoid ~= humanoid then
		active = { Humanoid = humanoid, Doses = {} }
		soothing[player] = active
	end
	local dose = active.Doses[id]
	active.Doses[id] = { Left = amount + (if dose then dose.Left else 0), PerSecond = amount / seconds }
	player:SetAttribute("Soothed", true) -- lo leen los efectos y la interfaz
end

-- Un cuarto de segundo de todo lo que le esté haciendo efecto.
local function stepDoses(player: Player, humanoid: Humanoid?)
	local active = soothing[player]
	if not active then
		return
	end
	local total = 0
	if humanoid and humanoid == active.Humanoid and humanoid.Health > 0 then
		for id, dose in active.Doses do
			local gain = math.min(dose.PerSecond * 0.25, dose.Left)
			dose.Left -= gain
			total += gain
			if dose.Left <= 0.01 then
				active.Doses[id] = nil
			end
		end
	end
	if total > 0 then
		active.Humanoid.Health = math.min(active.Humanoid.Health + total, active.Humanoid.MaxHealth)
	else
		soothing[player] = nil
		player:SetAttribute("Soothed", nil)
	end
end

-- A salvo del todo: en un puerto, o recién aparecido (el escudo lo pone Spawner).
function Health.isProtected(player: Player): boolean
	local character = player.Character
	return player:GetAttribute("Safe") == true
		or player:GetAttribute("God") == true
		or character ~= nil and character:FindFirstChildOfClass("ForceField") ~= nil
end

-- ¿Lo esquiva? Intocable (en pleno dash) o a salvo.
function Health.dodges(player: Player, from: Vector3?): boolean
	local root = Profiles.root(player)
	if not root or Health.isProtected(player) then
		return true
	end
	if time() < (root:GetAttribute("Invuln") :: number? or 0) then
		Net.event("Hurt"):FireClient(player, 0, from, "Dodge")
		return true
	end
	return false
end

-- Devuelve true si el golpe entró.
function Health.damage(player: Player, amount: number, source: Source?): boolean
	local humanoid, root = Profiles.humanoid(player), Profiles.root(player)
	if not humanoid or not root or humanoid.Health <= 0 or Health.isProtected(player) then
		return false
	end
	local info: Source = source or {}
	local continuous = info.Kind == "Burn"
	if not continuous and Health.dodges(player, info.From) then
		return false
	end
	local armor = player:GetAttribute("Armor") :: number? or 0
	local absorbed = math.min(armor, amount * ShopConfig.VestAbsorb)
	if absorbed > 0 then
		player:SetAttribute("Armor", armor - absorbed)
	end
	lastHurt[player] = os.clock()
	humanoid:TakeDamage(amount - absorbed)
	Net.event("Hurt"):FireClient(player, amount, info.From, info.Kind or (if absorbed > 0 then "Armor" else "Hit"))
	if info.Kick and root:GetAttribute("Helm") ~= true then
		root:SetAttribute("Kick", info.Kick)
	end
	return true
end

function Health.burn(player: Player)
	if burning[player] then
		burning[player] = MonsterConfig.Burn.Ticks
		return
	end
	burning[player] = MonsterConfig.Burn.Ticks
	player:SetAttribute("Burning", true)
	task.spawn(function()
		while (burning[player] or 0) > 0 and player.Parent do
			task.wait(MonsterConfig.Burn.Interval)
			local root = Profiles.root(player)
			-- El agua apaga el fuego.
			if not root or root.Position.Y < 0.5 and root:GetAttribute("OnBoat") ~= true then
				break
			end
			if not Health.damage(player, MonsterConfig.Burn.DamagePerTick, { Kind = "Burn" }) then
				break
			end
			burning[player] -= 1
		end
		burning[player] = nil
		player:SetAttribute("Burning", nil)
	end)
end

function Health.start()
	-- Lava: quema y te lanza (el salto lo hace la simulación).
	local nextBurn: { [Player]: number } = {}
	MovementSim.onBounce = function(player, part)
		local hazard = part:GetAttribute("Hazard")
		if type(hazard) == "number" and os.clock() >= (nextBurn[player] or 0) then
			nextBurn[player] = os.clock() + 0.5
			task.defer(Health.damage, player, hazard, { From = part.Position, Kind = "Lava" } :: Source)
		end
	end

	Players.PlayerRemoving:Connect(function(player)
		lastHurt[player] = nil
		burning[player] = nil
		soothing[player] = nil
		nextBurn[player] = nil
	end)

	task.spawn(function()
		local rules = GameConfig.Health
		while true do
			task.wait(0.25)
			for _, player in Players:GetPlayers() do
				local humanoid = Profiles.humanoid(player)
				stepDoses(player, humanoid)
				if humanoid and humanoid.Health > 0 and os.clock() - (lastHurt[player] or 0) > rules.RegenDelay then
					local cap = humanoid.MaxHealth * rules.RegenCap
					if humanoid.Health < cap then
						humanoid.Health = math.min(humanoid.Health + rules.RegenPerSecond * 0.25, cap)
					end
				end
			end
		end
	end)
end

return Health
