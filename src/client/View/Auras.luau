--!strict
-- Las auras: de qué piezas se compone cada una y cómo se mueve. Quién la lleva puesta y cuándo se ve lo decide View/AuraView; en
-- las fichas de la tienda y de la taquilla la enseña Ui/CosmeticIcon.
--
-- Reglas de la casa: que no tapen a quien la lleva (casi todo va de rodillas para abajo, o detrás), pocas piezas y, para que no
-- pese en un móvil, todas se mueven de una vez. Lo que más llama la atención (el abrazo, la ola de monedas...) solo pasa cuando su
-- dueño lleva un rato quieto: peleando, no estorban.
--
-- Las piezas salen de blender/taller/auras.py (assets/Auras). Miden lo que diga aquí su escala.
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local A, UP, TAU = CFrame.Angles, Vector3.yAxis, math.pi * 2
local sin, cos = math.sin, math.cos
local PARKED = CFrame.new(0, 6000, 0) -- donde se guarda lo que no se ve

-- Lo que sabe un aura de quien la lleva.
export type Stage = {
	Feet: Vector3, -- el suelo, entre los pies
	Turn: CFrame, -- hacia dónde mira el cuerpo
	Shoulder: Vector3, -- el hombro izquierdo
	Drag: Vector3, -- lo que se queda atrás al correr
	Pace: number, -- de 0 (quieto) a 1 (corriendo)
	Rest: number, -- segundos que lleva quieto
	Age: number, -- segundos desde que salió
	Now: number,
	Dt: number,
}
export type Aura = {
	Id: string,
	Folder: Instance,
	Parts: { BasePart },
	Frames: { CFrame }, -- dónde va cada una
	Lively: { any }, -- estelas, luces y partículas: se apagan si no se ve
	Step: (Stage) -> (),
}
type Template = { Parts: { BasePart }, Rests: { CFrame }, Bones: { string }, Pivots: { [string]: CFrame } }
type Piece = { From: number, Source: Template }
type Draft = {
	Folder: Instance,
	Parts: { BasePart },
	Frames: { CFrame },
	Lively: { any },
	World: boolean,
	Scale: number,
}

local Auras = {}
Auras.PARKED = PARKED

-- Piezas --------------------------------------------------------------------------------------------

local templates: { [string]: Template } = {}

local function template(name: string, scale: number): Template?
	local key = `{name} {scale}`
	if templates[key] then
		return templates[key]
	end
	local source = Make.asset("Auras", name)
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

