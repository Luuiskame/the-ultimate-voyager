--!strict
-- El Tragamares, dibujado con piezas: una mole de piel de pizarra, percebes y colmillos de hueso, con los restos de lo que ha
-- ido tragando clavados en el lomo. Y alguien muy pequeño sentado en su lengua. El mismo dibujo sirve para la batalla
-- (Bosses/Tragamares) y para sus escenas (BossView).
-- Diseño provisional: para usar el modelo definitivo pon un Model llamado "Tragamares" en Assets/Jefe (PrimaryPart, mirando
-- a -Z, unos 100 studs de largo). Con él se pierden la mandíbula, las aletas y la cola: se mueve como un bloque.
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Sculpt = require(script.Parent.Sculpt)

type Kit = Sculpt.Kit
type Bone = Sculpt.Bone

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local M = Enum.Material
local ROCK = Sculpt.ROCK
local HIDE = Sculpt.SKIN
local FANG = Sculpt.ROCK_WEDGE
local CREST = { Material = M.Slate, Shape = Enum.PartType.Wedge, Shadow = true } :: Make.Look

local HULL, SHADE, PALE = rgb(84, 66, 114), rgb(60, 49, 84), rgb(146, 134, 156)
local BONE, INK = rgb(212, 202, 178), rgb(24, 22, 30)
local EYE, ASLEEP = rgb(150, 98, 30), rgb(58, 50, 62)
local GLOW, DIM = rgb(172, 104, 34), rgb(116, 62, 18) -- luz de faro en la panza (el Neon sale más claro)
local GOLD, WINE = rgb(206, 158, 58), rgb(122, 50, 84)

local Beast = {}

Beast.Gold = GOLD
Beast.Glow = GLOW
-- Medidas útiles, desde el centro del cuerpo.
Beast.Mouth = v3(0, -4, -44)
Beast.Length = 100

