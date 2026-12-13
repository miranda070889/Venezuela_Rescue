// Fotos del mundo 7 (el lago) en build/capturas, para revisar cómo se ve.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas del lago', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(b)))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);

      Future<void> foto(String n, double x, {double y = 0, int limpias = 0, double t = 1, void Function(Mundo)? antes, bool hud = true, String? mascota = 'michu'}) async {
        final m = Mundo(nivel: nivel7, mangosPrevios: 134, mascota: mascota)
          ..x = x
          ..y = y
          ..vx = 430
          ..fase = 2.2
          ..suelo = y == 0;
        for (var i = 0; i < limpias; i++) {
          m.postes[i]
            ..listo = true
            ..apagado = 3;
        }
        // Unos pasos de juego para que todo tome su sitio.
        antes?.call(m);
        for (final g in m.iguanas) {
          g.t = g.x % 7;
        }
        final pintor = Pintor();
        await pintor.cargar();
        await pintor.prepararNivel(nivel7);
        final rec = PictureRecorder();
        final c = Canvas(rec);
        pintor.pintar(c, const Size(1280, 720), m, t, hud: hud);
        final im = await rec.endRecording().toImage(1280, 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      await foto('l1_inicio', 220);
      await foto('l2_bajo_puente', 2950);
      await foto('l3_puente_lejos', 4500, y: -150, antes: (m) => m.vy = -300);
      await foto('l4_mancha', 3550, antes: (m) => m.postes[0].progreso = .5);
      await foto('l5_limpia', 7300, limpias: 1);
      await foto('l6_petroleo', 11000, limpias: 2);
      await foto('l7_palafitos', 13300, limpias: 3, mascota: 'tsunami');
      await foto('l8_catatumbo', 18000, limpias: 4, antes: (m) {
        m.rayoFondoT = .03;
        m.proyectiles.add(Proyectil(TipoProy.rayo, 18300, 0, 0, 0, espera: .6));
      });
      await foto('l9_catatumbo2', 20300, limpias: 5, antes: (m) {
        m.rayoFondoT = .1;
        final s = m.iguanas.firstWhere((g) => g.tipo == Tipo.tiburon && g.x == 20500);
        s
          ..estado = 'asoma'
          ..reloj = duraAsoma * .5
          ..x = 20600
          ..boca = 1
          ..dir = -1;
      });
      await foto('l10_castillo', 24300, limpias: 5);
      await foto('l11_arco', 25350, limpias: 6);
      await foto('l12_jefe', 28500, limpias: 7, antes: (m) {
        m.enJefe = true;
        m.jefe!
          ..x = 29000
          ..y = 0
          ..estado = 'barriles'
          ..reloj = .2
          ..dir = -1;
        m.proyectiles.add(Proyectil(TipoProy.barril, 28750, -380, -200, -100));
      });
      await foto('l13_tanque', 19500, limpias: 5);
      await foto('mundo7', 13700, limpias: 3, hud: false);
    });
  });
}
