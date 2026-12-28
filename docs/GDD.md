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
| R7 | 6 tipos de armas (4 de fuego y 2 cuerpo a cuerpo) superdivertidas de usar | Hecho. Con R49, R50, R53 y R68 ya son 13 |
| R8 | Hay que conseguir combustible para el barco | Hecho |
| R9 | Cada 3 islas, un punto de reaparición seguro en una miniciudad: comprar armas y munición, curarse, chalecos y mejoras del bote (trampas y torretas automáticas, supercaras pero supereficientes) | Hecho: cuatro ciudades |
| R10 | Código preparado para mejorar armas y ponerles accesorios | Hueco listo, sin contenido |
| R11 | Ambiente alegre | Hecho |
| R12 | Movilidad superbuena y rápida | Hecho |
| R13 | Este documento, un agente para ideas y mejoras que pueda escribir en él, y otro para resolver dudas | Hecho |
| R14 | Curaciones | Hecho: objetos que curan, bolsa y enfermería |
| R15 | Los animales no atacan el barco: siempre que se pueda, se suben a atacar a la tripulación. El barco no tiene vida | Hecho |
| R16 | Manejar el inventario y tirar objetos | Hecho: bolsa de 6 huecos |
| R17 | El mundo se ve de grande, respecto al personaje, como en las capturas de referencia. El lobby de grupos, parecido a ellas | Hecho. Falta tu visto bueno sobre la escala |
| R18 | Al comienzo, el Tragamares se hunde al fondo y se va del mapa. No vuelve hasta el final | Hecho |
| R19 | Una flecha indica el camino a la siguiente isla | Hecho: flecha verde arriba en pantalla, con el nombre y los metros |
| R20 | En la 3.ª isla hay un mini jefe opcional | Hecho, sin nombre ni aspecto propio: los eliges tú |
| R21 | Los mini jefes y sus nombres los elige quien dirige. Cada uno tiene un ataque especial y pelea distinto a los demás | Hecho con ocho. Falta el nombre y el aspecto del primero, y tu visto bueno sobre los de las islas 7 a 12, que son propuestas (R62) |
| R22 | Las islas con enemigos y botín son más grandes, a la escala de las capturas. Algunas tienen 2 o 3 pisos | Hecho |
| R23 | En las islas con jefe, el jefe está en un lugar especial, más difícil de alcanzar | Hecho: el cráter de Volcancito, la guarida de la isla 6 y las arenas de las islas 7 a 12 |
| R24 | Corona por pasar el juego. Corona roja por vencer a todos los jefes, como logro | Cambió con R71: la roja es ahora de las 10 personas con más victorias. A quien vence a todos los jefes le toca una dorada con rubíes (propuesta, pregunta 32) |
| R25 | En el lobby, una tienda con 6 objetos | Cambió con R49: vende las 11 armas que no son la pistola. Y con R81: cada una, en grande |
| R26 | El primer objeto es un hacha de una mano, sobre todo estética: muy bonita, sobria y elegante, al estilo de la de Kratos. Su poder es girar como un trompo. Cuesta 800 Robux y quien la compra la tiene desde el comienzo en cada partida | Boceto hecho. Falta el modelo definitivo y, para venderla, publicar el juego |
| R27 | El juego tiene que ir bien en móvil. Es lo más importante | Medido en un móvil barato **simulado** (sección 11). Falta probarlo en uno de verdad |
| R28 | Las islas llevan pocos detalles y reutilizan objetos y construcciones, para rendir mejor | Hecho |
| R29 | El lobby es de todos, pero al zarpar cada tripulación va totalmente aparte de las demás | Hecho: cada viaje tiene su propio servidor y nadie más puede entrar. Solo se nota con el juego publicado |
| R30 | Gráficos más sobrios, como en las referencias: superficies con más textura y formas menos redondas. El humor de R11 se mantiene | Hecho. Falta tu visto bueno |
| R31 | Botones como los de las referencias | Hecho, con iconos propios |
| R32 | Un muelle más parecido al de la referencia | Hecho |
| R33 | Las tiendas son edificios mucho más grandes, no puestitos | Hecho |
| R34 | La ciudad donde se guarda el punto de reaparición está dividida en 2, y el barco entra por en medio | Hecho: Puerto Alegre y sus tres copias |
| R35 | El barco es muchísimo más grande, como el de la referencia | Hecho: 44 × 130 studs, el doble de ancho y de largo que antes |
| R36 | Al navegar hay pocos bichos. Suben con la cantidad de jugadores, pero poco | Hecho: 2 encuentros por tramo. Falta probarlo con 3 personas o más |
| R37 | Navegando de día, el cielo siempre es claro, sin llegar a ser demasiado alegre | Hecho. Las excepciones son las islas 4 a 6 (R57), el sitio de cada jefe y la batalla final |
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
| R52 | Serán 12 islas hasta el jefe final, y la economía se equilibra para eso. Las demás islas todavía no se hacen | Hecho: las 12 islas, los puertos y el jefe final (R62 a R68) |
| R53 | En las islas de descanso se venden una pistola mejorada, el R15, el AK-47 y el rifle, con precios y sin ser demasiado fuertes. La espada, después de la 9.ª isla (tercer puerto). Las demás armas, bien repartidas | Hecho (sección 6) |
| R54 | El segundo jefe es La Viuda Coronada, una araña viuda negra de estilo acuático, con un casco muy exótico que le protege la cabeza. Su punto débil es la barriga. Es superágil y rápida, pero de vez en cuando se queda quieta, pensando en quien juega en móvil | Hecho, con dificultad moderada (sección 7). Falta tu visto bueno |
| R55 | Tiene 2 ataques especiales: el casco se ilumina en rojo y lanza un láser; y lanza telarañas que, si te atrapan, hacen que te ataquen arañas pequeñas. Te sueltas con el dash o rompiendo tus compañeros la tela, y si no, se rompe sola a los 3 segundos | Hecho (sección 7) |
| R56 | Sus 3 niveles van de arañas, sin pasarse. Reutilizan los elementos del ambiente y solo añaden telarañas. La isla del jefe va acorde a él | Hecho (sección 3). Falta tu visto bueno |
| R57 | En esos 3 niveles hay menos luz de lo normal: un poco nublado | Hecho (sección 3) |
| R58 | La vida del jefe va según la cantidad de jugadores | Hecho con todos los jefes (sección 7) |
| R59 | De momento, todos los jefes de las islas son opcionales | Hecho con los ocho |
| R60 | La segunda ciudad segura (puerto 2, tras la isla 6) es una copia de la primera | Hecho (sección 3). Falta su nombre |
| R61 | En la segunda ciudad se venden armas mejores. La espada sigue en la tercera. Los precios van acorde: no es fácil comprar si te saltas islas o peleas poco | Hecho (secciones 6 y 9). Falta tu visto bueno sobre los precios |
| R62 | Las 6 islas siguientes (7 a 12), con sus ciudades seguras. Lo importante son los jefes: conceptos interesantes, con ataques y habilidades únicos. Los detalles de las islas y de sus personajes pueden cambiar | Hecho: un jefe por isla (sección 7). Los nombres y las ideas son propuestas (pregunta 27) |
| R63 | Cada jefe de isla es más difícil que el anterior y da mejores recompensas | Hecho, medido con el robot (sección 7) |
| R64 | La pelea del jefe final es difícil y épica, en ataques y en sonido. Se pelea moviendo el barco, que ahí tiene combustible infinito | Hecho: la batalla contra el Tragamares (sección 7) |
| R65 | Al derrotarlo sale un bicho que lo controlaba. Con él se pelea en tierra firme: es ligero, superrápido y algo difícil | Hecho: Su Piojeza (sección 7) |
| R66 | En la isla de esa pelea hay curaciones según cuántos jugadores haya | Hecho: el botiquín de El Faro Viejo (sección 7) |
| R67 | El juego termina al recoger el botín | Hecho: al abrir el último cofre |
| R68 | Un jefe da una espada de fuego antes del jefe final | Hecho: Forjamares, en la isla 12 (sección 6) |
| R69 | Quien creó el juego le da armas a quien quiera, de manera permanente, temporal o solo por una partida, y a esa persona le llega un aviso | Hecho (sección 9). Falta probarlo con más gente y con el juego publicado |
| R70 | Un Salón de la Fama con las primeras personas que pasaron el juego | Hecho (sección 4). Quienes lo pasaron antes de este cambio se apuntan a mano: falta su lista (pregunta 31) |
| R71 | Una tabla con la gente que más veces ha pasado el juego. El top 10 lleva una corona roja, y la tabla lo enseña: con sus personajes o dibujándola | Hecho, de las dos maneras (sección 4). Falta verlo con el juego publicado |
| R72 | El lobby cambia para darle sitio a esa tabla, con menos ruido y el cielo un poco más nublado | Cambió con R79 y R80: el lobby es otro |
| R73 | Más munición y menos pociones | Hecho (secciones 3 y 4) |
| R74 | Cuando alguien conduce el barco, los demás no sienten tirones | Hecho (sección 8). Falta probarlo con más gente y con el juego publicado |
| R75 | Se puede nadar | Hecho (sección 5) |
| R76 | En el teléfono, que no se cambie de arma ni se dispare sin querer al mover la cámara. Y que los botones estén lo mejor colocados posible | Hecho (sección 5). Falta probarlo en un teléfono de verdad |
| R77 | Los jefes tienen secuaces, y más cuanta más gente juegue. Desde la 7.ª isla | Hecho (sección 7). Falta tu visto bueno sobre sus frases |
| R78 | Los jefes tienen un 17 % más de vida | Hecho con todos (sección 7) |
| R79 | El lobby, hecho en Blender: más acogedor, limpio y ordenado, muy cercano a la captura de la tarde morada | En el juego (secciones 3 y 4), con piezas de Roblox: de momento gusta así, y lo más importante eran los colores. Subir las mallas queda como opción |
| R80 | El Salón de la Fama es un edificio: las primeras personas en pasar el juego, el top 10 en grande y el top 50 aparte. El top 10, también en otro sitio | Hecho (sección 4). Falta verlo con el juego publicado |
| R81 | En la tienda del lobby, los artículos se ven en grande y con sus características | Hecho (sección 9) |

**Orden de pruebas:** lobby → movilidad y primeras 3 islas con la primera ciudad → conceptos de las armas.

**Próximos cambios grandes** (fuera del prototipo): historia, animaciones, jugabilidad y mundo (ambiente y construcción).

---

## 2. Historia

**Premisa.** En Isla Brisa se celebra la Fiesta del Faro, cuya luz guía a todos los barcos. La tripulación tiene el honor de encenderlo... y del mar salta el **Tragamares**, que se traga la luz. Nada le hace un rasguño, pero todo lo que come le brilla en la panza. Después se hunde con ella y nadie sabe dónde duerme. Hay que subirse a La Patita Valiente, buscarlo mar adentro y recuperar la luz.

