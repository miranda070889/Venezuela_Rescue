"""Pinta los fondos de las pantallas de inicio y de escoger: assets/boxeo/fondo_boxeo.webp (un ring) y
fondo_calle.webp (un octágono), con las gradas llenas y las luces encendidas. El dibujo es propio.

    python herramientas/pintar_fondos.py [boxeo|calle]
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

W, H, K = 1600, 720, 2  # Se pinta al doble y se reduce: bordes suaves.
SALE = Path(__file__).resolve().parent.parent / 'assets' / 'boxeo'


def mezcla(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def degradado(colores):
    im = Image.new('RGB', (1, H))
    n = len(colores) - 1
    for y in range(H):
        t = y / (H - 1) * n
        i = min(int(t), n - 1)
        im.putpixel((0, y), mezcla(colores[i], colores[i + 1], t - i))
    return im.resize((W * K, H * K))


def suma(base, dibuja, borra=0):
    """Luz: lo que pinta [dibuja] sobre negro se suma a la imagen."""
    chica = Image.new('RGB', (W // 2, H // 2))
    dibuja(ImageDraw.Draw(chica), .5)
    if borra:
        chica = chica.filter(ImageFilter.GaussianBlur(borra / 2))
    return ImageChops.screen(base, chica.resize(base.size, Image.BICUBIC))



PIELES = [(214, 168, 134), (196, 146, 108), (168, 116, 82), (128, 84, 58), (92, 60, 44), (224, 182, 152)]
PELOS = [(24, 20, 20), (34, 26, 22), (52, 36, 26), (78, 54, 36), (112, 108, 104), (20, 18, 24)]
ROPA = [(34, 38, 48), (52, 56, 66), (112, 30, 34), (30, 56, 98), (150, 150, 154), (70, 76, 62), (24, 26, 32), (92, 66, 44), (46, 82, 92)]
GESTOS = ['grita', 'grita', 'ruge', 'ruge', 'tenso', 'tenso', 'asombro', 'serio', 'sonrie']


def sombra(im, mascara, dibuja, color, borra):
    """Una sombra (o una luz) difuminada que no se sale de [mascara]."""
    s = Image.new('L', im.size)
    dibuja(ImageDraw.Draw(s))
    # Se difumina a la mitad del tamaño: igual de suave y mucho más rápido.
    s = s.reduce(2).filter(ImageFilter.GaussianBlur(borra / 2)).resize(im.size, Image.BILINEAR)
    s = ImageChops.multiply(s, mascara)
    im.paste(color, (0, 0), s)


def persona(azar, luz):
    """Alguien del público, de la cabeza a la cintura. [luz]: el color que le pega de lado."""
    im = Image.new('RGB', (480, 640))
    alfa = Image.new('L', im.size)
    d, da = ImageDraw.Draw(im), ImageDraw.Draw(alfa)
    piel, pelo, ropa, gesto = (azar.choice(q) for q in (PIELES, PELOS, ROPA, GESTOS))
    mujer = azar.random() < .38
    cx, cy, an, al = 240, 250, 62 if mujer else 68, 84 if mujer else 88
    osc = lambda c, k: tuple(round(v * k) for v in c)

    def pinta(forma, *a, fill, **k):
        getattr(d, forma)(*a, fill=fill, **k)
        getattr(da, forma)(*a, fill=255, **k)

    def brazo(l, codo, mano, tapa=True):
        hombro = (cx + l * 104, 420)
        manga = tuple((h + c) / 2 for h, c in zip(hombro, codo))
        for p, q, g0, g1 in ((hombro, codo, 27, 22), (codo, mano, 22, 16)):
            for i in range(25):
                t = i / 24
                x, y, g = p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t, g0 + (g1 - g0) * t
                pinta('ellipse', [x - g, y - g, x + g, y + g], fill=osc(piel, .80))
        for i in range(25):
            t = i / 24
            x, y = hombro[0] + (manga[0] - hombro[0]) * t, hombro[1] + (manga[1] - hombro[1]) * t
            pinta('ellipse', [x - 33, y - 33, x + 33, y + 33], fill=osc(ropa, .9))
        # El puño, con los dedos marcados.
        x, y = mano
        pinta('rounded_rectangle', [x - 25, y - 28, x + 25, y + 24], radius=13, fill=osc(piel, .95))
        for i in (-1, 0, 1):
            d.line([x + i * 12, y - 24, x + i * 12, y - 2], fill=osc(piel, .55), width=3)
        d.line([x - 20, y + 1, x + 20, y + 1], fill=osc(piel, .55), width=3)

    # Melena por detrás.
    melena = mujer and azar.random() < .75
    if melena:
        pinta('rounded_rectangle', [cx - an - 20, cy - 80, cx + an + 20, cy + 165], radius=62, fill=osc(pelo, .8))
    # Hombros y cuello.
    pinta('polygon', [(cx - 40, 372), (cx + 40, 372), (cx + 122, 408), (cx + 138, 470), (cx + 130, 640), (cx - 130, 640), (cx - 138, 470), (cx - 122, 408)], fill=ropa)
    pinta('rectangle', [cx - 32, cy + 50, cx + 32, 384], fill=osc(piel, .62))
    pinta('ellipse', [cx - 36, 362, cx + 36, 402], fill=osc(piel, .66))
    cuerpo = alfa.copy()
    sombra(im, cuerpo, lambda s: s.polygon([(cx + 20, 380), (cx + 150, 400), (cx + 150, 640), (cx + 50, 640)], fill=150), osc(ropa, .35), 24)
    if azar.random() < .4:
        # Chaqueta abierta.
        for l in (-1, 1):
            d.line([cx + l * 40, 376, cx + l * 16, 640], fill=osc(ropa, .4), width=7)

    # La cabeza: cráneo, pómulos y quijada.
    cara = Image.new('L', im.size)
    dc = ImageDraw.Draw(cara)
    q = .60 if mujer else .74
    dc.ellipse([cx - an, cy - al, cx + an, cy + al * .55], fill=255)
    dc.polygon([(cx - an, cy - 14), (cx + an, cy - 14), (cx + an * .95, cy + 28), (cx + an * q, cy + 66), (cx + an * .34, cy + al + 2), (cx - an * .34, cy + al + 2), (cx - an * q, cy + 66), (cx - an * .95, cy + 28)], fill=255)
    cara = cara.filter(ImageFilter.GaussianBlur(5)).point(lambda v: 255 if v > 128 else 0)
    if not melena:
        for l in (-1, 1):
            pinta('ellipse', [cx + l * an - 12, cy - 16, cx + l * an + 12, cy + 26], fill=osc(piel, .70))
    im.paste(piel, (0, 0), cara)
    alfa.paste(255, (0, 0), cara)
    d, da = ImageDraw.Draw(im), ImageDraw.Draw(alfa)
    noche = osc(piel, .30)
    abre = {'grita': 1, 'ruge': .75, 'asombro': .6}.get(gesto, 0)
    # La luz viene de arriba: un lado de la cara, las cuencas, bajo la nariz y la quijada quedan oscuros.
    sombra(im, cara, lambda s: s.polygon([(cx + 26, cy - 90), (cx + 90, cy - 90), (cx + 90, cy + 100), (cx + 10, cy + 100), (cx + 36, cy + 20)], fill=190), noche, 15)
    sombra(im, cara, lambda s: s.rectangle([0, cy + 74, 480, cy + 120], fill=170), noche, 9)
    sombra(im, cara, lambda s: [s.ellipse([cx + l * 29 - 23, cy - 24, cx + l * 29 + 23, cy + 12], fill=215) for l in (-1, 1)], noche, 6)
    sombra(im, cara, lambda s: [s.polygon([(cx + l * 60, cy + 14), (cx + l * 34, cy + 36), (cx + l * 40, cy + 66)], fill=130) for l in (-1, 1)], noche, 8)
    sombra(im, cara, lambda s: s.ellipse([cx - 17, cy + 22, cx + 19, cy + 40], fill=210), noche, 4)
    sombra(im, cara, lambda s: s.line([cx + 9, cy - 10, cx + 13, cy + 26], fill=170, width=8), noche, 4)
    clara = mezcla(piel, (255, 240, 220), .45)
    sombra(im, cara, lambda s: (s.ellipse([cx - 40, cy - 72, cx + 20, cy - 34], fill=130), s.line([cx - 2, cy - 14, cx - 1, cy + 22], fill=190, width=8), s.ellipse([cx - 52, cy + 14, cx - 26, cy + 34], fill=140)), clara, 7)

    # Ojos entrecerrados o abiertos según el gesto, con el párpado y la ceja pesados.
    alto = {'asombro': 6, 'grita': 3.5, 'ruge': 3}.get(gesto, 4)
    ceja = {'asombro': (-34, -36), 'serio': (-22, -26), 'sonrie': (-25, -28)}.get(gesto, (-19, -28))
    for l in (-1, 1):
        ex, ey = cx + l * 28, cy - 5
        d.polygon([(ex - 13, ey + 1), (ex - 5, ey - alto), (ex + 5, ey - alto), (ex + 13, ey + 1), (ex + 5, ey + alto * .7), (ex - 5, ey + alto * .7)], fill=mezcla((190, 180, 172), noche, .42))
        d.ellipse([ex - 5.5, ey - 5, ex + 5.5, ey + 5], fill=(24, 16, 14))
        d.line([(ex - 15, ey + 1), (ex - 5, ey - alto - 1), (ex + 5, ey - alto - 1), (ex + 15, ey + 1)], fill=osc(piel, .18), width=5, joint='curve')
        d.line([(cx + l * 11, cy + ceja[0]), (cx + l * 30, cy + ceja[1]), (cx + l * 48, cy + ceja[1] + 7)], fill=mezcla(pelo, piel, .22), width=6 if mujer else 9, joint='curve')
    if ceja[0] > -20:
        for l in (-1, 1):
            d.line([(cx + l * 5, cy - 27), (cx + l * 4, cy - 17)], fill=osc(piel, .56), width=3)

    # Barba, antes que la boca.
    if not mujer and azar.random() < .5:
        cierra = azar.randint(120, 235)
        sombra(im, cara, lambda s: (s.polygon([(cx - 70, cy + 18), (cx - 48, cy + 40), (cx - 30, cy + 38), (cx, cy + 32), (cx + 30, cy + 38), (cx + 48, cy + 40), (cx + 70, cy + 18), (cx + 60, cy + 100), (cx - 60, cy + 100)], fill=cierra)), pelo, 5)
    d = ImageDraw.Draw(im)
    labio, dientes = mezcla(osc(piel, .55), (120, 40, 40), .35), (168, 156, 146)
    my = cy + 50
    if abre:
        w, h = {'grita': (25, 25), 'ruge': (31, 15), 'asombro': (15, 17)}[gesto]
        d.ellipse([cx - w - 4, my - h * .7 - 4, cx + w + 4, my + h + 4], fill=labio)
        d.ellipse([cx - w, my - h * .7, cx + w, my + h], fill=(38, 12, 14))
        if gesto != 'asombro':
            d.rounded_rectangle([cx - w * .72, my - h * .62, cx + w * .72, my - h * .62 + 9], 3, fill=dientes)
        if gesto == 'ruge':
            d.rounded_rectangle([cx - w * .62, my + h * .35, cx + w * .62, my + h * .35 + 7], 3, fill=osc(dientes, .82))
        else:
            d.ellipse([cx - w * .5, my + h * .35, cx + w * .5, my + h * .95], fill=(110, 40, 44))
        for l in (-1, 1):
            d.line([(cx + l * 20, cy + 24), (cx + l * 37, cy + 44), (cx + l * 38, cy + 60)], fill=osc(piel, .56), width=3, joint='curve')
    else:
        b = {'tenso': 3, 'serio': 3, 'sonrie': -8}[gesto]
        d.line([(cx - 25, my + b), (cx - 10, my), (cx + 10, my), (cx + 25, my + b)], fill=osc(piel, .28), width=6, joint='curve')
        sombra(im, cara, lambda s: s.ellipse([cx - 16, my + 7, cx + 16, my + 16], fill=140), noche, 4)
        d = ImageDraw.Draw(im)

    # Pelo o gorra.
    corte = azar.random()
    casco = Image.new('L', im.size)
    dk = ImageDraw.Draw(casco)
    alza = azar.uniform(6, 22)
    dk.ellipse([cx - an - 5, cy - al - alza, cx + an + 5, cy + 60], fill=255)
    linea = azar.uniform(-66, -56)
    if not melena and corte < .20:
        tela = azar.choice(ROPA)
        dk.rectangle([0, cy - 38, 480, 640], fill=0)
        im.paste(osc(tela, .9), (0, 0), casco)
        d.ellipse([cx - an - 10, cy - 52, cx + an + 10, cy - 24], fill=osc(tela, .5))
        alfa.paste(255, (0, 0), casco)
        ImageDraw.Draw(alfa).ellipse([cx - an - 10, cy - 52, cx + an + 10, cy - 24], fill=255)
        sombra(im, cara, lambda s: s.rectangle([0, cy - 30, 480, cy - 4], fill=170), noche, 6)
    elif melena or corte < .90:
        baja = 46 if melena else 0
        # La línea del pelo, con sus entradas y mechones disparejos.
        raya, borde = azar.uniform(-30, 30), [(cx - an + 7, cy + 70), (cx - an + 7 + baja * .2, cy - 22), (cx - an + 15, cy - 34)]
        for i in range(13):
            u = i / 12
            x = cx - an + 20 + u * (2 * an - 40)
            borde.append((x, cy + linea + 14 * abs(u - .5) * 2 - (7 if abs(x - cx - raya) < 12 else 0) + azar.uniform(-4, 4)))
        dk.polygon(borde + [(cx + an - 15, cy - 34), (cx + an - 7, cy - 22), (cx + an - 7, cy + 70)], fill=0)
        if not melena:
            dk.rectangle([0, cy + 8, 480, 640], fill=0)
            for _ in range(16):
                x = azar.uniform(-1, 1)
                y = cy - al * math.sqrt(1 - x * x * .8) - alza * .7
                g = azar.uniform(8, 15)
                dk.ellipse([cx + x * an * .85 - g, y + 4 - g * .6, cx + x * an * .85 + g, y + 4 + g], fill=255)
        casco = casco.filter(ImageFilter.GaussianBlur(1.6))
        im.paste(pelo, (0, 0), casco)
        alfa.paste(255, (0, 0), casco)
        brillos = [(azar.uniform(-52, 30), azar.uniform(8, 20)) for _ in range(9)]
        sombra(im, casco, lambda s: [s.line([cx + x, cy - al - 4, cx + x * 1.25, cy - al + 14 + l], fill=130, width=4) for x, l in brillos], mezcla(pelo, (190, 180, 175), .5), 3)
        # El pelo le hace sombra a la frente.
        sombra(im, ImageChops.subtract(cara, casco), lambda s: s.rectangle([0, cy + linea - 10, 480, cy + linea + 14], fill=130), noche, 6)

    # Los brazos: puños en alto, uno solo, manos en la cabeza, o quieto.
    d, da = ImageDraw.Draw(im), ImageDraw.Draw(alfa)
    pose = azar.random()
    if gesto in ('grita', 'ruge') and pose < .75:
        for l in (-1, 1) if pose < .35 else (azar.choice((-1, 1)),):
            brazo(l, (cx + l * azar.uniform(150, 176), azar.uniform(290, 340)), (cx + l * azar.uniform(112, 160), azar.uniform(110, 190)))
    elif gesto == 'tenso' and pose < .5:
        for l in (-1, 1):
            brazo(l, (cx + l * 132, 520), (cx + l * 40, 418))

    # El filo de luz de color por un lado.
    corrida = ImageChops.offset(alfa, 9 * (-1 if luz[2] > luz[0] else 1), 5)
    filo = ImageChops.subtract(alfa, corrida).filter(ImageFilter.GaussianBlur(3))
    im.paste(luz, (0, 0), ImageChops.multiply(filo, alfa).point(lambda v: round(v * .8)))
    im.putalpha(alfa)
    return im


def publico(base, azar, noche, luces):
    """Las gradas: de lejos solo siluetas en la penumbra; adelante, gente con cara."""
    gente = [[persona(azar, c) for _ in range(34)] for c in luces]
    filas = 9
    for f in range(filas):
        t = f / (filas - 1)
        y, r = 128 + 322 * t ** 1.12, 11 + 15 * t
        d = ImageDraw.Draw(base)
        d.rectangle([0, (y + r * 1.2) * K, W * K, (y + r * 5) * K], fill=mezcla(noche, (4, 6, 12), .5 + .2 * (f % 2)))
        lejos, x = .16 + .56 * (1 - t), -r + (f % 2) * r * 1.4
        e = r * K / 72
        while x < W + r:
            p = azar.choice(gente[0 if x + azar.uniform(-260, 260) < W / 2 else 1])
            q = e * azar.uniform(.94, 1.06)
            p = p.resize((round(480 * q), round(640 * q)), Image.LANCZOS).rotate(azar.uniform(-6, 6), Image.BICUBIC, center=(240 * q, 520 * q))
            tinte = Image.blend(p.convert('RGB'), Image.new('RGB', p.size, noche), lejos)
            base.paste(tinte, (round(x * K - 240 * q), round((y + azar.uniform(-5, 4)) * K - 250 * q)), p.getchannel('A'))
            x += r * azar.uniform(2.7, 3.3)
    # Los teléfonos que graban, a lo lejos.
    # Un poco fuera de foco, como en la televisión: lo nítido es el ring.
    base = base.filter(ImageFilter.GaussianBlur(1.5)).point(lambda v: round(v * .84))
    puntos = [(azar.uniform(0, W), azar.uniform(120, 330)) for _ in range(46)]
    return suma(base, lambda q, e: [q.ellipse([(x - 3.4) * e, (y - 3.4) * e, (x + 3.4) * e, (y + 3.4) * e], fill=(190, 206, 230)) for x, y in puntos], 3)


def focos(base, colores):
    # La torre de luces, de lado a lado.
    d = ImageDraw.Draw(base)
    metal = (44, 48, 60)
    for y in (16, 50):
        d.line([0, y * K, W * K, y * K], fill=metal, width=6 * K)
    for i in range(0, W, 40):
        d.line([i * K, 16 * K, (i + 20) * K, 50 * K, (i + 40) * K, 16 * K], fill=metal, width=3 * K)
    puntos = [(110 + i * 230, colores[i]) for i in range(7)]

    def haces(q, e):
        for i, (x, c) in enumerate(puntos):
            hacia = x + (800 - x) * .55 + (90 if i % 2 else -90)
            q.polygon([((x - 12) * e, 62 * e), ((x + 12) * e, 62 * e), ((hacia + 135) * e, 690 * e), ((hacia - 135) * e, 690 * e)], fill=mezcla((0, 0, 0), c, .20))

    def brillo(q, e):
        for x, c in puntos:
            q.ellipse([(x - 40) * e, 24 * e, (x + 40) * e, 104 * e], fill=mezcla(c, (255, 255, 255), .3))

    base = suma(base, haces, 22)
    base = suma(base, brillo, 26)
    d = ImageDraw.Draw(base)
    for x, c in puntos:
        d.rounded_rectangle([(x - 24) * K, 40 * K, (x + 24) * K, 68 * K], 5 * K, fill=(20, 22, 30))
        d.ellipse([(x - 18) * K, 52 * K, (x + 18) * K, 80 * K], fill=mezcla(c, (255, 255, 255), .8))
    return base


def lona(base, azar, piso, cuadro, color, sello, letra):
    """La lona vista en perspectiva: [cuadro] son sus esquinas (atrás izq., atrás der., adelante der.,
    adelante izq.) y [piso] el pedazo que se ve. Trae el sello del centro, manchas de uso y sombra."""
    n = 1400
    t = Image.new('RGB', (n, n), color)
    grano = Image.effect_noise((n, n), 26).convert('L')
    t = Image.blend(t, ImageChops.multiply(t, Image.merge('RGB', [grano.point(lambda v: min(255, v + 118))] * 3)), .8)
    d = ImageDraw.Draw(t)
    c, m = n // 2, n / 1400
    d.ellipse([c - 330 * m, c - 330 * m, c + 330 * m, c + 330 * m], outline=sello, width=26)
    d.ellipse([c - 288 * m, c - 288 * m, c + 288 * m, c + 288 * m], outline=letra, width=8)
    for txt, y, tam in (('TOTAL', -92, 190), ('BOXING', 92, 176)):
        d.text((c, c + y), txt, font=ImageFont.truetype('C:/Windows/Fonts/impact.ttf', tam), fill=letra if y < 0 else sello, anchor='mm')
    # Rozones y manchas de haber peleado encima.
    uso = Image.new('L', (n, n))
    u = ImageDraw.Draw(uso)
    for _ in range(150):
        x, y, a, l = azar.gauss(c, 300), azar.gauss(c, 300), azar.uniform(0, 6.3), azar.uniform(14, 80)
        u.line([x, y, x + math.cos(a) * l, y + math.sin(a) * l], fill=azar.randint(30, 95), width=azar.randint(3, 10))
    t.paste(mezcla(color, (40, 36, 40), .7), (0, 0), uso.filter(ImageFilter.GaussianBlur(3)))
    # La luz cae en el centro.
    luz = Image.new('L', (n, n), 0)
    ImageDraw.Draw(luz).ellipse([80, 80, n - 80, n - 80], fill=255)
    t = Image.composite(t, ImageChops.multiply(t, Image.new('RGB', (n, n), (96, 104, 130))), luz.filter(ImageFilter.GaussianBlur(170)))
    # De la pantalla a la lona.
    ec, de = [], []
    for (x, y), (p, q) in zip(cuadro, ((0, 0), (n, 0), (n, n), (0, n))):
        x, y = x * K, y * K
        ec += [[x, y, 1, 0, 0, 0, -p * x, -p * y], [0, 0, 0, x, y, 1, -q * x, -q * y]]
        de += [p, q]
    plano = t.transform(base.size, Image.PERSPECTIVE, np.linalg.solve(np.array(ec, float), np.array(de, float)).tolist(), Image.BICUBIC)
    mascara = Image.new('L', base.size)
    ImageDraw.Draw(mascara).polygon([(x * K, y * K) for x, y in piso], fill=255)
    base.paste(plano, (0, 0), mascara)


def poste(d, x, y0, y1, g, k):
    """Un poste acolchado, con su volumen."""
    for i in range(g * 2 * K):
        v = i / (g * 2 * K - 1)
        d.line([(x - g) * K + i, y0 * K, (x - g) * K + i, y1 * K], fill=mezcla(mezcla(k, (255, 255, 255), .28), mezcla(k, (0, 0, 0), .65), abs(v - .3) / .7))


def ring(base, azar):
    d = ImageDraw.Draw(base)
    a, b, c, e = (330, 470), (1270, 470), (1560, 676), (40, 676)
    d.polygon([(x * K, y * K) for x, y in (e, c, (1560, 760), (40, 760))], fill=(22, 26, 38))
    lona(base, azar, [a, b, c, e], [a, b, c, e], (176, 186, 200), (150, 26, 32), (26, 36, 62))
    d = ImageDraw.Draw(base)
    d.line([e[0] * K, 679 * K, c[0] * K, 679 * K], fill=(150, 26, 32), width=7 * K)
    for i, k in enumerate(((168, 30, 36), (214, 216, 222), (34, 74, 156))):
        # Cuerdas del fondo y de los lados, con su sombra por debajo.
        y = 336 + i * 42
        for baja, col, g in ((2.5, mezcla(k, (0, 0, 0), .6), 8), (0, k, 6), (-1.5, mezcla(k, (255, 255, 255), .35), 2)):
            d.line([330 * K, (y + baja) * K, 800 * K, (y + 6 + baja) * K, 1270 * K, (y + baja) * K], fill=col, width=round(g * K), joint='curve')
            for x0, x1 in ((330, -60), (1270, 1660)):
                d.line([x0 * K, (y + baja) * K, x1 * K, ((y - 336) * 1.5 + 384 + baja) * K], fill=col, width=round(g * 1.3 * K))
    for x, k in ((330, (150, 26, 32)), (1270, (30, 66, 146))):
        poste(d, x, 300, 474, 19, k)
        d.rectangle([(x - 19) * K, 300 * K, (x + 19) * K, 306 * K], fill=(16, 18, 26))
    return base


def octagono(base, azar):
    piso = [(560, 462), (1040, 462), (1380, 516), (1620, 620), (1620, 760), (-20, 760), (-20, 620), (220, 516)]
    lona(base, azar, piso, [(300, 462), (1300, 462), (1960, 760), (-360, 760)], (184, 188, 194), (158, 24, 30), (24, 26, 32))
    # La malla de atrás: negra y fina.
    malla = Image.new('RGBA', base.size)
    m = ImageDraw.Draw(malla)
    caras = [((-20, 620), (220, 516)), ((220, 516), (560, 462)), ((560, 462), (1040, 462)), ((1040, 462), (1380, 516)), ((1380, 516), (1620, 620))]
    alto = lambda y: 150 + (y - 462) * .75
    for (x0, y0), (x1, y1) in caras:
        m.polygon([(x0 * K, y0 * K), (x1 * K, y1 * K), (x1 * K, (y1 - alto(y1)) * K), (x0 * K, (y0 - alto(y0)) * K)], fill=(6, 8, 14, 70))
        n = max(8, round(abs(x1 - x0) / 17))
        for i in range(-9, n + 10):
            for s in (-9, 9):
                p = []
                for q in range(2):
                    t = (i + s * q) / n
                    u = min(1, max(0, t))
                    v = q if u == t else (u * n - i) / s
                    p += [(x0 + (x1 - x0) * u) * K, (y0 + (y1 - y0) * u - alto(y0 + (y1 - y0) * u) * v) * K]
                m.line(p, fill=(8, 10, 16, 190), width=2 * K)
    base.paste(malla, (0, 0), malla)
    d = ImageDraw.Draw(base)
    for (x0, y0), (x1, y1) in caras:
        # La baranda acolchada, negra con el filo de luz, y el zócalo.
        for baja, col, g in ((0, (20, 22, 28), 17), (-5, (92, 98, 112), 2)):
            d.line([x0 * K, (y0 - alto(y0) + baja) * K, x1 * K, (y1 - alto(y1) + baja) * K], fill=col, width=g * K)
        d.line([x0 * K, (y0 - 5) * K, x1 * K, (y1 - 5) * K], fill=(18, 20, 26), width=13 * K)
        d.line([x0 * K, (y0 - 12) * K, x1 * K, (y1 - 12) * K], fill=(158, 24, 30), width=2 * K)
    for x, y, k in ((220, 516, (150, 24, 30)), (560, 462, (30, 32, 40)), (1040, 462, (30, 32, 40)), (1380, 516, (28, 62, 140))):
        poste(d, x, round(y - alto(y) - 12), y + 4, 12, k)
    return base


def fondo(nombre, cielo, luces, lados, piso, semilla):
    if sys.argv[1:] and nombre not in sys.argv[1:]:
        return
    azar = random.Random(semilla)
    base = publico(degradado(cielo), azar, cielo[1], lados)
    base = focos(piso(base, azar), luces)
    base.resize((W, H), Image.LANCZOS).save(SALE / f'fondo_{nombre}.webp', quality=84, method=6)


ROJO, AZUL, BLANCO, AMBAR = (235, 60, 50), (60, 120, 255), (236, 240, 255), (255, 186, 96)
fondo('boxeo', [(10, 14, 30), (22, 32, 62), (30, 40, 70)], [ROJO, BLANCO, AMBAR, BLANCO, AMBAR, BLANCO, AZUL], [(255, 170, 110), (110, 160, 255)], ring, 4)
fondo('calle', [(12, 12, 18), (34, 28, 40), (44, 34, 44)], [ROJO, ROJO, BLANCO, BLANCO, BLANCO, AZUL, AZUL], [(255, 96, 80), (90, 150, 255)], octagono, 9)
