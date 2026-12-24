/// Cómo se ven las cajas y las armas: mallas pequeñas hechas con código, sin dibujos aparte, y dónde
/// van en la mano, en el piso y en el aire.
library;

import 'dart:math';

import 'combate.dart';
import 'motor3d.dart';

/// Las cadenas de los puños van por encima del guante.
const adelantoPuno = [.080];

/// Cada una se arma la primera vez que hace falta.
final _mallas = <Object, Malla>{};
Malla mallaCaja() => _mallas['caja'] ??= _caja();
Malla mallaArma(Arma a) => _mallas[a] ??= switch (a) {
  Arma.estaca => _estaca(),
  Arma.bate => _bate(),
  Arma.escoba => _escoba(),
  Arma.navaja => _navaja(),
  Arma.llave => _llave(),
  Arma.cadenas => _rollo(),
  Arma.hacha => _hacha(),
  Arma.mangual => _mangual(),
  Arma.extintor => _extintor(),
  Arma.golf => _golf(),
  Arma.botiquin => _botiquin(),
  Arma.granada => _granada(),
  Arma.mandarria => _mandarria(),
};

/// La cadena enrollada en un puño. [chico]: con los guantes que dejan los dedos al aire.
Malla mallaPuno(bool chico) => _mallas['puno$chico'] ??= _vueltas(chico);

/// Cuánto mide cada arma desde la mano hasta la punta (m).
double puntaDe(Arma a) => switch (a) {
  Arma.estaca => .36,
  Arma.bate => .62,
  Arma.escoba => .74,
  Arma.navaja => .17,
  Arma.llave => .27,
  Arma.cadenas => 0,
  Arma.hacha => .58,
  Arma.mangual => .76,
  Arma.extintor => .38,
  Arma.golf => .88,
  Arma.botiquin => 0,
  Arma.granada => .07,
  Arma.mandarria => .80,
};

/// Hacia dónde apunta en reposo, en los ejes de quien la lleva: las largas, al hombro.
V3 reposoDe(Arma a) => a.dosManos ? const V3(.24, .92, -.12) : const V3(.12, .72, .68);

/// Hacia dónde apunta mientras pega: se carga atrás, da la vuelta (por el costado o por arriba) y llega
/// apuntando a [blanco] desde la [mano]; después sigue de largo. [e]: ver salida en animacion.dart.
V3 rumboDe(Arma a, Golpe g, double e, double t, V3 mano, V3 blanco) {
  V3 curva(V3 p, V3 q, V3 r, double u) => V3.mezcla(V3.mezcla(p, q, u), V3.mezcla(q, r, u), u);
  final quieta = reposoDe(a), llega = (blanco - mano).unidad, i = g.impacto;
  final carga = g.porArriba ? const V3(.16, .50, -.85) : const V3(.72, .40, -.56);
  final medio = g.porArriba ? const V3(.10, 1.25, .35) : const V3(1.25, .20, .35);
  final sigue = g.porArriba ? const V3(-.45, -.95, .60) : const V3(-1.20, -.10, .35);
  if (t > i + .055) return curva(quieta, sigue, llega, e.clamp(0.0, 1.0)).unidad;
  if (!g.cargado) return (e < 0 ? V3.mezcla(quieta, carga, -e * 2) : curva(quieta, medio, llega, e)).unidad;
  if (t < i * .62) return V3.mezcla(quieta, carga, (-e / .95).clamp(0.0, 1.0)).unidad;
  return curva(carga, medio, llega, ((e + .95) / 1.95).clamp(0.0, 1.0)).unidad;
}

/// El arma en el guante [g] de la mano derecha, apuntando hacia [rumbo] (en el mundo).
Marco enLaMano(Marco g, V3 rumbo) => Marco.eje(g.o, rumbo, g.ey);

/// Tirada en el piso, con el centro donde está el objeto.
Marco enElPiso(Objeto o, double y) {
  final a = o.arma!, z = V3(sin(o.giro), 0, cos(o.giro));
  final alto = switch (a) {
    Arma.bate => .034,
    Arma.cadenas => .010,
    Arma.mangual => .075,
    Arma.extintor => .060,
    Arma.botiquin => .085,
    Arma.granada => .052,
    Arma.mandarria => .058,
    _ => .018,
  };
  return Marco.eje(V3(o.x, y + alto, o.z) - z * (puntaDe(a) * .38), z, V3.arriba);
}

