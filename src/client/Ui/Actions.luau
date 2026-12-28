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

-- Segundos que quedan pegado a una telaraña (0 = suelto).
function Actions.web(): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return math.max(number(root, "WebUntil") - time(), 0)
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
	if alt.Cooldown <= 0 then
		return 1, alt.Name
	end
	return 1 - math.clamp((number(humanoid, "Alt" .. slot) - time()) / alt.Cooldown, 0, 1), alt.Name
end

-- Balas del arma que llevas en la mano: en el cargador y en reserva (nil = infinitas), y si está recargando.
-- Si no usa balas, no devuelve nada.
export type Ammo = { Mag: number, Reserve: number?, Low: boolean, Full: boolean, Reloading: boolean }
function Actions.ammo(): Ammo?
	local humanoid = Input.humanoid()
	local slot = number(humanoid, "Slot")
	local id = WeaponStats.idOfSlot(slot)
	local loadout = player:FindFirstChild("Loadout")
	local item = id and loadout and loadout:FindFirstChild(id)
	if not id or not item then
		return nil
	end
	local stats = WeaponStats.resolve(id, item)
	if stats.Mag <= 0 then
		return nil
	end
	local mag = number(humanoid, "Mag" .. slot)
	local free = stats.InfiniteReserve or player:GetAttribute("FreeAmmo") == true
	return {
		Mag = mag,
		Reserve = if free then nil else number(humanoid, "Res" .. slot),
		Low = mag <= math.max(1, stats.Mag * 0.2),
		Full = mag >= stats.Mag,
		Reloading = number(humanoid, "ReloadEnd") > 0,
	}
end

-- Recarga de curarse, lo que se va a gastar (la primera curación de la bolsa) y cuántas quedan.
function Actions.heal(): (number, string?, number)
	local left = number(player, "HealReady") - Workspace:GetServerTimeNow()
	local ratio = 1 - math.clamp(left / ItemConfig.Cooldown, 0, 1)
	local first = Bag.first(player)
	local id = if first then Bag.slot(player, first) else nil
	if not id then
		return ratio, nil, 0
	end
	return ratio, id, Bag.count(player, id)
end

return Actions
