import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';

const dt = 1 / 60;

/// El lago sin enemigos, cañones ni relámpagos: solo el recorrido.
Mundo soloRecorrido() => Mundo(nivel: nivel7)
  ..montado = true
  ..iguanas.removeWhere((i) => i.tipo != Tipo.jefe)
  ..canones.clear();

/// Piloto automático: salta lo bajo justo a tiempo, nunca salta bajo lo alto y usa el turbo
/// solo donde no hay casas, plataformas ni arcos cerca.
void conducir(Mundo m, {required bool turbo}) {
  final e = m.entrada
    ..der = false
    ..izq = false
    ..salto = false;
  final altos = m.obstaculosLago.any((o) => o.abajo < 0 && o.x - m.x < 1000 && o.x + o.w > m.x - 100);
  e.der = turbo && !altos;
  for (final o in m.obstaculosLago) {
    if (o.abajo < 0 || o.tipo == 'muro' || o.tipo == 'tanque') continue;
    final d = o.x + 10 - largoMoto * .7 - m.x;
    if (d > m.vx * .04 && d < m.vx * .1 + 5) e.salto = true;
  }
}

void main() {
  for (final turbo in [false, true]) {
    test('el lago se recorre sin choques injustos ${turbo ? 'con turbo' : 'a velocidad normal'}', () {
      final m = soloRecorrido();
      final golpes = <double>[];
      var antes = m.corazones;
      for (var i = 0; i < 60 * 120 && !m.enJefe; i++) {
        conducir(m, turbo: turbo);
        m.rayoT = 99;
        m.actualizar(dt);
        if (m.corazones < antes) golpes.add(m.x);
        antes = m.corazones;
      }
      expect(golpes, isEmpty, reason: 'choques en $golpes');
      expect(m.enJefe, isTrue);
      // Pasar por encima de las manchas basta para limpiarlas.
      expect(m.postes.where((p) => p.listo).length, m.postes.length);
    });
  }

  test('las rampas hacen volar sobre las murallas', () {
    final m = soloRecorrido()
      ..x = 27600
      ..vx = veloMoto;
    var alto = 0.0;
    for (var i = 0; i < 120; i++) {
      m.actualizar(dt);
      if (m.x > 28240 && m.x < 28370) alto = alto < -m.y ? -m.y : alto;
    }
    expect(alto, greaterThan(320));
    expect(m.corazones, m.maxCorazones);
  });

  test('un relámpago avisa con su aro y luego pega', () {
    final m = soloRecorrido()
      ..x = 22600
      ..vx = 0;
    m.proyectiles.add(Proyectil(TipoProy.rayo, m.x + veloMoto * avisoRayo, 0, 0, 0, espera: avisoRayo));
    for (var i = 0; i < 90; i++) {
      m.rayoT = 99;
      m.actualizar(dt);
    }
    expect(m.corazones, lessThan(m.maxCorazones));
  });

  test('a Barrilón se le puede ganar disparándole cuando saca el cuerpo', () {
    final m = soloRecorrido()..x = nivel7.inicioJefe + 100;
    var t = 0.0;
    while (m.jefe!.viva && t < 240) {
      final j = m.jefe!;
      m
        ..invul = 9
        ..entrada.luz = true
        ..entrada.angulo = atan2(j.y - 160 - (m.y - 80), j.x - m.x);
      m.actualizar(dt);
      t += dt;
    }
    expect(m.jefe!.viva, isFalse, reason: 'vida que le quedó: ${m.jefe!.vida}');
  });

  for (final (nombre, entrada) in [('llegando despacio', -1), ('con turbo', 1), ('cayendo de un salto', 0)]) {
    test('la rampa lanza la moto sobre la muralla $nombre', () {
      final m = soloRecorrido()
        ..x = entrada < 0 ? 28000 - 200 : 28000 - 600
        ..vx = entrada < 0 ? 110 : veloMoto;
      var golpes = 0;
      var antes = m.corazones;
      for (var i = 0; i < 160; i++) {
        m.entrada
          ..izq = false
          ..der = entrada > 0
          ..salto = entrada == 0 && m.x > 28000 - 330 && m.x < 28000 - 300;
        m.actualizar(dt);
        if (m.corazones < antes) golpes++;
        antes = m.corazones;
      }
      expect(golpes, 0);
      expect(m.x, greaterThan(28500));
    });
  }

  test('a los tiburones se les pega en la aleta, bajo el agua', () {
    final m = Mundo(nivel: nivel7)
      ..montado = true
      ..iguanas.removeWhere((i) => i.tipo != Tipo.tiburon || i.x != 4300);
    final s = m.iguanas.single..reloj = 99;
    m
      ..x = 3900
      ..vx = 0;
    for (var i = 0; i < 240 && s.viva; i++) {
      m.entrada
        ..luz = true
        ..izq = true;
      m.actualizar(dt);
    }
    expect(s.viva, isFalse);
    expect(s.estado, isNot('asoma'));
  });
}
