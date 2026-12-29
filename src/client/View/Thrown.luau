--!strict
-- Lo que lanzan los bichos en parábola: boyas de cristal, telarañas, tomates... y lo que escupe el Tragamares. Avisa de dónde va a caer,
-- vuela hasta allí y hace lo suyo al llegar.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fx = require(script.Parent.Fx)

local rgb = Color3.fromRGB
local at, turn = CFrame.new, CFrame.Angles
local v3 = Vector3.new
local UP = Vector3.yAxis
local M = Enum.Material
local Block, Ball = Enum.PartType.Block, Enum.PartType.Ball

type Bit = { Size: Vector3, Offset: CFrame, Color: Color3, Material: Enum.Material, Shape: Enum.PartType? }
-- Land = qué hace al caer: "Splash", "Web", "Splat" (se aplasta), "Glass" (se hace añicos), "Crack" (se rompe en astillas), "Junk" (trozos
-- en la cubierta, chapuzón en el mar), "Louse" (cae de pie) o el estilo de su explosión.
type Look = { Bits: { Bit }, Land: string, Arc: number, Spin: number }

local Thrown = {}

local function one(
	shape: Enum.PartType,
	size: number,
	color: Color3,
	material: Enum.Material,
	land: string,
	arc: number?
): Look
	return {
		Bits = {
			{ Size = Vector3.one * size, Offset = CFrame.identity, Color = color, Material = material, Shape = shape },
		},
		Land = land,
		Arc = arc or 22,
		Spin = 1,
	}
end

local function bit(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): Bit
	return { Size = size, Offset = offset, Color = color, Material = material, Shape = shape }
end

local IRON, RUST = rgb(66, 68, 76), rgb(112, 78, 60)
local WOOD, PLANK = rgb(104, 74, 52), rgb(140, 104, 72)
local WALL, ROOF = rgb(188, 172, 146), rgb(126, 58, 46)
local WINE, GOLD = rgb(122, 50, 84), rgb(206, 158, 58)

