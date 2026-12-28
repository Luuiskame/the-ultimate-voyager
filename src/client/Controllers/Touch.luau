--!strict
-- Botones para celular y tableta, con el mismo aspecto que los del HUD. Además dispara solo cuando la mira
-- toca un bicho: en táctil, moverse, apuntar y apretar a la vez no es divertido. Y desde los botones de ataque se
-- puede arrastrar el dedo para seguir apuntando sin soltarlos.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ItemConfig = require(ReplicatedStorage.Shared.Config.ItemConfig)
local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)
local CameraController = require(script.Parent.CameraController)
local Input = require(script.Parent.Input)
local Actions = require(script.Parent.Parent.Ui.Actions)
local Hud = require(script.Parent.Parent.Ui.Hud)
local Icons = require(script.Parent.Parent.Ui.Icons)
local ItemIcon = require(script.Parent.Parent.Ui.ItemIcon)
local Kit = require(script.Parent.Parent.Ui.Kit)
local WeaponView = require(script.Parent.Parent.View.WeaponView)

local Touch = {}
local player = Players.LocalPlayer
local screen: ScreenGui
local buttons: { [string]: Kit.Round } = {}
local held: { [string]: boolean } = {}
local fingers: { [InputObject]: { Spec: Spec, At: Vector3 } } = {} -- qué aprieta cada dedo y dónde está
local healIcon: ViewportFrame

type Spec = { Name: string, Action: string, Icon: string, Size: number, At: Vector2, Ring: number? }

local DESIGN = 84 -- tamaño con el que se dibujan; luego cada uno se escala al suyo
local DIM = Color3.fromRGB(150, 153, 160)
local TURN_X, TURN_Y = math.rad(1), math.rad(0.55) -- por punto: como gira la cámara de Roblox con el dedo

-- Posiciones respecto a la esquina inferior derecha, en "tamaños de botón de salto".
local SPECS: { Spec } = {
	{ Name = "Disparar", Action = "FireAction", Icon = "Fire", Size = 1.12, At = Vector2.new(-2.75, -1.55) },
	{ Name = "Poder", Action = "AltFireAction", Icon = "Power", Size = 0.84, At = Vector2.new(-1.8, -2.42), Ring = 1 },
	{
		Name = "Dash",
		Action = "DashAction",
		Icon = "Dash",
		Size = 0.84,
		At = Vector2.new(-0.7, -2.46),
		Ring = MovementConfig.Dash.Charges,
	},
	{ Name = "Deslizar", Action = "SlideAction", Icon = "Slide", Size = 0.7, At = Vector2.new(-3.85, -0.85) },
	{ Name = "Recargar", Action = "ReloadAction", Icon = "Reload", Size = 0.62, At = Vector2.new(-3.8, -1.95) },
	-- Curar no es de la simulación: gasta la primera curación de la bolsa
	{ Name = "Curarse", Action = "", Icon = "Heal", Size = 0.74, At = Vector2.new(-2.9, -2.8), Ring = 1 },
	-- La siguiente arma, sin tener que llegar a las casillas de arriba
	{ Name = "Arma", Action = "", Icon = "Swap", Size = 0.66, At = Vector2.new(-0.7, -3.42) },
}

-- La flecha del objetivo no pisa nada de esto. La palanca y el salto son de Roblox: aquí solo se marca su sitio.
local spots: { [string]: Frame } = {}

local function reserve()
	local on = screen.Enabled
	local big = Kit.touchUnit() > 100
	local size, x, y = if big then 120 else 70, if big then 110 else 60, if big then 150 else 55
	for name, frame in spots do
		frame.Size = UDim2.fromOffset(size, size)
		frame.Position = if name == "Salto" then UDim2.new(1, -x, 1, -y) else UDim2.new(0, x, 1, -y)
		Kit.Solid[frame] = if not on then nil elseif name == "Salto" then "Izquierda" else "Derecha"
	end
	for _, round in buttons do
		Kit.Solid[round.Button] = if on then "Izquierda" else nil
	end
end

local function layout()
	local unit = Kit.touchUnit()
	for _, spec in SPECS do
		local button = buttons[spec.Name]
		button.Scale.Scale = unit * spec.Size / DESIGN
		button.Button.Position = UDim2.new(1, spec.At.X * unit, 1, spec.At.Y * unit)
	end
	reserve()
end

-- Hasta dónde llega la palanca de Roblox por la izquierda: en tabletas es más grande y está más metida.
function Touch.stick(): number
	local unit = Kit.touchUnit()
	return unit * (if unit > 100 then 1.95 else 1.55)
end

-- Cuánto ocupan los botones desde el borde derecho: lo que sale abajo al centro se corre para no taparlos.
function Touch.edge(): number
	local edge = 0
	if screen and screen.Enabled then
		for _, spec in SPECS do
			if buttons[spec.Name].Button.Visible then
				edge = math.max(edge, (spec.Size / 2 - spec.At.X) * Kit.touchUnit() + 10)
			end
		end
	end
	return edge
end

