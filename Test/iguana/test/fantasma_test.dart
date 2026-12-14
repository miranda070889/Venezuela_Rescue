import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/fantasma.dart';
import 'package:iguana/main.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/nube.dart';
import 'package:shared_preferences/shared_preferences.dart';

Fantasma _de(Grabacion g, {int estrellas = 2, double tiempo = 100}) =>
    Fantasma(nombre: 'Ana', sexo: 'f', puesto: const [], estrellas: estrellas, tiempo: tiempo, datos: g.comprimir());

class _NubeFalsa extends Nube {
  Fantasma? record;
  final publicados = <Fantasma>[];
  @override
  bool get lista => true;
  @override
  bool get conSesion => true;
  @override
  Future<Fantasma?> leerRecord(int mision) async => record;
  @override
  Future<bool> publicarRecord(int mision, Fantasma f) async {
    publicados.add(f);
    return true;
  }
}

void main() {
  test('gana el de más estrellas y, empatados, el más rápido', () {
    final r = _de(Grabacion()..agregar(0, 0));
    expect(superaRecord(0, 999, null), isTrue);
    expect(superaRecord(3, 500, r), isTrue);
    expect(superaRecord(2, 99, r), isTrue);
    expect(superaRecord(2, 100, r), isFalse);
    expect(superaRecord(1, 10, r), isFalse);
  });

  test('lo grabado se vuelve a ver, interpolado y sin deslizarse al reaparecer', () {
    final g = Grabacion()
      ..agregar(40000, -10)
      ..agregar(40040, -30, izq: true, suelo: false, modo: Modo.moto)
      ..agregar(200, 0);
    final f = _de(g);
    expect(f.muestras, 3);
    expect(f.en(.05)!.x, closeTo(40020, .01));
    expect(f.en(.05)!.y, closeTo(-20, .01));
    final b = f.en(.1)!;
    expect((b.x, b.izq, b.suelo, b.modo), (40040, true, false, Modo.moto));
    expect(f.en(99)!.x, 200);
  });

  test('una misión de 6 minutos pesa pocos KB', () {
    final g = Grabacion(), m = Mundo();
    for (var k = 0; k < 360 * 60; k++) {
      m
        ..tiempo = k / 60
        ..x = 200 + k * 1.1
        ..y = -(k % 97).toDouble();
      g.tomar(m);
    }
    expect(g.muestras, closeTo(3600, 2));
    expect(g.comprimir().length, lessThan(30000));
  });

  test('en el juego: carga el récord, graba y publica solo si lo supera', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'nombre': 'Luis', 'sexo': 'm'});
    final j = JuegoIguanas();
    await j.progreso.cargar();
    final nube = _NubeFalsa()..record = _de(Grabacion()..agregar(0, 0), estrellas: 3, tiempo: 1);
    j.nube = nube;
    for (final n in ['controles', 'fin', 'menu', 'perfil', 'pausa']) {
      j.overlays.addEntry(n, (_, _) => const SizedBox());
    }

    Future<void> jugarYGanar() async {
      j.empezar();
      await Future<void>.delayed(Duration.zero);
      expect(j.pintor.fantasma, same(nube.record));
      j.pintor.listo = true;
      for (var k = 0; k < 60; k++) {
        j.update(1 / 60);
      }
      j.mundo.gano = true;
      j.update(1 / 60);
      await Future<void>.delayed(Duration.zero);
    }

    await jugarYGanar();
    expect(nube.publicados, isEmpty);

    nube.record = null;
    await jugarYGanar();
    expect(nube.publicados.single.nombre, 'Luis');
    expect(nube.publicados.single.muestras, greaterThan(8));
    expect(j.publicacion.value, Publicacion.publicado);
  });
}
