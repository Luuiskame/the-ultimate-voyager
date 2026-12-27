--!strict
-- Movilidad. Lo lee Simulation/MovementSim en servidor y cliente a la vez.
-- Unidades: studs, segundos.

return table.freeze({
	RunSpeed = 28,
	SprintSpeed = 41,
	SwimSpeed = 34,

	JumpPower = 58,
	AirJumpPower = 57,
	AirJumps = 1,
	CoyoteTime = 0.13, -- puedes saltar un pelín después de dejar el borde
	JumpBuffer = 0.16, -- o un pelín antes de tocar el suelo
	FallGravity = 45, -- gravedad extra al caer: saltos menos flotantes

	AirAccel = 230, -- control en el aire
	AirDrag = 0.45, -- qué tan rápido se pierde el impulso extra en el aire (por segundo)
	CoastDrag = 2.2, -- igual, pero sin tocar ninguna dirección
	FlingDrag = 0.1, -- igual, volando por un trampolín, una explosión, el gancho...
	MaxSpeed = 150,

	-- Impulso que conservas al aterrizar (deslizar, dash, retroceso...).
	MomentumDecay = 2.6,

	Dash = {
		Speed = 108,
		Time = 0.17,
		Charges = 2,
		Recharge = 1.5,
		Keep = 0.5, -- parte de la velocidad que queda al terminar
		Invulnerable = 0.26,
	},

	Slide = {
		Boost = 15, -- velocidad extra al empezar
		MinStart = 14, -- velocidad mínima para poder deslizarse
		MinSpeed = 17, -- por debajo de esto se corta
		Friction = 25,
		SlopeAccel = 105, -- cuesta abajo se acelera
		TurnRate = 2.6,
		MaxSpeed = 92,
		Cooldown = 0.3,
	},

	-- Salto de delfín: sales disparado del agua, ideal para volver al barco.
	SwimLeap = { Up = 68, Forward = 44, MaxDepth = 5 },

	-- Al timón
	HelmReach = 12,
})
