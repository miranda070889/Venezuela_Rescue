"""Efectos del zoológico (mundo 8): el animal que se duerme y la jaula que se cierra.
   python herramientas/sonidos_zoo.py   (sonidos.py también lo corre al final)."""
import wave
from pathlib import Path
import numpy as np

F = 22050
PI2 = 2 * np.pi
R = np.random.default_rng(88)
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'audio'


def t(d): return np.arange(int(F * d)) / F
def hz(m): return 440 * 2 ** ((m - 69) / 12)


def guarda(n, x, vol):
    x = x / max(1e-9, np.abs(x).max()) * vol
    m = int(F * .02); x[-m:] *= np.linspace(1, 0, m)
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())


def campanita(m, d=.9):
    x = t(d); f = hz(m)
    return (np.sin(PI2 * f * x) * np.exp(-x * 4) + .35 * np.sin(PI2 * 2.76 * f * x) * np.exp(-x * 8)) * np.minimum(1, x / .002)


def pon(o, seg, x, v=1.0):
    a = int(F * seg); k = min(len(x), len(o) - a)
    o[a:a + k] += x[:k] * v


# Dormir: un soplo mágico que baja y una canción de cuna de tres notas que se apaga.
d = 1.2; x = t(d)
o = np.zeros(len(x))
soplo = np.convolve(R.standard_normal(len(x)), np.ones(9) / 9, 'same') * np.sin(np.pi * np.minimum(1, x / .5)) * .5
o += soplo * (x < .5)
for k, m in enumerate((88, 84, 79, 76)):
    pon(o, .05 + k * .16, campanita(m, .9), .8 - k * .1)
guarda('dormir', o, .85)

# Jaula: el portón de metal que se cierra (clanc) y una campanada alegre.
d = 1.0; x = t(d)
o = np.zeros(len(x))
clanc = sum(np.sin(PI2 * f * x) * np.exp(-x * a) for f, a in ((410, 18), (1130, 26), (2270, 34), (3020, 40)))
clanc += np.convolve(R.standard_normal(len(x)), [1, -1], 'same') * np.exp(-x * 80) * .6
o += clanc * .9
for k, m in enumerate((79, 83, 86, 91)):
    pon(o, .18 + k * .07, campanita(m, .7), .55)
guarda('jaula', o, .9)
