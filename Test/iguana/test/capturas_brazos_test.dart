// Genera build/capturas/br_*.png: los golpes con objetos, de cerca y paso a paso, para revisar que los
// brazos y las muñecas se doblen como deben.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas de los brazos con objetos', (tester) async {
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

      const w = 520.0, h = 500.0, fases = [.0, .30, .58, .82, 1.02, 1.35, 1.8];
      for (final (n, a, golpes) in const [('bate', Arma.bate, [Golpe.jab, Golpe.recto]), ('llave', Arma.llave, [Golpe.jab, Golpe.recto])]) {
        final rec = PictureRecorder(), k = Canvas(rec);
        var fila = 0;
        for (final g in golpes) {
          for (final mio in [true, false]) {
            final c = Combate(mio: peleadores[0], suyo: peleadores[1], objetos: Objetos(3));
            corre(c, segundosPresentacion + .4);
            c.yo.x = -.46;
            c.rival.x = .46;
            final b = mio ? c.yo : c.rival;
            b
              ..lleva = (Objeto(900, a)..sitio = Sitio.mano)
              ..ultimaArma = a;
            corre(c, .8);
            c.lanzar(b, g);
            final suyo = b.golpe!;
            for (final (i, f) in fases.indexed) {
              while (b.golpe != null && b.tGolpe < suyo.impacto * f) {
                corre(c, 1 / 120);
              }
              pintor.camara.lista();
              final o = pintor.camara.o, m = pintor.camara.marco;
              pintor.camara.o = o + m.ez * .75 + m.ey * .10;
              k
                ..save()
                ..translate(i * w, fila * h);
              pintor.pintar(k, const Size(w, h), c);
              k.restore();
              pintor.camara.o = o;
            }
            fila++;
          }
        }
        final im = await rec.endRecording().toImage((w * fases.length).toInt(), h.toInt() * fila);
        File('build/capturas/br_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
