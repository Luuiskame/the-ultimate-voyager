--!strict
-- Dónde va cada control táctil. De aquí salen los botones (Controllers/Touch) y también el hueco que queda entre los dos
-- pulgares para las armas y los diálogos (Ui/Hud, Ui/DialogueUi).
--
-- Todo se mide desde el botón de salto, que es de Roblox y está donde la gente lo espera. Alrededor, dos arcos que el pulgar
-- recorre sin mover la mano: en el de dentro, lo que se usa peleando; en el de fuera, lo demás. Encima y a la izquierda no
-- hay nada: es el sitio de la cámara.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local Thumbs = {}

-- At = del centro del salto al del botón, en píxeles de teléfono; Size = lo que mide.
Thumbs.Buttons = {
	Disparar = { At = Vector2.new(-87, -8), Size = 80 },
	Poder = { At = Vector2.new(-52, -84), Size = 58 },
	Dash = { At = Vector2.new(11, -97), Size = 60 },
	Deslizar = { At = Vector2.new(-168, 14), Size = 52 },
	Recargar = { At = Vector2.new(-156, -58), Size = 50 },
	Curarse = { At = Vector2.new(-110, -112), Size = 54 },
} :: { [string]: { At: Vector2, Size: number } }

local function viewport(): Vector2
	local camera = Workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1280, 720)
end

local function tablet(): boolean
	local size = viewport()
	return math.min(size.X, size.Y) > 500
end

-- Lo que crecen en una tableta.
function Thumbs.scale(): number
	return if tablet() then 1.57 else 1
end

-- El botón de salto lo pone Roblox, y tarda un poco.
function Thumbs.jumpButton(): GuiButton?
	local gui = playerGui:FindFirstChild("TouchGui")
	local button = gui and gui:FindFirstChild("JumpButton", true)
	return if button and button:IsA("GuiButton") then button else nil
end

-- Su centro, desde la esquina de abajo a la derecha, y lo que mide. Se le pregunta a Roblox, por si algún día lo cambia de
-- sitio; mientras no existe, donde lo pone hoy.
function Thumbs.jump(): (Vector2, number)
	local gui = playerGui:FindFirstChild("TouchGui")
	local button = Thumbs.jumpButton()
	if gui and gui:IsA("ScreenGui") and button and button.AbsoluteSize.X > 0 then
		local corner = gui.AbsolutePosition + gui.AbsoluteSize
		return button.AbsolutePosition + button.AbsoluteSize / 2 - corner, button.AbsoluteSize.X
	elseif tablet() then
		return Vector2.new(-110, -150), 120
	end
	return Vector2.new(-60, -55), 70
end

-- La palanca de Roblox antes de tocarla: su centro, desde la esquina de abajo a la izquierda, y lo que mide.
function Thumbs.stick(): (Vector2, number)
	if tablet() then
		return Vector2.new(132, -112), 148
	end
	return Vector2.new(66, -56), 74
end

-- Lo que hay que dejar libre a cada lado, abajo: la palanca y los botones.
function Thumbs.left(): number
	local center, size = Thumbs.stick()
	return center.X + size / 2 + 6
end

function Thumbs.right(): number
	local jump = Thumbs.jump()
	local scale = Thumbs.scale()
	local reach = 0
	for _, spot in Thumbs.Buttons do
		reach = math.max(reach, -jump.X - (spot.At.X - spot.Size / 2) * scale)
	end
	return reach + 8
end

return Thumbs
