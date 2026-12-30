--!strict
-- Lo que hacen las armas por su cuenta en la mano: respiran, lo que cuelga se balancea, el tambor avanza con cada tiro, la
-- gaviota bate las alas... Y si su dueño lleva un rato quieto, cada una hace su gracia.
--
-- Solo es dibujo: cuándo se dispara lo decide la simulación, y cómo se sostienen, View/WeaponView. Los huesos vienen en el
-- modelo (blender/taller). Uno que se llame igual se mueve igual en todas las armas y skins: está en BONES o en HANGING.
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Fx = require(script.Parent.Fx)
local WeaponModels = require(script.Parent.WeaponModels)

type Weapon = WeaponModels.Weapon
type Swing = { Way: Vector3, Speed: Vector3 }

-- Lo que hay que contarle en cada cuadro.
export type Frame = {
	Now: number,
	Dt: number,
	Ready: number, -- 0 en reposo, 1 apuntando
	Shot: number, -- segundos desde el último ataque
	Shots: number, -- el contador de ataques
	Load: number?, -- segundos que lleva recargando
	Quiet: boolean, -- quieto y sin nada entre manos
	Speed: number, -- a qué velocidad anda, en studs por segundo
	Velocity: Vector3,
	Open: number, -- cuánto se abre la hoja de la espada morada: 0, entera; 1, en pedazos hasta donde alcanza el tajo
	Near: boolean, -- ¿se ve bien? De lejos, los huesos no se mueven
}
-- Lo que hace con la mano y el arma. At va en brazos; Pose es un giro completo, y Blend, cuánto manda.
export type Pose = { At: Vector3, Turn: CFrame, Loose: CFrame, Weight: number, Pose: CFrame?, Blend: number }

export type Motion = {
	Id: string,
	Skin: string?,
	Weapon: Weapon,
	Swings: { [string]: Swing },
	Drum: number,
	Wheel: number,
	Flap: number, -- 0 a 1: cuánto se agitan alas, aletas y pinzas
	Rest: number, -- desde cuándo está en calma
	TrickAt: number, -- cuándo toca la siguiente gracia; mientras la hace, cuándo empezó
	Trick: boolean,
	Cue: number, -- cuántos momentos de la gracia han pasado ya
}

local A = CFrame.Angles
local TAU = math.pi * 2
local ZERO, UP = Vector3.zero, Vector3.yAxis
local rgb = Color3.fromRGB
local LILAC = rgb(190, 140, 255)

local WeaponMotion = {}

