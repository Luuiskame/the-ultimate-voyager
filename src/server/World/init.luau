--!strict
-- Levanta el mundo. Cada servidor construye solo lo suyo: el lobby, o el mar de una tripulación.
-- (En el archivo local de Studio van los dos, porque ahí todo pasa en el mismo servidor.)
local Workspace = game:GetService("Workspace")

local GameConfig = require(game:GetService("ReplicatedStorage").Shared.Config.GameConfig)
local RouteConfig = require(game:GetService("ReplicatedStorage").Shared.Config.RouteConfig)
local BoatModel = require(script.BoatModel)
local FarModel = require(script.FarModel)
local Islands = require(script.Islands)
local LobbyMap = require(script.LobbyMap)
local TerrainBuilder = require(script.TerrainBuilder)

local World = {}

World.Lobby = nil :: LobbyMap.Refs?
-- Se va llenando en orden de ruta: Isla Brisa está lista mucho antes que Puerto Alegre.
World.Stops = {} :: { [string]: Islands.Refs }

local routeStarted = false

local function folder(name: string): Folder
	local found = Workspace:FindFirstChild(name)
	if found then
		return found :: Folder
	end
	local created = Instance.new("Folder")
	created.Name = name
	created.Parent = Workspace
	return created
end

-- Espera a que una parada esté construida.
function World.waitFor(stopId: string): Islands.Refs
	while not World.Stops[stopId] do
		task.wait(0.1)
	end
	return World.Stops[stopId]
end

-- La ruta entera. Se puede pedir varias veces: solo se construye la primera.
-- `first` = parada que corre prisa (pruebas que empiezan ahí).
function World.route(first: number?)
	if routeStarted then
		return
	end
	routeStarted = true
	local map = folder(GameConfig.Folders.Map)
	local sea = RouteConfig.Sea.Route
	TerrainBuilder.sea(map, sea.Min, sea.Max)
	local order = table.clone(RouteConfig.Stops)
	if first then
		table.insert(order, 1, table.remove(order, first) :: RouteConfig.Stop)
	end
	for _, stop in order do
		local refs = Islands.build(stop, map)
		World.Stops[stop.Id] = refs
		FarModel.build(stop, refs.Folder)
	end
end

local function lobby()
	local map = folder(GameConfig.Folders.Map)
	local sea = RouteConfig.Sea.Lobby
	TerrainBuilder.sea(map, sea.Min, sea.Max)
	World.Lobby = LobbyMap.build(map)
end

-- "Lobby" | "Voyage" | "Both" (server/Services/Travel)
function World.start(role: string, first: number?)
	folder(GameConfig.Folders.Boats)
	BoatModel.setupCollisions()
	TerrainBuilder.style()
	if role ~= "Voyage" then
		lobby()
	end
	if role ~= "Lobby" then
		task.spawn(World.route, first)
	end
	if role == "Both" then
		local gap = RouteConfig.Sea.Between
		task.spawn(TerrainBuilder.sea, folder(GameConfig.Folders.Map), gap.Min, gap.Max)
	end
end

return World
