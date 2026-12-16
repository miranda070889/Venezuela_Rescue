// Todo lo que se puede llevar en la cabeza tiene su modelo 3D (tool/cascos.py).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_cascos.dart';
import 'package:iguana/cascos_datos.dart';
import 'package:iguana/catalogo.dart';

void main() {
  test('cada casco del catálogo tiene su imagen', () {
    final usados = <String>{
      for (final nina in [false, true]) ...[
        ?nombreCasco(vestir(const {}, nina: nina)),
        for (final a in catalogo) ?nombreCasco(vestir({a.ranura: a.id}, nina: nina)),
      ],
    };
    File('build/cascos/lista.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync((usados.toList()..sort()).join('\n'));
    expect(usados, isNotEmpty);
    for (final n in usados) {
      expect(datosCascos.keys, contains(n), reason: 'Falta modelar $n: correr python tool/cascos.py');
      expect(File('assets/cascos/$n.webp').existsSync(), isTrue, reason: n);
    }
    // Y no sobra ninguno.
    expect(datosCascos.keys.toSet().difference(usados), isEmpty);
  });
}
