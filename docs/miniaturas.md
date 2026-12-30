# Miniaturas: contexto para hacerlas

**Hay siete hechas y un icono**, en [docs/miniaturas](miniaturas/README.md), con lo que busca cada una y cómo usarlas en los anuncios. Las siete son del 2026-12-29 y sustituyen a las cinco del día anterior; el icono se rehízo el 2026-12-30. Aquí está lo que necesita saber quien haga más, sea persona o agente.

**Con qué criterio se hicieron las siete** (falta que los clics digan si aciertan):

- **Una sola idea por imagen,** con dos o tres cosas grandes. En los anuncios se ven a unos 150 píxeles de ancho: compruébalas a ese tamaño.
- **Caras grandes con una emoción clara.** Si alguien corre, que se vea de qué.
- **El monstruo, con los dos ojos y los dientes a la vista.** De lado o de lejos parece un bloque.
- **Un color de fondo distinto en cada una,** que contraste con el protagonista.
- **Sin texto.**

Las escenas y el estilo son propuestas: los decide quien dirige el juego. Si algo no coincide con [el GDD](GDD.md), manda el GDD.

Un agente necesita las herramientas MCP de Roblox Studio, como en el resto del proyecto. Sin ellas no puede sacar las fotos.

## 1. Qué preguntar antes de empezar

| Pregunta | Propuesta |
|---|---|
| ¿Qué seis escenas? | Las del apartado 4 |
| ¿Con texto? | Sin texto. Como mucho, el nombre del juego en la primera |
| ¿Foto del juego retocada, o render hecho en Blender? | Foto del juego: enseña lo que se ve al entrar |
| ¿Quiénes hacen de tripulantes? | Personajes neutros. Avatares de personas reales, solo con su permiso |

## 2. Qué exige Roblox

