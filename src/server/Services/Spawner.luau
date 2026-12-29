--!strict
-- Aparición de personajes (CharacterAutoLoads está apagado: aquí se decide cuándo y dónde).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local World = require(script.Parent.Parent.World)
local Profiles = require(script.Parent.Profiles)

local Spawner = {}

-- Lo rellena Voyage: qué hacer cuando muere alguien que está navegando.
Spawner.OnVoyageDeath = nil :: ((Player) -> ())?

local lobbyIndex = 0

local SHIELD = 2.5 -- segundos en los que nada daña a quien acaba de aparecer

local function prepare(player: Player, character: Model, protection: number)
	local function solid(part: Instance)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Players"
		end
	end
	for _, item in character:GetDescendants() do
		solid(item)
	end
	character.DescendantAdded:Connect(solid)
	-- La regeneración la lleva Services/Health.
	local regen = character:FindFirstChild("Health")
	if regen and regen:IsA("Script") then
		regen:Destroy()
	end

	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.MaxHealth = GameConfig.Health.Max + (player:GetAttribute("Hearts") :: number? or 0)
	humanoid.Health = humanoid.MaxHealth
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	Profiles.equipCharacter(player, humanoid, player:GetAttribute("LastSlot") :: number? or 1)

	local shield = Instance.new("ForceField")
	shield.Visible = false
	shield.Parent = character
	task.delay(protection, function()
		shield:Destroy()
	end)

	humanoid.Died:Once(function()
		player:SetAttribute("LastSlot", humanoid:GetAttribute("Slot"))
		if player:GetAttribute("InVoyage") then
			if Spawner.OnVoyageDeath then
				Spawner.OnVoyageDeath(player)
			end
		else
			task.wait(GameConfig.Respawn.LobbyDelay)
			if player.Parent and not player:GetAttribute("InVoyage") then
				Spawner.lobby(player)
			end
		end
	end)
end

-- A cada jugador solo se le carga el mapa cercano: si va a aparecer lejos, primero se le manda ese trozo.
local function preload(player: Player, position: Vector3)
	local root = Profiles.root(player)
	if root and (root.Position - position).Magnitude < 400 then
		return
	end
	pcall(function()
		player:RequestStreamAroundAsync(position, 5)
	end)
end

-- `where`: el sitio, o quien lo diga. Cargar un personaje puede tardar un par de segundos y el barco no espera: se pregunta otra vez
-- cuando ya está.
function Spawner.at(player: Player, where: CFrame | () -> CFrame, protection: number?)
	local function place(): CFrame
		return if typeof(where) == "CFrame" then where else where()
	end
	preload(player, place().Position)
	if not player.Parent then
		return
	end
	player:LoadCharacterAsync()
	local character = player.Character
	if not character then
		return
	end
	prepare(player, character, protection or SHIELD)
	local frame = place()
	character:PivotTo(frame + Vector3.new(0, 4, 0))
	Net.event("LookAt"):FireClient(player, frame.LookVector)
end

function Spawner.lobby(player: Player)
	while not World.Lobby do
		task.wait(0.1)
	end
	local spawns = (World.Lobby :: any).Spawns
	lobbyIndex = lobbyIndex % #spawns + 1
	Spawner.at(player, spawns[lobbyIndex])
end

-- Mueve a un personaje vivo (o lo crea si no lo está).
function Spawner.move(player: Player, frame: CFrame)
	preload(player, frame.Position)
	local character = player.Character
	local root = Profiles.root(player)
	if not character or not root or not Profiles.isAlive(player) then
		Spawner.at(player, frame)
		return
	end
	for _, name in { "Slam", "GrapUntil", "BurstUntil", "DashUntil", "WebUntil", "PullUntil", "HaulUntil", "Boost" } do
		root:SetAttribute(name, 0)
	end
	root:SetAttribute("SlideOn", false)
	root:SetAttribute("Vault", Vector3.zero)
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(frame + Vector3.new(0, 4, 0))
	Net.event("LookAt"):FireClient(player, frame.LookVector)
end

return Spawner
