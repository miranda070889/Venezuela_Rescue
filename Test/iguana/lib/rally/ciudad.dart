/// La ciudad: bulevares con árboles, un barrio viejo de calles más angostas, rotondas enormes, un río con su puente, parques,
/// miradores, subidas y bajadas largas, callejones (los atajos) y calles que no son.
///
/// Aquí el camino no lo pone trazado.dart: sale de un plano escrito a mano ([planoCentro]), y todo es de cuentas exactas. Lo
/// libre es la suma de unas figuras de lados rectos; el borde de esa suma son las paredes. Contra esas mismas rayas choca el auto
/// (fisica.dart) y sobre ellas se dibujan las casas y las barandas (mundo.dart): lo que se ve es lo que se choca.
library;

import 'dart:math';
import 'dart:typed_data';

import 'pista.dart' show paso, pasosTrozo;

/// Lo que hay a un lado de la calle: casas pegadas, o una baranda de piedra y detrás el río, un parque, o la ladera con la ciudad
/// abajo.
enum Orilla { casas, rio, parque, mirador }

/// Una calle que no es. [lado]: 0, sigue derecho donde el camino dobla; 1 o -1, sale a ese lado de la mitad de la cuadra. Anda [a]
/// metros, dobla [giro] grados y a los [b] está tapada.
class Falsa {
  const Falsa(this.lado, this.a, this.giro, this.b);
  final int lado, a, giro, b;
}

/// Una recta de [pasos] (de dos metros) y la curva en que acaba: [giro] grados (a la derecha, positivo) con más o menos [radio]
/// metros. [medio]: de su centro a la pared.
class Cuadra {
  const Cuadra(
    this.pasos,
    this.giro,
    this.radio,
    this.medio, {
    this.sube = 0,
    this.izq = Orilla.casas,
    this.der = Orilla.casas,
    this.medioI,
    this.medioD,
    this.rotonda = 0,
    this.lomo = 0,
    this.escalones = 0,
    this.atajo = 0,
    this.falsas = const [],
    this.arboles = false,
    this.puerta = false,
    this.liso = false,
  });
  final int pasos, giro;
  final double radio, medio;

  /// Lo que sube de punta a punta (m); lo que se levanta en la mitad de la recta (un puente); y cuántos descansos tiene la cuesta:
  /// en el filo de cada uno, a toda velocidad, el auto vuela.
  final double sube, lomo;
  final int escalones;
  final Orilla izq, der;

  /// Más ancha de un lado (una plaza).
  final double? medioI, medioD;

  /// En la mitad hay una rotonda de tantos metros de radio, con algo en el centro: se pasa por cualquiera de los dos lados.
  final double rotonda;

  /// De su curva sigue derecho un callejón que vuelve al camino tantas curvas más adelante. Es más largo, con menos vueltas.
  final int atajo;
  final List<Falsa> falsas;

  /// Con árboles en las aceras; con un arco de piedra que cruza por encima; y si es de pavimento (si no, de adoquines).
  final bool arboles, puerta, liso;
}

