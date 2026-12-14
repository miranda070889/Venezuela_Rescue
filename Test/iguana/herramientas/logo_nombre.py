"""Solo el nombre "Venezuela Rescue", recortado del logo, para el menú (el escudo repetía el paisaje).
   python herramientas/logo_nombre.py   ->  assets/menu/nombre.webp"""
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

raiz = Path(__file__).resolve().parent.parent
E = 2  # Se trabaja al doble para que los bordes queden suaves.
caja = (130, 440, 900, 750)
a = Image.open(raiz / 'herramientas/arte/logo.jpg').convert('RGB').crop(caja)
a = a.resize((a.width * E, a.height * E), Image.LANCZOS)

# Alrededor de las letras, sin el escudo, las alas ni la bandera.
borde = [(72, 96), (1362, 96), (1488, 366), (1478, 376), (1345, 376), (1300, 352), (1242, 352),
         (1242, 570), (286, 570), (286, 368), (262, 376), (140, 376)]
zona = Image.new('L', a.size, 0)
ImageDraw.Draw(zona).polygon(borde, fill=255)

# Las letras son claras (plata, amarillo y sus biseles); la placa de atrás es azul oscuro.
r, g, b = a.split()
claro = ImageChops.lighter(ImageChops.lighter(r, g), b).point(lambda v: 255 if v > 112 else 0)
letras = ImageChops.multiply(claro, zona).filter(ImageFilter.MedianFilter(5))


def sin_migas(m, minimo=2500):
    """Borra las manchas pequeñas sueltas (chispas y trozos del escudo): quedan solo las letras."""
    m = m.point(lambda v: 255 if v > 127 else 0)
    ancho = m.width
    while True:
        datos = m.tobytes()
        i = datos.find(255)
        if i < 0:
            break
        ImageDraw.floodfill(m, (i % ancho, i // ancho), 100)
        area = m.histogram()[100]
        m = m.point(lambda v, marca=200 if area >= minimo else 0: marca if v == 100 else v)
    return m.point(lambda v: 255 if v == 200 else 0)


letras = sin_migas(letras)


def crecer(m, px):
    for _ in range(px // 2):
        m = m.filter(ImageFilter.MaxFilter(5))
    return m


suave = lambda m, s: m.filter(ImageFilter.GaussianBlur(s))
relieve = suave(crecer(letras, 4), .8)
contorno = suave(crecer(letras, 16), 1.2)
aire = 30
lienzo = (a.width + aire * 2, a.height + aire * 2)


def capa(color, alfa):
    o = Image.new('RGBA', lienzo, color + (0,))
    m = Image.new('L', lienzo, 0)
    m.paste(alfa, (aire, aire))
    o.putalpha(m)
    return o


# Sombra suave, contorno azul noche y encima las letras originales.
sombra = Image.new('L', a.size, 0)
sombra.paste(contorno, (0, 10))
o = capa((0, 0, 0), suave(sombra, 9).point(lambda v: v * 55 // 100))
o.alpha_composite(capa((14, 26, 44), contorno))
arriba = Image.new('RGBA', lienzo, (0, 0, 0, 0))
tinta = a.convert('RGBA')
tinta.putalpha(relieve)
arriba.paste(tinta, (aire, aire))
o.alpha_composite(arriba)
o = o.crop(o.getbbox())
o = o.resize((960, round(o.height * 960 / o.width)), Image.LANCZOS)
o.save(raiz / 'assets/menu/nombre.webp', quality=92, method=6)
print(o.size)
