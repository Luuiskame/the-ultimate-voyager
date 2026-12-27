--!strict
-- Cómo se ve cada cosa que se recoge o se compra: monedas, munición, curaciones, barriles y lo que venden
-- las tiendas. Unas pocas piezas angulosas, con la textura y los colores apagados del mundo. Aquí solo hay
-- datos y un constructor, para que se vea igual en las casas (servidor), en el suelo (cliente) y en los
-- iconos (interfaz, Ui/ItemIcon).
--
-- El origen de cada modelo es el suelo que pisa. Lo que hay en la bolsa usa el mismo id que en ItemConfig, y
-- lo de las tiendas, el que diga Icon en ShopConfig.
export type Look = {
	Material: Enum.Material?,
	Shape: Enum.PartType?,
	Transparency: number?,
	Reflectance: number?,
}
type Add = (size: Vector3, at: CFrame, color: Color3, look: Look?) -> ()

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local M = Enum.Material
local UPRIGHT = turn(0, 0, math.pi / 2) -- los cilindros de Roblox nacen acostados
local EIGHTH = math.pi / 4

local WOOD, WOOD_DARK = rgb(116, 84, 62), rgb(72, 54, 46)
local IRON, ROPE = rgb(52, 55, 62), rgb(172, 146, 104)
local GOLD, GOLD_DARK = rgb(206, 160, 66), rgb(150, 110, 46)
local PAPER = rgb(208, 194, 160)

local COIN = { Material = M.Metal, Shape = Enum.PartType.Cylinder } :: Look
local METAL = { Material = M.Metal } :: Look
local GLASS = { Material = M.Glass, Transparency = 0.12, Reflectance = 0.06 } :: Look

local LootModels = {}

local draw: { [string]: (Add) -> () } = {}

-- Un saquito de arpillera con unas monedas al lado.
function draw.Coins(add)
	local sack = rgb(150, 122, 84)
	add(v3(1.9, 1.3, 1.7), at(0, 0.65, 0), sack, { Material = M.Fabric })
	add(v3(1.45, 1.5, 1.95), at(0, 0.72, 0) * turn(0, EIGHTH, 0), sack:Lerp(WOOD_DARK, 0.12), { Material = M.Fabric })
	add(v3(0.95, 0.3, 0.95), at(0, 1.6, 0), ROPE, { Material = M.Fabric })
	add(v3(1.25, 0.4, 1.25), at(0, 1.9, 0) * turn(0.12, 0.5, 0), sack, { Material = M.Fabric })
	for _, coin in { { 1.45, 0.12, 0.5 }, { 1.2, 0.12, -0.75 }, { -0.5, 0.12, 1.4 } } do
		add(v3(0.24, 1, 1), at(coin[1], coin[2], coin[3]) * UPRIGHT, GOLD, COIN)
	end
	add(v3(0.24, 1, 1), at(1.35, 0.48, 0.1) * turn(0, 0.6, 0.9), GOLD_DARK, COIN)
end

-- Caja de madera abierta con cartuchos.
function draw.Ammo(add)
	local olive = rgb(92, 96, 66)
	add(v3(2.8, 1.3, 1.8), at(0, 0.65, 0), olive, { Material = M.WoodPlanks })
	for _, side in { -1, 1 } do
		add(v3(0.3, 1.5, 2), at(side * 1.3, 0.75, 0), WOOD_DARK, { Material = M.Wood })
	end
	add(v3(2.4, 0.1, 1.4), at(0, 1.33, 0), IRON)
	for index = -1, 1 do
		add(v3(0.42, 0.5, 1.2), at(index * 0.68, 1.5, 0), GOLD, METAL)
		add(v3(0.42, 0.44, 0.34), at(index * 0.68, 1.48, -0.66), rgb(150, 84, 58), METAL)
	end
end

function draw.mango(add)
	local skin, blush = rgb(206, 138, 56), rgb(180, 92, 54)
	add(v3(1.3, 1.15, 1.75), at(0, 0.66, 0) * turn(0.1, 0, 0), skin, { Material = M.Leather })
	add(v3(1.08, 1.32, 1.5), at(0, 0.68, 0.08) * turn(0, 0, EIGHTH), skin:Lerp(blush, 0.45), { Material = M.Leather })
	add(v3(0.8, 0.8, 2), at(0, 0.62, -0.06) * turn(0.1, 0, EIGHTH), blush, { Material = M.Leather })
	add(v3(0.16, 0.5, 0.16), at(0, 1.4, 0.5) * turn(0.4, 0, 0), WOOD_DARK)
	add(v3(0.5, 0.08, 1), at(0.3, 1.52, 0.05) * turn(0.2, -0.8, 0.2), rgb(74, 112, 58), { Material = M.Fabric })
end

