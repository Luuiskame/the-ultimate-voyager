--!strict
-- Tienda del lobby: las armas que se venden por Robux. Cada una es un pase de juego (Game Pass): se paga una vez y se lleva
-- desde el comienzo de cada partida. Sin pagar, las mismas armas se compran con monedas en los puertos (WeaponConfig).
--
-- El precio se cambia en Creator Hub > Monetization > Passes, sin publicar otra vez: la tienda enseña el que diga Roblox, y
-- "Coming soon" mientras el pase no esté a la venta. Los nombres y las descripciones de los pases, en docs/pases.md.
local WeaponConfig = require(script.Parent.WeaponConfig)

export type Item = {
	Id: string, -- igual que el arma que da
	Weapon: string,
	Name: string,
	Text: string,
	Pass: number,
	Robux: number, -- solo hasta que Roblox diga el precio de verdad
}

-- Arma, pase y precio, de la más barata a la más cara: así salen en la tienda. Con el pase a 0 se enseña, pero no se vende.
local SALE: { { Weapon: string, Pass: number, Robux: number } } = {
	{ Weapon = "pistola", Pass = 2134962621, Robux = 159 },
	{ Weapon = "trabuco", Pass = 2134423917, Robux = 199 },
	{ Weapon = "r15", Pass = 2134433693, Robux = 239 },
	{ Weapon = "metralleta", Pass = 2134970338, Robux = 279 },
	{ Weapon = "ancla", Pass = 2134792931, Robux = 319 },
	{ Weapon = "ak47", Pass = 2134641294, Robux = 359 },
	{ Weapon = "rifle", Pass = 2134679193, Robux = 399 },
	{ Weapon = "hacha", Pass = 2134952401, Robux = 499 },
	{ Weapon = "sable", Pass = 2134623428, Robux = 599 },
	{ Weapon = "arponera", Pass = 2134950664, Robux = 699 },
	{ Weapon = "espada", Pass = 2134675244, Robux = 799 },
}

local Items: { Item } = {}
for _, sale in SALE do
	local def = WeaponConfig.Weapons[sale.Weapon]
	table.insert(Items, {
		Id = sale.Weapon,
		Weapon = sale.Weapon,
		Name = def.Name,
		Text = def.Tagline,
		Pass = sale.Pass,
		Robux = sale.Robux,
	})
end

return {
	Keeper = "Tomasa", -- quien atiende
	Items = Items,
	Showcase = { "espada", "hacha" }, -- las que más se lucen: van en los pedestales, delante de la tienda
}
