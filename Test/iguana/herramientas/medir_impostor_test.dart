// Mide cuánto cuesta cada cuadro del Impostor con los seis juntos: flutter test herramientas/medir_impostor_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('los seis juntos', (t) async {
    await t.runAsync(() async {
      final azar = Random(4), ropas = Atuendo.variosDistintos([for (var i = 0; i < 6; i++) Atuendo.alAzar(azar).deCalle], 4);
      final k = CombateImpostor(mio: peleadores[0], rivales: peleadores.sublist(1, 6), semillaPartida: 4, ropas: ropas);
      final carga = Stopwatch()..start(), p = await PintorImpostor.crear([for (final b in k.todos) (b.p, ropas[b.puesto])], const ['a', 'b', 'c', 'd', 'e', 'f']);
      // ignore: avoid_print
      print('cargar: ${carga.elapsedMilliseconds} ms');
      final ms = [for (final b in k.otros) MaquinaImpostor(k, b)];
      for (final (sitio, x0, z0) in const [('calle', .4, 2.6), ('garage', 1.0, 8.6)]) {
        for (final ancho in const [1.5, 3.2]) {
          k.cambiarFase(Fase.pelea, 1, 80);
          final tm = <String, int>{};
          var n = 0, nv = 0;
          void mide(String q, void Function() f) {
            final r = Stopwatch()..start();
            f();
            if (n >= 40) tm[q] = (tm[q] ?? 0) + r.elapsedMicroseconds;
          }

          for (; n < 160; n++) {
            for (final b in k.todos) {
              final a = b.puesto / 6 * 2 * pi, r = sitio == 'garage' ? ancho * .5 : ancho * .7;
              if (n == 0) {
                b
                  ..x = x0 + sin(a) * r
                  ..z = z0 + cos(a) * r * .8
                  ..alto = alturaDePiso(x0, z0, 0);
              }
              b
                ..cabeza = 90
                ..cuerpo = 90;
              if (!b.enPie) b.accion = Accion.libre;
              final d = sqrt(pow(b.x - x0, 2) + pow(b.z - z0, 2));
              if (d > ancho) {
                b
                  ..x = x0 + (b.x - x0) * ancho / d
                  ..z = z0 + (b.z - z0) * ancho / d;
              }
            }
            mide('maquinas', () {
              for (final m in ms) {
                m.paso(1 / 60);
              }
            });
            mide('reglas', () => k.paso(1 / 60));
            k.sucesos.clear();
            mide('cuadro', () => p.cuadro(k, 1 / 60));
            final rec = PictureRecorder();
            mide('pintar', () => p.pintar(Canvas(rec), const Size(800, 360), k));
            rec.endRecording().dispose();
            nv = max(nv, p.vertices);
          }
          // ignore: avoid_print
          print('$sitio $ancho: ${tm.entries.map((e) => '${e.key} ${(e.value / 120000).toStringAsFixed(2)}').join(', ')} ms; $nv vértices');
        }
      }
      // Cómo se ven, a tres distancias.
      Directory('build/capturas').createSync(recursive: true);
      final rec = PictureRecorder(), c = Canvas(rec);
      for (var f = 0; f < 6; f++) {
        final lejos = const [1.6, 2.6, 4.2][f % 3];
        for (final b in k.todos) {
          b
            ..x = -1.6 + b.puesto * .75
            ..z = 2.0 + (b.puesto % 2) * .25
            ..alto = alturaDePiso(b.x, b.z, 0)
            ..giro = (f < 3 ? 0 : pi) + (b.puesto - 2.5) * .16
            ..accion = Accion.libre
            ..golpe = null
            ..vx = 0
            ..vz = 0;
        }
        k.gemas[0].enElBolso(1);
        k.gemas[1].enElBolso(2);
        for (var i = 0; i < 25; i++) {
          p.cuadro(k, 1 / 60);
        }
        p.camara
          ..o = V3(.2, 1.7, 2.1 - lejos)
          ..giro = 0
          ..baja = .13
          ..lado = 0;
        c
          ..save()
          ..translate((f % 3) * 800, (f ~/ 3) * 600);
        p.pintar(c, const Size(800, 600), k);
        c.restore();
      }
      final im = await rec.endRecording().toImage(2400, 1200);
      File('build/capturas/im_detalle.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      p.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
