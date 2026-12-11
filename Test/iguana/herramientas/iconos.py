"""Genera los iconos y la pantalla de arranque de todas las plataformas desde el logo.
   python herramientas/logo.py && python herramientas/iconos.py"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
raiz = Path(__file__).resolve().parent.parent
im = Image.open(raiz / 'herramientas/arte/logo.jpg').convert('RGB')
res = raiz / 'android/app/src/main/res'


def cuadro(lado, tam, radio=0, margen=0):
    """Recorte centrado de [lado] px del logo, llevado a [tam]. radio y margen son fracciones de tam."""
    n = tam * 4 if tam < 256 else tam * 2
    g = max(0, (lado - 1024 + 1) // 2)
    base = Image.fromarray(np.pad(np.asarray(im), ((g, g), (g, g), (0, 0)), mode='edge'))
    c = base.width / 2
    dentro = round(n * (1 - 2 * margen))
    r = base.resize((dentro, dentro), Image.LANCZOS, box=(c - lado / 2, c - lado / 2, c + lado / 2, c + lado / 2))
    if radio or margen:
        m = Image.new('L', (dentro, dentro), 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, dentro - 1, dentro - 1), round(dentro * radio), fill=255)
        r.putalpha(m)
        o = Image.new('RGBA', (n, n))
        o.paste(r, ((n - dentro) // 2,) * 2)
        r = o
    return r.resize((tam, tam), Image.LANCZOS)


def guardar(i, ruta):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    i.save(ruta, optimize=True)


# Android: el adaptable mide 108dp y solo se ve un círculo de 72dp; el logo queda dentro.
for d, e in (('m', 1), ('h', 1.5), ('xh', 2), ('xxh', 3), ('xxxh', 4)):
    guardar(cuadro(790, int(48 * e), .2), res / f'mipmap-{d}dpi/ic_launcher.png')
    guardar(cuadro(1240, int(108 * e)), res / f'mipmap-{d}dpi/ic_launcher_foreground.png')

logo = Image.open(raiz / 'assets/menu/logo.webp')
splash = lambda ancho: logo.resize((ancho, round(ancho * logo.height / logo.width)), Image.LANCZOS)
(res / 'drawable-xxhdpi').mkdir(exist_ok=True)
splash(780).save(res / 'drawable-xxhdpi/splash_logo.webp', quality=90, method=6)

# iOS y macOS: mismos archivos y tamaños que ya existen.
for p in (raiz / 'ios/Runner/Assets.xcassets/AppIcon.appiconset').glob('*.png'):
    guardar(cuadro(820, Image.open(p).width), p)
for k, s in ((1, ''), (2, '@2x'), (3, '@3x')):
    guardar(splash(260 * k), raiz / f'ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{s}.png')
for p in (raiz / 'macos/Runner/Assets.xcassets/AppIcon.appiconset').glob('*.png'):
    guardar(cuadro(800, Image.open(p).width, .225, .09), p)

# Web y Windows.
for n in (192, 512):
    guardar(cuadro(790, n, .2), raiz / f'web/icons/Icon-{n}.png')
    guardar(cuadro(1000, n), raiz / f'web/icons/Icon-maskable-{n}.png')
guardar(cuadro(760, 32, .2), raiz / 'web/favicon.png')
tam = [16, 24, 32, 48, 64, 128, 256]
v = [cuadro(780, t, .2) for t in tam]
v[-1].save(raiz / 'windows/runner/resources/app_icon.ico', sizes=[(t, t) for t in tam], append_images=v[:-1])
