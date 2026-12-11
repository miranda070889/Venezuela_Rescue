// Genera imágenes del juego en build/capturas para revisar cómo se ve.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('capturas', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        final b = f.readAsBytesSync();
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(b)))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);

      Future<void> foto(String n, double x, {int luces = 0, double y = 0, void Function(Mundo)? antes, Nivel nivel = nivel1}) async {
        final m = Mundo(nivel: nivel)
          ..x = x
          ..y = y
          ..vx = 330
          ..fase = 2.2
          ..suelo = y == 0;
        for (var i = 0; i < luces; i++) {
          m.postes[i]
            ..listo = true
            ..luz = 1;
          m.iguanas.removeWhere((g) => g.poste == i);
        }
        antes?.call(m);
        for (final g in m.iguanas) {
          g.t = g.x % 7;
        }
        // Cámara nueva para que cada foto quede centrada en el jugador.
        final pintor = Pintor();
        await pintor.cargar();
        final rec = PictureRecorder();
        final c = Canvas(rec);
        pintor.pintar(c, const Size(1280, 720), m, .016);
        // Segunda pasada con la cámara ya en su sitio.
        final im = await rec.endRecording().toImage(1280, 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      Future<void> agua(String n, double x, double nivelAgua, {int abiertos = 0, double y = -172, void Function(Mundo)? antes}) =>
          foto(n, x, luces: abiertos, y: y, nivel: nivel2, antes: (m) {
            m
              ..agua = nivelAgua
              ..suelo = true;
            for (final g in m.iguanas.where((g) => g.tipo == Tipo.sardina)) {
              g.y = -nivelAgua + 34;
            }
            antes?.call(m);
          });
      await agua('a1_letras', 420, 24);
      await agua('a2_valvula', 1500, 40, y: -150, antes: (m) => m.postes[0].progreso = .6);
      await agua('a3_farmacia', 4300, 80, abiertos: 2, y: -140, antes: (m) {
        final s = m.iguanas.firstWhere((g) => g.tipo == Tipo.sardina && g.x > 4200);
        s
          ..x = 4420
          ..y = -210
          ..vx = 300
          ..vy = -200
          ..estado = 'salta';
        m.iguanas.firstWhere((g) => g.tipo == Tipo.sardina && g.x > 4500)
          ..x = 4050
          ..estado = 'avisa';
      });
      await agua('a4_plaza', 7000, 120, abiertos: 4);
      await agua('a5_balsa', 7545, 150, abiertos: 5, y: -160);
      await agua('a6_hondo', 9100, 215, abiertos: 5);
      await agua('a7_bagre', 12870, 118, abiertos: 8, antes: (m) {
        m
          ..enJefe = true
          ..proyectiles.add(Proyectil(TipoProy.ola, 13050, -118, -330, 0))
          ..proyectiles.add(Proyectil(TipoProy.gota, 13000, -250, -300, 60));
        m.jefe!
          ..x = 13260
          ..y = -118 + 60 - 90
          ..dir = -1
          ..boca = 1
          ..estado = 'escupe';
      });
      await agua('a8_bagre_salto', 12870, 118, abiertos: 8, antes: (m) {
        m.enJefe = true;
        m.jefe!
          ..x = 13200
          ..y = -330
          ..vy = -300
          ..dir = -1
          ..boca = 1
          ..estado = 'aire';
      });
      await foto('1_centro_apagon', 620);
      await foto('2_centro_luz', 2000, luces: 2);
      await foto('3_balancin_apagon', 5350, luces: 3);
      await foto('4_balancin_luz', 5900, luces: 5);
      await foto('5_balancin_cartel', 4480, luces: 4);
      await foto('6_entrada', 7450, luces: 6);
      await foto('6_entrada_apagon', 7650, luces: 5);
      await foto('6_puerta', 8050, luces: 6);
      await foto('6_paso', 8450, luces: 6);
      await foto('h_parado', 1700, luces: 2, antes: (m) => m..vx = 0);
      await foto('h_salto', 1700, luces: 2, y: -90, antes: (m) => m..apunta = -.6);
      await foto('6_salida', 9280, luces: 7);
      await foto('6c_laguna', 10150, luces: 7);
      await foto('2b_bus', 3000, luces: 3);
      await foto('3b_balancin', 4480, luces: 4);
      await foto('6b_laguna', 9500, luces: 7);
      await foto('7_redoma_luz', 12700, luces: 9);
      await foto('7b_redoma_apagon', 12250, luces: 8);
      await foto('7c_agachado', 560, luces: 1, antes: (m) => m
        ..agachado = true
        ..agache = 1);
      await foto('8_victoria', 16560, luces: 7, antes: (m) {
        m
          ..enJefe = true
          ..gano = true
          ..ganoT = 3;
        m.jefe!
          ..x = 16980
          ..caida = 1;
      });
      await foto('7_jefe', 16560, luces: 7, antes: (m) {
        m
          ..enJefe = true
          ..grietas.addAll([Grieta(16330)..t = 2, Grieta(16620)..t = .9])
          ..corazones = 1.5
          ..proyectiles.add(Proyectil(TipoProy.luz, 16700, -110, 900, -60))
          ..proyectiles.add(Proyectil(TipoProy.roca, 16400, -420, 0, 100));
        m.jefe!
          ..x = 16980
          ..boca = 1
          ..estado = 'pisoteo'
          ..reloj = .7;
      });
    });
  });
}
