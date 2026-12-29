--!strict
-- El color de cada compañero durante el viaje: el mismo en la lista de la tripulación (Ui/Hud), sobre su cabeza y en la marca que
-- dice dónde está (Ui/MateUi). Se conserva mientras siga en el servidor.
local Players = game:GetService("Players")

local rgb = Color3.fromRGB
-- Vivos y muy distintos: se tienen que reconocer de un vistazo, contra el mar y contra el cielo.
local COLORS = {
	rgb(255, 158, 68),
	rgb(92, 214, 196),
	rgb(255, 128, 168),
	rgb(174, 222, 92),
	rgb(176, 146, 255),
	rgb(112, 190, 255),
}

local CrewColors = {}

local taken: { [Player]: number } = {}

function CrewColors.of(player: Player): Color3
	local mine = taken[player]
	if not mine then
		-- El primero libre, empezando por el que le toca por su número: así sale el mismo en casi todas las pantallas.
		local used: { [number]: boolean } = {}
		for _, index in taken do
			used[index] = true
		end
		local first = player.UserId % #COLORS
		local index = first + 1
		for step = 0, #COLORS - 1 do
			local try = (first + step) % #COLORS + 1
			if not used[try] then
				index = try
				break
			end
		end
		taken[player], mine = index, index
	end
	return COLORS[mine :: number]
end

Players.PlayerRemoving:Connect(function(player)
	taken[player] = nil
end)

return CrewColors
