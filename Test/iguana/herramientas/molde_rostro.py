"""Pasa la forma de un modelo 3D (GLB) a la cabeza de un boxeador: escribe lib/boxeo/molde_<id>.dart.

  ROSTRO=yovanny flutter test herramientas/rejilla_rostro_test.dart
  python herramientas/molde_rostro.py yovanny <modelo.glb>          (necesita: pip install DracoPy numpy scipy)

Los puntos de abajo se marcan a mano sobre el modelo: a cada rasgo de la cara media (x positiva: su derecha),
dónde queda en el modelo visto de frente (x a la derecha de quien mira). El modelo no se guarda en el proyecto.
"""
import base64, json, struct, sys
import numpy as np
from scipy.interpolate import RBFInterpolator
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

COLS, FILAS = 97, 118
PUNTOS = {'yovanny': [
    # (x, y de la cara media en mm), (x, y en el modelo)
    ((46.3, -1.0), (-.268, .226)), ((-46.3, -1.0), (.358, .216)), ((16.7, -1.2), (-.064, .243)), ((-16.7, -1.2), (.134, .238)),
    ((30.5, 3.5), (-.170, .266)), ((-30.5, 3.5), (.235, .262)), ((32.5, -3.2), (-.170, .220)), ((-32.5, -3.2), (.240, .216)),
    ((31.0, 16.5), (-.190, .365)), ((-31.0, 16.5), (.265, .372)), ((50.0, 16.5), (-.300, .360)), ((-50.0, 16.5), (.385, .365)),
    ((12.5, 12.5), (-.080, .352)), ((-12.5, 12.5), (.160, .352)),
    ((0, 11.0), (.030, .305)), ((0, -35.0), (.045, .040)), ((0, -45.0), (.045, -.068)),
    ((21.0, -37.0), (-.120, .000)), ((-21.0, -37.0), (.190, .000)), ((9.4, -42.0), (-.036, -.030)), ((-9.4, -42.0), (.116, -.028)),
    ((0, -59.6), (.035, -.195)), ((0, -66.0), (.035, -.250)), ((12.5, -66.2), (-.070, -.246)), ((-12.5, -66.2), (.130, -.244)),
    ((25.7, -66.2), (-.160, -.258)), ((-25.7, -66.2), (.225, -.250)), ((0, -79.5), (.035, -.345)), ((0, -86.0), (.035, -.400)),
    ((0, -98.5), (.035, -.500)), ((0, 45.0), (.030, .560)),
], 'joseluis': [
    ((46.3, -1.0), (-.396, .328)), ((-46.3, -1.0), (.288, .3005)), ((16.7, -1.2), (-.207, .3225)), ((-16.7, -1.2), (.0605, .293)),
    ((30.5, 3.5), (-.3025, .350)), ((-30.5, 3.5), (.1705, .317)), ((32.5, -3.2), (-.2915, .2994)), ((-32.5, -3.2), (.1815, .2598)),
    ((31.0, 18.5), (-.330, .482)), ((-31.0, 18.5), (.165, .4655)), ((50.0, 16.5), (-.462, .450)), ((-50.0, 16.5), (.319, .4455)),
    ((12.5, 12.5), (-.1705, .4545)), ((-12.5, 12.5), (.0055, .4325)),
    ((0, 11.0), (-.077, .383)), ((0, -35.0), (-.0825, .098)), ((0, -45.0), (-.0825, -.004)),
    ((18.0, -37.0), (-.250, .077)), ((-18.0, -37.0), (.078, .062)), ((8.1, -42.0), (-.154, .0365)), ((-8.1, -42.0), (-.011, .029)),
    ((0, -59.8), (-.099, -.160)), ((5.0, -58.6), (-.150, -.140)), ((-5.0, -58.6), (-.048, -.142)), ((0, -66.2), (-.099, -.181)), ((10.7, -66.2), (-.198, -.181)), ((-10.7, -66.2), (-.0055, -.186)),
    ((21.1, -66.2), (-.299, -.178)), ((-21.1, -66.2), (.0825, -.207)), ((0, -76.5), (-.110, -.264)), ((0, -82.5), (-.110, -.299)),
    ((0, -98.5), (-.110, -.430)), ((0, 45.0), (-.072, .635)),
], 'dariana': [
    ((46.3, -1.0), (-.303, .247)), ((-46.3, -1.0), (.1706, .249)), ((16.7, -1.2), (-.144, .243)), ((-16.7, -1.2), (.0206, .244)),
    ((30.5, 3.5), (-.215, .275)), ((-30.5, 3.5), (.088, .275)), ((32.5, -3.2), (-.212, .241)), ((-32.5, -3.2), (.082, .241)),
    ((31.0, 16.5), (-.218, .329)), ((-31.0, 16.5), (.097, .333)), ((50.0, 15.0), (-.310, .325)), ((-50.0, 15.0), (.190, .325)),
    ((12.5, 12.5), (-.150, .311)), ((-12.5, 12.5), (.030, .312)),
    ((0, 11.0), (-.062, .300)), ((0, -35.0), (-.050, .115)), ((0, -45.0), (-.053, .028)),
    ((19.3, -37.0), (-.157, .090)), ((-19.3, -37.0), (.050, .090)), ((8.7, -42.0), (-.100, .068)), ((-8.7, -42.0), (.009, .070)),
    ((0, -60.2), (-.047, -.038)), ((5.0, -59.2), (-.0735, -.029)), ((-5.0, -59.2), (-.018, -.027)), ((0, -66.2), (-.047, -.059)), ((12.0, -66.2), (-.112, -.054)), ((-12.0, -66.2), (.018, -.054)),
    ((22.5, -66.2), (-.177, -.047)), ((-22.5, -66.2), (.060, -.050)), ((0, -75.6), (-.047, -.096)), ((0, -83.0), (-.050, -.130)),
    ((0, -98.5), (-.050, -.250)), ((0, 45.0), (-.064, .475)),
]}
# Lo que se afina contra las fotos: cuánto se le devuelve a los lados y a la quijada, y la copa (angosta, alta).
# Dónde está cada oreja en la cabeza ya acomodada (su izquierda, su derecha: z, y en metros), si no se encuentra sola.
OREJAS = {'joseluis': ((-.0240, -.0205), (-.0160, -.0195)), 'dariana': ((-.0290, -.0215), (-.0290, -.0215))}
AFINA = {'yovanny': (.055, .015, .07, .0025), 'joseluis': (-.035, -.05, .05, 0), 'dariana': (.02, .08, .06, 0)}
# Con el pelo al ras, también las sienes salen del modelo y la copa baja con él. Y cuánto se angosta la boca.
AL_RAS, BOCA = {'joseluis'}, {'joseluis': .13}
# De cara llena: se le alisan los cachetes, el entrecejo y la papada. LISAS: además, sin tocar el pelo.
LISAS = AL_RAS | {'dariana'}


