/// El trazado de un tramo de rally: de una receta (largo, curvas, severidad, desnivel) y una semilla salen las piezas.
///
/// Todos los teléfonos tienen que sacar exactamente el mismo camino. Por eso el azar es propio y las cuentas que deciden
/// algo solo usan sumas y multiplicaciones: el seno de cada teléfono puede cambiar en la última cifra.
library;

import 'dart:math' show sqrt;

import 'pista.dart';
import 'reglas.dart';

/// Lo que se puede afinar de un tramo.
class Receta {
  const Receta({this.largo = 6400, this.severidad = 3, this.desnivel = 60, this.rectas = .30, this.ancho = 8.8, this.cruces = 0, this.quebradas = false, this.abiertos = false, this.avisa = false});

  /// Metros de la salida a la meta.
  final double largo;

  /// De 1 (casi todo horquillas) a 6 (casi todo curvas rápidas).
  final double severidad;

  /// Entre el punto más bajo y el más alto, más o menos (metros).
  final double desnivel;

  /// Con qué frecuencia hay un pedazo recto, siempre corto, entre dos curvas (0 a 1).
  final double rectas;
  final double ancho;

  /// En cuántas curvas sigue otra calle derecho, cerrada con vallas. Además de los [Detalle.desvio].
  final int cruces;

  /// Las horquillas suben o bajan en plena curva, y por dentro tienen el piso suelto.
  final bool quebradas;

  /// Las otras calles no tienen vallas ni aviso: se puede entrar, y después toca devolverse.
  final bool abiertos;

  /// Con [abiertos]: cada cruce tiene sus señales antes de llegar y el copiloto lo canta, y las vallas están un poco adentro
  /// de la calle que no es. Quien no presta atención se mete.
  final bool avisa;
}

/// Un azar propio (Park-Miller): el mismo en cualquier teléfono y con cualquier versión.
class Azar {
  Azar(int semilla) : _s = (semilla.abs() * 48271 + 12345) % 2147483646 + 1 {
    for (var k = 0; k < 5; k++) {
      da();
    }
  }
  int _s;
  double da() => (_s = _s * 48271 % 2147483647) / 2147483647;

  /// El de la etapa [k] de una carrera. Sumarle algo a la semilla no basta: lo de una etapa quedaba amarrado a lo de la anterior.
  factory Azar.deEtapa(int semilla, int k) {
    final a = Azar(semilla);
    for (var j = 0; j < k * 7; j++) {
      a.da();
    }
    return a;
  }

  double entre(double a, double b) => a + (b - a) * da();
  bool sale(double p) => da() < p;
  int hasta(int n) => (da() * n).floor();
}

const _pi = 3.141592653589793;

double _seno(double a) {
  while (a > _pi) {
    a -= 2 * _pi;
  }
  while (a < -_pi) {
    a += 2 * _pi;
  }
  if (a > _pi / 2) a = _pi - a;
  if (a < -_pi / 2) a = -_pi - a;
  final q = a * a;
  return a * (1 - q / 6 * (1 - q / 20 * (1 - q / 42 * (1 - q / 72 * (1 - q / 110 * (1 - q / 156))))));
}

double _coseno(double a) => _seno(a + _pi / 2);

/// El radio y los grados de cada severidad (1, muy cerrada, a 6, casi recta).
const _radios = [(15.0, 17.5), (21.0, 27.0), (32.0, 43.0), (52.0, 68.0), (82.0, 108.0), (135.0, 175.0)];
const _grados = [(140.0, 168.0), (72.0, 98.0), (52.0, 86.0), (40.0, 72.0), (30.0, 52.0), (18.0, 30.0)];

class _Estado {
  _Estado(this.piezas, this.puntos, this.x, this.z, this.h, this.alto, this.largo, this.signo, this.recta, this.curvas, this.rasgo, this.monte);
  final int piezas, puntos, signo, curvas, rasgo, monte;
  final double x, z, h, alto, largo;
  final bool recta;
}

