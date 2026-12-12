// Fotos del mundo de Margarita en build/capturas, para revisar cómo se ve.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas de Margarita', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();

      Future<void> foto(String n, double x, {double y = 0, bool buceo = false, int listos = 0, void Function(Mundo)? antes, bool hud = true, double dt = .9}) async {
        final m = Mundo(nivel: nivel6, mangosPrevios: 134)
          ..x = x
          ..y = y
          ..avisoT = 0
          ..buceo = buceo
          ..suelo = !buceo
          ..enJefe = x > nivel6.inicioJefe;
        for (final p in m.postes.take(listos)) {
          p
            ..listo = true
            ..apagado = 1.2;
        }
        antes?.call(m);
        pintor.camX = 0;
        final lejos = Mundo(nivel: nivel2)..x = 15000;
        pintor.pintar(Canvas(PictureRecorder()), const Size(1280, 720), lejos, .016);
        final rec = PictureRecorder();
        pintor.pintar(Canvas(rec), const Size(1280, 720), m, dt, hud: hud);
        final im = await rec.endRecording().toImage(1280, 720);
        File('${dir.path}/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      }

      void acercar(Mundo m, Tipo t, double dx, double y, [String estado = 'espera']) {
        for (final i in m.iguanas.where((i) => i.tipo == t && (i.x - m.x).abs() < 2500).take(1)) {
          i
            ..x = m.x + dx
            ..y = y
            ..dir = -1
            ..estado = estado;
        }
      }

      final p = nivel6.postes;
      await foto('m01_inicio', 420);
      await foto('m02_murallas', 2350, y: -182, antes: (m) {
        m.canones[1].reloj = .3;
        m.canones[2].fuego = .05;
        m.proyectiles.add(Proyectil(TipoProy.bala, 2850, -34, -320, 0));
        acercar(m, Tipo.raton, 300, 0);
      });
      await foto('m03_sancarlos', 3200, y: -182);
      await foto('m04_basilica', 5000);
      await foto('m05_santarosa', 6700, y: -370);
      await foto('m06_fortin', 8750, y: -182);
      await foto('m07_orilla', 9250);
      await foto('m08_zambullida', 9480, y: 60, antes: (m) => m.zambullida = .6);
      await foto('m09_buceo', 10700, y: -300, buceo: true);
      await foto('m10_pez', p[0] - 140, y: -170, buceo: true, antes: (m) => m.postes[0].progreso = .5);
      await foto('m11_medusa', 13200, y: -330, buceo: true, listos: 2, antes: (m) {
        acercar(m, Tipo.medusa, 260, -250, 'descarga');
        acercar(m, Tipo.sardina, -250, -420, 'avisa');
      });
      await foto('m12_libre', p[2] + 60, y: -250, buceo: true, listos: 3);
      await foto('m13_jefe', 18700, y: -260, buceo: true, listos: 6, antes: (m) {
        m.jefe!
          ..x = 19200
          ..y = -230
          ..dir = -1
          ..estado = 'canto'
          ..boca = 1;
        for (var k = -2; k <= 2; k++) {
          m.proyectiles.add(Proyectil(TipoProy.nota, 19000 - k.abs() * 40, -320 + k * 50, -230, k * 30.0));
        }
      });
      await foto('m14_jefe', 18700, y: -300, buceo: true, listos: 6, antes: (m) {
        m.jefe!
          ..x = 19150
          ..y = -280
          ..dir = -1
          ..vida = 40
          ..estado = 'embiste'
          ..reloj = .3
          ..metaX = 18700
          ..metaY = -280;
        m.proyectiles.add(Proyectil(TipoProy.sonido, 18950, -320, -260, 0));
      });
      await foto('mundo_margarita', 2600, y: -290, hud: false, antes: (m) {
        m.canones[1].fuego = .06;
        m.proyectiles.add(Proyectil(TipoProy.bala, 2450, -216, -320, 0));
      });
    });
  });
}
