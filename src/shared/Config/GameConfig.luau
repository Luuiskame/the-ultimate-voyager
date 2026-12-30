--!strict
-- Reglas generales de la partida.
-- Todo lo que se ajusta "a ojo" vive en esta carpeta Config; el resto del código solo la lee.

return table.freeze({
	MaxCrew = 6,
	DefaultCrewSize = 4,
	CrewPads = 3,
	LaunchCountdown = 5, -- segundos entre "¡Zarpar!" y la salida

	-- Cada tripulación navega en su propio servidor (server/Services/Travel).
	Travel = {
		Tries = 4,
		Curtain = 0.8, -- segundos con la cortina puesta antes de cambiar de servidor
		Patience = 45, -- si alguien sigue aquí después de tanto, su viaje falló
		CrewWait = 30, -- cuánto se espera en el mar a quien todavía está cargando
	},

	-- Cada moneda se gana: hasta el primer puerto no hay dónde gastarlas. Un tramo de 3 islas explorado a fondo
	-- da para un arma de su puerto y algo más; saltándose islas no se llega (ver docs/GDD.md, sección 9).
	StartingCoins = 0,

	Health = {
		Max = 100,
		RegenDelay = 6, -- segundos sin recibir daño antes de regenerar
		RegenPerSecond = 5,
		RegenCap = 0.4, -- solo se regenera hasta este % de la vida; el resto se cura con objetos o en la ciudad
	},

	-- Las vidas y lo que se tarda en volver, en ReviveConfig.
	Respawn = {
		WipeDelay = 5, -- naufragio: segundos hasta volver al lobby
		LobbyDelay = 2,
	},

	-- Nadar es libre. La cuerda que devuelve a cubierta es solo para quien se queda atrás mar adentro.
	Overboard = {
		Near = 50, -- más cerca que esto del casco, nunca
		Leaving = 8, -- más lejos, si el barco se le escapa a más de esto (studs por segundo)
		Far = 260, -- y a esta distancia, aunque el barco esté parado
		Seconds = 3, -- cuenta atrás
	},

	-- La vida de los monstruos sube con cada tripulante extra.
	CrewHealthScale = 0.35,

	-- Veces por segundo que se manda dónde está cada compañero sobre la cubierta (solo para dibujarlo).
	CrewPoseRate = 20,
	-- Y veces por segundo que se manda dónde está cada uno, por lejos que esté (para señalarlo en pantalla).
	CrewSpotRate = 4,

	-- Lo que sueltan los bichos, además de monedas: muy de vez en cuando, algo para curarse.
	Pickups = {
		ItemChance = 0.0888, -- 0,12 hasta el 2026-12-29: un 26 % menos. Qué cosa, según su Chance (ItemConfig)
	},

	-- Lo que hay dentro de las casas de las islas. El primer sitio de cada casa siempre da monedas (sueltas o
	-- en un cofre); los demás pueden estar vacíos (Empty) o tener una de estas cosas, según su peso.
	HouseLoot = {
		Radius = 6,
		Coins = 4, -- lo que da una nasa
		ChestChance = 0.2,
		ChestCoins = 12,
		Empty = 0.3,
		Weights = { Coins = 8, mango = 4, coco = 2, pocionroja = 1, pocionverde = 1, barril = 3 } :: { [string]: number },
	},

	-- Nombres de carpetas y atributos que comparten servidor y cliente.
	Folders = {
		Map = "Map", -- mundo estático (Workspace)
		Boats = "Boats", -- barco de la tripulación (Workspace)
		State = "State", -- estado replicado de la partida (ReplicatedStorage)
		Monsters = "Monsters", -- un hijo por monstruo vivo (ReplicatedStorage)
		Remotes = "Remotes",
	},
})
