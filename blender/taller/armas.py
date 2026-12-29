"""Las armas del juego. Los nombres de los puntos (Boca, ManoIzquierda, Filo0, Filo1) y de los huesos los usa
client/View/WeaponView.luau: si cambian aquí, cambian allí. Lo que se llama «Brillo» late; «Arpon» se esconde al disparar."""
from solidos import *


def guardamonte(m, z0, z1, y, col='hierro', g=.09):
    """El arco que protege el gatillo."""
    m.barra((0, y, z0), (0, y - .26, z0 + (z1 - z0) * .25), (.1, g), None, METAL, col); m.barra((0, y - .26, z0 + (z1 - z0) * .25), (0, y - .24, z1), (.1, g), None, METAL, col)


def spark():
    """La de siempre: un revólver de contramaestre con su etiqueta de equipaje. El tambor es un farolillo: seis ranuras encendidas."""
    m = Modelo('Armas', 'revolver')
    m.placa([(-.14, .14), (.34, .2), (.52, -.3), (.74, -.86), (.62, -1.08), (.2, -1.04), (.06, -.5)], .46, MADERA, 'oscura', bisel=.1)
    m.vueltas((0, -.34, .3), (0, -.7, .43), .53, 3, TELA, 'cuerda', 'cuerda2', alto=.5)
    m.placa([(.12, -1.0), (.68, -1.04), (.7, -1.2), (.18, -1.18)], .5, METAL, 'laton', bisel=.06)
    m.placa([(.46, .2), (.4, .56), (.2, .8), (-.02, .8), (-.02, .06)], .4, METAL, 'hierro', bisel=.06)
    m.placa([(.0, .72), (.0, .9), (-1.2, .9), (-1.2, .76)], .3, METAL, 'hierro'); m.placa([(.0, -.12), (.0, .06), (-1.16, .06), (-1.16, -.1)], .34, METAL, 'hierro')
    m.placa([(-1.02, -.1), (-1.02, .9), (-1.3, .84), (-1.3, .06)], .4, METAL, 'hierro', bisel=.05)
    m.tubo((0, .5, -1.2), (0, .5, -2.36), .24, .2, METAL, 'pizarra2'); m.tubo((0, .5, -2.3), (0, .5, -2.52), .27, .29, METAL, 'laton'); m.barra((0, .22, -1.25), (0, .24, -2.05), (.14, .16), None, METAL, 'hierro')
    m.placa([(-2.1, .66), (-2.34, .66), (-2.32, .92)], .1, METAL, 'mostaza')
    m.placa([(.3, .62), (.44, .58), (.68, .88), (.6, 1.0)], .16, METAL, 'hierro2'); guardamonte(m, .02, -.66, -.08)
    m.en('Tambor', 0, .41, -.52)
    m.tubo((0, .41, -.1), (0, .41, -.26), .45, .47, METAL, 'laton', 10); m.tubo((0, .41, -.8), (0, .41, -.94), .47, .43, METAL, 'laton', 10); m.tubo((0, .41, -.24), (0, .41, -.82), .43, .43, METAL, 'hierro2', 12)
    for i in range(6):
        t = i / 6 * 2 * PI; m.barra((math.cos(t) * .425, .41 + math.sin(t) * .425, -.3), (math.cos(t) * .425, .41 + math.sin(t) * .425, -.76), (.05, .15), None, NEON, 'n_ambar', (-math.sin(t), math.cos(t), 0))
    m.en('Etiqueta', .1, -1.16, .5)
    m.barra((.1, -1.16, .5), (.1, -1.4, .54), (.03, .03), None, LISO, 'cuerda'); m.placa([(.4, -1.42), (.54, -1.36), (.68, -1.42), (.7, -1.86), (.4, -1.86)], .035, LISO, 'papel', x=.1)
    m.en(); m.punto('Boca', 0, .5, -2.65)


