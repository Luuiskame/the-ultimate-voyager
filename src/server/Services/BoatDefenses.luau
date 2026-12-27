--!strict
-- Mejoras de combate del barco: torretas automáticas y minas que salen al encuentro de los tiburones.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Boat = require(script.Parent.Boat)
local Combat = require(script.Parent.Combat)
local Monsters = require(script.Parent.Monsters)
local Types = require(script.Parent.Monsters.Types)

local BoatDefenses = {}

local nextMine = 0

-- Cuanto menor, antes le dispara. Primero los tiburones que aún están en el agua; lo que ya subió a
-- cubierta es, sobre todo, cosa de la tripulación.
local function urgency(m: Types.Monster, distance: number): number
	return distance * (if m.OnBoat then 3 elseif m.Def.Behavior == "Boarder" then 0.3 else 1)
end

local function turretStep(index: number)
	local root = Boat.Root
	if not root then
		return
	end
	local config = ShopConfig.Turret
	local muzzle = root.CFrame:PointToWorldSpace(BoatConfig.TurretSlots[index] + Vector3.new(0, 3.4, 0))
	local best, bestUrgency = nil, math.huge
	for _, m in Monsters.All do
		if m.Def.Behavior == "Dummy" or m.State == "Shield" or m.State == "Dive" or m.State == "Under" then
			continue
		end
		local center = Monsters.center(m)
		local distance = (center - muzzle).Magnitude
		local score = urgency(m, distance)
		if
			distance < config.Range
			and score < bestUrgency
			and not Workspace:Raycast(muzzle, (center - muzzle) * 0.96, SimWorld.solidParams)
		then
			best, bestUrgency = m, score
		end
	end
	if best then
		local direction = Monsters.center(best) - muzzle
		Net.unreliable("TurretShot"):FireAllClients(index, best.Id, Monsters.center(best))
		Monsters.damage(best, config.Damage, {
			Direction = Vector3.new(direction.X, 0, direction.Z).Unit,
			Knockback = 6,
			Kind = "Turret",
		})
	end
end

-- El tiburón más cerca de saltar a cubierta: los que ya se preparan van primero.
local function shark(): Types.Monster?
	local best, bestScore = nil, math.huge
	for _, m in Monsters.All do
		if m.Def.Behavior ~= "Boarder" or m.OnBoat or m.Dead then
			continue
		end
		local distance = Boat.hullDistance(m.Position)
		local score = distance + (if m.State == "Windup" then -200 else 0)
		if distance < ShopConfig.Mines.Reach and score < bestScore then
			best, bestScore = m, score
		end
	end
	return best
end

-- Lanza una mina desde la popa: revienta donde esté el tiburón al llegar y le corta el salto.
local function throwMine(): boolean
	local root, target = Boat.Root, shark()
	if not root or not target then
		return false
	end
	local config = ShopConfig.Mines
	nextMine += 1
	local id = nextMine
	local from = root.CFrame:PointToWorldSpace(Vector3.new(0, 9, BoatConfig.Hull.Z / 2))
	Net.event("FxEvent"):FireAllClients("Mine", from, target.Id, config.Flight, id)
	task.delay(config.Flight, function()
		local at = Monsters.center(target)
		Net.event("FxEvent"):FireAllClients("MineBoom", at, id)
		if target.Dead or target.OnBoat then
			return
		end
		Combat.explode(at, config.Radius, config.Damage, 50, nil, "Mine")
		if not target.Dead then
			Monsters.scare(target)
		end
	end)
	return true
end

function BoatDefenses.start()
	task.spawn(function()
		while true do
			task.wait(ShopConfig.Turret.FireDelay)
			for index = 1, math.min(Boat.number("Turret"), #BoatConfig.TurretSlots) do
				turretStep(index)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.15)
			if Boat.number("Mines") > 0 and throwMine() then
				task.wait(ShopConfig.Mines.Interval)
			end
		end
	end)
end

return BoatDefenses
