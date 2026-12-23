// Genera build/capturas/gr_*.png: la granada en la mano, lanzada, encendida, y la explosión cuadro a cuadro.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas de la granada', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      for (final ojos in [false, true]) {
        final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], escenario: Escenario.calle);
        if (ojos) pintor.cambiarVista();
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], objetos: Objetos(3));
        void corre(double s) {
          for (var t = 0.0; t < s - 1e-6; t += 1 / 60) {
            c.paso(1 / 60);
            c.sucesos.forEach(pintor.suceso);
            c.sucesos.clear();
            pintor.cuadro(c, 1 / 60);
          }
        }

        corre(segundosPresentacion + .2);
        c.yo.x = -1;
        c.rival.x = .9;
        c.yo.lleva = Objeto(900, Arma.granada)..sitio = Sitio.mano;
        c.objetos!.lista.add(c.yo.lleva!);
        corre(.9);
        const w = 640.0, h = 360.0, cols = 4;
        // Cuánto pasa antes de cada foto.
        const pasos = [.0, .24, .20, .15, .25, 1.4, .30, .05, .05, .08, .12, .20, .30, .50, .60, 1.2];
        final rec = PictureRecorder(), k = Canvas(rec), reloj = Stopwatch();
        for (final (i, s) in pasos.indexed) {
          if (i == 1) c.lanzar(c.yo, Golpe.jab);
          if (i == 6) {
            while (c.objetos!.por(900)!.sitio != Sitio.roto) {
              corre(1 / 60);
            }
            corre(2 / 60);
          } else {
            corre(s);
          }
          k
            ..save()
            ..translate(i % cols * w, i ~/ cols * h);
          reloj
            ..reset()
            ..start();
          pintor.pintar(k, const Size(w, h), c);
          // ignore: avoid_print
          if (!ojos) print('foto $i: ${reloj.elapsedMilliseconds} ms');
          k.restore();
        }
        final im = await rec.endRecording().toImage((w * cols).toInt(), (h * (pasos.length / cols).ceil()).toInt());
        File('build/capturas/gr_${ojos ? 'ojos' : 'lado'}.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        pintor.soltar();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 2)));
}