# La silueta de cada oreja marcada sobre el modelo visto de lado (z, y): su izquierda, su derecha. Con ella, la
# oreja sale con su forma y su tamaño, no en un óvalo.
SILUETAS = {'dariana': (
    [(-.10, -.02), (-.06, 0), (-.05, .03), (-.08, .07), (-.095, .13), (-.095, .20), (-.105, .25), (-.15, .283), (-.20, .272), (-.245, .235), (-.262, .19), (-.248, .13), (-.21, .07), (-.17, .02), (-.14, -.01)],
    [(-.10, -.03), (-.06, -.01), (-.05, .03), (-.085, .08), (-.082, .13), (-.09, .20), (-.09, .24), (-.13, .268), (-.19, .262), (-.235, .23), (-.257, .18), (-.237, .12), (-.20, .06), (-.16, .01), (-.13, -.02)])}


def leer(ruta):
    import DracoPy
    d = open(ruta, 'rb').read()
    n, = struct.unpack('<I', d[12:16])
    j, b = json.loads(d[20:20 + n]), d[28 + n:]
    v = j['bufferViews'][j['meshes'][0]['primitives'][0]['extensions']['KHR_draco_mesh_compression']['bufferView']]
    o = v.get('byteOffset', 0)
    m = DracoPy.decode(b[o:o + v['byteLength']])
    P, F = np.array(m.points, float).reshape(-1, 3), np.array(m.faces).reshape(-1, 3)
    # Al sistema del juego: x a su derecha, z hacia adelante.
    P[:, 0] *= -1
    return P, F


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


