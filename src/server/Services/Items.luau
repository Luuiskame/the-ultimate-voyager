--!strict
-- La bolsa (curaciones y barriles) y todo lo que hay en el suelo para llevarse a mano: lo que suelta la
-- gente y los barriles de las islas.
--
-- Lo del suelo es un dato, no un modelo: un Configuration en State.Drops con qué es y dónde está. Si está
-- en cubierta, la posición es relativa al barco y viaja con él. Dibujarlo es cosa del cliente
-- (View/DropView). Se recoge al pasar por encima, salvo lo que es Manual (ItemConfig): eso hay que pulsarlo.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bag = require(ReplicatedStorage.Shared.Bag)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Boat = require(script.Parent.Boat)
local Health = require(script.Parent.Health)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)

type Drop = {
	Holder: Configuration,
	Id: string,
	Count: number,
	At: Vector3, -- local al barco si OnBoat
	OnBoat: boolean,
	By: Player?, -- quien lo soltó: hasta que se aparte no lo recoge otra vez
	Since: number,
	Keep: boolean, -- ni caduca ni hace sitio a lo demás: los barriles y el botiquín
	Ration: { [Player]: boolean }?, -- del botiquín: quién se llevó ya su parte de esta fila
	Stop: string?, -- isla a la que pertenece
}

local Items = {}
-- Alguien quiere echar un barril en la caldera (lo atiende Loot).
Items.OnFuel = nil :: ((Player) -> ())?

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
		write(player, index, nil, 0)
	end
	if starting then
		for _, entry in ItemConfig.Starting do
			Items.give(player, entry.Id, entry.Count)
		end
		for _, entry in if Profiles.isOwner(player) then ItemConfig.Owner else {} do
			Items.give(player, entry.Id, entry.Count)
		end
	end
end

-- Mete en la bolsa todo lo que quepa. Devuelve cuántos cupieron.
function Items.give(player: Player, id: string, count: number): number
	local stack = ItemConfig.Items[id].Stack
	local left = count
	-- Primero completa los montones que ya hay; luego estrena un hueco.
	for _, fresh in { false, true } do
		for index = 1, ItemConfig.Slots do
			local has, amount = Bag.slot(player, index)
			if left > 0 and (if fresh then has == nil else has == id) then
				local added = math.min(stack - amount, left)
				write(player, index, id, amount + added)
				left -= added
			end
		end
	end
	return count - left
end

-- Saca de la bolsa hasta `count`. Devuelve cuántos sacó.
function Items.take(player: Player, id: string, count: number): number
	local total = 0
	for index = ItemConfig.Slots, 1, -1 do
		local has, amount = Bag.slot(player, index)
		if has == id and total < count then
			local taken = math.min(amount, count - total)
			write(player, index, id, amount - taken)
			total += taken
		end
	end
	return total
end

-- `slot` nil = la primera curación de la bolsa.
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
	local item = ItemConfig.Items[id]
	if item.Fuel then
		if Items.OnFuel then
			Items.OnFuel(player)
		end
		return
	end
	local now = Workspace:GetServerTimeNow()
	if now < (player:GetAttribute("HealReady") :: number? or 0) then
		return
	end
	local humanoid = Profiles.humanoid(player)
	if not humanoid or humanoid.Health >= humanoid.MaxHealth then
		warnOnce(player, "¡Estás en plena forma!")
		return
	end
	local healed = Profiles.heal(player, item.Heal)
	if item.Regen then
		Health.soothe(player, item.Regen.PerSecond, item.Regen.Time)
	end
	player:SetAttribute("HealReady", now + ItemConfig.Cooldown)
	write(player, index, id, count - 1)
	Net.event("Reward"):FireClient(player, "Healed", math.ceil(healed), id)
end

-- Suelo ------------------------------------------------------------------------------------------

local function removeDrop(index: number)
	drops[index].Holder:Destroy()
	table.remove(drops, index)
end

-- Si ya hay demasiadas cosas, la más vieja deja sitio.
local function makeRoom()
	local loose, oldest = 0, nil
	for index, item in drops do
		if not item.Keep then
			loose += 1
			oldest = oldest or index
		end
	end
	if oldest and loose >= ItemConfig.MaxDropped then
		removeDrop(oldest)
	end
end

-- Pone algo en el suelo, o en cubierta si `onBoat` (entonces `at` es local al barco).
local function put(id: string, count: number, at: Vector3, onBoat: boolean, by: Player?, stopId: string?): Drop
	makeRoom()
	nextDrop += 1
	local holder = Instance.new("Configuration")
	holder.Name = tostring(nextDrop)
	holder:SetAttribute("Item", id)
	holder:SetAttribute("Count", count)
	holder:SetAttribute("At", at)
	holder:SetAttribute("OnBoat", onBoat)
	holder.Parent = State.Drops
	local item: Drop = {
		Holder = holder,
		Id = id,
		Count = count,
		At = at,
		OnBoat = onBoat,
		By = by,
		Since = os.clock(),
		Keep = ItemConfig.Items[id].Manual == true,
		Ration = nil,
		Stop = stopId,
	}
	table.insert(drops, item)
	return item
end

function Items.place(id: string, count: number, at: Vector3, onBoat: boolean, by: Player?, stopId: string?)
	put(id, count, at, onBoat, by, stopId)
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

-- Algo que no cupo en ninguna bolsa.
function Items.spill(id: string, position: Vector3)
	local at, onBoat = landing(position)
	if at then
		Items.place(id, 1, at, onBoat, nil)
	end
end

