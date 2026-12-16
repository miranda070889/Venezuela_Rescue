"""Modela en 3D los cascos, gorras y adornos de la cabeza y los guarda en assets/cascos.

Uso:  python tool/cascos.py            (todos, calidad final)
      python tool/cascos.py gorra      (solo los de un tipo)
      python tool/cascos.py -b gorra   (borrador de uno, en build/cascos)

Los colores de cada uno salen de build/cascos/lista.txt, que escribe test/cascos_test.dart
recorriendo el catálogo. Al agregar un casco nuevo a la tienda: correr esa prueba, luego este
script, y la prueba otra vez. Escribe también lib/cascos_datos.dart (dónde va cada imagen).
"""
import os
import re
import sys
import time
from multiprocessing import Pool

import numpy as np
from PIL import Image

from render3d import *

RX, RZ = 21.6, 23.0  # Medio ancho y medio fondo de un gorro a la altura del borde.


def domo(p, rx=RX, ry=23.5, rz=RZ, base=0.0, o=(0, 0, 0), pl=2.35):
    """Copa: un óvalo algo más lleno que una bola (pl > 2), cortado en el borde."""
    q = p - np.array(o, F)
    a = np.abs(q / np.array([rx, ry, rz], F)) + 1e-5
    s = (a ** pl).sum(1) ** (1 / pl)
    d = (s - 1) * np.linalg.norm(q, axis=1) / np.maximum(s, .05) * .92
    return corte(np.where(s < .2, -8, d), base - p[:, 1], 1.2)


def ang(p):
    """Vuelta alrededor de la cabeza: 0 al frente, positivo hacia la derecha."""
    return np.arctan2(p[:, 0], p[:, 2])


def surco(x, g):
    """1 en la línea x = 0 y 0 lejos: para costuras."""
    return np.exp(-(x / g) ** 2)


def tono(h, f):
    return np.clip(col(h) * f, 0, 1.4)


def pinta(p, h):
    return np.repeat(col(h)[None], len(p), 0)


def poner(c, m, h):
    """Mezcla el color h donde m vale 1."""
    k = col(h) if np.isscalar(h) else h
    return c * (1 - m[:, None]) + k * m[:, None]


def tela(e=2.6, f=.03):
    return lambda p: f * (np.sin(p[:, 0] * e * 2) * np.sin(p[:, 1] * e * 2 + p[:, 2] * e * 2))


def cuero(p):
    return nubes(p, .9) * .22 + nubes(p, 2.6) * .07


def visera(p, ancho=19, sale=17, cae=.13, comba=.024, z0=9, y0=1.2, g=.75, frente=.0):
    """Visera curva: una lámina doblada que sale del borde de la copa."""
    x, y, z = p.T
    dz = np.maximum(z - z0, 0)
    f = y0 - comba * x * x * suave(z0 - 3, z0 + 17, z) - cae * dz - frente * dz * dz
    # Planta: media elipse.
    k = np.hypot(x / ancho, (z - z0) / (sale + RZ - z0))
    planta = (k - 1) * min(ancho, sale + RZ - z0) * .8
    d = np.maximum(np.abs(y - f) * .85 - g, planta)
    d = np.maximum(d, z0 - 2 - z)
    return d * .8


def borde_visera(p, ancho=19, sale=17, z0=9):
    k = np.hypot(p[:, 0] / ancho, (p[:, 2] - z0) / (sale + RZ - z0))
    return (1 - k) * ancho


# ------------------------------------------------------------------ Gorras
def gorra(k1, k2, tricolor=False):
    def copa(p):
        d = domo(p, ry=22.5)
        a = ang(p)
        s = np.abs((a / (np.pi / 3) + .5) % 1 - .5) * np.pi / 3 * np.hypot(p[:, 0], p[:, 2])
        return d + .38 * surco(s, .5)

    def c_copa(p, n):
        x, y, z = p.T
        a = ang(p)
        r = np.hypot(x, z)
        s = np.abs((a / (np.pi / 3) + .5) % 1 - .5) * np.pi / 3 * r
        if tricolor:
            c = pinta(p, 0xd8202c)
            c = poner(c, suave(6.6, 7.1, y), 0x1c3fa8)
            c = poner(c, suave(14.2, 14.7, y), 0xffcf20)
            for i in range(8):
                g = np.radians(-38 + i * 76 / 7)
                cx, cy = 13.2 * np.sin(g), 4.1 + 8.6 * np.cos(g) - .9
                c = poner(c, ((estrella2(x - cx, y - cy, 1.75) < 0) & (z > 0)).astype(F), 0xffffff)
        else:
            c = pinta(p, k1)
            if k2 is not None:
                # La V bordada al frente.
                yv = y - 5.4
                medio = np.abs(np.abs(x) - yv * .52 - .4) - 1.75
                v = np.maximum(medio, np.maximum(-yv, yv - 10.2))
                c = poner(c, ((v < .7) & (z > 0)).astype(F), k1 if k2 == 0xffffff else 0xffffff)
                c = poner(c, ((v < 0) & (z > 0)).astype(F), k2)
        # Pespuntes a los dos lados de cada costura.
        pts = surco(s - 1.3, .22) * (np.sin(y * 5.2) > -.2)
        c = c * (1 + .35 * pts[:, None]) * (1 - .35 * surco(s, .45)[:, None])
        # Banda del borde.
        return c * (1 - .22 * surco(y - 2.4, .25)[:, None])

    vis = 0xd8202c if tricolor else k1

    def c_vis(p, n):
        b = borde_visera(p)
        c = pinta(p, vis) * .86
        for o in (1.6, 3.4, 5.2):
            c = c * (1 + .30 * surco(b - o, .2)[:, None] * (np.sin(ang(p) * 95) > -.2)[:, None])
        return np.where((n[:, 1] < -.2)[:, None], c * .55, c)

    return [
        (copa, Mat(c_copa, .10, 14, bulto=tela())),
        (lambda p: elip(p, (2.1, 1.3, 2.1), (0, 22.6, 0)), Mat(vis, .15, 18)),
        (visera, Mat(c_vis, .14, 16, bulto=tela())),
    ]


def policia(k1, k2):
    def copa(p):
        # Plato ancho, más alto adelante.
        q = p.copy()
        q[:, 1] -= 6.5 + q[:, 2] * .17
        x, y, z = q.T
        u = np.clip(y / 11, 0, 1)
        r = 1 + .24 * np.sin(u * np.pi * .62)
        d = radial(q, RX, RZ) - (r - 1) * RX
        techo = y - 11 + .012 * (x * x + z * z) * .6
        return corte(corte(d * .8, techo * .9, 3.2), -y - 1, .5)

    def c_copa(p, n):
        y = p[:, 1] - 6.5 - p[:, 2] * .17
        c = pinta(p, k1)
        return c * (1 - .4 * surco(y - 8.6, .3)[:, None])

    def banda(p):
        return np.maximum(radial(p, RX + .4, RZ + .4), np.abs(p[:, 1] - 3.6) - 4.0) - .2

    def c_banda(p, n):
        # Cuadritos discretos, como en las gorras de policía.
        a = ang(p) * 23
        m = ((np.floor(a / 1.9) + np.floor((p[:, 1] - 3.6) / 1.9)) % 2 == 0) & (np.abs(p[:, 1] - 3.6) < 1.9)
        return poner(pinta(p, 0x10141c), m.astype(F), 0xd8dce4)

    def cordon(p):
        q = p - np.array([0, 1.4, 0], F)
        q[:, 1] -= np.maximum(q[:, 2] - 8, 0) * .02
        tr = .18 * np.sin(ang(p) * 60 + q[:, 1] * 3)
        return np.maximum(toro(q, RX + .9, RZ + .9, .85 + tr), -p[:, 2] + 3) * .8

    def placa(p):
        q = p - np.array([0, 12.8, 24.4], F)
        q = q @ rot('x', 12)
        d = estrella2(q[:, 0], q[:, 1], 6.2, 6, .62)
        return np.maximum(d, np.abs(q[:, 2]) - 1.2 + np.hypot(q[:, 0], q[:, 1]) * .09) * .8

    return [
        (copa, Mat(c_copa, .12, 16, bulto=tela())),
        (banda, Mat(c_banda, .2, 20)),
        (lambda p: visera(p, 19, 9.5, .40, .022, y0=1.0, g=.6), Mat(0x0c0f15, .95, 90)),
        (cordon, Mat(0xf0b830, .6, 40, metal=.85)),
        (lambda p: np.minimum(esfera(p, 1.5, (-21.6, 2.2, 5)), esfera(p, 1.5, (21.6, 2.2, 5))), Mat(0xffd24a, .7, 50, metal=.9)),
        (placa, Mat(0xffc93a, .7, 50, metal=.9)),
        (lambda p: elip(p, (2.1, 2.1, 1.2), (0, 12.8, 25.8)), Mat(0x2a6ad8, .9, 80)),
    ]