function draw.coco(add)
	local shell = rgb(104, 74, 52)
	add(v3(1.75, 1.15, 1.75), at(0, 0.6, 0), shell, { Material = M.Fabric })
	add(v3(1.75, 1.05, 1.75), at(0, 0.6, 0) * turn(0, EIGHTH, 0), shell:Lerp(WOOD_DARK, 0.25), { Material = M.Fabric })
	for index = 0, 1 do
		add(v3(1.42, 0.14, 1.42), at(0, 1.13 + index * 0.01, 0) * turn(0, index * EIGHTH, 0), rgb(226, 220, 204))
	end
	add(v3(0.16, 1.3, 0.16), at(0.3, 1.6, -0.1) * turn(0.12, 0, -0.3), rgb(166, 62, 58))
	add(v3(1.1, 0.1, 1.1), at(-0.3, 2.05, 0.1) * turn(0.2, 0.3, 0.25), rgb(70, 130, 132), { Material = M.Fabric })
	add(v3(0.08, 1.1, 0.08), at(-0.24, 1.6, 0.1) * turn(0.2, 0, 0.25), WOOD)
end

-- Frasco cuadrado y bajito.
function draw.pocionroja(add)
	local liquid = rgb(172, 36, 42)
	add(v3(1.4, 1.2, 1.4), at(0, 0.62, 0), liquid, GLASS)
	add(v3(1.1, 1.36, 1.1), at(0, 0.7, 0) * turn(0, EIGHTH, 0), liquid:Lerp(rgb(255, 120, 110), 0.18), GLASS)
	add(v3(0.56, 0.6, 0.56), at(0, 1.6, 0), liquid:Lerp(PAPER, 0.35), GLASS)
	add(v3(0.8, 0.16, 0.8), at(0, 1.78, 0), ROPE, { Material = M.Fabric })
	add(v3(0.46, 0.4, 0.46), at(0, 2.04, 0) * turn(0, 0.4, 0), WOOD, { Material = M.Wood })
	add(v3(0.8, 0.62, 0.06), at(0, 0.62, -0.72), PAPER, { Material = M.Fabric })
	add(v3(0.2, 0.46, 0.04), at(0, 0.62, -0.76), rgb(166, 40, 42))
	add(v3(0.46, 0.2, 0.05), at(0, 0.62, -0.76), rgb(166, 40, 42))
end

-- Botella alta de hombros caídos, con una hoja en la etiqueta.
function draw.pocionverde(add)
	local liquid = rgb(48, 128, 72)
	add(v3(1.05, 1.6, 1.05), at(0, 0.82, 0), liquid, GLASS)
	add(v3(0.9, 1.72, 0.9), at(0, 0.88, 0) * turn(0, EIGHTH, 0), liquid:Lerp(rgb(150, 220, 150), 0.16), GLASS)
	add(v3(0.44, 1, 0.44), at(0, 2.1, 0), liquid:Lerp(PAPER, 0.3), GLASS)
	add(v3(0.62, 0.18, 0.62), at(0, 2.5, 0), IRON, METAL)
	add(v3(0.36, 0.34, 0.36), at(0, 2.74, 0), WOOD, { Material = M.Wood })
	add(v3(1.12, 0.6, 1.12), at(0, 0.8, 0), PAPER, { Material = M.Fabric })
	add(v3(0.5, 0.32, 0.05), at(0, 0.8, -0.58) * turn(0, 0, 0.7), rgb(58, 116, 66))
end

-- Frasco ancho con herrajes dorados y una gema por tapón.
function draw.pociondorada(add)
	local liquid = rgb(214, 150, 40)
	add(v3(1.7, 1, 0.95), at(0, 0.72, 0), liquid, GLASS)
	add(v3(1.2, 1.2, 0.85), at(0, 0.74, 0) * turn(0, 0, EIGHTH), liquid:Lerp(rgb(255, 226, 140), 0.3), GLASS)
	add(v3(1.9, 0.2, 1.1), at(0, 0.12, 0), GOLD_DARK, METAL)
	for _, side in { -1, 1 } do
		add(v3(0.18, 1.1, 1.1), at(side * 0.86, 0.7, 0), GOLD, METAL)
	end
	add(v3(0.5, 0.55, 0.5), at(0, 1.75, 0), GOLD_DARK, METAL)
	add(v3(0.74, 0.16, 0.74), at(0, 1.92, 0), GOLD, METAL)
	add(v3(0.46, 0.46, 0.46), at(0, 2.24, 0) * turn(EIGHTH, 0, EIGHTH), rgb(190, 72, 60), GLASS)
end

