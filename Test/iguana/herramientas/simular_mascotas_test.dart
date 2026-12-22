// Balance de Pet Battle: máquina contra máquina, cientos de combates por cada pareja de selecciones de poderes.
//   flutter test herramientas/simular_mascotas_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas/combate.dart';
import 'package:iguana/mascotas/mascotas.dart';
import 'package:iguana/mascotas/poderes.dart';

/// Todas las maneras de llevar el básico y tres más.
List<List<Poder>> selecciones(Mascota m) {
  final p = poderesDe(m), s = <List<Poder>>[];
  for (var a = 1; a < p.length; a++) {
    for (var b = a + 1; b < p.length; b++) {
      for (var c = b + 1; c < p.length; c++) {
        s.add([p[0], p[a], p[b], p[c]]);
      }
    }
  }
  return s;
}

(double, double) pelear(Mascota a, List<Poder> pa, Mascota b, List<Poder> pb, int n) {
  var gana = 0, turnos = 0;
  for (var k = 0; k < n; k++) {
    final c = Combate([Luchador(a, a.porDefecto, pa)], [Luchador(b, b.porDefecto, pb)], k);
    final azar = Random(k + 99);
    while (c.ganador == null && c.turnos < 200) {
      c.turno(ordenDeMaquina(c, 0, azar), ordenDeMaquina(c, 1, azar));
    }
    if (c.ganador == 0) gana++;
    turnos += c.turnos;
  }
  return (gana * 100 / n, turnos / n);
}

String nombres(List<Poder> p) => p.skip(1).map((x) => x.nombre.split(' ').first).join('+');

void main() {
  test('simular', () {
    for (final a in mascotas) {
      for (final b in mascotas) {
        final (g, t) = pelear(a, poderesPorDefecto(a), b, poderesPorDefecto(b), 3000);
        // ignore: avoid_print
        print('${a.nombre} vs ${b.nombre} (por defecto): gana ${g.toStringAsFixed(1)} %, ${t.toStringAsFixed(1)} turnos');
      }
    }
    // Cada selección de la primera contra todas las de la segunda: su promedio y su peor cruce.
    final a = mascotas[1], b = mascotas[0];
    for (final pa in selecciones(a)) {
      var suma = 0.0, peor = 100.0, turnos = 0.0;
      final sb = selecciones(b);
      for (final pb in sb) {
        final (g, t) = pelear(a, pa, b, pb, 300);
        suma += g;
        peor = min(peor, g);
        turnos += t;
      }
      // ignore: avoid_print
      print('${a.nombre} con ${nombres(pa)}: promedio ${(suma / sb.length).toStringAsFixed(0)} %, peor ${peor.toStringAsFixed(0)} %, ${(turnos / sb.length).toStringAsFixed(1)} turnos');
    }
  });
}
