--!strict
-- El Faro Viejo, la última parada: la isla de los primeros fareros, abandonada, y el teatro de Su Piojeza. De la linterna
-- salen todos los hilos, que son la luz robada: unos llevan juguetes y trozos de barco; otros se meten en el mar, donde flota
-- el Tragamares; y del más corto cuelga, encima del escenario, el títere con el que lo manejaba, con el trono vacío en la
-- lengua. Se ve desde el muelle, y delante está el cartel con su firma. Las casas están a oscuras: solo quedan encendidos el
-- camino y el botiquín.
--
-- La plaza, las muelas, la tarima y el faro están donde los mide la pelea (BossConfig): no se mueven. Al llegar hay un botiquín
-- (refs.Supplies): lo rellena su pelea.
--
-- También levanta lo que hace falta para la batalla de antes, en el mar: La Dentadura, cinco colmillos de roca de un gigante
-- del que ya nadie se acuerda, y alrededor, los barcos que no la pasaron.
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
local SKIN = Village.Skins.Gloom
local at = Vector2.new
local at3, A = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local TAU, QUARTER = math.pi * 2, math.pi / 2

local GROUND, PLAZA, HILL = 7, 12, 24
local COURT, TOWER = at(0, 14), at(0, -98)
local FLOOR = 62 -- radio del suelo de piedra
local STEP = 11.5 -- lo que mide cada tramo del faro
local PUPPET = v3(2, 78, -62) -- dónde cuelga el títere, y hacia dónde mira: al muelle y un poco hacia abajo
local PUPPET_LOOK = v3(0.86, -0.13, 0.5)

local WET, TOOTH = Tones.Sill:Lerp(Tones.Ink, 0.55), Tones.Walls[1]:Lerp(Tones.Sill, 0.3)
local FLAG = Tones.Sill:Lerp(Tones.Walls[3], 0.3) -- las losas de la plaza
local LIME, STRIPE = Tones.Walls[3]:Lerp(Tones.Sill, 0.2), Tones.Maroon:Lerp(Tones.Sill, 0.2)
local HIDE = Tones.Stone:Lerp(Tones.Maroon, 0.5)
local DARK = Tones.Ink:Lerp(Tones.Navy, 0.5) -- ventanas sin nadie dentro
local TOYS = { Tones.Maroon, Tones.Teal, Tones.Mustard, Tones.Red, Tones.Cream }

local SOLID = { Material = M.Slate, CastShadow = true } :: Build.Options
local CARVED = { Material = M.Limestone, CastShadow = true } :: Build.Options
local CAL = { Material = M.Plaster, CastShadow = true } :: Build.Options
local PLANK = { Material = M.WoodPlanks, CastShadow = true } :: Build.Options
local BOARD = { Material = M.WoodPlanks, CanCollide = false, CastShadow = true } :: Build.Options
local TIMBER = { Material = M.Wood, CastShadow = true } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false, CastShadow = true } :: Build.Options
local CLOTH = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local DRAPE = { Material = M.SmoothPlastic, CanCollide = false, CastShadow = true } :: Build.Options
local FANG = { Material = M.SmoothPlastic, Shape = Enum.PartType.Wedge, CanCollide = false } :: Build.Options
local THREAD = { Material = M.Neon, CanCollide = false, CastShadow = false } :: Build.Options

local PLAN: Layout.Plan = {
	Blocks = {
		-- Detrás del faro y a los lados: lo que cierra la isla por el norte
		{ -4, -146, 72, 24, 42, -4 },
		{ 42, -136, 34, 28, 28, -4 },
		{ -54, -132, 36, 32, 32, -2 },
		{ -104, -112, 46, 36, 26, 0 },
		{ 98, -106, 44, 30, 24, -2 },
		-- El oeste, detrás de la casa
		{ -142, 26, 22, 62, 21, -4 },
		{ -128, -26, 24, 30, 14, 0 },
		-- La platea: tres gradas y su respaldo
		{ -2, 99, 52, 10, 13, 4 },
		{ -2, 109, 52, 10, 16, 4 },
		{ -2, 119, 52, 10, 19, 4 },
		{ -2, 131, 62, 14, 26, 2 },
	},
	Crags = {
		{ 138, -58, 26, 22, 9, 0.3 },
		{ -116, 96, 28, 24, 7, -0.3 },
		{ 66, 134, 24, 20, 6, 0.4 },
	},
	Paths = { { 126, 30, 97, 28 } },
	Posts = { { 122, 20 }, { 122, 40 } },
	Trees = { { 60, -96, 1.2 }, { -66, -96, 1.1 }, { -124, 62, 1 }, { 132, -42, 0.9 } },
}

local Island: Common.Island = {} :: any

Island.Top = 34

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, GROUND, 30, 211.4)
		h = T.mix(h, HILL + Common.noise(x, z, 0.045, 71) * 2, T.disc(x, z, TOWER.X, TOWER.Y, 24, 50))
		local plaza = T.disc(x, z, COURT.X, COURT.Y, FLOOR + 8, FLOOR + 36)
		h = T.mix(h, PLAZA, plaza)
		h = Common.pierGround(stop, x, z, h)
		if plaza > 0.9 then
			return h, M.Slate
		end
		return h, if edge < 24 then M.Sand else M.Grass
	end
end

-- El mar de la batalla ---------------------------------------------------------------------------------------

-- Un colmillo: cinco bloques, cada uno más estrecho y más echado hacia el centro (6 piezas).
local function fang(parent: Instance, foot: Vector3, center: Vector3, tall: number, turn: number): Model
	local model = Build.model(parent, "Colmillo")
	local base = Common.facing(foot, center)
	local s = tall / 66
	Build.part(model, v3(37, 24, 33) * s, base * at3(0, -16 * s, 0) * A(0, turn, 0), WET, SOLID)
	local rise, lean = -7 * s, 0
	for index, piece in { { 30, 18, 26 }, { 25, 17, 21 }, { 19, 17, 16 }, { 13, 15, 11 } } do
		local size = v3(piece[1], piece[2], piece[3]) * s
		lean += 0.075 * (index - 1)
		rise += size.Y * 0.46
		Build.part(
			model,
			size,
			base * at3(0, rise, -lean * 26 * s) * A(-lean, turn * (1 - index * 0.2), 0),
			WET:Lerp(TOOTH, (index - 1) / 3.4),
			SOLID
		)
		rise += size.Y * 0.44
	end
	-- La punta, en cuña
	Build.part(
		model,
		v3(7, 15, 9) * s,
		base * at3(0, rise + 5 * s, -lean * 31 * s) * A(-lean - 0.12, 0, 0),
		TOOTH,
		{ Material = M.Slate, Shape = Enum.PartType.Wedge, CastShadow = true }
	)
	return model
