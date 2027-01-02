/// De la carrera al dibujo: la cámara, los autos, el polvo y qué trozos de pista hacen falta.
library;

import 'dart:math';
import 'dart:typed_data';

import 'autos.dart';
import 'fisica.dart';
import 'mallas.dart';
import 'motor.dart';
import 'mundo.dart';
import 'obrero.dart';
import 'pista.dart';
import 'reglas.dart';
import 'repeticion.dart';

class _Particula {
  double x = 0, y = 0, z = 0, vx = 0, vy = 0, vz = 0, tam = 0, crece = 0, vida = 0, total = 1, r = 0, g = 0, b = 0, a = 0, clase = 0, giro = 0, cae = 0;
}

/// La marca que deja una rueda al derrapar o al frenar.
class _Huella {
  double x = 0, y = 0, z = 0, rumbo = 0, cuesta = 0, tono = 0, fuerza = 0, largo = 0, vida = 0;
}

class _Suelta {
  _Suelta(this.cosa, this.x, this.y, this.z, this.vx, this.vy, this.vz, this.giro);
  final Cosa cosa;
  double x, y, z, vx, vy, vz, giro, cabeceo = 0, vida = 2.2;
}

/// Lo del auto que se ve en este cuadro, entre dos pasos de la física.
class _Vista {
  double x = 0, y = 0, z = 0, rumbo = 0;
}

/// Si a esa hora (s) destellan las luces rojas (o las azules) de la patrulla: dos destellos de cada lado, uno tras otro.
/// El mismo compás está en MotorRally.kt.
bool patrulla(double hora, {required bool rojo}) {
  final t = (hora / .72 + (rojo ? 0 : .5)) % 1;
  return t < .20 || t > .27 && t < .47;
}

class Escena {
  Escena(this.pista, this.motor, this.autos, this.colores, {this.yo = 0, this.light = false, this.solo = false, bool aparte = false}) : mundo = Mundo(pista, limpio: solo), _obrero = aparte ? Obrero(pista, limpio: solo) : null;
  final Pista pista;
  final Mundo mundo;
  final Motor motor;
  /// Los que se dibujan: los que corren o, en la repetición, sus copias.
  List<Auto> autos;
  final List<Color4> colores;
  final int yo;

  /// A quién sigue la cámara: el propio o, de espectador, otro.
  late int mira = yo;

  /// El modo light: sin agua, fuego, huellas ni rayos, y se dibuja menos lejos. Solo cambia lo que se ve. Del polvo queda la nube espesa
  /// del camino, que les tapa la vista a todos por igual.
  final bool light;

  /// El Ultra light: de los autos solo se dibuja el propio, y no hay hierba ni público.
  final bool solo;
  final cuadro = Cuadro();

  /// El fantasma contra el que se corre en las prácticas: se ve medio transparente, y no levanta polvo ni choca.
  Auto? sombra;
  Modelo sombraModelo = Modelo.values.first;
  final _antesSombra = _Vista(), _vistaSombra = _Vista();

  /// Quien arma los trozos en otro hilo (null: se arman aquí mismo).
  final Obrero? _obrero;

  /// Ya no se dibuja más con esta.
  void cerrar() => _obrero?.cerrar();

  /// De 0 (la más liviana) a 2.
  int calidad = 2;
  double hora = 0;
  final _puestos = List.filled(trozosALaVez, -1);
  final _rayos = <int, List<P3>>{};
  // Las que se guardan son para las luces, el fuego y los rayos.
  final _polvo = List.generate(maxParticulas - 80 - 150 - _nubesMax, (_) => _Particula());

  /// La nube que cada auto deja en los caminos de tierra: poca cantidad, pero grandes, espesas y de varios segundos. Van aparte para
  /// que las gotas y las piedritas no las saquen antes de tiempo.
  static const _nubesMax = 260;
  late final _nubes = List.generate(solo ? 0 : _nubesMax, (_) => _Particula());
  int _turnoNube = 0;
  final _huellas = List.generate(150, (_) => _Huella());
  int _turno = 0, _pisada = 0;
  final _anduvo = [0.0, 0.0, 0.0, 0.0];
  final _sueltas = <_Suelta>[];
  final _azar = Random(3);
  late final _antes = [for (final _ in autos) _Vista()], _vista = [for (final _ in autos) _Vista()];
  double _giroCam = 0, _rapCam = 0, _tiembla = 0, _altoCam = 0, _moja = 0, _abre = 0, _bajada = 0, _frena = 0, _asoma = 0;
  bool _nueva = true;
  double _cabe = 9;

  /// En la ciudad se ve lejos desde el puente, el parque y los miradores, pero las casas tapan casi todo.
  double get distancia => light ? 200 : pista.ciudad != null ? 260 : const [260.0, 340.0, 430.0][calidad];

  /// Arma los trozos que faltan cerca de [s]: hasta [cuantos] por cuadro, el más cercano primero.
  /// En la repetición van de primero los [rangos] de la toma que se ve y de la que sigue, y no lo que rodea a [s].
  void prepararPista(double s, {int cuantos = 1, List<(double, double)> rangos = const []}) {
    const m = pasosTrozo * paso;
    final aqui = s ~/ m, desde = max(0, aqui - 1), hasta = min(pista.trozos - 1, aqui + (distancia / m).ceil() + 1);
    // Las otras calles van detrás del camino, y solo mientras están cerca.
    final quiere = rangos.isNotEmpty ? {for (final r in rangos) ..._trozosDe(pista, r)}.take(trozosALaVez).toList() : [
      for (var t = desde; t <= hasta; t++) t,
      for (final (k, c) in pista.cruces.indexed)
        if (_ve(pista, c, s, s) || k == autos[mira].calle)
          for (var q = 0; q < _trozosCalle(pista, c); q++) pista.trozos + pista.trozosCalle * k + q,
    ];
    final o = _obrero;
    o?.listos.removeWhere((t, _) => !quiere.contains(t) || _puestos.contains(t));
    for (final t in quiere) {
      if (cuantos <= 0) break;
      if (_puestos.contains(t)) continue;
      // Lo de más adelante se arma en el otro hilo. Aquí, solo si hace falta ya (al empezar, o si el auto apareció en otra
      // parte): que nunca se vea un hueco.
      final hecho = o?.listos.remove(t), urge = cuantos > 1 || o != null && o.roto || rangos.isEmpty && t >= desde && t <= aqui + 2;
      if (o != null && hecho == null && !urge) {
        if (o.libre) o.pedir(t);
        continue;
      }
      // El lugar del que ya pasó (o de uno que quedó lejos).
      var k = _puestos.indexWhere((x) => x < 0);
      if (k < 0) k = _puestos.indexWhere((x) => !quiere.contains(x));
      if (k < 0) return;
      _rayos.remove(_puestos[k]);
      final z = hecho ?? mundo.armar(t, k);
      // El que viene del otro hilo no sabía en qué lugar iba.
      if (hecho != null) z.mensaje.buffer.asByteData(z.mensaje.offsetInBytes).setInt32(4, k, Endian.little);
      _puestos[k] = t;
      _rayos[t] = z.rayos;
      motor.poner(z.mensaje);
      cuantos--;
    }
  }

  /// La cámara de la repetición (null: la de siempre, detrás del auto).
  Camara? camara;

  /// Se pasa a dibujar a [quienes], desde [desde]. Lo que volaba en el otro sitio se borra.
  void corta(List<Auto> quienes, Camara? desde) {
    autos = quienes;
    camara = desde;
    for (final q in _nubes.followedBy(_polvo)) {
      q.vida = 0;
    }
    for (final h in _huellas) {
      h.vida = 0;
    }
    _sueltas.clear();
    _tiembla = _moja = 0;
    _nueva = true;
    recordar();
  }

  /// Si desde [a] hasta [b] metros se alcanza a ver esa calle. Las de la ciudad son cortas y se ven poco antes; los callejones,
  /// también por la otra punta.
  static bool _ve(Pista p, Cruce c, double a, double b) {
    if (p.ciudad == null) return b > c.i * paso - 230 && a < c.i * paso + 100;
    return b > c.i * paso - 170 && a < (c.atajo ? c.vuelve * paso + 40 : c.i * paso + 60);
  }

  static int _trozosCalle(Pista p, Cruce c) => p.ciudad == null ? p.trozosCalle : min(p.trozosCalle, c.ultima ~/ pasosTrozo + 1);

