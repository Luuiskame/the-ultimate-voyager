--!strict
-- La gente de las islas: cada quien con su cara, su ropa y su oficio. Son caricaturas de puerto (docs/estilo.md): cabezones,
-- con manazas, mofletes y una nariz que no se repite. Ropa lisa y colores apagados, y nada de caras pegadas.
--
-- El servidor solo marca dónde está cada quien (World/Kit); aquí se dice cómo es, NpcView le da vida y los
-- diálogos enseñan su retrato. Para añadir a alguien basta con otra entrada en `people`.
--
-- Cada pieza va pegada a una parte del cuerpo y se mide desde ella: la cabeza desde su centro, los brazos desde el
-- hombro (colgando) y las manos desde la mano, siempre derechas aunque el brazo esté girado: así es fácil poner
-- algo en ellas. El origen es el suelo que pisan, y miran hacia -Z.
local Make = require(script.Parent.Make)

type Look = Make.Look
export type Limb = "Cuerpo" | "Cabeza" | "BrazoL" | "BrazoR" | "ManoL" | "ManoR" | "PiernaL" | "PiernaR"
export type Piece = { Part: BasePart, Limb: Limb, Offset: CFrame }
export type Rig = {
	Model: Model,
	Pieces: { Piece },
	Wide: number,
	Arms: { CFrame }, -- cómo tiene cada brazo en reposo
	Waves: boolean, -- saluda al verte
}
type Add = (limb: Limb, size: Vector3, at: CFrame, color: Color3, look: Look?) -> ()
-- La nariz es lo que hace a cada quien: de bola, larga (cae un poco), ganchuda, o respingona.
type Nose = "Bola" | "Bolita" | "Larga" | "Ganchuda" | "Respingona" | "Ancha"
-- Lo que tienen todos. `Arms` = giro de cada brazo desde el hombro (izquierdo, derecho).
type Base = {
	Skin: Color3,
	Top: Color3,
	Sleeve: Color3?, -- mangas, si no son del color de la camisa
	Legs: Color3,
	Boots: Color3,
	Hair: Color3?,
	Arms: { CFrame }?,
	Wide: number?, -- anchura del cuerpo
	Nose: Nose?,
	Mouth: "Sonrisa" | "Seria"?,
	Waves: boolean?,
}
type Person = { Base: Base, Dress: (Add) -> () }

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local M = Enum.Material
local EIGHTH = math.pi / 4

-- La ropa, lisa: de cerca, Fabric parece arpillera.
local CLOTH = { Material = M.SmoothPlastic } :: Look
local LEATHER = { Material = M.Leather } :: Look
local METAL = { Material = M.Metal } :: Look
local RUST = { Material = M.CorrodedMetal } :: Look
local WOODEN = { Material = M.Wood } :: Look
local GLASS = { Material = M.Glass, Transparency = 0.25, Reflectance = 0.1 } :: Look
local GLOW = { Material = M.Neon } :: Look
local ROUND = { Material = M.SmoothPlastic, Shape = Enum.PartType.Ball } :: Look

local LIGHT, TAN, BROWN, DARK = rgb(214, 172, 140), rgb(196, 148, 110), rgb(150, 104, 76), rgb(108, 74, 56)
local INK, IVORY = rgb(34, 32, 36), rgb(226, 222, 210)
local LEATHER_TONE, WOOD, IRON = rgb(104, 72, 50), rgb(116, 84, 62), rgb(70, 74, 82)
local BRASS = rgb(190, 146, 62)

-- Medidas del cuerpo, de abajo arriba
local HIP, SHOULDER, HEAD = 2, 3.8, 4.9 -- altura de la cadera, del hombro y del centro de la cabeza
local HAND = -1.64 -- del hombro a la mano
local BIG = 1.24 -- las cabezas se dibujan a tamaño normal y salen así de grandes, con su pelo y su sombrero

local NpcModels = {}

local people: { [string]: Person } = {}

-- Piezas de ropa que comparten varios ---------------------------------------------------------------------

local function eyes(add: Add, look: "Abiertos" | "Risueños"?)
	for _, side in { -1, 1 } do
		if look == "Risueños" then
			add("Cabeza", v3(0.26, 0.09, 0.06), at(side * 0.3, 0.1, -0.62) * turn(0, 0, side * 0.2), INK)
		else
			add("Cabeza", v3(0.18, 0.26, 0.06), at(side * 0.3, 0.08, -0.61), INK)
			add("Cabeza", v3(0.07, 0.08, 0.04), at(side * 0.3 + 0.03, 0.15, -0.64), IVORY)
		end
	end
end

local function brows(add: Add, color: Color3, tilt: number?)
	for _, side in { -1, 1 } do
		add("Cabeza", v3(0.34, 0.1, 0.08), at(side * 0.31, 0.33, -0.62) * turn(0, 0, side * (tilt or 0)), color)
	end
end

local function apron(add: Add, color: Color3, look: Look?)
	add("Cuerpo", v3(1.6, 1.5, 0.12), at(0, 3.1, -0.58), color, look or CLOTH)
	add("Cuerpo", v3(1.9, 1.5, 0.12), at(0, 1.65, -0.6), color, look or CLOTH)
	add("Cuerpo", v3(2.12, 0.24, 1.14), at(0, 2.42, 0), color:Lerp(INK, 0.35), look or CLOTH)
end

