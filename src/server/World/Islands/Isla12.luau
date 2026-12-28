--!strict
-- Isla 12, un volcán convertido en taller: la playa, una meseta y, arriba del todo, La Fragua de Forjamares, con su yunque
-- (dónde va lo dice BossConfig). Se sube por yunques gigantes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop

local C = Build.Colors
local rgb = Color3.fromRGB
local at = Vector2.new
local M = Enum.Material

local BEACH, TERRACE = 6, 36
local LAIR: Common.Lair = { At = at(50, -26), Floor = 76, Rim = 85, Bowl = 72, In = 82, Out = 94, Cone = 116 }
local MESA = { At = at(-94, 92), Radius = 46, Top = TERRACE }
local STAIRS_FROM, STAIRS_TO = at(-200, 128), at(-134, 106)
local CLIMB = { { 2.36, 132, 46 }, { 2.12, 127, 57 }, { 1.88, 122, 68 }, { 1.64, 115, 79 }, { 1.4, 101, 89 } }
local IRON, EMBER = rgb(70, 70, 78), rgb(188, 74, 26)
local ROCK = rgb(74, 66, 74)

local Island: Common.Island = {} :: any

Island.Top = 94

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 27, 169.2)
		local bumps = Common.noise(x, z, 0.032, 59)
		h += bumps * 2.4 * T.smooth(edge / 50)
		local cliff
		h, cliff = Common.mesa(h, x, z, MESA.At, MESA.Radius, MESA.Top + bumps * 1.4)
		local d
		h, d = Common.lair(h, x, z, LAIR, bumps * 2)
		h = Common.pierGround(stop, x, z, h)
		if d < LAIR.Bowl then
			return h, M.Slate
		elseif d < LAIR.Cone + 2 then
			return h, M.Basalt
		elseif cliff then
			return h, M.Rock
		elseif edge < 30 then
			return h, M.Sand
		end
		return h, if bumps > -0.05 then M.Basalt else M.Ground
	end
end

-- Yunque (4 piezas): `top` = el centro de la cara de arriba, con el cuerno hacia -Z.
local function anvil(parent: Instance, top: CFrame, scale: number)
	local function piece(size: Vector3, spot: Vector3, shape: Enum.PartType?, turn: CFrame?)
		Build.part(
			parent,
			size * scale,
			top * CFrame.new(spot * scale) * (turn or CFrame.identity),
			IRON,
			{ Material = M.Metal, Shape = shape, CastShadow = true }
		)
	end
	piece(Vector3.new(7, 2.6, 13), Vector3.new(0, -1.3, 0))
	piece(Vector3.new(6, 2.4, 6), Vector3.new(0, -1.2, -9.4), Enum.PartType.Wedge, CFrame.Angles(0, 0, math.pi))
	piece(Vector3.new(4.4, 3.4, 7), Vector3.new(0, -4.2, 0.4))
	piece(Vector3.new(8, 2, 10), Vector3.new(0, -6.8, 0.4))
end

function Island.decorate(stop: Stop, folder: Folder, _refs: Common.Refs)
	local function spot(point: Vector2, lift: number?): Vector3
		return Common.spot(stop, point.X, point.Y, lift)
	end
	local avoid: { Kit.Zone } = { { X = LAIR.At.X, Z = LAIR.At.Y, R = LAIR.Cone + 14 } }
	local function keep(point: Vector2, radius: number)
		table.insert(avoid, { X = point.X, Z = point.Y, R = radius })
	end

	-- La fragua: el yunque y, alrededor, hornos encendidos
	local home = stop.Center + Vector3.new(LAIR.At.X, LAIR.Floor, LAIR.At.Y)
	local forge = Build.model(folder, "Fragua")
	anvil(
		forge,
		CFrame.new(home + BossConfig.forjamares.Anvil + Vector3.new(0, 7, 0)) * CFrame.Angles(0, math.pi / 2, 0),
		0.92
	)
	for index = 0, 5 do
		local angle = (index + 0.5) / 6 * math.pi * 2
		local foot =
			Common.facing(home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 78 + Vector3.new(0, 3, 0), home)
		Build.part(
			forge,
			Vector3.new(17, 20, 9),
			foot * CFrame.new(0, 6, 0),
			ROCK,
			{ Material = M.Cobblestone, CastShadow = true }
		)
		Build.part(
			forge,
			Vector3.new(9, 8, 1),
			foot * CFrame.new(0, 3.6, -4.4),
			EMBER,
			{ Material = M.Neon, CanCollide = false, CastShadow = false }
		)
		local stack = Build.post(
			forge,
			6,
			26,
			foot * CFrame.new(0, 14, 1),
			ROCK:Lerp(C.StoneDark, 0.3),
			{ Material = M.Cobblestone }
		)
		if index % 2 == 0 then
			Kit.smoke(stack, 7, rgb(70, 66, 72))
		end
	end

	Common.climb(stop, folder, LAIR, CLIMB, avoid, function(frame, drop, index)
		anvil(folder, frame * CFrame.Angles(0, if index % 2 == 0 then 0 else math.pi / 2, 0), 1.7)
		if drop > 13 then
			Build.post(folder, 9, drop - 12, frame * CFrame.new(0, -drop, 0), ROCK, { Material = M.Slate })
		end
	end)
	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
	end
	for _, pool in { { -56, -168, 15 }, { 196, 96, 17 }, { 60, 190, 14 }, { -180, -70, 13 } } do
		local point = at(pool[1], pool[2])
		Kit.lavaPool(folder, spot(point), pool[3])
		keep(point, pool[3] + 8)
	end

	Common.plant(
		stop,
		folder,
		127,
		46,
		27,
		Common.busy(stop, avoid),
		{ Palm = 0.06, Tree = 0.04, Bush = 0.1, Dead = 0.36, Rock = ROCK }
	)
end

return Island
