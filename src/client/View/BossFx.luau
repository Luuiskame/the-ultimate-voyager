--!strict
-- Avisos y golpes de los jefes que no son un círculo, una línea o un aro: muros que avanzan, charcos y franjas que arden,
-- cables, losas y marcas que te siguen. Cada entrada de On responde al evento del mismo nombre (MonsterEvent).
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local TAU = math.pi * 2
local M = Enum.Material
local Block, Wedge, Ball = Enum.PartType.Block, Enum.PartType.Wedge, Enum.PartType.Ball
local Cylinder = Enum.PartType.Cylinder

local EMBER, HOT = rgb(196, 78, 24), rgb(232, 130, 48)
local BOLT, PALE = rgb(92, 160, 220), rgb(210, 232, 244)
local GOLD, SHINE = rgb(162, 112, 34), rgb(200, 168, 110) -- hilos y luz robada: Su Piojeza
local WARNING = rgb(255, 70, 70)
-- De Madame Bobbin: su hilo, el acero de sus tijeras y los retales de la sábana
local STITCH, STEEL, GRIP = rgb(150, 26, 44), rgb(196, 202, 206), rgb(150, 50, 62)
local PATCHES = { rgb(236, 226, 204), rgb(150, 50, 62), rgb(236, 226, 204), rgb(62, 126, 130), rgb(214, 160, 62) }

local BossFx = {}

local on: { [string]: (...any) -> () } = {}
BossFx.On = on

-- Letras grandes en el mundo. tone: "Good", "Bad" o "Note". Las pone MonsterView: aquí no se puede cargar la interfaz, que en
-- modo edición (tools/showcase.luau) no existe.
function BossFx.write(_position: Vector3, _text: string, _tone: string, _size: number, _life: number) end

-- Varias piezas prestadas que se devuelven solas al acabar.
local function show(parts: { Part }, seconds: number, each: (number, number) -> ())
	local age = 0
	Fx.run(function(dt)
		age += dt
		if age >= seconds then
			for _, part in parts do
				Fx.give(part)
			end
			return true
		end
		each(age, dt)
		return nil
	end)
end

local function near(position: Vector3, reach: number): boolean
	local camera = Workspace.CurrentCamera
	return camera ~= nil and (camera.CFrame.Position - position).Magnitude < reach
end

-- Muro que avanza ------------------------------------------------------------------------------------------

-- Un hilo tirante de lado a lado, a la altura de la rodilla, que va peinando el suelo.
local function threadWave(from: Vector3, direction: Vector3, length: number, width: number, speed: number)
	local count = 9
	local step = width / count
	local parts: { Part } = {}
	for _ = 1, count do
		table.insert(parts, Fx.take(Block, GOLD, M.Neon, 0)) -- el hilo
		table.insert(parts, Fx.take(Block, GOLD, M.Neon, 0.78)) -- y su resplandor hasta el suelo
	end
	local base = CFrame.lookAlong(from, direction)
	local spark, hum = 0, 0
	Audio.play("Cuerda", from + direction * length * 0.4, 1.2, 1.1)
	show(parts, length / speed, function(age, dt)
		local front = base * CFrame.new(0, 0, -speed * age)
		local grow = math.min(age / 0.15, 1)
		for index = 1, count do
			local across = ((index - 0.5) * step - width / 2) * grow
			local shake = math.sin(age * 60 + index * 2.1) * 0.22
			local thread, veil = parts[index * 2 - 1], parts[index * 2]
			thread.Size = Vector3.new(step * grow + 0.2, 0.55, 0.55)
			thread.CFrame = front * CFrame.new(across, 2.2 + shake, 0)
			veil.Size = Vector3.new(step * grow + 0.05, 2, 0.3)
			veil.CFrame = front * CFrame.new(across, 1.1, 0)
		end
		spark += dt
		if spark > 0.05 then
			spark = 0
			Fx.emit("Spark", (front * CFrame.new((math.random() - 0.5) * width, 1.6, 0)).Position, 2, GOLD)
		end
		hum += dt
		if hum > 0.5 then
			hum = 0
			Audio.play("Cuerda", front.Position, 0.5, 1.5)
		end
	end)
end

