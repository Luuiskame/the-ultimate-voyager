"""Piezas que se repiten por todo el lobby. Una malla cada una; se colocan muchas veces."""
from base import *
R = random.Random

# Naturaleza ------------------------------------------------------------------------------------------
def losas(k=6):
    out = []
    for i in range(k):
        r = R(i * 11 + 5); m = Mod(f'Losa{i+1}', 0); n = r.choice([7, 8, 8, 9]); w, d = r.uniform(4.6, 5.8), r.uniform(3.6, 4.8)
        angs = [(j + r.uniform(-.26, .26)) / n * 2 * PI for j in range(n)]; rad = [r.uniform(.86, 1.08) for _ in range(n)]
        def ring(s, y): return [(math.cos(a) * w * q * s, y + (r.uniform(-.05, .05) if y > .3 else 0), math.sin(a) * d * q * s) for a, q in zip(angs, rad)]
        vs = ring(1.0, -.6) + ring(1.02, .22) + ring(.93, .52) + [(0, .56, 0)]; fs = []
        for a in range(2):
            for j in range(n): q = (j + 1) % n; fs.append((a * n + j, a * n + n + j, a * n + n + q, a * n + q))
        for j in range(n): fs.append((2 * n + j, 3 * n, 2 * n + (j + 1) % n))
        m.raw(vs, fs, 'Slate', 'slab'); out.append(m)
    return out
def roca(name, bloques, seed=1):
    """Roca de bloques con una capa de césped que asoma por el borde. bloques = [(x,z,ancho,fondo,alto,giro)]"""
    r = R(seed); m = Mod(name, .5)
    for x, z, w, d, h, yaw in bloques:
        M = T(x, 0, z) @ A(0, yaw, 0); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=2, use_grid_fill=True)
        for v in bm.verts:
            t = 1 if v.co.y < .4 else .95; q = 1 + r.uniform(-.045, .045); v.co = Vector((v.co.x * w * t * q, (v.co.y + .5) * (h + 6) - 6 + (r.uniform(-.3, .3) if abs(v.co.y) < .4 else 0), v.co.z * d * t * (1 + r.uniform(-.045, .045))))
        bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .9], offset=.6, segments=1, affect='EDGES', clamp_overlap=True); m._bm(bm, 'Slate', r.choice(['stone', 'stone', 'stone2']), M)
        n = 6; pts = []   # borde de césped irregular
        for side in range(4):
            for j in range(n):
                t = j / n - .5; q = r.uniform(.0, .5); a = (w * .49 + q, d * .49 + q); pts.append([(t * 2 * a[0], -a[1]), (a[0], t * 2 * a[1]), (-t * 2 * a[0], a[1]), (-a[0], -t * 2 * a[1])][side])
        k = len(pts); vs = [(p[0], h - r.uniform(.5, 1.5), p[1]) for p in pts] + [(p[0], h + .25, p[1]) for p in pts] + [(p[0] * .93, h + .6, p[1] * .93) for p in pts] + [(0, h + .7, 0)]; fs = []
        for a in range(2):
            for j in range(k): q = (j + 1) % k; fs.append((a * k + j, a * k + k + j, a * k + k + q, a * k + q))
        for j in range(k): fs.append((2 * k + j, 3 * k, 2 * k + (j + 1) % k))
        m.raw(vs, fs, 'Grass', 'grass', M)
    return m