end

-- Apaga lo que brille: aquí ya no vive nadie.
local function unlit(model: Instance)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Material == M.Neon then
			part.Material, part.Color = M.SmoothPlastic, DARK
		end
	end
end

-- Los que lo intentaron, ya fuera de donde se navega: ángulo, distancia al centro, nombre, color y palo que les queda.
local WRECKS: { { any } } = {
	{ 0.62, 545, "UNSINKABLE", Tones.Maroon, 34 },
	{ 2.5, 560, "UNSINKABLE II", Tones.Teal, 0 },
	{ 3.55, 520, "UNSINKABLE III", Tones.Red, 30 },
	{ 5.8, 535, "OOPS", Tones.Navy, 26 },
}

-- Va en una carpeta aparte: así no sale en la silueta lejana de la isla, y un colmillo roto no reaparece.
local function reef(folder: Folder, refs: Common.Refs)
	local arena = RouteConfig.Arena
	local rules = BossConfig.tragamares.Fangs
	local water = Instance.new("Folder")
	water.Name = "LaDentadura"
	water.Parent = folder.Parent
	refs.Reef = water
	local fangs: { Instance } = {}
	for index = 1, rules.Count do
		local angle = (index + rules.Turn) / rules.Count * TAU
		local foot = arena.Center + v3(math.cos(angle), 0, math.sin(angle)) * rules.Reach
		table.insert(fangs, fang(water, foot, arena.Center, rules.Tall, index * 0.7))
	end
	refs.Fangs = fangs
	-- Con la proa hundida y la popa en alto, mirando a la batalla: así se lee el nombre. A los lados, dientes de leche
	local rng = Random.new(31)
	for index, row in WRECKS do
		local out = v3(math.cos(row[1]), 0, math.sin(row[1]))
		local place = arena.Center + out * row[2]
		local side = if index % 2 == 0 then -1 else 1
		local deck = CFrame.lookAlong(place + UP * 9, out) * A(0, side * 0.34, 0) * A(-0.42, 0, side * 0.24)
		unlit(Village.ship(water, deck, {
			Paint = row[4],
			Name = row[3],
			Scale = 1.6,
			Mast = row[5],
			Sail = Tones.Cream,
			Ribs = index % 2 == 0,
		}))
		for tooth = -1, 1, 2 do
			local beside = place + out * rng:NextNumber(4, 34) + out:Cross(UP) * tooth * rng:NextNumber(34, 52)
			local stump = fang(water, beside, arena.Center, rng:NextNumber(26, 38), rng:NextNumber(0, 3))
			stump.Name = "Raigon" -- los que se rompen en la batalla se buscan por su nombre
		end
	end
end

-- Piezas de esta isla ----------------------------------------------------------------------------------------

-- Corona con seis puntas (7 piezas). `frame` = el centro del aro.
local function crown(parent: Instance, frame: CFrame, radius: number)
	Build.column(parent, radius, radius * 0.5, frame * at3(0, -radius * 0.25, 0), Tones.Gold, IRON)
	for index = 0, 5 do
		local spot = frame * A(0, index / 6 * TAU, 0) * at3(0, radius * 0.3, -radius * 0.84) * A(0, 0, QUARTER / 2)
		Build.part(parent, v3(radius * 0.62, radius * 0.62, radius * 0.22), spot, Tones.Gold, IRON)
	end
end

-- Dos tablas en aspa sobre lo que ya no se abre.
local function nailed(parent: Instance, spot: CFrame, wide: number, tilt: number)
	for side = -1, 1, 2 do
		local board = spot * at3(0, 0, side * -0.25) * A(0, 0, side * tilt)
		Build.part(parent, v3(wide, 1.5, 0.5), board, if side < 0 then Tones.Pale else Tones.Wood, BOARD)
	end
end

-- Timón de barco (13 piezas). `frame` = su centro, con el eje en Z.
local function helm(parent: Instance, frame: CFrame, radius: number)
	local s = radius / 13.5
	for index = 0, 3 do
		Build.part(parent, v3(27, 1.5, 1.3) * s, frame * A(0, 0, index / 4 * math.pi), Tones.Timber, TRIM)
	end
	for index = 0, 7 do
		local spot = frame * A(0, 0, (index + 0.5) / 8 * TAU) * at3(0, 9.4 * s, 0)
		Build.part(parent, v3(8.4, 2, 1.9) * s, spot, Tones.Wood, BOARD)
	end
	Build.column(parent, 2.6 * s, 2.4 * s, frame * at3(0, 0, -1.2 * s) * A(QUARTER, 0, 0), Tones.Gold, IRON)
end

-- El faro ----------------------------------------------------------------------------------------------------

