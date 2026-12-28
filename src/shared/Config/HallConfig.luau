--!strict
-- El top 10 de victorias y el Salón de la Fama, los dos monumentos del lobby.
-- Las victorias las cuenta y las guarda server/Services/Champions; los tableros los pinta client/View/HallView.

export type Pioneer = { UserId: number, Date: string }

return {
	Top = 10, -- cuántas personas salen en la tabla. Son las que llevan la corona roja
	First = 10, -- cuántas salen en el Salón de la Fama: en su pared no caben más
	-- Cada cuántos segundos se releen las listas. En el mar solo hace falta saber quién lleva la corona roja.
	Refresh = { Lobby = 100, Voyage = 300 },

	-- PIONEROS: quienes pasaron el juego antes de que se contaran las victorias (finales de diciembre de 2026).
	-- Aquello no se guardó en ningún sitio, así que se apuntan a mano. Salen en el Salón de la Fama, mezclados por
	-- fecha con los demás, y llevan la corona dorada. No suman victorias en la tabla.
	--   UserId   el número que sale en la dirección de su perfil: roblox.com/users/ESTE_NÚMERO/profile
	--   Date     año-mes-día. Si dos comparten fecha, va delante quien esté antes en esta lista
	Pioneers = {
		-- { UserId = 123456789, Date = "2026-12-27" },
	} :: { Pioneer },
}
