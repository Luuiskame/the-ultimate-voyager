--!strict
-- Cómo se ven los jefes con guion: un archivo por jefe con su dibujo, su animación y sus efectos. Qué hacen lo decide el
-- servidor (server/Services/Monsters/Bosses, con el mismo nombre).
local Sculpt = require(script.Parent.Sculpt)

local Bosses = {}

Bosses.Skins = {} :: { [string]: Sculpt.Skin } -- por especie
Bosses.Build = {} :: { [string]: any }
Bosses.Animate = {} :: { [string]: (Sculpt.View, number, number, number) -> CFrame } -- por Behavior

-- Cada archivo devuelve una lista: el jefe y, si trae ayudantes con dibujo propio, también ellos.
local FILES: { { Sculpt.Skin } } = {
	require(script.Inquilino),
	require(script.Chasquido),
	require(script.Manta),
	require(script.Pulpini),
	require(script.Farolero),
	require(script.Forjamares),
	require(script.Tragamares),
	require(script.Piojeza),
	require(script.Marionetas),
}

for _, skins in FILES do
	for _, skin in skins do
		Bosses.Skins[skin.Species] = skin
		Bosses.Build[skin.Species] = skin.Build
		Bosses.Animate[skin.Behavior] = skin.Animate
	end
end

return Bosses
