"""Música alegre de los mundos y la aventura en la selva del menú (originales, sin derechos de terceros).
   python herramientas/musica.py
   (sonidos.py la vuelve a crear al final, así que no se pierde si se rehacen todos los sonidos)."""
import wave
from pathlib import Path
import numpy as np

F = 22050
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'audio'
PI2 = 2 * np.pi


def t(d): return np.arange(int(F * d)) / F
def hz(m): return 440 * 2 ** ((m - 69) / 12)


def guarda(n, x, vol=.62, rms=.1):
    """Suave al saturar y con el mismo volumen promedio que el resto de la música del juego."""
    x = np.tanh(1.3 * x / max(1e-9, np.abs(x).max())) / np.tanh(1.3)
    x = x * min(vol / np.abs(x).max(), rms / np.sqrt((x ** 2).mean()))
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F)
        w.writeframes((x * 32767).astype('<i2').tobytes())


def pon(o, seg, x, v=1.0):
    """Suma x en o desde el segundo seg; lo que pasa del final entra por el principio (bucle sin corte)."""
    n = len(o); a = int(F * seg) % n; k = min(len(x), n - a)
    o[a:a + k] += x[:k] * v
    if len(x) > k: o[:len(x) - k] += x[k:] * v


# ---------------------------------------------------------------- Instrumentos
def marimba(m, d=.7):
    x = t(d); f = hz(m)
    return (np.sin(PI2 * f * x) * np.exp(-x * 6) + .32 * np.sin(PI2 * 3.93 * f * x) * np.exp(-x * 20)
            + .1 * np.sin(PI2 * 9.2 * f * x) * np.exp(-x * 40)) * np.minimum(1, x / .002)


def steel(m, d=.8):
    x = t(d); f = hz(m) * (1 + .006 * np.exp(-x * 25)); ph = PI2 * np.cumsum(f) / F
    return (np.sin(ph) + .5 * np.sin(2 * ph + .4) + .26 * np.sin(2.98 * ph) + .14 * np.sin(4.1 * ph)) * np.exp(-x * 4) * np.minimum(1, x / .004)


def flauta(m, d, R):
    x = t(d); vib = 1 + .006 * np.sin(PI2 * 5.3 * x) * np.minimum(1, x / .3); ph = PI2 * np.cumsum(hz(m) * vib) / F
    e = np.minimum(1, x / .035) * np.minimum(1, np.maximum(0, d - x) / .05)
    aire = np.convolve(R.standard_normal(len(x)), np.ones(5) / 5, 'same') * .06
    return (np.sin(ph) + .2 * np.sin(2 * ph) + .07 * np.sin(3 * ph) + aire) * e


def metal(m, d, brillo=7):
    """Metales de aventura: diente de sierra suave, con ataque y un poco de vibrato."""
    x = t(d); vib = 1 + .004 * np.sin(PI2 * 5.5 * x) * np.minimum(1, x / .25); ph = PI2 * np.cumsum(hz(m) * vib) / F
    s = sum(np.sin(k * ph) / k * np.exp(-k * .08) for k in range(1, brillo + 1))
    return s * np.minimum(1, x / .03) * np.minimum(1, np.maximum(0, d - x) / .06) * (1 - .25 * np.minimum(1, x / .4))


def campana(m, d=1.4):
    x = t(d); f = hz(m)
    return (np.sin(PI2 * f * x) * np.exp(-x * 2.5) + .4 * np.sin(PI2 * 2.76 * f * x) * np.exp(-x * 5)
            + .2 * np.sin(PI2 * 5.4 * f * x) * np.exp(-x * 9)) * np.minimum(1, x / .002)


def cuerda(m, d, R, br=.995):
    """Cuerda pulsada (cuatro o pizzicato), por Karplus-Strong."""
    n = max(2, int(F / hz(m))); buf = R.uniform(-1, 1, n); buf = (buf + np.roll(buf, 1)) / 2
    o = np.empty(int(F * d))
    for i in range(0, len(o), n):
        k = min(n, len(o) - i); o[i:i + k] = buf[:k]
        buf = br * .5 * (buf + np.roll(buf, 1))
    return o * np.minimum(1, np.arange(len(o))[::-1] / (F * .03))


def bajo(m, d=.4):
    x = t(d); f = hz(m)
    return (np.sin(PI2 * f * x) + .3 * np.sin(PI2 * 2 * f * x) + .12 * np.sin(PI2 * 3 * f * x)) * np.minimum(1, x / .006) * np.exp(-x * 3.5) * np.minimum(1, np.maximum(0, d - x) / .02)


def bombo():
    x = t(.32); f = 45 + 95 * np.exp(-x * 30)
    return np.sin(PI2 * np.cumsum(f) / F) * np.exp(-x * 9)


def tambor(f0, d=.45):
    """Tambor grave de aventura (tom)."""
    x = t(d); f = f0 * (1 + .6 * np.exp(-x * 22))
    return np.sin(PI2 * np.cumsum(f) / F) * np.exp(-x * 7)