def palmera(name, seed, alto=30):
    r = R(seed); m = Mod(name, 0); pts = []; rad = []; lx, lz = r.uniform(-4, 4), r.uniform(-4, 4); k = 9
    for i in range(k + 1): t = i / k; pts.append((lx * t * t, -2 + (alto + 2) * t, lz * t * t)); rad.append(1.5 - .75 * t + (.5 if i == 0 else 0) + (.12 if i % 2 else 0))
    m.tube(pts, rad, 'Wood', '8C7A66', 7); top = Vector(pts[-1])
    for j in range(11):
        ya = j / 11 * 2 * PI + r.uniform(-.2, .2); up = r.uniform(.15, .75) if j % 3 else -.25; L = r.uniform(12, 15); n = 6; prev = None; vs = []; fs = []; p = Vector((0, 0, 0)); el = up
        for i in range(n + 1):
            t = i / n; w = 2.3 * math.sin(PI * min(1, .16 + t * .9)) ** .8 * (1 if i % 1 == 0 else .7) + .06; droop = -.55 * w * .6
            vs += [(p.x, p.y + .12, 0), (p.x + (.9 if i < n else 0), p.y + droop, w), (p.x + (.9 if i < n else 0), p.y + droop, -w)]
            if i: a = (i - 1) * 3; b = i * 3; fs += [(a, b, b + 1, a + 1), (a, a + 2, b + 2, b)]
            p += Vector((math.cos(el) * L / n, math.sin(el) * L / n, 0)); el -= .27 + .06 * i
        m.raw(vs, fs, 'LeafyGrass', 'leaf2' if j % 2 else 'leaf', T(*top) @ A(0, ya, 0))
    for j in range(3): a = j * 2.1; m.lathe(T(top.x + math.cos(a) * 1.1, top.y - 1.5, top.z + math.sin(a) * 1.1), [(.05, 0), (.7, .4), (.75, 1), (.3, 1.5)], 'Wood', '5E4634', 6)
    return m
def arbol_seco(name, seed, alto=22):
    r = R(seed); m = Mod(name, 0)
    def rama(p, d, L, q, prof):
        pts = [p]; k = 4
        for i in range(k): d = (d + Vector((r.uniform(-.24, .24), r.uniform(-.02, .2), r.uniform(-.24, .24)))).normalized(); pts.append(pts[-1] + d * L / k)
        m.tube(pts, [q * (1 - .75 * i / k) for i in range(k + 1)], 'Wood', '8B8A92', 5 if prof else 6)
        if prof < 3:
            for j in range(3 if prof == 0 else 2):
                i = r.choice([1, 2, 3]) if prof else 1 + j; a = r.uniform(0, 6.28); e = (d * .55 + Vector((math.cos(a), r.uniform(.25, .7), math.sin(a))) * .8).normalized(); rama(pts[i], e, L * r.uniform(.45, .62), q * (1 - .75 * i / k) * .72, prof + 1)
    rama(Vector((0, -1, 0)), Vector((r.uniform(-.12, .12), 1, r.uniform(-.12, .12))), alto * .8, 1.05, 0); return m
def pita(name, seed, k=13, L=4.6, col='4A6E66'):
    """Mata de hojas en punta, como las de la captura."""
    r = R(seed); m = Mod(name, 0)
    for j in range(k):
        ya = j / k * 2 * PI * 1.62 + r.uniform(-.2, .2); el = .55 + .8 * (j / k); q = L * r.uniform(.75, 1.05); vs = []; fs = []; p = Vector((0, -.2, 0)); n = 4
        for i in range(n + 1): t = i / n; w = .36 * (1 - t) ** .7 + .02; vs += [(p.x, p.y - .1, 0), (p.x, p.y + .08, w), (p.x, p.y + .08, -w)]; p += Vector((math.cos(el), math.sin(el), 0)) * q / n; el -= .16
        for i in range(n): a, b = i * 3, i * 3 + 3; fs += [(a, b, b + 1, a + 1), (a, a + 2, b + 2, b)]
        m.raw(vs, fs, 'LeafyGrass', col, A(0, ya, 0))
    return m