class _Trazador {
  _Trazador(this.e) : r = e.receta!, az = Azar(e.semilla);
  final Etapa e;
  final Receta r;
  final Azar az;
  final van = <(Seccion, Pieza)>[];

  /// El centro del camino cada [_cada] metros.
  final _px = <double>[], _pz = <double>[];
  static const _cada = 6.0;

  double x = 0, z = 0, h = 0, alto = 0, largo = 0;
  int sube = 1;
  int signo = 1, curvas = 0, rasgo = 0, monte = 0;
  bool recta = true;

  _Estado _foto() => _Estado(van.length, _px.length, x, z, h, alto, largo, signo, recta, curvas, rasgo, monte);
  void _vuelve(_Estado f) {
    van.length = f.piezas;
    _px.length = _pz.length = f.puntos;
    x = f.x;
    z = f.z;
    h = f.h;
    alto = f.alto;
    largo = f.largo;
    signo = f.signo;
    recta = f.recta;
    curvas = f.curvas;
    rasgo = f.rasgo;
    monte = f.monte;
  }

  /// Anda [metros] doblando [giro] grados en total. False: pasaría encima (o muy cerca) de otra parte del camino.
  bool _anda(double metros, double giro) {
    final n = (metros / _cada).ceil(), paso = metros / n, da = giro * _pi / 180 / n;
    var bien = true;
    for (var k = 0; k < n; k++) {
      h += da / 2;
      x += _seno(h) * paso;
      z -= _coseno(h) * paso;
      h += da / 2;
      final hay = _px.length;
      for (var j = hay - 10; bien && j >= 0;) {
        final dx = _px[j] - x, dz = _pz[j] - z, q = sqrt(dx * dx + dz * dz), hace = hay - j;
        // Los dos brazos de una horquilla van cerca; cualquier otra parte, lejos.
        if (q < (hace < 34 ? 27 : 50)) bien = false;
        // Si está a cien metros, los próximos puntos tampoco pueden estar encima: se saltan.
        j -= q > 62 ? ((q - 50) / _cada).floor() : 1;
      }
      _px.add(x);
      _pz.add(z);
    }
    return bien;
  }

  /// Lo que sube en [metros], con esa cuesta, sin salirse del desnivel del tramo.
  double _cuesta(double metros, double cuesta) {
    final tope = r.desnivel / 2;
    var d = metros * cuesta;
    if ((alto + d).abs() > tope) d = -d;
    if ((alto + d).abs() > tope) d = (d > 0 ? tope : -tope) - alto;
    d = d.clamp(-metros * .24, metros * .24);
    alto += d;
    return d;
  }

  /// El tramo sube un buen rato y después baja otro: en [sube] va para dónde.
  void _voltea() {
    if (alto * sube > r.desnivel * .40 || az.sale(.02)) sube = -sube;
  }

  double _suave(double m) {
    _voltea();
    return _cuesta(m, sube * az.entre(-.03, .10));
  }

  /// Una rampa que aparece de repente: más probable hacia donde queda espacio.
  double _fuerte(double m) {
    _voltea();
    return _cuesta(m, az.entre(.14, .22) * (az.sale(.72) ? sube : -sube));
  }

  /// A qué lado conviene doblar [grados]: casi siempre al contrario de la anterior, y sin devolverse.
  int _lado(double grados) {
    var s = az.sale(.74) ? -signo : signo;
    final va = h * 180 / _pi;
    if ((va + s * grados).abs() > 125 && (va + s * grados).abs() > (va - s * grados).abs()) s = -s;
    return s;
  }

  (Lado, Lado) _orillas(Seccion s) {
    if (s.bioma == Bioma.playa || s.mar) return (Lado.talud, Lado.playa);
    // El cerro queda de un lado y el vacío del otro.
    return switch (monte) { 1 => (Lado.caida, Lado.pared), -1 => (Lado.pared, Lado.caida), 2 => (Lado.pared, Lado.pared), _ => (Lado.talud, Lado.talud) };
  }