-- Una copia de una pieza del taller. Sin su modelo no hay nada que mover.
local function piece(draft: Draft, name: string, scale: number): Piece
	local source = template(name, scale) or { Parts = {}, Rests = {}, Bones = {}, Pivots = {} }
	local made: Piece = { From = #draft.Parts, Source = source }
	for _, part in source.Parts do
		addPart(draft, part:Clone())
	end
	return made
end

-- La pone en su sitio. `turns` = cuánto se mueve cada hueso (ver around).
local function put(draft: Draft, what: Piece, at: CFrame, turns: { [string]: CFrame }?)
	local source = what.Source
	for index, rest in source.Rests do
		local turn = turns and turns[source.Bones[index]]
		draft.Frames[what.From + index] = if turn then at * turn * rest else at * rest
	end
end

-- Un giro alrededor de un hueso.
local function around(what: Piece, bone: string, turn: CFrame): CFrame
	local pivot = what.Source.Pivots[bone] or CFrame.identity
	return pivot * turn * pivot:Inverse()
end

-- Un punto que se mueve con el aura y de donde cuelgan estelas, haces y partículas.
local function anchor(draft: Draft, size: Vector3): (Part, number)
	local part = Make.part(nil, size, PARKED, rgb(255, 255, 255), { Transparency = 1 })
	return part, addPart(draft, part)
end

local function lively(draft: Draft, item: any)
	table.insert(draft.Lively, item)
end

-- Espuma o chispas en un punto del aura.
local function burst(draft: Draft, s: Stage, kind: string, at: Vector3, count: number, color: Color3?)
	if draft.World then
		Fx.emit(kind, s.Feet + (at - s.Feet) * draft.Scale, count, color, 0.5)
	end
end

-- Al salir se abren desde dentro, pasándose un poco de largo.
local function opening(age: number, delay: number?): number
	local t = math.clamp((age - (delay or 0)) / 0.8, 0, 1) - 1
	return 1 + 2.4 * t ^ 3 + 1.4 * t ^ 2
end

-- De 0 a 1 y otra vez a 0, suave, mientras dura un gesto; 0 el resto del tiempo. Cada `every` segundos de estar quieto.
local function gesture(rest: number, every: number, lasts: number): (number, number)
	local since = rest - 3.5
	if since < 0 then
		return 0, 0
	end
	local at = since % every
	return if at < lasts then sin(at / lasts * math.pi) else 0, since // every
end

local function fade(from: number): NumberSequence
	return NumberSequence.new(from, 1)
end

local build: { [string]: (Draft) -> (Stage) -> () } = {}

-- Paper Fleet ---------------------------------------------------------------------------------------

-- Tres barquitos de papel dan la vuelta a los pies dejando estela. De vez en cuando, uno salta una ola.
function build.barquitos(draft: Draft)
	local boats: { { Piece: Piece, Wake: number } } = {}
	for index = 1, 3 do
		local boat = piece(draft, "barquito", 0.62)
		local holder, wake = anchor(draft, Vector3.one * 0.1)
		if draft.World then
			local trail = Instance.new("Trail")
			trail.Attachment0 = Make.attachment(holder, CFrame.new(-0.16, 0, 0))
			trail.Attachment1 = Make.attachment(holder, CFrame.new(0.16, 0, 0))
			trail.Color = ColorSequence.new(rgb(222, 236, 238))
			trail.Transparency = fade(0.35)
			trail.WidthScale = NumberSequence.new(1, 2.4)
			trail.Lifetime = 0.8
			trail.MaxLength = 2.2
			trail.LightInfluence = 0.6
			trail.FaceCamera = false
			trail.Parent = holder
			lively(draft, trail)
		end
		boats[index] = { Piece = boat, Wake = wake }
	end
	local way = 0
	local landed = -1
	return function(s: Stage)
		way += s.Dt * (0.75 + s.Pace * 1.1)
		local jump, turn = gesture(s.Rest, 6, 0.9)
		for index, boat in boats do
			local open = opening(s.Age, index * 0.12)
			local angle = way + index * TAU / 3 + 0.22 * sin(s.Now * 0.6 + index * 2)
			local wave = s.Now * 2.1 + index * 2.1
			local up = if turn % 3 + 1 == index then jump else 0
			local reach = (2.3 + s.Pace * 0.3) * open
			local at = s.Feet
				+ s.Drag * 0.7
				+ Vector3.new(cos(angle) * reach, 0.42 * open + 0.11 * sin(wave) + up * 1.1, sin(angle) * reach)
			local ahead = Vector3.new(-sin(angle), 0, cos(angle))
			local lean = A(0.12 * cos(wave) + up * 0.4 * sin(s.Now * 5), 0, 0.17 * sin(wave + 0.8))
			put(draft, boat.Piece, CFrame.lookAlong(at, ahead) * lean)
			draft.Frames[boat.Wake] = CFrame.lookAlong(at - ahead * 0.4 - UP * 0.06, ahead)
			if up > 0.3 then
				landed = index
			elseif up == 0 and landed == index then
				landed = -1
				burst(draft, s, "Foam", at, 2)
			end
		end
	end
end

-- Moth Club -----------------------------------------------------------------------------------------

-- Cinco polillas que revolotean sin orden. Si te quedas quieto, una se te posa en el hombro.
function build.polillas(draft: Draft)
	local moths: { Piece } = {}
	for index = 1, 5 do
		moths[index] = piece(draft, "polilla", 0.78)
	end
	local clock = 0
	local perched = 0
	return function(s: Stage)
		clock += s.Dt * (1 + s.Pace * 0.8)
		local _, turn = gesture(s.Rest, 9, 4)
		local since = s.Rest - 3.5
		local sitting = since > 0 and since % 9 < 5
		perched += ((if sitting then 1 else 0) - perched) * (1 - math.exp(-4 * s.Dt))
		for index, moth in moths do
			local open = opening(s.Age, index * 0.1)
			local function where(t: number): Vector3
				local a = t * (0.85 + 0.11 * index) * (if index % 2 == 0 then -1 else 1) + index * 1.9
				local reach = (2.05 + 0.4 * sin(a * 2.3 + index)) * open
				return s.Feet
					+ s.Drag * (0.6 + index * 0.12)
					+ Vector3.new(
						cos(a) * reach + 0.1 * sin(t * 7 + index * 3),
						2.6 + 1.25 * sin(a * 0.8 + index * 2.4) + 0.12 * sin(t * 9 + index),
						sin(a) * reach + 0.1 * cos(t * 6 + index * 2)
					)
			end
			local at = where(clock)
			local ahead = where(clock + 0.06) - at
			local frame = CFrame.lookAlong(at, if ahead.Magnitude > 0.001 then ahead else Vector3.zAxis) * A(0.35, 0, 0)
			local flap = 0.2 + 1.05 * math.abs(sin(clock * 13 + index * 1.3))
			if turn % 5 + 1 == index and perched > 0.01 then
				local seat = CFrame.new(s.Shoulder + UP * 0.5) * s.Turn * A(0.2, 0.7, 0)
				frame = frame:Lerp(seat, perched)
				flap += (0.5 + 0.4 * sin(s.Now * 2.4) - flap) * perched
			end
			put(draft, moth, frame, {
				AlaI = around(moth, "AlaI", A(0, 0, -flap)),
				AlaD = around(moth, "AlaD", A(0, 0, flap)),
			})
		end
	end
end

-- Davy's Chain --------------------------------------------------------------------------------------

-- Una cadena que da vueltas a la cintura, y su ancla colgando, que se columpia al correr.
function build.cadena(draft: Draft)
	local chain, hook = piece(draft, "cadena", 1), piece(draft, "ancora", 1.15)
	local spin = 0
	local swing, push = Vector3.zero, Vector3.zero
	return function(s: Stage)
		local open = opening(s.Age)
		spin += s.Dt * (0.55 + s.Pace * 0.9)
		local ring = CFrame.new(s.Feet + s.Drag * 0.45 + UP * (1.7 + 0.1 * sin(s.Now * 1.3)))
			* A(0.13 * sin(s.Now * 0.9) + s.Drag.Z * 0.12, 0, 0.13 * cos(s.Now * 0.7) - s.Drag.X * 0.12)
		put(draft, chain, ring * A(0, -spin, 0) * CFrame.new(0, (open - 1) * 1.6, 0))
		-- El ancla cuelga de un eslabón, y le cuesta seguirlo
		local link = ring * CFrame.new(cos(spin) * 2.1, (open - 1) * 1.6 - 0.12, sin(spin) * 2.1)
		push += ((s.Drag * 0.55 - swing) * 38 - push * 3.2) * s.Dt
		swing += push * s.Dt
		local hang = (Vector3.new(swing.X, -1, swing.Z) + ring.UpVector * -0.001).Unit
		local side = Vector3.new(-sin(spin), 0, cos(spin))
		put(draft, hook, CFrame.fromMatrix(link.Position + hang * 0.85, side:Cross(-hang).Unit, -hang))
	end
end

-- Night Watch ---------------------------------------------------------------------------------------

-- Un farito flota detrás del hombro y barre el suelo con sus dos haces.
function build.farolillo(draft: Draft)
	local lamp = piece(draft, "farolillo", 0.74)
	local AMBER = rgb(255, 172, 80)
	local eye, eyeAt = anchor(draft, Vector3.one * 0.2)
	local pools: { number } = {}
	if draft.World then
		local origin = Make.attachment(eye, CFrame.identity)
		for _, side in { -1, 1 } do
			local beam = Instance.new("Beam")
			beam.Attachment0 = origin
			beam.Attachment1 = Make.attachment(eye, CFrame.new(0, -3.9, side * 5.4))
			beam.Width0, beam.Width1 = 0.28, 1.9
			beam.FaceCamera = true
			beam.Segments = 1
			beam.Color = ColorSequence.new(AMBER)
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.45),
				NumberSequenceKeypoint.new(0.35, 0.72),
				NumberSequenceKeypoint.new(1, 1),
			})
			beam.LightEmission, beam.LightInfluence = 0.5, 0
			beam.Parent = eye
			lively(draft, beam)
			-- La mancha de luz, donde da en el suelo. En un escaparate no hay suelo tan lejos
			if draft.Scale == 1 then
				local pool = Make.part(nil, Vector3.new(0.04, 2.1, 3.1), PARKED, rgb(120, 82, 38), {
					Shape = Enum.PartType.Cylinder,
					Material = Enum.Material.Neon,
					Transparency = 0.74,
				})
				table.insert(pools, addPart(draft, pool))
			end
		end
	end
	local sweep = 0
	local at: Vector3? = nil
	return function(s: Stage)
		local open = opening(s.Age)
		sweep += s.Dt * 1.15
		-- Va detrás del hombro, con un poco de pereza
		local goal = s.Turn * Vector3.new(-1.95, 0, 0.9) + s.Drag * 0.8 + UP * (4.4 * open + 0.14 * sin(s.Now * 1.7))
		local from = at or goal
		at = from:Lerp(goal, 1 - math.exp(-7 * s.Dt))
		local spot = s.Feet + (at :: Vector3)
		local base = CFrame.new(spot) * A(s.Drag.Z * 0.16 + 0.05 * sin(s.Now * 1.1), 0, -s.Drag.X * 0.16)
		put(draft, lamp, base, { Luz = A(0, sweep, 0) })
		draft.Frames[eyeAt] = CFrame.new(spot) * A(0, sweep, 0)
		for index, pool in pools do
			local side = if index == 1 then -1 else 1
			local reach = CFrame.new(spot) * A(0, sweep, 0) * Vector3.new(0, 0, side * 5.1)
			draft.Frames[pool] = CFrame.new(reach.X, s.Feet.Y + 0.05, reach.Z) * A(0, sweep, 0) * A(0, 0, math.pi / 2)
		end
	end
