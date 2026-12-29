--!strict
-- Posturas de los bichos: el servidor dice en cuál está cada uno (viaja con su posición) y el cliente la anima. Caben de la
-- 0 a la 31.
return table.freeze({
	Idle = 0,
	Move = 1,
	Windup = 2, -- va a atacar: parpadea en rojo
	Attack = 3,
	Stun = 4,
	Hidden = 5,
	Air = 6,
	Roar = 7,
	Charge = 8, -- con las luces encendidas (Puppet.Lamps)
	Rest = 9, -- cansado, enseñando el punto débil
	-- Solo los jefes con guion (server/Services/Monsters/Bosses). Cada uno las dibuja a su manera.
	Roll = 10,
	Spin = 11,
	Cast = 12,
	Aim = 13,
	Throw = 14,
	Bow = 15,
	Dive = 16,
	Under = 17,
	Laugh = 18,
	Beat = 19,
	Flee = 20,
	Gape = 21, -- con la boca abierta
	Forge = 22,
	Slash = 23,
	Stuck = 24,
	Cower = 25,
})