  static Iterable<int> _trozosDe(Pista p, (double, double) r) sync* {
    const m = pasosTrozo * paso;
    for (var t = max(0, r.$1 ~/ m); t <= min(p.trozos - 1, r.$2 ~/ m); t++) {
      yield t;
    }
    for (final (k, c) in p.cruces.indexed) {
      if (p.ciudad == null ? r.$2 < c.i * paso - 30 || r.$1 > c.i * paso + 90 : !_ve(p, c, r.$1, r.$2)) continue;
      for (var q = 0; q < _trozosCalle(p, c); q++) {
        yield p.trozos + p.trozosCalle * k + q;
      }
    }
  }

  /// Los trozos que faltan para ver de [r].$1 a [r].$2 metros.
  int faltan((double, double) r) => _trozosDe(pista, r).take(trozosALaVez).where((t) => !_puestos.contains(t)).length;

  void olvidar() {
    _puestos.fillRange(0, _puestos.length, -1);
    _rayos.clear();
    motor.poner(mensajeOlvidar);
    _nueva = true;
  }

  /// Antes de cada paso de la física: de dónde venía cada auto.
  void recordar() {
    for (final (v, a) in [for (final (i, a) in autos.indexed) (_antes[i], a), if (sombra case final a?) (_antesSombra, a)]) {
      v
        ..x = a.x
        ..y = a.y
        ..z = a.z
        ..rumbo = a.rumbo;
    }
  }

  _Particula _otra() => _polvo[_turno = (_turno + 1) % _polvo.length];

  void sopla(double x, double y, double z, double vx, double vy, double vz, double tam, double crece, double vida, int color, double a, {double clase = 0, double cae = 0}) {
    if (light) return;
    _otra()
      ..x = x
      ..y = y
      ..z = z
      ..vx = vx
      ..vy = vy
      ..vz = vz
      ..tam = tam
      ..crece = crece
      ..vida = vida
      ..total = vida
      ..r = (color >> 16 & 255) / 255
      ..g = (color >> 8 & 255) / 255
      ..b = (color & 255) / 255
      ..a = a
      ..clase = clase
      ..cae = cae
      ..giro = _azar.nextDouble() * 6.28;
  }

  double _r(double k) => (_azar.nextDouble() - .5) * 2 * k;

  /// Lo que pasó con un auto en este paso: chispas, agua, vidrios y el temblor de la cámara.
  void suceso(Auto a, Suceso que, double fuerza) {
    final mio = a.id == mira, n = calidad + 1;
    void lanza(int cuantas, int color, double tam, double vel, double clase, {double cae = 9, double vida = .7, double alto = .5, double adelante = 0}) {
      for (var k = 0; k < cuantas; k++) {
        sopla(a.x + sin(a.rumbo) * adelante + _r(.8), a.y + alto + _r(.3), a.z - cos(a.rumbo) * adelante + _r(.8), a.vx * .55 + _r(vel), _azar.nextDouble() * vel, a.vz * .55 + _r(vel), tam * (.6 + _azar.nextDouble() * .8), 0, vida * (.6 + _azar.nextDouble() * .7), color, 1, clase: clase, cae: cae);
      }
    }

    switch (que) {
      case Suceso.golpe:
        lanza(min(16, 2 + fuerza.round()) * n ~/ 3, 0xffc060, .10, 6, 2);
        if (fuerza > 6) lanza(5 * n, 0x2a2a2c, .05, 5, 1);
        if (fuerza > 8) {
          for (var k = 0; k < 3 * n; k++) {
            sopla(a.x + _r(1), a.y + .5, a.z + _r(1), a.vx * .4 + _r(2), 1, a.vz * .4 + _r(2), .5, 2.4, .9, 0x9c8a74, .5);
          }
        }
        if (mio) _tiembla = max(_tiembla, min(1, fuerza / 16));
      case Suceso.roce:
        if (a.rapidez > 9) lanza(1, 0xffc060, .08, 3, 2, vida: .3);
      case Suceso.vidrio:
        lanza(9 * n, 0xcfe4ea, .035, 4, 1, alto: 1.0, adelante: 1);
      case Suceso.agua || Suceso.lodo:
        final agua = que == Suceso.agua;
        // Al caer en el pozo el agua salta alrededor: una corona, más alta hacia los lados y hacia adelante.
        if (agua) _salpica(a, a.x, a.y, a.z, a.rumbo, fuerza, 10 * n);
        for (var k = 0; k < 12 * n; k++) {
          final l = k.isEven ? 1.0 : -1.0, v = fuerza * .13;
          final abre = l * (1 + _azar.nextDouble() * v), sube = 1.5 + _azar.nextDouble() * v;
          // Con el agua, dos láminas que se abren a los lados y muchas gotas; con el lodo, pegotes.
          if (agua && k % 3 == 0) sopla(a.x + cos(a.rumbo) * l + _r(.3), a.y + .2, a.z + sin(a.rumbo) * l + _r(.3), a.vx * .6 + cos(a.rumbo) * abre, sube, a.vz * .6 + sin(a.rumbo) * abre, .35, 2.4, .85, 0xe6f0f3, .62, clase: .25, cae: 6);
          sopla(a.x + cos(a.rumbo) * l + _r(.4), a.y + .2, a.z + sin(a.rumbo) * l + _r(.4), a.vx * .6 + cos(a.rumbo) * abre * 1.2, sube * 1.25, a.vz * .6 + sin(a.rumbo) * abre * 1.2, agua ? .018 + _azar.nextDouble() * .026 : .07, 0, .8, agua ? 0xdfeaec : 0x3a2817, 1, clase: agua ? 1.3 : 1, cae: 10);
        }
        if (mio) {
          _tiembla = max(_tiembla, .16);
          _moja = 1;
        }
      case Suceso.cae:
        for (var k = 0; k < 6 * n; k++) {
          sopla(a.x + _r(1), a.y + .1, a.z + _r(1.6), a.vx * .5 + _r(3), .6, a.vz * .5 + _r(3), .5, 2.2, .8, _colorPolvo(a), .45);
        }
        if (mio) _tiembla = max(_tiembla, min(.45, fuerza / 14));
      case Suceso.turbo:
        if (mio) _tiembla = max(_tiembla, .34);
      case Suceso.cambio:
        if (fuerza > .8) fogonazo(a);
      case Suceso.revienta:
        // El estallido: aire y polvo, migas, y la goma que sale en pedazos y queda rodando.
        final (x, z) = _rueda(a.x, a.z, a.rumbo, max(0, a.reventado));
        for (var k = 0; k < 7 * n; k++) {
          sopla(x + _r(.3), a.y + .25, z + _r(.3), a.vx * .45 + _r(4), .6 + _azar.nextDouble() * 2.2, a.vz * .45 + _r(4), .35, 3.0, 1.5, k.isEven ? 0x8e8a86 : 0x55524f, .62);
          sopla(x, a.y + .3, z, a.vx * .6 + _r(6), 1 + _azar.nextDouble() * 5, a.vz * .6 + _r(6), .03 + _azar.nextDouble() * .05, 0, 1.1, 0x0c0c0d, 1, clase: 1, cae: 10);
        }
        for (var k = 0; k < 5; k++) {
          _sueltas.add(_Suelta(Cosa.goma, x, a.y + .4, z, a.vx * (.45 + _azar.nextDouble() * .4) + _r(3.5), 2 + _azar.nextDouble() * 4, a.vz * (.45 + _azar.nextDouble() * .4) + _r(3.5), _r(3))..vida = 6);
        }
        if (mio) _tiembla = max(_tiembla, .85);
      case Suceso.explota:
        final sr = sin(a.rumbo), cr = cos(a.rumbo), x = a.x + sr * 1.3, z = a.z - cr * 1.3;
        for (var k = 0; k < 12 * n; k++) {
          sopla(x + _r(.5), a.y + .9, z + _r(.5), a.vx * .8 + _r(4), 1 + _azar.nextDouble() * 4, a.vz * .8 + _r(4), .5, 3.4, 1.5 + _azar.nextDouble(), 0x0b0b0c, .85);
          sopla(x + _r(.4), a.y + .9, z + _r(.4), a.vx * .9 + _r(4), 1 + _azar.nextDouble() * 4, a.vz * .9 + _r(4), .5 + _azar.nextDouble() * .5, -.4, .25 + _azar.nextDouble() * .3, const [0xffc23a, 0xff7a14, 0xff3c08][k % 3], .9, clase: 4);
        }
        lanza(8 * n, 0xffc060, .10, 8, 2, alto: .9, adelante: 1.3);
        lanza(7 * n, 0x1c1c1e, .06, 7, 1, alto: .9, adelante: 1.3, vida: 1.2);
        if (mio) _tiembla = 1;
      case Suceso.suelto || Suceso.repuesto || Suceso.escape:
        break;
    }
  }

