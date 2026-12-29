--!strict
-- Lobby: campo de tiro (muñecos y armas prestadas) y circuito del delfín contra reloj.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local World = require(script.Parent.Parent.World)
local Monsters = require(script.Parent.Monsters)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)

local Practice = {}
local GROUP = "Practica"

local function dummies(spots: { Vector3 })
	for _, spot in spots do
		Monsters.spawn("muneco", 1, spot, { Group = GROUP })
	end
	table.insert(Monsters.Died, function(m)
		if m.Group == GROUP then
			task.wait(1.6)
			Monsters.spawn("muneco", 1, m.Home, { Group = GROUP })
		end
	end)
end

-- Nadie llega al lobby con ellas: se cogen de su pedestal y se quedan en la mano hasta zarpar.
local function pedestals(list: { { Weapon: string, Part: Part } })
	for _, entry in list do
		local prompt = entry.Part:FindFirstChild("EquiparArma") :: ProximityPrompt?
		if prompt then
			prompt.Triggered:Connect(function(player)
				if not player:GetAttribute("InVoyage") and Profiles.isAlive(player) then
					Profiles.giveWeapon(player, entry.Weapon)
					Net.event("Reward"):FireClient(player, "Equip", entry.Weapon)
				end
			end)
		end
	end
end

type Best = { Name: string, Time: number }

local function race(info: { Start: Vector3, Finish: Vector3, Board: TextLabel })
	local started: { [Player]: number } = {}
	local best: { [number]: Best } = {}

	local function refresh()
		local list: { Best } = {}
		for _, entry in best do
			table.insert(list, entry)
		end
		table.sort(list, function(a: Best, b: Best)
			return a.Time < b.Time
		end)
		local lines = { "<b>DOLPHIN CIRCUIT</b>" }
		for index = 1, 5 do
			local entry = list[index]
			table.insert(
				lines,
				if entry then `{index}. {entry.Name}  {string.format("%.2f", entry.Time)} s` else `{index}. ---`
			)
		end
		info.Board.Text = table.concat(lines, "\n")
	end
	refresh()

	RunService.Heartbeat:Connect(function()
		for _, player in Players:GetPlayers() do
			local root = Profiles.root(player)
			if not root or player:GetAttribute("InVoyage") then
				started[player] = nil
				continue
			end
			local fromStart = root.Position - info.Start
			if math.abs(fromStart.X) < 9 and math.abs(fromStart.Z) < 9 and math.abs(fromStart.Y) < 14 then
				-- El reloj corre desde que sales de la plataforma.
				if started[player] ~= 0 then
					started[player] = 0
					player:SetAttribute("RaceStart", 0)
				end
			elseif started[player] == 0 then
				started[player] = os.clock()
				player:SetAttribute("RaceStart", Workspace:GetServerTimeNow())
			end
			local begin = started[player]
			if begin and begin > 0 then
				local toFinish = root.Position - info.Finish
				if math.abs(toFinish.X) < 9 and math.abs(toFinish.Z) < 9 and math.abs(toFinish.Y) < 12 then
					local elapsed = os.clock() - begin
					started[player] = nil
					player:SetAttribute("RaceStart", nil)
					local record = best[player.UserId]
					if not record or elapsed < record.Time then
						best[player.UserId] = { Name = player.DisplayName, Time = elapsed }
						refresh()
						State.notice(player, `Personal best! {string.format("%.2f", elapsed)} s`, "Good")
					else
						State.notice(player, `Time: {string.format("%.2f", elapsed)} s`, "Info")
					end
					Net.event("FxEvent"):FireAllClients("Confetti", info.Finish + Vector3.new(0, 6, 0))
				elseif os.clock() - begin > 120 then
					started[player] = nil
					player:SetAttribute("RaceStart", nil)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		started[player] = nil
	end)
end

function Practice.start()
	task.spawn(function()
		while not World.Lobby do
			task.wait(0.1)
		end
		local lobby = World.Lobby :: any
		dummies(lobby.Dummies)
		pedestals(lobby.Pedestals)
		race(lobby.Race)
	end)
end

return Practice
