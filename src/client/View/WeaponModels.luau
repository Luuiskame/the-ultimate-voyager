--!strict
-- Las armas hechas con piezas. Todas miran hacia -Z y el origen es la empuñadura.
--
-- Para usar un modelo de verdad: pon un Model en Assets/Armas con el Id del arma como nombre
-- (los de WeaponConfig: revolver, pistola, r15, espada...), con PrimaryPart en la empuñadura.
-- Attachments opcionales dentro del modelo: "Boca" (por donde dispara), "ManoIzquierda",
-- "Filo0" y "Filo1" (estela de las armas cuerpo a cuerpo). Las piezas "Brillo" laten despacito.
-- Casi todas usan ya el suyo: el hacha (assets/Armas/hacha.rbxmx) y las que salen de blender/taller. Las de aquí son
-- las de reserva, y la espada de fuego. Las skins son otro modelo del mismo arma, en Assets/Skins.
--
-- Huesos: un "Hueso_Nombre" (Attachment, en la empuñadura) dice alrededor de qué punto giran las piezas que llevan ese
-- nombre en su atributo "Hueso". Los mueve View/WeaponMotion.
local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local CYLINDER = { Shape = Enum.PartType.Cylinder } :: Make.Look
local ELLIPSOID = { Ellipsoid = true } :: Make.Look
local METAL = { Material = Enum.Material.Metal } :: Make.Look

local WOOD, WOOD_DARK = rgb(196, 130, 78), rgb(140, 88, 56)
local STEEL, DARK = rgb(188, 200, 214), rgb(62, 68, 92)
local GOLD, TEAL = rgb(255, 208, 74), rgb(44, 190, 190)
local WHITE, ORANGE = rgb(255, 252, 245), rgb(255, 150, 54)
local IRON, BLACK = rgb(74, 78, 90), rgb(40, 42, 50)

export type Weapon = {
	Model: Model,
	Handle: BasePart,
	Muzzle: Attachment,
	Left: Attachment?,
	Edge0: Attachment?,
	Edge1: Attachment?,
	Loaded: { BasePart }, -- piezas que solo se ven con munición (el arpón puesto)
	Glow: { BasePart }, -- grabados luminosos que laten
	Bones: { [string]: Bone },
}
-- Un trozo que se mueve por su cuenta: sus piezas y, respecto a la empuñadura, el punto alrededor del que giran.
export type Bone = { Pivot: CFrame, Pieces: { { Joint: Motor6D, Rest: CFrame } }, Way: Vector3 }

local WeaponModels = {}

-- Cilindro acostado a lo largo del cañón.
local function tube(
	parent: Instance,
	radius: number,
	length: number,
	at: Vector3,
	color: Color3,
	look: Make.Look?
): Part
	local o: Make.Look = if look then table.clone(look) else {}
	o.Shape = Enum.PartType.Cylinder
	return Make.part(
		parent,
		Vector3.new(length, radius * 2, radius * 2),
		CFrame.new(at) * CFrame.Angles(0, math.pi / 2, 0),
		color,
		o
	)
end

local function block(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, look: Make.Look?): Part
	return Make.part(parent, size, cframe, color, look)
end

local builders: { [string]: (Model, BasePart) -> () } = {}

function builders.revolver(model, handle)
	block(model, Vector3.new(0.5, 1.15, 0.6), CFrame.new(0, -0.42, 0.2) * CFrame.Angles(0.32, 0, 0), WOOD)
	block(model, Vector3.new(0.58, 0.3, 0.68), CFrame.new(0, -0.98, 0.42) * CFrame.Angles(0.32, 0, 0), GOLD)
	block(model, Vector3.new(0.5, 0.62, 1.35), CFrame.new(0, 0.3, -0.45), TEAL)
	tube(model, 0.5, 0.86, Vector3.new(0, 0.34, -0.55), GOLD, METAL)
	for index = 0, 5 do
		local angle = index / 6 * math.pi * 2
		tube(model, 0.1, 0.9, Vector3.new(math.cos(angle) * 0.32, 0.34 + math.sin(angle) * 0.32, -0.56), DARK)
	end
	tube(model, 0.26, 1.5, Vector3.new(0, 0.48, -1.7), STEEL, METAL)
	tube(model, 0.34, 0.24, Vector3.new(0, 0.48, -2.42), GOLD, METAL)
	block(model, Vector3.new(0.12, 0.24, 0.24), CFrame.new(0, 0.84, -2.35), ORANGE)
	block(model, Vector3.new(0.2, 0.5, 0.24), CFrame.new(0, 0.72, 0.28) * CFrame.Angles(0.5, 0, 0), DARK)
	Make.attachment(handle, CFrame.new(0, 0.48, -2.65), "Boca")
end

