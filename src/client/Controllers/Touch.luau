--!strict
-- Botones para celular y tableta, con el mismo aspecto que los del HUD. Dónde va cada uno lo dice Ui/Thumbs, y cómo se toca,
-- Fingers. Además dispara solo cuando la mira se queda en un bicho: en táctil, moverse, apuntar y apretar a la vez no es
-- divertido.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local MovementConfig = require(ReplicatedStorage.Shared.Config.MovementConfig)
local CameraController = require(script.Parent.CameraController)
local Fingers = require(script.Parent.Fingers)
local Input = require(script.Parent.Input)
local Settings = require(script.Parent.Settings)
local Actions = require(script.Parent.Parent.Ui.Actions)
local Hud = require(script.Parent.Parent.Ui.Hud)
local Icons = require(script.Parent.Parent.Ui.Icons)
local ItemIcon = require(script.Parent.Parent.Ui.ItemIcon)
local Kit = require(script.Parent.Parent.Ui.Kit)
local Thumbs = require(script.Parent.Parent.Ui.Thumbs)
local MonsterView = require(script.Parent.Parent.View.MonsterView)
local WeaponView = require(script.Parent.Parent.View.WeaponView)

local Touch = {}
local player = Players.LocalPlayer
local C = Kit.Colors
local screen: ScreenGui
local buttons: { [string]: Kit.Round } = {}
local held: { [string]: boolean } = {} -- acciones con un dedo encima
local healIcon: ViewportFrame

type Spec = {
	Name: string,
	Text: string, -- lo que se lee debajo
	Icon: string,
	Ring: number?,
	Action: string?, -- acción de la simulación: dura lo que el dedo
	Tap: (() -> ())?, -- lo que hace un toque
	Helm: boolean?, -- sigue ahí llevando el timón
}

local DESIGN = 84 -- tamaño con el que se dibujan; luego cada uno se escala al suyo
local DIM = Color3.fromRGB(150, 153, 160)
local REST, DOWN, OFF = 0.36, 0.1, 0.66 -- lo transparente que es el fondo: normal, apretado y sin nada que hacer

local function reload()
	Input.fire("ReloadAction", true)
	task.delay(0.1, Input.fire, "ReloadAction", false)
end

local SPECS: { Spec } = {
	{ Name = "Disparar", Text = "Attack", Icon = "Fire", Action = "FireAction" },
	{ Name = "Poder", Text = "Power", Icon = "Power", Action = "AltFireAction", Ring = 1 },
	{
		Name = "Dash",
		Text = "Dash",
		Icon = "Dash",
		Action = "DashAction",
		Ring = MovementConfig.Dash.Charges,
		Helm = true,
	},
	{ Name = "Deslizar", Text = "Slide", Icon = "Slide", Action = "SlideAction" },
	{ Name = "Recargar", Text = "Reload", Icon = "Reload", Tap = reload },
	-- Gasta la primera curación de la bolsa
	{ Name = "Curarse", Text = "Heal", Icon = "Heal", Tap = Input.heal, Ring = 1, Helm = true },
}

-- La flecha del objetivo no pisa nada de esto. La palanca y el salto son de Roblox: aquí solo se marca su sitio.
local spots: { [string]: Frame } = {}

local function reserve()
	local on = screen.Enabled
	for name, frame in spots do
		local right = name == "Salto"
		local where = if right then Thumbs.jump else Thumbs.stick
		local center, size = where()
		frame.Size = UDim2.fromOffset(size, size)
		frame.Position = UDim2.new(if right then 1 else 0, center.X, 1, center.Y)
		Kit.Solid[frame] = if not on then nil elseif right then "Izquierda" else "Derecha"
	end
	for _, round in buttons do
		Kit.Solid[round.Button] = if on then "Izquierda" else nil
	end
end

local function layout()
	local jump = Thumbs.jump()
	local scale = Thumbs.scale()
	for name, spot in Thumbs.Buttons do
		local at = jump + spot.At * scale
		buttons[name].Scale.Scale = spot.Size * scale / DESIGN
		buttons[name].Button.Position = UDim2.new(1, at.X, 1, at.Y)
	end
	reserve()
end