-- El de Isla Brisa, muchos años después: ocho tramos que no acaban de estar rectos, una herida por la que se ve el cielo,
-- la linterna apagada y, encima, la corona de quien manda ahora. Devuelve dónde está la luz.
local function lighthouse(parent: Instance, base: Vector3): Vector3
	local model = Build.model(parent, "FaroViejo")
	local rng = Random.new(8)
	local tower = at3(base - UP * 2)
	for index = 0, 7 do
		local radius = 15 - index * 0.62
		if index == 5 then
			-- La herida: solo quedan tres trozos de pared y la escalera
			for side = 0, 2 do
				local wall = tower * A(0, side / 3 * TAU + 0.5, 0) * at3(0, STEP / 2, 2.4 - radius)
				Build.part(model, v3(10, STEP + 0.4, 4), wall, LIME, CAL)
			end
			for tread = 0, 3 do
				local stair = tower * A(0, tread * 0.9, 0) * at3(0, 1.6 + tread * 2.8, -5)
				Build.part(model, v3(3.4, 0.8, 9), stair, Tones.Wood, BOARD)
			end
			Build.post(model, 1.4, STEP, tower, Tones.Timber, TIMBER)
		else
			Build.column(model, radius, STEP + 0.3, tower, if index % 3 == 1 then STRIPE else LIME, CAL)
		end
		Build.column(model, radius + 0.9, 1.2, tower * at3(0, -0.6, 0), Tones.Sill, SOLID)
		if index == 2 or index == 4 or index == 7 then
			-- Ventanas tapiadas
			local wall = tower * A(0, 3.6 + index * 0.3, 0) * at3(0, 5.6, -radius - 0.1)
			Build.part(model, v3(4.8, 6.6, 0.8), wall, Tones.Sill, SOLID)
			Build.part(model, v3(3.4, 5.2, 1.1), wall, DARK, CLOTH)
			nailed(model, wall * at3(0, 0, -0.7), 6, 0.6)
		end
		-- Sillares que asoman donde se cayó la cal
		for _ = 1, 4 do
			local wall = tower * A(0, rng:NextNumber(0, TAU), 0) * at3(0, rng:NextNumber(2, 9), 0.6 - radius)
			if index ~= 5 then
				Build.part(model, v3(rng:NextNumber(3, 5), 1.6, 1.8), wall, Tones.Sill:Lerp(LIME, 0.3), SOLID)
			end
		end
		tower *= at3(0, STEP, 0) * A(0.011, 0, if index % 2 == 0 then 0.03 else -0.012)
	end

	-- La puerta, tapiada, mirando al muelle
	local porch = at3(base) * A(0, 3.9, 0) * at3(0, 0, -14.6)
	Build.part(model, v3(12, 14, 5), porch * at3(0, 5, 0.6), LIME, CAL)
	Village.gable(model, porch * at3(0, 12, 1), 12, 5.4, 6, LIME, 1)
	Build.part(model, v3(8, 10.4, 0.9), porch * at3(0, 4.8, -2.1), Tones.Timber, TRIM)
	Build.part(model, v3(6.4, 9.4, 1.2), porch * at3(0, 4.4, -2.1), Tones.Teal:Lerp(Tones.Sill, 0.4), BOARD)
	nailed(model, porch * at3(0, 5, -3.1), 10.4, 0.5)
	Build.part(model, v3(11, 1.6, 6), porch * at3(0, -0.5, -4.6), Tones.Slab, SOLID)

	-- El balcón, al que le faltan trozos de barandilla
	local function around(angle: number, radius: number, y: number): Vector3
		return (tower * at3(math.cos(angle) * radius, y, math.sin(angle) * radius)).Position
	end
	Build.column(model, 16, 1.4, tower, Tones.Pale, PLANK)
	Build.column(model, 16.3, 0.9, tower * at3(0, -0.7, 0), Tones.Timber, TRIM)
	for index = 0, 7 do
		local angle = (index + 0.5) / 8 * TAU
		Build.beam(model, around(angle, 10, -9), around(angle, 14.8, -0.8), 1, 1, Tones.Timber, TRIM)
	end
	for index = 0, 11 do
		local from, to = index / 12 * TAU, (index + 1) / 12 * TAU
		local tall = if index % 5 == 2 then 2.4 else 4.6
		Build.beam(model, around(from, 15.3, 1), around(from, 15.3, 1.4 + tall), 0.7, 0.7, Tones.Iron, IRON)
		if index % 5 ~= 2 and (index + 1) % 5 ~= 2 then
			Build.beam(model, around(from, 15.3, 5.8), around(to, 15.3, 5.8), 0.5, 0.5, Tones.Iron, IRON)
		end
	end
	-- La linterna: jaula torcida, cristal sucio y tejado de medio lado
	Build.column(model, 9.4, 1.2, tower * at3(0, 1.2, 0), Tones.Sill, SOLID)
	Build.column(model, 5.6, 11.4, tower * at3(0, 2.2, 0), Tones.Stone, { Transparency = 0.7, CastShadow = false })
	for index = 0, 7 do
		local angle = (index + 0.5) / 8 * TAU
		local lean = if index == 1 then 9 else 6.4
		Build.beam(model, around(angle, 6.4, 2), around(angle, lean, 14), 0.8, 0.8, Tones.Iron, IRON)
	end
	local cap = tower * at3(0, 13.6, 0) * A(0.09, 0, 0.12)
	Build.column(model, 8, 1.2, cap, Tones.Iron, IRON)
	Village.spire(model, cap * at3(0, 1, 0), 10, 12, 8)
	crown(model, cap * at3(0, 8.4, 0), 5.2)
	local lamp = Build.ball(model, 7, (tower * at3(0, 7.6, 0)).Position, Tones.Lamp, {
		CanCollide = false,
		Transparency = 1,
		CastShadow = false,
	})
	lamp.Name = "LuzVieja"

	-- Al pie, rocas y hiedra
	for _, rock in { { 0.3, 12, 7 }, { 1.4, 14, 10 }, { 2.4, 10, 6 }, { 5.4, 13, 9 } } do
		local foot = at3(base) * A(0, rock[1], 0) * at3(0, 0, -16)
		Village.buttress(model, foot, rock[2], rock[3], rng, SKIN)
	end
	for _, spot in { { 4.7, 30, 14.2 }, { 2.9, 16, 14.8 }, { 5.6, 50, 13 } } do
		Village.ivy(model, at3(base) * A(0, spot[1], 0) * at3(0, spot[2], -spot[3]), 8, 18, rng)
	end
	return lamp.Position
end

-- La plaza ---------------------------------------------------------------------------------------------------

