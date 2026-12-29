--!strict
-- Vidas, y cómo se vuelve cuando se acaban.
--
-- Cada quien tiene Lives vidas para todo el viaje; si en el barco van BigCrew personas o más, BigCrewLives. Al caer se gasta una y
-- se vuelve al barco en unos segundos. No se recuperan nunca, tampoco en los puertos.
-- Sin ninguna se queda fuera, viendo a los demás, y solo vuelve si alguien lo paga con Robux (esa persona u otra de la tripulación)
-- o si lo levanta quien creó el juego. Vuelve con una vida: si cae otra vez, se paga otra vez.
-- Si están fuera todos hay LastCall segundos para que alguien vuelva. Si no vuelve nadie, el viaje acaba ahí: al lobby.
-- No se gastan vidas hasta zarpar de la primera isla (Free) ni después de vencer a la última jefa.
--
-- Product es el ID del Developer Product de la vuelta (Creator Hub > Monetization > Developer Products). El precio se cambia allí,
-- no aquí. Con 0 no se vende. En Studio se ve la compra apagando el modo dueño: es de prueba y no cobra.
return table.freeze({
	Lives = 2,
	BigCrew = 4,
	BigCrewLives = 1,
	Free = table.freeze({ Fiesta = true, Aparicion = true, Defender = true, Zarpar = true }) :: { [string]: boolean },

	Product = 3754852169,
	Robux = 52, -- solo hasta que Roblox diga el precio de verdad

	Back = 7, -- segundos hasta volver al barco, si queda alguien en pie
	Alone = 4, -- y si no queda nadie
	Shield = 4, -- segundos en los que nada daña a quien acaba de volver donde cayó
	LastCall = 30, -- si no vuelve nadie se pierde el viaje entero: que dé tiempo a decidirlo
	Paying = 180, -- con la ventana de compra abierta la cuenta atrás espera, pero no más de esto: quizá tenga que comprar Robux antes
	Receipt = 30, -- y lo que se espera, ya pagado, a que Roblox avise
	Patience = 45, -- lo que espera un jefe a quien está volviendo, sin curarse ni dormirse
})
