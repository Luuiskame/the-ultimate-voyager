--!strict
-- Lo que se paga con Robux en la tienda del lobby: armas (LobbyShopConfig), auras y skins (CosmeticConfig).
--
-- La compra la pide el cliente (Ui/LobbyShopUi). Aquí solo se mira quién tiene qué, y se mira cada vez
-- que importa (al entrar, al aparecer y al comprar) en vez de guardarlo: un pase puede dejar de ser tuyo
-- (prueba gratis que termina, reembolso...).
--
-- A quien creó el juego no se le mira: Roblox le da por comprados todos sus pases, y entraría al lobby con todas las armas.
-- Lo suyo lo decide el modo dueño (Profiles).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local Locker = require(ReplicatedStorage.Shared.Locker)
local LobbyShopConfig = require(ReplicatedStorage.Shared.Config.LobbyShopConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local Lockers = require(script.Parent.Lockers)
local Profiles = require(script.Parent.Profiles)

local TRIES = 3 -- si Roblox no contesta, se le vuelve a preguntar: puede que acaben de pagar

local LobbyShop = {}

-- Pregunta por todos los pases a la vez: así Roblox los junta en menos peticiones. `found` recibe cada respuesta.
local function ask(player: Player, passes: { { Id: string, Pass: number } }, found: (id: string, owns: boolean) -> ())
	if Profiles.madeGame(player) then
		return
	end
	local left = 0
	for _, item in passes do
		if item.Pass <= 0 then
			continue
		end
		left += 1
		task.spawn(function()
			local ok, owns = false, false
			for try = 1, TRIES do
				ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.Pass)
				end)
				if ok or try == TRIES or not player.Parent then
					break
				end
				task.wait(try)
			end
			if ok and player.Parent then
				found(item.Id, owns)
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
end

function LobbyShop.refresh(player: Player)
	ask(player, LobbyShopConfig.Items :: any, function(id, owns)
		player:SetAttribute("Owns_" .. id, if owns then true else nil)
	end)
	if player.Parent then
		Profiles.syncPaid(player)
	end
end

local function refreshLooks(player: Player)
	ask(player, CosmeticConfig.List :: any, function(id, owns)
		Lockers.setBought(player, id, owns)
	end)
end

function LobbyShop.watch(player: Player)
	player.CharacterAdded:Connect(function()
		LobbyShop.refresh(player)
	end)
	task.spawn(refreshLooks, player)
	LobbyShop.refresh(player)
end

function LobbyShop.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, pass: number, paid: boolean)
		if not paid then
			return
		end
		for _, item in CosmeticConfig.List do
			if item.Pass == pass then
				refreshLooks(player)
				Lockers.wear(player, item.Id) -- se estrena al momento
				return
			end
		end
		LobbyShop.refresh(player)
	end)
	-- Sin pase creado no hay nada que comprar: en Studio se puede poner y quitar gratis para probarlo.
	Net.event("LobbyShopTry").OnServerEvent:Connect(function(player: Player, id: any)
		if not RunService:IsStudio() or type(id) ~= "string" then
			return
		end
		local look = CosmeticConfig.Items[id]
		if look then
			if look.Robux and look.Pass == 0 then
				local has = Locker.has(player, id)
				Lockers.setBought(player, id, not has)
				if not has then
					Lockers.wear(player, id)
				end
			end
			return
		end
		for _, item in LobbyShopConfig.Items do
			if item.Id == id and item.Pass == 0 then
				local name = "Owns_" .. id
				player:SetAttribute(name, if player:GetAttribute(name) then nil else true)
				Profiles.syncPaid(player)
			end
		end
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(LobbyShop.watch, player)
	end
	Players.PlayerAdded:Connect(LobbyShop.watch)
end

return LobbyShop
