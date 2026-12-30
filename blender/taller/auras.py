"""Lo que rodea a quien lleva un aura. El juego repite las piezas, las mueve y les pone haces, luces y partículas: client/View/Auras.
Miden lo mismo que en el juego (1 = 1 stud). Una persona mide unos 5."""
from solidos import *


def circulo(n, giro=0.):
    """n puntos de una vuelta: (coseno, seno, ángulo)."""
    return [(math.cos(t), math.sin(t), t) for t in ((i / n + giro) * 2 * PI for i in range(n))]


# --- Paper Fleet -----------------------------------------------------------------------------------------------------
def flota():
    """Paper Fleet: un teatrillo de papel. Dos corros de olas recortadas, barquitos de periódico y una ballena que salta."""
    m = Modelo('Auras', 'barquito'); p = 'papel'
    for lado in (-1, 1): m.solido([(lado * x, y, z) for x, y, z in ((0, .0, -.5), (0, .0, .5), (.0, .1, 0), (.3, .34, .16), (.3, .34, -.16), (.05, .46, .92), (.05, .46, -.92), (.24, .3, .3), (.24, .3, -.3), (.0, .06, .3))], LISO, p if lado > 0 else 'cal')
    for lado in (-1, 1): m.solido([(lado * x, y, z) for x, y, z in ((0, .16, -.42), (0, .16, .42), (.02, 1.02, 0), (0, 1.02, 0.02), (.1, .16, 0))], LISO, p if lado < 0 else 'cal')
    m.solido([(-.02, 1.0, 0), (.02, 1.0, 0), (-.02, 1.34, .0), (.02, 1.34, .0), (-.02, 1.2, .36), (.02, 1.2, .36)], LISO, 'vino')
    # Olas de cartón: la falda, la cresta que se enrosca hacia delante y el filo de espuma
    m = Modelo('Auras', 'olas'); n = 11; r = 2.75
    for i, (x, z, t) in enumerate(circulo(n)):
        M = T(x * r, 0, z * r) @ R(0, -t, 0); a = 1 + .16 * math.sin(i * 2.4); w = PI * r / n * 1.12; c = ('teal', '35686E', '447F82')[i % 3]
        m.solido([M @ V(g, y * a, q * w) for g in (-.035, .035) for y, q in ((-.3, -1), (-.3, 1), (.1, 1), (.62, .1), (.7, -.28), (.24, -.86))], LISO, c, M)
        m.solido([M @ V(g, y * a, q * w) for g in (-.035, .035) for y, q in ((.5, -.1), (.7, -.28), (.62, -.72), (.4, -.92), (.36, -.6))], LISO, c, M)
        m.solido([M @ V(g, y * a, q * w) for g in (-.055, .055) for y, q in ((.64, .1), (.8, -.3), (.66, -.3), (.56, .06))], LISO, 'papel', M)
        m.solido([M @ V(g, y * a, q * w) for g in (-.055, .055) for y, q in ((.8, -.3), (.72, -.74), (.6, -.72), (.66, -.3))], LISO, 'papel', M)
    # La ballena: papel doblado, con su chorro
    m = Modelo('Auras', 'ballena')
    for lado in (-1, 1):
        m.solido([(lado * x, y, z) for x, y, z in ((0, .62, -1.0), (0, .72, -.2), (0, .34, 1.1), (.46, .1, -1.1), (.52, .1, -.2), (.12, .16, 1.1), (0, .1, -1.34), (0, .06, 1.1))], LISO, '35566E' if lado > 0 else '2F4C63')
        m.solido([(lado * x, y, z) for x, y, z in ((0, .1, -1.34), (.46, .1, -1.1), (.52, .1, -.2), (.12, .16, 1.1), (0, -.36, -.8), (0, -.3, .1), (0, .06, 1.1))], LISO, 'papel' if lado > 0 else 'cal')
        m.solido([(lado * x, y, z) for x, y, z in ((.44, .0, -.6), (.44, .06, -.2), (1.06, -.3, .16), (1.0, -.34, .06), (.44, -.04, -.4))], LISO, '2F4C63')
        m.tubo((lado * .4, .24, -.86), (lado * .47, .24, -.88), .075, .06, LISO, 'negro', 6)
        m.solido([(lado * x, y, z) for x, y, z in ((0, .7, -.52), (.05, .7, -.5), (.02, 1.16, -.46), (.42, 1.34, -.4), (.36, 1.44, -.42), (.0, 1.3, -.46))], LISO, 'papel')
    m.en('Cola', 0, .2, 1.05); m.solido([(x, y, z) for x, y, z in ((-.1, .32, 1.0), (.1, .32, 1.0), (0, .06, 1.0), (-.06, .5, 1.6), (.06, .5, 1.6), (0, .38, 1.62))], LISO, '35566E')
    for lado in (-1, 1): m.solido([(lado * x, y, z) for x, y, z in ((0, .44, 1.5), (0, .52, 1.52), (0, .5, 1.72), (.62, .72, 2.02), (.6, .66, 1.76), (.3, .5, 1.5))], LISO, '2F4C63' if lado > 0 else '35566E')


