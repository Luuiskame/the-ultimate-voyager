"""Taller de armas, skins, auras y números. Todo se hace con sólidos convexos: así Studio puede rehacerlos cortando
bloques y guardarlos dentro del juego, sin subir ninguna malla a Roblox (tools/modelos.js).

Ejes de Roblox: x a la derecha, y arriba, z hacia atrás; las armas apuntan a -Z y el origen es la mano. 1 unidad = 1 stud.
Un sólido lleva material de Roblox, color y, si se mueve por su cuenta, el nombre de su hueso."""
import bpy, bmesh, json, math, os, random
from mathutils import Matrix, Vector

PI = math.pi
AQUI = os.path.dirname(os.path.abspath(__file__))

# Los colores del puerto (docs/estilo.md). Los que empiezan por n_ son para Neon, que en Roblox sale mucho más claro.
C = dict(
    madera='74543E', oscura='4A372F', clara='A08058', deriva='8C7F70', cal='D3C5A3', papel='E4DAC0', cuerda='AC9268', cuerda2='8E7650',
    pizarra='3E566A', pizarra2='34495A', piedra='6E7C92', hierro='2B3038', hierro2='3C434E', acero='8391A1', filo='C3CED8',
    laton='B48A42', laton2='8A6630', cobre='9A5F3C', vino='6E2834', vino2='4E1C28', teal='3C7478', teal2='2C565C', mostaza='D6AC4A',
    naranja='C0703A', marino='2A3A4E', negro='17191E', cuero='4A3228', violeta='57468A', violeta2='362A5A', violeta3='A393D2',
    n_ambar='94692F', n_brasa='9E5622', n_violeta='6B35B4', n_agua='2F6E72')
METAL, MADERA, LISO, CUERO, NEON, CRISTAL, PIZARRA = 'Metal', 'Wood', 'SmoothPlastic', 'Leather', 'Neon', 'Glass', 'Slate'
TELA = LISO  # Fabric, de cerca, sale casi negra y parece arpillera


def V(*a): return Vector(a)
def T(x, y, z): return Matrix.Translation((x, y, z))
def R(x=0, y=0, z=0):
    """Como CFrame.Angles, en radianes: X, luego Y, luego Z."""
    return Matrix.Rotation(x, 4, 'X') @ Matrix.Rotation(y, 4, 'Y') @ Matrix.Rotation(z, 4, 'Z')


def marco(eje, arriba=(0, 1, 0)):
    """Giro que lleva Z a `eje`, con Y lo más cerca posible de `arriba`."""
    z = Vector(eje).normalized(); y = Vector(arriba)
    if abs(z.dot(y.normalized())) > .98: y = Vector((1, 0, 0)) if abs(z.x) < .9 else Vector((0, 0, 1))
    x = y.cross(z).normalized(); y = z.cross(x)
    return Matrix((x, y, z)).transposed().to_4x4()


