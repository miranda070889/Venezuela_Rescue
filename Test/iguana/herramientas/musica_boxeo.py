"""Compone la música de las pantallas de escoger: assets/boxeo/musica_boxeo.ogg (rock de pelea) y
musica_calle.ogg (más pesada y callejera), con el público encima: bulla, ovaciones, palmas y silbidos.

La música es propia, nota por nota; el público sale de ambiente.wav y ovacion.wav (dominio público, ver
CREDITOS.md). Todo se suma en un círculo: lo que suena al final sigue al principio y la vuelta no se nota.

    python herramientas/musica_boxeo.py [boxeo|calle]
"""
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
import soundfile as sf

R = 44100
AQUI = Path(__file__).resolve().parent.parent / 'assets' / 'boxeo'
azar = np.random.default_rng(7)


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def filtra(x, curva):
    """Filtro por frecuencias, en círculo. [curva]: (Hz, ganancia)."""
    f = np.fft.rfftfreq(x.shape[-1], 1 / R)
    g = np.interp(np.log10(f + 1), [np.log10(a + 1) for a, _ in curva], [b for _, b in curva])
    return np.fft.irfft(np.fft.rfft(x) * g, x.shape[-1])


class Pista:
    def __init__(self, bpm, compases):
        self.negra = 60 / bpm
        self.n = round(compases * 4 * self.negra * R)
        self.x = np.zeros(self.n)

    def pon(self, tiempo, s, v=1.0):
        """Suma [s] desde [tiempo] (en negras)."""
        i = round(tiempo * self.negra * R) % self.n
        while len(s):
            q = min(len(s), self.n - i)
            self.x[i:i + q] += s[:q] * v
            s, i = s[q:], 0


# --- Instrumentos ------------------------------------------------------------------------------

@lru_cache(None)
def cuerda(midi, dura, tapada, toma):
    """Una cuerda de guitarra pulsada; [tapada] con la mano, seca y grave. [toma]: cada vez es otra."""
    a = np.random.default_rng(midi * 97 + toma)
    t = np.arange(int(dura * R)) / R
    f = hz(midi) * 2 ** (a.normal(0, 3) / 1200)
    s = np.zeros(len(t))
    for k in range(1, 26):
        if k * f > 9000:
            break
        cae = (9 + 1.6 * k) if tapada else (.9 + .22 * k)
        s += np.sin(2 * np.pi * k * f * t + a.uniform(0, 6)) * np.sin(np.pi * k * .17) / k ** (1.25 if tapada else .95) * np.exp(-t * cae)
    s[:90] *= np.linspace(0, 1, 90)
    q = min(900, len(s))
    s[-q:] *= np.linspace(1, 0, q)
    return s


def guitarra(p, fuerza):
    """El amplificador: satura y pasa por la caja."""
    x = np.tanh(p.x * fuerza)
    return filtra(x, [(0, 0), (70, .1), (110, 1), (400, .85), (900, .8), (2400, 1.25), (4200, .7), (6000, .12), (9000, 0)])


@lru_cache(None)
def solista(midi, dura, vibra):
    """La melodía: una guitarra sostenida con vibrato, sin aspereza."""
    t = np.arange(int(dura * R)) / R
    f = hz(midi) * 2 ** (vibra * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - .18) * 4, 0, 1) / 1200)
    f *= 2 ** (-70 * np.exp(-t * 45) / 1200)
    fase = 2 * np.pi * np.cumsum(f) / R
    s = sum(np.sin(fase * k) / k ** 1.05 for k in range(1, 16))
    e = np.minimum(1, t / .008) * np.exp(-t * .55)
    q = min(1800, len(s))
    e[-q:] *= np.linspace(1, 0, q)
    return s * e


@lru_cache(None)
def bajo(midi, dura):
    t = np.arange(int(dura * R)) / R
    f = hz(midi)
    s = sum(np.sin(2 * np.pi * f * k * t) / k ** 1.3 * np.exp(-t * (.8 + .5 * k)) for k in range(1, 12))
    e = np.minimum(1, t / .004)
    q = min(1200, len(s))
    e[-q:] *= np.linspace(1, 0, q)
    return np.tanh(s * 1.5) * e


def _t(d):
    return np.arange(int(d * R)) / R


