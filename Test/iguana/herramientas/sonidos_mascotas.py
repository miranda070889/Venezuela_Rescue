"""Los sonidos de Pet Battle (assets/mascotas/): la música de fondo del combate y los efectos.

    python herramientas/sonidos_mascotas.py

Todo es propio, hecho con números (sin grabaciones de nadie). La música es un tema de batalla en re menor:
batería que empuja, un bajo que galopa, cuerdas, metales con la melodía y un arpegio. Se suma en un
círculo (como musica_boxeo.py): lo que suena al final sigue al principio y la vuelta no se nota.
"""
import wave
from functools import lru_cache
from pathlib import Path

import numpy as np
import soundfile as sf

F = 44100
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'mascotas'
azar = np.random.default_rng(23)


def hz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def _t(d):
    return np.arange(int(d * F)) / F


def filtra(x, curva):
    """Filtro por frecuencias (en círculo). [curva]: (Hz, ganancia)."""
    f = np.fft.rfftfreq(x.shape[-1], 1 / F)
    g = np.interp(np.log10(f + 1), [np.log10(a + 1) for a, _ in curva], [b for _, b in curva])
    return np.fft.irfft(np.fft.rfft(x) * g, x.shape[-1])


def ruido(d, curva):
    return filtra(azar.normal(0, 1, int(d * F)), curva)


def nivel(x, rms):
    return x * rms / max(1e-9, np.sqrt((x ** 2).mean()))


def pon(o, x, desde, k=1.0):
    i = int(desde * F)
    n = min(len(x), len(o) - i)
    if n > 0:
        o[i:i + n] += x[:n] * k


def barrido(d, f0, f1, curva=1.0):
    """La fase de un tono que va de [f0] a [f1] Hz (exponencial; [curva] lo tuerce)."""
    t = _t(d)
    u = (t / d) ** curva
    f = f0 * (f1 / f0) ** u
    return 2 * np.pi * np.cumsum(f) / F, t


def eco(x, dura, cuanto, semilla=5):
    """Una sala: cola de ruido que se apaga en [dura] s."""
    n = len(x) + int(dura * F)
    t = np.arange(int(dura * F)) / F
    e = np.random.default_rng(semilla).normal(0, 1, len(t)) * np.exp(-t * 6.9 / dura) * (t > .012)
    e = filtra(e, [(0, 0), (200, .5), (800, 1), (3500, .6), (8000, .1), (12000, 0)])
    e /= np.sqrt((e ** 2).sum())
    y = np.zeros(n)
    y[:len(x)] = x
    m = 1 << int(np.ceil(np.log2(n + len(e))))
    h = np.fft.irfft(np.fft.rfft(y, m) * np.fft.rfft(e, m), m)[:n]
    return y + h * cuanto


# =============================================================================================
# Efectos

def guarda(n, x, pico=.89):
    x = np.asarray(x, float)
    x = np.tanh(x / np.abs(x).max() * 1.4)
    a = int(F * .002)
    x[:a] *= np.linspace(0, 1, a)
    m = min(int(F * .04), len(x) // 4)
    x[-m:] *= np.linspace(1, 0, m) ** 2
    x -= x.mean()
    x = x / np.abs(x).max() * pico
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    return x


def golpe():
    """Un golpe de cuerpo o una mordida: un bombazo grave y un chasquido."""
    o = np.zeros(int(F * .34))
    fase, t = barrido(.3, 170, 48, .5)
    pon(o, np.sin(fase) * np.exp(-t * 14), 0, 1)
    pon(o, ruido(.12, [(0, 0), (300, .6), (1500, 1), (5000, .5), (9000, 0)]) * np.exp(-_t(.12) * 40), 0, .9)
    pon(o, ruido(.02, [(0, 0), (2000, 1), (8000, 1), (14000, 0)]) * np.exp(-_t(.02) * 200), 0, .7)
    return o


def critico():
    """Más pesado, con un crujido y un brillo que suena después."""
    o = np.zeros(int(F * .7))
    fase, t = barrido(.45, 210, 40, .45)
    pon(o, np.tanh(2 * np.sin(fase)) * np.exp(-t * 9), 0, 1.1)
    pon(o, ruido(.2, [(0, 0), (200, .7), (1200, 1), (6000, .7), (11000, 0)]) * np.exp(-_t(.2) * 22), 0, 1)
    # El crujido: chasquidos muy seguidos.
    for k in range(7):
        pon(o, ruido(.012, [(0, 0), (2500, 1), (9000, .8), (15000, 0)]) * np.exp(-_t(.012) * 300), .004 + k * .011 + azar.uniform(0, .004), .8)
    # El brillo: campanitas agudas que bajan.
    t = _t(.5)
    brillo = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * c) for f, c in [(2637, 7), (3520, 9), (4699, 11), (5274, 14)])
    pon(o, brillo * np.minimum(1, t / .005), .06, .22)
    return o


