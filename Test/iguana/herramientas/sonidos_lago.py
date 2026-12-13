"""Truenos del Catatumbo (mundo 7): el rayo que cae cerca y el retumbo lejano.
   python herramientas/sonidos_lago.py   (sonidos.py también lo corre al final)."""
import wave
from pathlib import Path
import numpy as np

F = 22050
R = np.random.default_rng(77)
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'audio'


def t(d): return np.arange(int(F * d)) / F


def grave(d, ancho):
    """Ruido muy filtrado: el rumor del trueno."""
    x = R.standard_normal(int(F * d))
    for _ in range(3): x = np.convolve(x, np.ones(ancho) / ancho, 'same')
    return x / np.abs(x).max()


def guarda(n, x, vol):
    x = x / max(1e-9, np.abs(x).max()) * vol
    m = int(F * .02); x[-m:] *= np.linspace(1, 0, m)
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())


# El rayo que cae cerca: chasquido seco, estallido y un retumbo que rueda.
d = 1.8; x = t(d)
chasquido = R.standard_normal(len(x)) * np.exp(-x * 45)
estallido = grave(d, 6) * np.exp(-x * 7)
rumor = grave(d, 40) * np.minimum(1, x / .15) * np.exp(-x * 1.9) * (1 + .5 * np.sin(2 * np.pi * 3.3 * x))
guarda('trueno', .6 * chasquido + 1.0 * estallido + 1.4 * rumor, .9)

# Retumbo lejano: solo el rumor grave, suave.
d = 1.3; x = t(d)
guarda('retumbo', grave(d, 60) * np.minimum(1, x / .25) * np.exp(-x * 2.4) * (1 + .4 * np.sin(2 * np.pi * 2.6 * x)), .8)