def _ruido(d, curva):
    return filtra(azar.normal(0, 1, int(d * R)), curva)


t = _t(.42)
BOMBO = np.tanh(2.2 * np.sin(2 * np.pi * (47 * t + 5.2 * (1 - np.exp(-t * 34)))) * np.exp(-t * 8.5)) + .25 * np.exp(-t * 400)
t = _t(.34)
CAJA = _ruido(.34, [(0, 0), (150, .3), (1200, 1), (6000, .9), (12000, .2)]) * np.exp(-t * 15) * .75 + np.sin(2 * np.pi * (185 * t + 1.2 * (1 - np.exp(-t * 60)))) * np.exp(-t * 20) * .9
CAJA = np.tanh(CAJA * 1.5)
t = _t(.07)
PLATILLO = _ruido(.07, [(0, 0), (5500, 0), (8000, 1), (15000, .6)]) * np.exp(-t * 65)
t = _t(.28)
ABIERTO = _ruido(.28, [(0, 0), (5000, 0), (7500, 1), (15000, .6)]) * np.exp(-t * 13)
t = _t(2.2)
CRASH = _ruido(2.2, [(0, 0), (1500, .05), (4000, .8), (12000, .8), (17000, .2)]) * np.exp(-t * 2.4)


def tom(f):
    t = _t(.5)
    return np.tanh(1.8 * np.sin(2 * np.pi * (f * t + f * .035 * (1 - np.exp(-t * 25)))) * np.exp(-t * 7))


def palmas():
    """Mucha gente dando la misma palmada, no todos a la vez."""
    s = np.zeros(int(.3 * R))
    for _ in range(26):
        i = int(abs(azar.normal(0, .011)) * R)
        t = _t(.05)
        g = _ruido(.05, [(0, 0), (500, .2), (azar.uniform(1000, 2200), 1), (4500, .3), (9000, 0)]) * np.exp(-t * 110)
        s[i:i + len(g)] += g * azar.uniform(.4, 1)
    return s * .75


def silbido(tipo):
    """Un silbido de los que se hacen con los dedos: sube y baja de golpe, con aire."""
    d = {'largo': .85, 'doble': .62, 'corto': .34}[tipo]
    t = _t(d)
    u = t / d
    base = azar.uniform(1750, 2300)
    puntos = {
        'largo': ([0, .12, .55, .8, 1], [.75, 1.35, 1.42, 1.1, .72]),
        'doble': ([0, .2, .38, .42, .6, 1], [.9, 1.3, 1.25, .85, 1.55, .8]),
        'corto': ([0, .5, 1], [.8, 1.4, 1.2]),
    }[tipo]
    f = base * np.interp(u, *puntos) * (1 + .006 * np.cumsum(azar.normal(0, 1, len(t))) / np.sqrt(len(t)))
    fase = 2 * np.pi * np.cumsum(f) / R
    e = np.clip(u / .05, 0, 1) * np.clip((1 - u) / .14, 0, 1)
    if tipo == 'doble':
        e *= 1 - .92 * np.exp(-((u - .40) / .035) ** 2)
    aire = _ruido(d, [(0, 0), (1500, .3), (3000, 1), (6000, .3), (9000, 0)])
    return (np.sin(fase) + .12 * np.sin(2 * fase) + .07 * aire) * e


def sala(x, dura, cuanto):
    """El eco de un coliseo (en círculo). Un lado es distinto del otro: abre el sonido."""
    n = x.shape[-1]
    t = np.arange(n) / R
    sale = []
    for lado in range(2):
        eco = np.random.default_rng(50 + lado).normal(0, 1, n) * np.exp(-t * 6.9 / dura) * (t > .018)
        eco = filtra(eco, [(0, 0), (200, .5), (700, 1), (3000, .7), (7000, .1), (12000, 0)])
        eco /= np.sqrt((eco ** 2).sum())
        sale.append(np.fft.irfft(np.fft.rfft(x[lado] if x.ndim > 1 else x) * np.fft.rfft(eco), n) * cuanto)
    return np.array(sale)


def grabado(nombre):
    s, r = sf.read(AQUI / f'{nombre}.wav')
    s = s if s.ndim == 1 else s.mean(1)
    return np.interp(np.arange(int(len(s) * R / r)) * r / R, np.arange(len(s)), s)


