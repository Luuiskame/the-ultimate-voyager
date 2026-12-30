--!strict
-- Luna violeta, el poder de la espada morada. Va en cuatro tiempos:
--   1. La llamada: cae un rayo en la espada en alto y, detrás de quien la levanta, sale una luna enorme. Cada cual la ve justo
--      detrás, mire desde donde mire: así el personaje queda siempre recortado contra ella.
--   2. El tajo la parte por el medio.
--   3. La rodaja que le falta sale volando, abre una cicatriz en el suelo y de ella brotan rayos.
--   4. Al final se cierra sobre sí misma y revienta.
--
-- El modelo de la luna sale de blender/taller/golpes.py. A quién le da lo mira View/WeaponView.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local BossFx = require(script.Parent.BossFx)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)
local Glow = require(script.Parent.Glow)
local Input = require(script.Parent.Parent.Controllers.Input)
local Make = require(script.Parent.Make)
local MonsterView = require(script.Parent.MonsterView)
local Slash = require(script.Parent.Slash)

local A, UP = CFrame.Angles, Vector3.yAxis
local rgb = Color3.fromRGB
local PARKED = CFrame.new(0, -4000, 0)
local LILAC, PALE = rgb(190, 130, 255), rgb(240, 216, 255)
local VIOLET, NIGHT = rgb(96, 24, 226), rgb(52, 8, 150)
local BOLT = rgb(112, 24, 168) -- Neon lo aclara y lo enfría: con VIOLET, el rayo salía azul
local CHIPS = Slash.Styles.espada.Chips

local Moon = {}

Moon.WAIT = 0.16 -- desde que la llama hasta que la corta
Moon.TILT = 0.5 -- el ladeo del tajo
local LEAN = 0.95 -- cuánto se levanta la rodaja por delante: quien la lanza la ve de cara, como una luna que se aleja

local SIZE = 7.6 -- su radio
local FAR = 13 -- a cuánto queda de quien la llama
local CLEAR = 0.34 -- lo transparente que es

local function smooth(t: number): number
	local k = math.clamp(t, 0, 1)
	return k * k * (3 - 2 * k)
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function floorUnder(at: Vector3): Vector3?
	local hit = Workspace:Raycast(at + UP * 3, UP * -18, SimWorld.groundParams)
	return if hit then hit.Position + hit.Normal * 0.15 else nil
end

-- La luna --------------------------------------------------------------------------------------------

type Half = { Part: BasePart, Rest: CFrame, Size: Vector3, Side: number }
type Disc = { Halves: { Half }, Back: Part, Halo: Beam, Rim: Beam, Mark: Beam }
local spare: { Disc } = {}

local function disc(): Disc?
	local kept = table.remove(spare)
	if kept then
		return kept
	end
	local source = Make.asset("Golpes", "luna")
	if not source then
		return nil
	end
	local model = source:Clone()
	model:PivotTo(CFrame.identity)
	local halves: { Half } = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part ~= model.PrimaryPart then
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow =
				true, false, false, false, false
			table.insert(halves, {
				Part = part,
				Rest = part.CFrame,
				Size = part.Size,
				Side = if part.CFrame.Position.Y > 0 then 1 else -1,
			})
		end
	end
	model.Parent = Make.Folder
	local back = Make.part(Make.Folder, Vector3.one * 0.2, PARKED, LILAC, { Transparency = 1 })
	local mark = Glow.disc(back, CFrame.identity, 4, Glow.Ring, LILAC, 0)
	Glow.lit(mark, 0) -- sin suelo debajo, no se enciende
	return {
		Halves = halves,
		Back = back,
		Halo = Glow.halo(back, Vector3.zero, SIZE * 4.4, VIOLET, 0.1),
		Rim = Glow.halo(back, Vector3.zero, SIZE * 2.9, LILAC, 0.25, Glow.Ring),
		Mark = mark,
	}
end

local function store(moon: Disc)
	for _, half in moon.Halves do
		half.Part.CFrame = PARKED
	end
	moon.Back.CFrame = PARKED
	Glow.lit(moon.Halo, 0)
	Glow.lit(moon.Rim, 0)
	Glow.lit(moon.Mark, 0)
	table.insert(spare, moon)
end

