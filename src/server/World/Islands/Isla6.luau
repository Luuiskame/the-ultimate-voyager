--!strict
-- Isla 6 (nombre provisional), tres pisos: la playa, dos terrazas unidas por un puente y la guarida de La Viuda
-- Coronada, encerrada en una corona de colmillos de roca que se ve desde lejos. A la primera terraza se sube por
-- la escalera; de la segunda sale la ruta de plataformas. Al este hay un hongo escondido que ahorra el camino.
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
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

local LAIR = at(52, -26)
local BEACH, TERRACE, RIM, FLOOR = 6, 34, 73, 62
-- Distancias al centro de la guarida: suelo, borde y pie de la roca.
local BOWL, LIP_IN, LIP_OUT, CONE = 64, 76, 90, 101
local MESAS = {
	{ At = at(-92, 94), Radius = 46, Top = TERRACE },
	{ At = at(-88, -98), Radius = 46, Top = TERRACE },
}
local STAIRS_FROM, STAIRS_TO = at(-198, 128), at(-132, 106)
local ROCK = rgb(76, 74, 88)
local FANGS = 8
local GATES = {
	{ X = -178, Z = -44, Turn = 1.4, Gap = 20 },
	{ X = -30, Z = 168, Turn = 0.4, Gap = 20 },
	{ X = 158, Z = 150, Turn = 1.1, Gap = 21 },
	{ X = 60, Z = -204, Turn = 1.5, Gap = 19 },
	{ X = 236, Z = -96, Turn = 0.3, Gap = 20 },
}

local Island: Common.Island = {} :: any

Island.Top = 80

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 26, 91.38)
		local bumps = Common.noise(x, z, 0.034, 23)
		h += bumps * 2.4 * T.smooth(edge / 50)
		local wall = false
		for _, mesa in MESAS do
			local cliff
			h, cliff = Common.mesa(h, x, z, mesa.At, mesa.Radius, mesa.Top + bumps * 1.4)
			wall = wall or cliff
		end
		local dx, dz = x - LAIR.X, z - LAIR.Y
		local d = math.sqrt(dx * dx + dz * dz) + math.noise(x * 0.05, z * 0.05, 3) * 4
		h = T.mix(h, RIM + bumps * 2, T.smooth((CONE - d) / (CONE - LIP_OUT)))
		h = T.mix(h, FLOOR, T.smooth((LIP_IN - d) / (LIP_IN - BOWL)))
		h = Common.pierGround(stop, x, z, h)
		if d < BOWL then
			return h, M.Slate
		elseif d < CONE + 2 then
			return h, M.Basalt
		elseif wall then
			return h, M.Rock
		elseif edge < 30 then
			return h, M.Sand
		end
		return h, if bumps > 0.1 then M.Ground else M.LeafyGrass
	end
end

-- Colmillo de roca: dos bloques y una punta, cada uno más echado hacia dentro que el de abajo (4 piezas).
-- `foot` = su pie, mirando al centro de la guarida.
local function fang(parent: Instance, foot: CFrame, tall: number, wide: number)
	local cf = foot * CFrame.new(0, -5, 0)
	local lean = CFrame.Angles(-0.13, 0, 0)
	for index, part in { { 1, 0.46 }, { 0.72, 0.32 } } do
		local width, height = wide * part[1], tall * part[2]
		cf *= lean
		Build.part(
			parent,
			Vector3.new(width, height + 3, width * 0.86),
			cf * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, (index - 1) * 0.5, 0),
			ROCK:Lerp(C.StoneDark, (index - 1) * 0.3),
			{ Material = M.Slate, CastShadow = true }
		)
		cf *= CFrame.new(0, height, 0)
	end
	-- La punta: dos cuñas espalda con espalda
	local width, height = wide * 0.46, tall * 0.34
	cf *= lean
	for _, turn in { 0, math.pi } do
		Build.part(
			parent,
			Vector3.new(width, height, width / 2),
			cf * CFrame.Angles(0, turn, 0) * CFrame.new(0, height / 2, -width / 4),
			ROCK:Lerp(C.StoneDark, 0.5),
			{ Material = M.Slate, Shape = Enum.PartType.Wedge, CastShadow = true }
		)
	end
