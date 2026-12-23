// Genera build/capturas/jl_*.png: la jaula hacia sus lados, y alguien que trepa, se mueve, salta y se cae.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

const _tam = Size(800, 360);

Future<void> _lamina(String nombre, List<void Function(Canvas)> fotos, {int cols = 3}) async {
  final rec = PictureRecorder(), k = Canvas(rec);
  for (final (i, f) in fotos.indexed) {
    k
      ..save()
      ..translate(i % cols * _tam.width, i ~/ cols * _tam.height);
    f(k);
    k.restore();
  }
  final im = await rec.endRecording().toImage((_tam.width * cols).toInt(), (_tam.height * (fotos.length / cols).ceil()).toInt());
  File('build/capturas/$nombre.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
  im.dispose();
}

void main() {
  testWidgets('capturas de la jaula', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: Escenario.jaula);
      late Combate c;
      Combate nueva() => Combate(mio: peleadores[0], suyo: peleadores[1], jaula: true, correr: true, objetos: Objetos(3))..cambiarFase(Fase.pelea, 1, 90);
      void corre(double s, [void Function()? orden]) {
        for (var x = 0.0; x < s - 1e-6; x += 1 / 60) {
          orden?.call();
          c.paso(1 / 60);
          c.sucesos.forEach(pintor.suceso);
          c.sucesos.clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      Picture foto() {
        final r = PictureRecorder(), reloj = Stopwatch()..start();
        pintor.pintar(Canvas(r)..clipRect(Offset.zero & _tam), _tam, c);
        debugPrint('${pintor.verticesCalle} vértices, ${reloj.elapsedMilliseconds} ms');
        expect(pintor.verticesCalle, lessThan(29000));
        return r.endRecording();
      }

      final lados = <Picture>[];
      for (final (mira, x, z, ojos) in [(0.0, 0.0, 0.0, false), (pi / 2, 0.0, 0.0, false), (pi, .0, .0, false), (-pi / 2, 0.0, 0.0, false), (.7, 2.0, -1.6, false), (2.4, -1.8, 1.8, false), (0.0, 0.0, 0.0, true), (pi * .75, 0.0, 0.0, true), (-pi / 2, 2.0, .0, true)]) {
        c = nueva();
        final a = ojos ? pi / 2 - mira : -(mira - .20);
        c.yo
          ..x = x - .5 * cos(a)
          ..z = z - .5 * sin(a);
        c.rival
          ..x = x + .5 * cos(a)
          ..z = z + .5 * sin(a);
        if ((pintor.vista == Vista.ojos) != ojos) pintor.cambiarVista();
        corre(1.5);
        lados.add(foto());
      }
      await _lamina('jl_lados', [for (final p in lados) (k) => k.drawPicture(p)]);
      if (pintor.vista == Vista.ojos) pintor.cambiarVista();

      final fotos = <Picture>[];
      void toma() => fotos.add(foto());
      c = nueva();
      c.yo
        ..x = -.35
        ..z = 2.95;
      c.rival
        ..x = -.2
        ..z = 1.6;
      corre(.8);
      toma(); // Las flechas.
      expect(c.trepar(c.yo), isTrue);
      corre(.35);
      toma();
      corre(1.4, () => c.mover(c.yo, 1, 0));
      toma();
      corre(1.2, () => c.mover(c.yo, 0, 1));
      toma();
      corre(1.2, () => c.mover(c.yo, 0, 1));
      toma();
      // Se le acaba el aire.
      c.yo.energia = .5;
      corre(.18);
      toma();
      corre(.25);
      toma();
      corre(.25);
      toma();
      corre(.6);
      toma();
      // Otra vez arriba, y le salta encima.
      corre(2.5);
      c.yo
        ..energia = 100
        ..agotado = 0
        ..x = -.35
        ..z = 2.95;
      c.rival
        ..x = -.2
        ..z = .9;
      corre(.3);
      expect(c.trepar(c.yo), isTrue);
      corre(2.0, () => c.mover(c.yo, 1, 0));
      toma();
      expect(c.lanzar(c.yo, Golpe.jab), isTrue);
      corre(.22);
      toma();
      corre(.15);
      toma();
      corre(.3);
      toma();
      // Y el rival, visto con los ojos y de afuera.
      c = nueva();
      c.objetos!.lista.clear();
      c.rival
        ..x = 2.95
        ..z = 0;
      c.yo
        ..x = 1.3
        ..z = .2;
      corre(.3);
      expect(c.trepar(c.rival), isTrue);
      corre(2.0, () => c.mover(c.rival, 1, 0));
      toma();
      pintor.cambiarVista();
      corre(.3);
      toma();
      await _lamina('jl_trepa', [for (final p in fotos) (k) => k.drawPicture(p)]);
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
