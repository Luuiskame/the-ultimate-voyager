--!strict
-- Isla 9, Jolt Isle: la lavandería del archipiélago. La ropa se seca de un fogonazo, cada tejado lleva su pararrayos y siempre
-- falta un calcetín. Lo alto de la isla es la cama de la jefa: el llano es el colchón; los cuatro mástiles, sus patas; al fondo
-- está el cabecero, y por los escalones cae hasta la hierba la colcha que alguien le ha quitado, con su enchufe. Se sube por
-- montones de colchones.
--
-- Dónde va cada mástil lo dice BossConfig, porque de ellos depende la pelea; la bola de la punta la dibuja la jefa, que es quien
-- la quema.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local Layout = require(script.Parent.Layout)
local T = require(script.Parent.Parent.TerrainBuilder)
local Village = require(script.Parent.Parent.Village)

type Stop = RouteConfig.Stop

local M = Enum.Material
local Tones = Village.Tones
local at3, A = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local QUARTER = math.pi / 2
local EAST, WEST, NORTH = Vector3.xAxis, -Vector3.xAxis, -Vector3.zAxis

local GROUND = 7
local ONE, TWO = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2
local THREE, FOUR = GROUND + Kit.STOREY * 3, GROUND + Kit.STOREY * 4
local LAIR: Common.Lair = {
	At = Vector2.new(-50, -14),
	Floor = 62,
	Rim = 70,
	Bowl = 74,
	In = 82,
	Out = 94,
	Cone = 112,
}
local MASTS = BossConfig.manta.Masts
-- Los montones de colchones: ángulo desde el centro del llano, distancia y altura. Y lo que dice cada etiqueta, de abajo
-- arriba.
local CLIMB = { { -0.4, 126, 44 }, { -0.18, 121, 54 }, { 0.04, 114, 64 }, { 0.26, 102, 74 } }
local SNOOZE = { "FIVE MORE MINUTES", "THREE MORE MINUTES", "ONE MORE MINUTE", "SHE IS AWAKE" }
-- La colcha: por qué z baja y, en cada escalón (los de PLAN), dónde está el canto y a qué altura se pisa.
local QUILT_Z = 41
local BRAND = { 9, 3 } -- fila y columna del retal con el rayo
local QUILT = { { 60, FOUR }, { 82, THREE }, { 104, TWO }, { 126, ONE }, { 143, GROUND } }