-- Bidón de chapa oxidada con una llama pintada.
function draw.barril(add)
	local rust, band = rgb(140, 66, 50), rgb(88, 48, 40)
	add(v3(4, 3, 3), at(0, 2, 0) * UPRIGHT, rust, { Material = M.CorrodedMetal, Shape = Enum.PartType.Cylinder })
	for _, y in { 0.2, 1.4, 2.6, 3.8 } do
		add(
			v3(0.3, 3.24, 3.24),
			at(0, y, 0) * UPRIGHT,
			band,
			{ Material = M.CorrodedMetal, Shape = Enum.PartType.Cylinder }
		)
	end
	add(v3(0.7, 0.3, 0.7), at(0.7, 4.08, 0.2), GOLD_DARK, METAL)
	for _, side in { -1, 1 } do
		add(v3(1.5, 1, 0.12), at(0, 2, side * 1.5), rgb(196, 152, 64), METAL)
		add(v3(0.5, 0.5, 0.06), at(0, 1.92, side * 1.58) * turn(0, 0, EIGHTH), IRON)
		add(v3(0.26, 0.34, 0.06), at(0, 2.24, side * 1.58), IRON)
	end
end

-- Solo en las tiendas ---------------------------------------------------------------------------------

function draw.barriles(add)
	for _, spot in { { -1.7, 0.6 }, { 1.7, 0.6 }, { 0, -1.9 } } do
		draw.barril(function(size, offset, color, look)
			add(size, at(spot[1], 0, spot[2]) * offset, color, look)
		end)
	end
end

function draw.batido(add)
	local drink = rgb(212, 140, 56)
	add(v3(1.2, 1.9, 1.2), at(0, 1.05, 0), drink, GLASS)
	add(v3(1.05, 1.94, 1.05), at(0, 1.05, 0) * turn(0, EIGHTH, 0), drink:Lerp(PAPER, 0.25), GLASS)
	add(v3(1.36, 0.16, 1.36), at(0, 2.02, 0), PAPER)
	add(v3(1.3, 0.14, 1.3), at(0, 0.07, 0), WOOD_DARK, { Material = M.Wood })
	add(v3(0.16, 1.5, 0.16), at(0.2, 2.5, 0) * turn(0, 0, -0.25), rgb(166, 62, 58))
	add(v3(0.12, 0.8, 0.8), at(-0.55, 2.3, 0) * turn(0.4, 0, 0.3), rgb(206, 138, 56), { Material = M.Leather })
end

-- Un chaleco: peto, tirantes, cinturón y las placas que diga cada uno.
local function vest(add: Add, main: Color3, material: Enum.Material, plates: (Add) -> ())
	add(v3(2.2, 2.2, 0.8), at(0, 1.6, 0), main, { Material = material })
	for _, side in { -1, 1 } do
		add(v3(0.56, 0.7, 0.86), at(side * 0.68, 2.9, 0) * turn(0, 0, side * 0.16), main, { Material = material })
		add(v3(0.3, 1.5, 0.9), at(side * 1.18, 1.4, 0), WOOD_DARK, { Material = M.Leather })
	end
	add(v3(2.46, 0.34, 0.96), at(0, 0.7, 0), WOOD_DARK, { Material = M.Leather })
	add(v3(0.5, 0.44, 0.1), at(0, 0.7, -0.52), GOLD, METAL)
	plates(add)
end

function draw.chalecocorcho(add)
	local cork = rgb(172, 126, 84)
	vest(add, cork, M.Fabric, function(plate)
		for index = -1, 1 do
			plate(v3(0.52, 1.5, 0.2), at(index * 0.66, 1.75, -0.46), cork:Lerp(WOOD_DARK, 0.18), { Material = M.Slate })
		end
	end)
end

function draw.chalecocoral(add)
	local coral = rgb(182, 96, 84)
	vest(add, coral, M.Slate, function(plate)
		for index, spot in { { -0.5, 2.2 }, { 0.5, 2.2 }, { 0, 1.5 } } do
			local tone = coral:Lerp(PAPER, 0.12 * index)
			plate(v3(0.7, 0.7, 0.3), at(spot[1], spot[2], -0.42) * turn(0, 0, EIGHTH), tone, { Material = M.Slate })
		end
	end)
end

function draw.chalecoescamas(add)
	local scale = rgb(62, 108, 104)
	vest(add, scale, M.Metal, function(plate)
		for row = 0, 2 do
			for index = -1, 1 do
				plate(
					v3(0.62, 0.62, 0.14),
					at(index * 0.68, 2.3 - row * 0.52, -0.46 - row * 0.03) * turn(-0.2, 0, EIGHTH),
					scale:Lerp(GOLD, 0.1 * row + 0.05 * (index + 1)),
					METAL
				)
			end
		end
	end)
end