end

-- Kraken's Hug --------------------------------------------------------------------------------------

-- Cuatro tentáculos salen del suelo. Quieto, se mecen y de vez en cuando abrazan; corriendo, se zambullen y vuelven a salir por
-- turnos, como si te siguieran por debajo.
function build.tentaculos(draft: Draft)
	local INK = rgb(24, 26, 36)
	local arms: { { Piece: Piece, Ink: number, Up: number, Was: number } } = {}
	for index = 1, 4 do
		local ink = Make.part(nil, Vector3.new(0.05, 1.15, 1.15), PARKED, INK, { Shape = Enum.PartType.Cylinder })
		arms[index] = { Piece = piece(draft, "tentaculo", 0.86), Ink = addPart(draft, ink), Up = 0, Was = 0 }
	end
	return function(s: Stage)
		local hug = gesture(s.Rest, 7.5, 2.2)
		for index, arm in arms do
			local open = opening(s.Age, index * 0.14)
			local dive = 0.5 + 0.5 * sin(s.Now * 6.5 + index * TAU / 4)
			local goal = 1 - s.Pace * (1 - dive * 0.8)
			arm.Up += (goal - arm.Up) * (1 - math.exp(-11 * s.Dt))
			local angle = index * TAU / 4 + 0.6 + 0.12 * sin(s.Now * 0.5 + index)
			local out = Vector3.new(cos(angle), 0, sin(angle))
			local reach = 1.85 - hug * 0.35
			local foot = s.Feet + s.Drag * 0.5 + out * reach
			-- Mirando hacia quien lo lleva: doblarse hacia -Z es abrazar
			local base = CFrame.lookAlong(foot - UP * (1 - math.min(arm.Up * open, 1.06)) * 2.5, -out)
			local source = arm.Piece.Source
			local turns: { [string]: CFrame } = {}
			local chain = CFrame.identity
			for link = 1, 5 do
				local name = "Tramo" .. link
				local sway = 0.17 * sin(s.Now * 1.7 + index * 1.9 - link * 0.75)
				local curl = (if link < 3 then 0.16 else -0.3) - hug * (0.12 + link * 0.09) + sway + s.Pace * 0.12
				local twist = 0.12 * sin(s.Now * 1.1 + index - link * 0.5)
				local pivot = source.Pivots[name] or CFrame.identity
				chain = chain * pivot * A(curl, 0, twist) * pivot:Inverse()
				turns[name] = chain
			end
			put(draft, arm.Piece, base, turns)
			local pool = math.clamp(arm.Up * open * 1.4, 0, 1)
			draft.Frames[arm.Ink] = if pool > 0.25
				then CFrame.new(foot + UP * 0.05) * A(0, index, 0) * A(0, 0, math.pi / 2)
				else PARKED
			if arm.Up > 0.55 and arm.Was <= 0.55 then
				burst(draft, s, "Foam", foot, 1, rgb(120, 130, 146))
			end
			arm.Was = arm.Up
		end
	end
