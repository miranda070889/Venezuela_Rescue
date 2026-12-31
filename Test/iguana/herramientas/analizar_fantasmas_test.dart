// Cómo maneja quien tiene los récords: lee los fantasmas bajados de Firebase y saca sus costumbres. FANT=archivo.json
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fantasma.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';

double med(List<double> l) => l.isEmpty ? double.nan : (l..sort())[l.length ~/ 2];
double prom(Iterable<double> l) => l.isEmpty ? double.nan : l.reduce((a, b) => a + b) / l.length;
String f(num v, [int n = 1]) => v.toStringAsFixed(n);

void main() => test('fantasmas', () {
  final sev = <String, Map<String, List<double>>>{};
  final todo = jsonDecode(utf8.decode(File(Platform.environment['FANT']!).readAsBytesSync(), allowMalformed: true)) as Map;
  for (final e in etapas) {
    final v = todo['v1_${e.semilla}'];
    final g = Fantasma.deMapa(v);
    if (g == null) continue;
    final p = Pista(e), a = Auto(0, p)..ponerEn(Pista.salida, 0), n = (g.ms / 100).floor();
    final s = <double>[], d = <double>[], vel = <double>[], desl = <double>[], gas = <double>[], fr = <double>[], iz = <double>[], de = <double>[];
    final aire = <bool>[], tur = <bool>[], dan = <int>[];
    var calle = 0, saltos = 0;
    var px = a.x, pz = a.z;
    for (var k = 0; k < n; k++) {
      g.pon(a, k * .1);
      final i = min(k, g.anotaciones - 1), q = g.apretado(min(i + 1, g.anotaciones - 1));
      if (k > 0 && sqrt(pow(a.x - px, 2) + pow(a.z - pz, 2)) > 8) saltos++;
      px = a.x;
      pz = a.z;
      s.add(a.s);
      d.add(a.d);
      vel.add(a.rapidez * 3.6);
      desl.add(a.rapidez < 5 ? 0 : atan2(a.deLado, a.haciaAdelante) * 180 / pi);
      gas.add(q.$1);
      fr.add(q.$2);
      iz.add(q.$3);
      de.add(q.$4);
      aire.add(a.enAire);
      tur.add(a.turbo > 0);
      dan.add(a.dano.reduce((x, y) => x + y));
      if (a.calle >= 0) calle++;
    }
    double parte(bool Function(int) c) => 100 * [for (var k = 0; k < n; k++) if (c(k)) k].length / n;
    print('\n== ${e.nombre} | ${v['auto']} | ${f(g.ms / 1000)} s | pasos/60 ${f(g.pasos / 60)} | vel media ${f(prom(vel))} max ${f(vel.reduce(max))} | saltos $saltos | otra calle ${f(calle / 10)} s');
    print('gas ${f(parte((k) => gas[k] > .5))}% freno ${f(parte((k) => fr[k] > .5))}% gas+freno ${f(parte((k) => gas[k] > .5 && fr[k] > .5))}% sueltos ${f(parte((k) => gas[k] < .5 && fr[k] < .5))}% girando ${f(parte((k) => iz[k] + de[k] > .5))}% gas+giro ${f(parte((k) => gas[k] > .5 && iz[k] + de[k] > .5))}% freno+giro ${f(parte((k) => fr[k] > .5 && iz[k] + de[k] > .5))}% de lado>10° ${f(parte((k) => desl[k].abs() > 10))}% <50 km/h ${f(parte((k) => vel[k] < 50) * n / 1000)} s, aire ${f(parte((k) => aire[k]))}%, fuera ${f(parte((k) => d[k].abs() > p.en(p.ancho, s[k]) + .5))}%');
    // Toques: cuánto dura cada vez que aprieta.
    List<double> toques(List<double> l) {
      final o = <double>[];
      var c = 0.0;
      for (final x in l) {
        if (x > 0) {
          c += x / 10;
        } else if (c > 0) {
          o.add(c);
          c = 0;
        }
      }
      return o;
    }

    final tg = [...toques(iz), ...toques(de)], tf = toques(fr);
    print('toques de giro ${tg.length} (${f(tg.length / g.ms * 1000, 2)}/s) mediana ${f(med(tg), 2)} s; frenadas ${tf.length} mediana ${f(med(tf), 2)} s, max ${f(tf.isEmpty ? 0 : tf.reduce(max), 2)}');
    // Turbos.
    final tt = <String>[];
    for (var k = 1; k < n; k++) {
      if (tur[k] && !tur[k - 1]) {
        final fin = min(n - 1, k + 100);
        tt.add('${f(k / 10)}s m${s[k].round()} ${f(vel[k], 0)}->${f(vel.sublist(k, fin).reduce(max), 0)} (media ${f(prom(vel.sublist(k, fin)), 0)}, frena ${f([for (var j = k; j < fin; j++) fr[j]].fold(0.0, (x, y) => x + y) / 10)} s)');
      }
    }
    print('turbos: ${tt.join('; ')}');
    print('dano al 25/50/75/100%: ${[for (final q in [.25, .5, .75, 1]) dan[min(n - 1, (n * q).floor())]]}');
    // Golpes: pierde más de 20 km/h en dos décimas sin frenar.
    final quien = v['auto'] as String;
    void su(String k, String q, double x) => ((sev['$quien $k'] ??= {})[q] ??= []).add(x);
    for (var k = 4; k < n; k++) {
      if (vel[k - 2] - vel[k] > 20 && fr[k] + fr[k - 1] < .3 && !(vel[k - 3] - vel[k - 1] > 20)) su('golpe', 'pierde', vel[k - 2] - vel[k]);
    }
    for (var k = 0; k < n; k++) {
      if (fr[k] > 0) {
        su('freno', 'con giro', iz[k] + de[k] > .15 ? 1 : 0);
        // Ya venía cruzado o girando antes de frenar.
        su('freno', 'velocidad', vel[k]);
      }
    }
    for (final c in p.notas) {
      if (c.lado == 0 || c.hasta >= p.meta) continue;
      final i0 = s.indexWhere((x) => x >= c.s), i1 = s.indexWhere((x) => x >= c.hasta);
      if (i0 < 25 || i1 <= i0) continue;
      final z = 'sev ${c.severidad}', w = p.en(p.ancho, c.s), desde = max(0, i0 - 8);
      var kmin = i0;
      for (var k = i0; k <= i1; k++) {
        if (vel[k] < vel[kmin]) kmin = k;
      }
      final hay = [for (var k = desde; k <= i1; k++) k];
      su(z, 'entra', vel[i0]);
      su(z, 'minima', vel[kmin]);
      su(z, 'sale', vel[i1]);
      su(z, 'usa freno %', hay.any((k) => fr[k] > 0) ? 100 : 0);
      su(z, 'suelta gas %', hay.any((k) => gas[k] < .5 && fr[k] == 0) ? 100 : 0);
      su(z, 'freno s', hay.fold(0.0, (x, k) => x + fr[k]) / 10);
      su(z, 'suelto s', hay.fold(0.0, (x, k) => x + max(0.0, 1 - gas[k] - fr[k])) / 10);
      su(z, 'minima en %', (kmin - i0) / max(1, i1 - i0) * 100);
      su(z, 'toques', [for (final k in hay) if ((c.lado > 0 ? de : iz)[k] > 0 && (c.lado > 0 ? de : iz)[k - 1] == 0) 1.0].fold(0.0, (x, y) => x + y));
      su(z, 'derrape', [for (var k = i0; k <= i1; k++) desl[k].abs()].reduce(max));
      su(z, 'lado -.8s', -d[desde] * c.lado / w);
      su(z, 'lado medio', -d[(i0 + i1) ~/ 2] * c.lado / w);
      su(z, 'lado sale', -d[i1] * c.lado / w);
    }
    // Las curvas.
    final an = <String, List<double>>{};
    void pon(String k, double x) => (an[k] ??= []).add(x);
    for (final c in p.notas) {
      if (c.lado == 0 || c.severidad > 3 || c.hasta >= p.meta) continue;
      final i0 = s.indexWhere((x) => x >= c.s), i1 = s.indexWhere((x) => x >= c.hasta);
      if (i0 < 25 || i1 <= i0) continue;
      final w = p.en(p.ancho, c.s);
      var kmin = i0;
      for (var k = i0; k <= min(n - 1, i1 + 5); k++) {
        if (vel[k] < vel[kmin]) kmin = k;
      }
      pon('entra', vel[i0]);
      pon('minima', vel[kmin]);
      pon('sale', vel[i1]);
      final ant = vel.sublist(max(0, i0 - 30), i0 + 1).reduce(max);
      pon('antes', ant);
      // Lado: positivo = por fuera de la curva, en partes del medio ancho.
      pon('lado entrada', -d[i0] * c.lado / w);
      pon('lado mas adentro', [for (var k = i0; k <= i1; k++) -d[k] * c.lado / w].reduce(min));
      pon('lado salida', -d[i1] * c.lado / w);
      final frenaAntes = [for (var k = max(0, i0 - 30); k < i0; k++) fr[k]].fold(0.0, (x, y) => x + y) / 10, frenaDentro = [for (var k = i0; k <= i1; k++) fr[k]].fold(0.0, (x, y) => x + y) / 10;
      pon('frena antes s', frenaAntes);
      pon('frena dentro s', frenaDentro);
      pon('frena?', frenaAntes + frenaDentro > .05 ? 1 : 0);
      pon('gas dentro', prom([for (var k = i0; k <= i1; k++) gas[k]]));
      // Cuánto antes de entrar ya venía girando hacia ese lado.
      var g0 = i0;
      final l = c.lado > 0 ? de : iz;
      final primero = [for (var k = max(0, i0 - 12); k <= i1; k++) if (l[k] > 0) k].firstOrNull;
      g0 = primero ?? i0;
      pon('gira desde s', (g0 - i0) / 10);
      pon('derrape max', [for (var k = i0; k <= i1; k++) desl[k].abs()].reduce(max));
      pon('contra?', [for (var k = i0; k <= i1; k++) (c.lado > 0 ? iz : de)[k]].fold(0.0, (x, y) => x + y) / 10);
    }
    print('curvas cerradas ${an['entra']?.length}: ${[for (final MapEntry(:key, :value) in an.entries) '$key ${f(prom(value), 2)}'].join(', ')}');
  }
  for (final MapEntry(:key, :value) in (sev.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) {
    print('$key n=${value.values.first.length}: ${[for (final MapEntry(key: k, value: l) in value.entries) '$k ${f(prom(l), 2)}'].join(', ')}');
  }
}, timeout: const Timeout(Duration(minutes: 3)));