-- Unas tijeras de gigante que andan solas, abriendo y cerrando, y el corte que van dejando.
local function snipWave(from: Vector3, direction: Vector3, length: number, width: number, speed: number)
	local parts: { Part } = {}
	for _ = 1, 2 do
		table.insert(parts, Fx.take(Block, STEEL, M.Metal, 0))
		table.insert(parts, Fx.take(Block, GRIP, M.SmoothPlastic, 0))
		table.insert(parts, Fx.take(Cylinder, GRIP, M.SmoothPlastic, 0))
	end
	local slit = Fx.take(Block, rgb(28, 27, 32), M.SmoothPlastic, 0.25)
	table.insert(parts, slit)
	local base = CFrame.lookAlong(from, direction)
	local blade = width * 0.92
	local snip = 0
	show(parts, length / speed, function(age, dt)
		local gone = speed * age
		local open = 0.1 + 0.52 * math.abs(math.sin(age * 9))
		-- Un poco picadas, para que se vean desde detrás de una persona
		local pivot = base * CFrame.new(0, 3.4, -gone + 2) * CFrame.Angles(-0.2, 0, 0)
		for index, side in { -1, 1 } do
			local arm = pivot * CFrame.Angles(0, side * open, 0) * CFrame.new(0, side * 0.35, 0)
			local first = index * 3 - 2
			parts[first].Size = Vector3.new(1.9, 0.6, blade)
			parts[first].CFrame = arm * CFrame.new(0, 0, -blade / 2)
			parts[first + 1].Size = Vector3.new(1.3, 0.9, 5)
			parts[first + 1].CFrame = arm * CFrame.new(0, 0, 2.5)
			parts[first + 2].Size = Vector3.new(1, 4.4, 4.4)
			parts[first + 2].CFrame = arm * CFrame.new(side * -0.8, 0, 6.4) * CFrame.Angles(0, 0, math.pi / 2)
		end
		slit.Size = Vector3.new(0.7, 0.2, math.max(gone, 0.1))
		slit.CFrame = base * CFrame.new(0, 0.12, -gone / 2)
		snip += dt
		if snip > 0.35 then
			snip = 0
			Audio.play("Corte", pivot.Position, 0.9, 1.5)
			Fx.emit("Dust", (base * CFrame.new(0, 0.6, -gone)).Position, 2)
		end
	end)
end

