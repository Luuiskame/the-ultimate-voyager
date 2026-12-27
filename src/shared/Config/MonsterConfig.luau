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
		Coins = 8,
		Weight = 1,
		ShotSpeed = 0,
		BlastRadius = 11,
		Variants = {
			{ Name = "Cangrejo playero", Body = rgb(255, 98, 82), Accent = rgb(255, 190, 120), Scale = 1 },
			{
				Name = "Cangrejo musgoso",
				Body = rgb(70, 190, 110),
				Accent = rgb(190, 240, 120),
				Scale = 1.18,
				Trait = "Split",
			},
			{
				Name = "Cangrejo magma",
				Body = rgb(70, 45, 60),
				Accent = rgb(255, 130, 30),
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
		Coins = 9,
		Weight = 100,
		ShotSpeed = 62,
		BlastRadius = 0,
		Variants = {
			{ Name = "Planta escupidora", Body = rgb(80, 200, 90), Accent = rgb(255, 90, 160), Scale = 1 },
			{
				Name = "Planta trillizos",
				Body = rgb(40, 170, 130),
				Accent = rgb(190, 90, 255),
				Scale = 1.15,
				Trait = "Triple",
			},
			{
				Name = "Planta ígnea",
				Body = rgb(90, 60, 70),
				Accent = rgb(255, 110, 30),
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
		Coins = 10,
		Weight = 0.8,
		ShotSpeed = 0,
		BlastRadius = 7.5,
		Variants = {
			{ Name = "Mono coquero", Body = rgb(170, 110, 60), Accent = rgb(255, 215, 160), Scale = 1 },
			{ Name = "Mono frutero", Body = rgb(230, 150, 40), Accent = rgb(255, 235, 170), Scale = 1.1 },
			{
				Name = "Mono volcánico",
				Body = rgb(95, 70, 85),
				Accent = rgb(255, 160, 80),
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
		Coins = 45, -- en el mar salen pocos: cada uno vale más
		Weight = 2.4,
		ShotSpeed = 0,
		BlastRadius = 0,
		Variants = {
			{ Name = "Tiburoncín", Body = rgb(90, 160, 220), Accent = rgb(240, 250, 255), Scale = 1 },
			{ Name = "Tiburón martillo", Body = rgb(90, 110, 200), Accent = rgb(225, 235, 255), Scale = 1.2 },
			{
				Name = "Tiburón blindado",
				Body = rgb(80, 60, 90),
				Accent = rgb(255, 150, 60),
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
		Coins = 10,
		Weight = 0.5,
		ShotSpeed = 0,
		BlastRadius = 7,
		Variants = {
			{ Name = "Piraña voladora", Body = rgb(255, 150, 60), Accent = rgb(255, 230, 120), Scale = 1 },
			{ Name = "Piraña glotona", Body = rgb(230, 70, 140), Accent = rgb(255, 200, 220), Scale = 1.2 },
			{
				Name = "Piraña petardo",
				Body = rgb(200, 50, 50),
				Accent = rgb(255, 210, 60),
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
		Coins = 10,
		Weight = 0.6,
		ShotSpeed = 0,
		BlastRadius = 12,
		Variants = {
			{ Name = "Medusa bomba", Body = rgb(255, 140, 210), Accent = rgb(255, 230, 250), Scale = 1 },
			{ Name = "Medusa eléctrica", Body = rgb(130, 150, 255), Accent = rgb(220, 240, 255), Scale = 1.2 },
			{ Name = "Medusa volcánica", Body = rgb(255, 110, 60), Accent = rgb(255, 220, 120), Scale = 1.35 },
		},
	},
	-- Mini jefe opcional de la tercera isla. El nombre y el aspecto los elige quien dirige el juego:
	-- hasta entonces es un muñeco gris con un signo de interrogación. Se cambia el nombre aquí y el
	-- modelo en Assets/Monstruos/minijefe.
	-- Vive en charcos: se asoma, lanza globos de agua y un chorro que te manda por los aires.
	minijefe = {
		Behavior = "Spouter",
		Health = 330, -- por tier 3 acaba cerca de 700
		Damage = 7, -- por tier 3 acaba cerca de 10: es el primer jefe, y poco difícil
		Speed = 0,
		Radius = 4.2,
		Height = 6,
		Aggro = 74,
		Leash = 90,
		Range = 80,
		Windup = 1.15,
		Cooldown = 1.5,
		Coins = 60,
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
		Health = 460, -- por tier 3 acaba cerca de 970
		Damage = 17,
		Speed = 17,
		Radius = 3.1, -- se multiplica por Scale (≈ 8 studs)
		Height = 2.1,
		Aggro = 95,
		Leash = 120,
		Range = 15,
		Windup = 0.6,
		Cooldown = 1.7,
		Coins = 150,
		Weight = 12,
		ShotSpeed = 0,
		BlastRadius = 17,
		Variants = {
			{ Name = "Rey Cangrejo", Body = rgb(255, 80, 90), Accent = rgb(255, 215, 70), Scale = 2.6 },
			{ Name = "Rey Cangrejo", Body = rgb(200, 60, 150), Accent = rgb(255, 215, 70), Scale = 2.6 },
			{ Name = "Rey Cangrejo", Body = rgb(150, 50, 70), Accent = rgb(255, 200, 50), Scale = 2.7 },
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
			{ Name = "Muñeco", Body = rgb(235, 200, 130), Accent = rgb(255, 90, 90), Scale = 1 },
		},
	},
}

-- Multiplicadores por profundidad.
local Tiers = {
	{ Health = 1, Damage = 1, Speed = 1, Coins = 1 },
	{ Health = 1.5, Damage = 1.25, Speed = 1.08, Coins = 1.4 },
	{ Health = 2.1, Damage = 1.5, Speed = 1.15, Coins = 1.9 },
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
