// Temporal: las piernas de los tres en una pelea de máquinas, cuadro a cuadro, vistas por detrás y de lado.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('fotos', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      const w = 300.0, h = 380.0, cols = 8;
      final nombre = Platform.environment['FOTO'] ?? 'tmp_piernas';
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[3], escenario: Escenario.calle, otro: peleadores[4], miRopa: const Atuendo(5, 0, zapato: 1), suRopa: const Atuendo(2, 1, zapato: 2), suRopa2: const Atuendo(3, 3));
      final c = Combate(mio: peleadores[0], suyo: peleadores[3], mas: [peleadores[4]], objetos: Objetos(5), semilla: 9);
      final ms = [for (final b in c.todos) Maquina(c, quien: b)];
      c.cambiarFase(Fase.pelea, 1, 180);
      void corre(int n) {
        for (var i = 0; i < n; i++) {
          for (final m in ms) {
            m.paso(1 / 60);
          }
          c.paso(1 / 60);
          for (final s in c.sucesos) {
            pintor.suceso(s);
          }
          c.sucesos.clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      corre(60 * 6);
      final rec = PictureRecorder(), k = Canvas(rec);
      for (var col = 0; col < cols; col++) {
        corre(6);
        for (final (fila, b) in [c.yo, c.rival, c.yo, c.rival].indexed) {
          // Las dos primeras filas, por detrás y un poco de lado (como en la foto); las otras dos, de frente.
          final cam = pintor.camara, o0 = cam.o, g0 = cam.giro, b0 = cam.baja;
          final a = b.giro + (fila < 2 ? .55 : 3.14 + .55);
          cam
            ..o = V3(b.x - 2.4 * Marco.giro(V3.cero, a).ez.x, .72, b.z - 2.4 * Marco.giro(V3.cero, a).ez.z)
            ..giro = a
            ..baja = .05
            ..lista();
          k
            ..save()
            ..translate(col * w, fila * h)
            ..clipRect(const Rect.fromLTWH(0, 0, w, h));
          pintor.pintar(k, const Size(w, h), c);
          k.restore();
          cam
            ..o = o0
            ..giro = g0
            ..baja = b0;
        }
      }
      final im = await rec.endRecording().toImage((w * cols).toInt(), (h * 4).toInt());
      File('build/capturas/$nombre.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      im.dispose();
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 4)));
}