# --- Moth Club -------------------------------------------------------------------------------------------------------
def polilla():
    """Moth Club: van a la luz, y esa noche la luz eres tú. Alas anchas, con sus ojos pintados."""
    m = Modelo('Auras', 'polilla'); m.torno((0, 0, -.24), (0, 0, .3), [(0, .08), (.3, .13), (1, .03)], TELA, 'cuerda2', 5)
    for lado in (-1, 1): m.barra((lado * .02, .03, -.2), (lado * .19, .15, -.46), (.03, .03), (.012, .012), LISO, 'cuerda2')
    for nombre, lado in (('AlaI', -1), ('AlaD', 1)):
        m.en(nombre, lado * .05, .02, 0)
        m.solido([(lado * x, .02 + y, z) for y in (-.012, .012) for x, z in ((.05, -.14), (.46, -.46), (.74, -.42), (.66, -.12), (.42, .08), (.05, .08))], LISO, 'papel')
        m.solido([(lado * x, .015 + y, z) for y in (-.012, .012) for x, z in ((.05, .04), (.4, .06), (.46, .3), (.3, .5), (.14, .34))], LISO, 'cuerda')
        m.tubo((lado * .47, -.01, -.2), (lado * .47, .05, -.2), .12, .12, LISO, 'vino', 6)


# --- Davy's Chain ----------------------------------------------------------------------------------------------------
def cadena():
    """Davy's Chain: el ancla de un barco que ya no está, y su cadena, que se enrosca sola."""
    m = Modelo('Auras', 'eslabon')  # a lo largo de Z
    m.aro(T(0, 0, 0) @ R(0, PI / 2, 0) @ Matrix.Diagonal((1.5, 1, 1, 1)), .21, .12, .12, METAL, '8492A2', 6)
    m = Modelo('Auras', 'ancora')  # el origen es el arganeo, de donde tira la cadena; cuelga hacia -Y
    m.aro(T(0, 0, 0), .27, .11, .11, METAL, '7A8898', 8); m.tubo((0, -.22, 0), (0, -2.5, 0), .13, .2, METAL, '566474', 6); m.barra((0, -.18, 0), (0, -.44, 0), (.34, .34), None, METAL, 'laton', (0, 0, 1), .05)
    for lado in (-1, 1):
        m.barra((0, -.52, 0), (lado * .92, -.52, 0), (.24, .24), (.15, .15), MADERA, 'oscura', (0, 1, 0), .04); m.barra((lado * .84, -.52, 0), (lado * .98, -.52, 0), (.22, .22), None, METAL, 'laton', (0, 1, 0), .04)
        m.cadena([(0, -2.56, 0), (lado * .66, -2.42, 0), (lado * 1.12, -2.02, 0), (lado * 1.34, -1.46, 0)], [(.42, .36), (.36, .32), (.28, .26), (.16, .16)], METAL, '566474', (0, 0, 1), .07)
        M = T(lado * 1.28, -1.5, 0) @ R(0, 0, lado * -.42)
        m.solido([M @ V(*q) for q in ((-lado * .1, -.34, 0), (-lado * .1, .1, .32), (-lado * .1, .1, -.32), (lado * .05, .52, 0), (lado * .1, -.1, .18), (lado * .1, -.1, -.18), (-lado * .06, .46, .0))], METAL, '7A8898', M)
    m.bola((0, -2.6, 0), .3, METAL, 'laton', 6, (1, .8, 1)); m.vueltas((0, -.98, 0), (0, -1.4, 0), .19, 3, TELA, 'cuerda', 'cuerda2', ladeo=.1)
    for x, y, z, r in ((.5, -2.42, -.16, .11), (.66, -2.3, -.17, .08), (-.86, -2.16, -.15, .1), (.05, -1.9, -.18, .09)): m.tubo((x, y, z), (x, y, z - .12), r, r * .5, LISO, 'cal', 6)
    m.en('Alga', -.6, -.6, .02); m.cadena([(-.6, -.6, .02), (-.66, -.98, .06), (-.56, -1.36, .0), (-.64, -1.7, .05)], [(.2, .05), (.22, .05), (.16, .04), (.05, .03)], LISO, 'teal2', (0, 0, 1))


