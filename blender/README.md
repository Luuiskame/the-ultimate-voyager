# El lobby en Blender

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

## Llevarlo al juego

```bash
bash correr.sh exportar.py && node montar.js
```

- **Choques y sombras:** los bloques lisos (`Bloques`) chocan y dan sombra. Las mallas solo se ven.
- **Colores:** los que en Roblox salen distintos se corrigen en `datos/tonos.json`. `Neon` sale mucho más claro que su color.
- **Subir las mallas** (solo si lo pide quien dirige, porque lo subido no se borra): los GLB de `exportado/`, como modelos. Después se apuntan en `datos/subidas.json`, con esta forma: `{ "L001": { "Mesh": 123, "Size": [x, y, z] } }`, y se repite `node montar.js`. Con todas apuntadas, las piezas provisionales desaparecen.
- Falta comprobar con la primera subida si las mallas llegan giradas o a otra escala.

`correr.sh` lleva dentro la ruta de Blender y una carpeta temporal con las letras Montserrat y las fotos: cámbialas si ya no existen.

- Todo va a escala real (1 unidad = 1 stud) y en los ejes de Roblox: el frente mira a -Z.
- Cada malla es un solo material y un solo color, para poder usar los materiales de Roblox sin subir texturas.
- Los nombres, las victorias y las fechas de los tablones son inventados. Los números de las armas son los del juego.
- El hacha está hecha a mano solo para la foto: en el juego saldría la suya.
