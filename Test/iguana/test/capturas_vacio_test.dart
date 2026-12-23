// Genera build/capturas/vc_*.png: el disco sobre la ciudad hacia todos lados, el clinch y la caída.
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

Future<void> _lamina(String nombre, List<Picture> fotos, {int cols = 3}) async {
  final rec = PictureRecorder(), k = Canvas(rec);
  for (final (i, f) in fotos.indexed) {
    k
      ..save()
      ..translate(i % cols * _tam.width, i ~/ cols * _tam.height)
      ..drawPicture(f)
      ..restore();
  }
  final im = await rec.endRecording().toImage((_tam.width * cols).toInt(), (_tam.height * (fotos.length / cols).ceil()).toInt());
  File('build/capturas/$nombre.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
  im.dispose();
}

void main() {
  testWidgets('capturas del vacío', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: Escenario.vacio);
      late Combate c;
      Combate nueva() => Combate(mio: peleadores[0], suyo: peleadores[1], vacio: true, correr: true, objetos: Objetos(3))..cambiarFase(Fase.pelea, 1, 90);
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
        debugPrint('${pintor.verticesCalle} vértices, ${reloj.elapsedMicroseconds / 1000} ms');
        expect(pintor.verticesCalle, lessThan(29000));
        return r.endRecording();
      }

      final lados = <Picture>[];
      for (final (mira, x, z, ojos) in [(0.0, 0.0, 0.0, false), (pi / 2, 0.0, 0.0, false), (pi, .0, .0, false), (-pi / 2, 0.0, 0.0, false), (.6, 1.5, 1.6, false), (2.6, -1.6, -1.6, false), (0.0, 0.0, 0.0, true), (pi, 0.0, -1.5, true), (-pi / 2, -2.0, .0, true)]) {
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
      await _lamina('vc_lados', lados);
      if (pintor.vista == Vista.ojos) pintor.cambiarVista();

      final fotos = <Picture>[];
      void toma() => fotos.add(foto());
      void pon(double a, double b, [double z = 0]) {
        c = nueva();
        c.objetos!.lista.clear();
        c.yo
          ..x = a
          ..z = z;
        c.rival
          ..x = b
          ..z = z;
        corre(1);
      }

      pon(1.2, 2.0);
      expect(c.clinchar(c.yo), isTrue);
      c.yo.quiereClinch = true;
      corre(.6);
      toma(); // Agarrados: solo empuja uno.
      c.rival.quiereClinch = true;
      corre(.5);
      toma(); // Los dos.
      c.rival.quiereClinch = false;
      var n = 0;
      while (c.rival.enPie && n++ < 600) {
        corre(1 / 60, () {
          if (c.yo.accion == Accion.libre) c.clinchar(c.yo);
        });
        if (n == 60) toma();
      }
      expect(c.rival.cayendo, isTrue);
      for (final s in [.12, .25, .3, .4, .6, .8]) {
        corre(s);
        toma();
      }
      corre(2.5);
      toma(); // De vuelta con el que ganó.
      // Tambaleando en la orilla, y el jugador que se cae hacia el fondo.
      pon(-2.9, -2.15);
      c.lanzar(c.rival, Golpe.frontal);
      corre(.42);
      toma();
      pon(.3, .3, 0);
      c.yo
        ..x = 0
        ..z = 3.0;
      c.rival
        ..x = .1
        ..z = 2.2;
      corre(.4);
      c.lanzar(c.rival, c.rival.suVolado);
      n = 0;
      while (c.yo.enPie && n++ < 90) {
        corre(1 / 60);
      }
      corre(.35);
      toma();
      corre(.7);
      toma();
      await _lamina('vc_pelea', fotos);
      // Noqueado en la orilla: cae de espaldas y se va, sin quedarse en el aire.
      fotos.clear();
      pon(2.0, 2.75);
      c.derribar(c.rival);
      for (final s in [.12, .14, .10, .14, .20, .30]) {
        corre(s);
        toma();
      }
      await _lamina('vc_derribo', fotos);
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