# --- Night Watch -----------------------------------------------------------------------------------------------------
def farolillo():
    """Night Watch: un faro entero, arrancado con su roca, que hace la guardia por ti. El origen es la lámpara."""
    m = Modelo('Auras', 'farolillo')
    m.torno((0, .46, 0), (0, 1.14, 0), [(0, .74), (.14, .7), (.8, .17), (1, .07)], METAL, 'vino', 8); m.tubo((0, .4, 0), (0, .5, 0), .64, .7, METAL, 'hierro', 8); m.bola((0, 1.22, 0), .12, METAL, 'laton', 6); m.tubo((0, 1.3, 0), (0, 1.62, 0), .035, .012, METAL, 'laton', 5)
    for x, z, t in circulo(6, 1 / 12): m.barra((x * .52, -.44, z * .52), (x * .52, .46, z * .52), (.075, .075), None, METAL, 'hierro', (1, 0, 0))
    m.torno((0, -.72, 0), (0, -.42, 0), [(0, .54), (.6, .9), (1, .92)], METAL, 'hierro', 10)
    for x, z, t in circulo(8): m.barra((x * .84, -.44, z * .84), (x * .84, -.1, z * .84), (.05, .05), None, METAL, 'hierro', (1, 0, 0))
    m.aro(T(0, -.1, 0) @ R(PI / 2, 0, 0), .84, .055, .055, METAL, 'laton', 8)
    for i, c in enumerate(('cal', 'vino', 'cal', 'vino')): y = -.7 - i * .5; r = .5 + i * .06; m.tubo((0, y, 0), (0, y - .5, 0), r, r + .06, LISO, c, 10)
    m.tubo((0, -2.68, 0), (0, -2.84, 0), .84, .88, LISO, 'piedra', 10)
    # La puerta mira adelante, y las ventanas suben por la escalera de caracol
    M = T(0, 0, 0); m.caja(T(0, -2.34, -.7), (.36, .62, .14), LISO, 'oscura', .05); m.caja(T(0, -2.7, -.94), (.5, .12, .3), LISO, 'piedra')
    for y, t, r in ((-1.92, 1.3, .66), (-1.42, 2.7, .6), (-1.0, 4.3, .55), (-1.36, .25, .6)): M = R(0, t, 0) @ T(0, y, -r); m.caja(M, (.2, .3, .1), NEON, 'n_ambar'); m.caja(M @ T(0, -.19, -.03), (.3, .06, .14), LISO, 'oscura')
    # La roca, con su embarcadero y su bote
    m.torno((0, -2.82, 0), (.12, -4.35, .06), [(0, 1.12), (.22, 1.2), (.62, .7), (1, .1)], PIZARRA, 'pizarra', 7)
    for x, y, z, r in ((.92, -2.86, .5, .4), (-.9, -2.9, .42, .46), (.5, -2.84, -.86, .3), (-.42, -3.5, .5, .42), (.66, -3.42, -.2, .36)): m.bola((x, y, z), r, PIZARRA, 'piedra' if r < .41 else 'pizarra2', 6, (1, .8, 1.1), R(r * 9, r * 20, 0))
    m.barra((-.3, -2.82, -.9), (-.3, -2.82, -1.56), (.44, .07), None, MADERA, 'clara'); m.tubo((-.46, -2.6, -1.46), (-.46, -3.1, -1.46), .05, .05, MADERA, 'oscura', 5); m.tubo((-.14, -2.6, -1.46), (-.14, -3.1, -1.46), .05, .05, MADERA, 'oscura', 5)
    m.en('Luz', 0, 0, 0); m.tubo((0, -.36, 0), (0, .38, 0), .3, .3, NEON, 'B07A34', 8)
    for lado in (-1, 1): m.tubo((0, .0, lado * .2), (0, .0, lado * .46), .2, .3, NEON, 'B07A34', 8)
    # Para las fichas, donde no se dibujan haces
    m = Modelo('Auras', 'haz'); m.tubo((0, 0, -.5), (0, -.9, -5.4), .2, 1.15, NEON, '6E4A20', 10)


