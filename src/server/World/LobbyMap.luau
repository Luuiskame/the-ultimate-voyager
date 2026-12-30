--!strict
-- Lobby: una plaza con hoguera, al atardecer. Se aparece al sur (+Z), de cara al mar: a la derecha queda el Salón de la
-- Fama; a la izquierda, la tienda; y al fondo, el muelle donde se arman las tripulaciones, con los barcos detrás.
-- Entre la llegada y el muelle no va nada alto: es lo primero que se tiene que ver.
-- El campo de tiro está detrás de la tienda y el Circuito del Delfín, detrás del Salón.
--
-- Los edificios, las rocas y las plantas están modelados en Blender (carpeta blender/) y llegan en LobbyModel.rbxm:
--   Mallas    lo que se ve. Ni chocan ni las tocan los rayos
--   Bloques   lo que choca, da sombra y tapa la cámara: piezas lisas metidas dentro de las mallas
-- Aquí se pone todo en su sitio y se añade lo que usa el juego: carteles, armas, aros, luces, tiro y circuito.
-- Los tableros, las estatuas, las fichas y los maniquíes solo llevan una etiqueta ("Fama", "Ficha" o "Maniqui"): lo que
-- enseñan lo pone el cliente (client/View/HallView y client/View/ShopView).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local LobbyShopConfig = require(ReplicatedStorage.Shared.Config.LobbyShopConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Build = require(script.Parent.Build)
local Kit = require(script.Parent.Kit)
local T = require(script.Parent.TerrainBuilder)

local C = Build.Colors
local M = Enum.Material
local UP = Vector3.yAxis
local A = CFrame.Angles
local at3 = CFrame.new
local rgb = Color3.fromRGB
local TRIM = { Material = M.Wood, CanCollide = false } :: Build.Options
local TIMBER = { Material = M.Wood } :: Build.Options
local PLANK = { Material = M.WoodPlanks } :: Build.Options
local HIDDEN = { Transparency = 1, CanCollide = false, CastShadow = false } :: Build.Options

local CENTER = RouteConfig.LobbyCenter
local RADIUS = RouteConfig.LobbyRadius
local LAWN = 7
local GOLD, CREAM = rgb(243, 223, 166), rgb(246, 232, 192)
local WARM = rgb(255, 226, 196)

local function at(x: number, y: number, z: number): Vector3
	return CENTER + Vector3.new(x, y, z)
end

-- A ras de césped en (x, z), con la fachada mirando a (tx, tz).
local function facing(x: number, z: number, tx: number, tz: number): CFrame
	return CFrame.lookAt(at(x, LAWN, z), at(tx, LAWN, tz))
end

-- Las mismas medidas que en Blender (blender/lobby.py y blender/edificios.py): si allí se mueve algo, aquí también.
-- De los edificios, el origen es el centro de la fachada, que mira a -Z; por dentro se avanza hacia +Z.
local HALL, HALL_W, HALL_D, HALL_H = facing(90, -30, 0, 10), 88, 62, 36
local SHOP, SHOP_W, SHOP_D = facing(-91, -30, 0, 10), 84, 54
local FLOOR = 1.2 -- el suelo de los dos, sobre el césped
local AISLE_SIGHT = 48 -- desde dónde se ven las auras de dentro de la tienda: desde la plaza costarían sin que se notaran
local DOCK, DOCK_DEPTH, DOCK_BEAM = at3(at(0, LAWN + 0.6, -168)), 44, 23
local PAD_X, PAD_RADIUS = { -46, 0, 46 }, 13
local PAD_COLORS = { rgb(206, 74, 66), rgb(214, 160, 52), rgb(58, 160, 156) }
local BOARD = facing(-88, -126, 4, 74) -- el Top 10 de fuera, junto al muelle
local FIRE = at(0, LAWN, -16)
-- Las farolas, a los dos lados (x, z). En medio de la plaza no: cualquiera tapa el muelle, el Top 10 o un edificio
local LAMPS = { Vector2.new(52, 78), Vector2.new(71, -141) }
local RANGE = SHOP * at3(0, 0.4, 76)

-- Dónde cuelga cada arma en la tienda, y su largo. "Fondo", "Izquierda" y "Derecha" son las paredes, según se entra.
local RACKS: { { Weapon: string, Wall: string, X: number, Length: number } } = {
	{ Weapon = "metralleta", Wall = "Fondo", X = 31.4, Length = 10.5 },
	{ Weapon = "ak47", Wall = "Fondo", X = 14.6, Length = 12.4 },
	{ Weapon = "rifle", Wall = "Fondo", X = -14.6, Length = 12.4 },
	{ Weapon = "arponera", Wall = "Fondo", X = -31.4, Length = 11.6 },
	{ Weapon = "pistola", Wall = "Izquierda", X = 9.8, Length = 9 },
	{ Weapon = "trabuco", Wall = "Izquierda", X = 26.5, Length = 12.4 },
	{ Weapon = "r15", Wall = "Izquierda", X = 43.2, Length = 12.4 },
	{ Weapon = "sable", Wall = "Derecha", X = 9.8, Length = 12.4 },
	{ Weapon = "ancla", Wall = "Derecha", X = 26.5, Length = 12.4 },
}

export type Pad = { Id: number, Position: Vector3, Radius: number, Ring: { Part }, Sign: TextLabel }
export type Refs = {
	Spawns: { CFrame },
	Pads: { Pad },
	Pedestals: { { Weapon: string, Part: Part } },
	Dummies: { Vector3 },
	Race: { Start: Vector3, Finish: Vector3, Board: TextLabel },
}

local LobbyMap = {}

local function height(x: number, z: number): (number, Enum.Material)
	local h, edge = T.coast(x, z, RADIUS, LAWN, 16, 3.3)
	h = T.mix(h, LAWN, T.disc(x, z, 0, -10, 144, 178))
	-- La orilla de los barcos es recta y baja rápido hacia el agua.
	h = T.mix(h, -24, T.smooth((-150 - z) / 26))
	return h, if edge < 30 or z < -146 then M.Sand else M.Grass
end

-- Las plantas, mientras no estén subidas las mallas: las de Kit, en su mismo sitio.
local PLANTS: { [string]: (parent: Instance, base: Vector3, rng: Random) -> () } = {
	Palma = function(parent, base, rng)
		Kit.palm(parent, base, rng, 1.2)
	end,
	Seco = function(parent, base, rng)
		Kit.deadTree(parent, base, rng, 1.2)
	end,
	Pita = Kit.bush,
	Maceta = function(parent, base)
		for turn = 0, 2 do
			local leaf = at3(base + UP * 3.6) * A(0.35, turn * 2.1, 0.5)
			Build.part(parent, Vector3.new(0.9, 4.2, 0.9), leaf, C.Leaf, { Material = M.Grass, CanCollide = false })
		end
	end,
	Jard = function(parent, base)
		Build.part(parent, Vector3.new(4.2, 1.7, 1.7), at3(base + UP * 0.6) * A(0, 0.4, 0), C.Leaf, {
			Material = M.Grass,
			CanCollide = false,
		})
	end,
}

-- Lo que llega de Blender. Si aún no están subidas las mallas, trae en su lugar piezas de Roblox (Detalles).
local function model(parent: Instance)
	local source = script.Parent:FindFirstChild("LobbyModel") :: any
	if not source then
		warn("[Lobby] falta World/LobbyModel.rbxm: se hace con blender/montar.js")
		return
	end
	local copy = source:Clone()
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			item.CFrame += CENTER
		end
	end
	copy.Name = "Modelo"
	copy.Parent = parent
	local rng = Random.new(77)
	for _, mark in copy.Plantas:GetChildren() do
		PLANTS[mark.Name](copy, mark.Position, rng)
	end
	copy.Plantas:Destroy()
end

-- Un texto en el aire, a ras de la tabla que ya trae la malla. `spot` = su centro; se lee desde -Z.
local function sign(parent: Instance, spot: CFrame, width: number, tall: number, text: string, color: Color3): TextLabel
	local panel = Build.part(parent, Vector3.new(width, tall, 0.1), spot, C.Panel, HIDDEN)
	panel.Name = "Cartel"
	return Build.label(panel, Enum.NormalId.Front, text, color)
end

-- Para el cliente: aquí va un tablero o la estatua de un puesto (1, 2 o 3).
local function fame(parent: Instance, spot: CFrame, width: number, tall: number, what: string, place: number?)
	local mark = Build.part(parent, Vector3.new(width, tall, 0.1), spot, C.Panel, HIDDEN)
	mark.Name = "Fama_" .. what
	mark:SetAttribute("Fama", what)
	mark:SetAttribute("Place", place)
	mark:AddTag("Fama")
end

local function glow(parent: Instance, spot: CFrame, range: number, brightness: number, color: Color3?): Part
	local bulb = Build.part(parent, Vector3.one, spot, WARM, HIDDEN)
	bulb.Name = "Luz"
	Build.light(bulb, color or WARM, range, brightness)
	return bulb
end

-- Muelle --------------------------------------------------------------------------------------------

local function dock(parent: Instance): { Pad }
	local front = DOCK * at3(0, DOCK_BEAM, DOCK_DEPTH / 2) * A(0, math.pi, 0)
	sign(parent, front * at3(0, 8.6, -2.44), 62, 7.4, "CHOOSE YOUR CREW", CREAM)

	local pads: { Pad } = {}
	for index = 1, GameConfig.CrewPads do
		local x, color = PAD_X[index], PAD_COLORS[index]
		local center = DOCK.Position + Vector3.new(x, 0, 1)
		local ring = Kit.plate(parent, at3(center - UP * 0.1), PAD_RADIUS, 0.3, color, {
			Name = "Aro",
			Material = M.Neon,
			Transparency = 0.45,
			CanCollide = false,
			CastShadow = false,
		})
		Kit.plate(parent, at3(center), PAD_RADIUS - 0.9, 0.32, C.WoodLight, {
			Material = M.WoodPlanks,
			CanCollide = false,
			CastShadow = false,
		})
		-- Su cartel cuelga de la portada, delante del aro; detrás, su barco
		local board = sign(parent, front * at3(-x, -5.2, 0.33), 26, 6.4, "CREW " .. index, C.White)
		Kit.barge(parent, at3(at(x * 52 / 46, 0, -264)), 1, color)
		table.insert(pads, { Id = index, Position = center, Radius = PAD_RADIUS, Ring = ring, Sign = board })
		glow(parent, at3(center + UP * 15), 34, 0.6)
	end
	return pads
end

-- Plaza ---------------------------------------------------------------------------------------------

local function plaza(parent: Instance)
	local flame = glow(parent, at3(FIRE + UP * 2.4), 44, 1.5, rgb(255, 150, 78))
	Kit.smoke(flame, 1.6, rgb(84, 80, 90))
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(rgb(255, 170, 80))
	sparks.LightEmission = 1
	sparks.Rate, sparks.Speed, sparks.Lifetime = 7, NumberRange.new(4, 8), NumberRange.new(1, 2)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparks.SpreadAngle = Vector2.new(24, 24)
	sparks.Acceleration = UP * 3
	sparks.Parent = flame
	for _, spot in LAMPS do
		for _, side in { -1, 1 } do
			glow(parent, at3(at(side * spot.X, LAWN + 15.5, spot.Y)), 30, 0.7)
		end
	end
end

-- Salón de la Fama ----------------------------------------------------------------------------------

local function hall(parent: Instance)
	sign(parent, HALL * at3(0, 26.8, -8.72), 27.4, 4.5, "HALL OF FAME", GOLD)

	-- Al fondo, el Top 10; debajo, las estatuas de las tres primeras personas
	local back = HALL * at3(0, 0, HALL_D - 3.4)
	fame(parent, back * at3(0, 21.6, -0.74), 58, 14.6, "Top")
	fame(parent, back * at3(0, 31.15, -0.68), 47, 3.9, "Title")
	local podium = HALL * at3(0, FLOOR, HALL_D - 10)
	for place, spot in { { 0, 3.6 }, { 11, 2.6 }, { -11, 2 } } do
		local x, tall = spot[1], spot[2]
		fame(parent, podium * at3(x, tall + 0.35, 0), 9, 0.1, "Statue", place)
		fame(parent, podium * at3(x, tall / 2 + 0.05, -4.54), 9.8, tall - 0.35, "Name", place)
	end
	-- En las paredes: a la izquierda según se entra, quienes lo pasaron antes que nadie; a la derecha, el Top 50
	local left = HALL * at3(HALL_W / 2 - 2.3, 0, HALL_D / 2 + 0.5) * A(0, math.pi / 2, 0)
	local right = HALL * at3(-HALL_W / 2 + 2.3, 0, HALL_D / 2 + 0.5) * A(0, -math.pi / 2, 0)
	sign(parent, left * at3(0, 31.6, -0.58), 42, 2.7, "FIRST TO BEAT THE GAME", GOLD)
	fame(parent, left * at3(0, 16.6, -0.44), 51.5, 24.4, "First")
	sign(parent, right * at3(0, 31.6, -0.58), 28, 2.7, "TOP 50", GOLD)
	fame(parent, right * at3(0, 16.6, -0.54), 53, 24.4, "Board")

	for _, z in { 16, 41 } do
		glow(parent, HALL * at3(0, HALL_H - 9, z), 46, 0.68)
	end
	for _, side in { -1, 1 } do
		glow(parent, HALL * at3(side * 28, 20, HALL_D / 2), 38, 0.5)
	end
	glow(parent, HALL * at3(0, 14, -13), 26, 0.7)
	Kit.smoke(Build.part(parent, Vector3.one, HALL * at3(31, HALL_H + 22.6, 42), WARM, HIDDEN), 3, rgb(74, 70, 82))

	-- Fuera, el Top 10 en grande: se ve desde la llegada y mientras se espera a la tripulación
	fame(parent, BOARD * at3(0, 21, -0.74), 27, 27, "Top")
	fame(parent, BOARD * at3(0, 37.1, -0.68), 24, 4.4, "Title")
end

-- Tienda --------------------------------------------------------------------------------------------

-- Un arma a la vista y su ficha. Desde cualquiera de ellas se abre la tienda.
local function offer(
	parent: Instance,
	id: string,
	spot: CFrame,
	length: number,
	card: CFrame,
	width: number,
	wall: boolean
)
	local def = WeaponConfig.Weapons[id]
	local mark = Build.part(parent, Vector3.one, spot, C.Panel, HIDDEN)
	mark.Name = "Pedestal_" .. id
	mark:SetAttribute("Weapon", id)
	mark:SetAttribute("Length", length) -- a qué largo se enseña
	mark:SetAttribute("Wall", wall) -- colgada y quieta; si no, de pie y dando vueltas
	local panel = Build.part(parent, Vector3.new(width, width * 8.6 / 14, 0.1), card, C.Panel, HIDDEN)
	panel.Name = "Ficha"
	panel:SetAttribute("Weapon", id)
	panel:AddTag("Ficha")
	local prompt = Build.prompt(panel, "View", def.Name, 13)
	prompt.Name = "AbrirTiendaLobby"
	prompt:SetAttribute("Weapon", id)
end

-- El cartel de un aura o de una skin: cómo se llama y cuánto vale. Desde él se abre la tienda. `sight` = desde dónde se lee.
local function label(parent: Instance, item: CosmeticConfig.Cosmetic, spot: CFrame, width: number, sight: number?)
	local panel = Build.part(parent, Vector3.new(width, width * 2.1 / 8.6, 0.1), spot, C.Panel, HIDDEN)
	panel.Name = "Ficha"
	panel:SetAttribute("Weapon", item.Id)
	panel:SetAttribute("Sight", sight)
	panel:AddTag("Ficha")
	local prompt = Build.prompt(panel, "View", item.Name, 11)
	prompt.Name = "AbrirTiendaLobby"
	prompt:SetAttribute("Weapon", item.Id)
end

-- Una marca: aquí pone el cliente un maniquí con esa aura. `sight` = desde cuán lejos se dibuja, si no es desde la plaza.
local function dummy(parent: Instance, item: CosmeticConfig.Cosmetic, feet: CFrame, scale: number, sight: number?)
	local mark = Build.part(parent, Vector3.new(2, 6, 2), feet * at3(0, 3, 0), C.Panel, {
		Transparency = 1,
		CanQuery = false,
		CanCollide = false,
		CastShadow = false,
	})
	mark.Name = "Maniqui"
	mark:SetAttribute("Aura", item.Id)
	mark:SetAttribute("Scale", scale)
	mark:SetAttribute("Sight", sight)
	mark:AddTag("Maniqui")
end

-- Delante de la tienda, en dos tarimas: las primeras auras de pago, puestas en maniquíes. Al aire libre y a lo grande, para que se vean
-- desde la plaza y ninguna se coma a la de al lado.
local function stage(parent: Instance)
	local top, scale = 0.7, 1.5
	for _, side in { -1, 1 } do
		local deck = SHOP * at3(side * 25.5, 0, -15.5)
		Build.part(parent, Vector3.new(34, 2, 15), deck * at3(0, top - 1, 0), C.WoodDark, PLANK)
		Build.part(
			parent,
			Vector3.new(35.2, 2, 16.2),
			deck * at3(0, top - 1.35, 0),
			C.StoneDark,
			{ Material = M.Slate }
		)
	end
	local index = 0
	for _, item in CosmeticConfig.List do
		if item.Kind ~= "Aura" or not item.Robux or index == 4 then
			continue
		end
		local x = (if index < 2 then 25.5 else -25.5) + (if index % 2 == 0 then 8.6 else -8.6)
		index += 1
		dummy(parent, item, SHOP * at3(x, top, -15), scale)
		-- Su cartel, en el borde de la tarima y echado hacia atrás
		local spot = SHOP * at3(x, top + 0.95, -22.4) * A(0.5, 0, 0)
		Build.part(parent, Vector3.new(9, 2.5, 0.35), spot * at3(0, 0, 0.26), C.Wood, TRIM)
		label(parent, item, spot, 8.6)
	end
end

-- Dentro, a los lados de la alfombra: las otras auras de pago, las sutiles. Con menos luz lucen más, y desde la plaza no cuestan.
local function aisle(parent: Instance)
	local index = 0
	for _, item in CosmeticConfig.List do
		if item.Kind ~= "Aura" or not item.Robux then
			continue
		end
		index += 1
		if index <= 4 or index > 8 then
			continue
		end
		local side = if index % 2 == 1 then 1 else -1
		local base = SHOP * at3(side * 9.2, FLOOR, if index < 7 then 28 else 38) * A(0, side * 0.3, 0)
		Build.column(parent, 2.5, 0.8, base, C.Stone, { Material = M.Slate })
		dummy(parent, item, base * at3(0, 0.8, 0), 1.2, AISLE_SIGHT)
		-- Su cartel, a los pies y echado hacia atrás
		local spot = base * at3(0, 1, -3) * A(0.6, 0, 0)
		Build.part(parent, Vector3.new(5.7, 1.7, 0.3), spot * at3(0, 0, 0.24), C.Wood, TRIM)
		label(parent, item, spot, 5.3, AISLE_SIGHT)
	end
end

-- Los escaparates: las skins de pago, que dan vueltas en su peana. Tres en cada uno.
local function windows(parent: Instance)
	local top = 4.4 -- a ras del alféizar
	for _, side in { -1, 1 } do
		local low = top - FLOOR
		Build.part(
			parent,
			Vector3.new(18.8, low - 0.4, 6.3),
			SHOP * at3(side * 27, FLOOR + low / 2 - 0.2, 4.7),
			C.Wood,
			PLANK
		)
		Build.part(parent, Vector3.new(19.8, 0.5, 7.2), SHOP * at3(side * 27, top - 0.25, 4.9), C.WoodDark, TIMBER)
	end
	local index = 0
	for _, item in CosmeticConfig.List do
		if item.Kind ~= "Skin" or not item.Robux or index == 6 then
			continue
		end
		local x = (if index < 3 then 27 else -27) + (1 - index % 3) * 5.6
		index += 1
		local spot = SHOP * at3(x, top, 4.7)
		Build.column(parent, 1.7, 0.7, spot, C.Stone, { Material = M.Slate, CanCollide = false })
		local mark = Build.part(parent, Vector3.one, spot * at3(0, 4.3, 0), C.Panel, HIDDEN)
		mark.Name = "Pedestal_" .. item.Id
		mark:SetAttribute("Weapon", item.Weapon)
		mark:SetAttribute("Skin", item.Id)
		mark:SetAttribute("Length", 5.3)
		label(parent, item, SHOP * at3(x, FLOOR + 1.75, 7.92) * A(0, math.pi, 0), 5.3)
	end
end

local function shop(parent: Instance)
	stage(parent)
	aisle(parent)
	windows(parent)
	sign(parent, SHOP * at3(0, 20.4, -2.42), 27, 3.7, "SHOP", CREAM)
	for _, side in { -1, 1 } do
		local flag = SHOP * at3(-SHOP_W / 2 - 0.6 + side * 0.62, 21.8, -6) * A(0, -side * math.pi / 2, 0)
		sign(parent, flag, 7, 3, "Weapons", rgb(255, 122, 104))
	end

	for _, rack in RACKS do
		local frame = if rack.Wall == "Fondo"
			then SHOP * at3(rack.X, FLOOR, SHOP_D - 2.1)
			elseif rack.Wall == "Izquierda" then SHOP * at3(SHOP_W / 2 - 2.1, FLOOR, rack.X) * A(0, math.pi / 2, 0)
			else SHOP * at3(-SHOP_W / 2 + 2.1, FLOOR, rack.X) * A(0, -math.pi / 2, 0)
		local melee = WeaponConfig.Weapons[rack.Weapon].Kind == "Melee"
		local spot = frame * at3(0, 14, -1.9) * A(0, 0, if melee then -0.16 else -0.06) * A(0, math.pi / 2, 0)
		if rack.Weapon == "ancla" then
			spot *= A(0, 0, math.pi / 2) -- de plano: si no, una punta atraviesa la pared
		end
		offer(parent, rack.Weapon, spot, rack.Length, frame * at3(0, 5.6, -1.1), 14, true)
	end
	-- Las dos que más se lucen, en su pedestal, vueltas hacia la alfombra
	for index, id in LobbyShopConfig.Showcase do
		local side = if index == 1 then 1 else -1
		local base = SHOP * at3(side * 20, FLOOR, 19) * A(0, side * 0.95, 0)
		local card = base * at3(0, 3.9, -7.4) * A(0.75, 0, 0) * at3(0, 0, -0.35)
		offer(parent, id, base * at3(0, 10.1, 0), 12.4, card, 14 * 0.74, false)
	end

	Kit.npc(parent, SHOP * at3(0, FLOOR + 1, SHOP_D - 6), LobbyShopConfig.Keeper)
	local counter = Build.part(parent, Vector3.one, SHOP * at3(0, FLOOR + 4.4, SHOP_D - 11.5), C.Panel, HIDDEN)
	Build.prompt(counter, "View", "Shop", 12).Name = "AbrirTiendaLobby"

	for _, z in { 13, 37 } do
		glow(parent, SHOP * at3(0, 17, z), 44, 0.62)
	end
	for _, side in { -1, 1 } do
		glow(parent, SHOP * at3(side * 29, 15, SHOP_D / 2 + 4), 34, 0.45)
	end
	glow(parent, SHOP * at3(0, 12, -7), 26, 0.7)
	Kit.smoke(Build.part(parent, Vector3.one, SHOP * at3(-24, 59, 36), WARM, HIDDEN), 3, rgb(74, 70, 82))
end

-- Campo de tiro -------------------------------------------------------------------------------------

-- Sale de la puerta lateral de la tienda. Se tira hacia el mar, a unos muñecos subidos en tarimas.
local function shootingRange(parent: Instance): ({ { Weapon: string, Part: Part } }, { Vector3 })
	local door = SHOP * at3(-SHOP_W / 2 + 2.49, 18.3, 43) * A(0, -math.pi / 2, 0)
	sign(parent, door * at3(0, 0.6, 0), 13.4, 1.9, "SHOOTING RANGE", CREAM)
	sign(parent, door * at3(0, -0.95, 0), 13.4, 1.05, "Try any weapon for free", rgb(232, 194, 122))
	local rng = Random.new(6)
	Kit.stones(
		parent,
		(SHOP * at3(-SHOP_W / 2 - 8, 0, 43)).Position,
		(SHOP * at3(-SHOP_W / 2 + 10, 0, 63)).Position,
		rng
	)

	Build.part(parent, Vector3.new(80, 1.4, 22), RANGE * at3(0, -0.4, 0), C.WoodLight, PLANK)
	Build.part(parent, Vector3.new(80, 0.8, 1.2), RANGE * at3(0, 3.6, 10.2), C.WoodDark, TRIM)
	for index = 0, 6 do
		Build.post(parent, 1.2, 4, RANGE * at3((index / 6 - 0.5) * 78, 0, 10.2), C.WoodDark, TRIM)
	end

	local pedestals: { { Weapon: string, Part: Part } } = {}
	for _, id in WeaponConfig.Order do
		-- Dos filas al tresbolillo: la de delante deja sitio para tirar.
		local def = WeaponConfig.Weapons[id]
		if def.Prize then
			continue
		end
		local index = #pedestals
		local row, column = index // 6, index % 6
		local spot = RANGE * at3((column - 2.5) * 13 + (row - 0.5) * 6.5, 0.3, 4 - row * 9)
		Build.post(parent, 3.6, 2.6, spot, C.Stone, { Material = M.Slate })
		local top = Build.part(
			parent,
			Vector3.new(4.4, 0.5, 4.4),
			spot + UP * 2.85,
			Build.Festive[index % #Build.Festive + 1],
			{ Material = M.WoodPlanks }
		)
		top.Name = "Pedestal_" .. id
		top:SetAttribute("Weapon", id)
		Build.billboard(
			top,
			`{def.Name}\n<font color="#D8BE84">{def.Class}</font>`,
			UDim2.new(3.4, 40, 1.05, 12),
			Vector3.new(0, 8.4 - row * 2.6, 0), -- los de atrás, más altos: no se pisan
			34
		)
		local prompt = Build.prompt(top, "Grab", def.Name, 9)
		prompt.Name = "EquiparArma"
		table.insert(pedestals, { Weapon = id, Part = top })
	end

	local dummies: { Vector3 } = {}
	for index = 0, 7 do
		local spot = RANGE * at3((index - 3.5) * 9, 0.5, 36 + index % 3 * 13)
		Build.part(parent, Vector3.new(7, 1, 7), spot - UP * 0.5, C.Wood, PLANK)
		Build.post(parent, 1.6, 34, spot - UP * 34.5, C.WoodDark, { Material = M.Wood, CastShadow = false })
		table.insert(dummies, spot.Position)
	end
	return pedestals, dummies
end

-- Circuito del Delfín -------------------------------------------------------------------------------

local function platform(parent: Instance, spot: Vector3, size: number, color: Color3)
	Build.part(parent, Vector3.new(size, 1.4, size), at3(spot - UP * 0.7), color, PLANK)
	Build.part(parent, Vector3.new(size + 1, 1.2, size + 1), at3(spot - UP * 1.9), C.WoodDark, TRIM)
	local low = CENTER.Y - 26
	Build.post(parent, 2.4, spot.Y - 2.4 - low, at3(spot.X, low, spot.Z), C.WoodDark, {
		Material = M.Wood,
		CastShadow = false,
	})
end

local function race(parent: Instance): { Start: Vector3, Finish: Vector3, Board: TextLabel }
	local colors = Build.Festive
	local start, finish = at(182, 9, 34), at(192, 10, -124)
	platform(parent, start, 18, C.Yellow)
	Kit.arch(parent, at3(start - UP * 1) * A(0, math.pi / 2, 0), 20, "START", "START")
	local steps = {
		{ At = at(200, 12, 22), Size = 12 },
		{ At = at(218, 16, 8), Size = 12 },
		{ At = at(243, 22, -6), Size = 12 }, -- doble salto
		{ At = at(278, 22, -24), Size = 15 }, -- dash
	}
	for index, step in steps do
		platform(parent, step.At, step.Size, colors[index])
	end
	-- Hongo hacia la torre
	local tower = at(280, 54, -58)
	Kit.mushroom(parent, at(280, 22, -25), 5, C.Red, tower)
	platform(parent, tower, 17, C.Purple)
	-- Tobogán: aquí se luce deslizarse
	local top, bottom = at(277, 54, -67), at(233, 14, -131)
	local length = (bottom - top).Magnitude
	local ramp = CFrame.lookAt(top, bottom) * at3(0, -0.6, -length / 2)
	Build.part(parent, Vector3.new(14, 1.2, length), ramp, C.Blue, { Material = M.Metal })
	for _, side in { -1, 1 } do
		Build.part(parent, Vector3.new(1.2, 2.8, length), ramp * at3(side * 7.4, 1, 0), C.WoodDark, TIMBER)
	end
	platform(parent, at(228, 14, -140), 18, C.Teal)
	platform(parent, finish, 19, C.Yellow)
	Kit.arch(parent, at3(finish - UP * 1) * A(0, math.pi / 4, 0), 22, "FINISH", "FINISH")

	-- Los mejores tiempos, junto a la salida
	local frame = CFrame.lookAt(at(158, LAWN, 8), at(134, LAWN, 34))
	local board = Build.label(Kit.board(parent, frame, 24, 13, 4), Enum.NormalId.Front, "", C.Panel)
	-- Desde la plaza no se ve, así que un letrero dice por dónde es
	Kit.sign(parent, facing(124, 40, 30, 66), "DOLPHIN CIRCUIT")
	return { Start = start, Finish = finish, Board = board }
end

function LobbyMap.build(map: Instance): Refs
	T.island(CENTER, RADIUS + 40, 34, height)
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = map

	model(folder)
	local pads = dock(folder)
	plaza(folder)
	hall(folder)
	shop(folder)
	local pedestals, dummies = shootingRange(folder)
	local circuit = race(folder)

	local spawns: { CFrame } = {}
	for row = 0, 1 do
		for _, x in { 0, -5, 5, -10, 10 } do -- los primeros en llegar, en el centro
			local spot = at(x, LAWN, 74 + row * 5)
			table.insert(spawns, CFrame.lookAt(spot, at(0, LAWN, -60)))
		end
	end
	return { Spawns = spawns, Pads = pads, Pedestals = pedestals, Dummies = dummies, Race = circuit }
end

return LobbyMap
