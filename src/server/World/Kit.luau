--!strict
-- Juego común de piezas del mundo (casas, tiendas, pisos, escaleras, puentes, muelles, bloques de relieve,
-- palmeras, rocas...). Se repiten en todas partes cambiando color, tamaño y giro.
--
-- Reglas de la casa, porque el juego tiene que ir bien en un celular:
--   * Pocas piezas y grandes: el tamaño lo da la silueta, no el detalle. Al lado de cada función está
--     lo que cuesta en piezas.
--   * Formas angulosas: bloques y cuñas antes que esferas y cilindros (además pesan mucho menos).
--   * Textura con los materiales de Roblox, y colores de Build.Colors.
--   * Sin luces de verdad: lo que brilla es material Neon.
--   * Escala: un personaje mide unos 5 studs. Farola = 4 personajes, muelle techado = 6,
--     casa de dos pisos y tablón = 8 o más.
-- Cuando haya modelos definitivos, basta con cambiar estas funciones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)
local Build = require(script.Parent.Build)

local C = Build.Colors
local rgb = Color3.fromRGB
local A = CFrame.Angles
local UP = Vector3.yAxis
local TAU = math.pi * 2
local QUARTER = math.pi / 2
local M = Enum.Material
local Shape = Enum.PartType

local SOFT = { CanCollide = false } :: Build.Options
local PLANK = { Material = M.WoodPlanks } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options -- madera de adorno
local STONE = { Material = M.Slate } :: Build.Options
local WALL = { Material = M.Plaster } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
-- Césped y no LeafyGrass: ese lleva hojas secas, y en un bloque pequeño parece un cubo de tierra.
local LEAF = { Material = M.Grass, CanCollide = false } :: Build.Options
local GLOW = { Material = M.Neon, CanCollide = false, CastShadow = false } :: Build.Options
-- Luz de ventanas y de farolas. El Neon multiplica el color: el tono que se ve es mucho más claro que este,
-- y con un poco más de verde ya sale amarillo limón.
local AMBER = rgb(206, 104, 70)
local CANDLE = rgb(208, 110, 78)
local FRAME = rgb(84, 98, 116) -- marcos de ventana

local Kit = {}

