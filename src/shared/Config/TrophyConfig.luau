--!strict
-- Coronas por logros. Se guardan como insignias de Roblox: crea cada una en Creator Hub (con el juego
-- publicado) y pega aquí su ID. Con 0, la corona solo dura hasta que se cierra el servidor.
--
-- Todavía no las entrega nadie: falta el final de la historia. Cuando exista, bastará con
-- Trophies.award(player, "Gold") o "Red".

export type Trophy = { Id: string, Name: string, How: string, Badge: number, Color: Color3 }

-- De menos a más: se luce la última que tengas.
return {
	{ Id = "Gold", Name = "Corona", How = "Pasar el juego", Badge = 0, Color = Color3.fromRGB(255, 205, 66) },
	{
		Id = "Red",
		Name = "Corona roja",
		How = "Vencer a todos los jefes",
		Badge = 0,
		Color = Color3.fromRGB(226, 44, 60),
	},
} :: { Trophy }
