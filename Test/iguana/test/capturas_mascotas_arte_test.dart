// Genera build/capturas/pet_arte.png: cada mascota quieta y en tres momentos de su poder.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas/arte.dart';
import 'package:iguana/mascotas/mascotas.dart';

void main() {
  test('arte de las mascotas', () async {
    const celda = 520.0, esc = 2.6;
    final momentos = [(0.4, 0.0), (1.1, 0.0), (2.0, .72), (2.2, .50), (2.4, .30), (2.6, .12)];
    final g = ui.PictureRecorder(), c = ui.Canvas(g);
    c.drawRect(ui.Rect.fromLTWH(0, 0, celda * momentos.length, celda * mascotas.length), ui.Paint()..color = const ui.Color(0xff1a2034));
    for (final (f, m) in mascotas.indexed) {
      for (final (i, (t, a)) in momentos.indexed) {
        c.save();
        c.clipRect(ui.Rect.fromLTWH(celda * i, celda * f, celda, celda));
        c.translate(celda * i + celda * .40, celda * f + celda * .92);
        c.scale(esc);
        dibujarMascota(c, m, t, accion: a);
        c.restore();
      }
    }
    final im = await g.endRecording().toImage((celda * momentos.length).round(), (celda * mascotas.length).round());
    Directory('build/capturas').createSync(recursive: true);
    File('build/capturas/pet_arte.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  });
}
