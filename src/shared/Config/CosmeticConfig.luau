--!strict
-- Auras y skins de armas: solo cambian la pinta, ninguna pega más fuerte.
--
-- Unas se ganan volviendo otro día o jugando (RewardConfig). Las más llamativas se venden en la tienda del lobby por Robux: son
-- las que tienen Robux. Cada una de esas es un pase de juego (Game Pass), que se paga una vez.
--
-- Para poner una más a la venta: crea su pase en Creator Hub > Monetization > Passes, pega aquí su número, publica el juego y
-- activa entonces la venta, con su precio. Con 0 se enseña, pero no se puede comprar.
--
-- Los modelos salen de blender/taller (skins.py y auras.py) y están en assets/Skins y assets/Auras. Cómo se mueve cada una:
-- las auras, en client/View/Auras; las armas, con skin o sin ella, en client/View/WeaponMotion.

export type Cosmetic = {
	Id: string, -- en las skins, también el nombre de su modelo
	Kind: "Aura" | "Skin",
	Weapon: string?, -- de qué arma es la skin
	Name: string,
	Text: string,
	Pass: number,
	Robux: number?, -- solo las de pago, y solo hasta que Roblox diga el precio de verdad
}

local AURA, SUBTLE, SKIN = 399, 599, 199 -- lo que cuestan, en Robux

local List: { Cosmetic } = {}
local Items: { [string]: Cosmetic } = {}

local function add(item: Cosmetic)
	table.insert(List, item)
	Items[item.Id] = item
end

local function aura(id: string, name: string, text: string, robux: number?, pass: number?)
	add({ Id = id, Kind = "Aura", Name = name, Text = text, Robux = robux, Pass = pass or 0 })
end

local function skin(weapon: string, id: string, name: string, text: string, robux: number?, pass: number?)
	add({ Id = id, Kind = "Skin", Weapon = weapon, Name = name, Text = text, Robux = robux, Pass = pass or 0 })
end

-- De pago. El último número de cada una es su pase.
aura("farolillo", "Night Watch", "A whole lighthouse, rock and all. It does your guard duty for you.", AURA, 2134399774)
aura("tentaculos", "Kraken's Hug", "He only wants a hug. He always wants a hug.", AURA, 2134645307)
aura("tormenta", "Pocket Storm", "Bad weather, travel size. It only rains on your shoes.", AURA, 2134385954)
aura("tesoro", "Treasure Tide", "Loose change from a galleon that won't be needing it.", AURA, 2134978370)
-- Las sutiles: solo luz, pegada al cuerpo.
aura("hondura", "Deep End", "You went off it once. Some of it followed you home.", SUBTLE, 2135103835)
aura("santelmo", "St. Elmo's Fire", "Sailors call it a good omen. Your hat disagrees.", SUBTLE, 2135626603)
aura(
	"dorada",
	"Golden Hour",
	"Photographers chase this light ten minutes a day. You get all of it.",
	SUBTLE,
	2135299174
)
aura("bandera", "Black Flag", "It used to mean no mercy. Now it just goes with everything.", SUBTLE, 2135359106)
skin("metralleta", "metralleta_pato", "Rubber Duck", "Captain's hat, life ring and zero respect.", SKIN, 2134347932)
skin("revolver", "revolver_canon", "Pocket Cannon", "Off a ship in a bottle. The fuse is always lit.", SKIN, 2134875003)
skin("trabuco", "trabuco_acordeon", "Squeezebox", "Every shot is a note. None of them in tune.", SKIN, 2134385955)
skin("ak47", "ak47_langosta", "Lobster Roll", "You ordered it without the bands on the claws.", SKIN, 2134573568)
skin(
	"rifle",
	"rifle_espada",
	"Swordfish",
	"The rifle is the fish. He takes his monocle very seriously.",
	SKIN,
	2134908826
)
skin("hacha", "hacha_martillo", "Hammerhead", "Technically, an axe. The shark disagrees.", SKIN, 2134918807)

-- Las que se ganan. Con qué, en RewardConfig.
aura("barquitos", "Paper Fleet", "Three little boats. They haven't sunk yet.")
aura("polillas", "Moth Club", "They always fly to the light. Tonight, the light is you.")
aura("cadena", "Davy's Chain", "An anchor that lost its ship and settled for you.")
skin("revolver", "revolver_corcho", "Popgun", "Wind it up, aim and... pop. The cork is on a string.")
skin("pistola", "pistola_botella", "Message in a Bottle", "The letter says: careful, it's loaded.")
skin("sable", "sable_remo", "Oar Else", "Half an oar, three nails and a very bad idea.")
skin("r15", "r15_noche", "Night Shift", "The same lighthouse, painted for people who never go to bed.")

return { List = List, Items = Items }