  Superficie? _piso(Seccion s) => s.piso ?? _asfalto(s);
  Superficie? _asfalto(Seccion s) => s.asfalto ? Superficie.asfalto : null;

  Pieza _curva(Seccion s, int sev, int lado, {double? grados, double? cuesta, double cresta = 0, double abre = 0, List<Zona> zonas = const []}) {
    final (r0, r1) = _radios[sev - 1];
    final (g0, g1) = _grados[sev - 1];
    final g = grados ?? az.entre(g0, g1), l = (az.entre(r0, r1) * g * _pi / 180 / paso).ceil() * paso;
    final (iz, de) = _orillas(s);
    signo = lado;
    curvas++;
    return Pieza(
      l,
      giro: g * lado,
      sube: cuesta == null ? _suave(l) : _cuesta(l, cuesta),
      ancho: sev == 1 ? r.ancho + (e.arboles ? 1 : 1.8) : r.ancho + az.entre(-.9, .8) + abre,
      sup: _piso(s),
      izq: iz,
      der: de,
      valla: sev <= 2 && az.sale(s.asfalto ? .75 : .45) && !e.arboles,
      cresta: cresta,
      zonas: zonas,
      publico: sev <= 2 ? az.sale(.5) : az.sale(.10),
    );
  }

  Pieza _tramo(Seccion s, double l, {double? sube, double giro = 0, double cresta = 0, Detalle? detalle, double? ancho}) {
    final (iz, de) = _orillas(s);
    return Pieza((l / paso).ceil() * paso, giro: giro, sube: sube ?? _suave(l), sup: _piso(s), ancho: ancho ?? r.ancho + az.entre(-.6, .6), izq: iz, der: de, cresta: cresta, detalle: detalle, publico: cresta > 0 && az.sale(.4));
  }

  /// La próxima severidad: alrededor de la del tramo.
  int _sev() => (r.severidad + (az.da() + az.da() - 1) * 2.6).round().clamp(1, 6);

  /// Una idea de lo que sigue: una curva, o varias que van juntas.
  List<Pieza> _idea(Seccion s) {
    final bravo = s.bioma == Bioma.montana || s.bioma == Bioma.nieve;
    if (bravo && az.sale(.16)) monte = const [0, 1, -1, 2, 0][az.hasta(5)];
    if (!bravo) monte = 0;
    final va = <Pieza>[], sev = _sev(), playa = s.bioma == Bioma.playa;
    final que = az.da();
    if (sev <= 1 && !playa) {
      // Horquilla: una frenada corta, la vuelta entera, y al salir la carretera sube (o cae) de repente.
      final l = _lado(155);
      if (!recta && az.sale(.45)) va.add(_curva(s, 6, -l, grados: 12));
      final cuesta = az.entre(-.03, .03);
      if (r.quebradas) {
        // La U de verdad: el terreno sube o cae en plena vuelta, y adentro y a la salida se agarra menos.
        final hielo = s.bioma == Bioma.nieve, lado = l.toDouble();
        va.add(_curva(s, 1, l, cuesta: cuesta < 0 ? cuesta * 1.4 - .085 : cuesta * 1.4 + .085, zonas: [
          Zona(s.asfalto ? Superficie.grava : hielo ? Superficie.charco : Superficie.lodo, .46, .34, lado * .52, .50),
          Zona(s.asfalto && s.lluvia == 0 ? Superficie.grava : Superficie.charco, .86, .20, -lado * .45, .42),
        ]));
      } else {
        va.add(_curva(s, 1, l, cuesta: cuesta));
      }
      if (monte.abs() == 1) monte = -monte;
      va.add(_rampa(s, l));
    } else if (sev == 2) {
      final l = _lado(85);
      if (que < .45) {
        // Noventa grados y rampa.
        va
          ..add(_curva(s, 2, l, cuesta: 0))
          ..add(_rampa(s, l));
      } else if (que < .75 || playa) {
        // Chicana: tres golpes de volante seguidos.
        va
          ..add(_curva(s, 2, l, grados: az.entre(34, 48)))
          ..add(_curva(s, 2, -l, grados: az.entre(55, 80)))
          ..add(_curva(s, 3, l, grados: az.entre(30, 45)));
      } else {
        // Se va cerrando.
        va
          ..add(_curva(s, 4, l, grados: az.entre(22, 34)))
          ..add(_curva(s, 2, l, grados: az.entre(52, 72)));
      }
    } else if (sev <= 4) {
      if (que < .42) {
        // Eses encadenadas.
        var l = _lado(45);
        for (var k = 0, n = 3 + az.hasta(3); k < n; k++, l = -l) {
          va.add(_curva(s, 3 + az.hasta(2), l, grados: az.entre(34, 58)));
        }
      } else if (que < .62) {
        // Ciega: el cambio de rasante tapa la curva que viene.
        final l = _lado(60);
        va
          ..add(_tramo(s, az.entre(46, 58), cresta: az.entre(1.5, 2.3), giro: l * 9.0))
          ..add(_curva(s, 3, l));
      } else if (que < .76) {
        final l = _lado(60);
        va
          ..add(_curva(s, 3, l))
          ..add(_rampa(s, l));
      } else {
        va.add(_curva(s, sev, _lado(55)));
      }
    } else {
      // Una rápida, y enseguida una que la castiga.
      final l = _lado(40);
      va.add(_curva(s, sev, l));
      if (que < .6) va.add(_curva(s, 3, -l));
    }
    return va;
  }