local PLAN: Layout.Plan = {
	Slope = {
		Lair = LAIR,
		Tiers = { { 112, FOUR }, { 129, THREE }, { 147, TWO }, { 165, ONE } },
		Open = { { -0.1, 0.62 } },
	},
	Blocks = {
		-- La pared de los colchones y los escalones de la colcha
		{ 45, -8, 30, 140, FOUR, GROUND },
		{ 71, QUILT_Z, 22, 42, THREE, GROUND },
		{ 93, QUILT_Z, 22, 42, TWO, GROUND },
		{ 115, QUILT_Z, 22, 42, ONE, GROUND },
		{ 47, 73, 32, 22, THREE, GROUND },
		{ 58, -96, 20, 36, THREE, GROUND },
		{ 108, -102, 104, 96, ONE },
		{ 104, -111, 72, 56, TWO },
		{ 80, -78, 24, 14, TWO, ONE },
		{ 84, 158, 84, 64, ONE },
		{ 78, 162, 52, 44, TWO },
		{ -128, 168, 60, 48, ONE },
		{ -92, -206, 56, 44, ONE },
		-- Medios escalones
		{ 114, 150, 20, 22, 28, ONE },
		{ -128, 204, 26, 24, 14, GROUND },
		{ -92, -172, 28, 24, 14, GROUND },
	},
	Crags = {
		{ 214, 146, 28, 22, 8, 0.3 },
		{ 196, -176, 30, 24, 10, -0.24 },
		{ -210, 148, 26, 22, 8, 0.4 },
		{ 34, 226, 26, 22, 7, -0.3 },
	},
	Ramps = {
		{ 128, -12, 128, -54, 16 },
		{ 134, -76.5, 92, -76.5, 12 },
		{ 118, 84, 118, 126, 12 },
	},
	Lodges = {
		{
			X = 177.5,
			Z = -112,
			Door = EAST,
			Floors = 1,
			Wall = 3,
			Paint = Tones.Teal,
			Note = "DO NOT IRON IN THE RAIN",
		},
		{
			X = 90,
			Z = 108.5,
			Door = NORTH,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "SOCKS IN: 40. SOCKS OUT: 39.",
		},
		{
			X = 96,
			Z = -177,
			Door = NORTH,
			Floors = 2,
			Wall = 5,
			Paint = Tones.Navy,
			Note = "MY HAIR IS FINE. STOP ASKING.",
			Bridge = { 104, -150 },
		},
		{
			X = 15,
			Z = 156,
			Door = WEST,
			Floors = 2,
			Wall = 4,
			Paint = Tones.Teal,
			Mirror = true,
			Note = "RUBBER BOOTS OR REGRET",
			Bridge = { 42, 148 },
		},
		{
			X = -80.5,
			Z = 166,
			Door = EAST,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Navy,
			Note = "SHE SNORES. THE SKY ANSWERS.",
		},
		{
			X = -137.5,
			Z = -204,
			Door = WEST,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "OPEN ON DRY DAYS (NEVER)",
		},
	},
	Loot = { { 128, -128 }, { 66, 174 }, { -138, 160 } },
	Paths = {
		{ 212, 30, 154, 14 },
		{ 148, 10, 129, -6 },
		{ 158, 22, 152, 70 },
		{ 146, 76, 122, 82 },
	},
	Fences = {
		{ { 157, -58 }, { 157, -74 }, { 157, -90 }, { 157, -106 } },
	},
	Beds = { { 176, 46 }, { 166, 0 }, { 134, 70 }, { -56, 138 }, { 60, 96 }, { 196, -80 } },
	Pots = { { 190, 58, 3 }, { -158, -226, 3 } },
	Boats = { { 216, 98, 0.5, Tones.Teal, true } },
	Lamps = {
		{ 164, -2, 0.4 },
		{ 166, 80, 2 },
		{ 104, 80, 0.6 },
		{ 8, 124, 1 },
		{ 206, -88, -0.5 },
		{ -46, 148, 1.2 },
	},
	Barrels = { { 142, -62, 1.1 }, { 112, 178, 1.2 }, { 194, -142, 1.1 } },
	Crates = { { 146, -68, 4, 0.4 }, { 50, 132, 4.2, 0.2 }, { -106, 150, 4, -0.3 } },
	Clay = { { 108, 88, 1 }, { 194, -92, 1.1 } },
	Laundry = { { 190, 74, 216, 84 }, { -152, 150, -152, 186 } },
	Signs = {
		{ 194, 4, 1.9, "JOLT LAUNDRY\nDRIES IN\nONE FLASH" },
		{ 160, 52, 1.7, "ELECTRIC\nBLANKET\nDO NOT FOLD" },
		{ 152, -24, 1.9, "LOST: 1 SOCK\nREWARD:\n1 SOCK" },
	},
}
-- Cubas de lavar: x, z y tamaño
local TUBS = { { 168, -20, 1 }, { 184, -32, 0.8 }, { -112, 178, 1.1 }, { 64, 146, 0.8 } }

local Island: Common.Island = {} :: any

Island.Top = 78

function Island.height(stop: Stop): T.HeightFn
	return Layout.ground(stop, {
		Level = GROUND,
		Wobble = 27,
		Seed = 131.7,
		Beach = 34,
		Land = M.Grass,
		Lair = LAIR,
		Floor = M.Slate,
		Rim = M.Basalt,
	})
end

local WOOD = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local CLOTH = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local DRAPE = { Material = M.SmoothPlastic, CanCollide = false, CastShadow = true } :: Build.Options
local MATTRESS = { Material = M.SmoothPlastic, CastShadow = true } :: Build.Options
local PATCHES = { Tones.Maroon, Tones.Cream, Tones.Teal, Tones.Mustard, Tones.Navy }

-- Ropa tendida ----------------------------------------------------------------------------------------------

