# The Ultimate Voyager: notas para quien programe

Juego cooperativo de Roblox hecho con Rojo y Luau `--!strict`. Antes de tocar nada, mira:

- `docs/GDD.md`: el diseño. Manda sobre cualquier idea tuya, y lo que está sin decidir está en la sección 14.
- `docs/estilo.md`: el aspecto, con sus reglas, sus colores y sus fotos. Léelo antes de dibujar un bicho, un vecino, una isla, un arma o un aura. También dice cómo se llama cada cosa en el juego, que está en inglés.
- `README.md`: cómo está organizado el código, dónde se cambia cada cosa y sus reglas técnicas.
- `assets/README.md`: cómo tiene que ser un modelo propio.
- `docs/estadisticas.md`: qué apunta el juego sobre dónde se va la gente (`server/Services/Logbook.luau`) y cómo se lee. Mírala antes de decidir qué isla mejorar.
- `docs/miniaturas.md`: solo para las miniaturas de la página del juego. Qué exige Roblox, con qué criterio están hechas y cómo hacer más.

## Probar rápido

1. **Conecta Studio a Rojo.** Con `rojo serve` en marcha y el plugin conectado, guardar un archivo de `src` ya lo lleva a Studio: no hace falta construir, cerrar ni reabrir. Sin conectar, Play usa código viejo.
2. **Haz la tanda entera** y pásale `node tools/check.js` (tipos, avisos y formato, unos 3 segundos). Claude Code lo lanza solo antes de cada Play y no lo deja arrancar si hay errores de tipos.
3. **Empieza donde te interesa.** En modo edición, `workspace:SetAttribute("EmpezarEn", "Volcancito")`: Play arranca de pie en ese muelle, sin lobby ni viaje. Para la batalla contra el Tragamares, `Puerto4` y rumbo a la flecha; para Su Piojeza, `FaroViejo`. Al terminar, ponlo a `nil`.
4. **Una isla se ve sin dar a Play:** `workspace:SetAttribute("VerIsla", "Isla7")` y ejecuta `tools/isla.luau`, que también avisa de lo mal puesto. Al terminar, con `""`: si no, el terreno se guarda en el lugar.

**La trampa de Rojo:** en vivo se pierde el `PrimaryPart` de cualquier modelo de `assets` que añadas o cambies, y el de todos si tocas `default.project.json`. El juego usa entonces el genérico y lo avisa en la consola con `[Modelos]`. Se arregla con **Disconnect** y **Connect** (y **Accept**, si pregunta).

## Reglas de quien dirige

- Se habla en español: la conversación, los documentos y los comentarios del código. **Lo que se lee al jugar va en inglés** desde el 2026-12-28, también los nombres. Los avisos de la consola siguen en español.
- Móvil primero: casi todo el público juega con el dedo. Cada cosa nueva se piensa y se prueba ahí.
- El diseño lo decide quien dirige. No inventes jefes, nombres ni islas: propón y espera.
- Los jefes importan más que las islas, cuyos detalles y personajes pueden cambiar. Todas llevan ya el mismo diseño (R87): bloques, casas con botín y la estética del lobby. Cómo se hace una, en `docs/estilo.md`.
- Los conceptos y las animaciones de los jefes le gustan como están: no los rehagas si no lo pide.
- Los nombres e ideas de las islas 7 a 12, sus jefes, los de las islas 1 a 5 y Su Piojeza son propuestas: se inventaron porque lo pidió para esos encargos. También lo son los Cachivaches, el Cofre Gallina, los carteles, todos los nombres en inglés, lo que cuenta cada isla y sus letreros, las frases de los hilos, los detalles de las vidas, las auras y skins con sus precios, y lo que toca en cada recompensa (preguntas 36 y 39 a 47 del GDD).
- **Las armas no se guardan** de un viaje a otro: solo las que cuestan Robux y las que regala quien creó el juego. Las de las recompensas son prestadas, para un viaje. Las balas son infinitas: no añadas munición.
- No publiques el juego ni subas nada a Roblox (mallas, imágenes, animaciones, pases) sin que lo pida.
- Commit y push, solo cuando los pida. El repositorio es público: `docs/referencias/lobby-escala-muelle.png` y `lobby-escala-plaza.png` enseñan nombres de otros jugadores y se quedan fuera, así que nada de `git add -A`.
- Suele tener su Studio conectado, y lo que guardas en `src` le llega al momento: no ensayes fallos ahí. También edita `docs/GDD.md` a la vez que tú, con el agente `ideas`: reléelo antes de tocarlo.

## Armas, skins y auras

Qué es cada una lo dicen las secciones 6 y 9 del GDD.