  /// La rampa que sorprende a la salida de una curva.
  Pieza _rampa(Seccion s, int lado) {
    final l = az.entre(48, 82), g = az.entre(8, 22) * (az.sale(.6) ? -lado : lado);
    return _tramo(s, l, sube: _fuerte(l), giro: g);
  }

  bool _prueba(Seccion s, List<Pieza> piezas) {
    for (final p in piezas) {
      van.add((s, p));
      largo += p.largo;
      if (!_anda(p.largo, p.giro)) return false;
    }
    return true;
  }

  List<(Seccion, Pieza)> traza() {
    // La recta de la salida, ancha para los cuatro.
    van.add((e.secciones.first, Pieza(100, valla: true, ancho: 13, sup: _piso(e.secciones.first), der: e.secciones.first.bioma == Bioma.playa ? Lado.playa : Lado.talud)));
    _anda(100, 0);
    var intentos = 0;
    for (final (k, s) in e.secciones.indexed) {
      final desde = r.largo * k / e.secciones.length, hasta = r.largo * (k + 1) / e.secciones.length;
      final fotos = <_Estado>[];
      rasgo = 0;
      curvas = 2;
      var malas = 0;
      final ultima = k == e.secciones.length - 1;
      while (true) {
        if (largo >= hasta) {
          if (!ultima) break;
          // Después de la meta queda un camino derecho: también tiene que caber.
          final f = _foto();
          final cabe = _anda(420, 0);
          _vuelve(f);
          if (cabe || intentos > 6000) break;
          malas = 99;
        }
        if (malas > 24 && fotos.isNotEmpty) {
          // Por aquí no hay salida: se deshacen los últimos pasos.
          for (var q = 0; q < 4 && fotos.isNotEmpty; q++) {
            _vuelve(fotos.removeLast());
          }
          malas = 0;
        }
        intentos++;
        final f = _foto();
        List<Pieza> idea;
        final toca = rasgo < s.piezas.length && curvas >= 2 && (largo - desde) / (hasta - desde) >= (rasgo + .35) / s.piezas.length;
        var fueRecta = false;
        if (toca) {
          final p = s.piezas[rasgo++];
          final (iz, de) = _orillas(s);
          final libre = p.tunel || p.rio > 0 || p.izq != Lado.talud || p.der != Lado.talud;
          // Cada rasgo se dobla para el lado que convenga.
          final cola = p.sigue, mayor = cola.fold(p.giro.abs(), (a, q) => a > q.giro.abs() ? a : q.giro.abs());
          // En los cruces que se avisan el lado viene escrito.
          final fijo = r.avisa ? cola.where((q) => q.cruce).firstOrNull : null;
          final l = mayor == 0 || fijo != null ? 1 : _lado(mayor);
          idea = [p.con(giro: p.giro.abs() * l, sube: p.sube == 0 ? 0 : _cuesta(p.largo, p.sube / p.largo), sup: p.sup ?? _piso(s), izq: libre ? null : iz, der: libre ? null : de)];
          // Lo que va pegado a él: dobla para el mismo lado.
          for (final q in cola) {
            idea.add(q.con(giro: q.giro * l, sube: q.sube == 0 ? 0 : _cuesta(q.largo, q.sube / q.largo), sup: q.sup ?? _piso(s)));
          }
          if (mayor != 0) signo = fijo != null ? fijo.giro.sign.toInt() : l;
          fueRecta = mayor < 12;
          curvas = 0;
        } else if (!recta && az.sale(r.rectas)) {
          idea = [_tramo(s, az.entre(24, 52))];
          fueRecta = true;
        } else {
          idea = _idea(s);
        }
        // Nunca dos rectas seguidas.
        if (fueRecta && recta) {
          _vuelve(f);
          idea = _idea(s);
          fueRecta = false;
        }
        if (_prueba(s, idea) || intentos > 6000) {
          fotos.add(f);
          recta = fueRecta;
          malas = 0;
        } else {
          _vuelve(f);
          malas++;
        }
      }
    }
    final s = e.secciones.last;
    // Después de la meta queda camino para frenar y para que se vea algo.
    van.add((s, Pieza(420, valla: true, ancho: 12, sup: _piso(s), der: s.bioma == Bioma.playa ? Lado.playa : Lado.talud)));
    return van;
  }
}