// --- Las piezas -----------------------------------------------------------------------------------

Tono _por(Tono t, double k) => (min(1.0, t.$1 * k), min(1.0, t.$2 * k), min(1.0, t.$3 * k));

/// Un cuadro plano que mira hacia [n].
void _cuadro(ConstructorMalla m, V3 a, V3 b, V3 c, V3 d, V3 n, Tono color, [double brillo = .06]) {
  final i = [for (final p in [a, b, c, d]) m.vertice(p, n, marco: 0, color: color, brillo: brillo)];
  final bien = (b - a).cruz(c - a).punto(n) > 0;
  for (final (x, y, z) in const [(0, 1, 2), (0, 2, 3)]) {
    bien ? m.cara(i[x], i[y], i[z]) : m.cara(i[x], i[z], i[y]);
  }
}

/// Un bloque con centro en [c], de medias medidas [h].
void _bloque(ConstructorMalla m, V3 c, V3 h, Tono color, [double brillo = .06]) {
  for (final (n, u, v) in [
    (const V3(1, 0, 0), V3(0, h.y, 0), V3(0, 0, h.z)),
    (const V3(0, 1, 0), V3(h.x, 0, 0), V3(0, 0, h.z)),
    (const V3(0, 0, 1), V3(h.x, 0, 0), V3(0, h.y, 0)),
  ]) {
    for (final s in const [1.0, -1.0]) {
      final o = c + V3(n.x * h.x, n.y * h.y, n.z * h.z) * s;
      _cuadro(m, o - u - v, o + u - v, o + u + v, o - u + v, n * s, color, brillo);
    }
  }
}

/// Una vara torneada a lo largo de z: (dónde, radio).
void _vara(ConstructorMalla m, List<(double, double)> perfil, Tono Function(double z, double u) color, {int cols = 9, double brillo = .12}) {
  // En tramos cortos: los triángulos muy largos se ordenan mal con lo que tienen al lado.
  perfil = [
    perfil.first,
    for (var i = 1; i < perfil.length; i++)
      for (var k = 1, n = ((perfil[i].$1 - perfil[i - 1].$1) / .055).ceil(); k <= n; k++) (perfil[i - 1].$1 + (perfil[i].$1 - perfil[i - 1].$1) * k / n, perfil[i - 1].$2 + (perfil[i].$2 - perfil[i - 1].$2) * k / n),
  ];
  final n = perfil.length;
  m.superficie(
    n,
    cols,
    (u, v) {
      final t = v.clamp(0.0, 1.0) * (n - 1), i = min(n - 2, t.floor()), f = t - i;
      final (z0, r0) = perfil[i];
      final (z1, r1) = perfil[i + 1];
      final r = r0 + (r1 - r0) * f, a = u * 2 * pi;
      return V3(cos(a) * r, sin(a) * r, z0 + (z1 - z0) * f);
    },
    marco: 0,
    centro: V3(0, 0, (perfil.first.$1 + perfil.last.$1) / 2),
    brillo: brillo,
    color: (u, v, p) => color(p.z, u),
  );
}

// --- La caja --------------------------------------------------------------------------------------

