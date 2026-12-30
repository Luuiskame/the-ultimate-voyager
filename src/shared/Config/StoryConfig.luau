--!strict
-- Textos de la historia, en inglés como todo el juego. La lógica (cuándo pasa cada cosa) está en server/Services/Voyage.
-- El Tragamares aparece al comienzo, se traga la luz y se hunde. Vuelve en la batalla final: ahí se descubre que era el títere de
-- Su Piojeza. Hasta entonces se van dejando pistas: los hilos dorados que le salen de la boca, que él nunca había hecho daño a
-- nadie y, en la batalla, una voz que le da órdenes desde dentro (el "???", con su retrato en sombra).
-- "The Flotsam" son los Cachivaches: los trastos del puerto que despiertan con las migas de luz que se le caen.

export type Line = { Who: string, Text: string }

local Speakers: { [string]: Color3 } = {
	["Granny Tide"] = Color3.fromRGB(124, 172, 200),
	["Tragamares"] = Color3.fromRGB(156, 116, 188),
	["Keeper Lucio"] = Color3.fromRGB(214, 168, 92),
	["Captain Sprocket"] = Color3.fromRGB(196, 132, 92),
	["Her Lousiness"] = Color3.fromRGB(226, 178, 78),
	["???"] = Color3.fromRGB(226, 178, 78),
	-- Los jefes, cuando caen
	["Cap'n Crabtree"] = Color3.fromRGB(126, 164, 184),
	["Coach Puffer"] = Color3.fromRGB(226, 170, 100),
	["Sir Sudsworth"] = Color3.fromRGB(200, 180, 164),
	["Madame Bobbin"] = Color3.fromRGB(130, 162, 206),
	["Dame Jellybell"] = Color3.fromRGB(228, 142, 168),
	["The Crowned Widow"] = Color3.fromRGB(210, 86, 86),
	["The Tenant"] = Color3.fromRGB(210, 130, 92),
	["Maestro Snap"] = Color3.fromRGB(216, 126, 100),
	["The Electric Blanket"] = Color3.fromRGB(126, 150, 208),
	["The Great Octodini"] = Color3.fromRGB(180, 118, 196),
	["The Lamplighter"] = Color3.fromRGB(156, 148, 182),
	["Tideforger"] = Color3.fromRGB(152, 172, 192),
}

