// Fotos del mundo 8 (el zoológico) y de los retoques de Maracaibo en build/capturas.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas del zoológico', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(b)))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();

      Future<void> foto(String n, Nivel nivel, double x, {double pasos = 0, void Function(Mundo)? antes, bool hud = true, String? mascota = 'michu'}) async {
        final m = Mundo(nivel: nivel, mangosPrevios: 134, mascota: mascota)
          ..x = x
          ..montado = x >= (nivel.muelle ?? -1e9)
          ..vx = 300
          ..fase = 2.2;
        antes?.call(m);
        for (var k = 0; k < pasos * 60; k++) {
          m.actualizar(1 / 60);
        }
        for (final g in m.iguanas) {
          g.t += g.x % 7;
        }
        await pintor.prepararNivel(nivel);
        final rec = PictureRecorder();
        final c = Canvas(rec);
        pintor.pintar(c, const Size(1280, 720), m, 1, hud: hud);
        pintor.pintar(c, const Size(1280, 720), m, 1 / 60, hud: hud);
        final im = await rec.endRecording().toImage(1280, 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      await foto('z1_entrada', nivel8, 400);
      await foto('z2_jaula', nivel8, 2100, antes: (m) {
        m.postes[0].dormidos.addAll(['iguana', 'iguana']);
      });
      await foto('z3_monos', nivel8, 3300);
      await foto('z4_guacamayas', nivel8, 5600, pasos: 1.2);
      await foto('z5_laguna', nivel8, 7750);
      await foto('z6_dormido', nivel8, 3300, antes: (m) {
        final mono = m.iguanas.firstWhere((i) => i.tipo == Tipo.mono && i.x > 3400);
        mono
          ..vida = 0
          ..caida = 1.3;
      });
      await foto('z7_caimanes', nivel8, 12150, antes: (m) {
        final c = m.iguanas.firstWhere((i) => i.tipo == Tipo.caiman);
        c
          ..estado = 'muerde'
          ..y = -120
          ..x = 12350
          ..dir = -1
          ..boca = 1;
      });
      await foto('z8_tigres', nivel8, 14500, antes: (m) {
        m.iguanas.firstWhere((i) => i.especie == 'tigre').estado = 'agazapa';
      });
      await foto('z9_leones', nivel8, 16900);
      await foto('z10_jefe', nivel8, 19500, antes: (m) {
        m.enJefe = true;
      });
      await foto('z11_jefe_cansado', nivel8, 19700, antes: (m) {
        m.enJefe = true;
        m.jefe!
          ..x = 20100
          ..y = 0
          ..estado = 'mareada'
          ..reloj = 2;
      });
      await foto('mundo8', nivel8, 7600, hud: false);
      // Maracaibo: la escultura, el lago verde junto al muelle y el lago azul al vencer a Barrilón.
      await foto('m1_plaza', nivel7, -2900);
      await foto('m2_muelle', nivel7, -250);
      await foto('m3_lago_limpio', nivel7, 32100, antes: (m) {
        m.enJefe = true;
        m.gano = true;
        m.ganoT = 4;
        for (final p in m.postes) {
          p
            ..listo = true
            ..apagado = 9;
        }
        m.jefe!
          ..vida = 0
          ..caida = 2;
      });
    });
  });
}
