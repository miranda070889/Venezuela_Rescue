// Genera build/capturas/drago.png: Drago de cerca (aleteando, echando su aliento) y las
// bocanadas de su gas radiactivo, para revisar cómo se ve.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_base.dart';
import 'package:iguana/arte_drago.dart';

void main() {
  testWidgets('capturas de Drago', (tester) async {
    await tester.runAsync(() async {
      const e = 3.0, w = 230.0, h = 170.0;
      final rec = PictureRecorder();
      final c = Canvas(rec)..drawColor(const Color(0xff7fb0d8), BlendMode.src);
      final poses = [(0.0, 0.0), (.25, 0.0), (.5, 0.0), (.75, 0.0), (.1, .95), (.3, .6)];
      for (final (k, (aleteo, accion)) in poses.indexed) {
        c
          ..save()
          ..translate((k % 3) * w * e + 125 * e, (k ~/ 3) * h * e + 140 * e)
          ..scale(e);
        final t = 1.3 + k * .7;
        dibujarAuraDrago(c, t, fuerza: 1 + accion * .8);
        dibujarDrago(Pincel(c, 1), aleteo: aleteo, accion: accion, t: t);
        dibujarAlientoDrago(c, t, accion > 0 ? 1 - accion : .35, fuerte: accion);
        c.restore();
      }
      // Las ráfagas: tres líneas en diagonal, dos veces.
      for (var r = 0; r < 2; r++) {
        for (var l = -1; l <= 1; l++) {
          final a = l * .34, d = 150.0 + r * 120;
          c
            ..save()
            ..translate(80 * e + cos(a) * d * e, 2 * h * e + 90 * e + sin(a) * d * e)
            ..scale(e)
            ..rotate(a);
          dibujarGasDrago(c, .4 + r * .3 + l * .1);
          c.restore();
        }
      }
      final im = await rec.endRecording().toImage((3 * w * e).round(), (2 * h * e + 190 * e).round());
      Directory('build/capturas').createSync(recursive: true);
      File('build/capturas/drago.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      expect(pi, isPositive);
    });
  });
}