-- Trozo de tela en el plano de la cuerda. `hook` = de dónde cuelga la prenda, de cara a -Z; `s` = su tamaño; `spot` = dónde va
-- (x, y), su ancho, su alto y, si es un adorno, lo que abulta de más: así se ve por los dos lados.
local function rag(parent: Instance, hook: CFrame, s: number, spot: { number }, tone: Color3, turn: number?)
	local size = v3(spot[3], spot[4], 0.8 + (spot[5] or 0)) * s
	Build.part(parent, size, hook * at3(spot[1] * s, spot[2] * s, 0) * A(0, 0, turn or 0), tone, DRAPE)
end

local function pins(parent: Instance, hook: CFrame, s: number, reach: number)
	for _, side in { -1, 1 } do
		Build.part(
			parent,
			v3(1, 3.6, 2) * s,
			hook * at3(side * reach * s, 0.4 * s, 0) * A(0, 0, side * 0.1),
			Tones.Pale,
			TRIM
		)
	end
end

-- El calcetín (9 piezas). Solo hay uno.
local function sock(parent: Instance, hook: CFrame, s: number)
	rag(parent, hook, s, { 0, -1.6, 7.4, 3.2 }, Tones.Cream)
	rag(parent, hook, s, { 0, -8.4, 6.6, 11 }, Tones.Mustard)
	for index = 0, 1 do
		rag(parent, hook, s, { 0, -6 - index * 4, 6.9, 1.7, 0.3 }, Tones.Maroon)
	end
	rag(parent, hook, s, { -4.4, -15.6, 10, 6 }, Tones.Mustard, 0.04)
	rag(parent, hook, s, { 1, -14.8, 6, 5.6, 0.3 }, Tones.Cream, 0.3)
	rag(parent, hook, s, { -10.4, -15.4, 4.4, 5.6, 0.3 }, Tones.Cream, 0.04)
	pins(parent, hook, s, 2.8)
end

-- Unos calzones largos (14 piezas).
local function longJohns(parent: Instance, hook: CFrame, s: number)
	rag(parent, hook, s, { 0, -8, 14, 15 }, Tones.Maroon)
	rag(parent, hook, s, { 0, -0.8, 8, 1.8, 0.3 }, Tones.Cream)
	rag(parent, hook, s, { 3.6, -11.4, 4.2, 4.2, 0.3 }, Tones.Teal, 0.2)
	for _, side in { -1, 1 } do
		rag(parent, hook, s, { side * 9.4, -6.4, 9, 5 }, Tones.Maroon, side * 0.62)
		rag(parent, hook, s, { side * 4, -21.4, 6.2, 14 }, Tones.Maroon, side * 0.06)
		rag(parent, hook, s, { side * 4.4, -28, 6.6, 1.8, 0.3 }, Tones.Cream, side * 0.06)
	end
	for index = 0, 2 do
		rag(parent, hook, s, { 0, -3.4 - index * 3.4, 1.1, 1.1, 0.4 }, Tones.Cream, 0.4)
	end
	pins(parent, hook, s, 5.6)
end