/// Tablas claras con rendijas oscuras y un marco: cada cara es un solo mosaico, sin piezas encimadas,
/// para que al ordenar de lejos a cerca nada se cuele.
Malla _caja() {
  const h = ladoCaja / 2, clara = (.80, .58, .34), marco = (.62, .42, .22), rendija = (.20, .12, .06);
  final m = ConstructorMalla(), azar = Random(5);
  const u = [-1.0, -.74, -.25, .25, .74, 1.0];
  const v = [-1.0, -.72, -.64, -.24, -.18, .22, .28, .66, .74, 1.0];
  for (final (n, x, y) in const [
    (V3(1, 0, 0), V3(0, 0, 1), V3(0, 1, 0)),
    (V3(-1, 0, 0), V3(0, 0, 1), V3(0, 1, 0)),
    (V3(0, 0, 1), V3(1, 0, 0), V3(0, 1, 0)),
    (V3(0, 0, -1), V3(1, 0, 0), V3(0, 1, 0)),
    (V3(0, 1, 0), V3(1, 0, 0), V3(0, 0, 1)),
    (V3(0, -1, 0), V3(1, 0, 0), V3(0, 0, 1)),
  ]) {
    for (var j = 0; j < v.length - 1; j++) {
      final tabla = .88 + .20 * azar.nextDouble();
      for (var i = 0; i < u.length - 1; i++) {
        final orilla = i == 0 || i == u.length - 2 || j == 0 || j == v.length - 2;
        final hueco = !orilla && j.isOdd;
        final k = orilla ? _por(marco, .92 + .16 * azar.nextDouble()) : (hueco ? rendija : _por(clara, tabla * (.95 + .10 * azar.nextDouble())));
        V3 en(double a, double b) => (n + x * a + y * b) * h;
        _cuadro(m, en(u[i], v[j]), en(u[i + 1], v[j]), en(u[i + 1], v[j + 1]), en(u[i], v[j + 1]), n, k);
      }
    }
  }
  return m.lista();
}

// --- Las armas: la mano va en el origen y la punta hacia +z ----------------------------------------

Malla _bate() {
  final m = ConstructorMalla();
  _vara(
    m,
    const [(-.125, .0005), (-.124, .022), (-.108, .023), (-.098, .0135), (.06, .0135), (.20, .0165), (.34, .0245), (.46, .0315), (.58, .0335), (.612, .027), (.62, .0005)],
    (z, u) => z < -.095 ? const (.62, .40, .20) : (z < .07 ? (.13 + .05 * (sin(z * 260) > 0 ? 1 : 0), .12, .13) : _por(const (.84, .60, .34), .93 + .07 * sin(u * 12.6 + z * 9))),
    cols: 10,
    brillo: .30,
  );
  return m.lista();
}

Malla _escoba() {
  final m = ConstructorMalla();
  // Un palo partido: de un lado redondo y del otro en astilla.
  _vara(m, const [(-.36, .0005), (-.359, .013), (-.30, .0145), (.0, .0145), (.30, .0145), (.64, .0140), (.70, .0100), (.74, .0010)], (z, u) => z > .65 ? const (.96, .86, .66) : _por(z < -.30 ? const (.70, .16, .14) : const (.80, .63, .40), .94 + .06 * sin(u * 6.3 + z * 21)), cols: 7, brillo: .16);
  return m.lista();
}

Malla _estaca() {
  final m = ConstructorMalla();
  // Un pedazo de tabla astillado, en punta.
  const a = V3(-.022, -.011, -.11), b = V3(.022, -.011, -.09), c = V3(.022, .011, -.12), d = V3(-.022, .011, -.10);
  const e = V3(-.019, -.010, .20), f = V3(.021, -.010, .16), g = V3(.021, .010, .18), h = V3(-.019, .010, .22), punta = V3(-.006, 0, .36);
  const madera = (.80, .58, .34), adentro = (.95, .80, .56);
  _cuadro(m, a, b, f, e, const V3(0, -1, 0), madera);
  _cuadro(m, d, c, g, h, const V3(0, 1, 0), _por(madera, 1.06));
  _cuadro(m, a, d, h, e, const V3(-1, 0, 0), _por(madera, .9));
  _cuadro(m, b, c, g, f, const V3(1, 0, 0), _por(madera, .86));
  _cuadro(m, a, b, c, d, const V3(0, 0, -1), adentro);
  _cuadro(m, e, f, punta, punta, const V3(0, -1, .2).unidad, adentro);
  _cuadro(m, h, g, punta, punta, const V3(0, 1, .2).unidad, adentro);
  _cuadro(m, f, g, punta, punta, const V3(1, 0, .2).unidad, _por(adentro, .9));
  _cuadro(m, e, h, punta, punta, const V3(-1, 0, .2).unidad, _por(adentro, .9));
  return m.lista();
}

