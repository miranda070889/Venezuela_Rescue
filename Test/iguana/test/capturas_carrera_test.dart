// Fotos del mundo 9 (el camión de asfalto por Carúpano) en build/capturas.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas del camión', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(b)))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.prepararNivel(nivel9);

      Future<void> foto(String n, double tramo, {double pasos = .5, void Function(Mundo)? antes, bool hud = true, String? mascota = 'tsunami', double ancho = 1600}) async {
        final m = Mundo(nivel: nivel9, mangosPrevios: 134, mascota: mascota)
          ..x = tramo * largoTramo
          ..vx = veloCamion
          ..invul = 99;
        antes?.call(m);
        for (var k = 0; k < pasos * 60; k++) {
          m.actualizar(1 / 60);
        }
        final rec = PictureRecorder();
        final c = Canvas(rec);
        pintor.pintar(c, Size(ancho, 720), m, 1, hud: hud);
        pintor.pintar(c, Size(ancho, 720), m, 1 / 60, hud: hud);
        final im = await rec.endRecording().toImage(ancho.round(), 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      final args = Platform.environment['SOLO'];
      bool quiero(String n) => args == null || args.split(',').contains(n);
      if (quiero('c1')) await foto('c1_colonial', 30);
      if (quiero('c2')) await foto('c2_parada', 112, pasos: .3);
      if (quiero('c3')) {
        await foto('c3_asfaltando', 113, antes: (m) => m.entrada.salto = true, pasos: .5);
      }
      if (quiero('c4')) await foto('c4_comercial', 330, mascota: 'michu');
      if (quiero('c5')) await foto('c5_malecon', 610);
      if (quiero('c6')) await foto('c6_barrio', 880);
      if (quiero('c7')) await foto('c7_monte', 1120, pasos: 1);
      if (quiero('c8')) await foto('c8_curva', 1565, pasos: .3);
      if (quiero('c9')) await foto('c9_rocas', 1900, pasos: 4);
      if (quiero('c10')) await foto('c10_zamuros', 130, pasos: 1.3);
      if (quiero('c11')) await foto('mundo9', 640, hud: false, ancho: 1152);
      if (quiero('c12')) await foto('c12_cruce', 182);
      if (quiero('c13')) await foto('c13_santarosa', 186);
      if (quiero('c13')) await foto('c13b_santarosa', 202);
      if (quiero('c14')) await foto('c14_bermudez', 452);
      if (quiero('c14')) await foto('c14b_bermudez', 462);
      if (quiero('c14')) await foto('c14c_portico', 436);
      if (quiero('c15')) await foto('c15_paseo', 590);
      if (quiero('c16')) await foto('c16_zamuros', 86);
      if (quiero('c16')) await foto('c16b_zamuros', 99);
      if (quiero('c17')) {
        // El deportivo, recién pasando al jugador por el carril de al lado.
        await foto('c17_deportivo', 640, pasos: 1.6, antes: (m) {
          m.y = -350;
          m.carrera!
            ..buses.clear()
            ..deportivo.estado = 'corre'
            ..deportivo.z = m.x - 1500
            ..deportivo.velo = veloAlcance
            ..deportivo.carril = 350
            ..deportivo.lado = 350;
        });
      }
    });
  });
}
