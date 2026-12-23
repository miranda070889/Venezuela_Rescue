// Saca la piel de la cabeza (sin pelo ni molde) en la rejilla de los moldes, para calzarle un modelo 3D:
//   ROSTRO=yovanny flutter test herramientas/rejilla_rostro_test.dart
// Escribe build/rostro/<id>_rejilla.json. Ver herramientas/molde_rostro.py.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/rostro.dart';

void main() {
  test('rejilla', () {
    final id = Platform.environment['ROSTRO'] ?? 'yovanny', f = FormaCabeza(peleadorDe(id).rostro);
    Directory('build/rostro').createSync(recursive: true);
    File('build/rostro/${id}_rejilla.json').writeAsStringSync(jsonEncode([
      for (var j = 0; j < filasMolde; j++)
        for (var i = 0; i < colsMolde; i++)
          () {
            final a = anguloMolde(i / (colsMolde - 1) * 2 - 1), y = alturaMolde(j) * f.r.alto, p = f.punto(a, y, conPelo: false, conMolde: false);
            return [p.x, p.y, p.z, a, y, f.lineaPelo(a)];
          }(),
    ]));
  });
}