/// Va casi todo hacia el norte, sin devolverse: ninguna calle pasa cerca de otra.
const planoCentro = [
  Cuadra(95, 30, 60, 9.2, sube: 3, arboles: true, liso: true), // 0
  Cuadra(45, -60, 26, 6.5, sube: 4, falsas: [Falsa(0, 32, 40, 22)], liso: true), // 1
  Cuadra(28, -60, 20, 5.4, sube: 3, falsas: [Falsa(0, 30, 50, 24)]), // 2
  Cuadra(32, 40, 40, 5.4, sube: 2, puerta: true), // 3
  Cuadra(24, 50, 24, 6, sube: 2, falsas: [Falsa(0, 34, -60, 24)]), // 4
  Cuadra(104, 50, 36, 8.7, rotonda: 38, arboles: true), // 5
  Cuadra(92, 40, 40, 8.2, sube: -20, arboles: true, liso: true), // 6
  Cuadra(62, -14, 150, 6.5, izq: Orilla.rio, liso: true), // 7
  Cuadra(62, 14, 150, 6.5, izq: Orilla.rio, liso: true), // 8
  Cuadra(38, -90, 18, 6.5, izq: Orilla.rio, liso: true), // 9
  Cuadra(26, 0, 0, 5.5, izq: Orilla.rio, der: Orilla.rio, lomo: 3), // 10
  Cuadra(6, -60, 18, 5.2), // 11
  Cuadra(20, 65, 15, 4.6, sube: 5, atajo: 2), // 12
  Cuadra(17, -65, 13, 4.4, sube: 4), // 13
  Cuadra(17, 65, 13, 4.4, sube: 4), // 14
  Cuadra(24, -85, 14, 4.8, sube: 6, falsas: [Falsa(0, 26, 60, 20)]), // 15
  Cuadra(22, -40, 24, 5, sube: 5), // 16
  Cuadra(40, 75, 17, 5, sube: 1, medioD: 22), // 17
  Cuadra(20, 50, 18, 4.8, sube: 3), // 18
  Cuadra(24, 45, 24, 5.4, sube: 2, falsas: [Falsa(0, 34, -50, 24)]), // 19
  Cuadra(48, 40, 60, 6.5, sube: -4, izq: Orilla.parque, liso: true), // 20
  Cuadra(58, -30, 90, 6.5, sube: -11, izq: Orilla.parque, liso: true), // 21
  Cuadra(46, 30, 60, 6.5, sube: -7, izq: Orilla.parque, liso: true), // 22
  Cuadra(70, -70, 28, 6.5, rotonda: 28), // 23
  Cuadra(34, -55, 22, 5.6, sube: 4, falsas: [Falsa(0, 34, 55, 24)]), // 24
  Cuadra(26, 60, 20, 5.2, sube: 3, puerta: true), // 25
  Cuadra(22, -70, 14, 4.6, sube: 5, atajo: 2), // 26
  Cuadra(16, 70, 13, 4.4, sube: 4), // 27
  Cuadra(18, -70, 13, 4.4, sube: 4), // 28
  Cuadra(26, 40, 30, 5.4, sube: 5), // 29
  Cuadra(44, -75, 20, 9, sube: 1, der: Orilla.mirador), // 30
  Cuadra(30, 35, 40, 6, sube: 3, falsas: [Falsa(1, 30, -60, 24)]), // 31
  Cuadra(70, -50, 30, 6.5, rotonda: 28), // 32
  Cuadra(40, 60, 28, 6, sube: -7, der: Orilla.parque, liso: true), // 33
  Cuadra(44, -35, 60, 6.5, sube: -7, der: Orilla.parque, liso: true), // 34
  Cuadra(34, 55, 26, 6, izq: Orilla.mirador, der: Orilla.mirador, lomo: 2), // 35
  Cuadra(40, -45, 45, 7, sube: 8, falsas: [Falsa(1, 34, -70, 20)]), // 36
  Cuadra(130, -30, 70, 8.7, sube: -24, escalones: 3, arboles: true), // 37
  Cuadra(74, 0, 0, 9.2, arboles: true), // 38
];

/// Una pared: de [ax],[az] a [bx],[bz], y hacia dónde queda lo libre.
class Muro {
  Muro(this.ax, this.az, this.bx, this.bz, this.trozo, {this.que = Orilla.casas, this.casa = true})
    : largo = sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az)),
      nx = -(bz - az) / sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az)),
      nz = (bx - ax) / sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
  final double ax, az, bx, bz, nx, nz, largo;

  /// En qué trozo del dibujo va; qué hay detrás; y si se dibuja (si no: una rotonda, un árbol o lo que tapa una calle).
  final int trozo;
  final Orilla que;
  final bool casa;

  /// Lo que se alarga por detrás de cada punta donde dobla hacia la calle: que por el rincón no se cuele nadie.
  double antes = 0, despues = 0;
}

/// Un pedazo de calle: una figura de lados rectos, sin entrantes.
class _Pieza {
  _Pieza(this.p, this.trozo, [this.lados = const []]) {
    for (final (x, z) in p) {
      x0 = min(x0, x);
      x1 = max(x1, x);
      z0 = min(z0, z);
      z1 = max(z1, z);
    }
  }

  /// Sus puntas, contra las agujas del reloj vistas desde arriba; y qué hay del otro lado de la raya que sale de cada una.
  final List<(double, double)> p;
  final List<Orilla> lados;
  final int trozo;
  double x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9;

  bool tiene(double x, double z) {
    if (x < x0 || x > x1 || z < z0 || z > z1) return false;
    for (var k = 0; k < p.length; k++) {
      final (ax, az) = p[k];
      final (bx, bz) = p[(k + 1) % p.length];
      if ((bx - ax) * (z - az) - (bz - az) * (x - ax) > 1e-9) return false;
    }
    return true;
  }

  /// Qué parte de la raya a-b queda adentro (0 a 1), o null.
  (double, double)? corta(double ax, double az, double bx, double bz) {
    if (max(ax, bx) < x0 || min(ax, bx) > x1 || max(az, bz) < z0 || min(az, bz) > z1) return null;
    var e = 0.0, s = 1.0;
    for (var k = 0; k < p.length; k++) {
      final (px, pz) = p[k];
      final (qx, qz) = p[(k + 1) % p.length];
      final fa = (qx - px) * (az - pz) - (qz - pz) * (ax - px), fb = (qx - px) * (bz - pz) - (qz - pz) * (bx - px);
      if (fa > 0 && fb > 0) return null;
      if (fa > 0) e = max(e, fa / (fa - fb));
      if (fb > 0) s = min(s, fa / (fa - fb));
    }
    return s - e > 1e-6 ? (e, s) : null;
  }
}

