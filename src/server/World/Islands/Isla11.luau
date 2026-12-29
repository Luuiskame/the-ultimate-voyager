--!strict
-- Isla 11, Lantern Isle: un pueblo con tanto miedo a la oscuridad que puso faroles hasta en los tejados. No sirvió de nada.
-- El Farolero les quitó la luz a todos y ahí siguen, estirando el cuello hacia La Sima, por si se la devuelve. Los que aún
-- tienen esperanza hacen cola delante de la casa-farol, que también se quedó a oscuras.
--
-- Aquí lo que brilla significa algo: los pocos faroles encendidos señalan el camino bueno, del muelle al borde de la guarida.
-- Se sube por encima de tres faroles enormes. Dentro, las cuatro rocas son para esconderse del jefe (BossConfig), y para
-- salir hay una lona junto a la pared.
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
local at, at3, A = Vector2.new, CFrame.new, CFrame.Angles
local v3 = Vector3.new
local TAU, QUARTER = math.pi * 2, math.pi / 2
local EAST, WEST, SOUTH, NORTH = Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis

local GROUND = 7
local ONE, TWO = GROUND + Kit.STOREY, GROUND + Kit.STOREY * 2
local LAIR: Common.Lair = { At = at(-40, -30), Floor = 26, Rim = 52, Bowl = 72, In = 84, Out = 96, Cone = 112 }
-- Los faroles enormes por los que se sube: ángulo desde el centro de la guarida, distancia y altura.
local CLIMB = { { 0.86, 134, 42 }, { 0.62, 122, 52 }, { 0.38, 102, 60 } }
local ROCKS = BossConfig.farolero.Rocks
local HOUSE, FACING = at(156, -16), -1.94 -- la casa-farol, de cara al muelle

