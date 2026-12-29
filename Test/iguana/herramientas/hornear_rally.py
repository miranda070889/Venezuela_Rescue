"""Hace todo lo de assets/rally/: suelos que se repiten, plantas y sonidos. Nada viene de fuera.
Uso: python herramientas/hornear_rally.py [suelos] [plantas] [sonidos] [escape: solo el motor, la caja y el escape]"""
import math, os, random, sys, wave
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

FUERA = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'rally')
N = 512
rng = np.random.default_rng(5)


def ruido(corte, pend=1.0, n=N, sx=1, sy=1):
    """Ruido que se repite sin costura, de 0 a 1; corte: el tamaño de la mancha mas grande (ciclos)."""
    f = np.fft.fft2(rng.standard_normal((n, n)))
    k = np.hypot(np.fft.fftfreq(n)[:, None] * n * sy, np.fft.fftfreq(n)[None] * n * sx)
    r = np.fft.ifft2(f * np.where(k < .5, 0, 1 / np.maximum(k, corte) ** pend) * (k >= corte * .35)).real
    lo, hi = np.percentile(r, [1, 99])
    return np.clip((r - lo) / (hi - lo), 0, 1)


def color(t, *cs):
    cs = np.array([[int(c[i:i + 2], 16) for i in (0, 2, 4)] for c in cs], float)
    return np.stack([np.interp(t, np.linspace(0, 1, len(cs)), cs[:, i]) for i in range(3)], -1)


def luz(h, f=5):
    """Relieve: como si diera el sol de lado."""
    return np.clip(1 + ((np.roll(h, 1, 0) - np.roll(h, -1, 0)) + (np.roll(h, 1, 1) - np.roll(h, -1, 1))) * f * .5, .68, 1.35)[..., None]


def piedras(cuantas, r0, r1):
    h = np.zeros((N, N))
    y, x = np.mgrid[0:N, 0:N]
    for _ in range(cuantas):
        cx, cy, r, a = rng.uniform(0, N), rng.uniform(0, N), rng.uniform(r0, r1), rng.uniform(.6, 1)
        R = int(r + 2)
        ys, xs = np.arange(int(cy) - R, int(cy) + R + 1), np.arange(int(cx) - R, int(cx) + R + 1)
        q = 1 - (((xs[None] - cx) / r) ** 2 + ((ys[:, None] - cy) / (r * a)) ** 2)
        i = np.ix_(ys % N, xs % N)
        h[i] = np.maximum(h[i], np.sqrt(np.clip(q, 0, 1)) * r / r1)
    return h


def capa(rgb, h):
    # El relieve va en la transparencia, de .4 a 1: con menos, Flutter pierde el color al abrirla (MotorRally.kt lo deshace).
    return np.dstack([np.clip(rgb, 0, 255), np.clip(102 + h * 153, 102, 255)]).astype(np.uint8)