def nivel(x, rms):
    return x * rms / max(1e-9, np.sqrt((x ** 2).mean()))


def mezcla(nombre, nueva, riff, acordes, graves, melodia, bombo, caja, resto, bulla, voces, fuerza):
    """[riff], [acordes]: (tiempo, nota, dura, tapada, v). [melodia]: (tiempo, nota, dura)."""
    seg = nueva().negra
    lados = []
    for lado in range(2):
        # Dos guitarras tocan lo mismo, cada una por su lado.
        g = nueva()
        for i, (cuando, nota, dura, tapada, v) in enumerate(riff + acordes):
            for q in (0, 7, 12):
                g.pon(cuando + .012 * (lado - .5) + azar.normal(0, .003), cuerda(nota + q, round(dura * seg, 3), tapada, lado * 5 + i % 3), v * (.8 if q == 12 else 1))
        lados.append(nivel(guitarra(g, fuerza), .115))
    gui = np.array(lados)
    b, m, k, c, r, u = (nueva() for _ in range(6))
    for cuando, nota, dura in graves:
        b.pon(cuando, bajo(nota, round(dura * seg, 3)))
    for cuando, nota, dura in melodia:
        m.pon(cuando, solista(nota, round(dura * seg, 3), 26))
    for cuando in bombo:
        k.pon(cuando, BOMBO)
    for cuando, v in caja:
        c.pon(cuando, CAJA, v)
    for cuando, s, v in resto:
        r.pon(cuando, s, v)
    # El público: la bulla corrida de fondo, y encima lo que se grita.
    crudo = grabado('ambiente')
    fondo = np.zeros((2, k.n))
    for lado in range(2):
        s = nueva()
        x, i = len(crudo) // 2 * lado, 0
        paso = int(3.5 * R)
        ventana = np.sin(np.linspace(0, np.pi, 2 * paso)) ** 2
        while i * paso < k.n:
            q = np.take(crudo, np.arange(x, x + 2 * paso), mode='wrap')
            s.pon(i * k.n / round(k.n / paso) / R / seg, q * ventana)
            x, i = x + int(4.3 * R), i + 1
            if i >= round(k.n / paso):
                break
        fondo[lado] = nivel(s.x, bulla)
    gritos = np.zeros((2, k.n))
    for cuando, s, v, donde in voces:
        q = nueva()
        q.pon(cuando, s, v)
        gritos += np.array([q.x * np.sqrt(1 - donde), q.x * np.sqrt(donde)])
    bat = k.x * .52 + c.x * .36 + r.x
    mel = nivel(filtra(np.tanh(m.x * .9), [(0, 0), (200, .5), (700, 1), (2600, 1), (4500, .4), (8000, 0)]), .062) if melodia else m.x
    # El bombo aparta al bajo y a las guitarras un instante: así se siente el golpe.
    golpe = np.abs(filtra(k.x ** 2, [(0, 1), (8, 1), (20, 0)]))
    hueco = 1 - .38 * np.clip(golpe / (golpe.max() + 1e-9), 0, 1)
    seco = gui * hueco + nivel(b.x, .125) * hueco + bat + mel
    t = seco + sala(np.array([c.x * .36 + r.x * .7 + mel * 1.3] * 2) + gui * .25, 1.5, .30) + fondo + gritos * .55 + sala(gritos, 2.4, .8)
    t -= t.mean(1, keepdims=True)
    # Para el parlante de un teléfono, que casi no da graves: la fuerza va en los medios.
    t = filtra(t, [(0, 0), (35, .2), (60, .38), (110, .55), (220, .95), (700, 1.5), (2200, 2.4), (6000, 2.2), (12000, 1.7), (16000, .8), (19000, 0)])
    t = np.tanh(t / np.abs(t).max() * 2.3)
    t *= .80 / np.abs(t).max()
    # Por pedazos: de una sola vez el compresor de ogg se cae con archivos largos.
    with sf.SoundFile(AQUI / f'musica_{nombre}.ogg', 'w', R, 2, format='OGG', subtype='VORBIS', compression_level=.68) as f:
        for i in range(0, t.shape[1], R):
            f.write(t.T[i:i + R])
    print(nombre, f'{t.shape[1] / R:.1f} s', f'rms {np.sqrt((t ** 2).mean()):.3f}', f'vuelta {np.abs(t[:, 0] - t[:, -1]).max():.3f}')


