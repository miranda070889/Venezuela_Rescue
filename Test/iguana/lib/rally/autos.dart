/// Los ocho autos con carrocería propia: El Chucho, el Impreza, el C3, el Lancer, el Toyota, el Hyundai, el BMW y el Ford. Cada uno con su carrocería y su pintura
/// (assets/rally/auto_*.webp, de herramientas/pintar_autos_rally.py: mismas medidas, en metros).
/// Solo cambia lo que se ve: todos se manejan igual y chocan con el mismo tamaño.
library;

import 'dart:math';

import 'mallas.dart';

typedef _Tabla = List<(double, double)>;

enum Modelo {
  chucho(rin: 0xff8b9098, rayos: 10),
  impreza(rin: 0xffc9962c, rayos: 12),
  citroen(rin: 0xff4a4e55, rayos: 10),
  lancer(rin: 0xfff0f1f3, rayos: 8),
  toyota(rin: 0xff3f434a, rayos: 12),
  hyundai(rin: 0xffe2202a, rayos: 10),
  bmw(rin: 0xff34373d, rayos: 10),
  ford(rin: 0xff43464c, rayos: 12);

  const Modelo({required this.rin, required this.rayos});

  /// El color de los rines y cuántos rayos llevan.
  final int rin, rayos;
  String get pintura => 'assets/rally/auto_$name.webp';

}

/// Las medidas de una carrocería, de atrás (negativo) hacia adelante.
class _Forma {
  const _Forma({required this.cintura, required this.ancho, required this.bulto, required this.cabina, required this.abajo, required this.arriba, required this.nariz, required this.cola, required this.placa, this.puntas = .18, this.puntasAtras = .13});

  /// Lo alto del capó, los costados y el maletero; lo ancho; lo que se ensancha en las ruedas; y la cabina: su alto, y su
  /// ancho abajo y arriba.
  final _Tabla cintura, ancho, cabina, abajo, arriba;
  final double bulto;

  /// Cuánto se mete la punta según la altura, adelante y atrás; y cuánto se redondean las esquinas.
  final _Tabla nariz, cola;
  final double puntas, puntasAtras, placa;
}

