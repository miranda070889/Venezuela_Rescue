// Fotos del mundo 11 (los Médanos de Coro) en build/capturas. Con MEDANOS=nombre1,nombre2
// solo se toman esas.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas de los médanos', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(b)))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();
      await pintor.prepararNivel(nivel11);
      final solo = Platform.environment['MEDANOS']?.split(',');

      Future<void> foto(String n, double x, {double pasos = 0, void Function(Mundo)? antes, bool hud = true}) async {
        if (solo != null && !solo.contains(n)) return;
        final m = Mundo(nivel: nivel11, mangosPrevios: 134, mascota: 'michu')
          ..x = x
          ..vx = 300
          ..fase = 2.2;
        antes?.call(m);
        for (var k = 0; k < pasos * 60; k++) {
          m.actualizar(1 / 60);
        }
        for (final g in m.iguanas) {
          g.t += g.x % 7;
        }
        final rec = PictureRecorder();
        final c = Canvas(rec);
        pintor.pintar(c, const Size(1280, 720), m, 1, hud: hud);
        pintor.pintar(c, const Size(1280, 720), m, 1 / 60, hud: hud);
        final im = await rec.endRecording().toImage(1280, 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      await foto('c1_inicio', 600);
      await foto('c2_carretera', 3250, antes: (m) => m.tiempo = avisoCarro * .8);
      await foto('c2b_cruza', 3250, antes: (m) => m.tiempo = avisoCarro + cruzaCarro * .5);
      await foto('c3_letrero', 2250, antes: (m) {
        m.postes[0]
          ..listo = true
          ..apagado = 3;
      });
      await foto('c4_oasis', 5500, pasos: .5);
      await foto('c5_peces', 9850);
      await foto('c6_hondonada', 12100, pasos: .3);
      await foto('c7_salinas', 16300);
      await foto('c10_pozos', 19300);
      await foto('c11_nada', 18800, pasos: .4, antes: (m) {
        m
          ..y = 150
          ..vx = 0;
      });
      await foto('c8_jefe', 24300, antes: (m) {
        m.enJefe = true;
        m.jefe!
          ..x = 24600
          ..estado = 'espera'
          ..reloj = 2;
      });
      await foto('c9_culebra', 2800, antes: (m) {
        final s = m.iguanas.firstWhere((i) => i.especie == 'arena');
        s
          ..estado = 'ataca'
          ..reloj = .6;
      });
      // La portada del menú (assets/menu/mundo11.webp) es un recorte de esta foto.
      await foto('mundo11', 10150, hud: false, antes: (m) {
        m.postes[3]
          ..listo = true
          ..apagado = 3;
      });
    });
  });
}
