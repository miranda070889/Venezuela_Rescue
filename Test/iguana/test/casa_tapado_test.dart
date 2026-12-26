// Lo que queda detrás de una casa no se dibuja: que quitarlo no se note en ninguna parte.
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/calle.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/motor3d.dart';

void main() {
  testWidgets('quitar lo tapado no cambia lo que se ve', (t) async {
    await t.runAsync(() async {
      const w = 240, h = 135;
      final calle = await Calle.abrir(planoCasa);
      final malas = <String>[];
      var antes = 0, despues = 0, peor = 0, n = 0;
      Future<Uint8List> foto(Camara cam, bool quita) async {
        final rec = PictureRecorder(), c = Canvas(rec);
        calle
          ..quitaLoTapado = quita
          ..hojas = [for (final _ in puertasCasa) pasosHoja - 1]
          ..pintar(c, const Size(w * 1.0, h * 1.0), cam, 0);
        final im = await rec.endRecording().toImage(w, h);
        final b = (await im.toByteData(format: ImageByteFormat.rawRgba))!.buffer.asUint8List();
        im.dispose();
        return b;
      }

      for (final (i, s) in sitiosCasa.indexed) {
        for (var g = 0; g < 4; g++) {
          final cam = Camara()
            ..o = s + V3(0, i.isEven || s.y == dyCama ? 1.5 : 2.3, 0)
            ..giro = (g + i * .37) * pi / 2
            ..baja = i.isEven ? .02 : .12
            ..foco = 140
            ..cx = w / 2
            ..cy = h / 2
            ..lista();
          final a = await foto(cam, false);
          antes += calle.vertices;
          final b = await foto(cam, true);
          despues += calle.vertices;
          peor = max(peor, calle.vertices);
          n++;
          var mal = 0, sx = 0, sy = 0;
          for (var k = 0; k < a.length; k += 4) {
            if ((a[k] - b[k]).abs() + (a[k + 1] - b[k + 1]).abs() + (a[k + 2] - b[k + 2]).abs() < 90) continue;
            mal++;
            sx += k ~/ 4 % w;
            sy += k ~/ 4 ~/ w;
          }
          if (mal > 60) {
            // Qué hay en ese rumbo, para dar con la casa que tapa de más.
            final d = cam.marco.ez + cam.marco.ex * ((sx / mal - w / 2) / 140) - cam.marco.ey * ((sy / mal - h / 2) / 140);
            final l = [for (final m in macizosCasa) if (!m.nada && !m.reja && !m.hueco) (m.corta(cam.o, cam.o + d * 60) ?? 9, m)]..sort((p, q) => p.$1.compareTo(q.$1));
            malas.add('sitio $i ${s.x},${s.z} rumbo $g: $mal puntos en ${sx ~/ mal},${sy ~/ mal} · ${[for (final (k, m) in l.take(3)) if (k < 2) '${(k * 60).toStringAsFixed(1)}m [${m.x0}..${m.x1} ${m.y0}..${m.y1} ${m.z0}..${m.z1}]'].join(' ')}');
          }
        }
      }
      // ignore: avoid_print
      print('de ${antes ~/ n} a ${despues ~/ n} vértices por vista; la peor, $peor');
      calle.soltar();
      expect(malas, isEmpty, reason: malas.join('\n'));
    });
  }, timeout: const Timeout(Duration(minutes: 4)));
}