**Personajes**

| Quién | Papel |
|---|---|
| Tragamares | Gigante, glotón y burlón. Aparece al comienzo, se traga la luz, se hunde y no vuelve hasta la batalla final. Al vencerlo se descubre que no era el villano |
| Su Piojeza | La villana de verdad (propuesta): un piojo de mar con corona que vivía en la lengua del Tragamares y lo manejaba con hilos hechos de luz robada. Existe un bicho parecido: se come la lengua de un pez y se queda en su lugar |
| Abuela Marea | Mentora. Presta su brújula, cuya flecha apunta a la siguiente isla, y luego habla por radio |
| Farero Lucio | Cuida el faro de Isla Brisa |
| Capitana Tuerca | Lleva los astilleros. En el puerto 4 prepara el barco para la batalla final |

**Lo que se juega hoy**

1. Fiesta en Isla Brisa: subir al faro y tocar la campana.
2. Se enciende la luz, tiembla el agua y el Tragamares se la traga.
3. Se hunde y desaparece. Su oleaje llena la playa de cangrejos: defender la isla.
4. Al barco: tomar el timón y seguir la flecha.
5. Tres islas cada vez más peligrosas. En la tercera hay un mini jefe opcional.
6. Puerto Alegre, la primera ciudad segura.
7. Se nubla: tres islas de arañas y telarañas. En la última espera La Viuda Coronada, opcional.
8. Se despeja y aparece el puerto 2, la segunda ciudad segura, con armas mejores.
9. Tres islas con un jefe en cada una: El Inquilino, Maestro Chasquido y La Manta Eléctrica. Después, el puerto 3.
10. Otras tres: El Gran Pulpini, El Farolero y Forjamares, que suelta la espada de fuego.
11. Puerto 4: al barco le montan seis cañones y una caldera que no se apaga.
12. **La Dentadura:** el Tragamares sale del fondo. Batalla en alta mar, moviendo el barco.
13. Vencido, tose... y de su boca sale Su Piojeza, que huye de un salto a El Faro Viejo.
14. **El Faro Viejo:** pelea con ella en tierra. Al vencerla se rompen los hilos que ataban el faro.
15. En su trono está el cofre con la luz. Al abrirlo se enciende el faro, amanece, el Tragamares vuelve dando saltos, ya como amigo, y sale el "FIN" con la corona de cada quien. De ahí, al lobby.

Los diálogos salen en pantalla sin cinemáticas, salvo tres escenas cortas en el final.

**El Tragamares desaparece (R18)**

- Se traga la luz, se hunde al fondo y se va del mapa. Vuelve en la batalla final.
- No deja estela ni salta sobre las islas: el camino lo marca la flecha (R19).
- Que lo seguimos persiguiendo solo se nota en lo que cuentan la Abuela y el Farero (pregunta 11).
- Una pista de que alguien lo maneja (propuesta): en mitad de la batalla le salen de la boca piojitos con corona.

---

## 3. Mundo y ruta

La ruta va en línea hacia mar adentro. Entre paradas hay algo más de 20 segundos a toda máquina, sin contar peleas.

**El juego completo (R52):** 12 islas, una ciudad con punto seguro cada 3 y, después de la última, el jefe final. Está todo hecho:

| Parada | Nivel | Qué la hace distinta | Cofre |
|---|---|---|---|
| **Isla Brisa** (inicio) | 1 | Fiesta, faro y campana | |
| **Cangrejal** | 1 | Plana, con el relieve en bloques: casas vacías con botín, puentes entre las cimas y el cofre en la más alta. La isla para aprender | 50 monedas, munición y 1 poción roja |
| **Selva Rebote** | 2 | Tres pisos a los que se sube con hongos que te lanzan por los aires | 80 monedas, munición y 1 poción verde |
| **Volcancito** | 3 | Tres pisos: playa, terraza con ríos de lava que quema y te hace rebotar, y cráter. En el cráter espera el mini jefe | 130 monedas, munición y 1 poción dorada (hay que vencer al mini jefe) |
| **Puerto Alegre** (ciudad) | | Zona segura partida en dos por un canal: tiendas y punto de reaparición | |
| **Isla 4** (nombre por decidir) | 4 | Dos pisos: un bosque con una laguna en medio y dos mesetas unidas por un puente. Aquí empiezan las arañas | 90 monedas, munición y 1 poción roja |
| **Isla 5** (nombre por decidir) | 4 | Tres pisos: un cañón lleno de telarañas, que se cruza por dentro o por arriba, de cresta en cresta, y la cima | 110 monedas, munición y 1 poción verde |
| **Isla 6** (nombre por decidir) | 4 | Tres pisos: playa, dos terrazas y, en lo alto, la guarida de La Viuda Coronada | 260 monedas, munición, 1 poción dorada y 1 verde (hay que vencer a la jefa) |
| **Puerto 2** (ciudad, nombre por decidir) | | Zona segura: una copia de Puerto Alegre, con armas mejores en su armería | |
| **Bahía Chatarra** (isla 7) | 5 | Un cementerio de barcos. En la Cala de los Restos vive El Inquilino | 300 monedas, munición, 1 poción verde, 1 dorada y 1 corazón |
| **Isla Compás** (isla 8) | 5 | Un teatro al aire libre: por un teclado de piano se sube a El Tablado, un suelo de 25 losas donde dirige Maestro Chasquido | 340 monedas, munición, 1 poción verde, 1 dorada y 1 corazón |
| **Isla Calambre** (isla 9) | 5 | En lo más alto, un llano con cuatro mástiles donde duerme La Manta Eléctrica | 380 monedas, munición, 2 pociones verdes, 1 dorada y 1 corazón |
| **Puerto 3** (ciudad, nombre por decidir) | | Otra copia. Aquí se venden las dos espadas | |
| **Isla Chistera** (isla 10) | 6 | Un circo abandonado: una escalera de cartas gigantes lleva a La Carpa de El Gran Pulpini | 440 monedas, munición, 2 pociones verdes, 1 dorada y 1 corazón |
| **Isla Candil** (isla 11) | 6 | Un bosque muerto y La Sima, un pozo sin luz con un cofre en medio... que es El Farolero | 500 monedas, munición, 2 pociones verdes, 1 dorada y 1 corazón |
| **Isla Yunque** (isla 12) | 6 | Un volcán convertido en taller: por yunques gigantes se sube a La Fragua de Forjamares | 600 monedas, munición, 2 pociones verdes, 2 doradas y **la espada de fuego** |
| **Puerto 4** (ciudad, nombre por decidir) | | La última copia: aquí preparan el barco para la batalla final | |
| **La Dentadura** (alta mar) | 7 | Cinco colmillos de roca y el Tragamares. Se pelea desde el barco | |
| **El Faro Viejo** (última isla) | 7 | Un faro torcido, atado con hilos, y a sus pies la plaza de Su Piojeza | 1000 monedas y la luz del faro. Al abrirlo termina el juego |

Los cofres de las islas 7 a 12 piden vencer a su jefe. Cada **corazón** da 10 de vida máxima a toda la tripulación hasta el final del viaje (propuesta). Hay uno por isla: tras un naufragio no se repite.

La **munición** de los cofres (R73) es para todas las armas de cada persona que la gasten: de media caja en la isla 1 a caja y media en la 12.

**En mar abierto** salen pocos bichos (R36): tiburones, pirañas voladoras y medusas bomba, dos veces por tramo. Van a más a medida que avanzas: el tramo más duro es el último.

**La ruta es un pasillo.** Si el barco se aleja demasiado, una corriente lo trae de vuelta: así nadie llega al borde del mar construido.

**Aspecto sobrio (R30): hecho**

- Colores apagados. Personajes, bichos, monedas y botín siguen el mismo aspecto (R42): bloques con textura, pocas piezas y brillo solo en lo que brilla. Cada personaje lleva su cara, su ropa y algo de su oficio, y sale en un retrato cuando habla o atiende.
- Texturas en suelo, madera, piedra y tejados, con los materiales de Roblox: pesan poco en móvil (R27).
- Pocas esferas, cilindros y contornos circulares. Rocas, islas y adornos angulosos e irregulares.
- **Muelle (R32):** como el [del muelle](referencias/lobby-escala-muelle.png): madera oscura, postes finos, techo azul grisáceo, faroles y un cartel colgados, tablas separadas.
- **Cielo (R37):** azul suave con muchas nubes blancas y grises, y un horizonte que se funde en azul. Siempre claro al navegar de día. En el lobby, una tarde morada y nublada, con ventanas y faroles encendidos (R79). Solo hay noche un momento, en el final.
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
- Los puertos 2, 3 y 4 son copias exactas (R60): los mismos edificios, tiendas y tenderos. Solo cambian el nombre del cartel y lo que vende la armería. Lo que se retoque en Puerto Alegre cambia también en ellos.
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

- Las islas con enemigos y botín miden entre 280 y 300 studs de radio (antes, entre 185 y 200). De punta a punta son unos 15 segundos corriendo.
- Cangrejal tiene cimas a tres alturas; Selva Rebote, Volcancito y las islas 5 y 6, 3 pisos; la isla 4, 2.
- El mini jefe espera en el cráter. A la terraza se sube andando; al cráter, por una ruta de plataformas o por un géiser escondido. A la guarida de la isla 6, igual, con un hongo escondido en vez del géiser. A las dos se llega con los movimientos básicos.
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
- Cada casa da siempre monedas: 6 sueltas o, una de cada cinco veces, un cofre con 20. Aparte, una cosa más al azar en las de un piso y tres en las de dos. De esas, una de cada tres es munición y una de cada nueve, una poción (R73).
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

**Segundo tramo: las islas de la araña (R56 y R57), hechas**

- Son las islas 4, 5 y 6. El jefe está en la 6.ª. Los nombres están por decidir (pregunta 25).
- Tema de arañas, sin pasarse: menos de la mitad de los bichos de cada isla son arañas. El resto son los de siempre.
- Se construyen con las mismas piezas que las demás islas (R28). Lo único nuevo del ambiente es la decoración de telarañas: cuelgan entre árboles secos, bajo los puentes y de lado a lado del cañón. Son solo adorno: no frenan ni paran los tiros.
- Menos luz de lo normal y cielo un poco nublado. Se va cerrando al salir de Puerto Alegre, también navegando, y se despeja al acercarse al puerto 2 (propuesta, pregunta 23).
- La isla del jefe va acorde a la araña: la guarida es un cráter rodeado de colmillos de roca, con telarañas entre ellos y otra enorme en el suelo. Es el lugar distintivo del tramo (R41).
- El relieve es como el de Selva Rebote y Volcancito. Los bloques, las casas con botín y el resto del diseño de Cangrejal esperan a tu visto bueno (pregunta 18).
- Quien naufraga en este tramo vuelve a Puerto Alegre. Después está el puerto 2: desde ahí, los naufragios vuelven a él.

