--!strict
-- Lee la bolsa de un jugador. Vive en Player.Bag: un atributo por hueco, "mango:2" (objeto:cantidad).
-- Solo el servidor escribe en ella (server/Services/Items).
local ItemConfig = require(script.Parent.Config.ItemConfig)

local Bag = {}

Bag.NAME = "Bag"

-- Qué hay en un hueco: id y cantidad (nil, 0 si está vacío).
function Bag.slot(player: Player, index: number): (string?, number)
	local folder = player:FindFirstChild(Bag.NAME)
	local value = folder and folder:GetAttribute("S" .. index)
	if type(value) ~= "string" then
		return nil, 0
	end
	local id, count = string.match(value, "^(%w+):(%d+)$")
	if not id or not ItemConfig.Items[id] then
		return nil, 0
	end
	return id, tonumber(count) or 0
end

-- ¿Sirve para curarse?
function Bag.heals(id: string): boolean
	local item = ItemConfig.Items[id]
	return item ~= nil and (item.Heal > 0 or item.Regen ~= nil)
end

-- Lo que gasta la tecla de curarse: el primer hueco con una curación.
function Bag.first(player: Player): number?
	for index = 1, ItemConfig.Slots do
		local id = Bag.slot(player, index)
		if id and Bag.heals(id) then
			return index
		end
	end
	return nil
end

-- Cuántos lleva de un objeto.
function Bag.count(player: Player, id: string): number
	local total = 0
	for index = 1, ItemConfig.Slots do
		local has, count = Bag.slot(player, index)
		total += if has == id then count else 0
	end
	return total
end

return Bag
