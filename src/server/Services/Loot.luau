--!strict
-- Botín: barriles de combustible, cofres, lo que hay dentro de las casas y lo que sueltan los bichos.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Build = require(script.Parent.Parent.World.Build)
local Boat = require(script.Parent.Boat)
local Items = require(script.Parent.Items)
local Monsters = require(script.Parent.Monsters)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)

local C = Build.Colors
local rgb = Color3.fromRGB
local RULES = GameConfig.Pickups
local HOUSES = GameConfig.HouseLoot

type Barrel = { Model: Model, Position: Vector3, Stop: string }
-- Guard = grupo del mini jefe que lo vigila.
type Chest = { Model: Model, Prompt: ProximityPrompt, Stop: string, Opened: boolean, Guard: string? }
-- Lo que espera dentro de una casa. Kind = "Coins", "Chest", "Ammo" o el id de una curación (ItemConfig).
type Find = { Model: Model, Position: Vector3, Stop: string, Kind: string }

local Loot = {}
Loot.FuelDelivered = 0 -- barriles entregados desde el último puerto (lo mira la historia)
Loot.OnChest = nil :: ((string) -> ())?

local folder = Instance.new("Folder")
folder.Name = "Botin"
folder.Parent = Workspace

local barrels: { Barrel } = {}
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

-- Aviso que no se repite mientras alguien siga parado encima.
local function warn(player: Player, text: string)
	if os.clock() > (warned[player] or 0) then
		warned[player] = os.clock() + 6
		State.notice(player, text, "Error")
	end
end

-- Columna de luz para verlo desde lejos.
local function beacon(parent: Instance, position: Vector3, color: Color3, height: number)
	Build.post(parent, 0.8, height, CFrame.new(position), color, {
		Material = Enum.Material.Neon,
		Transparency = 0.8,
		CanCollide = false,
		CastShadow = false,
	})
end

function Loot.barrel(position: Vector3, stopId: string)
	local model = Build.model(folder, "Barril")
	local rusty = { Material = Enum.Material.CorrodedMetal, CanCollide = false } :: Build.Options
	Build.column(model, 1.7, 4, CFrame.new(position), rgb(98, 150, 88), rusty)
	for _, y in { 0.4, 3.2 } do
		Build.column(model, 1.85, 0.4, CFrame.new(position + Vector3.new(0, y, 0)), C.Iron, rusty)
	end
	local top = Build.part(
		model,
		Vector3.new(0.9, 0.6, 0.9),
		CFrame.new(position + Vector3.new(0.7, 4.2, 0)),
		C.Red,
		{ Material = Enum.Material.Metal, CanCollide = false }
	)
	Build.billboard(top, "COMBUSTIBLE", UDim2.fromOffset(120, 20), Vector3.new(0, 2.4, 0), 110)
	beacon(model, position + Vector3.new(0, 4, 0), rgb(74, 122, 66), 42)
	table.insert(barrels, { Model = model, Position = position, Stop = stopId })
end

-- Cofre de madera con herrajes. Devuelve el modelo, la caja y la tapa, que gira sobre su bisagra.
local function buildChest(cf: CFrame, scale: number): (Model, Part, Model)
	local s = scale
	local model = Build.model(folder, "Cofre")
	local wood = { Material = Enum.Material.WoodPlanks, CanCollide = s >= 1 } :: Build.Options
	local metal = { Material = Enum.Material.Metal, CanCollide = false } :: Build.Options
	local base = Build.part(model, Vector3.new(6, 2.8, 4) * s, cf * CFrame.new(0, 1.4 * s, 0), C.Wood, wood)
	model.PrimaryPart = base
	for _, x in { -2.8, 0, 2.8 } do
		Build.part(model, Vector3.new(0.5, 3, 4.3) * s, cf * CFrame.new(x * s, 1.4 * s, 0), C.Yellow, metal)
	end
	Build.part(
		model,
		Vector3.new(5, 0.6, 3) * s,
		cf * CFrame.new(0, 2.7 * s, 0),
		rgb(222, 166, 62),
		{ Material = Enum.Material.Neon, CanCollide = false }
	)
	local lid = Build.model(model, "Tapa")
	local hinge = cf * CFrame.new(0, 2.8 * s, 2 * s)
	Build.part(
		lid,
		Vector3.new(6.2, 1.6, 4.2) * s,
		hinge * CFrame.new(0, 0.8 * s, -2 * s),
		C.WoodDark,
		{ Material = Enum.Material.WoodPlanks, CanCollide = false }
	)
	Build.part(lid, Vector3.new(1.2, 1.4, 0.5) * s, hinge * CFrame.new(0, 0.2 * s, -4.2 * s), C.Yellow, metal)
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
		State.notice(player, "Está cerrado: lo vigila el mini jefe", "Error")
		return
	end
	chest.Opened = true
	chest.Prompt.Enabled = false
	liftLid(chest.Model)
	local position = chest.Model:GetPivot().Position
	Net.event("FxEvent"):FireAllClients("Chest", position)
	for _, member in crew() do
		Profiles.addCoins(member, info.Coins, position)
		if info.Weapon then
			local def = WeaponConfig.Weapons[info.Weapon]
			if Profiles.giveWeapon(member, info.Weapon) then
				Net.event("Reward"):FireClient(member, "Weapon", info.Weapon)
			else
				Profiles.addAmmo(member, info.Weapon, def.AmmoPack)
				Profiles.addCoins(member, 60, position)
			end
		end
	end
	if Loot.OnChest then
		Loot.OnChest(stop.Id)
	end
