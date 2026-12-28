--!strict
-- Bichos. Los diseños son genéricos (cliente: View/MonsterModels) y se pueden sustituir por un
-- modelo de verdad dejando uno con el mismo nombre en Assets/Monstruos.
--
-- "Tier" = qué tan mar adentro estás. Cada tier multiplica los números y elige una variante:
-- algunos bichos solo se hacen más fuertes y otros cambian (Trait). La vida de los jefes sube, además, con BossHealth
-- (abajo del todo): las que se dicen aquí ya lo cuentan.

export type Variant = {
	Name: string,
	Body: Color3,
	Accent: Color3,
	Scale: number,
	Trait: string?, -- "Split" | "Explode" | "Triple" | "Fire" | "Armored"
}

export type Species = {
	Behavior: string,
	Health: number,
	Damage: number,
	Speed: number,
	Radius: number, -- radio del cuerpo con Scale = 1 (golpes y separación)
	Span: number?, -- los enormes: hasta dónde llega su cuerpo desde el centro, para dar por buenos los golpes
	Height: number, -- altura del centro sobre el suelo con Scale = 1
	Aggro: number,
	Leash: number,
	Range: number, -- alcance del ataque
	Windup: number, -- aviso antes de golpear: tiempo para esquivar
	Cooldown: number,
	Coins: number,
	Weight: number, -- 1 = normal; más alto = se empuja menos
	CrewHealth: number?, -- vida de más por cada tripulante extra. Si no se dice, GameConfig.CrewHealthScale
	ShotSpeed: number,
	BlastRadius: number,
	Variants: { Variant },
}

local rgb = Color3.fromRGB

-- Lo que comparten los jefes con guion: sus tiempos y alcances van en BossConfig.
type BossEntry = {
	Behavior: string,
	Health: number,
	Damage: number,
	Speed: number,
	Radius: number,
	Height: number,
	Aggro: number, -- desde el centro de su arena: quien esté más lejos no pelea
	Coins: number,
	Span: number?,
	Variants: { Variant },
}
local function boss(entry: BossEntry): Species
	return {
		Behavior = entry.Behavior,
		Health = entry.Health,
		Damage = entry.Damage,
		Speed = entry.Speed,
		Radius = entry.Radius,
		Height = entry.Height,
		Aggro = entry.Aggro,
		Leash = entry.Aggro,
		Range = entry.Aggro,
		Windup = 0,
		Cooldown = 0,
		Coins = entry.Coins,
		CrewHealth = 0.55, -- con menos, una tripulación grande se saltaría media pelea
		Weight = 100,
		ShotSpeed = 0,
		BlastRadius = 0,
		Span = entry.Span,
		Variants = entry.Variants,
	}
end

-- No lo empuja nadie.
local function heavy(entry: Species): Species
	entry.Weight = 1000
	return entry
end

-- Lo que saca un jefe y no pelea por su cuenta: lo mueve él.
local function trick(behavior: string, health: number, radius: number, height: number, variant: Variant): Species
	return heavy(boss({
		Behavior = behavior,
		Health = health,
		Damage = 0,
		Speed = 0,
		Radius = radius,
		Height = height,
		Aggro = 0,
		Coins = 0,
		Variants = { variant },
	}))
end

-- Las marionetas de Su Piojeza: cada una imita a un jefe de isla. También las mueve ella, pero estas aguantan unos tiros.
local function marionette(name: string, body: Color3, accent: Color3): Species
	local doll = heavy(boss({
		Behavior = "Marionette",
		Health = 58, -- por tier 7 acaba en 255
		Damage = 0,
		Speed = 0,
		Radius = 2.7,
		Height = 3.8,
		Aggro = 0,
		Coins = 0,
		Variants = { { Name = name, Body = body, Accent = accent, Scale = 1.15 } },
	}))
	doll.CrewHealth = 0.3 -- con más gente también salen más: a cada persona le toca romper más o menos lo mismo
	return doll
end