**Tercer y cuarto tramo: las islas 7 a 12 (R62), hechas**

- Lo que importa son sus jefes (sección 7). Las islas se hicieron con las piezas de siempre (R28), para poder cambiarlas sin pena: una playa, una meseta con su escalera y, en lo alto, el lugar del jefe, que es lo único distintivo (R41).
- El relieve es como el de Selva Rebote. El de Cangrejal sigue esperando tu visto bueno (pregunta 18).
- Se navega de día y con el cielo claro (R37). Cada jefe tiene su propia luz, que solo se nota al acercarse a él: tormenta en la isla 9, oscuridad en La Sima, resplandor de fragua en la 12.
- A todos los jefes se llega con los movimientos básicos, sin armas compradas.

**La Dentadura y El Faro Viejo: el final, hecho**

- Es lo único de este encargo donde el mundo se cuidó de verdad: cinco colmillos de roca de 66 studs que salen del mar, con barcos naufragados entre ellos, y al fondo el faro torcido.
- La batalla empieza al llegar. Mientras dura, el barco no puede salir de esa zona.
- Al vencer al Tragamares, el muelle de El Faro Viejo pasa a ser el punto seguro: quien naufraga contra Su Piojeza no repite el mar.
- **El cielo cuenta la historia (propuesta):** tormenta en la batalla, calma al vencerlo, noche al abrir el cofre y amanecer cuando se enciende el faro.

---

## 4. Cómo se juega

**El bucle:** navegar → pelear en cubierta → desembarcar por barriles, el cofre y lo que haya en las casas → echar los barriles en la caldera → cada 3 islas, gastar en la ciudad.

- **Tripulación:** en el lobby te subes a un muelle y ya eres del grupo. Quien llega primero es capitán, elige el tamaño (1 a 6) y da la orden de zarpar. Los bichos tienen un 35 % más de vida por cada tripulante extra.
- **Cada tripulación, aparte (R29):** el lobby lo comparte todo el mundo. Al zarpar, el grupo pasa entero a un servidor propio, solo con el mar. Nadie de fuera puede entrar en ese viaje, y puede haber muchos a la vez. Al terminar, todos vuelven al lobby.
- **Combustible (R43):** cada barril da 20 (el tanque es de 100). Se recoge pulsando, ocupa un hueco entero de la bolsa y se echa en la caldera del barco: una pulsación mete los que hagan falta. Sin combustible se rema muy despacio. Cada isla pide 2 barriles, pero se puede pasar de largo si te alcanza. Desde el puerto 4, la caldera ya no se apaga nunca (R64).
- **Botín:** las monedas de cada bicho y de cada cofre las recibe entera toda la tripulación, así nadie compite. Quien derrota al bicho gana a veces munición (una de cada tres, si lleva un arma que la gaste) o una curación (una de cada ocho). Los secuaces de los jefes no dan monedas, pero sueltan munición dos de cada tres veces.
- **Vida:** 100, y 10 más por cada corazón que dan los cofres de las islas 7 a 11 (hasta 150, solo durante ese viaje). Sola se regenera hasta el 40 %; el resto se cura con objetos de la bolsa o en la ciudad. El chaleco absorbe el 70 % del daño hasta gastarse.
- **Si caes y queda alguien en pie:** reapareces en el barco a los 7 segundos.
- **Si caen todos:** un solo flotador los salva a todos (se zarpa con 2 y se recargan en la ciudad). Sin flotadores hay **naufragio**: vuelta al último puerto seguro con un 20 % menos de monedas. Armas y mejoras se conservan, y las islas se rellenan, cofres incluidos. El barco no se puede hundir (R15).
- **Los barriles que llevas** se quedan en el suelo si caes, y cualquiera puede recogerlos. Si te vas de la partida o se te corta la conexión, aparecen en la cubierta del barco. En un naufragio se pierden.
- **Hombre al agua:** se nada con libertad, también lejos del barco (R75). La cuerda que devuelve a cubierta es solo para quien se queda atrás en alta mar: si el barco se le aleja, o a 260 studs aunque esté parado. Avisa 3 segundos antes.

**En el lobby**, mientras se arma el grupo: campo de tiro con muñecos y las 12 armas que se venden, prestadas para probarlas; el Circuito del Delfín, una carrera contra reloj para practicar la movilidad, y la tienda (sección 9).

**El lobby es una plaza al atardecer (R79) y presume de quienes ganan (R70, R71 y R80):** se aparece mirando al mar. Delante, un camino de losas y la hoguera; a la derecha, el Salón de la Fama; a la izquierda, la tienda; al fondo, el muelle techado con las tres tripulaciones y sus barcos.

- **El Salón de la Fama** es un edificio en el que se entra. Al fondo, el top 10 en grande y, debajo, las estatuas de las tres personas con más victorias. En una pared, las 10 primeras que pasaron el juego; en la otra, el top 50.
- **El top 10 también está fuera**, junto al muelle, para verlo al llegar y mientras se espera a la tripulación.
- **Detrás de la tienda**, por su puerta lateral, el campo de tiro. **Detrás del Salón**, el Circuito del Delfín, con su tablón de tiempos.
- **Está modelado en Blender** (`blender/`). Mientras sus mallas no estén subidas a Roblox, el juego lo monta con piezas de Roblox en los mismos sitios.
- **Nada tapa la vista:** la vida solo sale en el lobby si te falta. Con teclado o mando, los controles se enseñan solos 14 segundos la primera vez y luego se apartan; en el móvil se ven con el botón `?`.
- En el móvil, el panel del grupo tiene una `X` para salirse: ocupa el sitio de la palanca.

**Victorias y Salón de la Fama (R70 y R71): hecho, falta verlo con el juego publicado**

- **Una victoria** es abrir el último cofre. Cuenta una por viaje y por persona, y se guarda para siempre. A quien se le corta la conexión y vuelve también le cuenta, con los jefes que ya había ayudado a vencer.
- **El top 10** enseña a las 10 personas con más victorias: su retrato con la corona roja, su nombre y su número. **El top 50** sigue hasta el puesto 50, sin corona. Debajo del top 10 pone cuántas llevas tú y cuántas te faltan. Con las mismas victorias va delante quien llegó antes.
- **Las estatuas** son los personajes de las tres primeras, en grande y con la corona roja puesta. Donde todavía no hay nadie, un muñeco de piedra.
- **La pared de los primeros** es para las 10 primeras personas que pasaron el juego, con su retrato y la fecha. Quien entra ya no sale.
- Quienes lo pasaron antes de que se contara se apuntan a mano (pregunta 31).
- Las listas se ponen al día cada 100 segundos en el lobby y cada 5 minutos en el mar.

**Curaciones y bolsa (R14 y R16)**

| Objeto | Cura | Caben en un hueco |
|---|---|---|
| Mango | 25 | 3 |
| Coco fresco | 50 | 3 |
| Poción roja | 40 | 3 |
| Poción verde | 80 en 8 segundos, aunque te estén pegando | 3 |
| Poción dorada | Toda la vida | 2 |
| Barril | Nada: es combustible | 1 |

- Los sueltan los bichos y se encuentran en las casas y los cofres de las islas. Lo que más cura, sale menos, y las pociones salen poco: de los bichos caen sobre todo mangos y cocos (R73). La enfermería no los vende, solo te cura en el momento (R38, pregunta 8).
- La bolsa tiene 6 huecos. Se zarpa con 2 mangos.
- `F` (mando `Y`, botón en táctil) usa el **primer** objeto de la bolsa: por eso importa el orden.
- `B` (mando, cruceta abajo; botón en táctil) abre la bolsa: ordenar, curarse o soltar.
- Se suelta todo lo que hay en la bolsa (R44). Queda en el suelo 2 minutos, o sin límite si es un barril, y lo recoge quien quiera. Las armas van siempre contigo.

El número de huecos y lo que cura cada cosa son una propuesta (pregunta 9).

**Logros y coronas (R24): hecho**

| Logro | Premio |
|---|---|
| Pasar el juego | Corona |
| Vencer a todos los jefes en un mismo viaje | Corona de rubíes: dorada, con piedras rojas (propuesta, pregunta 32) |
| Estar entre las 10 personas con más victorias (R71) | Corona roja, en el lobby y en los viajes, mientras lo estés |

- Se entregan al abrir el último cofre y salen en el "FIN". Se lleva puesta la mejor que tengas.
- La de rubíes pide haber ayudado a vencer a los ocho jefes de las islas, además de los dos del final, en ese mismo viaje. Es de cada quien, así que en una tripulación puede haber de las dos (propuesta, pregunta 14). Cuenta haber peleado con el jefe, aunque estuvieras caído cuando lo vencieron.
- La dorada y la de rubíes son para siempre y se guardan solas. Las insignias de Roblox (badges) son opcionales: solo sirven para que salgan también en el perfil de quien juega.

---

## 5. Movilidad

La idea: moverse tiene que ser divertido aunque no haya enemigos, y todo se encadena sin perder impulso.

| Movimiento | Teclado | Mando | Táctil | Detalle |
|---|---|---|---|---|
| Correr | `SHIFT` | palanca a fondo | palanca a fondo | De 28 a 41 studs/s (lo normal en Roblox es 16) |
| Salto y doble salto | `ESPACIO` | `A` | flecha | Con margen de error a tu favor al saltar tarde o pronto |
| Dash | `Q` | `B` | botón DASH | 2 cargas que vuelven cada 1,5 s. Esquiva golpes mientras dura |
| Deslizarse | `C` / `CTRL` | `L1` | botón DESLIZAR | Acelera cuesta abajo |
| Nadar | moverte; `ESPACIO` sube y `C` baja | palanca; `A` sube y `L1` baja | palanca; la flecha sube y BUCEAR baja | 31 studs/s, o 43 corriendo: casi como en tierra |
| Salto de delfín | saltar a flor de agua | `A` | flecha | Sales disparado. Si delante hay un barco o un muelle, te subes de un solo salto |

Las armas también mueven: el Rompeolas te lanza por los aires, la Gaviota te hace flotar, la Ballenera tiene gancho, y las de filo y el ancla te impulsan.

**Nadar (R75): hecho**