- **Modelos:** en `blender/taller`, una función por modelo. Se traen al juego con `tools/modelos.js`, sin subir nada a Roblox (pasos, en `blender/README.md`). El hacha es el modelo de quien dirige.
- **Cómo se mueven:** las armas, en `client/View/WeaponMotion.luau`; cada aura, en su archivo de `client/View/Auras`; los tajos y los poderes de las de filo, en `Slash.luau`, `Moon.luau` y `Phoenix.luau`. En algo pegado a un personaje, nunca cambies el `C0` de un `Weld` en cada cuadro: usa `Make.joint` (por qué, en las reglas técnicas del `README.md`).
- **Daño:** entre un puerto y el siguiente se tiene que notar (R98). Si tocas `WeaponConfig`, van a la vez la vida de bichos y jefes (`Tiers`, en `MonsterConfig`), las torretas y trampas (`ShopConfig`) y los cañones (`Cannon`, en `BoatConfig`). Para medirlo, el muñeco (`node tools/robot.js armas`) y, como mucho, un jefe: así lo pidió quien dirige.
- **Las auras y las skins solo cambian el aspecto.** Cuáles hay, en `CosmeticConfig`; con qué se ganan, en `RewardConfig`; quién tiene cada una y cómo se guarda, en `server/Services/Lockers.luau`. Lo más vistoso se vende: no lo regales en las recompensas.

## Villanos y jefes

Cómo es cada uno lo dice la sección 7 del GDD. Dónde vive lo que ya existe:

| | Dibujo y animación | Qué hace | Números y frases |
|---|---|---|---|
| Los de las islas 1 a 5 y 7 a 12, el Tragamares en su batalla, Su Piojeza y sus marionetas | Un archivo por jefe en `client/View/Bosses` | Su guion, en `server/Services/Monsters/Bosses` | `BossConfig`. Vida, daño y tamaño, en `MonsterConfig` |
| La Viuda Coronada | `builders.viuda`, en `client/View/MonsterModels.luau`, y `animate.Widow`, en `client/View/MonsterView.luau` | `think.Widow`, en `server/Services/Monsters/Behaviors.luau` | `MonsterConfig.Widow` |
| Los bichos de siempre: los Cachivaches | `client/View/Flotsam.luau`: el dibujo de cada uno y cómo se mueve | `Behaviors.luau` | `MonsterConfig`. Los colores de cada nivel, en `Variants` |

Los Cachivaches conservan en el código su nombre de animal: `cangrejo` es la nasa; `planta`, la bocina; `coquero`, el impermeable; `tiburon`, el bote; `piranha`, la bota; `medusa`, el paraguas; `arana`, la lámpara de araña; `aranita`, el candelabro, y `gallina`, el Cofre Gallina, que no pelea: huye (`Runaway`, en `MonsterConfig`).

El cuerpo del Tragamares es uno solo, `client/View/Beast.luau`. Lo usan su batalla y las escenas de la historia: estas las dibuja `client/View/BossView.luau` y las dirige `server/Services/Boss.luau`.

- **Verlos sin jugar:** ejecuta `tools/showcase.luau` en modo edición. Los pone a su tamaño real junto a una persona y dice cuánto miden y cuántas piezas llevan. Tras cada cambio, ejecútalo otra vez.
- **Medir lo difícil que es:** `node tools/robot.js viuda` crea un lugar aparte con un robot que pelea solo; se abre en Studio, se da a Play y los resultados salen en la consola (`[Robot]`). Con `jefes` pelea con todos seguidos (para ver si cada uno cuesta más que el anterior), con `tragamares` lleva el timón y con `armas` mide el daño de cada arma. Las opciones están al principio de `tools/robot.js`. Dos peleas iguales pueden salir muy distintas: compara medias.
- **Jefe nuevo:** copia uno que se le parezca (`Forjamares` pelea en el suelo; `Manta` vuela).
  1. Su especie en `MonsterConfig.Species`, con `boss({ ... })` y un `Behavior` nuevo, que va también en `MonsterConfig.Bosses`.
  2. Sus números y sus frases en `BossConfig`.
  3. Su dibujo: un archivo en `client/View/Bosses` y una línea en `FILES` (`init.luau`). Con esto ya sale en la vitrina. Su `Face` dice dónde tiene la cara: la usan los diálogos, los carteles y la marca que lleva hasta él.
  4. Su guion: un archivo en `server/Services/Monsters/Bosses` y una línea en `PLANS` (`init.luau`).
  5. En `RouteConfig`, entre los `Monsters` de su isla, con `Boss = true` y, si su suelo no es lo más alto que hay ahí, su altura en `Y`. Con eso, el cofre de la isla pide vencerlo, y salen su cartel, su cara en los tablones del barco y la marca. El robot ya sabe pelear con él.
  6. En `StoryConfig`: lo que dice al caer (`Cae:` y su especie) y de qué se le acusa en el cartel (`Crimes`).
