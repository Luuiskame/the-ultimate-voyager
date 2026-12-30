--!strict
-- Las herramientas de las auras: sacar piezas del taller, moverlas por sus huesos, poner luz en el suelo y llevar el compás.
local Fx = require(script.Parent.Parent.Fx)
local Glow = require(script.Parent.Parent.Glow)
local Make = require(script.Parent.Parent.Make)

-- Lo que sabe un aura de quien la lleva.
export type Stage = {
	Feet: Vector3, -- entre los pies, también en el aire
	Floor: CFrame, -- el suelo que tiene debajo, con su cuesta
	Turn: CFrame, -- hacia dónde mira el cuerpo
	Shoulder: Vector3, -- el hombro izquierdo
	Drag: Vector3, -- lo que se queda atrás al correr
	Pace: number, -- de 0 (quieto) a 1 (corriendo)
	Rest: number, -- segundos que lleva quieto
	Grand: number, -- de 0 a 1, cuánto puede levantarse lo alto: peleando se agacha y, en la propia, también al moverse
	Fight: number, -- de 0 a 1, cuánto está peleando
	Own: boolean, -- ¿es la de quien mira?
	Fine: boolean, -- ¿se la ve de cerca? Los haces finos, solo entonces
	Aboard: boolean, -- ¿va en el barco? Lo que se deja en el suelo se quedaría atrás
	Eye: Vector3, -- la cámara de quien mira
	Struck: number, -- segundos desde que atacó por última vez
	Landed: number, -- desde que cayó al suelo
	Dashed: number, -- desde que hizo un dash
	Age: number, -- desde que salió
	First: boolean, -- es la primera vez que sale: para las fanfarrias
	Now: number,
	Dt: number,
}
export type Template = { Parts: { BasePart }, Rests: { CFrame }, Bones: { string }, Pivots: { [string]: CFrame } }
export type Piece = { From: number, Source: Template, Count: number, Size: number }
export type Draft = {
	Folder: Instance,
	Parts: { BasePart },
	Frames: { CFrame }, -- dónde va cada pieza
	Lively: { any }, -- estelas y haces: se apagan si no se ve
	Fine: { any }, -- luces y partículas: solo se encienden de cerca
	World: boolean, -- false en una ficha, donde no se dibujan ni haces ni partículas
	Scale: number,
}
export type Step = (Stage) -> ()

local A, TAU = CFrame.Angles, math.pi * 2
local PARKED = CFrame.new(0, 6000, 0) -- donde se guarda lo que no se ve

local Kit = {}
Kit.PARKED = PARKED

function Kit.stage(): Stage
	return {
		Feet = Vector3.zero,
		Floor = CFrame.identity,
		Turn = CFrame.identity,
		Shoulder = Vector3.new(-1, 3.5, 0),
		Drag = Vector3.zero,
		Pace = 0,
		Rest = 0,
		Grand = 1,
		Fight = 0,
		Own = false,
		Fine = false,
		Aboard = false,
		Eye = Vector3.new(0, 5, -12),
		Struck = 99,
		Landed = 99,
		Dashed = 99,
		Age = 0,
		First = false,
		Now = 0,
		Dt = 0,
	}
end

-- Piezas --------------------------------------------------------------------------------------------

local templates: { [string]: Template } = {}

local function template(name: string, scale: number, group: string?): Template?
	local key = `{name} {scale}`
	if templates[key] then
		return templates[key]
	end
	local source = Make.asset(group or "Auras", name)
	if not source then
		return nil
	end
	local model = source:Clone()
	model:ScaleTo(scale)
	local grip = model.PrimaryPart :: BasePart
	local made: Template = { Parts = {}, Rests = {}, Bones = {}, Pivots = {} }
	for _, item in model:GetDescendants() do
		if item:IsA("Attachment") and string.sub(item.Name, 1, 6) == "Hueso_" then
			made.Pivots[string.sub(item.Name, 7)] = item.CFrame
		elseif item:IsA("BasePart") and item ~= grip then
			item.Anchored = true
			item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = false, false, false, false
			table.insert(made.Parts, item)
			table.insert(made.Rests, grip.CFrame:Inverse() * item.CFrame)
			table.insert(made.Bones, tostring(item:GetAttribute("Hueso")))
		end
	end
	templates[key] = made
	return made
end