/// Las piezas de [e], de la salida hasta después de la meta. Sin receta van tal cual están escritas.
List<(Seccion, Pieza)> trazar(Etapa e) => e.receta != null
    ? _Trazador(e).traza()
    : [
        for (final (k, s) in e.secciones.indexed) ...[
          if (k == 0) (s, const Pieza(100, valla: true, ancho: 13)),
          for (final p in s.piezas) (s, p),
        ],
        (e.secciones.last, const Pieza(420, valla: true, ancho: 12)),
      ];

/// Otra calle que sale del camino y está cerrada con vallas: por ahí no es.
class Cruce {
  const Cruce(this.i, this.lado, this.recta, this.cierre, {this.abierto = false, this.avisa = false, this.escuadra = false, this.vuelve = -1, this.ultima = -1});

  /// En qué muestra del camino empieza, y en cuál de las suyas ya se separó de él: ahí están las vallas, si las tiene.
  final int i, cierre;

  /// A qué lado se va: 1 a la derecha.
  final int lado;

  /// Sale de una recta y es ella la que dobla. Si no, es la vía la que dobla y la otra calle sigue derecho.
  final bool recta;

  /// Sin vallas: se puede seguir por ella hasta casi el final.
  final bool abierto;

  /// Abierto pero con señales y copiloto ([Receta.avisa]); y si la otra calle sale a noventa grados.
  final bool avisa, escuadra;

  /// Solo en la ciudad (ciudad.dart): la muestra del camino donde vuelve a él, si es un atajo (-1: no vuelve), y la última suya.
  final int vuelve, ultima;
  bool get atajo => vuelve >= 0;

  /// Las muestras que mide (dos trozos y una más; la abierta, cuatro; la que se avisa, tres), y su media anchura.
  static const muestras = 49, largas = 97, medianas = 73, medio = 3.7;

  /// Lo que se borran las rayas y las huellas a [j] muestras del cruce, igual en las dos calles (0 a 1): si las de la buena
  /// siguieran marcadas, se vería de lejos cuál es.
  double borra(int j) => !avisa ? 0 : j < 0 ? ((j + 16) / 5).clamp(0.0, 1.0) : ((30 - j) / 9).clamp(0.0, 1.0);