  /// Dónde está la rueda [k] (0 y 1 adelante, 2 y 3 atrás; pares a la izquierda).
  static (double, double) _rueda(double x, double z, double rumbo, int k) {
    final f = k < 2 ? 1.27 : -1.25, l = k.isEven ? -.82 : .82;
    return (x + sin(rumbo) * f + cos(rumbo) * l, z - cos(rumbo) * f + sin(rumbo) * l);
  }

  final _debeHumo = [0.0, 0.0, 0.0, 0.0];

  /// El motor en rojo echa humo negro y espeso; después de explotar, más, y con fuego al principio. Y el rin pelado saca chispas.
  void _averia(Auto a, _Vista v, double dt) {
    if (a.reventado >= 0 && a.rapidez > 5 && a.sup == Superficie.asfalto && _azar.nextDouble() < dt * 30) {
      final (x, z) = _rueda(v.x, v.z, v.rumbo, a.reventado);
      sopla(x, v.y + .06, z, a.vx * .5 + _r(2), .5 + _azar.nextDouble() * 2, a.vz * .5 + _r(2), .07, 0, .4, 0xffc060, 1, clase: 2, cae: 8);
    }
    if (!a.enRojo) return;
    final sr = sin(v.rumbo), cr = cos(v.rumbo), fuego = a.fundido && a.vive > .45;
    _debeHumo[a.id] += dt * (a.fundido ? 34 : 15 + 90 * (a.calor - calorRojo)) * (calidad + 2) / 4;
    while (_debeHumo[a.id] >= 1) {
      _debeHumo[a.id]--;
      final l = _r(.5), x = v.x + sr * 1.35 + cr * l, z = v.z - cr * 1.35 + sr * l;
      sopla(x, v.y + .95, z, a.vx * .62 + _r(.5), 1.3 + _azar.nextDouble() * .9, a.vz * .62 + _r(.5), .26, 2.5, 1.5 + _azar.nextDouble() * .9, 0x0a0a0b, a.fundido ? .88 : .74);
      if (fuego && _azar.nextBool()) sopla(x, v.y + .95, z, a.vx * .95 + _r(.6), 1.4 + _azar.nextDouble() * 1.4, a.vz * .95 + _r(.6), .26 + _azar.nextDouble() * .22, -.7, .2 + _azar.nextDouble() * .18, const [0xffc23a, 0xff7a14, 0xff3c08][_azar.nextInt(3)], .85, clase: 4);
    }
  }

  /// Con un caucho reventado el auto va cojeando: cuánto se le va la cola para los lados (rad) y cuánto brinca atrás (m). Es solo
  /// dibujo: ni la física ni la cámara lo saben. Si lo que falta es uno de atrás, se nota más.
  ({double mueve, double brinca}) _cojera(Auto a) {
    if (a.reventado < 0 || a.enAire) return (mueve: 0, brinca: 0);
    final k = min(1.0, a.rapidez / 14) * (a.reventado < 2 ? .75 : 1), t = hora + a.id * 1.7;
    final salta = sin(t * 11.5).abs();
    return (mueve: k * (.052 * sin(t * 5.8) + .022 * sin(t * 9.7 + 1)), brinca: k * .115 * salta * (.75 + .25 * sin(t * 3.1)));
  }

  /// La tira de goma que quedó prendida: da vueltas con la rueda y azota.
  void _azota(Auto a, _Vista v) {
    if (a.reventado < 0) return;
    final (:mueve, :brinca) = _cojera(a);
    final rumbo = v.rumbo + mueve;
    final (x, z) = _rueda(v.x + 1.27 * (sin(v.rumbo) - sin(rumbo)), v.z - 1.27 * (cos(v.rumbo) - cos(rumbo)), rumbo, a.reventado);
    final sr = sin(rumbo), cr = cos(rumbo), rap = min(1.0, a.rapidez / 9), alza = a.reventado < 2 ? 0 : brinca;
    for (var k = 0; k < 4; k++) {
      // Despacio cuelga; rápido se estira hacia afuera.
      final g = a.ruedas - k * (.46 - .10 * rap), r = .25 + k * (.03 + .065 * rap), f = sin(g) * r, y = max(.03, .30 + cos(g) * r);
      cuadro.suelta(Cosa.goma, x + sr * f, v.y + y + alza, z - cr * f, rumbo, .95 - k * .12, (sin(g) / max(.35, cos(g).abs()) * (cos(g) < 0 ? -1 : 1)).clamp(-1.6, 1.6), 1);
    }
  }

  final _fogonazo = [0.0, 0.0, 0.0, 0.0];

  /// Una explosión en el tubo de escape: la llama corta, unas chispas y el humito que queda.
  void fogonazo(Auto a) {
    if (light) return;
    _fogonazo[a.id] = .11;
    final sr = sin(a.rumbo), cr = cos(a.rumbo);
    for (final l in const [-.44, .44]) {
      final x = a.x - sr * 2.3 + cr * l, z = a.z + cr * 2.3 + sr * l;
      for (var k = 0; k < calidad + 1; k++) {
        sopla(x, a.y + .32, z, a.vx * .86 + _r(2.2) - sr * 2, .6 + _azar.nextDouble() * 1.4, a.vz * .86 + _r(2.2) + cr * 2, .07, 0, .26, 0xffb050, 1, clase: 2, cae: 7);
      }
      sopla(x, a.y + .32, z, a.vx * .70 + _r(.5), .5, a.vz * .70 + _r(.5), .16, 1.3, .7, 0x6e6c70, .30);
    }
  }

  static Cosa _figura(TipoObstaculo t) => switch (t) { TipoObstaculo.roca => Cosa.roca, TipoObstaculo.tronco => Cosa.tronco, TipoObstaculo.cono => Cosa.cono, TipoObstaculo.paca => Cosa.paca, _ => Cosa.llantas };

  final _debeNube = [0.0, 0.0, 0.0, 0.0];

  /// Qué tan espesa es la nube de tierra, la de agua o la de nieve que va dejando [a] (0: ninguna).
  double _espesorTierra(Auto a) {
    if (solo || a.enAire || a.rapidez < 5 || !const {Superficie.tierra, Superficie.grava, Superficie.arena}.contains(a.sup)) return 0;
    final fuerza = min(1.0, (a.rapidez - 6) / 16) * (1 - min(1.0, pista.en(pista.lluvia, a.s) * 1.3));
    return fuerza < .08 ? 0 : fuerza;
  }

  double _espesorAgua(Auto a) {
    if (solo || a.enAire || a.rapidez < 9 || a.sup == Superficie.nieve) return 0;
    final charco = a.sup == Superficie.charco || a.sup == Superficie.vado;
    final mojado = charco ? 1.0 : min(1.0, pista.en(pista.lluvia, a.s) * (1 - pista.en(pista.techo, a.s)) * 1.15), fuerza = mojado * min(1.0, (a.rapidez - 7) / 24);
    return fuerza < .12 ? 0 : fuerza;
  }

  double _espesorNieve(Auto a) => solo || a.enAire || a.rapidez < 7 || a.sup != Superficie.nieve ? 0 : min(1.0, (a.rapidez - 5) / 22);

  /// Si la nube espesa ya tapa lo que soltaría la polvareda. Entre más espesa, más seguro: así el cambio de una a otra no se nota, y
  /// no se pinta dos veces lo mismo (es lo que más le cuesta al teléfono). La de nieve es más suave y sola no alcanza: ahí
  /// se quita solo la mitad.
  bool _yaTapa(Auto a) => _azar.nextDouble() < max(3 * max(_espesorTierra(a), _espesorAgua(a)), .5 * _espesorNieve(a));