def pistola():
    """La hermana mayor: corredera de acero, puño vendado y, colgado bajo el cañón, un farol de aceite en vez de linterna."""
    m = Modelo('Armas', 'pistola')
    m.placa([(-.16, .1), (.34, .14), (.5, -.36), (.72, -.98), (.24, -1.06), (.06, -.5)], .44, CUERO, 'cuero', bisel=.08)
    m.vueltas((0, -.16, .24), (0, -.86, .44), .5, 5, TELA, 'vino', 'vino2', lleno=.94, alto=.5)
    m.placa([(.18, -.98), (.76, -.9), (.84, -1.1), (.24, -1.2)], .52, METAL, 'laton', bisel=.06)
    m.placa([(.5, .12), (.5, .3), (-1.86, .3), (-1.86, .02), (-1.6, -.08), (.0, -.08)], .42, METAL, 'hierro', bisel=.06); guardamonte(m, .0, -.74, -.06)
    m.en('Corredera', 0, .5, -.7)
    m.placa([(.56, .3), (.56, .62), (.44, .72), (-1.84, .72), (-1.98, .6), (-1.98, .3)], .5, METAL, 'acero', bisel=.08)
    m.barra((0, .33, .5), (0, .33, -1.92), (.54, .08), None, METAL, 'laton')
    for i in range(3): m.barra((0, .56, .12 + i * .14), (0, .56, .19 + i * .14), (.54, .3), None, METAL, 'hierro')
    m.placa([(-.5, .44), (-1.0, .44), (-1.0, .6), (-.5, .6)], .54, NEON, 'n_ambar'); m.placa([(-1.66, .7), (-1.86, .7), (-1.84, .88)], .1, METAL, 'mostaza'); m.placa([(.34, .7), (.5, .7), (.5, .84), (.38, .84)], .34, METAL, 'hierro')
    m.en(); m.tubo((0, .52, -1.9), (0, .52, -2.2), .16, .17, METAL, 'hierro')
    m.en('Farol', 0, .02, -1.34)
    m.barra((0, .02, -1.34), (0, -.14, -1.34), (.06, .1), None, METAL, 'laton'); m.tubo((0, -.12, -1.34), (0, -.24, -1.34), .1, .24, METAL, 'laton', 6); m.tubo((0, -.24, -1.34), (0, -.52, -1.34), .15, .15, NEON, 'n_ambar', 6); m.tubo((0, -.52, -1.34), (0, -.62, -1.34), .24, .2, METAL, 'laton', 6)
    for i in range(4): t = (i + .5) / 4 * 2 * PI; m.barra((math.cos(t) * .2, -.2, -1.34 + math.sin(t) * .2), (math.cos(t) * .2, -.56, -1.34 + math.sin(t) * .2), (.05, .05), None, METAL, 'hierro', (1, 0, 0))
    m.en(); m.punto('Boca', 0, .52, -2.3)


def trabuco():
    """Rompeolas: un barrilito de ron con dos trompetas de niebla. Por detrás asoma la espita."""
    m = Modelo('Armas', 'trabuco')
    m.placa([(.5, .24), (.5, -.3), (2.1, -.92), (2.24, -.2), (1.2, .1)], .5, MADERA, 'oscura', bisel=.1); m.placa([(2.02, -.98), (2.2, -1.0), (2.38, -.14), (2.18, -.1)], .6, METAL, 'laton', bisel=.08)
    m.vueltas((0, -.12, .72), (0, -.28, 1.16), .56, 3, TELA, 'cuerda', 'cuerda2', alto=.62)
    m.torno((0, .2, .62), (0, .2, -1.12), [(0, .5), (.28, .63), (.72, .63), (1, .52)], MADERA, 'madera', 10)
    for z, r in ((.34, .62), (-.84, .62)): m.tubo((0, .2, z), (0, .2, z - .16), r, r, METAL, 'hierro', 10)
    m.placa([(-.18, .84), (-.32, .84), (-.32, 1.0), (-.18, 1.0)], .16, METAL, 'laton'); m.barra((-.2, 1.02, -.25), (.2, 1.02, -.25), (.12, .1), None, METAL, 'laton')
    m.placa([(-.16, -.3), (.3, -.24), (.5, -.74), (.6, -1.1), (.16, -1.12)], .4, MADERA, 'oscura', bisel=.08); guardamonte(m, -.1, -.72, -.36)
    for lado in (-1, 1):
        x = lado * .33; m.tubo((x, .3, -1.0), (x, .3, -3.3), .31, .26, METAL, 'pizarra2'); m.torno((x, .3, -3.2), (x * 1.24, .3, -4.2), [(0, .3), (.45, .36), (.8, .52), (1, .62)], METAL, 'laton'); m.tubo((x * 1.23, .3, -4.05), (x * 1.24, .3, -4.23), .5, .53, NEON, 'n_brasa')
    for z in (-1.5, -2.95): m.barra((-.66, .3, z), (.66, .3, z), (.16, .7), None, METAL, 'hierro', bisel=.05)
    m.vueltas((0, .1, -1.75), (0, .1, -2.65), 1.16, 5, TELA, 'cuerda', 'cuerda2', alto=.62)
    m.en('Martillos', 0, .62, .42)
    for lado in (-1, 1): m.placa([(.4, .6), (.56, .56), (.74, .98), (.5, 1.04)], .14, METAL, 'hierro2', x=lado * .26)
    m.en(); m.punto('Boca', 0, .3, -4.4); m.punto('ManoIzquierda', 0, -.2, -2.2)


