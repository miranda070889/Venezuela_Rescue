/// Las figuras del Rally, hechas con código: el auto (el mismo para todos) y lo que se repite por la pista.
/// Cada vértice ocupa 32 bytes: lugar, normal, uv, material y color. En el auto, material.x es de qué es y
/// material.z a qué parte pertenece (para el daño); en lo demás, material.x es la textura más uno.
library;

import 'dart:math';
import 'dart:typed_data';

typedef P3 = (double, double, double);

/// De qué es cada cara del auto (lo entiende el dibujante de MotorRally.kt).
abstract final class M {
  static const pintura = 0, negro = 1, vidrio = 2, stop = 3, farol = 4, metal = 5, placa = 6, goma = 7, rin = 8, hueco = 9;

  /// La pintura blanca de la edición especial (con su M y su 5), su cuero rojo, la camisa azul del piloto y su piel.
  static const especial = 10, cuero = 11, camisa = 12, piel = 13;

  /// Lo de los autos con nombre (autos.dart): el color, y si es esmalte, plástico o vidrio, viene de su hoja pintada.
  static const pintado = 14;

  /// Lo del BMW: los stops ahumados (negros hasta que frena), las luces de policía (siempre encendidas) y la fibra de carbono.
  static const stopAhumado = 15, policiaRoja = 16, policiaAzul = 17, carbono = 18;
}

class MallaRally {
  MallaRally(this.vertices, this.indices);
  final Uint8List vertices;
  final Uint16List indices;
}

class Taller {
  final _v = BytesBuilder(copy: false);
  final _i = <int>[];
  int _n = 0;

  /// Cómo se tuerce hacia atrás o hacia adelante (solo en z) todo lo que se ponga.
  P3 Function(P3)? dobla;

  void _vertice(P3 p, P3 n, double u, double v, int mat, int parte, int color) {
    if (dobla case final g?) {
      const e = .004;
      final q = g(p), dx = (g((p.$1 + e, p.$2, p.$3)).$3 - g((p.$1 - e, p.$2, p.$3)).$3) / (2 * e), dy = (g((p.$1, p.$2 + e, p.$3)).$3 - g((p.$1, p.$2 - e, p.$3)).$3) / (2 * e);
      final dz = max(.2, (g((p.$1, p.$2, p.$3 + e)).$3 - g((p.$1, p.$2, p.$3 - e)).$3) / (2 * e));
      n = unidad((n.$1 - dx / dz * n.$3, n.$2 - dy / dz * n.$3, n.$3 / dz));
      p = q;
    }
    final b = ByteData(32);
    b
      ..setFloat32(0, p.$1, Endian.little)
      ..setFloat32(4, p.$2, Endian.little)
      ..setFloat32(8, p.$3, Endian.little)
      ..setInt8(12, (n.$1 * 127).round().clamp(-127, 127))
      ..setInt8(13, (n.$2 * 127).round().clamp(-127, 127))
      ..setInt8(14, (n.$3 * 127).round().clamp(-127, 127))
      ..setFloat32(16, u, Endian.little)
      ..setFloat32(20, v, Endian.little)
      ..setUint8(24, mat)
      ..setUint8(26, parte)
      ..setUint8(28, color >> 16 & 255)
      ..setUint8(29, color >> 8 & 255)
      ..setUint8(30, color & 255)
      ..setUint8(31, 255);
    _v.add(b.buffer.asUint8List());
    _n++;
  }

  static P3 resta(P3 a, P3 b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
  static P3 cruz(P3 a, P3 b) => (a.$2 * b.$3 - a.$3 * b.$2, a.$3 * b.$1 - a.$1 * b.$3, a.$1 * b.$2 - a.$2 * b.$1);
  static P3 unidad(P3 a) {
    final l = sqrt(a.$1 * a.$1 + a.$2 * a.$2 + a.$3 * a.$3);
    return l < 1e-9 ? (0, 1, 0) : (a.$1 / l, a.$2 / l, a.$3 / l);
  }

  /// Un cuadro a b c d (contra las agujas del reloj visto desde afuera).
  /// Dónde cae [p] en una pared que mira hacia [n], en metros.
  static (double, double) _metros(P3 p, P3 n) {
    if (n.$2.abs() > .75) return (p.$1, p.$3);
    final l = sqrt(n.$1 * n.$1 + n.$3 * n.$3);
    return ((p.$1 * n.$3 - p.$3 * n.$1) / l, p.$2);
  }

  void cuadro(P3 a, P3 b, P3 c, P3 d, int mat, {int parte = 0, int color = 0xffffff, List<P3>? normales, List<(double, double)>? uv}) {
    final n = unidad(cruz(resta(c, a), resta(d, b)));
    final q = [a, b, c, d], i = _n;
    const u = [(0.0, 1.0), (1.0, 1.0), (1.0, 0.0), (0.0, 0.0)];
    for (var k = 0; k < 4; k++) {
      final (s, t) = uv != null ? uv[k] : mat >= _piedra ? _metros(q[k], n) : u[k];
      _vertice(q[k], normales?[k] ?? n, s, t, mat, parte, color);
    }
    _i.addAll([i, i + 1, i + 2, i, i + 2, i + 3]);
  }

  /// Una tela de puntos [filas][columnas], con las normales suavizadas. [mat] dice de qué es cada cuadro (null: no va).
  void tela(List<List<P3>> p, int? Function(int f, int c) mat, {int Function(int f, int c)? parte, int Function(int f, int c)? color, bool alReves = false, (double, double) Function(P3 p)? uv}) {
    final f = p.length, c = p[0].length;
    P3 normal(int i, int j) {
      final a = resta(p[min(f - 1, i + 1)][j], p[max(0, i - 1)][j]), b = resta(p[i][min(c - 1, j + 1)], p[i][max(0, j - 1)]);
      final n = unidad(cruz(a, b));
      return alReves ? (-n.$1, -n.$2, -n.$3) : n;
    }

    final ns = [for (var i = 0; i < f; i++) [for (var j = 0; j < c; j++) normal(i, j)]];
    for (var i = 0; i < f - 1; i++) {
      for (var j = 0; j < c - 1; j++) {
        final m = mat(i, j);
        if (m == null) continue;
        var e = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)];
        if (alReves) e = e.reversed.toList();
        final q = [for (final (a, b) in e) p[a][b]];
        cuadro(q[0], q[1], q[2], q[3], m, parte: parte?.call(i, j) ?? 0, color: color?.call(i, j) ?? 0xffffff, normales: [for (final (a, b) in e) ns[a][b]], uv: uv == null ? null : [for (final x in q) uv(x)]);
      }
    }
  }

  /// Una caja con el centro en [c] y las medidas enteras [m]. [corre]: cuánto se corren hacia atrás los puntos de arriba.
  void caja(P3 c, P3 m, int mat, {int parte = 0, int color = 0xffffff, double corre = 0, double angosta = 1, double inclina = 0, (double, double)? mancha}) {
    P3 p(int x, int y, int z) {
      final s = y > 0 ? angosta : 1.0, dz = z * m.$3 / 2 * s + (y > 0 ? corre : 0);
      return (c.$1 + x * m.$1 / 2 * s, c.$2 + y * m.$2 / 2 + dz * inclina, c.$3 + dz);
    }

    // [mancha]: un solo punto de la hoja pintada para toda la caja.
    final uv = mancha == null ? null : [mancha, mancha, mancha, mancha];
    void q(P3 a, P3 b, P3 d, P3 e) => cuadro(a, b, d, e, mat, parte: parte, color: color, uv: uv);
    q(p(-1, -1, 1), p(1, -1, 1), p(1, 1, 1), p(-1, 1, 1));
    q(p(1, -1, -1), p(-1, -1, -1), p(-1, 1, -1), p(1, 1, -1));
    q(p(1, -1, 1), p(1, -1, -1), p(1, 1, -1), p(1, 1, 1));
    q(p(-1, -1, -1), p(-1, -1, 1), p(-1, 1, 1), p(-1, 1, -1));
    q(p(-1, 1, 1), p(1, 1, 1), p(1, 1, -1), p(-1, 1, -1));
    q(p(-1, -1, -1), p(1, -1, -1), p(1, -1, 1), p(-1, -1, 1));
  }

  /// Un tubo de [a] a [b]; con [tapa], cerrado en [b].
  void tubo(P3 a, P3 b, double r, int lados, int mat, {double? r2, int? tapa, int parte = 0, int color = 0xffffff, int? colorTapa}) {
    final e = unidad(resta(b, a)), u = unidad(cruz(e, e.$2.abs() > .9 ? (1, 0, 0) : (0, 1, 0))), v = cruz(e, u);
    P3 dir(int k) {
      final t = 2 * pi * k / lados, c = cos(t), s = sin(t);
      return (u.$1 * c + v.$1 * s, u.$2 * c + v.$2 * s, u.$3 * c + v.$3 * s);
    }

    P3 en(P3 o, P3 d, double r) => (o.$1 + d.$1 * r, o.$2 + d.$2 * r, o.$3 + d.$3 * r);
    for (var k = 0; k < lados; k++) {
      final p = dir(k), q = dir(k + 1), s = r2 ?? r;
      cuadro(en(a, p, r), en(a, q, r), en(b, q, s), en(b, p, s), mat, parte: parte, color: color, normales: [p, q, q, p], uv: [(k / lados * 3, 0), ((k + 1) / lados * 3, 0), ((k + 1) / lados * 3, 1), (k / lados * 3, 1)]);
      if (tapa != null) cuadro(en(b, p, s), en(b, q, s), b, b, tapa, parte: parte, color: colorTapa ?? color, normales: [e, e, e, e], uv: [(cos(2 * pi * k / lados), sin(2 * pi * k / lados)), (cos(2 * pi * (k + 1) / lados), sin(2 * pi * (k + 1) / lados)), (0, 0), (0, 0)]);
    }
  }

  MallaRally lista() => MallaRally(_v.toBytes(), Uint16List.fromList(_i));
}

double tabla(List<(double, double)> t, double x) {
  if (x <= t.first.$1) return t.first.$2;
  for (var i = 1; i < t.length; i++) {
    if (x > t[i].$1) continue;
    final (x0, y0) = t[i - 1];
    final (x1, y1) = t[i];
    final f = (x - x0) / (x1 - x0), a = i > 1 ? (y1 - t[i - 2].$2) / (x1 - t[i - 2].$1) : (y1 - y0) / (x1 - x0), b = i + 1 < t.length ? (t[i + 1].$2 - y0) / (t[i + 1].$1 - x0) : (y1 - y0) / (x1 - x0), h = x1 - x0;
    final f2 = f * f, f3 = f2 * f;
    return (2 * f3 - 3 * f2 + 1) * y0 + (f3 - 2 * f2 + f) * h * a + (-2 * f3 + 3 * f2) * y1 + (f3 - f2) * h * b;
  }
  return t.last.$2;
}

