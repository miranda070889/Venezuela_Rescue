"""El pelo de los héroes, hebra por hebra, en 3D. Guarda las imágenes en assets/peinados.

Uso:  python tool/peinados.py            (todos, calidad final)
      python tool/peinados.py cola bob   (solo esos)
      python tool/peinados.py -b cola    (borrador rápido: menos hebras, para probar)

Cada peinado son miles de hebras que nacen en el cuero cabelludo, se peinan siguiendo un campo
de direcciones, caen con la gravedad sobre la cabeza, el cuello y la espalda, y se juntan en
mechones hacia las puntas. Llevan ondas, rizos, pelitos sueltos y sombra propia (cada hebra
tapa la luz de las de abajo). Se ven con el mismo ángulo de la cabeza y de los cascos
(tool/render3d.py).

Las imágenes no tienen color: el canal rojo es la luz difusa, el verde el brillo blanco y el
azul el brillo teñido; el juego las colorea con el color de pelo elegido (lib/arte_peinados.dart).
Cada peinado se parte en capas: 'atras' (detrás del cuerpo), 'lejos' (detrás de la cara),
'arriba' (sobre la cara) y 'cola' (la cola de caballo, que se mece aparte); y cada capa tiene
su versión con casco ('_t'), donde no queda nada dentro del casco.
"""
import os
import sys
import time
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from render3d import rot, LUZ, OJO, GIRO, ALTO, _en_cara

R = (rot('x', ALTO) @ rot('y', GIRO)).astype(np.float64)
OJO_H = R.T @ np.array([0, 10, OJO], float)
LUZ_H = R.T @ (LUZ.astype(float) / np.linalg.norm(LUZ))
ABAJO = np.array([0, -1, 0.])
ARRIBA = -ABAJO
FRENTE = np.array([0, 0, 1.])
ATRAS = -FRENTE
LADO = np.array([1, 0, 0.])  # Hacia el lado de allá (el de aquí es -x, donde está la oreja que se ve).


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ El cuerpo
# Cráneo y mandíbula (el cuero cabelludo es la unión de los dos), cuello y espalda.
CRANEO = (np.array([0, 2.5, -1.5]), np.array([18.4, 19.5, 19.6]))
MANDIBULA = (np.array([0, -9, -.5]), np.array([17.8, 24, 18.4]))
# La cara dibujada es algo más ancha que la mandíbula: el pelo que cae no se mete en ella.
CARA = (np.array([0, -9, 2.5]), np.array([18.6, 23, 18.6]))
CUELLO = (np.array([0, -32, -2.]), np.array([8.5, 14, 8.5]))
TORSO = (np.array([0, -66, -2.]), np.array([17, 28, 10.5]))
CASCO = (np.array([0, 2, -1.]), np.array([23.5, 30, 24.5]))


def rayo(o, d, c, r):
    """Entrada y salida del rayo o + t·d en el elipsoide (c, r); nan si no lo toca."""
    oc, dd = (o - c) / r, d / r
    a = (dd * dd).sum(-1)
    b = 2 * (oc * dd).sum(-1)
    k = (oc * oc).sum(-1) - 1
    disc = b * b - 4 * a * k
    s = np.sqrt(np.maximum(disc, 0))
    t0, t1 = (-b - s) / (2 * a), (-b + s) / (2 * a)
    return np.where(disc >= 0, t0, np.nan), np.where(disc >= 0, t1, np.nan)


def empuja(p, c, r, h=0.):
    """Saca del elipsoide (c, r + h) lo que quedó adentro. Devuelve el punto y si estaba adentro."""
    rr = r + np.asarray(h)[..., None]
    q = (p - c) / rr
    f = np.linalg.norm(q, axis=-1)
    dentro = f < 1
    return np.where(dentro[..., None], c + q / np.maximum(f, 1e-6)[..., None] * rr, p), dentro


def choca(p, h):
    """El pelo no atraviesa la cabeza (cada hebra va a su altura h sobre ella) ni el cuerpo."""
    for c, r in (CRANEO, MANDIBULA):
        p, _ = empuja(p, c, r, h)
    for c, r in (CARA, CUELLO, TORSO):
        p, _ = empuja(p, c, r, .6 + h * .3)
    return p


def normal_cabeza(p):
    """Hacia afuera de la cabeza o, más abajo, del eje del cuerpo."""
    c = np.stack([np.zeros(len(p)), np.minimum(p[:, 1], CRANEO[0][1]), np.full(len(p), -1.5)], 1)
    return unit(p - c)


# La línea donde nace el pelo, según la vuelta alrededor de la cabeza (0 = la frente).
_HL_A = [0, .45, .85, 1.1, 1.3, 1.45, 1.62, 1.8, 2.05, 2.5, 2.9, np.pi]
_HL_Y = [8.5, 8, 5.5, 1.5, -6, -9, -4.5, -4, -10, -18, -21, -22]


def nace(p):
    a = np.arctan2(p[:, 0], p[:, 2])
    return np.interp(np.abs(a), _HL_A, _HL_Y)


def cuero(d):
    """Punto del cuero cabelludo en la dirección d (desde el centro del cráneo) y su normal."""
    o = np.broadcast_to(CRANEO[0], d.shape)
    t = np.full(len(d), -np.inf)
    nrm = np.zeros_like(d)
    for c, r in (CRANEO, MANDIBULA):
        _, t1 = rayo(o, d, c, r)
        mejor = np.nan_to_num(t1, nan=-np.inf) > t
        p = o + d * np.nan_to_num(t1)[:, None]
        nrm[mejor] = unit((p[mejor] - c) / r ** 2)
        t = np.where(mejor, t1, t)
    return o + d * t[:, None], nrm


def raices(rng, n, filtro=None, margen=0.):
    """n puntos al azar en el cuero cabelludo, por encima de donde nace el pelo."""
    pts, nrs = [], []
    while sum(len(x) for x in pts) < n:
        d = unit(rng.normal(size=(n * 3, 3)))
        p, nr = cuero(d)
        sobre = p[:, 1] - nace(p) - margen
        # Junto a la orilla el pelo es más ralo: el borde queda suave, no cortado.
        ok = (sobre > 0) & (rng.random(len(p)) < .25 + .75 * suave(0, 3, sobre))
        if filtro is not None:
            ok &= filtro(p)
        pts.append(p[ok])
        nrs.append(nr[ok])
    return np.concatenate(pts)[:n], np.concatenate(nrs)[:n]


