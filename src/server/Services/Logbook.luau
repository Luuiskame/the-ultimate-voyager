--!strict
-- Cuaderno de bitácora: apunta en las estadísticas de Roblox hasta dónde llega cada quien y dónde lo deja, para saber qué parte del
-- juego aburre o cuesta de más. Qué es cada apunte y dónde se ve, en docs/estadisticas.md.
--
-- Solo mira lo que los demás servicios ya cuentan (State y los atributos de cada jugador): no cambia nada de la partida y, si Roblox
-- no acepta un apunte, se pierde y ya está.
-- Las partidas de quien creó el juego no se apuntan: lo tiene todo gratis, y falsearían los números.
-- Roblox solo recibe los del juego publicado. En Studio salen en la consola, con [Bitácora].
local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MonsterConfig = require(ReplicatedStorage.Shared.Config.MonsterConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local Monsters = require(script.Parent.Monsters)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)
local Travel = require(script.Parent.Travel)

local Logbook = {}

local IS_STUDIO = RunService:IsStudio()
local NEAR = 100 -- studs: a menos de esto de un jefe despierto, se está peleando con él (el corro más ancho mide 74)
local SORE = 30 -- segundos en los que irse es irse por haber caído

-- Los pasos -------------------------------------------------------------------------------------------

-- Se leen en los paneles de Roblox: sin acentos, comas ni comillas. El número de cada paso es el de su barra: si se añade una isla,
-- los de detrás se corren, y al mirarlos hay que elegir fechas de después del cambio.
local LOBBY = { "Entra al juego", "Sube a un muelle", "Zarpa del lobby" }
local STEPS: { string } = {} -- los del viaje
local STAGES: { [string]: number } = {} -- a qué paso se llega en cada etapa (State.Stage)
local BEGINNING = 0 -- hasta qué paso del viaje llega el embudo de las primeras veces

local function add(name: string, stage: string?)
	table.insert(STEPS, name)
	if stage then
		STAGES[stage] = #STEPS
	end
end

-- "Isla 2 - Selva Rebote". Sale del Id, que no cambia aunque la isla se rebautice.
local function label(kind: string, number: number, id: string): string
	local short = `{kind} {number}`
	local spaced = string.gsub(id, "(%l)(%u)", "%1 %2")
	local name = string.gsub(spaced, "(%a)(%d)", "%1 %2")
	return if name == short then short else `{short} - {name}`
end

add("Llega a la fiesta", "Fiesta")
add("Toca la campana", "Aparicion")
add("Vence a las nasas", "Zarpar")
add("Se hace a la mar", "Mar")
local islands, ports = 0, 0
for _, stop in RouteConfig.Stops do
	if stop.Kind == "Island" then
		islands += 1
		add(label("Isla", islands, stop.Id), stop.Id)
	elseif stop.Kind == "City" then
		ports += 1
		add(label("Puerto", ports, stop.Id), stop.Id)
		if ports == 2 then
			BEGINNING = #STEPS -- las seis primeras islas
		end
	elseif stop.Kind == "Final" then
		add("Batalla con el Tragamares", "Batalla")
		add("Faro Viejo", stop.Id)
		add("Abre el cofre final")
	end
end

-- Los apuntes -----------------------------------------------------------------------------------------

type Mate = { Doing: string, Fell: number }

local trip = "" -- identificador de este viaje: separa los viajes de una misma persona
local began = 0
local reached = 0 -- por qué paso va la tripulación
local aboard: { [Player]: Mate } = {} -- quienes siguen en el viaje: qué hacían hace un segundo y cuándo cayeron
local beginner: { [Player]: number } = {} -- por qué paso de las primeras veces va cada quien, para no repetirlo
local complained = false

local function note(player: Player, text: string, send: () -> ())
	if IS_STUDIO then
		print(`[Bitácora] {player.Name}: {text}`)
	end
	local ok, problem = pcall(send)
	if not ok and not complained then
		complained = true
		warn(`[Bitácora] Roblox no ha aceptado un apunte: {problem}`)
	end
end

local function fields(first: string, second: string?, third: string?): { [string]: any }
	local keys, list = Enum.AnalyticsCustomFieldKeys, {} :: { [string]: any }
	list[keys.CustomField01.Name] = first
	if second then
		list[keys.CustomField02.Name] = second
	end
	if third then
		list[keys.CustomField03.Name] = third
	end
	return list
end

