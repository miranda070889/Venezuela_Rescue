// Genera build/capturas/cerberus.png: Cerberus quieto, atacando y su llamarada.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas/arte_cerberus.dart';
import 'package:iguana/mascotas/pincel.dart';

void main() {
  test('arte de Cerberus', () async {
    const celda = 560.0, esc = 2.6;
    final momentos = [(0.4, 0.0, false), (2.3, 0.0, false), (2.0, .80, false), (2.2, .55, false), (2.4, .35, true)];
    final g = ui.PictureRecorder(), c = ui.Canvas(g);
    c.drawRect(ui.Rect.fromLTWH(0, 0, celda * momentos.length, celda), ui.Paint()..color = const ui.Color(0xff1a2034));
    for (final (i, (t, a, fuego)) in momentos.indexed) {
      c.save();
      c.clipRect(ui.Rect.fromLTWH(celda * i, 0, celda, celda));
      c.translate(celda * i + celda * (fuego ? .2 : .5), celda * .9);
      c.scale(fuego ? 1.4 : esc);
      dibujarAuraCerberus(c, t, fuerza: 1 + a * .8);
      dibujarCerberus(Pincel(c), t: t, accion: a);
      if (fuego) dibujarLlamaradaCerberus(c, t, .5, alcance: 240);
      if (i == 1) {
        for (final b in bocasCerberus) {
          c.drawCircle(b, 2, ui.Paint()..color = const ui.Color(0xff00ffff));
        }
        c.drawRect(cajaCerberus, ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..color = const ui.Color(0x8800ffff));
      }
      c.restore();
    }
    final im = await g.endRecording().toImage((celda * momentos.length).round(), celda.round());
    Directory('build/capturas').createSync(recursive: true);
    File('build/capturas/cerberus.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  });
}