-- La saca detrás de quien la llama. Lo que devuelve la parte en dos.
function Moon.rise(root: BasePart, tip: () -> Vector3?, own: boolean): () -> ()
	local from = root.Position
	Audio.play("Rayo", from, 0.5, 1.25)
	Audio.play("Magia", from, 0.9, 0.62)
	if own then
		BossFx.wash(rgb(206, 178, 255), 0.2, -0.13, true)
		CameraController.punch(-9)
	end
	-- El rayo, que cae en la punta de la espada
	task.delay(0.05, function()
		local point = tip() or root.Position + UP * 6
		local sky = point + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 14 + UP * 46
		Fx.bolt(sky, point, PALE, 0.15, 0.5)
		Fx.bolt(sky, point, BOLT, 0.24, 0.8)
		Fx.emit("Star", point, 9, LILAC, 1.5)
	end)
	local moon = disc()
	if not moon then
		return function() end
	end
	local frame = CFrame.identity
	local age, cutAt = 0, nil :: number?
	local ground = floorUnder(from)
	Fx.run(function(dt)
		age += dt
		local since = if cutAt then age - cutAt elseif age > 0.7 then age - 0.7 else 0
		if since > 0.62 then
			store(moon)
			return true
		end
		local camera = Workspace.CurrentCamera
		if not cutAt and camera and root.Parent then
			local eye = camera.CFrame.Position
			local away = flat(root.Position - eye)
			away = if away.Magnitude > 0.5 then away.Unit else flat(root.CFrame.LookVector).Unit
			-- Asoma por el suelo y se planta detrás de los hombros
			local center = root.Position + away * FAR + UP * (-6.5 + 11.5 * smooth(age / 0.13))
			frame = CFrame.lookAt(center, Vector3.new(eye.X, center.Y + (eye.Y - center.Y) * 0.5, eye.Z))
				* A(0, 0, Moon.TILT)
		end
		local size = SIZE * (0.62 + 0.38 * math.min(age / 0.13, 1) + 0.07 * math.sin(math.min(age / 0.2, 1) * math.pi))
		local apart = 1 - (1 - math.min(since / 0.5, 1)) ^ 3
		local gone = smooth(since / 0.6)
		local parts, frames = {} :: { BasePart }, {} :: { CFrame }
		for index, half in moon.Halves do
			local side: number = half.Side
			local rest = CFrame.new(half.Rest.Position * size) * half.Rest.Rotation
			half.Part.Size = half.Size * size
			half.Part.Transparency = CLEAR + (1 - CLEAR) * math.max(gone, 1 - smooth(age / 0.1))
			parts[index] = half.Part
			frames[index] = frame
				* CFrame.new(side * 3.4 * apart, side * 2 * apart, 0)
				* A(0, 0, side * 0.2 * apart)
				* rest
		end
		Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		moon.Back.CFrame = CFrame.new(frame.Position)
		local lit = smooth(age / 0.12) * (1 - gone)
		Glow.lit(moon.Halo, lit * 0.8)
		Glow.lit(moon.Rim, lit)
		if ground then
			-- Bajo los pies, una onda que se abre
			local wave = math.min(age / 0.4, 1)
			local under = ground - frame.Position + UP * 0.1
			local at = CFrame.new(under)
			local half = SIZE * (0.5 + 1.6 * wave) / 2
			local one, two = moon.Mark.Attachment0 :: Attachment, moon.Mark.Attachment1 :: Attachment
			one.CFrame = at * CFrame.new(-half, 0, 0) * A(math.pi / 2, 0, 0)
			two.CFrame = at * CFrame.new(half, 0, 0) * A(math.pi / 2, 0, 0)
			moon.Mark.Width0, moon.Mark.Width1 = half * 2, half * 2
			Glow.lit(moon.Mark, (1 - wave) * 0.9)
		end
		return nil
	end)
	return function()
		if cutAt then
			return
		end
		cutAt = age
		local center, side = frame.Position, frame.RightVector
		Slash.line(center - side * SIZE * 2.1, center + side * SIZE * 2.1, 3.6, LILAC, 0.34)
		Fx.bits(center, if Input.isTouch() then 7 else 14, {
			Colors = CHIPS,
			Glow = true,
			Speed = 26,
			Up = 16,
			Size = 0.8,
			Life = 0.7,
			Gravity = 40,
		})
		Audio.play("Cristal", from, 0.55, 0.8)
	end
end

-- La rodaja que vuela -------------------------------------------------------------------------------

