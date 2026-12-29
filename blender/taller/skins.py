"""Skins: el mismo arma con otra pinta. Conservan los puntos y el tamaño de la suya, y los huesos que se mueven igual (Tambor, Corredera...).
Se llaman arma_skin; lo que cuesta y cómo se consigue cada una está en shared/Config/CosmeticConfig.luau."""
from solidos import *
from armas import guardamonte, r15


def corcho():
    """Popgun: la pistola de juguete que alguien le quitó a un grumete. Se le da cuerda por detrás."""
    m = Modelo('Skins', 'revolver_corcho')
    m.placa([(-.14, .14), (.34, .2), (.52, -.3), (.78, -.9), (.6, -1.16), (.2, -1.08), (.06, -.5)], .48, MADERA, 'clara', bisel=.12); m.placa([(.2, -.52), (.56, -.42), (.64, -.64), (.28, -.74)], .53, LISO, 'vino', bisel=.06)
    m.placa([(.46, .2), (.4, .62), (.2, .84), (-.02, .84), (-.02, .04)], .44, LISO, 'teal', bisel=.08); m.placa([(.0, .72), (.0, .92), (-1.2, .92), (-1.2, .74)], .32, LISO, 'teal', bisel=.05); m.placa([(.0, -.12), (.0, .06), (-1.16, .06), (-1.16, -.1)], .34, LISO, 'teal'); m.placa([(-1.02, -.1), (-1.02, .92), (-1.3, .86), (-1.3, .04)], .44, LISO, 'teal', bisel=.07)
    z = -1.28
    for largo, r, c in ((.34, .28, 'clara'), (.1, .34, 'vino'), (.3, .24, 'cal'), (.1, .32, 'vino'), (.3, .22, 'cal'), (.12, .33, 'clara')): m.tubo((0, .5, z), (0, .5, z - largo), r, r, LISO, c); z -= largo
    guardamonte(m, .02, -.66, -.08, 'laton')
    m.en('Tambor', 0, .41, -.52)
    for z0 in (-.1, -.8): m.tubo((0, .41, z0), (0, .41, z0 - .14), .5, .5, MADERA, 'clara', 10)
    for i in range(4): m.tubo((0, .41, -.24 - i * .14), (0, .41, -.38 - i * .14), .4, .43 if i % 2 else .38, TELA, 'vino' if i % 2 else 'vino2', 10)
    m.en('Llave', 0, .5, .5); m.tubo((0, .5, .36), (0, .5, .66), .06, .06, METAL, 'laton', 6)
    for lado in (-1, 1): m.aro(T(lado * .16, .5, .74) @ R(PI / 2, 0, 0), .12, .09, .08, METAL, 'laton', 6)
    m.en('Corcho', 0, .5, -2.5); m.tubo((0, .5, -2.46), (0, .5, -2.8), .16, .21, MADERA, 'cuerda'); m.cadena([(0, .34, -2.7), (0, .0, -2.4), (0, -.1, -1.9), (0, .1, -1.4)], [.025] * 4, LISO, 'papel', n=4)
    m.en(); m.punto('Boca', 0, .5, -2.65)