- Se nada hacia donde se mira, por arriba y por debajo del agua. A flor de agua, mirar un poco hacia abajo no hunde: hay que querer bucear.
- Quieto bajo el agua se sube despacio. No hay que respirar: nadie se ahoga (propuesta, pregunta 33).
- El dash también vale bajo el agua, en cualquier dirección, y se puede disparar nadando.
- **Volver a bordo es un solo salto,** aunque estés pegado al casco o al muelle: te agarras a la borda y subes. Debajo de los muelles no se puede meter nadie.
- El cuerpo nada de verdad, con su estela, sus salpicaduras y sus burbujas. Bajo el agua se ve azul y el sonido llega apagado.

**Primero, el móvil (R46 y R76): hecho, falta probarlo en un teléfono de verdad**

- Se juega con dos pulgares: el izquierdo mueve; el derecho apunta y tiene los botones.
- **Un botón solo cuenta si el dedo empieza en él.** Pasar por encima mientras se gira la cámara no dispara ni cambia de arma: ese era el fallo.
- **Los botones rodean al de saltar:** lo que se usa peleando, donde el pulgar llega sin mover la mano; recargar y curarse, un poco más lejos. Nadando, el de deslizarse pasa a ser BUCEAR. Al timón solo quedan el turbo y curarse.
- **Las armas están abajo, en el centro**, lejos de la zona de la cámara, y se cambia tocando la que quieras. El botón de cambiar de arma desapareció. El combustible y la velocidad del barco pasaron arriba a la derecha.
- **Dispara solo** cuando la mira se queda un momento sobre un bicho. Si solo pasa por encima mientras giras, no.
- **Ayuda de puntería:** la mira se deja llevar un poco hacia el bicho que ya casi tienes delante. Si giras rápido, no estorba. También ayuda con mando, y no existe con ratón.
- **Atacar y apuntar con el mismo dedo:** arrastrar desde cualquier botón gira la cámara, y desde el de atacar se sigue disparando.
- **Dos ajustes, en la ayuda** (botón `?`): apagar el disparo automático y cambiar la velocidad de la cámara. Valen hasta que se cierra el juego (propuesta, pregunta 34).
- El botón de curarse enseña cuántas curaciones te quedan, y el de atacar, las balas.
- Diálogos, tiendas, bolsa y barras se recolocan según la pantalla, sin tapar los botones ni la mira. La flecha del objetivo se aparta de todos ellos, y sale en su sitio también en teléfonos con muesca.
- Un bicho pegado a la cámara se vuelve transparente, para no jugar a ciegas.
- Probado en un iPhone 16, un iPhone 7, un Galaxy A06 (barato y de pantalla baja) y un iPad A16, los cuatro **simulados** en Studio, con varios dedos a la vez.

---

## 6. Armas

Cada arma tiene un ataque normal (clic) y un **poder** (clic derecho). Se empieza solo con Chispa, la pistola.

Hay 11 que se consiguen de dos maneras (R49 y R53), y una más que solo se gana: la espada de fuego (R68). Aparte, quien creó el juego puede regalar cualquiera de las 12 (R69, sección 9).

- **Con monedas**, en la armería de una ciudad. Duran lo que dura el viaje. Cada ciudad vende las suyas y las de las anteriores.
- **Con Robux**, en la tienda del lobby: 800 cada una. Se pagan una vez y se llevan desde el comienzo de todas las partidas.

| Puerto | Arma | Tipo | Para qué sirve | Poder | Monedas |
|---|---|---|---|---|---|
| Inicio | **Chispa** | Fuego (revólver) | Certera, premia el punto débil. Nunca se queda sin balas | **Abanico:** vacía el tambor de un tirón | De todos |
| 1.º | **Pistola mejorada** | Fuego | Más rápida que Chispa y con más balas. Tampoco se queda sin munición | **Ráfaga:** vacía el cargador de un tirón | 500 |
| 1.º | **Rompeolas** | Fuego (trabuco) | Brutal de cerca | **Salto de pólvora:** apunta al suelo y sal volando | 600 |
| 1.º | **R15** | Fuego (rifle ligero) | Preciso y fácil de controlar | **Ráfaga certera:** seis balas en el mismo punto | 750 |
| 2.º | **Gaviota** | Fuego (metralleta) | Daño constante; hacia abajo te hace flotar | **Pato bomba:** un patito de hule que rebota y explota | 1200 |
| 2.º | **Rompemareas** | Cuerpo a cuerpo (ancla) | Lenta y demoledora, golpea alrededor | **Anclazo:** saltas y caes como un meteorito | 1300 |
| 2.º | **AK-47** | Fuego (fusil) | Pega más que el R15 y se controla peor | **Culatazo:** aparta de un golpe todo lo que tengas encima | 1400 |
| 2.º | **Rifle** | Fuego | Lento y de largo alcance; al punto débil, el doble | **Tiro perforante:** atraviesa a todos los que pille en fila | 1500 |
| 3.º | **Hacha** (nombre por decidir) | Cuerpo a cuerpo | Sobre todo para lucirla | **Trompo:** giras golpeando alrededor mientras avanzas | 1800 |
| 3.º | **Viento** | Cuerpo a cuerpo (sable) | Combo rápido que te empuja a la pelea | **Tajo relámpago:** atraviesas a todos; si derrotas a uno, se repite al instante | 1900 |
| 3.º | **Ballenera** | Fuego (arponera) | Arpones explosivos de largo alcance | **Gancho:** te lleva volando a donde apuntes | 2000 |
| 3.º | **Espada morada** (nombre por decidir) | Cuerpo a cuerpo | La más cara: su último golpe salta de bicho en bicho | **Luna violeta:** un tajo que sale volando y atraviesa a todos | 2200 |
| Isla 12 | **Espada de fuego** | Cuerpo a cuerpo | Todo lo que corta sigue ardiendo | **Fénix:** un ave de fuego que atraviesa a todos, da la vuelta y regresa a tu mano | No se vende: la suelta Forjamares |

**Equilibrio (R53 y R61).** Cada puerto vende armas mejores que el anterior, pero ninguna deja atrás a las demás: de la peor a la mejor hay menos del doble de daño, y lo que cambia es para qué sirve cada una.

Daño por segundo, contando las recargas y sin usar el poder:

| Puerto | Al cuerpo (al punto débil) |
|---|---|
| Inicio | Chispa 93 (167) |
| 1.º | R15 105 (168), Pistola mejorada 107 (192), Rompeolas 140 (196, solo de cerca) |
| 2.º | Rifle 112 (246), Gaviota 130 (208), Rompemareas 138 a todo lo que tenga alrededor, AK-47 142 (213) |
| 3.º | Hacha 148, Viento 156, Espada morada 164 más su descarga, Ballenera 183 de lleno y 118 alrededor |
| Isla 12 | Espada de fuego 186, contando la quemadura |

- Son las cuentas de los números del código, y el robot de pruebas da casi lo mismo contra un muñeco (`node tools/robot.js armas`).
- El cuerpo a cuerpo pega algo más porque obliga a acercarse.
- Las torretas del barco siguen haciendo más daño que cualquier arma de mano disparando al cuerpo.

**La espada morada (R50): hecha**

- **Aspecto:** espada de una mano de acero violeta, sobria, con el filo encendido y chispas que la recorren.
- **Elemento:** el rayo violeta. El cuarto golpe del combo suelta una descarga que salta a 3 bichos cercanos.
- **Animaciones propias:** cuatro golpes seguidos (dos tajos cruzados, un giro completo y uno de arriba abajo), con su estela, su sonido y una pose en reposo.
- **Ataque especial, Luna violeta:** un tajo en forma de media luna que sale volando 75 studs y atraviesa a todos los que encuentra. Se repite cada 5 segundos.
- Todo está hecho por código. Si algún día hay un modelo mejor, basta con dejarlo en `assets/Armas/espada.rbxm`.

**La espada de fuego (R68): hecha**

- **Cómo se consigue:** está en el cofre de Forjamares, el jefe de la isla 12, para toda la tripulación. No se vende, no se presta en el lobby y quien es dueño tampoco zarpa con ella: es el premio de esa pelea. Solo la tiene antes quien la recibe de regalo (R69).
- **Aspecto:** hoja ancha y oscura con el filo al rojo y llamas que la recorren. Es la misma que él forja delante de ti (y usa contra ti).
- **Elemento:** el fuego. Cada golpe deja ardiendo a quien toca, y el cuarto del combo revienta en llamas alrededor.
- **Ataque especial, Fénix:** un pájaro de fuego que va y vuelve, y pega en los dos viajes. Se repite cada 7 segundos.
- **Para qué sirve en el final:** contra Su Piojeza corta de un tajo el hilo con el que te engancha, y sus marionetas, que son de madera, sufren más del doble.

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
| **Araña** | Se agacha, salta adonde ibas a estar y descansa un momento | Solo nivel 4 |
| **Mini jefe** (sin nombre) | Vive en charcos: se asoma, lanza globos de agua y un chorro que te manda por los aires | Solo nivel 3 |

**Nivel 4 (islas 4 a 6).** Los bichos de siempre salen con el aspecto y las mañas del nivel 3, pero algo más duros: un 17 % más de vida y un 6 % más de daño.

**Niveles 5 y 6 (islas 7 a 12).** Los mismos bichos, con más vida y más daño cada vez: en el 6 aguantan un 39 % más que en el 4 y pegan un 19 % más. Lo nuevo de este tramo son los jefes.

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
- De momento, todos los jefes de las islas son opcionales (R59). El Tragamares y Su Piojeza, no. A quien se pasa de largo se queda dormido junto a su cofre: se puede dar la vuelta.
- Los de las islas 7 a 12 se inventaron al programar, porque lo pidió quien dirige (R62): son propuestas, y se pueden cambiar de nombre, de aspecto o de idea.

| Mini jefe | Dónde | Obligatorio | Ataque especial | Dificultad |
|---|---|---|---|---|
| 1.º (nombre por decidir) | Isla 3 (Volcancito), en el cráter | No | Te tira agua que te manda por los aires | Baja: es el primero. Unos 930 de vida en solitario |
| 2.º, La Viuda Coronada | Isla 6, en su guarida | No | Láser del casco y telarañas | Moderada. Unos 4300 de vida en solitario |
| 3.º, El Inquilino | Isla 7, en la Cala de los Restos | No | Cambia de casa y, con ella, de forma de pelear | Moderada. Unos 5700 de vida en solitario |
| 4.º, Maestro Chasquido | Isla 8, en El Tablado | No | Pelea al ritmo de su orquesta: avisa tres veces y golpea a la cuarta | Algo más que el anterior. Unos 6000 |
| 5.º, La Manta Eléctrica | Isla 9, entre los mástiles | No | Vuela y te persigue con rayos, que se le pueden devolver | Algo más que el anterior. Unos 6600 |
| 6.º, El Gran Pulpini | Isla 10, en La Carpa | No | Trucos de magia: cambia de sitio contigo y se esconde en una chistera | Alta. Unos 7000 |
| 7.º, El Farolero | Isla 11, en La Sima | No | Luz roja, luz verde, a oscuras | Alta. Unos 7700 |
| 8.º, Forjamares | Isla 12, en La Fragua | No | Forja una espada de fuego y la usa contra ti | La más alta de las islas. Unos 8300 |
| Final, 1.ª parte: el Tragamares | En el mar, en La Dentadura | Sí | Todo a lo grande: salta por encima del barco, lo muerde, lo embiste y se traga el mar | Muy alta. Unos 23 700, y los cañones hacen casi la mitad del trabajo |
| Final, 2.ª parte: Su Piojeza | El Faro Viejo | Sí | Superrápida. Teje hilos, tira de ti con ellos y maneja marionetas de los otros jefes | Muy alta. Unos 6200, pero cuesta apuntarle |

