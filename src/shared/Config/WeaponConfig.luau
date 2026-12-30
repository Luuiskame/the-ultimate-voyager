--!strict
-- Las armas. Se zarpa solo con Chispa: las demás se compran con monedas en los puertos (Checkpoint y Price)
-- o para siempre con Robux en la tienda del lobby (LobbyShopConfig).
--
-- Lo que se compra se nota: frente a Chispa, el primer puerto pega más de vez y media; el segundo, dos y media; el
-- tercero, más del triple, y la espada de fuego, casi cuatro veces. Y cada puerto, a su precio: no llega quien se salta
-- islas o pelea poco. Al tocar el daño o los precios, comprueba las cuentas de docs/GDD.md (secciones 6 y 9) y la vida
-- de bichos y jefes por tramo (Tiers, en MonsterConfig), que sube menos que las armas.
--
-- Las balas no se acaban nunca: solo hay que recargar (Mag y ReloadTime).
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
	Lunge: number, -- velocidad a la que te lleva al avanzar (de lado, menos; hacia atrás, nada: MovementSim.lunge)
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
	Class: "Ranged" | "Melee",
	Kind: "Hitscan" | "Projectile" | "Melee",
	Tagline: string,
	Price: number,
	Checkpoint: number, -- desde qué ciudad se vende: 1 (tras la isla 3), 2 (tras la 6), 3 (tras la 9). 0 = no se vende
	Prize: boolean?, -- solo la da un cofre (RouteConfig): ni se vende ni se presta en el lobby

	Auto: boolean,
	FireDelay: number,
	EquipTime: number,

	Mag: number, -- lo que dispara antes de recargar. 0 = no usa balas
	ReloadTime: number,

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
	Class = "Ranged",
	Kind = "Hitscan",
	Auto = true,
	EquipTime = 0.22,
	Pellets = 1,
	Radius = 0,
	ProjectileSpeed = 0,
	Hover = 0,
	Combo = {},
}
local BLADE = {
	Class = "Melee",
	Kind = "Melee",
	Auto = true,
	Mag = 0,
	ReloadTime = 0,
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
		Name = "Spark",
		Tagline = "A trusty revolver: small, loyal and always ready.",
		Price = 0,
		Checkpoint = 0,
		FireDelay = 0.24,
		EquipTime = 0.18,
		Mag = 6,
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
			Name = "Fan the Hammer",
			Text = "Empties the cylinder in one go",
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
		Name = "Upgraded Pistol",
		Tagline = "Spark's big sister: faster, and it reloads less often.",
		Price = 600,
		Checkpoint = 1,
		FireDelay = 0.18,
		EquipTime = 0.16,
		Mag = 10,
		ReloadTime = 0.95,
		Damage = 41,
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
			Name = "Burst",
			Text = "Empties the magazine in one go",
			Cooldown = 0,
			Tick = 0.055,
			Damage = 36,
			Radius = 3.4,
			Range = 140,
			Speed = 0,
			Knockback = 10,
		},
	},

	trabuco = {
		Name = "Breakwater",
		Tagline = "Double-barreled blunderbuss. Up close, it shows no mercy.",
		Price = 700,
		Checkpoint = 1,
		FireDelay = 0.42,
		Mag = 2,
		ReloadTime = 1.0,
		Damage = 17,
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
			Name = "Powder Jump",
			Text = "Fires both barrels: aim at the ground and go flying",
			Cooldown = 0.5,
			Damage = 17,
			Radius = 8,
			Range = 60,
			Speed = 86, -- fuerza con la que te lanza
			Knockback = 16,
		},
	},

	r15 = {
		Name = "R15",
		Tagline = "Light rifle: accurate and easy to control.",
		Price = 850,
		Checkpoint = 1,
		FireDelay = 0.115,
		Mag = 30,
		ReloadTime = 1.35,
		Damage = 26,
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
			Name = "Tight Burst",
			Text = "Six bullets, all in the same spot",
			Cooldown = 4,
			Tick = 0.05,
			Count = 6,
			Damage = 36,
			Radius = 0.25,
			Range = 280,
			Speed = 0,
			Knockback = 7,
		},
	},

	-- Segundo puerto --------------------------------------------------------------------------------

	metralleta = {
		Name = "Seagull",
		Tagline = "A chatty submachine gun. Aim down and it keeps you afloat.",
		Price = 1300,
		Checkpoint = 2,
		FireDelay = 0.072,
		EquipTime = 0.24,
		Mag = 60,
		ReloadTime = 1.35,
		Damage = 23,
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
			Name = "Duck Bomb",
			Text = "Launches a rubber duck that bounces... and explodes",
			Cooldown = 6,
			Damage = 190,
			Radius = 16,
			Range = 220,
			Speed = 88,
			Knockback = 55,
		},
	},

	ak47 = {
		Name = "AK-47",
		Tagline = "Hits harder than the R15... and kicks harder too.",
		Price = 1500,
		Checkpoint = 2,
		FireDelay = 0.135,
		EquipTime = 0.24,
		Mag = 30,
		ReloadTime = 1.6,
		Damage = 47,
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
			Name = "Stock Bash",
			Text = "Knocks back everything that's on top of you",
			Cooldown = 3.5,
			Damage = 115,
			Radius = 150,
			Range = 11,
			Speed = 46, -- impulso hacia delante
			Knockback = 78,
		},
	},

	rifle = {
		Name = "Rifle",
		Tagline = "Slow, with a long reach. Weak points hurt double.",
		Price = 1600,
		Checkpoint = 2,
		FireDelay = 0.8,
		EquipTime = 0.28,
		Mag = 5,
		ReloadTime = 1.8,
		Damage = 235,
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
			Name = "Piercing Shot",
			Text = "One bullet that goes through everyone in its path",
			Cooldown = 6,
			Damage = 335,
			Radius = 1.6,
			Range = 420,
			Speed = 0,
			Knockback = 40,
		},
	},

	ancla = {
		Name = "Tidebreaker",
		Tagline = "A huge anchor. Weighs a lot, hits even more.",
		Price = 1400,
		Checkpoint = 2,
		FireDelay = 0.6,
		EquipTime = 0.3,
		Damage = 152,
		Range = 15,
		Knockback = 60,
		Kick = 2,
		Combo = {
			{ Damage = 135, Delay = 0.55, Reach = 15, Arc = 360, Lunge = 34, Knockback = 62, Swing = "giro" },
			{ Damage = 172, Delay = 0.7, Reach = 16, Arc = 150, Lunge = 40, Knockback = 80, Swing = "arriba" },
		},
		Alt = {
			Kind = "Slam",
			Name = "Anchor Slam",
			Text = "Jump and land like a meteor. In midair, it drops straight down",
			Cooldown = 4.5,
			Damage = 225,
			Radius = 20,
			Range = 24,
			Speed = 78, -- impulso del salto
			Knockback = 85,
		},
	},

	-- Tercer puerto ---------------------------------------------------------------------------------

	arponera = {
		Name = "Whaler",
		Kind = "Projectile",
		Tagline = "Explosive harpoons, and a hook to fly with.",
		Price = 2200,
		Checkpoint = 3,
		FireDelay = 0.3,
		EquipTime = 0.26,
		Mag = 1,
		ReloadTime = 0.95,
		Damage = 250,
		CritMultiplier = 1.5,
		Spread = 0,
		Range = 340,
		FalloffStart = 340,
		FalloffMin = 1,
		Knockback = 42,
		Radius = 12,
		ProjectileSpeed = 260,
		Kick = 5,
		SelfPush = 18,
		Alt = {
			Kind = "Grapple",
			Name = "Grapple",
			Text = "Hook onto whatever you aim at and shoot off towards it",
			Cooldown = 1.4,
			Damage = 0,
			Radius = 0,
			Range = 190,
			Speed = 118,
			Knockback = 0,
		},
	},

	sable = {
		Name = "Gale",
		Tagline = "A swift saber. Every slash pushes you into the fight.",
		Price = 2100,
		Checkpoint = 3,
		FireDelay = 0.26,
		EquipTime = 0.14,
		Damage = 74,
		Range = 12,
		Knockback = 16,
		Kick = 0.6,
		Combo = {
			{ Damage = 74, Delay = 0.25, Reach = 12, Arc = 130, Lunge = 50, Knockback = 12, Swing = "derecha" },
			{ Damage = 74, Delay = 0.25, Reach = 12, Arc = 130, Lunge = 50, Knockback = 12, Swing = "izquierda" },
			{ Damage = 124, Delay = 0.4, Reach = 14, Arc = 110, Lunge = 66, Knockback = 40, Swing = "arriba" },
		},
		Alt = {
			Kind = "DashSlash",
			Name = "Lightning Slash",
			Text = "Cut through everyone. Take one down and you can do it again right away",
			Cooldown = 3.5,
			Damage = 165,
			Radius = 9,
			Range = 30,
			Speed = 135,
			Knockback = 18,
		},
	},

	hacha = {
		Name = "Axe",
		Tagline = "Plain steel, leather and a glint of water.",
		Price = 2000,
		Checkpoint = 3,
		FireDelay = 0.32,
		EquipTime = 0.18,
		Damage = 84,
		Range = 12,
		Knockback = 18,
		Kick = 0.8,
		Combo = {
			{ Damage = 84, Delay = 0.31, Reach = 12, Arc = 130, Lunge = 46, Knockback = 16, Swing = "derecha" },
			{ Damage = 84, Delay = 0.31, Reach = 12, Arc = 130, Lunge = 46, Knockback = 16, Swing = "izquierda" },
			{ Damage = 142, Delay = 0.46, Reach = 13, Arc = 110, Lunge = 56, Knockback = 44, Swing = "arriba" },
		},
		Alt = {
			Kind = "Whirl",
			Name = "Spinning Top",
			Text = "Spin nonstop, hitting all around you. You can move while you spin",
			Cooldown = 5,
			Damage = 62,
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
		Name = "Purple Sword",
		Tagline = "Violet steel that crackles. Its last hit jumps from foe to foe.",
		Price = 2400,
		Checkpoint = 3,
		FireDelay = 0.25,
		EquipTime = 0.18,
		Damage = 90,
		Range = 13,
		Knockback = 16,
		Kick = 0.7,
		Combo = {
			{ Damage = 82, Delay = 0.24, Reach = 13, Arc = 130, Lunge = 50, Knockback = 12, Swing = "cruz" },
			{ Damage = 82, Delay = 0.24, Reach = 13, Arc = 130, Lunge = 50, Knockback = 12, Swing = "reves" },
			{ Damage = 94, Delay = 0.32, Reach = 13, Arc = 360, Lunge = 38, Knockback = 20, Swing = "giro" },
			{ Damage = 164, Delay = 0.44, Reach = 15, Arc = 120, Lunge = 68, Knockback = 46, Swing = "arriba" },
		},
		Chain = { Step = 4, Count = 3, Radius = 20, Damage = 64 },
		Alt = {
			Kind = "Wave",
			Name = "Violet Moon",
			Text = "A slash that flies off and goes through everyone it meets",
			Cooldown = 5,
			Damage = 210,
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
		Name = "Fire Sword",
		Tagline = "Fresh from the forge. Whatever it cuts keeps burning.",
		Price = 0,
		Checkpoint = 0,
		Prize = true,
		FireDelay = 0.25,
		EquipTime = 0.18,
		Damage = 86,
		Range = 14,
		Knockback = 16,
		Kick = 0.8,
		Combo = {
			{ Damage = 74, Delay = 0.24, Reach = 14, Arc = 130, Lunge = 52, Knockback = 12, Swing = "cruz" },
			{ Damage = 74, Delay = 0.24, Reach = 14, Arc = 130, Lunge = 52, Knockback = 12, Swing = "reves" },
			{ Damage = 86, Delay = 0.32, Reach = 14, Arc = 360, Lunge = 38, Knockback = 20, Swing = "giro" },
			{ Damage = 142, Delay = 0.46, Reach = 16, Arc = 120, Lunge = 70, Knockback = 46, Swing = "arriba" },
		},
		Burn = { Damage = 16, Ticks = 3, Interval = 0.5 },
		Burst = { Step = 4, Radius = 14, Damage = 44, Knockback = 40 },
		Alt = {
			Kind = "Phoenix",
			Name = "Phoenix",
			Text = "A bird of fire that goes through everyone, turns around and flies back to your hand",
			Cooldown = 7,
			Damage = 180,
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