local PLAN: Layout.Plan = {
	Slope = { Lair = LAIR, Tiers = { { 122, TWO + 14 }, { 140, TWO }, { 158, ONE } }, Open = { { 0.62, 0.52 } } },
	Blocks = {
		{ 104, 132, 96, 88, ONE },
		{ 98, 126, 68, 62, TWO },
		{ 106, -148, 68, 56, ONE },
		{ -196, -20, 56, 64, ONE },
		{ -130, 142, 60, 52, ONE },
		-- Medios escalones
		{ 142, 140, 18, 20, 28, ONE },
		{ -196, 24, 24, 24, 14, GROUND },
		{ -130, 180, 26, 24, 14, GROUND },
	},
	Crags = {
		{ 224, 124, 28, 22, 9, 0.3 },
		{ 204, -178, 30, 24, 10, -0.24 },
		{ -106, -218, 26, 22, 8, 0.4 },
		{ -224, 112, 26, 22, 8, 0.2 },
	},
	Ramps = {
		{ 194, 120, 152, 120, 14 },
		{ 38, -136, 72, -136, 12 },
	},
	Lodges = {
		{
			X = 120,
			Z = 70.5,
			Door = NORTH,
			Floors = 1,
			Wall = 1,
			Paint = Tones.Maroon,
			Note = "MOM SAID LEAVE A LIGHT ON",
		},
		{
			X = 29,
			Z = 140,
			Door = WEST,
			Floors = 2,
			Wall = 3,
			Paint = Tones.Teal,
			Note = "HE TOOK THE MOON FIRST",
			Bridge = { 56, 132 },
		},
		{
			X = 157.5,
			Z = -148,
			Door = EAST,
			Floors = 1,
			Wall = 5,
			Paint = Tones.Navy,
			Mirror = true,
			Note = "DIBS ON THE LAST CANDLE",
		},
		{
			X = 100,
			Z = -102.5,
			Door = SOUTH,
			Floors = 1,
			Wall = 2,
			Paint = Tones.Teal,
			Note = "MATCHES? ASK THE NEIGHBOR",
		},
		{
			X = -196,
			Z = -69.5,
			Door = NORTH,
			Floors = 1,
			Wall = 4,
			Paint = Tones.Maroon,
			Mirror = true,
			Note = "IT'S ONLY DARK. ONLY DARK.",
		},
		{
			X = -73,
			Z = 136,
			Door = EAST,
			Floors = 2,
			Wall = 1,
			Paint = Tones.Navy,
			Note = "SLEEP WITH ONE EYE OPEN",
			Bridge = { -100, 144 },
		},
	},
	Loot = { { 78, 146 }, { 96, -162 }, { -146, 154 } },
	Paths = {
		{ 214, 20, 198, 50 },
		{ 198, 50, 196, 112 },
		{ 208, 12, 180, -2 },
	},
	Fences = {
		{ { 134, 172 }, { 118, 172 }, { 102, 172 } },
		{ { -218, -48 }, { -218, -32 } },
	},
	Beds = { { 214, 64 }, { 138, 62 }, { 190, -142 }, { -34, 124 } },
	Barrels = { { 146, 84, 1.2 }, { 82, -100, 1.1 }, { -176, -84, 1.1 }, { 4, 126, 1.2 } },
	Crates = { { 152, 80, 4, 0.3 }, { 178, -126, 4.2, 0.2 }, { -222, -94, 4, -0.3 }, { -36, 146, 3.8, 0.4 } },
	Clay = { { 96, 56, 1 }, { 186, 92, 1.1 } },
	Signs = {
		{ 198, -24, -2.2, "WELCOME! PLEASE BRING A LAMP." },
		{ 172, 60, -1.4, "NOW SERVING: 3. YOURS IS: 904" },
		{ 76, 122, -1.5, "LIGHT AHEAD. DON'T TRUST IT." },
	},
}
-- El camino bueno. Cerca de él, los faroles siguen encendidos.
local WAY = {
	at(229, 20),
	at(204, 22),
	at(196, 60),
	at(194, 120),
	at(150, 120),
	at(134, 140),
	at(70, 98),
	at(47, 71),
	at(59, 41),
	at(55, 8),
}
-- Los que lo señalan: x y z
local GUIDES = { { 206, 32 }, { 206, 74 }, { 184, 132 }, { 146, 106 }, { 110, 98 }, { 68, 108 } }
-- La cola: x, z, alto y cuánto se inclina
local QUEUE = {
	{ 177, 0, 13, 0.1 },
	{ 178, 7.4, 8, 0.05 },
	{ 177.4, 13.6, 15, 0.14 },
	{ 175.6, 20.6, 12, 0.5 },
	{ 172.8, 27, 16.4, 0.06 },
	{ 169, 33.2, 6, 0.1 },
	{ 165.4, 38, 11, 0.12 },
	{ 160.4, 43.6, 14, 0.3 },
	{ 154.6, 48.6, 9.4, 0.08 },
}

local Island: Common.Island = {} :: any

Island.Top = 60

function Island.height(stop: Stop): T.HeightFn
	local ground = Layout.ground(stop, {
		Level = GROUND,
		Wobble = 26,
		Seed = 157.3,
		Beach = 32,
		Land = M.Grass,
		Lair = LAIR,
		Floor = M.Basalt,
		Rim = M.Basalt,
	})
	return function(x, z)
		local h, material = ground(x, z)
		-- La plaza de la casa-farol, pisada por tanta cola
		if material == M.Grass and (x - 160) ^ 2 + (z - 14) ^ 2 < 44 ^ 2 then
			return h, M.Ground
		end
		return h, material
	end
end

local STONE = { Material = M.Slate, CastShadow = true } :: Build.Options
local METAL = { Material = M.Metal } :: Build.Options
local FORGED = { Material = M.Metal, CastShadow = true } :: Build.Options
local IRON = { Material = M.Metal, CanCollide = false } :: Build.Options
local SOFT = { Material = M.SmoothPlastic, CanCollide = false } :: Build.Options
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local GLASS = { Material = M.Glass, CanCollide = false, CastShadow = false } :: Build.Options
local GLOW = { Material = M.Neon, CanCollide = false, CastShadow = false } :: Build.Options
local PALE_IRON = Tones.Iron:Lerp(Tones.Stone, 0.2)