def botella():
    """Message in a Bottle: la carta sigue dentro. Dice «cuidado, está cargada»."""
    m = Modelo('Skins', 'pistola_botella')
    m.placa([(-.16, .1), (.34, .14), (.5, -.36), (.76, -1.0), (.2, -1.1), (.06, -.5)], .44, MADERA, 'deriva', bisel=.1); m.vueltas((0, -.2, .25), (0, -.62, .38), .52, 4, TELA, 'cuerda', 'cuerda2', alto=.52)
    m.placa([(.5, .0), (.5, .2), (-1.5, .2), (-1.7, .06), (-1.4, -.1), (.0, -.1)], .4, MADERA, 'deriva', bisel=.08); guardamonte(m, .0, -.74, -.08, 'laton')
    for z in (.2, -1.0): m.vueltas((0, .46, z), (0, .46, z - .26), .43, 2, TELA, 'cuerda', 'cuerda2', lleno=.9, ladeo=.04)
    m.en('Corredera', 0, .48, -.7)
    m.torno((0, .5, .54), (0, .5, -1.98), [(0, .3), (.05, .39), (.62, .4), (.8, .17), (1, .15)], CRISTAL, 'teal', 8); m.tubo((0, .5, -1.84), (0, .5, -1.98), .2, .2, CRISTAL, 'teal', 8)
    m.tubo((0, .5, .3), (0, .5, -.98), .19, .19, LISO, 'papel', 7); m.tubo((0, .5, -.3), (0, .5, -.42), .21, .21, TELA, 'vino', 7); m.tubo((0, .5, .5), (0, .5, .74), .12, .17, MADERA, 'cuerda', 6)
    m.en('Farol', 0, .0, -1.34); m.barra((0, .06, -1.34), (0, -.2, -1.34), (.03, .03), None, LISO, 'cuerda'); m.bola((0, -.34, -1.34), .17, METAL, 'laton', 6); m.tubo((0, -.44, -1.34), (0, -.56, -1.34), .16, .24, METAL, 'laton', 6)
    m.en(); m.punto('Boca', 0, .5, -2.2)


def canon():
    """Pocket Cannon: el cañón de un barco de botella, con su cureña, sus ruedas y la mecha siempre encendida."""
    m = Modelo('Skins', 'revolver_canon')
    m.placa([(-.14, .14), (.34, .2), (.52, -.3), (.74, -.86), (.62, -1.08), (.2, -1.04), (.06, -.5)], .46, MADERA, 'oscura', bisel=.1); m.placa([(.12, -1.0), (.68, -1.04), (.72, -1.24), (.16, -1.2)], .52, METAL, 'laton', bisel=.06); m.vueltas((0, -.3, .28), (0, -.72, .44), .53, 3, TELA, 'vino', 'vino2', lleno=.94, alto=.5)
    m.torno((0, .56, .34), (0, .56, -2.5), [(0, .34), (.08, .5), (.42, .46), (.78, .34), (.9, .36), (1, .5)], METAL, 'hierro', 10)
    for z, r in ((.1, .53), (-.86, .5), (-1.86, .4)): m.tubo((0, .56, z), (0, .56, z - .16), r, r, METAL, 'laton', 10)
    m.tubo((0, .56, -2.44), (0, .56, -2.58), .54, .5, METAL, 'laton', 10); m.tubo((0, .56, -2.5), (0, .56, -2.6), .34, .34, NEON, 'n_brasa', 10); m.bola((0, .56, .5), .2, METAL, 'laton', 8); guardamonte(m, .02, -.62, -.12)
    for lado in (-1, 1): m.placa([(.24, .36), (.24, -.02), (-1.6, -.02), (-1.6, .2), (-.9, .34)], .14, MADERA, 'madera', x=lado * .44, bisel=.03)
    m.barra((0, .0, .14), (0, .0, -1.5), (.76, .1), None, MADERA, 'oscura')
    m.en('Mecha', 0, 1.04, .02); m.cadena([(0, .98, -.02), (.02, 1.2, .06), (.1, 1.34, .2)], [.05, .045, .04], TELA, 'cuerda', n=5); m.bola((.12, 1.4, .25), .085, NEON, 'n_ambar', 6)
    for nombre, z in (('Rueda1', -.02), ('Rueda2', -1.3)):
        m.en(nombre, 0, -.04, z)
        for lado in (-1, 1): m.tubo((lado * .5, -.04, z), (lado * .64, -.04, z), .25, .25, MADERA, 'clara', 8); m.tubo((lado * .62, -.04, z), (lado * .69, -.04, z), .09, .09, METAL, 'laton', 6); m.barra((lado * .655, -.24, z), (lado * .655, .16, z), (.03, .06), None, MADERA, 'oscura')
    m.en(); m.punto('Boca', 0, .56, -2.65)