def palmas(R):
    o = np.zeros(int(F * .2))
    for k, v in ((0, .6), (.009, .8), (.019, 1)):
        a = int(F * k); r = np.diff(R.standard_normal(int(F * .18) + 1)); r = np.convolve(r, [1, -.5], 'same')
        o[a:a + len(r)] += (r * np.exp(-np.arange(len(r)) / F * (60 if k < .019 else 22)) * v)[:len(o) - a]
    return o


def maraca(R, v=1):
    n = int(F * .06)
    return np.diff(R.standard_normal(n + 1)) * np.minimum(1, np.arange(n) / F / .004) * np.exp(-np.arange(n) / F * 60) * v


def conga(f0):
    x = t(.22); f = f0 * (1 + .35 * np.exp(-x * 40))
    return np.sin(PI2 * np.cumsum(f) / F) * np.exp(-x * 16) * np.minimum(1, x / .001)


# ---------------------------------------------------------------- Armonía y melodía
MAYOR = [0, 2, 4, 5, 7, 9, 11]
PENTA = [0, 2, 4, 7, 9]


def acorde(tono, grado, menor_vi=True):
    """Tríada del grado (0 = I) en la escala mayor de [tono] (MIDI de la tónica)."""
    r = tono + MAYOR[grado % 7]
    tercera = tono + MAYOR[(grado + 2) % 7] + (12 if (grado + 2) % 7 < grado % 7 else 0)
    quinta = tono + MAYOR[(grado + 4) % 7] + (12 if (grado + 4) % 7 < grado % 7 else 0)
    return r, [r, tercera, quinta]


RITMOS = [  # (dieciseisavo, duración) dentro de un compás de 16
    [(0, 2), (2, 2), (4, 4), (8, 2), (10, 2), (12, 4)],
    [(0, 3), (3, 3), (6, 2), (8, 4), (12, 2), (14, 2)],
    [(0, 2), (2, 1), (3, 3), (6, 2), (8, 2), (10, 6)],
    [(0, 4), (4, 2), (6, 2), (8, 3), (11, 3), (14, 2)],
    [(0, 2), (2, 2), (4, 2), (6, 2), (8, 6), (14, 2)],
]


def melodia(tono, grados, R, alto=72):
    """Frases pegajosas: un motivo de dos compases que se repite ajustado a los acordes, con final en la tónica."""
    notas_ok = sorted({tono + 12 * o + p for o in range(-2, 4) for p in PENTA})
    def cerca(m, opciones): return min(opciones, key=lambda q: (abs(q - m), q))
    out = []
    motivo = None
    for b, g in enumerate(grados):
        _, ac = acorde(tono, g)
        tonos_ac = sorted({n + 12 * o for n in ac for o in range(-3, 4)})
        if b % 2 == 0 and (motivo is None or b % 8 == 4):
            ritmos = [RITMOS[R.integers(len(RITMOS))], RITMOS[R.integers(len(RITMOS))]]
            pasos = [int(R.integers(-2, 3)) for _ in range(16)]
            motivo = (ritmos, pasos)
        ritmos, pasos = motivo
        ritmo = ritmos[b % 2]
        final = b % 4 == 3
        m = cerca(alto + (b % 8 >= 4) * 2, tonos_ac)
        for i, (s, d) in enumerate(ritmo):
            if final and i == len(ritmo) - 1:
                m = cerca(m, [n for n in tonos_ac if (n - tono) % 12 == 0 or b % 8 != 7] or tonos_ac); d = 16 - s
            elif s in (0, 8):
                m = cerca(m, tonos_ac)
            else:
                k = notas_ok.index(cerca(m, notas_ok)); m = notas_ok[max(0, min(len(notas_ok) - 1, k + pasos[i]))]
            m = min(max(m, alto - 7), alto + 12)
            out.append((b * 16 + s, m, d))
    return out


