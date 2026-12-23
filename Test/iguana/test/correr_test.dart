// Correr en la calle: rapidez, energía, y cómo se ve (build/capturas/tr_*.png).
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart' show GlobalKey, Key, MaterialApp, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/animacion.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';
import 'package:shared_preferences/shared_preferences.dart';

Combate pelea({bool correr = true, double x = -2.2, double rx = 2.4}) {
  final c = Combate(mio: peleadores[0], suyo: peleadores[1], correr: correr)..cambiarFase(Fase.pelea, 1, 100);
  c.yo.x = x;
  c.rival.x = rx;
  return c;
}

void main() {
  test('corriendo va más rápido, y solo con el botón, la palanca y en la calle', () {
    double anda({required bool boton, bool calle = true}) {
      final c = pelea(correr: calle);
      c.yo.quiereCorrer = boton;
      for (var i = 0; i < 40; i++) {
        c.mover(c.yo, 1, 0);
        c.paso(1 / 60);
      }
      return c.yo.x + 2.2;
    }

    expect(anda(boton: true) / anda(boton: false), closeTo(rapidezTrote, .06));
    expect(anda(boton: true, calle: false), anda(boton: false));
    final c = pelea()..yo.quiereCorrer = true;
    c.mover(c.yo, 0, 0);
    expect(c.yo.corriendo, isFalse);
  });

  test('la energía baja poco a poco hasta acabarse; agotado, camina', () {
    final c = pelea()..yo.quiereCorrer = true;
    var t = 0.0, sentido = 1.0;
    while (c.yo.agotado <= 0 && t < 30) {
      if (c.yo.z.abs() > 2) sentido = -c.yo.z.sign;
      // De lado a lado, dando vueltas por el fondo.
      c.yo.giro = 0;
      c.mover(c.yo, sentido, 0);
      c.yo.x = -2.2;
      c.paso(1 / 60);
      t += 1 / 60;
    }
    expect(t, inInclusiveRange(8, 14));
    c.mover(c.yo, sentido, 0);
    expect(c.yo.corriendo, isFalse);
  });

  test('contra el borde no se cansa, y pegar o taparse corta la carrera', () {
    final c = pelea(x: -medioRing)..yo.quiereCorrer = true;
    for (var i = 0; i < 60; i++) {
      c.mover(c.yo, -1, 0);
      c.paso(1 / 60);
    }
    expect(c.yo.energia, greaterThan(99));
    c.mover(c.yo, 1, 0);
    expect(c.yo.corriendo, isTrue);
    c.lanzar(c.yo, Golpe.jab);
    c.paso(1 / 60);
    expect((c.yo.corriendo, c.yo.golpe), (false, Golpe.jab));
    final d = pelea()..yo.quiereCorrer = true;
    d.bloquear(d.yo, true);
    d.mover(d.yo, 1, 0);
    expect(d.yo.corriendo, isFalse);
    d.bloquear(d.yo, false);
    d.esquivar(d.yo, Esquiva.abajo);
    expect(d.yo.accion, Accion.libre, reason: 'en la calle no se esquiva');
  });

  test('la máquina corre a alcanzar al que se fue lejos, y no se agota en eso', () {
    final c = pelea(), m = Maquina(c);
    var corrio = false;
    for (var i = 0; i < 240; i++) {
      m.paso(1 / 60);
      c.paso(1 / 60);
      corrio |= c.rival.corriendo;
    }
    expect(corrio, isTrue);
    expect(c.distancia, lessThan(1.8));
  });

  test('corriendo los pies no resbalan, y el cuerpo mira hacia donde va', () {
    for (final p in [peleadores[0], peleadores[1], peleadores[4]]) {
      final cuerpo = CuerpoBoxeador(p, 0, const Atuendo(0, 0));
      for (final (n, ade) in [('hacia el rival', 1.0), ('huyendo', -1.0)]) {
        final c = Combate(mio: p, suyo: peleadores[2], correr: true)..cambiarFase(Fase.pelea, 1, 100);
        c.yo
          ..x = ade < 0 ? 1.2 : -2.5
          ..quiereCorrer = true;
        c.rival.x = 2.5;
        final a = Animador(cuerpo);
        var resbala = 0.0, camina = 0.0, malos = 0, mira = 0.0;
        ({double x, double y, double z})? antesI, antesD;
        for (var i = 0; i < 48; i++) {
          final x = c.yo.x;
          c.mover(c.yo, ade, 0);
          c.paso(1 / 60);
          a.cuadro(c.yo, c.rival, 1 / 60);
          if (i < 24) continue;
          camina += (c.yo.x - x).abs();
          mira = cos(a.q.giro - (ade > 0 ? pi / 2 : -pi / 2));
          final m = esqueleto(cuerpo, a.q);
          for (final k in m) {
            if (!k.o.x.isFinite || !k.o.y.isFinite || !k.o.z.isFinite) malos++;
          }
          final fi = (x: m[mPieI].o.x, y: a.q.pieI.y, z: m[mPieI].o.z), fd = (x: m[mPieD].o.x, y: a.q.pieD.y, z: m[mPieD].o.z);
          for (final (antes, ya) in [(antesI, fi), (antesD, fd)]) {
            if (antes != null && antes.y < .004 && ya.y < .004) resbala += sqrt(pow(ya.x - antes.x, 2) + pow(ya.z - antes.z, 2));
          }
          antesI = fi;
          antesD = fd;
        }
        // ignore: avoid_print
        print('${p.id} $n: corre ${camina.toStringAsFixed(2)} m, resbala ${resbala.toStringAsFixed(2)}');
        expect((malos, mira > .97), (0, true), reason: '${p.id} $n');
        expect(resbala, lessThan(camina * .35), reason: '${p.id} $n');
      }
    }
  });

  testWidgets('el botón CORRER, sostenido con la palanca', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final llave = GlobalKey<PantallaBoxeoState>();
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false)));
    await t.pump();
    await t.pump();
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    for (var i = 0; i < 200 && find.byKey(const Key('correr')).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 16));
    }
    final c = llave.currentState!.combate!..cambiarFase(Fase.pelea, 1, 90);
    c.yo.x = 0;
    c.rival.x = 2.4;
    final p = await t.startGesture(t.getCenter(find.byKey(const Key('palanca'))));
    await p.moveBy(const Offset(-60, 0));
    final d = await t.startGesture(t.getCenter(find.byKey(const Key('correr'))), pointer: 9);
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 50));
    expect(c.yo.corriendo, isTrue);
    expect(c.yo.x, lessThan(0));
    await d.up();
    await t.pump(const Duration(milliseconds: 50));
    expect(c.yo.corriendo, isFalse);
    await p.up();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('capturas corriendo', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], escenario: Escenario.calle);
      const w = 340.0, h = 420.0, cols = 8;
      final filas = [('ida', 1.0, 0.0, null), ('huye', -1.0, 0.0, null), ('lado', 0.0, 1.0, null), ('cuchillo', 1.0, 0.0, Arma.llave), ('bate', -1.0, 0.0, Arma.bate)];
      final rec = PictureRecorder(), k = Canvas(rec);
      for (final (fila, (_, ade, lado, que)) in filas.indexed) {
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], correr: true)..cambiarFase(Fase.pelea, 1, 100);
        c.yo
          ..x = ade < 0 ? 1.0 : -2.5
          ..z = lado > 0 ? 2.2 : 0
          ..quiereCorrer = true;
        c.rival.x = 2.5;
        if (que != null) c.yo.lleva = Objeto(900, que)..sitio = Sitio.mano;
        void corre(int n, bool anda) {
          for (var i = 0; i < n; i++) {
            if (anda) c.mover(c.yo, ade, lado);
            c.paso(1 / 60);
            c.sucesos.clear();
            pintor.cuadro(c, 1 / 60);
          }
        }

        corre(20, false);
        corre(4, true);
        for (var i = 0; i < cols; i++) {
          corre(5, true);
          final cam = pintor.camara..lista();
          final o = cam.o, m = cam.marco, b = c.yo;
          final d = (b.x - o.x) * m.ex.x + (b.z - o.z) * m.ex.z;
          cam.o = o + m.ex * d + m.ez * .55 - m.ey * .25;
          k
            ..save()
            ..translate(i * w, fila * h);
          pintor.pintar(k, const Size(w, h), c);
          k.restore();
          cam.o = o;
        }
      }
      final im = await rec.endRecording().toImage((w * cols).toInt(), (h * filas.length).toInt());
      File('build/capturas/tr_correr.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      im.dispose();
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 2)));
}
