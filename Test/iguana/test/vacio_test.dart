// El Vacío: caminando no se cae nadie, los golpes y el clinch empujan, y el que se sale pierde.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/calle.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

Combate _pelea({bool vacio = true, Objetos? objetos, bool remoto = false, bool anfitrion = true, bool trio = false, int semilla = 1}) =>
    Combate(mio: peleadores[anfitrion ? 0 : 1], suyo: peleadores[anfitrion ? 1 : 0], mas: [if (trio) peleadores[2]], vacio: vacio, correr: true, remoto: remoto, anfitrion: anfitrion, objetos: objetos, semilla: semilla)..cambiarFase(Fase.pelea, 1, 90);

void _corre(Combate c, double s, [void Function()? orden]) {
  for (var t = 0.0; t < s - 1e-6; t += 1 / 60) {
    orden?.call();
    c.paso(1 / 60);
  }
}

double _r(Boxeador b) => sqrt(b.x * b.x + b.z * b.z);

/// Uno frente al otro sobre el eje x: el jugador en [a] y el rival en [b].
Combate _en(double a, double b, {Objetos? objetos}) {
  final c = _pelea(objetos: objetos);
  c.yo
    ..x = a
    ..z = 0;
  c.rival
    ..x = b
    ..z = 0;
  _corre(c, .5);
  return c;
}

/// El jugador tiene agarrado al rival, y los dos empujan o no.
Combate _clinch({double a = 0, double b = .8, required bool yo, required bool rival}) {
  final c = _en(a, b);
  expect(c.clinchar(c.yo), isTrue);
  _corre(c, .4);
  expect(c.yo.agarra, isTrue);
  c.yo.quiereClinch = yo;
  c.rival.quiereClinch = rival;
  return c;
}

class _Canal implements CanalBoxeo {
  final _llega = StreamController<Mensaje>.broadcast(sync: true);
  late _Canal otro;
  final _viaje = <(double, Mensaje)>[];
  double ahora = 0;
  void _manda(Mensaje m) => _viaje.add((ahora + .1, m));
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
  test('el disco pintado llega hasta donde se puede pisar', () => expect(radioDisco, greaterThanOrEqualTo(radioVacio)));

  test('caminando nadie se cae, vaya para donde vaya', () {
    for (var i = 0; i < 12; i++) {
      final a = i * pi / 6, c = _pelea();
      _corre(c, 5, () {
        c
          ..mover(c.yo, 0, 0)
          ..yo.vx = 2 * sin(a)
          ..yo.vz = 2 * cos(a);
      });
      expect(_r(c.yo), inInclusiveRange(2.5, radioPie + .02));
      expect(c.yo.enPie, isTrue);
    }
  });

  test('las cajas y lo que traen caen dentro del disco', () {
    for (var s = 0; s < 40; s++) {
      final m = Objetos(s), c = _pelea(objetos: m);
      for (final o in m.lista.where((o) => o.caja)) {
        expect(sqrt(o.x * o.x + o.z * o.z), lessThan(2.46));
        for (final (k, _) in o.dentro.indexed) {
          final (x, z) = m.riega(o, k, o.x, o.z);
          expect(sqrt(x * x + z * z), lessThan(2.41));
        }
      }
      expect(c.vacio, isTrue);
    }
  });

  test('un golpe al borde lo deja tambaleando, y el segundo lo saca: pierde aunque esté entero', () {
    final c = _en(2.15, 2.9);
    c.lanzar(c.yo, Golpe.recto);
    _corre(c, .33);
    expect(_r(c.rival), greaterThan(radioPie));
    expect(c.rival.enPie, isTrue);
    expect(c.rival.tambalea, greaterThan(0));
    // Si no lo rematan, vuelve a entrar.
    _corre(c, 1);
    expect(_r(c.rival), closeTo(radioPie, .02));
    c.yo.x = 2.1;
    c.lanzar(c.yo, Golpe.recto);
    c.lanzar(c.yo, Golpe.ganchoIzq);
    final vistos = <String>[];
    _corre(c, 6, () {
      vistos.addAll(c.sucesos.map((s) => s.tipo));
      c.sucesos.clear();
      if (c.yo.golpe == null && c.rival.enPie) c.lanzar(c.yo, Golpe.frontal);
    });
    expect(vistos, contains('vacio'));
    expect((c.fase, c.resultado, c.motivo), (Fase.fin, Final.gana, 'Cayó al vacío'));
    expect(c.rival.alto, lessThan(-10));
    expect(c.rival.cabeza, greaterThan(80));
    expect(c.yo.enPie, isTrue);
  });

