"""Pega el BMW en la portada del Rally: solo él, su sombra y sus luces; lo demás queda como estaba.
python herramientas/portada_bmw.py <portada de antes> <salida.webp> <sin él, luz roja.png> <con él, roja.png> <sin él, azul.png> <con él, azul.png>
Las tomas: portada_bmw_test.dart con HORA=.072 (roja) y .432 (azul)."""
import sys
import numpy as np
from PIL import Image, ImageFilter

abre = lambda f: np.asarray(Image.open(f).convert('RGB')).astype(float)
o, sale = abre(sys.argv[1]), sys.argv[2]
a, b, a2, b2 = map(abre, sys.argv[3:7])
d = abs(b - a).max(2)
# Lo que cambió mucho es el auto; alrededor queda la sombra, que se pasa oscureciendo el piso de la foto en la misma proporción.
m = Image.fromarray(((d > 7) * 255).astype('uint8')).filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))
m = np.asarray(m.filter(ImageFilter.GaussianBlur(.8))).astype(float)[..., None] / 255
sombra = np.asarray(Image.fromarray(np.clip((b.mean(2) + 3) / (a.mean(2) + 3) * 128, 0, 255).astype('uint8')).filter(ImageFilter.GaussianBlur(2))).astype(float)[..., None] / 128
r = o * np.where(d[..., None] > 1, np.clip(sombra, .2, 1.0), 1) * (1 - m) + b * m
# La luz azul encima de la roja: las dos prendidas.
r += np.clip(b2 - b, 0, 255) * m
y, x = np.mgrid[0:o.shape[0], 0:o.shape[1]]


def brilla(px, py, radio, color, fuerza):
    global r
    q = np.hypot(x - px, y - py) / radio
    luz = (np.exp(-q * q * 9) + .42 * np.exp(-q * 3.2) * np.clip(1 - q / 1.6, 0, 1))[..., None] * np.array(color, float) * fuerza
    r = 255 - (255 - np.clip(r, 0, 255)) * (255 - np.clip(luz, 0, 255)) / 255


# Las de policía: cada mitad de la barra con su color y su resplandor.
for px in (252, 274):
    brilla(px, 214, 62, (255, 34, 22), .62)
for px in (186, 210):
    brilla(px, 218, 62, (36, 90, 255), .75)
# Los faros: los cuatro ojos, blancos y con su resplandor.
for px, py, k in ((123, 382, 1), (154, 386, 1), (377, 357, .85), (396, 348, .8)):
    brilla(px, py, 52 * k, (255, 246, 226), .95)
    brilla(px, py, 13 * k, (255, 255, 255), 1.3)
Image.fromarray(np.clip(r + .5, 0, 255).astype('uint8')).save(sale, quality=90, method=6)
