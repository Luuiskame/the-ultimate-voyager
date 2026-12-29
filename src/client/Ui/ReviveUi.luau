--!strict
-- Vidas y resurrecciones (las cuentas las lleva server/Services/Lives). La misma tarjeta sirve para dos cosas:
--   * te has quedado sin vidas: abajo, con el botón de volver, a quién estás mirando y dejar el viaje;
--   * alguien de la tripulación está fuera: en el centro, para traerlo de vuelta. Se abre con V, R3 o el botón que sale debajo de
--     la lista de la tripulación.
-- Quien creó el juego no paga. En Studio, mientras no haya producto (ReviveConfig.Product), tampoco nadie; si lo hay, con el modo
-- dueño apagado se ve lo que verá todo el mundo.
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Net = require(ReplicatedStorage.Shared.Net)
local ReviveConfig = require(ReplicatedStorage.Shared.Config.ReviveConfig)
local SimWorld = require(ReplicatedStorage.Shared.Simulation.SimWorld)
local Audio = require(script.Parent.Parent.Controllers.Audio)
local CameraController = require(script.Parent.Parent.Controllers.CameraController)
local Fingers = require(script.Parent.Parent.Controllers.Fingers)
local Input = require(script.Parent.Parent.Controllers.Input)
local Mates = require(script.Parent.Parent.View.Mates)
local DialogueUi = require(script.Parent.DialogueUi)
local Hud = require(script.Parent.Hud)
local Kit = require(script.Parent.Kit)

local player = Players.LocalPlayer
local C = Kit.Colors
local make, label = Kit.make, Kit.label

local IS_STUDIO = RunService:IsStudio()
local ROBUX = utf8.char(0xE002) -- el símbolo de Robux, incluido en las fuentes de Roblox
local WIDTH, PAD = 640, 16
local HEADER, MINE, MATES = 78, 70, 92 -- alto de cada parte de la tarjeta
local CHIPS = 5 -- los demás, si son seis
local LINGER = 2.4 -- segundos que se sigue viendo dónde has caído antes de pasar a mirar a otra persona
local CALM = 0.9 -- la tarjeta sale donde estaban los botones de pelear: los toques de este rato aún eran para ellos
local SURE = 3 -- segundos para confirmar que se deja el viaje

local ReviveUi = {}

type Chip = { Button: TextButton, Photo: ImageLabel, Name: TextLabel, Price: TextLabel, Who: Player? }

local screen: ScreenGui
local panel: Frame
local titleText: TextLabel
local subtitleText: TextLabel
local leaveButton: TextButton
local closeButton: TextButton
local mine: Frame
local backButton: TextButton
local watching: Frame
local nextButton: TextButton
local watchName: TextLabel
local homeButton: TextButton
local mates: Frame
local chips: { Chip } = {}
local callButton: TextButton

local price = ReviveConfig.Robux
local asking: Player? = nil -- para quién está abierta la ventana de compra de Roblox
local paid: { [Player]: number } = {} -- ya está pagado, y hasta cuándo se espera a que Roblox avise al servidor
local opened = false -- la tarjeta, sin estar fuera
local fellAt = 0
local sureUntil = 0 -- hasta cuándo vale el segundo toque de "Leave"
local focused: GuiObject? = nil

local function send(action: string, value: any)
	Net.event("ReviveAction"):FireServer(action, value)
end

local function isOut(other: Player): boolean
	return other:GetAttribute("InVoyage") == true and other:GetAttribute("Out") == true
end

local function standing(other: Player): boolean
	return other:GetAttribute("InVoyage") == true and not isOut(other) and other:GetAttribute("RespawnAt") == nil
end

-- Cómo se vuelve aquí: gratis, pagando o (nil) de ninguna forma.
local function way(): string?
	local trying = IS_STUDIO and ReviveConfig.Product > 0 and player:GetAttribute("Owner") ~= true
	if player:GetAttribute("Admin") == true and not trying then
		return "Free"
	elseif ReviveConfig.Product > 0 then
		return "Paid"
	end
	return if IS_STUDIO then "Free" else nil