local function pick<T>(list: { T }, rng: Random): T
	return list[rng:NextInteger(1, #list)]
end

-- Naturaleza ----------------------------------------------------------------------------------------

-- Triángulo rectángulo tumbado (una cuña de canto): corta esquinas y acaba en punta. `corner` = el ángulo
-- recto, a media altura; los catetos miden y miran hacia donde digan `x` y `z`, con su signo.
local function triangle(
	parent: Instance,
	corner: CFrame,
	x: number,
	z: number,
	thick: number,
	color: Color3,
	options: Build.Options
): Part
	local o = table.clone(options)
	o.Shape = Shape.Wedge
	local along, across = math.sign(x), math.sign(z)
	local turn = CFrame.fromMatrix(
		Vector3.new(x / 2, 0, z / 2),
		Vector3.new(0, -along * across, 0),
		Vector3.new(0, 0, across),
		Vector3.new(-along, 0, 0)
	)
	return Build.part(parent, Vector3.new(thick, math.abs(z), math.abs(x)), corner * turn, color, o)
end

-- Palmera de 5 a 8 personajes de alto (20 piezas). Cada hoja sube, se arquea y cae en punta.
function Kit.palm(parent: Instance, base: Vector3, rng: Random, scale: number?): Model
	local s = scale or rng:NextNumber(0.85, 1.25)
	local model = Build.model(parent, "Palmera")
	local bark = rgb(150, 132, 112)
	local cf = CFrame.new(base - UP * 2) * A(0, rng:NextNumber(0, TAU), 0) * A(0.05, 0, 0)
	for index = 0, 2 do
		local length = (if index == 0 then 14 else 10.5) * s
		Build.post(model, (2.8 - index * 0.55) * s, length + 0.6, cf, bark:Lerp(C.WoodDark, index * 0.08), {
			Material = M.Wood,
			CastShadow = true,
			CanCollide = index == 0,
		})
		cf *= CFrame.new(0, length, 0) * A(0.09, 0.6, 0)
	end
	local green = pick({ rgb(120, 178, 86), rgb(104, 162, 84), rgb(134, 180, 88) }, rng)
	for index = 0, 7 do
		local low = index % 3 == 2
		local tone = if low then green:Lerp(C.Leaf, 0.55) else green
		local options = { Material = M.LeafyGrass, CanCollide = false, CastShadow = not low } :: Build.Options
		local stem = cf * A(0, index / 8 * TAU, 0) * A(if low then -0.45 else 0.24, 0, 0)
		Build.part(model, Vector3.new(3.8, 0.5, 7.4) * s, stem * CFrame.new(0, 0, -3.7 * s), tone, options)
		local bend = stem * CFrame.new(0, 0, -7 * s) * A(-0.62, 0, 0)
		local half = (if index % 2 == 0 then 1.9 else -1.9) * s
		-- Tumbada de punta: el cateto largo es el largo de la hoja.
		triangle(model, bend * CFrame.new(-half, 0, 0) * A(0, QUARTER, 0), 10.4 * s, half * 2, 0.5 * s, tone, options)
	end
	Build.part(model, Vector3.new(3, 2, 3) * s, cf * A(0.3, 0.5, 0), C.WoodDark, TRIM)
	return model
end

-- Árbol de selva, de 9 a 15 personajes de alto: tronco fino y copa de bloques girados (4 piezas).
function Kit.tree(parent: Instance, base: Vector3, rng: Random, scale: number?): Model
	local s = scale or rng:NextNumber(0.85, 1.4)
	local model = Build.model(parent, "Arbol")
	local greens = { rgb(58, 104, 65), rgb(72, 118, 70), rgb(53, 96, 72) }
	local trunk = CFrame.new(base - UP * 3) * A(0, rng:NextNumber(0, TAU), 0) * A(rng:NextNumber(-0.05, 0.05), 0, 0)
	Build.post(model, 2.6 * s, 41 * s, trunk, rgb(90, 74, 64), TIMBER)
	local crown = trunk * CFrame.new(0, 42 * s, 0)
	local crowns: { { At: Vector3, Size: Vector3 } } = {
		{ At = Vector3.new(0, 0, 0), Size = Vector3.new(25, 14, 23) },
		{ At = Vector3.new(9, -6, 5), Size = Vector3.new(18, 10, 17) },
		{ At = Vector3.new(-9, -4, -6), Size = Vector3.new(17, 11, 19) },
	}
	for index, leaf in crowns do
		local turn = A(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, TAU), rng:NextNumber(-0.25, 0.25))
		Build.part(model, leaf.Size * s, crown * CFrame.new(leaf.At * s) * turn, pick(greens, rng), {
			Material = M.LeafyGrass,
			CanCollide = false,
			CastShadow = index == 1,
		})
	end
	return model
end

-- Árbol seco (5 piezas): da altura encima de los bloques sin tapar la vista.
function Kit.deadTree(parent: Instance, base: Vector3, rng: Random, scale: number?): Model
	local s = scale or rng:NextNumber(0.9, 1.35)
	local model = Build.model(parent, "ArbolSeco")
	local bark = rgb(142, 134, 122)
	local foot = CFrame.new(base - UP) * A(0, rng:NextNumber(0, TAU), 0) * A(0.07, 0, 0)
	Build.post(model, 1.8 * s, 14 * s, foot, bark, TIMBER)
	for index = 0, 3 do
		local branch = foot
			* CFrame.new(0, (13.4 - index * 1.9) * s, 0)
			* A(0, index * 1.8, 0)
			* A(0.34 + index * 0.16, 0, 0)
		Build.post(model, (1.1 - index * 0.14) * s, (11.5 - index * 1.8) * s, branch, bark, TRIM)
	end
	return model
end

-- Mata: dos bloques de follaje, o cuatro hojas en punta (2 o 4 piezas).
function Kit.bush(parent: Instance, base: Vector3, rng: Random)
	local green = pick({ rgb(74, 122, 74), rgb(62, 108, 72), rgb(98, 134, 78) }, rng)
	local yaw = rng:NextNumber(0, TAU)
	if rng:NextNumber() < 0.45 then
		for index = 0, 3 do
			Build.part(
				parent,
				Vector3.new(0.5, rng:NextNumber(5, 8), 2),
				CFrame.new(base) * A(0, yaw + index / 4 * TAU, 0) * A(0.42, 0, 0) * CFrame.new(0, 2.4, 0),
				green:Lerp(C.StoneDark, 0.25),
				{ Material = M.LeafyGrass, Shape = Shape.Wedge, CanCollide = false, CastShadow = false }
			)
		end
		return
	end
	local size = rng:NextNumber(5, 8)
	Build.part(
		parent,
		Vector3.new(size, size * 0.7, size * 0.85),
		CFrame.new(base + UP * size * 0.2) * A(0.12, yaw, 0.1),
		green,
		LEAF
	)
	Build.part(
		parent,
		Vector3.new(size * 0.7, size * 0.5, size * 0.6),
		CFrame.new(base + UP * size * 0.14) * A(0, yaw + 0.7, 0) * CFrame.new(size * 0.6, 0, 0) * A(-0.1, 0.4, 0.14),
		green:Lerp(C.StoneDark, 0.18),
		LEAF
	)
end

-- Peñasco: tres bloques de paredes rectas, uno alto y dos bajos (3 piezas).
function Kit.rock(parent: Instance, base: Vector3, rng: Random, size: number, color: Color3?)
	local tint = color or C.Stone
	local frame = CFrame.new(base) * A(0, rng:NextNumber(0, TAU), 0)
	for index, piece in { { 0, 0, 1, 1 }, { 0.62, 0.12, 0.74, 0.62 }, { -0.28, 0.6, 0.62, 0.36 } } do
		local wide, tall = size * piece[3], size * piece[4] * 0.9
		Build.part(
			parent,
			Vector3.new(wide, tall + 2, wide * 0.84),
			frame * CFrame.new(piece[1] * size, tall / 2 - 1, piece[2] * size) * A(0, rng:NextNumber(-0.4, 0.4), 0),
			tint:Lerp(C.StoneDark, (index - 1) * 0.25),
			STONE
		)
	end
end

-- Bloque de relieve: paredes rectas de piedra y cima plana con una capa fina de césped (2 piezas). Con
-- ellos se hace todo lo que sube en una isla. `foot` = centro del pie; `size.Y` = de ahí a la cima.
function Kit.block(parent: Instance, foot: CFrame, size: Vector3, shade: number?)
	local cap, buried = 0.9, 4
	Build.part(
		parent,
		Vector3.new(size.X, size.Y - cap + buried, size.Z),
		foot * CFrame.new(0, (size.Y - cap - buried) / 2, 0),
		C.Stone:Lerp(C.StoneDark, shade or 0),
		STONE
	)
	Build.part(
		parent,
		Vector3.new(size.X + 0.8, cap, size.Z + 0.8),
		foot * CFrame.new(0, size.Y - cap / 2, 0),
		C.Grass,
		{ Material = M.Grass, CastShadow = false }
	)
end

-- Losa de seis lados, ninguna igual a otra: un bloque y cuatro cuñas (5 piezas).
local function flagstone(parent: Instance, at: CFrame, size: number, rng: Random)
	local wide, deep, thick = size * rng:NextNumber(0.42, 0.6), size * rng:NextNumber(0.5, 0.68), 0.9
	local options = { Material = M.Slate, CastShadow = false } :: Build.Options
	Build.part(parent, Vector3.new(wide, thick, deep), at, C.Slab, options)
	for _, side in { -1, 1 } do
		local reach, peak = size * rng:NextNumber(0.2, 0.34), deep * rng:NextNumber(-0.24, 0.24)
		local corner = at * CFrame.new(side * wide / 2, 0, peak)
		triangle(parent, corner, side * reach, deep / 2 - peak, thick, C.Slab, options)
		triangle(parent, corner, side * reach, -deep / 2 - peak, thick, C.Slab, options)
	end
end

-- Camino de losas irregulares.
function Kit.stones(parent: Instance, from: Vector3, to: Vector3, rng: Random)
	local along = to - from
	local flat = Vector3.new(along.X, 0, along.Z)
	local side = flat.Unit:Cross(UP)
	local count = math.floor(flat.Magnitude / 10)
	for index = 0, count do
		local spot = from:Lerp(to, index / count) + side * ((index % 2) * 8 - 4 + rng:NextNumber(-1.6, 1.6))
		local ground = Build.groundY(spot.X, spot.Z)
		if ground and ground > 1 then
			local at = CFrame.new(spot.X, ground - 0.2, spot.Z) * A(0, rng:NextNumber(0, TAU), 0)
			flagstone(parent, at, rng:NextNumber(8.5, 12), rng)
		end
	end
end

-- Madera: muelles, pisos, escaleras y puentes ---------------------------------------------------------

local UNDER = 14 -- hasta dónde baja el tope de debajo de los muelles: por debajo del agua, también en el del lobby, que es más alto

-- Tablas largas, oscuras y separadas. `frame` = centro de la superficie; las tablas corren a lo largo de
-- su Z. Lo que se pisa es una placa invisible justo debajo: así nada se cuela por las rendijas (ni los
-- pies, ni los rayos de los bichos). Y por debajo hay un tope, también invisible: quien llega nadando se queda en el
-- borde, donde un salto lo sube, en vez de meterse debajo y darse con las tablas. Cuesta 1 pieza cada 4 studs de ancho, más
-- esas dos.
local function boards(parent: Instance, frame: CFrame, width: number, length: number)
	local count = math.max(2, math.round(width / 4))
	local step = width / count
	for index = 1, count do
		Build.part(
			parent,
			-- La veta del material corre por el X de la pieza: por eso va girada.
			Vector3.new(length - (index * 7 % 4) * 0.5, 0.8, step - 0.45),
			frame * CFrame.new((index - 0.5) * step - width / 2, -0.4, 0) * A(0, QUARTER, 0),
			C.Plank:Lerp(C.WoodDark, (index * 5 % 4) * 0.14),
			{ Material = M.WoodPlanks, CanCollide = false }
		)
	end
	Build.part(parent, Vector3.new(width, 0.8, length), frame * CFrame.new(0, -0.43, 0), C.Plank, {
		Name = "Suelo",
		Transparency = 1,
		CastShadow = false,
	})
	Build.part(parent, Vector3.new(width, UNDER, length), frame * CFrame.new(0, -0.83 - UNDER / 2, 0), C.Plank, {
		Name = "Tope",
		Transparency = 1,
		CanQuery = false,
		CastShadow = false,
	})
end

-- Tocón para amarrar cabos (1 pieza).
local function bollard(parent: Instance, spot: Vector3)
	Build.column(parent, 1.5, 32, CFrame.new(spot - UP * 29), C.Wood, TIMBER)
end

-- Muelle de tablas separadas, con una cabeza en T para que el barco se arrime de costado (unas 45 piezas).
-- `to` = borde de fuera. `head` = largo de la cabeza.
function Kit.pier(parent: Instance, from: Vector3, to: Vector3, width: number, head: number): Model
	local model = Build.model(parent, "Muelle")
	local depth = 22
	local frame = CFrame.lookAt(from, to)
	local walk = (to - from).Magnitude - depth
	boards(model, frame * CFrame.new(0, 0, -walk / 2), width, walk)
	local top = frame * CFrame.new(0, 0, -walk - depth / 2)
	boards(model, top * A(0, QUARTER, 0), depth, head)
	-- Travesaños y patas
	for index = 0, math.floor(walk / 26) do
		local spot = frame * CFrame.new(0, 0, -math.min(index * 26 + 4, walk - 2))
		Build.part(model, Vector3.new(width + 1, 1.2, 1.4), spot * CFrame.new(0, -1.4, 0), C.WoodDark, TRIM)
		for _, side in { -1, 1 } do
			Build.post(model, 1.6, 30, spot * CFrame.new(side * (width / 2 + 0.2), -30.2, 0), C.WoodDark, TIMBER)
		end
	end
	for _, x in { -0.5, 0, 0.5 } do
		local spot = top * CFrame.new(x * (head - 6), 0, 0)
		Build.part(model, Vector3.new(1.4, 1.2, depth + 1), spot * CFrame.new(0, -1.4, 0), C.WoodDark, TRIM)
		for _, side in { -1, 1 } do
			local corner = spot * CFrame.new(0, 0, side * (depth / 2 - 1))
			if x ~= 0 then
				bollard(model, corner.Position)
			else
				Build.post(model, 1.6, 30, corner * CFrame.new(0, -30.2, 0), C.WoodDark, TIMBER)
			end
		end
	end
	return model
end

-- Malecón de tablas junto a un muro: el barco se arrima de costado. `frame` = centro de la superficie; corre
-- a lo largo de su Z y el agua queda hacia +X (1 pieza cada 4 studs de ancho + 3 cada 36 de largo).
function Kit.quay(parent: Instance, frame: CFrame, width: number, length: number): Model
	local model = Build.model(parent, "Muelle")
	boards(model, frame, width, length)
	local bays = math.max(1, math.round(length / 36))
	for index = 0, bays do
		local spot = frame * CFrame.new(0, 0, (index / bays - 0.5) * (length - 6))
		Build.part(model, Vector3.new(width + 1, 1.2, 1.4), spot * CFrame.new(0, -1.4, 0), C.WoodDark, TRIM)
		bollard(model, (spot * CFrame.new(width / 2 - 1.2, 0, 0)).Position)
	end
	return model
end

-- Farolito colgado de una ménsula de hierro (3 piezas). `at` = punto del poste; sale hacia -Z.
local function lantern(parent: Instance, at: CFrame)
	Build.part(parent, Vector3.new(0.3, 0.3, 2.6), at * CFrame.new(0, 0, -1.3), C.Iron, IRON)
	Build.part(parent, Vector3.new(1.2, 1.9, 1.2), at * CFrame.new(0, -1.9, -2.2), CANDLE, GLOW)
	Build.part(parent, Vector3.new(1.7, 0.5, 1.7), at * CFrame.new(0, -0.8, -2.2), C.Iron, IRON)
end

-- Cartel con marco de madera colgado de dos cuerdas (4 piezas). `hook` = de dónde cuelga; se lee desde -Z.
-- Devuelve el texto y el panel, por si hace falta escribir también por detrás.
function Kit.hangingSign(
	parent: Instance,
	hook: CFrame,
	width: number,
	height: number,
	drop: number,
	text: string
): (TextLabel, BasePart)
	for _, side in { -1, 1 } do
		Build.part(
			parent,
			Vector3.new(0.4, drop + 0.6, 0.4),
			hook * CFrame.new(side * width * 0.34, -drop / 2, 0),
			C.Orange,
			SOFT
		)
	end
	local middle = hook * CFrame.new(0, -drop - height / 2, 0)
	Build.part(parent, Vector3.new(width + 1.8, height + 1.8, 0.9), middle, C.Wood, TRIM)
	local panel = Build.part(parent, Vector3.new(width, height, 1.2), middle, C.Panel, {
		CanCollide = false,
		CastShadow = false,
	})
	return Build.label(panel, Enum.NormalId.Front, text, C.White), panel
end

-- Muelle techado, 6 personajes de alto: postes finos, techo azul grisáceo a dos aguas, farolitos y
-- enredaderas. `floor` = centro del piso; la fachada mira a +Z (unas 55 piezas).
function Kit.pavilion(parent: Instance, floor: CFrame, width: number, depth: number): Model
	local model = Build.model(parent, "Pabellon")
	local tall, rise, bays = 22, 8.5, 5
	boards(model, floor * A(0, QUARTER, 0), depth, width)
	for index = 0, bays do
		local x = (index / bays - 0.5) * (width - 8)
		Build.part(model, Vector3.new(1.4, 1.2, depth), floor * CFrame.new(x, -1.4, 0), C.WoodDark, TRIM)
		for _, side in { -1, 1 } do
			local post = floor * CFrame.new(x, 0, side * (depth / 2 - 2))
			Build.post(model, 1.3, tall + 28, post * CFrame.new(0, -28, 0), C.WoodDark, TIMBER)
			if side > 0 then
				lantern(model, post * CFrame.new(0, tall - 6, 0.6) * A(0, math.pi, 0))
			end
		end
	end
	-- Por dentro, tablas rojizas
	Build.part(
		model,
		Vector3.new(width + 6, 0.8, depth + 8),
		floor * CFrame.new(0, tall + 0.4, 0),
		rgb(116, 78, 62),
		PLANK
	)
	for _, turn in { 0, math.pi } do
		Build.part(
			model,
			Vector3.new(width + 6, rise, depth / 2 + 4),
			floor * A(0, turn, 0) * CFrame.new(0, tall + 0.8 + rise / 2, -(depth / 4 + 2)),
			C.Roof,
			{ Material = M.WoodPlanks, Shape = Shape.Wedge, CastShadow = true }
		)
	end
	Build.part(model, Vector3.new(width + 7, 1.2, 2.6), floor * CFrame.new(0, tall + 0.6 + rise, 0), C.Iron, TIMBER)
	-- Enredaderas del alero: dejan libre el centro, que es donde se cuelga el cartel
	for index, x in { -0.41, -0.2, 0.27, 0.44 } do
		local vine = floor * CFrame.new(x * width, tall, depth / 2 + 3.4)
		for strand = 0, 1 do
			local long = 9 - strand * 3.4 - (index % 2) * 1.6
			Build.part(
				model,
				Vector3.new(1.7, long, 0.5),
				vine * CFrame.new(strand * 1.8, -long / 2, strand * 0.2),
				C.Leaf,
				{ Material = M.LeafyGrass, CanCollide = false, CastShadow = false }
			)
		end
	end
	return model
end

-- Piso de tablones claros con canto grueso sobre columnas oscuras. `top` = centro de la superficie;
-- `drop` = cuánto bajan las columnas (5 piezas).
function Kit.deck(parent: Instance, top: CFrame, width: number, depth: number, drop: number): Model
	local model = Build.model(parent, "Piso")
	Build.part(model, Vector3.new(width, 1.8, depth), top * CFrame.new(0, -0.9, 0), C.WoodLight, PLANK)
	if drop > 0 then
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local spot = top * CFrame.new(x * (width / 2 - 1.8), -drop - 1.6, z * (depth / 2 - 1.8))
				Build.column(model, 1.1, drop, spot, C.WoodDark, TIMBER)
			end
		end
	end
	return model
end

-- Rampa de tablones con listones para no resbalar: sube de un piso a otro (3 piezas + 1 cada 8 studs).
function Kit.stairs(parent: Instance, from: Vector3, to: Vector3, width: number): Model
	local model = Build.model(parent, "Escalera")
	local length = (to - from).Magnitude
	local slope = CFrame.lookAt(from, to)
	Build.part(
		model,
		Vector3.new(width, 1.4, length + 1.6),
		slope * CFrame.new(0, -0.7, -length / 2),
		C.WoodLight,
		PLANK
	)
	for _, side in { -1, 1 } do
		Build.part(
			model,
			Vector3.new(0.9, 2.4, length + 1.6),
			slope * CFrame.new(side * (width / 2 + 0.3), -0.4, -length / 2),
			C.WoodDark,
			{ Material = M.Wood, CanCollide = false, CastShadow = false }
		)
	end
	for index = 1, math.floor(length / 8) do
		Build.part(
			model,
			Vector3.new(width - 0.6, 0.35, 0.9),
			slope * CFrame.new(0, 0.1, -index * 8 + 3),
			C.Wood,
			{ Material = M.Wood, CanCollide = false, CastShadow = false }
		)
	end
	return model
end

-- Puente de tablones con barandas de cuerda: une dos sitios altos (unas 15 piezas). Las cuerdas no
-- chocan: se puede saltar al vacío. Se pisa una placa invisible: así la cámara no pega un salto cuando
-- alguien (o el barco) pasa por debajo.
function Kit.bridge(parent: Instance, from: Vector3, to: Vector3, width: number): Model
	local model = Build.model(parent, "Puente")
	local length = (to - from).Magnitude
	local frame = CFrame.lookAt(from, to)
	local rope = { CanCollide = false, CastShadow = false } :: Build.Options
	local middle = frame * CFrame.new(0, -0.64, -length / 2)
	Build.part(model, Vector3.new(width, 1.2, length + 3), middle, C.WoodLight, {
		Material = M.WoodPlanks,
		CanCollide = false,
		CastShadow = true,
	})
	Build.part(model, Vector3.new(width, 1.14, length + 3), middle, C.WoodLight, {
		Name = "Suelo",
		Transparency = 1,
		CastShadow = false,
	})
	for _, side in { -1, 1 } do
		local edge = side * (width / 2 - 0.2)
		Build.part(
			model,
			Vector3.new(0.9, 1.8, length - 2),
			frame * CFrame.new(edge, -1.2, -length / 2),
			C.WoodDark,
			TRIM
		)
		Build.part(model, Vector3.new(0.35, 0.35, length), frame * CFrame.new(edge, 3.6, -length / 2), C.Rope, rope)
		Build.part(model, Vector3.new(0.25, 0.25, length), frame * CFrame.new(edge, 2, -length / 2), C.Rope, rope)
		local spans = math.max(1, math.floor(length / 26))
		for index = 0, spans do
			local spot = frame * CFrame.new(edge, -0.4, -1.6 - index / spans * (length - 3.2))
			Build.post(model, 0.9, 4.8, spot, C.WoodDark, TRIM)
		end
	end
	return model
end

-- Construcciones ------------------------------------------------------------------------------------

-- Farol de techo que alumbra una habitación (2 piezas y una luz sin sombras). `at` = punto del techo.
local function ceilingLamp(parent: Instance, at: CFrame, range: number)
	Build.part(parent, Vector3.new(2.2, 0.8, 2.2), at * CFrame.new(0, -0.4, 0), C.Iron, IRON)
	local glass = Build.part(parent, Vector3.new(1.4, 1.5, 1.4), at * CFrame.new(0, -1.5, 0), CANDLE, GLOW)
	Build.light(glass, rgb(255, 220, 184), range, 0.65)
end

-- Una fila de ventanas encendidas con un solo marco (1 pieza + 1 por ventana). `at` = centro, mirando a -Z.
local function windows(parent: Instance, at: CFrame, count: number, width: number, height: number)
	local step = width + 1.5
	Build.part(parent, Vector3.new(step * count + 1.2, height + 1.8, 0.7), at, FRAME, TRIM)
	for index = 1, count do
		local x = (index - (count + 1) / 2) * step
		Build.part(parent, Vector3.new(width, height, 1), at * CFrame.new(x, 0, 0), AMBER, GLOW)
	end
end

-- Chimenea alta con humo oscuro (2 piezas). `roof` = punto del tejado.
local function chimney(parent: Instance, roof: CFrame, tall: number)
	Build.part(parent, Vector3.new(5, tall, 5), roof * CFrame.new(0, tall / 2, 0), C.Cream, WALL)
	local cap = Build.part(parent, Vector3.new(6.6, 1.6, 6.6), roof * CFrame.new(0, tall, 0), C.StoneDark, STONE)
	Kit.smoke(cap, 3, rgb(70, 68, 76))
end

-- Humo que sale por arriba de una pieza.
function Kit.smoke(part: BasePart, size: number, color: Color3)
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Rate, puff.Speed, puff.Lifetime = 2, NumberRange.new(3, 5), NumberRange.new(3, 4.5)
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, size * 2.6) })
	puff.Color = ColorSequence.new(color)
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	puff.SpreadAngle = Vector2.new(9, 9)
	puff.Parent = part
