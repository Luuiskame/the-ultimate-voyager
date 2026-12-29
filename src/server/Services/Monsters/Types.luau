--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local PoseConfig = require(ReplicatedStorage.Shared.Config.PoseConfig)

export type Monster = {
	Id: number,
	Species: string,
	Def: MonsterConfig.Species,
	Variant: MonsterConfig.Variant,
	Tier: number,
	Group: string,
	Holder: Configuration,
	Dead: boolean,

	Health: number,
	MaxHealth: number,
	Damage: number,
	Speed: number,
	Scale: number,

	-- Posición de los pies. Si OnBoat, `Position` es local al barco.
	Position: Vector3,
	OnBoat: boolean,
	Yaw: number,
	Air: number, -- altura extra (cuando salta o lo lanzan)
	AirVelocity: number,
	Push: Vector3, -- empujón que se va frenando
	Home: Vector3,

	State: string,
	StateAt: number, -- cuándo empezó el estado
	NextAttack: number,
	Target: Player?,
	Aim: Vector3, -- dirección o punto fijado al preparar el ataque
	Memory: { [string]: any }, -- datos propios de cada comportamiento
	Pose: number, -- animación para el cliente (PoseConfig)
	Flip: boolean, -- cambia cuando se repite una postura, para que la animación vuelva a empezar
	LastHitBy: Player?,
	Minion: boolean,
	Worth: number, -- qué parte de sus monedas da
}

export type Target = {
	Player: Player,
	Root: BasePart,
	Position: Vector3,
	Velocity: Vector3,
	OnBoat: boolean,
	Helm: boolean, -- lleva el timón
	Swimming: boolean,
	Caught: boolean, -- atrapado en una telaraña
}

export type DamageInfo = {
	By: Player?,
	Crit: boolean?,
	Direction: Vector3?,
	Knockback: number?,
	Lift: number?,
	Kind: string?,
	Fire: boolean?, -- con un arma en llamas: quema los hilos y las marionetas de Su Piojeza
}

export type SpawnOptions = {
	Group: string?,
	Minion: boolean?,
	Scale: number?,
	HealthScale: number?,
	OnBoat: boolean?,
	State: string?,
	Owner: Player?, -- a quién atrapa (telarañas)
	Worth: number?, -- qué parte de sus monedas da (si no se dice, todas; los que nacen de otro, menos de la mitad). Con 0, ninguna
	-- Exactos: ni el tier ni la tripulación los cambian (los secuaces de los jefes).
	Health: number?,
	Damage: number?,
}

-- Lo que Behaviors necesita del núcleo (así no se requieren en círculo).
export type Core = {
	All: { [number]: Monster },
	CrewSize: number,
	center: (Monster) -> Vector3,
	worldPosition: (Monster) -> Vector3,
	radius: (Monster) -> number,
	event: (string, ...any) -> (),
	setState: (Monster, string, number?) -> (),
	spawn: (string, number, Vector3, SpawnOptions?) -> Monster?,
	kill: (Monster, Player?) -> (),
	dispose: (Monster) -> (),
	damage: (Monster, number, DamageInfo) -> (number, boolean),
	inRadius: (Vector3, number) -> { Monster },
	groundAt: (number, number, number, number?, number?) -> number?,
	blocked: (Monster, Vector3, number) -> boolean,
	clearance: (Monster, Vector3) -> Vector3,
}

return { Pose = PoseConfig }