end

-- Los mini jefes van en su propio grupo: vencerlos es opcional y abre el cofre.
function Loot.bossGroup(stopId: string): string
	return stopId .. "_Jefe"
end

local function chest(stop: RouteConfig.Stop)
	local info = stop.Chest :: any
	local position = Build.onGround(stop.Center.X + info.At.X, stop.Center.Z + info.At.Y)
	local cf = CFrame.lookAt(
		position,
		Vector3.new(stop.Center.X + stop.PierFrom.X, position.Y, stop.Center.Z + stop.PierFrom.Y)
	)
	local model, base = buildChest(cf, 1)
	beacon(model, position + Vector3.new(0, 3, 0), rgb(150, 100, 44), 70)
	Build.light(base, rgb(255, 208, 120), 20, 1)
	local prompt = Build.prompt(base, "Abrir", "Cofre", 11)

	local entry: Chest = {
		Model = model,
		Prompt = prompt,
		Stop = stop.Id,
		Opened = false,
		Guard = nil,
	}
	for _, group in stop.Monsters do
		if group.Boss then
			entry.Guard = Loot.bossGroup(stop.Id)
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

-- Cada cosa se dibuja con un par de piezas (las curaciones, con el color que tienen en la bolsa).
local looks: { [string]: (CFrame) -> Model } = {}

function looks.Coins(cf)
	local model = Build.model(folder, "Monedas")
	local gold = { Material = Enum.Material.Metal, CanCollide = false } :: Build.Options
	for index, pile in { { 0, 0, 1.3 }, { 1.3, 0.5, 0.8 }, { -0.7, 1.2, 0.5 } } do
		local at = cf * CFrame.new(pile[1], 0, pile[2]) * CFrame.Angles(0, index, 0)
		Build.part(model, Vector3.new(1.3, pile[3], 1.3), at * CFrame.new(0, pile[3] / 2, 0), C.Yellow, gold)
	end
	return model
end

function looks.Chest(cf)
	return (buildChest(cf, 0.6))
end

function looks.Ammo(cf)
	local model = Build.model(folder, "Municion")
	local box = { Material = Enum.Material.Metal, CanCollide = false } :: Build.Options
	Build.part(model, Vector3.new(3, 1.7, 1.9), cf * CFrame.new(0, 0.85, 0), rgb(78, 92, 66), box)
	Build.part(model, Vector3.new(3.1, 0.4, 2), cf * CFrame.new(0, 1.7, 0), C.Iron, box)
	Build.part(model, Vector3.new(1.4, 0.3, 0.4), cf * CFrame.new(0, 2.1, 0), C.Iron, box)
	return model
end

local function fruit(color: Color3): (CFrame) -> Model
	return function(cf)
		local model = Build.model(folder, "Fruta")
		local skin = { Material = Enum.Material.SmoothPlastic, CanCollide = false } :: Build.Options
		for index, at in { Vector3.new(0, 0.7, 0), Vector3.new(1.2, 0.55, 0.7) } do
			local size = 1.5 - index * 0.2
			Build.part(
				model,
				Vector3.new(size, size, size * 1.2),
				cf * CFrame.new(at) * CFrame.Angles(0.5, index * 1.3, 0.6),
				color,
				skin
			)
		end
		return model
	end
end
for id, item in ItemConfig.Items do
	looks[id] = fruit(item.Color:Lerp(C.WoodDark, 0.22))
end

local NAMES = { Coins = "MONEDAS", Chest = "COFRE", Ammo = "MUNICIÓN" }

