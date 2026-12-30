# Modelos propios

Casi todo lo que ves en el juego se construye con piezas simples por código. Para sustituir algo, guarda aquí tu modelo con el nombre correcto: el juego lo usará solo, sin tocar código.

**Las armas, las skins, las auras y los números del top ya son modelos.** Salen de Blender ([blender/taller](../blender/README.md#el-taller-armas-skins-auras-y-números)). Si borras un arma, vuelve la que dibuja el código.

**Cómo se hace**

1. En Studio, agrupa tu modelo en un único `Model`.
2. Clic derecho sobre él → guardar en archivo (`.rbxm`).
3. Ponle al archivo el nombre de la tabla y déjalo en su carpeta. Manda el nombre del **archivo**, no el del modelo.
4. `rojo build -o "the ultimate voyager.rbxlx"` y a probar. Si ya tienes Studio abierto y conectado a Rojo, no hace falta: pulsa **Disconnect** y **Connect** en su plugin.
5. Si sigues viendo el genérico, mira la consola: `[Modelos]` te dice cuál no tiene `PrimaryPart`.

| Carpeta | Nombre del archivo |
|---|---|
| `Monstruos` | `cangrejo`, `planta`, `coquero`, `tiburon`, `piranha`, `medusa`, `arana`, `aranita`, `gallina`, `tela`, `pescador`, `entrenador`, `banista`, `costurera`, `diva`, `viuda`, `inquilino`, `chasquido`, `manta`, `pulpini`, `farolero`, `forjamares`, `piojeza`, `piojito`, `reycangrejo`, `muneco`. Los nueve primeros son los Cachivaches y tienen nombre de animal: qué es cada uno está en la [guía de estilo](../docs/estilo.md#los-cachivaches) |
| `Armas` | `revolver`, `pistola`, `trabuco`, `r15`, `metralleta`, `ak47`, `rifle`, `arponera`, `ancla`, `sable`, `espada`, `espadafuego`, `hacha`. Todas tienen ya su modelo; el del hacha es un boceto. Sustituye el que quieras |
| `Skins` | Los `Id` de las skins, en `src/shared/Config/CosmeticConfig.luau`. Siguen las reglas de su arma |
| `Auras` | Las piezas de cada aura, y `maniqui` (la fregona de la tienda). El origen, en el centro de la pieza; el del maniquí, en el suelo |
| `Golpes` | `luna` y `fenix`: lo que sale con el poder de la Espada morada y el de la Espada de fuego |
| `Numeros` | `0` a `9` y `llama`, para el puesto del top 10 |
| `Jefe` | `Tragamares` |
| `Barco` | `Barco` |
| `Islas` | `IslaBrisa`, `Cangrejal`, `SelvaRebote`, `Volcancito`, `PuertoAlegre`, `Isla4` a `Isla12`, `Puerto2`, `Puerto3`, `Puerto4`. La última, `FaroViejo`, no se puede sustituir: la batalla final depende de lo que hay en ella |

En todos los casos, **el frente mira hacia -Z**.

## Monstruos

- Necesitan `PrimaryPart`.
- El pivote va a ras de suelo, en el centro.
- Hazlo del tamaño del nivel 1: el juego lo agranda en los niveles 2 y 3. La Viuda Coronada (`viuda`) se multiplica por 1,8 y el Rey Cangrejo, por 2,7.
- `aranita` es el candelabro con patas que manda La Viuda Coronada, y `tela`, la telaraña que envuelve a quien atrapa.
- Se mueve como un bloque. Las animaciones de patas y boca de los genéricos son por código y no se aplican a tu modelo, y sus colores no cambian con el nivel ni con el acto. En los jefes se nota mucho: Chasquido no abriría la pinza ni El Farolero la boca. Para ellos, mejor retocar su dibujo en `src/client/View/Bosses`.
- El punto débil para golpes críticos solo existe en los genéricos.

## Armas

- Necesitan `PrimaryPart` en la empuñadura.
- `Attachment` opcionales: `Boca` (por donde dispara), `ManoIzquierda`, y `Filo0` y `Filo1` (estela de las armas cuerpo a cuerpo).
- En la arponera, la pieza llamada `Arpon` solo se ve cuando está cargada.
- Las piezas llamadas `Brillo` laten con luz propia, como el filo de la espada morada.
- **Para que algo se mueva** (el tambor, un ala, un trapo que cuelga), la pieza lleva el nombre de su hueso, y en la empuñadura va un `Attachment` llamado `Hueso_` más ese nombre, en el punto por el que gira. Los que el juego sabe mover están en `BONES` y `HANGING`, en `src/client/View/WeaponMotion.luau`: `Tambor`, `Corredera`, `Cerrojo`, `Cargador`, `AlaI`, `AlaD`, `Cola`... Los demás se quedan quietos.
- Para el hacha, el objetivo es un solo mesh con un material y entre 2000 y 3000 triángulos. El boceto actual tiene unos 4200.

## Jefe

- Necesita `PrimaryPart` y unos 100 studs de largo.
- Las piezas llamadas `Panza` brillan cuando se traga la luz.

## Barco

- Pivote en el centro del casco, 1,4 studs sobre el agua.
- Tu modelo pone todo lo que se ve y se pisa. El juego añade lo que se usa: timón, pasarelas y púas.
- Respeta estas medidas o cámbialas en `src/shared/Config/BoatConfig.luau`: casco de 44 × 130, de un solo nivel, con la cubierta 3 studs por encima del pivote. Si cambias el ancho o el largo, revisa los muelles en `RouteConfig.luau`.
- Deja la borda abierta a media eslora, a los dos lados: por ahí salen las pasarelas.
- Quien conduce, la caldera y las torretas van en los puntos de `BoatConfig.luau`.

Hijos directos opcionales:

| Nombre | Qué es | Qué hace el juego con él |
|---|---|---|
| `Timon` | `Model` | Lo gira. Si falta, pone el suyo, con su silla |
| `Tubo` | `Model` | Lo vuelve transparente al conducir, para que no tape la vista |
| `Chimenea` | Pieza | Echa humo, y también se vuelve transparente al conducir |
| `Fuego` | Pieza | Se apaga sin combustible |
| `HeliceIzquierda` y `HeliceDerecha` | `Model` | Giran al navegar |

Cualquier elemento de interfaz llamado `Aguja`, esté donde esté, marca el combustible.

## Islas

- No usan `PrimaryPart`. Se colocan tal cual, así que constrúyelas en sus coordenadas reales, con el agua en Y = 0. El centro de cada una está en `src/shared/Config/RouteConfig.luau`.
- Caben en el radio que tiene cada una en ese mismo archivo (200 a 300 studs).
- Traen su propio suelo hecho con piezas o mallas. El terreno esculpido de Studio no se guarda dentro de un `Model`.
- El muelle lo pone el juego, salvo que incluyas algo llamado `Muelle`. El barco mide 44 × 130 y se arrima de costado: tiene que caber.
- Los barriles, el cofre y los bichos se colocan solos sobre el suelo, en los puntos de `RouteConfig.luau`. Para eso solo cuentan las piezas con `CanCollide` activado.
- Los bichos suben rampas y escalones de hasta 4 studs, y entran en las casas. Las puertas de las nuestras miden 10 de ancho.
- Donde quieras botín como el de las casas, pon una pieza llamada `Botin` apoyada en el suelo, invisible y sin colisión. Las que estén en el mismo `Model` cuentan como una casa: la primera da siempre monedas y las demás, algo al azar o nada.

Piezas que el juego busca por su nombre:

| Isla | Imprescindible | Opcional |
|---|---|---|
| `IslaBrisa` | `Campana`, `LuzFaro` y `Aparicion` (una o varias) | `Plaza` (donde se levantan las nasas del comienzo). Las piezas con la etiqueta `LuzDelPueblo` se apagan cuando el Tragamares se traga la luz |
| `PuertoAlegre`, `Puerto2`, `Puerto3` y `Puerto4` (el barco entra por un canal en medio y amarra dentro) | `Aparicion` (una o varias) | `Mostrador_armeria`, `Mostrador_enfermeria`, `Mostrador_blindajes`, `Mostrador_astillero`, `Mostrador_gasolinera` |

Si falta algo imprescindible, la consola te dice qué y se usa la isla genérica. Un mostrador que no pongas es una tienda que no habrá.

**Las islas 7 a 12 llevan a su jefe dentro.** Pelea en un suelo llano y redondo, en el punto que marca su línea de `Monsters` en `RouteConfig.luau`. Deja ahí un llano de unos 70 studs de radio y lo que su pelea necesita, en el sitio y con el tamaño que dice `BossConfig.luau`: los mástiles de la isla 9 (`Masts`), las rocas de la 11 (`Rocks`) y el yunque de la 12 (`Anvil`).

Para que vaya bien en móvil, usa pocos detalles y repite objetos cambiando color, tamaño y giro. La silueta que se ve de lejos la crea el juego a partir de las piezas más grandes de tu modelo.