Esa vida ya cuenta el 17 % de más (R78): se cambia para todos a la vez con `BossHealth`, en `MonsterConfig`.

El primero ya se puede jugar. Hasta que elijas cómo es, se ve como un muñeco gris con un signo de interrogación y el rótulo "MINI JEFE".

**2.º jefe: La Viuda Coronada (R54, R55 y R58), hecha: falta que la pruebes**

- **Dónde:** isla 6, al final del tramo de las arañas (sección 3). Duerme en medio de su guarida y despierta cuando entra alguien. Si se queda sola 6 segundos, se cura y vuelve a dormirse.
- **Opcional (R59):** vencerla no hace falta para seguir. Quien la vence se lleva un cofre muy bueno (sección 3).
- **Aspecto:** viuda negra de estilo acuático. El casco es una escafandra de bronce con corales, aletas y una corona de cinco puntas. De frente, para la mitad del daño.
- **Punto débil:** la barriga, con su reloj de arena rojo. Solo se le puede dar cuando la enseña (propuesta, pregunta 24).
- **Movimiento:** superágil y rápida: corre más que nadie. Cada tanda son un salto, un láser y una telaraña, en orden distinto cada vez. Después se sienta 3,4 segundos, quieta y con la barriga a la vista: es el rato de apuntar.
- **Ataque 1, láser del casco:** el casco se ilumina en rojo, una franja marca la línea y dispara. Son dos seguidos.
- **Ataque 2, telaraña:** lanza dos y un círculo marca dónde cae cada una. A quien atrapa lo atacan 2 arañas pequeñas.
- **Cómo te sueltas de la tela:** con un dash, o un compañero la rompe a golpes. Si no pasa ninguna de las dos, se rompe sola a los 3 segundos. Mientras tanto se puede disparar.
- **Salto (propuesta):** se agacha, un círculo marca dónde va a caer y salta ahí.
- **Con menos de media vida,** un láser y una telaraña más por tanda.
- **Dificultad: moderada.** Se midió con el robot de pruebas (`node tools/robot.js viuda`), que pelea solo, con la Chispa, sin chaleco y sin curarse (la vida de quien juega es 100). La pelea dura algo más de un minuto: unos 75 segundos a solas. Un robot de habilidad media pierde unos 130 de vida; uno bueno, unos 35; uno torpe, unos 160, así que le hacen falta las pociones de los cofres de las islas 4 y 5, que desde R73 curan 120 en vez de 360. Falta probarla con gente. Para ajustarla: `MonsterConfig.Widow`.
- **Vida:** unos 4300 en solitario. Sube un 35 % por cada tripulante extra, como la de todos los bichos (R58).

**Jefes de las islas 7 a 12 (R62 y R63), hechos: falta que los pruebes**

Todos pelean en tres tramos, cada vez con más ataques, y todos tienen un momento en el que se quedan quietos y les duele más: es el rato de apuntar, pensando en el móvil. Cada uno habla, tiene su música y su propia luz.

**Secuaces (R77): hechos.** Desde la isla 7, cada jefe llama a bichos de su isla para que lo ayuden:

| Personas en la pelea | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Secuaces a la vez | 2 | 3 | 4 | 5 | 6 | 7 |

- Con más gente salen más, pero no más fuertes: aguantan de 70 a 85 y quitan 9 o 10 (propuesta).
- **Quiénes son:** cangrejos con El Inquilino y Maestro Chasquido, arañas con La Manta Eléctrica y El Farolero, monos con El Gran Pulpini, y cangrejos y monos con Forjamares. Son pequeños, para que no tapen al jefe.
- **Cuándo salen:** a los 7 u 8 segundos de empezar cada tramo, y otra tanda entre 24 y 32 segundos después de que falte alguno, según el jefe. Antes, el suelo se agrieta donde van a salir y el jefe los llama. Nunca, mientras enseña el punto débil: ese rato es para apuntarle.
- **No estorban a las ideas de cada jefe:** se apartan cuando El Gran Pulpini baraja las chisteras y se quedan quietos con la luz roja de El Farolero. Entre todos pegan de uno en uno.
- No dan monedas, pero sueltan munición a menudo y, como cualquier bicho, alguna curación: una pelea larga se alimenta sola.
- El Tragamares y Su Piojeza ya tenían los suyos, los piojitos y las marionetas: ahora también salen más cuanta más gente haya.

**3.º El Inquilino**, un cangrejo ermitaño. *"¡Ocupado!"*

- **La idea:** en la cala hay tres casas, y cambia de una a otra. Cuando le rompes la que lleva sale corriendo desnudo a por la siguiente, y ahí es cuando más le duele.
- **Tonel:** rueda, rebota en los bordes y acaba mareado. **Cañón:** dispara, escupe metralla y sale volando con el retroceso. **Campana:** aros que se saltan, y que vuelven con el eco.
- Al final solo le queda un patito de hule.

**4.º Maestro Chasquido**, un camarón pistola que dirige una orquesta. *"Silencio, por favor. ¿Quién ha tosido?"*

- **La idea:** el suelo son 25 losas y todo va al compás: *tac, tac, tac...* y a la cuarta golpea. La música la toca la propia pelea, y se acelera.
- **Ajedrez** (saltan las blancas y luego las negras), **barrido** (fila a fila), **memoria** (enseña qué losas son seguras y hay que pisarlas en ese orden), **chasquido** (un disparo con la pinza) y **solo** (salta sobre ti).
- Al terminar cada pieza saluda al público: es el momento de darle. En el último tramo le llueven tomates.

**5.º La Manta Eléctrica**, una mantarraya enchufada a una tormenta. *"Mmm... ¿quién me ha destapado?"*

- **La idea:** que se dé calambre ella sola. Su rayo te persigue: si lo llevas junto a un mástil, le vuelve a ella y cae al suelo.
- **Picado** (cruza la meseta rozando el suelo), **granizo**, **cables** (se encienden de mástil a mástil), **comba** (una cuerda eléctrica que gira: hay que saltarla) y **arropar** (se deja caer entera sobre ti).

**6.º El Gran Pulpini**, un pulpo mago. *"¡Damas, caballeros... y carnada!"*

- **La idea:** el truco de los vasos. Se mete en una chistera, las baraja y hay que pegarle a la buena: si aciertas cae mareado; si no, revienta.
- **Baraja** (abanicos de cartas), **espiral**, **cambiazo** (te cambia el sitio por el suyo, rodeado de bombas), **la sierra** (parte el escenario en dos) y **dobles** (copias que desaparecen de un golpe).

**7.º El Farolero**, un pez abisal con un farol. *"¿Jugamos a las estatuas?"*

- **La idea:** se hace pasar por un cofre. Al despertar lo apaga todo menos su farol: con la luz verde, muévete; con la roja, quien se mueva se lleva un latigazo. Mientras está roja tiene la boca abierta, y se le puede disparar.
- **Aspirar** (te chupa hacia la boca: hay cuatro rocas para esconderse), **emboscada** (se entierra y sale debajo de ti) y **farolillos**. Más adelante va de farol: la luz naranja no cuenta.

**8.º Forjamares**, un tiburón martillo herrero. *"Clientes. Qué bien. Me faltaba leña."*

- **La idea:** a media pelea se pone a forjar una espada de fuego. Si le haces bastante daño mientras martillea, se le cae; si no, la estrena contigo.
- **Martillo:** golpes con aro, martillo que va y vuelve, y **al rojo** (medio suelo se vuelve brasa). **Espada:** olas de fuego bajas (se saltan) y altas (se esquivan), embestidas que dejan rastro y un remolino.
- Al acabar cada tanda se le clava el arma en el suelo. Su espada es la que te llevas.

**La batalla final, 1.ª parte: el Tragamares (R64), hecha: falta que la pruebes**

- **Mover el barco es pelear.** En el puerto 4 le montan seis cañones, tres por banda, que disparan solos cuando el monstruo queda de costado. La caldera no se apaga: se puede ir a toda máquina toda la pelea. Con las armas también se le hace daño: más o menos, la mitad de cada cosa.
- **Tramo 1:** *salto* (una sombra enorme marca dónde va a caer: hay que virar), *escupitajo* (anclas, barriles y media casa caen por donde va el barco), *mordisco* (se echa sobre media cubierta y se queda ahí un rato: es cuando se le puede dar con espadas) y *coletazo*.
- **Tramo 2:** se añaden *muros de agua* con un solo hueco por el que pasar, y *la embestida*: si la esquivas junto a un colmillo de roca, se estrella y ve las estrellas. Suelta piojitos con corona que se suben a los cañones y los atascan hasta que alguien los echa. Son 3 o 4, y uno más por cada persona de más (R77).
- **Tramo 3:** cae la tormenta, con rayos sobre la cubierta. *El remolino* intenta tragarse el barco, y *la luz del faro* sale de su boca y barre el mar: hay que correr por delante o esconderse tras un colmillo.
- **En solitario** se puede: quien va solo al timón tiene más margen en los mordiscos, y los saltos que solo se esquivan saltando no le dan.
- Las torretas le hacen muy poco (el 9 %): si no, lo ganarían ellas solas. A Su Piojeza, en la isla, ni le disparan.

**La batalla final, 2.ª parte: Su Piojeza (R65 y R66), hecha: falta que la pruebes**

