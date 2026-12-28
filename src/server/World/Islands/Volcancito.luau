--!strict
-- Volcancito, tres pisos: la playa, la terraza y el cráter, donde espera el mini jefe.
-- A la terraza se sube andando (rampa al este, escalera al suroeste). El cráter cuesta más: la ruta de
-- plataformas del norte o el géiser escondido al oeste.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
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
local UP = Vector3.yAxis

local CRATER = at(0, 8)
local BEACH, TERRACE, RIM, FLOOR = 6, 38, 82, 68
-- Distancias al centro del cráter: suelo, borde y pie del cono.
local BOWL, LIP_IN, LIP_OUT, CONE = 70, 84, 98, 109
local RAMP_FROM, RAMP_TO = at(240, 92), at(170, 46)
local STAIRS_FROM, STAIRS_TO = at(-182, 176), at(-130, 126)
local RIVERS = { -0.62, 1.2 }
local ROCK = rgb(84, 76, 88)

local Island: Common.Island = {} :: any

Island.Top = 88

-- Pie del acantilado de la terraza: un anillo algo irregular.
local function foot(angle: number): number
	return 203 + math.sin(angle * 3 + 1) * 5 + math.sin(angle * 5) * 3
end

function Island.height(stop: Stop): T.HeightFn
	return function(x, z)
		local h, edge = T.coast(x, z, stop.Radius, BEACH, 24, 11.9)
		local bumps = Common.noise(x, z, 0.035, 9)
		h += bumps * 2 * T.smooth(edge / 50)
		local dx, dz = x - CRATER.X, z - CRATER.Y
		local d = math.sqrt(dx * dx + dz * dz)
		local cliff = foot(math.atan2(dz, dx))
		h = T.mix(h, TERRACE + bumps, T.smooth((cliff - d) / 9))
		local ramp
		h, ramp = Common.ramp(h, x, z, RAMP_FROM, RAMP_TO, BEACH, TERRACE, 32)
		h = T.mix(h, RIM + bumps * 2, T.smooth((CONE - d) / (CONE - LIP_OUT)))
		h = T.mix(h, FLOOR, T.smooth((LIP_IN - d) / (LIP_IN - BOWL)))
		h = Common.pierGround(stop, x, z, h)
		if ramp then
			return h, M.Sandstone
		elseif d < BOWL then
			return h, M.Slate
		elseif d < CONE + 3 or d > cliff - 11 and d < cliff + 3 then
			return h, M.Basalt
		elseif d < cliff then
			return h, if bumps > 0.05 then M.Grass else M.Ground
		end
		return h, M.Sand
	end
end

-- Charcos por los que se asoma el mini jefe.
local function pools(parent: Instance, home: Vector3)
	for _, pool in MonsterConfig.Pools do
		local base = CFrame.new(home + Vector3.new(pool.X, -0.9, pool.Y))
		Kit.plate(parent, base, 12, 1.2, ROCK, { Material = M.Slate, CastShadow = false })
		Kit.plate(parent, base, 9.4, 1.5, rgb(72, 146, 168), {
			Material = M.Neon,
			Transparency = 0.25,
			CanCollide = false,
			CastShadow = false,
		})
	end
end

local function smoke(parent: Instance, position: Vector3)
	local source = Build.part(parent, Vector3.one, CFrame.new(position), C.Red, {
		Transparency = 1,
		CanCollide = false,
	})
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puff.Rate, puff.Speed, puff.Lifetime = 1.6, NumberRange.new(9, 14), NumberRange.new(8, 11)
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 22), NumberSequenceKeypoint.new(1, 64) })
	puff.Color = ColorSequence.new(rgb(128, 122, 130), rgb(176, 176, 182))
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	puff.SpreadAngle = Vector2.new(12, 12)
	puff.Parent = source
end