-- Lo que enseña cada botón: aros de recarga, balas, qué se va a gastar al curarse...
local function stepButtons(helm: boolean, firing: boolean)
	local humanoid = Input.humanoid()
	for _, spec in SPECS do
		buttons[spec.Name].Button.Visible = spec.Helm == true or not helm
	end

	local dash, ready = Actions.dash()
	buttons.Dash.Ring(dash)
	buttons.Dash.Name.Text = if helm then "TURBO" else "DASH"
	Icons.tint(buttons.Dash.Icon, if ready then C.White else DIM)
	-- Pegado a una telaraña, late: es lo que te suelta.
	local beat = if ready and Actions.web() > 0 then 0.6 + math.sin(os.clock() * 12) * 0.4 else 0
	buttons.Dash.Button.BackgroundColor3 = C.Ink:Lerp(C.Orange, beat)

	local power = Actions.power()
	buttons.Poder.Ring(power)
	Icons.tint(buttons.Poder.Icon, if power >= 1 then C.White else DIM)

	-- Nadando, deslizarse es bucear.
	local wet = humanoid ~= nil and humanoid:GetState() == Enum.HumanoidStateType.Swimming
	Icons.set(buttons.Deslizar.Icon, if wet then "Dive" else "Slide")
	buttons.Deslizar.Name.Text = if wet then "DIVE" else "SLIDE"

	-- Curarse: con la vida llena se apaga
	local heal, id, count = Actions.heal()
	local cure = buttons.Curarse
	cure.Button.Visible = id ~= nil and player:GetAttribute("InVoyage") == true
	if id then
		local hurt = humanoid ~= nil and humanoid.Health < humanoid.MaxHealth
		cure.Ring(heal)
		cure.Count.Text = tostring(count)
		cure.Button.BackgroundTransparency = if hurt then REST else OFF
		ItemIcon.set(healIcon, id)
		healIcon.ImageTransparency = if heal >= 1 and hurt then 0 else 0.55
	end

	-- Las balas, donde está el dedo
	local ammo = Actions.ammo()
	local fire = buttons.Disparar
	fire.Button.BackgroundTransparency = if firing or held.FireAction then DOWN else REST
	fire.Name.FontFace = if ammo then Kit.NumberFont else Kit.Font
	if ammo then
		fire.Name.Text = if ammo.Reloading then "RELOADING" else `{ammo.Mag} / ∞`
		fire.Name.TextSize = if ammo.Reloading then 16 else 24
		fire.Name.TextColor3 = if ammo.Low and not ammo.Reloading then C.Orange else C.White
	else
		fire.Name.Text = "ATTACK"
		fire.Name.TextSize = 16
		fire.Name.TextColor3 = C.White
	end
	-- Recargar: con el cargador lleno, se apaga
	local fill = buttons.Recargar
	fill.Button.Visible = ammo ~= nil and not helm
	if ammo then
		local useful = not ammo.Full and not ammo.Reloading
		fill.Button.BackgroundTransparency = if useful then REST else OFF
		Icons.tint(fill.Icon, if useful then C.White else DIM)
	end
end

local function press(spec: Spec, down: boolean)
	local action = spec.Action :: string
	held[action] = if down then true else nil
	buttons[spec.Name].Button.BackgroundTransparency = if down then DOWN else REST
	if action ~= "FireAction" then
		Input.fire(action, down)
	end
end

local function releaseAll()
	Fingers.drop()
	for _, spec in SPECS do
		if spec.Action then
			press(spec, false)
		end
	end
end

-- Se nota que el toque ha contado.
local function pop(name: string)
	local scale = buttons[name].Scale
	local goal = Thumbs.Buttons[name].Size * Thumbs.scale() / DESIGN
	scale.Scale = goal * 0.86
	Kit.tween(scale, 0.2, { Scale = goal }, Enum.EasingStyle.Back)
end

-- Disparo automático ---------------------------------------------------------------------------------

-- La mira tiene que quedarse un instante en el bicho: seguirlo mientras corre vale; pasarle por encima al mirar a otro lado,
-- no. A estos no les dispara nunca: el muñeco del campo de tiro y las chisteras, que hay que elegirlas.
local STEADY = 0.09 -- segundos
local SWEEP = math.rad(45) -- por segundo: si la mira se le va así de deprisa, no cuenta; más deprisa, descuenta
local NEVER: { [string]: boolean } = { Dummy = true, Cup = true }
local steady = 0
local aimed: MonsterView.View? = nil
local seen = Vector3.zAxis -- hacia dónde queda el bicho, visto desde la cámara
local drift = 0

