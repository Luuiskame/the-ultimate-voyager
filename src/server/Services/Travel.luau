--!strict
-- Quién navega dónde. El lobby es de todos; el mar, de una sola tripulación.
--
--   Lobby   servidor público: solo la plaza y los muelles.
--   Voyage  servidor reservado: solo la ruta, para UNA tripulación. Nadie más puede entrar.
--           Si a uno privado llega alguien sin tripulación, es un lobby (ver Travel.isPrivate).
--   Both    archivo local de Studio (sin publicar): Roblox no deja teletransportar desde ahí, así que
--           el viaje corre en este mismo servidor y de uno en uno.
--
-- Al zarpar se inventa un identificador y se manda con él a toda la tripulación: Roblox crea ese
-- servidor cuando llega la primera persona y lo cierra solo cuando se va la última.
--
-- Para probar sin publicar: en Studio, antes de dar Play, pon en Workspace uno de estos atributos (o los dos).
--   EmpezarEn = "Volcancito"   el juego arranca ya en esa isla, con el barco amarrado: ni lobby ni travesía.
--   EnsayoViaje = 2            arranca como el mar de una tripulación de ese tamaño.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.Config.GameConfig)
local RouteConfig = require(ReplicatedStorage.Shared.Config.RouteConfig)
local State = require(script.Parent.State)

export type Role = "Lobby" | "Voyage" | "Both"
-- Lo que la tripulación lleva consigo de un servidor al otro.
export type Manifest = { Crew: { number }, Size: number, Vip: string? }
type Trip = { To: string, Options: TeleportOptions, Tries: { [Player]: number } }

local RULES = GameConfig.Travel
local IS_STUDIO = RunService:IsStudio()

local Travel = {}
Travel.Role = "Lobby" :: Role

local trips: { [Player]: Trip } = {}
local homeVip: string? = nil -- servidor privado del que salió la tripulación, para devolverla ahí

-- Parada en la que empieza la prueba (índice en RouteConfig.Stops). nil = desde el principio, como siempre.
local function startingStop(): number?
	local wanted: any = if IS_STUDIO then Workspace:GetAttribute("EmpezarEn") else nil
	if wanted == nil or wanted == "" then
		return nil
	end
	local function plain(text: any): string
		return (string.gsub(string.lower(tostring(text)), "%s", ""))
	end
	local names: { string } = {}
	for index, stop in RouteConfig.Stops do
		if wanted == index or plain(wanted) == plain(stop.Id) or plain(wanted) == plain(stop.Name) then
			return index
		end
		table.insert(names, stop.Id)
	end
	warn(`[Pruebas] EmpezarEn = "{wanted}" no es ninguna parada. Valen: {table.concat(names, ", ")}`)
	return nil
end
Travel.StartAt = startingStop()

local function rehearsal(): number
	local value = if IS_STUDIO then Workspace:GetAttribute("EnsayoViaje") else nil
	if type(value) == "number" then
		return math.clamp(math.floor(value), 0, GameConfig.MaxCrew)
	end
	return if Travel.StartAt then 1 else 0
end

local rehearsalCrew: Manifest = { Crew = {}, Size = GameConfig.MaxCrew }

-- Con quién y para cuántos zarpó este jugador (nil = no viene de ningún muelle).
function Travel.manifest(player: Player): Manifest?
	if rehearsal() > 0 then
		table.insert(rehearsalCrew.Crew, player.UserId)
		return rehearsalCrew
	end
	local join = player:GetJoinData()
	local cargo: any = join.TeleportData
	if type(cargo) ~= "table" or type(cargo.Crew) ~= "table" or type(cargo.Size) ~= "number" then
		return nil
	end
	if join.SourcePlaceId ~= game.PlaceId and not IS_STUDIO then
		return nil -- solo vale lo que mandó este mismo juego
	end
	if not table.find(cargo.Crew, player.UserId) then
		return nil
	end
	homeVip = if type(cargo.Vip) == "string" then cargo.Vip else nil
	return cargo
end

-- A cuántas personas hay que esperar.
function Travel.expected(manifest: Manifest): number
	return if rehearsal() > 0 then rehearsal() else #manifest.Crew
end

-- ¿Es un servidor privado sin dueño? Casi siempre lo abrió una tripulación al zarpar, pero no basta para saberlo: Roblox también mete
-- en uno así a quien prueba el juego en «preview» (early testers). Tomarlo por un mar los devolvía al puerto una y otra vez, sin fin.
function Travel.isPrivate(): boolean
	return not IS_STUDIO and game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