  test('lejos del borde ningún golpe saca a nadie, y tapado empuja mucho menos', () {
    for (final g in Golpe.values.where((g) => !g.letal && !g.conArma && g != Golpe.lanza)) {
      double corre({required bool tapa}) {
        final c = _en(1.4, 2.1);
        c.bloquear(c.rival, tapa);
        final x = _r(c.rival);
        c.lanzar(c.yo, g);
        _corre(c, 1.2);
        expect(c.fase, Fase.pelea, reason: '$g');
        return _r(c.rival) - x;
      }

      expect(corre(tapa: false), greaterThan(corre(tapa: true)), reason: '$g');
    }
  });

  test('quieto en la orilla, la máquina lo saca en segundos', () {
    final tardan = <double>[];
    for (var s = 0; s < 20; s++) {
      final c = _pelea(objetos: Objetos(s), semilla: s), m = Maquina(c);
      c.yo
        ..x = radioPie
        ..z = 0;
      c.rival
        ..x = radioPie - 1
        ..z = 0;
      var t = 0.0;
      for (; t < 60 && !c.yo.cayendo; t += 1 / 60) {
        m.paso(1 / 60);
        c.paso(1 / 60);
        c.sucesos.clear();
      }
      tardan.add(t);
    }
    tardan.sort();
    expect(tardan[10], lessThan(8));
    expect(tardan.last, lessThan(25));
  });