end

-- Pocket Storm --------------------------------------------------------------------------------------

-- Una borrasca a la altura de las rodillas: llueve hacia los zapatos y, cada poco, cae un rayo diminuto.
function build.tormenta(draft: Draft)
	local clouds, bolt = piece(draft, "nubes", 0.82), piece(draft, "rayo", 0.62)
	local rain, rainAt = anchor(draft, Vector3.new(4.4, 0.1, 4.4))
	if draft.World then
		local drops = Instance.new("ParticleEmitter")
		drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		drops.Color = ColorSequence.new(rgb(176, 202, 220))
		drops.Size = NumberSequence.new(0.16)
		drops.Squash = NumberSequence.new(2.6)
		drops.Transparency = NumberSequence.new(0.25, 0.7)
		drops.Orientation = Enum.ParticleOrientation.VelocityParallel
		drops.EmissionDirection = Enum.NormalId.Bottom
		drops.Lifetime = NumberRange.new(0.12, 0.17)
		drops.Speed = NumberRange.new(8, 9)
		drops.Rate = 26
		drops.LightInfluence = 0.5
		drops.LockedToPart = true
		drops.Parent = rain
		lively(draft, drops)
	end
	local spin, wait, angle, struck = 0, 2.5, 0, 0
	return function(s: Stage)
		local open = opening(s.Age)
		spin -= s.Dt * (0.4 + s.Pace * 1.4)
		local at = CFrame.new(s.Feet + s.Drag * 0.5 + UP * (1.42 * open + 0.07 * sin(s.Now * 1.2)))
			* A(0.05 * sin(s.Now * 0.8) + s.Drag.Z * 0.1, 0, 0.05 * cos(s.Now * 0.7) - s.Drag.X * 0.1)
		put(draft, clouds, at * A(0, spin, 0))
		draft.Frames[rainAt] = at * CFrame.new(0, -0.35, 0)
		wait -= s.Dt
		if wait <= 0 then
			wait, struck = 2.6 + math.random() * 3.4, 0.26
			angle = math.random() * TAU
			burst(draft, s, "Spark", s.Feet + Vector3.new(cos(angle) * 1.8, 0.1, sin(angle) * 1.8), 3)
		end
		struck -= s.Dt
		-- Parpadea dos veces, como los de verdad
		local lit = struck > 0.16 or (struck > 0 and struck < 0.09)
		put(
			draft,
			bolt,
			if lit then at * CFrame.new(cos(angle) * 1.78, -0.1, sin(angle) * 1.78) * A(0, -angle, 0) else PARKED
		)
	end