def ambientar(compases, azar_, ovaciones):
    """Silbidos regados y ovaciones en su sitio."""
    grito = grabado('ovacion')
    grito = grito / np.abs(grito).max()
    v = [(c * 4, grito, .30, azar_.uniform(.35, .65)) for c in ovaciones]
    for i in range(compases):
        if azar_.random() < .62:
            v.append((i * 4 + azar_.uniform(0, 3.6), silbido(azar_.choice(['largo', 'doble', 'corto'])), azar_.uniform(.05, .12), azar_.uniform(.05, .95)))
    return v


def boxeo():
    """118 por minuto, en la menor. Riff galopado, puente con palmas y un tema que sube."""
    compases = 24
    nueva = lambda: Pista(118, compases)
    LA, DO, RE, MI, FA, SOL = 45, 48, 50, 40, 41, 43
    riff, acordes, graves, melodia, bombo, caja, resto = [], [], [], [], [], [], []

    def galope(c, nota):
        # Corchea y dos semicorcheas: el trote de una pelea que arranca.
        for q in range(4):
            for d, v in ((0, 1), (.5, .75), (.75, .8)):
                riff.append((c * 4 + q + d, nota, .24, True, v))

    def golpes(c, serie):
        for d, nota, dura in serie:
            acordes.append((c * 4 + d, nota, dura, False, 1))

    def tambor(c, lleno):
        x = c * 4
        bombo.extend([x, x + 1.5, x + 2, x + 3.5] if lleno else [x, x + 2])
        caja.extend([(x + 1, 1), (x + 3, 1)])
        resto.extend([(x + i / 2, ABIERTO if lleno and i % 2 else PLATILLO, .10 if i % 2 else .14) for i in range(8)])

    # 1-8: el riff, con cortes al final de cada par.
    for c in range(8):
        base = [LA, LA, FA, SOL, LA, LA, RE, MI][c]
        if c % 2 == 0:
            galope(c, base)
            graves += [(c * 4 + i / 2, base - 12 if base > 43 else base, .46) for i in range(8)]
        else:
            corte = {1: [(0, LA, .9), (1.5, DO, .9), (2.5, RE, 1.4)], 3: [(0, SOL, 1.4), (1.5, SOL, .5), (2, SOL, 1.9)], 5: [(0, LA, .9), (1.5, DO, .9), (2.5, SOL, 1.4)], 7: [(0, MI, 1.4), (1.5, MI, .5), (2, MI, 1.9)]}[c]
            golpes(c, corte)
            graves += [(c * 4 + d, n - 12 if n > 43 else n, dura) for d, n, dura in corte]
        tambor(c, False)
    # 9-16: el tema, sobre acordes largos.
    for i, n in enumerate([LA, FA, DO, SOL, LA, FA, RE, MI]):
        c = 8 + i
        golpes(c, [(0, n, 1.4), (1.5, n, 1.0), (2.5, n, 1.45)])
        graves += [(c * 4 + q / 2, n - 12 if n > 43 else n, .46) for q in range(8)]
        tambor(c, True)
    canto = [(0, 76, 1.5), (1.5, 74, .5), (2, 72, 1), (3, 69, 1), (4, 72, 1.5), (5.5, 74, .5), (6, 72, 2), (8, 79, 1.5), (9.5, 76, .5), (10, 74, 1), (11, 72, 1), (12, 74, 3.6),
             (16, 76, 1.5), (17.5, 77, .5), (18, 76, 1), (19, 72, 1), (20, 81, 2.4), (22.5, 79, 1.4), (24, 77, 1.5), (25.5, 76, .5), (26, 74, 1), (27, 77, 1), (28, 76, 3.8)]
    melodia += [(32 + a, n, d * .97) for a, n, d in canto]
    # 17-20: solo tambores, palmas y el público; 21-24: todo otra vez, subiendo.
    for c in range(16, 20):
        x = c * 4
        bombo += [x, x + .5, x + 2, x + 2.5]
        resto += [(x + q, palmas(), .50) for q in (1, 3)]
        resto += [(x + 3 + q / 4, tom(f), .22) for q, f in enumerate((150, 125, 100, 80))] if c % 2 else []
        golpes(c, [(0, [LA, FA, RE, MI][c - 16], 3.8)])
        graves.append((x, [LA - 12, FA, RE - 12, MI][c - 16], 3.6))
    for i, n in enumerate([LA, DO, RE, MI]):
        c = 20 + i
        galope(c, n)
        graves += [(c * 4 + q / 2, n - 12 if n > 43 else n, .46) for q in range(8)]
        tambor(c, True)
        resto += [(c * 4 + q, palmas(), .30) for q in (1, 3)]
    caja += [(23 * 4 + 2 + q / 4, .45 + .06 * q) for q in range(8)]
    resto += [(c * 4, CRASH, .15) for c in (0, 8, 12, 16, 20)]
    mezcla('boxeo', nueva, riff, acordes, graves, melodia, bombo, caja, resto, .040, ambientar(compases, azar, (0, 7.5, 15.5, 19)), 3.2)


