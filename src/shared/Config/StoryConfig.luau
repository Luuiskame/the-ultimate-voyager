--!strict
-- Textos de la historia. La lógica (cuándo pasa cada cosa) está en server/Services/Voyage.
-- El Tragamares solo aparece al comienzo: se traga la luz, se hunde y no vuelve hasta el final.

export type Line = { Who: string, Text: string }

local Speakers: { [string]: Color3 } = {
	["Abuela Marea"] = Color3.fromRGB(124, 172, 200),
	["Tragamares"] = Color3.fromRGB(156, 116, 188),
	["Farero Lucio"] = Color3.fromRGB(214, 168, 92),
}

local Lines: { [string]: { Line } } = {
	Fiesta = {
		{
			Who = "Abuela Marea",
			Text = "¡Llegaron! Hoy es la Fiesta del Faro: su luz guía a todos los barcos del mar.",
		},
		{ Who = "Farero Lucio", Text = "¿Nos hacen el honor? ¡Suban y toquen la campana para encenderlo!" },
	},
	Aparicion = {
		{ Who = "Farero Lucio", Text = "¡Se encendió! Un momento... ¿por qué tiembla el agua?" },
	},
	Tragada = {
		{ Who = "Tragamares", Text = "¡GLUP! Mmm... luz de faro. ¡Mi favorita!" },
		{
			Who = "Abuela Marea",
			Text = "¡¡EL TRAGAMARES!! ¡Se tragó la luz! Sin ella, ningún barco volverá a casa.",
		},
		{
			Who = "Farero Lucio",
			Text = "¡Se hunde con ella! Y su oleaje llenó la playa de cangrejos. ¡Defiendan la isla!",
		},
	},
	Zarpar = {
		{
			Who = "Abuela Marea",
			Text = "Se fue al fondo, y nadie sabe dónde duerme. Solo que es mar adentro, muy adentro.",
		},
		{
			Who = "Abuela Marea",
			Text = "Llévense a La Patita Valiente y mi brújula: su flecha apunta siempre a la siguiente isla.",
		},
	},
	Timon = {
		{
			Who = "Abuela Marea",
			Text = "Va con poco combustible: traigan barriles de las islas y échenlos en la caldera. ¡Buen viento!",
		},
	},
	Cangrejal = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) Cangrejal. Se mudaron todos por los cangrejos... y dejaron las casas abiertas.",
		},
		{
			Who = "Abuela Marea",
			Text = "(por radio) Registren lo que quieran. Y arriba del todo, pasando los puentes, brilla algo...",
		},
	},
	SelvaRebote = {
		{
			Who = "Farero Lucio",
			Text = "(por radio) ¡Selva Rebote! Esos hongos lanzan de verdad: súbanse para llegar a los pisos de arriba.",
		},
	},
	Volcancito = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) Volcancito está de mal humor: la lava quema. Y en lo más alto, algo chapotea.",
		},
		{ Who = "Abuela Marea", Text = "(por radio) No hace falta subir. Pero si suben... ¡agárrense el sombrero!" },
	},
	PuertoAlegre = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) ¡Puerto Alegre! Entren por el canal, que cabe. Compren, cúrense y descansen.",
		},
		{ Who = "Abuela Marea", Text = "(por radio) Si algo sale mal, volverán a aparecer aquí, no en la isla." },
	},
	Final = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) Pasando el puerto ya no hay mapas. Sigan la flecha y no se separen.",
		},
	},
	Naufragio = {
		{ Who = "Abuela Marea", Text = "(por radio) ¡Los pescamos! Arriba, que el mar no se recorre solo." },
	},
}

return {
	Villain = "Tragamares",
	Speakers = Speakers,
	Lines = Lines,
	Objectives = {
		Esperar = "Esperando a la tripulación (%d/%d)",
		Fiesta = "Toca la campana del faro",
		Aparicion = "¿Qué está pasando...?",
		Defender = "Defiende la isla de los cangrejos",
		Abordar = "¡Al barco! Suban a La Patita Valiente",
		Timon = "Toma el timón y sigue la flecha",
		Llegar = "Sigue la flecha hasta %s",
		Combustible = "Busca barriles en %s y échalos en la caldera",
		Seguir = "Vuelve al barco y sigue mar adentro",
		Ciudad = "Atraca en %s",
		Preparar = "Compra, cúrate y prepárate. Zarpa cuando quieras",
		Final = "Sigue la flecha mar adentro, hasta la niebla",
	},
	CrabsAtStart = 6,
	FuelGoal = 2,
}