-- Farol como los del muelle, pero de cualquier altura y casi siempre apagado (7 piezas). `lean` = cuánto dobla el cuello
-- hacia -Z.
local function lamp(parent: Instance, base: CFrame, tall: number, lean: number, lit: boolean?)
	local low = base * A(-lean * 0.4, 0, 0)
	local high = low * at3(0, tall * 0.55, 0) * A(-lean, 0, 0)
	local head = high * at3(0, tall * 0.45, 0)
	Build.column(parent, 1.4, 1.5, base * at3(0, -0.6, 0), Tones.Iron, IRON)
	Build.column(parent, 0.45, tall * 0.55 + 0.8, low * at3(0, -0.6, 0), Tones.Iron, METAL)
	Build.column(parent, 0.42, tall * 0.45, high * at3(0, -0.2, 0), Tones.Iron, METAL)
	Build.column(parent, 1.2, 0.8, head * at3(0, -0.8, 0), Tones.Iron, IRON)
	Build.column(parent, 1.25, 3.2, head, if lit then Tones.Lamp else Tones.Navy, if lit then GLOW else GLASS)
	Build.column(parent, 1.85, 1.2, head * at3(0, 3.2, 0), Tones.Iron, IRON)
	Build.column(parent, 0.4, 1, head * at3(0, 4.4, 0), Tones.Iron, IRON)
end

-- Cristal de farol apagado, con su plato, sus cuatro montantes y su tapa (7 piezas). `base` = debajo del plato.
local function cage(parent: Instance, base: CFrame, wide: number, tall: number, solid: Build.Options)
	Build.part(parent, v3(wide * 1.24, tall * 0.1, wide * 1.24), base * at3(0, tall * 0.05, 0), PALE_IRON, solid)
	Build.part(parent, v3(wide * 0.94, tall * 0.8, wide * 0.94), base * at3(0, tall * 0.5, 0), Tones.Navy, GLASS)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local post = base * at3(x * wide * 0.46, tall * 0.5, z * wide * 0.46)
			Build.part(parent, v3(wide * 0.12, tall * 0.82, wide * 0.12), post, Tones.Iron, IRON)
		end
	end
	Build.part(parent, v3(wide * 1.3, tall * 0.1, wide * 1.3), base * at3(0, tall * 0.95, 0), PALE_IRON, solid)
end