Malla _navaja() {
  final m = ConstructorMalla();
  _bloque(m, const V3(0, 0, -.015), const V3(.0125, .0085, .062), const (.34, .10, .08), .35);
  _bloque(m, const V3(0, 0, .050), const V3(.0150, .0100, .005), const (.74, .70, .60), .7);
  // La hoja: gruesa en el lomo y sin espesor en el filo, con la punta curva.
  const acero = (.80, .84, .90), filo = (.96, .98, 1.0);
  const l0 = V3(-.012, 0, .054), l1 = V3(-.011, 0, .125), l2 = V3(.010, 0, .172), f0 = V3(.013, 0, .054), f1 = V3(.015, 0, .130), alza = V3(0, .0022, 0);
  for (final s in const [1.0, -1.0]) {
    final n = V3(.25, s, 0).unidad;
    _cuadro(m, l0 + alza * s, l1 + alza * s, f1, f0, n, acero, .9);
    _cuadro(m, l1 + alza * s, l2, f1, f1, n, filo, .9);
  }
  _cuadro(m, l0 + alza, l0 - alza, l1 - alza, l1 + alza, const V3(-1, 0, 0), acero, .9);
  return m.lista();
}

Malla _llave() {
  final m = ConstructorMalla();
  const acero = (.66, .69, .75), oscuro = (.42, .45, .50);
  _bloque(m, const V3(0, 0, .035), const V3(.0125, .0070, .150), acero, .75);
  _bloque(m, const V3(0, 0, -.118), const V3(.0190, .0085, .020), acero, .75);
  // La cabeza, con sus dos mordazas y la rueda.
  _bloque(m, const V3(.004, 0, .196), const V3(.0300, .0095, .020), acero, .75);
  _bloque(m, const V3(-.0225, 0, .235), const V3(.0085, .0095, .024), acero, .75);
  _bloque(m, const V3(.0220, 0, .230), const V3(.0085, .0090, .018), oscuro, .6);
  _bloque(m, const V3(.0350, 0, .194), const V3(.0050, .0060, .011), oscuro, .6);
  return m.lista();
}

/// Un eslabón ovalado con centro en [o], a lo largo de [t] y a lo ancho de [s].
void _eslabon(ConstructorMalla m, V3 o, V3 t, V3 s, {double largo = .0165, double ancho = .0100, double grueso = .0038}) {
  const vueltas = 8, lados = 4, acero = (.72, .75, .80);
  final n = t.cruz(s).unidad, desde = m.cuantos;
  for (var i = 0; i < vueltas; i++) {
    final a = i / vueltas * 2 * pi, c = t * (cos(a) * largo) + s * (sin(a) * ancho), fuera = (t * (cos(a) / largo) + s * (sin(a) / ancho)).unidad;
    for (var k = 0; k < lados; k++) {
      final b = k / lados * 2 * pi + pi / 4, d = fuera * cos(b) + n * sin(b);
      m.vertice(o + c + d * grueso, d, marco: 0, color: _por(acero, .82 + .18 * cos(b)), brillo: .8);
    }
  }
  for (var i = 0; i < vueltas; i++) {
    for (var k = 0; k < lados; k++) {
      final a = desde + i * lados + k, b = desde + i * lados + (k + 1) % lados, c = desde + (i + 1) % vueltas * lados + k, d = desde + (i + 1) % vueltas * lados + (k + 1) % lados;
      m
        ..cara(a, c, b)
        ..cara(b, c, d);
    }
  }
}

/// Eslabones a lo largo de [curva] (0..1), uno plano y otro de canto. [fuera]: hacia dónde da la cara.
void _cadena(ConstructorMalla m, int cuantos, V3 Function(double) curva, V3 Function(double) fuera) {
  for (var i = 0; i < cuantos; i++) {
    final v = i / (cuantos - 1), o = curva(v), t = (curva(v + .003) - curva(v - .003)).unidad, n = fuera(v), s = n.cruz(t).unidad;
    _eslabon(m, o, t, i.isEven ? s : (n * .85 + s * .5).unidad);
  }
}