def bombero(k1, k2):
    def copa(p):
        d = domo(p, ry=23, rx=21, rz=23.5)
        a = ang(p)
        s = np.abs((a / (np.pi / 4) + .5) % 1 - .5) * np.pi / 4 * np.hypot(p[:, 0], p[:, 2])
        return d - .75 * surco(s, 1.1) * suave(1, 6, p[:, 1])

    def ala(p):
        # Corta adelante, larga y caída atrás.
        x, y, z = p.T
        q = p - np.array([0, 0, -4], F)
        f = 1.0 - .006 * x * x - np.where(z < -15, (z + 15) ** 2 * .035, 0) - np.maximum(z - 18, 0) * .12
        d = np.maximum(np.abs(y - f) * .85 - .8, radial(q, 28.5, 34.5))
        return mezcla(d, toro(np.stack([x, y - f, z + 4], 1), 28.5, 34.5, 1.15), .8) * .75

    def cresta(p):
        x, y, z = p.T
        d = np.maximum(np.abs(x) - .9, np.abs(np.hypot(y / 23, z / 23.5) - 1) * 23 - 2.6)
        return np.maximum(d, 9 - y) - .5

    def escudo(p):
        q = p - np.array([0, 12.4, 23.4], F)
        q = q @ rot('x', 17)
        x, y, z = q.T
        w = 6.6 * np.where(y > 0, 1, np.sqrt(np.clip(1 - (y / 9.2) ** 2, 0, 1)))
        d = np.maximum(np.abs(x) - w, np.maximum(y - 6.5, -y - 9.2))
        return np.maximum(d * .7, np.abs(z + x * x * .03) - .9) - .2

    def c_escudo(p, n):
        q = (p - np.array([0, 12.4, 23.4], F)) @ rot('x', 17)
        x, y, _ = q.T
        # Franja y hachas cruzadas en relieve de color.
        c = pinta(p, 0xffcf40)
        w = 6.6 * np.where(y > 0, 1, np.sqrt(np.clip(1 - (y / 9.2) ** 2, 0, 1)))
        c = poner(c, ((w - np.abs(x) < 1.1) | (y > 5.3)).astype(F), 0x9a5a10)
        for s in (-1, 1):
            c = poner(c, ((np.abs(x * .78 + s * (y + .4) * .62) < .62) & (np.hypot(x, y + .4) < 4.6)).astype(F), 0xb01c18)
        return poner(c, (np.hypot(x, y + .4) < 1.5).astype(F), 0xb01c18)

    return [
        (copa, Mat(k1, .85, 60)),
        (ala, Mat(k1, .85, 60)),
        (cresta, Mat(k1, .85, 60)),
        (escudo, Mat(c_escudo, .6, 40, metal=.45)),
        (lambda p: np.minimum(*(esfera(p, 1.3, (s * 5.2, 17.2, 22.2)) for s in (-1, 1))), Mat(0xd8dce4, .7, 50, metal=.9)),
    ]


def obra(k1, k2):
    def copa(p):
        x, y, z = p.T
        d = domo(p, rx=21.8, ry=22.5, rz=24, pl=2.2)
        # Tres nervios de adelante hacia atrás.
        for o, h in ((0, 1.5), (-7.5, .9), (7.5, .9)):
            b = suave(2.6, 1.4, np.abs(x - o)) * h
            d = d - b * suave(5, 11, y)
        return d * .85

    def borde(p):
        return toro(p, 22.4, 24.6, 1.1, (0, .6, 0), 1.2)

    def c_vis(p, n):
        return np.where((n[:, 1] < -.2)[:, None], pinta(p, k1) * .5, pinta(p, k1))

    def ranuras(p):
        d = None
        for s in (-1, 1):
            e = capsula(p, (s * 21.2, 6, -2), (s * 21.2, 6, 5), 1.1)
            d = e if d is None else np.minimum(d, e)
        return d

    def linterna(p):
        q = p - np.array([0, 8.4, 24], F)
        q = q @ rot('x', 8)
        return np.maximum(np.hypot(q[:, 0], q[:, 1]) - 4.3, np.abs(q[:, 2] - 1) - 2.6) - .4

    def lente(p):
        return elip((p - np.array([0, 8.4, 24], F)) @ rot('x', 8), (3.5, 3.5, 1.4), (0, 0, 3.8))

    return [
        (copa, Mat(k1, .9, 75)),
        (lambda p: mezcla(borde(p), visera(p, 20, 10, .16, .012, y0=.8, g=.8), 1.6), Mat(c_vis, .9, 75)),
        (ranuras, Mat(0x30343c, .3, 20)),
        (lambda p: np.maximum(np.abs(p[:, 1] - 6.2) - 1.3, domo(p, 22.4, 23.1, 24.6, pl=2.2)), Mat(0x2a2e36, .2, 20)),
        (linterna, Mat(0x3a3e48, .6, 40, metal=.5)),
        (lente, Mat(0xfff4c0, .9, 80, luz=.75)),
    ]


def militar(k1, k2):
    def copa(p):
        # Baja sobre las orejas y la nuca.
        x, y, z = p.T
        baja = -7.5 * suave(6, -8, z)
        d = domo(p, rx=22.6, ry=23, rz=25, base=-12, pl=2.25)
        d = corte(d, baja - y, 1)
        return (d - .35 * nubes(p, .35)) * .9

    def camo(p, n):
        a, b = nubes(p, .13), nubes(p + 40, .15)
        c = pinta(p, k1)
        c = poner(c, suave(.51, .525, a), 0x2c3818)
        c = poner(c, suave(.55, .565, b), 0x98a060)
        return poner(c, suave(.585, .60, nubes(p + 90, .16)), 0x5a4028)

    def labio(p):
        x, y, z = p.T
        baja = -7.5 * suave(6, -8, z)
        q = p.copy()
        q[:, 1] -= baja
        return toro(q, 22.9, 25.3, .95) * .75

    def banda(p):
        d = domo(p, 23.2, 23.6, 25.6, base=-12, pl=2.25)
        return np.maximum(d, np.abs(p[:, 1] - 4.6) - 1.25) * .9

    def c_banda(p, n):
        s = (ang(p) * 24) % 7
        return pinta(p, 0x4a5230) * (1 - .45 * (surco(s - 1, .3) + surco(s - 5, .3)))[:, None]

    return [
        (copa, Mat(camo, .08, 12, bulto=lambda p: tela(3)(p) + nubes(p, .7) * .5)),
        (labio, Mat(Pinta(k1, .6), .15, 16)),
        (banda, Mat(c_banda, .1, 12)),
        (lambda p: np.minimum(*(capsula(p, (s * 21.6, -4, 4), (s * 15.5, -32, 11), .8) for s in (-1, 1))), Mat(0x3a3a24, .1, 12)),
    ]


class Pinta:
    """Color h oscurecido o aclarado."""

    def __init__(self, h, f):
        self.h, self.f = h, f

    def __call__(self, p, n):
        return pinta(p, self.h) * self.f


