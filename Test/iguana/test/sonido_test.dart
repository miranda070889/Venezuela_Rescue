import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/sonido.dart';

/// Un reproductor de mentira: se le puede ordenar que se trabe, que falle o que se calle solo.
class MotorFalso implements MotorMusica {
  String? pista;
  bool pausado = false, _cortado = false;
  int trabar = 0, fallar = 0, renovaciones = 0;
  final ordenes = <String>[];

  Future<void> _hacer(String o, void Function() f) {
    ordenes.add(o);
    if (trabar > 0) {
      trabar--;
      return Completer<void>().future; // Nunca responde.
    }
    if (fallar > 0) {
      fallar--;
      return Future.error('falló $o');
    }
    f();
    return Future.value();
  }

  @override
  Future<void> poner(String p, double v) => _hacer('poner $p', () {
    pista = p;
    pausado = _cortado = false;
  });
  @override
  Future<void> parar() => _hacer('parar', () => pista = null);
  @override
  Future<void> pausar() => _hacer('pausar', () => pausado = true);
  @override
  Future<void> seguir() => _hacer('seguir', () => pausado = false);
  @override
  Future<void> volumen(double v) async {}
  @override
  bool get sonando => pista != null && !pausado && !_cortado;
  @override
  Future<void> renovar() async {
    renovaciones++;
    pista = null;
  }

  /// El sistema calla la música sin avisar.
  void cortar() => _cortado = true;
}

void main() {
  late MotorFalso motor;
  late Sonido s;
  var t = 0;

  setUp(() {
    t = 0;
    motor = MotorFalso();
    s = Sonido(motor: motor, ahora: () => t);
  });

  /// Deja correr el tiempo de mentira (y el real, para que venzan los topes).
  void pasar(FakeAsync a, int ms) {
    for (var k = 0; k < ms; k += 100) {
      t += 100;
      a.elapse(const Duration(milliseconds: 100));
      s.vigilar();
    }
  }

  test('cambiar de misión pone la música nueva', () {
    fakeAsync((a) {
      s.musica('menu');
      a.flushMicrotasks();
      s.musica(null);
      s.musica('lago');
      pasar(a, 500);
      expect(motor.pista, 'lago');
    });
  });

  test('si el reproductor se traba al cambiar de misión, la música vuelve igual', () {
    fakeAsync((a) {
      s.musica('menu');
      a.flushMicrotasks();
      motor.trabar = 2;
      s.musica('lago');
      pasar(a, 16000);
      expect(motor.renovaciones, greaterThan(0));
      expect(motor.pista, 'lago');
      expect(motor.sonando, isTrue);
      // Y la misión siguiente también suena.
      s.musica('margarita');
      pasar(a, 1000);
      expect(motor.pista, 'margarita');
    });
  });

  test('si poner la música falla, se reintenta en vez de darla por puesta', () {
    fakeAsync((a) {
      motor.fallar = 5;
      s.musica('lago');
      pasar(a, 20000);
      expect(motor.pista, 'lago');
      expect(s.sonando, 'lago');
    });
  });

  test('si el sistema calla la música, el vigilante la vuelve a poner', () {
    fakeAsync((a) {
      s.musica('lago');
      pasar(a, 4000);
      motor.cortar();
      expect(motor.sonando, isFalse);
      pasar(a, 6000);
      expect(motor.sonando, isTrue);
      expect(motor.pista, 'lago');
    });
  });

  test('la pausa no la deshace el vigilante', () {
    fakeAsync((a) {
      s.musica('lago');
      pasar(a, 4000);
      s.pausa(true);
      pasar(a, 6000);
      expect(motor.pausado, isTrue);
      s.pausa(false);
      pasar(a, 500);
      expect(motor.sonando, isTrue);
    });
  });
}
