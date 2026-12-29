--!strict
-- Vidas y resurrecciones (ReviveConfig). Aquí se cuentan, se cobran y se regalan. Dónde se pone de pie cada quien lo sabe Voyage,
-- que lo dice al arrancar (Hooks).
--
-- Atributos del jugador, para las pantallas:
--   Lives       las que le quedan
--   Out         se quedó sin vidas: está fuera, mirando
--   RespawnAt   le quedaba alguna: a qué hora vuelve (lo pone Voyage)
-- Y en State:
--   LastCall         han caído todos: a qué hora se acaba el viaje si no vuelve nadie
--   LastCallPaused   la cuenta espera a que alguien termine de pagar
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local ReviveConfig = require(ReplicatedStorage.Shared.Config.ReviveConfig)
local Boat = require(script.Parent.Boat)
local Monsters = require(script.Parent.Monsters)
local Profiles = require(script.Parent.Profiles)
local State = require(script.Parent.State)
local Travel = require(script.Parent.Travel)

export type Hooks = {
	Members: () -> { Player },
	Active: () -> boolean, -- se está navegando, y no acabando el viaje
	Rise: (Player, CFrame?) -> (), -- lo pone de pie: donde cayó, si se sabe y se puede, o en el barco
	Sink: () -> (), -- han caído todos y no ha vuelto nadie
}

local Lives = {}

local IS_STUDIO = RunService:IsStudio()
local BODY = 3 -- segundos que se queda a la vista quien cae sin vidas
local STEP = 0.25
-- Segundos de más, ya a cero, antes de acabar el viaje. La tarjeta deja de vender al llegar a cero, y lo que alguien pulsó en el
-- último instante tarda en llegar: que nadie pague y lo pierda todo igual.
local GRACE = 2

local hooks: Hooks = nil :: any
-- Por UserId: a quien se le corta la conexión y vuelve no se le regala ninguna.
local left: { [number]: number } = {}
local fell: { [Player]: CFrame } = {} -- dónde cayó, si fue en tierra firme
local wants: { [Player]: { number } } = {} -- para quiénes (UserId) es lo que está comprando, en orden
local watched: { [Player]: number } = {} -- a quién (UserId) mira quien está fuera
local paying: { [Player]: number } = {} -- hasta cuándo se espera a que cierre la ventana de compra
local granted: { [string]: boolean } = {} -- compras ya entregadas: Roblox puede repetir el aviso

local function each(size: number): number
	return if size >= ReviveConfig.BigCrew then ReviveConfig.BigCrewLives else ReviveConfig.Lives
end

local function set(player: Player, amount: number)
	left[player.UserId] = amount
	player:SetAttribute("Lives", amount)
end

function Lives.left(player: Player): number
	return left[player.UserId] or 0
end

-- Un viaje nuevo.
function Lives.reset()
	left = {}
end

-- Sube a bordo. `size` = cuántos son. Devuelve las que tiene: con 0 es que se desconectó estando fuera.
function Lives.join(player: Player, size: number): number
	set(player, left[player.UserId] or each(size))
	return Lives.left(player)
end