class Modelo:
    todos = {}

    def __init__(s, grupo, nombre):
        # suave: por debajo de cuántos grados se redondean los cantos entre caras (0 = facetas, que es lo normal; las nubes, 60)
        s.grupo, s.nombre, s.solidos, s.puntos, s.huesos, s.hueso = grupo, nombre, [], {}, {}, ''
        s.suave = 0; s.azar = random.Random(nombre); Modelo.todos[f'{grupo}/{nombre}'] = s

    # --- lo que no es geometría ---
    def punto(s, nombre, x, y, z, giro=None): s.puntos[nombre] = T(x, y, z) @ (giro or Matrix())
    def en(s, hueso='', x=0, y=0, z=0, giro=None):
        """Lo siguiente cuelga de este hueso, que gira alrededor de (x, y, z). Sin nombre, del cuerpo."""
        s.hueso = hueso
        if hueso and hueso not in s.huesos: s.huesos[hueso] = T(x, y, z) @ (giro or Matrix())

    # --- sólidos ---
    def solido(s, puntos, mat, col, base=None):
        """La envolvente convexa de unos puntos. `base`: el giro en el que mejor encaja su caja (menos cortes)."""
        s.solidos.append(dict(v=[Vector(p) for p in puntos], mat=mat, col=C.get(col, col), hueso=s.hueso, base=(base or Matrix()).to_quaternion().to_matrix()))

    def caja(s, M, medida, mat, col, bisel=0, punta=(1, 1)):
        """Bloque centrado en M. punta = cuánto se estrecha en la cara de arriba (x, z). bisel = canto matado, a lo largo de Z."""
        x, y, z = [v / 2 for v in medida]; pts = []
        for sy in (-1, 1):
            px, pz = punta if sy > 0 else (1, 1)
            for sx in (-1, 1):
                for sz in (-1, 1):
                    if bisel: pts += [M @ V(sx * (x * px - bisel), sy * y, sz * z * pz), M @ V(sx * x * px, sy * (y - bisel), sz * z * pz)]
                    else: pts.append(M @ V(sx * x * px, sy * y, sz * z * pz))
        s.solido(pts, mat, col, M)

    def placa(s, zy, grosor, mat, col, x=0, bisel=0, M=None):
        """Contorno convexo visto de lado, en puntos (z, y), con ese grosor en X. El bisel mata los cantos de las dos caras."""
        M = M or Matrix(); cz = sum(p[0] for p in zy) / len(zy); cy = sum(p[1] for p in zy) / len(zy); pts = []
        for lado in (-1, 1):
            for z, y in zy:
                pts.append(M @ V(x + lado * (grosor / 2 - bisel), y, z))
                if bisel:
                    d = V(z - cz, y - cy, 0); k = max(0, 1 - bisel * 1.3 / max(d.length, .01)); pts.append(M @ V(x + lado * grosor / 2, cy + d.y * k, cz + d.x * k))
        s.solido(pts, mat, col, M)

    def tubo(s, a, b, r1, r2=None, mat=METAL, col='hierro', n=8, giro=0, aplasta=1):
        """Cilindro o cono de n caras entre dos puntos. aplasta < 1 lo achata en vertical."""
        a, b = Vector(a), Vector(b); r2 = r1 if r2 is None else r2; F = marco(b - a); pts = []
        for c, r in ((a, r1), (b, r2)):
            for i in range(n):
                t = (i + .5) / n * 2 * PI + giro; pts.append(c + F @ V(math.cos(t) * r, math.sin(t) * r * aplasta, 0))
        s.solido(pts, mat, col, F)

    def torno(s, a, b, perfil, mat, col, n=8, aplasta=1):
        """Varios conos seguidos entre a y b: perfil = [(por dónde va, de 0 a 1, radio), ...]."""
        a, b = Vector(a), Vector(b)
        for (t0, r0), (t1, r1) in zip(perfil, perfil[1:]): s.tubo(a.lerp(b, t0), a.lerp(b, t1), r0, r1, mat, col, n, 0, aplasta)

    def barra(s, a, b, m1, m2=None, mat=MADERA, col='madera', arriba=(0, 1, 0), bisel=0):
        """Listón entre dos puntos; m1 y m2 = (ancho, alto) en cada extremo."""
        a, b = Vector(a), Vector(b); m2 = m2 or m1; F = marco(b - a, arriba); pts = []
        for c, (w, h) in ((a, m1), (b, m2)):
            for sx in (-1, 1):
                for sy in (-1, 1):
                    if bisel: pts += [c + F @ V(sx * (w / 2 - bisel), sy * h / 2, 0), c + F @ V(sx * w / 2, sy * (h / 2 - bisel), 0)]
                    else: pts.append(c + F @ V(sx * w / 2, sy * h / 2, 0))
        s.solido(pts, mat, col, F)

    def cadena(s, pts, medidas, mat, col, arriba=(0, 1, 0), bisel=0, n=0, aplasta=1):
        """Una curva de tramos que casan entre sí: listones (medidas = pares ancho y alto) o, con n, tubos de n caras (medidas = radios).
        col puede ser una lista, un color por tramo."""
        pts = [Vector(p) for p in pts]; aros = []
        for i, p in enumerate(pts):
            F = marco((pts[min(i + 1, len(pts) - 1)] - p).normalized() + (p - pts[max(i - 1, 0)]).normalized(), arriba); q = medidas[i]
            if n: aros.append([p + F @ V(math.cos((k + .5) / n * 2 * PI) * q, math.sin((k + .5) / n * 2 * PI) * q * aplasta, 0) for k in range(n)]); continue
            w, h = q[0] / 2, q[1] / 2; c = min(bisel, w * .6, h * .6)
            aros.append([p + F @ V(sx * x, sy * y, 0) for sx in (-1, 1) for sy in (-1, 1) for x, y in (((w - c, h), (w, h - c)) if c else ((w, h),))])
        for i in range(len(pts) - 1): s.solido(aros[i] + aros[i + 1], mat, col if isinstance(col, str) else col[i], marco(pts[i + 1] - pts[i], arriba))

    def aro(s, M, r, grueso, ancho, mat, col, n=8, desde=0, hasta=2 * PI):
        """Anillo hecho de tramos, en el plano XY de M."""
        for i in range(n):
            t0, t1 = desde + (hasta - desde) * i / n, desde + (hasta - desde) * (i + 1) / n; pts = []
            for t in (t0, t1):
                for q in (r - grueso / 2, r + grueso / 2):
                    for z in (-ancho / 2, ancho / 2): pts.append(M @ V(math.cos(t) * q, math.sin(t) * q, z))
            s.solido(pts, mat, col, M @ Matrix.Rotation((t0 + t1) / 2, 4, 'Z'))

    def bola(s, c, r, mat, col, n=8, estira=(1, 1, 1), M=None):
        """Bola de pocas caras."""
        M = M or Matrix(); c = Vector(c); pts = []
        for fi in (-.98, -.5, .5, .98):
            rr = math.cos(fi * PI / 2 * .8) if abs(fi) > .9 else math.cos(fi * PI / 4 * 1.1); y = math.sin(fi * PI / 2 * .8) if abs(fi) > .9 else math.sin(fi * PI / 4 * 1.1)
            for i in range(n): t = (i + .5) / n * 2 * PI; pts.append(c + M @ V(math.cos(t) * rr * r * estira[0], y * r * estira[1], math.sin(t) * rr * r * estira[2]))
        s.solido(pts, mat, col, M)

    def vueltas(s, a, b, r, cuantas, mat=TELA, col='cuerda', col2=None, lleno=.8, n=8, ladeo=.1, aplasta=1, alto=None):
        """Cuerda (o venda) enrollada en un palo. Con `alto`, el palo es un listón de r x alto."""
        a, b = Vector(a), Vector(b); d = b - a; paso = d / cuantas
        for i in range(cuantas):
            o = a + paso * (i + (1 - lleno) / 2); f = o + paso * lleno; q = Vector((0, ladeo * (1 if i % 2 else -1) * r, 0)) if ladeo else Vector()
            c = col2 if col2 and i % 2 else col
            if alto: s.barra(o, f, (r, alto), None, mat, c, bisel=min(r, alto) * .22)
            else: s.tubo(o + q, f - q, r, r, mat, c, n, 0, aplasta)

    # --- salida ---
    def malla(s, i):
        o = s.solidos[i]; bm = bmesh.new()
        for v in o['v']: bm.verts.new(v)
        bmesh.ops.convex_hull(bm, input=bm.verts[:]); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.2), verts=bm.verts[:], edges=bm.edges[:])
        bm.normal_update(); return bm

    def datos(s):
        """Lo que necesita Studio: de cada sólido, su caja y los planos que la recortan."""
        fuera = []; s.tris = 0
        for i, o in enumerate(s.solidos):
            bm = s.malla(i); B = o['base']; Bi = B.transposed(); vs = [Bi @ v.co for v in bm.verts]
            lo = [min(v[k] for v in vs) for k in range(3)]; hi = [max(v[k] for v in vs) for k in range(3)]; planos = []
            for f in bm.faces:
                n = Bi @ f.normal; d = max(n.dot(v) for v in vs); s.tris += len(f.verts) - 2
                eje = max(range(3), key=lambda k: abs(n[k]))
                if abs(n[eje]) > .99995 and abs(d - (hi[eje] if n[eje] > 0 else -lo[eje])) < .002: continue
                planos.append([round(n.x, 5), round(n.y, 5), round(n.z, 5), round(d, 5)])
            bm.free()
            if min(hi[k] - lo[k] for k in range(3)) < .012: raise ValueError(f'{s.nombre}: el sólido {i} es casi plano {hi} {lo}')
            # Un cubito que cabe dentro: Studio empieza por él a unir las piezas, y así la unión sale recta y con sus medidas justas.
            medio = sum(vs, Vector()) / len(vs); hueco = min([hi[k] - medio[k] for k in range(3)] + [medio[k] - lo[k] for k in range(3)] + [q[3] - Vector(q[:3]).dot(medio) for q in planos])
            dentro = [round(x, 5) for x in (*(B @ medio), max(.002, min(hueco * .9, .1)))]
            fuera.append(dict(m=o['mat'], c=o['col'], h=o['hueso'], r=[round(B[a][b], 6) for a in range(3) for b in range(3)], lo=[round(x, 5) for x in lo], hi=[round(x, 5) for x in hi], p=planos, i=dentro))
        cf = lambda M: [round(M[a][3], 5) for a in range(3)] + [round(M[a][b], 6) for a in range(3) for b in range(3)]
        return dict(suave=s.suave, solidos=fuera, puntos={k: cf(m) for k, m in s.puntos.items()}, huesos={k: cf(m) for k, m in s.huesos.items()})