def cirujano(k1, k2):
    def copa(p):
        x, y, z = p.T
        # Tela recogida: pliegues que salen de la banda.
        pl = np.sin(ang(p) * 22 + nubes(p, .12) * 4) * .26 * suave(18, 5, y)
        return (domo(p, rx=22.2, ry=21.5, rz=24, pl=2.3) + pl - nubes(p, .10) * 1.2) * .75

    def banda(p):
        return np.maximum(radial(p, RX + .9, RZ + .9), np.abs(p[:, 1] - 2.6) - 2.6) - .4

    def c_copa(p, n):
        return pinta(p, k1)

    def nudo(p):
        d = elip(p, (2.6, 2.2, 2), (-18.5, 2.4, -14.5))
        for b, c in (((-25, 1, -17), (-27, -8, -16)), ((-23, -1, -18), (-22, -12, -17))):
            d = mezcla(d, cuerno(p, (-18.5, 2.4, -14.5), b, c, 1.3, 1.0, 6), .6)
        return d

    return [
        (copa, Mat(c_copa, .05, 10, bulto=tela(3))),
        (banda, Mat(k2, .07, 10, bulto=tela(3))),
        (nudo, Mat(k2, .07, 10)),
    ]


# ------------------------------------------------------------------ Sombreros
def llanero(k1, k2):
    def forma(p):
        return .0155 * np.maximum(np.abs(p[:, 0]) - 20, 0) ** 1.9 - .018 * np.maximum(np.abs(p[:, 2]) - 22, 0) ** 1.8 + .6

    def ala(p):
        f = forma(p)
        k = radial(p, 41, 37)
        d = np.maximum(np.abs(p[:, 1] - f) * .8 - .75, k)
        q = np.stack([p[:, 0], p[:, 1] - f, p[:, 2]], 1)
        return mezcla(d, toro(q, 41, 37, 1.1), .6) * .62

    def copa(p):
        x, y, z = p.T
        u = np.clip(y / 24, 0, 1)
        r = 1 - .16 * u
        # Pellizcos al frente y hendidura arriba.
        pel = 3.4 * np.exp(-((np.abs(x) - 11) / 5) ** 2 - ((z - 17) / 8) ** 2) * suave(8, 18, y)
        d = radial(p, RX - .6, RZ - .6) + (1 - r) * RX + pel
        techo = y - 24.5 + 5.4 * np.exp(-(x / 5.5) ** 2) * (1 - .25 * suave(6, 20, z)) + .010 * z * z + .012 * x * x
        return corte(corte(d * .85, techo * .75, 4), -y, .5) * .85

    def cinta_(p):
        return np.maximum(radial(p, RX + .15, RZ + .15) + p[:, 1] * .05, np.abs(p[:, 1] - 3.9) - 2.3) - .25

    def paja(p):
        a = ang(p) * 60
        r = np.hypot(p[:, 0], p[:, 2])
        return .10 * np.sin(a) * np.sin(r * 2.6 + np.round(a / np.pi) * np.pi) + .05 * np.sin(p[:, 1] * 5)

    def c_ala(p, n):
        c = pinta(p, k1) * (.92 + .16 * nubes(p, .5))[:, None]
        e = -radial(p, 41, 37)
        c = c * (1 - .3 * surco(e - 2.2, .25))[:, None]
        return np.where((n[:, 1] < -.15)[:, None], c * .62, c)

    def hebilla(p):
        q = p - np.array([-20.2, 3.9, 9.6], F)
        q = q @ rot('y', 64)
        m = np.maximum(np.abs(q[:, 0]) - 2.4, np.abs(q[:, 1]) - 2.5)
        return np.maximum(np.maximum(m, -(m + 1.1)), np.abs(q[:, 2]) - .7) - .25

    return [
        (copa, Mat(lambda p, n: pinta(p, k1) * (.92 + .16 * nubes(p, .5))[:, None], .08, 12, bulto=paja)),
        (ala, Mat(c_ala, .08, 12, bulto=paja)),
        (cinta_, Mat(k2, .25, 22, bulto=cuero)),
        (hebilla, Mat(0xf0c040, .7, 50, metal=.9)),
    ]


def kasa(k1, k2):
    def cono(p):
        r = np.hypot(p[:, 0], p[:, 2])
        f = 25.5 - r * .62 - 6 * np.exp(-r / 7) + .0035 * r * r
        d = np.maximum((np.abs(p[:, 1] - f + .6) - .9) * .8, r - 42)
        q = np.stack([p[:, 0], p[:, 1] - f + .6, p[:, 2]], 1)
        return mezcla(d, toro(q, 41.6, 41.6, 1.25), .5) * .8

    def tejido(p):
        a = ang(p) * 46
        r = np.hypot(p[:, 0], p[:, 2])
        return .16 * np.sin(a) * np.sin(r * 2.0 + np.round(a / np.pi) * np.pi)

    def c(p, n):
        r = np.hypot(p[:, 0], p[:, 2])
        v = pinta(p, k1) * (.82 + .34 * nubes(p, .6))[:, None]
        # Aros de la trama y el ruedo rojo.
        v = v * (1 - .22 * surco((r % 9) - 4.5, .35))[:, None]
        v = poner(v, suave(39.3, 39.6, r), k2)
        return np.where((n[:, 1] < -.1)[:, None], v * .55, v)

    return [
        (cono, Mat(c, .10, 14, bulto=tejido)),
        (lambda p: elip(p, (2.6, 2.4, 2.6), (0, 20.2, 0)), Mat(k2, .3, 24)),
        (lambda p: capsula(p, (-19.5, 8, 3), (-12.5, -32.5, 11), .75), Mat(k2, .15, 16)),
    ]


def pamela(k1, k2):
    def forma(p):
        a = ang(p)
        r = np.hypot(p[:, 0], p[:, 2])
        e = np.maximum(r - 22, 0)
        return .8 - .10 * e - .004 * e * e + np.sin(a * 5 + .8) * e * .075 + np.sin(a * 3 - 1) * e * .04

    def ala(p):
        f = forma(p)
        d = np.maximum(np.abs(p[:, 1] - f) * .8 - .6, radial(p, 44, 42))
        q = np.stack([p[:, 0], p[:, 1] - f, p[:, 2]], 1)
        return mezcla(d, toro(q, 44, 42, 1.0), .5) * .65

    def copa(p):
        return domo(p, 21.6, 21, 23, pl=2.5)

    def paja(p):
        return .13 * np.sin(np.hypot(p[:, 0], p[:, 2]) * 4.2 - p[:, 1] * 3.4)

    def c(p, n):
        r = np.hypot(p[:, 0], p[:, 2])
        v = pinta(p, k1) * (.93 + .14 * nubes(p, .5))[:, None]
        return np.where((n[:, 1] < -.1)[:, None], v * .62, v)

    def cinta_(p):
        return np.maximum(domo(p, 22.3, 21.7, 23.7, pl=2.5), np.abs(p[:, 1] - 4) - 2.8) * .9

    fl = flor_en((-14.5, 5.4, 19.6), -36, 8, 8.6, k2, 0xffd24a, 5)
    return [
        (copa, Mat(c, .08, 12, bulto=paja)),
        (ala, Mat(c, .08, 12, bulto=paja)),
        (cinta_, Mat(k2, .35, 26, bulto=lambda p: .12 * np.sin(p[:, 1] * 3))),
        *fl,
    ]


