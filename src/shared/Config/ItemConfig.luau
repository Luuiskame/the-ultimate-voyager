--!strict
-- Lo que se lleva en la bolsa: curaciones y barriles. Todo se guarda, se ordena y se puede soltar para que
-- lo recoja otra persona. Su aspecto está en shared/LootModels.
-- La tecla de curarse usa SIEMPRE la primera curación de la bolsa: por eso importa el orden.

export type Item = {
	Name: string,
	Text: string,
	Color: Color3,
	Heal: number, -- vida al instante
	Regen: { PerSecond: number, Time: number }?, -- y vida poco a poco
	Fuel: number?, -- barril: lo que da al echarlo en la caldera
	Stack: number, -- cuántos iguales caben en un hueco
	Manual: boolean?, -- no se recoge al pasar por encima: hay que pulsar
	Chance: number, -- con qué frecuencia lo sueltan los bichos, comparado con los demás
}

local rgb = Color3.fromRGB

local Items: { [string]: Item } = {
	mango = {
		Name = "Mango",
		Text = "Cura 25",
		Color = rgb(214, 142, 62),
		Heal = 25,
		Stack = 3,
		Chance = 6,
	},
	coco = {
		Name = "Coco fresco",
		Text = "Cura 50",
		Color = rgb(150, 110, 78),
		Heal = 50,
		Stack = 3,
		Chance = 2.5,
	},
	pocionroja = {
		Name = "Poción roja",
		Text = "Cura 40 al instante",
		Color = rgb(196, 54, 58),
		Heal = 40,
		Stack = 3,
		Chance = 1.5,
	},
	pocionverde = {
		Name = "Poción verde",
		Text = "Cura 80 poco a poco, aunque te peguen",
		Color = rgb(74, 158, 92),
		Heal = 0,
		Regen = { PerSecond = 10, Time = 8 },
		Stack = 3,
		Chance = 0.5,
	},
	pociondorada = {
		Name = "Poción dorada",
		Text = "Vida al máximo de un trago",
		Color = rgb(222, 172, 60),
		Heal = 1000,
		Stack = 2,
		Chance = 0.2,
	},
	-- Hay que cargarlo hasta la caldera del barco. Ocupa un hueco entero.
	barril = {
		Name = "Barril",
		Text = "Combustible: échalo en la caldera del barco",
		Color = rgb(150, 74, 56),
		Heal = 0,
		Fuel = 20,
		Stack = 1,
		Manual = true,
		Chance = 0,
	},
}

return table.freeze({
	Items = Items,
	-- Orden en el que se enseñan.
	Order = { "mango", "coco", "pocionroja", "pocionverde", "pociondorada", "barril" },
	Slots = 6, -- huecos de la bolsa
	Cooldown = 1.2, -- segundos entre una curación y la siguiente
	-- Con qué se empieza cada viaje.
	Starting = { { Id = "mango", Count = 2 } },
	-- Y lo que añade quien es dueño del juego (Profiles.isOwner).
	Owner = { { Id = "pocionroja", Count = 3 }, { Id = "pocionverde", Count = 3 }, { Id = "pociondorada", Count = 2 } },

	-- Cosas soltadas en el suelo
	PickupRadius = 6,
	PickupDelay = 1.5, -- quien lo tira no lo vuelve a recoger al instante
	ReachRadius = 14, -- hasta dónde se alcanza lo que hay que recoger pulsando
	Lifetime = 120,
	MaxDropped = 24,
	RationTime = 25, -- botiquín: durante este rato, nadie se lleva la parte de otra persona
})