end

-- Decide qué servidor es este. En uno privado, y en Studio, puede tardar lo que tarde en entrar la primera persona.
function Travel.resolve(): Role
	local role: Role
	if rehearsal() > 0 then
		role = "Voyage"
	elseif IS_STUDIO and game.PlaceId == 0 then
		role = "Both"
	elseif IS_STUDIO or Travel.isPrivate() then
		-- El id no lo aclara: lo dice quien llega. Con tripulación, es su mar; sin ella, el lobby.
		local first = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
		role = if Travel.manifest(first) then "Voyage" else "Lobby"
	else
		role = "Lobby"
	end
	Travel.setRole(role)
	return role
end

function Travel.setRole(role: Role)
	Travel.Role = role
	State.set("Role", role)
end

local function failed(player: Player)
	local trip = trips[player]
	trips[player] = nil
	if not trip or not player.Parent then
		return
	end
	if trip.To == "Puerto" then
		-- Volver a entrar al juego ya es llegar al puerto: mejor eso que un mar vacío.
		player:Kick("We couldn't take you to the port. Rejoin the game and you'll show up there.")
	else
		player:SetAttribute("Traveling", nil)
		player:SetAttribute("CrewId", 0) -- si sigue en el aro, Crews lo apunta otra vez
		State.notice(player, "The boat couldn't set sail. Try again", "Error")
	end
end

local function stillHere(players: { Player }, trip: Trip): { Player }
	local list: { Player } = {}
	for _, player in players do
		if player.Parent and trips[player] == trip then
			table.insert(list, player)
		end
	end
	return list
end

-- Un viaje puede fallar entero (aquí) o solo para alguien (TeleportInitFailed, abajo).
local function depart(players: { Player }, trip: Trip): boolean
	for try = 1, if IS_STUDIO then 1 else RULES.Tries do
		local group = stillHere(players, trip)
		if #group == 0 then
			return true
		end
		local ok, problem = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, group, trip.Options)
		end)
		if ok then
			task.delay(RULES.Patience, function()
				for _, player in stillHere(group, trip) do
					failed(player) -- sigue aquí mucho después: se perdió por el camino
				end
			end)
			return true
		end
		warn(`[Viaje] intento {try}: {problem}`)
		task.wait(try * 1.5)
	end
	return false
end

local function send(players: { Player }, to: string, options: TeleportOptions): boolean
	local trip: Trip = { To = to, Options = options, Tries = {} }
	for _, player in players do
		trips[player] = trip
		player:SetAttribute("Traveling", to)
	end
	-- Un respiro para que cada pantalla tape el cambio antes de irse.
	task.wait(RULES.Curtain)
	if depart(players, trip) then
		return true
	end
	for _, player in stillHere(players, trip) do
		failed(player)
	end
	return false
end

-- Toda la tripulación a un mar recién estrenado, solo suyo. Devuelve false si no pudo salir nadie.
function Travel.sail(crew: { Player }, size: number): boolean
	local ids: { number } = {}
	for _, player in crew do
		table.insert(ids, player.UserId)
	end
	local manifest: Manifest = {
		Crew = ids,
		Size = size,
		Vip = if game.PrivateServerOwnerId ~= 0 then game.PrivateServerId else nil,
	}
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData(manifest :: any)
	return send(crew, "Mar", options)
end

-- De vuelta al lobby, juntos.
function Travel.home(players: { Player })
	if #players == 0 then
		return
	end
	local options = Instance.new("TeleportOptions")
	if homeVip then
		options.VipServerId = homeVip
	end
	send(players, "Puerto", options)
end

-- ¿Ya terminó de cargar? (puede estar viendo un anuncio o bajando el juego)
function Travel.isReady(player: Player): boolean
	return (player :: any).Presence == (Enum :: any).PlayerPresence.Connected
end

function Travel.start()
	TeleportService.TeleportInitFailed:Connect(function(player: Player, result, message)
		local trip = trips[player]
		if not trip then
			return
		end
		local tries = (trip.Tries[player] or 0) + 1
		trip.Tries[player] = tries
		warn(`[Viaje] {result.Name}: {message}`)
		local again = result == Enum.TeleportResult.Failure or result == Enum.TeleportResult.Flooded
		if not again or tries > RULES.Tries then
			failed(player)
			return
		end
		task.wait(if result == Enum.TeleportResult.Flooded then 15 else 1.5)
		if trips[player] == trip and player.Parent then
			depart({ player }, trip)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		trips[player] = nil
	end)
end

return Travel
