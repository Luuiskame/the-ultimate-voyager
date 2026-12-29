--!strict
-- Bichos. Los de siempre son los Cachivaches, trastos del puerto que hacen de animal (dibujo: View/Flotsam); sus Id son
-- de cuando eran animales: cangrejo = nasa, planta = bocina de barco, coquero = impermeable, tiburon = bote de remos,
-- piranha = bota, medusa = paraguas, arana = lámpara de araña, aranita = candelabro y gallina = el cofre que huye. Los
-- jefes, en View/Bosses y View/MonsterModels. Cualquiera se sustituye por un modelo propio con su mismo Id en Assets/Monstruos.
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
	Trim: Color3?, -- la madera o el hierro de los bordes
	Glow: Color3?, -- la luz que lleva dentro, si no es la de siempre (View/Flotsam)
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
		Health = 58, -- por tier 7 acaba en 313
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
			{
				Name = "Pinchpot",
				Body = rgb(142, 110, 78),
				Accent = rgb(128, 46, 50),
				Scale = 1,
				Trim = rgb(80, 60, 50),
			},
			{
				Name = "Mama Pinchpot",
				Body = rgb(108, 112, 82),
				Accent = rgb(56, 112, 112),
				Scale = 1.18,
				Trim = rgb(64, 68, 54),
				Trait = "Split",
			},
			{
				Name = "Boompot",
				Body = rgb(82, 70, 66),
				Accent = rgb(146, 58, 40),
				Scale = 1.3,
				Trim = rgb(46, 42, 46),
				Trait = "Explode",
			},
			{
				Name = "Drowned Boompot",
				Body = rgb(104, 114, 116),
				Accent = rgb(58, 106, 100),
				Scale = 1.3,
				Trim = rgb(56, 62, 70),
				Trait = "Explode",
			},
			{
				Name = "Scrap Boompot",
				Body = rgb(138, 92, 64),
				Accent = rgb(178, 130, 58),
				Scale = 1.3,
				Trim = rgb(60, 56, 62),
				Trait = "Explode",
			},
			{
				Name = "Midnight Boompot",
				Body = rgb(62, 64, 90),
				Accent = rgb(186, 142, 62),
				Scale = 1.3,
				Trim = rgb(36, 36, 52),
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
			{
				Name = "Blowhard",
				Body = rgb(208, 198, 172),
				Accent = rgb(126, 44, 50),
				Scale = 1,
				Trim = rgb(84, 62, 50),
			},
			{
				Name = "Blowhard Trio",
				Body = rgb(62, 112, 110),
				Accent = rgb(186, 142, 62),
				Scale = 1.15,
				Trim = rgb(70, 66, 52),
				Trait = "Triple",
			},
			{
				Name = "Hothead Trio",
				Body = rgb(78, 70, 72),
				Accent = rgb(118, 44, 34),
				Scale = 1.25,
				Trim = rgb(46, 42, 46),
				Glow = rgb(196, 78, 22),
				Trait = "Triple",
			},
			{
				Name = "Drowned Hothead",
				Body = rgb(98, 118, 122),
				Accent = rgb(70, 52, 58),
				Scale = 1.25,
				Trim = rgb(56, 62, 70),
				Glow = rgb(196, 78, 22),
				Trait = "Triple",
			},
			{
				Name = "Scrap Hothead",
				Body = rgb(156, 102, 62),
				Accent = rgb(92, 42, 36),
				Scale = 1.25,
				Trim = rgb(60, 56, 62),
				Glow = rgb(196, 78, 22),
				Trait = "Triple",
			},
			{
				Name = "Midnight Hothead",
				Body = rgb(56, 60, 88),
				Accent = rgb(150, 112, 56),
				Scale = 1.25,
				Trim = rgb(36, 36, 52),
				Glow = rgb(196, 78, 22),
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
			{
				Name = "Slicker",
				Body = rgb(200, 154, 58),
				Accent = rgb(118, 48, 46),
				Scale = 1,
				Trim = rgb(54, 62, 76),
			},
			{
				Name = "Old Slicker",
				Body = rgb(58, 112, 108),
				Accent = rgb(150, 116, 80),
				Scale = 1.1,
				Trim = rgb(66, 58, 50),
			},
			{
				Name = "Oil Slicker",
				Body = rgb(84, 72, 72),
				Accent = rgb(160, 88, 46),
				Scale = 1.2,
				Trim = rgb(44, 42, 48),
				Trait = "Fire",
			},
			{
				Name = "Drowned Slicker",
				Body = rgb(84, 102, 120),
				Accent = rgb(66, 108, 102),
				Scale = 1.2,
				Trim = rgb(50, 56, 64),
				Trait = "Fire",
			},
			{
				Name = "Scrap Slicker",
				Body = rgb(152, 92, 58),
				Accent = rgb(178, 130, 58),
				Scale = 1.2,
				Trim = rgb(58, 54, 60),
				Trait = "Fire",
			},
			{
				Name = "Midnight Slicker",
				Body = rgb(60, 58, 90),
				Accent = rgb(186, 142, 62),
				Scale = 1.2,
				Trim = rgb(36, 36, 52),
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
			{ Name = "Rowdy", Body = rgb(50, 80, 102), Accent = rgb(134, 48, 50), Scale = 1, Trim = rgb(86, 64, 50) },
			{
				Name = "Anchorhead",
				Body = rgb(58, 106, 102),
				Accent = rgb(190, 146, 62),
				Scale = 1.2,
				Trim = rgb(70, 60, 50),
			},
			{
				Name = "Ironclad",
				Body = rgb(78, 76, 86),
				Accent = rgb(150, 84, 46),
				Scale = 1.35,
				Trim = rgb(52, 48, 52),
				Trait = "Armored",
			},
			{
				Name = "Drowned Ironclad",
				Body = rgb(92, 110, 116),
				Accent = rgb(58, 106, 100),
				Scale = 1.35,
				Trim = rgb(56, 62, 70),
				Trait = "Armored",
			},
			{
				Name = "Scrap Ironclad",
				Body = rgb(146, 94, 62),
				Accent = rgb(178, 130, 58),
				Scale = 1.35,
				Trim = rgb(60, 56, 62),
				Trait = "Armored",
			},
			{
				Name = "Midnight Ironclad",
				Body = rgb(54, 58, 88),
				Accent = rgb(186, 142, 62),
				Scale = 1.35,
				Trim = rgb(36, 36, 52),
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
			{
				Name = "Old Boot",
				Body = rgb(126, 86, 58),
				Accent = rgb(206, 190, 156),
				Scale = 1,
				Trim = rgb(56, 46, 44),
			},
			{
				Name = "Bigfoot",
				Body = rgb(60, 98, 88),
				Accent = rgb(190, 146, 62),
				Scale = 1.2,
				Trim = rgb(48, 52, 50),
			},
			{
				Name = "Hotfoot",
				Body = rgb(122, 48, 44),
				Accent = rgb(206, 160, 76),
				Scale = 1.2,
				Trim = rgb(44, 40, 44),
				Trait = "Explode",
			},
			{
				Name = "Drowned Hotfoot",
				Body = rgb(84, 102, 114),
				Accent = rgb(160, 176, 170),
				Scale = 1.2,
				Trim = rgb(50, 56, 64),
				Trait = "Explode",
			},
			{
				Name = "Scrap Hotfoot",
				Body = rgb(150, 94, 58),
				Accent = rgb(178, 130, 58),
				Scale = 1.2,
				Trim = rgb(58, 54, 60),
				Trait = "Explode",
			},
			{
				Name = "Midnight Hotfoot",
				Body = rgb(58, 58, 90),
				Accent = rgb(186, 142, 62),
				Scale = 1.2,
				Trim = rgb(36, 36, 52),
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
			{
				Name = "Umbrelly",
				Body = rgb(140, 48, 56),
				Accent = rgb(222, 211, 184),
				Scale = 1,
				Trim = rgb(86, 64, 50),
				Glow = rgb(196, 78, 22),
			},
			{
				Name = "Storm Umbrelly",
				Body = rgb(54, 78, 112),
				Accent = rgb(184, 196, 204),
				Scale = 1.2,
				Trim = rgb(60, 56, 62),
				Glow = rgb(196, 78, 22),
			},
			{
				Name = "Cinder Umbrelly",
				Body = rgb(70, 62, 66),
				Accent = rgb(178, 88, 46),
				Scale = 1.35,
				Trim = rgb(46, 42, 46),
				Glow = rgb(196, 78, 22),
			},
			{
				Name = "Drowned Umbrelly",
				Body = rgb(62, 108, 104),
				Accent = rgb(170, 184, 178),
				Scale = 1.35,
				Trim = rgb(56, 62, 70),
				Glow = rgb(196, 78, 22),
			},
			{
				Name = "Scrap Umbrelly",
				Body = rgb(152, 94, 58),
				Accent = rgb(190, 150, 86),
				Scale = 1.35,
				Trim = rgb(60, 56, 62),
				Glow = rgb(196, 78, 22),
			},
			{
				Name = "Midnight Umbrelly",
				Body = rgb(56, 54, 88),
				Accent = rgb(186, 142, 62),
				Scale = 1.35,
				Trim = rgb(36, 36, 52),
				Glow = rgb(196, 78, 22),
			},
		},
	},
	-- Los jefes de las primeras islas (R110): uno en cada una, cada vez un poco más duros. Con ellos se aprende a pelear con los
	-- de después, así que avisan con más tiempo y pegan poco. Sus guiones, en BossConfig.
	pescador = boss({
		Behavior = "Angler",
		Health = 1900, -- por tier 1 acaba cerca de 2450
		Damage = 8.4, -- por tier 1 acaba cerca de 9
		Speed = 26,
		Radius = 3.5,
		Height = 3.6,
		Aggro = 74,
		Coins = 45,
		Variants = {
			{ Name = "Cap'n Crabtree", Body = rgb(62, 90, 108), Accent = rgb(206, 186, 150), Scale = 1.7 },
		},
	}),
	entrenador = boss({
		Behavior = "Coach",
		Health = 1150, -- por tier 2 acaba cerca de 2290
		Damage = 4.9, -- por tier 2 acaba cerca de 7: es la segunda isla, y da muchos golpes pequeños
		Speed = 24,
		Radius = 2.8,
		Height = 3.3,
		Aggro = 72,
		Coins = 45,
		Variants = {
			{ Name = "Coach Puffer", Body = rgb(206, 148, 84), Accent = rgb(232, 218, 190), Scale = 1.9 },
		},
	}),
	banista = boss({
		Behavior = "Bather",
		Health = 880, -- por tier 3 acaba cerca de 2470
		Damage = 6.4, -- por tier 3 acaba cerca de 11
		Speed = 21,
		Radius = 3.4,
		Height = 3.4,
		Aggro = 104,
		Coins = 45,
		Variants = {
			{ Name = "Sir Sudsworth", Body = rgb(118, 108, 112), Accent = rgb(196, 176, 158), Scale = 1.8 },
		},
	}),
	costurera = boss({
		Behavior = "Seamstress",
		Health = 750, -- por tier 4 acaba cerca de 3100
		Damage = 6.6, -- por tier 4 acaba cerca de 12
		Speed = 25,
		Radius = 2.8,
		Height = 4,
		Aggro = 78,
		Coins = 45,
		Variants = {
			{ Name = "Madame Bobbin", Body = rgb(72, 98, 134), Accent = rgb(206, 210, 206), Scale = 1.75 },
		},
	}),
	diva = boss({
		Behavior = "Diva",
		Health = 840, -- por tier 4 acaba cerca de 3450
		Damage = 6.6, -- por tier 4 acaba cerca de 12
		Speed = 24,
		Radius = 2.8,
		Height = 5.4,
		Aggro = 78,
		Coins = 45,
		Variants = {
			{ Name = "Dame Jellybell", Body = rgb(192, 104, 130), Accent = rgb(230, 178, 190), Scale = 1.85 },
		},
	}),
	-- Lámparas de araña: se agachan (el aviso), saltan al círculo que marcan y descansan un momento.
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
			{ Name = "Candlelegs", Body = rgb(66, 66, 76), Accent = rgb(142, 46, 50), Scale = 1 },
			{ Name = "Candlelegs", Body = rgb(66, 66, 76), Accent = rgb(142, 46, 50), Scale = 1 },
			{ Name = "Candlelegs", Body = rgb(66, 66, 76), Accent = rgb(142, 46, 50), Scale = 1 },
			{ Name = "Candlelegs", Body = rgb(66, 66, 76), Accent = rgb(142, 46, 50), Scale = 1 },
			{ Name = "Brass Candlelegs", Body = rgb(160, 116, 56), Accent = rgb(58, 112, 112), Scale = 1 },
			{ Name = "Midnight Candlelegs", Body = rgb(54, 56, 88), Accent = rgb(186, 142, 62), Scale = 1 },
		},
	},
	-- Los candelabros que acuden cuando La Viuda Coronada atrapa a alguien en su telaraña.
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
			{ Name = "Wicklet", Body = rgb(150, 110, 56), Accent = rgb(142, 46, 50), Scale = 0.6 },
		},
	},
	-- El cofre que huye: no pega a nadie. Cómo corre y lo que suelta por el camino, más abajo, en Runaway.
	gallina = {
		Behavior = "Runaway",
		Health = 420, -- unos cuatro segundos acertándole siempre en la cabeza; corriendo tras él, diez o doce
		Damage = 0,
		Speed = 26,
		Radius = 2.7,
		Height = 3.6,
		Aggro = 64,
		Leash = 400,
		Range = 0,
		Windup = 0,
		Cooldown = 0,
		Coins = 24, -- lo que suelta al reventar
		Weight = 2,
		ShotSpeed = 0,
		BlastRadius = 0,
		Variants = {
			{
				Name = "Chicken Chest",
				Body = rgb(142, 102, 70),
				Accent = rgb(150, 44, 46),
				Scale = 1.1,
				Trim = rgb(58, 60, 70),
			},
			{
				Name = "Chicken Chest",
				Body = rgb(74, 122, 118),
				Accent = rgb(186, 142, 62),
				Scale = 1.1,
				Trim = rgb(70, 58, 52),
			},
			{
				Name = "Chicken Chest",
				Body = rgb(120, 52, 54),
				Accent = rgb(186, 142, 62),
				Scale = 1.1,
				Trim = rgb(50, 46, 52),
			},
		},
	},
	-- La jefa opcional de la sexta isla. Los números de su pelea están más abajo, en Widow.
	viuda = {
		Behavior = "Widow",
		Health = 1300, -- por tier 4 acaba cerca de 5320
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
			{ Name = "The Crowned Widow", Body = rgb(34, 32, 40), Accent = rgb(168, 38, 40), Scale = 1.8 },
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
			{ Name = "Cobweb", Body = rgb(196, 200, 206), Accent = rgb(160, 166, 176), Scale = 1 },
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
			{ Name = "King Crab", Body = rgb(150, 62, 60), Accent = rgb(206, 168, 76), Scale = 2.6 },
			{ Name = "King Crab", Body = rgb(118, 60, 96), Accent = rgb(206, 168, 76), Scale = 2.6 },
			{ Name = "King Crab", Body = rgb(96, 46, 54), Accent = rgb(206, 158, 62), Scale = 2.7 },
		},
	},
	-- Los jefes de las islas 7 a 12. Sus peleas están en BossConfig (los números) y en server/Services/Monsters/Bosses.
	inquilino = boss({
		Behavior = "Tenant",
		Health = 1480, -- por tier 5 acaba cerca de 8570
		Damage = 10.4, -- por tier 5 acaba cerca de 20
		Speed = 34,
		Radius = 3.9,
		Height = 3.4,
		Aggro = 78,
		Coins = 45,
		Variants = { { Name = "The Tenant", Body = rgb(164, 88, 58), Accent = rgb(210, 180, 142), Scale = 1.7 } },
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
		Variants = { { Name = "Maestro Snap", Body = rgb(170, 84, 66), Accent = rgb(204, 160, 72), Scale = 1.7 } },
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
			{ Name = "The Electric Blanket", Body = rgb(74, 88, 128), Accent = rgb(172, 140, 92), Scale = 1.5 },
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
		Variants = {
			{ Name = "The Great Octodini", Body = rgb(122, 74, 134), Accent = rgb(196, 152, 168), Scale = 1.6 },
		},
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
		Variants = { { Name = "The Lamplighter", Body = rgb(66, 62, 78), Accent = rgb(118, 96, 108), Scale = 1.7 } },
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
		Variants = { { Name = "Tideforger", Body = rgb(92, 104, 118), Accent = rgb(176, 178, 176), Scale = 1.8 } },
	}),
	-- La batalla final, en el mar. A él se le da en las esferas repartidas por su dibujo (client/View/Bosses/Tragamares): Radius
	-- es solo lo que el servidor tolera.
	tragamares = heavy(boss({
		Behavior = "Leviathan",
		Health = 4600, -- por tier 7 acaba en 40365
		Damage = 14.5, -- por tier 7 acaba en 33
		Speed = 60,
		Radius = 32,
		Height = 4,
		Span = 78,
		Aggro = 640,
		Coins = 0,
		Variants = {
			{ Name = "The Tragamares", Body = rgb(84, 66, 114), Accent = rgb(146, 134, 156), Scale = 1 },
		},
	})),
	-- Los que suelta en cubierta: la pista de quién lo maneja. Se suben a los cañones y los atascan.
	piojito = {
		Behavior = "Louse",
		Health = 26, -- por tier 7 acaba en 140: tres tiros de AK-47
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
			{ Name = "Nit", Body = rgb(164, 152, 138), Accent = rgb(196, 150, 62), Scale = 0.72 },
		},
	},
	-- Quien movía los hilos. En tierra, al pie del Faro Viejo.
	piojeza = boss({
		Behavior = "Puppeteer",
		Health = 1200, -- por tier 7 acaba en 10530
		Damage = 12, -- por tier 7 acaba en 28
		Speed = 58, -- por tier 7 acaba en 74: no hay quien le siga el paso
		Radius = 2.5,
		Height = 3,
		Aggro = 88,
		Coins = 130,
		Variants = {
			{ Name = "Her Lousiness", Body = rgb(186, 176, 160), Accent = rgb(206, 158, 58), Scale = 1.5 },
		},
	}),
	titereRoll = marionette("The Wooden Tenant", rgb(158, 78, 58), rgb(120, 86, 58)),
	titereSnap = marionette("Wooden Maestro Snap", rgb(44, 44, 56), rgb(196, 112, 92)),
	titereBolt = marionette("The Wooden Blanket", rgb(70, 92, 122), rgb(206, 168, 62)),
	titereCards = marionette("The Wooden Octodini", rgb(122, 74, 134), rgb(150, 50, 54)),
	titereGulp = marionette("The Wooden Lamplighter", rgb(66, 62, 78), rgb(112, 164, 62)),
	titereSlam = marionette("Wooden Tideforger", rgb(92, 104, 118), rgb(104, 70, 48)),
	-- Trucos de El Gran Pulpini: la chistera de los vasos y sus copias. Caen de un golpe.
	chistera = trick(
		"Cup",
		10,
		3.2,
		2.6,
		{ Name = "Top Hat", Body = rgb(48, 44, 58), Accent = rgb(140, 46, 52), Scale = 1.7 }
	),
	doble = trick(
		"Double",
		70,
		3.3,
		4.6,
		{ Name = "Octodini?", Body = rgb(122, 74, 134), Accent = rgb(196, 152, 168), Scale = 1.6 }
	),
	-- Muñeco del campo de tiro
	muneco = {
		Behavior = "Dummy",
		Health = 300, -- para que se note cuánto tarda cada arma en tumbarlo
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
			{ Name = "Dummy", Body = rgb(190, 164, 112), Accent = rgb(164, 70, 58), Scale = 1 },
		},
	},
}

