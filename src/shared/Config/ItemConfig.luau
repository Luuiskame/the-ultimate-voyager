--!strict
-- Objetos que se llevan en la bolsa. De momento, solo curaciones.
-- Se guardan, se usan cuando quieras y se pueden soltar para que los recoja otra persona.
-- La tecla de curarse usa SIEMPRE el primer objeto de la bolsa: por eso importa el orden.

export type Item = {
	Name: string,
	Text: string,
	Icon: string,
	Color: Color3,
	Heal: number,
	Chance: number, -- con qué frecuencia lo sueltan los bichos, comparado con los demás
}

local rgb = Color3.fromRGB

local Items: { [string]: Item } = {
	mango = {
		Name = "Mango",
		Text = "Cura 25",
		Icon = "🥭",
		Color = rgb(255, 170, 60),
		Heal = 25,
		Chance = 6,
	},
	coco = {
		Name = "Coco fresco",
		Text = "Cura 50",
		Icon = "🥥",
		Color = rgb(150, 105, 75),
		Heal = 50,
		Chance = 2,
	},
}

return table.freeze({
	Items = Items,
	Slots = 6, -- huecos de la bolsa
	Stack = 3, -- cuántos iguales caben en un hueco
	Cooldown = 1.2, -- segundos entre una curación y la siguiente
	-- Con qué se empieza cada viaje.
	Starting = { { Id = "mango", Count = 2 } },

	-- Cosas soltadas en el suelo
	PickupRadius = 6,
	PickupDelay = 1.5, -- quien lo tira no lo vuelve a recoger al instante
	Lifetime = 120,
	MaxDropped = 24,
})
