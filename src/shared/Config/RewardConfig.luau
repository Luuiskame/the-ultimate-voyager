--!strict
-- Recompensas por volver otro día (la tabla de mareas) y por tiempo de juego. Las reparte server/Services/Lockers y se
-- cobran en el lobby (client/Ui/RewardUi). Lo más llamativo no está aquí: se vende en la tienda (CosmeticConfig).
--
-- Las armas no se guardan de un viaje a otro, así que estas son prestadas: para un viaje.

-- Cosmetic = un aura o una skin, para siempre. Loan = un arma prestada para un viaje. Con las dos: la primera vez da la
-- skin o el aura y, cuando ya la tiene, el arma.
export type Prize = { Cosmetic: string?, Loan: string }
export type Milestone = { Minutes: number, Prize: Prize }

local DAY = 86400

local RewardConfig = {}

-- Una por día que se entra. Si se falta un día no se pierde nada: sigue por donde iba. Al acabar vuelve a empezar.
RewardConfig.Daily = {
	{ Loan = "pistola" },
	{ Cosmetic = "revolver_corcho", Loan = "trabuco" },
	{ Loan = "sable" },
	{ Loan = "metralleta" },
	{ Cosmetic = "pistola_botella", Loan = "r15" },
	{ Loan = "trabuco" },
	{ Cosmetic = "barquitos", Loan = "espada" },
	{ Loan = "r15" },
	{ Loan = "ak47" },
	{ Cosmetic = "sable_remo", Loan = "hacha" },
	{ Loan = "rifle" },
	{ Loan = "ancla" },
	{ Loan = "arponera" },
	{ Cosmetic = "polillas", Loan = "espada" },
} :: { Prize }

-- Según el tiempo que se ha jugado en total. Cada una, una sola vez y en orden.
RewardConfig.Hours = {
	{ Minutes = 30, Prize = { Loan = "trabuco" } },
	{ Minutes = 90, Prize = { Loan = "metralleta" } },
	{ Minutes = 3 * 60, Prize = { Loan = "ak47" } },
	{ Minutes = 6 * 60, Prize = { Cosmetic = "r15_noche", Loan = "r15" } },
	{ Minutes = 10 * 60, Prize = { Loan = "espada" } },
	{ Minutes = 20 * 60, Prize = { Cosmetic = "cadena", Loan = "espada" } },
} :: { Milestone }

-- Si el arma que toca ya es suya, la primera de estas que no tenga.
RewardConfig.Spare =
	{ "espada", "arponera", "ancla", "ak47", "hacha", "rifle", "sable", "metralleta", "r15", "trabuco" }

-- Qué día es, para todo el mundo igual: cambia a medianoche, hora UTC. `now` = os.time() o la hora del servidor.
function RewardConfig.day(now: number): number
	return now // DAY
end

-- Segundos hasta el siguiente.
function RewardConfig.untilNext(now: number): number
	return DAY - now % DAY
end

-- En qué casilla de la tabla va quien ya ha cobrado `claims`.
function RewardConfig.spot(claims: number): number
	return claims % #RewardConfig.Daily + 1
end

-- "45 min", "1 h 30 min", "6 h".
function RewardConfig.clock(minutes: number): string
	local hours, rest = math.floor(minutes / 60), math.floor(minutes % 60)
	if hours == 0 then
		return `{rest} min`
	end
	return if rest == 0 then `{hours} h` else `{hours} h {rest} min`
end

return RewardConfig