def suelos():
    g, m, f = ruido(3, 1.3), ruido(12, 1.1), ruido(60, .7)
    capas = []
    p = piedras(500, 1.5, 5)
    h = .35 * m + .3 * f + .5 * p
    capas.append(capa(color(.55 * g + .3 * m + .25 * f, '4a3322', '6d4c33', '8a6546', 'a58260') * luz(h, 3), h))  # tierra
    b = ruido(30, .6, sx=1.0, sy=.35)
    h = .5 * b + .5 * f
    v = color(.45 * g + .5 * b, '1f2c12', '34481b', '4c6126', '6f7a35') * .8 + color(m, '3a2a18', '5b4526') * .2
    capas.append(capa(v * luz(h, 2.6), h))  # hierba
    o = .5 + .5 * np.sin(np.linspace(0, 2 * np.pi * 14, N, endpoint=False)[:, None] + 5 * (g - .5) * 2)
    h = .35 * o + .3 * f + .2 * m
    capas.append(capa(color(.5 * g + .25 * o + .25 * f, 'a9743c', 'c38d4d', 'd8a765', 'e6bf82') * luz(h, 1.6), h))  # arena
    e = ruido(5, 1.2, sx=1, sy=2.4)
    gr = 1 - np.abs(ruido(6, 1.3) - .5) * 2
    h = .6 * e + .35 * m + .15 * f - .35 * np.clip(gr - .9, 0, 1) * 10 * .3
    capas.append(capa(color(.6 * e + .3 * f, '4d443c', '75685b', '94866f', 'b3a58c') * luz(h, 4.5), h))  # roca
    h = .6 * g + .4 * m
    capas.append(capa(color(h, '1f150d', '34241a', '4a3524', '5d4530') * luz(h, 5), h))  # lodo
    capas.append(capa(np.dstack([ruido(6, 1.4) * 255, ruido(9, 1.3) * 255, ruido(20, 1.1) * 255]), ruido(4, 1.8)))  # agua y humo
    p2 = piedras(2600, 2, 7)
    piedra = color(.7 * ruido(90, .3) + .3 * g, '7d766a', '968d7f', 'b0a693') * (.80 + .28 * p2[..., None])
    capas.append(capa((piedra * .6 + color(.6 * g + .4 * f, '776b5b', '94866f') * .4) * luz(p2, 1.4), p2))  # grava
    h = .5 * f + .3 * ruido(120, .2)
    a = color(.35 * g + .5 * f, '2b2c2f', '3d3e41', '505154')
    a = np.where((np.abs(ruido(5, 1.5) - .5) < .006)[..., None], a * .5, a)
    capas.append(capa(a * luz(h, 1.5), h))  # asfalto
    # El vidrio estrellado: rayos y anillos desde el golpe. En el rojo.
    im = Image.new('L', (N, N), 0)
    d = ImageDraw.Draw(im)
    R = random.Random(4)
    for cx, cy, n, largo in ((180, 250, 26, 330), (400, 180, 16, 160)):
        an = [i / n * 6.283 + R.uniform(-.1, .1) for i in range(n)]
        for t in an:
            x, y, w = cx, cy, 5
            for k in range(7):
                t2 = t + R.uniform(-.13, .13)
                x2, y2 = x + math.cos(t2) * largo / 7, y + math.sin(t2) * largo / 7
                d.line((x, y, x2, y2), fill=255 - k * 22, width=max(1, w - k))
                x, y = x2, y2
        for r in (16, 34, 60, 95, 140):
            if r > largo * .6: continue
            q = [(cx + math.cos(t) * r * R.uniform(.85, 1.1), cy + math.sin(t) * r * R.uniform(.85, 1.1)) for t in an]
            d.line(q + [q[0]], fill=200, width=2)
        d.ellipse((cx - 13, cy - 13, cx + 13, cy + 13), fill=255)
    g8 = np.asarray(im.filter(ImageFilter.GaussianBlur(.7)))
    capas.append(np.dstack([g8, g8, g8, np.full_like(g8, 255)]))
    Image.fromarray(np.concatenate(capas, 0), 'RGBA').save(f'{FUERA}/suelo.tmp', 'WEBP', quality=88, method=6, exact=True)
    os.replace(f'{FUERA}/suelo.tmp', f'{FUERA}/suelo.webp')  # De una vez: si se compila a mitad, el APK no se lleva un archivo vacío.


# --- Las plantas: 8 dibujos de 512 en una hoja de 4 x 2. ---
S = 1024


def pincelada(d, x, y, a, l, w, c):
    d.line((x, y, x + math.cos(a) * l, y + math.sin(a) * l), fill=c, width=w)


def verde(R, base, luzz, k):
    k = max(0, min(1, k + R.uniform(-.22, .22)))
    return tuple(int(a + (b - a) * k) for a, b in zip(base, luzz)) + (255,)


def pino(sem, flaco):
    R = random.Random(sem)
    im = Image.new('RGBA', (S, S))
    d = ImageDraw.Draw(im)
    d.polygon([(S / 2 - 17, S), (S / 2 + 17, S), (S / 2 + 3, 60), (S / 2 - 3, 60)], fill=(62, 45, 32, 255))
    pisos = 34
    for p in range(pisos):
        v = p / pisos  # de arriba a abajo
        y = 30 + v * (S - 200)
        an = (26 + 400 * v ** .85) * flaco * R.uniform(.72, 1.08)
        for r in range(int(8 + 26 * v)):
            lado = R.uniform(-1, 1)
            x2, y2 = S / 2 + lado * an, y + abs(lado) * an * .34 + R.uniform(-8, 22)
            pasos = int(8 + abs(lado) * an / 7)
            for k in range(pasos):
                t = k / pasos
                x, yy = S / 2 + (x2 - S / 2) * t, y + (y2 - y) * t ** 1.3
                c = verde(R, (13, 26, 14), (70, 100, 44), .15 + .5 * t * (.5 + .5 * (lado + 1) / 2) + .25 * (1 - v))
                for _ in range(3):
                    pincelada(d, x, yy, math.pi / 2 + lado * .5 + R.uniform(-1.0, 1.0), R.uniform(10, 26), 3, c)
    return im


