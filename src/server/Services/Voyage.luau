--!strict
-- Director del viaje de UNA tripulación: historia, islas, encuentros, muertes y puertos seguros.
--
-- Orden: Fiesta -> Aparición -> Defender -> Abordar -> (isla, isla, isla, ciudad) -> Final
-- Cada tramo corre en una corrutina con un "turno" (token): si la tripulación naufraga, el turno
-- cambia, la corrutina vieja se detiene sola y empieza otra desde el último puerto seguro.
--
-- Hay dos formas de empezar (ver Travel):
--   arrive   servidor de una tripulación: van llegando desde el lobby y se las espera.
--   launch   archivo local de Studio: el viaje corre en el mismo servidor que el lobby.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local StoryConfig = require(ReplicatedStorage.Shared.Config.StoryConfig)
local Bag = require(ReplicatedStorage.Shared.Bag)
local BoatSim = require(ReplicatedStorage.Shared.Simulation.BoatSim)
local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local World = require(script.Parent.Parent.World)
local Boat = require(script.Parent.Boat)
local Boss = require(script.Parent.Boss)
local Items = require(script.Parent.Items)
local Loot = require(script.Parent.Loot)
local Monsters = require(script.Parent.Monsters)
local Profiles = require(script.Parent.Profiles)
local Shop = require(script.Parent.Shop)
local Spawner = require(script.Parent.Spawner)
local State = require(script.Parent.State)
local Travel = require(script.Parent.Travel)

type Stop = RouteConfig.Stop

local Voyage = {}

Voyage.Active = false

local token = 0
local safeIndex = 1 -- último puerto seguro (índice en Stops)
local respawning: { [Player]: boolean } = {}
local encountersDone: { [number]: boolean } = {}
local wiping = false
local rescueUntil = 0 -- mientras dure, el último flotador gastado vale para todos los que caigan
local founders = 1 -- con cuántos se zarpó
local starting = false -- se está preparando el mar
local awaited = 1 -- cuántas personas zarparon del lobby
local invited: { number }? = nil -- quiénes (nadie más puede subir a este barco)
local shopsReady = false

-- Etapas en las que se reaparece en la isla de salida, no en el barco.
local ASHORE = { Fiesta = true, Aparicion = true, Defender = true, Zarpar = true }
local OBJ = StoryConfig.Objectives
local BOARDING = Vector3.new(0, 6, 4) -- centro de la cubierta (local al barco)

function Voyage.members(): { Player }
	local list: { Player } = {}
	for _, player in Players:GetPlayers() do
		-- Quien ya se está yendo al lobby no cuenta.
		if player:GetAttribute("InVoyage") and player:GetAttribute("Traveling") ~= "Puerto" then
			table.insert(list, player)
		end
	end
	return list
end

local function aliveMembers(): { Player }
	local list: { Player } = {}
	for _, player in Voyage.members() do
		if Profiles.isAlive(player) then
			table.insert(list, player)
		end
	end
	return list
end

local function current(mine: number): boolean
	return Voyage.Active and token == mine
end

-- Espera a que se cumpla algo. Devuelve false si el tramo dejó de ser válido.
local function waitFor(mine: number, condition: () -> boolean, limit: number?): boolean
	local began = os.clock()
	while current(mine) do
		if condition() then
			return true
		end
		if limit and os.clock() - began > limit then
			return true
		end
		task.wait(0.15)
	end
	return false
end

local function pause(mine: number, seconds: number): boolean
	task.wait(seconds)
	return current(mine)
end

local function say(key: string)
	local lines = StoryConfig.Lines[key]
	for _, player in Voyage.members() do
		Net.event("Dialogue"):FireClient(player, lines)
	end
end

local function title(stop: Stop)
	for _, player in Voyage.members() do
		Net.event("Notice"):FireClient(player, stop.Name, "Title", stop.Subtitle)
	end
end

local function dockPoint(stop: Stop): Vector3
	return stop.Center + Vector3.new(stop.PierTo.X, 6, stop.PierTo.Y)
end

local function distanceTo(stop: Stop): number
	local boat = Boat.position()
	local best = math.huge
	if boat then
		best = (boat - Boat.dockFrame(stop).Position).Magnitude
	end
	return best
