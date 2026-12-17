// Fotos del mundo 12 (las minas de oro) en build/capturas. Con MINAS=nombre1,nombre2 solo se
// toman esas.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas de las minas', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(b)))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();
      await pintor.prepararNivel(nivel12);
      final solo = Platform.environment['MINAS']?.split(',');

      Future<void> foto(String n, double x, {double pasos = 0, void Function(Mundo)? antes, bool hud = true}) async {
        if (solo != null && !solo.contains(n)) return;
        final m = Mundo(nivel: nivel12, mangosPrevios: 134, mascota: 'michu')
          ..x = x
          ..vx = 300
          ..fase = 2.2;
        m.y = m.pisoEn(x);
        antes?.call(m);
        for (var k = 0; k < pasos * 60; k++) {
          m.actualizar(1 / 60);
        }
        for (final g in m.iguanas) {
          g.t += g.x % 7;
        }
        final rec = PictureRecorder();
        final c = Canvas(rec);
        for (var k = 0; k < 30; k++) {
          pintor.pintar(c, const Size(1280, 720), m, 1 / 60, hud: hud);
        }
        final im = await rec.endRecording().toImage(1280, 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      await foto('m1_inicio', 700);
      await foto('m2_colina', 1500, pasos: .2);
      await foto('m3_pozo', 2600);
      await foto('m4_buceo', 2800, pasos: .3, antes: (m) {
        m
          ..y = 150
          ..vx = 0;
      });
      await foto('m5_gruas', 3600, pasos: 2.6);
      await foto('m6_bancos', 7300);
      await foto('m7_bocamina', 10350);
      await foto('m8_tunel', 11500, pasos: .5);
      await foto('m9_tunel_foso', 13500, pasos: .2);
      await foto('m10_salida', 17050, pasos: .3);
      await foto('m11_arbol', 9300, pasos: 1);
      await foto('m12_jefes', 23700, pasos: 2.5, antes: (m) => m.enJefe = true);
      await foto('m13_jefes_pared', 23700, pasos: 6, antes: (m) => m.enJefe = true);
      for (final (n, y, est) in [('m14_trepa_izq', -200.0, 'trepa'), ('m15_acecha_der', -trepaRatazo, 'acecha')]) {
        await foto(n, 24000, antes: (m) {
          m.enJefe = true;
          final js = m.iguanas.where((i) => i.tipo == Tipo.jefe).toList();
          js.first
            ..x = n.endsWith('izq') ? m.paredIzqMina : m.paredDerMina
            ..y = y
            ..estado = est
            ..reloj = 9;
          js.last
            ..x = n.endsWith('izq') ? m.paredDerMina : m.paredIzqMina
            ..y = 0
            ..estado = 'espera'
            ..reloj = 9;
        });
      }
      await foto('mundo12', 2700, hud: false);
    });
  });
}
