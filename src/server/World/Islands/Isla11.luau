--!strict
-- Isla 11, sin luz: un bosque muerto con setas que brillan y La Sima, un pozo de roca con un cofre en medio... que resulta
-- ser El Farolero. Las cuatro rocas de dentro son para esconderse de él (BossConfig). Para salir, un hongo junto a la pared.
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

local BEACH, TERRACE = 6, 32
local LAIR: Common.Lair = { At = at(-40, -30), Floor = 26, Rim = 52, Bowl = 72, In = 84, Out = 96, Cone = 112 }
local MESA = { At = at(104, 130), Radius = 44, Top = TERRACE }
local STAIRS_FROM, STAIRS_TO = at(204, 88), at(144, 114)
local CLIMB = { { 0.86, 134, 42 }, { 0.62, 122, 52 }, { 0.38, 102, 60 } }
local ROCKS = BossConfig.farolero.Rocks
local ROCK = rgb(62, 62, 78)
local GLOW = rgb(40, 116, 104)

local Island: Common.Island = {} :: any

Island.Top = 60

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 26, 157.3)
		local bumps = Common.noise(x, z, 0.033, 53)
		h += bumps * 2.6 * T.smooth(edge / 50)
		local cliff
		h, cliff = Common.mesa(h, x, z, MESA.At, MESA.Radius, MESA.Top + bumps * 1.4)
		local d
		h, d = Common.lair(h, x, z, LAIR, bumps * 3)
		h = Common.pierGround(stop, x, z, h)
		if d < LAIR.Cone + 2 then
			return h, M.Basalt
		elseif cliff then
			return h, M.Slate
		elseif edge < 26 then
			return h, M.Sand
		end
		return h, if bumps > 0.1 then M.Slate else M.Ground
	end
end

-- Seta que alumbra (3 piezas).
local function toadstool(parent: Instance, foot: Vector3, size: number, turn: number)
	local frame = CFrame.new(foot) * CFrame.Angles(0, turn, 0.08)
	Build.post(
		parent,
		size * 0.34,
		size * 1.5,
		frame * CFrame.new(0, -0.6, 0),
		rgb(112, 116, 124),
		{ Material = M.Fabric, CanCollide = false }
	)
	Build.part(
		parent,
		Vector3.new(size * 1.9, size * 0.4, size * 1.9),
		frame * CFrame.new(0, size * 1.05, 0),
		GLOW,
		{ Material = M.Neon, CanCollide = false, CastShadow = false }
	)
	Build.part(
		parent,
		Vector3.new(size * 1.3, size * 0.5, size * 1.3),
		frame * CFrame.new(0, size * 1.4, 0) * CFrame.Angles(0, 0.5, 0),
		rgb(46, 66, 84),
		{ Material = M.Fabric, CanCollide = false }
	)
end

function Island.decorate(stop: Stop, folder: Folder, _refs: Common.Refs)
	local function spot(point: Vector2, lift: number?): Vector3
		return Common.spot(stop, point.X, point.Y, lift)
	end
	local avoid: { Kit.Zone } = { { X = LAIR.At.X, Z = LAIR.At.Y, R = LAIR.Cone + 14 } }
	local function keep(point: Vector2, radius: number)
		table.insert(avoid, { X = point.X, Z = point.Y, R = radius })
	end

	-- Las rocas: hay que poder esconderse detrás de pie
	local home = spot(LAIR.At)
	for index = 0, ROCKS.Count - 1 do
		local angle = (index + 0.5) / ROCKS.Count * math.pi * 2
		local foot = CFrame.new(home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * ROCKS.Reach)
			* CFrame.Angles(0, -angle, 0)
		local model = Build.model(folder, "Refugio")
		Build.part(
			model,
			Vector3.new(5, 17, ROCKS.Width),
			foot * CFrame.new(0, 5, 0) * CFrame.Angles(0, 0, 0.05),
			ROCK,
			{ Material = M.Slate, CastShadow = true }
		)
		Build.part(
			model,
			Vector3.new(7, 9, ROCKS.Width * 0.7),
			foot * CFrame.new(1, 1.4, 1) * CFrame.Angles(0.06, 0.3, -0.05),
			ROCK:Lerp(C.StoneDark, 0.3),
			{ Material = M.Slate }
		)
		toadstool(folder, (foot * CFrame.new(5.4, 0, 3)).Position, 1.7, index)
	end
	local out = Common.ring(LAIR, 2.6, 74)
	Kit.mushroom(folder, spot(out), 6, C.Teal, spot(Common.ring(LAIR, 2.6, 122)))

	Common.climb(stop, folder, LAIR, CLIMB, avoid, function(frame, drop)
		Build.part(
			folder,
			Vector3.new(16, 4, 15),
			frame * CFrame.new(0, -2, 0),
			ROCK,
			{ Material = M.Slate, CastShadow = true }
		)
		Build.post(
			folder,
			8,
			drop,
			frame * CFrame.new(0, -drop - 3.4, 0) * CFrame.Angles(0, 0.4, 0),
			ROCK:Lerp(C.StoneDark, 0.3),
			{ Material = M.Slate }
		)
	end)
	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
	end
	for index = 1, 26 do
		local angle, reach = index * 2.399, 118 + index * 5.6
		local point = Common.ring(LAIR, angle, reach)
		if point.Magnitude < stop.Radius - 34 then
			toadstool(folder, spot(point), 2 + index % 4 * 0.9, index)
		end
	end

	Common.plant(
		stop,
		folder,
		113,
		52,
		25,
		Common.busy(stop, avoid),
		{ Palm = 0, Tree = 0.06, Bush = 0.12, Dead = 0.52, Rock = ROCK }
	)
end

return Island
