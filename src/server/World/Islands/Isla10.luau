--!strict
-- Isla 10, un circo abandonado: la playa, una meseta y La Carpa, a rayas, donde actúa El Gran Pulpini. Se sube por una
-- escalera de cartas gigantes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local TAU = math.pi * 2

local BEACH, TERRACE = 6, 32
local LAIR: Common.Lair = { At = at(46, -20), Floor = 42, Rim = 50, Bowl = 66, In = 74, Out = 88, Cone = 104 }
local MESA = { At = at(-84, -146), Radius = 44, Top = TERRACE }
local STAIRS_FROM, STAIRS_TO = at(-188, -104), at(-126, -130)
local CLIMB = { { 2.2, 132, 16 }, { 2.42, 126, 26 }, { 2.64, 118, 36 }, { 2.86, 110, 46 }, { 3.08, 98, 55 } }
local RED, CREAM = rgb(132, 42, 48), rgb(202, 190, 162)
local ROCK = rgb(110, 98, 116)
local POLES, POLE_REACH, POLE_TOP = 12, 63, 27

local Island: Common.Island = {} :: any

Island.Top = 58

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 27, 143.9)
		local bumps = Common.noise(x, z, 0.031, 47)
		h += bumps * 2.4 * T.smooth(edge / 50)
		local cliff
		h, cliff = Common.mesa(h, x, z, MESA.At, MESA.Radius, MESA.Top + bumps * 1.4)
		local d
		h, d = Common.lair(h, x, z, LAIR, bumps * 1.6)
		h = Common.pierGround(stop, x, z, h)
		if d < LAIR.Bowl then
			return h, M.Sandstone
		elseif d < LAIR.Cone + 2 or cliff then
			return h, M.Rock
		elseif edge < 32 then
			return h, M.Sand
		end
		return h, M.Grass
	end
end

function Island.decorate(stop: Stop, folder: Folder, _refs: Common.Refs)
	local function spot(point: Vector2, lift: number?): Vector3
		return Common.spot(stop, point.X, point.Y, lift)
	end
	local avoid: { Kit.Zone } = { { X = LAIR.At.X, Z = LAIR.At.Y, R = LAIR.Cone + 14 } }
	local function keep(point: Vector2, radius: number)
		table.insert(avoid, { X = point.X, Z = point.Y, R = radius })
	end

	-- La carpa: palos, techo a rayas (que no estorba a la cámara ni a los tiros) y banderines
	local home = stop.Center + Vector3.new(LAIR.At.X, LAIR.Floor, LAIR.At.Y)
	local tent = Build.model(folder, "Carpa")
	local cloth: Build.Options = { Material = M.Fabric, CanCollide = false, CanQuery = false, CastShadow = false }
	local tops: { Vector3 } = {}
	for index = 0, POLES - 1 do
		local angle = index / POLES * TAU
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local foot = home + out * POLE_REACH
		Build.post(
			tent,
			1.8,
			POLE_TOP + 6,
			CFrame.new(foot - Vector3.new(0, 5, 0)),
			if index % 2 == 0 then RED else CREAM,
			{ Material = M.Wood }
		)
		table.insert(tops, foot + Vector3.new(0, POLE_TOP + 1, 0))
		-- Cada paño va de un palo al siguiente, en dos trozos
		local middle = (index + 0.5) / POLES * TAU
		local way = Vector3.new(math.cos(middle), 0, math.sin(middle))
		local color = if index % 2 == 0 then RED else CREAM
		for _, piece in { { 65, 27, 42, 37, 35 }, { 42, 37, 17, 50, 23 } } do
			local low = home + way * piece[1] + Vector3.new(0, piece[2], 0)
			local high = home + way * piece[3] + Vector3.new(0, piece[4], 0)
			Build.beam(tent, low, high, piece[5], 0.5, color, cloth)
		end
	end
	for index = 1, POLES, 2 do
		Kit.flags(tent, tops[index], tops[index % POLES + 1])
	end
	Build.post(
		tent,
		2.4,
		12,
		CFrame.new(home + Vector3.new(0, 52, 0)),
		CREAM,
		{ Material = M.Wood, CanCollide = false }
	)

	-- Cartas gigantes
	Common.climb(stop, folder, LAIR, CLIMB, avoid, function(frame, drop, index)
		local suit = if index % 2 == 0 then rgb(48, 46, 54) else RED
		Build.part(
			folder,
			Vector3.new(19, 1.4, 14),
			frame * CFrame.new(0, -0.7, 0),
			CREAM,
			{ Material = M.SmoothPlastic, CastShadow = true }
		)
		Build.part(
			folder,
			Vector3.new(5, 0.3, 5),
			frame * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, math.pi / 4, 0),
			suit,
			{ Material = M.SmoothPlastic, CanCollide = false }
		)
		for _, corner in { -1, 1 } do
			Build.part(
				folder,
				Vector3.new(1.8, 0.3, 1.8),
				frame * CFrame.new(corner * 7.6, 0.05, corner * 5) * CFrame.Angles(0, math.pi / 4, 0),
				suit,
				{ Material = M.SmoothPlastic, CanCollide = false }
			)
		end
		Build.post(folder, 2.2, drop, frame * CFrame.new(0, -drop - 1.4, 0), C.WoodDark, { Material = M.Wood })
	end)
	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
	end

	-- Chisteras viejas por la isla: caja y ala
	for index, point in { at(-196, 120), at(-20, 190), at(190, 118), at(176, -150), at(40, -226) } do
		local frame = CFrame.new(spot(point)) * CFrame.Angles(0.12 * (index % 3 - 1), index, 0.1)
		Kit.plate(folder, frame * CFrame.new(0, 0.4, 0), 8, 1, rgb(46, 42, 54), { Material = M.Fabric })
		Kit.plate(folder, frame * CFrame.new(0, 1.2, 0), 5.2, 9, rgb(52, 46, 60), { Material = M.Fabric })
		Build.part(
			folder,
			Vector3.new(10.9, 1.8, 10.9),
			frame * CFrame.new(0, 2.6, 0),
			RED,
			{ Material = M.Fabric, CanCollide = false }
		)
		keep(point, 13)
	end

	Common.plant(
		stop,
		folder,
		103,
		46,
		27,
		Common.busy(stop, avoid),
		{ Palm = 0.1, Tree = 0.36, Bush = 0.32, Dead = 0.08, Rock = ROCK }
	)
end

return Island