local function belt(add: Add, color: Color3?)
	add("Cuerpo", v3(2.1, 0.3, 1.12), at(0, 2.1, 0), color or LEATHER_TONE, LEATHER)
	add("Cuerpo", v3(0.42, 0.36, 0.1), at(0, 2.1, -0.58), BRASS, METAL)
end

-- Abrigo abierto: dos faldones por delante, uno por detrás y las solapas.
local function coat(add: Add, color: Color3, long: number)
	for _, side in { -1, 1 } do
		add("Cuerpo", v3(0.72, 2.06, 0.14), at(side * 0.72, 3, -0.56), color, CLOTH)
		add("Cuerpo", v3(0.72, long, 0.16), at(side * 0.72, 2 - long / 2, -0.55), color, CLOTH)
		add(
			"Cuerpo",
			v3(0.3, 0.9, 0.1),
			at(side * 0.42, 3.55, -0.64) * turn(0, 0, side * 0.24),
			color:Lerp(INK, 0.25),
			CLOTH
		)
	end
	add("Cuerpo", v3(2.1, long + 0.1, 0.16), at(0, 2 - long / 2, 0.55), color, CLOTH)
end

local function beard(add: Add, color: Color3, long: number)
	add("Cabeza", v3(1.34, 0.5, 0.36), at(0, -0.38, -0.52), color, CLOTH)
	add("Cabeza", v3(0.96, long, 0.32), at(0, -0.5 - long / 2, -0.5), color, CLOTH)
	add("Cabeza", v3(0.8, 0.16, 0.14), at(0, -0.17, -0.68), color:Lerp(IVORY, 0.12), CLOTH)
end

local function mustache(add: Add, color: Color3)
	for _, side in { -1, 1 } do
		add("Cabeza", v3(0.5, 0.2, 0.14), at(side * 0.23, -0.2, -0.66) * turn(0, 0, side * 0.3), color, CLOTH)
	end
end

-- Pelo recogido: casquete, patillas y lo que cuelgue por detrás.
local function hair(add: Add, color: Color3, back: number)
	add("Cabeza", v3(1.38, 0.4, 1.34), at(0, 0.54, 0.02), color, CLOTH)
	add("Cabeza", v3(1.38, back, 0.36), at(0, 0.7 - back / 2, 0.52), color, CLOTH)
	add("Cabeza", v3(1.36, 0.24, 0.2), at(0, 0.5, -0.56) * turn(0.1, 0, 0), color:Lerp(INK, 0.14), CLOTH)
	for _, side in { -1, 1 } do
		add("Cabeza", v3(0.14, 0.7, 0.9), at(side * 0.66, 0.26, 0.2), color, CLOTH)
	end
end

local function glasses(add: Add, color: Color3)
	for _, side in { -1, 1 } do
		add("Cabeza", v3(0.5, 0.46, 0.05), at(side * 0.31, 0.08, -0.67), color, METAL)
		add("Cabeza", v3(0.36, 0.32, 0.06), at(side * 0.31, 0.08, -0.68), rgb(168, 190, 196), GLASS)
		add("Cabeza", v3(0.13, 0.17, 0.04), at(side * 0.3, 0.07, -0.72), INK) -- el ojo, visto a través
		add("Cabeza", v3(0.06, 0.08, 0.7), at(side * 0.66, 0.12, -0.34), color, METAL)
	end
	add("Cabeza", v3(0.16, 0.08, 0.05), at(0, 0.12, -0.67), color, METAL)
end

-- Gafas de trabajo subidas a la frente.
local function goggles(add: Add, lens: Color3)
	add("Cabeza", v3(1.42, 0.2, 1.4), at(0, 0.5, 0), LEATHER_TONE, LEATHER)
	for _, side in { -1, 1 } do
		add("Cabeza", v3(0.52, 0.44, 0.24), at(side * 0.31, 0.52, -0.74), BRASS, METAL)
		add("Cabeza", v3(0.34, 0.28, 0.08), at(side * 0.31, 0.52, -0.87), lens, GLASS)
	end
end

-- Sombrero de ala, de paja o de fieltro.
local function brimmed(add: Add, color: Color3, band: Color3, wide: number)
	add("Cabeza", v3(wide, 0.14, wide * 0.94), at(0, 0.62, 0), color, CLOTH)
	add("Cabeza", v3(wide * 0.7, 0.12, wide * 1.06), at(0, 0.61, 0), color, CLOTH)
	add("Cabeza", v3(1.44, 0.2, 1.4), at(0, 0.76, 0), band, CLOTH)
	add("Cabeza", v3(1.34, 0.62, 1.3), at(0, 1, 0), color, CLOTH)
end

-- Gorra con visera.
local function cap(add: Add, color: Color3, badge: Color3?)
	add("Cabeza", v3(1.42, 0.5, 1.4), at(0, 0.68, 0.02), color, CLOTH)
	add("Cabeza", v3(1.2, 0.2, 1.1), at(0, 0.98, 0.04), color:Lerp(INK, 0.12), CLOTH)
	add("Cabeza", v3(1.3, 0.12, 0.66), at(0, 0.5, -0.9) * turn(-0.16, 0, 0), color:Lerp(INK, 0.35), CLOTH)
	if badge then
		add("Cabeza", v3(0.4, 0.34, 0.08), at(0, 0.74, -0.72), badge, METAL)
	end
end

-- Lobby ---------------------------------------------------------------------------------------------------