local function pickKind(): string
	local total = 0
	for _, weight in HOUSES.Weights do
		total += weight
	end
	local roll = math.random() * total
	for kind, weight in HOUSES.Weights do
		roll -= weight
		if roll < 0 then
			return kind
		end
	end
	return "Coins"
end

local function furnish(stop: RouteConfig.Stop, houses: { { Vector3 } })
	for _, spots in houses do
		for index, spot in spots do
			local kind = pickKind()
			if index == 1 then
				kind = if math.random() < HOUSES.ChestChance then "Chest" else "Coins"
			end
			if kind == "Fuel" then
				Loot.barrel(spot, stop.Id)
				continue
			end
			local model = looks[kind](CFrame.new(spot) * CFrame.Angles(0, math.random() * 6, 0))
			local item = ItemConfig.Items[kind]
			Build.billboard(
				model:FindFirstChildWhichIsA("BasePart") :: BasePart,
				if item then string.upper(item.Name) else NAMES[kind],
				UDim2.fromOffset(110, 18),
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
		local armed = false
		for _, id in WeaponConfig.Order do
			local def = WeaponConfig.Weapons[id]
			if def.AmmoPack > 0 and Profiles.has(player, id) then
				armed = true
				if Profiles.addAmmo(player, id, math.ceil(def.AmmoPack * HOUSES.AmmoShare)) then
					Net.event("Reward"):FireClient(player, "Ammo", id, find.Position)
					return true
				end
			end
		end
		warn(player, if armed then "No te cabe más munición" else "Munición: te falta un arma que la use")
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
	for _, list in { barrels, chests, finds, emptied } :: { any } do
		sweep(list, stopId)
	end
end

function Loot.nearestBarrel(stopId: string, to: Vector3): Vector3?
	local best, distance = nil, math.huge
	for _, barrel in barrels do
		local d = (barrel.Position - to).Magnitude
		if barrel.Stop == stopId and d < distance then
			best, distance = barrel.Position, d
		end
	end
	return best
end

-- Al caer, los barriles se quedan en el suelo.
function Loot.dropFuel(player: Player, position: Vector3)
	local carried = player:GetAttribute("CarryFuel") :: number? or 0
	player:SetAttribute("CarryFuel", 0)
	local y = Build.groundY(position.X, position.Z)
	if not y or y < 0.5 then
		return
	end
	for index = 1, carried do
		Loot.barrel(Vector3.new(position.X + (index - 2) * 5, y, position.Z), "Suelto")
	end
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
	if m.Def.Behavior == "Dummy" then
		return
	end
	local center = Monsters.center(m)
	local coins = m.Def.Coins * MonsterConfig.Tiers[m.Tier].Coins * (if m.Minion then 0.4 else 1)
	for _, member in crew() do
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
		elseif math.random() < RULES.AmmoChance then
			local owned: { string } = {}
			for _, id in WeaponConfig.Order do
				local def = WeaponConfig.Weapons[id]
				if def.AmmoPack > 0 and Profiles.has(by, id) then
					table.insert(owned, id)
				end
			end
			if #owned > 0 then
				local id = owned[math.random(#owned)]
				local def = WeaponConfig.Weapons[id]
				if Profiles.addAmmo(by, id, math.ceil(def.AmmoPack * 0.35)) then
					Net.event("Reward"):FireClient(by, "Ammo", id, center)
				end
			end
		end
	end
end

function Loot.start()
	table.insert(Monsters.Died, monsterDied)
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
				local carried = player:GetAttribute("CarryFuel") :: number? or 0
				for index = #barrels, 1, -1 do
					local barrel = barrels[index]
					if (barrel.Position - root.Position).Magnitude < RULES.Radius then
						if carried >= RULES.MaxCarriedFuel then
							warn(player, "No puedes cargar más barriles: llévalos al barco")
							break
						end
						carried += 1
						player:SetAttribute("CarryFuel", carried)
						barrel.Model:Destroy()
						table.remove(barrels, index)
						Net.event("Reward"):FireClient(player, "Barrel", carried, barrel.Position)
					end
				end
				if carried > 0 and Boat.isAboard(player) and Boat.number("Fuel") < Boat.number("FuelMax") - 1 then
					Boat.addFuel(carried * RULES.FuelPerBarrel)
					Loot.FuelDelivered += carried
					player:SetAttribute("CarryFuel", 0)
					Net.event("FxEvent"):FireAllClients("Fuel", root.Position, carried * RULES.FuelPerBarrel)
				end
			end
		end
	end)
end

return Loot