function builders.pistola(model, handle)
	block(model, Vector3.new(0.46, 1.2, 0.62), CFrame.new(0, -0.46, 0.22) * CFrame.Angles(0.28, 0, 0), WOOD_DARK)
	block(model, Vector3.new(0.5, 0.2, 0.7), CFrame.new(0, -1.06, 0.4) * CFrame.Angles(0.28, 0, 0), BLACK, METAL)
	block(model, Vector3.new(0.42, 0.34, 2), CFrame.new(0, 0.1, -0.68), BLACK, METAL)
	-- Corredera, con sus ranuras y un ribete de latón como el de Chispa
	block(model, Vector3.new(0.5, 0.46, 2.4), CFrame.new(0, 0.47, -0.72), STEEL, METAL)
	block(model, Vector3.new(0.53, 0.08, 2), CFrame.new(0, 0.29, -0.82), GOLD, METAL)
	for index = 0, 2 do
		block(model, Vector3.new(0.54, 0.34, 0.07), CFrame.new(0, 0.5, 0.06 + index * 0.13), BLACK, METAL)
	end
	block(model, Vector3.new(0.54, 0.2, 0.56), CFrame.new(0, 0.6, -0.72), BLACK, METAL)
	tube(model, 0.15, 0.3, Vector3.new(0, 0.44, -2.02), BLACK, METAL)
	-- Guardamonte, martillo y miras
	block(model, Vector3.new(0.14, 0.1, 0.66), CFrame.new(0, -0.32, -0.44), BLACK, METAL)
	block(model, Vector3.new(0.14, 0.36, 0.1), CFrame.new(0, -0.14, -0.76), BLACK, METAL)
	block(model, Vector3.new(0.16, 0.34, 0.16), CFrame.new(0, 0.62, 0.54) * CFrame.Angles(0.6, 0, 0), IRON, METAL)
	block(model, Vector3.new(0.1, 0.16, 0.18), CFrame.new(0, 0.76, -1.76), ORANGE)
	block(model, Vector3.new(0.34, 0.14, 0.14), CFrame.new(0, 0.76, 0.34), BLACK, METAL)
	Make.attachment(handle, CFrame.new(0, 0.44, -2.2), "Boca")
end

function builders.r15(model, handle)
	local sand = rgb(150, 136, 104)
	-- Culata
	tube(model, 0.17, 1.1, Vector3.new(0, 0.24, 1.15), BLACK, METAL)
	block(model, Vector3.new(0.36, 0.5, 1), CFrame.new(0, 0.16, 1.5), sand)
	block(model, Vector3.new(0.34, 0.5, 0.7), CFrame.new(0, -0.2, 1.68) * CFrame.Angles(-0.4, 0, 0), sand)
	block(model, Vector3.new(0.4, 1.02, 0.16), CFrame.new(0, 0, 2.06), BLACK)
	-- Cuerpo, empuñadura y cargador
	block(model, Vector3.new(0.48, 0.68, 1.9), CFrame.new(0, 0.2, -0.22), IRON, METAL)
	block(model, Vector3.new(0.52, 0.26, 0.7), CFrame.new(0, 0.3, -0.3), BLACK, METAL)
	block(model, Vector3.new(0.4, 1, 0.46), CFrame.new(0, -0.5, 0.26) * CFrame.Angles(0.35, 0, 0), sand)
	block(model, Vector3.new(0.14, 0.1, 0.6), CFrame.new(0, -0.32, -0.2), BLACK, METAL)
	block(model, Vector3.new(0.34, 0.7, 0.62), CFrame.new(0, -0.42, -0.78) * CFrame.Angles(-0.08, 0, 0), BLACK, METAL)
	block(model, Vector3.new(0.34, 0.6, 0.6), CFrame.new(0, -0.96, -0.9) * CFrame.Angles(-0.26, 0, 0), BLACK, METAL)
	-- Guardamanos con ranuras, cañón y freno
	block(model, Vector3.new(0.54, 0.58, 1.9), CFrame.new(0, 0.24, -2.1), sand)
	for index = 0, 2 do
		block(model, Vector3.new(0.58, 0.14, 0.36), CFrame.new(0, 0.26, -1.55 - index * 0.54), BLACK)
	end
	tube(model, 0.11, 1.3, Vector3.new(0, 0.28, -3.6), IRON, METAL)
	tube(model, 0.18, 0.44, Vector3.new(0, 0.28, -4.3), BLACK, METAL)
	-- Riel, visor y punto de mira
	block(model, Vector3.new(0.22, 0.12, 2.9), CFrame.new(0, 0.58, -1.2), BLACK, METAL)
	block(model, Vector3.new(0.38, 0.44, 0.72), CFrame.new(0, 0.86, -0.34), IRON, METAL)
	block(model, Vector3.new(0.28, 0.3, 0.74), CFrame.new(0, 0.9, -0.34), TEAL, { Material = Enum.Material.Glass })
	block(model, Vector3.new(0.1, 0.42, 0.16), CFrame.new(0, 0.76, -2.9), BLACK, METAL)
	Make.attachment(handle, CFrame.new(0, 0.28, -4.6), "Boca")
	Make.attachment(handle, CFrame.new(0, -0.06, -1.7), "ManoIzquierda")
end

