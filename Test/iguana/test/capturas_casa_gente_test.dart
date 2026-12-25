// Genera build/capturas/cg_*.png: gente en La Casa, con la cámara del juego.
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

/// Nombre, dónde está el jugador y hacia dónde camina, dónde los otros dos, y si es con los ojos.
const escenas = <(String, (double, double, int), (double, double), (double, double, int), (double, double, int), bool)>[
  ('calle', (.9, 1.0, 0), (0, 1), lejos, lejos, false),
  ('garage', (.6, 7.6, 0), (0, 1), (-.2, 10.0, 0), lejos, false),
  ('entrada', (.9, 5.0, 0), (0, 1), (1.6, 6.4, 0), lejos, false),
  ('escalera', (3.12, 6.8, 0), (0, 1), lejos, lejos, false),
  ('salon', (-1.6, 8.6, 1), (1, 0), (-.4, 8.9, 1), lejos, false),
  ('salonTres', (-1.6, 8.6, 1), (1, 0), (-.4, 8.9, 1), (-1.0, 9.8, 1), false),
  ('pasillo', (3.13, 12.2, 1), (0, 1), (3.13, 13.6, 1), lejos, false),
  ('reja', (3.13, 12.2, 1), (0, 1), (.4, 13.8, 1), lejos, false),
  ('patio', (-1.0, 13.0, 1), (-1, 1), (-2.2, 13.6, 1), lejos, false),
  ('muro', (-2.9, 14.2, 1), (0, 1), (-1.0, 18.2, 2), lejos, false),
  ('placa', (-1.0, 19.0, 2), (1, 1), (.2, 19.6, 2), lejos, false),
  ('trepando', (-2.9, 15.3, 1), (0, 1), lejos, lejos, false),
  ('subiendo', (3.12, 8.6, 1), (0, 1), lejos, lejos, false),
  ('desdeCalle', (-1.0, -3.0, 0), (0, 1), (.4, 9.0, 0), (1.0, 7.4, 1), false),
  ('comedor', (-1.6, 9.4, 0), (0, 1), (-1.7, 11.6, 0), lejos, false),
  ('sala', (.6, 13.2, 0), (1, 0), (1.9, 13.4, 0), (.9, 14.9, 0), false),
  ('cocina', (1.2, 17.0, 0), (1, 0), (2.5, 17.1, 0), lejos, false),
  ('camaA', (-3.9, 17.6, 0), (1, 0), (-2.5, 17.2, 0), lejos, false),
  ('camaB', (.2, 22.3, 0), (0, 1), (1.3, 22.1, 0), lejos, false),
  ('oficinaTres', (2.4, 19.8, 0), (0, 1), (2.5, 21.0, 0), (.2, 22.3, 0), false),
  ('patioMuro', (-3.2, 13.2, 1), (0, 1), (-3.3, 14.6, 1), lejos, false),
  ('patioMuro2', (-2.6, 13.6, 1), (1, 0), (-1.4, 13.7, 1), lejos, false),
  ('placaMuro', (-3.2, 18.0, 2), (0, 1), (-3.3, 19.4, 2), lejos, false),
  ('placaMuro2', (-2.6, 20.0, 2), (1, 0), (-1.4, 20.0, 2), lejos, false),
  ('ojosSala', (.4, 12.3, 0), (.3, 1), (1.4, 15.0, 0), lejos, true),
  ('ojosSalon', (-2.4, 7.4, 1), (1, .8), (.6, 9.6, 1), lejos, true),
  ('ojosGarage', (.9, 7.0, 0), (0, 1), (-.2, 9.6, 0), lejos, true),
];

void main() {
  testWidgets('capturas de la casa con gente', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      const tam = Size(1600, 720);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], otro: peleadores[4], miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: Escenario.casa);
      for (final (n, a, (dx, dz), b, d, ojos) in escenas) {
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], mas: [peleadores[4]], casa: true, correr: true, semilla: 5, objetos: Objetos(5))..cambiarFase(Fase.pelea, 1, 90);
        for (final (q, (x, z, piso)) in [(c.yo, a), (c.otros[0], b), (c.otros[1], d)]) {
          q
            ..x = x
            ..z = z
            ..alto = alturaDePiso(x, z, piso)
            ..giro = identical(q, c.yo) ? atan2(dx, dz) : pi;
        }
        if ((pintor.vista == Vista.ojos) != ojos) pintor.cambiarVista();
        final l = sqrt(dx * dx + dz * dz), solo = b == lejos || n == 'reja' || n == 'muro' || n == 'desdeCalle';
        for (var i = 0; i < 80; i++) {
          c.moverHacia(c.yo, solo && i < 30 ? dx / l * .5 : 0, solo && i < 30 ? dz / l * .5 : 0);
          if (n == 'trepando' && i == 52) c.treparMuro(c.yo);
          c.paso(1 / 60);
          pintor.cuadro(c, 1 / 60);
        }
        final rec = PictureRecorder(), k = Canvas(rec), r = Stopwatch()..start();
        pintor.pintar(k, tam, c);
        final us = r.elapsedMicroseconds, im = await rec.endRecording().toImage(1600, 720);
        File('build/capturas/cg_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        // ignore: avoid_print
        print('$n: ${pintor.verticesCalle} de la casa, ${(us / 1000).toStringAsFixed(1)} ms; guardia ${c.enGuardia(c.yo)}');
        expect(pintor.verticesCalle, inInclusiveRange(1, 45000));
      }
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
