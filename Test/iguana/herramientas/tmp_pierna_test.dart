// Temporal: la geometría de cada pierna, en los ejes del boxeador (x derecha, z hacia el rival).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/animacion.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';

void main() {
  test('piernas', () {
    for (final i in [0, 2, 3, 4]) {
      final p = peleadores[i], cuerpo = CuerpoBoxeador(p, 0, const Atuendo(0, 0));
      final angMin = [999.0, 999.0], angMax = [0.0, 0.0], afuera = [0.0, 0.0], adelante = [0.0, 0.0], pisoMax = [0.0, 0.0];
      for (final (ade, lado) in const [(0.0, 0.0), (1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (.7, .7)]) {
        final c = Combate(mio: p, suyo: peleadores[1])..cambiarFase(Fase.pelea, 1, 100);
        c.yo.x = ade < 0 ? .3 : -1.6;
        c.rival.x = 2.4;
        final a = Animador(cuerpo);
        for (var k = 0; k < 110; k++) {
          c.mover(c.yo, ade, lado);
          c.paso(1 / 60);
          a.cuadro(c.yo, c.rival, 1 / 60);
          if (k < 20) continue;
          final m = esqueleto(cuerpo, a.q), r = Marco.giro(V3(c.yo.x, 0, c.yo.z), c.yo.giro);
          V3 loc(V3 v) {
            final d = v - r.o;
            return V3(d.punto(r.ex), d.punto(r.ey), d.punto(r.ez));
          }

          for (final (l, base, pie) in [(0, mPiernaI, mPieI), (1, mPiernaD, mPieD)]) {
            final cad = loc(m[base].o), rod = loc(m[base + filasPierna ~/ 2].o), tob = loc(m[base + filasPierna - 1].o);
            final x = cad - rod, y = tob - rod, ang = acos((x.punto(y) / x.largo / y.largo).clamp(-1.0, 1.0)) * 180 / pi;
            angMin[l] = min(angMin[l], ang);
            angMax[l] = max(angMax[l], ang);
            // Cuánto se sale la rodilla hacia el costado de la línea cadera-tobillo (+: hacia afuera).
            final u = (tob.y - cad.y) == 0 ? 0.0 : (rod.y - cad.y) / (tob.y - cad.y);
            afuera[l] = max(afuera[l], (rod.x - (cad.x + (tob.x - cad.x) * u)) * (l == 0 ? -1 : 1));
            adelante[l] = max(adelante[l], rod.z - tob.z);
            // Si la pierna no alcanza, el pie queda en el aire: cuánto sube el pie que debería estar apoyado.
            final q = l == 0 ? a.q.pieI : a.q.pieD, tc = l == 0 ? a.q.taconI : a.q.taconD, s = cuerpo.s;
            final meta = V3(q.x * s, (q.y + .088 + tc * .06) * s, q.z * s);
            if (a.q.pata == 0) pisoMax[l] = max(pisoMax[l], (loc(m[pie].o) - meta).largo);
          }
        }
      }
      String d(List<double> v) => '${v[0].toStringAsFixed(3)}/${v[1].toStringAsFixed(3)}';
      // ignore: avoid_print
      print('${p.id}: rodilla ${angMin[0].round()}-${angMax[0].round()}° / ${angMin[1].round()}-${angMax[1].round()}°, sale al costado ${d(afuera)} m, delante del tobillo ${d(adelante)} m, no llega por ${d(pisoMax)} m');
    }
  });
}
