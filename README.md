# The Ultimate Voyager

Juego cooperativo de Roblox: hasta 6 tripulantes buscan a un villano gigante mar adentro.
Hecho con [Rojo](https://rojo.space/docs) 7.8.1 y Luau en modo `--!strict`.

- **Qué es el juego y qué falta por decidir:** [docs/GDD.md](docs/GDD.md)
- **Cómo poner tus propios modelos:** [assets/README.md](assets/README.md)

## Probarlo

```bash
rojo build -o "the ultimate voyager.rbxlx"
```

Abre ese archivo en Roblox Studio y pulsa **Play**. Usa siempre el archivo construido, no una plantilla vacía: ahí van también los ajustes del `Workspace` que el juego necesita.

Para ver tus cambios de código sin reconstruir, deja abierto ese lugar y ejecuta `rojo serve`, conectándote con el plugin de Rojo. Si cambias `default.project.json`, reinicia `rojo serve`.

El archivo `.rbxlx` se vuelve a generar con cada `rojo build`: lo que construyas a mano dentro de él se pierde. Guarda tus modelos en `assets/`.

**Panel de pruebas:** dentro de Studio, pulsa `P` para saltar a cualquier isla, darte monedas, armas o curaciones, llenar el tanque, probarte las coronas o hacerte inmortal. No existe en el juego publicado.

**Modo dueño:** quien publica el juego lo tiene todo gratis y desde el principio, y en Studio lo tiene quien lo prueba. Para jugar como lo hará todo el mundo (dificultad, precios), apágalo en el panel de pruebas.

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
3. **Coronas:** crea dos insignias y pega sus ID en `Badge`, en `TrophyConfig.luau`. Falta quien las entregue: cuando exista el final, `Trophies.award(player, "Gold")` o `"Red"`.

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

### Dónde se cambia cada cosa

| Quiero... | Toco... |
|---|---|
| Ajustar un arma, un bicho, un precio o la velocidad | El archivo que toque en `src/shared/Config` |
| Cambiar diálogos u objetivos | `StoryConfig.luau` |
| Cambiar lo que cura o cuánto cabe en la bolsa | `ItemConfig.luau` |
| Cambiar el precio de un arma o en qué ciudad se vende | `Price` y `Checkpoint`, en `WeaponConfig.luau` |
| Cambiar lo que dan los cofres de las islas | `Chest`, en `RouteConfig.luau` |
| Cambiar cómo se ve una moneda, una poción o lo que venden las tiendas | `shared/LootModels.luau`: vale para el suelo, la bolsa y las tiendas |
| Cambiar cómo se ve un personaje | `client/View/NpcModels.luau`: vale para el mundo y para su retrato |
| Hacer el juego más fácil o más difícil | `Tiers`, en `MonsterConfig.luau` |
| Cambiar lo que hay dentro de las casas | `HouseLoot`, en `GameConfig.luau` |
| Cambiar cuántos bichos salen en el mar | `Encounters`, en `RouteConfig.luau` |
| Dibujar otro icono para un botón | `client/Ui/Icons.luau` |
| Añadir un arma | `WeaponConfig.luau` (también en `Order`) y su dibujo en `client/View/WeaponModels.luau`. Sale sola en la armería de su puerto y en la tienda del lobby; para venderla por Robux, su pase va en `PASSES`, en `LobbyShopConfig.luau`. Un poder que no exista todavía se programa en `Simulation/WeaponSim.luau` y `Services/Combat.luau` |
| Dar nombre y aspecto al mini jefe | `Name` en `MonsterConfig.luau` (`minijefe`) y un modelo `assets/Monstruos/minijefe.rbxm` |
| Activar un accesorio de arma | `UpgradeConfig.luau` (`Available = true`) y venderlo en `ShopConfig.luau`. Falta programar la compra (`Kind = "Attachment"`) en `Services/Shop.luau` |
| Añadir una isla | Una entrada en `RouteConfig.luau` y su archivo en `World/Islands` (o un modelo en `assets/Islas`) |
| Añadir un bicho | `MonsterConfig.luau`, su modelo en `MonsterModels.luau` y, si actúa distinto, `Monsters/Behaviors.luau` |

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

Dos detalles que costó encontrar:

- El barco se predice a la fuerza durante el viaje (`predictBoat` en `Simulation/init.luau`). En automático, Roblox tarda cerca de un minuto en empezar a predecirlo y mientras tanto va a tirones.
- El grupo de colisión `Boat` no choca con `Default`. Un rayo que deba tocar el barco tiene que usar `CollisionGroup = "Players"`.

## Antes de dar algo por bueno

```bash
stylua src
selene src
rojo build -o "the ultimate voyager.rbxlx"
```

Y una partida corta en Studio con la consola a la vista.