def tangente(v, n):
    return unit(v - (v * n).sum(-1, keepdims=True) * n)


# ------------------------------------------------------------------ Crecer las hebras
class Grupo:
    """Un manojo de hebras con la misma forma de peinarse.

    flujo(p, n, u, g) -> hacia dónde quiere ir cada hebra (p: dónde va, n: normal de la cabeza,
    u: cuánto lleva de 0 a 1). corte(p, g) -> True donde se corta (el largo del peinado).
    """

    def __init__(self, raiz, nrm, largo, alto, flujo, rigidez=.8, peso=.1, corte=None, pasos=28,
                 mechones=120, junta=.6, curva_junta=1.2, ondas=(0., 14.), rizo=(0., 4.), frizz=.12,
                 sueltos=.02, d0=None, capa=None, brillo=1., hasta=None):
        self.raiz, self.nrm, self.largo, self.alto = raiz, nrm, largo, alto
        self.flujo, self.rigidez, self.peso, self.corte, self.pasos = flujo, rigidez, peso, corte, pasos
        self.mechones, self.junta, self.curva_junta = mechones, junta, curva_junta
        self.ondas, self.rizo, self.frizz, self.sueltos = ondas, rizo, frizz, sueltos
        self.d0, self.capa, self.brillo, self.hasta = d0, capa, brillo, hasta


def crecer(g, rng):
    n, S = len(g.raiz), g.pasos
    P = np.zeros((n, S + 1, 3))
    p = g.raiz + g.nrm * .05
    P[:, 0] = p
    d = unit(g.d0 if g.d0 is not None else g.flujo(p, g.nrm, np.zeros(n), g))
    paso = g.largo / S
    fin = np.full(n, S)
    vivo = np.ones(n, bool)
    for i in range(S):
        u = np.full(n, (i + .5) / S)
        nr = normal_cabeza(p)
        quiere = unit(g.flujo(p, nr, u, g))
        peso = g.peso if np.ndim(g.peso) == 0 else g.peso[:, None]
        d = unit(d * g.rigidez + quiere * (1 - g.rigidez) + ABAJO * peso)
        q = choca(p + d * paso[:, None], g.alto)
        d = unit(q - p)
        p = np.where(vivo[:, None], q, p)
        P[:, i + 1] = p
        if g.corte is not None:
            c = vivo & g.corte(p, g)
            fin[c] = i + 1
            vivo &= ~c
        if g.hasta is not None:
            c = vivo & g.hasta(p, g)
            fin[c] = i + 1
            vivo &= ~c
    return P, fin


def marco(P):
    """Tangente y dos perpendiculares a lo largo de cada hebra."""
    T = np.gradient(P, axis=1)
    T = unit(T + 1e-9)
    ref = np.where(np.abs(T[..., 2:3]) > .9, LADO, FRENTE)
    B1 = unit(np.cross(T, ref))
    B2 = np.cross(T, B1)
    return T, B1, B2


def peinar(g, rng):
    """Crece el grupo y le da los mechones, las ondas, los rizos y los pelitos sueltos."""
    P, fin = crecer(g, rng)
    n, S1 = P.shape[0], P.shape[1]
    idx = np.arange(S1)[None, :]
    # Lo que pasó del corte se queda en la punta.
    P = np.where((idx > fin[:, None])[..., None], P[np.arange(n), fin][:, None], P)
    u = np.minimum(idx / np.maximum(fin[:, None], 1), 1.0)
    largo = g.largo[:, None] * u  # Distancia desde la raíz.
    # Mechones: las hebras de un mismo mechón se juntan hacia la punta.
    m = max(1, min(g.mechones, n))
    guia = rng.choice(n, m, replace=False)
    dist = ((g.raiz[:, None, :] - g.raiz[guia][None]) ** 2).sum(-1)
    cual = guia[dist.argmin(1)]
    fase = rng.uniform(0, 2 * np.pi, n)[cual]  # Una fase por mechón: ondas y rizos parejos.
    k = (g.junta * u ** g.curva_junta)[..., None]
    G = P[cual]
    P = P + (G - P) * k
    T, B1, B2 = marco(P)
    # Hacia un lado sobre la cabeza (no hacia adentro): las ondas se ven.
    nr = normal_cabeza(P.reshape(-1, 3)).reshape(P.shape)
    lat = unit(np.cross(T, nr))
    a, lam = g.ondas
    if a:
        entra = suave(2, 9, largo)
        P = P + lat * (a * entra * np.sin(largo / lam * 2 * np.pi + fase[:, None]))[..., None]
    r, paso = g.rizo
    if r:
        entra = suave(1.5, 5, largo)
        jit = rng.uniform(-.4, .4, n)[:, None]
        ph = largo / paso * 2 * np.pi + fase[:, None] + jit
        rr = r * entra * (1 + .25 * np.sin(fase[:, None] * 3))
        P = P + (B1 * np.cos(ph)[..., None] + B2 * np.sin(ph)[..., None]) * rr[..., None]
    # Frizz: cada hebra se desvía un poquito a su manera, más hacia la punta.
    paseo = np.cumsum(rng.normal(size=P.shape), 1) / np.sqrt(S1)
    P = P + paseo * (g.frizz * u)[..., None]
    # Pelitos sueltos: unos pocos se escapan del peinado.
    sueltos = rng.random(n) < g.sueltos
    if sueltos.any():
        fuera = nr * (rng.uniform(.6, 2.2, n)[:, None, None])
        P[sueltos] += (fuera + paseo * 1.6)[sueltos] * (u[sueltos] ** 1.6)[..., None]
    # Que nada se meta en la cabeza otra vez.
    P = choca(P.reshape(-1, 3), np.repeat(g.alto, S1) * .8).reshape(P.shape)
    P[:, 0] = g.raiz + g.nrm * .05
    return P, fin, u


# ------------------------------------------------------------------ Luz
def proy(P):
    V = P @ R.T
    k = OJO / (OJO - V[..., 2])
    return V[..., 0] * k, 10 + (V[..., 1] - 10) * k, OJO - V[..., 2]


def oculto(P):
    """Lo que la cabeza o el cuello tapan, visto desde la cámara."""
    d = P - OJO_H
    tapa = np.zeros(len(P), bool)
    for c, r, f in ((*CRANEO, .985), (*MANDIBULA, .975), (*CUELLO, .96)):
        t0, _ = rayo(OJO_H[None], d, c, r * f)
        tapa |= np.nan_to_num(t0, nan=9) < .995
    return tapa


