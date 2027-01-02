// La nube espesa del camino: se ve en el modo normal y en el light, no en el Ultra light.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/escena.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/motor.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

import 'rally_pantalla_test.dart' show MotorMudo;

void main() {
  /// Cuántas nubes se dibujan detrás de un rival que va por la tierra, y cuántas de las demás partículas.
  (int, int) corre({required bool light, required bool solo, int calidad = 0}) {
    final p = Pista(const Etapa('tierra', [Seccion(Bioma.sabana, [Pieza(3000)])]), tiempo: Tiempo.seco);
    final autos = [for (var i = 0; i < 2; i++) Auto(i, p)..ponerEn(100 + i * 30, 0)];
    final e = Escena(p, MotorMudo(), autos, const [Color4.chucho, Color4.lancer], light: light, solo: solo)
      ..calidad = calidad
      ..olvidar();
    final m = Mandos()..acelera = true;
    for (var k = 0; k < 60 * 6; k++) {
      e.recordar();
      for (final a in autos) {
        m.giro = (-a.d * .1 - a.gira).clamp(-1.0, 1.0);
        a.paso(m);
        a.sucesos.clear();
      }
      e.pintar(1, 1 / 60);
    }
    expect(autos[1].sup, Superficie.tierra);
    var nubes = 0, otras = 0;
    for (var k = 0; k < e.cuadro.particulas; k++) {
      (e.cuadro.f[cabCuadro + 5 * porAuto + k * porParticula + 8] - .1).abs() < 1e-4 ? nubes++ : otras++;
    }
    return (nubes, otras);
  }

  test('con lluvia cada auto levanta su cola de gallo: la del otro tapa más que la propia, en light también, en Ultra light no, y en seco nada', () {
    (int, double, double) corre(Tiempo t, {bool light = false, bool solo = false}) {
      final p = Pista(const Etapa('calle', [Seccion(Bioma.sabana, [Pieza(3000, sup: Superficie.asfalto)])]), tiempo: t);
      final autos = [for (var i = 0; i < 2; i++) Auto(i, p)..ponerEn(200 + i * 300, 0)..avance = 200 + i * 300];
      final e = Escena(p, MotorMudo(), autos, const [Color4.chucho, Color4.lancer], light: light, solo: solo)..olvidar();
      final m = Mandos()..acelera = true;
      for (var k = 0; k < 60 * 6; k++) {
        e.recordar();
        for (final a in autos) {
          m.giro = (-a.d * .1 - a.gira).clamp(-1.0, 1.0);
          a.paso(m);
          a.sucesos.clear();
        }
        e.pintar(1, 1 / 60);
      }
      var n = 0, mia = 0.0, suya = 0.0;
      for (var k = 0; k < e.cuadro.particulas; k++) {
        final o = cabCuadro + 5 * porAuto + k * porParticula, f = e.cuadro.f;
        if ((f[o + 8] - .1).abs() > 1e-4) continue;
        n++;
        final cerca = (f[o] - autos[0].x).abs() + (f[o + 2] - autos[0].z).abs() < (f[o] - autos[1].x).abs() + (f[o + 2] - autos[1].z).abs();
        cerca ? mia += f[o + 7] : suya += f[o + 7];
      }
      return (n, mia, suya);
    }

    final normal = corre(Tiempo.lluvia);
    expect(normal.$1, inInclusiveRange(30, 130));
    expect(normal.$3, greaterThan(normal.$2 * 1.4));
    expect(corre(Tiempo.lluvia, light: true).$1, greaterThan(30));
    expect(corre(Tiempo.lluvia, light: true, solo: true).$1, 0);
    print('seco ${corre(Tiempo.seco)} lluvia $normal');
    expect(corre(Tiempo.seco).$1, 0);
  });

  test('en la nieve, una nube blanca: menos que la de polvo, más suave en light, y ninguna en Ultra light', () {
    (int, double) corre(Superficie s, {bool light = false, bool solo = false}) {
      final p = Pista(Etapa('calle', [Seccion(s == Superficie.nieve ? Bioma.nieve : Bioma.sabana, [Pieza(3000, sup: s)])]), tiempo: Tiempo.seco);
      final a = Auto(0, p)..ponerEn(300, 0)..avance = 300, e = Escena(p, MotorMudo(), [a], const [Color4.chucho], light: light, solo: solo)..olvidar();
      for (var k = 0; k < 60 * 6; k++) {
        a
          ..vx = sin(a.rumbo) * 25
          ..vz = -cos(a.rumbo) * 25;
        e.recordar();
        a.paso(Mandos()..giro = (-a.d * .1 - a.gira).clamp(-1.0, 1.0));
        a.sucesos.clear();
        e.pintar(1, 1 / 60);
      }
      expect(a.sup, s);
      var n = 0, tapa = 0.0;
      for (var k = 0; k < e.cuadro.particulas; k++) {
        final o = cabCuadro + 5 * porAuto + k * porParticula, f = e.cuadro.f;
        if ((f[o + 8] - .1).abs() > 1e-4) continue;
        n++;
        tapa += f[o + 7];
      }
      return (n, tapa);
    }

    final normal = corre(Superficie.nieve), light = corre(Superficie.nieve, light: true), polvo = corre(Superficie.tierra);
    print('nieve $normal, light $light, polvo $polvo');
    expect(normal.$1, inInclusiveRange(6, 25));
    expect(normal.$2, lessThan(polvo.$2 * .6));
    expect(light.$2, inInclusiveRange(normal.$2 * .2, normal.$2 * .6));
    expect(corre(Superficie.nieve, light: true, solo: true).$1, 0);
  });

  test('con un caucho reventado la cola se mueve y brinca, pero el auto de verdad va por donde iba', () {
    (double, double) baila(int cual) {
      final p = Pista(const Etapa('calle', [Seccion(Bioma.sabana, [Pieza(3000, sup: Superficie.asfalto)])]), tiempo: Tiempo.seco), a = Auto(0, p)..ponerEn(200, 0)..avance = 200;
      final e = Escena(p, MotorMudo(), [a], const [Color4.chucho])..olvidar();
      final giros = <double>[], altos = <double>[];
      a.reventado = cual;
      for (var k = 0; k < 120; k++) {
        a
          ..vx = sin(a.rumbo) * 20
          ..vz = -cos(a.rumbo) * 20;
        e
          ..recordar()
          ..pintar(1, 1 / 60);
        final f = e.cuadro.f;
        giros.add(atan2(f[cabCuadro + 2], f[cabCuadro]));
        altos.add(f[cabCuadro + 10]);
      }
      return (giros.reduce(max) - giros.reduce(min), altos.reduce(max) - altos.reduce(min));
    }

    final sano = baila(-1), atras = baila(2), delante = baila(1);
    expect(sano.$1 + sano.$2, closeTo(0, 1e-3));
    expect(atras.$1, inInclusiveRange(.08, .18));
    expect(atras.$2, inInclusiveRange(.03, .07));
    expect(delante.$1, inInclusiveRange(.05, atras.$1));
  });

  test('en light la misma nube que en un teléfono sencillo sin light, y nada más; en Ultra light, ninguna', () {
    final normal = corre(light: false, solo: false), light = corre(light: true, solo: false), ultra = corre(light: true, solo: true);
    expect(normal.$1, greaterThan(15));
    expect(normal.$2, greaterThan(0));
    expect(light.$1, closeTo(normal.$1, normal.$1 * .2));
    expect(light.$2, 0);
    expect(ultra, (0, 0));
  });

  test('donde la nube espesa ya tapa no se pinta también el polvo fino; en el asfalto seco, el humo de ir de lado sigue', () {
    /// Las nubes espesas, y las bolas finas de polvo, humo o agua (las piedritas y las gotas no cuentan).
    (int, int) corre(Superficie s, Tiempo t, {double derrape = 0}) {
      final p = Pista(Etapa('calle', [Seccion(s == Superficie.nieve ? Bioma.nieve : Bioma.sabana, [Pieza(3000, sup: s)])]), tiempo: t);
      final a = Auto(0, p)..ponerEn(300, 0)..avance = 300, e = Escena(p, MotorMudo(), [a], const [Color4.chucho])..olvidar();
      var nubes = 0, finas = 0;
      for (var k = 0; k < 60 * 4; k++) {
        a
          ..vx = sin(a.rumbo + derrape) * 25
          ..vz = -cos(a.rumbo + derrape) * 25;
        e.recordar();
        a.paso(Mandos()..giro = (-a.d * .1 - a.gira).clamp(-1.0, 1.0));
        a.sucesos.clear();
        e.pintar(1, 1 / 60);
      }
      for (var k = 0; k < e.cuadro.particulas; k++) {
        final clase = e.cuadro.f[cabCuadro + 5 * porAuto + k * porParticula + 8];
        if ((clase - .1).abs() < 1e-4) nubes++;
        if (clase == 0 || clase == .25) finas++;
      }
      return (nubes, finas);
    }

    for (final (s, t) in const [(Superficie.tierra, Tiempo.seco), (Superficie.asfalto, Tiempo.lluvia)]) {
      final (nubes, finas) = corre(s, t);
      expect(nubes, greaterThan(5), reason: '$s');
      expect(finas, lessThan(3), reason: '$s');
    }
    // La de nieve es suave: lleva también parte del polvo fino.
    expect(corre(Superficie.nieve, Tiempo.seco).$2, inInclusiveRange(2, 12));
    final (nubes, finas) = corre(Superficie.asfalto, Tiempo.seco, derrape: .25);
    expect(nubes, 0);
    expect(finas, greaterThan(5));
  });
}