local function draw(k: Kit, body: Bone)
	local function panza(bone: Bone, size: Vector3, offset: CFrame)
		k.Add(bone, size, offset, PALE, HIDE).Name = "Panza"
	end

	-- Cuerpo: tres moles cruzadas que cortan las esquinas
	k.Add(body, v3(40, 30, 58), at(0, 0, 6), HULL, ROCK)
	k.Add(body, v3(47, 19, 52), at(0, 0, 4), SHADE, ROCK)
	k.Add(body, v3(27, 38, 50), at(0, 1, 6), HULL, ROCK)
	panza(body, v3(33, 6, 56), at(0, -15.5, 2))
	panza(body, v3(23, 5, 46), at(0, -18.6, 4))
	-- Cabeza, con el morro en cuña, y la garganta
	k.Add(body, v3(44, 20, 26), at(0, 6.5, -31), HULL, ROCK)
	k.Add(body, v3(30, 10, 22), at(0, 15, -27), SHADE, ROCK)
	k.Add(body, v3(40, 12, 9), at(0, 6.6, -46.5), SHADE, CREST)
	k.Add(body, v3(38, 12, 36), at(0, -4, -28), rgb(52, 22, 34), HIDE)
	for index = -3, 3 do
		-- Colmillos: en cuña, con la punta hacia abajo
		local back = math.abs(index) * 1.4
		k.Add(
			body,
			v3(4, 8.4 - math.abs(index), 3),
			at(index * 5.7, -6.6, -46.5 + back) * turn(math.pi, 0, 0),
			BONE,
			FANG
		)
	end
	-- Percebes y cicatrices
	for _, spot in { { 17, 11, 6 }, { -16, 13, 14 }, { 11, 19, 22 }, { -22, 5, -2 }, { 22, 6, 18 } } do
		local place = at(spot[1], spot[2], spot[3])
		k.Add(body, v3(6, 4, 6), place * turn(0.4, 0.5, 0.3), rgb(132, 128, 122), ROCK)
		k.Add(body, v3(3, 3, 3), place * at(3, 1.4, 2) * turn(0.7, 0.2, 0.5), rgb(160, 154, 142), ROCK)
	end
	-- Cresta de espinas
	for index = 0, 5 do
		local size = 12 - math.abs(index - 2) * 1.6
		k.Add(
			body,
			v3(2.4, size, size * 0.9),
			at(0, 19 + size * 0.32, -20 + index * 10),
			if index % 2 == 0 then rgb(112, 52, 62) else rgb(92, 44, 58),
			FANG
		)
	end
	-- Ojos con cara de pocos amigos, y cuernos
	for _, side in { -1, 1 } do
		-- El ojo da la vuelta a la esquina: se ve igual de frente que de perfil.
		k.Add(body, v3(11, 7.6, 11), at(side * 17.2, 12.4, -39.4), INK, ROCK)
		k.Add(body, v3(9.6, 4.8, 9.6), at(side * 18.2, 12.2, -40.4), EYE, Sculpt.NEON).Name = "Ojo"
		k.Add(body, v3(3, 5.2, 3), at(side * 21.2, 12.2, -43.4) * turn(0, math.pi / 4, 0), INK).Name = "Pupila"
		k.Add(body, v3(14, 4, 11), at(side * 16.6, 17.4, -39.6) * turn(-0.1, 0, side * 0.42), SHADE, ROCK)
		k.Add(body, v3(4.6, 11, 4.6), at(side * 13, 23, -24) * turn(0.6, 0, -side * 0.45), BONE, ROCK)
		k.Add(body, v3(3, 8, 3), at(side * 17, 30.6, -18.6) * turn(0.9, 0, -side * 0.5), BONE, ROCK)
	end
	-- Lo que no le cupo en la boca: dos arpones, medio mástil con su vela y un ancla colgando del cuerno
	local wood, iron = Sculpt.TIMBER, rgb(78, 80, 88)
	k.Add(body, v3(1.1, 1.1, 19), at(-13, 21, 4) * turn(-0.9, 0.5, 0), wood, Sculpt.WOOD)
	k.Add(body, v3(1.1, 1.1, 15), at(17, 14, 24) * turn(-0.8, -0.8, 0), wood, Sculpt.WOOD)
	local mast = at(8, 27, 27) * turn(0.42, 0, -0.32)
	k.Add(body, v3(2.8, 27, 2.8), mast, wood, Sculpt.WOOD)
	k.Add(body, v3(17, 1.7, 1.7), mast * at(0, 9, 0) * turn(0, 0, 0.12), Sculpt.dark(wood, 0.2), Sculpt.WOOD)
	k.Add(body, v3(13, 10, 0.4), mast * at(-0.6, 3.4, 0.9) * turn(0.1, 0, 0.12), rgb(172, 158, 136), Sculpt.CLOTH)
	k.Add(body, v3(1.4, 11, 1.4), at(-21.4, 19.4, -17) * turn(0, 0, 0.1), iron, Sculpt.METAL)
	k.Add(body, v3(8.4, 1.7, 1.7), at(-21.8, 14.2, -17) * turn(0, 0.4, 0.1), iron, Sculpt.METAL)

	-- Mandíbula
	local jaw = k.Bone("Jaw", at(0, -5, -10))
	k.Add(jaw, v3(42, 8, 42), at(0, -3.6, -17), SHADE, ROCK)
	panza(jaw, v3(34, 6, 36), at(0, -8.6, -15))
	k.Add(jaw, v3(30, 2, 32), at(0, 1.2, -17), rgb(128, 54, 62), HIDE) -- lengua
	for index = -2, 2 do
		local back = math.abs(index) * 1.4
		k.Add(jaw, v3(4.2, 7.6, 3), at(index * 7.6, 3.6, -35.6 + back), BONE, FANG)
	end

	-- Aletas
	for _, side in { -1, 1 } do
		local fin = k.Bone(if side < 0 then "FinL" else "FinR", at(side * 20, -6, -4))
		k.Add(fin, v3(20, 4, 16), at(side * 9, 0, 3) * turn(0, -side * 0.35, 0), SHADE, ROCK)
		k.Add(fin, v3(20, 2.6, 10), at(side * 24, 0, 10) * turn(0, -side * 0.6, 0), SHADE, ROCK)
	end
	-- Cola en dos tramos
	local tail = k.Bone("Tail", at(0, 0, 32))
	k.Add(tail, v3(26, 18, 36), at(0, 0, 12), HULL, ROCK)
	k.Add(tail, v3(18, 25, 32), at(0, 0, 11), SHADE, ROCK)
	panza(tail, v3(17, 4, 30), at(0, -11.6, 10))
	local tip = k.Bone("Tip", at(0, 0, 62))
	k.Add(tip, v3(14, 13, 32), at(0, 0, 10), HULL, ROCK)
	for _, side in { -1, 1 } do
		k.Add(tip, v3(32, 3.4, 14), at(side * 14, 0, 30) * turn(0, side * 0.5, 0), SHADE, ROCK)
	end

	-- Quien manda de verdad. Solo se ve con la boca abierta, y si se mira bien
	local rider = k.Bone("Rider", at(0, -2.8, -28))
	k.Add(rider, v3(4.2, 3, 4.6), at(0, 1.4, 0.6), WINE, HIDE)
	k.Add(rider, v3(3, 2.4, 2.4), at(0, 3, -1.6), Sculpt.dark(WINE, 0.15), HIDE)
	k.Add(rider, v3(3.6, 1, 3.4), at(0, 4.6, -1.5), GOLD, Sculpt.METAL)
	for _, side in { -1, 1 } do
		k.Add(rider, v3(0.8, 1.8, 0.8), at(side * 1.3, 5.6, -2.6) * turn(0, 0, side * -0.2), GOLD, Sculpt.METAL)
		-- Las riendas, de sus manos al paladar
		local hand, hook = v3(side * 2.2, 2.4, -2.2), v3(side * 13, 3.6, -14)
		k.Add(
			rider,
			v3(0.3, 0.3, (hook - hand).Magnitude),
			CFrame.lookAt((hand + hook) / 2, hook),
			rgb(150, 104, 30),
			Sculpt.NEON
		)
	end
