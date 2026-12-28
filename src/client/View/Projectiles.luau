--!strict
-- Proyectiles de los jugadores: arpones, patos bomba, la luna de la espada morada y el Fénix de la de fuego. Cada
-- cliente simula los suyos y avisa al servidor de a quién le dieron; los de los demás son solo decoración.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local MonsterView = require(script.Parent.MonsterView)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local WEDGE = { Shape = Enum.PartType.Wedge } :: Make.Look
local IRON = { Material = Enum.Material.Metal } :: Make.Look

export type OnHit = (position: Vector3, monster: MonsterView.View?) -> ()

local Projectiles = {}

type Shape = { Model: Model, Parts: { BasePart }, Offsets: { CFrame } }

local function finish(model: Model): Shape
	local parts: { BasePart }, offsets: { CFrame } = {}, {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(parts, part)
			table.insert(offsets, part.CFrame)
		end
	end
	model.Parent = Make.Folder
	return { Model = model, Parts = parts, Offsets = offsets }
end

local function place(shape: Shape, frame: CFrame)
	local frames = table.create(#shape.Parts) :: { CFrame }
	for index, offset in shape.Offsets do
		frames[index] = frame * offset
	end
	Workspace:BulkMoveTo(shape.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function harpoonShape(): Shape
	local model = Instance.new("Model")
	local steel = rgb(122, 130, 138)
	Make.part(model, Vector3.new(0.24, 0.24, 3.4), CFrame.new(0, 0, 0.8), rgb(116, 84, 62), {
		Material = Enum.Material.Wood,
	})
	Make.part(model, Vector3.new(0.16, 0.95, 1), CFrame.new(0, 0, -1.2) * CFrame.Angles(math.pi / 4, 0, 0), steel, IRON)
	Make.part(model, Vector3.new(0.95, 0.16, 1), CFrame.new(0, 0, -1.2) * CFrame.Angles(0, math.pi / 4, 0), steel, IRON)
	-- El cartucho de pólvora que lo hace reventar
	Make.part(model, Vector3.new(0.6, 0.6, 0.8), CFrame.new(0, 0, -0.2), rgb(150, 46, 42), IRON)
	Make.part(model, Vector3.new(0.66, 0.66, 0.18), CFrame.new(0, 0, 0.1), rgb(196, 78, 22), {
		Material = Enum.Material.Neon,
	})
	return finish(model)
end

local function duckShape(): Shape
	local model = Instance.new("Model")
	local A = CFrame.Angles
	local yellow, wing = rgb(226, 184, 58), rgb(206, 150, 52)
	-- El mismo pato de goma que el del lobby y el del barco, en pequeño.
	Make.part(model, Vector3.new(1.7, 1.1, 1.9), CFrame.new(0, -0.1, 0.2), yellow, { Shadow = true })
	Make.part(model, Vector3.new(1.7, 1.1, 0.6), CFrame.new(0, -0.1, -1.05) * A(0, 0, math.pi), yellow, WEDGE)
	Make.part(model, Vector3.new(1, 0.7, 0.8), CFrame.new(0, 0.5, 1.4) * A(-0.5, math.pi, 0), yellow, WEDGE)
	Make.part(model, Vector3.new(1.15, 1.15, 1.1), CFrame.new(0, 1, -0.5), yellow)
	Make.part(model, Vector3.new(0.76, 0.2, 0.6), CFrame.new(0, 0.86, -1.3), rgb(196, 112, 50))
	for _, side in { -1, 1 } do
		Make.part(model, Vector3.new(0.22, 0.3, 0.08), CFrame.new(side * 0.34, 1.2, -1.06), rgb(30, 30, 40))
		Make.part(model, Vector3.new(0.2, 0.7, 1.3), CFrame.new(side * 0.92, 0, 0.3) * A(math.pi, 0, 0), wing, WEDGE)
	end
	Make.part(model, Vector3.new(0.12, 0.6, 0.12), CFrame.new(0, 1.8, -0.5) * A(0, 0, 0.2), rgb(190, 176, 146))
	local spark =
		Make.part(model, Vector3.one * 0.34, CFrame.new(-0.06, 2.14, -0.5) * A(0.8, 0, 0.8), rgb(206, 88, 26), {
			Material = Enum.Material.Neon,
		})
	spark.Name = "Mecha"
	return finish(model)
end

-- Arpón: recto y rapidísimo.
function Projectiles.harpoon(
	from: Vector3,
	direction: Vector3,
	speed: number,
	range: number,
	carry: Vector3,
	assist: number,
	onHit: OnHit?
)
	local shape = harpoonShape()
	local position, travelled, foam = from, 0, 0
	local velocity = direction * speed + carry
	place(shape, CFrame.lookAlong(position, direction))
	Fx.run(function(dt)
		velocity -= UP * 9 * dt
		local step = velocity * dt
		local heading = step.Unit
		local length = step.Magnitude
		local wall = Workspace:Raycast(position, step, SimWorld.groundParams)
		local reach = if wall then wall.Distance else length
		local struck = MonsterView.raycast(position, heading, reach, 0.7 + assist * 0.6)
		local ended: Vector3? = nil
		if struck then
			ended = struck.Point
		elseif wall then
			ended = wall.Position
		elseif position.Y < -1 then
			ended = position
		end
		if ended or travelled > range then
			shape.Model:Destroy()
			if onHit then
				onHit(ended or position, if struck then struck.View else nil)
			end
			return true
		end
		position += step
		travelled += length
		foam += dt
		if foam > 0.02 then
			foam = 0
			Fx.emit("Dust", position - heading * 2, 1)
		end
		place(shape, CFrame.lookAlong(position, heading) * CFrame.Angles(0, 0, travelled * 0.06))
		return nil
	end)
end

-- Media luna de energía: dos arcos de piezas angulosas, uno claro y otro oscuro detrás.
local function moonShape(radius: number, color: Color3, core: Color3): Shape
	local model = Instance.new("Model")
	local count = 9
	for layer, tone in { core, color } do
		local reach = radius * (if layer == 1 then 1 else 0.86)
		for index = 1, count do
			local alpha = (index - 0.5) / count
			local angle = (alpha - 0.5) * math.rad(150)
			local thick = math.sin(alpha * math.pi) * radius * (if layer == 1 then 0.16 else 0.36) + 0.12
			Make.part(
				model,
				Vector3.new(reach * math.rad(150) / count * 1.12, if layer == 1 then 0.34 else 0.2, thick),
				CFrame.Angles(0, -angle, 0) * CFrame.new(0, 0, -reach),
				tone,
				{ Material = Enum.Material.Neon, Transparency = if layer == 1 then 0.05 else 0.35 }
			)
		end
	end
	return finish(model)
end

-- La luna: vuela recta, sube las cuestas, atraviesa a los bichos y se deshace contra una pared o al final
-- de su alcance. `onTouch` recibe en cada paso a quienes tiene encima.
function Projectiles.moon(
	from: Vector3,
	direction: Vector3,
	speed: number,
	range: number,
	radius: number,
	carry: Vector3,
	tilt: number,
	onTouch: (({ MonsterView.View }) -> ())?
)
	local color, core = rgb(92, 26, 196), rgb(168, 110, 255)
	local shape = moonShape(radius, color, core)
	local position, travelled, sparks = from, 0, 0
	local heading = direction
	Fx.run(function(dt)
		local step = (heading * speed + carry) * dt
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
		position += heading * speed * dt + carry * dt
		travelled += speed * dt
		if onTouch then
			onTouch(MonsterView.inRadius(position, radius * 0.8))
		end
		local left = 1 - travelled / range
		if stopped or left <= 0 then
			Fx.emit("Star", position, 10, core)
			Fx.emit("Spark", position, 8, core, 1.5)
			shape.Model:Destroy()
			return true
		end
		sparks += dt
		if sparks > 0.03 then
			sparks = 0
			Fx.emit("Spark", position - heading * radius * 0.5, 2, core)
		end
		local grow = math.min(travelled / 10, 1) * 0.6 + 0.4
		place(
			shape,
			CFrame.lookAlong(position, heading) * CFrame.Angles(0, 0, tilt) * CFrame.new(0, 0, radius * (1.7 - grow))
		)
		if left < 0.25 then
			for _, part in shape.Parts do
				part.Transparency = math.max(part.Transparency, 1 - left * 3.4)
			end
		end
		return nil
	end)
end

-- El Fénix: cuerpo, cresta, dos alas de dos tramos que baten y una cola de tres plumas.
type Feather = { Part: BasePart, Offset: CFrame, Joint: number, Side: number }
local BODY, WING, TIP, TAIL = 0, 1, 2, 3 -- de qué cuelga cada pieza

local function phoenixShape(size: number): (Model, { Feather })
	local model = Instance.new("Model")
	local core, flame, dark = rgb(232, 150, 44), rgb(206, 84, 10), rgb(158, 34, 6)
	local GLOW = { Material = Enum.Material.Neon } :: Make.Look
	local POINT = { Material = Enum.Material.Neon, Shape = Enum.PartType.Wedge } :: Make.Look
	local A = CFrame.Angles
	local feathers: { Feather } = {}
	local function add(joint: number, side: number, shape: Vector3, at: CFrame, color: Color3, look: Make.Look?)
		table.insert(feathers, {
			Part = Make.part(model, shape * size, CFrame.new(0, -500, 0), color, look or GLOW),
			Offset = CFrame.new(at.Position * size) * at.Rotation,
			Joint = joint,
			Side = side,
		})
	end
	add(BODY, 0, Vector3.new(1.5, 1.4, 4), CFrame.identity, core)
	add(BODY, 0, Vector3.new(1.1, 1.1, 1.5), CFrame.new(0, 0.55, -2.6), core)
	add(BODY, 0, Vector3.new(0.5, 0.6, 1.3), CFrame.new(0, 0.45, -3.9), flame, POINT)
	for index = 0, 1 do
		add(BODY, 0, Vector3.new(0.22, 1.1, 1.4), CFrame.new(0, 1.3, -2.4 + index) * A(0.5, 0, 0), flame, POINT)
	end
	for _, side in { -1, 1 } do
		add(WING, side, Vector3.new(3.8, 0.3, 2.9), CFrame.new(side * 1.9, 0, 0), flame)
		add(WING, side, Vector3.new(3.4, 0.2, 1.4), CFrame.new(side * 2, -0.05, 1.9), dark)
		add(TIP, side, Vector3.new(3.6, 0.24, 2), CFrame.new(side * 1.8, 0, -0.2), flame)
		for index = 0, 2 do
			local spread = A(0, side * (0.1 + index * 0.18), 0)
			local at = Vector3.new(side * (0.9 + index * 1.15), -0.04, 1.7 - index * 0.3)
			add(TIP, side, Vector3.new(0.85, 0.16, 2.7 - index * 0.4), CFrame.new(at) * spread, dark)
		end
	end
	for side = -1, 1 do
		local long = 4.8 - math.abs(side)
		add(TAIL, side, Vector3.new(0.75, 0.18, long), CFrame.new(0, 0, long / 2), if side == 0 then flame else dark)
	end
	model.Parent = Make.Folder
	return model, feathers
end

local function beat(feathers: { Feather }, frame: CFrame, size: number, age: number)
	local flap = math.sin(age * 17) * 0.55 + 0.12
	local parts, frames = table.create(#feathers) :: { BasePart }, table.create(#feathers) :: { CFrame }
	for index, feather in feathers do
		local side = feather.Side
		local joint = frame
		if feather.Joint == WING or feather.Joint == TIP then
			joint *= CFrame.new(side * 0.7 * size, 0.35 * size, -0.5 * size) * CFrame.Angles(0, 0, side * flap)
			if feather.Joint == TIP then
				joint *= CFrame.new(side * 3.8 * size, 0, 0) * CFrame.Angles(0, 0, side * flap * 0.8)
			end
		elseif feather.Joint == TAIL then
			joint *= CFrame.new(0, 0.1 * size, 2 * size) * CFrame.Angles(
				math.sin(age * 11 + side) * 0.14,
				side * 0.26,
				0
			)
		end
		parts[index], frames[index] = feather.Part, joint * feather.Offset
	end
	Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

export type Flight = {
	From: Vector3,
	Heading: Vector3,
	Speed: number,
	Range: number,
	Radius: number,
	Carry: Vector3,
	Home: () -> Vector3?, -- a dónde vuelve (nil = quien lo lanzó ya no está)
	Touch: ((views: { MonsterView.View }, back: boolean) -> ())?, -- quién lo tiene encima en cada paso
}

function Projectiles.phoenix(flight: Flight)
	local size = flight.Radius / 8
	local model, feathers = phoenixShape(size)
	Make.light(feathers[1].Part, rgb(255, 130, 40), 26, 2)
	local position, heading = flight.From, flight.Heading
	local age, travelled, fire, bank = 0, 0, 0, 0
	local turned: number? = nil -- cuándo dio la vuelta
	Fx.run(function(dt)
		dt = math.min(dt, 1 / 20)
		age += dt
		local ended = false
		if not turned then
			local step = (heading * flight.Speed + flight.Carry) * dt
			local hit = Workspace:Raycast(position, step + heading * 2, SimWorld.groundParams)
			if hit and hit.Normal.Y > 0.5 then
				-- Suelo: lo recorre por encima.
				local along = heading - hit.Normal * heading:Dot(hit.Normal)
				heading = if along.Magnitude > 0.05 then along.Unit else heading
				position = hit.Position + hit.Normal * 2.4
			end
			position += step
			travelled += flight.Speed * dt
			if travelled >= flight.Range or (hit and hit.Normal.Y <= 0.5) then
				turned = age
				Audio.play("Llamarada", position, 0.8, 1.1)
			end
		else
			local goal = flight.Home()
			local since = age - turned
			local offset = if goal then goal - position else Vector3.zero
			local speed = flight.Speed * (1 + since * 0.6)
			if offset.Magnitude <= math.max(4, speed * dt * 1.5) or since > 3 then
				ended = true
			else
				-- Gira en redondo, cada vez más cerrado: así siempre acaba llegando.
				local want = offset.Unit
				local angle = math.acos(math.clamp(heading:Dot(want), -1, 1))
				local axis = heading:Cross(want)
				axis = if axis.Magnitude > 0.02 then axis.Unit else UP
				local turn = math.min(angle, (5 + since * 14) * dt)
				heading = CFrame.fromAxisAngle(axis, turn):VectorToWorldSpace(heading).Unit
				bank += (math.clamp(turn / dt * 0.16, 0, 1) * math.sign(axis.Y) - bank) * math.min(dt * 10, 1)
				position += heading * speed * dt
			end
		end
		if flight.Touch then
			local near = MonsterView.inRadius(position, flight.Radius * 0.8)
			if #near > 0 then
				flight.Touch(near, turned ~= nil)
			end
		end
		if ended then
			Fx.emit("Fire", position, 14, nil, 1.5)
			Fx.emit("Spark", position, 10, nil, 1.5)
			model:Destroy()
			return true
		end
		fire += dt
		if fire > 0.025 then
			fire = 0
			local side = CFrame.lookAlong(position, heading).RightVector * (math.random() - 0.5) * flight.Radius * 1.5
			Fx.emit("Fire", position - heading * 2.5, 2, nil, 1.5)
			Fx.emit("Fire", position + side - heading, 1)
		end
		local grow = 0.35 + math.min(age / 0.18, 1) * 0.65
		beat(feathers, CFrame.lookAlong(position, heading) * CFrame.Angles(0, 0, bank), size * grow, age)
		return nil
	end)
end

-- Pato: rebota, gira, hace cuac y revienta.
function Projectiles.duck(from: Vector3, velocity: Vector3, onHit: OnHit?)
	local shape = duckShape()
	local position, age, spin = from, 0, 0
	local bounces = 0
	local fuse = 2.1
	Audio.play("Pato", from)
	Fx.run(function(dt)
		dt = math.min(dt, 1 / 20)
		age += dt
		velocity -= UP * 105 * dt
		local step = velocity * dt
		local hit = Workspace:Raycast(position, step + step.Unit * 0.9, SimWorld.groundParams)
		if hit then
			position = hit.Position + hit.Normal * 0.95
			local into = velocity:Dot(hit.Normal)
			velocity = (velocity - hit.Normal * into * 1.68) * 0.86
			if math.abs(into) > 9 then
				bounces += 1
				Audio.play("Pato", position, 0.9, 1 + bounces * 0.09)
				Fx.emit("Dust", position, 4)
			end
		elseif position.Y < 0.5 and velocity.Y < 0 then
			-- Es de hule: también rebota en el agua.
			position = Vector3.new(position.X, 0.5, position.Z)
			velocity = Vector3.new(velocity.X * 0.85, -velocity.Y * 0.6, velocity.Z * 0.85)
			if velocity.Y > 8 then
				Fx.splash(position, 0.35)
				Audio.play("Pato", position, 0.9, 1.2)
			end
		else
			position += step
		end
		spin += dt * (7 + velocity.Magnitude * 0.09)
		local touched: MonsterView.View? = nil
		if age > 0.05 then
			touched = MonsterView.inRadius(position, 1.6)[1]
		end
		if touched or age >= fuse then
			shape.Model:Destroy()
			if onHit then
				onHit(position, touched)
			end
			return true
		end
		local flat = Vector3.new(velocity.X, 0, velocity.Z)
		local facing = if flat.Magnitude > 0.5 then flat.Unit else Vector3.zAxis
		local blink = 1 + math.max(age - fuse * 0.6, 0) * 0.35 * math.abs(math.sin(age * 30))
		place(shape, CFrame.lookAlong(position, facing) * CFrame.Angles(-spin, 0, 0) * CFrame.new(0, blink - 1, 0))
		return nil
	end)
end

return Projectiles