def fuego():
    """Una llamarada: soplo que sube y ruge, con chisporroteo."""
    d = .95
    t = _t(d)
    env = np.minimum(1, t / .12) * np.exp(-np.maximum(0, t - .25) * 4.2)
    rugido = ruido(d, [(0, 0), (60, .8), (250, 1), (900, .7), (2500, .3), (6000, .1), (10000, 0)])
    # El ruido late, como las lenguas de fuego.
    late = 1 + .35 * np.sin(2 * np.pi * 13 * t + 2 * np.sin(2 * np.pi * 3 * t))
    soplo = ruido(d, [(0, 0), (800, .3), (2500, 1), (6000, .8), (12000, .2), (16000, 0)])
    o = nivel(rugido, 1) * env * late + nivel(soplo, .5) * env * np.minimum(1, t / .3)
    for _ in range(26):
        c = azar.uniform(.05, .85)
        pon(o, ruido(.008, [(0, 0), (3000, 1), (10000, .6), (15000, 0)]) * np.exp(-_t(.008) * 400), c, azar.uniform(.5, 1.4))
    return o


def tierra():
    """Roca que se parte: un retumbo hondo y piedras que caen."""
    d = 1.1
    t = _t(d)
    o = np.zeros(len(t))
    fase, tt = barrido(.9, 70, 32, .6)
    pon(o, np.tanh(1.8 * np.sin(fase) * (1 + .4 * np.sin(2 * np.pi * 9 * tt))) * np.exp(-tt * 3.5), 0, 1)
    pon(o, ruido(d, [(0, 0), (40, 1), (200, .8), (600, .3), (2000, .05), (4000, 0)]) * np.exp(-t * 3), 0, 2.2)
    pon(o, ruido(.08, [(0, 0), (400, .6), (2000, 1), (6000, .5), (10000, 0)]) * np.exp(-_t(.08) * 45), 0, 1)
    for _ in range(16):
        c = azar.uniform(.08, .9)
        f = azar.uniform(700, 2200)
        tt = _t(.05)
        pon(o, (np.sin(2 * np.pi * f * tt) * .6 + ruido(.05, [(0, 0), (f * .5, 1), (f * 3, .4), (12000, 0)]) * .5) * np.exp(-tt * 70), c, azar.uniform(.15, .45) * (1 - c * .6))
    return o


def aliento():
    """Aliento radiactivo: un siseo que vibra, con un zumbido eléctrico debajo."""
    d = 1.0
    t = _t(d)
    env = np.minimum(1, t / .08) * np.exp(-np.maximum(0, t - .55) * 7)
    siseo = ruido(d, [(0, 0), (1500, .2), (4000, 1), (9000, .8), (14000, .2), (17000, 0)])
    zum = sum(np.sin(2 * np.pi * 110 * k * t + .8 * np.sin(2 * np.pi * 7 * t)) / k for k in range(1, 14))
    trino = np.sin(2 * np.pi * (900 + 400 * np.sin(2 * np.pi * 22 * t)) * t)
    return (nivel(siseo, 1) * (1 + .3 * np.sin(2 * np.pi * 31 * t)) + nivel(zum, .45) + nivel(trino, .15)) * env


def escudo():
    """El escudo que se levanta: un barrido brillante y un acorde de cristal."""
    d = .9
    t = _t(d)
    o = np.zeros(len(t))
    fase, tt = barrido(.35, 300, 1400, .7)
    pon(o, (np.sin(fase) + .3 * np.sin(2 * fase)) * np.sin(np.pi * tt / .35), 0, .5)
    for f, k in [(1046.5, 1), (1318.5, .8), (1568, .7), (2093, .5)]:
        tt = _t(.65)
        vibra = 1 + .004 * np.sin(2 * np.pi * 6 * tt)
        pon(o, np.sin(2 * np.pi * f * vibra * tt) * np.minimum(1, tt / .02) * np.exp(-tt * 4.5), .18, k * .6)
    pon(o, ruido(d, [(0, 0), (5000, 0), (8000, 1), (14000, .6), (17000, 0)]) * np.sin(np.pi * np.minimum(1, t / .5)) ** 2, 0, .12)
    return o