  group('el clinch', () {
    test('solo en este escenario, y ahí no se corre', () {
      final c = _pelea(vacio: false);
      expect(c.clinchar(c.yo), isFalse);
      final d = _pelea()..yo.quiereCorrer = true;
      _corre(d, .5, () => d.mover(d.yo, -1, 0));
      expect(d.yo.corriendo, isFalse);
    });

    test('de lejos no agarra, y hay que esperar para otro', () {
      final c = _en(-1.2, 1.2);
      expect(c.clinchar(c.yo), isTrue);
      _corre(c, .6);
      expect((c.yo.agarra, c.yo.accion), (false, Accion.libre));
      expect(c.clinchar(c.yo), isFalse);
      _corre(c, clinchFallado);
      expect(c.clinchar(c.yo), isTrue);
    });

    test('si el otro no se defiende se lo lleva, y si no hace nada en todo el clinch lo saca', () {
      final c = _clinch(yo: true, rival: false), x = c.rival.x, e = c.yo.energia;
      _corre(c, 5);
      expect(c.rival.x - x, inInclusiveRange(1.0, 2.4));
      expect(e - c.yo.energia, inInclusiveRange(6, 16), reason: 'empujar cansa un poco');
      expect(c.rival.enPie, isTrue);
      _corre(c, durClinch - 5);
      expect(c.rival.cayendo, isTrue, reason: 'los diez segundos sin defenderse sí alcanzan');
    });

    test('si los dos empujan iguales, quien agarró gana un poco; el más entero se nota, sin exagerar', () {
      final c = _clinch(yo: true, rival: true), x = c.rival.x;
      _corre(c, 3);
      expect(c.rival.x - x, inInclusiveRange(.1, .5));
      final d = _clinch(yo: true, rival: true), y = d.rival.x;
      _corre(d, 3, () {
        d.rival
          ..energia = 20
          ..cabeza = 40
          ..cuerpo = 40;
      });
      expect(d.rival.x - y, inInclusiveRange(.9, 2));
      // Al revés también: el agarrado puede sacar al que lo agarró.
      final f = _clinch(yo: false, rival: true), z = f.yo.x;
      _corre(f, 6);
      expect(f.yo.x - z, lessThan(-.9));
    });

    test('al borde es peligroso aunque se defienda: con la vuelta sola ya no se salva siempre', () {
      // El de afuera, con menos aire, empuja y gira; el otro empuja.
      final c = _clinch(a: 1.75, b: 2.55, yo: true, rival: true);
      c.rival.energia = 45;
      _corre(c, durClinch, () => c.mover(c.rival, 0, 1));
      expect(c.rival.cayendo, isTrue);
      // Entero contra uno cansado, el de afuera se salva.
      final d = _clinch(a: 1.75, b: 2.55, yo: true, rival: true);
      d.yo
        ..energia = 45
        ..cabeza = 50;
      _corre(d, durClinch, () => d.mover(d.rival, 0, 1));
      expect(d.rival.enPie, isTrue);
    });

    test('el tamaño no cuenta', () {
      final c = Combate(mio: peleadores[0], suyo: peleadores[1], vacio: true);
      c.yo.empuja = c.rival.empuja = true;
      expect(c.fuerzaClinch(c.yo), c.fuerzaClinch(c.rival));
    });

    test('con la palanca le da la vuelta y queda el otro al borde', () {
      final c = _clinch(a: 1.5, b: 2.3, yo: false, rival: true);
      expect(_r(c.rival), greaterThan(_r(c.yo)));
      _corre(c, 2.2, () => c.mover(c.rival, 0, 1));
      expect(_r(c.yo), greaterThan(_r(c.rival)));
    });

    test('al borde lo saca, y el que empuja se queda arriba', () {
      final c = _clinch(a: 1.7, b: 2.5, yo: true, rival: false);
      _corre(c, 6);
      expect((c.resultado, c.motivo), (Final.gana, 'Cayó al vacío'));
      expect(c.yo.enPie, isTrue);
      expect(_r(c.yo), lessThan(radioVacio));
    });

    test('sin defenderse en la orilla se cae, agarre quien agarre y sea quien sea', () {
      for (final yoEmpujo in [true, false]) {
        for (final agarraElDeAdentro in [true, false]) {
          final c = yoEmpujo ? _en(2.0, 2.8) : _en(2.8, 2.0), dentro = yoEmpujo ? c.yo : c.rival, fuera = yoEmpujo ? c.rival : c.yo;
          expect(c.clinchar(agarraElDeAdentro ? dentro : fuera), isTrue);
          dentro.quiereClinch = true;
          _corre(c, 5.5);
          expect(fuera.cayendo, isTrue, reason: 'empuja el jugador: $yoEmpujo, agarra el de adentro: $agarraElDeAdentro');
          expect(dentro.enPie, isTrue);
        }
      }
    });

    test('si ninguno empuja se sueltan, y un golpe corta al que viene a agarrar', () {
      final c = _clinch(yo: false, rival: false);
      _corre(c, sueltaClinch + .4);
      expect(c.yo.agarra, isFalse);
      final d = _en(-.6, .6);
      d.lanzar(d.rival, Golpe.jab);
      _corre(d, .06);
      d.clinchar(d.yo);
      _corre(d, .35);
      expect(d.yo.agarra, isFalse);
      expect(d.yo.cabeza, lessThan(100));
    });
  });

  test('derribado con el cuerpo afuera se cae: ni conteo, ni quedarse en el aire', () {
    // (dónde está, hacia dónde mira: hacia adentro cae de espaldas al vacío, y hacia afuera, sobre el piso; noqueado de una vez.)
    for (final (x, adentro, seco, cae) in [(2.8, true, false, true), (2.8, true, true, true), (2.5, true, false, true), (2.8, false, false, false), (2.8, false, true, false), (1.2, true, false, false)]) {
      final c = _en(x - .7, x), que = '$x $adentro $seco', vistos = <String>[];
      c.rival
        ..giro = adentro ? -pi / 2 : pi / 2
        ..habilidad = Habilidad.resurreccion
        ..habilidadLista = true;
      if (seco) c.rival.caidasAsalto = 2;
      c.derribar(c.rival);
      expect(c.rival.accion, seco ? Accion.ko : Accion.caido, reason: que);
      _corre(c, 2, () {
        if (!adentro) c.rival.giro = pi / 2;
        vistos.addAll(c.sucesos.map((s) => s.tipo));
        c.sucesos.clear();
      });
      expect(vistos.contains('vacio'), cae, reason: que);
      if (cae) {
        expect(vistos, isNot(contains('conteo')), reason: que);
        expect(c.rival.alto, lessThan(-3), reason: que);
        _corre(c, 2);
        expect((c.fase, c.resultado, c.motivo), (Fase.fin, Final.gana, 'Cayó al vacío'), reason: que);
      } else {
        expect(c.rival.alto, 0, reason: que);
        expect((c.fase, vistos.contains('conteo')), seco ? (Fase.fin, false) : (Fase.pelea, true), reason: que);
      }
    }
  });

