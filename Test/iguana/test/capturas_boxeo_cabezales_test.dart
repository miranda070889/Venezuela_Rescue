// Genera build/capturas/bc*.png: los cabezales y los guantes de kickboxing y de muay thai, en los
// cinco boxeadores, de varios lados, con heridas, en la pelea y en primera persona.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas de los cabezales y los guantes nuevos', (tester) async {
    await tester.runAsync(() async {
      final letra = File('C:/Windows/Fonts/segoeuib.ttf');
      if (letra.existsSync()) await (FontLoader('Segoe UI')..addFont(letra.readAsBytes().then((b) => b.buffer.asByteData()))).load();
      Directory('build/capturas').createSync(recursive: true);
      Future<void> guardar(String n, int w, int h, void Function(Canvas) f) async {
        final rec = PictureRecorder();
        f(Canvas(rec));
        final im = await rec.endRecording().toImage(w, h);
        File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      Future<void> tabla(String n, List<Picture> v, int cols, double ancho, double alto) => guardar(n, (cols * ancho).toInt(), ((v.length + cols - 1) ~/ cols * alto).toInt(), (c) {
        c.drawPaint(Paint()..color = const Color(0xff2a3350));
        for (final (i, p) in v.indexed) {
          c
            ..save()
            ..translate(i % cols * ancho, i ~/ cols * alto)
            ..drawPicture(p)
            ..restore();
        }
      });

      Picture cara(PintorBoxeo f, double giro, double zoom) {
        final rec = PictureRecorder();
        f.retrato(Canvas(rec), const Size(330, 330), 0, zoom, giro);
        return rec.endRecording();
      }

      // Cada boxeador con cada cabezal (y sin nada al final, para ver que vuelve a ser el de antes).
      for (final p in peleadores) {
        final f = await PintorBoxeo.crear(p, peleadores[0], miRopa: const Atuendo(1, 0), suRopa: const Atuendo(2, 1), soloRetrato: true);
        final v = <Picture>[];
        for (final (i, color) in const [(1, 1), (2, 2), (3, 2), (4, 0), (0, 0)]) {
          await f.vestir(0, Atuendo(1, 0, cabezal: i, colorCabezal: color));
          f.heridasDeFicha(0, i == 2 || i == 3 ? heridaFrente | heridaOjo : 0);
          for (final giro in const [.35, -.35, -1.2, 1.9, 3.5]) {
            v.add(cara(f, giro, .55));
          }
        }
        // El acercamiento usa la piel sola.
        await f.acercar(0);
        await f.vestir(0, const Atuendo(1, 0, tipoGuante: 1, cabezal: 2));
        for (final giro in const [.35, -.35, -1.2, 1.9, 3.5]) {
          v.add(cara(f, giro, 1));
        }
        await tabla('bc1_${p.id}', v, 5, 330, 330);
        f.soltar();
      }

      // Los guantes, en la ficha y con cada enfoque que los deja ver.
      final f = await PintorBoxeo.crear(peleadores[0], peleadores[4], miRopa: const Atuendo(1, 0), suRopa: const Atuendo(2, 1), soloRetrato: true);
      final manos = <Picture>[];
      for (final (t, g, d) in const [(1, 0, 0), (1, 2, 4), (2, 5, 0), (3, 5, 0), (3, 0, 0)]) {
        for (var n = 0; n < 2; n++) {
          await f.vestir(n, Atuendo(1, g, diseno: d, tipoGuante: t));
        }
        for (final e in const [Enfoque.busto, Enfoque.brazoIzq, Enfoque.brazoDer]) {
          for (var n = 0; n < 2; n++) {
            f.enfocar(n, e);
          }
          for (var i = 0; i < 90; i++) {
            f.pasarRetratos(1 / 30);
          }
          for (var n = 0; n < 2; n++) {
            final rec = PictureRecorder();
            f.retrato(Canvas(rec), const Size(380, 440), n);
            manos.add(rec.endRecording());
          }
        }
      }
      await tabla('bc2_manos', manos, 6, 380, 440);
      f.soltar();
      await guardar('bc2_dibujos', 256 * 5, 512, (c) {
        for (final (i, a) in const [Atuendo(0, 0, tipoGuante: 1), Atuendo(0, 2, diseno: 4, tipoGuante: 1), Atuendo(0, 5, tipoGuante: 2), Atuendo(0, 5, tipoGuante: 3), Atuendo(0, 0, tipoGuante: 3)].indexed) {
          c
            ..save()
            ..translate(i * 256, 0);
          pintarGuante(c, a);
          c.translate(64, 256);
          pintarCabezal(c, Atuendo(0, 0, cabezal: i.clamp(1, 4), colorCabezal: i));
          c.restore();
        }
      });

      // En la pelea.
      for (final (k, (yo, su, mia, suya)) in const [
        (0, 1, Atuendo(1, 0, tipoGuante: 1, cabezal: 1, colorCabezal: 1), Atuendo(2, 5, tipoGuante: 2, cabezal: 4, colorCabezal: 0)),
        (4, 2, Atuendo(3, 5, tipoGuante: 3, cabezal: 2, colorCabezal: 4), Atuendo(2, 2, diseno: 4, tipoGuante: 1, cabezal: 3, colorCabezal: 2)),
      ].indexed) {
        final pintor = await PintorBoxeo.crear(peleadores[yo], peleadores[su], miRopa: mia, suRopa: suya);
        void corre(Combate c, double s) {
          for (var t = 0.0; t < s; t += 1 / 60) {
            c.paso(1 / 60);
            c.sucesos
              ..forEach(pintor.suceso)
              ..clear();
            pintor.cuadro(c, 1 / 60);
          }
        }

        Future<void> foto(String n, Combate c) => guardar('bc3_${k}_$n', 1600, 720, (g) => pintor.pintar(g, const Size(1600, 720), c));
        Combate nuevo() {
          final c = Combate(mio: peleadores[yo], suyo: peleadores[su]);
          corre(c, segundosPresentacion + .4);
          c.yo.x = -.43;
          c.rival.x = .43;
          corre(c, .8);
          return c;
        }

        final c = nuevo();
        await foto('guardia', c);
        // Con todo puesto tiene que seguir cabiendo y siendo rápido.
        double mide() {
          final reloj = Stopwatch()..start();
          for (var i = 0; i < 120; i++) {
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), const Size(1600, 720), c);
            rec.endRecording().dispose();
          }
          return reloj.elapsedMicroseconds / 120000;
        }

        mide();
        final lleno = mide(), cuantos = pintor.vertices;
        pintor.yo.vestir(const Atuendo(1, 0));
        pintor.rival.vestir(const Atuendo(2, 1));
        debugPrint('Con todo: $cuantos vértices, ${lleno.toStringAsFixed(2)} ms; sin nada: ${mide().toStringAsFixed(2)} ms');
        pintor.yo.vestir(mia);
        pintor.rival.vestir(suya);
        expect(cuantos, lessThan(Escena.tope));
        c.yo.heridas = c.rival.heridas = 3;
        c.yo.cabeza = c.rival.cabeza = 30;
        c.lanzar(c.yo, Golpe.ganchoIzq);
        corre(c, Golpe.ganchoIzq.impacto + .05);
        await foto('gancho', c);
        corre(c, .8);
        c.lanzar(c.rival, Golpe.recto);
        corre(c, Golpe.recto.impacto + .03);
        await foto('directo', c);
        pintor.cambiarVista();
        final o = nuevo();
        await foto('ojos', o);
        o.lanzar(o.yo, Golpe.jab);
        corre(o, Golpe.jab.impacto);
        await foto('ojos_jab', o);
        pintor.soltar();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