/// Una rotonda: dónde está, en qué muestra del camino, su radio, y el de la isla del centro.
class Rotonda {
  const Rotonda(this.x, this.z, this.i, this.radio, this.isla);
  final double x, z, radio, isla;
  final int i;

  /// Por dónde se le da la vuelta.
  double get vuelta => (radio + isla) / 2;

  /// A cuánto del centro del camino se va a [q] metros de la mitad: entra derecho, da la vuelta en redondo y sale derecho.
  double desvio(double q) {
    final v = vuelta, a = q.abs();
    return a < .6 * v ? sqrt(v * v - a * a) : max(0, (v / .6 - a) * .75);
  }
}

/// Una calle aparte: su lugar cada dos metros. Las que se acaban antes repiten el último.
class Lateral {
  Lateral(this.i, this.lado, this.recta, this.vuelve, this.medio);

  /// La muestra del camino donde nace; a qué lado; si nace en la mitad de una cuadra.
  final int i, lado;
  final bool recta;

  /// La muestra del camino donde vuelve (-1: no vuelve, está tapada).
  final int vuelve;
  final double medio;
  final x = <double>[], z = <double>[], rumbo = <double>[], curva = <double>[];
  double largo = 0;
  int get ultima => (largo / paso).ceil();
  final _piezas = <_Pieza>[];
  bool get atajo => vuelve >= 0;
}

class Ciudad {
  Ciudad(this.plano) {
    _trazar();
    _levantar();
    _paredes();
  }
  final List<Cuadra> plano;

  /// De su centro a la pared, en las calles que no son y en los callejones.
  static const medioFalsa = 4.2, medioCallejon = 2.7;

  /// El alto de la acera, y lo que ocupa en las calles aparte.
  static const alto = .11, aceraAparte = .5;

  /// Lo que ocupa la acera en la muestra [i].
  double acera(int i) => aceras[i];

  final x = <double>[], z = <double>[], rumbo = <double>[], curva = <double>[];

  /// De su centro a la pared, y qué hay ahí, a cada lado.
  final medioI = <double>[], medioD = <double>[], aceras = <double>[];
  final ladoI = <Orilla>[], ladoD = <Orilla>[];

  /// De cuál cuadra es cada muestra, y dónde empieza y acaba la recta de cada una.
  final cuadraDe = <int>[];
  final rectas = <(int, int)>[];
  final laterales = <Lateral>[];
  final rotondas = <Rotonda>[];

  /// Los troncos de los árboles de las aceras: son sólidos.
  final arboles = <({double x, double z, int i})>[];
  late final int meta;
  final _piezas = <_Pieza>[];
  int get n => x.length;
  int get trozos => (n - 1) ~/ pasosTrozo;

  /// Las muestras de cada calle aparte.
  static const muestrasLateral = 73;

