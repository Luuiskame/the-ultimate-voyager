--!strict
-- Las armas. Se zarpa solo con Chispa: las demás se compran con monedas en los puertos (Checkpoint y Price)
-- o para siempre con Robux en la tienda del lobby (LobbyShopConfig), todas al mismo precio.
--
-- Cada puerto vende algo mejor que el anterior, y a su precio: no llega quien se salta islas o pelea poco. Al tocar
-- el daño o los precios, comprueba las cuentas de docs/GDD.md (secciones 6 y 9): la mejor no pega el doble que Chispa.
--
-- Estos son los valores BASE. Nadie los usa directamente: todo pasa por WeaponStats.resolve(),
-- que les suma el nivel y los accesorios (ver UpgradeConfig).
--
-- Para añadir un arma: su entrada aquí, su sitio en Order y su modelo en client/View/WeaponModels.

export type ComboStep = {
	Damage: number,
	Delay: number, -- hasta poder encadenar el siguiente golpe
	Reach: number,
	Arc: number, -- grados del abanico
	Lunge: number, -- velocidad del impulso hacia delante
	Knockback: number,
	Swing: string, -- animación (client/View/WeaponView): "derecha" | "izquierda" | "arriba" | "giro" | "cruz" | "reves"
}

export type AltFire = {
	-- "Fan" | "Blast" | "Duck" | "Grapple" | "Bash" | "Pierce" | "DashSlash" | "Slam" | "Whirl" | "Wave" | "Phoenix"
	Kind: string,
	Name: string,
	Text: string,
	Cooldown: number,
	Damage: number,
	Radius: number, -- alcance del golpe, media anchura ("Wave", "Phoenix", "Pierce") o grados ("Fan", "Blast", "Bash")
	Range: number,
	Speed: number,
	Knockback: number,
	Time: number?, -- "Whirl": cuánto dura el giro
	Tick: number?, -- "Whirl": cada cuánto golpea. "Fan": entre bala y bala
	Count: number?, -- "Fan": cuántas balas suelta (nil = las que queden)
}

-- Descarga: al dar el golpe `Step` del combo, salta a los bichos cercanos.
export type Chain = { Step: number, Count: number, Radius: number, Damage: number }

-- Quemadura: lo que tocan los golpes pierde `Damage` cada `Interval` segundos, `Ticks` veces. Cada golpe vuelve
-- a empezar la cuenta, no la suma.
export type Burn = { Damage: number, Ticks: number, Interval: number }

-- Estallido: al dar el golpe `Step` del combo, revienta alrededor del primero al que le dio.
export type Burst = { Step: number, Radius: number, Damage: number, Knockback: number }

export type WeaponDef = {
	Id: string,
	Slot: number, -- su posición en Order
	Name: string,
	Class: "Fuego" | "Cuerpo a cuerpo",
	Kind: "Hitscan" | "Projectile" | "Melee",
	Tagline: string,
	Price: number,
	Checkpoint: number, -- desde qué ciudad se vende: 1 (tras la isla 3), 2 (tras la 6), 3 (tras la 9). 0 = no se vende
	Prize: boolean?, -- solo la da un cofre (RouteConfig): ni se vende ni se presta en el lobby

	Auto: boolean,
	FireDelay: number,
	EquipTime: number,

	Mag: number, -- 0 = no usa munición
	ReserveStart: number,
	ReserveMax: number,
	InfiniteReserve: boolean,
	ReloadTime: number,
	AmmoPack: number, -- balas por paquete de tienda
	AmmoPrice: number,
	AmmoName: string,

	Damage: number,
	CritMultiplier: number,
	Pellets: number,
	Spread: number, -- grados
	Range: number,
	FalloffStart: number, -- a partir de aquí el daño baja...
	FalloffMin: number, -- ...hasta este multiplicador en Range
	Knockback: number,
	Radius: number, -- explosión (proyectiles)
	ProjectileSpeed: number,

	Kick: number, -- retroceso de cámara (grados)
	SelfPush: number, -- te empuja hacia atrás si estás en el aire
	Hover: number, -- te sostiene en el aire al disparar hacia abajo

	Combo: { ComboStep },
	Chain: Chain?,
	Burn: Burn?,
	Burst: Burst?,
	Alt: AltFire,
}