def sombra_propia(P, densidad):
    """Mapa de opacidad profunda: cuántas hebras hay entre cada punto y la luz."""
    w = LUZ_H
    a = unit(np.cross(w, [0, 1, 0]))
    b = np.cross(w, a)
    pa, pb, pd = P @ a, P @ b, P @ w
    acc = np.zeros(len(P))
    for off in ((0, 0), (.5, .5)):
        ia = np.floor(pa / .9 + off[0]).astype(np.int64)
        ib = np.floor(pb / .9 + off[1]).astype(np.int64)
        key = (ia - ia.min()) * 100000 + (ib - ib.min())
        orden = np.lexsort((-pd, key))
        ks = key[orden]
        ini = np.r_[0, np.nonzero(np.diff(ks))[0] + 1]
        cuenta = np.repeat(ini, np.diff(np.r_[ini, len(ks)]))
        rango = np.empty(len(P))
        rango[orden] = np.arange(len(P)) - cuenta
        acc += rango
    t = np.exp(-densidad * acc / 2)
    # La cabeza también da sombra (sobre la melena de atrás).
    for c, r in (CRANEO, MANDIBULA, CUELLO):
        t0, _ = rayo(P + w * .8, np.broadcast_to(w, P.shape), c, r * .95)
        t = np.where(np.nan_to_num(t0, nan=-1) > 0, t * .45, t)
    return .25 + .75 * t


def sombrear(P, T, u, alto, brillo, rng_tinte, densidad):
    """Luz de pelo (Kajiya-Kay con dos brillos corridos). Devuelve difusa, brillo blanco y teñido."""
    N = normal_cabeza(P)
    V = unit(OJO_H - P)
    L = LUZ_H
    H = unit(L + V)
    tl = (T * L).sum(-1)
    kk = np.sqrt(np.clip(1 - tl * tl, 0, 1))
    envuelve = np.clip((N * L).sum(-1) * .55 + .5, 0, 1)
    sombra = sombra_propia(P, densidad)
    # Más adentro (y junto a la raíz) llega menos luz.
    ao = (.55 + .45 * np.clip(alto / 3, 0, 1)) * (.7 + .3 * suave(0, .18, u))
    dif = (.22 * ao + .95 * kk * envuelve * sombra * (.6 + .4 * ao)) * rng_tinte
    T1, T2 = unit(T - .14 * N), unit(T + .2 * N)
    s1 = np.sqrt(np.clip(1 - (T1 * H).sum(-1) ** 2, 0, 1)) ** 110 * sombra * envuelve
    s2 = np.sqrt(np.clip(1 - (T2 * H).sum(-1) ** 2, 0, 1)) ** 28 * sombra * envuelve
    borde = (1 - np.abs((N * V).sum(-1))) ** 3 * .22 * (.5 + .5 * sombra)
    return dif, (s1 * .75 + borde) * brillo, s2 * .45 * brillo


# ------------------------------------------------------------------ Dibujar
ESC = 4  # Puntos de la imagen por punto del dibujo del héroe (como los cascos).


def dentro_casco(M):
    c, r = CASCO
    return (M[:, 1] > -.5) & (np.hypot(M[:, 0] / r[0], (M[:, 2] - c[2]) / r[2]) < 1)


def capas_de(M, X, Y, es_cola):
    """A qué capa va cada tramo (por su punto medio)."""
    capa = np.full(len(M), 'arriba', dtype=object)
    atras = (M[:, 1] < -17) & ((M[:, 2] < -3) | (M[:, 0] > 6))
    capa[atras] = 'atras'
    cand = ~atras & (M[:, 0] > 4) & (M[:, 1] < 4)
    if cand.any():
        en = np.zeros(len(M), bool)
        ii = np.nonzero(cand)[0]
        for k in range(0, len(ii), 20000):
            j = ii[k:k + 20000]
            en[j] = _en_cara(np.stack([X[j], Y[j]], 1), 0)
        capa[en] = 'lejos'
    capa[es_cola] = 'cola'
    return capa


def pintar(seg, caja, ss, ancho):
    """seg: (x0, y0, x1, y1, r, g, b, prof, grosor) en coordenadas de pantalla. Lo de atrás primero."""
    x0, y0, x1, y1 = caja
    k = ESC * ss
    W, H = int(np.ceil((x1 - x0) * k)), int(np.ceil((y1 - y0) * k))
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dr = ImageDraw.Draw(im)
    orden = np.argsort(-seg[:, 7])
    s = seg[orden]
    xa, ya = (s[:, 0] - x0) * k, (y1 - s[:, 1]) * k
    xb, yb = (s[:, 2] - x0) * k, (y1 - s[:, 3]) * k
    col = np.clip(s[:, 4:7] * 255 + .5, 0, 255).astype(int)
    gros = np.maximum(1, np.round(s[:, 8] * ancho * k)).astype(int)
    for i in range(len(s)):
        if gros[i] <= 1:
            dr.line((xa[i], ya[i], xb[i], yb[i]), fill=(col[i, 0], col[i, 1], col[i, 2], 255), width=1)
        else:
            dr.line((xa[i], ya[i], xb[i], yb[i]), fill=(col[i, 0], col[i, 1], col[i, 2], 255), width=int(gros[i]))
    return im


def puntos(dr, X, Y, caja, k, col, r):
    x0, y0, x1, y1 = caja
    for x, y, c in zip((X - x0) * k, (y1 - Y) * k, col):
        dr.ellipse((x - r, y - r, x + r, y + r), fill=c)


