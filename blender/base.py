"""Base del lobby en Blender: mallas agrupadas por módulo, material y color, igual que irán a Roblox.
Cada (módulo, material, color) será una MeshPart con el material de Roblox de ese nombre: por eso no hay texturas propias.
Todo se escribe en ejes de Roblox (x, y arriba, z; el frente mira a -Z). 1 unidad = 1 stud."""
import bpy, bmesh, math, random, os, sys
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gente as G
from gente import T, A, C4, C4i, P, srgb, N
AQUI = os.path.dirname(os.path.abspath(__file__))
PI = math.pi
FUENTES = os.environ.get('VOY_FUENTES', '')

# Colores: los de la captura de referencia, medidos, y los del juego (Build.Colors)
C = dict(
    plaster='D3C5A3', plaster2='DCD0B2', wood='74543E', dark='4A372F', light='BAA47A', plank='504A56', floor='8E6A48',
    stone='6E7C92', stone2='58667C', slab='4C5C78', roof='3E5668', roof2='34495A', sill='5C6B80', iron='24282F', maroon='5C222E',
    amber='E8AE52', glow='FFC46E', gold='D9A441', cream='EFE6CF', grass='3F7F48', leaf='2F5E43', leaf2='41744A', bark='7F7A78',
    panel='20242C', teal='3C7478', red='A63E3A', yellow='D6AC4A', white='F2EFE6', navy='2A3A4E', carpet='7E2A32', rope='AC9268')

class Mod:
    """Un módulo del lobby. Junta geometría por (material, color)."""
    todos = {}
    def __init__(s, name, bevel=.12):
        s.n = name; s.g = {}; s.b = bevel; s.rng = random.Random(name); s.inst = 0; Mod.todos[name] = s; s.meshes = None
    def raw(s, verts, faces, mat, col, M=Matrix(), loc=None, smooth=False):
        k = (mat, C.get(col, col), smooth); g = s.g.setdefault(k, dict(v=[], f=[], l=[]))
        n = len(g['v']); off = Vector([s.rng.uniform(0, 90) for _ in range(3)])
        for i, v in enumerate(verts):
            v = Vector(v); g['v'].append(tuple(C4 @ (M @ v))); q = Vector(loc[i]) if loc else v; g['l'].append(tuple(q + off))
        g['f'] += [[i + n for i in f] for f in faces]
    def box(s, M, size, mat, col, bev=None, taper=None):
        """Bloque con el canto matado. taper=(tx,tz): cuánto se estrecha arriba."""
        x, y, z = [v / 2 for v in size]; b = s.b if bev is None else bev; b = min(b, min(size) * .3)
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            t = taper if taper and v.co.y > 0 else (1, 1); v.co = Vector((v.co.x * size[0] * t[0], v.co.y * size[1], v.co.z * size[2] * t[1]))
        if b > .015: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=b, segments=1, affect='EDGES', profile=.5, clamp_overlap=True)
        s._bm(bm, mat, col, M, size)
    def _bm(s, bm, mat, col, M, size=None, smooth=False):
        bm.verts.index_update(); vs = [v.co.copy() for v in bm.verts]; loc = None
        if size and mat in ('Wood', 'WoodPlanks', 'Metal'):
            ax = sorted(range(3), key=lambda i: -size[i]); loc = [(v[ax[0]], v[ax[1]], v[ax[2]]) for v in vs]
        s.raw(vs, [[v.index for v in f.verts] for f in bm.faces], mat, col, M, loc, smooth); bm.free()
    def prism(s, M, poly, depth, mat, col, bev=0):
        """Polígono (x,y) antihorario visto desde -Z... se extruye en Z, centrado."""
        bm = bmesh.new(); a = [bm.verts.new((p[0], p[1], -depth / 2)) for p in poly]; b = [bm.verts.new((p[0], p[1], depth / 2)) for p in poly]; n = len(poly)
        bm.faces.new(a); bm.faces.new(b[::-1])
        for i in range(n): bm.faces.new((a[i], b[i], b[(i + 1) % n], a[(i + 1) % n]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if bev: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .5], offset=bev, segments=1, affect='EDGES', profile=.5, clamp_overlap=True)
        xs = [p[0] for p in poly]; ys = [p[1] for p in poly]; s._bm(bm, mat, col, M, (max(xs) - min(xs), max(ys) - min(ys), depth))
    def cyl(s, M, r, h, mat, col, n=12, r2=None, bev=0, smooth=True):
        """Cilindro o cono de pie, con la base en M."""
        r2 = r if r2 is None else r2; pr = [(r, 0), (r2, h)]
        if bev: pr = [(r - bev, 0), (r, bev), (r2, h - bev), (r2 - bev, h)]
        s.lathe(M, pr, mat, col, n, smooth)
    def lathe(s, M, prof, mat, col, n=16, smooth=True, caps=True):
        vs = []; fs = []
        for r, y in prof:
            for i in range(n): t = i / n * 2 * PI + PI / n; vs.append((math.cos(t) * r, y, math.sin(t) * r))
        for k in range(len(prof) - 1):
            for i in range(n): a, b = k * n, (k + 1) * n; j = (i + 1) % n; fs.append((a + i, b + i, b + j, a + j))
        if caps: fs.append(tuple(range(n))); fs.append(tuple((len(prof) - 1) * n + i for i in range(n))[::-1])
        s.raw(vs, fs, mat, col, M, None, smooth)
    def tube(s, pts, rad, mat, col, n=6, M=Matrix(), smooth=True, close=False):
        pts = [Vector(p) for p in pts]; R = rad if hasattr(rad, '__len__') else [rad] * len(pts); vs = []; fs = []; up = Vector((.13, .97, .2))
        for i, p in enumerate(pts):
            d = ((pts[(i + 1) % len(pts)] - pts[i - 1]) if close else (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])).normalized(); a = d.cross(up)
            if a.length < .2: a = d.cross(Vector((1, 0, 0)))
            a.normalize(); b = d.cross(a)
            for k in range(n): t = k / n * 2 * PI; vs.append(p + (a * math.cos(t) + b * math.sin(t)) * R[i])
        m = len(pts); L = 0; loc = []
        for i in range(m):
            if i: L += (pts[i] - pts[i - 1]).length
            loc += [(L, k / n * 3, 0) for k in range(n)]
        for i in range(m if close else m - 1):
            for k in range(n): a = i * n; b = ((i + 1) % m) * n; j = (k + 1) % n; fs.append((a + k, a + j, b + j, b + k))
        if not close: fs.append(tuple(range(n))[::-1]); fs.append(tuple((m - 1) * n + k for k in range(n)))
        s.raw(vs, fs, mat, col, M, loc, smooth)
    def build(s):
        if s.meshes is not None: return s.meshes
        s.meshes = []; s.tris = 0
        for (mat, col, smooth), g in s.g.items():
            me = bpy.data.meshes.new(f'{s.n}__{mat}__{col}'); me.from_pydata(g['v'], [], g['f'])
            bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
            if mat != "Gui": bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(me); bm.free()
            at = me.attributes.new('loc', 'FLOAT_VECTOR', 'POINT'); at.data.foreach_set('vector', np.array(g['l'], np.float32).ravel())
            me.materials.append(material(mat, col)); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(50 if smooth else 28)); me.update()
            s.tris += sum(len(p.vertices) - 2 for p in me.polygons); s.meshes.append(me)
        return s.meshes
    def put(s, M=Matrix(), coll=None):
        obs = []; s.inst += 1; col = coll or coleccion(s.n)
        for me in s.build():
            o = bpy.data.objects.new(me.name, me); o.matrix_world = C4 @ M @ C4i; col.objects.link(o); obs.append(o)
        return obs

