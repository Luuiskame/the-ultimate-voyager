--!strict
-- Selva Rebote, tres pisos: la selva, las terrazas y la cima. Se sube de hongo en hongo; quien no
-- quiera volar tiene la escalera de la terraza oeste y el puente entre las otras dos.
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop

local C = Build.Colors
local at = Vector2.new
local M = Enum.Material

local GROUND, TERRACE, SUMMIT = 8, 36, 68
local MESAS = {
	{ At = at(-100, -20), Radius = 42, Top = TERRACE },
	{ At = at(110, -110), Radius = 42, Top = TERRACE },
	{ At = at(105, 115), Radius = 42, Top = TERRACE },
	{ At = at(20, 6), Radius = 50, Top = SUMMIT },
}
-- De dónde a dónde lanza cada hongo.
local JUMPS = {
	{ From = at(-164, 6), To = at(-122, -12), Color = C.Red, Size = 7 },
	{ From = at(176, -98), To = at(130, -106), Color = C.Teal, Size = 7 },
	{ From = at(60, 170), To = at(92, 130), Color = C.Purple, Size = 7 },
	{ From = at(-74, -14), To = at(-12, 0), Color = C.Pink, Size = 6 },
	{ From = at(88, -84), To = at(42, -22), Color = C.Yellow, Size = 6 },
	{ From = at(82, 92), To = at(44, 34), Color = C.Orange, Size = 6 },
}
local GIANTS = {
	{ At = at(-42, 116), Size = 1.1, Color = C.Pink },
	{ At = at(-54, -126), Size = 1.3, Color = C.Purple },
	{ At = at(214, -56), Size = 1, Color = C.Red },
}

local Island: Common.Island = {} :: any

Island.Top = 74

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, GROUND, 30, 8.3)
		local bumps = Common.noise(x, z, 0.03, 6)
		h += bumps * 3 * T.smooth(edge / 50)
		local wall = false
		for _, mesa in MESAS do
			local cliff
			h, cliff = Common.mesa(h, x, z, mesa.At, mesa.Radius, mesa.Top + bumps * 1.6)
			wall = wall or cliff
		end
		h = Common.pierGround(stop, x, z, h)
		if wall then
			return h, M.Rock
		end
		return h, if edge < 26 then M.Sand else M.LeafyGrass
	end
end

function Island.decorate(stop: Stop, folder: Folder, _refs: Common.Refs)
	local function spot(point: Vector2, lift: number?): Vector3
		return Common.spot(stop, point.X, point.Y, lift)
	end
	local avoid: { Kit.Zone } = {}
	for _, jump in JUMPS do
		Kit.mushroom(folder, spot(jump.From), jump.Size, jump.Color, spot(jump.To))
		table.insert(avoid, { X = jump.From.X, Z = jump.From.Y, R = 16 })
		table.insert(avoid, { X = jump.To.X, Z = jump.To.Y, R = 18 })
	end
	for _, giant in GIANTS do
		Kit.bigMushroom(folder, spot(giant.At), giant.Size, giant.Color)
		table.insert(avoid, { X = giant.At.X, Z = giant.At.Y, R = 34 * giant.Size })
	end
	local foot, head = at(-164, 78), at(-120, 12)
	Kit.stairs(folder, spot(foot, 0.2), spot(head, 0.2), 14)
	for step = 0, 3 do
		local point = foot:Lerp(head, step / 3)
		table.insert(avoid, { X = point.X, Z = point.Y, R = 20 })
	end
	Kit.bridge(folder, spot(at(112, -76), 0.4), spot(at(107, 82), 0.4), 10)
	table.insert(avoid, { X = 112, Z = -76, R = 14 })
	table.insert(avoid, { X = 107, Z = 82, R = 14 })

	Common.plant(
		stop,
		folder,
		41,
		70,
		24,
		Common.busy(stop, avoid),
		{ Palm = 0.06, Tree = 0.44, Bush = 0.36, Rock = nil }
	)
end

return Island
