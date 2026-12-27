--!strict
-- La bolsa (curaciones) y todo lo que se suelta en el suelo: objetos, armas y barriles.
--
-- Lo soltado es un dato, no un modelo: un Configuration en State.Drops con qué es y dónde está. Si cayó
-- en cubierta, la posición es relativa al barco y viaja con él. Dibujarlo es cosa del cliente
-- (View/DropView). Se recoge al pasar por encima.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bag = require(ReplicatedStorage.Shared.Bag)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Boat = require(script.Parent.Boat)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)

type Drop = {
	Holder: Configuration,
	Kind: string, -- "Item" | "Weapon" | "Fuel"
	Id: string,
	Count: number,
	Weapon: Profiles.SavedWeapon?,
	At: Vector3, -- local al barco si OnBoat
	OnBoat: boolean,
	By: Player?, -- quien lo soltó: hasta que se aparte no lo recoge otra vez
	Since: number,
}

local Items = {}

local drops: { Drop } = {}
local nextDrop = 0
local warned: { [Player]: number } = {}

local function write(player: Player, index: number, id: string?, count: number)
	local folder = player:FindFirstChild(Bag.NAME)
	if folder then
		folder:SetAttribute("S" .. index, if id and count > 0 then `{id}:{count}` else nil)
	end
end

local function warnOnce(player: Player, text: string)
	if os.clock() > (warned[player] or 0) then
		warned[player] = os.clock() + 4
		State.notice(player, text, "Error")
	end
end

-- Deja la bolsa con lo que se empieza un viaje, o vacía.
function Items.reset(player: Player, starting: boolean)
	local folder = player:FindFirstChild(Bag.NAME)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = Bag.NAME
		folder.Parent = player
	end
	for index = 1, ItemConfig.Slots do
		local entry = if starting then ItemConfig.Starting[index] else nil
		write(player, index, if entry then entry.Id else nil, if entry then entry.Count else 0)
	end
end

-- Mete en la bolsa todo lo que quepa. Devuelve cuántos cupieron.
function Items.give(player: Player, id: string, count: number): number
	local left = count
	-- Primero completa los montones que ya hay; luego estrena un hueco.
	for _, fresh in { false, true } do
		for index = 1, ItemConfig.Slots do
			local has, amount = Bag.slot(player, index)
			if left > 0 and (if fresh then has == nil else has == id) then
				local added = math.min(ItemConfig.Stack - amount, left)
				write(player, index, id, amount + added)
				left -= added
			end
		end
	end
	return count - left
end

-- `slot` nil = el primero de la bolsa.
local function use(player: Player, slot: number?)
	local index = slot or Bag.first(player)
	if not index then
		warnOnce(player, "No llevas nada para curarte")
		return
	end
	local id, count = Bag.slot(player, index)
	if not id then
		return
	end
	local now = Workspace:GetServerTimeNow()
	if now < (player:GetAttribute("HealReady") :: number? or 0) then
		return
	end
	local item = ItemConfig.Items[id]
	if not Profiles.heal(player, item.Heal) then
		warnOnce(player, "¡Estás en plena forma!")
		return
	end
	player:SetAttribute("HealReady", now + ItemConfig.Cooldown)
	write(player, index, id, count - 1)
	Net.event("Reward"):FireClient(player, "Healed", item.Heal)
end

-- Suelo ------------------------------------------------------------------------------------------

local function removeDrop(index: number)
	drops[index].Holder:Destroy()
	table.remove(drops, index)
end

local function place(kind: string, id: string, count: number, at: Vector3, onBoat: boolean, by: Player?): Drop
	if #drops >= ItemConfig.MaxDropped then
		removeDrop(1)
	end
	nextDrop += 1
	local holder = Instance.new("Configuration")
	holder.Name = tostring(nextDrop)
	holder:SetAttribute("Kind", kind)
	holder:SetAttribute("Item", id)
	holder:SetAttribute("Count", count)
	holder:SetAttribute("At", at)
	holder:SetAttribute("OnBoat", onBoat)
	holder.Parent = State.Drops
	local drop: Drop = {
		Holder = holder,
		Kind = kind,
		Id = id,
		Count = count,
		Weapon = nil,
		At = at,
		OnBoat = onBoat,
		By = by,
		Since = os.clock(),
	}
	table.insert(drops, drop)
	return drop
end

-- Dónde caería algo soltado desde `from`: nil si ahí solo hay agua.
local function landing(from: Vector3): (Vector3?, boolean)
	local hit = Workspace:Raycast(from + Vector3.yAxis * 2, Vector3.yAxis * -34, SimWorld.groundParams)
	if not hit or hit.Position.Y < RouteConfig.WaterLevel then
		return nil, false
	end
	local model, root = Boat.Model, Boat.Root
	if model and root and hit.Instance:IsDescendantOf(model) then
		return root.CFrame:PointToObjectSpace(hit.Position), true
	end
	return hit.Position, false
end

-- Algo que suelta un bicho y no cupo en ninguna bolsa.
function Items.spill(id: string, position: Vector3)
	local at, onBoat = landing(position)
	if at then
		place("Item", id, 1, at, onBoat, nil)
	end
