"""Pasa build/horneado/*.png a assets/boxeo/*.webp (ver hornear_boxeo_test.dart)."""
from pathlib import Path
from PIL import Image

raiz = Path(__file__).resolve().parent.parent
for f in sorted((raiz / 'build' / 'horneado').glob('*.png')):
    d = raiz / 'assets' / 'boxeo' / f'{f.stem}.webp'
    Image.open(f).convert('RGB').save(d, 'WEBP', quality=91, method=5)
    print(d.name, d.stat().st_size // 1024, 'KB')
