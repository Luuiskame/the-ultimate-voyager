--!strict
-- La taquilla de cada quien: qué auras y skins tiene, cuáles lleva puestas, qué enseña sobre la cabeza, y las recompensas por
-- volver otro día y por tiempo de juego (RewardConfig). Lo que se ve desde fuera lo cuenta shared/Locker.
--
-- Se guarda en el almacén "Taquilla", cada persona en su clave "User_<UserId>" (en Studio, en "Taquilla_Pruebas"):
--   Claims, Day         cuántas recompensas diarias ha cobrado, y qué día cobró la última
--   Seconds, Hours      cuánto ha jugado, y cuántas recompensas de tiempo ha cobrado
--   Owned               las auras y skins que ha ganado. Las de pago no: de esas responde su pase (Services/LobbyShop)
--   Aura, Skins, Show   lo que lleva puesto y lo que enseña
--
-- Al zarpar se cambia de servidor, y el nuevo puede leer antes de que el viejo acabe de escribir. Por eso el tiempo se suma a lo
-- que hubiera, lo ganado nunca se borra y cada recompensa se cobra en la misma escritura que comprueba que toca.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CosmeticConfig = require(ReplicatedStorage.Shared.Config.CosmeticConfig)
local Locker = require(ReplicatedStorage.Shared.Locker)
local Net = require(ReplicatedStorage.Shared.Net)
local RewardConfig = require(ReplicatedStorage.Shared.Config.RewardConfig)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)
local Gifts = require(script.Parent.Gifts)
local State = require(script.Parent.State)
local Travel = require(script.Parent.Travel)

type Data = {
	Claims: number,
	Day: number,
	Seconds: number,
	Hours: number,
	Owned: { [string]: boolean },
	Aura: string?,
	Skins: { [string]: string }, -- por arma
	Show: string?,
}
type Mine = {
	Data: Data,
	Pending: number, -- segundos jugados que faltan por guardar
	Changed: number?, -- cuándo se cambió algo de lo puesto, si falta por guardar
	Busy: boolean, -- se está escribiendo
	Told: number, -- hasta qué recompensa de tiempo se le ha avisado
}

local Lockers = {}

local KEY = "User_"
local TRIES = 4
local TICK = 5 -- cada cuántos segundos se apunta el tiempo jugado
local EVERY = 240 -- y cada cuántos se guarda

local store: DataStore? = nil -- nil = no se puede guardar (ver open): dura hasta que se vaya
local ready = false
local writing = 0
local lockers: { [Player]: Mine } = {} -- solo cuando ya se ha leído lo suyo
local bought: { [Player]: { [string]: boolean } } = {} -- lo que tiene pagado
local claiming: { [Player]: boolean } = {}

local function folderOf(player: Player): Instance
	local folder = Locker.folder(player)
	if folder then
		return folder
	end
	local new = Instance.new("Configuration")
	new.Name = Locker.NAME
	new.Parent = player
	return new
end

-- Lo que tiene y lo que lleva, a la vista de todos. Lo que ya no es suyo no se le ve puesto, pero sigue apuntado: si vuelve a
-- tener el pase, vuelve a llevarlo.
local function publish(player: Player)
	local mine = lockers[player]
	local folder = folderOf(player)
	local owned = if mine then mine.Data.Owned else {}
	for _, item in CosmeticConfig.List do
		local has = owned[item.Id] or (bought[player] or {})[item.Id]
		folder:SetAttribute("Has_" .. item.Id, if has then true else nil)
	end
	if not mine then
		return
	end
	local data = mine.Data
	folder:SetAttribute("Claims", data.Claims)
	folder:SetAttribute("Day", data.Day)
	folder:SetAttribute("Hours", data.Hours)
	folder:SetAttribute("Seconds", math.floor(data.Seconds))
	folder:SetAttribute("Ready", true)
	local aura = data.Aura
	player:SetAttribute("Aura", if aura and Locker.owns(player, aura) then aura else nil)
	for _, weapon in WeaponConfig.Order do
		local skin = data.Skins[weapon]
		player:SetAttribute("Skin_" .. weapon, if skin and Locker.owns(player, skin) then skin else nil)
	end
	player:SetAttribute("Show", data.Show)
end

-- Guardar -------------------------------------------------------------------------------------------

local function read(saved: any): Data
	local from: any = if type(saved) == "table" then saved else {}
	local function number(name: string): number
		return if type(from[name]) == "number" then from[name] else 0
	end
	local function list(name: string): any
		return if type(from[name]) == "table" then table.clone(from[name]) else {}
	end
	return {
		Claims = number("Claims"),
		Day = number("Day"),
		Seconds = number("Seconds"),
		Hours = number("Hours"),
		Owned = list("Owned"),
		Aura = from.Aura,
		Skins = list("Skins"),
		Show = from.Show,
	}
end