def turbante(k1, k2):
    def coord(p):
        # Vueltas de tela que cruzan al frente: cada lado sube hacia el otro.
        s = np.sign(p[:, 0] + 1e-4)
        a = np.abs(ang(p))
        return p[:, 1] * .95 + 5.2 * np.cos(a * .9) - np.where(a > 2.2, (a - 2.2) * 3, 0), s

    def copa(p):
        x, y, z = p.T
        u, s = coord(p)
        u = u + np.where(s > 0, 0, 2.1)
        v = (u / 4.2) % 1
        pl = np.sqrt(np.clip(1 - (2 * v - 1) ** 2, 0, 1)) * 1.35
        arr = .16 * np.sin(ang(p) * 16 + u * 2.2)
        yy = p - np.array([0, 10, -.5], F)
        d = elip(yy, (26.2, 18.5, 27))
        d = corte(d, -1.2 - y, 2)
        return (d - pl + .7 + arr) * .7

    def c(p, n):
        u, s = coord(p)
        u = u + np.where(s > 0, 0, 2.1)
        v = (u / 4.2) % 1
        f = .62 + .42 * np.sqrt(np.clip(1 - (2 * v - 1) ** 2, 0, 1))
        return pinta(p, k1) * f[:, None]

    def joya(p):
        q = (p - np.array([0, 14.5, 28.4], F)) @ rot('x', 10)
        m = np.abs(q[:, 0]) * .83 + np.abs(q[:, 1]) * .56
        return np.maximum((m + np.abs(q[:, 2]) * 1.25) - 3.3, np.abs(q[:, 2]) - 2) * .7

    def engaste(p):
        q = (p - np.array([0, 14.5, 27.7], F)) @ rot('x', 10)
        m = np.abs(q[:, 0]) * .83 + np.abs(q[:, 1]) * .56
        return np.maximum(m - 4.2, np.abs(q[:, 2]) - 1) * .8 - .3

    def pluma(p):
        q = p - np.array([0, 18, 26.5], F)
        x, y, z = q.T
        h = np.clip(y / 23, 0, 1)
        zc = -3.5 * h + 9 * h * h * -1
        w = 4.6 * np.sin(np.clip(h * .93 + .05, 0, 1) * np.pi) ** .7
        bar = .35 * np.abs(np.sin((y - np.abs(x) * .9) * 2.4))
        xc = 2.6 * np.sin(h * 2.6)
        d = np.maximum(np.abs(x - xc) - w + bar, np.maximum(-y, y - 23))
        return np.maximum(d * .5, np.abs(z - zc + (x - xc) ** 2 * .04) * .7 - .45)

    def c_pluma(p, n):
        h = np.clip((p[:, 1] - 18) / 23, 0, 1)
        xc = 2.6 * np.sin(h * 2.6)
        c = pinta(p, 0xfaf6ea)
        c = poner(c, suave(.45, 1, h) * .75, k2)
        return poner(c, surco(p[:, 0] - xc, .35), 0xb09050)

    return [
        (copa, Mat(c, .10, 14, bulto=tela(2.4, .04))),
        (pluma, Mat(c_pluma, .1, 12)),
        (engaste, Mat(0xf0b830, .7, 50, metal=.9)),
        (joya, Mat(k2, 1.0, 110, metal=.25)),
    ]


# ------------------------------------------------------------------ Cascos de guerra
def golpeado(p):
    return nubes(p, .32) * 1.1 + nubes(p, 1.2) * .06


def vikingo(k1, k2):
    def copa(p):
        return domo(p, ry=24.5, pl=2.1)

    def banda(p):
        return np.maximum(radial(p, RX + .9, RZ + .9), np.abs(p[:, 1] - 2.6) - 2.9) - .35

    def aros(p):
        d = domo(p, RX + .9, 25.4, RZ + .9, pl=2.1)
        x, y, z = p.T
        return np.maximum(d, np.minimum(np.abs(x) - 2.3, np.abs(z) - 2.3)) * .9

    def nasal(p):
        q = (p - np.array([0, -1.2, 24.2], F)) @ rot('x', 6)
        x, y, z = q.T
        return np.maximum(np.maximum(np.abs(x) - 1.9 - .16 * np.abs(y), np.abs(y) - 5.2), np.abs(z) - .8) - .3

    def remaches(p):
        d = None
        for g in np.arange(-165, 180, 22.5):
            a = np.radians(g)
            e = esfera(p, 1.05, ((RX + 1.5) * np.sin(a), 2.6, (RZ + 1.5) * np.cos(a)))
            d = e if d is None else np.minimum(d, e)
        for y in (9, 14.5, 19.5):
            z = (RZ + 1.2) * np.sqrt(max(0, 1 - (y / 25.4) ** 2.1))
            d = np.minimum(d, esfera(p, .85, (0, y, z)))
        return d

    def cuernos(p):
        d = None
        for s in (-1, 1):
            e = cuerno(p, (s * 20, 8, 0), (s * 41, 8, 1), (s * 36, 34, 5), 5.4, .5, 14)
            d = e if d is None else np.minimum(d, e)
        # Anillos del crecimiento.
        return (d - .16 * np.sin(p[:, 1] * 1.9 + np.abs(p[:, 0]) * .9)) * .85

    def c_cuernos(p, n):
        u = suave(14, 33, p[:, 1])
        c = pinta(p, 0xf2e4c0) * (.88 + .2 * nubes(p * np.array([1, .3, 1], F), 1.2))[:, None]
        return poner(c, u * .85, 0x4a3420)

    def bases(p):
        d = None
        for s in (-1, 1):
            e = capsula(p, (s * 20, 8, 0), (s * 24.4, 8.4, .2), 6.5, 6.0)
            d = e if d is None else np.minimum(d, e)
        return d

    return [
        (copa, Mat(k1, .6, 40, metal=.8, bulto=golpeado)),
        (aros, Mat(k2, .6, 40, metal=.85)),
        (banda, Mat(k2, .6, 40, metal=.85, bulto=lambda p: .25 * np.sin(ang(p) * 46) * surco(p[:, 1] - 2.6, 1.6))),
        (nasal, Mat(k2, .6, 40, metal=.85)),
        (remaches, Mat(0xe8d8b0, .7, 60, metal=.85)),
        (bases, Mat(k2, .6, 40, metal=.85)),
        (cuernos, Mat(c_cuernos, .35, 28)),
    ]


