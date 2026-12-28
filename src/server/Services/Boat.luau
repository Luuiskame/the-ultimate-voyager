--!strict
-- El barco de la tripulación: aparecer, combustible, mejoras y pasarelas.
-- No tiene vida: los bichos no lo atacan, suben a por la tripulación.
-- Cómo se mueve está en Shared/Simulation/BoatSim. Las torretas y trampas, en BoatDefenses.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local ShopConfig = require(ReplicatedStorage.Shared.Config.ShopConfig)
local BoatModel = require(script.Parent.Parent.World.BoatModel)
local BoatSim = require(ReplicatedStorage.Shared.Simulation.BoatSim)
local Profiles = require(script.Parent.Profiles)

local Boat = {}

Boat.Model = nil :: Model?
Boat.Root = nil :: BasePart?
-- Alguien quiere echar combustible en la caldera (lo atiende Loot).
Boat.OnFeed = nil :: ((Player) -> ())?

local UPGRADES = { "Turret", "Spikes", "Mines", "Engine", "Tank" }

local function number(name: string): number
	local root = Boat.Root
	local value = root and root:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

Boat.number = number

function Boat.dockFrame(stop: RouteConfig.Stop): CFrame
	return CFrame.new(
		stop.Center.X + stop.BoatSpot.X,
		RouteConfig.WaterLevel + BoatConfig.RideHeight,
		stop.Center.Z + stop.BoatSpot.Y
	)
end

local function wire(model: Model)
	local feed = model:FindFirstChild("EcharCombustible", true) :: ProximityPrompt
	feed.Triggered:Connect(function(player)
		if Boat.OnFeed then
			Boat.OnFeed(player)
		end
	end)
	local prompt = model:FindFirstChild("TomarTimon", true) :: ProximityPrompt
	prompt.Triggered:Connect(function(player)
		local root = Boat.Root
		if root and number("Driver") == 0 and Profiles.isAlive(player) and player:GetAttribute("InVoyage") then
			root:SetAttribute("Driver", player.UserId)
		end
	end)
end

function Boat.spawn(stop: RouteConfig.Stop)
	Boat.remove()
	local model = BoatModel.build(Boat.dockFrame(stop))
	local root = model.PrimaryPart :: BasePart
	root:SetAttribute("Driver", 0)
	root:SetAttribute("Throttle", 0)
	root:SetAttribute("Steer", 0)
	root:SetAttribute("Boosting", false)
	root:SetAttribute("Helm", "")
	root:SetAttribute("HelmAt", 0)
	root:SetAttribute("HelmDelay", 0)
	root:SetAttribute("Rudder", 0)
	root:SetAttribute("Fuel", BoatConfig.Fuel.Start)
	root:SetAttribute("FuelMax", BoatConfig.Fuel.Max)
	root:SetAttribute("SpeedMul", 1)
	for _, upgrade in UPGRADES do
		root:SetAttribute(upgrade, 0)
	end
	model.Parent = Workspace:WaitForChild(GameConfig.Folders.Boats)
	Boat.Model, Boat.Root = model, root
	wire(model)
end

function Boat.remove()
	if Boat.Model then
		Boat.Model:Destroy()
	end
	Boat.Model, Boat.Root = nil, nil
end

-- Lo que solo dura una pelea (Shared/Simulation/BoatSim): la zona de la que no se sale...
function Boat.leash(center: Vector3?, reach: number?)
	if Boat.Root then
		Boat.Root:SetAttribute("LeashAt", center)
		Boat.Root:SetAttribute("LeashReach", reach)
	end
end

-- ...lo que lo frena quien se le echa encima...
function Boat.drag(amount: number?)
	if Boat.Root then
		Boat.Root:SetAttribute("Drag", amount)
	end
end

-- ...el remolino...
function Boat.whirl(center: Vector3?, reach: number?, pull: number?, spin: number?)
	if Boat.Root then
		Boat.Root:SetAttribute("WhirlAt", center)
		Boat.Root:SetAttribute("WhirlReach", reach)
		Boat.Root:SetAttribute("WhirlPull", pull)
		Boat.Root:SetAttribute("WhirlSpin", spin)
	end
end

-- ...y un empujón, que se le pasa solo.
function Boat.shove(velocity: Vector3)
	local root = Boat.Root
	if root then
		root.AssemblyLinearVelocity += Vector3.new(velocity.X, 0, velocity.Z)
	end
end

