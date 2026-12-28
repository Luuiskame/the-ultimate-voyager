--!strict
-- Lo que se recuerda al pasar del lobby al mar y al volver, que son servidores distintos: los ajustes de quien juega con el
-- dedo (se cambian en la tarjeta de ayuda) y si ya se le han enseñado los controles. Al salir del juego se olvida.
local TeleportService = game:GetService("TeleportService")

local Settings = {}

Settings.AutoFire = true -- dispara solo cuando la mira se queda en un bicho
Settings.LookSpeed = 1 -- cuánto gira la cámara con el dedo
Settings.Welcomed = false -- ya ha visto los controles al llegar
Settings.Changed = {} :: { () -> () }

local all: any = Settings
for _, name in { "AutoFire", "LookSpeed", "Welcomed" } do
	local saved = TeleportService:GetTeleportSetting(name)
	if type(saved) == type(all[name]) then
		all[name] = saved
	end
end

function Settings.set(name: "AutoFire" | "LookSpeed" | "Welcomed", value: any)
	all[name] = value
	TeleportService:SetTeleportSetting(name, value)
	for _, listener in Settings.Changed do
		listener()
	end
end

return Settings
