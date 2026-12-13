"""Colores vivos para los niños: aviva saturación, contraste y brillo de los escenarios.
   a_webp.py lo aplica al convertir; para avivar de nuevo los .webp ya hechos (¡solo una vez!):
   python herramientas/vivos.py"""
from pathlib import Path
from PIL import Image, ImageEnhance

# De día: colores intensos. De noche (apagón, '_0'): algo más de color y de luz, sin dejar de ser de noche.
DIA, NOCHE = (1.35, 1.06, 1.05), (1.3, 1.04, 1.12)


def vivo(im, noche=False):
    sat, con, bri = NOCHE if noche else DIA
    im = im.convert('RGBA')
    a = im.getchannel('A')
    rgb = ImageEnhance.Color(im.convert('RGB')).enhance(sat)
    rgb = ImageEnhance.Contrast(rgb).enhance(con)
    rgb = ImageEnhance.Brightness(rgb).enhance(bri)
    o = rgb.convert('RGBA')
    o.putalpha(a)
    return o


if __name__ == '__main__':
    raiz = Path(__file__).resolve().parent.parent
    for p in [*raiz.joinpath('assets/arte').glob('*.webp'), *raiz.joinpath('assets/menu').glob('mundo*.webp')]:
        vivo(Image.open(p), p.stem.endswith('_0')).save(p, quality=90, method=6)