  void _trazar() {
    // Para que salgan trozos completos, la última recta (después de la meta) se alarga lo que haga falta.
    int curvos(Cuadra c) => c.giro == 0 ? 0 : max(2, (c.giro.abs() * pi / 180 * c.radio / paso).round());
    final suma = plano.fold(0, (a, c) => a + c.pasos + curvos(c)), falta = (pasosTrozo - suma % pasosTrozo) % pasosTrozo;
    var px = 0.0, pz = 0.0, h = 0.0;
    void pon(double r, double cu, double i, double d, double ac, Orilla oi, Orilla od, int k) {
      x.add(px);
      z.add(pz);
      rumbo.add(r);
      curva.add(cu);
      medioI.add(i);
      medioD.add(d);
      aceras.add(ac);
      ladoI.add(oi);
      ladoD.add(od);
      cuadraDe.add(k);
    }

    double aceraDe(Cuadra c) => c.arboles ? 2.1 : c.medio > 5 ? 1.0 : .65;
    pon(0, 0, plano[0].medio, plano[0].medio, aceraDe(plano[0]), plano[0].izq, plano[0].der, 0);
    for (final (k, c) in plano.indexed) {
      final m = c.pasos + (k == plano.length - 1 ? falta : 0), i0 = n - 1, antes = k == 0 ? c.medio : plano[k - 1].medio;
      if (k == plano.length - 1) meta = i0 + 24;
      for (var j = 1; j <= m; j++) {
        px += sin(h) * paso;
        pz -= cos(h) * paso;
        // Se ensancha poco a poco: al empezar viene de la de antes, y una plaza se abre y se cierra.
        final e = min(1.0, j / 6), w = antes + (c.medio - antes) * e, f = min(1.0, min(j, m - j) / 7);
        pon(h, 0, w + ((c.medioI ?? c.medio) - w) * f, w + ((c.medioD ?? c.medio) - w) * f, aceraDe(c), c.izq, c.der, k);
      }
      rectas.add((i0, n - 1));
      if (c.rotonda > 0) {
        final j = i0 + m ~/ 2;
        rotondas.add(Rotonda(x[j], z[j], j, c.rotonda, c.rotonda * (c.rotonda > 30 ? .40 : .36)));
      }
      if (c.giro == 0) continue;
      final q = curvos(c), g = c.giro * pi / 180, r = q * paso / g, cx = px + cos(h) * r, cz = pz + sin(h) * r;
      curva[n - 1] = .5 / r;
      for (var j = 1; j <= q; j++) {
        final a = h + g * j / q;
        px = cx - cos(a) * r;
        pz = cz - sin(a) * r;
        pon(a, j == q ? .5 / r : 1 / r, c.medio, c.medio, aceraDe(c), c.izq, c.der, k);
      }
      h += g;
    }

    // Las figuras del camino: por pedazos, más cortos en las curvas.
    for (var a = 0; a < n - 1;) {
      var b = a + 1;
      final corta = curva[a + 1].abs() > 1e-9 || medioI[a] != medioI[a + 1] || medioD[a] != medioD[a + 1];
      final tope = corta ? 2 : 10;
      while (b < n - 1 && b - a < tope && b % pasosTrozo != 0 && ladoI[b] == ladoI[b + 1] && ladoD[b] == ladoD[b + 1] && (corta || curva[b + 1].abs() < 1e-9 && medioI[b] == medioI[b + 1] && medioD[b] == medioD[b + 1])) {
        b++;
      }
      _piezas.add(_tramo(x, z, rumbo, a, b, (k) => medioI[k], (k) => medioD[k], a ~/ pasosTrozo, ladoI[a + 1], ladoD[a + 1]));
      a = b;
    }
    for (final r in rotondas) {
      const m = 28;
      _piezas.add(_Pieza([for (var k = 0; k < m; k++) (r.x + r.radio * cos(-2 * pi * k / m), r.z + r.radio * sin(-2 * pi * k / m))], r.i ~/ pasosTrozo));
    }

    // Las calles aparte.
    for (final (k, c) in plano.indexed) {
      final (r0, r1) = rectas[k];
      for (final f in c.falsas) {
        final i = f.lado == 0 ? r1 : (r0 + r1) ~/ 2;
        _lateral(Lateral(i, f.lado == 0 ? -c.giro.sign : f.lado, f.lado != 0, -1, medioFalsa), [
          if (f.lado != 0) (0, f.lado * 75, 11),
          (f.a.toDouble(), f.giro, 11),
          (f.b.toDouble(), 0, 0),
        ]);
      }
      if (c.atajo > 0) {
        // Derecho desde donde el camino dobla, una sola vuelta, y sale en el rumbo que lleva el camino más adelante.
        final fin = k + 1 + c.atajo < rectas.length ? rectas[k + 1 + c.atajo].$1 : n - 1, h1 = rumbo[r1], h2 = rumbo[fin];
        final ux = sin(h1), uz = -cos(h1), vx = sin(h2), vz = -cos(h2), dx = x[fin] - x[r1], dz = z[fin] - z[r1], d = ux * vz - uz * vx;
        final a = (dx * vz - dz * vx) / d, b = (ux * dz - uz * dx) / d, t = 12 * tan((h2 - h1).abs() / 2);
        _lateral(Lateral(r1, -c.giro.sign, false, fin, medioCallejon), [(a - t, ((h2 - h1) * 180 / pi).round(), 12), (b - t, 0, 0)]);
      }
    }
  }

  /// El pedazo entre dos muestras.
  static _Pieza _tramo(List<double> x, List<double> z, List<double> rumbo, int a, int b, double Function(int) wi, double Function(int) wd, int trozo, Orilla oi, Orilla od) {
    (double, double) p(int k, double d) => (x[k] + cos(rumbo[k]) * d, z[k] + sin(rumbo[k]) * d);
    return _Pieza([p(a, -wi(a)), p(a, wd(a)), p(b, wd(b)), p(b, -wi(b))], trozo, [Orilla.casas, od, Orilla.casas, oi]);
  }