-- Zarpan: desde aquí, cada caída cuesta una vida. `planned` = para cuántos se repartieron: si al final son menos, quizá les toquen más.
function Lives.deal(planned: number)
	local crew = hooks.Members()
	for _, player in crew do
		set(player, Lives.left(player) + each(#crew) - each(planned))
		local lives = Lives.left(player)
		local text = if lives == 1 then "1 life" else `{lives} lives`
		State.notice(player, `{text} for the whole voyage. Make every fight count!`, "Info")
	end
end

local function forget(player: Player)
	fell[player], wants[player], paying[player], watched[player] = nil, nil, nil, nil
end

-- Sigue en el viaje. Quien ha pulsado "Leave" tarda un poco en irse, pero ya no cuenta.
local function aboard(player: Player): boolean
	return table.find(hooks.Members(), player) ~= nil
end

-- Deja el viaje.
function Lives.leave(player: Player)
	forget(player)
	player.ReplicationFocus = nil
	player:SetAttribute("Out", nil)
	player:SetAttribute("Lives", nil)
end

-- Una menos. Devuelve cuántas le quedan.
function Lives.lose(player: Player): number
	set(player, math.max(Lives.left(player) - 1, 0))
	return Lives.left(player)
end

-- A quien está fuera se le carga el mapa de alrededor de la persona a la que mira o, si no mira a nadie, el del barco.
local function follow(player: Player)
	local id = watched[player]
	local target = if id then Players:GetPlayerByUserId(id) else nil
	local focus = (if target then Profiles.root(target) else nil) or Boat.Root
	if player.ReplicationFocus ~= focus then
		player.ReplicationFocus = focus
	end
end

-- Se quedó sin vidas. `where` = dónde ponerlo de pie si vuelve (nil = en el barco).
function Lives.fall(player: Player, where: CFrame?)
	fell[player], watched[player] = where, nil
	player:SetAttribute("Out", true)
	local body = player.Character
	if not body then
		follow(player)
		return
	end
	task.delay(BODY, function()
		if player:GetAttribute("Out") and player.Character == body then
			follow(player)
			local root = Profiles.root(player)
			if root then
				Net.event("FxEvent"):FireAllClients("Gone", root.Position)
			end
			player.Character = nil
			body:Destroy()
		end
	end)
end

local function rise(player: Player, where: CFrame?)
	fell[player] = nil
	player.ReplicationFocus = nil
	player:SetAttribute("Out", nil)
	task.spawn(hooks.Rise, player, where)
end

-- Han ganado: se levanta quien estuviera fuera, sin pagar.
function Lives.raise()
	for _, player in hooks.Members() do
		set(player, math.max(Lives.left(player), 1)) -- también a quien acaba de caer y aún no consta como fuera
		if player:GetAttribute("Out") then
			rise(player, nil)
		end
	end
end

-- Vuelve donde cayó, con una vida. Devuelve false si no estaba fuera.
local function revive(player: Player, by: Player?): boolean
	if not player:GetAttribute("Out") or not hooks.Active() then
		return false
	end
	set(player, math.max(Lives.left(player), 1))
	Monsters.hold(ReviveConfig.Patience)
	rise(player, fell[player])
	local text = if by and by ~= player
		then `{by.DisplayName} brought {player.DisplayName} back!`
		else `{player.DisplayName} is back!`
	State.noticeAll(hooks.Members(), text, "Good")
	return true
end

-- Cobrar ---------------------------------------------------------------------------------------------

-- ¿Hay alguna forma de volver?
local function hopeful(crew: { Player }): boolean
	if ReviveConfig.Product > 0 or IS_STUDIO then
		return true
	end
	for _, player in crew do
		if Profiles.isCreator(player) then
			return true
		end
	end
	return false
end

-- Está en el viaje y se le puede poner de pie. Quien acaba de llegar al mar con una compra pendiente todavía no lo está: se espera
-- un poco.
local function ready(player: Player): boolean
	local waited = 0
	while player.Parent and Travel.Role ~= "Lobby" and waited < 40 do
		if aboard(player) and hooks.Active() then
			return true
		end
		waited += task.wait(0.5)
	end
	return false
end

-- Para quién es lo que se acaba de pagar: la primera persona de la lista que siga fuera; si ninguna lo está, la primera que siga a
-- bordo; y si no, quien ha pagado.
local function recipient(buyer: Player): Player
	local list = wants[buyer] or {}
	for _, outOnly in { true, false } do
		for index, id in list do
			local mate = Players:GetPlayerByUserId(id)
			if mate and aboard(mate) and (mate:GetAttribute("Out") or not outOnly) then
				table.remove(list, index)
				return mate
			end
		end
	end
	return buyer
end

-- Roblox avisa de una compra pagada. Lo que no se pueda entregar se deja pendiente: Roblox no lo pierde ni lo devuelve, y vuelve a
-- avisar la próxima vez que esa persona entre en un servidor.
local function deliver(info: any): any
	local decision, id = (Enum :: any).ReceiptDecision, info.PurchaseId
	local buyer = Players:GetPlayerByUserId(info.PlayerId)
	local here = buyer ~= nil and not granted[id] and ready(buyer)
	if granted[id] then
		return decision.Processed -- repetida, quizá mientras se esperaba
	elseif not buyer or not here then
		return decision.NotProcessedYet
	end
	granted[id] = true
	paying[buyer] = nil
	local mate = recipient(buyer)
	if revive(mate, buyer) or revive(buyer, buyer) then
		return decision.Processed
	end
	-- Ya no hacía falta (alguien lo trajo antes, o el viaje acabó mientras pagaba y esto es el siguiente): una vida más.
	set(mate, Lives.left(mate) + 1)
	State.notice(mate, "Extra life! It's yours until you lose it", "Good")
	return decision.Processed
end

-- Todos fuera ------------------------------------------------------------------------------------------

local function someonePaying(): boolean
	for player, limit in paying do
		if os.clock() > limit or not player.Parent then
			paying[player] = nil
		else
			return true
		end
	end
	return false
end

local function allOut(crew: { Player }): boolean
	for _, player in crew do
		if not player:GetAttribute("Out") then
			return false
		end
	end
	return #crew > 0
end

local function watchCrew()
	local ends: number? = nil
	local held = 0
	while true do
		local passed = task.wait(STEP)
		local crew = if hooks.Active() then hooks.Members() else {}
		for _, player in crew do
			if player:GetAttribute("Out") and (watched[player] or not player.Character) then
				follow(player) -- a quien mira le pueden haber dado un cuerpo nuevo
			end
		end
		if not allOut(crew) then
			if ends then
				ends = nil
				State.set("LastCall", nil)
				State.set("LastCallPaused", nil)
			end
			continue
		end
		local now = Workspace:GetServerTimeNow()
		if not ends then
			held = 0
		end
		local limit = ends or now + (if hopeful(crew) then ReviveConfig.LastCall else BODY)
		local waiting = held < ReviveConfig.Paying and someonePaying()
		if waiting then
			held += passed
			limit += passed
		end
		ends = limit
		Monsters.hold(ReviveConfig.Patience) -- el jefe se queda como está: puede que alguien vuelva
		State.set("LastCall", limit)
		State.set("LastCallPaused", if waiting then true else nil)
		if now >= limit + GRACE then
			ends = nil
			State.set("LastCall", nil)
			hooks.Sink()
		end
	end
end

-- Lo que piden las pantallas (Ui/ReviveUi) ---------------------------------------------------------------

local actions: { [string]: (Player, any) -> () } = {}

-- Va a abrir la ventana de compra. `userId` = a quién quiere traer de vuelta.
function actions.Buying(player, userId)
	local list = wants[player] or {}
	if type(userId) == "number" and #list < 8 then
		table.insert(list, userId)
		wants[player] = list
		paying[player] = os.clock() + ReviveConfig.Paying
	end
end

-- La ha cerrado. Si ha pagado, el aviso de Roblox puede tardar un poco más.
function actions.Closed(player, bought)
	if bought == true then
		paying[player] = os.clock() + ReviveConfig.Receipt
	else
		paying[player] = nil
		table.remove(wants[player] or {}) -- se lo ha pensado mejor
	end
end

-- Gratis: quien creó el juego, a quien quiera. En Studio, mientras no haya producto, cualquiera.
function actions.Free(player, userId)
	local target = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local trial = IS_STUDIO and ReviveConfig.Product == 0
	if target and aboard(target) and (Profiles.isCreator(player) or trial) then
		revive(target, player)
	end
end

function actions.Watch(player, userId)
	if player:GetAttribute("Out") then
		watched[player] = if type(userId) == "number" then userId else nil
		follow(player)
	end
end

function Lives.start(given: Hooks)
	hooks = given
	Net.event("ReviveAction").OnServerEvent:Connect(function(player: Player, name: any, value: any)
		local action = if type(name) == "string" then actions[name] else nil
		if action and player:GetAttribute("InVoyage") then
			action(player, value)
		end
	end)
	if ReviveConfig.Product > 0 then
		local receipts = MarketplaceService :: any
		receipts:BindReceiptHandler((Enum :: any).ReceiptType.DeveloperProduct, deliver, { ReviveConfig.Product })
	end
	Players.PlayerRemoving:Connect(forget)
	task.spawn(watchCrew)
end

return Lives
