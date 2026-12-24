// La jaula: se pelea dentro de ocho lados, se trepa la malla, cansa, y quien se cae se lastima.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/calle.dart' show altoMallaJaula, lejosMallaJaula;
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

Combate _pelea({bool jaula = true, Objetos? objetos, bool remoto = false, bool anfitrion = true, int semilla = 1}) =>
    Combate(mio: peleadores[anfitrion ? 0 : 1], suyo: peleadores[anfitrion ? 1 : 0], jaula: jaula, correr: true, remoto: remoto, anfitrion: anfitrion, objetos: objetos, semilla: semilla)..cambiarFase(Fase.pelea, 1, 90);

void _corre(Combate c, double s, [void Function()? orden]) {
  for (var t = 0.0; t < s - 1e-6; t += 1 / 60) {
    orden?.call();
    c.paso(1 / 60);
  }
}

/// El jugador pegado a la malla del lado +z, y el rival a [lejos] m.
Combate _pegado({double lejos = 1.5, Objetos? objetos}) {
  final c = _pelea(objetos: objetos);
  c.yo
    ..x = 0
    ..z = ladoJaula;
  c.rival
    ..x = 0
    ..z = ladoJaula - lejos;
  c.paso(1 / 60);
  return c;
}

/// Trepado hasta arriba.
Combate _arriba({double lejos = 1.5, Objetos? objetos}) {
  final c = _pegado(lejos: lejos, objetos: objetos);
  expect(c.trepar(c.yo), isTrue);
  _corre(c, 2, () => c.mover(c.yo, 1, 0));
  expect(c.yo.alto, closeTo(topeMalla, .01));
  c.sucesos.clear();
  return c;
}

class _Canal implements CanalBoxeo {
  final _llega = StreamController<Mensaje>.broadcast(sync: true);
  late _Canal otro;
  final _viaje = <(double, Mensaje)>[];
  double ahora = 0, retardo = .1;
  void _manda(Mensaje m) => _viaje.add((ahora + retardo, m));
  void pasar(double dt) {
    ahora += dt;
    while (_viaje.isNotEmpty && _viaje.first.$1 <= ahora) {
      otro._llega.add(_viaje.removeAt(0).$2);
    }
  }

  @override
  Stream<Mensaje> get mensajes => _llega.stream;
  @override
  int? get hora => null;
  @override
  void estado(List<int> d) => _manda(MensajeEstado(d));
  @override
  void golpe(List<int> d) => _manda(MensajeGolpe(d));
  @override
  void resultado(List<int> d) => _manda(MensajeResultado(d));
  @override
  Future<void> salir() async {}
}

