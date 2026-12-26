// Genera build/capturas/ca_*.png: La Casa vacía, desde los mismos sitios de las fotos de la carpeta "casa 3d".
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/calle.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/motor3d.dart';

/// Nombre, dónde está el ojo, hacia dónde mira (grados: 0 adentro de la casa, 90 a la derecha) y cuánto baja.
const vistas = <(String, V3, double, double)>[
  ('fachada', V3(-1.2, 1.6, -4.6), 6, -4),
  ('garage', V3(-1.0, 1.7, 5.6), 24, 4),
  ('escalera', V3(-.2, 1.7, 9.9), 128, 4),
  ('subiendo', V3(3.1, 2.3, 6.8), 0, -8),
  ('turquesa', V3(-3.0, 4.5, 7.3), 30, 0),
  ('marmol', V3(2.0, 4.5, 8.8), -80, 4),
  ('ventanas', V3(-3.3, 4.5, 10.3), 128, 6),
  ('pasillo', V3(3.1, 4.5, 10.3), -4, 2),
  ('patio', V3(-2.6, 5.9, 11.5), 22, 12),
  ('patioAtras', V3(1.6, 4.6, 15.7), 212, 0),
  ('trepa', V3(-1.5, 5.3, 13.4), -4, 4),
  ('desdePlaca', V3(0, 6.8, 22), 180, 8),
  ('placaMangos', V3(1.5, 6.8, 18), -35, 6),
  ('placaPinos', V3(-2, 6.8, 17), 40, 6),
  ('placaMuro', V3(1.6, 6.9, 19), -80, 8),
  ('placaAtras', V3(1.0, 6.9, 22.6), 30, 46),
  ('calleDer', V3(-6, 1.6, 0), 80, 0),
  ('calleIzq', V3(8, 1.6, 2), -80, 0),
  ('naranja', V3(-6.5, 1.6, 1.5), 0, -2),
  ('letrero', V3(8.2, 1.5, 2.5), 6, 6),
  ('hoyo', V3(.6, 1.7, 8.6), 14, 18),
  // Por dentro, desde donde se tomaron las fotos (el número).
  ('d01_puerta', V3(1.2, 1.7, 9.0), -84, 2),
  ('d07_comedor', V3(-2.4, 1.7, 8.7), -4, 8),
  ('d09_ventana', V3(-2.6, 1.7, 14.2), 184, 8),
  ('d12_gris', V3(-1.3, 1.7, 11.6), -62, 4),
  ('d08_mesa', V3(-1.5, 1.6, 9.7), -38, 14),
  ('d02_corneta', V3(-2.3, 1.5, 10.0), 222, 6),
  ('d14_nichos', V3(-2.6, 1.6, 13.4), 105, 4),
  ('d19_meson', V3(.9, 1.6, 16.0), 180, 8),
  ('d18_frente', V3(1.6, 1.7, 15.9), 172, 8),
  ('d19_aire', V3(-.2, 1.7, 13.4), 172, 0),
  ('d19_filtro', V3(.35, 1.5, 12.9), 205, 8),
  ('d21_sofa', V3(.4, 1.7, 16.0), 122, 8),
  ('d23_salaDesdeSofa', V3(3.4, 1.6, 13.2), -72, 4),
  ('d31_cocina', V3(-.5, 1.7, 13.0), 32, 6),
  ('d32_nevera', V3(.4, 1.6, 16.3), 28, 8),
  ('d37_hornilla', V3(2.9, 1.7, 16.7), 62, 12),
  ('d54_vuelta', V3(-.1, 1.6, 19.4), 172, 4),
  ('d52_espejo', V3(-.1, 1.6, 17.0), -2, 4),
  ('d43_cuarto', V3(.6, 1.7, 15.4), -86, 6),
  ('d46_cuartoAdentro', V3(-4.7, 1.7, 15.4), 55, 12),
  ('d47_cama', V3(-1.5, 1.7, 15.4), -50, 14),
  ('d51_cuartoTele', V3(-1.5, 1.7, 18.2), 222, 8),
  ('d50_tele', V3(-2.2, 1.6, 16.2), 238, -4),
  ('d50_teleLado', V3(-4.7, 1.6, 16.3), 172, -6),
  ('d65_oficina', V3(1.05, 1.7, 19.5), 58, 8),
  ('d68_camaB', V3(3.9, 1.7, 19.6), -48, 10),
  ('d69_escaparate', V3(2.4, 1.7, 21.7), 160, 4),
  ('d20_sofa', V3(1.4, 1.5, 12.8), 62, 14),
  ('d22_banco', V3(1.8, 1.4, 13.5), 135, 10),
  ('d25_barra', V3(.8, 1.5, 16.6), 125, 8),
  ('d66_ventilador', V3(2.9, 1.6, 21.0), 40, 12),
  ('d67_escritorio', V3(3.0, 1.6, 22.2), 130, 12),
  ('d64_cuarto', V3(1.05, 1.7, 19.1), 25, 8),
  ('d70_bano', V3(3.0, 1.7, 22.4), 0, 6),
  ('d71_banoAdentro', V3(2.3, 1.7, 25.4), 130, 10),
  ('d72_ducha', V3(2.4, 1.6, 24.4), 80, 4),
  ('d73_banoFondo', V3(3.4, 1.7, 23.7), -40, 14),
  ('d74_closet', V3(3.6, 1.6, 21.4), 180, 4),
  ('d00_afuera', V3(-2.5, 1.6, 9.9), 96, 2),
];

void main() => capturar('capturas de la casa vacía', vistas);

void capturar(String nombre, List<(String, V3, double, double)> vistas) {
  testWidgets(nombre, (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      const tam = Size(960, 540);
      final r = Stopwatch()..start(), calle = await Calle.abrir(planoCasa);
      // ignore: avoid_print
      print('abrir ${r.elapsedMilliseconds} ms');
      final cargadas = <String>[];
      for (final (n, o, giro, baja) in vistas) {
        final cam = Camara()
          ..o = o
          ..giro = giro * pi / 180
          ..baja = baja * pi / 180
          ..foco = 560
          ..cx = 480
          ..cy = 270
          ..lista();
        final rec = PictureRecorder(), c = Canvas(rec);
        r.reset();
        calle
          ..hojas = [for (final _ in puertasCasa) n.startsWith('d') || n == 'garage' ? pasosHoja - 1 : (n == 'hoyo' ? 2 : 0)]
          ..pintar(c, tam, cam, 0);
        // En el juego, con lo muy cargado, los cuadros que siguen salen menos menudos.
        for (var k = 0; k < 6 && calle.vertices > 29000; k++) {
          calle.pintar(Canvas(PictureRecorder()), tam, cam, 0);
        }
        final us = r.elapsedMicroseconds, im = await rec.endRecording().toImage(960, 540);
        File('build/capturas/ca_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        // ignore: avoid_print
        print('$n: ${calle.vertices} vértices, ${(us / 1000).toStringAsFixed(1)} ms');
        if (calle.vertices > 32000 || calle.vertices < 1) cargadas.add(n);
      }
      expect(cargadas, isEmpty);
      calle.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
