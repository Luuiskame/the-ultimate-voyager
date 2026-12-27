--!strict
-- Lo que lleva cada jugador: monedas, armas, munición, chaleco.
-- De momento vive solo durante la sesión. Cuando toque guardar, este es el único sitio que cambiar
-- (clave recomendada para DataStore: "User_" .. player.UserId).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local UpgradeConfig = require(ReplicatedStorage.Shared.Config.UpgradeConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local WeaponStats = require(ReplicatedStorage.Shared.WeaponStats)

export type Ammo = { [number]: { Mag: number, Reserve: number } }
-- Un arma soltada en el suelo: conserva su nivel, sus accesorios y sus balas.
export type SavedWeapon = { Attributes: { [string]: any }, Mag: number, Reserve: number }

local Profiles = {}
-- Munición guardada entre vidas (en vida, manda el Humanoid).
local saved: { [Player]: Ammo } = {}

function Profiles.loadout(player: Player): Folder
	return player:WaitForChild("Loadout") :: Folder
end

function Profiles.humanoid(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

function Profiles.root(player: Player): BasePart?
	local character = player.Character
	return (character and character:FindFirstChild("HumanoidRootPart")) :: BasePart?
end

function Profiles.isAlive(player: Player): boolean
	local humanoid = Profiles.humanoid(player)
	return humanoid ~= nil and humanoid.Health > 0 and Profiles.root(player) ~= nil
end

function Profiles.setup(player: Player)
	local loadout = Instance.new("Folder")
	loadout.Name = "Loadout"
	loadout.Parent = player
	player:SetAttribute("Coins", 0)
	player:SetAttribute("Armor", 0)
	player:SetAttribute("ArmorMax", 0)
	player:SetAttribute("CarryFuel", 0)
	player:SetAttribute("InVoyage", false)
	player:SetAttribute("FreeAmmo", false)
	player:SetAttribute("CrewId", 0)
	saved[player] = {}
end

function Profiles.remove(player: Player)
	saved[player] = nil
end

function Profiles.has(player: Player, id: string): boolean
	return Profiles.loadout(player):FindFirstChild(id) ~= nil
end

function Profiles.giveWeapon(player: Player, id: string): boolean
	if Profiles.has(player, id) then
		return false
	end
	local def = WeaponConfig.Weapons[id]
	local item = Instance.new("Configuration")
	item.Name = id
	item:SetAttribute("Level", 1)
	for _, slot in UpgradeConfig.Slots do
		item:SetAttribute(slot, "")
	end
	local ammo = { Mag = def.Mag, Reserve = def.ReserveStart }
	saved[player][def.Slot] = ammo
	local humanoid = Profiles.humanoid(player)
	if humanoid then
		humanoid:SetAttribute("Mag" .. def.Slot, ammo.Mag)
		humanoid:SetAttribute("Res" .. def.Slot, ammo.Reserve)
	end
	item.Parent = Profiles.loadout(player)
	return true
end

-- Quita un arma del equipo y la devuelve lista para soltarla.
function Profiles.takeWeapon(player: Player, id: string): SavedWeapon?
	local item = Profiles.loadout(player):FindFirstChild(id)
	local slot = WeaponConfig.Weapons[id].Slot
	local record = saved[player] and saved[player][slot]
	if not item or not record then
		return nil
	end
	local humanoid = Profiles.humanoid(player)
	local taken: SavedWeapon = {
		Attributes = item:GetAttributes(),
		Mag = if humanoid then (humanoid:GetAttribute("Mag" .. slot) :: number? or 0) else record.Mag,
		Reserve = if humanoid then (humanoid:GetAttribute("Res" .. slot) :: number? or 0) else record.Reserve,
	}
	item:Destroy()
	saved[player][slot] = nil
	if humanoid and humanoid:GetAttribute("Slot") == slot then
		humanoid:SetAttribute("Slot", 1)
	end
	return taken
end

function Profiles.restoreWeapon(player: Player, id: string, from: SavedWeapon)
	if not Profiles.giveWeapon(player, id) then
		return
	end
	local item = Profiles.loadout(player):FindFirstChild(id) :: Instance
	for name, value in from.Attributes do
		item:SetAttribute(name, value)
	end
	local slot = WeaponConfig.Weapons[id].Slot
	saved[player][slot] = { Mag = from.Mag, Reserve = from.Reserve }
	local humanoid = Profiles.humanoid(player)
	if humanoid then
		humanoid:SetAttribute("Mag" .. slot, from.Mag)
		humanoid:SetAttribute("Res" .. slot, from.Reserve)
	end
end

-- Equipo exacto (lo usan el lobby, con todo gratis, y el arranque del viaje).
function Profiles.setWeapons(player: Player, ids: { string }, freeAmmo: boolean)
	Profiles.loadout(player):ClearAllChildren()
	saved[player] = {}
	player:SetAttribute("FreeAmmo", freeAmmo)
	for _, id in ids do
		Profiles.giveWeapon(player, id)
	end
end

function Profiles.addAmmo(player: Player, id: string, amount: number): boolean
	local item = Profiles.loadout(player):FindFirstChild(id)
	if not item then
		return false
	end
	local stats = WeaponStats.resolve(id, item)
	if stats.InfiniteReserve then
		return false
	end
	local humanoid = Profiles.humanoid(player)
	local record = saved[player][stats.Slot]
	local current = if humanoid then (humanoid:GetAttribute("Res" .. stats.Slot) :: number? or 0) else record.Reserve
	if current >= stats.ReserveMax then
		return false
	end
	local total = math.min(current + amount, stats.ReserveMax)
	record.Reserve = total
	if humanoid then
		humanoid:SetAttribute("Res" .. stats.Slot, total)
	end
	return true
end

-- Al aparecer: vuelca la munición guardada en el nuevo Humanoid.
function Profiles.equipCharacter(player: Player, humanoid: Humanoid, slot: number?)
	for index in WeaponConfig.Order do
		local ammo = saved[player][index]
		humanoid:SetAttribute("Mag" .. index, if ammo then ammo.Mag else 0)
		humanoid:SetAttribute("Res" .. index, if ammo then ammo.Reserve else 0)
	end
	humanoid:SetAttribute("Slot", slot or 1)
end

-- Al morir: recuerda la munición (con el cargador lleno de lo que quedaba).
function Profiles.rememberAmmo(player: Player, humanoid: Humanoid)
	for index, id in WeaponConfig.Order do
		local record = saved[player] and saved[player][index]
		local item = player:FindFirstChild("Loadout") and Profiles.loadout(player):FindFirstChild(id)
		if record and item then
			local stats = WeaponStats.resolve(id, item)
			local mag = humanoid:GetAttribute("Mag" .. index) :: number? or 0
			local reserve = humanoid:GetAttribute("Res" .. index) :: number? or 0
			local refill = if stats.InfiniteReserve then stats.Mag - mag else math.min(stats.Mag - mag, reserve)
			record.Mag = mag + refill
			record.Reserve = if stats.InfiniteReserve then reserve else reserve - refill
		end
	end
end

function Profiles.coins(player: Player): number
	return player:GetAttribute("Coins") :: number? or 0
end

function Profiles.addCoins(player: Player, amount: number, at: Vector3?)
	if amount <= 0 then
		return
	end
	player:SetAttribute("Coins", Profiles.coins(player) + math.floor(amount))
	Net.event("Reward"):FireClient(player, "Coins", math.floor(amount), at)
end

function Profiles.spend(player: Player, amount: number): boolean
	local coins = Profiles.coins(player)
	if amount < 0 or coins < amount then
		return false
	end
	player:SetAttribute("Coins", coins - amount)
	return true
end

function Profiles.heal(player: Player, amount: number): boolean
	local humanoid = Profiles.humanoid(player)
	if not humanoid or humanoid.Health <= 0 or humanoid.Health >= humanoid.MaxHealth then
		return false
	end
	humanoid.Health = math.min(humanoid.Health + amount, humanoid.MaxHealth)
	return true
end

function Profiles.setArmor(player: Player, amount: number)
	player:SetAttribute("Armor", amount)
	player:SetAttribute("ArmorMax", amount)
end

-- Armas de la tienda del lobby: quien las tiene las lleva desde el comienzo de cada partida.
function Profiles.syncPaid(player: Player)
	if not saved[player] then
		return
	end
	for id, def in WeaponConfig.Weapons do
		if not def.Pass then
			continue
		end
		if player:GetAttribute("Owns_" .. def.Pass) == true then
			Profiles.giveWeapon(player, id)
		elseif Profiles.has(player, id) then
			Profiles.takeWeapon(player, id)
		end
	end
end

-- Comienzo de un viaje: equipo básico y bolsillos casi vacíos.
function Profiles.beginVoyage(player: Player)
	player:SetAttribute("InVoyage", true)
	player:SetAttribute("Coins", GameConfig.StartingCoins)
	player:SetAttribute("CarryFuel", 0)
	Profiles.setArmor(player, 0)
	Profiles.setWeapons(player, GameConfig.StartingWeapons, false)
	Profiles.syncPaid(player)
end

-- Lobby: las 6 armas con balas infinitas para probarlas.
function Profiles.enterLobby(player: Player)
	player:SetAttribute("InVoyage", false)
	player:SetAttribute("CrewId", 0)
	player:SetAttribute("Coins", 0)
	player:SetAttribute("CarryFuel", 0)
	Profiles.setArmor(player, 0)
	local all: { string } = {}
	for _, id in WeaponConfig.Order do
		if not WeaponConfig.Weapons[id].Pass then
			table.insert(all, id)
		end
	end
	Profiles.setWeapons(player, all, true)
	Profiles.syncPaid(player)
end

return Profiles
