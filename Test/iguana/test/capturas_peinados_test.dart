// Genera build/capturas/peinados.png: cada peinado de cerca (quieto y corriendo, y con gorra),
// para revisar cómo se ve el pelo. PELO=rubio cambia el color (ver coloresRostro).
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_atuendo.dart';
import 'package:iguana/arte_base.dart';
import 'package:iguana/arte_cascos.dart';
import 'package:iguana/arte_peinados.dart';
import 'package:iguana/arte_personajes.dart';
import 'package:iguana/arte_rostro.dart';
import 'package:iguana/catalogo.dart';

void main() {
  testWidgets('capturas de peinados', (tester) async {
    await tester.runAsync(() async {
      await cargarCascos();
      await cargarPeinados();
      final color = coloresRostro.firstWhere((c) => c.$1 == (Platform.environment['PELO'] ?? 'castano')).$3;
      final fotos = <(Atuendo, double, double)>[];
      for (final nina in [false, true]) {
        for (final pe in nina ? peinadosNina : peinadosNino) {
          Atuendo a(String cabeza) => vestir(const {}, nina: nina)
            ..cabeza = cabeza
            ..peinado = pe
            ..pelo = color;
          fotos
            ..add((a('pelo'), 0, 0))
            ..add((a('pelo'), 1, .4))
            ..add((a('gorra'), 0, 0));
        }
      }
      const e = 5.0, w = 84.0, h = 112.0, cols = 6;
      final rec = PictureRecorder();
      final c = Canvas(rec)..drawColor(const Color(0xff9cc8a8), BlendMode.src);
      for (final (k, (a, correr, t)) in fotos.indexed) {
        c
          ..save()
          ..clipRect(Rect.fromLTWH((k % cols) * w * e, (k ~/ cols) * h * e, w * e, h * e))
          ..translate((k % cols) * w * e + 40 * e, (k ~/ cols) * h * e + 162 * e)
          ..scale(e);
        dibujarHeroe(Pincel(c, 1), fase: 2.2, correr: correr, suelo: true, vy: 0, apunta: 0, t: t, atuendo: a);
        c.restore();
      }
      final filas = (fotos.length + cols - 1) ~/ cols;
      final im = await rec.endRecording().toImage((cols * w * e).round(), (filas * h * e).round());
      Directory('build/capturas').createSync(recursive: true);
      File('build/capturas/peinados.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
    });
  });
}