def kabuto(k1, k2):
    def copa(p):
        a = ang(p)
        s = np.abs((a / (np.pi / 8) + .5) % 1 - .5) * np.pi / 8 * np.hypot(p[:, 0], p[:, 2])
        return domo(p, ry=24, pl=2.1) - .7 * surco(s, .55) * suave(23.5, 17, p[:, 1])

    def c_copa(p, n):
        a = ang(p)
        s = np.abs((a / (np.pi / 8) + .5) % 1 - .5) * np.pi / 8 * np.hypot(p[:, 0], p[:, 2])
        return poner(pinta(p, k1), surco(s, .5) * suave(23, 17, p[:, 1]), k2)

    def faldon(p):
        # Cubrenuca de láminas que se abre hacia afuera, abierto adelante.
        x, y, z = p.T
        d = None
        for i in range(4):
            y0 = 1.2 - i * 4.1
            r = 2.2 + i * 2.5
            u = np.clip((y0 - y) / 5, 0, 1)
            e = np.maximum(np.abs(radial(p, RX + r, RZ + r) - u * 1.9) - .55, np.abs(y - y0 + 2.3) - 2.5)
            d = e if d is None else np.minimum(d, e)
        fr = np.degrees(np.abs(ang(p)))
        return np.maximum(d, (62 - fr) * .4) * .75

    def c_faldon(p, n):
        y = (1.2 - p[:, 1]) % 4.1
        c = pinta(p, k1)
        c = poner(c, (surco(y - .5, .4) > .4).astype(F), k2)
        # Cordones que unen las láminas.
        m = (np.abs((ang(p) * 13) % 1.5 - .75) < .28) & (y > 1.3)
        return poner(c, m.astype(F), 0xd83028 if k1 != 0xa01c24 else 0xf0e8d0)

    def alas(p):
        d = None
        for s in (-1, 1):
            q = p - np.array([s * 24.4, 1.6, 12], F)
            q = q @ rot('y', s * 66)
            e = np.maximum(np.maximum(np.abs(q[:, 0]) - 3.4 - q[:, 1] * .12, np.abs(q[:, 1]) - 4.2), np.abs(q[:, 2] - .04 * q[:, 0] ** 2) - .7) - .5
            d = e if d is None else np.minimum(d, e)
        return d * .85

    def cresta(p):
        # Los dos cuernos planos dorados (kuwagata).
        d = None
        for s in (-1, 1):
            pts = curva((s * 1.5, 10, 25), (s * 19, 12, 26), (s * 15.5, 37, 20), 22)
            w = np.interp(np.linspace(0, 1, 22), [0, .35, .8, 1], [2.0, 2.8, 2.6, .3])
            for i in range(21):
                q = p.copy()
                a, b = pts[i], pts[i + 1]
                dd = b - a
                h = np.clip(((q - a) @ dd) / (dd @ dd), 0, 1)
                v = q - a - h[:, None] * dd
                ww = w[i] + (w[i + 1] - w[i]) * h
                # Chato: ancho en x-y y delgado en z.
                e = np.sqrt(v[:, 0] ** 2 + v[:, 1] ** 2 + (v[:, 2] * 3.2) ** 2) - ww
                e = np.where(e > 0, np.maximum(e * .36, np.linalg.norm(v, axis=1) - ww), e * .36)
                d = e if d is None else np.minimum(d, e)
        return d

    return [
        (copa, Mat(c_copa, .75, 55, metal=.25)),
        (faldon, Mat(c_faldon, .6, 45)),
        (lambda p: visera(p, 19.5, 7, .30, .016, y0=1.4, g=.8), Mat(Pinta(k1, .8), .7, 50, metal=.2)),
        (alas, Mat(lambda p, n: pinta(p, k1), .6, 45)),
        (lambda p: alas(p) + .55 + 0 * p[:, 0], Mat(k2, .6, 40, metal=.8)),
        (cresta, Mat(k2, .7, 50, metal=.9)),
        (lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 10) - 4.2, np.abs(p[:, 2] - 25.2) - 1), Mat(k2, .7, 50, metal=.9)),
        (lambda p: elip(p, (2.9, 2.9, 1.8), (0, 10, 26.2)), Mat(0xd8202c, 1, 90)),
        (lambda p: np.minimum(elip(p, (3.4, 1.2, 3.4), (0, 24, 0)), elip(p, (1.8, 2.4, 1.8), (0, 25, 0))), Mat(k2, .7, 50, metal=.9)),
    ]


def caballero(k1, k2):
    def copa(p):
        x, y, z = p.T
        d = domo(p, ry=25.5, rz=24, pl=2.1)
        # Arista del centro.
        return d - .9 * surco(x, 1.1) * suave(4, 14, y)

    def lados(p):
        # Placas que bajan por las orejas hasta la mandíbula, y la nuca.
        x, y, z = p.T
        base = np.where(z > -2, -30 + np.maximum(z - 2, 0) * .9, -20.)
        d = np.abs(radial(p, RX + .2 - .0, RZ + .4) - y * .12) - .8
        d = np.maximum(d, np.maximum(y - 3, base - y))
        fr = np.degrees(np.abs(ang(p)))
        return np.maximum(d, (58 - y * .55 - fr) * .36) * .8

    def vis(p):
        # La visera, levantada sobre la frente.
        q = p @ rot('x', -30).T
        q = q - np.array([0, 2.0, 0], F)
        x, y, z = q.T
        pico = 4.5 * np.exp(-(x / 9) ** 2) * suave(-7, 3, y) * suave(11, 3, y)
        d = np.abs(elip(q, (RX + 2.0, 24, RZ + 2.4)) - pico * .55) - .75
        d = np.maximum(d, np.maximum(np.abs(y - 1.5) - 7, 2 - z))
        # Ranuras para ver y agujeros para respirar.
        ran = np.maximum(np.abs(y - 4.2) - .8, np.abs(np.abs(x) - 8.6) - 5.6)
        d = np.maximum(d, -ran)
        for xx in (4, 7.4, 10.8):
            for yy in (-.6, -3.2):
                d = np.maximum(d, .75 - np.hypot(np.abs(x) - xx, y - yy))
        return d * .7

    def pernos(p):
        return np.minimum(*(elip(p, (1.6, 3.3, 3.3), (s * 23.4, 3.6, 2.5)) for s in (-1, 1)))

    def ribete(p):
        return np.maximum(toro(p, RX + .8, RZ + 1.2, .9, (0, .6, 0), 1.5), 0 - p[:, 2])

    def penacho(p):
        # Plumas que nacen arriba y caen hacia atrás.
        d = None
        for i, (ax, ab) in enumerate(((0, 0), (-3.2, -3), (3.2, -3), (0, -6))):
            e = cuerno(p, (ax * .3, 24 + ab * .2, 2 - i * .5), (ax * 1.2, 43 + ab, -10), (ax * 1.6, 19 + ab * 1.6, -38), 2.4, 4.6 - i * .4, 12)
            d = e if d is None else mezcla(d, e, 1.2)
        r = np.hypot(p[:, 1] - 8, p[:, 2] + 8)
        a = np.arctan2(p[:, 1] - 8, p[:, 2] + 8)
        return (d - .5 * np.sin(r * 2.3 + a * 9) - .35 * np.sin(p[:, 0] * 3 + a * 14)) * .6

    def c_pen(p, n):
        a = np.arctan2(p[:, 1] - 8, p[:, 2] + 8)
        r = np.hypot(p[:, 1] - 8, p[:, 2] + 8)
        return pinta(p, k2) * (.8 + .32 * np.sin(r * 2.3 + a * 9))[:, None]

    return [
        (copa, Mat(k1, .6, 45, metal=.85, bulto=lambda p: nubes(p, .25) * .5)),
        (lados, Mat(k1, .6, 45, metal=.85, bulto=lambda p: nubes(p, .25) * .5)),
        (vis, Mat(k1, .6, 45, metal=.85)),
        (ribete, Mat(0xe8b840, .6, 45, metal=.9)),
        (pernos, Mat(0xe8b840, .6, 45, metal=.9)),
        (lambda p: capsula(p, (0, 23, 3), (0, 27.5, 1), 2.9, 2.3), Mat(0xe8b840, .6, 45, metal=.9)),
        (penacho, Mat(c_pen, .12, 14)),
    ]


# ------------------------------------------------------------------ Aviador y gafas
def gafas(correa, laton, y=9.5, r=6.7, sep=8.3, rx=22.4, rz=24.0, incl=20):
    """Gafas de aviador sobre la frente, con su correa de cuero alrededor."""
    def local(p, s):
        # Cada lente mira un poco hacia su lado y hacia arriba.
        o = np.array([s * sep, y, rz - 1.2], F)
        return (p - o) @ (rot('y', s * 17) @ rot('x', -incl))

    def dos(f):
        return lambda p: np.minimum(f(local(p, -1)), f(local(p, 1)))

    def copa(q):
        k = np.hypot(q[:, 0], q[:, 1])
        return np.maximum(k - r - .5 + q[:, 2] * .12, np.abs(q[:, 2] - .4) - 2.4) - .4

    def aro(q):
        k = np.hypot(q[:, 0], q[:, 1])
        return np.hypot(k - r + .25, (q[:, 2] - 3.2) * .9) - 1.25

    def vidrio(q):
        return elip(q, (r - .6, r - .6, 1.9), (0, 0, 2.9))

    def torn(q):
        d = None
        for g in (45, 135, 225, 315):
            a = np.radians(g)
            e = esfera(q, .55, (r * np.sin(a) * .97, r * np.cos(a) * .97, 4.4))
            d = e if d is None else np.minimum(d, e)
        return d

    def c_vid(p, n):
        # Vidrio verde azulado: más claro abajo, con una franja de reflejo.
        q = np.where((p[:, 0] < 0)[:, None], local(p, -1), local(p, 1))
        u = np.clip(q[:, 1] / r * .5 + .5, 0, 1)
        c = col(0x0e4a58) * u[:, None] + col(0x58d8c8) * (1 - u[:, None])
        f = suave(1.5, 1.1, np.abs(q[:, 0] * .72 + q[:, 1] * .7 - 1.4)) + .8 * suave(.6, .35, np.abs(q[:, 0] * .72 + q[:, 1] * .7 + 1.6))
        return poner(c, f * .62, 0xe8fffa)

    def correa_(p):
        q = p - np.array([0, y - .3, 0], F)
        q[:, 1] += np.maximum(-q[:, 2], 0) * .10
        return np.maximum(toro(q, rx, rz - .6, 1.0, (0, 0, 0), 2.5), q[:, 2] - rz * .86)

    def puente(p):
        return capsula(p, (-2.4, y, rz + 2.2), (2.4, y, rz + 2.2), 1.15)

    return [
        (correa_, Mat(correa, .2, 18, bulto=cuero)),
        (dos(copa), Mat(Pinta(correa, .75), .25, 20, bulto=cuero)),
        (dos(aro), Mat(laton, .7, 55, metal=.9)),
        (puente, Mat(laton, .7, 55, metal=.9)),
        (dos(vidrio), Mat(c_vid, 1.0, 120)),
        (dos(torn), Mat(0xfff0c0, .7, 60, metal=.8)),
    ]


