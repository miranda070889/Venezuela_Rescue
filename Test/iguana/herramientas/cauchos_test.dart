// Cuánto cuesta cada caucho en cada pista: la misma máquina, sola, con los tres.
// flutter test herramientas/cauchos_test.dart   (PARTE=k/n: solo esas pistas; TIEMPO=seco|ratos|lluvia: con ese clima)
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

double corre(Pista p, Neumatico n) {
  final a = Auto(0, p)
    ..aLaParrilla(1)
    ..neumatico = n;
  final c = Chofer(a, 1.2, 5);
  for (var k = 1; k < 60 * 700; k++) {
    c.pensar([a]);
    a.paso(c.mandos);
    a.sucesos.clear();
    if (a.s >= p.meta) return k / 60;
  }
  return 999;
}

void main() => test('cauchos', () {
  final q = (Platform.environment['PARTE'] ?? '0/1').split('/').map(int.parse).toList();
  final hace = Tiempo.values.byName(Platform.environment['TIEMPO'] ?? 'propio');
  for (final (i, e) in etapas.indexed) {
    if (i % q[1] != q[0]) continue;
    final p = Pista(e, tiempo: hace), t = [for (final n in Neumatico.values) corre(p, n)];
    // ignore: avoid_print
    print('${e.nombre.padRight(24)} lluvia ${(p.estado.lluvia * 100).round()} humedad ${(p.estado.humedad * 100).round()}  ${t.map((x) => x.toStringAsFixed(1)).join('  ')}  mejor ${p.mejorNeumatico.name}');
  }
}, timeout: const Timeout(Duration(minutes: 5)));
