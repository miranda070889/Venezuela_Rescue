// Pinta los escenarios de la calle. Hay que repetirlo al cambiar pintar_calle.dart,
// pintar_vista_*.dart o las zonas de lib/boxeo/calle_paez.dart y vista_hermosa.dart:
//   flutter test herramientas/hornear_calle_test.dart --plain-name vista_hermosa
//   python herramientas/hornear_boxeo.py vista_hermosa
// (o calle, para la Calle Páez)
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';

import 'pintar_calle.dart';

void main() {
  for (final (nombre, pintar) in [('calle', pintarCalle), ('vista_hermosa', pintarVista), ('jaula', pintarJaula), ('vacio', pintarVacio), ('fabrica', pintarFabrica), ('placa', pintarPlaca), ('casa', pintarCasa)]) {
    testWidgets('hornear $nombre', (t) async {
      await t.runAsync(() async {
        final letra = File('C:/Windows/Fonts/segoeuib.ttf');
        if (letra.existsSync()) await (FontLoader('Segoe UI')..addFont(letra.readAsBytes().then((b) => b.buffer.asByteData()))).load();
        final spray = File('C:/Windows/Fonts/segoeprb.ttf');
        if (spray.existsSync()) await (FontLoader('Spray')..addFont(spray.readAsBytes().then((b) => b.buffer.asByteData()))).load();
        Directory('build/horneado').createSync(recursive: true);
        final im = await pintar();
        File('build/horneado/$nombre.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      });
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
