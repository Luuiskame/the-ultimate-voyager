--!strict
-- Tiendas de las ciudades.
-- Kind decide qué hace la compra (server/Services/Shop).
-- Shared = true: lo paga toda la tripulación; cada quien aporta lo que quiera hasta completar.
-- Las armas salen de WeaponConfig: ahí están los precios y en qué puerto se vende cada una.
local WeaponConfig = require(script.Parent.WeaponConfig)

export type Item = {
	Id: string,
	Kind: string,
	Name: string,
	Text: string,
	Price: number,
	Prices: { number }?, -- precio por nivel (mejoras del barco)
	Shared: boolean?,
	Weapon: string?,
	Armor: number?,
	Amount: number?,
	Upgrade: string?,
	Checkpoint: number?, -- armas: desde qué puerto se vende
	Icon: string?, -- modelo de shared/LootModels que se enseña (las armas usan el suyo)
	Done: string?, -- lo que se lee al comprarlo, si no es "Nombre!"
}

-- Action: lo que dice el mostrador si no es "Shop". Sign: lo del cartel de la esquina, en una palabra.
export type Shop = {
	Name: string,
	Sign: string,
	Keeper: string,
	Greeting: string,
	Color: Color3,
	Action: string?,
	Items: { Item },
}

local rgb = Color3.fromRGB

-- Lo de la armería: las armas, por puerto y precio.
local function arms(): { Item }
	local weapons: { Item } = {}
	for _, id in WeaponConfig.Order do
		local def = WeaponConfig.Weapons[id]
		if def.Checkpoint > 0 then
			table.insert(weapons, {
				Id = "w_" .. id,
				Kind = "Weapon",
				Weapon = id,
				Name = def.Name,
				Text = def.Tagline,
				Price = def.Price,
				Checkpoint = def.Checkpoint,
			})
		end
	end
	table.sort(weapons, function(a: Item, b: Item)
		local first, second = a.Checkpoint or 0, b.Checkpoint or 0
		return if first == second then a.Price < b.Price else first < second
	end)
	return weapons
end

local Shops: { [string]: Shop } = {
	armeria = {
		Name = "The Happy Cannon",
		Sign = "Weapons",
		Keeper = "Lady Gunpowder",
		Greeting = "If it goes BOOM, I've got it!",
		Color = rgb(176, 78, 62),
		Items = arms(),
	},
	enfermeria = {
		Name = "Doc Mango's Clinic",
		Sign = "Clinic",
		Keeper = "Doc Mango",
		Greeting = "Where does it hurt? Never mind: mango!",
		Color = rgb(92, 142, 104),
		Action = "Heal",
		Items = {
			{
				Id = "heal",
				Kind = "Heal",
				Name = "Heal",
				Done = "Good as new!",
				Text = "One mango smoothie and you're good as new: full health, right here",
				Price = 15,
				Icon = "batido",
			},
		},
	},
	blindajes = {
		Name = "Hard Shell Vests",
		Sign = "Vests",
		Keeper = "Sheldon",
		Greeting = "Slow and armored wins the race.",
		Color = rgb(78, 112, 156),
		Items = {
			{
				Id = "v_corcho",
				Kind = "Vest",
				Armor = 40,
				Name = "Cork Vest",
				Text = "Absorbs 40 damage",
				Price = 60,
				Icon = "chalecocorcho",
			},
			{
				Id = "v_coral",
				Kind = "Vest",
				Armor = 80,
				Name = "Coral Vest",
				Text = "Absorbs 80 damage",
				Price = 140,
				Icon = "chalecocoral",
			},
			{
				Id = "v_escamas",
				Kind = "Vest",
				Armor = 140,
				Name = "Scale Vest",
				Text = "Absorbs 140 damage",
				Price = 280,
				Icon = "chalecoescamas",
			},
		},
	},
	astillero = {
		Name = "Sprocket's Shipyard",
		Sign = "Shipyard",
		Keeper = "Captain Sprocket",
		Greeting = "That little boat can take on anything... once I get my hands on her!",
		Color = rgb(190, 144, 66),
		Items = {
			{
				Id = "b_turret",
				Kind = "BoatUpgrade",
				Upgrade = "Turret",
				Name = "Auto Turret",
				Text = "Fires on its own, first at whatever wants to jump aboard. Pricey, and worth every coin",
				Price = 800,
				Prices = { 800, 1000, 1250, 1500 },
				Shared = true,
				Icon = "torreta",
			},
			{
				Id = "b_spikes",
				Kind = "BoatUpgrade",
				Upgrade = "Spikes",
				Name = "Rail Spikes",
				Text = "Trap: anything that climbs or jumps on deck gets pricked",
				Price = 200,
				Prices = { 200 },
				Shared = true,
				Icon = "puas",
			},
			{
				Id = "b_mines",
				Kind = "BoatUpgrade",
				Upgrade = "Mines",
				Name = "Stern Mines",
				Text = "Trap: they blow up what's chasing you in the water, before it jumps",
				Price = 240,
				Prices = { 240 },
				Shared = true,
				Icon = "mina",
			},
			{
				Id = "b_engine",
				Kind = "BoatUpgrade",
				Upgrade = "Engine",
				Name = "Turbo Engine",
				Text = "+18% speed",
				Price = 260,
				Prices = { 260, 400 },
				Shared = true,
				Icon = "motor",
			},
			{
				Id = "b_tank",
				Kind = "BoatUpgrade",
				Upgrade = "Tank",
				Name = "Big Tank",
				Text = "+50 max fuel",
				Price = 150,
				Prices = { 150, 240 },
				Shared = true,
				Icon = "tanque",
			},
		},
	},
	gasolinera = {
		Name = "Glug-Glug Fuel",
		Sign = "Fuel",
		Keeper = "Pepe Pipette",
		Greeting = "One hundred percent natural seaweed fuel!",
		Color = rgb(124, 96, 150),
		Items = {
			{
				Id = "fuel_25",
				Kind = "Fuel",
				Amount = 25,
				Name = "A quarter tank",
				Text = "+25 fuel",
				Price = 18,
				Icon = "barril",
			},
			{
				Id = "fuel_full",
				Kind = "Fuel",
				Amount = 1000,
				Name = "Fill her up!",
				Text = "Right to the top",
				Price = 55,
				Icon = "barriles",
			},
		},
	},
}

local ItemsById: { [string]: { Item: Item, Shop: string } } = {}
for shopId, shop in Shops do
	for _, item in shop.Items do
		ItemsById[item.Id] = { Item = item, Shop = shopId }
	end
end

-- Cada tripulante extra encarece las compras en grupo este tanto. Todos cobran el botín completo, así que
-- seis personas juntan seis veces más monedas: sin esto, las torretas les saldrían regaladas.
local CREW_PRICE_SCALE = 0.6

-- Precio de una compra en grupo (nil = ya está al nivel máximo).
local function sharedPrice(item: Item, level: number, crew: number): number?
	local base = if item.Prices then item.Prices[level + 1] else item.Price
	return base and math.round(base * (1 + CREW_PRICE_SCALE * (crew - 1)) / 10) * 10
end

return {
	Shops = Shops,
	ItemsById = ItemsById,
	sharedPrice = sharedPrice,
	VestAbsorb = 0.7, -- parte del daño que se come el chaleco mientras aguante
	Turret = { Damage = 50, FireDelay = 0.2, Range = 175 },
	Spikes = { Damage = 60 },
	Mines = { Damage = 145, Radius = 22, Interval = 5, Reach = 95, Flight = 0.7 },
	Engine = { SpeedPerLevel = 0.18 },
	Tank = { FuelPerLevel = 50 },
}
