// Juega cada mundo varios minutos simulados (caminando, saltando y disparando, con mascota) y
// mide si algo se va acumulando: cuadros cada vez más caros, partículas, proyectiles, sonidos
// pedidos o imágenes en memoria. Un juego sano se mantiene plano de principio a fin.
//   flutter test test/sesion_larga_test.dart
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  for (final mascota in ['michu', 'tsunami']) {
    testWidgets('sesión larga sin degradarse ($mascota)', (tester) async {
      await tester.runAsync(() async {
        final pintor = Pintor();
        for (final n in niveles) {
          await pintor.prepararNivel(n);
          final m = Mundo(nivel: n, mascota: mascota);
          var t = 0.0, creados = pintor.creados, cuadros = 0, sonidos = 0, maxPart = 0, maxProy = 0;
          final sw = Stopwatch();
          final linea = StringBuffer('mundo ${n.numero} ($mascota):');
          // 3 minutos de juego, reportando cada 30 s.
          for (var k = 0; k < 60 * 180; k++) {
            t += 1 / 60;
            // Avanza, salta y dispara a ratos; a veces se devuelve.
            m.entrada
              ..der = (t % 9) < 7.5
              ..izq = (t % 9) >= 7.5
              ..salto = (t % 1.3) < .2
              ..luz = (t % .7) < .35
              ..escudo = (t % 11) < .1;
            m.corazones = m.maxCorazones; // Que no pierda: interesa el tiempo largo.
            sw.start();
            m.actualizar(1 / 60);
            sonidos += m.sonidos.length;
            m.sonidos.clear();
            final r = PictureRecorder();
            pintor.pintar(Canvas(r), const Size(1600, 720), m, 1 / 60);
            r.endRecording().dispose();
            sw.stop();
            cuadros++;
            if (m.particulas.length > maxPart) maxPart = m.particulas.length;
            if (m.proyectiles.length > maxProy) maxProy = m.proyectiles.length;
            if (m.perdio || m.gano) break;
            if (k % (60 * 30) == 60 * 30 - 1) {
              linea.write('\n  ${(t).round()}s: ${(sw.elapsedMicroseconds / cuadros / 1000).toStringAsFixed(2)} ms/cuadro, '
                  'part máx $maxPart, proy máx $maxProy, sonidos/s ${(sonidos / 30).toStringAsFixed(1)}, '
                  'sprites ${pintor.sprites} (${(pintor.memoriaSprites / (1 << 20)).toStringAsFixed(1)} MB, ${pintor.creados - creados} nuevos), x=${m.x.round()}');
              creados = pintor.creados;
              sw.reset();
              cuadros = sonidos = maxPart = maxProy = 0;
            }
          }
          // ignore: avoid_print
          print(linea);
          expect(pintor.memoriaSprites, lessThan(Pintor.topeSprites + (8 << 20)), reason: 'la memoria de sprites tiene tope');
        }
      });
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}