-- Lleva la tienda del puerto: delantal, mangas remangadas, moño y el lápiz en la oreja.
people.Tomasa = {
	Base = {
		Nose = "Bolita",
		Skin = TAN,
		Top = rgb(70, 118, 120),
		Sleeve = TAN,
		Legs = rgb(78, 66, 62),
		Boots = rgb(66, 48, 38),
		Arms = { turn(0.95, 0, 0.42), turn(0.95, 0, -0.42) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, rgb(66, 44, 36))
		hair(add, rgb(82, 54, 42), 1.1)
		add("Cabeza", v3(0.8, 0.7, 0.7), at(0, 0.92, 0.42) * turn(0.4, EIGHTH, 0), rgb(82, 54, 42), CLOTH)
		add("Cabeza", v3(0.1, 0.1, 0.8), at(0.72, 0.28, -0.2) * turn(0.2, 0, 0), BRASS, WOODEN)
		apron(add, rgb(196, 176, 136))
		for _, limb in { "BrazoL", "BrazoR" } do
			add(limb :: Limb, v3(1.06, 0.8, 1.06), at(0, -0.3, 0), rgb(70, 118, 120), CLOTH)
		end
		-- El libro de cuentas
		add("ManoR", v3(1.7, 0.16, 1.2), at(-0.77, 0.28, -0.1) * turn(0.5, 0, 0), rgb(112, 46, 50), LEATHER)
		add("ManoR", v3(1.56, 0.16, 1.08), at(-0.77, 0.36, -0.06) * turn(0.5, 0, 0), IVORY)
	end,
}

-- Isla Brisa ----------------------------------------------------------------------------------------------

people["Granny Tide"] = {
	Base = {
		Nose = "Ganchuda",
		Skin = BROWN,
		Top = rgb(74, 98, 128),
		Legs = rgb(66, 74, 98),
		Boots = rgb(58, 46, 42),
		Arms = { turn(0.5, 0, 0.3), turn(0.95, 0, -0.12) },
	},
	Dress = function(add: Add)
		eyes(add, "Risueños")
		brows(add, rgb(214, 212, 206), -0.12)
		hair(add, rgb(206, 204, 198), 1)
		add("Cabeza", v3(0.94, 0.8, 0.8), at(0, 0.98, 0.3) * turn(0, EIGHTH, 0.1), rgb(218, 216, 210), CLOTH)
		add("Cabeza", v3(0.12, 0.12, 1.5), at(0, 1, 0.3) * turn(0, 0.9, 0.2), BRASS, METAL)
		-- Falda larga y mantón cruzado
		add("Cuerpo", v3(2.24, 1.7, 1.4), at(0, 1.2, 0), rgb(66, 74, 98), CLOTH)
		add("Cuerpo", v3(2.36, 0.3, 1.5), at(0, 0.5, 0), rgb(124, 172, 176):Lerp(INK, 0.3), CLOTH)
		add("Cuerpo", v3(2.34, 0.9, 1.34), at(0, 3.62, 0), rgb(134, 70, 74), CLOTH)
		for _, side in { -1, 1 } do
			add(
				"Cuerpo",
				v3(0.6, 1.5, 0.14),
				at(side * 0.34, 3, -0.62) * turn(0, 0, side * -0.4),
				rgb(134, 70, 74),
				CLOTH
			)
		end
		add("Cuerpo", v3(0.44, 0.44, 0.14), at(0, 3.36, -0.72) * turn(0, 0, EIGHTH), BRASS, METAL)
		-- Bastón de madera de deriva
		add("ManoR", v3(0.26, 3.5, 0.26), at(0, -1.2, 0), WOOD, WOODEN)
		add("ManoR", v3(0.36, 0.34, 0.9), at(0, 0.6, 0.12) * turn(0.16, 0, 0), WOOD, WOODEN)
	end,
}

people["Keeper Lucio"] = {
	Base = {
		Nose = "Bola",
		Skin = LIGHT,
		Top = rgb(192, 148, 58),
		Legs = rgb(54, 62, 74),
		Boots = rgb(40, 40, 44),
		Wide = 1.12,
		Arms = { turn(0.15, 0, -0.06), turn(1.25, 0, -0.1) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, rgb(150, 142, 132), 0.1)
		beard(add, rgb(166, 158, 146), 0.7)
		-- Chubasquero, con su capucha caída, y gorro de lana
		coat(add, rgb(192, 148, 58), 1.2)
		add("Cuerpo", v3(1.9, 0.5, 0.7), at(0, 4, 0.5) * turn(0.3, 0, 0), rgb(168, 128, 50), CLOTH)
		for index = 0, 2 do
			add("Cuerpo", v3(0.18, 0.18, 0.1), at(0.2, 3.6 - index * 0.6, -0.66), BRASS, METAL)
		end
		add("Cabeza", v3(1.44, 0.4, 1.42), at(0, 0.5, 0), rgb(62, 78, 96), CLOTH)
		add("Cabeza", v3(1.3, 0.56, 1.28), at(0, 0.88, 0.04), rgb(76, 92, 112), CLOTH)
		-- El farol, siempre encendido
		add("ManoR", v3(0.1, 0.6, 0.1), at(0, -0.4, 0), IRON, METAL)
		add("ManoR", v3(0.8, 0.18, 0.8), at(0, -0.76, 0), IRON, METAL)
		add("ManoR", v3(0.5, 0.78, 0.5), at(0, -1.2, 0), rgb(164, 109, 48), GLOW)
		add("ManoR", v3(0.8, 0.18, 0.8), at(0, -1.66, 0), IRON, METAL)
		for _, side in { -1, 1 } do
			add("ManoR", v3(0.1, 0.8, 0.1), at(side * 0.32, -1.2, side * 0.32), IRON, METAL)
		end
	end,
}

people.Lola = {
	Base = {
		Nose = "Ancha",
		Skin = BROWN,
		Top = rgb(186, 112, 62),
		Sleeve = BROWN,
		Legs = rgb(196, 182, 150),
		Boots = rgb(96, 66, 46),
		Arms = { turn(0.7, 0, 0.3), turn(1.1, 0, -0.2) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, INK)
		hair(add, rgb(46, 34, 34), 1.9)
		add("Cabeza", v3(1.44, 0.28, 1.4), at(0, 0.6, 0), rgb(166, 62, 58), CLOTH)
		add("Cabeza", v3(0.6, 0.3, 0.2), at(0.3, 0.86, -0.6) * turn(0, 0, 0.5), rgb(166, 62, 58), CLOTH)
		add("Cuerpo", v3(2.2, 1.3, 1.24), at(0, 1.5, 0), rgb(196, 182, 150), CLOTH)
		apron(add, rgb(70, 118, 92))
		-- Vaso de jugo
		add("ManoR", v3(0.62, 0.86, 0.62), at(0, 0.34, -0.12), rgb(206, 138, 56), GLASS)
		add("ManoR", v3(0.1, 0.8, 0.1), at(0.12, 0.96, -0.12) * turn(0, 0, -0.2), rgb(166, 62, 58))
	end,
}

people.Beto = {
	Base = {
		Nose = "Bola",
		Skin = TAN,
		Top = IVORY,
		Sleeve = rgb(214, 208, 192),
		Legs = rgb(66, 84, 78),
		Boots = rgb(66, 84, 78),
		Wide = 1.14,
		Arms = { turn(0.3, 0, -0.14), turn(0.9, 0, -0.2) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, rgb(60, 44, 36))
		mustache(add, rgb(60, 44, 36))
		-- Camiseta a rayas y peto de goma de pescador
		for index = 0, 1 do
			add("Cuerpo", v3(2.1, 0.22, 1.08), at(0, 3.72 - index * 0.46, 0), rgb(62, 84, 116), CLOTH)
		end
		add("Cuerpo", v3(1.7, 1.2, 0.14), at(0, 2.76, -0.56), rgb(66, 84, 78), LEATHER)
		for _, side in { -1, 1 } do
			add("Cuerpo", v3(0.26, 1.4, 1.16), at(side * 0.66, 3.4, 0), rgb(54, 70, 66), LEATHER)
		end
		add("Cabeza", v3(1.42, 0.46, 1.4), at(0, 0.62, 0), rgb(62, 84, 116), CLOTH)
		add("Cabeza", v3(1.2, 0.2, 1.2), at(0, 0.94, 0), rgb(74, 98, 132), CLOTH)
		-- El pescado del día
		local scales, tail = rgb(120, 142, 156), rgb(96, 116, 132)
		add("ManoR", v3(0.14, 0.6, 0.8), at(0, 0.06, -0.1), tail, METAL)
		add("ManoR", v3(0.36, 1.4, 0.72), at(0, -0.9, -0.1), scales, METAL)
		add("ManoR", v3(0.3, 0.5, 0.5), at(0, -1.72, -0.1) * turn(EIGHTH, 0, 0), scales, METAL)
		add("ManoR", v3(0.4, 0.14, 0.14), at(0, -1.5, -0.2), INK)
	end,
}

people.Daisy = {
	Base = {
		Nose = "Respingona",
		Skin = LIGHT,
		Top = rgb(156, 98, 118),
		Sleeve = rgb(214, 204, 184),
		Legs = rgb(92, 104, 78),
		Boots = rgb(86, 62, 46),
		Arms = { turn(1.05, 0, 0.34), turn(1.05, 0, -0.34) },
	},
	Dress = function(add: Add)
		eyes(add, "Risueños")
		brows(add, rgb(132, 82, 50))
		hair(add, rgb(150, 92, 54), 1.5)
		brimmed(add, rgb(190, 164, 112), rgb(156, 98, 118), 2.7)
		add("Cuerpo", v3(2.2, 1.4, 1.3), at(0, 1.4, 0), rgb(156, 98, 118), CLOTH)
		apron(add, rgb(92, 116, 84))
		-- Ramo envuelto en papel
		add("ManoR", v3(0.9, 1.1, 0.9), at(-0.88, 0.1, -0.2) * turn(0, EIGHTH, 0), rgb(198, 182, 146), CLOTH)
		for index, tone in { rgb(182, 90, 96), rgb(206, 160, 66), rgb(150, 112, 164) } do
			local angle = index * math.pi * 2 / 3
			local spot = at(-0.88 + math.cos(angle) * 0.36, 0.9, -0.2 + math.sin(angle) * 0.36)
			add("ManoR", v3(0.5, 0.5, 0.5), spot * turn(angle, 0.6, 0.4), tone, CLOTH)
		end
	end,
}

-- Puerto Alegre -------------------------------------------------------------------------------------------

-- La armera: mandil de cuero, canana, guantes y un mechón chamuscado.
people["Lady Gunpowder"] = {
	Base = {
		Nose = "Ganchuda",
		Skin = TAN,
		Top = rgb(130, 58, 50),
		Legs = rgb(58, 54, 58),
		Boots = rgb(48, 38, 34),
		Wide = 1.1,
		Mouth = "Seria",
		Arms = { turn(0.55, 0, 0.5), turn(0.55, 0, -0.5) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, rgb(52, 48, 50), 0.22)
		hair(add, rgb(60, 54, 56), 1.3)
		add("Cabeza", v3(0.34, 0.44, 1.38), at(-0.4, 0.58, 0.02), rgb(186, 182, 176), CLOTH)
		add("Cabeza", v3(0.7, 0.9, 0.7), at(0, 0.62, 0.86) * turn(0.5, 0, 0), rgb(60, 54, 56), CLOTH)
		goggles(add, rgb(150, 92, 52))
		apron(add, LEATHER_TONE, LEATHER)
		-- Canana cruzada, con sus cartuchos
		add("Cuerpo", v3(0.44, 2.7, 0.14), at(0, 3.05, -0.7) * turn(0, 0, 0.72), rgb(70, 48, 36), LEATHER)
		for index = -2, 2 do
			add(
				"Cuerpo",
				v3(0.18, 0.4, 0.14),
				at(index * -0.34, 3.05 + index * 0.39, -0.8) * turn(0, 0, 0.72),
				BRASS,
				METAL
			)
		end
		for _, limb in { "BrazoL", "BrazoR" } do
			add(limb :: Limb, v3(1.1, 0.7, 1.1), at(0, -1.62, 0), rgb(82, 58, 42), LEATHER)
		end
	end,
}

-- El doctor: bata blanca, lentes, bigote y un mango en la mano, que lo cura todo.
people["Doc Mango"] = {
	Base = {
		Nose = "Larga",
		Skin = DARK,
		Top = rgb(110, 146, 128),
		Sleeve = IVORY,
		Legs = rgb(70, 78, 88),
		Boots = rgb(52, 44, 42),
		Arms = { turn(0.1, 0, -0.08), turn(1.2, 0, -0.25) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, rgb(196, 192, 186), -0.1)
		mustache(add, rgb(206, 202, 196))
		glasses(add, BRASS)
		add("Cabeza", v3(1.36, 0.5, 0.9), at(0, 0.3, 0.3), rgb(196, 192, 186), CLOTH)
		coat(add, IVORY, 1.5)
		-- Fonendo
		add("Cuerpo", v3(1.1, 0.14, 0.9), at(0, 4.02, -0.2), IRON, LEATHER)
		for _, side in { -1, 1 } do
			add("Cuerpo", v3(0.1, 1, 0.08), at(side * 0.34, 3.5, -0.72) * turn(0, 0, side * -0.12), IRON, LEATHER)
		end
		add("Cuerpo", v3(0.34, 0.34, 0.12), at(0.26, 2.96, -0.74) * turn(0, 0, EIGHTH), rgb(168, 174, 180), METAL)
		add("Cuerpo", v3(0.4, 0.14, 0.06), at(-0.72, 3.3, -0.66), rgb(166, 62, 58))
		add("Cuerpo", v3(0.14, 0.4, 0.06), at(-0.72, 3.3, -0.66), rgb(166, 62, 58))
		add("ManoR", v3(0.76, 0.7, 1), at(0, 0.5, -0.1) * turn(0.2, 0.4, 0), rgb(206, 138, 56), LEATHER)
		add("ManoR", v3(0.36, 0.06, 0.66), at(0.12, 0.94, 0.2) * turn(0.4, 0.9, 0), rgb(74, 112, 58), CLOTH)
	end,
}

-- Hace chalecos y lleva el suyo: un caparazón entero a la espalda.
people.Sheldon = {
	Base = {
		Nose = "Ancha",
		Skin = rgb(178, 134, 98),
		Top = rgb(74, 100, 134),
		Legs = rgb(84, 74, 58),
		Boots = rgb(60, 48, 40),
		Wide = 1.16,
		Arms = { turn(0.6, 0, 0.36), turn(1, 0, -0.3) },
	},
	Dress = function(add: Add)
		eyes(add, "Risueños")
		brows(add, rgb(120, 112, 100), -0.18)
		glasses(add, rgb(120, 84, 50))
		beard(add, rgb(176, 170, 156), 0.34)
		add("Cabeza", v3(1.36, 0.34, 0.7), at(0, 0.14, 0.4), rgb(176, 170, 156), CLOTH)
		-- Caparazón: borde, bóveda y placas
		local shell = rgb(88, 104, 72)
		add("Cuerpo", v3(2.7, 2.7, 0.5), at(0, 2.9, 0.78), rgb(150, 124, 84), { Material = M.Slate })
		add("Cuerpo", v3(2.3, 2.3, 0.6), at(0, 2.9, 1.16), shell, { Material = M.Slate })
		for _, spot in { { 0, 0.62 }, { -0.62, -0.3 }, { 0.62, -0.3 } } do
			add(
				"Cuerpo",
				v3(0.9, 0.9, 0.4),
				at(spot[1], 2.9 + spot[2], 1.42) * turn(0, 0, EIGHTH),
				shell:Lerp(rgb(186, 170, 116), 0.3),
				{ Material = M.Slate }
			)
		end
		for _, side in { -1, 1 } do
			add("Cuerpo", v3(0.4, 2.1, 1.24), at(side * 0.78, 3, 0), LEATHER_TONE, LEATHER)
		end
		belt(add)
		-- Martillo de remachar
		add("ManoR", v3(0.22, 2, 0.22), at(0, 0.6, -0.14) * turn(-0.2, 0, 0), WOOD, WOODEN)
		add("ManoR", v3(0.56, 0.56, 1.1), at(0, 1.5, -0.32) * turn(-0.2, 0, 0), IRON, METAL)
	end,
}

-- La jefa del astillero: casaca de capitana, y una llave inglesa al hombro.
people["Captain Sprocket"] = {
	Base = {
		Nose = "Respingona",
		Skin = LIGHT,
		Top = rgb(206, 196, 172),
		Sleeve = rgb(142, 104, 50),
		Legs = rgb(66, 58, 56),
		Boots = rgb(46, 36, 32),
		Mouth = "Seria",
		Arms = { turn(0.05, 0, -0.16), turn(1, 0, -0.1) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, rgb(138, 62, 40), 0.14)
		hair(add, rgb(150, 70, 44), 1.8)
		add("Cabeza", v3(0.5, 1.5, 0.5), at(0.62, -0.62, 0.36) * turn(0, 0, -0.12), rgb(150, 70, 44), CLOTH)
		coat(add, rgb(142, 104, 50), 1.6)
		belt(add)
		for _, side in { -1, 1 } do
			add("Cuerpo", v3(0.94, 0.18, 1.2), at(side * 1.18, 4.04, 0), rgb(110, 78, 40), CLOTH)
			add("Cuerpo", v3(0.2, 0.14, 1.24), at(side * 1.66, 4.04, 0), BRASS, METAL)
		end
		-- Gorra de capitana con una tuerca por insignia
		add("Cabeza", v3(1.62, 0.36, 1.5), at(0, 0.96, 0.04) * turn(0.1, 0, 0), IVORY, CLOTH)
		add("Cabeza", v3(1.44, 0.32, 1.4), at(0, 0.66, 0), rgb(48, 52, 64), CLOTH)
		add("Cabeza", v3(1.3, 0.1, 0.6), at(0, 0.5, -0.86) * turn(-0.2, 0, 0), INK, LEATHER)
		add("Cabeza", v3(0.4, 0.4, 0.1), at(0, 0.72, -0.72) * turn(0, 0, EIGHTH), BRASS, METAL)
		-- Llave inglesa al hombro
		local steel, tool = rgb(122, 130, 138), turn(0.62, 0, 0)
		add("ManoR", v3(0.36, 2.9, 0.24), tool * at(0, 0.9, 0), steel, METAL)
		add("ManoR", v3(1, 0.36, 0.32), tool * at(0, 2.4, 0), steel, METAL)
		for _, side in { -1, 1 } do
			add("ManoR", v3(0.3, 0.7, 0.32), tool * at(side * 0.34, 2.86, 0), steel, METAL)
		end
	end,
}

-- El de la gasolinera: mono de trabajo, gorra con visera, trapo al hombro y la manguera en la mano.
people["Pepe Pipette"] = {
	Base = {
		Nose = "Larga",
		Skin = TAN,
		Top = rgb(200, 190, 166),
		Legs = rgb(96, 82, 118),
		Boots = rgb(52, 44, 42),
		Arms = { turn(0.2, 0, -0.1), turn(1.1, 0, -0.1) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, rgb(70, 50, 38))
		add("Cabeza", v3(1.36, 0.5, 0.6), at(0, 0.24, 0.42), rgb(70, 50, 38), CLOTH)
		add("Cabeza", v3(0.9, 0.24, 0.08), at(0, -0.36, -0.6), rgb(158, 118, 88), CLOTH)
		cap(add, rgb(96, 82, 118), BRASS)
		add("Cuerpo", v3(1.7, 1.3, 0.14), at(0, 2.82, -0.56), rgb(96, 82, 118), CLOTH)
		add("Cuerpo", v3(0.7, 0.5, 0.1), at(0, 3, -0.66), rgb(78, 66, 98), CLOTH)
		for _, side in { -1, 1 } do
			add("Cuerpo", v3(0.28, 1.3, 1.14), at(side * 0.66, 3.42, 0), rgb(78, 66, 98), CLOTH)
			add("Cuerpo", v3(0.2, 0.2, 0.08), at(side * 0.66, 3.34, -0.64), BRASS, METAL)
		end
		add("Cuerpo", v3(0.7, 0.16, 1.5), at(-0.72, 4.1, 0) * turn(0, 0, 0.1), rgb(150, 62, 54), CLOTH)
		add("Cuerpo", v3(0.66, 0.9, 0.12), at(-0.72, 3.66, -0.72), rgb(150, 62, 54), CLOTH)
		-- Pistola del surtidor
		add("ManoR", v3(0.34, 0.56, 1.1), at(0, 0.12, -0.2), rgb(150, 62, 54), RUST)
		add("ManoR", v3(0.2, 0.2, 0.9), at(0, 0.06, -1.1) * turn(-0.3, 0, 0), rgb(122, 130, 138), METAL)
		add("ManoR", v3(0.22, 1.6, 0.22), at(0, -0.7, 0.42) * turn(0.2, 0, 0), INK, LEATHER)
	end,
}

people.Misty = {
	Base = {
		Nose = "Bolita",
		Skin = DARK,
		Top = rgb(182, 186, 184),
		Legs = rgb(74, 104, 112),
		Boots = rgb(96, 70, 52),
		Arms = { turn(0.05, 0, -0.1), turn(0.1, 0, 0.1) },
		Waves = true,
	},
	Dress = function(add: Add)
		eyes(add, "Risueños")
		brows(add, INK)
		-- Pelo afro, con pañuelo
		add("Cabeza", v3(1.8, 0.94, 1.5), at(0, 0.84, 0.24), rgb(56, 42, 40), CLOTH)
		add("Cabeza", v3(1.44, 0.94, 1.44), at(0, 1, 0.3) * turn(0, EIGHTH, 0), rgb(50, 38, 36), CLOTH)
		add("Cabeza", v3(1.7, 0.7, 0.9), at(0, 0.3, 0.42), rgb(50, 38, 36), CLOTH)
		add("Cabeza", v3(1.86, 0.26, 1.5), at(0, 0.52, 0.06), rgb(196, 152, 74), CLOTH)
		add("Cuerpo", v3(2.14, 0.5, 1.2), at(0, 3.84, 0), rgb(70, 118, 120), CLOTH)
		add("Cuerpo", v3(0.5, 1.2, 0.16), at(0.5, 3.2, -0.62) * turn(0, 0, 0.1), rgb(70, 118, 120), CLOTH)
		belt(add)
	end,
}

people.Chuy = {
	Base = {
		Nose = "Bola",
		Skin = TAN,
		Top = rgb(92, 112, 78),
		Sleeve = TAN,
		Legs = rgb(150, 132, 100),
		Boots = rgb(112, 80, 56),
		Arms = { turn(1.1, 0, 0.3), turn(1.1, 0, -0.3) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, INK)
		add("Cabeza", v3(1.36, 0.6, 0.7), at(0, 0.24, 0.38), rgb(48, 38, 36), CLOTH)
		brimmed(add, rgb(178, 150, 100), rgb(150, 62, 54), 3)
		add("Cuerpo", v3(0.9, 0.9, 0.1), at(-0.4, 2.9, -0.55), rgb(78, 96, 66), CLOTH)
		belt(add)
		-- Caña de pescar, a dos manos
		local rod = at(-0.45, 0, 0) * turn(0.45, 0, 0)
		add("ManoR", v3(0.18, 0.18, 3.4), rod * at(0, 0, -1), WOOD, WOODEN)
		add("ManoR", v3(0.1, 0.1, 3.6), rod * at(0, 0, -4.4), WOOD:Lerp(IVORY, 0.2), WOODEN)
		add("ManoR", v3(0.34, 0.5, 0.5), rod * at(0, -0.3, -0.5), IRON, METAL)
	end,
}

people.Pearl = {
	Base = {
		Nose = "Bolita",
		Skin = LIGHT,
		Top = rgb(104, 88, 132),
		Legs = rgb(120, 104, 140),
		Boots = rgb(66, 52, 58),
		Arms = { turn(0.7, 0, 0.6), turn(0.7, 0, -0.6) },
	},
	Dress = function(add: Add)
		eyes(add)
		brows(add, rgb(196, 164, 104))
		hair(add, rgb(202, 172, 112), 1.7)
		add("Cuerpo", v3(2.2, 1.6, 1.3), at(0, 1.3, 0), rgb(120, 104, 140), CLOTH)
		add("Cuerpo", v3(2.12, 0.3, 1.16), at(0, 2.2, 0), rgb(190, 146, 62), CLOTH)
		-- Collar de perlas
		for index = -2, 2 do
			add("Cuerpo", v3(0.22, 0.22, 0.16), at(index * 0.26, 3.6 + math.abs(index) * 0.13, -0.58), IVORY, METAL)
		end
		-- Cesta con conchas
		add("ManoL", v3(1.5, 0.76, 1.1), at(0.5, -0.32, -0.34), rgb(150, 120, 78), WOODEN)
		add("ManoL", v3(1.3, 0.1, 0.9), at(0.5, 0.08, -0.34), rgb(92, 72, 50), WOODEN)
		for index, tone in { rgb(206, 156, 140), IVORY, rgb(150, 168, 176) } do
			local spot = at(0.1 + index * 0.2, 0.2, -0.5 + index % 2 * 0.3)
			add("ManoL", v3(0.36, 0.26, 0.4), spot * turn(0.3, index, 0.2), tone, { Material = M.Slate })
		end
	end,
}

-- Narices: { tamaño, dónde, look }. La punta va un poco más colorada: es la brisa.
local NOSES: { [string]: { { Size: Vector3, At: CFrame, Look: Look?, Tip: boolean? } } } = {
	Bola = { { Size = v3(0.52, 0.52, 0.52), At = at(0, -0.08, -0.72), Look = ROUND, Tip = true } },
	Bolita = { { Size = v3(0.32, 0.32, 0.32), At = at(0, -0.06, -0.68), Look = ROUND, Tip = true } },
	Larga = {
		{ Size = v3(0.24, 0.3, 0.6), At = at(0, -0.06, -0.8) * turn(-0.3, 0, 0) },
		{ Size = v3(0.34, 0.34, 0.34), At = at(0, -0.15, -1.08), Look = ROUND, Tip = true },
	},
	Ganchuda = {
		{ Size = v3(0.24, 0.36, 0.4), At = at(0, 0.04, -0.72) * turn(0.36, 0, 0) },
		{ Size = v3(0.26, 0.4, 0.26), At = at(0, -0.16, -0.86) * turn(-0.24, 0, 0), Tip = true },
	},
	Respingona = { { Size = v3(0.22, 0.26, 0.46), At = at(0, -0.04, -0.76) * turn(0.42, 0, 0), Tip = true } },
	Ancha = { { Size = v3(0.52, 0.3, 0.32), At = at(0, -0.1, -0.68), Tip = true } },
}

-- Quien aún no tiene su propio aspecto.
local plain: Person = {
	Base = { Skin = TAN, Top = rgb(98, 112, 122), Legs = rgb(66, 66, 78), Boots = rgb(56, 46, 42) },
	Dress = function(add: Add)
		eyes(add)
		brows(add, INK)
		hair(add, rgb(70, 52, 44), 0.9)
		belt(add)
	end,
}

-- Dónde está cada parte del cuerpo de alguien de pie en `base`. `breath` = cuánto sube el pecho; `look` = giro de
-- la cabeza; `left` y `right` = lo que se mueve cada brazo desde su reposo.
function NpcModels.pose(
	rig: Rig,
	base: CFrame,
	breath: number,
	look: CFrame,
	left: CFrame,
	right: CFrame
): { [string]: CFrame }
	local reach = 1.02 * rig.Wide + 0.42
	local armL = base * at(-reach, SHOULDER + breath, 0) * rig.Arms[1] * left
	local armR = base * at(reach, SHOULDER + breath, 0) * rig.Arms[2] * right
	return {
		Cuerpo = base * at(0, breath, 0),
		Cabeza = base * at(0, HEAD + breath * 1.4, 0) * look,
		BrazoL = armL,
		BrazoR = armR,
		ManoL = base.Rotation + (armL * at(0, HAND, 0)).Position,
		ManoR = base.Rotation + (armR * at(0, HAND, 0)).Position,
		PiernaL = base * at(-0.5 * rig.Wide, HIP, 0),
		PiernaR = base * at(0.5 * rig.Wide, HIP, 0),
	}
end

function NpcModels.create(name: string): Rig
	local person = people[name] or plain
	local info = person.Base
	local wide = info.Wide or 1
	local model = Instance.new("Model")
	model.Name = name
	local rig: Rig = {
		Model = model,
		Pieces = {},
		Wide = wide,
		Arms = info.Arms or { turn(0.08, 0, -0.08), turn(0.08, 0, 0.08) },
		Waves = info.Waves == true,
	}
	local function add(limb: Limb, size: Vector3, offset: CFrame, color: Color3, look: Look?)
		-- La ropa ensancha con el cuerpo.
		local fitted, spot = size, offset
		if limb == "Cuerpo" then
			fitted = v3(size.X * wide, size.Y, size.Z * (1 + (wide - 1) / 2))
		elseif limb == "Cabeza" then
			fitted, spot = size * BIG, offset.Rotation + offset.Position * BIG
		end
		local part = Make.part(model, fitted, spot, color, look)
		table.insert(rig.Pieces, { Part = part, Limb = limb, Offset = spot })
	end
	local skin = info.Skin
	add("Cuerpo", v3(2, 2, 1), at(0, 3, 0), info.Top, CLOTH)
	add("Cuerpo", v3(0.7 / wide, 0.3, 0.7), at(0, 4.06, 0), skin:Lerp(INK, 0.12))
	add("Cabeza", v3(1.28, 1.26, 1.2), CFrame.identity, skin)
	local ruddy = skin:Lerp(rgb(176, 84, 72), 0.34)
	for _, piece in NOSES[info.Nose or "Bolita"] do
		add("Cabeza", piece.Size, piece.At, if piece.Tip then ruddy else skin:Lerp(ruddy, 0.4), piece.Look)
	end
	for _, side in { -1, 1 } do
		add("Cabeza", v3(0.28, 0.18, 0.05), at(side * 0.46, -0.16, -0.59), skin:Lerp(ruddy, 0.7))
	end
	local lip = skin:Lerp(rgb(96, 40, 38), 0.55)
	if info.Mouth == "Seria" then
		add("Cabeza", v3(0.4, 0.07, 0.05), at(0, -0.36, -0.61), lip)
	else
		add("Cabeza", v3(0.36, 0.08, 0.05), at(0, -0.38, -0.61), lip)
		for _, side in { -1, 1 } do
			add("Cabeza", v3(0.16, 0.08, 0.05), at(side * 0.23, -0.34, -0.61) * turn(0, 0, side * 0.6), lip)
		end
	end
	for _, side in { "L", "R" } do
		local arm, leg = ("Brazo" .. side) :: Limb, ("Pierna" .. side) :: Limb
		add(arm, v3(0.84, 1.62, 0.88), at(0, -0.62, 0), info.Sleeve or info.Top:Lerp(INK, 0.08), CLOTH)
		add(arm, v3(0.92, 0.6, 0.96), at(0, HAND, 0), skin)
		add(leg, v3(0.96 * wide, 1.5, 0.98), at(0, -0.72, 0), info.Legs, CLOTH)
		add(leg, v3(1.02 * wide, 0.66, 1.16), at(0, -1.67, -0.08), info.Boots, LEATHER)
	end
	person.Dress(add)
	return rig
end

return NpcModels
