--!strict
-- Tiendas de las ciudades.
-- Kind decide qué hace la compra (server/Services/Shop).
-- Shared = true: lo paga toda la tripulación; cada quien aporta lo que quiera hasta completar.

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
	Icon: string,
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

local Shops: { [string]: Shop } = {
	armeria = {
		Name = "Armería El Cañón Feliz",
		Keeper = "Doña Pólvora",
		Greeting = "¡Todo lo que hace BUM, aquí lo tengo!",
		Color = rgb(176, 78, 62),
		Items = {
			{
				Id = "w_trabuco",
				Kind = "Weapon",
				Weapon = "trabuco",
				Name = "Rompeolas",
				Text = "",
				Price = 260,
				Icon = "💥",
			},
			{
				Id = "w_metralleta",
				Kind = "Weapon",
				Weapon = "metralleta",
				Name = "Gaviota",
				Text = "",
				Price = 380,
				Icon = "🕊️",
			},
			{
				Id = "w_arponera",
				Kind = "Weapon",
				Weapon = "arponera",
				Name = "Ballenera",
				Text = "",
				Price = 520,
				Icon = "🔱",
			},
			{
				Id = "w_ancla",
				Kind = "Weapon",
				Weapon = "ancla",
				Name = "Rompemareas",
				Text = "",
				Price = 420,
				Icon = "⚓",
			},
			{
				Id = "a_trabuco",
				Kind = "Ammo",
				Weapon = "trabuco",
				Name = "Cartuchos",
				Text = "+12 para el Rompeolas",
				Price = 30,
				Icon = "🟠",
			},
			{
				Id = "a_metralleta",
				Kind = "Ammo",
				Weapon = "metralleta",
				Name = "Balas",
				Text = "+96 para la Gaviota",
				Price = 35,
				Icon = "🟡",
			},
			{
				Id = "a_arponera",
				Kind = "Ammo",
				Weapon = "arponera",
				Name = "Arpones",
				Text = "+8 para la Ballenera",
				Price = 45,
				Icon = "🔺",
			},
		},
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
				Price = 25,
				Icon = "🥤",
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
				Price = 90,
				Icon = "🟤",
			},
			{
				Id = "v_coral",
				Kind = "Vest",
				Armor = 80,
				Name = "Chaleco de coral",
				Text = "Absorbe 80 de daño",
				Price = 200,
				Icon = "🐚",
			},
			{
				Id = "v_escamas",
				Kind = "Vest",
				Armor = 140,
				Name = "Chaleco de escamas",
				Text = "Absorbe 140 de daño",
				Price = 390,
				Icon = "🐉",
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
				Price = 1200,
				Prices = { 1200, 1500, 1800, 2200 },
				Shared = true,
				Icon = "🤖",
			},
			{
				Id = "b_spikes",
				Kind = "BoatUpgrade",
				Upgrade = "Spikes",
				Name = "Púas de la borda",
				Text = "Trampa: todo lo que trepe o salte a cubierta se pincha al pasar",
				Price = 320,
				Prices = { 320 },
				Shared = true,
				Icon = "🌵",
			},
			{
				Id = "b_mines",
				Kind = "BoatUpgrade",
				Upgrade = "Mines",
				Name = "Minas de popa",
				Text = "Trampa: revientan a los tiburones en el agua, antes de que salten",
				Price = 380,
				Prices = { 380 },
				Shared = true,
				Icon = "💣",
			},
			{
				Id = "b_engine",
				Kind = "BoatUpgrade",
				Upgrade = "Engine",
				Name = "Motor turbo",
				Text = "+18% de velocidad",
				Price = 420,
				Prices = { 420, 640 },
				Shared = true,
				Icon = "🚀",
			},
			{
				Id = "b_tank",
				Kind = "BoatUpgrade",
				Upgrade = "Tank",
				Name = "Tanque grande",
				Text = "+50 de combustible máximo",
				Price = 240,
				Prices = { 240, 380 },
				Shared = true,
				Icon = "🛢️",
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
				Price = 28,
				Icon = "⛽",
			},
			{
				Id = "fuel_full",
				Kind = "Fuel",
				Amount = 1000,
				Name = "¡Lleno, por favor!",
				Text = "Hasta arriba",
				Price = 90,
				Icon = "🛢️",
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
