// Fotos del mundo del vuelo en build/capturas, para revisar cómo se ve.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas del vuelo', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();

      Future<void> foto(String n, double x, {double y = -250, int listos = 0, bool aire = true, void Function(Mundo)? antes, bool hud = true}) async {
        final m = Mundo(nivel: nivel5, mangosPrevios: 134)
          ..x = x
          ..y = y
          ..vx = veloCrucero
          ..avisoT = 0
          ..enJefe = x > nivel5.inicioJefe;
        if (aire) m.despegue = -1;
        for (final p in m.postes.take(listos)) {
          p
            ..listo = true
            ..apagado = 2;
        }
        antes?.call(m);
        pintor.camX = 0;
        final lejos = Mundo(nivel: nivel2)..x = 15000;
        pintor.pintar(Canvas(PictureRecorder()), const Size(1280, 720), lejos, .016);
        final rec = PictureRecorder();
        pintor.pintar(Canvas(rec), const Size(1280, 720), m, .9, hud: hud);
        final im = await rec.endRecording().toImage(1280, 720);
        File('${dir.path}/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      }

      void acercar(Mundo m, Tipo t, double dx, double y) {
        for (final i in m.iguanas.where((i) => i.tipo == t && (i.x - m.x).abs() < 1500).take(1)) {
          i
            ..x = m.x + dx
            ..y = y
            ..dir = -1;
        }
      }

      final p = nivel5.postes;
      await foto('v01_pista', 300, y: 0, aire: false);
      await foto('v02_despegue', 1500, y: -120);
      await foto('v03_mar', 3400);
      await foto('v04_sabana', 4700, antes: (m) => acercar(m, Tipo.zamuro, 380, -330));
      await foto('v05_incendio', p[0] - 120, y: -300, antes: (m) {
        m.postes[0].progreso = .34;
        m.proyectiles.add(Proyectil(TipoProy.agua, p[0] - 60, -190, 120, 500)..t = .4);
      });
      await foto('v06_canaima', 7100, listos: 1);
      await foto('v07_roraima', 10200, listos: 2);
      await foto('v08_angel', 12900, listos: 3, antes: (m) => acercar(m, Tipo.murcielago, 400, -300));
      await foto('v09_cataratas', 15600, listos: 4);
      await foto('v10_apagado', p[2] + 100, listos: 3);
      await foto('v10b_incendio', p[4] - 80, y: -330, listos: 4);
      await foto('v11_rios', 18700, listos: 5);
      await foto('v12_obstaculo', nivel5.obstaculos[8].x - 400, listos: 6);
      await foto('v13_amazonas', 18200, listos: 5, antes: (m) => acercar(m, Tipo.mono, 300, -300));
      await foto('v14_quemado', 21700, listos: 6);
      await foto('v15_jefe', 24300, listos: 7, antes: (m) {
        m.jefe!
          ..x = 24800
          ..y = -250
          ..dir = -1
          ..estado = 'fuego'
          ..boca = 1;
        m.proyectiles
          ..add(Proyectil(TipoProy.llama, 24550, -280, -400, 20))
          ..add(Proyectil(TipoProy.tornado, 24350, -60, -300, 0));
      });
      await foto('v16_jefe', 24300, listos: 7, antes: (m) {
        m.jefe!
          ..x = 24700
          ..y = -260
          ..dir = -1
          ..vida = 30
          ..estado = 'tornado'
          ..reloj = .4;
        m.proyectiles.add(Proyectil(TipoProy.llama, 24400, -500, 0, 0, espera: 1));
      });
      await foto('mundo_vuelo', 12900, y: -300, listos: 3, hud: false, antes: (m) => m.iguanas.removeWhere((i) => i.tipo == Tipo.murcielago));
    });
  });
}