const _formas = {
  Modelo.chucho: _Forma(
    cintura: [(-2.06, .99), (-1.9, 1.03), (-1.5, 1.05), (-1.1, 1.02), (-.4, .97), (.5, .965), (.95, .965), (1.4, .92), (1.75, .86), (2.06, .79)],
    ancho: [(-2.06, .84), (-1.9, .88), (-1.4, .905), (-.5, .865), (.4, .865), (1.3, .90), (1.75, .89), (2.06, .84)],
    bulto: .095,
    cabina: [(-1.76, 1.04), (-1.45, 1.17), (-1.05, 1.32), (-.7, 1.385), (-.2, 1.405), (.12, 1.375), (.45, 1.22), (.98, .955)],
    abajo: [(-1.76, .70), (-1.2, .77), (0, .79), (.98, .74)],
    arriba: [(-1.76, .64), (-1.0, .58), (0, .60), (.98, .69)],
    nariz: [(.15, .02), (.30, -.03), (.50, -.02), (.66, .03), (.80, .12)],
    cola: [(.15, .06), (.40, 0), (.70, .01), (.99, .06)],
    placa: .69,
  ),
  Modelo.impreza: _Forma(
    cintura: [(-2.06, 1.01), (-1.95, 1.035), (-1.5, 1.045), (-1.1, 1.02), (-.4, .985), (.5, .975), (.98, .965), (1.4, .93), (1.8, .87), (2.06, .81)],
    ancho: [(-2.06, .83), (-1.9, .865), (-1.4, .885), (-.5, .855), (.4, .855), (1.3, .885), (1.75, .875), (2.06, .82)],
    bulto: .095,
    cabina: [(-1.56, 1.02), (-1.38, 1.07), (-1.1, 1.24), (-.84, 1.375), (-.5, 1.42), (-.1, 1.43), (.16, 1.40), (.5, 1.225), (1.0, .955)],
    abajo: [(-1.56, .70), (-1.1, .765), (0, .785), (1.0, .745)],
    arriba: [(-1.56, .66), (-.9, .575), (0, .60), (1.0, .70)],
    nariz: [(.15, .03), (.30, -.02), (.55, -.02), (.68, .02), (.82, .07)],
    cola: [(.15, .05), (.35, 0), (.56, -.02), (.62, .03), (1.0, .05)],
    placa: .675,
    puntas: .15,
    puntasAtras: .10,
  ),
  Modelo.citroen: _Forma(
    cintura: [(-2.06, 1.06), (-1.9, 1.09), (-1.5, 1.09), (-1.1, 1.06), (-.4, 1.03), (.5, 1.02), (1.05, 1.02), (1.4, .985), (1.75, .925), (2.06, .86)],
    ancho: [(-2.06, .83), (-1.9, .86), (-1.4, .89), (-.5, .845), (.4, .845), (1.3, .89), (1.75, .88), (2.06, .84)],
    bulto: .115,
    cabina: [(-2.02, 1.08), (-1.92, 1.20), (-1.64, 1.40), (-1.3, 1.445), (-.7, 1.475), (-.15, 1.48), (.15, 1.445), (.55, 1.26), (1.09, 1.01)],
    abajo: [(-2.02, .73), (-1.3, .79), (0, .79), (1.09, .755)],
    arriba: [(-2.02, .69), (-1.3, .61), (0, .62), (1.09, .72)],
    nariz: [(.15, .02), (.30, -.03), (.60, -.02), (.75, .03), (.88, .10)],
    cola: [(.15, .05), (.40, -.01), (.80, .01), (1.06, .05)],
    placa: .675,
    puntas: .19,
  ),
  Modelo.lancer: _Forma(
    cintura: [(-2.06, 1.02), (-1.95, 1.045), (-1.5, 1.05), (-1.1, 1.02), (-.4, .985), (.5, .98), (.97, .97), (1.4, .94), (1.8, .885), (2.06, .83)],
    ancho: [(-2.06, .85), (-1.9, .87), (-1.4, .885), (-.5, .86), (.4, .86), (1.3, .885), (1.75, .88), (2.06, .84)],
    bulto: .085,
    cabina: [(-1.56, 1.03), (-1.40, 1.07), (-1.12, 1.25), (-.92, 1.375), (-.5, 1.435), (-.1, 1.44), (.20, 1.41), (.52, 1.235), (.98, .96)],
    abajo: [(-1.56, .72), (-1.1, .775), (0, .795), (.98, .76)],
    arriba: [(-1.56, .68), (-.9, .60), (0, .625), (.98, .715)],
    nariz: [(.15, 0), (.25, -.04), (.55, -.03), (.63, .02), (.85, .05)],
    cola: [(.15, .05), (.35, 0), (.60, -.01), (.66, .02), (1.0, .03)],
    placa: .71,
    puntas: .13,
    puntasAtras: .08,
  ),
  // El compacto: corto de cola, con los guardabarros muy anchos y el techo que cae hacia atrás.
  Modelo.toyota: _Forma(
    cintura: [(-2.06, 1.03), (-1.9, 1.065), (-1.5, 1.075), (-1.1, 1.045), (-.4, 1.0), (.5, .985), (1.02, .98), (1.4, .935), (1.75, .865), (2.06, .775)],
    ancho: [(-2.06, .82), (-1.9, .855), (-1.4, .885), (-.5, .835), (.4, .835), (1.3, .885), (1.75, .875), (2.06, .83)],
    bulto: .13,
    cabina: [(-1.98, 1.05), (-1.88, 1.15), (-1.60, 1.33), (-1.25, 1.395), (-.7, 1.435), (-.15, 1.445), (.14, 1.415), (.55, 1.225), (1.06, .97)],
    abajo: [(-1.98, .72), (-1.3, .78), (0, .785), (1.06, .75)],
    arriba: [(-1.98, .66), (-1.3, .585), (0, .605), (1.06, .71)],
    nariz: [(.15, .0), (.26, -.05), (.50, -.03), (.66, .01), (.80, .10)],
    cola: [(.15, .05), (.40, -.01), (.80, .01), (1.04, .05)],
    placa: .695,
    puntas: .20,
  ),
  // El cupé: bajo, en cuña, con el techo que cae largo hasta la cola y las ruedas muy afuera.
  Modelo.hyundai: _Forma(
    cintura: [(-2.06, 1.075), (-1.9, 1.11), (-1.5, 1.115), (-1.1, 1.08), (-.4, 1.025), (.5, .985), (1.06, .98), (1.4, .945), (1.75, .885), (2.06, .80)],
    ancho: [(-2.06, .81), (-1.9, .845), (-1.4, .87), (-.5, .82), (.4, .82), (1.3, .87), (1.75, .865), (2.06, .82)],
    bulto: .155,
    cabina: [(-2.0, 1.095), (-1.84, 1.165), (-1.45, 1.305), (-1.05, 1.385), (-.55, 1.42), (-.1, 1.42), (.22, 1.385), (.62, 1.195), (1.10, .975)],
    abajo: [(-2.0, .70), (-1.3, .765), (0, .775), (1.10, .745)],
    arriba: [(-2.0, .655), (-1.2, .57), (0, .595), (1.10, .71)],
    nariz: [(.15, -.04), (.28, -.07), (.50, -.05), (.70, .0), (.84, .09)],
    cola: [(.15, .06), (.40, -.02), (.80, -.01), (1.08, .04)],
    placa: .72,
    puntas: .22,
    puntasAtras: .15,
  ),
  // El policía: un sedán bajo y ancho, de techo tendido y maletero corto.
  Modelo.bmw: _Forma(
    cintura: [(-2.06, 1.035), (-1.95, 1.065), (-1.5, 1.055), (-1.1, 1.02), (-.4, .975), (.5, .955), (1.0, .95), (1.4, .915), (1.8, .85), (2.06, .775)],
    ancho: [(-2.06, .83), (-1.9, .865), (-1.4, .89), (-.5, .845), (.4, .845), (1.3, .885), (1.75, .875), (2.06, .82)],
    bulto: .125,
    cabina: [(-1.62, 1.04), (-1.42, 1.10), (-1.12, 1.245), (-.82, 1.345), (-.45, 1.40), (-.05, 1.41), (.22, 1.375), (.56, 1.20), (1.04, .94)],
    abajo: [(-1.62, .70), (-1.1, .765), (0, .785), (1.04, .75)],
    arriba: [(-1.62, .64), (-.9, .575), (0, .60), (1.04, .70)],
    nariz: [(.15, -.02), (.26, -.05), (.52, -.03), (.66, .01), (.80, .09)],
    cola: [(.15, .05), (.38, -.01), (.66, 0), (.92, -.01), (1.04, .04)],
    placa: .70,
    puntas: .19,
    puntasAtras: .13,
  ),
  // El Ford: compacto de cinco puertas, de techo largo y cola recta.
  Modelo.ford: _Forma(
    cintura: [(-2.06, 1.05), (-1.9, 1.08), (-1.5, 1.085), (-1.1, 1.055), (-.4, 1.01), (.5, .985), (1.05, .98), (1.4, .945), (1.75, .88), (2.06, .80)],
    ancho: [(-2.06, .825), (-1.9, .86), (-1.4, .885), (-.5, .84), (.4, .84), (1.3, .885), (1.75, .875), (2.06, .83)],
    bulto: .12,
    cabina: [(-2.0, 1.07), (-1.88, 1.17), (-1.60, 1.35), (-1.25, 1.42), (-.7, 1.455), (-.15, 1.46), (.16, 1.425), (.58, 1.235), (1.10, .97)],
    abajo: [(-2.0, .72), (-1.3, .785), (0, .79), (1.10, .755)],
    arriba: [(-2.0, .67), (-1.3, .595), (0, .61), (1.10, .715)],
    nariz: [(.15, -.02), (.26, -.05), (.52, -.03), (.70, .02), (.84, .10)],
    cola: [(.15, .05), (.40, -.01), (.80, .01), (1.05, .05)],
    placa: .69,
    puntas: .20,
  ),
};

