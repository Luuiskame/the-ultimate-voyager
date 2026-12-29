--!strict
-- El barco: medidas, manejo y combustible. No tiene vida: nadie lo ataca, los bichos suben a bordo.
-- Es una barcaza larga y ancha, de un solo nivel. Todas las posiciones son locales al casco (la proa mira
-- hacia -Z). Si cambias las medidas, revisa los muelles en RouteConfig: el barco amarra de costado y tiene
-- que caber.

return table.freeze({
	Name = "The Brave Duckling",

	Hull = Vector3.new(44, 6, 130),
	RideHeight = 1.4, -- altura del centro del casco sobre el agua
	DeckY = 3,
	RailHeight = 2.3, -- borda: no te caes corriendo, pero la saltas sin esfuerzo
	-- Media planta, de proa a popa: (distancia al centro, z). La otra mitad es su espejo.
	Outline = {
		Vector2.new(8, -65),
		Vector2.new(15, -54),
		Vector2.new(22, -38),
		Vector2.new(22, 65),
	},
	GangwayHalf = 4, -- la borda se abre a media eslora, en z = 0, para las pasarelas

	Helm = Vector3.new(0, 3, 34), -- donde se para quien conduce (a la altura de los pies)
	Boiler = Vector3.new(0, 3, 52), -- la caldera, justo detrás de la silla
	FuelTank = Vector3.new(0, 3, 45), -- delante de la boca de la caldera: ahí apunta la flecha
	Spawns = {
		Vector3.new(-7, 3, 14),
		Vector3.new(7, 3, 14),
		Vector3.new(-7, 3, 6),
		Vector3.new(7, 3, 6),
		Vector3.new(-7, 3, -4),
		Vector3.new(7, 3, -4),
	},
	TurretSlots = {
		Vector3.new(-16, 3, -34),
		Vector3.new(16, 3, -34),
		Vector3.new(-16, 3, 52),
		Vector3.new(16, 3, 52),
	},
	-- Cañones de la batalla final: tres por banda (la izquierda primero). Los monta el último puerto, y disparan solos cuando
	-- el Tragamares queda de costado: ahí está la gracia de llevar el timón.
	CannonSlots = {
		Vector3.new(-18.6, 3, -23),
		Vector3.new(-18.6, 3, -11),
		Vector3.new(-18.6, 3, 21),
		Vector3.new(18.6, 3, -23),
		Vector3.new(18.6, 3, -11),
		Vector3.new(18.6, 3, 21),
	},
	-- Arc = grados a cada lado del costado. Speed = lo que corre la bala. Damage va con la vida del Tragamares (MonsterConfig):
	-- entre los seis hacen casi la mitad del trabajo.
	Cannon = { Range = 290, Arc = 34, Damage = 150, Reload = 3.1, Stagger = 0.14, Speed = 300 },

	-- Puntos del borde que "tocan fondo": empujan el barco lejos de islas y muelles.
	Bumpers = {
		Vector3.new(0, 0, -68),
		Vector3.new(-10, 0, -65),
		Vector3.new(10, 0, -65),
		Vector3.new(-18, 0, -52),
		Vector3.new(18, 0, -52),
		Vector3.new(-23, 0, -34),
		Vector3.new(23, 0, -34),
		Vector3.new(-23, 0, -12),
		Vector3.new(23, 0, -12),
		Vector3.new(-23, 0, 12),
		Vector3.new(23, 0, 12),
		Vector3.new(-23, 0, 38),
		Vector3.new(23, 0, 38),
		Vector3.new(-22, 0, 64),
		Vector3.new(22, 0, 64),
		Vector3.new(0, 0, 68),
	},

	Handling = {
		MaxSpeed = 66,
		BoostSpeed = 100,
		ReverseSpeed = 22,
		RowSpeed = 15, -- sin combustible: a remar
		Accel = 30,
		Brake = 24,
		TurnRate = 0.65,
		RudderRate = 4, -- la pala tarda 1/4 de segundo en ir del centro a un lado
		SideGrip = 2.6,
	},

	-- La cola de timonazos (Shared/Simulation/BoatSim explica por qué existe).
	Helmsman = {
		Rate = 30, -- apuntes por segundo
		Size = 9, -- cuántos se guardan
		-- Con cuántos apuntes de retraso se obedece si va alguien más a bordo: 6 son 0,2 segundos. A solas, ninguno.
		CrewDelay = 6,
	},

	Fuel = {
		Max = 100,
		Start = 40,
		PerSecond = 1.15,
		BoostMultiplier = 2.6,
		LowWarning = 0.2,
	},
})