def r15(grupo='Armas', nombre='r15', franjas=('cal', 'vino'), techo='vino', cuerpo='pizarra'):
    """Un faro tumbado: la torre a franjas, la galería y, en la punta, la linterna, que parpadea como una llama."""
    m = Modelo(grupo, nombre)
    m.tubo((0, .24, .62), (0, .24, 1.5), .15, .15, METAL, 'hierro'); m.placa([(1.02, .5), (2.02, .52), (2.02, -.66), (1.74, -.62), (1.3, -.02), (1.02, .04)], .36, MADERA, 'oscura', bisel=.08); m.placa([(2.0, .56), (2.14, .54), (2.14, -.7), (2.0, -.72)], .4, METAL, 'hierro')
    m.placa([(.72, .5), (.66, -.06), (-.6, -.1), (-1.16, -.02), (-1.16, .54)], .46, METAL, cuerpo, bisel=.07); m.placa([(-.1, .36), (-.72, .36), (-.72, .14), (-.1, .14)], .5, METAL, 'hierro')
    m.placa([(.02, -.06), (.44, -.02), (.72, -.98), (.32, -1.04)], .38, MADERA, 'oscura', bisel=.07); guardamonte(m, .02, -.52, -.08)
    m.en('Cargador', 0, -.1, -.8); m.placa([(-.56, .0), (-1.04, .0), (-1.2, -1.0), (-.76, -1.06)], .3, METAL, 'hierro', bisel=.05); m.placa([(-.68, -.42), (-1.0, -.42), (-1.05, -.7), (-.74, -.7)], .34, LISO, 'cal'); m.en()
    z = -1.16
    for i, (largo, r0, r1) in enumerate(((.5, .4, .38), (.5, .38, .36), (.5, .36, .34), (.5, .34, .32), (.42, .32, .3))):
        m.tubo((0, .26, z), (0, .26, z - largo), r0, r1, LISO, franjas[i % 2], 8); z -= largo
    m.tubo((0, .26, z), (0, .26, z - .12), .42, .42, METAL, 'hierro', 8); z -= .12
    m.tubo((0, .26, z), (0, .26, z - .44), .2, .2, NEON, 'n_ambar', 8)
    for i in range(4): t = (i + .5) / 4 * 2 * PI; m.barra((math.cos(t) * .27, .26 + math.sin(t) * .27, z + .04), (math.cos(t) * .27, .26 + math.sin(t) * .27, z - .46), (.05, .05), None, METAL, 'hierro')
    z -= .42; m.tubo((0, .26, z), (0, .26, z - .3), .36, .15, METAL, techo, 8); m.tubo((0, .26, z - .28), (0, .26, z - .62), .11, .13, METAL, 'hierro')
    m.barra((0, .58, .5), (0, .58, -1.1), (.2, .1), None, METAL, 'hierro')
    for zz in (.26, -.5): m.barra((0, .6, zz), (0, .74, zz), (.14, .16), None, METAL, 'hierro', (0, 0, 1))
    m.tubo((0, .9, .56), (0, .9, -.2), .17, .19, METAL, 'laton'); m.tubo((0, .9, -.14), (0, .9, -.84), .22, .25, METAL, 'laton2'); m.tubo((0, .9, -.8), (0, .9, -.88), .2, .2, CRISTAL, 'teal')
    m.punto('Boca', 0, .26, z - .7); m.punto('ManoIzquierda', 0, -.08, -1.95)