  /// La muestra donde ya no se puede seguir: en las que se avisan, a unos sesenta metros de haberse separado.
  int get fin => ultima >= 0 ? ultima : avisa ? cierre + 30 : abierto ? largas - 10 : cierre;

  /// Cuánto dobla en su muestra [j] (1/m, positivo a la derecha).
  double curva(int j) => escuadra ? (j < 8 ? lado / 10.5 : 0) : abierto && j >= 42 ? 0 : recta ? (j < 17 ? lado / 38 : 0) : (j < 13 ? 0 : lado / 85);
}

/// Dónde caben las calles cerradas de [e]: en sus desvíos, y en las curvas que pida la receta. Nunca encima de otra parte
/// del camino, ni donde haya agua, túnel, pared o barranco.
List<Cruce> crucesDe(Etapa e, List<(Seccion, Pieza)> piezas) {
  final r = e.receta, l = <Cruce>[];
  if (r == null) return l;
  final px = <double>[], pz = <double>[], ph = <double>[], de = <int>[], empieza = <int>[];
  var x = 0.0, z = 0.0, h = 0.0;
  for (final (k, (_, p)) in piezas.indexed) {
    final m = (p.largo / paso).round(), da = p.giro * _pi / 180 / m;
    empieza.add(px.length);
    for (var j = 0; j < m; j++) {
      px.add(x);
      pz.add(z);
      ph.add(h);
      de.add(k);
      x += _seno(h + da / 2) * paso;
      z -= _coseno(h + da / 2) * paso;
      h += da;
    }
  }
  final n = px.length, ocupa = <(double, double)>[], mide = r.avisa ? Cruce.medianas : r.abiertos ? Cruce.largas : Cruce.muestras;

  Cruce? prueba(int i, int lado, bool recta, [bool escuadra = false]) {
    if (i < 60 || i + 60 > n - 240) return null;
    if (l.any((c) => (c.i - i).abs() < (r.avisa ? 120 : r.abiertos ? 175 : 110))) return null;
    // La orilla de ese lado tiene que ser terreno normal, y sin cosas del camino.
    for (var k = i - 14; k < i + 44; k++) {
      final p = piezas[de[k]].$2;
      if (p.tunel || p.rio > 0 || (lado > 0 ? p.der : p.izq) != Lado.talud || p.detalle == Detalle.porton || p.detalle == Detalle.pacas || p.detalle == Detalle.portonAngosto && k < i + 18 || p.cresta > 0 && k > i - 6) return null;
    }
    final c = Cruce(i, lado, recta, 0, abierto: r.abiertos, avisa: r.avisa, escuadra: escuadra), van = <(double, double)>[];
    var cx = px[i], cz = pz[i], ch = ph[i], cierre = 0;
    for (var j = 0; j < mide; j++) {
      van.add((cx, cz));
      if (cierre == 0 && j > 6) {
        // Ya se separaron: entre las dos calles queda un pico de tierra.
        final bx = cx - lado * _coseno(ch) * Cruce.medio, bz = cz - lado * _seno(ch) * Cruce.medio;
        var cerca = 1e9, w = 0.0;
        for (var k = i; k < i + 50; k++) {
          final q = (px[k] - bx) * (px[k] - bx) + (pz[k] - bz) * (pz[k] - bz);
          if (q < cerca) {
            cerca = q;
            w = piezas[de[k]].$2.ancho / 2;
          }
        }
        if (sqrt(cerca) > w + 1.4) cierre = j;
      }
      final da = c.curva(j) * paso;
      cx += _seno(ch + da / 2) * paso;
      cz -= _coseno(ch + da / 2) * paso;
      ch += da;
    }
    if (cierre == 0 || cierre > 25) return null;
    for (var j = 0; j < van.length; j += 2) {
      final (ax, az) = van[j];
      for (var k = 0; k < n; k += 2) {
        final q = (px[k] - ax) * (px[k] - ax) + (pz[k] - az) * (pz[k] - az), lejos = k < i - 24 || k > i + 48;
        if (q < (lejos ? 42 * 42 : j > cierre + 8 && k > i ? 12.5 * 12.5 : 0)) return null;
      }
      for (final (bx, bz) in ocupa) {
        if ((bx - ax) * (bx - ax) + (bz - az) * (bz - az) < 50 * 50) return null;
      }
    }
    ocupa.addAll(van);
    return Cruce(i, lado, recta, cierre, abierto: r.abiertos, avisa: r.avisa, escuadra: escuadra);
  }

  // Los que van en un sitio fijo: la vía dobla y la otra calle sigue derecho.
  for (final (k, (_, p)) in piezas.indexed) {
    if (!p.cruce) continue;
    final c = prueba(empieza[k] - 1, p.giro > 0 ? -1 : 1, false, p.escuadra);
    if (c != null) l.add(c);
  }
  for (final (k, (_, p)) in piezas.indexed) {
    if (p.detalle != Detalle.desvio) continue;
    // A noventa grados sale de la mitad de la recta; en V, del comienzo.
    final a = (r.avisa ? l.where((c) => c.recta).length : k).isEven ? 1 : -1, donde = empieza[k] + (p.escuadra ? (p.largo / paso).round() ~/ 2 : 4);
    final c = prueba(donde, a, true, p.escuadra) ?? prueba(donde, -a, true, p.escuadra);
    if (c != null) l.add(c);
  }
  // Las demás, repartidas: en cada parte del tramo, la curva que mejor se preste y quede más cerca del medio.
  for (var q = 0; q < r.cruces; q++) {
    final medio = (r.largo * (q + .5) / r.cruces / paso).round(), cuales = <(int, int, int)>[];
    for (final (k, (_, p)) in piezas.indexed) {
      final g = p.giro.abs(), radio = p.largo / (g * _pi / 180 + .001);
      if (g < 48 || radio > 48 || p.rio > 0 || p.tunel || p.cresta > 0) continue;
      final lejos = (empieza[k] - medio).abs();
      if (lejos < r.largo / r.cruces / paso) cuales.add((lejos, empieza[k] - 1, p.giro > 0 ? -1 : 1));
    }
    cuales.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    for (final (_, i, lado) in cuales) {
      final c = prueba(i, lado, false);
      if (c == null) continue;
      l.add(c);
      break;
    }
  }
  return l..sort((a, b) => a.i - b.i);
}