end

export type HouseOptions = { Wall: Color3?, Accent: Color3?, Floors: number?, Width: number?, Depth: number? }

local LOWER, UPPER = 16, 14 -- alto de cada piso

-- Lo que comparten todas las casas: zócalo, entramado oscuro, piso alto con ventanas, techo casi plano con
-- vuelo, chimenea con humo y hiedra (unas 20 piezas con dos pisos). Devuelve la altura del tejado.
local function frame(model: Model, base: CFrame, w: number, d: number, floors: number, wall: Color3): number
	local walls = 1 + LOWER + (if floors > 1 then UPPER else 0)
	Build.part(model, Vector3.new(w + 3, 5, d + 3), base * CFrame.new(0, -1.5, 0), C.StoneDark, STONE)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			Build.post(model, 1.7, walls, base * CFrame.new(x * (w / 2 - 0.4), 0, z * (d / 2 - 0.4)), C.WoodDark, TRIM)
		end
	end
	if floors > 1 then
		Build.part(
			model,
			Vector3.new(w + 0.6, UPPER, d + 0.6),
			base * CFrame.new(0, 1 + LOWER + UPPER / 2, 0),
			wall:Lerp(C.White, 0.12),
			WALL
		)
		-- Cornisa entre pisos, con un vuelo que da sombra a la entrada
		Build.part(
			model,
			Vector3.new(w + 2.4, 1.1, d + 6),
			base * CFrame.new(0, 1 + LOWER, -1.8),
			C.WoodDark,
			{ Material = M.WoodPlanks, CanCollide = false }
		)
		windows(model, base * CFrame.new(0, 1.4 + LOWER + UPPER / 2, -d / 2 - 0.5), 5, w * 0.13, 7.6)
	end
	Build.part(model, Vector3.new(w + 7, 1.6, d + 7), base * CFrame.new(0, walls + 0.8, 0), C.WoodDark, PLANK)
	chimney(model, base * CFrame.new(w * 0.3, walls + 1.4, d * 0.2), 14)
	-- Hiedra en una esquina y en la chimenea
	local ivy = { Material = M.LeafyGrass, CanCollide = false, CastShadow = false } :: Build.Options
	Build.part(
		model,
		Vector3.new(4.6, 10, 1),
		base * CFrame.new(w / 2 - 1.6, walls - 5, -d / 2 - 0.6) * A(0, 0, 0.08),
		C.Leaf,
		ivy
	)
	Build.part(
		model,
		Vector3.new(1, 8, 7),
		base * CFrame.new(w / 2 + 0.6, walls - 4, d * 0.1) * A(0.1, 0, 0),
		C.Leaf:Lerp(C.Grass, 0.4),
		ivy
	)
	return walls + 1.6