def hiedra(name, w, h, seed, cuelga=6, masa=70, tiras=8):
    """Hiedra pegada a una pared (en el plano de M, hacia -Z): una mata arriba y tiras que cuelgan."""
    r = R(seed); m = Mod(name, 0)
    def hoja(x, y, z, s, col):
        a = r.uniform(-.9, .9); c, q = math.cos(a), math.sin(a); f = r.uniform(.12, .3) * s
        pt = [(0, s * .62), (-s * .42, 0), (0, -s * .7), (s * .42, 0)]; vs = [(x + u * c - v * q, y + u * q + v * c, z - (f if abs(u) < .01 else 0)) for u, v in pt]; m.raw(vs, [(0, 1, 2), (0, 2, 3)], 'LeafyGrass', col)
    for i in range(masa):
        t = r.uniform(-1, 1); e = (1 - abs(t) ** 2.2); hoja(t * w / 2, -r.uniform(0, 1) ** 1.6 * h * e + r.uniform(-.2, .6), -r.uniform(.1, .7), r.uniform(.8, 1.35), r.choice(['leaf', 'leaf', 'leaf2']))
    for k in range(tiras):
        x = (k + .5 + r.uniform(-.35, .35)) / tiras * w - w / 2; L = cuelga * r.uniform(.45, 1); n = int(L / .62); dx = r.uniform(-.03, .03)
        m.tube([(x, 0, -.25), (x + dx * L, -L, -.25)], .05, 'LeafyGrass', 'leaf', 3)
        for i in range(n): hoja(x + dx * i * .62 + (.24 if i % 2 else -.24), -i * .62 - .3, -.3, r.uniform(.55, .85) * (1 - .35 * i / n), r.choice(['leaf', 'leaf2']))
    return m

# Arquitectura ----------------------------------------------------------------------------------------
def ventana(m, M, w, h, luz=True, cols=2, filas=2, repisa=True, vidrio='amber'):
    """Ventana encendida con dintel y repisa de pizarra. M = centro, en la cara de la pared, mirando a -Z."""
    # El cristal asoma un poco de la pared: a ras de ella, los dos parpadean al moverse
    m.box(M @ T(0, 0, .05), (w, h, .3), 'Neon' if luz else 'Glass', vidrio if luz else '8FB0C4', 0)
    for s in (-1, 1): m.box(M @ T(s * (w / 2 + .3), 0, -.2), (.7, h + .3, .9), 'Wood', 'dark', .06)
    for i in range(1, cols): m.box(M @ T((i / cols - .5) * w, 0, -.12), (.26, h, .4), 'Wood', 'wood', 0)
    for i in range(1, filas): m.box(M @ T(0, (i / filas - .5) * h, -.12), (w, .26, .36), 'Wood', 'wood', 0)
    m.box(M @ T(0, h / 2 + .62, -.42), (w + 2.6, 1.25, 1.5), 'Slate', 'sill', .14)
    if repisa: m.box(M @ T(0, -h / 2 - .4, -.55), (w + 2.2, .75, 1.8), 'Slate', 'sill', .12)
def pared(m, M, w, h, g, huecos, mat, col, bev=.0):
    """Pared con huecos rectangulares. M = centro de abajo. huecos = [(x centro, y abajo, ancho, alto)]"""
    xs = sorted({-w / 2, w / 2, *[x - a / 2 for x, y, a, b in huecos], *[x + a / 2 for x, y, a, b in huecos]})
    for a, b in zip(xs, xs[1:]):
        cx = (a + b) / 2; libres = [(0, h)]
        for x, y, q, k in huecos:
            if abs(cx - x) < q / 2: libres = [s for l in libres for s in ((l[0], min(l[1], y)), (max(l[0], y + k), l[1])) if s[1] - s[0] > .01]
        for y0, y1 in libres: m.box(M @ T(cx, (y0 + y1) / 2, 0), (b - a, y1 - y0, g), mat, col, bev)