-- Lo que vale cada cosa si el arma no dice otra.
local GUN = {
	Class = "Fuego",
	Kind = "Hitscan",
	Auto = true,
	EquipTime = 0.22,
	ReserveStart = 0,
	ReserveMax = 0,
	InfiniteReserve = false,
	AmmoPack = 0,
	AmmoPrice = 0,
	AmmoName = "",
	Pellets = 1,
	Radius = 0,
	ProjectileSpeed = 0,
	Hover = 0,
	Combo = {},
}
local BLADE = {
	Class = "Cuerpo a cuerpo",
	Kind = "Melee",
	Auto = true,
	Mag = 0,
	ReserveStart = 0,
	ReserveMax = 0,
	InfiniteReserve = true,
	ReloadTime = 0,
	AmmoPack = 0,
	AmmoPrice = 0,
	AmmoName = "",
	CritMultiplier = 1,
	Pellets = 1,
	Spread = 0,
	FalloffStart = 20,
	FalloffMin = 1,
	Radius = 0,
	ProjectileSpeed = 0,
	SelfPush = 0,
	Hover = 0,
}

local Weapons: { [string]: any } = {
	-- La pistola: siempre contigo y la única que no se vende.
	revolver = {
		Name = "Chispa",
		Tagline = "Revólver certero. Nunca se queda sin balas.",
		Price = 0,
		Checkpoint = 0,
		FireDelay = 0.24,
		EquipTime = 0.18,
		Mag = 6,
		InfiniteReserve = true,
		ReloadTime = 0.85,
		Damage = 34,
		CritMultiplier = 1.8,
		Spread = 0.15,
		Range = 300,
		FalloffStart = 150,
		FalloffMin = 0.6,
		Knockback = 14,
		Kick = 1.5,
		SelfPush = 4,
		Alt = {
			Kind = "Fan",
			Name = "Abanico",
			Text = "Vacía el tambor de un tirón",
			Cooldown = 0,
			Tick = 0.075,
			Damage = 30,
			Radius = 4.2,
			Range = 120,
			Speed = 0,
			Knockback = 10,
		},
	},

	-- Primer puerto ---------------------------------------------------------------------------------

	pistola = {
		Name = "Pistola mejorada",
		Tagline = "Más rápida y con más balas. Tampoco se queda sin munición.",
		Price = 500,
		Checkpoint = 1,
		FireDelay = 0.19,
		EquipTime = 0.16,
		Mag = 10,
		InfiniteReserve = true,
		ReloadTime = 0.95,
		Damage = 30,
		CritMultiplier = 1.8,
		Spread = 0.2,
		Range = 300,
		FalloffStart = 160,
		FalloffMin = 0.6,
		Knockback = 13,
		Kick = 1.2,
		SelfPush = 4,
		Alt = {
			Kind = "Fan",
			Name = "Ráfaga",
			Text = "Vacía el cargador de un tirón",
			Cooldown = 0,
			Tick = 0.055,
			Damage = 26,
			Radius = 3.4,
			Range = 140,
			Speed = 0,
			Knockback = 10,
		},
	},

	trabuco = {
		Name = "Rompeolas",
		Tagline = "Trabuco de dos cañones. De cerca no perdona.",
		Price = 600,
		Checkpoint = 1,
		FireDelay = 0.42,
		Mag = 2,
		ReserveStart = 24,
		ReserveMax = 40,
		ReloadTime = 1.0,
		AmmoPack = 12,
		AmmoPrice = 20,
		AmmoName = "Cartuchos",
		Damage = 11,
		CritMultiplier = 1.4,
		Pellets = 10,
		Spread = 5.2,
		Range = 90,
		FalloffStart = 28,
		FalloffMin = 0.25,
		Knockback = 9,
		Kick = 4.5,
		SelfPush = 34,
		Alt = {
			Kind = "Blast",
			Name = "Salto de pólvora",
			Text = "Dispara los dos cañones: apunta al suelo y sal volando",
			Cooldown = 0.5,
			Damage = 11,
			Radius = 8,
			Range = 60,
			Speed = 86, -- fuerza con la que te lanza
			Knockback = 16,
		},
	},

	r15 = {
		Name = "R15",
		Tagline = "Rifle ligero: preciso y fácil de controlar.",
		Price = 750,
		Checkpoint = 1,
		FireDelay = 0.125,
		Mag = 30,
		ReserveStart = 120,
		ReserveMax = 240,
		ReloadTime = 1.4,
		AmmoPack = 60,
		AmmoPrice = 25,
		AmmoName = "Balas de R15",
		Damage = 18,
		CritMultiplier = 1.6,
		Spread = 0.7,
		Range = 280,
		FalloffStart = 130,
		FalloffMin = 0.6,
		Knockback = 5,
		Kick = 0.55,
		SelfPush = 2,
		Alt = {
			Kind = "Fan",
			Name = "Ráfaga certera",
			Text = "Seis balas clavadas en el mismo punto",
			Cooldown = 4,
			Tick = 0.05,
			Count = 6,
			Damage = 24,
			Radius = 0.25,
			Range = 280,
			Speed = 0,
			Knockback = 7,
		},
	},

	-- Segundo puerto --------------------------------------------------------------------------------

	metralleta = {
		Name = "Gaviota",
		Tagline = "Metralleta parlanchina. Hacia abajo, te hace flotar.",
		Price = 1200,
		Checkpoint = 2,
		FireDelay = 0.072,
		EquipTime = 0.24,
		Mag = 48,
		ReserveStart = 192,
		ReserveMax = 336,
		ReloadTime = 1.35,
		AmmoPack = 96,
		AmmoPrice = 25,
		AmmoName = "Balas de Gaviota",
		Damage = 13,
		CritMultiplier = 1.6,
		Spread = 1.7,
		Range = 220,
		FalloffStart = 80,
		FalloffMin = 0.5,
		Knockback = 3,
		Kick = 0.42,
		SelfPush = 2,
		Hover = 17,
		Alt = {
			Kind = "Duck",
			Name = "Pato bomba",
			Text = "Lanza un patito de hule que rebota... y explota",
			Cooldown = 6,
			Damage = 105,
			Radius = 15,
			Range = 220,
			Speed = 88,
			Knockback = 55,
		},
	},

	ak47 = {
		Name = "AK-47",
		Tagline = "Pega más fuerte que el R15... y patea más.",
		Price = 1400,
		Checkpoint = 2,
		FireDelay = 0.14,
		EquipTime = 0.24,
		Mag = 30,
		ReserveStart = 120,
		ReserveMax = 210,
		ReloadTime = 1.7,
		AmmoPack = 60,
		AmmoPrice = 30,
		AmmoName = "Balas de AK-47",
		Damage = 28,
		CritMultiplier = 1.5,
		Spread = 1.9,
		Range = 240,
		FalloffStart = 90,
		FalloffMin = 0.55,
		Knockback = 8,
		Kick = 0.95,
		SelfPush = 3,
		Alt = {
			Kind = "Bash",
			Name = "Culatazo",
			Text = "Aparta de un golpe a todo lo que tengas encima",
			Cooldown = 3.5,
			Damage = 60,
			Radius = 150,
			Range = 11,
			Speed = 46, -- impulso hacia delante
			Knockback = 78,
		},
	},

	rifle = {
		Name = "Rifle",
		Tagline = "Lento y de largo alcance. En el punto débil duele el doble.",
		Price = 1500,
		Checkpoint = 2,
		FireDelay = 0.8,
		EquipTime = 0.28,
		Mag = 5,
		ReserveStart = 25,
		ReserveMax = 45,
		ReloadTime = 1.8,
		AmmoPack = 15,
		AmmoPrice = 30,
		AmmoName = "Balas de rifle",
		Damage = 115,
		CritMultiplier = 2.2,
		Spread = 0,
		Range = 420,
		FalloffStart = 420,
		FalloffMin = 1,
		Knockback = 34,
		Kick = 4,
		SelfPush = 14,
		Alt = {
			Kind = "Pierce",
			Name = "Tiro perforante",
			Text = "Una bala que atraviesa a todos los que pille en fila",
			Cooldown = 6,
			Damage = 165,
			Radius = 1.6,
			Range = 420,
			Speed = 0,
			Knockback = 40,
		},
	},

	ancla = {
		Name = "Rompemareas",
		Tagline = "Un ancla enorme. Pesa mucho, pega muchísimo.",
		Price = 1300,
		Checkpoint = 2,
		FireDelay = 0.6,
		EquipTime = 0.3,
		Damage = 86,
		Range = 15,
		Knockback = 60,
		Kick = 2,
		Combo = {
			{ Damage = 76, Delay = 0.55, Reach = 15, Arc = 360, Lunge = 34, Knockback = 62, Swing = "giro" },
			{ Damage = 96, Delay = 0.7, Reach = 16, Arc = 150, Lunge = 40, Knockback = 80, Swing = "arriba" },
		},
		Alt = {
			Kind = "Slam",
			Name = "Anclazo",
			Text = "Saltas y caes como un meteorito. En el aire, cae directo",
			Cooldown = 4.5,
			Damage = 120,
			Radius = 20,
			Range = 24,
			Speed = 78, -- impulso del salto
			Knockback = 85,
		},
	},

	-- Tercer puerto ---------------------------------------------------------------------------------

	arponera = {
		Name = "Ballenera",
		Kind = "Projectile",
		Tagline = "Arpones explosivos y un gancho para volar.",
		Price = 2000,
		Checkpoint = 3,
		FireDelay = 0.3,
		EquipTime = 0.26,
		Mag = 1,
		ReserveStart = 16,
		ReserveMax = 28,
		ReloadTime = 0.95,
		AmmoPack = 8,
		AmmoPrice = 35,
		AmmoName = "Arpones",
		Damage = 130,
		CritMultiplier = 1.5,
		Spread = 0,
		Range = 340,
		FalloffStart = 340,
		FalloffMin = 1,
		Knockback = 42,
		Radius = 11,
		ProjectileSpeed = 260,
		Kick = 5,
		SelfPush = 18,
		Alt = {
			Kind = "Grapple",
			Name = "Gancho",
			Text = "Engánchate a lo que apuntes y sal disparado hacia allá",
			Cooldown = 1.4,
			Damage = 0,
			Radius = 0,
			Range = 190,
			Speed = 118,
			Knockback = 0,
		},
	},

	sable = {
		Name = "Viento",
		Tagline = "Sable veloz. Cada tajo te empuja hacia la pelea.",
		Price = 1900,
		Checkpoint = 3,
		FireDelay = 0.26,
		EquipTime = 0.14,
		Damage = 39,
		Range = 12,
		Knockback = 16,
		Kick = 0.6,
		Combo = {
			{ Damage = 38, Delay = 0.25, Reach = 12, Arc = 130, Lunge = 50, Knockback = 12, Swing = "derecha" },
			{ Damage = 38, Delay = 0.25, Reach = 12, Arc = 130, Lunge = 50, Knockback = 12, Swing = "izquierda" },
			{ Damage = 64, Delay = 0.4, Reach = 14, Arc = 110, Lunge = 66, Knockback = 40, Swing = "arriba" },
		},
		Alt = {
			Kind = "DashSlash",
			Name = "Tajo relámpago",
			Text = "Atraviesas a todos. Si derrotas a uno, puedes repetirlo al instante",
			Cooldown = 3.5,
			Damage = 82,
			Radius = 9,
			Range = 30,
			Speed = 135,
			Knockback = 18,
		},
	},

	hacha = {
		Name = "Hacha",
		Tagline = "Acero sobrio, cuero y un brillo de agua.",
		Price = 1800,
		Checkpoint = 3,
		FireDelay = 0.32,
		EquipTime = 0.18,
		Damage = 44,
		Range = 12,
		Knockback = 18,
		Kick = 0.8,
		Combo = {
			{ Damage = 44, Delay = 0.31, Reach = 12, Arc = 130, Lunge = 46, Knockback = 16, Swing = "derecha" },
			{ Damage = 44, Delay = 0.31, Reach = 12, Arc = 130, Lunge = 46, Knockback = 16, Swing = "izquierda" },
			{ Damage = 72, Delay = 0.46, Reach = 13, Arc = 110, Lunge = 56, Knockback = 44, Swing = "arriba" },
		},
		Alt = {
			Kind = "Whirl",
			Name = "Trompo",
			Text = "Giras sin parar golpeando a tu alrededor. Puedes moverte mientras giras",
			Cooldown = 5,
			Damage = 31,
			Radius = 11,
			Range = 0,
			Speed = 0,
			Knockback = 20,
			Time = 1.3,
			Tick = 0.26,
		},
	},

	-- La más cara. Su elemento es el rayo violeta: el último golpe del combo salta de bicho en bicho.
	espada = {
		Name = "Espada morada",
		Tagline = "Acero violeta que chisporrotea. Su último golpe salta de bicho en bicho.",
		Price = 2200,
		Checkpoint = 3,
		FireDelay = 0.25,
		EquipTime = 0.18,
		Damage = 45,
		Range = 13,
		Knockback = 16,
		Kick = 0.7,
		Combo = {
			{ Damage = 40, Delay = 0.24, Reach = 13, Arc = 130, Lunge = 50, Knockback = 12, Swing = "cruz" },
			{ Damage = 40, Delay = 0.24, Reach = 13, Arc = 130, Lunge = 50, Knockback = 12, Swing = "reves" },
			{ Damage = 46, Delay = 0.32, Reach = 13, Arc = 360, Lunge = 38, Knockback = 20, Swing = "giro" },
			{ Damage = 78, Delay = 0.44, Reach = 15, Arc = 120, Lunge = 68, Knockback = 46, Swing = "arriba" },
		},
		Chain = { Step = 4, Count = 3, Radius = 20, Damage = 32 },
		Alt = {
			Kind = "Wave",
			Name = "Luna violeta",
			Text = "Un tajo que sale volando y atraviesa a todos los que encuentra",
			Cooldown = 5,
			Damage = 105,
			Radius = 8,
			Range = 75,
			Speed = 150,
			Knockback = 46,
		},
	},

	-- Premio ----------------------------------------------------------------------------------------

	-- La que forjaba el último jefe de isla: sale de su cofre, justo antes de la batalla final. Todo lo que toca
	-- arde, el último golpe del combo revienta y su poder va y vuelve.
	espadafuego = {
		Name = "Espada de fuego",
		Tagline = "Recién salida de la forja. Lo que corta sigue ardiendo.",
		Price = 0,
		Checkpoint = 0,
		Prize = true,
		FireDelay = 0.25,
		EquipTime = 0.18,
		Damage = 44,
		Range = 14,
		Knockback = 16,
		Kick = 0.8,
		Combo = {
			{ Damage = 38, Delay = 0.24, Reach = 14, Arc = 130, Lunge = 52, Knockback = 12, Swing = "cruz" },
			{ Damage = 38, Delay = 0.24, Reach = 14, Arc = 130, Lunge = 52, Knockback = 12, Swing = "reves" },
			{ Damage = 44, Delay = 0.32, Reach = 14, Arc = 360, Lunge = 38, Knockback = 20, Swing = "giro" },
			{ Damage = 72, Delay = 0.46, Reach = 16, Arc = 120, Lunge = 70, Knockback = 46, Swing = "arriba" },
		},
		Burn = { Damage = 8, Ticks = 3, Interval = 0.5 },
		Burst = { Step = 4, Radius = 14, Damage = 22, Knockback = 40 },
		Alt = {
			Kind = "Phoenix",
			Name = "Fénix",
			Text = "Un ave de fuego que atraviesa a todos, da la vuelta y regresa a tu mano",
			Cooldown = 7,
			Damage = 85,
			Radius = 8,
			Range = 115,
			Speed = 125,
			Knockback = 30,
		},
	},
}

-- De fuego primero y, dentro de cada clase, por puerto. La posición es el hueco del arma en la simulación
-- (caben hasta 15: ver WeaponSim). Al reordenar o añadir no hay que tocar nada más.
local Order = {
	"revolver",
	"pistola",
	"trabuco",
	"r15",
	"metralleta",
	"ak47",
	"rifle",
	"arponera",
	"ancla",
	"sable",
	"hacha",
	"espada",
	"espadafuego",
}

for slot, id in Order do
	local def = Weapons[id]
	def.Id, def.Slot = id, slot
	for field, value in (if def.Combo then BLADE else GUN) :: { [string]: any } do
		if def[field] == nil then
			def[field] = value
		end
	end
end

return {
	Weapons = Weapons :: { [string]: WeaponDef },
	Order = Order,
	Starter = "revolver", -- con lo que zarpa todo el mundo
}
