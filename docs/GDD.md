# The Ultimate Voyager: documento del juego

Este es el documento vivo del juego: qué es, qué hay hecho y qué falta por decidir.
Lo mantiene el agente **`ideas`** a medida que hablas con él (también puedes editarlo a mano).

Cómo leerlo:

- La **sección 1** es lo que pidió quien dirige el juego. Manda sobre todo lo demás.
- Las **secciones 2 a 10** describen cómo lo interpreta el prototipo. Los nombres, diálogos y números son propuestas: cámbialos sin miedo.
- La **sección 12** guarda ideas sueltas; la **13**, las decisiones y su motivo; la **14**, lo que falta por responder.
- Los números exactos viven en `src/shared/Config/`. Aquí solo se copian los que ayudan a decidir. Si no coinciden, manda el código y hay que corregir este documento.

---

## 1. Requisitos base

| # | Requisito | Prototipo |
|---|---|---|
| R1 | Juego de navegar en el mar: empiezas en una isla donde pasa algún evento y toca seguir al jefe mar adentro | Hecho |
| R2 | El jefe cruza islas superpeligrosas sin que le pase nada: es un superdepredador | Cambió con R18: se hunde al comienzo y ya no se le ve cruzarlas |
| R3 | En el barco toca pelear con todo tipo de bichos; mar adentro, unos cambian y otros se hacen más fuertes para adaptarse a territorios más hostiles | Hecho |
| R4 | Máximo 6 tripulantes; el tamaño se escoge en el lobby | Hecho |
| R5 | Diseños genéricos para monstruos y villano; más tarde se modelan bien | Hecho, con hueco para los modelos |
| R6 | Lobby e inicio de la historia, sin cinemática de momento | Hecho |
| R7 | 6 tipos de armas (4 de fuego y 2 cuerpo a cuerpo) superdivertidas de usar | Hecho. Con R49, R50 y R53 ya son 12 |
| R8 | Hay que conseguir combustible para el barco | Hecho |
| R9 | Cada 3 islas, un punto de reaparición seguro en una miniciudad: comprar armas y munición, curarse, chalecos y mejoras del bote (trampas y torretas automáticas, supercaras pero supereficientes) | Hecho (la primera de tres) |
| R10 | Código preparado para mejorar armas y ponerles accesorios | Hueco listo, sin contenido |
| R11 | Ambiente alegre | Hecho |
| R12 | Movilidad superbuena y rápida | Hecho |
| R13 | Este documento, un agente para ideas y mejoras que pueda escribir en él, y otro para resolver dudas | Hecho |
| R14 | Curaciones | Hecho: objetos que curan, bolsa y enfermería |
| R15 | Los animales no atacan el barco: siempre que se pueda, se suben a atacar a la tripulación. El barco no tiene vida | Hecho |
| R16 | Manejar el inventario y tirar objetos | Hecho: bolsa de 6 huecos |
| R17 | El mundo se ve de grande, respecto al personaje, como en las capturas de referencia. El lobby de grupos, parecido a ellas | Hecho. Falta tu visto bueno sobre la escala |
| R18 | Al comienzo, el Tragamares se hunde al fondo y se va del mapa. No vuelve hasta el final (que aún no existe) | Hecho |
| R19 | Una flecha indica el camino a la siguiente isla | Hecho: flecha verde arriba en pantalla, con el nombre y los metros |
| R20 | En la 3.ª isla hay un mini jefe opcional | Hecho, sin nombre ni aspecto propio: los eliges tú |
| R21 | Los mini jefes y sus nombres los elige quien dirige. Cada uno tiene un ataque especial y pelea distinto a los demás | A medias: el primero ya pelea distinto. Faltan su nombre, su aspecto y los siguientes |
| R22 | Las islas con enemigos y botín son más grandes, a la escala de las capturas. Algunas tienen 2 o 3 pisos | Hecho |
| R23 | En las islas con jefe, el jefe está en un lugar especial, más difícil de alcanzar | Hecho: el cráter de Volcancito |
| R24 | Corona por pasar el juego. Corona roja por vencer a todos los jefes, como logro | A medias: las coronas están listas, pero sin final no hay cómo ganarlas |
| R25 | En el lobby, una tienda con 6 objetos | Cambió con R49: vende las 11 armas que no son la pistola |
| R26 | El primer objeto es un hacha de una mano, sobre todo estética: muy bonita, sobria y elegante, al estilo de la de Kratos. Su poder es girar como un trompo. Cuesta 800 Robux y quien la compra la tiene desde el comienzo en cada partida | Boceto hecho. Falta el modelo definitivo y, para venderla, publicar el juego |
| R27 | El juego tiene que ir bien en móvil. Es lo más importante | Medido en un móvil barato **simulado** (sección 11). Falta probarlo en uno de verdad |
| R28 | Las islas llevan pocos detalles y reutilizan objetos y construcciones, para rendir mejor | Hecho |
| R29 | El lobby es de todos, pero al zarpar cada tripulación va totalmente aparte de las demás | Hecho: cada viaje tiene su propio servidor y nadie más puede entrar. Solo se nota con el juego publicado |
| R30 | Gráficos más sobrios, como en las referencias: superficies con más textura y formas menos redondas. El humor de R11 se mantiene | Hecho. Falta tu visto bueno |
| R31 | Botones como los de las referencias | Hecho, con iconos propios |
| R32 | Un muelle más parecido al de la referencia | Hecho |
| R33 | Las tiendas son edificios mucho más grandes, no puestitos | Hecho |
| R34 | La ciudad donde se guarda el punto de reaparición está dividida en 2, y el barco entra por en medio | Hecho: Puerto Alegre |
| R35 | El barco es muchísimo más grande, como el de la referencia | Hecho: 44 × 130 studs, el doble de ancho y de largo que antes |
| R36 | Al navegar hay pocos bichos. Suben con la cantidad de jugadores, pero poco | Hecho: 2 encuentros por tramo. Falta probarlo con 3 personas o más |
| R37 | Navegando de día, el cielo siempre es claro, sin llegar a ser demasiado alegre | Hecho |
| R38 | La clínica solo tiene una opción: curarse. El botiquín y el flotador extra desaparecen | Hecho |
| R39 | Las islas son más bien planas, a la escala del lobby, con relieve en bloques tipo Minecraft | Hecho en Cangrejal, de prueba. Las demás islas esperan a tu visto bueno |
| R40 | En las islas hay casas para lootear, y puentes que conectan lo alto y ayudan a subir | Hecho en Cangrejal, de prueba. Las demás islas esperan a tu visto bueno |
| R41 | Solo el lugar del jefe es súper distintivo. El bosque es el diseño de algunas islas, no de todas | A medias: Cangrejal va sin bosque. Las demás islas esperan a la prueba |
| R42 | El resto de los personajes, las monedas y el botín van con el aspecto del mundo nuevo | Hecho, también con los bichos. El mini jefe sigue provisional (R21) |
| R43 | Los barriles de combustible no se recogen solos: van al inventario y hay que echarlos en el barco | Hecho |
| R44 | Se puede tirar todo el botín que no sean las armas principales | Hecho |
| R45 | Más curaciones: pociones | Hecho: roja, verde y dorada |
| R46 | El juego es principalmente para móvil: es donde está casi todo su público | Hecho en dos teléfonos y una tableta **simulados** (sección 5). Falta probarlo en uno de verdad |
| R47 | Un poco más difícil | Hecho (sección 7) |
| R48 | La moneda del juego vale más | Hecho (sección 9) |
| R49 | Todas las armas se venden por Robux menos la pistola, y todas al mismo precio | Hecho: 800 Robux cada una. Falta publicar el juego y crear los pases |
| R50 | Una espada morada con animaciones, aspecto, elemento y ataque especial a juego | Hecho |
| R51 | Quien es dueño del juego tiene todos los objetos gratis y desde el principio | Hecho |
| R52 | Serán 12 islas hasta el jefe final, y la economía se equilibra para eso. Las demás islas todavía no se hacen | Economía hecha. Islas 4 a 12 y puertos 2 y 3, por hacer |
| R53 | En las islas de descanso se venden una pistola mejorada, el R15, el AK-47 y el rifle, con precios y sin ser demasiado fuertes. La espada, después de la 9.ª isla (tercer puerto). Las demás armas, bien repartidas | Hecho (sección 6) |

