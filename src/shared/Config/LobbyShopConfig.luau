--!strict
-- Tienda del lobby: 6 huecos. Lo que se vende aquí es un pase de juego (Game Pass): se paga una vez y
-- se tiene desde el comienzo de cada partida.
--
-- Para poner a la venta un objeto: publica el juego, crea el pase en Creator Hub > Monetization > Passes
-- y pega su ID en `Pass`. Con 0 el objeto se enseña pero no se puede comprar.
-- `Robux` solo se usa mientras no haya pase; después manda el precio que diga Roblox.

export type Item = {
	Id: string,
	Name: string,
	Text: string,
	Pass: number,
	Robux: number,
	Weapon: string?, -- arma que da (WeaponConfig, campo Pass = Id de este objeto)
	Soon: boolean?, -- hueco reservado: todavía no hay nada decidido
}

local Items: { Item } = {
	{
		Id = "hacha",
		Name = "Hacha",
		Text = "Su poder: girar como un trompo. La llevas desde el comienzo de cada partida.",
		Pass = 0,
		Robux = 800,
		Weapon = "hacha",
	},
}
for index = 2, 6 do
	table.insert(Items, {
		Id = "hueco" .. index,
		Name = "Próximamente",
		Text = "",
		Pass = 0,
		Robux = 0,
		Soon = true,
	})
end

return { Items = Items }
