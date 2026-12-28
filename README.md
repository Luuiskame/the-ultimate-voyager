# The Ultimate Voyager

Juego cooperativo de Roblox: hasta 6 tripulantes buscan a un villano gigante mar adentro.
Hecho con [Rojo](https://rojo.space/docs) 7.8.1 y Luau en modo `--!strict`.

- **Qué es el juego y qué falta por decidir:** [docs/GDD.md](docs/GDD.md)
- **Cómo poner tus propios modelos:** [assets/README.md](assets/README.md)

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

**Empezar en cualquier isla:** antes de dar a Play, selecciona `Workspace` y añádele en Propiedades un atributo de texto, `EmpezarEn`, con el nombre de la parada: `Volcancito`, `Puerto Alegre`... También vale su número, del 1 al 18. Te saltas el lobby y el viaje: apareces en su muelle, con el barco amarrado. Para la batalla contra el Tragamares, empieza en `Puerto 4` y navega hacia la flecha; para la pelea con Su Piojeza, en `El Faro Viejo`. Bórralo para volver a empezar en el lobby. En el juego publicado no hace nada.

**Ver los modelos sin jugar:** pega [tools/showcase.luau](tools/showcase.luau) en la barra de comandos de Studio (`Ctrl+9`) y ejecútalo (`Ctrl+Enter`). Pone en fila a todos los jefes, a su tamaño real y junto a una persona. Los bichos que enseña (y, en los jefes nuevos, su postura y su aspecto) se eligen al principio del archivo.

**Medir la dificultad con el robot:** [tools/robot.js](tools/robot.js) crea un lugar aparte donde un robot juega solo y cuenta en la consola lo que ha medido.

```bash
node tools/robot.js viuda --abrir        # pelea con un jefe: cuánto dura, cuánta vida quita y cuántas veces te tumba
node tools/robot.js jefes --abrir        # todos los jefes seguidos: para ver si cada uno cuesta más que el anterior
node tools/robot.js tragamares --abrir   # la batalla del mar, llevando el timón
node tools/robot.js armas --abrir        # daño por segundo de cada arma
```

Con `--abrir` se abre en Studio; solo falta pulsar **Play**. Ese lugar lleva el robot dentro: no publiques el juego desde él. Se puede elegir la habilidad del robot, el arma y cuántas veces pelea: está explicado al principio del archivo. Sirve también con los jefes que se añadan. Es una referencia para comparar: no sustituye a probar con gente.

**Panel de pruebas:** dentro de Studio, pulsa `P` para saltar a cualquier isla, darte monedas, armas o curaciones, llenar el tanque, probarte las coronas, sumar victorias, llenar o vaciar la tabla del lobby o hacerte inmortal. No existe en el juego publicado.

**Modo dueño:** quien publica el juego lo tiene todo gratis y desde el principio, y en Studio lo tiene quien lo prueba. Para jugar como lo hará todo el mundo (dificultad, precios), apágalo en el panel de pruebas.

**Regalar armas:** quien publica el juego (en Studio, quien lo prueba) tiene un botón con un regalo, o la tecla `G`, para darle un arma a cualquiera de su mismo servidor: para siempre, por un tiempo o por una partida. Si lo pruebas en Studio a solas, apaga antes el modo dueño: con él ya las llevas casi todas. En el archivo local no se guarda: el regalo dura hasta que paras la partida.

**En móvil:** es donde está casi todo el público, así que prueba ahí cada cambio. En Studio, el [Device Simulator](https://create.roblox.com/docs/studio/device-simulator) (la barra que hay encima de la vista 3D) imita la pantalla y los controles de un teléfono. Si no te sale, actívalo en **File → Beta Features → New Device Simulator**. No imita lo rápido que es el teléfono: para eso hace falta uno de verdad.

**Controles:** `H` los muestra dentro del juego (en mando, cruceta arriba; en táctil, el botón `?`).

## Lobby y viajes

El lobby es un servidor público. Al zarpar, cada tripulación pasa a un **servidor reservado** solo para ella, donde nadie más puede entrar; al terminar, vuelve al lobby. Lo lleva `Services/Travel.luau`, y el juego arranca distinto según dónde esté:

| Dónde | Qué se construye |
|---|---|
| Servidor público | Solo el lobby |
| Servidor reservado | Solo la ruta, para una tripulación |
| Archivo local de Studio | Las dos cosas juntas. Roblox no deja viajar entre servidores desde ahí, así que sale un grupo cada vez |

**Para ensayar el servidor de una tripulación sin publicar:** antes de dar a Play, pon en `Workspace` el atributo `EnsayoViaje` (número) con cuántas personas son. El juego arranca directamente como ese mar. Bórralo al terminar.

## Al publicar el juego

Nada de esto está hecho todavía: hay que tener el juego publicado para poder crearlo.

1. **Viajes aparte:** no hay que activar nada. El máximo de jugadores por servidor vale a la vez para el lobby y para los viajes, así que tiene que ser 6 o más. Compruébalo con dos grupos zarpando a la vez.
2. **Armas de pago:** crea 11 pases de 800 Robux, uno por arma (Creator Hub → Monetization → Passes), y pega sus ID en `PASSES`, en `LobbyShopConfig.luau`. Con 0, el arma se enseña pero no se vende.
3. **Victorias, coronas y Salón de la Fama:** no hay que activar nada. Se guardan solas en los almacenes `Ranking`, `Primeros` y `Jefes`, cada persona en su clave `User_<UserId>`. En Studio van a otros que acaban en `_Pruebas`, para no ensuciar la tabla de verdad.
   - A quienes pasaron el juego antes de que se contara, apúntalos en `Pioneers`, en `HallConfig.luau`, con su UserId y la fecha.
   - Las insignias son opcionales: si quieres que la corona salga también en el perfil de quien juega, créalas y pega sus ID en `Badge`, en `TrophyConfig.luau`.
   - La plantilla de borrado del punto 4 hay que registrarla también para estos tres almacenes.
4. **Regalos de armas:** no hay que activar nada. Se guardan solos en el almacén de datos `Regalos`, cada persona en su clave `User_<UserId>`. Para probar en Studio que se guardan, abre el juego publicado y activa **Enable Studio Access to API Services** (Experience Settings → Security), pero ten en cuenta que entonces escribe en los datos de verdad. Si Roblox te pide borrar los datos de alguien, están en esa clave; lo hace solo si registras la plantilla `User_{UserId}` en Creator Hub → Data Stores Manager → RTBF Deletion.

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
| `src/server/World` | Construye lobby, islas, ciudad y barco por código. Las piezas que se repiten están en `Kit.luau`; cada isla, en su archivo de `Islands` |
| `src/client` | Cámara, dibujos, efectos, sonido e interfaz |
| `assets` | Modelos propios que sustituyen a los genéricos |
| `tools` | Ayudas para programar: buscar errores, ver los modelos y medir la dificultad |

### Dónde se cambia cada cosa

| Quiero... | Toco... |
|---|---|
| Ajustar un arma, un bicho, un precio o la velocidad | El archivo que toque en `src/shared/Config` |
| Cambiar diálogos u objetivos | `StoryConfig.luau` |
| Cambiar lo que cura, cuánto cabe en la bolsa o qué curación sueltan más los bichos | `ItemConfig.luau` (`Chance` es lo último) |
| Cambiar el precio de un arma o en qué ciudad se vende | `Price` y `Checkpoint`, en `WeaponConfig.luau`. Antes, mira la regla de precios del GDD (sección 9) |
| Cambiar lo que dan los cofres de las islas | `Chest`, en `RouteConfig.luau`. `Ammo` es qué parte de una caja de munición recibe cada arma |
| Cambiar cuánta gente sale en la tabla de victorias o cada cuánto se pone al día, o apuntar a quien pasó el juego antes de que se contara | `HallConfig.luau` |
| Cambiar el lobby | Los edificios, en Blender (`blender/README.md`): de ahí sale `World/LobbyModel.rbxm`, que no se edita a mano. Letreros, luces, tripulaciones, tiro y circuito, en `World/LobbyMap.luau` |
| Cambiar los tableros y las fichas del lobby | `client/View/HallView.luau` (top 10, top 50, primeros y estatuas) y `client/View/ShopView.luau` (fichas de las armas) |
| Cambiar las coronas | `TrophyConfig.luau`, y su dibujo en `client/View/CrownView.luau` |
| Cambiar cuánto puede durar un regalo temporal, o lo que dice el aviso | `Spans` y `message`, en `GiftConfig.luau` |
| Cambiar cómo se ve una moneda, una poción o lo que venden las tiendas | `shared/LootModels.luau`: vale para el suelo, la bolsa y las tiendas |
| Cambiar cómo se ve un personaje | `client/View/NpcModels.luau`: vale para el mundo y para su retrato |
| Cambiar cómo se ve un bicho | `client/View/MonsterModels.luau` |
| Cambiar cómo se ve o se mueve un jefe | De la isla 7 en adelante, su archivo en `client/View/Bosses`. El cuerpo del Tragamares, `client/View/Beast.luau` |
| Cambiar cómo pelea un jefe | De la isla 7 en adelante, sus números y sus frases en `BossConfig.luau`, y su guion en `server/Services/Monsters/Bosses` |
| Cambiar los secuaces de un jefe: cuáles, cuántos y cada cuánto | `Minions`, en `BossConfig.luau`. Acuden solos; su guion solo dice cuándo dejar en paz a la gente (`b.Still`). Los piojitos del Tragamares y las marionetas de Su Piojeza, en `Lice` y `Theatre` |
| Cambiar el nombre de un jefe | `Name`, en `MonsterConfig.luau`. Si lo nombra alguien por radio, también en `StoryConfig.luau` |
| Cambiar las curaciones de la pelea final | `Supplies`, en `BossConfig.luau` (`piojeza`): qué le toca a cada persona en cada tramo |
| Cambiar los cañones de la batalla del mar | `Cannon`, en `BoatConfig.luau` |
| Cambiar una música o un sonido | `AudioConfig.luau`. Solo valen los de la biblioteca de Roblox o los que subas tú |
| Hacer el juego más fácil o más difícil | `Tiers`, en `MonsterConfig.luau`. La vida de todos los jefes a la vez, en `BossHealth`, ahí mismo. La pelea con La Viuda Coronada, en `Widow`, también ahí; las demás, en `BossConfig.luau` |
| Cambiar lo que hay dentro de las casas o lo que sueltan los bichos | `HouseLoot` y `Pickups`, en `GameConfig.luau` |
| Cambiar cuántos bichos salen en el mar | `Encounters`, en `RouteConfig.luau` |
| Cambiar dónde se nubla el cielo y cuánto, o la luz de cada jefe | `Gloom`, en `RouteConfig.luau`, y `client/View/SkyView.luau` |
| Dibujar otro icono para un botón | `client/Ui/Icons.luau` |
| Mover o agrandar un botón del móvil | `Buttons`, en `client/Ui/Thumbs.luau`: se mide desde el botón de saltar. Un botón nuevo se escucha con `Controllers/Fingers.luau`, nunca con `InputBegan`: así no se pulsa al pasar el dedo por encima |
| Cambiar cómo se nada, o el salto con el que se sale del agua | `Swim` y `SwimLeap`, en `MovementConfig.luau` |
| Añadir un arma | `WeaponConfig.luau` (también en `Order`) y su dibujo en `client/View/WeaponModels.luau`. Sale sola en la armería de su puerto, en la tienda del lobby y en el panel de regalos; para venderla por Robux, su pase va en `PASSES`, en `LobbyShopConfig.luau`. Un poder que no exista todavía se programa en `Simulation/WeaponSim.luau` y `Services/Combat.luau` |
| Dar nombre y aspecto al mini jefe | `Name` en `MonsterConfig.luau` (`minijefe`) y un modelo `assets/Monstruos/minijefe.rbxm` |
| Activar un accesorio de arma | `UpgradeConfig.luau` (`Available = true`) y venderlo en `ShopConfig.luau`. Falta programar la compra (`Kind = "Attachment"`) en `Services/Shop.luau` |
| Añadir una isla | Una entrada en `RouteConfig.luau` y su archivo en `World/Islands` (o un modelo en `assets/Islas`) |
| Añadir otra ciudad | Una entrada en `RouteConfig.luau` con `Kind = "City"` y su `Checkpoint`, y una línea en `World/Islands/init.luau`: `Puerto2`, `Puerto3` y `Puerto4` usan el mismo archivo que `PuertoAlegre`. Las tiendas venden solas lo de su puerto |
| Añadir un bicho | `MonsterConfig.luau`, su modelo en `MonsterModels.luau` y, si actúa distinto, `Monsters/Behaviors.luau` |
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

Cuatro detalles que costó encontrar:

- El barco se predice a la fuerza durante el viaje (`predictBoat` en `Simulation/init.luau`). En automático, Roblox tarda cerca de un minuto en empezar a predecirlo y mientras tanto va a tirones.
- Con pasaje, el timón se apunta y se obedece 0,2 segundos después (`Helm`, en `Simulation/BoatSim.luau`). Cada pantalla adelanta el barco esas décimas, y del timón de otra persona no puede saber nada en ese rato: sin la cola, cada giro acababa en un tirón.
- El grupo de colisión `Boat` no choca con `Default`. Un rayo que deba tocar el barco tiene que usar `CollisionGroup = "Players"`.
- En `Lighting`, dentro de `default.project.json`, van juntos `Technology`, `Brightness` y `ColorGrading`. Si falta alguno, Studio convierte la luz por su cuenta al abrir el archivo, y el juego se ve más claro o más oscuro según esté conectado a Rojo o no.

## Antes de dar algo por bueno

```bash
node tools/check.js
rojo build -o "the ultimate voyager.rbxlx"
```

`check.js` busca errores de tipos, avisos y fallos de formato (estos se arreglan con `stylua src`). Para los tipos hace falta la extensión *Luau Language Server* de VS Code. Claude Code lo ejecuta solo antes de cada Play, y no lo deja arrancar si hay errores de tipos.

Y una partida corta en Studio con la consola a la vista.