function draw.torreta(add)
	local body = rgb(70, 104, 112)
	add(v3(3, 0.6, 3), at(0, 0.3, 0), IRON, METAL)
	add(v3(1, 1.4, 1), at(0, 1.2, 0), rgb(122, 130, 138), METAL)
	add(v3(2.2, 1.6, 2.4), at(0, 2.5, 0.2), body, METAL)
	add(v3(2.4, 0.36, 2.6), at(0, 3.4, 0.2), rgb(142, 84, 56), METAL)
	for _, side in { -1, 1 } do
		add(v3(0.52, 0.52, 2.2), at(side * 0.56, 2.4, -1.9), IRON, METAL)
		add(v3(0.7, 0.7, 0.3), at(side * 0.56, 2.4, -3), rgb(142, 84, 56), METAL)
	end
end

function draw.puas(add)
	add(v3(4.4, 0.6, 1), at(0, 0.3, 0), WOOD, { Material = M.WoodPlanks })
	for index = -1, 1 do
		add(v3(0.8, 0.8, 0.8), at(index * 1.4, 0.8, 0) * turn(EIGHTH, 0, EIGHTH), IRON, METAL)
		add(v3(0.34, 1.6, 0.34), at(index * 1.4, 1.6, -0.1) * turn(-0.2, EIGHTH, 0), rgb(150, 158, 168), METAL)
		add(v3(0.16, 0.7, 0.16), at(index * 1.4, 2.6, -0.3) * turn(-0.2, EIGHTH, 0), rgb(196, 202, 210), METAL)
	end
end

function draw.mina(add)
	for index = 0, 1 do
		add(v3(2.2, 1.6, 1.6), at(0, 1.4, 0) * turn(0, index * math.pi / 2, 0), IRON, METAL)
	end
	add(v3(1.6, 2.2, 1.6), at(0, 1.4, 0), IRON, METAL)
	add(v3(2, 0.34, 2), at(0, 1.4, 0) * turn(0, EIGHTH, 0), rgb(196, 152, 64), METAL)
	for _, way in { v3(1, 0, 0), v3(-1, 0, 0), v3(0, 1, 0), v3(0, 0, -1), v3(0, 0, 1) } do
		add(v3(0.4, 0.4, 0.4), at(way * 1.3 + v3(0, 1.4, 0)) * turn(0.6, 0.6, 0), rgb(166, 50, 44), METAL)
	end
end

function draw.motor(add)
	add(v3(2.2, 1.7, 2.4), at(0, 1.2, 0.2), rgb(70, 104, 112), METAL)
	add(v3(2.4, 0.3, 2.6), at(0, 2.1, 0.2), IRON, METAL)
	for index = -1, 1 do
		add(v3(0.44, 0.9, 0.44), at(index * 0.66, 2.6, 0.5), rgb(142, 84, 56), METAL)
	end
	add(v3(1.2, 0.5, 0.5), at(0, 1.2, -1.4) * turn(0, math.pi / 2, 0), IRON, METAL)
	for index = 0, 2 do
		add(
			v3(0.5, 1.5, 0.14),
			at(0, 1.2, -2) * turn(0, 0, index * math.pi / 1.5) * at(0, 0.8, 0) * turn(0, 0.5, 0),
			GOLD,
			METAL
		)
	end
end

function draw.tanque(add)
	local rust = rgb(140, 66, 50)
	local lying = { Material = M.CorrodedMetal, Shape = Enum.PartType.Cylinder } :: Look
	add(v3(4.4, 2.4, 2.4), at(0, 1.9, 0), rust, lying)
	for _, x in { -1.5, 1.5 } do
		add(v3(0.34, 2.6, 2.6), at(x, 1.9, 0), IRON, { Material = M.Metal, Shape = Enum.PartType.Cylinder })
		add(v3(0.5, 0.9, 2.2), at(x, 0.45, 0), WOOD_DARK, { Material = M.Wood })
	end
	add(v3(0.7, 0.5, 0.7), at(0, 3.2, 0), GOLD, METAL)
	add(v3(1.3, 0.9, 0.1), at(0, 1.9, -1.2), rgb(196, 152, 64), METAL)
end

function LootModels.has(kind: string): boolean
	return draw[kind] ~= nil
end

-- Un modelo anclado, sin choques ni sombra, con el pivote en el suelo.
function LootModels.create(kind: string, frame: CFrame, scale: number?): Model
	local s = scale or 1
	local model = Instance.new("Model")
	model.Name = kind
	draw[kind](function(size, offset, color, look)
		local o: Look = look or {}
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Massless = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Material = o.Material or M.SmoothPlastic
		part.Transparency = o.Transparency or 0
		part.Reflectance = o.Reflectance or 0
		if o.Shape then
			part.Shape = o.Shape
		end
		part.Color = color
		part.Size = size * s
		part.CFrame = frame * (offset.Rotation + offset.Position * s)
		part.Parent = model
	end)
	model.WorldPivot = frame
	return model
end

return LootModels