  /// [partes]: metros derecho, grados que dobla y con qué radio.
  void _lateral(Lateral l, List<(double, int, double)> partes) {
    final k = laterales.length;
    l.largo = partes.fold(0.0, (a, q) => a + q.$1 + q.$2.abs() * pi / 180 * q.$3);
    for (var j = 0; j < muestrasLateral; j++) {
      var t = min(j * paso, l.largo), px = x[l.i], pz = z[l.i], h = rumbo[l.i], cu = 0.0;
      for (final (recta, giro, r) in partes) {
        final q = min(t, recta);
        px += sin(h) * q;
        pz -= cos(h) * q;
        t -= q;
        cu = 0;
        if (t <= 0) break;
        final g = giro * pi / 180, arco = g.abs() * r;
        if (arco == 0) break;
        final f = min(1.0, t / arco), rr = r * g.sign, h2 = h + g * f, cx = px + cos(h) * rr, cz = pz + sin(h) * rr;
        px = cx - cos(h2) * rr;
        pz = cz - sin(h2) * rr;
        h = h2;
        cu = 1 / rr;
        t -= arco * f;
        if (t <= 0) break;
      }
      l.x.add(px);
      l.z.add(pz);
      l.rumbo.add(h);
      l.curva.add(j * paso > l.largo ? 0 : cu);
    }
    final fin = min(l.ultima, muestrasLateral - 1), por = muestrasLateral ~/ pasosTrozo;
    for (var a = 0; a < fin;) {
      var b = a + 1;
      final corta = l.curva[a].abs() > 0 || l.curva[b].abs() > 0;
      while (b < fin && b - a < (corta ? 2 : 10) && b % pasosTrozo != 0 && (corta || l.curva[b + 1] == 0)) {
        b++;
      }
      l._piezas.add(_tramo(l.x, l.z, l.rumbo, a, b, (_) => l.medio, (_) => l.medio, trozos + k * por + min(por - 1, a ~/ pasosTrozo), Orilla.casas, Orilla.casas));
      a = b;
    }
    laterales.add(l);
  }

  // --- El relieve ---
  static const _celda = 4.0, _lejosDe = 110.0, _cercaDe = 26.0;
  late final double _x0, _z0;
  late final int _nx, _nz;
  late final Float32List _alturas, _libres;

  /// La altura del río, y la del camino por su centro.
  late final double nivelRio;
  late final Float64List cima;

  /// Dónde se acaba cada descanso de una cuesta (muestras): ahí se vuela.
  final filos = <int>[];

  /// El suelo de toda la ciudad sale de lo que sube y baja el camino: cada punto se parece a la parte del camino que tiene más
  /// cerca. Es uno solo, así que las calles siempre empalman.
  void _levantar() {
    var h = Float64List(n), va = 0.0;
    for (final (k, c) in plano.indexed) {
      final (a, b) = rectas[k];
      final fin = k + 1 < rectas.length ? rectas[k + 1].$1 : n - 1;
      if (c.escalones > 0) {
        // Los descansos: seis pasos casi planos, y lo demás más empinado.
        final parte = (b - a) / (c.escalones + 1), peso = [for (var i = a; i < fin; i++) i < b && (i - a) % parte < 6 && i - a >= parte - 1 ? .12 : 1.0], suma = peso.reduce((p, q) => p + q);
        for (var q = 1; q <= c.escalones; q++) {
          filos.add((a + parte * q).ceil() + 6);
        }
        for (var i = a; i < fin; i++) {
          h[i + 1] = h[i] + c.sube * peso[i - a] / suma;
        }
      } else {
        for (var i = a + 1; i <= fin; i++) {
          final f = (i - a) / (fin - a), l = i <= b ? sin(pi * (i - a) / (b - a)) : 0.0;
          h[i] = va + c.sube * f + c.lomo * l * l;
        }
      }
      va = h[fin];
    }
    for (final r in const [3, 2]) {
      h = Float64List.fromList([
        for (var i = 0; i < n; i++) [for (var j = -r; j <= r; j++) h[(i + j).clamp(0, n - 1)]].reduce((a, b) => a + b) / (2 * r + 1),
      ]);
    }
    cima = h;
    final muelle = ladoI.indexOf(Orilla.rio);
    nivelRio = (muelle < 0 ? 0 : h[muelle + 30]) - 4.6;
    _x0 = x.reduce(min) - _lejosDe;
    _z0 = z.reduce(min) - _lejosDe;
    _nx = ((x.reduce(max) + _lejosDe - _x0) / _celda).ceil() + 2;
    _nz = ((z.reduce(max) + _lejosDe - _z0) / _celda).ceil() + 2;
    final suma = Float64List(_nx * _nz), pesos = Float64List(_nx * _nz);
    _libres = Float32List(_nx * _nz)..fillRange(0, _nx * _nz, 99);
    void riega(double px, double pz, double radio, void Function(int k, double d2) f) {
      final i0 = max(0, ((px - radio - _x0) / _celda).ceil()), i1 = min(_nx - 1, (px + radio - _x0) ~/ _celda), j0 = max(0, ((pz - radio - _z0) / _celda).ceil()), j1 = min(_nz - 1, (pz + radio - _z0) ~/ _celda);
      for (var j = j0; j <= j1; j++) {
        final dz = _z0 + j * _celda - pz;
        for (var i = i0; i <= i1; i++) {
          final dx = _x0 + i * _celda - px, d2 = dx * dx + dz * dz;
          if (d2 < radio * radio) f(j * _nx + i, d2);
        }
      }
    }

    for (var i = 0; i < n; i++) {
      final a = h[i], w = max(medioI[i], medioD[i]);
      riega(x[i], z[i], _cercaDe, (k, d2) {
        final p = 1 / ((d2 + 9) * (d2 + 9));
        suma[k] += a * p;
        pesos[k] += p;
        _libres[k] = min(_libres[k], sqrt(d2) - w);
      });
      if (i % 8 != 0) continue;
      riega(x[i], z[i], _lejosDe, (k, d2) {
        final p = 8 / ((d2 + 9) * (d2 + 9));
        suma[k] += a * p;
        pesos[k] += p;
      });
    }
    for (final r in rotondas) {
      riega(r.x, r.z, r.radio + 26, (k, d2) => _libres[k] = min(_libres[k], sqrt(d2) - r.radio));
    }
    for (final l in laterales) {
      for (var j = 0; j <= min(l.ultima, muestrasLateral - 1); j++) {
        riega(l.x[j], l.z[j], _cercaDe, (k, d2) => _libres[k] = min(_libres[k], sqrt(d2) - l.medio));
      }
    }
    _alturas = Float32List(_nx * _nz);
    for (var k = 0; k < suma.length; k++) {
      _alturas[k] = pesos[k] > 0 ? suma[k] / pesos[k] : 0;
    }
  }