local Species: { [string]: Species } = {
	cangrejo = {
		Behavior = "Chaser",
		Health = 70,
		Damage = 12,
		Speed = 21,
		Radius = 3.4,
		Height = 2.2,
		Aggro = 78,
		Leash = 130,
		Range = 7.5,
		Windup = 0.42,
		Cooldown = 1.15,
		Coins = 4,
		Weight = 1,
		ShotSpeed = 0,
		BlastRadius = 11,
		Variants = {
			{ Name = "Cangrejo playero", Body = rgb(158, 74, 58), Accent = rgb(206, 178, 140), Scale = 1 },
			{
				Name = "Cangrejo musgoso",
				Body = rgb(86, 110, 72),
				Accent = rgb(162, 166, 112),
				Scale = 1.18,
				Trait = "Split",
			},
			{
				Name = "Cangrejo magma",
				Body = rgb(66, 58, 62),
				Accent = rgb(226, 104, 34),
				Scale = 1.3,
				Trait = "Explode",
			},
		},
	},
	planta = {
		Behavior = "Turret",
		Health = 85,
		Damage = 11,
		Speed = 0,
		Radius = 3,
		Height = 4,
		Aggro = 95,
		Leash = 95,
		Range = 95,
		Windup = 0.5,
		Cooldown = 2.1,
		Coins = 5,
		Weight = 100,
		ShotSpeed = 62,
		BlastRadius = 0,
		Variants = {
			{ Name = "Planta escupidora", Body = rgb(84, 122, 66), Accent = rgb(168, 72, 92), Scale = 1 },
			{
				Name = "Planta trillizos",
				Body = rgb(66, 112, 94),
				Accent = rgb(124, 82, 146),
				Scale = 1.15,
				Trait = "Triple",
			},
			{
				Name = "Planta ígnea",
				Body = rgb(78, 66, 64),
				Accent = rgb(214, 96, 40),
				Scale = 1.25,
				Trait = "Triple",
			},
		},
	},
	coquero = {
		Behavior = "Lobber",
		Health = 58,
		Damage = 17,
		Speed = 20,
		Radius = 2.6,
		Height = 2.8,
		Aggro = 88,
		Leash = 130,
		Range = 66,
		Windup = 0.45,
		Cooldown = 2.5,
		Coins = 5,
		Weight = 0.8,
		ShotSpeed = 0,
		BlastRadius = 7.5,
		Variants = {
			{ Name = "Mono coquero", Body = rgb(112, 82, 58), Accent = rgb(196, 164, 124), Scale = 1 },
			{ Name = "Mono frutero", Body = rgb(152, 106, 54), Accent = rgb(212, 188, 142), Scale = 1.1 },
			{
				Name = "Mono volcánico",
				Body = rgb(72, 64, 70),
				Accent = rgb(202, 124, 74),
				Scale = 1.2,
				Trait = "Fire",
			},
		},
	},
	-- Salta a cubierta, muerde a la tripulación y vuelve al agua.
	tiburon = {
		Behavior = "Boarder",
		Health = 150,
		Damage = 15,
		Speed = 96,
		Radius = 5.5,
		Height = -0.4,
		Aggro = 400,
		Leash = 700,
		Range = 6,
		Windup = 0.9,
		Cooldown = 3.4,
		Coins = 14, -- en el mar salen pocos: cada uno vale más
		Weight = 2.4,
		ShotSpeed = 0,
		BlastRadius = 0,
		Variants = {
			{ Name = "Tiburoncín", Body = rgb(92, 116, 136), Accent = rgb(204, 210, 212), Scale = 1 },
			{ Name = "Tiburón martillo", Body = rgb(74, 88, 112), Accent = rgb(190, 198, 206), Scale = 1.2 },
			{
				Name = "Tiburón blindado",
				Body = rgb(68, 66, 76),
				Accent = rgb(206, 126, 62),
				Scale = 1.35,
				Trait = "Armored",
			},
		},
	},
	piranha = {
		Behavior = "Leaper",
		Health = 26,
		Damage = 8,
		Speed = 24,
		Radius = 2,
		Height = 1.8,
		Aggro = 500,
		Leash = 900,
		Range = 5,
		Windup = 0.32,
		Cooldown = 1.1,
		Coins = 4,
		Weight = 0.5,
		ShotSpeed = 0,
		BlastRadius = 7,
		Variants = {
			{ Name = "Piraña voladora", Body = rgb(176, 108, 62), Accent = rgb(212, 184, 124), Scale = 1 },
			{ Name = "Piraña glotona", Body = rgb(142, 70, 90), Accent = rgb(208, 170, 168), Scale = 1.2 },
			{
				Name = "Piraña petardo",
				Body = rgb(140, 52, 46),
				Accent = rgb(222, 164, 66),
				Scale = 1.2,
				Trait = "Explode",
			},
		},
	},
	-- Flota en tu camino; si el barco la toca, trepa por la borda y busca a alguien para explotar.
	medusa = {
		Behavior = "Drifter",
		Health = 22,
		Damage = 24,
		Speed = 7,
		Radius = 3.2,
		Height = 0.6,
		Aggro = 90,
		Leash = 400,
		Range = 8,
		Windup = 0.85,
		Cooldown = 0,
		Coins = 4,
		Weight = 0.6,
		ShotSpeed = 0,
		BlastRadius = 12,
		Variants = {
			{ Name = "Medusa bomba", Body = rgb(172, 112, 146), Accent = rgb(226, 200, 214), Scale = 1 },
			{ Name = "Medusa eléctrica", Body = rgb(100, 118, 172), Accent = rgb(188, 212, 230), Scale = 1.2 },
			{ Name = "Medusa volcánica", Body = rgb(178, 86, 56), Accent = rgb(230, 184, 110), Scale = 1.35 },
		},
	},
	-- Mini jefe opcional de la tercera isla. El nombre y el aspecto los elige quien dirige el juego:
	-- hasta entonces es un muñeco gris con un signo de interrogación. Se cambia el nombre aquí y el
	-- modelo en Assets/Monstruos/minijefe.
	-- Vive en charcos: se asoma, lanza globos de agua y un chorro que te manda por los aires.
	minijefe = {
		Behavior = "Spouter",
		Health = 330, -- por tier 3 acaba cerca de 930
		Damage = 7, -- por tier 3 acaba cerca de 12: es el primer jefe, y poco difícil
		Speed = 0,
		Radius = 4.2,
		Height = 6,
		Aggro = 74,
		Leash = 90,
		Range = 80,
		Windup = 1.15,
		Cooldown = 1.5,
		Coins = 40,
		Weight = 100,
		ShotSpeed = 0,
		BlastRadius = 8,
		Variants = {
			{ Name = "MINI JEFE", Body = rgb(168, 176, 190), Accent = rgb(110, 205, 255), Scale = 1.6 },
		},
	},
	-- Arañas de las islas 4 a 6: se agachan (el aviso), saltan al círculo que marcan y descansan un momento.
	arana = {
		Behavior = "Pouncer",
		Health = 44,
		Damage = 9,
		Speed = 25,
		Radius = 2.8,
		Height = 1.9,
		Aggro = 78,
		Leash = 130,
		Range = 26, -- desde dónde salta
		Windup = 0.55,
		Cooldown = 1.5,
		Coins = 4,
		Weight = 0.9,
		ShotSpeed = 0,
		BlastRadius = 5.5, -- el círculo donde cae
		Variants = {
			{ Name = "Araña", Body = rgb(66, 62, 72), Accent = rgb(150, 54, 48), Scale = 1 },
		},
	},
	-- Las que acuden cuando La Viuda Coronada atrapa a alguien en su telaraña.
	aranita = {
		Behavior = "Pouncer",
		Health = 13, -- cae de uno o dos golpes
		Damage = 2.8, -- por tier 4 acaba en 5
		Speed = 24,
		Radius = 2.8,
		Height = 1.9,
		Aggro = 90,
		Leash = 130,
		Range = 18,
		Windup = 0.6,
		Cooldown = 1.7,
		Coins = 0,
		Weight = 0.5,
		ShotSpeed = 0,
		BlastRadius = 4.5,
		Variants = {
			{ Name = "Araña pequeña", Body = rgb(84, 74, 82), Accent = rgb(150, 54, 48), Scale = 0.6 },
		},
	},
	-- La jefa opcional de la sexta isla. Los números de su pelea están más abajo, en Widow.
	viuda = {
		Behavior = "Widow",
		Health = 1300, -- por tier 4 acaba cerca de 4260
		Damage = 10, -- por tier 4 acaba en 18
		Speed = 43, -- por tier 4 acaba cerca de 52: corre más que nadie
		Radius = 3.6,
		Height = 2.7,
		Aggro = 74, -- la guarida, desde su centro
		Leash = 90,
		Range = 90,
		Windup = 0.7,
		Cooldown = 0.5,
		Coins = 50,
		Weight = 100,
		ShotSpeed = 0,
		BlastRadius = 10,
		Variants = {
			{ Name = "La Viuda Coronada", Body = rgb(34, 32, 40), Accent = rgb(168, 38, 40), Scale = 1.8 },
		},
	},
	-- La telaraña que envuelve a quien atrapa: sus compañeros la rompen a golpes.
	tela = {
		Behavior = "Web",
		Health = 30, -- no sube con el tier: un golpe o dos
		Damage = 0,
		Speed = 0,
		Radius = 3,
		Height = 3,
		Aggro = 0,
		Leash = 0,
		Range = 0,
		Windup = 0,
		Cooldown = 0,
		Coins = 0,
		Weight = 100,
		ShotSpeed = 0,
		BlastRadius = 0,
		Variants = {
			{ Name = "Telaraña", Body = rgb(196, 200, 206), Accent = rgb(160, 166, 176), Scale = 1 },
		},
	},
	-- Fuera de la ruta: el Rey Cangrejo del primer prototipo, por si se queda en otra isla.
	reycangrejo = {
		Behavior = "King",
		Health = 460, -- por tier 3 acaba cerca de 1290
		Damage = 17,
		Speed = 17,
		Radius = 3.1, -- se multiplica por Scale (≈ 8 studs)
		Height = 2.1,
		Aggro = 95,
		Leash = 120,
		Range = 15,
		Windup = 0.6,
		Cooldown = 1.7,
		Coins = 80,
		Weight = 12,
		ShotSpeed = 0,
		BlastRadius = 17,
		Variants = {
			{ Name = "Rey Cangrejo", Body = rgb(150, 62, 60), Accent = rgb(206, 168, 76), Scale = 2.6 },
			{ Name = "Rey Cangrejo", Body = rgb(118, 60, 96), Accent = rgb(206, 168, 76), Scale = 2.6 },
			{ Name = "Rey Cangrejo", Body = rgb(96, 46, 54), Accent = rgb(206, 158, 62), Scale = 2.7 },
		},
	},
	-- Los jefes de las islas 7 a 12. Sus peleas están en BossConfig (los números) y en server/Services/Monsters/Bosses.
	inquilino = boss({
		Behavior = "Tenant",
		Health = 1480, -- por tier 5 acaba cerca de 5700
		Damage = 10.4, -- por tier 5 acaba cerca de 20
		Speed = 34,
		Radius = 3.9,
		Height = 3.4,
		Aggro = 78,
		Coins = 45,
		Variants = { { Name = "El Inquilino", Body = rgb(164, 88, 58), Accent = rgb(210, 180, 142), Scale = 1.7 } },
	}),
	chasquido = boss({
		Behavior = "Maestro",
		Health = 1560,
		Damage = 11.2,
		Speed = 32,
		Radius = 3.1,
		Height = 4.4,
		Aggro = 78,
		Coins = 52,
		Variants = { { Name = "Maestro Chasquido", Body = rgb(170, 84, 66), Accent = rgb(204, 160, 72), Scale = 1.7 } },
	}),
	manta = boss({
		Behavior = "Blanket",
		Health = 1700,
		Damage = 12.6,
		Speed = 34,
		Radius = 5,
		Height = 2,
		Aggro = 84,
		Coins = 60,
		Variants = {
			{ Name = "La Manta Eléctrica", Body = rgb(74, 88, 128), Accent = rgb(172, 140, 92), Scale = 1.5 },
		},
	}),
	pulpini = boss({
		Behavior = "Magician",
		Health = 1540,
		Damage = 11.6,
		Speed = 34,
		Radius = 3.3,
		Height = 4.6,
		Aggro = 78,
		Coins = 68,
		Variants = { { Name = "El Gran Pulpini", Body = rgb(122, 74, 134), Accent = rgb(196, 152, 168), Scale = 1.6 } },
	}),
	farolero = boss({
		Behavior = "Lantern",
		Health = 1690,
		Damage = 12.4,
		Speed = 30,
		Radius = 4.4,
		Height = 4.4,
		Aggro = 80,
		Coins = 76,
		Variants = { { Name = "El Farolero", Body = rgb(66, 62, 78), Accent = rgb(118, 96, 108), Scale = 1.7 } },
	}),
	forjamares = boss({
		Behavior = "Smith",
		Health = 1820,
		Damage = 13.2,
		Speed = 36,
		Radius = 3.4,
		Height = 5,
		Aggro = 82,
		Coins = 90,
		Variants = { { Name = "Forjamares", Body = rgb(92, 104, 118), Accent = rgb(176, 178, 176), Scale = 1.8 } },
	}),
	-- La batalla final, en el mar. A él se le da en las esferas repartidas por su dibujo (client/View/Bosses/Tragamares): Radius
	-- es solo lo que el servidor tolera.
	tragamares = heavy(boss({
		Behavior = "Leviathan",
		Health = 4600, -- por tier 7 acaba en 23680
		Damage = 14.5, -- por tier 7 acaba en 33
		Speed = 60,
		Radius = 32,
		Height = 4,
		Span = 78,
		Aggro = 640,
		Coins = 0,
		Variants = {
			{ Name = "El Tragamares", Body = rgb(84, 66, 114), Accent = rgb(146, 134, 156), Scale = 1 },
		},
	})),
	-- Los que suelta en cubierta: la pista de quién lo maneja. Se suben a los cañones y los atascan.
	piojito = {
		Behavior = "Louse",
		Health = 26, -- por tier 7 acaba en 114: tres o cuatro tiros
		Damage = 3.4, -- y en 8
		Speed = 17,
		Radius = 3.2,
		Height = 2,
		Aggro = 200,
		Leash = 200,
		Range = 7,
		Windup = 0.55,
		Cooldown = 1.6,
		Coins = 0,
		Weight = 0.6,
		ShotSpeed = 0,
		BlastRadius = 0,
		Variants = {
			{ Name = "Piojito", Body = rgb(164, 152, 138), Accent = rgb(196, 150, 62), Scale = 0.72 },
		},
	},
	-- Quien movía los hilos. En tierra, al pie del Faro Viejo.
	piojeza = boss({
		Behavior = "Puppeteer",
		Health = 1200, -- por tier 7 acaba en 6177
		Damage = 12, -- por tier 7 acaba en 28
		Speed = 58, -- por tier 7 acaba en 74: no hay quien le siga el paso
		Radius = 2.5,
		Height = 3,
		Aggro = 88,
		Coins = 130,
		Variants = {
			{ Name = "Su Piojeza", Body = rgb(186, 176, 160), Accent = rgb(206, 158, 58), Scale = 1.5 },
		},
	}),
	titereRoll = marionette("El Inquilino de madera", rgb(158, 78, 58), rgb(120, 86, 58)),
	titereSnap = marionette("Maestro Chasquido de madera", rgb(44, 44, 56), rgb(196, 112, 92)),
	titereBolt = marionette("La Manta de madera", rgb(70, 92, 122), rgb(206, 168, 62)),
	titereCards = marionette("El Gran Pulpini de madera", rgb(122, 74, 134), rgb(150, 50, 54)),
	titereGulp = marionette("El Farolero de madera", rgb(66, 62, 78), rgb(112, 164, 62)),
	titereSlam = marionette("Forjamares de madera", rgb(92, 104, 118), rgb(104, 70, 48)),
	-- Trucos de El Gran Pulpini: la chistera de los vasos y sus copias. Caen de un golpe.
	chistera = trick(
		"Cup",
		10,
		3.2,
		2.6,
		{ Name = "Chistera", Body = rgb(48, 44, 58), Accent = rgb(140, 46, 52), Scale = 1.7 }
	),
	doble = trick(
		"Double",
		45,
		3.3,
		4.6,
		{ Name = "¿Pulpini?", Body = rgb(122, 74, 134), Accent = rgb(196, 152, 168), Scale = 1.6 }
	),
	-- Muñeco del campo de tiro
	muneco = {
		Behavior = "Dummy",
		Health = 150,
		Damage = 0,
		Speed = 0,
		Radius = 2.4,
		Height = 3.4,
		Aggro = 0,
		Leash = 0,
		Range = 0,
		Windup = 0,
		Cooldown = 0,
		Coins = 0,
		Weight = 1.4,
		ShotSpeed = 0,
		BlastRadius = 0,
		Variants = {
			{ Name = "Muñeco", Body = rgb(190, 164, 112), Accent = rgb(164, 70, 58), Scale = 1 },
		},
	},
}

