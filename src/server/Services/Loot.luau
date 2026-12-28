--!strict
-- Botín: cofres, lo que hay dentro de las casas, lo que sueltan los bichos y los barriles, que se cargan a
-- mano hasta la caldera (de llevarlos en la bolsa y del suelo se encarga Items).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bag = require(ReplicatedStorage.Shared.Bag)
local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local LootModels = require(ReplicatedStorage.Shared.LootModels)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local upper = require(ReplicatedStorage.Shared.Upper)
local Build = require(script.Parent.Parent.World.Build)
local Boat = require(script.Parent.Boat)
local Items = require(script.Parent.Items)
local Monsters = require(script.Parent.Monsters)
local Fight = require(script.Parent.Monsters.Fight)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)

local C = Build.Colors
local rgb = Color3.fromRGB
local RULES = GameConfig.Pickups
local HOUSES = GameConfig.HouseLoot

-- Guard = grupo del jefe que lo vigila; Keeper = cómo se llama.
type Chest = {
	Model: Model,
	Prompt: ProximityPrompt,
	Stop: string,
	Opened: boolean,
	Guard: string?,
	Keeper: string?,
}
-- Lo que espera dentro de una casa. Kind = "Coins", "Chest", "Ammo" o el id de una curación (ItemConfig).
-- Los barriles no están aquí: son cosas del suelo (Items).
type Find = { Model: Model, Position: Vector3, Stop: string, Kind: string }

local Loot = {}
Loot.FuelDelivered = 0 -- barriles entregados desde el último puerto (lo mira la historia)
Loot.OnChest = nil :: ((string) -> ())?

local folder = Instance.new("Folder")
folder.Name = "Botin"
folder.Parent = Workspace

-- Los que sacan en sus trucos los jefes del final (las marionetas y los piojitos). Los secuaces de los demás llevan apuntado a
-- su jefe (Chief, en Monsters/Fight).
local HELPERS = { Marionette = true, Louse = true }

local chests: { Chest } = {}
local finds: { Find } = {}
local emptied: { { Model: Model, Stop: string } } = {} -- cofrecitos ya abiertos
local warned: { [Player]: number } = {}

local function crew(): { Player }
	local list: { Player } = {}
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("InVoyage") then
			table.insert(list, player)
		end
	end
	return list
end

-- Las armas de esa persona que gastan munición. Ninguna, si dispara gratis: a ella no le sirve de nada.
local function guns(player: Player): { string }
	local list: { string } = {}
	if player:GetAttribute("FreeAmmo") == true then
		return list
	end
	for _, id in WeaponConfig.Order do
		if WeaponConfig.Weapons[id].AmmoPack > 0 and Profiles.has(player, id) then
			table.insert(list, id)
		end
	end
	return list
end

-- Munición para una de sus armas: `share` = qué parte de una caja de la armería. Devuelve si le cabía alguna bala. Cuando son
-- varias armas de golpe, `order` va contando: así sus rótulos y sus sonidos no salen todos a la vez.
local function load(player: Player, id: string, share: number, at: Vector3, order: number?): boolean
	if not Profiles.addAmmo(player, id, math.ceil(WeaponConfig.Weapons[id].AmmoPack * share)) then
		return false
	end
	local turn = order or 0
	task.delay(turn * 0.15, function()
		if player.Parent == Players then
			Net.event("Reward"):FireClient(player, "Ammo", id, at + Vector3.yAxis * (turn * 2))
		end
	end)
	return true
end

-- Aviso que no se repite mientras alguien siga parado encima.
local function warn(player: Player, text: string)
	if os.clock() > (warned[player] or 0) then
		warned[player] = os.clock() + 6
		State.notice(player, text, "Error")
	end
end

-- Columna de luz para verlo desde lejos.
local function beacon(parent: Instance, position: Vector3, color: Color3, height: number): BasePart
	return Build.post(parent, 0.8, height, CFrame.new(position), color, {
		Material = Enum.Material.Neon,
		Transparency = 0.8,
		CanCollide = false,
		CastShadow = false,
	})
end

-- Un barril más en el suelo de esa isla.
function Loot.barrel(position: Vector3, stopId: string)
	Items.place("barril", 1, position, false, nil, stopId)
end