  double _lee(Float32List v, double px, double pz) {
    final a = ((px - _x0) / _celda).clamp(0.0, _nx - 1.001), b = ((pz - _z0) / _celda).clamp(0.0, _nz - 1.001), i = a.floor(), j = b.floor(), k = j * _nx + i, f = a - i, g = b - j;
    return (v[k] * (1 - f) + v[k + 1] * f) * (1 - g) + (v[k + _nx] * (1 - f) + v[k + _nx + 1] * f) * g;
  }

  /// La altura del suelo es la misma mire quien mire.
  double suelo(double x, double z) => _lee(_alturas, x, z);

  /// Más o menos cuántos metros faltan de ahí a la orilla de la calle más cercana (99: muchos).
  double lejos(double x, double z) => _lee(_libres, x, z);

  /// Hasta dónde llega lo que se ve detrás de la baranda, en la muestra [i] y a ese lado: por dentro de una curva, no más allá de su centro.
  double fondo(int i, double lado) {
    final c = plano[cuadraDe[i]], puente = c.izq == Orilla.rio && c.der == Orilla.rio;
    if (puente) return lado < 0 ? 17 : 190;
    final w = lado < 0 ? medioI[i] : medioD[i];
    var k = 0.0;
    for (var j = max(0, i - 1); j <= min(n - 1, i + 1); j++) {
      k = max(k, curva[j] * lado);
    }
    return k > 0 ? max(1, min(62, 1 / k - w - 1)) : 62;
  }

  /// La altura del terreno a [e] metros por detrás de la baranda, que está a [y] de alto.
  double detras(Orilla que, double e, double y) => switch (que) {
    Orilla.rio => e < .4 ? y : nivelRio,
    Orilla.parque => y + .1 - min(3.0, e * .07),
    Orilla.mirador => y - min(17.0, e * .55),
    Orilla.casas => y,
  };

  // --- Las paredes ---
  final muros = <Muro>[];
  late final _Red _todas, _delCamino, _deCalles;
  late final _Cuadros<_Pieza> _camino;
  late final _Cuadros<(int, _Pieza)> _aparte;

  /// El borde de lo que ocupan juntas [piezas].
  static List<Muro> _borde(List<_Pieza> piezas) {
    final o = <Muro>[], red = _Cuadros<_Pieza>();
    for (final p in piezas) {
      red.pon(p, p.x0, p.z0, p.x1, p.z1, .2);
    }
    for (final c in piezas) {
      final vecinas = red.entre(c.x0, c.z0, c.x1, c.z1);
      for (var k = 0; k < c.p.length; k++) {
        // De la segunda punta a la primera: así lo libre queda a la derecha de quien va por la raya.
        final (ax, az) = c.p[(k + 1) % c.p.length];
        final (bx, bz) = c.p[k];
        final dx = bx - ax, dz = bz - az, l = sqrt(dx * dx + dz * dz);
        if (l < .01) continue;
        // Un pelo por fuera: si ahí hay otra calle, eso no es pared.
        final fx = dz / l * .05, fz = -dx / l * .05;
        var va = [(0.0, 1.0)];
        for (final d in vecinas) {
          if (identical(d, c)) continue;
          if (d.corta(ax + fx, az + fz, bx + fx, bz + fz) case final q?) {
            va = [
              for (final (a, b) in va)
                if (b <= q.$1 || a >= q.$2) (a, b) else ...[if (a < q.$1) (a, q.$1), if (b > q.$2) (q.$2, b)],
            ];
          }
          if (va.isEmpty) break;
        }
        for (final (a, b) in va) {
          if ((b - a) * l > .06) o.add(Muro(ax + dx * a, az + dz * a, ax + dx * b, az + dz * b, c.trozo, que: c.lados.isEmpty ? Orilla.casas : c.lados[k]));
        }
      }
    }
    return o;
  }

