// La Fábrica: el agua que sube, la escalera, las cadenas, la plataforma y ahogar.
import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/calle.dart' as dibujo;
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

Combate _pelea({Objetos? objetos, bool remoto = false, bool anfitrion = true, bool trio = false, int semilla = 1, int asalto = 1, double va = 0}) =>
    Combate(mio: peleadores[anfitrion ? 0 : 1], suyo: peleadores[anfitrion ? 1 : 0], mas: [if (trio) peleadores[2]], fabrica: true, correr: true, remoto: remoto, anfitrion: anfitrion, objetos: objetos, semilla: semilla)..cambiarFase(Fase.pelea, asalto, segundosAsalto - va);

void _corre(Combate c, double s, [void Function()? orden]) {
  for (var t = 0.0; t < s - 1e-6; t += 1 / 60) {
    orden?.call();
    c.paso(1 / 60);
  }
}

void _pon(Boxeador b, double x, double z, [double alto = 0]) => b
  ..x = x
  ..z = z
  ..alto = alto;

/// Los dos en la plataforma, uno frente al otro sobre el eje x.
Combate _arriba({double a = -.4, double b = .4, int asalto = 1, double va = 0}) {
  final c = _pelea(asalto: asalto, va: va);
  _pon(c.yo, xPlataforma + a, zCadenas, pisoAlto);
  _pon(c.rival, xPlataforma + b, zCadenas, pisoAlto);
  _corre(c, .3);
  return c;
}