def cura():
    """La curación: notas de campanita que suben, con un brillo de aire."""
    o = np.zeros(int(F * 1.1))
    for i, n in enumerate([72, 76, 79, 84, 88]):
        t = _t(.7)
        f = hz(n)
        s = np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 6) + .15 * np.sin(2 * np.pi * 3.01 * f * t) * np.exp(-t * 9)
        pon(o, s * np.minimum(1, t / .006) * np.exp(-t * 4), i * .085, .5)
    t = _t(1.1)
    pon(o, ruido(1.1, [(0, 0), (3000, 0), (6000, 1), (12000, .5), (16000, 0)]) * np.sin(np.pi * t / 1.1) ** 2, 0, .1)
    return eco(o, .6, .25)[:int(F * 1.1)]


def voz_bestia(d, f0, f1, formantes, aspero=.5, curva=.6):
    """Una garganta grande: un pulso grave áspero que pasa por la boca ([formantes]: Hz)."""
    fase, t = barrido(d, f0, f1, curva)
    fase = fase + aspero * np.sin(2 * np.pi * 38 * t) * azar.normal(1, .2)
    pulso = sum(np.sin(k * fase) / k ** .8 for k in range(1, 40))
    pulso += aspero * ruido(d, [(0, 0), (100, .5), (600, 1), (3000, .6), (8000, 0)]) * 3
    sale = 0
    for f, ancho, g in formantes:
        sale = sale + g * filtra(pulso, [(0, 0), (f - ancho * 2, 0), (f - ancho, .4), (f, 1), (f + ancho, .4), (f + ancho * 2, 0), (20000, 0)])
    return sale, t


def rugido():
    """Un rugido de bestia: sube, aguanta y se quiebra."""
    d = 1.15
    s, t = voz_bestia(d, 95, 70, [(450, 140, 1), (900, 220, .8), (2200, 400, .35)], aspero=.9, curva=.4)
    env = np.minimum(1, t / .14) * np.exp(-np.maximum(0, t - .55) * 4.5) * (1 + .25 * np.sin(2 * np.pi * 7 * t))
    return eco(s * env, .5, .3)[:len(t)]


def aullido():
    """Cerberus: tres gruñidos que se pisan y un aullido que sube encima."""
    d = 1.2
    o = np.zeros(int(F * d))
    for i, (f, dd) in enumerate([(120, .55), (150, .5), (100, .6)]):
        s, t = voz_bestia(dd, f, f * .8, [(500, 150, 1), (1100, 250, .6)], aspero=1.2)
        env = np.minimum(1, t / .04) * np.exp(-t * 3) * (1 + .5 * np.sin(2 * np.pi * (24 + 5 * i) * t))
        pon(o, s * env, i * .09, .8)
    # El aullido: vocal "u" que sube y baja.
    fase, t = barrido(.85, 380, 600, .35)
    fase = fase + .02 * np.sin(2 * np.pi * 5.5 * t) * 2 * np.pi * 10
    v = sum(np.sin(k * fase) / k ** 1.6 for k in range(1, 10))
    v = filtra(v, [(0, 0), (250, .6), (500, 1), (1000, .6), (2500, .15), (5000, 0)])
    env = np.sin(np.pi * np.minimum(1, t / .85)) ** .7
    pon(o, v * env, .3, 1.2)
    return eco(o, .7, .35)[:int(F * d)]


def estado():
    """Un estado encima (aturdido, quemado...): un tono que se tambalea y baja."""
    d = .75
    fase, t = barrido(d, 660, 330, 1)
    fase = fase + 3 * np.sin(2 * np.pi * 9 * t)
    s = np.sin(fase) + .4 * np.sin(1.5 * fase) + .2 * np.sin(3 * fase)
    o = s * np.minimum(1, t / .01) * np.exp(-t * 2.8)
    pon(o, ruido(.2, [(0, 0), (2000, .6), (6000, 1), (12000, 0)]) * np.exp(-_t(.2) * 18), 0, .25)
    return o