def ak47():
    """Rescatada de un naufragio: madera de deriva, percebes en la culata, cargador de chapa remendada y un trapo mostaza."""
    m = Modelo('Armas', 'ak47')
    m.placa([(.62, .34), (.62, -.04), (2.0, -.66), (2.16, .1), (1.3, .26)], .4, MADERA, 'madera', bisel=.09); m.placa([(1.96, -.72), (2.12, -.74), (2.3, .12), (2.12, .14)], .44, METAL, 'hierro', bisel=.05)
    for z, y, r in ((1.72, .12, .1), (1.5, .16, .075), (1.86, .06, .07), (1.62, -.06, .06)): m.tubo((.17, y - .06, z), (.31, y - .06, z), r, r * .45, LISO, 'cal', 6)
    m.placa([(.66, .42), (.6, -.1), (-1.2, -.1), (-1.24, .42)], .44, METAL, 'hierro', bisel=.05); m.placa([(.6, .4), (.42, .68), (-.94, .68), (-1.1, .4)], .38, METAL, 'hierro2', bisel=.08)
    m.placa([(.1, .3), (-.7, .3), (-.7, .1), (.1, .1)], .48, METAL, 'laton2'); m.barra((.2, .42, -.52), (.44, .46, -.52), (.12, .12), None, METAL, 'acero')
    m.placa([(.06, -.06), (.46, -.04), (.74, -.98), (.34, -1.04)], .36, MADERA, 'oscura', bisel=.07); guardamonte(m, .04, -.48, -.08)
    m.en('Cargador', 0, -.08, -.78)
    p = [V(0, .0, -.78), V(0, -.42, -.84), V(0, -.8, -1.0), V(0, -1.12, -1.28)]
    for i in range(3): m.barra(p[i], p[i + 1], (.32 - i * .01, .56 - i * .03), (.31 - i * .01, .53 - i * .03), METAL, ('vino', 'hierro2', 'vino')[i], (0, 0, 1), .05)
    m.en(); m.placa([(-1.24, .3), (-1.24, -.12), (-2.5, -.04), (-2.56, .3)], .48, MADERA, 'madera', bisel=.09); m.placa([(-1.24, .36), (-1.24, .66), (-2.46, .62), (-2.5, .36)], .38, MADERA, 'oscura', bisel=.07)
    m.barra((0, .28, -2.5), (0, .28, -2.64), (.52, .78), None, METAL, 'hierro'); m.tubo((0, .2, -2.6), (0, .2, -4.2), .11, .1, METAL, 'hierro2'); m.tubo((0, .5, -2.6), (0, .5, -3.74), .09, .09, METAL, 'hierro2', 6)
    m.placa([(-3.7, .22), (-3.94, .22), (-3.88, .84), (-3.76, .84)], .14, METAL, 'hierro'); m.torno((0, .2, -4.12), (0, .2, -4.56), [(0, .14), (.3, .2), (1, .17)], METAL, 'laton2'); m.placa([(-.86, .66), (-1.08, .66), (-1.08, .84), (-.9, .8)], .26, METAL, 'hierro')
    m.vueltas((0, .1, -2.02), (0, .1, -2.34), .56, 2, TELA, 'mostaza', lleno=1, alto=.52)
    m.en('Trapo', .24, -.1, -2.16); m.placa([(-2.04, -.08), (-2.28, -.08), (-2.38, -.52), (-2.24, -.84), (-2.06, -.6)], .05, TELA, 'mostaza', x=.2); m.placa([(-2.1, -.08), (-2.3, -.08), (-2.2, -.62), (-2.08, -.5)], .05, TELA, 'mostaza', x=.27)
    m.en(); m.punto('Boca', 0, .2, -4.65); m.punto('ManoIzquierda', 0, -.12, -1.75)


def rifle():
    """El del vigía: culata tallada como un mascarón, catalejo de latón que se estira y un banderín en la punta."""
    m = Modelo('Armas', 'rifle')
    m.placa([(.5, .2), (.56, -.2), (1.3, -.36), (1.36, .06)], .38, MADERA, 'oscura', bisel=.08); m.placa([(1.24, .1), (1.2, -.4), (2.2, -.86), (2.36, -.12), (1.7, .1)], .42, MADERA, 'oscura', bisel=.1)
    m.aro(T(0, -.24, 1.86) @ R(0, PI / 2, 0), .2, .12, .5, MADERA, 'madera', 7, .3, 5.4); m.placa([(2.16, -.92), (2.3, -.94), (2.5, -.1), (2.32, -.06)], .46, METAL, 'laton', bisel=.05)
    m.placa([(.66, .16), (.36, -.2), (-2.9, -.18), (-3.1, .1), (-3.0, .2)], .42, MADERA, 'madera', bisel=.09); m.vueltas((0, -.02, -1.5), (0, -.02, -1.98), .48, 4, TELA, 'cuerda', 'cuerda2', alto=.46)
    m.placa([(.04, -.14), (.46, -.12), (.78, -.9), (.44, -1.0)], .34, MADERA, 'oscura', bisel=.07); guardamonte(m, .02, -.56, -.16)
    m.tubo((0, .32, .7), (0, .32, -1.2), .22, .22, METAL, 'hierro'); m.tubo((0, .32, -1.1), (0, .32, -4.7), .16, .12, METAL, 'pizarra2'); m.tubo((0, .32, -4.62), (0, .32, -4.96), .2, .22, METAL, 'laton')
    for z in (-2.2, -2.96): m.barra((0, .1, z), (0, .1, z - .14), (.5, .72), None, METAL, 'laton', bisel=.06)
    m.en('Cerrojo', 0, .32, .3); m.barra((.1, .32, .3), (.5, .16, .34), (.1, .1), None, METAL, 'acero'); m.bola((.58, .12, .35), .13, METAL, 'laton', 6)
    m.en()
    for z in (.1, -.86): m.barra((0, .5, z), (0, .84, z), (.18, .14), None, METAL, 'hierro', (0, 0, 1))
    m.tubo((0, .98, .14), (0, .98, -1.0), .2, .22, METAL, 'laton'); m.tubo((0, .98, -.92), (0, .98, -1.16), .28, .28, METAL, 'laton2')
    m.en('Catalejo', 0, .98, -1.1); m.tubo((0, .98, -1.06), (0, .98, -1.62), .235, .245, METAL, 'mostaza'); m.tubo((0, .98, -1.58), (0, .98, -1.78), .3, .33, METAL, 'laton2'); m.tubo((0, .98, -1.75), (0, .98, -1.81), .27, .27, CRISTAL, 'teal')
    m.en('Ocular', 0, .98, .1); m.tubo((0, .98, .1), (0, .98, .58), .17, .16, METAL, 'mostaza'); m.tubo((0, .98, .54), (0, .98, .7), .2, .24, METAL, 'hierro')
    m.en('Banderin', 0, .2, -4.2); m.placa([(-4.06, .2), (-4.42, .2), (-4.24, -.62)], .05, TELA, 'teal')
    m.en(); m.punto('Boca', 0, .32, -5.1); m.punto('ManoIzquierda', 0, -.2, -1.75)


