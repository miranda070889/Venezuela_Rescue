"""Los sonidos de las cajas y las armas de la calle: madera.wav, metal.wav, rompe.wav y
explosion.wav (assets/boxeo/).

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

# La granada: el estallido seco, el golpe grave que baja, el retumbo largo que rebota en las casas y los
# pedazos de piso al caer. Con bastante de 200 a 2000 Hz: el parlante de un teléfono no suena más abajo.
o = np.zeros(int(F * 2.1))
t = np.arange(int(F * 1.2)) / F
pon(o, ruido(.10, 45, 300, 12000), 0, 1.5)
pon(o, np.sin(2 * np.pi * np.cumsum(38 + 120 * np.exp(-t * 9)) / F) * np.exp(-t * 4.2), 0, 1.3)
pon(o, ruido(.70, 7, 120, 1900), .004, 1.5)
pon(o, ruido(1.9, 2.6, 60, 650), .03, .9)
for desde, k in [(.17, .42), (.31, .26), (.52, .16)]:
    pon(o, ruido(.6, 8, 150, 1300), desde, k)
for k in range(16):
    pon(o, ruido(.03, 110, 900, 6000), .45 + R.uniform(0, 1.1), R.uniform(.04, .13))
guarda('explosion', o, .98)

# La malla de la jaula cuando alguien se le cuelga: un sacudón de alambre flojo, muchos tintineos desiguales
# que se van apagando, y el tubo que retumba debajo.
o = np.zeros(int(F * .95))
pon(o, modos(.6, [(210, .8, 9), (437, .6, 11), (905, .3, 16)]), 0, .8)
pon(o, ruido(.25, 14, 1800, 7000), 0, .5)
for k in range(46):
    d = R.uniform(0, 1) ** 1.6 * .62
    f = R.uniform(1700, 5200)
    pon(o, modos(.09, [(f, .6, 60), (f * 1.52, .4, 75)]), d, R.uniform(.12, .45) * (1 - d))
guarda('malla', o, .8)

# Alguien se va al vacío: el aire que silba y se aleja, cada vez más grave y más bajito, y al final, muy lejos,
# un golpe sordo.
o = np.zeros(int(F * 2.9))
t = np.arange(int(F * 2.5)) / F
soplo = R.standard_normal(len(t))
for bajo, alto, desde, cae in [(900, 3200, .10, 2.6), (450, 1500, .55, 1.5), (220, 800, 1.2, 1.1)]:
    x = banda(soplo, bajo, alto)
    pon(o, x / np.abs(x).max() * np.clip(t / desde, 0, 1) * np.exp(-np.maximum(0, t - desde) * cae), 0, .8)
silbo = 880 * np.exp(-t * .62) + 14 * np.sin(2 * np.pi * 6 * t)
pon(o, np.sin(2 * np.pi * np.cumsum(silbo) / F) * np.clip(t / .15, 0, 1) * np.exp(-t * 1.25), 0, .34)
pon(o, ruido(.35, 14, 60, 420), 2.42, .22)
guarda('vacio', o, .85)

# Alguien cae al agua: el golpe contra la superficie, la columna que sube y las gotas que vuelven a caer.
o = np.zeros(int(F * 1.5))
pon(o, ruido(.12, 30, 200, 2600), 0, 1.3)
pon(o, ruido(.9, 5.5, 500, 5200), .03, .9)
t = np.arange(int(F * .30)) / F
pon(o, np.sin(2 * np.pi * np.cumsum(150 + 260 * t / .3) / F) * np.exp(-t * 11), .05, .7)
for k in range(38):
    d, f = R.uniform(.22, 1.25), R.uniform(500, 1900)
    t = np.arange(int(F * .05)) / F
    pon(o, np.sin(2 * np.pi * (f * t + f * 6 * t * t)) * np.exp(-t * 85), d, R.uniform(.05, .22) * (1.4 - d))
guarda('agua', o, .9)

# La alarma de la fábrica: dos bocinazos roncos.
o = np.zeros(int(F * 1.5))
t = np.arange(int(F * .52)) / F
bocina = sum(np.sin(2 * np.pi * 392 * n * t) / n for n in range(1, 9)) + sum(np.sin(2 * np.pi * 466 * n * t) / n for n in range(1, 8))
bocina = bocina * np.clip(t / .03, 0, 1) * np.clip((.52 - t) / .06, 0, 1)
for d in (0, .72):
    pon(o, bocina, d, .4)
guarda('alarma', o, .7)
