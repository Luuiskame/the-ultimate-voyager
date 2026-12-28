--!strict
-- Tiendas de las ciudades.
-- Kind decide qué hace la compra (server/Services/Shop).
-- Shared = true: lo paga toda la tripulación; cada quien aporta lo que quiera hasta completar.
-- Las armas y su munición salen de WeaponConfig: ahí están los precios y en qué puerto se vende cada una.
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
	Icon: string, -- modelo de shared/LootModels que se enseña (las armas usan el suyo)
	Done: string?, -- lo que se lee al comprarlo, si no es "¡Nombre!"
}

-- Action: lo que dice el mostrador si no es "Comprar".
export type Shop = {
	Name: string,
	Keeper: string,
	Greeting: string,
	Color: Color3,
	Action: string?,
	Items: { Item },
}

local rgb = Color3.fromRGB

-- Lo de la armería: las armas, por puerto y precio, y después un paquete de munición por arma.
local function arms(): { Item }
	local weapons: { Item }, ammo: { Item } = {}, {}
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
				Icon = "Ammo",
			})
		end
		if def.AmmoPack > 0 then
			table.insert(ammo, {
				Id = "a_" .. id,
				Kind = "Ammo",
				Weapon = id,
				Name = def.AmmoName,
				Text = `+{def.AmmoPack} para tu {def.Name}`,
				Price = def.AmmoPrice,
				Icon = "Ammo",
			})
		end
	end
	table.sort(weapons, function(a: Item, b: Item)
		local first, second = a.Checkpoint or 0, b.Checkpoint or 0
		return if first == second then a.Price < b.Price else first < second
	end)
	return table.move(ammo, 1, #ammo, #weapons + 1, weapons)
end

local Shops: { [string]: Shop } = {
	armeria = {
		Name = "Armería El Cañón Feliz",
		Keeper = "Doña Pólvora",
		Greeting = "¡Todo lo que hace BUM, aquí lo tengo!",
		Color = rgb(176, 78, 62),
		Items = arms(),
	},
	enfermeria = {
		Name = "Enfermería Manguito",
		Keeper = "Doc Manguito",
		Greeting = "¿Dónde te duele? No importa: ¡mango!",
		Color = rgb(92, 142, 104),
		Action = "Curarse",
		Items = {
			{
				Id = "heal",
				Kind = "Heal",
				Name = "Curarse",
				Done = "¡Vida al máximo!",
				Text = "Un batido de mango y como nuevo: vida al máximo, aquí mismo",
				Price = 15,
				Icon = "batido",
			},
		},
	},
	blindajes = {
		Name = "Chalecos Caparazón",
		Keeper = "Tortugo",
		Greeting = "Despacio y blindado se llega lejos.",
		Color = rgb(78, 112, 156),
		Items = {
			{
				Id = "v_corcho",
				Kind = "Vest",
				Armor = 40,
				Name = "Chaleco de corcho",
				Text = "Absorbe 40 de daño",
				Price = 60,
				Icon = "chalecocorcho",
			},
			{
				Id = "v_coral",
				Kind = "Vest",
				Armor = 80,
				Name = "Chaleco de coral",
				Text = "Absorbe 80 de daño",
				Price = 140,
				Icon = "chalecocoral",
			},
			{
				Id = "v_escamas",
				Kind = "Vest",
				Armor = 140,
				Name = "Chaleco de escamas",
				Text = "Absorbe 140 de daño",
				Price = 280,
				Icon = "chalecoescamas",
			},
		},
	},
	astillero = {
		Name = "Astillero La Tuerca",
		Keeper = "Capitana Tuerca",
		Greeting = "¡Ese barquito puede con todo... si le metemos mano!",
		Color = rgb(190, 144, 66),
		Items = {
			{
				Id = "b_turret",
				Kind = "BoatUpgrade",
				Upgrade = "Turret",
				Name = "Torreta automática",
				Text = "Dispara sola, primero a lo que quiere saltar a bordo. Carísima y vale cada moneda",
				Price = 800,
				Prices = { 800, 1000, 1250, 1500 },
				Shared = true,
				Icon = "torreta",
			},
			{
				Id = "b_spikes",
				Kind = "BoatUpgrade",
				Upgrade = "Spikes",
				Name = "Púas de la borda",
				Text = "Trampa: todo lo que trepe o salte a cubierta se pincha al pasar",
				Price = 200,
				Prices = { 200 },
				Shared = true,
				Icon = "puas",
			},
			{
				Id = "b_mines",
				Kind = "BoatUpgrade",
				Upgrade = "Mines",
				Name = "Minas de popa",
				Text = "Trampa: revientan a los tiburones en el agua, antes de que salten",
				Price = 240,
				Prices = { 240 },
				Shared = true,
				Icon = "mina",
			},
			{
				Id = "b_engine",
				Kind = "BoatUpgrade",
				Upgrade = "Engine",
				Name = "Motor turbo",
				Text = "+18% de velocidad",
				Price = 260,
				Prices = { 260, 400 },
				Shared = true,
				Icon = "motor",
			},
			{
				Id = "b_tank",
				Kind = "BoatUpgrade",
				Upgrade = "Tank",
				Name = "Tanque grande",
				Text = "+50 de combustible máximo",
				Price = 150,
				Prices = { 150, 240 },
				Shared = true,
				Icon = "tanque",
			},
		},
	},
	gasolinera = {
		Name = "Gasolinera Glu-Glu",
		Keeper = "Pepe Pipeta",
		Greeting = "¡Combustible de alga cien por cien natural!",
		Color = rgb(124, 96, 150),
		Items = {
			{
				Id = "fuel_25",
				Kind = "Fuel",
				Amount = 25,
				Name = "Un cuarto de tanque",
				Text = "+25 de combustible",
				Price = 18,
				Icon = "barril",
			},
			{
				Id = "fuel_full",
				Kind = "Fuel",
				Amount = 1000,
				Name = "¡Lleno, por favor!",
				Text = "Hasta arriba",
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
	Turret = { Damage = 40, FireDelay = 0.2, Range = 175 },
	Spikes = { Damage = 45 },
	Mines = { Damage = 110, Radius = 22, Interval = 5, Reach = 95, Flight = 0.7 },
	Engine = { SpeedPerLevel = 0.18 },
	Tank = { FuelPerLevel = 50 },
}