def hojas(sem, bolas, base, luzz, tronco, cuantas=9000, t=(7, 15)):
    R = random.Random(sem)
    im = Image.new('RGBA', (S, S))
    d = ImageDraw.Draw(im)
    for q in tronco:
        d.line(q[0], fill=q[2] if len(q) > 2 else (70, 55, 42, 255), width=q[1], joint='curve')
    puntos = []
    for _ in range(cuantas):
        cx, cy, r = R.choices(bolas, [b[2] ** 2 for b in bolas])[0]
        a, q = R.uniform(0, 6.283), r * math.sqrt(R.random())
        x, y = cx + math.cos(a) * q * 1.1, cy + math.sin(a) * q * .85
        puntos.append((R.random(), x, y, .5 - (y - cy) / r * .45 + (x - cx) / r * .15))
    for o, x, y, k in sorted(puntos):
        w = R.uniform(*t)
        c = verde(R, base, luzz, k * (.45 + .55 * o))
        a = R.uniform(0, 3.14)
        d.polygon([(x + math.cos(a) * w, y + math.sin(a) * w), (x + math.cos(a + 1.6) * w * .5, y + math.sin(a + 1.6) * w * .5), (x - math.cos(a) * w, y - math.sin(a) * w), (x - math.cos(a + 1.6) * w * .5, y - math.sin(a + 1.6) * w * .5)], fill=c)
    return im


def hierba(sem, base, luzz, n=420):
    R = random.Random(sem)
    im = Image.new('RGBA', (S, S))
    d = ImageDraw.Draw(im)
    for i in range(n):
        x = S / 2 + R.gauss(0, 190)
        l = R.uniform(260, 900) * math.exp(-((x - S / 2) / 420) ** 2)
        a = -math.pi / 2 + (x - S / 2) / 700 + R.uniform(-.25, .25)
        px, py = x, S
        for k in range(8):
            a += (x - S / 2) / 5200 + R.uniform(-.05, .05)
            nx, ny = px + math.cos(a) * l / 8, py + math.sin(a) * l / 8
            d.line((px, py, nx, ny), fill=verde(R, base, luzz, k / 8), width=max(2, 11 - k))
            px, py = nx, ny
    return im


def cactus():
    im = Image.new('RGBA', (S, S))
    R = random.Random(3)
    a = np.zeros((S, S, 4), np.uint8)
    y, x = np.mgrid[0:S, 0:S].astype(float)

    def tubo(x0, y0, x1, y1, r):
        dx, dy = x1 - x0, y1 - y0
        L = dx * dx + dy * dy
        t = np.clip(((x - x0) * dx + (y - y0) * dy) / L, 0, 1)
        lx, ly = x - x0 - dx * t, y - y0 - dy * t
        q = np.hypot(lx, ly) / r
        l = (lx * -dy + ly * dx) / math.sqrt(L) / r
        if dy < 0 and abs(dx) < abs(dy): l = -l * -1
        som = (.55 + .45 * np.sqrt(np.clip(1 - q * q, 0, 1))) * (.78 + .22 * np.cos(l * 17)) * (1 + .25 * l)
        m = q < 1
        for i, c in enumerate((96, 128, 66)):
            a[..., i][m] = np.clip(c * som, 0, 255)[m]
        a[..., 3][m] = 255
    tubo(512, 1100, 512, 130, 82)
    for lado, y0, y1, dx in ((-1, 640, 330, 220), (1, 540, 230, 210)):
        tubo(512, y0, 512 + lado * dx, y0 - 20, 54)
        tubo(512 + lado * dx, y0 - 20, 512 + lado * dx, y1, 54)
    im = Image.fromarray(a, 'RGBA')
    d = ImageDraw.Draw(im)
    for _ in range(900):
        px, py = R.randrange(S), R.randrange(S)
        if a[py, px, 3]: d.line((px, py, px + R.randint(-9, 9), py - 6), fill=(214, 208, 160, 255), width=2)
    return im