-- Suelo de piedra, la tarima del trono, las muelas y las columnas. Devuelve lo alto de las que siguen enteras.
local function court(folder: Folder, home: Vector3): { Vector3 }
	local rng = Random.new(12)
	local ground = Build.model(folder, "Plaza")
	Build.column(ground, FLOOR + 5, 3, at3(home - UP * 2.5), Tones.Slab, SOLID)
	Build.column(ground, FLOOR, 3, at3(home - UP * 2.1), FLAG, CARVED)
	Build.column(ground, 17, 3, at3(home - UP * 1.9), Tones.Slab, SOLID)
	local north = home - Vector3.zAxis * (FLOOR + 4)
	for index = 0, 2 do
		local size = v3(42 - index * 9, 3, 30 - index * 6)
		local spot = at3(north + UP * (index * 1.6 - 0.5))
		Build.part(ground, size, spot, if index == 1 then Tones.Slab else FLAG, CARVED)
	end
	Build.solidGround(ground)

	local stones = BossConfig.piojeza.Stones
	for index = 1, stones.Count do
		local angle = (index + stones.Turn) / stones.Count * TAU
		local foot = home + v3(math.cos(angle), 0, math.sin(angle)) * stones.Reach
		local frame = Common.facing(foot, home) * A(0, index * 0.9, 0)
		local wide, tall = stones.Width, stones.Tall * (0.9 + (index % 3) * 0.12)
		local muela = Build.model(folder, "Muela")
		-- La raíz, la corona y cuatro puntas, con sitio para subirse en medio
		local root = v3(wide * 0.84, tall * 0.64, wide * 0.76)
		Build.part(muela, root, frame * at3(0, tall * 0.29, 0), TOOTH:Lerp(WET, 0.35), CARVED)
		Build.part(muela, v3(wide + 0.8, tall * 0.48, wide), frame * at3(0, tall * 0.76, 0), TOOTH, CARVED)
		for corner = 0, 3 do
			local x, z = if corner % 2 == 0 then 1 else -1, if corner < 2 then 1 else -1
			Build.part(
				muela,
				v3(wide * 0.38, 4.6, wide * 0.36),
				frame * at3(x * wide * 0.35, tall + 0.3, z * wide * 0.32) * A(z * 0.14, 0, x * -0.14),
				TOOTH:Lerp(Tones.Cream, 0.3),
				CARVED
			)
		end
		if index == 2 then
			-- Esta tiene caries
			local hole = frame * at3(-1.2, tall * 0.8, -wide / 2) * A(0, 0, 0.3)
			Build.part(muela, v3(3.2, 3.8, 0.5), hole, Tones.Timber, { Material = M.Slate, CanCollide = false })
		end
		local moss = frame * at3(0, 0.6, -wide * 0.42)
		Build.part(muela, v3(wide * 0.7, 2.4, wide * 0.3), moss, Tones.Ivy, { Material = M.Grass, CanCollide = false })
	end

	-- Columnas alrededor, salvo por donde se entra y donde está el trono
	local tops: { Vector3 } = {}
	for index, tall in { 27, 27, 14, 27, 9, 27, 27, 19 } do
		local angle = 0.62 + (index - 1) / 7 * 4.35 -- de la entrada, por el sur y el oeste, hasta cerca del trono
		if angle > 4.05 then
			angle += 1.25 -- salta el trono
		end
		local foot = home + v3(math.cos(angle), 0, math.sin(angle)) * (FLOOR + 10)
		local frame = Common.facing(foot, home)
		Build.part(folder, v3(8, 3, 8), frame * at3(0, 0.6, 0), Tones.Sill, SOLID)
		Build.column(folder, 2.9, tall, frame * at3(0, 1.6, 0), LIME, CAL)
		if tall == 27 then
			Build.part(folder, v3(8, 2.6, 8), frame * at3(0, tall + 2.6, 0), Tones.Sill, SOLID)
			table.insert(tops, foot + UP * (tall + 4))
			Village.ivy(folder, frame * A(0, math.pi, 0) * at3(0, tall - 1, -2.8), 4.6, 13, rng)
		else
			-- El trozo que falta, tirado al lado
			local fallen = frame * at3(5, 1.7, 3) * A(0, 1.2, 0) * A(QUARTER + 0.08, 0, 0)
			Build.column(folder, 2.9, 13, fallen, LIME:Lerp(Tones.Sill, 0.3), CAL)
		end
	end
	Build.beam(folder, tops[1], tops[2], 6, 3.4, LIME, CARVED)
	return tops
end

