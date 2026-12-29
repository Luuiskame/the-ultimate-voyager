--!strict
-- Los números de los jefes con guion (todos menos La Viuda Coronada, que es más antigua). Para hacer una pelea más fácil o más difícil, casi
-- todo está aquí; la vida y el daño, en su especie (MonsterConfig). Cómo pelea cada uno: server/Services/Monsters/Bosses.
--
-- Los tiempos van en segundos y las distancias en studs. En un golpe, Damage multiplica el daño del jefe, Push y Lift son el
-- empujón y Tall, a cuánta altura llega: con 4 se esquiva de un salto. Warn es siempre lo que dura el aviso: con menos de 0,6
-- casi nadie llega a reaccionar en un móvil.

-- Los secuaces que acuden a ayudar a los jefes de las islas 7 a 12 (Monsters/Fight). Vienen por tandas y nunca hay más de los
-- que tocan: Alone con una sola persona en la arena y Each más por cada otra, hasta Most. Con más gente son más, pero no
-- aguantan ni pegan más. El Tragamares y Su Piojeza tienen los suyos: Lice y Theatre.
export type Minions = {
	Species: { string }, -- de los bichos de su isla (MonsterConfig); si hay varias, por turnos
	Alone: number,
	Each: number,
	Most: number,
	First: number, -- segundos desde que empieza la pelea, o cada tramo, hasta que llama a los primeros
	Every: number, -- desde que falta alguno hasta que llama a más
	Gap: number, -- lo mínimo entre el golpe de uno y el del siguiente. Con más gente, menos: se reparte entre todos
	Scale: number, -- su tamaño, comparado con los que andan por la isla
	Health: number, -- exacta: ni el tier ni la tripulación la cambian
	Damage: number, -- lo mismo
}

export type Rules = {
	Title: string, -- lo que sale bajo su nombre al despertar
	Music: string, -- su tema (AudioConfig). "Silencio" = ninguno: a Maestro Chasquido la música la toca su propio dibujo
	Arena: number, -- hasta dónde se mueve, desde el centro
	Minions: Minions?,
	Lines: { [string]: { string } }, -- lo que dice
	[string]: any,
}