**Orden de pruebas:** lobby → movilidad y primeras 3 islas con la primera ciudad → conceptos de las armas.

**Próximos cambios grandes** (fuera del prototipo): historia, animaciones, jugabilidad y mundo (ambiente y construcción).

---

## 2. Historia

**Premisa.** En Isla Brisa se celebra la Fiesta del Faro, cuya luz guía a todos los barcos. La tripulación tiene el honor de encenderlo... y del mar salta el **Tragamares**, que se traga la luz. Nada le hace un rasguño, pero todo lo que come le brilla en la panza. Después se hunde con ella y nadie sabe dónde duerme. Hay que subirse a La Patita Valiente, buscarlo mar adentro y recuperar la luz.

**Personajes**

| Quién | Papel |
|---|---|
| Tragamares | Villano. Gigante, glotón y burlón. Aparece al comienzo, se traga la luz, se hunde y no vuelve hasta el final |
| Abuela Marea | Mentora. Presta su brújula, cuya flecha apunta a la siguiente isla, y luego habla por radio |
| Farero Lucio | Cuida el faro de Isla Brisa |

**Lo que se juega hoy**

1. Fiesta en Isla Brisa: subir al faro y tocar la campana.
2. Se enciende la luz, tiembla el agua y el Tragamares se la traga.
3. Se hunde y desaparece. Su oleaje llena la playa de cangrejos: defender la isla.
4. Al barco: tomar el timón y seguir la flecha.
5. Tres islas cada vez más peligrosas. En la tercera hay un mini jefe opcional.
6. Puerto Alegre, la primera ciudad segura.
7. Un último tramo, el más duro, para estrenar las mejoras del barco.
8. Banco de niebla y "Continuará": la tripulación vuelve al lobby.

Los diálogos salen en pantalla sin cinemáticas.

**El Tragamares desaparece (R18)**

- Se traga la luz, se hunde al fondo y se va del mapa. Tampoco sale en el "Continuará": solo volverá en el final de la historia.
- No deja estela ni salta sobre las islas: el camino lo marca la flecha (R19).
- Que lo seguimos persiguiendo solo se nota, de momento, en lo que cuentan la Abuela y el Farero (pregunta 11).

---

## 3. Mundo y ruta

La ruta va en línea hacia mar adentro. Entre paradas hay algo más de 20 segundos a toda máquina, sin contar peleas.

**El juego completo (R52)** tendrá 12 islas, una ciudad con punto seguro cada 3 (tras la 3.ª, la 6.ª y la 9.ª) y, después de la 12.ª, el jefe final. Hoy existe el primer tramo:

| Parada | Nivel | Qué la hace distinta | Cofre |
|---|---|---|---|
| **Isla Brisa** (inicio) | 1 | Fiesta, faro y campana | |
| **Cangrejal** | 1 | Plana, con el relieve en bloques: casas vacías con botín, puentes entre las cimas y el cofre en la más alta. La isla para aprender | 50 monedas + 2 pociones rojas |
| **Selva Rebote** | 2 | Tres pisos a los que se sube con hongos que te lanzan por los aires | 80 monedas + 2 pociones verdes |
| **Volcancito** | 3 | Tres pisos: playa, terraza con ríos de lava que quema y te hace rebotar, y cráter. En el cráter espera el mini jefe | 130 monedas + 1 poción dorada (hay que vencer al mini jefe) |
| **Puerto Alegre** (ciudad) | | Zona segura partida en dos por un canal: tiendas y punto de reaparición | |

**En mar abierto** salen pocos bichos (R36): tiburones, pirañas voladoras y medusas bomba, dos veces por tramo. Van a más a medida que avanzas, y el tramo más duro es el de después de la ciudad.

**La ruta es un pasillo.** Si el barco se aleja demasiado, una corriente lo trae de vuelta: así nadie llega al borde del mar construido.

**Aspecto sobrio (R30): hecho**

- Colores apagados. Personajes, bichos, monedas y botín siguen el mismo aspecto (R42): bloques con textura, pocas piezas y brillo solo en lo que brilla. Cada personaje lleva su cara, su ropa y algo de su oficio, y sale en un retrato cuando habla o atiende.
- Texturas en suelo, madera, piedra y tejados, con los materiales de Roblox: pesan poco en móvil (R27).
- Pocas esferas, cilindros y contornos circulares. Rocas, islas y adornos angulosos e irregulares.
- **Muelle (R32):** como el [del muelle](referencias/lobby-escala-muelle.png): madera oscura, postes finos, techo azul grisáceo, faroles y un cartel colgados, tablas separadas.
- **Cielo (R37):** azul suave con muchas nubes blancas y grises, y un horizonte que se funde en azul. Siempre claro al navegar de día. Hoy no hay noche.
- **Mar:** verde azulado, con corrientes claras y pequeñas crestas blancas, como en la [captura del barco](referencias/barco-en-el-mar-visto-desde-atras.png).

**Capturas de referencia** (de todas se toma **el estilo**, no sus modelos, iconos ni carteles):

| Captura | Qué mirar |
|---|---|
| [lobby-escala-muelle](referencias/lobby-escala-muelle.png) | Muelle techado, botones, césped y piedras del camino |
| [lobby-escala-plaza](referencias/lobby-escala-plaza.png) | Edificio de dos pisos, rocas angulosas y adornos gigantes |
| [barco-cubierta-timon-y-cielo](referencias/barco-cubierta-timon-y-cielo.png) | Tamaño de la cubierta, timón, caldera, texturas y cielo |
| [barco-en-el-mar-visto-desde-atras](referencias/barco-en-el-mar-visto-desde-atras.png) | Forma del barco, color del mar, horizonte y muelle de tablas |
| [isla-bosque-con-pisos-de-madera](referencias/isla-bosque-con-pisos-de-madera.png) | Isla boscosa con pisos y rampas de madera, y sus texturas |

**Ciudad de checkpoint en dos partes (R34): hecho**

