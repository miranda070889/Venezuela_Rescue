/// Modelos con volumen de verdad (los vehículos del mundo 14): mallas de triángulos hechas con
/// código, que el pintor gira, ilumina y proyecta en cada cuadro (pintor_persecucion.dart).
///
/// Ejes de cada modelo: X a la derecha, Y hacia arriba y Z hacia adelante, en unidades del mundo.
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' show Rect;

typedef P3 = (double, double, double);

P3 _resta(P3 a, P3 b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
P3 _cruz(P3 a, P3 b) => (a.$2 * b.$3 - a.$3 * b.$2, a.$3 * b.$1 - a.$1 * b.$3, a.$1 * b.$2 - a.$2 * b.$1);
double _punto(P3 a, P3 b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
P3 _unidad(P3 a) {
  final l = sqrt(_punto(a, a));
  return l < 1e-9 ? (0, 1, 0) : (a.$1 / l, a.$2 / l, a.$3 / l);
}

/// De qué está hecho cada punto: cómo le pega la luz. Los que siguen a [luz] cambian en cada
/// cuadro: las dos mitades de la coctelera, los frenos y los rayos de las ruedas.
abstract final class Hecho {
  static const mate = 0, pintura = 1, vidrio = 2, luz = 3, azulIzq = 4, azulDer = 5, freno = 6, rayo = 7;
}

class Modelo {
  Modelo._(Taller t)
    : pos = Float32List.fromList(t._p),
      nor = Float32List.fromList(t._n),
      uv = Float32List.fromList(t._uv),
      color = Int32List.fromList(t._c),
      hecho = Uint8List.fromList(t._h),
      tri = Uint16List.fromList(t._t),
      capa = Float32List.fromList(t._capas),
      pieza = Uint8List.fromList(t._piezas),
      lado = Int8List.fromList(t._lados),
      cortes = t.cortes;
  final Float32List pos, nor, uv, capa;
  final Int32List color;
  final Uint8List hecho, pieza;
  final Uint16List tri;
  final Int8List lado;

  /// Los planos (Z) que separan una pieza de la que sigue: según dónde esté la cámara se pintan
  /// de adelante hacia atrás o al revés.
  final List<double> cortes;
  int get puntos => hecho.length;
  int get triangulos => capa.length;
}

/// Donde se arma un [Modelo]. Cada triángulo lleva su [pieza], su [capa] (dentro de la pieza, las
/// altas tapan a las bajas; en la misma capa, lo cercano tapa a lo lejano) y de qué [lado] va lo
/// que sobresale a los costados.
class Taller {
  Taller({this.cortes = const [], this.esc = 1});
  final List<double> cortes;
  final double esc;
  final _p = <double>[], _n = <double>[], _uv = <double>[], _capas = <double>[];
  final _c = <int>[], _h = <int>[], _t = <int>[], _piezas = <int>[], _lados = <int>[];
  final _hechos = <(int, int, int, int, int, int, int, int, double, double), int>{};
  int pieza = 0, lado = 0;
  double capa = 0;

  /// Mueve lo que se arma después: primero gira (alrededor de Z y luego de Y) y después corre.
  double giraZ = 0, giraY = 0;
  P3 corre = (0, 0, 0);

  P3 _girar(P3 a) {
    final c = cos(giraZ), s = sin(giraZ), x = a.$1 * c - a.$2 * s, y = a.$1 * s + a.$2 * c, d = cos(giraY), e = sin(giraY);
    return (x * d + a.$3 * e, y, a.$3 * d - x * e);
  }

  Modelo listo() => Modelo._(this);

  /// Un punto. Sin dibujo, la textura es el pedacito blanco de la esquina.
  int punto(P3 a, P3 n, int color, int hecho, [double u = 8, double w = 8]) {
    final q = _girar(a), m = _girar(n);
    // Los puntos iguales se comparten: son muchos menos que calcular en cada cuadro.
    int r(double v) => (v * 64).round();
    final clave = (r(q.$1 + corre.$1), r(q.$2 + corre.$2), r(q.$3 + corre.$3), r(m.$1), r(m.$2), r(m.$3), color, hecho, u, w);
    final ya = _hechos[clave];
    if (ya != null) return ya;
    _hechos[clave] = _h.length;
    _p.addAll([(q.$1 + corre.$1) * esc, (q.$2 + corre.$2) * esc, (q.$3 + corre.$3) * esc]);
    _n.addAll([m.$1, m.$2, m.$3]);
    _uv.addAll([u, w]);
    _c.add(color);
    _h.add(hecho);
    return _h.length - 1;
  }

  void tri(int a, int b, int c) {
    P3 en(List<double> l, int k) => (l[k * 3], l[k * 3 + 1], l[k * 3 + 2]);
    final cara = _cruz(_resta(en(_p, b), en(_p, a)), _resta(en(_p, c), en(_p, a)));
    if (_punto(cara, cara) < 1e-6) return;
    final n = en(_n, a), m = en(_n, b), o = en(_n, c);
    final bien = _punto(cara, (n.$1 + m.$1 + o.$1, n.$2 + m.$2 + o.$2, n.$3 + m.$3 + o.$3)) >= 0;
    _t.addAll(bien ? [a, b, c] : [a, c, b]);
    _capas.add(capa);
    _piezas.add(pieza);
    _lados.add(lado);
  }

  /// Una superficie de filas de puntos. Las caras miran hacia afuera de [centro]; los dobleces
  /// suaves se redondean con la luz y los fuertes quedan marcados.
  void grilla(List<List<P3>> f, P3 centro, (int, int) Function(int i, int j) de, {bool cerrada = true, bool adentro = false}) {
    final filas = f.length - 1, cols = cerrada ? f[0].length : f[0].length - 1, total = f[0].length;
    P3 en(int i, int j) => f[i][j % total];
    final caras = List.generate(filas, (i) => List.generate(cols, (j) {
      final a = en(i, j), b = en(i, j + 1), c = en(i + 1, j + 1), d = en(i + 1, j);
      final n = _unidad(_cruz(_resta(c, a), _resta(d, b)));
      final m = ((a.$1 + b.$1 + c.$1 + d.$1) / 4, (a.$2 + b.$2 + c.$2 + d.$2) / 4, (a.$3 + b.$3 + c.$3 + d.$3) / 4);
      return (_punto(n, _resta(m, centro)) < 0) != adentro ? (-n.$1, -n.$2, -n.$3) : n;
    }));
    for (var i = 0; i < filas; i++) {
      for (var j = 0; j < cols; j++) {
        final n = caras[i][j];
        final (color, hecho) = de(i, j);
        int esquina(int di, int dj) {
          var s = (0.0, 0.0, 0.0);
          for (var q = i + di - 1; q <= i + di; q++) {
            for (var r = j + dj - 1; r <= j + dj; r++) {
              if (q < 0 || q >= filas || !cerrada && (r < 0 || r >= cols)) continue;
              final o = caras[q][r % cols];
              if (_punto(o, n) > .6) s = (s.$1 + o.$1, s.$2 + o.$2, s.$3 + o.$3);
            }
          }
          return punto(en(i + di, j + dj), _unidad(s), color, hecho);
        }

        final a = esquina(0, 0), b = esquina(0, 1), c = esquina(1, 1), d = esquina(1, 0);
        tri(a, b, c);
        tri(a, c, d);
      }
    }
  }

  /// Tapa plana de un anillo, mirando hacia [n].
  void tapa(List<P3> a, P3 n, int color, [int hecho = Hecho.mate]) {
    final k = [for (final q in a) punto(q, n, color, hecho)];
    for (var q = 1; q < k.length - 1; q++) {
      tri(k[0], k[q], k[q + 1]);
    }
  }

  /// Un cuadro plano (a, b, c, d en orden) que mira hacia [n]. Con [dibujo], pegado de la hoja de
  /// calcomanías: a es abajo a la izquierda y b abajo a la derecha, según se lee. Se parte en
  /// [pu] por [pv] para que la perspectiva no lo tuerza.
  void cuadro(P3 a, P3 b, P3 c, P3 d, P3 n, int color, {int hecho = Hecho.mate, Rect? dibujo, int pu = 1, int pv = 1}) {
    final m = _unidad(n), k = <int>[];
    for (var j = 0; j <= pv; j++) {
      for (var i = 0; i <= pu; i++) {
        final u = i / pu, v = j / pv;
        double q(double a, double b, double c, double d) => (a + (b - a) * u) * (1 - v) + (d + (c - d) * u) * v;
        k.add(punto((q(a.$1, b.$1, c.$1, d.$1), q(a.$2, b.$2, c.$2, d.$2), q(a.$3, b.$3, c.$3, d.$3)), m, color, hecho, dibujo == null ? 8 : dibujo.left + 1 + (dibujo.width - 2) * u, dibujo == null ? 8 : dibujo.bottom - 1 - (dibujo.height - 2) * v));
      }
    }
    for (var j = 0; j < pv; j++) {
      for (var i = 0; i < pu; i++) {
        final o = j * (pu + 1) + i;
        tri(k[o], k[o + 1], k[o + pu + 2]);
        tri(k[o], k[o + pu + 2], k[o + pu + 1]);
      }
    }
  }

  void caja(double x0, double y0, double z0, double x1, double y1, double z1, int color, {int hecho = Hecho.mate}) {
    cuadro((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (0, 0, -1), color, hecho: hecho);
    cuadro((x1, y0, z1), (x0, y0, z1), (x0, y1, z1), (x1, y1, z1), (0, 0, 1), color, hecho: hecho);
    cuadro((x0, y0, z1), (x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (-1, 0, 0), color, hecho: hecho);
    cuadro((x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0), (1, 0, 0), color, hecho: hecho);
    cuadro((x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1), (0, 1, 0), color, hecho: hecho);
    cuadro((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1), (0, -1, 0), color, hecho: hecho);
  }

  /// Una bola estirada. [media]: solo la mitad de arriba.
  void bola(P3 c, double rx, double ry, double rz, int color, {int hecho = Hecho.mate, int n = 10, bool media = false, int Function(double v)? tinte}) {
    final filas = media ? (n * .35).ceil() : (n * .6).ceil(), k = <List<int>>[];
    for (var i = 0; i <= filas; i++) {
      final a = pi / 2 - i / filas * (media ? pi / 2 : pi);
      k.add([
        for (var j = 0; j < n; j++)
          () {
            final b = j * 2 * pi / n, x = cos(a) * cos(b), y = sin(a), z = cos(a) * sin(b);
            return punto((c.$1 + x * rx, c.$2 + y * ry, c.$3 + z * rz), _unidad((x / rx, y / ry, z / rz)), tinte?.call(y) ?? color, hecho);
          }(),
      ]);
    }
    for (var i = 0; i < filas; i++) {
      for (var j = 0; j < n; j++) {
        final o = (j + 1) % n;
        tri(k[i][j], k[i][o], k[i + 1][o]);
        tri(k[i][j], k[i + 1][o], k[i + 1][j]);
      }
    }
  }

  /// Un tubo que pasa por [camino] con el grueso [radios] en cada punto.
  void tubo(List<P3> camino, List<double> radios, int color, {int hecho = Hecho.mate, int n = 7, int Function(int tramo)? tinte, double chato = 1}) {
    final filas = <List<P3>>[];
    for (var i = 0; i < camino.length; i++) {
      final d = _unidad(_resta(camino[min(i + 1, camino.length - 1)], camino[max(i - 1, 0)]));
      final a = _unidad(_cruz(d, d.$1.abs() > .9 ? const (0, 1, 0) : const (1, 0, 0))), b = _cruz(d, a), c = camino[i], r = radios[i];
      filas.add([
        for (var j = 0; j < n; j++)
          () {
            final g = j * 2 * pi / n, u = cos(g) * r * chato, v = sin(g) * r;
            return (c.$1 + a.$1 * u + b.$1 * v, c.$2 + a.$2 * u + b.$2 * v, c.$3 + a.$3 * u + b.$3 * v);
          }(),
      ]);
    }
    for (var i = 0; i < camino.length - 1; i++) {
      final a = camino[i], b = camino[i + 1];
      final d = _unidad(_resta(b, a));
      final k = [
        for (final (f, q) in [(filas[i], a), (filas[i + 1], b)]) [for (final o in f) punto(o, _unidad(_resta(o, q)), tinte?.call(i) ?? color, hecho)],
      ];
      for (var j = 0; j < n; j++) {
        final o = (j + 1) % n;
        tri(k[0][j], k[0][o], k[1][o]);
        tri(k[0][j], k[1][o], k[1][j]);
      }
      if (i == 0) tapa(filas.first, (-d.$1, -d.$2, -d.$3), tinte?.call(0) ?? color, hecho);
      if (i == camino.length - 2) tapa(filas.last, d, tinte?.call(i) ?? color, hecho);
    }
  }

  List<P3> _aro(double x, double y, double z, double r, int n) => [for (var j = 0; j < n; j++) (x, y + sin(j * 2 * pi / n) * r, z + cos(j * 2 * pi / n) * r)];

  /// El caucho: la banda que rueda, con los bordes redondeados. Va de [x0] a [x1].
  void caucho(double x0, double x1, double y, double z, double r, {int n = 16}) {
    final g = (x1 - x0).abs() * .18, s = (x1 - x0).sign;
    grilla([
      _aro(x0, y, z, r * .86, n),
      _aro(x0 + s * g, y, z, r, n),
      _aro(x1 - s * g, y, z, r, n),
      _aro(x1, y, z, r * .86, n),
    ], ((x0 + x1) / 2, y, z), (_, _) => (0x1c1c20, Hecho.mate));
  }

  /// La cara de una rueda que se ve de lejos: el caucho y el rin, sin rayos.
  void disco(double x, double y, double z, double r, double s, int n) {
    tapa(_aro(x, y, z, r * .88, n), (s, 0, 0), 0x18181c);
    tapa(_aro(x + s * .5, y, z, r * .55, n), (s, 0, 0), 0x7c8088);
  }

  /// La cara de la rueda que mira al costado [s]: el caucho, el rin y sus rayos.
  void rin(double x, double y, double z, double r, double s, {int n = 18, int metal = 0xb4bac2}) {
    void disco(double xx, double radio, int color, int hecho) => tapa(_aro(xx, y, z, radio, n), (s, 0, 0), color, hecho);
    disco(x, r * .88, 0x18181c, Hecho.mate);
    disco(x + s * .5, r * .62, 0x3a3e46, Hecho.mate);
    // Los rayos, uno sí y uno no: al rodar se van corriendo.
    final a = _aro(x + s, y, z, r * .58, 15);
    for (var j = 0; j < 15; j++) {
      final k = [(x + s, y, z), a[j], a[(j + 1) % 15]].map((q) => punto(q, (s, 0, 0), j % 3 << 24 | metal, Hecho.rayo)).toList();
      tri(k[0], k[1], k[2]);
    }
    disco(x + s * 2, r * .2, metal, Hecho.pintura);
  }

  /// El hueco del guardafango encima de una rueda.
  void guardafango(double x, double y, double z, double r, double s) =>
      tapa([for (var j = 0; j <= 14; j++) (x, y + sin(pi * (j / 14 * 1.1 - .05)) * r, z + cos(pi * (j / 14 * 1.1 - .05)) * r)], (s, 0, 0), 0x0e0e12);
}

/// Un corte de carrocería a la distancia [z]: un rectángulo de esquinas redondas.
List<P3> corteCuerpo(double z, double medio, double y0, double y1, {double r = 34, double rAbajo = 20}) => [
  for (final (sx, sy, a0) in const [(1.0, 1.0, 0.0), (-1.0, 1.0, 1.0), (-1.0, -1.0, 2.0), (1.0, -1.0, 3.0)])
    for (var q = 0; q < 4; q++)
      () {
        final k = sy > 0 ? r : rAbajo, a = (a0 + q / 3) * pi / 2;
        return (sx * (medio - k) + cos(a) * k, (sy > 0 ? y1 - k : y0 + k) + sin(a) * k, z);
      }(),
];

/// Un corte de cabina a la altura [y]: lo mismo, pero acostado.
List<P3> corteCabina(double y, double medio, double z0, double z1, {double r = 40}) => [
  for (final (sx, sz, a0) in const [(1.0, 1.0, 0.0), (-1.0, 1.0, 1.0), (-1.0, -1.0, 2.0), (1.0, -1.0, 3.0)])
    for (var q = 0; q < 4; q++)
      () {
        final a = (a0 + q / 3) * pi / 2;
        return (sx * (medio - r) + cos(a) * r, y, (sz > 0 ? z1 - r : z0 + r) + sin(a) * r);
      }(),
];
