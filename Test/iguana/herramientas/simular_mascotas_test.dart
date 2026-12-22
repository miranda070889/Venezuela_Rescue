// Balance de Pet Battle: máquina contra máquina, miles de combates por pareja (todas llevan sus seis poderes).
//   flutter test herramientas/simular_mascotas_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas/combate.dart';
import 'package:iguana/mascotas/mascotas.dart';
import 'package:iguana/mascotas/poderes.dart';

Luchador luchador(Mascota m) => Luchador(m, m.porDefecto, poderesDe(m));

/// Lo que gana el primer equipo (%), los turnos que dura, y cuántas veces usa cada poder por combate.
(double, double, Map<String, double>) pelear(List<Mascota> a, List<Mascota> b, int n) {
  var gana = 0, turnos = 0;
  final usos = <String, int>{};
  for (var k = 0; k < n; k++) {
    final c = Combate([for (final m in a) luchador(m)], [for (final m in b) luchador(m)], k);
    final azar = Random(k + 99);
    while (c.ganador == null && c.turnos < 300) {
      for (final s in c.turno(ordenDeMaquina(c, 0, azar), ordenDeMaquina(c, 1, azar))) {
        if (s.tipo == Tipo.usa && s.bando == 0) usos[s.poder!.nombre] = (usos[s.poder!.nombre] ?? 0) + 1;
      }
    }
    if (c.ganador == 0) gana++;
    turnos += c.turnos;
  }
  return (gana * 100 / n, turnos / n, {for (final e in usos.entries) e.key: e.value / n});
}

void main() {
  test('simular', () {
    for (final a in mascotas) {
      for (final b in mascotas) {
        final (g, t, u) = pelear([a], [b], 800);
        // ignore: avoid_print
        print('${a.nombre.padRight(8)} vs ${b.nombre.padRight(8)}: gana ${g.toStringAsFixed(1).padLeft(5)} %, ${t.toStringAsFixed(1)} turnos'
            '${a == b ? '   usa: ${u.entries.map((e) => '${e.key} ${e.value.toStringAsFixed(1)}').join(', ')}' : ''}');
      }
    }
    final parejas = [
      for (var i = 0; i < mascotas.length; i++)
        for (var j = i + 1; j < mascotas.length; j++) [mascotas[i], mascotas[j]],
    ];
    for (final a in parejas) {
      var suma = 0.0, turnos = 0.0;
      for (final b in parejas) {
        final (g, t, _) = pelear(a, b, 150);
        suma += g;
        turnos += t;
      }
      // ignore: avoid_print
      print('2 vs 2 ${a.map((m) => m.nombre).join('+').padRight(16)}: promedio ${(suma / parejas.length).toStringAsFixed(0)} %, ${(turnos / parejas.length).toStringAsFixed(1)} turnos');
    }
  });
}
