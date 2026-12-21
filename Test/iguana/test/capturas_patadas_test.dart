// Genera build/capturas/pt_*.png: las patadas de la pelea callejera, paso a paso (al cuerpo y a la
// cabeza), con los dos más disparejos de estatura.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas de las patadas', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], escenario: Escenario.calle);
      void corre(Combate c, double s) {
        for (var t = 0.0; t < s; t += 1 / 60) {
          c.paso(1 / 60);
          c.sucesos
            ..forEach(pintor.suceso)
            ..clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      const w = 800.0, h = 480.0, fases = [.25, .60, .85, 1.02, 1.5, 2.1];
      for (final ojos in [false, true]) {
        if (ojos) pintor.cambiarVista();
        for (final g in Golpe.values.where((g) => g.patada)) {
          final rec = PictureRecorder(), k = Canvas(rec);
          // Filas: a la cabeza y al cuerpo, del jugador y del rival.
          for (final (fila, (mio, cuerpo)) in const [(true, false), (true, true), (false, false), (false, true)].indexed) {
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
              k
                ..save()
                ..translate(i * w / 2, fila * h / 2)
                ..scale(.5);
              pintor.pintar(k, const Size(w, h), c);
              k.restore();
            }
          }
          final im = await rec.endRecording().toImage((w * fases.length) ~/ 2, h.toInt() * 2);
          File('build/capturas/pt_${g.name}${ojos ? '_ojos' : ''}.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
          im.dispose();
        }
      }
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
