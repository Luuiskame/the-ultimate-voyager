--!strict
-- Dedos sobre los botones que comparten mano con la cámara. Arrastrar desde cualquiera de ellos gira la mirada, como si ahí
-- no hubiera botón, y lo que hace cada uno pide que el dedo se apoye en él a propósito:
--
--   Press     al apoyarlo: atacar, dash... No pueden esperar.
--   Release   al levantarlo.
--   Tap       al levantarlo, y solo si fue un toque y no un arrastre: cambiar de arma, recargar, curarse...
--
-- Un dedo que llega arrastrando desde fuera no aprieta nada. Roblox avisa de él con el mismo InputBegan que de uno que se
-- apoya; lo que los distingue es el estado (Change en vez de Begin). Si no se mira, girar la cámara dispara y cambia de arma.
local UserInputService = game:GetService("UserInputService")

local CameraController = require(script.Parent.CameraController)

export type Grip = { Press: (() -> ())?, Release: (() -> ())?, Tap: (() -> ())? }
type Finger = { Grip: Grip, From: Vector2, At: Vector2, Began: number, Dragging: boolean }

local Fingers = {}

local SLOP = 14 -- píxeles: hasta aquí es un toque con el pulso de cualquiera
local AIM_SLOP = 4 -- atacando se apunta casi desde el principio
local LONG = 0.6 -- segundos: más rato apoyado ya no es un toque

local fingers: { [InputObject]: Finger } = {}

local function place(input: InputObject): Vector2
	return Vector2.new(input.Position.X, input.Position.Y)
end

local function finish(input: InputObject, lifted: boolean)
	local finger = fingers[input]
	if not finger then
		return
	end
	fingers[input] = nil
	local grip = finger.Grip
	if grip.Release then
		grip.Release()
	end
	if grip.Tap and lifted and not finger.Dragging and os.clock() - finger.Began < LONG then
		grip.Tap()
	end
end

function Fingers.watch(button: GuiButton, grip: Grip)
	button.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch or input.UserInputState ~= Enum.UserInputState.Begin then
			return
		end
		local at = place(input)
		fingers[input] = { Grip = grip, From = at, At = at, Began = os.clock(), Dragging = false }
		if grip.Press then
			grip.Press()
		end
	end)
end

-- Suelta todos los dedos: se abrió un menú o desaparecieron los botones.
function Fingers.drop()
	for input in table.clone(fingers) do
		finish(input, false)
	end
end

UserInputService.InputChanged:Connect(function(input)
	local finger = fingers[input]
	if not finger then
		return
	end
	local at = place(input)
	if finger.Dragging then
		CameraController.drag(at - finger.At)
	elseif (at - finger.From).Magnitude > (if finger.Grip.Press then AIM_SLOP else SLOP) then
		finger.Dragging = true
	end
	finger.At = at
end)
UserInputService.InputEnded:Connect(function(input)
	finish(input, input.UserInputState == Enum.UserInputState.End)
end)
-- Al salir de la aplicación, el teléfono puede no avisar de que el dedo se levantó.
UserInputService.WindowFocusReleased:Connect(Fingers.drop)

return Fingers
