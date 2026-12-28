"""Los dos edificios del lobby. Origen: centro de la fachada, a ras de césped; el frente mira a -Z."""
from piezas import *
import json
FICHAS = json.load(open(os.path.join(AQUI, 'datos', 'fichas.json'), encoding='utf8'))
MODS = G.load('modelos')
NOMBRES = ['CapitanaNube', 'TitoAncla', 'PerlaBrava', 'DonPercebe', 'MareaAlta', 'Kiko_Timón', 'LunaCoral', 'ElGrumete', 'Barba_Azulada', 'ReinaPulpo', 'Señor_Bote', 'PataDePalo', 'SalYLimón', 'NoraNudos', 'ViejoFaro', 'TíoMarea', 'Olita', 'GarfioFeliz', 'MapacheMar', 'Coco_Loco', 'RemoRoto', 'BrisaSur', 'ChicaBrújula', 'PezGlobo', 'NaufragoVIP', 'DoñaVela', 'Marinerito', 'Tornado', 'CofreVacío', 'LoroVerde', 'AnclaDeOro', 'Escotilla', 'Sardinilla', 'Tormentoso', 'IslaPerdida', 'BabaDeRape', 'Kraken_Jr', 'TablaCorta', 'PopaYProa', 'GolpeDeMar', 'Medusín', 'Caracola', 'RonDeCoco', 'BucaneraX', 'NiebLita', 'Calamardo_', 'ArponPro', 'Bitácora', 'SieteMares', 'ElÚltimo']
VICTORIAS = [48, 41, 37, 33, 30, 26, 24, 21, 19, 17] + [max(1, round(16 - i * .39)) for i in range(40)]
def luz(M, x, y, z, color, power, size=8, abajo=True):
    l = bpy.data.lights.new('luz', 'AREA'); l.energy = power; l.color = color; l.size = size; o = bpy.data.objects.new('luz', l); coleccion('Luces').objects.link(o); o.visible_camera = False
    o.matrix_world = C4 @ M @ T(x, y, z) @ (A(-PI / 2, 0, 0) if abajo else Matrix()); return o
def entramado(m, W, D, H, medio, frisos=True, frente_hueco=None):
    """Vigas oscuras de esquina, cornisas y cabezas de viga bajo el alero."""
    for x in (-1, 1):
        for z in (0, D): m.box(T(x * (W / 2 - .3), H / 2, z), (2.6, H, 2.6), 'Wood', 'dark', .18)
    for y, h in ((medio, 1.5), (H - .7, 1.8)):
        for z, s in ((0, -1), (D, 1)):
            if frente_hueco and z == 0:
                for q in (-1, 1): a = (W / 2 - frente_hueco) ; m.box(T(q * (frente_hueco + a / 2), y, z + s * .5), (a, h, 1.6), 'Wood', 'dark', .14)
            else: m.box(T(0, y, z + s * .5), (W, h, 1.6), 'Wood', 'dark', .14)
        for x in (-1, 1): m.box(T(x * (W / 2 + .5), y, D / 2), (1.6, h, D), 'Wood', 'dark', .14)
    if frisos:
        n = round(W / 6.4)
        for i in range(n):
            x = (i + .5) / n * W - W / 2
            if frente_hueco and abs(x) < frente_hueco: continue
            m.lathe(T(x, H - 3.4, -.2) @ A(-PI / 2, 0, 0), [(.95, 0), (.95, 1.3), (.8, 1.45)], 'Wood', 'dark', 10)
        n = round(D / 6.4)
        for i in range(n):
            for s in (-1, 1): m.lathe(T(s * (W / 2 + .2), H - 3.4, (i + .5) / n * D) @ A(0, 0, -s * PI / 2), [(.95, 0), (.95, 1.1), (.8, 1.25)], 'Wood', 'dark', 10)
def chimenea(m, x, y, z, h):
    m.box(T(x, y + h / 2, z), (6.4, h, 6.4), 'Plaster', 'plaster', .2, taper=(.9, .9)); m.box(T(x, y + h + .6, z), (8.4, 1.5, 8.4), 'Slate', 'stone2', .3); m.box(T(x, y + h + 1.7, z), (6.2, 1.1, 6.2), 'Slate', 'stone', .25)