end

-- Casa maciza de uno o dos pisos, para hacer bulto: no se entra. La puerta mira a -Z (20 o 27 piezas).
function Kit.house(parent: Instance, base: CFrame, options: HouseOptions): Model
	local model = Build.model(parent, "Casa")
	local w, d = options.Width or 42, options.Depth or 32
	local wall = options.Wall or C.Cream
	frame(model, base, w, d, options.Floors or 2, wall)
	Build.part(model, Vector3.new(w, LOWER, d), base * CFrame.new(0, 1 + LOWER / 2, 0), wall, WALL)
	local front = -d / 2
	Build.part(model, Vector3.new(8, 11.6, 0.8), base * CFrame.new(0, 6.6, front - 0.2), C.WoodDark, TRIM)
	Build.part(
		model,
		Vector3.new(6, 10, 1.2),
		base * CFrame.new(0, 6, front - 0.3),
		options.Accent or C.Roof,
		{ Material = M.WoodPlanks, CanCollide = false }
	)
	for _, side in { -1, 1 } do
		windows(model, base * CFrame.new(side * w * 0.32, 8.6, front - 0.3), 1, 7, 6)
	end
	return model
end

-- Tienda: un edificio de dos pisos con la planta baja abierta. Se entra andando, y dentro está el mostrador
-- (unas 55 piezas). Quien compra llega desde -Z. Devuelve el mostrador, el sitio de quien atiende y el centro
-- del tejado, por si lleva adorno.
function Kit.shop(parent: Instance, base: CFrame, name: string, color: Color3): (Model, BasePart, CFrame, CFrame)
	local model = Build.model(parent, "Tienda")
	local w, d = 44, 34
	local open, tall = 24, 11.5 -- hueco de la entrada
	local wall = C.Cream:Lerp(color, 0.1)
	local roof = frame(model, base, w, d, 2, wall)
	local front = -d / 2
	-- Planta baja: suelo, tres paredes y la fachada con el hueco
	Build.part(model, Vector3.new(w - 1, 0.5, d - 1), base * CFrame.new(0, 1.05, 0), C.WoodLight, PLANK)
	Build.part(model, Vector3.new(w, LOWER, 1.4), base * CFrame.new(0, 1 + LOWER / 2, d / 2 - 0.7), wall, WALL)
	for _, side in { -1, 1 } do
		Build.part(
			model,
			Vector3.new(1.4, LOWER, d),
			base * CFrame.new(side * (w / 2 - 0.7), 1 + LOWER / 2, 0),
			wall,
			WALL
		)
		local pier = (w - open) / 2
		Build.part(
			model,
			Vector3.new(pier, LOWER, 1.4),
			base * CFrame.new(side * (open + pier) / 2, 1 + LOWER / 2, front + 0.7),
			wall,
			WALL
		)
		windows(model, base * CFrame.new(side * (open + pier) / 2, 8.4, front - 0.2), 1, 5.4, 6)
	end
	Build.part(
		model,
		Vector3.new(open, LOWER - tall, 1.4),
		base * CFrame.new(0, 1 + (LOWER + tall) / 2, front + 0.7),
		wall,
		WALL
	)
	-- Letrero sobre la entrada y toldo
	local sign = base * CFrame.new(0, 1 + (LOWER + tall) / 2 - 0.2, front - 1)
	Build.part(model, Vector3.new(open + 9, 5.6, 0.9), sign, C.WoodDark, TRIM)
	local board = Build.part(model, Vector3.new(open + 7.6, 4.4, 1.3), sign, color:Lerp(C.Panel, 0.45), {
		Material = M.Wood,
		CanCollide = false,
		CastShadow = false,
	})
	Build.label(board, Enum.NormalId.Front, name, C.White)
	Build.part(
		model,
		Vector3.new(open + 3, 0.5, 6),
		base * CFrame.new(0, tall + 0.1, front - 3.4) * A(-0.3, 0, 0),
		color,
		{ Material = M.Fabric, CanCollide = false }
	)
	-- Dentro: mostrador, estantes con género y una lámpara
	local counter = Build.part(
		model,
		Vector3.new(18, 2.6, 3),
		base * CFrame.new(0, 2.6, front + 15),
		color:Lerp(C.WoodDark, 0.35),
		{ Name = "Mostrador", Material = M.WoodPlanks }
	)
	Build.part(
		model,
		Vector3.new(19, 0.6, 4),
		base * CFrame.new(0, 4.2, front + 15),
		C.WoodLight,
		{ Material = M.WoodPlanks, CastShadow = false }
	)
	for level = 0, 1 do
		Build.part(
			model,
			Vector3.new(30, 0.6, 3),
			base * CFrame.new(0, 6 + level * 4.6, d / 2 - 2.8),
			C.WoodDark,
			{ Material = M.WoodPlanks, CastShadow = false }
		)
		for index = 0, 2 do
			local tone = if (index + level) % 2 == 0 then color else C.Rope
			Build.part(
				model,
				Vector3.new(3.4 + index % 2, 2.6 - index * 0.3, 2),
				base * CFrame.new((index - 1) * 9.4 + level * 2, 7.6 - index * 0.15 + level * 4.6, d / 2 - 2.8),
				tone,
				{ Material = M.Wood, CanCollide = false, CastShadow = false }
			)
		end
	end
	ceilingLamp(model, base * CFrame.new(0, LOWER + 1, front + 11), 36)
	-- Remates de las vigas bajo el alero
	for index = 0, 5 do
		Build.part(
			model,
			Vector3.new(1.3, 1.3, 1.8),
			base * CFrame.new((index / 5 - 0.5) * (w - 4), roof - 2.6, front - 1),
			C.WoodDark,
			{ Material = M.Wood, CanCollide = false, CastShadow = false }
		)
	end
	return model, counter, base * CFrame.new(0, 1.3, front + 19.5), base * CFrame.new(-3, roof, 0)
end