local function smooth(t: number): number
	local k = math.clamp(t, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Sube hasta 1 antes de `rise`, se queda y baja desde `fall`.
local function hump(t: number, rise: number, fall: number): number
	return smooth(t / rise) * (1 - smooth((t - fall) / (1 - fall)))
end

-- Huesos -----------------------------------------------------------------------------------------

type Look = { M: Motion, F: Frame, T: number, Jolt: number, Trick: number }

local function reload(load: number?, from: number, to: number): number
	return if load then math.sin(math.pi * math.clamp((load - from) / (to - from), 0, 1)) else 0
end

local function wing(side: number): (Look) -> CFrame
	return function(c)
		local lively = math.max(c.M.Flap, c.Jolt)
		return A(0, 0, side * (math.sin(c.T * 1.8) * 0.07 + math.sin(c.T * 26) * 0.5 * lively - 0.35 * lively))
	end
end

local function fin(side: number): (Look) -> CFrame
	return function(c)
		return A(0, 0, side * (math.sin(c.T * 1.5) * 0.12 + math.sin(c.T * 14) * 0.34 * math.max(c.M.Flap, c.Jolt)))
	end
end

local function claw(side: number): (Look) -> CFrame
	return function(c)
		-- Se abre despacio y se cierra de golpe.
		local open = 0.1 + math.sin(c.T * 1.3 + side) * 0.05
		local snap = c.M.Flap * math.max(0, math.sin(c.T * 13)) ^ 0.4
		return A(0, side * -(open + 0.3 * snap - 0.16 * c.Jolt), 0)
	end
end

-- Los pedazos de la espada morada: los sujeta el rayo que lleva dentro. En calma flotan y crujen; al cortar se separan, cada uno
-- más lejos que el anterior, y la espada llega hasta donde llega el tajo.
local SPREAD = { 0.5, 1.5, 2.6, 3.6 } -- la guarda, el medio, la punta de la hoja y la aguja
WeaponMotion.STRETCH = SPREAD[4]
local function shard(row: number, side: number): (Look) -> CFrame
	return function(c)
		local open, own = c.F.Open, row * 1.9 + side
		local jitter = math.sin(c.T * 23 + own * 3) * (0.012 + 0.05 * open)
		local lift = side * (0.03 + 0.025 * math.sin(c.T * 1.6 + own) + 0.05 * c.Trick + 0.16 * open * (row % 2))
		return CFrame.new(jitter, lift + jitter, -SPREAD[row] * open + 0.03 * math.sin(c.T * 1.2 + own * 2))
			* A(side * 0.09 * open + 0.012 * math.sin(c.T * 1.9 + own), 0, open * 0.5 * math.sin(own * 2))
	end
end

-- Las lenguas de la espada de fuego: entran y salen de la hoja, cada una a su aire. Al cortar se estiran y se van hacia atrás.
local function tongue(row: number): (Look) -> CFrame
	return function(c)
		local lively = math.max(c.M.Flap, c.F.Open)
		local lick = math.sin(c.T * (7 + row) + row * 2.1) * 0.6 + math.sin(c.T * (13 + row * 1.7)) * 0.4
		return CFrame.new(0, -0.14 + 0.16 * lick + 0.34 * lively, 0.12 * lively) * A(0.2 * lick + 0.5 * lively, 0, 0)
	end
end

local BONES: { [string]: (Look) -> CFrame } = {
	Llama1 = tongue(1),
	Llama2 = tongue(2),
	Llama3 = tongue(3),
	Llama4 = tongue(4),
	Llama5 = tongue(5),
	TrozoA1 = shard(1, 1),
	TrozoA2 = shard(1, -1),
	TrozoB1 = shard(2, 1),
	TrozoB2 = shard(2, -1),
	TrozoC1 = shard(3, 1),
	TrozoC2 = shard(3, -1),
	Punta = shard(4, 0),
	Tambor = function(c)
		return A(0, 0, c.M.Drum)
	end,
	Lata = function(c)
		return A(c.M.Drum, 0, 0)
	end,
	Llave = function(c)
		return A(0, 0, c.T * 0.7 + c.M.Drum * 2)
	end,
	Corredera = function(c)
		return CFrame.new(0, 0, 0.42 * c.Jolt)
	end,
	Cerrojo = function(c)
		-- Tras el tiro: gira, atrás y a su sitio.
		local back = math.sin(math.pi * math.clamp((c.F.Shot - 0.22) / 0.42, 0, 1))
		back = math.max(back, reload(c.F.Load, 0.15, 0.9))
		return CFrame.new(0, 0, 0.5 * back) * A(0, 0, math.min(back * 3, 1) * 0.9)
	end,
	Martillos = function(c)
		return A(-0.55 * smooth((c.F.Shot - 0.16) / 0.25), 0, 0)
	end,
	Cargador = function(c)
		local out = reload(c.F.Load, 0.1, 1.05)
		return CFrame.new(0, -1.5 * out - 0.16 * math.max(0, math.sin(c.Trick * TAU * 2)), 0) * A(0.5 * out, 0, 0)
	end,
	Ocular = function(c)
		return CFrame.new(0, 0, 0.34 * math.max(c.F.Ready, hump(c.Trick, 0.2, 0.8)))
	end,
	Corcho = function(c)
		return CFrame.new(0, 0, if c.F.Shot < 0.09 then -1.1 else -0.12 * (1 - smooth((c.F.Shot - 0.09) / 0.12)))
	end,
	Fuelle = function(c)
		return CFrame.new(0, 0, math.sin(c.T * 1.4) * 0.05 + 0.16 * c.Jolt + 0.12 * math.sin(c.Trick * TAU * 3))
	end,
	Gorra = function(c)
		return CFrame.new(0, 0.34 * c.Jolt + 0.5 * math.sin(math.pi * math.clamp(c.Trick * 3 - 1, 0, 1)), 0)
			* A(0.22 * c.Jolt, 0, 0)
	end,
	Rueda1 = function(c)
		return A(c.M.Wheel, 0, 0)
	end,
	Rueda2 = function(c)
		return A(c.M.Wheel, 0, 0)
	end,
	Mecha = function(c)
		return A(math.sin(c.T * 5) * 0.1, 0, math.sin(c.T * 3.7) * 0.12)
	end,
	AlaI = wing(-1),
	AlaD = wing(1),
	AletaI = fin(-1),
	AletaD = fin(1),
	PinzaI = claw(-1),
	PinzaD = claw(1),
	AntenaI = function(c)
		return A(math.sin(c.T * 2.1) * 0.1 + 0.3 * c.Jolt, math.sin(c.T * 1.6) * 0.14, 0)
	end,
	AntenaD = function(c)
		return A(math.sin(c.T * 1.9 + 2) * 0.1 + 0.3 * c.Jolt, math.sin(c.T * 1.4 + 1) * 0.14, 0)
	end,
	Cola = function(c)
		return A(math.sin(c.T * 1.7) * 0.1 + math.sin(c.T * 12) * 0.3 * c.M.Flap - 0.3 * c.Jolt, 0, 0)
	end,
	Vela = function(c)
		return A(0.2 - 0.26 * math.max(c.F.Ready, c.M.Flap) + math.sin(c.T * 1.6) * 0.03, 0, 0)
	end,
}

-- Lo que cuelga: cuánto tira hacia abajo y cuánto tarda en pararse.
local HANGING: { [string]: { Pull: number, Drag: number, Wind: number } } = {
	Etiqueta = { Pull = 90, Drag = 4, Wind = 0.018 },
	Farol = { Pull = 70, Drag = 3.4, Wind = 0.014 },
	Eslabones = { Pull = 80, Drag = 3, Wind = 0.012 },
	Trapo = { Pull = 60, Drag = 5, Wind = 0.03 },
	Alga = { Pull = 46, Drag = 5, Wind = 0.03 },
	Banderin = { Pull = 40, Drag = 6, Wind = 0.05 },
	Cinta1 = { Pull = 40, Drag = 6, Wind = 0.045 },
	Cinta2 = { Pull = 26, Drag = 4.6, Wind = 0.06 },
	Cinta3 = { Pull = 18, Drag = 3.8, Wind = 0.07 },
}
local PARENTS: { [string]: string } = { Cinta2 = "Cinta1", Cinta3 = "Cinta2", Ocular = "Catalejo" }

-- Hacia dónde cae, visto desde el arma. Un muelle: así se pasa de largo y vuelve.
local function hang(c: Look, name: string, rest: Vector3): Vector3
	local how = HANGING[name]
	local handle = c.M.Weapon.Handle.CFrame
	local world = -UP
		- c.F.Velocity * how.Wind
		+ Vector3.new(math.sin(c.T * 1.1), 0, math.cos(c.T * 0.9)) * how.Wind * 2
	local target = handle:VectorToObjectSpace(world.Unit)
	local swing = c.M.Swings[name]
	if not swing then
		swing = { Way = rest, Speed = ZERO }
		c.M.Swings[name] = swing
	end
	local dt = math.min(c.F.Dt, 1 / 30)
	swing.Speed += ((target - swing.Way) * how.Pull - swing.Speed * how.Drag) * dt
	local way = swing.Way + swing.Speed * dt
	swing.Way = if way.Magnitude > 0.05 then way.Unit else rest
	return swing.Way
end

local function place(c: Look)
	local moved: { [string]: CFrame } = {}
	local bones = c.M.Weapon.Bones
	local function put(name: string): CFrame
		local bone = bones[name]
		if not bone then
			return CFrame.identity
		elseif moved[name] then
			return moved[name]
		end
		local parent = PARENTS[name]
		local base = if parent then put(parent) else CFrame.identity
		local turn = CFrame.identity
		if HANGING[name] and bone.Way.Magnitude > 0.01 then
			local rest = bone.Way.Unit
			local way = base:VectorToObjectSpace(hang(c, name, rest))
			-- Dada la vuelta del todo no hay un giro único: se queda como estaba.
			if rest:Dot(way) > -0.98 then
				turn = CFrame.fromRotationBetweenVectors(rest, way)
			end
		elseif BONES[name] then
			turn = BONES[name](c)
		end
		local whole = base * bone.Pivot * turn * bone.Pivot:Inverse()
		moved[name] = whole
		for _, piece in bone.Pieces do
			piece.Joint.Transform = piece.Rest:Inverse() * whole * piece.Rest
		end
		return whole
	end
	for name in bones do
		put(name)
	end
end

-- Gracias ----------------------------------------------------------------------------------------
-- Una por arma, cada pocos segundos de calma. `t` va de 0 a 1. `cue(n, t)` es cierto una sola vez, al llegar a `t`.

type Cue = (index: number, at: number) -> boolean
type Trick = { Time: number, Run: (m: Motion, t: number, cue: Cue, now: number) -> Pose }

local function pose(options: { [string]: any }): Pose
	return {
		At = options.At or ZERO,
		Turn = options.Turn or CFrame.identity,
		Loose = options.Loose or CFrame.identity,
		Weight = options.Weight or 0,
		Pose = options.Pose,
		Blend = options.Blend or 0,
	}
end

local function around(point: Vector3, turn: CFrame): CFrame
	return CFrame.new(point) * turn * CFrame.new(-point)
end

-- Por el aire: sube y baja mientras da vueltas.
local function toss(m: Motion, t: number, height: number, turns: number, point: Vector3): CFrame
	local k = math.clamp(t, 0, 1)
	local lift = m.Weapon.Handle.CFrame:VectorToObjectSpace(UP) * (height * 4 * k * (1 - k))
	return CFrame.new(lift) * around(point, A(smooth(k) * TAU * turns, 0, 0))
end

local function muzzle(m: Motion): Vector3
	return m.Weapon.Muzzle.WorldPosition
end

local function spot(m: Motion, name: string): Vector3?
	local found = m.Weapon.Handle:FindFirstChild(name)
	return if found and found:IsA("Attachment") then found.WorldPosition else nil
end

local function flourish(m: Motion, t: number, cue: Cue): Pose
	local up = hump(t, 0.2, 0.75)
	if cue(1, 0.2) or cue(2, 0.45) then
		Audio.play("Tajo", m.Weapon.Handle.Position, 0.35, 1.35)
	end
	return pose({ At = Vector3.new(0.12, 0.34, -0.3) * up, Turn = A(-smooth((t - 0.12) / 0.66) * TAU * 2, 0, 0) })
end

local TRICKS: { [string]: Trick } = {
	-- Tres vueltas en el dedo.
	revolver = {
		Time = 1.7,
		Run = function(m, t, cue)
			if cue(1, 0.2) then
				Audio.play("Carraca", m.Weapon.Handle.Position, 0.3, 1.5)
			elseif cue(2, 0.8) then
				Audio.play("Cambio", m.Weapon.Handle.Position, 0.8)
			end
			return pose({
				Weight = hump(t, 0.18, 0.84),
				Loose = around(Vector3.new(0, 0.1, -0.45), A(smooth((t - 0.16) / 0.62) * TAU * 3, 0, 0)),
			})
		end,
	},
	-- Al aire y a la mano.
	pistola = {
		Time = 1.5,
		Run = function(m, t, cue)
			if cue(1, 0.3) then
				Audio.play("Salto", m.Weapon.Handle.Position, 0.7, 1.3)
			elseif cue(2, 0.76) then
				Audio.play("Cambio", m.Weapon.Handle.Position, 1)
			end
			return pose({
				Weight = hump(t, 0.2, 0.86),
				At = Vector3.new(0, 0.1, 0) * hump(t, 0.2, 0.86),
				Loose = toss(m, (t - 0.28) / 0.48, 2.6, -2, Vector3.new(0, 0.2, -0.6)),
			})
		end,
	},
	-- Boca arriba, y sale lo que quedaba de humo.
	trabuco = {
		Time = 2.4,
		Run = function(m, t, cue)
			for index = 1, 4 do
				if cue(index, 0.22 + index * 0.12) then
					Fx.emit("Smoke", muzzle(m), 2, nil, 0.7)
					if index == 1 then
						Audio.play("Vapor", muzzle(m), 0.25, 1.3)
					end
				end
			end
			local up = hump(t, 0.22, 0.78)
			return pose({ At = Vector3.new(0.05, 0.16, 0.05) * up, Turn = A(0.75 * up, 0, 0) })
		end,
	},
	-- La mira de lado y le da un golpecito al cargador.
	r15 = {
		Time = 2.2,
		Run = function(m, t, cue)
			if cue(1, 0.36) or cue(2, 0.6) then
				Audio.play("Cambio", m.Weapon.Handle.Position, 0.7, 1.1)
			end
			local up = hump(t, 0.2, 0.8)
			return pose({ At = Vector3.new(-0.04, 0.14, -0.06) * up, Turn = A(0.12 * up, 0, 0.75 * up) })
		end,
	},
	-- Mira a un lado y a otro, y protesta.
	metralleta = {
		Time = 2.4,
		Run = function(m, t, cue)
			if cue(1, 0.34) then
				if m.Skin == "metralleta_pato" then
					Audio.play("Pato", m.Weapon.Handle.Position, 0.5)
				else
					Audio.play("Gaviotas", m.Weapon.Handle.Position, 0.4, 1.25)
				end
			end
			local up = hump(t, 0.15, 0.85)
			m.Flap = hump(math.clamp((t - 0.3) / 0.4, 0, 1), 0.2, 0.7)
			return pose({ At = Vector3.new(0, 0.1, 0) * up, Turn = A(0.1 * up, math.sin(t * TAU) * 0.5 * up, 0) })
		end,
	},
	-- Se sacude la sal. La langosta chasquea las pinzas.
	ak47 = {
		Time = 1.8,
		Run = function(m, t, cue)
			local lobster = m.Skin == "ak47_langosta"
			local up = hump(t, 0.2, 0.8)
			for index = 1, 3 do
				if cue(index, 0.14 + index * 0.16) then
					if lobster then
						Audio.play("Tac", m.Weapon.Handle.Position, 0.35, 1.5)
					else
						Audio.play("Tablas", m.Weapon.Handle.Position, 0.12, 1.8)
						Fx.bits(m.Weapon.Handle.Position + m.Weapon.Handle.CFrame.LookVector * 1.6, 3, {
							Colors = { rgb(211, 197, 163), rgb(110, 124, 146) },
							Speed = 5,
							Up = 6,
							Size = 0.16,
							Life = 0.6,
						})
					end
				end
			end
			m.Flap = up
			return pose({
				At = Vector3.new(0, 0.08, 0) * up,
				Turn = A(0, 0, math.sin(t * TAU * 5) * (if lobster then 0.05 else 0.17) * up),
			})
		end,
	},
	-- Se lo lleva al ojo y repasa el horizonte.
	rifle = {
		Time = 3,
		Run = function(m, t, cue)
			if cue(1, 0.14) or cue(2, 0.84) then
				Audio.play("Carraca", m.Weapon.Handle.Position, 0.18, 1.8)
			end
			local up = hump(t, 0.2, 0.82)
			m.Flap = up
			return pose({
				At = Vector3.new(-0.18, 0.46, -0.16) * up,
				Pose = A(0.03, math.sin((t - 0.2) / 0.62 * TAU) * 0.42, 0),
				Blend = up,
			})
		end,
	},
	-- Coge aire y resopla por el espiráculo.
	arponera = {
		Time = 2.2,
		Run = function(m, t, cue)
			for index = 1, 4 do
				if cue(index, 0.36 + index * 0.05) then
					local hole = spot(m, "Soplo")
					if hole then
						Fx.emit("Foam", hole + UP * index * 0.25, 1, nil, 0.5)
						if index == 1 then
							Audio.play("Vapor", hole, 0.35, 1.15)
						end
					end
				end
			end
			local up = hump(t, 0.34, 0.7)
			m.Flap = hump(math.clamp((t - 0.3) / 0.6, 0, 1), 0.2, 0.6)
			return pose({ At = Vector3.new(0, 0.12, 0) * up, Turn = A(0.2 * up, 0, 0) })
		end,
	},
	-- Dos encogidas de hombros para acomodarla.
	ancla = {
		Time = 1.6,
		Run = function(m, t, cue)
			if cue(1, 0.42) or cue(2, 0.86) then
				Audio.play("Laton", m.Weapon.Handle.Position, 0.16, 0.7)
				Fx.emit("Dust", m.Weapon.Handle.Position, 2, nil, 0.5)
			end
			local hop = math.abs(math.sin(t * TAU))
			return pose({ At = Vector3.new(0, 0.13 * hop, 0), Turn = A(0.12 * hop, 0, 0.06 * math.sin(t * TAU)) })
		end,
	},
	sable = { Time = 1.5, Run = flourish },
	-- Da una vuelta en el aire y cae en la mano.
	hacha = {
		Time = 1.7,
		Run = function(m, t, cue)
			if cue(1, 0.26) then
				Audio.play("AnclaGiro", m.Weapon.Handle.Position, 0.3, 1.8)
			elseif cue(2, 0.78) then
				Audio.play("Tablas", m.Weapon.Handle.Position, 0.3, 1.2)
			end
			local dip = math.sin(math.clamp(t / 0.26, 0, 1) * math.pi) * -0.12
				+ math.sin(math.clamp((t - 0.78) / 0.22, 0, 1) * math.pi) * -0.12
			m.Flap = hump(t, 0.2, 0.8)
			return pose({
				At = Vector3.new(0, dip, -0.06),
				Loose = toss(m, (t - 0.26) / 0.52, 3.4, -1, Vector3.new(0, 0, -1.2)),
			})
		end,
	},
	-- Se suelta de la mano, flota y salta la chispa entre sus aisladores.
	espada = {
		Time = 2.8,
		Run = function(m, t, cue)
			local up = hump(t, 0.24, 0.8)
			for index = 1, 6 do
				if cue(index, 0.2 + index * 0.09) then
					local one, two = spot(m, "Polo1"), spot(m, "Polo2")
					if one and two then
						Fx.bolt(one, two, LILAC, 0.12, 0.14)
					end
					if index % 3 == 1 then
						Audio.play("Chispazo", m.Weapon.Handle.Position, 0.18, 1.7)
					end
				end
			end
			local lift = m.Weapon.Handle.CFrame:VectorToObjectSpace(UP) * 0.8 * up
			return pose({
				At = Vector3.new(0, 0.12, -0.04) * up,
				Loose = CFrame.new(lift) * A(0, 0, smooth((t - 0.1) / 0.8) * TAU),
			})
		end,
	},
	espadafuego = {
		Time = 1.5,
		Run = function(m, t, cue)
			if cue(3, 0.3) or cue(4, 0.55) then
				Fx.emit("Fire", muzzle(m), 3, nil, 0.8)
			end
			return flourish(m, t, cue)
		end,
	},
}
local FIRST, AGAIN = 5, 9 -- segundos de calma hasta la primera gracia, y entre una y otra

local STILL: Pose = pose({})

function WeaponMotion.new(id: string, skin: string?, weapon: Weapon, now: number): Motion
	return {
		Id = id,
		Skin = skin,
		Weapon = weapon,
		Swings = {},
		Drum = 0,
		Wheel = 0,
		Flap = 0,
		Rest = now,
		TrickAt = now + FIRST,
		Trick = false,
		Cue = 0,
	}
end

function WeaponMotion.step(m: Motion, f: Frame): Pose
	local now = f.Now
	local result = STILL
	local along = 0
	local trick = TRICKS[m.Id]
	if not f.Quiet or not trick then
		m.Rest = now
		m.Trick = false
		m.TrickAt = now + FIRST + math.random() * 3
	elseif not m.Trick and now >= m.TrickAt and f.Near then
		m.Trick = true
		m.TrickAt = now
		m.Cue = 0
	end
	local flapped = false
	if m.Trick and trick then
		along = (now - m.TrickAt) / trick.Time
		if along >= 1 then
			m.Trick = false
			m.TrickAt = now + AGAIN + math.random() * 5
			along = 0
		else
			flapped = true
			m.Flap = 0
			-- Los momentos pasan en orden, y cada uno una vez.
			result = trick.Run(m, along, function(index, at)
				if m.Cue < index and along >= at then
					m.Cue = index
					return true
				end
				return false
			end, now)
		end
	end
	if not flapped then
		m.Flap *= math.exp(-8 * f.Dt)
	end
	if not f.Near then
		return result
	end

	-- El tambor avanza un sexto por tiro y, al recargar, da vueltas.
	local goal = f.Shots * TAU / 6
	if f.Load then
		m.Drum += f.Dt * 16
	else
		local left = (goal - m.Drum) % TAU
		m.Drum += left * (1 - math.exp(-22 * f.Dt))
	end
	m.Wheel -= f.Speed * f.Dt * 2.2
	if next(m.Weapon.Bones) then
		place({ M = m, F = f, T = now, Jolt = math.exp(-math.max(f.Shot, 0) * 13), Trick = along })
	end

	-- Respira.
	local calm = 1 - f.Ready
	if calm > 0.02 then
		local breath = A(math.sin(now * 1.5) * 0.045 * calm, 0, math.sin(now * 1.1 + 1) * 0.06 * calm)
		return {
			At = result.At + Vector3.new(0, math.sin(now * 1.5) * 0.012 * calm, 0),
			Turn = breath * result.Turn,
			Loose = result.Loose,
			Weight = result.Weight,
			Pose = result.Pose,
			Blend = result.Blend,
		}
	end
	return result
end

return WeaponMotion