-- Lo que tiran los chubasqueros: la boya de cristal de una red o, si quema, un farol de aceite.
local GLASS, OIL = rgb(74, 134, 132), rgb(196, 78, 22)
local FLOAT: Look = {
	Bits = {
		bit(Vector3.one * 2.3, CFrame.identity, GLASS, M.Glass, Ball),
		bit(v3(0.34, 2.4, 2.4), turn(0.3, 0, 0.5), rgb(168, 142, 102), M.Wood, Enum.PartType.Cylinder),
	},
	Land = "Glass",
	Arc = 22,
	Spin = 1,
}
local FIREPOT: Look = {
	Bits = {
		bit(v3(1, 2, 2), CFrame.identity, OIL, M.Neon, Enum.PartType.Cylinder),
		bit(v3(2.2, 1.7, 1.7), CFrame.identity, IRON, M.Metal, Enum.PartType.Cylinder),
	},
	Land = "Glass",
	Arc = 22,
	Spin = 1,
}
local LOOKS: { [string]: Look } = {
	Water = one(Ball, 3.4, rgb(104, 160, 190), M.Glass, "Splash"),
	Web = one(Block, 2.8, rgb(206, 210, 216), M.Fabric, "Web"),
	Ball = one(Ball, 3.2, rgb(48, 48, 54), M.Metal, "Fire", 30),
	Tomato = one(Ball, 2.4, rgb(172, 48, 38), M.SmoothPlastic, "Splat"),
	Ember = one(Block, 2.6, rgb(196, 78, 24), M.Neon, "Fire", 2),
	-- Una nasa de Cap'n Crabtree
	Pot = {
		Bits = {
			bit(v3(4.6, 0.6, 4.6), at(0, -1.6, 0), WOOD, M.WoodPlanks),
			bit(v3(4.4, 0.6, 4.4), at(0, 1.6, 0), PLANK, M.WoodPlanks),
			bit(v3(4.6, 0.7, 0.4), at(0, 0, 2.1), PLANK, M.WoodPlanks),
			bit(v3(4.6, 0.7, 0.4), at(0, 0, -2.1), PLANK, M.WoodPlanks),
			bit(v3(0.4, 0.7, 4.6), at(2.1, 0, 0), PLANK, M.WoodPlanks),
			bit(v3(0.4, 0.7, 4.6), at(-2.1, 0, 0), PLANK, M.WoodPlanks),
			bit(v3(3.4, 3.2, 3.4), CFrame.identity, rgb(168, 142, 102), M.Fabric),
		},
		Land = "Crack",
		Arc = 26,
		Spin = 0.5,
	},
	-- Del estómago del Tragamares
	Anchor = {
		Bits = {
			bit(v3(1.5, 9, 1.5), CFrame.identity, IRON, M.Metal),
			bit(v3(5.4, 1.2, 1.2), at(0, 3.4, 0), RUST, M.CorrodedMetal),
			bit(v3(4.6, 1.5, 1.5), at(-1.9, -4, 0) * turn(0, 0, -0.5), IRON, M.Metal),
			bit(v3(4.6, 1.5, 1.5), at(1.9, -4, 0) * turn(0, 0, 0.5), IRON, M.Metal),
		},
		Land = "Junk",
		Arc = 44,
		Spin = 0.6,
	},
	Barrel = {
		Bits = {
			bit(v3(4.2, 5.6, 4.2), CFrame.identity, WOOD, M.WoodPlanks),
			bit(v3(4.2, 5.4, 4.2), turn(0, math.pi / 4, 0), PLANK, M.WoodPlanks),
			bit(v3(4.7, 0.6, 4.7), at(0, 1.5, 0), RUST, M.CorrodedMetal),
			bit(v3(4.7, 0.6, 4.7), at(0, -1.5, 0), RUST, M.CorrodedMetal),
		},
		Land = "Junk",
		Arc = 44,
		Spin = 0.8,
	},
	Crate = {
		Bits = {
			bit(v3(5, 5, 5), CFrame.identity, PLANK, M.WoodPlanks),
			bit(v3(5.4, 1, 5.4), at(0, 2.1, 0), WOOD, M.Wood),
			bit(v3(5.4, 1, 5.4), at(0, -2.1, 0), WOOD, M.Wood),
		},
		Land = "Junk",
		Arc = 44,
		Spin = 0.7,
	},
	-- Media casa, con la luz todavía encendida
	House = {
		Bits = {
			bit(v3(17, 11, 13), CFrame.identity, WALL, M.WoodPlanks),
			bit(v3(12, 1.5, 15.4), at(-4.6, 7.8, 0) * turn(0, 0, 0.66), ROOF, M.Slate),
			bit(v3(12, 1.5, 15.4), at(4.6, 7.8, 0) * turn(0, 0, -0.66), rgb(110, 48, 40), M.Slate),
			bit(v3(3.6, 7, 0.5), at(-3.4, -2, -6.7), WOOD, M.Wood),
			bit(v3(3.8, 3.8, 0.5), at(3.8, 0.4, -6.7), rgb(186, 124, 46), M.Neon),
			bit(v3(2.4, 7, 2.4), at(5, 10, 3), rgb(120, 116, 112), M.Slate),
			bit(v3(6, 1, 5), at(8, -5.4, 1) * turn(0, 0.4, 0.3), PLANK, M.WoodPlanks),
		},
		Land = "Junk",
		Arc = 58,
		Spin = 0.32,
	},
	-- Un piojito con ganas de abordaje
	Louse = {
		Bits = {
			bit(v3(3, 2, 3.6), CFrame.identity, WINE, M.Leather),
			bit(v3(2.2, 1.7, 1.6), at(0, 0.4, -2), rgb(92, 40, 66), M.Leather),
			bit(v3(1.6, 0.7, 1.4), at(0, 1.6, -2), GOLD, M.Metal),
		},
		Land = "Louse",
		Arc = 40,
		Spin = 0.8,
	},
}

local function boat(): BasePart?
	local _, root = SimWorld.getBoat()
	return root
end

