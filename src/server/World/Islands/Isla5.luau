--!strict
-- Isla 5 (nombre provisional), tres pisos: un cañón, las dos crestas que lo encierran y la cima que lo cierra
-- al fondo, con el cofre. Desde el muelle se entra andando al cañón. Por la escalera se sube a la cresta sur; un
-- puente cruza por encima hasta la norte, y otra escalera acaba en la cima. Más corto: el hongo de la sur.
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

local GROUND, RIDGE, SUMMIT = 8, 38, 68
local MESAS = {
	{ At = at(118, -54), Radius = 50, Top = RIDGE },
	{ At = at(26, -58), Radius = 54, Top = RIDGE },
	{ At = at(116, 116), Radius = 48, Top = RIDGE },
	{ At = at(24, 118), Radius = 52, Top = RIDGE },
	{ At = at(-112, 26), Radius = 58, Top = SUMMIT },
}
local FLOOR_Z = 31 -- por dónde corre el cañón
local SOUTH_FROM, SOUTH_TO = at(212, 96), at(157, 112)
local CROSS_FROM, CROSS_TO = at(34, 74), at(34, -12)
local TOP_FROM, TOP_TO = at(0, -70), at(-74, -14)
local JUMP_FROM, JUMP_TO = at(-6, 132), at(-82, 56)
local ROCK = Color3.fromRGB(116, 112, 122)
local GATES = {
	{ X = 190, Z = -84, Turn = 0.4, Gap = 20 },
	{ X = 214, Z = 128, Turn = 1.2, Gap = 18 },
	{ X = -74, Z = 196, Turn = 1.3, Gap = 20 },
	{ X = -208, Z = -20, Turn = 0.2, Gap = 21 },
	{ X = -110, Z = -174, Turn = 1.4, Gap = 19 },
}

local Island: Common.Island = {} :: any

Island.Top = 74

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, GROUND, 28, 205.34)
		local bumps = Common.noise(x, z, 0.032, 17)
		h += bumps * 3 * T.smooth(edge / 50)
		local wall = false
		for _, mesa in MESAS do
			local cliff
			h, cliff = Common.mesa(h, x, z, mesa.At, mesa.Radius, math.max(mesa.Top + bumps * 1.4, h))
			wall = wall or cliff
		end
		h = Common.pierGround(stop, x, z, h)
		if wall then
			return h, M.Slate
		elseif edge < 26 then
			return h, M.Sand
		elseif h < 14 and math.abs(z - FLOOR_Z) < 40 and x > -60 then
			return h, M.Ground
		end
		return h, if bumps > 0.12 then M.Grass else M.LeafyGrass
	end
end

function Island.decorate(stop: Stop, folder: Folder, _refs: Common.Refs)
	local function spot(point: Vector2, lift: number?): Vector3
		return Common.spot(stop, point.X, point.Y, lift)
	end
	local avoid: { Kit.Zone } = {}
	local function keep(point: Vector2, radius: number)
		table.insert(avoid, { X = point.X, Z = point.Y, R = radius })
	end
	local function climb(from: Vector2, to: Vector2)
		Kit.stairs(folder, spot(from, 0.2), spot(to, 0.2), 13)
		for step = 0, 3 do
			keep(from:Lerp(to, step / 3), 18)
		end
	end

	climb(SOUTH_FROM, SOUTH_TO)
	climb(TOP_FROM, TOP_TO)
	keep(at(-104, 8), 30) -- al llegar arriba se ve el cofre
	Kit.lamp(folder, spot(SOUTH_FROM + at(4, 12)))
	Kit.lamp(folder, spot(TOP_FROM + at(8, -9)))

	Kit.bridge(folder, spot(CROSS_FROM, 0.4), spot(CROSS_TO, 0.4), 11)
	keep(CROSS_FROM, 16)
	keep(CROSS_TO, 16)
	Kit.mushroom(folder, spot(JUMP_FROM), 6, C.Teal, spot(JUMP_TO))
	keep(JUMP_FROM, 16)
	keep(JUMP_TO, 18)

	-- El cañón: telas de pared a pared y peñascos. Se pasa por debajo.
	for step = 0, 5 do
		keep(at(196 - step * 44, FLOOR_Z), 24)
	end
	for index, web in { { 142, 27, 21 }, { 84, 25, 22 }, { -14, 26, 21 } } do
		local center = Vector3.new(stop.Center.X + web[1], web[2], stop.Center.Z + FLOOR_Z)
		Kit.web(folder, CFrame.new(center) * CFrame.Angles(0, math.pi / 2, index * 0.4), web[3], 3)
	end
	for index, point in { at(166, 8), at(120, 52), at(62, 8), at(2, 56), at(-34, 10) } do
		Kit.rock(folder, spot(point), Random.new(index + 20), 11, ROCK)
	end
	for _, side in { at(212, 6), at(212, 56) } do
		Kit.lamp(folder, spot(side))
	end
	-- Y debajo del puente, otra
	local under = (spot(CROSS_FROM) + spot(CROSS_TO)) / 2
	Kit.web(folder, CFrame.new(under - UP * 9) * CFrame.Angles(0, 0.1, 0.5), 9)

	-- La cima: árboles secos alrededor del cofre
	for index = 0, 4 do
		local angle = 1.9 + index * 0.72
		local point = at(-112 + math.cos(angle) * 46, 26 + math.sin(angle) * 46)
		Kit.deadTree(folder, spot(point), Random.new(index + 5), 1.5)
		keep(point, 12)
	end
	table.insert(avoid, Common.webTrees(stop, folder, -140, 30, 1.57, 20))

	for _, gate in GATES do
		table.insert(avoid, Common.webTrees(stop, folder, gate.X, gate.Z, gate.Turn, gate.Gap))
	end
	Common.plant(
		stop,
		folder,
		47,
		56,
		25,
		Common.busy(stop, avoid),
		{ Palm = 0.06, Tree = 0.28, Bush = 0.32, Dead = 0.16, Rock = ROCK }
	)
end

return Island
