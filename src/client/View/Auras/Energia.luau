--!strict
-- Lo que tienen en común las auras de energía: van pegadas al cuerpo, sin modelos, solo con luz y partículas. Un cuerpo invisible
-- que se inclina al correr, y capas que cuelgan de él: el brillo de la silueta, la llama, las agujas, las motas y el velo.
--
-- Son las discretas: no sobresalen más de medio cuerpo por los lados ni mucho más de una cabeza por arriba. Todo va detrás de quien
-- la lleva, se mire desde donde se mire, menos el velo, que es muy tenue y no llega a la cara.
local Glow = require(script.Parent.Parent.Glow)
local Kit = require(script.Parent.Kit)

type Draft = Kit.Draft
type Stage = Kit.Stage
type Tap = { Emitter: ParticleEmitter, Rate: number, Now: number, Fade: number }

local UP = Vector3.yAxis
local key = NumberSequenceKeypoint.new
local MIDDLE = 2.5 -- a qué altura queda el centro del cuerpo

local Energia = {}
Energia.MIDDLE = MIDDLE

export type Body = {
	Part: Part,
	Low: Part, -- de los pies al pecho: lo que va por delante sale de aquí
	Pose: (Stage) -> CFrame, -- la coloca y devuelve dónde quedan los pies, con su inclinación
	Flow: (level: number, clear: number) -> (), -- cuántas partículas salen (1 = las de siempre) y cuánto se apagan
	Taps: { Tap },
}

-- El cuerpo: una caja del tamaño de una persona. De ella salen las partículas y cuelgan los brillos.
function Energia.body(draft: Draft): Body
	local part, at = Kit.anchor(draft, Vector3.new(2, 4, 1.1))
	local low, lowAt = Kit.anchor(draft, Vector3.new(1.8, 2, 0.8))
	local taps: { Tap } = {}
	return {
		Part = part,
		Low = low,
		Taps = taps,
		Pose = function(s)
			local lean = (UP * 6 + s.Drag * 1.5).Unit
			local axis = UP:Cross(lean)
			local tilt = if axis.Magnitude > 0.005
				then CFrame.fromAxisAngle(axis.Unit, math.asin(math.min(axis.Magnitude, 1)))
				else CFrame.identity
			local feet = CFrame.new(s.Feet) * tilt * s.Turn
			draft.Frames[at] = feet * CFrame.new(0, MIDDLE, 0)
			draft.Frames[lowAt] = feet * CFrame.new(0, 1.7, 0)
			return feet
		end,
		Flow = function(level, clear)
			for _, tap in taps do
				-- Solo si se nota: tocarlas en cada cuadro cuesta
				if math.abs(level - tap.Now) > 0.08 then
					tap.Now = level
					tap.Emitter.Rate = tap.Rate * level
				end
				if math.abs(clear - tap.Fade) > 0.04 then
					tap.Fade = clear
					tap.Emitter.LocalTransparencyModifier = clear
				end
			end
		end,
	}
end

function Energia.grains(draft: Draft, body: Body, how: Kit.Grains, parent: BasePart?): ParticleEmitter
	how.Grows = true
	local made = Kit.grains(draft, parent or body.Part, how)
	table.insert(body.Taps, { Emitter = made, Rate = how.Rate, Now = 1, Fade = 0 })
	return made
end

-- El brillo que recorta la silueta: un resplandor alargado, detrás. `low` y `high`, desde los pies. No es luz del todo: con algo de
-- pintura se ve igual contra la hierba que contra el cielo claro.
export type Rim = {
	Color: Color3,
	Wide: number,
	Low: number,
	High: number,
	Power: number,
	Lit: number,
	Texture: string?,
	Clear: number?,
}
function Energia.rim(draft: Draft, body: Body, how: Rim): Beam
	local at = Vector3.new(0, (how.Low + how.High) / 2 - MIDDLE, 0)
	local made = Glow.halo(body.Part, at, how.High - how.Low, how.Color, how.Clear or 0, how.Texture)
	made.Width0, made.Width1 = how.Wide, how.Wide
	made.ZOffset = -1.3 * draft.Scale
	made.LightEmission, made.Brightness = how.Lit, how.Power
	return Kit.lively(draft, made)
end

