--!strict
-- Lo que lleva cada jugador: monedas, armas, chaleco.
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

local Profiles = {}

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

-- ¿Es quien creó el juego? (o quien manda en el grupo que lo publicó). Al entrar se apunta: para lo demás, isCreator.
function Profiles.madeGame(player: Player): boolean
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

-- Quien es dueño del juego lo tiene todo gratis y, al zarpar, también todas las armas. En el lobby llega como todo el mundo.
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
	Profiles.syncPaid(player)
end

function Profiles.setup(player: Player)
	local loadout = Instance.new("Folder")
	loadout.Name = "Loadout"
	loadout.Parent = player
	player:SetAttribute("Coins", 0)
	player:SetAttribute("Armor", 0)
	player:SetAttribute("ArmorMax", 0)
	player:SetAttribute("InVoyage", false)
	player:SetAttribute("CrewId", 0)
	local creator = if Profiles.madeGame(player) then true else nil -- lo último: puede tardar
	player:SetAttribute("Admin", creator)
	player:SetAttribute("Owner", creator)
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
	local humanoid = Profiles.humanoid(player)
	if humanoid and def.Mag > 0 then
		humanoid:SetAttribute("Mag" .. def.Slot, def.Mag)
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
	local humanoid = Profiles.humanoid(player)
	if humanoid and humanoid:GetAttribute("Slot") == slot then
		humanoid:SetAttribute("Slot", WeaponStats.slotOf(WeaponConfig.Starter))
	end
end

-- Equipo exacto: al llegar al lobby y al empezar cada viaje. Lo que llevara, fuera.
function Profiles.setWeapons(player: Player, ids: { string })
	Profiles.loadout(player):ClearAllChildren()
	for _, id in ids do
		Profiles.giveWeapon(player, id)
	end
end

-- Al aparecer: todos los cargadores llenos y, en la mano, el arma que llevaba si aún es suya (la del campo de tiro es prestada).
function Profiles.equipCharacter(player: Player, humanoid: Humanoid, slot: number?)
	for index, id in WeaponConfig.Order do
		if WeaponConfig.Weapons[id].Mag > 0 then
			local item = Profiles.loadout(player):FindFirstChild(id)
			humanoid:SetAttribute("Mag" .. index, WeaponStats.resolve(id, item).Mag)
		end
	end
	local id = if slot then WeaponConfig.Order[slot] else nil
	humanoid:SetAttribute(
		"Slot",
		if id and Profiles.has(player, id) then slot else WeaponStats.slotOf(WeaponConfig.Starter)
	)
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
	if not player:FindFirstChild("Loadout") then
		return
	end
	local everything = Profiles.isOwner(player) and player:GetAttribute("InVoyage") == true
	for _, id in WeaponConfig.Order do
		local pass = passes[id]
		local paid = pass ~= nil and (everything or player:GetAttribute(pass) == true)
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

-- Corazón de jefe: más vida máxima hasta que acabe el viaje, y también la llena. Uno por isla: en las pruebas, al saltar de una a
-- otra los cofres vuelven a llenarse, pero ese ya no se repite. Devuelve si se lo ha llevado.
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
	Profiles.setWeapons(player, { WeaponConfig.Starter })
	Profiles.syncPaid(player)
end

-- Lobby: la pistola, lo que haya pagado y lo que le hayan regalado. Lo ganado o comprado en un viaje se queda en ese viaje.
-- Las demás las coge quien quiera probarlas, en el campo de tiro (Practice), y son suyas hasta zarpar.
function Profiles.enterLobby(player: Player)
	player:SetAttribute("InVoyage", false)
	player:SetAttribute("CrewId", 0)
	player:SetAttribute("Coins", 0)
	player:SetAttribute("Hearts", 0)
	Profiles.setArmor(player, 0)
	Profiles.setWeapons(player, { WeaponConfig.Starter })
	Profiles.syncPaid(player)
end

return Profiles
