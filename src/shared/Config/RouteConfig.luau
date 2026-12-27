--!strict
-- La ruta: qué islas hay, dónde están y qué te espera en cada una.
-- El barco navega hacia -Z. Cada 3 islas hay una ciudad segura.
-- Para añadir una isla: agrega una entrada a Stops y su constructor en server/World/Islands.

-- Boss = mini jefe: no hace falta vencerlo para seguir, pero guarda el cofre.
-- Y = altura del suelo donde van, en las islas con varios pisos: así ninguno acaba en un tejado.
export type Spawn = { Species: string, Count: number, At: Vector2, Spread: number, Y: number?, Boss: boolean? }
export type Stop = {
	Id: string,
	Kind: "Start" | "Island" | "City",
	Name: string,
	Subtitle: string,
	Center: Vector3,
	Radius: number,
	Tier: number,
	Checkpoint: number?, -- ciudades: qué puerto es. Decide qué armas vende su armería (WeaponConfig)
	-- Muelle, relativo al centro: de dónde a dónde va (PierTo = borde de fuera) y dónde aparece el barco, a
	-- 28 studs de ese borde: media manga (22) y sitio para la pasarela.
	PierFrom: Vector2,
	PierTo: Vector2,
	BoatSpot: Vector2,
	Fuel: { Vector2 },
	-- Las monedas y lo que haya en Items lo recibe entero cada tripulante.
	Chest: { At: Vector2, Weapon: string?, Coins: number, Items: { { Id: string, Count: number } }? }?,
	Monsters: { Spawn },
}

local at = Vector2.new

local Stops: { Stop } = {
	{
		Id = "IslaBrisa",
		Kind = "Start",
		Name = "Isla Brisa",
		Subtitle = "Hoy se celebra la Fiesta del Faro",
		Center = Vector3.new(-258, 0, 0),
		Radius = 200,
		Tier = 1,
		PierFrom = at(158, 20),
		PierTo = at(230, 20),
		BoatSpot = at(258, 20),
		Fuel = {},
		Monsters = {},
	},
	{
		-- Plana, con el relieve en bloques: suelo (7), y cimas a 21, 35 y 49. En lo más alto, el cofre.
		Id = "Cangrejal",
		Kind = "Island",
		Name = "Cangrejal",
		Subtitle = "Casas vacías, pinzas enormes",
		Center = Vector3.new(-345, 0, -1510),
		Radius = 280,
		Tier = 1,
		PierFrom = at(221, 30),
		PierTo = at(310, 30),
		BoatSpot = at(338, 30),
		Fuel = { at(120, 104), at(-34, 178), at(-204, 62), at(76, -172), at(-90, -14) },
		Chest = { At = at(-122, -102), Coins = 50, Items = { { Id = "pocionroja", Count = 2 } } },
		Monsters = {
			{ Species = "cangrejo", Count = 4, At = at(140, 86), Spread = 24, Y = 7 },
			{ Species = "cangrejo", Count = 4, At = at(-24, 178), Spread = 20, Y = 7 },
			{ Species = "planta", Count = 2, At = at(-190, 70), Spread = 18, Y = 7 },
			{ Species = "cangrejo", Count = 3, At = at(-206, 28), Spread = 16, Y = 7 },
			{ Species = "coquero", Count = 3, At = at(82, -160), Spread = 22, Y = 7 },
			{ Species = "planta", Count = 2, At = at(-100, -55), Spread = 14, Y = 35 },
			{ Species = "cangrejo", Count = 2, At = at(-58, -14), Spread = 12, Y = 21 },
		},
	},
	{
		-- Tres pisos: selva, terrazas y cima. Se sube a saltos de hongo.
		Id = "SelvaRebote",
		Kind = "Island",
		Name = "Selva Rebote",
		Subtitle = "Los hongos te lanzan por los aires",
		Center = Vector3.new(360, 0, -3120),
		Radius = 290,
		Tier = 2,
		PierFrom = at(-229, 20),
		PierTo = at(-320, 20),
		BoatSpot = at(-348, 20),
		Fuel = { at(-112, 132), at(34, 196), at(196, 8), at(8, -186), at(-150, -122), at(124, -122) },
		Chest = { At = at(20, -4), Coins = 80, Items = { { Id = "pocionverde", Count = 2 } } },
		Monsters = {
			{ Species = "coquero", Count = 3, At = at(-118, 116), Spread = 26 },
			{ Species = "cangrejo", Count = 4, At = at(28, 180), Spread = 22 },
			{ Species = "planta", Count = 3, At = at(192, 24), Spread = 26 },
			{ Species = "cangrejo", Count = 4, At = at(2, -170), Spread = 24 },
			{ Species = "coquero", Count = 3, At = at(-146, -104), Spread = 22 },
			{ Species = "planta", Count = 2, At = at(-100, -18), Spread = 18 },
			{ Species = "cangrejo", Count = 3, At = at(106, 114), Spread = 18 },
			{ Species = "planta", Count = 2, At = at(26, 28), Spread = 16 },
		},
	},
	{
		-- Tres pisos: playa, terraza del volcán y cráter. En el cráter, el mini jefe.
		Id = "Volcancito",
		Kind = "Island",
		Name = "Volcancito",
		Subtitle = "Pequeño, pero de mal humor",
		Center = Vector3.new(-365, 0, -4750),
		Radius = 300,
		Tier = 3,
		PierFrom = at(237, 30),
		PierTo = at(330, 30),
		BoatSpot = at(358, 30),
		Fuel = { at(184, 146), at(-34, 240), at(-240, 42), at(-172, -176), at(104, -214), at(-150, 40) },
		Chest = { At = at(0, 62), Coins = 130, Items = { { Id = "pociondorada", Count = 1 } } },
		Monsters = {
			{ Species = "cangrejo", Count = 4, At = at(186, 122), Spread = 24 },
			{ Species = "coquero", Count = 3, At = at(-18, 234), Spread = 22 },
			{ Species = "planta", Count = 3, At = at(-232, 52), Spread = 20 },
			{ Species = "cangrejo", Count = 4, At = at(-168, -166), Spread = 20 },
			{ Species = "coquero", Count = 3, At = at(100, -206), Spread = 20 },
			{ Species = "planta", Count = 2, At = at(-108, -98), Spread = 10 },
			{ Species = "cangrejo", Count = 3, At = at(-62, 148), Spread = 10 },
			{ Species = "minijefe", Count = 1, At = at(0, 8), Spread = 0, Boss = true },
		},
	},
	{
		-- Partida en dos por un canal: el barco entra por en medio y amarra dentro, en la orilla derecha.
		Id = "PuertoAlegre",
		Kind = "City",
		Name = "Puerto Alegre",
		Subtitle = "Zona segura · tiendas · respiro",
		Center = Vector3.new(0, 0, -6290),
		Radius = 240,
		Tier = 3,
		Checkpoint = 1,
		PierFrom = at(84, 20),
		PierTo = at(38, 20),
		BoatSpot = at(10, 20),
		Fuel = {},
		Monsters = {},
	},
}