  /// El polvo que queda flotando detrás de cada auto y le tapa el camino al que viene atrás. Solo en tierra, grava y arena, y menos
  /// si está mojado. Es puro dibujo: la física no lo sabe.
  void _nube(Auto a, _Vista v, double dt) {
    final rap = a.rapidez, fuerza = _espesorTierra(a);
    if (fuerza <= 0) return;
    // Con menos calidad son menos y un poco más grandes: tapan casi lo mismo.
    _debeNube[a.id] += dt * const [3.6, 5.0, 6.6][calidad] * (.30 + .20 * fuerza + rap / 45 + a.derrape * .5);
    if (_debeNube[a.id] < 1) return;
    _debeNube[a.id] -= 1;
    // A todo lo ancho por donde se pasa, y más en el centro: que no quede un hueco limpio para seguir por ahí.
    final sr = sin(v.rumbo), cr = cos(v.rumbo), l = _azar.nextBool() ? _r(.7) : _r(2.4), color = _colorPolvo(a), vida = 4.8 + _azar.nextDouble() * 2.6, claro = .66 + _azar.nextDouble() * .16;
    _nubes[_turnoNube = (_turnoNube + 1) % _nubesMax]
      ..x = v.x - sr * 2.2 + cr * l
      ..y = v.y + .10
      ..z = v.z + cr * 2.2 + sr * l
      ..vx = a.vx * .22 + _r(.8)
      ..vy = .22 + _azar.nextDouble() * .30
      ..vz = a.vz * .22 + _r(.8)
      ..tam = 1.25
      ..crece = (2.7 + _azar.nextDouble() * 1.1 + a.derrape) * const [1.2, 1.1, 1.0][calidad]
      ..vida = vida
      ..total = vida
      ..r = min(1, (color >> 16 & 255) / 255 * claro)
      ..g = min(1, (color >> 8 & 255) / 255 * claro)
      ..b = min(1, (color & 255) / 255 * claro)
      ..a = .44 + .42 * fuerza
      ..clase = .1
      ..cae = 0
      ..giro = _azar.nextDouble() * 6.28;
  }

  final _debeCola = [0.0, 0.0, 0.0, 0.0];

  /// La cola de gallo: en el piso mojado cada auto levanta atrás un penacho de agua, alto y espeso, que le tapa el camino al que viene
  /// pegado. Como la nube de polvo: en el modo light también, en el Ultra light no, y la física no lo sabe.
  void _cola(Auto a, _Vista v, double dt) {
    final fuerza = _espesorAgua(a);
    if (fuerza <= 0) return;
    final mio = a.id == mira;
    _debeCola[a.id] += dt * const [9.0, 12.0, 15.0][calidad] * (.35 + .65 * fuerza);
    while (_debeCola[a.id] >= 1) {
      _debeCola[a.id]--;
      final sr = sin(v.rumbo), cr = cos(v.rumbo), l = (_azar.nextBool() ? .72 : -.72) + _r(.35), vida = 1.1 + _azar.nextDouble() * .8, claro = .92 + _azar.nextDouble() * .14, abre = _azar.nextDouble() < .3 ? 3.4 : .9;
      // Tres de cada diez salpican bien abiertas a los lados: que no quede una orilla limpia por donde mirar.
      // El propio se ve salir, pero más bajo y claro: la cámara va detrás, y el que debe quedar ciego es el otro.
      _nubes[_turnoNube = (_turnoNube + 1) % _nubesMax]
        ..x = v.x - sr * 2.1 + cr * l
        ..y = v.y + .12
        ..z = v.z + cr * 2.1 + sr * l
        ..vx = a.vx * .46 + cr * l * abre + _r(.9)
        ..vy = (2.3 + _azar.nextDouble() * 2.3) * (.45 + .55 * fuerza) * (mio ? .62 : 1)
        ..vz = a.vz * .46 + sr * l * abre + _r(.9)
        ..tam = .42
        ..crece = (1.75 + _azar.nextDouble() * .9) * const [1.25, 1.12, 1.0][calidad]
        ..vida = vida
        ..total = vida
        ..r = .74 * claro
        ..g = .80 * claro
        ..b = .85 * claro
        ..a = (.50 + .44 * fuerza) * (mio ? .36 : 1)
        ..clase = .1
        ..cae = 3.4
        ..giro = _azar.nextDouble() * 6.28;
    }
  }

  /// Cuánta del agua que levantan los de adelante le cae en el vidrio a [yo] (0 a 1): pegado detrás de otro, mucha; a [_rocioLejos]
  /// metros, o por otro lado del camino, nada. La nieve moja menos.
  static const _rocioLejos = 32.0;
  double _rocio(Auto yo) {
    if (solo || light || camara != null) return 0;
    final sr = sin(yo.rumbo), cr = cos(yo.rumbo);
    var cae = 0.0;
    for (final a in autos) {
      if (identical(a, yo)) continue;
      final dx = a.x - yo.x, dz = a.z - yo.z, delante = dx * sr - dz * cr, lado = (dx * cr + dz * sr).abs();
      if (delante < 2 || delante > _rocioLejos || lado > 5) continue;
      cae += max(_espesorAgua(a), .4 * _espesorNieve(a)) * (1 - delante / _rocioLejos) * min(1, (5 - lado) / 2.5) * 1.5;
    }
    return min(1, cae);
  }

  final _debeNieve = [0.0, 0.0, 0.0, 0.0];

  /// En la nieve cada auto levanta atrás una nube blanca: menos y más baja que la de polvo o la de agua, y en light más suave. Solo
  /// dibujo; en el Ultra light no hay.
  void _nevisca(Auto a, _Vista v, double dt) {
    final fuerza = _espesorNieve(a);
    if (fuerza <= 0) return;
    _debeNieve[a.id] += dt * (light ? 4.0 : const [5.0, 6.5, 8.0][calidad]) * (.4 + .6 * fuerza + a.derrape * .5);
    if (_debeNieve[a.id] < 1) return;
    _debeNieve[a.id] -= 1;
    final sr = sin(v.rumbo), cr = cos(v.rumbo), l = _r(1.1), vida = 1.5 + _azar.nextDouble() * .9, mio = a.id == mira;
    _nubes[_turnoNube = (_turnoNube + 1) % _nubesMax]
      ..x = v.x - sr * 2.1 + cr * l
      ..y = v.y + .10
      ..z = v.z + cr * 2.1 + sr * l
      ..vx = a.vx * .34 + _r(.8)
      ..vy = .7 + _azar.nextDouble() * .9
      ..vz = a.vz * .34 + _r(.8)
      ..tam = .55
      ..crece = 1.5 + _azar.nextDouble() * .8 + a.derrape * .5
      ..vida = vida
      ..total = vida
      ..r = .90
      ..g = .94
      ..b = 1
      ..a = (.40 + .40 * fuerza) * (light ? .62 : 1) * (mio ? .5 : 1)
      ..clase = .1
      ..cae = .7
      ..giro = _azar.nextDouble() * 6.28;
  }

  static int _colorPolvo(Auto a) => a.sup == Superficie.asfalto ? 0xd2d2d6 : a.pista.etapa.arboles ? 0xc2a47c : switch (Bioma.values[a.pista.bioma[a.pista.muestra(a.s)]]) { Bioma.desierto || Bioma.playa => 0xd9ad72, Bioma.montana => 0xaaa093, Bioma.sabana => 0xb98a5e, Bioma.nieve => 0xe9eff7, _ => 0x9a7a5a };

  final _debe = [0.0, 0.0, 0.0, 0.0];

  /// El agua que las cuatro ruedas echan hacia afuera: láminas que se abren a los lados del auto, y gotas que caen.
  void _salpica(Auto a, double x, double y, double z, double rumbo, double rap, int cuantas) {
    final sr = sin(rumbo), cr = cos(rumbo), f = min(1.0, rap / 26);
    for (var k = 0; k < cuantas; k++) {
      final l = _azar.nextBool() ? 1.0 : -1.0, eje = _azar.nextDouble() < .65 ? 1.35 : -1.25;
      final px = x + sr * eje + cr * l * 1.0, pz = z - cr * eje + sr * l * 1.0;
      final fuera = l * (1.6 + _azar.nextDouble() * 4.2) * (.4 + f), alto = (1.6 + _azar.nextDouble() * 3.0) * (.35 + f);
      sopla(px, y + .10, pz, a.vx * .74 + cr * fuera, alto, a.vz * .74 + sr * fuera, .22, 2.6, .75, 0xeaf3f6, .70, clase: .25, cae: 7);
      for (var g = 0; g <= calidad; g++) {
        final h = .8 + _azar.nextDouble() * .7;
        sopla(px, y + .15, pz, a.vx * .74 + cr * fuera * h + _r(.8), alto * (h + .15), a.vz * .74 + sr * fuera * h + _r(.8), .020 + _azar.nextDouble() * .030, 0, .8, 0xdfeaec, 1, clase: 1.3, cae: 9.8);
      }
    }
  }