def reducir(im, ss):
    a = np.asarray(im).astype(np.float32) / 255
    H, W = a.shape[0] // ss * ss, a.shape[1] // ss * ss
    a = a[:H, :W]
    rgb, al = a[..., :3] * a[..., 3:], a[..., 3]
    rgb = rgb.reshape(H // ss, ss, W // ss, ss, 3).mean((1, 3))
    al = al.reshape(H // ss, ss, W // ss, ss).mean((1, 3))
    return np.concatenate([rgb / np.maximum(al[..., None], 1e-4), al[..., None]], 2)


def recortar(a, caja):
    """Quita el borde vacío; devuelve la imagen y (izquierda, arriba, ancho, alto) en puntos."""
    vis = a[..., 3] > .01
    if not vis.any():
        return None, None
    fy, fx = np.nonzero(vis.any(1))[0], np.nonzero(vis.any(0))[0]
    a0, a1, b0, b1 = fy[0], fy[-1] + 1, fx[0], fx[-1] + 1
    a = a[a0:a1, b0:b1]
    x0, _, _, y1 = caja
    return (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8), (x0 + b0 / ESC, y1 - a0 / ESC, (b1 - b0) / ESC, (a1 - a0) / ESC)


# ------------------------------------------------------------------ Los peinados
def flujo_de(f):
    return f


def peine(*partes):
    """Suma de direcciones fijas con su peso."""
    v = sum(np.asarray(d, float) * w for d, w in partes)
    return lambda p, n, u, g: tangente(np.broadcast_to(v, p.shape), n)


def lejos_de(punto, mas=None, levanta=0., abajo=0.):
    """Se peina alejándose de un punto (un remolino, una raya)."""
    o = np.asarray(punto, float)

    def f(p, n, u, g):
        v = tangente(p - o, n) + ABAJO * abajo
        if mas is not None:
            v = v + mas(p)
        return unit(tangente(v, n) * (1 - suave(.0, 1, levanta)) + n * levanta)
    return f


def mezcla_flujos(peso, f1, f2):
    """peso(p) en 0..1: f2 donde vale 1."""
    def f(p, n, u, g):
        w = peso(p)[:, None]
        return unit(f1(p, n, u, g) * (1 - w) + f2(p, n, u, g) * w)
    return f


def cae(f, desde=.0, hasta=.6, fuerza=1.):
    """Sobre la cabeza manda el peinado; lejos de ella, la gravedad."""
    def g_(p, n, u, g):
        sobre = np.linalg.norm((p - CRANEO[0]) / (CRANEO[1] + 3.5), axis=1)
        w = (suave(.98, 1.12, sobre) * suave(desde, hasta, u) * fuerza)[:, None]
        w = np.maximum(w, suave(-2, -14, p[:, 1])[:, None] * fuerza)
        return unit(f(p, n, u, g) * (1 - w) + ABAJO * w)
    return g_


def de_raya(x0, atras=.4, abajo=.4):
    """Se peina hacia los lados desde una raya (en x = x0), y junto a la cara se va hacia atrás
    para dejarla despejada."""
    def f(p, n, u, g):
        s = np.tanh((p[:, 0] - x0) / 2.5)[:, None]
        cara = (suave(3, 11, p[:, 2]) * suave(13, 4, p[:, 1]))[:, None]
        return tangente(LADO * s + ATRAS * (atras + 1.6 * cara) + ABAJO * abajo, n)
    return f


def despeja(y0=3.5, z0=6.5):
    """Corta lo que caería delante de la cara (más abajo de las cejas)."""
    return lambda p, g: (p[:, 2] > z0) & (p[:, 1] < y0)


def hacia(punto, radio):
    """Se peina hacia un punto (donde se amarra) y ahí termina."""
    o = np.asarray(punto, float)
    f = lambda p, n, u, g: unit(tangente(o - p, n) * 1.0 + (o - p) / np.maximum(np.linalg.norm(o - p, axis=1, keepdims=True), 1) * .5)
    h = lambda p, g: np.linalg.norm(p - o, axis=1) < radio
    return f, h


def corte_y(y0, var=1.2, fn=None):
    """Corte a la altura y0 (con algo de desorden en las puntas)."""
    def c(p, g):
        if not hasattr(g, '_var'):
            g._var = np.random.default_rng(len(g.raiz)).normal(0, var, len(g.raiz))
        y = y0 if fn is None else fn(p)
        return p[:, 1] < y + g._var
    return c


def flequillo_filtro(z=12, y=8.5):
    return lambda p: (p[:, 2] > z) & (p[:, 1] > y)


def aleatorio(rng, a, b, n):
    return rng.uniform(a, b, n)


def grupos_cortos(rng, k, estilo):
    """Peinados del chamo."""
    gs = []
    if estilo == 'corto':
        n = int(5200 * k)
        r, nr = raices(rng, n)
        alto = rng.uniform(.15, 1.5, n)
        arriba = suave(4, 15, r[:, 1])
        largo = 3.2 + 3.2 * arriba + rng.uniform(-.6, .6, n)
        f = lambda p, n_, u, g: unit(tangente(FRENTE * .9 + ARRIBA * .25 + LADO * .25, n_) * 1 + n_ * .32)
        lados = lambda p, n_, u, g: unit(tangente(ABAJO * .8 + ATRAS * .5, n_) + n_ * .08)
        flu = mezcla_flujos(lambda p: suave(8, 4, p[:, 1]) + 0 * p[:, 0], f, lados)
        gs.append(Grupo(r, nr, largo, alto, flu, rigidez=.82, peso=.03, pasos=14, mechones=int(380 * k), junta=.6, frizz=.1, sueltos=.01))
    elif estilo == 'explorador':
        n = int(5600 * k)
        r, nr = raices(rng, n)
        alto = rng.uniform(.2, 2.6, n)
        fleco = (r[:, 2] > 9) & (r[:, 1] > 5)
        arriba = suave(2, 16, r[:, 1])
        largo = np.where(fleco, rng.uniform(10, 14, n), 6 + 7 * arriba + rng.uniform(-1.5, 1.5, n))
        atras_ = lambda p, n_, u, g: unit(tangente(ATRAS * 1.0 + ARRIBA * .22 - LADO * .12, n_) + n_ * (.38 - .3 * u[:, None]))
        cara = lambda p, n_, u, g: unit(tangente(FRENTE * .45 + ABAJO * .9 + LADO * .55, n_) + n_ * .14)
        flu = mezcla_flujos(lambda p: (suave(6, 11, p[:, 2]) * suave(3, 8, p[:, 1])), atras_, cara)
        gs.append(Grupo(r, nr, largo, alto, flu, rigidez=.86, peso=.05, pasos=20, mechones=int(85 * k), junta=.88, curva_junta=.9, frizz=.12, sueltos=.025))
    elif estilo == 'copete':
        n = int(5600 * k)
        r, nr = raices(rng, n)
        ola = (r[:, 2] > -2) & (r[:, 1] > 11)
        alto = np.where(ola, rng.uniform(.4, 4.5, n), rng.uniform(.1, 1.0, n))
        largo = np.where(ola, rng.uniform(13, 18, n) * suave(-4, 12, r[:, 2]) + 5, rng.uniform(3.5, 5, n))

        def f(p, n_, u, g):
            sube = unit(n_ * (1.1 - 1.3 * u[:, None]) + FRENTE * (.7 - 1.4 * u[:, None]) + ATRAS * .4 * u[:, None])
            lisa = unit(tangente(ATRAS * .9 + ABAJO * .5, n_) + n_ * .03)
            w = ((p[:, 1] > 9) & (g.raiz_ola)).astype(float)[:, None]
            return unit(sube * w + lisa * (1 - w))
        g = Grupo(r, nr, largo, alto, f, rigidez=.7, peso=.0, pasos=22, mechones=int(160 * k), junta=.72, frizz=.08, sueltos=.015)
        g.raiz_ola = ola
        gs.append(g)
    elif estilo == 'rizos':
        n = int(5200 * k)
        r, nr = raices(rng, n, margen=-1)
        alto = rng.uniform(.3, 3.4, n)
        largo = rng.uniform(5.5, 8.5, n)
        f = lambda p, n_, u, g: unit(n_ * .75 + tangente(ARRIBA * .3 + FRENTE * .15, n_))
        gs.append(Grupo(r, nr, largo, alto, f, rigidez=.75, peso=.04, pasos=26, mechones=int(520 * k), junta=.8, curva_junta=.7,
                        rizo=(1.05, 2.6), frizz=.16, sueltos=.03))
    elif estilo == 'largo':
        n = int(6800 * k)
        r, nr = raices(rng, n)
        alto = rng.uniform(.2, 2.8, n)
        fleco = (r[:, 2] > 11) & (r[:, 1] > 8)
        largo = np.where(fleco, rng.uniform(14, 18, n), 36 + rng.uniform(-3, 3, n))
        lado = de_raya(-7, .6, .3)
        cara = lambda p, n_, u, g: unit(tangente(LADO * 1.0 + ABAJO * .5 + FRENTE * .15, n_) + n_ * .08)
        flu = cae(mezcla_flujos(lambda p: suave(9, 13, p[:, 2]) * suave(6, 10, p[:, 1]), lado, cara), .25, .75)
        g = Grupo(r, nr, largo, alto, flu, rigidez=.72, peso=.06, pasos=30, mechones=int(170 * k), junta=.55, ondas=(.6, 15),
                  corte=corte_y(-36, 1.6), hasta=despeja(4.5), frizz=.14, sueltos=.02)
        gs.append(g)
    return gs


def flequillo_nina(rng, k):
    """El flequillo de lado de la chama, en mechones finos que caen hacia la cara."""
    n = int(2200 * k)
    r, nr = raices(rng, n, flequillo_filtro(9, 6))
    alto = rng.uniform(.6, 2.6, n)
    largo = rng.uniform(12, 16, n)
    f = lambda p, n_, u, g: unit(tangente(LADO * .95 + ABAJO * .7 + FRENTE * .35, n_) + n_ * .16)
    return Grupo(r, nr, largo, alto, f, rigidez=.8, peso=.04, pasos=18, mechones=int(22 * k), junta=.7, frizz=.06,
                 corte=corte_y(3.5, 1.4), sueltos=.02)


def mechitas(rng, k, largo=15, y_hasta=-20):
    """Pelitos sueltos que enmarcan la cara junto a las sienes."""
    n = int(220 * k)
    r, nr = raices(rng, n, lambda p: (np.abs(np.arctan2(p[:, 0], p[:, 2])) > .95) & (np.abs(np.arctan2(p[:, 0], p[:, 2])) < 1.3) & (p[:, 1] > 0) & (p[:, 1] < 9))
    f = lambda p, n_, u, g: unit(tangente(ABAJO + FRENTE * .25, n_) + n_ * .05)
    return Grupo(r, nr, rng.uniform(largo * .7, largo, n), rng.uniform(.4, 1.4, n), f, rigidez=.7, peso=.15, pasos=18, mechones=int(12 * k),
                 junta=.7, ondas=(.8, 9), frizz=.2, sueltos=.08, corte=corte_y(y_hasta, 2))


def _en_cuero(d, sobre=1.0):
    p, n = cuero(unit(np.array([d], float)))
    return p[0] + n[0] * sobre


# Donde se amarra la cola de caballo: atrás, arriba y un poco hacia este lado, en el borde
# de la cabeza (así se ve el lazo).
AMARRE_COLA = _en_cuero((-.5, .5, -.75))


def amarrado(rng, k, punto, radio=1.8, n=6500, filtro=None):
    f, h = hacia(punto, radio)
    r, nr = raices(rng, int(n * k), filtro)
    alto = rng.uniform(.1, 1.3, len(r))
    largo = np.linalg.norm(r - punto, axis=1) * 1.6 + 4
    return Grupo(r, nr, largo, alto, f, rigidez=.55, peso=.0, pasos=24, mechones=int(140 * k), junta=.25, frizz=.05, sueltos=.01, hasta=h)


def melena_larga(rng, k, estilo):
    n = int(8200 * k)
    sin_fleco = lambda p: ~((p[:, 2] > 10.5) & (p[:, 1] > 9))
    r, nr = raices(rng, n, sin_fleco)
    alto = rng.uniform(.25, 3.6 if estilo == 'rizado' else 2.8, n)
    if estilo == 'ondas':
        raya = np.array([0, 22, 6.])
    elif estilo == 'rizado':
        raya = np.array([-6, 21, 4.])
    else:
        raya = np.array([0, 13, -15.])
    # El mechón de aquí cae por delante del hombro.
    adelante = (r[:, 0] < -9) & (r[:, 2] > -3)
    fn_corte = lambda p: np.where(p[:, 2] > -1, -52.0, -64.0 - 5 * np.cos(np.clip(p[:, 0] / 18, -1.5, 1.5)))
    largo = 95 + rng.uniform(-4, 4, n)
    flu_cab = lejos_de(raya, mas=lambda p: ATRAS * .45 + ABAJO * .5) if estilo == 'lacio' else de_raya(raya[0], .5, .5)

    def flu(p, n_, u, g):
        base = cae(flu_cab, .05, .3)(p, n_, u, g)
        # Detrás de la espalda; las de adelante, delante del hombro.
        sigue = np.where(g.adelante[:, None], FRENTE * .35 + LADO * .05, ATRAS * .3)
        w = suave(-8, -22, p[:, 1])[:, None]
        return unit(base + sigue * w)
    ondas = {'ondas': (1.7, 15.), 'rizado': (0., 1.), 'lacio': (.15, 30.)}[estilo]
    rizo = (1.7, 7.5) if estilo == 'rizado' else (0., 1.)
    g = Grupo(r, nr, largo, alto, flu, rigidez=.65, peso=.05, pasos=46, mechones=int((150 if estilo == 'rizado' else 130) * k),
              junta=.7 if estilo == 'rizado' else .5, ondas=ondas, rizo=rizo, frizz=.18 if estilo != 'lacio' else .1,
              corte=corte_y(0, 2.2, fn_corte), hasta=despeja(1.5, 8), sueltos=.025)
    g.adelante = adelante
    return g


def grupos_nina(rng, k, estilo):
    gs = []
    if estilo == 'cola':
        G = AMARRE_COLA
        gs.append(amarrado(rng, k, G, 2.0, filtro=lambda p: ~((p[:, 2] > 9) & (p[:, 1] > 6))))
        gs += [flequillo_nina(rng, k), mechitas(rng, k)]
        # La cola: sale del lazo hacia atrás, sube un poco y cae.
        n = int(3800 * k)
        sale = unit(G - CRANEO[0])
        dsk = rng.normal(size=(n, 3)) * 1.25
        dsk -= (dsk @ sale)[:, None] * sale
        r = G + dsk + sale * .8
        nr = np.broadcast_to(sale, r.shape).copy()

        def f(p, n_, u, g):
            uu = u[:, None]
            return unit(ATRAS * np.maximum(1.25 - 1.6 * uu, .3) - LADO * .25 + ARRIBA * np.maximum(.55 - 2 * uu, 0) + ABAJO * np.minimum(1.7 * uu, 1))
        g = Grupo(r, nr, rng.uniform(36, 44, n), np.full(n, .5), f, rigidez=.7, peso=np.zeros(n) + .035, pasos=34, mechones=int(46 * k),
                  junta=.5, curva_junta=1.4, ondas=(.9, 16), frizz=.16, sueltos=.03, capa='cola',
                  d0=unit(np.array([-.2, .6, -1.]) + sale * .3 + dsk * .12))
        gs.append(g)
    elif estilo == 'trenza':
        G = np.array([-9.5, 1.5, -18.0])
        gs.append(amarrado(rng, k, G, 2.0, filtro=lambda p: ~((p[:, 2] > 9) & (p[:, 1] > 6))))
        gs += [flequillo_nina(rng, k), mechitas(rng, k)]
    elif estilo == 'monos':
        B1, B2 = np.array([-8.5, 18.5, -7.]), np.array([9.5, 19.5, -2.])
        f1, h1 = hacia(B1, 2.4)
        f2, h2 = hacia(B2, 2.4)
        n = int(4400 * k)
        r, nr = raices(rng, n, lambda p: ~((p[:, 2] > 9) & (p[:, 1] > 6)))
        lado = (r[:, 0] - (r[:, 2] - 4) * .35) > 0
        for sel, (f, h, B) in ((~lado, (f1, h1, B1)), (lado, (f2, h2, B2))):
            rr, nn = r[sel], nr[sel]
            gs.append(Grupo(rr, nn, np.linalg.norm(rr - B, axis=1) * 1.6 + 4, rng.uniform(.1, .9, len(rr)), f, rigidez=.55, peso=0., pasos=24,
                            mechones=int(70 * k), junta=.25, frizz=.05, sueltos=.01, hasta=h))
        gs += [flequillo_nina(rng, k), mechitas(rng, k, 13, -14)]
    elif estilo == 'melena':
        n = int(7600 * k)
        r, nr = raices(rng, n)
        alto = rng.uniform(.3, 3.6, n)
        fleco = (r[:, 2] > 9) & (r[:, 1] > 6)
        flu_cab = de_raya(1.5, .45, .4)
        cortina = lambda p, n_, u, g: unit(tangente(LADO * np.sign(p[:, :1] - 1.5) * 1.1 + ABAJO * .8 + FRENTE * .2, n_) + n_ * .1)
        flu = cae(mezcla_flujos(lambda p: suave(8, 12, p[:, 2]) * suave(5, 9, p[:, 1]), flu_cab, cortina), .2, .6)
        gs.append(Grupo(r, nr, np.where(fleco, 18, 52) + rng.uniform(-3, 3, n), alto, flu, rigidez=.68, peso=.05, pasos=34,
                        mechones=int(150 * k), junta=.55, ondas=(1.0, 17), frizz=.15, sueltos=.025,
                        corte=corte_y(0, 1.8, lambda p: np.where(p[:, 2] > 4, -40.0, -46.0)), hasta=despeja(2.5)))
    elif estilo == 'bob':
        n = int(6800 * k)
        r, nr = raices(rng, n)
        alto = rng.uniform(.3, 2.6, n)
        fleco = (r[:, 2] > 11) & (r[:, 1] > 9.5)
        flu_cab = de_raya(-5, .3, .6)

        def recto(p, n_, u, g):
            return unit(tangente(FRENTE * .5 + ABAJO + LADO * .08, n_) + n_ * .06)

        def flu(p, n_, u, g):
            v = cae(mezcla_flujos(lambda q: suave(10, 13.5, q[:, 2]) * suave(8, 11, q[:, 1]), flu_cab, recto), .1, .5)(p, n_, u, g)
            # Las puntas se meten hacia el cuello.
            adentro = -unit(p * np.array([1, 0, 1]) + np.array([0, 0, 1.5]))
            return unit(v + adentro * suave(-14, -24, p[:, 1])[:, None] * .7)
        gs.append(Grupo(r, nr, np.where(fleco, 14, 44) + rng.uniform(-1, 1, n), alto, flu, rigidez=.7, peso=.04, pasos=30,
                        mechones=int(220 * k), junta=.35, frizz=.07, sueltos=.012,
                        corte=corte_y(0, .5, lambda p: np.where((p[:, 2] > 11) & (p[:, 1] > 0), 6.0, -26.5 + np.clip(-p[:, 2], 0, 20) * .12))))
    elif estilo in ('lacio', 'ondas', 'rizado'):
        gs.append(melena_larga(rng, k, estilo))
        if estilo == 'lacio':
            n = int(1300 * k)
            r, nr = raices(rng, n, flequillo_filtro(10.5, 9))
            f = lambda p, n_, u, g: unit(tangente(FRENTE * .5 + ABAJO + LADO * .05, n_) + n_ * .08)
            gs.append(Grupo(r, nr, rng.uniform(13, 15, n), rng.uniform(.4, 2, n), f, rigidez=.75, peso=.03, pasos=16,
                            mechones=int(45 * k), junta=.5, frizz=.08, corte=corte_y(6.0, 1.1), sueltos=.02))
        elif estilo == 'ondas':
            n = int(1300 * k)
            r, nr = raices(rng, n, flequillo_filtro(10.5, 9))
            f = lambda p, n_, u, g: unit(tangente(LADO * np.sign(p[:, :1] + 1e-3) * 1.3 + ABAJO * .8 + FRENTE * .2, n_) + n_ * .1)
            gs.append(Grupo(r, nr, rng.uniform(16, 20, n), rng.uniform(.4, 2, n), f, rigidez=.75, peso=.05, pasos=18,
                            mechones=int(30 * k), junta=.55, ondas=(.8, 12), frizz=.1, corte=corte_y(1, 2), hasta=despeja(3, 9), sueltos=.02))
        else:
            gs += [flequillo_nina(rng, k), mechitas(rng, k, 18, -26)]
    return gs


def trenza(rng, k):
    """Tres manojos que se cruzan, de la nuca hacia abajo por la espalda, y el pincel de la punta."""
    G = np.array([-9.5, 1.5, -18.0])
    S, Lt = 70, 44.
    # El eje: cae desde la nuca, pegado a la espalda.
    eje = [G + np.array([-.6, -.8, -1.4])]
    d = unit(np.array([-.35, -1, -1.1]))
    for i in range(S):
        d = unit(d * .88 + ABAJO * .12 + ATRAS * .035 - LADO * .01)
        q = choca((eje[-1] + d * Lt / S)[None], np.array([1.8]))[0]
        d = unit(q - eje[-1])
        eje.append(q)
    eje = np.array(eje)
    s = np.linspace(0, Lt, S + 1)
    T = unit(np.gradient(eje, axis=0))
    B1 = unit(np.cross(T, FRENTE))
    B2 = np.cross(T, B1)
    w = 2 * np.pi / 7.5
    nb = int(260 * k)
    hebras = []
    for b in range(3):
        ph = s * w + b * 2 * np.pi / 3
        ancho = 2.0 * (1 - .25 * s / Lt) * suave(0, 4, s)
        c = eje + B1 * (np.sin(ph) * ancho)[:, None] + B2 * (np.sin(2 * ph) * ancho * .45)[:, None]
        rb = 1.45 * (1 - .3 * s / Lt) * (.55 + .45 * suave(0, 3, s))
        disco = rng.normal(size=(nb, 2)) * .5
        disco /= np.maximum(1, np.linalg.norm(disco, axis=1, keepdims=True))
        tw = (s * .25)[None]
        ox = disco[:, :1] * np.cos(tw) - disco[:, 1:] * np.sin(tw)
        oy = disco[:, :1] * np.sin(tw) + disco[:, 1:] * np.cos(tw)
        P = c[None] + (B1[None] * ox[..., None] + B2[None] * oy[..., None]) * rb[None, :, None]
        hebras.append(P)
    P = np.concatenate(hebras)
    # Se corta antes del lazo; la punta suelta va aparte.
    lazo_i = int(S * .86)
    P = P[:, :lazo_i + 1]
    n = int(500 * k)
    punta0 = eje[lazo_i] + rng.normal(size=(n, 3)) * .6
    dirs = unit(T[lazo_i] + rng.normal(size=(n, 3)) * .22)
    L = rng.uniform(5, 8.5, n)
    tt = np.linspace(0, 1, 10)
    Q = punta0[:, None] + dirs[:, None] * (L[:, None, None] * tt[None, :, None]) + ABAJO * (tt ** 2 * 1.2)[None, :, None]
    return P, Q, eje[lazo_i]


def bolita(rng, k, B, radio):
    """Un moño: el pelo enrollado sobre sí mismo."""
    n = int(900 * k)
    S = 30
    th0 = rng.uniform(0, 2 * np.pi, n)
    e1 = unit(rng.normal(size=(n, 3)))
    e2 = unit(np.cross(e1, unit(rng.normal(size=(n, 3)))))
    vuelta = rng.uniform(1.1, 1.8, n) * np.pi
    t = np.linspace(0, 1, S)[None]
    th = th0[:, None] + vuelta[:, None] * t
    r = radio * (rng.uniform(.88, 1.04, n)[:, None] - .06 * t)
    P = B + (e1[:, None] * np.cos(th)[..., None] + e2[:, None] * np.sin(th)[..., None]) * r[..., None]
    return P


# ------------------------------------------------------------------ Un peinado entero
def hacer(arg):
    estilo, borrador, carpeta = arg
    t0 = time.time()
    rng = np.random.default_rng(sum(map(ord, estilo)) * 7919)
    k = .35 if borrador else 1.0
    ss = 2 if borrador else 3
    nina = estilo in NINA
    gs = grupos_nina(rng, k, estilo) if nina else grupos_cortos(rng, k, estilo)
    hebras = []  # (P (n, S, 3), u (n, S), alto (n,), cola bool, brillo)
    for g in gs:
        P, fin, u = peinar(g, rng)
        # Lo de después del corte no se dibuja.
        idx = np.arange(P.shape[1])[None]
        u = np.where(idx > fin[:, None], np.nan, u)
        hebras.append((P, u, g.alto, g.capa == 'cola', g.brillo))
    extra = {}
    if estilo == 'trenza':
        P, Q, lazo = trenza(rng, k)
        n1 = len(P)
        hebras.append((P, np.broadcast_to(np.linspace(.3, 1, P.shape[1]), P.shape[:2]).copy(), np.full(n1, 1.2), False, 1.))
        hebras.append((Q, np.broadcast_to(np.linspace(.6, 1, Q.shape[1]), Q.shape[:2]).copy(), np.full(len(Q), 1.), False, 1.))
        extra['lazo'] = lazo
    if estilo == 'cola':
        extra['lazo'] = AMARRE_COLA + unit(AMARRE_COLA - CRANEO[0]) * 1.2
    if estilo == 'monos':
        for B in (np.array([-8.5, 18.5, -7.]), np.array([9.5, 19.5, -2.])):
            c = B + unit(B - CRANEO[0]) * 3.6
            P = bolita(rng, k, c, 5.6)
            hebras.append((P, np.full(P.shape[:2], .8), np.full(len(P), 2.5), False, 1.))
    # Todos los tramos juntos.
    segs = []
    for P, u, alto, cola, brillo in hebras:
        n, S = P.shape[:2]
        A, B = P[:, :-1].reshape(-1, 3), P[:, 1:].reshape(-1, 3)
        uu = u[:, 1:].reshape(-1)
        ok = ~np.isnan(uu) & (np.linalg.norm(B - A, axis=1) > 1e-4)
        tinte = np.repeat(rng.uniform(.84, 1.12, n) * np.where(rng.random(n) < .05, 1.25, 1), S - 1)
        al = np.repeat(alto, S - 1)
        segs.append(dict(A=A[ok], B=B[ok], u=uu[ok], alto=al[ok], tinte=tinte[ok], cola=np.full(ok.sum(), cola), brillo=np.full(ok.sum(), brillo)))
    D = {key: np.concatenate([s[key] for s in segs]) for key in segs[0]}
    M = (D['A'] + D['B']) / 2
    T = unit(D['B'] - D['A'])
    dif, s1, s2 = sombrear(M, T, D['u'], D['alto'], D['brillo'], D['tinte'], .045)
    vis = ~oculto(M)
    Xa, Ya, _ = proy(D['A'])
    Xb, Yb, _ = proy(D['B'])
    Xm, Ym, Zm = proy(M)
    capa = capas_de(M, Xm, Ym, D['cola'])
    gros = .3 - .1 * np.clip(D['u'], 0, 1)
    seg = np.stack([Xa, Ya, Xb, Yb, np.clip(dif / 1.6, 0, 1), np.clip(s1, 0, 1), np.clip(s2, 0, 1), Zm, gros], 1)
    # Cuero cabelludo: un fondo oscuro debajo del pelo, para que no se vea la piel entre hebras.
    base, bnr = raices(np.random.default_rng(3), int(14000 * k), margen=1.2)
    if estilo in ('monos', 'cola', 'trenza'):
        base, bnr = base, bnr
    bvis = ~oculto(base + bnr * .3) & ((bnr * unit(OJO_H - base)).sum(1) > .05)
    base = base[bvis]
    bX, bY, bZ = proy(base)
    datos = {}
    anclas = {}
    for tapada in (False, True):
        quita = dentro_casco(M) if tapada else np.zeros(len(M), bool)
        for nombre in ('atras', 'lejos', 'arriba', 'cola'):
            sel = vis & (capa == nombre) & ~quita
            if sel.sum() < 30:
                continue
            s = seg[sel]
            xs = np.r_[s[:, 0], s[:, 2]]
            ys = np.r_[s[:, 1], s[:, 3]]
            caja = (xs.min() - 2, ys.min() - 2, xs.max() + 2, ys.max() + 2)
            im = pintar(s, caja, ss, 1.0)
            if nombre == 'arriba':
                # El fondo va debajo de todo.
                bq = ~dentro_casco(base) if tapada else np.ones(len(base), bool)
                fondo = Image.new('RGBA', im.size, (0, 0, 0, 0))
                puntos(ImageDraw.Draw(fondo), bX[bq], bY[bq], caja, ESC * ss, [(int(255 * .3), 0, 0, 255)] * int(bq.sum()), ESC * ss * .45)
                im = Image.alpha_composite(fondo, im)
            a = reducir(im, ss)
            px, cj = recortar(a, caja)
            if px is None:
                continue
            n = f'{estilo}_{nombre}' + ('_t' if tapada else '')
            Image.fromarray(px).save(os.path.join(carpeta, n + '.webp'), lossless=True, quality=100, method=4 if borrador else 6)
            datos[n] = cj
    # Dónde se mece el pelo de atrás (la nuca) y la cola (su lazo), en pantalla.
    for nombre, p in (('nuca', np.array([0, -12., -16])), *extra.items()):
        X, Y, _ = proy(p[None])
        anclas[f'{estilo}_{nombre}'] = (float(X[0]), float(Y[0]))
    print(f'{estilo}: {len(seg)} tramos, {time.time() - t0:.0f}s', flush=True)
    return datos, anclas


CHAMO = ['explorador', 'corto', 'copete', 'rizos', 'largo']
NINA = ['cola', 'melena', 'trenza', 'bob', 'monos', 'lacio', 'ondas', 'rizado']

if __name__ == '__main__':
    borrador = '-b' in sys.argv
    pide = [a for a in sys.argv[1:] if a != '-b'] or CHAMO + NINA
    raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    sal = os.path.join(raiz, 'assets', 'peinados')
    os.makedirs(sal, exist_ok=True)
    with Pool(4) as pool:
        res = pool.map(hacer, [(e, borrador, sal) for e in pide], chunksize=1)
    arch = os.path.join(raiz, 'lib', 'peinados_datos.dart')
    datos, anclas = {}, {}
    import re
    if os.path.exists(arch):
        txt = open(arch, encoding='utf8').read()
        a, b = txt.split('datosAnclas')
        for m in re.finditer(r"'(\w+)': \(([^)]*)\)", a):
            datos[m[1]] = tuple(float(v) for v in m[2].split(','))
        for m in re.finditer(r"'(\w+)': \(([^)]*)\)", b):
            anclas[m[1]] = tuple(float(v) for v in m[2].split(','))
    for e in pide:
        datos = {n: v for n, v in datos.items() if not n.startswith(e + '_')}
        anclas = {n: v for n, v in anclas.items() if not n.startswith(e + '_')}
    for d, a in res:
        datos.update(d)
        anclas.update(a)
    for f in os.listdir(sal):
        if f.endswith('.webp') and f[:-5] not in datos:
            os.remove(os.path.join(sal, f))
    with open(arch, 'w', encoding='utf8', newline='\n') as f:
        f.write('// Generado por tool/peinados.py: no editar a mano.\n\n')
        f.write('/// Dónde va cada capa de cada peinado: izquierda, arriba (desde el centro del cráneo), ancho y alto.\n')
        f.write('const datosPeinados = <String, (double, double, double, double)>{\n')
        for n in sorted(datos):
            f.write(f"  '{n}': ({', '.join(f'{v:.2f}' for v in datos[n])}),\n")
        f.write('};\n\n')
        f.write('/// Puntos de cada peinado (desde el eje y el centro del cráneo, hacia arriba): la nuca, el lazo...\n')
        f.write('const datosAnclas = <String, (double, double)>{\n')
        for n in sorted(anclas):
            f.write(f"  '{n}': ({', '.join(f'{v:.2f}' for v in anclas[n])}),\n")
        f.write('};\n')