local BODY: { Glow.Layer } = {
	{ Width = 1.05, Out = 0.13, Color = NIGHT, Clear = 0.42, Lit = 0.25 },
	{ Width = 0.74, Out = 0.06, Color = rgb(92, 22, 232), Clear = 0.12, Lit = 0.3 },
	{ Width = 0.42, Out = 0.01, Color = rgb(180, 98, 255), Clear = 0.04, Lit = 0.6 },
	{ Width = 0.19, Color = rgb(255, 240, 255), Clear = 0 },
}
local FIN: { Glow.Layer } = {
	{ Width = 0.6, Color = rgb(92, 22, 232), Clear = 0.35, Lit = 0.4 },
	{ Width = 0.16, Color = rgb(214, 160, 255), Clear = 0.1 },
}
local ARC = math.rad(172)

type Slice = { Holder: Part, Shape: Glow.Crescent, Light: PointLight? }
local slices: { [string]: { Slice } } = {}

local function slice(kind: string, layers: { Glow.Layer }): Slice
	slices[kind] = slices[kind] or {}
	local kept = table.remove(slices[kind])
	if kept then
		return kept
	end
	local holder = Make.part(Make.Folder, Vector3.one * 0.2, PARKED, LILAC, { Transparency = 1 })
	return {
		Holder = holder,
		Shape = Glow.crescent(holder, 8, ARC, layers),
		Light = if kind == "Body" then Make.light(holder, rgb(150, 80, 255), 30, 3) else nil,
	}
end

-- Quien la lanza la vería detrás de la luna, que está en medio: se dibuja como si estuviera justo delante de ella.
local function forward(what: Slice, studs: number)
	local count = what.Shape.Count
	for index, piece in what.Shape.Beams do
		piece.ZOffset = studs + math.ceil(index / count) * 0.04
	end
end

local function shine(what: Slice, amount: number)
	for _, piece in what.Shape.Beams do
		Glow.lit(piece, amount)
	end
	if what.Light then
		what.Light.Enabled = amount > 0.05
	end
end

local function drop(kind: string, what: Slice)
	shine(what, 0)
	what.Holder.CFrame = PARKED
	table.insert(slices[kind], what)
end

-- Lo que va dejando atrás: la misma rodaja, que se afila hasta desaparecer.
local function ghost(frame: CFrame, radius: number, near: number)
	local left = slice("Ghost", FIN)
	forward(left, near)
	left.Holder.CFrame = frame
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = age / 0.26
		if t >= 1 then
			drop("Ghost", left)
			return true
		end
		Glow.bend(left.Shape, radius * (1 - t * 0.12), -ARC / 2, ARC / 2, 1.1 * (1 - t))
		shine(left, 0.75 * (1 - t))
		return nil
	end)
end

local function burst(at: Vector3)
	local floor = floorUnder(at) or at - UP * 2
	-- Primero se encoge y luego revienta
	Fx.sphere(at, 6.5, 0.4, rgb(64, 14, 98), 0.1, 0.3)
	task.delay(0.09, function()
		Fx.sphere(at, 1, 8.5, BOLT, 0.34, 0.5)
		Fx.sphere(at, 0.6, 3.4, PALE, 0.2, 0.1)
		Fx.ring(floor + UP * 0.3, 2, 17, LILAC, 0.42, 2.6)
		Fx.bolt(floor, floor + UP * 34, PALE, 0.2, 0.8)
		Fx.bolt(floor, floor + UP * 34, BOLT, 0.3, 1.5)
		for index = 1, 4 do
			local angle = index / 4 * math.pi * 2 + math.random()
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (7 + math.random() * 4)
			Fx.bolt(at, floor + out, LILAC, 0.24, 0.4)
		end
		Fx.emit("Star", at, 12, LILAC, 1.5)
		Fx.emit("Dust", floor, 8, rgb(168, 130, 230), 2)
		Fx.bits(at, 10, { Colors = CHIPS, Glow = true, Speed = 34, Up = 30, Size = 0.7, Life = 0.8 })
		Audio.play("Explosion", at, 0.5, 1.35)
		Audio.play("Rayo", at, 0.55, 0.9)
		CameraController.shakeFrom(at, 0.4, 110)
	end)
end