-- Adorno gigante para el tejado de una tienda: se sabe qué vende desde el otro lado del canal (4 a 7
-- piezas). `roof` = centro del tejado, mirando a -Z como la fachada.
local EMBLEMS: { [string]: (Model, CFrame, Color3) -> () } = {
	-- Cañón
	armeria = function(model, at, color)
		local iron = { Material = M.Metal, CastShadow = true, CanCollide = false } :: Build.Options
		local tube = at * CFrame.new(0, 6.4, 1) * A(0.24, 0, 0)
		Build.part(model, Vector3.new(5, 5, 19), tube * CFrame.new(0, 0, -3), C.Iron, iron)
		Build.part(model, Vector3.new(6.2, 6.2, 2.4), tube * CFrame.new(0, 0, -12), C.Rust, iron)
		Build.part(model, Vector3.new(6, 6, 3), tube * CFrame.new(0, 0, 6), C.Rust, iron)
		for _, side in { -1, 1 } do
			for turn = 0, 1 do
				Build.part(
					model,
					Vector3.new(1.6 - turn * 0.1, 7, 7),
					at * CFrame.new(side * 3.7, 4, 1) * A(turn * math.pi / 4, 0, 0),
					color:Lerp(C.WoodDark, 0.4),
					TRIM
				)
			end
		end
	end,
	-- Corazón de bloques
	enfermeria = function(model, at, color)
		local soft = { Material = M.Fabric, CanCollide = false, CastShadow = true } :: Build.Options
		local red = color:Lerp(C.Red, 0.7)
		for _, side in { -1, 1 } do
			Build.part(model, Vector3.new(5.4, 3, 3.6), at * CFrame.new(side * 4.2, 14.4, 0), red, soft)
		end
		Build.part(model, Vector3.new(16.8, 5.4, 4), at * CFrame.new(0, 10.4, 0), red, soft)
		Build.part(model, Vector3.new(11, 3, 3.8), at * CFrame.new(0, 6.4, 0), red, soft)
		Build.part(model, Vector3.new(5, 3.2, 3.6), at * CFrame.new(0, 3.6, 0), red, soft)
		Build.part(model, Vector3.new(2.6, 2.6, 4.2), at * CFrame.new(-4.2, 11.4, 0), C.White, soft)
	end,
	-- Escudo
	blindajes = function(model, at, color)
		local metal = { Material = M.DiamondPlate, CanCollide = false, CastShadow = true } :: Build.Options
		Build.part(model, Vector3.new(14, 9, 2.4), at * CFrame.new(0, 11.5, 0), color, metal)
		for _, side in { -1, 1 } do
			Build.part(
				model,
				Vector3.new(2.4, 7, 7),
				at * CFrame.new(side * 3.5, 3.5, 0) * A(0, side * -QUARTER, 0) * A(math.pi, 0, 0),
				color,
				{ Material = M.DiamondPlate, Shape = Shape.Wedge, CanCollide = false, CastShadow = true }
			)
		end
		Build.part(model, Vector3.new(15.4, 1.8, 3), at * CFrame.new(0, 16, 0), C.Rust, IRON)
		Build.part(
			model,
			Vector3.new(4.4, 4.4, 3.4),
			at * CFrame.new(0, 10.6, 0) * A(0, 0, math.pi / 4),
			C.Yellow,
			IRON
		)
	end,
	-- Hélice
	astillero = function(model, at, color)
		local rusty = { Material = M.CorrodedMetal, CanCollide = false, CastShadow = true } :: Build.Options
		local hub = at * CFrame.new(0, 10, 0) * A(0, 0, 0.4)
		Build.post(model, 2, 9, at, C.Iron, IRON)
		Build.part(model, Vector3.new(4, 4, 4.4), hub * A(0, 0, math.pi / 4), C.Rust, rusty)
		for index = 0, 2 do
			Build.part(
				model,
				Vector3.new(6.4, 8, 1),
				hub * A(0, 0, index / 3 * TAU) * CFrame.new(0, 5.8, 0) * A(0, 0.5, 0),
				C.Rust:Lerp(color, 0.35),
				rusty
			)
		end
	end,
	-- Barril
	gasolinera = function(model, at, color)
		local barrel = at * CFrame.new(0, 0, 0)
		Build.column(model, 5.4, 15, barrel, color, { Material = M.CorrodedMetal, CanCollide = false })
		for _, y in { 0.4, 7, 13.6 } do
			Build.column(model, 5.8, 1.1, barrel * CFrame.new(0, y, 0), C.Iron, IRON)
		end
		Build.part(model, Vector3.new(1.8, 1.6, 1.8), barrel * CFrame.new(2.4, 15.8, 0), C.Yellow, IRON)
	end,
}

function Kit.emblem(parent: Instance, roof: CFrame, kind: string, color: Color3)
	local builder = EMBLEMS[kind]
	if builder then
		builder(Build.model(parent, "Adorno"), roof, color)
	end
end

-- Cartel colgado de un brazo de hierro, perpendicular a la fachada: se lee viniendo por la calle (4 piezas).
-- `corner` = punto de la pared, mirando hacia fuera (-Z).
function Kit.bracketSign(parent: Instance, corner: CFrame, text: string, color: Color3)
	Build.part(parent, Vector3.new(0.5, 0.5, 10), corner * CFrame.new(0, 0, -5), C.Iron, IRON)
	Build.part(parent, Vector3.new(0.4, 0.4, 5), corner * CFrame.new(0, -1.7, -1.9) * A(0.75, 0, 0), C.Iron, IRON)
	local middle = corner * CFrame.new(0, -3.6, -5.6)
	Build.part(parent, Vector3.new(0.7, 5.6, 8), middle, C.Maroon, TRIM)
	local panel = Build.part(parent, Vector3.new(1, 4.4, 6.8), middle, color:Lerp(C.Panel, 0.3), {
		CanCollide = false,
		CastShadow = false,
	})
	for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
		-- Una franja baja: así el texto no parte la palabra en dos líneas.
		local label = Build.label(panel, face, text, C.White)
		label.AnchorPoint, label.Position = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5)
		label.Size = UDim2.fromScale(1, 0.36)
	end
end

-- Altura entre pisos de las casas en las que se entra. Los bloques de relieve usan la misma, para que el
-- piso alto, el tejado y las cimas queden al mismo nivel.
Kit.STOREY = 14

export type Cabin = {
	Loot: { Vector3 }, -- sitios del suelo donde puede haber botín
	Door: Vector3, -- umbral de la planta baja, por fuera
	Exit: Vector3?, -- con dos pisos: umbral de la puerta de arriba, en la pared de atrás
	Roof: Vector3, -- centro del tejado, que se puede pisar
}

-- Casa en la que se entra a buscar botín. La puerta mira a -Z. Con dos pisos se sube por una rampa de dentro,
-- y arriba hay otra puerta detrás, a un piso del suelo, para enganchar un puente (17 o 31 piezas).
function Kit.cabin(parent: Instance, base: CFrame, floors: number, wall: Color3?): Cabin
	local model = Build.model(parent, "Cabana")
	local w, d, thick = 38, 30, 1.4
	local storey = Kit.STOREY
	local tone = wall or C.Cream
	local tall = storey - 2 -- de suelo a techo
	Build.part(model, Vector3.new(w + 3, 5, d + 3), base * CFrame.new(0, -1.5, 0), C.StoneDark, STONE)
	Build.part(model, Vector3.new(w - 1, 0.4, d - 1), base * CFrame.new(0, 1, 0), C.WoodLight, PLANK)

	-- Pared con un hueco de puerta de `gap` de ancho centrado en `x`
	local function doorway(at: CFrame, length: number, gap: number, x: number)
		local left, right = x - gap / 2 + length / 2, length / 2 - x - gap / 2
		local high = 9.6
		Build.part(model, Vector3.new(left, tall, thick), at * CFrame.new((left - length) / 2, tall / 2, 0), tone, WALL)
		Build.part(
			model,
			Vector3.new(right, tall, thick),
			at * CFrame.new((length - right) / 2, tall / 2, 0),
			tone,
			WALL
		)
		Build.part(model, Vector3.new(gap, tall - high, thick), at * CFrame.new(x, (tall + high) / 2, 0), tone, WALL)
		Build.part(
			model,
			Vector3.new(gap + 2.4, 1.2, thick + 0.8),
			at * CFrame.new(x, high + 0.4, 0),
			C.WoodDark,
			{ Material = M.Wood, CanCollide = false, CastShadow = false }
		)
	end
	local function sides(y: number)
		for _, side in { -1, 1 } do
			Build.part(
				model,
				Vector3.new(thick, tall, d),
				base * CFrame.new(side * (w - thick) / 2, y + tall / 2, 0),
				tone,
				WALL
			)
		end
	end

	-- Planta baja
	doorway(base * CFrame.new(0, 1, -(d - thick) / 2), w, 10, 0)
	sides(1)
	Build.part(model, Vector3.new(w, tall, thick), base * CFrame.new(0, 1 + tall / 2, (d - thick) / 2), tone, WALL)
	for _, side in { -1, 1 } do
		windows(model, base * CFrame.new(side * 12.4, 7.2, -d / 2 - 0.1), 1, 5.4, 5)
	end
	local loot = {
		(base * CFrame.new(11, 1.2, 7)).Position,
		(base * CFrame.new(3, 1.2, 9)).Position,
	}
	local exit: Vector3? = nil
	if floors > 1 then
		-- Rampa pegada a la pared izquierda, con su hueco en el piso de arriba
		local well, foot, head = 9, -12, 9
		local x = -w / 2 + thick + (well - thick) / 2
		local from, to = Vector3.new(x, 1.2, foot), Vector3.new(x, storey, head)
		local ramp = CFrame.lookAt(from, to)
		local run = (to - from).Magnitude
		Build.part(
			model,
			Vector3.new(well - 2, 1, run + 1),
			base * ramp * CFrame.new(0, -0.5, -run / 2),
			C.WoodDark:Lerp(C.Wood, 0.5),
			PLANK
		)
		local slab = { Material = M.WoodPlanks } :: Build.Options
		Build.part(
			model,
			Vector3.new(w + 1.4 - well, 1, d + 1.4),
			base * CFrame.new(well / 2, storey - 0.5, 0),
			C.WoodLight,
			slab
		)
		for _, strip in { { -d / 2 - 0.7, -4 }, { head, d / 2 + 0.7 } } do
			Build.part(
				model,
				Vector3.new(well, 1, strip[2] - strip[1]),
				base * CFrame.new(-(w + 1.4 - well) / 2, storey - 0.5, (strip[1] + strip[2]) / 2),
				C.WoodLight,
				slab
			)
		end
		Build.part(
			model,
			Vector3.new(w, tall, thick),
			base * CFrame.new(0, storey + tall / 2, -(d - thick) / 2),
			tone,
			WALL
		)
		sides(storey)
		local door = 8
		doorway(base * CFrame.new(0, storey, (d - thick) / 2), w, 9, door)
		windows(model, base * CFrame.new(0, storey + 6.4, -d / 2 - 0.1), 3, 6, 5.4)
		table.insert(loot, (base * CFrame.new(12, storey, -8)).Position)
		table.insert(loot, (base * CFrame.new(1, storey, -8)).Position)
		exit = (base * CFrame.new(door, storey, d / 2)).Position
	else
		-- Mesa y arcón, para que no esté vacía
		Build.part(model, Vector3.new(8, 0.6, 5), base * CFrame.new(-11, 4.4, 8), C.WoodDark, PLANK)
		Build.part(model, Vector3.new(6, 3, 3), base * CFrame.new(-11, 2.6, 8), C.Wood, PLANK)
	end
	for floor = 1, floors do
		ceilingLamp(model, base * CFrame.new(0, floor * storey - 1, 0), 28)
	end
	local top = (floors - 1) * storey + storey
	Build.part(model, Vector3.new(w + 5, 2, d + 5), base * CFrame.new(0, top - 1, 0), C.WoodDark, PLANK)
	for _, side in { -1, 1 } do
		for _, z in { -1, 1 } do
			Build.post(
				model,
				1.7,
				top - 1.9,
				base * CFrame.new(side * (w / 2 - 0.3), 0, z * (d / 2 - 0.3)),
				C.WoodDark,
				TRIM
			)
		end
	end
	return {
		Loot = loot,
		Door = (base * CFrame.new(0, 1, -d / 2)).Position,
		Exit = exit,
		Roof = (base * CFrame.new(0, top, 0)).Position,
	}