def falla():
    """Un golpe al aire: un silbido que pasa."""
    d = .32
    t = _t(d)
    env = np.sin(np.pi * t / d) ** 2
    pasa = filtra(azar.normal(0, 1, len(t)), [(0, 0), (500, .2), (1400, 1), (3000, .6), (7000, 0)])
    # El silbido cambia de tono al pasar: dos bandas que se mueven.
    fase, _ = barrido(d, 1200, 500, 1)
    return nivel(pasa, 1) * env * (1 + .5 * np.sin(fase * .002 + 2 * np.pi * 3 * t)) + .1 * np.sin(fase) * env


def cae():
    """Cae: un tono triste que baja y el golpe contra el suelo."""
    o = np.zeros(int(F * 1.15))
    fase, t = barrido(.7, 520, 110, 1.4)
    s = (np.sin(fase) + .5 * np.sin(2 * fase) + .25 * np.sin(3 * fase)) * np.minimum(1, t / .01) * np.exp(-t * 1.5)
    pon(o, s, 0, .55)
    fase, t = barrido(.4, 110, 38, .5)
    pon(o, np.tanh(1.6 * np.sin(fase)) * np.exp(-t * 9), .68, 1)
    pon(o, ruido(.25, [(0, 0), (80, 1), (500, .5), (2000, .1), (4000, 0)]) * np.exp(-_t(.25) * 14), .68, 1.4)
    return o


def entra():
    """Sale una mascota: un ¡fuush! que sube y un pop."""
    o = np.zeros(int(F * .55))
    d = .35
    t = _t(d)
    viento = filtra(azar.normal(0, 1, len(t)), [(0, 0), (600, .4), (2000, 1), (6000, .7), (12000, 0)])
    fase, _ = barrido(d, 250, 1300, 1.5)
    pon(o, nivel(viento, 1) * (t / d) ** 2 + .4 * np.sin(fase) * (t / d), 0, .8)
    tt = _t(.2)
    pon(o, np.sin(2 * np.pi * 880 * tt + 4 * np.exp(-tt * 40)) * np.exp(-tt * 18) + .5 * np.sin(2 * np.pi * 1320 * tt) * np.exp(-tt * 25), d, 1)
    return o


def renacer():
    """El Fénix renace: un fuego que crece, un acorde mayor que sube y un estallido de luz."""
    d = 1.6
    t = _t(d)
    o = np.zeros(len(t))
    crece = (t / d) ** 1.5
    llama = ruido(d, [(0, 0), (80, .7), (300, 1), (1200, .6), (4000, .3), (9000, 0)])
    pon(o, nivel(llama, 1) * crece * (1 + .3 * np.sin(2 * np.pi * 11 * t)), 0, .7)
    for n in [62, 66, 69, 74, 78, 81]:
        fase, tt = barrido(1.25, hz(n - 12), hz(n), .6)
        pon(o, (np.sin(fase) + .3 * np.sin(2 * fase)) * (tt / 1.25) ** 1.2, 0, .22)
    # El estallido final y su brillo.
    tt = _t(.45)
    pon(o, ruido(.45, [(0, 0), (200, .6), (1500, 1), (8000, .8), (14000, 0)]) * np.exp(-tt * 9), 1.18, 1.1)
    for f in [1175, 1480, 1760, 2349]:
        pon(o, np.sin(2 * np.pi * f * tt) * np.exp(-tt * 6), 1.18, .3)
    return eco(o, .8, .3)[:len(t)]


def trompeta(n, d, brillo=1.0):
    """Un metal: armónicos que se abren al atacar."""
    t = _t(d)
    f = hz(n) * (1 + .003 * np.sin(2 * np.pi * 5.5 * t) * np.clip((t - .15) * 5, 0, 1))
    fase = 2 * np.pi * np.cumsum(f) / F
    abre = np.minimum(1, t / .05)
    s = sum(np.sin(k * fase) / k * np.exp(-k * (.55 - .3 * abre) / brillo) for k in range(1, 18) if hz(n) * k < 12000)
    e = np.minimum(1, t / .015) * (1 - .25 * np.minimum(1, t / .2))
    q = min(int(F * .06), len(s))
    e[-q:] *= np.linspace(1, 0, q)
    return s * e


