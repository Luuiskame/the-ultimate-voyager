--!strict
-- Objetos de pago de la tienda del lobby (LobbyShopConfig).
--
-- La compra la pide el cliente (Ui/LobbyShopUi). Aquí solo se mira quién tiene qué, y se mira cada vez
-- que importa (al entrar, al aparecer y al comprar) en vez de guardarlo: un pase puede dejar de ser tuyo
-- (prueba gratis que termina, reembolso...).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LobbyShopConfig = require(ReplicatedStorage.Shared.Config.LobbyShopConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local Profiles = require(script.Parent.Profiles)

local LobbyShop = {}

function LobbyShop.refresh(player: Player)
	for _, item in LobbyShopConfig.Items do
		if item.Pass > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.Pass)
			end)
			if ok and player.Parent then
				player:SetAttribute("Owns_" .. item.Id, if owns then true else nil)
			end
		end
	end
	if player.Parent then
		Profiles.syncPaid(player)
	end
end

function LobbyShop.watch(player: Player)
	player.CharacterAdded:Connect(function()
		LobbyShop.refresh(player)
	end)
	LobbyShop.refresh(player)
end

function LobbyShop.start()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, _pass: number, bought: boolean)
		if bought then
			LobbyShop.refresh(player)
		end
	end)
	-- Sin pase creado no hay nada que comprar: en Studio se puede poner y quitar gratis para probarlo.
	Net.event("LobbyShopTry").OnServerEvent:Connect(function(player: Player, id: any)
		if not RunService:IsStudio() or type(id) ~= "string" then
			return
		end
		for _, item in LobbyShopConfig.Items do
			if item.Id == id and item.Weapon and item.Pass == 0 then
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
