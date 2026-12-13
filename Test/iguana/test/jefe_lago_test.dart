// Pelea larga contra Barrilón, pintando cada cuadro: no debe lanzar errores ni atascarse.
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('pelea con Barrilón sin errores', (tester) async {
    await tester.runAsync(() async {
      final pintor = Pintor();
      await pintor.cargar();
      await pintor.prepararNivel(nivel7);
      for (var semilla = 0; semilla < 6; semilla++) {
        final r = Random(semilla);
        final m = Mundo(nivel: nivel7, mascota: semilla.isEven ? 'michu' : 'tsunami')
          ..montado = true
          ..x = nivel7.inicioJefe - 300;
        for (final p in m.postes) {
          p
            ..listo = true
            ..apagado = 5;
        }
        var peor = 0;
        for (var i = 0; i < 60 * 150 && !m.gano; i++) {
          final e = m.entrada
            ..luz = r.nextDouble() < .7
            ..izq = r.nextDouble() < .3
            ..der = r.nextDouble() < .3
            ..salto = r.nextDouble() < .05
            ..escudo = r.nextDouble() < .01;
          e.angulo = r.nextDouble() < .5 ? null : r.nextDouble() * -pi;
          if (m.vidas < 2) m.vidas = 3;
          final antes = DateTime.now();
          m.actualizar(1 / 60);
          if (i % 3 == 0) {
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), const Size(1280, 720), m, 1 / 20);
            rec.endRecording().dispose();
          }
          final ms = DateTime.now().difference(antes).inMilliseconds;
          // ignore: avoid_print
          if (ms > 25) print('  cuadro lento $ms ms en ${m.jefe!.estado} boca=${m.jefe!.boca} creados=${pintor.creados}');
          peor = max(peor, ms);
        }
        // ignore: avoid_print
        print('semilla $semilla: gano=${m.gano} vida jefe=${m.jefe!.vida.toStringAsFixed(0)} estado=${m.jefe!.estado} peor cuadro=$peor ms sprites=${pintor.sprites} ${(pintor.memoriaSprites / 1e6).toStringAsFixed(1)}MB creados=${pintor.creados} proy=${m.proyectiles.length} part=${m.particulas.length}');
      }
    });
  });
}
