--!strict
-- Arranque del cliente. La simulación (movimiento, barco, armas) corre igual que en el servidor;
-- todo lo demás de esta carpeta es presentación: cámara, dibujos, sonido e interfaz.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local Controllers = script.Controllers
local Ui = script.Ui
local View = script.View

local Net = require(ReplicatedStorage.Shared.Net)
local Simulation = require(ReplicatedStorage.Shared.Simulation)
local Audio = require(Controllers.Audio)
local CameraController = require(Controllers.CameraController)
local Input = require(Controllers.Input)

Simulation.start()
Audio.start()
Input.start()
CameraController.start()

for _, module in
	{
		-- Mundo y personajes
		View.Fx,
		View.Mates,
		View.Rigs,
		View.BodyView,
		View.SwimView,
		View.MonsterView,
		View.RingView,
		View.SipView,
		View.WeaponView,
		View.CrownView,
		View.RankView,
		View.AuraView,
		View.NameView,
		View.NpcView,
		View.DropView,
		View.BoatView,
		View.BossView,
		View.WorldView,
		View.Lanterns,
		View.HallView,
		View.PosterView,
		View.ShopView,
		View.SkyView,
		View.FarView,
		View.SeaView,
		View.TrailView,
		-- Interfaz
		Ui.TravelUi,
		Ui.CombatText,
		Ui.Hud,
		Ui.GuideUi,
		Ui.AimUi,
		Ui.HuntUi,
		Ui.MateUi,
		Ui.Notices,
		Ui.DialogueUi,
		Ui.CrewUi,
		Ui.ReviveUi,
		Ui.ShopUi,
		Ui.LobbyShopUi,
		Ui.BagUi,
		Ui.GiftUi,
		Ui.RewardUi,
		Ui.HelpUi,
		Ui.EndingUi,
		Ui.CineUi,
		Controllers.Touch,
	}
do
	local loaded = (require :: any)(module)
	loaded.start()
end

Net.event("LookAt").OnClientEvent:Connect(CameraController.look)

-- Música: la decide el servidor según lo que esté pasando.
local state = ReplicatedStorage:WaitForChild("State")
local player = game:GetService("Players").LocalPlayer
local function music()
	local name = state:GetAttribute("Music") :: string? or "Lobby"
	Audio.music(if player:GetAttribute("InVoyage") == true then name else "Lobby")
end
state:GetAttributeChangedSignal("Music"):Connect(music)
player:GetAttributeChangedSignal("InVoyage"):Connect(music)
music()

-- El chat de Roblox va arriba a la izquierda; un poco más bajo para que no tape el juego.
task.spawn(function()
	local window = game:GetService("TextChatService"):WaitForChild("ChatWindowConfiguration", 20)
	if window and window:IsA("ChatWindowConfiguration") then
		window.HeightScale = 0.7
		window.WidthScale = 0.85
	end
end)

-- Al arrancar, Roblox puede no estar listo todavía: se insiste unos segundos.
local function showCore(kind: Enum.CoreGuiType, visible: boolean)
	for _ = 1, 20 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, visible) then
			return
		end
		task.wait(0.25)
	end
end

-- Nuestra interfaz sustituye a la barra de vida y a la mochila.
for _, kind in { Enum.CoreGuiType.Health, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu } do
	task.spawn(showCore, kind, false)
end

-- La lista de jugadores de Roblox se queda con los toques de la esquina de arriba a la derecha aunque no se vea nada, y con el
-- dedo ahí se gira la cámara: en táctil, fuera.
local function playerList()
	showCore(Enum.CoreGuiType.PlayerList, UserInputService.PreferredInput ~= Enum.PreferredInput.Touch)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(playerList)
task.spawn(playerList)