function builders.ak47(model, handle)
	-- Culata de madera
	block(model, Vector3.new(0.38, 0.62, 1.5), CFrame.new(0, -0.1, 1.42) * CFrame.Angles(0.16, 0, 0), WOOD)
	block(model, Vector3.new(0.4, 0.86, 0.34), CFrame.new(0, -0.3, 2.06) * CFrame.Angles(0.16, 0, 0), WOOD_DARK)
	-- Cuerpo con su tapa y la palanca
	block(model, Vector3.new(0.48, 0.6, 2.1), CFrame.new(0, 0.18, -0.2), IRON, METAL)
	block(model, Vector3.new(0.42, 0.24, 1.8), CFrame.new(0, 0.55, -0.1), STEEL, METAL)
	block(model, Vector3.new(0.34, 0.12, 0.16), CFrame.new(0.34, 0.42, -0.4), BLACK, METAL)
	block(model, Vector3.new(0.52, 0.12, 0.9), CFrame.new(0, 0.3, -0.05), BLACK, METAL)
	block(model, Vector3.new(0.38, 0.98, 0.44), CFrame.new(0, -0.52, 0.34) * CFrame.Angles(0.38, 0, 0), WOOD)
	block(model, Vector3.new(0.14, 0.1, 0.6), CFrame.new(0, -0.34, -0.14), BLACK, METAL)
	-- Cargador curvo: tres tramos que se van doblando hacia delante
	local at = CFrame.new(0, -0.08, -0.82) * CFrame.Angles(-0.1, 0, 0)
	for index = 1, 3 do
		block(model, Vector3.new(0.34, 0.6, 0.62 - index * 0.03), at * CFrame.new(0, -0.27, 0), BLACK, METAL)
		at *= CFrame.new(0, -0.48, 0) * CFrame.Angles(-0.26, 0, 0)
	end
	-- Guardamanos, cañón y tubo de gases
	block(model, Vector3.new(0.52, 0.42, 1.4), CFrame.new(0, 0.1, -1.95), WOOD)
	block(model, Vector3.new(0.42, 0.28, 1.2), CFrame.new(0, 0.5, -1.9), WOOD)
	block(model, Vector3.new(0.56, 0.74, 0.12), CFrame.new(0, 0.28, -2.7), BLACK, METAL)
	tube(model, 0.11, 1.7, Vector3.new(0, 0.2, -3.5), IRON, METAL)
	tube(model, 0.09, 0.8, Vector3.new(0, 0.5, -3.1), IRON, METAL)
	block(model, Vector3.new(0.14, 0.62, 0.18), CFrame.new(0, 0.46, -3.86), BLACK, METAL)
	tube(model, 0.17, 0.34, Vector3.new(0, 0.2, -4.4), BLACK, METAL)
	block(model, Vector3.new(0.28, 0.16, 0.3), CFrame.new(0, 0.74, -1.05), BLACK, METAL)
	Make.attachment(handle, CFrame.new(0, 0.2, -4.65), "Boca")
	Make.attachment(handle, CFrame.new(0, -0.12, -1.75), "ManoIzquierda")
end

function builders.rifle(model, handle)
	-- Culata de una pieza hasta debajo del cañón
	block(model, Vector3.new(0.4, 0.74, 1.6), CFrame.new(0, -0.2, 1.4) * CFrame.Angles(0.16, 0, 0), WOOD)
	block(model, Vector3.new(0.42, 0.98, 0.2), CFrame.new(0, -0.36, 2.16) * CFrame.Angles(0.16, 0, 0), BLACK)
	block(model, Vector3.new(0.38, 0.84, 0.5), CFrame.new(0, -0.36, 0.4) * CFrame.Angles(0.62, 0, 0), WOOD)
	block(model, Vector3.new(0.48, 0.44, 3.3), CFrame.new(0, 0, -1.2), WOOD)
	block(model, Vector3.new(0.44, 0.34, 0.5), CFrame.new(0, 0.02, -3), WOOD_DARK)
	block(model, Vector3.new(0.14, 0.1, 0.62), CFrame.new(0, -0.34, -0.3), BLACK, METAL)
	-- Acero: cajón, cañón largo y cerrojo
	tube(model, 0.23, 1.8, Vector3.new(0, 0.34, -0.3), STEEL, METAL)
	tube(model, 0.15, 3.7, Vector3.new(0, 0.34, -3), IRON, METAL)
	tube(model, 0.2, 0.3, Vector3.new(0, 0.34, -4.9), BLACK, METAL)
	block(model, Vector3.new(0.54, 0.6, 0.14), CFrame.new(0, 0.12, -2.3), GOLD, METAL)
	block(model, Vector3.new(0.52, 0.12, 0.12), CFrame.new(0.42, 0.28, 0.3) * CFrame.Angles(0, 0, -0.35), STEEL, METAL)
	block(model, Vector3.one * 0.26, CFrame.new(0.68, 0.18, 0.3) * CFrame.Angles(0.5, 0.5, 0), BLACK, METAL)
	-- Mira telescópica
	for _, z in { 0.05, -0.95 } do
		block(model, Vector3.new(0.18, 0.34, 0.2), CFrame.new(0, 0.66, z), BLACK, METAL)
	end
	tube(model, 0.2, 1.9, Vector3.new(0, 0.94, -0.45), BLACK, METAL)
	tube(model, 0.28, 0.42, Vector3.new(0, 0.94, 0.55), BLACK, METAL)
	tube(model, 0.3, 0.5, Vector3.new(0, 0.94, -1.5), BLACK, METAL)
	tube(model, 0.24, 0.06, Vector3.new(0, 0.94, -1.76), TEAL, { Material = Enum.Material.Glass })
	tube(model, 0.1, 0.24, Vector3.new(0, 1.18, -0.45), GOLD, METAL)
	Make.attachment(handle, CFrame.new(0, 0.34, -5.1), "Boca")
	Make.attachment(handle, CFrame.new(0, -0.2, -1.75), "ManoIzquierda")
