// El mapa de La Casa: que se pueda caminar por donde se camina de verdad, y que las paredes tapen.
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/motor3d.dart';

void main() {
  test('las medidas que pidió el dueño', () {
    expect((cxMed0 - cxIzq) / (czTurq0 - czDentro), closeTo(6 / 4, .08));
    // Los 70 cm de la vida real se veían muy bajitos: por donde se trepa llega al pecho.
    expect(cyPlaca - patioEn(-2.9), inInclusiveRange(1.3, 1.55));
  });

  test('todos los sitios de paso están libres y se llega de cualquiera a cualquiera', () {
    for (final (i, s) in sitiosCasa.indexed) {
      final (x, z) = fueraDeParedes(s.x, s.z, s.y);
      expect((V3(x, 0, z) - V3(s.x, 0, s.z)).largo, lessThan(.01), reason: 'sitio $i');
      expect(sitioCerca(s), i);
    }
    for (var i = 0; i < sitiosCasa.length; i++) {
      for (var j = 0; j < sitiosCasa.length; j++) {
        final r = rutaCasa(sitiosCasa[i], sitiosCasa[j]);
        expect((r.first, r.last), (i, j), reason: '$i a $j');
      }
    }
    print(rutaCasa(sitiosCasa[0], sitiosCasa[27]));
  });

  test('cajas y salidas, en un sitio libre', () {
    for (final (x, z, p) in cajasCasa) {
      final y = alturaDePiso(x, z, p);
      final (a, b) = fueraDeParedes(x, z, y, .24);
      expect((a - x).abs() + (b - z).abs(), lessThan(.001), reason: '$x $z $p');
      expect(pisoDeCasa(y), p, reason: '$x $z $p: $y');
    }
    for (var s = 0; s < 40; s++) {
      final l = salidasCasa(s);
      for (final v in l) {
        final (a, b) = fueraDeParedes(v.x, v.z, v.y);
        expect((a - v.x).abs() + (b - v.z).abs(), lessThan(.001), reason: '${v.x} ${v.z}');
      }
      expect({for (final v in l) (v.x, v.z)}.length, 7);
    }
  });

  test('lo que se ve y lo que no', () {
    const garage = V3(.9, 1.6, 9), calle = V3(.9, 1.5, 1), salon = V3(-1, 4.4, 8.7), patio = V3(-1, 5, 13.5), pasillo = V3(3.1, 4.4, 13);
    expect(libreCasa(garage, calle), isTrue);
    expect(libreCasa(garage, salon), isFalse);
    expect(libreCasa(salon, patio), isFalse);
    expect(libreCasa(pasillo, patio), isFalse);
    expect(libreCasa(pasillo, patio, rejas: false), isTrue);
    expect(caminoCasa(const V3(.9, .15, 9), const V3(.9, 0, 1)), isTrue);
    const comedor = V3(-2, 1.6, 9.4), cocina = V3(.4, 1.6, 15.7), cuarto = V3(-2, 1.6, 15.6);
    expect(libreCasa(garage, comedor), isTrue);
    expect(libreCasa(garage, comedor, cerradas: 1), isFalse);
    expect(libreCasa(cocina, cuarto), isTrue);
    expect(libreCasa(cocina, cuarto, cerradas: 2), isFalse);
    expect(libreCasa(cocina, garage), isFalse);
    expect(caminoCasa(const V3(3.1, .62, 6.9), const V3(3.13, 2.95, 13)), isTrue, reason: 'la escalera');
  });
}
