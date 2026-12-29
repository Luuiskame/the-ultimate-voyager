--!strict
-- Quién ha pasado el juego: cuántas veces, quién fue antes y qué coronas le tocan a cada quien.
--
-- Se guarda en tres almacenes ordenados, cada persona en su clave "User_<UserId>":
--   Ranking    sus victorias por 10.000.000.000, más lo que le faltaba a la hora de la última para 9.999.999.999. Así
--              basta con ordenar: a igual número de victorias, va delante quien llegó antes.
--   Primeros   a qué hora, en milisegundos, pasó el juego por primera vez. Se escribe una vez y ya no cambia.
--   Jefes      lo mismo, con la primera vez que ayudó a vencer a todos los jefes en un solo viaje.
-- En Studio se llaman igual con "_Pruebas" detrás: ganar mientras se prueba no toca la tabla de verdad.
--
-- Cada servidor, sea el lobby o el mar, relee las dos listas de vez en cuando (HallConfig.Refresh). Lo de quienes están
-- en él lo sabe antes, porque Roblox tarda un poco en ordenar lo que se acaba de escribir. El resultado va en
-- State.Champions, un texto en JSON que ve todo el mundo, y lo pinta client/View/HallView.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserService = game:GetService("UserService")

local HallConfig = require(ReplicatedStorage.Shared.Config.HallConfig)
local State = require(script.Parent.State)
local Travel = require(script.Parent.Travel)
local Trophies = require(script.Parent.Trophies)

type Numbers = { [number]: number } -- por UserId
type Row = { Id: number, Name: string, Wins: number?, At: number? } -- At = hora de su primera victoria, en segundos

local Champions = {}

local KEY = "User_"
local WIN = 10_000_000_000 -- lo que vale una victoria en "Ranking"
local TRIES = 6 -- medio minuto en total: menos de lo que dura el final

local stores: { [string]: OrderedDataStore } = {} -- vacío = no se puede guardar (ver open): dura lo que el servidor
local ready = false
local listed = false -- ¿se han podido leer ya las listas?
local asking = false -- ¿se están preguntando nombres?
local writing = 0 -- cuántas victorias se están guardando

-- Lo que se sabe de cada almacén: lo que traen las listas y lo de quienes están aquí.
local known: { [string]: Numbers } = { Ranking = {}, Primeros = {}, Jefes = {} }
local names: { [number]: string } = {}
local pioneers: Numbers = {}
for index, pioneer in HallConfig.Pioneers do
	-- A mediodía, para que en ningún país se vea el día de al lado; y en el orden en que están escritos.
	local noon = DateTime.fromIsoDate(`{pioneer.Date}T12:00:00Z`)
	if noon then
		pioneers[pioneer.UserId] = noon.UnixTimestampMillis + index
	else
		warn(`[Campeones] HallConfig.Pioneers: "{pioneer.Date}" no es una fecha. Se escribe así: 2026-12-27`)
	end
end

local board = Instance.new("StringValue")
board.Name = "Champions"
board.Parent = State.Folder

-- Las listas ----------------------------------------------------------------------------------------

