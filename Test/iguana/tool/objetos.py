"""Modela en 3D lo que el héroe lleva en el cuerpo (zapatos, guantes, bolsos, alas, espadas,
el pergamino y el guantelete) y lo guarda en assets/objetos.

Uso:  python tool/objetos.py              (todos, calidad final)
      python tool/objetos.py bota tenis   (solo los de esos tipos)
      python tool/objetos.py -b bota      (borrador, en build/objetos)

Qué imágenes hacen falta sale de build/objetos/lista.txt, que escribe test/objetos_test.dart
recorriendo el catálogo (como con los cascos). Escribe también lib/objetos_datos.dart.

Espacio de cada objeto: x hacia adelante (hacia donde camina el héroe), y arriba, z hacia la
cámara (el lado del cuerpo que se ve). El cuerpo del héroe va de perfil, un poco girado hacia
la cámara: los objetos se miran con ese mismo giro (VISTA) y un poco desde arriba, así lo que
queda del otro lado del cuerpo no se ve.
"""
import os
import re
import sys
import time
from multiprocessing import Pool

import numpy as np
from PIL import Image

from render3d import *
from render3d import _bezier  # noqa: F401

# Giro hacia la cámara y altura de la vista, en grados.
VISTA = dict(giro=-22, alto=10)


def surco(x, g):
    return np.exp(-(x / g) ** 2)


def pinta(p, h):
    return np.repeat(col(h)[None], len(p), 0)


def poner(c, m, h):
    k = col(h) if np.isscalar(h) else h
    return c * (1 - m[:, None]) + k * m[:, None]


def oscuro(h, f):
    return ((int((h >> 16 & 255) * f) << 16) | (int((h >> 8 & 255) * f) << 8) | int((h & 255) * f))


def claro(h, f):
    m = lambda v: int(v + (255 - v) * f)
    return (m(h >> 16 & 255) << 16) | (m(h >> 8 & 255) << 8) | m(h & 255)


def cuero(p):
    return nubes(p, 1.4) * .10 + nubes(p, 4.2) * .035


def tela(e=3.2, f=.025):
    return lambda p: f * (np.sin(p[:, 0] * e * 2) * np.sin(p[:, 1] * e * 2 + p[:, 2] * e * 2))


def acotado(f, c, r):
    """Solo calcula f cerca de su esfera: lejos basta con la distancia a la esfera."""
    c = np.array(c, F)

    def g(p):
        d = np.linalg.norm(p - c, axis=1) - r
        cerca = d < 1.5
        if cerca.any():
            d[cerca] = f(p[cerca])
        return d
    return g


def union(*fs, k=None):
    def g(p):
        d = fs[0](p)
        for f in fs[1:]:
            d = mezcla(d, f(p), k) if k else np.minimum(d, f(p))
        return d
    return g


def tubo(pts, rs):
    """Cadena de cápsulas por los puntos pts con radios rs."""
    pts = [np.array(v, F) for v in pts]

    def g(p):
        d = None
        for i in range(len(pts) - 1):
            e = capsula(p, pts[i], pts[i + 1], rs[i], rs[i + 1])
            d = e if d is None else np.minimum(d, e)
        return d
    return g


def arriba_de(f, x, z, y0=-30, y1=30):
    """La altura de la superficie de f en (x, z), buscando desde arriba."""
    ys = np.linspace(y1, y0, 600)
    p = np.stack([np.full_like(ys, x), ys, np.full_like(ys, z)], 1).astype(F)
    d = f(p)
    i = np.argmax(d < 0)
    return float(ys[max(i - 1, 0)])


def frente_de(f, y, z, x0=-30, x1=30):
    """Hasta dónde llega f hacia adelante (x) a la altura y."""
    xs = np.linspace(x1, x0, 600)
    p = np.stack([xs, np.full_like(xs, y), np.full_like(xs, z)], 1).astype(F)
    i = np.argmax(f(p) < 0)
    return float(xs[max(i - 1, 0)])


def proyecta(p, giro, alto):
    """Dónde cae en la imagen (x a la derecha, y arriba) un punto del objeto."""
    q = rot('x', alto) @ rot('y', giro) @ np.array(p, F)
    k = OJO / (OJO - q[2])
    return float(q[0] * k), float(10 + (q[1] - 10) * k)


# ------------------------------------------------------------------ Zapatos
# Origen en el tobillo; la suela llega a y = -11, la punta a x = 20 y el talón a x = -8.

def pie_base(pl=1.0):
    """Horma del pie: talón, empeine y punta."""
    def f(p):
        a = elip(p, (6.2, 6.4, 5.4 * pl), (-2.4, -5.2, 0))
        b = elip(p, (9.6, 4.9, 5.7 * pl), (5.4, -6.2, 0))
        c = elip(p, (6.8, 3.7, 5.5 * pl), (13.6, -7.4, 0))
        d = mezcla(mezcla(a, b, 3), c, 3)
        return corte(d, -8.4 - p[:, 1], .6)
    return f


def suela(alto=2.8, punta=1.2, ancho=6.0, y0=-11.0):
    """Suela con la punta levantada (el pie rueda al caminar)."""
    def f(p):
        x, y, z = p.T
        sube = punta * suave(10, 21, x) ** 2 + .6 * suave(-4, -9, x)
        q = np.stack([x - 6, y - (y0 + alto / 2) - sube, z], 1)
        # Planta: un óvalo largo, más ancho en la punta que en el talón.
        w = ancho * (.86 + .14 * suave(-6, 12, x))
        k = np.hypot(q[:, 0] / 14.6, q[:, 2] / w)
        plan = (k - 1) * np.minimum(w, 14.6)
        return np.maximum(plan * .9, np.abs(q[:, 1]) - alto / 2) - .25
    return f


def cordones(f, xs, ancho=2.6, r=.5, z0=0.0, sobre=.25):
    """Cordones cruzados sobre el empeine, siguiendo la superficie de f."""
    tops = [(x, arriba_de(f, x, z0)) for x in xs]
    segs = []
    for (x, y) in tops:
        segs.append(((x - .9, y + sobre, -ancho), (x + .9, y + sobre - .25, ancho)))
        segs.append(((x + .9, y + sobre - .25, -ancho), (x - .9, y + sobre, ancho)))

    def g(p):
        d = None
        for a, b in segs:
            e = capsula(p, a, b, r)
            d = e if d is None else np.minimum(d, e)
        return d
    return g, tops


def tenis(k, _=None):
    """Zapato deportivo: capellada de color, puntera y suela blancas, cordones y franja."""
    horma = pie_base()
    blanco = 0xf6f4ee

    def capellada(p):
        d = horma(p)
        # Boca del zapato: el pantalón entra por aquí.
        boca = elip(p, (4.6, 6, 4.0), (-1.2, 2.2, 0))
        d = corte(d, -boca, .8)
        return d

    def collar(p):
        q = p - np.array([-1.2, -1.2, 0], F)
        return toro(q @ rot('z', -8), 4.7, 4.1, .9)

    def c_cap(p, n):
        x, y, z = p.T
        c = pinta(p, k)
        c = poner(c, suave(12.2, 13.0, x + (y + 8) * .4), blanco)
        # Franja curva del costado.
        u = y + 7.2 - .32 * (x - 2) + .02 * (x - 6) ** 2
        franja = (np.abs(u - 1.2) < .85) & (x > -4) & (x < 12) & (np.abs(z) > 2.6)
        c = poner(c, franja.astype(F), blanco if col(k).mean() < .5 else 0x58c0c8)
        # Pespuntes a lo largo de la puntera y del talón.
        c = c * (1 - .28 * surco(x + (y + 8) * .4 - 12.6 + .9, .16))[:, None]
        c = c * (1 - .22 * surco(x + 3.4 - (y + 6) * .25, .22) * (x < 0))[:, None]
        return c

    cord, tops = cordones(capellada, [2.4, 4.6, 6.8, 9.0], ancho=2.5)

    def lengua(p):
        x0, y0 = tops[0]
        q = p - np.array([x0 - .6, y0 + .5, 0], F)
        return caja(q @ rot('z', 28), (2.2, .6, 2.1), .5)

    def c_suela(p, n):
        x, y, z = p.T
        c = pinta(p, blanco)
        # Banda de goma abajo, y una línea fina arriba.
        c = poner(c, suave(-9.6, -10.2, y), 0x3a3c44)
        return c * (1 - .25 * surco(y + 8.7, .18))[:, None]

    def talonera(p):
        return elip(p, (2.2, 3.0, 3.0), (-8.0, -4.6, 0))

    def pierna(p):
        return capsula(p, (-1.0, -2.0, 0), (-1.0, 40, 0), 4.1)

    return [
        (pierna, Mat(0, hueco=True)),
        (capellada, Mat(c_cap, .22, 26, bulto=tela(3.6, .02))),
        (collar, Mat(oscuro(k, .7), .15, 18)),
        (lengua, Mat(claro(k, .12), .15, 18)),
        (cord, Mat(0xf8f8f4, .2, 20)),
        (suela(alto=2.9), Mat(c_suela, .3, 30, bulto=lambda p: .06 * np.sin(p[:, 0] * 5) * (p[:, 1] < -9.4))),
        (talonera, Mat(blanco, .25, 26)),
    ]


