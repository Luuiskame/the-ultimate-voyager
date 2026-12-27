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

	-- Bichos
	Cangrejo = { Id = 9113980480, Volume = 5, Vary = 0.15, Range = 160 },
	Mono = { Id = 9119557011, Volume = 1.6, Start = 0.04, Vary = 0.15, Range = 180 },
	Planta = { Id = 9119669074, Volume = 0.5, Start = 0.31, Vary = 0.15, Range = 180 },
	Rey = { Id = 9113987603, Volume = 1.1, Start = 0.6, Range = 420 },
	Tragamares = { Id = 9120653862, Volume = 1.1, Start = 0.6, Speed = 0.7, Range = 1600 },
	TragamaresRugido = { Id = 9113980319, Volume = 2.2, Start = 0.14, Speed = 0.6, Range = 1600 },
	Chispazo = { Id = 9116275998, Volume = 0.6, Start = 0.08, Vary = 0.1, Range = 260 },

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
