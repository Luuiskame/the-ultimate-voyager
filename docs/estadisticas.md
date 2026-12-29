# Dónde deja de jugar la gente

El juego apunta en las estadísticas de Roblox hasta dónde llega cada persona y en qué momento se va (R111). No hay que activar nada: empieza a contar cuando se publica.

**Dónde se ve:** en [Creator Hub](https://create.roblox.com/dashboard/creations), elige el juego y abre **Analytics**, en el menú de la izquierda. Los gráficos tardan hasta 24 horas en salir. Para saber antes si está llegando algo, pulsa **View Events**, arriba en la página **Funnel**: enseña los últimos apuntes casi al momento.

## Por dónde empezar

| Quieres saber... | Mira... |
|---|---|
| En qué punto se va la gente nueva | **Funnel** → `Onboarding`. Cada barra es un paso: donde más baja de una a la siguiente es lo primero que hay que arreglar |
| Por qué se va ahí | **Explore** → `DejaElViaje`, filtrado por ese punto (campo 1) y separado por lo que hacía (campo 2). Si sale mucho `Acaba de caer` o `Sin vidas`, cuesta demasiado. Si sale `En tierra` o `Navegando`, lo más probable es que se aburra o se pierda |
| Si se anima con los jefes | **Explore** → `VenceAlJefe`, separado por el campo 1. Compáralo con cuánta gente llega a esa isla en el embudo `Viaje` |
| Si quien juega solo se va antes | **Funnel** → `Viaje`, separado por el campo 1 |
| Cuánto dura un viaje | **Explore** → `DejaElViaje`, con la media (*Average value*): son minutos |

Para separar por un campo, usa el selector de *breakdown* del gráfico.

## Qué se apunta

| Nombre | Página | Cuándo |
|---|---|---|
| `Onboarding` | Funnel | Los primeros pasos de cada persona, 15: entrar, subir a un muelle, zarpar, la fiesta y las seis primeras islas, hasta el puerto 2. Cada paso cuenta una sola vez por persona, aunque juegue muchos viajes |
| `Viaje` | Funnel | Cada viaje, de la fiesta al cofre final, en 23 pasos. Campo 1: con cuántas personas zarpó |
| `DejaElViaje` | Explore | Alguien se va de un viaje, o lo termina. Su valor son los minutos que llevaba el viaje. Campo 1, hasta dónde había llegado; campo 2, qué hacía; campo 3, cómo se fue |
| `VenceAlJefe` | Explore | Alguien ayuda a vencer a un jefe. Campo 1: por dónde iba el viaje |

**Qué hacía** (campo 2): `Pelea con el jefe`, `Acaba de caer` (hasta medio minuto después de levantarse), `Sin vidas`, `Navegando` o `En tierra`.

**Cómo se fue** (campo 3): `Cierra el juego` (también si se le corta la conexión), `Vuelve al lobby` (con el botón), `Naufragio` (cayeron todos y no volvió nadie) o `Termina la historia`.

## Antes de sacar conclusiones

- **Espera a tener gente suficiente.** Con diez personas, que dos se vayan en el mismo sitio puede ser casualidad. Como orientación, espera a unas cien.
- **Las partidas de la cuenta que creó el juego no se apuntan:** ahí todo sale gratis, y falsearían los números. Para ver tus propios apuntes, entra con otra cuenta.
- **Quien ya había jugado cuenta como nuevo** la primera vez que vuelva a entrar.
- **Una isla que se pasa de largo cuenta como alcanzada:** Roblox da por hechos los pasos que se saltan.
- **Quien se desconecta y vuelve al mismo viaje** sale dos veces en `DejaElViaje`. En los embudos, una.
- **Si se añade una isla,** los pasos de detrás cambian de número. Al mirar los gráficos, elige fechas posteriores al cambio.

## Qué está comprobado

El 2026-12-29, en Studio, con Roblox aceptando cada apunte: los tres pasos del lobby, el viaje de la fiesta al cofre final (a saltos, sin parar en todas las islas), vencer a un jefe y las cuatro formas de irse.

Falta verlo con el juego publicado. Sobre todo, `Cierra el juego` cuando se va la última persona del servidor, porque el servidor se cierra con ella. Se comprueba en un par de minutos: entra con otra cuenta, zarpa, cierra el juego y busca `DejaElViaje` en **View Events**.

## Para quien programe

Lo lleva `src/server/Services/Logbook.luau`, que solo mira lo que los demás servicios ya cuentan: no cambia nada de la partida. En Studio no se manda nada; cada apunte sale en la consola, con `[Bitácora]`.

Roblox admite 10 embudos, 100 nombres de evento y 3 campos por apunte. Para distinguir algo nuevo, mejor un campo que otro nombre.
