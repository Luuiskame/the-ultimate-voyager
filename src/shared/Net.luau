--!strict
-- Mensajes entre servidor y cliente. Se declaran aquí y en ningún otro sitio.
-- (El movimiento, el barco y los disparos NO pasan por aquí: van por la simulación predicha.)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(script.Parent.Config.GameConfig)

local RELIABLE = {
	-- cliente -> servidor
	"WeaponHit", -- a qué bichos les diste con un disparo
	"WeaponBlast", -- dónde explotó tu proyectil
	"CrewAction", -- entrar/salir/tamaño/zarpar
	"ShopBuy",
	"ItemAction", -- usar, ordenar y soltar cosas de la bolsa
	"LobbyShopTry", -- solo en Studio: probar un objeto de pago sin haberlo creado todavía
	"GiftAction", -- quien creó el juego regala un arma o la retira
	"LockerAction", -- cobrar una recompensa, ponerse un aura o una skin, elegir qué se lleva sobre la cabeza
	"VoyageAction", -- volver al lobby, saltar diálogo...
	"ReviveAction", -- sin vidas: a quién se mira, a quién se trae de vuelta y si se está pagando
	-- servidor -> cliente
	"MonsterEvent", -- ataques, golpes y muertes de bichos
	"BossEvent",
	"FxEvent", -- explosiones, chapuzones, cofres...
	"Hurt",
	"Notice",
	"Dialogue",
	"Reward",
	"ShopOpen",
	"ShopResult",
	"GiftResult",
	"LookAt", -- orienta la cámara al aparecer
}
local UNRELIABLE = {
	"MonsterPoses",
	"CrewPoses", -- compañeros respecto a la cubierta
	"CrewSpots", -- dónde está cada compañero, por lejos que esté
	"TurretShot",
}

local folder: Folder
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = GameConfig.Folders.Remotes
	for _, name in RELIABLE do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	for _, name in UNRELIABLE do
		local remote = Instance.new("UnreliableRemoteEvent")
		remote.Name = name
		remote.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild(GameConfig.Folders.Remotes) :: Folder
end

local Net = {}

function Net.event(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Net.unreliable(name: string): UnreliableRemoteEvent
	return folder:WaitForChild(name) :: UnreliableRemoteEvent
end

return Net