def aviador(k1, k2):
    def copa(p):
        x, y, z = p.T
        d = domo(p, rx=22, ry=23.8, rz=23.6)
        # Costuras: una al centro y dos a los lados, de adelante hacia atrás.
        s = np.minimum(np.abs(x), np.abs(np.abs(x) - 12.5 * np.sqrt(np.clip(1 - (y / 26) ** 2, .0, 1)) - .5))
        return d + .55 * surco(s, .55) - .4 * surco(np.abs(s) - 1.5, .9)

    def c_cuero(p, n):
        x, y, z = p.T
        c = pinta(p, k1) * (.86 + .34 * nubes(p, .35))[:, None]
        s = np.minimum(np.abs(x), np.abs(np.abs(x) - 12.5 * np.sqrt(np.clip(1 - (y / 26) ** 2, .0, 1)) - .5))
        pt = surco(np.abs(s) - 1.5, .24) * (np.sin(z * 4.2 + y * 3) > -.1) * (y > 4)
        return poner(c, pt * .75, 0xc8a878)

    def ribete(p):
        # Rollo acolchado de la frente.
        q = p.copy()
        return toro(q, 22.0, 23.6, 2.3, (0, 1.2, 0)) - .22 * np.sin(ang(p) * 26)

    def solapas(p):
        # Bajan por delante de las orejas y se afinan hacia la mandíbula.
        d = None
        for s in (-1, 1):
            q = p - np.array([s * 20.4, 0, 1.5], F)
            q[:, 0] += s * np.maximum(-q[:, 1] - 8, 0) * .16
            y, z = q[:, 1], q[:, 2]
            u = np.clip(-y / 31, 0, 1)
            w = 11.5 - 6.8 * u ** 1.6
            e = np.maximum(np.abs(z - u * 4.5) - w, np.maximum(y - 2, -y - 31 + (z / 5) ** 2 * .5))
            e = np.hypot(np.maximum(e * .8 + 1, 0), np.maximum(np.abs(q[:, 0]) - .4, 0)) - 1.0 + np.minimum(np.maximum(e, np.abs(q[:, 0]) - .4), 0)
            d = e if d is None else np.minimum(d, e)
        return d * .85

    def c_solapa(p, n):
        c = pinta(p, k1) * (.86 + .34 * nubes(p, .35))[:, None]
        # Borde de lana.
        return c

    def lana(p):
        d = None
        for s in (-1, 1):
            pts = np.array([(s * 21, -3, 12.8), (s * 20.4, -13, 13), (s * 18.6, -23, 11.6), (s * 16.8, -30.5, 7.5), (s * 17.2, -28, 1.5), (s * 19.2, -17, -5.5), (s * 21, -4, -9.6)])
            for i in range(len(pts) - 1):
                e = capsula(p, pts[i], pts[i + 1], 1.35)
                d = e if d is None else np.minimum(d, e)
        return (d - nubes(p, 1.1) * 1.1 + .4) * .75

    def orejera(p, f):
        d = None
        for s in (-1, 1):
            q = p - np.array([s * 22.0, -11.5, 2.6], F)
            q[:, 0] *= s
            e = f(q)
            d = e if d is None else np.minimum(d, e)
        return d

    def cil(q, r, x0, x1, b=.35):
        return np.maximum(np.hypot(q[:, 1], q[:, 2]) - r + b, np.abs(q[:, 0] - (x0 + x1) / 2) - (x1 - x0) / 2 + b) - b

    return [
        (copa, Mat(c_cuero, .34, 22, bulto=cuero)),
        (solapas, Mat(c_solapa, .34, 22, bulto=cuero)),
        (lana, Mat(0xe8d8b8, .05, 10, bulto=lambda p: nubes(p, 2.4) * .9)),
        (ribete, Mat(Pinta(k1, .72), .3, 20, bulto=cuero)),
        (lambda p: orejera(p, lambda q: cil(q, 7.6, -1, 2.6)), Mat(k2, .7, 50, metal=.9)),
        (lambda p: orejera(p, lambda q: np.hypot(np.hypot(q[:, 1], q[:, 2]) - 6.5, q[:, 0] - 2.8) - 1.05), Mat(k2, .7, 50, metal=.9)),
        (lambda p: orejera(p, lambda q: cil(q, 5.4, 0, 3.2)), Mat(0x1c2438, .5, 40, metal=.4)),
        (lambda p: orejera(p, lambda q: elip(q, (1.7, 3.1, 3.1), (3.2, 0, 0))), Mat(0x5ff0ff, .9, 80, luz=.7)),
        *gafas(0x4a3020, k2, y=11.2, r=7.0, sep=8.6, rx=23.0, rz=24.6),
    ]


# ------------------------------------------------------------------ Adornos
def cinta(k1, k2):
    R1, R2 = 23.6, 24.4

    def banda(p):
        q = p.copy()
        q[:, 1] -= -.4 + np.maximum(-p[:, 2], 0) * .0
        pl = .22 * np.sin(q[:, 1] * 2.4 + np.sin(ang(p) * 5) * 1.2)
        return toro(q, R1, R2, 1.2, (0, 0, 0), 3.4) + pl

    def placa(p):
        x, y, z = p.T
        d = np.maximum(np.abs(radial(p, R1 + 1.3, R2 + 1.3)) - .55, np.maximum(np.abs(x) - 9.4, np.abs(y + .4) - 3.3))
        return d - .3

    def c_placa(p, n):
        x, y = p[:, 0], p[:, 1] + .4
        c = pinta(p, k2)
        # Espiral grabada.
        r, a = np.hypot(x, y), np.arctan2(y, x)
        m = surco((r - a * .38 + 4.8) % 2.4 - 1.2, .28) * (r < 2.9)
        return c * (1 - .75 * m)[:, None]

    def rem(p):
        d = None
        for s in (-1, 1):
            for yy in (-2.2, 1.4):
                a = s * 8.2 / R1
                e = esfera(p, .7, ((R1 + 2) * np.sin(a), yy, (R2 + 2) * np.cos(a)))
                d = e if d is None else np.minimum(d, e)
        return d

    def colas(p):
        d = elip(p, (2.6, 2.8, 2.2), (-21.5, -.4, -11))
        for b, c, g in (((-34, 5, -14), (-46, -6, -14), 1), ((-31, -3, -14), (-40, -17, -13), -1)):
            pts = curva((-21.5, -.4, -11), b, c, 11)
            w = np.linspace(1.6, 3.1, 11)
            for i in range(10):
                a_, b_ = pts[i], pts[i + 1]
                dd = b_ - a_
                h = np.clip(((p - a_) @ dd) / (dd @ dd), 0, 1)
                v = p - a_ - h[:, None] * dd
                ww = w[i] + (w[i + 1] - w[i]) * h
                # Tela: ancha de arriba abajo y delgada.
                t = dd / np.linalg.norm(dd)
                nn = np.array([-t[1], t[0], 0])
                nn /= np.linalg.norm(nn)
                an = v @ nn
                re = np.linalg.norm(v - an[:, None] * nn, axis=1)
                e = np.hypot(np.maximum(np.abs(an) - ww, 0), re) - .55
                d = np.minimum(d, e)
        return d * .8

    return [
        (banda, Mat(k1, .12, 14, bulto=tela(3))),
        (colas, Mat(k1, .12, 14, bulto=tela(3))),
        (placa, Mat(c_placa, .7, 55, metal=.85)),
        (rem, Mat(0xf0f2f6, .7, 60, metal=.85)),
    ]


