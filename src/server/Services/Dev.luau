--!strict
-- Atajos de prueba. SOLO funcionan dentro de Studio; en el juego publicado este módulo no hace nada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Boat = require(script.Parent.Boat)
local Items = require(script.Parent.Items)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)
local Voyage = require(script.Parent.Voyage)

local Dev = {}

local commands: { [string]: (Player, any) -> () } = {}

function commands.Go(player, index)
	if type(index) ~= "number" then
		return
	end
	if not Voyage.Active then
		Voyage.launch({ player }, 6)
		task.wait(1.5)
	end
	Voyage.skipTo(math.clamp(math.floor(index), 2, #RouteConfig.Stops))
end

function commands.Coins(player)
	Profiles.addCoins(player, 2000)
end

function commands.Weapons(player)
	for _, id in WeaponConfig.Order do
		Profiles.giveWeapon(player, id)
	end
end

-- Con el modo dueño quitado se juega (y se paga) como todo el mundo.
function commands.Owner(player)
	Profiles.setOwner(player, not Profiles.isOwner(player))
	State.notice(player, if Profiles.isOwner(player) then "Modo dueño: todo gratis" else "Modo normal", "Info")
end

function commands.Fuel()
	Boat.addFuel(1000)
end

function commands.Items(player)
	for id in ItemConfig.Items do
		Items.give(player, id, 2)
	end
end

function commands.Crown(player, id)
	player:SetAttribute("Crown", if type(id) == "string" then id else nil)
end

function commands.God(player)
	player:SetAttribute("God", if player:GetAttribute("God") then nil else true)
end

function Dev.start()
	if not RunService:IsStudio() then
		return
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = "DevCommand"
	remote.Parent = ReplicatedStorage
	remote.OnServerEvent:Connect(function(player: Player, name: any, value: any)
		local command = if type(name) == "string" then commands[name] else nil
		if command then
			command(player, value)
		end
	end)
end

return Dev