end

local function tag(): string
	return if way() == "Free" then "FREE" else `{ROBUX} {price}`
end

local function calm(): boolean
	return os.clock() - fellAt > CALM
end

-- Pagado y de camino.
local function coming(other: Player): boolean
	return (paid[other] or 0) > os.clock()
end

-- Trae de vuelta a alguien, o vuelve uno mismo.
local function bring(target: Player)
	if not calm() or coming(target) then
		return
	end
	Audio.play("Click")
	if way() == "Free" then
		send("Free", target.UserId)
	elseif way() == "Paid" and not asking then
		asking = target
		Input.setMenu("Comprar", true) -- con el mouse suelto para poder pagar
		send("Buying", target.UserId)
		MarketplaceService:PromptProductPurchase(player, ReviveConfig.Product)
	end
end

-- Dejar el viaje, con un segundo toque para confirmar.
local function leave()
	if not calm() then
		return
	end
	Audio.play("Click")
	if os.clock() < sureUntil then
		Net.event("VoyageAction"):FireServer("Leave")
	else
		sureUntil = os.clock() + SURE
	end
end

local function closed(userId: number, product: number, bought: boolean)
	if userId == player.UserId and product == ReviveConfig.Product then
		if asking and bought then
			paid[asking] = os.clock() + ReviveConfig.Receipt
		end
		asking = nil
		Input.setMenu("Comprar", false)
		send("Closed", bought)
	end
end

-- A quién se mira ----------------------------------------------------------------------------------------

local watched: Player? = nil
local looking = false
local post: Part -- adonde se mira si no queda nadie en pie: donde has caído o, si no se sabe, el barco

local function watch(other: Player?)
	if other ~= watched then
		watched = other
		send("Watch", if other then other.UserId else nil)
	end
end