-- Guarda lo de alguien y, de paso, le hace `edit` a lo que haya en el almacén. `edit` se repite en cada intento: tiene que dar lo
-- mismo aunque el anterior sí llegara a escribir.
local function write(player: Player, mine: Mine, edit: ((Data) -> ())?): boolean
	while mine.Busy do
		task.wait()
	end
	local from = store
	if not from then
		if edit then
			edit(mine.Data)
		end
		mine.Pending, mine.Changed = 0, nil
		return true
	end
	mine.Busy = true
	writing += 1
	local seconds, worn = mine.Pending, mine.Changed
	local after: Data? = nil
	for try = 1, TRIES do
		local ok, problem = pcall(function()
			from:UpdateAsync(KEY .. player.UserId, function(saved: any)
				local data = read(saved)
				data.Seconds += seconds
				if worn then
					data.Aura, data.Skins, data.Show = mine.Data.Aura, mine.Data.Skins, mine.Data.Show
				end
				if edit then
					edit(data)
				end
				after = data
				return data, { player.UserId }
			end)
		end)
		if ok then
			break
		end
		after = nil
		warn(`[Taquilla] intento {try} de guardar: {problem}`)
		if try < TRIES then
			task.wait(2 ^ (try - 1))
		end
	end
	local data = after
	if data then
		-- Mientras se escribía ha podido pasar más tiempo, o haberse cambiado de ropa: eso sigue pendiente.
		mine.Pending -= seconds
		data.Seconds += mine.Pending
		if mine.Changed == worn then
			mine.Changed = nil
		else
			data.Aura, data.Skins, data.Show = mine.Data.Aura, mine.Data.Skins, mine.Data.Show
		end
		mine.Data = data
	end
	mine.Busy = false
	writing -= 1
	return data ~= nil
end

local function save(player: Player)
	local mine = lockers[player]
	if mine and not mine.Busy and (mine.Pending >= 1 or mine.Changed) then
		write(player, mine)
	end
end

-- Hasta qué recompensa de tiempo llega.
local function reached(seconds: number): number
	local count = 0
	for index, milestone in RewardConfig.Hours do
		if seconds >= milestone.Minutes * 60 then
			count = index
		end
	end
	return count
end

-- Lee lo suyo al llegar. Lo insiste hasta que pueda o se vaya.
local function load(player: Player)
	while not ready do
		task.wait()
	end
	local from, saved = store, nil :: any
	if from then
		local options = Instance.new("DataStoreGetOptions")
		options.UseCache = false -- pudo escribirlo otro servidor hace un instante
		local try = 0
		while true do
			local ok, result = pcall(function()
				return from:GetAsync(KEY .. player.UserId, options)
			end)
			if ok then
				saved = result
				break
			end
			warn(`[Taquilla] no se pudo leer lo de {player.Name}: {result}`)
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
	local data = read(saved)
	lockers[player] = { Data = data, Pending = 0, Changed = nil, Busy = false, Told = reached(data.Seconds) }
	publish(player)
end

-- Ponerse cosas -------------------------------------------------------------------------------------

local function wear(player: Player, mine: Mine, id: string, on: boolean)
	local item = CosmeticConfig.Items[id]
	if not item or (on and not Locker.owns(player, id)) then
		return
	end
	local data = mine.Data
	if item.Weapon then
		data.Skins[item.Weapon] = if on then id else nil :: any
	else
		data.Aura = if on then id else nil
	end
	mine.Changed = os.clock()
	publish(player)
end

-- Se estrena sola lo que se acaba de conseguir.
function Lockers.wear(player: Player, id: string)
	local mine = lockers[player]
	if mine then
		wear(player, mine, id, true)
	end
end

-- Services/LobbyShop dice si tiene el pase de algo.
function Lockers.setBought(player: Player, id: string, has: boolean)
	if not player.Parent then
		return
	end
	local list = bought[player] or {}
	bought[player] = list
	list[id] = if has then true else nil :: any
	publish(player)
end

-- Cobrar --------------------------------------------------------------------------------------------

-- Lo que toca ahora: el aura o la skin, si no la tenía ya, o un arma prestada.
local function pick(prize: RewardConfig.Prize, data: Data): (string?, string)
	local cosmetic = prize.Cosmetic
	return if cosmetic and not data.Owned[cosmetic] then cosmetic else nil, prize.Loan
end

-- `take` mira en lo guardado si toca, lo apunta como cobrado y devuelve la recompensa (o nil). `from` = por qué se la dan.
local function claim(player: Player, mine: Mine, from: string, take: (Data) -> RewardConfig.Prize?)
	local won, cosmetic: string?, loan: string = false, nil, ""
	local saved = write(player, mine, function(data)
		local prize = take(data)
		if not prize then
			return -- ya cobrada: o en otro servidor, o en un intento que sí llegó a escribir (y entonces ya se sabe cuál era)
		end
		won = true
		cosmetic, loan = pick(prize, data)
		if cosmetic then
			data.Owned[cosmetic] = true
		end
	end)
	publish(player)
	if not saved then
		State.notice(player, "Roblox isn't responding: try to claim it again in a moment", "Error")
		return
	elseif not won or not player.Parent then
		return
	end
	if cosmetic then
		local item = CosmeticConfig.Items[cosmetic]
		local busy = if item.Weapon then mine.Data.Skins[item.Weapon] else mine.Data.Aura
		if not busy then
			wear(player, mine, cosmetic, true)
		end
		Net.event("Reward"):FireClient(player, "Cosmetic", cosmetic, from)
		return
	end
	local lent = Gifts.lend(player, loan)
	if lent then
		Net.event("Reward"):FireClient(player, "Loan", lent, from)
	else
		State.notice(player, "You already own every weapon we could lend you. See you tomorrow!", "Good")
	end
