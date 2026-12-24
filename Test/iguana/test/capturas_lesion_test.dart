// Genera build/capturas/le_*.png: el brazo que cuelga y la cojera, de frente y caminando.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

const _tam = Size(800, 360);

void main() {
  testWidgets('capturas de las lesiones', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      for (final (n, suyo) in const [(0, 1), (1, 4)]) {
        final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[suyo], miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: Escenario.calle);
        final fotos = <Picture>[];
        for (final (quien, cual, anda) in const [(1, Lesion.ninguna, 0.0), (1, Lesion.brazo, 0.0), (1, Lesion.pierna, 0.0), (1, Lesion.brazo, .8), (1, Lesion.pierna, .8), (1, Lesion.pierna, -.8), (0, Lesion.ninguna, 0.0), (0, Lesion.brazo, 0.0), (0, Lesion.pierna, 0.0), (2, Lesion.ninguna, 0.0), (2, Lesion.brazo, 0.0), (2, Lesion.pierna, 0.0)]) {
          // 2: lo que ve el lastimado con sus propios ojos.
          pintor.vista = quien == 2 ? Vista.ojos : Vista.transmision;
          final c = Combate(mio: peleadores[0], suyo: peleadores[suyo], correr: true, patadas: true)..cambiarFase(Fase.pelea, 1, 80);
          c.lesionar(quien == 1 ? c.rival : c.yo, cual);
          for (var i = 0; i < 150; i++) {
            if (anda != 0) {
              c.rival
                ..x = 0
                ..z = 1.5;
              c.mover(c.rival, 0, anda);
            }
            c.paso(1 / 60);
            c.sucesos.clear();
            pintor.cuadro(c, 1 / 60);
            // Caminando, cuatro momentos del paso.
            if (anda != 0 && i >= 90 && i % 8 == 0 && fotos.length < 30) {
              final r = PictureRecorder();
              pintor.pintar(Canvas(r)..clipRect(Offset.zero & _tam), _tam, c);
              fotos.add(r.endRecording());
              if (i >= 106) break;
            }
          }
          if (anda == 0) {
            final r = PictureRecorder();
            pintor.pintar(Canvas(r)..clipRect(Offset.zero & _tam), _tam, c);
            fotos.add(r.endRecording());
          }
        }
        final rec = PictureRecorder(), k = Canvas(rec);
        for (final (i, f) in fotos.indexed) {
          k
            ..save()
            ..translate(i % 3 * _tam.width, i ~/ 3 * _tam.height)
            ..drawPicture(f)
            ..restore();
        }
        final im = await rec.endRecording().toImage((_tam.width * 3).toInt(), (_tam.height * (fotos.length / 3).ceil()).toInt());
        File('build/capturas/le_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      }
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