Según su [guía de miniaturas](https://create.roblox.com/docs/en-us/production/publishing/thumbnails), consultada el 2026-12-28. Todas pasan por moderación.

- **Tamaño:** 1920 × 1080 (16:9). Con otra proporción, la estira.
- **Peso:** menos de 3 MB para la portada. Un PNG con mucho detalle puede pasar de ahí: la definitiva, mejor en JPG.
- **Cuántas:** la página del juego admite hasta 10. En la portada de Roblox se activan de 2 a 5, y a cada persona le enseña la que mejor le funciona. De las seis, al menos una se queda solo en la página del juego.
- **Franja de abajo:** nada importante ahí, porque lo puede tapar el número de jugadores.
- **Fidelidad:** tienen que representar el juego de verdad y ser aptas para todo el público.

Lo que prohíbe, y en qué afecta aquí:

| Prohibido | En este juego |
|---|---|
| Golpes en pleno contacto | Enseñar el instante de antes: la espada en alto, el monstruo en el aire |
| Armas de fuego apuntando a quien mira o a otro personaje, y miras de arma | Que se luzcan espadas, hacha y ancla. Las de fuego, bajadas. La mira del juego, oculta |
| Personajes horribles o desfigurados | La araña y el pez abisal, por su lado gracioso: la corona, el farol |
| Armas en teatros, hospitales, escuelas, estadios o lugares parecidos | Maestro Chasquido pelea en un teatro; El Gran Pulpini, en un circo; y cada puerto tiene su enfermería. Mejor no arriesgarse |
| Apuestas | Las cartas y el truco de los vasos de El Gran Pulpini pueden parecerlo |

También prohíbe mucha sangre, inodoros y contenido con restricción de edad. El juego no tiene nada de eso.

El icono es aparte: cuadrado, de [512 × 512 como mínimo](https://create.roblox.com/docs/production/publishing/experience-icons), y con las mismas prohibiciones. Roblox lo enseña a 150 píxeles o menos.

## 3. Qué tienen que contar

En un segundo y a tamaño de móvil: **una tripulación, en un barco, contra monstruos marinos gigantes**.

- **Lo que lo distingue:** la escala del Tragamares, jefes raros y graciosos, armas divertidas y mucha movilidad.
- **Tono:** alegre y aventurero. Peligro sin crueldad.
- **Aspecto:** bloques y cuñas con textura, colores apagados y brillo solo en lo que brilla. Vale subir un poco el contraste, pero al entrar tiene que verse lo mismo.
- **Tamaños, en studs (ancho × alto × largo):**

| Persona | Barco | Tragamares | Forjamares | La Viuda Coronada | La Manta Eléctrica |
|---|---|---|---|---|---|
| 5,5 de alto | 44 de ancho × 130 de largo | 110 × 66 × 157 | 26 × 18 × 19 | 25 × 12 × 25 | 26 × 6 × 29 |

- **Letras y colores del juego:** Montserrat; blanco, amarillo `#FFCB48` y tinta `#0F1013`.
- **Sin escribir nombres de jefes ni de islas:** muchos son provisionales (preguntas 25, 27 y 28 del GDD).
- **Sin destripar el final:** que la villana es Su Piojeza es la sorpresa. No sale.

## 4. Seis escenas (la primera propuesta)

Las siete de ahora salieron de otra lista. De esta quedan sin usar la 2, la 5 y las de reserva.

Cada una con un color dominante, para que no parezcan la misma.

| | Escena | Qué enseña del juego | Color | `EmpezarEn` |
|---|---|---|---|---|
| 1 | El Tragamares salta por encima de La Patita Valiente, con la luz del faro en la panza. En cubierta, la tripulación mira hacia arriba | La escala. Es la principal | Azul de tormenta y un brillo dorado | `Puerto4` y rumbo a la flecha, o el truco del apartado 5 |
| 2 | La Viuda Coronada, con el casco encendido en rojo, frente a tres tripulantes de espaldas | Pelear en equipo contra un jefe | Gris verdoso y rojo | `Isla6` |
| 3 | Forjamares y un tripulante, cada uno con su espada de fuego en alto, justo antes de cruzarlas | El arma que se gana | Naranja de fragua | `Isla12` |
| 4 | Seis tripulantes navegan de día hacia una isla, con el pato de mascarón en primer plano | Jugar en grupo, y el barco | Azul claro | `Volcancito` (en Cangrejal ya atardece) |
| 5 | La Manta Eléctrica vuela entre sus mástiles, con rayos y su gorro de dormir | El humor y el espectáculo | Violeta eléctrico | `Isla9` |
| 6 | Dos tripulantes por los aires, lanzados por las camas de vela hacia un cofre | La movilidad y la exploración | Verde de selva | `SelvaRebote` |

- **De reserva:** El Inquilino con un patito de hule por casa (`Isla7`) y El Farolero a oscuras con su farol verde (`Isla11`).
- **Para la portada, todas menos la 2:** ya hay otros dos jefes, y a algunas personas las arañas les echan para atrás.

## 5. Cómo fotografiarlas

**En una copia, nunca en la ventana de Studio de quien dirige.** Desde la raíz del proyecto, `rojo build -o "<carpeta temporal>/miniaturas.rbxlx"`, y abre ese archivo. Lo que haga falta para una foto se cambia en la copia, no en `src`. No publiques desde ella.

- **Lugar:** en modo edición, `workspace:SetAttribute("EmpezarEn", "Isla12")` y Play. El mar, las islas y el barco los construye el servidor: en modo edición no están.
- **Cámara:** en Play y desde el cliente, `workspace:SetAttribute("FotoCam", CFrame.lookAt(desde, hacia))`. Con `nil` vuelve la normal. El campo de visión lo sigue poniendo el juego (74 grados). Lleva antes al personaje hasta allí: lo lejano no se carga.
- **Sin interfaz:** `Ctrl+Shift+G` oculta la de Roblox; con `C`, la del juego; con `B`, los carteles; con `N`, los nombres.
- **Postura de un jefe:** [tools/showcase.luau](../tools/showcase.luau), en modo edición, lo deja quieto en la que elijas: `"forjamares:Slash:2"` (con la espada), `"inquilino:Idle:4"` (con el patito). Sale sin isla y sin su luz, así que sirve para elegir el ángulo.
- **Luz:** La Viuda Coronada, La Manta Eléctrica, El Farolero, Forjamares y el Tragamares ya traen la suya al jugar. Para ponerla a mano, desde el servidor: `ReplicatedStorage.State:SetAttribute("Mood", "Tormenta")`. Las demás están en `LOOKS`, en `src/client/View/SkyView.luau`.
- **Tripulación:** probando a solas hay un único personaje. Los demás, maniquíes puestos en la copia, con armas de `src/client/View/WeaponModels.luau`.
- **El Tragamares, quieto en lo alto de su salto:** desde el servidor, empezando en `Volcancito`. El salto está probado; las líneas de la tormenta y de la panza salen de leer el código. El barco se lleva debajo con `PivotTo`.

```lua
local state = game:GetService("ReplicatedStorage").State
state:SetAttribute("Mood", "Tormenta")
state:SetAttribute("Lighthouse", "Eaten") -- la panza encendida
state:SetAttribute("BossFrom", Vector3.new(123, -40, -4460))
state:SetAttribute("BossTo", Vector3.new(123, -40, -4980))
state:SetAttribute("BossApex", 75)
state:SetAttribute("BossTime", 3600) -- tarda una hora en caer
state:SetAttribute("BossAt", workspace:GetServerTimeNow() - 3600 * 0.42)
state:SetAttribute("BossMode", "Leap")
```

**Lo primero que hay que resolver es la resolución.** Las capturas por MCP salen al tamaño de la vista 3D: en una ventana normal, 1310 × 764, y hacen falta 1920 × 1080. Opciones sin probar, por este orden:

1. El [Device Simulator](https://create.roblox.com/docs/en-us/studio/device-simulator) con una pantalla de 1920 × 1080 y **Display scaling → Actual resolution**.
2. Studio maximizado y con los paneles recogidos; después, recortar a 16:9 y ampliar un poco.
3. El juego publicado, a pantalla completa y con la [cámara libre](https://create.roblox.com/docs/en-us/workspace/camera/free-camera) de Roblox (`Shift+P`). Lo haría quien dirige, y solo sirve en los sitios a los que se llegue jugando.

## 6. Con qué montarlas

Lo que hay en el equipo de quien dirige:

| Para qué | Herramienta | Estado |
|---|---|---|
| Recorte, luz, título y composición | Una página HTML fotografiada con Chrome sin ventana | Probado: sale a 1920 × 1080 exactos y con las letras del juego |
| Pasar a JPG y ver la versión pequeña | `ffmpeg`, en Bash | Probado |
| Un render más elaborado, si se pide | Blender 5.3.1, en `Y:\APPS\blender\blender.exe` | Arranca. Falta probar a llevarle modelos del juego |

No hay Photoshop, GIMP, Krita, ImageMagick ni Python.

```bash
"/c/Program Files/Google/Chrome/Application/chrome.exe" --headless=new --disable-gpu --hide-scrollbars \
  --allow-file-access-from-files --user-data-dir="$(cygpath -w "$PWD/perfil")" --window-size=1920,1080 \
  --screenshot="$(cygpath -w "$PWD/1.png")" "file:///$(cygpath -m "$PWD/1.html")"
ffmpeg -i 1.png -q:v 2 1.jpg                   # la definitiva
ffmpeg -i 1.png -vf scale=320:-1 1-mini.png    # ¿se entiende en un móvil?
```

Las letras del juego vienen con Studio, en `%LOCALAPPDATA%\Roblox\Versions\version-*\content\fonts` (`Montserrat-Black.ttf`), y se cargan con `@font-face`.

**Imágenes hechas con IA:** solo si quien dirige lo pide. Suelen costar dinero, obligan a enviar las fotos a otra empresa y no pueden enseñar nada que el juego no tenga.

## 7. Orden de trabajo

1. **Preguntas** del apartado 1.
2. **Resolución:** elegir cómo se saca la foto, con una de prueba.
3. **Bocetos:** una foto rápida de cada escena, las seis en una sola hoja. **Espera el visto bueno.**
4. **Definitivas,** de una en una y empezando por la 1. Su estilo vale para las demás.
5. **Entrega** en `docs/miniaturas/`, como `1-tragamares.jpg`, con una frase que describa cada una: Roblox la usa como texto alternativo.
6. **Las sube quien dirige:** [Creator Dashboard](https://create.roblox.com/dashboard/creations) → el juego → **Configurations → Places** → el lugar → **Thumbnails**. En **Home Page** se activan las de la portada; en **Experience Detail Page** van todas y se ordenan.
7. **Después:** a las pocas horas, esa pantalla dice cuántas personas entran con cada una. Roblox recomienda dejar varias activas y no cambiarlas hasta la siguiente actualización.

## 8. Antes de darlas por buenas

- [ ] Miden 1920 × 1080 y pesan menos de 3 MB.
- [ ] A 320 píxeles de ancho se entiende qué pasa.
- [ ] No hay nada importante en la franja de abajo.
- [ ] No salen la interfaz, la mira, nombres de jugadores ni avatares sin permiso.
- [ ] Cumplen la tabla del apartado 2.
- [ ] Todo lo que enseñan existe hoy en el juego.
- [ ] Puestas en fila, cada una se distingue de las demás.

## 9. Qué no hacer

- Subir o publicar nada en Roblox, ni hacer commit o push, sin que lo pida quien dirige.
- Usar las capturas de `docs/referencias` como material: son de otro juego, y dos enseñan nombres de otras personas. Solo valen para mirar el estilo.
- Inventar jefes, armas o lugares para que la imagen quede mejor.
