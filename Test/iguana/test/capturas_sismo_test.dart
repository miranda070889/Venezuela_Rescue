// Fotos del mundo del sismo en build/capturas, para revisar cómo se ve.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_atuendo.dart';
import 'package:iguana/catalogo.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas del sismo', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();

      Future<void> foto(String n, double x, {int listos = 0, double y = 0, void Function(Mundo)? antes, bool hud = true}) async {
        final m = Mundo(nivel: nivel4, mangosPrevios: 134)
          ..x = x
          ..y = y
          ..vx = 330
          ..avisoT = 0
          ..enJefe = x > nivel4.inicioJefe;
        for (final p in m.postes.take(listos)) {
          p
            ..listo = true
            ..luz = 1;
        }
        antes?.call(m);
        pintor.camX = 0;
        final lejos = Mundo(nivel: nivel2)..x = x > 9000 ? 300 : 15000;
        pintor.pintar(Canvas(PictureRecorder()), const Size(1280, 720), lejos, .016);
        final rec = PictureRecorder();
        pintor.pintar(Canvas(rec), const Size(1280, 720), m, .9, hud: hud);
        final im = await rec.endRecording().toImage(1280, 720);
        File('${dir.path}/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      }

      void caza(Mundo m) {
        for (final i in m.iguanas.where((i) => i.tipo == Tipo.zamuro && (i.x - m.x).abs() < 900 && !i.alta)) {
          i
            ..x = m.x + 330
            ..y = -170
            ..dir = -1
            ..vx = -300
            ..vy = 160
            ..estado = 'pica';
        }
      }

      await foto('q1_inicio', 300);
      await foto('q2_ciudad', 1900, listos: 1, antes: caza);
      await foto('q3_acopio', 3180, listos: 1, antes: (m) => m.postes[1].progreso = .6);
      await foto('q4_subida', 4250, listos: 2);
      await foto('q5_cerro', 6050, y: -182, listos: 3);
      await foto('q6_bajada', 7800, y: -120, listos: 4);
      await foto('q6_letrero', 7900, listos: 4);
      await foto('q7_puerto', 8600, listos: 5);
      await foto('q8_puerto', 10300, listos: 6);
      await foto('q9_playa', 12100, listos: 7, antes: caza);
      await foto('r1_playa', 13500, listos: 7);
      await foto('r2_ruinas', 15000, listos: 8, antes: (m) => m.derrumbes.add(Derrumbe(15350)..t = 1.2));
      await foto('r3_hoyo', 17700, listos: 9, antes: (m) => m.huecos
        ..add(Hueco(17925, 18075, grieta: true))
        ..sort((p, q) => p.a.compareTo(q.a)));
      await foto('r6_muelle', 19000, listos: 9);
      await foto('r7_campamento', 20250, listos: 10, antes: caza);
      await foto('r4_jefe', 21800, listos: 10, antes: (m) {
        m.jefe!
          ..x = 22230
          ..dir = -1
          ..boca = 1
          ..estado = 'escombro';
        m.proyectiles.add(Proyectil(TipoProy.ladrillo, 22000, -260, 0, 0));
      });
      await foto('r5_jefe', 21800, listos: 10, antes: (m) {
        m.jefe!
          ..x = 22230
          ..dir = -1
          ..vida = 9
          ..reloj = .3
          ..estado = 'pisoton';
        m.grietas.add(Grieta(21960)..t = 1.5);
      });
      // La niña en bicicleta, y un ratón que le salta.
      pintor.atuendo = Atuendo.nina();
      await foto('r8_nina', 2950, listos: 1, antes: (m) {
        caza(m);
        m.iguanas.add(Iguana(Tipo.raton, 3080, -120)
          ..estado = 'salta'
          ..dir = -1
          ..vy = -200);
      });
      pintor.atuendo = vestir({Ranura.traje: 'ves_princesa', Ranura.bolso: 'car_dorada'}, nina: true);
      await foto('r9_princesa', 12100, listos: 7, y: -182);
      pintor.atuendo = Atuendo();
      await foto('mundo_sismo', 12120, listos: 7, hud: false, antes: (m) {
        caza(m);
        m.y = -182;
      });
    });
  });
}