# Colores que son metal: las botas doradas y las de las armaduras.
METAL = {0xe0a828, 0xe8b030, 0xa8b4c4}


def bota(k, correas=False, luz=False):
    """Bota de cuero: caña hasta media pierna con su doblez, cordones con ganchos de latón y
    suela gruesa con tacos. Las del explorador llevan dos correas con hebilla; las de la
    exploradora, además, una franja de luz en la suela."""
    horma = pie_base(1.06)
    osc = oscuro(k, .72)
    laton = 0xcc9a42

    def cana(p):
        x, y, z = p.T
        q = p - np.array([-.6, 0, 0], F)
        r = 1 - .04 * suave(-2, 12, y)
        d = radial(q, 8.0 * r, 7.0 * r) * .9
        d = np.maximum(d, np.maximum(y - 11.4, -7 - y))
        return mezcla(d, horma(p), 4.0)

    def doblez(p):
        q = p - np.array([-.6, 11.4, 0], F)
        return toro(q, 8.1, 7.1, 1.55, gy=1.9)

    def c_cana(p, n):
        x, y, z = p.T
        c = pinta(p, k)
        # Puntera reforzada y contrafuerte del talón, de cuero más oscuro.
        pt = suave(11.2, 12.0, x + (y + 8) * .5)
        ta = suave(-4.0, -4.8, x - (y + 9) * .5) * (y < -1)
        c = poner(c, np.maximum(pt, ta), osc)
        # Costuras.
        c = c * (1 - .3 * surco(x + (y + 8) * .5 - 11.2 + .7, .15))[:, None]
        c = c * (1 - .3 * surco(x - (y + 9) * .5 + 4.0 - .7, .15) * (y < -1))[:, None]
        return c

    xs = [5.2, 7.4]
    cord, tops = cordones(cana, xs, ancho=2.3, r=.45)
    # Ganchos de latón subiendo por el frente de la caña.
    ganchos = []
    for y in (-1.0, 2.2, 5.4, 8.6):
        x = frente_de(cana, y, 0)
        ganchos.append((x, y))

    def c_gan(p):
        d = None
        for x, y in ganchos:
            for s in (-1, 1):
                e = esfera(p, .55, (x - .3, y, s * 2.3))
                d = e if d is None else np.minimum(d, e)
        return d

    def cord_cana(p):
        d = None
        for (x0, y0), (x1, y1) in zip(ganchos[:-1], ganchos[1:]):
            for s in (-1, 1):
                e = capsula(p, (x0 - .1, y0, s * 2.3), (x1 - .1, y1, -s * 2.3), .38)
                d = e if d is None else np.minimum(d, e)
        return d

    def c_suela(p, n):
        x, y, z = p.T
        c = pinta(p, 0x2a2624)
        if luz:
            c = poner(c, (np.abs(y + 9.0) < .5).astype(F), 0x5ff0ff)
        return c * (1 - .3 * surco(y + 8.25, .14))[:, None]

    def tacos(p):
        x, y, z = p.T
        return .16 * (np.sin(x * 2.4) > .3) * (y < -10.2)

    def pierna(p):
        return capsula(p, (-.6, 6, 0), (-.6, 60, 0), 6.7)

    met = k in METAL
    piel = Mat(c_cana, .7, 60, metal=.75, bulto=lambda p: cuero(p) * .25) if met else Mat(c_cana, .28, 30, bulto=cuero)
    partes = [
        (pierna, Mat(0, hueco=True)),
        (cana, piel),
        (doblez, Mat(osc, .7, 60, metal=.75) if met else Mat(osc, .25, 26, bulto=cuero)),
        (cord, Mat(0x3a2418, .15, 16)),
        (cord_cana, Mat(0x3a2418, .15, 16)),
        (c_gan, Mat(laton, .8, 60, metal=.9)),
        (suela(alto=3.4, punta=1.0, ancho=6.5), Mat(c_suela, .2, 20, bulto=tacos)),
    ]
    if luz:
        def franja(p):
            # La luz va metida en el canto de la suela.
            return suela(alto=1.0, punta=1.0, ancho=6.75, y0=-9.95)(p)
        partes.append((franja, Mat(0x5ff0ff, .5, 40, luz=.9)))
    if correas:
        def correa(p):
            d = None
            for y in (2.6, 7.6):
                q = p - np.array([-.6, y, 0], F)
                e = toro(q @ rot('z', 6), 8.35, 7.35, .75, gy=1.25)
                d = e if d is None else np.minimum(d, e)
            return d

        def hebilla(p):
            d = None
            for y in (2.6, 7.6):
                q = p - np.array([-1.6, y + .1, 7.5], F)
                e = caja(q, (1.6, 1.5, .5), .25)
                e = np.maximum(e, -caja(q, (.9, .8, 1), .1))
                d = e if d is None else np.minimum(d, e)
            return d
        partes += [(correa, Mat(oscuro(k, .5), .3, 30, bulto=cuero)), (hebilla, Mat(laton, .8, 60, metal=.9))]
    return partes


def baleta(k, _=None):
    """Baleta: zapato bajo y redondo de charol que tapa los dedos, con tirita sobre el empeine
    y un lacito en la punta."""
    dorada = k in METAL
    horma = pie_base(.95)

    def linea(x):
        # Borde de la boca: bajo en el talón y el empeine, sube para tapar los dedos.
        return -6.0 + .045 * np.maximum(x - 5, 0) ** 2 - .05 * np.maximum(-2 - x, 0) ** 2

    def zapato(p):
        x, y, z = p.T
        d = horma(p)
        cuerpo = corte(d, y - linea(x), .4)
        # Por dentro, hueco: se ve el forro oscuro hasta donde llega el pie.
        return corte(cuerpo, -(d + .7), .3)

    def pie(p):
        return horma(p) + .35

    def forro(p):
        x, y, z = p.T
        return np.maximum(horma(p) + .55, y - linea(x) - .2)

    def tirita(p):
        x, y, z = p.T
        cascara = np.abs(horma(p) + .1) - .42
        return np.maximum(cascara, np.maximum(np.abs(x - 2.4 + (y + 3) * .15) - .95, linea(x) - .6 - y))

    def boton(p):
        x0 = 2.4 - (-5.4 + 3) * .15
        return esfera(p, .75, (x0 + .5, -5.4, 5.0))

    y0 = arriba_de(zapato, 13.2, 0) + .2

    def lazo(p):
        q = p - np.array([13.2, y0, 0], F)
        q = q @ rot('z', -12)
        a = np.minimum(elip(q, (1.0, .75, 1.7), (0, 0, 1.6)), elip(q, (1.0, .75, 1.7), (0, 0, -1.6)))
        return np.minimum(a, elip(q, (.75, .8, .75)))

    def c_zap(p, n):
        x, y, z = p.T
        c = pinta(p, k)
        return c * (1 - .3 * surco(y - linea(x) + .45, .16))[:, None]

    brillo = Mat(c_zap, .9, 90, metal=.6 if dorada else 0, borde=.4)
    return [
        (zapato, brillo),
        (pie, Mat(0xf4cfae, .12, 14)),
        (forro, Mat(oscuro(k, .35), .1, 10)),
        (tirita, Mat(k, .9, 90, metal=.6 if dorada else 0)),
        (boton, Mat(0xfff4d8, .8, 60, metal=.4)),
        (lazo, Mat(claro(k, .4) if not dorada else 0xfff0c0, .6, 50)),
        (suela(alto=1.6, punta=.8, ancho=5.5), Mat(oscuro(k, .5), .2, 20)),
    ]


# ------------------------------------------------------------------ Guantes
# Puño visto por el dorso: x a lo largo del antebrazo, el dorso hacia la cámara. Origen en el
# centro de la mano.

def guante(k, _=None):
    piel = 0xf2c4a2
    laton = 0xcc9a42

    def dorso(p):
        return caja(p - np.array([-.2, 0, .3], F), (4.0, 4.4, 2.3), 2.0)

    dedos_y = [3.15, 1.05, -1.05, -3.1]

    def dedos_guante(p):
        d = None
        for i, y in enumerate(dedos_y):
            l = 1 - .08 * i
            e = capsula(p, (3.6, y, 1.3), (5.9, y - .2, -1.4 * l), 1.12 - .05 * i)
            d = e if d is None else mezcla(d, e, .5)
        return d

    def dedos_piel(p):
        d = None
        for i, y in enumerate(dedos_y):
            e = capsula(p, (5.9, y - .2, -1.4), (4.6, y - .4, -4.2), 1.0 - .05 * i)
            d = e if d is None else np.minimum(d, e)
        return d

    def pulgar(p):
        return capsula(p, (-1.4, 3.6, -1.2), (2.8, 4.9, -.3), 1.35, 1.15)

    def pulgar_piel(p):
        return capsula(p, (2.8, 4.9, -.3), (5.0, 4.0, .4), 1.1, .95)

    def puno(p):
        return union(dorso, dedos_guante, pulgar, k=1.0)(p)

    def c_puno(p, n):
        x, y, z = p.T
        c = pinta(p, k)
        # Costura del dorso y el refuerzo de los nudillos.
        c = c * (1 - .3 * surco(x - 1.6, .16) * (z > 1))[:, None]
        return c

    def nudillera(p):
        q = p - np.array([3.85, 0, 1.75], F)
        return caja(q @ rot('y', -18), (.75, 4.0, .55), .45)

    def tachas(p):
        d = None
        for y in dedos_y:
            e = esfera(p, .55, (4.25, y, 2.45))
            d = e if d is None else np.minimum(d, e)
        return d

    def puno_(p):
        return capsula(p, (-6.2, -.2, 0), (-3.6, -.1, 0), 3.9)

    def c_puno_(p, n):
        x = p[:, 0]
        c = pinta(p, oscuro(k, 1.25) if k < 0x808080 else oscuro(k, .8))
        return c * (1 - .35 * surco(x + 4.9, .2))[:, None]

    return [
        (puno, Mat(c_puno, .3, 30, bulto=cuero)),
        (dedos_piel, Mat(piel, .12, 14)),
        (pulgar_piel, Mat(piel, .12, 14)),
        (nudillera, Mat(oscuro(k, .75), .4, 40, bulto=cuero)),
        (tachas, Mat(laton, .8, 60, metal=.9)),
        (puno_, Mat(c_puno_, .2, 20, bulto=tela(4, .03))),
    ]