local function cycle(step: number)
	local list: { Player } = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and standing(other) then
			table.insert(list, other)
		end
	end
	table.sort(list, function(a: Player, b: Player)
		return a.UserId < b.UserId
	end)
	local now = watched
	local at = if now then table.find(list, now) or 0 else 0
	watch(if #list == 0 then nil elseif at == 0 then list[1] else list[(at - 1 + step) % #list + 1])
end

local function stepCamera(out: boolean)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not out then
		if looking and humanoid then
			looking = false
			watched = nil
			CameraController.Watching = nil
			camera.CameraSubject = humanoid
		end
		return
	end
	local body = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if body then
		post.CFrame = CFrame.new(body.Position + Vector3.new(0, 3, 0))
		if os.clock() - fellAt < LINGER then
			return
		end
	elseif post.Position == Vector3.zero then
		local _, boat = SimWorld.getBoat()
		if boat then
			post.CFrame = boat.CFrame + Vector3.new(0, 16, 0)
		end
	end
	looking = true
	local other = watched
	if not other or not other.Parent or not standing(other) then
		cycle(1)
		other = watched
	end
	local theirs = other and other.Character
	local root = theirs and theirs:FindFirstChild("HumanoidRootPart") :: BasePart?
	if other and root then
		Mates.place(other, root, 0) -- sobre la cubierta, antes de que la cámara vaya a su sitio: por la red llega con retraso
	end
	local subject: Instance = theirs and root and theirs:FindFirstChildOfClass("Humanoid") or post
	CameraController.Watching = if subject == post then post else root
	if camera.CameraSubject ~= subject then
		camera.CameraSubject = subject :: any
	end
end

-- La tarjeta -----------------------------------------------------------------------------------------------

local function build()
	screen = Kit.screen("Revivir", 16)
	panel = Kit.panel({
		Size = UDim2.fromOffset(WIDTH, HEADER),
		BackgroundTransparency = 0.1,
		Visible = false,
		Parent = screen,
	})
	Kit.scaled(panel)
	Hud.Revive = panel
	titleText = label({
		Position = UDim2.fromOffset(PAD, 8),
		Size = UDim2.new(1, -PAD - 130, 0, 36),
		TextSize = 30,
		FontFace = Kit.NumberFont,
		Parent = panel,
	})
	subtitleText = label({
		Position = UDim2.fromOffset(PAD, 44),
		Size = UDim2.new(1, -PAD * 2, 0, 24),
		TextSize = 18,
		FontFace = Kit.BodyFont,
		TextColor3 = C.Muted,
		Parent = panel,
	})
	leaveButton = Kit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -PAD, 0, 12),
		Size = UDim2.fromOffset(112, 44),
		Text = "Leave",
		TextSize = 17,
		BackgroundColor3 = C.InkSoft,
		Parent = panel,
	}, leave)
	closeButton = Kit.close({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Parent = panel,
	}, function()
		ReviveUi.toggle()
	end)

	-- Volver, y a quién se mira mientras tanto
	mine = make("Frame", {
		Position = UDim2.fromOffset(PAD, HEADER),
		Size = UDim2.new(1, -PAD * 2, 0, 58),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	backButton = Kit.button({
		Size = UDim2.fromOffset(300, 58),
		TextSize = 23,
		Parent = mine,
	}, function()
		bring(player)
	end)
	watching = make("Frame", {
		Position = UDim2.new(1, -296, 0, 0),
		Size = UDim2.fromOffset(296, 58),
		BackgroundTransparency = 1,
		Parent = mine,
	})
	for index, arrow in { "◄", "►" } do
		nextButton = Kit.button({
			AnchorPoint = Vector2.new(index - 1, 0),
			Position = UDim2.fromScale(index - 1, 0),
			Size = UDim2.fromOffset(56, 58),
			Text = arrow,
			TextSize = 22,
			BackgroundColor3 = C.InkSoft,
			Parent = watching,
		}, function()
			Audio.play("Click")
			cycle(if index == 1 then -1 else 1)
		end)
	end
	label({
		Position = UDim2.fromOffset(62, 5),
		Size = UDim2.new(1, -124, 0, 20),
		Text = "Watching",
		TextSize = 14,
		TextColor3 = C.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = watching,
	})
	watchName = label({
		Position = UDim2.fromOffset(62, 24),
		Size = UDim2.new(1, -124, 0, 26),
		TextSize = 19,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = watching,
	})
	homeButton = Kit.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(280, 58),
		TextSize = 19,
		BackgroundColor3 = C.InkSoft,
		Parent = mine,
	}, leave)

	-- Los demás que están fuera
	mates = make("Frame", {
		Size = UDim2.new(1, -PAD * 2, 0, 84),
		BackgroundTransparency = 1,
		Parent = panel,
	})
	label({
		Size = UDim2.new(1, 0, 0, 20),
		Text = "Bring back",
		TextSize = 15,
		TextColor3 = C.Muted,
		Parent = mates,
	})
	local step = (WIDTH - PAD * 2 + 8) / CHIPS
	for index = 1, CHIPS do
		local chip: Chip
		local button = Kit.button({
			Position = UDim2.fromOffset((index - 1) * step, 24),
			Size = UDim2.fromOffset(step - 8, 56),
			Text = "",
			Parent = mates,
		}, function()
			if chip.Who then
				bring(chip.Who)
			end
		end)
		local photo: ImageLabel = make("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 6, 0.5, 0),
			Size = UDim2.fromOffset(36, 36),
			BackgroundColor3 = C.Ink,
			BackgroundTransparency = 0.5,
			Parent = button,
		}, { Kit.corner(18) })
		chip = {
			Button = button,
			Photo = photo,
			Name = label({
				Position = UDim2.fromOffset(47, 8),
				Size = UDim2.new(1, -51, 0, 18),
				TextSize = 14,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = button,
			}),
			Price = label({
				Position = UDim2.fromOffset(47, 27),
				Size = UDim2.new(1, -51, 0, 22),
				TextSize = 18,
				FontFace = Kit.NumberFont,
				Parent = button,
			}),
			Who = nil :: Player?,
		}
		chips[index] = chip
	end

	-- El botón que cuelga de la lista de la tripulación. Con teclado el mouse está en la mira: ahí solo recuerda la tecla.
	callButton = Kit.button({
		Name = "Traer",
		LayoutOrder = 100,
		Size = UDim2.fromOffset(176, 40),
		TextSize = 16,
		BackgroundColor3 = C.Orange,
		Selectable = false,
		Visible = false,
		Parent = Hud.Crew,
	}, function() end)
	Fingers.watch(callButton, {
		Tap = function()
			ReviveUi.toggle()
		end,
	})