def triangulo(m, M, w, h, g, mat='Plaster', col='plaster'): m.prism(M, [(-w / 2, 0), (w / 2, 0), (0, h)], g, mat, col)
def interior(m, W, D, H, suelo=1.2, zocalo=6, muro='ECE1C6', vigas=6, friso='wood', puerta=None):
    """Suelo de tablas, paredes claras con friso de madera y techo con vigas."""
    m.box(T(0, suelo - .2, D / 2), (W - 2, .4, D - 2), 'WoodPlanks', 'floor', 0); g = 1.5
    for k, (M, L) in enumerate(((T(0, 0, D - g - .15), W), (T(W / 2 - g - .15, 0, D / 2) @ A(0, PI / 2, 0), D), (T(-W / 2 + g + .15, 0, D / 2) @ A(0, -PI / 2, 0), D))):
        a = L / 2 - g; tr = [(-a, a)]
        if puerta and k == 2: p, pw, ph = puerta; tr = [(-a, p - pw / 2), (p + pw / 2, a)]; pared(m, M, 2 * a, H, .3, [(p, 0, pw, ph)], 'Plaster', muro)
        else: m.box(M @ T(0, H / 2, 0), (2 * a, H, .3), 'Plaster', muro, 0)
        for x0, x1 in tr: c = (x0 + x1) / 2; m.box(M @ T(c, suelo + zocalo / 2, -.3), (x1 - x0, zocalo, .4), 'WoodPlanks', friso, 0); m.box(M @ T(c, suelo + zocalo, -.45), (x1 - x0, .5, .9), 'Wood', 'dark', .08)
        m.box(M @ T(0, H - .8, -.4), (L - 2 * g, 1.2, 1), 'Wood', 'dark', .08)
    m.box(T(0, H + .3, D / 2), (W - 2, .6, D - 2), 'WoodPlanks', 'A98660', 0)
    for i in range(vigas): m.box(T(0, H - .7, (i + .5) / vigas * D), (W - 3, 1.5, 1.5), 'Wood', 'wood', .12)
def rueda(m, M, r=6, n=8, cae=5):
    """Lámpara de rueda de timón, con velas."""
    m.tube([(0, 0, 0), (0, -cae, 0)], .14, 'Metal', 'iron', 5, M); Q = M @ T(0, -cae, 0); m.tube([(math.cos(i / 24 * 2 * PI) * r, 0, math.sin(i / 24 * 2 * PI) * r) for i in range(24)], .38, 'Wood', 'wood', 6, Q, close=True)
    m.lathe(Q @ T(0, -.6, 0), [(.5, 0), (1.1, .5), (.5, 1.2)], 'Wood', 'dark', 8)
    for i in range(n):
        a = i / n * 2 * PI
        if i < n // 2: m.tube([(math.cos(a) * r, 0, math.sin(a) * r), (-math.cos(a) * r, 0, -math.sin(a) * r)], .2, 'Wood', 'wood', 5, Q)
        m.lathe(Q @ T(math.cos(a) * r, .2, math.sin(a) * r), [(.55, 0), (.6, .25)], 'Metal', 'iron', 8); m.lathe(Q @ T(math.cos(a) * r, .4, math.sin(a) * r), [(.34, 0), (.34, 1.1)], 'SmoothPlastic', 'cream', 8); m.lathe(Q @ T(math.cos(a) * r, 1.5, math.sin(a) * r), [(.05, 0), (.27, .3), (.02, .95)], 'Neon', 'glow', 6)

