// Genera build/capturas/ob_*.png: las cajas y las armas de la calle, en el piso, en la mano, al pegar,
// lanzadas y con la vista de los ojos. Hay que mirarlas después de tocar el dibujo.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas de los objetos', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], escenario: Escenario.calle);
      var tope = 0;
      void corre(Combate c, double s) {
        for (var t = 0.0; t < s; t += 1 / 60) {
          c.paso(1 / 60);
          c.sucesos.forEach(pintor.suceso);
          c.sucesos.clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      Combate pelea({double d = .95}) {
        final c = Combate(mio: peleadores[0], suyo: peleadores[1], objetos: Objetos(3));
        corre(c, segundosPresentacion + .2);
        c.yo.x = -d / 2;
        c.rival.x = d / 2;
        c.yo.z = c.rival.z = 0;
        corre(c, .9);
        return c;
      }

      void da(Combate c, Boxeador b, Arma? a) {
        final o = a == null ? c.objetos!.lista.first : Objeto(900, a);
        o.sitio = Sitio.mano;
        b
          ..lleva = o
          ..ultimaArma = a;
      }

      Future<void> hoja(String n, int cols, int filas, double w, double h, void Function(Canvas k, int col, int fila) f) async {
        final rec = PictureRecorder(), k = Canvas(rec);
        for (var j = 0; j < filas; j++) {
          for (var i = 0; i < cols; i++) {
            k
              ..save()
              ..translate(i * w, j * h);
            f(k, i, j);
            k.restore();
          }
        }
        final im = await rec.endRecording().toImage((w * cols).toInt(), (h * filas).toInt());
        File('build/capturas/ob_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      void pinta(Canvas k, Combate c, double w, double h) {
        pintor.pintar(k, Size(w, h), c);
        if (pintor.vertices > tope) tope = pintor.vertices;
      }

      // El piso, como se ve en el teléfono: las cajas, y después todo regado.
      await hoja('piso', 1, 2, 1280, 640, (k, i, j) {
        final c = pelea(d: 1.6);
        if (j == 1) {
          for (final (n, a) in Arma.values.indexed) {
            c.objetos!.lista.add(Objeto(800 + n, a, x: -2.25 + n * .5, z: n.isEven ? .55 : -.55, giro: n * 1.1)..sitio = Sitio.piso);
          }
          corre(c, .2);
        }
        pinta(k, c, 1280, 640);
      });

      // Cada arma: en guardia, y los dos golpes, de este lado y del otro.
      for (final a in Arma.values.where((a) => a != Arma.botiquin)) {
        await hoja('arma_${a.name}', 5, 2, 620, 480, (k, i, j) {
          final c = pelea(), b = j == 0 ? c.yo : c.rival;
          da(c, b, a);
          corre(c, .4);
          if (i > 0) {
            c.lanzar(b, i < 3 ? Golpe.jab : Golpe.recto, cuerpo: i == 4);
            final g = b.golpe!;
            while (b.golpe != null && b.tGolpe < g.impacto * (i.isOdd ? .55 : 1.0)) {
              corre(c, 1 / 120);
            }
          }
          pinta(k, c, 620, 480);
        });
      }

      // El golpe entero: se carga, llega, y lo que le hace al otro.
      await hoja('secuencia', 5, 4, 640, 360, (k, i, j) {
        final c = pelea();
        da(c, c.yo, j == 3 ? Arma.llave : Arma.bate);
        corre(c, .4);
        c.lanzar(c.yo, j == 1 ? Golpe.recto : Golpe.jab, cuerpo: j == 2);
        final g = c.yo.golpe!;
        while (c.yo.golpe != null && c.yo.tGolpe < g.impacto * (i == 0 ? .6 : .99)) {
          corre(c, 1 / 120);
        }
        corre(c, const [.0, .0, .10, .26, .48][i]);
        pinta(k, c, 640, 360);
      });

      // La caja: agacharse, cargarla, lanzarla y que se rompa.
      await hoja('caja', 6, 2, 620, 480, (k, i, j) {
        final c = pelea(d: 1.7), b = j == 0 ? c.yo : c.rival;
        if (i == 0) {
          c.objetos!.lista.add(Objeto(901, Arma.bate, x: b.x, z: .4)..sitio = Sitio.piso);
          corre(c, .1);
          expect(c.agarrar(b), isTrue);
          corre(c, .24);
        } else {
          da(c, b, null);
          corre(c, .5);
          if (i > 1) {
            expect(c.lanzarObjeto(b), isTrue);
            corre(c, const [.0, .0, .16, .27, .40, .62][i]);
          }
        }
        pinta(k, c, 620, 480);
      });

      // Con la vista de los ojos.
      pintor.cambiarVista();
      await hoja('ojos', 4, 2, 640, 360, (k, i, j) {
        final c = pelea();
        da(c, c.yo, const [null, Arma.bate, Arma.navaja, Arma.cadenas][i]);
        corre(c, .4);
        if (j == 1) {
          c.lanzar(c.yo, Golpe.jab);
          final g = c.yo.golpe!;
          while (c.yo.golpe != null && c.yo.tGolpe < g.impacto * .97) {
            corre(c, 1 / 120);
          }
        }
        pinta(k, c, 640, 360);
      });
      pintor.cambiarVista();

      // Las marcas: leves.
      await hoja('heridas', 2, 1, 640, 640, (k, i, _) {
        final c = pelea();
        c.yo.heridas = i == 0 ? heridaVientre : heridaVientre | heridaFrente;
        c.rival.heridas = i == 0 ? heridaVientre : heridaVientre | heridaOjo;
        corre(c, .1);
        final cam = pintor.camara, o = cam.o;
        cam.lista();
        cam.o = o + cam.marco.ez * .55;
        pinta(k, c, 640, 640);
        cam.o = o;
      });
      pintor.soltar();
      // ignore: avoid_print
      print('hasta $tope vértices de ${Escena.tope}');
      expect(tope, lessThan(Escena.tope));
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