def farol_colgado(m, M, s=1):
    """Farolito de hierro; M = de dónde cuelga."""
    m.tube([M @ Vector((0, 0, 0)), M @ Vector((0, -.7 * s, 0))], .07, 'Metal', 'iron', 4)
    Q = M @ T(0, -.7 * s, 0); m.lathe(Q @ T(0, -.55 * s, 0), [(.95 * s, 0), (.75 * s, .22 * s), (.18 * s, .6 * s)], 'Metal', 'iron', 6, False); m.lathe(Q @ T(0, -2.2 * s, 0), [(.55 * s, 0), (.72 * s, 1.65 * s)], 'Neon', 'glow', 6, False)
    for i in range(6): a = i / 6 * 2 * PI + PI / 6; m.tube([Q @ Vector((math.cos(a) * .58 * s, -2.25 * s, math.sin(a) * .58 * s)), Q @ Vector((math.cos(a) * .78 * s, -.5 * s, math.sin(a) * .78 * s))], .06 * s, 'Metal', 'iron', 4)
    m.lathe(Q @ T(0, -2.5 * s, 0), [(.3 * s, 0), (.72 * s, .3 * s)], 'Metal', 'iron', 6, False)
def farola():
    """Farola de hierro, 4 personajes de alto."""
    m = Mod('Farola', .08); m.lathe(Matrix(), [(1.5, -.5), (1.5, .5), (1.05, .9), (.8, 2.6), (.45, 3.2)], 'Metal', 'iron', 8, False); m.lathe(T(0, 3, 0), [(.42, 0), (.34, 11)], 'Metal', 'iron', 8); m.lathe(T(0, 9.6, 0), [(.42, 0), (.62, .25), (.42, .5)], 'Metal', 'iron', 8)
    Q = T(0, 14, 0); m.lathe(Q, [(.3, 0), (1.1, .5), (1.2, .8)], 'Metal', 'iron', 6, False); m.lathe(Q @ T(0, .8, 0), [(1.0, 0), (1.45, 3.2)], 'Neon', 'glow', 6, False)
    for i in range(6): a = i / 6 * 2 * PI + PI / 6; m.tube([(math.cos(a) * 1.05, 14.8, math.sin(a) * 1.05), (math.cos(a) * 1.52, 18.05, math.sin(a) * 1.52)], .11, 'Metal', 'iron', 4)
    m.lathe(Q @ T(0, 4, 0), [(1.85, 0), (1.7, .3), (.55, 1.3), (.3, 1.4)], 'Metal', 'iron', 6, False); m.lathe(Q @ T(0, 5.3, 0), [(.12, 0), (.3, .35), (.05, .9)], 'Metal', 'iron', 6); return m
def corona(m, M, w, col='gold', gem='red'):
    """Corona en relieve. M = centro de su base, de cara a -Z."""
    n = 5; r = w / 2; h = w * .34; vs = []; fs = []; k = n * 4
    for i in range(k + 1):
        a = i / k * 2 * PI; pic = [1.0, .5, .32, .5][i % 4]; y = h * (.55 + .75 * pic); q = 1 + .1 * pic
        vs += [(math.sin(a) * r, 0, -math.cos(a) * r), (math.sin(a) * r * q, y, -math.cos(a) * r * q), (math.sin(a) * r * .86, 0, -math.cos(a) * r * .86), (math.sin(a) * r * q * .9, y, -math.cos(a) * r * q * .9)]
    for i in range(k): a, b = i * 4, i * 4 + 4; fs += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 3, a + 3), (a + 3, b + 3, b + 2, a + 2), (a + 2, b + 2, b, a)]
    m.raw(vs, fs, 'Metal', col, M); m.lathe(M, [(r * 1.04, 0), (r * 1.05, h * .22)], 'Metal', col, 20)
    for i in range(n): a = i / n * 2 * PI; m.lathe(M @ T(math.sin(a) * r * 1.1, h * 1.26, -math.cos(a) * r * 1.1), [(.02, 0), (w * .045, w * .04), (.02, w * .085)], 'Neon', gem, 6, False); m.box(M @ T(math.sin(a + .63) * r * 1.03, h * .34, -math.cos(a + .63) * r * 1.03) @ A(0, -(a + .63), 0) @ A(0, 0, PI / 4), (w * .07, w * .07, w * .05), 'Neon', gem, 0)