const ejeDelante = 1.27, ejeAtras = -1.25, radioRueda = .34, anchoVia = .80;

/// La carrocería, con el frente hacia -z y el piso en y = 0.
MallaRally carroceria() {
  final t = Taller();
  const techo = [(-2.06, .97), (-1.98, 1.03), (-1.6, 1.05), (-1.2, 1.02), (-.4, .97), (.5, .97), (.95, .965), (1.4, .90), (1.75, .815), (1.95, .72), (2.06, .60)];
  double ancho(double f) => tabla(const [(-2.06, .80), (-1.9, .87), (-1.4, .905), (-.5, .885), (.4, .885), (1.3, .90), (1.75, .87), (1.95, .80), (2.06, .70)], f);
  double bulto(double f) => .075 * (exp(-pow((f - ejeDelante) / .44, 2).toDouble()) + exp(-pow((f - ejeAtras) / .46, 2).toDouble()));
  double arco(double f) {
    var a = 0.0;
    for (final e in const [ejeDelante, ejeAtras]) {
      final d = f - e;
      if (d.abs() < .43) a = max(a, radioRueda + sqrt(.43 * .43 - d * d) * .98);
    }
    return a;
  }

  final fs = [for (var i = 0; i <= 70; i++) -2.06 + 4.12 * i / 70];
  List<P3> corte(double f) {
    final w = ancho(f), b = bulto(f), y = tabla(techo, f), ar = arco(f), yb = f > 1.5 ? .20 : .23;
    P3 q(double x, double yy) => (x, max(yy, ar), -f);
    return [q(w * .90, yb), q(w * .98 + b * .7, yb + .07), q(w + b, .44), q(w + b, .60), q(w * .985 + b * .8, y - .20), (w * .955 + b * .25, y - .09, -f), (w * .90, y - .03, -f), (w * .76, y, -f), (w * .40, y + .018, -f), (0, y + .024, -f)];
  }

  int parteDe(double f, bool der) => f > 1.0 ? 0 : (f < -1.0 ? 1 : (der ? 3 : 2));
  for (final der in [true, false]) {
    final p = [for (final f in fs) [for (final (x, y, z) in corte(f)) (der ? x : -x, y, z)]];
    t.tela(p, (i, j) => j == 0 ? M.negro : M.pintura, parte: (i, j) => parteDe(fs[i], der), alReves: der);
    // Las tapas de adelante y de atrás.
    for (final (k, atras) in [(0, true), (fs.length - 1, false)]) {
      final c = p[k], z = c[0].$3;
      for (var j = 0; j < c.length - 1; j++) {
        final a = c[j], b = c[j + 1], a0 = (0.0, a.$2, z), b0 = (0.0, b.$2, z);
        final q = der == atras ? [a0, a, b, b0] : [a, a0, b0, b];
        t.cuadro(q[0], q[1], q[2], q[3], (a.$2 + b.$2) / 2 < .36 ? M.negro : M.pintura, parte: atras ? 1 : 0);
      }
    }
    final l = der ? 1.0 : -1.0;
    // El borde de los guardabarros y lo oscuro de adentro.
    for (final e in const [ejeDelante, ejeAtras]) {
      const n = 14;
      final fila = <List<P3>>[];
      for (var k = 0; k <= n; k++) {
        final a = pi * (-.04 + 1.08 * k / n), f = e + cos(a) * .43, y = radioRueda + sin(a) * .42, w = ancho(f) + bulto(f);
        fila.add([(l * (w - .30), y - .01, -f), (l * (w + .035), y, -f), (l * (w + .04), radioRueda + sin(a) * .475, -(e + cos(a) * .485)), (l * (w - .02), radioRueda + sin(a) * .52, -(e + cos(a) * .53))]);
      }
      t.tela(fila, (i, j) => j == 0 ? M.hueco : M.negro, alReves: !der, parte: (i, j) => e > 0 ? 0 : 1);
      t.caja((l * .55, .42, -e), (.02, .62, .92), M.hueco);
      // Faldón contra el barro.
      t.caja((l * .80, .20, -(e - .50)), (.24, .26, .02), M.negro);
    }
    t.caja((l * .90, .235, 0), (.07, .09, 1.62), M.negro);
    t.caja((l * 1.0, 1.055, -.60), (.20, .12, .10), M.pintura, parte: der ? 3 : 2, corre: .02, angosta: .85);
    t.caja((l * .90, 1.02, -.60), (.10, .03, .05), M.negro);
    // Las luces de atrás: finas y largas, con una segunda línea debajo que entra hacia la placa.
    t.caja((l * .62, .885, 2.045), (.44, .034, .05), M.stop, parte: 1);
    t.caja((l * .60, .835, 2.052), (.36, .018, .04), M.stop, parte: 1);
    t.caja((l * .835, .862, 1.985), (.055, .075, .12), M.stop, parte: 1);
    t.caja((l * .61, .86, 2.03), (.50, .125, .05), M.negro, parte: 1);
    t.caja((l * .70, .50, 2.045), (.16, .03, .04), M.stop, parte: 1);
    // Los faros.
    t.caja((l * .575, .655, -2.0), (.30, .085, .12), M.farol, parte: 0, corre: .05);
    t.caja((l * .56, .645, -1.985), (.38, .13, .12), M.negro, parte: 0, corre: .05);
    t.caja((l * .55, .36, -2.055), (.17, .07, .05), M.farol, parte: 0);
    // Escapes, y soportes y tapas del alerón.
    t.tubo((l * .46, .30, 1.98), (l * .46, .30, 2.17), .058, 12, M.metal, tapa: M.hueco);
    t.caja((l * .46, 1.25, 1.80), (.03, .46, .13), M.negro, corre: .10, angosta: .85);
    t.caja((l * 1.0, 1.50, 1.93), (.025, .16, .34), M.negro, corre: .03);
    t.caja((l * .30, 1.005, -1.30), (.16, .03, .22), M.negro, corre: .02);
  }
  // La cabina.
  const alto = [(-1.74, 1.045), (-1.45, 1.155), (-1.05, 1.31), (-.7, 1.385), (-.2, 1.405), (.12, 1.375), (.45, 1.22), (.98, .97)];
  final gs = [for (var i = 0; i <= 34; i++) -1.74 + 2.72 * i / 34];
  for (final der in [true, false]) {
    final l = der ? 1.0 : -1.0;
    final p = [
      for (final f in gs)
        () {
          final y0 = tabla(techo, f) - .04, y1 = max(y0 + .015, tabla(alto, f)), h = y1 - y0;
          final wb = tabla(const [(-1.74, .70), (-1.2, .78), (0, .80), (.98, .74)], f), wr = tabla(const [(-1.74, .66), (-1.0, .60), (0, .61), (.98, .70)], f);
          double x(double k) => wb + (wr - wb) * k;
          return [(l * wb, y0, -f), (l * x(.14), y0 + h * .14, -f), (l * x(.80), y0 + h * .80, -f), (l * x(.95), y0 + h * .955, -f), (l * (x(1) - .05), y1 - .003, -f), (l * wr * .5, y1 + .008, -f), (0.0, y1 + .012, -f)];
        }(),
    ];
    t.tela(
      p,
      (i, j) {
        final f = (gs[i] + gs[i + 1]) / 2;
        if (j == 1) return f > -1.28 && f < .62 && (f + .32).abs() > .05 ? M.vidrio : ((f + .32).abs() <= .05 ? M.negro : M.pintura);
        if (j >= 4) return (f > .10 && f < .93) || (f < -.98 && f > -1.70) ? M.vidrio : M.pintura;
        return f > .75 || f < -1.62 ? M.negro : M.pintura;
      },
      parte: (i, j) => j >= 4 ? (gs[i] > 0 ? 0 : 1) : (der ? 3 : 2),
      alReves: der,
      uv: (q) => (q.$1 * .5 + .5, (q.$2 - .95) * 1.3 + q.$3.abs() * .2),
    );
  }
  // El alerón grande, la toma de aire del techo y la del capó.
  t.caja((0, 1.50, 1.92), (2.0, .035, .32), M.negro, inclina: .16);
  t.caja((0, 1.565, 2.09), (1.98, .05, .03), M.negro);
  t.caja((0, 1.445, .02), (.42, .085, .42), M.pintura, corre: .06, angosta: .86);
  t.caja((0, 1.445, -.20), (.36, .06, .02), M.hueco);
  t.caja((0, .945, -1.12), (.46, .06, .30), M.negro, corre: .06, angosta: .8);
  // Atrás: la placa, su marco y el difusor. Adelante: la parrilla y el labio.
  t.caja((0, .715, 2.05), (.70, .235, .05), M.negro, parte: 1);
  t.cuadro((-.315, .625, 2.085), (.315, .625, 2.085), (.315, .805, 2.085), (-.315, .805, 2.085), M.placa, parte: 1);
  t.caja((0, .29, 2.05), (1.30, .17, .14), M.negro, parte: 1, corre: -.03);
  for (final x in const [-.28, -.10, .10, .28]) {
    t.caja((x, .24, 2.10), (.018, .13, .16), M.negro, parte: 1);
  }
  t.caja((0, .47, -2.05), (1.0, .17, .05), M.negro, parte: 0);
  t.caja((0, .645, -2.03), (.62, .07, .06), M.negro, parte: 0);
  t.caja((0, .20, -2.03), (1.5, .05, .22), M.negro, parte: 0);
  t.cuadro((-.8, .23, -2.0), (.8, .23, -2.0), (.8, .23, 2.0), (-.8, .23, 2.0), M.hueco);
  return t.lista();
}

