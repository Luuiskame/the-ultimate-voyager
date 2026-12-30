# The Ultimate Voyager: documento del juego

Este es el documento vivo del juego: qué es, qué hay hecho y qué falta por decidir.
Lo mantiene el agente **`ideas`** a medida que hablas con él (también puedes editarlo a mano).

Cómo leerlo:

- La **sección 1** es lo que pidió quien dirige el juego. Manda sobre todo lo demás.
- Las **secciones 2 a 10** describen cómo lo interpreta el prototipo. Los nombres, diálogos y números son propuestas: cámbialos sin miedo.
- La **sección 12** guarda ideas sueltas; la **13**, las decisiones y su motivo; la **14**, lo que falta por responder.
- Los números exactos viven en `src/shared/Config/`. Aquí solo se copian los que ayudan a decidir. Si no coinciden, manda el código y hay que corregir este documento.
- Aquí se usan los **nombres en español**. En el juego salen en inglés desde el 2026-12-28 (R86): la equivalencia de cada uno está en la [guía de estilo](estilo.md#nombres-español-e-inglés).

---

## 1. Requisitos base

| # | Requisito | Prototipo |
|---|---|---|
| R1 | Juego de navegar en el mar: empiezas en una isla donde pasa algún evento y toca seguir al jefe mar adentro | Hecho |
| R2 | El jefe cruza islas superpeligrosas sin que le pase nada: es un superdepredador | Cambió con R18: se hunde al comienzo y ya no se le ve cruzarlas |
| R3 | En el barco toca pelear con todo tipo de bichos; mar adentro, unos cambian y otros se hacen más fuertes para adaptarse a territorios más hostiles | Hecho |
| R4 | Máximo 6 tripulantes; el tamaño se escoge en el lobby | Hecho |
| R5 | Diseños genéricos para monstruos y villano; más tarde se modelan bien | Cambió con R83: los bichos ya tienen diseño propio. Los jefes gustan como están |
| R6 | Lobby e inicio de la historia, sin cinemática de momento | Hecho |
| R7 | 6 tipos de armas (4 de fuego y 2 cuerpo a cuerpo) superdivertidas de usar | Hecho. Con R49, R50, R53 y R68 ya son 13 |
| R8 | Hay que conseguir combustible para el barco | Hecho |
| R9 | Cada 3 islas, un punto de reaparición seguro en una miniciudad: comprar armas y munición, curarse, chalecos y mejoras del bote (trampas y torretas automáticas, supercaras pero supereficientes) | Hecho: cuatro ciudades. Desde R90 no hace falta munición, y desde R106 ya no se reaparece en ellas |
| R10 | Código preparado para mejorar armas y ponerles accesorios | Hueco listo, sin contenido |
| R11 | Ambiente alegre | Hecho |
| R12 | Movilidad superbuena y rápida | Hecho |
| R13 | Este documento, un agente para ideas y mejoras que pueda escribir en él, y otro para resolver dudas | Hecho |
| R14 | Curaciones | Hecho: objetos que curan, bolsa y enfermería. Desde R92 tardan en hacer efecto y, desde R107, se recogen a mano |
| R15 | Los animales no atacan el barco: siempre que se pueda, se suben a atacar a la tripulación. El barco no tiene vida | Hecho |
| R16 | Manejar el inventario y tirar objetos | Hecho: bolsa de 6 huecos |
| R17 | El mundo se ve de grande, respecto al personaje, como en las capturas de referencia. El lobby de grupos, parecido a ellas | Hecho. Falta tu visto bueno sobre la escala |
| R18 | Al comienzo, el Tragamares se hunde al fondo y se va del mapa. No vuelve hasta el final | Hecho |
| R19 | Una flecha indica el camino a la siguiente isla | Hecho: flecha verde arriba en pantalla, con el nombre y los metros. Cuándo sale, en R95 |
| R20 | En la 3.ª isla hay un mini jefe opcional | Hecho. Desde R110 es Don Espumoso (propuesta) |
| R21 | Los mini jefes y sus nombres los elige quien dirige. Cada uno tiene un ataque especial y pelea distinto a los demás | Hecho con doce. Falta tu visto bueno sobre todos menos La Viuda Coronada: son propuestas (R62 y R110) |
| R22 | Las islas con enemigos y botín son más grandes, a la escala de las capturas. Algunas tienen 2 o 3 pisos | Hecho |
| R23 | En las islas con jefe, el jefe está en un lugar especial, más difícil de alcanzar | Hecho en las doce islas (sección 7) |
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
| R37 | Navegando de día, el cielo siempre es claro, sin llegar a ser demasiado alegre | Hecho. Las excepciones son las dos primeras islas, al atardecer (R84 y R85), las islas 4 a 6 (R57), el sitio de cada jefe y la batalla final |
| R38 | La clínica solo tiene una opción: curarse. El botiquín y el flotador extra desaparecen | Hecho |
| R39 | Las islas son más bien planas, a la escala del lobby, con relieve en bloques tipo Minecraft | Hecho en todas (R87) |
| R40 | En las islas hay casas para lootear, y puentes que conectan lo alto y ayudan a subir | Hecho en todas (R87) |
| R41 | Solo el lugar del jefe es súper distintivo. El bosque es el diseño de algunas islas, no de todas | Hecho (R87): la única con bosque es Selva Rebote |
| R42 | El resto de los personajes, las monedas y el botín van con el aspecto del mundo nuevo | Hecho. Con R82 y R83 cambiaron otra vez los vecinos y los bichos |
| R43 | Los barriles de combustible no se recogen solos: van al inventario y hay que echarlos en el barco | Hecho |
| R44 | Se puede tirar todo el botín que no sean las armas principales | Hecho |
| R45 | Más curaciones: pociones | Hecho: roja, verde y dorada |
| R46 | El juego es principalmente para móvil: es donde está casi todo su público | Hecho en dos teléfonos y una tableta **simulados** (sección 5). Falta probarlo en uno de verdad |
| R47 | Un poco más difícil | Hecho (sección 7) |
| R48 | La moneda del juego vale más | Hecho (sección 9) |
| R49 | Todas las armas se venden por Robux menos la pistola, y todas al mismo precio | Hecho. Lo del precio cambió con R105: cada una tiene el suyo |
| R50 | Una espada morada con animaciones, aspecto, elemento y ataque especial a juego | Hecho |
| R51 | Quien es dueño del juego tiene todos los objetos gratis y desde el principio | Hecho. En el lobby, desde R94, toma las armas del campo de tiro como todo el mundo; al zarpar las lleva todas |
| R52 | Serán 12 islas hasta el jefe final, y la economía se equilibra para eso. Las demás islas todavía no se hacen | Hecho: las 12 islas, los puertos y el jefe final (R62 a R68) |
| R53 | En las islas de descanso se venden una pistola mejorada, el R15, el AK-47 y el rifle, con precios y sin ser demasiado fuertes. La espada, después de la 9.ª isla (tercer puerto). Las demás armas, bien repartidas | Hecho (sección 6) |
| R54 | El segundo jefe es La Viuda Coronada, una araña viuda negra de estilo acuático, con un casco muy exótico que le protege la cabeza. Su punto débil es la barriga. Es superágil y rápida, pero de vez en cuando se queda quieta, pensando en quien juega en móvil | Hecho, con dificultad moderada (sección 7). Falta tu visto bueno |
| R55 | Tiene 2 ataques especiales: el casco se ilumina en rojo y lanza un láser; y lanza telarañas que, si te atrapan, hacen que te ataquen arañas pequeñas. Te sueltas con el dash o rompiendo tus compañeros la tela, y si no, se rompe sola a los 3 segundos | Hecho (sección 7) |
| R56 | Sus 3 niveles van de arañas, sin pasarse. Reutilizan los elementos del ambiente y solo añaden telarañas. La isla del jefe va acorde a él | Hecho (sección 3). Falta tu visto bueno |
| R57 | En esos 3 niveles hay menos luz de lo normal: un poco nublado | Hecho (sección 3) |
| R58 | La vida del jefe va según la cantidad de jugadores | Hecho con todos los jefes (sección 7) |
| R59 | De momento, todos los jefes de las islas son opcionales | Hecho con los doce |
| R60 | La segunda ciudad segura (puerto 2, tras la isla 6) es una copia de la primera | Hecho (sección 3). Falta su nombre |
| R61 | En la segunda ciudad se venden armas mejores. La espada sigue en la tercera. Los precios van acorde: no es fácil comprar si te saltas islas o peleas poco | Hecho (secciones 6 y 9). Con R90 y R87 subieron un poco los precios. Falta tu visto bueno |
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
| R73 | Más munición y menos pociones | Cambió con R90: ya no hay munición. Las pociones siguen saliendo poco |
| R74 | Cuando alguien conduce el barco, los demás no sienten tirones | Hecho (sección 8). Falta probarlo con más gente y con el juego publicado |
| R75 | Se puede nadar | Hecho (sección 5) |
| R76 | En el teléfono, que no se cambie de arma ni se dispare sin querer al mover la cámara. Y que los botones estén lo mejor colocados posible | Hecho (sección 5). Falta probarlo en un teléfono de verdad |
| R77 | Los jefes tienen secuaces, y más cuanta más gente juegue. Desde la 7.ª isla | Hecho (sección 7). El Tragamares, con R91. Falta tu visto bueno sobre sus frases |
| R78 | Los jefes tienen un 17 % más de vida | Hecho con todos (sección 7) |
| R79 | El lobby, hecho en Blender: más acogedor, limpio y ordenado, muy cercano a la captura de la tarde morada | En el juego (secciones 3 y 4), con piezas de Roblox: de momento gusta así, y lo más importante eran los colores. Subir las mallas queda como opción |
| R80 | El Salón de la Fama es un edificio: las primeras personas en pasar el juego, el top 10 en grande y el top 50 aparte. El top 10, también en otro sitio | Hecho (sección 4). Falta verlo con el juego publicado |
| R81 | En la tienda del lobby, los artículos se ven en grande y con sus características | Hecho (sección 9) |
| R82 | El juego sigue unas líneas estéticas marcadas, que lo distinguen de algo genérico | Hecho: están escritas, con fotos, en la [guía de estilo](estilo.md). Falta tu visto bueno |
| R83 | Los enemigos de siempre cambian de qué son y de aspecto. Se quedan sus ataques y su comportamiento, y los jefes, con sus conceptos y animaciones, no se tocan. Se busca rendimiento, diseño con criterio, originalidad y que sea divertido | Hecho: ahora son los Cachivaches (sección 7). Falta tu visto bueno (pregunta 36) |
| R84 | La isla del comienzo se rehace con la estética del lobby: más bonita y acorde al resto | Hecho (sección 3). Falta tu visto bueno |
| R85 | La primera isla con enemigos, también | Hecho: Cangrejal (sección 3). Falta tu visto bueno |
| R86 | Los textos del juego, en inglés | Hecho en todo el juego. Los nombres son propuestas (pregunta 36) |
| R87 | Las demás islas se terminan con el mismo diseño que las primeras | Hecho: las islas 2 a 12, los cuatro puertos y El Faro Viejo (sección 3). Falta tu visto bueno (pregunta 39) |
| R88 | Se entiende mejor que el bicho usó al Tragamares | Hecho, con pistas desde el comienzo y una escena al vencerlo (sección 2). Falta tu visto bueno sobre los textos |
| R89 | El camino va más guiado desde la pelea con el Tragamares hasta la del bicho que lo controlaba | Hecho: un rastro de luz en el mar y en tierra (sección 2) |
| R90 | Las balas de las armas son infinitas | Hecho: solo se recarga (sección 6) |
| R91 | El Tragamares tiene secuaces en alguna de las fases, y más cuantos más jugadores haya | Hecho, en el segundo y el tercer tramo (sección 7) |
| R92 | Las curaciones tardan unos segundos en tomarse y en hacer efecto | Hecho (sección 4). Falta tu visto bueno sobre los tiempos |
| R93 | Las armas que se consiguen en las islas no se conservan entre sesiones: solo las que cuestan Robux | Hecho. También se conservan las que regala quien creó el juego (R69) |
| R94 | Al entrar no se tienen todas las armas: cada quien las toma en la zona de tiro | Hecho (sección 4) |
| R95 | Nada más tomar el barco sale la flecha hacia la siguiente isla | Hecho (sección 4) |
| R96 | Cada persona tiene 2 vidas. En grupos de 4 o más, 1 | Hecho (sección 4). Desde R106, para todo el viaje |
| R97 | Volver, o traer de vuelta a alguien de la tripulación, cuesta 50 Robux. El admin trae a quien quiera gratis | Hecho (secciones 4 y 9). El producto está a la venta, a 52 Robux |
| R98 | Se nota la diferencia entre el arma con la que se empieza y las que se compran más adelante en los puertos | Hecho: cada puerto pega bastante más que el anterior (sección 6). Medido con un robot y un solo jefe; falta probarlo con gente |
| R99 | Las armas de Robux mejoran siguiendo la estética del juego, con animaciones hasta en reposo | Hecho (sección 6). Falta tu visto bueno |
| R100 | Auras de pago con buenas animaciones, buscando siempre el rendimiento en móvil | Hecho: cuatro de pago, ya a la venta (sección 9). Falta tu visto bueno (pregunta 41) |
| R101 | El top global resalta más: con fuego y el puesto de cada quien. En los ajustes se elige enseñar la corona, el top o ninguno | Hecho (sección 4). Falta verlo con el juego publicado |
| R102 | Recompensas por entrar en varios días (auras, armas y skins de armas) y por tiempo de juego. Lo mejor es para la tienda de Robux | Hecho (sección 9). Falta tu visto bueno sobre lo que toca cada día (pregunta 42) |
| R103 | Las skins y las auras se hacen en Blender, ligeras en el móvil y sin tapar al personaje | Hecho, sin subir nada a Roblox (secciones 9 y 11) |
| R104 | En el lobby se ven los nombres de los demás y, durante el viaje, dónde está cada compañero | Hecho (sección 4). Probado con compañeros de mentira: falta con gente |
| R105 | Un pase para cada arma, con precios distintos según su diseño, su descripción y cuántos Robux se llevan entre sí | Hecho: los 21 pases están publicados y a la venta desde el 2026-12-29 ([nombres, textos y precios](pases.md)). Falta probar una compra de verdad |
| R106 | Las vidas son para toda la partida: una o dos. Cuando se gastan, cada muerte se paga con Robux, siempre | Hecho (secciones 4 y 9). Falta publicarlo, y tu visto bueno sobre los detalles (pregunta 40) |
| R107 | Las curaciones no se recogen solas | Hecho: se quedan en el suelo hasta que alguien pulsa para tomarlas (sección 4) |
| R108 | El barco ya no deja a nadie atrapado debajo | Hecho (sección 8). Falta probarlo con el juego publicado |
| R109 | Quien dispara a un jefe desde el borde de su zona, donde no le puede dar, tiene un castigo | Hecho con todos los jefes de las islas (sección 7). Falta tu visto bueno sobre los tiempos (pregunta 45) |
| R110 | Las seis primeras islas enganchan más, con más jefes o lo que haga falta y sin subir mucho la dificultad | Hecho: un jefe en cada isla y todo lo que lleva hasta él, los tablones del barco y el Cofre Gallina (secciones 4, 7 y 8). Son propuestas (pregunta 44) |
| R111 | Saber en qué isla deja de jugar la gente, para mejorar la retención con datos | Hecho: sale en las estadísticas de Roblox ([cómo leerlas](estadisticas.md)). Falta publicarlo y ver llegar los primeros datos |
| R112 | Los enemigos sueltan un 26 % menos de curaciones | Hecho: antes, uno de cada ocho; ahora, uno de cada once, más o menos (sección 4) |
| R113 | Al pelear cuerpo a cuerpo, el juego ya no tira de ti hacia atrás | Hecho (sección 5). Falta que lo sientas tú contra un jefe |
| R114 | Las auras, las armas cuerpo a cuerpo y, sobre todo, la Espada morada y su poder, mucho más llamativas: que den prestigio | Hecho (secciones 6 y 9). Falta tu visto bueno (pregunta 47) y verlo en un teléfono de verdad |
| R115 | En la primera isla queda claro que hay que acabar con las nasas, y hasta entonces no se puede llevar el barco | Hecho (sección 2). Falta publicarlo |
| R116 | Cuatro auras de pago más, sutiles: que no ocupen ni llamen demasiado, pero den prestigio | Hecho (sección 9), con sus pases a la venta desde el 2026-12-30. Falta publicar el juego y tu visto bueno (pregunta 48) |
| R117 | En el lobby, el sitio de donde se zarpa se ve bien y no agobia; las farolas no estorban junto a la hoguera y las ventanas no parpadean | Hecho (sección 4): el muelle queda a cielo abierto. Falta publicarlo y tu visto bueno |

**Orden de pruebas:** lobby → movilidad y primeras 3 islas con la primera ciudad → conceptos de las armas.

**Próximos cambios grandes** (fuera del prototipo): historia, animaciones, jugabilidad y mundo (ambiente y construcción).

---

## 2. Historia

**Premisa.** En Isla Brisa se celebra la Fiesta del Faro, cuya luz guía a todos los barcos. La tripulación tiene el honor de encenderlo... y del mar salta el **Tragamares**, que se traga la luz. Nada le hace un rasguño, pero todo lo que come le brilla en la panza. Después se hunde con ella y nadie sabe dónde duerme. Hay que subirse a La Patita Valiente, buscarlo mar adentro y recuperar la luz.

**Personajes**

| Quién | Papel |
|---|---|
| Tragamares | Gigante, glotón y, en el fondo, un buenazo. Aparece al comienzo, se traga la luz sin saber por qué, se hunde y no vuelve hasta la batalla final. Al vencerlo se descubre que era un títere |
| Su Piojeza | La villana de verdad (propuesta): un piojo de mar con corona que vivía en la lengua del Tragamares y lo manejaba con hilos hechos de luz robada. Existe un bicho parecido: se come la lengua de un pez y se queda en su lugar |
| Abuela Marea | Mentora. Presta su brújula, cuya flecha apunta a la siguiente isla, y luego habla por radio |
| Farero Lucio | Cuida el faro de Isla Brisa |
| Capitana Tuerca | Lleva los astilleros. En el puerto 4 prepara el barco para la batalla final |

**Lo que se juega hoy**

1. Fiesta en Isla Brisa: subir al faro y tocar la campana.
2. Se enciende la luz, tiembla el agua y sale el Tragamares. Unos hilos dorados tiran de él, le cierran la boca de golpe... y se la traga. Ni él entiende por qué lo ha hecho.
3. Se hunde y desaparece. Las luces del pueblo se apagan en cadena, y las migas de luz que se le caen despiertan a las nasas de la fiesta: defender la isla. Un título lo anuncia, una flecha roja señala a cada quien la nasa que tiene más cerca y, hasta que caiga la última, el timón no se puede coger: un aviso dice cuántas quedan (R115).
4. Al barco: en cuanto alguien toma el timón sale la flecha, para toda la tripulación.
5. Tres islas cada vez más peligrosas, con un jefe opcional en cada una: el Capitán Tenazas, el Profe Globo y Don Espumoso.
6. Puerto Alegre, la primera ciudad segura.
7. Se nubla: tres islas de lámparas de araña y telarañas, con Madame Bobina, Dama Campanela y, en la última, La Viuda Coronada. También son opcionales.
8. Se despeja y aparece el puerto 2, la segunda ciudad segura, con armas mejores.
9. Tres islas con un jefe en cada una: El Inquilino, Maestro Chasquido y La Manta Eléctrica. Después, el puerto 3.
10. Otras tres: El Gran Pulpini, El Farolero y Forjamares, que suelta la espada de fuego.
11. Puerto 4: al barco le montan seis cañones y una caldera que no se apaga.
12. **La Dentadura:** el Tragamares sale del fondo. Batalla en alta mar, moviendo el barco. Antes de cada ataque se ve cómo los hilos tiran de él, y desde dentro de su boca una voz le da órdenes.
13. Vencido, tose... y de su boca sale Su Piojeza. Presume de cómo lo maneja: tira de los hilos y él muerde. Al tercer tirón se le parten, y huye a El Faro Viejo de un salto.
14. **El rastro:** del hilo roto que arrastra va cayendo luz. Se sigue por el mar hasta el muelle y, ya en tierra, hasta el escenario.
15. **El Faro Viejo**, convertido en su teatro de títeres: pelea con ella en tierra. Al vencerla se rompen los hilos y se desploma el títere con el que lo manejaba.
16. En su trono está el cofre con la luz. Al abrirlo se enciende el faro, amanece, el Tragamares vuelve dando saltos, ya como amigo, y sale el "FIN" con la corona de cada quien. De ahí, al lobby.

Los diálogos salen en pantalla sin cinemáticas, salvo cuatro escenas cortas: cuando se traga la luz y tres en el final.

**El Tragamares desaparece (R18)**

- Se traga la luz, se hunde al fondo y se va del mapa. Vuelve en la batalla final.
- No deja estela ni salta sobre las islas: el camino lo marca la flecha (R19).
- Que lo seguimos persiguiendo solo se nota en lo que cuentan la Abuela y el Farero (pregunta 11).

**El títere y quién movía los hilos (R88): hecho, falta tu visto bueno**

Antes solo se contaba al final. Ahora hay pistas durante todo el viaje, y la última se ve en vez de contarse. Los textos son propuestas:

| Cuándo | Qué se ve o se oye |
|---|---|
| Al tragarse la luz | Los hilos dorados le cierran la boca. *"¿Eh? ¿Por qué he hecho ESO?"* |
| Al zarpar | Lucio no lo entiende: el Tragamares lo saludaba cada mañana. Y ha visto unos hilos dorados en su boca |
| Puerto 2 | Los marineros juran que nunca le hizo daño a nadie. Entonces, ¿quién lo obliga? |
| Puerto 3 | Lucio encuentra uno de esos hilos en su faro |
| La batalla | Los hilos le dan un tirón antes de cada ataque. Al empezar el segundo y el tercer tramo le grita una voz sin nombre, con el retrato en sombra. De su boca salen también piojitos con corona |
| Al vencerlo | Sale Su Piojeza, tira de los hilos y él muerde, dos veces. Se le parten. *"¿Puedo... dejar de masticar?"* |
| El Faro Viejo | Un títere del Tragamares, enorme, cuelga sobre el escenario, junto a un cartel: *"MI TÍTERE. MI MAR. MIS REGLAS."* Cae cuando la vencen |

**De una pelea a la otra, sin perderse (R89): hecho**

- El hilo roto que arrastra Su Piojeza deja un rastro de luz sobre el agua, del sitio de la batalla al muelle de El Faro Viejo.
- El objetivo dice en cada momento qué toca: que alguien tome el timón, seguir el rastro y, en tierra, que está en el escenario.
- En la isla, el rastro sigue por el camino hasta la plaza. La flecha señala lo mismo.

**Por qué se levantan los trastos (propuesta, R83)**

- El Tragamares mastica con la boca abierta. Cada miga de luz que se le cae despierta un trasto del puerto: esos son los Cachivaches.
- Por eso brillan del mismo color que el faro, y al romperse la miga sale volando.
- Los jefes son otra cosa: animales del mar con un oficio. No los despierta nadie.

---

## 3. Mundo y ruta

La ruta va en línea hacia mar adentro. Entre paradas hay algo más de 20 segundos a toda máquina, sin contar peleas.

**El juego completo (R52):** 12 islas, una ciudad cada 3 y, después de la última, el jefe final. Está todo hecho:

| Parada | Nivel | Qué la hace distinta | Cofre |
|---|---|---|---|
| **Isla Brisa** (inicio) | 1 | El pueblo de la Fiesta del Faro: plaza, puestos y casas, y sobre un peñasco el faro con su campana | |
| **Cangrejal** | 1 | Un pueblo de pescar cangrejos, abandonado: casas con botín, puentes entre las cimas y el cofre en la más alta, de cebo dentro de una nasa gigante. Delante tiene su pesquero el Capitán Tenazas, que pesca personas. La isla para aprender | 50 monedas, 1 poción roja y medio corazón |
| **Selva Rebote** | 2 | Un bosque de futuros mástiles donde se hacían velas. Con las que salían mal montaron trampolines, y se va a todas partes de un salto. En la cima solo se entra volando: allí siguen el barco que rebotó y el Profe Globo, que da clase de gimnasia | 80 monedas, 1 poción verde y medio corazón |
| **Volcancito** | 3 | Un balneario con el volcán enchufado a la fontanería: del grifo sale lava, que quema y te hace rebotar. Se sube por tinas, cada una más caliente que la anterior, hasta el cráter, que es el baño de Don Espumoso | 130 monedas, 1 poción dorada y medio corazón |
| **Puerto Alegre** (ciudad) | | Zona segura partida en dos por un canal: tiendas y punto de reaparición | |
| **Isla 4** (nombre por decidir) | 4 | Un pueblo de remendadores que ya no sabe qué redes son suyas y cuáles son telarañas. La más grande cuelga en medio, y la sujeta el cofre. Debajo borda Madame Bobina, en un bastidor gigante. Aquí empiezan las lámparas de araña | 90 monedas, 1 poción roja y medio corazón |
| **Isla 5** (nombre por decidir) | 4 | Un cañón con la fábrica de velas y lámparas. Un día el género se bajó de los ganchos y se marchó andando. Se cruza por dentro o de cresta en cresta. En medio canta Dama Campanela, colgada donde iba la mejor lámpara, y al fondo, en lo alto de la vela más grande, está el cofre | 110 monedas, 1 poción verde y medio corazón |
| **Isla 6** (nombre por decidir) | 4 | El pueblo de La Viuda Coronada, donde se ha casado seis veces. Queda la tarta del último banquete, una nota de cada novio que salió corriendo y, en lo alto, su guarida | 260 monedas, 1 poción dorada, 1 verde y medio corazón |
| **Puerto 2** (ciudad, nombre por decidir) | | Zona segura: una copia de Puerto Alegre, con armas mejores en su armería | |
| **Bahía Chatarra** (isla 7) | 5 | Un cementerio de barcos metido a inmobiliaria: se alquila todo lo que tenga techo. En la Cala de los Restos vive El Inquilino | 300 monedas, 1 poción verde, 1 dorada y 1 corazón |
| **Isla Compás** (isla 8) | 5 | Un pueblo de músicos, con un instrumento en cada tejado, a los que echó el director nuevo por toser. Por las teclas de un órgano se sube a El Tablado, un suelo de 25 losas donde dirige Maestro Chasquido | 340 monedas, 1 poción verde, 1 dorada y 1 corazón |
| **Isla Calambre** (isla 9) | 5 | La lavandería del archipiélago: la ropa se seca de un fogonazo. Lo más alto es una cama gigante, y sus patas, los cuatro mástiles entre los que duerme La Manta Eléctrica | 380 monedas, 2 pociones verdes, 1 dorada y 1 corazón |
| **Puerto 3** (ciudad, nombre por decidir) | | Otra copia. Aquí se venden las dos espadas | |
| **Isla Chistera** (isla 10) | 6 | Una feria de magia en la que todo salió regular: hay una casa serrada por la mitad que sigue sin pegar. Una escalera de cartas gigantes lleva a La Carpa de El Gran Pulpini | 440 monedas, 2 pociones verdes, 1 dorada y 1 corazón |
| **Isla Candil** (isla 11) | 6 | Un pueblo con tanto miedo a la oscuridad que puso faroles hasta en los tejados. Se los apagaron todos: los pocos encendidos señalan el camino a La Sima, un pozo sin luz con un cofre en medio... que es El Farolero | 500 monedas, 2 pociones verdes, 1 dorada y 1 corazón |
| **Isla Yunque** (isla 12) | 6 | La fundición de anclas de toda la costa, con un volcán por horno. La última ancla es más grande que el barco que la lleva. Por yunques gigantes se sube a La Fragua de Forjamares | 600 monedas, 2 pociones verdes, 2 doradas y **la espada de fuego** |
| **Puerto 4** (ciudad, nombre por decidir) | | La última copia: aquí preparan el barco para la batalla final | |
| **La Dentadura** (alta mar) | 7 | Cinco colmillos de roca y el Tragamares. Se pelea desde el barco | |
| **El Faro Viejo** (última isla) | 7 | La isla de los primeros fareros, convertida en teatro de títeres: un faro torcido del que salen todos los hilos y, a sus pies, la plaza de Su Piojeza | 1000 monedas y la luz del faro. Al abrirlo termina el juego |

**Para abrir el cofre de una isla hay que vencer a su jefe,** en las doce. Cada **corazón** da 10 de vida máxima a toda la tripulación hasta el final del viaje, y medio, 5 (propuesta).

**En mar abierto** salen pocos bichos (R36): botes con ojos, botas voladoras y paraguas que estallan, dos veces por tramo. Van a más a medida que avanzas: el tramo más duro es el último.

**La ruta es un pasillo.** Si el barco se aleja demasiado, una corriente lo trae de vuelta: así nadie llega al borde del mar construido.

**Aspecto sobrio (R30): hecho**

Las reglas, los colores y las fotos están en la [guía de estilo](estilo.md) (R82). Lo principal:

- Colores apagados. Personajes, bichos, monedas y botín siguen el mismo aspecto (R42): bloques con textura, pocas piezas y brillo solo en lo que brilla. Cada personaje lleva su cara, su ropa y algo de su oficio, y sale en un retrato cuando habla o atiende.
- Texturas en suelo, madera, piedra y tejados, con los materiales de Roblox: pesan poco en móvil (R27).
- Pocas esferas, cilindros y contornos circulares. Rocas, islas y adornos angulosos e irregulares.
- **Muelle (R32):** como el [del muelle](referencias/lobby-escala-muelle.png): madera oscura, postes finos, techo azul grisáceo, faroles y un cartel colgados, tablas separadas. El del lobby, desde R117, no lleva techo: solo una portada de cuatro postes con los carteles.
- **Cielo (R37):** azul suave con muchas nubes blancas y grises, y un horizonte que se funde en azul. Siempre claro al navegar de día. En el lobby, Isla Brisa y Cangrejal, una tarde morada y nublada, con ventanas y faroles encendidos (R79, R84 y R85): al alejarse de Cangrejal se despeja. Solo hay noche un momento, en el final.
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

- Vale para las cuatro ciudades. Puerto Alegre es la primera y sirve de molde para las demás. Ya no se reaparece en ellas (R106): son para comprar y curarse.
- Los puertos 2, 3 y 4 son copias exactas (R60): los mismos edificios, tiendas y tenderos. Solo cambian el nombre del cartel, los colores, el barco que hay amarrado y lo que vende la armería. Lo que se retoque en Puerto Alegre cambia también en ellos.
- **Con la estética del lobby (R87):** malecón, tiendas de frente al agua y, detrás, terrazas de bloques con casas.
- Dos mitades con un canal en medio: el barco entra por debajo de un puente y amarra dentro. El canal mide 120 studs de ancho; el barco, 44.
- En una orilla está lo del barco: gasolinera, enfermería y astillero. En la otra, la armería y los chalecos. Se cruza por el puente o nadando.

**A lo lejos**, cada isla se ve como una silueta sencilla hasta que te acercas. La silueta se crea sola a partir de la isla, también si la construyes tú a mano.

**Escala del mundo (R17)**

Referencias: [plaza](referencias/lobby-escala-plaza.png) y [muelle](referencias/lobby-escala-muelle.png). Son de otro juego: de ellas se toma **la escala y la disposición**, no sus modelos, personajes ni carteles.

- El personaje se ve pequeño frente al mundo. Medidas a ojo, en "personajes de alto" (uno son unos 5 studs): farola 4; pabellón del muelle 6; casa de dos pisos y tablón gigante, 8 o más. Así están construidos.
- Espacios abiertos y amplios, con el mar visible alrededor.
- Adornos gigantes y graciosos que sirven de punto de referencia.
- Vale para todo el mundo (lobby, islas y ciudad), no solo para el lobby.

**Islas grandes y en varios pisos (R22 y R23)**

- Las islas con enemigos y botín miden entre 280 y 300 studs de radio (antes, entre 185 y 200). De punta a punta son unos 15 segundos corriendo.
- Todas tienen cimas a varias alturas, y a la guarida de cada jefe se sube por una ruta de plataformas que va con el tema de su isla: tinas, regalos, cartas, yunques...
- Al cráter de Volcancito también se sube por un camino escondido entre peñascos, y a la guarida de la isla 6, por una cama elástica escondida. A todas las guaridas se llega con los movimientos básicos.
- **Pocos detalles (R28):** formas grandes y claras. La sensación de tamaño la dan las construcciones y unos pocos adornos gigantes, no la cantidad de cosas.
- **Reutilizar (R28):** un juego común de piezas (casas, pisos, escaleras, rocas, palmeras, muelles) que se repite entre islas cambiando color, tamaño y giro. Está en `src/server/World/Kit.luau` y, lo de los pueblos con la estética del lobby, en `Village.luau`.

**Isla Brisa, el pueblo de la fiesta (R84): hecha, falta tu visto bueno**

- Al atardecer, como el lobby. La plaza lleva de mástil el palo mayor de un barco, con guirnaldas, mesas puestas y puestos de flores, pescado y jugo.
- Alrededor, seis casas de cal y madera. Una es un barco del revés que se llama *Insumergible*.
- El faro está sobre un peñasco y mide unos 15 personajes. Al balcón de la campana se sube por una escalera de caracol, andando y en 5 segundos, o de un salto desde un trampolín.
- **Las luces del pueblo viven del faro (propuesta):** cuando el Tragamares se lo traga, se apagan en cadena desde la torre hacia el mar.
- Las nasas de la fiesta están a la vista, vacías y a oscuras. Son las que luego se levantan: 6, y 2 más por cada tripulante extra, como antes.

**Cangrejal, el pueblo que se quedó sin vecinos (R85): hecho, falta tu visto bueno**

- Vivía de pescar cangrejos. La gente se fue; las nasas se quedaron, y ahora pescan ellas (propuesta).
- Las seis casas siguen abiertas y con la luz puesta, y en cada una hay una nota de quien se marchó. Se dejaron hasta la ropa tendida.
- El cofre hace de cebo dentro de la nasa más grande de todas, en lo más alto. El cartel dice que no es una trampa.
- Se mantuvo lo que ya funcionaba: el relieve en bloques, las rampas, los puentes y el sitio de bichos, barriles y cofre. Del muelle al cofre se llega en unos 17 segundos, pero desde R110 el Capitán Tenazas pesca justo delante.

**Relieve en bloques, casas y puentes (R39 a R41): hecho en todas las islas (R87)**

- Base amplia y más bien plana, con la escala de la [plaza](referencias/lobby-escala-plaza.png).
- El relieve sube en escalones de bloques: paredes rectas y cimas planas, sin colinas suaves ni conos. Bloques grandes, por el móvil (R27).
- Cada nivel mide lo mismo que un piso de casa (14 studs): así los tejados quedan a ras de las cimas y se puede andar por ellos.
- Casas en las que se entra para lootear: seis en cada isla con enemigos. Cuatro son de un piso y dos, de dos (en la isla 7, tres y tres).
- Puentes entre las zonas altas. Se sube por rampas de tablones, por dentro de las casas de dos pisos o a saltos.
- El bosque como el de la [captura](referencias/isla-bosque-con-pisos-de-madera.png) es solo de Selva Rebote.
- Lo único súper distintivo es el lugar del jefe. El resto reutiliza las mismas piezas (R28).

**Botín de las casas (R40)**

- Monedas, mangos, cocos, pociones y, a veces, un barril.
- Las monedas las recibe entera toda la tripulación.
- Cada casa da siempre monedas: 4 sueltas o, una de cada cinco veces, un cofre con 12. Aparte hay un sitio más en las de un piso y tres en las de dos. De esos, casi un tercio están vacíos; en los demás hay, a partes iguales, monedas o algo para curarse y, de vez en cuando, un barril.
- También hay algo en dos o tres cimas sin casa, como premio por subir.
- Antes solo había casas en Cangrejal y daban más. Ahora están en todas las islas, así que cada una da menos (sección 9).

**Las demás islas, con la misma estética (R87): hechas, falta tu visto bueno (pregunta 39)**

- Todas comparten las mismas piezas que Isla Brisa y Cangrejal: casas de cal y madera, bloques, rampas, puentes, faroles y letreros con chiste. Así no crece el trabajo ni lo que pesan (R27 y R28).
- Lo que las distingue es **una sola idea cada una** (la de la tabla), que cuentan sus casas, sus letreros y dos o tres adornos gigantes. En cada casa hay una nota de quien vivía allí.
- Se mantuvo lo que no se pidió cambiar: su nivel, sus bichos, sus barriles, el premio del cofre y, sobre todo, el lugar donde se pelea con cada jefe.
- Se comprobó con un personaje que lo recorre solo: a todos los cofres y cimas se llega con los movimientos básicos.

Para retocar una isla (en `src/server/World/Islands`, un archivo por isla):

- `Layout.luau` coloca bloques, rampas, puentes y casas a partir de una lista corta de cada isla, y reparte el botín y las plantas sin que se pisen.
- **Se ve sin dar a Play:** en modo edición, `workspace:SetAttribute("VerIsla", "Isla7")` y ejecutar `tools/isla.luau`.
- Los bichos suben por las rampas, entran en las casas y no atraviesan paredes. A los grupos que van en alto se les pone su altura (`Y`, en `RouteConfig.luau`).

**Segundo tramo: las islas de la araña (R56 y R57), hechas**

- Son las islas 4, 5 y 6. La araña está en la 6.ª; en las otras dos hay otras jefas (R110). Los nombres de las islas están por decidir (pregunta 25).
- Tema de arañas, sin pasarse: menos de la mitad de los bichos de cada isla lo son. Desde R83 son **lámparas de araña** que andan sobre sus brazos (propuesta). El resto son los de siempre.
- Se construyen con las mismas piezas que las demás islas (R28). Lo único nuevo del ambiente es la decoración de telarañas: cuelgan entre árboles secos, bajo los puentes y de lado a lado del cañón. Son solo adorno: no frenan ni paran los tiros.
- Menos luz de lo normal y cielo un poco nublado. Se va cerrando al salir de Puerto Alegre, también navegando, y se despeja al acercarse al puerto 2 (propuesta, pregunta 23).
- La isla del jefe va acorde a la araña: la guarida es un cráter rodeado de colmillos de roca, con telarañas entre ellos y otra enorme en el suelo. Es el lugar distintivo del tramo (R41).

**Tercer y cuarto tramo: las islas 7 a 12 (R62), hechas**

- Lo que importa son sus jefes (sección 7), y el lugar de cada uno está como estaba. Alrededor tienen ahora un pueblo que va con su oficio (R87).
- Se navega de día y con el cielo claro (R37). Cada jefe tiene su propia luz, que solo se nota al acercarse a él: tormenta en la isla 9, oscuridad en La Sima, resplandor de fragua en la 12.
- A todos los jefes se llega con los movimientos básicos, sin armas compradas.

**La Dentadura y El Faro Viejo: el final, hecho**

- Cinco colmillos de roca de 66 studs que salen del mar. Alrededor, los barcos que lo intentaron antes: *Insumergible*, *Insumergible II* e *Insumergible III*.
- **El Faro Viejo es un teatro de títeres (R88, propuesta):** telón, escenario, taquilla y, de público, los cubos y las fregonas del faro con una cara pintada. De la linterna bajan todos los hilos, y de uno cuelga el títere del Tragamares.
- La batalla empieza al llegar. Mientras dura, el barco no puede salir de esa zona.
- Quien cae contra Su Piojeza y aún tiene vidas vuelve al muelle de la isla, no al barco.
- **El cielo cuenta la historia (propuesta):** tormenta en la batalla, calma al vencerlo, noche al abrir el cofre y amanecer cuando se enciende el faro.

---

## 4. Cómo se juega

**El bucle:** navegar → pelear en cubierta → desembarcar por barriles, lo que haya en las casas y el cofre que guarda el jefe → echar los barriles en la caldera → cada 3 islas, gastar en la ciudad.

- **Tripulación:** en el lobby te subes a un muelle y ya eres del grupo. Quien llega primero es capitán, elige el tamaño (1 a 6) y da la orden de zarpar. Los bichos tienen un 35 % más de vida por cada tripulante extra.
- **Cada tripulación, aparte (R29):** el lobby lo comparte todo el mundo. Al zarpar, el grupo pasa entero a un servidor propio, solo con el mar. Nadie de fuera puede entrar en ese viaje, y puede haber muchos a la vez. Al terminar, todos vuelven al lobby.
- **Combustible (R43):** cada barril da 20 (el tanque es de 100). Se recoge pulsando, ocupa un hueco entero de la bolsa y se echa en la caldera del barco: una pulsación mete los que hagan falta. Sin combustible se rema muy despacio. Cada isla pide 2 barriles, pero se puede pasar de largo si te alcanza. Desde el puerto 4, la caldera ya no se apaga nunca (R64).
- **Botín:** las monedas de cada bicho y de cada cofre las recibe entera toda la tripulación, así nadie compite. Más o menos uno de cada once suelta además una curación (R112), que se queda en el suelo. Los secuaces de los jefes no dan monedas, pero sí alguna curación.
- **Vida:** 100, y más con los corazones de los cofres: 5 en cada una de las seis primeras islas y 10 en cada una de la 7 a la 11 (hasta 180, solo durante ese viaje). Sola se regenera hasta el 40 %; el resto se cura con objetos de la bolsa o en la ciudad. El chaleco absorbe el 70 % del daño hasta gastarse.
- **Dos vidas para todo el viaje (R96 y R106):** cada persona zarpa con 2. En grupos de 4 o más, con 1. Al caer se gasta una y se vuelve al barco a los 7 segundos. No se recuperan nunca, tampoco en los puertos. Sin ninguna, para volver hay que pagar (más abajo).
- **Naufragio:** si están fuera todos y nadie paga por volver, el viaje acaba ahí y se regresa al lobby. El barco no se puede hundir (R15).
- **La flecha (R95)** sale en cuanto alguien toma el timón para irse, para toda la tripulación, y apunta a la siguiente isla. En tierra no estorba: vuelve al subir al barco.
- **Los barriles que llevas** se quedan en el suelo si caes, y cualquiera puede recogerlos. Si te vas de la partida o se te corta la conexión, aparecen en la cubierta del barco.
- **Hombre al agua:** se nada con libertad, también lejos del barco (R75). La cuerda que devuelve a cubierta es solo para quien se queda atrás en alta mar: si el barco se le aleja, o a 260 studs aunque esté parado. Avisa 3 segundos antes.

**En el lobby** se entra solo con Chispa y con las armas pagadas, regaladas o prestadas por una recompensa (R94 y R102). Mientras se arma el grupo: campo de tiro con muñecos y las 12 armas en sus pedestales, para tomar la que quieras y probarla hasta zarpar; el Circuito del Delfín, una carrera contra reloj para practicar la movilidad, y la tienda (sección 9).

**El lobby es una plaza al atardecer (R79) y presume de quienes ganan (R70, R71 y R80):** se aparece mirando al mar. Delante, un camino de losas y la hoguera; a la derecha, el Salón de la Fama; a la izquierda, la tienda; al fondo, el muelle con las tres tripulaciones y sus barcos, a cielo abierto (R117). Cada cartel lleva el marco del color de su aro. Entre la llegada y el muelle no va nada alto.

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

**El puesto, en llamas (R101): hecho, falta verlo con el juego publicado**

- Quien está en el top 10 lleva su número ardiendo sobre la cabeza, en el lobby y en los viajes. El 1 es de oro; el 2, de plata; el 3, de cobre, y del 4 al 10, de hierro. Los tres primeros arden más.
- **Cada quien elige qué enseña:** su puesto, su corona o nada. Se cambia en la ayuda (botón `?`), en *Show off*, o en su taquilla (sección 9), y se guarda para otro día. Si no se toca, sale el puesto y, a quien no está en el top 10, su corona.

**Nombres y compañeros (R104): hecho, falta probarlo con gente**

- **En el lobby,** cada persona lleva su nombre encima; tu tripulación, en su color. Solo salen los más cercanos, no se pisan entre sí y no se ven a través de las paredes.
- **En el viaje,** cada compañero tiene su color. Cerca y a la vista, sale su nombre sobre la cabeza. Lejos (a unos 80 studs) o fuera de la pantalla, su cara en un círculo, con los metros que hay hasta él y una punta que dice hacia dónde. Eso sí se ve a través de las paredes.
- También señala a quien está tan lejos que su personaje no se ve: el sitio lo manda el servidor.
- Las marcas se apartan de los botones, los paneles y la mira.

**Curaciones y bolsa (R14 y R16)**

| Objeto | Cura | Se tarda en tomar | Y en hacer efecto | Caben en un hueco |
|---|---|---|---|---|
| Mango | 25 | 1,5 s | 1 s | 3 |
| Coco fresco | 50 | 2,6 s | 2 s | 3 |
| Poción roja | 40 | 1,8 s | 1 s | 3 |
| Poción verde | 80, aunque te estén pegando | 1,8 s | 8 s | 3 |
| Poción dorada | Toda la vida | 3,5 s | 2 s | 2 |
| Barril | Nada: es combustible | | | 1 |

- **No se recogen solas (R107):** al acercarse sale el aviso *Pick up*, y se toma lo que se quiera. Así nadie se lleva sin querer la poción que otra persona necesitaba, ni se llena la bolsa de mangos. Vale para lo que sueltan los bichos, los cofres y las casas. Las monedas sí se cobran al pasar.
- **La parte de cada quien:** lo que sale de un cofre, o del botiquín de la pelea final, trae una para cada persona. Nadie puede llevarse dos hasta pasados 25 segundos.
- **Curarse lleva su tiempo (R92):** mientras se come o se bebe se anda más despacio y no se corre. Una barra enseña cuánto falta, y los demás te ven con la comida en la mano. Atacar lo corta, y entonces no se gasta. En la enfermería sigue siendo al momento.
- Los sueltan los bichos y se encuentran en las casas y los cofres de las islas. Lo que más cura, sale menos, y las pociones salen poco: de los bichos caen sobre todo mangos y cocos (R73). La enfermería no los vende, solo te cura en el momento (R38, pregunta 8).
- La bolsa tiene 6 huecos. Se zarpa con 2 mangos.
- `F` (mando `Y`, botón en táctil) usa el **primer** objeto de la bolsa: por eso importa el orden.
- `B` (mando, cruceta abajo; botón en táctil) abre la bolsa: ordenar, curarse o soltar.
- Se suelta todo lo que hay en la bolsa (R44). Queda en el suelo 2 minutos, o sin límite si es un barril, y lo recoge quien quiera. Las armas van siempre contigo.

El número de huecos, lo que cura cada cosa y lo que tarda son una propuesta (pregunta 9).

**Que apetezca ir a por el jefe (R110): hecho, falta tu visto bueno (pregunta 44)**

- **Cartel de «se busca».** Está en el muelle de cada isla: la cara de su jefe, de qué se le acusa y la recompensa. Al Capitán Tenazas lo buscan por *pescar sin licencia*; a Madame Bobina, por ir *armada y a la moda*. Cuando cae, le ponen encima un sello: *CAUGHT!*
- **Su cara, en la pantalla.** Al bajar a tierra, una marca con su retrato y los metros dice dónde está, también a través de las paredes. Si queda fuera de la pantalla, señala hacia qué lado. Se quita al llegar.
- **La Abuela Marea lo anuncia por radio** al pisar cada una de las seis primeras islas.
- **Al caer, dice sus últimas palabras,** y nombra al siguiente.
- **En el barco** hay dos tablones con los doce (sección 8).
- **El Cofre Gallina** no tiene que ver con el jefe, pero también da ganas de bajar: sale en algo más de la mitad de las islas (sección 7).

**Sin vidas (R96, R97 y R106): hecho, falta tu visto bueno sobre los detalles (pregunta 40)**

- Quien se queda sin vidas ve a sus compañeros, y puede cambiar de uno a otro. Solo vuelve de dos maneras:
  - **Alguien paga 52 Robux.** Puede ser esa persona o cualquiera de la tripulación, que la ve en una lista con su botón.
  - **La trae gratis quien creó el juego** (el admin), con ese mismo botón y a quien quiera. También le sirve para levantarse.
- **Vuelve con una sola vida: si cae otra vez, se paga otra vez.** Ni los puertos ni los jefes devuelven ninguna.
- Se vuelve donde se cayó, con 4 segundos en los que nada hace daño. Si fue en el agua o a bordo, o si la tripulación ya se fue de esa isla, se vuelve en el barco.
- **Si están fuera todos,** hay 30 segundos para que alguien vuelva. Si no vuelve nadie, el viaje acaba y regresan al lobby (propuesta). La cuenta espera a quien esté pagando, el jefe no se cura y los cañones callan. Con *Back to the lobby* no hace falta esperar.
- Durante la fiesta del comienzo no se gastan vidas: se está aprendiendo.
- **Al vencer a Su Piojeza** se levanta gratis quien estuviera fuera, y ya no se gastan vidas: el final lo ve y lo gana toda la tripulación (propuesta).
- A quien está fuera no se le cuenta para la vida de los bichos que salen después ni para el precio de las compras en grupo: seguir sin esa persona no es más difícil (propuesta). A un jefe que ya esté peleando no le cambia nada.
- Las vidas sustituyen a los flotadores de antes. Se ven junto a las monedas.
- A quien se le corta la conexión y vuelve se le respeta la cuenta: salir y entrar no da vidas.
- Los números están en `ReviveConfig`. Lo que tiene que ver con pagar, en la sección 9.

**Logros y coronas (R24): hecho**

| Logro | Premio |
|---|---|
| Pasar el juego | Corona |
| Vencer a todos los jefes en un mismo viaje | Corona de rubíes: dorada, con piedras rojas (propuesta, pregunta 32) |
| Estar entre las 10 personas con más victorias (R71) | Su puesto en llamas (R101) o la corona roja, lo que elija, en el lobby y en los viajes, mientras lo esté |

- Se entregan al abrir el último cofre y salen en el "FIN". Se lleva puesta la mejor que tengas, salvo que prefieras no enseñarla.
- La de rubíes pide haber ayudado a vencer a los doce jefes de las islas (hasta R110 eran ocho), además de los dos del final, en ese mismo viaje. Es de cada quien, así que en una tripulación puede haber de las dos (propuesta, pregunta 14). Cuenta haber peleado con el jefe, aunque estuvieras caído cuando lo vencieron.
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

**El impulso de las de filo (R113):** cada golpe da un paso hacia donde empujas la palanca. Es entero si avanzas hacia lo que miras, menor cuanto más de lado y ninguno si te alejas, y nunca frena a quien ya va más deprisa. Antes te lanzaba siempre hacia donde mirabas: al esquivar a un jefe sin dejar de pegarle, en cada golpe tiraba de ti hacia él.

**Nadar (R75): hecho**

- Se nada hacia donde se mira, por arriba y por debajo del agua. A flor de agua, mirar un poco hacia abajo no hunde: hay que querer bucear.
- Quieto bajo el agua se sube despacio. No hay que respirar: nadie se ahoga (propuesta, pregunta 33).
- El dash también vale bajo el agua, en cualquier dirección, y se puede disparar nadando. (Al disparar, el personaje entraba y salía del agua sin parar, salpicando: arreglado el 2026-12-28.)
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
- **Los ajustes, en la ayuda** (botón `?`): apagar el disparo automático, cambiar la velocidad de la cámara y, para quien tiene puesto o corona, qué enseña sobre la cabeza (R101). Los dos primeros valen hasta que se cierra el juego (propuesta, pregunta 34).
- El botón de curarse enseña cuántas curaciones te quedan, y el de atacar, las balas.
- Diálogos, tiendas, bolsa y barras se recolocan según la pantalla, sin tapar los botones ni la mira. La flecha del objetivo se aparta de todos ellos, y sale en su sitio también en teléfonos con muesca.
- Un bicho pegado a la cámara se vuelve transparente, para no jugar a ciegas.
- Probado en un iPhone 16, un iPhone 7, un Galaxy A06 (barato y de pantalla baja) y un iPad A16, los cuatro **simulados** en Studio, con varios dedos a la vez.

---

## 6. Armas

Cada arma tiene un ataque normal (clic) y un **poder** (clic derecho). Se empieza solo con Chispa, la pistola.

**Las balas no se acaban nunca (R90): hecho.** Solo hay que recargar cuando se vacía el cargador, para que cada arma conserve su ritmo. Ya no hay munición en tiendas, cofres, casas ni bichos.

Hay 11 que se consiguen de dos maneras (R49 y R53), y una más que solo se gana: la espada de fuego (R68). Aparte, quien creó el juego puede regalar cualquiera de las 12 (R69, sección 9).

- **Con monedas**, en la armería de una ciudad. Duran lo que dura el viaje, y en el siguiente se empieza otra vez con Chispa (R93). Cada ciudad vende las suyas y las de las anteriores.
- **Con Robux**, en la tienda del lobby: de 159 a 799, según el arma (R105). Se pagan una vez y se llevan desde el comienzo de todas las partidas.

| Puerto | Arma | Tipo | Para qué sirve | Poder | Monedas |
|---|---|---|---|---|---|
| Inicio | **Chispa** | Fuego (revólver) | Certera, premia el punto débil | **Abanico:** vacía el tambor de un tirón | De todos |
| 1.º | **Pistola mejorada** | Fuego | Más rápida que Chispa y con más balas | **Ráfaga:** vacía el cargador de un tirón | 600 |
| 1.º | **Rompeolas** | Fuego (trabuco) | Brutal de cerca | **Salto de pólvora:** apunta al suelo y sal volando | 700 |
| 1.º | **R15** | Fuego (rifle ligero) | Preciso y fácil de controlar | **Ráfaga certera:** seis balas en el mismo punto | 850 |
| 2.º | **Gaviota** | Fuego (metralleta) | Daño constante; hacia abajo te hace flotar | **Pato bomba:** un patito de hule que rebota y explota | 1300 |
| 2.º | **Rompemareas** | Cuerpo a cuerpo (ancla) | Lenta y demoledora, golpea alrededor | **Anclazo:** saltas y caes como un meteorito | 1400 |
| 2.º | **AK-47** | Fuego (fusil) | Pega más que el R15 y se controla peor | **Culatazo:** aparta de un golpe todo lo que tengas encima | 1500 |
| 2.º | **Rifle** | Fuego | Lento y de largo alcance; al punto débil, el doble | **Tiro perforante:** atraviesa a todos los que pille en fila | 1600 |
| 3.º | **Hacha** (nombre por decidir) | Cuerpo a cuerpo | Sobre todo para lucirla | **Trompo:** giras golpeando alrededor mientras avanzas | 2000 |
| 3.º | **Viento** | Cuerpo a cuerpo (sable) | Combo rápido que te empuja a la pelea | **Tajo relámpago:** atraviesas a todos; si derrotas a uno, se repite al instante | 2100 |
| 3.º | **Ballenera** | Fuego (arponera) | Arpones explosivos de largo alcance | **Gancho:** te lleva volando a donde apuntes | 2200 |
| 3.º | **Espada morada** (nombre por decidir) | Cuerpo a cuerpo | La más cara: su último golpe salta de bicho en bicho | **Luna violeta:** un tajo que sale volando y atraviesa a todos | 2400 |
| Isla 12 | **Espada de fuego** | Cuerpo a cuerpo | Todo lo que corta sigue ardiendo | **Fénix:** un ave de fuego que atraviesa a todos, da la vuelta y regresa a tu mano | No se vende: la suelta Forjamares |

**Equilibrio (R53, R61 y R98).** Cada puerto vende armas que pegan bastante más que las del anterior. Dentro del mismo puerto pegan parecido, y lo que cambia es para qué sirve cada una. Antes, de la peor a la mejor había el doble de daño; ahora, casi cuatro veces.

Daño por segundo, contando las recargas y sin usar el poder:

| Puerto | Al cuerpo (al punto débil) | Comparado con Chispa |
|---|---|---|
| Inicio | Chispa 93 (167) | |
| 1.º | Pistola mejorada 151 (271), R15 162 (260), Rompeolas 217 (303, solo de cerca) | × 1,6 a × 2,3 |
| 2.º | Rifle 228 (502), Gaviota 243 (389), Rompemareas 246 a todo lo que tenga alrededor, AK-47 250 (374) | × 2,5 a × 2,7 |
| 3.º | Hacha 287, Viento 302, Espada morada 340 más su descarga, Ballenera 352 de lleno y 227 alrededor | × 3,1 a × 3,8 |
| Isla 12 | Espada de fuego 365, contando la quemadura | × 3,9 |

- Son las cuentas de los números del código. Contra un muñeco, el robot de pruebas se queda a menos de un 14 % arriba o abajo (`node tools/robot.js armas`). La Espada morada se subió después de medirla.
- **La diferencia se lee antes de comprar:** la armería dice en cada ficha cuánto pega el arma comparada con Chispa ("2.7× Spark").
- **Los jefes aguantan más** desde la isla 6, y los bichos, desde la 7 (sección 7): así el arma nueva se nota, pero no lo tumba todo de un tiro. A quien siga con Chispa, los jefes se le harán largos.
- **Probado con un solo jefe,** como pidió quien dirige: contra El Inquilino, el robot tarda 56 segundos con el AK-47 y 137 con Chispa.
- Una torreta del barco hace unos 240, como un AK-47 que nunca falla. Antes superaba a cualquier arma de mano.

**Las armas, una a una (R99): hecho, falta tu visto bueno**

| Arma | Qué es ahora | Su gracia, cuando te quedas quieto |
|---|---|---|
| Chispa | Un revólver de contramaestre con su etiqueta de equipaje. El tambor es un farolillo de seis ranuras | Tres vueltas en el dedo |
| Pistola mejorada | Corredera de acero, puño vendado y un farol de aceite donde otras llevan la linterna | Va al aire y vuelve a la mano |
| Rompeolas | Un barrilito de ron con dos trompetas de niebla | Boca arriba, suelta el humo que le quedaba |
| R15 | Un faro tumbado, a franjas, con la linterna siempre encendida en la punta | Un par de golpecitos al cargador |
| Gaviota | Una gaviota de madera con el ceño fruncido. Dispara por el pico y lleva las balas en una lata de sardinas | Mira a un lado y a otro, y protesta |
| Rompemareas | El ancla de un barco hundido, con percebes, su alga y tres eslabones que aún cuelgan. Por las grietas del hierro todavía corre el mar | Dos encogidas de hombros para acomodarla |
| AK-47 | Rescatado de un naufragio: madera de deriva, percebes en la culata y un cargador remendado | Se sacude la sal |
| Rifle | El del vigía: culata tallada, un banderín y un catalejo de latón que se estira | Se lo lleva al ojo y repasa el horizonte |
| Hacha | La de siempre (R26) | Una vuelta en el aire, y a la mano |
| Viento | Un alfanje con la guarda en forma de ola, tres rachas grabadas que brillan y una cinta que siempre encuentra viento | Dos molinetes |
| Ballenera | Una ballena de astillero, con la panza de tablas y el arpón entre los dientes | Coge aire y resopla por el lomo |
| Espada morada | El pararrayos del faro viejo. Le cayeron tantas tormentas que el acero se volvió violeta y se partió en siete. El último rayo sigue dentro, sujetando los pedazos | Se suelta de la mano, flota y salta la chispa |
| Espada de fuego | La que forja Forjamares (R68), a medio enfriar: obsidiana por fuera y al rojo por dentro. La guarda es un fénix | Dos molinetes, echando llamas |

- **Nunca están muertas en la mano:** respiran, lo que cuelga se balancea, y el tambor, la corredera, el cerrojo o el cargador se mueven al disparar y al recargar. La gracia sale tras unos segundos de calma y se corta en cuanto haces algo.
- Son modelos de Blender (`blender/taller`), de 900 a 2700 triángulos; la espada de fuego, 4500. El hacha conserva el suyo. Borrar uno de `assets/Armas` devuelve el dibujo de antes.
- **Las cinco de filo cortan con su elemento (R114, propuesta):** rayos, viento, agua, hielo o llamas. El tajo deja su estela y se ve también en quien lo recibe. Es solo dibujo: el daño, el alcance y el ritmo son los de antes.
- Chispa no se vende, pero también se rehízo (propuesta): si no, el arma con la que empieza todo el mundo se quedaría con el aspecto de antes.

**La espada morada (R50): hecha**

- **Aspecto (R114, propuesta):** siete pedazos de acero violeta que sujeta un rayo. Al cortar se separan, y la espada llega hasta donde llega el tajo. La guarda es una luna de porcelana.
- **Elemento:** el rayo violeta. El cuarto golpe del combo suelta una descarga que salta a 3 bichos cercanos.
- **Animaciones propias:** cuatro golpes seguidos (dos tajos cruzados, un giro completo y uno de arriba abajo), con su estela, su sonido y una pose en reposo.
- **Ataque especial, Luna violeta:** un tajo en forma de media luna que sale volando 75 studs y atraviesa a todos los que encuentra. Se repite cada 5 segundos.
- **Cómo se ve desde R114 (propuesta):** se oscurece el cielo, cae un rayo en la espada y detrás de ti sale una luna violeta enorme. El tajo la parte por la mitad, y la rodaja que falta sale volando: abre una cicatriz en el suelo, de la que brotan rayos, y revienta.
- Los golpes y el rayo están hechos por código. La espada, en Blender desde R99, y la luna, desde R114.

**La espada de fuego (R68): hecha**

- **Cómo se consigue:** está en el cofre de Forjamares, el jefe de la isla 12, para toda la tripulación. No se vende, no se presta en el lobby y quien es dueño tampoco zarpa con ella: es el premio de esa pelea. Solo la tiene antes quien la recibe de regalo (R69).
- **Aspecto (R114, propuesta):** la que él forja delante de ti (y usa contra ti), a medio enfriar: placas de obsidiana sobre metal vivo, con lenguas de fuego por el lomo y un fénix por guarda.
- **Elemento:** el fuego. Cada golpe deja ardiendo a quien toca, y el cuarto del combo revienta en llamas alrededor.
- **Ataque especial, Fénix:** un pájaro de fuego que va y vuelve, y pega en los dos viajes. Se repite cada 7 segundos. Desde R114 (propuesta) se levanta detrás de ti con las alas abiertas, deja el suelo ardiendo por donde pasa y, al volver, se mete en la espada.
- **Para qué sirve en el final:** contra Su Piojeza corta de un tajo el hilo con el que te engancha, y sus marionetas, que son de madera, sufren más del doble.

**Mejoras y accesorios (por diseñar).** El código ya reserva 4 niveles por arma y 4 huecos (mira, cañón, cargador y empuñadura). Hay tres accesorios de ejemplo desactivados: mira catalejo, cañón de coral y cargador caracola. Falta decidir cuáles queremos, cuánto cuestan y dónde se consiguen.

**El hacha de la tienda del lobby (R26): boceto hecho**

- **Para qué está:** sobre todo para lucirla. No pega más que las demás armas de su puerto. Desde R53 también se vende por monedas, en el tercero.
- **Aspecto:** hacha nórdica de una mano, sobria y elegante, con pocos colores y buen acabado.
- **Diseño propio:** el hacha de Kratos (God of War) sirve de referencia de estilo, pero no se copian su forma, sus runas ni su nombre. El boceto lleva olas grabadas, un brillo azul de agua y empuñadura de cuero con cordel marinero.
- **En la mano:** respira y, de vez en cuando, da una vuelta en el aire (hecho, R99). Tiene una skin de pago, el Tiburón Martillo (sección 9).
- **Poder:** giras como un trompo 1,3 segundos, golpeando alrededor, y puedes avanzar mientras giras. Se repite cada 5 segundos.
- **Al hacerla, el rendimiento en móvil va primero (R27).** El boceto tiene unos 4200 triángulos. Para la versión final: un solo mesh y un material; de 2000 a 3000 triángulos; texturas de 512×512 como mucho; grabados pintados en la textura; brillo con máscara emisiva, sin luces; al girar, una estela y pocas partículas.
- **Cómo se hace:** el boceto se generó en Studio y está en `assets/Armas/hacha.rbxmx`. La versión final, mejor en Blender: basta con sustituir ese archivo.

---

## 7. Monstruos y jefe

**Los bichos de siempre son los Cachivaches (R83)**, *the Flotsam* en el juego: trastos del puerto que se portan como animales. Qué son, sus nombres y sus fotos están en la [guía de estilo](estilo.md#los-cachivaches). Cambió lo que son y cómo se ven; vida, daño, ataques y tamaño son los de antes.

Todos avisan antes de golpear, para que se puedan esquivar: la cara se les abre y brilla más. Cada nivel sube vida, daño y velocidad, y además algunos cambian de comportamiento.

**Un poco más difícil (R47).** Todos los bichos tienen entre un 10 y un 14 % más de vida, pegan un 12 o 13 % más fuerte y son un 3 o 4 % más rápidos que antes. Se nota sobre todo en los niveles 2 y 3. Avisan con el mismo tiempo de siempre: es más duro, no más injusto.

| Bicho (antes) | Qué hace | Nivel 1 → 2 → 3 |
|---|---|---|
| **Nasa** (cangrejo) | Persigue y pellizca | Una → dos, una encima de otra (se parte en más pequeñas) → con un tonel (explota al morir) |
| **Bocina de barco** (planta) | Torreta fija que escupe | Una boca → tres (tres disparos) → tres al rojo (disparos que queman) |
| **Impermeable vacío** (mono) | Lanza boyas de cristal por encima de obstáculos | Amarillo → verde azulado (más fuerte) → negro (tira quinqués, que dejan quemadura) |
| **Bote con ojos** (tiburón) | Ronda el barco y salta a cubierta a morder. Luego vuelve al agua | Bote → con un ancla en la frente (más fuerte) → con chapa (coraza hasta media vida) |
| **Bota vieja** (piraña) | Salta a cubierta en grupo | Bota → más grande (más fuerte) → con un petardo (explota) |
| **Paraguas** (medusa) | Flota en tu camino. Si el barco lo roza, trepa a cubierta y va despacio a por alguien hasta explotar | De lona → de tormenta → de brasas (más grandes y dolorosos) |
| **Lámpara de araña** (araña) | Se agacha, salta adonde ibas a estar y descansa un momento | Desde el nivel 4 |
| **Cofre Gallina** (nuevo, *Chicken Chest*) | No ataca: huye al verte y suelta monedas con cada golpe. Hay que reventarlo antes de que se entierre, a los 30 segundos | En todos los niveles: solo cambian sus monedas |

**Nivel 4 (islas 4 a 6).** Los bichos de siempre salen con las mañas del nivel 3, pero algo más duros: un 17 % más de vida y un 6 % más de daño. Van de **ahogados**, en gris azulado y verdín.

**Niveles 5 y 6 (islas 7 a 12).** Los mismos bichos, con más vida y más daño cada vez: en el 6 aguantan un 64 % más que en el 4 (antes de R98, un 39 %) y pegan un 19 % más. En las islas 7 a 9 son de **chatarra**, óxido y latón; en las 10 a 12, de **medianoche**, azul marino y oro (propuesta). Lo nuevo de este tramo son los jefes.

**El Cofre Gallina (R110, propuesta).** Un cofre que se tragó una miga de luz y muchas monedas, y que tiene miedo de todo.

- Sale en algo más de la mitad de las islas, cerca de otros bichos, y nunca pasan más de dos seguidas sin él.
- Corre dos segundos y medio y se para uno a coger aire: es el momento de darle. Acertando siempre cae en unos 5 segundos.
- En total da 48 monedas en la primera isla y 86 desde la tercera, para toda la tripulación. Quien no lo alcanza se queda con lo que haya soltado por el camino.
- Sus números están en `Runaway`, en `MonsterConfig`.

**Rey Cangrejo.** El jefe del primer prototipo salió de la ruta. Sigue programado por si lo quieres en otra parte (pregunta 10).

**Nadie ataca el barco (R15).** Botes, botas y paraguas suben a cubierta a por la tripulación. Para que se pueda jugar en solitario, prefieren a quien no lleva el timón y nunca hay más de 2 botes a bordo (uno, si va una sola persona).

**Pocos bichos al navegar (R36): hecho, con los números propuestos**

- Con más jugadores salen algunos más, pero pocos.
- 2 encuentros por tramo (antes, 3 o 4). En solitario, 1 a 3 bichos por encuentro; +1 bicho por cada 2 tripulantes extra (antes, +0,6 por cada uno).
- Como salen menos, cada bicho de mar suelta más monedas que uno de tierra (sección 9).
- Con tan pocos bichos, torretas y trampas se usan menos. Falta ver jugando si siguen valiendo lo que cuestan.

**Jefes de las islas (R20, R21, R62 y R110)**

- Los elige y les pone nombre quien dirige el juego. No inventar ninguno si no lo pide.
- Cada uno tiene un ataque especial y una forma de pelear distinta a todos los demás.
- Avisan antes de golpear, como los demás bichos.
- De momento, todos son opcionales (R59). El Tragamares y Su Piojeza, no. A quien se pasa de largo se queda dormido junto a su cofre: se puede dar la vuelta.
- Todos menos La Viuda Coronada se inventaron al programar, porque lo pidió quien dirige (R62 y R110): son propuestas, y se pueden cambiar de nombre, de aspecto o de idea.

| Jefe | Dónde | Obligatorio | Ataque especial | Dificultad |
|---|---|---|---|---|
| 1.º, el Capitán Tenazas | Cangrejal, en su pesquero | No | Te pesca con la caña, te pesa y te devuelve por pequeño | Muy baja: con él se aprende. Unos 2400 de vida en solitario |
| 2.º, el Profe Globo | Selva Rebote, en la cima | No | Bota encima de ti y declara que el suelo es lava | Baja. Unos 2300 |
| 3.º, Don Espumoso | Volcancito, en el cráter | No | Quita el tapón de la bañera y el desagüe lo arrastra todo | Baja. Unos 2500 |
| 4.º, Madame Bobina | Isla 4, en su bastidor | No | Cose la arena contigo dentro y tensa todos los hilos de un tirón | Media. Unos 3100 |
| 5.º, Dama Campanela | Isla 5, en medio del cañón | No | Cuelga de una cadena: se columpia, canta y se deja caer | Media. Unos 3400 |
| 6.º, La Viuda Coronada | Isla 6, en su guarida | No | Láser del casco y telarañas | Moderada. Unos 5300 de vida en solitario |
| 7.º, El Inquilino | Isla 7, en la Cala de los Restos | No | Cambia de casa y, con ella, de forma de pelear | Moderada. Unos 8600 de vida en solitario |
| 8.º, Maestro Chasquido | Isla 8, en El Tablado | No | Pelea al ritmo de su orquesta: avisa tres veces y golpea a la cuarta | Algo más que el anterior. Unos 9000 |
| 9.º, La Manta Eléctrica | Isla 9, entre los mástiles | No | Vuela y te persigue con rayos, que se le pueden devolver | Algo más que el anterior. Unos 9800 |
| 10.º, El Gran Pulpini | Isla 10, en La Carpa | No | Trucos de magia: cambia de sitio contigo y se esconde en una chistera | Alta. Unos 11 500 |
| 11.º, El Farolero | Isla 11, en La Sima | No | Luz roja, luz verde, a oscuras | Alta. Unos 12 700 |
| 12.º, Forjamares | Isla 12, en La Fragua | No | Forja una espada de fuego y la usa contra ti | La más alta de las islas. Unos 13 600 |
| Final, 1.ª parte: el Tragamares | En el mar, en La Dentadura | Sí | Todo a lo grande: salta por encima del barco, lo muerde, lo embiste y se traga el mar | Muy alta. Unos 40 400, y los cañones hacen casi la mitad del trabajo |
| Final, 2.ª parte: Su Piojeza | El Faro Viejo | Sí | Superrápida. Teje hilos, tira de ti con ellos y maneja marionetas de los otros jefes | Muy alta. Unos 10 500, pero cuesta apuntarle |

Esa vida ya cuenta el 17 % de más (R78) y lo que subió con las armas (R98): La Viuda Coronada, una cuarta parte; los de las islas 7 a 9, la mitad, y del Gran Pulpini en adelante, de un 64 a un 70 %. Se cambia para todos a la vez con `BossHealth` y, por nivel, con `Boss`, en `Tiers`, los dos en `MonsterConfig`.

**El borde ya no es un refugio (R109): hecho, falta tu visto bueno sobre los tiempos (pregunta 45)**

Antes, quien se quedaba en el borde disparaba sin que le llegara nada. Ahora vale para los doce jefes de las islas y para Su Piojeza. En la batalla contra el Tragamares no hace falta: se pelea en el barco.

- **Se ve hasta dónde se pelea:** mientras dura, una raya de luz en el suelo marca el corro. Subirse a algo alto para que no te alcancen también es estar fuera.
- **Desde fuera no se le hace daño.** Las balas le rebotan y sale un aviso: *"Nothing hurts it from out here. Step into the ring!"*
- **Quien se queda mirando acaba dentro.** A los 7 segundos bajan unos hilos dorados, como los del Tragamares, lo levantan en vilo y lo sueltan en medio: *"No spectators!"* Los últimos 4 segundos salen en una cuenta atrás, y disparando desde fuera corre más deprisa.
- **Cada vez, menos paciencia:** hasta 3,5 segundos, y desde la segunda lo esperan dentro una o dos nasas pequeñas. No dan monedas.
- **No castiga a quien no hace trampa.** El vuelo no quita vida, y al caer hay medio segundo en el que nada hace daño. A quien solo pasa por ahí no le pasa nada, y quien se aleja de verdad (a curarse o al barco) se va de la pelea sin más.
- Los números están en `Ring`, en `MonsterConfig`, y cada jefe puede llevar los suyos.

**Jefes de las islas 1 a 5 (R110), hechos: falta tu visto bueno (pregunta 44)**

Hay uno en cada isla para que todas tengan su gran momento, y no solo la tercera y la sexta. Las peleas son cortas, de dos tramos. Avisan con más tiempo que los demás, pegan menos y descansan más, y cada uno **enseña una cosa** que piden los siguientes. Todos hablan, tienen su chiste y un momento con el punto débil a la vista.

**1.º El Capitán Tenazas** (*Cap'n Crabtree*), un cangrejo que pesca personas. *"TOO SMALL! Back you go!"*

- **La idea:** lanza la caña a un círculo. A quien pilla lo arrastra, lo pesa en una báscula y lo tira al aire por pequeño. Se suelta con el dash. Si no pica nadie, saca una bota y se la queda mirando: es el momento de darle.
- **Nasas** que caen del cielo (de alguna sale un secuaz pequeño) y **carrera de lado:** tropieza y se queda panza arriba. A media vida, además, golpea el suelo: aros que se saltan.
- **Enseña** a salir del círculo y a esperar el punto débil.

**2.º El Profe Globo** (*Coach Puffer*), un pez globo que da clase de gimnasia. *"Nobody skips gym class!"*

- **La idea:** se hincha, y así los tiros le hacen la mitad. Bota encima de ti tres o cuatro veces, se le escapa el aire, sale volando sin control y se queda sentado, sin aliento.
- **Balón prisionero:** balones que van botando en línea recta. A media vida, **el suelo es lava** (hay que subirse a un cajón o a una cama elástica) y **flexiones:** cada una, un aro.
- **Enseña** a saltar a tiempo.

**3.º Don Espumoso** (*Sir Sudsworth*), un elefante marino que no piensa salir del baño. *"OCCUPIED! Can't you READ?!"*

- **La idea:** cuando aspira por la trompa se le puede cortar el ataque a tiros. Con bastante daño se atraganta y queda panza arriba; si no, lo suelta todo en una ola que cruza el cráter.
- **Ducha:** un chorro recto que te manda por los aires, el de R20. **Buceo:** se mete en una de sus cuatro bañeras, revientan géiseres a tus pies y cae en plancha. A media vida, **quita el tapón** y el desagüe arrastra a todo el mundo hacia él.
- **Enseña** a apartarse de los chorros y a cortar un ataque.

**4.º Madame Bobina** (*Madame Bobbin*), una pez espada modista: la nariz es su aguja. *"Stand still, darling. This won't hurt... MUCH!"*

- **La idea:** cruza la arena a embestidas y deja un hilo flojo en cada una. De un tirón los tensa todos, y hay que saltarlos. En la última se le clava la nariz en el aro: es el rato de dispararle a la bobina de la espalda.
- **Botones** que ruedan y **tijeras** que andan solas. A media vida, **sacude la sábana:** tres olas que se saltan.
- Es la que le vende a Su Piojeza el hilo dorado: lo que borda es un encargo a medias, *para alguien muy pequeño*.
- **Enseña** a saltar hilos y a dejar que falle.

**5.º Dama Campanela** (*Dame Jellybell*), una medusa cantante de ópera que se hace pasar por lámpara. *"Jellyfish? WHAT jellyfish? I'm a LAMP!"*

- **La idea:** todo lo hace colgada de una cadena. La suben, busca a alguien desde arriba y se deja caer: se queda tumbada, con la bombilla al aire.
- **Aria** (canta en abanico y empuja), **columpio** (cruza la arena, siempre por el centro) y **escala** (do, re, mi...: ocho lágrimas de cristal te persiguen, y el do final se salta). A media vida, **carrusel:** da vueltas con tres tiras de luces.
- **Enseña** a no quedarse quieto y a saltar a compás.

**6.º jefe: La Viuda Coronada (R54, R55 y R58), hecha: falta que la pruebes**

- **Dónde:** isla 6, al final del tramo de las arañas (sección 3). Duerme en medio de su guarida y despierta cuando entra alguien. Si se queda sola 6 segundos, se cura y vuelve a dormirse.
- **Opcional (R59):** vencerla no hace falta para seguir. Quien la vence se lleva un cofre muy bueno (sección 3).
- **Aspecto:** viuda negra de estilo acuático. El casco es una escafandra de bronce con corales, aletas y una corona de cinco puntas. De frente, para la mitad del daño.
- **Punto débil:** la barriga, con su reloj de arena rojo. Solo se le puede dar cuando la enseña (propuesta, pregunta 24).
- **Movimiento:** superágil y rápida: corre más que nadie. Cada tanda son un salto, un láser y una telaraña, en orden distinto cada vez. Después se sienta 3,4 segundos, quieta y con la barriga a la vista: es el rato de apuntar.
- **Ataque 1, láser del casco:** el casco se ilumina en rojo, una franja marca la línea y dispara. Son dos seguidos.
- **Ataque 2, telaraña:** lanza dos y un círculo marca dónde cae cada una. A quien atrapa lo atacan 2 arañas pequeñas (desde R83, candelabros con patas).
- **Cómo te sueltas de la tela:** con un dash, o un compañero la rompe a golpes. Si no pasa ninguna de las dos, se rompe sola a los 3 segundos. Mientras tanto se puede disparar.
- **Salto (propuesta):** se agacha, un círculo marca dónde va a caer y salta ahí.
- **Con menos de media vida,** un láser y una telaraña más por tanda.
- **Dificultad: moderada.** Se midió con el robot de pruebas (`node tools/robot.js viuda`), que pelea solo, con la Chispa, sin chaleco y sin curarse (la vida de quien juega es 100). La pelea dura algo más de un minuto: unos 75 segundos a solas. Un robot de habilidad media pierde unos 130 de vida; uno bueno, unos 35; uno torpe, unos 160, así que le hacen falta las pociones de los cofres de las islas 4 y 5, que desde R73 curan 120 en vez de 360. Eso fue antes de R98: hoy tiene una cuarta parte más de vida, pero se llega a ella con un arma del primer puerto, que pega bastante más que Chispa. Falta probarla con gente. Para ajustarla: `MonsterConfig.Widow`.
- **Vida:** unos 5300 en solitario. Sube un 35 % por cada tripulante extra, como la de todos los bichos (R58).

**Jefes de las islas 7 a 12 (R62 y R63), hechos: falta que los pruebes**

Todos pelean en tres tramos, cada vez con más ataques, y todos tienen un momento en el que se quedan quietos y les duele más: es el rato de apuntar, pensando en el móvil. Cada uno habla, tiene su música y su propia luz.

**Secuaces (R77): hechos.** Desde la isla 7, cada jefe llama a bichos de su isla para que lo ayuden:

| Personas en la pelea | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Secuaces a la vez | 2 | 3 | 4 | 5 | 6 | 7 |

- Con más gente salen más, pero no más fuertes: aguantan de 115 a 140 y quitan 9 o 10 (propuesta).
- **Quiénes son:** nasas con El Inquilino y Maestro Chasquido, lámparas de araña con La Manta Eléctrica y El Farolero, impermeables con El Gran Pulpini, y nasas e impermeables con Forjamares. Son pequeños, para que no tapen al jefe.
- **Cuándo salen:** a los 7 u 8 segundos de empezar cada tramo, y otra tanda entre 24 y 32 segundos después de que falte alguno, según el jefe. Antes, el suelo se agrieta donde van a salir y el jefe los llama. Nunca, mientras enseña el punto débil: ese rato es para apuntarle.
- **No estorban a las ideas de cada jefe:** se apartan cuando El Gran Pulpini baraja las chisteras y se quedan quietos con la luz roja de El Farolero. Entre todos pegan de uno en uno.
- No dan monedas, pero sí, como cualquier bicho, alguna curación.
- Su Piojeza ya tenía los suyos, las marionetas: también salen más cuanta más gente haya. El Tragamares, además de sus piojitos, tiene ahora secuaces de verdad (R91):

| Personas a bordo | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Secuaces del Tragamares a la vez | 2 | 3 | 4 | 5 | 6 | 7 |

- **Son los Cachivaches que llevaba en la panza:** desde el segundo tramo los tose sobre la cubierta, botas y nasas pequeñas, en cuanto falta alguno y como mucho cada 26 segundos. Un círculo marca dónde va a caer cada uno, y mientras tose tiene la boca abierta: es un buen momento para darle.
- Prefieren a quien va a pie antes que a quien lleva el timón, y pegan por turnos: nunca todos a la vez.

**7.º El Inquilino**, un cangrejo ermitaño. *"¡Ocupado!"*

- **La idea:** en la cala hay tres casas, y cambia de una a otra. Cuando le rompes la que lleva sale corriendo desnudo a por la siguiente, y ahí es cuando más le duele.
- **Tonel:** rueda, rebota en los bordes y acaba mareado. **Cañón:** dispara, escupe metralla y sale volando con el retroceso. **Campana:** aros que se saltan, y que vuelven con el eco.
- Al final solo le queda un patito de hule.

**8.º Maestro Chasquido**, un camarón pistola que dirige una orquesta. *"Silencio, por favor. ¿Quién ha tosido?"*

- **La idea:** el suelo son 25 losas y todo va al compás: *tac, tac, tac...* y a la cuarta golpea. La música la toca la propia pelea, y se acelera.
- **Ajedrez** (saltan las blancas y luego las negras), **barrido** (fila a fila), **memoria** (enseña qué losas son seguras y hay que pisarlas en ese orden), **chasquido** (un disparo con la pinza) y **solo** (salta sobre ti).
- Al terminar cada pieza saluda al público: es el momento de darle. En el último tramo le llueven tomates.

**9.º La Manta Eléctrica**, una mantarraya enchufada a una tormenta. *"Mmm... ¿quién me ha destapado?"*

- **La idea:** que se dé calambre ella sola. Su rayo te persigue: si lo llevas junto a un mástil, le vuelve a ella y cae al suelo.
- **Picado** (cruza la meseta rozando el suelo), **granizo**, **cables** (se encienden de mástil a mástil), **comba** (una cuerda eléctrica que gira: hay que saltarla) y **arropar** (se deja caer entera sobre ti).

**10.º El Gran Pulpini**, un pulpo mago. *"¡Damas, caballeros... y carnada!"*

- **La idea:** el truco de los vasos. Se mete en una chistera, las baraja y hay que pegarle a la buena: si aciertas cae mareado; si no, revienta.
- **Baraja** (abanicos de cartas), **espiral**, **cambiazo** (te cambia el sitio por el suyo, rodeado de bombas), **la sierra** (parte el escenario en dos) y **dobles** (copias que desaparecen de un golpe).

**11.º El Farolero**, un pez abisal con un farol. *"¿Jugamos a las estatuas?"*

- **La idea:** se hace pasar por un cofre. Al despertar lo apaga todo menos su farol: con la luz verde, muévete; con la roja, quien se mueva se lleva un latigazo. Mientras está roja tiene la boca abierta, y se le puede disparar.
- **Aspirar** (te chupa hacia la boca: hay cuatro rocas para esconderse), **emboscada** (se entierra y sale debajo de ti) y **farolillos**. Más adelante va de farol: la luz naranja no cuenta.

**12.º Forjamares**, un tiburón martillo herrero. *"Clientes. Qué bien. Me faltaba leña."*

- **La idea:** a media pelea se pone a forjar una espada de fuego. Si le haces bastante daño mientras martillea, se le cae; si no, la estrena contigo.
- **Martillo:** golpes con aro, martillo que va y vuelve, y **al rojo** (medio suelo se vuelve brasa). **Espada:** olas de fuego bajas (se saltan) y altas (se esquivan), embestidas que dejan rastro y un remolino.
- Al acabar cada tanda se le clava el arma en el suelo. Su espada es la que te llevas.

**La batalla final, 1.ª parte: el Tragamares (R64), hecha: falta que la pruebes**

- **Mover el barco es pelear.** En el puerto 4 le montan seis cañones, tres por banda, que disparan solos cuando el monstruo queda de costado. La caldera no se apaga: se puede ir a toda máquina toda la pelea. Con las armas también se le hace daño: más o menos, la mitad de cada cosa.
- **Tramo 1:** *salto* (una sombra enorme marca dónde va a caer: hay que virar), *escupitajo* (anclas, barriles y media casa caen por donde va el barco), *mordisco* (se echa sobre media cubierta y se queda ahí un rato: es cuando se le puede dar con espadas) y *coletazo*.
- **Tramo 2:** se añaden *muros de agua* con un solo hueco por el que pasar, y *la embestida*: si la esquivas junto a un colmillo de roca, se estrella y ve las estrellas. Suelta piojitos con corona que se suben a los cañones y los atascan hasta que alguien los echa: son 3 o 4, y uno más por cada persona de más (R77). Y tose a sus secuaces sobre la cubierta (R91). Antes de cada ataque se ve cómo los hilos dorados tiran de él (R88).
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
- **Si caes:** espera 14 segundos antes de curarse, igual que el Tragamares, y 45 mientras alguien pueda volver (R97). Da tiempo a reaparecer y seguir.

**Cuánto cuestan los seis primeros.** Medido el 2026-12-29 con el robot de pruebas, de habilidad media y con lo peor que se puede llevar: solo la Chispa, sin chaleco, sin curarse y sin corazones (100 de vida).

| Jefe | Dura | Vida que pierde el robot | Veces que cae |
|---|---|---|---|
| El Capitán Tenazas | 34 s | 32 | 0 |
| El Profe Globo | 44 s | 33 | 0 |
| Don Espumoso | 50 s | 22 | 0 |
| Madame Bobina | 64 s | 29 | 0 |
| Dama Campanela | 63 s | 58 | 0 |
| La Viuda Coronada | 94 s | 125 | 0 |

- Son medias de entre dos y seis peleas, y las ganó todas. Van a más, y ninguno se acerca a lo que piden los de la isla 7 en adelante (la tabla de abajo).
- Un robot torpe también gana a los cinco nuevos. Contra los tres primeros pierde 7, 53 y 34 de vida y no cae nunca; contra Madame Bobina y Dama Campanela, unos 100, y alguna vez cae. A una persona que empieza le harán falta una o dos curaciones.
- A las islas 4 a 6 se llega con un arma del primer puerto, que pega bastante más: ahí las peleas serán más cortas.
- La vida de los cinco nuevos sube un 55 % por cada tripulante extra, como la de los de la isla 7 en adelante. No tienen secuaces, salvo las nasas pequeñas que saca el Capitán Tenazas.

**Cuánto cuesta cada uno de los demás.** Medido con el robot de pruebas, de habilidad media, con el AK-47, sin chaleco, sin curarse y sin corazones (100 de vida). Es una referencia para comparar unos con otros: falta probarlos con gente.

| Jefe | Dura | Vida que pierde el robot | Veces que cae |
|---|---|---|---|
| El Inquilino | 57 s | 199 | 1,7 |
| Maestro Chasquido | 84 s | 227 | 1,7 |
| La Manta Eléctrica | 64 s | 216 | 1,7 |
| El Gran Pulpini | 122 s | 264 | 2 |
| El Farolero | 91 s | 180 | 1 |
| Forjamares | 102 s | 375 | 3,3 |
| El Tragamares | 208 s | 507 | 4,5 |
| Su Piojeza | 184 s | 425 | 3,3 |

- **Es de antes de R98.** Desde entonces, la vida de estos jefes subió entre un 50 y un 70 %, y el daño del AK-47, un 76 %: deberían durar lo mismo o algo menos. Solo se volvió a medir El Inquilino, que ahora dura 56 segundos.
- Son medias de tres peleas del 2026-12-28, ya con los secuaces y el 17 % más de vida (R77 y R78). La del Tragamares es de dos peleas del mismo día, con sus secuaces nuevos (R91): sin ellos eran 186 segundos, 330 de vida y 2,7 caídas.
- El robot no gasta vidas: cada golpe que lo tumbaría cuenta como una caída, y sigue en pie. Una persona a solas tiene 2 para todo el viaje (R106): le hacen falta el chaleco, los corazones y curarse, o pagar por volver. Si pagara siempre, las 19 caídas de esta tabla serían 18 pagos, unos 940 Robux. Una persona que se cura debería caer bastante menos.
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
- Al llevar el timón, la chimenea y los tablones se vuelven transparentes para no tapar la vista.
- **Nadie se queda atrapado debajo (R108):** si alguien acaba dentro del casco o debajo, nadando o porque el barco se le echó encima, el propio juego lo saca por arriba, a la cubierta: que te atropelle es ahora la forma más rápida de subir a bordo. En la prueba, antes se quedaba atrapado las tres veces de cada tres; ahora, ninguna de nueve.
- **Los tablones de popa (R110, propuesta):** a los lados de la caldera, *Today's Catch* y *Bigger Fish* llevan las caras de los doce jefes de las islas. Empiezan en sombra, con tres interrogantes. Al vencer a uno aparece a color, con su nombre y un sello, y un aviso dice cuántos van. A Su Piojeza no se la nombra, para no destripar el final.
- No hay que colocar nada a mano: las mejoras del astillero siguen apareciendo solas.
- Más adelante se podrán comprar y equipar diseños de barco distintos (sección 12).

| Mejora | Qué hace | Precio por nivel |
|---|---|---|
| **Torreta automática** (hasta 4) | Dispara sola, primero a lo que quiere saltar a bordo. Cada una hace unos 240 de daño por segundo, como un AK-47 que nunca falla | 800 / 1000 / 1250 / 1500 |
| **Púas de la borda** (trampa) | Todo lo que trepe o salte a cubierta se pincha al pasar (60 de daño) | 200 |
| **Minas de popa** (trampa) | Revientan a los botes en el agua, antes de que salten (145 de daño, una cada 5 segundos) | 240 |
| Motor turbo | +18 % de velocidad | 260 / 400 |
| Tanque grande | +50 de combustible máximo | 150 / 240 |

**Fluido para toda la tripulación (R74): hecho**

- Antes, los demás veían el barco dar tirones cuando otra persona llevaba el timón: cada teléfono adivinaba por su cuenta hacia dónde iba a girar, y fallaba. Ahora el servidor manda el rumbo un instante antes de aplicarlo y todos giran a la vez.
- Con alguien más a bordo, el barco obedece al timón 0,2 segundos después. A solas responde al momento, como siempre.
- El resto de la tripulación se ve de pie sobre la cubierta, moviéndose con el barco, sin saltos.
- Medido en Studio con una red de móvil simulada, primero con un piloto de mentira y luego con dos personas: los tirones de rumbo pasaron de unos 13 grados a menos de medio. En la batalla contra el Tragamares solo quedan los empujones de sus golpes. Falta sentirlo en teléfonos de verdad.

**Para la batalla final (R64), gratis en el puerto 4:** seis cañones que disparan solos hacia el costado y una caldera que no se apaga. Desde R98 los cañones pegan un 70 % más, lo mismo que subió la vida del Tragamares. Está calculado, no medido.

Las mejoras las paga la tripulación entre todos: cada quien aporta lo que quiera.
Estos precios son para una persona. Cada tripulante que zarpa los sube un 60 % (con seis cuestan cuatro veces más), porque todos cobran el botín entero.

---

## 9. Ciudad y economía

| Tienda (las mismas en los cuatro puertos) | Vende |
|---|---|
| Armería El Cañón Feliz (Doña Pólvora) | Las armas de su puerto y las de los anteriores (sección 6) |
| Enfermería Manguito (Doc Manguito) | Solo curarse ahí mismo, hasta la vida completa (15) (R38) |
| Chalecos Caparazón (Tortugo) | Corcho 40 (60), coral 80 (140), escamas 140 (280) |
| Astillero La Tuerca (Capitana Tuerca) | Mejoras del barco |
| Gasolinera Glu-Glu (Pepe Pipeta) | Combustible: +25 (18) o lleno (55) |

**La moneda vale más (R48): hecho**

- Se gana mucho menos que antes y casi todo cuesta también menos, así que cada moneda se nota: una nasa da 4 y curarse cuesta 15.
- Se empieza con 0 monedas.
- Los cofres ya no regalan armas: dan monedas y pociones. Las armas son lo que se compra.

**Pensada para 12 islas (R52).** Cuentas hechas con los números del código para una persona que lo registra todo. No están contrastadas con partidas reales.

| Tramo | Se gana, más o menos | Para qué da en su puerto |
|---|---|---|
| Islas 1 a 3 | 1360: bichos de tierra 420, cofres 260, mar 200, jefes 190, casas 180, Cofre Gallina 110 | Un arma (600 a 850), curarse, gasolina y un chaleco |
| Islas 4 a 6 | 1920: bichos de tierra 510, cofres 460, mar 380, jefes 250, casas 180, Cofre Gallina 140 | Con lo que sobró del primero, un arma (1300 a 1600), curarse, gasolina y un chaleco |
| Islas 7 a 9 | 2640: cofres 1020, bichos de tierra 550, mar 460, jefes 290, casas 180, Cofre Gallina 140 | Con lo que sobró, un arma, incluida la espada (2000 a 2400) |
| Islas 10 a 12 | 3550: cofres 1540, bichos de tierra 630, mar 580, jefes 470, casas 180, Cofre Gallina 150 | Lo que falte antes del final: otra arma, chaleco, torretas y curarse |

- Lo del Cofre Gallina es la media, si se le alcanza siempre: unas veces sale en las tres islas y otras en una.
- Hasta el puerto 4 se ganan unas 9500 monedas, y las 11 armas cuestan 16 650: hay que elegir. Quien va en grupo puede repartirse las compras.
- Cada arma cuesta de 100 a 200 más que antes (propuesta): ya no se gasta nada en munición (R90), y ahora hay casas con monedas en todas las islas (R87).
- Las torretas son la compra del grupo: cada una cuesta como un arma y se paga entre todos.
- Desde la isla 7, casi la mitad de lo que se gana sale de los cofres de los jefes: son la recompensa por enfrentarse a ellos (R63).
- El último cofre da 1000 monedas, pero ahí termina el juego: son solo la fiesta.

**Las armas se ganan explorando y peleando (R61).** La regla: la más barata de cada puerto cuesta más de lo que junta, sin haber gastado nada antes, quien hace una isla de cada tres sin su jefe o quien no pelea en tierra. Se sigue cumpliendo con los jefes de R110 sin tocar los precios: dan más monedas, pero ahora guardan también los cofres de las islas 1, 2, 4 y 5. Así llega una persona a cada puerto:

| Cómo juega (sin gastar nada antes) | Al 1.er puerto (armas de 600 a 850) | Al 2.º (de 1300 a 1600) | Al 3.º (de 2000 a 2400) |
|---|---|---|---|
| Lo hace todo, con los jefes | 1380: la que quiera | 3300: la que quiera | 5930: la que quiera |
| Lo hace todo menos los jefes y sus cofres | 930: la que quiera | 2130: la que quiera | 3460: la que quiera |
| Hace una isla de cada tres, con su jefe | 720: dos de las tres | 1700: la que quiera | 2950: la que quiera |
| Hace una isla de cada tres, sin jefe | 510: ninguna | 1180: ninguna | 1940: ninguna |
| No pelea en tierra: solo casas y el Cofre Gallina | 510: ninguna | 1180: ninguna | 1970: ninguna |
| Se salta todas las islas | 200: ninguna | 570: ninguna | 1030: ninguna |

- Quien lo hace todo, con los jefes, se lleva un arma de cada puerto y le sobra algo.
- En el puerto 4 no hay armas nuevas: vende todas las de antes.
- Ir en grupo no da más monedas por cabeza. En el mar salen más bichos, pero entre todos pagan lo mismo que si fueras a solas.

**Quien es dueño del juego (R51): hecho**

- Tiene todas las armas en cada viaje y todas las tiendas gratis, incluidas las mejoras del barco. Zarpa con el mejor chaleco, 3 pociones rojas, 3 verdes y 2 doradas.
- En el lobby empieza solo con la pistola, como todo el mundo (R94): las demás se toman en la zona de tiro. Al zarpar las lleva todas.
- Se levanta, y levanta a cualquiera de su tripulación, sin pagar (R97).
- El juego lo reconoce solo: es la cuenta que lo publicó. Si se publica desde un grupo, quien manda en él.
- En Studio, el botón "Modo dueño" del panel `P` lo apaga y lo enciende, para probar el juego como lo juega todo el mundo. Es también la manera de ver los precios de la tienda: a quien creó el juego, todo le sale como suyo.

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

**Tienda del lobby (R25, R26, R49 y R105)**. La atiende Tomasa (nombre provisional).

- Vende las 11 armas que no son la pistola ni la espada de fuego (R68), de la más barata a la más cara: de **159 a 799 Robux** ([por qué cada precio](pases.md#precios-de-las-armas)). La espada morada y el hacha van en el centro, en pedestales; las demás, colgadas en las paredes.
- **Cada arma se ve en grande con su ficha (R81):** daño, ritmo, alcance, su poder y su precio. Desde la ficha se abre la tienda en esa arma.
- Cada una es un pase de juego (Game Pass): se paga una vez y queda para siempre. No es un premio al azar.
- Quien compra un arma la lleva desde la primera isla, y no la pierde nunca (R93). Todas se consiguen también jugando. **Desde R98 es más ventaja que antes:** con las mejores se empieza pegando casi cuatro veces más que con Chispa, y antes era el doble (pregunta 43).
- También vende auras y skins (más abajo). El panel tiene una pestaña para cada cosa.

**A la venta desde el 2026-12-29.** Son 25 pases: 11 de armas, 8 de auras (cuatro, desde el 2026-12-30) y 6 de skins ([nombres, textos y precios](pases.md)). El precio se cambia en Roblox cuando se quiera, sin publicar otra vez. Si un pase deja de venderse, la tienda dice *Coming soon*.

Falta probar una compra de verdad, con otra cuenta: a quien creó el juego, Roblox le da por comprados todos sus pases.

**Auras y skins de armas (R100 y R103): hechas, falta tu visto bueno (pregunta 41)**

Solo cambian el aspecto: ninguna pega más. Las más llamativas se compran; las demás se ganan (más abajo).

| Aura | Cómo es | Se consigue |
|---|---|---|
| **Guardia de Noche** | Un faro entero, con su roca, flota detrás del hombro. Sus haces barren el suelo y descubren lo que ronda de noche: una ballena, un galeón y un banco de peces, hechos de luz | 399 Robux |
| **Abrazo del Kraken** | El suelo se vuelve tinta y salen los brazos, con ventosas que brillan. Si corres, te sigue nadando por debajo; si te quedas quieto, asoma la cabeza por detrás y te abraza | 399 Robux |
| **Tormenta de Bolsillo** | Un huracán en pequeño: nubes a la altura de las rodillas, un nubarrón encima y rayos. Solo llueve sobre los zapatos. Quieto, los relámpagos enseñan la sombra de algo enorme | 399 Robux |
| **Marea del Tesoro** | De un cofre abierto sale un río de monedas y joyas que te rodea, rompe como una ola y vuelve dentro. Quieto, salta todo en surtidor | 399 Robux |
| **Hondura** | Resplandor violeta ceñido al cuerpo, con agujas claras y oscuras que suben. Quieto, sube una oleada | 599 Robux |
| **Fuego de San Telmo** | Tres llamas azules, en la cabeza y los hombros, y chispas que recorren el cuerpo. Quieto, las llamas crecen | 599 Robux |
| **Hora Dorada** | Polvo de oro, dos hilos de luz que dan vueltas y un aro fino tras la cabeza. Quieto, sale el sol por detrás | 599 Robux |
| **Bandera Negra** | Humo negro con el borde rojo, que al correr ondea como una bandera. Quieto, se abren dos ojos rojos sobre la cabeza | 599 Robux |
| **Flota de Papel** | Un teatrillo a los pies: olas de papel recortado, tres barquitos y, quieto, una ballena que salta | Entrando 7 días |
| **Club de Polillas** | Ocho polillas revolotean alrededor. Si te quedas quieto, entre todas te hacen dos alas | Entrando 14 días |
| **La Cadena de Davy** | Un ancla vieja, clavada al lado, con su cadena enroscada hasta la cintura. Corriendo, la llevas a rastras y saca chispas | Jugando 20 horas |

| Skin | Arma | Cómo es | Se consigue |
|---|---|---|---|
| **Pato de Hule** | Gaviota | Gorra de capitán y un salvavidas por cargador | 199 Robux |
| **Cañón de Bolsillo** | Chispa | El cañón de un barco de botella, con sus ruedas y la mecha siempre encendida | 199 Robux |
| **Acordeón** | Rompeolas | Cada tiro es una nota, y ninguna afinada | 199 Robux |
| **Langosta** | AK-47 | Sin gomas en las pinzas | 199 Robux |
| **Pez Espada** | Rifle | El rifle es el pez, y el catalejo, su monóculo | 199 Robux |
| **Tiburón Martillo** | Hacha | Técnicamente, un hacha | 199 Robux |
| **Pistola de Corcho** | Chispa | De juguete, con cuerda. El corcho va atado | Entrando 2 días |
| **Mensaje en una Botella** | Pistola mejorada | La carta dice: "cuidado, está cargada" | Entrando 5 días |
| **El Remo** | Viento | Medio remo, tres clavos y muy mala idea | Entrando 10 días |
| **Turno de Noche** | R15 | El mismo faro, pintado para quien no se acuesta | Jugando 6 horas |

- **Las cuatro últimas de pago son sutiles (R116, propuesta, pregunta 48):** solo luz, pegada al cuerpo y por detrás. Son para quien quiere lucirse sin llevar un faro a cuestas.
- **Las demás, rehechas con R114 (propuesta, pregunta 47):** cada una es una escena, con algo en el suelo y algo grande detrás. Las de pago llevan luz propia; las que se ganan, no. Hay fotos en la [guía de estilo](estilo.md#cómo-se-hace-un-aura).
- **No tapan a quien las lleva:** lo grande se pone al otro lado de quien mira, y lo más vistoso solo pasa si su dueño está quieto. Peleando se agachan. La propia, además, en cuanto hay un jefe despierto delante, y se recoge entera si la cámara se pega a la espalda.
- **Se prueban antes de comprar:** en la tienda, un aura se lleva puesta 20 segundos. Las enseña Mopsy, una fregona metida en su cubo (propuesta), en dos tarimas delante de la puerta; las sutiles, dentro, a los lados de la alfombra. En los escaparates dan vueltas las skins de pago (R114, propuesta).
- **Se ponen y se quitan en la taquilla** (*Locker*), en el lobby. Las ve todo el mundo, también durante el viaje.
- Una skin se compra aunque no se tenga el arma: se ve en cuanto se consiga.

**Recompensas (R102): hechas, falta tu visto bueno (pregunta 42)**

En el lobby, el botón *Rewards* (abajo a la izquierda y, en el móvil, en la barra de arriba; también `B`) abre tres pestañas: por días, por tiempo de juego y la taquilla.

| Día | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| Se gana | Pistola mejorada | **Pistola de Corcho** | Viento | Gaviota | **Mensaje en una Botella** | Rompeolas | **Flota de Papel** |

| Día | 8 | 9 | 10 | 11 | 12 | 13 | 14 |
|---|---|---|---|---|---|---|---|
| Se gana | R15 | AK-47 | **El Remo** | Rifle | Rompemareas | Ballenera | **Club de Polillas** |

| Tiempo jugado | 30 min | 1 h 30 min | 3 h | 6 h | 10 h | 20 h |
|---|---|---|---|---|---|---|
| Se gana | Rompeolas | Gaviota | AK-47 | **Turno de Noche** | Espada morada | **La Cadena de Davy** |

- **Las armas son prestadas, para un viaje** (R93). Se cobran en el lobby y se llevan en el siguiente. Si esa ya es tuya, toca otra que no tengas.
- **Las auras y las skins** (en negrita) son para siempre, y salen ya puestas si no llevabas otra.
- **Faltar un día no hace perder nada:** se sigue por donde se iba. Después del día 14 vuelve a empezar, y en vez de lo que ya se tiene se presta un arma.
- El día cambia a la vez para todo el mundo, a medianoche UTC. El tiempo cuenta también en el lobby.
- Lo más vistoso no está aquí: se vende (R102).
- Todo se guarda en Roblox. Se ensayó con un almacén de mentira, también con fallos a mitad de cobrar: ni pagó dos veces ni se perdió ninguna. Falta verlo en el juego publicado.

**Volver por 52 Robux (R97): hecho**

- Cómo funciona se cuenta en la sección 4. No es un pase, sino un producto que se puede comprar todas las veces que haga falta.
- Una compra nunca se pierde: si cuando llega ya no hacía falta, se convierte en una vida más. Si se corta la conexión, o el viaje acaba antes de que Roblox avise, se entrega en el siguiente.
- El producto ya existe en Roblox: se llama *Revive*, y su número está en `Product`, en `ReviveConfig.luau`. Está a la venta.
- El precio se cambia en Creator Hub → Monetization → Developer Products. El juego enseña siempre el que haya ahí.
- Probado en Studio con una compra de prueba: pagar, arrepentirse y volver a intentarlo. Falta una compra real en el juego publicado.
- Con 0 en `Product`, no se vende: quien se queda sin vidas mira a los demás hasta que acaba el viaje, y si están fuera todos, se acaba a los 5 segundos. Si va a bordo quien creó el juego, tiene los 30 segundos para levantar a alguien.

---

## 10. Ambiente

- Tono alegre en el humor: tiendas con nombres graciosos, patitos de hule, adornos gigantes.
- Gráficos sobrios (R30, sección 3), con las reglas de la [guía de estilo](estilo.md) (R82).
- Los textos del juego están en inglés (R86). Los chistes se rehicieron, no se tradujeron palabra por palabra.
- Los Cachivaches suenan a lo que son: madera, latón, goma mojada y un bocinazo.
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
- Tampoco se pueden probar en local las compras con Robux, ni las de armas ni la de volver (R97), ni que las victorias, las coronas (R70 y R71), los regalos (R69), las auras, las skins y las recompensas (R102) sigan ahí otro día. Se ensayó con un almacén de datos de mentira.
- Si a alguien se le corta la conexión en pleno viaje, pierde sus monedas y sus armas compradas aunque consiga volver con su tripulación.
- No se guarda el progreso: monedas, armas y mejoras duran lo que dura el viaje. Las armas, a propósito (R93). Sí se guardan las auras, las skins y las recompensas.
- Personajes, bichos y jefes son modelos hechos con piezas simples y animados por código. Las armas, menos el hacha, las skins, las auras y los números del top son de Blender, y también la luna y el fénix de los poderes.
- El viaje completo es largo: 12 islas, 4 puertos y el final. Como no se guarda el progreso, hay que hacerlo de una sentada.
- No hay cinemáticas ni voces: solo cuatro escenas cortas en las que la cámara se mueve sola, una cuando se traga la luz y tres en el final.
- Dificultad y precios sin equilibrar con jugadores reales. La de los jefes se midió con un robot de pruebas (sección 7). El mando físico está sin probar.
- Con dos personas a la vez se probó en Studio el 2026-12-28: la tabla y las coronas, zarpar en grupo, el barco, nadar, el rescate, los secuaces de la isla 7 y un rato de la batalla del mar. Los demás jefes y los regalos de armas, y todo con tres o más, todavía no. Que un compañero rompa la tela se probó con un muñeco en lugar de la otra persona. Los jefes de la isla 7 en adelante, con cinco tripulantes de mentira que corren y saltan: ninguno falla, pero falta verlo con gente.
- Los Cachivaches, las islas rehechas, los textos en inglés y todo lo de R87 a R97 se probaron a solas, en PC y en móviles simulados. Lo que depende de ser varios (una sola vida, ver a los demás, levantar a alguien, más secuaces) se probó con tripulantes de mentira. Falta un teléfono de verdad, más de una persona y que lea el inglés alguien que lo hable de siempre.
- Lo de R98 a R104 se probó igual, en PC y en dos móviles simulados: un Galaxy A06 y un iPhone 16. Los nombres y las marcas de los compañeros, con tres compañeros de mentira. No se han vuelto a medir los jefes, salvo El Inquilino, ni la batalla del mar con los cañones más fuertes.
- Las vidas para todo el viaje (R106) se probaron el 2026-12-29 a solas en Studio: caer, pasar por un puerto, quedarse fuera, volver y naufragar. Lo de ser varios, con jugadores fingidos por un programa. Falta con gente, y pagar de verdad.
- Lo de R107 a R110 se probó el 2026-12-29 a solas en Studio, en PC y en dos móviles simulados (un Galaxy A06 y un iPhone 16). Los jefes nuevos, sobre todo con el robot, y también con cinco tripulantes de mentira: ninguno falla. Falta con gente, en un teléfono de verdad, y que lea sus chistes alguien que hable inglés de siempre.
- El registro de R111 se probó el 2026-12-29 a solas en Studio: el lobby, el viaje hasta el cofre final y las cuatro formas de irse. Studio no manda nada a Roblox, así que falta verlo con el juego publicado ([qué mirar](estadisticas.md#qué-está-comprobado)).

**Rendimiento (R27).** El 2026-12-28 se midieron las islas ya rehechas, a pie por el pueblo, en el móvil barato simulado: en cada una, lo peor de dos sitios (un tejado alto y el pie de otra casa) girando la cámara entera. Ninguna pesa más que Isla Brisa, y casi todas pesan menos que antes de rehacerlas.

| Isla | Triángulos | Dibujos |
|---|---|---|
| Isla Brisa | 205 000 | 315 |
| Cangrejal | 172 000 | 271 |
| Selva Rebote | 132 000 | 220 |
| Volcancito | 175 000 | 260 |
| Puerto Alegre (y los otros tres, que son copias) | de 168 000 a 191 000 | de 272 a 312 |
| Isla 4 | 159 000 | 285 |
| Isla 5 | 177 000 | 260 |
| Isla 6 | 153 000 | 239 |
| Isla 7 | 156 000 | 255 |
| Isla 8 | 157 000 | 244 |
| Isla 9 | 167 000 | 265 |
| Isla 10 | 163 000 | 244 |
| Isla 11 | 153 000 | 248 |
| Isla 12 | 164 000 | 262 |
| El Faro Viejo | 174 000 | 276 |

Lo demás es de antes de rehacerlas. Los sitios de los jefes no han cambiado, menos los de las islas 1 a 5, que son nuevos (R110) y se midieron el 29 sin limitar la memoria. El resto, el 2026-12-27 en Studio (el lobby, el 28 y con la tabla llena), girando la cámara en cada sitio y anotando lo peor. La columna del móvil ya incluye los cambios R42 a R53; la del PC es de justo antes. El móvil es un Galaxy A06 **simulado**, con 2 GB de memoria: Studio imita su pantalla, su calidad gráfica y su memoria, pero no lo rápido que es. Falta la prueba en un teléfono de verdad.

| Dónde | Móvil barato simulado | PC, 1920 × 1080, calidad automática |
|---|---|---|
| Lobby nuevo (R79), al llegar y sin girar | 226 000 triángulos, 369 dibujos | 293 000 y 549 (ventana de 1310 × 764) |
| Lobby anterior, al llegar | 151 000 y 298 | 326 000 y 709 (ventana de 1310 × 764) |
| Lobby anterior, en el muelle | 234 000 y 371 | 542 000 y 958 |
| Isla Brisa (R84), el 2026-12-28 | en la tabla de arriba | 422 000 y 1008 (ventana de 1310 × 764) |
| Cangrejal (R85), a pie, el 2026-12-28 | en la tabla de arriba | 375 000 y 806 (ventana de 1310 × 764) |
| En el barco, junto a Cangrejal | 183 000 y 271 | 412 000 y 708 |
| En el barco, junto a Selva Rebote | 182 000 y 265 | |
| En el barco, junto a Volcancito | 184 000 y 281 | |
| En el barco, frente a la ciudad | 200 000 y 330 | 398 000 y 740 |
| Cubierta del barco, con los doce retratos puestos (R110) | 173 000 y 344, 83 de ellos por los retratos | |
| Cangrejal, con el Capitán Tenazas | 122 000 y 254 | |
| Selva Rebote, con el Profe Globo | 102 000 y 213 | |
| Volcancito, con Don Espumoso | 103 000 y 221 | |
| Isla 4, con Madame Bobina | 150 000 y 276 | |
| Isla 5, con Dama Campanela | 123 000 y 240 | |
| La guarida, con La Viuda Coronada | 108 000 y 203 | |
| Isla 7, con El Inquilino | 124 000 y 209 | |
| Isla 8, con Maestro Chasquido | 119 000 y 194 | |
| Isla 9, con La Manta Eléctrica | 113 000 y 177 | |
| Isla 10, con El Gran Pulpini | 113 000 y 192 | |
| Isla 11, con El Farolero | 127 000 y 189 | |
| Isla 12, con Forjamares | 111 000 y 194 | |
| La Dentadura, en el último tramo de la batalla | 207 000 y 326 | 611 000 y 1192 |
| El Faro Viejo, con Su Piojeza | 176 000 y 288 | |

**Armas, auras y números nuevos (R98 a R104),** en el mismo móvil barato simulado, el 2026-12-28:

| Dónde | Sin auras ni números | Con ellos |
|---|---|---|
| La plaza del lobby | 227 000 triángulos, 360 dibujos | 234 000 y 379, con tres auras y dos números |
| El muelle de Volcancito | 215 000 y 338 | 226 000 y 368, con cuatro de cada |

- Cada número añade unos 1400 triángulos y 4 dibujos. Las auras eran las de antes de R114; las de ahora, más abajo.
- En el lobby, con cuatro personas y cuatro auras, todos nuestros scripts gastan 1,8 milésimas de segundo por cuadro en este PC. Las auras, 0,13.
- **En un iPhone 16 simulado,** que dibuja con más calidad, el lobby llega a 756 000 triángulos y 1333 dibujos: pasa de los 600 que se buscan. No es por lo nuevo: 1138 son del suelo y el mar de terreno, como en PC.

**Auras, armas de filo y poderes rehechos (R114),** el 2026-12-30, a solas en Studio:

| Dónde | Móvil barato simulado | PC (ventana de 1310 × 764) |
|---|---|---|
| Al llegar al lobby | 214 000 triángulos, 380 dibujos | 306 000 y 671 |
| La plaza, mirando a la tienda | 200 000 y 437 | |
| Delante de la tienda, con las cuatro auras de pago | 211 000 y 516 | 328 000 y 819 |

| Aura, vista de cerca en PC | Triángulos | Dibujos |
|---|---|---|
| Guardia de Noche | 2200 | 25 |
| Abrazo del Kraken | 7900 | 27 |
| Tormenta de Bolsillo | 7400 | 67 |
| Marea del Tesoro | 12 300 | 19 |
| Flota de Papel | 2700 | 5 |
| Club de Polillas | 1700 | 2 |
| La Cadena de Davy | 2800 | 3 |
| Hondura | menos de 600 | 7 |
| Fuego de San Telmo | menos de 600 | 12 |
| Hora Dorada | menos de 600 | 20 |
| Bandera Negra | menos de 600 | 7 |

- En el móvil se ven como mucho seis auras a la vez, además de la propia (en PC, doce), y sus luces y partículas, solo de cerca.
- Cinco auras a la vez gastan 0,66 milésimas de segundo por cuadro en este PC.
- Las cuatro sutiles (R116) se midieron aparte. Sus muestras añaden 88 dibujos dentro de la tienda (de 587 a 675, en PC), que sigue por debajo de lo que cuesta verla desde fuera.
- Falta verlo en un teléfono de verdad y con varias personas usando sus poderes a la vez.

Como referencia, lo que se busca es no pasar de unos 800 000 triángulos y 600 dibujos por cuadro. En el móvil barato se cumple con margen. En PC se pasan los dibujos: casi todos son del mar y el suelo de terreno (916 de los 958 del muelle del lobby). En medio de Cangrejal, con sus 20 bichos, nuestros scripts gastaban 1,4 milésimas de segundo por cuadro en este PC, antes de los Cachivaches. Los bichos nuevos llevan de 17 a 45 piezas, y a más de 110 studs se dibujan sin sus detalles menudos.

Cómo se consigue: cada jugador solo tiene cargado lo que hay a 1024 studs (menos, si le falta memoria). Más allá se ven siluetas y un mar pintado, y los bichos lejanos se animan menos veces por segundo.

---

## 12. Ideas por explorar

*(El agente `ideas` apunta aquí lo que vaya saliendo. Nada de esto está comprometido.)*

- [ ] Progreso guardado entre partidas.
- [x] Un servidor privado por tripulación, para que haya varios viajes a la vez (hecho: R29).
- [ ] Accesorios y niveles de armas en la armería.
- [ ] Más adelante: diseños de barco distintos para comprar y equipar. Sin precio ni forma de compra decididos.
- [x] Qué hay detrás de la niebla: las islas 7 a 12, sus ciudades y el jefe final (hecho: R62 a R68).
- [ ] Bichos nuevos para las islas 7 a 12. Hoy salen los de siempre, más fuertes y con otros colores: lo nuevo son sus jefes.
- [ ] Un álbum de jefes en el lobby: los que cada quien ha vencido alguna vez, aunque sea en viajes distintos. Con los carteles y las caras ya hechos, falta guardarlo y decidir qué da.
- [ ] Cosas que recoger flotando en el mar entre isla e isla (barriles, botellas con mensajes): hoy, entre encuentro y encuentro, solo se navega.
- [ ] Guardar por qué puerto va la tripulación, para poder seguir otro día: el viaje completo es largo.
- [ ] Vender pociones en la enfermería o en otra tienda (pregunta 8).
- [x] Llevar la guía de estilo a las demás islas y a los puertos (hecho: R87).
- [ ] El juego también en español, según el idioma de cada quien (pregunta 38).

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
| 2026-12-28 | Los secuaces no dan monedas, pero sí munición (hasta R90) y alguna curación | Propuesta al programar: así no conviene alargar la pelea, y nadie se queda sin balas en ella |
| 2026-12-28 | Con alguien más a bordo, el barco obedece al timón 0,2 segundos después | Propuesta al programar: es lo que hace que toda la tripulación lo vea girar a la vez. A solas, al momento |
| 2026-12-28 | Nadie se ahoga, y la cuerda que devuelve a cubierta es solo para quien se queda atrás | Propuesta al programar (pregunta 33) |
| 2026-12-28 | En móvil, las armas bajan al centro y desaparece el botón de cambiarlas | Propuesta al programar: era lo que se pulsaba al mover la cámara |
| 2026-12-28 | Lobby nuevo hecho en Blender, Salón de la Fama en un edificio, top 50 y tienda con las armas en grande (R79 a R81) | Pedido por quien dirige |
| 2026-12-28 | El lobby nuevo entra ya en el juego, sin esperar a una copia aparte | Pedido por quien dirige |
| 2026-12-28 | Hasta que se suban las mallas, el lobby se monta con piezas de Roblox | Propuesta al programar: así se ve ya, y al subirlas cambia el aspecto y no los sitios |
| 2026-12-28 | El disparo automático espera a que la mira se quede en el bicho, y se puede apagar | Propuesta al programar (pregunta 34): antes disparaba al pasar por encima |
| 2026-12-28 | El juego sigue unas líneas estéticas marcadas (R82) | Pedido por quien dirige: se veía genérico |
| 2026-12-28 | Los enemigos de siempre cambian de qué son y de aspecto, no de ataques. Los jefes se quedan como están (R83) | Pedido por quien dirige |
| 2026-12-28 | Son los Cachivaches: trastos del puerto que despierta la luz robada | Propuesta al programar (pregunta 36): sale de la propia historia, y los distingue de los jefes, que son animales |
| 2026-12-28 | En el código conservan su nombre de animal (`cangrejo`, `planta`...) | Propuesta al programar: cambiarlo tocaba medio juego sin que nadie lo notara |
| 2026-12-28 | Isla Brisa y Cangrejal se rehacen con la estética del lobby (R84 y R85) | Pedido por quien dirige |
| 2026-12-28 | Al tragarse la luz se apagan todas las luces del pueblo | Propuesta al programar: que se note lo que se ha perdido |
| 2026-12-28 | Las dos primeras islas son al atardecer | Propuesta al programar: la misma tarde que el lobby. Después se despeja (R37) |
| 2026-12-28 | Bichos, vecinos e islas se hacen con piezas de Roblox, no en Blender | Propuesta al programar: se ven ya, sin subir nada, y cada pieza se mueve sola |
| 2026-12-28 | Los textos del juego, en inglés (R86) | Pedido por quien dirige |
| 2026-12-28 | Los nombres propios también se traducen, con una gracia parecida. El Tragamares se queda | Propuesta al programar (pregunta 36): un nombre que no se entiende no hace reír |
| 2026-12-28 | Se terminan las demás islas con la misma estética, el relieve en bloques y las casas con botín (R87) | Pedido por quien dirige |
| 2026-12-28 | Cada isla cuenta una sola idea: un balneario de lava, una inmobiliaria de barcos hundidos, una lavandería de rayos... | Propuesta al programar (pregunta 39): con las mismas piezas en todas, que no parezcan la misma isla de otro color |
| 2026-12-28 | Se entiende que el bicho usó al Tragamares, y el camino entre las dos peleas va guiado (R88 y R89) | Pedido por quien dirige |
| 2026-12-28 | Se cuenta con hilos dorados: le cierran la boca al tragarse la luz, tiran de él antes de cada ataque y se rompen al vencerlo | Propuesta al programar: que se vea, en vez de explicarlo en un diálogo |
| 2026-12-28 | Hasta El Faro Viejo se sigue el hilo roto que ella arrastra, hecho de luz | Propuesta al programar: guía y cuenta la historia a la vez |
| 2026-12-28 | El Faro Viejo es el teatro de títeres de Su Piojeza | Propuesta al programar: el sitio explica quién movía los hilos |
| 2026-12-28 | Balas infinitas y secuaces para el Tragamares, más cuantos más jugadores (R90 y R91) | Pedido por quien dirige |
| 2026-12-28 | Se sigue recargando | Propuesta al programar: sin recarga, las armas rápidas dejarían atrás a las demás |
| 2026-12-28 | Las armas cuestan de 100 a 200 monedas más, y cada casa da menos | Propuesta al programar: sin munición que comprar y con casas en todas las islas, la regla de R61 dejaba de cumplirse |
| 2026-12-28 | Sus secuaces son Cachivaches que tose, solo desde el segundo tramo, y pegan por turnos | Propuesta al programar: en el primero se está aprendiendo a llevar el barco |
| 2026-12-28 | Curarse lleva unos segundos (R92), las armas de las islas no se conservan (R93), en el lobby se toman de la zona de tiro (R94) y la flecha sale al tomar el barco (R95) | Pedido por quien dirige |
| 2026-12-28 | Atacar corta la curación, y no se gasta | Propuesta al programar: que un toque sin querer no salga caro |
| 2026-12-28 | Dos vidas, una en grupos de 4 o más, y volver cuesta 50 Robux; el admin levanta a quien quiera gratis (R96 y R97) | Pedido por quien dirige |
| 2026-12-28 | Los puertos, los naufragios y vencer al Tragamares devuelven las vidas a todo el mundo | Propuesta al programar: sin eso, quien no paga se quedaría mirando el resto del viaje. Cambió con R106 |
| 2026-12-28 | Si caen todos, hay 20 segundos para volver antes de naufragar, y el jefe espera | Propuesta al programar (pregunta 40): si no, no daría tiempo a pagar |
| 2026-12-28 | Las vidas sustituyen a los flotadores | Propuesta al programar: eran dos maneras de contar lo mismo |
| 2026-12-28 | Que se note la diferencia entre las armas de cada puerto (R98) | Pedido por quien dirige |
| 2026-12-28 | La mejor arma pega casi cuatro veces lo que la primera, y los jefes desde la isla 6 y los bichos desde la 7 aguantan más | Propuesta al programar: que se note cada compra sin que los jefes caigan enseguida |
| 2026-12-28 | Los precios de las armas no cambian | Propuesta al programar: la regla de R61 se sigue cumpliendo, y ahora cada moneda compra más |
| 2026-12-28 | Armas de Robux con mejor aspecto y animadas, auras de pago, el top en llamas, recompensas por días y por tiempo, skins y auras en Blender, y nombres y compañeros a la vista (R99 a R104) | Pedido por quien dirige |
| 2026-12-28 | Las auras y las skins no dan ninguna ventaja | Propuesta al programar: para eso ya están las armas |
| 2026-12-28 | Las armas de las recompensas son prestadas, para un viaje; las auras y las skins, para siempre | Propuesta al programar: así se cumple R93, y se prueban las armas que luego se venden |
| 2026-12-28 | Faltar un día no hace perder nada | Propuesta al programar (pregunta 42): que apetezca volver, sin castigar a quien no pudo |
| 2026-12-28 | Lo más vistoso de un aura solo pasa cuando su dueño está quieto | Propuesta al programar: peleando no estorba, y pesa menos |
| 2026-12-28 | Lo que se modela en Blender se rehace dentro de Studio, en vez de subir las mallas | Propuesta al programar: no se sube nada a Roblox, que no se puede borrar, y viaja dentro del propio juego |
| 2026-12-28 | Cada arma de Robux tiene su precio, de 159 a 799 (R105). Las auras bajan a 399 y las skins, a 199 | Los precios distintos, pedidos por quien dirige. Las cifras, propuestas y puestas a la venta el 2026-12-29: así caben en los paquetes de Robux del móvil |
| 2026-12-29 | Lo que todavía no se vende sale en la tienda como *Coming soon* | Propuesta al programar: se publica primero y se vende después, así que nadie paga por algo que no recibe |
| 2026-12-29 | Volver cuesta 52 Robux, no 50 | Decidido por quien dirige |
| 2026-12-29 | Las vidas son para toda la partida y, cuando se gastan, cada muerte se paga (R106) | Pedido por quien dirige: quien ha llegado lejos tiene más motivos para pagar |
| 2026-12-29 | Si están fuera todos y nadie paga en 30 segundos, el viaje acaba. Ya no se vuelve a los puertos | Propuesta al programar (pregunta 40): repetir desde el puerto sería volver sin pagar |
| 2026-12-29 | Quien está fuera no cuenta para los bichos nuevos ni para las compras en grupo, y se levanta gratis al vencer a Su Piojeza | Propuesta al programar (pregunta 40): que quien no paga no estorbe a los demás ni se quede sin ver el final |
| 2026-12-29 | Las curaciones se recogen a mano (R107) y el barco no deja a nadie debajo (R108) | Pedido por quien dirige |
| 2026-12-29 | Quien pelea desde el borde tiene un castigo (R109), y las seis primeras islas cambian para que enganchen más (R110) | Pedido por quien dirige, con libertad para elegir cómo |
| 2026-12-29 | Desde fuera del corro no se le hace daño al jefe, y a quien se queda ahí lo meten dentro unos hilos | Propuesta al programar (pregunta 45): solo con avisar, se seguiría disparando desde fuera; y los hilos ya eran de esta historia |
| 2026-12-29 | Un jefe en cada una de las seis primeras islas: cinco nuevos, de menos a más, y cada uno enseña algo | Propuesta al programar (pregunta 44): lo mejor del juego son sus jefes, y el primero no llegaba hasta la tercera isla, con un muñeco gris |
| 2026-12-29 | Esos jefes son cortos (de medio minuto a uno) y fáciles, y en vez de más daño traen más ideas | Propuesta al programar: se pidió no subir mucho la dificultad, y con dos vidas para todo el viaje caer pronto cuesta caro |
| 2026-12-29 | Los cofres de las islas 1, 2, 4 y 5 también piden vencer a su jefe, y los de las seis primeras dan medio corazón | Propuesta al programar: que valga la pena enfrentarse a ellos, y que se note en el siguiente |
| 2026-12-29 | Carteles de «se busca», la cara del jefe en pantalla, últimas palabras y los tablones del barco | Propuesta al programar: saber desde el muelle a quién se va a buscar, y que falten caras por destapar, invita a seguir |
| 2026-12-29 | El Cofre Gallina | Propuesta al programar: una sorpresa que no sale siempre, para que dos viajes no sean iguales |
| 2026-12-29 | El juego apunta hasta dónde llega cada quien y dónde lo deja (R111) | Propuesta al programar, con vía libre de quien dirige: sin datos, saber si lo de R110 retiene a la gente es adivinar |
| 2026-12-29 | Las partidas de la cuenta que creó el juego no se apuntan | Propuesta al programar: ahí todo sale gratis, y falsearían los números |
| 2026-12-29 | Menos curaciones de los enemigos (R112). Las de las casas, los cofres y el botiquín del final siguen igual | Pedido por quien dirige: un 26 % menos |
| 2026-12-29 | El impulso de las de filo sigue a la palanca, no a la mirada (R113) | Quien dirige pidió arreglar los tirones; cómo, propuesta al programar |
| 2026-12-30 | Auras y armas cuerpo a cuerpo mucho más llamativas, sobre todo la Espada morada y su poder (R114) | Pedido por quien dirige: lo que gana el juego depende de que den prestigio |
| 2026-12-30 | Cada aura es una escena, con algo grande detrás de quien la lleva y un momento para cuando se queda quieto | Propuesta al programar (pregunta 47): que se note de lejos sin tapar a nadie |
| 2026-12-30 | Las auras de pago llevan luz propia y las que se ganan, no | Propuesta al programar: que se vea cuál es cuál |
| 2026-12-30 | La luna, el fénix y los tajos son solo dibujo: no cambian ni el daño ni el alcance. Los dos poderes salen 0,06 segundos después que antes, para que se les vea asomar | Propuesta al programar: se pidió diseño, y el daño ya estaba medido |
| 2026-12-30 | Las auras de pago salen a dos tarimas delante de la tienda, y sus escaparates enseñan las skins | Propuesta al programar: ahora son grandes, y dentro no cabían |
| 2026-12-30 | El barco no se puede llevar hasta vencer a las nasas de la fiesta, y se avisa mejor de que hay que hacerlo (R115) | Pedido por quien dirige: mucha gente se iba directa al barco sin verlas |
| 2026-12-30 | Tampoco se puede llevar antes de tocar la campana ni durante la escena del Tragamares | Propuesta al programar: quien ya llevara el timón al levantarse las nasas se saltaría el bloqueo |
| 2026-12-30 | Cuatro auras de pago más, sutiles, a partir de una foto (R116) | Pedido por quien dirige: que no ocupen mucho, pero se vean bien y den prestigio |
| 2026-12-30 | Las cuatro son solo luz y cada una se mueve a su manera. | Propuesta al programar (pregunta 48): cuatro colores de la misma sabrían a poco |
| 2026-12-30 | Las auras sutiles cuestan 599 Robux; las grandes siguen a 399 | Decidido por quien dirige al crear sus pases |
| 2026-12-30 | Muelle del lobby más visible y abierto, farolas fuera de la hoguera y ventanas sin parpadeo (R117) | Pedido por quien dirige: se sentía estrecho y no se veía bien |
| 2026-12-30 | El muelle pierde el techo y ocho de sus doce postes. Quedan cuatro farolas: dos en la llegada y dos en el muelle | Propuesta al programar: en medio de la plaza, cualquiera tapaba el muelle o el Top 10 |

---

## 14. Preguntas abiertas

1. ¿Te convence el final? *Hoy: se vence al Tragamares, se descubre que lo manejaba Su Piojeza y, al recuperar la luz, vuelve como amigo.*
2. *Respondida: 12 islas y una ciudad cada 3 (R52 y R62).*
3. Además de las coronas y las armas de pago, ¿se conserva algo más al volver al lobby: monedas, armas compradas en los puertos...? *Hoy: solo las auras y las skins, compradas o ganadas (R100 y R102).*
4. Habrá varios mini jefes, todos distintos: ¿uno por cada tramo de 3 islas? *Hoy: uno en cada isla (R62 y R110).*
5. Niveles y accesorios de armas: ¿cuánto cuestan, dónde se consiguen y duran un viaje o para siempre?
6. ¿Las trampas (púas y minas) también deben ser supercaras, como las torretas? Hoy cuestan 200 y 240.
7. *Respondida: sí. Si nadie paga por volver, se acaba el viaje (R106).*
8. ¿Se venden pociones en alguna tienda? *Hoy: no. Se encuentran, y la enfermería solo ofrece curarse (R38).*
9. Inventario: ¿están bien 6 huecos? ¿"Tirar" es soltar en el suelo o lanzar? *Hoy: 6 huecos y se suelta en el suelo. Las armas no se tiran (R44).*
10. *Resuelta con R110: en el cráter de Volcancito está Don Espumoso (propuesta, pregunta 44). El Rey Cangrejo sigue programado y sin sitio.*
11. Sin ver al Tragamares, ¿cómo se nota que sigue siendo el superdepredador que vamos persiguiendo? *Hoy: por lo que cuentan por radio y las pistas de los hilos (R88), hasta la batalla final.*
12. ¿Cómo se llaman el hacha y la espada morada? *Hoy: "Hacha" y "Espada morada".*
13. *Respondida: la tienda del lobby vende todas las armas menos la pistola (R49).*
14. La corona por vencer a todos los jefes, ¿se gana en una sola partida o vale juntarlos en varias? ¿La recibe toda la tripulación? *Hoy: en un solo viaje, y la recibe quien haya ayudado contra todos, también contra los dos del final.*
15. ¿Al escondite del jefe se tiene que poder llegar solo con los movimientos básicos, sin armas compradas? *Hoy: sí.*
16. *Resuelta: la lava se queda en Volcancito, y los hongos de Selva Rebote son ahora camas elásticas hechas con velas, que lanzan igual (R87).*
17. *Ya no hace falta: desde R90 no hay munición.*
18. *Respondida: todas llevan ese diseño (R87). Bosque, solo Selva Rebote.*
19. *Resuelta: tras la isla 12 hay un puerto 4, donde preparan el barco y se gastan las últimas monedas.*
20. "La espada" que pediste para después de la 9.ª isla, ¿es la morada, el sable Viento o las dos? *Hoy: las dos están en la 3.ª ciudad.*
21. *Respondida: con el dash o con ayuda de un compañero, y la tela se rompe sola a los 3 segundos (R55).*
22. *Respondida: se llama La Viuda Coronada y es opcional (R54 y R59).*
23. ¿El cielo nublado se queda también al navegar entre las islas 4 a 6? *Hoy: sí, desde que se deja Puerto Alegre hasta que se ve el puerto 2.*
24. La Viuda Coronada: la barriga mira al suelo. ¿Cómo la enseña para que se le pueda dar, sobre todo en móvil? *Hoy: se sienta a descansar y la deja de frente unos segundos.*
25. ¿Cómo se llaman las islas 4, 5 y 6, y la segunda ciudad? *Hoy: "Island 4", "Island 5", "Island 6" y "Port 2". Propongo, por lo que son ahora: **Tangle Cove** (Cala Maraña, la de las redes), **Candlewick Canyon** (Cañón Pabilo, la de las velas) y **Widow's Walk** (El Paseo de la Viuda; así se llama también en inglés el mirador del tejado donde se esperaba a los marineros).*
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
36. ¿Te gustan los Cachivaches y sus nombres? ¿Y los nombres en inglés de islas, jefes, gente y armas? *Hoy: los de la [guía de estilo](estilo.md#nombres-español-e-inglés). Los de los jefes también son una propuesta: en ellos solo cambió el idioma.*
37. *Respondida: todos (R87).*
38. ¿El juego estará también en español para quien lo tenga en ese idioma? *Hoy: solo en inglés. Roblox puede traducirlo solo (README, "Al publicar el juego"), aunque los chistes y los nombres saldrán peor que si los escribimos: los originales están en la guía de estilo y en el código de antes de R86.*
39. ¿Te convence la idea de cada isla (la tabla de la sección 3) y sus letreros? *Son bromas en inglés que nadie ha revisado. Por ejemplo: "NET OR WEB? LICK IT." (isla 4), "SOCKS IN: 40. SOCKS OUT: 39." (isla 9) o "FREE SHIP INCLUDED" (isla 12, en un ancla más grande que su barco).*
40. Las vidas: ¿te convencen los detalles de R106? *Hoy: si están fuera todos hay 30 segundos para pagar y, si nadie lo hace, al lobby; no se gastan en la fiesta ni después de vencer a Su Piojeza, y ahí se levanta gratis quien estuviera fuera. Si la gente abandona pronto, lo más sencillo es subir `Lives`, en `ReviveConfig`.*
41. ¿Te gustan las auras y las skins, sus nombres y sus precios? ¿Y Mopsy, la fregona que las enseña en la tienda? *Los precios ya están puestos en Roblox: 399 Robux un aura grande, 599 una sutil y 199 una skin.*
42. Las recompensas: ¿te convence lo que toca cada día y lo que hay que jugar? ¿Faltar un día debería hacer empezar de nuevo? *Hoy: no se pierde nada. Se cambian en `RewardConfig.luau`.*
43. Con R98, quien compra un arma de Robux empieza pegando hasta casi cuatro veces más que quien va con Chispa, y a menudo juegan juntos. ¿Lo quieres así? *Hoy: sí. Si es demasiado, las armas pagadas podrían empezar más flojas y crecer en cada puerto.*
44. ¿Te gustan los jefes de las islas 1 a 5, sus nombres y lo demás de R110? *Hoy: el Capitán Tenazas (Cap'n Crabtree), el Profe Globo (Coach Puffer), Don Espumoso (Sir Sudsworth), Madame Bobina (Madame Bobbin) y Dama Campanela (Dame Jellybell); los carteles, los tablones y el Cofre Gallina (Chicken Chest). Se inventaron porque diste libertad para hacerlo. Cambiar un nombre es cambiar una línea. Hay una foto de los cinco en la [guía de estilo](estilo.md#los-jefes).*
45. El castigo por pelear desde el borde: ¿está bien así? *Hoy: desde fuera no se hace daño y, a los 7 segundos, unos hilos te meten dentro. No quita vida. Si te parece blando, lo más sencillo es que al caer se pierda algo de vida; si te parece duro, subir `Patience`, en `MonsterConfig.Ring`.*
46. Para abrir los cofres de las islas 1, 2, 4 y 5 ahora hay que vencer a su jefe; antes estaban al alcance de cualquiera. ¿Lo quieres así? *Hoy: sí. Los barriles y las casas siguen libres, así que se puede avanzar sin pelear con ninguno.*
47. ¿Te gustan las auras, las armas de filo y los poderes rehechos con R114? *Son ideas nuestras: la ballena, el galeón y los peces de luz que descubre el faro; el kraken, que ahora tiene cabeza; la sombra del Tragamares dentro de la tormenta; la Espada morada partida en siete, con una luna por guarda; la luna enorme de su poder; y, en la tienda, las auras fuera, en tarimas, y las skins en los escaparates. Quitar una no afecta a las demás.*
48. ¿Te gustan las cuatro auras sutiles de R116 y sus nombres? *Hoy: Hondura (Deep End), Fuego de San Telmo (St. Elmo's Fire), Hora Dorada (Golden Hour) y Bandera Negra (Black Flag). El precio lo pusiste tú: 599 Robux.*
