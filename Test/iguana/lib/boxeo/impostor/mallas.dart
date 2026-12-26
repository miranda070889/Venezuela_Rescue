/// Las mallas del Impostor: las gemas y el cofre (el koala está en cuerpos.dart). La gema, en blanco: el color se lo pone quien la dibuja.
library;

import 'dart:math';

import '../motor3d.dart';

final _hechas = <String, Malla>{};
Malla mallaGema() => _hechas['gema'] ??= _gema();
/// La madera, los herrajes, la cerradura y su hueco, cada uno en su marco: van uno encima del otro.
const adelantoCofre = [0.0, .06, .12, .16];
Malla mallaCofre() => _hechas['cofre'] ??= _cofre();

/// Una caja de cantos redondos.
void _caja(ConstructorMalla m, V3 o, V3 medio, Tono color, {int marco = 0, double redondo = .3, double brillo = .15, int filas = 9, int cols = 16}) {
  double pot(double v) => v.sign * pow(v.abs(), redondo);
  m.superficie(filas, cols, (u, v) {
    final a = u * 2 * pi, b = (v - .5) * pi;
    return o + V3(medio.x * pot(cos(b)) * pot(cos(a)), medio.y * pot(sin(b)), medio.z * pot(cos(b)) * pot(sin(a)));
  }, marco: marco, centro: o, brillo: brillo, color: (_, _, _) => color);
}

/// Un brillante: la mesa arriba, la corona y la punta. Cada cara con su propia luz.
Malla _gema() {
  final m = ConstructorMalla();
  const n = 8, r = .105;
  V3 aro(int i, double radio, double y) => V3(cos(i / n * 2 * pi) * radio, y, sin(i / n * 2 * pi) * radio);
  void tri(V3 a, V3 b, V3 c, double luz) {
    var q = (b - a).cruz(c - a).unidad, x = b, y = c;
    if (q.punto((a + b + c) * (1 / 3) - const V3(0, .01, 0)) < 0) {
      q = q * -1;
      (x, y) = (y, x);
    }
    final l = [for (final p in [a, x, y]) m.vertice(p, q, marco: 0, color: (luz, luz, luz), brillo: 1)];
    m.cara(l[0], l[1], l[2]);
  }

  for (var i = 0; i < n; i++) {
    final a = aro(i, r, .02), b = aro(i + 1, r, .02), c = aro(i, r * .58, .068), d = aro(i + 1, r * .58, .068), z = i.isEven ? 1.12 : .86;
    tri(const V3(0, -.105, 0), a, b, z);
    tri(a, b, c, 1.95 - z);
    tri(b, c, d, z);
    tri(const V3(0, .068, 0), c, d, 1.25);
  }
  return m.lista();
}

/// Un cofre de madera con herrajes de oro, de cara a +z.
Malla _cofre() {
  final m = ConstructorMalla();
  const madera = (.50, .27, .12), oscura = (.36, .19, .08), oro = (1.05, .78, .26);
  _caja(m, const V3(0, .20, 0), const V3(.42, .20, .27), madera, redondo: .12);
  // La tapa, abombada.
  m.superficie(13, 14, (u, v) {
    final a = u * 2 * pi, k = v < .06 ? v / .06 : (v > .94 ? (1 - v) / .06 : 1.0), y = sin(a) * (sin(a) > 0 ? .20 : .02);
    return V3((v - .5) * .85, .41 + y * k, cos(a) * .275 * k);
  }, marco: 0, centro: const V3(0, .44, 0), color: (_, _, _) => oscura);
  for (final x in const [-.30, .0, .30]) {
    _caja(m, V3(x, .20, 0), const V3(.030, .206, .278), oro, marco: 1, redondo: .12, brillo: .55);
    m.superficie(5, 14, (u, v) {
      final a = u * 2 * pi, k = v < .2 ? .92 : (v > .8 ? .92 : 1.0);
      return V3(x + (v - .5) * .06, .41 + sin(a) * (sin(a) > 0 ? .212 : .02) * k, cos(a) * .285 * k);
    }, marco: 1, centro: V3(x, .44, 0), brillo: .55, color: (_, _, _) => oro);
  }
  _caja(m, const V3(0, .40, 0), const V3(.43, .020, .280), oro, marco: 1, redondo: .12, brillo: .55);
  _caja(m, const V3(0, .36, .285), const V3(.062, .075, .022), (1.15, .9, .35), marco: 2, redondo: .35, brillo: .8);
  _caja(m, const V3(0, .35, .306), const V3(.013, .024, .006), (.08, .05, .02), marco: 3, filas: 5, cols: 8);
  return m.lista();
}