-- Para la batalla final: tres cañones por banda y una caldera que no se apaga.
function Boat.arm()
	local root = Boat.Root
	if root and root:GetAttribute("Endless") ~= true then
		root:SetAttribute("Endless", true)
		root:SetAttribute("Cannons", #BoatConfig.CannonSlots)
		root:SetAttribute("Fuel", number("FuelMax"))
	end
end

-- Lo suelta de todo lo que le haga la batalla final.
function Boat.release()
	Boat.leash()
	Boat.drag()
	Boat.whirl()
end

-- Vuelve a un puerto conservando mejoras (tras un naufragio).
function Boat.returnTo(stop: RouteConfig.Stop)
	local model, root = Boat.Model, Boat.Root
	if not model or not root then
		return
	end
	Boat.release()
	root:SetAttribute("Driver", 0)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	model:PivotTo(Boat.dockFrame(stop))
	root:SetAttribute("Fuel", math.max(number("Fuel"), BoatConfig.Fuel.Start))
end

function Boat.position(): Vector3?
	return if Boat.Root then Boat.Root.Position else nil
end

-- Distancia horizontal de un punto al casco (0 = lo toca).
function Boat.hullDistance(position: Vector3): number
	local root = Boat.Root
	if not root then
		return math.huge
	end
	local point = root.CFrame:PointToObjectSpace(position)
	local half = BoatConfig.Hull / 2
	local dx = math.max(math.abs(point.X) - half.X, 0)
	local dz = math.max(math.abs(point.Z) - half.Z, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- Punto de la cubierta (local) -> mundo, para aparecer.
function Boat.spawnFrame(index: number): CFrame?
	local root = Boat.Root
	if not root then
		return nil
	end
	local spot = BoatConfig.Spawns[(index - 1) % #BoatConfig.Spawns + 1]
	return root.CFrame * CFrame.new(spot)
end

function Boat.isAboard(player: Player): boolean
	local root = Profiles.root(player)
	return root ~= nil and root:GetAttribute("OnBoat") == true
end

function Boat.addFuel(amount: number): number
	local root = Boat.Root
	if not root then
		return 0
	end
	local before = number("Fuel")
	local after = math.min(before + amount, number("FuelMax"))
	root:SetAttribute("Fuel", after)
	return after - before
end

-- Nivel actual y máximo de una mejora.
function Boat.upgradeLevel(upgrade: string): number
	return number(upgrade)
end

function Boat.applyUpgrade(upgrade: string)
	local root, model = Boat.Root, Boat.Model
	if not root or not model then
		return
	end
	local level = number(upgrade) + 1
	root:SetAttribute(upgrade, level)
	if upgrade == "Engine" then
		root:SetAttribute("SpeedMul", 1 + ShopConfig.Engine.SpeedPerLevel * level)
	elseif upgrade == "Tank" then
		root:SetAttribute("FuelMax", BoatConfig.Fuel.Max + ShopConfig.Tank.FuelPerLevel * level)
		Boat.addFuel(ShopConfig.Tank.FuelPerLevel)
	elseif upgrade == "Spikes" then
		local spikes = model:FindFirstChild("Puas")
		for _, part in if spikes then spikes:GetDescendants() else {} do
			if part:IsA("BasePart") then
				part.Transparency = 0
			end
		end
	end
end

local function setPlanks(model: Model, down: boolean)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name == "Pasarela" then
			part.CanCollide = down
			part.CanQuery = down
			part.Transparency = if down then 0 else 1
		end
	end
end

-- Va más de una persona a bordo: entonces el timón se obedece con un poco de retraso (Shared/Simulation/BoatSim). Da igual
-- quién lo lleve, o que no lo lleve nadie: así no cambia de tacto justo después de cogerlo.
local function carrying(): boolean
	local aboard = 0
	for _, player in Players:GetPlayers() do
		if Boat.isAboard(player) then
			aboard += 1
		end
	end
	return aboard > 1
end

function Boat.start()
	-- Quien se va, suelta el timón.
	Players.PlayerRemoving:Connect(function(player)
		if Boat.Root and number("Driver") == player.UserId then
			Boat.Root:SetAttribute("Driver", 0)
		end
	end)

	task.spawn(function()
		local planksDown: boolean? = nil
		local known: Model? = nil
		local carried = -math.huge
		while true do
			task.wait(0.2)
			local model, root = Boat.Model, Boat.Root
			if not model or not root then
				planksDown, known = nil, nil
				continue
			end
			if known ~= model then
				known, planksDown = model, nil
			end
			-- Pasarelas: solo cuando está quieto junto a un muelle.
			local _, distance = BoatSim.nearestDock(root.Position)
			local moored = distance < 26 and root.AssemblyLinearVelocity.Magnitude < 9
			if moored ~= planksDown then
				planksDown = moored
				setPlanks(model, moored)
			end
			-- Quien salta al agua suele volver enseguida: que el timón no cambie de tacto a cada rato.
			local now = os.clock()
			carried = if carrying() then now else carried
			local delay = if now - carried < 4 then BoatConfig.Helmsman.CrewDelay else 0
			if number("HelmDelay") ~= delay then
				root:SetAttribute("HelmDelay", delay)
			end
			-- Un piloto caído suelta el timón.
			local driver = Players:GetPlayerByUserId(number("Driver"))
			if number("Driver") ~= 0 and (not driver or not Profiles.isAlive(driver)) then
				root:SetAttribute("Driver", 0)
			end
		end
	end)
end

return Boat