// --- En qué parte de la hoja cae cada punto (x derecha, y arriba, z atrás). ---
(double, double) _costado(P3 p) => ((p.$1 > 0 ? 2.15 - p.$3 : 2.15 + p.$3) / 4.3, ((1.55 - p.$2) * 200 + (p.$1 > 0 ? 0 : 280)) / 1024);
(double, double) _encima(P3 p) => ((2.15 - p.$3) / 4.3 * .625, (560 + (p.$1 + 1) * 212) / 1024);
(double, double) _atras(P3 p) => ((640 + (p.$1 + 1) * 192) / 1024, (560 + (1.25 - p.$2) / 1.1 * 232) / 1024);
(double, double) _frente(P3 p) => ((640 + (1 - p.$1) * 192) / 1024, (792 + (1.25 - p.$2) / 1.1 * 232) / 1024);

/// Un color suelto de la hoja (0 a 7). El 0 es el de la carrocería, el 1 el segundo, el 2 el que resalta y el 3 plástico.
(double, double) _color(int k) => ((490 + k * 20) / 1024, 1004 / 1024);

MallaRally carroceriaDe(Modelo m) {
  final o = _formas[m]!, t = Taller();
  double ancho(double f) => tabla(o.ancho, f);
  double bulto(double f) => o.bulto * (exp(-pow((f - ejeDelante) / .46, 2).toDouble()) + exp(-pow((f - ejeAtras) / .48, 2).toDouble()));
  double arco(double f) {
    var a = 0.0;
    for (final e in const [ejeDelante, ejeAtras]) {
      final d = f - e;
      if (d.abs() < .43) a = max(a, radioRueda + sqrt(.43 * .43 - d * d) * .98);
    }
    return a;
  }

  // Las puntas no son planas: las esquinas se redondean y el parachoques sale un poco. Se dobla todo lo que esté ahí.
  t.dobla = (p) {
    final f = -p.$3, d = f.abs();
    if (d < 1.62) return p;
    final s = pow(min(1, (d - 1.62) / .44), 1.3) as double;
    final g = s * ((f > 0 ? o.puntas : o.puntasAtras) * pow(p.$1.abs() / .85, 2.4) + tabla(f > 0 ? o.nariz : o.cola, p.$2));
    return (p.$1, p.$2, p.$3 + (f > 0 ? g : -g));
  };

  final fs = [for (var i = 0; i <= 84; i++) -2.06 + 4.12 * i / 84];
  List<P3> corte(double f, double l) {
    final w = ancho(f), b = bulto(f), y = tabla(o.cintura, f), ar = arco(f), yb = f > 1.5 ? .19 : .22;
    P3 q(double x, double yy) => (l * x, max(yy, ar), -f);
    return [
      q(w * .90, yb), q(w * .98 + b * .7, yb + .07), q(w + b, .44), q(w + b, .60), q(w * .985 + b * .85, y - .20), (l * (w * .96 + b * .40), y - .09, -f), //
      (l * (w * .915 + b * .12), y - .03, -f), (l * w * .76, y + .002, -f), (l * w * .40, y + .020, -f), (0, y + .026, -f),
    ];
  }

  int parteDe(double f, bool der) => f > 1.0 ? 0 : (f < -1.0 ? 1 : (der ? 3 : 2));
  for (final der in [true, false]) {
    final l = der ? 1.0 : -1.0;
    final p = [for (final f in fs) corte(f, l)];
    int parte(int i, int j) => parteDe(fs[i], der);
    // El costado con la pintura de lado, y el capó y el maletero con la de arriba.
    t.tela(p, (i, j) => j == 0 ? M.negro : (j < 6 ? M.pintado : null), parte: parte, alReves: der, uv: _costado);
    t.tela(p, (i, j) => j < 6 ? null : M.pintado, parte: parte, alReves: der, uv: _encima);
    // Las tapas de adelante y de atrás, en cuadritos para que se dejen doblar.
    for (final (k, atras) in [(0, true), (fs.length - 1, false)]) {
      final c = p[k], z = c[0].$3;
      const n = 9;
      final ys = <(double, double)>[];
      for (var j = 0; j < c.length - 1; j++) {
        final u = c[j], v = c[j + 1], q = max(1, ((v.$2 - u.$2) / .06).round());
        for (var h = 0; h < q; h++) {
          ys.add((u.$1 + (v.$1 - u.$1) * h / q, u.$2 + (v.$2 - u.$2) * h / q));
        }
      }
      ys.add((c.last.$1, c.last.$2));
      final tapa = [for (final (x, y) in ys) [for (var h = 0; h <= n; h++) (x * h / n, y, z)]];
      t.tela(tapa, (i, j) => M.pintado, parte: (i, j) => atras ? 1 : 0, alReves: der != atras, uv: atras ? _atras : _frente);
    }
    // El borde de los guardabarros, del color de la carrocería, y lo oscuro de adentro.
    for (final e in const [ejeDelante, ejeAtras]) {
      const n = 16;
      final fila = <List<P3>>[];
      for (var k = 0; k <= n; k++) {
        final a = pi * (-.04 + 1.08 * k / n), f = e + cos(a) * .43, y = radioRueda + sin(a) * .42, w = ancho(f) + bulto(f);
        fila.add([(l * (w - .30), y - .01, -f), (l * (w + .030), y, -f), (l * (w + .038), radioRueda + sin(a) * .47, -(e + cos(a) * .48)), (l * (w - .02), radioRueda + sin(a) * .53, -(e + cos(a) * .54))]);
      }
      t.tela(fila, (i, j) => j == 0 ? M.hueco : null, alReves: !der, parte: (i, j) => e > 0 ? 0 : 1);
      t.tela(fila, (i, j) => j == 0 ? null : M.pintado, alReves: !der, parte: (i, j) => e > 0 ? 0 : 1, uv: _costado);
      t.caja((l * .55, .42, -e), (.02, .62, .92), M.hueco);
      // Faldón contra el barro.
      t.caja((l * .84, .20, -(e - .50)), (.26, .28, .02), M.pintado, mancha: _color(m == Modelo.impreza ? 1 : (m == Modelo.lancer ? 1 : 3)));
    }
    // El estribo, el retrovisor y su brazo.
    t.caja((l * .90, .235, 0), (.08, .09, 1.62), M.negro);
    final yEspejo = tabla(o.cintura, .62) + .10;
    t.caja((l * .985, yEspejo, -.58), (.19, .125, .11), M.pintado, parte: der ? 3 : 2, corre: .025, angosta: .82, mancha: _color(m == Modelo.chucho ? 4 : (m == Modelo.hyundai ? 2 : 0)));
    t.caja((l * .985, yEspejo - .004, -.522), (.15, .085, .01), M.vidrio, parte: der ? 3 : 2);
    t.caja((l * .87, yEspejo - .045, -.60), (.12, .03, .05), M.negro);
    // Escapes: el BMW, dos por lado.
    if (m == Modelo.bmw) {
      for (final x in const [.39, .53]) {
        t.tubo((l * x, .30, 1.96), (l * x, .30, 2.19), .056, 14, M.metal, tapa: M.hueco);
      }
    } else {
      t.tubo((l * .46, .30, 1.96), (l * .46, .30, 2.17), .060, 14, M.metal, tapa: M.hueco);
    }
  }

  // La cabina: los vidrios van en la pintura.
  final f0 = o.cabina.first.$1, f1 = o.cabina.last.$1;
  final gs = [for (var i = 0; i <= 44; i++) f0 + (f1 - f0) * i / 44];
  for (final der in [true, false]) {
    final l = der ? 1.0 : -1.0;
    final p = [
      for (final f in gs)
        () {
          final y0 = tabla(o.cintura, f) - .04, y1 = max(y0 + .015, tabla(o.cabina, f)), h = y1 - y0, wb = tabla(o.abajo, f), wr = tabla(o.arriba, f);
          double x(double k) => wb + (wr - wb) * k;
          return [(l * wb, y0, -f), (l * x(.14), y0 + h * .14, -f), (l * (x(.5) + .006), y0 + h * .5, -f), (l * x(.80), y0 + h * .80, -f), (l * x(.95), y0 + h * .955, -f), (l * (x(1) - .05), y1 - .003, -f), (l * wr * .5, y1 + .010, -f), (0.0, y1 + .015, -f)];
        }(),
    ];
    t.tela(p, (i, j) => j < 4 ? M.pintado : null, parte: (i, j) => der ? 3 : 2, alReves: der, uv: _costado);
    t.tela(p, (i, j) => j < 4 ? null : M.pintado, parte: (i, j) => gs[i] > 0 ? 0 : 1, alReves: der, uv: _encima);
  }

  if (m == Modelo.hyundai) {
    // Las aletas de las esquinas de adelante, dos por lado.
    for (final l in const [-1.0, 1.0]) {
      for (final (y, a) in const [(.36, .20), (.50, .15)]) {
        t.caja((l * .90, y, -1.80), (a, .016, .30), M.pintado, parte: 0, inclina: -.16, mancha: _color(y < .4 ? 2 : 4));
      }
    }
  }
  if (m == Modelo.bmw) _policia(t, o);
  _luces(t, m);
  _aleron(t, m);

  // Los detalles del techo y del capó.
  final techo = tabla(o.cabina, -.05);
  P3 sobre(double f, double sube) => (0, tabla(o.cintura, f) + sube, -f);
  if (m == Modelo.impreza) {
    // La toma de aire grande del capó.
    final (_, y, z) = sobre(1.24, .075);
    t.caja((0, y, z), (.62, .10, .50), M.pintado, corre: .05, angosta: .84, inclina: .13, mancha: _color(0));
    t.caja((0, y - .012, z - .245), (.52, .062, .02), M.hueco);
    t.caja((0, y - .012, z - .252), (.012, .062, .02), M.negro);
  }
  if (m == Modelo.chucho) {
    // Las dos barras de luces sobre el capó.
    for (final l in const [-1.0, 1.0]) {
      final (_, y, z) = sobre(1.50, .070);
      t.caja((l * .40, y, z), (.30, .075, .06), M.negro);
      for (final d in const [-.105, -.035, .035, .105]) {
        t.caja((l * .40 + d, y, z - .032), (.058, .050, .012), M.farol, parte: 0);
      }
      t.caja((l * .40, y - .045, z + .01), (.05, .05, .05), M.metal);
    }
  }
  // La toma del techo, las antenas y los limpiaparabrisas.
  if (m != Modelo.bmw) {
    t.caja((0, techo + .040, .06), (.40, .080, .44), M.pintado, corre: .07, angosta: .84, mancha: _color(m == Modelo.citroen || m == Modelo.chucho || m == Modelo.toyota || m == Modelo.hyundai || m == Modelo.ford ? 1 : 0));
    t.caja((0, techo + .034, -.165), (.33, .050, .02), M.hueco);
  }
  for (final x in m == Modelo.bmw ? const <double>[] : m == Modelo.citroen ? const [-.10, .0, .10] : const [-.22]) {
    t.tubo((x, techo, .52), (x, techo + (m == Modelo.citroen ? .13 : .34), .60), .008, 5, M.negro, r2: .004);
  }
  final vf = f1 - .06, vy = tabla(o.cabina, vf) + .028;
  for (final x in const [-.42, .16]) {
    // Los de El Chucho, acostados: levantados le quedan como cejas.
    t.tubo((x, vy, -vf), m == Modelo.chucho ? (x + .30, vy + .008, -vf + .012) : (x + .40, vy + .055, -vf + .095), .008, 5, M.negro);
  }
  // Atrás: la placa con el apodo y el difusor con sus aletas. Adelante: el labio.
  final yp = o.placa;
  t.cuadro((-.315, yp - .085, 2.095), (.315, yp - .085, 2.095), (.315, yp + .085, 2.095), (-.315, yp + .085, 2.095), M.placa, parte: 1);
  t.caja((0, .25, 2.04), (1.24, .13, .14), M.negro, parte: 1, corre: -.03);
  for (final x in const [-.30, -.15, 0.0, .15, .30]) {
    t.caja((x, .235, 2.10), (.016, .14, .18), M.negro, parte: 1);
  }
  for (final (a, b) in const [(-.92, -.46), (-.46, 0.0), (0.0, .46), (.46, .92)]) {
    // En tramos: así sigue la curva de la nariz.
    t.cuadro((a, .165, -2.18), (b, .165, -2.18), (b, .165, -1.80), (a, .165, -1.80), M.negro, parte: 0);
    t.cuadro((a, .200, -2.16), (b, .200, -2.16), (b, .200, -1.80), (a, .200, -1.80), M.negro, parte: 0);
    t.cuadro((a, .165, -2.18), (b, .165, -2.18), (b, .200, -2.16), (a, .200, -2.16), M.negro, parte: 0);
  }
  t.cuadro((-.8, .23, -1.95), (.8, .23, -1.95), (.8, .23, 1.95), (-.8, .23, 1.95), M.hueco);
  return t.lista();
}