void main() {
  test('el dibujo y las reglas hablan de la misma malla', () {
    expect((altoMallaJaula, lejosMallaJaula), (altoMalla, mallaJaula));
  });

  test('nadie se sale de los ocho lados, camine para donde camine', () {
    final c = _pelea();
    c.rival
      ..x = 0
      ..z = 0;
    for (var i = 0; i < 24; i++) {
      final a = i * pi / 12;
      c.yo.x = c.yo.z = 1;
      for (var t = 0; t < 240; t++) {
        c
          ..mover(c.yo, 0, 0)
          ..yo.vx = 3 * sin(a)
          ..yo.vz = 3 * cos(a)
          ..paso(1 / 60);
        final p = c.paredDe(c.yo.x, c.yo.z);
        expect(c.yo.x * sin(p) + c.yo.z * cos(p), lessThanOrEqualTo(ladoJaula + 1e-6));
      }
      final p = c.paredDe(c.yo.x, c.yo.z);
      expect(c.yo.x * sin(p) + c.yo.z * cos(p), greaterThan(ladoJaula - .3), reason: 'llega al borde ($i)');
    }
  });

  group('trepar', () {
    test('solo en la jaula, pegado a la malla, con aire, las manos vacías y sin cajas al alcance', () {
      final c = _pegado();
      expect(c.puedeTrepar(c.yo), isTrue);
      expect(c.puedeTrepar(c.rival), isFalse, reason: 'lejos de la malla');
      c.yo.energia = energiaTrepar - 1;
      expect(c.puedeTrepar(c.yo), isFalse);
      c.yo.energia = 100;
      c.yo.lleva = Objeto(900, Arma.bate);
      expect(c.puedeTrepar(c.yo), isFalse);

      final otra = _pelea(jaula: false);
      otra.yo.z = medioRing;
      otra.rival.z = 1;
      expect(otra.puedeTrepar(otra.yo), isFalse);

      final m = Objetos(3)..lista.clear();
      final d = _pegado(objetos: m);
      expect(d.puedeTrepar(d.yo), isTrue);
      m.lista.add(Objeto(901, null, x: .3, z: 2.4)..sitio = Sitio.piso);
      expect((d.puedeTrepar(d.yo), d.puedeAgarrar(d.yo)), (false, true), reason: 'con una caja cerca, se agarra');
    });

    test('sube hasta lo más alto y da toda la vuelta a la jaula sin despegarse', () {
      final c = _arriba();
      final lados = <double>{};
      _corre(c, 24, () {
        c
          ..yo.energia = 100
          ..mover(c.yo, 0, 1);
        final a = c.paredDe(c.yo.x, c.yo.z);
        lados.add((a * 4 / pi).roundToDouble() % 8);
        expect(c.yo.x * sin(a) + c.yo.z * cos(a), closeTo(2.94, .06));
        expect(c.yo.trepado, isTrue);
      });
      expect(lados.length, 8);
      // Y baja con la palanca hasta el piso.
      _corre(c, 3, () => c.mover(c.yo, -1, 0));
      expect((c.yo.accion, c.yo.alto), (Accion.libre, 0.0));
    });

    test('cansa poco a poco; sin energía se cae y pierde 15', () {
      final c = _arriba(lejos: 2.5);
      c.yo.energia = 100;
      final antes = c.yo.cuerpo;
      var s = 0.0;
      while (c.yo.trepado && s < 45) {
        c.paso(1 / 60);
        s += 1 / 60;
      }
      expect(s, inInclusiveRange(26, 40), reason: 'quieto, con todo el aire');
      expect(c.yo.accion, Accion.tumbado);
      expect(c.sucesos.map((x) => x.tipo), contains('resbala'));
      expect(c.yo.cuerpo, antes, reason: 'duele al llegar, no antes');
      _corre(c, 1);
      expect(c.yo.alto, 0);
      expect(antes - c.yo.cuerpo, closeTo(danoCaida, .01));
      expect(c.yo.caidas, 0, reason: 'no cuenta como caída');
      _corre(c, 1);
      expect(c.yo.enPie, isTrue);
      expect(c.yo.energia, greaterThan(15));
      expect(c.yo.agotado, 0);
    });

    test('si la caída le quita lo último, hay conteo', () {
      final c = _arriba(lejos: 2.5);
      c.yo
        ..cuerpo = 8
        ..energia = .1;
      _corre(c, 1);
      expect((c.yo.accion, c.yo.caidas), (Accion.caido, 1));
    });

    test('arriba no le llegan los puños ni las patadas; abajo sí, y lo tumban', () {
      for (final g in [Golpe.recto, Golpe.salto]) {
        final c = _arriba(lejos: .75);
        final antes = (c.yo.cabeza, c.yo.cuerpo);
        c.lanzar(c.rival, g);
        _corre(c, .8);
        expect((c.yo.cabeza, c.yo.cuerpo), antes);
        expect(c.yo.trepado, isTrue);
      }
      final c = _pegado(lejos: .75);
      c.trepar(c.yo);
      c.lanzar(c.rival, Golpe.jab);
      _corre(c, .3);
      expect(c.yo.trepado, isFalse);
      expect(c.yo.cabeza, lessThan(100));
      _corre(c, 1);
      expect(100 - c.yo.cuerpo, closeTo(danoTumbado, .01));
    });

    test('una caja o un arma lanzada sí le llega y lo tumba', () {
      final m = Objetos(3)..lista.clear();
      final c = _arriba(objetos: m);
      final o = Objeto(902, null)..sitio = Sitio.mano;
      m.lista.add(o);
      c.rival.lleva = o;
      expect(c.lanzarObjeto(c.rival), isTrue);
      _corre(c, 1.6);
      expect(c.yo.trepado, isFalse);
      expect(c.yo.cabeza, lessThan(100));
    });

    test('arriba, una granada en el piso no lo alcanza', () {
      final m = Objetos(3)..lista.clear();
      final c = _arriba(objetos: m);
      m.lista.add(Objeto(903, Arma.granada, x: 0, z: 2.7)
        ..sitio = Sitio.viva
        ..t = 0);
      expect(c.amenaza(c.yo), isNull);
      _corre(c, mechaGranada + .2);
      expect((c.yo.cabeza, c.yo.cuerpo, c.yo.trepado), (100.0, 100.0, true));
    });

    test('se suelta sin lastimarse, y desde arriba cualquier golpe es saltarle encima', () {
      final c = _arriba();
      expect(c.soltarse(c.yo), isTrue);
      _corre(c, 1);
      expect((c.yo.alto, c.yo.cuerpo, c.yo.enPie), (0.0, 100.0, true));

      final d = _arriba(lejos: 2);
      expect(d.lanzar(d.yo, Golpe.jab), isTrue);
      expect(d.yo.golpe, Golpe.salto);
      _corre(d, 1);
      expect(d.yo.alto, 0);
      expect(d.rival.cabeza, lessThan(100), reason: 'le cayó encima');
    });

    test('la campana lo baja', () {
      final c = _arriba();
      c.cambiarFase(Fase.descanso, 1, 9);
      _corre(c, .2);
      expect((c.yo.accion, c.yo.alto, c.yo.cuerpo), (Accion.libre, 0.0, 100.0));
    });
  });

  test('en línea: el otro teléfono lo ve subir, a la misma altura, y caerse', () async {
    final a = _pelea(remoto: true), b = _pelea(remoto: true, anfitrion: false), ca = _Canal(), cb = _Canal();
    ca.otro = cb;
    cb.otro = ca;
    final ea = Enlace(a, ca), eb = Enlace(b, cb), vistos = <String>[];
    void corre(double s, [void Function()? orden]) {
      for (var t = 0.0; t < s; t += 1 / 60) {
        orden?.call();
        for (final (c, e) in [(a, ea), (b, eb)]) {
          c.paso(1 / 60);
          e.cuadro(1 / 60);
        }
        vistos.addAll(b.sucesos.map((x) => x.tipo));
        a.sucesos.clear();
        b.sucesos.clear();
        ca.pasar(1 / 60);
        cb.pasar(1 / 60);
      }
    }

    a.yo
      ..x = 0
      ..z = ladoJaula;
    b.yo
      ..x = 0
      ..z = 1;
    corre(1);
    expect(a.trepar(a.yo), isTrue);
    corre(2.5, () => a.mover(a.yo, 1, .3));
    expect(b.rival.trepado, isTrue);
    expect(b.rival.alto, closeTo(a.yo.alto, .05));
    expect(b.rival.x, closeTo(a.yo.x, .15));
    // Los puños de abajo no le llegan, y los dos teléfonos lo saben.
    b.lanzar(b.yo, Golpe.recto);
    corre(1);
    expect((a.yo.cabeza, a.yo.trepado), (100.0, true));
    a.yo.energia = .1;
    corre(1);
    expect((b.rival.alto, b.rival.accion), (0.0, Accion.tumbado));
    expect(b.rival.cuerpo, closeTo(85, .2));
    corre(1.5);
    expect(b.rival.enPie, isTrue);
    expect(vistos, containsAllInOrder(['trepa', 'resbala', 'azota']));
    expect(vistos, isNot(contains('onda')));
    await ea.cerrar();
    await eb.cerrar();
  });

  test('la máquina pelea en la jaula: a veces trepa, baja sola y no se queda pegada', () {
    var trepa = 0, sinAire = 0, salta = 0;
    var arriba = 0.0, total = 0.0;
    for (var s = 0; s < 12; s++) {
      final c = _pelea(objetos: Objetos(s), semilla: s + 1), m = [Maquina(c, nivel: .6), Maquina(c, nivel: .6, quien: c.yo)];
      var antes = [Accion.libre, Accion.libre];
      for (var t = 0.0; t < 240 && c.fase != Fase.fin; t += 1 / 60) {
        for (final x in m) {
          x.paso(1 / 60);
        }
        c.paso(1 / 60);
        for (final x in c.sucesos) {
          if (x.tipo == 'trepa') trepa++;
          if (x.tipo == 'resbala' && x.quien!.energia <= 0) sinAire++;
        }
        for (final (i, b) in c.todos.indexed) {
          if (antes[i] == Accion.trepado && b.golpe == Golpe.salto) salta++;
          if (b.trepado) arriba += 1 / 60;
        }
        antes = [for (final b in c.todos) b.accion];
        total += 1 / 60;
        c.sucesos.clear();
      }
    }
    // ignore: avoid_print
    print('trepan $trepa veces en ${total.round()} s; ${(100 * arriba / total).round()} % del tiempo; se quedan sin aire $sinAire; saltan encima $salta');
    expect(trepa, greaterThan(5));
    expect(arriba / total, lessThan(.30));
    expect(sinAire, lessThan(trepa / 2));
  });
}