# ------------------------------------------------------------------ Bolsos
# Los de la espalda tienen el origen en el centro del bolso: la espalda del héroe queda hacia
# +x (adelante); se ve el costado (+z) y un poco la tapa. Lo que da contra el cuerpo lo tapa
# el torso, que el juego pinta encima.

def cuadrica(p, m, pl=3.2, o=(0, 0, 0)):
    """Caja redondeada e inflada (superelipsoide)."""
    q = p - np.array(o, F)
    a = np.abs(q / np.array(m, F)) + 1e-5
    s = (a ** pl).sum(1) ** (1 / pl)
    return (s - 1) * np.linalg.norm(q, axis=1) / np.maximum(s, .05) * .85


def costura(d, g=.15):
    """1 sobre la línea d = 0, para pespuntes."""
    return surco(d, g)


LATON = 0xcc9a42


def remaches(pts, r=.55):
    def f(p):
        d = None
        for o in pts:
            e = esfera(p, r, o)
            d = e if d is None else np.minimum(d, e)
        return d
    return f


def tecno(k):
    """Mochila de inventora: cuero con tapa, bolsillo al costado, antena y llave inglesa."""
    osc = oscuro(k, .72)

    def cuerpo(p):
        return cuadrica(p, (9.0, 19.5, 12.5), 3.4)

    def tapa(p):
        x, y, z = p.T
        c = np.abs(cuadrica(p, (9.8, 20.3, 13.3), 3.4)) - .45
        return np.maximum(c, 9.5 - y + .25 * np.abs(z)) * .9

    def bolsillo(p):
        return cuadrica(p, (5.6, 7.2, 2.6), 3.0, (-.4, -7.0, 12.0))

    def tapa_bol(p):
        x, y, z = p.T
        c = np.abs(cuadrica(p, (6.1, 7.7, 3.1), 3.0, (-.4, -7.0, 12.0))) - .35
        return np.maximum(c, -2.2 - y)

    def correa(p):
        x, y, z = p.T
        c = np.abs(cuadrica(p, (9.4, 19.9, 12.9), 3.4)) - .38
        return np.maximum(c, np.maximum(np.abs(x + 1.0) - 1.25, -y + 3.5))

    def hebillas(p):
        q = p - np.array([-1.0, 5.6, 13.3], F)
        e = caja(q, (1.9, 1.5, .45), .2)
        e = np.maximum(e, -caja(q, (1.2, .8, 1), .1))
        q2 = p - np.array([-.4, -2.6, 15.0], F)
        return np.minimum(e, caja(q2, (1.2, .9, .4), .3))

    def parche(p):
        q = p - np.array([-.4, -9.5, 14.75], F)
        return np.maximum(np.hypot(q[:, 0], q[:, 1]) - 2.3, np.abs(q[:, 2]) - .25) - .15

    def antena(p):
        return np.minimum(capsula(p, (-3.0, 18.0, 5.0), (-6.5, 45.0, 6.0), .55, .4),
                          capsula(p, (-3.0, 17.5, 5.0), (-3.0, 20.5, 5.0), 1.4))

    def foco(p):
        return esfera(p, 1.6, (-6.6, 46.2, 6.0))

    def llave(p):
        a, b = np.array([2.5, 16.0, -3.0], F), np.array([4.6, 31.0, -3.5], F)
        e = capsula(p, a, b, .9)
        q = p - np.array([4.9, 33.2, -3.5], F)
        cab = np.maximum(np.hypot(q[:, 0], q[:, 1]) - 2.9, np.abs(q[:, 2]) - .7)
        boca = caja(q - np.array([.4, 1.6, 0], F), (1.0, 2.2, 2))
        return np.minimum(e, np.maximum(cab, -boca))

    def c_cuerpo(p, n):
        x, y, z = p.T
        c = pinta(p, k)
        c = poner(c, suave(-15.5, -16.5, y), osc)
        # Pespuntes a lo largo de los cantos del costado.
        borde = np.abs(z) - 11.2
        c = c * (1 - .35 * costura(borde, .14) * (np.sin(y * 4.5) > -.3) * (y < 9))[:, None]
        return c

    def c_bol(p, n):
        x, y, z = p.T
        c = pinta(p, oscuro(k, .86))
        e = np.maximum(np.abs(x + .4) - 4.5, np.abs(y + 7.5) - 6)
        return c * (1 - .35 * costura(e, .14) * (np.sin((x + y) * 4.5) > -.3) * (z > 13))[:, None]

    return [
        (cuerpo, Mat(c_cuerpo, .25, 22, bulto=cuero)),
        (tapa, Mat(osc, .3, 26, bulto=cuero)),
        (bolsillo, Mat(c_bol, .25, 22, bulto=cuero)),
        (tapa_bol, Mat(oscuro(k, .66), .3, 26, bulto=cuero)),
        (correa, Mat(oscuro(k, .5), .3, 26, bulto=cuero)),
        (hebillas, Mat(LATON, .8, 60, metal=.9)),
        (parche, Mat(0x4ed8e8, .2, 18, bulto=tela(5, .04))),
        (antena, Mat(0xa8b0bc, .7, 60, metal=.85)),
        (foco, Mat(0xff4a4a, .9, 80, luz=.55)),
        (llave, Mat(0xb8c0cc, .8, 60, metal=.9)),
    ]


def morral(k):
    """Morral de escuela: tela gruesa, cremallera alrededor, bolsillo de malla con su botella y
    asa arriba."""
    osc = oscuro(k, .7)

    def cuerpo(p):
        return cuadrica(p, (8.6, 18.5, 12.0), 3.0)

    def cierre(p):
        x, y, z = p.T
        c = np.abs(cuadrica(p, (8.85, 18.75, 12.25), 3.0)) - .3
        # La franja de la cremallera corre por el canto del costado.
        return np.maximum(c, np.abs(np.abs(z) - 10.0 + .0 * y) - .8)

    def bolsillo(p):
        return cuadrica(p, (5.2, 6.2, 2.4), 2.6, (.2, -9.5, 11.6))

    def botella(p):
        a = capsula(p, (.6, -8.0, 13.4), (.6, 2.0, 13.4), 2.4)
        return np.minimum(a, capsula(p, (.6, 2.5, 13.4), (.6, 4.4, 13.4), 1.5))

    def tapa_bot(p):
        return capsula(p, (.6, 4.2, 13.4), (.6, 5.6, 13.4), 1.55)

    def asa(p):
        q = p - np.array([1.0, 19.6, 0], F)
        return toro(q @ rot('x', 90), 3.0, 2.2, .7)

    def tirador(p):
        return np.minimum(caja(p - np.array([-8.2, 10.5, 9.9], F), (.45, 1.8, .55), .3),
                          caja(p - np.array([-8.2, -4.0, 9.9], F), (.45, 1.8, .55), .3))

    def refl(p):
        x, y, z = p.T
        c = np.abs(cuadrica(p, (8.75, 18.65, 12.15), 3.0)) - .2
        return np.maximum(c, np.maximum(np.abs(y - 9.0) - .9, -z + 9))

    def c_cuerpo(p, n):
        x, y, z = p.T
        c = pinta(p, k)
        c = poner(c, suave(-14, -15, y), osc)
        return c * (1 - .3 * costura(np.abs(z) - 11.0, .14) * (np.sin(y * 4) > -.3))[:, None]

    def c_cierre(p, n):
        x, y, z = p.T
        c = pinta(p, oscuro(k, .55))
        return c * (1 - .5 * (np.sin(y * 9 + x * 9) > .4))[:, None]

    def c_bol(p, n):
        x, y, z = p.T
        malla = (np.sin(x * 3.4 + y * 3.4) > .55) | (np.sin(x * 3.4 - y * 3.4) > .55)
        return poner(pinta(p, osc), malla.astype(F) * .8, 0x1a1a1e)

    return [
        (cuerpo, Mat(c_cuerpo, .18, 16, bulto=tela(3.8, .035))),
        (cierre, Mat(c_cierre, .3, 30)),
        (refl, Mat(0xe8eef0, .6, 50, luz=.15)),
        (bolsillo, Mat(c_bol, .15, 14)),
        (botella, Mat(0x7ec8f0, .9, 90, borde=.6)),
        (tapa_bot, Mat(0x2c58b0, .5, 40)),
        (asa, Mat(osc, .2, 18, bulto=tela(4, .03))),
        (tirador, Mat(0xd8dce4, .8, 60, metal=.85)),
    ]


