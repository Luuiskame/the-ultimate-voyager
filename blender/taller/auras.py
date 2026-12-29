"""Lo que da vueltas alrededor de quien lleva un aura. Piezas pequeñas y pocas: las repite, las mueve y les pone partículas
client/View/AuraView.luau. El origen es el centro de cada pieza."""
from solidos import *


def barquito():
    """Paper Boat: un barquito de papel de periódico."""
    m = Modelo('Auras', 'barquito'); p = 'papel'
    for lado in (-1, 1): m.solido([(lado * x, y, z) for x, y, z in ((0, .0, -.5), (0, .0, .5), (.0, .1, 0), (.3, .34, .16), (.3, .34, -.16), (.05, .46, .92), (.05, .46, -.92), (.24, .3, .3), (.24, .3, -.3), (.0, .06, .3))], LISO, p if lado > 0 else 'cal')
    for lado in (-1, 1): m.solido([(lado * x, y, z) for x, y, z in ((0, .16, -.42), (0, .16, .42), (.02, 1.02, 0), (0, 1.02, 0.02), (.1, .16, 0))], LISO, p if lado < 0 else 'cal')
    m.solido([(-.02, 1.0, 0), (.02, 1.0, 0), (-.02, 1.34, .0), (.02, 1.34, .0), (-.02, 1.2, .36), (.02, 1.2, .36)], LISO, 'vino')


def polilla():
    """Moth Club: van a la luz, y esa noche la luz eres tú."""
    m = Modelo('Auras', 'polilla'); m.torno((0, 0, -.2), (0, 0, .26), [(0, .05), (.3, .09), (1, .03)], TELA, 'cuerda2', 6)
    for lado in (-1, 1): m.cadena([(lado * .02, .03, -.18), (lado * .1, .12, -.32)], [.014, .01], LISO, 'cuerda2', n=4)
    for nombre, lado in (('AlaI', -1), ('AlaD', 1)):
        m.en(nombre, lado * .04, .02, 0); m.solido([(lado * x, .02 + y, z) for y in (-.012, .012) for x, z in ((.04, -.1), (.42, -.34), (.56, -.2), (.4, .06), (.04, .08))], LISO, 'papel'); m.solido([(lado * x, .02 + y, z) for y in (-.012, .012) for x, z in ((.04, .04), (.36, .04), (.34, .32), (.14, .3))], LISO, 'cuerda'); m.tubo((lado * .34, -.0, -.14), (lado * .34, .045, -.14), .07, .07, LISO, 'vino', 6)


def cadena():
    """Davy's Chain: la cadena de un ancla que ya no está. Se enrosca sola."""
    m = Modelo('Auras', 'cadena'); n = 16; r = 2.1
    for i in range(n):
        t = i / n * 2 * PI; M = T(math.cos(t) * r, math.sin(t * 2) * .16, math.sin(t) * r) @ R(0, -t, 0) @ R(PI / 2 * (i % 2) + .3, 0, 0)
        m.aro(M @ Matrix.Diagonal((1, 1, 1, 1)) @ R(0, PI / 2, 0) @ Matrix.Diagonal((1.55, 1, 1, 1)), .24, .11, .11, METAL, 'hierro2' if i % 2 else 'hierro', 6)


def ancora():
    """La que cuelga de la cadena."""
    m = Modelo('Auras', 'ancora'); m.tubo((0, .5, 0), (0, -.5, 0), .06, .08, METAL, 'hierro', 6); m.barra((-.3, .3, 0), (.3, .3, 0), (.09, .09), None, METAL, 'laton', (0, 0, 1)); m.aro(T(0, .6, 0), .12, .06, .06, METAL, 'hierro2', 6)
    for lado in (-1, 1): m.cadena([(0, -.52, 0), (lado * .3, -.44, 0), (lado * .48, -.14, 0)], [(.16, .14), (.14, .12), (.08, .08)], METAL, 'hierro', (0, 0, 1)); m.solido([(lado * .34, -.2, -.05), (lado * .34, -.2, .05), (lado * .6, -.2, -.05), (lado * .6, -.2, .05), (lado * .52, .1, 0)], METAL, 'hierro2')