local BossConfig: { [string]: Rules } = {
	-- La batalla final, en el mar. Aquí las distancias son de barco: mide 44 x 130 y corre 66 studs por segundo (100 con el turbo).
	-- Las listas de tres son un número por tramo.
	tragamares = {
		Title = "He who swallowed the lighthouse's light",
		Music = "Tragamares",
		MusicEnd = "TragamaresFinal", -- la del último tramo
		Arena = 440,
		-- Los colmillos de roca: tapan la luz, y contra ellos se estrella.
		Fangs = { Count = 5, Reach = 245, Radius = 15, Tall = 66, Turn = 0.3 },
		-- Alturas de su centro (mide 38 de alto): con el lomo fuera, y en el fondo.
		Swim = { Reach = 165, Speed = 98, Depth = -7, Deep = -66 },
		Breath = { 3.2, 2.7, 2.2 }, -- lo que ronda el barco entre ataque y ataque: es cuando más le dan los cañones
		Tug = 0.55, -- desde el segundo tramo, el final de ese rato es para el tirón de los hilos: que se vea que se lo mandan
		Turret = 0.09, -- parte del daño de las torretas que le hace algo: si no, lo ganarían ellas solas
		Program = {
			{ "Leap", "Spit", "Bite", "Tail" },
			{ "Leap", "Spit", "Bite", "Tail", "Swell", "Ram" },
			{ "Leap", "Spit", "Bite", "Swell", "Ram", "Beam", "Whirl" },
		},
		-- La sombra sale donde va a estar el barco si sigue igual. Run = de lejos que coge carrerilla.
		Leap = {
			Count = { 1, 2, 2 },
			Warn = { 1.6, 1.25, 1.05 },
			Flight = 1.95,
			Run = 175,
			Apex = 104,
			Radius = 44,
			Soft = 1.3,
			Shove = 46,
			Blow = { Damage = 1.05, Push = 50, Lift = 48 },
			Ring = { Reach = 185, Time = 2.1, Blow = { Damage = 0.5, Push = 26, Lift = 40 } },
		},
		-- Out y Lean = a cuánto del centro del barco queda su cuerpo: al asomarse y al caer sobre la cubierta.
		Bite = {
			Count = { 1, 1, 2 },
			Rise = 0.75,
			Warn = { 1.45, 1.2, 1.05 },
			Alone = 0.7, -- segundos de más si quien muerde va solo y al timón
			Width = 42,
			Out = 72,
			Lean = 51,
			Rest = 3.7,
			Soft = 1.25,
			Drag = 0.62,
			Blow = { Damage = 1.2, Push = 56, Lift = 40 },
		},
		Tail = {
			Count = { 3, 4, 4 },
			Warn = 1.2,
			Again = 0.75,
			Width = 15,
			Out = 86,
			Blow = { Damage = 0.75, Push = 48, Lift = 46 },
		},
		-- Uno de cada dos va a la cubierta y el otro al agua, por donde va a pasar el barco.
		Spit = {
			Volleys = { 2, 3, 3 },
			Count = { 4, 5, 6 },
			Warn = 0.75,
			Every = 0.95,
			Flight = 1.75,
			Reach = 185,
			Radius = 12,
			Blow = { Damage = 0.6, Push = 40, Lift = 36 },
			-- La última pieza del último escupitajo es media casa
			House = { Radius = 21, Blow = { Damage = 0.9, Push = 56, Lift = 44 } },
		},
		-- Gap = lo ancho del hueco, y Drift, cuánto se puede apartar del rumbo del barco.
		Swell = {
			Count = { 0, 2, 3 },
			Warn = 1.1,
			Every = 1.5,
			Run = 350,
			Length = 640,
			Width = 440,
			Gap = 128,
			Drift = 105,
			Speed = { 40, 42, 48 },
			Shove = 30,
			Blow = { Damage = 0.75, Push = 40, Lift = 40, Tall = 40 },
		},
		Ram = {
			Count = { 0, 1, 2 },
			Warn = { 1.7, 1.5, 1.25 },
			Run = 230,
			Speed = 185,
			Width = 38,
			Length = 390,
			Shove = 74,
			Crash = 5, -- lo que se queda viendo las estrellas
			Soft = 1.4,
			Blow = { Damage = 1, Push = 64, Lift = 46 },
		},
		-- Pull y Spin = a cuánto corre el agua junto al centro, hacia dentro y dando vueltas.
		Whirl = {
			Warn = 1.6,
			Seconds = 11,
			Away = 170,
			Reach = 285,
			Pull = 62,
			Spin = 34,
			Mouth = 46,
			Depth = -41,
			Soft = 1.2,
			Every = 1.7,
			Shove = 120,
			Blow = { Damage = 1.35, Push = 60, Lift = 70 },
		},
		-- Turn en radianes por segundo. Lead = a cuánto del barco empieza. Hold = lo que se para antes de volver.
		Beam = {
			Warn = 1.9,
			Seconds = 13,
			Turn = 0.35,
			Lead = 1.35,
			Hold = 0.9,
			Length = 440,
			Width = 26,
			Soft = 1.15,
			Every = 0.6,
			Blow = { Damage = 0.34, Push = 16, Lift = 20, Burn = true },
		},
		-- Count = cuántos piojitos suelta con una persona a bordo; Each más por cada otra. Como mucho puede haber Most a la vez, y
		-- uno más por cada persona.
		Lice = { Count = { 0, 3, 4 }, Each = 1, Most = 5 },
		-- El último tramo, con la tormenta encima: un rayo cada poco donde va a estar alguien. Most = a cuántos a la vez.
		Storm = { Every = 3.6, Warn = 1.5, Radius = 13, Most = 2, Blow = { Damage = 0.65, Push = 34, Lift = 34 } },
		-- Lo que llevaba en la panza: Cachivaches que tose sobre la cubierta en cuanto faltan. Alone = cuántos hay en cada tramo con una
		-- persona a bordo; Each más por cada otra, hasta Most. Every = segundos entre una tanda y la siguiente. Pegan por turnos:
		-- Gap, como en Minions.
		Spill = {
			Alone = { 0, 2, 2 },
			Each = 1,
			Most = 8,
			Every = 26,
			Gap = 2.2,
			Warn = 0.7,
			Flight = 1.35,
			Kinds = {
				{ Species = "piranha", Health = 75, Damage = 8, Scale = 1, Thrown = "Barrel" },
				{ Species = "cangrejo", Health = 115, Damage = 9, Scale = 0.7, Thrown = "Crate" },
			},
		},
		-- Al vencerlo, en segundos: sale Su Piojeza de su boca; presume de cómo lo maneja, con dos tirones, y al tercero se le parten
		-- los hilos; y huye de un salto.
		Scene = { Cough = 4.6, Tugs = { 9.9, 11.3, 12.7 }, Flee = 17 },
		Lines = {
			Hambre = { "HUNGRY!!", "NOM NOM NOM!!" },
			Escupe = { "BLEGH!", "That… was not… food!" },
			Luz = { "LIIIGHT!" },
			Golpe = { "Ow… my… head!" },
			Hilo = { "Don't… want to… it's PULLING!", "My tongue… make it stop… NOM!" },
		},
	},
	-- La pelea final, en tierra: el piojo de mar que vivía en la lengua del Tragamares y lo manejaba con hilos de luz robada.
	-- Mide lo que una persona y corre más que nadie. Las muelas de piedra las pone su isla (FaroViejo) con estas medidas.
	piojeza = {
		Title = "The one pulling the Tragamares' strings",
		Music = "Piojeza",
		Arena = 55,
		Wake = 58, -- a cuánto del centro hay que acercarse para que se levante
		Throne = Vector3.new(0, 8.4, -66), -- donde espera sentada, desde el centro de la plaza
		Stones = { Count = 5, Reach = 35, Width = 9, Tall = 17, Turn = 0.1 },
		-- Lo que corretea entre ataque y ataque. Far = a cuánto se queda de quien persigue. Taunt = cuántas veces de cada una se
		-- para a burlarse (Rest segundos): es el rato de apuntar.
		Scurry = {
			Speed = { 56, 62, 70 },
			Seconds = { 1.5, 1.3, 1 },
			Far = 25,
			Taunt = { 0.6, 0.45, 0.35 },
			Rest = 1.1,
		},
		-- Embestidas relámpago. Over = cuánto se pasa de largo. Si choca contra una muela, se clava en ella.
		Zigzag = {
			Count = { 3, 4, 5 },
			Warn = 0.75,
			Again = 0.5,
			Lead = 0.22,
			Speed = 165,
			Width = 8,
			Over = 16,
			Stuck = 3.4,
			Soft = 1.5,
			Blow = { Damage = 0.9, Push = 52, Lift = 34 },
			Trail = { Every = 9, Radius = 5, Seconds = 2.6, Blow = { Damage = 0.3, Push = 4, Lift = 34 } }, -- solo con la luz dentro
		},
		-- Hilos tirantes de muela a muela, a la altura de la rodilla. Mientras, tira agujas desde lo alto.
		Threads = {
			Rounds = { 2, 2, 3 },
			Count = { 2, 3, 4 },
			Warn = 1,
			Live = 2.2,
			Blow = { Damage = 0.75, Push = 14, Lift = 48 },
		},
		Needles = { Count = { 3, 3, 5 }, Spread = { 24, 26, 44 }, Every = 0.95, Speed = 74, Blow = { Damage = 0.45 } },
		Flea = {
			Hops = { 4, 5, 6 },
			Warn = 0.5,
			Flight = 0.42,
			Height = 14,
			Radius = 9,
			Lead = 0.3,
			Blow = { Damage = 0.85, Push = 44, Lift = 40 },
			Ring = { Reach = 46, Time = 1, Blow = { Damage = 0.6, Push = 30, Lift = 42 } },
		},
		-- Te echa el hilo, y tira. Se corta poniendo una muela en medio, o con la espada de fuego.
		Yank = {
			Times = { 1, 2, 2 },
			Warn = 1.35,
			Speed = 96,
			Pull = 0.75,
			Claw = { Reach = 16, Length = 20, Warn = 0.4, Blow = { Damage = 1.15, Push = 64, Lift = 36 } },
			Dizzy = 1.5, -- lo que se queda dando vueltas si el hilo se corta
		},
		-- El telar: hilos de lado a lado que barren la plaza. Todos se saltan.
		Loom = {
			Waves = { 0, 3, 5 },
			Warn = 0.9,
			Every = { 1.2, 1.15, 0.95 },
			Speed = { 42, 44, 50 },
			Blow = { Damage = 0.7, Push = 24, Lift = 46, Tall = 4 },
		},
		-- El teatro: se cuelga de sus hilos y maneja muñecos de los otros jefes. Cuando caen todos, cae ella.
		Theatre = {
			-- Cuántos saca con una sola persona; Each más por cada otra, hasta Most
			Dolls = { 0, 3, 3 },
			Each = 1,
			Most = 7,
			Cast = { "Roll", "Snap", "Bolt", "Cards", "Gulp", "Slam" }, -- salen por turnos (sus especies: titere + nombre)
			Fire = 2.5, -- lo que les duele el fuego: son de madera
			Height = 17,
			Reach = 27,
			Walk = 13,
			Every = 2.5, -- cada cuánto ataca cada muñeco
			Limit = 26, -- si tardan más que esto, baja sola
			Fall = 4.6,
			Soft = 1.35,
			Roll = { Warn = 0.85, Length = 60, Width = 9, Speed = 85, Blow = { Damage = 0.6, Push = 44, Lift = 34 } },
			Snap = { Warn = 1, Length = 90, Width = 6, Blow = { Damage = 0.6, Push = 40, Lift = 30 } },
			Bolt = { Warn = 1, Radius = 8, Blow = { Damage = 0.65, Push = 20, Lift = 42 } },
			Cards = { Warn = 0.8, Count = 5, Spread = 70, Speed = 44, Blow = { Damage = 0.4 } },
			Gulp = { Warn = 0.9, Reach = 34, Time = 1, Blow = { Damage = 0.5, Push = 26, Lift = 40 } },
			Slam = { Warn = 0.9, Radius = 13, Blow = { Damage = 0.65, Push = 30, Lift = 38, Burn = true } },
		},
		-- Con media luz dentro: revienta en destellos cada vez que grita.
		Burst = { Warn = 1, Count = 14, Speed = 34, Rings = 2, Blow = { Damage = 0.4 } },
		Program = {
			{ "Zigzag", "Threads", "Flea", "Yank" },
			{ "Zigzag", "Loom", "Flea", "Yank", "Threads" },
			{ "Zigzag", "Loom", "Threads+Flea", "Yank", "Burst" },
		},
		Encore = 5, -- cada cuántos ataques vuelve a abrir el teatro
		-- El botiquín de la entrada: qué le toca a cada persona al llegar y al empezar el segundo y el tercer tramo.
		Supplies = { { "coco", "pocionroja" }, { "pocionverde" }, { "pocionroja", "coco" } },
		Lines = {
			Hola = { "Kneel before HER LOUSINESS!" },
			Zigzag = { "Slowpokes!", "Catch me if you can!", "Zip, zip, zip!" },
			Clavada = { "My crown! It's stuck!", "Who put this here?" },
			Hilos = { "Jump, puppets, jump!", "Mind the strings, peasants!" },
			Pulga = { "Hop, hop, hop!", "Nobody jumps like me!" },
			Tiron = { "Come to your queen!", "I've got you on a string!" },
			Corte = { "MY THREAD!", "That was the good silk!" },
			Telar = { "I'll knit you all a scarf!" },
			Teatro = { "Curtain up!", "Dance for me!" },
			Rota = { "My puppet!", "That was an expensive one!" },
			Muela = { "Get off MY molar!" },
			Caida = { "Not without my strings…! Aaaah!" },
			Luz = { "The light is MINE! All MINE!" },
			Risa = { "Hee, hee, hee!", "Commoners!" },
		},
	},

	-- Las primeras islas (R110) ------------------------------------------------------------------------------
	--
	-- Cada jefe enseña una cosa que piden los siguientes. Avisan con más tiempo que los demás, pegan menos y descansan más.

	-- Cangrejal: un cangrejo que pesca personas. Enseña a salir del círculo y a esperar el punto débil.
	pescador = {
		Title = "He throws the small ones back",
		Music = "Jefe",
		Arena = 40,
		Ring = 47,
		Face = Vector3.xAxis, -- hacia dónde mira mientras se esconde: por ahí se sube
		Bait = 27, -- pica quien se acerca a esta distancia de la moneda
		Pinch = { Reach = 13, Length = 18, Warn = 0.8, Blow = { Damage = 0.9, Push = 38, Lift = 26 } },
		-- Reel = lo más que tira de alguien. Near = ya lo tiene. Sulk = lo que se queda mirando la bota
		Cast = {
			Warn = 0.95,
			Again = 0.75,
			Flight = 0.45,
			Lead = 0.55,
			Radius = 8,
			Reel = 1.5,
			Pull = 50,
			Near = 9,
			Look = 0.75,
			Sulk = 1.7,
			Toss = { Damage = 1, Push = 36, Lift = 76 },
			Weights = { "3 OUNCES", "HALF A POUND", "ONE SHRIMP", "0.2 CRABS" },
		},
		-- De las nasas salen, como mucho, los que diga Alone con una sola persona y Each más por cada otra
		Pots = {
			Warn = 0.75,
			Count = { 3, 4 },
			Every = 0.42,
			Flight = 1.15,
			Radius = 7.5,
			Blow = { Damage = 0.8, Push = 30, Lift = 28 },
			Species = "cangrejo",
			Alone = 1,
			Each = 1,
			Most = 4,
			Scale = 0.55,
			Health = 26,
			Damage = 6,
		},
		Scuttle = {
			Passes = { 2, 3 },
			Warn = 1.15,
			Again = 0.85,
			Lead = 0.3,
			Speed = 76,
			Width = 13,
			Blow = { Damage = 1.1, Push = 48, Lift = 38 },
		},
		Down = 3.2, -- lo que tarda en darse la vuelta
		Slam = {
			Warn = 0.95,
			Count = 2,
			Every = 0.95,
			Reach = 48,
			Time = 1.35,
			Blow = { Damage = 0.8, Push = 26, Lift = 38 },
		},
		Lines = {
			Hola = { "GOTCHA! ...You're no fish.", "Something's nibbling!" },
			Chico = { "TOO SMALL! Back you go!", "Where's the REST of it?", "All legs, no meat!" },
			Bota = { "A boot. AGAIN.", "That's... MY boot.", "Lefty! I missed you!" },
			Suelta = { "It got away! It was THIS big!", "Hey! Come back here!" },
			Nasas = { "Free rooms! No exit!", "It's NOT a trap!" },
			Lado = { "Coming through! SIDEWAYS!", "I brake for nobody!" },
			Panza = { "My back! MY BACK!", "Little help?", "Nobody saw that!" },
			Enfado = { "I'm gonna need a BIGGER hook!" },
		},
	},
	entrenador = {
		Title = "Nobody skips gym class",
		Music = "Entrenador",
		Arena = 38,
		Ring = 48,
		-- A lo que hay que subirse cuando el suelo es lava: cajones y camas elásticas, en corro (los pone la isla)
		Boxes = { Count = 4, Reach = 29, Turn = 0.5, Width = 9, Tall = 4 },
		Nets = { Count = 2, Reach = 31, Turn = 0.5, Radius = 5.5 },
		-- Cada balón da Hops botes, uno cada Step studs y Beat segundos
		Dodge = {
			Warn = 0.9,
			Again = 0.6,
			Count = 3,
			Spread = 46,
			Hops = 4,
			Step = 12.5,
			Beat = 0.48,
			Radius = 5.5,
			Blow = { Damage = 0.8, Push = 32, Lift = 26, Tall = 7 },
		},
		Bounce = {
			Warn = 1,
			Times = { 3, 4 },
			Flight = 0.86,
			Height = 17,
			Lead = 0.45,
			Radius = 9,
			Pause = 0.6,
			Soft = 0.6, -- hinchado, los tiros le rebotan
			Blow = { Damage = 1.1, Push = 38, Lift = 36 },
			-- La onda sale al rebotar, no al caer: da tiempo a verla y saltar
			Rise = 0.28,
			Reach = 34,
			Time = 1.6,
			Wave = { Damage = 0.55, Push = 22, Lift = 36 },
		},
		Zoom = {
			Legs = 4,
			Warn = 0.55,
			Speed = 82,
			Width = 9,
			Blow = { Damage = 0.6, Push = 38, Lift = 30 },
		},
		Down = 3.8, -- lo que tarda en recuperar el aliento
		-- Tall = hasta qué altura de los pies quema
		Lava = {
			Warn = 1.9,
			Seconds = 3.2,
			Every = 0.85,
			Tall = 1.6,
			Floor = Vector3.new(100, 0, 88),
			Blow = { Damage = 0.55, Push = 6, Lift = 56 },
		},
		Pushups = {
			Warn = 0.7,
			Count = { "ONE!", "TWO!", "TWO AND A HALF!", "THREE!" },
			Every = 0.92,
			Reach = 42,
			Time = 1.3,
			Blow = { Damage = 0.7, Push = 22, Lift = 36 },
		},
		Lines = {
			Hola = { "You're LATE! Ten laps! NOW!", "Class is in session!" },
			Balon = { "DODGEBALL! Eyes open!", "Think FAST!", "Catch!" },
			Bota = { "BOUNCE! BOUNCE! BOUNCE!", "MY GRANDMA HOPS HIGHER!", "FEEL THE AIR!" },
			Agotado = { "Water... break...", "I need... a nap...", "That was... my warm-up..." },
			Lava = { "THE FLOOR IS LAVA!", "LAVA AGAIN! MOVE IT!" },
			Flexiones = { "DROP AND GIVE ME TEN!", "LEG DAY IS EVERY DAY!" },
			Enfado = { "That's it. NO MORE RECESS!" },
		},
	},
	-- Volcancito: un elefante marino que no suelta la bañera. Enseña a apartarse de los chorros y a cortarle un ataque a tiros.
	banista = {
		Title = "Please knock before entering",
		Music = "Banista",
		Arena = 52,
		Ring = 68,
		Face = Vector3.new(0.18, 0, -0.98), -- hacia dónde mira en el baño: por ahí se baja al cráter
		Wake = 46, -- se da por enterado cuando alguien se acerca a esta distancia
		-- Las otras tres bañeras, vistas desde la suya, que está en el centro (las pone la isla)
		Pools = { Vector2.new(0, 38), Vector2.new(-34, -20), Vector2.new(34, -20) },
		-- Primero apunta (Warn) y luego fija la línea (Lock)
		Shower = {
			Warn = 0.5,
			Lock = 0.65,
			Seconds = 0.45,
			Rest = 0.4,
			Lead = 0.2,
			Length = 80,
			Width = 12,
			Blow = { Damage = 0.8, Push = 28, Lift = 104, Kind = "Water" },
		},
		Dive = {
			Flight = 0.7,
			Warn = 1,
			Beat = 0.9,
			Bubbles = 1,
			Lead = 0.3,
			Beside = 15,
			Radius = 7,
			Blow = { Damage = 0.7, Push = 14, Lift = 96, Tall = 18, Kind = "Water" },
		},
		Flop = {
			Flight = 1,
			Height = 24,
			Lead = 0.45,
			Radius = 12,
			Blow = { Damage = 1.2, Push = 42, Lift = 40 },
			-- Las cuatro olas
			Width = 15,
			Speed = 40,
			Rest = 1.2,
			Wave = { Damage = 0.7, Push = 30, Lift = 52, Tall = 4.5, Kind = "Water" },
		},
		-- Choke = qué parte de su vida hay que quitarle mientras traga para que se atragante
		Gulp = {
			Seconds = 3.2,
			Choke = 0.05,
			Down = 4.4,
			Short = 1.8,
			Warn = 0.7,
			Width = 110,
			Speed = 44,
			Blow = { Damage = 1, Push = 44, Lift = 56, Tall = 4.8, Kind = "Water" },
		},
		-- Speed = a cuánto arrastra el desagüe, a quien esté a menos de Reach. Radius = lo que ocupa él dando vueltas
		Drain = {
			Warn = 1.5,
			Seconds = 4.6,
			Radius = 10,
			Reach = 62,
			Speed = 15,
			Every = 1.3,
			Down = 3.2,
			Blow = { Damage = 0.8, Push = 70, Lift = 66 },
		},
		Lines = {
			Hola = { "OCCUPIED! Can't you READ?!", "Do you MIND?! One is BATHING!" },
			Ducha = { "You need a WASH!", "Rinse!", "Behind the ears!" },
			Buceo = { "Bath time is NOT over!", "Guess the tub!" },
			Plancha = { "CANNONBALL!", "Mind the splash!" },
			Trago = { "One... DEEP... breath!", "Sluuuurp!" },
			Atragantado = { "*cough* Wrong... pipe!", "My NOSE! My beautiful NOSE!" },
			Tapon = { "I'm pulling the PLUG!", "If I can't bathe, NO ONE can!" },
			Mareado = { "Ooooh... the tub is spinning...", "I shouldn't... have had soup..." },
			Enfado = { "That does it! You've ruined my BUBBLES!" },
		},
	},
	-- Isla 4: una modista con aguja por nariz. Enseña a saltar los hilos y a dejar que falle.
	costurera = {
		Title = "Nobody leaves without a fitting",
		Music = "Costurera",
		Arena = 40,
		Ring = 48,
		Face = -Vector3.xAxis, -- mira al muelle mientras cose
		Wake = 34, -- levanta la vista cuando alguien se acerca a esta distancia
		-- El bastidor en el que cose: el radio de la tela y lo que levanta del suelo (lo pone la isla)
		Hoop = { Radius = 42.5, Tall = 1.3 },
		Buttons = {
			Warn = 0.6,
			Count = 5,
			Gap = 24, -- grados entre uno y otro
			From = 8, -- a cuántos studs de ella echan a rodar
			Speed = 42,
			Life = 1.9,
			Reach = 2.1,
			Rest = 0.5,
			Blow = { Damage = 0.7 },
		},
		-- Warn = lo que avisa la primera embestida; Again, las demás; Last, la que la deja clavada (Down)
		Stitch = {
			Warn = 1,
			Again = 0.75,
			Last = 0.9,
			Short = 9, -- se para antes del borde: lo que llega al aro es la nariz
			Lead = 0.2,
			Speed = 98,
			Width = 8,
			Rest = 0.15,
			Blow = { Damage = 0.9, Push = 44, Lift = 32 },
			-- El tirón: lo que avisa y lo que duran los hilos tensos
			Pull = 0.9,
			Live = 2.6,
			Thread = { Damage = 0.5, Push = 14, Lift = 42 },
			Down = 4,
		},
		Cut = {
			Warn = 1,
			Beat = 0.95,
			Lead = 0.3,
			Width = 13,
			Speed = 46,
			Rest = 0.6,
			Blow = { Damage = 1, Push = 30, Lift = 34, Tall = 12 },
		},
		Shake = {
			Warn = 0.55,
			Count = 3,
			Beat = 0.95,
			Speed = 40,
			Rest = 1.2,
			Blow = { Damage = 0.5, Push = 24, Lift = 46, Tall = 3.6 },
		},
		Lines = {
			Hola = { "You're LATE for your fitting!", "Stand still, darling. This won't hurt... MUCH!" },
			Botones = { "Button UP!", "Pick a button, darling!" },
			Costura = { "Stitch, stitch, STITCH!", "Hold STILL! I'm measuring!" },
			Tiron = { "And... PULL!", "Nice and TIGHT!" },
			Clavada = { "My NOSE! It's stuck!", "Not again! Somebody PULL!" },
			Corte = { "Cut along the dotted line!", "Just a little off the SIDES!" },
			Sabana = { "Shake out the SHEETS!", "Mind the wrinkles!" },
			Enfado = { "You TORE my gown! Do you know what SILK costs?!" },
		},
	},
	-- Isla 5: una cantante de ópera colgada de una cadena. Enseña a apartarse de la línea, a no pararse y a saltar a compás.
	diva = {
		Title = "Not a jellyfish. A CHANDELIER",
		Music = "Diva",
		Arena = 32,
		Ring = 46,
		Face = Vector3.xAxis, -- mira al muelle mientras disimula
		Wake = 27, -- canta en cuanto alguien se le pone debajo
		-- La viga de la que cuelga (lo que levanta del suelo) y lo que queda entre ella y el suelo. La viga la pone la isla
		Beam = 55,
		Low = 0.8,
		Reach = 28, -- hasta dónde llega columpiándose
		Aria = {
			Near = 0.7,
			Warn = 0.95,
			Length = 34,
			Rest = 0.7,
			Blow = { Damage = 0.8, Push = 58, Lift = 34 },
		},
		-- Warn = lo que avisa la primera pasada; Again, las demás
		Swing = {
			Warn = 1,
			Again = 0.75,
			Lead = 0.25,
			Time = 0.95,
			Width = 12,
			Rest = 0.2,
			Blow = { Damage = 1, Push = 46, Lift = 38 },
		},
		Scale = {
			Notes = 8,
			Beat = 0.34,
			Warn = 0.95,
			Lead = 0.5,
			Radius = 6,
			Rest = 0.6,
			Blow = { Damage = 0.7, Push = 24, Lift = 30 },
			High = { Warn = 0.9, Time = 1.05, Blow = { Damage = 0.6, Push = 30, Lift = 42 } },
		},
		-- Sube (Rise) a Height studs, busca a alguien a Speed durante Follow, avisa (Lock) y cae
		Crash = {
			Rise = 0.7,
			Height = 34,
			Follow = 1.4,
			Speed = 40,
			Lock = 0.8,
			Radius = 11,
			Down = 4.2,
			Bounce = 0.45,
			Blow = { Damage = 1.2, Push = 46, Lift = 44 },
			Ring = { Reach = 20, Time = 0.75, Blow = { Damage = 0.5, Push = 28, Lift = 40 } },
		},
		-- Speed, en radianes por segundo
		Carousel = {
			Arms = 3,
			Reach = 36,
			Speed = 0.85,
			Warn = 1.1,
			Time = 4,
			Rest = 0.5,
			Blow = { Damage = 0.55, Push = 22, Lift = 44 },
		},
		Lines = {
			Hola = { "SILENCE! The chandelier is about to SING!", "Jellyfish? WHAT jellyfish? I'm a LAMP!" },
			Aria = { "LAAAAAAA!", "This one's for the CHEAP seats!" },
			Columpio = { "From the TOP!", "Mind your HEADS!" },
			Escala = { "Do! Re! Mi! DUCK!", "Once more, with FALLING!" },
			Caida = { "I'll bring the HOUSE down!", "The show must go DOWN!" },
			Clavada = { "My BULB! Nobody looks at my BULB!", "Who tied that KNOT?!" },
			Carrusel = { "Everybody DANCE!", "Round and round and ROUND!" },
			Enfado = { "You're OFF KEY! ALL of you!" },
		},
	},

	-- Las demás (R56 y siguientes) ----------------------------------------------------------------------------

	-- Isla 7. Cangrejo ermitaño que cambia de casa: con cada una pelea de otra manera, y entre una y otra corre desnudo y todo
	-- le duele más. Sus casas esperan en la arena desde el principio.
	inquilino = {
		Title = "Three houses, and not one rent paid",
		Music = "Inquilino",
		Arena = 56,
		Minions = {
			Species = { "cangrejo" },
			Alone = 2,
			Each = 1,
			Most = 7,
			First = 7,
			Every = 24,
			Gap = 2,
			Scale = 0.65,
			Health = 120,
			Damage = 9,
		},
		HouseReach = 40, -- a qué distancia del centro esperan las casas
		HouseSpots = { 0.08, 0.41, 0.74, 0.91 }, -- en qué parte de la vuelta: tonel, cañón, campana y pato
		Naked = { Soft = 1.6, Speed = 66, Detours = 2 }, -- lo que duelen los golpes y lo que corre sin casa
		Dizzy = 3.2, -- lo que se queda mareado, con la cara al aire
		Claw = { Reach = 14, Length = 23, Warn = 0.6, Blow = { Damage = 1, Push = 58, Lift = 30 } },
		Planks = { Warn = 0.75, Volleys = 3, Count = 7, Every = 0.7, Speed = 42, Blow = { Damage = 0.55 } },
		-- Rueda en línea recta y rebota en el borde. Lead = cuánto se adelanta a quien corre.
		Roll = {
			Bounces = 4,
			Warn = 1,
			Again = 0.7,
			Lead = 0.45,
			Speed = 98,
			Width = 13,
			Blow = { Damage = 0.95, Push = 62, Lift = 44 },
		},
		Volley = { Warn = 0.6, Count = 6, Every = 0.34, Flight = 1.05, Radius = 9, Blow = { Damage = 0.8 } },
		Grape = { Warn = 0.75, Volleys = 3, Every = 0.7, Count = 6, Spread = 66, Speed = 56, Blow = { Damage = 0.55 } },
		Recoil = {
			Warn = 0.9,
			Flight = 0.6,
			Radius = 14,
			Blow = { Damage = 0.9, Push = 60, Lift = 50 },
			Ring = { Reach = 50, Time = 1.2, Blow = { Damage = 0.55, Push = 34, Lift = 40 } },
		},
		-- Aros que se saltan; luego vuelven del borde hacia dentro.
		Toll = {
			Warn = 0.8,
			Count = 3,
			Every = 0.85,
			Reach = 60,
			Time = 1.35,
			EchoWait = 0.5,
			Blow = { Damage = 0.75, Push = 36, Lift = 42 },
		},
		Clapper = {
			Warn = 0.75,
			Flight = 0.5,
			Count = 3,
			Radius = 12,
			Lead = 0.7,
			Blow = { Damage = 0.9, Push = 50, Lift = 38 },
		},
		Chime = { Warn = 0.85, Count = 7, Every = 0.3, Radius = 7.5, Blow = { Damage = 0.7 } },
		Duck = { Warn = 0.45, Flight = 0.4, Radius = 7, Soft = 1.25, Blow = { Damage = 0.35, Push = 26, Lift = 30 } },
		Lines = {
			Hola = { "Occupied!", "Ever heard of knocking?" },
			Rueda = { "Moving day!", "Coming through, coming through!" },
			Roto = { "MY HOUSE!", "Don't look, I'm not decent!" },
			Canon = { "With an ocean view!", "This place comes with gunpowder!" },
			Atras = { "Hold on tight!", "Whoa, the recoil!" },
			Campana = { "Ground floor, very noisy!" },
			Eco = { "Echo… echo… echo!" },
			Pato = { "Does this count as a house?" },
			Cua = { "Quack.", "Stop laughing!", "It's designer!" },
			Secuaces = { "Neighbors! To me!", "House meeting!" },
		},
	},

	-- Isla 8. Camarón pistola que dirige la orquesta: todo golpea a compás, sobre un tablado de 5 por 5 losas (lo construye su
	-- isla con estas medidas). Every y Warn van en tiempos de la música, no en segundos. Cada lista de tres: un número por
	-- tramo de la pelea.
	chasquido = {
		Title = "Conductor, soloist, very little patience",
		Music = "Silencio",
		Arena = 45,
		Ring = 72, -- el tablado es cuadrado: sus esquinas quedan a 64
		Minions = { -- sus losas también los mandan por los aires a ellos
			Species = { "cangrejo" },
			Alone = 2,
			Each = 1,
			Most = 7,
			First = 8,
			Every = 26,
			Gap = 2.4,
			Scale = 0.65,
			Health = 120,
			Damage = 9,
		},
		Tiles = { Count = 5, Size = 18 },
		Tempo = { 104, 118, 132 }, -- pulsos por minuto
		Bow = 3.4, -- lo que dura la reverencia, con el pecho al aire
		-- Las piezas de cada tramo. Con "+", dos a la vez.
		Program = {
			{ "Chess", "Sweep", "Snap", "Memory", "Solo" },
			{ "Chess", "Sweep", "Snap", "Memory", "Solo" },
			{ "Chess+Snap", "Sweep+Snap", "Memory", "Solo", "Sweep+Solo" },
		},
		Tile = { Damage = 0.6, Push = 0, Lift = 52, Tall = 15 },
		Chess = { Hits = { 5, 7, 9 }, Every = { 2, 1.75, 1.5 } },
		Sweep = { Passes = { 2, 3, 3 }, Every = { 0.75, 0.75, 0.75 } },
		Memory = { Count = { 3, 4, 5 }, Every = { 3, 3, 3 } },
		-- Lock = cuántos tiempos antes de disparar deja de apuntar.
		Snap = {
			Shots = { 3, 4, 4 },
			Lock = 1.8,
			Length = 104,
			Width = 9,
			Blow = { Damage = 1, Push = 64, Lift = 34 },
		},
		Solo = { Jumps = { 3, 4, 5 } },
		Tomatoes = { Every = 0.8, Flight = 0.95, Radius = 7, Blow = { Damage = 0.7 } },
		Lines = {
			Hola = { "Silence, please.", "Who coughed?" },
			Memoria = { "Repeat after me.", "Let's test that memory." },
			Chasquido = { "And… snap!", "With feeling!" },
			Solo = { "A solo!", "All mine!" },
			Rapido = { "Faster!" },
			Forte = { "FORTISSIMO!" },
			Gracias = { "Thank you, thank you…", "You're too kind.", "An encore?" },
			Secuaces = { "Let the choir in!", "Percussion, with me!" },
		},
	},

	-- Isla 9. Manta voladora que hay que derribar con sus propios rayos. Los mástiles los pone su isla con estas medidas.
	manta = {
		Title = "Plugged herself into a storm, and there's no off switch",
		Music = "Manta",
		Arena = 62,
		Minions = {
			Species = { "arana" },
			Alone = 2,
			Each = 1,
			Most = 7,
			First = 8,
			Every = 26,
			Gap = 2.2,
			Scale = 0.8,
			Health = 120,
			Damage = 9,
		},
		WakeReach = 26,
		Masts = { Count = 4, Reach = 36, Height = 30 },
		Fly = { Height = 17, Reach = 30, Speed = 40, Turn = 0.9, Soft = 0.7 }, -- Soft = lo que le duele en el aire
		-- Follow = lo que te persigue la marca; Lock = lo que tarda en caer desde que se queda quieta; Near = a qué distancia de
		-- un mástil tiene que caer para que le vuelva la descarga.
		Bolt = {
			Count = { 3, 3, 4 },
			Follow = 1.4,
			Lock = 0.5,
			Every = 0.35,
			Radius = 9,
			Near = 11,
			Blow = { Damage = 1.4, Push = 40, Lift = 44 },
		},
		Short = { Burnt = 26, Soft = 1.5, Rest = 4.6 }, -- Burnt = lo que tarda el mástil en volver a servir
		Swoop = {
			Passes = { 2, 3, 3 },
			Warn = 0.95,
			Again = 0.75,
			Speed = 118,
			Width = 19,
			Blow = { Damage = 1.2, Push = 66, Lift = 40 },
		},
		Hail = {
			Waves = { 3, 4, 4 },
			Count = 11,
			Every = 0.85,
			Warn = 1,
			Radius = 7,
			Always = { 0, 4.6, 2.8 }, -- desde el segundo tramo, una tanda cada tantos segundos, haga lo que haga
			Blow = { Damage = 0.95 },
		},
		Cables = {
			Rounds = { 2, 3, 3 },
			Sides = { 2, 3, 4 },
			Warn = 1,
			Live = 2.6,
			Blow = { Damage = 1, Push = 18, Lift = 46 },
		},
		Rope = {
			Height = 9,
			Speed = { 1.55, 1.7, 1.95 },
			Warn = 1.1,
			Seconds = 7,
			Blow = { Damage = 1, Push = 20, Lift = 48 },
		},
		Tuck = { Height = 22, Warn = 1.5, Radius = 27, Rest = 2.1, Blow = { Damage = 1.35, Push = 50, Lift = 52 } },
		Program = {
			{ "Swoop", "Hail", "Cables" },
			{ "Swoop", "Hail", "Cables", "Tuck" },
			{ "Swoop", "Cables", "Tuck", "Rope" },
		},
		Lines = {
			Hola = { "Mmm… who pulled the covers off?" },
			Calambre = { "OW! Static!", "Bzzzt… that one was mine!", "Not the cord!" },
			Picado = { "Incoming!", "Cold draft!" },
			Granizo = { "Are you chilly?" },
			Comba = { "Jump rope time!" },
			Dormir = { "Bedtime!", "Let me tuck you in!" },
			Furia = { "Heat setting: MAX!" },
			Secuaces = { "Plug in, little lamps!", "There's a socket for everybody!" },
		},
	},

	-- Isla 10. Pulpo mago: engaña. Solo se queda vendido si aciertas en qué chistera está.
	pulpini = {
		Title = "Illusionist, escapist, pickpocket",
		Music = "Pulpini",
		Arena = 54,
		Minions = { -- mientras baraja las chisteras se apartan: hay que poder mirarlas. Pocos: la pelea ya es larga
			Species = { "coquero" },
			Alone = 2,
			Each = 1,
			Most = 7,
			First = 7,
			Every = 32,
			Gap = 2.6,
			Scale = 0.72,
			Health = 115,
			Damage = 9,
		},
		Cards = {
			Warn = 0.7,
			Volleys = { 2, 3, 3 },
			Count = 6,
			Spread = 86,
			Every = 0.8,
			Speed = 52,
			Blow = { Damage = 0.26 },
		},
		Spiral = {
			Warn = 0.9,
			Seconds = 2.8,
			Every = 0.24,
			Arms = 3,
			Turn = 0.24,
			Speed = 36,
			Blow = { Damage = 0.27 },
		},
		Swap = {
			Times = { 1, 2, 2 },
			Warn = 1.1,
			Bombs = 4,
			Reach = 13,
			Radius = 9.5,
			Fuse = 1.1,
			Blow = { Damage = 0.75, Push = 52, Lift = 44 },
		},
		-- Cuánto avisa cada mitad, una detrás de otra.
		Saw = {
			Warn = { { 1.7, 1.2 }, { 1.6, 1.15, 1.15 }, { 1.5, 1.05, 1.05, 1.05 } },
			Blow = { Damage = 0.75, Push = 20, Lift = 58, Tall = 14 },
		},
		Doubles = { Count = { 2, 3, 4 }, Reach = 34, Rounds = 2 },
		Cups = {
			Count = { 3, 4, 5 },
			Reach = 22,
			Swaps = { 4, 5, 7 },
			Slow = { 0.62, 0.54, 0.46 }, -- lo que tarda el primer cambio; cada uno es más rápido que el anterior
			Choose = 6,
			Radius = 12,
			Fuse = 0.65,
			Rest = 4.8,
			Soft = 1.2,
			Blow = { Damage = 1.05, Push = 54, Lift = 46 },
			Ring = { Damage = 0.75, Push = 36, Lift = 42 },
		},
		Program = {
			{ "Cards", "Swap", "Saw" },
			{ "Cards", "Spiral", "Swap", "Saw", "Copies" },
			{ "Spiral", "Swap", "Saw", "Copies", "Cards" },
		},
		Lines = {
			Hola = { "Ladies, gentlemen… and bait!" },
			Baraja = { "Pick a card! Any card!", "Shuffle and deal!" },
			Cambiazo = { "Now you see me…!", "Switcheroo!" },
			Partir = { "And now, I'll saw the stage in half!", "Any volunteers?" },
			Dobles = { "Which one is me?" },
			Vasos = { "Keep your eyes on the hat!", "Round and round they go!" },
			Elige = { "Well?", "Where am I?" },
			Pillado = { "A magician never reveals his…! Ow!", "Cheating! That's cheating!" },
			Tachan = { "TA-DAAA!" },
			Segundo = { "Act two!" },
			Final = { "The grand finale!" },
			Secuaces = {
				"A round of applause for my invisible assistants!",
				"Nobody up my sleeve… or in those coats!",
			},
		},
	},

	-- Isla 11. Pez abisal con un farol: con luz verde hay que moverse; con roja, no. Las rocas las pone su isla.
	farolero = {
		Title = "His light is the last thing you see",
		Music = "Farolero",
		Arena = 58,
		WakeReach = 24,
		Minions = { -- con luz roja y mientras aspira se quedan quietas: nadie tiene que moverse por ellas
			Species = { "arana" },
			Alone = 2,
			Each = 1,
			Most = 7,
			First = 7,
			Every = 24,
			Gap = 1.8,
			Scale = 0.8,
			Health = 140,
			Damage = 10,
		},
		Rocks = { Count = 4, Reach = 30, Width = 13 },
		Bite = { Reach = 15, Length = 22, Warn = 0.6, Blow = { Damage = 1.1, Push = 56, Lift = 30 } },
		-- Grace = lo que perdona al ponerse en rojo. Still = a qué velocidad se considera que estás quieto. Bluff = cada cuánto
		-- enseña la naranja, que no cuenta.
		Traffic = {
			Rounds = { 3, 4, 4 },
			Green = { { 1.8, 2.8 }, { 1.5, 2.5 }, { 1.3, 2.2 } },
			Red = { 1.5, 2.1 },
			Grace = { 0.85, 0.76, 0.68 },
			Still = 4.5,
			Warn = 0.9,
			Every = { 0.6, 0.5, 0.42 },
			Radius = 8,
			Bluff = 0.55,
			BluffTime = 0.4,
			Blow = { Damage = 0.5 },
			Lash = { Damage = 0.75, Push = 8, Lift = 34 },
		},
		Inhale = {
			Warn = 1.3,
			Seconds = 3,
			Speed = { 24, 27, 30 },
			Mouth = 13,
			Rest = 3.4,
			Blow = { Damage = 1.7, Push = 80, Lift = 46 },
		},
		Ambush = {
			Times = { 3, 3, 4 },
			Hide = 0.35,
			Warn = 0.95,
			Radius = 11,
			Rest = 2.6,
			Blow = { Damage = 1.2, Push = 46, Lift = 56 },
			Ring = { Damage = 0.5, Push = 30, Lift = 40 },
		},
		Lanterns = { Warn = 0.8, Waves = { 3, 4, 4 }, Count = 12, Every = 0.7, Speed = 30, Blow = { Damage = 0.55 } },
		Program = {
			{ "Inhale", "Ambush" },
			{ "Inhale", "Ambush", "Lanterns" },
			{ "Inhale", "Ambush", "Lanterns" },
		},
		Lines = {
			Hola = { "CHOMP!" },
			Luz = { "Green light… green light…", "Shall we play statues?" },
			Visto = { "I saw that!", "You moved!", "You're out!" },
			Hambre = { "So hungry…", "Come here, little snack." },
			Cansado = { "Oof… I'm stuffed." },
			Emboscada = { "Where am I?", "Lights off, just for a moment…" },
			Farol = { "Now I'm bluffing." },
			Furia = { "Lights out, everyone!" },
			Secuaces = { "Dinner time, little ones!", "My sweet little candles…" },
		},
	},

	-- Isla 12. Tiburón martillo herrero: primero pelea con el martillo y luego con la espada que se forja. Suelta la espada de
	-- fuego. El yunque lo pone su isla.
	forjamares = {
		Title = "Hammer by birth, blacksmith by trade",
		Music = "Forjamares",
		Arena = 60,
		Minions = { -- pocos y flojos: con medio suelo ardiendo, distraerse ya sale caro
			Species = { "cangrejo", "coquero" },
			Alone = 2,
			Each = 1,
			Most = 7,
			First = 7,
			Every = 30,
			Gap = 2,
			Scale = 0.68,
			Health = 125,
			Damage = 10,
		},
		Anvil = Vector3.new(0, 0, -34),
		Stuck = 3.3, -- lo que se queda con el arma clavada
		Pound = {
			Warn = { 0.95, 0.8, 0.8 },
			Radius = 12,
			Blow = { Damage = 0.5, Push = 50, Lift = 36 },
			Ring = { Reach = 62, Time = 1.3, Blow = { Damage = 0.35, Push = 34, Lift = 42 } },
		},
		Throw = {
			Times = { 2, 2 },
			Warn = 0.9,
			Length = 90,
			Width = 11,
			Flight = 0.62,
			Again = 0.6,
			Blow = { Damage = 0.8, Push = 60, Lift = 38 },
		},
		Hot = {
			Warn = 1.5,
			Seconds = 3.6,
			Every = 0.8,
			Radius = 9,
			Fuse = 0.85,
			Blow = { Damage = 0.25, Push = 10, Lift = 50, Burn = true },
			Slam = { Damage = 0.5 },
		},
		-- Damage = qué parte de su vida hay que quitarle mientras martillea para que se le caiga la espada.
		Forge = {
			Strikes = 6,
			Every = 1,
			Damage = 0.051,
			Rest = 4.4,
			Soft = 1.2,
			Ring = { Time = 2.1, Blow = { Damage = 0.22, Push = 30, Lift = 42 } },
		},
		Waves = {
			Warn = 0.7,
			Count = { 0, 3, 3 },
			Every = 1.25,
			Length = 100,
			Low = { Width = 64, Speed = 50, Blow = { Damage = 0.26, Tall = 4, Push = 30, Lift = 40, Burn = true } },
			High = {
				Width = 9,
				Spread = 36,
				Speed = 54,
				Blow = { Damage = 0.32, Tall = 14, Push = 40, Lift = 34 },
			},
		},
		Dash = {
			Count = { 0, 4, 5 },
			Warn = 0.7,
			Again = 0.52,
			Speed = 130,
			Width = 11,
			Length = 80,
			Blow = { Damage = 0.52, Push = 62, Lift = 40 },
			Trail = { Every = 11, Radius = 6, Seconds = 3, Blow = { Damage = 0.25, Push = 6, Lift = 34 } },
		},
		Whirl = {
			Warn = 0.9,
			Radius = 20,
			Seconds = 1.9,
			Speed = 24,
			Sparks = 14,
			Blow = { Damage = 0.6, Push = 70, Lift = 44, Burn = true },
			Spark = { Damage = 0.26 },
		},
		Embers = { Count = 5, Every = 2.8, Flight = 1.25, Radius = 6.5, Blow = { Damage = 0.35 } },
		Lines = {
			Hola = { "Customers. Lovely. I was running out of firewood." },
			Rojo = { "Red hot!", "Watch the floor!" },
			Clavado = { "It's… stuck!", "Let go, let go!" },
			Forja = { "Time to make my masterpiece!" },
			Caida = { "NO! It's getting cold!" },
			Espada = { "Fresh from the forge!" },
			Embestida = { "Slice and dice!", "Make way for steel!" },
			Final = { "Burn it ALL!" },
			Secuaces = { "Apprentices! To work!", "More hands on deck!" },
		},
	},
}

return BossConfig
