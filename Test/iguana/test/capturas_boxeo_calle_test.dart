// Genera build/capturas/bc_*.png (Calle Páez) y bv_*.png (Vista Hermosa): la pelea en la calle,
// mirando hacia los cuatro lados.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  for (final (escenario, letras) in const [(Escenario.calle, 'bc'), (Escenario.vistaHermosa, 'bv')]) {
    testWidgets(escenario.name, (t) async {
      await t.runAsync(() async {
        const tam = Size(1600, 720);
        final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: escenario);
        Directory('build/capturas').createSync(recursive: true);
        // Hacia dónde mira la cámara (0: la casa blanca) y dónde está la pelea.
        for (final (n, mira, x, z) in [('casa', 0.0, 0.0, 0.0), ('muro', pi, 0.0, 0.0), ('curva', pi / 2, 0.0, 0.0), ('esquina', -pi / 2, 0.0, 0.0), ('diagonal', pi * .75, 1.2, 1.5), ('borde', -.6, 1.5, -2.2), if (escenario == Escenario.vistaHermosa) ...[('bus', -.9, -2.2, .5), ('detras', pi, -2.4, 2.4), ('alLado', pi / 2, -2.4, 1.8), ('callejon', pi * .70, 2.2, 0.0)]]) {
          for (final ojos in [false, if (n == 'casa' || n == 'esquina') true]) {
            final c = Combate(mio: peleadores[0], suyo: peleadores[1])..cambiarFase(Fase.pelea, 1, 90);
            // Con la cámara de la transmisión los dos quedan de lado; con la de los ojos, de frente.
            final a = ojos ? pi / 2 - mira : -(mira - .20);
            c.yo
              ..x = x - .5 * cos(a)
              ..z = z - .5 * sin(a);
            c.rival
              ..x = x + .5 * cos(a)
              ..z = z + .5 * sin(a);
            if ((pintor.vista == Vista.ojos) != ojos) pintor.cambiarVista();
            for (var i = 0; i < 90; i++) {
              c.paso(1 / 60);
              pintor.cuadro(c, 1 / 60);
            }
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), tam, c);
            final im = await rec.endRecording().toImage(tam.width.toInt(), tam.height.toInt());
            File('build/capturas/${letras}_$n${ojos ? '_ojos' : ''}.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
            im.dispose();
            debugPrint('$n $ojos: ${pintor.verticesCalle} vértices');
            expect(pintor.verticesCalle, inInclusiveRange(1, 29000));
          }
        }
        pintor.soltar();
      });
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