def coleccion(name):
    c = bpy.data.collections.get(name)
    if not c: c = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(c)
    return c

# Materiales: imitan a los de Roblox -------------------------------------------------------------------
_M = {}
def material(name, col):
    k = (name, col)
    if k in _M: return _M[k]
    m = bpy.data.materials.new(f'{name}_{col}'); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); n = N(nt); _M[k] = m
    out = n('ShaderNodeOutputMaterial'); rgb = srgb(col); base = rgb + (1,); loc = n('ShaderNodeAttribute', attribute_name='loc').outputs[1]
    m.diffuse_color = base
    def fin(c, rough, h=None, dist=.05, st=.5, spec=.25, metal=0, **kw):
        ins = {'Base Color': c if hasattr(c, 'is_output') else base, 'Roughness': rough, 'Specular IOR Level': spec, 'Metallic': metal}; ins.update(kw)
        if h is not None: ins['Normal'] = n('ShaderNodeBump', {'Height': h, 'Distance': dist, 'Strength': st}).outputs[0]
        b = n('ShaderNodeBsdfPrincipled', ins); n.link(b.outputs[0], out.inputs[0])
    if name == 'Neon':
        e = n('ShaderNodeEmission', {'Color': base, 'Strength': 1.05}); n.link(e.outputs[0], out.inputs[0])
    elif name == 'Humo':
        f = n('ShaderNodeLayerWeight', {'Blend': .5}).outputs[1]; a = n.math('MULTIPLY', n.math('POWER', n.math('SUBTRACT', 1, f), 1.6), .5); mx = n('ShaderNodeMixShader', {0: a, 1: n('ShaderNodeBsdfTransparent').outputs[0], 2: n('ShaderNodeBsdfDiffuse', {'Color': base}).outputs[0]}); n.link(mx.outputs[0], out.inputs[0])
    elif name == 'Gui':
        e = n('ShaderNodeEmission', {'Color': base, 'Strength': .72}); d = n('ShaderNodeBsdfDiffuse', {'Color': base}); mx = n('ShaderNodeMixShader', {0: .32, 1: e.outputs[0], 2: d.outputs[0]}); n.link(mx.outputs[0], out.inputs[0])
    elif name == 'Slate':
        a = n.noise(loc, .22, 7, .62, .5); b = n.noise(loc, 1.6, 5, .62, .3, (1, 2.4, 1)); h = n.math('ADD', n.math('MULTIPLY', a, .8), n.math('MULTIPLY', b, .4))
        fin(n.mix(1, base[:3], n.ramp(h, [(.4, .66), (.6, 1), (.82, 1.28)]), 'MULTIPLY'), .78, h, .16, .55)
    elif name == 'Plaster':
        a = n.noise(loc, .13, 6, .62, .4); b = n.noise(loc, 1.1, 6, .7, .2); h = n.math('ADD', a, n.math('MULTIPLY', b, .5))
        fin(n.mix(1, base[:3], n.ramp(h, [(.5, .88), (.72, 1), (.95, 1.05)]), 'MULTIPLY'), .92, h, .07, .5, .15)
    elif name in ('Wood', 'WoodPlanks'):
        g = n.noise(loc, .8, 6, .6, 1.2, (.12, 2.2, 2.2)); f = n.noise(loc, 6, 3, .6, 0, (.05, 1.6, 1.6)); h = n.math('ADD', g, n.math('MULTIPLY', f, .5)); c = n.mix(1, base[:3], n.ramp(g, [(.3, .68), (.52, 1), (.8, 1.24)]), 'MULTIPLY')
        if name == 'WoodPlanks':
            br = n('ShaderNodeTexBrick', {'Vector': loc, 'Scale': 1, 'Mortar Size': .05, 'Mortar Smooth': .3, 'Brick Width': 11, 'Row Height': 1.6, 'Color1': (.86, .86, .86, 1), 'Color2': (1.12, 1.12, 1.12, 1), 'Mortar': (.34, .34, .34, 1), 'Bias': 0})
            c = n.mix(1, c, br.outputs[0], 'MULTIPLY'); h = n.math('SUBTRACT', n.math('MULTIPLY', h, .35), br.outputs[1])
        fin(c, .74, h, .05, .5)
    elif name in ('Grass', 'LeafyGrass'):
        a = n.noise(loc, 1.4, 6, .7, .3); fin(n.mix(1, base[:3], n.ramp(a, [(.3, .62), (.52, 1), (.75, 1.4)]), 'MULTIPLY'), .92, a, .12, .6, .1)
    elif name == 'Fabric':
        a = n.noise(loc, 1.3, 5); fin(n.mix(1, base[:3], n.ramp(a, [(.3, .82), (.7, 1.12)]), 'MULTIPLY'), .95, a, .03, .4, .1)
    elif name == 'Metal':
        a = n.noise(loc, .9, 5, .6, .4); fin(n.mix(1, base[:3], n.ramp(a, [(.3, .85), (.7, 1.2)]), 'MULTIPLY'), .42, a, .01, .3, .5, .55)
    elif name == 'Marble':
        a = n.noise(loc, .5, 8, .6, 1.6); fin(n.mix(1, base[:3], n.ramp(a, [(.42, .84), (.5, 1), (.58, .94)]), 'MULTIPLY'), .35, None, spec=.4)
    elif name == 'Glass':
        fin(None, .08, None, spec=.6, **{'Alpha': .22})
    else: fin(None, .55, None, spec=.3)
    return m

