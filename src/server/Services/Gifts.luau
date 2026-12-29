--!strict
-- Regalos de quien creó el juego: el arma que quiera, a quien quiera de su mismo servidor, y con un aviso.
--
--   Permanente   la lleva en todas sus partidas, como si hubiera comprado su pase.
--   Temporal     lo mismo, hasta que pase el tiempo elegido.
--   Partida      un solo viaje: el que está haciendo o, si está en el lobby, el próximo.
--
-- Se guardan en el almacén "Regalos", cada persona en su clave "User_<UserId>". Así la acompañan al mar, que es otro
-- servidor, y a la próxima vez que juegue. No van con el teletransporte: esos datos pasan por el equipo de quien juega
-- y se podrían falsear.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GiftConfig = require(ReplicatedStorage.Shared.Config.GiftConfig)
local Net = require(ReplicatedStorage.Shared.Net)
local RewardConfig = require(ReplicatedStorage.Shared.Config.RewardConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)

type Gift = { Mode: string, Until: number? } -- Until = a qué hora (os.time) se acaba uno temporal
type List = { [string]: Gift } -- por arma

local Gifts = {}

local KEY = "User_"
local TRIES = 4

local store: DataStore? = nil -- nil = no se puede guardar (ver open): los regalos duran hasta que se vaya
local ready = false
local kept: { [number]: List } = {} -- lo guardado de quienes están aquí, por UserId
local trips: { [number]: List } = {} -- lo de una sola partida que se está gastando en este viaje
local aboard: { [Player]: boolean } = {}
local warned: { [Player]: { [string]: boolean } } = {} -- a quién se le avisó ya de que se le acaba
local busy: { [Player]: boolean } = {}

local function over(gift: Gift): boolean
	return gift.Until ~= nil and gift.Until <= os.time()
end

-- ¿Vale más `new` que `old`? Un regalo nunca estropea otro mejor.
local function better(new: Gift, old: Gift?): boolean
	if not old or over(old) then
		return true
	end
	local a, b = table.find(GiftConfig.Modes, new.Mode) or 0, table.find(GiftConfig.Modes, old.Mode) or 0
	return a > b or (a == b and (new.Until or 0) > (old.Until or 0))
end

-- El regalo de esa arma que tiene ahora mismo.
local function current(userId: number, id: string): Gift?
	local best: Gift? = nil
	for _, list in { kept[userId] or {}, trips[userId] or {} } do
		local gift = list[id]
		if gift and not over(gift) and better(gift, best) then
			best = gift
		end
	end
	return best
end

-- Lo que le toca, a la vista de todos: Profiles se lo da (o se lo quita) y las pantallas lo enseñan.
local function publish(player: Player)
	for _, id in GiftConfig.Weapons do
		local gift = current(player.UserId, id)
		player:SetAttribute("Gift_" .. id, if gift then gift.Mode else nil)
		player:SetAttribute("GiftUntil_" .. id, if gift then gift.Until else nil)
	end
	Profiles.syncPaid(player)
end

-- Guardar -------------------------------------------------------------------------------------------

-- Lo que hay en el almacén, sin lo caducado.
local function read(data: any): List
	local list: List = {}
	for id, gift in if type(data) == "table" and type(data.Gifts) == "table" then data.Gifts else {} do
		if type(gift) == "table" and not over(gift) then
			list[id] = gift
		end
	end
	return list
end

-- Cambia lo guardado de alguien y devuelve cómo queda, o nil si no se pudo. `edit` se repite en cada intento: tiene
-- que dar lo mismo aunque el anterior sí llegara a escribir.
local function change(userId: number, edit: (List) -> ()): List?
	local from = store
	if not from then
		local list = table.clone(kept[userId] or {})
		edit(list)
		return list
	end
	for try = 1, TRIES do
		local after: List = {}
		local ok, problem = pcall(function()
			from:UpdateAsync(KEY .. userId, function(data: any)
				after = read(data)
				edit(after)
				return { Gifts = after }, { userId }
			end)
		end)
		if ok then
			return after
		end
		warn(`[Regalos] intento {try} de guardar: {problem}`)
		if try < TRIES then
			task.wait(2 ^ (try - 1))
		end
	end
	return nil
end

-- Al zarpar se gasta lo que era para una sola partida. Queda apuntado en este servidor: si se desconecta y vuelve al
-- mismo viaje, la sigue teniendo.
local function embark(player: Player)
	local list = kept[player.UserId]
	if not list then
		return -- todavía se está leyendo: se hará al terminar
	end
	local trip = trips[player.UserId] or {}
	local spent: { string } = {}
	for id, gift in table.clone(list) do
		if gift.Mode == "Partida" then
			trip[id], list[id] = gift, nil
			table.insert(spent, id)
		end
	end
	trips[player.UserId] = trip
	if #spent > 0 then
		task.spawn(change, player.UserId, function(saved: List)
			for _, id in spent do
				if saved[id] and saved[id].Mode == "Partida" then
					saved[id] = nil
				end
			end
		end)
	end
