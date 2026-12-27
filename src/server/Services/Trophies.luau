--!strict
-- Coronas por logros (TrophyConfig). La que tengas viaja en el atributo "Crown" del jugador y la dibuja
-- el cliente (View/CrownView).
local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TrophyConfig = require(ReplicatedStorage.Shared.Config.TrophyConfig)

local Trophies = {}

local function rank(id: any): number
	for index, trophy in TrophyConfig do
		if trophy.Id == id then
			return index
		end
	end
	return 0
end

local function wear(player: Player, id: string)
	if rank(id) > rank(player:GetAttribute("Crown")) then
		player:SetAttribute("Crown", id)
	end
end

function Trophies.award(player: Player, id: string)
	wear(player, id)
	local trophy = TrophyConfig[rank(id)]
	if trophy and trophy.Badge > 0 then
		local ok, problem = pcall(function()
			return BadgeService:AwardBadgeAsync(player.UserId, trophy.Badge)
		end)
		if not ok then
			warn("No se pudo entregar la insignia:", problem)
		end
	end
end

local function load(player: Player)
	for _, trophy in TrophyConfig do
		if trophy.Badge > 0 then
			local ok, has = pcall(function()
				return BadgeService:UserHasBadgeAsync(player.UserId, trophy.Badge)
			end)
			if ok and has and player.Parent then
				wear(player, trophy.Id)
			end
		end
	end
end

function Trophies.start()
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerAdded:Connect(load)
end

return Trophies
