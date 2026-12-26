"""Pasa las portadas de la entrada (ver portadas_inicio_test.dart) a assets/boxeo."""
from PIL import Image

for n in ('boxeo', 'calle', 'impostor'):
    Image.open(f'build/capturas/portada_{n}.png').convert('RGB').save(f'assets/boxeo/portada_{n}.webp', quality=86, method=6)
