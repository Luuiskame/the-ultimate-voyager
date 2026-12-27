--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)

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
	Pose: number, -- animación para el cliente
	LastHitBy: Player?,
	Minion: boolean,
}

export type Target = {
	Player: Player,
	Root: BasePart,
	Position: Vector3,
	Velocity: Vector3,
	OnBoat: boolean,
	Helm: boolean, -- lleva el timón
	Swimming: boolean,
}

export type DamageInfo = {
	By: Player?,
	Crit: boolean?,
	Direction: Vector3?,
	Knockback: number?,
	Lift: number?,
	Kind: string?,
}

export type SpawnOptions = {
	Group: string?,
	Minion: boolean?,
	Scale: number?,
	HealthScale: number?,
	OnBoat: boolean?,
	State: string?,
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

return {
	Pose = { Idle = 0, Move = 1, Windup = 2, Attack = 3, Stun = 4, Hidden = 5, Air = 6, Roar = 7 },
}