def metralleta():
    """Gaviota: tallada en madera encalada, con el ceño fruncido. Dispara por el pico y lleva las balas en una lata de sardinas."""
    m = Modelo('Armas', 'metralleta')
    m.cadena([(0, .4, .9), (0, .32, .3), (0, .24, -.6), (0, .28, -1.36), (0, .62, -1.86)], [.16, .42, .54, .5, .34], LISO, 'papel', n=8, aplasta=1.04)
    m.placa([(.6, .42), (.62, .28), (1.5, .52), (1.44, .68)], .62, MADERA, 'pizarra', bisel=.05); m.bola((0, .74, -1.96), .5, LISO, 'papel', 8, (.88, .96, 1.1))
    for lado in (-1, 1):
        m.tubo((lado * .38, .8, -2.2), (lado * .47, .8, -2.24), .12, .1, LISO, 'negro', 6); m.barra((lado * .4, 1.06, -1.98), (lado * .42, .9, -2.44), (.12, .1), None, LISO, 'pizarra2')
    m.torno((0, .66, -2.32), (0, .62, -3.0), [(0, .34), (.4, .27), (1, .2)], LISO, 'mostaza', 6); m.placa([(-2.3, .5), (-2.36, .34), (-2.84, .4), (-2.9, .52)], .26, LISO, 'naranja'); m.tubo((0, .62, -2.9), (0, .62, -3.46), .14, .13, METAL, 'hierro'); m.tubo((0, .62, -3.4), (0, .62, -3.6), .19, .19, METAL, 'hierro')
    m.placa([(-.12, -.1), (.36, -.04), (.6, -.98), (.2, -1.06)], .4, MADERA, 'oscura', bisel=.08); guardamonte(m, -.02, -.44, -.16); m.placa([(-1.62, -.02), (-1.98, .02), (-2.04, -.72), (-1.74, -.76)], .34, MADERA, 'oscura', bisel=.07)
    m.en('Lata', 0, -.6, -1.02); m.tubo((-.36, -.6, -1.02), (.36, -.6, -1.02), .62, .62, METAL, 'acero', 10); m.tubo((-.25, -.6, -1.02), (.25, -.6, -1.02), .645, .645, LISO, 'vino', 10)
    for lado in (-1, 1): m.tubo((lado * .35, -.6, -1.02), (lado * .4, -.6, -1.02), .42, .4, LISO, 'mostaza', 10); m.placa([(-1.32, -.6), (-1.12, -.47), (-.92, -.54), (-.84, -.6), (-.92, -.66), (-1.12, -.73)], .03, LISO, 'pizarra', x=lado * .41); m.placa([(-.92, -.6), (-.7, -.46), (-.7, -.74)], .03, LISO, 'pizarra', x=lado * .41)
    for nombre, lado in (('AlaI', -1), ('AlaD', 1)):
        m.en(nombre, lado * .44, .52, -1.0); G = T(lado * .5, .5, -1.0) @ R(0, lado * .1, lado * -.18)
        m.placa([(-.16, .08), (.1, -.26), (1.0, -.2), (1.1, .02), (.7, .16)], .1, LISO, 'pizarra', M=G); m.placa([(.86, .1), (.8, -.2), (1.86, -.08), (1.8, .04)], .08, LISO, 'pizarra2', M=G); m.placa([(.0, .2), (-.12, .06), (.5, .04), (.66, .18)], .13, LISO, 'papel', M=G)
    m.en(); m.punto('Boca', 0, .62, -3.7); m.punto('ManoIzquierda', 0, -.4, -1.86)