-- El escenario: telón, decorado de mar y, de respaldo del trono, el timón de un barco que no llegó (unas 80 piezas).
-- `frame` = el centro del arco, a ras de suelo y mirando a la plaza.
local function stage(parent: Instance, frame: CFrame)
	local model = Build.model(parent, "Escenario")
	helm(model, frame * at3(0, 14, -4) * A(-0.1, 0, 0), 11.6)
	for _, side in { -1, 1 } do
		Build.part(model, v3(6, 8, 6), frame * at3(side * 32, 0, 0), Tones.StoneDark, SOLID)
		Build.post(model, 2.8, 46, frame * at3(side * 32, 0, 0), Tones.Timber, TIMBER)
		Build.ball(model, 4.4, (frame * at3(side * 32, 47.6, 0)).Position, Tones.Gold, IRON)
		-- El telón, recogido
		for fold = 0, 4 do
			local x = side * (29.4 - fold * 1.9)
			local tone = if fold % 2 == 0 then Tones.Maroon else Tones.Maroon:Lerp(Tones.Red, 0.35)
			local lean = A(0, 0, side * fold * 0.03)
			local cloth = frame * at3(x, 22 + fold * 0.5, -0.8 - fold % 2 * 0.8) * lean
			Build.part(model, v3(2.4, 42 - fold, 1.6), cloth, tone, DRAPE)
		end
		Build.part(
			model,
			v3(10, 1.4, 3.6),
			frame * at3(side * 26.6, 13, -1.4) * A(0, 0, side * 0.14),
			Tones.Gold,
			CLOTH
		)
	end
	Build.part(model, v3(74, 3.4, 4), frame * at3(0, 43.6, 0) * A(0, 0, 0.012), Tones.Timber, TIMBER)
	-- Bambalina
	for index = -3, 3 do
		local long = 9 - math.abs(index) * 0.6 + index % 2 * 1.4
		local tone = if index % 2 == 0 then Tones.Maroon else Tones.Maroon:Lerp(Tones.Red, 0.35)
		Build.part(model, v3(9, long, 1.2), frame * at3(index * 8.7, 42 - long / 2, -2.2), tone, DRAPE)
		Build.part(model, v3(9, 0.9, 1.5), frame * at3(index * 8.7, 42 - long, -2.2), Tones.Gold, CLOTH)
	end
	Village.plaque(model, frame * at3(0, 44, -3) * A(0, 0, -0.02), 34, 6.6, "THE ROYAL ITCH", Tones.Navy)

	-- El decorado: noche, luna y dos filas de olas de tabla
	Build.part(model, v3(62, 38, 0.8), frame * at3(0, 23, 3.4), Tones.Navy, DRAPE)
	Build.column(model, 4, 0.6, frame * at3(16.4, 27, 2.8) * A(-QUARTER, 0, 0), Tones.Cream, CLOTH)
	for _, star in { { 9, 30 }, { -8, 31 }, { -17, 27 }, { 20, 20 }, { -13, 23 } } do
		Build.part(model, v3(1.5, 1.5, 0.5), frame * at3(star[1], star[2], 2.8) * A(0, 0, 0.6), Tones.Cream, CLOTH)
	end
	for row = 0, 1 do
		local tone = if row == 0 then Tones.Teal:Lerp(Tones.Navy, 0.5) else Tones.Teal
		local sea = frame * at3(row * 2, 11 - row * 4, 2.2 - row * 1.4)
		Build.part(model, v3(58, 8, 0.7), sea, tone, BOARD)
		for index = -3, 3 do
			Build.part(model, v3(6, 6, 0.7), sea * at3(index * 8.4, 4, 0) * A(0, 0, QUARTER / 2), tone, BOARD)
		end
	end
	-- Un barquito recortado, colgando de su hilo. Se parece al tuyo
	Build.part(model, v3(0.3, 15, 0.3), frame * at3(-15.4, 31, -1), Tones.Rope, CLOTH)
	local boat = frame * at3(-16, 13.4, -1) * A(0, 0, 0.12)
	Build.part(model, v3(9, 2.8, 0.7), boat, Tones.Wood, BOARD)
	Build.part(model, v3(6, 1.6, 0.7), boat * at3(0, -2, 0), Tones.Wood, BOARD)
	Build.part(model, v3(0.6, 9, 0.6), boat * at3(0, 5, 0), Tones.Timber, TRIM)
	Village.plaque(model, boat * at3(0, 6.4, -0.5), 7.6, 3.6, "YOU", Tones.Cream:Lerp(Tones.Rope, 0.4))
end

-- El público: lo que había en el cuarto de la limpieza, con caras pintadas (unas 7 piezas). `seat` mira a -Z.
local function fan(parent: Instance, seat: CFrame, index: number)
	local face: CFrame
	if index % 3 == 0 then
		Build.column(parent, 1.9, 3.8, seat, Tones.Pale, TIMBER)
		Build.column(parent, 2, 0.5, seat * at3(0, 0.6, 0), Tones.Iron, IRON)
		Build.column(parent, 2, 0.5, seat * at3(0, 3.2, 0), Tones.Iron, IRON)
		face = seat * at3(0, 1.9, -1.9)
	elseif index % 3 == 1 then
		Village.barrel(parent, seat, 1.25)
		face = seat * at3(0, 2.5, -2)
	else
		-- Una fregona
		Build.part(parent, v3(0.6, 7, 0.6), seat * at3(0, 3.5, 0), Tones.Pale, TRIM)
		Build.part(parent, v3(3.6, 3, 2.6), seat * at3(0, 6.4, 0), Tones.Cream, CLOTH)
		for side = -1, 1, 2 do
			local lock = seat * at3(side * 1.7, 4.8, 0) * A(0, 0, side * 0.16)
			Build.part(parent, v3(0.9, 4, 2.4), lock, Tones.Cream:Lerp(Tones.Rope, 0.3), CLOTH)
		end
		face = seat * at3(0, 6.4, -1.3)
	end
	for side = -1, 1, 2 do
		Build.part(parent, v3(0.7, 1, 0.5), face * at3(side * 0.75, 0.5, 0), Tones.Ink, CLOTH)
	end
	Build.part(
		parent,
		v3(1.8, 0.45, 0.5),
		face * at3(0, -0.8, 0) * A(0, 0, index % 2 * 0.24 - 0.12),
		Tones.Maroon,
		CLOTH
	)
end

local function audience(place: Layout.Layout, parent: Instance)
	local model = Build.model(parent, "Publico")
	for row = 0, 2 do
		local z = 99 + row * 10
		local bench = place:frame(-2, z)
		Build.part(model, v3(46, 0.9, 3.4), bench * at3(0, 2.2, 0.6), Tones.Pale, PLANK)
		for side = -1, 1 do
			Build.part(model, v3(1.4, 2.4, 2.6), bench * at3(side * 19, 1, 0.6), Tones.Timber, TRIM)
		end
		for seat = 0, 3 do
			local index = row * 5 + seat
			local x = -16 + seat * 10.6 + row % 2 * 3
			fan(model, bench * at3(x, 2.6, 0.6) * A(0, (index % 3 - 1) * 0.16, 0), index)
		end
	end
	-- El cartelito que se levanta en los ensayos
	local card = place:frame(-2, 131)
	for side = -1, 1, 2 do
		Build.post(model, 1.2, 9, card * at3(side * 9, -1, 0), Tones.Timber, TIMBER)
	end
	Village.plaque(model, card * at3(0, 10.4, -0.4) * A(0, 0, 0.03), 26, 6, "APPLAUD OR SWIM", Tones.Maroon)
end

-- Los fareros ------------------------------------------------------------------------------------------------

