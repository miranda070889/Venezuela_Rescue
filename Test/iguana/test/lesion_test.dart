// Las lesiones de Street Fight: cuándo, qué quitan, cómo se curan, en línea, y que no rompan el equilibrio.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/conexion.dart';
import 'package:iguana/boxeo/peleadores.dart';

Combate _pelea({int semilla = 1, bool calle = true, bool jaula = false, bool vacio = false, bool fabrica = false, Objetos? objetos}) =>
    Combate(mio: peleadores[0], suyo: peleadores[1], correr: calle, patadas: calle, jaula: jaula, vacio: vacio, fabrica: fabrica, objetos: objetos, semilla: semilla)..cambiarFase(Fase.pelea, 1, 95);

void _corre(Combate c, double s, [void Function()? orden]) {
  for (var t = 0.0; t < s - 1e-6; t += 1 / 60) {
    orden?.call();
    c.paso(1 / 60);
  }
}

/// Lo tumban y se para.
void _cae(Combate c, Boxeador b) {
  c.derribar(b);
  b.sePara = true;
  _corre(c, 9, () {
    if (b.accion == Accion.caido) c.empujon(b);
  });
  expect(b.enPie, isTrue);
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
  test('al pararse de la tercera caída, una sola, al azar; en el boxeo, nunca', () {
    final vistas = <Lesion>{};
    for (var s = 1; s < 14; s++) {
      final c = _pelea(semilla: s);
      for (var k = 0; k < 2; k++) {
        _cae(c, c.yo);
        expect(c.yo.lesion, Lesion.ninguna);
      }
      // A la tercera en el mismo asalto ya no se para: la lesión llega en el que sigue.
      c.yo.caidasAsalto = 0;
      _cae(c, c.yo);
      expect(c.yo.lesion, isNot(Lesion.ninguna));
      expect(c.sucesos.where((x) => x.tipo == 'lesion').length, 1);
      vistas.add(c.yo.lesion);
      // Curado, otra caída no la repite.
      c
        ..lesionar(c.yo, Lesion.ninguna)
        ..cambiarFase(Fase.pelea, 2, 95)
        ..yo.caidasAsalto = 0;
      _cae(c, c.yo);
      expect(c.yo.lesion, Lesion.ninguna);
    }
    expect(vistas, {Lesion.brazo, Lesion.pierna});
    final b = _pelea(calle: false);
    _cae(b, b.yo);
    _cae(b, b.yo);
    b.yo.caidasAsalto = 0;
    _cae(b, b.yo);
    expect(b.yo.lesion, Lesion.ninguna);
  });

  test('el brazo: sin puños, volado, clinch, malla ni armas; sí patea y corre', () {
    final c = _pelea();
    c.lesionar(c.yo, Lesion.brazo);
    for (final g in [Golpe.jab, Golpe.recto, Golpe.ganchoIzq, c.yo.suVolado]) {
      expect(c.lanzar(c.yo, g), isFalse, reason: g.name);
    }
    expect(c.yo.puedeVolado, isFalse);
    expect(c.lanzar(c.yo, Golpe.frontal), isTrue);
    final v = _pelea(vacio: true);
    v.yo.x = -.4;
    v.rival.x = .4;
    expect(v.puedeClinch(v.yo), isTrue);
    v.lesionar(v.yo, Lesion.brazo);
    expect(v.puedeClinch(v.yo), isFalse);
    final j = _pelea(jaula: true);
    j.yo
      ..x = 0
      ..z = ladoJaula;
    _corre(j, .1);
    expect(j.puedeTrepar(j.yo), isTrue);
    j.lesionar(j.yo, Lesion.brazo);
    expect(j.puedeTrepar(j.yo), isFalse);
  });

  test('la pierna: no patea ni corre, y camina más lento; los puños siguen', () {
    double anda(bool cojo) {
      final c = _pelea();
      if (cojo) c.lesionar(c.yo, Lesion.pierna);
      c.yo.quiereCorrer = cojo;
      c.mover(c.yo, -1, 0);
      expect(c.yo.corriendo, isFalse);
      return c.yo.vx.abs() + c.yo.vz.abs();
    }

    expect(anda(true) / anda(false), closeTo(pasoCojo, .02));
    final c = _pelea()..yo.energia = 100;
    c.lesionar(c.yo, Lesion.pierna);
    for (final g in [Golpe.frontal, Golpe.circular, Golpe.salto]) {
      expect(c.lanzar(c.yo, g), isFalse);
    }
    expect(c.lanzar(c.yo, Golpe.jab), isTrue);
  });

  test('con el brazo lastimado rompe la caja en vez de cargarla, no agarra armas, y la médica lo cura', () {
    final m = Objetos(3), c = _pelea(objetos: m)..rival.x = 2.5;
    c.lesionar(c.yo, Lesion.brazo);
    final caja = m.enPiso.firstWhere((o) => o.caja && !m.tapada(o));
    c.yo
      ..x = caja.x + .5
      ..z = caja.z;
    _corre(c, .5);
    expect(c.alcanzable(c.yo)?.caja, isTrue);
    expect(c.agarrar(c.yo), isTrue);
    _corre(c, 1);
    expect(c.yo.lleva, isNull);
    final arma = m.lista.firstWhere((o) => o.arma != null && o.arma != Arma.botiquin && o.arma != Arma.granada), kit = Objeto(961, Arma.botiquin);
    m.lista.add(kit);
    for (final o in m.lista) {
      if (o.sitio == Sitio.piso) o.sitio = Sitio.roto;
    }
    arma
      ..sitio = Sitio.piso
      ..nivel = 0
      ..t = 1
      ..x = c.yo.x
      ..z = c.yo.z;
    expect(c.alcanzable(c.yo), isNull);
    kit
      ..sitio = Sitio.piso
      ..nivel = 0
      ..t = 1
      ..x = c.yo.x
      ..z = c.yo.z;
    c.sucesos.clear();
    expect(c.agarrar(c.yo), isTrue);
    _corre(c, 1);
    expect(c.yo.lesion, Lesion.ninguna);
    expect(c.sucesos.firstWhere((s) => s.tipo == 'cura').numero, 1);
  });

  test('en línea: los dos teléfonos ven la misma lesión, una sola vez, y la misma cura', () {
    for (var s = 1; s < 7; s++) {
      Combate de(bool anfitrion) => Combate(mio: peleadores[anfitrion ? 0 : 1], suyo: peleadores[anfitrion ? 1 : 0], correr: true, patadas: true, remoto: true, anfitrion: anfitrion, semilla: anfitrion ? s : s + 50)..cambiarFase(Fase.pelea, 1, 95);
      final a = de(true), b = de(false), ca = _Canal(), cb = _Canal();
      ca.otro = cb;
      cb.otro = ca;
      final ea = Enlace(a, ca), eb = Enlace(b, cb), avisos = [0, 0];
      void corre(double seg) {
        for (var t = 0.0; t < seg; t += 1 / 60) {
          for (final (i, (c, e)) in [(a, ea), (b, eb)].indexed) {
            if (c.yo.accion == Accion.caido) c.empujon(c.yo);
            c.paso(1 / 60);
            e.cuadro(1 / 60);
            avisos[i] += c.sucesos.where((x) => x.tipo == 'lesion').length;
            c.sucesos.clear();
          }
          ca.pasar(1 / 60);
          cb.pasar(1 / 60);
        }
      }

      corre(1);
      for (var i = 0; i < 3; i++) {
        a.rival.caidasAsalto = b.yo.caidasAsalto = i % 2;
        b.derribar(b.yo);
        b.yo.sePara = true;
        corre(9);
      }
      expect(b.yo.lesion, isNot(Lesion.ninguna));
      expect(a.rival.lesion, b.yo.lesion);
      expect((a.yo.lesion, avisos.join()), (Lesion.ninguna, '11'));
      b.lesionar(b.yo, Lesion.ninguna);
      corre(.5);
      expect(a.rival.lesion, Lesion.ninguna);
    }
  });

  test('las peleas entre máquinas terminan, y un lesionado todavía puede ganar', () {
    final hubo = {Lesion.brazo: 0, Lesion.pierna: 0}, gana = {Lesion.brazo: 0, Lesion.pierna: 0};
    var curas = 0, dura = 0.0;
    const n = 60;
    for (var s = 0; s < n; s++) {
      final c = _pelea(semilla: s + 1, jaula: s % 4 == 1, vacio: s % 4 == 2, fabrica: s % 4 == 3, objetos: Objetos(s)), m = [for (final b in c.todos) Maquina(c, nivel: .6, quien: b)];
      final tuvo = <Boxeador, Lesion>{};
      var t = 0.0;
      for (; t < 900 && c.fase != Fase.fin; t += 1 / 60) {
        for (final x in m) {
          x.paso(1 / 60);
        }
        c.paso(1 / 60);
        for (final x in c.sucesos) {
          if (x.tipo == 'lesion') tuvo[x.quien!] = Lesion.values[x.numero];
          if (x.tipo == 'cura' && x.numero == 1) curas++;
          if (x.tipo == 'lanza' && x.de!.lesion != Lesion.ninguna) expect(x.golpe!.patada, x.de!.manco);
        }
        c.sucesos.clear();
      }
      expect(c.fase, Fase.fin, reason: 'pelea $s');
      dura += t;
      // Con los dos lesionados no dice nada de la ventaja.
      if (tuvo.length == 1) {
        final MapEntry(key: b, value: l) = tuvo.entries.first;
        hubo[l] = hubo[l]! + 1;
        if ((c.resultado == Final.gana) == identical(b, c.yo) && c.resultado != Final.empate) gana[l] = gana[l]! + 1;
      }
    }
    // ignore: avoid_print
    print('$n peleas de ${(dura / n).round()} s; un solo lesionado: $hubo, ganó: $gana, curas $curas');
    expect(hubo[Lesion.brazo]! + hubo[Lesion.pierna]!, greaterThan(8));
    expect(gana[Lesion.brazo]! + gana[Lesion.pierna]!, greaterThan(0));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