-- Encuentros en mar abierto: se disparan cuando el barco pasa de esa Z. Son pocos: dos por tramo. Count es
-- para una persona sola; se suma un bicho por cada dos tripulantes más (server/Services/Voyage).
export type Encounter = { Z: number, Tier: number, Species: string, Count: number }
local Encounters: { Encounter } = {
	{ Z = -480, Tier = 1, Species = "tiburon", Count = 1 },
	{ Z = -920, Tier = 1, Species = "piranha", Count = 2 },

	{ Z = -2060, Tier = 2, Species = "medusa", Count = 3 },
	{ Z = -2520, Tier = 2, Species = "tiburon", Count = 1 },

	{ Z = -3660, Tier = 3, Species = "piranha", Count = 3 },
	{ Z = -4110, Tier = 3, Species = "tiburon", Count = 2 },

	{ Z = -5300, Tier = 3, Species = "medusa", Count = 3 },
	{ Z = -5700, Tier = 3, Species = "tiburon", Count = 2 },

	-- Al dejar la ciudad, el tramo más duro: aquí se estrenan las torretas, las púas y las minas.
	{ Z = -6820, Tier = 3, Species = "piranha", Count = 3 },
	{ Z = -7240, Tier = 3, Species = "tiburon", Count = 3 },
}

return {
	WaterLevel = 0,
	SeabedY = -26,
	LobbyCenter = Vector3.new(0, 0, 3300),
	LobbyRadius = 230,
	Stops = Stops,
	Encounters = Encounters,
	-- Fin del prototipo: a partir de aquí hay niebla y un "Continuará".
	EndZ = -7690,
	-- Hasta dónde llega el mar construido. Cada servidor construye solo el suyo (server/World).
	Sea = {
		-- Siempre con unos 1000 studs de agua por delante: es lo que se le carga a cada jugador. Más allá
		-- sigue un mar pintado (client/View/FarView).
		Lobby = { Min = at(-1280, 2048), Max = at(1280, 4608) },
		-- Solo en el archivo local, donde el lobby y la ruta están en el mismo mundo.
		Between = { Min = at(-1280, 1472), Max = at(1280, 2048) },
		Route = { Min = at(-1792, -8704), Max = at(1792, 1472) },
		-- El pasillo de la ruta: más allá, la corriente trae el barco de vuelta (shared/Simulation/BoatSim).
		Lane = { Side = 760, Back = 480 },
	},
}
