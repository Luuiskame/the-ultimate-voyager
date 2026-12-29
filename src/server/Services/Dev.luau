--!strict
-- Atajos de prueba. SOLO funcionan dentro de Studio; en el juego publicado este módulo no hace nada.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local HallConfig = require(ReplicatedStorage.Shared.Config.HallConfig)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local TrophyConfig = require(ReplicatedStorage.Shared.Config.TrophyConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Boat = require(script.Parent.Boat)
local Champions = require(script.Parent.Champions)
local Items = require(script.Parent.Items)
local Lockers = require(script.Parent.Lockers)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)
local Trophies = require(script.Parent.Trophies)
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
	State.notice(player, if Profiles.isOwner(player) then "Owner mode: everything is free" else "Normal mode", "Info")
end

function commands.Fuel()
	Boat.addFuel(1000)
end

function commands.Items(player)
	for id in ItemConfig.Items do
		Items.give(player, id, 2)
	end
end

-- Se la pone hasta que cambien las listas o gane otra vez.
function commands.Crown(player, id)
	for _, trophy in TrophyConfig do
		Trophies.set(player, trophy.Id, trophy.Id == id)
	end
end

-- Su puesto en el Top 10, o ninguno, hasta que cambien las listas.
function commands.Rank(player, place)
	player:SetAttribute("Rank", if type(place) == "number" and place > 0 then place else nil)
end

-- "Day": ya es otro día. "Hour": ha jugado una hora más. "All": todas las auras y skins, o ninguna.
function commands.Locker(player, what)
	Lockers.rehearse(player, tostring(what))
end

-- Una victoria, como si acabara de abrir el último cofre. "Bosses": habiendo vencido a todos los jefes.
function commands.Win(player, kind)
	Champions.win(player, DateTime.now().UnixTimestampMillis, kind == "Bosses")
end

-- El Salón de la Fama con `count` personas de mentira (hasta 50). Los números negativos no son de nadie: salen sin retrato.
local CAST = {
	{ Id = 156, Name = "builderman" },
	{ Id = 261, Name = "Shedletsky" },
	{ Id = 1, Name = "Roblox" },
	{ Id = -1, Name = "Marinera_de_Agua_Dulce" },
	{ Id = 2, Name = "John Doe" },
	{ Id = -2, Name = "Tito" },
	{ Id = 3, Name = "Jane Doe" },
	{ Id = -3, Name = "xX_CapitanPulpo_Xx" },
	{ Id = -4, Name = "Lola" },
	{ Id = -5, Name = "ElTerrorDeLosSieteMares" },
}
function commands.Hall(_player, count)
	local rows = {}
	for index = 1, if type(count) == "number" then math.clamp(count, 0, HallConfig.Board) else #CAST do
		local who = CAST[index] or { Id = -index, Name = CAST[index % #CAST + 1].Name .. index }
		table.insert(rows, {
			Id = who.Id,
			Name = who.Name,
			Wins = math.floor(30 / index ^ 1.4) + 1,
			At = 1_798_000_000 + (index * 7 % 11) * 50_000,
		})
	end
	Champions.rehearse(rows)
end

-- Cae ahora mismo, para probar las vidas.
function commands.Down(player)
	local humanoid = Profiles.humanoid(player)
	if humanoid then
		humanoid.Health = 0
	end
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
