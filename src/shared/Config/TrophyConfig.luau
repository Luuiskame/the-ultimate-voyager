--!strict
-- Las coronas, de menos a más: se luce la última que tengas. Cuándo se gana cada una: server/Services/Champions.
--
--   Gold     pasar el juego una vez. Es para siempre.
--   Bosses   además, haber ayudado a vencer a todos los jefes en un mismo viaje. También es para siempre.
--   Red      solo la llevan las 10 personas con más victorias (HallConfig.Top), y solo mientras lo sean.
--
-- Badge es opcional: la insignia de Roblox que se entrega con ella, para el perfil de quien juega. Se crea en Creator
-- Hub, con el juego publicado, y aquí va su ID. Con 0 no hay insignia, pero la corona se guarda igual.

-- Gems = color de los rombos, si no son como el aro.
export type Trophy = { Id: string, Name: string, How: string, Badge: number, Color: Color3, Gems: Color3? }

local GOLD, RED = Color3.fromRGB(255, 205, 66), Color3.fromRGB(226, 44, 60)

local TrophyConfig: { Trophy } = {
	{ Id = "Gold", Name = "Corona", How = "Pasar el juego", Badge = 0, Color = GOLD },
	{
		Id = "Bosses",
		Name = "Corona de rubíes",
		How = "Vencer a todos los jefes en un viaje",
		Badge = 0,
		Color = GOLD,
		Gems = RED,
	},
	{
		Id = "Red",
		Name = "Corona roja",
		How = "Estar entre las 10 personas con más victorias",
		Badge = 0,
		Color = RED,
	},
}

return TrophyConfig