/// Una nota del copiloto: qué curva viene y qué trae.
class Nota {
  const Nota(this.s, this.hasta, this.lado, this.severidad, this.extras, {this.cruce = false});

  /// Hay otra calle por donde uno se puede equivocar: se avisa antes y con otras palabras.
  final bool cruce;

  /// Dónde empieza y dónde acaba (metros).
  final double s, hasta;

  /// 1 a la derecha, -1 a la izquierda, 0: no es una curva.
  final int lado, severidad;
  final List<String> extras;

  String get texto => [if (cruce) 'Cruce', if (lado != 0) '${lado > 0 ? 'Derecha' : 'Izquierda'}${severidad == 1 ? ' horquilla' : ' $severidad'}', ...extras].join(', ');
}

/// Lo que el copiloto dice en voz alta. Cada nota una sola vez, con más anticipación mientras más rápido se va; y si la que
/// sigue viene pegada, las dos juntas («derecha tres, luego izquierda cuatro»), porque después no habría tiempo.
class Copiloto {
  int _va = 0;

  /// La frase que toca decir ahora, si toca alguna.
  String? toca(List<Nota> notas, double s, double rapidez) {
    // Lo que ya quedó atrás no se dice.
    while (_va < notas.length && notas[_va].s < s + 2) {
      _va++;
    }
    if (_va >= notas.length || notas[_va].s - s > 22 + rapidez * 2.7 + (notas[_va].cruce ? 25 : 0)) return null;
    final n = notas[_va++], otra = _va < notas.length ? notas[_va] : null;
    if (otra == null || otra.s - n.hasta > 16 || n.hasta - n.s > 60) return _frase(n, 2);
    _va++;
    return '${_frase(n, 1)}, luego ${_frase(otra, 1)}';
  }