- **Cómo es:** mide lo que una persona, corre más que nadie y no se está quieta. *"¡De rodillas ante SU PIOJEZA!"*
- **Embestidas relámpago:** de 3 a 5 seguidas. Si la última acaba contra una de las cinco muelas de piedra, se clava por la corona: es el mejor momento para darle.
- **Hilos** tensos de muela a muela, **agujas**, **salto de pulga** y **tirón**: te engancha con un hilo y te arrastra. Se corta poniendo una muela en medio, o con la espada de fuego.
- **El telar** (tramo 2): hilos que barren la plaza de lado a lado. Todos se saltan.
- **El teatro** (tramos 2 y 3): se cuelga de sus hilos y saca marionetas de los otros seis jefes, cada una con su ataque: tres si vas a solas y una más por cada compañero, hasta siete (R77). Cuando caen todas, cae ella.
- **La luz robada** (tramo 3): se la come, brilla y deja un rastro que quema.
- **El botiquín (R66):** a la entrada hay curaciones para cada persona de la tripulación, y se rellena al empezar el segundo y el tercer tramo. En total, por cabeza: 2 cocos, 2 pociones rojas y 1 verde, que curan 260.
- **Si caes solo:** espera 14 segundos antes de curarse, igual que el Tragamares. Da tiempo a reaparecer y seguir.

**Cuánto cuesta cada uno.** Medido con el robot de pruebas, de habilidad media, con el AK-47, sin chaleco, sin curarse y sin corazones (100 de vida). Es una referencia para comparar unos con otros: falta probarlos con gente.

| Jefe | Dura | Vida que pierde el robot | Veces que cae |
|---|---|---|---|
| El Inquilino | 57 s | 199 | 1,7 |
| Maestro Chasquido | 84 s | 227 | 1,7 |
| La Manta Eléctrica | 64 s | 216 | 1,7 |
| El Gran Pulpini | 122 s | 264 | 2 |
| El Farolero | 91 s | 180 | 1 |
| Forjamares | 102 s | 375 | 3,3 |
| El Tragamares | 186 s | 330 | 2,7 |
| Su Piojeza | 184 s | 425 | 3,3 |

- Son medias de tres peleas del 2026-12-28, ya con los secuaces y el 17 % más de vida (R77 y R78). Varían mucho: contra el Tragamares, de 206 a 471 de vida perdida.
- Antes de esos dos cambios, y también a solas, las peleas duraban de media una cuarta parte menos y quitaban casi una cuarta parte menos de vida. Los secuaces apenas le pegan al robot: lo que cuesta es el rato que se gasta en ellos.
- El Farolero le quita menos que El Gran Pulpini porque el robot nunca se equivoca de luz. A una persona le costará más.
- El robot timonea mejor que una persona. A la gente, el Tragamares le costará más de lo que dice la tabla.
- Para ajustarlos: `BossConfig`, y la vida y el daño, en `MonsterConfig`. Después, `node tools/robot.js jefes` los vuelve a medir todos.
- La vida de estos jefes sube un 55 % por cada tripulante extra, y no un 35 % como la de los demás: aguantan más porque se les puede disparar entre todos a la vez (propuesta). Si alguien se va del juego a media pelea, baja.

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

**Fluido para toda la tripulación (R74): hecho**

- Antes, los demás veían el barco dar tirones cuando otra persona llevaba el timón: cada teléfono adivinaba por su cuenta hacia dónde iba a girar, y fallaba. Ahora el servidor manda el rumbo un instante antes de aplicarlo y todos giran a la vez.
- Con alguien más a bordo, el barco obedece al timón 0,2 segundos después. A solas responde al momento, como siempre.
- El resto de la tripulación se ve de pie sobre la cubierta, moviéndose con el barco, sin saltos.
- Medido en Studio con una red de móvil simulada, primero con un piloto de mentira y luego con dos personas: los tirones de rumbo pasaron de unos 13 grados a menos de medio. En la batalla contra el Tragamares solo quedan los empujones de sus golpes. Falta sentirlo en teléfonos de verdad.

**Para la batalla final (R64), gratis en el puerto 4:** seis cañones que disparan solos hacia el costado y una caldera que no se apaga.

Las mejoras las paga la tripulación entre todos: cada quien aporta lo que quiera.
Estos precios son para una persona. Cada tripulante que zarpa los sube un 60 % (con seis cuestan cuatro veces más), porque todos cobran el botín entero.

---

## 9. Ciudad y economía

| Tienda (las mismas en los cuatro puertos) | Vende |
|---|---|
| Armería El Cañón Feliz (Doña Pólvora) | Las armas de su puerto y las de los anteriores (sección 6), y munición (20 a 35 el paquete) |
| Enfermería Manguito (Doc Manguito) | Solo curarse ahí mismo, hasta la vida completa (15) (R38) |
| Chalecos Caparazón (Tortugo) | Corcho 40 (60), coral 80 (140), escamas 140 (280) |
| Astillero La Tuerca (Capitana Tuerca) | Mejoras del barco |
| Gasolinera Glu-Glu (Pepe Pipeta) | Combustible: +25 (18) o lleno (55) |

**La moneda vale más (R48): hecho**

- Se gana mucho menos que antes y casi todo cuesta también menos, así que cada moneda se nota: un cangrejo da 4 y curarse cuesta 15.
- Se empieza con 0 monedas.
- Los cofres ya no regalan armas: dan monedas, munición y pociones. Las armas son lo que se compra.

**Pensada para 12 islas (R52).** Cuentas hechas con los números del código para una persona que lo registra todo. No están contrastadas con partidas reales.

| Tramo | Se gana, más o menos | Para qué da en su puerto |
|---|---|---|
| Islas 1 a 3 (hecho) | 1090: bichos de tierra 450, cofres 260, mar 220, casas 80, mini jefe 70 | Un arma (500 a 750), curarse, gasolina y un chaleco |
| Islas 4 a 6 (hecho) | 1420: bichos de tierra 500, cofres 460, mar 370, La Viuda Coronada 90 | Con lo que sobró del primero, un arma (1200 a 1500), curarse, gasolina y un chaleco |
| Islas 7 a 9 (hecho) | 2280: cofres 1020, bichos de tierra 520, mar 440, jefes 290 | Con lo que sobró, un arma, incluida la espada (1800 a 2200) |
| Islas 10 a 12 (hecho) | 3220: cofres 1540, bichos de tierra 630, mar 580, jefes 470 | Lo que falte antes del final: otra arma, chaleco, torretas y curarse |

- Hasta el puerto 4 se ganan unas 8000 monedas, y las 11 armas cuestan 15 150: hay que elegir. Quien va en grupo puede repartirse las compras.
- Las torretas son la compra del grupo: cada una cuesta como un arma y se paga entre todos.
- Desde la isla 7, casi la mitad de lo que se gana sale de los cofres de los jefes: son la recompensa por enfrentarse a ellos (R63).
- El último cofre da 1000 monedas, pero ahí termina el juego: son solo la fiesta.

**Las armas se ganan explorando y peleando (R61).** La regla: la más barata de cada puerto cuesta más de lo que junta, sin haber gastado nada antes, quien solo hace una isla de cada tres o quien no pelea en tierra. Así llega una persona a cada puerto:

| Cómo juega (sin gastar nada antes) | Al 1.er puerto (armas de 500 a 750) | Al 2.º (de 1200 a 1500) | Al 3.º (de 1800 a 2200) |
|---|---|---|---|
| Lo hace todo, con los jefes | 1090: la que quiera | 2510: la que quiera | 4790: la que quiera |
| Lo hace todo menos los jefes | 890: la que quiera | 1960: la que quiera | 2920: la que quiera |
| Hace una isla de cada tres, con su jefe | 600: una de las dos más baratas | 1470: tres de las cuatro | 2580: la que quiera |
| Hace una isla de cada tres, sin jefe | 490: ninguna | 1160: ninguna | 1780: ninguna |
| No pelea en tierra: solo cofres y casas | 430: ninguna | 1010: ninguna | 1450: ninguna |
| Se salta todas las islas | 220: ninguna | 600: ninguna | 1040: ninguna |

- Quien lo hace todo, con los jefes, se lleva un arma de cada puerto y le sobra algo.
- En el puerto 4 no hay armas nuevas: vende todas las de antes.
- Ir en grupo no da más monedas por cabeza. En el mar salen más bichos, pero entre todos pagan lo mismo que si fueras a solas.

**Quien es dueño del juego (R51): hecho**

- Tiene todas las armas en cada partida, munición infinita y todas las tiendas gratis, incluidas las mejoras del barco. Zarpa con el mejor chaleco, 3 pociones rojas, 3 verdes y 2 doradas.
- El juego lo reconoce solo: es la cuenta que lo publicó. Si se publica desde un grupo, quien manda en él.
- En Studio, el botón "Modo dueño" del panel `P` lo apaga y lo enciende, para probar el juego como lo juega todo el mundo.

**Regalar armas (R69): hecho**

- Solo puede quien creó el juego: a nadie más le sale el botón del regalo. Está abajo a la izquierda (tecla `G`) y, en móvil, en la barra de arriba.
- Se elige a quién (una o varias personas), qué arma y por cuánto tiempo. Antes de enviarlo se lee el aviso tal como va a llegar.
- Valen las 12 armas que no son la pistola, también la espada de fuego. Se le pueden dar a quien esté en su mismo servidor: en el lobby o en su viaje.
- A quien la recibe le aparece el arma en la mano y una tarjeta: "El creador @nombre te ha regalado Hacha de manera permanente".

| Se regala | Hasta cuándo la tiene |
|---|---|
| Permanente | Siempre: la lleva en todas sus partidas, como si la hubiera comprado en la tienda del lobby |
| Temporal | 1 hora, 1 día, 1 semana o 1 mes. El tiempo corre aunque no esté jugando, y un minuto antes de acabarse le avisa |
| Solo una partida | Hasta que acabe su viaje. Si se la dan en el lobby, vale para el próximo |

- Un regalo se puede quitar, y a esa persona también le avisa. Lo que compró o ganó no se toca.
- Si ya tenía un regalo mejor de esa arma, se queda con el mejor.
- Los permanentes y los temporales siguen ahí otro día, y también el de una partida que aún no se ha usado.

**Edificios en vez de puestitos (R33): hecho**

- Cada tienda es un edificio grande, a la escala de la casa de dos pisos de la [plaza](referencias/lobby-escala-plaza.png). Se entra andando: el mostrador está dentro.
- Una misma base que se repite cambiando colores, cartel y adornos (R28). La tienda del lobby es un edificio aparte (R79).

**Tienda del lobby (R25, R26 y R49)**. La atiende Tomasa (nombre provisional).

- Vende las 11 armas que no son la pistola ni la espada de fuego (R68), todas a **800 Robux**. La espada morada y el hacha van en el centro, en pedestales; las demás, colgadas en las paredes.
- **Cada arma se ve en grande con su ficha (R81):** daño, ritmo, alcance, su poder y su precio. Desde la ficha se abre la tienda en esa arma.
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
- Cada jefe nuevo tiene su tema, y el Tragamares, dos: el segundo entra en su último tramo. La excepción es Maestro Chasquido: su música la van tocando los golpes de la propia pelea.
- En la batalla final suena todo a lo grande: cañonazos, rugidos, olas, truenos y rocas que se parten. Los sonidos son de la biblioteca gratuita de Roblox.
- Mar adentro el mundo se vuelve más hostil, pero sin perder el humor.