def seco():
    R = random.Random(8)
    im = Image.new('RGBA', (S, S))
    d = ImageDraw.Draw(im)

    def rama(x, y, a, l, w):
        if w < 2 or l < 12: return
        x2, y2 = x + math.cos(a) * l, y + math.sin(a) * l
        g = R.randint(78, 128)
        d.line((x, y, x2, y2), fill=(g, int(g * .86), int(g * .7), 255), width=int(w))
        d.line((x - w * .2, y, x2 - w * .2, y2), fill=(g + 36, int((g + 36) * .88), int((g + 36) * .74), 255), width=max(1, int(w * .3)))
        for _ in range(R.choice((2, 2, 3))):
            rama(x2, y2, a + R.uniform(-.65, .65), l * R.uniform(.66, .86), w * R.uniform(.55, .74))
    rama(S / 2, S, -math.pi / 2, 235, 58)
    return im


DIBUJOS = [
    lambda: pino(1, 1), lambda: pino(2, .74),
    lambda: hojas(3, [(512, 300, 260), (330, 420, 200), (700, 410, 210), (512, 500, 220), (600, 200, 170), (400, 230, 170)], (22, 34, 12), (128, 146, 52), [([(512, 1024), (505, 760), (512, 420)], 46), ([(507, 720), (380, 520)], 22), ([(507, 690), (660, 500)], 22)], 11000),
    lambda: hojas(4, [(512, 760, 250), (280, 830, 180), (740, 820, 190), (512, 900, 200)], (18, 30, 12), (98, 128, 48), [], 8000),
    lambda: hierba(5, (34, 46, 16), (136, 146, 66)), lambda: cactus(),
    lambda: hojas(6, [(512, 830, 190), (330, 880, 140), (690, 870, 150)], (72, 58, 28), (186, 160, 92), [([(512, 1024), (420, 780)], 8), ([(512, 1024), (610, 760)], 8), ([(512, 1024), (300, 860)], 7), ([(512, 1024), (730, 850)], 7)], 3600, (4, 11)),
    lambda: seco(),
]


def borroso(v, r):
    for eje in (0, 1):
        c = np.cumsum(np.concatenate([np.zeros_like(np.take(v, [0], eje)), v], eje), eje)
        n = v.shape[eje]
        i = np.arange(n)
        v = (np.take(c, np.minimum(n, i + r + 1), eje) - np.take(c, np.maximum(0, i - r), eje)) / (2 * r + 1)
    return v


def planta(i):
    return DIBUJOS[i]().resize((512, 512), Image.LANCZOS)