end

local actions: { [string]: (Player, Mine, any, any) -> () } = {}

function actions.Daily(player, mine)
	local today = RewardConfig.day(os.time())
	claim(player, mine, "Day", function(data)
		if data.Day >= today then
			return nil
		end
		local prize = RewardConfig.Daily[RewardConfig.spot(data.Claims)]
		data.Day, data.Claims = today, data.Claims + 1
		return prize
	end)
end

function actions.Hours(player, mine)
	local next = mine.Data.Hours + 1
	claim(player, mine, "Time", function(data)
		local milestone = RewardConfig.Hours[next]
		if data.Hours ~= next - 1 or not milestone or data.Seconds < milestone.Minutes * 60 then
			return nil
		end
		data.Hours = next
		return milestone.Prize
	end)
end

function actions.Wear(player, mine, id, on)
	if type(id) == "string" then
		wear(player, mine, id, on == true)
	end
end

function actions.Show(player, mine, show)
	if table.find(Locker.SHOWS, show) then
		mine.Data.Show = show
		mine.Changed = os.clock()
		publish(player)
	end
end

local function onAction(player: Player, name: any, value: any, extra: any)
	local action = if type(name) == "string" then actions[name] else nil
	local mine = lockers[player]
	if not action then
		return
	elseif not mine then
		State.notice(player, "Roblox isn't responding: your locker isn't open yet", "Error")
		return
	elseif name == "Daily" or name == "Hours" then
		if claiming[player] then
			return
		end
		claiming[player] = true
		local ok, problem = pcall(action, player, mine, value, extra)
		claiming[player] = nil
		if not ok then
			warn(`[Taquilla] {problem}`)
		end
		return
	end
	action(player, mine, value, extra)
end

-- Arranque ------------------------------------------------------------------------------------------

-- Para probar (Services/Dev): otro día, una hora más de juego o todo el armario.
function Lockers.rehearse(player: Player, what: string)
	local mine = lockers[player]
	if not mine then
		return
	elseif what == "Day" then
		write(player, mine, function(data)
			data.Day = 0
		end)
	elseif what == "Hour" then
		mine.Pending += 3600
		mine.Data.Seconds += 3600
	else
		local all = false
		for _, item in CosmeticConfig.List do
			all = all or not Locker.has(player, item.Id)
		end
		for _, item in CosmeticConfig.List do
			Lockers.setBought(player, item.Id, all)
		end
	end
	publish(player)
end

local function step()
	for player, mine in lockers do
		-- Mientras ve un anuncio o carga no está jugando
		if Travel.isReady(player) then
			mine.Pending += TICK
			mine.Data.Seconds += TICK
			folderOf(player):SetAttribute("Seconds", math.floor(mine.Data.Seconds))
		end
		local count = reached(mine.Data.Seconds)
		if count > mine.Told then
			mine.Told = count
			local time = RewardConfig.clock(RewardConfig.Hours[count].Minutes)
			local where = if player:GetAttribute("InVoyage") == true
				then "There's a reward waiting for you in the lobby"
				else "Your reward is in Rewards"
			State.notice(player, `{time} at sea! {where}`, "Good")
		end
		if mine.Pending >= EVERY or (mine.Changed and os.clock() - mine.Changed > 3) then
			task.spawn(save, player)
		end
	end
end

-- En el juego publicado siempre hay almacén. En Studio, solo si se abre el juego publicado y se le da permiso (Experience
-- Settings > Security > Enable Studio Access to API Services): se prueba con una lectura.
local function open()
	pcall(function()
		local opened = DataStoreService:GetDataStore(if RunService:IsStudio() then "Taquilla_Pruebas" else "Taquilla")
		if RunService:IsStudio() then
			opened:GetAsync("Prueba")
		end
		store = opened
	end)
	ready = true
end

local function watch(player: Player)
	folderOf(player)
	player:GetAttributeChangedSignal("Traveling"):Connect(function()
		save(player) -- se va al mar: que el otro servidor lo encuentre ya escrito
	end)
	player:GetAttributeChangedSignal("Owner"):Connect(function()
		publish(player)
	end)
	load(player)
end

function Lockers.start()
	task.spawn(open)
	Net.event("LockerAction").OnServerEvent:Connect(onAction)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		task.spawn(watch, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local mine = lockers[player]
		lockers[player], bought[player], claiming[player] = nil, nil, nil
		if mine and (mine.Pending >= 1 or mine.Changed) then
			write(player, mine)
		end
	end)
	-- El servidor no se cierra con algo a medio guardar.
	game:BindToClose(function()
		for player in lockers do
			task.spawn(save, player)
		end
		local limit = os.clock() + 25
		while writing > 0 and os.clock() < limit do
			task.wait(0.1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			step()
		end
	end)
end

return Lockers