-- La llama: jirones que suben pegados al cuerpo y se afinan por encima de la cabeza, del color `from` al `to`.
export type Flame = {
	Texture: string,
	From: Color3,
	To: Color3,
	Size: number,
	Clear: number,
	Rate: number,
	Speed: number,
	Lit: number,
	Power: number,
}
function Energia.flame(draft: Draft, body: Body, how: Flame): ParticleEmitter
	local made = Energia.grains(draft, body, {
		Texture = how.Texture,
		Color = how.From,
		Size = NumberSequence.new({ key(0, how.Size * 0.6), key(0.3, how.Size), key(1, how.Size * 0.25) }),
		Clear = NumberSequence.new({ key(0, 1), key(0.25, how.Clear), key(0.6, (how.Clear + 1) / 2), key(1, 1) }),
		Squash = NumberSequence.new(0.5, 1.6),
		Life = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(how.Speed * 0.7, how.Speed),
		Rate = how.Rate,
		Glow = how.Lit,
		Locked = true,
		Ahead = -1.1,
	})
	made.Color, made.Brightness = ColorSequence.new(how.From, how.To), how.Power
	return made
end

-- Las agujas: trazos finísimos que salen disparados. Con `dark` no dan luz: son las oscuras.
function Energia.needles(
	draft: Draft,
	body: Body,
	color: Color3,
	size: number,
	rate: number,
	speed: number,
	spread: number,
	dark: boolean?
): ParticleEmitter
	local made = Energia.grains(draft, body, {
		Texture = Glow.Soft,
		Color = color,
		Size = NumberSequence.new({ key(0, size * 0.5), key(0.25, size), key(1, 0) }),
		Clear = NumberSequence.new(0),
		-- Con esta orientación, estirarlas a lo largo de su camino es un número negativo
		Squash = NumberSequence.new(-2.6),
		Lying = Enum.ParticleOrientation.VelocityParallel,
		Life = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(speed * 0.5, speed),
		Spread = spread,
		Brake = 1.6,
		Rate = rate,
		Glow = if dark then 0 else 0.7,
	})
	made.Brightness = if dark then 1 else 2
	return made
end

-- Las motas: puntos redondos que flotan despacio.
function Energia.motes(
	draft: Draft,
	body: Body,
	texture: string,
	color: Color3,
	size: number,
	rate: number
): ParticleEmitter
	local made = Energia.grains(draft, body, {
		Texture = texture,
		Color = color,
		Size = NumberSequence.new({ key(0, 0), key(0.25, size), key(0.5, size * 0.5), key(0.75, size), key(1, 0) }),
		Clear = NumberSequence.new(0),
		Life = NumberRange.new(1, 1.7),
		Speed = NumberRange.new(0.8, 2),
		Spread = 50,
		Rate = rate,
	})
	made.Brightness = 1.6
	return made
end

-- El velo: hebras de energía por encima de la ropa. Sale de más abajo que el resto, para no llegar a la cara.
function Energia.veil(draft: Draft, body: Body, color: Color3, clear: number, rate: number): ParticleEmitter
	local made = Energia.grains(draft, body, {
		Texture = Glow.Wisps,
		Color = color,
		Size = NumberSequence.new({ key(0, 1), key(1, 1.7) }),
		Clear = NumberSequence.new({ key(0, 1), key(0.4, clear), key(1, 1) }),
		Life = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(0.1, 0.5),
		Rate = rate,
		Glow = 0.6,
		Locked = true,
		Spin = 40,
		Ahead = 0.75,
	}, body.Low)
	made.Brightness = 2
	return made
end

-- Cuánta energía toca y cuánto se apaga: peleando, menos y más tenue, que hay que ver al enemigo; al atacar, un latido. Y con la
-- cámara pegada, nada: de cerca, un brillo llenaría la pantalla.
function Energia.level(s: Stage): (number, number)
	local calm = 1 - 0.45 * s.Fight * (if s.Own then 1 else 0.5)
	local beat = math.max(1 - s.Struck / 0.35, 1 - s.Landed / 0.4, 1 - s.Dashed / 0.5, 0)
	local far = (s.Eye - s.Feet - UP * MIDDLE).Magnitude
	local seen = Kit.smooth((far - 4) / 5)
	return calm * (0.6 + 0.4 * s.Grand) + beat * 0.8, 1 - (0.2 + 0.8 * calm) * seen
end

return Energia