/// El piloto de la edición especial, sentado en [px] y recostado en su asiento, con las manos en el volante.
void _piloto(Taller t, double px) {
  // Una bola (o un óvalo) con centro [c] y radios [r]; [mat] recibe la fila (de abajo arriba) y la columna (0 = adelante).
  void bola(P3 c, P3 r, int Function(int i, int j) mat, {int filas = 8, int lados = 12}) {
    P3 en(double a, double b) => (cos(b) * sin(a), sin(b), -cos(b) * cos(a));
    for (var i = 0; i < filas; i++) {
      for (var j = 0; j < lados; j++) {
        final a = 2 * pi * (j - .5) / lados, b = -pi / 2 + pi * i / filas, da = 2 * pi / lados, db = pi / filas;
        final n = [en(a, b), en(a + da, b), en(a + da, b + db), en(a, b + db)];
        final q = [for (final d in n) (c.$1 + d.$1 * r.$1, c.$2 + d.$2 * r.$2, c.$3 + d.$3 * r.$3)];
        t.cuadro(q[0], q[1], q[2], q[3], mat(i, j), normales: n);
      }
    }
  }

  // El torso: cintura angosta, pecho y hombros anchos, echado hacia atrás. (alto, fondo, medio ancho, medio grueso)
  const torso = [(.50, .42, .13, .10), (.60, .43, .112, .09), (.70, .46, .135, .10), (.80, .50, .175, .112), (.87, .53, .205, .105), (.915, .55, .18, .09), (.945, .56, .10, .075), (.965, .565, .05, .05)];
  t.tela([
    for (final (y, z, ancho, grueso) in torso) [for (var k = 0; k <= 16; k++) (px + ancho * sin(2 * pi * k / 16), y, z - grueso * cos(2 * pi * k / 16))],
  ], (i, j) => M.camisa);

  // El volante, inclinado, con su columna.
  P3 aro(double a) => (px + .115 * cos(a), .80 + .10 * sin(a), .04 - .04 * sin(a));
  for (var k = 0; k < 16; k++) {
    t.tubo(aro(2 * pi * k / 16), aro(2 * pi * (k + 1) / 16), .019, 6, M.negro);
  }
  t.tubo((px, .72, -.12), aro(-pi / 2), .016, 5, M.metal);
  t.tubo((px, .72, -.12), (px, .80, .04), .022, 6, M.negro);

  // Los brazos doblados: hombro, codo y mano con guante.
  for (final l in const [-1.0, 1.0]) {
    final hombro = (px + l * .185, .875, .535), codo = (px + l * .255, .725, .31), mano = (px + l * .105, .845, .035);
    bola(hombro, (.072, .066, .07), (i, j) => M.camisa);
    t.tubo(hombro, codo, .058, 10, M.camisa, r2: .045);
    bola(codo, (.047, .047, .047), (i, j) => M.camisa, filas: 6, lados: 10);
    t.tubo(codo, mano, .045, 10, M.camisa, r2: .030);
    bola(mano, (.042, .038, .048), (i, j) => M.negro, filas: 6, lados: 8);
  }

  // El cuello, el pañuelo rojo y la cabeza, que apoya en el asiento.
  t.tubo((px, .94, .565), (px, 1.02, .57), .045, 10, M.piel);
  t.tubo((px, .945, .563), (px, .975, .567), .068, 12, M.cuero, r2: .052);
  // Casco abierto: se ven la cara y los lentes; blanco con su raya roja y la correa de los lentes.
  bola((px, 1.085, .575), (.132, .14, .145), (i, j) {
    final adelante = j <= 2 || j >= 14;
    if (i == 6) return M.negro;
    if (adelante && i >= 3 && i <= 5) return M.piel;
    return j == 0 || j == 8 ? M.cuero : M.especial;
  }, filas: 12, lados: 16);
}

/// La carrocería de la edición especial blanca, al estilo del Mach 5: descapotable, con los guardabarros en punta
/// adelante y dos aletas atrás. Ocupa lo mismo que la otra, así que no lleva ventaja ni desventaja.
MallaRally carroceriaEspecial() {
  final t = Taller();
  // De atrás (negativo) hacia el frente: lo ancho, lo alto de los guardabarros y lo alto del centro.
  const anchos = [(-2.06, .78), (-1.7, .92), (-1.25, .975), (-.7, .86), (0.0, .83), (.7, .87), (1.27, .975), (1.7, .92), (2.0, .78), (2.08, .70)];
  const lomos = [(-2.06, .74), (-1.7, .87), (-1.25, .93), (-.7, .77), (0.0, .70), (.6, .77), (1.27, .92), (1.7, .76), (2.0, .55), (2.08, .46)];
  const medios = [(-2.06, .68), (-1.6, .80), (-1.0, .84), (-.2, .82), (.45, .83), (.9, .74), (1.4, .60), (1.8, .47), (2.08, .36)];
  double arco(double f) {
    var a = 0.0;
    for (final e in const [ejeDelante, ejeAtras]) {
      final d = f - e;
      if (d.abs() < .43) a = max(a, radioRueda + sqrt(.43 * .43 - d * d) * .98);
    }
    return a;
  }

  bool cabina(double f) => f > -.80 && f < .30;
  final fs = [for (var i = 0; i <= 70; i++) -2.06 + 4.14 * i / 70];
  List<P3> corte(double f) {
    final w = tabla(anchos, f), lomo = tabla(lomos, f), medio = tabla(medios, f), ar = arco(f), abierta = cabina(f);
    P3 borde(double x, double y) => (x, max(y, ar), -f);
    P3 dentro(double x, double y) => (x, abierta ? .50 : y, -f);
    return [
      borde(w * .90, .23), borde(w * .98, .30), borde(w, .43), borde(w * .99, lomo - .14), borde(w * .91, lomo - .035), borde(w * .76, lomo), borde(w * .62, lomo - .025),
      (w * .50, abierta ? lomo - .03 : (lomo + medio) / 2 - .02, -f), dentro(w * .42, medio), dentro(w * .20, medio + .015), dentro(0, medio + .02), //
    ];
  }

  int parteDe(double f, bool der) => f > 1.0 ? 0 : (f < -1.0 ? 1 : (der ? 3 : 2));
  for (final der in [true, false]) {
    final l = der ? 1.0 : -1.0, lado = der ? 3 : 2;
    final p = [for (final f in fs) [for (final (x, y, z) in corte(f)) (l * x, y, z)]];
    t.tela(p, (i, j) => j == 0 ? M.negro : (j >= 7 && cabina((fs[i] + fs[i + 1]) / 2) ? M.cuero : M.especial), parte: (i, j) => parteDe(fs[i], der), alReves: der);
    for (final (k, atras) in [(0, true), (fs.length - 1, false)]) {
      final c = p[k], z = c[0].$3;
      for (var j = 0; j < c.length - 1; j++) {
        final a = c[j], b = c[j + 1], a0 = (0.0, a.$2, z), b0 = (0.0, b.$2, z);
        final q = der == atras ? [a0, a, b, b0] : [a, a0, b0, b];
        t.cuadro(q[0], q[1], q[2], q[3], (a.$2 + b.$2) / 2 < .34 ? M.negro : M.especial, parte: atras ? 1 : 0);
      }
    }
    // El borde de los guardabarros y lo oscuro de adentro.
    for (final e in const [ejeDelante, ejeAtras]) {
      final fila = <List<P3>>[];
      for (var k = 0; k <= 14; k++) {
        final a = pi * (-.04 + 1.08 * k / 14), f = e + cos(a) * .43, y = radioRueda + sin(a) * .42, w = tabla(anchos, f);
        fila.add([(l * (w - .30), y - .01, -f), (l * (w + .02), y, -f), (l * (w + .025), radioRueda + sin(a) * .475, -(e + cos(a) * .485)), (l * (w - .03), radioRueda + sin(a) * .51, -(e + cos(a) * .52))]);
      }
      t.tela(fila, (i, j) => j == 0 ? M.hueco : M.especial, alReves: !der, parte: (i, j) => e > 0 ? 0 : 1);
      t.caja((l * .55, .42, -e), (.02, .62, .92), M.hueco);
    }
    // Las dos puntas de adelante, con su faro encima, y el tubo cromado de abajo.
    t.tubo((l * .66, .42, -1.92), (l * .62, .36, -2.22), .17, 12, M.especial, r2: .03, tapa: M.especial);
    t.caja((l * .66, .585, -1.90), (.22, .075, .14), M.farol, parte: 0, corre: .06, angosta: .8);
    t.tubo((l * .88, .25, -.78), (l * .88, .25, .76), .05, 8, M.metal, tapa: M.metal, parte: lado);
    // Las aletas de atrás.
    for (final g in const [0.0, .045]) {
      t.cuadro((l * (.70 + g), .86, 1.20), (l * (.74 + g), .78, 2.00), (l * (.86 + g), 1.25, 2.20), (l * (.82 + g), 1.20, 1.90), M.especial, parte: 1);
    }
    t.cuadro((l * .82, 1.20, 1.90), (l * .865, 1.20, 1.90), (l * .905, 1.25, 2.20), (l * .86, 1.25, 2.20), M.cuero, parte: 1);
    // Los apoyacabezas, el asiento y las luces y escapes de atrás.
    t.tubo((l * .21, .83, .84), (l * .21, .81, 1.55), .115, 12, M.especial, r2: .02, tapa: M.especial, parte: 1);
    t.caja((l * .21, .87, .83), (.23, .15, .08), M.cuero);
    t.caja((l * .21, .66, .66), (.27, .34, .14), M.cuero, corre: .06, angosta: .86);
    t.caja((l * .55, .64, 2.065), (.30, .06, .04), M.stop, parte: 1);
    t.tubo((l * .42, .31, 1.98), (l * .42, .31, 2.18), .065, 12, M.metal, tapa: M.hueco);
  }
  // El parabrisas envolvente, con su filo cromado.
  final vidrio = [
    [for (var k = 0; k <= 10; k++) (-.45 + .09 * k, .80, -(.38 - .18 * pow((k - 5) / 5, 4)))],
    [for (var k = 0; k <= 10; k++) ((-.45 + .09 * k) * .86, 1.06 - .11 * pow((k - 5) / 5, 2), -(.22 - .18 * pow((k - 5) / 5, 4)))],
  ];
  t.tela(vidrio, (i, j) => M.vidrio);
  for (var k = 0; k < 10; k++) {
    t.tubo(vidrio[1][k], vidrio[1][k + 1], .016, 5, M.metal);
  }
  t.caja((-.20, .74, -.14), (.24, .06, .07), M.negro);
  _piloto(t, -.21);
  // La punta del medio, la toma de aire, el difusor, la placa y el piso.
  t.tubo((0, .30, -2.02), (0, .27, -2.20), .14, 12, M.especial, r2: .02, tapa: M.especial);
  t.caja((0, .24, -2.06), (.62, .07, .07), M.hueco, parte: 0);
  t.caja((0, .27, 2.04), (1.20, .13, .13), M.negro, parte: 1);
  t.caja((0, .49, 2.055), (.69, .225, .04), M.metal, parte: 1);
  t.cuadro((-.315, .40, 2.085), (.315, .40, 2.085), (.315, .58, 2.085), (-.315, .58, 2.085), M.placa, parte: 1);
  t.cuadro((-.8, .23, -2.0), (.8, .23, -2.0), (.8, .23, 2.0), (-.8, .23, 2.0), M.hueco);
  return t.lista();
}

/// Una rueda, con el eje en x y la cara de afuera hacia +x.
MallaRally rueda() {
  final t = Taller();
  const r = radioRueda, w = .12;
  t.tubo((-w, 0, 0), (w * .7, 0, 0), r, 22, M.goma);
  t.tubo((w * .7, 0, 0), (w, 0, 0), r, 22, M.goma, r2: r * .93);
  t.tubo((w, 0, 0), (w * 1.02, 0, 0), r * .93, 22, M.goma, r2: r * .72);
  t.tubo((w * .75, 0, 0), (w * .76, 0, 0), r * .74, 22, M.rin, tapa: M.rin);
  return t.lista();
}