-- Casa de farero en ruinas: a oscuras, sin humo, con tejas de menos y la puerta clavada. `base` = lo que pide Village.
local function ruin(parent: Instance, base: CFrame, tall: boolean, o: Village.HouseOptions, note: string?)
	local rng = Random.new(o.Seed)
	local lean = base * A(0.014, 0, 0.03)
	local house = if tall then Village.tallHouse(parent, lean, o) else Village.lowHouse(parent, lean, o)
	for _, item in house:GetDescendants() do
		local slate = item:IsA("BasePart") and item.Material == M.Slate and item.Size.Z > 16 and not item.CanCollide
		if item:IsA("ParticleEmitter") or slate and rng:NextNumber() < 0.4 then
			item:Destroy()
		elseif item:IsA("BasePart") and item.Material == M.SmoothPlastic then
			item.Color = Tones.Rope -- las flores, secas
		end
	end
	unlit(house)
	local hand = if o.Mirror then -1 else 1
	local door = lean * at3(hand * (if tall then -6.4 else 1.6), 5.6, -13.7)
	nailed(house, door, 10, 0.5)
	if note then
		Village.plaque(house, door * at3(0, 0.4, -0.9) * A(0, 0, 0.05), 9.4, 4, note, Tones.Teal)
	end
end

-- Los hilos --------------------------------------------------------------------------------------------------

local function thread(parent: Instance, from: Vector3, to: Vector3, wide: number)
	Build.beam(parent, from, to, wide, wide, Tones.Pane, THREAD)
end

-- El títere del Tragamares: algo más de la mitad de grande que él, de tablas pintadas y tela, con la luz robada pintada en el
-- costado (unas 80 piezas). `frame` = el centro del cuerpo, mirando a -Z; `lamp` = de dónde bajan los hilos.
local function puppet(parent: Instance, frame: CFrame, lamp: Vector3)
	local model = Build.model(parent, "Titere")
	local shade, pleat = HIDE:Lerp(Tones.Ink, 0.3), Tones.Maroon:Lerp(Tones.Ink, 0.2)
	local function plank(size: Vector3, spot: CFrame, tone: Color3)
		Build.part(model, size, frame * spot, tone, BOARD)
	end
	-- El cuerpo, en trozos unidos con tela, como los muñecos articulados
	plank(v3(24, 18, 22), at3(0, 0, 4), HIDE)
	plank(v3(20, 3, 20), at3(0, -10, 4), Tones.Crate)
	local tail = at3(0, 0.4, 27) * A(0.08, 0.16, 0)
	plank(v3(17, 13, 17), tail, shade)
	local tip = tail * at3(0, 0.6, 15) * A(0.1, 0.2, 0)
	plank(v3(10, 8, 11), tip, HIDE)
	for _, joint in
		{
			{ v3(20, 14, 5), at3(0, 0, -8.6) },
			{ v3(14, 10, 6), at3(0, 0, 17) },
			{ v3(8, 6, 6), tail * at3(0, 0.4, 9.6) },
		} :: { { any } }
	do
		Build.part(model, joint[1], frame * joint[2], pleat, DRAPE)
	end
	-- Cabeza
	local head = at3(0, 3, -21) * A(0.05, 0, 0)
	plank(v3(29, 14, 20), head * at3(0, 2, 0), HIDE)
	plank(v3(23, 6, 14), head * at3(0, 11.4, 2), shade)
	plank(v3(26, 9, 7), head * at3(0, 0.4, -13), shade)
	plank(v3(25, 1, 24), head * at3(0, -4.6, -4), pleat)
	for side = -1, 1, 2 do
		Build.part(
			model,
			v3(3.4, 1.8, 0.6),
			frame * head * at3(side * 6, 2.4, -16.6) * A(0, 0, side * 0.3),
			Tones.Ink,
			CLOTH
		)
	end
	for index = -2, 2 do
		local tooth = frame * head * at3(index * 5.2, -7.6, -14.6 + math.abs(index) * 0.8)
		local turn = A(0, if index < 0 then -QUARTER else QUARTER, 0) * A(math.pi, 0, 0)
		Build.part(model, v3(2.4, 7.2 - math.abs(index) * 0.6, 4.8), tooth * turn, Tones.Cream, FANG)
	end
	for side = -1, 1, 2 do
		-- Los ojos, dos botones cosidos en aspa
		local eye = frame * head * at3(side * 13.4, 6, -9) * A(0, side * -0.9, 0)
		Build.column(model, 4.4, 1.6, eye * A(-QUARTER, 0, 0), Tones.Cream, CLOTH)
		for stitch = -1, 1, 2 do
			Build.part(model, v3(5, 0.9, 0.6), eye * at3(0, 0, -1.7) * A(0, 0, stitch * 0.78), Tones.Ink, CLOTH)
		end
		plank(v3(4, 9, 4), head * at3(side * 8, 17, 4) * A(0.5, 0, side * -0.4), Tones.Crate)
		plank(v3(2.6, 6, 2.6), head * at3(side * 10.4, 23, 7.4) * A(0.8, 0, side * -0.4), Tones.Crate)
		-- Aletas, con su bisagra
		local fin = at3(side * 12, -4, 0) * A(0, side * -0.3, side * -0.3)
		plank(v3(15, 1.6, 11), fin * at3(side * 8, 0, 0), shade)
		plank(v3(10, 1.4, 8), fin * at3(side * 19, -1.2, 2) * A(0, side * -0.3, side * -0.3), HIDE)
		plank(v3(16, 1.6, 8), tip * at3(side * 7, 1.6, 9) * A(0, side * 0.5, 0), shade)
		-- La luz que se tragó, pintada
		Build.column(
			model,
			5.6,
			0.8,
			frame * at3(side * 11.8, -1.4, 4) * A(0, 0, side * -QUARTER),
			Tones.Mustard,
			CLOTH
		)
		Build.part(model, v3(0.6, 5, 5), frame * at3(side * 12, 4.6, 11.4) * A(0.2, 0, 0), Tones.Teal, CLOTH)
	end
	for index = 0, 3 do
		local size = 9 - math.abs(index - 1) * 1.5
		local fold = frame * at3(0, 9 + size / 2, -2 + index * 7.4)
		Build.part(model, v3(1.4, size, size), fold, Tones.Red:Lerp(Tones.Maroon, 0.4), FANG)
	end
	-- La mandíbula, colgando, y en la lengua el sitio de quien manda
	local jaw = at3(0, -2.6, -11) * A(-0.36, 0, 0)
	plank(v3(26, 4, 25), jaw * at3(0, -2.4, -12), shade)
	plank(v3(21, 3, 20), jaw * at3(0, -5.4, -11), Tones.Crate)
	Build.part(model, v3(15, 1, 20), frame * jaw * at3(0, 0, -11.6), Tones.Red, CLOTH)
	for index = -1, 1 do
		local tooth = frame * jaw * at3(index * 8.4, 2.4, -23.4 + math.abs(index))
		local turn = A(0, if index < 0 then -QUARTER else QUARTER, 0)
		Build.part(model, v3(2.4, 5.8, 4.6), tooth * turn, Tones.Cream, FANG)
	end
	local throne = frame * jaw * at3(0, 0.6, -12) * A(0.3, 0, 0)
	Build.part(model, v3(6, 2, 5), throne * at3(0, 1, 0), Tones.Maroon, CLOTH)
	Build.part(model, v3(6, 8, 1.2), throne * at3(0, 4, 2.6), Tones.Maroon, CLOTH)
	crown(model, throne * at3(0, 9, 2.6), 2)

	-- La cruceta, los hilos que la sujetan y los que mueven cada trozo
	local bar = at3(0, 30, 2)
	plank(v3(3, 2.4, 62), bar, Tones.Wood)
	plank(v3(44, 2.4, 3), bar * at3(0, 0, -20), Tones.Wood)
	plank(v3(36, 2.4, 3), bar * at3(0, 0, 10), Tones.Wood)
	for _, z in { -20, 10 } do
		Build.part(model, v3(4, 3.4, 4), frame * bar * at3(0, 0, z), Tones.Gold, IRON)
	end
	local function tie(from: CFrame, to: CFrame)
		local knot = (frame * to).Position
		thread(model, (frame * from).Position, knot, 0.4)
		Build.ball(model, 1.4, knot, Tones.Gold, IRON)
	end
	tie(bar * at3(0, 0, -30), head * at3(0, 5, -16))
	tie(bar * at3(0, 0, 30), tip * at3(0, 4, 4))
	for side = -1, 1, 2 do
		tie(bar * at3(side * 21, 0, -20), jaw * at3(side * 12.6, 0, -22))
		tie(bar * at3(side * 5, 0, -20), head * at3(side * 8, 14.6, 0))
		tie(bar * at3(side * 17, 0, 10), at3(side * 28, -10, 2))
		thread(model, lamp, (frame * bar * at3(side * 21, 1, -20)).Position, 0.5)
	end
	thread(model, lamp, (frame * bar * at3(0, 1, 30)).Position, 0.5)
	thread(model, lamp, (frame * bar * at3(0, 1, -30)).Position, 0.5)
