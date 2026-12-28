--!strict
-- Isla 4 (nombre provisional), dos pisos: un bosque partido por una laguna y su arroyo, y dos mesetas unidas
-- por un puente. A la primera se sube por la escalera; a la segunda, donde está el cofre, por el puente o de un
-- salto de hongo desde el otro lado. Es la primera con telarañas: cuelgan entre árboles secos.
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
local Build = require(script.Parent.Parent.Build)
local Common = require(script.Parent.Common)
local Kit = require(script.Parent.Parent.Kit)
local T = require(script.Parent.Parent.TerrainBuilder)

type Stop = RouteConfig.Stop

local C = Build.Colors
local at = Vector2.new
local M = Enum.Material
local UP = Vector3.yAxis

local GROUND, TERRACE, BED = 8, 36, -6
local MESAS = {
	{ At = at(-70, -80), Radius = 46, Top = TERRACE },
	{ At = at(122, -60), Radius = 50, Top = TERRACE },
}
-- La laguna y su arroyo, que sale al mar por el sureste.
local POND, POND_RADIUS = at(16, 46), 40
local CREEK = { at(16, 46), at(92, 128), at(118, 330) }
-- Tramos por los que se camina, para dejarlos libres.
local STAIRS_FROM, STAIRS_TO = at(-172, -22), at(-108, -58)
local JUMP_FROM, JUMP_TO = at(206, -22), at(160, -44)
local GATES = {
	{ X = -166, Z = 50, Turn = 1.5, Gap = 19 },
	{ X = -84, Z = 74, Turn = 0.5, Gap = 21 },
	{ X = -18, Z = 128, Turn = 1.2, Gap = 18 },
	{ X = 152, Z = 78, Turn = 0.3, Gap = 20 },
	{ X = 66, Z = -166, Turn = 1.5, Gap = 21 },
	{ X = -112, Z = -176, Turn = 0.9, Gap = 18 },
	{ X = 226, Z = -112, Turn = 0.2, Gap = 19 },
}

local Island: Common.Island = {} :: any

Island.Top = 42

-- Cuánto hay de laguna o de arroyo en ese punto, de 0 a 1.
local function water(x: number, z: number): number
	local wobble = math.noise(x * 0.03, z * 0.03, 4) * 9
	local pond = T.disc(x, z, POND.X, POND.Y, POND_RADIUS + wobble - 8, POND_RADIUS + wobble + 12)
	local creek = 0
	for index = 1, #CREEK - 1 do
		creek = math.max(creek, T.path(x, z, CREEK[index], CREEK[index + 1], 9, 23))
	end
	return math.max(pond, creek)
end

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, GROUND, 30, 163.53)
		local bumps = Common.noise(x, z, 0.03, 12)
		h += bumps * 3 * T.smooth(edge / 50)
		local wet = water(x, z)
		if edge > 0 then
			h = T.mix(h, BED, wet)
		end
		local wall = false
		for _, mesa in MESAS do
			local cliff
			h, cliff = Common.mesa(h, x, z, mesa.At, mesa.Radius, mesa.Top + bumps * 1.6)
			wall = wall or cliff
		end
		h = Common.pierGround(stop, x, z, h)
		if wall then
			return h, M.Rock
		elseif edge < 26 then
			return h, M.Sand
		end
		return h, if wet > 0.06 then M.Ground else M.LeafyGrass
	end
end

function Island.decorate(stop: Stop, folder: Folder, _refs: Common.Refs)
	local function spot(point: Vector2, lift: number?): Vector3
		return Common.spot(stop, point.X, point.Y, lift)
	end
	local avoid: { Kit.Zone } = { { X = POND.X, Z = POND.Y, R = POND_RADIUS + 10 } }
	local function keep(point: Vector2, radius: number)
		table.insert(avoid, { X = point.X, Z = point.Y, R = radius })
	end

	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
	end
	Kit.lamp(folder, spot(STAIRS_FROM + at(-6, 13)))

	-- De una meseta a la otra, por encima de la laguna
	local near, far = at(-30, -76), at(78, -64)
	Kit.bridge(folder, spot(near, 0.4), spot(far, 0.4), 11)
	keep(near, 16)
	keep(far, 16)
	local middle = (spot(near) + spot(far)) / 2
	Kit.web(folder, CFrame.new(middle - UP * 14) * CFrame.Angles(0, 0, 0.2), 12)

	-- Y del bosque a la del cofre, de un salto
	Kit.mushroom(folder, spot(JUMP_FROM), 7, C.Purple, spot(JUMP_TO))
	keep(JUMP_FROM, 16)
	keep(JUMP_TO, 18)

	-- Pasos del arroyo: un puente bajo y piedras
	local west, east = at(66, 144), at(126, 116)
	Kit.bridge(folder, spot(west, 0.6), spot(east, 0.6), 11)
	keep(west, 16)
	keep(east, 16)
	for index, point in { at(-6, 78), at(10, 60), at(26, 44), at(42, 26) } do
		local rng = Random.new(index + 60)
		local base = Vector3.new(stop.Center.X + point.X, -4, stop.Center.Z + point.Y)
		Kit.plate(folder, CFrame.new(base) * CFrame.Angles(0, index, 0), 5.4 + rng:NextNumber(), 5.4, C.Stone, {
			Material = M.Slate,
		})
	end

	Kit.bigMushroom(folder, spot(at(-22, -156)), 1.1, C.Purple)
	keep(at(-22, -156), 38)
	Kit.bigMushroom(folder, spot(at(182, 150)), 1, C.Teal)
	keep(at(182, 150), 34)

	for _, gate in GATES do
		table.insert(avoid, Common.webTrees(stop, folder, gate.X, gate.Z, gate.Turn, gate.Gap))
	end
	Common.plant(
		stop,
		folder,
		43,
		58,
		25,
		Common.busy(stop, avoid),
		{ Palm = 0.04, Tree = 0.4, Bush = 0.3, Dead = 0.16 }
	)
end

return Island