end

local function drop(player: Player, kind: any, what: any)
	local root = Profiles.root(player)
	if not root then
		return
	end
	local look = root.CFrame.LookVector
	local ahead = Vector3.new(look.X, 0, look.Z)
	local at, onBoat = landing(root.Position + (if ahead.Magnitude > 0.05 then ahead.Unit else Vector3.zero) * 6)
	if not at then
		at, onBoat = landing(root.Position)
	end
	if not at then
		warnOnce(player, "Aquí se hundiría: suéltalo en tierra o en el barco")
		return
	end
	if kind == "Item" and type(what) == "number" then
		local id, count = Bag.slot(player, what)
		if id then
			write(player, what, id, count - 1)
			place("Item", id, 1, at, onBoat, player)
		end
	elseif kind == "Weapon" and type(what) == "string" then
		local def = WeaponConfig.Weapons[what]
		if not def or def.Pass or table.find(GameConfig.StartingWeapons, what) then
			warnOnce(player, "Esa arma va siempre contigo")
			return
		end
		local saved = Profiles.takeWeapon(player, what)
		if saved then
			place("Weapon", what, 1, at, onBoat, player).Weapon = saved
		end
	elseif kind == "Fuel" then
		local carried = player:GetAttribute("CarryFuel") :: number? or 0
		if carried > 0 then
			player:SetAttribute("CarryFuel", carried - 1)
			place("Fuel", "", 1, at, onBoat, player)
		end
	end
end

-- Intenta que `player` recoja algo. Devuelve si se lo llevó.
local function pick(player: Player, item: Drop): boolean
	if item.Kind == "Item" then
		if Items.give(player, item.Id, item.Count) == 0 then
			warnOnce(player, "Tu bolsa está llena")
			return false
		end
		Net.event("Reward"):FireClient(player, "Item", item.Id)
		return true
	elseif item.Kind == "Weapon" then
		if Profiles.has(player, item.Id) or not item.Weapon then
			return false
		end
		Profiles.restoreWeapon(player, item.Id, item.Weapon)
		Net.event("Reward"):FireClient(player, "Weapon", item.Id)
		return true
	end
	local carried = player:GetAttribute("CarryFuel") :: number? or 0
	local full = item.OnBoat and Boat.number("Fuel") >= Boat.number("FuelMax") - 1
	if carried >= GameConfig.Pickups.MaxCarriedFuel or full then
		return false -- en cubierta y con el tanque lleno, el barril se queda de reserva
	end
	player:SetAttribute("CarryFuel", carried + 1)
	Net.event("Reward"):FireClient(player, "Barrel", carried + 1)
	return true
end

local function step()
	local boat = Boat.Root
	for index = #drops, 1, -1 do
		local item = drops[index]
		local lost = item.OnBoat and not boat
		if lost or os.clock() - item.Since > ItemConfig.Lifetime and not item.OnBoat then
			removeDrop(index)
			continue
		end
		local position = if item.OnBoat and boat then boat.CFrame:PointToWorldSpace(item.At) else item.At
		for _, player in Players:GetPlayers() do
			local root = Profiles.root(player)
			if not root or not player:GetAttribute("InVoyage") or not Profiles.isAlive(player) then
				continue
			end
			local distance = (root.Position - Vector3.yAxis * 2.5 - position).Magnitude
			if item.By == player then
				-- Quien lo soltó primero tiene que apartarse.
				if distance > ItemConfig.PickupRadius + 3 and os.clock() - item.Since > ItemConfig.PickupDelay then
					item.By = nil
				end
				continue
			end
			if distance < ItemConfig.PickupRadius and pick(player, item) then
				removeDrop(index)
				break
			end
		end
	end
end

function Items.clearDrops()
	for index = #drops, 1, -1 do
		removeDrop(index)
	end
end

local function slotIndex(value: any): number?
	if type(value) ~= "number" or value ~= value then
		return nil
	end
	local index = math.floor(value)
	return if index >= 1 and index <= ItemConfig.Slots then index else nil
end

function Items.start()
	Net.event("ItemAction").OnServerEvent:Connect(function(player: Player, action: any, a: any, b: any)
		if not player:GetAttribute("InVoyage") or not Profiles.isAlive(player) then
			return
		end
		if action == "Use" then
			use(player, slotIndex(a))
		elseif action == "Swap" then
			local from, to = slotIndex(a), slotIndex(b)
			if from and to and from ~= to then
				local idA, countA = Bag.slot(player, from)
				local idB, countB = Bag.slot(player, to)
				if idA and idA == idB then
					-- El mismo objeto: se juntan en un montón.
					local moved = math.min(countA, ItemConfig.Stack - countB)
					countA, countB = countA - moved, countB + moved
					write(player, from, idA, countA)
					write(player, to, idB, countB)
				else
					write(player, from, idB, countB)
					write(player, to, idA, countA)
				end
			end
		elseif action == "Drop" then
			drop(player, a, if a == "Item" then slotIndex(b) else b)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		warned[player] = nil
		for _, item in drops do
			if item.By == player then
				item.By = nil
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.12)
			step()
		end
	end)
end

return Items
