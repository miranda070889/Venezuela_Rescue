"""Efectos de la persecución (mundo 14): la sirena de la patrulla, la moto que arranca y el frenazo.
   python herramientas/sonidos_persecucion.py   (sonidos.py también lo corre al final)."""
import wave
from pathlib import Path
import numpy as np

F = 22050
PI2 = 2 * np.pi
R = np.random.default_rng(14)
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'audio'


def t(d): return np.arange(int(F * d)) / F


def guarda(n, x, vol):
    x = x / max(1e-9, np.abs(x).max()) * vol
    m = int(F * .02); x[-m:] *= np.linspace(1, 0, m)
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())


def ruido(x, ancho): return np.convolve(R.standard_normal(len(x)), np.ones(ancho) / ancho, 'same')


# Sirena: el tono sube y baja dos veces; entra y sale suave para poder repetirla sin que canse.
x = t(4.1)
f = 620 + 330 * (1 - np.cos(PI2 * x / 2.05)) / 2
o = np.zeros(len(x))
fase = PI2 * np.cumsum(f) / F
for k, v in ((1, 1), (2, .35), (3, .22), (5, .08)):
    o += v * np.sin(k * fase)
eco = np.zeros(len(x)); d = int(F * .11); eco[d:] = o[:-d] * .35
guarda('sirena', np.tanh(.9 * (o + eco)) * np.minimum(1, x / .25) * np.minimum(1, (4.1 - x) / .6), .3)

# Moto de dos tiempos: arranca y sube las revoluciones cambiando de velocidad.
x = t(1.5)
rev = 58 + 120 * np.minimum(1, x / .5) - 55 * (x > .55) + 95 * np.clip((x - .55) / .5, 0, 1) - 50 * (x > 1.08) + 70 * np.clip((x - 1.08) / .4, 0, 1)
fase = np.cumsum(rev) / F
o = np.tanh(3 * (np.sin(PI2 * fase) + .6 * np.sin(PI2 * 2 * fase + 1) + .4 * np.sin(PI2 * 3 * fase)))
o = np.convolve(o * (1 + .35 * ruido(x, 4)), np.hanning(9) / 4, 'same')
guarda('moto', o * np.minimum(1, x / .05) * np.exp(-np.maximum(0, x - .7) * 2.2), .55)

# Frenazo: los cauchos chillan (dos tonos que tiemblan) sobre el roce.
x = t(.55)
f = 1150 - 260 * x + 40 * np.sin(PI2 * 31 * x)
o = np.sin(PI2 * np.cumsum(f) / F) + .7 * np.sin(PI2 * np.cumsum(f * 1.34) / F) + 1.2 * ruido(x, 5)
guarda('frenazo', o * np.minimum(1, x / .04) * np.exp(-x * 4.5), .32)
