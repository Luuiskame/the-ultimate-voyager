--!strict
-- Cómo se ven los jefes con guion: un archivo por jefe con su dibujo, su animación y sus efectos. Qué hacen lo decide el
-- servidor (server/Services/Monsters/Bosses, con el mismo nombre).
local Sculpt = require(script.Parent.Sculpt)

local Bosses = {}

Bosses.Skins = {} :: { [string]: Sculpt.Skin } -- por especie
Bosses.Build = {} :: { [string]: any }
Bosses.Animate = {} :: { [string]: (Sculpt.View, number, number, number) -> CFrame } -- por Behavior
-- Quién tiene retrato en los diálogos, por especie. La Viuda no tiene archivo aquí: la dibuja MonsterModels
Bosses.Faces = { viuda = { At = Vector3.new(0, 3.2, -2.4), Size = 6 } } :: { [string]: Sculpt.Face }

-- Cada archivo devuelve una lista: el jefe y, si trae ayudantes con dibujo propio, también ellos.
local FILES: { { Sculpt.Skin } } = {
	require(script.Pescador),
	require(script.Entrenador),
	require(script.Banista),
	require(script.Costurera),
	require(script.Diva),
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
		Bosses.Faces[skin.Species] = skin.Face :: any
	end
end

return Bosses
