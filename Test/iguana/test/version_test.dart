import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';
import 'package:iguana/boxeo/version.dart';

void main() {
  test('la versión que se ve es la del APK', () {
    final v = RegExp(r'^version:\s*([\d.]+)\+(\d+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())!;
    expect(v[1], versionApp);
  });

  test('Dariana', () {
    final d = peleadorDe('dariana');
    expect((d.nombre, d.estatura, d.mujer), ('Dariana', 1.64, true));
    expect((d.edadEl(DateTime(2026, 11, 28)), d.edadEl(DateTime(2026, 11, 29))), (35, 36));
    expect(File('assets/boxeo/piel_dariana.webp').existsSync(), isTrue);
  });

  test('cada lugar tiene su miniatura', () {
    for (final e in Escenario.values) {
      expect(File('assets/boxeo/sitio_${e.name}.webp').existsSync(), isTrue, reason: e.name);
    }
  });
}