def siluetas():
    """Lo que ronda de noche alrededor del faro: solo se ve cuando le da la luz. Nadan hacia -Z."""
    g = .08; c = 'n_ambar'
    m = Modelo('Auras', 'sombra1')  # la ballena
    m.placa([(-1.62, -.04), (-1.44, .3), (-.8, .52), (0, .46), (.8, .2), (1.05, .04), (.6, -.24), (-.3, -.46), (-1.1, -.42)], g, NEON, c); m.placa([(.7, .22), (1.0, -.02), (1.62, .34), (1.5, .48)], g, NEON, c)
    m.placa([(1.46, .4), (1.6, .3), (2.2, .74), (1.86, .86)], g, NEON, c); m.placa([(1.5, .46), (1.58, .28), (2.3, .16), (2.16, .4)], g, NEON, c); m.placa([(-.9, -.36), (-.4, -.4), (.16, -.98), (-.16, -.96)], g, NEON, c)
    m.placa([(-1.0, .66), (-.92, .66), (-.7, 1.1), (-.9, 1.14)], g, NEON, c); m.placa([(-1.12, .66), (-1.04, .66), (-1.2, 1.18), (-1.42, 1.08)], g, NEON, c)
    m = Modelo('Auras', 'sombra2')  # el galeón
    m.placa([(-1.35, .02), (-1.0, -.5), (.95, -.5), (1.2, .12), (1.2, .3), (.8, .0)], g, NEON, c); m.placa([(-1.25, .0), (-1.3, .06), (-1.95, .4), (-1.96, .34)], g, NEON, c)
    for z, h, w in ((-.72, 1.25, .34), (.02, 1.6, .42), (.78, 1.2, .3)):
        m.placa([(z - .03, -.05), (z + .03, -.05), (z + .03, h + .1), (z - .03, h + .1)], g, NEON, c)
        for y0, y1, k in ((.18, h * .56, 1), (h * .62, h, .72)): m.placa([(z - w * k - .1, y0), (z + w * k, y0), (z + w * k * .86, y1), (z - w * k * .86, y1), (z - w * k - .16, (y0 + y1) / 2)], g, NEON, c)
    m.placa([(.0, 1.7), (.06, 1.86), (.44, 1.78)], g, NEON, c)
    m = Modelo('Auras', 'sombra3')  # tres peces
    for z, y, k in ((-.8, .3, 1), (.3, -.2, .82), (.62, .62, .66)):
        m.placa([(z + a * k, y + b * k) for a, b in ((-.6, .0), (-.3, .24), (.1, .2), (.4, .02), (.1, -.18), (-.3, -.22))], g, NEON, c); m.placa([(z + a * k, y + b * k) for a, b in ((.32, .03), (.7, .26), (.6, .02), (.7, -.22))], g, NEON, c)


# --- Kraken's Hug ----------------------------------------------------------------------------------------------------
PIEL, PIEL2, VIENTRE = '7A2F3C', 'vino', 'A8505A'
def brazo(nombre, radios, altos, luz):
    """Un tentáculo que se dobla por tramos (Tramo1, Tramo2...). Las ventosas miran a -Z; con luz, brillan solas."""
    m = Modelo('Auras', nombre); y = 0; n = len(altos); juntas = [0]
    for a in altos: juntas.append(juntas[-1] + a)
    for i in range(n):
        y = juntas[i]; r0, r1, alto = radios[i], radios[i + 1], altos[i]; m.en(f'Tramo{i + 1}', 0, y, 0)
        m.tubo((0, y - r0 * .3, 0), (0, y + alto + r1 * .1, 0), r0, r1, LISO, PIEL if i % 2 else PIEL2, 8)
        m.solido([(x, q, z) for q, r in ((y - r0 * .1, r0), (y + alto, r1)) for x, z in ((-r * .62, -r * .8), (r * .62, -r * .8), (-r * .4, -r * 1.02), (r * .4, -r * 1.02))], LISO, VIENTRE)
        if i < n - 1:
            for k in (.26, .74):
                r = r0 + (r1 - r0) * k; q = y + alto * k
                if luz:
                    for lado in (-1, 1): m.tubo((lado * r * .36, q, -r * .9), (lado * r * .38, q, -r * 1.16), r * .34, r * .27, NEON, 'n_ventosa', 7)
                else: m.tubo((0, q, -r * .9), (0, q, -r * 1.16), r * .42, r * .34, LISO, 'cal', 6)