- Vale para las ciudades donde se guarda el punto de reaparición. Puerto Alegre es la primera y sirve de molde para las demás.
- Dos mitades con un canal en medio: el barco entra por debajo de un puente y amarra dentro. El canal mide 120 studs de ancho; el barco, 44.
- En una orilla están el punto seguro y lo del barco: gasolinera, enfermería y astillero. En la otra, la armería y los chalecos. Se cruza por el puente o nadando.

**A lo lejos**, cada isla se ve como una silueta sencilla hasta que te acercas. La silueta se crea sola a partir de la isla, también si la construyes tú a mano.

**Escala del mundo (R17)**

Referencias: [plaza](referencias/lobby-escala-plaza.png) y [muelle](referencias/lobby-escala-muelle.png). Son de otro juego: de ellas se toma **la escala y la disposición**, no sus modelos, personajes ni carteles.

- El personaje se ve pequeño frente al mundo. Medidas a ojo, en "personajes de alto" (uno son unos 5 studs): farola 4; pabellón del muelle 6; casa de dos pisos y tablón gigante, 8 o más. Así están construidos.
- Espacios abiertos y amplios, con el mar visible alrededor.
- Adornos gigantes y graciosos que sirven de punto de referencia.
- Vale para todo el mundo (lobby, islas y ciudad), no solo para el lobby.

**Islas grandes y en varios pisos (R22 y R23)**

- Las islas con enemigos y botín miden 280, 290 y 300 studs de radio (antes, entre 185 y 200). De punta a punta son unos 15 segundos corriendo.
- Cangrejal tiene cimas a tres alturas; Selva Rebote y Volcancito, 3 pisos.
- El mini jefe espera en el cráter. A la terraza se sube andando; al cráter, por una ruta de plataformas o por un géiser escondido. Se llega con los movimientos básicos.
- **Pocos detalles (R28):** formas grandes y claras. La sensación de tamaño la dan las construcciones y unos pocos adornos gigantes, no la cantidad de cosas.
- **Reutilizar (R28):** un juego común de piezas (casas, pisos, escaleras, rocas, palmeras, muelles) que se repite entre islas cambiando color, tamaño y giro. Está en `src/server/World/Kit.luau`.

**Relieve en bloques, casas y puentes (R39 a R41): hecho en Cangrejal, de prueba**

- Base amplia y más bien plana, con la escala de la [plaza](referencias/lobby-escala-plaza.png).
- El relieve sube en escalones de bloques: paredes rectas y cimas planas, sin colinas suaves ni conos. Bloques grandes, por el móvil (R27).
- Cada nivel mide lo mismo que un piso de casa (14 studs): así los tejados quedan a ras de las cimas y se puede andar por ellos.
- Casas en las que se entra para lootear: en Cangrejal, cuatro de un piso y dos de dos.
- Puentes entre las zonas altas. Se sube por rampas de tablones, por dentro de las casas de dos pisos o a saltos.
- El bosque como el de la [captura](referencias/isla-bosque-con-pisos-de-madera.png) es solo de algunas islas.
- Lo único súper distintivo es el lugar del jefe. El resto reutiliza las mismas piezas (R28).

**Botín de las casas (R40)**

- Monedas, mangos, cocos, pociones y munición.
- A veces, un barril.
- A veces, en lugar de monedas sueltas, un cofre con monedas.
- Siguen las reglas de hoy: las monedas las recibe entera toda la tripulación, y tras un naufragio todo se rellena.
- Cada casa da siempre monedas: 6 sueltas o, una de cada cinco veces, un cofre con 20. Aparte, una cosa más al azar en las de un piso y tres en las de dos.
- También hay monedas en dos cimas sin casa, como premio por subir.
- La munición es para quien la toca, y solo sale si alguien de la tripulación lleva un arma que la gaste. Si no, hay otra cosa en su lugar.

**Prueba: primero solo Cangrejal, la primera isla (hecha; falta tu visto bueno, pregunta 18)**

- Cangrejal se rehízo con este diseño y el aspecto sobrio (R30). Las demás islas conservan su forma hasta que la pruebes: solo cambiaron de colores, texturas, adornos y muelle.
- Se mantuvo lo que no se pidió cambiar: nivel, bichos, sitio del cofre y barriles de la isla.
- Sin bosque denso.

Para quien lo lleve a las demás islas:

- Las piezas están en `Kit.luau`: `Kit.block` (relieve), `Kit.stairs` (rampas), `Kit.bridge` (puentes) y `Kit.cabin` (casa en la que se entra; devuelve dónde va su botín). Cada nivel sube `Kit.STOREY`.
- La carpeta del relieve se registra con `Build.solidGround`: así cofre, barriles y plantas se apoyan en los bloques.
- Los bichos suben por las rampas, entran en las casas y no atraviesan paredes. A los grupos que van en alto se les pone su altura (`Y`, en `RouteConfig.luau`).

---

## 4. Cómo se juega

**El bucle:** navegar → pelear en cubierta → desembarcar por barriles, el cofre y lo que haya en las casas → echar los barriles en la caldera → cada 3 islas, gastar en la ciudad.

- **Tripulación:** en el lobby te subes a un muelle y ya eres del grupo. Quien llega primero es capitán, elige el tamaño (1 a 6) y da la orden de zarpar. Los bichos tienen un 35 % más de vida por cada tripulante extra.
- **Cada tripulación, aparte (R29):** el lobby lo comparte todo el mundo. Al zarpar, el grupo pasa entero a un servidor propio, solo con el mar. Nadie de fuera puede entrar en ese viaje, y puede haber muchos a la vez. Al terminar, todos vuelven al lobby.
- **Combustible (R43):** cada barril da 20 (el tanque es de 100). Se recoge pulsando, ocupa un hueco entero de la bolsa y se echa en la caldera del barco: una pulsación mete los que hagan falta. Sin combustible se rema muy despacio. Cada isla pide 2 barriles, pero se puede pasar de largo si te alcanza.
- **Botín:** las monedas de cada bicho y de cada cofre las recibe entera toda la tripulación, así nadie compite. A veces quien derrota al bicho gana también una curación o munición.
- **Vida:** 100. Sola se regenera hasta 40; el resto se cura con objetos de la bolsa o en la ciudad. El chaleco absorbe el 70 % del daño hasta gastarse.
- **Si caes y queda alguien en pie:** reapareces en el barco a los 7 segundos.
- **Si caen todos:** un solo flotador los salva a todos (se zarpa con 2 y se recargan en la ciudad). Sin flotadores hay **naufragio**: vuelta al último puerto seguro con un 20 % menos de monedas. Armas y mejoras se conservan, y las islas se rellenan, cofres incluidos. El barco no se puede hundir (R15).
- **Los barriles que llevas** se quedan en el suelo si caes, y cualquiera puede recogerlos. Si te vas de la partida o se te corta la conexión, aparecen en la cubierta del barco. En un naufragio se pierden.
- **Hombre al agua:** si te quedas lejos en alta mar, una cuerda te devuelve a cubierta.

**En el lobby**, mientras se arma el grupo: campo de tiro con muñecos y las 12 armas prestadas, para probarlas antes de comprarlas; el Circuito del Delfín, una carrera contra reloj para practicar la movilidad, y la tienda (sección 9).

**El lobby sigue las referencias (R17):** explanada de césped amplia, un camino de piedras que lleva a la zona de los grupos, muelle techado junto al mar con los barcos a la vista, un tablón gigante, farolas y adornos enormes como punto de referencia.

