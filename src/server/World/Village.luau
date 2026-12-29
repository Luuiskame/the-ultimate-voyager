--!strict
-- El pueblo: las piezas de las islas que siguen el estilo del lobby (docs/estilo.md). Cal y madera oscura, tejados de
-- pizarra en hileras, ventanas de ámbar, hiedra, faroles de hierro y todo un poco torcido, hecho a mano y con restos de
-- barcos. Lo usan todas las islas, casi siempre a través de World/Islands/Layout.
--
-- Al lado de cada función está lo que cuesta en piezas. Las medidas y los tonos salen de blender/base.py y de
-- blender/datos/tonos.json, ya corregidos para Roblox.
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.Kit)

local rgb = Color3.fromRGB
local at, A = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local TAU, QUARTER = math.pi * 2, math.pi / 2
local M = Enum.Material
local Shape = Enum.PartType

local Tones = {
	-- Paredes de cal: la crema del lobby y sus vecinas
	Walls = {
		rgb(211, 197, 163),
		rgb(205, 180, 150),
		rgb(188, 194, 188),
		rgb(214, 205, 182),
		rgb(196, 176, 158),
	},
	Timber = rgb(74, 55, 47),
	Wood = rgb(108, 80, 62),
	Pale = rgb(140, 114, 88),
	Crate = rgb(186, 164, 122),
	Stone = rgb(110, 124, 146),
	StoneDark = rgb(88, 102, 124),
	Slab = rgb(87, 97, 122),
	Sill = rgb(92, 107, 128),
	Roof = { rgb(62, 86, 104), rgb(52, 73, 90), rgb(72, 99, 119) },
	Iron = rgb(36, 40, 47),
	Gold = rgb(217, 164, 65),
	Cream = rgb(239, 230, 207),
	Maroon = rgb(92, 34, 46),
	Teal = rgb(60, 116, 120),
	Red = rgb(166, 62, 58),
	Mustard = rgb(214, 172, 74),
	Navy = rgb(42, 58, 78),
	Rope = rgb(172, 146, 104),
	Grass = rgb(63, 127, 72),
	Ivy = rgb(47, 94, 67),
	IvyLight = rgb(65, 116, 74),
	Clay = rgb(154, 106, 80),
	Ink = rgb(28, 26, 30),
	-- Lo que brilla. El Neon se ve mucho más claro que su color: estos dan el ámbar del lobby.
	Pane = rgb(148, 105, 47),
	Lamp = rgb(160, 108, 52),
	Ember = rgb(158, 86, 34), -- naranja: esto quema
}

local Village = {}
Village.Tones = Tones

local WALL = { Material = M.Plaster } :: Build.Options
local STONE = { Material = M.Slate } :: Build.Options
local FLAT = { Material = M.Slate, CastShadow = false } :: Build.Options
local SLATE = { Material = M.Slate, CanCollide = false, CastShadow = true } :: Build.Options
local PLANK = { Material = M.WoodPlanks } :: Build.Options
local BOARD = { Material = M.WoodPlanks, CanCollide = false } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local LEAF = { Material = M.Grass, CanCollide = false, CastShadow = false } :: Build.Options
-- Lona y ropa. De cerca, Fabric parece arpillera: solo para lo grande que se ve de lejos (los toldos).
local CLOTH = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local AWNING = { Material = M.Fabric, CanCollide = false, CastShadow = true } :: Build.Options
local GLOW = { Material = M.Neon, CanCollide = false, CastShadow = false } :: Build.Options
local CLAY = { Material = M.Slate, CanCollide = false } :: Build.Options

-- De qué es el relieve de una isla: su piedra, clara y oscura, y lo que tiene encima.
export type Skin = { Stone: Color3, Dark: Color3, Top: Color3, Cover: Enum.Material, Ivy: boolean }

Village.Skins = {
	Meadow = { Stone = Tones.Stone, Dark = Tones.StoneDark, Top = Tones.Grass, Cover = M.Grass, Ivy = true } :: Skin,
	-- Volcanes: roca quemada y ceniza
	Ash = {
		Stone = rgb(86, 80, 92),
		Dark = rgb(66, 60, 72),
		Top = rgb(98, 88, 88),
		Cover = M.Ground,
		Ivy = false,
	} :: Skin,
	-- Sitios tristes: pizarra oscura y hierba apagada
	Gloom = {
		Stone = rgb(92, 98, 120),
		Dark = rgb(72, 78, 100),
		Top = rgb(74, 98, 82),
		Cover = M.Grass,
		Ivy = true,
	} :: Skin,
	-- Playas altas: piedra tostada y arena
	Dune = {
		Stone = rgb(132, 118, 108),
		Dark = rgb(108, 98, 98),
		Top = rgb(172, 154, 120),
		Cover = M.Sand,
		Ivy = false,
	} :: Skin,
}

-- Formas ----------------------------------------------------------------------------------------------------

-- Tabla en el plano de una pared: `face` es un punto de ella, mirando a -Z; los extremos, en sus X e Y.
function Village.strut(parent: Instance, face: CFrame, x1: number, y1: number, x2: number, y2: number, wide: number)
	local dx, dy = x2 - x1, y2 - y1
	Build.part(
		parent,
		v3(math.sqrt(dx * dx + dy * dy), wide, 0.7),
		face * at((x1 + x2) / 2, (y1 + y2) / 2, 0) * A(0, 0, math.atan2(dy, dx)),
		Tones.Timber,
		TRIM
	)
end

-- Desván macizo, de sección triangular (2 piezas). `frame` = centro de su base; el pico corre a lo largo de Z.
local function attic(
	parent: Instance,
	frame: CFrame,
	span: number,
	rise: number,
	depth: number,
	tone: Color3,
	options: Build.Options
)
	local o = table.clone(options)
	o.Shape = Shape.Wedge
	for _, side in { -1, 1 } do
		local half = frame * at(side * span / 4, rise / 2, 0) * A(0, side * -QUARTER, 0)
		Build.part(parent, v3(depth, rise, span / 2), half, tone, o)
	end
end

