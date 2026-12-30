"""Pinta la carrocería de los ocho autos con nombre del Rally: assets/rally/auto_*.webp

python herramientas/pintar_autos_rally.py [nombre]

Cada hoja (1024 x 1024) trae los dos costados, lo de arriba, el frente, la cola, el alerón y unos colores sueltos. Se pinta
en metros, con las mismas medidas de lib/rally/autos.dart. La transparencia dice de qué es: 255 esmalte, 192 plástico
mate, 128 vidrio (nunca menos de 102: Flutter pierde el color).
"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFont

S = 3  # Se pinta al triple y se achica.
ESMALTE, MATE, VIDRIO = 255, 192, 128
F = 'C:/Windows/Fonts/'
NEGRITA, GRUESA, ITALICA, IMPACTO = F + 'arialbd.ttf', F + 'ariblk.ttf', F + 'arialbi.ttf', F + 'impact.ttf'
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'rally')


def rgb(c):
    return (c >> 16 & 255, c >> 8 & 255, c & 255) if isinstance(c, int) else c


def curva(pts, n=10, cerrada=False):
    """Una línea suave por esos puntos."""
    r, m = [], len(pts)
    for i in range(m if cerrada else m - 1):
        p = [pts[(i + k) % m] if cerrada else pts[max(0, min(m - 1, i + k))] for k in (-1, 0, 1, 2)]
        for j in range(n):
            t = j / n
            r.append(tuple(.5 * (2 * p[1][q] + (p[2][q] - p[0][q]) * t + (2 * p[0][q] - 5 * p[1][q] + 4 * p[2][q] - p[3][q]) * t * t + (3 * p[1][q] - p[0][q] - 3 * p[2][q] + p[3][q]) * t ** 3) for q in (0, 1)))
    if not cerrada:
        r.append(pts[-1])
    return r


class Zona:
    """Un pedazo de la hoja. [lleva] pasa de metros a puntos; [ex], [ey]: puntos por metro a lo ancho y a lo alto de la letra."""
    def __init__(self, x, y, w, h, lleva, ex, ey, gira=0):
        self.donde, self.w, self.h = (x, y), w, h
        self.lleva, self.ex, self.ey, self.gira = lleva, ex, ey, gira
        self.im = Image.new('RGB', (w * S, h * S))
        self.ac = Image.new('L', (w * S, h * S), ESMALTE)
        self.d, self.a = ImageDraw.Draw(self.im), ImageDraw.Draw(self.ac)

    def p(self, q):
        x, y = self.lleva(*q)
        return (x * S, y * S)

    def fondo(self, c, ac=ESMALTE):
        self.d.rectangle((0, 0, self.w * S, self.h * S), fill=rgb(c))
        self.a.rectangle((0, 0, self.w * S, self.h * S), fill=ac)

    def poli(self, pts, c, ac=ESMALTE):
        q = [self.p(p) for p in pts]
        self.d.polygon(q, fill=rgb(c))
        self.a.polygon(q, fill=ac)

    def caja(self, x0, y0, x1, y1, c, ac=ESMALTE):
        self.poli([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], c, ac)

    def linea(self, pts, c=0x101014, g=.009, ac=None):
        q, w = [self.p(p) for p in pts], max(1, round(g * self.ex * S))
        self.d.line(q, fill=rgb(c), width=w, joint='curve')
        if ac is not None:
            self.a.line(q, fill=ac, width=w, joint='curve')

    def ovalo(self, x, y, rx, ry, c, ac=ESMALTE):
        self.poli([(x + rx * math.cos(t * math.pi / 24), y + ry * math.sin(t * math.pi / 24)) for t in range(48)], c, ac)

    def texto(self, t, x, y, alto, c, letra=NEGRITA, borde=None, grueso=.012, ancho=None, sesgo=0, giro=0, gira=None, ac=ESMALTE):
        """[t] con el centro en (x, y), y las mayúsculas de [alto] metros. [ancho]: cuánto debe medir de largo."""
        f = ImageFont.truetype(letra, 200)
        b = f.getbbox(t)
        g = int(grueso / alto * 145) if borde is not None else 0
        w, h = b[2] - b[0] + 2 * g + 8, b[3] - b[1] + 2 * g + 8
        m = Image.new('L', (w, h)); mb = Image.new('L', (w, h))
        ImageDraw.Draw(m).text((g + 4 - b[0], g + 4 - b[1]), t, font=f, fill=255)
        if g:
            ImageDraw.Draw(mb).text((g + 4 - b[0], g + 4 - b[1]), t, font=f, fill=255, stroke_width=g)
        H = alto * h / 145
        W = H * w / h if ancho is None else ancho
        tam = (max(1, round(W * self.ex * S)), max(1, round(H * self.ey * S)))
        px, py = self.p((x, y))
        for q, col in ((mb, borde), (m, c)):
            if col is None:
                continue
            if sesgo:
                k = sesgo * h
                q = q.transform((w + int(abs(k)), h), Image.AFFINE, (1, sesgo, -k if sesgo > 0 else 0, 0, 1, 0), Image.BICUBIC)
            q = q.resize(tam, Image.LANCZOS)
            r = giro + (self.gira if gira is None else gira)
            if r:
                q = q.rotate(r, expand=True, resample=Image.BICUBIC)
            o = (round(px - q.width / 2), round(py - q.height / 2))
            self.im.paste(rgb(col), (o[0], o[1], o[0] + q.width, o[1] + q.height), q)
            self.ac.paste(ac, (o[0], o[1], o[0] + q.width, o[1] + q.height), q)


class Hoja:
    def __init__(self):
        k = 1024 / 4.3
        self.der = Zona(0, 0, 1024, 280, lambda f, y: ((f + 2.15) * k, (1.55 - y) * 200), k, 200)
        self.izq = Zona(0, 280, 1024, 280, lambda f, y: ((2.15 - f) * k, (1.55 - y) * 200), k, 200)
        # Arriba: (hacia adelante, hacia la derecha). La letra se lee parado delante del auto.
        self.arriba = Zona(0, 560, 640, 424, lambda f, x: ((f + 2.15) / 4.3 * 640, (x + 1) * 212), 212, 640 / 4.3, 90)
        self.cola = Zona(640, 560, 384, 232, lambda x, y: ((x + 1) * 192, (1.25 - y) / 1.1 * 232), 192, 232 / 1.1)
        self.frente = Zona(640, 792, 384, 232, lambda x, y: ((1 - x) * 192, (1.25 - y) / 1.1 * 232), 192, 232 / 1.1)
        # El alerón: 2 metros de largo por 20 centímetros.
        self.aleron = Zona(0, 984, 480, 40, lambda x, y: ((x + 1) * 240, (.1 - y) * 200), 240, 200)
        self.sueltos = Zona(480, 984, 160, 40, lambda i, j: (i * 20, j * 20), 20, 20)

    @property
    def lados(self):
        return (self.der, self.izq)

    def colores(self, *cs):
        for i, c in enumerate(cs):
            c, ac = c if isinstance(c, tuple) else (c, ESMALTE)
            self.sueltos.caja(i, 0, i + 1, 2, c, ac)

    def guardar(self, nombre):
        im = Image.new('RGBA', (1024, 1024))
        for z in (self.der, self.izq, self.arriba, self.cola, self.frente, self.aleron, self.sueltos):
            q = z.im.resize((z.w, z.h), Image.LANCZOS).convert('RGBA')
            q.putalpha(z.ac.resize((z.w, z.h), Image.BOX))
            im.paste(q, z.donde)
        im.save(os.path.join(RAIZ, f'auto_{nombre}.webp'), quality=92, alpha_quality=100, method=6)
        return im


NEGRO, HULE, CRISTAL = 0x0c0d10, 0x08090b, 0x10161b


def ventana(z, pts, c=CRISTAL, borde=.022):
    """Un vidrio con su empaque."""
    q = curva(pts, 1, True)
    z.poli(q, c, VIDRIO)
    z.linea(q + q[:2], HULE, borde, MATE)


def rejilla(z, pts, paso=.035, c=0x24262b):
    """Un hueco con su malla."""
    z.poli(pts, 0x050506, MATE)
    m = Image.new('L', z.im.size)
    ImageDraw.Draw(m).polygon([z.p(p) for p in pts], fill=255)
    r = Image.new('L', z.im.size)
    d, k = ImageDraw.Draw(r), paso * z.ex * S
    for i in range(int((z.im.width + z.im.height) / k) + 1):
        d.line((i * k, 0, i * k - z.im.height, z.im.height), fill=255, width=S)
        d.line((i * k - z.im.height, 0, i * k, z.im.height), fill=255, width=S)
    z.im.paste(rgb(c), (0, 0), Image.composite(r, Image.new('L', z.im.size), m))


def faro(z, pts, focos, fondo=0x9aa4ae):
    """Un faro: el borde negro, el espejo de adentro y sus focos redondos."""
    q = curva(pts, 6, True)
    z.poli(q, fondo, ESMALTE)
    for x, y, r in focos:
        z.ovalo(x, y, r * 1.18, r * 1.18, 0x3c4248)
        z.ovalo(x, y, r, r, 0xe9eef4)
        z.ovalo(x, y, r * .62, r * .62, 0xa8b4c0)
        z.ovalo(x - r * .2, y + r * .25, r * .26, r * .26, 0xffffff)
    z.linea(q + q[:2], HULE, .016)


def faro_lado(z, y0, y1, hasta, c):
    """Lo que el faro da la vuelta por el costado, en punta."""
    q = [(2.15, y0), (2.0, y0 + .005), (hasta + .06, y1 - .045), (hasta, y1 + .012), (hasta + .10, y1 + .015), (2.0, y1), (2.15, y1 - .01)]
    z.poli(q, c)
    z.linea(q, HULE, .016)


def puertas(z, cortes, cintura, abajo=.30):
    for a, b in cortes:
        z.linea([(a, abajo), (b, cintura)], 0x07080a, .010)


def manija(z, f, y, c=NEGRO):
    z.ovalo(f, y, .062, .024, 0x07080a)
    z.caja(f - .05, y - .008, f + .05, y + .012, c)


def numero(z, f, y, n, arriba='RALLY', c=0x0c0c0e, alto=.40, ancho=.34):
    z.caja(f - ancho / 2 - .008, y - alto / 2 - .008, f + ancho / 2 + .008, y + alto / 2 + .008, 0x15161a)
    z.caja(f - ancho / 2, y - alto / 2, f + ancho / 2, y + alto / 2, 0xf6f5ef)
    z.caja(f - ancho / 2, y + alto / 2 - .085, f + ancho / 2, y + alto / 2, 0x15161a)
    z.texto(arriba, f, y + alto / 2 - .042, .045, 0xffffff)
    z.texto(n, f, y - .045, alto * .52, c, GRUESA)


def capo(z, f0, f1, x0, x1):
    """La línea del capó: de [f0] (el vidrio) a [f1] (la nariz)."""
    for s in (-1, 1):
        z.linea([(f0, s * x0), (f1, s * x1)], 0x07080a, .011)


def seguros(z, f, x):
    for s in (-1, 1):
        z.ovalo(f, s * x, .032, .024, 0x1a1c20)
        z.ovalo(f, s * x, .018, .013, 0xc8ccd2)


def chucho():
    h = Hoja()
    rojo, naranja, azul, crema, vino = 0xd8141c, 0xff9a1c, 0x14245c, 0xffc24a, 0x8c0a18
    h.colores(rojo, azul, naranja, (NEGRO, MATE), (0x1a1c22, ESMALTE), 0xf4f4f0, crema, vino)
    for z in h.lados:
        z.fondo(rojo)
        # El rayo naranja sobre azul, que se abre hacia atrás.
        z.poli([(1.02, .15), (.80, .56), (.60, .50), (.30, .86), (.02, .74), (-.42, .99), (-2.15, 1.08), (-2.15, .15)], azul)
        z.poli([(.62, .15), (.52, .40), (.36, .36), (.10, .70), (-.12, .58), (-.52, .93), (-1.30, .93), (-1.72, .60), (-1.10, .15)], vino)
        z.poli([(.52, .15), (.44, .34), (.28, .30), (.06, .64), (-.14, .51), (-.54, .88), (-1.32, .88), (-1.70, .58), (-1.05, .15)], naranja)
        z.poli([(.30, .15), (.18, .32), (.06, .28), (-.10, .48), (-.26, .40), (-.62, .70), (-1.0, .60), (-.86, .15)], crema)
        # El punteado que se va perdiendo.
        for i in range(22):
            for j in range(12):
                f, y, r = -.62 - i * .05 - (j % 2) * .025, .24 + j * .052, .019 * (1 - i / 24)
                if y < .84 - i * .012:
                    z.ovalo(f, y, r, r * 1.05, vino)
        z.poli([(-1.45, .15), (-1.62, .62), (-1.86, 1.02), (-2.15, 1.05), (-2.15, .15)], rojo)
        z.poli([(2.15, .15), (2.15, .30), (1.70, .33), (1.60, .15)], azul)
        z.caja(-1.0, .15, 1.0, .285, 0x15161a, MATE)
        # Los vidrios, y el 77 en el de atrás.
        ventana(z, [(.66, .99), (.14, 1.31), (-.36, 1.335), (-.36, .985)])
        ventana(z, [(-.44, .985), (-.44, 1.33), (-.80, 1.27), (-1.30, 1.06), (-1.26, 1.0)], 0x16181c)
        z.texto('77', -.72, 1.12, .155, naranja, IMPACTO, 0x101014, .012, ac=VIDRIO)
        z.linea([(1.0, .90), (-1.9, .945)], vino, .008)
        puertas(z, [(.74, .80), (-.50, -.42)], .95)
        manija(z, -.36, .86)
        numero(z, .28, .60, '77', 'RALLY PRO')
        z.texto('APEX', .78, .80, .048, 0xffffff, ITALICA)
        z.texto('FUEL', .78, .735, .048, 0xffffff, ITALICA)
        z.texto('EL CHUCHO', -1.30, .945, .098, crema, IMPACTO, vino, .018, ancho=.96)
        z.poli([(-.54, .62), (-.70, .68), (-.67, .46), (-.57, .43)], 0x08090b, MATE)
        # Lo que el faro y la luz de atrás dan la vuelta.
        faro_lado(z, .665, .80, 1.84, 0x9aa4ae)
        z.poli([(-2.15, .80), (-2.15, .93), (-1.93, .92), (-1.96, .82)], 0xb00a10)
    z = h.arriba
    z.fondo(rojo)
    # El capó azul con sus franjas, que siguen por el techo.
    z.poli([(.92, -.72), (1.62, -.60), (2.0, -.52), (2.0, .52), (1.62, .60), (.92, .72)], azul)
    for a, b in ((.90, 2.15), (-.98, .14), (-2.15, -1.6)):
        for x0, x1, c in ((-.30, .30, naranja), (-.335, -.312, vino), (.312, .335, vino), (-.045, .045, vino), (-.20, -.185, crema), (.185, .20, crema)):
            z.caja(a, x0, b, x1, c)
    capo(z, .95, 1.98, .73, .54)
    seguros(z, 1.75, .44)
    for s in (-1, 1):
        rejilla(z, [(1.02, s * .42), (1.02, s * .62), (1.24, s * .58), (1.24, s * .42)], .03)
    # Los ojos: el parabrisas entero, con el párpado rojo.
    ojo = [(.965, -.665), (.965, .665), (.60, .635), (.17, .575), (.17, -.575), (.60, -.635)]
    z.poli(ojo, 0xf2f6fa, VIDRIO)
    for s in (-1, 1):
        x = s * .27
        z.ovalo(.655, x, .150, .150, 0x0c3c66, VIDRIO)
        z.ovalo(.655, x, .132, .132, 0x2f9fd8, VIDRIO)
        z.ovalo(.66, x, .095, .095, 0x1c74ae, VIDRIO)
        z.ovalo(.665, x, .066, .066, 0x05070a, VIDRIO)
        z.ovalo(.60, x - .055, .034, .034, 0xffffff, VIDRIO)
    parpado = [(.15, -.60), (.60, -.66), (.55, -.42), (.47, -.24), (.50, -.10), (.545, 0), (.50, .10), (.47, .24), (.55, .42), (.60, .66), (.15, .60)]
    z.poli(parpado, rojo)
    z.linea(parpado[1:-1], vino, .022)
    z.linea(ojo + ojo[:2], HULE, .024, MATE)
    ventana(z, [(-1.02, -.53), (-1.02, .53), (-1.62, .60), (-1.62, -.60)])
    z = h.frente
    z.fondo(rojo)
    z.poli([(-1, .15), (1, .15), (1, .34), (.62, .27), (-.62, .27), (-1, .34)], azul)
    for x0, x1, c in ((-.30, .30, naranja), (-.335, -.312, vino), (.312, .335, vino), (-.045, .045, vino)):
        z.caja(x0, .15, x1, .27, c)
        z.caja(x0, .74, x1, 1.25, c)
    z.poli([(-.52, .80), (.52, .80), (.44, .70), (-.44, .70)], 0x08090b, MATE)
    rejilla(z, [(-.50, .79), (.50, .79), (.43, .71), (-.43, .71)], .03)
    # La sonrisa.
    boca = curva([(-.53, .635), (-.28, .575), (0, .56), (.28, .575), (.53, .635), (.45, .47), (.25, .355), (0, .33), (-.25, .355), (-.45, .47)], 8, True)
    z.poli(boca, 0x2a0408)
    z.poli(curva([(-.46, .602), (-.25, .555), (0, .54), (.25, .555), (.46, .602), (.38, .50), (.20, .455), (0, .445), (-.20, .455), (-.38, .50)], 8, True), 0xfbfbf6)
    z.poli(curva([(-.26, .39), (0, .415), (.26, .39), (.14, .355), (0, .35), (-.14, .355)], 8, True), 0xe0505a)
    z.linea(boca + boca[:2], vino, .020)
    for s in (-1, 1):
        faro(z, [(s * .56, .67), (s * .62, .76), (s * .98, .85), (s * .98, .70), (s * .80, .635)], [(s * .74, .725, .052), (s * .89, .765, .042)])
        rejilla(z, [(s * .60, .53), (s * .80, .55), (s * .79, .35), (s * .64, .33)], .035)
        z.texto('EL CHUCHO', s * .685, .592, .040, crema, IMPACTO, vino, .007, ancho=.25)
    z = h.cola
    z.fondo(rojo)
    z.poli([(-1, .15), (1, .15), (1, .42), (.6, .36), (-.6, .36), (-1, .42)], azul)
    for x0, x1, c in ((-.30, .30, naranja), (-.335, -.312, vino), (.312, .335, vino)):
        z.caja(x0, .86, x1, 1.25, c)
    z.linea([(-.78, .55), (-.72, .945), (.72, .945), (.78, .55)], 0x07080a, .011)
    z.caja(-.37, .575, .37, .80, 0x101115, MATE)
    for s in (-1, 1):
        z.poli(curva([(s * .50, .80), (s * .50, .90), (s * .97, .95), (s * .97, .80), (s * .72, .78)], 5, True), 0x7a060c)
        z.ovalo(s * .60, .85, .035, .035, 0xf0e8e0)
        rejilla(z, [(s * .60, .52), (s * .80, .54), (s * .79, .38), (s * .62, .36)], .035)
    z.texto('EL CHUCHO', 0, .465, .105, crema, IMPACTO, vino, .018, ancho=.80)
    h.aleron.fondo(0x15161a)
    h.aleron.texto('EL CHUCHO', 0, 0, .085, crema, IMPACTO, ancho=.72)
    h.aleron.texto('77', -.78, 0, .10, naranja, IMPACTO)
    h.aleron.texto('77', .78, 0, .10, naranja, IMPACTO)
    return h


def estrella(z, f, y, r, c):
    z.poli([(f + (r if k % 2 == 0 else r * .26) * math.cos(k * math.pi / 4 + math.pi / 2) * (.72 if k % 4 else 1), y + (r if k % 2 == 0 else r * .26) * math.sin(k * math.pi / 4 + math.pi / 2)) for k in range(8)], c)


def pleyades(z, f, y, k, c):
    """El racimo de seis estrellas. (f crece hacia adelante: en cada costado mira distinto.)"""
    estrella(z, f - .15 * k, y + .05 * k, .105 * k, c)
    for a, b in ((.05, .10), (.17, .02), (.02, -.05), (.14, -.12), (-.06, -.14)):
        estrella(z, f + a * k, y + b * k, .062 * k, c)


def impreza():
    h = Hoja()
    azul, lima, noche, blanco, oro = 0x0c36b4, 0xd9f01e, 0x081c5e, 0xf4f6f8, 0xc89a3a
    h.colores(azul, noche, lima, (NEGRO, MATE), oro, blanco, 0xb00a10, 0x0a2a90)
    for z in h.lados:
        z.fondo(azul)
        # El remolino lima: dos cuernos que salen de adelante y se afinan hacia la cola.
        z.poli(curva([(.86, .30), (.93, .55), (.80, .84), (.55, .93), (.10, .955)], 8) + curva([(-.62, .955), (-.15, .80), (.05, .56), (-.10, .30)], 8), lima)
        z.poli(curva([(.12, .30), (.32, .48), (.30, .70), (.02, .84)], 8) + curva([(-.45, .88), (-.32, .62), (-.36, .30)], 8), noche)
        for y, a, b, g in ((.885, -.52, -1.78, .055), (.785, -.48, -1.62, .048), (.690, -.46, -1.12, .040)):
            z.poli(curva([(a, y - g), (a - .3, y + .01), (b, y + .10)], 8) + curva([(b, y + .10), (a - .25, y + .055), (a + .12, y + g * .4)], 8), lima)
        pleyades(z, -.11, .60, 1.25, lima)
        z.caja(-1.0, .15, 1.0, .27, noche)
        # Cuatro puertas, con sus vidrios.
        ventana(z, [(.72, 1.005), (.20, 1.335), (-.16, 1.355), (-.16, .995)])
        ventana(z, [(-.24, .995), (-.24, 1.355), (-.62, 1.325), (-.86, 1.20), (-.86, .995)])
        ventana(z, [(-.92, 1.0), (-.92, 1.165), (-1.20, 1.02)], borde=.016)
        z.linea([(1.0, .935), (-2.0, .955)], noche, .008)
        puertas(z, [(.80, .86), (-.20, -.20), (-.80, -.92)], .97)
        manija(z, -.08, .885, azul)
        manija(z, -.82, .895, azul)
        numero(z, .60, .62, '7')
        z.texto('SUBARU', -.42, .345, .062, lima, ITALICA)
        z.texto('STI', 1.05, .845, .055, blanco, ITALICA)
        z.texto('STI', -1.71, .735, .060, blanco, ITALICA)
        z.texto('PIRELLI', -1.935, .50, .036, lima, NEGRITA, ancho=.20)
        z.texto('PIRELLI', 1.935, .42, .034, lima, NEGRITA, ancho=.19)
        faro_lado(z, .635, .81, 1.86, 0x9aa4ae)
        z.poli(curva([(-2.15, .68), (-2.15, .93), (-1.86, .92), (-1.80, .80), (-1.94, .69)], 5, True), 0xb40c12)
        z.poli([(-2.15, .75), (-2.15, .81), (-1.86, .80), (-1.88, .75)], 0xf0c8b0)
    z = h.arriba
    z.fondo(azul)
    capo(z, .98, 1.97, .74, .60)
    seguros(z, 1.80, .46)
    z.linea([(1.955, -.60), (1.955, .60)], 0x07080a, .011)
    z.texto('SUBARU', 1.70, 0, .075, lima, NEGRITA, ancho=.62)
    z.texto('WORLD RALLY TEAM', 1.83, 0, .042, lima, NEGRITA, ancho=.62)
    for s in (-1, 1):
        rejilla(z, [(1.12, s * .44), (1.12, s * .62), (1.34, s * .60), (1.34, s * .46)], .03)
    pb = [(.985, -.675), (.985, .675), (.60, .64), (.22, .585), (.22, -.585), (.60, -.64)]
    ventana(z, pb)
    z.poli([(.335, -.60), (.335, .60), (.215, .585), (.215, -.585)], noche, VIDRIO)
    z.texto('SUBARU', .278, 0, .066, blanco, NEGRITA, ancho=.66, ac=VIDRIO)
    ventana(z, [(-.88, -.545), (-.88, .545), (-1.38, .62), (-1.38, -.62)])
    z.linea([(-1.50, -.70), (-1.50, .70)], 0x07080a, .011)
    pleyades(z, -.35, 0, 1.5, lima)
    z = h.frente
    z.fondo(azul)
    z.poli([(-.42, .76), (.42, .76), (.36, .645), (-.36, .645)], 0xb8bec6)
    rejilla(z, [(-.395, .745), (.395, .745), (.345, .66), (-.345, .66)], .028)
    z.ovalo(0, .703, .062, .032, 0x1a3a9c)
    z.linea([(-.06, .703), (.06, .703)], 0xd0d6de, .006)
    rejilla(z, [(-.46, .56), (.46, .56), (.40, .34), (-.40, .34)], .034)
    z.texto('SUBARU', 0, .605, .040, blanco, NEGRITA, ancho=.36)
    for s in (-1, 1):
        faro(z, [(s * .47, .665), (s * .50, .775), (s * .74, .83), (s * .97, .80), (s * .98, .67), (s * .78, .625)], [(s * .63, .722, .058), (s * .82, .728, .060)])
        z.ovalo(s * .73, .455, .135, .110, 0x0a0b0e, MATE)
        z.ovalo(s * .73, .455, .098, .092, lima)
        z.ovalo(s * .73, .455, .084, .078, 0xdfe6ec)
        z.texto('STI', s * .50, .285, .042, blanco, ITALICA)
        z.texto('PIRELLI', s * .70, .285, .034, lima, NEGRITA, ancho=.20)
    z.caja(-1, .15, 1, .215, noche)
    z = h.cola
    z.fondo(azul)
    z.linea([(-.66, .60), (-.62, .985), (.62, .985), (.66, .60)], 0x07080a, .011)
    z.linea([(-1, .565), (1, .565)], 0x07080a, .010)
    # El remolino de la tapa, a la derecha, y el nombre.
    z.poli(curva([(.08, .72), (.12, .86), (.30, .93), (.56, .945)], 8) + curva([(.56, .945), (.32, .885), (.24, .80), (.30, .70)], 8), lima)
    for k in range(3):
        z.poli([(.30, .80 - k * .035), (.54, .895 - k * .045), (.54, .875 - k * .045), (.31, .775 - k * .035)], lima)
    z.texto('SUBARU', -.33, .885, .065, lima, NEGRITA, ancho=.46)
    z.texto('STI', -.33, .795, .045, blanco, ITALICA)
    z.caja(-.36, .60, .36, .755, noche)
    for s in (-1, 1):
        z.poli(curva([(s * .66, .67), (s * .65, .90), (s * .80, .945), (s * .98, .93), (s * .99, .68), (s * .82, .645)], 6, True), 0xb40c12)
        z.poli([(s * .67, .755), (s * .98, .755), (s * .98, .815), (s * .67, .815)], 0xf2cdb8)
        z.linea([(s * .67, .855), (s * .98, .855)], 0x7a060a, .008)
        z.texto('PIRELLI', s * .60, .505, .050, lima, NEGRITA, ancho=.34)
        z.poli([(s * .30, .15), (s * .64, .15), (s * .60, .36), (s * .32, .36)], 0x0a0b0e, MATE)
    z.texto('WORLD RALLY TEAM', 0, .425, .036, lima, NEGRITA, ancho=.50)
    h.aleron.fondo(azul)
    h.aleron.texto('SUBARU', 0, 0, .085, blanco, NEGRITA, ancho=.70)
    h.aleron.texto('STI', -.76, 0, .075, lima, ITALICA)
    h.aleron.texto('STI', .76, 0, .075, lima, ITALICA)
    return h


def galones(z, x, y, k, c, borde=None):
    """Los dos galones."""
    for d in (0, .055):
        for g, q in (((.012 * k, borde),) if borde is not None else ()) + ((0, c),):
            z.poli([(x, y + (.055 + d) * k + g), (x + .10 * k + g, y + (-.012 + d) * k - g), (x + .10 * k + g, y + (-.045 + d) * k - g), (x, y + (.018 + d) * k - g), (x - .10 * k - g, y + (-.045 + d) * k - g), (x - .10 * k - g, y + (-.012 + d) * k - g)], q)


def citroen():
    h = Hoja()
    rojo, gris, blanco, lima, claro = 0xd3121e, 0x34373d, 0xf2f3f4, 0xb6e020, 0x9da2a9
    h.colores(rojo, gris, blanco, (NEGRO, MATE), (0x1a1c22, ESMALTE), lima, 0xb00a10, claro)
    for z in h.lados:
        z.fondo(rojo)
        # El gris sube desde atrás y se deshace en cuadritos.
        z.poli([(.95, .15), (.86, .36), (.30, .40), (-.30, .52), (-.72, .80), (-1.10, 1.02), (-2.15, 1.10), (-2.15, .15)], gris)
        for i in range(15):
            for j in range(9):
                f, y, r = .30 - i * .068, .43 + j * .052 + i * .024, .021 * (1 - j / 10)
                if y < .93:
                    z.poli([(f - r, y - r), (f + r * .6, y - r), (f + r, y + r), (f - r * .6, y + r)], gris)
        z.poli([(1.62, .15), (1.78, .52), (2.15, .60), (2.15, .15)], gris)
        z.linea([(-.68, .775), (-1.12, 1.0), (-2.15, 1.078)], lima, .018)
        z.caja(-1.0, .15, 1.0, .275, 0x15161a, MATE)
        z.poli([(.80, 1.50), (.16, 1.38), (-1.75, 1.36), (-2.15, 1.30), (-2.15, 1.55), (.80, 1.55)], blanco)
        ventana(z, [(.80, 1.045), (.24, 1.375), (-.20, 1.405), (-.20, 1.045)])
        ventana(z, [(-.28, 1.045), (-.28, 1.405), (-1.0, 1.38), (-1.04, 1.06)])
        ventana(z, [(-1.12, 1.075), (-1.09, 1.365), (-1.42, 1.33), (-1.56, 1.14)], borde=.018)
        puertas(z, [(.84, .90), (-.24, -.24), (-.88, -1.07)], 1.02)
        manija(z, -.12, .945, rojo)
        z.texto('C3 WRC', .46, .865, .080, blanco, GRUESA, ancho=.46)
        numero(z, .02, .62, '10', 'RALLY', alto=.34, ancho=.32)
        z.texto('CITROËN', -1.27, .975, .062, blanco, NEGRITA, ancho=.56)
        z.texto('RACING', 1.935, .48, .034, blanco, NEGRITA, ancho=.19)
        z.poli([(2.13, .82), (2.13, .865), (1.72, .885), (1.80, .845)], 0xe4ebf2)
        z.poli([(-2.15, .86), (-2.15, 1.02), (-1.90, 1.03), (-1.84, .90)], 0xa80a12)
    z = h.arriba
    z.fondo(rojo)
    # El techo blanco con su marco gris y lima, y el capó con la tabla C3 WRC.
    z.poli([(.20, -.66), (.20, .66), (-1.85, .72), (-1.85, -.72)], blanco)
    marco = curva([(.06, -.34), (.06, .34), (-.30, .40), (-1.25, .36), (-1.42, 0), (-1.25, -.36), (-.30, -.40)], 6, True)
    z.linea(marco + marco[:2], gris, .055)
    m2 = curva([(.02, -.29), (.02, .29), (-.30, .345), (-1.22, .31), (-1.36, 0), (-1.22, -.31), (-.30, -.345)], 6, True)
    z.linea(m2 + m2[:2], lima, .012)
    capo(z, 1.05, 1.97, .74, .60)
    seguros(z, 1.84, .40)
    for s in (-1, 1):
        rejilla(z, [(1.20, s * .46), (1.20, s * .64), (1.46, s * .60), (1.46, s * .48)], .03)
        z.poli([(1.5, s * .74), (2.15, s * .62), (2.15, s * 1.0), (1.5, s * 1.0)], gris)
    z.poli([(1.30, -.36), (1.30, .36), (1.66, .30), (1.66, -.30)], gris)
    z.poli([(1.325, -.335), (1.325, .335), (1.635, .28), (1.635, -.28)], blanco)
    z.texto('C3', 1.44, 0, .115, rojo, GRUESA)
    z.texto('WRC', 1.575, 0, .048, gris, ITALICA)
    ventana(z, [(1.075, -.69), (1.075, .69), (.66, .655), (.24, .60), (.24, -.60), (.66, -.655)])
    z.poli([(.37, -.615), (.37, .615), (.235, .60), (.235, -.60)], gris, VIDRIO)
    z.texto('CITROËN', .305, 0, .068, blanco, NEGRITA, ancho=.80, ac=VIDRIO)
    ventana(z, [(-1.62, -.56), (-1.62, .56), (-1.93, .62), (-1.93, -.62)])
    z = h.frente
    z.fondo(rojo)
    z.poli([(-1, .15), (1, .15), (1, .60), (.66, .62), (.55, .36), (-.55, .36), (-.66, .62), (-1, .60)], gris)
    z.poli([(-1, .15), (1, .15), (.94, .235), (-.94, .235)], rojo)
    # La barra cromada con los galones, de faro a faro.
    for y in (.775, .825):
        z.linea([(-.98, y + .035), (-.42, y), (-.10, y), (0, y + .035), (.10, y), (.42, y), (.98, y + .035)], 0x0a0b0e, .030)
        z.linea([(-.98, y + .035), (-.42, y), (-.10, y), (0, y + .035), (.10, y), (.42, y), (.98, y + .035)], 0xdfe4ea, .017)
    galones(z, 0, .77, 1.0, 0xeef1f4, 0x0a0b0e)
    rej = curva([(-.40, .665), (.40, .665), (.455, .60), (.42, .42), (.34, .385), (-.34, .385), (-.42, .42), (-.455, .60)], 3, True)
    rejilla(z, rej, .036)
    z.linea(rej + rej[:2], lima, .016)
    z.texto('CITROËN', 0, .565, .062, blanco, NEGRITA, ancho=.56)
    z.texto('RACING', 0, .475, .036, blanco, NEGRITA, ancho=.34)
    for s in (-1, 1):
        z.poli([(s * .50, .775), (s * .50, .85), (s * .98, .895), (s * .98, .815)], 0x0a0b0e)
        for k in range(4):
            z.poli([(s * (.53 + k * .11), .795 + k * .010), (s * (.53 + k * .11), .835 + k * .010), (s * (.62 + k * .11), .843 + k * .010), (s * (.62 + k * .11), .803 + k * .010)], 0xf2f7fc)
        faro(z, [(s * .56, .60), (s * .58, .71), (s * .76, .745), (s * .93, .72), (s * .93, .60), (s * .74, .565)], [(s * .67, .652, .050), (s * .82, .658, .050)], 0x24272c)
        z.ovalo(s * .76, .43, .105, .075, 0x0a0b0e, MATE)
        z.linea([(s * .62, .33), (s * .92, .35)], lima, .014)
    z.texto('C3 WRC', 0, .285, .052, blanco, NEGRITA)
    z = h.cola
    z.fondo(gris)
    z.poli([(-.74, .60), (-.72, 1.25), (.72, 1.25), (.74, .60)], rojo)
    z.linea([(-.78, .55), (-.74, 1.25), (.74, 1.25), (.78, .55)], 0x07080a, .011)
    z.caja(-.37, .56, .37, .79, gris)
    galones(z, 0, .905, .85, 0xeef1f4)
    z.texto('CITROËN', -.40, .828, .044, blanco, NEGRITA, ancho=.32)
    z.texto('C3 WRC', .40, .828, .044, blanco, NEGRITA, ancho=.28)
    for s in (-1, 1):
        luz = curva([(s * .58, .87), (s * .60, 1.0), (s * .97, 1.04), (s * .98, .87), (s * .80, .845)], 5, True)
        z.poli(luz, 0x8c080e)
        z.linea(luz + luz[:2], HULE, .014)
        z.ovalo(s * .88, .945, .046, .046, 0xe23038)
        z.linea([(s * .60, .50), (s * .95, .53)], lima, .014)
        rejilla(z, [(s * .66, .46), (s * .94, .48), (s * .90, .30), (s * .68, .28)], .035)
    z.texto('RACING', 0, .455, .050, blanco, NEGRITA, ancho=.40)
    h.aleron.fondo(gris)
    h.aleron.texto('CITROËN', 0, 0, .085, blanco, NEGRITA, ancho=.86)
    for s in (-1, 1):
        h.aleron.caja(s * .97, -.1, s * .90, .1, lima)
    return h


def diamantes(z, x, y, k, c, giro=0):
    """Los tres diamantes."""
    for a in (90, 210, 330):
        t = math.radians(a + giro)
        u, v = (math.cos(t), math.sin(t)), (-math.sin(t), math.cos(t))
        z.poli([(x + k * (u[0] * p + v[0] * q), y + k * (u[1] * p + v[1] * q)) for p, q in ((0, 0), (.5, .29), (1, 0), (.5, -.29))], c)


def lancer():
    h = Hoja()
    blanco, rojo, negro, plata, humo = 0xf1f2f3, 0xd80f1a, 0x15161b, 0xaeb4bc, 0x5c626b
    h.colores(blanco, rojo, negro, (NEGRO, MATE), plata, 0xf4f4f0, 0xb00a10, humo)
    for z in h.lados:
        z.fondo(blanco)
        # Tres cuñas que nacen en la nariz y se abren hacia la cola: roja, plata y negra.
        z.poli([(2.15, .15), (2.15, .56), (1.72, .60), (.95, .52), (.15, .60), (-.92, .97), (-2.15, 1.10), (-2.15, .15)], rojo)
        z.poli([(.98, .15), (.90, .36), (.10, .42), (-.70, .66), (-1.02, .86), (-1.72, .92), (-2.15, .80), (-2.15, .15)], negro)
        z.poli([(.92, .385), (.12, .452), (-.70, .705), (-1.0, .905), (-1.02, .87), (-.70, .665), (.10, .422), (.92, .355)], plata)
        z.linea([(1.72, .632), (.95, .552), (.15, .632), (-.92, 1.0)], rojo, .014)
        z.caja(-1.0, .15, 1.0, .275, negro, MATE)
        ventana(z, [(.68, 1.005), (.24, 1.345), (-.18, 1.37), (-.18, .995)])
        ventana(z, [(-.26, .995), (-.26, 1.37), (-.72, 1.345), (-.94, 1.20), (-.94, .995)])
        ventana(z, [(-1.0, 1.0), (-1.0, 1.15), (-1.22, 1.015)], borde=.016)
        z.linea([(1.0, .945), (-2.0, .965)], 0x9a9ea4, .008)
        puertas(z, [(.78, .84), (-.22, -.22), (-.82, -1.0)], .975)
        manija(z, -.10, .895, 0xd8dade)
        manija(z, -.88, .905, 0xd8dade)
        numero(z, .36, .70, '1', alto=.38, ancho=.34)
        z.texto('RALLIART', -.36, .455, .084, blanco, ITALICA, ancho=.58)
        z.texto('LANCER', .70, .885, .050, rojo, ITALICA)
        z.texto('EVOLUTION', .71, .825, .028, negro, ITALICA, ancho=.24)
        diamantes(z, -1.80, .73, .070, rojo)
        z.texto('MITSUBISHI', -1.935, .52, .030, blanco, NEGRITA, ancho=.21)
        faro_lado(z, .66, .82, 1.80, 0x30343a)
        z.poli([(-2.15, .74), (-2.15, .93), (-1.84, .955), (-1.92, .76)], 0xb40c12)
    z = h.arriba
    z.fondo(blanco)
    # Las mismas cuñas en el capó, y dos franjas en el techo y la tapa.
    for s in (-1, 1):
        z.poli([(2.15, s * .10), (2.15, s * .52), (.98, s * .74), (.98, s * .50)], rojo)
        z.poli([(2.15, s * .54), (2.15, s * .60), (.98, s * .80), (.98, s * .765)], negro)
        for a, b in ((-.92, .20), (-2.15, -1.45)):
            z.caja(a, s * .16, b, s * .36, rojo)
            z.caja(a, s * .385, b, s * .41, negro)
        rejilla(z, [(1.10, s * .20), (1.10, s * .44), (1.36, s * .42), (1.36, s * .20)], .03)
    z.poli([(1.42, -.28), (1.42, .28), (1.60, .24), (1.60, -.24)], 0x08090b, MATE)
    diamantes(z, 1.79, 0, .070, rojo, 90)
    capo(z, .98, 1.97, .76, .62)
    seguros(z, 1.84, .50)
    z.linea([(1.955, -.62), (1.955, .62)], 0x07080a, .011)
    ventana(z, [(.965, -.695), (.965, .695), (.60, .665), (.26, .61), (.26, -.61), (.60, -.665)])
    z.poli([(.375, -.625), (.375, .625), (.255, .61), (.255, -.61)], rojo, VIDRIO)
    z.texto('MITSUBISHI', .318, 0, .062, blanco, NEGRITA, ancho=.84, ac=VIDRIO)
    ventana(z, [(-.96, -.57), (-.96, .57), (-1.40, .645), (-1.40, -.645)])
    z.linea([(-1.52, -.72), (-1.52, .72)], 0x07080a, .011)
    z.texto('1', -.36, 0, .20, negro, GRUESA)
    z = h.frente
    z.fondo(blanco)
    for s in (-1, 1):
        z.poli([(s * .30, .15), (s * 1.0, .15), (s * 1.0, .50), (s * .56, .60), (s * .46, .42)], rojo)
        z.poli([(s * .10, .80), (s * .52, .80), (s * .50, 1.25), (s * .10, 1.25)], rojo)
        faro(z, [(s * .43, .655), (s * .47, .755), (s * .72, .80), (s * .98, .85), (s * .98, .70), (s * .74, .635)], [(s * .60, .706, .050), (s * .77, .722, .054)], 0x30343a)
        z.ovalo(s * .75, .445, .120, .110, 0x0a0b0e, MATE)
        z.ovalo(s * .75, .445, .092, .086, 0xe8eef2)
        z.ovalo(s * .75, .445, .060, .056, 0xb4c0ca)
        z.texto('RALLIART', s * .655, .275, .042, blanco, ITALICA, ancho=.28)
    # La boca grande del intercooler y la parrilla partida por la nariz.
    rejilla(z, [(-.52, .575), (.52, .575), (.44, .27), (-.44, .27)], .034)
    z.linea([(-.52, .575), (.52, .575), (.44, .27), (-.44, .27), (-.52, .575)], negro, .016)
    for s in (-1, 1):
        rejilla(z, [(s * .07, .745), (s * .40, .745), (s * .37, .655), (s * .09, .655)], .028)
    diamantes(z, 0, .690, .052, rojo)
    z.caja(-.44, .60, .44, .632, blanco)
    z.caja(-1, .15, 1, .205, negro, MATE)
    z = h.cola
    z.fondo(blanco)
    z.poli([(-1, .15), (1, .15), (1, .60), (.74, .56), (-.74, .56), (-1, .60)], rojo)
    z.poli([(-1, .15), (1, .15), (1, .36), (.66, .40), (-.66, .40), (-1, .36)], negro)
    z.linea([(-.66, .61), (-.62, .995), (.62, .995), (.66, .61)], 0x07080a, .011)
    for s in (-1, 1):
        z.caja(s * .16, .99, s * .36, 1.25, rojo)
        luz = [(s * .52, .765), (s * .56, .925), (s * .98, .965), (s * .98, .74), (s * .74, .715)]
        z.poli(luz, 0xb40c12)
        z.poli([(s * .57, .80), (s * .58, .85), (s * .97, .865), (s * .97, .80)], 0xf2cdb8)
        z.linea(luz + luz[:2], HULE, .014)
        z.texto('RALLIART', s * .58, .475, .048, blanco, ITALICA, ancho=.38)
    diamantes(z, 0, .915, .050, rojo)
    z.texto('LANCER', -.33, .905, .044, negro, ITALICA, ancho=.28)
    z.texto('EVOLUTION', .33, .905, .034, negro, ITALICA, ancho=.30)
    z.caja(-.36, .60, .36, .82, 0xd9dcdf)
    h.aleron.fondo(rojo)
    h.aleron.texto('MITSUBISHI', 0, 0, .080, blanco, NEGRITA, ancho=.92)
    h.aleron.texto('RALLIART', -.76, 0, .046, blanco, ITALICA, ancho=.34)
    h.aleron.texto('RALLIART', .76, 0, .046, blanco, ITALICA, ancho=.34)
    return h


def toyota():
    h = Hoja()
    blanco, negro, rojo, humo = 0xf3f4f5, 0x111216, 0xdc1420, 0x5a5f67
    h.colores(blanco, negro, rojo, (NEGRO, MATE), (0x14151a, ESMALTE), 0xf4f4f0, 0xb00a10, humo)
    for z in h.lados:
        z.fondo(blanco)
        # El guardabarros de adelante negro, que entra en punta por la puerta y vuelve por abajo hasta la rueda de atrás.
        z.poli([(2.15, .15), (2.15, 1.10), (1.02, 1.10), (.86, .90), (.98, .62), (.60, .44), (-.40, .36), (-1.05, .42), (-1.05, .15)], negro)
        # Las cuñas rojas: la que cruza la puerta, la de abajo y la que sube por el pilar de atrás.
        z.poli([(.80, .90), (.92, .64), (.56, .475), (-.02, .43), (.34, .60), (.52, .90)], rojo)
        z.poli([(-.20, .15), (-.52, .335), (-1.05, .385), (-1.05, .15)], rojo)
        z.poli([(-.92, .52), (-1.30, .86), (-1.62, 1.12), (-1.40, 1.42), (-1.12, 1.44), (-1.30, 1.10), (-1.10, .86), (-.76, .52)], rojo)
        z.poli([(-1.72, .15), (-1.80, .60), (-1.96, .86), (-2.15, .90), (-2.15, .15)], negro)
        z.poli([(-1.66, .62), (-1.86, .92), (-2.15, .97), (-2.15, .90), (-1.94, .86), (-1.76, .58)], rojo)
        z.caja(-1.0, .15, 1.0, .265, 0x15161a, MATE)
        ventana(z, [(.77, 1.015), (.22, 1.345), (-.20, 1.375), (-.20, 1.015)])
        ventana(z, [(-.28, 1.015), (-.28, 1.375), (-.86, 1.35), (-1.12, 1.13), (-1.06, 1.03)])
        puertas(z, [(.82, .88), (-.24, -.24)], .99)
        manija(z, -.12, .925, negro)
        numero(z, .10, .69, '69', 'WRC', rojo, alto=.36, ancho=.32)
        z.texto('GR YARIS', -.56, .87, .066, negro, ITALICA, ancho=.44)
        z.texto('GAZOO RACING', -.49, .60, .046, negro, ITALICA, ancho=.42)
        z.texto('TOYOTA', .47, .345, .062, blanco, NEGRITA, ancho=.40)
        z.texto('GR', 1.93, .50, .070, blanco, ITALICA)
        z.texto('PIRELLI', -1.945, .45, .034, 0xffd21c, NEGRITA, ancho=.20)
        faro_lado(z, .665, .795, 1.76, 0x3a3e45)
        z.poli([(-2.15, .86), (-2.15, .965), (-1.86, .985), (-1.92, .90)], 0xb40c12)
    z = h.arriba
    z.fondo(blanco)
    # El capó: blanco al medio con su tabla roja, y negro hacia los guardabarros.
    for s in (-1, 1):
        z.poli([(2.15, s * .50), (1.60, s * .50), (1.04, s * .66), (1.04, s * 1.0), (2.15, s * 1.0)], negro)
        z.poli([(2.15, s * .40), (1.62, s * .42), (1.04, s * .585), (1.04, s * .66), (1.60, s * .50), (2.15, s * .50)], rojo)
        rejilla(z, [(1.12, s * .18), (1.12, s * .50), (1.36, s * .42), (1.36, s * .18)], .03)
        # Las dos bandas del techo, que se abren hacia el alerón.
        z.poli([(.20, s * .30), (.20, s * .44), (-1.60, s * .72), (-1.60, s * .46)], rojo)
        z.poli([(.20, s * .47), (.20, s * .50), (-1.60, s * .80), (-1.60, s * .75)], negro)
    z.poli([(1.46, -.40), (1.46, .40), (1.76, .36), (1.76, -.36)], rojo)
    z.texto('TOYOTA', 1.61, 0, .100, blanco, GRUESA, ancho=.60)
    z.texto('GAZOO RACING', 1.835, 0, .044, negro, ITALICA, ancho=.52)
    capo(z, 1.03, 1.97, .74, .58)
    seguros(z, 1.90, .42)
    z.texto('69', -.62, 0, .22, negro, GRUESA)
    ventana(z, [(1.045, -.685), (1.045, .685), (.62, .65), (.22, .595), (.22, -.595), (.62, -.65)])
    z.poli([(.355, -.61), (.355, .61), (.215, .595), (.215, -.595)], negro, VIDRIO)
    z.texto('GAZOO RACING', .288, 0, .062, blanco, ITALICA, ancho=.80, ac=VIDRIO)
    ventana(z, [(-1.58, -.56), (-1.58, .56), (-1.90, .62), (-1.90, -.62)])
    z = h.frente
    z.fondo(negro)
    # La punta del capó, blanca con sus filos rojos, baja hasta el escudo.
    z.poli([(-.50, 1.25), (.50, 1.25), (.42, .765), (.24, .70), (-.24, .70), (-.42, .765)], rojo)
    z.poli([(-.40, 1.25), (.40, 1.25), (.33, .785), (.20, .735), (-.20, .735), (-.33, .785)], blanco)
    # El escudo de los tres óvalos.
    z.ovalo(0, .765, .074, .046, 0x0a0b0e)
    for rx, ry, y in ((.066, .040, .765), (.022, .036, .765), (.042, .015, .782)):
        z.linea([(rx * math.cos(t * math.pi / 16), y + ry * math.sin(t * math.pi / 16)) for t in range(33)], 0xe6eaee, .009)
    # La boca ancha, que se abre hacia abajo.
    boca = [(-.40, .625), (.40, .625), (.60, .33), (.54, .255), (-.54, .255), (-.60, .33)]
    rejilla(z, boca, .036, 0x30333a)
    z.linea(boca + boca[:2], 0x2a2c32, .016)
    z.poli([(-.24, .52), (-.10, .52), (-.14, .42), (-.28, .42)], rojo)
    z.texto('GR', .06, .47, .088, blanco, ITALICA)
    for s in (-1, 1):
        faro(z, [(s * .44, .675), (s * .50, .735), (s * .74, .785), (s * .98, .83), (s * .98, .735), (s * .76, .665)], [(s * .67, .716, .040), (s * .84, .752, .040)], 0x2c3037)
        z.linea([(s * .50, .725), (s * .74, .775), (s * .97, .82)], 0xf2f7fc, .012)
        rejilla(z, [(s * .68, .58), (s * .92, .61), (s * .90, .38), (s * .74, .34)], .034)
        z.poli([(s * .64, .60), (s * .60, .60), (s * .72, .30), (s * .98, .30), (s * .98, .27), (s * .70, .26)], rojo)
    z.caja(-1, .15, 1, .195, rojo)
    z = h.cola
    z.fondo(blanco)
    z.poli([(-1, .15), (1, .15), (1, .60), (.72, .52), (-.72, .52), (-1, .60)], negro)
    for s in (-1, 1):
        z.poli([(s * .72, .52), (s * 1.0, .60), (s * 1.0, .665), (s * .70, .575)], rojo)
        z.poli([(s * .44, 1.25), (s * .66, 1.25), (s * .62, 1.0), (s * .50, 1.0)], rojo)
        rejilla(z, [(s * .66, .46), (s * .94, .50), (s * .90, .30), (s * .68, .27)], .035)
    z.linea([(-.74, .56), (-.70, 1.05), (.70, 1.05), (.74, .56)], 0x07080a, .011)
    # Las luces, unidas por una franja de lado a lado.
    z.poli([(-.60, .905), (.60, .905), (.60, .945), (-.60, .945)], 0x5c060a)
    for s in (-1, 1):
        luz = curva([(s * .56, .885), (s * .58, .965), (s * .97, .995), (s * .98, .86), (s * .78, .835)], 5, True)
        z.poli(luz, 0x8c080e)
        z.linea(luz + luz[:2], HULE, .014)
    z.texto('TOYOTA', 0, .985, .052, negro, NEGRITA, ancho=.36)
    z.texto('GR', -.50, .72, .075, rojo, ITALICA)
    z.texto('YARIS', .52, .72, .050, negro, ITALICA, ancho=.24)
    z.caja(-.36, .58, .36, .81, negro)
    z.texto('GAZOO RACING', 0, .43, .048, blanco, ITALICA, ancho=.58)
    h.aleron.fondo(negro)
    h.aleron.texto('TOYOTA', 0, 0, .085, blanco, NEGRITA, ancho=.66)
    for s in (-1, 1):
        h.aleron.texto('GR', s * .72, 0, .085, rojo, ITALICA)
        h.aleron.caja(s * .97, -.1, s * .90, .1, rojo)
    return h


def concha(z, x, y, k, c=0xffc61a, borde=0xd8141c):
    """La concha amarilla con su filo rojo."""
    for q, col in ((k * 1.16, borde), (k, c)):
        z.poli([(x - q * .42, y - q * .72), (x + q * .42, y - q * .72), (x + q * .50, y - q * .45)] + [(x + q * math.cos(t * math.pi / 12), y - q * .10 + q * .92 * math.sin(t * math.pi / 12)) for t in range(13)] + [(x - q * .50, y - q * .45)], col)
    for a in (-60, -30, 0, 30, 60):
        r = math.radians(90 + a)
        z.linea([(x + k * .12 * math.cos(r), y - k * .5), (x + k * .80 * math.cos(r), y - k * .10 + k * .74 * math.sin(r))], borde, .007)


def hyundai():
    h = Hoja()
    acero, marino, rojo, claro = 0x8d9ab4, 0x141a2c, 0xe8252b, 0xb9c3d6
    h.colores(acero, marino, rojo, (NEGRO, MATE), (0x14161c, ESMALTE), 0xf4f4f0, 0xb00a10, claro)
    for z in h.lados:
        z.fondo(acero)
        # La punta oscura, y el filo rojo que baja del faro.
        z.poli([(2.15, .15), (2.15, .62), (1.88, .60), (1.70, .42), (1.62, .15)], marino)
        z.poli([(1.90, .62), (1.80, .62), (1.62, .40), (1.56, .15), (1.63, .15), (1.70, .40)], rojo)
        # Las bandas que cruzan el costado de atrás: rojas y marinas, inclinadas como la cola.
        z.poli([(-.62, .30), (-.98, .30), (-1.72, 1.45), (-1.34, 1.45)], rojo)
        z.poli([(-1.02, .30), (-1.14, .30), (-1.90, 1.45), (-1.78, 1.45)], marino)
        z.poli([(-1.60, .62), (-1.74, .62), (-2.15, 1.16), (-2.15, .98)], rojo)
        z.poli([(-1.78, .15), (-1.84, .56), (-2.15, .90), (-2.15, .15)], marino)
        # El filo marino que sube por el capó y el pilar.
        z.poli([(1.75, .87), (1.05, .935), (.55, .95), (.55, 1.0), (1.05, 1.02), (1.75, .95)], marino)
        z.poli([(1.10, .15), (.92, .36), (-1.05, .30), (-1.05, .15)], marino)
        z.linea([(.92, .375), (-.70, .325)], rojo, .020)
        # Dos puertas: el vidrio largo, y el de atrás en punta.
        ventana(z, [(.80, 1.035), (.26, 1.335), (-.30, 1.365), (-.34, 1.055)])
        ventana(z, [(-.42, 1.06), (-.38, 1.36), (-.84, 1.33), (-1.24, 1.15)])
        puertas(z, [(.86, .92), (-.38, -.36)], 1.03)
        manija(z, -.24, .945, marino)
        numero(z, .60, .70, '6', 'RALLY', marino, alto=.34, ancho=.30)
        z.texto('HYUNDAI', .10, .60, .054, marino, NEGRITA, ancho=.40)
        z.texto('MOTORSPORT', .10, .515, .046, rojo, NEGRITA, ancho=.46)
        z.texto('i20', -.02, .81, .125, marino, ITALICA)
        concha(z, .30, .82, .055)
        z.texto('N', 1.70, .74, .080, rojo, GRUESA)
        z.texto('MICHELIN', -1.95, .42, .032, 0xffd21c, NEGRITA, ancho=.21)
        faro_lado(z, .70, .82, 1.70, 0x2c3037)
        z.poli([(-2.15, .86), (-2.15, 1.0), (-1.84, 1.03), (-1.92, .88)], 0xb40c12)
    z = h.arriba
    z.fondo(acero)
    # El capó: dos rayos marinos que se abren hacia el vidrio, con su filo rojo; y el techo con las bandas del costado.
    for s in (-1, 1):
        z.poli([(2.15, s * .16), (2.15, s * .34), (1.08, s * .74), (1.08, s * .34)], marino)
        z.poli([(2.15, s * .36), (2.15, s * .41), (1.08, s * .82), (1.08, s * .76)], rojo)
        rejilla(z, [(1.14, s * .40), (1.14, s * .64), (1.40, s * .54), (1.40, s * .34)], .03)
        z.poli([(-1.0, 0), (-.62, s * .62), (-1.05, s * .66), (-1.42, 0)], rojo)
        z.poli([(-1.48, 0), (-1.11, s * .66), (-1.24, s * .67), (-1.60, 0)], marino)
    concha(z, 1.62, 0, .085)
    capo(z, 1.07, 1.97, .75, .60)
    seguros(z, 1.86, .46)
    z.texto('6', -.30, 0, .22, marino, GRUESA)
    ventana(z, [(1.085, -.69), (1.085, .69), (.68, .655), (.27, .60), (.27, -.60), (.68, -.655)])
    z.poli([(.415, -.62), (.415, .62), (.265, .60), (.265, -.60)], marino, VIDRIO)
    z.texto('HYUNDAI', .342, 0, .072, 0xffffff, NEGRITA, ancho=.74, ac=VIDRIO)
    # El vidrio de atrás, grande y claro, con las rayitas del desempañador.
    atras = [(-1.30, -.55), (-1.30, .55), (-1.92, .63), (-1.92, -.63)]
    ventana(z, atras, 0x2a3a48)
    for k in range(6):
        z.linea([(-1.40 - k * .085, -.50 - k * .012), (-1.40 - k * .085, .50 + k * .012)], 0x6f8290, .006, VIDRIO)
    z = h.frente
    z.fondo(acero)
    z.poli([(-1, .15), (1, .15), (1, .60), (.62, .66), (-.62, .66), (-1, .60)], marino)
    for s in (-1, 1):
        z.poli([(s * .10, 1.25), (s * .34, 1.25), (s * .30, .74), (s * .12, .74)], marino)
        z.poli([(s * .36, 1.25), (s * .42, 1.25), (s * .37, .74), (s * .32, .74)], rojo)
    # La parrilla en cascada: ancha arriba, angosta abajo, con su marco cromado y el i20.
    boca = [(-.50, .695), (.50, .695), (.545, .62), (.34, .275), (-.34, .275), (-.545, .62)]
    rejilla(z, boca, .036, 0x2c3036)
    z.linea(boca + boca[:2], 0xd6dce4, .024)
    z.texto('i20', 0, .475, .175, 0xffffff, GRUESA, ancho=.46)
    z.ovalo(0, .775, .082, .046, 0x0a0b0e)
    z.linea([(.074 * math.cos(t * math.pi / 16), .775 + .040 * math.sin(t * math.pi / 16)) for t in range(33)], 0xe6eaee, .009)
    z.texto('H', 0, .775, .046, 0xe6eaee, ITALICA)
    for s in (-1, 1):
        faro(z, [(s * .56, .70), (s * .60, .775), (s * .80, .835), (s * .98, .87), (s * .98, .745), (s * .80, .69)], [(s * .71, .752, .044), (s * .87, .785, .044)], 0x20242b)
        z.poli([(s * .56, .685), (s * .82, .675), (s * .98, .725), (s * .98, .695), (s * .82, .640), (s * .58, .655)], rojo)
        rejilla(z, [(s * .62, .56), (s * .92, .58), (s * .90, .36), (s * .56, .34)], .034)
        z.linea([(s * .50, .30), (s * .95, .33)], rojo, .020)
        z.texto('N', s * .76, .265, .050, rojo, GRUESA)
    z = h.cola
    z.fondo(acero)
    z.poli([(-1, .15), (1, .15), (1, .52), (.70, .46), (-.70, .46), (-1, .52)], marino)
    z.linea([(-1, .53), (-.70, .47), (.70, .47), (1, .53)], rojo, .022)
    z.linea([(-.76, .55), (-.72, 1.08), (.72, 1.08), (.76, .55)], 0x07080a, .011)
    for s in (-1, 1):
        # Las luces en ángulo, metidas hacia la tapa.
        luz = [(s * .52, .90), (s * .64, 1.005), (s * .98, 1.03), (s * .98, .84), (s * .80, .835), (s * .74, .89)]
        z.poli(luz, 0xa00a10)
        z.poli([(s * .62, .925), (s * .68, .965), (s * .97, .985), (s * .97, .945)], 0xf2a09a)
        z.linea(luz + luz[:2], HULE, .014)
        z.poli([(s * .42, .55), (s * .56, .55), (s * .70, .82), (s * .56, .82)], rojo)
        rejilla(z, [(s * .66, .40), (s * .94, .43), (s * .90, .27), (s * .68, .25)], .035)
    z.texto('HYUNDAI', 0, .955, .062, marino, NEGRITA, ancho=.46)
    z.texto('i20', -.84, .69, .080, marino, ITALICA)
    z.texto('N', .84, .69, .080, rojo, GRUESA)
    z.caja(-.36, .60, .36, .84, marino)
    z.texto('MOTORSPORT', 0, .375, .046, 0xffffff, NEGRITA, ancho=.50)
    h.aleron.fondo(marino)
    h.aleron.texto('HYUNDAI', 0, 0, .090, 0xffffff, NEGRITA, ancho=.74)
    for s in (-1, 1):
        h.aleron.poli([(s * .52, -.1), (s * .60, -.1), (s * .72, .1), (s * .64, .1)], rojo)
        h.aleron.poli([(s * .66, -.1), (s * 1.0, -.1), (s * 1.0, .1), (s * .78, .1)], acero)
    return h


def carbono(z, pts, celda=.028, a=0x08090b, b=0x25282d, filo=True):
    """Fibra de carbono: el tejido en diagonal, por dentro de [pts]."""
    ex, ey = (z.ey, z.ex) if z.gira else (z.ex, z.ey)
    cx, cy = celda * ex * S, celda * ey * S
    n, m = int(z.im.width / cx) + 2, int(z.im.height / cy) + 2
    t = Image.new('RGB', (n, m))
    t.putdata([rgb(b if (i + j) % 4 < 2 else a) for j in range(m) for i in range(n)])
    t = t.resize((round(n * cx), round(m * cy)), Image.NEAREST).crop((0, 0) + z.im.size)
    q = Image.new('L', z.im.size)
    ImageDraw.Draw(q).polygon([z.p(p) for p in pts], fill=255)
    z.im.paste(t, (0, 0), q)
    if filo:
        z.linea(list(pts) + list(pts[:2]), 0x000000, .008)


def bmw():
    """El policía: negro liso y brillante, carbono solo en detalles (abajo y en el alerón), vidrios negros, y sin una sola letra."""
    h = Hoja()
    negro, linea, vidrio = 0x0a0b0d, 0x23262c, 0x020203
    h.colores(negro, 0x121317, 0x1c1e23, (NEGRO, MATE), negro, 0x2a2d33, negro, 0x121317)
    for z in h.lados:
        z.fondo(negro)
        # De carbono, solo la franja de abajo.
        carbono(z, [(1.0, .15), (1.0, .36), (.70, .31), (-.62, .31), (-1.0, .40), (-1.0, .15)])
        # La branquia detrás de la rueda de adelante.
        z.poli([(.66, .80), (.52, .80), (.58, .52), (.64, .46)], 0x020203, MATE)
        for k in range(3):
            z.linea([(.64, .74 - k * .08), (.56, .72 - k * .08)], 0x33363d, .012)
        ventana(z, [(.75, .99), (.27, 1.29), (-.13, 1.325), (-.13, .985)], vidrio)
        ventana(z, [(-.21, .985), (-.21, 1.325), (-.62, 1.29), (-.86, 1.19), (-.86, 1.0)], vidrio)
        ventana(z, [(-.92, 1.01), (-.92, 1.155), (-1.24, 1.045)], vidrio, .016)
        # Las puertas y el filo del costado, apenas más claros: en negro sobre negro no se verían.
        for a, b in ((.80, .86), (-.17, -.17), (-.80, -.92)):
            z.linea([(a, .33), (b, .95)], linea, .009)
        z.linea([(1.0, .865), (.2, .845), (-1.0, .90), (-1.9, .945)], 0x1b1d22, .012)
        z.linea([(.60, .43), (-.55, .47)], 0x1b1d22, .012)
        for f in (-.06, -.76):
            z.ovalo(f, .895, .066, .024, 0x000000)
            z.caja(f - .055, .890, f + .055, .908, 0x2a2d33)
        faro_lado(z, .655, .745, 1.80, 0x101216)
    z = h.arriba
    z.fondo(negro)
    # Lisos el capó, el techo y el maletero: apenas sus nervios.
    for s in (-1, 1):
        z.linea([(1.06, s * .20), (1.98, s * .14)], 0x1b1d22, .012)
        z.linea([(-1.60, s * .66), (-2.10, s * .62)], linea, .010)
    for s in (-1, 1):
        rejilla(z, [(1.24, s * .28), (1.24, s * .58), (1.54, s * .58), (1.54, s * .28)], .03, 0x15171b)
        z.linea([(1.02, s * .74), (1.98, s * .58)], linea, .010)
    ventana(z, [(1.025, -.68), (1.025, .68), (.62, .64), (.23, .59), (.23, -.59), (.62, -.64)], vidrio)
    ventana(z, [(-.86, -.53), (-.86, .53), (-1.52, .61), (-1.52, -.61)], vidrio)
    z = h.frente
    z.fondo(negro)
    carbono(z, [(-1, .15), (1, .15), (1, .30), (.60, .25), (-.60, .25), (-1, .30)])
    rejilla(z, [(-.46, .36), (.46, .36), (.40, .25), (-.40, .25)], .040, 0x1d2025)
    for s in (-1, 1):
        # La parrilla doble, alta, con sus barras.
        rinon = [(s * .035, .735), (s * .25, .745), (s * .31, .69), (s * .27, .42), (s * .20, .385), (s * .05, .40)]
        z.poli(rinon, 0x020203, MATE)
        for k in range(5):
            z.linea([(s * .06, .45 + k * .055), (s * .265, .45 + k * .055)], 0x24272d, .010)
        z.linea(rinon + rinon[:2], 0x3a3e46, .016)
        q = [(s * .50, .665), (s * .54, .745), (s * .98, .79), (s * .98, .685), (s * .78, .650)]
        z.poli(q, 0x050608)
        for x, y in ((.66, .690), (.81, .712)):
            z.ovalo(s * x, y, .042, .036, 0x1c1f24)
        z.linea(q + q[:2], 0x23262c, .010)
        rejilla(z, [(s * .60, .55), (s * .92, .58), (s * .90, .34), (s * .56, .32)], .038, 0x1a1c21)
    z = h.cola
    z.fondo(negro)
    # Chapa pintada: el brillo se junta en el hombro de la tapa y en el del parachoques, y se apaga hacia abajo.
    for k in range(75):
        y = .44 + k * .0085
        b = max(math.exp(-((y - .995) / .045) ** 2), .75 * math.exp(-((y - .575) / .035) ** 2), .35 * math.exp(-((y - .80) / .07) ** 2))
        z.caja(-1, y, 1, y + .009, (int(10 + 44 * b), int(11 + 47 * b), int(13 + 52 * b)))
    # Solo lo de abajo del parachoques, de carbono. Lo ahumado es nada más la línea del stop.
    z.linea([(-.70, .57), (-.74, .84), (-.72, 1.03), (.72, 1.03), (.74, .84), (.70, .57)], linea, .010)
    carbono(z, [(-1, .15), (1, .15), (1, .50), (.72, .44), (-.72, .44), (-1, .50)])
    z.poli([(-.30, .42), (.30, .42), (.36, .15), (-.36, .15)], 0x030304, MATE)
    for s in (-1, 1):
        # Lo ahumado: un filo alrededor de la línea que enciende.
        z.linea([(s * .43, .862), (s * .81, .872), (s * .835, .955)], 0x1c0a0c, .050)
        rejilla(z, [(s * .70, .56), (s * .90, .60), (s * .92, .48), (s * .74, .48)], .035, 0x1a1c21)
    z.caja(-.35, .595, .35, .805, 0x030304, MATE)
    carbono(h.aleron, [(-1, -.1), (1, -.1), (1, .1), (-1, .1)], filo=False)
    return h


def rasgon(z, az, a, b, g, c, dientes=9):
    """Un zarpazo de [a] a [b]: grueso ([g]) al medio, en punta en los extremos y con el filo de atrás rasgado."""
    (x0, y0), (x1, y1) = a, b
    l = math.hypot(x1 - x0, y1 - y0)
    nx, ny = -(y1 - y0) / l, (x1 - x0) / l
    arriba, abajo = [], []
    for i in range(dientes + 1):
        t = i / dientes
        w = g * math.sin(math.pi * min(1, t * .9 + .05)) ** .7
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        r, s = w * (.42 + az.random() * .22), w * (.30 + az.random() * .40)
        arriba.append((x + nx * r, y + ny * r))
        abajo.append((x - nx * s, y - ny * s))
        if 1 < i < dientes and i % 2:
            # El diente: vuelve un poco sobre sus pasos.
            q = t - .10
            abajo.append((x0 + (x1 - x0) * q - nx * w * .15, y0 + (y1 - y0) * q - ny * w * .15))
    z.poli([a] + arriba[1:-1] + [b] + abajo[1:-1][::-1], c)


def ford():
    h = Hoja()
    naranja, negro, gris, blanco, quemado = 0xff7a08, 0x111216, 0x5c6068, 0xf4f4f0, 0xd44a04
    h.colores(naranja, negro, gris, (NEGRO, MATE), (0x14151a, ESMALTE), blanco, 0xb00a10, quemado)
    for z in h.lados:
        az = random.Random(80)
        z.fondo(naranja)
        # Los zarpazos: salen de abajo, adelante, y suben hacia la cola.
        for a, b, g, c in (
            ((1.75, .52), (-.30, 1.02), .16, quemado), ((1.95, .60), (.20, .98), .13, negro),
            ((1.15, .30), (-1.35, .98), .34, negro), ((.95, .52), (-.75, .97), .10, gris),
            ((.75, .27), (-1.05, .66), .13, gris), ((.55, .24), (-.95, .52), .07, blanco),
            ((-.20, .26), (-2.10, .98), .24, negro), ((-.55, .34), (-1.95, .84), .07, blanco),
            ((-.95, .98), (-1.95, 1.44), .20, negro), ((-1.55, .30), (-2.15, .62), .16, gris),
            ((2.10, .26), (1.45, .50), .16, negro), ((-.70, .82), (-1.75, 1.10), .06, quemado)):
            rasgon(z, az, a, b, g, c)
        z.caja(-1.0, .15, 1.0, .265, 0x15161a, MATE)
        ventana(z, [(.80, 1.02), (.27, 1.345), (-.16, 1.385), (-.16, 1.03)])
        ventana(z, [(-.24, 1.03), (-.24, 1.385), (-.82, 1.365), (-.96, 1.05)])
        ventana(z, [(-1.03, 1.06), (-.93, 1.345), (-1.22, 1.29), (-1.50, 1.13)], borde=.018)
        puertas(z, [(.86, .92), (-.20, -.20), (-.84, -.98)], 1.0)
        manija(z, -.10, .935, negro)
        manija(z, -.80, .955, negro)
        numero(z, .52, .70, '80', 'RALLY', negro, alto=.34, ancho=.30)
        z.texto('FORD', -.02, .66, .115, blanco, GRUESA, negro, .014, ancho=.46)
        z.texto('RALLY TEAM', -.52, .565, .050, blanco, ITALICA, negro, .008, ancho=.42)
        z.texto('FOCUS', -.55, .84, .078, naranja, ITALICA, negro, .012, ancho=.40)
        z.texto('CASTROL', .02, .345, .044, blanco, NEGRITA, negro, .008, ancho=.30)
        z.texto('MICHELIN', -1.955, .45, .034, 0xffd21c, NEGRITA, negro, .006, ancho=.21)
        z.texto('SPARCO', 1.93, .53, .038, blanco, NEGRITA, negro, .007, ancho=.20)
        faro_lado(z, .685, .80, 1.74, 0x3a3e45)
        z.poli([(-2.15, .86), (-2.15, .985), (-1.86, 1.01), (-1.92, .88)], 0xb40c12)
    z = h.arriba
    az = random.Random(7)
    z.fondo(naranja)
    for s in (-1, 1):
        for a, b, g, c in (((2.12, .20), (1.05, .62), .20, negro), ((1.95, .44), (1.05, .86), .14, gris), ((1.80, .16), (1.10, .34), .06, blanco), ((.20, .22), (-1.20, .60), .20, negro), ((-.10, .16), (-1.55, .40), .07, blanco), ((-.60, .50), (-1.60, .74), .10, gris)):
            rasgon(z, az, (a[0], s * a[1]), (b[0], s * b[1]), g, c)
        rejilla(z, [(1.16, s * .24), (1.16, s * .52), (1.38, s * .44), (1.38, s * .24)], .03)
    z.texto('FORD', 1.66, 0, .110, blanco, GRUESA, negro, .016, ancho=.52)
    capo(z, 1.07, 1.97, .75, .58)
    seguros(z, 1.88, .44)
    z.texto('80', -.62, 0, .24, blanco, GRUESA, negro, .022)
    ventana(z, [(1.085, -.69), (1.085, .69), (.64, .655), (.23, .60), (.23, -.60), (.64, -.655)])
    z.poli([(.375, -.615), (.375, .615), (.225, .60), (.225, -.60)], negro, VIDRIO)
    z.texto('FORD RALLY', .302, 0, .068, naranja, NEGRITA, ancho=.80, ac=VIDRIO)
    ventana(z, [(-1.60, -.57), (-1.60, .57), (-1.92, .63), (-1.92, -.63)])
    z = h.frente
    z.fondo(naranja)
    az = random.Random(3)
    z.poli([(-1, .15), (1, .15), (1, .36), (.66, .30), (-.66, .30), (-1, .36)], negro)
    for s in (-1, 1):
        rasgon(z, az, (s * .98, .40), (s * .55, .66), .10, negro)
        rasgon(z, az, (s * .20, 1.22), (s * .36, .78), .10, negro)
    # La boca en seis lados, y el óvalo azul encima.
    boca = [(-.42, .66), (.42, .66), (.54, .50), (.44, .27), (-.44, .27), (-.54, .50)]
    rejilla(z, boca, .036, 0x30333a)
    z.linea(boca + boca[:2], negro, .024)
    z.ovalo(0, .755, .118, .050, 0xe6eaee)
    z.ovalo(0, .755, .108, .042, 0x0a2f86)
    z.texto('Ford', 0, .755, .040, 0xffffff, F + 'georgiaz.ttf', ancho=.13)
    z.texto('80', .24, .47, .105, blanco, GRUESA)
    for s in (-1, 1):
        faro(z, [(s * .50, .685), (s * .56, .760), (s * .78, .812), (s * .98, .85), (s * .98, .735), (s * .78, .675)], [(s * .68, .735, .042), (s * .85, .768, .040)], 0x2c3037)
        rejilla(z, [(s * .64, .56), (s * .92, .59), (s * .90, .38), (s * .62, .35)], .034)
    z = h.cola
    z.fondo(naranja)
    az = random.Random(5)
    z.poli([(-1, .15), (1, .15), (1, .54), (.70, .47), (-.70, .47), (-1, .54)], negro)
    for s in (-1, 1):
        rasgon(z, az, (s * .98, .52), (s * .46, .80), .13, negro)
        rasgon(z, az, (s * .92, .66), (s * .52, .83), .04, blanco)
        luz = curva([(s * .54, .895), (s * .57, .985), (s * .97, 1.01), (s * .98, .835), (s * .78, .815)], 5, True)
        z.poli(luz, 0x8c080e)
        z.linea(luz + luz[:2], HULE, .014)
        rejilla(z, [(s * .66, .42), (s * .94, .45), (s * .90, .28), (s * .68, .26)], .035)
    z.linea([(-.74, .55), (-.70, 1.06), (.70, 1.06), (.74, .55)], 0x07080a, .011)
    z.ovalo(0, .945, .118, .056, 0xe6eaee)
    z.ovalo(0, .945, .108, .047, 0x0a2f86)
    z.texto('Ford', 0, .945, .044, 0xffffff, F + 'georgiaz.ttf', ancho=.13)
    z.texto('FOCUS', -.36, .935, .046, negro, ITALICA, ancho=.22)
    z.texto('RALLY', .36, .935, .046, negro, ITALICA, ancho=.22)
    z.caja(-.36, .58, .36, .80, negro)
    z.texto('RALLY TEAM', 0, .41, .048, naranja, NEGRITA, ancho=.48)
    h.aleron.fondo(negro)
    h.aleron.texto('FORD', 0, 0, .092, blanco, GRUESA, ancho=.56)
    for s in (-1, 1):
        h.aleron.texto('80', s * .58, 0, .085, naranja, GRUESA)
        h.aleron.poli([(s * .74, -.1), (s * 1.0, -.1), (s * 1.0, .1), (s * .84, .1)], naranja)
    return h


if __name__ == '__main__':
    todos = {'chucho': chucho, 'impreza': impreza, 'citroen': citroen, 'lancer': lancer, 'toyota': toyota, 'hyundai': hyundai, 'bmw': bmw, 'ford': ford}
    for n in sys.argv[1:] or todos:
        im = todos[n]().guardar(n)
        print(n, im.size, os.path.getsize(os.path.join(RAIZ, f'auto_{n}.webp')) // 1024, 'KB')