**Curaciones y bolsa (R14 y R16)**

| Objeto | Cura | Caben en un hueco |
|---|---|---|
| Mango | 25 | 3 |
| Coco fresco | 50 | 3 |
| Poción roja | 40 | 3 |
| Poción verde | 80 en 8 segundos, aunque te estén pegando | 3 |
| Poción dorada | Toda la vida | 2 |
| Barril | Nada: es combustible | 1 |

- Los sueltan los bichos y se encuentran en las casas y los cofres de las islas. Lo que más cura, sale menos. La enfermería no los vende, solo te cura en el momento (R38, pregunta 8).
- La bolsa tiene 6 huecos. Se zarpa con 2 mangos.
- `F` (mando `Y`, botón en táctil) usa el **primer** objeto de la bolsa: por eso importa el orden.
- `B` (mando, cruceta abajo; botón en táctil) abre la bolsa: ordenar, curarse o soltar.
- Se suelta todo lo que hay en la bolsa (R44). Queda en el suelo 2 minutos, o sin límite si es un barril, y lo recoge quien quiera. Las armas van siempre contigo.

El número de huecos y lo que cura cada cosa son una propuesta (pregunta 9).

**Logros y coronas (R24), a medias**

| Logro | Premio |
|---|---|
| Pasar el juego | Corona |
| Vencer a todos los jefes | Corona roja |

Las coronas ya existen y se llevan sobre la cabeza, pero todavía no hay forma de ganarlas: falta el final de la historia.
Se conservan para siempre con las insignias de Roblox (badges), que se crean con el juego publicado.

---

## 5. Movilidad

La idea: moverse tiene que ser divertido aunque no haya enemigos, y todo se encadena sin perder impulso.

| Movimiento | Teclado | Mando | Táctil | Detalle |
|---|---|---|---|---|
| Correr | `SHIFT` | palanca a fondo | palanca a fondo | De 28 a 41 studs/s (lo normal en Roblox es 16) |
| Salto y doble salto | `ESPACIO` | `A` | flecha | Con margen de error a tu favor al saltar tarde o pronto |
| Dash | `Q` | `B` | botón DASH | 2 cargas que vuelven cada 1,5 s. Esquiva golpes mientras dura |
| Deslizarse | `C` / `CTRL` | `L1` | botón DESLIZAR | Acelera cuesta abajo |
| Salto de delfín | saltar en el agua | `A` | flecha | Sales disparado, ideal para volver al barco |

Las armas también mueven: el Rompeolas te lanza por los aires, la Gaviota te hace flotar, la Ballenera tiene gancho, y las de filo y el ancla te impulsan.

**Primero, el móvil (R46): hecho, falta probarlo en un teléfono de verdad**

- Se juega con dos pulgares: el izquierdo mueve; el derecho apunta y tiene los botones.
- **Dispara solo** cuando la mira toca un bicho.
- **Ayuda de puntería:** la mira se deja llevar un poco hacia el bicho que ya casi tienes delante. Si giras rápido, no estorba. También ayuda con mando, y no existe con ratón.
- **Atacar y apuntar con el mismo dedo:** desde los botones de atacar y de poder se puede arrastrar sin soltarlos.
- El botón de curarse enseña qué vas a gastar y cuántos te quedan, el de atacar enseña las balas, y otro cambia de arma sin subir el dedo hasta las casillas.
- Diálogos, tiendas, bolsa y barras se recolocan según la pantalla, sin tapar los botones ni la mira. La flecha del objetivo se aparta de todos ellos, y sale en su sitio también en teléfonos con muesca.
- Un bicho pegado a la cámara se vuelve transparente, para no jugar a ciegas.
- Probado en un iPhone 16, un Galaxy A06 (barato y de pantalla baja) y un iPad A16, los tres **simulados** en Studio.

---

## 6. Armas

Cada arma tiene un ataque normal (clic) y un **poder** (clic derecho). Se empieza solo con Chispa, la pistola.

Las otras 11 se consiguen de dos maneras (R49 y R53):

- **Con monedas**, en la armería de una ciudad. Duran lo que dura el viaje. Cada ciudad vende las suyas y las de las anteriores.
- **Con Robux**, en la tienda del lobby: 800 cada una. Se pagan una vez y se llevan desde el comienzo de todas las partidas.

| Puerto | Arma | Tipo | Para qué sirve | Poder | Monedas |
|---|---|---|---|---|---|
| Inicio | **Chispa** | Fuego (revólver) | Certera, premia el punto débil. Nunca se queda sin balas | **Abanico:** vacía el tambor de un tirón | De todos |
| 1.º | **Pistola mejorada** | Fuego | Más rápida que Chispa y con más balas. Tampoco se queda sin munición | **Ráfaga:** vacía el cargador de un tirón | 350 |
| 1.º | **Rompeolas** | Fuego (trabuco) | Brutal de cerca | **Salto de pólvora:** apunta al suelo y sal volando | 450 |
| 1.º | **R15** | Fuego (rifle ligero) | Preciso y fácil de controlar | **Ráfaga certera:** seis balas en el mismo punto | 600 |
| 2.º | **Gaviota** | Fuego (metralleta) | Daño constante; hacia abajo te hace flotar | **Pato bomba:** un patito de hule que rebota y explota | 750 |
| 2.º | **Rompemareas** | Cuerpo a cuerpo (ancla) | Lenta y demoledora, golpea alrededor | **Anclazo:** saltas y caes como un meteorito | 850 |
| 2.º | **AK-47** | Fuego (fusil) | Pega más que el R15 y se controla peor | **Culatazo:** aparta de un golpe todo lo que tengas encima | 950 |
| 2.º | **Rifle** | Fuego | Lento y de largo alcance; al punto débil, el doble | **Tiro perforante:** atraviesa a todos los que pille en fila | 1000 |
| 3.º | **Hacha** (nombre por decidir) | Cuerpo a cuerpo | Sobre todo para lucirla | **Trompo:** giras golpeando alrededor mientras avanzas | 1200 |
| 3.º | **Viento** | Cuerpo a cuerpo (sable) | Combo rápido que te empuja a la pelea | **Tajo relámpago:** atraviesas a todos; si derrotas a uno, se repite al instante | 1250 |
| 3.º | **Ballenera** | Fuego (arponera) | Arpones explosivos de largo alcance | **Gancho:** te lleva volando a donde apuntes | 1400 |
| 3.º | **Espada morada** (nombre por decidir) | Cuerpo a cuerpo | La más cara: su último golpe salta de bicho en bicho | **Luna violeta:** un tajo que sale volando y atraviesa a todos | 1600 |

**Equilibrio (R53).** Ninguna deja atrás a las demás: de la peor a la mejor hay menos del doble de daño, y lo que cambia es para qué sirve cada una.

- Daño por segundo aproximado: Rifle 78 (170 al punto débil), Chispa 89, Ballenera 96 (en área), Pistola mejorada y R15 105, Gaviota 110, Rompemareas 112, Hacha 113, Rompeolas 119 (solo de cerca), AK-47 122, Espada morada 123, Viento 127.
- El cuerpo a cuerpo pega algo más porque obliga a acercarse.
- Las torretas del barco siguen haciendo más daño que cualquier arma de mano.