def tanque(k):
    """El tanque de las alas de cristal: metal pavonado, bandas y remaches de latón, una
    mirilla con luz cian, la válvula arriba y dos toberas abajo."""
    def cuerpo(p):
        x, y, z = p.T
        q = p - np.array([0, 0, 0], F)
        d = np.maximum(np.hypot(q[:, 0] / 7.6, q[:, 2] / 8.6) * 7.6 - 7.6, np.abs(y) - 15.5)
        cap = np.minimum(elip(p, (7.6, 5.2, 8.6), (0, 15.5, 0)), elip(p, (7.6, 4.4, 8.6), (0, -15.5, 0)))
        return np.minimum(d * .9, cap)

    def bandas(p):
        d = None
        for y in (9.5, -9.0):
            e = toro(p - np.array([0, y, 0], F), 7.75, 8.75, 1.0, gy=1.5)
            d = e if d is None else np.minimum(d, e)
        return d

    pts = []
    for y in (9.5, -9.0):
        for a in np.radians([-60, -20, 20, 60, 100]):
            pts.append((8.15 * np.sin(a) * .88 - 0, y, 9.15 * np.cos(a)))
    pts = [(8.4 * np.sin(a), y, 9.4 * np.cos(a)) for y in (9.5, -9.0) for a in np.radians([-70, -25, 20, 65, 110])]
    pts = [(x * 7.6 / 8.4, y, z * 8.6 / 9.4) for x, y, z in pts]
    pts = [(x + np.sign(x) * .9, y, z + np.sign(z) * .9) for x, y, z in pts]

    def mirilla_marco(p):
        q = p - np.array([-1.0, .5, 8.5], F)
        return toro(q @ rot('x', 90), 3.4, 3.4, .75)

    def mirilla(p):
        return elip(p, (3.0, 3.0, 1.2), (-1.0, .5, 8.2))

    def valvula(p):
        a = capsula(p, (0, 20, 0), (0, 23.5, 0), 1.3)
        q = p - np.array([0, 24, 0], F)
        b = toro(q, 3.0, 3.0, .55)
        return np.minimum(a, b)

    def toberas(p):
        d = None
        for z in (-4.0, 4.0):
            q = p - np.array([.5, -19.5, z], F)
            r = 2.0 + .35 * np.clip(-q[:, 1], 0, 4)
            e = np.maximum(np.hypot(q[:, 0], q[:, 2]) - r, np.abs(q[:, 1] + 1.6) - 2.6)
            e = np.maximum(e, -(np.hypot(q[:, 0], q[:, 2]) - r + .6))
            d = e if d is None else np.minimum(d, e)
        return d * .8

    def tubo(p):
        return tubo_(p)

    tubo_ = globals()['tubo']([(-6.5, 13, 5), (-9.0, 6, 6.5), (-8.6, -6, 6.5), (-6.5, -12, 5)], [.8, .8, .8, .8])

    def c_cuerpo(p, n):
        x, y, z = p.T
        c = pinta(p, k)
        return c * (1 - .25 * costura(y - 4, .15) - .25 * costura(y + 3.5, .15))[:, None]

    return [
        (cuerpo, Mat(c_cuerpo, .6, 50, metal=.55, bulto=lambda p: nubes(p, 1.5) * .05)),
        (bandas, Mat(LATON, .8, 60, metal=.9)),
        (remaches(pts, .5), Mat(LATON, .8, 60, metal=.9)),
        (mirilla_marco, Mat(LATON, .8, 60, metal=.9)),
        (mirilla, Mat(0x5ff0ff, .9, 90, luz=.7)),
        (valvula, Mat(0xb8c0cc, .7, 60, metal=.85)),
        (toberas, Mat(0x3a404a, .6, 40, metal=.7)),
        (tubo, Mat(0xb87333, .7, 60, metal=.85)),
    ]


def cohete(k):
    """Dos cohetes plateados con punta y aletas de color, ventanilla y tobera."""
    cohetes = [(np.array([1.5, 2.0, -6.0], F), .85), (np.array([-1.0, -1.0, 5.5], F), 1.0)]

    def uno_(o):
        def cuerpo(p):
            q = p - o
            y = q[:, 1]
            r = 4.6 + .5 * np.sin(np.clip((y + 13) / 26, 0, 1) * np.pi) - 3.6 * suave(10, 23, y) ** 1.6
            d = np.hypot(q[:, 0], q[:, 2]) - r
            return np.maximum(d * .85, np.maximum(-13 - y, y - 23.5))

        def tubo_bajo(p):
            return np.maximum(cuerpo(p), (p - o)[:, 1] - 11.5)

        def punta(p):
            q = p - o
            return np.maximum(cuerpo(p), 11.5 - q[:, 1])

        def aletas(p):
            q = p - o
            d = None
            for a in (0, 120, 240):
                r = q @ rot('y', a + 30)
                x, y, z = r.T
                perfil = np.maximum(np.maximum(x - 9.5 + (y + 13) * .45, 3.5 - x), np.maximum(-15.5 - y, y + 3 - (x - 3.5) * .2))
                e = np.maximum(perfil, np.abs(z) - .55)
                d = e if d is None else np.minimum(d, e)
            return d - .2

        def ventana(p):
            q = p - o
            return np.minimum(esfera(q, 1.7, (0, 4.0, 4.6)) , 1e3)

        def marco(p):
            q = (p - o) - np.array([0, 4.0, 4.3], F)
            return toro(q @ rot('x', 90), 2.2, 2.2, .45)

        def tobera(p):
            q = p - o
            r = 2.4 + .45 * np.clip(-(q[:, 1] + 13), 0, 4)
            e = np.maximum(np.hypot(q[:, 0], q[:, 2]) - r, np.abs(q[:, 1] + 15) - 2.2)
            return np.maximum(e, -(np.hypot(q[:, 0], q[:, 2]) - r + .55)) * .8

        return tubo_bajo, punta, aletas, ventana, marco, tobera

    partes = []
    for o, f in cohetes:
        cuerpo, punta, aletas, ventana, marco, tobera = uno_(o)

        def c_cuerpo(p, n, o=o):
            y = p[:, 1] - o[1]
            c = pinta(p, 0xe4e8ee)
            c = poner(c, (np.abs(y + 6.0) < .8).astype(F), k)
            return c * (1 - .3 * costura(y - 11.5, .14) - .3 * costura(y + 10, .14))[:, None]
        partes += [
            (cuerpo, Mat(c_cuerpo, .6, 50, metal=.45)),
            (punta, Mat(k, .7, 60, metal=.2)),
            (aletas, Mat(k, .7, 60, metal=.2)),
            (ventana, Mat(0x58c8ff, .9, 90, luz=.25)),
            (marco, Mat(0xb8c0cc, .7, 60, metal=.9)),
            (tobera, Mat(0x40444e, .6, 40, metal=.7)),
        ]

    def abrazadera(p):
        return caja(p - np.array([2.0, 3.0, 0], F), (2.0, 1.4, 10.0), .6)
    partes.append((abrazadera, Mat(0x50545e, .5, 40, metal=.6)))
    return partes


def tejido(k):
    """Mochila wayuu: tejida en rombos de colores, con su cordón y dos borlas."""
    def cuerpo(p):
        x, y, z = p.T
        r = 9.0 + .8 * np.sin(np.clip((y + 10) / 20, 0, 1) * np.pi)
        d = np.hypot(x / 1.0, z / .55) - r
        return np.maximum(d * .5, np.abs(y) - 10.5) - .6

    def borde(p):
        return toro((p - np.array([0, 10.4, 0], F)) @ np.diag([1, 1, 1 / .55]).astype(F) * 1, 9.0, 9.0, .9) * .55

    def borlas(p):
        d = None
        for x, l in ((-6.0, 7.0), (-3.6, 9.0)):
            e = capsula(p, (x, 10.0, 4.4), (x - .8, 10.0 - l, 5.4), .45, 1.15)
            d = e if d is None else np.minimum(d, e)
        return d

    def c(p, n):
        x, y, z = p.T
        a = np.arctan2(x, z) * 9
        c = pinta(p, k)
        bandas = ((y + 30) / 5.2).astype(int) % 3
        rombo = (np.abs((a % 4) - 2) + np.abs(((y + 30) % 5.2) - 2.6) * .8) < 1.5
        c = poner(c, ((bandas == 1) & rombo).astype(F), 0xffd24a)
        c = poner(c, ((bandas == 2) & rombo).astype(F), 0x30b8a8)
        c = poner(c, ((bandas == 0) & ~rombo & (((y + 30) % 5.2) < .7)).astype(F), 0x1c1c20)
        return c

    tej = lambda p: .07 * np.sin(p[:, 1] * 7) * np.sin((p[:, 0] + p[:, 2]) * 7)
    return [
        (cuerpo, Mat(c, .1, 12, bulto=tej)),
        (borde, Mat(0xf2a03c, .2, 16, bulto=tej)),
        (borlas, Mat(0xf2a03c, .15, 12, bulto=lambda p: .12 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 14))),
    ]


