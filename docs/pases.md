# Pases de Robux

Los 25 pases del juego: 11 armas, 8 auras y 6 skins. Están a la venta con estos nombres y precios: 21 desde el 2026-12-29, y las cuatro [auras sutiles](#auras-sutiles), desde el 2026-12-30.

- **El precio se cambia** en [Creator Hub](https://create.roblox.com/dashboard/creations) → **Monetization → Passes**, sin publicar otra vez. Si un pase deja de venderse, la tienda del juego dice *Coming soon*.
- **Para ver los precios en el juego** hace falta otra cuenta: a quien lo creó, todo le sale como suyo. O en Studio, con el modo dueño apagado (panel `P`).
- **Para añadir otro pase:** créalo sin ponerlo a la venta, copia su ID (**⋯** → **Copy Asset ID**), ponlo en `LobbyShopConfig.luau` o en `CosmeticConfig.luau`, publica y, entonces, activa **Item for Sale** con su precio. En ese orden: Roblox enseña los pases también en su propia tienda, y quien comprara uno antes de publicar no recibiría nada hasta entonces.
- **Sobran un pase llamado *Revive* y 13 productos** de *Developer Products* con nombre de arma o de aura. El juego no los usa y no se pueden borrar. Están sin vender (el pase, desde el 2026-12-29), y así deben seguir: quien comprara uno no recibiría nada. El *Revive* bueno es el producto.
- ***Managed Pricing*** está apagado. Si lo enciendes, Roblox prueba otros precios y los baja en los países con menos poder de compra. La tienda enseña a cada quien el suyo.
- ***Free trials*** está apagado, y mejor así: la prueba dura una sesión, y no está probado si se corta al zarpar, que es cambiar de servidor.

## Iconos

Uno por pase, en [docs/pases](pases/), más el del producto *Revive*.

![Los 26 iconos, recortados en círculo](pases/todos.jpg)

### Por subir

**11 pases** (comparado con lo que enseña Roblox el 2026-12-30): las cuatro auras sutiles salen con el dibujo gris por defecto, y siete siguen con la imagen de antes de R114. Los otros 14 pases ya tienen la suya.

| Pase | Imagen | Hoy en Roblox | En la misma página |
|---|---|---|---|
| Deep End | [auras/deep-end.png](pases/auras/deep-end.png) | Gris | |
| St. Elmo's Fire | [auras/st-elmos-fire.png](pases/auras/st-elmos-fire.png) | Gris | |
| Golden Hour | [auras/golden-hour.png](pases/auras/golden-hour.png) | Gris | |
| Black Flag | [auras/black-flag.png](pases/auras/black-flag.png) | Gris | |
| Night Watch | [auras/night-watch.png](pases/auras/night-watch.png) | La de antes | [Descripción nueva](#night-watch-399-robux) |
| Kraken's Hug | [auras/krakens-hug.png](pases/auras/krakens-hug.png) | La de antes | [Descripción nueva](#krakens-hug-399-robux) |
| Pocket Storm | [auras/pocket-storm.png](pases/auras/pocket-storm.png) | La de antes | [Descripción nueva](#pocket-storm-399-robux) |
| Treasure Tide | [auras/treasure-tide.png](pases/auras/treasure-tide.png) | La de antes | [Descripción nueva](#treasure-tide-399-robux) |
| Tidebreaker | [armas/05-tidebreaker.png](pases/armas/05-tidebreaker.png) | La de antes | |
| Gale | [armas/09-gale.png](pases/armas/09-gale.png) | La de antes | |
| Purple Sword | [armas/11-purple-sword.png](pases/armas/11-purple-sword.png) | La de antes | [Descripción nueva](#purple-sword-799-robux) |

### Cómo son

| Marco | Qué es | Dónde |
|---|---|---|
| Ojo de buey de latón | Un arma | `pases/armas`, de la más barata a la más cara |
| Bombillas de verbena | Un aura | `pases/auras` |
| Rayas de toldo | Una skin | `pases/skins` |
| Salvavidas | Volver a la partida | `pases/revive.png` |

- **Para ponerlos:** Creator Hub → **Monetization → Passes**, abre el pase y cambia su imagen. Cada archivo se llama como su pase. El de *Revive* va en **Developer Products**. No hace falta publicar el juego.
- **Medidas:** 512 × 512, lo máximo que admite Roblox, que además [los recorta en círculo](https://create.roblox.com/docs/production/monetization/passes): nada importante puede ir en las esquinas.
- **De dónde salen:** de los modelos del juego (`blender/taller` y `assets/Armas/hacha.rbxmx`). Van con colores más vivos, y las auras, compuestas para que se lean en pequeño. Si cambia un modelo, su icono hay que rehacerlo.
- **Rehechos el 2026-12-30,** con los modelos nuevos (R114): Tidebreaker, Gale, Purple Sword y las cuatro auras. Los de antes están en `pases/anteriores`.
- **Las cuatro auras sutiles (R116)** no tienen modelo: son solo luz. Su icono se compone sobre la silueta de quien la lleva, con lo que se ve en el juego: las agujas de Deep End, las tres llamas y las chispas de St. Elmo's Fire, los hilos y el aro de Golden Hour y los ojos de Black Flag. Rehechos el 2026-12-30.

## Precios de las armas

| Arma | Robux | Sube | Pega | Por qué ese precio |
|---|---|---|---|---|
| Upgraded Pistol | **159** | | 1,6× | La más sencilla y la que menos pega: para estrenarse |
| Breakwater | **199** | +40 | 2,3× | Pega bastante más, pero solo de cerca. Su gracia es el salto |
| R15 | **239** | +40 | 1,8× | El faro tumbado. Llega lejos, es precisa y fácil de manejar |
| Seagull | **279** | +40 | 2,6× | El diseño más gracioso, y te sostiene en el aire |
| Tidebreaker | **319** | +40 | 2,6× | Un ancla enorme, y su primer golpe barre en redondo |
| AK-47 | **359** | +40 | 2,7× | La que más gente conoce de nombre |
| Rifle | **399** | +40 | 2,5× | La que más lejos llega, y el doble en los puntos débiles |
| Axe | **499** | +100 | 3,1× | La más elegante. Se exhibe en un pedestal |
| Gale | **599** | +100 | 3,3× | Muy rápida, y cada tajo te mete en la pelea |
| Whaler | **699** | +100 | 3,8× | La que más pega, y su gancho te deja volar |
| Purple Sword | **799** | +100 | 3,7× | La más vistosa, en el otro pedestal. Además, su descarga salta a otros tres |

«Pega» es cuántas veces hace el daño de Spark, la misma cifra que enseñan las tiendas de los puertos.

- **Suben de 40 en 40 hasta 399, y de 100 en 100 desde ahí.** Van en el mismo orden que sus precios en monedas.
- **Cada puerto cabe en un paquete de Robux del móvil:** las tres primeras, en el de 240 (2,99 $); las cuatro siguientes, en el de 400 (4,99 $), y las cuatro últimas, en el de 800 (9,99 $). Son los paquetes que dan [BloxToolbox](https://bloxtoolbox.com/pages/tools/robux-bundle-value.html) y [Bloxpayout](https://bloxpayout.com/blog/robux-prices-2026-official-global-chart-bonus) en diciembre de 2026. El de 240 no sale en [Roconomy](https://roconomy.com/robux-prices): míralo en la app.
- **Las 11 juntas suman 4.549 Robux.** A 800 cada una eran 8.800: se gana menos por venta, a cambio de que haya algo barato con lo que empezar.

## Armas

Categoría de las once: `Weapons`.

### Upgraded Pistol (159 Robux)

```
Upgraded Pistol
```

```
The big sister of Spark, the revolver everyone starts with. Faster, fewer reloads, and an oil lantern where other pistols carry a flashlight. Its power, Burst, empties the magazine in one go. Yours forever: you start every voyage with it.
```

### Breakwater (199 Robux)

```
Breakwater
```

```
A double-barreled blunderbuss with foghorns for muzzles. Up close, it shows no mercy. Its power, Powder Jump, fires both barrels: aim at the ground and go flying. Yours forever: you start every voyage with it.
```

### R15 (239 Robux)

```
R15
```

```
A striped lighthouse that someone tipped on its side and taught to shoot. Light, accurate, easy to control, and the lamp still works. Its power, Tight Burst, puts six bullets in the same spot. Yours forever: you start every voyage with it.
```

### Seagull (279 Robux)

```
Seagull
```

```
A wooden seagull in a very bad mood. It shoots from the beak and keeps its bullets in a sardine tin. Fire at the ground in midair and it holds you up there. Its power, Duck Bomb, launches a rubber duck that bounces... and explodes. Yours forever: you start every voyage with it.
```

### Tidebreaker (319 Robux)

```
Tidebreaker
```

```
The anchor of a sunken ship, barnacles and seaweed included. It weighs a lot and hits even more: the first swing goes all the way around you. Its power, Anchor Slam: jump and land like a meteor. Yours forever: you start every voyage with it.
```

### AK-47 (359 Robux)

```
AK-47
```

```
Rescued from a shipwreck: driftwood stock, barnacles and a patched-up magazine. It hits harder than the R15... and kicks harder too. Its power, Stock Bash, knocks back everything that's on top of you. Yours forever: you start every voyage with it.
```

### Rifle (399 Robux)

```
Rifle
```

```
The lookout's rifle, with a brass spyglass and its own little flag. Slow, with a long reach, and weak points hurt double. Its power, Piercing Shot, goes through everyone in its path. Yours forever: you start every voyage with it.
```

### Axe (499 Robux)

```
Axe
```

```
Plain steel, leather and a glint of water. Two quick cuts, and a third one that really hurts. Its power, Spinning Top: spin nonstop, hit everything around you and keep moving while you do it. Yours forever: you start every voyage with it.
```

### Gale (599 Robux)

```
Gale
```

```
A swift saber with a breaking wave for a guard and a ribbon that always finds the wind. Every slash pushes you into the fight. Its power, Lightning Slash, cuts through everyone: take one down and you can do it again right away. Yours forever: you start every voyage with it.
```

### Whaler (699 Robux)

```
Whaler
```

```
A whale built in a shipyard, with a plank belly and an explosive harpoon between its teeth. Leave it alone for a while and it blows through its spout. Its power, Grapple: hook onto whatever you aim at and shoot off towards it. Yours forever: you start every voyage with it.
```

### Purple Sword (799 Robux)

```
Purple Sword
```

```
It used to be the lightning rod on the old lighthouse. After enough storms, the steel turned violet and broke into seven pieces, and the last bolt still holds them together. The last hit of its combo jumps from foe to foe. Its power, Violet Moon: a giant moon rises behind you, you cut it in half, and the slice flies off through everyone it meets. Yours forever: you start every voyage with it.
```

## Auras

Categoría: `Auras`. A **399 Robux** las cuatro grandes, que así caben en el paquete de 400, y a **599** las [sutiles](#auras-sutiles).

**Descripciones nuevas, por poner:** las de las cuatro auras y la de la Espada morada son de R114 (propuesta). En Roblox siguen las de antes, que ya no cuentan bien lo que se ve: hablan de un faro del tamaño de un gato y de cuatro tentáculos. Se cambian en la misma página que el icono, sin publicar el juego.

### Night Watch (399 Robux)

```
Night Watch
```

```
An aura with a whole lighthouse, rock included, floating behind your shoulder. Its beams sweep the ground and catch whatever prowls at night: a whale, a galleon, a school of fish. It does your guard duty for you. Looks only: it won't make you stronger.
```

### Kraken's Hug (399 Robux)

```
Kraken's Hug
```

```
An aura with a kraken under your feet. His arms rise out of the ink and follow you when you run. Stand still for a while and he pops up behind you for a hug. He always wants a hug. Looks only: it won't make you stronger.
```

### Pocket Storm (399 Robux)

```
Pocket Storm
```

```
An aura with bad weather, travel size: clouds at your knees, a thundercloud overhead and lightning in between. It only rains on your shoes. Stand still for a while and something big shows up in there. Looks only: it won't make you stronger.
```

### Treasure Tide (399 Robux)

```
Treasure Tide
```

```
An aura with a treasure chest that can't keep its gold in. Coins and jewels pour out, circle you and break like a wave. Stand still for a while and it all shoots up like a fountain. Loose change from a galleon that won't be needing it. Looks only: it won't make you stronger.
```

## Auras sutiles

Son las cuatro de R116. A **599 Robux** cada una. Su categoría también es `Auras`.

### Deep End (599 Robux)

```
Deep End
```

```
An aura from the deepest part of the sea: a violet glow that hugs your body, with thin needles of light and shadow rising off it. Stand still for a while and the whole thing surges. Looks only: it won't make you stronger.
```

### St. Elmo's Fire (599 Robux)

```
St. Elmo's Fire
```

```
An aura of cold blue fire, the kind sailors used to see on their masts before a storm. One flame on your head, two on your shoulders, and sparks that crawl all over you. Stand still for a while and the flames grow. Looks only: it won't make you stronger.
```

### Golden Hour (599 Robux)

```
Golden Hour
```

```
An aura with the best light of the day, all day long: gold dust, two threads of light circling you and a thin ring behind your head. Stand still for a while and the sun comes up behind you. Looks only: it won't make you stronger.
```

### Black Flag (599 Robux)

```
Black Flag
```

```
An aura of black smoke with a burning red edge. Run, and it trails behind you like a flag. Stand still for a while and two red eyes open above your head. Looks only: it won't make you stronger.
```

## Skins

Categoría: `Skins`. A **199 Robux** cada una: así caben en el paquete de 240. Una skin no trae el arma, y su descripción lo dice.

### Rubber Duck (199 Robux)

```
Rubber Duck
```

```
A skin for the Seagull. Captain's hat, life ring and zero respect. Looks only: same damage, and the Seagull isn't included.
```

### Pocket Cannon (199 Robux)

```
Pocket Cannon
```

```
A skin for Spark, the revolver everyone starts with. A cannon off a ship in a bottle, and the fuse is always lit. Looks only: same damage.
```

### Squeezebox (199 Robux)

```
Squeezebox
```

```
A skin for the Breakwater. It's an accordion: every shot is a note, and none of them in tune. Looks only: same damage, and the Breakwater isn't included.
```

### Lobster Roll (199 Robux)

```
Lobster Roll
```

```
A skin for the AK-47. You ordered it without the bands on the claws. Looks only: same damage, and the AK-47 isn't included.
```

### Swordfish (199 Robux)

```
Swordfish
```

```
A skin for the Rifle. The rifle is the fish, and he takes his monocle very seriously. Looks only: same damage, and the Rifle isn't included.
```

### Hammerhead (199 Robux)

```
Hammerhead
```

```
A skin for the Axe. Technically, an axe. The shark disagrees. Looks only: same damage, and the Axe isn't included.
```
