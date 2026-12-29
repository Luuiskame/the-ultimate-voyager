--!strict
-- Sonidos. Música: APM Music. Efectos: Pro Sound Effects (catálogos con licencia de Roblox).
-- Start: segundo donde empieza de verdad el sonido (muchos traen silencio al inicio).
-- Volume: ya compensado para que todos suenen parecido.

export type Sound = {
	Id: number,
	Volume: number,
	Start: number?,
	Stop: number?,
	Speed: number?,
	Vary: number?, -- variación aleatoria de tono
	Range: number?, -- distancia a la que deja de oírse
}

local Music: { [string]: { Id: number, Volume: number } } = {
	Lobby = { Id = 1845913205, Volume = 0.34 }, -- Walking On The Beach
	Fiesta = { Id = 1845455356, Volume = 0.32 }, -- Samba Street Party
	Mar = { Id = 1844398749, Volume = 0.32 }, -- Carnival In Trinidad
	Isla = { Id = 1837052375, Volume = 0.32 }, -- Hawaiian Calypso
	Combate = { Id = 1847233991, Volume = 0.34 }, -- Surf Rock A
	Ciudad = { Id = 1837464924, Volume = 0.34 }, -- Calypso Honey
	Jefe = { Id = 1842925663, Volume = 0.36 }, -- Pirate Battle
	-- Jefes con tema propio (BossConfig)
	Entrenador = { Id = 9038867549, Volume = 0.95 }, -- Beat Out My Drums
	Banista = { Id = 1838520295, Volume = 1.3 }, -- Elephant's Walk
	Costurera = { Id = 1837484984, Volume = 0.85 }, -- Tango La Morte
	Diva = { Id = 9042834345, Volume = 1.5 }, -- Carmen, Act I: L'amour est un oiseau rebelle (la canta ella)
	Inquilino = { Id = 1837500144, Volume = 1.25 }, -- Fishy Story
	Manta = { Id = 1846428560, Volume = 0.42 }, -- Forces Of Nature B
	Pulpini = { Id = 1837417404, Volume = 0.75 }, -- The Dark Magician
	Farolero = { Id = 1840020935, Volume = 3.2 }, -- Pop Goes the Weasel (cajita de música)
	Forjamares = { Id = 9038254050, Volume = 0.3 }, -- The Challenge of your Life
	-- La batalla final
	Tragamares = { Id = 1847569993, Volume = 0.53 }, -- Dramatic Sea Battle
	TragamaresFinal = { Id = 1839476774, Volume = 0.5 }, -- Another Battle
	Piojeza = { Id = 1839900537, Volume = 0.95 }, -- Flight of the Bumblebee
	Victoria = { Id = 1836490503, Volume = 0.95 }, -- Victory Fanfare
}