-- style: "Water" = ola; "Thread" = hilo; "Snip" = tijeras; "Cloth" = una sábana sacudida. Si no, fuego. Los que se saltan son
-- bajos y llevan una raya clara encima.
function on.Wave(
	from: Vector3,
	direction: Vector3,
	length: number,
	width: number,
	speed: number,
	tall: number,
	style: string?
)
	if style == "Thread" then
		threadWave(from, direction, length, width, speed)
		return
	end
	if style == "Snip" then
		snipWave(from, direction, length, width, speed)
		return
	end
	local water, cloth = style == "Water", style == "Cloth"
	local count = math.clamp(math.ceil(width / 7), 2, 14)
	local step = width / count
	local low = tall <= 5
	local height = if low then 3.6 else tall
	local parts: { Part } = {}
	for index = 1, count do
		if cloth then
			table.insert(parts, Fx.take(Wedge, PATCHES[(index - 1) % #PATCHES + 1], M.SmoothPlastic, 0))
			table.insert(parts, Fx.take(Block, rgb(150, 142, 124), M.Neon, 0))
			continue
		end
		local color = if water then rgb(56, 120, 138) elseif index % 2 == 0 then EMBER else HOT
		table.insert(parts, Fx.take(Wedge, color, if water then M.Glass else M.Neon, if water then 0.15 else 0.25))
		table.insert(parts, Fx.take(Block, if water then rgb(214, 232, 236) else rgb(240, 190, 110), M.Neon, 0.2))
	end
	local base = CFrame.lookAlong(from, direction)
	local spray = 0
	if not cloth then
		Audio.play(if water then "Ola" else "Llamarada", from, 1.2, if low then 1.15 else 0.8)
	end
	show(parts, length / speed, function(age, dt)
		local front = base * CFrame.new(0, 0, -speed * age)
		local grow = math.min(age / 0.18, 1)
		for index = 1, count do
			local across = (index - 0.5) * step - width / 2
			local lick = height * grow * (0.86 + 0.14 * math.sin(age * 19 + index * 1.7))
			local body, crest = parts[index * 2 - 1], parts[index * 2]
			body.Size = Vector3.new(step + 0.2, lick, if low then 4 else 6)
			body.CFrame = front * CFrame.new(across, lick / 2, 2)
			crest.Size = Vector3.new(step + 0.2, 0.5, 0.9)
			crest.CFrame = front * CFrame.new(across, lick + 0.1, -0.6)
		end
		spray += dt
		if spray > 0.05 then
			spray = 0
			local spot = (front * CFrame.new((math.random() - 0.5) * width, height * 0.8, 0)).Position
			if cloth then
				Fx.emit("Dust", spot - UP * height * 0.7, 1)
			else
				Fx.emit(if water then "Foam" else "Fire", spot, 3, nil, if low then 1.2 else 2.2)
			end
		end
	end)
end

-- Suelo que arde -------------------------------------------------------------------------------------------

function on.Patch(at: Vector3, radius: number, seconds: number, style: string?)
	local bolt, light = style == "Bolt", style == "Light"
	local side = radius * 1.45
	local under, over = EMBER, HOT
	if bolt then
		under, over = BOLT, PALE
	elseif light then
		under, over = GOLD, SHINE
	end
	local parts = {
		Fx.take(Block, under, if bolt or light then M.Neon else M.CrackedLava, 0.15),
		Fx.take(Block, over, M.Neon, 0.5),
	}
	local lick = 0
	show(parts, seconds, function(age, dt)
		local grow = math.min(age / 0.15, 1) * math.clamp((seconds - age) / 0.3, 0.05, 1)
		for index, part in parts do
			local size = side * grow * (if index == 1 then 1 else 0.8)
			part.Size = Vector3.new(size, 0.3, size)
			part.CFrame = CFrame.new(at + UP * (0.1 + index * 0.06)) * CFrame.Angles(0, index * 0.78 + age * 0.4, 0)
		end
		lick += dt
		if lick > 0.12 and near(at, 160) then
			lick = 0
			local angle, reach = math.random() * TAU, math.random() * radius
			local spot = at + Vector3.new(math.cos(angle) * reach, 0.8, math.sin(angle) * reach)
			Fx.emit(if bolt or light then "Spark" else "Fire", spot, 2, if bolt or light then under else nil)
		end
	end)
end

function on.Scorch(from: Vector3, direction: Vector3, length: number, width: number, seconds: number, _style: string?)
	local base = CFrame.lookAlong(from + UP * 0.12, direction) * CFrame.new(0, 0, -length / 2)
	local floor = Fx.take(Block, rgb(150, 62, 26), M.CrackedLava, 0)
	local edge = Fx.take(Block, HOT, M.Neon, 0.35)
	local lick = 0
	Audio.play("Llamarada", (base * CFrame.new(0, 0, 0)).Position, 1.3, 0.7)
	show({ floor, edge }, seconds, function(age, dt)
		local grow = math.min(age / 0.2, 1) * math.clamp((seconds - age) / 0.4, 0.02, 1)
		floor.Size = Vector3.new(width, 0.3, length * grow)
		floor.CFrame = base
		-- El borde por donde se sale: es lo que hay que ver
		edge.Size = Vector3.new(width, 0.5, 0.8)
		edge.CFrame = base * CFrame.new(0, 0.1, length / 2)
		lick += dt
		if lick > 0.05 then
			lick = 0
			local spot = base * CFrame.new((math.random() - 0.5) * width, 0.6, (math.random() - 0.5) * length)
			Fx.emit("Fire", spot.Position, 2, nil, 1.4)
		end
	end)
end

-- Cable entre dos puntos -------------------------------------------------------------------------------------

-- style: "Thread" = hilo de luz robada (Su Piojeza); "Stitch" = hilo de coser. Si no, cable eléctrico.
function on.Wire(a: Vector3, b: Vector3, warn: number, live: number, style: string?)
	local stitch = style == "Stitch"
	local thread = stitch or style == "Thread"
	local color = if stitch then STITCH elseif thread then GOLD else BOLT
	local length = (b - a).Magnitude
	local frame = CFrame.lookAt(a, b)
	local count = math.clamp(math.ceil(length / 14), 2, 8)
	local parts: { Part } = {}
	for _ = 1, count do
		table.insert(parts, Fx.take(Block, WARNING, M.Neon, 0.4))
	end
	local lit, beat = false, 0
	show(parts, warn + live, function(age, dt)
		if not lit and age >= warn then
			lit = true
			for _, part in parts do
				part.Color = color
				part.Transparency = 0
			end
			Audio.play(if thread then "Cuerda" else "Chispazo", a:Lerp(b, 0.5), 1.2, if thread then 1.4 else 0.8)
		end
		beat += dt
		if beat < 0.045 then
			return
		end
		beat = 0
		local before = frame.Position
		for index, part in parts do
			local along = length * index / count
			local shake = if lit and index < count then (if thread then 0.35 else 0.9) else 0
			local sag = math.sin(index / count * math.pi) * -0.5
			local point = (frame * CFrame.new(
				(math.random() - 0.5) * shake,
				1.6 + sag + (math.random() - 0.5) * shake,
				-along
			)).Position
			local start = if index == 1 then before + UP * 1.6 else before
			local thick = if lit then 0.55 else 0.25
			part.Size = Vector3.new(thick, thick, (point - start).Magnitude + 0.1)
			part.CFrame = CFrame.lookAt((start + point) / 2, point)
			part.Transparency = if lit then 0 else 0.35 + 0.3 * math.sin(age * 26)
			before = point
		end
		if lit then
			Fx.emit("Spark", a:Lerp(b, math.random()) + UP * 1.6, 2, color)
		end
	end)
end

-- Por aquí va a salir un secuaz ------------------------------------------------------------------------------

-- El suelo se agrieta y se levanta a terrones hasta que asoma. No golpea: no lleva rojo. `quiet` = sin ruido (salen varios).
function on.Dig(at: Vector3, seconds: number, quiet: boolean?)
	if not near(at, 260) then
		return
	end
	local parts = { Fx.take(Block, rgb(150, 92, 30), M.Neon, 0.5) } -- el resplandor de la grieta: se ve hasta a oscuras
	for index = 1, 6 do
		table.insert(parts, Fx.take(Block, if index % 2 == 0 then rgb(96, 80, 66) else rgb(126, 108, 88), M.Slate, 0))
	end
	if not quiet then
		Audio.play("Derrumbe", at, 0.6, 1.5)
	end
	local puff = 0
	show(parts, seconds, function(age, dt)
		local t = age / seconds
		for index, part in parts do
			if index == 1 then
				local side = 1.5 + 3 * t
				part.Size = Vector3.new(side, 0.3, side)
				part.CFrame = CFrame.new(at + UP * 0.1) * CFrame.Angles(0, age * 1.5, 0)
				continue
			end
			local angle, reach = index / 6 * TAU, 1.2 + 1.4 * t
			local size = (0.8 + index % 3 * 0.45) * (0.5 + 0.8 * t)
			local hop = math.abs(math.sin(age * 17 + index * 1.9)) * 0.8 * t
			part.Size = Vector3.new(size * 1.3, size, size)
			part.CFrame = CFrame.new(
				at + Vector3.new(math.cos(angle) * reach, size * 0.3 + hop, math.sin(angle) * reach)
			) * CFrame.Angles(index + age * 2, angle, index * 0.7)
		end
		puff += dt
		if puff > 0.14 then
			puff = 0
			Fx.emit("Dust", at + Vector3.new((math.random() - 0.5) * 4, 0.6, (math.random() - 0.5) * 4), 2)
		end
	end)
	task.delay(seconds, function()
		Fx.emit("Dust", at + UP, 7, nil, 2)
	end)
end

-- Marca que va con alguien -----------------------------------------------------------------------------------

function on.Mark(userId: number, seconds: number, radius: number, style: string?)
	local player = Players:GetPlayerByUserId(userId)
	if not player then
		return
	end
	local mine = player == Players.LocalPlayer
	local color = WARNING
	if style == "Bolt" then
		color = BOLT
	elseif style == "Swap" then
		color = rgb(150, 92, 190)
	elseif style == "Thread" then
		color = GOLD
	end
	local parts: { Part } = {}
	for _ = 1, 8 do
		table.insert(parts, Fx.take(Block, color, M.Neon, 0.1))
	end
	local tick, count = 0, 0
	show(parts, seconds, function(age, dt)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return
		end
		local t = age / seconds
		local reach = radius * (1.5 - 0.5 * math.min(t * 1.4, 1))
		local center = CFrame.new(root.Position - UP * 2.6) * CFrame.Angles(0, age * 2.4, 0)
		for index, part in parts do
			part.Size = Vector3.new(radius * 0.42, 0.35, 0.7)
			part.CFrame = center * CFrame.Angles(0, index / #parts * TAU, 0) * CFrame.new(0, 0, -reach)
		end
		tick += dt
		-- Pita cada vez más deprisa, pero solo a quien lleva la marca
		if mine and tick > 0.26 - 0.16 * t then
			tick = 0
			count += 1
			Audio.play("Objetivo", nil, 0.35, 1.1 + t * 0.5)
		end
	end)
end

-- Losas de un tablado -----------------------------------------------------------------------------------------

-- mask: un bit por losa, por filas. `clock` = a qué hora del servidor golpean. style: "Safe" = las que no van a golpear (se
-- enseñan una vez, en verde), "Blind" = avisa sin decir cuál se salva.
function on.Tiles(center: Vector3, size: number, count: number, mask: number, clock: number, style: string?)
	local left = math.max(clock - Workspace:GetServerTimeNow(), 0.05)
	local safe, blind = style == "Safe", style == "Blind"
	local plates: { Part } = {}
	local spots: { Vector3 } = {}
	for index = 0, count * count - 1 do
		if bit32.btest(mask, bit32.lshift(1, index)) then
			local column, row = index % count, index // count
			local spot = center + Vector3.new((column - (count - 1) / 2) * size, 0, (row - (count - 1) / 2) * size)
			table.insert(spots, spot)
			table.insert(plates, Fx.take(Block, if safe then rgb(70, 170, 96) else WARNING, M.Neon, 0.7))
		end
	end
	show(plates, left, function(age)
		local t = age / left
		for index, plate in plates do
			local grow = if safe or blind then 1 else 0.35 + 0.65 * t
			plate.Size = Vector3.new((size - 1.6) * grow, 0.24, (size - 1.6) * grow)
			plate.CFrame = CFrame.new(spots[index] + UP * 0.16)
			plate.Transparency = if safe
				then 0.25 + 0.3 * t
				elseif blind then 0.82 - 0.12 * math.sin(age * 22)
				else 0.72 - 0.34 * t
		end
	end)
	if safe then
		return
	end
	task.delay(left, function()
		if not near(center, 220) then
			return
		end
		-- Al compás: una columna de vapor por losa
		local columns: { Part } = {}
		for index, spot in spots do
			table.insert(columns, Fx.take(Block, rgb(226, 214, 196), M.Neon, 0.35))
			if #spots <= 13 or index % 2 == 0 then
				Fx.emit("Smoke", spot + UP * 2, 2, nil, 2.4)
			end
		end
		show(columns, 0.26, function(age)
			local t = age / 0.26
			for index, column in columns do
				local tall = 14 * math.min(t * 3, 1)
				column.Size = Vector3.new((size - 2) * (1 - t * 0.5), tall, (size - 2) * (1 - t * 0.5))
				column.CFrame = CFrame.new(spots[index] + UP * tall / 2)
				column.Transparency = 0.35 + 0.65 * t
			end
		end)
		Audio.play("Vapor", center, 1.1)
		CameraController.shakeFrom(center, 0.35, 140)
	end)
end

-- Tiñe la pantalla entera un rato: la luz del Farolero, un relámpago... Sin color, la deja como estaba. Con `brief` es un destello
-- de adorno, como el de los poderes: no le quita el sitio al tinte de un jefe, que es un aviso.
local wash: ColorCorrectionEffect? = nil
local washToken = 0
local held = false -- ¿hay puesto un tinte que no es de adorno?
function BossFx.wash(color: Color3?, seconds: number, brightness: number?, brief: boolean?)
	if brief and held then
		return
	end
	held = color ~= nil and not brief
	washToken += 1
	local token = washToken
	local effect = wash
	if not effect then
		effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "Tinte"
		effect.Parent = Workspace.CurrentCamera
		wash = effect
	end
	local shown = effect :: ColorCorrectionEffect
	local from, before = shown.TintColor, shown.Brightness
	local to, after = color or Color3.new(1, 1, 1), if color then brightness or 0 else 0
	local age = 0
	Fx.run(function(dt)
		if token ~= washToken then
			return true
		end
		age += dt
		local t = math.min(age / 0.12, 1)
		shown.TintColor = from:Lerp(to, t)
		shown.Brightness = before + (after - before) * t
		if age >= seconds then
			if color then
				BossFx.wash(nil, 0.3)
			end
			return true
		end
		return nil
	end)
end

-- Bola de luz que gira alrededor de algo (se usa en varios sitios).
function BossFx.orbit(where: () -> Vector3?, color: Color3, seconds: number, reach: number)
	local parts = { Fx.take(Ball, color, M.Neon, 0), Fx.take(Ball, color, M.Neon, 0) }
	show(parts, seconds, function(age)
		local center = where()
		for index, part in parts do
			local angle = age * 7 + index * math.pi
			part.Size = Vector3.one * 0.9
			part.CFrame = if center
				then CFrame.new(
					center + Vector3.new(math.cos(angle) * reach, math.sin(age * 5) * 1.2, math.sin(angle) * reach)
				)
				else CFrame.new(0, -4000, 0)
		end
	end)
end

return BossFx