end

local function custom(k: Kit, body: Bone, source: Model)
	local copy = source:Clone()
	local pivot = copy:GetPivot()
	for _, part in copy:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			table.insert(
				k.Puppet.Pieces,
				{ Part = part, Bone = body, Offset = pivot:ToObjectSpace(part.CFrame), Color = part.Color }
			)
			table.insert(k.Puppet.Parts, part)
		end
	end
	copy.Parent = k.Puppet.Model
end

function Beast.build(k: Kit)
	local body = k.Bone("Body", CFrame.identity)
	local source = Make.asset("Jefe", "Tragamares")
	if source then
		custom(k, body, source)
	else
		draw(k, body)
	end
	k.Puppet.Model.Name = "Tragamares"
	k.Puppet.Height = 30
	k.Puppet.Span = 86
end

-- La luz robada, en la panza.
function Beast.glow(puppet: Sculpt.Puppet, on: boolean)
	for _, piece in puppet.Pieces do
		if piece.Part.Name == "Panza" then
			piece.Color = if on then GLOW else PALE
			piece.Part.Material = if on then M.Neon else M.Leather
			piece.Part.Color = piece.Color
		end
	end
end

-- Late: `strength` 0 = apagadillo, 1 = a tope.
function Beast.pulse(puppet: Sculpt.Puppet, strength: number)
	local color = DIM:Lerp(GLOW, strength)
	for _, piece in puppet.Pieces do
		if piece.Part.Name == "Panza" then
			piece.Color = color
			piece.Part.Color = color
		end
	end