local Sfx: { [string]: Sound } = {
	-- Armas
	Revolver = { Id = 9117402631, Volume = 1.5, Vary = 0.06, Range = 420 },
	Trabuco = { Id = 9112912106, Volume = 1.3, Vary = 0.05, Range = 460 },
	TrabucoDoble = { Id = 9112912106, Volume = 1.8, Speed = 0.82, Range = 520 },
	Metralleta = { Id = 9118173739, Volume = 0.55, Speed = 1.35, Vary = 0.08, Range = 420 },
	Arpon = { Id = 9114001863, Volume = 1.6, Start = 0.02, Speed = 0.85, Range = 300 },
	Gancho = { Id = 9120629110, Volume = 1.7, Start = 0.03, Range = 220 },
	Pato = { Id = 9120222027, Volume = 1.8, Start = 0.06, Vary = 0.12, Range = 200 },
	Explosion = { Id = 9114224721, Volume = 0.8, Stop = 2.4, Vary = 0.08, Range = 600 },
	Tajo = { Id = 9119749145, Volume = 0.9, Start = 0.02, Vary = 0.1, Range = 160 },
	TajoRelampago = { Id = 9126229255, Volume = 1, Start = 0.1, Range = 220 },
	AnclaGiro = { Id = 9126013644, Volume = 1.2, Start = 0.1, Speed = 0.6, Vary = 0.06, Range = 180 },
	Anclazo = { Id = 9116673678, Volume = 0.5, Speed = 0.7, Range = 420 },
	Recarga = { Id = 9112910245, Volume = 1.2, Start = 0.75, Range = 80 },
	Vacio = { Id = 9119717529, Volume = 1.2, Range = 60 },
	Cambio = { Id = 9119717523, Volume = 0.7, Speed = 0.9, Range = 60 },

	-- Impactos
	Golpe = { Id = 9113537815, Volume = 0.6, Start = 0.02, Vary = 0.15, Range = 200 },
	Critico = { Id = 9113649171, Volume = 0.55, Speed = 1.3, Range = 200 },
	Inmune = { Id = 9116673771, Volume = 0.25, Speed = 1.6, Vary = 0.1, Range = 300 },
	Pop = { Id = 9113263649, Volume = 0.6, Vary = 0.15, Range = 260 },
	Herido = { Id = 9113225979, Volume = 0.6, Speed = 1.1, Vary = 0.08, Range = 120 },
	Chaleco = { Id = 9116673944, Volume = 0.28, Speed = 1.4, Range = 100 },

	-- Cachivaches: suenan a lo que son
	Tablas = { Id = 9119167640, Volume = 3, Start = 0.72, Speed = 1.15, Vary = 0.12, Range = 160 }, -- una tabla que cae
	Goma = { Id = 9118742154, Volume = 6.5, Start = 0.04, Vary = 0.15, Range = 160 },
	Bocinazo = { Id = 9119077202, Volume = 1.1, Start = 0.1, Stop = 0.9, Speed = 2.1, Vary = 0.1, Range = 180 },
	Laton = { Id = 9116739893, Volume = 6, Vary = 0.12, Range = 160 },
	Crujido = { Id = 9114495060, Volume = 4.5, Start = 0.2, Stop = 1.4, Vary = 0.12, Range = 200 },
	Cacareo = { Id = 9116332230, Volume = 1.5, Start = 0.58, Stop = 1, Speed = 1.15, Vary = 0.14, Range = 260 }, -- el cofre
	-- Bichos y bestias
	Cangrejo = { Id = 9113980480, Volume = 5, Vary = 0.15, Range = 160 },
	Rey = { Id = 9113987603, Volume = 1.1, Start = 0.6, Range = 420 },
	Tragamares = { Id = 9120653862, Volume = 1.1, Start = 0.6, Speed = 0.7, Range = 1600 },
	TragamaresRugido = { Id = 9113980319, Volume = 2.2, Start = 0.14, Speed = 0.6, Range = 1600 },
	Chispazo = { Id = 9116275998, Volume = 0.6, Start = 0.08, Vary = 0.1, Range = 260 },

	-- Jefes
	Silbato = { Id = 9118113825, Volume = 0.8, Range = 420 },
	Foca = { Id = 9118876144, Volume = 2, Start = 0.1, Range = 420 },
	-- Dame Jellybell: su voz, el gorgorito con el que ataca y la cadena que la sube
	Diva = { Id = 9042835712, Volume = 1.8, Start = 0.15, Range = 420 },
	Gorgorito = { Id = 9118776073, Volume = 2, Start = 0.1, Stop = 1.7, Range = 420 },
	Cadena = { Id = 9113766302, Volume = 1.6, Start = 0.04, Vary = 0.06, Range = 300 },
	Abismo = { Id = 9113985445, Volume = 1.25, Start = 0.45, Speed = 0.75, Range = 420 },
	Fragua = { Id = 9116302309, Volume = 1, Start = 0.05, Speed = 0.8, Range = 420 },
	Risa = { Id = 9116239118, Volume = 0.76, Start = 0.12, Range = 320 },
	Astillas = { Id = 9126242477, Volume = 0.75, Start = 0.18, Vary = 0.08, Range = 360 },
	Barril = { Id = 9116620884, Volume = 2.2, Start = 0.05, Range = 260 },
	Canonazo = { Id = 9114725473, Volume = 0.4, Start = 0.74, Vary = 0.06, Range = 700 },
	Cristal = { Id = 9114590297, Volume = 1.4, Start = 0.76, Range = 260 },
	Derrumbe = { Id = 9113216700, Volume = 0.65, Start = 0.15, Range = 320 },
	Desplome = { Id = 9125404769, Volume = 0.95, Range = 600 },
	Mordisco = { Id = 9114574156, Volume = 1.5, Start = 0.17, Vary = 0.06, Range = 420 },
	Aspirar = { Id = 9120768742, Volume = 1.5, Start = 1.2, Range = 600 },
	Latigazo = { Id = 9126211237, Volume = 1, Start = 0.13, Vary = 0.06, Range = 420 },
	Llamarada = { Id = 9114446277, Volume = 1.15, Start = 0.17, Vary = 0.08, Range = 260 },
	LlamaGrande = { Id = 9114439212, Volume = 0.62, Start = 0.7, Stop = 2.4, Range = 360 },
	Vapor = { Id = 9114887944, Volume = 1.15, Start = 0.1, Stop = 0.9, Vary = 0.06, Range = 220 },
	Ola = { Id = 9120606857, Volume = 0.58, Start = 0.22, Vary = 0.08, Range = 420 },
	Yunque = { Id = 9113445305, Volume = 1.15, Vary = 0.05, Range = 360 },
	Rayo = { Id = 9126067628, Volume = 2.9, Start = 0.15, Vary = 0.06, Range = 420 },
	Trueno = { Id = 9120016256, Volume = 1.65, Start = 0.12, Stop = 4, Range = 900 },
	Zumbido = { Id = 9114237487, Volume = 2.2, Start = 0.58, Range = 260 },
	Interruptor = { Id = 9120484518, Volume = 1.7, Start = 0.07, Range = 260 },
	-- La batalla en el mar
	OlaGrande = { Id = 9120611160, Volume = 2.6, Start = 0.12, Range = 900 },
	RugidoLargo = { Id = 9113980507, Volume = 1.2, Start = 0.22, Range = 1600 },
	Fondo = { Id = 9113987603, Volume = 0.65, Start = 0.6, Range = 900 },
	Golpazo = { Id = 1844539433, Volume = 1.5, Start = 0.36 },
	RocaRota = { Id = 9125392706, Volume = 1.4, Start = 0.58, Range = 700 },
	ExplosionGrande = { Id = 9117876774, Volume = 0.82, Start = 0.17, Range = 1000 },
	CanonGrave = { Id = 9125484367, Volume = 0.78, Range = 900 },
	Ballena = { Id = 9113907064, Volume = 1.4, Start = 0.2, Range = 1200 },
	Lluvia = { Id = 9112854469, Volume = 1 },
	-- Su Piojeza y los suyos
	Piojeza = { Id = 9117005157, Volume = 0.6, Start = 0.58, Stop = 1.4, Vary = 0.06, Range = 420 },
	Piojito = { Id = 9117007098, Volume = 0.9, Stop = 0.45, Vary = 0.15, Range = 200 },
	Cuerda = { Id = 9117323317, Volume = 0.65, Start = 0.1, Stop = 1.6, Vary = 0.06, Range = 260 },
	Corte = { Id = 9119055727, Volume = 0.75, Vary = 0.08, Range = 260 },
	Trago = { Id = 9114688489, Volume = 1.6, Start = 0.1, Range = 260 },
	Destello = { Id = 9125635650, Volume = 0.57, Start = 0.22, Stop = 2.4, Range = 360 },
	Carraca = { Id = 9120955606, Volume = 2.4, Start = 0.1, Stop = 0.8, Vary = 0.1, Range = 200 },
	Redoble = { Id = 1842251033, Volume = 0.5, Start = 1.9, Stop = 3.4 },
	-- El Gran Pulpini
	Humo = { Id = 9125640290, Volume = 1.3, Start = 0.04, Vary = 0.08, Range = 260 },
	Magia = { Id = 9116385056, Volume = 0.8, Start = 0.04, Vary = 0.05, Range = 260 },
	Cartas = { Id = 9118104432, Volume = 5.8, Start = 0.06, Stop = 0.5, Vary = 0.12, Range = 200 },
	Barajar = { Id = 9120956051, Volume = 1.3, Start = 0.1, Stop = 1.1, Speed = 1.4, Range = 260 },
	Serrucho = { Id = 9114769979, Volume = 0.85, Start = 0.3, Stop = 0.95, Speed = 1.2, Range = 300 },
	Tachan = { Id = 120301655619697, Volume = 0.62, Start = 0.2 },
	-- La orquesta de Maestro Chasquido. Nota = la que se afina para tocar la melodía.
	Nota = { Id = 9126161628, Volume = 2.2 },
	Tac = { Id = 9120917438, Volume = 1.8, Range = 260 },
	Bombo = { Id = 9113343286, Volume = 1.25, Start = 0.04 },
	Caja = { Id = 9113137945, Volume = 2.8, Vary = 0.04 },
	Platillo = { Id = 9113966184, Volume = 1.1 },
	Chasquido = { Id = 9114428331, Volume = 2, Range = 420 },
	Aplausos = { Id = 9113137529, Volume = 0.85, Start = 0.4, Stop = 4, Range = 300 },

	-- Movimiento
	Salto = { Id = 9126013382, Volume = 0.35, Start = 0.08, Speed = 1.25, Vary = 0.1, Range = 60 },
	DobleSalto = { Id = 9126013644, Volume = 0.7, Start = 0.1, Speed = 1.45, Vary = 0.08, Range = 80 },
	Dash = { Id = 9125648149, Volume = 0.7, Start = 0.1, Speed = 1.3, Vary = 0.08, Range = 90 },
	Rebote = { Id = 9111926008, Volume = 0.6, Vary = 0.1, Range = 140 },
	Chapuzon = { Id = 9120585252, Volume = 0.8, Start = 0.14, Stop = 1.8, Vary = 0.1, Range = 260 },
	ChapuzonGrande = { Id = 9120585252, Volume = 1.3, Start = 0.14, Speed = 0.65, Range = 900 },
	Geiser = { Id = 9125579343, Volume = 3, Start = 0.2, Range = 220 },

	-- Barco
	Motor = { Id = 9120888980, Volume = 0.32, Speed = 0.5, Vary = 0.05, Range = 200 },
	Bocina = { Id = 9119077202, Volume = 1, Start = 0.08, Stop = 1.7, Range = 900 },
	Repostar = { Id = 9117866003, Volume = 4, Start = 0.6, Stop = 2.4, Range = 120 },
	Torreta = { Id = 9118173999, Volume = 0.35, Speed = 1.7, Vary = 0.08, Range = 260 },

	-- Interfaz y recompensas
	Click = { Id = 9119717523, Volume = 1, Speed = 1.2 },
	Moneda = { Id = 9113849651, Volume = 0.7, Stop = 0.5, Speed = 1.25, Vary = 0.1, Range = 90 },
	Compra = { Id = 9113728049, Volume = 1.2, Start = 0.33 },
	Error = { Id = 9113537815, Volume = 0.6, Speed = 0.6 },
	Objetivo = { Id = 9125390321, Volume = 1, Start = 0.13, Stop = 1.6 },
	Cofre = { Id = 9116395089, Volume = 9, Range = 200 },
	Fiesta = { Id = 9120975564, Volume = 1, Start = 0.24, Range = 500 },
	Campana = { Id = 9125390321, Volume = 1.6, Start = 0.13, Speed = 0.45, Range = 700 },
	Fuegos = { Id = 9114447096, Volume = 1.6, Start = 0.33, Range = 900 },
	Curar = { Id = 9116394545, Volume = 14, Range = 60 },
	Gaviotas = { Id = 9118858259, Volume = 2.4, Vary = 0.1, Range = 400 },
}

return { Music = Music, Sfx = Sfx, MarineAmbience = { Id = 9112827718, Volume = 2.2 } }