**La espada morada (R50): hecha**

- **Aspecto:** espada de una mano de acero violeta, sobria, con el filo encendido y chispas que la recorren.
- **Elemento:** el rayo violeta. El cuarto golpe del combo suelta una descarga que salta a 3 bichos cercanos.
- **Animaciones propias:** cuatro golpes seguidos (dos tajos cruzados, un giro completo y uno de arriba abajo), con su estela, su sonido y una pose en reposo.
- **Ataque especial, Luna violeta:** un tajo en forma de media luna que sale volando 75 studs y atraviesa a todos los que encuentra. Se repite cada 5 segundos.
- Todo está hecho por código. Si algún día hay un modelo mejor, basta con dejarlo en `assets/Armas/espada.rbxm`.

**Mejoras y accesorios (por diseñar).** El código ya reserva 4 niveles por arma y 4 huecos (mira, cañón, cargador y empuñadura). Hay tres accesorios de ejemplo desactivados: mira catalejo, cañón de coral y cargador caracola. Falta decidir cuáles queremos, cuánto cuestan y dónde se consiguen.

**El hacha de la tienda del lobby (R26): boceto hecho**

- **Para qué está:** sobre todo para lucirla. No pega más que las demás armas. Desde R53 también se vende por monedas, en el tercer puerto.
- **Aspecto:** hacha nórdica de una mano, sobria y elegante, con pocos colores y buen acabado.
- **Diseño propio:** el hacha de Kratos (God of War) sirve de referencia de estilo, pero no se copian su forma, sus runas ni su nombre. El boceto lleva olas grabadas, un brillo azul de agua y empuñadura de cuero con cordel marinero.
- **En la mano:** animación muy sutil (hecha).
- **Poder:** giras como un trompo 1,3 segundos, golpeando alrededor, y puedes avanzar mientras giras. Se repite cada 5 segundos.
- **Al hacerla, el rendimiento en móvil va primero (R27).** El boceto tiene unos 4200 triángulos. Para la versión final: un solo mesh y un material; de 2000 a 3000 triángulos; texturas de 512×512 como mucho; grabados pintados en la textura; brillo con máscara emisiva, sin luces; al girar, una estela y pocas partículas.
- **Cómo se hace:** el boceto se generó en Studio y está en `assets/Armas/hacha.rbxmx`. La versión final, mejor en Blender: basta con sustituir ese archivo.

---

## 7. Monstruos y jefe

Los diseños siguen el aspecto sobrio del mundo (R42), pero son provisionales. Todos avisan antes de golpear, para que se puedan esquivar.
Cada nivel sube vida, daño y velocidad, y además algunos cambian de comportamiento.

**Un poco más difícil (R47).** Todos los bichos tienen entre un 10 y un 14 % más de vida, pegan un 12 o 13 % más fuerte y son un 3 o 4 % más rápidos que antes. Se nota sobre todo en los niveles 2 y 3. Avisan con el mismo tiempo de siempre: es más duro, no más injusto.

| Bicho | Qué hace | Nivel 1 → 2 → 3 |
|---|---|---|
| **Cangrejo** | Persigue y pellizca | Playero → Musgoso (se parte en más pequeños) → Magma (explota al morir) |
| **Planta** | Torreta fija que escupe | Escupidora → Trillizos (tres disparos) → Ígnea (tres disparos que queman) |
| **Mono** | Lanza fruta por encima de obstáculos | Coquero → Frutero (más fuerte) → Volcánico (deja quemadura) |
| **Tiburón** | Ronda el barco y salta a cubierta a morder. Luego vuelve al agua | Tiburoncín → Martillo (más fuerte) → Blindado (coraza hasta media vida) |
| **Piraña** | Salta a cubierta en grupo | Voladora → Glotona (más fuerte) → Petardo (explota) |
| **Medusa** | Flota en tu camino. Si el barco la roza, trepa a cubierta y va despacio a por alguien hasta explotar | Bomba → Eléctrica → Volcánica (más grandes y dolorosas) |
| **Mini jefe** (sin nombre) | Vive en charcos: se asoma, lanza globos de agua y un chorro que te manda por los aires | Solo nivel 3 |

**Tragamares (villano).** De momento no se puede pelear con él, y es a propósito: es el superdepredador que nos lleva mar adentro.

**Rey Cangrejo.** El jefe del primer prototipo salió de la ruta. Sigue programado por si lo quieres en otra parte (pregunta 10).

**Nadie ataca el barco (R15).** Tiburones, pirañas y medusas suben a cubierta a por la tripulación. Para que se pueda jugar en solitario, prefieren a quien no lleva el timón y nunca hay más de 2 tiburones a bordo (uno, si va una sola persona).

**Pocos bichos al navegar (R36): hecho, con los números propuestos**

- Con más jugadores salen algunos más, pero pocos.
- 2 encuentros por tramo (antes, 3 o 4). En solitario, 1 a 3 bichos por encuentro; +1 bicho por cada 2 tripulantes extra (antes, +0,6 por cada uno).
- Como salen menos, cada bicho de mar suelta más monedas que uno de tierra (sección 9).
- Con tan pocos bichos, torretas y trampas se usan menos. Falta ver jugando si siguen valiendo lo que cuestan.

**Mini jefes (R20 y R21)**

- Los elige y les pone nombre quien dirige el juego. No inventar ninguno.
- Cada uno tiene un ataque especial y una forma de pelear distinta a todos los demás.
- Avisan antes de golpear, como los demás bichos.

| Mini jefe | Dónde | Obligatorio | Ataque especial | Dificultad |
|---|---|---|---|---|
| 1.º (nombre por decidir) | Isla 3 (Volcancito), en el cráter | No | Te tira agua que te manda por los aires | Baja: es el primero. Unos 790 de vida en solitario |

El primero ya se puede jugar. Hasta que elijas cómo es, se ve como un muñeco gris con un signo de interrogación y el rótulo "MINI JEFE".

---

## 8. Barco: La Patita Valiente

Conduce una persona y las demás defienden. Quien lleva el timón puede usar armas de fuego, pero no las de cuerpo a cuerpo ni el gancho.
El turbo (`SHIFT`, `L3` o el botón TURBO) gasta 2,6 veces más combustible. El barco se arrima solo al muelle.
**No tiene vida: nadie lo ataca (R15).** Lo que hay que defender es a la tripulación.

**Barco mucho más grande (R35): hecho**

- Como el de la [captura de la cubierta](referencias/barco-cubierta-timon-y-cielo.png): una barcaza de un solo nivel, con la cubierta ancha y despejada, timón y una caldera con chimenea e indicador de combustible. Diseño propio, con un pato de mascarón.
- Mide 44 × 130 studs: el doble de ancho y de largo que antes (22 × 67).
- Los barriles se echan a mano en la caldera (R43). Si se acaba el combustible, el fuego se apaga.
- Al llevar el timón, la chimenea se vuelve transparente para no tapar la vista.
- No hay que colocar nada a mano: las mejoras del astillero siguen apareciendo solas.
- Más adelante se podrán comprar y equipar diseños de barco distintos (sección 12).