def kraken():
    """Kraken's Hug: solo quiere un abrazo. Los brazos y la cabeza, que se asoma por detrás a ver quién viene."""
    C.setdefault('n_ventosa', '1F7A62')
    brazo('tentaculo', [.36, .3, .24, .17, .035], [.74, .7, .64, .6], False)
    brazo('tentaculon', [.62, .56, .5, .43, .36, .28, .19, .04], [1.0, 1.0, .98, .94, .88, .8, .74], True)
    m = Modelo('Auras', 'kraken')  # el origen es el suelo; mira a -Z
    m.cadena([(0, -3.6, .1), (0, -1.8, .0), (0, -.4, -.05), (0, .7, -.05), (0, 1.5, .12), (0, 2.5, .5), (0, 3.4, 1.0), (0, 4.05, 1.55)], [1.35, 1.0, .92, 1.12, 1.34, 1.3, .86, .16], LISO, [PIEL, PIEL2, PIEL, PIEL2, PIEL, PIEL2, PIEL], (0, 0, 1), n=10)
    for lado in (-1, 1):
        m.bola((lado * .82, 1.1, -.72), .56, LISO, PIEL, 8); m.solido([(lado * x, y, z) for x, y, z in ((1.0, 2.5, .5), (1.24, 2.4, .7), (1.9, 3.1, 1.3), (1.7, 3.2, 1.4), (1.1, 3.1, .9), (1.2, 2.5, .9))], LISO, PIEL2)
        for y, z, r in ((2.0, -1.06, .17), (2.42, -.86, .12), (2.7, -.55, .15)): m.tubo((lado * .36 * (1 + y * .1), y, z + .12), (lado * .4 * (1 + y * .1), y, z - .04), r, r * .7, LISO, VIENTRE, 6)
        m.bola((lado * .86, 1.12, -.94), .44, NEON, 'n_ventosa', 9)
    # Lo que se le ve al correr es la espalda: una constelación que le baja por el lomo
    perfil = [(.7, -.05, 1.12), (1.5, .12, 1.34), (2.5, .5, 1.3), (3.4, 1.0, .86), (4.05, 1.55, .16)]  # altura, centro y radio de la cabeza
    for y, giro, r in ((1.0, 0, .11), (1.62, 0, .16), (2.3, 0, .2), (2.95, 0, .15), (3.42, 0, .1), (1.28, .55, .1), (1.95, .5, .16), (2.68, .5, .14), (3.2, .55, .09), (1.6, 1.05, .14), (2.35, 1.0, .11)):
        (y0, z0, r0), (y1, z1, r1) = next((b, c) for b, c in zip(perfil, perfil[1:]) if y <= c[0]); t = (y - y0) / (y1 - y0); ro = (r0 + (r1 - r0) * t) * .95
        for lado in ((-1, 1) if giro else (1,)): m.bola((lado * math.sin(giro) * ro, y, z0 + (z1 - z0) * t + math.cos(giro) * ro), r, NEON, 'n_ventosa', 5, (1, 1, .55), R(0, lado * giro, 0))
    m.en('Pupilas', 0, 1.12, -.94)
    for lado in (-1, 1): m.caja(T(lado * .88, 1.12, -1.36), (.5, .15, .1), LISO, 'negro', .05)
    m.en('Parpados', 0, 1.12, -.94)
    for lado in (-1, 1): c = V(lado * .86, 1.12, -.94); m.solido([c + V(math.cos(a) * math.cos(b) * .52, math.sin(b) * .52, math.sin(a) * math.cos(b) * .52) for a in [i / 9 * 2 * PI for i in range(9)] for b in (.0, .55, 1.1)], LISO, 'vino2')