-- Los `count` primeros, de menos a más (`ascending`) o al revés. Si dos valen lo mismo, salen siempre igual.
local function sorted(list: Numbers, count: number, ascending: boolean): { number }
	local ids: { number } = {}
	for id, value in list do
		if value > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		if list[a] == list[b] then
			return a < b
		end
		return (list[a] < list[b]) == ascending
	end)
	return table.move(ids, 1, math.min(count, #ids), 1, {})
end

-- Quienes llevan la corona roja, por orden; con `count`, tantas personas de la tabla. Sin haber leído la lista no se sabe.
local function best(count: number?): { number }
	return if listed then sorted(known.Ranking, count or HallConfig.Top, false) else {}
end

local function wins(id: number): number
	return (known.Ranking[id] or 0) // WIN
end

-- Los primeros en pasarlo, y a qué hora.
local function founders(): ({ number }, Numbers)
	local all = table.clone(known.Primeros)
	for id, at in pioneers do
		all[id] = math.min(all[id] or at, at)
	end
	return sorted(all, HallConfig.First, true), all
end

-- Pregunta a Roblox cómo se llaman quienes no están aquí, una sola vez a cada uno.
local function learn(ids: { number })
	while asking do
		task.wait()
	end
	local missing: { number } = {}
	for _, id in ids do
		local player = Players:GetPlayerByUserId(id)
		if player then
			names[id] = player.DisplayName
		elseif not names[id] then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	asking = true
	local ok, infos = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync(missing)
	end)
	asking = false
	if ok then
		for _, info in infos do
			names[info.Id] = info.DisplayName
		end
	else
		warn(`[Campeones] no se pudieron leer los nombres: {infos}`)
	end
end

local function crown(player: Player)
	local id = player.UserId
	local place = table.find(best(), id)
	player:SetAttribute("Wins", if known.Ranking[id] then wins(id) else nil)
	player:SetAttribute("Rank", place) -- su puesto en el Top 10, a la vista de todos (client/View/RankView)
	Trophies.set(player, "Gold", wins(id) > 0 or pioneers[id] ~= nil)
	Trophies.set(player, "Bosses", (known.Jefes[id] or 0) > 0)
	Trophies.set(player, "Red", place ~= nil)
end

-- Enseña lo que se sabe: las listas a todo el mundo, y la corona de cada quien.
local function publish()
	local ranked = best(HallConfig.Board)
	learn(ranked)
	learn((founders()))
	local top: { Row }, first: { Row } = {}, {}
	for _, id in ranked do
		table.insert(top, { Id = id, Name = names[id] or `Player {id}`, Wins = wins(id) })
	end
	local early, at = founders()
	for _, id in early do
		table.insert(first, { Id = id, Name = names[id] or `Player {id}`, At = at[id] // 1000 })
	end
	board.Value = HttpService:JSONEncode({ Top = if listed then top else nil, First = first })
	for _, player in Players:GetPlayers() do
		crown(player)
	end
end

-- Relee una lista. De quienes están aquí se queda con lo que ya se sabía, si es más nuevo.
local function fetch(name: string, count: number, ascending: boolean)
	local page = stores[name]:GetSortedAsync(ascending, count):GetCurrentPage()
	local list: Numbers = {}
	for _, entry in page do
		local id = tonumber(string.sub(entry.key, #KEY + 1))
		if id then
			list[id] = entry.value
		end
	end
	for _, player in Players:GetPlayers() do
		local id = player.UserId
		local mine, theirs = known[name][id], list[id]
		if mine then
			list[id] = if not theirs then mine elseif ascending then math.min(mine, theirs) else math.max(mine, theirs)
		end
	end
	known[name] = list
end

local function refresh(): boolean
	local ok, problem = pcall(function()
		if next(stores) then
			fetch("Ranking", HallConfig.Board, false)
			listed = true
			fetch("Primeros", HallConfig.First, true)
		end
		listed = true
	end)
	if not ok then
		warn(`[Campeones] no se pudieron leer las listas: {problem}`)
	end
	return ok
end

-- Guardar -------------------------------------------------------------------------------------------

-- Cambia el número guardado de alguien y devuelve cómo queda, o nil si no se pudo. `edit` se repite en cada intento:
-- tiene que dar lo mismo aunque el anterior sí llegara a escribir. (Los almacenes ordenados no admiten la lista de
-- UserIds: de quién es cada número lo dice su clave.)
local function change(name: string, id: number, edit: (number) -> number): number?
	local from = stores[name]
	if not from then
		return known[name][id]
	end
	for try = 1, TRIES do
		local after: number? = nil
		local ok, problem = pcall(function()
			from:UpdateAsync(KEY .. id, function(saved: any): any
				local old = if type(saved) == "number" then saved else 0
				local new = edit(old)
				after = new
				return if new == old then nil else new -- nil = se queda como está
			end)
		end)
		if ok and after then
			known[name][id] = after
			return after
		end
		warn(`[Campeones] intento {try} de guardar en {name}: {problem}`)
		if try < TRIES then
			task.wait(2 ^ (try - 1))
		end
	end
	return nil
end

local function record(player: Player, at: number, hunter: boolean)
	local id = player.UserId
	-- Cada victoria se reconoce por su segundo: si un intento falla pero sí escribió, el siguiente no la repite.
	local last = known.Ranking[id] or 0
	local second = math.max(at // 1000, if last > 0 then WIN - last % WIN else 0)
	local mark = WIN - 1 - second
	local function add(old: number): number
		return if old > 0 and old % WIN == mark then old else (old // WIN + 1) * WIN + mark
	end
	local function stamp(old: number): number
		return if old > 0 then old else at
	end

	-- Aquí cuenta desde ya. Si no se pudiera guardar, contaría hasta que se cierre este servidor.
	known.Ranking[id] = add(last)
	known.Primeros[id] = stamp(known.Primeros[id] or 0)
	if hunter then
		known.Jefes[id] = stamp(known.Jefes[id] or 0)
	end
	crown(player)
	-- Todo a la vez: si Roblox falla, de uno en uno se iría el final entero en insistir.
	local saved: { [string]: number? } = {}
	local left = 0
	local function save(name: string, edit: (number) -> number)
		left += 1
		task.spawn(function()
			saved[name] = change(name, id, edit)
			left -= 1
		end)
	end
	save("Ranking", add)
	save("Primeros", stamp)
	if hunter then
		save("Jefes", stamp)
	end
	while left > 0 do
		task.wait()
	end
	if saved.Primeros == at then
		refresh() -- es su primera vez: puede que alguien haya entrado en el Salón hace un momento, en otro servidor
	end
	publish()
	if not player.Parent then
		return
	end

	local count, top = wins(id), best()
	local place = table.find(top, id)
	local text = `Win #{count}!`
	if place then
		text ..= ` You're #{place} among the best: the red crown is yours`
	elseif #top > 0 then
		local more = wins(top[#top]) + 1 - count -- los empates los gana quien llegó antes
		text ..= if more == 1
			then " One more win and you get the red crown"
			else ` {more} more wins and you get the red crown`
	end
	State.notice(player, text, "Good")
	local order = table.find((founders()), id)
	if saved.Primeros == at and order then
		State.notice(player, `You're number {order} to ever beat the game: welcome to the Hall of Fame`, "Good")
	end
	if not saved.Ranking or not saved.Primeros then
		State.notice(player, "Roblox isn't responding: this win couldn't be saved", "Error")
	end
end

-- Una victoria más. `at` = a qué hora, en milisegundos. `hunter` = ayudó a vencer a todos los jefes en este viaje.
function Champions.win(player: Player, at: number, hunter: boolean)
	writing += 1
	local ok, problem = pcall(record, player, at, hunter)
	writing -= 1
	if not ok then
		warn(`[Campeones] {problem}`)
	end
end

-- Para probar (Services/Dev): llena o vacía lo que sabe este servidor, sin tocar los almacenes.
function Champions.rehearse(rows: { Row })
	listed = true
	known.Ranking, known.Primeros = {}, {}
	for _, player in Players:GetPlayers() do
		known.Ranking[player.UserId] = 0
	end
	for index, row in rows do
		names[row.Id] = row.Name
		known.Ranking[row.Id] = (row.Wins or 0) * WIN + WIN - index
		known.Primeros[row.Id] = (row.At or 0) * 1000
	end
	publish()
end

-- Arranque ------------------------------------------------------------------------------------------

-- En el juego publicado siempre hay almacén. En Studio, solo si se abre el juego publicado y se le da permiso
-- (Experience Settings > Security > Enable Studio Access to API Services): se prueba con una lectura.
local function open()
	pcall(function()
		local opened: { [string]: OrderedDataStore } = {}
		for name in known do
			opened[name] =
				DataStoreService:GetOrderedDataStore(name .. if RunService:IsStudio() then "_Pruebas" else "")
		end
		if RunService:IsStudio() then
			opened.Ranking:GetAsync("Prueba")
		end
		stores = opened
	end)
	ready = true
end

-- Lee lo suyo al llegar. Lo insiste hasta que pueda o se vaya.
local function arrive(player: Player)
	while not ready do
		task.wait()
	end
	local id = player.UserId
	for _, name in { "Ranking", "Jefes" } do
		local from, try, value = stores[name], 0, 0
		while from do
			local ok, saved = pcall(function()
				return from:GetAsync(KEY .. id)
			end)
			if ok then
				value = tonumber(saved) or 0
				break
			end
			warn(`[Campeones] no se pudo leer lo de {player.Name}: {saved}`)
			try += 1
			task.wait(math.min(2 ^ try, 30))
			if not player.Parent then
				return
			end
		end
		known[name][id] = math.max(known[name][id] or 0, value)
	end
	publish()
end

function Champions.start()
	task.spawn(function()
		open()
		while true do
			local ok = refresh()
			publish()
			local pace = if Travel.Role == "Voyage" then HallConfig.Refresh.Voyage else HallConfig.Refresh.Lobby
			task.wait(if ok then pace else 30)
		end
	end)
	Players.PlayerAdded:Connect(arrive)
	for _, player in Players:GetPlayers() do
		task.spawn(arrive, player)
	end
	-- El servidor no se cierra con victorias a medio guardar.
	game:BindToClose(function()
		local limit = os.clock() + 25
		while writing > 0 and os.clock() < limit do
			task.wait(0.1)
		end
	end)
end

return Champions