  static String _frase(Nota n, int extras) {
    final lado = n.lado > 0 ? 'derecha' : 'izquierda';
    if (n.cruce && n.lado == 0) return 'atención, cruce, sigue derecho';
    return [if (n.cruce) 'atención, en el cruce', if (n.lado != 0) n.severidad == 1 ? 'horquilla $lado' : '$lado ${const ['', '', 'dos', 'tres', 'cuatro', 'cinco', 'seis'][n.severidad]}', ...n.extras.take(n.lado == 0 ? 1 : extras)].join(', ');
  }
}

/// Lo que se canta donde la otra calle sale de una recta.
const cruceDerecho = 'cruce, sigue derecho';

/// Las notas de toda la pista, sacadas de la forma del camino.
List<Nota> notasDe(Pista p) {
  final l = <Nota>[];
  const minima = 1 / 210;
  final fin = p.muestra(p.meta);
  final cosas = [...p.avisos]..sort((a, b) => a.$1.compareTo(b.$1));
  var q = 0;
  void sueltas(double hasta) {
    for (; q < cosas.length && cosas[q].$1 < hasta; q++) {
      l.add(Nota(cosas[q].$1, cosas[q].$1 + 8, 0, 0, [cosas[q].$2], cruce: cosas[q].$2 == cruceDerecho));
    }
  }

  for (var i = p.muestra(Pista.salida); i < fin; i++) {
    if (p.curva[i].abs() < minima) continue;
    final s = p.curva[i] > 0 ? 1 : -1, i0 = i;
    var pico = 0.0, giro = 0.0, donde = i;
    while (i < fin && p.curva[i] * s >= minima) {
      if (p.curva[i].abs() > pico) {
        pico = p.curva[i].abs();
        donde = i;
      }
      giro += p.curva[i].abs() * paso;
      i++;
    }
    final grados = giro * 180 / _pi, m = (i - i0) * paso;
    if (grados < 9) continue;
    var sev = 6;
    for (final (k, tope) in const [20.5, 30.0, 47.0, 75.0, 120.0].indexed) {
      if (1 / pico < tope) {
        sev = k + 1;
        break;
      }
    }
    if (sev == 1 && grados < 110) sev = 2;
    // Lo que cambia al salir: la cuesta de los 45 metros que siguen.
    final j = i + 22 < p.n ? i + 22 : p.n - 1, cuesta = (p.y[j] - p.y[i]) / ((j - i) * paso + .01);
    var cresta = false;
    for (var k = i0 - 14 < 0 ? 0 : i0 - 14; k < i0 + 6; k++) {
      if (p.cresta[k] > 0) cresta = true;
    }
    final (a, b) = (i0 * paso, i * paso);
    sueltas(a - 12);
    final trae = <String>[];
    while (q < cosas.length && cosas[q].$1 < b) {
      trae.add(cosas[q++].$2);
    }
    // La curva donde la otra calle sigue derecho (o se va para el lado contrario). De los atajos no se dice nada: los
    // descubre cada quien.
    final cruce = p.cruces.any((c) => c.avisa && !c.recta && !c.atajo && c.i * paso > a - 16 && c.i * paso < b);
    l.add(Nota(a, b, s, sev, cruce: cruce, [
      if (cresta) 'sobre cresta',
      // En la ciudad todas las esquinas son iguales de cortas: sobra decirlo.
      if (sev > 1 && m < 32 && p.ciudad == null) 'corta' else if (m > 95) 'larga',
      if (sev > 1 && (donde - i0) / (i - i0) > .66 && m > 40) 'se cierra',
      // En una horquilla, lo que cambia el terreno en plena vuelta.
      if (sev == 1 && p.y[i] - p.y[i0] > 3) 'subiendo' else if (sev == 1 && p.y[i] - p.y[i0] < -3) 'bajando',
      if (cuesta > .11) 'y sube' else if (cuesta < -.11) 'y baja',
      ...trae,
    ]));
  }
  sueltas(p.meta);
  return l;
}