-- ¿Cae encima del barco?
local function overDeck(point: Vector3): boolean
	local root = boat()
	if not root then
		return false
	end
	local spot = root.CFrame:PointToObjectSpace(point)
	return math.abs(spot.X) < 24 and math.abs(spot.Z) < 67
end

local function junk(look: Look, target: Vector3, radius: number)
	local tones: { Color3 } = {}
	for _, item in look.Bits do
		table.insert(tones, item.Color)
	end
	local big = radius > 16
	if overDeck(target) then
		Fx.explosion(target + UP, radius * 0.6, "Slam")
		Audio.play("Astillas", target)
	else
		Fx.splash(v3(target.X, 0.4, target.Z), if big then 6 else 3)
	end
	Fx.bits(
		target + UP * 2,
		if big then 26 else 10,
		{ Colors = tones, Speed = 34, Up = 42, Size = if big then 2.6 else 1.3, Life = 1.2 }
	)
	if big then
		Audio.play("Desplome", target)
		CameraController.shakeFrom(target, 0.8, 280)
	end
end

local function land(look: Look, target: Vector3, radius: number, burn: boolean)
	local style, color = look.Land, look.Bits[1].Color
	if style == "Splash" then
		Fx.splash(target + UP * 0.5, radius / 8)
	elseif style == "Splat" then
		Fx.bits(target + UP, 9, { Colors = { color, rgb(120, 30, 26) }, Speed = 18, Up = 16, Size = 0.8, Life = 0.6 })
		Fx.ring(target + UP * 0.4, 1, radius, color, 0.3, 2)
		Audio.play("Pop", target, 0.9, 0.6)
	elseif style == "Web" then
		Fx.web(target, radius, 1.3)
		Audio.play("Pop", target, 1, 0.7)
	elseif style == "Junk" then
		junk(look, target, radius)
	elseif style == "Crack" then
		Fx.explosion(target + UP, radius * 0.7, "Slam")
		Fx.bits(
			target + UP,
			9,
			{ Colors = { WOOD, PLANK, rgb(168, 142, 102) }, Speed = 24, Up = 28, Size = 1.1, Life = 0.9 }
		)
		Audio.play("Astillas", target, 0.8, 1.3)
	elseif style == "Louse" then
		Fx.emit("Dust", target, 6, nil, 1.6)
		Audio.play("Piojito", target)
	elseif style == "Glass" then
		Fx.explosion(target + UP, radius * 0.75, if burn then "Ember" else "Slam")
		Fx.bits(target + UP, 8, { Colors = { color, rgb(196, 220, 216) }, Speed = 22, Up = 26, Size = 0.7 })
		Audio.play("Cristal", target, 0.6, 1.2)
	else
		Fx.explosion(target + UP, radius * 0.8, style)
	end
end

function Thrown.play(
	from: Vector3,
	spot: Vector3,
	flight: number,
	radius: number,
	burn: boolean,
	onBoat: boolean,
	kind: string?
)
	Fx.warnCircle(spot, radius, flight, onBoat)
	local look = if kind then LOOKS[kind] or FLOAT elseif burn then FIREPOT else FLOAT
	local parts: { Part } = {}
	for index, item in look.Bits do
		local part = Fx.take(item.Shape or Block, item.Color, item.Material, 0)
		part.Size = item.Size
		parts[index] = part
	end
	local age = 0
	Fx.run(function(dt)
		age += dt
		local t = math.min(age / flight, 1)
		local target = spot
		if onBoat then
			local root = boat()
			target = if root then root.CFrame:PointToWorldSpace(spot) else spot
		end
		if t >= 1 then
			for _, part in parts do
				Fx.give(part)
			end
			land(look, target, radius, burn)
			return true
		end
		local position = from:Lerp(target, t) + UP * math.sin(t * math.pi) * look.Arc
		local frame = at(position) * turn(age * 9 * look.Spin, age * 5 * look.Spin, 0)
		for index, part in parts do
			part.CFrame = frame * look.Bits[index].Offset
		end
		return nil
	end)
end

return Thrown
