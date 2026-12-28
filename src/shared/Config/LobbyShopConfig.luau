--!strict
-- Tienda del lobby: todas las armas menos la pistola con la que se empieza y las que solo da un cofre (Prize),
-- todas al mismo precio en Robux.
-- Cada una es un pase de juego (Game Pass): se paga una vez y se lleva desde el comienzo de cada partida.
-- Sin pagar, las mismas armas se compran con monedas en los puertos (WeaponConfig).
--
-- Para poner una a la venta: publica el juego, crea su pase en Creator Hub > Monetization > Passes con el
-- precio de PRICE y pega aquí su ID. Con 0 se enseña, pero no se puede comprar.
local WeaponConfig = require(script.Parent.WeaponConfig)

export type Item = {
	Id: string, -- igual que el arma que da
	Weapon: string,
	Name: string,
	Text: string,
	Pass: number,
	Robux: number, -- solo mientras no haya pase; después manda el precio que diga Roblox
}

local PRICE = 800

local PASSES: { [string]: number } = {
	pistola = 0,
	trabuco = 0,
	r15 = 0,
	metralleta = 0,
	ak47 = 0,
	rifle = 0,
	arponera = 0,
	ancla = 0,
	sable = 0,
	hacha = 0,
	espada = 0,
}

-- La espada y el hacha van delante: son las que más se lucen.
local FIRST = { "espada", "hacha" }

local Items: { Item } = {}
local function add(id: string)
	local def = WeaponConfig.Weapons[id]
	table.insert(Items, {
		Id = id,
		Weapon = id,
		Name = def.Name,
		Text = def.Tagline,
		Pass = PASSES[id] or 0,
		Robux = PRICE,
	})
end
for _, id in FIRST do
	add(id)
end
for _, id in WeaponConfig.Order do
	if id ~= WeaponConfig.Starter and not WeaponConfig.Weapons[id].Prize and not table.find(FIRST, id) then
		add(id)
	end
end

return {
	Keeper = "Tomasa", -- quien atiende
	Items = Items,
	Showcase = FIRST, -- las que se exhiben en la calle, delante de la tienda
}
