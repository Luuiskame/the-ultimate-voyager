--!strict
-- Las luces de Isla Brisa: ventanas, faroles y guirnaldas (etiqueta LuzDelPueblo, que pone World/Islands/IslaBrisa).
-- Viven de la luz del faro: cuando el Tragamares se la traga, se apagan en cadena desde la torre hacia el mar, y lo único
-- que queda encendido en la isla son los Cachivaches. Lo hace cada cliente por su cuenta, sin gastar red.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TAG = "LuzDelPueblo"
local ASLEEP = Color3.fromRGB(46, 52, 68)
local SPEED = 190 -- studs por segundo a los que corre el apagón
local LIT = { Off = true, On = true } -- con el faro aún sin encender, la fiesta ya tiene sus farolillos

local Lanterns = {}

local awake: { [BasePart]: Color3 } = {} -- cada luz, con su color de encendida
local on = true

local function set(part: BasePart, lit: boolean)
	local color = awake[part]
	if color then
		part.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = if lit then color else ASLEEP
		local glow = part:FindFirstChildOfClass("PointLight")
		if glow then
			glow.Enabled = lit
		end
	end
end

function Lanterns.start()
	local state = ReplicatedStorage:WaitForChild("State")
	local function add(item: Instance)
		if item:IsA("BasePart") and not awake[item] then
			awake[item] = item.Color
			if not on then
				set(item, false)
			end
		end
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(item)
		-- Roblox puede devolver la misma pieza al cargarla otra vez: que vuelva con su color, no con el de apagada
		set(item :: BasePart, true)
		awake[item :: BasePart] = nil
	end)
	for _, item in CollectionService:GetTagged(TAG) do
		add(item)
	end

	local function refresh()
		local lit = LIT[state:GetAttribute("Lighthouse") or "Off"] == true
		if lit == on then
			return
		end
		on = lit
		-- La primera en apagarse es la más alta: la de la linterna del faro
		local source, top = Vector3.zero, -math.huge
		for part in awake do
			if part.Position.Y > top then
				source, top = part.Position, part.Position.Y
			end
		end
		for part in awake do
			local delay = (part.Position - source).Magnitude / SPEED + math.random() * 0.12
			task.delay(delay, function()
				if on == lit then
					set(part, lit)
				end
			end)
		end
	end
	state:GetAttributeChangedSignal("Lighthouse"):Connect(refresh)
	refresh()
end

return Lanterns