/// Lo que solo lleva el BMW: la barra de luces, las aletas del techo y las piezas de carbono.
void _policia(Taller t, _Forma o) {
  double techo(double f) => tabla(o.cabina, f) + .012;
  // La barra: baja y angosta, pegada al techo. Rojas a la izquierda, azules a la derecha; las de las puntas, en diagonal.
  const zb = .10, rojo = M.policiaRoja, azul = M.policiaAzul;
  final y = techo(-zb) + .016;
  t.caja((0, y, zb), (.88, .018, .125), M.negro);
  t.caja((0, y + .024, zb), (.05, .030, .100), M.negro);
  t.caja((0, y + .042, zb), (.80, .006, .085), M.negro, angosta: .96);
  for (final l in const [-1.0, 1.0]) {
    t.caja((l * .34, y - .018, zb), (.04, .03, .10), M.negro);
    for (var k = 0; k < 3; k++) {
      t.caja((l * (.083 + k * .114), y + .024, zb), (.108, .030, .105), l < 0 ? rojo : azul, angosta: .97);
    }
    // La punta: por delante y por detrás se va cerrando.
    P3 p(double x, double yy, double z) => (l * x, y + yy, zb + z);
    final m = l < 0 ? rojo : azul;
    void cara(P3 a, P3 b, P3 c, P3 d) => l > 0 ? t.cuadro(a, b, c, d, m) : t.cuadro(b, a, d, c, m);
    cara(p(.368, .009, .0525), p(.432, .009, .020), p(.426, .039, .018), p(.368, .039, .051));
    cara(p(.432, .009, -.020), p(.368, .009, -.0525), p(.368, .039, -.051), p(.426, .039, -.018));
    cara(p(.432, .009, .020), p(.432, .009, -.020), p(.426, .039, -.018), p(.426, .039, .018));
    cara(p(.368, .039, .051), p(.426, .039, .018), p(.426, .039, -.018), p(.368, .039, -.051));
  }
  // Las aletas de atrás del techo.
  for (final x in const [-.42, -.25, -.085, .085, .25, .42]) {
    t.caja((x, techo(-.80) + .012, .80), (.014, .060, .17), M.carbono, corre: .05, angosta: .6);
  }
  for (final l in const [-1.0, 1.0]) {
    // Los faldones anchos, con su punta levantada antes de la rueda; y las aletas de las esquinas de adelante.
    t.caja((l * .945, .215, 0), (.15, .035, 1.56), M.carbono);
    t.caja((l * 1.0, .275, .66), (.022, .15, .24), M.carbono, corre: .05, angosta: .7);
    t.caja((l * 1.0, .260, -.68), (.022, .11, .20), M.carbono, corre: .05, angosta: .7);
    t.caja((l * .90, .36, -1.80), (.20, .016, .30), M.carbono, parte: 0, inclina: -.16);
    t.caja((l * .90, .50, -1.80), (.15, .016, .30), M.carbono, parte: 0, inclina: -.16);
    // Las salidas de aire del capó.
    for (var k = 0; k < 3; k++) {
      final f = 1.30 + k * .10;
      t.caja((l * .43, tabla(o.cintura, f) + .022, -f), (.30, .016, .06), M.negro, parte: 0, inclina: -.25);
    }
  }
}

