// Los vehículos con volumen del mundo 14: que quepan en los búferes y no pesen de más.
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_vehiculos.dart';

void main() {
  test('los modelos son livianos, y de lejos más', () {
    final todos = {
      'patrulla': modeloPatrulla(patrullaBlanca),
      for (final l in [0, 1, 2]) ...{'carro$l': modeloCarro(0xff0000, detalle: l), 'bus$l': modeloBus(detalle: l), 'moto$l': modeloMoto(0x24242c, detalle: l, morral: true), 'presa$l': modeloMoto(0x24242c, detalle: l, presa: true)},
    };
    todos.forEach((n, m) {
      // ignore: avoid_print
      print('$n: ${m.puntos} puntos, ${m.triangulos} caras');
      expect(m.puntos, lessThan(3200), reason: n);
      expect(m.tri.every((i) => i < m.puntos), isTrue);
      expect(m.pos.every((v) => v.isFinite) && m.nor.every((v) => v.isFinite), isTrue);
    });
    expect(todos['moto0']!.puntos, lessThan(todos['moto2']!.puntos * .5));
  });
}