  void _paredes() {
    _camino = _Cuadros();
    for (final p in _piezas) {
      _camino.pon(p, p.x0, p.z0, p.x1, p.z1, 0);
    }
    _aparte = _Cuadros();
    for (final (k, l) in laterales.indexed) {
      for (final p in l._piezas) {
        _aparte.pon((k, p), p.x0, p.z0, p.x1, p.z1, 0);
      }
    }
    muros.addAll(_borde([..._piezas, for (final l in laterales) ...l._piezas]));
    // Una figura maciza: sus puntas con lo libre por fuera, y a la derecha de cada raya.
    void macizo(List<(double, double)> p, int trozo) {
      for (final (k, a) in p.indexed) {
        final b = p[(k + 1) % p.length];
        muros.add(Muro(a.$1, a.$2, b.$1, b.$2, trozo, casa: false));
      }
    }

    for (final r in rotondas) {
      macizo([for (var k = 0; k < 24; k++) (r.x + r.isla * cos(-k * pi / 12), r.z + r.isla * sin(-k * pi / 12))], r.i ~/ pasosTrozo);
    }
    // Los árboles: cada ocho metros, contra la pared de la acera, donde no se abre otra calle.
    for (final (k, c) in plano.indexed) {
      if (!c.arboles) continue;
      final (a, b) = rectas[k];
      for (var i = a + 5; i < b - 3; i += 5) {
        if (i < 5 || rotonda(i * paso, 8) != null) continue;
        for (final l in const [-1.0, 1.0]) {
          final w = l < 0 ? medioI[i] : medioD[i], px = x[i] + cos(rumbo[i]) * l * (w - .85), pz = z[i] + sin(rumbo[i]) * l * (w - .85);
          if (calleEn(x[i] + cos(rumbo[i]) * l * (w + 1.5), z[i] + sin(rumbo[i]) * l * (w + 1.5)) != null) continue;
          arboles.add((x: px, z: pz, i: i));
          macizo([(px + .22, pz + .22), (px + .22, pz - .22), (px - .22, pz - .22), (px - .22, pz + .22)], i ~/ pasosTrozo);
        }
      }
    }
    // Lo que tapa el final de cada calle que no es.
    for (final (k, l) in laterales.indexed) {
      if (l.atajo) continue;
      final j = l.x.length - 1, r = l.rumbo[j], s = sin(r), c = cos(r), qx = l.x[j] - s * 3.4, qz = l.z[j] + c * 3.4;
      muros.add(Muro(qx - c * l.medio, qz - s * l.medio, qx + c * l.medio, qz + s * l.medio, trozos + k * (muestrasLateral ~/ pasosTrozo) + min(2, l.ultima ~/ pasosTrozo), casa: false));
    }
    _rincones();
    _todas = _Red(muros);
    _delCamino = _Red(_borde(_piezas));
    _deCalles = _Red([for (final l in laterales) ..._borde(l._piezas)]);
  }

  /// Donde una pared dobla hacia la calle, las dos se alargan por detrás.
  void _rincones() {
    final red = _Cuadros<Muro>();
    for (final m in muros) {
      red.pon(m, m.ax, m.az, m.ax, m.az, .3);
    }
    for (final m in muros) {
      for (final q in red.en(m.bx, m.bz)) {
        if (identical(q, m) || (q.ax - m.bx).abs() + (q.az - m.bz).abs() > .3) continue;
        final gira = -m.nz * q.nx + m.nx * q.nz, a = asin(gira.clamp(-1.0, 1.0));
        // La normal gira para el mismo lado que la raya: hacia lo libre es positivo.
        if (a <= 0) continue;
        final e = min(2.0, 2 * tan(a / 2) + .05);
        m.despues = max(m.despues, e);
        q.antes = max(q.antes, e);
      }
    }
  }

  /// Las paredes que están cerca de un punto.
  List<Muro> cerca(double x, double z) => _todas.en(x, z);

  /// Hasta dónde se llega desde un punto en esa dirección, hasta [tope] metros.
  double hasta(double x, double z, double dx, double dz, double tope) => _todas.rayo(x, z, dx, dz, tope).$1;
  (double, Muro?) pared(double x, double z, double dx, double dz, double tope) => _todas.rayo(x, z, dx, dz, tope);
  double hastaDelCamino(double x, double z, double dx, double dz, double tope) => _delCamino.rayo(x, z, dx, dz, tope).$1;
  double hastaDeCalle(double x, double z, double dx, double dz, double tope) => _deCalles.rayo(x, z, dx, dz, tope).$1;