-- Multiplicadores por profundidad.
local Tiers = {
	{ Health = 1.1, Damage = 1.12, Speed = 1.03, Coins = 1 },
	{ Health = 1.7, Damage = 1.4, Speed = 1.12, Coins = 1.4 },
	{ Health = 2.4, Damage = 1.7, Speed = 1.2, Coins = 1.8 },
	{ Health = 2.8, Damage = 1.8, Speed = 1.22, Coins = 1.8 },
	{ Health = 3.3, Damage = 1.95, Speed = 1.24, Coins = 1.85 },
	{ Health = 3.9, Damage = 2.15, Speed = 1.26, Coins = 2 },
	{ Health = 4.4, Damage = 2.3, Speed = 1.28, Coins = 2.2 },
}

-- La pelea con La Viuda Coronada. Para hacerla más fácil o más difícil, casi todo está aquí; el daño y la
-- vida, en su especie. Los tiempos van en segundos y Damage multiplica el de la especie.
local Widow = {
	Arena = 52, -- hasta dónde corre y salta, desde el centro de la guarida
	Forget = 6, -- si se queda sola este rato, se cura y se vuelve a dormir
	Rest = 3.4, -- tras un salto, un láser y una telaraña se queda quieta y enseña la barriga
	Belly = 1.25, -- lo que duele entonces cualquier golpe (y en la barriga, además, es crítico)
	Helmet = 0.5, -- lo que duele de frente el resto del tiempo: el casco la cubre
	Run = 1, -- lo que dura cada carrera, como mucho
	-- Lead = cuánto se adelanta a quien va corriendo. Con 0 bastaría con no pararse; así hay que mirar el aviso y
	-- cambiar de rumbo, frenar o usar el dash.
	-- Se agacha (Crouch), marca dónde cae (Warn) y salta.
	Jump = { Crouch = 0.6, Warn = 0.25, Lead = 0.75, Flight = 0.55, Damage = 0.9 },
	-- El casco se pone rojo (Glow), fija la línea (Warn) y dispara. Shots = cuántas veces seguidas; con menos de
	-- media vida, una más. Desde la segunda avisa antes (Again) y apunta más cerca de donde estás (AgainLead): la
	-- primera se esquiva cambiando de rumbo y las otras, sin pararse.
	Laser = {
		Glow = 0.75,
		Again = 0.35,
		Warn = 0.7,
		Lead = 0.75,
		AgainLead = 0.35,
		Time = 0.35,
		Length = 92,
		Width = 7,
		Damage = 1,
		Shots = 2,
	},
	-- Count = cuántas lanza: una por delante y otra encima. Con menos de media vida, una más. Hold = lo que tarda
	-- en romperse sola. Free = lo que tarda en poder atrapar otra vez a la misma persona.
	Web = {
		Warn = 0.5,
		Lead = 0.85,
		Flight = 0.9,
		Radius = 9,
		Count = 2,
		Hold = 3,
		Free = 8,
		Spiders = 2,
		MaxSpiders = 6,
	},
}