Malla _vueltas(bool chico) {
  final m = ConstructorMalla(), rx = chico ? .0580 : .0655, ry = chico ? .0455 : .0600;
  const vueltas = 2.6;
  V3 en(double v) {
    final a = v * vueltas * 2 * pi, z = -.046 + .086 * v, k = 1 - .10 * suave(.55, 1, v) - .10 * suave(.45, 0, v);
    return V3(cos(a) * rx * k, sin(a) * ry * k - .004, z);
  }

  _cadena(m, 38, en, (v) {
    final a = v * vueltas * 2 * pi;
    return V3(cos(a) / rx, sin(a) / ry, 0).unidad;
  });
  return m.lista();
}

/// Un mango de madera con la cabeza de acero arriba: de un lado el filo y del otro el lado plano.
Malla _hacha() {
  final m = ConstructorMalla();
  const madera = (.72, .50, .28), acero = (.62, .65, .70), filo = (.92, .94, .98);
  _vara(m, const [(-.14, .0005), (-.139, .016), (-.12, .017), (.40, .0150), (.52, .0145), (.555, .0005)], (z, u) => z < -.10 ? const (.20, .14, .10) : _por(madera, .93 + .07 * sin(u * 6.3 + z * 17)), cols: 8, brillo: .2);
  // La cabeza: un bloque, y hacia +x la hoja que se va afinando hasta el filo.
  _bloque(m, const V3(0, 0, .50), const V3(.030, .017, .042), acero, .8);
  const a = V3(.030, .016, .462), b = V3(.030, .016, .538), c = V3(.110, .002, .425), d = V3(.110, .002, .575);
  for (final s in const [1.0, -1.0]) {
    final n = V3(.18, s, 0).unidad;
    _cuadro(m, V3(a.x, a.y * s, a.z), V3(b.x, b.y * s, b.z), V3(d.x, d.y * s, d.z), V3(c.x, c.y * s, c.z), n, acero, .8);
  }
  _cuadro(m, V3(c.x, .002, c.z), V3(d.x, .002, d.z), V3(d.x, -.002, d.z), V3(c.x, -.002, c.z), const V3(1, 0, 0), filo, .9);
  _cuadro(m, V3(a.x, a.y, a.z), V3(c.x, c.y, c.z), V3(c.x, -c.y, c.z), V3(a.x, -a.y, a.z), const V3(.4, 0, -1).unidad, acero, .8);
  _cuadro(m, V3(b.x, b.y, b.z), V3(d.x, d.y, d.z), V3(d.x, -d.y, d.z), V3(b.x, -b.y, b.z), const V3(.4, 0, 1).unidad, acero, .8);
  return m.lista();
}

/// Una bola con púas (cuatro caras cada una) con centro en [o] y radio [r].
void _bolaConPuas(ConstructorMalla m, V3 o, double r) {
  _vara(m, [for (var i = 0; i <= 8; i++) (o.z - r * cos(i / 8 * pi), max(.0005, r * sin(i / 8 * pi)))], (z, u) => _por(const (.36, .37, .40), .85 + .15 * sin(u * 12.6)), cols: 10, brillo: .5);
  const puas = [(0.0, 1.0), (1.0, 0.0), (-1.0, 0.0), (0.0, -1.0), (.7, .7), (-.7, .7), (.7, -.7), (-.7, -.7)];
  final dirs = [
    for (final (x, y) in puas) V3(x, y, 0).unidad,
    for (final (x, y) in const [(1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0)]) V3(x * .6, y * .6, .8).unidad,
    const V3(0, 0, 1),
    for (final (x, y) in const [(.7, .7), (-.7, -.7)]) V3(x * .6, y * .6, -.8).unidad,
  ];
  const pua = (.82, .84, .88);
  for (final d in dirs) {
    final u = (d.cruz(const V3(.3, .5, .8)).largo < .1 ? d.cruz(const V3(1, 0, 0)) : d.cruz(const V3(.3, .5, .8))).unidad, v = d.cruz(u).unidad;
    final base = o + d * (r * .9), punta = o + d * (r * 1.75), w = r * .32;
    final p = [for (final (a, b) in const [(1.0, 1.0), (-1.0, 1.0), (-1.0, -1.0), (1.0, -1.0)]) base + u * (a * w) + v * (b * w)];
    for (var i = 0; i < 4; i++) {
      final q = p[(i + 1) % 4], n = (p[i] - o + q - o).unidad * .6 + d * .4;
      _cuadro(m, p[i], q, punta, punta, n.unidad, pua, .8);
    }
  }
}