def petalo(q, w, l, comba):
    x, y, z = q.T
    k = np.hypot(x / w, (y - l * .52) / (l * .52))
    onda = .5 * np.sin(np.arctan2(x, y - l * .5) * 7) * suave(.5, 1, k)
    f = comba * (y - l * .25) ** 2 * .06 - .03 * x * x + onda
    return np.maximum(np.abs(z - f) * .75 - .42, (k - 1) * min(w, l * .5) * .7)


def flor_en(o, giro, sube, r, k1, k2, n=5, hojas=False):
    """Una flor de n pétalos en o, mirando hacia afuera."""
    R = rot('y', giro) @ rot('x', -sube)
    o = np.array(o, F)

    def loc(p):
        return (p - o) @ R

    def pet(p):
        q = loc(p)
        d = None
        for i in range(n):
            v = q @ rot('z', i * 360 / n + 9)
            v = v - np.array([0, 0, .25 * (i % 2)], F)
            e = petalo(v, r * .50, r, .8)
            d = e if d is None else np.minimum(d, e)
        return d

    def c_pet(p, nn):
        q = loc(p)
        k = np.hypot(q[:, 0], q[:, 1]) / r
        a = np.arctan2(q[:, 0], q[:, 1])
        c = pinta(p, k1) * (.72 + .42 * suave(.1, .95, k))[:, None]
        return c * (1 - .16 * surco(np.sin(a * n * 3), .22) * suave(1, .3, k))[:, None]

    def centro(p):
        q = loc(p)
        d = elip(q, (r * .17, r * .17, r * .2), (0, 0, r * .08))
        d = mezcla(d, capsula(q, (0, 0, 0), (r * .12, r * .16, r * .62), r * .07), .5)
        for i in range(6):
            a = i * 1.05
            d = np.minimum(d, esfera(q, r * .065, (r * .12 + np.cos(a) * r * .11, r * .16 + np.sin(a) * r * .11, r * (.5 + .03 * i))))
        return d

    l = [(pet, Mat(c_pet, .16, 16, borde=.35)), (centro, Mat(k2, .3, 24))]
    if hojas:
        def hoja(p):
            q = loc(p)
            d = None
            for g in (-118, 128):
                v = q @ rot('z', g) - np.array([0, r * .55, -1.0], F)
                e = petalo(v, r * .30, r * .82, .3)
                d = e if d is None else np.minimum(d, e)
            return d
        l.append((hoja, Mat(0x2f9a44, .3, 24)))
    return l


def flor(k1, k2):
    return flor_en((-18.5, 9.5, 15.5), -44, 14, 10.5, k1, k2, 5, hojas=True)


def lazo(k1, k2):
    """Moño grande de cinta, arriba y a un lado."""
    o = np.array([-6, 23.5, 8], F)
    R = rot('y', -8) @ rot('x', -16) @ rot('z', 10)

    def loc(p):
        return (p - o) @ R

    def argollas(p):
        q = loc(p)
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        # Cada argolla: una gota hueca, abierta al frente.
        u = np.clip(x / 17, 0, 1)
        alto_ = 1.6 + 8.2 * np.sin(np.clip(u, 0, 1) ** .8 * np.pi * .62)
        yc = y - 3.2 * u
        g = np.hypot(yc / alto_, np.maximum(x - 11, 0) / 6.2)
        d = (g - 1) * np.minimum(alto_, 6) * .7
        cascara = np.abs(d + .6) - .65
        pl = .28 * np.sin(np.arctan2(yc, x + 1) * 13)
        return np.maximum(cascara + pl * .5, np.abs(z + .6) - 4.6 + (1 - u) * 2.0) * .72

    def fondo(p):
        q = loc(p)
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        u = np.clip(x / 17, 0, 1)
        alto_ = 1.6 + 8.2 * np.sin(np.clip(u, 0, 1) ** .8 * np.pi * .62)
        yc = y - 3.2 * u
        g = np.hypot(yc / alto_, np.maximum(x - 11, 0) / 6.2)
        return np.maximum((g - 1) * np.minimum(alto_, 6) * .7, np.abs(z + 3.4) - .5) * .8

    def colas(p):
        q = loc(p)
        x, y, z = np.abs(q[:, 0]), q[:, 1], q[:, 2]
        h = np.clip(-y / 16, 0, 1)
        xc = 1 + 8 * h
        w = 2 + 2.6 * h
        fin = y + 15.5 - np.abs(x - xc) * .9
        zc = -1 + 3.2 * np.sin(h * 3) - 5 * h
        return np.maximum(np.maximum(np.abs(x - xc) - w, np.maximum(y, -fin)) * .7, np.abs(z - zc) * .7 - .5)

    def nudo(p):
        q = loc(p)
        return (elip(q, (3.6, 4.2, 4.6)) + .25 * np.sin(q[:, 0] * 3)) * .85

    claro = k1 if k2 in (0xffd24a,) else k2
    return [
        (argollas, Mat(k1, .32, 24, bulto=lambda p: .035 * np.sin(loc(p)[:, 1] * 3))),
        (fondo, Mat(Pinta(k1, .5), .1, 14)),
        (colas, Mat(Pinta(k1, .88), .3, 24)),
        (nudo, Mat(claro, .32, 24)),
    ]


def cintillo(k1, k2):
    """De oreja a oreja por encima del pelo, con su flor a un lado."""
    def banda(p):
        x, y, z = p.T
        q = p - np.array([0, 0, 7 - 0], F)
        zz = q[:, 2] + np.maximum(y, 0) * .05
        k = np.hypot(x / 24.0, (y + 1) / 27.2)
        d = (k - 1) * 24.5
        e = np.hypot(np.maximum(np.abs(d) - .5, 0), np.maximum(np.abs(zz) - 2.4, 0)) - .7
        return np.maximum(e, -7 - y) * .85

    def c(p, n):
        z = p[:, 2] - 7 + np.maximum(p[:, 1], 0) * .05
        return poner(pinta(p, k1), (np.abs(np.abs(z) - 1.9) < .4).astype(F) * .7, 0xffffff)

    return [
        (banda, Mat(c, .55, 40)),
        *flor_en((-15.5, 20.5, 10.5), -34, 34, 8.2, k2 if k2 != 0xffffff else 0xfff2f6, 0xffc830, 5),
    ]


