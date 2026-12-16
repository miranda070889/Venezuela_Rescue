// Todo lo que se lleva en el cuerpo y tiene modelo 3D (tool/objetos.py) tiene su imagen.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/arte_objetos.dart';
import 'package:iguana/catalogo.dart';
import 'package:iguana/objetos_datos.dart';

void main() {
  test('cada objeto del catálogo tiene su imagen', () {
    final usados = <String>{
      for (final nina in [false, true]) ...[
        ...objetosDe(vestir(const {}, nina: nina)),
        for (final a in catalogo) ...objetosDe(vestir({a.ranura: a.id}, nina: nina)),
      ],
    };
    // Las botas cambian con el pantalón (correas) y la exploradora les pone luz: todas las
    // variantes de cada color.
    for (final n in usados.toList()) {
      final (tipo, color) = (n.substring(0, n.lastIndexOf('_')), n.substring(n.lastIndexOf('_') + 1));
      if (tipo.startsWith('bota')) usados.addAll(['bota_$color', 'botacorrea_$color', 'botaluz_$color']);
    }
    File('build/objetos/lista.txt')
      ..createSync(recursive: true)
      ..writeAsStringSync((usados.toList()..sort()).join('\n'));
    for (final n in usados) {
      expect(datosObjetos.keys, contains(n), reason: 'Falta modelar $n: correr python tool/objetos.py');
      expect(File('assets/objetos/$n.webp').existsSync(), isTrue, reason: n);
    }
    expect(datosObjetos.keys.toSet().difference(usados), isEmpty);
  });
}