def victoria():
    """Fanfarria corta: ta-ta-ta-táaa en re mayor, con platillo."""
    o = np.zeros(int(F * 2.1))
    for cuando, notas, d in [(0, [62, 66, 69], .14), (.16, [62, 66, 69], .14), (.32, [62, 66, 69], .14), (.48, [64, 67, 71], .4), (.9, [66, 69, 74], 1.0)]:
        for n in notas:
            pon(o, trompeta(n + 12, d), cuando, .3)
        pon(o, trompeta(notas[0], d), cuando, .2)
    tt = _t(1.2)
    pon(o, ruido(1.2, [(0, 0), (2000, .1), (5000, 1), (12000, .7), (17000, 0)]) * np.exp(-tt * 3), .9, .25)
    fase, tt = barrido(.3, 120, 50, .5)
    pon(o, np.sin(fase) * np.exp(-tt * 10), .9, .6)
    return eco(o, 1.0, .35)[:int(F * 2.1)]


def derrota():
    """Una caída triste: tres notas que bajan, la última apagándose."""
    o = np.zeros(int(F * 1.6))
    for cuando, n, d in [(0, 69, .3), (.3, 68, .3), (.6, 67, .3), (.9, 66, .65)]:
        pon(o, trompeta(n, d, brillo=.6), cuando, .5)
        pon(o, trompeta(n - 12, d, brillo=.5), cuando, .3)
    return eco(o, 1.0, .3)[:int(F * 1.6)]


def toque():
    t = _t(.09)
    return (np.sin(2 * np.pi * 1500 * t) + .3 * np.sin(2 * np.pi * 3000 * t)) * np.exp(-t * 55)


# =============================================================================================
# Música

BPM = 144
NEGRA = 60 / BPM
COMPASES = 40


class Pista:
    def __init__(self):
        self.n = round(COMPASES * 4 * NEGRA * F)
        self.x = np.zeros(self.n)

    def pon(self, tiempo, s, v=1.0):
        """Suma [s] desde [tiempo] (en negras), dando la vuelta al final."""
        i = round(tiempo * NEGRA * F) % self.n
        while len(s):
            q = min(len(s), self.n - i)
            self.x[i:i + q] += s[:q] * v
            s, i = s[q:], 0


@lru_cache(None)
def metal(n, d):
    return trompeta(n, d)


@lru_cache(None)
def bajo(n, d):
    t = _t(d)
    f = hz(n)
    s = sum(np.sin(2 * np.pi * f * k * t) / k * np.exp(-t * (1.5 + 1.2 * k)) for k in range(1, 16))
    e = np.minimum(1, t / .004)
    q = min(600, len(s))
    e[-q:] *= np.linspace(1, 0, q)
    return np.tanh(1.6 * s) * e


@lru_cache(None)
def cuerdas(n, d, toma):
    """Una sección de cuerdas: varias sierras desafinadas apenas, que entran suave."""
    t = _t(d)
    a = np.random.default_rng(n * 31 + toma)
    s = np.zeros(len(t))
    for _ in range(4):
        f = hz(n) * 2 ** (a.normal(0, 7) / 1200)
        fase = 2 * np.pi * f * t + a.uniform(0, 6) + .02 * np.sin(2 * np.pi * a.uniform(4.5, 6) * t) * 2 * np.pi
        s += sum(np.sin(k * fase) / k ** 1.3 for k in range(1, 12) if f * k < 7000)
    e = np.minimum(1, t / .12)
    q = min(int(F * .15), len(s))
    e[-q:] *= np.linspace(1, 0, q)
    return s * e


@lru_cache(None)
def pulso(n, d):
    """El arpegio: un pulso corto y brillante."""
    t = _t(d)
    f = hz(n)
    s = sum(np.sin(2 * np.pi * f * k * t) * (1 if k % 2 else .4) / k for k in range(1, 10) if f * k < 9000)
    return s * np.minimum(1, t / .003) * np.exp(-t * 14)