def cartera(k, dorada=False):
    """Cartera de mano: trapecio con tapa, broche dorado y costuras; la dorada, acolchada."""
    def cuerpo(p):
        x, y, z = p.T
        w = 11.5 + .12 * (-y)
        d = cuadrica(np.stack([x * 11.5 / w, y, z], 1), (11.5, 10.0, 3.4), 3.2)
        return d

    def tapa(p):
        x, y, z = p.T
        c = np.abs(cuadrica(p, (11.0 + .12, 10.4, 3.9), 3.2)) - .35
        v = y - 1.5 + np.abs(x) * .55
        return np.maximum(c, np.maximum(-v, -z))

    def broche(p):
        q = p - np.array([0, -1.6, 3.9], F)
        return np.minimum(elip(q, (1.6, 1.6, .9)), caja(q + np.array([0, -1.3, .3], F), (1.0, .8, .4), .3))

    def c(p, n):
        x, y, z = p.T
        col_ = pinta(p, k)
        if dorada:
            m = (np.abs(np.sin((x + y) * .9)) < .12) | (np.abs(np.sin((x - y) * .9)) < .12)
            col_ = col_ * (1 - .35 * m)[:, None]
        borde = cuadrica(p, (10.5, 9.0, 10), 3.2)
        return col_ * (1 - .3 * costura(borde, .12) * (np.sin(x * 4 + y * 4) > -.3) * (z > 0))[:, None]

    acol = (lambda p: .18 * (np.abs(np.sin((p[:, 0] + p[:, 1]) * .9)) + np.abs(np.sin((p[:, 0] - p[:, 1]) * .9)))) if dorada else cuero
    m = Mat(c, .75, 70, metal=.75) if dorada else Mat(c, .45, 40, bulto=cuero)
    return [
        (cuerpo, Mat(c, m.brillo, m.dureza, metal=m.metal, bulto=acol)),
        (tapa, Mat(oscuro(k, .82), m.brillo, m.dureza, metal=m.metal, bulto=acol)),
        (broche, Mat(0xffd24a if not dorada else 0xfff4c0, .9, 80, metal=.9)),
    ]


def corazon(k):
    """Cartera de corazón, de charol acolchado, con su broche."""
    def d2(x, y):
        x = np.abs(x)
        a = np.hypot(x - .25, y - .75) - np.sqrt(2) / 4
        m = np.maximum(x + y, 0) * .5
        b = np.sqrt(np.minimum(x * x + (y - 1) ** 2, (x - m) ** 2 + (y - m) ** 2)) * np.sign(x - y)
        return np.where(y + x > 1, a, b)

    def cuerpo(p):
        x, y, z = p.T
        S = 17.0
        h = d2(x / S, (y + 11) / S) * S
        return np.hypot(np.maximum(h + 2.6, 0), np.maximum(np.abs(z) - 1.4, 0)) + np.minimum(np.maximum(h + 2.6, np.abs(z) - 1.4), 0) - 2.6

    def broche(p):
        return elip(p, (1.4, 1.4, .8), (0, 4.0, 4.0))

    def c(p, n):
        x, y, z = p.T
        h = d2(x / 17, (y + 11) / 17) * 17
        return pinta(p, k) * (1 - .3 * costura(h + 2.6, .2) * (z > 0))[:, None]

    return [
        (cuerpo, Mat(c, .95, 100, borde=.5)),
        (broche, Mat(0xffd24a, .9, 80, metal=.9)),
    ]


# ------------------------------------------------------------------ Lo mejor de la espalda

def _base(u, z=(0, 0, 1)):
    """Ejes de una pieza plana: u (a lo largo), v (a lo ancho) y n (normal hacia z)."""
    u = np.array(u, F)
    u /= np.linalg.norm(u)
    n = np.array(z, F)
    n = n - u * (n @ u)
    n /= np.linalg.norm(n)
    return u, np.cross(n, u), n


def espada(pomo, punta, z0, filo, guarda, gema):
    """Una espada: hoja de acero con canal y runas doradas, guarda curva, empuñadura forrada
    y pomo con su piedra. Va en un plano que mira a la cámara."""
    o = np.array([*pomo, z0], F)
    u, v, n = _base(np.array([punta[0] - pomo[0], punta[1] - pomo[1], 0], F))
    L = float(np.hypot(punta[0] - pomo[0], punta[1] - pomo[1]))
    G = 12.5  # Del pomo a la guarda.
    H = L - G

    def loc(p):
        q = p - o
        return q @ u, q @ v, q @ n

    def hoja(p):
        a, b, c = loc(p)
        a = a - G
        w = 1.9 * np.minimum(1, np.maximum(H - a, 0) / 7.5) + .05
        t = .62 * np.clip(1 - np.abs(b) / w, 0, 1) + .06
        d = np.maximum(np.abs(b) - w, np.abs(c) - t)
        return np.maximum(d, np.maximum(-a, a - H)) * .6

    def c_hoja(p, nn):
        a, b, c = loc(p)
        a = a - G
        col_ = pinta(p, filo)
        canal = (np.abs(b) < .45) & (a > 1.5) & (a < H * .72)
        col_ = poner(col_, canal.astype(F) * .5, 0x8a96a8)
        runa = canal & (np.abs(np.sin(a * 2.3)) > .8) & (np.abs(b) < .3)
        return poner(col_, runa.astype(F), 0xffd060)

    def c_guarda(p):
        a, b, c = loc(p)
        a = a - G + .6
        rizo = .9 * np.abs(b / 7.0) ** 3
        d = np.maximum(np.abs(a + rizo) - .75, np.abs(b) - 6.6)
        d = np.maximum(d, np.abs(c) - .9)
        bolas = np.minimum(esfera(p, 1.05, o + u * (G - .6 - .9) + v * 7.0), esfera(p, 1.05, o + u * (G - .6 - .9) - v * 7.0))
        return np.minimum(d * .8 - .2, bolas)

    def mango(p):
        a, b, c = loc(p)
        return capsula(p, o + u * 2.2, o + u * (G - 1.2), 1.15)

    def pomo_(p):
        return elip(p - o - u * 1.0, (1.9, 1.9, 1.9))

    def gemas(p):
        return np.minimum(esfera(p, .95, o + u * 1.0 + n * 1.55), esfera(p, .7, o + u * (G - .6) + n * .95))

    forro = lambda p: .12 * np.sin((loc(p)[0] - np.arctan2(loc(p)[2], loc(p)[1]) * .9) * 4.5)
    return [
        (hoja, Mat(c_hoja, .95, 120, metal=.92)),
        (c_guarda, Mat(guarda, .85, 70, metal=.92)),
        (mango, Mat(0x5a1e1a, .35, 30, bulto=forro)),
        (pomo_, Mat(guarda, .85, 70, metal=.92)),
        (gemas, Mat(gema, 1.0, 120, metal=.2, luz=.15)),
    ]


# Las espadas: de dónde a dónde va cada una (pomo, punta), con el origen donde se cruzan.
ESPADAS = [((-15.0, 26.0), (25.0, -36.0), .9), ((9.0, 38.0), (-17.0, -30.0), -.9)]


def espadas(_):
    a = espada(*ESPADAS[0], filo=0xdce4ee, guarda=0xe8b830, gema=0xd8183a)
    b = espada(*ESPADAS[1], filo=0xdce4ee, guarda=0xe8b830, gema=0x2a6ae8)

    def medalla(p):
        q = p - np.array([0, 0, 2.2], F)
        return np.maximum(np.hypot(q[:, 0], q[:, 1]) - 3.6, np.abs(q[:, 2]) - .6) - .3

    def correa(p):
        q = p - np.array([0, 0, 1.4], F)
        r = q @ rot('z', 62)
        return caja(r, (13.0, 1.6, .45), .3)

    def c_med(p, n):
        x, y, z = p.T
        c = pinta(p, 0xe8b830)
        return poner(c, (estrella2(x, y, 2.4) < 0).astype(F), 0xfff2c0)

    return a + b + [
        (correa, Mat(0x4a2a1a, .3, 26, bulto=cuero)),
        (medalla, Mat(c_med, .85, 70, metal=.9)),
    ]


# ---- El pergamino que brilla: el rollo va cruzado en la espalda y deja colgar una hoja con
# runas. La sustancia verde (runas, la grieta del rollo, las piedras de las tapas) sale también
# sola en otra imagen (pergamino_1), que el juego enciende y apaga.
PERG_O = np.array([-3.0, 2.0, 0], F)
PERG_U, PERG_V, PERG_N = _base((22, -36, 0))
VERDE = 0x39ff6a


