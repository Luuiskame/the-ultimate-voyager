--!strict
-- Regalos de quien creó el juego: qué armas se pueden dar y cuánto duran.
-- El panel es client/Ui/GiftUi; quién los tiene y dónde se guardan, server/Services/Gifts.
local WeaponConfig = require(script.Parent.WeaponConfig)

export type Span = { Name: string, Seconds: number }

local HOUR = 3600
local DAY = 24 * HOUR

local GiftConfig = {
	-- Partida = un solo viaje · Temporal = hasta que pase el tiempo elegido · Permanente = en todas sus partidas.
	-- Van de peor a mejor: a quien ya tenía esa arma de regalo le queda el mejor de los dos.
	Modes = { "Partida", "Temporal", "Permanente" },
	-- Lo que puede durar un regalo temporal. Es tiempo de reloj: cuenta también cuando no está jugando.
	Spans = {
		{ Name = "1 hour", Seconds = HOUR },
		{ Name = "1 day", Seconds = DAY },
		{ Name = "1 week", Seconds = 7 * DAY },
		{ Name = "1 month", Seconds = 30 * DAY },
	} :: { Span },
	Warning = 60, -- a cuántos segundos del final se avisa a quien tiene un regalo temporal
	Weapons = {} :: { string }, -- lo que se puede regalar: todas, también las que solo da un cofre
}

for _, id in WeaponConfig.Order do
	if id ~= WeaponConfig.Starter then
		table.insert(GiftConfig.Weapons, id)
	end
end

-- El aviso que le llega, en tres trozos: la tarjeta pone el arma en grande, y el panel los junta en una frase.
function GiftConfig.message(from: string, weapon: string, how: string): { string }
	return { `The creator @{from} has given you`, weapon, how }
end

-- Cómo acaba la frase. `voyage` = le llega en pleno viaje.
function GiftConfig.describe(mode: string, span: Span?, voyage: boolean): string
	if mode == "Permanente" then
		return "to keep forever"
	elseif mode == "Temporal" then
		return `for a limited time: {if span then span.Name else ""}`
	end
	return if voyage then "for this voyage only" else "for one voyage only"
end

-- Lo que le queda a un regalo temporal, en corto.
function GiftConfig.left(seconds: number): string
	if seconds >= 2 * DAY then
		return `{math.floor(seconds / DAY)} days`
	elseif seconds >= HOUR then
		return `{math.floor(seconds / HOUR)} h`
	end
	return `{math.max(math.ceil(seconds / 60), 1)} min`
end

return GiftConfig
