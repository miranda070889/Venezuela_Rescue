// Mide lo que cuesta (en la CPU) armar cada cuadro de cada mundo, recorriéndolo de punta a punta.
// No es una prueba de aprobado o fallo estricta: sirve para comparar antes y después de optimizar.
//   flutter test test/rendimiento_test.dart
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('tiempo por cuadro de cada mundo', (tester) async {
    await tester.runAsync(() async {
      final pintor = Pintor();
      for (final n in niveles) {
        await pintor.prepararNivel(n);
        final m = Mundo(nivel: n);
        // Calentar: los sprites se preparan la primera vez.
        for (var x = 0.0; x < n.largo; x += 300) {
          m.x = x;
          final r = PictureRecorder();
          pintor.pintar(Canvas(r), const Size(1600, 720), m, 1 / 60);
          r.endRecording().dispose();
        }
        final sw = Stopwatch()..start();
        var cuadros = 0;
        for (var x = 0.0; x < n.largo; x += 40) {
          m
            ..x = x
            ..enJefe = x > n.inicioJefe;
          m.actualizar(1 / 60);
          m.x = x;
          final r = PictureRecorder();
          pintor.pintar(Canvas(r), const Size(1600, 720), m, 1 / 60);
          r.endRecording().dispose();
          cuadros++;
        }
        // ignore: avoid_print
        print('mundo ${n.numero}: ${(sw.elapsedMicroseconds / cuadros / 1000).toStringAsFixed(2)} ms por cuadro ($cuadros cuadros)');
      }
    });
  });
}
