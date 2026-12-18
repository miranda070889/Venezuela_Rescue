"""Efectos del basurero (mundo 13): la bolsa de plástico y el camión que compacta.
   python herramientas/sonidos_basurero.py   (sonidos.py también lo corre al final)."""
import wave
from pathlib import Path
import numpy as np

F = 22050
PI2 = 2 * np.pi
R = np.random.default_rng(13)
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'audio'


def t(d): return np.arange(int(F * d)) / F


def guarda(n, x, vol):
    x = x / max(1e-9, np.abs(x).max()) * vol
    m = int(F * .02); x[-m:] *= np.linspace(1, 0, m)
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())


def ruido(x, ancho): return np.convolve(R.standard_normal(len(x)), np.ones(ancho) / ancho, 'same')


# Bolsa: el plástico que cruje (chasquidos sueltos) y el golpe blando.
x = t(.32)
o = np.zeros(len(x))
for _ in range(46):
    a = int(R.uniform(0, .24) * F); k = min(len(x) - a, int(F * .012))
    o[a:a + k] += R.standard_normal(k) * np.exp(-np.arange(k) / F * 420) * R.uniform(.3, 1)
o += 1.4 * np.sin(PI2 * (120 - 140 * x) * x) * np.exp(-x * 22) + ruido(x, 18) * np.exp(-x * 16) * 1.6
guarda('bolsa', o, .8)

# Compactar: cae la bolsa, la placa hidráulica empuja (zumbido que sube), cruje y suena la campanada.
x = t(1.15)
hid = np.sin(PI2 * np.cumsum(95 + 90 * np.minimum(1, x / .55)) / F)
o = .5 * np.tanh(2.4 * hid) * np.minimum(1, x / .06) * np.exp(-np.maximum(0, x - .5) * 12)
o += ruido(x, 14) * np.exp(-x * 14) * 2.2
o += ruido(x, 5) * np.exp(-((x - .46) / .07) ** 2) * 1.5
for k, f in enumerate((1047, 1319, 1568)):
    a = int(F * (.5 + k * .08)); y = x[:len(x) - a]
    o[a:] += .55 * (np.sin(PI2 * f * y) + .3 * np.sin(PI2 * 2.76 * f * y) * np.exp(-y * 8)) * np.exp(-y * 5)
guarda('compacta', o, .9)