end

local function load(player: Player)
	while not ready do
		task.wait()
	end
	local from, list = store, {}
	if from then
		local options = Instance.new("DataStoreGetOptions")
		options.UseCache = false -- pudo escribirlo otro servidor hace un instante
		local try = 0
		while true do
			local ok, data = pcall(function()
				return from:GetAsync(KEY .. player.UserId, options)
			end)
			if ok then
				list = read(data)
				break
			end
			warn(`[Regalos] no se pudo leer lo de {player.Name}: {data}`)
			try += 1
			task.wait(math.min(2 ^ try, 30))
			if not player.Parent then
				return
			end
		end
	end
	if not player.Parent then
		return
	end
	-- Si le regalaron algo mientras se leía, lo que hay es más nuevo.
	kept[player.UserId] = kept[player.UserId] or list
	if aboard[player] then
		embark(player)
	end
	publish(player)
end

local function watch(player: Player)
	local function moved()
		local now = player:GetAttribute("InVoyage") == true
		if now == (aboard[player] == true) then
			return
		end
		aboard[player] = if now then true else nil
		if now then
			embark(player)
		else
			trips[player.UserId] = nil -- se acabó la partida
		end
		publish(player)
	end
	player:GetAttributeChangedSignal("InVoyage"):Connect(moved)
	moved()
	load(player)
end

-- Lo que se acaba: un aviso un poco antes y otro al quitárselo.
local function step()
	for _, player in Players:GetPlayers() do
		local list = kept[player.UserId]
		if not list then
			continue
		end
		for id, gift in table.clone(list) do
			local left = if gift.Until then gift.Until - os.time() else math.huge
			local def = WeaponConfig.Weapons[id]
			if left > GiftConfig.Warning or not def then
				continue
			end
			local told: { [string]: boolean } = warned[player] or {}
			warned[player] = told
			if left <= 0 then
				told[id] = nil
				list[id] = nil
				publish(player)
				State.notice(player, `Time's up for {def.Name}: it was a temporary gift`, "Info")
			elseif not told[id] then
				told[id] = true
				State.notice(player, `{def.Name} has one minute left: it's a temporary gift`, "Info")
			end
		end
	end
end

-- Regalar -------------------------------------------------------------------------------------------

type Outcome = "Done" | "Had" | "Failed" | "Away"

-- Se lo apunta y se lo da. `leaving` = aunque esté zarpando: se lo encuentra al llegar.
local function grant(target: Player, id: string, gift: Gift, leaving: boolean?): Outcome
	local userId = target.UserId
	if target:GetAttribute("Traveling") ~= nil and not leaving then
		return "Away" -- entre dos servidores no hay a quién avisar
	end
	-- En pleno viaje, lo de una partida no hace falta guardarlo: se acaba con él.
	local trip = gift.Mode == "Partida" and target:GetAttribute("InVoyage") == true
	if not better(gift, current(userId, id)) or (trip and Profiles.has(target, id)) then
		return "Had"
	end
	if trip then
		local list = trips[userId] or {}
		list[id], trips[userId] = gift, list
	else
		local after = change(userId, function(list)
			if better(gift, list[id]) then
				list[id] = gift
			end
		end)
		if not after then
			return "Failed"
		elseif not target.Parent then
			return "Done" -- se fue justo ahora: se la encuentra al volver
		end
		kept[userId] = after
	end
	if warned[target] then
		warned[target][id] = nil
	end
	publish(target)
	return "Done"
end

local function give(admin: Player, target: Player, id: string, mode: string, span: GiftConfig.Span?): Outcome
	local voyage = target:GetAttribute("InVoyage") == true
	local outcome = grant(target, id, { Mode = mode, Until = if span then os.time() + span.Seconds else nil })
	if outcome == "Done" and target.Parent then
		Net.event("Reward"):FireClient(target, "Gift", id, admin.Name, GiftConfig.describe(mode, span, voyage))
	end
	return outcome
end

-- Un arma prestada, como recompensa (Services/Lockers): para el viaje que está haciendo o, si está en el lobby, para el
-- próximo. Si esa ya la tiene, otra. Devuelve cuál le ha tocado, o nil si las tiene todas.
function Gifts.lend(player: Player, id: string): string?
	local gift: Gift = { Mode = "Partida" }
	for _, other in { id, table.unpack(RewardConfig.Spare) } do
		local outcome: Outcome = if player:GetAttribute("Owns_" .. other) == true
			then "Had"
			else grant(player, other, gift, true)
		if outcome == "Failed" and player.Parent then
			-- La recompensa ya está cobrada: que al menos la tenga mientras siga en este servidor.
			local list = kept[player.UserId] or {}
			list[other], kept[player.UserId] = gift, list
			publish(player)
			State.notice(player, "Roblox isn't responding: your loan only lasts until you leave this server", "Error")
			return other
		elseif outcome == "Done" then
			return other
		end
	end
	return nil
