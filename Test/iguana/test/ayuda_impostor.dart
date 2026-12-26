import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/impostor/reglas.dart';

import 'impostor_test.dart' show dt, partida;

/// Partidas completas de máquinas: que terminen y que nadie se quede trancado. Repartidas en varios archivos para que
/// corran a la vez.
void partidasDeMaquinas(int parte) => test('las máquinas juegan hasta el final ($parte)', () {
  final fines = <String>[];
  var guardadas = 0, trancadas = 0;
  for (var s = parte; s < 12; s += 4) {
    final c = partida(s * 17 + 3, n: 3 + s % 4), ms = [for (final b in c.todos) MaquinaImpostor(c, b)];
    final quieto = {for (final b in c.todos) b: 0.0}, donde = {for (final b in c.todos) b: (b.x, b.z)};
    var t = 0.0;
    for (; t < 1100 && c.fase != Fase.fin; t += dt) {
      for (final m in ms) {
        m.paso(dt);
      }
      c.paso(dt);
      c.sucesos.clear();
      for (final b in c.todos) {
        final (x, z) = donde[b]!;
        if ((b.x - x).abs() + (b.z - z).abs() > .5 || c.fase != Fase.pelea || !b.enPie || b.fuera || c.enGuardia(b)) {
          quieto[b] = 0;
          donde[b] = (b.x, b.z);
        } else if ((quieto[b] = quieto[b]! + dt) > 15) {
          trancadas++;
          quieto[b] = 0;
          // ignore: avoid_print
          print('semilla $s: ${b.puesto} quieto en ${b.x} ${b.alto} ${b.z} ${b.accion}');
        }
      }
    }
    expect(c.fase, Fase.fin, reason: 'semilla $s');
    expect(c.gemas.length, gemasPara(c.todos.length));
    fines.add('${c.todos.length} jugadores: ${c.fin!.name} en el round ${c.asalto}, cofre ${c.enElCofre}, muertos ${c.muertos.length}');
    guardadas += c.enElCofre;
  }
  // ignore: avoid_print
  print('${fines.join('\n')}\nquietos $trancadas, guardadas $guardadas');
  expect(trancadas, lessThan(2));
}, timeout: const Timeout(Duration(minutes: 5)));
