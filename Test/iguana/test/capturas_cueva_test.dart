// Fotos del mundo de la cueva en build/capturas, para revisar cómo se ve.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas de la cueva', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();

      Future<void> foto(String n, double x, {int apagadas = 0, double y = 0, void Function(Mundo)? antes, bool hud = true, double ancho = 1280}) async {
        final m = Mundo(nivel: nivel1, mangosPrevios: 134)
          ..x = x
          ..y = y
          ..vx = 330
          ..fase = 2.2
          ..avisoT = 0
          ..dentro = x > 5500
          ..dentroT = 9
          ..enJefe = x > nivel1.inicioJefe;
        for (final p in m.postes.take(apagadas)) {
          p
            ..listo = true
            ..luz = 1;
        }
        for (final g in m.guacharos) {
          if (g.corneta.listo) g.sueno = 1;
        }
        antes?.call(m);
        pintor.camX = 0;
        // Primero lejos, para que la cámara salte a su sitio.
        final lejos = Mundo(nivel: nivel2)..x = x > 9000 ? 300 : 15000;
        pintor.pintar(Canvas(PictureRecorder()), Size(ancho, 720), lejos, .016);
        final rec = PictureRecorder();
        pintor.pintar(Canvas(rec), Size(ancho, 720), m, .9, hud: hud);
        final im = await rec.endRecording().toImage(ancho.round(), 720);
        File('${dir.path}/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      }

      await foto('c1_plaza', 300);
      await foto('c2_bus', 1400);
      await foto('c3_bosque', 2150, antes: (m) {
        for (final i in m.iguanas.where((i) => i.tipo == Tipo.serpiente)) {
          i
            ..y = yMordida
            ..boca = 1
            ..estado = 'ataca'
            ..dir = 1;
        }
        for (final i in m.iguanas.where((i) => i.tipo == Tipo.mono)) {
          i
            ..reloj = .1
            ..dir = -1;
        }
        m.proyectiles.add(Proyectil(TipoProy.piedra, 2500, -330, 0, 0));
      });
      await foto('c4_letrero', 3650);
      await foto('c5_boca', 4400);
      await foto('c5_boca_ancha', 4400, ancho: 1600);
      await foto('c6_entrando', 4500, antes: (m) => m.entrando = 1.1);
      await foto('c7_dentro', 6050);
      await foto('c8_corneta', 6840, antes: (m) {
        m.postes[0].progreso = .6;
        m.iguanas.firstWhere((i) => i.tipo == Tipo.murcielago)
          ..x = 7080
          ..y = -50
          ..dir = -1
          ..boca = 1;
        m.proyectiles.add(Proyectil(TipoProy.sonido, 6980, -80, -240, 0));
      });
      await foto('c9_dormidos', 7000, apagadas: 1);
      await foto('d1_pozo', 8560, apagadas: 2);
      await foto('d2_repisa', 9050, apagadas: 2, y: -150);
      await foto('e1_rio', 18180, apagadas: 10, y: -60);
      await foto('e2_rio', 19880, apagadas: 11, y: -150);
      await foto('d3_jefe', 21600, apagadas: 12, antes: (m) {
        m.proyectiles.add(Proyectil(TipoProy.sonido, 21780, -120, -240, 40));
        m.jefe!
          ..x = 21940
          ..y = -80
          ..dir = -1
          ..boca = 1
          ..estado = 'sonido';
      });
      await foto('d4_jefe_tierra', 21600, apagadas: 12, antes: (m) {
        m.jefe!
          ..x = 21940
          ..y = 0
          ..dir = -1
          ..vida = 8
          ..estado = 'arrastra';
      });
      await foto('mundo_cueva', 6790, hud: false, antes: (m) {
        final b = m.iguanas.where((i) => i.tipo == Tipo.murcielago).toList();
        b[0]
          ..x = 7040
          ..y = -60
          ..dir = -1
          ..boca = 1;
        m.proyectiles.add(Proyectil(TipoProy.sonido, 6940, -90, -240, 0));
      });
    });
  });
}