-- Una tanda del botiquín: de cada cosa, una por persona, en filas hacia `ahead`. Durante un rato (ItemConfig.RationTime) nadie
-- puede llevarse la parte de otra persona.
function Items.supply(ids: { string }, from: Vector3, ahead: Vector3, people: number, stopId: string)
	local along = ahead:Cross(Vector3.yAxis)
	for row, id in ids do
		local ration: { [Player]: boolean } = {}
		for index = 1, people do
			local spot = from + along * (index - (people + 1) / 2) * 5 + ahead * (row - 1) * 5
			local at = landing(spot + Vector3.yAxis * 8)
			if at then
				local item = put(id, 1, at, false, nil, stopId)
				item.Keep, item.Ration = true, ration
			end
		end
	end
end

-- Suelta uno de lo que haya en ese hueco. Las armas no se sueltan: van siempre contigo.
local function drop(player: Player, slot: number)
	local root = Profiles.root(player)
	local id, count = Bag.slot(player, slot)
	if not root or not id then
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
	write(player, slot, id, count - 1)
	Items.place(id, 1, at, onBoat, player)
end

-- Al caer en combate, los barriles se quedan ahí.
function Items.dropAll(player: Player, id: string, position: Vector3)
	local count = Items.take(player, id, math.huge)
	for index = 1, count do
		Items.spill(id, position + Vector3.new((index - (count + 1) / 2) * 5, 0, 0))
	end
end

-- Intenta que `player` recoja algo. Devuelve si se lo llevó todo.
local function pick(player: Player, item: Drop): boolean
	local taken = Items.give(player, item.Id, item.Count)
	if taken == 0 then
		warnOnce(player, "Tu bolsa está llena: suelta algo para hacer sitio")
		return false
	end
	Net.event("Reward"):FireClient(player, "Item", item.Id)
	item.Count -= taken
	item.Holder:SetAttribute("Count", item.Count)
	return item.Count <= 0
end

local function worldPosition(item: Drop): Vector3
	local boat = Boat.Root
	return if item.OnBoat and boat then boat.CFrame:PointToWorldSpace(item.At) else item.At
end

local function feet(root: BasePart): Vector3
	return root.Position - Vector3.yAxis * 2.5
end

local function step()
	for index = #drops, 1, -1 do
		local item = drops[index]
		local lost = item.OnBoat and not Boat.Root
		if lost or os.clock() - item.Since > ItemConfig.Lifetime and not item.OnBoat and not item.Keep then
			removeDrop(index)
			continue
		end
		if ItemConfig.Items[item.Id].Manual then
			continue
		end
		local position = worldPosition(item)
		for _, player in Players:GetPlayers() do
			local root = Profiles.root(player)
			if not root or not player:GetAttribute("InVoyage") or not Profiles.isAlive(player) then
				continue
			end
			local ration = item.Ration
			if ration and ration[player] and os.clock() - item.Since < ItemConfig.RationTime then
				continue
			end
			local distance = (feet(root) - position).Magnitude
			if item.By == player then
				-- Quien lo soltó primero tiene que apartarse.
				if distance > ItemConfig.PickupRadius + 3 and os.clock() - item.Since > ItemConfig.PickupDelay then
					item.By = nil
				end
				continue
			end
			if distance < ItemConfig.PickupRadius and pick(player, item) then
				if ration then
					ration[player] = true
				end
				removeDrop(index)
				break
			end
		end
	end
end

-- Pulsó para recoger algo (lo que es Manual).
local function grab(player: Player, name: string)
	local root = Profiles.root(player)
	for index, item in drops do
		if item.Holder.Name == name and root then
			if not ItemConfig.Items[item.Id].Manual then
				return
			end
			local near = (feet(root) - worldPosition(item)).Magnitude < ItemConfig.ReachRadius
			if near and pick(player, item) then
				removeDrop(index)
			end
			return
		end
	end
end

-- El más cercano a `to` de los que hay en tierra dentro de ese círculo.
function Items.nearest(id: string, to: Vector3, center: Vector3, radius: number): Vector3?
	local best, distance = nil, math.huge
	for _, item in drops do
		if item.Id == id and not item.OnBoat and (item.At - center).Magnitude < radius then
			local d = (item.At - to).Magnitude
			if d < distance then
				best, distance = item.At, d
			end
		end
	end
	return best
end

-- Quita lo del suelo: lo de una isla o todo.
function Items.clearDrops(stopId: string?)
	for index = #drops, 1, -1 do
		if not stopId or drops[index].Stop == stopId then
			removeDrop(index)
		end
	end
end

local function slotIndex(value: any): number?
	if type(value) ~= "number" or value ~= value then
		return nil
	end
	local index = math.floor(value)
	return if index >= 1 and index <= ItemConfig.Slots then index else nil
end

local function swap(player: Player, from: number, to: number)
	local idA, countA = Bag.slot(player, from)
	local idB, countB = Bag.slot(player, to)
	if idA and idA == idB then
		-- El mismo objeto: se juntan en un montón.
		local moved = math.min(countA, ItemConfig.Items[idA].Stack - countB)
		write(player, from, idA, countA - moved)
		write(player, to, idB, countB + moved)
	else
		write(player, from, idB, countB)
		write(player, to, idA, countA)
	end
end

function Items.start()
	Net.event("ItemAction").OnServerEvent:Connect(function(player: Player, action: any, a: any, b: any)
		if not player:GetAttribute("InVoyage") or not Profiles.isAlive(player) then
			return
		end
		local first, second = slotIndex(a), slotIndex(b)
		if action == "Use" then
			use(player, first)
		elseif action == "Swap" and first and second and first ~= second then
			swap(player, first, second)
		elseif action == "Drop" and first then
			drop(player, first)
		elseif action == "Pick" and type(a) == "string" then
			grab(player, a)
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