local function addPart(draft: Draft, part: BasePart): number
	part.CFrame = PARKED
	part.Parent = draft.Folder
	table.insert(draft.Parts, part)
	table.insert(draft.Frames, PARKED)
	return #draft.Parts
end

-- Una copia de una pieza del taller. Sin su modelo no hay nada que mover. `group`: su carpeta en assets, si no es Auras.
function Kit.piece(draft: Draft, name: string, scale: number, group: string?): Piece
	local source = template(name, scale, group) or { Parts = {}, Rests = {}, Bones = {}, Pivots = {} }
	local made: Piece = { From = #draft.Parts, Source = source, Count = #source.Parts, Size = 1 }
	for _, part in source.Parts do
		addPart(draft, part:Clone())
	end
	return made
end

-- La pone en su sitio. `turns` = cuánto se mueve cada hueso (ver around y bend).
function Kit.put(draft: Draft, what: Piece, at: CFrame, turns: { [string]: CFrame }?)
	local source, size = what.Source, what.Size
	for index, rest in source.Rests do
		local turn = turns and turns[source.Bones[index]]
		local place = if turn then turn * rest else rest
		if size ~= 1 then
			place = CFrame.new(place.Position * size) * place.Rotation
		end
		draft.Frames[what.From + index] = at * place
	end
end

-- La agranda o la encoge desde su origen. Tocar el tamaño cuesta: solo cuando se nota.
function Kit.size(draft: Draft, what: Piece, size: number)
	if math.abs(size - what.Size) < 0.02 then
		return
	end
	what.Size = size
	for index, part in what.Source.Parts do
		draft.Parts[what.From + index].Size = part.Size * size * draft.Scale
	end
end

function Kit.hide(draft: Draft, what: Piece)
	for index = 1, what.Count do
		draft.Frames[what.From + index] = PARKED
	end
end

-- Un giro alrededor de un hueso.
function Kit.around(what: Piece, bone: string, turn: CFrame): CFrame
	local pivot = what.Source.Pivots[bone] or CFrame.identity
	return pivot * turn * pivot:Inverse()
end

local LINKS: { string } = {}
for index = 1, 8 do
	LINKS[index] = "Tramo" .. index
end

-- Dobla un tentáculo tramo a tramo. `how` dice cuánto: hacia atrás (X) y hacia la izquierda (Z).
function Kit.bend(what: Piece, count: number, into: { [string]: CFrame }, how: (link: number) -> (number, number))
	local chain = CFrame.identity
	for link = 1, count do
		local pivot = what.Source.Pivots[LINKS[link]] or CFrame.identity
		local back, left = how(link)
		chain = chain * pivot * A(back, 0, left) * pivot:Inverse()
		into[LINKS[link]] = chain
	end
end

-- Cambia de color una pieza de luz.
function Kit.paint(part: BasePart, color: Color3)
	if part:IsA("PartOperation") and not part.UsePartColor then
		part.UsePartColor = true
	end
	part.Color = color
end

-- Lo transparente que está la luz de una pieza (su Neon). Solo la toca si se nota: cambiarla cuesta.
function Kit.clear(draft: Draft, what: Piece, amount: number)
	for index = what.From + 1, what.From + what.Count do
		local part = draft.Parts[index]
		if part.Material == Enum.Material.Neon and math.abs(part.Transparency - amount) > 0.015 then
			part.Transparency = amount
		end
	end
end

-- Luz -----------------------------------------------------------------------------------------------

-- Un punto que se mueve con el aura y de donde cuelgan estelas, haces y partículas.
function Kit.anchor(draft: Draft, size: Vector3?): (Part, number)
	local part = Make.part(nil, size or Vector3.one * 0.1, PARKED, Color3.new(1, 1, 1), { Transparency = 1 })
	return part, addPart(draft, part)
end

function Kit.lively(draft: Draft, item: any): any
	table.insert(draft.Lively, item)
	return item
end

function Kit.fine(draft: Draft, item: any): any
	table.insert(draft.Fine, item)
	return item
end

function Kit.light(draft: Draft, parent: Instance, color: Color3, range: number, brightness: number): PointLight
	return Kit.fine(draft, Make.light(parent, color, range, brightness))
end

function Kit.grow(draft: Draft, what: Beam, size: number)
	Glow.grow(what, size * draft.Scale)
end

export type Grains = {
	Texture: string,
	Color: Color3,
	Size: NumberSequence,
	Clear: NumberSequence,
	Life: NumberRange,
	Speed: NumberRange,
	Rate: number,
	Way: Enum.NormalId?,
	Spread: number?,
	Push: Vector3?,
	Locked: boolean?,
	Glow: number?,
	Lying: Enum.ParticleOrientation?,
	Squash: NumberSequence?,
	Spin: number?,
	Ring: number?, -- salen de una corona, no de toda la caja: por dónde empieza (0 = el centro, 1 = el borde)
	Ahead: number?, -- studs que se acercan a quien mira; en negativo, se alejan: así quedan detrás del cuerpo
	Brake: number?, -- cuánto se frenan por el camino
	Grows: boolean?, -- crecen con el maniquí
}

-- Partículas que salen de una pieza (de toda su caja).
function Kit.grains(draft: Draft, parent: BasePart, how: Grains): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Texture = how.Texture
	made.Color = ColorSequence.new(how.Color)
	made.Size, made.Transparency = how.Size, how.Clear
	made.Lifetime, made.Speed, made.Rate = how.Life, how.Speed, how.Rate
	made.EmissionDirection = how.Way or Enum.NormalId.Top
	made.SpreadAngle = Vector2.new(how.Spread or 0, how.Spread or 0)
	made.Acceleration = how.Push or Vector3.zero
	made.LockedToPart = how.Locked == true
	made.LightEmission, made.LightInfluence = how.Glow or 1, 0
	made.Orientation = how.Lying or Enum.ParticleOrientation.FacingCamera
	if how.Squash then
		made.Squash = how.Squash
	end
	if how.Ring then
		made.Shape, made.ShapeStyle = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeStyle.Volume
		made.ShapePartial = how.Ring
	end
	if how.Spin then
		made.Rotation = NumberRange.new(0, 360)
		made.RotSpeed = NumberRange.new(-how.Spin, how.Spin)
	end
	made.ZOffset, made.Drag = (how.Ahead or 0) * draft.Scale, how.Brake or 0
	if how.Grows and draft.Scale ~= 1 then
		local keys = {}
		for _, key in how.Size.Keypoints do
			table.insert(
				keys,
				NumberSequenceKeypoint.new(key.Time, key.Value * draft.Scale, key.Envelope * draft.Scale)
			)
		end
		made.Size = NumberSequence.new(keys)
		made.Speed = NumberRange.new(how.Speed.Min * draft.Scale, how.Speed.Max * draft.Scale)
		made.Acceleration *= draft.Scale
	end
	made.Parent = parent
	return Kit.fine(draft, made)
end

-- Una estela entre dos puntos de una pieza.
function Kit.trail(
	draft: Draft,
	parent: BasePart,
	half: Vector3,
	color: ColorSequence,
	clear: number,
	life: number
): Trail
	local made = Instance.new("Trail")
	made.Attachment0 = Make.attachment(parent, CFrame.new(-half))
	made.Attachment1 = Make.attachment(parent, CFrame.new(half))
	made.Color = color
	made.Transparency = NumberSequence.new(clear, 1)
	made.Lifetime = life
	made.LightInfluence = 0
	made.Parent = parent
	return Kit.lively(draft, made)
end

-- Lo que pasa una vez: espuma, chispas, un rayo... `at` es donde estaría en una persona; en un maniquí mayor, más lejos.
local function real(draft: Draft, s: Stage, at: Vector3): Vector3
	return s.Feet + (at - s.Feet) * draft.Scale
end

function Kit.burst(draft: Draft, s: Stage, kind: string, at: Vector3, count: number, color: Color3?, scale: number?)
	if draft.World then
		Fx.emit(kind, real(draft, s, at), count, color, scale or 0.5)
	end
end

function Kit.bolt(draft: Draft, s: Stage, from: Vector3, to: Vector3, color: Color3, time: number, width: number)
	if draft.World then
		Fx.bolt(real(draft, s, from), real(draft, s, to), color, time, width * draft.Scale)
	end
end

function Kit.ring(
	draft: Draft,
	s: Stage,
	at: Vector3,
	from: number,
	to: number,
	color: Color3,
	time: number,
	width: number
)
	if draft.World then
		Fx.ring(real(draft, s, at), from * draft.Scale, to * draft.Scale, color, time, width * draft.Scale)
	end
end

-- Huellas: cada pocos pasos se queda una marca en el suelo, que se apaga sola. Devuelve dónde acaba de caer una, si ha caído.
function Kit.marks(
	draft: Draft,
	count: number,
	texture: string,
	color: Color3,
	size: number,
	dark: boolean?
): (Stage, number, number) -> CFrame?
	local spots: { { At: number, Glow: Beam, Born: number, Where: CFrame } } = {}
	for index = 1, count do
		local holder, at = Kit.anchor(draft)
		local glow = Kit.lively(draft, Glow.disc(holder, CFrame.identity, size, texture, color, 0, dark))
		spots[index] = { At = at, Glow = glow, Born = -99, Where = PARKED }
	end
	local latest, side = 0, 1
	local last: Vector3? = nil
	return function(s, every, life)
		local dropped: CFrame? = nil
		local walking = s.Pace > 0.15 and not s.Aboard and math.abs(s.Feet.Y - s.Floor.Y) < 0.7
		if walking and (not last or (s.Feet - last).Magnitude > every) then
			last, latest, side = s.Feet, latest % count + 1, -side
			local step = s.Feet + s.Turn.RightVector * side * 0.5
			local where = Kit.ground(s, step, 0.06 + latest * 0.004) * CFrame.Angles(0, math.random() * TAU, 0)
			spots[latest].Born, spots[latest].Where = s.Now, where
			dropped = where
		end
		for _, spot in spots do
			local left = 1 - (s.Now - spot.Born) / life
			if left > 0 then
				draft.Frames[spot.At] = spot.Where
			end
			Glow.lit(spot.Glow, math.max(left, 0))
		end
		return dropped
	end
end

-- Compás --------------------------------------------------------------------------------------------

function Kit.smooth(t: number): number
	local k = math.clamp(t, 0, 1)
	return k * k * (3 - 2 * k)
end

-- Al salir se abren desde dentro, pasándose un poco de largo.
function Kit.opening(age: number, delay: number?): number
	local t = math.clamp((age - (delay or 0)) / 0.8, 0, 1) - 1
	return 1 + 2.4 * t ^ 3 + 1.4 * t ^ 2
end

-- De 0 a 1 y otra vez a 0 mientras dura un gesto; 0 el resto del tiempo. Pasa cada `every` segundos de estar quieto, y el primero,
-- a los tres y medio. Devuelve también cuántos lleva y por dónde va (de 0 a 1).
function Kit.gesture(rest: number, every: number, lasts: number): (number, number, number)
	local since = rest - 3.5
	if since < 0 then
		return 0, 0, 0
	end
	local at = since % every
	if at >= lasts then
		return 0, since // every, 0
	end
	return Kit.smooth(math.min(at, lasts - at) / math.min(lasts * 0.35, 1)), since // every, at / lasts
end

-- Se acerca a su sitio sin tirones, vaya al paso que vaya el juego.
function Kit.ease(from: number, to: number, rate: number, dt: number): number
	return from + (to - from) * (1 - math.exp(-rate * dt))
end

-- El sitio del suelo que queda debajo de un punto, un pelo por encima para que no parpadee. Las manchas de luz van ahí: al
-- saltar se quedan abajo, como una sombra.
function Kit.ground(s: Stage, at: Vector3, lift: number?): CFrame
	local here = s.Floor:PointToObjectSpace(at)
	return s.Floor * CFrame.new(here.X, lift or 0.09, here.Z)
end

-- Cuánto se ven las manchas del suelo: se apagan al alejarse de él.
function Kit.near(s: Stage): number
	return math.clamp(1.15 - (s.Feet.Y - s.Floor.Y) / 9, 0, 1)
end

-- ¿Ha pasado desde la última vez que se movió el aura?
function Kit.just(s: Stage, since: number): boolean
	return since < s.Dt
end

-- Hacia dónde queda "detrás de quien la lleva" para quien mira. Lo que se pone ahí nunca le tapa, se mire desde donde se mire.
function Kit.beyond(s: Stage): Vector3
	local way = Vector3.new(s.Feet.X - s.Eye.X, 0, s.Feet.Z - s.Eye.Z)
	return if way.Magnitude > 0.5 then way.Unit else -s.Turn.LookVector
end

function Kit.turn(angle: number): CFrame
	return A(0, angle % TAU, 0)
end

return Kit