end

-- Ojos cerrados: se ha quedado frito.
function Beast.sleep(puppet: Sculpt.Puppet, on: boolean)
	for _, piece in puppet.Pieces do
		if piece.Part.Name == "Ojo" then
			piece.Color = if on then ASLEEP else EYE
			piece.Part.Material = if on then M.Leather else M.Neon
			piece.Part.Color = piece.Color
		elseif piece.Part.Name == "Pupila" then
			piece.Part.Transparency = if on then 1 else 0
		end
	end
end

-- Lo que cuelga de algo que se mueve va con ello: la punta, de la cola; y quien va en la lengua, de la mandíbula.
function Beast.limbs(view: Sculpt.View, jaw: CFrame, tail: CFrame, tip: CFrame, flap: number)
	Sculpt.pose(view, "Jaw", jaw)
	Sculpt.pose(view, "Tail", tail)
	Sculpt.follow(view, "Tip", "Tail", tip)
	Sculpt.pose(view, "FinL", turn(0, 0, flap))
	Sculpt.pose(view, "FinR", turn(0, 0, -flap))
	local rider = view.Puppet.Bones.Rider
	if rider and rider.World == nil then
		Sculpt.follow(view, "Rider", "Jaw", CFrame.identity)
	end
end

-- El mar revienta: un chapuzón de los suyos.
function Beast.splash(position: Vector3, size: number)
	local spot = v3(position.X, 0.4, position.Z)
	Fx.splash(spot, size)
	Fx.ring(spot, 8, 16 * size, rgb(235, 252, 255), 1.4, 6)
	CameraController.shakeFrom(spot, 0.16 * size, 520)
end

-- Una corona de agua: columnas que suben alrededor y se deshacen.
function Beast.geyser(position: Vector3, radius: number, tall: number)
	local spot = v3(position.X, 0, position.Z)
	local count = math.clamp(math.ceil(radius / 4), 6, 12)
	local columns: { Part } = {}
	for index = 1, count do
		local color = if index % 2 == 0 then rgb(196, 222, 230) else rgb(120, 172, 188)
		table.insert(columns, Fx.take(Enum.PartType.Block, color, M.SmoothPlastic, 0.3))
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = age / 0.95
		if t >= 1 then
			for _, column in columns do
				Fx.give(column)
			end
			return true
		end
		for index, column in columns do
			local angle = index / count * math.pi * 2
			local high = math.max(tall * math.sin(math.min(t * 1.15, 1) * math.pi) * (0.75 + index % 3 * 0.18), 0.1)
			local wide = radius * 0.5 * (1 - t * 0.55)
			local frame = at(spot) * turn(0, angle, 0) * at(0, 0, -radius * (0.55 + t * 0.35)) * turn(-0.22, 0, 0)
			column.Size = v3(wide, high, wide * 0.6)
			column.CFrame = frame * at(0, high / 2, 0)
			column.Transparency = 0.3 + 0.7 * t * t
		end
		return nil
	end)
	for index = 0, 3 do
		local angle = math.random() * math.pi * 2
		task.delay(index * 0.07, function()
			local edge = spot + v3(math.cos(angle), 0, math.sin(angle)) * radius * 0.7
			Fx.emit("Foam", edge + UP * 4, 10, nil, 6)
		end)
	end
end

-- Hilos de luz que lo atan de pies a cabeza y tiran de él un instante.
function Beast.threads(from: Vector3, spots: { Vector3 }, times: number, wide: number?)
	for beat = 0, times - 1 do
		task.delay(beat * 0.26, function()
			for _, spot in spots do
				Fx.bolt(from, spot, rgb(226, 168, 60), 0.3, wide or 1.1)
			end
			Fx.emit("Spark", from, 12, rgb(255, 214, 120), 3)
			Audio.play("Latigazo", from, 0.8, 1.5 - beat * 0.12)
		end)
	end
end

return Beast
