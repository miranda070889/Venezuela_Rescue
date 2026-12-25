// Las reglas de La Casa: caminarla completa, treparse a la placa, y no ver ni pegar a través de las paredes.
// Las máquinas, en casa_maquinas_*_test.dart.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';

const dt = 1 / 60;

Combate casa(int semilla, {bool tres = true}) {
  final c = Combate(mio: peleadores[0], suyo: peleadores[1], mas: [if (tres) peleadores[4]], casa: true, correr: true, semilla: semilla, objetos: Objetos(semilla));
  for (var i = 0; i < 60 * 12 && c.fase != Fase.pelea; i++) {
    c.paso(dt);
  }
  expect(c.fase, Fase.pelea);
  return c;
}

void pon(Boxeador b, double x, double z, int piso) {
  b
    ..x = x
    ..z = z
    ..alto = alturaDePiso(x, z, piso);
}

V3 pies(Boxeador b) => V3(b.x, b.alto, b.z);

/// Camina con la palanca hasta ([x], [z]).
void ve(Combate c, double x, double z, {double hasta = 12}) {
  final b = c.yo;
  for (var t = 0.0; t < hasta; t += dt) {
    final dx = x - b.x, dz = z - b.z, l = sqrt(dx * dx + dz * dz);
    if (l < .12) return;
    c.moverHacia(b, dx / l, dz / l);
    c.paso(dt);
  }
  fail('no llegó a $x, $z: quedó en ${b.x.toStringAsFixed(2)}, ${b.alto.toStringAsFixed(2)}, ${b.z.toStringAsFixed(2)} (${b.accion})');
}