return {
	Species = Species,
	Tiers = Tiers,
	-- Por cuánto se multiplica la vida de todos los jefes (los de Bosses), ni sus secuaces ni sus trucos.
	BossHealth = 1.17,
	-- Comportamientos de jefe: llevan barra de vida grande y no se les empuja.
	Bosses = {
		King = true,
		Spouter = true,
		Widow = true,
		Tenant = true,
		Maestro = true,
		Blanket = true,
		Magician = true,
		Lantern = true,
		Smith = true,
		Leviathan = true,
		Puppeteer = true,
	} :: { [string]: boolean },
	-- Cosas que se golpean pero no son bichos: su vida no cambia con el tier.
	Props = { Dummy = true, Web = true, Cup = true, Double = true } :: { [string]: boolean },
	Widow = Widow,
	-- Charcos del cráter por los que se asoma el mini jefe, respecto al centro del cráter.
	Pools = { Vector2.new(0, 38), Vector2.new(-34, -20), Vector2.new(34, -20) },
	-- Quemadura (Trait "Fire" / "ígnea")
	Burn = { DamagePerTick = 3, Ticks = 4, Interval = 0.5 },
	MaxAlive = 42,
	PoseRate = 15, -- posiciones por segundo que se envían a los clientes
	ActivationDistance = 240,
}