-- Las primeras veces de alguien, del lobby al segundo puerto. Roblox cuenta cada paso una sola vez en la vida de esa persona.
-- Quien ya va más allá (porque volvió tras un corte) lo ha terminado.
local function discover(player: Player, reachedBy: number)
	local number = math.min(reachedBy, #LOBBY + BEGINNING)
	if number <= (beginner[player] or 0) then
		return
	end
	beginner[player] = number
	local name = LOBBY[number] or STEPS[number - #LOBBY]
	note(player, `Onboarding {number}, {name}`, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(player, number, name)
	end)
end

-- Con cuántos zarpó, para ver si quien juega solo se va antes.
local function company(player: Player): string
	local cargo: any = player:GetJoinData().TeleportData
	local crew = if type(cargo) == "table" and type(cargo.Crew) == "table" then #cargo.Crew else 1
	return if crew == 1 then "Solo" else `{crew} personas`
end

local function advance(player: Player, number: number)
	discover(player, #LOBBY + number)
	local name = STEPS[number]
	local with = if number == 1 then company(player) else nil
	note(player, `Viaje {number}, {name}{if with then ` ({with})` else ""}`, function()
		local extra = if with then fields(with) else nil
		AnalyticsService:LogFunnelStepEvent(player, "Viaje", trip, number, name, extra)
	end)
end

local function reach(number: number?)
	if number and number > reached then
		reached = number
		for player in aboard do
			advance(player, number)
		end
	end
end

local function leave(player: Player, how: string)
	local mate = aboard[player]
	if not mate then
		return
	end
	aboard[player] = nil
	local where, minutes = STEPS[reached], (os.clock() - began) / 60
	local text = string.format("DejaElViaje, a los %.1f minutos: %s / %s / %s", minutes, where, mate.Doing, how)
	note(player, text, function()
		AnalyticsService:LogCustomEvent(player, "DejaElViaje", minutes, fields(where, mate.Doing, how))
	end)
end

local function everyoneLeaves(how: string)
	for player in table.clone(aboard) do
		leave(player, how)
	end
end

-- Quien vuelve tras un corte sigue en el mismo viaje: Roblox no cuenta dos veces lo que ya había hecho.
local function board(player: Player)
	if player:GetAttribute("InVoyage") ~= true or aboard[player] then
		return
	end
	aboard[player] = { Doing = "En tierra", Fell = -SORE }
	advance(player, 1)
	if reached > 1 then
		advance(player, reached)
	end
end

-- Un jefe menos. Al lado de cuántos llegan a su isla, dice cuántos pasan de largo.
local function bossDown(m: any)
	if not MonsterConfig.Bosses[m.Def.Behavior] or m.Minion then
		return
	end
	local fight = m.Memory.Fight
	local witnesses: { Player }? = if fight then fight:witnesses() else nil
	for player in aboard do
		if not witnesses or table.find(witnesses, player) then
			note(player, `VenceAlJefe, {STEPS[reached]}`, function()
				AnalyticsService:LogCustomEvent(player, "VenceAlJefe", 1, fields(STEPS[reached]))
			end)
		end
	end
end

-- Qué hace cada quien ------------------------------------------------------------------------------------

local function fighting(position: Vector3): boolean
	for _, m in Monsters.All do
		if m.Holder:GetAttribute("Awake") and (m.Home - position).Magnitude < NEAR then
			return true
		end
	end
	return false
end

local function doing(player: Player, mate: Mate): string
	if player:GetAttribute("RespawnAt") then
		mate.Fell = os.clock()
	end
	local stage, root = State.get("Stage"), Profiles.root(player)
	if player:GetAttribute("Out") then
		return "Sin vidas"
	elseif os.clock() - mate.Fell < SORE then
		return "Acaba de caer"
	elseif stage == "Batalla" or root and fighting(root.Position) then
		return "Pelea con el jefe"
	end
	return if stage == "Mar" then "Navegando" else "En tierra"
end

-- Alguien entra en este servidor (init.server lo llama cuando ya se sabe si es quien creó el juego).
function Logbook.join(player: Player)
	if not player.Parent or Profiles.isCreator(player) and not IS_STUDIO then
		return
	end
	if Travel.Role ~= "Voyage" then
		discover(player, 1)
		player:GetAttributeChangedSignal("CrewId"):Connect(function()
			if (player:GetAttribute("CrewId") :: number? or 0) > 0 then
				discover(player, 2)
			end
		end)
	end
	player:GetAttributeChangedSignal("Traveling"):Connect(function()
		local to = player:GetAttribute("Traveling")
		if to == "Mar" then
			discover(player, 3)
		elseif to == "Puerto" then
			leave(player, "Vuelve al lobby")
		end
	end)
	player:GetAttributeChangedSignal("InVoyage"):Connect(function()
		board(player)
	end)
end

function Logbook.start()
	local function watch(name: string, changed: (any) -> ())
		State.Folder:GetAttributeChangedSignal(name):Connect(function()
			changed(State.get(name))
		end)
	end
	watch("Phase", function(phase)
		if phase == "Voyage" then
			trip, began, reached = HttpService:GenerateGUID(false), os.clock(), 1
			table.clear(aboard)
		end
	end)
	watch("Stage", function(stage)
		reach(STAGES[stage])
	end)
	watch("Wipe", function(wiped)
		if wiped then
			everyoneLeaves("Naufragio")
		end
	end)
	watch("Lighthouse", function(light)
		if light == "Old" then -- la luz ha vuelto a su faro: se acabó la historia
			reach(#STEPS)
			everyoneLeaves("Termina la historia")
		end
	end)
	table.insert(Monsters.Died, bossDown)
	Players.PlayerRemoving:Connect(function(player)
		leave(player, "Cierra el juego")
		beginner[player] = nil
	end)
	if not IS_STUDIO then
		-- El servidor de un viaje se cierra al irse la última persona. Por si acaso, un respiro para que salga su apunte.
		game:BindToClose(function()
			task.wait(2)
		end)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			for player, mate in aboard do
				mate.Doing = doing(player, mate)
			end
		end
	end)
end

return Logbook
