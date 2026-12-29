// Qué semillas dan un buen trazado para la etapa del amanecer. flutter test herramientas/buscar_semilla_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/pista.dart';

void main() => test('semillas', () {
  final e = bosqueDelAlba, r = <(int, String)>[];
  for (var k = 200; k < 420; k++) {
    try {
      final p = Pista(Etapa(e.nombre, e.secciones, semilla: k, amanece: true, lenos: true, receta: e.receta));
      final lado = p.cruces.map((c) => '${c.i}${c.recta ? 'r' : 'c'}${c.lado > 0 ? 'D' : 'I'}').join(' ');
      r.add((p.cruces.length, '$k cruces ${p.cruces.length} largo ${p.n * paso ~/ 1} y ${p.y.reduce(min).toStringAsFixed(0)}..${p.y.reduce(max).toStringAsFixed(0)} [$lado]'));
    } catch (x) {
      r.add((-1, '$k $x'));
    }
  }
  r.sort((a, b) => b.$1.compareTo(a.$1));
  // ignore: avoid_print
  print(r.take(25).map((x) => x.$2).join('\n'));
  // ignore: avoid_print
  print('fallan ${r.where((x) => x.$1 < 0).length} de ${r.length}: ${r.last.$2}');
}, timeout: const Timeout(Duration(minutes: 3)));
