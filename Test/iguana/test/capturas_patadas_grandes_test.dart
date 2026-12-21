// Genera build/capturas/pg_*.png: el instante de cada patada, de cuerpo entero y en grande, para
// revisar que las piernas y los brazos se doblen como deben.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas grandes de las patadas', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], escenario: Escenario.calle);
      void corre(Combate c, double s) {
        for (var t = 0.0; t < s; t += 1 / 60) {
          c.paso(1 / 60);
          c.sucesos.clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      const w = 640.0, h = 640.0, fases = [.30, .60, .85, 1.02, 1.6];
      for (final g in Golpe.values.where((g) => g.patada)) {
        final rec = PictureRecorder(), k = Canvas(rec);
        for (final (fila, (mio, cuerpo)) in const [(true, false), (false, true)].indexed) {
          final c = Combate(mio: peleadores[0], suyo: peleadores[1]);
          corre(c, segundosPresentacion + .4);
          c.yo.x = -.46;
          c.rival.x = .46;
          corre(c, .8);
          final b = mio ? c.yo : c.rival;
          c.lanzar(b, g, cuerpo: cuerpo);
          for (final (i, f) in fases.indexed) {
            while (b.golpe != null && b.tGolpe < g.impacto * f) {
              corre(c, 1 / 120);
            }
            // Más lejos y más abajo que en el juego: que se vean los pies.
            pintor.camara.lista();
            final o = pintor.camara.o, z = pintor.camara.marco.ez;
            pintor.camara.o = o - z * .9 - pintor.camara.marco.ey * .42;
            k
              ..save()
              ..translate(i * w, fila * h);
            pintor.pintar(k, const Size(w, h), c);
            k.restore();
            pintor.camara.o = o;
          }
        }
        final im = await rec.endRecording().toImage((w * fases.length).toInt(), h.toInt() * 2);
        File('build/capturas/pg_${g.name}.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