| Mejora | Qué hace | Precio por nivel |
|---|---|---|
| **Torreta automática** (hasta 4) | Dispara sola, primero a lo que quiere saltar a bordo. Cada una hace unos 190 de daño por segundo sin parar, más de lo que sostiene cualquier arma de mano | 800 / 1000 / 1250 / 1500 |
| **Púas de la borda** (trampa) | Todo lo que trepe o salte a cubierta se pincha al pasar (45 de daño) | 200 |
| **Minas de popa** (trampa) | Revientan a los tiburones en el agua, antes de que salten (110 de daño, una cada 5 segundos) | 240 |
| Motor turbo | +18 % de velocidad | 260 / 400 |
| Tanque grande | +50 de combustible máximo | 150 / 240 |

Las mejoras las paga la tripulación entre todos: cada quien aporta lo que quiera.
Estos precios son para una persona. Cada tripulante que zarpa los sube un 60 % (con seis cuestan cuatro veces más), porque todos cobran el botín entero.

---

## 9. Ciudad y economía

| Tienda de Puerto Alegre | Vende |
|---|---|
| Armería El Cañón Feliz (Doña Pólvora) | Las armas de su puerto (sección 6) y munición (20 a 35 el paquete) |
| Enfermería Manguito (Doc Manguito) | Solo curarse ahí mismo, hasta la vida completa (15) (R38) |
| Chalecos Caparazón (Tortugo) | Corcho 40 (60), coral 80 (140), escamas 140 (280) |
| Astillero La Tuerca (Capitana Tuerca) | Mejoras del barco |
| Gasolinera Glu-Glu (Pepe Pipeta) | Combustible: +25 (18) o lleno (55) |

**La moneda vale más (R48): hecho**

- Se gana mucho menos que antes y casi todo cuesta también menos, así que cada moneda se nota: un cangrejo da 4 y curarse cuesta 15.
- Se empieza con 0 monedas.
- Los cofres ya no regalan armas: dan monedas y pociones. Las armas son lo que se compra.

**Pensada para 12 islas (R52).** Cuentas hechas con los números del código para una persona que lo registra todo. No están contrastadas con partidas reales.

| Tramo | Se gana, más o menos | Para qué da en su puerto |
|---|---|---|
| Islas 1 a 3 (hecho) | 1000: bichos de tierra 500, cofres 260, mar 200, casas 80 | Una o dos armas (350 a 600), curarse, gasolina y un chaleco |
| Islas 4 a 6 (por hacer) | 1300, como objetivo | Un arma (750 a 1000), munición y un chaleco |
| Islas 7 a 9 (por hacer) | 1800, como objetivo | Un arma, incluida la espada (1200 a 1600), y algo más |
| Islas 10 a 12 (por hacer) | Por decidir: después ya no hay ciudad | |

- En todo el viaje se ganan unas 4100 monedas y las 11 armas cuestan 10 400: hay que elegir. Quien va en grupo puede repartirse las compras.
- Las torretas son la compra del grupo: cada una cuesta como un arma y se paga entre todos.
- Al hacer las islas 4 a 9 hay que ajustar sus bichos y cofres para llegar a esos totales.

**Quien es dueño del juego (R51): hecho**

- Tiene todas las armas en cada partida, munición infinita y todas las tiendas gratis, incluidas las mejoras del barco. Zarpa con el mejor chaleco, 3 pociones rojas, 3 verdes y 2 doradas.
- El juego lo reconoce solo: es la cuenta que lo publicó. Si se publica desde un grupo, quien manda en él.
- En Studio, el botón "Modo dueño" del panel `P` lo apaga y lo enciende, para probar el juego como lo juega todo el mundo.

**Edificios en vez de puestitos (R33): hecho**

- Cada tienda es un edificio grande, a la escala de la casa de dos pisos de la [plaza](referencias/lobby-escala-plaza.png). Se entra andando: el mostrador está dentro.
- Una misma base que se repite cambiando colores, cartel y adornos (R28). La tienda del lobby usa la misma.

**Tienda del lobby (R25, R26 y R49)**. La atiende Tomasa (nombre provisional).

- Vende las 11 armas que no son la pistola, todas a **800 Robux**. La espada morada y el hacha van delante y se exhiben en la calle.
- Cada una es un pase de juego (Game Pass): se paga una vez y queda para siempre. No es un premio al azar.
- Quien compra un arma la lleva desde la primera isla, con su munición de salida. Es una ventaja, pero ninguna pega el doble que otra (sección 6) y todas se consiguen también jugando.

**Para ponerlas a la venta** (lo tiene que hacer quien publica el juego):

1. Publicar el juego.
2. En Creator Hub → Monetization → Passes, crear 11 pases de 800 Robux, uno por arma.
3. Pegar el número de cada uno en `PASSES`, en `LobbyShopConfig.luau`. Con 0, el arma se enseña pero no se vende.

Mientras tanto, en Studio se pueden probar gratis.

---

## 10. Ambiente

- Tono alegre en el humor: tiendas con nombres graciosos, patitos de hule, adornos gigantes.
- Gráficos sobrios (R30, sección 3).
- **Botones (R31):** como los de la [captura del muelle](referencias/lobby-escala-muelle.png): redondos, oscuros y translúcidos, con borde fino, icono blanco, nombre debajo y la tecla en una esquina. Iconos propios, dibujados por código. Acciones a la derecha, vida y armas al centro, combustible y monedas a la izquierda.
- Peligro sin crueldad: los bichos hacen "pop" y sueltan monedas; caer es "irse a pique".
- Música caribeña que cambia sola: lobby, fiesta, mar, isla, combate, ciudad y jefe.
- Mar adentro el mundo se vuelve más hostil, pero sin perder el humor.

---

## 11. Estado actual

**Jugable de principio a fin:** lobby → Isla Brisa → 3 islas → Puerto Alegre → "Continuará", de 1 a 6 personas, con teclado, mando y táctil.

**Límites conocidos**

- El viaje en servidor propio (R29) solo funciona con el juego publicado: Roblox no deja viajar entre servidores desde el archivo local. Ahí el mar está en el mismo mundo que el lobby y sale un grupo cada vez.
- Tampoco se pueden probar en local la compra de armas con Robux ni las coronas guardadas.
- Si a alguien se le corta la conexión en pleno viaje, pierde sus monedas y sus armas compradas aunque consiga volver con su tripulación.
- No se guarda el progreso: monedas, armas y mejoras duran lo que dura el viaje.
- Personajes, bichos, armas y villano son modelos hechos con piezas simples y animados por código. El del mini jefe es solo un muñeco gris (R21).
- De las 12 islas (R52) hay 3, y una de las 3 ciudades. Las armas del 2.º y el 3.er puerto se pueden probar en el lobby, comprar con Robux cuando haya pases o darse desde el panel de pruebas.
- No hay cinemáticas ni voces.
- Dificultad y precios sin equilibrar con jugadores reales. El mando físico está sin probar.
- Con dos personas a la vez se probó en Studio antes de los cambios R42 a R53; con lo nuevo, y con tres o más, todavía no.

**Rendimiento (R27).** Medido el 2026-12-27 en Studio, girando la cámara en cada sitio y anotando lo peor. La columna del móvil ya incluye los cambios R42 a R53; la del PC es de justo antes. El móvil es un Galaxy A06 **simulado**, con 2 GB de memoria: Studio imita su pantalla, su calidad gráfica y su memoria, pero no lo rápido que es. Falta la prueba en un teléfono de verdad.

