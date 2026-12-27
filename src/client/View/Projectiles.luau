--!strict
-- Proyectiles de los jugadores: arpones y patos bomba. Cada cliente simula los suyos y avisa al
-- servidor dónde explotaron; los de los demás son solo decoración.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local MonsterView = require(script.Parent.MonsterView)

local rgb = Color3.fromRGB
local UP = Vector3.yAxis
local BALL = { Shape = Enum.PartType.Ball } :: Make.Look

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
	Make.part(model, Vector3.new(0.24, 0.24, 3.4), CFrame.new(0, 0, 0.8), rgb(196, 130, 78))
	Make.part(
		model,
		Vector3.new(0.16, 0.95, 1),
		CFrame.new(0, 0, -1.2) * CFrame.Angles(math.pi / 4, 0, 0),
		rgb(255, 92, 92)
	)
	Make.part(
		model,
		Vector3.new(0.95, 0.16, 1),
		CFrame.new(0, 0, -1.2) * CFrame.Angles(0, math.pi / 4, 0),
		rgb(255, 92, 92)
	)
	Make.part(
		model,
		Vector3.one * 0.7,
		CFrame.new(0, 0, -0.3),
		rgb(255, 230, 120),
		{ Shape = Enum.PartType.Ball, Material = Enum.Material.Neon }
	)
	return finish(model)
end

local function duckShape(): Shape
	local model = Instance.new("Model")
	local yellow = rgb(255, 222, 70)
	Make.part(model, Vector3.new(1.9, 1.5, 2.3), CFrame.new(0, 0, 0.1), yellow, { Ellipsoid = true, Shadow = true })
	Make.part(model, Vector3.one * 1.35, CFrame.new(0, 1, -0.6), yellow, BALL)
	Make.part(model, Vector3.new(0.7, 0.26, 0.6), CFrame.new(0, 0.9, -1.4), rgb(255, 140, 40))
	for _, side in { -1, 1 } do
		Make.part(model, Vector3.one * 0.26, CFrame.new(side * 0.36, 1.2, -1.12), rgb(30, 30, 50), BALL)
		Make.part(
			model,
			Vector3.new(0.3, 0.8, 1.2),
			CFrame.new(side * 0.95, 0.1, 0.2) * CFrame.Angles(0.3, 0, 0),
			rgb(255, 200, 40),
			{ Ellipsoid = true }
		)
	end
	Make.part(model, Vector3.new(0.14, 0.6, 0.14), CFrame.new(0, 1.9, -0.5), rgb(255, 255, 255))
	local spark = Make.part(model, Vector3.one * 0.36, CFrame.new(0, 2.25, -0.5), rgb(255, 120, 40), {
		Shape = Enum.PartType.Ball,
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
