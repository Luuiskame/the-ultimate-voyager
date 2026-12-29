"""Junta varias imágenes en una hoja para revisarlas de un vistazo. Uso: hoja.py salida ancho columnas a.png b.png ..."""
import sys, os, bpy, numpy as np
a = sys.argv[sys.argv.index('--') + 1:]; W = int(a[1]); k = int(a[2]); H = W * 9 // 16; fs = a[3:]; n = -(-len(fs) // k); o = np.ones((n * H, k * W, 4), np.float32)
for i, f in enumerate(fs):
    im = bpy.data.images.load(f); im.scale(W, H); p = np.empty(W * H * 4, np.float32); im.pixels.foreach_get(p); r, c = divmod(i, k); o[(n - 1 - r) * H:(n - r) * H, c * W:(c + 1) * W] = p.reshape(H, W, 4)
im = bpy.data.images.new('h', k * W, n * H); im.pixels.foreach_set(o.ravel()); im.filepath_raw = a[0]; im.file_format = 'PNG'; im.save(); print('PNG', a[0])
