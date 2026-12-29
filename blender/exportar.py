"""Saca de lobby.py lo que necesita Roblox: las mallas (GLB, en exportado/) y dónde va cada copia (datos/colocacion.json).
Quedan fuera los carteles, el humo, los barcos, las armas y la gente: eso lo pone el juego."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base, json, bpy, math
import gente as G
from gente import T, A
from mathutils import Matrix, Vector
AQUI = os.path.dirname(os.path.abspath(__file__)); SALIDA = os.path.join(AQUI, 'exportado')

# Los bloques grandes se apuntan aparte: van metidos dentro de las mallas, y son lo que choca, da sombra y tapa la cámara.
CHOQUES = {}
_box, _tejado = base.Mod.box, None; en_tejado = [0]
def box(s, M, size, mat, col, bev=None, taper=None):
    if not en_tejado[0]: CHOQUES.setdefault(s.n, []).append((M.copy(), tuple(size), mat, base.C.get(col, col)))
    return _box(s, M, size, mat, col, bev, taper)
base.Mod.box = box
# Mientras no estén subidas las mallas, el resto de formas sale con piezas de Roblox: cilindros, cuñas y barras.
OTRAS = {}
def otra(n, tipo, M, size, mat, col): OTRAS.setdefault(n, []).append((tipo, M.copy(), tuple(size), mat, base.C.get(col, col)))
def torno(s, n, M, prof, mat, col):
    def tramo(r, y0, y1):
        if n == 4: otra(s.n, 'caja', M @ T(0, (y0 + y1) / 2, 0), (r * 1.414, y1 - y0, r * 1.414), mat, col)
        else: otra(s.n, 'cilindro', M @ T(0, (y0 + y1) / 2, 0) @ A(0, 0, math.pi / 2), (y1 - y0, r * 2, r * 2), mat, col)
    ys = [y for _, y in prof]; R = max(r for r, _ in prof); alto = max(ys) - min(ys)
    if alto < 1.7 or R < .3: tramo(R, min(ys), max(max(ys), min(ys) + .12)); return
    for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
        if abs(y1 - y0) > .12: tramo((r0 + r1) / 2, min(y0, y1), max(y0, y1))
_lathe, _tube, _prism = base.Mod.lathe, base.Mod.tube, base.Mod.prism
def lathe(s, M, prof, mat, col, n=16, smooth=True, caps=True): torno(s, n, M, prof, mat, col); return _lathe(s, M, prof, mat, col, n, smooth, caps)
def tube(s, pts, rad, mat, col, n=6, M=Matrix(), smooth=True, close=False):
    P = [M @ Vector(p) for p in pts]; salto = 2 if len(P) > 10 else 1; Q = P[::salto] + ([] if close or (len(P) - 1) % salto == 0 else [P[-1]]); R = rad if hasattr(rad, '__len__') else [rad] * len(P)
    for i in range(len(Q) if close else len(Q) - 1):
        a, b = Q[i], Q[(i + 1) % len(Q)]; g = max(R[min(i * salto, len(R) - 1)] * 1.75, .12)
        if (b - a).length > .05: otra(s.n, 'caja', G.look((a + b) / 2, b) if abs((b - a).normalized().y) < .98 else T(*((a + b) / 2)) @ A(math.pi / 2, 0, 0), (g, g, (b - a).length + g * .3), mat, col)
    return _tube(s, pts, rad, mat, col, n, M, smooth, close)
def prism(s, M, poly, depth, mat, col, bev=0):
    if len(poly) == 3:
        w, h = poly[1][0] - poly[0][0], poly[2][1]
        for q in (-1, 1): otra(s.n, 'cuna', M @ T(q * w / 4, h / 2, 0) @ A(0, -q * math.pi / 2, 0), (depth, h, w / 2), mat, col)
    return _prism(s, M, poly, depth, mat, col, bev)
base.Mod.lathe, base.Mod.tube, base.Mod.prism = lathe, tube, prism
import piezas
_tejado = piezas.tejado
def tejado(m, M, w, d, h, *a, vuelo=2, **k):
    en_tejado[0] += 1; r = _tejado(m, M, w, d, h, *a, vuelo=vuelo, **k); en_tejado[0] -= 1
    CHOQUES.setdefault(m.n, []).append((M.copy(), (w - 1, h, d), 'TEJADO', base.C['roof2'])); n = k.get('hileras', 7); run = d / 2 + vuelo; L = math.hypot(run, h * run / (d / 2)); an = math.atan2(h, d / 2)
    for s in (0, math.pi):
        for i in range(n): t = (i + .5) / n; otra(m.n, 'caja', M @ A(0, s, 0) @ T(0, -vuelo * h / (d / 2) + t * h * run / (d / 2) + .35, -run + run * t) @ A(-an - .05, 0, 0), (w + vuelo * 2, .8, L / n + .6), 'Slate', ('roof', '486377', 'roof2')[i * 2 % 3])
    otra(m.n, 'caja', M @ T(0, h + .7, 0), (w + vuelo * 2 + .5, 1.1, 2.2), 'Wood', 'dark'); return r
piezas.tejado = tejado
_roca = piezas.roca
def roca(name, bloques, seed=1):
    for x, z, w, d, h, yaw in bloques: CHOQUES.setdefault(name, []).append((T(x, 0, z) @ A(0, yaw, 0) @ T(0, (h - 6) / 2 + .15, 0), (w * .96, h + 6.3, d * .96), 'Slate', base.C['stone']))
    for x, z, w, d, h, yaw in bloques: otra(name, 'caja', T(x, 0, z) @ A(0, yaw, 0) @ T(0, h + .1, 0), (w * 1.01, 1, d * 1.01), 'Grass', 'grass')
    return _roca(name, bloques, seed)
piezas.roca = roca
_hiedra, _corona = piezas.hiedra, piezas.corona
def hiedra(name, w, h, seed, cuelga=6, masa=70, tiras=8):
    r = base.random.Random(seed); otra(name, 'caja', T(0, -h * .28, -.3), (w * .92, h * .6, .9), 'Grass', 'leaf')
    for k in range(tiras): L = cuelga * r.uniform(.4, 1); otra(name, 'caja', T((k + .5) / tiras * w * .94 - w * .47, -L / 2 - h * .2, -.25), (w / tiras * .62, L, .5), 'Grass', r.choice(['leaf', 'leaf2']))
    return _hiedra(name, w, h, seed, cuelga, masa, tiras)
def corona(m, M, w, col='gold', gem='red'):
    for i in range(5): a = i / 5 * 2 * math.pi; otra(m.n, 'caja', M @ T(math.sin(a) * w * .5, w * .22, -math.cos(a) * w * .5) @ A(0, -a, 0), (w * .3, w * .36, w * .06), 'Metal', col)
    return _corona(m, M, w, col, gem)
piezas.hiedra, piezas.corona = hiedra, corona
PUESTOS = {}
_put = base.Mod.put
def put(s, M=Matrix(), coll=None): PUESTOS.setdefault(s.n, []).append(M.copy()); return _put(s, M, coll)
base.Mod.put = put
bpy.ops.wm.save_as_mainfile = lambda **k: None   # lobby.blend no se toca
import lobby
Mod = base.Mod

FUERA = ('gui', 'Humo', 'hacha', 'coronaE', 'Aro', 'Circuito', 'arma_', 'barco', 'npc_', 'CampoDeTiro')
GRUPO = lambda n: 'salon' if n in ('Salon', 'MarcosPrimeros', 'TablonTop10', 'TablonTop50') or n.startswith('titulo') else 'tienda' if n == 'Tienda' else 'muelle' if n in ('Muelle', 'TablonFuera') or n.startswith('Cartel') else 'naturaleza' if n.startswith(('Roca', 'Palma', 'Pita', 'Seco', 'Hiedra', 'Jard', 'Maceta', 'Losa')) else 'detalles'
def datos(M): return [round(v, 5) for v in (*M.translation, *M.to_3x3()[0], *M.to_3x3()[1], *M.to_3x3()[2])]
mallas = []; copias = []; choques = []; grupos = {}
for o in list(bpy.data.objects): o.select_set(False)
esc = bpy.data.scenes.new('Exportar'); bpy.context.window.scene = esc
for m in Mod.todos.values():
    if m.n.startswith(FUERA) or m.meshes is None or not PUESTOS.get(m.n): continue
    por = {}
    for me in m.meshes: por.setdefault(tuple(me.name.split('.')[0].split('__')[1:]), []).append(me)
    for (mat, col), lista in por.items():
        id_ = f'L{len(mallas) + 1:03d}'; obs = []
        for me in lista: o = bpy.data.objects.new(id_, me.copy()); esc.collection.objects.link(o); obs.append(o)
        if len(obs) > 1:
            for o in obs: o.select_set(True)
            bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); obs[0].select_set(False)
        o = obs[0]; o.name = id_; o.data.name = id_; o.data.materials.clear(); vs = [Vector((v.co.x, v.co.z, -v.co.y)) for v in o.data.vertices]
        lo = Vector([min(v[i] for v in vs) for i in range(3)]); hi = Vector([max(v[i] for v in vs) for i in range(3)]); c = (lo + hi) / 2; g = GRUPO(m.n); o.data.calc_loop_triangles()
        # Punto de control: el vértice más lejano del centro, para comprobar en Studio que no llega girada
        mallas.append(dict(id=id_, modulo=m.n, material=mat, color=col, centro=[round(x, 4) for x in c], medida=[round(x, 4) for x in hi - lo], tris=len(o.data.loop_triangles), grupo=g)); grupos.setdefault(g, []).append(o)
    for i, M in enumerate(PUESTOS[m.n]): e = M.to_scale(); R = M.copy().normalized() if hasattr(M, 'normalized') else M; copias.append(dict(modulo=m.n, escala=[round(x, 5) for x in e], cf=datos(Matrix.LocRotScale(M.translation, M.to_quaternion(), None))))
def grande(n, s, mat):
    a, b, c = sorted(s)
    if n not in ('Salon', 'Tienda', 'Muelle', 'TablonTop10', 'TablonFuera'): return False
    if mat in ('Neon', 'Fabric') or n == 'Muelle' and s[1] == .8 and mat == 'Wood': return False   # las tablas del muelle bailan un poco: se pisa un suelo liso
    return mat == 'Glass' or a >= .25 and b >= 2.2 and c >= 3 or a >= 1.2 and c >= 20
CAJA = {}   # lo que ocupa cada módulo, para los sueltos
for m in mallas:
    lo, hi = CAJA.get(m['modulo'], ([1e9] * 3, [-1e9] * 3)); CAJA[m['modulo']] = ([min(a, c - s / 2) for a, c, s in zip(lo, m['centro'], m['medida'])], [max(a, c + s / 2) for a, c, s in zip(hi, m['centro'], m['medida'])])
SUELTOS = dict(Farola=[(T(0, 8, 0), (1.3, 17, 1.3), 'Metal', base.C['iron'])], Palma=[(T(0, 9, 0), (1.6, 20, 1.6), 'Wood', '8C7A66')], Seco=[(T(0, 6, 0), (1.2, 12, 1.2), 'Wood', '8B8A92')], Hoguera=[(T(0, .5, 0), (8, 1.4, 8), 'Slate', base.C['stone2'])], Banco=[(T(0, 1.2, 0), (8, 2.3, 1.4), 'Wood', '7A5A44')], Maceta=[(T(0, 1.3, 0), (2.4, 2.4, 2.4), 'Slate', '9A6A50')])
def pon(n, P, M, s, mat, col):
    e = P.to_scale(); Q = P @ M; choques.append(dict(modulo=n, material=mat, color=col, medida=[round(x * k, 4) for x, k in zip(s, e)], cf=datos(Matrix.LocRotScale(Q.translation, Q.to_quaternion(), None))))
detalles = []
def suelta(n, P, tipo, M, s, mat, col):
    e = P.to_scale(); Q = P @ M; detalles.append(dict(tipo=tipo, modulo=n, material=mat, color=col, medida=[round(x * k, 4) for x, k in zip(s, e)], cf=datos(Matrix.LocRotScale(Q.translation, Q.to_quaternion(), None))))
for m in Mod.todos.values():
    if m.n.startswith(FUERA) or m.n.startswith(('Palma', 'Pita', 'Seco', 'Losa')) or m.meshes is None: continue
    for P in PUESTOS.get(m.n, []):
        for M, s, mat, col in CHOQUES.get(m.n, []):
            if mat != 'TEJADO' and not m.n.startswith('Roca') and (m.n in ('Hoguera', 'Banco', 'Caja') or not grande(m.n, s, mat)): suelta(m.n, P, 'caja', M, s, mat, col)
        for tipo, M, s, mat, col in OTRAS.get(m.n, []): suelta(m.n, P, tipo, M, s, mat, col)
for n, sitios_ in PUESTOS.items():
    lista = [c for c in CHOQUES.get(n, []) if n.startswith('Roca') or c[2] == 'TEJADO' or grande(n, c[1], c[2])] + SUELTOS.get(n.rstrip('0123456789-TSE'), [])
    if n == 'Muelle': lista.append((lobby.K @ T(0, -.45, 0), (142, .8, 44), 'WoodPlanks', base.C['plank']))
    if n.startswith('Losa') or n in ('Barril', 'Caja'): lo, hi = CAJA[n]; lista.append((T(*[(a + b) / 2 for a, b in zip(lo, hi)]), [(b - a) * (.9 if k != 1 else 1) for k, (a, b) in enumerate(zip(lo, hi))], 'Slate' if n[0] == 'L' else 'Wood', base.C['slab' if n[0] == 'L' else 'wood']))
    for P in sitios_:
        for c in lista: pon(n, P, *c)
sitios = {k: datos(v) for k, v in dict(SALON=lobby.SALON, TIENDA=lobby.TIENDA).items()}
json.dump(dict(mallas=mallas, copias=copias, choques=choques, detalles=detalles, sitios=sitios), open(os.path.join(AQUI, 'datos', 'colocacion.json'), 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
for g, obs in grupos.items():
    for o in esc.objects: o.select_set(False)
    for o in obs: o.select_set(True)
    f = os.path.join(SALIDA, f'lobby_{g}.glb'); bpy.ops.export_scene.gltf(filepath=f, export_format='GLB', use_selection=True, export_yup=True, export_normals=True, export_texcoords=False, export_materials='NONE', export_animations=False, export_attributes=False)
    print('RENDER', g, len(obs), 'mallas', sum(m['tris'] for m in mallas if m['grupo'] == g), 'triángulos', os.path.getsize(f) // 1024, 'KB', flush=True)
print('RENDER total', len(mallas), 'mallas,', len(copias), 'módulos puestos,', sum(len([1 for m in mallas if m['modulo'] == c['modulo']]) for c in copias), 'piezas,', len(choques), 'bloques,', len(detalles), 'detalles', flush=True)