end

function builders.trabuco(model, handle)
	block(model, Vector3.new(0.6, 0.95, 1.9), CFrame.new(0, -0.3, 1) * CFrame.Angles(0.18, 0, 0), WOOD)
	block(model, Vector3.new(0.66, 1.1, 0.3), CFrame.new(0, -0.48, 1.95) * CFrame.Angles(0.18, 0, 0), GOLD)
	block(model, Vector3.new(0.95, 0.8, 1.4), CFrame.new(0, 0.18, -0.4), rgb(255, 104, 84))
	for _, side in { -1, 1 } do
		tube(model, 0.33, 2.9, Vector3.new(side * 0.33, 0.3, -2.4), STEEL, METAL)
		tube(model, 0.44, 0.4, Vector3.new(side * 0.36, 0.3, -3.65), GOLD, METAL)
		tube(model, 0.56, 0.45, Vector3.new(side * 0.42, 0.3, -4), GOLD, METAL)
		tube(model, 0.42, 0.1, Vector3.new(side * 0.42, 0.3, -4.24), DARK)
		block(model, Vector3.new(0.16, 0.42, 0.2), CFrame.new(side * 0.3, 0.74, 0.14) * CFrame.Angles(0.5, 0, 0), DARK)
	end
	block(model, Vector3.new(1, 0.5, 1.3), CFrame.new(0, -0.08, -2), WOOD_DARK)
	Make.attachment(handle, CFrame.new(0, 0.3, -4.4), "Boca")
	Make.attachment(handle, CFrame.new(0, -0.3, -2), "ManoIzquierda")
end

function builders.metralleta(model, handle)
	Make.part(model, Vector3.new(1.05, 1.1, 2.7), CFrame.new(0, 0.28, -0.8), WHITE, ELLIPSOID)
	block(model, Vector3.new(0.44, 1.1, 0.5), CFrame.new(0, -0.5, 0.15) * CFrame.Angles(0.25, 0, 0), DARK)
	-- Tambor
	Make.part(model, Vector3.new(0.7, 1.35, 1.35), CFrame.new(0, -0.55, -1.05), GOLD, CYLINDER)
	Make.part(model, Vector3.new(0.78, 0.5, 0.5), CFrame.new(0, -0.55, -1.05), ORANGE, CYLINDER)
	-- Cabeza de gaviota
	Make.part(model, Vector3.new(0.95, 0.95, 1.05), CFrame.new(0, 0.62, -1.95), WHITE, ELLIPSOID)
	for _, side in { -1, 1 } do
		Make.part(
			model,
			Vector3.one * 0.24,
			CFrame.new(side * 0.38, 0.78, -2.2),
			rgb(35, 35, 55),
			{ Shape = Enum.PartType.Ball }
		)
		block(
			model,
			Vector3.new(0.14, 0.62, 1.5),
			CFrame.new(side * 0.56, 0.36, -0.5) * CFrame.Angles(0.2, side * 0.18, side * 0.25),
			rgb(196, 208, 222)
		)
		block(
			model,
			Vector3.new(0.12, 0.4, 0.8),
			CFrame.new(side * 0.72, 0.18, 0.45) * CFrame.Angles(0.2, side * 0.25, side * 0.25),
			rgb(120, 134, 156)
		)
	end
	tube(model, 0.27, 0.8, Vector3.new(0, 0.55, -2.65), ORANGE)
	tube(model, 0.18, 0.7, Vector3.new(0, 0.55, -3.2), DARK, METAL)
	block(model, Vector3.new(0.7, 0.14, 0.7), CFrame.new(0, 0.42, 0.75) * CFrame.Angles(-0.3, 0, 0), rgb(196, 208, 222))
	Make.attachment(handle, CFrame.new(0, 0.55, -3.65), "Boca")
	Make.attachment(handle, CFrame.new(0, -0.35, -1.9), "ManoIzquierda")
end

