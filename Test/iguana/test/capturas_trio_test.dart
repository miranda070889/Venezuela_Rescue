// Genera build/capturas/tr_*.png: una pelea de tres (todos contra todos) con dos máquinas, en la calle, y
// mide cuánto cuesta cada cuadro comparado con la de dos.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas de la pelea de tres', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      const w = 640.0, h = 360.0;
      final medidas = <String>[];
      for (final (nombre, tres, lugar) in [('dos', false, Escenario.calle), ('tres', true, Escenario.calle), ('tres_jaula', true, Escenario.jaula), ('tres_vacio', true, Escenario.vacio)]) {
        final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], escenario: lugar, otro: tres ? peleadores[4] : null, suRopa2: const Atuendo(3, 3));
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], mas: [if (tres) peleadores[4]], jaula: lugar == Escenario.jaula, vacio: lugar == Escenario.vacio, correr: true, objetos: Objetos(5), semilla: 9);
        final maquinas = [for (final b in c.todos) Maquina(c, quien: b)];
        c.cambiarFase(Fase.pelea, 1, 180);
        final rec = PictureRecorder(), k = Canvas(rec);
        var masVertices = 0, tiempo = 0, cuadros = 0, foto = 0;
        for (var i = 0; i < 60 * 40 && foto < 6; i++) {
          for (final m in maquinas) {
            m.paso(1 / 60);
          }
          c.paso(1 / 60);
          for (final s in c.sucesos) {
            pintor.suceso(s);
          }
          c.sucesos.clear();
          final reloj = Stopwatch()..start();
          pintor.cuadro(c, 1 / 60);
          final r2 = PictureRecorder();
          pintor.pintar(Canvas(r2), const Size(w, h), c);
          r2.endRecording().dispose();
          tiempo += reloj.elapsedMicroseconds;
          cuadros++;
          if (pintor.vertices > masVertices) masVertices = pintor.vertices;
          if (i % 360 == 200) {
            k
              ..save()
              ..translate((foto % 2) * w, (foto ~/ 2) * h)
              ..clipRect(const Rect.fromLTWH(0, 0, w, h));
            pintor.pintar(k, const Size(w, h), c);
            k.restore();
            foto++;
          }
        }
        final im = await rec.endRecording().toImage((w * 2).toInt(), (h * 3).toInt());
        File('build/capturas/tr_$nombre.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        medidas.add('$nombre: ${(tiempo / cuadros / 1000).toStringAsFixed(2)} ms por cuadro (CPU), hasta $masVertices vértices; vida ${[for (final b in c.todos) '${b.cabeza.round()}${b.fuera ? ' fuera (${b.lugar})' : ''}'].join(' / ')}');
        pintor.soltar();
        expect(tester.takeException(), isNull);
      }
      // ignore: avoid_print
      medidas.forEach(print);
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