- **Guion:** se escribe de corrido, con lo que ofrece `Monsters/Fight.luau`. `b:wait`, `b:leap` o `b:expose` esperan; `b:circle`, `b:line`, `b:ring` o `b:wave` avisan y golpean por su cuenta. Si falla, la consola lo dice con `[Jefes]` y lo intenta otra vez. Un aviso de menos de 0,6 segundos casi nadie lo esquiva en un móvil.
- **El borde (R109):** nadie le hace daño desde fuera de su corro, y a quien se queda ahí lo meten dentro unos hilos (`Monsters/Ring.luau`). El corro llega 12 studs más allá de `Arena`; si el suelo llano de su guarida acaba en otro sitio, dilo con `Ring`, en `BossConfig`. Subirse a más de 13 studs también es estar fuera. Un jefe que no pelea en un sitio fijo lleva `Open = true` en su plan, como el Tragamares.
- **Efectos propios:** `b:own("Nombre", ...)` llama a `Own.Nombre` en su dibujo. Si avisa de un golpe de una forma nueva, enséñasela al robot en `readOwn` (o en `read`, si es un mensaje nuevo de `MonsterEvent`), en `tools/robot/jugador.client.luau`: si no, no la esquivará.
- **Medidas:** miran hacia -Z, con el origen a ras de suelo, y se dibujan a tamaño 1: los agranda el `Scale` de su variante. El Tragamares va a tamaño real y con el origen en el centro del cuerpo.
- **Estilo:** bloques y cuñas con textura (`Slate`, `Fabric`, `Leather`), colores apagados y pocas piezas: hoy, los Cachivaches llevan de 17 a 45; los demás bichos, de 18 a 52, y los jefes, de 46 a 78. `Neon` sale mucho más claro que su color: elige tonos oscuros.
- **Huesos:** cada pieza va pegada a un hueso, y la animación los mueve por su nombre. Si rehaces el dibujo, conserva los nombres o esa parte dejará de moverse.
- **Un modelo de `assets` se mueve como un bloque.** El Tragamares perdería la mandíbula, las aletas y la cola, y los demás jefes, casi toda su gracia.
- **Golpes:** no miran el dibujo, sino una esfera (`Radius` y `Height`, en `MonsterConfig`) y sus puntos débiles (`k.Puppet.Weak`, una lista: con `Poses`, uno solo cuenta en esas poses, como la barriga de La Viuda Coronada; con `Bone`, sigue a ese hueso). A los muy grandes, como el Tragamares, se les da en varias esferas (`k.Puppet.Body`). Si cambia el tamaño, ajústalos. `k.Puppet.Height` dice a qué altura va el cartel de vida.
- **Panza:** las piezas del Tragamares con ese nombre brillan cuando se traga la luz del faro. El código les pone color y material, también apagadas.
- **Hilos:** cuentan que a él lo manejan (R88). En la pelea los dibuja `Beast.threads`: al cambiar de tramo y, desde el segundo, antes de cada ataque (`Tug`). En las dos escenas, cuando se traga la luz y cuando se le parten, `client/View/BossView.luau`. La segunda va a compás con su diálogo: si cambias los tiempos (`Scene`, en `BossConfig.tragamares`), ajusta también `StoryConfig`.
- **Secuaces:** desde la isla 7, `Minions`, en `BossConfig`. Los del Tragamares caen sobre la cubierta cuando tose: `Spill`, ahí mismo, y su guion los da de alta con `b:enlist`.
- **Si caen todos,** el jefe espera a quien pueda volver (`Patience`, en `ReviveConfig`): su guion no tiene que hacer nada.
- **Su isla:** lo que su pelea necesita (losas, mástiles, rocas) se coloca con las medidas de `BossConfig`, que leen a la vez la isla y el guion.
- **Luz y música:** el ambiente que se nota al acercarse a un jefe está en `client/View/SkyView.luau`; su tema, en `Music`, en `BossConfig`. Los sonidos de la biblioteca suenan unos mucho más fuerte que otros: iguálalos con `Volume` y quítales el silencio del principio con `Start`.
- **Retrato:** todos salen con su propio modelo en los diálogos, los carteles y la marca (`client/Ui/Portrait.luau`). Compruébalo si les cambias la cabeza: el encuadre es su `Face`.