# --- Fotos: hojas de contacto para revisar los modelos de un vistazo -------------------------------------------------
RX = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # de los ejes de Roblox a los de Blender
def lineal(h): return tuple((v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4) for v in (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)))
_mat = {}
def material(nombre, col):
    if (nombre, col) in _mat: return _mat[nombre, col]
    m = bpy.data.materials.new(f'{nombre}_{col}'); m.use_nodes = True; b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); rgb = lineal(col)
    b.inputs['Base Color'].default_value = (*rgb, 1); b.inputs['Roughness'].default_value = {METAL: .38, CRISTAL: .1, LISO: .5}.get(nombre, .85); b.inputs['Metallic'].default_value = .55 if nombre == METAL else 0
    if nombre == NEON: b.inputs['Emission Color'].default_value = (*[min(v * 2.7, 1) for v in rgb], 1); b.inputs['Emission Strength'].default_value = 1.4
    if nombre == CRISTAL: b.inputs['Alpha'].default_value = .5
    _mat[nombre, col] = m; return m

def colocar(modelo, M):
    """Un objeto por sólido, en la escena de Blender."""
    for i, o in enumerate(modelo.solidos):
        bm = modelo.malla(i); me = bpy.data.meshes.new(modelo.nombre); bm.to_mesh(me); bm.free(); me.materials.append(material(o['mat'], o['col']))
        ob = bpy.data.objects.new(modelo.nombre, me); ob.matrix_world = RX @ M; bpy.context.scene.collection.objects.link(ob)