def plantas():
    h = Image.new('RGBA', (2048, 1024))
    with Pool(3) as p:
        dib = p.map(planta, range(8), 1)
    for i, im in enumerate(dib):
        # Los bordes de cada dibujo, limpios; y el color sigue por debajo de lo transparente para que no salga un halo.
        a = np.asarray(im).copy()
        a[:6, :, 3] = 0
        a[:, :6, 3] = 0
        a[:, -6:, 3] = 0
        im = Image.fromarray(a, 'RGBA')
        rgb = np.asarray(im).astype(float)
        w = rgb[..., 3:] / 255
        ac, pc = rgb[..., :3] * w, w
        for r in (2, 6, 18, 60, 200):
            b, q = borroso(ac, r), borroso(pc, r)
            falta = pc < .02
            ac, pc = np.where(falta, b, ac), np.where(falta, q, pc)
        a[..., :3] = np.where(a[..., 3:] > 0, a[..., :3], np.clip(ac / np.maximum(pc, 1e-4), 0, 255))
        h.paste(Image.fromarray(a, 'RGBA'), (i % 4 * 512, i // 4 * 512))
    h.save(f'{FUERA}/plantas.tmp', 'WEBP', quality=86, method=6, exact=True)
    os.replace(f'{FUERA}/plantas.tmp', f'{FUERA}/plantas.webp')


# --- Los sonidos. ---
F = 22050


def guarda(n, v, vol=.9):
    v = np.asarray(v, float)
    v = v / np.max(np.abs(v)) * vol
    with wave.open(f'{FUERA}/{n}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F)
        w.writeframes((v * 32767).astype('<i2').tobytes())


def banda(seg, lo, hi, pend=0):
    """Ruido entre dos frecuencias; da la vuelta sin que se note."""
    n = int(F * seg)
    f = np.fft.rfft(rng.standard_normal(n))
    k = np.fft.rfftfreq(n, 1 / F)
    f *= 1 / (1 + (lo / np.maximum(k, 1)) ** 4) / (1 + (k / hi) ** 4) * np.maximum(k, 20) ** pend
    r = np.fft.irfft(f, n)
    return r / np.std(r)


def grava():
    """Piedritas que golpean por debajo: un rumor grave y muchos golpecitos sueltos. No mueve el azar de los demás."""
    g = np.random.default_rng(41)
    n = int(F * 2)
    f = np.fft.rfft(g.standard_normal(n))
    k = np.fft.rfftfreq(n, 1 / F)
    r = np.fft.irfft(f / (1 + (180 / np.maximum(k, 1)) ** 4) / (1 + (k / 1500) ** 4), n)
    r = r / np.std(r) * .5
    for _ in range(420):
        i, largo = int(g.integers(n)), int(g.integers(60, 420))
        t = np.arange(largo) / F
        golpe = np.sin(2 * np.pi * g.uniform(700, 4200) * t) * np.exp(-t * g.uniform(300, 900)) * g.uniform(.4, 2.6)
        r[(i + np.arange(largo)) % n] += golpe
    guarda('grava', np.tanh(r * .7), .6)


def escape():
    """El motor de rally: cada explosión de los cuatro cilindros, una por una, sonando dentro del tubo. No van parejas, y
    de ahí sale el ronquido. Dos bucles: abajo y arriba de vueltas. Y lo que suena al cambiar y al soltar el gas."""
    g = np.random.default_rng(77)

    def paso(v, lo, hi):
        f = np.fft.rfft(v)
        k = np.fft.rfftfreq(len(v), 1 / F)
        return np.fft.irfft(f / (1 + (lo / np.maximum(k, 1)) ** 4) / (1 + (k / hi) ** 4), len(v))

    def bucle(nombre, por_seg, tubo, brillo, dureza):
        n = F
        v = np.zeros(n)
        largo = int(F * .075)
        t = np.arange(largo) / F
        fuerza, corre = (1.0, .66, .90, .58), (0, .10, -.03, .13)
        for k in range(por_seg):
            q = k % 4
            i = int((k + corre[q]) * n / por_seg)
            golpe = np.zeros(largo)
            for f, a, c in tubo:
                golpe += a * np.sin(2 * np.pi * f * t * (1 + .002 * g.standard_normal())) * np.exp(-t * c)
            golpe += brillo * paso(g.standard_normal(largo), 700, 5200) * np.exp(-t * 190)
            v[(i + np.arange(largo)) % n] += golpe * fuerza[q] * (1 + .10 * g.standard_normal()) * np.minimum(1, t * 2500)
        v = v / np.std(v)
        guarda(nombre, paso(np.tanh(v * dureza), 45, 6500), .85)

    bucle('motor', 92, ((92, 1.0, 34), (184, .75, 46), (276, .5, 60), (430, .42, 80), (690, .25, 110), (1150, .16, 150)), .55, .75)
    bucle('motor_alto', 192, ((96, .45, 60), (192, 1.0, 60), (384, .8, 80), (576, .5, 100), (930, .42, 130), (1520, .28, 170), (2450, .16, 220)), .8, 1.0)

    # El zumbido de los engranajes rectos de la caja, y el silbido del turbo.
    t = np.arange(F) / F
    caja = sum(a * np.sin(2 * np.pi * f * t + .35 * np.sin(2 * np.pi * 21 * t)) for f, a in ((640, 1), (1280, .55), (1920, .32), (2560, .12)))
    guarda('caja', caja * (1 + .22 * np.sin(2 * np.pi * 32 * t)) + .25 * paso(g.standard_normal(F), 500, 2600), .5)
    guarda('silbido', np.sin(2 * np.pi * 4300 * t + 1.2 * np.sin(2 * np.pi * 7 * t)) + .5 * np.sin(2 * np.pi * 6450 * t) + 1.4 * paso(g.standard_normal(F), 3200, 7600), .4)

    def suelto(seg):
        n = int(F * seg)
        return n, np.arange(n) / F

    # La válvula: el aire que se escapa al soltar, cortado a pedacitos.
    n, t = suelto(.42)
    v = paso(g.standard_normal(n), 1500, 7000) * np.exp(-t * 8) * (.45 + .55 * np.abs(np.sin(2 * np.pi * (17 - 9 * t) * t))) * np.minimum(1, t * 120)
    guarda('valvula', v * np.minimum(1, (.42 - t) * 40), .5)
    # El cambio: la palanca que entra, metal con metal.
    n, t = suelto(.17)
    v = np.zeros(n)
    for t0, a in ((0, .7), (.038, 1.0)):
        q = np.clip(t - t0, 0, None)
        v += (t >= t0) * a * (sum(b * np.sin(2 * np.pi * f * q) * np.exp(-q * c) for f, b, c in ((145, 1.1, 40), (820, .5, 70), (1730, .45, 95), (3180, .3, 140))) + .5 * paso(g.standard_normal(n), 900, 6000) * np.exp(-q * 150))
    guarda('cambio', np.tanh(v * 1.1), .7)
    # Los petardeos: gasolina que explota en el tubo caliente. Un trancazo seco, el cuerpo grave y el eco corto.
    for k, (seg, veces, grave) in enumerate((( .40, (0,), 108), (.44, (0, .062), 92), (.52, (0, .048, .125), 124)), 1):
        n, t = suelto(seg)
        v = np.zeros(n)
        for j, t0 in enumerate(veces):
            q, a = np.clip(t - t0, 0, None), (1.0, .72, .85)[j]
            s = np.sin(2 * np.pi * (grave * q + 1.6 * (1 - np.exp(-q * 45)))) * np.exp(-q * 21) * 1.5
            s += paso(g.standard_normal(n), 250, 7500) * (np.exp(-q * 130) * 3.2 + np.exp(-q * 17) * .32)
            v += (t >= t0) * s * a
        guarda(f'petardo{k}', np.tanh(v * 1.5) * np.minimum(1, (seg - t) * 30), .95)


def sonidos():
    escape()
    guarda('derrape', banda(1.5, 500, 3200, -.3) * (1 + .3 * np.sin(2 * np.pi * 8 * np.arange(int(F * 1.5)) / F)), .55)
    grava()
    guarda('viento', banda(2, 120, 900, -.7), .5)
    guarda('lluvia', banda(2, 900, 8000), .35)

    def golpe(n, seg, cuerpo, agudo, cae):
        t = np.arange(int(F * seg)) / F
        r = banda(seg, 60, cuerpo) * np.exp(-t * cae) + .5 * banda(seg, 1200, agudo) * np.exp(-t * cae * 1.8)
        for f, a in ((92, 1.4), (173, .8), (431, .35), (977, .22), (1613, .15)):
            r += a * np.sin(2 * np.pi * f * t * (1 - .1 * t)) * np.exp(-t * cae * (1 + f / 900))
        guarda(n, np.tanh(r * .9) * np.minimum(1, t * 900))
    golpe('choque', .75, 900, 5000, 7)
    golpe('toque', .3, 1400, 4500, 17)
    golpe('caida', .4, 300, 900, 11)
    t = np.arange(int(F * .8)) / F
    v = banda(.8, 3000, 9000) * np.exp(-t * 14) * .8
    R = random.Random(2)
    for _ in range(38):
        t0, f = R.uniform(0, .45) ** 1.3, R.uniform(2600, 7800)
        q = np.clip(t - t0, 0, None)
        v += (t > t0) * np.sin(2 * np.pi * f * q) * np.exp(-q * 38) * R.uniform(.3, 1.1)
    guarda('vidrio', v, .8)
    t = np.arange(int(F * .9)) / F
    guarda('agua', banda(.9, 250, 4200, -.4) * np.minimum(1, t * 30) * np.exp(-t * 4.2), .8)
    for n, f, seg in (('pito', 620, .22), ('salida', 1240, .7)):
        t = np.arange(int(F * seg)) / F
        guarda(n, (np.sin(2 * np.pi * f * t) + .3 * np.sin(4 * np.pi * f * t)) * np.minimum(1, t * 200) * np.minimum(1, (seg - t) * 25), .55)


if __name__ == '__main__':
    os.makedirs(FUERA, exist_ok=True)
    for parte in sys.argv[1:] or ['suelos', 'plantas', 'sonidos']:
        {'suelos': suelos, 'plantas': plantas, 'sonidos': sonidos, 'escape': escape}[parte]()