  void _polvareda(Auto a, _Vista v, double dt) {
    final rap = a.rapidez;
    if (a.enAire || rap < 5) return;
    final mojado = pista.en(pista.lluvia, a.s), agua = a.sup == Superficie.vado || a.sup == Superficie.charco;
    final seco = a.sup == Superficie.asfalto ? (a.derrape > .35 ? a.derrape : 0) : (.42 + a.derrape * 1.7 + (a.frenando ? .4 : 0)) * (1 - mojado * .75) * (pista.etapa.arboles ? 1.5 : 1);
    _debe[a.id] += dt * (agua ? 34 : 24 * seco * min(1, rap / 22)) * (calidad + 1) / 3 * (a.id == mira ? 1 : .8);
    while (_debe[a.id] > 1) {
      _debe[a.id]--;
      final l = _azar.nextBool() ? .78 : -.78, bx = v.x - sin(v.rumbo) * 1.4 + cos(v.rumbo) * l, bz = v.z + cos(v.rumbo) * 1.4 + sin(v.rumbo) * l;
      if (agua) {
        final sube = 1.2 + _azar.nextDouble() * rap * .10;
        if (_azar.nextDouble() < .55) _salpica(a, v.x, v.y, v.z, v.rumbo, rap, 1);
        if (!_yaTapa(a)) sopla(bx, v.y + .15, bz, a.vx * .55 + _r(2), sube, a.vz * .55 + _r(2), .26, 2.3, .7, 0xe6f0f3, .46, clase: .25, cae: 5);
        for (var k = 0; k <= calidad; k++) {
          sopla(bx, v.y + .15, bz, a.vx * .6 + _r(3), sube * 1.3, a.vz * .6 + _r(3), .016 + _azar.nextDouble() * .022, 0, .6, 0xdfeaec, 1, clase: 1.3, cae: 9);
        }
      } else if (a.sup == Superficie.lodo && a.pista.sup[a.pista.muestra(a.s)] == Superficie.lodo.index) {
        // Por el camino de barro no hay polvo: vuelan pegotes.
        for (var k = 0; k <= calidad; k++) {
          sopla(bx + _r(.2), v.y + .12, bz + _r(.2), a.vx * .35 + _r(2.2), 1.6 + _azar.nextDouble() * (1.2 + rap * .10), a.vz * .35 + _r(2.2), .035 + _azar.nextDouble() * .06, 0, .8, 0x3a2817, 1, clase: 1, cae: 9);
        }
      } else {
        if (!_yaTapa(a)) sopla(bx, v.y + .18, bz, a.vx * .30 + _r(.8), .5 + _azar.nextDouble() * .9, a.vz * .30 + _r(.8), .30, 2.9 + a.derrape * 2.2, 1.3 + _azar.nextDouble() * 1.2 + a.derrape * .6, _colorPolvo(a), (.25 + .22 * min(1, seco)).toDouble());
        if (a.sup != Superficie.asfalto && a.sup != Superficie.nieve && _azar.nextDouble() < .35 + a.derrape * .5) sopla(bx, v.y + .1, bz, a.vx * .25 + _r(2.4), 1.5 + _azar.nextDouble() * 2.4, a.vz * .25 + _r(2.4), .035 + _azar.nextDouble() * .04, 0, .7, mojado > .4 ? 0x3a2a1c : 0x6d543c, 1, clase: 1, cae: 9);
      }
    }
    // En el piso mojado cada auto levanta su cortina de agua.
    if (mojado > .25 && !agua && rap > 9 && a.sup != Superficie.nieve && _azar.nextDouble() < dt * 26 * mojado * min(1, rap / 28) * (calidad + 1) / 3 && !_yaTapa(a)) {
      final l = _azar.nextBool() ? .78 : -.78;
      sopla(v.x - sin(v.rumbo) * 1.6 + cos(v.rumbo) * l, v.y + .15, v.z + cos(v.rumbo) * 1.6 + sin(v.rumbo) * l, a.vx * .5 + _r(1), .9 + _azar.nextDouble() * rap * .04, a.vz * .5 + _r(1), .28, 2.6, .9, 0xc4ced4, .30, clase: .25, cae: 2.5);
    }
    // Con el frente destruido sale humo del capó.
    if (a.dano[0] >= 3 && !a.enRojo && _azar.nextDouble() < dt * 16) sopla(v.x + sin(v.rumbo) * 1.3 + _r(.3), v.y + .95, v.z - cos(v.rumbo) * 1.3 + _r(.3), a.vx * .72, 1.3, a.vz * .72, .20, 1.7, 1.3, 0x77777c, .42);
  }

  /// Las huellas de las ruedas de atrás, mientras el auto va de lado o frenando duro.
  void _marca(Auto a, _Vista v, double dt) {
    if (a.enAire || a.rapidez < 5) return;
    // En el agua no queda marca, sino la espuma de la estela, que se deshace enseguida.
    final agua = a.sup == Superficie.vado || a.sup == Superficie.charco, asfalto = a.sup == Superficie.asfalto, fuerza = agua ? .75 : max(a.derrape * 1.3 - .30, a.frenando && a.ax < -5 ? .55 : 0.0).clamp(0.0, 1.0);
    if (fuerza < .08) return;
    _anduvo[a.id] += a.rapidez * dt;
    if (_anduvo[a.id] < .8) return;
    final largo = min(1.6, _anduvo[a.id]);
    _anduvo[a.id] = 0;
    final va = atan2(a.vx, -a.vz), sr = sin(v.rumbo), cr = cos(v.rumbo);
    for (final l in const [-.78, .78]) {
      final x = v.x - sr * 1.25 + cr * l, z = v.z + cr * 1.25 + sr * l;
      double s, d;
      if (a.calle < 0) {
        (s, d) = pista.ubicar(x, z, a.s);
      } else {
        final (t, u) = pista.enCalle(a.calle, x, z);
        (s, d) = (pista.enLaCalle(a.calle, t), u);
      }
      final y = pista.altura(s, d);
      _huellas[_pisada = (_pisada + 1) % _huellas.length]
        ..x = x
        ..y = y + (a.sup == Superficie.vado ? .19 : .035)
        ..z = z
        ..rumbo = va
        ..cuesta = ((pista.altura(s + 1, d) - pista.altura(max(0, s - 1), d)) / 2 * cos(va - pista.en(pista.rumbo, s))).clamp(-.3, .3)
        ..tono = agua ? .55 : asfalto ? .010 : (a.sup == Superficie.nieve ? .30 : .045)
        ..fuerza = fuerza * (asfalto ? .62 : .50)
        ..largo = largo * .56 // Un poco más de lo andado: que no queden huecos.
        ..vida = agua ? 1.1 : 7;
    }
  }

  final _llama = [0.0, 0.0, 0.0, 0.0];

  /// El turbo: las bolas de fuego y las chispas que van dejando los dos escapes (el chorro se pone en [pintar]).
  void _fuego(Auto a, _Vista v, double dt) {
    if (a.turbo <= 0) return;
    final sr = sin(v.rumbo), cr = cos(v.rumbo);
    _llama[a.id] += dt * (a.id == mira ? 120 : 55) * (calidad + 2) / 4;
    while (_llama[a.id] >= 1) {
      _llama[a.id]--;
      final l = _azar.nextBool() ? -.44 : .44, x = v.x - sr * 2.4 + cr * l, z = v.z + cr * 2.4 + sr * l;
      final color = const [0xffc23a, 0xff7a14, 0xff3c08, 0x4a90ff][_azar.nextInt(4)];
      sopla(x, v.y + .31, z, a.vx * .93 + _r(.8), .3 + _r(.8), a.vz * .93 + _r(.8), .24 + _azar.nextDouble() * .24, -.8, .12 + _azar.nextDouble() * .18, color, .85, clase: 4);
      if (_azar.nextDouble() < .22) sopla(x, v.y + .3, z, a.vx * .82 + _r(2.6), 1 + _azar.nextDouble() * 1.8, a.vz * .82 + _r(2.6), .09, 0, .4, 0xffc060, 1, clase: 2, cae: 7);
    }
  }