function builders.arponera(model, handle)
	local blue = rgb(74, 140, 235)
	Make.part(model, Vector3.new(1.3, 1.25, 2.9), CFrame.new(0, 0.3, -0.7), blue, ELLIPSOID)
	Make.part(model, Vector3.new(1.1, 0.8, 2.4), CFrame.new(0, 0.02, -0.85), rgb(220, 238, 255), ELLIPSOID)
	block(model, Vector3.new(0.46, 1.1, 0.5), CFrame.new(0, -0.55, 0.2) * CFrame.Angles(0.25, 0, 0), WOOD_DARK)
	for _, side in { -1, 1 } do
		-- Aletas y cola de ballena
		block(
			model,
			Vector3.new(0.95, 0.16, 0.6),
			CFrame.new(side * 0.45, 0.62, 0.95) * CFrame.Angles(0.5, side * -0.5, side * 0.3),
			blue
		)
		block(
			model,
			Vector3.new(0.7, 0.14, 0.5),
			CFrame.new(side * 0.72, 0.02, -0.9) * CFrame.Angles(0, side * 0.4, side * -0.5),
			blue
		)
		Make.part(
			model,
			Vector3.one * 0.22,
			CFrame.new(side * 0.54, 0.46, -1.65),
			rgb(30, 34, 60),
			{ Shape = Enum.PartType.Ball }
		)
	end
	tube(model, 0.36, 0.7, Vector3.new(0, 0.36, -2.2), GOLD, METAL)
	-- El arpón
	local red = rgb(255, 92, 92)
	for _, part in
		{
			tube(model, 0.11, 2.2, Vector3.new(0, 0.36, -3.1), WOOD),
			block(
				model,
				Vector3.new(0.14, 0.75, 0.8),
				CFrame.new(0, 0.36, -4.4) * CFrame.Angles(math.pi / 4, 0, 0),
				red
			),
			block(
				model,
				Vector3.new(0.75, 0.14, 0.8),
				CFrame.new(0, 0.36, -4.4) * CFrame.Angles(0, math.pi / 4, 0),
				red
			),
			tube(model, 0.2, 0.3, Vector3.new(0, 0.36, -3.85), GOLD),
		}
	do
		part.Name = "Arpon"
	end
	Make.attachment(handle, CFrame.new(0, 0.36, -3), "Boca")
	Make.attachment(handle, CFrame.new(0, -0.3, -1.7), "ManoIzquierda")
end

function builders.sable(model, handle)
	tube(model, 0.19, 1.15, Vector3.new(0, 0, 0.12), rgb(88, 62, 150))
	Make.part(model, Vector3.one * 0.5, CFrame.new(0, 0, 0.78), GOLD, { Shape = Enum.PartType.Ball })
	block(model, Vector3.new(0.4, 1.35, 0.3), CFrame.new(0, 0, -0.52), GOLD, METAL)
	block(model, Vector3.new(0.22, 0.18, 1.2), CFrame.new(0, -0.62, 0.1), GOLD, METAL)
	local steel = rgb(214, 240, 255)
	local at = CFrame.new(0, 0, -0.65)
	for index, data in { { 1.7, 0.66, 0 }, { 1.5, 0.64, 0.12 }, { 1.4, 0.56, 0.16 }, { 1.1, 0.42, 0.18 } } do
		local length, height, bend = data[1], data[2], data[3]
		at *= CFrame.Angles(bend, 0, 0)
		block(model, Vector3.new(0.13, height, length + 0.12), at * CFrame.new(0, 0, -length / 2), steel, METAL)
		block(
			model,
			Vector3.new(0.08, 0.1, length + 0.1),
			at * CFrame.new(0, -height / 2, -length / 2),
			rgb(130, 255, 246),
			{ Material = Enum.Material.Neon }
		)
		at *= CFrame.new(0, 0, -length)
		if index == 1 then
			Make.attachment(handle, at * CFrame.new(0, 0, 0.6), "Filo0")
		end
	end
	block(model, Vector3.new(0.12, 0.3, 0.7), at * CFrame.new(0, 0.06, -0.2) * CFrame.Angles(0.4, 0, 0), steel, METAL)
	Make.attachment(handle, at * CFrame.new(0, 0, -0.5), "Filo1")
	Make.attachment(handle, CFrame.new(0, 0, -3), "Boca")
end

function builders.ancla(model, handle)
	local navy = rgb(70, 92, 150)
	tube(model, 0.27, 6, Vector3.new(0, 0, -2.4), navy, METAL)
	for index = 0, 7 do
		local cf = CFrame.new(0, 0, 0.95) * CFrame.Angles(index / 8 * math.pi * 2, 0, 0)
		block(model, Vector3.new(0.24, 0.24, 0.46), cf * CFrame.new(0, 0.5, 0), GOLD, METAL)
	end
	block(model, Vector3.new(3, 0.42, 0.42), CFrame.new(0, 0, -1.5), WOOD)
	for _, side in { -1, 1 } do
		Make.part(model, Vector3.one * 0.62, CFrame.new(side * 1.55, 0, -1.5), GOLD, { Shape = Enum.PartType.Ball })
		block(
			model,
			Vector3.new(1.7, 0.66, 0.72),
			CFrame.new(side * 0.75, 0, -5.3) * CFrame.Angles(0, side * -0.32, 0),
			navy,
			METAL
		)
		block(
			model,
			Vector3.new(1.5, 0.6, 0.66),
			CFrame.new(side * 1.95, 0, -4.55) * CFrame.Angles(0, side * -0.95, 0),
			navy,
			METAL
		)
		Make.part(
			model,
			Vector3.new(0.7, 1.5, 1.5),
			CFrame.new(side * 2.5, 0, -3.6) * CFrame.Angles(0, side * 0.2, 0) * CFrame.Angles(math.pi / 4, 0, 0),
			rgb(255, 104, 84),
			nil
		)
	end
	Make.part(model, Vector3.new(1.1, 1, 1.1), CFrame.new(0, 0, -5.5), navy, ELLIPSOID)
	for _, z in { -0.45, -0.1, 0.25 } do
		tube(model, 0.34, 0.2, Vector3.new(0, 0, z), rgb(240, 220, 170))
	end
	local face = CFrame.new(0, 0.5, -5.6)
	for _, side in { -1, 1 } do
		Make.part(
			model,
			Vector3.one * 0.2,
			face * CFrame.new(side * 0.24, 0.02, 0),
			rgb(255, 255, 255),
			{ Shape = Enum.PartType.Ball }
		)
	end
	Make.attachment(handle, CFrame.new(0, 0, -2.6), "Filo0")
	Make.attachment(handle, CFrame.new(0, 0, -6), "Filo1")
	Make.attachment(handle, CFrame.new(0, 0, -5), "Boca")
	Make.attachment(handle, CFrame.new(0, 0, -0.9), "ManoIzquierda")