end

-- Farola de 4 personajes de alto: poste negro y linterna cálida arriba (5 piezas). Devuelve su punta.
function Kit.lamp(parent: Instance, base: Vector3): Vector3
	local cf = CFrame.new(base)
	Build.post(parent, 1.9, 3, cf * CFrame.new(0, -0.6, 0), C.Iron, { Material = M.Metal })
	Build.post(parent, 0.9, 15, cf * CFrame.new(0, -0.6, 0), C.Iron, { Material = M.Metal })
	Build.part(parent, Vector3.new(2.6, 0.6, 2.6), cf * CFrame.new(0, 14.4, 0), C.Iron, IRON)
	Build.part(parent, Vector3.new(2.2, 3.2, 2.2), cf * CFrame.new(0, 16.2, 0), CANDLE, GLOW)
	Build.part(parent, Vector3.new(3.2, 0.8, 3.2), cf * CFrame.new(0, 18.2, 0), C.Iron, IRON)
	Build.part(parent, Vector3.new(1.3, 1.2, 1.3), cf * CFrame.new(0, 19.1, 0), C.Iron, IRON)
	return base + UP * 19.4
end

-- Tablón granate con bombillas (unas 20 piezas). Se lee desde -Z. `lift` = del suelo al papel. Devuelve el papel, para
-- escribir en él, y, con `header`, también la placa de encima, para el título.
function Kit.board(
	parent: Instance,
	base: CFrame,
	width: number,
	height: number,
	lift: number,
	header: boolean?
): (Part, Part?)
	local model = Build.model(parent, "Tablon")
	local edge = math.clamp(height * 0.13, 2, 3.2) -- marco
	local crest = if header then 6 else 0
	local size = Vector3.new(width + edge * 2, height + edge * 2 + crest, 1.6)
	local middle = base * CFrame.new(0, lift - edge + size.Y / 2, 0)
	for _, side in { -1, 1 } do
		local post = base * CFrame.new(side * (width / 2 + edge * 0.3), -1, 1.4)
		local tall = lift - edge + size.Y + 2
		Build.post(model, 2.4, tall, post, C.Maroon, TIMBER)
		Build.post(model, 3.2, 1.6, post * CFrame.new(0, tall, 0), C.Rust, { Material = M.CorrodedMetal })
	end
	Build.part(model, size, middle, C.Maroon, TIMBER)
	local function bulb(x: number, y: number)
		Build.part(
			model,
			Vector3.new(edge * 0.43, edge * 0.43, 0.8),
			middle * CFrame.new(x, y, -1) * A(0, 0, math.pi / 4),
			rgb(212, 108, 62),
			GLOW
		)
	end
	for _, side in { -1, 1 } do
		for index = 0, 4 do
			bulb((index / 4 - 0.5) * (size.X - edge), side * (size.Y - edge) / 2)
		end
		for index = 1, 2 do
			bulb(side * (size.X - edge) / 2, (index / 3 - 0.5) * (size.Y - edge))
		end
	end
	local flat = { CanCollide = false, CastShadow = false } :: Build.Options
	local paper = base * CFrame.new(0, lift + height / 2, -0.9)
	local plate = if header
		then Build.part(
			model,
			Vector3.new(width * 0.72, crest - 0.4, 0.6),
			paper * CFrame.new(0, (height + crest) / 2, 0),
			C.Panel,
			flat
		)
		else nil
	return Build.part(model, Vector3.new(width, height, 0.6), paper, C.White, flat), plate
end

-- Letrero de madera a la altura de la vista, con marco (3 piezas).
function Kit.sign(parent: Instance, base: CFrame, text: string): BasePart
	Build.post(parent, 1.1, 9, base * CFrame.new(0, -1, 0.4), C.WoodDark, TIMBER)
	Build.part(parent, Vector3.new(17.4, 7.2, 0.8), base * CFrame.new(0, 10, 0), C.Wood, TIMBER)
	local board =
		Build.part(parent, Vector3.new(16, 5.8, 1.2), base * CFrame.new(0, 10, 0), C.Panel, { CastShadow = false })
	Build.label(board, Enum.NormalId.Front, text, C.White)
	Build.label(board, Enum.NormalId.Back, text, C.White)
	return board
end

-- Arco de entrada: dos postes, un travesaño y el cartel colgado (7 piezas).
function Kit.arch(parent: Instance, base: CFrame, width: number, front: string, back: string)
	for _, side in { -1, 1 } do
		Build.post(parent, 1.8, 27, base * CFrame.new(side * width / 2, -2, 0), C.WoodDark, TIMBER)
	end
	Build.part(parent, Vector3.new(width + 9, 1.8, 2.2), base * CFrame.new(0, 24.6, 0), C.WoodDark, TIMBER)
	local _, panel = Kit.hangingSign(parent, base * CFrame.new(0, 23.7, 0), width * 0.78, 6.4, 2, front)
	Build.label(panel, Enum.NormalId.Back, back, C.White)
end