def calle():
    """94 por minuto, en mi menor: caja a contratiempo, bajo hondo y un riff que arrastra."""
    compases = 20
    nueva = lambda: Pista(94, compases)
    MI, SOL, LA, SI, DO, RE, SIB = 40, 43, 45, 47, 48, 50, 46
    riff, acordes, graves, melodia, bombo, caja, resto = [], [], [], [], [], [], []
    frase = [(0, MI, .7, False), (.75, MI, .22, True), (1, MI, .22, True), (1.5, SOL, .45, False), (2, MI, .22, True), (2.25, MI, .22, True), (2.5, LA, .45, False), (3, SIB, .22, False), (3.25, LA, .22, False), (3.5, SOL, .45, False)]
    cierre = [(0, MI, .7, False), (.75, MI, .22, True), (1, MI, .22, True), (1.5, DO, .9, False), (2.5, SI, .45, False), (3, LA, .45, False), (3.5, SI, .45, False)]
    for c in range(compases):
        x = c * 4
        solo = 12 <= c < 16
        if solo:
            # El corral: pisotones y palmas, con un acorde que se queda colgado.
            n = [MI, DO, LA, SI][c - 12]
            acordes.append((x, n, 3.8, False, 1))
            graves.append((x, n if n < 45 else n - 12, 3.7))
            resto += [(x + q, tom(70), .42) for q in (0, .5, 2, 2.5)] + [(x + q, palmas(), .55) for q in (1, 3)]
            bombo += [x, x + .5, x + 2, x + 2.5]
        else:
            for d, n, dura, tapada in (cierre if c % 4 == 3 else frase):
                riff.append((x + d, n, dura, tapada, .8 if tapada else 1))
                if not tapada:
                    graves.append((x + d, n if n < 45 else n - 12, dura))
            bombo += [x, x + .75, x + 2.5] + ([x + 2.25] if c % 2 else [])
            caja += [(x + 1, 1), (x + 3, 1)] + ([(x + 3.75, .4)] if c % 2 else [])
            resto += [(x + q / 4, PLATILLO, .15 if q % 4 == 0 else (.10 if q % 2 == 0 else .05)) for q in range(16)]
            if c >= 16:
                resto += [(x + q, palmas(), .34) for q in (1, 3)]
    # 5-12 y 17-20: una frase corta que contesta al riff.
    contesta = [(2, 71, .5), (2.5, 74, .5), (3, 76, 2.4), (6.5, 74, .5), (7, 71, .9), (10, 71, .5), (10.5, 74, .5), (11, 79, 1.9), (13, 78, .5), (13.5, 76, .5), (14, 71, 1.9)]
    for ini in (16, 32, 64):
        melodia += [(ini + a, n, d * .97) for a, n, d in contesta]
    resto += [(c * 4, CRASH, .15) for c in (0, 4, 8, 12, 16)]
    mezcla('calle', nueva, riff, acordes, graves, melodia, bombo, caja, resto, .046, ambientar(compases, azar, (0, 7.5, 11.5, 15)), 4.2)


for f in (boxeo, calle):
    if not sys.argv[1:] or f.__name__ in sys.argv[1:]:
        f()
