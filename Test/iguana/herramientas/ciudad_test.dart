// La ciudad: que sus calles sirvan, y cuánto tarda una máquina por el camino y por cada callejón.
// flutter test herramientas/ciudad_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/trazado.dart';

void main() {
  atajos();
  final p = Pista(guanajuato), c = p.ciudad!;
  test('medidas', () {
    print('n ${p.n} meta ${p.meta} trozos ${p.trozos} calles ${p.cruces.length} muros ${c.muros.length} lluvia ${p.estado} ${p.mejorNeumatico}');
    var peor = 99.0;
    for (var i = 1; i < p.n; i++) {
      final q = sqrt(pow(p.x[i] - p.x[i - 1], 2) + pow(p.z[i] - p.z[i - 1], 2));
      if (q < 1.7 || q > 2.1) print('salto $i $q');
      final (a, b) = c.libre;
      if (c.rotonda(i * 2.0) == null) peor = min(peor, a[i] + b[i]);
    }
    print('lo más angosto $peor');
    for (final (k, q) in c.rectas.indexed) {
      print('cuadra $k s ${q.$1 * 2}-${q.$2 * 2} alto ${p.y[q.$1].toStringAsFixed(1)}');
    }
    for (final (k, l) in c.laterales.indexed) {
      print('$k i ${l.i} ${l.atajo ? 'ATAJO vuelve ${l.vuelve}: ${l.largo.toStringAsFixed(0)} m, el camino ${(l.vuelve - l.i) * 2}' : 'falsa ${l.largo.toStringAsFixed(0)} m'}');
    }
    for (final n in notasDe(p)) {
      print('${n.s.toStringAsFixed(0)} ${n.texto}');
    }
  });
  test('máquinas', () {
    for (final propia in [0.0, .6, 1.2, 2.0]) {
      final a = Auto(0, p)..aLaParrilla(1)..neumatico = p.mejorNeumatico, ch = Chofer(a, propia, 5);
      var golpes = 0, rep = 0, k = 1, roce = 0;
      final donde = <String>[];
      for (; k < 60 * 700 && a.s < p.meta; k++) {
        ch.pensar([a]);
        a.paso(ch.mandos);
        for (final (q, f) in a.sucesos) {
          if (q == Suceso.golpe) { golpes++; donde.add('${a.s.round()}:${f.toStringAsFixed(0)}'); }
          if (q == Suceso.repuesto) { rep++; donde.add('R${a.s.round()}'); }
        }
        if (a.enValla) roce++;
        a.sucesos.clear();
      }
      print('$propia: ${k / 60} s, golpes $golpes repuesto $rep roce $roce daño ${a.dano} $donde');
    }
  });
}

/// Sigue el centro de una calle aparte (los atajos), con la misma cabeza que [Chofer].
(double, int, double) corre(Pista p, int calle, bool toma, double propia) {
  final q = p.cruces[calle], c = p.ciudad!, a = Auto(0, p)..aLaParrilla(1)..neumatico = p.mejorNeumatico, ch = Chofer(a, propia, 5);
  final desde = q.i * 2.0 - 34, hasta = q.vuelve * 2.0 + 30;
  a.ponerEn(desde, c.centro(desde));
  a..avance = a.s..vx = sin(a.rumbo) * 9..vz = -cos(a.rumbo) * 9;
  var golpes = 0;
  final l = c.laterales[calle];
  for (var k = 1; k < 60 * 90; k++) {
    if (!toma || a.calle != calle) ch.pensar([a]);
    if (toma) {
      final t = a.calle == calle ? p.dentroDe(calle, a.ds) : a.s - q.i * 2.0, v = a.rapidez;
      if (t > -18 && t < l.largo - 3 && (a.calle == calle || a.s < q.i * 2 + 6)) {
        final m = t + 4.2 + v * .28;
        double x, z;
        if (m < 0) {
          (x, z) = (p.en(p.x, q.i * 2.0 + m), p.en(p.z, q.i * 2.0 + m));
        } else {
          final j = min(m / 2, l.ultima - 1.0), i = j.floor();
          (x, z) = (l.x[i] + (l.x[i + 1] - l.x[i]) * (j - i), l.z[i] + (l.z[i + 1] - l.z[i]) * (j - i));
        }
        var g = atan2(x - a.x, -(z - a.z)) - a.rumbo;
        g = (g + pi) % (2 * pi) - pi;
        var puede = 99.0;
        for (var ds = 3.0; ds < 8 + v * 2.6; ds += 2) {
          final j = ((t + ds) / 2).round();
          if (j < 0) continue;
          final cu = j < l.ultima ? l.curva[j].abs() : 1 / 6.4, piso = 9.0 * .8;
          final vc = sqrt(piso * (.56 + .20 * ch.mana) / max(cu * .8, .0015));
          puede = min(puede, sqrt(vc * vc + 2 * piso * .62 * max(0, ds - 4)));
        }
        ch.mandos
          ..giro = (g * 3.4 - (a.gira - 2 * v * sin(g) / (4.2 + v * .28)) * .22).clamp(-1.0, 1.0)
          ..acelera = v < puede
          ..frena = v > puede + 1.2;
      }
    }
    a.paso(ch.mandos);
    golpes += a.sucesos.where((e) => e.$1 == Suceso.golpe).length;
    if (a.sucesos.any((e) => e.$1 == Suceso.repuesto)) return (888, golpes, a.s);
    a.sucesos.clear();
    if (a.calle < 0 && a.s >= hasta) return (k / 60, golpes, a.s);
  }
  return (999, golpes, a.s);
}

void atajos() => test('atajos', () {
  final p = Pista(guanajuato);
  for (final (k, q) in p.cruces.indexed) {
    if (!q.atajo) continue;
    for (final n in [.6, 1.2, 2.0]) {
      print('$k nivel $n: vía ${corre(p, k, false, n)}  callejón ${corre(p, k, true, n)}');
    }
  }
});