-- Cofre de madera con herrajes. Devuelve el modelo, la caja y la tapa, que gira sobre su bisagra.
local function buildChest(cf: CFrame, scale: number): (Model, Part, Model)
	local s = scale
	local model = Build.model(folder, "Cofre")
	local wood = { Material = Enum.Material.WoodPlanks, CanCollide = s >= 1 } :: Build.Options
	local metal = { Material = Enum.Material.Metal, CanCollide = false } :: Build.Options
	local base = Build.part(model, Vector3.new(6, 2.8, 4) * s, cf * CFrame.new(0, 1.4 * s, 0), C.Wood, wood)
	model.PrimaryPart = base
	for _, x in { -2.75, 2.75 } do
		Build.part(model, Vector3.new(0.7, 3, 4.3) * s, cf * CFrame.new(x * s, 1.45 * s, 0), C.Iron, metal)
	end
	Build.part(model, Vector3.new(6.3, 0.5, 4.3) * s, cf * CFrame.new(0, 0.25 * s, 0), C.Rust, metal)
	-- Las monedas de dentro: un montón irregular
	for index, pile in { { -1.4, 0.2, 2.6 }, { 1.2, -0.1, 2.8 }, { 0, 0.4, 2.2 } } do
		Build.part(
			model,
			Vector3.new(pile[3], 0.9, pile[3]) * s,
			cf * CFrame.new(pile[1] * s, 2.6 * s, pile[2] * s) * CFrame.Angles(0.1, index * 0.9, 0.08),
			C.Yellow:Lerp(C.Rust, 0.12 * index),
			metal
		)
	end
	-- La tapa: dos tablones en ángulo, con sus herrajes y el cerrojo
	local lid = Build.model(model, "Tapa")
	local hinge = cf * CFrame.new(0, 2.85 * s, 2 * s)
	local plank = { Material = Enum.Material.WoodPlanks, CanCollide = false } :: Build.Options
	Build.part(lid, Vector3.new(6.2, 0.9, 4.2) * s, hinge * CFrame.new(0, 0.45 * s, -2 * s), C.WoodDark, plank)
	Build.part(lid, Vector3.new(6, 0.8, 2.8) * s, hinge * CFrame.new(0, 1.25 * s, -2 * s), C.Wood, plank)
	for _, x in { -2.75, 2.75 } do
		Build.part(lid, Vector3.new(0.74, 1, 4.4) * s, hinge * CFrame.new(x * s, 0.45 * s, -2 * s), C.Iron, metal)
		Build.part(lid, Vector3.new(0.74, 0.95, 3) * s, hinge * CFrame.new(x * s, 1.3 * s, -2 * s), C.Iron, metal)
	end
	Build.part(lid, Vector3.new(1.3, 1.5, 0.5) * s, hinge * CFrame.new(0, 0, -4.15 * s), C.Yellow, metal)
	lid.WorldPivot = hinge
	return model, base, lid
end

local function liftLid(model: Model)
	local lid = model:FindFirstChild("Tapa")
	if lid and lid:IsA("Model") then
		lid:PivotTo(lid:GetPivot() * CFrame.Angles(math.rad(-105), 0, 0))
	end
end

local function openChest(chest: Chest, player: Player, stop: RouteConfig.Stop)
	local info = stop.Chest
	if chest.Opened or not info then
		return
	end
	if chest.Guard and Monsters.countGroup(chest.Guard) > 0 then
		State.notice(player, `Está cerrado: lo vigila {chest.Keeper}`, "Error")
		return
	end
	chest.Opened = true
	chest.Prompt.Enabled = false
	liftLid(chest.Model)
	local column = chest.Model:FindFirstChild("Columna")
	if column then
		column:Destroy()
	end
	local position = chest.Model:GetPivot().Position
	Net.event("FxEvent"):FireAllClients("Chest", position)
	for _, member in crew() do
		Profiles.addCoins(member, info.Coins, position)
		if info.Heart and Profiles.addHeart(member, info.Heart, stop.Id) then
			Net.event("Reward"):FireClient(member, "Heart", info.Heart, position)
		end
		for _, gift in info.Items or {} do
			for _ = Items.give(member, gift.Id, gift.Count) + 1, gift.Count do
				Items.spill(gift.Id, position + Vector3.new(math.random(-6, 6), 2, math.random(4, 8)))
			end
			Net.event("Reward"):FireClient(member, "Item", gift.Id, position, gift.Count)
		end
		for order, id in if info.Ammo then guns(member) else {} do
			load(member, id, info.Ammo :: number, position, order)
		end
		if info.Weapon then
			local def = WeaponConfig.Weapons[info.Weapon]
			if Profiles.earnWeapon(member, info.Weapon) then
				Net.event("Reward"):FireClient(member, "Weapon", info.Weapon)
			else
				Profiles.addAmmo(member, info.Weapon, def.AmmoPack)
			end
		end
	end
	if Loot.OnChest then
		Loot.OnChest(stop.Id)
	end
end

-- Los jefes van en su propio grupo: vencerlos es opcional y abre el cofre.
function Loot.bossGroup(stopId: string): string
	return stopId .. "_Jefe"
end

