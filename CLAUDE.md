# The Ultimate Voyager: notas para quien programe

Juego cooperativo de Roblox hecho con Rojo y Luau `--!strict`. Antes de tocar nada, mira:

- `docs/GDD.md`: el diseño. Manda sobre cualquier idea tuya, y lo que está sin decidir está en la sección 14.
- `README.md`: cómo está organizado el código, dónde se cambia cada cosa y sus reglas técnicas.
- `assets/README.md`: cómo tiene que ser un modelo propio.
- `docs/miniaturas.md`: solo para las miniaturas de la página del juego. Qué exige Roblox, seis escenas propuestas y cómo fotografiarlas.

## Probar rápido

1. **Conecta Studio a Rojo.** Con `rojo serve` en marcha y el plugin conectado, guardar un archivo de `src` ya lo lleva a Studio: no hace falta construir, cerrar ni reabrir. Sin conectar, Play usa código viejo.
2. **Haz la tanda entera** y pásale `node tools/check.js` (tipos, avisos y formato, unos 3 segundos). Claude Code lo lanza solo antes de cada Play y no lo deja arrancar si hay errores de tipos.
3. **Empieza donde te interesa.** En modo edición, `workspace:SetAttribute("EmpezarEn", "Volcancito")`: Play arranca de pie en ese muelle, sin lobby ni viaje. Para la batalla contra el Tragamares, `Puerto4` y rumbo a la flecha; para Su Piojeza, `FaroViejo`. Al terminar, ponlo a `nil`.

**La trampa de Rojo:** en vivo se pierde el `PrimaryPart` de cualquier modelo de `assets` que añadas o cambies, y el de todos si tocas `default.project.json`. El juego usa entonces el genérico y lo avisa en la consola con `[Modelos]`. Se arregla con **Disconnect** y **Connect** (y **Accept**, si pregunta).

## Reglas de quien dirige

- Se habla en español, también dentro del juego.
- Móvil primero: casi todo el público juega con el dedo. Cada cosa nueva se piensa y se prueba ahí.
- El diseño lo decide quien dirige. No inventes jefes, nombres ni islas: propón y espera.
- Los jefes importan más que las islas, cuyos detalles y personajes pueden cambiar. El relieve de Cangrejal no se lleva a otras islas sin su visto bueno.
- Los nombres e ideas de las islas 7 a 12, sus jefes y Su Piojeza son propuestas: se inventaron porque lo pidió para ese encargo.
- No publiques el juego ni subas nada a Roblox (mallas, imágenes, animaciones, pases) sin que lo pida.
- Commit y push, solo cuando los pida. El repositorio es público: `docs/referencias/lobby-escala-muelle.png` y `lobby-escala-plaza.png` enseñan nombres de otros jugadores y se quedan fuera, así que nada de `git add -A`.
- Suele tener su Studio conectado, y lo que guardas en `src` le llega al momento: no ensayes fallos ahí. También edita `docs/GDD.md` a la vez que tú, con el agente `ideas`: reléelo antes de tocarlo.

## Villanos y jefes

Cómo es cada uno lo dice la sección 7 del GDD. Dónde vive lo que ya existe:

| | Dibujo y animación | Qué hace | Números y frases |
|---|---|---|---|
| Los de las islas 7 a 12, el Tragamares en su batalla, Su Piojeza y sus marionetas | Un archivo por jefe en `client/View/Bosses` | Su guion, en `server/Services/Monsters/Bosses` | `BossConfig`. Vida, daño y tamaño, en `MonsterConfig` |
| La Viuda Coronada | `builders.viuda`, en `client/View/MonsterModels.luau`, y `animate.Widow`, en `client/View/MonsterView.luau` | `think.Widow`, en `server/Services/Monsters/Behaviors.luau` | `MonsterConfig.Widow` |
| Primer mini jefe (provisional) | `builders.minijefe` y `animate.Spouter`, en esos dos archivos | `think.Spouter`, en `Behaviors.luau` | Ahí mismo |

El cuerpo del Tragamares es uno solo, `client/View/Beast.luau`. Lo usan su batalla y las escenas de la historia: estas las dibuja `client/View/BossView.luau` y las dirige `server/Services/Boss.luau`.