-- Aros de recarga. El de curarse enseña además qué va a gastar y cuántos quedan.
local function stepRings()
	local dash, ready = Actions.dash()
	buttons.Dash.Ring(dash)
	Icons.tint(buttons.Dash.Icon, if ready then Kit.Colors.White else DIM)
	-- Pegado a una telaraña, late: es lo que te suelta.
	local beat = if ready and Actions.web() > 0 then 0.6 + math.sin(os.clock() * 12) * 0.4 else 0
	buttons.Dash.Button.BackgroundColor3 = Kit.Colors.Ink:Lerp(Kit.Colors.Orange, beat)
	local power = Actions.power()
	buttons.Poder.Ring(power)
	Icons.tint(buttons.Poder.Icon, if power >= 1 then Kit.Colors.White else DIM)
	local heal, id, count = Actions.heal()
	local button = buttons.Curarse
	button.Button.Visible = id ~= nil and player:GetAttribute("InVoyage") == true
	if id then
		button.Ring(heal)
		button.Name.Text = Kit.upper(ItemConfig.Items[id].Name)
		button.Count.Text = tostring(count)
		ItemIcon.set(healIcon, id)
		healIcon.ImageTransparency = if heal >= 1 then 0 else 0.55
	end
	-- Las balas, donde está el dedo
	local ammo = Actions.ammo()
	local fire = buttons.Disparar.Name
	fire.FontFace = if ammo then Kit.NumberFont else Kit.Font
	fire.TextSize = if ammo then 24 else 16
	if ammo then
		fire.Text = if ammo.Reloading then "RECARGANDO" else `{ammo.Mag} / {ammo.Reserve or "∞"}`
		fire.TextSize = if ammo.Reloading then 16 else 24
		fire.TextColor3 = if ammo.Low and not ammo.Reloading then Kit.Colors.Orange else Kit.Colors.White
	else
		fire.Text = "ATACAR"
		fire.TextColor3 = Kit.Colors.White
	end
	buttons.Recargar.Button.Visible = ammo ~= nil and not Input.atHelm()
	buttons.Arma.Button.Visible = #Input.slots() > 1 and not Input.atHelm()
end

local function press(spec: Spec, down: boolean)
	buttons[spec.Name].Button.BackgroundTransparency = if down then 0.1 else 0.36
	if spec.Action == "" then
		if down and spec.Name == "Curarse" then
			Input.heal()
		elseif down then
			Input.cycle(1)
		end
		return
	end
	held[spec.Action] = if down then true else nil
	if spec.Action ~= "FireAction" then
		Input.fire(spec.Action, down)
	end
end

local function releaseAll()
	table.clear(fingers)
	for _, spec in SPECS do
		press(spec, false)
	end
end

function Touch.start()
	screen = Kit.screen("Tactil", 8)
	for _, name in { "Salto", "Palanca" } do
		spots[name] = Kit.make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Parent = screen,
		})
	end
	for _, spec in SPECS do
		local round = Kit.round(
			{ Name = spec.Name, Icon = spec.Icon, Size = DESIGN, Ring = spec.Ring },
			{ AnchorPoint = Vector2.new(0.5, 0.5), Parent = screen }
		)
		round.Name.TextSize = 16
		round.Count.TextSize = 27
		buttons[spec.Name] = round
		if spec.Name == "Curarse" then
			round.Icon.Visible = false
			healIcon = Hud.healIcon(round)
		end
		round.Button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				fingers[input] = { Spec = spec, At = input.Position }
				press(spec, true)
			end
		end)
	end
	-- Un dedo suelta su botón al levantarse, no al salirse de él: así se puede apretar y arrastrar para apuntar.
	UserInputService.InputChanged:Connect(function(input)
		local finger = fingers[input]
		if finger and (finger.Spec.Action == "FireAction" or finger.Spec.Action == "AltFireAction") then
			local moved = input.Position - finger.At
			finger.At = input.Position
			CameraController.turn(-moved.X * TURN_X, -moved.Y * TURN_Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local finger = fingers[input]
		if finger then
			fingers[input] = nil
			press(finger.Spec, false)
		end
	end)
	layout()
	local camera = Workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end

	local firing, wasHelm = false, false
	RunService.Heartbeat:Connect(function()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local helm = Input.atHelm()
		if helm ~= wasHelm then
			wasHelm = helm
			for _, spec in SPECS do
				-- Al timón solo queda el dash, que pasa a ser el turbo.
				local stays = spec.Action == "DashAction" or spec.Name == "Curarse"
				buttons[spec.Name].Button.Visible = not helm or stays
			end
			releaseAll()
			buttons.Dash.Name.Text = if helm then "TURBO" else "DASH"
		end
		local shown = touch and not Input.MenuOpen and not GuiService.MenuIsOpen
		if screen.Enabled and not shown then
			releaseAll()
		end
		if screen.Enabled ~= shown then
			screen.Enabled = shown
			reserve()
		end
		Input.Turbo = helm and screen.Enabled and held.DashAction == true
		if not touch then
			if firing then
				firing = false
				Input.fire("FireAction", false)
			end
			return
		end
		stepRings()
		local target = WeaponView.Target
		local auto = target ~= nil and target.Def.Behavior ~= "Dummy"
		firing = not Input.MenuOpen and (held.FireAction == true or auto)
		Input.fire("FireAction", firing)
	end)
end

return Touch