/// Lo que se repite por la pista. El orden es el de [Cosa].
/// Media vuelta del túnel, del piso al techo (a lo ancho, a lo alto).
const _tubo = <(double, double)>[(6.72, -.4), (6.64, 1.2), (6.55, 3.0), (5.9, 4.5), (4.3, 5.7), (2.2, 6.35), (0.0, 6.55)];

enum Cosa { riel, cerca, roca, flecha, cono, llantas, arco, tronco, tunel, boca, palmera, casa, molino, baliza, porton, pancarta, pancarta2, desvio, publico, paca, lenos, mojon, vina, pretil, senalGira, senalDerecho, pino, abedul, fachadaA, fachadaB, fachadaC, fachadaD, fachadaE, fachadaF, fachadaG, fachadaH, baranda, arcoTriunfo, obelisco, fuente, iglesia, puerta, tajamar, farola, farolPie, lamina, goma }

const _tierra = 1, _roca = 4, _liso = 0;

/// Lo pintado en la hoja de las fachadas (assets/rally/fachadas.webp): ocho frentes de 4 m de ancho por 16 de alto.
const _pintado = 40;

/// La piedra cortada de la ciudad: el dibujante la saca de la medida en metros, así que no se estira.
const _piedra = 41;

/// Letras de cinco por siete, para las telas.
const _letras = {
  'R': ['1111.', '1...1', '1...1', '1111.', '1.1..', '1..1.', '1...1'],
  'A': ['.111.', '1...1', '1...1', '11111', '1...1', '1...1', '1...1'],
  'L': ['1....', '1....', '1....', '1....', '1....', '1....', '11111'],
  'Y': ['1...1', '1...1', '.1.1.', '..1..', '..1..', '..1..', '..1..'],
  'T': ['11111', '..1..', '..1..', '..1..', '..1..', '..1..', '..1..'],
  'U': ['1...1', '1...1', '1...1', '1...1', '1...1', '1...1', '.111.'],
  'B': ['1111.', '1...1', '1...1', '1111.', '1...1', '1...1', '1111.'],
  'O': ['.111.', '1...1', '1...1', '1...1', '1...1', '1...1', '.111.'],
};

/// Una tela de cuatro metros a lo largo de -z, amarrada a sus estacas, con el letrero hacia +x.
void _tela(Taller t, String texto, int fondo, int tinta) {
  for (final z in const [-.05, -2.0, -3.95]) {
    t.caja((-.05, .6, z), (.06, 1.3, .06), _tierra, color: 0x9c8064);
  }
  // La tela se comba un poco entre las estacas.
  double comba(double z) => .05 * sin(pi * z.abs() / 1.95).abs();
  const n = 8;
  for (var k = 0; k < n; k++) {
    final a = -4.0 * k / n, b = -4.0 * (k + 1) / n;
    t.cuadro((comba(a), .28, a), (comba(b), .28, b), (comba(b), 1.18, b), (comba(a), 1.18, a), _liso, color: fondo);
  }
  const p = .1;
  final ancho = texto.length * 6 * p - p;
  for (final (i, l) in texto.split('').indexed) {
    for (final (f, fila) in _letras[l]!.indexed) {
      for (var c = 0; c < 5; c++) {
        if (fila[c] != '1') continue;
        var h = c;
        while (h < 4 && fila[h + 1] == '1') {
          h++;
        }
        final z0 = -(4 - ancho) / 2 - (i * 6 + c) * p, z1 = z0 - (h - c + 1) * p, y = 1.07 - f * p;
        t.cuadro((comba(z0) + .015, y - p, z0), (comba(z1) + .015, y - p, z1), (comba(z1) + .015, y, z1), (comba(z0) + .015, y, z0), _liso, color: tinta);
        c = h;
      }
    }
  }
}

/// Cuatro metros de casa de la ciudad a lo largo de -z, con el frente hacia +x: el frente pintado ([cual], de la hoja), y con bulto lo
/// que sobresale: la cornisa, los balcones, el toldo, la buhardilla y el techo. [h]: hasta dónde llega la pared.
void _fachada(Taller t, int cual, double h, int piedra, {List<double> balcones = const [], double? corrido, int? toldo, bool teja = false, bool chimenea = false}) {
  void frente(double x, double z0, double z1, double y0, double y1, int c, [int mat = _liso]) => t.cuadro((x, y0, z0), (x, y0, z1), (x, y1, z1), (x, y1, z0), mat, color: c);
  final u0 = (cual + .004) / 8, u1 = (cual + .996) / 8, sombra = _mezcla(piedra, 0x000000, .12);
  t.cuadro((0, 0, 0), (0, 0, -4), (0, h, -4), (0, h, 0), _pintado, uv: [(u0, 1), (u1, 1), (u1, 1 - h / 16), (u0, 1 - h / 16)]);
  frente(.05, 0, -4, -3, .32, _mezcla(piedra, 0x000000, .34), _piedra);
  // Los costados, que se ven donde la casa de al lado es más baja. Un pelo hacia adentro: en las esquinas quedan detrás del
  // frente de la otra calle, y no se pelean.
  // Con ventanas, como el frente (el de la puerta, sin tienda): en las esquinas y en las puntas entre dos calles se ven enteros.
  final liso = cual | 1, v0 = (liso + .004) / 8, v1 = (liso + .996) / 8, alto = 1 - h / 16;
  void costado(P3 a, P3 b) {
    t.cuadro((a.$1, 0, a.$3), (b.$1, 0, b.$3), (b.$1, h, b.$3), (a.$1, h, a.$3), _pintado, uv: [(v0, 1), (v1, 1), (v1, alto), (v0, alto)], color: 0xe6e6e6);
    t.cuadro((a.$1, -9, a.$3), (b.$1, -9, b.$3), (b.$1, 0, b.$3), (a.$1, 0, a.$3), _piedra, color: sombra);
  }

  costado((-4.6, 0, -.05), (-.02, 0, -.05));
  costado((-.02, 0, -3.95), (-4.6, 0, -3.95));
  costado((-4.6, 0, -4), (-4.6, 0, 0));
  // La cornisa: dos cantos, uno más salido.
  t.caja((.10, h - .22, -2), (.22, .22, 4), _liso, color: _mezcla(piedra, 0x000000, .10));
  t.caja((.17, h - .02, -2), (.40, .18, 4), _liso, color: _mezcla(piedra, 0xffffff, .22));
  if (teja) {
    t.cuadro((.42, h + .02, 0), (.42, h + .02, -4), (-2.3, h + 1.9, -4), (-2.3, h + 1.9, 0), _roca, color: 0xb0725a);
    t.cuadro((-2.3, h + 1.9, 0), (-2.3, h + 1.9, -4), (-4.6, h + .2, -4), (-4.6, h + .2, 0), _roca, color: 0x9a6350);
    for (final z in const [-.05, -3.95]) {
      t.cuadro((-4.6, h, z), (.1, h, z), (-2.3, h + 1.88, z), (-2.3, h + 1.88, z), _liso, color: sombra);
    }
  } else {
    // La mansarda de zinc, con su ventana.
    t.cuadro((.05, h + .07, 0), (.05, h + .07, -4), (-.95, h + 2.7, -4), (-.95, h + 2.7, 0), _roca, color: 0x7c8692);
    t.cuadro((-.95, h + 2.7, 0), (-.95, h + 2.7, -4), (-4.6, h + 3.2, -4), (-4.6, h + 3.2, 0), _roca, color: 0x8a939d);
    for (final z in const [-.05, -3.95]) {
      t.cuadro((-4.6, h, z), (.05, h, z), (-.95, h + 2.7, z), (-4.6, h + 3.2, z), _liso, color: 0x6a727c);
    }
    for (final z in const [-1.0, -3.0]) {
      t.caja((-.42, h + 1.10, z), (.95, 1.75, 1.05), _liso, color: 0xd8cfbe);
      t.caja((-.38, h + 2.05, z), (1.12, .16, 1.25), _liso, color: 0x5f6873);
      frente(.075, z + .36, z - .36, h + .45, h + 1.80, 0x1b222b);
      frente(.085, z + .03, z - .03, h + .45, h + 1.80, 0xe9e4d8);
      frente(.085, z + .36, z - .36, h + 1.10, h + 1.15, 0xe9e4d8);
    }
  }
  if (chimenea) {
    t.caja((-2.6, h + (teja ? 2.0 : 3.6), -.55), (.7, 1.9, .9), _roca, color: 0xc08a6a);
    for (final z in const [-.35, -.75]) {
      t.caja((-2.6, h + (teja ? 3.15 : 4.75), z), (.2, .4, .2), _liso, color: 0xa85a3c);
    }
  }
  // Los balcones: la losa y el pasamanos; los barrotes van pintados detrás y unos pocos de verdad.
  void balcon(double y, double z0, double z1, double sale) {
    final m = (z0 + z1) / 2, l = z0 - z1;
    t.caja((sale / 2, y - .07, m), (sale, .13, l), _liso, color: _mezcla(piedra, 0xffffff, .12));
    t.caja((sale - .03, y + .94, m), (.05, .05, l), _liso, color: 0x15171b);
    t.caja((sale - .03, y + .10, m), (.03, .03, l), _liso, color: 0x15171b);
    for (var q = 0, n = (l / .20).round(); q <= n; q++) {
      frente(sale - .03, z0 - l * q / n + .013, z0 - l * q / n - .013, y, y + .94, 0x15171b);
    }
  }

  if (corrido != null) balcon(corrido, 0, -4, .62);
  for (final y in balcones) {
    balcon(y, -.35, -1.65, .38);
    balcon(y, -2.35, -3.65, .38);
  }
  if (toldo != null) {
    // A rayas, con su falda.
    for (var q = 0; q < 8; q++) {
      final z = -.15 - q * .4625, c = q.isEven ? toldo : 0xe8dfcc;
      t.cuadro((1.25, 2.50, z), (1.25, 2.50, z - .4625), (.06, 3.15, z - .4625), (.06, 3.15, z), _liso, color: c);
      t.cuadro((1.25, 2.28, z), (1.25, 2.28, z - .4625), (1.25, 2.50, z - .4625), (1.25, 2.50, z), _liso, color: c);
    }
  }
}

int _mezcla(int a, int b, double f) {
  int k(int s) => ((a >> s & 255) + ((b >> s & 255) - (a >> s & 255)) * f).round() << s;
  return k(16) | k(8) | k(0);
}