local function chest(stop: RouteConfig.Stop)
	local info = stop.Chest :: any
	local position = Build.onGround(stop.Center.X + info.At.X, stop.Center.Z + info.At.Y)
	local toward = info.Face or stop.PierFrom
	local cf = CFrame.lookAt(position, Vector3.new(stop.Center.X + toward.X, position.Y, stop.Center.Z + toward.Y))
	local model, base = buildChest(cf, 1)
	beacon(model, position + Vector3.new(0, 3, 0), rgb(150, 100, 44), 70).Name = "Columna"
	Build.light(base, rgb(255, 208, 120), 20, 1)
	local prompt = Build.prompt(base, "Abrir", "Cofre", 11)

	local entry: Chest = {
		Model = model,
		Prompt = prompt,
		Stop = stop.Id,
		Opened = false,
		Guard = nil,
		Keeper = nil,
	}
	for _, group in stop.Monsters do
		if group.Boss then
			entry.Guard = Loot.bossGroup(stop.Id)
			entry.Keeper = MonsterConfig.Species[group.Species].Variants[1].Name
		end
	end
	prompt.Triggered:Connect(function(player)
		if player:GetAttribute("InVoyage") and Profiles.isAlive(player) then
			openChest(entry, player, stop)
		end
	end)
	table.insert(chests, entry)
end

-- Botín de las casas ---------------------------------------------------------------------------------

local NAMES = { Coins = "MONEDAS", Chest = "COFRE", Ammo = "MUNICIÓN" }

-- ¿Alguien de la tripulación lleva un arma que gaste munición?
local function usesAmmo(): boolean
	for _, player in crew() do
		if #guns(player) > 0 then
			return true
		end
	end
	return false
end

-- Qué hay en un sitio, según su peso. Si nadie puede usar munición, sale otra cosa.
local function pickKind(ammo: boolean): string
	local total = 0
	for kind, weight in HOUSES.Weights do
		total += if kind == "Ammo" and not ammo then 0 else weight
	end
	local roll = math.random() * total
	for kind, weight in HOUSES.Weights do
		roll -= if kind == "Ammo" and not ammo then 0 else weight
		if roll < 0 then
			return kind
		end
	end
	return "Coins"
end

local function furnish(stop: RouteConfig.Stop, houses: { { Vector3 } })
	local ammo = usesAmmo()
	for _, spots in houses do
		for index, spot in spots do
			local kind = pickKind(ammo)
			if index == 1 then
				kind = if math.random() < HOUSES.ChestChance then "Chest" else "Coins"
			end
			local item = ItemConfig.Items[kind]
			if item and item.Manual then
				Items.place(kind, 1, spot, false, nil, stop.Id)
				continue
			end
			local frame = CFrame.new(spot) * CFrame.Angles(0, math.random() * 6, 0)
			local model = if kind == "Chest" then (buildChest(frame, 0.6)) else LootModels.create(kind, frame, 1.25)
			model.Parent = folder
			Build.billboard(
				model:FindFirstChildWhichIsA("BasePart") :: BasePart,
				if item then upper(item.Name) else NAMES[kind],
				UDim2.new(2, 40, 0.32, 7),
				Vector3.new(0, 3, 0),
				50
			)
			table.insert(finds, { Model = model, Position = spot, Stop = stop.Id, Kind = kind })
		end
	end
end