Malla _mangual() {
  final m = ConstructorMalla();
  // Un palo largo, con la punta de acero, y una bola grande: que se vea pesado.
  _vara(m, const [(-.13, .0005), (-.129, .019), (-.10, .020), (.31, .0175), (.35, .0205), (.37, .0005)], (z, u) => z < -.08 ? const (.18, .12, .10) : (z > .33 ? const (.60, .63, .68) : _por(const (.62, .40, .22), .92 + .08 * sin(u * 6.3 + z * 23))), cols: 8, brillo: .25);
  // La cadena cuelga derecha, en la misma línea: así se ve igual en la mano, en el piso y volando.
  _cadena(m, 10, (v) => V3(0, 0, .378 + .19 * v), (_) => const V3(1, 0, 0));
  _bolaConPuas(m, const V3(0, 0, .640), .070);
  return m.lista();
}

/// Rojo, con la válvula arriba y la manguera negra pegada al costado.
/// La caja médica: blanca, con la cruz roja por arriba y por los lados, y su asa.
Malla _botiquin() {
  final m = ConstructorMalla();
  const blanco = (.95, .95, .93), rojo = (.86, .08, .08), gris = (.30, .31, .34);
  _bloque(m, V3.cero, const V3(.090, .085, .135), blanco, .30);
  // La cruz: arriba, y en las dos caras largas.
  _bloque(m, const V3(0, .086, 0), const V3(.024, .002, .075), rojo, .25);
  _bloque(m, const V3(0, .086, 0), const V3(.070, .002, .026), rojo, .25);
  for (final s in const [1.0, -1.0]) {
    _bloque(m, V3(.091 * s, 0, 0), const V3(.002, .058, .020), rojo, .25);
    _bloque(m, V3(.091 * s, 0, 0), const V3(.002, .020, .058), rojo, .25);
  }
  // Los broches y el asa.
  for (final z in const [-.085, .085]) {
    _bloque(m, V3(0, .096, z), const V3(.010, .012, .006), gris, .6);
  }
  _bloque(m, const V3(0, .110, 0), const V3(.010, .005, .091), gris, .6);
  return m.lista();
}

/// De piña: el cuerpo de hierro verde con sus surcos, la espoleta y la palanca al costado. Un poco más grande
/// que una de verdad, para que se distinga con el guante y en el piso.
Malla _granada() {
  final m = ConstructorMalla();
  const verde = (.33, .41, .20), acero = (.72, .74, .78);
  _vara(
    m,
    [(-.070, .0005), for (var i = 1; i < 12; i++) (-.070 + .140 * i / 12, .054 * pow(sin(i / 12 * pi), .55).toDouble()), (.066, .020), (.070, .016), (.092, .016), (.096, .0005)],
    (z, u) {
      if (z > .066) return acero;
      // Los surcos entre los cuadros.
      final surco = (sin(z * 135).abs() < .30) || (sin(u * 8 * pi).abs() < .28);
      return _por(verde, surco ? .50 : 1.12);
    },
    cols: 16,
    brillo: .35,
  );
  _bloque(m, const V3(.022, 0, .094), const V3(.026, .010, .005), acero, .8);
  _bloque(m, const V3(.050, 0, .052), const V3(.005, .010, .044), acero, .8);
  _eslabon(m, const V3(-.030, 0, .086), const V3(0, 0, 1), const V3(1, 0, 0), largo: .020, ancho: .018, grueso: .0035);
  return m.lista();
}

