"""Uso: hacer.sh [salida de las fotos] [grupo o nombres, separados por comas] [vista] — sin fotos, solo exporta."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import importlib, json
import solidos as S
for f in ('armas', 'skins', 'auras', 'numeros', 'golpes'):
    if os.path.exists(os.path.join(S.AQUI, f + '.py')): importlib.import_module(f)
a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
datos = {}
for clave, m in S.Modelo.todos.items():
    datos[clave] = m.datos(); mats = {(o['hueso'], o['mat']) for o in m.solidos}
    print('MODELO', clave, len(m.solidos), 'solidos', m.tris, 'triangulos', len(mats), 'piezas', sum(len(o['p']) for o in datos[clave]['solidos']), 'cortes', flush=True)
json.dump(datos, open(os.path.join(S.AQUI, 'modelos.json'), 'w'), separators=(',', ':'))
if a:
    cuales = a[1].split(',') if len(a) > 1 else ['Armas']; vista = a[2] if len(a) > 2 else 'lado'; col = int(a[3]) if len(a) > 3 else 4
    ms = [m for k, m in S.Modelo.todos.items() if m.grupo in cuales or m.nombre in cuales]
    S.hoja(ms, a[0], col, vista=vista)