# ---------------------------------------------------------------- Pistas alegres de los mundos
def alegre(nombre, bpm, tono, lead, semilla, prog=None, lluvia=0, pajaros=0, suave=False, vol=.62):
    R = np.random.default_rng(semilla)
    s16 = 60 / bpm / 4
    prog = prog or [0, 4, 5, 3, 0, 4, 5, 3, 5, 3, 0, 4, 3, 4, 0, 0]
    o = np.zeros(int(F * s16 * 16 * len(prog)))
    def en(c, s): return (c * 16 + s) * s16
    for c, g in enumerate(prog):
        raiz, ac = acorde(tono, g)
        b = raiz - 24 if raiz - 24 >= 33 else raiz - 12
        # Batería tropical.
        if not suave:
            for s in (0, 8): pon(o, en(c, s), bombo(), .9)
            if c % 2: pon(o, en(c, 14), bombo(), .45)
            for s in (4, 12): pon(o, en(c, s), palmas(R), .32)
            for s, f0 in ((3, 330), (6, 250), (11, 330), (14, 250)): pon(o, en(c, s), conga(f0), .3)
        for s in range(16): pon(o, en(c, s), maraca(R, 1 if s % 2 else .5), .07 if not suave else .04)
        # Bajo saltarín.
        for s, d, m in ((0, 5, b), (6, 2, b + 7), (8, 3, b), (11, 3, b + 12), (14, 2, b + 7)) if not suave else ((0, 7, b), (8, 7, b + 7)):
            pon(o, en(c, s), bajo(m, d * s16 + .05), .5)
        # Cuatro rasgueado a contratiempo.
        for s in ((2, 6, 10, 14) if not suave else (0, 8)):
            for k, m in enumerate(sorted(ac)):
                pon(o, en(c, s) + k * .011, cuerda(m + 12, .35 if not suave else .9, R), .17)
        # Campanitas mágicas al empezar cada frase.
        if c % 4 == 0:
            for k, m in enumerate(sorted(ac) + [ac[0] + 12]):
                pon(o, en(c, k * 2), campana(m + 24, 1.6), .12)
    for s, m, d in melodia(tono + 12, prog, R):
        dur = d * s16
        x = {'marimba': lambda: marimba(m, max(.5, dur + .3)), 'steel': lambda: steel(m, max(.6, dur + .3)),
             'metal': lambda: metal(m, max(.12, dur * .9), 9), 'campana': lambda: campana(m, 1.2)}[lead]()
        pon(o, s * s16, x, .42 if lead != 'metal' else .3)
        if lead == 'metal':  # Trompetas con marimba encima: brillante y con empuje.
            pon(o, s * s16, marimba(m + 12, max(.5, dur + .3)), .2)
        if lead in ('marimba', 'steel'):  # Eco suave: más vivo.
            pon(o, s * s16 + 3 * s16, x, .12)
    if lluvia:
        o = o / np.abs(o).max() + lluvia * np.convolve(R.standard_normal(len(o)), np.ones(3) / 3, 'same')
    if pajaros:
        o = o / np.abs(o).max() + pajaros * selva(len(o), R, insectos=False)
    if suave:  # Burbujitas bajo el mar.
        for _ in range(int(len(o) / F * 1.2)):
            a = R.uniform(0, len(o) / F)
            for k in range(3):
                x = t(.06); f = 500 + R.uniform(0, 500) + 900 * x / .06
                pon(o, a + k * .07, np.sin(PI2 * np.cumsum(f) / F) * np.exp(-x * 40), .08)
    guarda(nombre, o, vol)


# ---------------------------------------------------------------- La selva: pájaros, chicharras, ranitas y agua
def pio(R):
    """Un pájaro: dos o tres trinos que suben y bajan."""
    o = np.zeros(int(F * .6)); a = 0
    base = R.uniform(2200, 3800)
    for _ in range(R.integers(2, 5)):
        d = R.uniform(.05, .11); x = t(d)
        f = base * (1 + R.uniform(-.35, .35) * np.sin(np.pi * x / d)) * (1 + R.uniform(-.2, .25) * x / d)
        s = np.sin(PI2 * np.cumsum(f) / F) * np.sin(np.pi * x / d) ** 2
        o[a:a + len(s)] += s[:len(o) - a]; a += len(s) + int(F * R.uniform(.02, .06))
        if a >= len(o): break
    return o


def guacamaya(R):
    x = t(.38); f = 900 + 500 * np.sin(np.pi * x / .38) + 40 * np.sin(PI2 * 35 * x)
    return np.tanh(2.5 * np.sin(PI2 * np.cumsum(f) / F)) * np.sin(np.pi * x / .38) ** .6 * .6


def ranita(R):
    o = np.zeros(int(F * .4)); f = R.uniform(1900, 2600)
    for k in range(R.integers(2, 4)):
        x = t(.035); s = np.sin(PI2 * f * x) * np.sin(np.pi * x / .035)
        a = int(F * k * .09); o[a:a + len(s)] += s
    return o


def selva(n, R, insectos=True):
    """[n] muestras de selva."""
    dur = n / F; o = np.zeros(n); x = np.arange(n) / F
    if insectos:
        # Chicharras: ruido agudo que late, y otra lejana.
        r = np.diff(R.standard_normal(n + 1)); r = r - np.convolve(r, np.ones(3) / 3, 'same')
        o += .12 * r * (.55 + .45 * np.sin(PI2 * 38 * x)) * (.6 + .4 * np.sin(PI2 * x / dur * 4))
        # Agua de un riachuelo.
        a = np.convolve(R.standard_normal(n), np.ones(9) / 9, 'same')
        o += .18 * a * (.8 + .2 * np.sin(PI2 * x / dur * 6 + 1))
    for _ in range(int(dur * 1.4)): pon(o, R.uniform(0, dur), pio(R), R.uniform(.25, .55))
    for _ in range(int(dur * .5)): pon(o, R.uniform(0, dur), ranita(R), R.uniform(.12, .25))
    if insectos:
        for _ in range(int(dur / 9)): pon(o, R.uniform(0, dur), guacamaya(R), .3)
    return o