end

function Island.decorate(stop: Stop, folder: Folder, _refs: Common.Refs)
	local function spot(point: Vector2, lift: number?): Vector3
		return Common.spot(stop, point.X, point.Y, lift)
	end
	-- Punto a cierta distancia del centro de la guarida.
	local function ring(angle: number, distance: number): Vector2
		return LAIR + at(math.cos(angle), math.sin(angle)) * distance
	end
	local avoid: { Kit.Zone } = { { X = LAIR.X, Z = LAIR.Y, R = CONE + 16 } }
	local function keep(point: Vector2, radius: number)
		table.insert(avoid, { X = point.X, Z = point.Y, R = radius })
	end

	-- La corona, con una tela en un hueco sí y otro no
	local home = spot(LAIR)
	for index = 0, FANGS - 1 do
		local angle = (index + 0.5) / FANGS * TAU
		local foot = spot(ring(angle, 87))
		local tall = if index % 2 == 0 then 54 else 42
		fang(folder, Common.facing(foot, home), tall, 17)
		if index % 2 == 0 then
			local gap = spot(ring(angle + 0.5 / FANGS * TAU, 80))
			local web = Common.facing(Vector3.new(gap.X, RIM + 17, gap.Z), home)
			Kit.web(folder, web * CFrame.Angles(0, 0, 0.3 * index), 24, 3)
		end
	end
	-- Y la grande, vieja y pegada al suelo: más apagada, para no confundirla con las que lanza la jefa
	local flat = CFrame.new(home.X, FLOOR + 0.12, home.Z) * CFrame.Angles(math.pi / 2, 0, 0.2)
	for _, thread in Kit.web(folder, flat, 54, 5):GetChildren() :: { any } do
		thread.Size = Vector3.new(thread.Size.X, thread.Size.Y, 0.15)
		thread.Color = rgb(126, 128, 136)
	end

	-- A la primera terraza, y de esa a la otra
	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
	end
	Kit.lamp(folder, spot(STAIRS_FROM + at(2, 14)))
	local near, far = at(-92, 54), at(-89, -58)
	Kit.bridge(folder, spot(near, 0.4), spot(far, 0.4), 11)
	keep(near, 16)
	keep(far, 16)
	Kit.web(folder, CFrame.new((spot(near) + spot(far)) / 2 - Vector3.new(0, 13, 0)) * CFrame.Angles(0, 1.57, 0.3), 11)

	-- Ruta de plataformas hasta un hueco de la corona, por el norte
	local heights = { 43, 53, 63, 73 }
	for index, top in heights do
		local angle = -2.29 + (index - 1) * 0.24
		local point = ring(angle, if index == #heights then 110 else 118)
		local ground = spot(point)
		local frame = CFrame.new(ground.X, top, ground.Z) * CFrame.Angles(0, -angle, 0)
		Kit.deck(folder, frame, 15, 15, top - ground.Y)
		keep(point, 18)
	end
	-- Hongo escondido entre peñascos y telas: deja en otro hueco
	local jump, landing = ring(0, 148), ring(0, 84)
	Kit.mushroom(folder, spot(jump), 7, C.Purple, spot(landing))
	for index = 0, 3 do
		local side = jump + at(math.cos(index * 0.8 - 1.2), math.sin(index * 0.8 - 1.2)) * 20
		Kit.rock(folder, spot(side), Random.new(index + 70), 15, ROCK)
	end
	keep(jump, 28)

	for _, gate in GATES do
		table.insert(avoid, Common.webTrees(stop, folder, gate.X, gate.Z, gate.Turn, gate.Gap))
	end
	Common.plant(
		stop,
		folder,
		59,
		50,
		26,
		Common.busy(stop, avoid),
		{ Palm = 0.06, Tree = 0.14, Bush = 0.26, Dead = 0.3, Rock = ROCK }
	)
end

return Island
