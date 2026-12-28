--!strict
-- Isla 8, un teatro al aire libre: arriba, dentro de una concha de roca, El Tablado, un suelo de 5 por 5 losas donde dirige
-- Maestro Chasquido (sus medidas, en BossConfig). Se sube por un teclado de piano.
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

local BEACH, TERRACE = 6, 30
local LAIR: Common.Lair = { At = at(40, -24), Floor = 44, Rim = 55, Bowl = 74, In = 84, Out = 96, Cone = 112 }
local MESA = { At = at(-92, 136), Radius = 44, Top = TERRACE }
local STAIRS_FROM, STAIRS_TO = at(-196, 100), at(-134, 122)
local CLIMB =
	{ { 2.42, 142, 15 }, { 2.6, 134, 24 }, { 2.78, 126, 33 }, { 2.96, 118, 42 }, { 3.14, 110, 51 }, { 3.32, 101, 60 } }
local TILES = BossConfig.chasquido.Tiles
local EBONY, IVORY = rgb(58, 52, 62), rgb(196, 184, 156)
local VELVET = rgb(112, 34, 44)
local ROCK = rgb(112, 104, 116)

local Island: Common.Island = {} :: any

Island.Top = 62

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 26, 118.4)
		local bumps = Common.noise(x, z, 0.03, 37)
		h += bumps * 2.4 * T.smooth(edge / 50)
		local cliff
		h, cliff = Common.mesa(h, x, z, MESA.At, MESA.Radius, MESA.Top + bumps * 1.4)
		local d
		h, d = Common.lair(h, x, z, LAIR, bumps * 1.6)
		h = Common.pierGround(stop, x, z, h)
		if d < LAIR.Bowl then
			return h, M.Slate
		elseif d < LAIR.Cone + 2 or cliff then
			return h, M.Limestone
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

	-- El tablado
	local home = stop.Center + Vector3.new(LAIR.At.X, LAIR.Floor, LAIR.At.Y)
	local stage = Build.model(folder, "Tablado")
	local size = TILES.Size
	local half = (TILES.Count - 1) / 2
	for row = 0, TILES.Count - 1 do
		for column = 0, TILES.Count - 1 do
			Build.part(
				stage,
				Vector3.new(size - 0.4, 3, size - 0.4),
				CFrame.new(home + Vector3.new((column - half) * size, -0.3, (row - half) * size)),
				if (row + column) % 2 == 0 then EBONY else IVORY,
				{ Material = M.WoodPlanks }
			)
		end
	end
	local side = size * TILES.Count
	Build.part(
		stage,
		Vector3.new(side + 5, 2.6, side + 5),
		CFrame.new(home - Vector3.new(0, 0.6, 0)),
		C.WoodDark,
		{ Material = M.Wood }
	)
	Build.solidGround(stage)

	-- La concha: cinco paneles detrás, y un telón a cada lado
	for index = -2, 2 do
		local angle = -math.pi / 2 + index * 0.34
		local foot = home + Vector3.new(math.cos(angle) * 82, 8, math.sin(angle) * 82)
		local frame = Common.facing(foot, home)
		Build.part(
			folder,
			Vector3.new(29, 46 - math.abs(index) * 7, 4),
			frame * CFrame.new(0, 12, 0) * CFrame.Angles(-0.2, 0, 0),
			if index % 2 == 0 then VELVET else IVORY,
			{ Material = M.Fabric, CastShadow = true }
		)
	end
	-- El público: gaviotas en sus bancos
	for index = 0, 6 do
		local angle = 0.55 + index * 0.34
		local seat = spot(Common.ring(LAIR, angle, 86))
		local frame = Common.facing(seat, home)
		Build.part(folder, Vector3.new(20, 2, 5), frame * CFrame.new(0, 0.6, 0), C.WoodDark, { Material = M.Wood })
		if index % 2 == 0 then
			Kit.gull(folder, frame * CFrame.new(-5, 1.6, 0), 1.5)
			Kit.gull(folder, frame * CFrame.new(4, 1.6, 0) * CFrame.Angles(0, 0.4, 0), 1.2)
		end
	end

	-- El teclado: blancas y negras, cada una más alta que la anterior
	Common.climb(stop, folder, LAIR, CLIMB, avoid, function(frame, drop, index)
		local black = index % 2 == 0
		local width = if black then 11 else 15
		Build.part(
			folder,
			Vector3.new(24, 2.4, width),
			frame * CFrame.new(0, -1.2, 0),
			if black then EBONY else IVORY,
			{ Material = M.SmoothPlastic, CastShadow = true }
		)
		Build.post(folder, 3, drop, frame * CFrame.new(0, -drop - 2.4, 0), C.WoodDark, { Material = M.Wood })
	end)
	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
	end
	for _, point in { at(-206, 60), at(-150, -60), at(150, 150) } do
		Kit.lamp(folder, spot(point))
		keep(point, 8)
	end

	Common.plant(
		stop,
		folder,
		83,
		48,
		27,
		Common.busy(stop, avoid),
		{ Palm = 0.12, Tree = 0.44, Bush = 0.34, Rock = ROCK }
	)
end

return Island
