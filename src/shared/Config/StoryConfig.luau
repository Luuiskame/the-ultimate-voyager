--!strict
-- Textos de la historia. La lógica (cuándo pasa cada cosa) está en server/Services/Voyage.
-- El Tragamares aparece al comienzo, se traga la luz y se hunde. Vuelve en la batalla final: ahí se descubre quién lo manejaba.

export type Line = { Who: string, Text: string }

local Speakers: { [string]: Color3 } = {
	["Abuela Marea"] = Color3.fromRGB(124, 172, 200),
	["Tragamares"] = Color3.fromRGB(156, 116, 188),
	["Farero Lucio"] = Color3.fromRGB(214, 168, 92),
	["Capitana Tuerca"] = Color3.fromRGB(196, 132, 92),
	["Su Piojeza"] = Color3.fromRGB(226, 178, 78),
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
	Isla4 = {
		{
			Who = "Farero Lucio",
			Text = "(por radio) Se nubló de golpe. Y eso que cuelga de los árboles no es niebla: son telarañas.",
		},
		{
			Who = "Farero Lucio",
			Text = "(por radio) Las arañas se agachan antes de saltar. Ahí es cuando hay que apartarse.",
		},
	},
	Isla5 = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) El cañón está lleno de patas. Si no les gusta el fondo, hay camino por arriba.",
		},
	},
	Isla6 = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) Allá arriba vive La Viuda Coronada. No hace falta subir... pero guarda un cofre muy bueno.",
		},
		{
			Who = "Farero Lucio",
			Text = "(por radio) Su casco aguanta casi todo. La barriga, no: esperen a que se quede quieta y la enseñe.",
		},
		{
			Who = "Farero Lucio",
			Text = "(por radio) Si los atrapa en una tela, suéltense con el dash. ¡O que se la rompa un compañero!",
		},
	},
	Puerto2 = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) ¡Por fin se despeja! Y otro puerto, igualito a Puerto Alegre: hasta los tenderos.",
		},
		{
			Who = "Abuela Marea",
			Text = "(por radio) Su armería trae armas mejores, y no las regala. Desde ahora, si caen, vuelven aquí.",
		},
	},
	Isla7 = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) Bahía Chatarra. Aquí acaban los barcos que no escuchan a su abuela.",
		},
		{
			Who = "Farero Lucio",
			Text = "(por radio) En la cala vive El Inquilino. Si le rompen la casa corre a por otra: ¡ahí es cuando más le duele!",
		},
	},
	Isla8 = {
		{
			Who = "Farero Lucio",
			Text = "(por radio) ¿Oyen eso? El Maestro Chasquido avisa tres veces y golpea a la cuarta: tac, tac, tac... ¡chas!",
		},
		{
			Who = "Abuela Marea",
			Text = "(por radio) Las losas que se encienden son las que saltan. Y si saluda, aplaudan con todo lo que tengan.",
		},
	},
	Isla9 = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) Arriba duerme La Manta Eléctrica. Y no, no es de las de la cama.",
		},
		{
			Who = "Farero Lucio",
			Text = "(por radio) Si su rayo los persigue, corran junto a un mástil: ¡el calambre se lo lleva ella!",
		},
	},
	Puerto3 = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) ¡Tercer puerto! Su armería tiene lo más caro del mar. Y lo vale.",
		},
		{ Who = "Abuela Marea", Text = "(por radio) De aquí en adelante el agua se pone negra. Descansen." },
	},
	Isla10 = {
		{
			Who = "Farero Lucio",
			Text = "(por radio) Función de hoy: El Gran Pulpini, el pulpo mago. Nada de lo que enseña es verdad.",
		},
		{
			Who = "Farero Lucio",
			Text = "(por radio) Cuando se meta en una chistera, no le quiten ojo. ¡Y denle a la buena!",
		},
	},
	Isla11 = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) Un cofre solito en el fondo de una sima. Ustedes verán.",
		},
		{ Who = "Abuela Marea", Text = "(por radio) Con la luz verde, corran. Con la roja, ¡ni pestañeen!" },
	},
	Isla12 = {
		{
			Who = "Farero Lucio",
			Text = "(por radio) La última isla. Ahí arriba, Forjamares se está haciendo una espada de fuego.",
		},
		{
			Who = "Abuela Marea",
			Text = "(por radio) Pues que se la haga... y se la quitan. Les va a hacer falta contra el Tragamares.",
		},
	},
	Puerto4 = {
		{
			Who = "Capitana Tuerca",
			Text = "¡Por fin! Le atornillé seis cañones a La Patita Valiente. Disparan solos: ustedes pónganle el costado.",
		},
		{
			Who = "Capitana Tuerca",
			Text = "Y la caldera ya no se apaga: le eché un pedazo de volcán. ¡Corran todo lo que quieran!",
		},
		{ Who = "Abuela Marea", Text = "(por radio) Lo siguiente es él. Compren, cúrense... y tráigannos la luz." },
	},
	Final = {
		{
			Who = "Farero Lucio",
			Text = "(por radio) Esas rocas... La Dentadura. Aquí duerme. ¡Que nadie suelte el timón!",
		},
	},
	Vencido = {
		{ Who = "Tragamares", Text = "¡Cof, cof...! Ay, mi panza... Tengo algo... en la lengua..." },
	},
	Destronada = {
		{ Who = "Su Piojeza", Text = "¡INSOLENTES! ¡Esa lengua era MI TRONO!" },
		{ Who = "Su Piojeza", Text = "¡La bestia, el faro y la luz son MÍOS! ¡Vengan por mí, si tienen piernas!" },
	},
	Persecucion = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) ¡¿Un PIOJO?! ¡Todo este tiempo, un piojo tirándole de la lengua! ¡Al Faro Viejo, que no se escape!",
		},
	},
	FaroViejo = {
		{
			Who = "Farero Lucio",
			Text = "(por radio) El Faro Viejo, el primero que hubo. A la entrada hay un botiquín: curaciones para cada uno.",
		},
		{
			Who = "Abuela Marea",
			Text = "(por radio) Es chiquita y corre como un rayo. ¡Que se estampe contra una roca!",
		},
	},
	Victoria = {
		{ Who = "Su Piojeza", Text = "¡Mi corona! ¡Mi trono! ¡Volveré... en cuanto encuentre otra lengua!" },
		{ Who = "Abuela Marea", Text = "(por radio) ¡LO LOGRARON! Abran ese cofre: la luz está dentro." },
	},
	Fin = {
		{
			Who = "Tragamares",
			Text = "¿Amigos? Perdón por lo del faro. Y por lo de la fiesta. Y por lo de los cangrejos.",
		},
		{ Who = "Farero Lucio", Text = "¡MÍRENLO! ¡El Faro Viejo, encendido! ¡Se ve desde aquí!" },
		{ Who = "Abuela Marea", Text = "Vuelvan a casa, valientes. Que la fiesta se quedó a medias." },
	},
	Reintento = {
		{
			Who = "Abuela Marea",
			Text = "(por radio) ¡Arriba! El mar ya es suyo: esta vez, solo queda ella. Y el botiquín está lleno.",
		},
	},
	Naufragio = {
		{ Who = "Abuela Marea", Text = "(por radio) ¡Los pescamos! Arriba, que el mar no se recorre solo." },
	},
}

return {
	Villain = "Tragamares",
	Queen = "Su Piojeza",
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
		Final = "Sigue la flecha hasta La Dentadura",
		Batalla = "Vence al Tragamares: ponle el costado y disparan los cañones",
		Timonel = "¡Que alguien tome el timón!",
		Reina = "Vence a Su Piojeza",
		Luz = "Abre el cofre: la luz está dentro",
	},
	CrabsAtStart = 6,
	FuelGoal = 2,
}
