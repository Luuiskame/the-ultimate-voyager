--!strict
-- Isla 9, siempre cargada de electricidad: la playa, una meseta y, en lo más alto, un llano con cuatro mástiles donde duerme
-- La Manta Eléctrica. Dónde va cada mástil lo dice BossConfig, porque de ellos depende la pelea.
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

local BEACH, TERRACE = 6, 34
local LAIR: Common.Lair = { At = at(-50, -14), Floor = 62, Rim = 70, Bowl = 74, In = 82, Out = 94, Cone = 112 }
local MESA = { At = at(100, -106), Radius = 46, Top = TERRACE }
local STAIRS_FROM, STAIRS_TO = at(214, -110), at(146, -108)
local CLIMB = { { -0.4, 126, 44 }, { -0.18, 121, 54 }, { 0.04, 114, 64 }, { 0.26, 102, 74 } }
local MASTS = BossConfig.manta.Masts
local COPPER = rgb(150, 92, 62)
local ROCK = rgb(84, 90, 104)

local Island: Common.Island = {} :: any

Island.Top = 78

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 27, 131.7)
		local bumps = Common.noise(x, z, 0.032, 41)
		h += bumps * 2.4 * T.smooth(edge / 50)
		local cliff
		h, cliff = Common.mesa(h, x, z, MESA.At, MESA.Radius, MESA.Top + bumps * 1.4)
		local d
		h, d = Common.lair(h, x, z, LAIR, bumps * 1.6)
		h = Common.pierGround(stop, x, z, h)
		if d < LAIR.Bowl then
			return h, M.Slate
		elseif d < LAIR.Cone + 2 then
			return h, M.Basalt
		elseif cliff then
			return h, M.Rock
		elseif edge < 32 then
			return h, M.Sand
		end
		return h, if bumps > 0.16 then M.Rock else M.Grass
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

	-- Los mástiles: base de piedra, palo y aros de cobre. La bola de la punta la dibuja la jefa, que es quien la quema.
	local home = spot(LAIR.At)
	for index = 0, MASTS.Count - 1 do
		local angle = (index + 0.5) / MASTS.Count * math.pi * 2
		local foot = CFrame.new(home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * MASTS.Reach)
			* CFrame.Angles(0, -angle, 0)
		local mast = Build.model(folder, "Mastil")
		Build.post(mast, 6, 3.4, foot * CFrame.new(0, -1.4, 0), ROCK, { Material = M.Slate })
		Build.post(mast, 1.7, MASTS.Height, foot, C.WoodDark, { Material = M.Wood, CastShadow = true })
		for ring = 1, 3 do
			Build.part(
				mast,
				Vector3.new(2.6, 0.7, 2.6),
				foot * CFrame.new(0, MASTS.Height - ring * 3.2, 0) * CFrame.Angles(0, ring * 0.5, 0),
				COPPER,
				{ Material = M.Metal, CanCollide = false }
			)
		end
	end

	Common.climb(stop, folder, LAIR, CLIMB, avoid, function(frame, drop)
		Kit.deck(folder, frame, 15, 15, drop)
	end)
	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
	end

	-- Postes de luz torcidos con el cable colgando, de la playa a la meseta
	local poles = { at(190, 60), at(150, 128), at(72, 168), at(-30, 196), at(-134, 176), at(-206, 104) }
	local tops: { Vector3 } = {}
	for index, point in poles do
		local foot = CFrame.new(spot(point, -2)) * CFrame.Angles((index % 3 - 1) * 0.1, index, (index % 2 - 0.5) * 0.18)
		Build.post(folder, 1.4, 24, foot, C.WoodDark, { Material = M.Wood })
		Build.part(
			folder,
			Vector3.new(8, 0.8, 0.8),
			foot * CFrame.new(0, 21, 0),
			C.WoodDark,
			{ Material = M.Wood, CanCollide = false }
		)
		table.insert(tops, (foot * CFrame.new(0, 21.6, 0)).Position)
		keep(point, 9)
	end
	for index = 1, #tops - 1 do
		local middle = (tops[index] + tops[index + 1]) / 2 - Vector3.new(0, 5, 0)
		for _, pair in { { tops[index], middle }, { middle, tops[index + 1] } } do
			Build.beam(
				folder,
				pair[1],
				pair[2],
				0.3,
				0.3,
				C.Iron,
				{ Material = M.Metal, CanCollide = false, CastShadow = false }
			)
		end
	end

	Common.plant(
		stop,
		folder,
		97,
		48,
		27,
		Common.busy(stop, avoid),
		{ Palm = 0.08, Tree = 0.12, Bush = 0.24, Dead = 0.26, Rock = ROCK }
	)
end

return Island