quien, ruta = sys.argv[1], sys.argv[2]
LADOS, QUIJADA, COPA, SUBE = AFINA[quien]
P, F = leer(ruta)
R = np.array(json.load(open(f'build/rostro/{quien}_rejilla.json')))
piel, ang, alto, raya = R[:, :3], R[:, 3], R[:, 4], R[:, 5]

# Las marcas en 3D: en el modelo, el punto más adelante en esa (x, y); en la cabeza, el de la rejilla.
frente = P[P[:, 2] > .2]
arbol2 = cKDTree(frente[:, :2])
def adelante(x, y):
    k = arbol2.query_ball_point((-x, y), .006)
    return np.array([-x, y, frente[k, 2].max()])
suyo = np.array([adelante(*q) for _, q in PUNTOS[quien]])
# La cara media está en (x, y) de los números; en la rejilla, x = ancho(y) * sen(a).
def enPiel(x, y):
    fila = np.clip((y / 1000 + .118) / .002, 0, FILAS - 1.001); j = int(fila); q = fila - j
    def f(j):
        s = slice(j * COLS, (j + 1) * COLS)
        a = ang[s]; anchos = ANCHO[j]; m = np.abs(a) < np.pi / 2
        return np.array([np.interp(x / 1000, anchos * np.sin(a[m]), piel[s][m][:, k]) for k in range(3)])
    return f(j) * (1 - q) + f(j + 1) * q
ANCHO = [np.abs(piel[j * COLS:(j + 1) * COLS, 0]).max() for j in range(FILAS)]
mio = np.array([enPiel(*p) for p, _ in PUNTOS[quien]])

# Tamaño, giro y sitio (Umeyama): el modelo se trae a la cabeza sin deformarlo.
ca, cb = suyo.mean(0), mio.mean(0)
U, D, Vt = np.linalg.svd((mio - cb).T @ (suyo - ca))
S = np.diag([1, 1, np.sign(np.linalg.det(U @ Vt))]); G = U @ S @ Vt
esc = np.trace(np.diag(D) @ S) / ((suyo - ca) ** 2).sum()
Q = (P - ca) @ G.T * esc + cb
marcas = (suyo - ca) @ G.T * esc + cb
print(f'escala {esc:.4f}, giro {np.degrees(np.arccos((np.trace(G) - 1) / 2)):.1f}°, distancia media de los rasgos {np.linalg.norm(marcas - mio, axis=1).mean() * 1000:.1f} mm')

# El modelo viene de selfies: la cámara tan cerca angosta los lados y agranda la nariz. Se le devuelve.
def endereza(X):
    x, y, z = X.T
    n = np.exp(-(x / .015) ** 2 / 2) * np.exp(-((y + .030) / .015) ** 2 / 2)
    quijada = 1 + QUIJADA * suave(.012, .040, np.abs(x)) * np.exp(-((y + .082) / .022) ** 2 / 2)
    boca = 1 - BOCA.get(quien, 0) * np.exp(-((y + .066) / .012) ** 2 / 2) * (1 - suave(.024, .055, np.abs(x)))
    return np.stack([x * (1 + LADOS * suave(.012, .055, np.abs(x))) * quijada * boca, y, z - .0040 * n], 1)
