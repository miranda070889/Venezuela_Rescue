// Genera build/capturas/cp_*.png: tiras de cuadros seguidos al trepar, bajar de la placa, usar la escalera y pasar por
// las puertas, para ver que en los cambios de área no salgan rayas negras ni paredes cruzadas.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

/// Nombre, de dónde sale, por dónde pasa, si trepa, y cada cuántos cuadros se toma uno.
const tiras = <(String, (double, double, int), List<(double, double)>, bool, int)>[
  ('trepar', (-2.9, 13.6, 1), [(-2.9, 15.45), (-2.9, 18.5)], true, 10),
  ('bajar', (-2.9, 18.5, 2), [(-2.9, 14.0), (-1.0, 13.0)], false, 10),
  ('escaleraSube', (2.6, 5.4, 0), [(1.6, 5.6), (1.6, 6.95), (3.12, 6.95), (3.12, 11.5), (3.12, 14.0)], false, 16),
  ('pasilloPatio', (3.12, 13.0, 1), [(3.12, 15.55), (0, 15.4), (-2.5, 13.5)], false, 14),
  ('entrar', (.8, 9.4, 0), [(-.5, 9.4), (-1.6, 9.4), (-1.55, 12.9), (1.4, 13.2)], false, 14),
  ('salir', (-2.0, 9.4, 0), [(.8, 9.4), (.8, 4.0)], false, 12),
  ('escaleraBaja', (3.12, 13.0, 1), [(3.12, 7.0), (2.0, 7.0), (.8, 6.0)], false, 16),
  ('cuarto', (.6, 15.6, 0), [(-.5, 15.62), (-2.0, 15.62), (-2.6, 16.2)], false, 10),
  ('camaA', (-1.7, 15.7, 0), [(-2.4, 17.0), (-4.2, 17.7), (-3.6, 16.0)], false, 8),
  ('camaB', (2.4, 20.4, 0), [(1.6, 22.2), (-.2, 22.3), (0, 20.7)], false, 8),
  ('oficina', (-.1, 16.8, 0), [(-.1, 19.38), (1.6, 19.38), (2.6, 20.6)], false, 12),
];

void main() {
  testWidgets('tiras de los cambios de área', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      const tam = Size(640, 288), cols = 5, filas = 5;
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], otro: peleadores[4], escenario: Escenario.casa);
      for (final (n, (x, z, piso), ruta, trepa, cada) in tiras) {
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], mas: [peleadores[4]], casa: true, correr: true, semilla: 5, objetos: Objetos(5))..cambiarFase(Fase.pelea, 1, 90);
        for (final (i, q) in c.otros.indexed) {
          q
            ..x = 11.5 - i * 21
            ..z = -4
            ..alto = 0;
        }
        c.yo
          ..x = x
          ..z = z
          ..alto = alturaDePiso(x, z, piso)
          ..giro = atan2(ruta[0].$1 - x, ruta[0].$2 - z);
        for (var i = 0; i < 50; i++) {
          c.paso(1 / 60);
          pintor.cuadro(c, 1 / 60);
        }
        final rec = PictureRecorder(), k = Canvas(rec);
        var paso = 0, tomas = 0, peor = 0;
        for (var i = 0; i < cada * cols * filas; i++) {
          if (paso < ruta.length) {
            final dx = ruta[paso].$1 - c.yo.x, dz = ruta[paso].$2 - c.yo.z, l = sqrt(dx * dx + dz * dz);
            if (l < .15) {
              paso++;
              if (trepa && paso == 1) c.treparMuro(c.yo);
            } else {
              c.moverHacia(c.yo, dx / l * .9, dz / l * .9);
              final p = c.puertaCerca(c.yo);
              if (p != null && c.puertaCerrada(p)) c.moverPuerta(c.yo);
            }
          } else {
            c.moverHacia(c.yo, 0, 0);
          }
          c.paso(1 / 60);
          pintor.cuadro(c, 1 / 60);
          if (i % cada == 0) {
            k
              ..save()
              ..translate((tomas % cols) * tam.width, (tomas ~/ cols) * tam.height)
              ..clipRect(Offset.zero & tam);
            pintor.pintar(k, tam, c);
            k.restore();
            peor = max(peor, pintor.verticesCalle);
            tomas++;
          }
        }
        final im = await rec.endRecording().toImage(640 * cols, 288 * filas);
        File('build/capturas/cp_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        // ignore: avoid_print
        print('$n: llegó a ${c.yo.x.toStringAsFixed(1)}, ${c.yo.alto.toStringAsFixed(1)}, ${c.yo.z.toStringAsFixed(1)} ($paso de ${ruta.length}); $peor vértices');
      }
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
