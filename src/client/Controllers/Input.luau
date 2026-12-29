--!strict
-- Entradas que no son "mantener un botón": elegir arma, menús abiertos y ayudas para mando/táctil.
-- Los botones de acción (disparar, dash...) los leen directamente la simulación desde InputActions.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Net = require(ReplicatedStorage.Shared.Net)
local SimInput = require(ReplicatedStorage.Shared.Simulation.SimInput)
local WeaponConfig = require(ReplicatedStorage.Shared.Config.WeaponConfig)

local Input = {}
local player = Players.LocalPlayer
local context: Instance? = nil
-- Teclas de la interfaz: armas, curarse, bolsa... Va fuera del jugador a propósito: lo que cuelga de él
-- se envía al servidor en cada paso de la simulación, y el servidor no conoce estas acciones.
local own = Instance.new("InputContext")
own.Name = "SelectionContext"
own.Priority = 900
local menus: { [string]: boolean } = {}
local last: { [string]: any } = {}

Input.MenuOpen = false
Input.Turbo = false -- lo enciende el botón de turbo mientras se lleva el timón en táctil
Input.MenuChanged = {} :: { (boolean) -> () }

-- Pulsa/suelta por código una acción de la simulación.
function Input.fire(name: string, value: any)
	if last[name] == value then
		return
	end
	local action = context and context:FindFirstChild(name)
	local binding = action and action:FindFirstChild("Script") :: InputBinding?
	if binding then
		last[name] = value
		binding:Fire(value)
	end
end

function Input.isTouch(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
end

function Input.isGamepad(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
end

-- Mientras haya algún menú abierto se libera el mouse y los clics no disparan.
function Input.setMenu(key: string, open: boolean)
	menus[key] = if open then true else nil
	local any = next(menus) ~= nil
	if any ~= Input.MenuOpen then
		Input.MenuOpen = any
		Input.fire("MenuOpenAction", any)
		for _, listener in Input.MenuChanged do
			listener(any)
		end
	end
end

function Input.humanoid(): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

function Input.atHelm(): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:GetAttribute("Helm") == true
end

function Input.owns(slot: number): boolean
	local loadout = player:FindFirstChild("Loadout")
	local id = WeaponConfig.Order[slot]
	return id ~= nil and loadout ~= nil and loadout:FindFirstChild(id) ~= nil
end

function Input.currentSlot(): number
	local humanoid = Input.humanoid()
	return humanoid and (humanoid:GetAttribute("Slot") :: number?) or 1
end

-- Las armas que se llevan, en orden: su posición aquí es el número que se ve en pantalla y la tecla.
function Input.slots(): { number }
	local list = {}
	for slot = 1, #WeaponConfig.Order do
		if Input.owns(slot) then
			table.insert(list, slot)
		end
	end
	return list
end

function Input.selectSlot(slot: number)
	if Input.owns(slot) then
		-- Se repite aunque sea el mismo valor: al reaparecer puede no coincidir con lo equipado.
		last.WeaponSlotAction = nil
		Input.fire("WeaponSlotAction", slot)
	end
end

function Input.cycle(direction: number)
	local slot = Input.currentSlot()
	for _ = 1, #WeaponConfig.Order do
		slot = (slot - 1 + direction) % #WeaponConfig.Order + 1
		if Input.owns(slot) then
			Input.selectSlot(slot)
			return
		end
	end
end

-- Cura con lo primero de la bolsa. Si se puede o no, lo decide el servidor.
Input.HealAt = 0 -- cuándo se pidió: el disparo automático se aguanta hasta que el servidor conteste
function Input.heal()
	if player:GetAttribute("InVoyage") == true and not Input.MenuOpen then
		Input.HealAt = os.clock()
		Net.event("ItemAction"):FireServer("Use")
	end
end

-- Una tecla de la interfaz.
function Input.bind(name: string, keys: { Enum.KeyCode }, pressed: () -> ())
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
	end
	action.Pressed:Connect(pressed)
	action.Parent = own
end

function Input.start()
	context = player:WaitForChild(SimInput.CONTEXT)

	local digits = {
		Enum.KeyCode.One,
		Enum.KeyCode.Two,
		Enum.KeyCode.Three,
		Enum.KeyCode.Four,
		Enum.KeyCode.Five,
		Enum.KeyCode.Six,
		Enum.KeyCode.Seven,
		Enum.KeyCode.Eight,
		Enum.KeyCode.Nine,
		Enum.KeyCode.Zero,
	}
	for index, key in digits do
		Input.bind("Slot" .. index, { key }, function()
			local slot = Input.slots()[index]
			if slot then
				Input.selectSlot(slot)
			end
		end)
	end
	Input.bind("Next", { Enum.KeyCode.DPadRight }, function()
		Input.cycle(1)
	end)
	Input.bind("Previous", { Enum.KeyCode.DPadLeft }, function()
		Input.cycle(-1)
	end)
	Input.bind("Heal", { Enum.KeyCode.F, Enum.KeyCode.ButtonY }, Input.heal)
	own.Parent = ReplicatedStorage

	local wheelReady = 0
	UserInputService.InputChanged:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseWheel and not processed and not Input.MenuOpen then
			if os.clock() >= wheelReady then
				wheelReady = os.clock() + 0.09
				Input.cycle(if input.Position.Z < 0 then 1 else -1)
			end
		end
	end)

	-- Mando y táctil: inclinar la palanca a fondo ya es correr. Al timón no: ahí correr es el turbo,
	-- que gasta mucho combustible, y tiene que ser a propósito (L3 o el botón de turbo).
	RunService.Heartbeat:Connect(function()
		if Input.isTouch() or Input.isGamepad() then
			local full = SimInput.move(player).Magnitude > 0.92
			Input.fire("SprintAction", if Input.atHelm() then Input.Turbo else full)
		elseif last.SprintAction then
			Input.fire("SprintAction", false)
		end
	end)
end

return Input