-- Colcha de retales (2 pinzas y 1 pieza por retal).
local function patchwork(parent: Instance, hook: CFrame, columns: number, rows: number, size: number, shift: number)
	for row = 1, rows do
		for column = 1, columns do
			local x = (column - (columns + 1) / 2) * size
			local tone = PATCHES[(column * 2 + row + shift) % #PATCHES + 1]
			rag(parent, hook, 1, { x, -(row - 0.5) * size, size, size, (column + row) % 2 * 0.3 }, tone)
		end
	end
	pins(parent, hook, 1.2, columns * size * 0.4)
end

-- Sábana que se secó demasiado: el borde de abajo, hecho carbón y todavía con chispas (8 piezas).
local function burnt(parent: Instance, hook: CFrame, wide: number, tall: number, rng: Random)
	rag(parent, hook, 1, { 0, -tall / 2, wide, tall }, Tones.Cream)
	rag(parent, hook, 1, { 0, -tall + 1.6, wide + 0.2, 3.4, 0.3 }, Tones.Ink, 0.03)
	for index = 0, 2 do
		local x = (index - 1) * wide * 0.3
		local bite = rng:NextNumber(2.6, 5)
		rag(parent, hook, 1, { x, -tall + 3, bite, bite, 0.3 }, Tones.Ink, 0.78)
	end
	Build.part(parent, v3(wide * 0.5, 0.5, 1.3), hook * at3(wide * 0.14, -tall + 0.1, 0), Tones.Ember, {
		Material = M.Neon,
		CanCollide = false,
		CastShadow = false,
	})
	pins(parent, hook, 1.1, wide * 0.3)
end

-- Tendedero de gigante, entre dos mástiles (11 piezas). Devuelve la cuerda: de cara a -Z, con X a lo largo.
local function gallows(parent: Instance, from: Vector3, to: Vector3, tall: number): CFrame
	for _, foot in { from, to } do
		local post = at3(foot)
		Build.post(parent, 5, 3, post * at3(0, -1, 0), Tones.StoneDark, { Material = M.Slate })
		Build.post(parent, 1.9, tall + 3, post, Tones.Timber, TIMBER)
		for ring = 0, 1 do
			Build.part(parent, v3(2.4, 0.9, 2.4), post * at3(0, tall * (0.3 + ring * 0.3), 0), Tones.Iron, IRON)
		end
		Build.ball(parent, 2.8, foot + UP * (tall + 3.6), Tones.Gold, IRON)
	end
	Build.beam(parent, from + UP * tall, to + UP * tall, 0.6, 0.6, Tones.Rope, CLOTH)
	local middle = (from + to) / 2 + UP * tall
	return CFrame.lookAlong(middle, (to - from).Unit:Cross(UP))
end

-- Lo demás --------------------------------------------------------------------------------------------------

-- Pararrayos con lo último que pescó (unas 15 piezas).
local function rod(parent: Instance, foot: CFrame, tall: number, index: number)
	Build.post(parent, 3, 1.4, foot, Tones.StoneDark, { Material = M.Slate })
	Build.post(parent, 0.9, tall, foot, Tones.Iron, { Material = M.Metal, CastShadow = true })
	for ring = 1, 3 do
		Build.part(
			parent,
			v3(2.4, 0.5, 2.4),
			foot * at3(0, tall - 1 - ring * 2, 0) * A(0, ring * 0.5, 0),
			Tones.Gold,
			IRON
		)
	end
	Build.ball(parent, 2, (foot * at3(0, tall + 0.6, 0)).Position, Tones.Gold, IRON)
	local catch = foot * at3(0, tall - 7, -1.2)
	if index % 3 == 0 then
		sock(parent, catch * at3(0, 1, 0) * A(0, 0, -0.2), 0.42)
	elseif index % 3 == 1 then
		-- Una cometa. Mala idea
		Build.part(parent, v3(5, 5, 0.4), catch * A(0, 0, 0.62), Tones.Teal, DRAPE)
		Build.part(parent, v3(0.5, 7.4, 0.6), catch * A(0, 0, -0.16), Tones.Timber, TRIM)
		for bow = 1, 3 do
			local knot = catch * at3(0.6 + bow * 0.7, -3 - bow * 2, 0)
			Build.part(parent, v3(1.8, 0.8, 0.5), knot * A(0, 0, bow % 2 * 0.9 - 0.45), Tones.Maroon, CLOTH)
		end
	else
		longJohns(parent, catch * at3(0, 2, 0) * A(0, 0, 0.14), 0.36)
	end
end

-- Cuba con su agua, su espuma y su tabla de lavar (unas 15 piezas).
local function tub(parent: Instance, base: CFrame, s: number, rng: Random)
	Build.column(parent, 6.4 * s, 6.4 * s, base * at3(0, -1, 0), Tones.Wood, WOOD)
	for _, height in { 0.6, 4 } do
		Build.column(parent, 6.7 * s, 0.8 * s, base * at3(0, height * s, 0), Tones.Iron, IRON)
	end
	Build.column(parent, 5.7 * s, 0.4, base * at3(0, 5.2 * s, 0), Tones.Teal, CLOTH)
	for index = 0, 5 do
		local far = if index == 0 then 0 else 3.6
		local spot = base * A(0, index * 1.26, 0) * at3(far * s, 5.8 * s, 0)
		Build.ball(parent, rng:NextNumber(2.4, 4.4) * s, spot.Position, Tones.Cream, CLOTH)
	end
	local board = base * at3(-4 * s, 4.6 * s, -4.6 * s) * A(-0.42, 0.5, 0)
	Build.part(parent, v3(4.4, 8, 0.6) * s, board, Tones.Pale, TRIM)
	for index = 0, 3 do
		Build.part(parent, v3(3.4, 0.5, 1) * s, board * at3(0, (index - 1) * 1.3 * s, 0), Tones.Sill, IRON)
	end
end

-- Montón de colchones con su etiqueta (2 piezas por colchón y unas 10 más). `top` = centro de donde se pisa, de cara al mar.
local function pile(parent: Instance, top: CFrame, label: string, rng: Random)
	local wide, deep = 16.6, 15
	-- Hasta el suelo más bajo que tenga debajo
	local low = top.Y
	for _, x in { -0.4, 0.4 } do
		for _, z in { -0.4, 0.4 } do
			local corner = top * at3(x * wide, 0, z * deep)
			low = math.min(low, Build.groundY(corner.X, corner.Z) or low)
		end
	end
	local bed = 2.4 -- lo que levanta el somier
	local drop = top.Y - low - bed
	local count = math.max(math.round(drop / 5.2), 1)
	local thick = drop / count
	for index = 1, count do
		local spot = top * at3(0, -(index - 0.5) * thick, 0)
		if index > 1 then
			local shift = at3(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.6, 0.6))
			spot *= shift * A(0, rng:NextNumber(-0.08, 0.08), 0)
		end
		-- De funda en funda, uno de color y uno crudo; el centro sobresale, que es blando
		local tone = if index % 2 == 0 then Tones.Cream else PATCHES[(index + #label) % 2 * 2 + 1]
		Build.part(parent, v3(wide - 1.4, thick, deep - 1.4), spot, tone, MATTRESS)
		Build.part(parent, v3(wide, thick - 1.5, deep), spot, tone, MATTRESS)
	end
	-- La cama de abajo del todo, con su piecero
	local frame = top * at3(0, -drop, 0)
	Build.part(parent, v3(wide + 0.8, 1.4, deep + 0.8), frame * at3(0, -0.7, 0), Tones.Wood, WOOD)
	Build.part(parent, v3(wide, 5, 1), frame * at3(0, 0.6, -deep / 2 - 0.9), Tones.Wood, WOOD)
	for _, side in { -1, 1 } do
		local post = frame * at3(side * (wide / 2 + 0.2), -bed - 1, -deep / 2 - 0.9)
		Build.post(parent, 1.6, 9, post, Tones.Timber, TIMBER)
		Build.ball(parent, 2.4, (post * at3(0, 9.8, 0)).Position, Tones.Gold, IRON)
	end
	-- La almohada y la sábana remetida
	local pillow = top * at3(-2.6, 0.7, 4.4) * A(0, 0.16, 0)
	Build.part(parent, v3(8.6, 1.2, 4), pillow, Tones.Cream, CLOTH)
	Build.part(parent, v3(7.4, 1.9, 3), pillow, Tones.Cream, CLOTH)
	local tag =
		Build.part(parent, v3(14, 4.6, 0.5), top * at3(0, -2.7, -deep / 2 - 0.4) * A(0, 0, -0.03), Tones.Cream, DRAPE)
	Build.label(tag, Enum.NormalId.Front, label, Tones.Maroon)
	Build.part(parent, v3(14.6, 0.4, 3.4), top * at3(0, 0.1, -deep / 2 + 0.9), Tones.Maroon, CLOTH)
end

-- La colcha que le han quitado: cae escalón a escalón y acaba en flecos (72 piezas).
local function covers(parent: Instance, place: Layout.Layout)
	local size, columns = 9.6, 4
	-- Por dónde pasa la tela: encima de cada escalón y, colgando un poco suelta, de uno a otro
	local line = { place:at(QUILT[1][1] - 18, QUILT[1][2] + 0.7, QUILT_Z) }
	for index, step in QUILT do
		table.insert(line, place:at(step[1] + (if index < #QUILT then 0.9 else 0), step[2] + 0.7, QUILT_Z))
		local below = QUILT[index + 1]
		if below then
			table.insert(line, place:at(step[1] + 3.4, below[2] + 0.7, QUILT_Z))
		end
	end
	local row = 0
	for index = 2, #line do
		local from, to = line[index - 1], line[index]
		local long = (to - from).Magnitude
		local count = math.round(long / 11)
		for piece = 1, count do
			row += 1
			local middle = CFrame.lookAt(from:Lerp(to, (piece - 0.5) / count), to)
			for column = 1, columns do
				local spot = middle * at3((column - (columns + 1) / 2) * size, (column + row) % 2 * 0.25, 0)
				-- El retal que lleva la marca de la casa: un rayo
				local brand = row == BRAND[1] and column == BRAND[2]
				local tone = if brand then Tones.Ink else PATCHES[(column * 2 + row) % #PATCHES + 1]
				Build.part(parent, v3(size, 0.8, long / count + 0.5), spot, tone, DRAPE)
				if brand then
					for _, bar in { { 0.9, -3.2, 5.6, -0.5 }, { 0, 0, 4.6, 0.9 }, { -0.9, 3.2, 5.6, -0.5 } } do
						local bolt = spot * at3(bar[1], 0.4, bar[2]) * A(0, bar[4], 0)
						Build.part(parent, v3(1.7, 0.4, bar[3]), bolt, Tones.Mustard, CLOTH)
					end
				end
			end
		end
	end
	local hem = CFrame.lookAt(line[#line], line[#line] + EAST)
	for index = 0, 7 do
		local tassel = hem * at3((index - 3.5) * size / 2, -0.2, -1.6)
		Build.part(parent, v3(1.6, 0.5, 3.6), tassel * A(0, index % 3 * 0.12 - 0.12, 0), Tones.Cream, CLOTH)
	end
end

-- El enchufe de la colcha, tirado en la hierba (12 piezas). `base` = en el suelo, con las clavijas hacia -Z; `from` = de dónde
-- viene el cable.
local function plug(parent: Instance, base: CFrame, from: Vector3)
	local model = Build.model(parent, "Enchufe")
	local body = base * at3(0, 3.4, 0) * A(0, 0, 0.14)
	Build.part(model, v3(10, 7, 9), body, Tones.Cream, MATTRESS)
	Build.part(model, v3(11, 5.6, 6), body, Tones.Cream, MATTRESS)
	Build.part(model, v3(11.4, 8.2, 1.8), body * at3(0, 0, -4.4), Tones.Maroon, MATTRESS)
	Build.part(model, v3(6, 4.6, 5), body * at3(0, 0, 6.4), Tones.Cream, MATTRESS)
	for _, side in { -1, 1 } do
		Build.part(model, v3(1.2, 3, 7), body * at3(side * 3, 0, -8.6), Tones.Gold, { Material = M.Metal })
	end
	-- El cable, con sus vueltas
	local start = (body * at3(0, -0.6, 8.6)).Position
	local line = { start, (base * at3(5, 0.7, 13)).Position, (base * at3(-4, 0.7, 17)).Position, from }
	for index = 2, #line do
		Build.beam(model, line[index - 1], line[index], 1.5, 1.5, Tones.Ink, CLOTH)
		Build.ball(model, 1.7, line[index], Tones.Ink, CLOTH)
	end
end

-- El cabecero de su cama, con las almohadas (20 piezas). `base` = en el borde de la guarida, mirando al llano.
local function headboard(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Cabecero")
	for index = -2, 2 do
		local tall = 54 - math.abs(index) * 6
		local tone = if index % 2 == 0 then Tones.Wood else Tones.Wood:Lerp(Tones.Timber, 0.4)
		Build.part(model, v3(17, tall, 2.4), base * at3(index * 17, tall / 2 - 6, 0), tone, WOOD)
	end
	for _, side in { -1, 1 } do
		Build.post(model, 5, 58, base * at3(side * 45, -8, 0), Tones.Timber, TIMBER)
		Build.ball(model, 8, (base * at3(side * 45, 53, 0)).Position, Tones.Gold, IRON)
		local pillow = base * at3(side * 26, 4, -8) * A(0.42, side * 0.08, side * 0.04)
		Build.part(model, v3(28, 5, 15), pillow, Tones.Cream, MATTRESS)
		Build.part(model, v3(25, 8, 12.4), pillow, Tones.Cream, MATTRESS)
	end
	-- La luna, recortada, y dos estrellas
	local moon = base * at3(0, 36, -1.1) * A(-QUARTER, 0, 0)
	Build.column(model, 7.4, 0.8, moon, Tones.Cream, CLOTH)
	Build.column(model, 6.2, 1, moon * at3(3.6, 0, -1.4), Tones.Wood, TRIM)
	for _, star in { { -17, 30, 4.4 }, { 18, 34, 3.4 } } do
		Build.part(
			model,
			v3(star[3], star[3], 0.8),
			base * at3(star[1], star[2], -1.5) * A(0, 0, 0.78),
			Tones.Cream,
			CLOTH
		)
	end
	Village.plaque(model, base * at3(0, 19, -2.2) * A(0, 0, 0.02), 50, 9, "HOME SHOCK HOME", Tones.Maroon)
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 97, Village.Skins.Gloom)
	local rng = place.Rng
	for _, spot in TUBS do
		place:keep(spot[1], spot[2], 10)
	end
	-- Que nada tape la subida ni la colcha al llegar por el camino
	place:clear(place:at(150, 0, 0), place:at(76, 0, -36), 16)
	place:clear(place:at(232, 0, 30), place:at(130, 0, QUILT_Z), 34)
	place:keep(172, 64, 14)
	place:keep(112, -122, 30)
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
		local side = if house.Mirror then 1 else -1
		local model = Build.model(parent, "Pararrayos")
		if house.Floors > 1 then
			rod(model, roof * at3(0, 14.6, -11), 17, index)
		else
			local foot = roof * at3(side * 11, 0, 7)
			rod(model, foot, 23, index)
			local far = roof * at3(side * -15, 0, -8)
			Build.post(model, 0.9, 10, far, Tones.Timber, TRIM)
			Village.laundry(model, (foot * at3(0, 11, 0)).Position, (far * at3(0, 9.6, 0)).Position, rng)
		end
	end
	place:build(PLAN)

	-- La cama: los cuatro mástiles, el cabecero y, colgando por fuera, la colcha
	local home = place:spot(LAIR.At.X, LAIR.At.Y)
	for index = 0, MASTS.Count - 1 do
		local angle = (index + 0.5) / MASTS.Count * math.pi * 2
		local foot = at3(home + v3(math.cos(angle), 0, math.sin(angle)) * MASTS.Reach) * A(0, -angle, 0)
		local mast = Build.model(folder, "Mastil")
		Build.post(mast, 6, 3.4, foot * at3(0, -1.4, 0), Tones.StoneDark, { Material = M.Slate })
		Build.post(mast, 1.7, MASTS.Height, foot, Tones.Timber, { Material = M.Wood, CastShadow = true })
		for ring = 1, 3 do
			local band = foot * at3(0, MASTS.Height - ring * 3.2, 0) * A(0, ring * 0.5, 0)
			Build.part(mast, v3(2.6, 0.7, 2.6), band, Tones.Gold:Lerp(Tones.Clay, 0.6), IRON)
		end
	end
	local far = Common.ring(LAIR, math.pi, LAIR.In + 3)
	headboard(folder, Common.facing(place:at(far.X, LAIR.Rim, far.Y), home))
	covers(Build.model(folder, "Colcha"), place)
	plug(folder, place:frame(172, 62, -1.9), place:spot(143, 56, 0.7))
	Common.climb(stop, folder, LAIR, CLIMB, place.Avoid, function(frame, _, index)
		pile(Build.model(folder, "Colchones"), frame * A(0, -QUARTER, 0), SNOOZE[index], rng)
	end)

	-- La colada de gigante, en lo alto del bloque del norte; y la que se secó demasiado, en el del sur
	local lines = Build.model(folder, "Tendederos")
	local big = gallows(lines, place:spot(80, -92), place:spot(136, -135), 31)
	patchwork(lines, big * at3(-22, 0, 0), 4, 4, 5.4, 1)
	longJohns(lines, big * at3(1, 0, 0), 0.84)
	sock(lines, big * at3(24, 0, 0), 1.1)
	local flash = gallows(lines, place:spot(58, 144), place:spot(96, 180), 24)
	for index = -1, 1 do
		burnt(lines, flash * at3(index * 15.4, 0, 0), 11.6, 13 + index * 2, rng)
	end
	for _, spot in TUBS do
		tub(folder, place:frame(spot[1], spot[2], spot[1]), spot[3], rng)
	end

	place:plant(97, 36, 29, { Palm = 0.14, Tree = 0, Bush = 0.34, Dead = 0.3, Rock = place.Skin.Stone })
end

return Island