---

## 11. Estado actual

**Jugable de principio a fin:** lobby → Isla Brisa → 3 islas → Puerto Alegre → 3 islas → puerto 2 → 3 islas → puerto 3 → 3 islas → puerto 4 → batalla contra el Tragamares → El Faro Viejo y Su Piojeza → "FIN", de 1 a 6 personas, con teclado, mando y táctil.

**Límites conocidos**

- El viaje en servidor propio (R29) solo funciona con el juego publicado: Roblox no deja viajar entre servidores desde el archivo local. Ahí el mar está en el mismo mundo que el lobby y sale un grupo cada vez.
- Tampoco se pueden probar en local la compra de armas con Robux, ni que las victorias, las coronas (R70 y R71) y los regalos (R69) sigan ahí otro día. Se ensayó con un almacén de datos de mentira.
- Si a alguien se le corta la conexión en pleno viaje, pierde sus monedas y sus armas compradas aunque consiga volver con su tripulación.
- No se guarda el progreso: monedas, armas y mejoras duran lo que dura el viaje.
- Personajes, bichos, armas y jefes son modelos hechos con piezas simples y animados por código. El del primer mini jefe es solo un muñeco gris (R21).
- El viaje completo es largo: 12 islas, 4 puertos y el final. Como no se guarda el progreso, hay que hacerlo de una sentada.
- No hay cinemáticas ni voces: solo tres escenas cortas en el final, en las que la cámara se mueve sola.
- Dificultad y precios sin equilibrar con jugadores reales. La de los jefes se midió con un robot de pruebas (sección 7). El mando físico está sin probar.
- Con dos personas a la vez se probó en Studio el 2026-12-28: la tabla y las coronas, zarpar en grupo, el barco, nadar, el rescate, los secuaces de la isla 7 y un rato de la batalla del mar. Los demás jefes y los regalos de armas, y todo con tres o más, todavía no. Que un compañero rompa la tela se probó con un muñeco en lugar de la otra persona. Los jefes de la isla 7 en adelante, con cinco tripulantes de mentira que corren y saltan: ninguno falla, pero falta verlo con gente.

**Rendimiento (R27).** Medido el 2026-12-27 en Studio (el lobby, el 28 y con la tabla llena), girando la cámara en cada sitio y anotando lo peor. La columna del móvil ya incluye los cambios R42 a R53; la del PC es de justo antes. El móvil es un Galaxy A06 **simulado**, con 2 GB de memoria: Studio imita su pantalla, su calidad gráfica y su memoria, pero no lo rápido que es. Falta la prueba en un teléfono de verdad.

| Dónde | Móvil barato simulado | PC, 1920 × 1080, calidad automática |
|---|---|---|
| Lobby nuevo (R79), al llegar y sin girar | 226 000 triángulos, 369 dibujos | 293 000 y 549 (ventana de 1310 × 764) |
| Lobby anterior, al llegar | 151 000 y 298 | 326 000 y 709 (ventana de 1310 × 764) |
| Lobby anterior, en el muelle | 234 000 y 371 | 542 000 y 958 |
| Isla Brisa | 165 000 y 270 | 369 000 y 705 |
| En el barco, junto a Cangrejal | 183 000 y 271 | 412 000 y 708 |
| Cangrejal, a pie | 197 000 y 294 | 385 000 y 698 |
| En el barco, junto a Selva Rebote | 182 000 y 265 | |
| En el barco, junto a Volcancito | 184 000 y 281 | |
| En el barco, frente a la ciudad | 200 000 y 330 | 398 000 y 740 |
| Puerto Alegre | 203 000 y 334 | 489 000 y 902 |
| Isla 4, a pie | 191 000 y 281 | |
| Isla 5, a pie | 188 000 y 262 | |
| Isla 6, a pie | 181 000 y 267 | |
| La guarida, con La Viuda Coronada | 108 000 y 203 | |
| Puerto 2 | 176 000 y 293 | |
| Isla 7, con El Inquilino | 124 000 y 209 | |
| Isla 8, con Maestro Chasquido | 119 000 y 194 | |
| Isla 9, con La Manta Eléctrica | 113 000 y 177 | |
| Puerto 3 | 186 000 y 313 | |
| Isla 10, con El Gran Pulpini | 113 000 y 192 | |
| Isla 11, con El Farolero | 127 000 y 189 | |
| Isla 12, con Forjamares | 111 000 y 194 | |
| Puerto 4 | 206 000 y 345 | |
| La Dentadura, en el último tramo de la batalla | 207 000 y 326 | 611 000 y 1192 |
| El Faro Viejo, con Su Piojeza | 176 000 y 288 | |

Como referencia, lo que se busca es no pasar de unos 800 000 triángulos y 600 dibujos por cuadro. En móvil se cumple con margen. En PC se pasan los dibujos: casi todos son del mar y el suelo de terreno (916 de los 958 del muelle del lobby). En medio de Cangrejal, con sus 20 bichos, nuestros scripts gastan 1,4 milésimas de segundo por cuadro en este PC.

Cómo se consigue: cada jugador solo tiene cargado lo que hay a 1024 studs (menos, si le falta memoria). Más allá se ven siluetas y un mar pintado, y los bichos lejanos se animan menos veces por segundo.

---

## 12. Ideas por explorar

*(El agente `ideas` apunta aquí lo que vaya saliendo. Nada de esto está comprometido.)*

- [ ] Progreso guardado entre partidas.
- [x] Un servidor privado por tripulación, para que haya varios viajes a la vez (hecho: R29).
- [ ] Accesorios y niveles de armas en la armería.
- [ ] Más adelante: diseños de barco distintos para comprar y equipar. Sin precio ni forma de compra decididos.
- [x] Qué hay detrás de la niebla: las islas 7 a 12, sus ciudades y el jefe final (hecho: R62 a R68).
- [ ] Bichos nuevos para las islas 7 a 12. Hoy salen los de siempre, más fuertes: lo nuevo son sus jefes.
- [ ] Guardar por qué puerto va la tripulación, para poder seguir otro día: el viaje completo es largo.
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
| 2026-12-27 | En táctil se oculta la lista de jugadores de Roblox | Propuesta: se queda con los toques de su esquina, y con ellos se gira la cámara |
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
| 2026-12-27 | El 2.º jefe es una araña viuda negra acuática, con casco, láser y telarañas (R54, R55 y R58) | Lo diseñó quien dirige |
| 2026-12-27 | Las islas 4 a 6 van de arañas, reutilizan el ambiente y son más oscuras y nubladas (R56 y R57) | Pedido por quien dirige |
| 2026-12-27 | De la telaraña se sale con el dash o con ayuda de un compañero, y se rompe sola a los 3 segundos | Lo decidió quien dirige: sirve jugando solo y en grupo |
| 2026-12-27 | La araña se queda quieta de vez en cuando | Lo decidió quien dirige: que en móvil se le pueda dar |
| 2026-12-27 | De momento, todos los jefes de las islas son opcionales (R59) | Lo decidió quien dirige |
| 2026-12-27 | Vencer a la araña da un cofre muy bueno | Propuesta en la charla: que apetezca enfrentarla |
| 2026-12-27 | La araña se llama La Viuda Coronada y su punto débil es la barriga | Lo decidió quien dirige |
| 2026-12-27 | Se construyen las islas 4 a 6 con su jefa, de dificultad moderada | Pedido por quien dirige |
| 2026-12-27 | La Viuda Coronada enseña la barriga cuando se sienta a descansar, tras cada tanda de ataques. El resto del tiempo el casco para la mitad del daño de frente | Propuesta al programar (pregunta 24): descansar y poder apuntarle con el dedo es lo mismo |
| 2026-12-27 | Además del láser y la telaraña, salta sobre alguien | Propuesta al programar: que lo ágil también se note al atacar |
| 2026-12-27 | Mientras alguien está en la tela, ella no lo ataca: solo van las arañas pequeñas, que no dan monedas | Propuesta al programar: que quedar atrapado no sea caer seguro |
| 2026-12-27 | El nublado dura desde que se deja Puerto Alegre hasta que se ve el puerto 2, también navegando | Propuesta al programar (pregunta 23): que el cielo no cambie a cada rato |
| 2026-12-27 | Las islas 4 a 6 llevan relieve normal, sin bloques ni casas con botín | Propuesta al programar: el diseño de Cangrejal espera tu visto bueno (pregunta 18) |
| 2026-12-27 | La segunda ciudad es una copia de la primera y vende armas mejores; la espada se queda en la tercera (R60 y R61) | Pedido por quien dirige |
| 2026-12-27 | Los precios piden explorar y pelear (R61) | Pedido por quien dirige |
| 2026-12-27 | El robot que mide la dificultad se guarda en `tools` | Pedido por quien dirige |
| 2026-12-27 | Las armas mejores del puerto 2 son las cuatro que ya le tocaban, ahora más fuertes. Las del tercero suben también, para que la espada siga valiendo lo que cuesta | Propuesta al programar (pregunta 26): sobre el papel, dos de las cuatro no mejoraban a las del 1.er puerto |
| 2026-12-27 | Suben todos los precios de las armas, también en Puerto Alegre: de 500 a 750, de 1200 a 1500 y de 1800 a 2200 | Propuesta al programar: la más barata de cada puerto cuesta lo justo para cumplir la regla de la sección 9 |
| 2026-12-27 | Los bichos de mar que se suman por ir en grupo no dan monedas de más | Propuesta al programar: una tripulación grande podía juntar para armas sin bajarse del barco |
| 2026-12-27 | Se hacen las islas 7 a 12 con sus ciudades, el jefe final en el mar y el bicho que lo controlaba (R62 a R68) | Pedido por quien dirige |
| 2026-12-27 | Los jefes importan más que las islas, que son sencillas: sus detalles y personajes pueden cambiar | Lo dijo quien dirige |
| 2026-12-27 | Un jefe en cada una de las islas 7 a 12, opcionales como los demás | Propuesta al programar: se pidió que los jefes fueran a más y con ideas propias |
| 2026-12-27 | Nombres e ideas de los ocho jefes nuevos, de las islas y del final | Propuesta al programar: quien dirige pidió la máxima creatividad (pregunta 27) |
| 2026-12-27 | La espada de fuego la suelta el último jefe de isla, y solo se consigue ahí | Propuesta al programar: que valga la pena enfrentarlo justo antes del final |
| 2026-12-27 | El Tragamares no era malo: lo manejaba Su Piojeza, y al final vuelve como amigo | Propuesta al programar (pregunta 1): sale de lo que se pidió, y va con el tono alegre |
| 2026-12-27 | En la batalla del mar pelea el barco: cañones que disparan solos de costado | Propuesta al programar: así mover el barco es pelear, también yendo solo y en móvil |
| 2026-12-27 | Las torretas le hacen muy poco al Tragamares | Propuesta al programar: con las cuatro puestas, lo vencían sin nadie |
| 2026-12-27 | Puerto 4 antes del final, sin armas nuevas | Propuesta al programar: es donde se gastan las monedas de las islas 10 a 12 (pregunta 19) |
| 2026-12-27 | Si naufragan contra Su Piojeza, no se repite la batalla del mar | Propuesta al programar: son dos peleas largas seguidas |
| 2026-12-27 | Los cofres de las islas 7 a 11 dan un corazón: 10 de vida máxima hasta acabar el viaje | Propuesta al programar: una recompensa que se nota contra el jefe siguiente |
| 2026-12-27 | La corona roja pide a todos los jefes en un mismo viaje, y es de cada quien | Propuesta al programar (pregunta 14) |
| 2026-12-27 | La vida de los jefes nuevos sube un 55 % por cada tripulante extra | Propuesta al programar: con un 35 %, una tripulación grande se saltaba media pelea |
| 2026-12-28 | Quien creó el juego regala armas a quien quiera, de manera permanente, temporal o por una partida, con un aviso (R69) | Pedido por quien dirige |
| 2026-12-28 | El aviso dice el @nombre de quien creó el juego, no su número de usuario | Propuesta al programar: el número no le dice nada a quien lo lee |
| 2026-12-28 | Un regalo temporal dura 1 hora, 1 día, 1 semana o 1 mes | Propuesta al programar: no se dijo cuánto |
| 2026-12-28 | Los regalos se pueden quitar | Propuesta al programar: para corregir una equivocación |
| 2026-12-28 | Solo se regala a quien está en el mismo servidor | Propuesta al programar: así el aviso le llega en el momento (pregunta 30) |
| 2026-12-28 | Salón de la Fama, tabla de las 10 personas con más victorias, corona roja para ellas y un lobby con menos ruido (R70 a R72) | Pedido por quien dirige |
| 2026-12-28 | Más munición y menos pociones (R73) | Pedido por quien dirige |
| 2026-12-28 | El barco va fluido para toda la tripulación, se puede nadar y los botones del móvil se rehacen (R74 a R76) | Pedido por quien dirige |
| 2026-12-28 | En el lobby, la vida solo sale si te falta, y los controles se apartan solos a los 14 segundos | Propuesta al programar: tapaban el Salón de la Fama y la tabla |
| 2026-12-28 | Los jefes tienen secuaces desde la isla 7, más cuanta más gente, y un 17 % más de vida (R77 y R78) | Pedido por quien dirige |
| 2026-12-28 | La corona roja es solo del top 10, y solo mientras lo sea. Quien vence a todos los jefes recibe una dorada con rubíes | Propuesta al programar (pregunta 32): la roja no puede significar dos cosas |
| 2026-12-28 | Con las mismas victorias va delante quien llegó antes, y cada viaje cuenta una sola vez por persona | Propuesta al programar: que la tabla no cambie sola |
| 2026-12-28 | Con más gente salen más secuaces, pero no más fuertes | Propuesta al programar: es lo que se pidió, que suba su número |
| 2026-12-28 | Los secuaces no dan monedas, pero sí munición y alguna curación | Propuesta al programar: así no conviene alargar la pelea, y nadie se queda sin balas en ella |
| 2026-12-28 | Con alguien más a bordo, el barco obedece al timón 0,2 segundos después | Propuesta al programar: es lo que hace que toda la tripulación lo vea girar a la vez. A solas, al momento |
| 2026-12-28 | Nadie se ahoga, y la cuerda que devuelve a cubierta es solo para quien se queda atrás | Propuesta al programar (pregunta 33) |
| 2026-12-28 | En móvil, las armas bajan al centro y desaparece el botón de cambiarlas | Propuesta al programar: era lo que se pulsaba al mover la cámara |
| 2026-12-28 | Lobby nuevo hecho en Blender, Salón de la Fama en un edificio, top 50 y tienda con las armas en grande (R79 a R81) | Pedido por quien dirige |
| 2026-12-28 | El lobby nuevo entra ya en el juego, sin esperar a una copia aparte | Pedido por quien dirige |
| 2026-12-28 | Hasta que se suban las mallas, el lobby se monta con piezas de Roblox | Propuesta al programar: así se ve ya, y al subirlas cambia el aspecto y no los sitios |
| 2026-12-28 | El disparo automático espera a que la mira se quede en el bicho, y se puede apagar | Propuesta al programar (pregunta 34): antes disparaba al pasar por encima |

