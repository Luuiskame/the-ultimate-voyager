--!strict
-- La ruta: qué islas hay, dónde están y qué te espera en cada una.
-- El barco navega hacia -Z. Cada 3 islas hay una ciudad segura.
-- Para añadir una isla: agrega una entrada a Stops y su constructor en server/World/Islands.

-- Boss = mini jefe: no hace falta vencerlo para seguir, pero guarda el cofre.
-- Y = altura del suelo donde van, en las islas con varios pisos: así ninguno acaba en un tejado.
export type Spawn = { Species: string, Count: number, At: Vector2, Spread: number, Y: number?, Boss: boolean? }
export type Stop = {
	Id: string,
	Kind: "Start" | "Island" | "City" | "Final", -- Final = la última: al abrir su cofre acaba el juego
	Name: string,
	Subtitle: string,
	Center: Vector3,
	Radius: number,
	Tier: number,
	Checkpoint: number?, -- ciudades: qué puerto es. Decide qué armas vende su armería (WeaponConfig)
	Refit: boolean?, -- aquí le ponen al barco los cañones y la caldera sin fin (BoatConfig)
	-- Muelle, relativo al centro: de dónde a dónde va (PierTo = borde de fuera) y dónde aparece el barco, a
	-- 28 studs de ese borde: media manga (22) y sitio para la pasarela.
	PierFrom: Vector2,
	PierTo: Vector2,
	BoatSpot: Vector2,
	Fuel: { Vector2 },
	-- Las monedas y lo que haya en Items lo recibe entero cada tripulante.
	-- Face = hacia dónde mira el cofre (si no, hacia el muelle).
	Chest: {
		At: Vector2,
		Face: Vector2?,
		Weapon: string?,
		Coins: number,
		Items: { { Id: string, Count: number } }?,
		Ammo: number?, -- munición para cada arma que la gaste de cada persona: parte de una caja de la armería
		Heart: number?, -- vida máxima de más, hasta que acabe el viaje
	}?,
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
		Chest = { At = at(-122, -102), Coins = 50, Items = { { Id = "pocionroja", Count = 1 } }, Ammo = 0.5 },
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
		Chest = { At = at(20, -4), Coins = 80, Items = { { Id = "pocionverde", Count = 1 } }, Ammo = 0.5 },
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
		Chest = { At = at(0, 62), Coins = 130, Items = { { Id = "pociondorada", Count = 1 } }, Ammo = 0.75 },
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

	-- Segundo tramo: tres islas de arañas y telarañas, con el cielo nublado (Gloom, más abajo). Los nombres son
	-- provisionales hasta que los elija quien dirige: se cambian aquí, en Name.
	{
		-- Dos pisos: el bosque, partido por una laguna y su arroyo, y dos mesetas unidas por un puente. En la
		-- segunda, el cofre.
		Id = "Isla4",
		Kind = "Island",
		Name = "Isla 4",
		Subtitle = "Se nubla, y algo cuelga de los árboles",
		Center = Vector3.new(360, 0, -7900),
		Radius = 290,
		Tier = 4,
		PierFrom = at(-229, 20),
		PierTo = at(-320, 20),
		BoatSpot = at(-348, 20),
		Fuel = { at(-120, 150), at(34, 196), at(222, 40), at(8, -196), at(-176, -92), at(-70, -52) },
		Chest = { At = at(132, -66), Coins = 90, Items = { { Id = "pocionroja", Count = 1 } }, Ammo = 0.75 },
		Monsters = {
			{ Species = "arana", Count = 3, At = at(-126, 106), Spread = 22, Y = 8 },
			{ Species = "cangrejo", Count = 4, At = at(52, 178), Spread = 22, Y = 8 },
			{ Species = "coquero", Count = 3, At = at(206, 78), Spread = 22, Y = 8 },
			{ Species = "arana", Count = 3, At = at(34, -186), Spread = 22, Y = 8 },
			{ Species = "cangrejo", Count = 3, At = at(-156, -128), Spread = 20, Y = 8 },
			{ Species = "arana", Count = 3, At = at(-66, -84), Spread = 18, Y = 36 },
			{ Species = "planta", Count = 3, At = at(122, -48), Spread = 20, Y = 36 },
		},
	},
	{
		-- Tres pisos: un cañón, dos crestas unidas por un puente que pasa por encima y la cima, con el cofre.
		Id = "Isla5",
		Kind = "Island",
		Name = "Isla 5",
		Subtitle = "En el cañón, mejor mirar también hacia arriba",
		Center = Vector3.new(-365, 0, -9530),
		Radius = 300,
		Tier = 4,
		PierFrom = at(237, 30),
		PierTo = at(330, 30),
		BoatSpot = at(358, 30),
		Fuel = { at(190, 158), at(-20, 226), at(-226, 96), at(-196, -120), at(96, -198), at(30, -58) },
		Chest = { At = at(-124, 22), Coins = 110, Items = { { Id = "pocionverde", Count = 1 } }, Ammo = 0.75 },
		Monsters = {
			{ Species = "arana", Count = 4, At = at(76, 32), Spread = 16, Y = 8 },
			{ Species = "cangrejo", Count = 4, At = at(170, -158), Spread = 22, Y = 8 },
			{ Species = "coquero", Count = 3, At = at(44, 218), Spread = 20, Y = 8 },
			{ Species = "planta", Count = 2, At = at(-30, -200), Spread = 20, Y = 8 },
			{ Species = "arana", Count = 3, At = at(-222, 60), Spread = 20, Y = 8 },
			{ Species = "coquero", Count = 3, At = at(-186, -146), Spread = 18, Y = 8 },
			{ Species = "planta", Count = 2, At = at(110, -56), Spread = 16, Y = 38 },
			{ Species = "arana", Count = 3, At = at(-104, 36), Spread = 20, Y = 68 },
		},
	},
	{
		-- Tres pisos: la playa, dos terrazas con su puente y, dentro de una corona de colmillos de roca, la
		-- guarida de la jefa. Se llega por plataformas, como al cráter de Volcancito.
		Id = "Isla6",
		Kind = "Island",
		Name = "Isla 6",
		Subtitle = "En lo alto, la guarida de La Viuda Coronada",
		Center = Vector3.new(360, 0, -11170),
		Radius = 300,
		Tier = 4,
		PierFrom = at(-237, 30),
		PierTo = at(-330, 30),
		BoatSpot = at(-358, 30),
		Fuel = { at(-196, 172), at(24, 224), at(226, 96), at(190, -170), at(-30, -222), at(-112, 82) },
		Chest = {
			At = at(0, -26),
			Coins = 260,
			Items = { { Id = "pociondorada", Count = 1 }, { Id = "pocionverde", Count = 1 } },
			Ammo = 1,
		},
		Monsters = {
			{ Species = "arana", Count = 3, At = at(-104, 8), Spread = 16, Y = 6 },
			{ Species = "cangrejo", Count = 4, At = at(-196, -140), Spread = 18, Y = 6 },
			{ Species = "coquero", Count = 3, At = at(34, 200), Spread = 22, Y = 6 },
			{ Species = "planta", Count = 3, At = at(208, 70), Spread = 22, Y = 6 },
			{ Species = "arana", Count = 3, At = at(150, -186), Spread = 20, Y = 6 },
			{ Species = "arana", Count = 3, At = at(-88, -100), Spread = 16, Y = 34 },
			{ Species = "viuda", Count = 1, At = at(52, -26), Spread = 0, Boss = true },
		},
	},
	{
		-- La segunda ciudad: una copia exacta de la primera (World/Islands). El nombre también es provisional.
		Id = "Puerto2",
		Kind = "City",
		Name = "Puerto 2",
		Subtitle = "Zona segura · tiendas · respiro",
		Center = Vector3.new(0, 0, -12710),
		Radius = 240,
		Tier = 4,
		Checkpoint = 2,
		PierFrom = at(84, 20),
		PierTo = at(38, 20),
		BoatSpot = at(10, 20),
		Fuel = {},
		Monsters = {},
	},

	-- Tercer tramo: cada isla tiene su jefe, cada uno más duro que el anterior (BossConfig). Los nombres de estas islas y de
	-- las tres siguientes son propuestas: se cambian aquí.
	{
		-- Un cementerio de barcos, con una hondonada entre rocas.
		Id = "Isla7",
		Kind = "Island",
		Name = "Bahía Chatarra",
		Subtitle = "Aquí vienen a parar los barcos... y su inquilino",
		Center = Vector3.new(-365, 0, -14320),
		Radius = 300,
		Tier = 5,
		PierFrom = at(237, 30),
		PierTo = at(330, 30),
		BoatSpot = at(358, 30),
		Fuel = { at(186, 152), at(-20, 232), at(-232, 40), at(-150, -190), at(40, -222), at(124, -104) },
		Chest = {
			At = at(-98, -56),
			Coins = 300,
			Heart = 10,
			Items = { { Id = "pocionverde", Count = 1 }, { Id = "pociondorada", Count = 1 } },
			Ammo = 1,
		},
		Monsters = {
			{ Species = "cangrejo", Count = 5, At = at(158, 104), Spread = 24, Y = 6 },
			{ Species = "coquero", Count = 3, At = at(-24, 206), Spread = 22, Y = 6 },
			{ Species = "arana", Count = 4, At = at(-196, 66), Spread = 18, Y = 6 },
			{ Species = "planta", Count = 3, At = at(-176, -150), Spread = 20, Y = 6 },
			{ Species = "cangrejo", Count = 4, At = at(20, -196), Spread = 20, Y = 6 },
			{ Species = "coquero", Count = 3, At = at(120, -132), Spread = 16, Y = 32 },
			{ Species = "inquilino", Count = 1, At = at(-46, -30), Spread = 0, Boss = true },
		},
	},
	{
		-- Un teatro al aire libre: se sube por un teclado hasta un tablado de 5 por 5 losas.
		Id = "Isla8",
		Kind = "Island",
		Name = "Isla Compás",
		Subtitle = "Silencio, que va a empezar el concierto",
		Center = Vector3.new(360, 0, -15950),
		Radius = 290,
		Tier = 5,
		PierFrom = at(-229, 20),
		PierTo = at(-320, 20),
		BoatSpot = at(-348, 20),
		Fuel = { at(-86, 128), at(66, 208), at(222, 46), at(150, -168), at(-30, -206), at(-172, -94) },
		Chest = {
			At = at(104, -24),
			Coins = 340,
			Heart = 10,
			Items = { { Id = "pocionverde", Count = 1 }, { Id = "pociondorada", Count = 1 } },
			Ammo = 1,
		},
		Monsters = {
			{ Species = "coquero", Count = 4, At = at(-160, -84), Spread = 22, Y = 6 },
			{ Species = "cangrejo", Count = 5, At = at(40, 180), Spread = 22, Y = 6 },
			{ Species = "planta", Count = 3, At = at(214, 70), Spread = 20, Y = 6 },
			{ Species = "arana", Count = 4, At = at(130, -190), Spread = 20, Y = 6 },
			{ Species = "cangrejo", Count = 4, At = at(-50, -196), Spread = 20, Y = 6 },
			{ Species = "arana", Count = 3, At = at(-92, 138), Spread = 14, Y = 30 },
			{ Species = "chasquido", Count = 1, At = at(40, -24), Spread = 0, Boss = true },
		},
	},
	{
		-- Cuatro mástiles en lo más alto, y una manta que duerme entre ellos.
		Id = "Isla9",
		Kind = "Island",
		Name = "Isla Calambre",
		Subtitle = "Se te eriza el pelo nada más llegar",
		Center = Vector3.new(-365, 0, -17590),
		Radius = 300,
		Tier = 5,
		PierFrom = at(237, 30),
		PierTo = at(330, 30),
		BoatSpot = at(358, 30),
		Fuel = { at(180, 172), at(-40, 230), at(-236, 60), at(-190, -150), at(-10, -222), at(104, -120) },
		Chest = {
			At = at(-117, -14),
			Coins = 380,
			Heart = 10,
			Items = { { Id = "pocionverde", Count = 2 }, { Id = "pociondorada", Count = 1 } },
			Ammo = 1.25,
		},
		Monsters = {
			{ Species = "cangrejo", Count = 5, At = at(168, 128), Spread = 24, Y = 6 },
			{ Species = "arana", Count = 4, At = at(-30, 200), Spread = 20, Y = 6 },
			{ Species = "coquero", Count = 4, At = at(-218, 76), Spread = 20, Y = 6 },
			{ Species = "planta", Count = 3, At = at(-176, -170), Spread = 20, Y = 6 },
			{ Species = "cangrejo", Count = 4, At = at(-4, -200), Spread = 20, Y = 6 },
			{ Species = "arana", Count = 3, At = at(100, -106), Spread = 16, Y = 34 },
			{ Species = "manta", Count = 1, At = at(-50, -14), Spread = 0, Boss = true },
		},
	},
	{
		-- La tercera ciudad: otra copia de la primera.
		Id = "Puerto3",
		Kind = "City",
		Name = "Puerto 3",
		Subtitle = "Zona segura · tiendas · respiro",
		Center = Vector3.new(0, 0, -19130),
		Radius = 240,
		Tier = 5,
		Checkpoint = 3,
		PierFrom = at(84, 20),
		PierTo = at(38, 20),
		BoatSpot = at(10, 20),
		Fuel = {},
		Monsters = {},
	},

	-- Cuarto tramo: los tres últimos jefes. El tercero suelta la espada de fuego.
	{
		-- Un circo abandonado, con su carpa.
		Id = "Isla10",
		Kind = "Island",
		Name = "Isla Chistera",
		Subtitle = "¡Pasen y vean! ¡No parpadeen!",
		Center = Vector3.new(360, 0, -20740),
		Radius = 300,
		Tier = 6,
		PierFrom = at(-237, 30),
		PierTo = at(-330, 30),
		BoatSpot = at(-358, 30),
		Fuel = { at(-150, 160), at(60, 224), at(230, 30), at(150, -196), at(-20, -222), at(-88, -140) },
		Chest = {
			At = at(103, -20),
			Coins = 440,
			Heart = 10,
			Items = { { Id = "pocionverde", Count = 2 }, { Id = "pociondorada", Count = 1 } },
			Ammo = 1.25,
		},
		Monsters = {
			{ Species = "coquero", Count = 4, At = at(-150, 132), Spread = 24, Y = 6 },
			{ Species = "cangrejo", Count = 5, At = at(76, 190), Spread = 22, Y = 6 },
			{ Species = "arana", Count = 4, At = at(216, 0), Spread = 20, Y = 6 },
			{ Species = "planta", Count = 3, At = at(130, -206), Spread = 20, Y = 6 },
			{ Species = "coquero", Count = 4, At = at(-198, -40), Spread = 20, Y = 6 },
			{ Species = "arana", Count = 3, At = at(-84, -148), Spread = 14, Y = 32 },
			{ Species = "pulpini", Count = 1, At = at(46, -20), Spread = 0, Boss = true },
		},
	},
	{
		-- Un bosque muerto y un pozo sin luz.
		Id = "Isla11",
		Kind = "Island",
		Name = "Isla Candil",
		Subtitle = "Aquí la única luz no es de fiar",
		Center = Vector3.new(-365, 0, -22370),
		Radius = 290,
		Tier = 6,
		PierFrom = at(229, 20),
		PierTo = at(320, 20),
		BoatSpot = at(348, 20),
		Fuel = { at(108, 118), at(-60, 206), at(-222, 40), at(-160, -168), at(30, -208), at(160, -108) },
		Chest = {
			At = at(-40, 36),
			Coins = 500,
			Heart = 10,
			Items = { { Id = "pocionverde", Count = 2 }, { Id = "pociondorada", Count = 1 } },
			Ammo = 1.25,
		},
		Monsters = {
			{ Species = "arana", Count = 5, At = at(150, -84), Spread = 22, Y = 6 },
			{ Species = "planta", Count = 4, At = at(-50, 184), Spread = 22, Y = 6 },
			{ Species = "arana", Count = 4, At = at(-204, 70), Spread = 20, Y = 6 },
			{ Species = "cangrejo", Count = 5, At = at(-172, -140), Spread = 20, Y = 6 },
			{ Species = "coquero", Count = 3, At = at(50, -196), Spread = 20, Y = 6 },
			{ Species = "planta", Count = 3, At = at(104, 132), Spread = 14, Y = 32 },
			{ Species = "farolero", Count = 1, At = at(-40, -30), Spread = 0, Boss = true },
		},
	},
	{
		-- Un volcán convertido en taller. Su jefe suelta la espada de fuego.
		Id = "Isla12",
		Kind = "Island",
		Name = "Isla Yunque",
		Subtitle = "Los martillazos se oyen desde alta mar",
		Center = Vector3.new(360, 0, -24010),
		Radius = 300,
		Tier = 6,
		PierFrom = at(-237, 30),
		PierTo = at(-330, 30),
		BoatSpot = at(-358, 30),
		Fuel = { at(-90, 98), at(-20, 228), at(232, 50), at(170, -180), at(10, -222), at(-204, -110) },
		Chest = {
			At = at(114, -26),
			Coins = 600,
			Weapon = "espadafuego",
			Items = { { Id = "pocionverde", Count = 2 }, { Id = "pociondorada", Count = 2 } },
			Ammo = 1.5,
		},
		Monsters = {
			{ Species = "cangrejo", Count = 5, At = at(-200, 60), Spread = 20, Y = 6 },
			{ Species = "coquero", Count = 4, At = at(-10, 200), Spread = 20, Y = 6 },
			{ Species = "arana", Count = 4, At = at(214, 20), Spread = 20, Y = 6 },
			{ Species = "planta", Count = 4, At = at(150, -200), Spread = 20, Y = 6 },
			{ Species = "arana", Count = 4, At = at(-140, -150), Spread = 20, Y = 6 },
			{ Species = "coquero", Count = 3, At = at(-94, 92), Spread = 14, Y = 36 },
			{ Species = "forjamares", Count = 1, At = at(50, -26), Spread = 0, Boss = true },
		},
	},
	{
		-- La última ciudad: aquí preparan el barco para la batalla final.
		Id = "Puerto4",
		Kind = "City",
		Name = "Puerto 4",
		Subtitle = "La última parada antes del Tragamares",
		Center = Vector3.new(0, 0, -25550),
		Radius = 240,
		Tier = 6,
		Checkpoint = 4,
		Refit = true,
		PierFrom = at(84, 20),
		PierTo = at(38, 20),
		BoatSpot = at(10, 20),
		Fuel = {},
		Monsters = {},
	},

	{
		-- El final: el Faro Viejo y, a sus pies, la plaza de Su Piojeza. De camino, la batalla con el Tragamares (Arena, más
		-- abajo). Al vencerlo, este muelle pasa a ser el punto seguro: si naufragan en la plaza, el mar no se repite.
		Id = "FaroViejo",
		Kind = "Final",
		Name = "El Faro Viejo",
		Subtitle = "La primera luz del mar, a oscuras",
		Center = Vector3.new(0, 0, -27800),
		Radius = 170,
		Tier = 7,
		Checkpoint = 4,
		PierFrom = at(122, 30),
		PierTo = at(202, 30),
		BoatSpot = at(230, 30),
		Fuel = {},
		-- El cofre es su trono. Al abrirlo acaba el juego.
		Chest = { At = at(0, -52), Face = at(0, 14), Coins = 1000 },
		Monsters = { { Species = "piojeza", Count = 1, At = at(0, 14), Spread = 0, Boss = true } },
	},
}

