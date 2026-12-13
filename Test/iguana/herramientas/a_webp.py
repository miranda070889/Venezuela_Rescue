"""Convierte assets/arte/*.png en WebP, que pesa mucho menos, con los colores avivados (vivos.py)."""
from pathlib import Path
from PIL import Image
from vivos import vivo
for p in Path(__file__).resolve().parent.parent.joinpath('assets/arte').glob('*.png'):
    vivo(Image.open(p), p.stem.endswith('_0')).save(p.with_suffix('.webp'), quality=90, method=6)
    p.unlink()