| Dónde | Móvil barato simulado | PC, 1920 × 1080, calidad automática |
|---|---|---|
| Lobby | 164 000 triángulos, 283 dibujos | 435 000 y 842 |
| Isla Brisa | 165 000 y 270 | 369 000 y 705 |
| En el barco, junto a Cangrejal | 183 000 y 271 | 412 000 y 708 |
| Cangrejal, a pie | 197 000 y 294 | 385 000 y 698 |
| En el barco, junto a Selva Rebote | 182 000 y 265 | |
| En el barco, junto a Volcancito | 184 000 y 281 | |
| En el barco, frente a la ciudad | 200 000 y 330 | 398 000 y 740 |
| Puerto Alegre | 203 000 y 334 | 489 000 y 902 |

Como referencia, lo que se busca es no pasar de unos 800 000 triángulos y 600 dibujos por cuadro. En móvil se cumple con margen. En PC se pasan los dibujos: casi todos son del mar y el suelo de terreno (763 de los 842 del lobby). En medio de Cangrejal, con sus 20 bichos, nuestros scripts gastan 1,4 milésimas de segundo por cuadro en este PC.

Cómo se consigue: cada jugador solo tiene cargado lo que hay a 1024 studs (menos, si le falta memoria). Más allá se ven siluetas y un mar pintado, y los bichos lejanos se animan menos veces por segundo.

---

## 12. Ideas por explorar

*(El agente `ideas` apunta aquí lo que vaya saliendo. Nada de esto está comprometido.)*

- [ ] Progreso guardado entre partidas.
- [x] Un servidor privado por tripulación, para que haya varios viajes a la vez (hecho: R29).
- [ ] Accesorios y niveles de armas en la armería.
- [ ] Más adelante: diseños de barco distintos para comprar y equipar. Sin precio ni forma de compra decididos.
- [ ] Qué hay detrás de la niebla: las islas 4 a 12, las ciudades 2 y 3 y el jefe final (R52). Cada una con sus bichos y su mini jefe.
- [ ] Vender pociones en la enfermería o en otra tienda (pregunta 8).

---

## 13. Decisiones

*Salvo lo que pidió, decidió o aclaró quien dirige, son propuestas hechas al programar: valen mientras no digas otra cosa.*

| Fecha | Decisión | Motivo |
|---|---|---|
| 2026-12-26 | El Tragamares es invulnerable en este tramo | Es un superdepredador; el objetivo es seguirlo |
| 2026-12-26 | Las monedas no se reparten: cada tripulante recibe el total | Cooperar siempre conviene |
| 2026-12-26 | Las torretas son lo más caro de la tienda y se pagan entre todos | Pedido: supercaras pero supereficientes |
| 2026-12-26 | Las compras del barco suben de precio con la tripulación | Seis personas juntan seis veces más monedas: sin esto, las torretas dejarían de ser caras |
| 2026-12-26 | El barco aguanta más con tripulaciones pequeñas (sin efecto desde R15) | En solitario no se puede conducir, defender y reparar a la vez |
| 2026-12-26 | Los bichos no atacan el barco: suben a por la tripulación (R15) | Pedido por quien dirige |
| 2026-12-26 | El Tragamares se hunde al comienzo y no vuelve hasta el final (R18) | Pedido por quien dirige |
| 2026-12-26 | Mini jefe opcional en la isla 3, con un chorro de agua y poca dificultad (R20) | Pedido: es el primer jefe |
| 2026-12-26 | Los mini jefes y sus nombres los elige quien dirige, y todos pelean distinto (R21) | Pedido por quien dirige |
| 2026-12-26 | El barco no tiene vida: las púas van en la borda y las minas frenan a los tiburones antes de saltar | Si nada lo ataca, reparar y reforzar no sirven |
| 2026-12-26 | Islas con enemigos más grandes, algunas de 2 o 3 pisos, con el jefe en un lugar difícil (R22 y R23) | Pedido por quien dirige |
| 2026-12-26 | Corona por pasar el juego y corona roja por vencer a todos los jefes (R24) | Pedido por quien dirige |
| 2026-12-26 | Hacha de 800 Robux en la tienda del lobby, permanente (R26) | Pedido por quien dirige |
| 2026-12-26 | El hacha es sobre todo estética, de una mano, sobria y elegante, y su poder es girar como un trompo | Pedido por quien dirige |
| 2026-12-26 | El hacha tendrá diseño propio, inspirado en la de Kratos sin copiarla | Vender una copia puede acabar en retirada por derechos de autor |
| 2026-12-26 | El rendimiento en móvil es lo más importante (R27) | Pedido por quien dirige |
| 2026-12-26 | Islas con pocos detalles, y objetos y construcciones reutilizados (R28) | Pedido: maximizar el rendimiento |
| 2026-12-26 | El lobby es general, pero cada tripulación zarpa a un servidor propio (R29) | Pedido por quien dirige |
| 2026-12-26 | Las curaciones se guardan en una bolsa de 6 huecos, se usan cuando quieras y se pueden soltar para otra persona | Propuesta del prototipo, a falta de respuesta (preguntas 8 y 9) |
| 2026-12-26 | El mini jefe ocupa el sitio del Rey Cangrejo, que sale de la ruta | Propuesta del prototipo (pregunta 10) |
| 2026-12-26 | Al cráter del mini jefe se llega con los movimientos básicos | Propuesta del prototipo (pregunta 15) |
| 2026-12-26 | Los tiburones prefieren a quien no lleva el timón, con 2 a bordo como mucho | Sin esto, en solitario no se podía conducir y pelear a la vez |
| 2026-12-26 | Una corriente devuelve el barco a la ruta | El mar construido tiene un límite, y se podía navegar hasta salirse |
| 2026-12-26 | Las islas lejanas se ven como siluetas | Mundo grande sin cargar el móvil (R27) |
| 2026-12-26 | Gráficos sobrios, con texturas y formas menos redondas; botones y muelle como en las referencias (R30 a R32) | Pedido por quien dirige |
| 2026-12-26 | Las tiendas pasan a ser edificios grandes (R33) | Pedido por quien dirige |
| 2026-12-26 | La ciudad de checkpoint se divide en 2 y el barco entra por en medio (R34) | Pedido por quien dirige |
| 2026-12-26 | Barco muchísimo más grande y pocos bichos al navegar (R35 y R36) | Pedido por quien dirige |
| 2026-12-26 | No se coloca equipo a mano en el barco; "equipar" será para diseños que se compren más adelante | Lo aclaró quien dirige |
| 2026-12-26 | La clínica solo ofrece curarse (R38) | Pedido por quien dirige |
| 2026-12-26 | Desaparecen el botiquín y el flotador extra | Lo decidió quien dirige |
| 2026-12-26 | Islas más bien planas, con relieve en bloques, casas para lootear y puentes (R39 y R40) | Pedido por quien dirige |
| 2026-12-26 | Solo el lugar del jefe es súper distintivo; el bosque es de algunas islas (R41) | Pedido por quien dirige |
| 2026-12-26 | Las casas dan monedas (sueltas o en cofres), mangos, cocos, munición y a veces combustible | Lo decidió quien dirige |
| 2026-12-26 | El diseño nuevo de isla se prueba primero solo en Cangrejal | Pedido por quien dirige |
| 2026-12-26 | El Cangrejal nuevo va sin bosque denso | Lo decidió quien dirige |
| 2026-12-26 | Cielo siempre claro al navegar de día, sin ser demasiado alegre (R37) | Pedido por quien dirige |
| 2026-12-27 | Aspecto, mar, barco, muelles, tiendas y botones cambian en todo el juego; el relieve con casas y puentes, solo en Cangrejal | Propuesta al programar: la prueba es solo de la isla |
| 2026-12-27 | En el lobby y en Puerto Alegre, lo que sube también son bloques | Propuesta: es lo que se ve en las capturas |
| 2026-12-27 | Los vecinos de Cangrejal se mudaron por los cangrejos: por eso hay casas vacías que registrar. Lo cuenta la Abuela por radio | Propuesta: que registrar casas tenga sentido sin robarle a nadie |
| 2026-12-27 | Los bichos suben rampas, entran en las casas y no pegan a través de paredes. Si los empujas de un bloque, caen | Propuesta: con casas y alturas, hacía falta en todas las islas |
| 2026-12-27 | Cada bicho de mar suelta más monedas; precios sin tocar | Propuesta: salen menos (R36) y se ganaba mucho menos |
| 2026-12-27 | Tras un naufragio solo vuelven los encuentros que quedan por delante del puerto | Propuesta: antes volvían también los ya pasados |
| 2026-12-27 | La munición espera en la casa hasta que la toque alguien con un arma que la use | Propuesta. Cambiada el mismo día: ver más abajo |
| 2026-12-27 | En táctil se oculta la lista de jugadores de Roblox | Propuesta: tapaba las armas y se quedaba con los toques |
| 2026-12-27 | Personajes, monedas y botín con el aspecto del mundo nuevo (R42) | Pedido por quien dirige |
| 2026-12-27 | Los barriles van a la bolsa y se echan a mano en el barco (R43) | Pedido por quien dirige |
| 2026-12-27 | Se tira cualquier botín, pero no las armas (R44) | Pedido por quien dirige |
| 2026-12-27 | Pociones (R45), juego pensado sobre todo para móvil (R46) y un poco más difícil (R47) | Pedido por quien dirige |
| 2026-12-27 | La moneda vale más (R48) y las 11 armas que no son la pistola se venden por Robux al mismo precio (R49) | Pedido por quien dirige |
| 2026-12-27 | Espada morada (R50) y todo gratis para quien es dueño (R51) | Pedido por quien dirige |
| 2026-12-27 | 12 islas hasta el jefe final (R52), con las armas repartidas entre las tres ciudades y la espada en la tercera (R53) | Pedido por quien dirige |
| 2026-12-27 | El precio común es 800 Robux | Propuesta: es el que ya se había pedido para el hacha |
| 2026-12-27 | Se empieza solo con la pistola. El sable Viento pasa a la tercera ciudad | Propuesta: se pidió vender todas las armas menos la pistola, y "la espada" después de la 9.ª isla |
| 2026-12-27 | Pistola mejorada, Rompeolas y R15 en la 1.ª ciudad; Gaviota, Rompemareas, AK-47 y Rifle en la 2.ª; Hacha, Viento, Ballenera y Espada morada en la 3.ª | Propuesta: en cada ciudad hay algo de cerca y algo de lejos, y de más barato a más caro |
| 2026-12-27 | Los cofres dan monedas y pociones en vez de armas | Propuesta: si las armas se regalan, la moneda no vale. Se deshace con `Weapon = "id"` en el cofre, en `RouteConfig.luau` |
| 2026-12-27 | El hacha también se vende por monedas, en la 3.ª ciudad | Propuesta: que todas las armas se puedan conseguir jugando |
| 2026-12-27 | Cada barril ocupa un hueco entero, y si caes se queda en el suelo | Propuesta: que llevarlo hasta el barco sea parte del juego |
| 2026-12-27 | La munición de las casas solo sale si alguien lleva un arma que la gaste | Propuesta: en la primera partida no servía de nada |
| 2026-12-27 | Quien es dueño puede apagar su modo en Studio, con el panel de pruebas | Propuesta: hace falta para probar la dificultad y los precios de verdad |

