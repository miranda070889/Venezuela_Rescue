"""Los sonidos de las cajas y las armas de la calle: madera.wav, metal.wav y rompe.wav (assets/boxeo/).

python herramientas/sonidos_objetos.py

Son inventados con números, sin grabaciones de nadie: choques cortos con las resonancias de una tabla
o de una barra de acero.
"""
import wave
from pathlib import Path

import numpy as np

F = 44100
R = np.random.default_rng(11)
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'boxeo'


def banda(x, bajo, alto):
    f = np.fft.rfftfreq(len(x), 1 / F)
    h = 1 / np.sqrt(1 + (f / alto) ** 8) * (1 - 1 / np.sqrt(1 + (f / bajo) ** 6))
    return np.fft.irfft(np.fft.rfft(x) * h, len(x))


def ruido(d, cae, bajo, alto):
    t = np.arange(int(F * d)) / F
    x = banda(R.standard_normal(len(t)), bajo, alto) * np.exp(-t * cae)
    return x / np.abs(x).max()


def modos(d, lista):
    """Suma de resonancias: (Hz, cuánto suena, qué tan rápido se apaga)."""
    t = np.arange(int(F * d)) / F
    return sum(a * np.sin(2 * np.pi * f * t + R.uniform(0, 6)) * np.exp(-t * c) for f, a, c in lista)


def pon(o, x, desde, k):
    i = int(desde * F)
    n = min(len(x), len(o) - i)
    o[i:i + n] += x[:n] * k


def tabla(tono, d=.22):
    """Una tabla golpeada: seca, con el cuerpo entre 250 y 1500 Hz."""
    x = modos(d, [(f * tono, a, c) for f, a, c in [(270, .9, 34), (590, .8, 42), (930, .6, 55), (1480, .4, 75), (2300, .2, 95)]])
    pon(x, ruido(.05, 90, 500, 6000), 0, .9)
    return x


def guarda(n, x, pico):
    x = np.tanh(x / np.abs(x).max() * 1.5)
    x[:int(F * .001)] *= np.linspace(0, 1, int(F * .001))
    m = int(F * .04)
    x[-m:] *= np.linspace(1, 0, m) ** 2
    x = x / np.abs(x).max() * pico
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    print(n, f'{len(x) / F:.2f} s', f'rms {np.sqrt((x ** 2).mean()):.3f}')


o = np.zeros(int(F * .30))
pon(o, tabla(1.15), 0, 1)
guarda('madera', o, .85)

# El acero: parciales que no son múltiplos entre sí, y se apagan más despacio.
o = np.zeros(int(F * .55))
pon(o, modos(.5, [(1180, .5, 11), (2090, .8, 13), (3260, .7, 17), (4710, .45, 24), (6350, .25, 34)]), 0, 1)
pon(o, ruido(.03, 130, 900, 9000), 0, 1.6)
pon(o, tabla(.6, .12), 0, .7)
guarda('metal', o, .75)

# La caja que revienta: un golpe grueso, varias tablas que se parten casi juntas y las astillas al caer.
o = np.zeros(int(F * .95))
pon(o, tabla(.55, .3), 0, 1.3)
pon(o, ruido(.12, 32, 180, 3500), 0, 1.2)
for k in range(7):
    pon(o, tabla(R.uniform(.8, 1.7), .16), .012 + .024 * k + R.uniform(0, .015), R.uniform(.45, .8))
for k in range(11):
    pon(o, tabla(R.uniform(1.6, 2.9), .08), .26 + R.uniform(0, .52), R.uniform(.06, .20))
guarda('rompe', o, .95)
