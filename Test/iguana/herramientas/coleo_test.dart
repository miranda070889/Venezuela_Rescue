// Lo que se siente con cada caucho: las mismas maniobras, a la misma velocidad, sin nadie que corrija.
// flutter test herramientas/coleo_test.dart   (DESGASTE=1: con los cauchos ya gastados)
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

void main() => test('coleo', () {
  for (final t in [Tiempo.seco, Tiempo.ratos, Tiempo.lluvia]) {
    for (final e in [etapas[2], etapas[6]]) {
      final p = Pista(e, tiempo: t);
      // Rectas de sobra: donde menos dobla el camino.
      final sitios = [for (var i = 100; i < p.n - 200; i += 10) i]..sort((a, b) {
        double c(int i) => [for (var j = i; j < i + 60; j++) p.curva[j].abs() + (t == Tiempo.seco ? 0 : 1 - p.lluvia[j]) * .01].reduce(max);
        return c(a).compareTo(c(b));
      });
      for (final n in Neumatico.values) {
        var cola = 0.0, tuerce = 0.0, frena = 0.0, sale = 0.0;
        final van = sitios.take(8).toList();
        for (final i in van) {
          Auto pon(double v) {
            final a = Auto(0, p)
              ..ponerEn(i * 2.0, 0)
              ..desgaste = double.parse(Platform.environment['DESGASTE'] ?? '0')
              ..neumatico = n;
            return a
              ..avance = a.s
              ..vx = sin(a.rumbo) * v
              ..vz = -cos(a.rumbo) * v;
          }

          double angulo(Auto a) => a.rapidez < 4 ? 0 : atan2(a.deLado.abs(), a.haciaAdelante.abs()) * 180 / pi;
          // Doblando medio segundo hacia un lado y medio hacia el otro, con el gas a fondo.
          var a = pon(30), m = Mandos()..acelera = true;
          var peor = 0.0;
          for (var k = 0; k < 90; k++) {
            m.giro = k < 30 ? 1 : k < 60 ? -1 : 0;
            a.paso(m);
            peor = max(peor, angulo(a));
          }
          cola += peor;
          // Derecho y sin tocar el volante: cuánto se mueve la nariz.
          a = pon(32);
          m = Mandos()..acelera = true;
          var giros = 0.0;
          for (var k = 0; k < 90; k++) {
            a.paso(m);
            giros += a.gira.abs();
          }
          tuerce += giros / 90 * 180 / pi;
          // Frenar de 30 a 10 m/s.
          a = pon(30);
          m = Mandos()..frena = true;
          final s0 = a.s;
          for (var k = 0; k < 600 && a.rapidez > 10; k++) {
            a.paso(m);
          }
          frena += a.s - s0;
          // Salir de cero: segundos hasta 20 m/s.
          a = pon(0);
          m = Mandos()..acelera = true;
          var k = 0;
          for (; k < 900 && a.rapidez < 20; k++) {
            a.paso(m);
          }
          sale += k / 60;
        }
        final q = van.length;
        // ignore: avoid_print
        print('${t.name.padRight(7)} ${e.nombre.padRight(18)} ${n.name.padRight(11)} cola ${(cola / q).toStringAsFixed(1)}°  nariz ${(tuerce / q).toStringAsFixed(1)}°/s  frena ${(frena / q).toStringAsFixed(1)} m  sale ${(sale / q).toStringAsFixed(2)} s');
      }
    }
  }
});
