--!strict
-- Terreno a partir de una función de altura: (x, z) locales -> altura y material.
local Workspace = game:GetService("Workspace")

local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)

export type HeightFn = (x: number, z: number) -> (number, Enum.Material)

local Terrain = Workspace.Terrain
local VOXEL = 4
-- El motor dibuja la superficie medio vóxel por encima de lo que indica la ocupación.
local SURFACE_BIAS = 2
local AIR = Enum.Material.Air
-- Por debajo de SHALLOW, el suelo de las islas lleva un material teñido del color del fondo (más abajo, en
-- style). Con arena hasta abajo, el agua se veía gris alrededor de cada isla y cortada al llegar al mar.
local SHALLOW = -8
local SEABED = Enum.Material.Mud

local TerrainBuilder = {}

function TerrainBuilder.smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local smooth = TerrainBuilder.smooth

-- 1 en el centro de una loma circular, 0 en su borde.
function TerrainBuilder.dome(x: number, z: number, cx: number, cz: number, radius: number): number
	local dx, dz = x - cx, z - cz
	return smooth(1 - math.sqrt(dx * dx + dz * dz) / radius)
end

-- 1 dentro de `inner`, baja a 0 en `outer`. Sirve para aplanar plazas.
function TerrainBuilder.disc(x: number, z: number, cx: number, cz: number, inner: number, outer: number): number
	local dx, dz = x - cx, z - cz
	return smooth((outer - math.sqrt(dx * dx + dz * dz)) / (outer - inner))
end

-- Igual, pero alrededor de un segmento: caminos y entradas de muelle.
function TerrainBuilder.path(x: number, z: number, from: Vector2, to: Vector2, inner: number, outer: number): number
	local point = Vector2.new(x, z)
	local along = to - from
	local t = math.clamp((point - from):Dot(along) / along:Dot(along), 0, 1)
	return smooth((outer - (point - (from + along * t)).Magnitude) / (outer - inner))
end

function TerrainBuilder.mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Perfil base de una isla: fondo marino -> playa -> interior a `plateau`.
-- Devuelve también la distancia al borde (positiva hacia dentro).
function TerrainBuilder.coast(
	x: number,
	z: number,
	radius: number,
	plateau: number,
	wobble: number,
	seed: number
): (number, number)
	local distance = math.sqrt(x * x + z * z)
	local edge = radius - distance + math.noise(x * 0.012 + seed, z * 0.012, seed) * wobble
	local height = TerrainBuilder.mix(-28, plateau, smooth((edge + 45) / 75))
	return height, edge
end

function TerrainBuilder.island(center: Vector3, reach: number, top: number, heightFn: HeightFn)
	local half = math.ceil(reach / VOXEL) * VOXEL
	local originX = math.floor(center.X / VOXEL) * VOXEL
	local originZ = math.floor(center.Z / VOXEL) * VOXEL
	local minY, maxY = -32, math.ceil(top / VOXEL) * VOXEL + VOXEL
	local countZ, countY = half * 2 / VOXEL, (maxY - minY) / VOXEL
	local slab = 12 -- columnas por tanda, para no congelar el servidor

	for startX = -half, half - VOXEL, slab * VOXEL do
		local countX = math.min(slab, (half - startX) / VOXEL)
		local materials: { any }, solids: { any }, liquids: { any } = {}, {}, {}
		for ix = 1, countX do
			local localX = startX + (ix - 0.5) * VOXEL
			local materialX: { { Enum.Material } }, solidX: { { number } }, liquidX: { { number } } = {}, {}, {}
			for iy = 1, countY do
				materialX[iy] = table.create(countZ, AIR)
				solidX[iy] = table.create(countZ, 0)
				liquidX[iy] = table.create(countZ, 0)
			end
			for iz = 1, countZ do
				local localZ = -half + (iz - 0.5) * VOXEL
				local height, material = heightFn(localX, localZ)
				height -= SURFACE_BIAS
				for iy = 1, countY do
					local bottom = minY + (iy - 1) * VOXEL
					local occupancy = math.clamp((height - bottom) / VOXEL, 0, 1)
					local wet = bottom < RouteConfig.WaterLevel
					materialX[iy][iz] = if occupancy <= 0 then AIR elseif bottom < SHALLOW then SEABED else material
					solidX[iy][iz] = occupancy
					liquidX[iy][iz] = if wet then 1 else 0
				end
			end
			materials[ix], solids[ix], liquids[ix] = materialX, solidX, liquidX
		end
		local min = Vector3.new(originX + startX, minY, originZ - half)
		local max = Vector3.new(originX + startX + countX * VOXEL, maxY, originZ + half)
		Terrain:WriteVoxelChannels(Region3.new(min, max), VOXEL, {
			SolidMaterial = materials,
			SolidOccupancy = solids,
			LiquidOccupancy = liquids,
		})
		task.wait()
	end
end

-- El mar: agua de terreno sobre un fondo de piezas gigantes.
function TerrainBuilder.sea(parent: Instance, min: Vector2, max: Vector2)
	local size, depth = 1024, 24
	for x = min.X, max.X - 1, size do
		for z = min.Y, max.Y - 1, size do
			local width, length = math.min(size, max.X - x), math.min(size, max.Y - z)
			Terrain:FillBlock(
				CFrame.new(x + width / 2, RouteConfig.WaterLevel - depth / 2, z + length / 2),
				Vector3.new(width, depth, length),
				Enum.Material.Water
			)
			local floor = Instance.new("Part")
			floor.Name = "Fondo"
			floor.Anchored = true
			floor.Size = Vector3.new(width, 4, length)
			floor.Position = Vector3.new(x + width / 2, RouteConfig.SeabedY - 2, z + length / 2)
			floor.Color = Color3.fromRGB(34, 88, 96)
			floor.Material = Enum.Material.Sand
			floor.CastShadow = false
			floor.CanTouch = false
			floor.Parent = parent
		end
		task.wait()
	end
end

-- Colores del mar y del suelo: apagados, para que la textura mande (el cielo está en default.project.json).
function TerrainBuilder.style()
	Terrain.WaterColor = Color3.fromRGB(0, 62, 72)
	Terrain.WaterTransparency = 0.2
	Terrain.WaterReflectance = 0.03
	Terrain.WaterWaveSize = 0.12
	Terrain.WaterWaveSpeed = 10
	local colors: { [Enum.Material]: Color3 } = {
		[Enum.Material.Sand] = Color3.fromRGB(178, 160, 124),
		[Enum.Material.Grass] = Color3.fromRGB(58, 106, 62),
		[Enum.Material.LeafyGrass] = Color3.fromRGB(48, 90, 54),
		[Enum.Material.Ground] = Color3.fromRGB(116, 96, 78),
		[Enum.Material.Rock] = Color3.fromRGB(128, 130, 138),
		[Enum.Material.Slate] = Color3.fromRGB(120, 122, 132),
		[Enum.Material.Basalt] = Color3.fromRGB(72, 68, 80),
		[Enum.Material.Sandstone] = Color3.fromRGB(150, 124, 100),
		[Enum.Material.Limestone] = Color3.fromRGB(168, 160, 142),
		[SEABED] = Color3.fromRGB(16, 58, 66),
		[Enum.Material.Cobblestone] = Color3.fromRGB(116, 118, 128),
	}
	for material, color in colors do
		Terrain:SetMaterialColor(material, color)
	end
end

return TerrainBuilder
