// Genera build/capturas/fa_*.png: La Fábrica hacia todos lados, el agua, la escalera, las cadenas, la
// plataforma, la caída y el ahogo.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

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
  testWidgets('capturas de la fábrica', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: Escenario.fabrica);
      late Combate c;
      Combate nueva([double tiempo = 5]) => Combate(mio: peleadores[0], suyo: peleadores[1], fabrica: true, correr: true, objetos: Objetos(3))..cambiarFase(Fase.pelea, 1 + tiempo ~/ segundosAsalto, segundosAsalto - tiempo % segundosAsalto);
      void corre(double s, [void Function()? orden]) {
        for (var x = 0.0; x < s - 1e-6; x += 1 / 60) {
          orden?.call();
          c.paso(1 / 60);
          c.sucesos.forEach(pintor.suceso);
          c.sucesos.clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      var peor = 0.0;
      Picture foto() {
        final r = PictureRecorder(), reloj = Stopwatch()..start();
        pintor.pintar(Canvas(r)..clipRect(Offset.zero & _tam), _tam, c);
        peor = max(peor, reloj.elapsedMicroseconds / 1000);
        expect(pintor.verticesCalle, lessThan(29000));
        return r.endRecording();
      }

      void pon(Boxeador b, double x, double z, [double alto = 0]) => b
        ..x = x
        ..z = z
        ..alto = alto;

      // Los dos frente a frente, vistos hacia [mira].
      void frente(double mira, double x, double z, double alto) {
        final a = -(mira - .20);
        pon(c.yo, x - .5 * cos(a), z - .5 * sin(a), alto);
        pon(c.rival, x + .5 * cos(a), z + .5 * sin(a), alto);
      }

      // Hacia todos lados, abajo, seco y con agua.
      for (final (nombre, tiempo) in const [('fa_seco', 5.0), ('fa_agua', 130.0)]) {
        final l = <Picture>[];
        for (final (mira, x, z) in const [(0.0, 0.0, 0.0), (pi / 2, 0.0, 0.0), (pi, 0.0, 0.0), (-pi / 2, 0.0, 0.0), (.7, -1.6, -1.2), (2.6, 1.6, 1.6)]) {
          c = nueva(tiempo);
          frente(mira, x, z, 0);
          corre(1.2);
          l.add(foto());
        }
        await _lamina(nombre, l);
      }

      // El camino: la escalera, el rellano, las cadenas y la plataforma.
      final sube = <Picture>[];
      c = nueva(120);
      pon(c.rival, .8, .5);
      pon(c.yo, -2.4, -1.8);
      corre(.5);
      sube.add(foto());
      c.subir(c.yo);
      corre(1.0);
      sube.add(foto());
      corre(1.0);
      sube.add(foto());
      corre(1.2);
      sube.add(foto());
      for (var j = 0; j < 4; j++) {
        while (!(c.puedeSaltar(c.yo) && c.buenMomento(c.sitioDe(c.yo), c.destinoDe(c.yo)))) {
          corre(1 / 60);
        }
        if (j == 1) sube.add(foto());
        c.saltarCadena(c.yo);
        corre(.25);
        if (j < 2) sube.add(foto());
        corre(.8);
        if (j == 0 || j == 3) sube.add(foto());
      }
      await _lamina('fa_sube', sube);

      // Arriba, hacia todos lados; empujado, cayendo, y abajo.
      final alto = <Picture>[];
      for (final mira in const [0.0, pi / 2, pi, -pi / 2]) {
        c = nueva(150);
        frente(mira, 4.35, 2.2, pisoAlto);
        corre(1.2);
        alto.add(foto());
      }
      c = nueva(150);
      pon(c.yo, 4.92, 2.2, pisoAlto);
      pon(c.rival, 5.75, 2.2, pisoAlto);
      corre(.6);
      c.lanzar(c.yo, Golpe.frontal);
      corre(.75);
      alto.add(foto());
      for (var i = 0; i < 4; i++) {
        corre(i < 3 ? .22 : 1.2);
        alto.add(foto());
      }
      await _lamina('fa_plataforma', alto);
      // La del selector: python -c "from PIL import Image; Image.open('build/capturas/fa_sitio.png').convert('RGB').save('assets/boxeo/sitio_fabrica.webp', quality=88)"
      c = nueva(95);
      frente(-1.2, 4.2, 2.2, pisoAlto);
      corre(1.4);
      await _lamina('fa_sitio', [foto()], cols: 1);

      // Resbala de una cadena, y ahoga.
      final otras = <Picture>[];
      c = nueva(150);
      pon(c.yo, -3.0, 2.2, pisoAlto);
      corre(.3);
      while (c.buenMomento(0, 1)) {
        corre(1 / 60);
      }
      c.saltarCadena(c.yo);
      for (final s in const [.3, .35, .35, .6]) {
        corre(s);
        otras.add(foto());
      }
      for (final yo in const [true, false]) {
        c = nueva(yo ? 110 : 170);
        pon(c.yo, -.4, 0);
        pon(c.rival, .4, 0);
        corre(.5);
        final a = yo ? c.yo : c.rival, b = yo ? c.rival : c.yo;
        b
          ..accion = Accion.aturdido
          ..tAccion = 0;
        corre(.1);
        expect(c.ahogar(a), isTrue);
        corre(.35);
        if (yo) otras.add(foto());
        corre(1.2);
        otras.add(foto());
      }
      // Tendido en el agua, y uno arriba y el otro abajo.
      c = nueva(160);
      frente(0, 0, 0, 0);
      corre(.3);
      c.derribar(c.rival);
      corre(2);
      otras.add(foto());
      c = nueva(180);
      pon(c.yo, 4.0, 2.2, pisoAlto);
      pon(c.rival, .5, 0);
      corre(1.5);
      otras.add(foto());
      pintor.cambiarVista();
      corre(.3);
      otras.add(foto());
      frente(0, 0, 0, 0);
      corre(.5);
      otras.add(foto());
      await _lamina('fa_otras', otras);
      // ignore: avoid_print
      print('el cuadro más lento: ${peor.toStringAsFixed(1)} ms');
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
