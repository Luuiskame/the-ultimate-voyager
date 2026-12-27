--!strict
-- Botones para celular y tableta, con el mismo aspecto que los del HUD. Además dispara solo cuando la mira
-- toca un bicho: en táctil, moverse, apuntar y apretar a la vez no es divertido.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)
local Input = require(script.Parent.Input)
local Actions = require(script.Parent.Parent.Ui.Actions)
local Icons = require(script.Parent.Parent.Ui.Icons)
local Kit = require(script.Parent.Parent.Ui.Kit)
local WeaponView = require(script.Parent.Parent.View.WeaponView)

local Touch = {}
local player = Players.LocalPlayer
local screen: ScreenGui
local buttons: { [string]: Kit.Round } = {}
local held: { [string]: boolean } = {}

type Spec = { Name: string, Action: string, Icon: string, Size: number, At: Vector2, Ring: number? }

local DESIGN = 84 -- tamaño con el que se dibujan; luego cada uno se escala al suyo
local DIM = Color3.fromRGB(150, 153, 160)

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
	-- Curar no es de la simulación: gasta lo primero de la bolsa
	{ Name = "Curarse", Action = "", Icon = "Heal", Size = 0.7, At = Vector2.new(-2.88, -2.78), Ring = 1 },
}

local function layout()
	local unit = Kit.touchUnit()
	for _, spec in SPECS do
		local button = buttons[spec.Name]
		button.Scale.Scale = unit * spec.Size / DESIGN
		button.Button.Position = UDim2.new(1, spec.At.X * unit, 1, spec.At.Y * unit)
	end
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
	local power = Actions.power()
	buttons.Poder.Ring(power)
	Icons.tint(buttons.Poder.Icon, if power >= 1 then Kit.Colors.White else DIM)
	local heal, item, count = Actions.heal()
	local button = buttons.Curarse
	button.Button.Visible = item ~= nil and player:GetAttribute("InVoyage") == true
	if item then
		button.Ring(heal)
		button.Name.Text = Kit.upper(item.Name)
		button.Count.Text = tostring(count)
		Icons.tint(button.Icon, if heal >= 1 then Kit.Colors.White else DIM)
	end
end

local function press(spec: Spec, down: boolean)
	buttons[spec.Name].Button.BackgroundTransparency = if down then 0.1 else 0.36
	if spec.Name == "Curarse" then
		if down then
			Input.heal()
		end
		return
	end
	held[spec.Action] = if down then true else nil
	if spec.Action ~= "FireAction" then
		Input.fire(spec.Action, down)
	end
end

function Touch.start()
	screen = Kit.screen("Tactil", 8)
	for _, spec in SPECS do
		local round = Kit.round(
			{ Name = spec.Name, Icon = spec.Icon, Size = DESIGN, Ring = spec.Ring },
			{ AnchorPoint = Vector2.new(0.5, 0.5), Parent = screen }
		)
		round.Name.TextSize = 16
		round.Count.TextSize = 27
		buttons[spec.Name] = round
		round.Button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				press(spec, true)
			end
		end)
		round.Button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				press(spec, false)
			end
		end)
	end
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
				-- Al timón solo queda el dash, que pasa a ser el turbo. Se sueltan todos: el dedo ya no
				-- "termina" sobre un botón escondido.
				local stays = spec.Action == "DashAction" or spec.Name == "Curarse"
				buttons[spec.Name].Button.Visible = not helm or stays
				press(spec, false)
			end
			buttons.Dash.Name.Text = if helm then "TURBO" else "DASH"
		end
		screen.Enabled = touch and not Input.MenuOpen and not GuiService.MenuIsOpen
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