def farolillo():
    """Night Watch: la linterna de un faro en miniatura. Hace su guardia aunque tú no hagas la tuya."""
    m = Modelo('Auras', 'farolillo'); m.torno((0, -.62, 0), (0, -.3, 0), [(0, .2), (.4, .34), (1, .4)], LISO, 'cal', 8); m.tubo((0, -.34, 0), (0, -.24, 0), .46, .46, METAL, 'hierro', 8)
    for i in range(4): t = (i + .5) / 4 * 2 * PI; m.barra((math.cos(t) * .3, -.26, math.sin(t) * .3), (math.cos(t) * .3, .3, math.sin(t) * .3), (.05, .05), None, METAL, 'hierro', (1, 0, 0))
    m.torno((0, .28, 0), (0, .8, 0), [(0, .46), (.14, .44), (.75, .12), (1, .05)], METAL, 'vino', 8); m.bola((0, .84, 0), .08, METAL, 'laton', 6)
    m.en('Luz', 0, 0, 0); m.tubo((0, -.24, 0), (0, .28, 0), .19, .19, NEON, 'n_ambar', 6); m.barra((0, .02, -.3), (0, .02, .3), (.22, .22), None, NEON, 'n_ambar')


def tentaculo():
    """Kraken's Hug: solo quiere un abrazo. Cinco tramos, de la base a la punta."""
    m = Modelo('Auras', 'tentaculo'); r = [.34, .29, .24, .18, .12, .035]; y = 0
    for i in range(5):
        m.en(f'Tramo{i + 1}', 0, y, 0); alto = .62 - i * .05; m.tubo((0, y - .04, 0), (0, y + alto, 0), r[i], r[i + 1], LISO, 'vino' if i % 2 else '7A2F3C', 7)
        for k in (.28, .72):
            if i < 4: q = r[i] + (r[i + 1] - r[i]) * k; m.tubo((0, y + alto * k, -q * .8), (0, y + alto * k, -q * 1.12), q * .42, q * .34, LISO, 'cal', 6)
        y += alto


def nubes():
    """Pocket Storm: un temporal de andar por casa, que solo llueve sobre los zapatos."""
    m = Modelo('Auras', 'nubes'); a = m.azar; n = 11
    for i in range(n):
        t = i / n * 2 * PI; rr = 2.15 + a.uniform(-.12, .12); q = a.uniform(.56, .7) if i % 3 else a.uniform(.74, .86)
        m.bola((math.cos(t) * rr, a.uniform(-.08, .1), math.sin(t) * rr), q, LISO, ('4A5668', '3C4758', '59667A')[i % 3], 7, (1, .72, 1), R(0, a.uniform(0, 1), a.uniform(-.2, .2)))
    r = Modelo('Auras', 'rayo'); z = [(0, .0), (.22, -.55), (-.06, -.62), (.2, -1.25), (-.02, -1.3), (.06, -2.0)]
    for (x0, y0), (x1, y1), g0, g1 in zip(z, z[1:], (.2, .17, .16, .13, .11), (.17, .16, .13, .11, .02)): r.barra((x0, y0, 0), (x1, y1, 0), (g0, .07), (g1, .05), NEON, 'n_ambar', (0, 0, 1))


def tesoro():
    """Treasure Tide: calderilla de un galeón que da vueltas como una ola."""
    m = Modelo('Auras', 'moneda'); m.tubo((-.05, 0, 0), (.05, 0, 0), .3, .3, METAL, 'mostaza', 10); m.tubo((-.075, 0, 0), (.075, 0, 0), .22, .22, METAL, 'laton', 10); m.barra((0, -.13, 0), (0, .13, 0), (.19, .07), None, METAL, 'mostaza', (1, 0, 0)); m.barra((0, .03, -.1), (0, .03, .1), (.19, .06), None, METAL, 'mostaza')
    for nombre, c in (('rubi', 'vino'), ('esmeralda', 'teal')): g = Modelo('Auras', nombre); g.torno((0, -.34, 0), (0, .24, 0), [(0, .02), (.62, .3), (.8, .28), (1, .17)], LISO, c, 6); g.torno((0, .04, 0), (0, .1, 0), [(0, .31), (1, .31)], METAL, 'laton', 6)