def arponera():
    """Ballenera: una ballena de astillero, con la panza de tablas y el arpón entre los dientes. Resopla por el lomo."""
    m = Modelo('Armas', 'arponera')
    m.cadena([(0, .56, 1.0), (0, .46, .4), (0, .38, -.5), (0, .4, -1.5), (0, .44, -2.3)], [.2, .5, .72, .76, .62], LISO, 'pizarra2', n=8, aplasta=.92)
    for x in (-.4, -.14, .14, .4):
        q = .05 if abs(x) > .3 else -.04; m.cadena([(x * .7, .0 + q, .3), (x, -.24 + q, -.5), (x, -.24 + q, -1.5), (x * .92, -.02 + q, -2.26)], [(.23, .14)] * 4, MADERA, 'cal')
    m.placa([(-2.0, .06), (-2.1, -.16), (-2.62, .0), (-2.62, .12)], .84, MADERA, 'cal', bisel=.06); m.placa([(-2.0, .86), (-2.0, .62), (-2.66, .62), (-2.56, .8)], .92, LISO, 'pizarra2', bisel=.08)
    for lado in (-1, 1):
        m.tubo((lado * .56, .52, -1.8), (lado * .74, .52, -1.84), .17, .14, LISO, 'papel', 8); m.tubo((lado * .72, .52, -1.86), (lado * .775, .52, -1.87), .085, .08, NEON, 'n_ambar', 6); m.barra((lado * .62, .78, -1.5), (lado * .62, .7, -2.12), (.2, .09), None, LISO, 'marino')
        m.cadena([(lado * .56, .12, -2.4), (lado * .69, .14, -1.86), (lado * .74, .34, -1.42)], [(.12, .1), (.12, .1), (.1, .06)], LISO, 'cal')
        m.en('AletaI' if lado < 0 else 'AletaD', lado * .6, .1, -.9); m.placa([(-1.1, .04), (-.7, .04), (.02, .0), (-.1, -.08), (-.8, -.08)], .72, LISO, 'pizarra', M=T(lado * .92, .0, 0) @ R(0, 0, lado * -.42)); m.en()
    m.tubo((0, .36, -2.1), (0, .36, -2.74), .3, .33, METAL, 'laton'); m.tubo((0, 1.0, -.9), (0, 1.08, -.9), .16, .13, METAL, 'laton', 6)
    m.placa([(-.1, -.2), (.4, -.12), (.64, -1.06), (.22, -1.14)], .4, MADERA, 'oscura', bisel=.08); guardamonte(m, .0, -.5, -.26)
    for r in (.36, .24): m.aro(T(.74, .22, -.55) @ R(0, PI / 2, 0), r, .12, .12, TELA, 'cuerda' if r > .3 else 'cuerda2', 8)
    m.en('Cola', 0, .56, .96); m.cadena([(0, .55, .92), (0, .66, 1.2), (0, .76, 1.46)], [.21, .16, .12], LISO, 'pizarra2', n=6)
    for lado in (-1, 1): m.solido([(lado * x, .76 + y, z) for x, y, z in ((0, .05, 1.28), (0, -.05, 1.28), (0, .05, 1.6), (0, -.05, 1.6), (.56, .1, 1.5), (.56, .02, 1.5), (1.02, .2, 2.02), (1.02, .17, 2.02), (.6, .13, 1.86), (.6, .08, 1.86))], LISO, 'pizarra')
    m.en('Arpon', 0, .36, -3); m.tubo((0, .36, -2.6), (0, .36, -4.2), .1, .09, MADERA, 'clara', 6); m.vueltas((0, .36, -3.5), (0, .36, -3.86), .15, 3, TELA, 'vino', lleno=.9, n=6)
    m.tubo((0, .36, -4.1), (0, .36, -4.34), .16, .16, METAL, 'laton', 6)
    for k in (0, PI / 2): m.placa([(-4.24, .0), (-4.1, .36), (-4.36, .3), (-5.0, .0), (-4.36, -.3), (-4.1, -.36)][1:], .1, METAL, 'acero', M=T(0, .36, 0) @ R(0, 0, k), bisel=.02)
    m.en(); m.punto('Boca', 0, .36, -3); m.punto('ManoIzquierda', 0, -.3, -1.7); m.punto('Soplo', 0, 1.12, -.9)