-- Multiplicadores por profundidad. La vida sube menos que las armas de cada puerto (WeaponConfig): quien compra tumba a
-- los bichos cada vez en menos golpes, y a quien sigue con Chispa le cuestan más. Boss = el de la vida de los jefes, si
-- no es el de todos: así su pelea dura lo suyo aunque las armas peguen más.
type Tier = { Health: number, Boss: number?, Damage: number, Speed: number, Coins: number }
local Tiers: { Tier } = {
	{ Health = 1.1, Damage = 1.12, Speed = 1.03, Coins = 1 },
	{ Health = 1.7, Damage = 1.4, Speed = 1.12, Coins = 1.4 },
	{ Health = 2.4, Damage = 1.7, Speed = 1.2, Coins = 1.8 },
	{ Health = 2.8, Boss = 3.5, Damage = 1.8, Speed = 1.22, Coins = 1.8 },
	{ Health = 3.6, Boss = 4.95, Damage = 1.95, Speed = 1.24, Coins = 1.85 },
	{ Health = 4.6, Boss = 6.4, Damage = 2.15, Speed = 1.26, Coins = 2 },
	{ Health = 5.4, Boss = 7.5, Damage = 2.3, Speed = 1.28, Coins = 2.2 },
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

-- El cofre que huye (gallina). Sale en algunas islas; al ver a alguien echa a correr, con cada golpe suelta monedas y, si no lo
-- revientan a tiempo, escarba y desaparece.
local Runaway = {
	Chance = 0.45, -- en cada isla...
	Dry = 2, -- ...y seguro, si en las dos anteriores no ha salido
	Seconds = 30, -- lo que aguanta desde que echa a correr
	Run = 2.5, -- corre este rato...
	Rest = 1, -- ...y se para a coger aire
	Near = 52, -- con alguien más cerca corre; si no, solo trota
	Look = 12, -- a cuántos studs mira si hay sitio por donde tirar
	Roam = 90, -- más lejos de donde estaba solo va si no le queda otra
	Drops = 6, -- cuántas veces suelta monedas...
	Spill = 4, -- ...y cuántas cada vez (por la isla: Coins, en Tiers)
	Dig = 1.1, -- lo que tarda en enterrarse
}

-- El corro: hasta dónde se pelea con un jefe de isla y qué pasa con quien se queda fuera (server/Services/Monsters/Ring).
local Ring = {
	-- Cuánto más allá de su arena (Arena, en BossConfig) llega, si el jefe no dice otra cosa con Ring. Es, más o menos, el suelo
	-- llano de su guarida: fuera empiezan las rocas del borde.
	Margin = 12,
	Perch = 13, -- subirse a algo más alto que esto también es estar fuera...
	Sink = 5, -- ...y quedarse así de hundido bajo su suelo, también
	Drop = 18, -- a quien ya peleaba se le espera aunque haya caído hasta aquí (un piso)
	Tell = 7, -- cada cuánto se le explica a quien dispara desde fuera
	-- Segundos que se puede estar fuera, sin alejarse del todo, antes de que vengan los hilos. Cada vez, Less menos, hasta Least.
	Patience = 7,
	Less = 1.5,
	Least = 3.5,
	Warn = 4, -- cuántos faltan cuando aparece la cuenta atrás
	Hurry = 1.6, -- disparando desde fuera pasan más deprisa
	Haul = 1.2, -- lo que dura el vuelo...
	Depth = 0.5, -- ...hasta qué parte del radio lo meten...
	Clear = 26, -- ...y a cuántos studs del jefe, si puede ser
	-- Los trastos que lo esperan dentro la primera vez, la segunda y de ahí en adelante
	Pests = { 0, 1, 2 },
	Pest = "cangrejo",
	PestScale = 0.65,
	PestHealth = 0.5,
	Gap = 1.3, -- los que no son de los suyos también pegan por turnos
}

return {
	Species = Species,
	Ring = Ring,
	Runaway = Runaway,
	Tiers = Tiers,
	-- Por cuánto se multiplica la vida de todos los jefes (los de Bosses), ni sus secuaces ni sus trucos.
	BossHealth = 1.17,
	-- Comportamientos de jefe: llevan barra de vida grande y no se les empuja.
	Bosses = {
		King = true,
		Widow = true,
		Angler = true,
		Coach = true,
		Bather = true,
		Seamstress = true,
		Diva = true,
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
	-- Quemadura (Trait "Fire" / "ígnea")
	Burn = { DamagePerTick = 3, Ticks = 4, Interval = 0.5 },
	MaxAlive = 42,
	PoseRate = 15, -- posiciones por segundo que se envían a los clientes
	ActivationDistance = 240,
}