# Carteles: lo que en el juego son SurfaceGui ---------------------------------------------------------
_F = {}
def fuente(bold=False):
    k = 'Montserrat-Bold.ttf' if bold else 'Montserrat-Black.ttf'
    if k not in _F: _F[k] = bpy.data.fonts.load(os.path.join(FUENTES, k)) if FUENTES else None
    return _F[k]
class Gui:
    """Dibuja sobre una cara que mira a -Z. x a la derecha de quien lee, y hacia arriba, desde el centro."""
    n = 0
    def __init__(s, M, coll='Carteles'):
        s.M = M @ A(0, PI, 0); Gui.n += 1; s.m = Mod(f'gui{Gui.n}', 0); s.c = coleccion(coll); s.z = .02
    def lift(s): s.z += .004; return s.z
    def capa(s, z=.03): s.z = z   # cada fila empieza a la misma altura; si no, el cartel acaba separándose de la pared
    def poly(s, pts, col): z = s.lift(); s.m.raw([(x, y, z) for x, y in pts], [tuple(range(len(pts)))], 'Gui', col, s.M)
    def rect(s, x, y, w, h, col, r=0):
        if r <= 0: return s.poly([(x - w / 2, y - h / 2), (x + w / 2, y - h / 2), (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)], col)
        r = min(r, w / 2, h / 2); pts = []
        for cx, cy, a in ((x + w / 2 - r, y - h / 2 + r, -PI / 2), (x + w / 2 - r, y + h / 2 - r, 0), (x - w / 2 + r, y + h / 2 - r, PI / 2), (x - w / 2 + r, y - h / 2 + r, PI)):
            pts += [(cx + math.cos(a + i / 5 * PI / 2) * r, cy + math.sin(a + i / 5 * PI / 2) * r) for i in range(6)]
        s.poly(pts, col)
    def text(s, x, y, txt, size, col='white', al='CENTER', maxw=None, bold=False, wrap=None, gap=1.0):
        cu = bpy.data.curves.new('txt', 'FONT'); cu.body = txt; cu.size = size; cu.align_x = al; cu.align_y = 'CENTER' if not wrap else 'TOP'; f = fuente(bold)
        if f: cu.font = f
        if wrap: cu.text_boxes[0].width = wrap; cu.text_boxes[0].x = -wrap / 2 if al == 'CENTER' else 0; cu.space_line = gap
        cu.materials.append(material('Gui', C.get(col, col))); o = bpy.data.objects.new('txt', cu); s.c.objects.link(o); sx = 1
        if maxw:
            bpy.context.view_layer.update(); w = o.dimensions.x
            if w > maxw: sx = maxw / w
        o.matrix_world = C4 @ s.M @ T(x, y, s.lift()) @ Matrix.Diagonal((sx, sx, 1, 1)); return o
    def crown(s, x, y, w, col='red', gem=None):
        """y = por dónde se apoya."""
        h = w * .62; pts = [(-.5, 0), (.5, 0), (.56, .62), (.27, .36), (0, .8), (-.27, .36), (-.56, .62)]; s.poly([(x + a * w, y + b * h / .8) for a, b in pts][:], col) if False else None
        z = s.lift(); vs = [(x - .5 * w, y, z), (x + .5 * w, y, z), (x + .5 * w, y + .22 * h, z), (x - .5 * w, y + .22 * h, z), (x + .56 * w, y + .8 * h, z), (x + .25 * w, y + .4 * h, z), (x, y + h, z), (x - .25 * w, y + .4 * h, z), (x - .56 * w, y + .8 * h, z)]
        s.m.raw(vs, [(0, 1, 2, 3), (2, 4, 5), (3, 2, 5, 7), (5, 6, 7), (7, 8, 3)], 'Gui', col, s.M)
        for a, b in ((-.56, .84), (0, 1.04), (.56, .84)): s.rect(x + a * w, y + b * h, w * .13, w * .13, gem or col, w * .06)
    def cara(s, x, y, size, seed, frame=None):
        """Retrato inventado de un jugador."""
        r = random.Random(seed * 7 + 3); k = size
        if frame: s.rect(x, y, k * 1.12, k * 1.12, frame, k * .1)
        s.rect(x, y, k, k, r.choice(['5B6B84', '6A7F78', '7C6A86', '8A765C', '4F7480', '86636A']), k * .07); skin = r.choice(['F0C6A0', 'C98F62', '8E5C3E', 'F4D4B8', 'B47C54', 'DDA678']); hair = r.choice(['2A1C18', '6A4028', 'D8A24A', '3A3A46', 'A8482E', 'E6E0D2', '5A3E86']); top = r.choice(['A63E3A', '2F6F8C', '3F7F48', 'D6AC4A', '6A4A8E', 'E8E2D2', '22304A'])
        s.rect(x, y - k * .4, k * .62, k * .2, top, k * .05); s.rect(x, y - k * .02, k * .5, k * .54, skin, k * .1); q = r.randrange(4)
        s.rect(x, y + k * .23, k * .56, k * .17, hair, k * .07)
        if q == 1: s.rect(x - k * .25, y + k * .04, k * .08, k * .42, hair, k * .03); s.rect(x + k * .25, y + k * .04, k * .08, k * .42, hair, k * .03)
        if q == 2: s.rect(x, y + k * .3, k * .5, k * .12, top, k * .04); s.rect(x, y + k * .235, k * .72, k * .05, top, k * .02)
        for g in (-1, 1): s.rect(x + g * k * .11, y + k * .03, k * .065, k * .12, '1E1A1C', k * .03)
        s.poly([(x - k * .11, y - k * .1), (x - k * .05, y - k * .155), (x + k * .05, y - k * .155), (x + k * .11, y - k * .1), (x + k * .04, y - k * .12), (x - k * .04, y - k * .12)], '6A2A2A')
    def done(s): s.m.put(coll=s.c)