MallaRally cosa(Cosa c) {
  final t = Taller();
  switch (c) {
    case Cosa.riel: // Cuatro metros a lo largo de -z, desde el origen.
      const perfil = [(.0, .46), (.07, .52), (.0, .60), (.0, .64), (.07, .72), (.0, .78)];
      t.tela([for (final z in [0.0, -4.0]) [for (final (x, y) in perfil) (x, y, z)]], (i, j) => _liso, color: (i, j) => 0xa9adb0, alReves: true);
      t.tela([for (final z in [0.0, -4.0]) [for (final (x, y) in perfil) (x - .02, y, z)]], (i, j) => _liso, color: (i, j) => 0x6f7376);
      t.caja((-.08, .36, -2), (.09, .80, .12), _liso, color: 0x777b7e);
    case Cosa.cerca:
      for (final y in const [.45, .82]) {
        t.caja((0, y, -2), (.05, .13, 4.02), _tierra, color: 0xb89a78);
      }
      for (final z in const [-.4, -2.4]) {
        t.caja((-.06, .42, z), (.12, 1.08, .12), _tierra, color: 0x9c8064);
      }
    case Cosa.roca:
      final azar = Random(4), g = (1 + sqrt(5)) / 2;
      var ps = [for (final a in const [-1.0, 1.0]) for (final b in [-g, g]) ...[(0.0, a, b), (a, b, 0.0), (b, 0.0, a)]].map(Taller.unidad).toList();
      var ts = <(P3, P3, P3)>[
        for (var i = 0; i < 12; i++)
          for (var j = i + 1; j < 12; j++)
            for (var k = j + 1; k < 12; k++)
              if ([(i, j), (j, k), (i, k)].every((e) {
                final d = Taller.resta(ps[e.$1], ps[e.$2]);
                return d.$1 * d.$1 + d.$2 * d.$2 + d.$3 * d.$3 < 1.3;
              }))
                (ps[i], ps[j], ps[k]),
      ];
      P3 medio(P3 a, P3 b) => Taller.unidad((a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3));
      ts = [for (final (a, b, d) in ts) ...[(a, medio(a, b), medio(a, d)), (b, medio(a, b), medio(b, d)), (d, medio(a, d), medio(b, d)), (medio(a, b), medio(b, d), medio(a, d))]];
      final cortes = [for (var k = 0; k < 13; k++) (Taller.unidad((azar.nextDouble() - .5, azar.nextDouble() - .4, azar.nextDouble() - .5)), .72 + azar.nextDouble() * .2)];
      P3 forma(P3 p) {
        var r = 1.12;
        for (final (n, d) in cortes) {
          final q = p.$1 * n.$1 + p.$2 * n.$2 + p.$3 * n.$3;
          if (q > .1) r = min(r, d / q);
        }
        return (p.$1 * r * 1.1, p.$2 * r * .85 + .25, p.$3 * r);
      }
      for (final (a, b, d) in ts) {
        var q = [forma(a), forma(b), forma(d)];
        final n = Taller.cruz(Taller.resta(q[1], q[0]), Taller.resta(q[2], q[0]));
        if (n.$1 * a.$1 + n.$2 * a.$2 + n.$3 * a.$3 < 0) q = [q[0], q[2], q[1]];
        final m = Taller.unidad(Taller.cruz(Taller.resta(q[1], q[0]), Taller.resta(q[2], q[0])));
        P3 suave(P3 p) => Taller.unidad((m.$1 + p.$1 * .5, m.$2 + p.$2 * .5, m.$3 + p.$3 * .5));
        t.cuadro(q[0], q[1], q[2], q[2], _roca, normales: [for (final p in [q[0], q[1], q[2], q[2]]) suave(p)], uv: [for (final p in [q[0], q[1], q[2], q[2]]) (p.$1 * .5 + p.$3 * .3, p.$2 * .5 + p.$3 * .4)]);
      }
    case Cosa.flecha: // Un cartel con la flecha hacia +x, que mira a +z.
      t.caja((0, .5, 0), (.09, 1.2, .07), _tierra, color: 0x9c8064);
      t.caja((0, 1.25, .03), (1.5, .62, .05), _liso, color: 0xd42a1e);
      for (final x in const [-.42, .02, .46]) {
        t.cuadro((x - .16, 1.0, .06), (x, 1.0, .06), (x + .18, 1.25, .06), (x + .02, 1.25, .06), _liso, color: 0xf6f2ea);
        t.cuadro((x + .02, 1.25, .06), (x + .18, 1.25, .06), (x, 1.5, .06), (x - .16, 1.5, .06), _liso, color: 0xf6f2ea);
      }
    case Cosa.senalGira || Cosa.senalDerecho: // El aviso de un cruce, que mira a +z: panel azul con la flecha blanca (hacia +x, o derecho).
      for (final x in const [-.62, .62]) {
        t.caja((x, 1.0, 0), (.08, 2.2, .08), _liso, color: 0x8d9398);
      }
      t.caja((0, 2.15, .04), (1.9, 1.62, .05), _liso, color: 0xf4f6f8);
      t.caja((0, 2.15, .06), (1.78, 1.50, .05), _liso, color: 0x1450b4);
      void blanco(double x0, double y0, double x1, double y1) => t.cuadro((x0, y0, .10), (x1, y0, .10), (x1, y1, .10), (x0, y1, .10), _liso, color: 0xffffff);
      if (c == Cosa.senalGira) {
        blanco(-.52, 1.54, -.28, 2.42);
        blanco(-.28, 2.18, .22, 2.42);
        t.cuadro((.22, 1.96, .10), (.70, 2.30, .10), (.22, 2.64, .10), (.22, 1.96, .10), _liso, color: 0xffffff);
      } else {
        blanco(-.12, 1.54, .12, 2.36);
        t.cuadro((-.36, 2.30, .10), (.36, 2.30, .10), (0, 2.80, .10), (-.36, 2.30, .10), _liso, color: 0xffffff);
      }
      // La franja amarilla de abajo: ojo, cruce.
      t.caja((0, 1.18, .04), (1.9, .22, .05), _liso, color: 0xffc21c);
    case Cosa.baliza: // Una estaca blanca con la punta roja, que de noche alumbra (la parte 1).
      t.caja((0, .42, 0), (.12, .90, .12), _liso, color: 0xf0ede4);
      t.caja((0, .97, 0), (.14, .22, .14), _liso, color: 0xe0261a, parte: 1);
    case Cosa.cono:
      t.caja((0, .03, 0), (.46, .06, .46), _liso, color: 0x26262a);
      const r = [.17, .125, .09, .03], y = [.06, .32, .50, .78];
      for (var k = 0; k < 3; k++) {
        t.tubo((0, y[k], 0), (0, y[k + 1], 0), r[k], 10, _liso, r2: r[k + 1], color: k == 1 ? 0xf4f0e8 : 0xf0560e);
      }
    case Cosa.llantas:
      for (var k = 0; k < 4; k++) {
        final c = k.isEven ? 0x232326 : 0xd9d5cc, y = k * .21;
        t.tubo((0, y, 0), (0, y + .10, 0), .33, 12, _liso, r2: .39, color: c);
        t.tubo((0, y + .10, 0), (0, y + .205, 0), .39, 12, _liso, r2: .33, color: c);
      }
      t.tubo((0, .82, 0), (0, .83, 0), .33, 12, _liso, tapa: _liso, color: 0x18181a);
    case Cosa.arco: // Salida y meta: 16 metros de ancho.
      for (final x in const [-8.0, 8.0]) {
        t.caja((x, 2.8, 0), (.7, 5.8, .7), _liso, color: 0xc81e1e);
        t.caja((x, .5, 0), (1.3, 1.2, 1.3), _liso, color: 0x22242c);
      }
      t.caja((0, 6.0, 0), (16.8, 1.7, .55), _liso, color: 0x14161e);
      for (var i = 0; i < 28; i++) {
        for (var j = 0; j < 2; j++) {
          final x = -8.2 + i * .5857, y = 5.45 + j * .55;
          if ((i + j).isEven) t.cuadro((x, y, .29), (x + .5857, y, .29), (x + .5857, y + .55, .29), (x, y + .55, .29), _liso, color: 0xf5f5f5);
        }
      }
    case Cosa.palmera:
      P3 tronco(double y) => (y * y * .022, y, y * .04);
      for (var k = 0; k < 4; k++) {
        t.tubo(tronco(k * 1.7 - .3), tronco(k * 1.7 + 1.4), .20 - k * .025, 6, _tierra, r2: .16 - k * .02, color: 0xa08a70);
      }
      final (cx, cy, cz) = tronco(6.5);
      for (var k = 0; k < 9; k++) {
        final g = k * 2 * pi / 9 + (k.isEven ? .2 : 0), c = cos(g), s = sin(g), cae = k.isEven ? 1.0 : .55;
        P3 p(double r, double y, double w) => (cx + c * r - s * w, cy + y, cz + s * r + c * w);
        final col = k.isEven ? 0x4f7a2c : 0x6a9438;
        const n = <P3>[(0, 1, 0), (0, 1, 0), (0, 1, 0), (0, 1, 0)];
        t.cuadro(p(0, 0, -.10), p(1.5, .55 * cae, -.42), p(1.5, .55 * cae, .42), p(0, 0, .10), _liso, color: col, normales: n);
        t.cuadro(p(1.5, .55 * cae, -.42), p(3.1, -.75 * cae, -.05), p(3.1, -.75 * cae, .05), p(1.5, .55 * cae, .42), _liso, color: col, normales: n);
      }
    case Cosa.molino: // Las aspas miran a +z.
      t.tubo((0, -1, 0), (0, 8.6, 0), 2.9, 8, _liso, r2: 1.7, color: 0x8a5a44);
      t.tubo((0, 8.6, 0), (0, 10.4, 0), 2.0, 8, _liso, r2: .3, color: 0x3a3430);
      t.tubo((0, 2.7, 0), (0, 2.95, 0), 3.4, 8, _liso, r2: 3.4, tapa: _liso, color: 0xe8e2d6);
      t.caja((0, 1.2, 2.7), (1.1, 2.2, .4), _liso, color: 0x2f5a3c);
      t.caja((0, 5.6, 2.05), (.8, .9, .3), _liso, parte: 1, color: 0x2c343c);
      t.tubo((0, 8.6, 1), (0, 8.6, 3), .28, 6, _liso, tapa: _liso, color: 0x4a3a30);
      for (var k = 0; k < 4; k++) {
        final g = k * pi / 2 + .5, c = cos(g), s = sin(g);
        P3 p(double r, double w, double z) => (c * r - s * w, 8.6 + s * r + c * w, z);
        t.cuadro(p(.2, -.09, 2.9), p(7.4, -.09, 2.9), p(7.4, .09, 2.9), p(.2, .09, 2.9), _liso, color: 0x4a3a30);
        t.cuadro(p(1.5, .09, 2.85), p(7.2, .09, 2.85), p(7.2, 1.25, 2.85), p(1.5, 1.25, 2.85), _liso, color: 0xe6dcc6);
      }
    case Cosa.casa: // Una casa baja de azotea, con la puerta hacia +z. La parte 1 son las ventanas, que de noche alumbran.
      t.caja((0, 1.2, 0), (7.5, 4.8, 6), _liso, color: 0xeae2d4);
      t.caja((0, 3.65, 0), (7.8, .3, 6.3), _liso, color: 0xb4674a);
      t.caja((-1.9, 4.6, -.8), (3.2, 1.9, 3.6), _liso, color: 0xded4c2);
      t.caja((-1.9, 5.6, -.8), (3.4, .2, 3.8), _liso, color: 0xb4674a);
      t.caja((.2, 1.0, 3.0), (1.1, 2.2, .1), _liso, color: 0x3f6a86);
      for (final x in const [-2.4, 2.5]) {
        t.caja((x, 1.7, 3.0), (1.2, 1.2, .1), _liso, parte: 1, color: 0x2c343c);
      }
      for (final l in const [-1.0, 1.0]) {
        t.caja((3.75 * l, 1.8, .4), (.1, 1.1, 1.2), _liso, parte: 1, color: 0x2c343c);
      }
      t.caja((-1.9, 4.7, 1.02), (1.0, .9, .1), _liso, parte: 1, color: 0x2c343c);
    case Cosa.tunel: // Ocho metros de túnel, hacia -z. La parte 1 es la lámpara.
      for (final l in const [-1.0, 1.0]) {
        for (var k = 0; k < _tubo.length - 1; k++) {
          final (x, y) = _tubo[k];
          final (u, v) = _tubo[k + 1];
          t.cuadro((x * l, y, 0), (x * l, y, -8), (u * l, v, -8), (u * l, v, 0), _roca, color: 0xb4aca2, uv: [(0, k * .5), (2.5, k * .5), (2.5, k * .5 + .5), (0, k * .5 + .5)]);
        }
        t.cuadro((6.58 * l, .85, 0), (6.58 * l, .85, -8), (6.55 * l, 1.15, -8), (6.55 * l, 1.15, 0), _liso, color: 0xe8b830);
      }
      t.caja((0, 6.42, -4), (.7, .12, 2.6), _liso, parte: 1);
    case Cosa.boca: // El frente de piedra del túnel, que mira a +z.
      const fuera = <(double, double)>[(16.0, -1.0), (16.0, 2.0), (16.0, 6.0), (16.0, 12.0), (9.0, 13.5), (4.5, 14.5), (0.0, 15.0)];
      for (final l in const [-1.0, 1.0]) {
        for (var k = 0; k < _tubo.length - 1; k++) {
          final (x, y) = _tubo[k];
          final (u, v) = _tubo[k + 1];
          final (a, b) = fuera[k];
          final (c, d) = fuera[k + 1];
          (double, double) uv(double x, double y) => (x * .28, y * .28);
          P3 m(double x, double y, double z) => (x * l, y, z);
          t.cuadro(m(x, y, 0), m(a, b, 0), m(c, d, 0), m(u, v, 0), _roca, color: 0xc8c0b4, normales: const [(0, .1, 1), (0, .1, 1), (0, .1, 1), (0, .1, 1)], uv: [uv(x, y), uv(a, b), uv(c, d), uv(u, v)]);
          final (ex, ey, eu, ev) = (x * 1.10, y * 1.10, u * 1.10, v * 1.10);
          t.cuadro(m(x, y, .3), m(ex, ey, .3), m(eu, ev, .3), m(u, v, .3), _liso, color: k.isEven ? 0xb8b2a8 : 0xa29c92, normales: const [(0, .1, 1), (0, .1, 1), (0, .1, 1), (0, .1, 1)]);
          t.cuadro(m(x, y, .3), m(u, v, .3), m(u, v, -.1), m(x, y, -.1), _liso, color: 0x6a665f);
          t.cuadro(m(ex, ey, .3), m(eu, ev, .3), m(eu, ev, -.1), m(ex, ey, -.1), _liso, color: 0x8a857c);
        }
      }
    case Cosa.porton: // Medio portón de finca: su poste en el origen, la hoja abierta hacia adelante, y la cerca hacia +x.
      t.caja((0, .75, 0), (.30, 1.75, .30), _tierra, color: 0xc4ab8a);
      for (final (y, c) in const [(1.28, 0xe0261a), (1.06, 0xf4f0e8), (.84, 0xe0261a)]) {
        t.caja((0, y, 0), (.325, .20, .325), _liso, color: c);
      }
      t.caja((0, 1.68, 0), (.38, .09, .38), _tierra, color: 0x8a7258);
      t.caja((1.0, .70, 0), (.22, 1.55, .22), _tierra, color: 0xb0977a);
      for (final y in const [.38, .74, 1.10]) {
        t.caja((.95, y, 0), (1.9, .13, .06), _tierra, color: 0xc9b190);
        t.caja((.22, y, -1.55), (.06, .12, 2.75), _tierra, color: 0xd6c09e);
      }
      t.caja((.22, .74, -2.9), (.08, .95, .10), _tierra, color: 0xb0977a);
      t.caja((.22, .74, -.22), (.08, .95, .10), _tierra, color: 0xb0977a);
      const cr = <P3>[(.26, .32, -.3), (.26, .32, -.46), (.26, 1.16, -2.85), (.26, 1.16, -2.69)];
      t.cuadro(cr[0], cr[1], cr[2], cr[3], _tierra, color: 0xd6c09e);
    case Cosa.pancarta:
      _tela(t, 'RALLY', 0xf2efe8, 0xd01a14);
    case Cosa.pancarta2:
      _tela(t, 'TURBO', 0x1746b4, 0xffd22e);
    case Cosa.pretil: // Cuatro metros del muro de un puente angosto, a lo largo de -z: piedra, con el canto pintado para que se vea.
      t.caja((.13, .34, -2), (.26, 1.0, 4.04), _roca, color: 0xcfc7b8);
      for (var k = 0; k < 4; k++) {
        t.caja((.13, .89, -.5 - k), (.32, .14, 1.0), _liso, color: k.isEven ? 0xe0261a : 0xf4f0e8);
      }
    case Cosa.desvio: // Una valla de tela de dos metros, que mira a +z; la flecha dice que se pasa por -x.
      for (final x in const [-.8, .8]) {
        t.caja((x, .45, 0), (.07, .95, .07), _liso, color: 0x3a3d42);
        t.caja((x, .04, 0), (.10, .08, .75), _liso, color: 0x26282c);
      }
      t.caja((0, .62, 0), (2.0, .56, .04), _liso, color: 0xf6f2ea);
      for (var k = 0; k < 5; k++) {
        final x = -.98 + k * .42;
        t.cuadro((x, .35, .03), (x + .20, .35, .03), (min(.99, x + .42), .89, .03), (x + .22, .89, .03), _liso, color: 0xe0261a);
      }
      t.caja((0, 1.18, 0), (1.15, .46, .05), _liso, color: 0xffb81c);
      t.cuadro((-.12, 1.13, .035), (.42, 1.13, .035), (.42, 1.23, .035), (-.12, 1.23, .035), _liso, color: 0x16181c);
      t.cuadro((-.44, 1.18, .035), (-.12, 1.02, .035), (-.12, 1.34, .035), (-.44, 1.18, .035), _liso, color: 0x16181c);
      for (final x in const [-.92, .92]) {
        t.caja((x, .98, 0), (.13, .15, .10), _liso, color: 0xff9a1e, parte: 1);
      }
    case Cosa.publico: // Siete personas detrás de una cinta, a lo largo de -z, mirando a +x.
      final azar = Random(12);
      const ropa = [0xc8261c, 0x2a5fb8, 0xe8b923, 0x2f7d46, 0xe9e6df, 0xe06a1c, 0x5a3d86], pantalon = [0x2b3446, 0x3b3a38, 0x54493a], pieles = [0xd9a583, 0xa9744f, 0x7a4d33];
      for (var k = 0; k < 7; k++) {
        final z = -.4 - k * .72 - azar.nextDouble() * .2, x = -.15 - azar.nextDouble() * .7, e = .94 + azar.nextDouble() * .14, piel = pieles[azar.nextInt(3)], c = ropa[k];
        for (final l in const [-.10, .10]) {
          t.caja((x, .42 * e, z + l), (.17, .86 * e, .15), _liso, color: pantalon[k % 3], angosta: 1.05);
        }
        t.caja((x, 1.14 * e, z), (.25, .62 * e, .40), _liso, color: c, angosta: 1.08);
        t.tubo((x, 1.45 * e, z), (x, 1.53 * e, z), .055, 6, _liso, color: piel);
        t.tubo((x, 1.52 * e, z), (x, 1.64 * e, z), .095, 7, _liso, r2: .115, color: piel);
        t.tubo((x, 1.64 * e, z), (x, 1.78 * e, z), .125, 7, _liso, r2: .06, tapa: _liso, color: k.isEven ? c : 0x2a211b);
        for (final l in const [-1.0, 1.0]) {
          final arriba = (k + (l > 0 ? 1 : 0)) % 3 == 0;
          final hombro = (x, 1.38 * e, z + l * .24), mano = arriba ? (x + .12, 1.95 * e, z + l * .34) : (x + .10, .92 * e, z + l * .29);
          t.tubo(hombro, mano, .06, 5, _liso, r2: .042, tapa: _liso, color: c, colorTapa: piel);
        }
      }
      for (final z in const [0.0, -5.6]) {
        t.caja((.35, .5, z), (.05, 1.1, .05), _tierra, color: 0x9c8064);
      }
      for (var k = 0; k < 14; k++) {
        t.cuadro((.36, .88, -k * .4), (.36, .88, -(k + 1) * .4), (.36, .97, -(k + 1) * .4), (.36, .97, -k * .4), _liso, color: k.isEven ? 0xe0261a : 0xf6f2ea);
      }
    case Cosa.paca: // Dos pacas de paja, una sobre otra.
      t.caja((0, .34, 0), (1.45, .68, .80), _liso, color: 0xdcbc62);
      t.caja((.06, .98, .03), (1.35, .60, .74), _liso, color: 0xd2b056);
      for (final x in const [-.38, .38]) {
        t.caja((x, .34, 0), (.045, .70, .82), _liso, color: 0xc03a24);
        t.caja((x + .06, .98, .03), (.045, .62, .76), _liso, color: 0xc03a24);
      }
    case Cosa.lenos: // Una pila de troncos cortados, a lo largo de -z.
      for (var f = 0; f < 4; f++) {
        for (var k = 0; k < 6 - f; k++) {
          final x = -(k - (5 - f) / 2) * .50, y = .24 + f * .43, l = .06 * ((k * 3 + f) % 4);
          t.tubo((x, y, .1 + l), (x, y, -3.4 + l), .245, 7, _tierra, tapa: _tierra, color: 0x8b6f55, colorTapa: 0xe0c294);
          t.tubo((x, y, -3.3 + l), (x, y, .12 + l), .24, 7, _tierra, tapa: _tierra, color: 0x8b6f55, colorTapa: 0xe0c294);
        }
      }
      for (final l in const [-1.0, 1.0]) {
        for (final z in const [-.6, -2.7]) {
          t.caja((l * 1.62, .75, z), (.10, 1.7, .10), _tierra, color: 0x7a634a);
        }
      }
    case Cosa.mojon: // Una piedra blanca en la orilla, pintada para que se vea.
      t.caja((0, .36, 0), (.66, .86, .56), _roca, color: 0xf4f1ea, angosta: .66);
      t.caja((0, .52, 0), (.60, .16, .51), _liso, color: 0xd8281c, angosta: .92);
    case Cosa.vina: // Una hilera de viña de ocho metros, hacia -z.
      final azar = Random(21);
      for (final z in const [-.1, -4.0, -7.9]) {
        t.caja((0, .85, z), (.09, 1.9, .09), _tierra, color: 0xa08a70);
      }
      for (final y in const [.75, 1.55]) {
        t.caja((0, y, -4), (.02, .02, 8), _liso, color: 0x6f7376);
      }
      for (var k = 0; k < 12; k++) {
        final z = -.35 - k * .665, h = .95 + azar.nextDouble() * .30, a = .44 + azar.nextDouble() * .16, c = const [0x4a6630, 0x3f5a2a, 0x567038, 0x384f26][azar.nextInt(4)];
        t.caja(((azar.nextDouble() - .5) * .12, .62 + h / 2, z), (a, h, .72), _liso, color: c, angosta: .74);
        t.caja((0, .30, z), (.06, .66, .06), _tierra, color: 0x6e5641);
      }
    case Cosa.pino: // El tronco pelado; la copa es una mata (ver mundo.dart).
      t.tubo((0, -.5, 0), (0, .35, 0), .36, 7, _tierra, r2: .25, color: 0x5c5148);
      t.tubo((0, .35, 0), (0, 4.6, 0), .25, 7, _tierra, r2: .20, color: 0x665a50);
      t.tubo((0, 4.6, 0), (0, 10, 0), .20, 5, _tierra, r2: .09, color: 0x86644a);
    case Cosa.abedul: // Blanco, con las manchas negras a distintas alturas.
      t.tubo((0, -.5, 0), (0, .5, 0), .30, 7, _tierra, r2: .22, color: 0x4a443e);
      for (final (k, alto) in const [.5, 1.15, 1.32, 2.2, 2.32, 3.3, 3.48, 4.6, 4.75].indexed) {
        final hasta = const [1.15, 1.32, 2.2, 2.32, 3.3, 3.48, 4.6, 4.75, 7.4][k];
        t.tubo((0, alto, 0), (0, hasta, 0), .22 - alto * .014, 7, _liso, r2: .22 - hasta * .014, color: k.isOdd ? 0x4c4a48 : 0xc9c6bd);
      }
    // --- La ciudad. ---
    case Cosa.fachadaA:
      _fachada(t, 0, 15.6, 0xd9cdb6, corrido: 3.62, balcones: const [9.62], chimenea: true);
    case Cosa.fachadaB:
      _fachada(t, 1, 15.6, 0xd9cdb6, corrido: 3.62, balcones: const [9.62]);
    case Cosa.fachadaC:
      _fachada(t, 2, 15.6, 0xcfc4b2, balcones: const [6.62, 9.62], toldo: 0x7a2430);
    case Cosa.fachadaD:
      _fachada(t, 3, 15.6, 0xcfc4b2, balcones: const [6.62, 9.62], chimenea: true);
    case Cosa.fachadaE:
      _fachada(t, 4, 9.7, 0xd6c6a6, teja: true);
    case Cosa.fachadaF:
      _fachada(t, 5, 9.7, 0xd6c6a6, teja: true, chimenea: true);
    case Cosa.fachadaG:
      _fachada(t, 6, 9.7, 0xb9ad9a, teja: true, toldo: 0x2f4a3e);
    case Cosa.fachadaH:
      _fachada(t, 7, 9.7, 0xb9ad9a, teja: true, chimenea: true);
    case Cosa.baranda: // Cuatro metros a lo largo de -z: balaustres de piedra, con la calle hacia +x.
      t.caja((-.20, .09, -2), (.42, .22, 4), _piedra, color: 0xd2c6b0);
      t.caja((-.20, .92, -2), (.40, .14, 4), _piedra, color: 0xe0d5c0);
      t.caja((-.20, .50, -.22), (.38, .72, .44), _piedra, color: 0xd6cab4);
      for (var k = 0; k < 9; k++) {
        t.tubo((-.20, .18, -.66 - k * .38), (-.20, .52, -.66 - k * .38), .06, 5, _liso, r2: .095, color: 0xcfc3ad);
        t.tubo((-.20, .52, -.66 - k * .38), (-.20, .86, -.66 - k * .38), .095, 5, _liso, r2: .055, color: 0xcfc3ad);
      }
    case Cosa.arcoTriunfo: // En una isla de quince metros: dos pilares, la bóveda y el ático. Se mira por ±z.
      const piedra = 0xe2d6be, honda = 0xb5a88f;
      t.tubo((0, -.8, 0), (0, .16, 0), 15.2, 32, _liso, color: 0xe8e2d4, tapa: _tierra, colorTapa: 0x9a9284);
      t.tubo((0, .16, 0), (0, .30, 0), 10.6, 28, _liso, color: 0xd8cdb8, tapa: _liso, colorTapa: 0xcabfa9);
      for (final l in const [-1.0, 1.0]) {
        t.caja((5.6 * l, 6.3, 0), (5.2, 12.1, 7.0), _piedra, color: piedra);
        t.caja((5.6 * l, 1.1, 0), (5.7, 1.9, 7.5), _piedra, color: honda);
        for (final z in const [-1.0, 1.0]) {
          // Los grupos de figuras, y la placa de encima.
          t.caja((5.6 * l, 3.7, 3.75 * z), (2.6, 3.4, .8), _piedra, color: 0xcdbfa4, angosta: .72);
          t.caja((5.6 * l, 6.1, 3.7 * z), (1.3, 1.8, .6), _piedra, color: 0xd6c9ae, angosta: .6);
          t.caja((5.6 * l, 9.6, 3.56 * z), (3.3, 1.7, .22), _piedra, color: 0xcdbfa4);
        }
        // El paso de los costados.
        t.cuadro((8.23 * l, .3, 1.3), (8.23 * l, .3, -1.3), (8.23 * l, 6.0, -1.3), (8.23 * l, 6.0, 1.3), _liso, color: 0x6d6352);
        for (var k = 0; k < 6; k++) {
          final a = k * pi / 6, b = (k + 1) * pi / 6;
          t.cuadro((8.23 * l, 6.0, 1.3 * cos(a)), (8.23 * l, 6.0 + 1.3 * sin(a), 1.3 * cos(a)), (8.23 * l, 6.0 + 1.3 * sin(b), 1.3 * cos(b)), (8.23 * l, 6.0, 1.3 * cos(b)), _liso, color: 0x6d6352);
        }
      }
      // La bóveda: por dentro redonda, y por delante lo que queda hasta la cornisa.
      for (var k = 0; k < 10; k++) {
        final a = pi * k / 10, b = pi * (k + 1) / 10, xa = 3.0 * cos(a), ya = 7.6 + 3.0 * sin(a), xb = 3.0 * cos(b), yb = 7.6 + 3.0 * sin(b);
        t.cuadro((xa, ya, 3.5), (xb, yb, 3.5), (xb, yb, -3.5), (xa, ya, -3.5), _piedra, color: honda, normales: [(-cos(a), -sin(a), 0), (-cos(b), -sin(b), 0), (-cos(b), -sin(b), 0), (-cos(a), -sin(a), 0)]);
        for (final z in const [-3.5, 3.5]) {
          t.cuadro((xa, ya, z), (xa, 12.35, z), (xb, 12.35, z), (xb, yb, z), _piedra, color: piedra, normales: [for (var q = 0; q < 4; q++) (0.0, 0.0, z.sign)]);
        }
      }
      t.caja((0, 12.7, 0), (17.4, .75, 8.0), _piedra, color: 0xeadfc9);
      t.caja((0, 13.35, 0), (16.6, .7, 7.3), _piedra, color: honda);
      t.caja((0, 13.95, 0), (17.9, .5, 8.5), _piedra, color: 0xeadfc9);
      t.caja((0, 15.5, 0), (15.6, 2.7, 6.6), _piedra, color: piedra);
      t.caja((0, 17.0, 0), (16.2, .42, 7.2), _piedra, color: 0xeadfc9);
      for (var k = 0; k < 9; k++) {
        for (final z in const [-3.36, 3.36]) {
          t.caja((-6.6 + k * 1.65, 15.5, z), (.72, 1.5, .16), _piedra, color: honda);
        }
      }
    case Cosa.obelisco: // En una isla de diez metros, con pasto y flores.
      t.tubo((0, -.8, 0), (0, .16, 0), 10.1, 28, _liso, color: 0xe8e2d4, tapa: _tierra, colorTapa: 0x6f9a4e);
      t.tubo((0, .16, 0), (0, .5, 0), 4.6, 20, _piedra, color: 0xd2c6b0, tapa: _liso, colorTapa: 0xc4b8a2);
      t.caja((0, 1.5, 0), (3.0, 2.2, 3.0), _piedra, color: 0xd8ccb6);
      t.caja((0, 2.75, 0), (3.5, .35, 3.5), _piedra, color: 0xe6dbc6);
      t.caja((0, 9.6, 0), (1.9, 13.4, 1.9), _piedra, color: 0xd0a68c, angosta: .66);
      t.caja((0, 16.9, 0), (1.25, 1.3, 1.25), _liso, color: 0xe2b23a, angosta: .04);
      for (var k = 0; k < 20; k++) {
        final a = k * pi / 10, x = 7.4 * cos(a), z = 7.4 * sin(a);
        t.caja((x, .42, z), (1.7, .55, 1.7), _tierra, color: 0x4c7a36, angosta: .7);
        t.caja((x, .76, z), (1.0, .16, 1.0), _liso, color: const [0xd8486a, 0xf0c848, 0xf2ece0][k % 3], angosta: .7);
      }
    case Cosa.iglesia: // Quince metros de frente hacia +x, con el centro en el origen: dos torres, el rosetón y tres puertas.
      const piedra = 0xd8ccb4, honda = 0xa99c84, negro = 0x231f1c;
      void ojiva(double z, double y0, double y1, double m, double x, int color) {
        t.cuadro((x, y0, z + m), (x, y0, z - m), (x, y1, z - m), (x, y1, z + m), _liso, color: color);
        t.cuadro((x, y1, z + m), (x, y1, z - m), (x, y1 + m * 1.5, z), (x, y1 + m * 1.5, z), _liso, color: color);
      }
      t.caja((-3, 8, 0), (6, 19, 7), _piedra, color: piedra);
      for (final l in const [-1.0, 1.0]) {
        final z = 5.4 * l;
        t.caja((-2.4, 11, z), (5.4, 25, 4.6), _piedra, color: piedra);
        for (final y in const [8.6, 15.6, 23.4]) {
          t.caja((-2.3, y, z), (5.9, .45, 5.1), _piedra, color: 0xe6dbc6);
        }
        for (final q in const [-1.0, 1.0]) {
          t.caja((.42, 8.5, z + q * 2.15), (.55, 17, .5), _piedra, color: 0xcfc2aa);
          ojiva(z + q * .8, 17.2, 20.6, .5, .33, negro);
        }
        ojiva(z, 10.2, 12.8, .6, .33, 0x2b3a4a);
        t.caja((-2.4, 27.4, z), (4.6, 7.6, 3.9), _piedra, color: 0x6f7883, angosta: .03);
        ojiva(z, 0, 2.9, .95, .34, 0x4a2f1e);
      }
      ojiva(0, 0, 3.6, 1.35, .10, honda);
      ojiva(0, 0, 3.4, 1.05, .14, 0x4a2f1e);
      t.caja((.05, 8.6, 0), (.5, .4, 7), _piedra, color: 0xe6dbc6);
      for (var k = 0; k < 16; k++) {
        // El rosetón: vidrios de colores entre rayos de piedra.
        final a = k * pi / 8, b = (k + 1) * pi / 8;
        t.cuadro((.10, 12, 0), (.10, 12 + 2.1 * sin(a), 2.1 * cos(a)), (.10, 12 + 2.1 * sin(b), 2.1 * cos(b)), (.10, 12, 0), _liso, color: const [0x3a5a9a, 0x9a3a4a, 0x3a7a6a, 0xb08a3a][k % 4], parte: 1);
        t.cuadro((.16, 12 + 2.1 * sin(a), 2.1 * cos(a)), (.16, 12 + 2.5 * sin(a), 2.5 * cos(a)), (.16, 12 + 2.5 * sin(b), 2.5 * cos(b)), (.16, 12 + 2.1 * sin(b), 2.1 * cos(b)), _liso, color: 0xe6dbc6);
      }
      t.cuadro((.02, 17.5, 3.4), (.02, 17.5, -3.4), (.02, 20.6, 0), (.02, 20.6, 0), _piedra, color: piedra);
      for (var k = 0; k < 3; k++) {
        t.caja((.55 - k * .16, .08 + k * .13, 0), (1.1 - k * .3, .16, 8 - k * .5), _liso, color: 0xcabfa9);
      }
    case Cosa.puerta: // La puerta vieja de la ciudad: un arco de piedra por encima de la calle, de diez metros y medio de hueco.
      const piedra = 0xc9bca4;
      for (final l in const [-1.0, 1.0]) {
        t.caja((5.75 * l, 3.4, 0), (.75, 7.4, 3.4), _piedra, color: 0xb8ab93);
      }
      for (var k = 0; k < 10; k++) {
        final a = pi * k / 10, b = pi * (k + 1) / 10, xa = 5.4 * cos(a), ya = 4.3 + 2.3 * sin(a), xb = 5.4 * cos(b), yb = 4.3 + 2.3 * sin(b);
        t.cuadro((xa, ya, 1.6), (xb, yb, 1.6), (xb, yb, -1.6), (xa, ya, -1.6), _piedra, color: 0x9a8d76);
        for (final z in const [-1.6, 1.6]) {
          t.cuadro((xa, ya, z), (xa, 8.6, z), (xb, 8.6, z), (xb, yb, z), _piedra, color: piedra, normales: [for (var q = 0; q < 4; q++) (0.0, 0.0, z.sign)]);
        }
      }
      t.caja((0, 8.8, 0), (13, .45, 3.9), _piedra, color: 0xe0d5c0);
      t.caja((0, 11.0, 0), (4.2, 4.0, 3.0), _piedra, color: piedra);
      t.caja((0, 13.2, 0), (4.8, .4, 3.6), _piedra, color: 0xe0d5c0);
      t.caja((0, 14.9, 0), (4.4, 3.0, 3.2), _piedra, color: 0x6f7883, angosta: .05);
      for (final z in const [-1.56, 1.56]) {
        // El reloj.
        t.tubo((0, 11.3, z), (0, 11.3, z + z.sign * .06), 1.15, 20, _liso, color: 0x2a2c30, tapa: _liso, colorTapa: 0xf2ead8, parte: 1);
        t.caja((0, 11.65, z + z.sign * .09), (.09, .75, .03), _liso, color: 0x17181b);
        t.caja((.24, 11.3, z + z.sign * .09), (.5, .09, .03), _liso, color: 0x17181b);
      }
      for (var k = 0; k < 7; k++) {
        if (k != 3) t.caja((-5.4 + k * 1.8, 9.4, 0), (.95, .8, 3.5), _piedra, color: piedra);
      }
    case Cosa.tajamar: // Ocho metros de puente a lo largo de -z, por fuera (+x): la piedra, el ojo y su columna.
      const piedra = 0xb9ac95;
      t.caja((-.1, .02, -4), (.5, .34, 8), _piedra, color: 0xd8ccb6);
      for (var k = 0; k < 8; k++) {
        final a = pi * k / 8, b = pi * (k + 1) / 8, za = -4 + 3.2 * cos(a), ya = -3.9 + 3.0 * sin(a), zb = -4 + 3.2 * cos(b), yb = -3.9 + 3.0 * sin(b);
        t.cuadro((0, ya, za), (0, yb, zb), (0, -.1, zb), (0, -.1, za), _piedra, color: piedra, normales: const [(1.0, 0.0, 0.0), (1.0, 0.0, 0.0), (1.0, 0.0, 0.0), (1.0, 0.0, 0.0)]);
        t.cuadro((-.06, -9, za), (-.06, -9, zb), (-.06, yb, zb), (-.06, ya, za), _liso, color: 0x17191c);
      }
      for (final z in const [-.4, -7.6]) {
        t.caja((.12, -5, z), (.75, 9.8, .8), _piedra, color: 0xc4b7a0);
      }
    case Cosa.farola: // Pegada a la pared, que queda en x=0; alumbra hacia +x (la parte 1).
      t.caja((.35, 3.55, 0), (.7, .06, .06), _liso, color: 0x1a1c20);
      t.caja((.05, 3.35, 0), (.08, .6, .10), _liso, color: 0x1a1c20);
      t.caja((.68, 3.22, 0), (.26, .42, .26), _liso, color: 0xffdf9a, parte: 1, angosta: 1.2);
      t.caja((.68, 3.48, 0), (.40, .08, .40), _liso, color: 0x1a1c20);
    case Cosa.farolPie: // De hierro, con dos brazos.
      t.tubo((0, 0, 0), (0, .55, 0), .16, 8, _liso, r2: .10, color: 0x15201c);
      t.tubo((0, .55, 0), (0, 4.0, 0), .06, 6, _liso, r2: .045, color: 0x15201c);
      t.caja((0, 3.75, 0), (.05, .05, 1.1), _liso, color: 0x15201c);
      for (final z in const [-.55, 0.0, .55]) {
        final y = z == 0 ? 4.25 : 3.95;
        t.caja((0, y, z), (.22, .38, .22), _liso, color: 0xffdf9a, parte: 1, angosta: 1.3);
        t.caja((0, y + .24, z), (.34, .08, .34), _liso, color: 0x15201c);
      }
    case Cosa.goma: // Un pedazo de banda de rodamiento, curvo.
      for (var k = -1; k <= 1; k++) {
        t.caja((0, -.022 * k * k, k * .085), (.19, .035, .10), _liso, color: k == 0 ? 0x1a1a1c : 0x131315);
      }
    case Cosa.lamina:
      t.cuadro((-80, 0, 80), (80, 0, 80), (80, 0, -80), (-80, 0, -80), 43);
    case Cosa.fuente: // En una isla de diez metros: el estanque, tres platos y los hilos de agua.
      t.tubo((0, -.8, 0), (0, .16, 0), 10.1, 28, _liso, color: 0xe8e2d4, tapa: _tierra, colorTapa: 0x9a9284);
      t.tubo((0, .16, 0), (0, 1.0, 0), 6.9, 28, _piedra, r2: 6.8, color: 0xd2c6b0, tapa: _liso, colorTapa: 0xc4b8a2);
      t.tubo((0, 1.0, 0), (0, 1.01, 0), 6.2, 26, _liso, color: 0x37616d, tapa: _liso, colorTapa: 0x37616d);
      t.tubo((0, 1.0, 0), (0, 3.2, 0), 1.0, 12, _piedra, r2: .6, color: 0xc9b99c);
      t.tubo((0, 3.2, 0), (0, 3.9, 0), .9, 18, _piedra, r2: 3.0, color: 0xd6cab4, tapa: _liso, colorTapa: 0x44717d);
      t.tubo((0, 3.8, 0), (0, 5.8, 0), .55, 10, _piedra, r2: .35, color: 0xc9b99c);
      t.tubo((0, 5.8, 0), (0, 6.25, 0), .5, 14, _piedra, r2: 1.6, color: 0xd6cab4, tapa: _liso, colorTapa: 0x44717d);
      t.tubo((0, 6.2, 0), (0, 7.6, 0), .3, 8, _piedra, r2: .12, color: 0xc9b99c);
      for (var k = 0; k < 12; k++) {
        final a = k * pi / 6, x = cos(a), z = sin(a);
        t.caja((x * 3.0, 2.4, z * 3.0), (.10, 2.9, .10), _liso, color: 0xc4dde2);
        if (k.isEven) t.caja((x * 1.6, 5.0, z * 1.6), (.08, 2.3, .08), _liso, color: 0xc4dde2);
        t.caja((x * 8.6, .42, z * 8.6), (1.9, .55, 1.9), _tierra, color: 0x4c7a36, angosta: .7);
      }
    case Cosa.tronco:
      t.tubo((-1, .42, 0), (1, .42, 0), .46, 11, _tierra, tapa: _tierra, color: 0x8b6f55, colorTapa: 0xd9b98c);
      t.tubo((1, .42, 0), (-1, .42, 0), .455, 11, _tierra, tapa: _tierra, color: 0x8b6f55, colorTapa: 0xd9b98c);
  }
  return t.lista();
}
