// La nube espesa del camino: se ve en el modo normal y en el light, no en el Ultra light.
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

  test('en light la misma nube que en un teléfono sencillo sin light, y nada más; en Ultra light, ninguna', () {
    final normal = corre(light: false, solo: false), light = corre(light: true, solo: false), ultra = corre(light: true, solo: true);
    expect(normal.$1, greaterThan(15));
    expect(normal.$2, greaterThan(0));
    expect(light.$1, closeTo(normal.$1, normal.$1 * .2));
    expect(light.$2, 0);
    expect(ultra, (0, 0));
  });
}
