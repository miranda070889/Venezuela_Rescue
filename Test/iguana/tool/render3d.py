"""Trazador de rayos mínimo (distancias con signo, numpy) para los cascos del juego.

Espacio del casco: x a la derecha, y arriba, z hacia el frente de la cara; una unidad es un
punto del dibujo del héroe y el origen es el centro de la cabeza a la altura del borde.
"""
import numpy as np

F = np.float32


def col(h):
    return np.array([(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255], F) ** 2.2


def rot(eje, g):
    a = np.radians(g)
    c, s = np.cos(a), np.sin(a)
    return np.array({
        'x': [[1, 0, 0], [0, c, -s], [0, s, c]],
        'y': [[c, 0, s], [0, 1, 0], [-s, 0, c]],
        'z': [[c, -s, 0], [s, c, 0], [0, 0, 1]],
    }[eje], F)


# ------------------------------------------------------------------ Distancias
def largo(*v):
    return np.sqrt(sum(a * a for a in v))


def elip(p, r, o=(0, 0, 0)):
    q = p - np.array(o, F)
    r = np.array(r, F)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.linalg.norm(q / (r * r), axis=1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-6)


def esfera(p, r, o):
    return np.linalg.norm(p - np.array(o, F), axis=1) - r


def capsula(p, a, b, ra, rb=None):
    """Cápsula de a a b que se afina de ra a rb."""
    rb = ra if rb is None else rb
    a, b = np.array(a, F), np.array(b, F)
    d = b - a
    h = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(p - a - h[:, None] * d, axis=1) - (ra + (rb - ra) * h)


def caja(p, m, r=0.0, o=(0, 0, 0)):
    q = np.abs(p - np.array(o, F)) - (np.array(m, F) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - r


def toro(p, rx, rz, g, o=(0, 0, 0), gy=None):
    """Anillo ovalado acostado, de grosor g (y gy de alto)."""
    q = p - np.array(o, F)
    k = np.hypot(q[:, 0] / rx, q[:, 2] / rz)
    m = np.hypot(q[:, 0] / rx ** 2, q[:, 2] / rz ** 2) / np.maximum(k, 1e-4)
    d = (k - 1) / np.maximum(m, 1e-4)
    if gy is None:
        return np.hypot(d, q[:, 1]) - g
    a, b = np.abs(d) - g * .5, np.abs(q[:, 1]) - gy + g * .5
    return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - g * .5


def radial(p, rx, rz):
    """Distancia horizontal a un óvalo rx × rz (negativa adentro)."""
    k = np.hypot(p[:, 0] / rx, p[:, 2] / rz)
    m = np.hypot(p[:, 0] / rx ** 2, p[:, 2] / rz ** 2) / np.maximum(k, 1e-4)
    return (k - 1) / np.maximum(m, 1e-4)


def mezcla(a, b, k):
    """Unión suave."""
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * .25


def corte(a, b, k=.6):
    """Intersección suave."""
    return -mezcla(-a, -b, k)


def curva(a, b, c, n):
    """Puntos de una curva de Bézier de tres puntos."""
    t = np.linspace(0, 1, n)[:, None]
    a, b, c = (np.array(v, float) for v in (a, b, c))
    return (1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c


def cuerno(p, a, b, c, r0, r1, n=9):
    pts = curva(a, b, c, n)
    rs = np.linspace(r0, r1, n)
    d = None
    for i in range(n - 1):
        e = capsula(p, pts[i], pts[i + 1], rs[i], rs[i + 1])
        d = e if d is None else np.minimum(d, e)
    return d


def estrella2(x, y, r, n=5, m=.42):
    """Estrella plana (negativa adentro), con una punta hacia arriba."""
    a = np.pi / n
    ang = np.abs((np.arctan2(x, y) + a) % (2 * a) - a)
    q = np.hypot(x, y)
    px, py = q * np.sin(ang), q * np.cos(ang)
    # Lado entre la punta (0, r) y el valle.
    vx, vy = r * m * np.sin(a), r * m * np.cos(a)
    ex, ey = vx, vy - r
    nx, ny = -ey, ex
    l = np.hypot(nx, ny)
    return (px * nx + (py - r) * ny) / l


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# Ruido suave para telas, cuero y camuflaje.
_tab = np.random.default_rng(7).random((32, 32, 32)).astype(F)


def ruido(p, e=1.0):
    q = p * e + 100
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                r = r + w * _tab[(i[:, 0] + dx) % 32, (i[:, 1] + dy) % 32, (i[:, 2] + dz) % 32]
    return r


def nubes(p, e=1.0):
    return (ruido(p, e) * .55 + ruido(p, e * 2.1) * .3 + ruido(p, e * 4.3) * .15)


# ------------------------------------------------------------------ Materiales
class Mat:
    """color: entero o función(p, n) -> rgb lineal. bulto: función(p) -> relieve fino."""

    def __init__(self, color, brillo=.25, dureza=24, metal=0., bulto=None, luz=0., borde=.25, hueco=False):
        self.color, self.brillo, self.dureza, self.metal = color, brillo, dureza, metal
        self.bulto, self.luz, self.borde = bulto, luz, borde
        # Hueco: tapa y da sombra, pero no se ve (deja ver lo que el juego pinta debajo).
        self.hueco = hueco


def entorno(r):
    """Lo que reflejan los metales y vidrios: cielo claro, horizonte oscuro, suelo cálido."""
    y = r[:, 1]
    cielo = np.array([.62, .80, 1.0], F)
    alto = np.array([1.15, 1.15, 1.1], F)
    suelo = np.array([.34, .24, .16], F)
    osc = np.array([.10, .11, .15], F)
    a = suave(.05, .55, y)[:, None]
    b = suave(.5, .95, y)[:, None]
    s = suave(-.05, -.7, y)[:, None]
    c = osc * (1 - a) + cielo * a
    c = c * (1 - b) + alto * b
    c = c * (1 - s) + suelo * s
    # Una ventana de luz arriba a la izquierda.
    v = np.maximum(r @ np.array([-.50, .62, .60], F), 0) ** 22
    return c + v[:, None] * 1.9


# ------------------------------------------------------------------ Cámara y luz
LUZ = np.array([-.48, .74, .56], F)
LUZ /= np.linalg.norm(LUZ)
OJO = 300.0  # Distancia de la cámara: perspectiva suave.

# Cabeza (tapa lo que queda detrás y recibe la sombra), en el espacio de la cabeza.
# Con casco, el pelo va aplastado (chica); con adornos, va el pelo completo (con_pelo).
CHICA = [((0, 2, -1), (19.6, 15, 20)), ((0, -9, 0), (17.6, 24, 18))]
CON_PELO = [((0, 5, -2), (20.4, 20.5, 21.5)), ((0, -9, 0), (17.6, 27, 18))]


def cabeza(p, forma=CHICA):
    d = None
    for o, r in forma:
        e = elip(p, r, o)
        d = e if d is None else np.minimum(d, e)
    return d


# La cabeza va girada 36° hacia adelante (igual que el rostro, lib/arte_rostro.dart), se ve un
# poco desde arriba y el casco va apenas echado hacia atrás y ladeado.
GIRO, ALTO, ATRAS, LADEO = 36, 12, 6, -3


def proyecta(p):
    """Dónde se ve en pantalla un punto del casco."""
    q = rot('x', ALTO) @ rot('y', GIRO) @ rot('x', -ATRAS) @ rot('z', LADEO) @ np.array(p, F)
    k = OJO / (OJO - q[2])
    return float(q[0] * k), float(10 + (q[1] - 10) * k)


def _bezier(a, b, c, d, n=12):
    t = np.linspace(0, 1, n)[:, None]
    a, b, c, d = (np.array(v, float) for v in (a, b, c, d))
    return (1 - t) ** 3 * a + 3 * t * (1 - t) ** 2 * b + 3 * t * t * (1 - t) * c + t ** 3 * d


# El contorno de la cara de lib/arte_rostro.dart (contornoCara), en puntos del dibujo.
_CARA = np.concatenate([_bezier(*seg) for seg in [
    ((8, -141), (20, -142), (27.6, -135), (27.8, -123)),
    ((27.8, -123), (27.8, -118.6), (26.2, -116.6), (26.2, -113.4)),
    ((26.2, -113.4), (26.2, -110.4), (27.6, -108.6), (27.4, -104.8)),
    ((27.4, -104.8), (27.2, -100.6), (25.4, -97.6), (24.4, -94.6)),
    ((24.4, -94.6), (23.2, -90.4), (20.6, -87.4), (16.6, -87.4)),
    ((16.6, -87.4), (9.6, -87.4), (1, -92.6), (-3.6, -99.4)),
    ((-3.6, -99.4), (-7.4, -104.6), (-9.8, -112), (-10, -122)),
    ((-10, -122), (-10, -134), (-3, -141), (8, -141)),
]])


def _en_cara(pts, sube):
    """Si cada punto del plano de la imagen cae dentro de la cara dibujada (ejeX = 8, centroY = -124)."""
    px, py = _CARA[:, 0] - 8, -_CARA[:, 1] - 124 - sube
    x, y = pts[:, 0:1], pts[:, 1:2]
    x0, y0, x1, y1 = px[None, :-1], py[None, :-1], px[None, 1:], py[None, 1:]
    cruza = ((y0 > y) != (y1 > y)) & (x < x0 + (y - y0) * (x1 - x0) / np.where(y1 == y0, 1e-9, y1 - y0))
    return cruza.sum(1) % 2 == 1


def render(partes, giro=GIRO, alto=ALTO, atras=ATRAS, ladeo=LADEO, caja_=(-60, -50, 60, 70), esc=4, ss=2,
           contorno=(.10, .07, .07), con_cabeza=True, forma=CHICA, sombra_cara=.5, sube=0, paso=.8):
    """partes: lista de (distancia, Mat). Devuelve (rgba uint8, caja) recortado.
    sube: cuánto más arriba va puesto, para que la visera no tape los ojos."""
    x0, y0, x1, y1 = caja_
    k = esc * ss
    W, H = int((x1 - x0) * k), int((y1 - y0) * k)
    xs = x0 + (np.arange(W) + .5) / k
    ys = y1 - (np.arange(H) + .5) / k
    X, Y = np.meshgrid(xs, ys)
    plano = np.stack([X.ravel(), Y.ravel(), np.zeros(W * H)], 1).astype(F)
    ojo = np.array([0, 10, OJO], F)
    dirv = plano - ojo
    dirv /= np.linalg.norm(dirv, axis=1, keepdims=True)
    # De la vista a la cabeza y de la cabeza al casco (inclinado un poco hacia atrás).
    Rc = rot('x', alto) @ rot('y', giro)
    Rg = rot('x', -atras) @ rot('z', ladeo)
    M = Rc @ Rg
    o_c = (ojo @ M).astype(F)
    d_c = (dirv @ M).astype(F)
    L = (LUZ @ M).astype(F)

    def mapa(p):
        d = np.stack([f(p) for f, _ in partes], 1)
        i = d.argmin(1)
        return d[np.arange(len(p)), i], i

    def solo(p):
        d = partes[0][0](p)
        for f, _ in partes[1:]:
            d = np.minimum(d, f(p))
        return d

    def dcab(p):
        return cabeza(p @ Rg.T + np.array([0, sube, 0], F), forma) if con_cabeza else np.full(len(p), 1e3, F)

    n = W * H
    t = np.full(n, OJO - 75, F)
    vivo = np.arange(n)
    golpe = np.zeros(n, bool)
    for it in range(150):
        p = o_c + d_c[vivo] * t[vivo, None]
        d = np.minimum(solo(p), dcab(p))
        hit = d < .03
        golpe[vivo[hit]] = True
        t[vivo] += np.maximum(d, .02) * paso
        sigue = ~hit & (t[vivo] < OJO + 80)
        vivo = vivo[sigue]
        if len(vivo) == 0:
            break
    gi = np.nonzero(golpe)[0]
    p = o_c + d_c[gi] * t[gi, None]
    dh, idx = mapa(p)
    es_cab = dcab(p) < dh
    # Lo del lado de allá (x > 0 en la cabeza) que baja del borde queda detrás de la mejilla:
    # donde está la cara dibujada no se ve (orejera, barboquejo, placas del otro lado).
    if con_cabeza:
        hc = p @ Rg.T
        hc[:, 1] += sube
        dentro = _en_cara(plano[gi], sube)
        oculto = ~es_cab & dentro & (hc[:, 0] > 4) & (hc[:, 1] < -1.5)
        gi, p, dh, idx, es_cab = gi[~oculto], p[~oculto], dh[~oculto], idx[~oculto], es_cab[~oculto]
    rgb = np.zeros((n, 3), F)
    alfa = np.zeros(n, F)

    def sombra(p, nrm):
        """Sombra suave hacia la luz."""
        o = p + nrm * .35
        r = np.ones(len(p), F)
        s = np.full(len(p), .25, F)
        v = np.arange(len(p))
        for _ in range(42):
            d = solo(o[v] + L * s[v, None])
            r[v] = np.minimum(r[v], np.clip(7 * d / s[v], 0, 1))
            s[v] += np.clip(d * .8, .25, 4)
            q = (r[v] > .01) & (s[v] < 75)
            v = v[q]
            if len(v) == 0:
                break
        return r * r * (3 - 2 * r)

    def oclusion(p, nrm, f):
        a = 0
        w = 1.
        for h in (.5, 1.3, 2.8, 5.2):
            a = a + np.maximum(h - f(p + nrm * h), 0) / h * w
            w *= .72
        return np.clip(1 - a * .36, 0, 1)

    e = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], F)

    # La cabeza: solo recibe la sombra del casco.
    cab = gi[es_cab]
    if len(cab) and sombra_cara:
        q = p[es_cab]
        nr = sum(v * dcab(q + v * .05)[:, None] for v in e)
        nr /= np.linalg.norm(nr, axis=1, keepdims=True)
        s = sombra(q, nr)
        ao = oclusion(q, nr, solo)
        osc = 1 - (.45 + .55 * s) * (.35 + .65 * ao)
        # La cara dibujada llega hasta cierto borde: cerca de él se desvanece.
        fac = np.clip(-(nr @ d_c[0]) * 2.2 - .25, 0, 1)
        # Más fuerte junto al borde del casco; los ojos quedan limpios.
        alto_ = (q @ Rg.T)[:, 1] + sube
        fac = fac * (.22 + .78 * suave(-15, -3, alto_)) * suave(-27, -17, alto_)
        rgb[cab] = np.array([.16, .045, .03], F)
        alfa[cab] = np.clip(osc * 1.1, 0, 1) * sombra_cara * fac

    ob = gi[~es_cab]
    q, ids = p[~es_cab], idx[~es_cab]
    prof = np.full(n, 1e3, F)
    prof[ob] = t[ob]
    parte = np.full(n, -1)
    parte[ob] = ids
    c = np.zeros((len(ob), 3), F)
    nr = sum(v * solo(q + v * .04)[:, None] for v in e)
    nr /= np.maximum(np.linalg.norm(nr, axis=1, keepdims=True), 1e-6)
    luz = sombra(q, nr)
    ao = oclusion(q, nr, lambda x: np.minimum(solo(x), dcab(x) + .6))
    for j, (_, m) in enumerate(partes):
        g = np.nonzero(ids == j)[0]
        if len(g) == 0:
            continue
        a, nn = q[g], nr[g]
        if m.bulto is not None:
            # Relieve fino: inclina la normal según la pendiente del bulto.
            b0 = m.bulto(a)
            gr = np.stack([(m.bulto(a + np.array(v, F) * .06) - b0) / .06 for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1))], 1)
            gr -= (gr * nn).sum(1, keepdims=True) * nn
            nn = nn - gr
            nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        base = m.color(a, nn) if callable(m.color) else np.broadcast_to(col(m.color), (len(g), 3))
        v = -d_c[ob[g]]
        nl = np.clip(nn @ L, 0, 1) * luz[g]
        nv = np.clip((nn * v).sum(1), 0, 1)
        h = v + L
        h /= np.linalg.norm(h, axis=1, keepdims=True)
        nw, vw = nn @ M.T, v @ M.T
        sky = .5 + .5 * nw[:, 1]
        amb = (np.array([.34, .40, .52], F) * sky[:, None] + np.array([.30, .20, .15], F) * (1 - sky[:, None])) * ao[g, None]
        sp = np.clip((nn * h).sum(1), 0, 1) ** m.dureza * luz[g]
        fr = (1 - nv) ** 4
        dif = base * (nl[:, None] * np.array([1.42, 1.34, 1.18], F) + amb)
        ref = 2 * nv[:, None] * nw - vw
        env = entorno(ref) * (.35 + .65 * ao[g, None])
        # Metal: refleja el entorno teñido. Lo demás: brillo blanco y un borde de luz.
        met = base * env * 1.25 + base * nl[:, None] * .55 + sp[:, None] * (.5 + base) * 1.2
        pla = dif + sp[:, None] * m.brillo * 2.2 + env * (m.brillo * (.07 + fr * .6))[:, None]
        pla += (fr * m.borde * ao[g])[:, None] * np.array([.55, .70, .95], F) * np.clip(nw[:, 1] * .6 + .6, 0, 1)[:, None]
        r = met * m.metal + pla * (1 - m.metal)
        if m.luz:
            r = r * (1 - m.luz) + base * 1.5 * m.luz
        c[g] = r
    # Tono de película suave y a sRGB.
    c = c * 1.04
    c = np.clip(c / (1 + np.maximum(c - .72, 0) * .75), 0, 1)
    rgb[ob] = c
    alfa[ob] = 1
    for j, (_, m) in enumerate(partes):
        if m.hueco:
            h = ob[ids == j]
            alfa[h] = 0
            parte[h] = -1

    rgb = np.clip(rgb, 0, 1) ** (1 / 2.2)
    R, A = rgb.reshape(H, W, 3), alfa.reshape(H, W)
    Z, P = prof.reshape(H, W), parte.reshape(H, W)
    lleno = P >= 0
    # Líneas finas donde una pieza tapa a otra (escalón de profundidad).
    g = max(1, int(round(k * .22)))
    esc_ = np.zeros((H, W), F)
    for dy, dx in ((g, 0), (-g, 0), (0, g), (0, -g)):
        Z2, L2 = np.roll(Z, (dy, dx), (0, 1)), np.roll(lleno, (dy, dx), (0, 1))
        esc_ = np.maximum(esc_, np.where(lleno & L2, np.clip((Z - Z2 - 1.2) / 2.5, 0, 1), 0))
    if contorno is not None:
        R = R * (1 - .55 * (esc_ * lleno)[..., None])
    # Contorno oscuro y fino por fuera, como el resto del dibujo.
    g = k * .62
    n_ = int(np.ceil(g))
    fuera = lleno.astype(F)
    dil = np.zeros((H, W), F)
    for dy in range(-n_, n_ + 1):
        for dx in range(-n_, n_ + 1):
            r = np.hypot(dx, dy)
            if r <= g:
                dil = np.maximum(dil, np.roll(fuera, (dy, dx), (0, 1)))
    Rp, Ap = R * A[..., None], A.copy()
    if contorno is not None:
        b = (dil > 0) & ~lleno
        kc = np.array(contorno, F)
        Rp[b] = kc * .86 + Rp[b] * .14
        Ap[b] = .86 + Ap[b] * .14
    # Reduce a la mitad (o lo que sea ss) para suavizar los bordes.
    Rp = Rp.reshape(H // ss, ss, W // ss, ss, 3).mean((1, 3))
    Ap = Ap.reshape(H // ss, ss, W // ss, ss).mean((1, 3))
    vis = Ap > .012
    fy, fx = np.nonzero(vis.any(1))[0], np.nonzero(vis.any(0))[0]
    a0, a1, b0, b1 = fy[0], fy[-1] + 1, fx[0], fx[-1] + 1
    Rp, Ap = Rp[a0:a1, b0:b1], Ap[a0:a1, b0:b1]
    rgba = np.concatenate([Rp / np.maximum(Ap[..., None], 1e-4), Ap[..., None]], 2)
    return (np.clip(rgba, 0, 1) * 255 + .5).astype(np.uint8), (x0 + b0 / esc, y1 - a0 / esc + sube, (b1 - b0) / esc, (a1 - a0) / esc)