def acordeon():
    """Squeezebox: cada tiro es una nota, y ninguna afinada. El fuelle se encoge al disparar y respira cuando descansas."""
    m = Modelo('Skins', 'trabuco_acordeon')
    m.placa([(.5, .24), (.5, -.3), (2.1, -.92), (2.24, -.2), (1.2, .1)], .5, MADERA, 'oscura', bisel=.1); m.placa([(2.02, -.98), (2.2, -1.0), (2.38, -.14), (2.18, -.1)], .6, METAL, 'laton', bisel=.08)
    m.placa([(.62, .82), (.62, -.42), (.1, -.42), (.1, .82)], 1.2, LISO, 'vino', bisel=.1); m.placa([(-.16, -.3), (.3, -.24), (.5, -.74), (.6, -1.1), (.16, -1.12)], .4, MADERA, 'oscura', bisel=.08); guardamonte(m, -.1, -.72, -.44)
    for lado in (-1, 1):
        for i in range(4): m.tubo((lado * .6, .66 - i * .27, .36), (lado * .7, .66 - i * .27, .36), .1, .09, LISO, 'papel', 6)
    m.placa([(-1.16, .82), (-1.16, -.42), (-1.62, -.42), (-1.62, .82)], 1.2, LISO, 'vino', bisel=.1); m.placa([(-1.22, .9), (-1.22, .78), (-1.56, .78), (-1.56, .9)], .8, METAL, 'laton')
    for lado in (-1, 1):
        x = lado * .32; m.tubo((x, .24, -1.6), (x, .24, -3.3), .25, .23, METAL, 'laton2'); m.torno((x, .24, -3.2), (x * 1.24, .3, -4.2), [(0, .27), (.45, .36), (.8, .54), (1, .64)], METAL, 'laton'); m.tubo((x * 1.23, .3, -4.05), (x * 1.24, .3, -4.23), .5, .53, NEON, 'n_brasa')
    m.barra((-.62, .24, -2.6), (.62, .24, -2.6), (.16, .62), None, METAL, 'hierro', bisel=.05)
    m.en('Fuelle', 0, .2, -.53)
    for i in range(5):
        z = .1 - i * .25; m.placa([(z, .66), (z, -.26), (z - .06, -.36), (z - .19, -.36), (z - .25, -.26), (z - .25, .66), (z - .19, .76), (z - .06, .76)], 1.06, TELA, 'papel' if i % 2 else 'teal')
    m.en(); m.punto('Boca', 0, .3, -4.4); m.punto('ManoIzquierda', 0, -.2, -2.2)


