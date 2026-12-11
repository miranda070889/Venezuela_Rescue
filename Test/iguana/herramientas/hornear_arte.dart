// Vuelve a crear las imágenes de assets/arte después de cambiar lib/arte_*.dart:
//   flutter test herramientas/hornear_arte.dart
//   python herramientas/a_webp.py
// Para rehacer solo algunas: flutter test --dart-define=SOLO=boca,selva herramientas/hornear_arte.dart
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/pintor.dart';

void main() {
  testWidgets('hornear arte', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf').readAsBytesSync();
      await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(f)))).load();
      await for (final (n, im) in Pintor.hornearTodo(const String.fromEnvironment('SOLO'))) {
        final d = await im.toByteData(format: ImageByteFormat.png);
        File('assets/arte/$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      }
    });
  });
}