end

local function take(admin: Player, target: Player, id: string): Outcome
	local userId = target.UserId
	if not current(userId, id) then
		return "Had"
	end
	if kept[userId] and kept[userId][id] then
		local after = change(userId, function(list)
			list[id] = nil
		end)
		if not after then
			return "Failed"
		elseif not target.Parent then
			return "Done"
		end
		kept[userId] = after
	end
	if trips[userId] then
		trips[userId][id] = nil
	end
	publish(target)
	State.notice(target, `The creator @{admin.Name} has taken back a gift: {WeaponConfig.Weapons[id].Name}`, "Info")
	return "Done"
end

local function names(list: { Player }): string
	if #list > 3 then
		return `{#list} people`
	end
	local texts: { string } = {}
	for _, player in list do
		table.insert(texts, player.DisplayName)
	end
	return table.concat(texts, ", ")
end

local function reply(player: Player, ok: boolean, text: string)
	if player.Parent then
		Net.event("GiftResult"):FireClient(player, ok, text)
	end
end

local function onAction(player: Player, action: any, ids: any, id: any, mode: any, spanIndex: any)
	if not Profiles.isCreator(player) or (action ~= "Give" and action ~= "Take") or type(ids) ~= "table" then
		return
	end
	local span = if mode == "Temporal" and type(spanIndex) == "number" then GiftConfig.Spans[spanIndex] else nil
	local valid = action == "Take" or (table.find(GiftConfig.Modes, mode) and (mode ~= "Temporal" or span))
	if not table.find(GiftConfig.Weapons, id) or not valid then
		return
	elseif busy[player] then
		reply(player, false, "Hold on: the last one is still being saved")
		return
	end
	busy[player] = true
	local results: { [Outcome]: { Player } } = { Done = {}, Had = {}, Failed = {}, Away = {} }
	local pending = 0
	for _, target in Players:GetPlayers() do
		if table.find(ids, target.UserId) then
			pending += 1
			task.spawn(function()
				local outcome: Outcome = "Failed"
				local ok, problem = pcall(function()
					outcome = if action == "Give"
						then give(player, target, id, mode, span)
						else take(player, target, id)
				end)
				if not ok then
					warn(`[Regalos] {problem}`)
				end
				table.insert(results[outcome], target)
				pending -= 1
			end)
		end
	end
	while pending > 0 do
		task.wait()
	end
	busy[player] = nil

	local weapon = WeaponConfig.Weapons[id].Name
	local lines: { string } = {}
	if #results.Done > 0 and action == "Give" then
		local voyage = results.Done[1]:GetAttribute("InVoyage") == true
		table.insert(lines, `{weapon} for {names(results.Done)}, {GiftConfig.describe(mode, span, voyage)}`)
		if not store and not (voyage and mode == "Partida") then
			table.insert(lines, "It can't be saved here: it lasts until they leave")
		end
	elseif #results.Done > 0 then
		table.insert(lines, `{weapon}: gift taken back from {names(results.Done)}`)
	end
	if #results.Had > 0 then
		local text = if action == "Give" then "Already had one as good or better" else "It wasn't a gift"
		table.insert(lines, `{text}: {names(results.Had)}`)
	end
	if #results.Away > 0 then
		table.insert(lines, `Traveling, wait until they arrive: {names(results.Away)}`)
	end
	if #results.Failed > 0 then
		table.insert(lines, `Couldn't save it, try again: {names(results.Failed)}`)
	end
	if #lines == 0 then
		table.insert(lines, "They're not here anymore")
	end
	reply(player, #results.Done > 0 and #results.Failed == 0, table.concat(lines, ". "))
end

-- En el juego publicado siempre hay almacén. En Studio, solo si se abre el juego publicado y se le da permiso (Experience
-- Settings > Security > Enable Studio Access to API Services): se prueba con una lectura.
local function open()
	pcall(function()
		local opened = DataStoreService:GetDataStore("Regalos")
		if RunService:IsStudio() then
			opened:GetAsync("Prueba")
		end
		store = opened
	end)
	ready = true
end

function Gifts.start()
	task.spawn(open)
	Net.event("GiftAction").OnServerEvent:Connect(onAction)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		kept[player.UserId] = nil
		aboard[player], warned[player], busy[player] = nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			step()
		end
	end)
end

return Gifts