export type Flight = {
	From: Vector3,
	Heading: Vector3,
	Speed: number,
	Range: number,
	Radius: number,
	Carry: Vector3,
	Own: boolean, -- ¿la lanza quien mira?
	Touch: ((views: { MonsterView.View }) -> ())?, -- quién la tiene encima en cada paso
}

-- Vuela recta, sube las cuestas, atraviesa a los bichos y revienta contra una pared o al final de su alcance.
function Moon.fly(flight: Flight)
	local radius, speed = flight.Radius, flight.Speed
	local touch = Input.isTouch()
	local body = slice("Body", if touch then table.move(BODY, 2, #BODY, 1, {}) else BODY)
	local fins = { slice("Fin", FIN), slice("Fin", FIN) }
	shine(body, 1)
	shine(fins[1], 0.9)
	shine(fins[2], 0.9)
	-- Detrás, por donde pasa, se abre el suelo; un instante después, de cada grieta sale un rayo
	local side = 1
	local scar = Slash.scar(VIOLET, PALE, 2.6, 1.25, function(spot, normal)
		Fx.emit("Dust", spot, 3, rgb(168, 130, 230), 1.5)
		if (spot - flight.From).Magnitude < 10 then
			return -- pegados a la cámara serían dos palos blancos
		end
		-- A un lado y a otro, como un pasillo: en fila india, quien la lanza solo vería uno
		side = -side
		local foot = spot + flight.Heading:Cross(UP).Unit * side * (2.4 + math.random() * 2.6)
		task.delay(0.07, function()
			local top = foot
				+ normal * (9 + math.random() * 7)
				+ Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 5
			Fx.bolt(foot, top, BOLT, 0.26, 0.4)
			Fx.bolt(foot, top, LILAC, 0.16, 0.16)
			Fx.bolt(spot, foot, BOLT, 0.2, 0.26)
			Fx.emit("Spark", foot, 4, LILAC)
		end)
	end)
	local position, heading = flight.From, flight.Heading
	local travelled, left, age = 0, 0, 0
	Fx.run(function(dt)
		age += dt
		local step = (heading * speed + flight.Carry) * dt
		local hit = Workspace:Raycast(position, step + heading * 2, SimWorld.groundParams)
		local stopped = false
		if hit then
			if hit.Normal.Y > 0.5 then
				-- Suelo: lo recorre por encima.
				local along = heading - hit.Normal * heading:Dot(hit.Normal)
				heading = if along.Magnitude > 0.05 then along.Unit else heading
				position = hit.Position + hit.Normal * 2.2
			else
				stopped = true
			end
		end
		position += (heading * speed + flight.Carry) * dt
		travelled += speed * dt
		if flight.Touch then
			flight.Touch(MonsterView.inRadius(position, radius * 0.8))
		end
		scar.Reach(position)
		if stopped or travelled >= flight.Range then
			scar.Close()
			drop("Body", body)
			drop("Fin", fins[1])
			drop("Fin", fins[2])
			burst(position)
			return true
		end
		local open = 1 - (1 - math.min(age / 0.12, 1)) ^ 2
		local size = radius * (0.6 + 0.5 * open)
		local frame = CFrame.lookAlong(position, heading)
			* A(0, 0, Moon.TILT)
			* A(LEAN, 0, 0)
			* CFrame.new(0, 0, size * 0.55)
		body.Holder.CFrame = frame
		Glow.bend(body.Shape, size, -ARC / 2, ARC / 2, 1 + 0.12 * math.sin(age * 60))
		local camera = Workspace.CurrentCamera
		local near = if flight.Own and camera
			then math.max((camera.CFrame.Position - position).Magnitude - 15, 0)
			else 0
		forward(body, near)
		-- Las dos aletas salen del mismo filo y se abren hacia atrás: le dan cuerpo, se mire desde donde se mire
		for index, fin in fins do
			local way = if index == 1 then 1 else -1
			fin.Holder.CFrame = frame * CFrame.new(0, 0, -size) * A(way * 0.5, 0, 0) * CFrame.new(0, 0, size)
			Glow.bend(fin.Shape, size, -ARC / 2, ARC / 2, 1)
			forward(fin, near)
		end
		left += dt
		if left > (if touch then 0.09 else 0.055) then
			left = 0
			ghost(frame, size, near)
			local off = frame.RightVector * (math.random() - 0.5) * radius * 1.8
			Fx.emit("Spark", position + off, 3, LILAC, 1.5)
		end
		return nil
	end)
end

return Moon