end

function builders.hacha(model, handle)
	local steel, edge = rgb(146, 158, 176), rgb(228, 236, 245)
	tube(model, 0.14, 4.3, Vector3.new(0, 0, -1.35), rgb(70, 50, 44))
	tube(model, 0.18, 1.5, Vector3.new(0, 0, -0.1), rgb(108, 70, 52))
	tube(model, 0.21, 0.18, Vector3.new(0, 0, 0.9), steel, METAL)
	tube(model, 0.28, 0.95, Vector3.new(0, 0, -2.85), rgb(84, 94, 114), METAL)
	block(model, Vector3.new(0.3, 1.5, 0.8), CFrame.new(0, -0.8, -2.8), steel, METAL)
	block(model, Vector3.new(0.2, 1, 1.7), CFrame.new(0, -1.25, -2.45) * CFrame.Angles(0.08, 0, 0), steel, METAL)
	block(model, Vector3.new(0.08, 0.3, 2.3), CFrame.new(0, -1.8, -2.4) * CFrame.Angles(0.08, 0, 0), edge, METAL)
	local glow = block(model, Vector3.new(0.32, 0.06, 0.9), CFrame.new(0, -1.05, -2.7), rgb(64, 176, 255), {
		Material = Enum.Material.Neon,
	})
	glow.Name = "Brillo"
	Make.attachment(handle, CFrame.new(0, -0.9, -1.7), "Filo0")
	Make.attachment(handle, CFrame.new(0, -1.4, -3.6), "Filo1")
	Make.attachment(handle, CFrame.new(0, 0, -3), "Boca")
end

-- Acero violeta con el rayo por dentro: hoja recta de dos filos, con púas en el lomo y cristales en la guarda.
function builders.espada(model, handle)
	local steel, spine = rgb(112, 74, 190), rgb(66, 44, 116)
	local edge, crystal = rgb(196, 168, 250), rgb(150, 70, 250)
	local GLASS = { Material = Enum.Material.Glass, Transparency = 0.1 } :: Make.Look
	local NEON = { Material = Enum.Material.Neon } :: Make.Look
	local EIGHTH = CFrame.Angles(math.pi / 4, 0, 0)
	-- Empuñadura de cuero con vueltas, y el pomo
	block(
		model,
		Vector3.new(0.34, 0.36, 1.5),
		CFrame.new(0, 0, 0.18),
		rgb(52, 38, 74),
		{ Material = Enum.Material.Leather }
	)
	for index = 0, 3 do
		block(
			model,
			Vector3.new(0.4, 0.42, 0.14),
			CFrame.new(0, 0, -0.3 + index * 0.34) * CFrame.Angles(0.35, 0, 0),
			spine
		)
	end
	block(model, Vector3.new(0.46, 0.46, 0.24), CFrame.new(0, 0, 0.98), GOLD, METAL)
	block(model, Vector3.new(0.34, 0.4, 0.4), CFrame.new(0, 0, 1.22) * EIGHTH, crystal, GLASS)
	-- Guarda: dos alas que abrazan la hoja, con un cristal en medio
	block(model, Vector3.new(0.5, 0.74, 0.44), CFrame.new(0, 0, -0.68), GOLD, METAL)
	block(model, Vector3.new(0.56, 0.34, 0.34), CFrame.new(0, 0, -0.68) * EIGHTH, crystal, GLASS)
	for _, side in { -1, 1 } do
		local wing = CFrame.new(0, side * 0.34, -0.7) * CFrame.Angles(side * 0.45, 0, 0)
		block(model, Vector3.new(0.32, 0.86, 0.34), wing * CFrame.new(0, side * 0.4, 0), spine, METAL)
		block(model, Vector3.new(0.26, 0.36, 0.36), wing * CFrame.new(0, side * 0.84, 0) * EIGHTH, GOLD, METAL)
	end
	-- Hoja en tres tramos que se afinan, con los filos más claros
	for _, piece in { { -1.75, 1.7, 0.84, 0.2 }, { -3.35, 1.7, 0.7, 0.17 }, { -4.85, 1.5, 0.56, 0.14 } } do
		local z, length, height, thick = piece[1], piece[2], piece[3], piece[4]
		block(model, Vector3.new(thick, height, length), CFrame.new(0, 0, z), steel, METAL)
		for _, side in { -1, 1 } do
			block(model, Vector3.new(0.07, 0.12, length), CFrame.new(0, side * height / 2, z), edge, METAL)
		end
	end
	block(model, Vector3.new(0.13, 0.42, 0.42), CFrame.new(0, 0, -5.6) * EIGHTH, edge, METAL)
	-- Púas del lomo
	for index = 0, 2 do
		block(
			model,
			Vector3.new(0.14, 0.4 - index * 0.05, 0.4 - index * 0.05),
			CFrame.new(0, 0.42 - index * 0.06, -1.35 - index * 1.25) * CFrame.Angles(0.5, 0, 0),
			spine,
			METAL
		)
	end
	-- El rayo que lleva dentro: un trazo quebrado a lo largo de la hoja
	for _, piece in { { -1.9, 0.12, 1.5, 0.1 }, { -3.2, -0.05, 1.4, -0.14 }, { -4.5, 0.04, 1.3, 0.09 } } do
		local glow = block(
			model,
			Vector3.new(0.25, 0.1, piece[3]),
			CFrame.new(0, piece[2], piece[1]) * CFrame.Angles(piece[4], 0, 0),
			crystal,
			NEON
		)
		glow.Name = "Brillo"
	end
	Make.attachment(handle, CFrame.new(0, 0, -1.8), "Filo0")
	Make.attachment(handle, CFrame.new(0, 0, -5.8), "Filo1")
	Make.attachment(handle, CFrame.new(0, 0, -4), "Boca")
