--!strict
-- Lo que lleva cada jugador: monedas, armas, munición, chaleco.
-- De momento vive solo durante la sesión. Cuando toque guardar, este es el único sitio que cambiar
-- (clave recomendada para DataStore: "User_" .. player.UserId).
local GroupService = game:GetService("GroupService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local LobbyShopConfig = require(ReplicatedStorage.Shared.Config.LobbyShopConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local UpgradeConfig = require(ReplicatedStorage.Shared.Config.UpgradeConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local WeaponStats = require(ReplicatedStorage.Shared.WeaponStats)

export type Ammo = { [number]: { Mag: number, Reserve: number } }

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

-- ¿Es quien creó el juego? (o quien manda en el grupo que lo publicó)
local function ownsGame(player: Player): boolean
	if game.CreatorId <= 0 then
		return RunService:IsStudio() -- archivo sin publicar: quien lo prueba es quien lo hace
	elseif game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, membership: any = pcall(function()
		return GroupService:GetRolesInGroupAsync(player.UserId, game.CreatorId)
	end)
	for _, role in if ok then membership.Roles else {} do
		if role.Rank == 255 then
			return true
		end
	end
	return false
end

-- Quien es dueño del juego lo tiene todo gratis y desde el principio.
function Profiles.isOwner(player: Player): boolean
	return player:GetAttribute("Owner") == true
end

-- Puede regalar armas (Gifts). Aparte del modo dueño, que en Studio se apaga para probar.
function Profiles.isCreator(player: Player): boolean
	return player:GetAttribute("Admin") == true
end

-- Activar o quitar el modo dueño (en Studio, para probar el juego como lo juega todo el mundo).
function Profiles.setOwner(player: Player, on: boolean)
	player:SetAttribute("Owner", if on then true else nil)
	if player:GetAttribute("InVoyage") then
		player:SetAttribute("FreeAmmo", on)
		Profiles.syncPaid(player)
	end
end

function Profiles.setup(player: Player)
	local loadout = Instance.new("Folder")
	loadout.Name = "Loadout"
	loadout.Parent = player
	saved[player] = {}
	player:SetAttribute("Coins", 0)
	player:SetAttribute("Armor", 0)
	player:SetAttribute("ArmorMax", 0)
	player:SetAttribute("InVoyage", false)
	player:SetAttribute("FreeAmmo", false)
	player:SetAttribute("CrewId", 0)
	local creator = if ownsGame(player) then true else nil -- lo último: puede tardar
	player:SetAttribute("Admin", creator)
	player:SetAttribute("Owner", creator)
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
	if humanoid and def.Mag > 0 then
		humanoid:SetAttribute("Mag" .. def.Slot, ammo.Mag)
		humanoid:SetAttribute("Res" .. def.Slot, ammo.Reserve)
	end
	item.Parent = Profiles.loadout(player)
	return true
end

function Profiles.removeWeapon(player: Player, id: string)
	local item = Profiles.loadout(player):FindFirstChild(id)
	if not item then
		return
	end
	local slot = WeaponConfig.Weapons[id].Slot
	item:Destroy()
	saved[player][slot] = nil
	local humanoid = Profiles.humanoid(player)
	if humanoid and humanoid:GetAttribute("Slot") == slot then
		humanoid:SetAttribute("Slot", WeaponStats.slotOf(WeaponConfig.Starter))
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
	for index, id in WeaponConfig.Order do
		if WeaponConfig.Weapons[id].Mag > 0 then
			local ammo = saved[player][index]
			humanoid:SetAttribute("Mag" .. index, if ammo then ammo.Mag else 0)
			humanoid:SetAttribute("Res" .. index, if ammo then ammo.Reserve else 0)
		end
	end
	-- El arma que llevaba, si aún es suya (la del lobby puede ser prestada).
	local id = if slot then WeaponConfig.Order[slot] else nil
	humanoid:SetAttribute(
		"Slot",
		if id and Profiles.has(player, id) then slot else WeaponStats.slotOf(WeaponConfig.Starter)
	)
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

-- Devuelve cuánta vida recuperó.
function Profiles.heal(player: Player, amount: number): number
	local humanoid = Profiles.humanoid(player)
	if not humanoid or humanoid.Health <= 0 then
		return 0
	end
	local healed = math.min(amount, humanoid.MaxHealth - humanoid.Health)
	if healed > 0 then
		humanoid.Health += healed
	end
	return math.max(healed, 0)
end

function Profiles.setArmor(player: Player, amount: number)
	player:SetAttribute("Armor", amount)
	player:SetAttribute("ArmorMax", amount)
end

local passes: { [string]: string } = {} -- de cada arma que se vende en el lobby, el atributo de quien la pagó
for _, entry in LobbyShopConfig.Items do
	passes[entry.Weapon] = "Owns_" .. entry.Id
end

-- Armas que se llevan desde el comienzo de cada partida: las pagadas en la tienda del lobby (LobbyShop) y las que
-- regala quien creó el juego (Gifts).
-- Las marca con Paid: si dejan de ser suyas se le quitan esas, y no las que compró o ganó en el viaje.
function Profiles.syncPaid(player: Player)
	if not saved[player] then
		return
	end
	for _, id in WeaponConfig.Order do
		local pass = passes[id]
		local paid = pass ~= nil and (Profiles.isOwner(player) or player:GetAttribute(pass) == true)
		local item = Profiles.loadout(player):FindFirstChild(id)
		if paid or player:GetAttribute("Gift_" .. id) ~= nil then
			if Profiles.giveWeapon(player, id) then
				(Profiles.loadout(player):FindFirstChild(id) :: Instance):SetAttribute("Paid", true)
			end
		elseif item and item:GetAttribute("Paid") == true then
			Profiles.removeWeapon(player, id)
		end
	end
end

-- La que sale de un cofre es suya hasta acabar el viaje, aunque ya la llevara por un regalo que se acaba antes.
-- Devuelve false si ya la tenía.
function Profiles.earnWeapon(player: Player, id: string): boolean
	if Profiles.giveWeapon(player, id) then
		return true
	end
	(Profiles.loadout(player):FindFirstChild(id) :: Instance):SetAttribute("Paid", nil)
	return false
end

local function bestVest(): number
	local best = 0
	for _, item in ShopConfig.Shops.blindajes.Items do
		best = math.max(best, item.Armor or 0)
	end
	return best
end

-- Corazón de jefe: más vida máxima hasta que acabe el viaje, y también la llena. Uno por isla: tras un naufragio los cofres
-- vuelven a llenarse, pero ese ya no se repite. Devuelve si se lo ha llevado.
local hearts: { [Player]: { [string]: boolean } } = {}
function Profiles.addHeart(player: Player, amount: number, stopId: string): boolean
	local had = hearts[player] or {}
	if had[stopId] then
		return false
	end
	had[stopId] = true
	hearts[player] = had
	player:SetAttribute("Hearts", (player:GetAttribute("Hearts") :: number? or 0) + amount)
	local humanoid = Profiles.humanoid(player)
	if humanoid then
		humanoid.MaxHealth += amount
		if humanoid.Health > 0 then
			humanoid.Health += amount
		end
	end
	return true
end

-- Comienzo de un viaje: la pistola, lo que haya pagado o le hayan regalado y los bolsillos casi vacíos.
function Profiles.beginVoyage(player: Player)
	local owner = Profiles.isOwner(player)
	player:SetAttribute("InVoyage", true)
	player:SetAttribute("Hearts", 0)
	hearts[player] = nil
	player:SetAttribute("Coins", GameConfig.StartingCoins)
	Profiles.setArmor(player, if owner then bestVest() else 0)
	Profiles.setWeapons(player, { WeaponConfig.Starter }, owner)
	Profiles.syncPaid(player)
end

-- Lobby: todas las armas que se venden, prestadas y con balas infinitas, para probarlas antes de comprarlas.
-- Los premios de los cofres (Prize) no se enseñan: que sean una sorpresa.
local lent: { string } = {}
for _, id in WeaponConfig.Order do
	if not WeaponConfig.Weapons[id].Prize then
		table.insert(lent, id)
	end
end

function Profiles.enterLobby(player: Player)
	player:SetAttribute("InVoyage", false)
	player:SetAttribute("CrewId", 0)
	player:SetAttribute("Coins", 0)
	player:SetAttribute("Hearts", 0)
	Profiles.setArmor(player, 0)
	Profiles.setWeapons(player, lent, true)
	Profiles.syncPaid(player) -- un premio regalado sí se lleva aquí
end

return Profiles