Q, marcas = endereza(Q), endereza(marcas)

# Cada rasgo de la piel, a su sitio en el modelo; lejos de los rasgos no se corre nada.
def corre(X):
    f = RBFInterpolator(mio, marcas - mio, kernel='thin_plate_spline', smoothing=1e-7)
    d = np.sqrt(((X[:, None] - mio[None]) ** 2).sum(-1)).min(1)
    return X + f(X) * (1 - suave(.020, .055, d))[:, None]
W = corre(piel)

# Se toca el modelo desde afuera: de frente en la cara, de lado en los lados.
T = Q[F]; malla = np.concatenate([Q, T.mean(1)]); arbol = cKDTree(malla)
lado = suave(.028, .062, np.abs(W[:, 0]))
d = np.stack([np.sin(ang) * lado, -.45 * suave(-.098, -.114, alto) * (1 - lado), np.cos(ang) * lado + (1 - lado)], 1)
atras = np.abs(ang) > 2.2
d[atras] = np.stack([np.sin(ang), 0 * ang, np.cos(ang)], 1)[atras]
d /= np.linalg.norm(d, axis=1)[:, None]
toca = np.full(len(W), np.nan)
for s in np.arange(.034, -.040, -.0004):
    faltan = np.where(np.isnan(toca))[0]
    dd, _ = arbol.query(W[faltan] + d[faltan] * s, distance_upper_bound=.00075)
    toca[faltan[np.isfinite(dd)]] = s
sirve = np.isfinite(toca)
# Afina: el promedio de lo que hay alrededor del punto tocado.
X = W + d * np.where(sirve, toca, 0)[:, None]
dd, k = arbol.query(X, k=8)
w = np.exp(-(dd / .0006) ** 2) + 1e-9
cerca = (malla[k] * w[..., None]).sum(1) / w.sum(1)[:, None]
Y = np.where(sirve[:, None], W + d * ((cerca - W) * d).sum(1)[:, None], W)

# No sirven: el pelo de arriba (va el corto de siempre), el moño, las orejas y el borde del cuello.
g = np.degrees(np.abs(ang)); toco = sirve.copy()
sirve &= alto < np.where(g < 66, raya - .0035, .049)
sirve &= ~(g > 118)
sirve &= ~((g > (82 if quien == 'dariana' else 60)) & (alto < (-.090 if quien == 'dariana' else -.060)))
sirve &= ~((g > 66) & (g < 120) & (alto > -.052) & (alto < .013))
sirve &= alto < .0505
sirve &= np.linalg.norm(Y - W, axis=1) < .030
if quien in AL_RAS:
    # Todo menos las orejas, el cuello y la papada.
    sirve = toco & (np.linalg.norm(Y - W, axis=1) < .032) & (alto < .058) & ~(g > 108) & ~((g > 60) & (alto < -.060)) & ~((g > 42) & (alto < -.088))
    for l in (0, 1):
        oz, oy = OREJAS[quien][l]; dy = Y[:, 1] - oy; dz = Y[:, 2] - oz + .20 * dy
        sirve &= ~(((dz / .022) ** 2 + (dy / .032) ** 2 < 1) & (Y[:, 0] * (1 if l else -1) > 0))
cambia = (Y - piel).reshape(FILAS, COLS, 3); m = sirve.reshape(FILAS, COLS)
# Lo que falta se rellena con lo de alrededor y se va a cero lejos de la cara.
lejos = np.zeros_like(m); lejos[-3:] = True
v = np.where(m[..., None], cambia, 0); fijo = m | lejos
v[lejos & ~m] = 0
for _ in range(4000):
    p = np.pad(v, ((1, 1), (1, 1), (0, 0)), 'edge')
    n = (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) / 4
    v = np.where(fijo[..., None], v, n)
    v[:, 0] = v[:, -1] = (v[:, 1] + v[:, -2]) / 2 * np.where(m[:, :1], 0, 1) + np.where(m[:, :1], v[:, 0], 0)
