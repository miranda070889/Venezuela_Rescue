// Pinta de una vez las pieles de los boxeadores, el público y la lona, para que el teléfono solo
// tenga que abrirlas. Hay que repetirlo al agregar un boxeador o cambiar rostro.dart, el dibujo de
// cuerpo.dart o el estadio:
//   flutter test herramientas/hornear_boxeo_test.dart
//   python herramientas/hornear_boxeo.py
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('hornear', (t) async {
    await t.runAsync(() async {
      final letra = File('C:/Windows/Fonts/segoeuib.ttf');
      if (letra.existsSync()) await (FontLoader('Segoe UI')..addFont(letra.readAsBytes().then((b) => b.buffer.asByteData()))).load();
      Directory('build/horneado').createSync(recursive: true);
      Future<void> guardar(String n, Image im) async {
        File('build/horneado/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      for (final p in peleadores) {
        await guardar('piel_${p.id}', await pintarPiel(CuerpoBoxeador(p, 0, const Atuendo(0, 0))));
      }
      await guardar('publico', await PintorBoxeo.pintarPublico());
      await guardar('lona', await PintorBoxeo.pintarLona());
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