def hoja(modelos, archivo, columnas=4, celda=(6.6, 3.4), ancho=1800, vista='lado', centro=None):
    """Foto de todos en cuadrícula. vista: 'lado' (como en las fichas), 'tres' (tres cuartos), 'frente', 'alto' o 'detras'."""
    sc = bpy.context.scene
    for ob in list(bpy.data.objects): bpy.data.objects.remove(ob)
    filas = -(-len(modelos) // columnas); W, H = celda; giro = {'lado': R(0, PI / 2, 0), 'tres': R(math.radians(20), 0, 0) @ R(0, math.radians(58), 0), 'frente': R(0, PI, 0), 'alto': R(math.radians(38), 0, 0) @ R(0, math.radians(30), 0), 'detras': R(math.radians(22), 0, 0) @ R(0, math.radians(18), 0)}[vista]
    for i, m in enumerate(modelos):
        f, c = divmod(i, columnas); vs = [giro @ v for o in m.solidos for v in o['v']]
        mx = (min(v.x for v in vs) + max(v.x for v in vs)) / 2; my = (min(v.y for v in vs) + max(v.y for v in vs)) / 2
        esc = min((W - .5) / (max(v.x for v in vs) - min(v.x for v in vs)), (H - .4) / (max(v.y for v in vs) - min(v.y for v in vs)), 1.5)
        colocar(m, T((c + .5) * W, -(f + .5) * H, 0) @ Matrix.Scale(esc, 4) @ T(-mx, -my, 0) @ giro)
    cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = W * columnas; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
    co.matrix_world = RX @ T(W * columnas / 2, -H * filas / 2, 40)
    for rot, fuerza in ((R(-.75, .55, 0), 3.2), (R(-.2, -1.0, 0), 1.1), (R(.9, 0, 0), .5)):
        l = bpy.data.lights.new('l', 'SUN'); l.energy = fuerza; l.angle = .2; lo = bpy.data.objects.new('l', l); lo.matrix_world = RX @ rot; sc.collection.objects.link(lo)
    sc.world = sc.world or bpy.data.worlds.new('w'); sc.world.use_nodes = True
    for n in sc.world.node_tree.nodes:
        if n.type == 'BACKGROUND': n.inputs[0].default_value = (.32, .40, .47, 1); n.inputs[1].default_value = .75
    motores = {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items}; sc.render.engine = next(e for e in ('BLENDER_EEVEE', 'BLENDER_EEVEE_NEXT', 'BLENDER_WORKBENCH') if e in motores)
    sc.view_settings.view_transform = 'Standard'; sc.render.resolution_x = ancho; sc.render.resolution_y = round(ancho * H * filas / (W * columnas)); sc.render.resolution_percentage = 100
    sc.render.filepath = archivo; sc.render.image_settings.file_format = 'PNG'; bpy.ops.render.render(write_still=True); print('FOTO', archivo, flush=True)
