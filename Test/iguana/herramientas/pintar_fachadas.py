"""Pinta assets/rally/fachadas.webp: ocho frentes de casas a la francesa, de 4 m de ancho por 16 de alto, uno al lado del otro.
0-1: bulevar con tiendas; 2-3: bulevar con café; 4-5: barrio viejo, revoque crema y postigos azules; 6-7: piedra, y entramado de madera.
La transparencia dice de qué es: 255 pared, 90 vidrio, 20 vidrio con luz adentro. Uso: python herramientas/pintar_fachadas.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FUERA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'rally', 'fachadas.webp')
M = 128  # puntos por metro al pintar; se guarda a la mitad
W, H = 4 * M, 16 * M
rng = np.random.default_rng(11)


def ruido(paso, w=W, h=H):
    g = rng.random((h // paso + 3, w // paso + 1))
    g[:, -1] = g[:, 0]
    return np.asarray(Image.fromarray((g * 255).astype('uint8')).resize((w, h + 2 * paso), Image.BICUBIC), float)[paso:paso + h] / 255


def tono(c, f):
    return tuple(int(max(0, min(255, v * f))) for v in c)


class Frente:
    def __init__(s, base, piedra=True, hilada=.42):
        s.im = Image.new('RGB', (W, H), base)
        s.al = Image.new('L', (W, H), 255)
        s.d, s.a, s.base = ImageDraw.Draw(s.im), ImageDraw.Draw(s.al), base
        s.sombras = Image.new('L', (W, H), 0)
        s.o = ImageDraw.Draw(s.sombras)
        if piedra:
            s.sillares(0, 16, hilada)

    def r(s, x0, y0, x1, y1, c, d=None):
        if x1 - x0 < .012 or y1 - y0 < .004:
            return
        (d or s.d).rectangle([x0 * M, H - y1 * M, x1 * M - 1, H - y0 * M - 1], fill=c)

    def sombra(s, x0, y0, x1, y1, f):
        s.o.rectangle([x0 * M, H - y1 * M, x1 * M, H - y0 * M], fill=int(f * 255))

    def sillares(s, y0, y1, alto, ancho=1.0, honda=.80):
        k, y = 0, y0
        while y < y1 - .01:
            for q in range(-1, int(4 / ancho) + 1):
                x = q * ancho + (k % 2) * ancho / 2
                f = 1 + (rng.random() - .5) * .11
                for corre in (0, 4) if x < 0 else (0,):
                    s.r(x + corre, y, x + corre + ancho, y + alto, tono(s.base, f))
                    s.r(x + corre, y, x + corre + .014, y + alto, tono(s.base, honda))
            s.r(0, y, 4, y + .016, tono(s.base, honda))
            s.r(0, y + .016, 4, y + .030, tono(s.base, 1.10))
            y += alto
            k += 1

    def vidrio(s, x0, y0, x1, y1, luz=False, cortina=True):
        n = 24
        for q in range(n):
            f = q / n
            c = (226, 160, 88) if luz else (62 + 58 * f, 74 + 62 * f, 88 + 66 * f)
            k = (.42 + .58 * f) if luz else 1
            s.r(x0, y0 + (y1 - y0) * f, x1, y0 + (y1 - y0) * (f + 1 / n), tuple(int(v * k) for v in c))
        s.r(x0, y0, x1, y1, 20 if luz else 90, s.a)
        if cortina:
            w = (x1 - x0) * .27
            for a, b in ((x0, x0 + w), (x1 - w, x1)):
                for q in range(5):
                    c = (226, 214, 190) if luz else (150, 150, 146)
                    s.r(a + (b - a) * q / 5, y0, a + (b - a) * (q + 1) / 5, y1, tono(c, .84 + .16 * (q % 2)))
                s.r(a, y0, b, y1, 60 if luz else 170, s.a)

    def ventana(s, x, y, w, h, marco=(236, 230, 216), piedra=None, postigo=None, luz=False, arco=False, fronton=False):
        p = piedra or tono(s.base, 1.12)
        s.sombra(x - w / 2 - .20, y - .10, x + w / 2 + .24, y + h + .10, .20)
        s.r(x - w / 2 - .17, y - .06, x + w / 2 + .17, y + h + .17, p)
        s.r(x - w / 2 - .17, y + h + .15, x + w / 2 + .17, y + h + .17, tono(p, 1.1))
        if fronton:
            s.r(x - w / 2 - .30, y + h + .17, x + w / 2 + .30, y + h + .30, tono(p, 1.06))
            s.r(x - w / 2 - .30, y + h + .14, x + w / 2 + .30, y + h + .175, tono(p, .66))
            for l in (-1, 1):
                s.r(x + l * (w / 2 + .14) - .07, y + h - .25, x + l * (w / 2 + .14) + .07, y + h + .15, tono(p, .92))
        else:
            # La clave del dintel.
            s.d.polygon([((x - .09) * M, H - (y + h + .0) * M), ((x + .09) * M, H - (y + h + .0) * M), ((x + .13) * M, H - (y + h + .24) * M), ((x - .13) * M, H - (y + h + .24) * M)], fill=tono(p, 1.05), outline=tono(p, .74))
        s.r(x - w / 2, y, x + w / 2, y + h, tono(p, .42))
        e = .05
        s.r(x - w / 2 + e, y, x + w / 2 - e, y + h - .09, marco)
        for l in (-1, 1):
            a, b = (x - w / 2 + e + .055, x - .035) if l < 0 else (x + .035, x + w / 2 - e - .055)
            s.vidrio(a, y + .10, b, y + h - .15, luz)
            for q in (1, 2):
                yy = y + .10 + (h - .25) * q / 3
                s.r(a, yy - .018, b, yy + .018, marco)
                s.r(a, yy - .018, b, yy + .018, 255, s.a)
        s.r(x - w / 2 + e, y + h - .22, x + w / 2 - e, y + h - .09, tono(p, .35))
        s.r(x - w / 2 + e, y + h - .22, x + w / 2 - e, y + h - .09, 255, s.a)
        s.r(x - w / 2 - .22, y - .13, x + w / 2 + .22, y - .03, tono(p, 1.05))
        s.sombra(x - w / 2 - .20, y - .30, x + w / 2 + .24, y - .13, .30)
        if postigo:
            for l in (-1, 1):
                a = x + l * (w / 2 + .10) - (.46 if l < 0 else 0)
                s.sombra(a + .02, y - .05, a + .50, y + h, .34)
                s.r(a, y, a + .46, y + h, postigo)
                for q in range(int(h / .075) - 2):
                    s.r(a + .05, y + .09 + q * .075, a + .41, y + .115 + q * .075, tono(postigo, .66))
                    s.r(a + .05, y + .115 + q * .075, a + .41, y + .13 + q * .075, tono(postigo, 1.2))
                for yy in (y, y + h / 2 - .03, y + h - .07):
                    s.r(a, yy, a + .46, yy + .07, tono(postigo, 1.05))

    def reja(s, x0, x1, y):
        """El balcón de hierro, pintado: barrotes y roleos (la losa y el pasamanos van con bulto)."""
        x = x0 + .05
        while x < x1:
            s.r(x, y, x + .022, y + .92, (26, 27, 31))
            s.d.ellipse([(x - .015) * M, H - (y + .62) * M, (x + .085) * M, H - (y + .50) * M], outline=(26, 27, 31), width=3)
            s.r(x, y, x + .022, y + .92, 255, s.a)
            x += .115
        s.r(x0, y + .86, x1, y + .92, (22, 23, 27))
        s.r(x0, y + .06, x1, y + .10, (22, 23, 27))
        s.sombra(x0, y - .55, x1, y - .08, .42)

    def puerta(s, x, w, h, c, arco=True):
        p = tono(s.base, 1.10)
        s.sombra(x - w / 2 - .3, 0, x + w / 2 + .34, h + w / 2 + .3, .2)
        def forma(m, col, d=None, sin=False):
            d = d or s.d
            d.rectangle([(x - w / 2 - m) * M, H - h * M, (x + w / 2 + m) * M, H], fill=col)
            if arco:
                R = w / 2 + m
                d.pieslice([(x - R) * M, H - (h + R) * M, (x + R) * M, H - (h - R) * M], 180, 360, fill=col)
        forma(.26, p)
        forma(.20, tono(p, .80))
        forma(.17, p)
        forma(0, tono(c, .45))
        forma(-.06, c)
        if arco:
            R = w / 2 - .10
            s.d.pieslice([(x - R) * M, H - (h + R) * M, (x + R) * M, H - (h - R) * M], 180, 360, fill=(255, 210, 140))
            s.a.pieslice([(x - R) * M, H - (h + R) * M, (x + R) * M, H - (h - R) * M], 180, 360, fill=30)
            for q in range(1, 6):
                g = np.pi * q / 6
                s.d.line([x * M, H - h * M, (x + R * np.cos(g)) * M, H - (h + R * np.sin(g)) * M], fill=(20, 20, 22), width=4)
        s.r(x - w / 2 + .06, h - .10, x + w / 2 - .06, h + .02, tono(c, 1.2))
        s.r(x - .015, .08, x + .015, h - .1, tono(c, .4))
        for l in (-1, 1):
            a = x + (l * w / 4) - w / 4 + .13
            b = a + w / 2 - .26
            for y0, y1 in ((.22, .85), (1.02, h - .25)):
                s.r(a, y0, b, y1, tono(c, .66))
                s.r(a + .05, y0 + .05, b - .02, y1 - .02, tono(c, 1.13))
            s.d.ellipse([(x + l * .12 - .04) * M, H - 1.12 * M, (x + l * .12 + .04) * M, H - 1.02 * M], fill=(214, 176, 92))
        s.r(x - w / 2 - .30, 0, x + w / 2 + .30, .12, tono(p, .9))

    def tienda(s, c, letrero, tinta=(232, 206, 140), x0=.12, x1=3.88, puerta=True):
        s.sombra(x0 - .08, 0, x1 + .10, 3.40, .22)
        s.r(x0, 0, x1, 3.30, c)
        s.r(x0 - .06, 3.22, x1 + .06, 3.36, tono(c, 1.35))
        s.r(x0, 3.17, x1, 3.22, tono(c, .5))
        s.r(x0 + .08, 2.68, x1 - .08, 3.12, tono(c, .80))
        f = ImageFont.truetype('C:/Windows/Fonts/georgiab.ttf', int(.30 * M))
        w = s.d.textlength(letrero, font=f)
        s.d.text(((x0 + x1) / 2 * M - w / 2 + 3, H - 3.07 * M + 3), letrero, font=f, fill=tono(c, .4))
        s.d.text(((x0 + x1) / 2 * M - w / 2, H - 3.07 * M), letrero, font=f, fill=tinta)
        cortes = [x0 + .10, x0 + 1.42, x1 - 1.42, x1 - .10]
        for k in range(3):
            a, b = cortes[k] + .06, cortes[k + 1] - .06
            es = puerta and k == 1
            y0 = .10 if es else .62
            s.r(a - .04, y0 - .04, b + .04, 2.60, tono(c, .5))
            s.vidrio(a, y0 + (.62 if es else 0), b, 2.55, True, False)
            if es:
                s.r(a, y0, b, y0 + .60, tono(c, 1.15))
                s.r(a + .10, y0 + .10, b - .10, y0 + .50, tono(c, .75))
                s.r(b - .16, 1.0, b - .11, 1.45, (214, 176, 92))
            else:
                # Lo que se vende: bultos de colores apagados en la vitrina.
                for q in range(9):
                    w0 = (b - a) / 9
                    cc = [(150, 92, 58), (196, 150, 84), (110, 60, 50), (92, 104, 84), (214, 190, 150)][rng.integers(5)]
                    for yy in (.66, 1.22):
                        s.r(a + q * w0 + .015, yy, a + (q + 1) * w0 - .015, yy + .12 + rng.random() * .26, cc)
                s.r(a, 1.16, b, 1.20, tono(c, .6))
                s.r(a + .08, .14, b - .08, .50, tono(c, .72))
                s.r(a + .12, .18, b - .11, .47, tono(c, 1.12))
            s.r(a, 2.10, b, 2.15, tono(c, .9))
            s.r(a, 2.10, b, 2.15, 255, s.a)

    def faja(s, y, alto=.18, sale=1.12):
        s.r(0, y, 4, y + alto, tono(s.base, sale))
        s.r(0, y + alto - .03, 4, y + alto, tono(s.base, sale * 1.08))
        s.r(0, y, 4, y + .03, tono(s.base, .72))
        s.sombra(0, y - .20, 4, y, .30)

    def listo(s, mugre=1.0):
        a = np.asarray(s.im, float)
        o = np.asarray(s.sombras.filter(ImageFilter.GaussianBlur(5)), float) / 255
        al = np.asarray(s.al)
        a *= (1 - o * (al > 200))[..., None]
        y = np.linspace(16, 0, H)[:, None]
        g = ruido(64) * .5 + ruido(16) * .3 + ruido(4) * .2
        chorro = np.asarray(Image.fromarray((rng.random((9, W // 6)) * 255).astype('uint8')).resize((W, H), Image.BICUBIC), float) / 255
        f = 1 + (g - .5) * .20 * mugre - np.clip(chorro - .62, 0, 1) * .42 * mugre - .16 * mugre * np.clip(1 - y / 1.3, 0, 1)
        f = np.where(al > 200, f, 1 + (g - .5) * .05)
        a *= f[..., None]
        a[..., 2] *= np.where(al > 200, 1 - .05 * g, 1)
        grano = (rng.random((H, W)) - .5) * 9
        a += np.where(al > 200, grano, grano * .2)[..., None]
        # El color y la transparencia se achican por separado: juntos, los bordes de los vidrios con luz salían rojos.
        im = Image.fromarray(np.clip(a, 0, 255).astype('uint8')).resize((W // 2, H // 2), Image.BOX)
        im.putalpha(Image.fromarray(al.astype('uint8')).resize((W // 2, H // 2), Image.BOX))
        return im


HIERRO = 3.62


def bulevar(base, tienda, puerta, luces, corrido):
    s = Frente(base, hilada=.40)
    s.sillares(0, 3.4, .56, 1.33, .62)
    if tienda:
        s.tienda(*tienda)
    else:
        s.puerta(2.0, 1.75, 2.35, puerta)
        for x in (.52, 3.48):
            s.ventana(x, 1.2, .52, 1.5)
    s.faja(3.40, .16)
    for p in range(4):
        y = 3.62 + p * 3.0
        for k, x in enumerate((1.0, 3.0)):
            s.ventana(x, y + (.04 if p in ((0, 2) if corrido else (1, 2)) else .55), 1.02, (2.22, 2.10, 2.05, 1.62)[p] - (0 if p in ((0, 2) if corrido else (1, 2)) else .30), luz=(p * 2 + k) in luces, fronton=p == 0)
        if p in ((0,) if corrido else ()):
            s.reja(0, 4, y)
        elif p in ((2,) if corrido else (1, 2)):
            s.reja(.35, 1.65, y)
            s.reja(2.35, 3.65, y)
        if p:
            s.faja(y - .16, .10, 1.07)
    s.r(0, 15.1, 4, 15.6, tono(base, .92))
    for q in range(20):
        s.r(q * .2 + .04, 15.18, q * .2 + .15, 15.40, tono(base, 1.15))
        s.r(q * .2 + .15, 15.18, q * .2 + .17, 15.40, tono(base, .6))
    return s.listo()


def viejo(base, postigo, tienda, puerta, luces, piedra=False, madera=False):
    s = Frente(base, piedra, .34)
    if piedra:
        for _ in range(520):
            x, y, w, h = rng.random() * 4, rng.random() * 10, .22 + rng.random() * .38, .13 + rng.random() * .13
            f = .82 + rng.random() * .34
            s.d.rounded_rectangle([x * M, H - (y + h) * M, (x + w) * M, H - y * M], 9, fill=tono(base, f), outline=tono(base, .66), width=2)
    if madera:
        # Entramado: postes, soleras y tornapuntas de roble sobre revoque claro.
        palo = (92, 66, 46)
        def viga(x0, y0, x1, y1, g=.17):
            dx, dy = x1 - x0, y1 - y0
            l = (dx * dx + dy * dy) ** .5
            ox, oy = -dy / l * g / 2, dx / l * g / 2
            p = [(x0 + ox, y0 + oy), (x1 + ox, y1 + oy), (x1 - ox, y1 - oy), (x0 - ox, y0 - oy)]
            s.d.polygon([(a * M, H - b * M) for a, b in p], fill=tono(palo, .86 + rng.random() * .28), outline=tono(palo, .55))
        for y0 in (3.55, 6.6):
            for x in (.08, 1.25, 2.0, 2.75, 3.92):
                viga(x, y0, x, y0 + 3.0)
            viga(.1, y0 + .1, 1.2, y0 + .95)
            viga(3.9, y0 + .1, 2.8, y0 + .95)
            viga(1.3, y0 + .95, 1.95, y0 + .1)
            viga(2.7, y0 + .95, 2.05, y0 + .1)
            for y in (y0 + .02, y0 + 1.0, y0 + 2.9):
                viga(-.1, y, 4.1, y, .20)
    if tienda:
        s.tienda(*tienda)
    else:
        s.puerta(1.05, 1.10, 2.10, puerta)
        s.ventana(2.95, 1.0, .92, 1.35, postigo=postigo, luz=True)
    if not madera:
        s.faja(3.42, .13, 1.08)
    for p, y in enumerate((4.35, 7.35)):
        for k, x in enumerate((1.02, 2.98)):
            s.ventana(x, y, .84 if not madera else .60, 1.55, piedra=tono(palo, 1.0) if madera else (222, 212, 194), postigo=None if madera else postigo, luz=(p * 2 + k) in luces)
            if k == p:
                # La jardinera de la ventana.
                s.r(x - .50, y - .30, x + .50, y - .08, (120, 74, 52))
                for _ in range(70):
                    a, b = x - .52 + rng.random() * 1.04, y - .16 + rng.random() * .26
                    c = [(74, 104, 52), (92, 122, 62), (176, 58, 66), (206, 92, 96)][rng.integers(4)]
                    s.d.ellipse([a * M - 6, H - b * M - 6, a * M + 7, H - b * M + 7], fill=c)
                s.r(x - .54, y - .30, x + .54, y + .12, 255, s.a)
    s.r(0, 9.35, 4, 9.7, tono(base, .74))
    for q in range(8):
        s.r(q * .5 + .10, 9.38, q * .5 + .28, 9.66, (96, 70, 50))
    return s.listo(1.25)


hojas = [
    bulevar((214, 201, 176), ((38, 66, 56), 'BOULANGERIE'), None, {1, 4}, True),
    bulevar((214, 201, 176), None, (44, 70, 84), {2, 7}, True),
    bulevar((203, 193, 175), ((94, 32, 38), 'CAFÉ DE LA PAIX'), None, {0, 5}, False),
    bulevar((203, 193, 175), ((36, 44, 62), 'LIBRAIRIE'), None, {3}, False),
    viejo((212, 194, 158), (112, 136, 150), None, (86, 60, 42), {1}),
    viejo((212, 194, 158), (112, 136, 150), ((66, 78, 66), 'FLEURS'), None, {2}),
    viejo((184, 170, 148), (226, 222, 210), ((52, 62, 80), 'ANTIQUITÉS'), None, {0}, piedra=True),
    viejo((218, 206, 180), None, None, (70, 82, 66), {1, 2}, madera=True),
]
o = Image.new('RGBA', (2048, 1024))
for k, q in enumerate(hojas):
    o.paste(q, (k * 256, 0))
o.save(FUERA, quality=88, method=6, exact=True)
print(os.path.getsize(FUERA))