function Island.decorate(stop: Stop, folder: Folder, _refs: Common.Refs)
	local function spot(point: Vector2, lift: number?): Vector3
		return Common.spot(stop, point.X, point.Y, lift)
	end
	-- Punto a cierta distancia del centro del cráter.
	local function ring(angle: number, distance: number): Vector2
		return CRATER + at(math.cos(angle), math.sin(angle)) * distance
	end
	local avoid: { Kit.Zone } = { { X = CRATER.X, Z = CRATER.Y, R = 128 } }
	local function keep(point: Vector2, radius: number)
		table.insert(avoid, { X = point.X, Z = point.Y, R = radius })
	end

	local home = spot(CRATER)
	pools(folder, home)
	smoke(folder, home + UP * 34)
	for index = 0, 5 do
		local rng = Random.new(index)
		Kit.rock(folder, spot(ring(index / 6 * 6.28 + 0.4, 66)), rng, 13, ROCK)
	end

	-- Ruta de plataformas al borde, por el norte
	local heights = { 48, 58, 68, 78 }
	for index, top in heights do
		local angle = -2.05 + (index - 1) * 0.22
		local point = ring(angle, if index == #heights then 119 else 127)
		local ground = spot(point)
		local frame = CFrame.new(ground.X, top, ground.Z) * CFrame.Angles(0, -angle, 0)
		Kit.deck(folder, frame, 15, 15, top - ground.Y)
		keep(point, 18)
	end
	-- Géiser escondido entre peñascos: deja en el borde del cráter
	local geyser, landing = ring(math.pi, 146), ring(math.pi, 91)
	Kit.geyser(folder, spot(geyser), spot(landing))
	for index = 0, 3 do
		local side = geyser + at(math.cos(index * 0.9 + 1.8), math.sin(index * 0.9 + 1.8)) * 18
		Kit.rock(folder, spot(side), Random.new(index + 40), 15, ROCK)
	end
	keep(geyser, 26)

	-- Ríos de lava: bajan del borde, cruzan la terraza y acaban en la playa
	for _, angle in RIVERS do
		local cliff = foot(angle)
		local function ground(distance: number): Vector3
			return spot(ring(angle, distance), 0.1)
		end
		-- El labio de cada cascada: asoma un poco por fuera de la pared, para que la roca no la tape.
		local function lip(distance: number, height: number): Vector3
			local point = ground(distance)
			return Vector3.new(point.X, height, point.Z)
		end
		-- En la terraza, a tramos cortos: así sigue el suelo y no queda enterrada.
		local near, brink = CONE + 4, cliff - 15
		local path = {
			ground(LIP_OUT - 6),
			lip(LIP_OUT + 2, RIM + 0.6),
			ground(near),
			ground(T.mix(near, brink, 1 / 3)),
			ground(T.mix(near, brink, 2 / 3)),
			ground(brink),
			lip(cliff - 6, TERRACE + 0.4),
			ground(cliff + 3),
		}
		for index = 1, #path - 1 do
			Kit.lavaRiver(folder, path[index], path[index + 1], 13)
		end
		local pool = ring(angle, cliff + 10)
		Kit.lavaPool(folder, spot(pool, -0.5), 11)
		for step = 0, 3 do
			keep(ring(angle, near):Lerp(pool, step / 3), 18)
		end
	end

	Kit.stairs(folder, spot(STAIRS_FROM, 0.2), spot(STAIRS_TO, 0.2), 14)
	for step = 0, 3 do
		keep(STAIRS_FROM:Lerp(STAIRS_TO, step / 3), 20)
		keep(RAMP_FROM:Lerp(RAMP_TO, step / 3), 24)
	end
	for _, side in { -1, 1 } do
		-- Dos postes de luz marcan la rampa desde el muelle
		Kit.lamp(folder, spot(RAMP_FROM + at(-12, 20) * side))
	end
	Common.plant(
		stop,
		folder,
		51,
		46,
		28,
		Common.busy(stop, avoid),
		{ Palm = 0.36, Tree = 0, Bush = 0.24, Rock = ROCK }
	)
end

return Island
