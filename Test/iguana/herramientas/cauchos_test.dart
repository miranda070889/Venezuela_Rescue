// Cuánto cuesta cada caucho en cada pista: la misma máquina, sola, con los tres.
// flutter test herramientas/cauchos_test.dart   (PARTE=k/n: solo esas pistas; TIEMPO=seco|ratos|lluvia: con ese clima)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

/// Segundos, qué parte del tiempo fue derrapando, y golpes.
(double, double, int) corre(Pista p, Neumatico n) {
  final a = Auto(0, p)
    ..aLaParrilla(1)
    ..neumatico = n;
  final c = Chofer(a, 1.2, 5);
  var lado = 0, golpes = 0;
  for (var k = 1; k < 60 * 700; k++) {
    c.pensar([a]);
    a.paso(c.mandos);
    if (a.derrape > .3) lado++;
    golpes += a.sucesos.where((s) => s.$1 == Suceso.golpe || s.$1 == Suceso.repuesto).length;
    a.sucesos.clear();
    if (a.s >= p.meta) return (k / 60, lado / k * 100, golpes);
  }
  return (999, 0, golpes);
}

void main() => test('cauchos', () {
  final q = (Platform.environment['PARTE'] ?? '0/1').split('/').map(int.parse).toList();
  final hace = Tiempo.values.byName(Platform.environment['TIEMPO'] ?? 'propio');
  for (final (i, e) in etapas.indexed) {
    if (i % q[1] != q[0]) continue;
    final p = Pista(e, tiempo: hace), t = [for (final n in Neumatico.values) corre(p, n)];
    // ignore: avoid_print
    print('${e.nombre.padRight(24)} lluvia ${(p.estado.lluvia * 100).round()} humedad ${(p.estado.humedad * 100).round()}  ${t.map((x) => x.$1.toStringAsFixed(1)).join('  ')}  derrapa ${t.map((x) => '${x.$2.round()}%').join(' ')}  golpes ${t.map((x) => x.$3).join(' ')}  mejor ${p.mejorNeumatico.name}');
  }
}, timeout: const Timeout(Duration(minutes: 5)));