def ancla():
    """Quiebramareas: el ancla de verdad de un barco hundido, con percebes, su alga y tres eslabones que aún cuelgan."""
    m = Modelo('Armas', 'ancla')
    m.tubo((0, 0, .7), (0, 0, -5.0), .2, .3, METAL, 'hierro'); m.vueltas((0, 0, .46), (0, 0, -.74), .29, 7, TELA, 'cuerda', 'cuerda2', ladeo=.16)
    m.aro(T(0, 0, 1.02) @ R(0, PI / 2, 0), .36, .17, .17, METAL, 'hierro2', 8)
    m.barra((-1.7, 0, -1.5), (0, 0, -1.5), (.3, .3), (.44, .44), MADERA, 'oscura', bisel=.07); m.barra((1.7, 0, -1.5), (0, 0, -1.5), (.3, .3), (.44, .44), MADERA, 'oscura', bisel=.07)
    for x in (-1.5, -.42, .42, 1.5): m.barra((x - .08, 0, -1.5), (x + .08, 0, -1.5), (.42 if abs(x) > 1 else .5,) * 2, None, METAL, 'hierro', bisel=.05)
    m.bola((0, 0, -5.3), .56, METAL, 'hierro', 8, (1, .8, 1)); m.tubo((0, .36, -5.3), (0, .56, -5.3), .24, .16, NEON, 'n_ambar', 8); m.aro(T(0, .44, -5.3) @ R(PI / 2, 0, 0), .28, .09, .16, METAL, 'laton', 8)
    for lado in (-1, 1):
        p = [(lado * .2, 0, -5.45), (lado * 1.1, 0, -5.22), (lado * 1.86, 0, -4.62), (lado * 2.3, 0, -3.72)]
        m.cadena(p, [(.52, .62), (.46, .56), (.4, .48), (.3, .34)], METAL, 'hierro', bisel=.1)
        M = T(lado * 2.2, 0, -3.7) @ R(0, lado * .5, 0)
        m.solido([M @ V(*q) for q in ((-.16, .0, -1.0), (-.12, .0, .75), (-.1, .62, .02), (-.1, -.62, .02), (.1, .5, -.3), (.1, -.5, -.3), (.1, .0, .5), (.12, .0, -.8))], METAL, 'vino', M)
        m.solido([M @ V(*q) for q in ((-.1, .0, .6), (.06, .0, .6), (0, .0, 1.12), (-.04, .3, .36), (-.04, -.3, .36))], METAL, 'acero', M)
    for x, y, z, r in ((.2, .2, -4.4, .16), (.32, .06, -4.1, .12), (.12, .28, -4.05, .11), (-.24, .16, -3.5, .13), (-1.0, .24, -5.2, .14), (-.76, .3, -5.34, .1)): m.tubo((x * .8, y * .8, z), (x * 1.35, y * 1.35, z - .04), r, r * .5, LISO, 'cal', 6)
    m.en('Alga', 1.14, -.2, -5.1); m.cadena([(1.14, -.1, -5.1), (1.18, -.6, -5.0), (1.08, -1.1, -5.12), (1.2, -1.6, -5.02)], [(.34, .07), (.3, .06), (.24, .06), (.08, .05)], LISO, 'teal2', (0, 0, 1))
    m.en('Eslabones', -1.5, -.2, -1.5)
    for i in range(3): m.aro(T(-1.5, -.36 - i * .34, -1.5) @ R(0, PI / 2 * (i % 2), 0), .17, .1, .1, METAL, 'hierro2', 6)
    m.en(); m.punto('Filo0', 0, 0, -2.6); m.punto('Filo1', 0, 0, -6); m.punto('Boca', 0, 0, -5); m.punto('ManoIzquierda', 0, 0, -.9)


def sable():
    """Vendaval: un alfanje con la guarda en forma de ola que rompe, un puño de mono por pomo y una cinta que siempre encuentra viento."""
    m = Modelo('Armas', 'sable')
    m.tubo((0, 0, .66), (0, 0, -.42), .18, .2, MADERA, 'oscura'); m.vueltas((0, 0, .5), (0, 0, -.34), .225, 5, TELA, 'cal', 'cuerda', ladeo=.2); m.bola((0, 0, .88), .3, TELA, 'cuerda', 8); m.aro(T(0, 0, .88) @ R(.5, .4, 0), .28, .08, .12, TELA, 'cal', 8)
    ola = [(.02, .5, -.5), (.02, .66, -.24), (0, .5, -.02), (0, .3, -.1)]
    m.cadena(ola, [(.5, .16), (.42, .14), (.3, .1), (.16, .07)], METAL, 'laton', (1, 0, 0)); m.placa([(-.36, .56), (-.36, -.5), (-.6, -.44), (-.62, .5)], .56, METAL, 'laton', bisel=.1)
    m.cadena([(0, -.44, -.5), (0, -.72, -.2), (0, -.7, .34), (0, -.36, .74)], [(.5, .15), (.42, .13), (.28, .1), (.16, .08)], METAL, 'laton', (1, 0, 0))
    # (z, y del lomo, y del filo): se ensancha hacia la punta, como los de abordaje
    H = [(-.6, .26, -.26), (-1.9, .3, -.3), (-3.2, .42, -.22), (-4.4, .66, -.04), (-5.3, .98, .3), (-6.1, 1.42, 1.22)]
    for i in range(5):
        (z, a, b), (z2, a2, b2) = H[i], H[i + 1]; c, c2 = a + (b - a) * .55, a2 + (b2 - a2) * .55
        m.solido([(x, y, q) for q, y0, y1 in ((z, a, c), (z2, a2, c2)) for x, y in ((-.075, y0), (.075, y0), (-.06, y1), (.06, y1))], METAL, 'acero')
        m.solido([(x, y, q) for q, y0, y1 in ((z, c, b), (z2, c2, b2)) for x, y in ((-.062, y0), (.062, y0), (-.008, y1), (.008, y1))], METAL, 'filo')
    for i in range(3): (z, a, b), (z2, a2, b2) = H[i + 1], H[i + 2]; m.barra((0, a - .16, z), (0, a2 - .16, z2), (.17, .07), None, METAL, 'pizarra2')
    m.en('Cinta1', 0, .0, 1.1); m.barra((0, 0, 1.06), (0, -.06, 1.86), (.05, .2), (.05, .3), TELA, 'teal')
    m.en('Cinta2', 0, -.06, 1.84); m.placa([(1.82, .1), (1.82, -.2), (2.7, -.3), (2.5, -.1), (2.74, .1)], .05, TELA, 'teal')
    m.en(); m.punto('Filo0', 0, 0, -1.8); m.punto('Filo1', 0, 1.0, -5.9); m.punto('Boca', 0, 0, -3)


