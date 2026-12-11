"""Crea todos los sonidos y la música del juego desde cero (originales, sin derechos de terceros).
   python herramientas/sonidos.py"""
import wave
from pathlib import Path
import numpy as np

F = 22050
R = np.random.default_rng(7)
DIR = Path(__file__).resolve().parent.parent / 'assets' / 'audio'
DIR.mkdir(parents=True, exist_ok=True)


def t(d): return np.arange(int(F * d)) / F
def env(n, a=.005, k=6.0):
    x = np.arange(n) / F
    return np.minimum(1, x / a) * np.exp(-k * x)
def seno(f0, f1, d, k=6.0):
    f = np.geomspace(f0, f1, int(F * d))
    return np.sin(2 * np.pi * np.cumsum(f) / F) * env(len(f), k=k)
def ruido(d, k=8.0, suave=1):
    x = R.standard_normal(int(F * d))
    if suave > 1: x = np.convolve(x, np.ones(suave) / suave, 'same') * suave ** .5
    return x * env(len(x), k=k)
def junta(*partes):
    n = max(int(F * i) + len(p) for i, p in partes)
    o = np.zeros(n)
    for i, p in partes:
        a = int(F * i); o[a:a + len(p)] += p
    return o
def guarda(n, x, vol=.8, cola=True):
    x = x / max(1e-9, np.abs(x).max()) * vol
    if cola:
        m = min(len(x), int(F * .01)); x[-m:] *= np.linspace(1, 0, m)
    with wave.open(str(DIR / f'{n}.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())

# ---------------- Efectos
guarda('salto', seno(260, 620, .20, 9), .5)
guarda('luz', seno(1500, 420, .13, 18) + .25 * ruido(.13, 30), .4)
guarda('golpe', seno(320, 110, .14, 16) + .5 * ruido(.14, 30, 3), .6)
guarda('iguana', seno(700, 140, .35, 7) * (1 + .5 * np.sin(2 * np.pi * 28 * t(.35))), .6)
guarda('mango', junta((0, seno(880, 890, .12, 14)), (.07, seno(1318, 1320, .22, 12))), .5)
guarda('vida', junta(*[(i * .09, seno(f, f, .35, 7)) for i, f in enumerate((523, 659, 784, 1047))]), .6)
guarda('poste', junta((0, .5 * ruido(.25, 10) * np.sign(np.sin(2 * np.pi * 60 * t(.25)))), (.18, seno(220, 880, .5, 4)), *[(.45 + i * .08, .6 * seno(f, f, .6, 5)) for i, f in enumerate((659, 831, 988, 1319))]), .7)
guarda('dano', seno(420, 130, .28, 8) + .4 * ruido(.28, 14, 2), .7)
guarda('muerte', junta(*[(i * .16, seno(f, f * .92, .34, 6)) for i, f in enumerate((440, 370, 311, 220))]), .7)
guarda('chispa', ruido(.22, 14) * (np.sin(2 * np.pi * 90 * t(.22)) > 0), .35)
guarda('lanza', np.convolve(ruido(.3, 7), np.hanning(24), 'same'), .5)
guarda('piedra', seno(120, 38, .5, 7) + .6 * ruido(.5, 10, 8), .9)
guarda('escudo', seno(300, 760, .18, 9) + .4 * seno(600, 1520, .18, 9), .4)
guarda('bloqueo', junta((0, seno(1250, 1240, .3, 12) + .7 * seno(1870, 1860, .3, 14)), (0, .5 * ruido(.05, 60))), .6)
guarda('roto', junta((0, ruido(.4, 9)), (.02, seno(2400, 900, .2, 16)), (.1, seno(1900, 700, .25, 14))), .6)
x = t(1.0)
g = np.tanh(3 * (np.sin(2 * np.pi * np.cumsum(95 - 40 * x + 9 * np.sin(2 * np.pi * 23 * x)) / F) + .5 * ruido(1.0, 1, 10)))
guarda('ruge', g * np.minimum(1, x / .08) * np.exp(-2.2 * x), .85)
guarda('victoria', junta(*[(i, sum(seno(f * m, f * m, d, 2.5) / m for m in (1, 2, 3))) for i, f, d in
       ((0, 523, .4), (.15, 659, .4), (.3, 784, .4), (.45, 1047, .7), (.75, 880, .4), (.9, 1047, 1.4), (.9, 659, 1.4), (.9, 784, 1.4))]), .7)

# ---------------- Música: ritmo de 6/8 con arpa, bajo y maracas
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def arpa(m, d=1.1, br=.996):
    n = int(F / hz(m)); buf = R.uniform(-1, 1, n); buf = (buf + np.roll(buf, 1)) / 2
    o = np.empty(int(F * d))
    for i in range(0, len(o), n):
        k = min(n, len(o) - i); o[i:i + k] = buf[:k]
        buf = br * .5 * (buf + np.roll(buf, 1))
    return o * np.minimum(1, np.arange(len(o))[::-1] / (F * .1))
def bajo(m, d=.45): return (np.sin(2 * np.pi * hz(m) * t(d)) + .35 * np.sin(4 * np.pi * hz(m) * t(d))) * env(int(F * d), k=5)
def maraca(v): return np.diff(R.standard_normal(int(F * .05) + 1)) * env(int(F * .05), k=70) * v

def pieza(nombre, corchea, acordes, melodia, fuerza, lluvia=0):
    n = int(F * corchea * 6 * len(acordes)); o = np.zeros(n)
    def pon(i, x, v):
        a = int(F * corchea * i); idx = (a + np.arange(len(x))) % n   # la cola entra al principio: bucle sin corte
        np.add.at(o, idx, x * v)
    for c, (raiz, notas) in enumerate(acordes):
        b = c * 6
        for i, k in enumerate((0, 1, 2, 1, 2, 3)):
            pon(b + i, arpa(notas[k % len(notas)] + (12 if k == 3 else 0)), .26)
        for i, m in ((0, raiz), (2, raiz + 7), (4, raiz + 7)): pon(b + i, bajo(m), .34 * fuerza)
        for i in range(6): pon(b + i, maraca(1 if i % 2 == 0 else .55), .05 * fuerza)
        if fuerza > 1:
            for i in (0, 3): pon(b + i, seno(110, 45, .25, 14), .5)
    for i, m, d in melodia: pon(i, arpa(m, max(.9, d * corchea + .7), .997), .5)
    if lluvia:  # aguacero de fondo
        o = o / np.abs(o).max() + lluvia * np.convolve(R.standard_normal(n), np.ones(3) / 3, 'same')
    guarda(nombre, o, .6, cola=False)

Am, Dm, E7, G, C, Fa = (45, (57, 60, 64)), (38, (57, 62, 65)), (40, (56, 59, 62)), (43, (55, 59, 62)), (36, (55, 60, 64)), (41, (57, 60, 65))
mel_a = [(0, 76, 2), (2, 76, 1), (3, 74, 1), (4, 72, 2), (6, 74, 2), (8, 77, 4), (12, 76, 2), (14, 74, 1), (15, 71, 1), (16, 68, 2), (18, 69, 5),
         (24, 72, 2), (26, 76, 1), (27, 79, 3), (30, 77, 2), (32, 74, 4), (36, 76, 2), (38, 80, 1), (39, 83, 3), (42, 81, 6)]
mel_b = [(0, 81, 2), (2, 79, 1), (3, 77, 1), (4, 76, 2), (6, 74, 6), (12, 79, 2), (14, 77, 1), (15, 76, 1), (16, 74, 2), (18, 72, 6),
         (24, 77, 2), (26, 76, 1), (27, 74, 1), (28, 72, 2), (30, 71, 3), (33, 74, 3), (36, 72, 2), (38, 71, 1), (39, 68, 3), (42, 69, 6)]
A = [Am, Dm, E7, Am, C, Dm, E7, Am]; B = [Fa, Dm, G, C, Dm, G, E7, Am]
def mover(m, k, tono=0): return [(i + k * 48, n + tono, d) for i, n, d in m]
pieza('musica', .185, A + B + A + B, mover(mel_a, 0) + mover(mel_b, 1) + mover(mel_a, 2, -12) + mover(mel_b, 3), 1)
E, Gd = (40, (56, 59, 64)), (44, (56, 59, 65))
pieza('jefe', .140, [Am, Am, Dm, E, Am, Fa, Gd, E] * 2, [(i, m, 1) for c in range(16) for i, m in
      ((c * 6, (69, 72, 74, 71, 76, 77, 74, 68)[c % 8]), (c * 6 + 3, (72, 69, 77, 68, 72, 81, 71, 71)[c % 8]), (c * 6 + 4, (71, 71, 74, 71, 74, 77, 68, 76)[c % 8]))], 1.4)

# ---------------- Mundo 2: chapoteo, desagüe y la música con aguacero
guarda('agua', junta((0, np.convolve(ruido(.35, 9), np.hanning(40), 'same')), (0, .5 * seno(500, 160, .25, 10))), .5)
guarda('desague', seno(140, 60, 1.1, 2.2) * (1 + .6 * np.sin(2 * np.pi * 9 * t(1.1))) + .5 * np.convolve(ruido(1.1, 2.5), np.hanning(60), 'same'), .7)
def sube(ac, k): return [(raiz + k, tuple(m + k for m in notas)) for raiz, notas in ac]
pieza('musica2', .172, sube(B + A + B + A, 2), mover(mel_b, 0, 2) + mover(mel_a, 1, 2) + mover(mel_b, 2, -10) + mover(mel_a, 3, 2), 1.15, lluvia=.05)
pieza('jefe2', .132, sube([Am, Am, Dm, E, Am, Fa, Gd, E] * 2, -2), [(i, m - 2, 1) for c in range(16) for i, m in
      ((c * 6, (69, 72, 74, 71, 76, 77, 74, 68)[c % 8]), (c * 6 + 2, (76, 74, 77, 74, 81, 76, 72, 71)[c % 8]), (c * 6 + 4, (72, 69, 77, 68, 72, 81, 71, 76)[c % 8]))], 1.5, lluvia=.05)

# ---------------- Poderes de la tienda
guarda('fuego', np.convolve(ruido(.3, 9), np.hanning(16), 'same') + .5 * seno(220, 90, .3, 10), .5)
guarda('chorro', seno(700, 1500, .16, 14) * (1 + .5 * np.sin(2 * np.pi * 40 * t(.16))) + .4 * np.convolve(ruido(.16, 16), np.hanning(10), 'same'), .4)
guarda('tierra', seno(180, 60, .22, 12) + .5 * ruido(.22, 18, 6), .6)
guarda('compra', junta(*[(i * .07, seno(f, f, .3, 8)) for i, f in enumerate((784, 988, 1175, 1568))]), .5)
