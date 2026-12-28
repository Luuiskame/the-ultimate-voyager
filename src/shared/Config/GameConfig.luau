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

	Respawn = {
		WithCrewAlive = 7, -- alguien de la tripulación sigue vivo: vuelves al barco
		WithLifebuoy = 4, -- no queda nadie, pero hay flotadores
		WipeDelay = 5, -- no queda nadie ni nada: último puerto seguro
		Lifebuoys = 2, -- flotadores con los que zarpa (y se recargan en cada puerto)
		WipeCoinPenalty = 0.2,
		LobbyDelay = 2,
	},

	-- La vida de los monstruos sube con cada tripulante extra.
	CrewHealthScale = 0.35,

	-- Veces por segundo que se manda dónde está cada compañero sobre la cubierta (solo para dibujarlo).
	CrewPoseRate = 20,

	-- Lo que sueltan los bichos.
	Pickups = {
		ItemChance = 0.15, -- algo para curarse
		AmmoChance = 0.22, -- munición, si llevas un arma que la gaste
	},

	-- Lo que hay dentro de las casas de las islas. El primer sitio de cada casa siempre da monedas (sueltas o
	-- en un cofre); en los demás sale una de estas cosas, según su peso.
	HouseLoot = {
		Radius = 6,
		Coins = 6,
		ChestChance = 0.2,
		ChestCoins = 20,
		Weights = { Coins = 4, mango = 5, coco = 3, pocionroja = 5, pocionverde = 2, Ammo = 4, barril = 3 } :: { [string]: number },
		AmmoShare = 0.6, -- parte de una caja de munición de la armería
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
