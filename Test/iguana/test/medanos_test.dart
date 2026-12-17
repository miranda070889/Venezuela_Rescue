// Los Médanos de Coro (mundo 11): letreros, carreteras, animales del desierto y el Escorpión
// Fantasma. Recorrerlo entero pintando de vez en cuando: sin errores ni atascos.
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart' show misionesEnLinea;
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  test('el mundo 11 está en la lista, se juega en línea y tiene sus animales', () {
    expect(niveles, contains(nivel11));
    expect(misionesEnLinea, contains(11));
    final m = Mundo(nivel: nivel11);
    expect(m.medanos, isTrue);
    expect(nivel11.guayas, isFalse);
    for (final e in ['cardenal', 'lagarto', 'arena', 'escorpion']) {
      expect(m.iguanas.any((i) => i.especie == e), isTrue, reason: e);
    }
    // Los otros mundos no son desierto.
    for (final n in niveles) {
      if (n != nivel11) expect(n.medanos, isFalse, reason: n.nombre);
    }
  });

  test('se cae en un pozo, nada por el canal bajo la arena y sale por otro pozo', () {
    final m = Mundo(nivel: nivel11)
      ..x = 18340
      ..y = 0
      ..suelo = false;
    m.iguanas.clear();
    for (var k = 0; k < 60; k++) {
      m.actualizar(1 / 60);
    }
    expect(m.enPozo, isTrue);
    expect(m.nada, isTrue);
    final mangos = m.mangos.where((g) => g.tomado).length;
    // Nada hacia adelante por debajo de la arena hasta la boca del otro pozo.
    m.entrada.der = true;
    var t = 0.0;
    while (m.x < 19560 && t < 20) {
      m.actualizar(1 / 60);
      t += 1 / 60;
      expect(m.y, greaterThan(14), reason: 'no atraviesa la costra de arena');
    }
    expect(m.x, greaterThanOrEqualTo(19560));
    expect(m.mangos.where((g) => g.tomado).length, greaterThan(mangos), reason: 'recoge mangos bajo el agua');
    m.entrada.der = false;
    for (var k = 0; k < 60; k++) {
      m.actualizar(1 / 60);
    }
    // Salta y sale al camino de arriba.
    m.entrada.salto = true;
    for (var k = 0; k < 4; k++) {
      m.actualizar(1 / 60);
    }
    m.entrada
      ..salto = false
      ..der = true;
    var arriba = false;
    for (var k = 0; k < 120 && !(arriba && m.suelo); k++) {
      m.actualizar(1 / 60);
      if (m.y < -40) arriba = true;
    }
    expect(arriba, isTrue);
    expect(m.suelo, isTrue, reason: 'aterriza en la arena, pasado el pozo');
    expect(m.enPozo, isFalse);
    expect(m.x, greaterThan(19650));
  });

  test('anochece a mitad del camino', () {
    final m = Mundo(nivel: nivel11);
    expect(m.noche, 0);
    m.x = 10000;
    expect(m.noche, inExclusiveRange(0, 1));
    m.x = 15000;
    expect(m.noche, 1);
  });

  test('el rústico arrolla al que está en la carretera, pero no al que salta', () {
    final v = nivel11.vias.first;
    final m = Mundo(nivel: nivel11)
      ..x = v
      ..tiempo = avisoCarro + cruzaCarro * .3;
    final antes = m.corazones;
    m.actualizar(1 / 60);
    expect(m.corazones, lessThan(antes));
    final s = Mundo(nivel: nivel11)
      ..x = v
      ..y = -150
      ..suelo = false
      ..tiempo = avisoCarro + cruzaCarro * .3;
    s.actualizar(1 / 60);
    expect(s.corazones, s.maxCorazones);
  });

  test('al clavar un letrero la duna florece', () {
    final m = Mundo(nivel: nivel11)..x = nivel11.postes.first;
    for (var k = 0; k < 60 * 5; k++) {
      m.actualizar(1 / 60);
    }
    expect(m.postes.first.listo, isTrue);
    expect(m.florece(m.postes.first), 1);
  });

  group('el escorpión', () {
    Mundo arena() {
      final m = Mundo(nivel: nivel11)..x = nivel11.inicioJefe + 200;
      m.actualizar(1 / 60);
      expect(m.enJefe, isTrue);
      return m;
    }

    test('bajo la arena no se le puede pegar', () {
      final m = arena(), j = m.jefe!..estado = 'oculto';
      final p = Proyectil(TipoProy.luz, j.x, j.y - 30, 0, 0, poder: m.poder);
      m.proyectiles.add(p);
      final vida = j.vida;
      m.actualizar(1 / 60);
      expect(j.vida, vida);
    });

    test('si le apuntan un momento, se esconde', () {
      final m = arena(), j = m.jefe!;
      j
        ..x = m.x + 300
        ..estado = 'espera'
        ..reloj = 5;
      m
        ..dir = 1
        ..apunta = atan2(j.y - 30 - (m.y - 72), 300);
      m.entrada.angulo = m.apunta;
      for (var k = 0; k < 40 && j.estado == 'espera'; k++) {
        m.actualizar(1 / 60);
      }
      expect(j.estado, anyOf('hunde', 'oculto'));
    });

    test('si te alcanza te quita un solo corazón y se esconde', () {
      final m = arena(), j = m.jefe!;
      j
        ..x = m.x + 40
        ..estado = 'carga'
        ..dir = -1
        ..reloj = 1;
      final antes = m.corazones;
      m.actualizar(1 / 60);
      expect(m.corazones, antes - 1);
      expect(j.estado, anyOf('hunde', 'oculto'));
    });
  });

  testWidgets('recorrido completo y pelea con el escorpión sin errores', (tester) async {
    await tester.runAsync(() async {
      final pintor = Pintor();
      await pintor.cargar();
      await pintor.prepararNivel(nivel11);
      var ganadas = 0;
      for (var semilla = 0; semilla < 2; semilla++) {
        final m = Mundo(nivel: nivel11, mascota: semilla.isEven ? 'michu' : 'tsunami');
        var peor = 0, t = 0.0, llego = -1.0;
        for (var i = 0; i < 60 * 600 && !m.gano; i++) {
          jugarMedanos(m, t);
          final antes = DateTime.now();
          m.actualizar(1 / 60);
          t += 1 / 60;
          if (m.enJefe && llego < 0) llego = t;
          if (i % 6 == 0) {
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), const Size(1280, 720), m, 1 / 10);
            rec.endRecording().dispose();
          }
          peor = max(peor, DateTime.now().difference(antes).inMilliseconds);
        }
        if (m.gano) ganadas++;
        // ignore: avoid_print
        print('médanos $semilla: letreros=${m.listos} llegó al jefe a los ${llego.round()} s, gano=${m.gano} a los ${t.round()} s, vida jefe=${m.jefe!.vida} peor cuadro=$peor ms');
        expect(m.listos, m.postes.length, reason: 'semilla $semilla');
      }
      expect(ganadas, greaterThan(0), reason: 'el escorpión debe poder vencerse');
    });
  });
}

