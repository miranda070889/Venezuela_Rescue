// El Fénix: devuelve la vida dos veces por misión (el recorrido y el jefe) sin gastar vidas, y
// contra el jefe suelta tres ráfagas en círculo. Deja fotos en build/capturas.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void pasos(Mundo m, double seg) {
  for (var k = 0; k < seg * 60; k++) {
    m.actualizar(1 / 60);
  }
}

/// Le quita al jugador el último corazón con una bala.
void matar(Mundo m) {
  m
    ..invul = 0
    ..corazones = .5;
  m.proyectiles.add(Proyectil(TipoProy.chispa, m.x, m.y - m.alto / 2, 0, 0));
  m.actualizar(1 / 60);
  expect(m.muerto, greaterThanOrEqualTo(0), reason: 'la bala lo venció');
}

void main() {
  test('vuela siempre detrás del jugador', () {
    final m = Mundo(nivel: nivel2, mascota: 'fenix')..iguanas.clear();
    m.entrada.der = true;
    pasos(m, 2);
    m.entrada.der = false;
    pasos(m, 1.5);
    expect(m.petX, lessThan(m.x - 60));
    expect(m.petY, lessThan(m.y));
  });

  test('en el recorrido revive donde cayó, sin gastar la vida y una sola vez', () {
    final m = Mundo(nivel: nivel2, mascota: 'fenix')
      ..iguanas.clear()
      ..x = 2000;
    pasos(m, .5);
    final (x, vidas) = (m.x, m.vidas);
    matar(m);
    expect(m.resucitando, isTrue);
    pasos(m, duraRenacer + .1);
    expect((m.muerto, m.resucitando, m.vidas, m.corazones), (-1, false, vidas, m.maxCorazones));
    expect(m.x, closeTo(x, 30), reason: 'no vuelve al punto de control');
    expect(m.invul, greaterThan(1));
    expect((m.fenixRuta, m.fenixJefe), (false, true));
    expect(m.proyectiles.where((p) => p.poder?.id == 'fenix'), isEmpty, reason: 'las ráfagas son solo contra el jefe');
    // La segunda ya gasta una vida y vuelve al punto de control.
    matar(m);
    expect((m.resucitando, m.vidas), (false, vidas - 1));
  });

  test('sin el Fénix se gasta la vida', () {
    final m = Mundo(nivel: nivel2, mascota: 'drago')..iguanas.clear();
    final vidas = m.vidas;
    matar(m);
    expect((m.resucitando, m.vidas), (false, vidas - 1));
  });

  test('contra el jefe revive otra vez y suelta 3 ráfagas en todas las direcciones', () {
    final m = Mundo(nivel: nivel2, mascota: 'fenix')
      ..fenixRuta = false
      ..iguanas.removeWhere((i) => i.tipo != Tipo.jefe);
    m.x = m.inicioJefe + 60;
    pasos(m, .1);
    expect(m.enJefe, isTrue);
    final j = m.jefe!
      ..vida = 500
      ..x = m.x + 450;
    final vidas = m.vidas;
    matar(m);
    expect(m.resucitando, isTrue);
    final vistos = <Proyectil>{};
    final rumbos = <int>{};
    for (var k = 0; k < (duraRenacer + 2.5) * 60; k++) {
      m.actualizar(1 / 60);
      for (final p in m.proyectiles.where((p) => p.poder?.id == 'fenix')) {
        if (vistos.add(p)) rumbos.add((atan2(p.vy, p.vx) / (pi / 4)).round() % 8);
      }
    }
    expect(vistos.length, rafagasFenix * fuegoFenix.lineas);
    expect(rumbos.length, 8, reason: 'el círculo completo');
    expect(j.vida, lessThan(500), reason: 'el fuego le pegó al jefe');
    expect((m.vidas, m.fenixJefe), (vidas, false));
    // Ya no queda ninguna.
    matar(m);
    expect((m.resucitando, m.vidas), (false, vidas - 1));
  });

  test('si no se usó en el recorrido, contra el jefe igual es una sola', () {
    final m = Mundo(nivel: nivel2, mascota: 'fenix')..iguanas.removeWhere((i) => i.tipo != Tipo.jefe);
    m.x = m.inicioJefe + 60;
    pasos(m, .1);
    matar(m);
    pasos(m, duraRenacer + .1);
    matar(m);
    expect(m.resucitando, isFalse);
  });

  test('si cae en un hueco revive en la orilla', () {
    final m = Mundo(nivel: nivel2, mascota: 'fenix')..iguanas.clear();
    final h = m.nivel.huecos.first;
    m
      ..x = (h.a + h.b) / 2
      ..y = 40
      ..suelo = false;
    for (var k = 0; k < 300 && !m.resucitando; k++) {
      m.actualizar(1 / 60);
    }
    expect(m.resucitando, isTrue);
    final vidas = m.vidas;
    pasos(m, duraRenacer + 1);
    expect(m.huecoEn(m.x), isNull);
    expect((m.muerto, m.vidas, m.suelo), (-1, vidas, true));
  });

  test('funciona en todas las misiones donde corren mascotas', () {
    for (final n in niveles) {
      final m = Mundo(nivel: n, mascota: 'fenix');
      if (m.huida != null) continue;
      m.entrada.der = true;
      pasos(m, 1);
      if (m.muerto >= 0 || m.gano) continue;
      final vidas = m.vidas;
      m
        ..invul = 0
        ..corazones = .5;
      for (var k = 0; k < 60 * 90 && !m.resucitando && m.muerto < 0; k++) {
        if (k % 20 == 0) m.proyectiles.add(Proyectil(TipoProy.chispa, m.x + m.vx / 60, m.y - m.alto / 2, 0, 0));
        m.actualizar(1 / 60);
      }
      expect(m.resucitando, isTrue, reason: n.nombre);
      m.iguanas.removeWhere((i) => i.tipo != Tipo.jefe);
      pasos(m, duraRenacer + .2);
      expect((m.muerto, m.vidas), (-1, vidas), reason: n.nombre);
      expect(m.x.isFinite && m.y.isFinite, isTrue);
    }
  });

  testWidgets('capturas del Fénix en las misiones', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();
      Future<void> foto(String n, Mundo m) async {
        pintor.camX = 0;
        await pintor.prepararNivel(m.nivel);
        final lejos = Mundo(nivel: nivel2)..x = 15000;
        pintor.pintar(Canvas(PictureRecorder()), const Size(1280, 720), lejos, .016);
        pintor.pintar(Canvas(PictureRecorder()), const Size(1280, 720), m, .9);
        final rec = PictureRecorder();
        pintor.pintar(Canvas(rec), const Size(1280, 720), m, .016);
        final im = await rec.endRecording().toImage(1280, 720);
        File('${dir.path}/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      }

      for (final (n, nivel, seg) in [('f1_ciudad', nivel2, 1.6), ('f2_vuelo', nivel5, 6.0), ('f3_lago', nivel7, 3.0), ('f4_carrera', nivel9, 3.0), ('f5_bici', nivel4, 1.6), ('f5b_aseo', nivel13, 1.6)]) {
        final m = Mundo(nivel: nivel, mascota: 'fenix');
        m.entrada.der = true;
        pasos(m, seg);
        await foto(n, m);
      }
      final mar = Mundo(nivel: nivel6, mascota: 'fenix')
        ..x = 10700
        ..y = -300
        ..buceo = true
        ..suelo = false
        ..iguanas.clear();
      mar.entrada.der = true;
      pasos(mar, 1.5);
      await foto('f6_mar', mar);
      final r = Mundo(nivel: nivel2, mascota: 'fenix')
        ..iguanas.clear()
        ..x = 2000;
      pasos(r, 1);
      matar(r);
      pasos(r, .75);
      await foto('f7_renace', r);
      final j = Mundo(nivel: nivel2, mascota: 'fenix')..iguanas.removeWhere((i) => i.tipo != Tipo.jefe);
      j.x = j.inicioJefe + 200;
      pasos(j, 1);
      matar(j);
      pasos(j, duraRenacer + .62);
      await foto('f8_rafagas', j);
      final c = Mundo(nivel: nivel9, mascota: 'fenix');
      pasos(c, 3);
      matar9(c);
      pasos(c, .6);
      await foto('f9_carrera_renace', c);
    });
  });
}

/// En la carrera las balas no existen: lo vence un choque.
void matar9(Mundo m) {
  m.corazones = .5;
  for (var k = 0; k < 60 * 60 && m.muerto < 0; k++) {
    m.invul = 0;
    m.actualizar(1 / 60);
  }
  expect(m.resucitando, isTrue);
}
