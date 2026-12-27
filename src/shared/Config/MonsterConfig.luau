--!strict
-- Bichos. Los diseños son genéricos (cliente: View/MonsterModels) y se pueden sustituir por un
-- modelo de verdad dejando uno con el mismo nombre en Assets/Monstruos.
--
-- "Tier" = qué tan mar adentro estás. Cada tier multiplica los números y elige una variante:
-- algunos bichos solo se hacen más fuertes y otros cambian (Trait).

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
	Height: number, -- altura del centro sobre el suelo con Scale = 1
	Aggro: number,
	Leash: number,
	Range: number, -- alcance del ataque
	Windup: number, -- aviso antes de golpear: tiempo para esquivar
	Cooldown: number,
	Coins: number,
	Weight: number, -- 1 = normal; más alto = se empuja menos
	ShotSpeed: number,
	BlastRadius: number,
	Variants: { Variant },
}

local rgb = Color3.fromRGB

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
		Health = 330, -- por tier 3 acaba cerca de 800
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
	-- Fuera de la ruta: el Rey Cangrejo del primer prototipo, por si se queda en otra isla.
	reycangrejo = {
		Behavior = "King",
		Health = 460, -- por tier 3 acaba cerca de 1100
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
}

return {
	Species = Species,
	Tiers = Tiers,
	-- Comportamientos de jefe: llevan barra de vida grande y no se les empuja.
	Bosses = { King = true, Spouter = true } :: { [string]: boolean },
	-- Charcos del cráter por los que se asoma el mini jefe, respecto al centro del cráter.
	Pools = { Vector2.new(0, 38), Vector2.new(-34, -20), Vector2.new(34, -20) },
	-- Quemadura (Trait "Fire" / "ígnea")
	Burn = { DamagePerTick = 3, Ticks = 4, Interval = 0.5 },
	MaxAlive = 42,
	PoseRate = 15, -- posiciones por segundo que se envían a los clientes
	ActivationDistance = 240,
}