  /// Por dónde anda ese punto: -1, el camino; de 0 en adelante, una calle aparte; null: dentro de una pared.
  int? calleEn(double x, double z) {
    if (enElCamino(x, z)) return -1;
    for (final (k, p) in _aparte.en(x, z)) {
      if (p.tiene(x, z)) return k;
    }
    return null;
  }

  /// Cuánto fondo puede tener una casa pegada a [m], de la parte [f0] a la [f1] de la pared, sin salirse a la calle de atrás. En la
  /// punta entre dos calles casi no hay.
  double hondo(Muro m, double f0, double f1, double quiere) {
    var h = quiere;
    for (var k = 0; k <= 4; k++) {
      final f = f0 + (f1 - f0) * (.02 + .24 * k), x = m.ax + (m.bx - m.ax) * f, z = m.az + (m.bz - m.az) * f;
      for (var e = .4; e < h + .3; e += .3) {
        if (calleEn(x - m.nx * e, z - m.nz * e) != null) {
          h = max(.3, e - .5);
          break;
        }
      }
    }
    return h;
  }

  bool enElCamino(double x, double z) => _camino.en(x, z).any((p) => p.tiene(x, z));

  /// La rotonda en que se está (o a menos de [margen] metros de entrar), y a cuántos metros de camino queda su mitad (positivo: adelante).
  (Rotonda, double)? rotonda(double s, [double margen = 0]) {
    for (final r in rotondas) {
      final q = r.i * paso - s;
      if (q.abs() < r.vuelta / .6 + margen) return (r, q);
    }
    return null;
  }

  /// Dónde aparece un auto que vuelve a la pista: por el centro, o dándole la vuelta a la rotonda.
  double centro(double s) => switch (rotonda(s)) { (final r, final q) => r.desvio(q), null => 0 };

  /// La que llueve en cada parte (de 0 a 1 de la carrera): seis de cada diez metros.
  static const llueve = [(.11, .30), (.44, .61), (.78, .97)];

  /// Lo que hay libre a cada lado del centro del camino, contando los árboles.
  late final (Float64List, Float64List) libre = () {
    final a = Float64List(n), b = Float64List(n);
    for (var i = 0; i < n; i++) {
      final c = cos(rumbo[i]), s = sin(rumbo[i]);
      a[i] = hasta(x[i], z[i], -c, -s, 24);
      b[i] = hasta(x[i], z[i], c, s, 24);
    }
    return (a, b);
  }();
}

/// Cosas repartidas en cuadros de doce metros, para no mirarlas todas.
class _Cuadros<T> {
  final _v = <int, List<T>>{};
  static const _lado = 12.0;
  static int _c(double v) => (v / _lado).floor();
  static int _k(int i, int j) => i * 100003 + j;
  void pon(T q, double x0, double z0, double x1, double z1, double margen) {
    for (var i = _c(x0 - margen); i <= _c(x1 + margen); i++) {
      for (var j = _c(z0 - margen); j <= _c(z1 + margen); j++) {
        (_v[_k(i, j)] ??= []).add(q);
      }
    }
  }

  List<T> en(double x, double z) => _v[_k(_c(x), _c(z))] ?? const [];
  Set<T> entre(double x0, double z0, double x1, double z1) => {
    for (var i = _c(x0); i <= _c(x1); i++)
      for (var j = _c(z0); j <= _c(z1); j++) ...?_v[_k(i, j)],
  };
}

/// Las paredes repartidas en cuadros.
class _Red {
  _Red(List<Muro> muros) {
    for (final m in muros) {
      _v.pon(m, min(m.ax, m.bx), min(m.az, m.bz), max(m.ax, m.bx), max(m.az, m.bz), 4);
    }
  }
  final _v = _Cuadros<Muro>();
  List<Muro> en(double x, double z) => _v.en(x, z);

  (double, Muro?) rayo(double x, double z, double dx, double dz, double tope) {
    var va = tope;
    Muro? cual;
    // De cuadro en cuadro: cada uno trae las paredes de cuatro metros alrededor.
    for (var q = 0.0; q < va + 4; q += 4) {
      for (final m in en(x + dx * min(q, tope), z + dz * min(q, tope))) {
        final f = dx * m.nx + dz * m.nz;
        if (f > -1e-6) continue; // Solo las que se miran de frente.
        final t = -((x - m.ax) * m.nx + (z - m.az) * m.nz) / f;
        if (t < 0 || t >= va) continue;
        final u = ((x + dx * t - m.ax) * (m.bx - m.ax) + (z + dz * t - m.az) * (m.bz - m.az)) / m.largo;
        if (u > -.03 && u < m.largo + .03) {
          va = t;
          cual = m;
        }
      }
    }
    return (va, cual);
  }
}