end

local function anyoneOn(stop: Stop): boolean
	for _, player in aliveMembers() do
		local root = Profiles.root(player)
		if root and root:GetAttribute("OnBoat") ~= true then
			local offset = root.Position - stop.Center
			if Vector3.new(offset.X, 0, offset.Z).Magnitude < stop.Radius + 20 then
				return true
			end
		end
	end
	return false
end

local function someoneAboard(): boolean
	for _, player in aliveMembers() do
		if Boat.isAboard(player) then
			return true
		end
	end
	return false
end

local function refs(stop: Stop): any
	return World.Stops[stop.Id]
end

local function stopSpawn(stop: Stop, index: number): CFrame
	local info = refs(stop)
	local spawns = if info then info.Spawns else {}
	if #spawns > 0 then
		return spawns[(index - 1) % #spawns + 1]
	end
	local pier = dockPoint(stop)
	return CFrame.new(pier)
end

-- La flecha grande: hacia dónde queda la siguiente parada (nil = no hace falta).
local function guide(position: Vector3?, name: string?)
	State.set("Guide", position)
	State.set("GuideName", name)
end

-- Un sitio al azar cerca de `at`. Si el grupo dice a qué altura va, se busca un punto de ese piso, cada vez
-- más cerca del centro; si no hay ninguno (una isla hecha a mano, con otras alturas), vale el suelo que haya.
local function perch(stop: Stop, group: RouteConfig.Spawn, angle: number): Vector3?
	local spread = if group.Count > 1 then group.Spread * (0.5 + math.random() * 0.5) else 0
	local fallback: Vector3? = nil
	for attempt = 0, 5 do
		local reach = spread * (1 - attempt / 5)
		local x = stop.Center.X + group.At.X + math.cos(angle + attempt) * reach
		local z = stop.Center.Z + group.At.Y + math.sin(angle + attempt) * reach
		local y = Monsters.groundAt(x, 60, z, 60, 80)
		if y and y > 0.5 then
			fallback = Vector3.new(x, y, z)
			if not group.Y or math.abs(y - group.Y) < 5 then
				return fallback
			end
		end
	end
	return fallback
end

local function spawnGroup(stop: Stop)
	for _, group in stop.Monsters do
		local key = if group.Boss then Loot.bossGroup(stop.Id) else stop.Id
		for index = 1, group.Count do
			local spot = perch(stop, group, index / group.Count * math.pi * 2)
			if spot then
				Monsters.spawn(group.Species, stop.Tier, spot, { Group = key })
			end
		end
	end
end

-- Encuentros en mar abierto.
local function encounter(index: number, info: RouteConfig.Encounter)
	encountersDone[index] = true
	local boat = Boat.Root
	if not boat then
		return
	end
	-- Pocos: la mayor parte del viaje es ver el mar.
	local count = info.Count + math.floor((#Voyage.members() - 1) / 2)
	local forward = Vector3.new(0, 0, -1)
	local beam = BoatConfig.Hull.X / 2
	for i = 1, count do
		local side = if i % 2 == 0 then 1 else -1
		local position
		if info.Species == "medusa" then
			position = boat.Position + forward * (150 + i * 24) + Vector3.new(math.random(-50, 50), 0, 0)
		elseif info.Species == "tiburon" then
			position = boat.Position + Vector3.new(side * (beam + 82), 0, -70 - i * 12)
		else
			position = boat.Position + Vector3.new(side * (beam + math.random(24, 42)), 0, math.random(-60, 20))
		end
		Monsters.spawn(info.Species, info.Tier, Vector3.new(position.X, 0, position.Z), { Group = "Mar" })
	end
	State.noticeAll(Voyage.members(), ({
		tiburon = "¡Tiburones!",
		piranha = "¡Pirañas voladoras!",
		medusa = "¡Campo de medusas! Reviéntalas de lejos",
	})[info.Species] or "¡Cuidado!", "Danger")
end

local function watchSea(mine: number)
	local warned = 0
	while current(mine) do
		local boat = Boat.position()
		if boat then
			if BoatSim.astray(boat).Magnitude > 12 and os.clock() - warned > 25 then
				warned = os.clock()
				State.noticeAll(Voyage.members(), "La corriente los trae de vuelta: la ruta es por la flecha", "Info")
			end
			for index, info in RouteConfig.Encounters do
				if not encountersDone[index] and boat.Z < info.Z then
					encounter(index, info)
				end
			end
		end
		task.wait(0.4)
	end
end

-- Barra de música: combate si hay bichos encima; si no, lo que toque.
local function musicLoop(mine: number)
	while current(mine) do
		local base = State.get("BaseMusic") or "Mar"
		local fight = 0
		for _, m in Monsters.All do
			if m.Def.Behavior ~= "Dummy" and m.State ~= "Idle" and m.State ~= "Return" then
				fight += 1
			end
		end
		State.set("Music", if fight >= 2 and base ~= "Jefe" then "Combate" else base)
		task.wait(1)
	end
end

local function setBaseMusic(name: string)
	State.set("BaseMusic", name)
	State.set("Music", name)
end

local function clearStop(stop: Stop)
	Monsters.clearGroup(stop.Id)
	Monsters.clearGroup(Loot.bossGroup(stop.Id))
end

local function prepareStop(stop: Stop)
	World.waitFor(stop.Id)
	if stop.Kind == "Island" then
		clearStop(stop)
		Loot.place(stop, World.Stops[stop.Id].Loot)
		spawnGroup(stop)
	end
end

-- El barco ya dejó atrás la parada (margen en studs desde su orilla).
local function passed(stop: Stop, margin: number): boolean
	local boat = Boat.position()
	return boat ~= nil and boat.Z < stop.Center.Z - stop.Radius - margin
end

local function reachSafePort(index: number)
	safeIndex = index
	-- Qué armas vende la armería: las de este puerto y las de los anteriores.
	State.set("Checkpoint", RouteConfig.Stops[index].Checkpoint or 0)
	State.set("SafeStop", RouteConfig.Stops[index].Name)
	State.set("Lifebuoys", math.max(State.get("Lifebuoys") or 0, GameConfig.Respawn.Lifebuoys))
end

local function island(mine: number, stop: Stop): boolean
	State.set("Stage", stop.Id)
	guide(nil)
	setBaseMusic("Isla")
	title(stop)
	if not pause(mine, 1.4) then
		return false
	end
	say(stop.Id)

	Loot.FuelDelivered = 0
	local goal = StoryConfig.FuelGoal
	local ok = waitFor(mine, function()
		local text = string.format(OBJ.Combustible, stop.Name) .. ` ({math.min(Loot.FuelDelivered, goal)}/{goal})`
		-- Con barriles encima, la marca señala el barco; si no, el barril más cercano.
		local carrying = false
		local reference = dockPoint(stop)
		for _, player in aliveMembers() do
			if Bag.count(player, "barril") > 0 then
				carrying = true
			end
			local root = Profiles.root(player)
			if root and root:GetAttribute("OnBoat") ~= true then
				reference = root.Position
			end
		end
		local barrel = Loot.nearestBarrel(stop, reference)
		if carrying or not barrel then
			State.objective(text, BoatConfig.FuelTank, true)
		else
			State.objective(text, barrel + Vector3.new(0, 5, 0))
		end
		local full = Boat.number("Fuel") >= Boat.number("FuelMax") - 1
		return Loot.FuelDelivered >= goal or (Loot.FuelDelivered > 0 and full) or passed(stop, 110)
	end)
	if not ok then
		return false
	end
	State.objective(OBJ.Seguir, BoatConfig.Helm + Vector3.new(0, 4, 0), true)
	return waitFor(mine, function()
		return passed(stop, 70)
	end)
end

-- "returning": volvemos aquí tras un naufragio, sin repetir la bienvenida.
local function city(mine: number, index: number, stop: Stop, returning: boolean?): boolean
	State.set("Stage", stop.Id)
	reachSafePort(index)
	guide(nil)
	setBaseMusic("Ciudad")
	State.set("SafeCity", stop.Id)
	Monsters.clearGroup("Mar")
	if not returning then
		title(stop)
		if not pause(mine, 1.5) then
			return false
		end
		say(stop.Id)
	end
	State.objective(OBJ.Preparar, nil)
	return waitFor(mine, function()
		return passed(stop, 130)
	end)
end

local function finale(mine: number)
	State.set("Stage", "Final")
	State.set("SafeCity", nil)
	setBaseMusic("Jefe")
	guide(Vector3.new(0, 0, RouteConfig.EndZ - 200), "Mar adentro")
	say("Final")
	State.objective(OBJ.Final, nil)
	if
		not waitFor(mine, function()
			local boat = Boat.position()
			return boat ~= nil and boat.Z < RouteConfig.EndZ
		end)
	then
		return
	end
	Monsters.clearGroup("Mar")
	guide(nil)
	State.objective("", nil)
	State.set("Phase", "End")
	if Boat.Root then
		Boat.Root:SetAttribute("Driver", 0)
		Boat.Root:SetAttribute("Frozen", true)
	end
	if pause(mine, 18) then
		Voyage.finish()
	end
end

local function route(startIndex: number)
	token += 1
	local mine = token
	task.spawn(watchSea, mine)
	task.spawn(musicLoop, mine)
	-- Salir de una ciudad: sigue siendo zona segura hasta que el barco zarpe.
	local from = RouteConfig.Stops[startIndex - 1]
	if from.Kind == "City" and not city(mine, startIndex - 1, from, true) then
		return
	end
	for index = startIndex, #RouteConfig.Stops do
		local stop = RouteConfig.Stops[index]
		State.set("Stage", "Mar")
		State.set("SafeCity", nil)
		setBaseMusic("Mar")
		prepareStop(stop)
		guide(dockPoint(stop), stop.Name)
		local text = string.format(if stop.Kind == "City" then OBJ.Ciudad else OBJ.Llegar, stop.Name)
		local skipped = false
		if
			not waitFor(mine, function()
				if someoneAboard() then
					-- De lejos manda la flecha; de cerca, la marca enseña dónde está el muelle.
					State.objective(text, if distanceTo(stop) < 700 then dockPoint(stop) else nil)
				else
					State.objective(OBJ.Abordar, BOARDING, true)
				end
				local boat = Boat.position()
				if boat and stop.Kind == "City" and boat.Z < stop.Center.Z then
					return true -- el puerto seguro cuenta aunque pasen lejos del muelle
				end
				skipped = passed(stop, 120)
				return skipped or distanceTo(stop) < 190 or anyoneOn(stop)
			end)
		then
			return
		end
		if skipped then
			-- Se puede pasar de largo una isla, pero el combustible no perdona.
			State.noticeAll(Voyage.members(), `{stop.Name} quedó atrás. ¡Ojo con el combustible!`, "Info")
			clearStop(stop)
			continue
		end
		local ok = if stop.Kind == "City" then city(mine, index, stop) else island(mine, stop)
		if not ok then
			return
		end
		-- Lo que quedó atrás se limpia para que no pese.
		if stop.Kind == "Island" then
			clearStop(stop)
		end
	end
	finale(mine)
end

-- Espera en la plaza a quien todavía está cargando. Si tarda demasiado, se empieza sin él: al llegar
-- aparecerá con los demás.
local function gather(mine: number): boolean
	local ok = waitFor(mine, function()
		local ready = 0
		for _, player in Voyage.members() do
			if Travel.isReady(player) and Profiles.isAlive(player) then
				ready += 1
			end
		end
		if ready < awaited then
			State.objective(string.format(OBJ.Esperar, ready, awaited), nil)
		end
		return ready >= awaited
	end, GameConfig.Travel.CrewWait)
	founders = math.max(#Voyage.members(), 1)
	Voyage.crewChanged()
	return ok
end

local function story()
	token += 1
	local mine = token
	local home = RouteConfig.Stops[1]
	local info = refs(home)

	State.set("Stage", "Fiesta")
	setBaseMusic("Fiesta")
	if not gather(mine) then
		return
	end
	title(home)
	local bell = info.Bell :: BasePart
	local prompt = bell:FindFirstChild("TocarCampana") :: ProximityPrompt
	if not pause(mine, 1.5) then
		return
	end
	say("Fiesta")
	State.objective(OBJ.Fiesta, bell.Position + Vector3.new(0, 3, 0))
	prompt.Enabled = true
	local rung = false
	local connection = prompt.Triggered:Once(function()
		rung = true
	end)
	local ok = waitFor(mine, function()
		return rung
	end)
	connection:Disconnect()
	prompt.Enabled = false
	if not ok then
		return
	end

	-- Se enciende la luz... y alguien tiene hambre.
	State.set("Stage", "Aparicion")
	State.set("Lighthouse", "On")
	State.objective(OBJ.Aparicion, nil)
	Net.event("FxEvent"):FireAllClients("Bell", bell.Position)
	if not pause(mine, 2.6) then
		return
	end
	say("Aparicion")
	setBaseMusic("Jefe")
	Net.event("FxEvent"):FireAllClients("Quake", info.Tower, 1)
	if not pause(mine, 2.4) then
		return
	end
	local tower = info.Tower :: Vector3
	-- Cruza de mar a mar por delante de la isla. La boca pasa justo por la linterna del faro.
	local depth, reach, duration = 40, 270, 5.4
	local from = Vector3.new(tower.X - reach, -depth, tower.Z)
	local to = Vector3.new(tower.X + reach, -depth, tower.Z)
	local peak = Boss.leap(from, to, tower.Y + depth, duration)
	if not pause(mine, peak) then
		return
	end
	State.set("Lighthouse", "Eaten")
	Net.event("FxEvent"):FireAllClients("Swallow", tower)
	if not pause(mine, 1.2) then
		return
	end
	say("Tragada")
	if not pause(mine, duration - peak - 1.2 + 0.5) then
		return
	end
	-- Se asoma una última vez y se va al fondo con la luz. No vuelve hasta el final de la historia.
	Boss.sink(Vector3.new(to.X, 0, to.Z), 7)
	if not pause(mine, 3.6) then
		return
	end

	-- La playa se llena de cangrejos.
	State.set("Stage", "Defender")
	local plaza = info.Plaza :: Vector3
	local amount = StoryConfig.CrabsAtStart + (#Voyage.members() - 1) * 2
	for index = 1, amount do
		local angle = index / amount * math.pi * 2
		local x, z = plaza.X + math.cos(angle) * 40, plaza.Z + math.sin(angle) * 40
		local y = Monsters.groundAt(x, 40, z, 40, 60) or plaza.Y
		Net.event("MonsterEvent"):FireAllClients("Splash", Vector3.new(x, y, z), 0.7)
		Monsters.spawn("cangrejo", 1, Vector3.new(x, y, z), { Group = "Fiesta" })
	end
	ok = waitFor(mine, function()
		-- A los últimos se les señala, por si se quedaron detrás de una casa.
		local left, last = 0, nil
		for _, m in Monsters.All do
			if m.Group == "Fiesta" then
				left += 1
				last = Monsters.center(m) + Vector3.new(0, 3, 0)
			end
		end
		State.objective(`{OBJ.Defender} ({amount - left}/{amount})`, if left <= 2 then last else nil)
		return left == 0
	end)
	if not ok then
		return
	end

	State.set("Stage", "Zarpar")
	setBaseMusic("Mar")
	say("Zarpar")
	State.objective(OBJ.Abordar, BOARDING, true)
	ok = waitFor(mine, someoneAboard)
	if not ok then
		return
	end
	say("Timon")
	guide(dockPoint(RouteConfig.Stops[2]), RouteConfig.Stops[2].Name)
	State.objective(OBJ.Timon, BoatConfig.Helm + Vector3.new(0, 4, 0), true)
	ok = waitFor(mine, function()
		local boat = Boat.position()
		return boat ~= nil and boat.Z < home.Center.Z - 60
	end)
	if ok then
		route(2)
	end
end

-- ¿A dónde vuelve alguien que cae?
local function respawnFrame(player: Player): CFrame
	local index = table.find(Voyage.members(), player) or 1
	if ASHORE[State.get("Stage")] or not Boat.Root then
		return stopSpawn(RouteConfig.Stops[safeIndex], index)
	end
	return Boat.spawnFrame(index) or stopSpawn(RouteConfig.Stops[safeIndex], index)
end

-- Los encuentros que quedan por delante de una parada vuelven a estar pendientes.
local function resetEncounters(stop: Stop)
	for index, info in RouteConfig.Encounters do
		encountersDone[index] = info.Z > stop.Center.Z
	end
end

-- Naufragio: todos al último puerto seguro.
local function wipe(reason: string)
	if wiping or not Voyage.Active then
		return
	end
	wiping = true
	token += 1 -- detiene el tramo actual
	State.set("Wipe", reason)
	for _, player in Voyage.members() do
		Net.event("Notice"):FireClient(player, "¡NAUFRAGIO!", "Title", reason)
	end
	task.wait(GameConfig.Respawn.WipeDelay)
	if not Voyage.Active then
		wiping = false
		return
	end
	Monsters.clearGroup(nil)
	Loot.clear()
	Items.clearDrops()
	guide(nil)
	local stop = RouteConfig.Stops[safeIndex]
	Boat.returnTo(stop)
	State.set("Lifebuoys", GameConfig.Respawn.Lifebuoys)
	for index, player in Voyage.members() do
		player:SetAttribute("Coins", math.floor(Profiles.coins(player) * (1 - GameConfig.Respawn.WipeCoinPenalty)))
		Items.take(player, "barril", math.huge)
		respawning[player] = nil
		task.spawn(Spawner.at, player, stopSpawn(stop, index))
	end
	State.set("Wipe", nil)
	wiping = false
	resetEncounters(stop)
	task.wait(1.5)
	if Voyage.Active then
		say("Naufragio")
		task.spawn(route, safeIndex + 1)
	end
end

-- Los barriles son de todos: si quien los lleva se va, aparecen en cubierta. (Al desconectarse ya no hay
-- personaje, así que no se sabe dónde estaba.)
local function leaveBarrels(player: Player)
	local deck = Boat.spawnFrame(1)
	if deck then
		Items.dropAll(player, "barril", deck.Position)
	end
end

local function onDeath(player: Player)
	if respawning[player] or wiping then
		return
	end
	respawning[player] = true
	local root = Profiles.root(player)
	if root then
		Items.dropAll(player, "barril", root.Position)
	end
	State.noticeAll(Voyage.members(), `{player.DisplayName} se fue a pique`, "Danger")
	task.wait(0.3)
	local rules = GameConfig.Respawn
	local lifebuoys = State.get("Lifebuoys") or 0
	local delay = rules.WithCrewAlive
	if #aliveMembers() == 0 then
		if os.clock() > rescueUntil then
			if lifebuoys <= 0 then
				respawning = {}
				wipe("La tripulación entera cayó al agua")
				return
			end
			State.set("Lifebuoys", lifebuoys - 1)
			State.noticeAll(Voyage.members(), "¡Un flotador los salva!", "Good")
			rescueUntil = os.clock() + rules.WithLifebuoy
		end
		delay = rules.WithLifebuoy
	end
	player:SetAttribute("RespawnAt", Workspace:GetServerTimeNow() + delay)
	local mine = token
	task.wait(delay)
	player:SetAttribute("RespawnAt", nil)
	if respawning[player] and Voyage.Active and player.Parent and player:GetAttribute("InVoyage") and not wiping then
		respawning[player] = nil
		if mine == token or not Profiles.isAlive(player) then
			Spawner.at(player, respawnFrame(player))
		end
	end
end

-- Cambió la tripulación: ajusta la vida de los bichos y el precio de las compras en grupo.
-- Quien se suma tarde llega casi sin monedas, así que no las encarece.
function Voyage.crewChanged()
	local size = math.max(#Voyage.members(), 1)
	Monsters.CrewSize = size
	State.set("CrewSize", size)
	State.set("PriceCrew", math.min(founders, size))
	Shop.settle()
end

function Voyage.join(player: Player)
	player:SetAttribute("CrewId", 0)
	Profiles.beginVoyage(player)
	Items.reset(player, true)
	Voyage.crewChanged()
	Spawner.at(player, respawnFrame(player))
	player:SetAttribute("Traveling", nil)
end

local function registerShops()
	if shopsReady then
		return
	end
	shopsReady = true
	for _, stop in RouteConfig.Stops do
		if stop.Kind == "City" then
			for _, shop in World.waitFor(stop.Id).Shops do
				Shop.register(shop.Id, shop.Counter)
			end
		end
	end
end

-- Prepara un mar limpio y arranca la historia. `crew` = cuántas personas zarparon.
local function begin(crew: number)
	starting = true
	local home = RouteConfig.Stops[1]
	World.waitFor(home.Id)
	awaited = math.max(crew, 1)
	founders = awaited
	rescueUntil = 0
	safeIndex = 1
	encountersDone = {}
	respawning = {}
	wiping = false
	Loot.clear()
	Items.clearDrops()
	Shop.resetContributions()
	Monsters.clearGroup(nil)
	State.set("Phase", "Voyage")
	State.set("Stage", "Fiesta")
	State.set("Lighthouse", "Off")
	State.set("Lifebuoys", GameConfig.Respawn.Lifebuoys)
	State.set("SafeStop", home.Name)
	State.set("SafeCity", nil)
	State.set("Checkpoint", 0)
	guide(nil)
	Boss.hide()
	Boat.spawn(home)
	Voyage.Active = true
	starting = false
	task.spawn(registerShops)
	task.spawn(story)
end

-- Servidor de una tripulación: llega alguien desde el lobby. La primera persona pone todo en marcha.
function Voyage.arrive(player: Player)
	local manifest = Travel.manifest(player)
	-- La lista de la primera persona es la que vale: así quien se desconecta puede volver a entrar,
	-- aunque Roblox no repita los datos con los que zarpó.
	local crew = invited or manifest and manifest.Crew
	local over = invited and not Voyage.Active and not starting
	if not crew or over or not table.find(crew, player.UserId) then
		Travel.home({ player }) -- no es de este barco, o el viaje ya terminó
		return
	end
	if manifest and not invited then
		invited = crew
		begin(Travel.expected(manifest))
	end
	while starting do
		task.wait(0.1)
	end
	if player.Parent then
		Voyage.join(player)
	end
end

-- Archivo local de Studio: el viaje corre aquí mismo, y solo cabe uno.
function Voyage.launch(crew: { Player }, _size: number)
	if Voyage.Active or starting then
		return
	end
	for _, player in crew do
		player:SetAttribute("Traveling", "Mar")
	end
	task.wait(GameConfig.Travel.Curtain)
	begin(#crew)
	for _, player in crew do
		if player.Parent then
			task.spawn(Voyage.join, player)
		end
	end
end

-- De vuelta al lobby: otro servidor, o el mismo si es la prueba local.
local function goHome(players: { Player })
	local boat = Boat.Root
	for _, player in players do
		respawning[player] = nil
		player:SetAttribute("RespawnAt", nil)
		if boat and Boat.number("Driver") == player.UserId then
			boat:SetAttribute("Driver", 0)
		end
	end
	if Travel.Role == "Voyage" then
		task.spawn(Travel.home, players)
		return
	end
	for _, player in players do
		Profiles.enterLobby(player)
		Items.reset(player, false)
		player:SetAttribute("Safe", true)
		task.spawn(Spawner.lobby, player)
	end
end

function Voyage.leave(player: Player)
	if not player:GetAttribute("InVoyage") or player:GetAttribute("Traveling") then
		return
	end
	leaveBarrels(player)
	goHome({ player })
	Voyage.crewChanged()
	if #Voyage.members() == 0 then
		Voyage.finish()
	end
end

function Voyage.finish()
	if not Voyage.Active then
		return
	end
	Voyage.Active = false
	token += 1
	goHome(Voyage.members())
	Boss.hide()
	Monsters.clearGroup(nil)
	Loot.clear()
	Items.clearDrops()
	guide(nil)
	State.set("SafeCity", nil)
	State.objective("", nil)
	if Travel.Role ~= "Voyage" then
		-- En su propio servidor no hace falta recoger nada: se cierra al quedarse vacío.
		Boat.remove()
		State.set("Phase", "Lobby")
		State.set("Stage", "")
		State.set("Music", "Lobby")
	end
end

-- Herramienta de pruebas: salta a una parada (la usa Dev, solo en Studio).
function Voyage.skipTo(index: number)
	if not Voyage.Active then
		return
	end
	local stop = RouteConfig.Stops[index]
	World.waitFor(stop.Id)
	token += 1
	Monsters.clearGroup(nil)
	Loot.clear()
	Items.clearDrops()
	Boss.hide()
	resetEncounters(stop)
	State.set("Phase", "Voyage") -- por si se usa después del "Continuará"
	if Boat.Root and Boat.Model then
		Boat.Root:SetAttribute("Driver", 0)
		Boat.Root:SetAttribute("Frozen", nil)
		Boat.Root.AssemblyLinearVelocity = Vector3.zero
		Boat.Model:PivotTo(Boat.dockFrame(stop) + Vector3.new(0, 0, 300))
	end
	State.set("Lighthouse", "Eaten")
	task.wait(0.3)
	for i, player in Voyage.members() do
		Spawner.move(player, Boat.spawnFrame(i) or stopSpawn(stop, i))
	end
	task.spawn(route, index)
end

local function rescueLoop()
	-- Hombre al agua: si el barco se aleja, una cuerda te devuelve a cubierta.
	local overboard: { [Player]: number } = {}
	while true do
		task.wait(0.25)
		for _, player in Players:GetPlayers() do
			local root, humanoid = Profiles.root(player), Profiles.humanoid(player)
			if not root or not humanoid or humanoid.Health <= 0 then
				overboard[player] = nil
				continue
			end
			local swimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming or root.Position.Y < -8
			local lost = false
			if player:GetAttribute("InVoyage") then
				lost = swimming and Boat.Root ~= nil and Boat.hullDistance(root.Position) > 50
				-- Nadar hasta la isla es válido: solo se rescata mar adentro.
				if lost then
					for _, stop in RouteConfig.Stops do
						if (root.Position - stop.Center).Magnitude < stop.Radius + 60 then
							lost = root.Position.Y < -20
						end
					end
				end
			elseif World.Lobby then
				lost = swimming and (root.Position - RouteConfig.LobbyCenter).Magnitude > RouteConfig.LobbyRadius + 150
			end
			if not lost then
				if overboard[player] then
					overboard[player] = nil
					player:SetAttribute("Rescue", nil)
				end
				continue
			end
			overboard[player] = (overboard[player] or 0) + 0.25
			player:SetAttribute("Rescue", 3 - overboard[player])
			if overboard[player] >= 3 then
				overboard[player] = nil
				player:SetAttribute("Rescue", nil)
				if player:GetAttribute("InVoyage") then
					Spawner.move(player, respawnFrame(player))
				else
					Spawner.move(player, (World.Lobby :: any).Spawns[1])
				end
				Net.event("FxEvent"):FireAllClients("Splash", root.Position, 1)
			end
		end
	end
end

local function safetyLoop()
	while true do
		task.wait(0.3)
		local cityId = State.get("SafeCity")
		local cityStop: Stop? = nil
		for _, stop in RouteConfig.Stops do
			if stop.Id == cityId then
				cityStop = stop
			end
		end
		local stage = State.get("Stage")
		local peaceful = stage == "Fiesta" or stage == "Aparicion"
		for _, player in Players:GetPlayers() do
			local root = Profiles.root(player)
			local safe = not player:GetAttribute("InVoyage") or player:GetAttribute("Traveling") ~= nil or peaceful
			if cityStop and root and (root.Position - cityStop.Center).Magnitude < cityStop.Radius + 90 then
				safe = true
			end
			if player:GetAttribute("Safe") ~= safe then
				player:SetAttribute("Safe", safe)
			end
		end
	end
end

function Voyage.start()
	Spawner.OnVoyageDeath = onDeath
	Net.event("VoyageAction").OnServerEvent:Connect(function(player: Player, action: any)
		if action == "Leave" then
			Voyage.leave(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		respawning[player] = nil
		if player:GetAttribute("InVoyage") then
			leaveBarrels(player)
			player:SetAttribute("InVoyage", false)
			Voyage.crewChanged()
			if #Voyage.members() == 0 then
				Voyage.finish()
			end
		end
	end)
	task.spawn(rescueLoop)
	task.spawn(safetyLoop)
end

return Voyage