  test('en la de tres, el que se cae queda fuera y los otros siguen', () {
    final c = _pelea(trio: true);
    c.caerAlVacio(c.otros[0]);
    _corre(c, 3);
    expect((c.otros[0].fuera, c.otros[0].lugar, c.fase), (true, 3, Fase.pelea));
    expect(c.peleando, isTrue);
    // En el descanso no revive.
    c.cambiarFase(Fase.descanso, 1, 9);
    _corre(c, 1);
    expect(c.otros[0].alto, lessThan(-10));
    c.cambiarFase(Fase.pelea, 2, 90);
    c.caerAlVacio(c.otros[1]);
    _corre(c, 3);
    expect((c.resultado, c.motivo, c.yo.lugar), (Final.gana, 'Cayó al vacío', 1));
  });

  test('en línea: se agarran, empujan y se cae, y los dos teléfonos lo ven igual', () async {
    final a = _pelea(remoto: true), b = _pelea(remoto: true, anfitrion: false), ca = _Canal(), cb = _Canal();
    ca.otro = cb;
    cb.otro = ca;
    final ea = Enlace(a, ca), eb = Enlace(b, cb), vistos = <String>[];
    var separados = 0.0;
    void corre(double s) {
      for (var t = 0.0; t < s; t += 1 / 60) {
        for (final (c, e) in [(a, ea), (b, eb)]) {
          c.paso(1 / 60);
          e.cuadro(1 / 60);
        }
        if (a.yo.agarra && b.rival.agarra && b.yo.enPie) separados = max(separados, sqrt(pow(a.yo.x - b.yo.x, 2) + pow(a.yo.z - b.yo.z, 2)));
        vistos.addAll(a.sucesos.map((x) => x.tipo));
        a.sucesos.clear();
        b.sucesos.clear();
        ca.pasar(1 / 60);
        cb.pasar(1 / 60);
      }
    }

    a.yo
      ..x = 1.4
      ..z = 0;
    b.yo
      ..x = 2.1
      ..z = 0;
    corre(1);
    expect(a.clinchar(a.yo), isTrue);
    a.yo.quiereClinch = true;
    corre(1);
    expect(b.agarradoPor(b.yo), isNotNull);
    corre(9);
    expect(separados, lessThan(1.1));
    expect((a.resultado, b.resultado), (Final.gana, Final.pierde));
    expect((a.motivo, b.motivo), ('Cayó al vacío', 'Cayó al vacío'));
    expect(vistos, containsAllInOrder(['agarra', 'vacio', 'fin']));
    expect(a.rival.alto, lessThan(-10));
    await ea.cerrar();
    await eb.cerrar();
  });

  test('la máquina: se usa el clinch, alguien se cae, pero no enseguida', () {
    var agarran = 0, caen = 0, pronto = 0;
    final duran = <double>[];
    for (var s = 0; s < 24; s++) {
      final c = _pelea(objetos: Objetos(s), semilla: s + 1), m = [Maquina(c, nivel: .6), Maquina(c, nivel: .6, quien: c.yo)];
      var t = 0.0;
      for (; t < 600 && c.fase != Fase.fin; t += 1 / 60) {
        for (final x in m) {
          x.paso(1 / 60);
        }
        c.paso(1 / 60);
        agarran += c.sucesos.where((x) => x.tipo == 'agarra').length;
        c.sucesos.clear();
      }
      duran.add(t);
      if (c.motivo == 'Cayó al vacío') caen++;
      if (t < 25) pronto++;
    }
    duran.sort();
    // ignore: avoid_print
    print('24 peleas: $agarran clinch, $caen acaban en caída, $pronto antes de 25 s; duran ${duran.first.round()} / ${duran[12].round()} / ${duran.last.round()} s');
    expect(agarran, greaterThan(24));
    expect(caen, greaterThan(6));
    expect(pronto, lessThan(5));
  });
}
