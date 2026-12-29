--!strict
-- Lo que dispara el barco solo: las torretas y las minas (mejoras de la tienda) y los cañones de la batalla final.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Boat = require(script.Parent.Boat)
local Combat = require(script.Parent.Combat)
local Monsters = require(script.Parent.Monsters)
local Types = require(script.Parent.Monsters.Types)
local State = require(script.Parent.State)

local BoatDefenses = {}

local nextMine = 0

-- Cuanto menor, antes le dispara. Primero los botes (tiburon) que aún están en el agua; lo que ya subió a
-- cubierta es, sobre todo, cosa de la tripulación.
local function urgency(m: Types.Monster, distance: number): number
	return distance * (if m.OnBoat then 3 elseif m.Def.Behavior == "Boarder" then 0.3 else 1)
end

-- Con toda la tripulación fuera, el barco también calla: si no, ganaría la pelea él solo mientras alguien paga su vuelta.
local function silent(): boolean
	return State.get("LastCall") ~= nil
end

local function turretStep(index: number)
	local root = Boat.Root
	if not root or silent() then
		return
	end
	local config = ShopConfig.Turret
	local muzzle = root.CFrame:PointToWorldSpace(BoatConfig.TurretSlots[index] + Vector3.new(0, 3.4, 0))
	local best, bestUrgency = nil, math.huge
	for _, m in Monsters.All do
		if MonsterConfig.Props[m.Def.Behavior] or m.State == "Shield" or m.State == "Dive" or m.State == "Under" then
			continue
		elseif m.Def.Behavior == "Leviathan" and Monsters.untouchable(m) then
			continue -- está en el fondo
		elseif m.Def.Behavior == "Puppeteer" or m.Def.Behavior == "Marionette" then
			continue -- la pelea final se gana a pie: con el barco pegado a la orilla la harían ellas solas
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

-- El bote más cerca de saltar a cubierta: los que ya se preparan van primero.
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

-- Lanza una mina desde la popa: revienta donde esté el bote al llegar y le corta el salto.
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

-- ¿Hay un piojito mordiéndole la mecha?
local function jammed(slot: number): boolean
	for _, m in Monsters.All do
		if m.Memory.Slot == slot and m.State == "Jam" then
			return true
		end
	end
	return false
end

-- Una banda dispara cuando tiene al Tragamares casi enfrente: arrimarle el costado es cosa de quien lleva el timón.
local function broadside(side: number): boolean
	local root = Boat.Root
	if not root or silent() then
		return false
	end
	local rules = BoatConfig.Cannon
	local heading = SimWorld.heading(root)
	for _, m in Monsters.All do
		if m.Def.Behavior ~= "Leviathan" or m.Dead or Monsters.untouchable(m) then
			continue
		end
		local center = Monsters.center(m)
		local offset = heading:PointToObjectSpace(center)
		local aside = math.deg(math.atan2(math.abs(offset.Z), offset.X * side))
		if offset.X * side < 8 or aside > rules.Arc or offset.Magnitude > rules.Range then
			continue
		end
		local each = #BoatConfig.CannonSlots / 2
		for index = 1, each do
			local slot = index + (if side > 0 then each else 0)
			task.delay((index - 1) * rules.Stagger, function()
				local boat = Boat.Root
				if not boat or m.Dead then
					return
				elseif jammed(slot) then
					Net.event("FxEvent"):FireAllClients("Jam", slot)
					return
				end
				local muzzle = boat.CFrame:PointToWorldSpace(BoatConfig.CannonSlots[slot] + Vector3.new(side * 5, 3, 0))
				local flight = (Monsters.center(m) - muzzle).Magnitude / rules.Speed
				Net.event("FxEvent"):FireAllClients("Cannon", slot, m.Id, flight)
				task.wait(flight)
				local way = Monsters.center(m) - muzzle
				Monsters.damage(m, rules.Damage, {
					Direction = Vector3.new(way.X, 0, way.Z).Unit,
					Knockback = 40,
					Kind = "Cannon",
				})
			end)
		end
		return true
	end
	return false
end

function BoatDefenses.start()
	for _, side in { -1, 1 } do
		task.spawn(function()
			while true do
				task.wait(0.1)
				if Boat.number("Cannons") > 0 and broadside(side) then
					task.wait(BoatConfig.Cannon.Reload)
				end
			end
		end)
	end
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