  /// El auto [a], como se ve en [v], en el puesto [puesto] del cuadro y con la placa y la pintura [placa].
  void _carro(int puesto, int placa, Auto a, _Vista v, Modelo modelo, double rap, double noche, double ll) {
    final f = cuadro.f;
    // Gira sobre el eje de adelante: lo que se mueve y brinca es la cola.
    final (:mueve, :brinca) = _cojera(a);
    final rumbo = v.rumbo + mueve, sr = sin(rumbo), cr = cos(rumbo);
    final vx = v.x + 1.27 * (sin(v.rumbo) - sr), vz = v.z - 1.27 * (cos(v.rumbo) - cr);
    // El suelo de adelante, de atrás y de los lados inclina el auto.
    final q = pista.muestra(a.s), av = pista.altura(_sigue(a, 1.6), a.dd) - pista.altura(max(0, _sigue(a, -1.6)), a.dd), al = -pista.peralte[pista.indice(a.ds)];
    // Sin una goma se ladea hacia esa esquina.
    final cojo = a.reventado < 0 ? 0.0 : 1.0, giroRel = rumbo - pista.rumbo[pista.indice(a.ds)], cab = cojo * (a.reventado < 2 ? -.022 : .022) - brinca / 2.52 + (a.enAire ? atan2(a.vy, max(8, a.rapidez)) * .5 : av / 3.2 * cos(giroRel)) + a.cabeceo, lad = cojo * (a.reventado.isEven ? .045 : -.045) + (a.enAire ? 0 : al * cos(giroRel)) + a.ladeo * -1;
    final fr = Taller.unidad((sr, cab, -cr)), de0 = (cr, lad, sr);
    final up = Taller.unidad(Taller.cruz(de0, fr)), de = Taller.cruz(fr, up);
    final alto = v.y + a.sube + brinca / 2, col = modelo.rin, bajo = pista.techo[q], osc = bajo > 0 ? -bajo : (pista.bioma[q] == Bioma.bosque.index ? .72 : 1.0);
    cuadro.auto(puesto, [
      de.$1, de.$2, de.$3, up.$1, up.$2, up.$3, -fr.$1, -fr.$2, -fr.$3, vx, alto, vz, //
      (col >> 16 & 255) / 255, (col >> 8 & 255) / 255, (col & 255) / 255, a.volante * .42 * (1 - rap * .55), a.ruedas, a.frenando ? 1 : 0,
      a.dano[0].toDouble(), a.dano[1].toDouble(), a.dano[2].toDouble(), a.dano[3].toDouble(), a.sube.clamp(-.08, .08), placa + 10.0 * (a.reventado + 1), a.suciedad, osc, a.enAire ? 0 : 1, noche > .15 || ll > .3 || bajo > 0 || f[36] > .2 || pista.bioma[q] == Bioma.montana.index || pista.bioma[q] == Bioma.nieve.index ? 1 : .35, //
      // De -2 a -9: así sabe el dibujante cuál es. El color es el de los rines, y después van sus rayos.
      a.enAire ? pista.altura(a.ds, a.dd) : v.y, -2.0 - modelo.index, modelo.rayos.toDouble(), .04,
    ]);
  }

  /// [mas] metros más adelante, por la vía en que va.
  double _sigue(Auto a, double mas) => a.calle < 0 ? a.s + mas : pista.enLaCalle(a.calle, pista.dentroDe(a.calle, a.ds) + mas);