-- Cuerda con banderines grandes entre dos puntos (1 pieza + 1 cada 9 studs).
function Kit.flags(parent: Instance, from: Vector3, to: Vector3)
	Build.beam(parent, from, to, 0.3, 0.3, C.Rope, SOFT)
	local along = (to - from).Unit
	local count = math.max(2, math.floor((to - from).Magnitude / 9))
	for index = 1, count do
		local spot = from:Lerp(to, (index - 0.5) / count) - UP * 1.9
		Build.part(
			parent,
			Vector3.new(0.3, 3.8, 4),
			CFrame.lookAlong(spot, along) * A(math.pi, 0, 0),
			Build.Festive[(index - 1) % #Build.Festive + 1],
			{ Material = M.Fabric, CanCollide = false, Shape = Shape.Wedge, CastShadow = false }
		)
	end
end

function Kit.post(parent: Instance, base: Vector3, height: number): Vector3
	Build.post(parent, 1.3, height + 2, CFrame.new(base - UP * 2), C.WoodDark, TIMBER)
	return base + UP * (height - 0.6)
end

-- Puesto con toldo a rayas, de adorno (14 piezas). Se atiende hacia -Z. Devuelve el sitio de quien atiende.
function Kit.stall(parent: Instance, base: CFrame, name: string, color: Color3): CFrame
	local model = Build.model(parent, "Puesto")
	local w, d, tall = 30, 20, 18
	Build.part(model, Vector3.new(w, 1.4, d), base * CFrame.new(0, 0.2, 0), C.WoodLight, PLANK)
	Build.part(
		model,
		Vector3.new(w - 2, tall, 1.2),
		base * CFrame.new(0, tall / 2, d / 2 - 1),
		C.Cream:Lerp(color, 0.2),
		PLANK
	)
	for _, x in { -1, 1 } do
		Build.post(model, 1.4, tall, base * CFrame.new(x * (w / 2 - 1), 0, -d / 2 + 1), C.WoodDark, TIMBER)
	end
	Build.part(model, Vector3.new(w - 6, 3.8, 3), base * CFrame.new(0, 2.4, -d / 2 + 4.5), color, PLANK)
	Build.part(
		model,
		Vector3.new(w - 5, 0.7, 4),
		base * CFrame.new(0, 4.6, -d / 2 + 4.5),
		C.WoodLight,
		{ Material = M.WoodPlanks, CastShadow = false }
	)
	local stripes = 5
	for index = 0, stripes - 1 do
		Build.part(
			model,
			Vector3.new((w + 3) / stripes, 0.8, d + 5),
			base * CFrame.new((index - (stripes - 1) / 2) * (w + 3) / stripes, tall + 1, -1.2) * A(-0.12, 0, 0),
			if index % 2 == 0 then color else C.Cream,
			{ Material = M.Fabric, CanCollide = false, CastShadow = true }
		)
	end
	local sign =
		Build.part(model, Vector3.new(w - 2, 6.4, 1), base * CFrame.new(0, tall + 5.6, -d / 2 + 1), C.WoodDark, TRIM)
	Build.label(sign, Enum.NormalId.Front, name, C.White)
	return base * CFrame.new(0, 0.9, 1)
end

-- Alguien de las islas, de pie en `base`. Aquí solo va lo que importa al servidor: dónde está, con quién se
-- choca y su nombre. Cómo es y cómo se mueve lo pone el cliente (View/NpcModels y View/NpcView).
-- Los rayos lo atraviesan: ni los bichos se le suben encima ni tapa los disparos.
function Kit.npc(parent: Instance, base: CFrame, name: string): Part
	local mark = Build.part(parent, Vector3.new(2.6, 5.2, 1.6), base * CFrame.new(0, 2.6, 0), C.White, {
		Name = name,
		Transparency = 1,
		CanQuery = false,
		CastShadow = false,
	})
	mark:SetAttribute("Npc", name)
	mark:AddTag("Npc")
	Build.billboard(mark, name, UDim2.new(2.2, 60, 0.36, 10), Vector3.new(0, 4.9, 0), 60)
	return mark
end

-- Barcaza amarrada, solo para verla: la silueta del barco de verdad (World/BoatModel) con pocas piezas (16).
-- `cf` = a ras del agua, con la proa hacia -Z. Con scale = 1 mide lo mismo que el barco.
function Kit.barge(parent: Instance, cf: CFrame, scale: number, color: Color3): Model
	local model = Build.model(parent, "Barcaza")
	local s = scale
	local function piece(size: Vector3, at: CFrame, tone: Color3, options: Build.Options?)
		return Build.part(model, size * s, cf * (CFrame.new(at.Position * s) * at.Rotation), tone, options)
	end
	piece(Vector3.new(44, 7, 103), CFrame.new(0, 0.9, 13.5), C.Wood, PLANK)
	piece(Vector3.new(30, 7, 27), CFrame.new(0, 0.9, -51.4), C.Wood, PLANK)
	piece(Vector3.new(128, 0.4, 41), CFrame.new(0, 4.5, 0.4) * A(0, QUARTER, 0), C.Plank, PLANK)
	for _, side in { -1, 1 } do
		piece(
			Vector3.new(7, 7, 24),
			CFrame.new(side * 18.5, 0.9, -50) * A(0, 0, side * -QUARTER),
			C.Wood,
			{ Material = M.WoodPlanks, Shape = Shape.Wedge }
		)
		piece(Vector3.new(1.4, 2.4, 103), CFrame.new(side * 21.3, 5.6, 13.5), C.WoodDark, TIMBER)
	end
	piece(Vector3.new(44, 2.4, 1.4), CFrame.new(0, 5.6, 64.3), C.WoodDark, TIMBER)
	piece(Vector3.new(30, 2.4, 1.4), CFrame.new(0, 5.6, -64.2), C.WoodDark, TIMBER)
	piece(Vector3.new(44.3, 1.2, 103.3), CFrame.new(0, 2.6, 13.5), color, TRIM)
	-- Timón, silla y caldera
	piece(Vector3.new(7, 7, 0.7), CFrame.new(0, 8.6, 31), C.WoodDark, TRIM)
	piece(Vector3.new(2.6, 4, 2.6), CFrame.new(0, 6.4, 38), C.White, SOFT)
	piece(Vector3.new(10, 6.4, 8), CFrame.new(0, 8, 52), C.StoneDark, { Material = M.Cobblestone })
	piece(Vector3.new(1.6, 12, 1.6), CFrame.new(3, 16, 53) * A(0, 0, -0.06), C.Rust, { Material = M.CorrodedMetal })
	return model
end

-- Cosas que te lanzan ------------------------------------------------------------------------------

-- Velocidad horizontal para que un rebote de `power` desde `from` caiga en `target` sin tocar nada.
function Kit.aim(from: Vector3, power: number, target: Vector3): Vector3
	local rise = power / Workspace.Gravity
	local drop = math.max(from.Y + power * rise / 2 - target.Y, 0)
	local duration = rise + math.sqrt(2 * drop / (Workspace.Gravity + MovementConfig.FallGravity))
	local drag = MovementConfig.FlingDrag
	local offset = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
	return offset * drag / (1 - math.exp(-drag * duration))
end

-- Fuerza justa para llegar a `target` pasando unos studs por encima.
function Kit.powerFor(from: Vector3, target: Vector3): number
	return math.sqrt(2 * Workspace.Gravity * (math.max(target.Y - from.Y, 0) + 13))
end

-- Plancha de ocho lados: hace de disco sin ser redonda (7 piezas). `base` = centro de la cara de abajo;
-- `radius` = del centro a cada lado. La primera pieza de la lista es la del centro.
local function plate(
	parent: Instance,
	base: CFrame,
	radius: number,
	height: number,
	color: Color3,
	options: Build.Options
): { Part }
	local cut = radius * (2 - math.sqrt(2))
	local side = (radius - cut) * 2
	local middle = base * CFrame.new(0, height / 2, 0)
	local parts = { Build.part(parent, Vector3.new(side, height, radius * 2), middle, color, options) }
	for _, x in { -1, 1 } do
		local wing = middle * CFrame.new(x * (side + cut) / 2, 0, 0)
		table.insert(parts, Build.part(parent, Vector3.new(cut, height, side), wing, color, options))
		for _, z in { -1, 1 } do
			local corner = middle * CFrame.new(x * side / 2, 0, z * side / 2)
			table.insert(parts, triangle(parent, corner, x * cut, z * cut, height, color, options))
		end
	end
	return parts
end
Kit.plate = plate

-- Hongo trampolín: te lanza hacia arriba y, si hay `target`, justo hasta ahí (8 piezas).
function Kit.mushroom(parent: Instance, base: Vector3, radius: number, color: Color3, target: Vector3): Model
	local model = Build.model(parent, "HongoRebote")
	local height = radius * 0.8
	local top = base + UP * (height + radius * 0.55)
	local power = Kit.powerFor(top, target)
	local direction = Kit.aim(top, power, target)
	Build.post(model, radius * 0.8, height + 3, CFrame.new(base - UP * 3), C.Cream, TIMBER)
	for index = 0, 1 do
		local caps = plate(
			model,
			CFrame.new(base + UP * (height + index * radius * 0.25)) * A(0, index * 0.4, 0),
			radius * (1 - index * 0.24),
			radius * 0.36,
			color:Lerp(C.White, index * 0.14),
			{ Name = "Sombrero", Material = M.Fabric }
		)
		for _, cap in caps do
			cap:SetAttribute("Bounce", power)
			cap:SetAttribute("BounceDir", direction)
		end
	end
	for index = 0, 2 do
		local angle = index / 3 * TAU
		Build.part(
			model,
			Vector3.one * radius * 0.34,
			CFrame.new(
				base
					+ Vector3.new(
						math.cos(angle) * radius * 0.5,
						height + radius * 0.56,
						math.sin(angle) * radius * 0.5
					)
			) * A(0, angle, 0.2),
			C.White,
			SOFT
		)
	end
	return model
end

-- Géiser: un charco que te dispara hasta `target` (6 piezas).
function Kit.geyser(parent: Instance, base: Vector3, target: Vector3)
	local from = base + UP * 0.7
	local power = Kit.powerFor(from, target)
	for index = 0, 3 do
		local angle = index / 4 * TAU
		Build.part(
			parent,
			Vector3.new(5, 4, 4),
			CFrame.new(base + Vector3.new(math.cos(angle) * 6.6, 0, math.sin(angle) * 6.6)) * A(0.2, -angle, 0.3),
			C.StoneDark,
			STONE
		)
	end
	local pools = plate(parent, CFrame.new(base - UP * 0.3), 5.4, 1, rgb(120, 190, 210), {
		Material = M.Neon,
		Name = "Geiser",
		CastShadow = false,
	})
	for _, pool in pools do
		pool:SetAttribute("Bounce", power)
		pool:SetAttribute("BounceDir", Kit.aim(from, power, target))
	end
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Rate, steam.Speed = 8, NumberRange.new(24, 38)
	steam.Lifetime = NumberRange.new(0.8, 1.3)
	steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) })
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	steam.EmissionDirection = Enum.NormalId.Top
	steam.SpreadAngle = Vector2.new(8, 8)
	steam.Parent = pools[1]
end

-- La lava quema... y del susto sales volando.
local LAVA = rgb(226, 92, 30)
local function hot(part: BasePart)
	part.Name = "Lava"
	part:SetAttribute("Bounce", 74)
	part:SetAttribute("Hazard", 12)
end

function Kit.lavaPool(parent: Instance, position: Vector3, radius: number)
	for _, part in plate(parent, CFrame.new(position), radius, 1, LAVA, { Material = M.Neon, CastShadow = false }) do
		hot(part)
	end
end

-- Río de lava: una franja entre dos puntos.
function Kit.lavaRiver(parent: Instance, from: Vector3, to: Vector3, width: number)
	hot(Build.beam(parent, from, to, width, 2.4, LAVA, { Material = M.Neon, CastShadow = false }))
end

-- Adornos gigantes y graciosos: puntos de referencia -------------------------------------------------

