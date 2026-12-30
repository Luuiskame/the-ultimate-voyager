--!strict
-- Director del viaje de UNA tripulación: historia, islas, encuentros, muertes y puertos seguros.
--
-- Orden: Fiesta -> Aparición -> Defender -> Abordar -> (isla, isla, isla, ciudad) x 4 -> Batalla en el mar -> Faro Viejo.
-- Al abrir el cofre del Faro Viejo acaba el juego.
-- Cada tramo corre en una corrutina con un "turno" (token): si el viaje acaba, o en las pruebas se salta a otra parada, el turno
-- cambia y la corrutina vieja se detiene sola.
--
-- No hay vuelta atrás: quien se queda sin vidas paga por volver y, si están fuera todos y nadie vuelve, el viaje acaba (Lives).
--
-- Hay dos formas de empezar (ver Travel):
--   arrive   servidor de una tripulación: van llegando desde el lobby y se las espera.
--   launch   archivo local de Studio: el viaje corre en el mismo servidor que el lobby.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local ReviveConfig = require(ReplicatedStorage.Shared.Config.ReviveConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local StoryConfig = require(ReplicatedStorage.Shared.Config.StoryConfig)
local Bag = require(ReplicatedStorage.Shared.Bag)
local BoatSim = require(ReplicatedStorage.Shared.Simulation.BoatSim)
local BoatConfig = require(ReplicatedStorage.Shared.Config.BoatConfig)
local BossConfig = require(ReplicatedStorage.Shared.Config.BossConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local World = require(script.Parent.Parent.World)
local Boat = require(script.Parent.Boat)
local Boss = require(script.Parent.Boss)
local Champions = require(script.Parent.Champions)
local Items = require(script.Parent.Items)
local Lives = require(script.Parent.Lives)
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
local safeIndex = 1 -- último punto seguro (índice en Stops)
local respawning: { [Player]: boolean } = {}
local encountersDone: { [number]: boolean } = {}
local wiping = false -- se han perdido: en unos segundos, al lobby
local victory = false -- la última jefa ha caído: ya no se gastan vidas
local founders = 1 -- con cuántos se zarpó
local starting = false -- se está preparando el mar
local awaited = 1 -- cuántas personas zarparon del lobby
local invited: { number }? = nil -- quiénes (nadie más puede subir a este barco)
local shopsReady = false
-- Por UserId: a quien se le corta la conexión y vuelve no se le olvida nada.
local hunts: { [number]: { [string]: boolean } } = {} -- a qué jefes ha ayudado a vencer cada quien en este viaje
local crowned: { [number]: boolean } = {} -- a quién se le contó ya la victoria de este viaje

-- Etapas en las que se reaparece en tierra (en el último punto seguro), no en el barco.
local ASHORE = { Fiesta = true, Aparicion = true, Defender = true, Zarpar = true, FaroViejo = true }
local OBJ = StoryConfig.Objectives
local BOARDING = Vector3.new(0, 6, 4) -- centro de la cubierta (local al barco)
local HELM = BoatConfig.Helm + Vector3.new(0, 4, 0)
local ARENA = RouteConfig.Arena

local function level(offset: Vector3): Vector3
	return Vector3.new(offset.X, 0, offset.Z)
end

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

-- `now`: corta lo que se esté diciendo. Para las escenas, donde cada frase va con lo que se ve.
local function say(key: string, now: boolean?)
	local lines = StoryConfig.Lines[key]
	for _, player in Voyage.members() do
		Net.event("Dialogue"):FireClient(player, lines, now)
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

-- ¿Hay alguien en tierra? También cuenta la punta del muelle, que en algunas islas queda lejos.
local function anyoneOn(stop: Stop): boolean
	for _, player in aliveMembers() do
		local root = Profiles.root(player)
		if root and root:GetAttribute("OnBoat") ~= true then
			local ashore = level(root.Position - stop.Center).Magnitude < stop.Radius + 20
			if ashore or level(root.Position - dockPoint(stop)).Magnitude < 40 then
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
	-- Las islas no tienen sitio propio para aparecer: la punta del muelle, mirando hacia dentro.
	local pier = dockPoint(stop)
	return CFrame.lookAt(pier, Vector3.new(stop.Center.X, pier.Y, stop.Center.Z)) * CFrame.new((index - 1) * 4, 0, 0)
end

-- La flecha grande: hacia dónde queda la siguiente parada (nil = no hace falta). Solo la ve quien va en el barco.
local function guide(position: Vector3?, name: string?)
	State.set("Guide", position)
	State.set("GuideName", name)
end

-- Dónde está el jefe de la isla mientras siga en pie, para señalarlo (client/Ui/HuntUi). Es opcional: no toca el objetivo.
local function quarry(stop: Stop?)
	local boss = if stop then Monsters.chief(Loot.bossGroup(stop.Id)) else nil
	State.set("Quarry", if boss then boss.Home else nil)
	State.set("QuarryKind", if boss then boss.Species else nil)
end

-- El sello del cartel de «se busca» de ese jefe (lo pone World/Islands/Common).
local function stamp(group: string, caught: boolean)
	for _, board in CollectionService:GetTagged("SeBusca") do
		if Loot.bossGroup(board:GetAttribute("Stop") :: string) == group then
			board:SetAttribute("Caught", caught)
		end
	end
end

-- Hacia dónde se sigue después de esa parada: la siguiente o, tras el último puerto, donde duerme el Tragamares.
local function onward(index: number): (Vector3?, string)
	local following = RouteConfig.Stops[index + 1]
	if not following then
		return nil, ""
	elseif following.Kind == "Final" then
		return ARENA.Center, "The Dentures"
	end
	return dockPoint(following), following.Name
end

-- Enseña la flecha a la siguiente parada en cuanto alguien coge el timón para irse, y la quita si lo suelta. Quien acaba de llegar
-- todavía no la ve, aunque lo lleve: está atracando. Lo que se devuelve se llama a cada rato, y dice si ya se van.
local LEFT = 90 -- studs que hay que alejarse del muelle, sin haber soltado el timón, para que cuente como irse
local function departure(index: number, stop: Stop): () -> boolean
	local free, nearest = false, math.huge
	local where, name = onward(index)
	return function(): boolean
		local driving, gap = Boat.number("Driver") ~= 0, distanceTo(stop)
		nearest = math.min(nearest, gap)
		free = free or not driving or gap > nearest + LEFT
		local leaving = driving and free
		if leaving then
			guide(where, name)
		else
			guide(nil)
		end
		return leaving
	end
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
		-- Desde el cielo, para no dejar a nadie dentro de una casa. A un jefe se le busca desde su piso: encima puede tener algo
		-- (Dame Jellybell, la viga de la que cuelga)
		local y = if group.Boss and group.Y
			then Monsters.groundAt(x, group.Y, z, 12, 24)
			else Monsters.groundAt(x, 60, z, 60, 80)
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

-- A veces, en la isla anda suelto un cofre que huye (MonsterConfig.Runaway): aparece cerca de alguno de sus bichos.
local dry = 0 -- cuántas islas seguidas van sin él
local function looseChest(stop: Stop)
	local rules = MonsterConfig.Runaway
	local groups: { RouteConfig.Spawn } = {}
	for _, group in stop.Monsters do
		if not group.Boss then
			table.insert(groups, group)
		end
	end
	if stop.Kind ~= "Island" or #groups == 0 then
		return
	elseif dry < rules.Dry and math.random() > rules.Chance then
		dry += 1
		return
	end
	dry = 0
	local near = groups[math.random(#groups)]
	local place: RouteConfig.Spawn = { Species = "gallina", At = near.At, Count = 2, Spread = 24, Y = near.Y }
	local spot = perch(stop, place, math.random() * math.pi * 2)
	if spot then
		Monsters.spawn("gallina", stop.Tier, spot, { Group = stop.Id })
	end
end

-- Encuentros en mar abierto.
local function encounter(index: number, info: RouteConfig.Encounter)
	encountersDone[index] = true
	local boat = Boat.Root
	if not boat then
		return
	end
	-- Pocos: la mayor parte del viaje es ver el mar. Los que se suman por ir en grupo no hacen ganar más (Worth): si
	-- no, una tripulación grande juntaría para las armas sin bajarse del barco.
	local count = info.Count + (Monsters.CrewSize - 1) // 2
	local options: Monsters.SpawnOptions = { Group = "Mar", Worth = info.Count / count }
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
		Monsters.spawn(info.Species, info.Tier, Vector3.new(position.X, 0, position.Z), options)
	end
	State.noticeAll(Voyage.members(), ({
		tiburon = "Rowboats! And they've seen us!",
		piranha = "Flying boots!",
		medusa = "Umbrella field! Pop them from afar",
	})[info.Species] or "Look out!", "Danger")
end

local function watchSea(mine: number)
	local warned = 0
	while current(mine) do
		local boat = Boat.position()
		if boat then
			if BoatSim.astray(boat).Magnitude > 12 and os.clock() - warned > 25 then
				warned = os.clock()
				State.noticeAll(
					Voyage.members(),
					"The current is bringing you back: the route is where the arrow points",
					"Info"
				)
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
			if not MonsterConfig.Props[m.Def.Behavior] and m.State ~= "Idle" and m.State ~= "Return" then
				fight += 1
			end
		end
		-- Un jefe despierto pone su propio tema.
		local theme = Monsters.theme()
		State.set("Music", theme or if fight >= 2 and base ~= "Jefe" then "Combate" else base)
		task.wait(1)
	end
end

local function setBaseMusic(name: string)
	State.set("BaseMusic", name)
	State.set("Music", name)
end

-- Lo que queda atrás se limpia para que no pese. El jefe se queda, dormido: si volvieran, su cofre sigue vigilado.
local function leaveStop(stop: Stop)
	Monsters.clearGroup(stop.Id)
end

local function clearStop(stop: Stop)
	leaveStop(stop)
	Monsters.clearGroup(Loot.bossGroup(stop.Id))
end

local function prepareStop(stop: Stop)
	World.waitFor(stop.Id)
	if stop.Kind == "Island" or stop.Kind == "Final" then
		clearStop(stop)
		Loot.place(stop, World.Stops[stop.Id].Loot)
		spawnGroup(stop)
		looseChest(stop)
		stamp(Loot.bossGroup(stop.Id), false)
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
end

-- El último puerto por el que ya se pasó antes de llegar a esa parada.
local function portBefore(index: number): number
	for back = index - 1, 2, -1 do
		if RouteConfig.Stops[back].Kind == "City" then
			return back
		end
	end
	return 1
end

local function island(mine: number, index: number, stop: Stop): boolean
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
	local leaving = departure(index, stop)
	local ok = waitFor(mine, function()
		quarry(if leaving() then nil else stop)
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
	local _, name = onward(index)
	return waitFor(mine, function()
		if leaving() then
			State.objective(string.format(OBJ.Llegar, name), nil)
			quarry(nil)
		else
			State.objective(OBJ.Seguir, HELM, true)
			quarry(stop)
		end
		return passed(stop, 70)
	end)
end

local function city(mine: number, index: number, stop: Stop): boolean
	State.set("Stage", stop.Id)
	reachSafePort(index)
	guide(nil)
	setBaseMusic("Ciudad")
	State.set("SafeCity", stop.Id)
	Monsters.clearGroup("Mar")
	if stop.Refit then
		Boat.arm() -- el último astillero: cañones y una caldera que no se apaga
	end
	title(stop)
	if not pause(mine, 1.5) then
		return false
	end
	say(stop.Id)
	local leaving = departure(index, stop)
	local _, name = onward(index)
	return waitFor(mine, function()
		State.objective(if leaving() then string.format(OBJ.Llegar, name) else OBJ.Preparar, nil)
		return passed(stop, 130)
	end)
end

-- El final ------------------------------------------------------------------------------------------------

local BEAST = "Tragamares" -- el grupo del jefe del mar
local SUPPLIES = BossConfig.piojeza.Supplies
local SCENE = BossConfig.tragamares.Scene

-- Dónde queda flotando al vencerlo: delante del barco, por el lado de la última isla y lejos de las rocas.
local function wreck(stop: Stop): Vector3
	local boat = level(Boat.position() or ARENA.Center)
	local fangs = refs(stop).Fangs or {}
	local way = level(stop.Center - boat).Unit
	local best, clear = boat + way * 130, -math.huge
	for turn = -4, 4 do
		local aim = CFrame.fromAxisAngle(Vector3.yAxis, turn * 0.3):VectorToWorldSpace(way)
		local spot = boat + aim * 130
		local room = 90
		for _, fang in fangs do
			room = math.min(room, level(fang:GetPivot().Position - spot).Magnitude)
		end
		room -= math.abs(turn) * 4
		if room > clear then
			best, clear = spot, room
		end
	end
	return best
end

-- La batalla del mar. Empieza al entrar en su arena, y de ahí no se sale hasta acabarla.
local function seaBattle(mine: number, stop: Stop): boolean
	State.set("Stage", "Mar")
	State.set("SafeCity", nil)
	setBaseMusic("Mar")
	Boat.arm() -- por si pasaron de largo el último puerto
	World.waitFor(stop.Id) -- los colmillos de roca los levanta la última isla
	guide(ARENA.Center, "The Dentures")
	if
		not waitFor(mine, function()
			if someoneAboard() then
				State.objective(OBJ.Final, nil)
			else
				State.objective(OBJ.Abordar, BOARDING, true)
			end
			local boat = Boat.position()
			return boat ~= nil and level(boat - ARENA.Center).Magnitude < ARENA.Reach - 60
		end)
	then
		return false
	end

	-- Se cierra la noche y el agua ya no los deja salir
	State.set("Stage", "Batalla")
	State.set("Mood", "Tormenta")
	Monsters.clearGroup("Mar")
	guide(nil)
	State.objective(OBJ.Aparicion, nil)
	setBaseMusic("Abismo")
	Boat.leash(ARENA.Center, ARENA.Reach)
	say("Final")
	if not pause(mine, 4.5) then
		return false
	end
	Monsters.spawn("tragamares", stop.Tier, ARENA.Center, { Group = BEAST })
	local heard = 1
	local won = waitFor(mine, function()
		-- Con cada tramo se oye mejor a quien le da las órdenes
		local chapter = Monsters.chapter(BEAST)
		if chapter > heard then
			heard = chapter
			say("Voz" .. chapter)
		end
		if Boat.number("Driver") == 0 then
			State.objective(OBJ.Timonel, HELM, true)
		else
			State.objective(OBJ.Batalla, nil)
		end
		return Monsters.countGroup(BEAST) == 0
	end)
	if not won then
		return false
	end

	-- Panza arriba, tose tres veces y sale quien lo manejaba
	Boat.leash()
	State.objective("", nil)
	State.set("Mood", "Calma")
	setBaseMusic("Abismo")
	if not pause(mine, 1.7) then
		return false
	end
	Boss.beaten(wreck(stop), refs(stop).Tower or stop.Center)
	local began = os.clock()
	local function reach(seconds: number): boolean
		return pause(mine, seconds - (os.clock() - began))
	end
	if not reach(1) then
		return false
	end
	say("Vencido", true)
	if not reach(SCENE.Cough) then
		return false
	end
	State.set("Lighthouse", "Stolen") -- se lleva la luz con ella
	if not reach(SCENE.Cough + 1.1) then
		return false
	end
	say("Destronada", true)
	if not reach(SCENE.Tugs[1] - 0.7) then
		return false
	end
	say("Hilos", true)
	if not reach(SCENE.Tugs[#SCENE.Tugs] + 1.1) then
		return false
	end
	say("Rotos", true)
	if not reach(SCENE.Flee) then
		return false
	end
	setBaseMusic("Jefe")
	return reach(SCENE.Flee + 1.6)
end

-- Tras ella, paso a paso: a bordo, alguien al timón, y a seguir la estela de luz hasta su muelle. Devuelve si alguien ha pisado tierra.
local function chase(mine: number, stop: Stop): boolean
	local dock = dockPoint(stop)
	guide(dock, stop.Name)
	return waitFor(mine, function()
		if anyoneOn(stop) then
			return true
		end
		local gap = distanceTo(stop)
		if not someoneAboard() then
			State.objective(OBJ.Abordar, BOARDING, true)
		elseif Boat.number("Driver") == 0 and gap > 140 then
			State.objective(OBJ.TimonTras, HELM, true)
		elseif gap > 330 then
			State.objective(OBJ.Tras, if gap < 700 then dock else nil)
		else
			State.objective(string.format(OBJ.Ciudad, stop.Name), dock)
		end
		return false
	end)
end

-- El rastro de luz que ha ido dejando: por el mar, desde donde esté el barco hasta su muelle, y por tierra, hasta la plaza.
local CRUMB = 70 -- de una miga a la siguiente: más juntas, desde el timón se ven pegadas
local ROUND = { Fang = 44, Beast = 84 } -- lo que se aparta de los colmillos de roca y de él, si flota en medio
local function lay(stop: Stop)
	local points: { Vector3 } = {}
	local land = refs(stop).Trail or {}
	local dodge: { { Spot: Vector3, Room: number } } = {}
	if State.get("BossMode") == "Beaten" then
		table.insert(dodge, { Spot = level(State.get("BossTo")), Room = ROUND.Beast })
	end
	for _, fang in refs(stop).Fangs or {} do
		table.insert(dodge, { Spot = level(fang:GetPivot().Position), Room = ROUND.Fang })
	end
	local from, to = level(Boat.position() or ARENA.Center), level(land[1] or dockPoint(stop))
	local way = to - from
	for index = 1, math.floor(way.Magnitude / CRUMB) - 1 do
		local spot = from + way.Unit * index * CRUMB
		for _, thing in dodge do
			local away = spot - thing.Spot
			if away.Magnitude < thing.Room then
				spot = thing.Spot + (if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis) * thing.Room
			end
		end
		table.insert(points, spot + Vector3.new(0, 3.4, 0))
	end
	State.trail(table.move(land, 1, #land, #points + 1, points))
end

-- Cuenta la victoria de este viaje, una sola vez por persona. `at` = a qué hora, en milisegundos.
local function award(player: Player, at: number)
	local id = player.UserId
	if crowned[id] then
		return
	end
	crowned[id] = true
	local bosses, helped = 0, 0
	for _, stop in RouteConfig.Stops do
		for _, group in stop.Monsters do
			if group.Boss then
				bosses += 1
			end
		end
	end
	for _ in hunts[id] or {} do
		helped += 1
	end
	-- Con `helped > bosses` ha ayudado a vencer a todos los de la ruta en este viaje: el Tragamares también cuenta.
	task.spawn(Champions.win, player, at, helped > bosses)
end

-- Se abrió el cofre: la luz vuelve al Faro Viejo y el Tragamares, ya sin nadie que tire de él, lo celebra.
local function ending(mine: number, stop: Stop)
	State.objective("", nil)
	guide(nil)
	setBaseMusic("Victoria")
	State.set("Mood", "Noche")
	Net.event("FxEvent")
		:FireAllClients("OldLight", (refs(stop).Chest or stop.Center) + Vector3.new(0, 5, 0), refs(stop).Tower, 2.2)
	local now = DateTime.now().UnixTimestampMillis
	for index, player in Voyage.members() do
		-- Entre quienes ganan a la vez va un segundo: así nadie empata y la lista sale igual en todos los servidores.
		award(player, now + (index - 1) * 1000)
	end
	if not pause(mine, 2.2) then
		return
	end
	State.set("Lighthouse", "Old")
	State.set("Mood", "Alba")
	if not pause(mine, 1.6) then
		return
	end
	say("Fin")
	-- Tres saltos por delante de la plaza, de lado a lado
	local center = stop.Center
	for jump = 0, 2 do
		local side = if jump % 2 == 0 then 1 else -1
		local from = center + Vector3.new(-300 * side, -40, 232)
		local to = center + Vector3.new(170 * side, -40, 226)
		Boss.leap(from, to, 118, 4.6, true)
		if not pause(mine, 5.4) then
			return
		end
	end
	-- Y se queda saludando mientras sale el "FIN"
	Boss.wave(center + Vector3.new(-40, 0, 236), center)
	State.set("Phase", "End")
	if pause(mine, 24) then
		Voyage.finish()
	end
end

-- Una tanda más en el botiquín de la última isla, por fuera de la plaza: `rows` = filas que ya se pusieron.
local function restock(stop: Stop, ids: { string }, rows: number)
	local spot = refs(stop).Supplies
	if not spot then
		return
	end
	local away = level(spot - stop.Center).Unit
	local from = spot + away * rows * 5
	Items.supply(ids, from, away, #Voyage.members(), stop.Id)
	Net.event("FxEvent"):FireAllClients("Confetti", from + Vector3.new(0, 4, 0))
	if rows > 0 then
		State.noticeAll(Voyage.members(), "The first-aid stand is full again! There's enough for everyone", "Good")
	end
end

-- La última isla.
local function lair(mine: number, index: number, stop: Stop)
	State.set("Stage", "Mar")
	State.set("SafeCity", nil)
	State.set("Mood", "Calma")
	State.set("Lighthouse", "Stolen") -- por si la escena en la que se la lleva no llegó a acabar
	setBaseMusic("Abismo")
	reachSafePort(index)
	prepareStop(stop)
	local place = refs(stop)
	if place.Threads then
		place.Threads.Parent = place.Folder
	end
	lay(stop)
	say("Persecucion")
	if not chase(mine, stop) then
		return
	end

	State.set("Stage", stop.Id)
	guide(nil)
	local chest = place.Chest or stop.Center
	State.objective(OBJ.Subir, chest + Vector3.new(0, 9, 0))
	-- La corriente ha traído al Tragamares: flota a la vista de la plaza
	Boss.adrift(stop.Center + Vector3.new(-96, 0, 238))
	title(stop)
	if not pause(mine, 1.4) then
		return
	end
	say(stop.Id)
	local group = Loot.bossGroup(stop.Id)
	-- Desde antes de que ella caiga: el cofre se puede abrir en ese mismo instante, y ese aviso solo llega una vez
	local opened = false
	Loot.OnChest = function(id: string)
		opened = opened or id == stop.Id
	end
	local given, rows = 0, 0
	if
		not waitFor(mine, function()
			if Monsters.countGroup(group) == 0 then
				return true
			end
			local chapter = Monsters.chapter(group)
			if chapter == 0 and given > 1 then
				given, rows = 1, #SUPPLIES[1] -- se durmió y se curó entera: los otros tramos vuelven a traer lo suyo
			end
			-- El botiquín se llena al llegar y con cada tramo de la pelea
			local due = math.max(chapter, 1)
			while given < math.min(due, #SUPPLIES) do
				given += 1
				restock(stop, SUPPLIES[given], rows)
				rows += #SUPPLIES[given]
			end
			-- La marca enseña dónde está sentada; en cuanto se levanta, sobra. La estela se queda: quien vuelva en el barco la necesita.
			if Monsters.theme() then
				State.objective(OBJ.Reina, nil)
			else
				State.objective(OBJ.Subir, chest + Vector3.new(0, 9, 0))
			end
			return false
		end)
	then
		return
	end

	-- Sin ella, sus hilos caen, y con ellos el títere. Y se levanta quien hubiera quedado fuera: que nadie se pierda el final
	victory = true
	Lives.raise()
	setBaseMusic("Isla")
	State.objective("", nil)
	State.trail({})
	if place.Threads then
		Net.event("FxEvent"):FireAllClients("Curtain", stop.Id)
		if not pause(mine, 0.3) then
			return
		end
		place.Threads.Parent = nil
	end
	if not pause(mine, 2.4) then
		return
	end
	say("Victoria")
	State.objective(OBJ.Luz, chest + Vector3.new(0, 7, 0))
	if waitFor(mine, function()
		return opened
	end) then
		Loot.OnChest = nil
		ending(mine, stop)
	end
end

local function route(startIndex: number)
	token += 1
	local mine = token
	task.spawn(watchSea, mine)
	task.spawn(musicLoop, mine)
	State.set("Mood", nil)
	for index = startIndex, #RouteConfig.Stops do
		local stop = RouteConfig.Stops[index]
		if stop.Kind == "Final" then
			if seaBattle(mine, stop) then
				lair(mine, index, stop)
			end
			return
		end
		State.set("Stage", "Mar")
		State.set("SafeCity", nil)
		setBaseMusic("Mar")
		guide(dockPoint(stop), stop.Name)
		prepareStop(stop)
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
			State.noticeAll(Voyage.members(), `{stop.Name} is behind you now. Keep an eye on the fuel!`, "Info")
			leaveStop(stop)
			continue
		end
		local ok = if stop.Kind == "City" then city(mine, index, stop) else island(mine, index, stop)
		quarry(nil)
		if not ok then
			return
		end
		if stop.Kind == "Island" then
			leaveStop(stop)
		end
	end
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

local CRUMB_FLIGHT = 1.7 -- lo que tarda en caer una miga de luz

-- Dónde caen: en las nasas de adorno de la plaza y, si hay más bichos que nasas, a su alrededor.
local function crumbs(info: any, amount: number): { Vector3 }
	local plaza: Vector3, spots: { Vector3 } = info.Plaza, {}
	for index = 1, amount do
		local sleeper = info.Sleepers and info.Sleepers[index]
		if sleeper and sleeper.Parent then
			table.insert(spots, sleeper:GetPivot().Position)
		else
			local angle = index / amount * math.pi * 2
			local x, z = plaza.X + math.cos(angle) * 40, plaza.Z + math.sin(angle) * 40
			table.insert(spots, Vector3.new(x, Monsters.groundAt(x, 40, z, 40, 60) or plaza.Y, z))
		end
	end
	return spots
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
	say("Aparicion", true)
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
	-- Las migas que se le caen van a parar a las nasas de la plaza. Se levantarán cuando él ya no esté.
	local amount = StoryConfig.CrabsAtStart + (#Voyage.members() - 1) * 2
	local spots = crumbs(info, amount)
	Net.event("FxEvent"):FireAllClients("Crumbs", tower, spots, CRUMB_FLIGHT, duration - peak + 4.1 - CRUMB_FLIGHT)
	if not pause(mine, 1.2) then
		return
	end
	say("Tragada", true)
	if not pause(mine, duration - peak - 1.2 + 0.5) then
		return
	end
	-- Se asoma una última vez y se va al fondo con la luz. No vuelve hasta el final de la historia.
	Boss.sink(Vector3.new(to.X, 0, to.Z), 7)
	if not pause(mine, 3.6) then
		return
	end

	-- Y los trastos de la fiesta se levantan, uno detrás de otro.
	State.set("Stage", "Defender")
	for _, player in Voyage.members() do
		local alarm = StoryConfig.Alarm
		Net.event("Notice"):FireClient(player, alarm.Title, "Title", string.format(alarm.Text, amount))
	end
	local options: Monsters.SpawnOptions = { Group = "Fiesta", Worth = StoryConfig.CrabsAtStart / amount }
	for index, spot in spots do
		local sleeper = info.Sleepers and info.Sleepers[index]
		if sleeper then
			sleeper:Destroy()
		end
		Monsters.spawn("cangrejo", 1, spot, options)
		if not pause(mine, 0.12) then
			return
		end
	end
	ok = waitFor(mine, function()
		-- La flecha los señala desde el principio: hasta que no caigan todos, no se zarpa.
		local left, last = 0, nil
		for _, m in Monsters.All do
			if m.Group == "Fiesta" then
				left += 1
				last = Monsters.center(m) + Vector3.new(0, 3, 0)
			end
		end
		State.objective(`{OBJ.Defender} ({amount - left}/{amount})`, last, false, "cangrejo")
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
	State.objective(OBJ.Timon, HELM, true)
	ok = waitFor(mine, function()
		local boat = Boat.position()
		return boat ~= nil and boat.Z < home.Center.Z - 60
	end)
	if ok then
		Lives.deal(awaited)
		route(2)
	end
end

-- Directos a la última isla, sin la batalla del mar (solo en pruebas).
local function arriveAtLair(index: number)
	token += 1
	local mine = token
	task.spawn(musicLoop, mine)
	Boat.arm()
	State.set("Lighthouse", "Stolen")
	lair(mine, index, RouteConfig.Stops[index])
end

-- Prueba que empieza en otra parada: sin fiesta ni travesía, con el barco ya amarrado.
local function skipStory(index: number)
	token += 1
	local mine = token
	if gather(mine) then
		Lives.deal(awaited)
		local stop = RouteConfig.Stops[index]
		if stop.Kind == "Final" then
			arriveAtLair(index)
		else
			route(index)
		end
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

-- Lo mismo, para preguntarlo cuando su personaje ya ha cargado: con el barco en marcha, donde estaba la cubierta ya solo hay agua.
local function whereBack(player: Player): () -> CFrame
	return function()
		return respawnFrame(player)
	end
end

-- Suelo firme bajo un punto: ni agua, ni fondo del mar, ni lava.
local function firm(at: Vector3): Vector3?
	local hit = Workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -26, 0), SimWorld.solidParams)
	return if hit and hit.Position.Y > 2 and hit.Instance:GetAttribute("Hazard") == nil then hit.Position else nil
end

-- Dónde poner de pie a quien acaba de caer si alguien lo trae de vuelta: ahí mismo, o a un paso si era lava. nil = cayó al agua o a
-- bordo, y vuelve en el barco.
local function footing(player: Player): CFrame?
	local root = Profiles.root(player)
	if not root or root:GetAttribute("OnBoat") == true then
		return nil
	end
	local spot = firm(root.Position)
	for turn = 0, 15 do
		if spot then
			break
		end
		local angle, reach = turn * math.pi / 4, if turn < 8 then 9 else 17
		spot = firm(root.Position + Vector3.new(math.cos(angle) * reach, 0, math.sin(angle) * reach))
	end
	local look = level(root.CFrame.LookVector)
	return if spot then CFrame.lookAlong(spot, if look.Magnitude > 0.1 then look.Unit else Vector3.xAxis) else nil
end

-- Cuántos hay en pie. A quien está fuera no se le cuenta, que puede quedarse mirando el resto del viaje: los bichos que salgan
-- desde ahora y las compras en grupo son para los demás. A un jefe que ya esté peleando no se le toca.
local function headcount(): number
	local standing = 0
	for _, player in Voyage.members() do
		if not player:GetAttribute("Out") then
			standing += 1
		end
	end
	standing = math.max(standing, 1)
	Monsters.CrewSize = standing
	State.set("PriceCrew", math.min(founders, standing))
	Shop.settle()
	return standing
end

-- Pone de pie a quien estaba fuera: donde cayó, si siguen en esa isla; si no, en el barco.
local function rise(player: Player, where: CFrame?)
	respawning[player] = nil
	headcount()
	for _, stop in RouteConfig.Stops do
		local here = where ~= nil and stop.Id == State.get("Stage")
		if where and here and level(where.Position - stop.Center).Magnitude < stop.Radius + 60 then
			Spawner.at(player, where, ReviveConfig.Shield)
			return
		end
	end
	Spawner.at(player, whereBack(player), ReviveConfig.Shield)
end

-- Los encuentros que quedan por delante de una parada vuelven a estar pendientes.
local function resetEncounters(stop: Stop)
	for index, info in RouteConfig.Encounters do
		encountersDone[index] = info.Z > stop.Center.Z
	end
end

-- Naufragio: han caído todos y no ha vuelto nadie. El viaje acaba aquí.
local function wipe()
	if wiping or not Voyage.Active then
		return
	end
	wiping = true
	token += 1 -- detiene el tramo actual
	local mine = token
	State.set("Wipe", true)
	for _, player in Voyage.members() do
		Net.event("Notice"):FireClient(player, "SHIPWRECK!", "Title", "Your voyage ends here")
	end
	task.wait(GameConfig.Respawn.WipeDelay)
	wiping = false
	State.set("Wipe", nil)
	if current(mine) then
		Voyage.finish()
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

-- Alguien cae: pierde una vida y, si le queda otra, vuelve en un rato.
local function onDeath(player: Player)
	if respawning[player] or wiping then
		return
	end
	respawning[player] = true
	local root, where = Profiles.root(player), footing(player)
	if root then
		Items.dropAll(player, "barril", root.Position)
	end
	local free = victory or ReviveConfig.Free[State.get("Stage")] == true
	local out = not free and Lives.lose(player) == 0
	State.noticeAll(
		Voyage.members(),
		if out then `{player.DisplayName} is out of lives` else `{player.DisplayName} went under`,
		"Danger"
	)
	task.wait(0.3)
	if out and Lives.left(player) == 0 then
		if respawning[player] and player.Parent and not wiping then
			Lives.fall(player, where) -- fuera, hasta que alguien pague su vuelta
			headcount()
		end
		return
	end
	local delay = if #aliveMembers() == 0 then ReviveConfig.Alone else ReviveConfig.Back
	player:SetAttribute("RespawnAt", Workspace:GetServerTimeNow() + delay)
	local mine = token
	task.wait(delay)
	player:SetAttribute("RespawnAt", nil)
	if respawning[player] and Voyage.Active and player.Parent and player:GetAttribute("InVoyage") and not wiping then
		respawning[player] = nil
		if mine == token or not Profiles.isAlive(player) then
			Spawner.at(player, whereBack(player))
		end
	end
end

-- Llega o se va alguien: ajusta la vida de los bichos, también la de los que ya están, y el precio de las compras en grupo.
-- Quien se suma tarde llega casi sin monedas, así que no las encarece.
function Voyage.crewChanged()
	Monsters.setCrew(headcount())
end

function Voyage.join(player: Player)
	player:SetAttribute("CrewId", 0)
	Profiles.beginVoyage(player)
	Items.reset(player, true)
	Voyage.crewChanged()
	local first = Travel.StartAt
	local crew = Voyage.members()
	local index = table.find(crew, player) or 1
	-- Antes de zarpar puede faltar gente por llegar: cuentan todos los que salieron del lobby
	local size = if ReviveConfig.Free[State.get("Stage")] then math.max(#crew, awaited) else #crew
	if Lives.join(player, size) == 0 and not victory then
		Lives.fall(player, nil) -- se le cortó la conexión estando fuera
		headcount()
	else
		Spawner.at(player, if first then stopSpawn(RouteConfig.Stops[first], index) else whereBack(player))
	end
	player:SetAttribute("Traveling", nil)
	if next(crowned) then
		award(player, DateTime.now().UnixTimestampMillis) -- se le cortó justo antes del cofre, y ha vuelto para la fiesta
	end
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
	local first = Travel.StartAt or 1
	local home = RouteConfig.Stops[first]
	World.waitFor(home.Id)
	awaited = math.max(crew, 1)
	founders = awaited
	Lives.reset()
	resetEncounters(home)
	respawning = {}
	hunts, crowned = {}, {}
	State.set("Mood", nil)
	wiping, victory = false, false
	Loot.clear()
	Items.clearDrops()
	Shop.resetContributions()
	Monsters.clearGroup(nil)
	State.set("Phase", "Voyage")
	State.set("Stage", "Fiesta")
	State.set("Lighthouse", if first == 1 then "Off" else "Eaten")
	reachSafePort(portBefore(first))
	State.set("SafeCity", nil)
	guide(nil)
	State.trail({})
	Boss.hide()
	Boat.spawn(home)
	Voyage.Active = true
	starting = false
	task.spawn(registerShops)
	if first == 1 then
		task.spawn(story)
	else
		task.spawn(skipStory, first)
	end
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
		Lives.leave(player)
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
	quarry(nil)
	State.trail({})
	State.set("SafeCity", nil)
	State.set("Mood", nil)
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
	Boat.release()
	resetEncounters(stop)
	reachSafePort(portBefore(index))
	victory = false
	Lives.raise() -- que nadie se quede fuera al saltar; a los demás no les da vidas
	State.set("Phase", "Voyage") -- por si se usa con el "FIN" en pantalla
	if Boat.Root and Boat.Model then
		Boat.Root:SetAttribute("Driver", 0)
		Boat.Root:SetAttribute("Frozen", nil)
		Boat.Root.AssemblyLinearVelocity = Vector3.zero
		Boat.Model:PivotTo(Boat.dockFrame(stop) + Vector3.new(0, 0, if stop.Kind == "Final" then 60 else 300))
	end
	State.set("Lighthouse", "Eaten")
	task.wait(0.3)
	for i, player in Voyage.members() do
		Spawner.move(player, Boat.spawnFrame(i) or stopSpawn(stop, i))
	end
	task.spawn(if stop.Kind == "Final" then arriveAtLair else route, index)
end

-- ¿Se ha quedado atrás quien nada aquí? Cerca de una isla nunca hace falta la cuerda, salvo que alguien se cuele por
-- debajo del fondo.
local function adrift(position: Vector3): boolean
	local boat, rules = Boat.Root, GameConfig.Overboard
	if not boat then
		return false
	elseif position.Y < RouteConfig.SeabedY - 14 then
		return true
	end
	local away = Boat.hullDistance(position)
	if away < rules.Near then
		return false
	end
	for _, stop in RouteConfig.Stops do
		if (position - stop.Center).Magnitude < stop.Radius + 60 then
			return false
		end
	end
	local velocity, offset = boat.AssemblyLinearVelocity, boat.Position - position
	local leaving = Vector3.new(velocity.X, 0, velocity.Z):Dot(offset.Unit)
	return away > rules.Far or leaving > rules.Leaving
end

local function rescueLoop()
	-- Hombre al agua: si el barco se aleja, una cuerda te devuelve a cubierta.
	local seconds = GameConfig.Overboard.Seconds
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
				lost = swimming and adrift(root.Position)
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
			player:SetAttribute("Rescue", seconds - overboard[player])
			if overboard[player] >= seconds then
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

-- Un jefe menos: se apunta a quienes estaban ahí. Y él, antes de irse, presenta al siguiente.
local function bossDown(m: any)
	local fight = m.Memory.Fight
	if not MonsterConfig.Bosses[m.Def.Behavior] or m.Minion then
		return
	end
	local words = "Cae:" .. m.Species
	if StoryConfig.Lines[words] then
		task.delay(1.6, say, words)
	end
	if m.Group then
		stamp(m.Group, true)
	end
	-- Cuántos van ya en los tablones del barco. El Tragamares y Su Piojeza no salen en ellos
	local listed, caught, total = false, 0, 0
	for _, board in CollectionService:GetTagged("SeBusca") do
		if board:GetAttribute("Small") and board:IsDescendantOf(Workspace) then
			total += 1
			caught += if board:GetAttribute("Caught") then 1 else 0
			listed = listed or board:GetAttribute("Boss") == m.Species
		end
	end
	if listed then
		local text = `{m.Variant.Name} is on your boat's catch board: {caught} of {total}!`
		State.noticeAll(Voyage.members(), text, "Good")
	end
	for _, player in if fight then fight:witnesses() else Voyage.members() do
		local id = player.UserId
		hunts[id] = hunts[id] or {}
		hunts[id][m.Species] = true
	end
end

-- Hasta que caiga la última nasa de la fiesta, el barco no se mueve del muelle.
local function moored(): string?
	local words = StoryConfig.Moored[State.get("Stage")]
	return if words then string.format(words, Monsters.countGroup("Fiesta")) else nil
end

function Voyage.start()
	Boat.Moored = moored
	Lives.start({
		Members = Voyage.members,
		Active = function()
			return Voyage.Active and not wiping
		end,
		Rise = rise,
		Sink = wipe,
	})
	Spawner.OnVoyageDeath = onDeath
	table.insert(Monsters.Died, bossDown)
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