end

-- Treasure Tide -------------------------------------------------------------------------------------

-- Monedas y dos joyas que suben y bajan como una ola alrededor. Quieto, cada poco rompe: suben en remolino y vuelven a caer.
function build.tesoro(draft: Draft)
	local list: { Piece } = {}
	for index = 1, 11 do
		list[index] = piece(draft, if index == 4 then "rubi" elseif index == 9 then "esmeralda" else "moneda", 1.1)
	end
	local way, glint = 0, 0.6
	return function(s: Stage)
		way += s.Dt * (0.8 + s.Pace * 1.5)
		glint -= s.Dt
		local shining = if glint <= 0 then math.random(#list) else 0
		if shining > 0 then
			glint = 0.7 + math.random() * 0.8
		end
		local breaking = gesture(s.Rest, 9, 2.6)
		for index, coin in list do
			local open = opening(s.Age, index * 0.05)
			local angle = way + index / #list * TAU + breaking * 1.6
			local wave = angle * 2 - s.Now * 1.7
			local lift = breaking ^ 1.5 * (2.2 + 1.7 * sin(index * 2.3) ^ 2)
			local reach = (2.3 - breaking * 0.55 + 0.08 * sin(index * 5)) * open
			local at = s.Feet
				+ s.Drag * (0.5 + 0.3 * sin(index * 3) ^ 2)
				+ Vector3.new(cos(angle) * reach, (1.15 + 0.62 * sin(wave) + lift) * open, sin(angle) * reach)
			put(draft, coin, CFrame.new(at) * A(0, -angle + s.Now * 2.6 + index, 0) * A(0.35 * cos(wave), 0, 0.25))
			if index == shining then
				burst(draft, s, "Spark", at, 1, rgb(255, 226, 150))
			end
		end
	end
end

-- -----------------------------------------------------------------------------------------------------

-- Cada aura se dibuja al tamaño de una persona; aquí se agranda, desde los pies, para un maniquí mayor.
local function enlarge(draft: Draft, step: (Stage) -> ()): (Stage) -> ()
	local scale, frames = draft.Scale, draft.Frames
	for _, part in draft.Parts do
		part.Size *= scale
		for _, item in part:GetDescendants() do
			if item:IsA("Attachment") then
				item.Position *= scale
			elseif item:IsA("Beam") then
				item.Width0 *= scale
				item.Width1 *= scale
			end
		end
	end
	return function(s)
		step(s)
		for index, frame in frames do
			frames[index] = CFrame.new(s.Feet + (frame.Position - s.Feet) * scale) * frame.Rotation
		end
	end
end

-- `world` = false: para una ficha, donde no se dibujan ni estelas ni partículas. `scale`, si no es para una persona.
function Auras.create(id: string, folder: Instance, world: boolean, scale: number?): Aura?
	local make = build[id]
	if not make then
		return nil
	end
	local draft: Draft = { Folder = folder, Parts = {}, Frames = {}, Lively = {}, World = world, Scale = scale or 1 }
	local step = make(draft)
	if draft.Scale ~= 1 then
		step = enlarge(draft, step)
	end
	return {
		Id = id,
		Folder = folder,
		Parts = draft.Parts,
		Frames = draft.Frames,
		Lively = draft.Lively,
		Step = step,
	}
end

return Auras
