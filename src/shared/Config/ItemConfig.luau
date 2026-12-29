--!strict
-- Lo que se lleva en la bolsa: curaciones y barriles. Todo se guarda, se ordena y se puede soltar para que
-- lo recoja otra persona. Su aspecto está en shared/LootModels.
-- La tecla de curarse usa SIEMPRE la primera curación de la bolsa: por eso importa el orden.
-- Nada de esto se recoge solo: hay que acercarse y pulsar su aviso. Lo único que se recoge al pasar son las monedas.
--
-- Curarse lleva su tiempo: `Use` segundos comiendo o bebiendo, sin correr y sin atacar (atacar lo corta, y no se gasta), y
-- luego la vida entra poco a poco en otros `Over`. Quien se cura en plena pelea tiene que buscar el momento.

export type Item = {
	Name: string,
	Text: string,
	Color: Color3,
	Heal: number, -- vida que da
	Use: number, -- segundos que se tarda en tomarlo
	Over: number, -- y segundos que tarda después en hacer todo su efecto
	Drink: boolean?, -- se bebe (si no, se come)
	Fuel: number?, -- barril: lo que da al echarlo en la caldera
	Stack: number, -- cuántos iguales caben en un hueco
	Heavy: boolean?, -- pesa: ni flota ni caduca, y un haz de luz dice de lejos dónde está
	Chance: number, -- con qué frecuencia lo sueltan los bichos, comparado con los demás
}

local rgb = Color3.fromRGB

local Items: { [string]: Item } = {
	mango = {
		Name = "Mango",
		Text = "Heals 25",
		Color = rgb(214, 142, 62),
		Heal = 25,
		Use = 1.5,
		Over = 1,
		Stack = 3,
		Chance = 6,
	},
	coco = {
		Name = "Fresh Coconut",
		Text = "Heals 50",
		Color = rgb(150, 110, 78),
		Heal = 50,
		Use = 2.6,
		Over = 2,
		Drink = true,
		Stack = 3,
		Chance = 2.5,
	},
	pocionroja = {
		Name = "Red Potion",
		Text = "Heals 40, and it kicks in fast",
		Color = rgb(196, 54, 58),
		Heal = 40,
		Use = 1.8,
		Over = 1,
		Drink = true,
		Stack = 3,
		Chance = 1.5,
	},
	pocionverde = {
		Name = "Green Potion",
		Text = "Heals 80 little by little, even while you're being hit",
		Color = rgb(74, 158, 92),
		Heal = 80,
		Use = 1.8,
		Over = 8,
		Drink = true,
		Stack = 3,
		Chance = 0.5,
	},
	pociondorada = {
		Name = "Golden Potion",
		Text = "Full health, but it's a big bottle",
		Color = rgb(222, 172, 60),
		Heal = 1000,
		Use = 3.5,
		Over = 2,
		Drink = true,
		Stack = 2,
		Chance = 0.2,
	},
	-- Hay que cargarlo hasta la caldera del barco. Ocupa un hueco entero.
	barril = {
		Name = "Barrel",
		Text = "Fuel: toss it in the boat's boiler",
		Color = rgb(150, 74, 56),
		Heal = 0,
		Use = 0,
		Over = 0,
		Fuel = 20,
		Stack = 1,
		Heavy = true,
		Chance = 0,
	},
}

return table.freeze({
	Items = Items,
	-- Orden en el que se enseñan.
	Order = { "mango", "coco", "pocionroja", "pocionverde", "pociondorada", "barril" },
	Slots = 6, -- huecos de la bolsa
	-- Con qué se empieza cada viaje.
	Starting = { { Id = "mango", Count = 2 } },
	-- Y lo que añade quien es dueño del juego (Profiles.isOwner).
	Owner = { { Id = "pocionroja", Count = 3 }, { Id = "pocionverde", Count = 3 }, { Id = "pociondorada", Count = 2 } },

	-- Cosas soltadas en el suelo
	ReachRadius = 14, -- hasta dónde se alcanza lo que hay en el suelo
	Lifetime = 120,
	MaxDropped = 24,
	RationTime = 25, -- botiquín y cofres: durante este rato, nadie se lleva la parte de otra persona
})
