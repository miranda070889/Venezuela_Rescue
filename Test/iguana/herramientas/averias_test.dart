// Qué tan seguido explota el motor y revientan los cauchos, y cuánto cuesta cada caucho equivocado.
// flutter test herramientas/averias_test.dart   (FANT=archivo.json: los récords bajados de Firebase, para medir a quien los hizo)
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fantasma.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

typedef Paso = (double v, bool gas, bool turbo);

/// Una etapa con el manejo anotado: la temperatura con que acaba, lo más que subió, y si explotó.
(double, double, bool) _etapa(Auto a, List<Paso> l, double calor, double hoy) {
  final m = Mandos();
  a
    ..calor = calor
    ..vive = 1
    ..calienta = hoy;
  var mas = calor;
  for (final (v, gas, turbo) in l) {
    a
      ..vx = v
      ..vz = 0
      ..turbo = turbo ? 1 : 0;
    m.acelera = gas;
    for (var k = 0; k < 6; k++) {
      a.calentar(m);
    }
    a.sucesos.clear();
    mas = max(mas, a.calor);
    if (a.fundido) return (1, 1, true);
  }
  return (a.calor, mas, false);
}

String _motor(String quien, List<List<Paso>> carreras, Auto a) {
  final az = Random(7);
  var van = 0, rojo = 0, boom = 0;
  final primera = <int>[];
  for (var n = 0; n < 120; n++) {
    var calor = calorSale;
    int? cuando;
    for (var e = 0; e < 10; e++) {
      final (t, mas, si) = _etapa(a, carreras[az.nextInt(carreras.length)], calor, calorMenos + az.nextDouble() * (calorMas - calorMenos));
      van++;
      if (mas >= calorRojo) rojo++;
      if (si) {
        boom++;
        cuando ??= e + 1;
      }
      calor = si ? calorSale : calorSale + max(0.0, t - calorSale) * calorQueda;
    }
    primera.add(cuando ?? 11);
  }
  primera.sort();
  return '$quien: explota en ${(100 * boom / van).toStringAsFixed(1)} % de las etapas, en rojo ${(100 * rojo / van).toStringAsFixed(1)} %; en un campeonato de 10, la primera vez en la ${primera[60]} (11: nunca)';
}

/// Segundos de una máquina con cada caucho, si reventó, y lo más que se calentó.
String _pista(int i) {
  final o = StringBuffer(etapas[i].nombre.padRight(24));
  for (final t in const [Tiempo.seco, Tiempo.ratos, Tiempo.lluvia]) {
    final p = Pista(etapas[i], tiempo: t), l = <String>[], s = <double>[];
    for (final n in Neumatico.values) {
      final a = Auto(0, p)
        ..aLaParrilla(1)
        ..neumatico = n;
      final c = Chofer(a, 1.2, 5);
      var k = 0, mas = 0.0;
      while (++k < 60 * 700 && a.s < p.meta) {
        c.pensar([a]);
        a.paso(c.mandos);
        a.sucesos.clear();
        mas = max(mas, a.calor);
      }
      s.add(k / 60);
      l.add('${(k / 60).toStringAsFixed(0)}${a.reventado >= 0 ? 'R' : ''} ${(mas * 100).round()}°');
    }
    o.write('${t.name} ${l.join(' / ')} (${(s[1] - s[0]).toStringAsFixed(1)})   ');
  }
  return '$o';
}

void main() {
  test('el motor', () {
    final f = Platform.environment['FANT'];
    if (f == null) return;
    final todo = jsonDecode(utf8.decode(File(f).readAsBytesSync(), allowMalformed: true)) as Map, suyas = <String, List<List<Paso>>>{};
    final a = Auto(0, Pista(etapas.first));
    for (final e in etapas) {
      for (final t in Tiempo.values) {
        final v = todo['v1_${e.semilla}${t == Tiempo.propio ? '' : '_${t.name}'}'], g = Fantasma.deMapa(v);
        if (g == null) continue;
        final b = Auto(0, Pista(e, tiempo: t))..ponerEn(Pista.salida, 0);
        (suyas['${v['uid']}'.substring(0, 4)] ??= []).add([
          for (var k = 0; k < g.ms ~/ 100; k++)
            () {
              g.pon(b, k * .1);
              return (b.rapidez, g.apretado(min(k + 1, g.anotaciones - 1)).$1 > .5, b.turbo > 0);
            }(),
        ]);
      }
    }
    for (final MapEntry(key: q, value: l) in suyas.entries) {
      print(_motor('$q (${l.length})', l, a));
      if (l.length < 5) continue;
      for (final (k, x) in [(.96, .05), (.92, .10)]) {
        final az = Random(3);
        print(_motor('  el mismo, al ${(k * 100).round()} %', [
          for (final c in l)
            () {
              var suelta = 0;
              return [for (final (v, gas, tu) in c) (v * k, (suelta = suelta > 0 ? suelta - 1 : az.nextDouble() < x / 10 ? 10 : 0) == 0 && gas, tu)];
            }(),
        ], a));
      }
    }
  });

  test('los cauchos', () async {
    final l = List.filled(etapas.length, '');
    Future<void> uno(int desde) async {
      for (var i = desde; i < etapas.length; i += 6) {
        l[i] = await Isolate.run(() => _pista(i));
      }
    }

    await Future.wait([for (var k = 0; k < 6; k++) uno(k)]);
    print('segundos con seco / lluvia (diferencia); R: reventó; °: lo más que se calentó\n${l.join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 4)));
}
