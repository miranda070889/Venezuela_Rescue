// Genera build/capturas/objetos.png: el héroe en grande con zapatos, guantes, bolsos y
// alas en 3D, para revisar cómo se ven puestos.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_atuendo.dart';
import 'package:iguana/arte_base.dart';
import 'package:iguana/arte_cascos.dart';
import 'package:iguana/arte_personajes.dart';
import 'package:iguana/catalogo.dart';

void main() {
  testWidgets('capturas de objetos', (tester) async {
    await tester.runAsync(() async {
      await cargarCascos();
      final fotos = <(Atuendo, double, double)>[
        (vestir(const {}), 0, 0),
        (vestir(const {}), 1, .3),
        (vestir(const {}, nina: true), 0, 0),
        (vestir(const {}, nina: true), 1, .55),
        // Cada uno puede ser una combinación: «bol_angel+peinado_lacio».
        for (final ids in (Platform.environment['OBJETOS'] ?? 'sueter_rayo,bot_oro,ves_rosado,doctora,bol_morral,bol_cohete').split(','))
          for (final nina in [false, true])
            if (ids.split('+').every((id) => articulo(id)!.para(nina)))
              (vestir({for (final id in ids.split('+')) articulo(id)!.ranura: id}, nina: nina), nina ? 1.0 : 0.0, .8),
      ];
      const e = 3.0, w = 170.0, h = 230.0;
      final rec = PictureRecorder();
      final c = Canvas(rec)..drawColor(const Color(0xff9cc8a8), BlendMode.src);
      for (final (k, (a, correr, t)) in fotos.indexed) {
        c
          ..save()
          ..translate((k % 6) * w * e + 70 * e, (k ~/ 6) * h * e + 190 * e)
          ..scale(e);
        dibujarHeroe(Pincel(c, 1), fase: 2.2 + k, correr: correr, suelo: true, vy: 0, apunta: 0, t: t + k * .37, atuendo: a);
        c.restore();
      }
      final filas = (fotos.length + 5) ~/ 6;
      final im = await rec.endRecording().toImage((6 * w * e).round(), (filas * h * e).round());
      Directory('build/capturas').createSync(recursive: true);
      File('build/capturas/objetos.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
    });
  });
}
