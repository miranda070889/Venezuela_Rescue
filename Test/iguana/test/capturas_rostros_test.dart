// Genera build/capturas/bj*.png y by*.png: los rostros de José Luis y Yovanny de cerca, con la piel recién pintada (sin
// pasar por assets/boxeo/), para revisarlo.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/rostro.dart';

/// En el atlas hay 16 puntos blancos antes de la piel: de ahí leen las orejas y los vellos.
Future<Image> _conBlanco(Image piel) async {
  final rec = PictureRecorder();
  Canvas(rec)
    ..drawColor(const Color(0xffffffff), BlendMode.src)
    ..drawImage(piel, const Offset(0, 16), Paint());
  final im = await rec.endRecording().toImage(piel.width, piel.height + 16);
  piel.dispose();
  return im;
}

void main() {
  for (final (id, n) in const [('joseluis', 'bj'), ('yovanny', 'by')]) {
    testWidgets('rostro de $id', (tester) async {
      await tester.runAsync(() async {
        Directory('build/capturas').createSync(recursive: true);
        final b = CuerpoBoxeador(peleadorDe(id), 0, const Atuendo(0, 0)), piel = await _conBlanco(await pintarPiel(b));
        final p = Paint()..shader = ImageShader(piel, TileMode.clamp, TileMode.clamp, Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);
        Future<void> caras(String n, List<(double, Gesto)> cuales) async {
          final rec = PictureRecorder(), c = Canvas(rec), w = 700.0 * cuales.length;
          c.drawRect(Rect.fromLTWH(0, 0, w, 760), Paint()..color = const Color(0xff39414d));
          for (final (k, (giro, gesto)) in cuales.indexed) {
            final m = ConstructorMalla();
            b.forma.armar(m, 0, origenCara(0, gesto), tono(b.p.piel));
            expect(m.cuantos, greaterThan(1000));
            final cam = Camara()
              ..o = const V3(0, 0, -.9)
              ..foco = 2350
              ..cx = 350 + k * 700
              ..cy = 390
              ..lista();
            Escena()
              ..luz = const V3(-.45, .70, -.90).unidad
              ..agregar(m.lista(), [Marco.giro(V3.cero, 3.14159 + giro, .05)], cam)
              ..dibujar(c, p);
          }
          final im = await rec.endRecording().toImage(w.toInt(), 760);
          File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
          im.dispose();
        }

        await caras('${n}1_rostro', const [(0, Gesto.normal), (.65, Gesto.normal), (1.5, Gesto.normal)]);
        await caras('${n}2_gestos', const [(0, Gesto.esfuerzo), (0, Gesto.dolor), (0, Gesto.parpadeo)]);
        piel.dispose();
      });
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