def espada():
    """El pararrayos del faro viejo. Tantas tormentas le cayeron que el acero se volvió violeta; aún chispea entre sus aisladores."""
    m = Modelo('Armas', 'espada')
    m.tubo((0, 0, .86), (0, 0, -.5), .17, .18, CUERO, 'cuero'); m.vueltas((0, 0, .74), (0, 0, -.42), .205, 6, METAL, 'cobre', lleno=.34, ladeo=.3)
    for z, r in ((.96, .3), (1.14, .25)): m.torno((0, 0, z - .08), (0, 0, z + .1), [(0, r * .7), (.5, r), (1, r * .6)], LISO, 'papel', 8)
    m.bola((0, 0, 1.38), .17, METAL, 'cobre', 6)
    m.placa([(-.46, .4), (-.46, -.4), (-.86, -.34), (-.86, .34)], .44, METAL, 'hierro', bisel=.08)
    for lado in (-1, 1):
        m.tubo((0, lado * .3, -.66), (0, lado * 1.34, -.86), .1, .08, METAL, 'hierro', 6)
        for i, r in enumerate((.3, .26, .22)): a = V(0, lado * (.5 + i * .25), -.7 - i * .05); d = V(0, lado * .1, -.02); m.torno(a - d, a + d, [(0, r * .55), (.4, r), (1, r * .6)], LISO, 'papel', 8)
        m.bola((0, lado * 1.42, -.88), .15, METAL, 'cobre', 6)
    m.vueltas((0, 0, -.9), (0, 0, -1.5), .34, 4, METAL, 'cobre', lleno=.45, ladeo=.12); m.tubo((0, 0, -.8), (0, 0, -1.56), .22, .2, METAL, 'hierro')
    # Tres pedazos que no llegan a tocarse: por las grietas asoma el rayo
    H = [((-1.5, .4, .4), (-2.86, .46, .38)), ((-2.98, .4, .44), (-4.3, .38, .36)), ((-4.4, .32, .38), (-5.3, .26, .3))]
    for k, ((z, a, b), (z2, a2, b2)) in enumerate(H):
        d = (.03, -.04, .03)[k]
        for sg, y, y2 in ((1, a, a2), (-1, b, b2)): m.solido([(x, sg * h + d, q) for q, yy in ((z, y), (z2 + (.16 if sg > 0 else -.02), y2)) for x, h in ((-.12, .02), (.12, .02), (-.1, yy * .66), (.1, yy * .66))], METAL, 'violeta'); m.solido([(x, sg * h + d, q) for q, yy in ((z, y), (z2 + (.16 if sg > 0 else -.02), y2)) for x, h in ((-.1, yy * .66), (.1, yy * .66), (-.012, yy), (.012, yy))], METAL, 'violeta3')
    m.solido([(-.1, .24, -5.36), (.1, .24, -5.36), (-.1, -.26, -5.42), (.1, -.26, -5.42), (0, .02, -6.3), (-.09, 0, -5.4), (.09, 0, -5.4)], METAL, 'violeta3')
    m.en('Brillo'); z = [(-1.4, .0), (-2.1, .14), (-2.7, -.12), (-3.5, .12), (-4.1, -.1), (-4.8, .08), (-5.5, .0)]
    for (a, y), (b, y2) in zip(z, z[1:]): m.barra((0, y, a), (0, y2, b), (.27, .1), None, NEON, 'n_violeta')
    m.en(); m.punto('Filo0', 0, 0, -1.8); m.punto('Filo1', 0, 0, -6.1); m.punto('Boca', 0, 0, -4); m.punto('Polo1', 0, 1.42, -.88); m.punto('Polo2', 0, -1.42, -.88)


for hacer in (spark, pistola, trabuco, r15, ak47, rifle, metralleta, arponera, ancla, sable, espada): hacer()