def tablon(name, w, h, sube, cresta=0, col='maroon'):
    """Tablón de feria con bombillas. M = suelo, se lee desde -Z. Devuelve (módulo, y del centro del papel)."""
    m = Mod(name, .16); e = 2.6; H = h + e * 2 + cresta; cy = sube + h / 2; my = sube - e + H / 2
    for s in (-1, 1): m.box(T(s * (w / 2 + e * .4), (sube + H) / 2 - 1.6, 1.2), (2.2, sube + H + 1, 2.2), 'Wood', col); m.lathe(T(s * (w / 2 + e * .4), sube + H - 1.6, 1.2), [(1.75, 0), (1.9, 1.5), (1.3, 2)], 'Metal', '9A5C3E', 8, False)
    m.box(T(0, my, .2), (w + e * 2, H, 1.6), 'Wood', col, .25)
    def bulb(x, y): m.lathe(T(x, y, -.6) @ A(-PI / 2, 0, 0), [(.72, 0), (.72, .16), (.5, .5), (.02, .62)], 'Neon', 'FFC23C', 8)
    nx = max(3, round(w / 6.5)); ny = max(2, round(H / 6.5))
    for i in range(nx + 1):
        for s in (-1, 1): bulb((i / nx - .5) * (w + e), my + s * (H - e) / 2)
    for i in range(1, ny):
        for s in (-1, 1): bulb(s * (w + e) / 2, my + (i / ny - .5) * (H - e))
    m.box(T(0, cy, -.55), (w, h, .3), 'SmoothPlastic', 'cream', 0); return m, cy
def tejado(m, M, w, d, h, col='roof', vuelo=2, hileras=7, g=.8, lados=True):
    """Tejado a dos aguas con la cumbrera a lo largo de X, en hileras de tejas. M = centro, a la altura del alero."""
    for s in (0, PI):
        Q = M @ A(0, s, 0); run = d / 2 + vuelo; L = math.hypot(run, h * run / (d / 2)); an = math.atan2(h, d / 2)
        for i in range(hileras):
            t = (i + .5) / hileras; z = -run + run * t; y = -vuelo * h / (d / 2) + t * h * run / (d / 2); a = w + vuelo * 2; k = max(3, round(a / 6.5)); u = a / k; corre = .5 if i % 2 else 0
            for j in range(k + (1 if corre else 0)):
                x0 = max(-a / 2, -a / 2 + (j - corre) * u); x1 = min(a / 2, -a / 2 + (j + 1 - corre) * u); m.box(Q @ T((x0 + x1) / 2, y + .35 + m.rng.uniform(-.07, .07), z) @ A(-an - .05, 0, 0), (x1 - x0 - .08, g, L / hileras + .6), 'Slate', m.rng.choice([col, col, 'roof2', '486377']), 0)
    m.box(M @ T(0, h + .7, 0), (w + vuelo * 2 + .5, 1.1, 2.2), 'Wood', 'dark')
def humo(M, s=1, seed=1):
    r = R(seed); m = Mod(f'Humo{seed}', 0)
    for i in range(7): t = i / 6; q = s * (1.4 + 3 * t); m.lathe(M @ T(r.uniform(-1, 1) * 2 * t + 2.5 * t, i * 1.7 * s, r.uniform(-1, 1) * t), [(max(.02, q * math.sin(PI * k / 10)), -q * math.cos(PI * k / 10)) for k in range(11)], 'Humo', '3A3742', 20)
    return m
def banco():
    m = Mod('Banco', .1); m.tube([(-4.2, 1.35, 0), (4.2, 1.35, 0)], 1.05, 'Wood', '7A5A44', 8)
    m.box(T(0, 2.25, 0), (8, .35, 1.7), 'WoodPlanks', 'light', .08)
    for s in (-1, 1): m.box(T(s * 2.8, .25, 0), (1, 1.2, 2.3), 'Wood', 'dark')
    return m
