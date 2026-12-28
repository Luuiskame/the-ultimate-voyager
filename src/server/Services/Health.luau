--!strict
-- Vida de los jugadores: daño, chaleco, esquivas, quemaduras, regeneración y pociones que curan poco a poco.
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
local soothing: { [Player]: { Humanoid: Humanoid, Until: number, PerSecond: number } } = {}

-- Cura poco a poco, aunque te peguen mientras tanto. Otra dosis alarga la que ya haya.
function Health.soothe(player: Player, perSecond: number, seconds: number)
	local humanoid = Profiles.humanoid(player)
	if not humanoid then
		return
	end
	local now = os.clock()
	local active = soothing[player]
	local from = if active and active.Humanoid == humanoid then math.max(active.Until, now) else now
	soothing[player] = { Humanoid = humanoid, Until = from + seconds, PerSecond = perSecond }
	player:SetAttribute("Soothed", true) -- lo leen los efectos y la interfaz
end

function Health.isProtected(player: Player): boolean
	return player:GetAttribute("Safe") == true or player:GetAttribute("God") == true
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
				local dose = soothing[player]
				if dose then
					if not humanoid or dose.Humanoid ~= humanoid or humanoid.Health <= 0 or os.clock() > dose.Until then
						soothing[player] = nil
						player:SetAttribute("Soothed", nil)
					else
						humanoid.Health = math.min(humanoid.Health + dose.PerSecond * 0.25, humanoid.MaxHealth)
					end
				end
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
