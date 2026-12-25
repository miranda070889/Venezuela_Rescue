import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';

import 'casa_test.dart' show casa, dt, pies;

/// Peleas completas de tres máquinas en La Casa. Repartidas en dos archivos para que corran a la vez.
void peleasEnCasa(int desde, int hasta) {
  test('semillas $desde a $hasta: las máquinas se buscan, se encuentran y terminan la pelea sin quedarse trancadas', () {
    var peleas = 0, terminadas = 0, arribas = 0;
    final encuentros = <double>[];
    for (var s = desde; s <= hasta; s++) {
      final c = casa(s), ms = [for (final b in c.todos) Maquina(c, quien: b, nivel: .7)];
      var t = 0.0, encuentro = -1.0;
      final quieto = [for (final _ in c.todos) 0.0], donde = [for (final b in c.todos) pies(b)];
      while (t < 900 && c.fase != Fase.fin) {
        for (final m in ms) {
          m.paso(dt);
        }
        c.paso(dt);
        c.sucesos.clear();
        t += dt;
        if (c.fase != Fase.pelea) continue;
        if (encuentro < 0 && c.todos.any(c.enGuardia)) encuentro = t;
        for (final (i, b) in c.todos.indexed) {
          if (b.alto > 5) arribas++;
          final (x, z) = fueraDeParedes(b.x, b.z, b.alto, radioCuerpo - .1);
          expect((x - b.x).abs() + (z - b.z).abs(), lessThan(.02), reason: 'semilla $s: ${b.x} ${b.alto} ${b.z} dentro de una pared');
          if ((pies(b) - donde[i]).largo > .5 || c.enGuardia(b) || !b.enPie || b.fuera) {
            quieto[i] = 0;
            donde[i] = pies(b);
          } else if ((quieto[i] += dt) > 12) {
            fail('semilla $s: el puesto $i lleva 12 s quieto en ${b.x}, ${b.alto}, ${b.z} (${b.accion})');
          }
        }
      }
      peleas++;
      if (c.fase == Fase.fin) terminadas++;
      encuentros.add(encuentro);
    }
    printOnFailure('$encuentros');
    // ignore: avoid_print
    print('terminadas $terminadas de $peleas; primer encuentro (s): ${encuentros.map((e) => e.toStringAsFixed(0)).join(' ')}; cuadros en la placa: $arribas');
    expect(terminadas, peleas);
    expect(encuentros.every((e) => e > 0), isTrue);
    expect(arribas, greaterThan(0));
  });
}
