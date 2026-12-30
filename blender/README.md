# Lo que se modela en Blender

El lobby, y las armas, las skins, las auras y los números del top ([el taller](#el-taller-armas-skins-auras-y-números)).

## El lobby

El lobby del juego. **Sus mallas aún no están subidas a Roblox:** mientras tanto, `montar.js` lo completa con piezas de Roblox en los mismos sitios.

| Archivo | Qué hace |
|---|---|
| `lobby.py` | Coloca todo y guarda `lobby.blend`. Para mover edificios, llegada o plaza: `SALON`, `TIENDA`, `LLEGADA` y `PLAZA`, al principio |
| `edificios.py` | El Salón de la Fama y la tienda, por fuera y por dentro, con sus tablones y fichas |
| `piezas.py` | Lo que se repite: losas, rocas, palmeras, hiedra, ventanas, farolas, hoguera, tablón, tejado |
| `base.py` | Colores (`C`), materiales que imitan a los de Roblox y cómo se agrupan las mallas |
| `gente.py`, `post.py` | Personajes, armas y barcos del juego para las fotos, y el acabado de la imagen |
| `vistas.py` | Las cámaras. `hoja.py` junta varias fotos en una para compararlas |
| `exportar.py` | Saca las mallas a `exportado/` (5 archivos GLB) y los sitios de cada pieza a `datos/colocacion.json` |
| `montar.js` | Con eso escribe `src/server/World/LobbyModel.rbxm`, que es lo que usa el juego |
| `datos/` | Copia de las armas (`fichas.json`, sale de `WeaponConfig`), personajes y barcos. `medidas.json` lo escribe `lobby.py` |

```bash
./correr.sh lobby.py                      # monta el lobby (unos segundos)
./correr.sh vistas.py 640 12 1,7          # prueba rápida de las vistas 1 y 7
./correr.sh vistas.py 1920 28 1           # una vista en tamaño final (de una en una: a la vez no van más rápido)
```

### Llevar el lobby al juego

```bash
bash correr.sh exportar.py && node montar.js
```

- **Choques y sombras:** los bloques lisos (`Bloques`) chocan y dan sombra. Las mallas solo se ven.
- **Colores:** los que en Roblox salen distintos se corrigen en `datos/tonos.json`. `Neon` sale mucho más claro que su color.
- **Parpadeos:** dos caras de distinto color en el mismo plano parpadean al moverse la cámara. `montar.js` las separa solo y dice cuántas eran; en una pieza nueva, mejor que asome un poco.
- **Subir las mallas** (solo si lo pide quien dirige, porque lo subido no se borra): los GLB de `exportado/`, como modelos. Después se apuntan en `datos/subidas.json`, con esta forma: `{ "L001": { "Mesh": 123, "Size": [x, y, z] } }`, y se repite `node montar.js`. Con todas apuntadas, las piezas provisionales desaparecen.
- Falta comprobar con la primera subida si las mallas llegan giradas o a otra escala.

`correr.sh` lleva dentro la ruta de Blender y una carpeta temporal con las letras Montserrat y las fotos: cámbialas si ya no existen.

- Todo va a escala real (1 unidad = 1 stud) y en los ejes de Roblox: el frente mira a -Z.
- Cada malla es un solo material y un solo color, para poder usar los materiales de Roblox sin subir texturas.
- Los nombres, las victorias y las fechas de los tablones son inventados. Los números de las armas son los del juego.
- El hacha está hecha a mano solo para la foto: en el juego saldría la suya.

## El taller: armas, skins, auras y números

En `taller/`. **No se sube ninguna malla a Roblox:** Studio rehace cada modelo cortando y uniendo bloques, y el resultado viaja dentro del juego.

| Archivo | Qué hay |
|---|---|
| `armas.py`, `skins.py`, `auras.py`, `golpes.py`, `numeros.py` | Una función por modelo, con la idea de cada uno. En `golpes.py`, la luna y el fénix de los poderes |
| `solidos.py` | Las herramientas: sólidos convexos, colores (`C`) y las hojas de fotos |
| `hacer.sh` | Lo modela todo y escribe `modelos.json`. No abre ninguna ventana |

```bash
./taller/hacer.sh                                  # exporta todo (unos segundos)
./taller/hacer.sh C:/ruta/foto.png Armas tres 4    # y además, una foto: grupo o nombres (con comas), vista (lado, tres, frente, alto o detras) y columnas
```

**Para llevarlos al juego:**

1. `node tools/modelos.js espada` (o un grupo: `Armas`, `Skins`, `Auras`, `Golpes`, `Numeros`; sin nada, todos). Crea un lugar aparte y dice dónde; con `--abrir`, lo abre en Studio.
2. En ese lugar, sin dar a Play, en la barra de comandos: `require(game.ServerStorage.Hacer)()`. Tarda unos 20 segundos con todos. Después, `Ctrl+S`.
3. `node tools/modelos.js guardar` los deja en `assets`.
4. En el Studio del juego, **Disconnect** y **Connect** en el plugin de Rojo.

**Al modelar:**

- Solo sólidos **convexos**: lo demás se consigue juntando varios. Los que comparten hueso y material se unen en una pieza.
- 1 unidad es 1 stud, en los ejes de Roblox: las armas apuntan a -Z y el origen es la mano.
- Los puntos (`Boca`, `ManoIzquierda`, `Filo0`, `Filo1`...) y los huesos se llaman igual que en `client/View/WeaponMotion.luau`: si cambian aquí, cambian allí.
- Lo que pesa, y cómo tiene que verse, en la [guía de estilo](../docs/estilo.md#armas-skins-y-auras).
