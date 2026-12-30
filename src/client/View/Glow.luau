--!strict
-- Luz dibujada: manchas en el suelo, halos, rayos de luz y tajos de media luna. Todo son haces (Beam) con las texturas que trae
-- Roblox: no se sube nada, se ven igual en cualquier móvil y pesan muy poco.
--
-- Para encenderlos y apagarlos poco a poco está `Glow.lit`: cambiar su transparencia crearía una secuencia nueva en cada cuadro.
local Make = require(script.Parent.Make)

local A, UP = CFrame.Angles, Vector3.yAxis
local FLAT = A(math.pi / 2, 0, 0) -- un haz es ancho a lo largo de la Y de sus extremos: así queda tumbado
local STAND = A(0, 0, math.pi / 2)
local P = "rbxasset://textures/particles/"

local Glow = {}

Glow.Soft = P .. "explosion01_implosion_main.dds" -- un resplandor redondo
Glow.Ring = P .. "explosion01_shockwave_main.dds" -- un aro difuminado, como una onda en el agua
Glow.Circle = P .. "forcefield_vortex_main.dds" -- un aro fino con puntos de luz
Glow.Star = P .. "sparkles_main.dds" -- una estrella de ocho puntas; en el suelo, una rosa de los vientos
Glow.Cloud = P .. "smoke_main.dds" -- una nube
Glow.Wisps = P .. "fire_main.dds" -- hebras de fuego

local POWER = 2.6 -- cuánto más brillan que su color: con 1 casi no se ven sobre la hierba

local function beam(holder: BasePart, from: CFrame, to: CFrame, color: Color3, clear: number): Beam
	local made = Instance.new("Beam")
	made.Attachment0 = Make.attachment(holder, from)
	made.Attachment1 = Make.attachment(holder, to)
	made.Color = ColorSequence.new(color)
	made.Transparency = NumberSequence.new(clear)
	made.LightEmission, made.LightInfluence, made.Brightness = 1, 0, POWER
	made.Segments = 1
	made.TextureMode, made.TextureLength, made.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	return made
end

-- Cambia el tamaño de una mancha o de un halo.
function Glow.grow(what: Beam, size: number)
	local from, to = what.Attachment0 :: Attachment, what.Attachment1 :: Attachment
	local middle = (from.Position + to.Position) / 2
	local half = from.CFrame.RightVector * (math.max(size, 0.02) / 2)
	from.Position, to.Position = middle - half, middle + half
	what.Width0, what.Width1 = size, size
end

-- Cuánto brilla: de 0 (no se ve, y deja de costar) a 1 (como se hizo).
function Glow.lit(what: Beam, amount: number)
	what.Enabled = amount > 0.004
	what.LocalTransparencyModifier = 1 - math.min(amount, 1)
end

-- Una mancha tumbada en el plano XZ de `at`. Con `dark` no da luz: oscurece, como la tinta o el agua.
function Glow.disc(
	holder: BasePart,
	at: CFrame,
	size: number,
	texture: string,
	color: Color3,
	clear: number?,
	dark: boolean?
): Beam
	local made =
		beam(holder, at * CFrame.new(-size / 2, 0, 0) * FLAT, at * CFrame.new(size / 2, 0, 0) * FLAT, color, clear or 0)
	made.Width0, made.Width1 = size, size
	made.FaceCamera = false
	made.Texture = texture
	if dark then
		made.LightEmission, made.Brightness = 0, 1
	end
	made.Parent = holder
	return made
end

-- Un resplandor de pie que siempre mira a la cámara.
function Glow.halo(holder: BasePart, at: Vector3, size: number, color: Color3, clear: number?, texture: string?): Beam
	local half = UP * (size / 2)
	local made = beam(holder, CFrame.new(at - half) * STAND, CFrame.new(at + half) * STAND, color, clear or 0)
	made.Width0, made.Width1 = size, size
	made.FaceCamera = true
	made.Texture = texture or Glow.Soft
	made.Parent = holder
	return made
end

-- Un rayo de luz que se abre y se pierde, como los del faro. La textura es medio resplandor: fuerte en el foco, y suave en los
-- bordes y en la punta.
function Glow.ray(
	holder: BasePart,
	from: Vector3,
	to: Vector3,
	near: number,
	far: number,
	color: Color3,
	clear: number
): Beam
	local made = beam(holder, CFrame.new(to), CFrame.new(from), color, clear)
	made.Width0, made.Width1 = far, near
	made.FaceCamera = true
	made.Texture, made.TextureLength = Glow.Soft, 0.5
	made.Segments = 4
	made.Parent = holder
	return made
end

-- Un trazo de luz de un punto a otro, afilado por las dos puntas y siempre de cara: el resplandor de una hoja, una línea de corte.
function Glow.streak(holder: BasePart, from: Vector3, to: Vector3, width: number, color: Color3, clear: number?): Beam
	local made = beam(holder, CFrame.new(from), CFrame.new(to), color, clear or 0)
	made.Width0, made.Width1 = width, width
	made.FaceCamera = true
	made.Texture = Glow.Soft
	made.Segments = 2
	made.Parent = holder
	return made