def pergamino(capa):
    luz = capa == '1'
    o, u, v, n = PERG_O, PERG_U, PERG_V, PERG_N
    # v apunta hacia arriba a la derecha: la hoja cuelga hacia -v.
    if v[1] > 0:
        v = -v

    def loc(p):
        q = p - o
        return q @ u, q @ v, q @ n

    R = 4.3

    def rollo(p):
        a, b, c = loc(p)
        return np.maximum(np.hypot(b, c) - R, np.abs(a) - 19.0)

    def hoja(p):
        a, b, c = loc(p)
        s = b - R * .4
        cc = c + 1.6 + .018 * s * s
        d = np.maximum(np.abs(cc) - .3, np.maximum(np.abs(a) - 16.5, np.maximum(-s, s - 17.0)))
        rizo = np.hypot(b - R * .4 - 17.0, c + 1.6 + .018 * 17 ** 2 - 1.5) - 1.6
        return np.minimum(d * .8, np.maximum(rizo, np.abs(a) - 16.5))

    def ejes(p):
        a, b, c = loc(p)
        return np.maximum(np.hypot(b, c) - 1.4, np.abs(a) - 22.5)

    def tapas(p):
        d = None
        for s_ in (-1, 1):
            k = o + u * s_ * 23.5
            e = mezcla(esfera(p, 2.4, k), capsula(p, k - u * s_ * 1.5, k - u * s_ * 3.2, 2.0), .6)
            d = e if d is None else np.minimum(d, e)
        return d

    def piedras(p):
        d = None
        for s_ in (-1, 1):
            e = esfera(p, 1.15, o + u * s_ * 25.6)
            d = e if d is None else np.minimum(d, e)
        return d

    def correa(p):
        a, b, c = loc(p)
        d = None
        for a0 in (-11.0, 9.0):
            e = np.maximum(np.abs(np.hypot(b, c) - R - .35) - .45, np.abs(a - a0) - 1.3)
            d = e if d is None else np.minimum(d, e)
        return d

    def runas(a, s):
        """Trazos de runas en celdas: cada celda escoge sus rayas."""
        i, j = np.floor(a / 2.6), np.floor(s / 3.0)
        fx, fy = a / 2.6 - i, s / 3.0 - j
        h = (np.abs(np.sin(i * 12.9898 + j * 78.233)) * 43758.5453) % 1
        b = (h * 16).astype(int)
        g = .1
        m = ((b & 1) > 0) & (np.abs(fx - .5) < g)
        m |= ((b & 2) > 0) & (np.abs(fy - .3) < g) & (fx > .2) & (fx < .8)
        m |= ((b & 4) > 0) & (np.abs(fx - fy) < g * 1.2) & (fx > .2) & (fx < .8)
        m |= ((b & 8) > 0) & (np.abs(np.hypot(fx - .5, fy - .62) - .2) < g)
        return m & (fx > .12) & (fx < .88) & (fy > .1) & (fy < .9)

    def brillo_rollo(p):
        a, b, c = loc(p)
        th = np.arctan2(c, b)
        espiral = np.abs(((th + a * .35) % (2 * np.pi)) - np.pi) > np.pi - .16
        veta = (np.abs(np.sin(a * 1.7 + np.sin(th * 3) * 1.4)) < .06) & (np.abs(a) < 17)
        return (espiral | veta) & (np.abs(a) < 18.6)

    def brillo_hoja(p):
        a, b, c = loc(p)
        s = b - R * .4
        return runas(a + 16.5, s - 1.0) & (np.abs(a) < 15) & (s > 1.5) & (s < 16)

    viejo = lambda p: nubes(p, .5)

    def c_rollo(p, nn):
        c = pinta(p, 0xead9a8) * (.82 + .3 * viejo(p))[:, None]
        return poner(c, brillo_rollo(p).astype(F), VERDE if luz else 0x2e8a44)

    def c_hoja(p, nn):
        a, b, c_ = loc(p)
        c = pinta(p, 0xf0e2b4) * (.8 + .3 * viejo(p))[:, None]
        borde = suave(13.5, 16.5, np.abs(a))
        c = poner(c, borde * .5, 0x9a7a40)
        return poner(c, brillo_hoja(p).astype(F), VERDE if luz else 0x2e8a44)

    if not luz:
        return [
            (rollo, Mat(c_rollo, .15, 14, bulto=lambda p: nubes(p, 2.2) * .06)),
            (hoja, Mat(c_hoja, .12, 12, bulto=lambda p: nubes(p, 1.8) * .05)),
            (ejes, Mat(0x6a3a1c, .3, 26)),
            (tapas, Mat(0xcc9a42, .85, 70, metal=.92)),
            (piedras, Mat(0x2ec860, 1.0, 120, luz=.35)),
            (correa, Mat(0x4a2a1a, .3, 26, bulto=cuero)),
        ]

    # La capa de luz: lo que no brilla tapa pero no se ve. (Donde brilla, la parte oculta
    # queda lejísimos y gana la que alumbra.)
    oculto = Mat(0, hueco=True)
    alumbra = Mat(lambda p, nn: pinta(p, VERDE), 0, 1, luz=1.0)
    return [
        (lambda p: np.where(brillo_rollo(p), 1e3, 0) + rollo(p), oculto),
        (rollo, alumbra),
        (lambda p: np.where(brillo_hoja(p), 1e3, 0) + hoja(p), oculto),
        (hoja, alumbra),
        (ejes, oculto),
        (tapas, oculto),
        (piedras, alumbra),
        (correa, oculto),
    ]

# ---- Alas de ángel. Cada ala es un brazo (hombro, codo, muñeca) con sus plumas: primarias en
# la mano, secundarias en el antebrazo, terciarias junto al cuerpo y dos filas de cobertoras
# encima. El aleteo mueve los huesos: baja el ala abierta y la sube un poco plegada, como un ave.
# Origen en el nacimiento de las alas (entre los omóplatos).

class Plumaje:
    """Muchas plumas: cada una es una lámina con forma de pluma, algo arqueada."""

    def __init__(self):
        self.o, self.l, self.w, self.n, self.L, self.W, self.tipo = [], [], [], [], [], [], []

    def pluma(self, o, dl, dn, L, W, tipo):
        dl = np.array(dl, F)
        dl /= np.linalg.norm(dl)
        dn = np.array(dn, F)
        dn = dn - dl * (dn @ dl)
        dn /= np.linalg.norm(dn)
        self.o.append(np.array(o, F))
        self.l.append(dl)
        self.n.append(dn)
        self.w.append(np.cross(dn, dl))
        self.L.append(L)
        self.W.append(W)
        self.tipo.append(tipo)

    def _una(self, p, i):
        q = p - self.o[i]
        a, b, c = q @ self.l[i], q @ self.w[i], q @ self.n[i]
        L, W = self.L[i], self.W[i]
        u = np.clip(a / L, 0, 1)
        # Más ancha hacia la punta, punta redonda; el cañón asoma en la raíz.
        mitad = W * (np.sqrt(np.clip(np.sin(np.pi * (u * .92 + .04)), 0, 1)) * (.55 + .45 * u))
        mitad = mitad + np.where(b > 0, .18, -.08) * W
        plan = np.maximum(np.abs(b) - mitad, np.maximum(-a, a - L))
        arco = .09 * a * (L - a) / L - .05 * b * b
        d = np.maximum(plan * .7, np.abs(c - arco) - .2 - .1 * (1 - u))
        return d * .85

    def dist(self, p, culo=None):
        d = np.full(len(p), 1e3, F)
        for i in range(len(self.o)):
            c = self.o[i] + self.l[i] * self.L[i] * .5
            r = self.L[i] * .5 + self.W[i] + 1.0
            e = np.linalg.norm(p - c, axis=1) - r
            cerca = e < 1.0
            if cerca.any():
                e[cerca] = self._una(p[cerca], i)
            d = np.minimum(d, e)
        return d

    def cual(self, p):
        """Qué pluma está en cada punto, y dónde (a lo largo y a lo ancho, de 0 a 1)."""
        best = np.full(len(p), 1e3, F)
        idx = np.zeros(len(p), int)
        for i in range(len(self.o)):
            e = self._una(p, i)
            m = e < best
            best[m] = e[m]
            idx[m] = i
        o, l, w = np.array(self.o)[idx], np.array(self.l)[idx], np.array(self.w)[idx]
        q = p - o
        a = (q * l).sum(1) / np.array(self.L)[idx]
        b = (q * w).sum(1) / np.array(self.W)[idx]
        return idx, a, b