# Salón de la Fama -------------------------------------------------------------------------------------
def salon(M):
    W, D, H = 88, 62, 36; m = Mod('Salon', .14); B = 16; BZ = -7; F = 1.2
    m.box(T(0, -1.6, D / 2), (W + 4.5, 5, D + 4.5), 'Slate', 'stone2', .35); m.box(T(0, -1.6, BZ / 2 - 1), (B * 2 + 5, 5, 11), 'Slate', 'stone2', .35)
    for i, (y, z) in enumerate(((.6, BZ - 4.6), (.3, BZ - 6.8))): m.box(T(0, y - 1, z), (27 + i * 3, 2, 3.4), 'Slate', 'stone', .2)
    pared(m, T(0, 0, .75), W, H, 1.5, [(0, 0, 25, 24)], 'Plaster', 'plaster'); pared(m, T(0, 0, D - .75), W, H, 1.5, [], 'Plaster', 'plaster')
    for s in (-1, 1): m.box(T(s * (W / 2 - .75), H / 2, D / 2), (1.5, H, D), 'Plaster', 'plaster', 0)
    entramado(m, W, D, H, 17.6, frente_hueco=B)
    for s in (-1, 1):
        for x in (22.6, 30, 37.4): ventana(m, T(s * x, 25.2, 0), 4.9, 7.6)
        for x in (24.6, 35.4): ventana(m, T(s * x, 8.8, 0), 7.4, 8.4, cols=3)
        for i in range(5): ventana(m, T(s * W / 2, 25.2, (i + .5) / 5 * D) @ A(0, -s * PI / 2, 0), 4.9, 7.6); ventana(m, T(s * W / 2, 9, (i + .5) / 5 * D) @ A(0, -s * PI / 2, 0), 4.9, 7.6) if i % 2 == 0 else None
    tejado(m, T(0, H + .3, D / 2), W, D, 14, hileras=8); [triangulo(m, T(s * (W / 2 - .8), H, D / 2) @ A(0, PI / 2, 0), D, 14, 1.5) for s in (-1, 1)]
    # Cuerpo central, con frontón
    E = 38; pared(m, T(0, 0, BZ + .75), B * 2, E, 1.5, [(0, 0, 19, 18)], 'Plaster', 'plaster2')
    for s in (-1, 1): m.box(T(s * (B - .75), E / 2, BZ / 2 + 1), (1.5, E, -BZ), 'Plaster', 'plaster2', 0); m.box(T(s * (B - .2), E / 2, BZ), (2.6, E, 2.6), 'Wood', 'dark', .18); m.box(T(s * 10.2, 9.6, BZ - .3), (1.6, 19, 1.8), 'Wood', 'dark', .14)
    m.box(T(0, 19.4, BZ - .6), (24.5, 1.8, 2.4), 'Slate', 'sill', .2); m.box(T(0, E - .5, BZ - .5), (B * 2 + 1, 1.8, 1.8), 'Wood', 'dark', .14); triangulo(m, T(0, E, BZ + .75), B * 2, 13, 1.5, col='plaster2')
    tejado(m, T(0, E + .3, 4.4) @ A(0, PI / 2, 0), 20, B * 2, 13, hileras=5, vuelo=2.4)
    for s in (-1, 1): m.box(T(s * 8.6, E + 6.6, BZ - 1.7) @ A(0, 0, -s * math.atan2(13, 16)), (22.5, 1.5, 1.1), 'Wood', 'dark', .12)
    esc = T(0, E + 4.6, BZ - .1); m.lathe(esc @ A(-PI / 2, 0, 0), [(4.7, 0), (4.7, .9), (4.2, 1.1)], 'Metal', 'gold', 24); m.lathe(esc @ T(0, 0, -.35) @ A(-PI / 2, 0, 0), [(4.0, 0), (4.0, .9)], 'Wood', 'maroon', 24)
    corona(m, esc @ T(0, -1.5, -1.6) @ A(.25, 0, 0) @ Matrix.Diagonal((1, 1.25, .4, 1)), 5.2)
    m.box(T(0, 26.8, BZ - .8), (30.5, 6.6, 1), 'Wood', 'wood', .25); m.box(T(0, 26.8, BZ - 1.2), (28.6, 4.9, .9), 'Wood', 'maroon', .1)
    # Cimborrio con la corona
    y = H + 10; m.box(T(0, y + 6, D / 2), (10, 13, 10), 'Plaster', 'plaster2', .2)
    for i in range(4): Q = T(0, y + 8.2, D / 2) @ A(0, i * PI / 2, 0); ventana(m, Q @ T(0, 0, -5), 4.6, 5.4)
    for x in (-1, 1):
        for z in (-1, 1): m.box(T(x * 5, y + 6, D / 2 + z * 5), (1.3, 13, 1.3), 'Wood', 'dark', .1)
    m.box(T(0, y + 12.6, D / 2), (13, 1, 13), 'Wood', 'dark', .15); m.lathe(T(0, y + 13, D / 2) @ A(0, 0, 0), [(8.8, 0), (4.6, 3.4), (1.6, 6.6)], 'Slate', 'roof', 4, False); corona(m, T(0, y + 19.4, D / 2), 4.6)
    chimenea(m, 31, H + 4, 42, 17); humo(M @ T(31, H + 24.5, 42), 1.15, 3).put()
    # Alfombra
    for y, z, L in ((.08, BZ - 13.6, 10.2), (.37, BZ - 7.1, 2.8), (.67, BZ - 4.4, 2.7), (F + .08, (BZ - 2.8 + 46) / 2, 48.8 - BZ)): m.box(T(0, y, z), (12, .14, L), 'Fabric', 'carpet', 0); [m.box(T(s * 5.5, y + .04, z), (.5, .14, L), 'Fabric', 'gold', 0) for s in (-1, 1)]
    interior(m, W, D, H, F, 5, vigas=6); m.box(T(0, F - .2, BZ / 2 + .5), (B * 2 - 3, .4, -BZ + 1), 'WoodPlanks', 'floor', 0)
    for z in (17, 40): rueda(m, T(0, H - 1, z), 6.5)
    # Podio de las tres estatuas
    pz = D - 10
    for x, h in ((0, 3.6), (-11, 2.0), (11, 2.6)): m.box(T(x, F + h / 2, pz), (10.4, h, 9), 'Marble', 'DCD6CA', .2); m.box(T(x, F + h + .15, pz), (10.8, .5, 9.4), 'Metal', 'gold', .1)
    m.box(T(0, F + .25, pz - .4), (37, .5, 13), 'Marble', '8A8690', .15)
    for x in (-19, 19): maceta(f'MacetaS{x}', 5).put(M @ T(x * 1.32, F, D - 6) @ Matrix.Scale(1.5, 4))
    for s in (-1, 1): m.box(T(s * (W / 2 - 2.2), H - 3.8, D / 2), (.5, .5, D - 10), 'Neon', 'glow', 0)
    m.put(M)
    for x in (-1, 1): hiedra(f'HiedraS{x}', 13, 5, 11 + x, 9, 90, 9).put(M @ T(x * 38, H - .6, -1.2)); maceta(f'MacetaE{x}', 7 + x).put(M @ T(x * 19.5, -.1, -6.5) @ Matrix.Scale(1.7, 4))
    hiedra('HiedraS3', 9, 4, 21, 7, 60, 7).put(M @ T(-13, E - 1, BZ - .8))
    # Letreros
    g = Gui(M @ T(0, 26.8, BZ - 1.7)); g.text(0, -.05, 'SALÓN DE LA FAMA', 3.15, 'F3DFA6', maxw=26.5); g.done()
    top10(M @ T(0, 0, D - 3.4), F); primeros(M @ T(W / 2 - 2.3, 0, D / 2 + .5) @ A(0, PI / 2, 0)); top50(M @ T(-W / 2 + 2.3, 0, D / 2 + .5) @ A(0, -PI / 2, 0))
    look = [('cap', 'happy'), ('girl', 'happy'), ('bean', 'wink')]
    for (x, h), (l, f), p in zip(((0, 3.6), (11, 2.6), (-11, 2.0)), look, range(3)):
        k = 1.35; S = M @ T(x, F + h + .4, pz) @ Matrix.Scale(k, 4); pose = dict(face=f, armR=(2.8, 0, .4) if p != 2 else (.1, 0, .15), armL=(2.8, 0, -.4) if p != 1 else (.1, 0, -.15), elR=.1, elL=.1); c = dict(G.CREW[l]); c['dress'] = [d for d in c['dress'] if d.__qualname__.split('.')[0] not in ('captain', 'beanie')]; cr = G.Crew(f'est{p}', S, c, pose, MODS)
        q = Mod(f'coronaE{p}', 0); corona(q, cr.head @ T(0, .62, 0), 1.35, 'red', 'FF6A5A'); q.put()
        g = Gui(M @ T(x, F + h / 2 + .1, pz - 4.56)); g.text(0, 0, ['1.º', '2.º', '3.º'][p], min(h * .62, 1.7), '6A4A1E'); g.done()
    for x, y, z, p, s in ((0, H - 4, 14, 6800, 28), (0, H - 4, 38, 7600, 28), (30, H - 5, 31, 5200, 24), (-30, H - 5, 31, 5200, 24)): luz(M, x, y, z, (1, .92, .81), p, s)
    luz(M, 0, 24, 30, (1, .93, .84), 4200, 22, False).matrix_world = C4 @ M @ T(0, 22, 26) @ A(0, PI, 0)
    luz(M, 0, 15, BZ - 6, (1, .72, .42), 900, 12)
    return m