def pato():
    """Rubber Duck: gorra de capitán, salvavidas por cargador y cero respeto."""
    m = Modelo('Skins', 'metralleta_pato'); am, am2, nar = 'E3B23A', 'C9962A', 'C8692E'
    m.cadena([(0, .74, 1.02), (0, .42, .56), (0, .24, -.3), (0, .22, -1.2), (0, .36, -1.66)], [.1, .42, .66, .62, .3], LISO, am, n=10, aplasta=.98)
    m.bola((0, .98, -1.62), .62, LISO, am, 10, (.95, .95, 1))
    for lado in (-1, 1): m.tubo((lado * .4, 1.12, -2.02), (lado * .47, 1.12, -2.1), .15, .13, LISO, 'negro', 6); m.tubo((lado * .45, 1.17, -2.1), (lado * .49, 1.17, -2.14), .05, .05, LISO, 'papel', 5)
    m.placa([(-2.06, .98), (-2.06, .8), (-2.8, .74), (-2.78, .86), (-2.4, .98)], .56, LISO, nar, bisel=.08); m.placa([(-2.06, .72), (-2.06, .6), (-2.62, .62), (-2.6, .7)], .46, LISO, nar, bisel=.05)
    m.tubo((0, .72, -2.5), (0, .72, -3.46), .15, .14, METAL, 'hierro'); m.tubo((0, .72, -3.4), (0, .72, -3.62), .2, .2, METAL, 'laton')
    m.placa([(-.12, -.2), (.36, -.14), (.6, -1.02), (.2, -1.1)], .4, LISO, nar, bisel=.08); guardamonte(m, -.02, -.44, -.3); m.placa([(-1.52, -.02), (-1.88, .02), (-1.94, -.72), (-1.64, -.76)], .34, LISO, nar, bisel=.07)
    m.en('Lata', 0, -.6, -1.02)
    for i in range(8): m.aro(T(0, -.6, -1.02) @ R(0, PI / 2, 0), .5, .3, .5, LISO, 'papel' if i % 2 else 'vino', 1, i / 8 * 2 * PI, (i + 1) / 8 * 2 * PI)
    m.en('Gorra', 0, 1.5, -1.56); m.tubo((0, 1.42, -1.56), (0, 1.62, -1.54), .44, .46, LISO, 'marino', 10); m.torno((0, 1.6, -1.54), (0, 1.88, -1.5), [(0, .48), (.5, .62), (1, .5)], LISO, 'papel', 10); m.placa([(-1.86, 1.46), (-1.86, 1.4), (-2.3, 1.36), (-2.28, 1.42)], .56, LISO, 'negro'); m.tubo((0, 1.54, -2.0), (0, 1.54, -2.06), .09, .07, METAL, 'laton', 6)
    for nombre, lado in (('AlaI', -1), ('AlaD', 1)):
        m.en(nombre, lado * .56, .44, -.9); G = T(lado * .62, .4, -.9) @ R(0, lado * .1, lado * -.2); m.placa([(-.14, .06), (.1, -.24), (.8, -.2), (1.2, .16), (.6, .24)], .14, LISO, am2, M=G, bisel=.04)
    m.en(); m.punto('Boca', 0, .72, -3.7); m.punto('ManoIzquierda', 0, -.4, -1.76)


def langosta():
    """Lobster Roll: la pediste sin gomas en las pinzas."""
    m = Modelo('Skins', 'ak47_langosta'); r1, r2, r3 = '8A2F33', '6E2430', 'A5483A'
    m.placa([(.62, .34), (.62, -.04), (2.0, -.66), (2.16, .1), (1.3, .26)], .4, MADERA, 'oscura', bisel=.09); m.placa([(1.96, -.72), (2.12, -.74), (2.3, .12), (2.12, .14)], .46, METAL, 'laton', bisel=.05); m.placa([(.06, -.06), (.46, -.04), (.74, -.98), (.34, -1.04)], .36, MADERA, 'oscura', bisel=.07); guardamonte(m, .04, -.48, -.1)
    m.placa([(.7, .4), (.62, -.1), (-1.3, -.12), (-1.4, .3), (-1.1, .66), (.3, .7)], .58, LISO, r1, bisel=.14)
    for z in (.2, -.24, -.68): m.placa([(z, .74), (z - .1, .74), (z - .16, -.14), (z - .02, -.14)], .62, LISO, r2)
    m.placa([(-1.2, .5), (-1.2, -.04), (-2.3, .06), (-2.5, .24), (-2.2, .46)], .46, LISO, r3, bisel=.1); m.placa([(-2.2, .3), (-2.5, .3), (-2.9, .24), (-2.5, .16)], .14, LISO, r2)
    for lado in (-1, 1):
        m.tubo((lado * .16, .44, -2.0), (lado * .24, .66, -2.12), .06, .06, LISO, r2, 5); m.bola((lado * .26, .74, -2.15), .12, LISO, 'negro', 6)
        m.en('AntenaI' if lado < 0 else 'AntenaD', lado * .14, .4, -2.3); m.cadena([(lado * .14, .4, -2.3), (lado * .4, .86, -2.9), (lado * .74, 1.0, -3.6)], [.05, .035, .015], LISO, r3, n=4); m.en()
        for i in range(3): m.cadena([(lado * .28, .0, -.2 - i * .34), (lado * .66, -.08, -.28 - i * .34), (lado * .74, -.44, -.3 - i * .34)], [(.09, .09), (.08, .08), (.03, .03)], LISO, r2)
        m.cadena([(lado * .2, .08, -1.5), (lado * .62, .06, -2.0), (lado * .5, .1, -2.7)], [(.2, .2), (.22, .22), (.2, .2)], LISO, r2, bisel=.05)
        m.en('PinzaI' if lado < 0 else 'PinzaD', lado * .5, .1, -2.66)
        m.solido([(lado * x, .1 + y, z) for x, z in ((.32, -2.7), (.68, -2.7), (.86, -3.1), (.78, -3.56), (.44, -3.94), (.5, -3.4), (.36, -3.06)) for y in ((-.13, .13) if z > -3.5 else (-.04, .04))], LISO, r1); m.solido([(lado * x, .1 + y, z) for x, z in ((.3, -2.8), (.4, -3.06), (.38, -3.4), (.22, -3.78), (.14, -3.2)) for y in ((-.1, .1) if z > -3.5 else (-.03, .03))], LISO, r3); m.en()
    m.tubo((0, .2, -2.3), (0, .2, -4.3), .11, .1, METAL, 'hierro2'); m.torno((0, .2, -4.2), (0, .2, -4.58), [(0, .13), (.3, .19), (1, .17)], METAL, 'laton2')
    m.en('Cargador', 0, -.08, -.78); p = [V(0, .0, -.72), V(0, -.34, -.76), V(0, -.66, -.88), V(0, -.94, -1.1), V(0, -1.12, -1.38)]
    for i in range(4): m.barra(p[i], p[i + 1] + (p[i + 1] - p[i]) * .18, (.44 - i * .05, .56 - i * .06), (.5 - i * .05, .62 - i * .06), LISO, (r1, r3)[i % 2], (0, 0, 1), .08)
    for g in (-.5, 0, .5): M = T(0, -1.14, -1.4) @ R(-.75, 0, 0) @ R(0, 0, 0) @ R(0, g, 0); m.placa([(.02, .04), (-.42, .03), (-.46, -.03), (.02, -.04)], .26, LISO, r2, M=M)
    m.en(); m.punto('Boca', 0, .2, -4.65); m.punto('ManoIzquierda', 0, -.12, -1.75)