end

-- Recién salida de la forja: placas de hierro negro con el metal vivo asomando entre ellas, los filos al rojo y una
-- guarda de alas que se abren hacia la hoja. Las llamas salen de la pieza "Llama" (AURAS, en WeaponView).
function builders.espadafuego(model, handle)
	local iron, soot, bronze = rgb(66, 54, 56), rgb(42, 34, 40), rgb(176, 108, 54)
	local molten, edge = rgb(206, 78, 10), rgb(176, 46, 4)
	local NEON = { Material = Enum.Material.Neon } :: Make.Look
	local TONGUE = { Material = Enum.Material.Neon, Shape = Enum.PartType.Wedge } :: Make.Look
	local EIGHTH = CFrame.Angles(math.pi / 4, 0, 0)
	local function glow(size: Vector3, cframe: CFrame, color: Color3, look: Make.Look?)
		block(model, size, cframe, color, look or NEON).Name = "Brillo"
	end
	-- Empuñadura de cuero con aros de bronce, y una garra que sujeta una brasa
	block(
		model,
		Vector3.new(0.34, 0.36, 1.6),
		CFrame.new(0, 0, 0.2),
		rgb(58, 38, 34),
		{ Material = Enum.Material.Leather }
	)
	for index = 0, 3 do
		block(
			model,
			Vector3.new(0.41, 0.43, 0.12),
			CFrame.new(0, 0, -0.32 + index * 0.36) * CFrame.Angles(0.4, 0, 0),
			bronze,
			METAL
		)
	end
	block(model, Vector3.new(0.5, 0.5, 0.22), CFrame.new(0, 0, 1.06), bronze, METAL)
	glow(Vector3.new(0.38, 0.4, 0.4), CFrame.new(0, 0, 1.4) * EIGHTH, molten)
	-- Guarda: una brasa engastada y, a cada lado, un ala de tres plumas
	block(model, Vector3.new(0.56, 0.84, 0.5), CFrame.new(0, 0, -0.7), bronze, METAL)
	glow(Vector3.new(0.62, 0.36, 0.36), CFrame.new(0, 0, -0.7) * EIGHTH, molten)
	for _, side in { -1, 1 } do
		block(
			model,
			Vector3.new(0.18, 0.14, 0.7),
			CFrame.new(0, side * 0.29, 1.34) * CFrame.Angles(side * 0.3, 0, 0),
			bronze,
			METAL
		)
		for feather = 0, 2 do
			local root = CFrame.new(0, side * (0.36 + feather * 0.24), -0.56)
				* CFrame.Angles(side * (1.25 - feather * 0.4), 0, 0)
			block(
				model,
				Vector3.new(0.32 - feather * 0.05, 0.27, 1.5 - feather * 0.22),
				root * CFrame.new(0, 0, -0.62),
				if feather == 1 then soot else bronze,
				METAL
			)
		end
	end
	-- Hoja: el metal vivo por dentro y, encima, placas que no llegan a tocarse. Cada una va un pelo torcida.
	glow(Vector3.new(0.2, 0.6, 5), CFrame.new(0, 0, -3.5), molten)
	for index, plate in { { -1.64, 1.14, 1.02 }, { -2.88, 1.14, 0.96 }, { -4.08, 1.08, 0.84 }, { -5.2, 0.98, 0.68 } } do
		local z, length, height = plate[1], plate[2], plate[3]
		local side = if index % 2 == 0 then -1 else 1
		local at = CFrame.new(0, side * 0.05, z) * CFrame.Angles(side * 0.06, 0, 0)
		block(model, Vector3.new(0.35 - index * 0.03, height, length), at, if side > 0 then iron else soot, METAL)
		for _, rim in { -1, 1 } do
			glow(Vector3.new(0.12, 0.14, length + 0.08), at * CFrame.new(0, rim * height / 2, 0), edge)
		end
	end
	-- Punta, y tres lenguas de fuego en el lomo
	for _, half in { 0, math.pi } do
		glow(Vector3.new(0.16, 0.36, 1), CFrame.Angles(0, 0, half) * CFrame.new(0, 0.18, -6.2), molten, TONGUE)
	end
	for index = 0, 2 do
		glow(
			Vector3.new(0.15, 0.46 - index * 0.06, 0.62),
			CFrame.new(0, 0.7 - index * 0.09, -1.5 - index * 1.24) * CFrame.Angles(0.25, 0, 0),
			edge,
			TONGUE
		)
	end
	local fire = block(model, Vector3.new(0.3, 0.9, 5), CFrame.new(0, 0, -3.7), edge, { Transparency = 1 })
	fire.Name = "Llama"
	Make.light(fire, rgb(255, 126, 44), 13, 1.1)
	Make.attachment(handle, CFrame.new(0, 0, -1.8), "Filo0")
	Make.attachment(handle, CFrame.new(0, 0, -6.5), "Filo1")
	Make.attachment(handle, CFrame.new(0, 0, -4), "Boca")