end

function ReviveUi.toggle()
	if panel.Visible and opened then
		opened = false
	elseif callButton.Visible then
		opened = true
	end
	Audio.play("Click")
end

-- Título y texto de la tarjeta. `left` = segundos que quedan de viaje, si están fuera todos.
local function words(state: Instance, out: boolean, offer: boolean, left: number?, crew: boolean): (string, string)
	if not out then
		return "BRING A CREWMATE BACK", "They get up right where they fell, with one life"
	elseif state:GetAttribute("Wipe") ~= nil then
		return "SHIPWRECK!", "Back to the lobby..."
	elseif not left then
		return "YOU'RE OUT OF LIVES",
			if offer then "Come back any time, with one more life" else "You can watch your crew until the voyage ends"
	elseif state:GetAttribute("LastCallPaused") == true then
		return "HOLD ON!", "Somebody is coming back..."
	end
	return `YOUR VOYAGE ENDS IN {math.max(math.ceil(left), 0)}`,
		if crew
			then "Everyone is out of lives"
			elseif offer then "Come back now, with one more life"
			else "You're out of lives"
end

local function refresh(state: Instance, out: boolean)
	local sinking = state:GetAttribute("Wipe") ~= nil -- ya naufragan: en unos segundos están todos en el lobby
	local last = tonumber(state:GetAttribute("LastCall")) or 0
	local final = out and last > 0
	local left = last - Workspace:GetServerTimeNow()
	-- A cero se deja de vender: el servidor espera un poco más por si alguien pulsó justo antes (GRACE, en Lives)
	local offer = way() ~= nil and not sinking and (not final or left > 0)
	local list: { Player } = {}
	for other in paid do
		if not isOut(other) then
			paid[other] = nil -- ya ha vuelto, o se ha ido
		end
	end
	for _, other in Players:GetPlayers() do
		if other ~= player and isOut(other) then
			table.insert(list, other)
		end
	end
	local calling = offer and not out and #list > 0 and player:GetAttribute("InVoyage") == true
	callButton.Visible = calling
	callButton.LayoutOrder = if Input.isTouch() then -1 else 100 -- con el dedo, arriba: abajo caería donde va la palanca
	callButton.Size = UDim2.fromOffset(176, if Input.isTouch() then 58 else 34) -- a la medida de un dedo
	callButton.Text = if Input.isTouch()
		then "♥  Bring back"
		elseif Input.isGamepad() then "R3  ·  Bring back"
		else "V  ·  Bring back"
	opened = opened and calling
	local show = out or opened
	if show ~= panel.Visible then
		panel.Visible = show
		Input.setMenu("Revivir", show)
	end
	local wanted: GuiObject? = nil -- con mando, sobre qué botón se empieza
	if show and calm() and not sinking then
		wanted = if not out
			then chips[1].Button
			elseif offer then backButton
			elseif final then homeButton
			elseif watched then nextButton
			else leaveButton
	end
	if wanted ~= focused then
		focused = wanted
		Kit.focus(wanted)
	end
	if not show then
		return
	end

	titleText.Text, subtitleText.Text = words(state, out, offer, if final then left else nil, #list > 0)
	-- En la cuenta atrás, dejar el viaje es el botón grande, al lado del de volver
	local sure = os.clock() < sureUntil
	leaveButton.Visible, closeButton.Visible = out and not final and not sinking, not out
	leaveButton.Text = if sure then "Sure?" else "Leave"
	leaveButton.BackgroundColor3 = if sure then C.Red else C.InkSoft
	mine.Visible = out and not sinking
	backButton.Visible = offer
	backButton.Text = if coming(player) then "Coming back..." else `Come back now  {tag()}`
	watching.Visible = not final and watched ~= nil
	watchName.Text = if watched then watched.DisplayName else ""
	homeButton.Visible = final
	homeButton.Text = if sure then "Sure?" else "Back to the lobby"
	homeButton.BackgroundColor3 = if sure then C.Red else C.InkSoft

	local shown = if offer then math.min(#list, CHIPS) else 0
	mates.Visible = shown > 0
	for index, chip in chips do
		local other = if index <= shown then list[index] else nil
		chip.Button.Visible = other ~= nil
		chip.Price.Text = if other and coming(other) then "PAID" else tag()
		if other and other ~= chip.Who then
			chip.Name.Text = other.DisplayName
			Kit.photo(other.UserId, chip.Photo)
		end
		chip.Who = other
	end
	local tall = HEADER + (if mine.Visible then MINE else 0)
	mates.Position = UDim2.fromOffset(PAD, tall)
	panel.Size = UDim2.fromOffset(WIDTH, tall + (if shown > 0 then MATES else 0) + (if out then 4 else 6))
	panel.AnchorPoint = Vector2.new(0.5, if out then 1 else 0.5)
	if out then
		panel.Position = UDim2.new(0.5, 0, 1, -10) -- los diálogos se ponen encima
	else
		-- En el centro o, si alguien habla, encima de lo que dice
		local half, whole = panel.AbsoluteSize.Y / 2, screen.AbsoluteSize.Y
		local lift = math.min(math.max(whole / 2, DialogueUi.edge() + 10 + half), whole - half - 4)
		panel.Position = UDim2.new(0.5, 0, 1, -lift)
	end
end

function ReviveUi.start()
	build()
	post = Instance.new("Part")
	post.Name = "Mirador"
	post.Anchored, post.CanCollide, post.CanQuery, post.CanTouch = true, false, false, false
	post.Transparency = 1
	post.Size = Vector3.one
	post.Parent = Workspace.CurrentCamera
	Input.bind("Revive", { Enum.KeyCode.V, Enum.KeyCode.ButtonR3 }, ReviveUi.toggle)
	MarketplaceService.PromptProductPurchaseFinished:Connect(closed)
	if ReviveConfig.Product > 0 then
		task.spawn(function()
			local ok, info: any = pcall(function()
				return MarketplaceService:GetProductInfoAsync(ReviveConfig.Product, Enum.InfoType.Product)
			end)
			if ok and type(info) == "table" and type(info.PriceInRobux) == "number" then
				price = info.PriceInRobux
			end
		end)
	end
	player:GetAttributeChangedSignal("Out"):Connect(function()
		local out = isOut(player)
		GuiService.TouchControlsEnabled = not out -- sin nadie a quien mover, la palanca y el salto de Roblox sobran
		sureUntil = 0
		if out then
			fellAt = os.clock()
			post.CFrame = CFrame.identity
		end
	end)
	local state = ReplicatedStorage:WaitForChild("State")
	local slow, before = 0, false
	RunService:BindToRenderStep("Revivir", Enum.RenderPriority.Camera.Value - 2, function(dt)
		local out = isOut(player)
		stepCamera(out)
		slow -= dt
		if slow <= 0 or out ~= before then
			slow, before = 0.15, out
			refresh(state, out)
		end
	end)
end

return ReviveUi
