// Genera build/capturas/cn_*.png: gente en las calles nuevas, el baño y el closet de La Casa, con la cámara del juego.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

const lejos = (12.0, 0.0, 0);

/// Nombre, dónde está el jugador y hacia dónde camina, dónde los otros dos, si es con los ojos y qué puertas están cerradas.
const escenas = <(String, (double, double, int), (double, double), (double, double, int), (double, double, int), bool, int)>[
  ('naranja', (-10.1, 7.4, 0), (0, 1), (-10.1, 8.9, 0), lejos, false, 0),
  ('naranjaArriba', (-10.45, 12.9, 1), (0, -1), (-10.45, 11.6, 0), lejos, false, 0),
  ('porcheAzul', (-9.0, -7.6, 0), (-1, 0), (-10.6, -7.8, 0), lejos, false, 0),
  ('turquesa', (-21.5, 8.0, 0), (0, 1), (-21.0, 9.4, 0), lejos, false, 0),
  ('celosias', (-26.4, -8.6, 0), (-1, 0), (-27.8, -8.8, 0), lejos, false, 0),
  ('calleA', (-18.6, -30.0, 0), (0, -1), (-18.2, -31.6, 0), lejos, false, 0),
  ('placita', (-28.0, -47.0, 0), (0, -1), (-28.0, -48.6, 0), lejos, false, 0),
  ('porcheVerde', (8.6, -27.0, 0), (0, -1), (8.6, -28.6, 0), lejos, false, 0),
  ('rejas', (23.6, -8.0, 0), (0, -1), (23.4, -9.6, 0), lejos, false, 0),
  ('terraza', (21.6, -28.4, 0), (0, -1), (21.8, -30.0, 0), lejos, false, 0),
  ('calleB', (14.7, -12.0, 0), (0, -1), lejos, lejos, false, 0),
  ('bano', (2.7, 24.2, 0), (0, 1), (3.3, 25.1, 0), lejos, false, 1 << 4),
  ('ducha', (3.5, 24.0, 0), (1, 0), (4.6, 24.3, 0), lejos, false, 0),
  ('banoPuerta', (3.0, 22.3, 0), (0, 1), lejos, lejos, false, 1 << 3),
  ('closetAbierto', (3.74, 20.3, 0), (0, -1), lejos, lejos, false, 1 << 3),
  ('closetAdentro', (3.74, 19.10, 0), (0, 1), lejos, lejos, false, 1 << 3),
  ('closetEscondido', (3.74, 19.10, 0), (0, 1), (3.0, 21.0, 0), lejos, false, 1 << 3 | 1 << 5),
  ('closetEscondidoOjos', (3.74, 19.10, 0), (0, 1), (3.0, 21.0, 0), lejos, true, 1 << 3 | 1 << 5),
  ('closetDesdeAfuera', (3.0, 21.0, 0), (.3, -1), (3.74, 19.10, 0), lejos, false, 1 << 3 | 1 << 5),
];

void main() {
  testWidgets('capturas de la casa con gente', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      const tam = Size(1600, 720);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], otro: peleadores[4], miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: Escenario.casa);
      for (final (n, a, (dx, dz), b, d, ojos, cerradas) in escenas) {
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], mas: [peleadores[4]], casa: true, correr: true, semilla: 5, objetos: Objetos(5))
          ..cambiarFase(Fase.pelea, 1, 90)
          ..cerradas = cerradas;
        for (final (q, (x, z, piso)) in [(c.yo, a), (c.otros[0], b), (c.otros[1], d)]) {
          q
            ..x = x
            ..z = z
            ..alto = alturaDePiso(x, z, piso)
            ..giro = identical(q, c.yo) ? atan2(dx, dz) : pi;
        }
        if ((pintor.vista == Vista.ojos) != ojos) pintor.cambiarVista();
        final l = sqrt(dx * dx + dz * dz), solo = b == lejos || n.startsWith('closet');
        for (var i = 0; i < 80; i++) {
          c.moverHacia(c.yo, solo && !n.startsWith('closet') && i < 30 ? dx / l * .5 : 0, solo && !n.startsWith('closet') && i < 30 ? dz / l * .5 : 0);
          c.paso(1 / 60);
          pintor.cuadro(c, 1 / 60);
        }
        final rec = PictureRecorder(), k = Canvas(rec), r = Stopwatch()..start();
        pintor.pintar(k, tam, c);
        final us = r.elapsedMicroseconds, im = await rec.endRecording().toImage(1600, 720);
        File('build/capturas/cn_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        // ignore: avoid_print
        print('$n: ${pintor.verticesCalle} de la casa, ${(us / 1000).toStringAsFixed(1)} ms; guardia ${c.enGuardia(c.yo)}');
        expect(pintor.verticesCalle, inInclusiveRange(1, 45000));
      }
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