end

-- anchored = true para exhibirla; false para soldarla a una mano. skin: el nombre de un modelo de Assets/Skins.
function WeaponModels.create(id: string, anchored: boolean, skin: string?): Weapon
	local own = if skin then Make.asset("Skins", skin) else nil
	own = own or Make.asset("Armas", id)
	local model = if own then own:Clone() else nil
	local handle: BasePart
	if model then
		handle = model.PrimaryPart :: BasePart
		model:PivotTo(CFrame.identity) -- en su archivo está donde lo dejó Studio
	else
		local built = Instance.new("Model")
		handle = Make.part(built, Vector3.new(0.3, 0.3, 0.3), CFrame.identity, WOOD, { Transparency = 1 })
		handle.Name = "Mango"
		built.PrimaryPart = handle
		builders[id](built, handle)
		for _, part in built:GetDescendants() do
			if part:IsA("BasePart") and part.Material ~= Enum.Material.Neon then
				if part.Material == Enum.Material.Glass then
					continue -- el cristal conserva su color
				elseif part.Color == WOOD or part.Color == WOOD_DARK then
					part.Material = Enum.Material.Wood
				end
				part.Color = Make.mute(part.Color)
			end
		end
		model = built
	end
	local final = model :: Model
	final.Name = id
	local loaded: { BasePart }, glow: { BasePart } = {}, {}
	local bones: { [string]: Bone } = {}
	for _, item in handle:GetChildren() do
		if item:IsA("Attachment") and string.sub(item.Name, 1, 6) == "Hueso_" then
			bones[string.sub(item.Name, 7)] = { Pivot = item.CFrame, Pieces = {}, Way = Vector3.zero }
		end
	end
	for _, part in final:GetDescendants() do
		if part:IsA("BasePart") then
			if part.Name == "Brillo" then
				table.insert(glow, part)
				if part:IsA("PartOperation") then
					part.UsePartColor = true -- sin esto no cambia de color
				end
			end
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			if part.Name == "Arpon" then
				table.insert(loaded, part)
			end
			if part ~= handle and not anchored then
				local rest = handle.CFrame:ToObjectSpace(part.CFrame)
				local bone = bones[tostring(part:GetAttribute("Hueso"))]
				if bone then
					table.insert(bone.Pieces, { Joint = Make.joint(handle, part, rest), Rest = rest })
					bone.Way += rest.Position - bone.Pivot.Position
				else
					-- Weld con posición explícita: un WeldConstraint la calcularía al entrar al mundo, cuando
					-- la empuñadura ya está en la mano y las demás piezas todavía no.
					local weld = Instance.new("Weld")
					weld.Part0, weld.Part1, weld.C0 = handle, part, rest
					weld.Parent = part
				end
			end
		end
	end
	for _, part in final:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = anchored
		end
	end
	local function spot(name: string): Attachment?
		return final:FindFirstChild(name, true) :: Attachment?
	end
	return {
		Model = final,
		Handle = handle,
		Muzzle = spot("Boca") or Make.attachment(handle, CFrame.new(0, 0, -2), "Boca"),
		Left = spot("ManoIzquierda"),
		Edge0 = spot("Filo0"),
		Edge1 = spot("Filo1"),
		Loaded = loaded,
		Glow = glow,
		Bones = bones,
	}
end

return WeaponModels