# Las fosas de la nariz y sus pliegues, hondos y angostos, no caben en la malla: se suavizan (lo oscuro va pintado).
xy = piel.reshape(FILAS, COLS, 3)
fosa = np.exp(-(np.maximum(0, np.abs(xy[..., 0]) - .012) / .006) ** 2) * np.exp(-((xy[..., 1] + .041) / .0065) ** 2)
liso_ = np.stack([gaussian_filter(v[..., i], 1.5) for i in range(3)], -1); v = v + (liso_ - v) * (.9 * fosa)[..., None]
if quien == 'dariana':
    # Toda la cara un poco más lisa: el borde de la nariz salía dentado.
    v = np.stack([gaussian_filter(v[..., i], (.8, 1.1), mode='nearest') for i in range(3)], -1)
if quien in LISAS:
    # Los cachetes y la bóveda, lisos: los hoyitos y mechones del modelo ensucian.
    cachete = (np.maximum(suave(.024, .034, np.abs(xy[..., 0])) * suave(.006, -.006, xy[..., 1]), suave(-.030, -.012, alto.reshape(FILAS, COLS) - raya.reshape(FILAS, COLS))))[..., None]
    v = v + (np.stack([gaussian_filter(v[..., i], 3.2, mode=('nearest', 'wrap')) for i in range(3)], -1) - v) * cachete
if quien in LISAS:
    # La frente, el entrecejo y debajo de los ojos, lisos: los pliegues del modelo lo envejecían.
    ax, ay = np.abs(xy[..., 0]), xy[..., 1]
    joven = np.maximum(suave(.020, .027, ay), suave(.017, .010, ax) * suave(.000, .008, ay))
    joven = np.maximum(joven, suave(-.008, -.012, ay) * suave(-.034, -.026, ay) * suave(.016, .022, ax)) * (np.abs(ang).reshape(FILAS, COLS) < 1.6)
    v = v + (np.stack([gaussian_filter(v[..., i], (4, 5), mode='nearest') for i in range(3)], -1) - v) * joven[..., None]
    # Los labios: sin el pico del medio, que junta la pintura.
    labio = (np.exp(-((xy[..., 1] + .063) / .007) ** 2) * (1 - suave(.020, .030, np.abs(xy[..., 0]))) * (np.abs(ang).reshape(FILAS, COLS) < 1.2))[..., None]
    v = v + (np.stack([gaussian_filter(v[..., i], (1.2, 5)) for i in range(3)], -1) - v) * labio * .9
    v = v * (1 - suave(14, 62, np.degrees(np.abs(ang)).reshape(FILAS, COLS)) * suave(-.070, -.106, alto.reshape(FILAS, COLS)))[..., None]
# Detrás de la quijada, el cuello de siempre: sin pliegue.
gg = np.degrees(np.abs(ang)).reshape(FILAS, COLS); hh = alto.reshape(FILAS, COLS)
v = v * (1 - suave(72, 112, gg) * suave(.005, -.035, hh))[..., None]
# El pegue con lo rellenado, sin escalón.
borde = gaussian_filter(m.astype(float), 1.6)[..., None]
s = np.stack([gaussian_filter(v[..., i], 1.6) for i in range(3)], -1)
fin = piel.reshape(FILAS, COLS, 3) + np.where(m[..., None], v * suave(.5, .95, borde) + s * (1 - suave(.5, .95, borde)), s)
# De la quijada al cuello, por los lados: una curva suave.
zona = (suave(58, 74, gg) * suave(-.012, -.030, hh) * suave(-.114, -.100, hh))[..., None]
fin = fin + (np.stack([gaussian_filter(fin[..., i], (7, 2), mode='nearest') for i in range(3)], -1) - fin) * zona
if quien in LISAS:
    # Los lados del mentón y la papada, sin bultos.
    zona = (suave(20, 44, gg) * suave(-.046, -.086, hh))[..., None]
    # La papada y el cuello, llenos como en las fotos.
    fin[..., 0] *= 1 + .085 * suave(-.030, -.074, hh) * suave(34, 70, gg) * (1 - suave(-.098, -.118, hh))
    for _ in range(2): fin = fin + (np.stack([gaussian_filter(fin[..., i], (3.5, 4), mode='nearest') for i in range(3)], -1) - fin) * zona