local Lines: { [string]: { Line } } = {
	Fiesta = {
		{
			Who = "Granny Tide",
			Text = "You made it! Tonight is the Lighthouse Festival: its light guides every boat on the sea.",
		},
		{ Who = "Keeper Lucio", Text = "Will you do the honors? Climb up and ring the bell to light it!" },
	},
	Aparicion = {
		{ Who = "Keeper Lucio", Text = "It's lit! Hang on... why is the water shaking?" },
	},
	Tragada = {
		{ Who = "Tragamares", Text = "GULP! ...Huh? Why did I do THAT?" },
		{
			Who = "Granny Tide",
			Text = "THE TRAGAMARES!! He swallowed the light! Without it, no boat will ever find its way home.",
		},
		{
			Who = "Keeper Lucio",
			Text = "And he chews with his mouth open! Every crumb of light wakes up a piece of junk. Smash them all before we sail!",
		},
	},
	Zarpar = {
		{
			Who = "Keeper Lucio",
			Text = "I don't get it... he used to wave at me every morning! And did you see those golden threads in his mouth?",
		},
		{
			Who = "Granny Tide",
			Text = "He's gone, far out at sea. Take The Brave Duckling and my compass: its arrow always points to the next island.",
		},
	},
	Timon = {
		{
			Who = "Granny Tide",
			Text = "She's low on fuel: bring barrels from the islands and toss them in the boiler. Fair winds!",
		},
	},
	Cangrejal = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) Crabpot Cay. The fishers all left... but their crab pots stayed. And now it's the pots that fish.",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) One fisher never left: Cap'n Crabtree, right at the top. He's sitting on a chest... and fishing for VISITORS.",
		},
	},
	SelvaRebote = {
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) Bounce Jungle! Those trampolines really do launch you: hop on to reach the upper levels.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) Hear that whistle at the top? That's Coach Puffer. Nobody has EVER passed his gym class!",
		},
	},
	Volcancito = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) Lil' Volcano is in a bad mood: the lava burns. And at the very top, something's splashing.",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) That's Sir Sudsworth, having his bath. He won't share his chest. Or his rubber duck.",
		},
	},
	PuertoAlegre = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) Jolly Harbor! Come in through the canal, you'll fit. Shop, heal up and catch your breath.",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) The lives you've got have to last the whole voyage. Don't sail out of here hurt!",
		},
	},
	Isla4 = {
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) It clouded over all of a sudden. And that's not fog hanging from the trees: it's cobwebs.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) Chandeliers with legs! They crouch before they pounce. That's your cue to get out of the way.",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) That giant hoop is Madame Bobbin's. She sells golden thread... and somebody tiny buys it ALL.",
		},
	},
	Isla5 = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) The canyon is crawling with legs. If you don't like it down there, there's a path up top.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) I hear the factory hired a new chandelier. This one doesn't bite. It's worse: she SINGS.",
		},
	},
	Isla6 = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) The Crowned Widow lives up there. You don't have to climb... but she guards a very good chest.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) Her helmet shrugs off almost anything. Her belly doesn't: wait until she holds still and shows it.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) If she catches you in a web, dash to break free. Or have a crewmate tear it open!",
		},
	},
	Puerto2 = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) Clear skies at last! And another port, just like Jolly Harbor: even the shopkeepers match.",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) Its armory has better weapons, and they don't come free.",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) The sailors here swear the Tragamares never hurt a soul. So who's making him do this?",
		},
	},
	Isla7 = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) Scrap Bay. This is where boats end up when they don't listen to their granny.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) The Tenant lives in the cove. Break his house and he'll run for another: that's when it hurts him most!",
		},
	},
	Isla8 = {
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) Hear that? Maestro Snap counts to three and strikes on four: tick, tick, tick... SNAP!",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) The tiles that light up are the ones that blow. And when he takes a bow, applaud with all you've got.",
		},
	},
	Isla9 = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) The Electric Blanket sleeps up top. And no, not the kind you put on a bed.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) If her lightning follows you, run next to a mast: she's the one who'll get the shock!",
		},
	},
	Puerto3 = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) Third port! Its armory has the priciest gear on the sea. And it's worth it.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) I found one of those golden threads in my lighthouse. Somebody is pulling that poor beast's strings!",
		},
	},
	Isla10 = {
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) On stage tonight: The Great Octodini, octopus and magician. Nothing he shows you is real.",
		},
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) When he hides in a top hat, don't take your eyes off it. And hit the right one!",
		},
	},
	Isla11 = {
		{
			Who = "Granny Tide",
			Text = "(on the radio) One lonely chest at the bottom of a chasm. What could possibly go wrong?",
		},
		{ Who = "Granny Tide", Text = "(on the radio) On green light, run. On red light, don't even blink!" },
	},
	Isla12 = {
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) The last island. Up there, Tideforger is making himself a sword of fire.",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) Well, let him finish it... and then take it. You'll need it against the Tragamares.",
		},
	},
	Puerto4 = {
		{
			Who = "Captain Sprocket",
			Text = "At last! I bolted six cannons onto The Brave Duckling. They fire on their own: just show him her side.",
		},
		{
			Who = "Captain Sprocket",
			Text = "And her boiler won't go out anymore: I dropped a chunk of volcano in it. Go as fast as you like!",
		},
		{ Who = "Granny Tide", Text = "(on the radio) He's next. Shop, heal up... and bring us back the light." },
	},
	Final = {
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) Those rocks... The Dentures. This is where he sleeps. Nobody let go of the helm!",
		},
	},
	-- Al empezar el segundo y el tercer tramo de la batalla
	Voz2 = {
		{ Who = "???", Text = "Who told you to stop, you big lump? BITE!" },
		{ Who = "Keeper Lucio", Text = "(on the radio) Who said that?! It came from INSIDE his mouth!" },
	},
	Voz3 = {
		{ Who = "???", Text = "Useless puppet! Must I pull EVERY string myself?" },
		{
			Who = "Granny Tide",
			Text = "(on the radio) Golden threads all over him! He isn't hungry: somebody is making him do it!",
		},
	},
	-- La escena en la que sale quien lo manejaba. Van a compás con lo que se ve (BossConfig.tragamares.Scene)
	Vencido = {
		{ Who = "Tragamares", Text = "Cough, cough...! There's something... on my tongue..." },
	},
	Destronada = {
		{ Who = "Her Lousiness", Text = "HOW DARE YOU! Nobody touches MY PUPPET!" },
	},
	Hilos = {
		{
			Who = "Her Lousiness",
			Text = "I pull, he bites. I pull, he swallows a whole lighthouse. See? It's so eas...",
		},
	},
	Rotos = {
		{ Who = "Her Lousiness", Text = "MY THREADS! Bah! I still have the light. Catch me if you can!" },
	},
	Persecucion = {
		{
			Who = "Tragamares",
			Text = "I can... stop chewing? I never wanted the light. She pulled... and I swallowed...",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) A LOUSE, pulling his strings all along! After her: follow the trail of light to the Old Lighthouse!",
		},
	},
	FaroViejo = {
		{
			Who = "Keeper Lucio",
			Text = "(on the radio) She turned the Old Lighthouse into a puppet theater! There's a first-aid stand by the plaza: heals for everyone.",
		},
		{
			Who = "Granny Tide",
			Text = "(on the radio) She's tiny and quick as lightning. Make her crash into a rock!",
		},
	},
	Victoria = {
		{ Who = "Her Lousiness", Text = "My crown! My puppets! I'll be back... as soon as I find another tongue!" },
		{ Who = "Granny Tide", Text = "(on the radio) YOU DID IT! Open that chest: the light is inside." },
	},
	-- Lo que dice cada jefe al caer ("Cae:" y su especie): nombra al siguiente, para que apetezca llegar
	["Cae:pescador"] = {
		{
			Who = "Cap'n Crabtree",
			Text = "Arr! The one that got away was... ME. Just wait till COACH PUFFER blows his whistle at ye!",
		},
	},
	["Cae:entrenador"] = {
		{
			Who = "Coach Puffer",
			Text = "Fine! You PASS gym class. Now hit the SHOWERS... if Sir Sudsworth ever gets out of them.",
		},
	},
	["Cae:banista"] = {
		{
			Who = "Sir Sudsworth",
			Text = "My TOWEL! In TATTERS! Madame Bobbin shall hear of this. She stabs first and measures later!",
		},
	},
	["Cae:costurera"] = {
		{
			Who = "Madame Bobbin",
			Text = "I'm out of thread... and Dame Jellybell's gown isn't READY! Oh, that woman is going to SCREAM.",
		},
	},
	["Cae:diva"] = {
		{
			Who = "Dame Jellybell",
			Text = "My greatest finale! Just don't tell the Widow. She hates music. And guests. And YOU, probably.",
		},
	},
	["Cae:viuda"] = {
		{
			Who = "The Crowned Widow",
			Text = "The wedding is OFF! Past the next port, bother the Tenant instead. He never pays his rent.",
		},
	},
	["Cae:inquilino"] = {
		{
			Who = "The Tenant",
			Text = "That was my LAST house! I'd move in with Maestro Snap... if I could stand all that ticking.",
		},
	},
	["Cae:chasquido"] = {
		{
			Who = "Maestro Snap",
			Text = "Tick... tick... I missed a beat! Shhh. Don't wake the Blanket on your way. She gets ELECTRIC.",
		},
	},
	["Cae:manta"] = {
		{
			Who = "The Electric Blanket",
			Text = "Bzzt... unplugged. Go and see Octodini's show, will you? I always sleep right through it.",
		},
	},
	["Cae:pulpini"] = {
		{
			Who = "The Great Octodini",
			Text = "And for my last trick... I LOSE! Careful at the Lamplighter's. He can't stand people who MOVE.",
		},
	},
	["Cae:farolero"] = {
		{
			Who = "The Lamplighter",
			Text = "Lights out, at last. You want a light that never dies? Ask Tideforger. He makes swords of it.",
		},
	},
	["Cae:forjamares"] = {
		{
			Who = "Tideforger",
			Text = "Finest blade I ever made. You'll need it: HE is past the last port. And he's not alone in there...",
		},
	},
	Fin = {
		{
			Who = "Tragamares",
			Text = "No more strings! Friends? Sorry about the lighthouse. And about the party. And about all the junk.",
		},
		{ Who = "Keeper Lucio", Text = "LOOK AT THAT! The Old Lighthouse, shining again! We can see it from here!" },
		{ Who = "Granny Tide", Text = "Come home, heroes. We still have half a party to finish." },
	},
}