def pezespada():
    """Swordfish: el rifle es el pez. El catalejo le hace de monóculo, y se lo ha tomado muy en serio."""
    m = Modelo('Skins', 'rifle_espada')
    m.cadena([(0, .02, 1.5), (0, .06, .7), (0, .1, -.4), (0, .12, -1.6), (0, .22, -2.5), (0, .3, -3.0)], [.12, .3, .46, .48, .34, .16], LISO, 'pizarra2', n=8, aplasta=1.05)
    m.cadena([(0, -.26, .5), (0, -.32, -.4), (0, -.32, -1.6), (0, -.08, -2.5)], [(.3, .16), (.5, .18), (.54, .18), (.3, .14)], LISO, 'cal', bisel=.05)
    m.tubo((0, .32, -2.7), (0, .32, -4.96), .15, .06, METAL, 'acero', 6); m.tubo((0, .32, -4.9), (0, .32, -5.02), .1, .1, METAL, 'laton', 6); m.placa([(-2.5, .02), (-2.5, -.1), (-3.5, .16), (-3.5, .2)], .16, LISO, 'pizarra')
    m.placa([(.04, -.14), (.46, -.12), (.78, -.9), (.44, -1.0)], .34, MADERA, 'oscura', bisel=.07); guardamonte(m, .02, -.56, -.24); m.vueltas((0, .11, -1.02), (0, .115, -1.44), .53, 3, TELA, 'cuerda', 'cuerda2', ladeo=0, aplasta=1.06)
    for lado in (-1, 1):
        m.placa([(1.3, .02), (1.6, .1), (2.3, .74 * lado + .02), (2.1, .78 * lado + .02), (1.62, .3 * lado + .02)], .16, LISO, 'pizarra', bisel=.03)
        m.tubo((lado * .34, .32, -2.24), (lado * .4, .32, -2.28), .15, .13, LISO, 'papel', 8); m.tubo((lado * .39, .32, -2.28), (lado * .43, .32, -2.29), .08, .075, LISO, 'negro', 6)
        m.en('AletaI' if lado < 0 else 'AletaD', lado * .4, -.1, -1.4); m.placa([(-1.6, .02), (-1.2, .02), (-.5, .0), (-.6, -.06), (-1.3, -.06)], .4, LISO, 'pizarra', M=T(lado * .62, -.18, 0) @ R(0, 0, lado * -.7)); m.en()
    m.en('Vela', 0, .5, -.6)
    for z0, z1, a, b in ((.74, .3, .5, .76), (.3, -.14, .76, 1.0), (-.14, -.6, 1.0, 1.18), (-.6, -1.0, 1.18, .92)): m.placa([(z0, .4), (z1, .4), (z1, b), (z0, a)], .06, LISO, 'teal')
    for z, h in ((.3, .8), (-.14, 1.06), (-.6, 1.24)): m.barra((0, .4, z), (0, h, z + .03), (.1, .07), None, LISO, 'pizarra2', (0, 0, 1))
    m.en(); m.barra((0, .5, -1.5), (0, .84, -1.5), (.16, .16), None, METAL, 'laton', (0, 0, 1)); m.aro(T(.34, .34, -2.28) @ R(0, PI / 2 - .12, 0), .2, .07, .08, METAL, 'laton', 8); m.cadena([(.4, .16, -2.22), (.46, -.06, -1.9), (.42, .06, -1.5)], [.022] * 3, METAL, 'laton', n=4)
    m.en('Catalejo', 0, .98, -1.1); m.tubo((0, .98, -.96), (0, .98, -1.62), .22, .24, METAL, 'laton'); m.tubo((0, .98, -1.58), (0, .98, -1.8), .29, .33, METAL, 'laton2'); m.tubo((0, .98, -1.76), (0, .98, -1.83), .27, .27, CRISTAL, 'teal')
    m.en(); m.punto('Boca', 0, .32, -5.1); m.punto('ManoIzquierda', 0, -.2, -1.75)


