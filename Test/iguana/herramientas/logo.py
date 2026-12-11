"""Prepara el logo del menú: recorta y difumina los bordes para que se funda con el fondo.
   python herramientas/logo.py"""
from pathlib import Path
import numpy as np
from PIL import Image
raiz = Path(__file__).resolve().parent.parent
im = Image.open(raiz / 'herramientas/arte/logo.jpg').convert('RGB')
a = np.asarray(im).astype(float)
y, x = np.mgrid[0:1024, 0:1024]
# 1 dentro del escudo; baja suavemente hasta 0 antes del borde de la imagen.
dx = np.maximum(np.maximum(150 - x, x - 875), 0); dy = np.maximum(np.maximum(160 - y, y - 865), 0)
m = np.clip(1 - np.hypot(dx, dy) / 110, 0, 1); m = m * m * (3 - 2 * m)
o = Image.fromarray(np.dstack([a, m * 255]).astype('uint8'), 'RGBA').crop((40, 50, 985, 975))
o.save(raiz / 'assets/menu/logo.webp', quality=92, method=6)
