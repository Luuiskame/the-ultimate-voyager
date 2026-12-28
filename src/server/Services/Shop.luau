--!strict
-- Compras en las ciudades. El cliente solo pide; aquí se comprueba todo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Boat = require(script.Parent.Boat)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)

type Item = ShopConfig.Item

local Shop = {}
-- Los mostradores de cada tienda: uno por ciudad.
local counters: { [string]: { BasePart } } = {}
local REACH = 30

local function crew(): { Player }
	local list: { Player } = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InVoyage") then
			table.insert(list, player)
		end
	end
	return list
end

local function reply(player: Player, ok: boolean, text: string)
	Net.event("ShopResult"):FireClient(player, ok, text)
end

-- Precio actual de una compra en grupo (nil = ya está al máximo).
function Shop.sharedPrice(item: Item): number?
	local level = if item.Upgrade then Boat.upgradeLevel(item.Upgrade) else 0
	return ShopConfig.sharedPrice(item, level, State.get("PriceCrew") or 1)
end

-- Compras individuales: devuelven nil si todo bien o el motivo si no se puede.
local buy: { [string]: (Player, Item) -> string? } = {}

function buy.Weapon(player: Player, item: Item): string?
	if Profiles.has(player, item.Weapon :: string) then
		return "Ya tienes esa arma"
	elseif (item.Checkpoint or 0) > (State.get("Checkpoint") or 0) then
		return "Esa se vende en un puerto de más adelante"
	end
	return nil
end

function buy.Ammo(player: Player, item: Item): string?
	local id = item.Weapon :: string
	if not Profiles.has(player, id) then
		return `Te falta el arma: {WeaponConfig.Weapons[id].Name}`
	end
	local humanoid = Profiles.humanoid(player)
	local def = WeaponConfig.Weapons[id]
	if humanoid and (humanoid:GetAttribute("Res" .. def.Slot) :: number? or 0) >= def.ReserveMax then
		return "No te cabe más munición"
	end
	return nil
end

function buy.Heal(player: Player): string?
	local humanoid = Profiles.humanoid(player)
	if humanoid and humanoid.Health >= humanoid.MaxHealth then
		return "¡Estás en plena forma!"
	end
	return nil
end

function buy.Vest(player: Player, item: Item): string?
	if (player:GetAttribute("Armor") :: number? or 0) >= (item.Armor or 0) then
		return "Tu chaleco es igual o mejor"
	end
	return nil
end

function buy.Fuel(): string?
	if Boat.number("Fuel") >= Boat.number("FuelMax") - 1 then
		return "El tanque está lleno"
	end
	return nil
end

local function deliver(player: Player, item: Item)
	if item.Kind == "Weapon" then
		Profiles.giveWeapon(player, item.Weapon :: string)
		Net.event("Reward"):FireClient(player, "Weapon", item.Weapon)
	elseif item.Kind == "Ammo" then
		Profiles.addAmmo(player, item.Weapon :: string, WeaponConfig.Weapons[item.Weapon :: string].AmmoPack)
	elseif item.Kind == "Heal" then
		Profiles.heal(player, 1000)
	elseif item.Kind == "Vest" then
		Profiles.setArmor(player, item.Armor :: number)
	elseif item.Kind == "Fuel" then
		Boat.addFuel(item.Amount :: number)
	end
end

local function complete(item: Item)
	State.Shared:SetAttribute(item.Id, 0)
	if item.Kind == "BoatUpgrade" then
		Boat.applyUpgrade(item.Upgrade :: string)
	end
	State.noticeAll(crew(), `¡La tripulación consiguió: {item.Name}!`, "Good")
	local position = Boat.position()
	if position then
		Net.event("FxEvent"):FireAllClients("Upgrade", position)
	end
end

-- Si alguien se va, los precios bajan: lo que ya estuviera pagado se entrega.
function Shop.settle()
	for id, entry in ShopConfig.ItemsById do
		local paid = State.Shared:GetAttribute(id) :: number? or 0
		local price = if paid > 0 then Shop.sharedPrice(entry.Item) else nil
		if price and paid >= price then
			complete(entry.Item)
		end
	end
end

-- Compras de la tripulación: cada quien aporta lo que quiera hasta completar el precio.
local function contribute(player: Player, item: Item, wanted: number)
	local price = Shop.sharedPrice(item)
	if not price then
		reply(player, false, "Ya está al máximo")
		return
	end
	if Profiles.isOwner(player) then
		reply(player, true, `¡Listo! {item.Name}`)
		complete(item)
		return
	end
	local paid = State.Shared:GetAttribute(item.Id) :: number? or 0
	local amount = math.min(math.floor(wanted), price - paid, Profiles.coins(player))
	if amount <= 0 then
		reply(player, false, "No tienes monedas suficientes")
		return
	end
	if not Profiles.spend(player, amount) then
		return
	end
	paid += amount
	if paid < price then
		State.Shared:SetAttribute(item.Id, paid)
		reply(player, true, `Aportaste {amount}. Faltan {price - paid}`)
		State.noticeAll(crew(), `{player.DisplayName} aportó {amount} para: {item.Name}`, "Info")
		return
	end
	reply(player, true, `¡Listo! {item.Name}`)
	complete(item)
end

local function atCounter(shopId: string, position: Vector3): boolean
	for _, counter in counters[shopId] or {} do
		if (counter.Position - position).Magnitude <= REACH then
			return true
		end
	end
	return false
end

local function onBuy(player: Player, itemId: any, amount: any)
	local entry = if type(itemId) == "string" then ShopConfig.ItemsById[itemId] else nil
	local root = Profiles.root(player)
	if not entry or not root or not Profiles.isAlive(player) or not player:GetAttribute("InVoyage") then
		return
	end
	if not atCounter(entry.Shop, root.Position) then
		reply(player, false, "Acércate al mostrador")
		return
	end
	local item = entry.Item
	if item.Shared then
		if type(amount) == "number" and amount == amount and amount > 0 then
			contribute(player, item, amount)
		end
		return
	end
	local problem = buy[item.Kind](player, item)
	if problem then
		reply(player, false, problem)
		return
	end
	-- Para quien es dueño del juego, todo es gratis.
	local price = if Profiles.isOwner(player) then 0 else item.Price
	if not Profiles.spend(player, price) then
		reply(player, false, `Te faltan {price - Profiles.coins(player)} monedas`)
		return
	end
	deliver(player, item)
	reply(player, true, item.Done or `¡{item.Name}!`)
end

function Shop.register(shopId: string, counter: BasePart)
	counters[shopId] = counters[shopId] or {}
	table.insert(counters[shopId], counter)
	local prompt = counter:FindFirstChild("AbrirTienda") :: ProximityPrompt?
	if prompt then
		prompt.Triggered:Connect(function(player)
			if player:GetAttribute("InVoyage") and Profiles.isAlive(player) then
				Net.event("ShopOpen"):FireClient(player, shopId)
			end
		end)
	end
end

function Shop.resetContributions()
	for name in State.Shared:GetAttributes() do
		State.Shared:SetAttribute(name, nil)
	end
end

function Shop.start()
	Net.event("ShopBuy").OnServerEvent:Connect(onBuy)
end

return Shop