if quien in LISAS:
    # El borde de abajo, donde nace el cuello, queda como siempre: si no, el cuello sale arrugado.
    P0 = piel.reshape(FILAS, COLS, 3); fin = P0 + (fin - P0) * suave(-.114, -.096, hh)[..., None]
# Más arriba va el pelo corto: tan angosto como venga la cabeza de abajo.
j = int((.046 + .118) / .002); P0 = piel.reshape(FILAS, COLS, 3)
ancho = np.abs(fin[j, :, 0]) / np.maximum(np.abs(P0[j, :, 0]), .004); ancho = gaussian_filter(np.where(np.abs(P0[j, :, 0]) < .03, np.nan_to_num(np.interp(np.arange(COLS), np.where(np.abs(P0[j, :, 0]) >= .03)[0], ancho[np.abs(P0[j, :, 0]) >= .03])), ancho), 2)
for f in range(j, FILAS if quien not in AL_RAS else j):
    k = suave(j, j + 6, f); fin[f, :, 0] = fin[f, :, 0] * (1 - k) + P0[f, :, 0] * ancho * k
if quien in AL_RAS:
    fin[..., 0] *= (1 + .045 * suave(.012, .050, np.arange(FILAS) * .002 - .118))[:, None]
    # La copa de siempre, a la medida de las sienes, y más baja: como el modelo y las fotos de lado.
    j = int((.056 + .118) / .002); c0 = np.array([0, -.010])
    r0, r1 = np.linalg.norm(P0[j][:, [0, 2]] - c0, axis=1), np.linalg.norm(fin[j][:, [0, 2]] - c0, axis=1)
    mide = gaussian_filter(r1 / r0, 3, mode='wrap'); baja = gaussian_filter(fin[j, :, 1] - P0[j, :, 1], 4, mode='wrap')
    for f in range(j - 6, FILAS):
        k = suave(j - 6, j + 3, f); h = f * .002 - .118; n = P0[f].copy()
        n[:, [0, 2]] = c0 + (P0[f][:, [0, 2]] - c0) * mide[:, None]
        n[:, 2] = np.where(n[:, 2] < 0, n[:, 2] * (1 - .16 * suave(.062, .114, h)), n[:, 2])
        n[:, 1] += baja * (1 - suave(.056, .095, h)) - .012 * max(0, (h - .054) / .062) ** 1.5
        fin[f] = fin[f] * (1 - k) + n * k
# La copa, redonda: angosta hacia arriba y más alta en el medio, como en las fotos.
yy = np.arange(FILAS) * .002 - .118
fin[..., 0] *= (1 - COPA * suave(.050, .100, yy))[:, None]; fin[..., 1] += (SUBE * suave(.070, .114, yy))[:, None]
fin[:, 0] = fin[:, -1] = (fin[:, 0] + fin[:, -1]) / 2
np.save(f'build/rostro/{quien}_molde.npy', fin); np.save(f'build/rostro/{quien}_modelo.npy', Q)
print(f'del modelo sale el {100 * m.mean():.0f} % de la piel; se corre {np.linalg.norm(v[m], axis=1).mean() * 1000:.1f} mm')