# --- Pocket Storm ----------------------------------------------------------------------------------------------------
def tormenta():
    """Pocket Storm: un huracán de andar por casa. Dos capas que giran a distinto paso, con sus brazos en espiral."""
    # El tono va con la altura, como en una nube de verdad: panza oscura, lomo medio y cresta clara. A tonos sueltos parecen uvas
    BAJO, MEDIO, ALTO, CRESTA = '34385A', '565E86', '868FB4', 'BCC4DE'
    def nube(m, a, x, z, y, g, pisos, ancho=1.12, alza=1):
        """Un cúmulo: hasta cuatro bolas montadas una en otra, cada una más clara y más pequeña."""
        for i, (sube, k, plana, c) in enumerate(((0, 1, .62, BAJO), (.36, .84, .72, MEDIO), (.8, .6, .78, ALTO), (1.12, .4, .8, CRESTA))[:pisos]):
            q = .3 * g * (i > 0) * a.choice((-1, 1)); d = math.hypot(x, z) or 1  # se corren a los lados, no hacia dentro: si no, parecen pagodas
            m.bola((x - z / d * q, y + g * sube * alza, z + x / d * q), g * k, LISO, c, 8 if i < 2 else 7, (ancho, plana, ancho), R(0, a.uniform(0, 1), 0))
    m = Modelo('Auras', 'nubes'); m.suave = 62; a = m.azar  # a la altura de las rodillas: una corona de cúmulos con tres colas
    for i in range(10):
        t = i / 10 * 2 * PI; alto = .5 + .5 * math.cos(3 * t); nube(m, a, math.cos(t) * 2.62, math.sin(t) * 2.62, -.05, .84 + .22 * alto, 4 if alto > .9 else 3 if alto > .3 else 2, alza=.8)
    for b in range(3):
        for i in range(3):
            t = b * 2 * PI / 3 + .5 + i * .27; r = 3.36 + i * .3; q = .52 - i * .12; m.bola((math.cos(t) * r, -.12 + i * .03, math.sin(t) * r), q, LISO, (BAJO, MEDIO, ALTO)[i], 7, (1.2, .6, 1.2), R(0, a.uniform(0, 1), 0))
    m = Modelo('Auras', 'nubes2'); m.suave = 62; a = m.azar  # el nubarrón: la panza plana y un coliflor que sube
    m.bola((0, .0, 0), 1.9, LISO, BAJO, 9, (1.2, .42, 1.2))
    for i in range(8):
        t = i / 8 * 2 * PI; g = (1.08, .84, .98, .8)[i % 4]; nube(m, a, math.cos(t) * 2.05, math.sin(t) * 2.05, 0, g, 2, 1.14)
    for i in range(5): t = i / 5 * 2 * PI + .3; g = (.96, .8, .88)[i % 3]; m.bola((math.cos(t) * 1.2, .92 + .1 * (i % 2), math.sin(t) * 1.2), g, LISO, ALTO, 8, (1.05, .8, 1.05), R(0, a.uniform(0, 1), 0))
    m.bola((.15, 1.5, -.1), .95, LISO, CRESTA, 8, (1.1, .78, 1.1)); m.bola((-.72, 1.32, .5), .62, LISO, CRESTA, 7, (1.1, .8, 1.1)); m.bola((.9, 1.28, .5), .5, LISO, CRESTA, 7, (1.1, .8, 1.1))
    m = Modelo('Auras', 'bestia')  # lo que se ve en el relámpago: la sombra del Tragamares, de perfil y en el plano XY. Mira a -X
    N = '05060B'
    def sombra(pts, g=.09, col=N, mat=LISO): m.solido([(x, y, z) for z in (-g, g) for x, y in pts], mat, col)
    def colmillo(x, y, ancho, alto): sombra([(x, y), (x + ancho, y), (x + ancho * .42, y - alto)], .07)
    sombra([(-.5, -.9), (3.4, -2.2), (4.9, -2.2), (4.9, .6), (3.4, 1.9), (1.2, 2.7), (-.6, 2.4)]); sombra([(-3.9, .95), (-3.75, 1.9), (-2.3, 2.75), (.2, 2.95), (1.0, 2.6), (.9, .2), (-.8, .3)]); sombra([(-4.75, .3), (-4.55, 1.35), (-3.7, 2.0), (-3.0, 1.9), (-3.2, .85), (-4.2, .7)])
    for x, w, h in ((-4.35, .4, .82), (-3.6, .42, 1.12), (-2.85, .42, .92), (-2.1, .4, .78), (-1.4, .36, .6)): colmillo(x, 1.05 if x > -4 else .8, w, h)
    m.en('Quijada', .1, .1, 0); sombra([(.7, .5), (.75, -1.3), (-.6, -1.75), (-2.3, -1.6), (-2.3, -.85), (-.5, .0)]); sombra([(-2.1, -1.62), (-3.7, -1.32), (-4.25, -.6), (-3.7, -.62), (-2.1, -.86)])
    for x, y, w, h in ((-4.2, -.72, .34, -.8), (-3.35, -.72, .38, -1.0), (-2.5, -.95, .38, -.78), (-1.7, -.7, .34, -.6)): colmillo(x, y, w, h)
    m.en()
    for pts in ([(-1.0, 2.7), (-.45, 2.8), (-.1, 3.7), (-.45, 3.75)], [(-.45, 3.6), (-.1, 3.6), (.75, 4.35), (.5, 4.5)], [(.5, 4.3), (.78, 4.32), (1.75, 4.5)], [(-2.0, 2.65), (-1.6, 2.8), (-1.15, 3.5)]): sombra(pts, .07)
    for i, h in enumerate((1.2, 1.35, 1.1, .85, .6)): x = 1.1 + i * .78; y = 2.55 - i * .42; sombra([(x, y - .3), (x + .74, y - .55), (x + .85, y + h * .8)], .06)
    sombra([(2.3, 1.7), (2.55, 1.7), (3.35, 5.1), (3.2, 5.1)], .06); sombra([(2.1, 4.35), (2.14, 4.2), (4.0, 3.75), (4.02, 3.9)], .05); sombra([(2.25, 4.2), (3.85, 3.8), (3.5, 2.7), (2.65, 2.75)], .04)
    m.en('Ojo'); sombra([(-2.62, 1.5), (-2.5, 1.82), (-1.62, 2.1), (-1.72, 1.62)], .12, 'B06A1E', NEON); m.en()
    r = Modelo('Auras', 'rayo'); z = [(0, .1), (.3, -.6), (-.1, -.68), (.26, -1.4), (-.06, -1.46), (.06, -2.3)]
    for (x0, y0), (x1, y1), g0, g1 in zip(z, z[1:], (.24, .2, .18, .15, .12), (.2, .18, .15, .12, .02)): r.barra((x0, y0, 0), (x1, y1, 0), (g0, .09), (g1, .06), NEON, '5C86C8', (0, 0, 1))
    r.barra((.28, -.62, 0), (.74, -1.06, 0), (.12, .06), (.02, .03), NEON, '5C86C8', (0, 0, 1))