-- Pato de hule con gorra de capitana, todo aristas: 9 personajes de alto con scale = 1 (17 piezas).
function Kit.duck(parent: Instance, base: CFrame, scale: number): Model
	local s = scale
	local model = Build.model(parent, "PatoGigante")
	local yellow, navy = rgb(226, 184, 58), rgb(44, 56, 84)
	local rubber = { Material = M.SmoothPlastic, CastShadow = true } :: Build.Options
	local function piece(size: Vector3, at: CFrame, color: Color3, shape: Enum.PartType?, solid: boolean?)
		Build.part(model, size * s, base * (CFrame.new(at.Position * s) * at.Rotation), color, {
			Material = M.SmoothPlastic,
			Shape = shape,
			CanCollide = solid == true,
			CastShadow = solid == true,
		})
	end
	Build.part(model, Vector3.new(22, 15, 26) * s, base * CFrame.new(0, 8.5 * s, 2 * s), yellow, rubber)
	piece(Vector3.new(18, 6, 22), CFrame.new(0, 18.4, 1), yellow:Lerp(C.White, 0.06), nil, true)
	-- Pecho en cuña y cola levantada
	piece(Vector3.new(22, 15, 7), CFrame.new(0, 8.5, -14.4) * A(0, 0, math.pi), yellow, Shape.Wedge, true)
	piece(Vector3.new(13, 10, 11), CFrame.new(0, 15.6, 19) * A(-0.5, math.pi, 0), yellow, Shape.Wedge)
	for _, side in { -1, 1 } do
		piece(
			Vector3.new(2.6, 9, 18),
			CFrame.new(side * 12, 11, 4) * A(math.pi - 0.15, 0, 0),
			yellow:Lerp(C.Orange, 0.3),
			Shape.Wedge
		)
	end
	-- Cabeza, pico y ojos
	local head = CFrame.new(0, 29, -6)
	piece(Vector3.new(15, 15, 14), head, yellow, nil, true)
	piece(Vector3.new(10, 2.2, 8), head * CFrame.new(0, -1.6, -10.4) * A(0.08, 0, 0), C.Orange)
	piece(Vector3.new(8.6, 1.6, 6.4), head * CFrame.new(0, -3.6, -9.6) * A(-0.12, 0, 0), C.Orange:Lerp(C.Red, 0.35))
	for _, side in { -1, 1 } do
		piece(Vector3.new(3, 4, 0.8), head * CFrame.new(side * 4.4, 3, -7.1), rgb(30, 30, 40))
		piece(Vector3.new(1.1, 1.2, 0.9), head * CFrame.new(side * 3.8, 4, -7.2), C.White)
	end
	-- Gorra
	piece(Vector3.new(16.4, 2, 15.4), head * CFrame.new(0, 8, 0), navy)
	piece(Vector3.new(17.6, 4, 16.6), head * CFrame.new(0, 11, 0.6) * A(0.05, 0, 0), C.White)
	piece(Vector3.new(12, 0.9, 6), head * CFrame.new(0, 7.4, -9.6) * A(-0.16, 0, 0), navy)
	piece(Vector3.new(2.6, 2.6, 0.8), head * CFrame.new(0, 10.6, -7.9) * A(0, 0, math.pi / 4), C.Yellow)
	return model
end

-- Ancla dorada clavada en el suelo, 9 personajes de alto (10 piezas).
function Kit.anchor(parent: Instance, base: CFrame, scale: number, color: Color3): Model
	local s = scale
	local model = Build.model(parent, "AnclaGigante")
	local metal = { Material = M.Metal, CastShadow = true } :: Build.Options
	Build.post(model, 3.6 * s, 42 * s, base * CFrame.new(0, 1 * s, 0), color, metal)
	Build.part(model, Vector3.new(24, 3.4, 3) * s, base * CFrame.new(0, 34 * s, 0), color, metal)
	-- Argolla en rombo
	local ring = base * CFrame.new(0, 47 * s, 0) * A(0, 0, math.pi / 4)
	for index = 0, 3 do
		Build.part(
			model,
			Vector3.new(9.4, 2.2, 2.4) * s,
			ring * A(0, 0, index * QUARTER) * CFrame.new(0, 3.6 * s, 0),
			color:Lerp(C.White, 0.12),
			metal
		)
	end
	for _, side in { -1, 1 } do
		local arm = base * CFrame.new(side * 1.4 * s, 2 * s, 0) * A(0, 0, -side * 0.98)
		Build.part(model, Vector3.new(4, 19, 3.4) * s, arm * CFrame.new(0, 9 * s, 0), color, metal)
		Build.part(
			model,
			Vector3.new(3.8, 10, 9) * s,
			arm * CFrame.new(side * 1.4 * s, 20 * s, 0) * A(0, side * QUARTER, 0),
			color,
			{ Material = M.Metal, Shape = Shape.Wedge, CastShadow = true }
		)
	end
	return model
end

-- Gaviota posada: a su tamaño (scale = 1, casi un personaje) o gigante (9 piezas).
function Kit.gull(parent: Instance, base: CFrame, scale: number): Model
	local model = Build.model(parent, "Gaviota")
	local s = scale
	local gray = rgb(134, 140, 156)
	local function piece(size: Vector3, at: CFrame, color: Color3, shape: Enum.PartType?)
		Build.part(model, size * s, base * (CFrame.new(at.Position * s) * at.Rotation), color, {
			Material = M.SmoothPlastic,
			Shape = shape,
			CanCollide = false,
			CastShadow = s > 2,
		})
	end
	for _, side in { -1, 1 } do
		piece(Vector3.new(0.18, 1.1, 0.18), CFrame.new(side * 0.4, 0.55, 0), C.Yellow)
		piece(Vector3.new(0.3, 1.2, 2.7), CFrame.new(side * 0.85, 1.95, 0.55) * A(0.12, side * -0.08, 0), gray)
	end
	piece(Vector3.new(1.5, 1.4, 2.4), CFrame.new(0, 1.7, 0) * A(0.14, 0, 0), C.White)
	piece(Vector3.new(1.1, 0.7, 1.7), CFrame.new(0, 1.9, 1.9) * A(math.pi - 0.1, 0, 0), rgb(50, 52, 62), Shape.Wedge)
	piece(Vector3.new(0.95, 1.7, 0.95), CFrame.new(0, 2.8, -0.9) * A(-0.2, 0, 0), C.White)
	piece(Vector3.new(1, 0.9, 1.15), CFrame.new(0, 3.7, -1.15), C.White)
	piece(Vector3.new(0.4, 0.35, 1.1), CFrame.new(0, 3.55, -2.15), C.Yellow)
	return model
end

-- Hongo gigante de adorno: da sombra a media isla (8 piezas).
function Kit.bigMushroom(parent: Instance, base: Vector3, scale: number, color: Color3): Model
	local s = scale
	local model = Build.model(parent, "HongoGigante")
	local cloth = { Material = M.Fabric, CastShadow = true } :: Build.Options
	Build.post(model, 10.5 * s, 52 * s, CFrame.new(base - UP * 4), C.Cream, { Material = M.Wood, CastShadow = true })
	plate(model, CFrame.new(base + UP * 47 * s), 30 * s, 7 * s, color, cloth)
	plate(
		model,
		CFrame.new(base + UP * 54 * s) * A(0, 0.4, 0),
		21 * s,
		6 * s,
		color:Lerp(C.White, 0.1),
		{ Material = M.Fabric, CanCollide = false }
	)
	for index = 0, 2 do
		local angle = index / 3 * TAU + 0.5
		Build.part(
			model,
			Vector3.new(8, 1.6, 8) * s,
			CFrame.new(base + Vector3.new(math.cos(angle) * 11, 60, math.sin(angle) * 11) * s) * A(0, angle, 0),
			C.White,
			SOFT
		)
	end
	return model
end

-- Telarañas ----------------------------------------------------------------------------------------

local SILK = rgb(196, 200, 206)

-- Telaraña: tres hilos que se cruzan y dos anillos de seis lados (15 piezas). `at` = su centro, de cara a
-- Z. Es solo adorno: ni choca, ni para los tiros, ni estorba a la cámara. `rings` = más anillos en las grandes.
function Kit.web(parent: Instance, at: CFrame, radius: number, rings: number?): Model
	local model = Build.model(parent, "Telarana")
	local thick = math.clamp(radius * 0.022, 0.22, 0.55)
	local silk = { Material = M.SmoothPlastic, CanCollide = false, CastShadow = false } :: Build.Options
	for index = 0, 2 do
		local thread = at * A(0, 0, index / 6 * TAU)
		Build.part(model, Vector3.new(radius * 2, thick, thick), thread, SILK, silk)
	end
	local count = rings or 2
	for ring = 1, count do
		-- En un hexágono, cada lado mide lo mismo que del centro a la esquina.
		local side = radius * (0.2 + 0.62 * ring / count)
		for index = 0, 5 do
			local middle = at * A(0, 0, index / 6 * TAU) * CFrame.new(0, side * 0.866, 0)
			Build.part(model, Vector3.new(side, thick * 0.8, thick * 0.8), middle, SILK, silk)
		end
	end
	return model
end

-- Reparto ------------------------------------------------------------------------------------------

export type Zone = { X: number, Z: number, R: number }

-- ¿Sigue el suelo a la misma altura alrededor? Así nada queda colgando del borde de un escalón.
local function level(x: number, y: number, z: number): boolean
	for turn = 0, 3 do
		local side = turn * QUARTER
		local near = Build.groundY(x + math.cos(side) * 4, z + math.sin(side) * 4)
		if not near or math.abs(near - y) > 2.6 then
			return false
		end
	end
	return true
end

-- Siembra `count` sitios al azar (siempre los mismos: depende de la semilla) en un círculo, lejos de
-- `avoid` y separados entre sí `gap` studs. `place` recibe el punto del suelo.
function Kit.scatter(
	center: Vector3,
	radius: number,
	seed: number,
	count: number,
	gap: number,
	avoid: { Zone },
	place: (Vector3, Random) -> ()
)
	local rng = Random.new(seed)
	local taken = table.clone(avoid)
	local placed = 0
	for _ = 1, count * 6 do
		if placed >= count then
			break
		end
		local angle, distance = rng:NextNumber(0, TAU), math.sqrt(rng:NextNumber()) * radius
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		local free = true
		for _, zone in taken do
			if (x - zone.X) ^ 2 + (z - zone.Z) ^ 2 < zone.R * zone.R then
				free = false
				break
			end
		end
		if free then
			local y = Build.groundY(center.X + x, center.Z + z, true)
			if y and y > 2 and level(center.X + x, y, center.Z + z) then
				placed += 1
				table.insert(taken, { X = x, Z = z, R = gap })
				place(Vector3.new(center.X + x, y, center.Z + z), rng)
			end
		end
	end
end

return Kit