local function autoFire(firing: boolean, dt: number): boolean
	local target = WeaponView.Target
	if not Settings.AutoFire or not target or NEVER[target.Def.Behavior] then
		aimed = nil
		steady = math.max(steady - 0.4 * dt, 0)
		return false
	end
	-- Lo que se le va la mira: con la cámara quieta, nada, aunque sea él quien se mueva.
	local turning = CameraController.Turning
	local now = CameraController.Aim:PointToObjectSpace(target.Spheres[1].At).Unit
	if target == aimed then
		drift += (now:Angle(seen) / math.max(dt, 1 / 240) - drift) * (1 - math.exp(-18 * dt))
	else
		drift = turning
	end
	aimed, seen = target, now
	steady = math.clamp(steady + math.clamp(1 - math.min(drift, turning) / SWEEP, -1, 1) * dt, 0, STEADY)
	-- Una vez que dispara, no para hasta que lo pierde.
	return steady >= STEADY or firing and steady > 0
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
			{ Name = spec.Text, Icon = spec.Icon, Size = DESIGN, Ring = spec.Ring },
			{ AnchorPoint = Vector2.new(0.5, 0.5), Parent = screen }
		)
		round.Name.TextSize = 16
		round.Count.TextSize = 27
		buttons[spec.Name] = round
		local tap = spec.Tap
		Fingers.watch(
			round.Button,
			if tap
				then {
					Tap = function()
						pop(spec.Name)
						tap()
					end,
				}
				else {
					Press = function()
						press(spec, true)
					end,
					Release = function()
						press(spec, false)
					end,
				}
		)
	end
	-- El de curarse enseña lo que vas a gastar; que cura lo dice la cruz verde.
	local cure = buttons.Curarse
	cure.Name.Visible, cure.Icon.Visible = false, false
	healIcon = Hud.healIcon(cure)
	Icons.tint(
		Icons.create("Heal", 28, { Position = UDim2.fromScale(0.16, 0.18), ZIndex = 5, Parent = cure.Button }),
		C.Green
	)
	layout()

	local firing, wasHelm, check = false, false, 0
	local jumpAt, jumpSize, grown = Vector2.zero, 0, 0
	local jumpButton: GuiButton? = nil
	RunService.Heartbeat:Connect(function(dt)
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local helm = Input.atHelm()
		if helm ~= wasHelm then
			wasHelm = helm
			releaseAll()
		end
		local shown = touch and not Input.MenuOpen and not GuiService.MenuIsOpen
		if screen.Enabled and not shown then
			releaseAll()
		end
		if screen.Enabled ~= shown then
			screen.Enabled = shown
			reserve()
		end
		Input.Turbo = helm and shown and held.DashAction == true
		if not touch then
			if firing then
				firing = false
				Input.fire("FireAction", false)
			end
			return
		end
		-- Roblox tarda un poco en poner su botón de salto, y lo cambia de sitio según la pantalla.
		check -= dt
		if check <= 0 then
			check = 0.25
			local button = Thumbs.jumpButton()
			if button and button ~= jumpButton then
				jumpButton = button
				Fingers.watch(button, {}) -- de saltar se encarga Roblox; aquí, solo de que también se pueda girar desde él
			end
			local at, size = Thumbs.jump()
			if at ~= jumpAt or size ~= jumpSize or grown ~= Thumbs.scale() then
				jumpAt, jumpSize, grown = at, size, Thumbs.scale()
				layout()
			end
		end
		-- Solo, no empieza a disparar a media recarga ni mientras se cura: lo cortaría. Con el dedo en el botón, sí.
		local ammo = Actions.ammo()
		local healing = Actions.sip() ~= nil or os.clock() - Input.HealAt < 0.5
		local auto = autoFire(firing, dt) and (firing or not (ammo ~= nil and ammo.Reloading)) and not healing
		firing = shown and (held.FireAction == true or auto)
		Input.fire("FireAction", firing)
		stepButtons(helm, firing)
	end)
end

return Touch