void main() {
  test('de la calle a la placa solo con la palanca y el botón de trepar, y de vuelta', () {
    final c = casa(3, tres: false);
    // El otro, lejos y escondido.
    pon(c.rival, 12, 0, 0);
    pon(c.yo, .9, .5, 0);
    ve(c, .9, 7);
    expect(c.yo.alto, closeTo(cyGarage, .03));
    ve(c, 1.6, 6.95);
    ve(c, 3.1, 6.88);
    expect(c.yo.alto, closeTo(cyDescanso, .05));
    ve(c, 3.13, 9.9);
    ve(c, 3.1, 10.4);
    expect(c.yo.alto, closeTo(cyAlto, .03));
    ve(c, -2, 8.7);
    ve(c, 1.9, 10.38);
    ve(c, 3.13, 10.4);
    ve(c, 3.1, 15.57);
    ve(c, 1.8, 15.57);
    expect(c.puedeMuro(c.yo), isFalse, reason: 'por la parte baja no se alcanza');
    ve(c, -2.9, 12.4);
    ve(c, -2.9, 15.5);
    expect(c.puedeMuro(c.yo), isTrue);
    expect(c.treparMuro(c.yo), isTrue);
    for (var t = 0.0; t < durMuro + .1; t += dt) {
      c.paso(dt);
    }
    expect((c.yo.accion, c.yo.alto), (Accion.libre, cyPlaca));
    ve(c, 2, 21);
    ve(c, -2.9, 17);
    // De vuelta: se baja caminando hasta el patio, y no lastima.
    final vida = c.yo.cabeza;
    ve(c, -2.9, 14.8);
    for (var i = 0; i < 40; i++) {
      c.paso(dt);
    }
    expect(c.yo.alto, closeTo(patioEn(c.yo.x), .05));
    expect(c.yo.cabeza, greaterThanOrEqualTo(vida));
    ve(c, -2.9, 12.4);
    ve(c, 1.8, 15.57);
    ve(c, 3.1, 15.57);
    ve(c, 3.13, 7);
    ve(c, 1.6, 6.95);
    ve(c, .9, 2);
    expect(c.yo.alto, closeTo(0, .03));
  });

  test('se entra a la casa y a los cuartos abriendo las puertas, y se cierran por los dos lados', () {
    final c = casa(3, tres: false);
    pon(c.rival, 12, 0, 0);
    pon(c.yo, .3, 9.4, 0);
    bool pasa(double x, double z) {
      for (var i = 0; i < 90; i++) {
        final dx = x - c.yo.x, dz = z - c.yo.z, l = max(.1, sqrt(dx * dx + dz * dz));
        c
          ..moverHacia(c.yo, dx / l, dz / l)
          ..paso(dt);
      }
      return (c.yo.x - x).abs() + (c.yo.z - z).abs() < .2;
    }

    expect(pasa(-1.6, 9.4), isFalse, reason: 'cerrada');
    expect((c.puertaCerca(c.yo), c.moverPuerta(c.yo)), (0, true));
    expect(pasa(-1.6, 9.4), isTrue);
    expect(c.moverPuerta(c.yo), isTrue, reason: 'por dentro también se cierra');
    expect(pasa(.3, 9.4), isFalse);
    ve(c, -1.55, 11.4);
    ve(c, -1.5, 13.1);
    ve(c, -.35, 13.1);
    ve(c, 3.4, 13.2);
    ve(c, .3, 13.2);
    // El primer cuarto, y encima de la cama.
    ve(c, -.3, 15.62);
    expect((c.puertaCerca(c.yo), c.moverPuerta(c.yo)), (1, true));
    ve(c, -1.6, 15.62);
    ve(c, -3.0, 16.0);
    ve(c, -4.0, 17.7);
    expect(c.yo.alto, closeTo(dyCama, .02));
    ve(c, -3.0, 16.0);
    ve(c, -1.6, 15.62);
    expect(c.yo.alto, closeTo(cyGarage, .02));
    // Parado en el hueco no se puede cerrar.
    ve(c, -.98, 15.62);
    expect(c.moverPuerta(c.yo), isFalse);
    ve(c, .3, 15.62);
    // La oficina.
    ve(c, -.1, 18.2);
    ve(c, -.1, 19.38);
    expect((c.puertaCerca(c.yo), c.moverPuerta(c.yo)), (2, true));
    ve(c, 1.35, 19.38);
    ve(c, 2.6, 20.9);
    ve(c, .3, 22.2);
    expect(c.yo.alto, closeTo(dyCama, .02));
  });

  test('se puede salir de un cuarto con el otro encima: al insistir le da la espalda, y al pegar vuelve', () {
    final c = casa(3, tres: false), a = c.yo;
    pon(a, -2.3, 13.3, 0);
    pon(c.rival, -3.4, 13.3, 0);
    c.paso(dt);
    expect(c.enGuardia(a), isTrue);
    for (var i = 0; i < 14; i++) {
      c
        ..moverHacia(a, 1, 0)
        ..paso(dt);
    }
    expect(c.enGuardia(a), isTrue, reason: 'un paso atrás no es irse');
    for (var i = 0; i < 10; i++) {
      c
        ..moverHacia(a, 1, .1)
        ..paso(dt);
    }
    expect(c.enGuardia(a), isFalse);
    c.lanzar(a, Golpe.jab);
    c
      ..mover(a, 0, 0)
      ..paso(dt);
    expect(c.enGuardia(a), isTrue);
  });

  test('de la placa no se sale por las orillas', () {
    final c = casa(3, tres: false);
    pon(c.rival, 12, 0, 0);
    final azar = Random(5);
    for (var k = 0; k < 24; k++) {
      pon(c.yo, 0, 20, 2);
      final a = -pi / 2 + pi * k / 23 + azar.nextDouble() * .1;
      for (var t = 0.0; t < 3; t += dt) {
        c.moverHacia(c.yo, sin(a), max(0, cos(a)));
        c.paso(dt);
      }
      expect(c.yo.alto, cyPlaca, reason: '$a');
    }
  });

  test('con una pared en medio ni se ven ni se pegan; a través de la reja se ven, pero no se pegan', () {
    final c = casa(4, tres: false), a = c.yo, b = c.rival;
    pon(a, -1, 10.5, 1);
    pon(b, -1, 11.35, 1);
    c.paso(dt);
    expect((c.seVen(a, b), c.enGuardia(a)), (false, false));
    final vida = b.cabeza;
    var salieron = 0;
    for (var i = 0; i < 40; i++) {
      a.giro = 0;
      if (c.lanzar(a, Golpe.recto)) salieron++;
      for (var k = 0; k < 20; k++) {
        c.paso(dt);
      }
    }
    expect(b.cabeza, greaterThanOrEqualTo(vida));
    expect(salieron, greaterThan(5));
    pon(a, 2.85, 13, 1);
    pon(b, 2.05, 13, 1);
    c.paso(dt);
    expect((c.seVen(a, b), c.enGuardia(a)), (true, false));
    pon(a, -1, 8, 1);
    pon(b, -1, 9.2, 1);
    c.paso(dt);
    expect((c.seVen(a, b), c.enGuardia(a), c.enGuardia(b)), (true, true, true));
  });

  test('cada quien empieza en un sitio distinto, y el asalto que sigue, donde quedó', () {
    final c = casa(8);
    expect({for (final b in c.todos) (c.salidas[b.puesto].x, c.salidas[b.puesto].z)}.length, 3);
    for (final b in c.todos) {
      expect((pies(b) - c.salidas[b.puesto]).largo, lessThan(.05));
    }
    for (final (i, b) in c.todos.indexed) {
      pon(b, const [1.0, -2.6, 0.0][i], const [1.0, 8.7, 20.0][i], i);
    }
    final antes = [for (final b in c.todos) pies(b)];
    c.restante = .01;
    for (var t = 0.0; t < 30 && !(c.asalto == 2 && c.fase == Fase.pelea); t += dt) {
      c
        ..moverHacia(c.yo, 1, 0)
        ..paso(dt);
      if (c.fase == Fase.pelea && c.asalto == 1) c.mover(c.yo, 0, 0);
    }
    expect(c.asalto, 2);
    for (final (i, b) in c.todos.indexed) {
      expect((pies(b) - antes[i]).largo, lessThan(.12), reason: '${b.puesto}');
    }
  });
}