-- Encuentros en mar abierto: se disparan cuando el barco pasa de esa Z. Son pocos: dos por tramo. Count es
-- para una persona sola; se suma un bicho por cada dos tripulantes más, pero entre todos dan las mismas monedas
-- (server/Services/Voyage).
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

	-- Al dejar la ciudad: aquí se estrenan las torretas, las púas y las minas.
	{ Z = -6820, Tier = 3, Species = "piranha", Count = 3 },
	{ Z = -7240, Tier = 3, Species = "tiburon", Count = 3 },

	{ Z = -8460, Tier = 4, Species = "medusa", Count = 3 },
	{ Z = -8900, Tier = 4, Species = "tiburon", Count = 2 },

	{ Z = -10080, Tier = 4, Species = "piranha", Count = 4 },
	{ Z = -10530, Tier = 4, Species = "tiburon", Count = 3 },

	{ Z = -11720, Tier = 4, Species = "medusa", Count = 4 },
	{ Z = -12140, Tier = 4, Species = "tiburon", Count = 3 },

	-- Al dejar la segunda ciudad
	{ Z = -13240, Tier = 4, Species = "piranha", Count = 4 },
	{ Z = -13660, Tier = 5, Species = "tiburon", Count = 3 },

	{ Z = -14880, Tier = 5, Species = "medusa", Count = 4 },
	{ Z = -15320, Tier = 5, Species = "tiburon", Count = 3 },

	{ Z = -16510, Tier = 5, Species = "piranha", Count = 5 },
	{ Z = -16960, Tier = 5, Species = "tiburon", Count = 3 },

	{ Z = -18150, Tier = 5, Species = "medusa", Count = 4 },
	{ Z = -18570, Tier = 5, Species = "tiburon", Count = 4 },

	-- Al dejar la tercera
	{ Z = -19660, Tier = 6, Species = "piranha", Count = 5 },
	{ Z = -20080, Tier = 6, Species = "tiburon", Count = 3 },

	{ Z = -21300, Tier = 6, Species = "medusa", Count = 5 },
	{ Z = -21740, Tier = 6, Species = "tiburon", Count = 4 },

	{ Z = -22930, Tier = 6, Species = "piranha", Count = 5 },
	{ Z = -23380, Tier = 6, Species = "tiburon", Count = 4 },

	{ Z = -24570, Tier = 6, Species = "medusa", Count = 5 },
	{ Z = -24990, Tier = 6, Species = "tiburon", Count = 4 },
}

