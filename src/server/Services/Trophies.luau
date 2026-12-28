--!strict
-- La corona que lleva cada quien (TrophyConfig): la de más valor de las que tenga ahora mismo. Viaja en el atributo
-- "Crown" del jugador y la dibuja el cliente (View/CrownView). Quién tiene derecho a cuál lo decide Services/Champions.
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TrophyConfig = require(ReplicatedStorage.Shared.Config.TrophyConfig)

local Trophies = {}

local owned: { [Player]: { [string]: boolean } } = {}
local given: { [Player]: { [string]: boolean } } = {} -- insignias que ya se han pedido para esta persona

-- Entrega la insignia de esa corona, si tiene una. A quien ya la tenga no le hace nada.
local function badge(player: Player, trophy: TrophyConfig.Trophy)
	local done = given[player] or {}
	given[player] = done
	if trophy.Badge == 0 or done[trophy.Id] then
		return
	end
	done[trophy.Id] = true
	task.spawn(function()
		local ok, problem = pcall(function()
			if not BadgeService:UserHasBadgeAsync(player.UserId, trophy.Badge) then
				BadgeService:AwardBadgeAsync(player.UserId, trophy.Badge)
			end
		end)
		if not ok then
			warn("No se pudo entregar la insignia:", problem)
		end
	end)
end

-- Da una corona o la quita.
function Trophies.set(player: Player, id: string, has: boolean)
	if not player.Parent then
		return
	end
	local mine = owned[player] or {}
	owned[player] = mine
	mine[id] = has
	local best: string? = nil
	for _, trophy in TrophyConfig do
		if mine[trophy.Id] then
			best = trophy.Id
			badge(player, trophy)
		end
	end
	player:SetAttribute("Crown", best)
end

function Trophies.start()
	Players.PlayerRemoving:Connect(function(player)
		owned[player], given[player] = nil, nil
	end)
end

return Trophies
