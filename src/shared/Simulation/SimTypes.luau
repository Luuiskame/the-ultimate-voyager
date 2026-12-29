--!strict
-- Datos de un jugador en un paso de simulación.
export type Frame = {
	Player: Player,
	Humanoid: Humanoid,
	Root: BasePart,
	Context: Instance,
	Now: number,
	Camera: CFrame,
	Look: Vector3,
	Held: number, -- botones pulsados (bits de SimInput)
	Pressed: number, -- botones pulsados justo en este paso
	Move: Vector3, -- dirección pedida con las teclas o la palanca, en el mundo y sin altura
	-- Lo rellena MovementSim para WeaponSim:
	Airborne: boolean,
	Swimming: boolean,
	Stroke: Vector3?, -- nadando: la velocidad a la que se quiere ir
	Climbing: boolean,
	AtHelm: boolean,
	Caught: boolean, -- pegado a una telaraña: puede disparar, pero nada lo mueve
	Platform: Vector3, -- velocidad del barco si vas encima
	Driven: boolean, -- la velocidad la puso la simulación: el Humanoid no debe frenarla
}

return nil