return {
	WaterLevel = 0,
	SeabedY = -26,
	LobbyCenter = Vector3.new(0, 0, 3300),
	LobbyRadius = 230,
	Stops = Stops,
	Encounters = Encounters,
	-- La batalla final: el trozo de mar del que no se sale mientras dura. Sus colmillos de roca (BossConfig, tragamares) los pone
	-- la última isla.
	Arena = { Center = Vector3.new(0, 0, -27000), Reach = 430 },
	-- Nublado: el cielo se va cerrando entre From y To, y se despeja entre Until y Clear, al acercarse a la
	-- segunda ciudad. También navegando (client/View/SkyView).
	Gloom = { From = -6900, To = -7500, Until = -11700, Clear = -12300 },
	-- Hasta dónde llega el mar construido. Cada servidor construye solo el suyo (server/World).
	Sea = {
		-- Siempre con unos 1000 studs de agua por delante: es lo que se le carga a cada jugador. Más allá
		-- sigue un mar pintado (client/View/FarView).
		Lobby = { Min = at(-1280, 2048), Max = at(1280, 4608) },
		-- Solo en el archivo local, donde el lobby y la ruta están en el mismo mundo.
		Between = { Min = at(-1280, 1472), Max = at(1280, 2048) },
		Route = { Min = at(-1792, -29440), Max = at(1792, 1472) },
		-- El pasillo de la ruta: más allá, la corriente trae el barco de vuelta (shared/Simulation/BoatSim).
		Lane = { Side = 760, Back = 480 },
	},
}