def martillo():
    """Hammerhead: técnicamente es un hacha. El tiburón no opina lo mismo."""
    m = Modelo('Skins', 'hacha_martillo')
    m.tubo((0, 0, .9), (0, 0, -1.6), .15, .17, MADERA, 'oscura'); m.vueltas((0, 0, .6), (0, 0, -.5), .21, 6, TELA, 'cuerda', 'cuerda2', ladeo=.15); m.tubo((0, 0, .86), (0, 0, 1.08), .24, .2, METAL, 'laton')
    m.cadena([(0, .0, -.9), (0, .02, -1.5), (0, .0, -2.3), (0, .0, -3.0)], [.2, .36, .42, .3], LISO, 'pizarra', n=8, aplasta=1.1); m.vueltas((0, .02, -1.42), (0, .02, -1.72), .42, 2, TELA, 'vino', 'vino2', lleno=.94, ladeo=0, aplasta=1.1)
    m.placa([(-2.0, .4), (-1.5, .36), (-1.36, 1.04), (-1.5, 1.06)], .1, LISO, 'pizarra2')
    # La cabeza en T: el lado de abajo lleva el filo
    m.solido([(x, y, z) for y, za, zb, g in ((-1.3, -2.66, -3.2, .15), (0, -2.6, -3.5, .26), (1.3, -2.7, -3.2, .15)) for z in (za, zb) for x in (-g, g)], LISO, 'pizarra', None); m.barra((0, -1.0, -3.12), (0, 1.0, -3.12), (.36, .1), None, LISO, 'cal', (0, 0, 1))
    for y in (-1.24, 1.24):
        for lado in (-1, 1): m.tubo((lado * .13, y, -2.98), (lado * .2, y, -2.98), .13, .11, LISO, 'papel', 6); m.tubo((lado * .19, y, -3.0), (lado * .225, y, -3.0), .065, .06, NEON, 'n_ambar', 5)
    m.solido([(x, y, z) for y, za, zb, g in ((-1.2, -2.6, -3.3, .13), (-1.62, -2.3, -3.56, .07), (-1.84, -2.1, -3.7, .012)) for z in (za, zb) for x in (-g, g)], METAL, 'filo')
    for i in range(5): z = -3.36 - abs(i - 2) * -.05; y = -.44 + i * .22; m.solido([(-.05, y - .09, z), (.05, y - .09, z), (-.05, y + .09, z), (.05, y + .09, z), (0, y, z - .24)], LISO, 'papel')
    m.en('Cola', 0, 0, .9); m.placa([(1.02, .06), (1.02, -.06), (1.5, -.5), (1.66, -.5), (1.34, .0)], .09, LISO, 'pizarra'); m.placa([(1.02, .06), (1.02, -.06), (1.34, .0), (1.8, .72), (1.62, .7)], .09, LISO, 'pizarra')
    m.en(); m.punto('Filo0', 0, -.9, -1.7); m.punto('Filo1', 0, -1.4, -3.6); m.punto('Boca', 0, 0, -3)