end

-- Juguetes y restos de barco para colgar de un hilo. `top` = de dónde cuelgan.
local function toyDuck(model: Instance, top: CFrame)
	Kit.duck(model, top * at3(0, -8.6, 0), 0.2)
end

local function toyBoat(model: Instance, top: CFrame, tone: Color3)
	Build.part(model, v3(3.6, 2, 6), top * at3(0, -8, 0.8), tone, CLOTH)
	Build.part(model, v3(3.6, 2, 3), top * at3(0, -8, -3.7) * A(0, 0, math.pi), tone, FANG)
	Build.part(model, v3(0.5, 7.4, 0.5), top * at3(0, -3.6, 0), Tones.Timber, TRIM)
	Build.part(model, v3(0.3, 5.4, 3.8), top * at3(0, -3.6, -2.2), Tones.Cream, FANG)
end

local function toyFish(model: Instance, top: CFrame, tone: Color3)
	Build.part(model, v3(2, 4.2, 4.6), top * at3(0, -2.4, 0), tone, CLOTH)
	Build.part(model, v3(2, 2.1, 2), top * at3(0, -1.35, -3.3), tone, FANG)
	Build.part(model, v3(2, 2.1, 2), top * at3(0, -3.45, -3.3) * A(0, 0, math.pi), tone, FANG)
	for _, way in { -1, 1 } do
		local lobe = top * at3(0, -2.4 + way * 1.1, 3.4) * A(way * -0.6, 0, 0)
		Build.part(model, v3(0.9, 3.4, 1.7), lobe, tone:Lerp(Tones.Cream, 0.4), CLOTH)
		Build.part(model, v3(0.4, 1.1, 1), top * at3(way * 1.05, -1.8, -1.5), Tones.Ink, CLOTH)
	end
end

local function toyHelm(model: Instance, top: CFrame)
	helm(model, top * at3(0, -4, 0), 4.4)
end

local TOYBOX: { (Instance, CFrame, Color3) -> () } = { toyDuck, toyBoat, toyHelm, toyFish }