# --- Treasure Tide ---------------------------------------------------------------------------------------------------
def tesoro():
    """Treasure Tide: el cofre de un galeón, que no sabe estarse cerrado, y la marea que sale de él."""
    m = Modelo('Auras', 'moneda'); m.tubo((-.05, 0, 0), (.05, 0, 0), .3, .3, METAL, 'mostaza', 8); m.tubo((-.075, 0, 0), (.075, 0, 0), .19, .19, METAL, 'laton', 4)
    for nombre, c, c2 in (('rubi', '9A2C3C', 'vino'), ('esmeralda', '2F8A78', 'teal')): g = Modelo('Auras', nombre); g.torno((0, -.4, 0), (0, .04, 0), [(0, .02), (1, .36)], LISO, c, 6); g.torno((0, .04, 0), (0, .26, 0), [(0, .36), (1, .2)], LISO, c2, 6); g.torno((0, .0, 0), (0, .08, 0), [(0, .37), (1, .37)], METAL, 'laton', 6)
    g = Modelo('Auras', 'caliz'); g.torno((0, -.46, 0), (0, .46, 0), [(0, .28), (.08, .24), (.16, .07), (.42, .06), (.5, .13), (.56, .1), (.62, .24), (1, .32)], METAL, 'mostaza', 8); g.tubo((0, .43, 0), (0, .48, 0), .26, .26, LISO, 'vino', 8)
    for x, z, t in circulo(4): g.bola((x * .28, .26, z * .28), .07, LISO, 'teal', 5)
    # Puñados de monedas: con dos docenas ya corre un río, y cada uno es una sola pieza
    for nombre in ('punado1', 'punado2'):
        m = Modelo('Auras', nombre); a = m.azar
        for i in range(10):
            c = V(a.uniform(-.4, .4), a.uniform(-.2, .2), -.68 + 1.36 * i / 9); e = V(a.uniform(-.8, .8), 1, a.uniform(-.8, .8)).normalized() * .05; m.tubo(c - e, c + e, .28, .28, METAL, ('mostaza', 'laton', 'E2BC62')[i % 3], 7)
    m = Modelo('Auras', 'cofre')  # se abre hacia -Z; el origen, en el centro de abajo
    w = 1.9; f = 1.2; m.caja(T(0, .42, 0), (w, .84, f), MADERA, 'oscura', .05)
    for y in (.1, .74): m.caja(T(0, y, 0), (w + .08, .13, f + .08), METAL, 'laton')
    for x in (-.72, 0, .72): m.caja(T(x, .42, 0), (.16, .86, f + .1), METAL, 'laton')
    for lado in (-1, 1): m.aro(T(lado * (w / 2 + .1), .46, 0) @ R(0, PI / 2, 0), .17, .06, .06, METAL, 'hierro2', 6)
    m.bola((0, .8, 0), .84, METAL, 'mostaza', 9, (1.02, .42, .6)); a = m.azar
    for i in range(9): x, z = a.uniform(-.72, .72), a.uniform(-.42, .36); y = .98 + .2 * (1 - abs(x)) - abs(z) * .16; G = T(x, y, z) @ R(a.uniform(-.7, .7), a.uniform(0, 3), a.uniform(-.7, .7)); m.tubo(G @ V(0, -.04, 0), G @ V(0, .04, 0), .2, .2, METAL, 'laton' if i % 2 else 'mostaza', 8)
    m.en('Tapa', 0, .84, .58); curva = [(-.62, .86), (.6, .86), (.56, 1.14), (.34, 1.36), (0, 1.46), (-.36, 1.36), (-.58, 1.14)]
    m.placa(curva, w, MADERA, 'oscura'); ancha = [(z * 1.06, .86 + (y - .86) * 1.08) for z, y in curva]
    for x in (-.72, 0, .72): m.placa(ancha, .16, METAL, 'laton', x)
    m.placa([(-.56, .82), (-.72, .82), (-.72, 1.06), (-.56, 1.06)], .34, METAL, 'mostaza', 0, .03)


