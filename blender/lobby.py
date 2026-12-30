"""Monta el lobby entero y lo guarda en lobby.blend. Coordenadas: las del juego, con el centro del lobby en (0, 0, 0)."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from edificios import *
from mathutils import noise as NZ
import time; t0 = time.time()
CESPED = 7; sc = G.reset(); sc.view_settings.view_transform = 'Standard'
def hacia(x, z, tx, tz):
    """CFrame a ras de césped en (x, z), con el frente mirando a (tx, tz)."""
    return T(x, CESPED, z) @ A(0, math.atan2(-(tx - x), -(tz - z)), 0)
SALON = hacia(90, -30, 0, 10); TIENDA = hacia(-91, -30, 0, 10); LLEGADA = (0, 74); PLAZA = (0, -16)
r = R(9)

# Terreno: el mismo perfil de isla del juego, llano y con la orilla de los barcos recta ------------------
def suave(t): t = max(0, min(1, t)); return t * t * (3 - 2 * t)
def altura(x, z):
    d = math.hypot(x, z); e = 236 - d + NZ.noise(Vector((x * .012 + 3.3, z * .012, 3.3))) * 16; h = -28 + 35 * suave((e + 40) / 62); k = suave((178 - math.hypot(x, z + 10)) / 34); h = h + (CESPED - h) * k; q = suave((-150 - z) / 26); return h + (-24 - h) * q
n = 170; paso = 3.4; vs = []; fs = []; cs = []
for i in range(n):
    for j in range(n): x, z = (i - n / 2) * paso, (j - n / 2) * paso; y = altura(x, z); vs.append(P(x, y, z)); cs.append(max(0, min(1, (3.4 - y) / 2.2)))
for i in range(n - 1):
    for j in range(n - 1): a = i * n + j; fs.append((a, a + 1, a + n + 1, a + n))
me = bpy.data.meshes.new('Terreno'); me.from_pydata([tuple(v) for v in vs], [], fs); at = me.attributes.new('arena', 'FLOAT', 'POINT'); at.data.foreach_set('value', cs)
if me.polygons[0].normal.z < 0: me.flip_normals()
me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); m = bpy.data.materials.new('Cesped'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); q = N(nt); out = q('ShaderNodeOutputMaterial'); pos = q('ShaderNodeNewGeometry').outputs[0]
a = q.noise(pos, .035, 4, .55, .3); b = q.noise(pos, .5, 6, .7, .5); c = q.noise(pos, 4.2, 5, .75, .4); seco = q.ramp(q.noise(pos, .3, 7, .74, .8), [(.6, 0), (.72, .7)])
g = q.mix(q.ramp(a, [(.35, 0), (.65, 1)]), srgb('478350'), srgb('5F9955')); g = q.mix(1, g, q.ramp(b, [(.3, .72), (.55, 1), (.8, 1.22)]), 'MULTIPLY'); g = q.mix(1, g, q.ramp(c, [(.3, .5), (.5, 1), (.72, 1.6)]), 'MULTIPLY'); g = q.mix(seco, g, srgb('5F6A48'))
s = q.mix(1, srgb('A08E70'), q.ramp(c, [(.3, .8), (.7, 1.12)]), 'MULTIPLY'); g = q.mix(q('ShaderNodeAttribute', attribute_name='arena').outputs[2], g, s)
bs = q('ShaderNodeBsdfPrincipled', {'Base Color': g, 'Roughness': .95, 'Specular IOR Level': .08, 'Normal': q('ShaderNodeBump', {'Height': q.math('ADD', c, q.math('MULTIPLY', b, .6)), 'Distance': .35, 'Strength': .8}).outputs[0]}); q.link(bs.outputs[0], out.inputs[0]); me.materials.append(m); coleccion('Terreno').objects.link(bpy.data.objects.new('Terreno', me))

# Mar y cielo de la captura ---------------------------------------------------------------------------
bpy.ops.mesh.primitive_plane_add(size=16000, location=(0, 0, 0)); mar = bpy.context.object; mar.name = 'Mar'; m = bpy.data.materials.new('Mar'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); q = N(nt); out = q('ShaderNodeOutputMaterial'); pos = q('ShaderNodeNewGeometry').outputs[0]; dist = q('ShaderNodeCameraData').outputs[1]
o1 = q.noise(pos, .05, 5, .6, .6, (1, 2.2, 1)); o2 = q.noise(pos, .35, 4, .6, .3, (1, 2, 1)); c = q.mix(q.ramp(o1, [(.35, 0), (.7, 1)]), srgb('2C6CA4'), srgb('3F86BE')); c = q.mix(q.ramp(q.math('DIVIDE', dist, 2600), [(0, 0), (1, 1)]), c, srgb('5C96C6'))
b = q('ShaderNodeBsdfPrincipled', {'Base Color': c, 'Roughness': .34, 'Specular IOR Level': .3, 'Normal': q('ShaderNodeBump', {'Height': q.math('ADD', o1, q.math('MULTIPLY', o2, .3)), 'Distance': 1.6, 'Strength': .35}).outputs[0]}); q.link(b.outputs[0], out.inputs[0]); mar.data.materials.append(m)
w = bpy.data.worlds.new('Tarde'); sc.world = w; w.use_nodes = True; nt = w.node_tree; nt.nodes.clear(); q = N(nt); d = q('ShaderNodeTexCoord').outputs[0]; sp = q('ShaderNodeSeparateXYZ', {0: d}); z = sp.outputs[2]
base = q.ramp(z, [(0, srgb('7CA0C2')), (.045, srgb('7396BC')), (.14, srgb('7082AC')), (.34, srgb('7073A0')), (.9, srgb('7C7BA4'))]); zz = q.math('ADD', q.math('MAXIMUM', z, 0), .13); vec = q('ShaderNodeCombineXYZ', {0: q.math('DIVIDE', sp.outputs[0], zz), 1: q.math('DIVIDE', sp.outputs[1], zz), 2: 7.3}).outputs[0]
n1 = q.noise(vec, .62, 6, .5, .5, (1, 1.7, 1)); n2 = q.noise(vec, .33, 4, .5, .8, (1.4, .7, 1)); nub = q.mix(q.ramp(n1, [(.36, 0), (.66, 1)]), srgb('6A6A94'), srgb('A6A3BE')); fade = q.ramp(z, [(.02, 0), (.2, .85)]); c = q.mix(q.math('MULTIPLY', fade, q.ramp(n1, [(.32, .55), (.6, 1)])), base, nub)
cian = q.math('MULTIPLY', q.ramp(n2, [(.55, 0), (.66, 1)]), q.ramp(z, [(.03, 0), (.08, .75), (.2, .35), (.32, 0)])); c = q.mix(cian, c, srgb('79B4D2')); bg = q('ShaderNodeBackground', {'Color': c, 'Strength': 1}); amb = q('ShaderNodeBackground', {'Color': srgb('CDCBE0') + (1,), 'Strength': .92}); lp = q('ShaderNodeLightPath'); mx = q('ShaderNodeMixShader', {0: lp.outputs['Is Camera Ray'], 1: amb.outputs[0], 2: bg.outputs[0]}); q.link(mx.outputs[0], q('ShaderNodeOutputWorld').inputs[0]); G.sun((-.55, .75, .45), (1, .94, .84), 1.7, 9)

# Edificios -------------------------------------------------------------------------------------------
salon(SALON); tienda(TIENDA); print('RENDER edificios', round(time.time() - t0, 1), flush=True)
def punto(M, x, z): v = M @ Vector((x, 0, z)); return (v.x, v.z)

# Caminos de losas --------------------------------------------------------------------------------------
L = losas(); puestas = []
def losa(x, z, s=1):
    if any((x - a) ** 2 + (z - b) ** 2 < (5.1 * (s + c)) ** 2 for a, b, c in puestas): return
    puestas.append((x, z, s)); r.choice(L).put(T(x, altura(x, z) - .12, z) @ A(0, r.uniform(0, 6.28), 0) @ Matrix.Diagonal((s, 1, s, 1)), coleccion('Losas'))
def camino(a, b, ancho=2, curva=0):
    a, b = Vector(a), Vector(b); L_ = (b - a).length; n = int(L_ / 9.6); s = Vector((-(b - a).y, (b - a).x)).normalized()
    for i in range(n + 1):
        t = i / max(n, 1); c = a.lerp(b, t) + s * curva * math.sin(t * PI)
        for k in range(ancho): u = (k - (ancho - 1) / 2) * 10.4 + (2.4 if i % 2 else -2.4); losa(c.x + s.x * u + r.uniform(-.8, .8), c.y + s.y * u + r.uniform(-.8, .8), r.uniform(.86, 1.08))
for i in range(14): a = i / 14 * 2 * PI; losa(PLAZA[0] + math.cos(a) * 24.5, PLAZA[1] + math.sin(a) * 24.5, .98)
for i in range(8): a = i / 8 * 2 * PI + .2; losa(PLAZA[0] + math.cos(a) * 14.2, PLAZA[1] + math.sin(a) * 14.2, .92)
camino((0, LLEGADA[1] + 6), (0, PLAZA[1] + 33), 2); camino((0, PLAZA[1] - 33), (0, -143), 2, 5); camino((24, 4), punto(SALON, 0, -21), 2, 3); camino((-24, 4), punto(TIENDA, 0, -14), 2, -3)

# Plaza: hoguera, bancos y guirnaldas ----------------------------------------------------------------------
hoguera().put(T(PLAZA[0], CESPED, PLAZA[1]) @ Matrix.Scale(1.15, 4)); banco()
for i in range(4): a = i / 4 * 2 * PI + PI / 4; Mod.todos['Banco'].put(T(PLAZA[0] + math.cos(a) * 11.5, CESPED - .9, PLAZA[1] + math.sin(a) * 11.5) @ A(0, -a + PI / 2, 0))
# Farolas: en la llegada y en el muelle. En medio, cualquiera tapa algo: el muelle, el Top 10 o un edificio. Las mismas que en World/LobbyMap.luau
farola(); FAROLAS = [(s * x, z) for x, z in ((52, 78), (71, -141)) for s in (-1, 1)]
for x, z in FAROLAS: Mod.todos['Farola'].put(T(x, CESPED, z)); G.point((x, CESPED + 16, z), (1, .7, .38), 700, 1.2)
G.point((PLAZA[0], CESPED + 4, PLAZA[1]), (1, .5, .2), 2600, 1.5)
# Muelle, a cielo abierto: una portada con los carteles y, detrás, solo la cubierta, los barcos y el mar ----------------
W, Dm, Y = 142, 44, 23; K = T(0, CESPED + .6, -168); m = Mod('Muelle', .1); rr = R(5); ZP = Dm / 2 - 1   # Y = la viga de los carteles
for i in range(11):   # tablas a lo largo, en tres tramos
    zz = (i + .5) / 11 * Dm - Dm / 2; x = -W / 2
    while x < W / 2 - 1: l = min(rr.uniform(34, 58), W / 2 - x); m.box(K @ T(x + l / 2, -.4 + rr.uniform(-.05, .05), zz), (l - .35, .8, Dm / 11 - .4), 'Wood', rr.choice(['plank', 'plank', '5A5260', '463E4C']), .08); x += l
for i in range(6): x = (i / 5 - .5) * (W - 8); m.box(K @ T(x, -1.5, 0), (1.6, 1.4, Dm), 'Wood', 'dark'); m.box(K @ T(x, -15, 2 - Dm / 2), (1.5, 26, 1.5), 'Wood', 'dark')
for s in (-1, 1):
    for x, alto in ((30.4, Y + 14.6), (62, Y + 1.6)):   # cuatro postes: los de dentro llevan también el cartel grande
        m.box(K @ T(s * x, alto / 2 - 3, ZP), (1.8, alto + 6, 1.8), 'Wood', 'dark'); m.box(K @ T(s * x, alto + .3, ZP), (2.5, .6, 2.5), 'Metal', 'iron', .08)
        m.box(K @ T(s * x, 12.4, ZP + 1.9), (.35, .35, 2.8), 'Metal', 'iron', .05); farol_colgado(m, K @ T(s * x, 12.3, ZP + 2.9), 1.25)
    for x in (23, 69): m.lathe(K @ T(s * x, 0, 2 - Dm / 2), [(.95, 0), (.95, 2.2)], 'Wood', 'dark', 8); m.lathe(K @ T(s * x, 2.2, 2 - Dm / 2), [(1.25, 0), (1.25, .5)], 'Metal', 'iron', 8)   # norays, entre barco y barco
m.box(K @ T(0, Y, ZP), (126, 1.4, 1.4), 'Wood', 'dark'); m.put()
gu = Mod('Guirnaldas', 0)   # de lo alto de la portada a sus lados: se ven desde la llegada y no cruzan por delante de nada
for s in (-1, 1): guirnalda(gu, (s * 31, CESPED + Y + 14, -147), (s * 62, CESPED + Y + 2.4, -147), 2.6, 9, .5); guirnalda(gu, (s * 62, CESPED + Y + 2.4, -147), (s * 71, CESPED + 18.4, -141), 1.2, 3, .5)
gu.put()
def cartel(M, w, h, cae, txt, sub=None, col='white', marco='wood'):
    """Cartel colgado de dos cuerdas."""
    m = Mod(f'Cartel{Gui.n}', .14); [m.tube([M @ Vector((s * w * .34, 0, 0)), M @ Vector((s * w * .34, -cae - .4, 0))], .16, 'Fabric', 'rope', 5) for s in (-1, 1)]; Q = M @ T(0, -cae - h / 2, 0); m.box(Q, (w + 1.8, h + 1.8, .9), 'Wood', marco, .2); m.box(Q @ T(0, 0, -.3), (w, h, .7), 'Wood', 'panel', 0); m.put(); g = Gui(Q @ T(0, 0, -.67))
    if sub: g.text(0, h * .2, txt, h * .3, col, maxw=w - 2); g.text(0, -h * .22, sub, h * .24, 'E8C27A', maxw=w - 2, bold=True)
    else: g.text(0, -.05, txt, h * .56, col, maxw=w - 2.5)
    g.done()
Q = K @ T(0, Y + 8.6, Dm / 2 + 1.5) @ A(0, PI, 0); m = Mod('CartelMuelle', .2); [m.box(Q @ T(s * 30.4, y, 1.1), (1.6, 1.2, 1.4), 'Metal', 'iron') for s in (-1, 1) for y in (-3, 3)]; m.box(Q, (70, 11, 1.1), 'Wood', 'wood'); m.box(Q @ T(0, 0, -.5), (67.6, 8.8, .8), 'Wood', '2F4A60', .1); m.put(); g = Gui(Q @ T(0, 0, -.93)); g.text(0, -.05, 'ELIGE TU TRIPULACIÓN', 5, 'F6E8C0', maxw=64); g.done()
B = G.Builder('barco', .05, 1); G.boat(B, Matrix()); barco = B.done(weighted=False)
for i, (x, col, t) in enumerate(((-46, 'E0564E', ('TRIPULACIÓN 1', '2 / 6  ·  Esperando')), (0, 'F0BE48', ('TRIPULACIÓN 2', 'Libre: ¡súbete!')), (46, '3FC0BC', ('TRIPULACIÓN 3', 'Libre: ¡súbete!')))):
    m = Mod(f'Aro{i}', 0); m.lathe(K @ T(x, .03, 1), [(13, 0), (13, .12), (12, .14), (12, .02)], 'Neon', col, 32, False, False); m.put(); cartel(K @ T(x, Y - .4, Dm / 2 - 1) @ A(0, PI, 0), 27, 6.8, 1.4, *t, marco=('red', 'yellow', 'teal')[i])
    for o in barco: k = bpy.data.objects.new(f'Barco{i}', o.data); coleccion('Barcos').objects.link(k); k.matrix_world = C4 @ T(x * 52 / 46, 1.4, -266) @ C4i
for o in barco: bpy.data.objects.remove(o)
for x in (-68, -24, 24, 68): G.point((x, CESPED + 17, -143), (1, .7, .38), 600, 1)

# Top 10 al aire libre, junto al muelle ------------------------------------------------------------------------
tb, cy = tablon('TablonFuera', 27, 27, 7.5, 5.4); Q = hacia(-88, -126, 4, 74); tb.put(Q); g = Gui(Q @ T(0, cy + 13.5 + 2.6, -.66)); g.rect(0, 0, 24, 4.4, 'panel', .5); g.text(0, -.05, 'TOP 10', 3.6, 'F3DFA6'); [g.crown(s * 9.6, -1.0, 3.2, 'D23A44', 'FF8A7A') for s in (-1, 1)]; g.done(); g = Gui(Q @ T(0, cy, -.72))
for i in range(10): g.capa(); y = 13.5 - .5 - 2.6 * (i + .5); g.rect(0, y, 26, 2.36, 'E3D6B6' if i % 2 else 'ECE2C8', .25); g.text(-11.6, y, str(i + 1), 1.6, 'C43440' if i < 3 else '3A3F4C'); g.cara(-8.9, y, 1.9, i); g.text(-7.3, y, NOMBRES[i], 1.4, '2A2E38', 'LEFT', 14); g.text(12.2, y, str(VICTORIAS[i]), 1.6, 'C43440', 'RIGHT')
g.done()

# Rocas, árboles y plantas: solo por los bordes ----------------------------------------------------------------
rocas = [roca('RocaA', [(0, 0, 34, 24, 15, 0), (-22, 4, 16, 20, 8, .1), (20, 6, 14, 16, 11, -.12)], 3), roca('RocaB', [(0, 0, 26, 22, 20, .05), (17, 5, 16, 18, 12, -.1), (-15, 7, 12, 14, 7, .15)], 8), roca('RocaC', [(0, 0, 18, 15, 7, .1), (11, 3, 9, 10, 4, -.2)], 6)]
for k, x, z, yaw, s in ((0, -146, -130, .5, 1.0), (1, 158, -124, -.5, 1.05), (2, 112, -140, .2, 1), (1, 60, 142, 2.9, 1.1), (0, -64, 146, 3.4, 1.15), (0, 4, 168, 3.14, 1.25), (1, 168, 62, -1.8, 1.1), (0, -168, 66, 1.7, 1.1), (2, -128, 112, .6, 1.3), (2, 122, 108, 2, 1.2)): rocas[k].put(T(x, CESPED - .3, z) @ A(0, yaw, 0) @ Matrix.Scale(s, 4))
sec = [arbol_seco('Seco1', 4, 24), arbol_seco('Seco2', 15, 28)]; [sec[k].put(T(x, y, z) @ A(0, a, 0)) for k, x, y, z, a in ((0, -148, CESPED + 14, -132, 0), (1, 158, CESPED + 20, -124, 1), (1, 60, CESPED + 21, 142, 2))]
pal = [palmera('Palma1', 2, 32), palmera('Palma2', 7, 26)]
for k, x, z, a in ((0, 118, 62, 0), (1, 130, 50, 1), (0, -122, 74, 2), (1, -110, 88, 3), (0, 82, 118, 4), (1, -36, 142, 5), (0, 34, 150, .6), (1, 176, 4, 1.4), (0, -160, 14, 2.2)): pal[k].put(T(x, altura(x, z), z) @ A(0, a, 0))
pit = [pita('Pita1', 3), pita('Pita2', 8, 16, 5.6, '3F6E58')]
for x, z in ((-140, -78), (-132, -112), (118, -122), (126, -98), (-92, 62), (96, 66), (110, 50), (-104, 76), (-64, -136), (90, -134), (44, 126), (-48, 128), (20, 146), (-20, 150), (112, 98), (-118, 98)): r.choice(pit).put(T(x, altura(x, z), z) @ A(0, r.uniform(0, 6), 0) @ Matrix.Scale(r.uniform(.9, 1.4), 4), coleccion('Pitas'))
barril(); caja()
for x, z, k in ((-62, -143, 'Barril'), (-65.6, -142.6, 'Barril'), (62, -143, 'Caja'), (66, -142, 'Barril')): Mod.todos[k].put(T(x, CESPED - .1, z) @ A(0, x, 0))

# Campo de tiro, detrás de la tienda, y circuito, detrás del salón: solo su volumen --------------------------------
m = Mod('CampoDeTiro', .12); Q = TIENDA @ T(0, .4, 76); m.box(Q @ T(0, -.4, 0), (76, 1.4, 20), 'WoodPlanks', 'light', .1); m.box(Q @ T(0, 3.4, 9.4), (76, .8, 1), 'Wood', 'dark'); [m.box(Q @ T(x, 1.6, 9.4), (1, 3.6, 1), 'Wood', 'dark') for x in range(-36, 37, 12)]
for i in range(8): x = (i - 3.5) * 9; zz = 40 + (i % 3) * 13; m.box(Q @ T(x, -9.4, zz), (.8, 30, .8), 'Wood', 'dark'); m.lathe(Q @ T(x, 5.4, zz - .3) @ A(-PI / 2, 0, 0), [(2.4, 0), (2.4, .4)], 'Wood', 'cream', 14); m.lathe(Q @ T(x, 5.4, zz - .7) @ A(-PI / 2, 0, 0), [(1.4, 0), (1.4, .1)], 'Wood', 'red', 14)
m.put(); m = Mod('Circuito', .12)
for i, (x, y, z, s) in enumerate(((182, 9, 34, 18), (200, 12, 24, 12), (218, 16, 12, 12), (242, 22, -2, 12), (274, 22, -20, 15), (276, 50, -56, 17), (226, 14, -138, 18), (192, 10, -124, 18))):
    m.box(T(x, y - .7, z), (s, 1.4, s), 'WoodPlanks', ['yellow', 'red', 'teal', 'yellow', 'red', 'teal', 'yellow', 'yellow'][i], .1); m.box(T(x, (y - 28) / 2, z), (2.2, y + 26, 2.2), 'Wood', 'dark')
a, b = Vector((274, 50, -65)), Vector((230, 14, -130)); m.box(G.look(a, b) @ T(0, -.6, -(b - a).length / 2), (13, 1.2, (b - a).length), 'Metal', '4A6E96'); m.put()

# Gente, para ver la escala ----------------------------------------------------------------------------------
def gente(n, x, z, yaw, ropa, y=None, **pose): return G.Crew(n, T(x, (altura(x, z) if y is None else y) + .02, z) @ A(0, yaw, 0), G.CREW[ropa], pose, MODS)
andar = dict(armR=(.5, 0, .1), armL=(-.5, 0, -.1), legR=(-.45, 0, .03), legL=(.45, 0, -.03), knL=.2)
gente('jugador', LLEGADA[0], LLEGADA[1], 0, 'red'); senta = dict(hip=-.2, legR=(1.45, 0, .06), legL=(1.45, 0, -.06), knR=1.35, knL=1.35)
for n_, i_, ropa_, extra in (('g1', 2, 'girl', dict(armR=(2.6, 0, .3), face='happy')), ('g2', 3, 'bean', dict(face='wink', armR=(.9, 0, .1), armL=(.9, 0, -.1)))): a = i_ / 4 * 2 * PI + PI / 4; x, z = math.cos(a) * 11.5, math.sin(a) * 11.5; gente(n_, PLAZA[0] + x, PLAZA[1] + z, math.atan2(x, z), ropa_, **{**senta, **extra})
_ = 0; gente('g3', -30, 22, .9, 'straw', **andar); gente('g4', 46, 0, -1.2, 'vest', **andar); gente('g5', -48, -164, 2.8, 'cap', CESPED + .7); gente('g6', -56, -168, 2.2, 'girl', CESPED + .7, armR=(2.6, 0, .3))
v = SALON @ Vector((12, 1.3, 20)); gente('g7', v.x, v.z, math.atan2(-(SALON @ Vector((0, 0, 60)) - v).x, -(SALON @ Vector((0, 0, 60)) - v).z), 'vest', v.y); v = TIENDA @ Vector((27, 1.3, 33)); u = TIENDA @ Vector((42, 1.3, 27)); gente('g8', v.x, v.z, math.atan2(-(u - v).x, -(u - v).z), 'bean', v.y, head=(.25, 0, 0))

tot = 0; piezas = 0; filas = []
for m in Mod.todos.values():
    if m.n.startswith('gui') or m.meshes is None or not m.inst: continue
    tot += m.tris * m.inst; piezas += len(m.meshes) * m.inst; filas.append((m.tris * m.inst, m.n, m.tris, m.inst, len(m.meshes)))
filas.sort(reverse=True); print('INFO total', tot, 'triángulos en', piezas, 'piezas,', sum(f[4] for f in filas), 'mallas distintas'); [print('INFO', *f[1:]) for f in filas[:14]]
json.dump(dict(total=tot, piezas=piezas, modulos=[dict(nombre=f[1], tris=f[2], veces=f[3], mallas=f[4]) for f in filas]), open(os.path.join(AQUI, 'datos', 'medidas.json'), 'w', encoding='utf8'), ensure_ascii=False, indent=1)
sc['salon'] = [v for f in SALON for v in f]; sc['tienda'] = [v for f in TIENDA for v in f]
bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, 'lobby.blend'), compress=True); print('RENDER listo en', round(time.time() - t0, 1), 's', flush=True)