def _ala(raiz, S, C, fase, lejos):
    """Las plumas y huesos de un ala. S: hacia donde se abre; C: hacia donde caen las puntas."""
    S = np.array(S, F) / np.linalg.norm(S)
    C = np.array(C, F)
    C = C - S * (C @ S)
    C /= np.linalg.norm(C)
    N = np.cross(S, C)
    if N[2] < 0 and not lejos or N[2] > 0 and lejos:
        N = -N
    raiz = np.array(raiz, F)
    # Aleteo: 0 arriba, .5 abajo. Baja abierta, sube recogida.
    th = np.cos(2 * np.pi * fase)
    sube = (np.sin(2 * np.pi * fase) < 0)
    plie = float(np.clip(.5 * (1 + th), 0, 1)) * (1.0 if sube else .45)
    giro = -np.radians(38 * th - 8)
    eje = np.array([.4, 0, 1 if not lejos else -1], F)
    eje /= np.linalg.norm(eje)
    # Rodrigues: el ala entera gira alrededor del eje (sube y baja).
    K = np.array([[0, -eje[2], eje[1]], [eje[2], 0, -eje[0]], [-eje[1], eje[0], 0]], F)
    Rg = np.eye(3, dtype=F) + np.sin(giro) * K + (1 - np.cos(giro)) * K @ K
    if lejos:
        Rg = Rg.T
    S, C, N = Rg @ S, Rg @ C, Rg @ N

    def en(s, c, n=0.):
        return raiz + S * s + C * c + N * n

    def dir2(ang):
        """Dirección en el plano del ala: 0 = hacia afuera (S), 90° = hacia las puntas (C)."""
        a = np.radians(ang)
        return S * np.cos(a) + C * np.sin(a)

    # Huesos en el plano del ala (s, c): el plegado lleva el codo y la mano hacia atrás.
    a1, a2, a3 = -12 + 18 * plie, 8 - 46 * plie, 18 + 52 * plie
    hombro = np.zeros(2)
    codo = hombro + 12.0 * np.array([np.cos(np.radians(a1)), np.sin(np.radians(a1))])
    muneca = codo + 14.0 * np.array([np.cos(np.radians(a2)), np.sin(np.radians(a2))])
    punta = muneca + 9.5 * np.array([np.cos(np.radians(a3)), np.sin(np.radians(a3))])
    B = lambda v, n=0.: en(v[0], v[1], n)

    pl = Plumaje()
    # Primarias: en la mano, en abanico.
    for i in range(10):
        t = i / 9
        o = muneca + (punta - muneca) * (1 - t * .95)
        ang = a3 + 6 + t * (58 - 26 * plie)
        L = 33 - 11 * t
        pl.pluma(B(o, -.22 * i), dir2(ang), N, L, 2.2 - .3 * t, 0)
    # Secundarias: a lo largo del antebrazo, hacia atrás.
    for i in range(10):
        t = i / 9
        o = muneca + (codo - muneca) * t
        ang = 78 + a2 * .4 + t * 14
        pl.pluma(B(o, -2.2 - .15 * i), dir2(ang), N, 21 - 2.5 * t, 2.3, 1)
    # Terciarias, junto al cuerpo.
    for i in range(4):
        t = i / 3
        o = codo + (hombro - codo) * t * .85
        pl.pluma(B(o, -1.8 - .15 * i), dir2(96 + 10 * t), N, 16 - 3 * t, 2.5, 1)
    # Cobertoras mayores: tapan la raíz de las de vuelo.
    for i in range(13):
        t = i / 12
        o = (muneca + (punta - muneca) * .55) * (1 - t) + hombro * t if t < .99 else hombro
        o = o if t > 0 else muneca + (punta - muneca) * .55
        seg = punta if t < .2 else muneca
        ang = (a3 + 40) * (1 - t) + 90 * t
        pl.pluma(B(o + np.array([0, 1.5]), -.6), dir2(ang), N, 10.5 - 2 * t, 2.1, 2)
    # Cobertoras menores, cerca del borde.
    for i in range(12):
        t = i / 11
        o = muneca * (1 - t) + hombro * t
        pl.pluma(B(o + np.array([.3, .4]), .4), dir2(80 + 10 * t), N, 6.0 - 1.2 * t, 1.9, 3)
    for i in range(4):
        t = i / 3
        o = muneca + (punta - muneca) * t * .7
        pl.pluma(B(o + np.array([0, .4]), .3), dir2(a3 + 30), N, 7.0, 1.7, 3)

    huesos = [B(hombro), B(codo), B(muneca), B(punta)]

    def borde(p):
        return tubo([huesos[0], huesos[1], huesos[2], huesos[3]], [1.7, 1.35, 1.0, .5])(p)

    return pl, borde


def angel(cuadro):
    fase = int(cuadro) / 16
    cerca, borde_c = _ala((-1.5, 0, 3.0), (-.62, .74, .30), (-.55, -.60, .25), fase, False)
    lejos, borde_l = _ala((1.5, 1.5, -3.0), (-.30, .92, -.25), (-.80, -.30, -.10), fase, True)

    def plumas_c(p):
        return cerca.dist(p)

    def plumas_l(p):
        return lejos.dist(p)

    def color(pl, lejano):
        def c(p, n):
            idx, a, b = pl.cual(p)
            tipo = np.array(pl.tipo)[idx]
            base = pinta(p, 0xf4f8ff)
            # Un toque cálido en la raíz y frío en la punta de las de vuelo.
            base = poner(base, (suave(.5, 1, a) * (tipo < 2) * .18).astype(F), 0xb8c4d8)
            base = poner(base, (suave(.35, 0, a) * .25).astype(F), 0xf0dcb0)
            # El cañón de cada pluma.
            can = surco(b, .07) * (a < .97)
            base = poner(base, (can * .55).astype(F), 0xd6c49a)
            var = 1 - .05 * ((idx * 7) % 3)
            return base * var[:, None] * (.86 if lejano else 1)
        return c

    def barbas(pl):
        def f(p):
            idx, a, b = pl.cual(p)
            L = np.array(pl.L)[idx]
            return (.012 * np.sin((a * L + np.abs(b) * 2.2) * 3.2) + .03 * nubes(p, 1.3)) * (np.abs(b) > .08)
        return f

    return [
        (plumas_c, Mat(color(cerca, False), .25, 22, bulto=barbas(cerca), borde=.5, luz=.3)),
        (borde_c, Mat(0xf6f8ff, .2, 18, bulto=lambda p: nubes(p, 3) * .08)),
        (plumas_l, Mat(color(lejos, True), .22, 22, bulto=barbas(lejos), borde=.4, luz=.2)),
        (borde_l, Mat(0xe8e4dc, .2, 18, bulto=lambda p: nubes(p, 3) * .08)),
    ]


# ------------------------------------------------------------------ Guantelete (arma)
# En el marco del brazo que apunta: x hacia donde dispara, origen en la mano.

def guantelete(_):
    nar = 0xe07a2a
    osc = 0x6a3010

    def brazo(p):
        x, y, z = p.T
        r = 1 + .06 * suave(-18, -2, x)
        return cuadrica(np.stack([x, (y - 2.5) / r + 2.5, z / r], 1), (9.6, 6.4, 6.6), 3.0, (-8.6, 2.5, 0))

    def placas(p):
        x = p[:, 0]
        return .25 * (surco(x + 13.5, .35) + surco(x + 4.5, .35))

    def c_brazo(p, n):
        x, y, z = p.T
        c = pinta(p, nar)
        c = c * (1 - .5 * (surco(x + 13.5, .3) + surco(x + 4.5, .3)))[:, None]
        # Franja oscura abajo.
        return poner(c, suave(-1.6, -2.4, y), 0x3a3c44)

    def pantalla_marco(p):
        q = p - np.array([-10.5, 3.8, 6.3], F)
        return caja(q, (3.9, 3.9, .7), 1.0)

    def pantalla(p):
        q = p - np.array([-10.5, 3.8, 6.9], F)
        return caja(q, (3.1, 3.1, .45), .8)

    def c_pant(p, n):
        x, y, z = p.T
        r = np.hypot(x + 10.5, y - 3.8)
        c = pinta(p, 0x0c2a1a)
        anillos = (np.abs(r - 1.2) < .14) | (np.abs(r - 2.5) < .14) | (np.abs(x + 10.5) < .08) | (np.abs(y - 3.8) < .08)
        return poner(c, anillos.astype(F) * .9, 0x58ff8a)

    def puno(p):
        return cuadrica(p, (6.0, 6.2, 5.9), 3.0, (5.8, 2.6, 0))

    def c_puno(p, n):
        x, y, z = p.T
        c = pinta(p, 0xe8862e)
        # Las placas de los dedos.
        dedos = (x > 7.5) & (np.abs(((y - 2.6) / 2.9) % 1 - .5) > .42)
        return c * (1 - .55 * dedos)[:, None]

    def dedos_b(p):
        x, y = p[:, 0], p[:, 1]
        return .3 * (x > 7.5) * (np.abs(((y - 2.6) / 2.9) % 1 - .5) > .4)

    def tachas(p):
        return remaches([(11.6, 2.6 + d, 3.0) for d in (-2.9, 0, 2.9)], .9)(p)

    def muneca(p):
        q = p - np.array([-.6, 2.5, 0], F)
        return toro(q @ rot('z', 90), 6.6, 6.9, 1.1)

    def nucleo_marco(p):
        q = p - np.array([4.4, 3.0, 5.9], F)
        return toro(q @ rot('x', 90), 2.4, 2.4, .6)

    def nucleo(p):
        return elip(p, (2.0, 2.0, 1.0), (4.4, 3.0, 5.7))

    def pistones(p):
        return np.minimum(capsula(p, (-15, 9.0, 1.5), (-5, 9.0, 1.5), 1.1), capsula(p, (-15, 8.6, -2.5), (-5, 8.6, -2.5), 1.0))

    return [
        (brazo, Mat(c_brazo, .55, 50, metal=.3, bulto=placas)),
        (pantalla_marco, Mat(0xcc9a42, .8, 60, metal=.9)),
        (pantalla, Mat(c_pant, .9, 100, luz=.35)),
        (muneca, Mat(0x50545e, .6, 50, metal=.7)),
        (puno, Mat(c_puno, .55, 50, metal=.3, bulto=dedos_b)),
        (tachas, Mat(0xcc9a42, .8, 60, metal=.9)),
        (nucleo_marco, Mat(0xb8c0cc, .7, 60, metal=.9)),
        (nucleo, Mat(0xffe860, .9, 90, luz=.8)),
        (pistones, Mat(0xb8c0cc, .7, 60, metal=.9)),
    ]


