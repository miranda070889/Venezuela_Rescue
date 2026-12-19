// Pinta el escenario de la calle. Hay que repetirlo al cambiar pintar_calle.dart o las zonas de
// lib/boxeo/calle.dart:
//   flutter test herramientas/hornear_calle_test.dart
//   python herramientas/hornear_boxeo.py calle
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

import 'pintar_calle.dart';

void main() {
  testWidgets('hornear la calle', (t) async {
    await t.runAsync(() async {
      final letra = File('C:/Windows/Fonts/segoeuib.ttf');
      if (letra.existsSync()) await (FontLoader('Segoe UI')..addFont(letra.readAsBytes().then((b) => b.buffer.asByteData()))).load();
      Directory('build/horneado').createSync(recursive: true);
      final im = await pintarCalle();
      File('build/horneado/calle.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      im.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
