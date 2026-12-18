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

# ---------------- La cueva: animales, cornetas y su música
x = t(.34)
guarda('chillido', np.sin(2 * np.pi * np.cumsum(2600 - 2200 * x + 420 * np.sin(2 * np.pi * 34 * x)) / F) * np.minimum(1, x / .01) * np.exp(-8 * x), .35)
guarda('siseo', np.diff(R.standard_normal(int(F * .45) + 1)) * env(int(F * .45), .05, 6), .35)
guarda('corneta', junta((0, seno(420, 45, .9, 3.2) + .4 * seno(840, 90, .9, 4)), (0, .4 * ruido(.06, 40)), (.75, seno(523, 525, .5, 6)), (.87, seno(784, 786, .7, 5))), .7)
pieza('bosque', .190, A + B, [(i, n + 3, d) for i, n, d in mover(mel_b, 0) + mover(mel_a, 1)], 1)

# La bulla: puro bombo, bajo y sirena, a todo volumen.
paso = .115; n = int(F * paso * 64); o = np.zeros(n)
def pon(i, s, v):
    a = int(F * paso * i); np.add.at(o, (a + np.arange(len(s))) % n, s * v)
def cuad(m, d): return np.sign(np.sin(2 * np.pi * hz(m) * t(d))) * env(int(F * d), k=9)
for c in range(4):
    for i in (0, 4, 8, 12): pon(c * 16 + i, seno(150, 42, .28, 11), 1)
    for i in (3, 6, 11, 14): pon(c * 16 + i, ruido(.12, 26, 2) + seno(330, 180, .12, 22), .5)
    for i in range(0, 16, 2): pon(c * 16 + i + 1, np.diff(R.standard_normal(int(F * .05) + 1)) * env(int(F * .05), k=60), .12)
    for i, m in ((0, 33), (3, 33), (6, 36), (8, 33), (11, 40), (14, 36)): pon(c * 16 + i, cuad(m + (0, 0, -4, -2)[c], .3), .3)
    for i, m in ((2, 69), (5, 69), (7, 72), (10, 69), (13, 76)): pon(c * 16 + i, cuad(m + (0, 0, -4, -2)[c], .14), .16)
pon(48, np.sin(2 * np.pi * np.cumsum(700 + 350 * np.sin(2 * np.pi * 2.2 * t(1.8))) / F) * np.minimum(1, t(1.8)[::-1] / .3), .18)
guarda('bulla', np.tanh(1.6 * o), .7, cola=False)

# El silencio: gotas que caen y un arpa suave.
n = int(F * 16); o = np.zeros(n)
def suelta(seg, s, v):
    a = int(F * seg); np.add.at(o, (a + np.arange(len(s))) % n, s * v)
for i, m in enumerate((57, 64, 69, 72, 55, 62, 67, 71, 53, 60, 65, 69, 52, 59, 64, 68)): suelta(i, arpa(m, 2.4, .998), .5)
for seg in (.6, 2.9, 4.2, 6.7, 8.1, 9.6, 11.3, 13.4, 14.8):
    for k in range(4): suelta(seg + k * .23, seno(1500 + 200 * (seg % 3), 2100, .12, 24), .3 * .45 ** k)
guarda('cueva', o, .5, cola=False)
pieza('jefe_cueva', .136, sube([Am, Am, Dm, E, Am, Fa, Gd, E] * 2, -4), [(i, m - 4, 1) for c in range(16) for i, m in
      ((c * 6, (81, 80, 77, 76, 81, 77, 74, 68)[c % 8]), (c * 6 + 1, (80, 76, 74, 71, 76, 72, 71, 76)[c % 8]), (c * 6 + 3, (76, 72, 69, 68, 72, 69, 68, 71)[c % 8]))], 1.5)