def corona(k1, k2):
    """Aro de oro con ocho puntas, perlas y piedras, encima de la cabeza."""
    o = np.array([0, 19.5, 0], F)
    A, B = 16.2, 17.0

    def puntas(a):
        u = np.abs((a / (np.pi / 4) + .5) % 1 - .5) * 2
        return 4.6 + 8.6 * (1 - u) ** 1.25

    def aro(p):
        q = p - o
        y = q[:, 1]
        a = ang(q)
        d = np.abs(radial(q, A, B) - y * .22) - .75
        d = np.maximum(d, np.maximum(-y, (y - puntas(a)) * .55))
        # Calados en forma de gota.
        u = np.abs((a / (np.pi / 4) + .5) % 1 - .5) * np.pi / 4 * A
        d = np.maximum(d, 1.15 - np.hypot(u, (y - 7.4) * .62))
        return d * .7 - .15

    def rib(p):
        q = p - o
        return np.minimum(toro(q, A + .5, B + .5, 1.15, (0, .4, 0)), toro(q, A + 1.1, B + 1.1, .75, (0, 4.0, 0)))

    def cada(f, n, des=0.):
        def g(p):
            d = None
            for i in range(n):
                e = f(p, 2 * np.pi * i / n + des)
                d = e if d is None else np.minimum(d, e)
            return d
        return g

    def bola(p, a):
        return esfera(p, 1.7, ((A + 2.9) * np.sin(a), o[1] + 14.2, (B + 2.9) * np.cos(a)))

    def gema(p, a):
        c = np.array([(A + 1.3) * np.sin(a), o[1] + 2.2, (B + 1.3) * np.cos(a)], F)
        return elip((p - c) @ rot('y', np.degrees(a)), (2.0, 1.7, 1.4))

    return [
        (aro, Mat(k1, .7, 55, metal=.92)),
        (rib, Mat(k1, .7, 55, metal=.92)),
        (cada(bola, 8), Mat(0xfdf6ee, .8, 60)),
        (cada(gema, 8), Mat(k2, 1.0, 110, metal=.2)),
        (cada(lambda p, a: esfera(p, .9, ((A + 1.4) * np.sin(a), o[1] + 2.2, (B + 1.4) * np.cos(a))), 8, np.pi / 8), Mat(0xfdf6ee, .8, 60)),
    ]


def solo_gafas(k1, k2):
    return gafas(k1, 0xcc9a42, y=12.5, r=6.3, sep=7.9, rx=23.2, rz=24.4, incl=24)


MODELOS = {
    'gorra': gorra, 'tricolor': lambda a, b: gorra(a, b, True), 'policia': policia, 'bombero': bombero,
    'casco': obra, 'militar': militar, 'cirujano': cirujano, 'llanero': llanero, 'kasa': kasa, 'pamela': pamela,
    'turbante': turbante, 'vikingo': vikingo, 'kabuto': kabuto, 'caballero': caballero, 'aviador': aviador,
    'cinta': cinta, 'flor': flor, 'lazo': lazo, 'cintillo': cintillo, 'corona': corona, 'gafas': solo_gafas,
}
# Los que van sobre el pelo: no tapan la cabeza y casi no dan sombra en la cara.
SOBRE_PELO = {'cinta', 'flor', 'lazo', 'cintillo', 'corona', 'gafas'}

# La visera se levanta un poco para que se vean los ojos.
CON_VISERA = {'gorra', 'tricolor', 'policia', 'casco', 'kabuto'}


def uno(arg):
    tipo, k1, k2, esc, ss, carpeta = arg
    t = time.time()
    op = {}
    if tipo in SOBRE_PELO:
        op = dict(sombra_cara=.38, forma=CON_PELO)
    elif tipo in CON_VISERA:
        op = dict(sube=4.5, atras=11)
    elif tipo != 'aviador':
        op = dict(sube=2)
    im, (x, y, w, h) = render(MODELOS[tipo](k1, k2), esc=esc, ss=ss, **op)
    n = f'{tipo}_{k1:06x}_{k2:06x}'
    Image.fromarray(im).save(f'{carpeta}/{n}.webp' if ss > 1 else f'{carpeta}/{n}.png', **({'quality': 90, 'method': 6} if ss > 1 else {}))
    print(f'{n} {im.shape[1]}x{im.shape[0]} {time.time() - t:.0f}s', flush=True)
    return n, x, y, w, h


MUESTRA = [
    ('aviador', 0x2a3858, 0xcc9a42), ('gorra', 0x1c58b8, 0xffffff), ('tricolor', 0xd8202c, 0xffd24a), ('policia', 0x24406e, 0xffd24a),
    ('bombero', 0xd8281e, 0xffd24a), ('casco', 0xffd020, 0xffd24a), ('militar', 0x5c6c34, 0xffd24a), ('cirujano', 0x58c0c8, 0x8ce0e0),
    ('llanero', 0xd8b070, 0x5a2c18), ('kasa', 0xe0c070, 0xc8283a), ('pamela', 0xf4e2b0, 0xff5a9a), ('turbante', 0xf0ece0, 0xd8202c),
    ('vikingo', 0x98a4b4, 0xc89030), ('kabuto', 0xa01c24, 0xe8b840), ('caballero', 0xb8c0cc, 0xc8283a), ('cinta', 0x2858c8, 0xc8ccd4),
    ('flor', 0xe8283a, 0xffd24a), ('lazo', 0xe0242c, 0xffffff), ('cintillo', 0xff5a9a, 0xffffff), ('corona', 0xffc830, 0xff3a7a),
    ('gafas', 0x5a3a24, 0xd8a448),
]

if __name__ == '__main__':
    borrador = '-b' in sys.argv
    pide = [a for a in sys.argv[1:] if a != '-b']
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    if borrador:
        sal = os.path.join(raiz, 'build', 'cascos')
        tareas = [(*m, 4, 1, sal) for m in MUESTRA if not pide or m[0] in pide]
    else:
        sal = os.path.join(raiz, 'assets', 'cascos')
        with open(os.path.join(raiz, 'build', 'cascos', 'lista.txt')) as f:
            lista = [l.strip().rsplit('_', 2) for l in f if l.strip()]
        tareas = [(t, int(a, 16), int(b, 16), 4, 2, sal) for t, a, b in lista if not pide or t in pide]
    os.makedirs(sal, exist_ok=True)
    with Pool(4) as pool:
        res = pool.map(uno, tareas, chunksize=1)
    if not borrador:
        # Guarda dónde va cada una (conserva las que no se rehicieron).
        arch = os.path.join(raiz, 'lib', 'cascos_datos.dart')
        datos = {}
        if os.path.exists(arch):
            for m in re.finditer(r"'(\w+)': \(([^)]*)\)", open(arch, encoding='utf8').read()):
                datos[m[1]] = tuple(float(v) for v in m[2].split(','))
        datos.update({n: (x, y, w, h) for n, x, y, w, h in res})
        usados = {'_'.join(l) for l in lista}
        datos = {n: v for n, v in datos.items() if n in usados}
        for a in os.listdir(sal):
            if a.endswith('.webp') and a[:-5] not in usados:
                os.remove(os.path.join(sal, a))
        luz = proyecta((-25.4, -11.5, 2.6))
        with open(arch, 'w', encoding='utf8', newline='\n') as f:
            f.write('// Generado por tool/cascos.py: no editar a mano.\n\n')
            f.write('/// Centro de la orejera del casco de aviador.\n')
            f.write(f'const luzAviador = ({luz[0]:.2f}, {luz[1]:.2f});\n\n')
            f.write('/// Dónde va cada casco: izquierda, arriba (desde el centro del cráneo), ancho y alto.\n')
            f.write('const datosCascos = <String, (double, double, double, double)>{\n')
            for n in sorted(datos):
                f.write(f"  '{n}': ({', '.join(f'{v:.2f}' for v in datos[n])}),\n")
            f.write('};\n')
    else:
        # Lámina de contacto sobre una cabeza gris de referencia.
        from PIL import ImageDraw
        cw, ch = 440, 440
        hoja = Image.new('RGB', (cw * min(4, len(res)), ch * ((len(res) + 3) // 4)), (150, 190, 160))
        for i, (n, x, y, w, h) in enumerate(res):
            ox, oy = (i % 4) * cw + cw // 2, (i // 4) * ch + 250
            d = ImageDraw.Draw(hoja)
            d.ellipse([ox - 76, oy - 80, ox + 76, oy + 130], fill=(250, 208, 180))
            im = Image.open(f'{sal}/{n}.png')
            hoja.paste(im, (int(ox + x * 4), int(oy - y * 4)), im)
        hoja.save(os.path.join(sal, 'hoja.png'))
