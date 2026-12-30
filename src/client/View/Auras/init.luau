--!strict
-- Las auras: un archivo por aura con sus piezas y cómo se mueve. Quién la lleva puesta y cuándo se ve lo decide View/AuraView; en
-- las fichas de la tienda y de la taquilla la enseña Ui/CosmeticIcon.
--
-- Reglas de la casa. Casi todas son una escena: algo en el suelo, algo grande detrás o a los lados, su luz y su momento, que pasa
-- cuando quien la lleva se queda quieto. Nada tapa la cara. Peleando, lo alto se agacha (Stage.Grand). Las de Robux llevan luz
-- propia; las que se ganan, no.
--
-- Hay otra clase, la sutil (Hondura, Santelmo, Dorada y Bandera): solo luz, sin piezas, ceñida al cuerpo y siempre por detrás de
-- quien la lleva. Lo que comparten está en Energia; cada una tiene que moverse a su manera, no ser otro color de la misma.
--
-- Las piezas salen de blender/taller/auras.py (assets/Auras) y miden lo que diga aquí su escala. La luz la dibuja View/Glow.
local Kit = require(script.Kit)

export type Stage = Kit.Stage
export type Aura = {
	Id: string,
	Folder: Instance,
	Parts: { BasePart },
	Frames: { CFrame }, -- dónde va cada una
	Lively: { any }, -- estelas y haces: se apagan si no se ve
	Fine: { any }, -- luces y partículas: solo se encienden de cerca
	Step: (Stage) -> (),
}

local Auras = {}
Auras.PARKED = Kit.PARKED
Auras.stage = Kit.stage

local FILES: { [string]: (Kit.Draft) -> Kit.Step } = {
	barquitos = require(script.Barquitos),
	polillas = require(script.Polillas),
	cadena = require(script.Cadena),
	farolillo = require(script.Farolillo),
	tentaculos = require(script.Tentaculos),
	tormenta = require(script.Tormenta),
	tesoro = require(script.Tesoro),
	hondura = require(script.Hondura),
	santelmo = require(script.Santelmo),
	dorada = require(script.Dorada),
	bandera = require(script.Bandera),
}

-- Cada aura se dibuja al tamaño de una persona; aquí se agranda, desde los pies, para un maniquí mayor. Sus luces no: atraviesan
-- las paredes, y los relámpagos dejaban en blanco la tienda por dentro.
local function enlarge(draft: Kit.Draft, step: Kit.Step): Kit.Step
	local scale, frames = draft.Scale, draft.Frames
	for _, part in draft.Parts do
		part.Size *= scale
		for _, item in part:GetDescendants() do
			if item:IsA("Attachment") then
				item.Position *= scale
			elseif item:IsA("Beam") then
				item.Width0 *= scale
				item.Width1 *= scale
				item.CurveSize0 *= scale
				item.CurveSize1 *= scale
			end
		end
	end
	-- Lo que el aura no mueve en un paso tiene que seguir donde estaba: agrandar lo ya agrandado se lo llevaría al infinito
	local real = table.clone(frames)
	return function(s)
		table.move(real, 1, #real, 1, frames)
		step(s)
		table.move(frames, 1, #frames, 1, real)
		for index, frame in real do
			frames[index] = CFrame.new(s.Feet + (frame.Position - s.Feet) * scale) * frame.Rotation
		end
	end
end

-- `world` = false: para una ficha, donde no se dibujan ni haces ni partículas. `scale`, si no es para una persona.
function Auras.create(id: string, folder: Instance, world: boolean, scale: number?): Aura?
	local make = FILES[id]
	if not make then
		return nil
	end
	local draft: Kit.Draft = {
		Folder = folder,
		Parts = {},
		Frames = {},
		Lively = {},
		Fine = {},
		World = world,
		Scale = scale or 1,
	}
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
		Fine = draft.Fine,
		Step = step,
	}
end

return Auras
