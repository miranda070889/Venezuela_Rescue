"""Pasa build/horneado/*.png a assets/boxeo/*.webp (ver hornear_boxeo_test.dart). Con un nombre, solo ese."""
import sys
from pathlib import Path
from PIL import Image

raiz = Path(__file__).resolve().parent.parent
for f in sorted((raiz / 'build' / 'horneado').glob(f'{sys.argv[1]}.png' if len(sys.argv) > 1 else '*.png')):
    d = raiz / 'assets' / 'boxeo' / f'{f.stem}.webp'
    # Las calles tienen huecos (rejas, matas, postes): conservan la transparencia.
    Image.open(f).convert('RGBA' if f.stem in ('calle', 'vista_hermosa', 'jaula', 'vacio', 'fabrica', 'placa', 'casa') else 'RGB').save(d, 'WEBP', quality=91, method=5)
    print(d.name, d.stat().st_size // 1024, 'KB')
