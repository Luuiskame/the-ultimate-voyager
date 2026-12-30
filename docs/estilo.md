# Guía de estilo

Qué hace que esto se vea como The Ultimate Voyager y no como cualquier otro juego. Sirve para dibujar un bicho, una casa o una isla nueva, y para saber cuándo algo no pega.

Son **propuestas** del 2026-12-28, hechas porque lo pidió quien dirige: el juego se veía genérico. Parten del lobby, que es lo que ya gustaba. Se cambian sin miedo.

- Qué es el juego y qué falta por decidir: [GDD.md](GDD.md)
- Los nombres en inglés, que son los que se ven en el juego: [al final](#nombres-español-e-inglés)

---

## La idea, en una frase

**El Tragamares se comió la luz del faro, y todo lo que brilla en este mundo es una miga de esa luz.**

De ahí sale lo demás: por qué las ventanas y los bichos brillan del mismo color, por qué el pueblo se queda a oscuras cuando él traga, y por qué los trastos del puerto se levantan.

Los **hilos** de Su Piojeza están hechos de esa misma luz. Donde se ve uno, alguien está tirando de él.

---

## Diez reglas

1. **Una sola luz.** Lo que importa brilla en **ámbar de faro**. Si es **naranja brasa**, quema o estalla. No hay más luces de colores, salvo las de cada jefe.
2. **Todo está hecho de puerto.** Madera oscura, cal crema, pizarra gris azulada, hierro negro y cuerda. La tela y la pintura, solo en vino, verde azulado y mostaza, con algo de azul marino.
3. **Marco oscuro, relleno claro.** Vigas sobre cal, borde de hierro sobre tela. Así se entiende la forma de lejos y en un móvil.
4. **Torcido y hecho a mano.** Siluetas algo cabezonas e inclinadas, nada cortado con regla. Pero ordenado: pocas cosas y con sitio alrededor.
5. **Los animales hacen de persona; las cosas, de animal.** Los jefes son animales con oficio (un camarón que dirige una orquesta). Los bichos de siempre son trastos que se portan como animales (una nasa que pellizca).
6. **El aspecto anuncia el truco.** Dos nasas encima: se parte en dos. Tres bocas: dispara tres. Un tonel con mecha: estalla. Se ve antes de sufrirlo.
7. **La cara es el hueco por donde se les escapa la luz.** Ni ojos blancos ni pupilas: dos rendijas encendidas y unas cejas oscuras en V. Cuando van a atacar se abren, y ahí está el punto débil. Al caer, la miga de luz sale volando. La excepción es el bote, que lleva los ojos pintados en la proa.
8. **La tarde es morada.** Cielo nublado, violeta, con las ventanas ya encendidas. Es la luz del lobby y de las dos primeras islas.
9. **Aquí se aprovecha todo.** La gente vive de los restos de los barcos: un casco del revés es una casa, una red hace de valla y un mástil, de árbol de fiesta.
10. **Los vecinos son caricaturas.** Cabeza y manos grandes, mofletes, una nariz con carácter y ropa lisa con algo de su oficio. Nada de caras pegadas.

---

## Los Cachivaches

En el juego, **the Flotsam**: los bichos de siempre. El Tragamares mastica con la boca abierta, y cada miga de luz que se le cae despierta un trasto del puerto. Atacan y se mueven igual que antes; lo que cambió es qué son y cómo se ven.

![Niveles 1 (delante), 2 y 3 (detrás)](estilo/cachivaches-niveles-1-a-3.jpg)

De derecha a izquierda: la nasa, la bocina, el impermeable, el bote, la bota, el paraguas, la lámpara de araña y el candelabro.

| Trasto | Hace de | Su truco | Nivel 1 → 2 → 3 |
|---|---|---|---|
| **Nasa** (`cangrejo`) | Cangrejo | Persigue y pellizca con dos tenazas de hierro | Pinchpot → Mama Pinchpot, con otra encima: se parte en dos → Boompot, con un tonel y su mecha: estalla |
| **Bocina de barco** (`planta`) | Planta | Clavada en el sitio, escupe bolas de luz | Blowhard → Blowhard Trio, tres bocas → Hothead Trio, tres que queman |
| **Impermeable vacío** (`coquero`) | Mono | Guarda distancia y lanza boyas de cristal por encima de los obstáculos | Slicker → Old Slicker, más fuerte → Oil Slicker: lanza quinqués que dejan quemadura |
| **Bote de remos** (`tiburon`) | Tiburón | Ronda el barco, salta a cubierta y muerde con la proa | Rowdy → Anchorhead, con un ancla de cabeza de martillo → Ironclad, con coraza de chapa |
| **Bota vieja** (`piranha`) | Piraña | Salta a cubierta en grupo | Old Boot → Bigfoot, más grande → Hotfoot, con un petardo dentro |
| **Paraguas** (`medusa`) | Medusa | Flota en tu camino y, si lo rozas, trepa y estalla | Umbrelly → Storm Umbrelly → Cinder Umbrelly |
| **Lámpara de araña** (`arana`) | Araña | Se agacha, salta adonde ibas a estar y descansa | Candlelegs |
| **Candelabro** (`aranita`) | Araña pequeña | Las que manda La Viuda Coronada | Wicklet |
| **Cofre** (`gallina`) | Gallina | No ataca: huye al verte y va soltando monedas. Si tardas, se entierra | Chicken Chest, en todos los niveles |

**Niveles 4 a 6.** Se comportan como el 3, y el color dice en qué parte del mar estás: **ahogado** (gris azulado y verdín) en las islas 4 a 6, **chatarra** (óxido y latón) en las 7 a 9 y **medianoche** (azul marino y oro) en las 10 a 12. Sus nombres llevan delante *Drowned*, *Scrap* o *Midnight*. La lámpara de araña, que sale desde la isla 4, es Candlelegs, Brass Candlelegs y Midnight Candlelegs.

![Niveles 4 (delante), 5 y 6 (detrás)](estilo/cachivaches-niveles-4-a-6.jpg)

**Suenan a lo que son:** tablas que crujen, latón, goma mojada y un bocinazo (`AudioConfig.luau`).

**Para el móvil:** llevan de 17 a 45 piezas, porque puede haber veinte a la vez. Las menudas dejan de dibujarse de lejos (`Fine`).

**Dónde está:** el dibujo y la animación, en `client/View/Flotsam.luau`; los colores de cada nivel y los números, en `MonsterConfig.luau`. En el código conservan su nombre de cuando eran animales (`cangrejo`, `planta`...): cambiarlo tocaba medio juego sin ganar nada.

---

## Los pueblos

![Isla Brisa](estilo/isla-brisa.jpg)

**Isla Brisa** es el pueblo de la Fiesta del Faro. La plaza lleva de mástil el palo mayor de un barco, con guirnaldas; alrededor hay puestos, mesas puestas y casas de cal; y sobre un peñasco, el faro. La casa que está del revés es un barco que se hundió: se llama *Unsinkable*.

- Todas sus luces viven del faro. Cuando el Tragamares se lo traga, se apagan en cadena desde la torre hacia el mar. Lo único que queda encendido son los Cachivaches.
- Las nasas de la fiesta están vacías y a oscuras, a la vista de todos. Son las mismas que luego se levantan.

![Cangrejal](estilo/cangrejal.jpg)

**Cangrejal** es un pueblo que vivía de pescar cangrejos. Los vecinos se fueron; las nasas se quedaron, y ahora pescan ellas.

- Las casas siguen abiertas y con la luz puesta. Dentro hay notas de quienes se marcharon.
- El cofre hace de cebo en la nasa más grande de todas, en lo alto. El cartel dice que no es una trampa.
- Conserva su forma de antes: bloques, rampas, puentes, y el mismo sitio para bichos, barriles y cofre.

![Selva Rebote, Volcancito y Puerto Alegre; debajo, las islas 4, 5 y 6](estilo/islas-2-a-6.jpg)

Arriba, Selva Rebote, Volcancito y Puerto Alegre. Abajo, las islas 4, 5 y 6.

![Bahía Chatarra, Isla Compás e Isla Calambre; debajo, Isla Chistera, Isla Candil e Isla Yunque](estilo/islas-7-a-12.jpg)

Arriba, Bahía Chatarra, Isla Compás e Isla Calambre. Abajo, Isla Chistera, Isla Candil e Isla Yunque.

![El Faro Viejo](estilo/el-faro-viejo.jpg)

El Faro Viejo, con el títere colgado de sus hilos.

Son fotos de la maqueta, a plena luz: en el juego, cada una tiene su cielo. Qué cuenta cada isla está en la tabla de la [sección 3 del GDD](GDD.md#3-mundo-y-ruta).

### Cómo se hace una isla

1. **Una sola idea que quepa en una frase**, y que salga de un oficio: «un balneario con el volcán enchufado a la fontanería». Si un adorno no la cuenta, sobra.
2. **Un adorno gigante que la diga desde el barco,** sin leer nada: el pato del Volcancito, la tarta de la isla 6, el serrucho de la 10.
3. **Las casas son las de siempre.** Cambian lo que llevan en el tejado y la nota que dejó quien vivía allí.
4. **La subida a la guarida también va del tema:** tinas, regalos, teclas, colchones, naipes, faroles, yunques.
5. **Letreros de pocas palabras y en mayúsculas.** En verde azulado, lo que avisa; en vino, los nombres y el remate del chiste.
6. **El chiste nunca tapa el juego.** Se ve por dónde ir, y lo que está al rojo quema de verdad.
7. **Suelo casi llano y escalones de un piso** (14 studs): los tejados quedan a ras de las cimas, y se anda por ellos.

**Lo que pesa:** de 2200 a 2500 piezas y menos de 10 luces por isla; los puertos, unas 2900. `tools/isla.luau` las cuenta, y avisa de lo que esté mal puesto.

**Dónde está:** las piezas que se repiten (casas, puestos, faroles, rocas, puentes, redes, letreros...), en `server/World/Village.luau`, cada una con lo que cuesta. Cómo se reparten, en `server/World/Islands/Layout.luau`. Las luces que se apagan llevan la etiqueta `LuzDelPueblo` (`client/View/Lanterns.luau`).

---

## La gente

![Los vecinos](estilo/vecinos.jpg)

Delante, de izquierda a derecha: Abuela Marea, Farero Lucio, Lola, Beto, Margarita, Nube y Chuy. Detrás: Tomasa, Doña Pólvora, Doc Manguito, Tortugo, Capitana Tuerca, Pepe Pipeta y Perla.

Están en `client/View/NpcModels.luau`: para añadir a alguien basta con otra entrada. Vale a la vez para el mundo y para su retrato en los diálogos.

---

## Los jefes

![Los jefes de las islas 1 a 5](estilo/jefes-islas-1-a-5.jpg)

Los de las cinco primeras islas, a su tamaño real y con una persona al lado. De izquierda a derecha: el Capitán Tenazas, el Profe Globo, Don Espumoso, Madame Bobina y Dama Campanela, que cuelga de su cadena. Son propuestas ([pregunta 44 del GDD](GDD.md#14-preguntas-abiertas)).

Qué hace cada uno está en la [sección 7 del GDD](GDD.md#7-monstruos-y-jefe), y cómo se añade otro, en `CLAUDE.md`. Para verlos todos de cerca, ejecuta `tools/showcase.luau`.

---

## Armas, skins y auras

![Las armas](estilo/armas.jpg)

Arriba: Chispa, Pistola mejorada, Rompeolas y R15. En medio: AK-47, Rifle, Gaviota y Ballenera. Abajo: Rompemareas, Viento, Espada morada y Espada de fuego. Qué es cada una y qué hace cuando su dueño descansa está en la [sección 6 del GDD](GDD.md#6-armas).

### Cómo se hace un arma

1. **Es una cosa del puerto que, además, dispara.** Primero se decide qué es (un faro tumbado, un barrilito de ron, una ballena) y después se le busca el gatillo.
2. **Se reconoce por la silueta.** Una sola forma grande, que no tenga ninguna otra.
3. **Las que disparan brillan por una sola parte,** en ámbar: el tambor, el farol, la linterna. **Las de filo llevan dentro su elemento** (R114, propuesta): el mar, el viento, el rayo o las brasas. Esa luz recorre la hoja y tiñe lo que corta.
4. **Algo cuelga y algo se mueve:** una etiqueta, un trapo, una cadena; el tambor, la corredera, el cargador. Así nunca parece muerta en la mano.
5. **Tiene una gracia,** de 1,5 a 3 segundos, para cuando su dueño descansa: la que haría esa cosa si estuviera viva. La gaviota protesta; la ballena resopla.

![Las skins](estilo/skins.jpg)

Arriba: Pistola de Corcho, Mensaje en una Botella, El Remo y Cañón de Bolsillo. En medio: Acordeón, Pato de Hule, Langosta y Pez Espada. Abajo: Tiburón Martillo y Turno de Noche.

**Una skin** conserva el tamaño del arma, por dónde dispara y cómo se sostiene. Lo demás puede ser cualquier cosa, y mejor si es un chiste que cabe en una línea.

### Cómo se hace un poder

![Los poderes](estilo/poderes.jpg)

Arriba: la Luna violeta al salir y al partirse, y el Fénix. Abajo: el Anclazo del Rompemareas, el Trompo del hacha y el Tajo relámpago de Viento. Son propuestas (R114).

1. **Cuenta algo en tres o cuatro tiempos:** se anuncia, golpea, viaja y remata. La luna sale, la espada la parte, la rodaja vuela y revienta.
2. **Lo grande va detrás de quien lo lanza,** mire desde donde mire cada cual. Así el personaje queda recortado contra ello, y se sabe de quién es.
3. **Cada arma corta con lo suyo:** la Espada morada, con rayos; Viento, con aire; el Rompemareas, con agua y espuma; el hacha, con hielo del mar hondo; la de fuego, con llamas.
4. **No ciega a quien juega:** lo que pasa pegado a la cámara se encoge o se apaga. Y si tiñe la pantalla, con `brief` (`BossFx.wash`): así no tapa el aviso de color de un jefe, como la luz roja del Farolero.

### Cómo se hace un aura

![Las auras](estilo/auras.jpg)

Arriba, las de pago: Guardia de Noche, Abrazo del Kraken, Tormenta de Bolsillo y Marea del Tesoro. Abajo, las que se ganan: Flota de Papel, Club de Polillas y La Cadena de Davy. Las lleva Mopsy.

Hay dos clases: las que son una escena, que siguen estas reglas, y las sutiles, que van después.

1. **Es una escena, no un brillo de colores:** algo en el suelo, algo grande detrás o a los lados, y su luz. Un faro que hace la guardia, un kraken que quiere un abrazo.
2. **No tapa a quien la lleva.** Lo grande se pone al otro lado de quien mira y le hace de telón. Nada, delante de la cara.
3. **Tiene su momento,** cuando su dueño se queda quieto: asoma el kraken, el cofre lo lanza todo por los aires.
4. **Peleando no estorba:** con el primer golpe, lo alto se agacha. La propia, además, en cuanto hay un jefe despierto delante, y se recoge entera si la cámara se pega a la espalda.
5. **Las de pago llevan luz propia;** las que se ganan, no. Así se distinguen de lejos.

**Las sutiles (R116, propuesta)**

![Las auras sutiles](estilo/auras-sutiles.jpg)

Hondura, Fuego de San Telmo, Hora Dorada y Bandera Negra, en la tienda.

1. **Solo luz, ceñida al cuerpo:** ni piezas, ni nada en el suelo, ni nada más ancho que quien la lleva con los brazos abiertos, salvo algún hilo o alguna chispa.
2. **Siempre por detrás:** recorta la silueta; no la pinta.
3. **Cada una se mueve a su manera:** agujas que suben, llamas, hilos que dan vueltas, humo que ondea. Si solo cambia el color, no es otra aura.
4. **También tiene su momento,** al quedarse quieto, pero pequeño: una oleada, dos ojos que se abren.
5. **El color aguanta a pleno sol:** `LightEmission` entre 0,25 y 0,6. Con 1, contra el cielo se queda en blanco.
6. **Si la cámara se acerca mucho, se apaga** (`Energia.level`): si no, llena la pantalla.

**El número del top 10** es chapa forjada sobre una brasa, con el fuego de la hoguera del lobby. Oro, plata, cobre y, del 4 al 10, hierro.

**Lo que pesa:** un arma o una skin, de 700 a 2700 triángulos y de 4 a 12 piezas (el hacha y la Espada de fuego, unos 4300); un aura entera, de 1700 a 12 300 triángulos y de 2 a 67 dibujos, vista de cerca en PC, y una sutil, menos de 600 triángulos y de 7 a 20 dibujos ([una a una](GDD.md#11-estado-actual)); un número, de 140 a 830.

**Dónde está:** los modelos, en `blender/taller` (cómo llevarlos al juego, en [blender/README.md](../blender/README.md#el-taller-armas-skins-auras-y-números)). Cómo se mueven: las armas, en `client/View/WeaponMotion.luau`; cada aura, en su archivo de `client/View/Auras` (lo que comparten las sutiles, en `Energia.luau`); los números, en `client/View/RankView.luau`. Los tajos y los poderes, en `Slash.luau`, `Moon.luau` y `Phoenix.luau`, también en `client/View`. La luz de todo eso la dibuja `Glow.luau` con texturas que ya trae Roblox: no se sube nada.

---

## Colores

Los del mundo están en `Tones`, en `Village.luau`. Los que más se usan:

| Para qué | RGB |
|---|---|
| Cal de las paredes | 211, 197, 163 · 205, 180, 150 · 188, 194, 188 |
| Madera de las vigas | 74, 55, 47 |
| Tejado de pizarra | 62, 86, 104 |
| Piedra | 110, 124, 146 |
| Hierro | 36, 40, 47 |
| Vino · verde azulado · mostaza | 92, 34, 46 · 60, 116, 120 · 214, 172, 74 |
| Hierba · hiedra | 63, 127, 72 · 47, 94, 67 |
| **Ámbar** (ventanas · farolas · bichos) | 148, 105, 47 · 160, 108, 52 · 164, 109, 48 |
| **Brasa** (quema o estalla) | 158, 86, 34 |
| **Fuego** de la hoguera y de los números del top (base · medio · puntas) | 176, 112, 32 · 168, 80, 14 · 154, 52, 16 |

**Cuidado con lo que brilla.** `Neon` se ve casi tres veces más claro que su color. Con un ámbar «normal» como 255, 200, 90 sale amarillo limón: por eso los de la tabla parecen marrones.

**La ropa, los toldos de cerca y el hule van lisos** (`SmoothPlastic`): `Fabric` de cerca parece arpillera.

---

## Antes de dar por buena una cosa nueva

- ¿Se entiende qué es solo por la silueta, en la pantalla de un móvil?
- ¿Brilla únicamente lo que importa? ¿Del color que toca?
- ¿Está hecha de cosas que habría en un puerto?
- ¿Tiene una gracia propia, de las que se cuentan? («La casa se llama *Insumergible* y está del revés»).
- ¿Cuántas piezas lleva? Un bicho, de 17 a 45. Una casa, lo que diga su línea en `Village.luau`.
- ¿Se ha visto en el juego, con su cielo, y no solo en la vitrina?

**Qué falta por pasar a este estilo:** nada. Lo último era el primer mini jefe, un muñeco gris cuyo sitio ocupa ahora Don Espumoso (R110).

---

## Nombres: español e inglés

Los textos del juego van en inglés. Aquí, en los documentos y en el código, se siguen usando los nombres en español. Los nombres en inglés son propuestas; el Tragamares se queda igual en los dos, como marca.

**Para cambiar uno** hay que tocar su archivo y buscarlo también en `StoryConfig.luau`, por si alguien lo nombra al hablar.

**Lugares** (`RouteConfig.luau`)

| Español | Inglés | | Español | Inglés |
|---|---|---|---|---|
| Isla Brisa | Breezy Isle | | Bahía Chatarra (isla 7) | Scrap Bay |
| Cangrejal | Crabpot Cay | | Isla Compás (isla 8) | Tempo Isle |
| Selva Rebote | Bounce Jungle | | Isla Calambre (isla 9) | Jolt Isle |
| Volcancito | Lil' Volcano | | Isla Chistera (isla 10) | Top Hat Isle |
| Puerto Alegre | Jolly Harbor | | Isla Candil (isla 11) | Lantern Isle |
| Islas 4, 5 y 6 | Island 4, 5 y 6 | | Isla Yunque (isla 12) | Anvil Isle |
| Puertos 2, 3 y 4 | Port 2, 3 y 4 | | La Dentadura | The Dentures |
| La Patita Valiente (barco) | The Brave Duckling | | El Faro Viejo | The Old Lighthouse |

**Jefes** (`MonsterConfig.luau`)

| Español | Inglés | | Español | Inglés |
|---|---|---|---|---|
| El Capitán Tenazas | Cap'n Crabtree | | El Profe Globo | Coach Puffer |
| Don Espumoso | Sir Sudsworth | | Madame Bobina | Madame Bobbin |
| Dama Campanela | Dame Jellybell | | La Viuda Coronada | The Crowned Widow |
| El Inquilino | The Tenant | | El Farolero | The Lamplighter |
| Maestro Chasquido | Maestro Snap | | Forjamares | Tideforger |
| La Manta Eléctrica | The Electric Blanket | | El Tragamares | The Tragamares |
| El Gran Pulpini | The Great Octodini | | Su Piojeza | Her Lousiness |
| Piojito | Nit | | | |

**Gente** (`StoryConfig.luau`, `ShopConfig.luau` y `NpcModels.luau`)

| Español | Inglés | | Español | Inglés |
|---|---|---|---|---|
| Abuela Marea | Granny Tide | | Capitana Tuerca | Captain Sprocket |
| Farero Lucio | Keeper Lucio | | Pepe Pipeta | Pepe Pipette |
| Doña Pólvora | Lady Gunpowder | | Nube | Misty |
| Doc Manguito | Doc Mango | | Perla | Pearl |
| Tortugo | Sheldon | | Margarita | Daisy |

Chuy, Tomasa, Lola y Beto se llaman igual.

**Armas y sus poderes** (`WeaponConfig.luau`)

| Español | Inglés | Poder | Inglés |
|---|---|---|---|
| Chispa | Spark | Abanico | Fan the Hammer |
| Pistola mejorada | Upgraded Pistol | Ráfaga | Burst |
| Rompeolas | Breakwater | Salto de pólvora | Powder Jump |
| R15 | R15 | Ráfaga certera | Tight Burst |
| Gaviota | Seagull | Pato bomba | Duck Bomb |
| Rompemareas | Tidebreaker | Anclazo | Anchor Slam |
| AK-47 | AK-47 | Culatazo | Stock Bash |
| Rifle | Rifle | Tiro perforante | Piercing Shot |
| Hacha | Axe | Trompo | Spinning Top |
| Viento | Gale | Tajo relámpago | Lightning Slash |
| Ballenera | Whaler | Gancho | Grapple |
| Espada morada | Purple Sword | Luna violeta | Violet Moon |
| Espada de fuego | Fire Sword | Fénix | Phoenix |

**Auras y skins** (`CosmeticConfig.luau`)

| Aura | Inglés | | Skin | Inglés |
|---|---|---|---|---|
| Guardia de Noche | Night Watch | | Pato de Hule (Gaviota) | Rubber Duck |
| Abrazo del Kraken | Kraken's Hug | | Cañón de Bolsillo (Chispa) | Pocket Cannon |
| Tormenta de Bolsillo | Pocket Storm | | Acordeón (Rompeolas) | Squeezebox |
| Marea del Tesoro | Treasure Tide | | Langosta (AK-47) | Lobster Roll |
| Hondura | Deep End | | Pez Espada (Rifle) | Swordfish |
| Fuego de San Telmo | St. Elmo's Fire | | Tiburón Martillo (Hacha) | Hammerhead |
| Hora Dorada | Golden Hour | | Pistola de Corcho (Chispa) | Popgun |
| Bandera Negra | Black Flag | | Mensaje en una Botella (Pistola mejorada) | Message in a Bottle |
| Flota de Papel | Paper Fleet | | El Remo (Viento) | Oar Else |
| Club de Polillas | Moth Club | | Turno de Noche (R15) | Night Shift |
| La Cadena de Davy | Davy's Chain | | | |

Mopsy es la fregona que enseña las auras en la tienda. Su nombre no se lee en el juego.

**Tiendas y objetos** (`ShopConfig.luau`, `ItemConfig.luau` y `TrophyConfig.luau`)

| Español | Inglés | | Español | Inglés |
|---|---|---|---|---|
| Armería El Cañón Feliz | The Happy Cannon | | Poción roja, verde, dorada | Red, Green, Golden Potion |
| Enfermería Manguito | Doc Mango's Clinic | | Coco fresco | Fresh Coconut |
| Chalecos Caparazón | Hard Shell Vests | | Barril | Barrel |
| Astillero La Tuerca | Sprocket's Shipyard | | Chaleco de corcho, coral, escamas | Cork, Coral, Scale Vest |
| Gasolinera Glu-Glu | Glug-Glug Fuel | | Corona, de rubíes, roja | Crown, Ruby Crown, Red Crown |
| Torreta automática | Auto Turret | | Motor turbo | Turbo Engine |
| Púas de la borda | Rail Spikes | | Tanque grande | Big Tank |
| Minas de popa | Stern Mines | | Circuito del Delfín | Dolphin Circuit |

**Botones** (`client/Ui/Actions.luau` y `Hud.luau`): atacar, *Attack* · poder, *Power* · recargar, *Reload* · deslizar, *Slide* · bucear, *Dive* · curarse, *Heal* · nudos, *knots*. *Dash* y *Turbo* no cambian.

**Palabras que se repiten:** tripulación, *crew* · viaje, *voyage* · timón, *helm* · caldera, *boiler* · vida, *life* · naufragio, *shipwreck* · hilos, *threads* · por radio, *(on the radio)* · los Cachivaches, *the Flotsam* · recompensas, *rewards* · taquilla, *locker* · lo que se enseña sobre la cabeza, *show off*. A quien maneja los hilos se le oye como *???* hasta que se deja ver.
