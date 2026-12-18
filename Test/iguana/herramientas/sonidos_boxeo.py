"""Efectos del boxeo (assets/boxeo/), hechos con grabaciones reales de uso libre.

python -I herramientas/sonidos_boxeo.py CARPETA_GRABACIONES [CARPETA_DE_SOUNDFILE]
Las grabaciones y sus licencias están en assets/boxeo/CREDITOS.md.
"""
import sys
import wave
from pathlib import Path

ORIGEN = Path(sys.argv[1])
if len(sys.argv) > 2: sys.path.insert(0, sys.argv[2])
import numpy as np
import soundfile as sf

F = 44100
R = np.random.default_rng(4)
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'boxeo'


def lee(n, desde=0.0, hasta=None):
    x, f = sf.read(str(ORIGEN / n), always_2d=True)
    assert f == F
    return x.mean(1)[int(desde * F):None if hasta is None else int(hasta * F)]


def filtra(x, bajo=0, alto=20000):
    """Deja pasar de [bajo] a [alto] Hz, con bordes suaves."""
    n = len(x) + F // 4
    f = np.fft.rfftfreq(n, 1 / F)
    h = 1 / np.sqrt(1 + (f / alto) ** 8)
    if bajo: h = h * (1 - 1 / np.sqrt(1 + (f / bajo) ** 6))
    return np.fft.irfft(np.fft.rfft(x, n) * h, n)[:len(x)]


def tono(x, k):
    """Más grave (k < 1) o más agudo, cambiando la duración."""
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)


def sala(x, seg=1.1, mezcla=.35, cola=True):
    """El eco de un coliseo lleno: oscuro y sin brillo."""
    n = int(F * seg)
    ir = filtra(R.standard_normal(n) * np.exp(-np.arange(n) / F * 5.5 / seg), 120, 2400)
    ir[:int(F * .012)] = 0
    ir /= np.sqrt((ir ** 2).sum())
    m = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    o = y * mezcla
    o[:len(x)] += x
    return o if cola else o[:len(x)]


def ataque(x, antes=.002):
    """Empieza justo donde suena el golpe."""
    i = np.argmax(np.abs(x) > .12 * np.abs(x).max())
    return x[max(0, i - int(antes * F)):]


def junta(*partes):
    o = np.zeros(max(int(d * F) + len(x) for x, d, _ in partes))
    for x, d, v in partes: o[int(d * F):int(d * F) + len(x)] += x / np.abs(x).max() * v
    return o


def grave(f0, f1, d, cae):
    t = np.arange(int(F * d)) / F
    f = f1 + (f0 - f1) * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / F) * np.exp(-t * cae)


def presencia(x, k=1.0):
    """El teléfono no suena por debajo de unos 200 Hz: se refuerza lo que sí se oye del golpe."""
    m = filtra(x, 220, 5000); m = np.tanh(m / np.abs(m).max() * 2.2)
    return x / np.abs(x).max() + k * m


def guarda(n, x, dura, pico, sale=.08):
    x = x[:int(F * dura)].copy()
    m = min(len(x), int(F * sale)); x[-m:] *= np.linspace(1, 0, m) ** 2
    e = int(F * .001); x[:e] *= np.linspace(0, 1, e)
    x = np.tanh(x / np.abs(x).max() * 1.15) / np.tanh(1.15) * pico
    escribe(n, x)


def escribe(n, x):
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())


carne = ataque(lee('Punch_Flesh_Gravity_Sound_.mp3'))
barriga = ataque(lee('Punch_Gut_Gravity_Sound_.mp3'))
duro = ataque(lee('Punch_Damage_Gravity_Sound_.mp3'))
seco = ataque(lee('Punch.wav'))