---

## 14. Preguntas abiertas

1. ¿Te convence el final? *Hoy: se vence al Tragamares, se descubre que lo manejaba Su Piojeza y, al recuperar la luz, vuelve como amigo.*
2. *Respondida: 12 islas y una ciudad cada 3 (R52 y R62).*
3. Además de las coronas y las armas de pago, ¿se conserva algo al volver al lobby: monedas, armas compradas en los puertos, aspectos, nada?
4. Habrá varios mini jefes, todos distintos: ¿uno por cada tramo de 3 islas? *Hoy: uno en la isla 3, otro en la 6 y, desde la 7, uno en cada isla.*
5. Niveles y accesorios de armas: ¿cuánto cuestan, dónde se consiguen y duran un viaje o para siempre?
6. ¿Las trampas (púas y minas) también deben ser supercaras, como las torretas? Hoy cuestan 200 y 240.
7. ¿Naufragar debería doler más? Hoy se pierde el 20 % de las monedas, pero los cofres vuelven a llenarse.
8. ¿Se venden pociones en alguna tienda? *Hoy: no. Se encuentran, y la enfermería solo ofrece curarse (R38).*
9. Inventario: ¿están bien 6 huecos? ¿"Tirar" es soltar en el suelo o lanzar? *Hoy: 6 huecos y se suelta en el suelo. Las armas no se tiran (R44).*
10. Primer mini jefe: ¿cómo se llama y cómo es? ¿Sustituye al Rey Cangrejo o el Rey se queda en otra parte? *Hoy: ocupa su sitio, sin nombre y con aspecto de muñeco gris.*
11. Sin ver al Tragamares, ¿cómo se nota que sigue siendo el superdepredador que vamos persiguiendo? *Hoy: por lo que cuentan por radio, hasta la batalla final.*
12. ¿Cómo se llaman el hacha y la espada morada? *Hoy: "Hacha" y "Espada morada".*
13. *Respondida: la tienda del lobby vende todas las armas menos la pistola (R49).*
14. La corona por vencer a todos los jefes, ¿se gana en una sola partida o vale juntarlos en varias? ¿La recibe toda la tripulación? *Hoy: en un solo viaje, y la recibe quien haya ayudado contra todos, también contra los dos del final.*
15. ¿Al escondite del jefe se tiene que poder llegar solo con los movimientos básicos, sin armas compradas? *Hoy: sí.*
16. ¿Se quedan los hongos que te lanzan (Selva Rebote) y la lava (Volcancito)? *Hoy: sí, esas islas no se han rehecho.*
17. *Resuelta: la munición solo sale si alguien lleva un arma que la gaste.*
18. ¿Convence el Cangrejal nuevo para llevar ese diseño a las demás islas? ¿Cuáles llevan bosque? *Hoy: solo lo tiene Cangrejal; las islas 4 a 12 van con relieve normal.*
19. *Resuelta: tras la isla 12 hay un puerto 4, donde preparan el barco y se gastan las últimas monedas.*
20. "La espada" que pediste para después de la 9.ª isla, ¿es la morada, el sable Viento o las dos? *Hoy: las dos están en la 3.ª ciudad.*
21. *Respondida: con el dash o con ayuda de un compañero, y la tela se rompe sola a los 3 segundos (R55).*
22. *Respondida: se llama La Viuda Coronada y es opcional (R54 y R59).*
23. ¿El cielo nublado se queda también al navegar entre las islas 4 a 6? *Hoy: sí, desde que se deja Puerto Alegre hasta que se ve el puerto 2.*
24. La Viuda Coronada: la barriga mira al suelo. ¿Cómo la enseña para que se le pueda dar, sobre todo en móvil? *Hoy: se sienta a descansar y la deja de frente unos segundos.*
25. ¿Cómo se llaman las islas 4, 5 y 6, y la segunda ciudad? *Hoy: "Isla 4", "Isla 5", "Isla 6" y "Puerto 2".*
26. ¿Quieres en el puerto 2 algún arma que todavía no exista? *Hoy vende las cuatro que ya le tocaban (Gaviota, Rompemareas, AK-47 y Rifle), ahora más fuertes.* ¿Y en el puerto 4? *Hoy no tiene ninguna nueva.*
27. ¿Te gustan los jefes nuevos, sus nombres y los de sus islas? *Hoy: El Inquilino (Bahía Chatarra), Maestro Chasquido (Isla Compás), La Manta Eléctrica (Isla Calambre), El Gran Pulpini (Isla Chistera), El Farolero (Isla Candil), Forjamares (Isla Yunque) y Su Piojeza (El Faro Viejo). Cambiar un nombre es cambiar una línea.*
28. ¿Cómo se llaman los puertos 3 y 4? *Hoy: "Puerto 3" y "Puerto 4".*
29. Con el viaje entero hecho, ¿se guarda por dónde va cada tripulación, para seguir otro día? *Hoy: no.*
30. ¿Quieres regalar armas también a quien no está conectado, escribiendo su nombre? *Hoy: no, solo a quien está en tu mismo servidor.*
31. ¿Quiénes pasaron el juego antes de que se contaran las victorias, y qué día? *Hoy: nadie apuntado. Roblox no lo guardó, así que hay que escribirlos a mano en `HallConfig.luau`.*
32. La corona roja es ahora del top 10 (R71). ¿Qué recibe quien vence a todos los jefes, que antes se la llevaba? *Hoy: una corona dorada con rubíes.*
33. Nadar: ¿debería haber algo bajo el agua (botín, bichos) o hacer falta salir a respirar? *Hoy: no. Es para moverse y para volver al barco.*
34. Disparo automático en móvil: ¿encendido de fábrica? *Hoy: sí, y se apaga en la ayuda. Ese ajuste y el de la cámara no se guardan para otro día.*
35. ¿Te gusta lo que dicen los jefes al llamar a sus secuaces? *Dos frases cada uno, por ejemplo "¡Vecinos, a mí!" o "¡Que entre el coro!". Están en `Secuaces`, en `BossConfig.luau`.*