---

## 14. Preguntas abiertas

1. ¿Cómo termina la historia: se vence al Tragamares, se le engaña o se vuelve aliado?
2. *Respondida: 12 islas y tres ciudades, tras la 3.ª, la 6.ª y la 9.ª (R52).*
3. Además de las coronas y las armas de pago, ¿se conserva algo al volver al lobby: monedas, armas compradas en los puertos, aspectos, nada?
4. Habrá varios mini jefes, todos distintos: ¿uno por cada tramo de 3 islas?
5. Niveles y accesorios de armas: ¿cuánto cuestan, dónde se consiguen y duran un viaje o para siempre?
6. ¿Las trampas (púas y minas) también deben ser supercaras, como las torretas? Hoy cuestan 200 y 240.
7. ¿Naufragar debería doler más? Hoy se pierde el 20 % de las monedas, pero los cofres vuelven a llenarse.
8. ¿Se venden pociones en alguna tienda? *Hoy: no. Se encuentran, y la enfermería solo ofrece curarse (R38).*
9. Inventario: ¿están bien 6 huecos? ¿"Tirar" es soltar en el suelo o lanzar? *Hoy: 6 huecos y se suelta en el suelo. Las armas no se tiran (R44).*
10. Primer mini jefe: ¿cómo se llama y cómo es? ¿Sustituye al Rey Cangrejo o el Rey se queda en otra parte? *Hoy: ocupa su sitio, sin nombre y con aspecto de muñeco gris.*
11. Sin ver al Tragamares, ¿cómo se nota que sigue siendo el superdepredador que vamos persiguiendo? *Hoy: solo por lo que cuentan por radio.*
12. ¿Cómo se llaman el hacha y la espada morada? *Hoy: "Hacha" y "Espada morada".*
13. *Respondida: la tienda del lobby vende todas las armas menos la pistola (R49).*
14. Corona roja: ¿hay que vencer a todos los jefes en una sola partida o vale juntarlos en varias? ¿Cuenta el Tragamares? ¿La recibe toda la tripulación?
15. ¿Al escondite del jefe se tiene que poder llegar solo con los movimientos básicos, sin armas compradas? *Hoy: sí.*
16. ¿Se quedan los hongos que te lanzan (Selva Rebote) y la lava (Volcancito)? *Hoy: sí, esas islas no se han rehecho.*
17. *Resuelta: la munición solo sale si alguien lleva un arma que la gaste.*
18. ¿Convence el Cangrejal nuevo para llevar ese diseño a las demás islas? ¿Cuáles llevan bosque?
19. Las islas 10 a 12 no tienen ciudad detrás. ¿En qué se gastan las monedas que se ganen ahí? *Una salida: que el tramo final dé pociones y munición en lugar de monedas.*
20. "La espada" que pediste para después de la 9.ª isla, ¿es la morada, el sable Viento o las dos? *Hoy: las dos están en la 3.ª ciudad.*