/// Los focos: van apenas por delante de los pintados, y son los que alumbran, frenan y se rompen.
void _luces(Taller t, Modelo m) {
  void foco(double x, double y, double r) {
    const n = 12;
    P3 en(int k, double q) => (x + cos(2 * pi * k / n) * r * q, y + sin(2 * pi * k / n) * r * q, -2.068);
    for (var k = 0; k < n; k++) {
      t.cuadro(en(k, 1), en(k, .0), en(k, .0), en(k + 1, 1), M.farol, parte: 0);
    }
  }

  void franja(double x0, double y0, double x1, double y1, double alto, {bool atras = true, int stop = M.stop}) {
    const n = 5;
    final z = atras ? 2.070 : -2.070;
    for (final l in const [-1.0, 1.0]) {
      for (var k = 0; k < n; k++) {
        final a = k / n, b = (k + 1) / n;
        final xa = l * (x0 + (x1 - x0) * a), xb = l * (x0 + (x1 - x0) * b), ya = y0 + (y1 - y0) * a, yb = y0 + (y1 - y0) * b;
        t.cuadro((xa, ya - alto / 2, z), (xb, yb - alto / 2, z), (xb, yb + alto / 2, z), (xa, ya + alto / 2, z), atras ? stop : M.farol, parte: atras ? 1 : 0);
      }
    }
  }

  for (final l in const [-1.0, 1.0]) {
    for (final (x, y, r) in switch (m) {
      Modelo.chucho => const [(.74, .725, .030), (.89, .765, .024)],
      Modelo.impreza => const [(.63, .722, .034), (.82, .728, .036), (.73, .455, .070)],
      Modelo.citroen => const [(.67, .652, .030), (.82, .658, .030)],
      Modelo.hyundai => const [(.71, .752, .028), (.87, .785, .028)],
      Modelo.toyota => const [(.67, .716, .026), (.84, .752, .026)],
      Modelo.lancer => const [(.60, .706, .030), (.77, .722, .032), (.75, .445, .058)],
      Modelo.bmw => const [(.66, .690, .024), (.81, .712, .024)],
      Modelo.ford => const [(.68, .735, .028), (.85, .768, .026)],
    }) {
      foco(l * x, y, r);
    }
  }
  switch (m) {
    case Modelo.chucho:
      franja(.54, .855, .77, .880, .040);
    case Modelo.impreza:
      franja(.68, .885, .775, .885, .050);
      franja(.69, .705, .81, .705, .040);
    case Modelo.citroen:
      franja(.62, .955, .765, .968, .034);
      franja(.62, .895, .80, .895, .026);
      for (var k = 0; k < 4; k++) {
        if (k < 2) franja(.545 + k * .11, .816 + k * .010, .605 + k * .11, .820 + k * .010, .022, atras: false);
      }
    case Modelo.lancer:
      franja(.58, .885, .78, .900, .042);
      franja(.60, .765, .81, .768, .034);
    case Modelo.toyota:
      franja(.60, .925, .80, .935, .040);
      franja(.04, .925, .56, .925, .018);
    case Modelo.hyundai:
      franja(.64, .945, .80, .965, .036);
      franja(.78, .865, .82, .925, .036);
    case Modelo.bmw:
      // Delgados, en ángulo: la línea larga y su punta que sube. Y la del centro, abajo, entre las aletas.
      franja(.44, .862, .82, .872, .026, stop: M.stopAhumado);
      franja(.795, .885, .825, .950, .028, stop: M.stopAhumado);
      t.cuadro((-.045, .30, 2.125), (.045, .30, 2.125), (.045, .39, 2.125), (-.045, .39, 2.125), M.stopAhumado, parte: 1);
      for (final l in const [-1.0, 1.0]) {
        t.cuadro((l > 0 ? .56 : -.90, .738, -2.069), (l > 0 ? .90 : -.56, .738, -2.069), (l > 0 ? .90 : -.56, .750, -2.069), (l > 0 ? .56 : -.90, .750, -2.069), M.farol, parte: 0);
      }
    case Modelo.ford:
      franja(.60, .935, .80, .950, .038);
      franja(.77, .850, .81, .915, .036);
  }
}

