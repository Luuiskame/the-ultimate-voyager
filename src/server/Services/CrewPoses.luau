--!strict
-- Dónde está cada tripulante RESPECTO A LA CUBIERTA, para que los demás lo dibujen sobre su barco.
--
-- Por qué hace falta: cada cliente predice el barco (lo ve en el presente), pero a los compañeros los
-- recibe con retraso. A 60 studs/s son entre 6 y 10 studs: se les vería resbalar por la popa.
-- Es solo para dibujar; lo recibe client/View/Mates. La posición que cuenta sigue siendo la física.
--
-- Y, más despacio, dónde está cada quien en el mundo ("CrewSpots"): a cada jugador solo se le carga lo que tiene cerca, así que
-- de un compañero lejano no llega ni el personaje. Con eso se le señala en pantalla (client/Ui/MateUi).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local Boat = require(script.Parent.Boat)
local Profiles = require(script.Parent.Profiles)

local CrewPoses = {}

local TAU = math.pi * 2
local HEADER, STRIDE = 8, 22

local function heading(cframe: CFrame): number
	local _, yaw = cframe:ToOrientation()
	return yaw
end

local SPOT = 20

local function sendSpots(remote: UnreliableRemoteEvent)
	if #Players:GetPlayers() < 2 then
		return -- a solas, no hay a quién buscar
	end
	local spots: { { Id: number, At: Vector3 } } = {}
	for _, player in Players:GetPlayers() do
		local root = Profiles.root(player)
		if root and player:GetAttribute("InVoyage") == true and Profiles.isAlive(player) then
			table.insert(spots, { Id = player.UserId, At = root.Position })
		end
	end
	if #spots == 0 then
		return
	end
	local packet = buffer.create(#spots * SPOT)
	for index, spot in spots do
		local at = (index - 1) * SPOT
		buffer.writef64(packet, at, spot.Id)
		buffer.writef32(packet, at + 8, spot.At.X)
		buffer.writef32(packet, at + 12, spot.At.Y)
		buffer.writef32(packet, at + 16, spot.At.Z)
	end
	remote:FireAllClients(packet)
end

function CrewPoses.start()
	local remote, spots = Net.unreliable("CrewPoses"), Net.unreliable("CrewSpots")
	task.spawn(function()
		while true do
			task.wait(1 / GameConfig.CrewSpotRate)
			sendSpots(spots)
		end
	end)
	local accumulated = 0
	RunService.PostSimulation:Connect(function(dt)
		accumulated += dt
		local interval = 1 / GameConfig.CrewPoseRate
		if accumulated < interval then
			return
		end
		accumulated %= interval
		local boat = Boat.Root
		if not boat or #Players:GetPlayers() < 2 then
			return
		end
		local aboard: { { Player: Player, Root: BasePart } } = {}
		for _, player in Players:GetPlayers() do
			local root = Profiles.root(player)
			if root and (root:GetAttribute("OnBoat") == true or root:GetAttribute("Helm") == true) then
				table.insert(aboard, { Player = player, Root = root })
			end
		end
		if #aboard == 0 then
			return
		end
		local packet = buffer.create(HEADER + #aboard * STRIDE)
		buffer.writef64(packet, 0, os.clock())
		for index, entry in aboard do
			local at = HEADER + (index - 1) * STRIDE
			local position = boat.CFrame:PointToObjectSpace(entry.Root.Position)
			local yaw = (heading(entry.Root.CFrame) - heading(boat.CFrame)) % TAU
			buffer.writef64(packet, at, entry.Player.UserId)
			buffer.writef32(packet, at + 8, position.X)
			buffer.writef32(packet, at + 12, position.Y)
			buffer.writef32(packet, at + 16, position.Z)
			buffer.writeu16(packet, at + 20, math.floor(yaw / TAU * 65535))
		end
		remote:FireAllClients(packet)
	end)
end

return CrewPoses