-- Triángulo cualquiera en el aire, con algo de grueso (2 piezas).
local function sheet(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	thick: number,
	tone: Color3,
	options: Build.Options
)
	local o = table.clone(options)
	o.Shape = Shape.Wedge
	local ab, ac, bc = (b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude
	-- El lado más largo va de b a c
	if ab > ac and ab > bc then
		a, c = c, a
	elseif ac > bc and ac > ab then
		a, b = b, a
	end
	local right = (c - a):Cross(b - a).Unit
	local up = (c - b):Cross(right).Unit
	local back = (c - b).Unit
	local tall = math.abs((b - a):Dot(up))
	Build.part(
		parent,
		v3(thick, tall, math.abs((b - a):Dot(back))),
		CFrame.fromMatrix((a + b) / 2, right, up, back),
		tone,
		o
	)
	Build.part(
		parent,
		v3(thick, tall, math.abs((c - a):Dot(back))),
		CFrame.fromMatrix((a + c) / 2, -right, up, -back),
		tone,
		o
	)
end

-- Tejado a dos aguas con tres hileras de pizarra por lado (9 piezas y, si `gable`, las 2 del desván). `frame` = centro
-- de su base; el pico corre a lo largo de Z.
local function slates(
	parent: Instance,
	frame: CFrame,
	span: number,
	rise: number,
	depth: number,
	gable: Color3?,
	shift: number
)
	if gable then
		attic(parent, frame, span, rise, depth, gable, WALL)
	end
	local slope = math.atan2(rise, span / 2)
	local run = span / 2 + 3
	local row = run / math.cos(slope) / 3
	for _, side in { -1, 1 } do
		for index = 0, 2 do
			local x = run * (1 - (index + 0.5) / 3)
			local spot = frame * at(side * x, rise - x * math.tan(slope), 0) * A(0, 0, -side * (slope - 0.06))
			Build.part(
				parent,
				v3(row + 1.3, 1, depth + 5.4 - index * 0.9),
				spot * at(0, 0.6 + index * 0.16, 0),
				Tones.Roof[(index + shift) % 3 + 1],
				SLATE
			)
		end
		-- La tabla que remata el hastial
		local edge = frame * at(0, 0, -depth / 2 - 2.5)
		Village.strut(parent, edge, side * run, rise - run * math.tan(slope) - 0.2, 0, rise - 0.2, 1.5)
	end
	Build.part(parent, v3(2, 1.4, depth + 6.4), frame * at(0, rise + 1.1, 0), Tones.Timber, TRIM)
end

Village.gable = slates

-- Tejado en punta: un triángulo de pizarra por lado (2 piezas cada uno). `frame` = centro de su base.
function Village.spire(parent: Instance, frame: CFrame, radius: number, rise: number, sides: number)
	local tip = (frame * at(0, rise, 0)).Position
	for index = 1, sides do
		local from, to = (index - 1) / sides * TAU, index / sides * TAU
		local a = (frame * at(math.cos(from) * radius, 0, math.sin(from) * radius)).Position
		local b = (frame * at(math.cos(to) * radius, 0, math.sin(to) * radius)).Position
		sheet(parent, a, b, tip, 0.7, Tones.Roof[index % 3 + 1], SLATE)
	end
end

-- Suelo -----------------------------------------------------------------------------------------------------

-- Losa: un bloque algo ladeado (1 pieza). `spot` = centro de su cara de arriba.
function Village.slab(parent: Instance, spot: CFrame, size: number, rng: Random)
	local wide, deep = size * rng:NextNumber(0.98, 1.2), size * rng:NextNumber(0.76, 0.92)
	Build.part(
		parent,
		v3(wide, 1.2, deep),
		spot * at(0, -0.6, 0) * A(rng:NextNumber(-0.012, 0.012), 0, rng:NextNumber(-0.012, 0.012)),
		Tones.Slab:Lerp(Tones.Stone, rng:NextNumber(0, 0.45)),
		FLAT
	)
end

-- Camino de losas sueltas sobre el césped (1 pieza cada 9 studs).
function Village.path(parent: Instance, from: Vector3, to: Vector3, rng: Random, size: number?)
	local along = v3(to.X - from.X, 0, to.Z - from.Z)
	local side = along.Unit:Cross(UP)
	local wide = size or 9
	local count = math.max(1, math.round(along.Magnitude / (wide * 1.02)))
	for index = 0, count do
		local spot = from:Lerp(to, index / count) + side * ((index % 2) * 4.4 - 2.2 + rng:NextNumber(-0.8, 0.8))
		local ahead = spot + along.Unit * 3
		local ground, next = Build.groundY(spot.X, spot.Z), Build.groundY(ahead.X, ahead.Z)
		if ground and next and ground > 1 then
			local here, there = v3(spot.X, ground + 0.35, spot.Z), v3(ahead.X, next + 0.35, ahead.Z)
			local turn = CFrame.lookAt(here, there) * A(0, QUARTER + rng:NextNumber(-0.3, 0.3), 0)
			Village.slab(parent, turn, wide * rng:NextNumber(0.9, 1.1), rng)
		end
	end
end

-- Plaza: losas en anillos alrededor de un punto. Cada anillo = { radio, cuántas }.
function Village.paving(parent: Instance, center: Vector3, rings: { { number } }, rng: Random)
	for _, ring in rings do
		local radius, count = ring[1], ring[2]
		local shift = rng:NextNumber(0, TAU)
		for index = 1, count do
			local angle = shift + index / count * TAU
			local spot = center + v3(math.cos(angle), 0, math.sin(angle)) * (radius + rng:NextNumber(-1, 1))
			local turn = CFrame.lookAt(spot, center) * A(0, rng:NextNumber(-0.16, 0.16), 0)
			Village.slab(parent, turn * at(0, 0.35, 0), TAU * radius / count * 0.86, rng)
		end
	end
end

-- Roca ------------------------------------------------------------------------------------------------------

-- Peñasco del lobby: tres bloques, los dos más altos con su copete de césped (5 piezas).
function Village.crag(parent: Instance, foot: Vector3, rng: Random, size: number)
	local frame = at(foot) * A(0, rng:NextNumber(0, TAU), 0)
	for index, piece in { { 0, 0, 1, 0.66 }, { -0.5, 0.42, 0.5, 0.4 }, { 0.56, -0.16, 0.44, 0.24 } } do
		local wide, tall = size * piece[3], size * piece[4]
		local spot = frame * at(piece[1] * size, 0, piece[2] * size) * A(0, rng:NextNumber(-0.3, 0.3), 0)
		local tone = if index == 2 then Tones.StoneDark else Tones.Stone
		Build.part(parent, v3(wide, tall + 5, wide * 0.74), spot * at(0, tall / 2 - 2.5, 0), tone, STONE)
		if index < 3 then
			Build.part(parent, v3(wide + 0.9, 1, wide * 0.74 + 0.9), spot * at(0, tall - 0.2, 0), Tones.Grass, LEAF)
		end
	end
end

-- Piedra suelta, ladeada (2 piezas).
function Village.boulder(parent: Instance, foot: Vector3, rng: Random, size: number)
	local frame = at(foot + UP * size * 0.16) * A(0, rng:NextNumber(0, TAU), 0)
	Build.part(parent, v3(size, size * 0.8, size * 0.84), frame * A(0.16, 0, 0.12), Tones.Stone, STONE)
	Build.part(
		parent,
		v3(size * 0.6, size * 0.5, size * 0.6),
		frame * at(size * 0.58, -size * 0.1, size * 0.16) * A(-0.12, 0.6, 0.2),
		Tones.StoneDark,
		STONE
	)
end

-- Bloque de relieve: paredes rectas de piedra y cima de césped que asoma (2 piezas; los altos, además, una veta por piso).
function Village.cliff(parent: Instance, foot: CFrame, size: Vector3, shade: number, skin: Skin?)
	local look = skin or Village.Skins.Meadow
	local cap, buried = 1, 4
	Build.part(
		parent,
		v3(size.X, size.Y - cap + buried, size.Z),
		foot * at(0, (size.Y - cap - buried) / 2, 0),
		look.Stone:Lerp(look.Dark, shade),
		STONE
	)
	Build.part(
		parent,
		v3(size.X + 1.2, cap, size.Z + 1.2),
		foot * at(0, size.Y - cap / 2, 0),
		look.Top,
		{ Material = look.Cover, CastShadow = false }
	)
	for index = 1, math.floor((size.Y - 8) / Kit.STOREY) do
		local vein = foot * at(0, size.Y - index * Kit.STOREY, 0)
		Build.part(parent, v3(size.X + 1.4, 1.5, size.Z + 1.4), vein, look.Dark:Lerp(Tones.Ink, 0.12), FLAT)
	end
end

-- Contrafuerte: una roca girada que rompe la línea de una pared (2 piezas). `foot` = al pie de la pared, mirando
-- hacia fuera (-Z).
function Village.buttress(parent: Instance, foot: CFrame, wide: number, tall: number, rng: Random, skin: Skin?)
	local look = skin or Village.Skins.Meadow
	local deep = wide * rng:NextNumber(0.5, 0.7)
	local spot = foot * at(0, 0, -deep * 0.12) * A(0, rng:NextNumber(-0.42, 0.42), 0)
	local tone = look.Stone:Lerp(look.Dark, rng:NextNumber(0, 0.9))
	Build.part(parent, v3(wide, tall + 4, deep), spot * at(0, tall / 2 - 2, 0), tone, STONE)
	Build.part(
		parent,
		v3(wide + 0.8, 0.9, deep + 0.8),
		spot * at(0, tall - 0.1, 0),
		look.Top,
		{ Material = look.Cover, CanCollide = false, CastShadow = false }
	)
end

-- Plantas ---------------------------------------------------------------------------------------------------

-- Hiedra que cuelga de un borde: una mata y sus tiras (1 pieza + 1 cada 2 studs). `top` = centro del borde, contra la
-- pared, mirando hacia fuera (-Z).
function Village.ivy(parent: Instance, top: CFrame, wide: number, drop: number, rng: Random)
	Build.part(parent, v3(wide, 2.2, 1.3), top * at(0, -0.7, -0.4) * A(0, 0, 0.03), Tones.Ivy, LEAF)
	local count = math.max(2, math.round(wide / 2.1))
	for index = 1, count do
		local long = drop * rng:NextNumber(0.4, 1)
		Build.part(
			parent,
			v3(wide / count * 0.82, long, 0.7),
			top
				* at((index - 0.5) / count * wide - wide / 2, -long / 2 - 1, -0.3)
				* A(0, 0, rng:NextNumber(-0.07, 0.07)),
			if index % 3 == 1 then Tones.IvyLight else Tones.Ivy,
			LEAF
		)
	end
end

local BLOOMS = { rgb(196, 98, 104), Tones.Mustard, Tones.Cream, rgb(134, 116, 178) }

-- Mata de flores (4 piezas).
function Village.flowers(parent: Instance, spot: Vector3, rng: Random)
	local frame = at(spot) * A(0, rng:NextNumber(0, TAU), 0)
	Build.part(parent, v3(3.4, 1.5, 2.6), frame * at(0, 0.5, 0) * A(0.1, 0, 0.08), Tones.IvyLight, LEAF)
	local bloom = BLOOMS[rng:NextInteger(1, #BLOOMS)]
	for index = -1, 1 do
		Build.part(
			parent,
			v3(0.9, 0.9, 0.9),
			frame * at(index * 1.1, 1.5 + (index % 2) * 0.5, rng:NextNumber(-0.7, 0.7)) * A(0.5, index, 0.4),
			bloom,
			CLOTH
		)
	end
end

-- Tiesto de barro con una pita (5 piezas).
function Village.clayPot(parent: Instance, base: CFrame, size: number)
	Build.column(parent, 1.8 * size, 2.7 * size, base, Tones.Clay, CLAY)
	Build.column(parent, 2.4 * size, 0.7 * size, base * at(0, 2.5 * size, 0), Tones.Clay, CLAY)
	for index = 0, 2 do
		local leaf = base * at(0, 3 * size, 0) * A(0, index / 3 * TAU + 0.4, 0) * A(0.42, 0, 0)
		Build.part(parent, v3(0.4, 4.4, 1.5) * size, leaf * at(0, 1.9 * size, 0), Tones.IvyLight, {
			Material = M.Grass,
			Shape = Shape.Wedge,
			CanCollide = false,
			CastShadow = false,
		})
	end
end

-- Luces -----------------------------------------------------------------------------------------------------

-- Farol del lobby, de hierro (7 piezas). Devuelve su punta.
function Village.lamp(parent: Instance, base: Vector3): Vector3
	local foot = at(base)
	Build.column(parent, 1.5, 1.6, foot * at(0, -0.6, 0), Tones.Iron, IRON)
	Build.column(parent, 0.95, 1.9, foot * at(0, 1, 0), Tones.Iron, IRON)
	Build.column(parent, 0.42, 14.8, foot * at(0, -0.6, 0), Tones.Iron, { Material = M.Metal })
	Build.column(parent, 1.2, 0.8, foot * at(0, 14, 0), Tones.Iron, IRON)
	Build.column(parent, 1.25, 3.2, foot * at(0, 14.8, 0), Tones.Lamp, GLOW)
	Build.column(parent, 1.85, 1.2, foot * at(0, 18, 0), Tones.Iron, IRON)
	Build.column(parent, 0.4, 1, foot * at(0, 19.2, 0), Tones.Iron, IRON)
	return base + UP * 20
end

-- Farolito que cuelga (4 piezas). `hook` = de dónde.
local function lantern(parent: Instance, hook: CFrame, drop: number)
	Build.part(parent, v3(0.2, drop, 0.2), hook * at(0, -drop / 2, 0), Tones.Iron, IRON)
	Build.part(parent, v3(1.9, 0.5, 1.9), hook * at(0, -drop, 0), Tones.Iron, IRON)
	Build.part(parent, v3(1.3, 1.8, 1.3), hook * at(0, -drop - 1.1, 0), Tones.Lamp, GLOW)
	Build.part(parent, v3(1.6, 0.3, 1.6), hook * at(0, -drop - 2.1, 0), Tones.Iron, IRON)
end
Village.lantern = lantern

-- Poste de madera con un farol colgado hacia -Z (7 piezas).
function Village.hookLamp(parent: Instance, base: CFrame)
	Build.post(parent, 1.1, 14, base * at(0, -1, 0) * A(0.03, 0, 0), Tones.Timber, TIMBER)
	Build.part(parent, v3(0.7, 0.7, 5), base * at(0, 12.2, -1.8), Tones.Timber, TRIM)
	Build.part(parent, v3(0.5, 0.5, 3.4), base * at(0, 11, -1.2) * A(0.8, 0, 0), Tones.Timber, TRIM)
	lantern(parent, base * at(0, 12, -3.8), 1)
end

-- Farol de pared (3 piezas). `wall` = punto de la pared, mirando hacia fuera (-Z).
function Village.sconce(parent: Instance, wall: CFrame)
	Build.part(parent, v3(0.4, 0.4, 1.8), wall * at(0, 1.4, -0.9), Tones.Iron, IRON)
	Build.part(parent, v3(1.2, 1.7, 1.2), wall * at(0, 0, -1.5), Tones.Lamp, GLOW)
	Build.part(parent, v3(1.8, 0.5, 1.8), wall * at(0, 1.1, -1.5), Tones.Iron, IRON)
end

-- Cuerda de bombillas con su comba (2 piezas cada 9 studs). Con `paper`, un farol de papel en el medio (3 más).
function Village.garland(parent: Instance, from: Vector3, to: Vector3, sag: number, paper: boolean?)
	local count = math.max(3, math.round((to - from).Magnitude / 9))
	local function point(t: number): Vector3
		return from:Lerp(to, t) - UP * sag * 4 * t * (1 - t)
	end
	for index = 1, count do
		local a, b = point((index - 1) / count), point(index / count)
		Build.beam(parent, a, b, 0.16, 0.16, Tones.Iron, IRON)
		Build.column(parent, 0.5, 1.1, at((a + b) / 2 - UP * 1.3), Tones.Lamp, GLOW)
	end
	if paper then
		local middle = at(point(0.5) - UP * 2.6)
		Build.column(parent, 1.7, 2.8, middle * at(0, -1.4, 0), Tones.Pane, GLOW)
		Build.column(parent, 1.2, 0.5, middle * at(0, 1.4, 0), Tones.Maroon, TRIM)
		Build.column(parent, 1.2, 0.5, middle * at(0, -1.9, 0), Tones.Maroon, TRIM)
	end
end

-- Fachadas --------------------------------------------------------------------------------------------------

-- Ventana encendida: cristal, dintel, alféizar y cruceta (5 piezas; con `plain`, 3). `wall` = su centro, en la pared,
-- mirando hacia fuera (-Z).
local function window(parent: Instance, wall: CFrame, wide: number, tall: number, plain: boolean?)
	Build.part(parent, v3(wide, tall, 0.5), wall, Tones.Pane, GLOW)
	Build.part(parent, v3(wide + 1.8, 1, 1.6), wall * at(0, -tall / 2 - 0.4, -0.3), Tones.Sill, SLATE)
	Build.part(parent, v3(0.45, tall, 0.7), wall * at(0, 0, -0.1), Tones.Timber, TRIM)
	if not plain then
		Build.part(parent, v3(wide + 1.4, 1.2, 1.1), wall * at(0, tall / 2 + 0.5, -0.1), Tones.Sill, SLATE)
		Build.part(parent, v3(wide, 0.4, 0.7), wall * at(0, tall * 0.12, -0.1), Tones.Timber, TRIM)
	end
end
Village.window = window

-- Ventana redonda, con su cruceta (4 piezas). `wall` = su centro, mirando hacia fuera (-Z).
function Village.porthole(parent: Instance, wall: CFrame, radius: number)
	local out = wall * A(-QUARTER, 0, 0)
	Build.column(parent, radius + 0.7, 0.8, out * at(0, -0.3, 0), Tones.Timber, TRIM)
	Build.column(parent, radius, 1, out * at(0, -0.3, 0), Tones.Pane, GLOW)
	Build.part(parent, v3(0.4, radius * 2, 0.4), wall * at(0, 0, -0.8), Tones.Timber, TRIM)
	Build.part(parent, v3(radius * 2, 0.4, 0.4), wall * at(0, 0, -0.8), Tones.Timber, TRIM)
end

-- Jardinera para debajo de una ventana (4 piezas).
local function planter(parent: Instance, wall: CFrame, wide: number, tall: number, paint: Color3, bloom: number)
	local box = wall * at(0, -tall / 2 - 1.7, -1.2)
	Build.part(parent, v3(wide + 0.8, 1.5, 1.6), box, paint, BOARD)
	Build.part(parent, v3(wide + 0.4, 1.3, 1.7), box * at(0, 1.1, 0) * A(0, 0, 0.04), Tones.IvyLight, LEAF)
	for _, side in { -1, 1 } do
		local spot = box * at(side * wide * 0.27, 1.9, -0.3) * A(0.4, 0.5, 0.3)
		Build.part(parent, v3(1.1, 1.1, 1.1), spot, BLOOMS[(bloom + side) % #BLOOMS + 1], CLOTH)
	end
end

-- Contraventanas (2 piezas).
local function shutters(parent: Instance, wall: CFrame, wide: number, tall: number, paint: Color3)
	for _, side in { -1, 1 } do
		local leaf = wall * at(side * (wide / 2 + 1.5), 0, -0.2)
		Build.part(parent, v3(2.2, tall + 0.4, 0.6), leaf, paint, BOARD)
	end
end

-- Puerta con marco, tejadillo y peldaño (7 piezas; con `bare`, 5). `sill` = centro del umbral, en la pared, mirando
-- hacia fuera (-Z).
function Village.door(parent: Instance, sill: CFrame, wide: number, tall: number, paint: Color3, bare: boolean?)
	Build.part(parent, v3(wide + 1.8, tall + 1, 0.9), sill * at(0, tall / 2 + 0.4, 0), Tones.Timber, TRIM)
	Build.part(parent, v3(wide, tall, 1.3), sill * at(0, tall / 2, 0), paint, BOARD)
	Build.part(parent, v3(wide * 0.5, 1.6, 1.5), sill * at(0, tall * 0.76, 0), Tones.Pane, GLOW)
	Build.part(parent, v3(0.5, 0.5, 1.9), sill * at(wide * 0.34, tall * 0.44, 0), Tones.Gold, IRON)
	Build.part(parent, v3(wide + 3, 1.2, 4), sill * at(0, -0.3, -2), Tones.Slab, FLAT)
	if not bare then
		Build.part(parent, v3(wide + 5, 0.9, 5.2), sill * at(0, tall + 2.6, -2.1) * A(0.42, 0, 0), Tones.Roof[1], SLATE)
		Build.part(parent, v3(wide + 3, 0.7, 0.7), sill * at(0, tall + 1.2, -3.2), Tones.Timber, TRIM)
	end
end

-- Chimenea torcida con su humo (3 piezas).
function Village.chimney(parent: Instance, roof: CFrame, tall: number, tone: Color3)
	local stack = roof * A(0, 0, 0.05)
	Build.part(parent, v3(4.4, tall, 4.4), stack * at(0, tall / 2, 0), tone, WALL)
	local cap = Build.part(parent, v3(5.8, 1.3, 5.8), stack * at(0, tall, 0), Tones.Sill, SLATE)
	Build.column(parent, 1.1, 1.8, stack * at(0, tall + 0.5, 0), Tones.Clay, CLAY)
	Kit.smoke(cap, 2.6, rgb(74, 70, 82))
end

-- Los cuatro postes de las esquinas de un piso.
local function corners(parent: Instance, floor: CFrame, w: number, tall: number, d: number)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local spot = floor * at(x * (w / 2 - 0.5), 0, z * (d / 2 - 0.5))
			Build.post(parent, 1.7, tall, spot, Tones.Timber, TRIM)
		end
	end
end

-- Viga que da la vuelta a la casa entre dos pisos.
local function girt(parent: Instance, floor: CFrame, w: number, tall: number, d: number)
	Build.part(parent, v3(w + 1.4, tall, d + 1.4), floor * at(0, tall / 2, 0), Tones.Timber, TRIM)
end

export type HouseOptions = { Wall: Color3, Paint: Color3, Seed: number, Mirror: boolean? }

-- Toldo a rayas: siete paños con su caída (14 piezas). `high` y `front` = los centros de sus dos bordes, mirando a -Z.
function Village.awning(parent: Instance, high: CFrame, front: CFrame, wide: number, paint: Color3)
	local count = 7
	local step = wide / count
	local drop = front:PointToObjectSpace(high.Position)
	local slope, tilt = drop.Magnitude, math.atan2(drop.Y, drop.Z)
	for index = 0, count - 1 do
		local tone = if index % 2 == 0 then paint else Tones.Cream
		local x = (index - (count - 1) / 2) * step
		Build.part(parent, v3(step, 0.4, slope), high:Lerp(front, 0.5) * at(x, 0, 0) * A(-tilt, 0, 0), tone, AWNING)
		Build.part(parent, v3(step, if index % 2 == 0 then 2 else 1.6, 0.3), front * at(x, -0.9, 0), tone, AWNING)
	end
end

-- Casas -----------------------------------------------------------------------------------------------------

-- Casa alta: el piso de arriba vuela sobre el de abajo y el pico mira al frente (unas 75 piezas). La puerta mira a -Z.
function Village.tallHouse(parent: Instance, base: CFrame, o: HouseOptions): Model
	local model = Build.model(parent, "Casa")
	local rng = Random.new(o.Seed)
	local hand = if o.Mirror then -1 else 1
	local w, d, low, high, jut = 27, 25, 13, 11.5, 3.4
	Build.part(model, v3(w + 2.4, 5, d + 2.4), base * at(0, -1.5, 0), Tones.StoneDark, STONE)
	local ground = base * at(0, 1, 0)
	Build.part(model, v3(w, low, d), ground * at(0, low / 2, 0), o.Wall, WALL)
	corners(model, ground, w, low, d)
	local front = ground * at(0, 0, -d / 2 - 0.1)
	Village.door(model, front * at(hand * -6.4, 0, 0), 6, 9.6, o.Paint)
	local pane = front * at(hand * 6, 6.6, 0)
	window(model, pane, 6.4, 5.8)
	shutters(model, pane, 6.4, 5.8, o.Paint)
	Village.sconce(model, front * at(hand * -0.6, 9, 0))

	-- El piso de arriba, algo ladeado
	local W, D = w + jut, d + jut
	local upper = ground * at(0, low, 0) * A(0, 0, hand * 0.012)
	girt(model, upper, W, 1.5, D)
	local floor = upper * at(0, 1.5, 0)
	Build.part(model, v3(W, high, D), floor * at(0, high / 2, 0), o.Wall:Lerp(Tones.Cream, 0.25), WALL)
	corners(model, floor, W, high, D)
	local face = floor * at(0, 0, -D / 2 - 0.1)
	local middle = face * at(0, high * 0.55, 0)
	window(model, middle, 7.4, 6)
	planter(model, middle, 7.4, 6, o.Paint, o.Seed)
	for _, side in { -1, 1 } do
		Village.strut(model, face, side * 5.7, 0, side * 5.7, high, 1.1)
		Village.strut(model, face, side * (W / 2 - 1), 0.3, side * 6, high * 0.46, 1)
		window(model, face * at(side * 10, high * 0.68, 0), 4, 4.6, true)
		-- Costados
		local flank = A(0, side * -QUARTER, 0)
		window(model, ground * at(side * (w / 2 + 0.1), 6.8, 2) * flank, 5, 5, true)
		window(model, floor * at(side * (W / 2 + 0.1), high * 0.56, -2) * flank, 5.4, 5.4, true)
	end
	for index = 0, 1 do
		local z = -d / 2 - 1
		local x = hand * (if index == 0 then -1.2 else 12)
		Build.part(model, v3(1, 1, 3.4), ground * at(x, low - 1.6, z) * A(-0.75, 0, 0), Tones.Timber, TRIM)
	end

	-- Tejado muy empinado, con su ventanuco
	local eaves = floor * at(0, high, 0)
	girt(model, eaves, W, 1.1, D)
	local rise = 17
	local roof = eaves * at(0, 1.1, 0)
	slates(model, roof, W, rise, D, o.Wall, o.Seed)
	local gable = roof * at(0, 0, -D / 2 - 0.1)
	Village.strut(model, gable, -7.4, rise * 0.5, 7.4, rise * 0.5, 1)
	Village.strut(model, gable, 0, rise * 0.5, 0, rise * 0.86, 1)
	window(model, gable * at(0, 4.4, 0), 4.2, 4.2)
	Village.chimney(model, roof * at(hand * 8.4, 3, 5), 15, Tones.Stone)
	Village.ivy(model, eaves * at(hand * (W / 2 - 0.6), 0.4, -D / 2 - 0.6), 4, 13, rng)
	Village.ivy(model, eaves * at(-hand * (W / 2 + 0.6), 0, 7) * A(0, hand * QUARTER, 0), 8, 14, rng)
	return model
end

-- Casa baja y ancha: tejado grande con buhardilla y la chimenea de piedra por fuera (unas 60 piezas). La puerta mira a -Z.
function Village.lowHouse(parent: Instance, base: CFrame, o: HouseOptions): Model
	local model = Build.model(parent, "Casa")
	local rng = Random.new(o.Seed)
	local hand = if o.Mirror then -1 else 1
	local w, d, tall = 38, 25, 12.5
	Build.part(model, v3(w + 2.4, 5, d + 2.4), base * at(0, -1.5, 0), Tones.StoneDark, STONE)
	local ground = base * at(0, 1, 0)
	Build.part(model, v3(w, tall, d), ground * at(0, tall / 2, 0), o.Wall, WALL)
	corners(model, ground, w, tall, d)
	local front = ground * at(0, 0, -d / 2 - 0.1)
	Village.door(model, front * at(hand * 1.6, 0, 0), 6.4, 9.2, o.Paint, true)
	for index, x in { -11.4, 12.6 } do
		local pane = front * at(hand * x, 6.4, 0)
		window(model, pane, 6.8, 5.4)
		shutters(model, pane, 6.8, 5.4, o.Paint)
		planter(model, pane, 6.8, 5.4, Tones.Wood, o.Seed + index)
	end
	Village.sconce(model, front * at(hand * 6.6, 8.4, 0))
	for _, side in { -1, 1 } do
		window(model, ground * at(side * (w / 2 + 0.1), 6.6, -3) * A(0, side * -QUARTER, 0), 5.4, 5, true)
	end
	window(model, ground * at(hand * -8, 6.6, d / 2 + 0.1) * A(0, math.pi, 0), 6, 5, true)

	local eaves = ground * at(0, tall, 0)
	girt(model, eaves, w, 1.2, d)
	local rise = 14.5
	local roof = eaves * at(0, 1.2, 0) * A(0, 0, hand * -0.01)
	slates(model, roof * A(0, QUARTER, 0), d, rise, w, o.Wall, o.Seed)
	-- Buhardilla
	local dormer = roof * at(hand * -8.6, 1.6, -d / 2 + 3.4)
	Build.part(model, v3(9.4, 7.4, 9), dormer * at(0, 3.7, 1.5), o.Wall:Lerp(Tones.Cream, 0.25), WALL)
	window(model, dormer * at(0, 3.9, -3.1), 5.4, 4.6)
	slates(model, dormer * at(0, 7.2, 1.5), 9.4, 5.4, 9, o.Wall, o.Seed + 1)
	-- La chimenea sube desde el suelo por un costado
	local side = hand * (w / 2 + 2)
	Build.part(model, v3(4.6, 18, 8), ground * at(side, 7, 1), Tones.StoneDark, STONE)
	Village.chimney(model, ground * at(side, 14, 1), 21, Tones.Stone)
	Village.ivy(model, eaves * at(hand * -18, 0.6, -d / 2 - 0.7), 3.6, 11, rng)
	Village.ivy(model, eaves * at(-hand * (w / 2 + 0.6), 0.4, 6) * A(0, hand * QUARTER, 0), 8, 11, rng)
	return model
end

-- Tienda de puerto: planta baja abierta a la calle, donde se entra andando hasta el mostrador, y encima la vivienda, con el
-- pico hacia el agua (unas 95 piezas). Quien compra llega desde -Z. Devuelve el mostrador, el sitio de quien atiende y la
-- tarima de lo alto del tejado, para el adorno que dice qué se vende.
function Village.shop(parent: Instance, base: CFrame, name: string, o: HouseOptions): (BasePart, CFrame, CFrame)
	local model = Build.model(parent, "Tienda")
	local rng = Random.new(o.Seed)
	local hand = if o.Mirror then -1 else 1
	local w, d, low, high, jut = 44, 34, 17.5, 11.5, 3.4
	local open, tall = 24, 11.5 -- hueco de la entrada
	Build.part(model, v3(w + 2.4, 5, d + 2.4), base * at(0, -1.5, 0), Tones.StoneDark, STONE)
	Build.part(model, v3(w - 1, 0.5, d - 1), base * at(0, 1.05, 0), Tones.Pale, PLANK)
	local ground = base * at(0, 1, 0)
	Build.part(model, v3(w, low, 1.4), ground * at(0, low / 2, d / 2 - 0.7), o.Wall, WALL)
	local front = ground * at(0, 0, -d / 2)
	local pier = (w - open) / 2
	for _, side in { -1, 1 } do
		Build.part(model, v3(1.4, low, d), ground * at(side * (w / 2 - 0.7), low / 2, 0), o.Wall, WALL)
		Build.part(model, v3(pier, low, 1.4), front * at(side * (open + pier) / 2, low / 2, 0.7), o.Wall, WALL)
		window(model, front * at(side * (open + pier) / 2, 6.8, -0.1), 5.4, 6)
		Build.post(model, 1.5, low, front * at(side * (open / 2 + 0.2), 0, -0.2), Tones.Timber, TRIM)
		Village.sconce(model, front * at(side * (open / 2 + 1.6), 9.4, -0.9))
		window(model, ground * at(side * (w / 2 + 0.1), 7.4, 4) * A(0, side * -QUARTER, 0), 6, 5.4, true)
	end
	Build.part(model, v3(open, low - tall, 1.4), front * at(0, (low + tall) / 2, 0.7), o.Wall, WALL)
	corners(model, ground, w, low, d)
	Village.awning(model, front * at(0, tall + 0.6, -0.2), front * at(0, tall - 2, -7.4), open + 7, o.Paint)
	-- Letrero, entre el toldo y el piso que vuela
	local plate = front * at(0, (low + tall) / 2 + 0.3, -1)
	Build.part(model, v3(open + 9, 5, 0.9), plate, Tones.Timber, TRIM)
	local board = Build.part(model, v3(open + 7.6, 3.9, 1.3), plate, o.Paint:Lerp(Tones.Ink, 0.2), {
		Material = M.Wood,
		CanCollide = false,
		CastShadow = false,
	})
	Build.label(board, Enum.NormalId.Front, name, Tones.Cream)
	-- Dentro: mostrador, dos estantes con género, alfombra y farol
	local back = ground * at(0, 0, d / 2 - 1.4)
	local counter = Build.part(model, v3(18, 2.6, 3), front * at(0, 1.6, 15), Tones.Wood, {
		Name = "Mostrador",
		Material = M.WoodPlanks,
	})
	Build.part(model, v3(16.4, 1.5, 0.4), front * at(0, 1.7, 13.4), o.Paint, BOARD)
	Build.part(model, v3(19, 0.6, 4), front * at(0, 3.2, 15), Tones.Crate, PLANK)
	local goods = { o.Paint, Tones.Clay, Tones.Teal, Tones.Mustard, Tones.Cream }
	for level = 0, 1 do
		Build.part(model, v3(34, 0.6, 3), back * at(0, 5 + level * 4.6, -1.6), Tones.Timber, TRIM)
		for index = 0, 5 do
			local size = rng:NextNumber(1.7, 3)
			Build.part(
				model,
				v3(size, size * 0.9, 1.8),
				back * at(-14 + index * 5.6, 5.4 + size * 0.45 + level * 4.6, -1.6) * A(0, rng:NextNumber(-0.3, 0.3), 0),
				goods[(index + level * 2) % #goods + 1],
				CLOTH
			)
		end
	end
	Build.part(model, v3(15, 0.2, 9), front * at(0, 0.4, 7), o.Paint:Lerp(Tones.Ink, 0.1), CLOTH)
	local hook = ground * at(0, low, -4)
	lantern(model, hook, 3)
	Build.light(
		Build.part(model, v3(0.4, 0.4, 0.4), hook * at(0, -4, 0), Tones.Lamp, GLOW),
		rgb(255, 220, 184),
		38,
		0.7
	)

	-- El piso de arriba, que vuela sobre la entrada
	local W, D = w + jut, d + jut
	local upper = ground * at(0, low, 0) * A(0, 0, hand * 0.008)
	girt(model, upper, W, 1.5, D)
	local floor = upper * at(0, 1.5, 0)
	Build.part(model, v3(W, high, D), floor * at(0, high / 2, 0), o.Wall:Lerp(Tones.Cream, 0.25), WALL)
	corners(model, floor, W, high, D)
	local face = floor * at(0, 0, -D / 2 - 0.1)
	for _, x in { -14, 0, 14 } do
		local pane = face * at(x, high * 0.55, 0)
		window(model, pane, 6.6, 5.8)
		if x == 0 then
			planter(model, pane, 6.6, 5.8, o.Paint, o.Seed)
		else
			shutters(model, pane, 6.6, 5.8, o.Paint)
		end
	end
	for _, side in { -1, 1 } do
		Village.strut(model, face, side * 7, 0, side * 7, high, 1.1)
		Village.strut(model, face, side * (W / 2 - 1), 0.3, side * 19, high * 0.5, 1)
	end
	local eaves = floor * at(0, high, 0)
	girt(model, eaves, W, 1.1, D)
	local rise = 18
	local roof = eaves * at(0, 1.1, 0)
	slates(model, roof, W, rise, D, o.Wall, o.Seed)
	local gable = roof * at(0, 0, -D / 2 - 0.1)
	Village.strut(model, gable, -13, rise * 0.46, 13, rise * 0.46, 1)
	window(model, gable * at(0, 4.4, 0), 5, 4.2)
	-- La tarima del adorno
	local top = roof * at(0, rise + 2.4, -D / 2 + 9)
	for _, side in { -1, 1 } do
		Build.part(model, v3(1.2, 6, 11), top * at(side * 5, -3, 0) * A(0, 0, side * -0.16), Tones.Timber, TRIM)
	end
	Build.part(model, v3(14, 1, 14), top, Tones.Pale, PLANK)
	Village.ivy(model, eaves * at(hand * (W / 2 - 3), 0.4, -D / 2 - 0.6), 6, 14, rng)
	Village.ivy(model, eaves * at(-hand * (W / 2 + 0.6), 0, 6) * A(0, hand * QUARTER, 0), 9, 13, rng)
	return counter, front * at(0, 0.3, 19.5), top * at(0, 0.5, 0)
end

-- La casa barco: medio casco puesto boca abajo. La popa hace de fachada, con el nombre del barco del revés, y arriba
-- quedan el timón y la hélice (unas 85 piezas). La puerta mira a -Z.
function Village.boatHouse(parent: Instance, base: CFrame, o: HouseOptions, name: string): Model
	local model = Build.model(parent, "CasaBarco")
	local rng = Random.new(o.Seed)
	local long, bow = 27, 17 -- lo recto y la proa, que queda por detrás
	local hull = base * at(0, 1.2, 0) * A(0, 0, 0.02)
	-- Media manga y alto de cada traca, de la borda (abajo) a la quilla (arriba)
	local ribs = { { 16.4, 0 }, { 16, 6.4 }, { 13.6, 12.2 }, { 8.4, 17 }, { 0, 19.8 } }
	local paints = { Tones.Cream, Tones.Cream, o.Paint, o.Paint }
	local wood = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
	Build.part(model, v3(35, 4, long + 5), base * at(0, -0.8, long / 2 - 1), Tones.StoneDark, STONE)
	for _, side in { -1, 1 } do
		for index, paint in paints do
			local a, b = ribs[index], ribs[index + 1]
			local dx, dy = side * (b[1] - a[1]), b[2] - a[2]
			local lean = math.atan2(-dx, dy)
			local wide = math.sqrt(dx * dx + dy * dy)
			Build.part(
				model,
				v3(1, wide + 1, long + (4 - index) * 0.5),
				hull * at(side * (a[1] + b[1]) / 2, (a[2] + b[2]) / 2, long / 2) * A(0, 0, lean + side * 0.07),
				if index == 2 then paint:Lerp(Tones.Pale, 0.16) else paint,
				wood
			)
		end
		-- La proa: las tracas se cierran, de dos en dos, contra la roda
		local function point(x: number, y: number, z: number): Vector3
			return (hull * at(side * x, y, z)).Position
		end
		local low, mid, top = point(16.4, 0, long), point(13.6, 12.2, long), point(0, 19.8, long)
		local tip, bend, crown =
			point(0, 0, long + bow), point(0, 12.2, long + bow - 1.6), point(0, 18.4, long + bow - 7)
		sheet(model, low, mid, bend, 1, Tones.Cream, wood)
		sheet(model, low, bend, tip, 1, Tones.Cream, wood)
		sheet(model, mid, top, crown, 1, o.Paint, wood)
		sheet(model, mid, crown, bend, 1, o.Paint, wood)
		-- La cinta que separa las dos pinturas
		Build.part(model, v3(1, 1.1, long + 2), hull * at(side * 14, 12.2, long / 2), Tones.Timber, TRIM)
		Build.beam(model, mid, bend, 1, 1.1, Tones.Timber, TRIM)
		if side > 0 then
			Build.beam(model, bend, crown, 1.7, 1.7, Tones.Timber, TRIM)
			Build.beam(model, tip, bend, 1.7, 1.7, Tones.Timber, TRIM)
			Build.beam(model, crown, top, 1.7, 1.7, Tones.Timber, TRIM)
		end
		-- Ojos de buey
		for _, z in { 8, 19 } do
			local hole = hull * at(side * 16.3, 5.4, z) * A(0, 0, side * -QUARTER)
			Build.column(model, 2.3, 0.9, hole * at(0, -0.3, 0), Tones.Timber, TRIM)
			Build.column(model, 1.7, 1.1, hole * at(0, -0.3, 0), Tones.Pane, GLOW)
		end
	end
	Build.part(model, v3(1.7, 1.9, long + 1), hull * at(0, 20, long / 2 - 0.4), Tones.Timber, TRIM)

	-- La popa, plana, con su marco
	local stern = hull * at(0, 0, 0.6)
	Build.part(model, v3(31, 6.6, 1.2), stern * at(0, 3.2, 0), Tones.Cream, wood)
	Build.part(model, v3(26.4, 6, 1.2), stern * at(0, 9.4, 0), Tones.Cream, wood)
	Build.part(model, v3(16, 5, 1.2), stern * at(0, 14.6, 0), o.Paint, wood)
	local wedge = table.clone(wood)
	wedge.Shape = Shape.Wedge
	for _, side in { -1, 1 } do
		local flank = A(0, side * -QUARTER, 0)
		Build.part(model, v3(1.2, 5.4, 5), stern * at(side * 10.4, 14.7, 0) * flank, o.Paint, wedge)
		Build.part(model, v3(1.2, 2.8, 8.2), stern * at(side * 4.1, 18.4, 0) * flank, o.Paint, wedge)
		for index = 1, 4 do
			local a, b = ribs[index], ribs[index + 1]
			Village.strut(model, stern * at(0, 0, -1.5), side * a[1], a[2], side * b[1], b[2], 1.6)
		end
	end
	Build.part(model, v3(28, 1, 1.6), stern * at(0, 12.2, -0.4), Tones.Timber, TRIM)
	-- Puerta redonda de camarote, dos ventanas y el farol
	local front = stern * at(0, 0, -0.7)
	Build.part(model, v3(8.2, 9, 0.9), front * at(0, 4.2, 0), Tones.Timber, TRIM)
	Build.part(model, v3(6.6, 8.6, 1.3), front * at(0, 4, 0), Tones.Maroon, BOARD)
	Build.column(model, 1.5, 1.6, front * at(0, 6.2, 0.8) * A(-QUARTER, 0, 0), Tones.Pane, GLOW)
	Build.part(model, v3(0.5, 0.5, 1.9), front * at(2.3, 3.4, 0), Tones.Gold, IRON)
	Build.part(model, v3(10, 1.2, 5), front * at(0, -0.7, -2.4), Tones.Slab, FLAT)
	for index, x in { -9.4, 9.4 } do
		local pane = front * at(x, 6.2, 0)
		window(model, pane, 5.6, 4.6)
		planter(model, pane, 5.6, 4.6, Tones.Wood, o.Seed + index)
	end
	Village.sconce(model, front * at(5.4, 7.4, 0))
	-- El nombre, tal y como quedó al volcarlo
	local plate = front * at(0, 15, 0) * A(0, 0, math.pi)
	Build.part(model, v3(15.4, 3.8, 0.8), plate, Tones.Timber, TRIM)
	local board = Build.part(model, v3(14.2, 2.8, 1.2), plate, Tones.Maroon, { CanCollide = false, CastShadow = false })
	Build.label(board, Enum.NormalId.Front, name, Tones.Cream)
	-- El timón y la hélice
	Build.part(model, v3(1, 8.4, 5.4), stern * at(0, 22.6, -0.6) * A(0.08, 0, 0), Tones.Timber, wood)
	local shaft = stern * at(0, 20.6, -3.4) * A(QUARTER, 0, 0)
	Build.column(model, 0.8, 3, shaft * at(0, -2.4, 0), Tones.Gold, IRON)
	for index = 0, 2 do
		local blade = shaft * at(0, -1.8, 0) * A(0, index / 3 * TAU + 0.5, 0) * at(0, 0, -2.1) * A(0, 0, 0.5)
		Build.part(model, v3(1.9, 0.4, 3.6), blade, Tones.Gold, IRON)
	end
	-- Remiendo, estufa e hiedra
	Build.part(model, v3(0.5, 4.4, 8), hull * at(15.4, 9.4, 14) * A(0, 0, 0.42), Tones.Pale, BOARD)
	local pipe = hull * at(-7, 15, 15) * A(0, 0, 0.1)
	Build.column(model, 1.3, 10, pipe, Tones.Iron, IRON)
	local cap = Build.column(model, 2.2, 1, pipe * at(0, 10.6, 0), Tones.Iron, IRON)
	Kit.smoke(cap, 2.4, rgb(74, 70, 82))
	Village.ivy(model, hull * at(-15, 11.4, 3) * A(0, QUARTER, 0), 5, 9, rng)
	return model
end

-- Por dentro ------------------------------------------------------------------------------------------------
-- Aquí, `floor` = el suelo que se pisa y `wall` = un punto de la pared, mirando hacia dentro (-Z).

local JARS = { Tones.Clay, Tones.Teal, Tones.Mustard, Tones.Maroon }

-- Alfombra a rayas (3 piezas).
local function rug(parent: Instance, floor: CFrame, wide: number, deep: number, paint: Color3)
	Build.part(parent, v3(wide, 0.2, deep), floor * at(0, 0.05, 0), paint, CLOTH)
	for _, side in { -1, 1 } do
		Build.part(parent, v3(1.1, 0.2, deep), floor * at(side * (wide / 2 - 1.8), 0.09, 0), Tones.Cream, CLOTH)
	end
end

-- Cama con su colcha (5 piezas). La cabecera, hacia +Z.
local function bed(parent: Instance, floor: CFrame, paint: Color3)
	Build.part(parent, v3(6, 1.4, 10.4), floor * at(0, 1, 0), Tones.Wood, PLANK)
	Build.part(parent, v3(5.4, 1, 9.8), floor * at(0, 2, 0), Tones.Cream, CLOTH)
	Build.part(parent, v3(5.9, 1.2, 6.6), floor * at(0, 2.05, -1.7), paint, CLOTH)
	Build.part(parent, v3(3.8, 0.9, 2.2), floor * at(0.2, 2.8, 3.4) * A(0.12, 0.1, 0), Tones.Cream, CLOTH)
	Build.part(parent, v3(6.4, 5, 0.8), floor * at(0, 2.5, 5.2), Tones.Timber, TRIM)
end

-- Estufa de hierro encendida, con su tubo hasta el techo (6 piezas). Mira hacia -Z.
local function stove(parent: Instance, floor: CFrame, ceiling: number)
	Build.part(parent, v3(5, 4.4, 4.2), floor * at(0, 2.8, 0), Tones.Iron, { Material = M.Metal })
	Build.part(parent, v3(5.8, 0.6, 5), floor * at(0, 5.2, 0), Tones.Iron:Lerp(Tones.Ink, 0.5), IRON)
	Build.part(parent, v3(3, 1.7, 0.3), floor * at(0, 2.9, -2.1), Tones.Ember, GLOW)
	Build.part(parent, v3(0.4, 1.9, 0.5), floor * at(0, 2.9, -2.2), Tones.Iron, IRON)
	Build.part(parent, v3(5.6, 0.5, 5.6), floor * at(0, 0.2, -0.4), Tones.Slab, FLAT)
	Build.column(parent, 0.75, ceiling - 5.4, floor * at(0, 5.4, 0.7), Tones.Iron, IRON)
end

-- Estante con tarros (5 piezas).
local function shelf(parent: Instance, wall: CFrame, rng: Random)
	Build.part(parent, v3(9, 0.5, 2.2), wall * at(0, 0, -1.1), Tones.Timber, TRIM)
	for index, tone in JARS do
		local tall = rng:NextNumber(1.2, 2.4)
		Build.column(parent, rng:NextNumber(0.55, 0.8), tall, wall * at(-5 + index * 2, 0.2, -1.1), tone, CLOTH)
	end
end

-- Vela en su platillo (3 piezas).
local function candle(parent: Instance, top: CFrame)
	Build.column(parent, 0.8, 0.2, top, Tones.Gold, IRON)
	Build.column(parent, 0.3, 1.2, top * at(0, 0.1, 0), Tones.Cream, CLOTH)
	Build.part(parent, v3(0.3, 0.7, 0.3), top * at(0, 1.6, 0) * A(0, 0.6, 0), Tones.Lamp, GLOW)
end

-- Lo que dejó quien vivía aquí (unas 30 piezas por piso). Deja libres la puerta, la rampa y los sitios del botín. `note` =
-- el papel clavado en la pared del fondo.
local function furnish(parent: Instance, base: CFrame, floors: number, o: HouseOptions, note: string?)
	local model = Build.model(parent, "Muebles")
	local rng = Random.new(o.Seed + 40)
	local w, d, storey = 38, 30, Kit.STOREY
	local quilt = if o.Paint == Tones.Maroon then Tones.Teal else Tones.Maroon
	-- Zócalo de tablas
	local function panel(floor: CFrame)
		Build.part(model, v3(w - 3, 3.4, 0.3), floor * at(0, 1.7, d / 2 - 1.5), Tones.Wood, BOARD)
		for _, side in { -1, 1 } do
			Build.part(model, v3(0.3, 3.4, d - 3), floor * at(side * (w / 2 - 1.5), 1.7, 0), Tones.Wood, BOARD)
		end
	end
	local floor = base * at(0, 1.2, 0)
	local back = floor * at(0, 0, d / 2 - 1.5)
	panel(floor)
	if floors > 1 then
		rug(model, floor * at(3, 0, -2), 13, 9, quilt)
		stove(model, floor * at(14.6, 0, 0) * A(0, QUARTER, 0), storey - 2)
		shelf(model, back * at(10.4, 7.6, 0), rng)
		-- Arriba, el dormitorio, y una cuerda para no caerse por el hueco
		local upper = base * at(0, storey, 0)
		Build.part(model, v3(0.3, 3.4, d - 3), upper * at(w / 2 - 1.5, 1.7, 0), Tones.Wood, BOARD)
		rug(model, upper * at(1, 0, 2), 11, 9, o.Paint)
		bed(model, upper * at(14.2, 0, 2.4), quilt)
		candle(model, upper * at(8.8, 2.1, 6))
		Build.part(model, v3(2.4, 2, 2.4), upper * at(8.8, 1, 6), Tones.Timber, BOARD)
		for index = 0, 2 do
			Build.post(model, 0.8, 4.4, upper * at(-9.4, -0.2, -4 + index * 6.5), Tones.Timber, TRIM)
		end
		Build.part(model, v3(0.3, 0.3, 13), upper * at(-9.4, 3.4, 2.5), Tones.Rope, CLOTH)
	else
		rug(model, floor * at(0, 0, -2), 13, 9, quilt)
		stove(model, floor * at(-14.6, 0, -4) * A(0, -QUARTER, 0), storey - 2)
		bed(model, floor * at(14.2, 0, -7.6) * A(0, math.pi, 0), quilt)
		shelf(model, back * at(-11, 7.8, 0), rng)
		candle(model, floor * at(-9.4, 3.5, 7.6))
	end
	if note then
		local pinned = back * at(if floors > 1 then 1 else 3, 7.4, -0.1) * A(0, 0, rng:NextNumber(-0.06, 0.06))
		local paper = { CanCollide = false, CastShadow = false } :: Build.Options
		local page = Build.part(model, v3(8.4, 4.4, 0.2), pinned, Tones.Cream, paper)
		Build.label(page, Enum.NormalId.Front, note, Tones.Ink)
		Build.part(model, v3(0.5, 0.5, 0.4), pinned * at(0, 1.8, -0.1) * A(0, 0, 0.6), Tones.Maroon, CLOTH)
	end
end

-- Casa en la que se entra a buscar botín: los muros, la rampa y las puertas son los de Kit.cabin, y encima va su traje.
-- Las de un piso llevan azotea, que se pisa; las de dos, tejado a dos aguas (unas 45 o 75 piezas).
function Village.cabin(parent: Instance, base: CFrame, floors: number, o: HouseOptions, note: string?): Kit.Cabin
	local cabin = Kit.cabin(parent, base, floors, o.Wall, Tones.Pane)
	furnish(parent, base, floors, o, note)
	local model = Build.model(parent, "Traje")
	local rng = Random.new(o.Seed)
	local w, d, storey = 38, 30, Kit.STOREY
	local top = floors * storey
	local front = base * at(0, 1, -d / 2 - 0.1)
	-- Entramado de la fachada y sus ventanas
	for _, side in { -1, 1 } do
		Village.strut(model, front, side * 6.4, 0, side * 6.4, storey - 3, 1.2)
		local pane = front * at(side * 12.4, 6.2, -0.3)
		Build.part(model, v3(7.4, 1, 1.4), pane * at(0, -3.2, 0), Tones.Sill, SLATE)
		Build.part(model, v3(7, 1.1, 1.1), pane * at(0, 3.1, 0), Tones.Sill, SLATE)
		Build.part(model, v3(0.45, 5, 0.6), pane, Tones.Timber, TRIM)
		Build.part(model, v3(5.4, 0.4, 0.6), pane * at(0, 0.5, 0), Tones.Timber, TRIM)
		shutters(model, pane, 5.4, 5, o.Paint)
		-- Costados: una riostra en cada uno
		local flank = base * at(side * (w / 2 + 0.1), 1, 0) * A(0, side * -QUARTER, 0)
		Village.strut(model, flank, -d / 2 + 1, 0.4, -4, storey - 3.4, 1.1)
		Village.strut(model, flank, d / 2 - 1, 0.4, 4, storey - 3.4, 1.1)
	end
	Village.sconce(model, front * at(o.Mirror and -8 or 8, 9.6, 0))
	Village.ivy(model, base * at(if o.Mirror then 15 else -15, top - 1.6, -d / 2 - 2.4), 7, 8, rng)
	if floors > 1 then
		local face = base * at(0, storey, -d / 2 - 0.1)
		for _, side in { -1, 1 } do
			Village.strut(model, face, side * 11.8, 0, side * 11.8, storey - 2, 1.1)
			Village.strut(model, face, side * 18, 0.4, side * 12, storey * 0.6, 1)
			-- El canto del piso, que Kit deja en madera clara
			Build.part(
				model,
				v3(0.5, 1.7, d + 2.4),
				base * at(side * (w / 2 + 0.8), storey - 0.5, 0),
				Tones.Timber,
				TRIM
			)
			Build.part(model, v3(w + 2, 1.7, 0.5), base * at(0, storey - 0.5, side * (d / 2 + 0.8)), Tones.Timber, TRIM)
		end
		-- Los tres ventanales de arriba, con sus cuarterones
		for index = -1, 1 do
			Build.part(model, v3(0.45, 5.4, 0.6), face * at(index * 7.5, 6.4, -0.3), Tones.Timber, TRIM)
		end
		Build.part(model, v3(21, 0.45, 0.6), face * at(0, 7, -0.3), Tones.Timber, TRIM)
		slates(model, base * at(0, top, 0), w, 15, d, o.Wall, o.Seed)
		local gable = base * at(0, top, -d / 2 - 0.1)
		Village.strut(model, gable, -9.4, 7.6, 9.4, 7.6, 1)
		window(model, gable * at(0, 4, 0), 4.6, 4)
		Village.chimney(model, base * at(if o.Mirror then 10 else -10, top + 2, 6), 16, Tones.Stone)
	else
		-- Azotea: barandilla de cuerda por delante y un tragaluz
		local rail = base * at(0, top, -d / 2 - 1.6)
		for index = 0, 3 do
			Build.post(model, 0.8, 4, rail * at((index / 3 - 0.5) * (w + 2), 0, 0), Tones.Timber, TRIM)
		end
		Build.part(model, v3(w + 2, 0.3, 0.3), rail * at(0, 3.4, 0), Tones.Rope, CLOTH)
		Build.part(model, v3(w + 2, 0.3, 0.3), rail * at(0, 1.8, 0), Tones.Rope, CLOTH)
		local light = base * at(if o.Mirror then -9 else 9, top + 0.4, 3) * A(0.12, 0, 0)
		Build.part(model, v3(8, 2.2, 6), light, Tones.Timber, TRIM)
		Build.part(model, v3(6.4, 0.4, 4.4), light * at(0, 1, 0), Tones.Pane, GLOW)
		Build.part(model, v3(0.6, 0.5, 4.4), light * at(0, 1.1, 0), Tones.Timber, TRIM)
		Build.part(model, v3(6.4, 0.5, 0.6), light * at(0, 1.1, 0), Tones.Timber, TRIM)
	end
	return cabin
end

-- Fiesta y mercado ------------------------------------------------------------------------------------------

-- Lo que hay en el mostrador de cada puesto. `counter` = centro de la tabla, mirando hacia quien compra (-Z).
local GOODS: { [string]: (parent: Instance, counter: CFrame, floor: CFrame) -> () } = {
	Juice = function(parent, counter, floor)
		for index, tone in { rgb(186, 84, 40), rgb(196, 140, 48), rgb(98, 128, 58) } do
			local jug = counter * at(-9 + index * 2.6, 0, 0.2)
			Build.column(parent, 0.9, 2, jug, tone, { Material = M.Glass, CanCollide = false })
			Build.column(parent, 0.6, 0.6, jug * at(0, 2, 0), Tones.Pale, TRIM)
		end
		for index = 0, 3 do
			local fruit = counter
				* at(5 + (index % 2) * 1.7, 0.8 + math.floor(index / 3) * 1.2, (index % 3) * 0.7 - 0.6)
			Build.ball(parent, 1.7, fruit.Position, rgb(204, 128, 54), CLOTH)
		end
		Village.barrel(parent, floor * at(-11, 0, 4), 1.2)
	end,
	Fish = function(parent, counter, floor)
		local tray = counter * at(0, 0.7, 0) * A(-0.2, 0, 0)
		Build.part(parent, v3(17, 0.7, 3.6), tray, rgb(196, 214, 220), { Material = M.Glass, CanCollide = false })
		for index = 0, 4 do
			local tone = if index % 2 == 0 then rgb(98, 124, 146) else rgb(178, 112, 96)
			local fish = tray * at(-6.4 + index * 3.2, 0.7, 0) * A(0, 0.3, 0)
			Build.part(parent, v3(1.1, 0.8, 2.2), fish, tone, CLOTH)
			Build.part(parent, v3(0.6, 1.1, 1), fish * at(0, 0, 1.5) * A(0, math.pi, 0), tone, {
				Material = M.Fabric,
				Shape = Shape.Wedge,
				CanCollide = false,
				CastShadow = false,
			})
		end
		Village.crate(parent, floor * at(-10.4, 0, 4.4) * A(0, 0.2, 0), 3.6)
	end,
	Flowers = function(parent, counter, floor)
		for index = 0, 4 do
			local pot = counter * at(-8 + index * 4, 0, 0)
			Build.column(parent, 0.9, 1.4, pot, Tones.Clay, CLAY)
			Build.part(parent, v3(1.8, 1.2, 1.8), pot * at(0, 1.8, 0) * A(0.1, index, 0), Tones.IvyLight, LEAF)
			Build.part(
				parent,
				v3(1.4, 1.2, 1.4),
				pot * at(0, 2.7, 0) * A(0.4, index * 0.7, 0.3),
				BLOOMS[index % 4 + 1],
				CLOTH
			)
		end
		Village.clayPot(parent, floor * at(-11, 0.2, 4.4), 1.1)
		Village.clayPot(parent, floor * at(11, 0.2, 5), 0.9)
	end,
}

-- Puesto de mercado con toldo a rayas (unas 45 piezas). Se atiende hacia -Z. Devuelve el sitio de quien atiende.
function Village.stall(parent: Instance, base: CFrame, name: string, color: Color3, goods: string): CFrame
	local model = Build.model(parent, "Puesto")
	local w, d = 30, 19
	Build.part(model, v3(w, 1.4, d), base * at(0, 0.2, 0), Tones.Pale, PLANK)
	local floor = base * at(0, 0.9, 0)
	-- Fondo de cal con su marco
	Build.part(model, v3(w - 3, 11, 1), floor * at(0, 5.5, d / 2 - 1.4), Tones.Walls[1], WALL)
	Build.part(model, v3(w - 1.4, 1.4, 1.5), floor * at(0, 11.4, d / 2 - 1.4), Tones.Timber, TRIM)
	for _, side in { -1, 1 } do
		Build.post(model, 1.4, 16.4, floor * at(side * (w / 2 - 1), 0, d / 2 - 1.4), Tones.Timber, TIMBER)
		local pole = floor * at(side * (w / 2 - 1), 0, -d / 2 + 1)
		Build.post(model, 1.2, 12.6, pole, Tones.Timber, TIMBER)
		lantern(model, pole * at(side * -1.8, 12, 0), 1.2)
	end
	-- Mostrador
	local bar = floor * at(0, 0, -d / 2 + 3.6)
	Build.part(model, v3(w - 6, 2.6, 3), bar * at(0, 1.3, 0), Tones.Wood, PLANK)
	Build.part(model, v3(w - 8, 1.6, 0.4), bar * at(0, 1.4, -1.5), color, BOARD)
	Build.part(model, v3(w - 5, 0.5, 4.4), bar * at(0, 2.8, 0), Tones.Crate, PLANK)
	GOODS[goods](model, bar * at(0, 3.05, 0), floor)
	Village.awning(model, floor * at(0, 16.6, d / 2 - 0.6), floor * at(0, 12.8, -d / 2 - 2.6), w + 3, color)
	-- El letrero, sobre el toldo
	local sign = floor * at(0, 18.6, d / 2 - 1.8) * A(0, 0, 0.02)
	Build.part(model, v3(18, 5.4, 0.8), sign, Tones.Timber, TRIM)
	local board = Build.part(model, v3(16.6, 4.2, 1.2), sign, Tones.Teal, { CanCollide = false, CastShadow = false })
	Build.label(board, Enum.NormalId.Front, name, Tones.Cream)
	-- Quien atiende se sube a una tarima, para que se le vea por encima del género
	Build.part(model, v3(9, 1.4, 5), floor * at(0, 0.7, 1), Tones.Wood, PLANK)
	return floor * at(0, 1.4, 1)
end

-- Mesa larga con bancos y la merienda puesta (17 piezas). Corre a lo largo de X.
function Village.feast(parent: Instance, base: CFrame, rng: Random)
	local model = Build.model(parent, "Mesa")
	Build.part(model, v3(17, 0.6, 4.6), base * at(0, 3.3, 0), Tones.Pale, PLANK)
	Build.part(model, v3(17.3, 0.12, 1.7), base * at(0, 3.62, 0), Tones.Maroon, CLOTH)
	for _, side in { -1, 1 } do
		Build.part(model, v3(1, 3.2, 3.6), base * at(side * 6, 1.5, 0), Tones.Timber, TRIM)
		Build.part(model, v3(15.6, 0.5, 1.7), base * at(0, 2, side * 4.4), Tones.Pale, BOARD)
		Build.part(model, v3(12, 1.8, 0.7), base * at(0, 0.9, side * 4.4), Tones.Timber, TRIM)
		-- Jarra
		local jug = base * at(side * 3, 3.6, side * 0.9)
		Build.column(model, 0.55, 1.5, jug, Tones.Clay, CLAY)
	end
	for index = -2, 2 do
		local plate = base * at(index * 3.1 + 0.4, 3.6, (index % 2) * 2.2 - 1.1)
		Build.column(model, 0.95, 0.16, plate, Tones.Cream, { Material = M.SmoothPlastic, CanCollide = false })
	end
	local pie = base * at(rng:NextNumber(-1, 1), 3.7, 0)
	Build.column(model, 1.5, 0.8, pie, rgb(176, 124, 70), { Material = M.Fabric, CanCollide = false })
	Build.column(model, 1.1, 0.95, pie, rgb(132, 46, 52), { Material = M.Fabric, CanCollide = false })
	Build.part(model, v3(0.9, 1.3, 0.9), base * at(-6.4, 4.4, 0), Tones.Lamp, GLOW)
	Build.part(model, v3(1.3, 0.3, 1.3), base * at(-6.4, 5.2, 0), Tones.Iron, IRON)
end

-- El palo mayor de un barco hace de mástil de la fiesta: cofa, verga con la vela recogida y banderola (12 piezas).
-- Devuelve de dónde se cuelgan las guirnaldas.
function Village.mast(parent: Instance, base: CFrame, tall: number): Vector3
	local model = Build.model(parent, "Mastil")
	Build.column(model, 1.5, tall * 0.62, base * at(0, -1, 0), Tones.Wood, TIMBER)
	Build.column(model, 1, tall * 0.42, base * at(0, tall * 0.6, 0), Tones.Wood:Lerp(Tones.Pale, 0.4), TIMBER)
	for _, height in { 0.12, 0.42 } do
		Build.column(model, 1.75, 1, base * at(0, tall * height, 0), Tones.Iron, IRON)
	end
	-- Cofa
	local nest = base * at(0, tall * 0.64, 0)
	Build.column(model, 4, 0.9, nest, Tones.Pale, { Material = M.WoodPlanks, CanCollide = false })
	Build.column(model, 4.3, 2.4, nest * at(0, 0.9, 0), Tones.Timber, { Material = M.WoodPlanks, CanCollide = false })
	Build.column(model, 4.5, 0.6, nest * at(0, 2.6, 0), Tones.Iron, IRON)
	-- Verga y vela
	local yard = base * at(0, tall * 0.84, -1.3) * A(0, 0.3, 0.05)
	Build.column(model, 0.6, 26, yard * at(13, 0, 0) * A(0, 0, QUARTER), Tones.Timber, TRIM)
	for _, side in { -1, 1 } do
		local roll = yard * at(side * 6 + 5, -1, -0.4) * A(0, 0, QUARTER)
		Build.column(model, 1.3, 10, roll, Tones.Cream, { Material = M.Fabric, CanCollide = false, CastShadow = true })
	end
	local flag = base * at(0, tall - 1.6, 0) * A(0, 0.3, 0)
	Build.part(model, v3(0.3, 4, 8), flag * at(0, 0, 4.2) * A(0, 0, 0.06), Tones.Maroon, {
		Material = M.Fabric,
		Shape = Shape.Wedge,
		CanCollide = false,
	})
	Build.ball(model, 1.5, (base * at(0, tall + 1.2, 0)).Position, Tones.Gold, IRON)
	return (base * at(0, tall - 4.6, 0)).Position
end

-- Trampolín de lona sobre un bastidor de vigas (unas 20 piezas). Te lanza justo hasta `target`.
function Village.trampoline(parent: Instance, base: Vector3, radius: number, target: Vector3): Model
	local model = Build.model(parent, "Trampolin")
	local height = radius * 0.95
	local top = base + UP * (height + 0.5)
	local power = Kit.powerFor(top, target)
	local direction = Kit.aim(top, power, target)
	Kit.plate(model, at(base + UP * (height - 1)), radius + 1.1, 1.1, Tones.Timber, TIMBER)
	for index, layer in { { radius, Tones.Cream }, { radius * 0.5, Tones.Maroon } } :: { { any } } do
		local cloth = Kit.plate(model, at(base + UP * (height + index * 0.12)), layer[1], 0.3, layer[2], {
			Name = "Lona",
			Material = M.Fabric,
		})
		for _, piece in cloth do
			piece:SetAttribute("Bounce", power)
			piece:SetAttribute("BounceDir", direction)
		end
	end
	for index = 0, 3 do
		local angle = (index + 0.5) / 4 * TAU
		local foot = base + v3(math.cos(angle), 0, math.sin(angle)) * (radius * 0.86)
		Build.post(model, 1.3, height + 3, at(foot - UP * 3), Tones.Timber, TIMBER)
	end
	return model
end

-- Trastos ---------------------------------------------------------------------------------------------------

-- Barril del lobby (4 piezas).
function Village.barrel(parent: Instance, base: CFrame, size: number)
	Build.column(parent, 1.4 * size, 4.1 * size, base, Tones.Wood, TIMBER)
	Build.column(parent, 1.62 * size, 1.7 * size, base * at(0, 1.2 * size, 0), Tones.Wood, TRIM)
	for _, height in { 0.5, 3.2 } do
		Build.column(parent, 1.5 * size, 0.35 * size, base * at(0, height * size, 0), Tones.Iron, IRON)
	end
end

-- Caja con sus cantos y su aspa (4 piezas).
function Village.crate(parent: Instance, base: CFrame, size: number)
	local middle = base * at(0, size / 2, 0)
	Build.part(parent, Vector3.one * size * 0.94, middle, Tones.Crate, PLANK)
	Build.part(parent, v3(size, size * 0.16, size), middle * at(0, size * 0.42, 0), Tones.Wood, TRIM)
	Build.part(parent, v3(size, size * 0.16, size), middle * at(0, -size * 0.42, 0), Tones.Wood, TRIM)
	Build.part(parent, v3(size * 1.04, size * 0.15, size * 0.99), middle * A(0, 0, 0.62), Tones.Wood, TRIM)
end

-- Nasa vacía: la misma que luego anda suelta (client/View/Flotsam), pero dormida y a oscuras (5 piezas).
function Village.pot(parent: Instance, base: CFrame, size: number, wood: Color3)
	Build.part(parent, v3(5.6, 0.45, 3.8) * size, base * at(0, 0.22 * size, 0), wood:Lerp(Tones.Ink, 0.35), PLANK)
	Build.part(parent, v3(4.9, 2.1, 3.3) * size, base * at(0, 1.4 * size, 0), Tones.Ink, TIMBER)
	Build.part(parent, v3(5.4, 0.5, 3.7) * size, base * at(0, 1.1 * size, 0), wood, BOARD)
	Build.part(parent, v3(5.4, 0.5, 3.7) * size, base * at(0, 1.95 * size, 0) * A(0, 0, 0.02), wood, BOARD)
	Build.part(parent, v3(5.6, 0.4, 3.8) * size, base * at(0, 2.7 * size, 0) * A(0.03, 0, 0), wood, PLANK)
end

local POT_WOODS = { rgb(122, 90, 68), rgb(104, 82, 70), rgb(134, 108, 80), rgb(92, 92, 92) }

-- Boya (2 piezas).
function Village.buoy(parent: Instance, spot: CFrame, paint: Color3)
	Build.column(parent, 0.9, 2.4, spot, paint, TRIM)
	Build.column(parent, 0.95, 0.8, spot * at(0, 0.8, 0), Tones.Cream, TRIM)
end

-- Montón de nasas con su boya (5 piezas por nasa y 2 de la boya).
function Village.pots(parent: Instance, base: CFrame, count: number, rng: Random)
	local size = rng:NextNumber(1.05, 1.3)
	-- De dos en dos, y las de arriba cruzadas
	for index = 0, count - 1 do
		local layer, side = math.floor(index / 2), index % 2 * 2 - 1
		local alone = index == count - 1 and count % 2 == 1
		local spot = base * at(if alone then 0 else side * 3.1 * size, layer * 2.8 * size, 0)
		Village.pot(
			parent,
			spot * A(0, rng:NextNumber(-0.2, 0.2) + (if alone then 0.5 else 0), 0),
			size,
			POT_WOODS[rng:NextInteger(1, #POT_WOODS)]
		)
	end
	local paints = { Tones.Maroon, Tones.Teal, Tones.Mustard }
	Village.buoy(
		parent,
		base * at(4, 0.8, -3.4 * size) * A(1.2, rng:NextNumber(0, 3), 0),
		paints[rng:NextInteger(1, 3)]
	)
end

-- Red puesta a secar entre dos palos (13 piezas). Corre a lo largo de X.
function Village.net(parent: Instance, base: CFrame, wide: number, tall: number)
	for _, side in { -1, 1 } do
		Build.post(parent, 0.9, tall + 3, base * at(side * wide / 2, -2, 0) * A(0, 0, side * -0.06), Tones.Timber, TRIM)
	end
	local cord = { Material = M.Fabric, CanCollide = false, CastShadow = false } :: Build.Options
	Build.part(parent, v3(wide, 0.35, 0.35), base * at(0, tall, 0), Tones.Rope, cord)
	-- El tejido, en rombos
	local reach = math.min(tall * 0.8, 7)
	local count = math.max(3, math.round(wide / 4))
	for index = 0, count - 1 do
		local x = (index + 0.5) / count * wide - wide / 2
		for _, lean in { -1, 1 } do
			Build.part(
				parent,
				v3(0.16, reach * 1.2, 0.16),
				base * at(x, tall - reach / 2, 0) * A(0, 0, lean * 0.62),
				Tones.Rope,
				cord
			)
		end
	end
	for index = 1, 3 do
		Build.ball(
			parent,
			1.1,
			(base * at((index / 4 - 0.5) * wide, tall - reach, 0)).Position,
			if index == 2 then Tones.Mustard else Tones.Maroon,
			cord
		)
	end
end

-- Barca de remos con los ojos pintados, como la que luego muerde (16 piezas). La proa mira a -Z.
function Village.dinghy(parent: Instance, base: CFrame, paint: Color3, flipped: boolean?)
	local model = Build.model(parent, "Barca")
	local hull = if flipped then base * at(0, 2.2, 0) * A(0.05, 0, math.pi) else base
	local wood = { Material = M.WoodPlanks } :: Build.Options
	Build.part(model, v3(3.2, 0.5, 10), hull * at(0, 0.3, 1), paint:Lerp(Tones.Ink, 0.3), wood)
	for _, side in { -1, 1 } do
		local flank = hull * at(side * 2.1, 1.2, 1) * A(0, 0, side * -0.3)
		Build.part(model, v3(0.4, 2.2, 9.8), flank, paint, wood)
		Build.part(model, v3(0.5, 0.9, 9.9), flank * at(side * 0.08, 0.8, 0), Tones.Cream, BOARD)
		Build.part(model, v3(0.8, 0.4, 10), hull * at(side * 2.5, 2.4, 1), Tones.Timber, TRIM)
		local bow = hull * at(side * 1.3, 1.3, -5.7) * A(0, side * 0.46, 0)
		Build.part(model, v3(0.4, 2.2, 5), bow, paint, wood)
		Build.part(model, v3(0.8, 0.4, 5), bow * at(0, 1.1, 0), Tones.Timber, TRIM)
		local eye = bow * at(side * 0.24, 0.3, 0.6) * A(0, 0, QUARTER)
		Build.column(model, 0.7, 0.3, eye * at(0, -0.15, 0), Tones.Cream, TRIM)
		Build.column(model, 0.36, 0.4, eye * at(0, -0.2, 0), Tones.Ink, TRIM)
	end
	Build.part(model, v3(0.6, 3, 0.6), hull * at(0, 1.5, -8) * A(0.16, 0, 0), Tones.Timber, TRIM)
	Build.part(model, v3(4.8, 2.2, 0.4), hull * at(0, 1.4, 5.9), paint, wood)
	Build.part(model, v3(4.6, 0.3, 1.3), hull * at(0, 1.8, 2.4), Tones.Pale, BOARD)
end

export type ShipOptions = {
	Paint: Color3,
	Name: string?, -- en la popa
	Scale: number?,
	Mast: number?, -- cuánto mide el palo que le queda; sin él, solo el casco
	Sail: Color3?,
	Ribs: boolean?, -- a medio hacer (o a medio pudrir): las tracas de arriba, sin poner
}

-- Velero entero (unas 50 piezas): 66 de largo por 23 de ancho. `deck` = centro de su cubierta; la proa mira a -Z.
function Village.ship(parent: Instance, deck: CFrame, o: ShipOptions): Model
	local model = Build.model(parent, "Velero")
	local s = o.Scale or 1
	local wood = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
	local function piece(size: Vector3, spot: CFrame, tone: Color3, options: Build.Options): Part
		return Build.part(model, size * s, deck * at(spot.Position * s) * spot.Rotation, tone, options)
	end
	local function bar(from: Vector3, to: Vector3, wide: number, tone: Color3, options: Build.Options)
		piece(v3(wide, wide, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to), tone, options)
	end
	-- Media manga y altura de cada traca, de la quilla a la borda, y hasta dónde llega la proa
	local ribs = { { 2, -13 }, { 8, -9 }, { 10.8, -3.4 }, { 11.6, 2.6 } }
	local tips = { -31, -35, -39 }
	local paints = { Tones.Wood, o.Paint, Tones.Cream:Lerp(Tones.Pale, 0.12) }
	for _, side in { -1, 1 } do
		for index, paint in paints do
			if o.Ribs and index == 3 then
				continue
			end
			local a, b = ribs[index], ribs[index + 1]
			local dx, dy = side * (b[1] - a[1]), b[2] - a[2]
			local lean = math.atan2(-dx, dy)
			local wide = math.sqrt(dx * dx + dy * dy)
			local x, y = side * (a[1] + b[1]) / 2, (a[2] + b[2]) / 2
			piece(v3(1, wide + 0.5, 42), at(x, y, 5) * A(0, 0, lean + side * 0.03), paint, wood)
			local from, to = v3(x, y, -15), v3(side * 0.7, y + 0.8, tips[index])
			local bow = CFrame.lookAt((from + to) / 2, to) * A(0, 0, lean * 0.55)
			piece(v3(1, wide + 1, (to - from).Magnitude + 1), bow, paint, wood)
		end
		if o.Ribs then
			-- Cuadernas al aire
			for index = 0, 6 do
				local z = 24 - index * 6.4
				bar(v3(side * 10.4, -5, z), v3(side * 12, 6 - index % 3 * 1.6, z), 1.2, Tones.Pale, TIMBER)
			end
		else
			piece(v3(1.5, 0.8, 42), at(side * 11.7, 2.9, 5), Tones.Timber, TRIM)
			bar(v3(side * 11.4, 2.9, -15.6), v3(side * 0.6, 3.8, -40), 1.3, Tones.Timber, TRIM)
			for _, z in { 2, 13 } do
				local hole = at(side * 11.4, -0.8, z) * A(0, 0, side * -QUARTER)
				piece(v3(0.6, 3.4, 3.4), hole * A(0, 0, QUARTER), Tones.Timber, {
					Material = M.Wood,
					Shape = Shape.Cylinder,
					CanCollide = false,
				})
				piece(v3(0.9, 2.4, 2.4), hole * A(0, 0, QUARTER), Tones.Pane, {
					Material = M.Neon,
					Shape = Shape.Cylinder,
					CanCollide = false,
					CastShadow = false,
				})
			end
		end
		-- La punta de la cubierta
		local tip = CFrame.fromMatrix(v3(side * 5.4, -0.6, -26.5), v3(0, side, 0), v3(0, 0, -1), v3(-side, 0, 0))
		piece(v3(0.8, 21, 11), tip, Tones.Pale, {
			Material = M.WoodPlanks,
			Shape = Shape.Wedge,
		})
	end
	piece(v3(1.8, 2.4, 50), at(0, -13.6, 1), Tones.Timber, wood)
	bar(v3(0, -13.6, -23), v3(0, 5.4, -41), 1.7, Tones.Timber, wood)
	piece(v3(22, 0.8, 42), at(0, -0.6, 5), Tones.Pale, wood)
	bar(v3(0, 3, -36), v3(0, 9.6, -55), 1.2, Tones.Timber, TRIM)
	-- La popa, con su castillete, sus ventanas y su nombre
	piece(v3(22.4, 9, 1.2), at(0, -1.4, 26), Tones.Cream, wood)
	piece(v3(15, 6, 1.2), at(0, -8.4, 25.6), Tones.Wood, wood)
	piece(v3(1, 10.8, 5), at(0, -9.1, 28), Tones.Timber, wood) -- el timón, por debajo del nombre
	if not o.Ribs then
		piece(v3(20.4, 8, 12), at(0, 3.8, 19.4), Tones.Cream:Lerp(Tones.Pale, 0.2), wood)
		piece(v3(23, 1.2, 14.6), at(0, 8.2, 19.8), Tones.Timber, wood)
		piece(v3(5, 6, 0.6), at(0, 2.8, 13.2), Tones.Maroon, BOARD)
		for _, x in { -6.4, 0, 6.4 } do
			piece(v3(4, 3.4, 0.6), at(x, 3.6, 25.8), Tones.Pane, GLOW)
			piece(v3(0.5, 3.6, 0.8), at(x, 3.6, 25.9), Tones.Timber, TRIM)
		end
	end
	if o.Name then
		local plate = at(0, -1.6, 26.8) * A(0, math.pi, 0)
		piece(v3(14, 3.6, 0.6), plate, Tones.Timber, TRIM)
		local board = piece(v3(12.8, 2.6, 1), plate, Tones.Maroon, { CanCollide = false, CastShadow = false })
		Build.label(board, Enum.NormalId.Front, o.Name, Tones.Cream)
	end
	local mast = o.Mast or 0
	if mast > 0 then
		piece(v3(1.7, mast, 1.7), at(0, mast / 2 - 1, -4), Tones.Wood, TIMBER)
		local yard = at(0, mast * 0.84, -5) * A(0, 0.14, 0.05)
		piece(v3(25, 1.1, 1.1), yard, Tones.Timber, TRIM)
		local sail = o.Sail
		if sail then
			-- Tres paños, el del medio más corto: por ahí se rasgó
			for index, long in { 0.62, 0.42, 0.56 } do
				piece(
					v3(7.4, mast * long, 0.4),
					yard * at((index - 2) * 7.7, -mast * long / 2, -0.8) * A(-0.07, 0, (index - 2) * 0.03),
					if index == 2 then sail:Lerp(Tones.Pale, 0.3) else sail,
					{ Material = M.Fabric, CanCollide = false, CastShadow = true }
				)
			end
		end
		for _, side in { -1, 1 } do
			bar(v3(0, mast * 0.8, -4), v3(side * 11.4, 2.6, 4), 0.35, Tones.Rope, CLOTH)
		end
		bar(v3(0, mast * 0.9, -4), v3(0, 9, -53), 0.35, Tones.Rope, CLOTH)
	end
	return model
end

-- Ropa tendida entre dos puntos (1 pieza + 1 por prenda).
function Village.laundry(parent: Instance, from: Vector3, to: Vector3, rng: Random)
	Build.beam(parent, from, to, 0.2, 0.2, Tones.Rope, CLOTH)
	local tones = { Tones.Cream, Tones.Teal, Tones.Mustard, Tones.Maroon, Tones.Navy }
	local along = CFrame.lookAt(from, to)
	local length = (to - from).Magnitude
	local count = math.max(2, math.floor(length / 5))
	for index = 1, count do
		local tall = rng:NextNumber(2.6, 4.4)
		Build.part(
			parent,
			v3(0.2, tall, rng:NextNumber(2.4, 3.6)),
			along * at(0, -tall / 2, -(index - 0.5) / count * length) * A(0, 0, rng:NextNumber(-0.12, 0.12)),
			tones[(index + rng:NextInteger(0, 1)) % #tones + 1],
			CLOTH
		)
	end
end

-- Valla de cuerda por una fila de puntos (2 piezas por punto).
function Village.fence(parent: Instance, points: { Vector3 })
	for index, point in points do
		Build.post(parent, 0.9, 5, at(point - UP * 0.8), Tones.Timber, TRIM)
		local before = points[index - 1]
		if before then
			Build.beam(parent, before + UP * 3.4, point + UP * 3.4, 0.3, 0.3, Tones.Rope, CLOTH)
		end
	end
end

-- Subidas --------------------------------------------------------------------------------------------------

-- Rampa de tablones: se pisa igual que Kit.stairs, y lleva barandilla de cuerda y un farolito al pie (unas 20 piezas).
function Village.ramp(parent: Instance, from: Vector3, to: Vector3, width: number)
	local model = Build.model(parent, "Rampa")
	local length = (to - from).Magnitude
	local slope = CFrame.lookAt(from, to)
	Build.part(model, v3(width, 1.4, length + 1.6), slope * at(0, -0.7, -length / 2), Tones.Pale, PLANK)
	for index = 1, math.floor(length / 7) do
		Build.part(model, v3(width - 0.4, 0.4, 1), slope * at(0, 0.1, -index * 7 + 2), Tones.Wood, TRIM)
	end
	local spans = math.max(2, math.round(length / 14))
	for _, side in { -1, 1 } do
		local edge = side * (width / 2 + 0.2)
		Build.part(model, v3(1, 2.4, length + 1.6), slope * at(edge, -0.4, -length / 2), Tones.Timber, TRIM)
		for index = 0, spans do
			local foot = (slope * at(edge, 0, -index / spans * length)).Position
			Build.post(model, 0.9, 5, at(foot - UP), Tones.Timber, TRIM)
		end
		Build.part(model, v3(0.35, 0.35, length), slope * at(edge, 3.4, -length / 2), Tones.Rope, CLOTH)
	end
	local lamp = at(from) * slope.Rotation
	local flat = CFrame.lookAlong((lamp * at(width / 2 + 1.8, 0, 0)).Position, v3(from.X - to.X, 0, from.Z - to.Z))
	Village.hookLamp(model, flat)
end

-- Puente colgante de Kit con sus farolitos en las entradas (unas 25 piezas).
function Village.bridge(parent: Instance, from: Vector3, to: Vector3, width: number)
	local model = Kit.bridge(parent, from, to, width)
	local flat = CFrame.lookAt(from, v3(to.X, from.Y, to.Z))
	Village.hookLamp(model, flat * at(-width / 2 - 1.4, 0, 1.6) * A(0, -QUARTER, 0))
	Village.hookLamp(model, at(to) * flat.Rotation * at(width / 2 + 1.4, 0, -1.6) * A(0, QUARTER, 0))
end

-- Grúa de puerto con una nasa a medio subir (15 piezas). El brazo sale hacia -Z.
function Village.derrick(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Grua")
	Build.part(model, v3(7, 3, 7), base * at(0, 0.4, 0) * A(0, 0.2, 0), Tones.Stone, STONE)
	Build.post(model, 1.8, 20, base, Tones.Timber, TIMBER)
	local top, tip = (base * at(0, 17, 0)).Position, (base * at(0, 23, -13)).Position
	Build.beam(model, (base * at(0, 13, 3)).Position, tip, 1.5, 1.5, Tones.Timber, TRIM)
	Build.beam(model, (base * at(0, 19.6, 0)).Position, tip, 0.3, 0.3, Tones.Rope, CLOTH)
	Build.beam(model, top, (base * at(0, 1.6, 8)).Position, 0.3, 0.3, Tones.Rope, CLOTH)
	Build.part(model, v3(0.3, 10, 0.3), at(tip - UP * 5), Tones.Rope, CLOTH)
	Village.pot(model, at(tip - UP * 14.4) * base.Rotation * A(0.06, 0.5, 0.1), 1.5, POT_WOODS[1])
	Village.buoy(model, base * at(1.4, 6, -1) * A(0, 0, 0.2), Tones.Mustard)
	lantern(model, base * at(0, 14.6, 1.2), 1)
end

-- Letreros --------------------------------------------------------------------------------------------------

-- Tabla con marco y letras crema (2 piezas). `middle` = su centro; se lee desde -Z y, con `back`, también por detrás.
function Village.plaque(
	parent: Instance,
	middle: CFrame,
	wide: number,
	tall: number,
	text: string,
	paint: Color3,
	back: string?
)
	Build.part(parent, v3(wide + 1.6, tall + 1.4, 0.8), middle, Tones.Timber, TRIM)
	local board = Build.part(parent, v3(wide, tall, 1.2), middle, paint, { CanCollide = false, CastShadow = false })
	Build.label(board, Enum.NormalId.Front, text, Tones.Cream)
	if back then
		Build.label(board, Enum.NormalId.Back, back, Tones.Cream)
	end
end

-- Tabla colgada de un brazo de hierro, que se lee por los dos lados (4 piezas). El brazo sale de `corner` hacia -Z.
function Village.bracket(parent: Instance, corner: CFrame, text: string, paint: Color3)
	Build.part(parent, v3(0.5, 0.5, 11), corner * at(0, 0, -5.5), Tones.Iron, IRON)
	Build.part(parent, v3(0.4, 0.4, 5), corner * at(0, -1.7, -1.9) * A(0.75, 0, 0), Tones.Iron, IRON)
	local middle = corner * at(0, -3.4, -6.2) * A(-0.03, 0, 0)
	Build.part(parent, v3(0.7, 5.4, 9.4), middle, Tones.Timber, TRIM)
	local board = Build.part(parent, v3(1, 4.2, 8.2), middle, paint, { CanCollide = false, CastShadow = false })
	for _, side in { Enum.NormalId.Left, Enum.NormalId.Right } do
		-- Una franja baja: así el texto no parte la palabra en dos líneas
		local label = Build.label(board, side, text, Tones.Cream)
		label.AnchorPoint, label.Position = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5)
		label.Size = UDim2.fromScale(1, 0.44)
	end
end

-- Letrero a la altura de la vista, con su farolito (8 piezas).
function Village.sign(parent: Instance, base: CFrame, text: string)
	Build.post(parent, 1.2, 13.4, base * at(-7.4, -1, 0.4) * A(0, 0, 0.03), Tones.Timber, TIMBER)
	Build.post(parent, 1.2, 12.4, base * at(7.4, -1, 0.4), Tones.Timber, TIMBER)
	Village.plaque(parent, base * at(0, 8.6, 0) * A(0, 0, -0.02), 16, 5.4, text, Tones.Teal, text)
	Build.part(parent, v3(3.6, 0.5, 0.5), base * at(-9.2, 11.8, 0.4), Tones.Iron, IRON)
	lantern(parent, base * at(-10.6, 11.8, 0.4), 0.8)
end

-- Arco de entrada con tejadillo de pizarra (unas 24 piezas).
function Village.arch(parent: Instance, base: CFrame, width: number, front: string, back: string)
	local model = Build.model(parent, "Arco")
	for _, side in { -1, 1 } do
		local foot = base * at(side * width / 2, 0, 0)
		Build.part(model, v3(4.4, 5, 4.4), foot * at(0, 0.4, 0) * A(0, 0.1, 0), Tones.Stone, STONE)
		Build.post(model, 1.9, 24, foot, Tones.Timber, TIMBER)
		Build.beam(
			model,
			(foot * at(0, 16, 0)).Position,
			(foot * at(side * -6, 22.4, 0)).Position,
			1.1,
			1.1,
			Tones.Timber,
			TRIM
		)
		lantern(model, foot * at(side * -4.4, 20, -1.2), 1.4)
	end
	Build.part(model, v3(width + 7, 1.8, 2.4), base * at(0, 23.4, 0), Tones.Timber, TRIM)
	for _, side in { -1, 1 } do
		for row = 0, 1 do
			local slope = base * at(0, 26.4 + row * 1.5, side * (2.9 - row * 1.9)) * A(side * 0.72, 0, 0)
			Build.part(model, v3(width + 11 - row, 0.9, 3.4), slope, Tones.Roof[row + 1], SLATE)
		end
	end
	Build.part(model, v3(width + 11.6, 1.1, 1.3), base * at(0, 29.4, 0), Tones.Timber, TRIM)
	Village.plaque(model, base * at(0, 19, 0), width * 0.6, 5.2, front, Tones.Maroon, back)
end

return Village