def maniqui():
    """Mopsy, la fregona de la tienda: enseña las auras sin quejarse. Va del revés, metida en su cubo. El origen es el suelo."""
    m = Modelo('Auras', 'maniqui')
    m.torno((0, 0, 0), (0, 1.05, 0), [(0, .6), (1, .8)], METAL, 'pizarra', 10); m.tubo((0, .3, 0), (0, .4, 0), .7, .72, METAL, 'hierro', 10); m.tubo((0, .98, 0), (0, 1.1, 0), .86, .86, METAL, 'hierro', 10); m.tubo((0, 1.04, 0), (0, 1.13, 0), .74, .74, LISO, 'teal2', 10)
    m.tubo((0, .9, 0), (0, 4.3, 0), .1, .1, MADERA, 'clara', 6); m.barra((-1.3, 3.3, 0), (1.3, 3.36, 0), (.17, .17), None, MADERA, 'madera', (0, 0, 1))
    # El jersey, a rayas, y las manoplas
    for i in range(5): y = 1.95 + i * .34; w = 1.02 + i * .07; m.caja(T(0, y, 0), (w, .345, .56), LISO, 'marino' if i % 2 else 'cal', .06, (1.05, 1))
    for lado in (-1, 1):
        for i, c in enumerate(('cal', 'marino')): m.tubo((lado * (.58 + i * .26), 3.31, 0), (lado * (.85 + i * .26), 3.32, 0), .25 - i * .02, .23 - i * .02, LISO, c, 7)
        m.bola((lado * 1.32, 3.33, 0), .24, CUERO, 'mostaza', 7, (1.15, .9, .8)); m.bola((lado * 1.22, 3.53, -.02), .1, CUERO, 'mostaza', 5, (1, 1.5, 1))
    m.torno((0, 3.5, 0), (0, 3.82, 0), [(0, .46), (.5, .4), (1, .26)], LISO, 'vino', 8); m.solido([(-.12, 3.66, -.36), (.12, 3.66, -.36), (0, 3.6, -.46), (-.3, 3.12, -.38), (.02, 3.2, -.4), (-.1, 3.3, -.33)], LISO, 'vino')
    # La cara: dos botones y una costura. Y el pelo, que para eso es una fregona
    m.bola((0, 4.24, 0), .5, LISO, 'papel', 9, (1, 1, .92))
    for lado, g in ((-1, .1), (1, .085)): m.tubo((lado * .18, 4.3, -.42), (lado * .18, 4.3, -.5), g, g, LISO, 'negro', 7)
    m.cadena([(-.16, 4.08, -.455), (0, 4.03, -.485), (.17, 4.1, -.455)], [.022, .022, .022], LISO, 'vino', n=4)
    m.tubo((0, 4.62, 0), (0, 4.8, 0), .3, .22, METAL, 'hierro', 8)
    for i in range(13):
        t = (i / 12 * 1.5 - .25) * PI; q = m.azar.uniform(.94, 1.08); x, z = math.cos(t), math.sin(t); largo = m.azar.uniform(3.72, 3.95)
        m.cadena([(x * .1, 4.86, z * .1), (x * .46 * q, 4.78, z * .46 * q), (x * .64 * q, 4.4, z * .62 * q), (x * .68 * q, largo, z * .66 * q)], [.12, .15, .14, .09], LISO, 'cal' if i % 3 else 'cuerda', n=5)


for hacer in (barquito, polilla, cadena, ancora, farolillo, tentaculo, nubes, tesoro, maniqui): hacer()