- **Verlos sin jugar:** ejecuta `tools/showcase.luau` en modo edición. Los pone a su tamaño real junto a una persona y dice cuánto miden y cuántas piezas llevan. Tras cada cambio, ejecútalo otra vez.
- **Medir lo difícil que es:** `node tools/robot.js viuda` crea un lugar aparte con un robot que pelea solo; se abre en Studio, se da a Play y los resultados salen en la consola (`[Robot]`). Con `jefes` pelea con todos seguidos (para ver si cada uno cuesta más que el anterior), con `tragamares` lleva el timón y con `armas` mide el daño de cada arma. Las opciones están al principio de `tools/robot.js`. Dos peleas iguales pueden salir muy distintas: compara medias.
- **Jefe nuevo:** copia uno que se le parezca (`Forjamares` pelea en el suelo; `Manta` vuela).
  1. Su especie en `MonsterConfig.Species`, con `boss({ ... })` y un `Behavior` nuevo, que va también en `MonsterConfig.Bosses`.
  2. Sus números y sus frases en `BossConfig`.
  3. Su dibujo: un archivo en `client/View/Bosses` y una línea en `FILES` (`init.luau`). Con esto ya sale en la vitrina.
  4. Su guion: un archivo en `server/Services/Monsters/Bosses` y una línea en `PLANS` (`init.luau`).
  5. En `RouteConfig`, entre los `Monsters` de su isla, con `Boss = true`. El robot ya sabe pelear con él.
- **Guion:** se escribe de corrido, con lo que ofrece `Monsters/Fight.luau`. `b:wait`, `b:leap` o `b:expose` esperan; `b:circle`, `b:line`, `b:ring` o `b:wave` avisan y golpean por su cuenta. Si falla, la consola lo dice con `[Jefes]` y lo intenta otra vez. Un aviso de menos de 0,6 segundos casi nadie lo esquiva en un móvil.
- **Efectos propios:** `b:own("Nombre", ...)` llama a `Own.Nombre` en su dibujo. Si avisa de un golpe de una forma nueva, enséñasela al robot en `readOwn` (o en `read`, si es un mensaje nuevo de `MonsterEvent`), en `tools/robot/jugador.client.luau`: si no, no la esquivará.
- **Medidas:** miran hacia -Z, con el origen a ras de suelo, y se dibujan a tamaño 1: los agranda el `Scale` de su variante. El Tragamares va a tamaño real y con el origen en el centro del cuerpo.
- **Estilo:** bloques y cuñas con textura (`Slate`, `Fabric`, `Leather`), colores apagados y pocas piezas: hoy, los bichos llevan de 13 a 52; los jefes, de 46 a 78 (el primer mini jefe, 13). `Neon` sale mucho más claro que su color: elige tonos oscuros.
- **Huesos:** cada pieza va pegada a un hueso, y la animación los mueve por su nombre. Si rehaces el dibujo, conserva los nombres o esa parte dejará de moverse.
- **Un modelo de `assets` se mueve como un bloque.** El Tragamares perdería la mandíbula, las aletas y la cola, y los demás jefes, casi toda su gracia.
- **Golpes:** no miran el dibujo, sino una esfera (`Radius` y `Height`, en `MonsterConfig`) y sus puntos débiles (`k.Puppet.Weak`, una lista: con `Poses`, uno solo cuenta en esas poses, como la barriga de La Viuda Coronada; con `Bone`, sigue a ese hueso). A los muy grandes, como el Tragamares, se les da en varias esferas (`k.Puppet.Body`). Si cambia el tamaño, ajústalos. `k.Puppet.Height` dice a qué altura va el cartel de vida.
- **Panza:** las piezas del Tragamares con ese nombre brillan cuando se traga la luz del faro. El código les pone color y material, también apagadas.
- **Su isla:** lo que su pelea necesita (losas, mástiles, rocas) se coloca con las medidas de `BossConfig`, que leen a la vez la isla y el guion.
- **Luz y música:** el ambiente que se nota al acercarse a un jefe está en `client/View/SkyView.luau`; su tema, en `Music`, en `BossConfig`. Los sonidos de la biblioteca suenan unos mucho más fuerte que otros: iguálalos con `Volume` y quítales el silencio del principio con `Start`.
- **Retrato:** el Tragamares y Su Piojeza salen en los diálogos con su propio modelo (`client/Ui/Portrait.luau`). Compruébalo si les cambias la cabeza.
