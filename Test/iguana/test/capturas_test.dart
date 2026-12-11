// Genera imágenes del juego en build/capturas para revisar cómo se ve.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_atuendo.dart';
import 'package:iguana/arte_base.dart';
import 'package:iguana/arte_personajes.dart';
import 'package:iguana/catalogo.dart';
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

      Future<void> foto(String n, double x, {int luces = 0, double y = 0, void Function(Mundo)? antes, Nivel nivel = nivel2, List<String> puesto = const [], bool hud = true}) async {
        final ropa = {for (final id in puesto) articulo(id)!.ranura: id};
        final m = Mundo(nivel: nivel, poder: poderDe(ropa[Ranura.poder]), mangosPrevios: 134)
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
        final pintor = Pintor()..atuendo = vestir(ropa);
        await pintor.cargar();
        final rec = PictureRecorder();
        final c = Canvas(rec);
        pintor.pintar(c, const Size(1280, 720), m, .016, hud: hud);
        // Segunda pasada con la cámara ya en su sitio.
        final im = await rec.endRecording().toImage(1280, 720);
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('${dir.path}/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }

      Future<void> agua(String n, double x, double nivelAgua, {int abiertos = 0, double y = -172, void Function(Mundo)? antes}) =>
          foto(n, x, luces: abiertos, y: y, nivel: nivel3, antes: (m) {
            m
              ..agua = nivelAgua
              ..suelo = true;
            for (final g in m.iguanas.where((g) => g.tipo == Tipo.sardina)) {
              g.y = -nivelAgua + 34;
            }
            antes?.call(m);
          });
      // Las portadas de assets/menu son recortes de esta foto y de a7_bagre.
      await foto('mundo1', 2080, luces: 1, hud: false, antes: (m) => m.iguanas.add(Iguana(Tipo.piso, 2330, 0)..reloj = 9));
      // Toda la ropa de la tienda, y cada poder en el juego.
      final rec = PictureRecorder();
      final c = Canvas(rec)..drawColor(const Color(0xff22394a), BlendMode.src);
      final ropa = [Articulo('nada', '', '', Ranura.traje, 0, (_) {}), ...catalogo.where((a) => a.seccion != Seccion.power)];
      for (final (k, a) in ropa.indexed) {
        c
          ..save()
          ..translate(75.0 + k % 11 * 150, 215.0 + k ~/ 11 * 215);
        dibujarHeroe(Pincel(c, 1), fase: 2.2, correr: k.isEven ? 0 : 1, suelo: true, vy: 0, apunta: 0, t: .4, atuendo: a.precio == 0 ? Atuendo() : vestir({a.ranura: a.id}));
        c.restore();
      }
      final im = await rec.endRecording().toImage(1650, 1100);
      File('${dir.path}/ropa.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      for (final p in poderes) {
        await foto('p_${p.id}', 620, puesto: [p.id, 'sam_rojo', 'bol_cohete'], luces: 2, antes: (m) {
          m
            ..iguanas.clear()
            ..entrada.luz = true;
          for (var i = 0; i < 16; i++) {
            m.actualizar(1 / 60);
          }
        });
      }
      await foto('r_agachado', 560, luces: 1, puesto: ['bata_roja', 'kasa'], antes: (m) => m
        ..agachado = true
        ..agache = 1);
      await foto('r_salto', 1700, luces: 2, y: -90, puesto: ['arm_oro'], antes: (m) => m..apunta = -.6);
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
      for (final (n, t) in [('s1_nublado', 10.0), ('s2_cambio', 27.0), ('s3_sol', 32.0)]) {
        await agua(n, 4300, 80, abiertos: 2, y: -140, antes: (m) => m
          ..tiempo = t
          ..avisoT = 0);
      }
      await agua('a4_plaza', 7000, 120, abiertos: 4);
      await agua('a5_balsa', 7545, 150, abiertos: 5, y: -160);
      await agua('a6_hondo', 9100, 215, abiertos: 5);
      await agua('b1_avion', 9920, 110, abiertos: 6);
      await agua('b2_epa', 11400, 120, abiertos: 7);
      await agua('b3_monagas', 13000, 130, abiertos: 8, y: -150);
      await agua('b4_monagas', 14100, 60, abiertos: 8, y: -240, antes: (m) => m.avisoT = 0);
      await agua('b5_elevado', 17300, 118, abiertos: 11, antes: (m) => m..avisoT = 0..enJefe = true);
      await agua('a7_bagre', 17220, 118, abiertos: 11, antes: (m) {
        m
          ..enJefe = true
          ..proyectiles.add(Proyectil(TipoProy.ola, 17400, -118, -330, 0))
          ..proyectiles.add(Proyectil(TipoProy.gota, 17350, -250, -300, 60));
        m.jefe!
          ..x = 17610
          ..y = -118 + 60 - 90
          ..dir = -1
          ..boca = 1
          ..estado = 'escupe';
      });
      await agua('a8_bagre_salto', 17220, 118, abiertos: 11, antes: (m) {
        m.avisoT = 0;
        m.enJefe = true;
        m.jefe!
          ..x = 17550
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