# ---------------- El sismo: temblor, derrumbe, timbre de bicicleta, animales y su música
n = int(F * 2.0); x = t(2.0)
guarda('sismo', (np.convolve(R.standard_normal(n), np.ones(90) / 90, 'same') * 9 + .7 * np.sin(2 * np.pi * (38 + 6 * np.sin(2 * np.pi * 7 * x)) * x)) * np.minimum(1, x / .15) * np.minimum(1, (2 - x) / .7), .9)
guarda('derrumbe', junta((0, seno(90, 30, .9, 4)), (0, 1.2 * ruido(1.3, 3.2, 14)), *[(.12 + .13 * k, .5 * ruido(.18, 18, 4)) for k in range(6)]), .95)
guarda('timbre', junta(*[(i, seno(f, f, .4, 8) + .5 * seno(f * 2.4, f * 2.4, .4, 12)) for i, f in ((0, 1760), (.13, 1760), (.34, 1047), (.44, 1319), (.54, 1568))]), .55)
x = t(.22)
guarda('raton', np.sin(2 * np.pi * np.cumsum(2100 + 900 * np.sin(2 * np.pi * 11 * x)) / F) * np.minimum(1, x / .01) * np.exp(-9 * x), .35)
x = t(.4)
guarda('graznido', np.tanh(3 * np.sin(2 * np.pi * np.cumsum(520 - 380 * x) / F) * (1 + .9 * np.sign(np.sin(2 * np.pi * 47 * x)))) * np.minimum(1, x / .02) * np.exp(-6 * x), .4)
pieza('costa', .165, sube(A + B + B + A, 5), mover(mel_a, 0, 5) + mover(mel_b, 1, 5) + mover(mel_b, 2, -7) + mover(mel_a, 3, 5), 1.2)
pieza('jefe_sismo', .128, sube([Am, E, Am, Dm, Fa, Gd, E, Am] * 2, -5), [(i, m - 5, 1) for c in range(16) for i, m in
      ((c * 6, (69, 76, 72, 77, 81, 74, 68, 76)[c % 8]), (c * 6 + 2, (72, 71, 76, 74, 77, 71, 71, 72)[c % 8]), (c * 6 + 3, (76, 68, 81, 69, 72, 68, 76, 69)[c % 8]))], 1.6)

# ---------------- El vuelo: agua que cae, vapor, viento, llamaradas, el águila y su música
guarda('soltar', junta((0, np.convolve(ruido(.5, 5), np.hanning(30), 'same')), (0, .4 * seno(260, 120, .4, 6))), .5)
guarda('vapor', np.convolve(np.diff(R.standard_normal(int(F * .9) + 1)), np.hanning(6), 'same') * env(int(F * .9), .08, 3.5), .45)
guarda('apagado', junta((0, np.convolve(ruido(.7, 4), np.hanning(20), 'same')), *[(.25 + i * .09, .7 * seno(f, f, .55, 5)) for i, f in enumerate((587, 740, 880, 1175))]), .7)
x = t(1.2)
guarda('tornado', np.convolve(R.standard_normal(len(x)), np.ones(12) / 12, 'same') * (1 + .8 * np.sin(2 * np.pi * (3 + 5 * x) * x)) * np.minimum(1, x / .2) * np.minimum(1, (1.2 - x) / .4), .7)
guarda('llamarada', np.convolve(ruido(.55, 4), np.hanning(12), 'same') + .6 * seno(160, 60, .55, 4), .6)
x = t(.9)
guarda('aguila', np.sin(2 * np.pi * np.cumsum(1900 + 500 * np.sin(2 * np.pi * 2.5 * x) - 900 * x) / F) * (1 + .3 * np.sin(2 * np.pi * 31 * x)) * np.minimum(1, x / .03) * np.exp(-2.5 * x), .45)
pieza('vuelo', .160, sube(A + B + A + B, 7), mover(mel_a, 0, 7) + mover(mel_b, 1, 7) + mover(mel_a, 2, -5) + mover(mel_b, 3, 7), 1.1)
pieza('jefe_vuelo', .124, sube([Am, Dm, E, Am, Fa, Dm, Gd, E] * 2, -3), [(i, m - 3, 1) for c in range(16) for i, m in
      ((c * 6, (76, 77, 71, 81, 77, 74, 71, 68)[c % 8]), (c * 6 + 2, (72, 74, 68, 76, 72, 77, 74, 71)[c % 8]), (c * 6 + 4, (69, 81, 76, 72, 81, 69, 68, 76)[c % 8]))], 1.6)