t = _t(.4)
BOMBO = np.tanh(2.4 * np.sin(2 * np.pi * (50 * t + 5.5 * (1 - np.exp(-t * 30)))) * np.exp(-t * 9)) + .3 * np.exp(-t * 500)
t = _t(.3)
CAJA = np.tanh(1.6 * (ruido(.3, [(0, 0), (150, .3), (1200, 1), (6000, .9), (12000, .2)]) * np.exp(-t * 16) * .8 + np.sin(2 * np.pi * (190 * t + 1.2 * (1 - np.exp(-t * 60)))) * np.exp(-t * 22)))
t = _t(.06)
HAT = ruido(.06, [(0, 0), (6000, 0), (8500, 1), (15000, .6)]) * np.exp(-t * 70)
t = _t(2.4)
CRASH = ruido(2.4, [(0, 0), (1500, .05), (4000, .8), (12000, .8), (17000, .2)]) * np.exp(-t * 2.2)


def tom(f):
    t = _t(.45)
    return np.tanh(1.8 * np.sin(2 * np.pi * (f * t + f * .04 * (1 - np.exp(-t * 25)))) * np.exp(-t * 7.5))


TOMS = [tom(f) for f in (180, 140, 105, 80)]

# Re menor: Dm Bb C A | Dm Bb Gm A. Fundamental en el bajo y el acorde (midi) en las cuerdas.
ACORDES = [(38, [62, 65, 69]), (34, [58, 62, 65]), (36, [60, 64, 67]), (33, [57, 61, 64]),
           (38, [62, 65, 69]), (34, [58, 62, 65]), (31, [55, 58, 62]), (33, [57, 61, 64])]

# La melodía: dos frases de cuatro compases (tiempo en negras desde el inicio de la frase).
TEMA = [(0, 74, 1.5), (1.5, 69, .5), (2, 74, 1), (3, 76, 1),
        (4, 77, 2), (6, 76, 1), (7, 74, 1),
        (8, 76, 1.5), (9.5, 72, .5), (10, 79, 2),
        (12, 73, 3), (15, 76, 1),
        (16, 77, 1.5), (17.5, 76, .5), (18, 74, 1), (19, 81, 1),
        (20, 82, 2), (22, 81, 1), (23, 77, 1),
        (24, 79, 1.5), (25.5, 77, .5), (26, 76, 1), (27, 74, 1),
        (28, 73, 1), (29, 76, 1), (30, 81, 2)]


