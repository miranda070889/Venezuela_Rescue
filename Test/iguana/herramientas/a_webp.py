"""Convierte assets/arte/*.png en WebP, que pesa mucho menos."""
from pathlib import Path
from PIL import Image
for p in Path(__file__).resolve().parent.parent.joinpath('assets/arte').glob('*.png'):
    Image.open(p).save(p.with_suffix('.webp'), quality=90, method=6)
    p.unlink()
