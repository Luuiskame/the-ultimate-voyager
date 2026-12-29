"""Los números del top 10, para llevarlos ardiendo sobre la cabeza: chapa de hierro forjado sobre una brasa. Un número de alto, 1,6 studs.
Los pone y los mueve client/View/RankView.luau. El frente mira a -Z."""
from solidos import *

TRAZOS = {
    '0': [[(0, .64), (.36, .4), (.36, -.4), (0, -.64), (-.36, -.4), (-.36, .4), (0, .64)]],
    '1': [[(-.3, .34), (.04, .62), (.04, -.64)], [(-.3, -.62), (.38, -.62)]],
    '2': [[(-.38, .3), (-.14, .6), (.26, .54), (.36, .2), (-.24, -.46)], [(-.4, -.6), (.42, -.6)]],
    '3': [[(-.36, .58), (.36, .58), (.02, .08), (.36, -.2), (.22, -.58), (-.38, -.58)]],
    '4': [[(.2, -.7), (.2, .66), (-.4, -.2), (.48, -.2)]],
    '5': [[(.38, .58), (-.28, .58), (-.3, .06), (.2, .08), (.38, -.24), (.16, -.58), (-.38, -.58)]],
    '6': [[(.3, .6), (-.12, .44), (-.36, -.06), (-.3, -.48), (0, -.62), (.32, -.48), (.34, -.14), (.06, .04), (-.3, -.1)]],
    '7': [[(-.4, .58), (.38, .58), (-.1, -.7)]],
    '8': [[(0, .62), (.29, .46), (.27, .2), (0, .04), (-.27, .2), (-.29, .46), (0, .62)], [(0, .04), (.36, -.14), (.36, -.46), (0, -.64), (-.36, -.46), (-.36, -.14), (0, .04)]],
    '9': [[(-.3, -.6), (.12, -.44), (.36, .06), (.3, .48), (0, .62), (-.32, .48), (-.34, .14), (-.06, -.04), (.3, .1)]],
}


def trazo(m, linea, ancho, fondo, z, mat, col, crece=0):
    pts = [V(-x, y, z) for x, y in linea]  # se lee desde -Z: la derecha de quien mira es -X
    if (pts[0] - pts[-1]).length > .01:
        pts[0] = pts[0] + (pts[0] - pts[1]).normalized() * (ancho * .3 + crece); pts[-1] = pts[-1] + (pts[-1] - pts[-2]).normalized() * (ancho * .3 + crece)
        m.cadena(pts, [(ancho, fondo)] * len(pts), mat, col, (0, 0, 1), .04 if mat == METAL else 0)
    else:  # cerrado: las puntas casan como un vértice más
        p = pts[:-1]; n = len(p)
        for i in range(n):
            lado = []
            for k in (i, i + 1):
                q, a, b = p[k % n], p[(k - 1) % n], p[(k + 1) % n]; F = marco((b - q).normalized() + (q - a).normalized(), (0, 0, 1)); w, h = ancho / 2, fondo / 2; c = .04 if mat == METAL else 0
                lado += [q + F @ V(sx * x, sy * y, 0) for sx in (-1, 1) for sy in (-1, 1) for x, y in (((w - c, h), (w, h - c)) if c else ((w, h),))]
            m.solido(lado, mat, col, marco(p[(i + 1) % n] - p[i], (0, 0, 1)))


for cifra, lineas in TRAZOS.items():
    m = Modelo('Numeros', cifra)
    for l in lineas:
        trazo(m, l, .29, .26, 0, METAL, 'C8A050'); m.en('Brasa'); trazo(m, l, .5, .1, .12, NEON, 'n_brasa', .08); m.en()

# La lengua de fuego que asoma por detrás: los tres colores de la hoguera del lobby. El juego pone varias, de tamaños distintos.
m = Modelo('Numeros', 'llama')
m.cadena([(0, 0, 0), (.05, .3, 0), (-.05, .7, 0), (.12, 1.12, 0), (.02, 1.52, 0)], [.24, .37, .3, .16, .012], NEON, ['B07020', 'A8500E', '9A3410', '9A3410'], (0, 0, 1), n=6, aplasta=.62)
m.cadena([(.2, .2, 0), (.33, .5, 0), (.29, .84, 0)], [.15, .13, .01], NEON, ['A8500E', '9A3410'], (0, 0, 1), n=5, aplasta=.7)