Malla _extintor() {
  final m = ConstructorMalla();
  const rojo = (.78, .10, .08);
  _vara(m, const [(-.04, .0005), (-.039, .022), (-.01, .032), (.025, .066), (.06, .078), (.31, .078), (.335, .068), (.35, .0005)], (z, u) => z > .25 && z < .275 ? (.92, .92, .90) : _por(rojo, .90 + .10 * cos(u * 6.3)), cols: 12, brillo: .45);
  // La válvula y el asa, donde se agarra.
  _bloque(m, const V3(0, 0, -.06), const V3(.012, .012, .022), const (.70, .72, .76), .8);
  _bloque(m, const V3(0, .020, -.075), const V3(.010, .024, .006), const (.14, .14, .15), .3);
  _bloque(m, const V3(0, 0, -.085), const V3(.040, .008, .006), const (.70, .72, .76), .8);
  // La manguera.
  _bloque(m, const V3(.082, 0, .09), const V3(.009, .009, .12), const (.10, .10, .11), .25);
  _bloque(m, const V3(.052, 0, -.030), const V3(.032, .008, .008), const (.10, .10, .11), .25);
  return m.lista();
}

/// Un hierro: la vara fina de acero, el mango negro y la cabeza inclinada en la punta.
Malla _golf() {
  final m = ConstructorMalla();
  _vara(m, const [(-.16, .0005), (-.159, .0165), (.10, .0140), (.14, .0095), (.80, .0080), (.85, .0090), (.855, .0005)], (z, u) => z < .11 ? _por(const (.12, .12, .13), .9 + .1 * (sin(z * 160) > 0 ? 1 : 0)) : _por(const (.80, .82, .86), .9 + .1 * cos(u * 6.3)), cols: 7, brillo: .7);
  _bloque(m, const V3(.040, -.004, .862), const V3(.048, .015, .026), const (.74, .76, .80), .9);
  _bloque(m, const V3(.040, -.0195, .862), const V3(.044, .0005, .021), const (.40, .42, .46), .6);
  return m.lista();
}

/// Una mandarria de demolición: el mango largo de madera y, atravesada en la punta, la cabeza de acero de ocho
/// lados, con las dos caras de pegar gastadas y brillantes.
Malla _mandarria() {
  final m = ConstructorMalla();
  _vara(m, const [(-.20, .0005), (-.199, .021), (-.16, .022), (-.13, .0175), (.28, .0165), (.55, .0185), (.725, .0195), (.733, .0005)], (z, u) => z > .705 ? const (.95, .72, .20) : _por(const (.86, .62, .34), .92 + .08 * sin(u * 6.3 + z * 19)), cols: 9, brillo: .28);
  const lados = 8, zc = .645;
  // (dónde, radio, color): los bordes van biselados.
  const acero = (.21, .22, .25), bisel = (.46, .48, .52), cara = (.70, .72, .76);
  const cortes = [(-.142, .040), (-.120, .057), (-.060, .057), (0.0, .054), (.060, .057), (.120, .057), (.142, .040)];
  V3 en(int i, int k) {
    final (x, r) = cortes[i];
    final a = (k + .5) / lados * 2 * pi;
    return V3(x, cos(a) * r, zc + sin(a) * r);
  }

  for (var i = 0; i < cortes.length - 1; i++) {
    final orilla = i == 0 || i == cortes.length - 2, sx = i == 0 ? -.8 : (orilla ? .8 : 0.0);
    for (var k = 0; k < lados; k++) {
      final a = (k + 1) / lados * 2 * pi;
      _cuadro(m, en(i, k), en(i + 1, k), en(i + 1, k + 1), en(i, k + 1), V3(sx, cos(a), sin(a)).unidad, orilla ? bisel : _por(acero, .92 + .16 * (k % 2)), orilla ? .8 : .55);
    }
  }
  for (final (i, s) in [(0, -1.0), (cortes.length - 1, 1.0)]) {
    final o = V3(cortes[i].$1, 0, zc);
    for (var k = 0; k < lados; k += 2) {
      _cuadro(m, o, en(i, k), en(i, k + 1), en(i, k + 2), V3(s, 0, 0), cara, .9);
    }
  }
  return m.lista();
}

Malla _rollo() {
  final m = ConstructorMalla();
  V3 en(double v) {
    final a = v * 2.3 * 2 * pi, r = .055 + .075 * v;
    return V3(cos(a) * r, .003 * sin(a * 3), sin(a) * r);
  }

  _cadena(m, 44, en, (_) => V3.arriba);
  return m.lista();
}