-- La casa-farol (unas 80 piezas): abajo, un piso de piedra con su puerta; encima, el farol, con la vela gastada dentro. La
-- puerta mira a -Z.
local function lanternHouse(parent: Instance, base: CFrame)
	Build.part(parent, v3(30, 4, 30), base * at3(0, -0.9, 0), Tones.StoneDark, STONE)
	Build.part(parent, v3(24, 13.4, 24), base * at3(0, 7.4, 0), Tones.Stone, STONE)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local corner = base * at3(x * 11.6, 5.6, z * 11.6) * A(0, x * z * 0.14, 0)
			Build.part(parent, v3(4.6, 10, 4.6), corner, Tones.StoneDark, STONE)
		end
	end
	Village.door(parent, base * at3(0, 1.4, -12.4), 6, 9, Tones.Maroon, true)
	for _, side in { -1, 1 } do
		Village.window(parent, base * at3(side * 6.6, 6.6, -12.2), 3, 4.4)
		Village.window(parent, base * A(0, side * QUARTER, 0) * at3(0, 7.4, -12.2), 6.4, 4.6)
	end
	-- El farol
	local FOOT, TALL = 14, 21
	Build.part(parent, v3(29, 2, 29), base * at3(0, FOOT + 1, 0), PALE_IRON, FORGED)
	Build.part(parent, v3(25, 1.6, 25), base * at3(0, FOOT + 2.8, 0), Tones.Iron, FORGED)
	local middle = FOOT + 3.6 + TALL / 2
	Build.part(parent, v3(18.6, TALL, 18.6), base * at3(0, middle, 0), Tones.Navy, {
		Material = M.Glass,
		Transparency = 0.3,
		CastShadow = false,
	})
	for turn = 0, 3 do
		local face = base * A(0, turn * QUARTER, 0) * at3(0, middle, -9.8)
		Build.part(parent, v3(2.4, TALL, 2.4), face * at3(9.8, 0, 0), PALE_IRON, FORGED)
		Build.part(parent, v3(1, TALL, 1), face, Tones.Iron, IRON)
		for _, height in { -0.2, 0.24 } do
			Build.part(parent, v3(19, 1.1, 1.3), face * at3(0, TALL * height, 0), Tones.Iron, IRON)
		end
	end
	local stub = base * at3(0, FOOT + 3.4, 0)
	Build.column(parent, 5.8, 8, stub, Tones.Cream, SOFT)
	Build.column(parent, 7, 1.4, stub, Tones.Cream, SOFT)
	Build.post(parent, 1.1, 3.6, stub * at3(0, 7.6, 0) * A(0.3, 0.4, 0.2), Tones.Ink, SOFT)
	-- Alero, tejado, respiradero y asa
	local eave = FOOT + 3.6 + TALL
	Build.part(parent, v3(26, 1.8, 26), base * at3(0, eave + 0.9, 0), Tones.Iron, FORGED)
	Village.spire(parent, base * at3(0, eave + 1.6, 0) * A(0, QUARTER / 2, 0), 20.4, 11, 4)
	Build.column(parent, 4, 5.4, base * at3(0, eave + 8.6, 0), PALE_IRON, IRON)
	Build.column(parent, 5.4, 1.2, base * at3(0, eave + 14, 0), Tones.Iron, IRON)
	local ring = base * at3(0, eave + 20, 0) * A(0, 0.5, 0)
	for index = 0, 9 do
		local link = ring * A(0, 0, index / 10 * TAU) * at3(0, 5.2, 0)
		Build.part(parent, v3(3.7, 1.1, 1.1), link, PALE_IRON, IRON)
	end
	Village.plaque(parent, base * at3(0, FOOT + 1.6, -15) * A(0, 0, 0.02), 23, 4.4, "LEAVE A LIGHT ON", Tones.Maroon)
	Village.plaque(parent, base * at3(0, 6.4, -13.4) * A(0, 0, -0.06), 6.6, 2.8, "WICKS: BACK SOON", Tones.Teal)
end

-- Caja de cerillas abierta, con las que ya se gastaron alrededor (14 piezas). El rótulo mira a -Z.
local function matchbox(parent: Instance, base: CFrame, rng: Random)
	Build.part(
		parent,
		v3(16, 5.4, 9),
		base * at3(0, 2.6, 0),
		Tones.Teal,
		{ Material = M.SmoothPlastic, CastShadow = true }
	)
	Build.part(parent, v3(8, 4.4, 8), base * at3(11, 2.2, 0), Tones.Crate, { Material = M.WoodPlanks })
	Village.plaque(parent, base * at3(0, 2.8, -4.4), 12, 2.6, "MATCHES. ALL USED.", Tones.Maroon)
	for index = 0, 4 do
		local spot = base * at3(4 + index * 3.6, 0.4, -9 - index * 2 % 5) * A(0, rng:NextNumber(0, TAU), QUARTER - 0.04)
		Build.post(parent, 0.7, 7.4, spot, Tones.Crate, TRIM)
		Build.part(parent, v3(1.1, 1.8, 1.1), spot * at3(0, 7.6, 0) * A(0.2, 0.3, 0.2), Tones.Ink, SOFT)
	end
end

