--!strict
-- Las armas hechas con piezas. Todas miran hacia -Z y el origen es la empuñadura.
--
-- Para usar un modelo de verdad: pon un Model en Assets/Armas con el Id del arma como nombre
-- (revolver, trabuco, metralleta, arponera, sable, ancla, hacha), con PrimaryPart en la empuñadura.
-- Attachments opcionales dentro del modelo: "Boca" (por donde dispara), "ManoIzquierda",
-- "Filo0" y "Filo1" (estela de las armas cuerpo a cuerpo). Una pieza "Brillo" late despacito.
-- El hacha ya usa el suyo (assets/Armas/hacha.rbxmx); la de aquí es solo la de reserva.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Make = require(script.Parent.Make)

local rgb = Color3.fromRGB
local CYLINDER = { Shape = Enum.PartType.Cylinder } :: Make.Look
local ELLIPSOID = { Ellipsoid = true } :: Make.Look
local METAL = { Material = Enum.Material.Metal } :: Make.Look

local WOOD, WOOD_DARK = rgb(196, 130, 78), rgb(140, 88, 56)
local STEEL, DARK = rgb(188, 200, 214), rgb(62, 68, 92)
local GOLD, TEAL = rgb(255, 208, 74), rgb(44, 190, 190)
local WHITE, ORANGE = rgb(255, 252, 245), rgb(255, 150, 54)

export type Weapon = {
	Model: Model,
	Handle: BasePart,
	Muzzle: Attachment,
	Left: Attachment?,
	Edge0: Attachment?,
	Edge1: Attachment?,
	Loaded: { BasePart }, -- piezas que solo se ven con munición (el arpón puesto)
	Glow: BasePart?, -- grabado luminoso que late
}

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

local function custom(id: string): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Armas")
	local found = folder and folder:FindFirstChild(id)
	if found and found:IsA("Model") and found.PrimaryPart then
		return found:Clone()
	end
	return nil
end

-- anchored = true para exhibirla; false para soldarla a una mano.
function WeaponModels.create(id: string, anchored: boolean): Weapon
	local model = custom(id)
	local handle: BasePart
	if model then
		handle = model.PrimaryPart :: BasePart
	else
		local built = Instance.new("Model")
		handle = Make.part(built, Vector3.new(0.3, 0.3, 0.3), CFrame.identity, WOOD, { Transparency = 1 })
		handle.Name = "Mango"
		built.PrimaryPart = handle
		builders[id](built, handle)
		for _, part in built:GetDescendants() do
			if part:IsA("BasePart") and part.Material ~= Enum.Material.Neon then
				if part.Color == WOOD or part.Color == WOOD_DARK then
					part.Material = Enum.Material.Wood
				end
				part.Color = Make.mute(part.Color)
			end
		end
		model = built
	end
	local final = model :: Model
	final.Name = id
	local loaded: { BasePart } = {}
	for _, part in final:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.Massless = true
			if part.Name == "Arpon" then
				table.insert(loaded, part)
			end
			if part ~= handle and not anchored then
				-- Weld con posición explícita: un WeldConstraint la calcularía al entrar al mundo, cuando
				-- la empuñadura ya está en la mano y las demás piezas todavía no.
				local weld = Instance.new("Weld")
				weld.Part0, weld.Part1 = handle, part
				weld.C0 = handle.CFrame:ToObjectSpace(part.CFrame)
				weld.Parent = part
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
		Glow = final:FindFirstChild("Brillo", true) :: BasePart?,
	}
end

return WeaponModels