# Las orejas: vistas de lado, desde un punto en su medio, del centro al filo (s: 0..1) y por detrás hasta la
# cabeza (1..2). Los mismos anillos y pasos que FormaCabeza._orejas.
S_OREJA, N_OREJA = [.002, .12, .22, .31, .39, .47, .54, .61, .68, .74, .80, .86, .91, .96, 1.0, 1.06, 1.3, 2.0], 44
PASO = .0005
orejas = []
piel_fin = fin.reshape(-1, 3)
for l in (-1, 1):
    # Alturas de lado: la del modelo y la de la cabeza ya lisa.
    A = malla[(malla[:, 0] * l > .035) & (np.abs(malla[:, 1] + .02) < .05) & (np.abs(malla[:, 2] + .01) < .05)]
    nz = ny = 200
    def mapa(X, borroso=0):
        i, j = ((X[:, 2] + .06) / PASO).astype(int), ((X[:, 1] + .07) / PASO).astype(int)
        ok = (i >= 0) & (i < nz) & (j >= 0) & (j < ny); M = np.full((ny, nz), -1.)
        np.maximum.at(M, (j[ok], i[ok]), X[ok, 0] * l)
        return M
    M = mapa(A)
    costado = piel_fin[(piel_fin[:, 0] * l > .02) & (np.abs(piel_fin[:, 2] + .01) < .07)]
    zz, yy = np.meshgrid(np.arange(nz) * PASO - .06, np.arange(ny) * PASO - .07)
    liso = RBFInterpolator(costado[:, [2, 1]], costado[:, 0] * l, neighbors=16, smoothing=1e-6)(np.stack([zz.ravel(), yy.ravel()], 1)).reshape(ny, nz)
    sale = np.where(M > 0, M - liso, 0)
    marca = (sale > .0030) & (np.abs(yy + .019) < .032) & (np.abs(zz - .0) < .042)
    if quien in OREJAS:
        # Con cachetes llenos la oreja no resalta: se busca dentro de un óvalo puesto a mano.
        oz, oy = OREJAS[quien][l > 0]; dz, dy = zz - oz + .20 * (yy - oy), yy - oy
        marca = ((dz / .0165) ** 2 + (dy / .0265) ** 2 < 1)
        # Lo que sale la oreja se mide desde la piel que la rodea, y se apoya en la cabeza.
        aro = ((dz / .0165) ** 2 + (dy / .0265) ** 2); aro = (aro > 1.25) & (aro < 1.9) & (M > 0)
        plano, *_ = np.linalg.lstsq(np.stack([zz[aro], yy[aro], np.ones(aro.sum())], 1), M[aro], rcond=None)
        M = np.where(M > 0, liso + .0010 + (.95 if quien == 'dariana' else .62) * (M - (plano[0] * zz + plano[1] * yy + plano[2])), M)
    if quien in SILUETAS:
        from PIL import Image, ImageDraw
        T = np.array([(.36 * -l * -1, y, z) for z, y in SILUETAS[quien][l > 0]])
        T = (T - ca) @ G.T * esc + cb; dib = Image.new('L', (nz, ny))
        ImageDraw.Draw(dib).polygon([((z + .06) / PASO, (y + .07) / PASO) for _, y, z in T], fill=1)
        marca = np.array(dib) > 0
        # Se apoya en la cara por delante, donde nace: lo que salga de ahí es oreja.
        M = mapa(A); fila = np.abs(yy - np.median(yy[marca])) < .012
        nace = np.median([M[j, np.where(marca[j])[0].max()] - liso[j, np.where(marca[j])[0].max()] for j in range(ny) if marca[j].any() and fila[j].any()])
        M = np.where(M > 0, np.maximum(liso + .0010, M - nace), M)
    # Lo más grande de la mancha: la oreja.
    from scipy.ndimage import binary_closing, binary_fill_holes, label
    n_, _ = label(marca); cual = np.argmax(np.bincount(n_.ravel())[1:]) + 1; marca = binary_fill_holes(binary_closing(n_ == cual, iterations=5))
    cy, cz = yy[marca].mean(), zz[marca].mean()
    radio = []
    for k in range(N_OREJA):
        a = 2 * np.pi * k / N_OREJA; r = np.arange(0, .045, PASO / 2)
        i, j = ((cz + np.cos(a) * r + .06) / PASO).astype(int).clip(0, nz - 1), ((cy + np.sin(a) * r + .07) / PASO).astype(int).clip(0, ny - 1)
        radio.append(r[marca[j, i]].max(initial=.011))
    radio = np.array(radio); radio = gaussian_filter(radio, 1.3, mode='wrap') - .0004
    # El lóbulo, redondo: abajo no termina en punta.
    aa = 2 * np.pi * np.arange(N_OREJA) / N_OREJA; abajo = np.exp(-((aa - 1.5 * np.pi) / .75) ** 2)
    if quien not in SILUETAS: radio = radio + abajo * (np.minimum(radio + .0045, .0225) - radio) * (np.abs(aa - 1.5 * np.pi) > .12)
    radio = gaussian_filter(radio, 1.6, mode='wrap')
    Ml = gaussian_filter(np.where(M > 0, M, liso), 1.5)
    en = lambda X, z, y: X[((y + .07) / PASO).astype(int).clip(0, ny - 1), ((z + .06) / PASO).astype(int).clip(0, nz - 1)]
    A_ = 2 * np.pi * np.arange(N_OREJA) / N_OREJA
    filas = []
    for s in S_OREJA:
        q = min(1, s) - .5 * max(0, s - 1); z, y = cz + np.cos(A_) * radio * q, cy + np.sin(A_) * radio * q
        if s <= 1:
            x = np.maximum(en(Ml, z, y), en(liso, z, y) + .0007)
            # Hacia el centro los pasos quedan pegados: sin arrugas en estrella.
            x = gaussian_filter(x, .6 + 22 * max(0, .62 - s) ** 1.3, mode='wrap')
        else:
            filo = filas[S_OREJA.index(1.0)][:, 0] * l; base = en(liso, z, y) - .004
            t_ = suave(1.05, 2.0, s); x = (filo - .0022) * (1 - t_) + base * t_
        filas.append(np.stack([x * l, y, z], 1))
    # En las fotos se ven más grandes que en el modelo.
    o = np.stack(filas); medio = np.array([0, cy, cz]); o[..., 1:] = medio[1:] + (o[..., 1:] - medio[1:]) * ({'dariana': 1.08}.get(quien, 1.22) if quien in OREJAS else 1.08)
    pega = en(liso, o[..., 2], o[..., 1]); o[..., 0] = l * (pega + (o[..., 0] * l - pega) * np.where(o[..., 0] * l > pega, 1 if quien in OREJAS else 1.15, 1))
    orejas.append(o); print(f'oreja {l}: centro {cz * 1000:.0f}, {cy * 1000:.0f}; alto {np.ptp(filas[S_OREJA.index(1.0)][:, 1]) * 1000:.0f} mm, sale {(filas[S_OREJA.index(1.0)][:, 0] * l - en(liso, filas[S_OREJA.index(1.0)][:, 2], filas[S_OREJA.index(1.0)][:, 1])).max() * 1000:.0f} mm')
fin = np.concatenate([fin.ravel(), np.stack(orejas).ravel()])
t = base64.b64encode(np.round(fin * 1e5).astype('<i2').tobytes()).decode()
open(f'lib/boxeo/molde_{quien}.dart', 'w', encoding='utf-8', newline='\n').write(
    f"/// La forma de la cara de {quien.capitalize()}, sacada de su modelo 3D. La escribe herramientas/molde_rostro.py: no se toca a mano.\nlibrary;\n\n// dart format off\nconst molde{quien.capitalize()} =\n"
    + '\n'.join(f"    '{t[i:i + 180]}'" for i in range(0, len(t), 180)) + ';\n')