def top10(M, F):
    m, cy = tablon('TablonTop10', 58, 14.6, 14.3, 4.6); m.put(M); g = Gui(M @ T(0, cy, -.72)); w, h = 58, 14.6
    t = Gui(M @ T(0, cy + h / 2 + 2.25, -.66)); t.rect(0, 0, 47, 3.9, 'panel', .5); t.text(0, -.05, 'TOP 10', 3.5, 'F3DFA6'); [t.crown(s * 14.5, -1.05, 4.2, 'D23A44', 'FF8A7A') for s in (-1, 1)]; t.done()
    f = (h - 2.6) / 5
    for i in range(10):
        g.capa(); x = -w / 4 if i < 5 else w / 4; y = h / 2 - .35 - f * (i % 5 + .5); g.rect(x, y, w / 2 - .9, f - .24, 'E3D6B6' if i % 2 == (i // 5) else 'ECE2C8', .3)
        g.text(x - 12.7, y, str(i + 1), 1.75, 'C43440' if i < 3 else '3A3F4C'); g.cara(x - 9.6, y, 1.95, i); g.crown(x - 9.6, y + .78, 1.25, 'D23A44', 'FF8A7A'); g.text(x - 7.9, y, NOMBRES[i], 1.42, '2A2E38', 'LEFT', 13); g.text(x + 13.2, y, f'{VICTORIAS[i]}', 1.6, 'C43440', 'RIGHT'); g.text(x + 10.0, y - .02, 'victorias', .72, '7A7264', 'RIGHT', bold=True) if False else None
    g.rect(0, -h / 2 + 1.05, w - .8, 1.8, 'maroon', .3); g.text(0, -h / 2 + 1.03, 'Tú: 3 victorias  ·  Te faltan 15 para la corona roja', 1.1, 'F3E7C8', maxw=54); g.done()
def titulo(M, y, w, txt, sub=None):
    m = Mod(f'titulo{txt}', .1); m.box(M @ T(0, y, .1), (w, 3.9, .8), 'Wood', 'wood', .2); m.box(M @ T(0, y, -.2), (w - 1.3, 2.8, .7), 'Wood', 'maroon', .08); m.put(); g = Gui(M @ T(0, y, -.56)); g.text(0, -.02, txt, 2.05, 'F3DFA6', maxw=w - 3); g.done()
def primeros(M):
    titulo(M, 31.6, 44, 'LOS PRIMEROS EN PASAR EL JUEGO'); m = Mod('MarcosPrimeros', .12); dias = ['27 dic 2026', '27 dic 2026', '28 dic 2026', '28 dic 2026', '28 dic 2026', '29 dic 2026', '30 dic 2026', '30 dic 2026', '2 ene 2027', '3 ene 2027']; orden = [3, 0, 12, 7, 20, 1, 33, 9, 15, 41]
    for i in range(10):
        x = (2 - i % 5) * 10.3; y = 24.4 if i < 5 else 11.6; m.box(M @ T(x, y, 0), (8.6, 8.6, .8), 'Metal', 'gold', .35); m.box(M @ T(x, y - 5.9, 0), (8.6, 2.7, .6), 'Wood', 'panel', .12)
        g = Gui(M @ T(x, y, -.42)); g.cara(0, 0, 7.2, orden[i] + 60); g.rect(-3.5, 3.5, 2.3, 2.3, 'maroon', 1.15); g.text(-3.5, 3.47, str(i + 1), 1.35, 'F3DFA6'); g.text(0, -5.45, NOMBRES[orden[i]], 1.12, 'white', maxw=7.9); g.text(0, -6.6, dias[i], .8, 'E0B860', bold=True); g.done()
    m.put()
def top50(M):
    titulo(M, 31.6, 30, 'TOP 50'); m = Mod('TablonTop50', .16); w, h, y = 53, 24.4, 16.6; m.box(M @ T(0, y, .1), (w + 2.6, h + 2.6, .9), 'Wood', 'wood', .25); m.box(M @ T(0, y, -.2), (w, h, .6), 'SmoothPlastic', 'cream', 0); m.put(); g = Gui(M @ T(0, y, -.52)); f = (h - .8) / 10; c = (w - .8) / 5
    for i in range(50):
        g.capa(); x = (i // 10 - 2) * c; q = h / 2 - .4 - f * (i % 10 + .5); g.rect(x, q, c - .4, f - .22, 'F2DFD0' if i < 10 else ('E6DABC' if i % 2 else 'EDE4CC'), .22); g.text(x - 4.25, q, str(i + 1), 1.0, 'C43440' if i < 10 else '5A5F6C'); g.cara(x - 2.55, q, 1.5, i); g.text(x - 1.5, q, NOMBRES[i], .98, '2A2E38', 'LEFT', 4.9); g.text(x + 4.85, q, str(VICTORIAS[i]), 1.0, 'C43440', 'RIGHT')
    g.done()

# Tienda -------------------------------------------------------------------------------------------------
def hacha(m, M):
    """Solo para el render: en el juego sale la suya, que es una unión y no se puede leer desde aquí."""
    m.tube([(0, 0, .95), (0, .04, -1), (0, -.04, -3.3)], [.17, .15, .16], 'Wood', '46322C', 8, M); m.tube([(0, 0, .75), (0, .03, -.5)], [.21, .2], 'Fabric', '6C4634', 8, M); m.lathe(M @ T(0, 0, 1.0) @ A(PI / 2, 0, 0), [(.12, -.15), (.26, 0), (.1, .2)], 'Metal', '929EB0', 8)
    pf = [(-3.35, .32), (-2.35, .32), (-2.3, -.4), (-1.35, -1.55), (-1.0, -2.35), (-2.2, -2.62), (-3.5, -2.5), (-4.55, -1.95), (-3.6, -1.05), (-3.35, -.4)]; m.prism(M @ A(0, -PI / 2, 0), [(-z, y) for z, y in pf][::-1] if False else [(z, y) for z, y in pf], .34, 'Metal', '929EB0', .1); m.lathe(M @ T(0, 0, -3.35) @ A(PI / 2, 0, 0), [(.3, 0), (.34, .1), (.34, .9), (.3, 1.0)], 'Metal', '545E72', 8)
    m.prism(M @ A(0, -PI / 2, 0), [(-1.55, -1.75), (-1.45, -1.95), (-2.6, -2.15), (-3.75, -1.95), (-3.7, -1.75), (-2.6, -1.92)], .38, 'Neon', '40B0FF')
def arma(id, M, largo):
    """Arma del juego, centrada en M, con la boca hacia -Z y del largo pedido."""
    if id == 'hacha': lo, hi = Vector((-.2, -2.6, -4.5)), Vector((.2, .3, 1.1))
    else:
        lo, hi = Vector((9,) * 3), Vector((-9,) * 3)
        for p in MODS['weapons'][id]:
            if p[5] >= .98 or p[0] == 'M': continue
            c = G.cf(p[7])
            for x in (-.5, .5):
                for y in (-.5, .5):
                    for z in (-.5, .5): v = c @ Vector((x * p[6][0], y * p[6][1], z * p[6][2])); lo = Vector(map(min, lo, v)); hi = Vector(map(max, hi, v))
    k = largo / (hi.z - lo.z); Q = M @ Matrix.Scale(k, 4) @ T(*(-(lo + hi) / 2))
    if id == 'hacha': m = Mod('hacha', .02); hacha(m, Q); m.put(coll=coleccion('Armas')); return k * (hi.y - lo.y)
    B = G.Builder('arma_' + id, .06, 2); G.weapon(B, MODS, id, Q); obs = B.done()
    for o in obs: [c.objects.unlink(o) for c in o.users_collection]; coleccion('Armas').objects.link(o)
    return k * (hi.y - lo.y)
def ficha(M, id, w=14, h=8.6):
    """Características del arma: lo que pone WeaponConfig, en tres barras, su poder y el precio."""
    f = FICHAS[id]; g = Gui(M); fuego = not f['combo']; tono = 'E0803A' if fuego else '3FA6A0'; golpe = f['Damage'] * f['Pellets'] if fuego else sum(c[0] for c in f['combo']) / len(f['combo']); ritmo = 1 / f['FireDelay'] if fuego else len(f['combo']) / sum(c[1] for c in f['combo']); alc = f['Range']
    g.rect(0, 0, w, h, '1B2029', .5); g.rect(0, h / 2 - 1.15, w - .5, 1.9, '2B3340', .35); g.rect(-w / 2 + .5, h / 2 - 1.15, .42, 1.5, tono, .15); g.text(-w / 2 + 1.05, h / 2 - 1.17, f['Name'], 1.42, 'white', 'LEFT', w - 6.4); g.rect(w / 2 - 2.55, h / 2 - 1.15, 4.2, 1.02, tono, .5); g.text(w / 2 - 2.55, h / 2 - 1.17, 'FUEGO' if fuego else 'CUERPO', .66, '1B2029')
    esc = lambda v, mx: max(1, min(10, round(math.sqrt(v / mx) * 10))); coma = lambda v: f'{v:.1f}'.replace('.', ',')
    for j, (t, n, v) in enumerate((('DAÑO', esc(golpe, 130), f'{golpe:.0f}'), ('RITMO', esc(ritmo, 14), coma(ritmo) + '/s'), ('ALCANCE', esc(alc, 420), f'{alc:.0f}'))):
        g.capa(.06); y = h / 2 - 2.85 - j * 1.12; g.text(-w / 2 + .75, y, t, .74, 'B9C2D0', 'LEFT', 3.3)
        for i in range(10): g.rect(-w / 2 + 4.7 + i * .63, y, .51, .68, tono if i < n else '39414F', .1)
        g.text(w / 2 - .75, y, v, .82, 'white', 'RIGHT')
    g.rect(0, h / 2 - 5.72, w - 1.3, .06, '465062'); g.text(-w / 2 + .75, h / 2 - 6.28, f['AltName'], .86, 'F0C868', 'LEFT', 8.0); g.text(-w / 2 + .75, h / 2 - 6.85, f['AltText'], .56, 'C9D0DB', 'LEFT', bold=True, wrap=8.3, gap=.92); g.rect(w / 2 - 2.55, -h / 2 + 1.25, 4.2, 1.6, '4C9A52', .4); g.text(w / 2 - 2.55, -h / 2 + 1.23, 'R$ 800', 1.02, 'white', maxw=3.7); g.done()
def tienda(M):
    W, D, L, H = 84, 54, 23, 38; m = Mod('Tienda', .14); F = 1.2; ZP = 43
    m.box(T(0, -1.6, D / 2), (W + 4.5, 5, D + 4.5), 'Slate', 'stone2', .35); m.box(T(0, -.4, -4), (27, 2, 4.4), 'Slate', 'stone', .2)
    pared(m, T(0, 0, .75), W, H, 1.5, [(0, 0, 20, 15.6), (27, 4.4, 20, 10.6), (-27, 4.4, 20, 10.6)], 'Plaster', 'plaster'); m.box(T(0, H / 2, D - .75), (W, H, 1.5), 'Plaster', 'plaster', 0)
    m.box(T(W / 2 - .75, H / 2, D / 2), (1.5, H, D), 'Plaster', 'plaster', 0); pared(m, T(-W / 2 + .75, 0, D / 2) @ A(0, -PI / 2, 0), D, H, 1.5, [(ZP - D / 2, 0, 10, 14)], 'Plaster', 'plaster')
    entramado(m, W, D, H, L + .6)
    for i in range(6): ventana(m, T((i - 2.5) * 13.2, 29, 0), 6, 6.8)
    for s in (-1, 1):
        for i in range(4): ventana(m, T(s * W / 2, 29, (i + .5) / 4 * D) @ A(0, -s * PI / 2, 0), 5.4, 6.8)
        # Escaparates: huecos de verdad, con marco y toldo a rayas
        x = s * 27
        for q in (-1, 1): m.box(T(x + q * 10.3, 9.7, -.3), (1, 11.6, 1.8), 'Wood', 'dark', .1)
        m.box(T(x, 15.5, -.3), (22, 1, 1.8), 'Wood', 'dark', .1); m.box(T(x, 3.9, -.7), (22.6, 1, 2.6), 'Slate', 'sill', .14); m.box(T(x, 9.7, 0), (.45, 10.6, .45), 'Wood', 'dark', 0); m.box(T(x, 9.7, .5), (20, 10.6, .1), 'Glass', '8FB0C4', 0); m.box(T(s * 11, 8.4, -.3), (1.7, 16.6, 1.9), 'Wood', 'dark', .14)
        for i in range(9): c = 'teal' if i % 2 == 0 else 'cream'; m.box(T(x + (i - 4) * 2.55, 16.3, -3) @ A(-.42, 0, 0), (2.55, .35, 6.4), 'Fabric', c, 0); m.box(T(x + (i - 4) * 2.55, 14.35, -5.92), (2.55, 1.5, .2), 'Fabric', c, 0)
        for i in range(3): m.box(T(x + (i - 1) * 6.3, 2.0, -2.6), (5, 1.9, 2.2), 'Wood', 'wood', .12); pita(f'Jard{s}{i}', i + s, 11, 2.4, '4F8A56').put(M @ T(x + (i - 1) * 6.3, 2.8, -2.6))
    m.box(T(0, 16.4, -.6), (24.5, 1.7, 2.4), 'Slate', 'sill', .2); m.box(T(0, 20.4, -1.5), (31, 5.4, 1), 'Wood', 'wood', .25); m.box(T(0, 20.4, -1.9), (29.2, 3.9, .9), 'Wood', 'teal', .1); g = Gui(M @ T(0, 20.4, -2.4)); g.text(0, -.05, 'TIENDA', 3.2, 'F6E8C0'); g.done()
    tejado(m, T(0, H + .3, D / 2), W, D, 9, hileras=7, vuelo=3); [triangulo(m, T(s * (W / 2 - .8), H, D / 2) @ A(0, PI / 2, 0), D, 9, 1.5) for s in (-1, 1)]
    chimenea(m, -24, H + 2, 36, 17); humo(M @ T(-24, H + 22, 36), 1.05, 5).put()
    # Letrero de bandera, con bombillas
    x = -W / 2 - .6; m.box(T(x, 27.4, -5), (.6, .6, 11), 'Metal', 'iron', .08); m.tube([(x, 23.5, -1), (x, 26, -3), (x, 27.3, -6)], .2, 'Metal', 'iron', 5); [m.tube([(x, 27.3, z), (x, 25.2, z)], .12, 'Metal', 'iron', 4) for z in (-3, -9)]; m.box(T(x, 21.8, -6), (1.1, 7, 9.4), 'Wood', 'maroon', .2)
    for s in (-1, 1):
        for a in range(5): [m.lathe(T(x + s * .5, 21.8 + q * 2.9, -6 + (a - 2) * 2.05) @ A(0, 0, -s * PI / 2), [(.36, 0), (.3, .25), (.02, .36)], 'Neon', 'FFC23C', 6) for q in (-1, 1)]
        for a in (-1, 0, 1): [m.lathe(T(x + s * .5, 21.8 + a * 1.45, -6 + q * 4.1) @ A(0, 0, -s * PI / 2), [(.36, 0), (.3, .25), (.02, .36)], 'Neon', 'FFC23C', 6) for q in (-1, 1)]
        g = Gui(M @ T(x + s * .6, 21.8, -6) @ A(0, -s * PI / 2, 0)); g.text(0, 0, 'Armas', 2.25, 'FF6A5E'); g.done()
    # Por dentro
    interior(m, W, D, L, F, 3, 'ECE1C6', 5, '3F6B70', (ZP - D / 2, 10, 14)); [m.box(T(0, .1 + i * .6, z), (13, .14, l), 'Fabric', '356A70', 0) for i, z, l in ((0, -10, 8), (1, -4, 4.2))]; m.box(T(0, F + .08, 18), (13, .14, 37), 'Fabric', '356A70', 0)
    huecos = [('pistola', 'I', 0), ('trabuco', 'I', 1), ('r15', 'I', 2), ('metralleta', 'F', 31.4), ('ak47', 'F', 14.6), ('rifle', 'F', -14.6), ('arponera', 'F', -31.4), ('ancla', 'D', 1), ('sable', 'D', 0)]
    for id, lado, k in huecos:
        if lado == 'I': Q = T(W / 2 - 2.1, F, 9.8 + k * 16.7) @ A(0, PI / 2, 0)
        elif lado == 'D': Q = T(-W / 2 + 2.1, F, 9.8 + k * 16.7) @ A(0, -PI / 2, 0)
        else: Q = T(k, F, D - 2.1)
        m.box(Q @ T(0, 9.8, -.1), (15.2, 18.6, .5), 'WoodPlanks', '7FA8A2', 0); [m.box(Q @ T(s * 7.8, 9.8, -.5), (.9, 19, 1.3), 'Wood', 'wood', .1) for s in (-1, 1)]; m.box(Q @ T(0, 18.9, -.6), (16.4, 1, 1.7), 'Wood', 'wood', .1); m.box(Q @ T(0, 18.2, -1.2), (12, .35, .5), 'Neon', 'glow', 0); m.box(Q @ T(0, 5.6, -.75), (14.6, 9.2, .6), 'Wood', 'wood', .15)
        ficha(M @ Q @ T(0, 5.6, -1.08), id); g = {'pistola': 9, 'metralleta': 10.5, 'arponera': 11.6}.get(id, 12.4); inc = .16 if FICHAS[id]['combo'] else .06
        arma(id, M @ Q @ T(0, 14, -1.9) @ A(0, 0, -inc) @ A(0, PI / 2, 0), g); [m.tube([Q @ Vector((s * 2.2, 13.2, -.2)), Q @ Vector((s * 2.2, 13.2, -2.1)), Q @ Vector((s * 2.2, 13.9, -2.3))], .16, 'Metal', 'gold', 5) for s in (-1, 1)]; luz(M @ Q, 0, 17.6, -5.5, (1, .9, .76), 420, 8)
    # Las dos que más se lucen, junto a la entrada y vueltas hacia la alfombra
    for s, id in ((1, 'espada'), (-1, 'hacha')):
        B = T(s * 20, F, 19) @ A(0, s * .95, 0); m.lathe(B, [(5.0, 0), (5.0, .5), (4.4, .8), (4.2, 2.0), (4.6, 2.4), (4.6, 2.9)], 'Marble', 'DCD6CA', 16, False); m.lathe(B @ T(0, 2.9, 0), [(3.9, 0), (3.9, .16)], 'Neon', '7D62DC' if id == 'espada' else '4A9CDC', 16, False); arma(id, M @ B @ T(0, 10.1, 0) @ A(0, 0 if id == 'espada' else PI / 2, 0) @ A(PI / 2, 0, 0), 12.4)
        Q = B @ T(0, 0, -7.4); m.box(Q @ T(0, 1.2, .6), (1.4, 2.4, 1.2), 'Wood', 'dark', .1); m.box(Q @ T(0, 3.9, 0) @ A(.75, 0, 0), (10.9, 6.9, .6), 'Wood', 'wood', .15); ficha(M @ Q @ T(0, 3.9, 0) @ A(.75, 0, 0) @ T(0, 0, -.33) @ Matrix.Scale(.74, 4), id); luz(M @ B, 0, 20, -3, (1, .93, .86), 1100, 5)
    # Mostrador y Tomasa, en el centro del fondo, sin tapar ninguna ficha
    z = D - 10.5; m.box(T(0, F + 1.6, z), (10, 3.2, 2.8), 'WoodPlanks', 'wood', .15); m.box(T(0, F + 3.45, z), (11.2, .6, 3.8), 'Wood', 'dark', .15); [m.box(T(s * 2.45, F + 1.6, z - 1.5), (4.2, 2.1, .3), 'Wood', 'teal', .1) for s in (-1, 1)]; m.lathe(T(3.9, F + 3.75, z), [(.7, 0), (.7, .15), (.55, .5), (.1, .75)], 'Metal', 'gold', 10); m.box(T(-3.6, F + 4.1, z) @ A(0, .3, 0), (2.4, .7, 1.7), 'Leather', 'maroon', .1)
    m.box(T(0, F + .5, D - 5.2), (9, 1, 6), 'WoodPlanks', 'wood', .1); persona('Tomasa', M @ T(0, F + 1, D - 6)); rueda(m, T(0, F + 13.2, D - 2.6) @ A(PI / 2, 0, 0), 3.4, 0, 0)
    for i in range(8): a = i / 8 * 2 * PI; c = T(0, F + 13.2, D - 2.6); m.tube([c @ Vector((0, 0, 0)), c @ Vector((math.cos(a) * 4.5, math.sin(a) * 4.5, 0))], .26, 'Wood', 'wood', 6)
    # Puerta al campo de tiro, que ya presta todas las armas para probarlas
    Q = T(-W / 2, 0, ZP) @ A(0, -PI / 2, 0)
    for s in (-1, 1): m.box(Q @ T(s * 5.4, 7.6, -.9), (1.1, 15, 3), 'Wood', 'dark', .12)
    m.box(Q @ T(0, 14.8, -.9), (12.6, 1.3, 3.2), 'Wood', 'dark', .12); m.box(Q @ T(0, 18.3, -1.9), (15.4, 4.6, .7), 'Wood', 'wood', .2); m.box(Q @ T(0, 18.3, -2.2), (14.2, 3.5, .5), 'Wood', 'panel', 0); g = Gui(M @ Q @ T(0, 18.3, -2.47)); g.text(0, .55, 'CAMPO DE TIRO', 1.45, 'F6E8C0', maxw=13); g.text(0, -.9, 'Prueba gratis cualquier arma', .78, 'E8C27A', maxw=13, bold=True); g.done()
    for z, r in ((13, 5), (36, 5)): rueda(m, T(0, L - .6, z), r, 8, 2)
    m.put(M)
    for x, y, z, p, s in ((0, L - 3, 14, 7200, 34), (0, L - 3, 38, 7200, 34)): luz(M, x, y, z, (1, .93, .83), p, s)
    luz(M, 0, 9, 26, (1, .93, .84), 1500, 40).matrix_world = C4 @ M @ T(0, 3, 26) @ A(PI / 2, 0, 0)
    luz(M, 0, 12, -7, (1, .74, .44), 500, 16)
    hiedra('HiedraT1', 15, 6, 31, 10, 100, 10).put(M @ T(34, H - 1, -1.2)); hiedra('HiedraT2', 9, 4, 32, 8, 60, 7).put(M @ T(-13, H - 1, -1.2)); hiedra('HiedraT3', 6, 3, 33, 7, 40, 5).put(M @ T(-24, H + 17.5, 32.4)); maceta('MacetaT', 9)
    for s in (-1, 1): Mod.todos['MacetaT'].put(M @ T(s * 13.4, -.1, -4.4) @ Matrix.Scale(1.35, 4))
    return m
def persona(name, M):
    """Un personaje del juego, tal como está en NpcModels."""
    d = MODS['people'][name]; B = G.Builder('npc_' + name, .08, 2); bones = dict(Cabeza=T(0, 4.8, 0), BrazoL=T(-1.47, 3.7, 0), BrazoR=T(1.47, 3.7, 0), ManoL=T(-1.47, 2, 0), ManoR=T(1.47, 2, 0), PiernaL=T(-.5, 2, 0), PiernaR=T(.5, 2, 0))
    for p in d['pieces']:
        if p[5] < .98: B.add(p[0], p[6], M @ bones.get(p[2], Matrix()) @ G.cf(p[7]), p[4], p[3], p[5])
    return B.done()