def musica():
    b, cu, me, ar, ba = (Pista() for _ in range(5))
    # Secciones de 8 compases: 0 entrada, 1 tema, 2 tema arriba, 3 puente (tambores), 4 tema con todo.
    for c in range(COMPASES):
        sec, k = c // 8, c % 8
        raiz, acorde = ACORDES[k]
        inicio = c * 4
        # El bajo galopa en corcheas: raíz, raíz, octava...
        if sec != 3 or k >= 4:
            for i, q in enumerate([0, 0, 12, 0, 0, 12, 0, 10 if k % 2 else 7]):
                ba.pon(inicio + i * .5, bajo(raiz + q, round(NEGRA * .48, 4)), .9 if i % 2 == 0 else .7)
        else:
            ba.pon(inicio, bajo(raiz, round(NEGRA * 3.8, 4)), 1)
        # Las cuerdas: el acorde entero; en el puente, más bajito.
        for n in acorde:
            cu.pon(inicio, cuerdas(n, round(NEGRA * 4, 4), c % 3), .6 if sec == 3 else 1)
            cu.pon(inicio, cuerdas(n - 12, round(NEGRA * 4, 4), c % 3 + 3), .5)
        # El arpegio en semicorcheas, desde la sección 1.
        if sec >= 1:
            notas = [acorde[0] + 12, acorde[1] + 12, acorde[2] + 12, acorde[1] + 12]
            for i in range(16):
                ar.pon(inicio + i * .25, pulso(notas[i % 4] + (12 if sec == 2 and i % 8 == 7 else 0), round(NEGRA * .25, 4)), 1 if i % 4 == 0 else .7)
        # La batería.
        if sec == 3:
            # Puente: toms que redoblan y el bombo en negras.
            for i in range(4):
                b.pon(inicio + i, BOMBO, .9)
            for i, tt in enumerate([2.5, 3, 3.25, 3.5, 3.75] if k % 2 else [3, 3.5]):
                b.pon(inicio + tt, TOMS[i % 4], .8)
            if k >= 6:
                for i in range(8):
                    b.pon(inicio + i * .5, CAJA, .25 + .08 * i)
        else:
            for tt in ([0, 2.5] if sec == 0 and k < 4 else [0, 1.5, 2.5, 3.5] if k % 2 else [0, 1.5, 2, 2.5]):
                b.pon(inicio + tt, BOMBO, 1)
            if sec > 0 or k >= 4:
                b.pon(inicio + 1, CAJA, .9)
                b.pon(inicio + 3, CAJA, .9)
            for i in range(8):
                b.pon(inicio + i * .5, HAT, .55 if i % 2 else .35)
            if k == 7:
                for i, tt in enumerate([3, 3.25, 3.5, 3.75]):
                    b.pon(inicio + tt, TOMS[i], .7)
        if k == 0 and sec != 3:
            b.pon(inicio, CRASH, .6)
    # La melodía: en las secciones 1, 2 (con una voz debajo) y 4 (doblada a la octava).
    for sec, voces in [(1, [0]), (2, [0, -5]), (4, [0, -12])]:
        for cuando, n, d in TEMA:
            for v in voces:
                me.pon(sec * 32 + cuando, metal(n + v, round(d * NEGRA * .95, 4)), 1 if v == 0 else .55)
    mezcla = (nivel(b.x, .2) + nivel(ba.x, .13) + nivel(cu.x, .07) + nivel(me.x, .085) + nivel(ar.x, .035))
    # Una sala en círculo para que todo respire.
    n = len(mezcla)
    tt = np.arange(n) / F
    lados = []
    for lado in range(2):
        e = np.random.default_rng(70 + lado).normal(0, 1, n) * np.exp(-tt * 6.9 / 1.6) * (tt > .02)
        e = filtra(e, [(0, 0), (200, .5), (700, 1), (3000, .7), (7000, .1), (12000, 0)])
        e /= np.sqrt((e ** 2).sum())
        humedo = nivel(cu.x, .07) + nivel(me.x, .085) + nivel(b.x, .2) * .25
        lados.append(np.fft.irfft(np.fft.rfft(humedo) * np.fft.rfft(e), n) * .35)
    abre = np.array([nivel(ar.x, .035) * .3, -nivel(ar.x, .035) * .3])
    t = np.array([mezcla + lados[0], mezcla + lados[1]]) + abre
    t -= t.mean(1, keepdims=True)
    # Para el parlante del teléfono: menos graves hondos, más medios.
    t = filtra(t, [(0, 0), (35, .2), (70, .45), (140, .7), (300, 1), (900, 1.3), (2500, 1.6), (7000, 1.3), (14000, .8), (19000, 0)])
    t = np.tanh(t / np.abs(t).max() * 1.8)
    t *= .50 / np.abs(t).max()
    with sf.SoundFile(DIR / 'musica_mascotas.ogg', 'w', F, 2, format='OGG', subtype='VORBIS', compression_level=.75) as f:
        for i in range(0, t.shape[1], F):
            f.write(t.T[i:i + F])
    return t


def main():
    DIR.mkdir(exist_ok=True)
    efectos = {
        'golpe': (golpe, .89), 'critico': (critico, .89), 'fuego': (fuego, .89), 'tierra': (tierra, .89),
        'aliento': (aliento, .85), 'escudo': (escudo, .8), 'cura': (cura, .8), 'rugido': (rugido, .89),
        'aullido': (aullido, .89), 'estado': (estado, .8), 'falla': (falla, .75), 'cae': (cae, .89),
        'entra': (entra, .8), 'renacer': (renacer, .89), 'victoria': (victoria, .89), 'derrota': (derrota, .85),
        'toque': (toque, .6),
    }
    for n, (f, pico) in efectos.items():
        x = guarda(n, f(), pico)
        print(f'{n:9s} {len(x) / F:5.2f} s  pico {20 * np.log10(np.abs(x).max()):6.1f} dB  rms {20 * np.log10(np.sqrt((x ** 2).mean())):6.1f} dB')
    t = musica()
    print(f'musica    {t.shape[1] / F:5.1f} s  pico {20 * np.log10(np.abs(t).max()):6.1f} dB  rms {20 * np.log10(np.sqrt((t ** 2).mean())):6.1f} dB  vuelta {np.abs(t[:, 0] - t[:, -1]).max():.3f}')


if __name__ == '__main__':
    main()
