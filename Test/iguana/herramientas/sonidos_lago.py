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


def banda(d, fino, grueso):
    """Ruido entre dos filtros: deja los medios, que sí suenan en el parlante del teléfono."""
    x = R.standard_normal(int(F * d))
    lp = lambda s, n: np.convolve(s, np.ones(n) / n, 'same')
    y = lp(x, fino) - lp(lp(x, grueso), grueso)
    return y / np.abs(y).max()


def fuerte(x, k):
    """Comprime para que suene lleno y alto sin romperse."""
    return np.tanh(x * k) / np.tanh(k)


# El rayo que cae: un chasquido eléctrico que cruje, el estallido seco y el trueno que rueda.
# Casi todo en medios y agudos (los bajos puros no se oyen en un teléfono).
d = 2.0; x = t(d)
cruje = np.zeros(len(x))
for _ in range(90):
    i = int(R.uniform(0, .28) * F); n = int(R.uniform(.002, .009) * F)
    cruje[i:i + n] += R.standard_normal(min(n, len(x) - i)) * R.uniform(.4, 1) * np.exp(-i / F * 9)
chasquido = banda(d, 1, 3) * np.exp(-x * 30) + cruje
estallido = banda(d, 3, 25) * np.exp(-x * 6) * np.minimum(1, x / .01)
rueda = banda(d, 12, 70) * np.minimum(1, x / .08) * np.exp(-x * 1.6) * (1 + .6 * np.sin(2 * np.pi * 4.1 * x) * np.sin(2 * np.pi * 1.3 * x))
guarda('trueno', fuerte(.9 * chasquido + 1.2 * estallido + 1.3 * rueda, 2.2), .97)

# Retumbo lejano: rumor en medios-bajos, suave, que rueda.
d = 1.5; x = t(d)
r = banda(d, 18, 80) * np.minimum(1, x / .2) * np.exp(-x * 2.2) * (1 + .5 * np.sin(2 * np.pi * 2.6 * x))
guarda('retumbo', fuerte(r, 1.8), .85)
