// Genera build/capturas/pl_*.png: La Placa mirando hacia todos los lados. Las "foto_N" van sin boxeadores, desde
// el centro y con el mismo rumbo y ángulo que la foto N, para compararlas.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/calle.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('La Placa', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      Future<void> guardar(String n, Size s, void Function(Canvas) f) async {
        final rec = PictureRecorder();
        f(Canvas(rec));
        final im = await rec.endRecording().toImage(s.width.toInt(), s.height.toInt());
        File('build/capturas/pl_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      final calle = await Calle.abrir(planoPlaca);
      const foto = Size(1100, 619);
      for (final (n, g) in const [(2, 0.0), (1, 49.0), (0, 92.0), (8, 133.0), (7, 173.0), (5, 210.0), (4, 240.0), (6, 274.0), (3, 320.0)]) {
        final cam = Camara()
          ..o = const V3(0, 1.6, 0)
          ..giro = g * pi / 180
          ..baja = 9 * pi / 180
          ..foco = 815
          ..cx = 550
          ..cy = 310
          ..lista();
        await guardar('foto_$n', foto, (c) => calle.pintar(c, foto, cam, 0));
        expect(calle.vertices, inInclusiveRange(1, 29000));
      }
      calle.soltar();

      const tam = Size(1600, 720);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: Escenario.placa);
      for (final (n, mira, x, z) in const [('lamina', 0.0, 0.0, 0.0), ('patio', pi / 2, 0.0, 0.0), ('muro', pi, 0.0, 0.0), ('mangos', -pi / 2, 0.0, 0.0), ('esquinaNE', .8, 2.2, 2.2), ('esquinaSE', 2.3, 2.2, -2.2), ('esquinaSO', -2.3, -2.2, -2.2), ('potrero', -.8, -2.2, 2.2), ('lejosN', 0.0, 0.0, -2.5), ('lejosS', pi, 0.0, 2.5), ('lejosE', pi / 2, -2.5, 0.0), ('lejosO', -pi / 2, 2.5, 0.0)]) {
        for (final ojos in [false, if (n == 'lamina' || n == 'mangos') true]) {
          final c = Combate(mio: peleadores[0], suyo: peleadores[1])..cambiarFase(Fase.pelea, 1, 90);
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
          await guardar('$n${ojos ? '_ojos' : ''}', tam, (k) => pintor.pintar(k, tam, c));
          expect(pintor.verticesCalle, inInclusiveRange(1, 29000));
        }
      }
      // La del selector: python -c "from PIL import Image; Image.open('build/capturas/pl_lejosN.png').convert('RGB').resize((800, 360), 3).save('assets/boxeo/sitio_placa.webp', quality=88)"
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