MODELOS = {
    'tenis': lambda a: tenis(int(a, 16)),
    'bota': lambda a: bota(int(a, 16)),
    'botacorrea': lambda a: bota(int(a, 16), correas=True),
    'botaluz': lambda a: bota(int(a, 16), correas=True, luz=True),
    'baleta': lambda a: baleta(int(a, 16)),
    'guante': lambda a: guante(int(a, 16)),
    'tecno': lambda a: tecno(int(a, 16)),
    'morral': lambda a: morral(int(a, 16)),
    'tanque': lambda a: tanque(0x56606e),
    'cohete': lambda a: cohete(int(a, 16)),
    'tejido': lambda a: tejido(int(a, 16)),
    'cartera': lambda a: cartera(int(a, 16)),
    'dorada': lambda a: cartera(int(a, 16), dorada=True),
    'corazon': lambda a: corazon(int(a, 16)),
    'espadas': espadas,
    'pergamino': pergamino,
    'angel': angel,
    'guantelete': guantelete,
}

# Caja (izquierda, abajo, derecha, arriba) donde cabe cada tipo, y la escala de la imagen.
CAJAS = {
    'tenis': (-14, -16, 26, 8), 'bota': (-14, -16, 26, 18), 'botacorrea': (-14, -16, 26, 18),
    'botaluz': (-14, -16, 26, 18), 'baleta': (-14, -16, 26, 4), 'guante': (-10, -9, 11, 9),
    'tecno': (-24, -24, 16, 50), 'morral': (-24, -24, 16, 24), 'tanque': (-20, -26, 16, 28), 'cohete': (-22, -22, 16, 30),
    'tejido': (-16, -20, 16, 14), 'cartera': (-16, -14, 16, 14), 'dorada': (-16, -14, 16, 14), 'corazon': (-16, -14, 16, 12),
    'espadas': (-30, -40, 30, 42), 'pergamino': (-34, -34, 30, 30),
    'angel': (-72, -52, 28, 72),
    'guantelete': (-22, -8, 16, 14),
}

# Vista de cada tipo (si no, VISTA).
VISTAS = {}

# Puntos que el juego necesita saber dónde quedan en la imagen (para luces y efectos).
PUNTOS = {
    'luzBota': ((5.0, -9.0, 6.6), 'botaluz'), 'focoTecno': ((-6.6, 46.2, 6.0), 'tecno'), 'mirillaTanque': ((-1.0, .5, 9.0), 'tanque'),
    'radarGuante': ((-10.5, 3.8, 7.4), 'guantelete'), 'nucleoGuante': ((4.4, 3.0, 6.8), 'guantelete'),
    'toberaCerca': ((-1.0, -17.5, 5.5), 'cohete'), 'toberaLejos': ((1.5, -14.5, -6.0), 'cohete'),
}
# Dónde empieza y termina el filo de cada espada (para el destello que lo recorre).
for _i, ((_a, _b), (_c, _d), _z) in enumerate(ESPADAS):
    _u = np.array([_c - _a, _d - _b]) / np.hypot(_c - _a, _d - _b)
    PUNTOS[f'filo{_i}'] = ((_a + _u[0] * 13.5, _b + _u[1] * 13.5, _z), 'espadas')
    PUNTOS[f'punta{_i}'] = ((_c - _u[0] * 3, _d - _u[1] * 3, _z), 'espadas')


# Contorno de cada tipo (si no, el oscuro de siempre): las plumas lo llevan gris y suave.
CONTORNOS = {'angel': (.42, .44, .52)}

# Las capas de luz: sin contorno y con su halo.
LUCES = {'pergamino_1'}


def halo(im, caja_, esc, r=5.0):
    """Le pone a una capa de luz su resplandor: la misma imagen difuminada alrededor."""
    from PIL import ImageFilter
    x, y, w, h = caja_
    m = int(r * esc * 1.6)
    a = np.zeros((im.shape[0] + 2 * m, im.shape[1] + 2 * m, 4), np.float32)
    a[m:-m, m:-m] = im / 255.
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:]
    bl = np.stack([np.asarray(Image.fromarray((pre[..., i] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r * esc * .5)), np.float32) / 255
                   for i in range(4)], 2)
    bl = np.clip(bl * np.array([1.6, 1.6, 1.6, 1.25]), 0, 1)
    sal = pre + bl * (1 - pre[..., 3:])
    rgb = sal[..., :3] / np.maximum(sal[..., 3:], 1e-4)
    out = (np.clip(np.concatenate([rgb, sal[..., 3:]], 2), 0, 1) * 255 + .5).astype(np.uint8)
    return out, (x - m / esc, y + m / esc, w + 2 * m / esc, h + 2 * m / esc)


def uno(arg):
    nombre, esc, ss, carpeta = arg
    t = time.time()
    tipo, _, a = nombre.rpartition('_')
    v = VISTAS.get(tipo, VISTA)
    partes = MODELOS[tipo](a)
    luz = nombre in LUCES
    caja_ = CAJAS[tipo]
    im, (x, y, w, h) = render(partes, giro=v['giro'], alto=v['alto'], atras=0, ladeo=0, caja_=caja_,
                              esc=esc, ss=ss, con_cabeza=False, paso=.7, contorno=None if luz else CONTORNOS.get(tipo, (.10, .07, .07)))
    if luz:
        im, (x, y, w, h) = halo(im, (x, y, w, h), esc)
    Image.fromarray(im).save(f'{carpeta}/{nombre}.webp' if ss > 1 else f'{carpeta}/{nombre}.png',
                             **({'quality': 90, 'method': 6} if ss > 1 else {}))
    print(f'{nombre} {im.shape[1]}x{im.shape[0]} {time.time() - t:.0f}s', flush=True)
    return nombre, x, y, w, h


MUESTRA = ['guantelete_0', 'angel_00', 'angel_04', 'angel_08', 'angel_12', 'espadas_0', 'pergamino_0', 'pergamino_1', 'tecno_8a5a34', 'morral_3c9c50', 'tanque_0', 'cohete_e23a34', 'tejido_c8285a', 'cartera_ff5a9a', 'dorada_e8b030', 'corazon_ff3a6a', 'tenis_2c6ce0', 'bota_e0a828', 'botacorrea_9a6634', 'botaluz_3e5494', 'baleta_d8283a', 'baleta_e8b030', 'tenis_f0f2f6', 'guante_34302e']

if __name__ == '__main__':
    borrador = '-b' in sys.argv
    pide = [a for a in sys.argv[1:] if a != '-b']
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

    def quiere(n):
        return not pide or n.rpartition('_')[0] in pide or n in pide

    if borrador:
        sal = os.path.join(raiz, 'build', 'objetos')
        tareas = [(n, 4, 1, sal) for n in MUESTRA if quiere(n)]
    else:
        sal = os.path.join(raiz, 'assets', 'objetos')
        with open(os.path.join(raiz, 'build', 'objetos', 'lista.txt')) as f:
            lista = [l.strip() for l in f if l.strip()]
        tareas = [(n, 4, 2, sal) for n in lista if quiere(n)]
    os.makedirs(sal, exist_ok=True)
    with Pool(4) as pool:
        res = pool.map(uno, tareas, chunksize=1)
    if borrador:
        from PIL import ImageDraw
        cw, ch = 220, 200
        hoja = Image.new('RGB', (cw * min(4, len(res)), ch * ((len(res) + 3) // 4)), (150, 190, 160))
        for i, (n, x, y, w, h) in enumerate(res):
            ox, oy = (i % 4) * cw + 80, (i // 4) * ch + 110
            im = Image.open(f'{sal}/{n}.png')
            hoja.paste(im, (int(ox + x * 4), int(oy - y * 4)), im)
        hoja.save(os.path.join(sal, 'hoja.png'))
    else:
        arch = os.path.join(raiz, 'lib', 'objetos_datos.dart')
        datos = {}
        if os.path.exists(arch):
            for m in re.finditer(r"'(\w+)': \(([^)]*)\)", open(arch, encoding='utf8').read()):
                if m[1] in lista:
                    datos[m[1]] = tuple(float(v) for v in m[2].split(','))
        datos.update({n: (x, y, w, h) for n, x, y, w, h in res})
        for a in os.listdir(sal):
            if a.endswith('.webp') and a[:-5] not in lista:
                os.remove(os.path.join(sal, a))
        with open(arch, 'w', encoding='utf8', newline='\n') as f:
            f.write('// Generado por tool/objetos.py: no editar a mano.\n\n')
            for n, (pt, tipo) in PUNTOS.items():
                v = VISTAS.get(tipo, VISTA)
                x, y = proyecta(pt, v['giro'], v['alto'])
                f.write(f'const {n} = ({x:.2f}, {y:.2f});\n')
            f.write('\n/// Dónde va cada imagen: izquierda, arriba (y hacia arriba, desde su origen), ancho y alto.\n')
            f.write('const datosObjetos = <String, (double, double, double, double)>{\n')
            for n in sorted(datos):
                f.write(f"  '{n}': ({', '.join(f'{v:.2f}' for v in datos[n])}),\n")
            f.write('};\n')