def remo():
    """Oar Else: media pala, tres clavos y muy mala idea."""
    m = Modelo('Skins', 'sable_remo')
    m.tubo((0, 0, 1.0), (0, .04, -3.2), .16, .15, MADERA, 'clara'); m.vueltas((0, 0, .5), (0, 0, -.4), .215, 5, TELA, 'cuerda', 'cuerda2', ladeo=.15); m.barra((0, -.36, 1.02), (0, .36, 1.02), (.26, .26), None, MADERA, 'madera', (0, 0, 1), .07)
    m.tubo((0, 0, -.62), (0, 0, -.86), .24, .24, CUERO, 'cuero')
    H = [(-3.0, .24, -.16), (-3.6, .56, -.36), (-4.7, .74, -.44), (-5.3, .82, -.42)]
    for i in range(3): (z, a, b), (z2, a2, b2) = H[i], H[i + 1]; m.solido([(x, y, q) for q, y0, y1 in ((z, a, b), (z2, a2, b2)) for x, y in ((-.1, y0 * .5 + y1 * .5), (.1, y0 * .5 + y1 * .5), (-.05, y0), (.05, y0), (-.05, y1), (.05, y1))], MADERA if i < 2 else LISO, ('clara', 'clara', 'vino')[i])
    m.solido([(x, y, z) for x in (-.05, .05) for y, z in ((.82, -5.28), (.36, -5.28), (.5, -5.66), (.94, -6.0))], LISO, 'papel'); m.solido([(x, y, z) for x in (-.05, .05) for y, z in ((.38, -5.28), (-.42, -5.28), (-.3, -5.6), (.1, -5.5))], LISO, 'papel')
    for y, z, a in ((-.5, -4.0, .3), (-.56, -4.5, -.2), (.86, -4.4, .2)): s = 1 if y > 0 else -1; m.tubo((0, y - s * .3, z), (a * .3, y + s * .22, z - .1), .045, .035, METAL, 'hierro2', 5); m.tubo((a * .3, y + s * .2, z - .1), (a * .32, y + s * .26, z - .1), .09, .09, METAL, 'hierro2', 6)
    m.vueltas((0, .1, -3.3), (0, .12, -3.62), .22, 2, TELA, 'papel', lleno=1, alto=1.0)
    m.en('Cinta1', 0, .0, 1.1); m.barra((0, -.3, 1.1), (0, -.5, 1.7), (.05, .16), (.05, .22), TELA, 'vino')
    m.en('Cinta2', 0, -.5, 1.68); m.placa([(1.66, -.4), (1.66, -.6), (2.3, -.86), (2.2, -.68), (2.36, -.56)], .05, TELA, 'vino')
    m.en(); m.punto('Filo0', 0, 0, -1.8); m.punto('Filo1', 0, .3, -5.9); m.punto('Boca', 0, 0, -3)


for hacer in (corcho, botella, remo, canon, acordeon, pato, langosta, pezespada, martillo): hacer()
r15('Skins', 'r15_noche', ('marino', 'mostaza'), 'teal', 'hierro2')
