--!strict
-- Isla 7, un cementerio de barcos: la playa, una meseta con su escalera y la Cala de los Restos, una hondonada entre rocas
-- donde vive El Inquilino. Se entra por arriba, saltando de plataforma en plataforma. Sus casas las dibuja él mismo
-- (client/View/Bosses/Inquilino).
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

local BEACH, TERRACE = 6, 32
local LAIR: Common.Lair = { At = at(-46, -30), Floor = 10, Rim = 36, Bowl = 66, In = 76, Out = 88, Cone = 100 }
local MESA = { At = at(120, -128), Radius = 46, Top = TERRACE }
local STAIRS_FROM, STAIRS_TO = at(206, -52), at(150, -94)
-- Plataformas hasta el borde: ángulo desde el centro de la cala, distancia y altura.
local CLIMB = { { 0.62, 128, 16 }, { 0.42, 120, 25 }, { 0.2, 112, 34 }, { -0.02, 100, 42 } }
local ROCK = rgb(98, 96, 104)

local Island: Common.Island = {} :: any

Island.Top = 48

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 28, 107.21)
		local bumps = Common.noise(x, z, 0.03, 31)
		h += bumps * 2.4 * T.smooth(edge / 50)
		local cliff
		h, cliff = Common.mesa(h, x, z, MESA.At, MESA.Radius, MESA.Top + bumps * 1.4)
		local d
		h, d = Common.lair(h, x, z, LAIR, bumps * 2)
		h = Common.pierGround(stop, x, z, h)
		if d < LAIR.Bowl then
			return h, M.Ground
		elseif d < LAIR.Cone + 2 or cliff then
			return h, M.Rock
		elseif edge < 60 or bumps > 0.28 then
			return h, M.Sand
		end
		return h, M.LeafyGrass
	end
end

-- Un palo con su verga y la vela hecha jirones (5 piezas).
local function mast(parent: Instance, foot: CFrame, tall: number)
	Build.post(parent, 2, tall, foot * CFrame.new(0, -3, 0), C.WoodDark, { Material = M.Wood, CastShadow = true })
	Build.part(parent, Vector3.new(24, 1.2, 1.2), foot * CFrame.new(0, tall * 0.72, 0), C.WoodDark, {
		Material = M.Wood,
		CanCollide = false,
	})
	for index, part in { { -7, 8, 13 }, { 0.5, 6, 9 }, { 7, 7, 15 } } do
		Build.part(
			parent,
			Vector3.new(part[2], part[3], 0.4),
			foot * CFrame.new(part[1], tall * 0.72 - part[3] / 2, 0.7) * CFrame.Angles(0.06, 0, (index - 2) * 0.05),
			rgb(150, 142, 124),
			{ Material = M.Fabric, CanCollide = false }
		)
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

	Common.climb(stop, folder, LAIR, CLIMB, avoid, function(frame, drop)
		Kit.deck(folder, frame, 15, 15, drop)
	end)
	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
	end

	-- Barcos partidos: uno asomado a la cala, otro clavado de proa en la playa y otro medio hundido.
	local home = spot(LAIR.At)
	local rim = spot(Common.ring(LAIR, 2.3, 88))
	Kit.barge(folder, Common.facing(rim, home) * CFrame.new(0, 4, 6) * CFrame.Angles(-0.34, 0.2, 0.18), 0.5, C.Maroon)
	local wreck, sunk = at(-196, 128), at(66, 214)
	Kit.barge(folder, CFrame.new(spot(wreck, 9)) * CFrame.Angles(0.9, 0.7, 0.2), 0.62, C.Blue)
	Kit.barge(folder, CFrame.new(spot(sunk, 1)) * CFrame.Angles(0.1, 2.2, 0.42), 0.7, C.Teal)
	keep(wreck, 40)
	keep(sunk, 46)
	Kit.anchor(folder, CFrame.new(spot(at(-214, -96))) * CFrame.Angles(0.3, 0.8, 0.24), 0.8, C.Rust)
	keep(at(-214, -96), 20)
	-- Palos por el borde de la cala: se ven desde el mar
	for index, angle in { 0.95, 1.75, 3.1, 4.0, 4.9 } do
		mast(
			folder,
			Common.facing(spot(Common.ring(LAIR, angle, 84)), home) * CFrame.Angles(0.1, 0, index * 0.05 - 0.15),
			36
		)
	end
	for index = 0, 9 do
		local angle = index * 0.63 + 0.3
		Kit.rock(folder, spot(Common.ring(LAIR, angle, 71)), Random.new(index + 11), 8 + index % 3 * 3, ROCK)
	end

	Common.plant(
		stop,
		folder,
		71,
		46,
		27,
		Common.busy(stop, avoid),
		{ Palm = 0.24, Tree = 0.1, Bush = 0.22, Dead = 0.2, Rock = ROCK }
	)
end

return Island