def hoguera():
    m = Mod('Hoguera', .1); r = R(4)
    for i in range(11): a = i / 11 * 2 * PI; m.box(T(math.cos(a) * 4, .45, math.sin(a) * 4) @ A(0, -a + r.uniform(-.3, .3), r.uniform(-.1, .1)), (1.7, 1.5 + r.uniform(-.2, .4), 2.1), 'Slate', r.choice(['stone', 'stone2']), .3)
    m.cyl(T(0, 0, 0), 3.4, .35, 'Slate', '2B2A30', 10)
    for i in range(5): a = i / 5 * 2 * PI + .3; m.tube([(math.cos(a) * 2.7, .3, math.sin(a) * 2.7), (math.cos(a + .2) * -.3, 3.2, math.sin(a + .2) * -.3)], .42, 'Wood', '4E372C', 6)
    for i, (q, h, c) in enumerate(((1.5, 4.4, 'D9581E'), (1.25, 2.9, 'F08A2A'), (1.0, 1.7, 'FFC04A'))):
        for j in range(3 + i * 2): a = j / (3 + i * 2) * 2 * PI + i; m.lathe(T(math.cos(a) * (.5 + i * .62), .4, math.sin(a) * (.5 + i * .62)) @ A(math.sin(a) * .12, 0, -math.cos(a) * .12), [(q * .35, 0), (q * .6, h * .22), (q * .36, h * .6), (.02, h * r.uniform(.8, 1.1))], 'Neon', c, 6)
    return m
def guirnalda(m, a, b, cae=3, n=9, bombilla=.42):
    a, b = Vector(a), Vector(b); pts = [a.lerp(b, i / 16) - Vector((0, cae * (1 - (2 * i / 16 - 1) ** 2), 0)) for i in range(17)]; m.tube(pts, .07, 'Metal', 'iron', 4)
    for i in range(1, n): t = i / n; p = a.lerp(b, t) - Vector((0, cae * (1 - (2 * t - 1) ** 2), 0)); m.lathe(T(p.x, p.y - .95, p.z), [(.05, 0), (bombilla, .28), (bombilla, .55), (bombilla * .5, .8), (.14, .92)], 'Neon', 'glow', 8)
def maceta(name, seed):
    m = pita(name, seed, 15, 4.4, '4F7A58')
    for k, g in list(m.g.items()): g['v'] = [(x, y, z + 2.2) for x, y, z in g['v']]
    m.lathe(Matrix(), [(1.2, 0), (1.55, 2.0), (1.85, 2.05), (1.85, 2.6), (1.5, 2.6), (1.4, 2.2)], 'Slate', '9A6A50', 10, False); return m
def barril():
    m = Mod('Barril', .05); m.lathe(Matrix(), [(1.25, 0), (1.55, 1.2), (1.62, 1.9), (1.55, 2.6), (1.25, 3.8)], 'Wood', 'wood', 12)
    for y, r in ((.55, 1.47), (3.05, 1.5)): m.lathe(T(0, y, 0), [(r, 0), (r, .32)], 'Metal', 'iron', 12)
    return m
def caja():
    m = Mod('Caja', .06); m.box(T(0, 1.7, 0), (3.2, 3.2, 3.2), 'WoodPlanks', 'light', .05)
    for x in (-1, 1):
        for z in (-1, 1): m.box(T(x * 1.5, 1.7, z * 1.5), (.55, 3.5, .55), 'Wood', 'wood')
        for y in (.2, 3.2): m.box(T(x * 1.5, y, 0), (.5, .5, 2.6), 'Wood', 'wood'); m.box(T(0, y, x * 1.5), (2.6, .5, .5), 'Wood', 'wood')
    return m
