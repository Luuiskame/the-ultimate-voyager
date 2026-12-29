--!strict
-- Lee los InputActions de un jugador. La simulación solo puede usar esto como entrada.
local SimInput = {}

SimInput.CONTEXT = "GameplayContext"

-- Un bit por botón: así toda la detección de "recién pulsado" cabe en un solo atributo.
SimInput.Bits = {
	Jump = 1,
	Sprint = 2,
	Dash = 4,
	Slide = 8,
	Fire = 16,
	Alt = 32,
	Reload = 64,
	Menu = 128,
}

export type ActionSpec = {
	Name: string,
	Bit: number?,
	Type: Enum.InputActionType,
	Keys: { Enum.KeyCode },
	Scriptable: boolean?, -- además se puede disparar por código (rueda del mouse, botones táctiles...)
}

SimInput.Actions = {
	{
		Name = "SprintAction",
		Bit = 2,
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonL3 },
		Scriptable = true,
	},
	{
		Name = "DashAction",
		Bit = 4,
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB },
		Scriptable = true,
	},
	{
		Name = "SlideAction",
		Bit = 8,
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.C, Enum.KeyCode.LeftControl, Enum.KeyCode.ButtonL1 },
		Scriptable = true,
	},
	{
		Name = "FireAction",
		Bit = 16,
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 },
		Scriptable = true,
	},
	{
		Name = "AltFireAction",
		Bit = 32,
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.MouseRightButton, Enum.KeyCode.ButtonL2 },
		Scriptable = true,
	},
	{
		Name = "ReloadAction",
		Bit = 64,
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.R, Enum.KeyCode.ButtonR1 },
		Scriptable = true,
	},
	-- Hay un menú abierto: los clics no disparan.
	{ Name = "MenuOpenAction", Bit = 128, Type = Enum.InputActionType.Bool, Keys = {}, Scriptable = true },
	-- Hueco del arma elegida (su Slot); lo dispara el cliente con teclas, rueda o toques.
	{ Name = "WeaponSlotAction", Type = Enum.InputActionType.Direction1D, Keys = {}, Scriptable = true },
} :: { ActionSpec }

function SimInput.createContext(player: Player)
	if player:FindFirstChild(SimInput.CONTEXT) then
		return
	end
	local context = Instance.new("InputContext")
	context.Name = SimInput.CONTEXT
	context.Priority = 1000
	for _, spec in SimInput.Actions do
		local action = Instance.new("InputAction")
		action.Name = spec.Name
		action.Type = spec.Type
		for _, key in spec.Keys do
			local binding = Instance.new("InputBinding")
			binding.Name = key.Name
			binding.KeyCode = key
			binding.Parent = action
		end
		if spec.Scriptable then
			local binding = Instance.new("InputBinding")
			binding.Name = "Script"
			binding.Type = Enum.InputBindingType.Scriptable
			binding.Parent = action
		end
		action.Parent = context
	end
	context.Parent = player
end

local function builtin(player: Player, name: string): InputAction?
	local contexts = player:FindFirstChild("InputContexts")
	local character = contexts and contexts:FindFirstChild("CharacterContext")
	return (character and character:FindFirstChild(name)) :: InputAction?
end

-- Palanca de movimiento tal cual (X derecha, Y adelante). Sirve para teclado, mando y táctil.
function SimInput.move(player: Player): Vector2
	local action = builtin(player, "MoveAction")
	local value = action and action:GetState()
	if typeof(value) ~= "Vector2" or value ~= value then
		return Vector2.zero
	end
	return if value.Magnitude > 1 then value.Unit else value
end

-- Hacia dónde quiere ir en el mundo (mismo cálculo que los controles de Roblox). No se lee de
-- Humanoid.MoveDirection porque MovementSim.finish la cambia.
function SimInput.direction(player: Player, look: Vector3): Vector3
	local stick = SimInput.move(player)
	local forward = Vector3.new(look.X, 0, look.Z)
	if forward.Magnitude < 0.001 then
		return Vector3.zero
	end
	forward = forward.Unit
	return forward * stick.Y + forward:Cross(Vector3.yAxis) * stick.X
end

function SimInput.heldMask(player: Player, context: Instance, humanoid: Humanoid): number
	local mask = 0
	for _, spec in SimInput.Actions do
		if spec.Bit then
			local action = context:FindFirstChild(spec.Name) :: InputAction?
			if action and action:GetState() == true then
				mask = bit32.bor(mask, spec.Bit)
			end
		end
	end
	local jump = builtin(player, "JumpAction")
	local jumping = if jump then jump:GetState() == true else humanoid.Jump
	if jumping then
		mask = bit32.bor(mask, SimInput.Bits.Jump)
	end
	return mask
end

function SimInput.weaponSlot(context: Instance): number
	local action = context:FindFirstChild("WeaponSlotAction") :: InputAction?
	local value = action and action:GetState()
	if type(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.round(value), 0, 32)
end

return SimInput
