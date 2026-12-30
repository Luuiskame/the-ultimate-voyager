# The Ultimate Voyager

Juego cooperativo de Roblox: hasta 6 tripulantes buscan a un villano gigante mar adentro.
Hecho con [Rojo](https://rojo.space/docs) 7.8.1 y Luau en modo `--!strict`.

- **Qué es el juego y qué falta por decidir:** [docs/GDD.md](docs/GDD.md)
- **Qué aspecto tiene todo, y cómo se llama cada cosa en inglés:** [docs/estilo.md](docs/estilo.md)
- **Cómo poner tus propios modelos:** [assets/README.md](assets/README.md)
- **Dónde deja de jugar la gente, y cómo verlo:** [docs/estadisticas.md](docs/estadisticas.md)

## Probarlo

```bash
rojo build -o "the ultimate voyager.rbxlx"
rojo serve
```

1. Abre en Roblox Studio ese archivo, o el juego ya publicado. Nunca una plantilla vacía: le faltarían los ajustes del `Workspace` que el juego necesita.
2. En el plugin de Rojo, pulsa **Connect** (y **Accept**, si pregunta). Desde ese momento, cada archivo de `src` que guardes llega solo a Studio, sin volver a construir ni a abrir.
3. Pulsa **Play**.

**Si añades o cambias un modelo de `assets`, o tocas `default.project.json`,** pulsa después **Disconnect** y otra vez **Connect**. En vivo, Rojo pierde el `PrimaryPart` de los modelos y el juego enseña los genéricos; la consola lo avisa con `[Modelos]`.

El archivo `.rbxlx` se vuelve a generar con cada `rojo build`: lo que construyas a mano dentro de él se pierde. Guarda tus modelos en `assets/`.

**Empezar en cualquier isla:** antes de dar a Play, selecciona `Workspace` y añádele en Propiedades un atributo de texto, `EmpezarEn`, con el `Id` que tiene la parada en `RouteConfig.luau`: `Volcancito`, `PuertoAlegre`, `Isla7`... También vale su número, del 1 al 18. Te saltas el lobby y el viaje: apareces en su muelle, con el barco amarrado. Para la batalla contra el Tragamares, empieza en `Puerto4` y navega hacia la flecha; para la pelea con Su Piojeza, en `FaroViejo`. Bórralo para volver a empezar en el lobby. En el juego publicado no hace nada.

**Ver los modelos sin jugar:** pega [tools/showcase.luau](tools/showcase.luau) en la barra de comandos de Studio (`Ctrl+9`) y ejecútalo (`Ctrl+Enter`). Pone en fila a todos los jefes, a su tamaño real y junto a una persona. Los bichos que enseña (y, en los jefes nuevos, su postura y su aspecto) se eligen al principio del archivo.

**Ver una isla sin jugar:** en modo edición, ponle a `Workspace` el atributo de texto `VerIsla` con el `Id` de la isla y ejecuta [tools/isla.luau](tools/isla.luau) de la misma manera. La levanta en su sitio, cuenta sus piezas y avisa de lo que esté mal puesto: puertas tapadas, casas en cuesta, bichos que no saldrían... Tras cada cambio, ejecútalo otra vez. Con `VerIsla` vacío se quita: hazlo antes de guardar o publicar.

**Medir la dificultad con el robot:** [tools/robot.js](tools/robot.js) crea un lugar aparte donde un robot juega solo y cuenta en la consola lo que ha medido.

```bash
node tools/robot.js viuda --abrir        # pelea con un jefe: cuánto dura, cuánta vida quita y cuántas veces te tumba
node tools/robot.js jefes --abrir        # todos los jefes seguidos: para ver si cada uno cuesta más que el anterior
node tools/robot.js tragamares --abrir   # la batalla del mar, llevando el timón
node tools/robot.js armas --abrir        # daño por segundo de cada arma
```

Con `--abrir` se abre en Studio; solo falta pulsar **Play**. Ese lugar lleva el robot dentro: no publiques el juego desde él. Se puede elegir la habilidad del robot, el arma y cuántas veces pelea: está explicado al principio del archivo. Sirve también con los jefes que se añadan. Es una referencia para comparar: no sustituye a probar con gente.

**Panel de pruebas:** dentro de Studio, pulsa `P` para saltar a cualquier isla, darte monedas, armas o curaciones, llenar el tanque, perder una vida, probarte las coronas o un puesto en llamas, sumar victorias, llenar o vaciar la tabla del lobby, adelantar un día o una hora las recompensas, llenar la taquilla de auras y skins o hacerte inmortal. No existe en el juego publicado.

**Modo dueño:** quien publica el juego tiene en cada viaje todas las armas y lo tiene todo gratis; en Studio, lo tiene quien lo prueba. En el lobby empieza con la pistola, como todo el mundo: las demás se toman en la zona de tiro. Para jugar como lo hará todo el mundo (dificultad, precios), apágalo en el panel de pruebas.

**Regalar armas:** quien publica el juego (en Studio, quien lo prueba) tiene un botón con un regalo, o la tecla `G`, para darle un arma a cualquiera de su mismo servidor: para siempre, por un tiempo o por una partida. Si lo pruebas en Studio a solas, apaga antes el modo dueño: con él, en el viaje ya las llevas casi todas. En el archivo local no se guarda: el regalo dura hasta que paras la partida.

**Recompensas, auras y skins:** en el lobby, el botón *Rewards* (o `B`). Para no esperar a mañana, el panel de pruebas adelanta un día o una hora y llena la taquilla. En el archivo local no se guarda nada: dura hasta que paras la partida. En la tienda, dentro de Studio, todo se prueba gratis.

**Las vidas:** cada persona tiene 2 para todo el viaje, y en grupos de 4 o más, 1. No se recuperan: al quedarse sin ninguna, cada vuelta se paga y, si no vuelve nadie en 30 segundos, el viaje acaba. Se prueban con **Lose a life**, en el panel de pruebas: la primera vez se vuelve solo; desde la segunda sale la tarjeta. En la fiesta del comienzo no se gastan. En Studio vuelves gratis, como quien publica el juego. Con el modo dueño apagado sale el precio y se abre la ventana de Roblox: es una compra de prueba y no cobra.

**En móvil:** es donde está casi todo el público, así que prueba ahí cada cambio. En Studio, el [Device Simulator](https://create.roblox.com/docs/studio/device-simulator) (la barra que hay encima de la vista 3D) imita la pantalla y los controles de un teléfono. Si no te sale, actívalo en **File → Beta Features → New Device Simulator**. No imita lo rápido que es el teléfono: para eso hace falta uno de verdad.

**Controles:** `H` los muestra dentro del juego (en mando, cruceta arriba; en táctil, el botón `?`).

## Lobby y viajes

El lobby es un servidor público. Al zarpar, cada tripulación pasa a un **servidor reservado** solo para ella, donde nadie más puede entrar; al terminar, vuelve al lobby. Lo lleva `Services/Travel.luau`, y el juego arranca distinto según dónde esté:

| Dónde | Qué se construye |
|---|---|
| Servidor público | Solo el lobby |
| Servidor reservado | Solo la ruta, para una tripulación |
| Servidor privado al que llega alguien sin tripulación: la *preview* de los *early testers* | El lobby, además de la ruta, que ya había empezado a construirse |
| Archivo local de Studio | Las dos cosas juntas. Roblox no deja viajar entre servidores desde ahí, así que sale un grupo cada vez |

**Para ensayar el servidor de una tripulación sin publicar:** antes de dar a Play, pon en `Workspace` el atributo `EnsayoViaje` (número) con cuántas personas son. El juego arranca directamente como ese mar. Bórralo al terminar.

## Al publicar el juego

Lo que hay que hacer en Roblox. Los puntos 2 y 3 están hechos.

1. **Viajes aparte:** no hay que activar nada. El máximo de jugadores por servidor vale a la vez para el lobby y para los viajes, así que tiene que ser 6 o más. Compruébalo con dos grupos zarpando a la vez.
2. **Armas, auras y skins de pago:** hecho. Los 25 pases están a la venta, y sus ID, en `LobbyShopConfig.luau` (armas) y `CosmeticConfig.luau` (auras y skins). La lista, y cómo añadir otro, en [docs/pases.md](docs/pases.md).
   - El precio que se cobra es el del pase, y se puede cambiar sin publicar otra vez: la tienda enseña el que haya en Roblox, y *Coming soon* si no está a la venta. El `Robux` del código solo sale hasta que Roblox contesta.
   - Roblox da por comprados todos los pases a quien creó el juego, así que `LobbyShop` no se los cuenta. Los precios los ve cualquier otra cuenta o, en Studio, la tuya con el modo dueño apagado (panel `P`).
3. **Volver por 52 Robux:** hecho. El *Developer Product* se llama *Revive* y su ID está en `Product`, en `ReviveConfig.luau`. El precio se cambia en Creator Hub → Monetization → Developer Products: el juego enseña el que haya ahí, sin publicar otra vez. Con `Product` a 0 deja de venderse, y quien se queda sin vidas solo puede mirar hasta que acabe el viaje. Quien publica el juego levanta a cualquiera gratis en los dos casos.
4. **Victorias, coronas y Salón de la Fama:** no hay que activar nada. Se guardan solas en los almacenes `Ranking`, `Primeros` y `Jefes`, cada persona en su clave `User_<UserId>`. En Studio van a otros que acaban en `_Pruebas`, para no ensuciar la tabla de verdad.
   - A quienes pasaron el juego antes de que se contara, apúntalos en `Pioneers`, en `HallConfig.luau`, con su UserId y la fecha.
   - Las insignias son opcionales: si quieres que la corona salga también en el perfil de quien juega, créalas y pega sus ID en `Badge`, en `TrophyConfig.luau`.
   - La plantilla de borrado del punto 5 hay que registrarla también para estos tres almacenes y para el del punto 7.
5. **Regalos de armas:** no hay que activar nada. Se guardan solos en el almacén de datos `Regalos`, cada persona en su clave `User_<UserId>`. Para probar en Studio que se guardan, abre el juego publicado y activa **Enable Studio Access to API Services** (Experience Settings → Security), pero ten en cuenta que entonces escribe en los datos de verdad. Si Roblox te pide borrar los datos de alguien, están en esa clave; lo hace solo si registras la plantilla `User_{UserId}` en Creator Hub → Data Stores Manager → RTBF Deletion.
6. **Idioma:** los textos están en inglés. En el Creator Dashboard, en tu juego → **Audience → Localization → Languages**, comprueba que **Source Language** sea *English*. De fábrica es el idioma de tu cuenta, y Roblox traduce el juego dando por hecho que está escrito en ese ([su guía](https://create.roblox.com/docs/en-us/production/localization#set-source-language)). Para que también salga en español, añádelo en **Supported Languages**: lo traduce una máquina, y se puede corregir a mano.
7. **Recompensas, auras y skins:** no hay que activar nada. Lo que cada quien ha ganado, lo que lleva puesto, lo que ha jugado y qué enseña sobre la cabeza se guarda solo en el almacén `Taquilla`, en su clave `User_<UserId>` (en Studio, en `Taquilla_Pruebas`).
8. **Estadísticas:** no hay que activar nada. El juego apunta hasta dónde llega cada quien y dónde lo deja. Cómo leerlo, en [docs/estadisticas.md](docs/estadisticas.md).

## Agentes para conversar

```bash
claude --agent ideas    # charlar ideas y mejoras; anota lo acordado en docs/GDD.md
claude --agent dudas    # preguntar cómo funciona algo; solo lee y explica
```

Cada comando abre una conversación directa con ese agente. Desde una sesión normal también puedes llamarlos con `@agent-ideas` o `@agent-dudas`, pero así responden una sola vez, sin ida y vuelta.

## Cómo está organizado

| Carpeta | Qué hay |
|---|---|
| `src/shared/Config` | Todos los números y textos: armas, bichos, ruta, tiendas, movilidad, historia, sonido |
| `src/shared/Simulation` | Movimiento, barco y armas. El mismo código corre en el servidor y en cada cliente |
| `src/shared/WeaponStats.luau` | Única puerta a los números de un arma: base + nivel + accesorios |
| `src/server/Services` | Reglas: viaje, tripulaciones, monstruos, daño, botín, tiendas |
| `src/server/World` | Construye lobby, islas, ciudad y barco por código. Las piezas que se repiten están en `Kit.luau` y, las que siguen la guía de estilo, en `Village.luau`; cada isla, en su archivo de `Islands` |
| `src/client` | Cámara, dibujos, efectos, sonido e interfaz |
| `assets` | Modelos: los que sustituyen a los genéricos y los que salen del taller (armas, skins, auras y números) |
| `blender` | El lobby y, en `blender/taller`, las armas, las skins, las auras y los números del top |
| `tools` | Ayudas para programar: buscar errores, ver los modelos y las islas, medir la dificultad y traer al juego lo modelado en Blender |

### Dónde se cambia cada cosa

| Quiero... | Toco... |
|---|---|
| Ajustar un arma, un bicho, un precio o la velocidad | El archivo que toque en `src/shared/Config` |
| Cambiar diálogos u objetivos | `StoryConfig.luau` |
| Cambiar un nombre o un texto | Todo lo que se lee al jugar está en inglés. Los nombres, en `Name`, en su archivo de `Config`; las palabras de un panel o un botón, en su archivo de `client/Ui`. La lista de nombres en los dos idiomas está en [docs/estilo.md](docs/estilo.md) |
| Cambiar lo que cura, lo que se tarda o cuánto cabe en la bolsa | `ItemConfig.luau`: `Heal` es lo que cura; `Use`, los segundos que se tarda en tomar; `Over`, en cuántos hace efecto, y `Chance`, cuánto sale en los bichos |
| Cambiar cuántas vidas hay, lo que cuesta volver o lo que se espera antes de acabar el viaje | `ReviveConfig.luau`. La tarjeta que sale, en `client/Ui/ReviveUi.luau` |
| Cambiar el precio de un arma o en qué ciudad se vende | `Price` y `Checkpoint`, en `WeaponConfig.luau`. Antes, mira la regla de precios del GDD (sección 9) |
| Cambiar lo que dan los cofres de las islas | `Chest`, en `RouteConfig.luau` |
| Cambiar cuánta gente sale en la tabla de victorias o cada cuánto se pone al día, o apuntar a quien pasó el juego antes de que se contara | `HallConfig.luau` |
| Cambiar el lobby | Los edificios, en Blender (`blender/README.md`): de ahí sale `World/LobbyModel.rbxm`, que no se edita a mano. Letreros, luces, tripulaciones, tiro y circuito, en `World/LobbyMap.luau` |
| Cambiar los tableros y las fichas del lobby | `client/View/HallView.luau` (top 10, top 50, primeros y estatuas) y `client/View/ShopView.luau` (fichas de las armas) |
| Cambiar las coronas | `TrophyConfig.luau`, y su dibujo en `client/View/CrownView.luau` |
| Cambiar el número en llamas del top 10 | `client/View/RankView.luau`: tamaño, colores y lenguas de fuego de cada puesto. Las cifras, en `blender/taller/numeros.py` |
| Cambiar qué se enseña sobre la cabeza, o entre qué se elige | `shared/Locker.luau` (`above` y `SHOWS`). El botón de los ajustes, en `client/Ui/HelpUi.luau` |
| Cambiar las recompensas por día o por tiempo de juego | `RewardConfig.luau`. El panel, en `client/Ui/RewardUi.luau`; quién cobra y cómo se guarda, en `Services/Lockers.luau` |
| Cambiar el nombre, el texto o el pase de un aura o una skin | `CosmeticConfig.luau` |
| Cambiar lo que cuesta en Robux un arma, un aura o una skin | En su pase, en Creator Hub → Monetization → Passes. Se nota al volver a entrar, sin publicar otra vez |
| Cambiar cómo se mueve un aura | Su archivo en `client/View/Auras`. Lo que comparten todas, en `Kit.luau`, ahí mismo; lo de las sutiles, que son solo luz, en `Energia.luau`. Cuántas se ven a la vez y desde dónde, en `client/View/AuraView.luau` |
| Cambiar cómo se ven los tajos y los poderes de las armas de filo | `client/View/Slash.luau` (`Styles`, los colores de cada arma), `Moon.luau` (la Luna violeta) y `Phoenix.luau` (el Fénix). A quién dan, cuánto y cada cuánto no está ahí, sino en `WeaponConfig.luau` |
| Dibujar una luz: un halo, un rayo, una mancha en el suelo | `client/View/Glow.luau`: usa las texturas que ya trae Roblox |
| Cambiar cómo se ve un arma, una skin o una pieza de un aura | Su función en `blender/taller`, y traerla al juego ([blender/README.md](blender/README.md#el-taller-armas-skins-auras-y-números)) |
| Cambiar lo que hace un arma en reposo, o cómo se mueven sus piezas | `client/View/WeaponMotion.luau`: `TRICKS` son las gracias; `BONES`, las piezas; `HANGING`, lo que cuelga |
| Cambiar los nombres del lobby o las marcas de los compañeros | `client/View/NameView.luau` y `client/Ui/MateUi.luau`. Los colores de cada tripulante, en `client/Ui/CrewColors.luau` |
| Cambiar cuánto puede durar un regalo temporal, o lo que dice el aviso | `Spans` y `message`, en `GiftConfig.luau` |
| Cambiar cómo se ve una moneda, una poción o lo que venden las tiendas | `shared/LootModels.luau`: vale para el suelo, la bolsa y las tiendas |
| Cambiar cómo se ve un personaje | `client/View/NpcModels.luau`: vale para el mundo y para su retrato |
| Cambiar cómo se ve un bicho de los de siempre (los Cachivaches) | `client/View/Flotsam.luau`. Sus colores en cada nivel, en `Variants`, en `MonsterConfig.luau` |
| Cambiar cómo se ve La Viuda Coronada o los secuaces | `client/View/MonsterModels.luau` |
| Cambiar una isla | Su archivo en `World/Islands`: arriba, la lista de bloques, rampas, puentes, casas y letreros (`PLAN`), que coloca `Layout.luau`; debajo, lo que es solo suyo. Las piezas que comparten todas, en `World/Village.luau`. Los cuatro puertos son `PuertoAlegre.luau` |
| Cambiar cómo se apagan las luces del pueblo | `client/View/Lanterns.luau` |
| Cambiar cómo se ve o se mueve un jefe | Su archivo en `client/View/Bosses`, menos La Viuda Coronada (más arriba). El cuerpo del Tragamares, `client/View/Beast.luau` |
| Cambiar cómo pelea un jefe | Sus números y sus frases en `BossConfig.luau`, y su guion en `server/Services/Monsters/Bosses`. Los de La Viuda Coronada, en `Widow`, en `MonsterConfig.luau`, y `think.Widow`, en `Monsters/Behaviors.luau` |
| Cambiar hasta dónde se pelea con un jefe, o qué le pasa a quien se queda fuera | Para todos, `Ring`, en `MonsterConfig.luau`; para uno, su `Ring`, en `BossConfig.luau`. Las reglas están en `server/Services/Monsters/Ring.luau`; la raya del suelo y los hilos, en `client/View/RingView.luau` |
| Cambiar los carteles de «se busca», los tablones del barco o la marca que lleva hasta un jefe | De qué se acusa a cada uno, `Crimes`, en `StoryConfig.luau`. Cómo se ven, `client/View/PosterView.luau` y, la marca, `client/Ui/HuntUi.luau`. Dónde van, `wanted`, en `World/Islands/Common.luau`, y `boards`, en `World/BoatModel.luau` |
| Cambiar lo que dice un jefe al caer | `Cae:` y su especie, en `StoryConfig.luau` |
| Cambiar cuánto sale el Cofre Gallina y lo que da | `Runaway`, en `MonsterConfig.luau`. Su vida, en `gallina`, ahí mismo |
| Cambiar los secuaces de un jefe: cuáles, cuántos y cada cuánto | `Minions`, en `BossConfig.luau`. Acuden solos; su guion solo dice cuándo dejar en paz a la gente (`b.Still`). Los que tose el Tragamares, en `Spill`; sus piojitos y las marionetas de Su Piojeza, en `Lice` y `Theatre` |
| Cambiar los hilos dorados o el rastro de luz hasta Su Piojeza | Cuándo tiran, en `Tug` y `Scene`, en `BossConfig.luau` (`tragamares`). El rastro lo dibuja `client/View/TrailView.luau`; en tierra pasa por los puntos de `refs.Trail`, en `World/Islands/FaroViejo.luau` |
| Cambiar el nombre de un jefe | `Name`, en `MonsterConfig.luau`. Si lo nombra alguien por radio, también en `StoryConfig.luau` |
| Cambiar las curaciones de la pelea final | `Supplies`, en `BossConfig.luau` (`piojeza`): qué le toca a cada persona en cada tramo |
| Cambiar los cañones de la batalla del mar | `Cannon`, en `BoatConfig.luau` |
| Cambiar una música o un sonido | `AudioConfig.luau`. Solo valen los de la biblioteca de Roblox o los que subas tú |
| Hacer el juego más fácil o más difícil | `Tiers`, en `MonsterConfig.luau`. La vida de todos los jefes a la vez, en `BossHealth`, ahí mismo. La pelea con La Viuda Coronada, en `Widow`, también ahí; las demás, en `BossConfig.luau` |
| Cambiar lo que hay dentro de las casas o lo que sueltan los bichos | `HouseLoot` y `Pickups`, en `GameConfig.luau` |
| Cambiar cuántos bichos salen en el mar | `Encounters`, en `RouteConfig.luau` |
| Cambiar dónde se nubla el cielo y cuánto, o la luz de cada jefe | `Gloom`, en `RouteConfig.luau`, y `client/View/SkyView.luau` |
| Cambiar lo que se apunta en las estadísticas | `server/Services/Logbook.luau`. Qué es cada apunte, en [docs/estadisticas.md](docs/estadisticas.md) |
| Dibujar otro icono para un botón | `client/Ui/Icons.luau` |
| Mover o agrandar un botón del móvil | `Buttons`, en `client/Ui/Thumbs.luau`: se mide desde el botón de saltar. Un botón nuevo se escucha con `Controllers/Fingers.luau`, nunca con `InputBegan`: así no se pulsa al pasar el dedo por encima |
| Cambiar cómo se nada, o el salto con el que se sale del agua | `Swim` y `SwimLeap`, en `MovementConfig.luau` |
| Añadir un arma | `WeaponConfig.luau` (también en `Order`) y su dibujo en `client/View/WeaponModels.luau`. Si tiene modelo en `assets/Armas`, se usa ese. Sale sola en la armería de su puerto, en la tienda y la zona de tiro del lobby y en el panel de regalos; para venderla por Robux, una línea en `SALE`, en `LobbyShopConfig.luau`, con su pase y su precio. Un poder que no exista todavía se programa en `Simulation/WeaponSim.luau` y `Services/Combat.luau` |
| Añadir una skin | Su modelo en `blender/taller/skins.py` (`arma_loquesea`), con los mismos puntos que el arma; traerlo al juego, y una línea en `CosmeticConfig.luau` con ese nombre. Si se gana, en `RewardConfig.luau`. Sale sola en la tienda y en la taquilla |
| Añadir un aura | Sus piezas en `blender/taller/auras.py`; un archivo en `client/View/Auras`, que diga cómo se mueven, y una línea con su `Id` en `init.luau`, ahí mismo; lo que ocupa, en `SHOTS`, en `client/Ui/CosmeticIcon.luau`, y una línea en `CosmeticConfig.luau`. Una sutil no lleva piezas: parte de `Energia.luau`, y en las fichas la pinta `client/Ui/EnergyIcon.luau`. El sitio donde se enseña en la tienda, en `World/LobbyMap.luau` |
| Activar un accesorio de arma | `UpgradeConfig.luau` (`Available = true`) y venderlo en `ShopConfig.luau`. Falta programar la compra (`Kind = "Attachment"`) en `Services/Shop.luau` |
| Añadir una isla | Una entrada en `RouteConfig.luau` y su archivo en `World/Islands` (o un modelo en `assets/Islas`). Las estadísticas la cuentan solas, pero los pasos de detrás cambian de número |
| Añadir otra ciudad | Una entrada en `RouteConfig.luau` con `Kind = "City"` y su `Checkpoint`, y una línea en `World/Islands/init.luau`: `Puerto2`, `Puerto3` y `Puerto4` usan el mismo archivo que `PuertoAlegre`. Las tiendas venden solas lo de su puerto |
| Añadir un bicho | `MonsterConfig.luau`, su dibujo en `client/View/Flotsam.luau` y, si actúa distinto, `Monsters/Behaviors.luau`. Antes, mira la lista del final de [docs/estilo.md](docs/estilo.md) |
| Añadir un jefe | Los pasos están en [CLAUDE.md](CLAUDE.md), en "Jefe nuevo" |

## Reglas técnicas

El juego usa **Server Authority** (`Workspace.AuthorityMode = Server`): el servidor manda y cada cliente predice su propio movimiento, el barco y sus disparos. Por eso responde al instante y no se puede hacer trampa con la velocidad. A cambio, el código de `src/shared/Simulation` tiene reglas estrictas:

- **El estado va en atributos** de instancias predichas (el `HumanoidRootPart` y el casco del barco), nunca en variables de Luau. Máximo 64 por instancia y 50 caracteres por texto.
- **La entrada llega solo por `InputAction`**, no por eventos de teclado ni `RemoteEvent`.
- **El tiempo es `time()`**, que está sincronizado. Nada de `os.clock()` ni `math.random()`.
- **Dentro de un paso no se puede esperar**, ni crear o destruir cosas, ni hacer daño, ni sonar.
- **Daño, muertes, monstruos y botín** ocurren fuera de la simulación, en `src/server/Services`.
- **Lo vistoso** lo hace el cliente aparte, leyendo los atributos.

**Mundo grande en móvil.** Cada jugador solo tiene cargado lo que hay a 1024 studs (ajustes `Streaming` de `default.project.json`; el teléfono puede cargar menos si le falta memoria). Por eso:

- El código del cliente no puede dar por hecho que una pieza lejana existe: lo de `Workspace` aparece y desaparece. Si necesitas una posición, mándala desde el servidor.
- Las islas que no están cargadas se ven como siluetas. Se generan solas (`World/FarModel.luau` las crea y `View/FarView.luau` las enseña), también para los modelos que pongas en `assets/Islas`.

Siete detalles que costó encontrar:

- El barco se predice a la fuerza durante el viaje (`predictBoat` en `Simulation/init.luau`). En automático, Roblox tarda cerca de un minuto en empezar a predecirlo y mientras tanto va a tirones.
- Con pasaje, el timón se apunta y se obedece 0,2 segundos después (`Helm`, en `Simulation/BoatSim.luau`). Cada pantalla adelanta el barco esas décimas, y del timón de otra persona no puede saber nada en ese rato: sin la cola, cada giro acababa en un tirón.
- En el cliente, **nunca se cambia el `C0` de un `Weld` en cada cuadro** en algo pegado a un personaje (el arma, la comida). Roblox rehace el cuerpo entero cada vez y, en el agua, la predicción cree que está fuera: sale y entra sin parar, salpicando. Se usa un `Motor6D` y se mueve con `Transform` (`Make.joint`).
- El barco no choca con quien está dentro de su casco, y se metía encima de quien nadaba. `surface`, en `Simulation/MovementSim.luau`, saca a la cubierta a quien acabe ahí. Si cambias la forma del casco, su medio ancho a cada altura lo da `SimWorld.beamAt`.
- Un `ViewportFrame` no se dibuja en un `SurfaceGui` que cuelga del mundo. El `SurfaceGui` va en `PlayerGui`, con la pieza en `Adornee` (`client/View/PosterView.luau`).
- El grupo de colisión `Boat` no choca con `Default`. Un rayo que deba tocar el barco tiene que usar `CollisionGroup = "Players"`.
- En `Lighting`, dentro de `default.project.json`, van juntos `Technology`, `Brightness` y `ColorGrading`. Si falta alguno, Studio convierte la luz por su cuenta al abrir el archivo, y el juego se ve más claro o más oscuro según esté conectado a Rojo o no.

## Antes de dar algo por bueno

```bash
node tools/check.js
rojo build -o "the ultimate voyager.rbxlx"
```

`check.js` busca errores de tipos, avisos y fallos de formato (estos se arreglan con `stylua src`). Para los tipos hace falta la extensión *Luau Language Server* de VS Code. Claude Code lo ejecuta solo antes de cada Play, y no lo deja arrancar si hay errores de tipos.

Y una partida corta en Studio con la consola a la vista.