# ---------------------------------------------------------------- Menú: aventura en la selva
def aventura():
    R = np.random.default_rng(23)
    bpm, tono = 120, 62  # Re mayor, con el séptimo bajado: suena a expedición.
    s16 = 60 / bpm / 4
    # I - bVII - IV - I  |  vi - IV - I - V  (dos veces, con final heroico)
    prog = [(0, 0), (10, 0), (5, 0), (0, 0), (9, 1), (5, 0), (0, 0), (7, 0)] * 2
    o = np.zeros(int(F * s16 * 16 * len(prog)))
    def en(c, s): return (c * 16 + s) * s16
    for c, (semi, menor) in enumerate(prog):
        raiz = tono + semi
        ac = [raiz, raiz + (3 if menor else 4), raiz + 7]
        # Tambores de aventura.
        for s, f0, v in ((0, 70, 1), (3, 95, .55), (6, 70, .7), (8, 70, 1), (10, 120, .5), (11, 95, .6), (14, 120, .7), (15, 95, .5)):
            pon(o, en(c, s), tambor(f0), .55 * v)
        for s in range(16): pon(o, en(c, s), maraca(R, 1 if s % 4 == 2 else .45), .06)
        if c % 2: pon(o, en(c, 12), palmas(R), .2)
        # Cuerdas en pizzicato: arpegio que empuja hacia adelante.
        for s in range(0, 16, 2):
            m = ac[(s // 2) % 3] + (12 if (s // 2) % 4 == 3 else 0)
            pon(o, en(c, s), cuerda(m, .3, R, .99), .2)
        for s, d, m in ((0, 6, raiz - 24), (6, 2, raiz - 17), (8, 6, raiz - 24), (14, 2, raiz - 12)):
            pon(o, en(c, s), bajo(m, d * s16 + .05), .45)
        if c % 4 == 0:
            for k, m in enumerate(ac + [ac[0] + 12]):
                pon(o, en(c, k * 2), campana(m + 24, 1.8), .1)
    # Melodía heroica de metales con saltos de quinta y octava.
    tema = [(0, 0, 6), (6, 7, 2), (8, 12, 6), (14, 11, 2), (16, 9, 4), (20, 7, 4), (24, 4, 4), (28, 7, 4),
            (32, 5, 6), (38, 9, 2), (40, 12, 4), (44, 14, 4), (48, 12, 12), (60, 7, 4),
            (64, 9, 6), (70, 7, 2), (72, 5, 6), (78, 4, 2), (80, 0, 4), (84, 4, 4), (88, 7, 8),
            (96, 9, 6), (102, 12, 2), (104, 14, 8), (112, 11, 4), (116, 14, 4), (120, 19, 8)]
    for rep in range(2):
        for s, d_semi, d in tema:
            m = tono + 12 + d_semi
            pon(o, (rep * 128 + s) * s16, metal(m, d * s16 * .95), .3)
            # Golpe brillante encima de cada nota (marimba la 1ª vez, steel la 2ª): más alegre que una flauta.
            pon(o, (rep * 128 + s) * s16, (marimba(m + 12, max(.5, d * s16 + .3)) if rep == 0 else steel(m + 12, max(.6, d * s16 + .3))), .2)
    o = o / np.abs(o).max() + .55 * selva(len(o), R)
    guarda('menu', o, .6)


# ---------------------------------------------------------------- Barrilón, el tiburón del lago
def jefe_tiburon():
    """Pelea con Barrilón: tambores que golpean como olas, bajo grave en La menor y metales que avisan."""
    R = np.random.default_rng(71)
    bpm, tono = 148, 57
    s16 = 60 / bpm / 4
    prog = [(0, 1), (0, 1), (8, 0), (7, 0), (5, 0), (8, 0), (7, 0), (7, 0)] * 2
    o = np.zeros(int(F * s16 * 16 * len(prog)))
    def en(c, s): return (c * 16 + s) * s16
    for c, (semi, menor) in enumerate(prog):
        raiz = tono + semi
        ac = [raiz, raiz + (3 if menor else 4), raiz + 7]
        for s, f0, v in ((0, 60, 1), (3, 60, .6), (6, 85, .7), (8, 60, 1), (10, 110, .55), (11, 85, .6), (12, 60, .8), (14, 110, .7)):
            pon(o, en(c, s), tambor(f0), .6 * v)
        for s in (4, 12): pon(o, en(c, s), palmas(R), .3)
        for s in range(16): pon(o, en(c, s), maraca(R, 1 if s % 2 else .5), .06)
        # Bajo que corre como la aleta del tiburón.
        for s in range(0, 16, 2): pon(o, en(c, s), bajo(raiz - 24 + (7 if s % 8 == 6 else 0), 2 * s16 + .04), .55)
        for s in (0, 6, 10):
            for k, m in enumerate(ac): pon(o, en(c, s) + k * .01, cuerda(m, .3, R, .99), .16)
    tema = [(0, 12, 4), (4, 15, 2), (6, 14, 2), (8, 12, 4), (12, 10, 4), (16, 8, 6), (22, 7, 2), (24, 8, 4), (28, 11, 4),
            (32, 12, 4), (36, 15, 2), (38, 17, 2), (40, 19, 6), (46, 17, 2), (48, 15, 4), (52, 14, 4), (56, 11, 8)]
    for rep in range(4):
        for s, d_semi, d in tema:
            m = tono + d_semi
            pon(o, (rep * 64 + s) * s16, metal(m, d * s16 * .95), .3)
            pon(o, (rep * 64 + s) * s16, marimba(m + 12, max(.5, d * s16 + .3)), .16)
    guarda('jefe_tiburon', o, .62)


def jefe_mandril():
    """Pelea con el Mandril Escurridizo: juguetona y saltarina, congas que brincan de rama en rama,
    bajo pícaro en Re menor y una marimba que se ríe."""
    R = np.random.default_rng(88)
    bpm, tono = 140, 62
    s16 = 60 / bpm / 4
    prog = [(0, 1), (0, 1), (5, 1), (7, 0), (0, 1), (10, 0), (7, 0), (7, 0)] * 2
    o = np.zeros(int(F * s16 * 16 * len(prog)))
    def en(c, s): return (c * 16 + s) * s16
    for c, (semi, menor) in enumerate(prog):
        raiz = tono + semi
        ac = [raiz, raiz + (3 if menor else 4), raiz + 7]
        for s in (0, 8): pon(o, en(c, s), bombo(), .8)
        for s in (4, 12): pon(o, en(c, s), palmas(R), .3)
        for s, f0 in ((2, 330), (3, 250), (6, 330), (7, 420), (10, 250), (11, 330), (13, 420), (15, 250)):
            pon(o, en(c, s), conga(f0), .34)
        for s in range(16): pon(o, en(c, s), maraca(R, 1 if s % 2 else .5), .06)
        for s, d, k in ((0, 3, 0), (3, 1, 12), (4, 2, 7), (8, 3, 0), (11, 1, 12), (12, 2, 10), (14, 2, 7)):
            pon(o, en(c, s), bajo(raiz - 24 + k, d * s16 + .04), .5)
        for s in (2, 6, 10, 14):
            for k, m in enumerate(ac): pon(o, en(c, s) + k * .01, cuerda(m, .25, R, .99), .14)
    # Tema que sube y baja a saltos, como el mono entre las ramas.
    tema = [(0, 12, 2), (2, 15, 2), (4, 19, 2), (6, 15, 2), (8, 17, 1), (9, 15, 1), (10, 12, 2), (12, 10, 4),
            (16, 12, 2), (18, 15, 2), (20, 19, 2), (22, 22, 2), (24, 24, 4), (28, 19, 4),
            (32, 17, 2), (34, 19, 2), (36, 17, 2), (38, 15, 2), (40, 14, 4), (44, 10, 4),
            (48, 12, 2), (50, 14, 2), (52, 15, 2), (54, 14, 2), (56, 12, 8)]
    for rep in range(4):
        for s, d_semi, d in tema:
            m = tono + d_semi
            pon(o, (rep * 64 + s) * s16, marimba(m, max(.5, d * s16 + .3)), .4)
            pon(o, (rep * 64 + s) * s16 + 3 * s16, marimba(m + 12, .5), .08)
            if rep % 2: pon(o, (rep * 64 + s) * s16, metal(m - 12, d * s16 * .9), .16)
    guarda('jefe_mandril', o, .62)


# ---------------------------------------------------------------- La huida del cóndor (mundo 10)
def huida():
    """Persecución andina montaña abajo: flauta de los Andes, cuatro rasgueado, bombo legüero que
    galopa y bajo que no se detiene, en Mi menor a 152 bpm. Adrenalina pura, sin frenar."""
    R = np.random.default_rng(101)
    bpm, tono = 152, 64
    s16 = 60 / bpm / 4
    # i - VI - III - VII | i - iv - V - i  (dos veces)
    prog = [(0, 1), (8, 0), (3, 0), (10, 0), (0, 1), (5, 1), (7, 0), (0, 1)] * 2
    o = np.zeros(int(F * s16 * 16 * len(prog)))
    def en(c, s): return (c * 16 + s) * s16
    for c, (semi, menor) in enumerate(prog):
        raiz = tono + semi
        ac = [raiz, raiz + (3 if menor else 4), raiz + 7]
        # Bombo legüero al galope: TA-ta-ta TA-ta-ta.
        for s, f0, v in ((0, 62, 1), (3, 90, .5), (4, 90, .6), (6, 62, .8), (8, 62, 1), (11, 90, .5), (12, 90, .6), (14, 120, .7), (15, 120, .5)):
            pon(o, en(c, s), tambor(f0), .6 * v)
        for s in range(16): pon(o, en(c, s), maraca(R, 1 if s % 2 == 0 else .5), .07)
        # Cuatro rasgueado: rasgueos rápidos con el acorde.
        for s in (0, 2, 3, 6, 8, 10, 11, 14):
            for k, m in enumerate(ac + [ac[0] + 12]):
                pon(o, en(c, s) + k * .008, cuerda(m - 12 + 12, .22, R, .985), .1)
        # Bajo que corre.
        for s in range(0, 16, 2):
            m = raiz - 24 + (7 if s in (6, 14) else 12 if s == 10 else 0)
            pon(o, en(c, s), bajo(m, 2 * s16 + .03), .5)
    # La flauta andina: frases en escala menor, con saltos y notas repetidas que apuran.
    tema = [(0, 7, 2), (2, 7, 1), (3, 10, 1), (4, 12, 4), (8, 10, 2), (10, 7, 2), (12, 5, 2), (14, 3, 2),
            (16, 2, 2), (18, 3, 2), (20, 5, 4), (24, 3, 2), (26, 2, 2), (28, 0, 4),
            (32, 7, 2), (34, 7, 1), (35, 10, 1), (36, 12, 2), (38, 15, 2), (40, 14, 4), (44, 12, 2), (46, 10, 2),
            (48, 12, 2), (50, 10, 2), (52, 7, 2), (54, 5, 2), (56, 7, 8),
            (64, 15, 2), (66, 14, 2), (68, 12, 4), (72, 10, 2), (74, 12, 2), (76, 14, 4),
            (80, 15, 2), (82, 17, 2), (84, 19, 4), (88, 17, 2), (90, 15, 2), (92, 14, 4),
            (96, 12, 2), (98, 14, 2), (100, 15, 2), (102, 14, 2), (104, 12, 2), (106, 10, 2), (108, 7, 4),
            (112, 10, 2), (114, 7, 2), (116, 5, 2), (118, 3, 2), (120, 2, 2), (122, 3, 2), (124, 0, 4)]
    for rep in range(2):
        for s, d_semi, d in tema:
            m = tono + 12 + d_semi
            pon(o, (rep * 128 + s) * s16, flauta(m, d * s16 * .92, R), .42)
            if rep == 1: pon(o, (rep * 128 + s) * s16, flauta(m - 12, d * s16 * .92, R), .18)
    # Viento del páramo de fondo.
    viento = np.convolve(R.standard_normal(len(o)), np.ones(400) / 400, 'same')
    o = o / np.abs(o).max() + 1.2 * viento / np.abs(viento).max() * .12
    guarda('huida', o, .62)


# ---------------------------------------------------------------- Los Médanos de Coro (mundo 11)
def medanos():
    """El desierto mágico al atardecer: tambores de golpe que van y vienen como el viento en las
    dunas, cuatro rasgueado, flauta que flota y campanitas de estrellas. Re menor, 116 bpm."""
    R = np.random.default_rng(111)
    bpm, tono = 116, 62
    s16 = 60 / bpm / 4
    prog = [(0, 1), (10, 0), (8, 0), (7, 0), (0, 1), (5, 1), (10, 0), (7, 0)] * 2
    o = np.zeros(int(F * s16 * 16 * len(prog)))
    def en(c, s): return (c * 16 + s) * s16
    for c, (semi, menor) in enumerate(prog):
        raiz = tono + semi
        ac = [raiz, raiz + (3 if menor else 4), raiz + 7]
        for s, f0, v in ((0, 70, 1), (3, 110, .5), (6, 70, .8), (8, 90, .7), (10, 110, .55), (11, 70, .6), (14, 130, .6)):
            pon(o, en(c, s), tambor(f0), .5 * v)
        for s in range(16): pon(o, en(c, s), maraca(R, 1 if s % 2 else .4), .05)
        for s, d, k in ((0, 4, 0), (6, 2, 7), (8, 4, 0), (12, 2, 10), (14, 2, 7)):
            pon(o, en(c, s), bajo(raiz - 24 + k, d * s16 + .05), .5)
        for s in (2, 6, 10, 14):
            for k, m in enumerate(ac): pon(o, en(c, s) + k * .012, cuerda(m, .4, R, .993), .14)
        if c % 2 == 0:
            for k, m in enumerate(sorted(ac) + [ac[0] + 12]):
                pon(o, en(c, k * 3), campana(m + 24, 1.8), .1)
    tema = [(0, 14, 4), (4, 12, 2), (6, 10, 2), (8, 9, 6), (14, 7, 2), (16, 5, 4), (20, 7, 2), (22, 9, 2), (24, 10, 8),
            (32, 14, 4), (36, 15, 2), (38, 17, 2), (40, 19, 6), (46, 17, 2), (48, 15, 4), (52, 14, 4), (56, 12, 8)]
    for rep in range(4):
        for s, d_semi, d in tema:
            m = tono + d_semi
            pon(o, (rep * 64 + s) * s16, flauta(m, d * s16 * .92, R), .36)
            if rep % 2: pon(o, (rep * 64 + s) * s16, marimba(m + 12, max(.5, d * s16 + .3)), .14)
    viento = np.convolve(R.standard_normal(len(o)), np.ones(600) / 600, 'same')
    o = o / np.abs(o).max() + .1 * viento / np.abs(viento).max()
    guarda('medanos', o, .62)


def jefe_escorpion():
    """Pelea con el Escorpión Fantasma: tensa y escurridiza. Congas nerviosas, bajo que se
    arrastra por la arena, cuerdas punteadas y metales que pican. Mi menor, 146 bpm."""
    R = np.random.default_rng(112)
    bpm, tono = 146, 64
    s16 = 60 / bpm / 4
    prog = [(0, 1), (0, 1), (1, 0), (0, 1), (8, 0), (7, 0), (1, 0), (0, 1)] * 2
    o = np.zeros(int(F * s16 * 16 * len(prog)))
    def en(c, s): return (c * 16 + s) * s16
    for c, (semi, menor) in enumerate(prog):
        raiz = tono + semi
        ac = [raiz, raiz + (3 if menor else 4), raiz + 7]
        for s in (0, 7, 10): pon(o, en(c, s), bombo(), .8)
        for s in (4, 12): pon(o, en(c, s), palmas(R), .28)
        for s, f0 in ((1, 420), (2, 330), (5, 250), (6, 420), (9, 330), (13, 420), (14, 250), (15, 330)):
            pon(o, en(c, s), conga(f0), .32)
        for s in range(16): pon(o, en(c, s), maraca(R, 1 if s % 2 else .5), .06)
        for s in range(0, 16, 2): pon(o, en(c, s), bajo(raiz - 24 + (1 if s % 8 == 6 else 0), 2 * s16 + .03), .52)
        for s in (0, 3, 6, 11):
            for k, m in enumerate(ac): pon(o, en(c, s) + k * .008, cuerda(m, .2, R, .985), .14)
    tema = [(0, 12, 2), (2, 13, 1), (3, 12, 1), (4, 15, 2), (6, 12, 2), (8, 19, 3), (11, 18, 1), (12, 16, 4),
            (16, 12, 2), (18, 13, 2), (20, 16, 2), (22, 15, 2), (24, 13, 4), (28, 12, 4),
            (32, 19, 2), (34, 20, 2), (36, 19, 2), (38, 16, 2), (40, 15, 4), (44, 13, 4),
            (48, 12, 2), (50, 15, 2), (52, 13, 2), (54, 12, 2), (56, 11, 4), (60, 12, 4)]
    for rep in range(4):
        for s, d_semi, d in tema:
            m = tono + d_semi
            pon(o, (rep * 64 + s) * s16, metal(m, d * s16 * .9), .28)
            pon(o, (rep * 64 + s) * s16, marimba(m + 12, max(.5, d * s16 + .3)), .14)
    guarda('jefe_escorpion', o, .62)


def jefe_zamurote():
    """Pelea con el Zamurote: un joropo bravo en menor. Arpa en corcheas, bajo a contratiempo,
    maracas sin parar y metales graves que planean como el zamuro. Re menor, 156 bpm."""
    R = np.random.default_rng(113)
    bpm, tono = 156, 62
    s12 = 60 / bpm / 2
    prog = [(0, 1), (0, 1), (5, 1), (7, 0), (0, 1), (8, 0), (5, 1), (7, 0)] * 2
    o = np.zeros(int(F * s12 * 12 * len(prog)))
    def en(c, s): return (c * 12 + s) * s12
    for c, (semi, menor) in enumerate(prog):
        raiz = tono + semi
        ac = [raiz, raiz + (3 if menor else 4), raiz + 7]
        # Tres contra dos: lo que hace galopar al joropo.
        for s in (0, 6): pon(o, en(c, s), bombo(), .85)
        for s in (4, 10): pon(o, en(c, s), palmas(R), .3)
        for s in (2, 4, 8, 10): pon(o, en(c, s), bajo(raiz - 24 if s in (2, 8) else raiz - 17, 2 * s12), .5)
        for s in range(12): pon(o, en(c, s), maraca(R, 1 if s % 3 == 0 else .55), .08)
        for s in (1, 5, 7, 11): pon(o, en(c, s), conga(300 if s % 2 else 240), .24)
        arpa = [ac[0], ac[1], ac[2], ac[0] + 12, ac[2], ac[1]]
        for s in range(12): pon(o, en(c, s), cuerda(arpa[s % 6] + 12, .32, R), .17)
    tema = [(0, 12, 3), (3, 15, 3), (6, 19, 6), (12, 20, 3), (15, 19, 3), (18, 15, 6), (24, 17, 3), (27, 20, 3), (30, 24, 4), (34, 23, 2),
            (36, 19, 8), (48, 24, 3), (51, 22, 3), (54, 19, 6), (60, 20, 3), (63, 17, 3), (66, 15, 6), (72, 17, 2), (74, 15, 2), (76, 14, 2),
            (78, 12, 4), (84, 11, 4), (88, 14, 2), (90, 19, 5)]
    for rep in range(2):
        for s, semi, d in tema:
            m = tono + semi
            pon(o, (rep * 96 + s) * s12, metal(m - 12, d * s12 * .9), .3)
            if rep: pon(o, (rep * 96 + s) * s12, marimba(m + 12, max(.5, d * s12 + .2)), .16)
    guarda('jefe_zamurote', o, .62)


# ---------------------------------------------------------------- La pantalla de Venezuela Rescue
def pad(notas, d):
    """Colchón de cuerdas: cada nota con tres voces apenas desafinadas, que entra y sale lento."""
    x = t(d); o = np.zeros(len(x))
    for m in notas:
        for k, des in enumerate((-.004, 0, .005)):
            ph = PI2 * hz(m) * (1 + des) * x + k
            o += np.sin(ph) + .25 * np.sin(2 * ph) + .08 * np.sin(3 * ph)
    return o * np.minimum(1, x / 1.2) * np.minimum(1, np.maximum(0, d - x) / 1.0)


def conciencia():
    """Amanecer en el Amazonas: un llamado de atención que termina con esperanza. Empieza en
    menor (latidos graves y una flauta sola) y se abre a mayor (vi-IV-I-V) con el tema completo,
    marimba y campanas. La menor / Do mayor, 84 bpm, sobre la selva."""
    R = np.random.default_rng(1212)
    bpm, tono = 84, 57
    s16 = 60 / bpm / 4
    compas = 16 * s16
    # Primera mitad, preocupada: i - VI - iv - V. Segunda, con esperanza: VI - VII - III - i... en mayor relativo.
    prog = [(0, 1), (8, 0), (5, 1), (7, 0)] * 2 + [(8, 0), (10, 0), (3, 0), (10, 0)] * 2
    o = np.zeros(int(F * compas * len(prog)))
    def en(c, s): return (c * 16 + s) * s16
    for c, (semi, menor) in enumerate(prog):
        raiz = tono + semi
        ac = [raiz, raiz + (3 if menor else 4), raiz + 7]
        luz = c >= 8
        pon(o, en(c, 0), pad([m + 12 for m in ac], compas + 1.2), .05 if luz else .04)
        # Latidos: dos golpes graves por compás; en la segunda mitad, tambores que avanzan.
        for s, f0, v in ((0, 55, 1), (3, 60, .55)) + (((8, 70, .7), (12, 90, .45), (14, 70, .5)) if luz else ((8, 55, .8), (11, 60, .45))):
            pon(o, en(c, s), tambor(f0, .7), .5 * v)
        for s, d, k in ((0, 8, 0), (8, 8, 7 if luz else 0)):
            pon(o, en(c, s), bajo(raiz - 24 + k, d * s16), .4)
        # Arpegio de cuerda pulsada, como gotas.
        for s in range(0, 16, 2 if luz else 4):
            m = ac[(s // 2) % 3] + 12 + (12 if (s // 2) % 4 == 3 else 0)
            pon(o, en(c, s), cuerda(m, .6, R, .996), .12)
        if luz and c % 2 == 0:
            for k, m in enumerate(ac + [ac[0] + 12]):
                pon(o, en(c, k * 4), campana(m + 24, 2.2), .08)
    # La flauta: una pregunta (menor) y una respuesta que sube (mayor).
    pregunta = [(0, 12, 6), (6, 15, 2), (8, 14, 8), (16, 12, 4), (20, 10, 4), (24, 7, 8),
                (32, 8, 6), (38, 12, 2), (40, 10, 6), (46, 8, 2), (48, 7, 12), (60, 5, 4)]
    respuesta = [(0, 15, 6), (6, 17, 2), (8, 19, 8), (16, 17, 4), (20, 15, 4), (24, 14, 8),
                 (32, 15, 4), (36, 17, 4), (40, 19, 4), (44, 22, 4), (48, 24, 16)]
    for rep in range(2):
        for s, d_semi, d in pregunta:
            pon(o, (rep * 64 + s) * s16, flauta(tono + d_semi, d * s16 * .94, R), .34)
    for rep in range(2):
        for s, d_semi, d in respuesta:
            m = tono + d_semi
            a = (128 + rep * 64 + s) * s16
            pon(o, a, flauta(m, d * s16 * .94, R), .34)
            pon(o, a, marimba(m + 12, max(.6, d * s16 * .6)), .12)
    o = o / np.abs(o).max() + .5 * selva(len(o), R)
    guarda('conciencia', o, .6)


if __name__ == '__main__':
    aventura()
    alegre('bosque', 118, 55, 'marimba', 1, pajaros=.25)           # Mundo 1: la selva junto a la cueva.
    alegre('musica', 124, 53, 'steel', 2)                            # Mundo 2: la ciudad.
    alegre('musica2', 120, 50, 'marimba', 3, lluvia=.035)            # Mundo 3: la inundación, bajo la lluvia.
    alegre('costa', 132, 57, 'steel', 4, prog=[0, 3, 4, 0, 5, 3, 4, 4, 0, 3, 4, 5, 3, 4, 0, 0])  # Mundo 4: La Guaira en bici.
    alegre('vuelo', 132, 60, 'metal', 5, prog=[0, 5, 3, 4, 0, 5, 3, 4, 3, 4, 0, 5, 3, 4, 0, 0])  # Mundo 5: en avioneta.
    alegre('margarita', 126, 52, 'steel', 6)                         # Mundo 6: Margarita.
    alegre('mar', 96, 58, 'campana', 7, suave=True, vol=.5)          # Bajo el mar.
    alegre('lago', 128, 56, 'steel', 8, prog=[0, 4, 5, 3, 0, 3, 4, 4, 5, 3, 0, 4, 3, 4, 0, 0])  # Mundo 7: el lago en moto de agua.
    jefe_tiburon()
    alegre('zoo', 122, 55, 'marimba', 9, pajaros=.35)               # Mundo 8: el zoológico La Guaricha.
    jefe_mandril()
    huida()                                                          # Mundo 10: la huida del cóndor.
    medanos()                                                        # Mundo 11: los Médanos de Coro.
    jefe_escorpion()
    alegre('basurero', 130, 55, 'steel', 13, prog=[0, 3, 4, 4, 0, 5, 3, 4, 5, 3, 0, 4, 3, 4, 0, 0])  # Mundo 13: San Fernando, detrás del camión.
    jefe_zamurote()
    alegre('persecucion', 148, 52, 'metal', 14, prog=[5, 5, 3, 4, 5, 5, 3, 4, 3, 4, 5, 5, 3, 4, 5, 5])  # Mundo 14: la persecución por Barquisimeto.
    conciencia()                                                     # La pantalla de qué es Venezuela Rescue.