-- Le toca a `player`, que está encima. Las monedas son para toda la tripulación. Devuelve si se lo llevó.
local function collect(player: Player, find: Find): boolean
	if find.Kind == "Coins" or find.Kind == "Chest" then
		local amount = if find.Kind == "Chest" then HOUSES.ChestCoins else HOUSES.Coins
		for _, member in crew() do
			Profiles.addCoins(member, amount, find.Position)
		end
		return true
	elseif find.Kind == "Ammo" then
		if player:GetAttribute("FreeAmmo") == true then
			return false -- con balas infinitas no le hace falta: se queda para los demás
		end
		local owned = guns(player)
		for _, id in owned do
			if load(player, id, HOUSES.AmmoShare, find.Position) then
				return true
			end
		end
		warn(player, if #owned > 0 then "No te cabe más munición" else "Munición: te falta un arma que la use")
		return false
	end
	if Items.give(player, find.Kind, 1) == 0 then
		warn(player, "Tu bolsa está llena")
		return false
	end
	Net.event("Reward"):FireClient(player, "Item", find.Kind, find.Position)
	return true
end

local function search(player: Player, position: Vector3)
	for index = #finds, 1, -1 do
		local find = finds[index]
		if (find.Position - position).Magnitude < HOUSES.Radius and collect(player, find) then
			table.remove(finds, index)
			if find.Kind == "Chest" then
				-- El cofre se queda ahí, abierto y vacío, hasta que se rellene la isla.
				liftLid(find.Model)
				Net.event("FxEvent"):FireAllClients("Chest", find.Position)
				table.insert(emptied, { Model = find.Model, Stop = find.Stop })
			else
				find.Model:Destroy()
			end
		end
	end
end

-- `houses` = sitios con botín de la isla, agrupados por casa.
function Loot.place(stop: RouteConfig.Stop, houses: { { Vector3 } })
	Loot.clear(stop.Id)
	for _, spot in stop.Fuel do
		Loot.barrel(Build.onGround(stop.Center.X + spot.X, stop.Center.Z + spot.Y), stop.Id)
	end
	if stop.Chest then
		chest(stop)
	end
	furnish(stop, houses)
end

local function sweep(list: { any }, stopId: string?)
	for index = #list, 1, -1 do
		if not stopId or list[index].Stop == stopId then
			list[index].Model:Destroy()
			table.remove(list, index)
		end
	end
end

function Loot.clear(stopId: string?)
	for _, list in { chests, finds, emptied } :: { any } do
		sweep(list, stopId)
	end
	Items.clearDrops(stopId)
end

-- El barril de esa isla que queda más cerca de `to`, también si alguien lo soltó por el camino.
function Loot.nearestBarrel(stop: RouteConfig.Stop, to: Vector3): Vector3?
	return Items.nearest("barril", to, stop.Center, stop.Radius + 60)
end

-- Echa en la caldera los barriles que lleve `player`, sin pasarse del tanque.
local function feed(player: Player)
	local root, boat = Profiles.root(player), Boat.Root
	if not root or not boat or not player:GetAttribute("InVoyage") or not Profiles.isAlive(player) then
		return
	end
	local carried = Bag.count(player, "barril")
	if carried == 0 then
		warn(player, "No llevas barriles: están en las islas")
		return
	elseif (boat.CFrame:PointToObjectSpace(root.Position) - BoatConfig.FuelTank).Magnitude > 16 then
		warn(player, "Llévalo hasta la caldera del barco")
		return
	end
	local missing = Boat.number("FuelMax") - Boat.number("Fuel")
	if missing < 1 then
		warn(player, "El tanque está lleno: guarda el barril para luego")
		return
	end
	local each = ItemConfig.Items.barril.Fuel :: number
	local used = Items.take(player, "barril", math.min(carried, math.ceil(missing / each)))
	Boat.addFuel(used * each)
	Loot.FuelDelivered += used
	Net.event("FxEvent"):FireAllClients("Fuel", root.Position, used * each)
end

-- Qué curación suelta un bicho: las más fuertes salen menos.
local function randomItem(): string?
	local total = 0
	for _, item in ItemConfig.Items do
		total += item.Chance
	end
	local roll = math.random() * total
	for id, item in ItemConfig.Items do
		roll -= item.Chance
		if roll < 0 then
			return id
		end
	end
	return nil
end

local function monsterDied(m: any, by: Player?)
	-- Los que ayudan a un jefe no dan monedas (vuelven sin parar, y son más cuanta más gente). Sueltan munición más a menudo que
	-- los demás bichos, y curaciones, igual de poco: así, vencerlos ayuda en una pelea larga
	local helper = m.Memory.Chief ~= nil or HELPERS[m.Def.Behavior] == true
	if m.Def.Coins <= 0 and not helper then
		return -- muñecos, telarañas y las arañas pequeñas que manda la jefa
	end
	local center = Monsters.center(m)
	local coins = m.Def.Coins * MonsterConfig.Tiers[m.Tier].Coins * m.Worth
	for _, member in if helper then {} else crew() do
		Profiles.addCoins(member, math.max(1, coins), center)
	end
	-- Lo demás vuela directo hacia quien lo derrotó.
	if by and Profiles.isAlive(by) then
		local found = if math.random() < RULES.ItemChance then randomItem() else nil
		if found then
			if Items.give(by, found, 1) > 0 then
				Net.event("Reward"):FireClient(by, "Item", found, center)
			else
				Items.spill(found, center)
			end
		elseif math.random() < (if helper then RULES.MinionAmmo else RULES.AmmoChance) then
			-- Para cualquiera de sus armas, menos las que ya van llenas
			local owned = guns(by)
			while #owned > 0 do
				local id = table.remove(owned, math.random(#owned)) :: string
				if load(by, id, RULES.AmmoShare, center) then
					break
				end
			end
		end
	end
end

function Loot.start()
	table.insert(Monsters.Died, monsterDied)
	Boat.OnFeed = feed
	Items.OnFuel = feed
	Fight.OnCall = function(player)
		if #guns(player) > 0 then
			State.notice(player, "Sus secuaces suelen soltar munición", "Info")
		end
	end
	Players.PlayerRemoving:Connect(function(player)
		warned[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			for _, player in crew() do
				local root = Profiles.root(player)
				if not root or not Profiles.isAlive(player) then
					continue
				end
				search(player, root.Position - Vector3.yAxis * 2.5)
			end
		end
	end)
end

return Loot
