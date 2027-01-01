"""El caucho que revienta (assets/rally/reventon.wav): el estallido del aire y la goma que se suelta dando contra el guardabarros.

python herramientas/sonido_reventon.py
"""
import wave
from pathlib import Path

import numpy as np

F = 44100
R = np.random.default_rng(5)


def ruido(d, cae, bajo, alto):
    n = int(F * d)
    f = np.fft.rfftfreq(n, 1 / F)
    x = np.fft.irfft(np.fft.rfft(R.standard_normal(n)) / np.sqrt(1 + (f / alto) ** 8) * (1 - 1 / np.sqrt(1 + (f / bajo) ** 6)), n)
    x *= np.exp(-np.arange(n) / F * cae)
    return x / np.abs(x).max()


o = np.zeros(int(F * 1.5))


def pon(x, desde, k):
    i = int(desde * F)
    n = min(len(x), len(o) - i)
    o[i:i + n] += x[:n] * k


t = np.arange(int(F * .3)) / F
pon(ruido(.25, 24, 300, 9000), 0, 1)
pon(np.sin(2 * np.pi * (48 * t + 9 * (1 - np.exp(-t * 18)))) * np.exp(-t * 13), 0, 1)
pon(ruido(.7, 6, 1800, 7000), .03, .28)  # El aire que se va.
en = .16
for k in range(11):  # La goma suelta.
    pon(ruido(.07, 60, 120, 1600), en, .55 * .9 ** k)
    en += .085 + .006 * k
x = np.tanh(o / np.abs(o).max() * 2)
m = int(F * .1)
x[-m:] *= np.linspace(1, 0, m) ** 2
x *= .92 / np.abs(x).max()
with wave.open(str(Path(__file__).resolve().parent.parent / 'assets' / 'rally' / 'reventon.wav'), 'wb') as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(F)
    w.writeframes((x * 32767).astype('<i2').tobytes())