end

-- Tajos ---------------------------------------------------------------------------------------------

-- Una capa de una media luna. La de fuera, ancha y tenue; la de dentro, estrecha y casi blanca.
export type Layer = {
	Width: number, -- en radios, como Out
	Out: number?, -- cuánto se sale (o, en negativo, cuánto se mete) su filo
	Color: Color3,
	Clear: number,
	Lit: number?, -- 1, luz que se suma a lo de detrás; 0, pintura que lo tapa
	Texture: string?,
	Repeat: number?, -- cuántas veces cabe la textura en cada tramo
}
export type Crescent = { Beams: { Beam }, Spots: { Attachment }, Layers: { Layer }, Count: number }

-- Vuelve a trazar una media luna: de qué ángulo a qué ángulo va (0 es -Z; positivo, hacia +X), lo gorda que es (1 = como
-- se hizo) y cuánto cae su filo respecto al centro, en radianes: con algo de caída no desaparece vista de canto.
function Glow.bend(what: Crescent, radius: number, from: number, to: number, thick: number, drop: number?)
	local count = what.Count
	local step = (to - from) / count
	local way = if step < 0 then -1 else 1
	-- Lo que hay que tirar de cada extremo para que la curva sea un trozo de circunferencia
	local pull = 4 / 3 * math.tan(math.abs(step) / 4)
	local flat, low = math.cos(drop or 0), -math.sin(drop or 0)
	for level, layer in what.Layers do
		local spots, beams = (level - 1) * (count + 1), (level - 1) * count
		local before, wideBefore = 0, 0
		for index = 0, count do
			local along = index / count
			local wide = layer.Width * thick * radius * math.max(math.sin(math.pi * along ^ 1.7), 0) + 0.02
			local out = radius * (1 + (layer.Out or 0)) - wide / 2
			local angle = from + step * index
			local s, c = math.sin(angle), math.cos(angle)
			local radial = Vector3.new(s * flat, low, -c * flat)
			what.Spots[spots + index + 1].CFrame =
				CFrame.fromMatrix(radial * out, Vector3.new(c * way, 0, s * way), radial)
			if index > 0 then
				local piece = what.Beams[beams + index]
				piece.CurveSize0, piece.CurveSize1 = pull * before * flat, pull * out * flat
				piece.Width0, piece.Width1 = wideBefore, wide
			end
			before, wideBefore = out, wide
		end
	end
end

-- La enciende, menos los tramos que pasan pegados a la cámara: de cerca taparían la pantalla entera.
function Glow.show(what: Crescent, frame: CFrame, eye: Vector3, amount: number)
	local seen = frame:PointToObjectSpace(eye)
	for index, piece in what.Beams do
		local level, step = (index - 1) // what.Count, (index - 1) % what.Count
		local first = level * (what.Count + 1) + step + 1
		local from, to = what.Spots[first].Position, what.Spots[first + 1].Position
		local middle = (from + to) / 2
		-- La curva se comba hacia fuera: su centro queda más lejos que el de la cuerda
		middle = if middle.Magnitude > 0.1 then middle.Unit * from.Magnitude else middle
		local near = math.min((from - seen).Magnitude, (to - seen).Magnitude, (middle - seen).Magnitude)
		Glow.lit(piece, amount * math.clamp((near - 4.5) / 4, 0, 1))
	end
end

-- Media luna en el plano XZ del soporte, con el centro en él y el filo hacia -Z. Empieza fina y engorda hacia la punta, como
-- la cola de un cometa.
function Glow.crescent(holder: BasePart, radius: number, arc: number, layers: { Layer }, thick: number?): Crescent
	local count = math.ceil(math.deg(arc) / 62)
	local made: Crescent = { Beams = {}, Spots = {}, Layers = layers, Count = count }
	for level, layer in layers do
		local first = #made.Spots
		for _ = 0, count do
			table.insert(made.Spots, Make.attachment(holder, CFrame.identity))
		end
		for index = 1, count do
			local piece = Instance.new("Beam")
			piece.Attachment0, piece.Attachment1 = made.Spots[first + index], made.Spots[first + index + 1]
			piece.Color, piece.Transparency = ColorSequence.new(layer.Color), NumberSequence.new(layer.Clear)
			piece.LightEmission, piece.LightInfluence, piece.Brightness = layer.Lit or 1, 0, 1
			piece.FaceCamera = false
			piece.Segments = 7
			piece.ZOffset = level * 0.04
			if layer.Texture then
				piece.Texture, piece.TextureMode = layer.Texture, Enum.TextureMode.Stretch
				piece.TextureLength, piece.TextureSpeed = 1 / (layer.Repeat or 1), 0
			end
			piece.Parent = holder
			table.insert(made.Beams, piece)
		end
	end
	Glow.bend(made, radius, -arc / 2, arc / 2, thick or 1)
	return made
end

return Glow