guarda('jab', sala(junta((filtra(tono(carne, 1.12), 70, 7500), 0, 1)), .5, .10), .32, .80)
guarda('fuerte', sala(presencia(junta((filtra(duro, 45, 8000), 0, 1), (grave(150, 70, .22, 16), 0, .40))), .7, .14), .50, .92)
guarda('cuerpo', sala(presencia(junta((filtra(tono(barriga, .84), 40, 3800), 0, 1), (grave(140, 65, .25, 14), 0, .45))), .6, .12), .48, .92)
guarda('potente', sala(presencia(junta((filtra(tono(duro, .90), 35, 8500), 0, 1), (filtra(tono(barriga, .78), 35, 3000), .004, .7), (filtra(tono(seco, .95), 40, 5000), .002, .5), (grave(150, 55, .40, 9), 0, .60))), 1.0, .22), .85, .99)
guarda('bloqueo', sala(junta((filtra(tono(carne, .82), 80, 2600), 0, 1)), .4, .08), .26, .62)
guarda('caida', sala(presencia(junta((filtra(tono(barriga, .65), 40, 2600), 0, 1), (grave(120, 50, .4, 9), 0, .6), (filtra(tono(carne, .6), 50, 1800), .14, .45))), .9, .22), .95, .95)

# El aire que corta el puño: un soplo grave y corto que sube y baja, sin siseo.
n = int(F * .20); t = np.arange(n) / n
s = R.standard_normal(n)
guarda('aire', filtra(s, 180, 620) * np.sin(np.pi * t) ** 2 + .35 * filtra(s, 500, 1300) * np.sin(np.pi * t ** 1.6) ** 4, .20, .42)

# La campana de verdad, con el eco del coliseo.
guarda('campana', sala(filtra(ataque(lee('Dingdingding.wav')), 250, 9000), 1.2, .18), 2.3, .72, .8)
t = np.arange(int(F * .14)) / F
guarda('conteo', sala(np.sin(2 * np.pi * 620 * t) * np.exp(-t * 34) * np.minimum(1, t / .004), .5, .15), .30, .40)

# --- El público. El murmullo son las mismas voces de verdad en muchos momentos a la vez: así no se
# entiende a nadie y suena a multitud. Se corta lo agudo, que es lo que parecía radio mal sintonizada.
D = 12
n = int(F * D); cruza = int(F * 2.0)


def lazo(x):
    """Se repite sin costura: el final se funde con el principio."""
    o = x[:n].copy(); u = np.linspace(0, 1, cruza)
    o[:cruza] = o[:cruza] * np.sqrt(u) + x[n:n + cruza] * np.sqrt(1 - u)
    return o


def parejo(x):
    """Baja lo que sobresale (platos, risas sueltas) para que nada llame la atención."""
    w = int(F * .08); e = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, 'same')) + 1e-5
    return x * np.minimum(1, np.median(e) * 1.25 / e)


largo = n + cruza
sitio = parejo(filtra(lee('Restaurant_ambience.ogg'), 130, 1900))
voces = sum(tono(sitio[int(F * i):], k)[:largo] for i, k in ((1, 1.0), (9, .94), (17, 1.05), (25, .90), (33, 1.0), (41, .97), (49, 1.08)))
calle = parejo(filtra(lee('1_minute_silvester_at_2_30_am_in_berlin.ogg', 18, 36), 200, 2100))[:largo]
palmas = parejo(filtra(lee('Slow_starting_applause.ogg', 18, 36), 300, 3000))[:largo]
rms = lambda x: x / np.sqrt((x ** 2).mean())
o = lazo(sala(rms(voces) + .22 * rms(calle) + .16 * rms(palmas), 1.4, .55, cola=False))
escribe('ambiente', np.tanh(o / np.abs(o).max() * 1.3) / np.tanh(1.3) * .62)

# La ovación: un "¡oooh!" de gente de verdad, multiplicado, y los aplausos detrás.
oh = filtra(lee('Ohhh_ahhh.ogg', .45, 3.0), 120, 5200)
gente = sum(np.pad(tono(oh, k), (int(F * d), F * 3))[:int(F * 3.4)] * v for k, d, v in ((1, 0, 1), (.89, .05, .8), (1.10, .03, .7), (.80, .09, .6), (1.22, .12, .4), (.95, .16, .7)))
pal = filtra(lee('Slow_starting_applause.ogg', 8.5, 12.5), 250, 5000)[:int(F * 3.4)]
t = np.arange(len(gente)) / F
guarda('ovacion', sala(junta((gente * np.minimum(1, t / .10), 0, 1), (pal * np.minimum(1, t / .7), 0, .45)), 1.3, .40), 3.2, .80, 1.5)