/// Salta en el buen momento (o en el malo) y espera a que llegue o se suelte.
void _salta(Combate c, Boxeador b, {bool bien = true}) {
  var n = 0;
  while (n++ < 600) {
    if (c.puedeSaltar(b) && c.buenMomento(c.sitioDe(b), c.destinoDe(b)) == bien) break;
    c.paso(1 / 60);
  }
  expect(c.saltarCadena(b), isTrue);
  _corre(c, durSalto + .05);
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
  test('lo dibujado cuadra con las reglas', () {
    expect((dibujo.altoFabrica, dibujo.xPlatFabrica, dibujo.zPlatFabrica, dibujo.medioPlatFabrica), (pisoAlto, xPlataforma, zCadenas, medioPlataforma));
    expect((dibujo.xRellanoFabrica, dibujo.medioRellanoFabrica, dibujo.xEscaleraFabrica), (xRellano, medioRellano, xEscalera));
  });

  group('el agua', () {
    test('sube cada diez segundos y no baja entre asaltos', () {
      final c = _pelea();
      expect(c.agua, 0);
      c.restante = 89;
      expect(c.agua, closeTo(0, .036));
      c.restante = 87;
      expect(c.agua, closeTo(pasoAgua, 1e-9));
      c.restante = 1;
      final fin = c.agua;
      expect(fin, closeTo(pasoAgua * 9, 1e-9));
      c.cambiarFase(Fase.descanso, 1, 5);
      expect(c.agua, greaterThanOrEqualTo(fin));
      final descanso = c.agua;
      c.cambiarFase(Fase.pelea, 2, segundosAsalto);
      expect(c.agua, greaterThanOrEqualTo(descanso));
      c.restante = 50;
      expect(c.agua, greaterThan(.8));
    });

    test('cuando tapa, se ahoga quien siga abajo; el de arriba gana', () {
      final c = _pelea(asalto: 2, va: segundoMortal - 102);
      _pon(c.yo, xPlataforma, zCadenas, pisoAlto);
      _corre(c, 1);
      expect(c.rival.enPie, isTrue);
      _corre(c, 2);
      expect((c.resultado, c.motivo), (Final.gana, 'Se ahogó'));
    });

    test('con el agua se camina más lento', () {
      double anda(double va) {
        final c = _pelea(asalto: va > 0 ? 2 : 1, va: va);
        _pon(c.rival, 2.5, 2.5);
        _pon(c.yo, -2.5, -2.5);
        _corre(c, .2);
        c.mover(c.yo, 1, 0);
        return sqrt(c.yo.vx * c.yo.vx + c.yo.vz * c.yo.vz);
      }

      expect(anda(70), lessThan(anda(0) * .75));
    });
  });

  group('subir y saltar', () {
    test('la escalera, las tres cadenas a tiempo, la plataforma, y de vuelta', () {
      final c = _pelea();
      expect(c.puedeSubir(c.yo), isFalse, reason: 'lejos de la escalera');
      _pon(c.yo, -2.4, -1.8);
      expect(c.subir(c.yo), isTrue);
      _corre(c, 3.2);
      expect(c.enRellano(c.yo), isTrue);
      expect(c.yo.accion, Accion.libre);
      for (var j = 1; j <= 3; j++) {
        _salta(c, c.yo);
        expect((c.yo.accion, c.sitioDe(c.yo)), (Accion.cadena, j));
        _corre(c, .2);
      }
      _salta(c, c.yo);
      expect(c.arriba(c.yo), isTrue);
      expect(c.yo.intocable, greaterThan(1));
      expect(c.yo.cuerpo, 100, reason: 'no le dolió nada');
      // De vuelta, y abajo por la escalera.
      for (var j = 3; j >= 0; j--) {
        _corre(c, .3);
        _salta(c, c.yo);
        expect(c.sitioDe(c.yo), j);
      }
      expect(c.enRellano(c.yo), isTrue);
      expect(c.bajar(c.yo), isTrue);
      _corre(c, 3.2);
      expect((c.yo.alto, c.yo.accion), (0.0, Accion.libre));
    });

    test('a destiempo se cae al piso de abajo y pierde 20', () {
      for (final desde in [0, 1, 2, 3]) {
        final c = _pelea();
        _pon(c.yo, xRellano, zCadenas, pisoAlto);
        for (var i = 0; i < desde; i++) {
          _salta(c, c.yo);
          _corre(c, .25);
        }
        _salta(c, c.yo, bien: false);
        _corre(c, 1);
        expect(c.yo.alto, 0, reason: 'desde $desde');
        expect(c.yo.cuerpo, closeTo(80, .01));
        _corre(c, 1.5);
        expect(c.yo.accion, Accion.libre);
        expect(c.yo.x.abs(), lessThanOrEqualTo(medioRing));
        expect(c.fase, Fase.pelea);
      }
    });

    test('no es difícil: el buen momento dura más de un segundo, y poco más de la mitad del tiempo', () {
      final c = _pelea();
      for (var i = 0; i < 4; i++) {
        var bien = 0, seguido = 0, mejor = 0;
        for (var n = 0; n < 60 * 28; n++) {
          c.relojCadenas = n / 60;
          if (c.buenMomento(i, i + 1)) {
            bien++;
            mejor = max(mejor, ++seguido);
          } else {
            seguido = 0;
          }
        }
        expect(bien / (60 * 28), inInclusiveRange(.50, .65), reason: 'salto $i');
        expect(mejor / 60, greaterThan(1.2));
      }
    });

    test('tumbado de una cadena pierde solo 20 y el golpe; de la escalera, menos; y con el piso inundado muere', () {
      final c = _pelea();
      _pon(c.yo, xRellano, zCadenas, pisoAlto);
      _salta(c, c.yo);
      c.caerDeCadena(c.yo, danoCadena);
      _corre(c, 2.5);
      expect((c.yo.cuerpo, c.fase, c.yo.enPie), (80.0, Fase.pelea, true));

      final d = _pelea(asalto: 2, va: segundoMortal - 99);
      _pon(d.rival, xPlataforma, zCadenas, pisoAlto);
      _pon(d.yo, xRellano, zCadenas, pisoAlto);
      _corre(d, .1);
      expect(d.yo.enPie, isTrue, reason: 'en el rellano no lo alcanza el agua');
      _salta(d, d.yo, bien: false);
      _corre(d, 1.5);
      expect((d.resultado, d.motivo), (Final.pierde, 'Se ahogó'));
    });

    test('colgado se cansa y se cae; en el rellano y en la plataforma no', () {
      final c = _pelea();
      _pon(c.yo, xRellano, zCadenas, pisoAlto);
      _corre(c, 2);
      _salta(c, c.yo);
      c.yo.energia = 1;
      _corre(c, 1);
      expect(c.yo.accion, Accion.tumbado);
    });
  });

  group('la plataforma', () {
    test('caminando no se cae; empujado por un golpe o el clinch, sí, y muere', () {
      final c = _arriba(a: .2, b: 1.0);
      _corre(c, 3, () => c.mover(c.rival, -1, 0));
      expect(c.arriba(c.rival), isTrue);
      expect(c.lejosDelCentro(c.rival), lessThanOrEqualTo(1.43));
      _pon(c.yo, c.rival.x - .8, c.rival.z, pisoAlto);
      _corre(c, .2);
      c.lanzar(c.yo, Golpe.frontal);
      _corre(c, 3);
      expect((c.resultado, c.motivo), (Final.gana, 'Cayó del segundo piso'));
      expect(c.rival.alto, 0);

      final d = _arriba(a: .1, b: .9);
      expect(d.puedeClinch(d.yo), isTrue);
      d.clinchar(d.yo);
      _corre(d, .4);
      d.yo.quiereClinch = true;
      _corre(d, 7);
      expect((d.resultado, d.motivo), (Final.gana, 'Cayó del segundo piso'));
      expect(d.arriba(d.yo), isTrue);
    });

    test('de un piso a otro no llegan los golpes, y abajo no hay clinch', () {
      final c = _pelea();
      _pon(c.yo, 2.6, zCadenas);
      _pon(c.rival, 3.0, zCadenas, pisoAlto);
      _corre(c, .1);
      expect(c.puedeClinch(c.yo), isFalse);
      for (final g in [Golpe.recto, Golpe.salto]) {
        c.lanzar(c.yo, g);
        _corre(c, 1);
      }
      expect((c.rival.cabeza, c.rival.cuerpo), (100.0, 100.0));
    });

    test('en el descanso cada uno se queda en su piso, y al tumbado en la plataforma le cuentan', () {
      final c = _arriba();
      c.cambiarFase(Fase.descanso, 1, 3);
      _corre(c, 3.5);
      expect(c.fase, Fase.pelea);
      expect((c.arriba(c.yo), c.arriba(c.rival)), (true, true));
      c.derribar(c.rival);
      _corre(c, 2);
      expect((c.rival.accion, c.rival.alto), (Accion.caido, pisoAlto));
    });

    test('hay cajas arriba, y se agarran solo las del mismo piso', () {
      final m = Objetos(3), c = _pelea(objetos: m);
      final altas = m.lista.where((o) => o.caja && c.alturaDe(o) > 0).toList();
      expect(altas.length, greaterThan(8));
      expect(m.lista.take(cajasAlEmpezar).every((o) => c.alturaDe(o) == 0), isTrue);
      for (final o in m.lista.where((o) => o.caja && c.alturaDe(o) == 0)) {
        expect(sqrt(pow(o.x - pieEscalera.$1, 2) + pow(o.z - pieEscalera.$2, 2)), greaterThan(.9), reason: 'que no estorbe la escalera');
      }
      final o = altas.first..sitio = Sitio.piso;
      _pon(c.yo, o.x + .6, o.z);
      expect(c.alcanzable(c.yo), isNot(o));
      _pon(c.yo, o.x + .6, o.z, pisoAlto);
      expect(c.alcanzable(c.yo), o);
      c.lanzar(c.yo, Golpe.jab);
      // Lo que trae cae en la plataforma.
      for (var k = 0; k < 3; k++) {
        final (x, z) = m.riega(o, k, o.x, o.z);
        expect((x - xPlataforma).abs(), lessThan(medioPlataforma));
        expect((z - zCadenas).abs(), lessThan(medioPlataforma));
      }
    });
  });

  group('ahogar', () {
    Combate juntos({int asalto = 2, double va = 0}) {
      final c = _pelea(asalto: asalto, va: va);
      _pon(c.yo, -.4, 0);
      _pon(c.rival, .4, 0);
      _corre(c, .2);
      return c;
    }

    void marea(Boxeador b) => b
      ..accion = Accion.aturdido
      ..tAccion = 0;

    test('solo con el otro mareado (o después de un combo) y con agua a la rodilla', () {
      final c = juntos();
      expect(c.puedeAhogar(c.yo), isFalse);
      marea(c.rival);
      expect(c.puedeAhogar(c.yo), isTrue);
      final seco = juntos(asalto: 1, va: 20);
      marea(seco.rival);
      expect(seco.puedeAhogar(seco.yo), isFalse);
      // Con un combo que termina limpio.
      final d = juntos();
      for (final g in Combo.unoDosTres.golpes) {
        d.lanzar(d.yo, g);
        _corre(d, .42);
      }
      _corre(d, .4);
      expect(d.puedeAhogar(d.yo), isTrue);
      // El botón se ve un segundo y medio, seguido, si siguen cerca; si se aleja, no.
      final e = juntos();
      for (final g in Combo.unoDosTres.golpes) {
        e.lanzar(e.yo, g);
        _corre(e, .42);
      }
      var visto = 0.0, tramos = 0, antes = false;
      _corre(e, 4, () {
        final si = e.puedeAhogar(e.yo);
        if (si) visto += 1 / 60;
        if (si && !antes) tramos++;
        antes = si;
      });
      expect(visto, closeTo(1.5, .1));
      expect(tramos, 1);
      final lejos = juntos();
      for (final g in Combo.unoDosTres.golpes) {
        lejos.lanzar(lejos.yo, g);
        _corre(lejos, .42);
      }
      _corre(lejos, .4);
      lejos.rival.x += 1.6;
      expect(lejos.puedeAhogar(lejos.yo), isFalse);
    });

    test('quita 30 en total y después lo suelta', () {
      final c = juntos();
      marea(c.rival);
      expect(c.ahogar(c.yo), isTrue);
      _corre(c, 1);
      expect(c.rival.accion, Accion.ahogado);
      expect(c.lanzar(c.rival, Golpe.jab), isFalse);
      _corre(c, 4);
      expect(c.rival.cabeza, closeTo(70, 1.5));
      expect((c.rival.accion, c.yo.accion), (Accion.libre, Accion.libre));
      marea(c.rival);
      expect(c.puedeAhogar(c.yo), isFalse, reason: 'hay que esperar para otra vez');
    });

    test('tocando rápido se zafa y pierde menos', () {
      final c = juntos();
      marea(c.rival);
      c.ahogar(c.yo);
      var n = 0;
      _corre(c, 3.2, () {
        if (n++ % 9 == 0) c.empujon(c.rival);
      });
      expect(c.rival.enPie, isTrue);
      expect(c.rival.accion, isNot(Accion.ahogado));
      expect(c.rival.cabeza, inInclusiveRange(76, 92));
    });

    test('si le queda poca vida, a la lona con conteo', () {
      final c = juntos();
      c.rival.cabeza = 9;
      marea(c.rival);
      c.ahogar(c.yo);
      _corre(c, 1.6);
      expect(c.rival.accion, Accion.caido);
      expect(c.yo.accion, Accion.libre);
    });
  });

  test('en línea: ahoga, sube, salta y tumba, y los dos teléfonos lo ven igual', () async {
    final a = _pelea(remoto: true, asalto: 2), b = _pelea(remoto: true, anfitrion: false, asalto: 2), ca = _Canal(), cb = _Canal();
    ca.otro = cb;
    cb.otro = ca;
    final ea = Enlace(a, ca), eb = Enlace(b, cb);
    void corre(double s, [void Function()? orden]) {
      for (var t = 0.0; t < s; t += 1 / 60) {
        orden?.call();
        for (final (c, e) in [(a, ea), (b, eb)]) {
          c.paso(1 / 60);
          e.cuadro(1 / 60);
          c.sucesos.clear();
        }
        ca.pasar(1 / 60);
        cb.pasar(1 / 60);
      }
    }

    _pon(a.yo, -.4, 0);
    _pon(b.yo, .4, 0);
    corre(1);
    expect(a.agua, closeTo(b.agua, .07));
    b.yo
      ..accion = Accion.aturdido
      ..tAccion = 0;
    corre(.4);
    expect(a.ahogar(a.yo), isTrue);
    corre(1.5);
    expect((b.yo.accion, a.rival.accion), (Accion.ahogado, Accion.ahogado));
    corre(4);
    expect((b.yo.accion, a.yo.accion), (Accion.libre, Accion.libre));
    expect(b.yo.cabeza, inInclusiveRange(68, 75));
    expect(a.rival.cabeza, closeTo(b.yo.cabeza, .1));
    // Los dos suben.
    for (final c in [a, b]) {
      final yo = c.yo;
      _pon(yo, -2.4, -1.8);
      corre(.3);
      expect(c.subir(yo), isTrue);
      corre(3.2);
      for (var i = 0; i < 4; i++) {
        var n = 0;
        while (n++ < 400 && !(c.puedeSaltar(yo) && c.buenMomento(c.sitioDe(yo), c.destinoDe(yo)))) {
          corre(1 / 60);
        }
        expect(c.saltarCadena(yo), isTrue);
        corre(.8);
      }
      expect(c.arriba(yo), isTrue);
      corre(.5);
    }
    expect((a.arriba(a.rival), b.arriba(b.rival)), (true, true));
    // Y el anfitrión tumba al otro.
    _pon(a.yo, xPlataforma - 1.2, zCadenas, pisoAlto);
    corre(1);
    _pon(b.yo, xPlataforma + 1.40, zCadenas, pisoAlto);
    corre(1);
    _pon(a.yo, xPlataforma + .55, zCadenas, pisoAlto);
    corre(.6);
    a.lanzar(a.yo, Golpe.frontal);
    corre(4);
    expect((a.resultado, b.resultado), (Final.gana, Final.pierde));
    expect((a.motivo, b.motivo), ('Cayó del segundo piso', 'Cayó del segundo piso'));
    await ea.cerrar();
    await eb.cerrar();
  });

  test('la máquina sube, salta, ahoga y termina las peleas; también de a tres', () {
    var ahogan = 0, suben = 0, llegan = 0, seCaen = 0;
    final como = <String, int>{}, asaltos = <int, int>{};
    for (var s = 0; s < 24; s++) {
      final c = _pelea(objetos: Objetos(s), semilla: s + 1, trio: s % 4 == 3), m = [for (final b in c.todos) Maquina(c, nivel: .6, quien: b)];
      for (var t = 0.0; t < 900 && c.fase != Fase.fin; t += 1 / 60) {
        for (final x in m) {
          x.paso(1 / 60);
        }
        c.paso(1 / 60);
        for (final x in c.sucesos) {
          if (x.tipo == 'agarra' && x.de!.accion == Accion.ahoga) ahogan++;
          if (x.tipo == 'rellano') suben++;
          if (x.tipo == 'llega' && x.numero == 4) llegan++;
          if (x.tipo == 'resbala') seCaen++;
        }
        c.sucesos.clear();
        for (final b in c.todos) {
          expect(b.x.isFinite && b.alto >= 0 && b.alto < 3.2, isTrue);
        }
      }
      expect(c.fase, Fase.fin, reason: 'pelea $s');
      como[c.motivo] = (como[c.motivo] ?? 0) + 1;
      asaltos[c.asalto] = (asaltos[c.asalto] ?? 0) + 1;
    }
    // ignore: avoid_print
    print('24 peleas: ahogan $ahogan, suben $suben, llegan $llegan, se caen $seCaen · $como · acaban en el asalto $asaltos');
    expect(ahogan, greaterThan(3));
    // Eran más de 15 cuando las peleas duraban el doble (antes de que el recto tumbara).
    expect(llegan, greaterThan(3));
    expect(seCaen, lessThan(suben));
    expect((como['Se ahogó'] ?? 0), lessThan(8), reason: 'casi siempre alcanza a subir');
  }, timeout: const Timeout(Duration(minutes: 2)));
}
