"""Fotografía lobby.blend. Uso: vistas.py ancho muestras vista1,vista2 (o todas)"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, time, math
import gente as G, post
from gente import T, A
from mathutils import Matrix, Vector
arg = sys.argv[sys.argv.index('--') + 1:]; ancho = int(arg[0]); spp = int(arg[1]); cuales = arg[2].split(',') if len(arg) > 2 and arg[2] != 'todas' else None
bpy.ops.wm.open_mainfile(filepath=os.path.join(G.S, 'lobby.blend')); sc = bpy.context.scene
m = lambda k: Matrix([list(sc[k])[i * 4:i * 4 + 4] for i in range(4)])
S, TI = m('salon'), m('tienda'); w = lambda M, x, y, z: tuple(M @ Vector((x, y, z)))
# nombre: (cámara, mira a, campo de visión, exposición)
V = {
 '1-llegada': ((2.6, 15, 88), (0, 13.2, 14), 96, 1.3),
 '2-salon-fuera': (w(S, 17, 10, -47), w(S, 0, 24.5, 0), 94, 1.3),
 '3-salon-top10': (w(S, 0, 10.5, 1), w(S, 0, 17, 62), 74, 1.2),
 '4-salon-primeros': (w(S, -24, 11, 27), w(S, 44, 17, 31.5), 72, 1.2),
 '5-salon-top50': (w(S, 22, 11, 28), w(S, -44, 16.5, 31.5), 72, 1.2),
 '6-tienda-fuera': (w(TI, -20, 9, -42), w(TI, 0, 19, 0), 84, 1.3),
 '7-tienda-dentro': (w(TI, 0, 11.5, -2), w(TI, 0, 9.4, 54), 100, 1.2),
 '8-tienda-pared': (w(TI, -5, 9.5, 31), w(TI, 41, 10, 26.5), 80, 1.2),
 '9-plaza-muelle': ((9, 13.5, 21), (-3, 15, -120), 84, 1.3),
 '10-desde-arriba': ((0, 175, 215), (0, 0, -30), 66, 1.3),
 '11-top10-fuera': ((-50, 11, -72), (-88, 23, -126), 78, 1.3),
 '12-ficha': (w(TI, 8, 10.5, 30), w(TI, 14.6, 9.2, 52), 64, 1.2),
}
G.OUT = post.OUT = os.environ['VOY_OUT']
for n, (c, a, fov, ex) in V.items():
    if cuales and n.split('-')[0] not in cuales: continue
    t = time.time(); G.camera(c, a, 18 / math.tan(math.radians(fov) / 2)); G.render(n, ancho, round(ancho * 9 / 16), spp); post.finish(n, exposure=ex, bloom=.06, sat=1.0, contrast=1.0, vig=0, sharpen=.2); print('RENDER', n, round(time.time() - t, 1), 's', flush=True)