function Island.decorate(stop: Stop, folder: Folder, refs: Common.Refs)
	local place = Layout.new(stop, folder, refs, 113, Village.Skins.Gloom)
	local rng = place.Rng
	local home = place:at(LAIR.At.X, LAIR.Floor, LAIR.At.Y)
	-- Todos miran hacia la guarida, y tiran más de ellos cuanto más cerca están
	local function longing(spot: Vector3): (CFrame, number)
		local gap = (v3(home.X, spot.Y, home.Z) - spot).Magnitude
		return Common.facing(spot, home), math.clamp(1 - gap / 290, 0.14, 0.62)
	end
	place:keep(HOUSE.X, HOUSE.Y, 26)
	for _, row in QUEUE do
		place:keep(row[1], row[2], 8)
	end
	for _, row in GUIDES do
		place:keep(row[1], row[2], 8)
	end
	place:keep(130, 22, 17)
	-- Desde el muelle y desde el mar se tienen que ver la cola y la casa-farol
	place:clear(place:at(222, 0, 20), place:at(186, 0, 14), 18)
	place:keep(222, 66, 34)
	place:keep(222, -26, 34)

	-- Faroles hasta en el tejado
	place.Crown = function(parent: Instance, roof: CFrame, house: Layout.Lodge, index: number)
		local side = if house.Mirror then 1 else -1
		local rows = if house.Floors > 1
			then { { 0, 15.2, -11, 7 }, { 0, 15.2, -2, 11 }, { 0, 15.2, 9, 5.4 } }
			else {
				{ side * 14, 0, -9, 9 },
				{ side * 6, 0, 2, 13 },
				{ side * 15, 0, 8, 6 },
				{ side * -14, 0, 10, 8 },
			}
		for _, row in rows do
			local spot = (roof * at3(row[1], row[2], row[3])).Position
			local frame, lean = longing(spot)
			lamp(parent, frame, row[4] + index % 3, lean)
		end
	end
	place:build(PLAN)

	-- La casa-farol, su cola y las cerillas gastadas
	local plaza = place:frame(HOUSE.X, HOUSE.Y, FACING)
	lanternHouse(Build.model(folder, "CasaFarol"), plaza * A(0, 0, 0.03))
	for index, row in QUEUE do
		local spot = place:spot(row[1], row[2])
		local ahead = QUEUE[index - 1]
		local front = if ahead then place:spot(ahead[1], ahead[2]) else plaza.Position
		lamp(folder, Common.facing(spot, front), row[3], row[4])
	end
	matchbox(folder, place:frame(130, 20, -1.3), rng)
	for _, row in GUIDES do
		lamp(folder, place:frame(row[1], row[2]), 14, 0, true)
	end

	-- Demasiados faroles
	for index = 1, 58 do
		local point = Common.ring(LAIR, index * 2.399, 126 + index * 3.4)
		if point.Magnitude < stop.Radius - 42 and place:free(point.X, point.Y, 3) then
			local spot = place:spot(point.X, point.Y)
			local corner = place:spot(point.X + 2, point.Y + 2)
			local other = place:spot(point.X - 2, point.Y - 2)
			if math.abs(corner.Y - spot.Y) < 1 and math.abs(other.Y - spot.Y) < 1 then
				local frame, lean = longing(spot)
				lamp(folder, frame, 8 + index * 5 % 11, lean)
				place:keep(point.X, point.Y, 5)
			end
		end
	end

	-- La subida: tres faroles enormes, y sobre cada uno, otro pequeño que sí luce
	Common.climb(stop, folder, LAIR, CLIMB, place.Avoid, function(frame, drop, index)
		local top = frame * A(0, -QUARTER, 0)
		local model = Build.model(folder, "FarolEnorme")
		Build.part(model, v3(16, 2.6, 15), top * at3(0, -1.3, 0), PALE_IRON, FORGED)
		cage(model, top * at3(0, -14, 0), 10.4, 12, FORGED)
		Build.column(model, 2.4, drop - 11, top * at3(0, -drop - 2, 0), Tones.Iron, FORGED)
		Build.column(model, 4.2, 2, top * at3(0, -15.6, 0), Tones.Iron, FORGED)
		Build.column(model, 5, 5, top * at3(0, -drop - 2, 0), Tones.Iron, FORGED)
		lamp(model, top * at3(if index % 2 == 0 then -6 else 6, 0, -5.4), 4.4, 0, true)
	end, function() end) -- el comienzo está en la terraza, y ya lo señala el último de GUIDES

	-- Las rocas: hay que poder esconderse detrás de pie
	for index = 0, ROCKS.Count - 1 do
		local angle = (index + 0.5) / ROCKS.Count * TAU
		local foot = at3(home + v3(math.cos(angle), 0, math.sin(angle)) * ROCKS.Reach) * A(0, -angle, 0)
		local model = Build.model(folder, "Refugio")
		Build.part(model, v3(5, 17, ROCKS.Width), foot * at3(0, 5, 0) * A(0, 0, 0.05), place.Skin.Stone, STONE)
		Build.part(
			model,
			v3(7, 9, ROCKS.Width * 0.7),
			foot * at3(1, 1.4, 1) * A(0.06, 0.3, -0.05),
			place.Skin.Dark,
			{ Material = M.Slate }
		)
	end
	-- Los que se asomaron demasiado, y los que acabaron dentro
	for index = 0, 9 do
		local angle = index / 10 * TAU + 0.95
		local edge, floor = Common.ring(LAIR, angle, 90), Common.ring(LAIR, angle + 0.2, 68)
		if index % 5 ~= 4 then
			lamp(folder, (longing(place:spot(edge.X, edge.Y))), 9 + index % 3 * 2, 0.7 + index % 2 * 0.24)
		end
		if math.abs(angle - 1.57) > 0.5 and math.abs(angle + 0.2 - 2.6) > 0.3 then
			local fallen = at3(place:spot(floor.X, floor.Y, 1.6)) * A(0.4, angle, QUARTER - 0.3)
			cage(folder, fallen * at3(0, -2.6, 0), 3.4, 5.2, IRON)
		end
	end
	-- La salida: cae en lo alto del borde, y de ahí se baja por los bloques
	local out, landing = Common.ring(LAIR, 2.6, 66), Common.ring(LAIR, 2.7, 95)
	Village.trampoline(folder, place:spot(out.X, out.Y), 6, place:spot(landing.X, landing.Y))

	place:plant(113, 40, 27, { Palm = 0.06, Tree = 0, Bush = 0.3, Dead = 0.34, Rock = place.Skin.Stone })

	-- Y ahora, las luces: ventanas a oscuras y, de los faroles, solo los del muelle, los del camino y los de las casas
	local function lit(spot: Vector3): boolean
		local x, z = spot.X - stop.Center.X, spot.Z - stop.Center.Z
		if x > stop.PierFrom.X then
			return true
		end
		for _, house in PLAN.Lodges or {} do
			if math.abs(x - house.X) < 23 and math.abs(z - house.Z) < 23 then
				return true
			end
		end
		for index = 1, #WAY - 1 do
			local from, step = WAY[index], WAY[index + 1] - WAY[index]
			local t = math.clamp((at(x, z) - from):Dot(step) / step:Dot(step), 0, 1)
			if (from + step * t - at(x, z)).Magnitude < 24 then
				return true
			end
		end
		return false
	end
	local pane, ember = Tones.Pane:ToHex(), Tones.Ember:ToHex()
	for _, piece in folder:GetDescendants() do
		if piece:IsA("BasePart") and piece.Material == M.Neon then
			local tone = piece.Color:ToHex()
			if tone == pane or tone ~= ember and not lit(piece.Position) then
				piece.Material = M.Glass
				piece.Color = Tones.Navy
			end
		end
	end
end

return Island
