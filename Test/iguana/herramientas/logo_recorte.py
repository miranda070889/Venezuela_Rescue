"""Logo sin el fondo azul oscuro, para ponerlo sobre el paisaje animado del menú.
   python herramientas/logo_recorte.py   ->  assets/menu/logo_solo.webp"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

raiz = Path(__file__).resolve().parent.parent
a = np.asarray(Image.open(raiz / 'herramientas/arte/logo.jpg').convert('RGB')).astype(float)
h, w, _ = a.shape
# El fondo: un degradado azul noche, oscuro y poco saturado.
fondo_k = np.array([22, 40, 52.])
d = np.sqrt(((a - fondo_k) ** 2).sum(-1))
lum = a.mean(-1)
parece = (d < 40) | (lum < 34)


def dilata(m):
    o = m.copy()
    o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
    return o


# Fondo = lo que parece fondo y se alcanza desde el borde de la imagen.
f = np.zeros((h, w), bool)
f[0, :] = f[-1, :] = f[:, 0] = f[:, -1] = True
f &= parece
while True:
    n = dilata(f) & parece
    if n.sum() == f.sum(): break
    f = n
# Logo = lo que queda unido al centro (así se van las chispitas sueltas del fondo).
g = np.zeros((h, w), bool); g[h // 2, w // 2] = True
solido = ~f
while True:
    n = dilata(g) & solido
    if n.sum() == g.sum(): break
    g = n
alfa = Image.fromarray((g * 255).astype('uint8')).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.4))
o = Image.fromarray(a.astype('uint8')).convert('RGBA')
o.putalpha(alfa)
o = o.crop(o.getbbox())
o.save(raiz / 'assets/menu/logo_solo.webp', quality=92, method=6)
print(o.size)