# --- Los emblemas del suelo, de luz: planos y con el norte en -Z ------------------------------------------------------
def sellos():
    def plano(m, puntos, g, col, mat=NEON): m.solido([(x, y, z) for y in (-g, g) for x, z in puntos], mat, col)
    def rumbo(a, r): return (math.sin(a) * r, -math.cos(a) * r)
    TUMBADO = R(PI / 2, 0, 0)
    m = Modelo('Auras', 'rosa')  # Night Watch: la rosa de los vientos
    for i in range(8):
        a = i * PI / 4; largo = 4.9 if i == 0 else 3.9 if i % 2 == 0 else 2.5; hombro = .98 if i % 2 == 0 else .9; g = .03 if i % 2 == 0 else .018
        for lado, c in ((-1, 'n_ambar'), (1, '5E3E1A')): plano(m, [(0, 0), rumbo(a + lado * PI / 8, hombro), rumbo(a, largo)], g, c)
    m.aro(TUMBADO, 3.05, .13, .04, NEON, 'n_ambar', 24)
    for i in range(16): a = (i + .5) * PI / 8; plano(m, [rumbo(a - .02, 3.3), rumbo(a + .02, 3.3), rumbo(a + .02, 3.55), rumbo(a - .02, 3.55)], .018, 'n_ambar')
    m = Modelo('Auras', 'ventosas')  # Kraken's Hug: la marca que deja un brazo enroscado
    for i in range(24):
        a = i * PI / 12; r, g = ((4.1, .47), (3.3, .31))[i % 2]; x, z = rumbo(a, r); m.tubo((x, -.025, z), (x, .025, z), g, g, NEON, 'n_ventosa', 9); m.tubo((x, -.03, z), (x, .035, z), g * .52, g * .52, LISO, '0B0A14', 7)
    m = Modelo('Auras', 'remolino')  # Pocket Storm: un huracán visto desde arriba, con sus rayos
    for b in range(3):
        for i in range(7):
            k0, k1 = i / 7, (i + 1) / 7; f = lambda k: (b * 2 * PI / 3 + k * 2.7, 1.5 + 2.9 * k, .05 + .3 * math.sin(PI * min(1, k * 1.05 + .06)))
            (a0, r0, w0), (a1, r1, w1) = f(k0), f(k1); plano(m, [rumbo(a0, r0 - w0), rumbo(a0, r0 + w0), rumbo(a1, r1 + w1), rumbo(a1, r1 - w1)], .022, '5C86C8')
        a = b * 2 * PI / 3 + .62; z = [(0, 2.9), (.13, 3.6), (-.03, 3.7), (.1, 4.75)]
        for (d0, r0), (d1, r1), w0, w1 in zip(z, z[1:], (.05, .045, .035), (.045, .035, .004)): plano(m, [rumbo(a + d0 - w0, r0), rumbo(a + d0 + w0, r0), rumbo(a + d1 + w1, r1), rumbo(a + d1 - w1, r1)], .03, '7FA6DC')
    m = Modelo('Auras', 'doblon')  # Treasure Tide: un doblón
    for i in range(24): x, z = rumbo(i * PI / 12, 4.3); m.tubo((x, -.02, z), (x, .02, z), .15, .15, NEON, '9A7428', 6)
    m.aro(TUMBADO, 3.8, .15, .04, NEON, '9A7428', 24)
    for i in range(4):
        a = i * PI / 2; c, d = math.cos(a), math.sin(a); G = lambda x, z: (x * c - z * d, x * d + z * c)
        plano(m, [G(-.17, -.2), G(.17, -.2), G(.46, -2.6), G(-.46, -2.6)], .03, '9A7428'); plano(m, [G(-.95, -2.75), G(.95, -2.75), G(.8, -3.1), G(-.8, -3.1)], .025, '9A7428')
        x, z = rumbo(a + PI / 4, 2.1); plano(m, [(x + u * .34, z + v * .34) for u, v in ((0, 1), (1, 0), (0, -1), (-1, 0))], .02, '6E5220')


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


for hacer in (flota, polilla, cadena, farolillo, siluetas, kraken, tormenta, tesoro, sellos, maniqui): hacer()