-- Todos los hilos de Su Piojeza, que al vencerla se sueltan de golpe (server/Services/Voyage).
local function threads(folder: Folder, place: Layout.Layout, lamp: Vector3, tops: { Vector3 }): Model
	local model = Build.model(folder, "Hilos")
	Build.ball(model, 3.4, lamp, Tones.Pane, THREAD) -- el nudo
	puppet(model, CFrame.lookAlong(place:at(PUPPET.X, PUPPET.Y, PUPPET.Z), PUPPET_LOOK), lamp)
	-- Al mar, hacia donde flota el de verdad
	for _, spot in { at(-112, 176), at(-86, 190), at(-58, 184) } do
		thread(model, lamp, place:at(spot.X, -3, spot.Y), 0.6)
	end
	-- Y a las columnas, menos a la última, que cruzaría la cara del títere. De las tres del lado del mar cuelga una percha con
	-- juguetes, como un móvil de cuna
	for index = 1, #tops - 1 do
		local top = tops[index]
		thread(model, lamp, top, 0.4)
		if index > 3 then
			break
		end
		local hook = lamp:Lerp(top, 0.8 + (index % 2) * 0.06)
		local drop = 4 + index * 2.4
		thread(model, hook, hook - UP * drop, 0.25)
		local rack = at3(hook - UP * drop) * A(0, index * 1.3, if index % 2 == 0 then 0.1 else -0.1)
		Build.part(model, v3(15, 0.8, 0.8), rack, Tones.Timber, TRIM)
		for way = 0, 1 do
			local tip = (rack * at3(way * 13.6 - 6.8, 0, 0)).Position
			local foot = tip - UP * (3 + (index + way) % 3 * 2.4)
			thread(model, tip, foot, 0.2)
			local turn = A(0, index * 2.1 + way * 1.7, 0)
			TOYBOX[(index * 2 + way) % #TOYBOX + 1](model, at3(foot) * turn, TOYS[(index * 3 + way * 2) % #TOYS + 1])
		end
	end
	return model
end

-- El cartel de la entrada, con su firma y con respuesta por detrás (13 piezas). `base` = en el suelo, mirando a -Z.
local function poster(parent: Instance, base: CFrame)
	local model = Build.model(parent, "Cartel")
	for side = -1, 1, 2 do
		Build.post(model, 1.8, 24, base * at3(side * 13.6, -2, 0.8) * A(0, 0, side * 0.02), Tones.Timber, TIMBER)
	end
	Village.plaque(
		model,
		base * at3(0, 13.4, 0) * A(0, 0, 0.02),
		26,
		14,
		"MY PUPPET.\nMY SEA.\nMY RULES.",
		Tones.Maroon,
		"STILL.\nMY.\nRULES."
	)
	Village.plaque(model, base * at3(3, 4.4, -0.7) * A(0, 0, -0.03), 17, 3.2, "HER LOUSINESS", Tones.Navy)
	crown(model, base * at3(0, 21.2, 0) * A(0, 0, 0.06), 2.8)
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 53, SKIN)
	local home = place:at(COURT.X, PLAZA, COURT.Y)
	reef(folder, refs)
	-- Antes que los bloques, para que se apoye en la colina y no en ellos
	local lamp = lighthouse(folder, place:spot(TOWER.X, TOWER.Y))
	refs.Tower = lamp
	local tops = court(folder, home)
	refs.Threads = threads(folder, place, lamp, tops)
	stage(folder, CFrame.lookAlong(place:at(0, PLAZA, -66), Vector3.zAxis))
	local chest = (stop.Chest :: any).At :: Vector2
	refs.Chest = place:spot(chest.X, chest.Y)

	for _, zone in
		{
			{ COURT.X, COURT.Y, FLOOR + 18 },
			{ TOWER.X, TOWER.Y, 34 },
			{ 0, -52, 36 },
			{ 48, 82, 32 },
			{ -2, 112, 32 },
			{ 98, -10, 20 },
			{ 92, -66, 30 },
			{ 102, -40, 18 },
			{ -90, -72, 28 },
			{ -112, 28, 30 },
			{ 128, 86, 34 },
		}
	do
		place:keep(zone[1], zone[2], zone[3])
	end
	-- Desde la plaza se ve flotar al Tragamares, y desde el muelle, el títere: nada en medio
	place:clear(place:at(-30, 0, 84), place:at(-70, 0, 178), 26)
	place:clear(place:at(150, 0, 30), place:at(80, 0, -20), 22)
	place:build(PLAN)

	-- La entrada: losas anchas que siguen la cuesta, la marquesina del teatro y el cartel de quien manda
	for index = 0, 3 do
		local low, high = place:spot(92 - index * 6, 27 - index), place:spot(87 - index * 6, 26 - index)
		local slab = CFrame.lookAt((low + high) / 2, high) * at3(0, -0.1, 0)
		Build.part(folder, v3(15 - index % 2 * 2.4, 1.4, 5.6), slab, Tones.Slab, SOLID)
	end

	local arch = CFrame.lookAlong(place:at(86, 0, 26) + UP * place:spot(86, 26).Y, Vector3.xAxis)
	Village.arch(folder, arch, 26, "TONIGHT: YOU", "NO REFUNDS")
	poster(folder, Common.facing(place:spot(100, -10), place:at(180, 0, 34)))
	audience(place, folder)

	-- El botiquín, sobre su zócalo: ahí el suelo hace cuesta
	local stall = Common.facing(place:spot(54, 93, 1.4), home)
	Build.part(folder, v3(33, 6, 22), stall * at3(0, -3.2, 0), Tones.StoneDark, SOLID)
	Village.stall(folder, stall, "First Aid", Tones.Red, "Juice")
	refs.Supplies = home + v3(math.cos(0.93), 0, math.sin(0.93)) * (FLOOR - 1) -- entre dos columnas

	-- Los que vivían aquí, y el único barco que llegó
	local walls = Tones.Walls
	ruin(
		folder,
		Common.facing(place:spot(92, -66), place:at(116, 0, 24)),
		false,
		{ Wall = walls[3]:Lerp(Tones.Sill, 0.2), Paint = Tones.Teal:Lerp(Tones.Sill, 0.4), Seed = 5 },
		"BACK IN 5 MINUTES"
	)
	ruin(
		folder,
		Common.facing(place:spot(-90, -72), home),
		true,
		{ Wall = walls[2]:Lerp(Tones.Sill, 0.25), Paint = Tones.Maroon:Lerp(Tones.Sill, 0.3), Seed = 9, Mirror = true }
	)
	ruin(
		folder,
		Common.facing(place:spot(-112, 28), home),
		false,
		{ Wall = walls[5]:Lerp(Tones.Sill, 0.25), Paint = Tones.Navy:Lerp(Tones.Sill, 0.3), Seed = 14 }
	)
	local bow = v3(-0.6, 0, 0.8)
	unlit(Village.ship(folder, CFrame.lookAlong(place:at(136, 9.4, 80), bow) * A(-0.1, 0, -0.22), {
		Paint = Tones.Teal,
		Name = "SINKABLE",
		Scale = 0.9,
		Mast = 26,
		Sail = Tones.Cream,
		Ribs = true,
	}))

	place:plant(53, 26, 20, { Palm = 0, Tree = 0, Bush = 0.2, Dead = 0.4, Rock = SKIN.Stone })

	-- Por dónde pasó ella: del muelle a la entrada de la plaza, entre dos muelas
	refs.Trail = Common.trail(stop, { at(200, 30), at(126, 30), at(97, 28), at(84, 26), at(62, 21), at(44, 8) }, 13)

	-- Se vuelve a la entrada de la plaza, por el lado del muelle
	for index = 0, 5 do
		local spot = place:spot(100 + math.floor(index / 3) * 8, 30 + (index % 3 - 1) * 9, 0.4)
		table.insert(refs.Spawns, Common.facing(spot, home))
	end
end

return Island
