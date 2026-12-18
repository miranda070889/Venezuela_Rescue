// Genera build/capturas/fenix.png: el Fénix de cerca (aleteando, usando su poder, de espaldas),
// su aura, la resurrección y sus bolas de fuego, para revisar cómo se ve.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_base.dart';
import 'package:iguana/arte_fenix.dart';

void main() {
  testWidgets('capturas del Fénix', (tester) async {
    await tester.runAsync(() async {
      const e = 2.0, w = 290.0, h = 290.0;
      final rec = PictureRecorder();
      final c = Canvas(rec)..drawColor(const Color(0xff7fb0d8), BlendMode.src);
      for (var k = 0; k < 8; k++) {
        c
          ..save()
          ..translate((k % 4) * w * e + 160 * e, (k ~/ 4) * h * e + 272 * e)
          ..scale(e);
        final t = 1.3 + k * .31;
        if (k < 6) {
          dibujarAuraFenix(c, t, fuerza: k == 5 ? 1.8 : 1);
          dibujarFenix(Pincel(c, 1), aleteo: k < 4 ? k / 4 : .2, accion: k == 5 ? 1 : 0);
        } else if (k == 6) {
          dibujarAuraFenix(c, t);
          dibujarFenixEspalda(Pincel(c, 1), aleteo: .2);
        } else {
          c.translate(0, -120);
          dibujarRenacer(c, t, .6);
          for (var i = 0; i < 8; i++) {
            c
              ..save()
              ..rotate(i / 8 * 2 * pi)
              ..translate(110, 0);
            dibujarFuegoFenix(c, .3 + i * .05);
            c.restore();
          }
        }
        c.restore();
      }
      final im = await rec.endRecording().toImage((4 * w * e).round(), (2 * h * e).round());
      Directory('build/capturas').createSync(recursive: true);
      File('build/capturas/fenix.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
    });
  });
}