# ---------------- Margarita: cañones, mecha, zambullida, medusas, peces libres, la sirena y su música
guarda('canon', junta((0, 1.4 * ruido(.7, 6, 8)), (0, seno(130, 38, .7, 5)), (.03, .5 * ruido(.25, 14))), .85)
x = t(.7)
guarda('mecha', np.diff(R.standard_normal(int(F * .7) + 1)) * (.55 + .45 * np.sign(np.sin(2 * np.pi * 23 * x))) * env(int(F * .7), .05, 1.5), .3)
guarda('zambullida', junta((0, np.convolve(ruido(.7, 4.5), np.hanning(50), 'same')), (0, .6 * seno(420, 110, .55, 5)),
       *[(.3 + k * .09, .35 * seno(600 + k * 160, 950 + k * 160, .09, 24)) for k in range(6)]), .6)
x = t(.55)
guarda('corrientazo', np.sign(np.sin(2 * np.pi * np.cumsum(95 + 45 * np.sin(2 * np.pi * 13 * x)) / F)) * (.6 + .4 * R.uniform(-1, 1, len(x))) * np.exp(-4 * x), .45)
guarda('libre', junta(*[(i * .08, junta((0, seno(f, f * 1.01, .5, 6)), (0, .3 * seno(f * 2, f * 2, .3, 9)))) for i, f in enumerate((659, 784, 988, 1319, 1568))]), .65)
x = t(1.1)
guarda('canto', (np.sin(2 * np.pi * np.cumsum(880 + 220 * np.sin(2 * np.pi * 1.4 * x) + 22 * np.sin(2 * np.pi * 6 * x)) / F)
                 + .3 * np.sin(4 * np.pi * np.cumsum(880 + 220 * np.sin(2 * np.pi * 1.4 * x)) / F)) * np.sin(np.pi * x / 1.1), .4)
x = t(.75)
guarda('grito', np.tanh(2.5 * np.sin(2 * np.pi * np.cumsum(1250 - 520 * x + 70 * np.sin(2 * np.pi * 9 * x)) / F)) * np.minimum(1, x / .03) * np.exp(-2.2 * x), .45)
guarda('burbujas', junta(*[(k * .055, seno(480 + k * 170, 950 + k * 170, .07, 30)) for k in range(5)]), .35)
pieza('margarita', .150, sube(B + A + A + B, 4), mover(mel_b, 0, 4) + mover(mel_a, 1, 4) + mover(mel_a, 2, -8) + mover(mel_b, 3, 4), 1.15)
pieza('mar', .230, sube(A + B, -3), mover(mel_a, 0, -3) + mover(mel_b, 1, -3), .55, lluvia=.02)
pieza('jefe_sirena', .122, sube([Am, Fa, Dm, E, Am, Gd, E, Am] * 2, 1), [(i, m + 1, 1) for c in range(16) for i, m in
      ((c * 6, (81, 77, 74, 76, 81, 80, 76, 69)[c % 8]), (c * 6 + 2, (76, 72, 77, 71, 72, 77, 68, 72)[c % 8]), (c * 6 + 3, (72, 69, 69, 68, 76, 71, 71, 76)[c % 8]))], 1.6)

# Cañonazo grande: estampido seco, trueno grave y eco.
guarda('canonazo', junta((0, 1.6 * ruido(.12, 16)), (0, 1.5 * np.convolve(ruido(1.1, 4.5), np.hanning(18), 'same')), (0, 1.3 * seno(105, 30, 1.0, 3.6)),
       (.05, .7 * seno(62, 34, .9, 3)), (.22, .45 * np.convolve(ruido(.8, 5), np.hanning(60), 'same'))), .95)

# ---------------- La música alegre de los mundos y la del menú (reemplaza a las de arriba).
import runpy
runpy.run_path(str(Path(__file__).with_name('musica.py')), run_name='__main__')
runpy.run_path(str(Path(__file__).with_name('sonidos_lago.py')), run_name='__main__')
runpy.run_path(str(Path(__file__).with_name('sonidos_zoo.py')), run_name='__main__')
runpy.run_path(str(Path(__file__).with_name('sonidos_basurero.py')), run_name='__main__')
runpy.run_path(str(Path(__file__).with_name('sonidos_persecucion.py')), run_name='__main__')
