// Fotos del mundo 13 (el basurero) en build/capturas. Con BASURA=nombre1,nombre2 solo se
// toman esas.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas del basurero', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(b)))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();
      await pintor.prepararNivel(nivel13);
      final solo = Platform.environment['BASURA']?.split(',');

      Future<void> foto(String n, double x, {double pasos = 0, void Function(Mundo)? antes, bool hud = true}) async {
        if (solo != null && !solo.contains(n)) return;
        final m = Mundo(nivel: nivel13, mangosPrevios: 134, mascota: 'michu')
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
        // Los primeros cuadros solo acomodan la cámara: no se guardan (pintarlos todos es lento).
        final previa = PictureRecorder(), cp = Canvas(previa);
        for (var k = 0; k < 29; k++) {
          pintor.pintar(cp, const Size(1280, 720), m, 1 / 60, hud: hud);
        }
        previa.endRecording().dispose();
        final rec = PictureRecorder();
        pintor.pintar(Canvas(rec), const Size(1280, 720), m, 1 / 60, hud: hud);
        final im = await rec.endRecording().toImage(1280, 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      void sinEnemigos(Mundo m) => m.iguanas.removeWhere((i) => i.tipo != Tipo.jefe);
      await foto('b01_puente', 420, pasos: 1);
      await foto('b02_punto1', 1500, pasos: .1, antes: (m) => m.camion.x = 1720);
      await foto('b03_tiro', 1500, antes: (m) {
        m
          ..camion.x = 1930
          ..bolsas.first.donde = DondeBolsa.mano;
      });
      for (final (n, x) in const [('b04_fuente', 3900.0), ('b05_negro', 6150.0), ('b06_plaza', 8300.0), ('b07_palacio_izq', 10000.0), ('b08_palacio', 10900.0), ('b09_calle', 11850.0), ('b10_musica', 13450.0), ('b11_esquina', 14950.0), ('b12_comercio', 16550.0), ('b13_mujer', 18450.0), ('b14_museo', 20300.0), ('b15_barrio', 22150.0)]) {
        await foto(n, x, antes: (m) => m.camion.x = x + (n.codeUnitAt(2).isEven ? -330 : 420));
      }
      await foto('b16_techo', 6000, pasos: .5, antes: (m) {
        m
          ..camion.x = 5990
          ..vx = 0
          ..y = techoAseo - 30;
      });
      for (final (n, est, y, reloj) in const [
        ('b20_jefe', 'espera', -190.0, 3.0), ('b21_embiste', 'embiste', -92.0, -.1), ('b22_mareado', 'mareada', 0.0, 2.0), ('b23_picada', 'picada', -390.0, .3), ('b24_aletea', 'aletea', -120.0, .6),
      ]) {
        await foto(n, 24200, antes: (m) {
          m.enJefe = true;
          sinEnemigos(m);
          m.jefe!
            ..x = n == 'b23_picada' ? 24200 : 24560
            ..y = y
            ..dir = -1
            ..estado = est
            ..reloj = reloj
            ..vida = n == 'b24_aletea' ? 10 : 62;
        });
      }
      await foto('b25_lluvia', 24200, pasos: 5, antes: (m) => m.enJefe = true);
      await foto('mundo13', 1480, hud: false, antes: (m) {
        m
          ..camion.x = 1900
          ..bolsas.first.donde = DondeBolsa.mano;
      });
    });
  });
}