/// El alerón de cada uno.
void _aleron(Taller t, Modelo m) {
  // Una tabla de [x] a -[x], con su frente y su letrero hacia atrás.
  void tablaDe(double x, double y, double z, double fondo, double alto, double inclina, int color, {bool letrero = false, double grueso = .03}) {
    t.caja((0, y, z), (x * 2, grueso, fondo), M.pintado, inclina: inclina, mancha: _color(color));
    if (!letrero) return;
    final zb = z + fondo / 2 + .004, yb = y + fondo / 2 * inclina;
    (double, double) u(double a, double b) => ((a / x + 1) * 240 / 1024, (984 + (.5 - b) * 40) / 1024);
    t.cuadro((-x, yb - alto / 2, zb), (x, yb - alto / 2, zb), (x, yb + alto / 2, zb), (-x, yb + alto / 2, zb), M.pintado, uv: [u(-x, -.5), u(x, -.5), u(x, .5), u(-x, .5)]);
    t.caja((0, yb, zb - .014), (x * 2, alto, .018), M.pintado, mancha: _color(color));
  }

  void lados(double x, double y0, double y1, double z0, double z1, int color, {double corre = .05}) {
    for (final l in const [-1.0, 1.0]) {
      t.caja((l * x, (y0 + y1) / 2, (z0 + z1) / 2), (.024, y1 - y0, z1 - z0), M.pintado, corre: corre, mancha: _color(color));
    }
  }

  void postes(double x, double y0, double y1, double z, int color, {double fondo = .16}) {
    for (final l in const [-1.0, 1.0]) {
      t.caja((l * x, (y0 + y1) / 2, z), (.030, y1 - y0, fondo), M.pintado, corre: .06, angosta: .86, mancha: _color(color));
    }
  }

  switch (m) {
    case Modelo.chucho: // Dos pisos negros con las tapas curvas.
      postes(.40, 1.02, 1.50, 1.74, 4);
      tablaDe(.90, 1.335, 1.88, .26, .05, .12, 4);
      tablaDe(.96, 1.515, 1.93, .30, .115, .16, 4, letrero: true);
      lados(.965, 1.24, 1.60, 1.72, 2.10, 4);
    case Modelo.impreza: // El cajón azul con sus divisiones, sobre el maletero.
      tablaDe(.84, 1.235, 1.86, .34, .04, .10, 0);
      tablaDe(.84, 1.455, 1.90, .36, .115, .14, 0, letrero: true);
      lados(.85, 1.04, 1.50, 1.68, 2.08, 0);
      for (final x in const [-.51, -.17, .17, .51]) {
        t.caja((x, 1.345, 1.88), (.018, .20, .30), M.pintado, corre: .02, mancha: _color(1));
      }
      postes(.50, 1.02, 1.24, 1.82, 1);
    case Modelo.citroen: // Al filo del techo, con las tapas largas que bajan.
      tablaDe(.80, 1.475, 1.80, .46, .04, .06, 1);
      tablaDe(.88, 1.545, 2.02, .24, .115, .20, 1, letrero: true);
      lados(.885, 1.22, 1.60, 1.78, 2.14, 1, corre: -.02);
      lados(.899, 1.545, 1.575, 1.80, 2.12, 5, corre: -.01);
      postes(.34, 1.36, 1.50, 1.92, 1, fondo: .10);
    case Modelo.lancer: // Uno solo, alto y grueso, con el soporte del medio.
      postes(.60, 1.03, 1.44, 1.80, 0, fondo: .20);
      t.caja((0, 1.23, 1.82), (.026, .38, .14), M.pintado, corre: .05, mancha: _color(2));
      tablaDe(.90, 1.455, 1.90, .34, .125, .14, 1, letrero: true, grueso: .045);
      lados(.91, 1.32, 1.55, 1.70, 2.12, 0);
    case Modelo.toyota: // Negro, de dos pisos, detrás del techo, con las tapas anchas y sus tres soportes.
      tablaDe(.82, 1.375, 1.90, .30, .04, .10, 4);
      tablaDe(.90, 1.565, 1.98, .30, .115, .18, 4, letrero: true);
      lados(.905, 1.29, 1.64, 1.74, 2.14, 4, corre: .03);
      lados(.919, 1.60, 1.63, 1.80, 2.12, 2, corre: .01);
      for (final x in const [-.34, 0.0, .34]) {
        t.caja((x, 1.33, 1.82), (.022, .44, .20), M.pintado, corre: .06, mancha: _color(4));
      }
    case Modelo.hyundai: // Alto y ancho, sostenido por las puntas: el vidrio de atrás queda a la vista.
      tablaDe(.90, 1.60, 1.98, .32, .12, .20, 1, letrero: true, grueso: .04);
      tablaDe(.84, 1.43, 1.98, .20, .03, .08, 2);
      lados(.915, 1.33, 1.69, 1.72, 2.16, 0, corre: .07);
      lados(.929, 1.35, 1.40, 1.76, 2.14, 2, corre: .01);
      postes(.60, 1.10, 1.60, 1.86, 1, fondo: .20);
    case Modelo.bmw: // Todo de carbono, sobre el maletero: dos soportes inclinados y las tapas grandes.
      t.caja((0, 1.395, 1.93), (1.80, .035, .34), M.carbono, inclina: .14);
      t.caja((0, 1.445, 2.09), (1.80, .115, .022), M.carbono);
      t.caja((0, 1.075, 1.98), (1.36, .030, .16), M.carbono, inclina: .20);
      for (final l in const [-1.0, 1.0]) {
        t.caja((l * .46, 1.215, 1.80), (.030, .36, .22), M.carbono, corre: .10, angosta: .80);
        t.caja((l * .905, 1.36, 1.90), (.026, .28, .44), M.carbono, corre: .06);
      }
    case Modelo.ford: // Negro, al filo del techo, con las tapas naranjas.
      tablaDe(.80, 1.43, 1.84, .40, .04, .08, 4);
      tablaDe(.89, 1.575, 1.99, .30, .115, .18, 4, letrero: true);
      lados(.895, 1.27, 1.65, 1.74, 2.14, 4, corre: .04);
      lados(.909, 1.57, 1.62, 1.82, 2.12, 0, corre: .01);
      postes(.36, 1.36, 1.58, 1.88, 4, fondo: .16);
  }
}
