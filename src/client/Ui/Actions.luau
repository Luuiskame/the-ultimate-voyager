--!strict
-- Lo que se recarga: el dash, el poder del arma y curarse. Lo leen los botones del HUD y los táctiles.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Bag = require(ReplicatedStorage.Shared.Bag)
local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)
local WeaponStats = require(ReplicatedStorage.Shared.WeaponStats)
local Input = require(script.Parent.Parent.Controllers.Input)

local player = Players.LocalPlayer
local Actions = {}

local function number(instance: Instance?, name: string): number
	local value = instance and instance:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- Cuánto dash queda (1 = todas las cargas) y si alcanza para uno.
function Actions.dash(): (number, boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local dash = MovementConfig.Dash
	local pending = math.max(number(root, "DashTat") - time(), 0) / dash.Recharge
	local charges = math.clamp(dash.Charges - pending, 0, dash.Charges)
	return charges / dash.Charges, charges >= 1
end

-- Recarga del poder del arma que llevas en la mano, y cómo se llama.
function Actions.power(): (number, string)
	local humanoid = Input.humanoid()
	local slot = number(humanoid, "Slot")
	local id = WeaponStats.idOfSlot(slot)
	local loadout = player:FindFirstChild("Loadout")
	local item = id and loadout and loadout:FindFirstChild(id)
	if not id or not item then
		return 1, "Poder"
	end
	local alt = WeaponStats.resolve(id, item).Alt
	if alt.Kind == "Fan" then
		return 1, alt.Name
	end
	return 1 - math.clamp((number(humanoid, "Alt" .. slot) - time()) / alt.Cooldown, 0, 1), alt.Name
end

-- Recarga de curarse, lo que se va a gastar (lo primero de la bolsa) y cuántos quedan.
function Actions.heal(): (number, ItemConfig.Item?, number)
	local left = number(player, "HealReady") - Workspace:GetServerTimeNow()
	local ratio = 1 - math.clamp(left / ItemConfig.Cooldown, 0, 1)
	local first = Bag.first(player)
	local id = if first then Bag.slot(player, first) else nil
	if not id then
		return ratio, nil, 0
	end
	return ratio, ItemConfig.Items[id], Bag.count(player, id)
end

return Actions