-- De qué se le acusa a cada jefe en su cartel de «se busca» (client/View/PosterView)
local Crimes: { [string]: string } = {
	pescador = "FISHING WITHOUT A LICENSE",
	entrenador = "ASSAULT WITH PUSH-UPS",
	banista = "USING ALL THE HOT WATER",
	costurera = "ARMED AND FASHIONABLE",
	diva = "HITTING HIGH NOTES. AND PEOPLE.",
	viuda = "LOSING 6 HUSBANDS",
	inquilino = "49 YEARS OF UNPAID RENT",
	chasquido = "TICKING IN PUBLIC",
	manta = "SHOCKING BEHAVIOR",
	pulpini = "CHEATING WITH ALL 8 HANDS",
	farolero = "SWALLOWING STREETLIGHTS",
	forjamares = "PLAYING WITH FIRE",
}

return {
	Crimes = Crimes,
	Villain = "Tragamares",
	Queen = "Her Lousiness",
	Shadow = "???", -- ella, cuando todavía no se sabe quién es
	Speakers = Speakers,
	Lines = Lines,
	Objectives = {
		Esperar = "Waiting for the crew (%d/%d)",
		Fiesta = "Ring the lighthouse bell",
		Aparicion = "What's going on...?",
		Defender = "Smash the Pinchpots before you sail",
		Abordar = "To the boat! Climb aboard The Brave Duckling",
		Timon = "Take the helm and follow the arrow",
		Llegar = "Follow the arrow to %s",
		Combustible = "Find barrels at %s and toss them in the boiler",
		Seguir = "Get back on the boat and sail on",
		Ciudad = "Dock at %s",
		Preparar = "Shop, heal and gear up. Set sail whenever you like",
		Final = "Follow the arrow to The Dentures",
		Batalla = "Beat the Tragamares: show him the boat's side and the cannons fire",
		Timonel = "Somebody take the helm!",
		-- De la batalla al Faro Viejo
		TimonTras = "After her! Somebody take the helm",
		Tras = "After her! Follow the trail of light",
		Subir = "She's on the stage! Follow the trail of light",
		Reina = "Beat Her Lousiness: she pulled his strings",
		Luz = "Open the chest: the light is inside",
	},
	-- El título que sale cuando se levantan las nasas de la fiesta
	Alarm = { Title = "DEFEND THE ISLAND!", Text = "Smash all %d Pinchpots before you set sail" },
	-- Lo que se le dice a quien quiere coger el timón antes de tiempo, según la etapa (server/Services/Voyage)
	Moored = {
		Fiesta = "Not yet! Ring the bell first",
		Aparicion = "Not now! Look at the water...",
		Defender = "Can't sail yet! Pinchpots left: %d",
	} :: { [string]: string },
	CrabsAtStart = 6,
	FuelGoal = 2,
}
