--!strict
-- MEJORAS Y ACCESORIOS DE ARMAS (el hueco está listo, el contenido viene después).
--
-- Cómo funciona ya mismo:
--   * Cada arma de cada jugador es un objeto en Player.Loadout con atributos:
--       Level = 1..n        y        Optic / Barrel / Magazine / Grip = "id_del_accesorio" o ""
--   * WeaponStats.resolve() mezcla base + nivel + accesorios. La simulación, el daño del
--     servidor y el HUD leen de ahí, así que un accesorio nuevo funciona en todo sin tocar código.
--
-- Para activar uno: ponle Available = true y véndelo en la tienda (ShopConfig, Kind = "Attachment").
-- Falta por programar esa compra: una función buy.Attachment en server/Services/Shop que ponga el id
-- del accesorio en el atributo de su hueco.

export type Modifier = {
	Mul: { [string]: number }?, -- multiplica el valor base
	Add: { [string]: number }?, -- suma al valor base
}

export type Attachment = Modifier & {
	Name: string,
	Text: string,
	Slot: string,
	Fits: { string },
	Price: number,
	Available: boolean,
}

local Slots = { "Optic", "Barrel", "Magazine", "Grip" }

-- Bonus por nivel, igual para todas las armas. Nivel 1 = base.
local Levels: { Modifier } = {
	{},
	{ Mul = { Damage = 1.15 } },
	{ Mul = { Damage = 1.3, ReloadTime = 0.9 } },
	{ Mul = { Damage = 1.5, ReloadTime = 0.8 } },
}

-- Ejemplos de referencia, todavía no se venden.
local Attachments: { [string]: Attachment } = {
	mira_catalejo = {
		Name = "Spyglass Sight",
		Text = "More accuracy and range",
		Slot = "Optic",
		Fits = { "revolver", "pistola", "r15", "metralleta", "ak47", "rifle", "arponera" },
		Price = 180,
		Available = false,
		Mul = { Spread = 0.5, Range = 1.25 },
	},
	canon_coral = {
		Name = "Coral Barrel",
		Text = "More damage, more recoil",
		Slot = "Barrel",
		Fits = { "revolver", "pistola", "trabuco", "r15", "metralleta", "ak47", "rifle" },
		Price = 220,
		Available = false,
		Mul = { Damage = 1.2, Kick = 1.3 },
	},
	cargador_caracola = {
		Name = "Seashell Magazine",
		Text = "More bullets per reload",
		Slot = "Magazine",
		Fits = { "revolver", "pistola", "trabuco", "r15", "metralleta", "ak47", "rifle" },
		Price = 200,
		Available = false,
		Mul = { Mag = 1.5 },
	},
}

return {
	Slots = Slots,
	Levels = Levels,
	Attachments = Attachments,
	MaxLevel = #Levels,
}
