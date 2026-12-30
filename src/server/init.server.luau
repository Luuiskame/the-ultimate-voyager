--!strict
-- Arranque del servidor. Lo primero es saber qué servidor es: el lobby de todos o el mar de una sola
-- tripulación (server/Services/Travel). Después, cada servicio es independiente.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Simulation = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"))
require(ReplicatedStorage.Shared.Net) -- crea los RemoteEvents antes de que entre nadie

local Services = script.Services
local Boat = require(Services.Boat)
local BoatDefenses = require(Services.BoatDefenses)
local Champions = require(Services.Champions)
local Combat = require(Services.Combat)
local CrewPoses = require(Services.CrewPoses)
local Crews = require(Services.Crews)
local Dev = require(Services.Dev)
local Gifts = require(Services.Gifts)
local Health = require(Services.Health)
local Items = require(Services.Items)
local Logbook = require(Services.Logbook)
local Loot = require(Services.Loot)
local LobbyShop = require(Services.LobbyShop)
local Lockers = require(Services.Lockers)
local Monsters = require(Services.Monsters)
local Practice = require(Services.Practice)
local Profiles = require(Services.Profiles)
local Shop = require(Services.Shop)
local Spawner = require(Services.Spawner)
local Travel = require(Services.Travel)
local Trophies = require(Services.Trophies)
local Voyage = require(Services.Voyage)
local World = require(script.World)

Simulation.start()
Health.start()
Boat.start()
Combat.start()
Monsters.start()
BoatDefenses.start()
Items.start()
Loot.start()
Shop.start()
Trophies.start()
Champions.start()
LobbyShop.start()
Gifts.start()
Lockers.start()
Travel.start()
Voyage.start()
Logbook.start()
CrewPoses.start()
Dev.start()

local seen: { [Player]: boolean } = {}

local function join(player: Player)
	if seen[player] then
		return
	end
	seen[player] = true
	Profiles.setup(player)
	Logbook.join(player)
	if Travel.Role == "Voyage" then
		Voyage.arrive(player)
	else
		Profiles.enterLobby(player)
		player:SetAttribute("Safe", true)
		Spawner.lobby(player)
	end
end

Players.PlayerRemoving:Connect(function(player)
	seen[player] = nil
end)

-- Un servidor privado casi siempre es un mar: se da por hecho y se empieza a levantar sin esperar a nadie. Si luego resulta ser un
-- lobby, se le añade la plaza.
if Travel.isPrivate() then
	Travel.setRole("Voyage")
	World.start("Voyage")
end
local role = Travel.resolve()
if role ~= "Voyage" then
	Crews.start()
	Practice.start()
end
Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end
World.start(role, Travel.StartAt)
