// Fotos del mundo 10 (la huida del cóndor por la Sierra Nevada de Mérida) en build/capturas.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas de la huida', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(b)))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.prepararNivel(nivel10);
      final mt = montanaMerida;

      /// Una foto con el jugador en [x], ya corriendo (o en la escena del principio si [intro]).
      Future<void> foto(String n, double x, {double pasos = .6, double? intro, void Function(Mundo)? antes, bool hud = true, double ancho = 1600}) async {
        final m = Mundo(nivel: nivel10, mangosPrevios: 134);
        final k = m.huida!;
        if (intro == null) {
          k.intro = duraIntro;
          m
            ..x = x
            ..vx = veloHuida
            ..dir = 1
            ..invul = 0;
          k.condorD = 520;
          k.aroSig = mt.aros.indexWhere((a) => a.$1 > x);
          if (k.aroSig < 0) k.aroSig = mt.aros.length;
        }
        antes?.call(m);
        final hasta = intro ?? pasos;
        for (var q = 0; q < hasta * 60; q++) {
          m.actualizar(1 / 60);
          m.invul = intro == null ? 9 : m.invul; // Sin parpadeo en las fotos.
        }
        m.invul = 0;
        final rec = PictureRecorder();
        final c = Canvas(rec);
        for (var q = 0; q < 30; q++) {
          pintor.pintar(c, Size(ancho, 720), m, 1 / 30, hud: hud);
        }
        final im = await rec.endRecording().toImage(ancho.round(), 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      final args = Platform.environment['SOLO'];
      bool quiero(String n) => args == null || args.split(',').contains(n);
      if (quiero('h1')) await foto('h1_nido', 0, intro: 1.9);
      if (quiero('h1')) await foto('h1b_condor', 0, intro: 3.6);
      if (quiero('h2')) await foto('h2_nevada', 7400);
      if (quiero('h3')) await foto('h3_aro_alto', mt.aros[2].$1 - 620, pasos: .3, antes: (m) => m.entrada.salto = true);
      if (quiero('h4')) await foto('h4_virgen', mt.inicio(Tramo.estacion) + 100);
      if (quiero('h5')) await foto('h5_espejo', mt.fin(Tramo.estacion) - 200, pasos: .3);
      void colgar(Mundo m) {
        m.x = mt.fin(Tramo.estacion) - 10;
        m.actualizar(1 / 30);
      }

      if (quiero('h6')) await foto('h6_guayas', mt.fin(Tramo.estacion) - 300, pasos: 3);
      if (quiero('h6')) {
        await foto('h6b_guayas', mt.fin(Tramo.estacion) + 9000, pasos: .6, antes: (m) {
          final x = m.x;
          colgar(m);
          m.x = x;
          m.entrada.arriba = true;
        });
      }
      if (quiero('h7')) await foto('h7_llegada', mt.fin(Tramo.guayas) - 300, pasos: .8);
      if (quiero('h8')) await foto('h8_iglesia', mt.inicio(Tramo.pueblo) + 2300);
      if (quiero('h8')) await foto('h8b_plaza', mt.inicio(Tramo.pueblo) + 9300);
      if (quiero('h8')) await foto('h8c_capilla', mt.inicio(Tramo.pueblo) + 16700);
      if (quiero('h9')) await foto('h9_paramo', mt.inicio(Tramo.paramo) + 7300);
      if (quiero('h9')) await foto('h9b_paramo', mt.inicio(Tramo.paramo) + 13000);
      if (quiero('h10')) await foto('h10_bajada', mt.inicio(Tramo.bajada) + 4000);
      if (quiero('h10')) await foto('h10b_condor', mt.inicio(Tramo.bajada) + 9000, antes: (m) => m.huida!.condorD = 230);
      if (quiero('h11')) await foto('h11_laguna', mt.orilla - 700, pasos: .5);
      if (quiero('h11')) await foto('h11b_final', mt.orilla - 400, pasos: 4.5);
      if (quiero('h12')) await foto('mundo10', mt.inicio(Tramo.paramo) + 4200, hud: false, ancho: 1152, antes: (m) => m.huida!.condorD = 260);
    });
  });
}