  /// Un cuadro. [entre]: qué parte del próximo paso de la física ya pasó; [dt]: desde el cuadro anterior.
  void pintar(double entre, double dt, {bool desdeAdelante = false, double giroVista = 0}) {
    hora += dt;
    final c = cuadro..vaciar();
    for (final (i, a) in autos.indexed) {
      if (solo && i != yo) {
        a.salenVolando.clear();
        continue;
      }
      final p = _antes[i], v = _vista[i];
      final salto = (a.x - p.x).abs() + (a.z - p.z).abs() > 6, f = salto ? 1.0 : entre;
      v
        ..x = p.x + (a.x - p.x) * f
        ..y = p.y + (a.y - p.y) * f
        ..z = p.z + (a.z - p.z) * f
        ..rumbo = p.rumbo + (a.rumbo - p.rumbo) * f;
      _nube(a, v, dt);
      _cola(a, v, dt);
      _nevisca(a, v, dt);
      if (!light) {
        _polvareda(a, v, dt);
        _averia(a, v, dt);
        _fuego(a, v, dt);
        _marca(a, v, dt);
      }
      while (a.salenVolando.isNotEmpty) {
        final (o, vx, vz) = a.salenVolando.removeLast();
        _sueltas.add(_Suelta(_figura(o.tipo), o.x, o.y, o.z, vx * .9 + _r(3), 4 + _azar.nextDouble() * 3, vz * .9 + _r(3), o.giro));
        // La paca se deshace en paja.
        if (o.tipo == TipoObstaculo.paca) {
          for (var k = 0; k < 14 * (calidad + 1); k++) {
            sopla(o.x + _r(.7), o.y + .3 + _azar.nextDouble() * .8, o.z + _r(.7), vx * .5 + _r(4), 1.5 + _azar.nextDouble() * 4, vz * .5 + _r(4), .05 + _azar.nextDouble() * .06, 0, 1.1, 0xe6c069, 1, clase: 1, cae: 6);
          }
        }
      }
    }
    final yoA = autos[mira], v = _vista[mira], rap = min(1.12, yoA.rapidez / velocidadMaxima);
    if (_nueva) {
      _giroCam = v.rumbo;
      _altoCam = v.y;
      _rapCam = rap;
      _bajada = 0;
      _nueva = false;
    }
    // --- La cámara: baja, detrás, y se queda un poco atrás en las curvas. ---
    // Mira más hacia donde va que hacia donde apunta: así el derrape se ve.
    final desliza = yoA.rapidez > 6 ? atan2(yoA.deLado, max(3, yoA.haciaAdelante)).clamp(-.8, .8) * .58 : 0.0;
    // En las curvas se asoma un poco hacia adentro: así se ve la salida de una horquilla.
    final dobla = desdeAdelante ? 0.0 : ((pista.en(pista.rumbo, _sigue(yoA, 9 + yoA.rapidez * .35)) - pista.en(pista.rumbo, yoA.ds)) * .26).clamp(-.24, .24);
    _asoma += (dobla - _asoma) * min(1, dt * 3.2);
    var g = (v.rumbo + desliza + _asoma - _giroCam + pi) % (2 * pi) - pi;
    _giroCam += g * min(1, dt * 5.6);
    _frena += ((yoA.frenando && yoA.haciaAdelante > 4 ? 1 : 0) - _frena) * min(1, dt * 4);
    _rapCam += (rap - _rapCam) * min(1, dt * 3);
    _altoCam += (v.y - _altoCam) * min(1, dt * 14);
    _tiembla = max(0, _tiembla - dt * 2.4);
    // En bajada el suelo de atrás queda más alto que el auto: la cámara sube con él, para que el auto no tape el camino.
    final baja = desdeAdelante ? 0.0 : ((pista.altura(yoA.ds, yoA.dd) - pista.altura(_sigue(yoA, 14), yoA.dd)) / 14).clamp(0.0, .4);
    _bajada += (baja - _bajada) * min(1, dt * 4);
    _abre += ((yoA.turbo > 0 ? 1 : 0) - _abre) * min(1, dt * 3);
    final tr = _tiembla * _tiembla * .5 + rap * rap * (yoA.rugoso ? .011 : yoA.sup == Superficie.asfalto ? .004 : yoA.sup == Superficie.fuera ? .035 : .016) * (yoA.enAire ? 0 : 1);
    // Con la velocidad el campo de visión se abre y la cámara se acerca: el auto no se achica y el suelo pasa más
    // rápido. Con el turbo se queda un pelo atrás, como si el auto saliera disparado.
    final gc = _giroCam + giroVista + (desdeAdelante ? pi : 0);
    var atras = 5.45 - _rapCam * .80 + _abre * .25 - _frena * .20;
    if (pista.ciudad case final c?) {
      // Con una casa detrás se acerca enseguida, y vuelve a su sitio poco a poco.
      final cabe = max(1.6, c.hasta(v.x, v.z, -sin(gc), cos(gc), atras + .6) - .6);
      _cabe = cabe < _cabe ? cabe : min(cabe, _cabe + dt * 5);
      atras = min(atras, _cabe);
    }
    var cx = v.x - sin(gc) * atras + _r(tr), cz = v.z + cos(gc) * atras + _r(tr);
    // Que no se meta en la pared ni bajo el suelo.
    double cs, cd;
    var junta = 0;
    if (pista.ciudad != null) {
      (cs, cd) = (yoA.ds, yoA.dd);
    } else if (yoA.calle < 0) {
      (cs, cd) = pista.ubicar(cx, cz, yoA.s);
    } else {
      final (t, u) = pista.enCalle(yoA.calle, cx, cz);
      final q = pista.cruces[yoA.calle];
      (cs, cd) = (pista.enLaCalle(yoA.calle, t), u);
      // Donde todavía va pegada al camino, de ese lado no hay orilla.
      if (t < q.cierre * paso) junta = q.lado;
    }
    final dd = cd.clamp(junta > 0 ? -99.0 : .5 - pista.en(pista.bordeI, cs), junta < 0 ? 99.0 : pista.en(pista.bordeD, cs) - .5);
    if (dd != cd && pista.ciudad == null) {
      final r = pista.en(pista.rumbo, cs);
      cx += cos(r) * (dd - cd);
      cz += sin(r) * (dd - cd);
    }
    final cy = max(_altoCam + 2.04 - _rapCam * .10 + _bajada * 7.5, (pista.ciudad == null ? pista.altura(cs, dd) : pista.ciudad!.suelo(cx, cz)) + 1.25) + _r(tr);
    final f = c.f, am = Ambiente.en(pista, yoA.s), ll = pista.en(pista.lluvia, yoA.s).clamp(0.0, 1.0);
    final cab = [cx, cy, cz, v.x + sin(gc) * 6, _altoCam + .84 - _bajada * 5, v.z - cos(gc) * 6, (51 + 23 * _rapCam + 8 * _abre - 3.5 * _frena) * pi / 180, -yoA.volante * .022 * _rapCam, hora % 600];
    if (camara case final m?) {
      cx = m.x;
      cz = m.z;
      cab.setAll(0, [m.x, m.y, m.z, m.tx, m.ty, m.tz, m.abre, 0]);
    }
    f.setAll(0, cab);
    // Al amanecer el sol sale despacio detrás del bosque; en lo demás está siempre a la misma altura.
    final noche = pista.noche(yoA.s), parte = (yoA.s - Pista.salida) / (pista.meta - Pista.salida);
    final sol = Taller.unidad((.62, pista.etapa.atardece ? .11 : pista.etapa.amanece ? .10 + .40 * ((parte - .36) / .40).clamp(0.0, 1.0) : pista.bioma[pista.muestra(yoA.s)] == Bioma.desierto.index ? .42 : .50, -.60));
    f
      ..[9] = sol.$1
      ..[10] = sol.$2
      ..[11] = sol.$3;
    for (var k = 0; k < 12; k++) {
      f[12 + k] = am[k];
    }
    f[24] = am[12];
    f[25] = am[13];
    f[26] = am[14];
    f[27] = am[15];
    // En la ciudad el piso brilla mojado en todas partes, y con lluvia el sol del atardecer no se apaga del todo.
    f[28] = pista.etapa.atardece ? .22 + ll * .36 : ll;
    // En la repetición la cámara no va corriendo: ni rayas ni borrones de velocidad.
    f[29] = camara == null ? rap : 0;
    // Bajo techo ni llueve ni nieva.
    final techo = pista.en(pista.techo, cs);
    var nieva = 0.0;
    for (var k = -4; k <= 4; k++) {
      if (pista.bioma[pista.muestra(yoA.s + k * 18)] == Bioma.nieve.index) nieva += 1 / 9;
    }
    _moja = max(0, _moja - dt * .35);
    f[30] = nieva * (1 - techo);
    f[36] = pista.en(pista.niebla, yoA.s).clamp(0.0, 1.0);
    f[37] = ll * (1 - techo);
    // Las gotas de la pantalla (menos con nieve), y cuánto se nota el turbo.
    f[40] = camara == null ? _abre : 0;
    f[43] += (_rocio(yoA) - f[43]) * min(1, dt * 3);
    f[38] += (max(max(f[37], nieva * .3), _moja * .7) - f[38]) * min(1, dt * 1.5);
    f[31] = solo ? 1 : autos.length.toDouble();
    f[34] = solo ? 0 : mira.toDouble();
    f[39] = noche;
    f[35] = camara == null ? distancia : min(distancia, 230);

    for (final (i, a) in autos.indexed) {
      if (solo && i != yo) continue;
      _carro(solo ? 0 : i, i, a, _vista[i], colores[i].modelo, rap, noche, ll);
      _azota(a, _vista[i]);
    }
    // El fantasma del récord: de cerca se desvanece, para no tapar la pista.
    f[41] = 0;
    if (sombra case final a? when !solo && camara == null && a.s < pista.meta) {
      final p = _antesSombra, w = _vistaSombra, e = (a.x - p.x).abs() + (a.z - p.z).abs() > 6 ? 1.0 : entre;
      w
        ..x = p.x + (a.x - p.x) * e
        ..y = p.y + (a.y - p.y) * e
        ..z = p.z + (a.z - p.z) * e
        ..rumbo = p.rumbo + ((a.rumbo - p.rumbo + pi) % (2 * pi) - pi) * e;
      final lejos = sqrt((w.x - v.x) * (w.x - v.x) + (w.z - v.z) * (w.z - v.z)), atras = sqrt((w.x - cx) * (w.x - cx) + (w.z - cz) * (w.z - cz));
      f[41] = lejos > distancia ? 0 : .60 * ((lejos - .5) / 5).clamp(.35, 1.0) * ((atras - 2.5) / 3).clamp(0.0, 1.0);
      if (f[41] > .02) _carro(4, 4, a, w, sombraModelo, rap, noche, ll);
    }

    // --- Obstáculos de la pista y lo que salió volando. ---
    final t = yoA.s ~/ (pasosTrozo * paso);
    for (final s in _sueltas) {
      s
        ..vy -= 14 * dt
        ..x += s.vx * dt
        ..y += s.vy * dt
        ..z += s.vz * dt
        ..giro += 7 * dt
        ..cabeceo += dt * 3
        ..vida -= dt;
      if (s.cosa == Cosa.goma) {
        // Rebota y rueda por el suelo hasta quedarse quieta.
        final (sg, dg) = pista.ubicar(s.x, s.z, yoA.s);
        final piso = pista.altura(sg, dg) + .04;
        if (s.y < piso) {
          s
            ..y = piso
            ..vy = s.vy < -1.5 ? -s.vy * .42 : 0
            ..vx *= .80
            ..vz *= .80
            ..giro -= 7 * dt * (1 - min(1, (s.vx.abs() + s.vz.abs()) / 6))
            ..cabeceo -= dt * 3 * (1 - min(1, (s.vx.abs() + s.vz.abs()) / 6));
        }
      }
      c.suelta(s.cosa, s.x, s.y, s.z, s.giro, 1, sin(s.cabeceo * 3), 1);
    }
    _sueltas.removeWhere((s) => s.vida < 0 || _sueltas.length > 14);
    for (var k = max(0, t - 1); k <= t + 6; k++) {
      for (final o in pista.obstaculos(k)) {
        if (o.tipo.fijo || yoA.tumbados.contains(o.id)) continue;
        c.suelta(_figura(o.tipo), o.x, o.y - .05, o.z, o.giro, o.escala, 0, switch (Bioma.values[pista.bioma[pista.muestra(k * 48.0)]]) { Bioma.desierto => 1.35, Bioma.nieve => Mundo.nevado + 1, _ => 1 });
      }
    }

    // --- Las huellas primero: el polvo va encima. ---
    for (final h in _huellas) {
      if (h.vida <= 0) continue;
      h.vida -= dt;
      c.particula(h.x, h.y, h.z, h.largo, h.cuesta, h.tono, 0, h.fuerza * min(1, h.vida / 3), 6, h.rumbo);
    }

    // --- Partículas y rayos de luz. ---
    final os = 1 - .72 * techo;
    // Los bancos de niebla: nubes bajas quietas en su sitio, que se atraviesan. Solo donde hay bruma, y con buena calidad.
    final aqui = Bioma.values[pista.bioma[pista.muestra(yoA.s)]];
    final bruma = ((f[36] * .9 + ll * .40 + (aqui == Bioma.rio ? .34 : aqui == Bioma.nieve || aqui == Bioma.bosque ? .22 : aqui == Bioma.montana ? .16 : 0)) * (1 - techo)).clamp(0.0, 1.0);
    if (calidad > 0 && bruma > .05) {
      final van = calidad > 1 ? 9 : 5, cada = calidad > 1 ? 15.0 : 26.0, desde = yoA.s ~/ cada;
      for (var k = van; k >= 1; k--) {
        final n = desde + k, h = Mundo.ruido(n * 7.31, 3.7), g = Mundo.ruido(n * 3.17, 91.3), s = (n + h * .8) * cada;
        if (s > pista.largo - 4 || pista.en(pista.techo, s) > .1) continue;
        final (nx, ny, nz) = pista.lugar(s, (g < .5 ? -1 : 1) * (2 + h * 11));
        // Entra y sale poco a poco por los dos extremos, para que ninguna aparezca de golpe.
        final lejos = (s - yoA.s) / (van * cada), da = (min(1, (1.05 - lejos) * 4) * min(1, max(0, lejos) * 6)).clamp(0.0, 1.0);
        c.particula(nx + sin(hora * .11 + n) * 1.5, ny - .6, nz, 3.4 + g * 3.2, am[9], am[10], am[11], .30 * bruma * da, .40, n * 1.7);
      }
    }
    for (final q in _nubes.followedBy(_polvo)) {
      if (q.vida <= 0) continue;
      q.vida -= dt;
      final humo = q.clase < .5, nube = q.clase == .1, fr = max(0.0, 1 - dt * (humo ? 1.6 : .3));
      // Al principio se abre de golpe y después casi nada, y el viento se lo va llevando.
      if (humo) {
        q.crece *= max(0.0, 1 - dt * .9);
        q.x += .5 * dt;
      }
      q
        ..vx *= fr
        ..vz *= fr
        ..vy -= q.cae * dt
        ..x += q.vx * dt
        ..y += q.vy * dt
        ..z += q.vz * dt
        ..tam += q.crece * dt;
      final k = (q.vida / q.total).clamp(0.0, 1.0);
      final o = q.clase < 2 ? os : 1.0;
      c.particula(q.x, q.y, q.z, max(.01, q.tam), q.r * o, q.g * o, q.b * o, q.a * (nube ? min(1, (1 - k) * 32) * min(1, k * 1.9) : humo ? min(1, (1 - k) * 8) * k : min(1, k * 3)), q.clase, q.giro);
    }
    if (pista.etapa.amanece && !light && noche < .5) {
      // Con el sol bajo se ve lo que flota en el aire: polen y hojitas que brillan. Van en una caja alrededor de la cámara.
      final da = (1 - noche * 2) * .62;
      for (var k = 0; k < 14 * (calidad + 1); k++) {
        final a = Mundo.ruido(k * 3.7, 1.3) * 26, b = Mundo.ruido(k * 5.1, 7.9) * 5, e = Mundo.ruido(k * 2.3, 4.1) * 26;
        final px = cx + sin(gc) * 13 + (a + hora * .8 + sin(hora * .7 + k) * .6 - cx) % 26 - 13, pz = cz - cos(gc) * 13 + (e + sin(hora * .5 + k * 2) * .8 - cz) % 26 - 13;
        final py = _altoCam + .4 + (b - hora * (.12 + k % 5 * .05)) % 4.6;
        c.particula(px, py, pz, .035 + k % 4 * .014, 1, .80, .42, da * (.55 + .45 * sin(hora * 2.4 + k * 1.7)), 4, 0);
      }
    }
    if (noche > .05) {
      // De noche se ven brillar las luces de todos.
      for (final (i, a) in autos.indexed) {
        if (solo && i != yo) continue;
        final v = _vista[i], sr = sin(v.rumbo), cr = cos(v.rumbo), y = v.y + .66;
        for (final l in const [-.62, .62]) {
          if (a.dano[0] < 2 || (a.dano[0] < 3 && l < 0)) c.particula(v.x + sr * 2.2 + cr * l, y, v.z - cr * 2.2 + sr * l, .55, 1, .93, .78, .75 * noche, 4, 0);
          // Los stops ahumados no alumban si no frena.
          if (colores[i].modelo == Modelo.bmw) {
            if (a.frenando && (a.dano[1] < 2 || (a.dano[1] < 3 && l < 0))) c.particula(v.x - sr * 2.2 + cr * l, v.y + .90, v.z + cr * 2.2 + sr * l, .28, 1, .03, .02, .5 * noche, 4, 0);
            continue;
          }
          if (a.dano[1] < 2 || (a.dano[1] < 3 && l < 0)) c.particula(v.x - sr * 2.2 + cr * l, y + .1, v.z + cr * 2.2 + sr * l, a.frenando ? .48 : .30, 1, .05, .03, (a.frenando ? .8 : .45) * noche, 4, 0);
        }
      }
    }
    // El resplandor de las luces de policía, solo del lado que destella: siempre, también en el modo light.
    for (final (i, a) in autos.indexed) {
      if (solo && i != yo || colores[i].modelo != Modelo.bmw) continue;
      final v = _vista[i], sr = sin(v.rumbo), cr = cos(v.rumbo);
      for (final rojo in const [true, false]) {
        if (!patrulla(hora, rojo: rojo)) continue;
        final l = rojo ? -.23 : .23;
        c.particula(v.x - sr * .10 + cr * l, v.y + a.sube + 1.46, v.z + cr * .10 + sr * l, .50, rojo ? 1 : .08, rojo ? .06 : .22, rojo ? .04 : 1, .42 + .38 * noche, 4, 0);
      }
    }
    // El resplandor de las luces: al frenar y con el turbo.
    for (final (i, a) in autos.indexed) {
      if (light || !a.frenando && a.turbo <= 0) continue;
      final v = _vista[i], sr = sin(v.rumbo), cr = cos(v.rumbo);
      if (a.frenando && noche < .5) {
        // Los del BMW van más arriba y son una línea: alumban poco, sin teñir la cola.
        final fino = colores[i].modelo == Modelo.bmw;
        for (final l in const [-.62, .62]) {
          if (a.dano[1] < 2 || (a.dano[1] < 3 && l < 0)) c.particula(v.x - sr * 2.2 + cr * l, v.y + (fino ? .90 : .76), v.z + cr * 2.2 + sr * l, fino ? .24 : .46, 1, fino ? .03 : .07, fino ? .02 : .04, fino ? .28 : .55, 4, 0);
        }
      }
      if (a.turbo <= 0) continue;
      // La llamarada de cada escape, su brillo, y el resplandor que envuelve la cola.
      final k = min(1.0, a.turbo * 2), late = .82 + _azar.nextDouble() * .36;
      for (final l in const [-.44, .44]) {
        final x = v.x - sr * 2.17 + cr * l, z = v.z + cr * 2.17 + sr * l;
        c.particula(x, v.y + .31, z, 1.65 * k * late, 1, 1, 1, .95, 5, v.rumbo);
        c.particula(x, v.y + .31, z, .48 * late, 1, .58, .14, .85 * k, 4, 0);
      }
      c.particula(v.x - sr * 2.5, v.y + .62, v.z + cr * 2.5, 1.35 * late, 1, .40, .07, .30 * k, 4, 0);
    }
    for (final (i, _) in autos.indexed) {
      if (_fogonazo[i] <= 0) continue;
      _fogonazo[i] -= dt;
      final v = _vista[i], sr = sin(v.rumbo), cr = cos(v.rumbo), k = .7 + _azar.nextDouble() * .5;
      for (final l in const [-.44, .44]) {
        final x = v.x - sr * 2.17 + cr * l, z = v.z + cr * 2.17 + sr * l;
        c.particula(x, v.y + .31, z, .85 * k, 1, 1, 1, .95, 5, v.rumbo);
        c.particula(x, v.y + .31, z, .55 * k, 1, .62, .20, .9, 4, 0);
      }
    }
    final luz = am[16] * (1 - ll) * (1 - noche);
    if (luz > .05 && calidad > 0) {
      for (var k = t; k <= t + 4; k++) {
        for (final (x, y, z) in _rayos[k] ?? const <P3>[]) {
          c.particula(x, y, z, 1.9, 1, 1, 1, .075 * luz, 3, 0);
        }
      }
    }
    c.cerrar();
    motor.cuadro(c);
  }
}
