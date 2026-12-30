"""Lo que dibujan los golpes, no las armas: lo pone y lo mueve client/View/Moon.luau. Mide 1 de radio; lo agranda el código."""
from solidos import *


def luna():
    """La luna violeta, en dos mitades: la espada la corta por el medio. El corte es el plano XZ; por dentro, brilla más."""
    m = Modelo('Golpes', 'luna'); a = m.azar; n = 18
    for nombre, sg in (('MitadA', 1), ('MitadB', -1)):
        m.en(nombre, 0, 0, 0); pts = []
        for b in (0, 22, 44, 64, 80):
            r, y = math.cos(math.radians(b)), math.sin(math.radians(b)); pts += [(math.cos((i + .5) / n * 2 * PI) * r, sg * y, math.sin((i + .5) / n * 2 * PI) * r) for i in range(n)]
        m.solido(pts, NEON, '7A309C'); m.tubo((0, sg * .004, 0), (0, sg * -.014, 0), .985, .985, NEON, 'B474CC', n)
        # Cráteres: por delante y por detrás, que es por donde se la mira
        for cara in (-1, 1):
            for _ in range(5):
                u, v, q = a.uniform(-.72, .72), a.uniform(.12, .74), a.uniform(.07, .19); d = V(u, sg * v, cara * math.sqrt(max(1 - u * u - v * v, .05))).normalized()
                if abs(d.y) < q * 1.15: continue
                m.tubo(d * .95, d * 1.004, q, q * .86, NEON, '561F72', 9)



def fenix():
    """El Fénix de la espada de fuego: 8 de radio, mira a -Z. Cada ala son dos huesos, y las plumas se montan unas sobre otras."""
    m = Modelo('Golpes', 'fenix'); ROJO, NARANJA, ORO, CLARO = '8E2206', 'B4480C', 'C07C1E', 'D8B45A'
    def pluma(o, ang, largo, ancho, col, y=0., cae=0., g=.16):
        """Tumbada: sale de `o` (x, z) hacia atrás (0) o hacia fuera (90 grados). `cae`: lo que baja la punta."""
        t = math.radians(ang); d, q = V(math.sin(t), 0, math.cos(t)), V(math.cos(t), 0, -math.sin(t)); o = V(o[0], y, o[1]); pts = []
        for u, v in ((0, .2), (.34, .46), (.66, .5), (.88, .26)): pts += [o + d * (u * largo) + q * (v * k * ancho) + V(0, -cae * u * u + s * g / 2, 0) for k in (-1, 1) for s in (-1, 1)]
        pts += [o + d * largo + V(0, -cae + s * .02, 0) for s in (-1, 1)]; m.solido(pts, NEON, col, marco(d))
    # Cuerpo, cuello y cabeza de rapaz
    m.torno((0, 0, 2.5), (0, .1, -2.0), [(0, .3), (.28, .78), (.62, .95), (1, .56)], NEON, NARANJA, 8, .84)
    m.torno((0, -.18, 1.6), (0, -.12, -1.9), [(0, .3), (.4, .72), (1, .46)], NEON, ORO, 8, .9)
    m.cadena([(0, .05, -1.8), (0, .5, -2.7), (0, .8, -3.4)], [.56, .42, .46], NEON, ORO, n=8)
    m.solido([(x * .42, y, z) for x in (-1, 1) for y, z in ((.42, -3.3), (1.12, -3.3), (.56, -4.0), (1.04, -3.9))] + [(x * .2, y, -4.2) for x in (-1, 1) for y in (.6, .94)], NEON, CLARO)
    m.solido([(x * .19, y, -4.12) for x in (-1, 1) for y in (.58, .9)] + [(x * .11, y, -4.6) for x in (-1, 1) for y in (.5, .84)] + [(x * .02, .22, -4.95) for x in (-1, 1)], NEON, ROJO)
    for x in (-1, 1): m.solido([(x * .4, y, z) for y, z in ((.84, -3.66), (.98, -3.52), (.8, -3.4))] + [(x * .47, y, z) for y, z in ((.86, -3.64), (.95, -3.54), (.82, -3.46))], LISO, '1C1014')
    m.en('Cresta', 0, 1.1, -3.4)
    for k, (h, z) in enumerate(((1.5, 1.2), (1.2, 1.7), (.8, 1.9))): m.solido([(x * .09, 1.02 - k * .16, -3.75 + k * .3 + v) for x in (-1, 1) for v in (0, .42)] + [(x * .07, 1.02 + h * .5, -3.4 + k * .3 + z * .3) for x in (-1, 1)] + [(x * .015, 1.02 + h, -3.5 + z) for x in (-1, 1)], NEON, (NARANJA, ROJO, NARANJA)[k])
    # Alas: brazo y mano. Abajo, las plumas largas; encima, dos filas de cobijas; delante, el hueso claro
    for lado, sg in (('I', -1), ('D', 1)):
        m.en('Brazo' + lado, sg * .6, .3, -.9)
        m.barra((sg * .5, .34, -1.1), (sg * 3.9, .34, -1.9), (.5, .7), (.4, .56), NEON, CLARO, bisel=.12)
        for k in range(5): pluma((sg * (.7 + k * .76), -.7 - k * .16), sg * (4 + k * 5), 3.5 + k * .3, 1.15, (ROJO, NARANJA)[k % 2], .16 + .05 * (k % 2), .3)
        for k in range(4): pluma((sg * (.9 + k * .86), -1.0 - k * .18), sg * (6 + k * 6), 1.9 + k * .1, 1.2, (ORO, NARANJA)[k % 2], .3 + .04 * (k % 2), .1)
        m.en('Mano' + lado, sg * 3.9, .34, -1.9)
        m.barra((sg * 3.8, .34, -1.9), (sg * 6.3, .3, -1.5), (.42, .58), (.16, .24), NEON, CLARO, bisel=.08)
        for k in range(6): pluma((sg * (3.9 + k * .42), -1.7 + k * .02), sg * (24 + k * 11.5), 4.5 - abs(k - 2.6) * .22, 1.02 - k * .05, (NARANJA, ROJO)[k % 2], .16 + .05 * (k % 2), .35)
        for k in range(4): pluma((sg * (3.9 + k * .56), -1.75 + k * .04), sg * (28 + k * 15), 2.0 - k * .16, .95, (ORO, NARANJA)[k % 2], .3 + .04 * (k % 2), .1)
    # Cola: tres plumas largas con su ojo, y dos cortas
    for nombre, x, ang, largo in (('Cola1', -.3, -16, 5.4), ('Cola2', 0, 0, 6.6), ('Cola3', .3, 16, 5.4)):
        m.en(nombre, x, .05, 2.2); t = math.radians(ang); pluma((x, 2.0), ang, largo, .95, ROJO, .02, .5, .14)
        pluma((x, 2.0), ang, largo * .52, .5, ORO, .12, .1, .12); u = largo * .74; c = V(x + math.sin(t) * u, .02 - .5 * .55 + .1, 2.0 + math.cos(t) * u); m.solido([c + V(a, h, b) for a, b in ((-.3, 0), (.3, 0), (0, .5), (0, -.5)) for h in (-.04, .06)], NEON, CLARO)
    m.en(); m.punto('PuntaI', -7.9, .1, .1); m.punto('PuntaD', 7.9, .1, .1); m.punto('PuntaCola', 0, -.4, 8.4)


luna(); fenix()