final _meta = Expando<double>(), _r = Random(11);

/// Jugador automático del mundo 11: clava los letreros, espera los rústicos en la carretera,
/// salta los oasis y pelea con el escorpión (le dispara en cuanto asoma y cuando embiste).
void jugarMedanos(Mundo m, double t) {
  final e = m.entrada;
  if (m.vidas < 3) m.vidas = 3;
  if (m.enJefe || m.x >= m.nivel.inicioJefe) {
    final j = m.jefe!;
    final ve = j.estado != 'oculto' && j.estado != 'hunde';
    final d = j.x - m.x;
    e
      ..luz = ve
      ..der = m.x < m.nivel.inicioJefe + 150 || (ve && d > 260)
      ..izq = ve && d < -260
      // Salta al escorpión cuando embiste.
      ..salto = j.estado == 'carga' && d.abs() < 260 && d * j.dir < 0
      ..abajo = false
      ..escudo = false;
    e.angulo = ve ? atan2(j.y - 30 - (m.y - 72), d) : null;
    return;
  }
  final k = m.postes.indexWhere((p) => !p.listo);
  final cerca = m.iguanas.where((a) => a.viva && a.tipo != Tipo.jefe && (a.x - m.x).abs() < 600 && a.estado != 'oculto').toList()
    ..sort((a, b) => (a.x - m.x).abs().compareTo((b.x - m.x).abs()));
  final a = cerca.firstOrNull;
  final poste = k >= 0 && m.postes[k].x < m.x + 600 ? m.postes[k].x : null;
  final borde = m.suelo && m.huecoEn(m.x + 30) != null;
  if (borde) {
    final h = m.huecoEn(m.x + 30)!;
    _meta[m] = ([
      for (final p in m.nivel.plataformas)
        if (p.x > m.x + 40 && p.x < h.b) p.x + p.w / 2,
      h.b + 60,
    ]..sort()).first;
  }
  if (m.suelo && !borde) _meta[m] = null;
  final meta = _meta[m] ?? poste;
  // En la carretera: espera a que pase el rústico.
  var espera = false;
  for (final (q, v) in m.nivel.vias.indexed) {
    final u = m.cruceCarro(q);
    if (m.x < v - anchoVia / 2 - 20 && m.x > v - anchoVia / 2 - 140 && u > -2.6 && u < 1.1) espera = true;
  }
  e
    ..luz = _r.nextDouble() < .8
    ..salto = _r.nextDouble() < .03 || borde || (!m.suelo && m.vy < 0) || (a != null && a.especie == 'arena' && (a.x - m.x) > 0 && (a.x - m.x) < 200)
    ..der = !espera && (meta != null ? m.x < meta - 8 : true)
    ..izq = meta != null && m.x > meta + 8
    ..abajo = false
    ..escudo = false;
  e.angulo = a == null ? null : atan2(a.y - a.alto * .5 - (m.y - 72), a.x - m.x);
}
