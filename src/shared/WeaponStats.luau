--!strict
-- Única puerta para leer los números de un arma: base + nivel + accesorios.
local UpgradeConfig = require(script.Parent.Config.UpgradeConfig)
local WeaponConfig = require(script.Parent.Config.WeaponConfig)

export type Stats = WeaponConfig.WeaponDef

local INTEGER_FIELDS: { [string]: boolean } = { Mag = true, Pellets = true, ReserveMax = true, ReserveStart = true }

local WeaponStats = {}
local cache: { [string]: Stats } = {}

function WeaponStats.idOfSlot(slot: number): string?
	return WeaponConfig.Order[slot]
end

function WeaponStats.slotOf(id: string): number
	return WeaponConfig.Weapons[id].Slot
end

function WeaponStats.base(id: string): Stats?
	return WeaponConfig.Weapons[id]
end

local function deepClone(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepClone(inner)
	end
	return copy
end

local function apply(stats: any, modifier: UpgradeConfig.Modifier)
	for field, factor in modifier.Mul or {} do
		if type(stats[field]) == "number" then
			stats[field] *= factor
		end
		-- El daño también escala el combo y el disparo secundario.
		if field == "Damage" then
			stats.Alt.Damage *= factor
			for _, step in stats.Combo do
				step.Damage *= factor
			end
			for _, extra in { "Chain", "Burn", "Burst" } do
				if stats[extra] then
					stats[extra].Damage *= factor
				end
			end
		end
	end
	for field, amount in modifier.Add or {} do
		if type(stats[field]) == "number" then
			stats[field] += amount
		end
	end
end

-- `item` es el objeto del arma en Player.Loadout (o nil para los valores base).
function WeaponStats.resolve(id: string, item: Instance?): Stats
	local base = WeaponConfig.Weapons[id]
	assert(base, "arma desconocida: " .. tostring(id))
	if not item then
		return base
	end

	local level = math.clamp((item:GetAttribute("Level") :: number?) or 1, 1, UpgradeConfig.MaxLevel)
	local key = id .. "|" .. level
	local equipped: { string } = {}
	for _, slot in UpgradeConfig.Slots do
		local attachment = (item:GetAttribute(slot) :: string?) or ""
		key ..= "|" .. attachment
		if attachment ~= "" then
			table.insert(equipped, attachment)
		end
	end

	local found = cache[key]
	if found then
		return found
	end

	local stats = deepClone(base)
	apply(stats, UpgradeConfig.Levels[level])
	for _, attachmentId in equipped do
		local attachment = UpgradeConfig.Attachments[attachmentId]
		if attachment and table.find(attachment.Fits, id) then
			apply(stats, attachment)
		end
	end
	for field in INTEGER_FIELDS do
		stats[field] = math.floor(stats[field] + 0.5)
	end
	cache[key] = stats
	return stats
end

-- Daño según la distancia.
function WeaponStats.falloff(stats: Stats, distance: number): number
	if distance <= stats.FalloffStart or stats.Range <= stats.FalloffStart then
		return 1
	end
	local alpha = math.clamp((distance - stats.FalloffStart) / (stats.Range - stats.FalloffStart), 0, 1)
	return 1 + (stats.FalloffMin - 1) * alpha
end

return WeaponStats
