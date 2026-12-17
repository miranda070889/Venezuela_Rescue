// Fotos de la pantalla de qué trata Venezuela Rescue (build/capturas/c_*): en teléfono, en
// tablet y vertical; y el paisaje un rato después (para ver que se mueve).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/main.dart';
import 'package:iguana/pantalla_conciencia.dart';

void main() {
  setUpAll(() async {
    final raiz = File(Platform.resolvedExecutable).parent.parent.parent.parent.path;
    for (final (n, ruta) in [('Roboto', 'C:/Windows/Fonts/segoeui.ttf'), ('MaterialIcons', '$raiz/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')]) {
      for (final r in [ruta, 'C:/flutter/bin/cache/artifacts/material_fonts/materialicons-regular.otf']) {
        final f = File(r);
        if (!f.existsSync()) continue;
        await (FontLoader(n)..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
        break;
      }
    }
  });

  for (final tam in [const Size(800, 360), const Size(1280, 720), const Size(400, 820)]) {
    testWidgets('pantalla de conciencia ${tam.width.round()}', (t) async {
      t.view
        ..physicalSize = tam * 2
        ..devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final j = JuegoIguanas();
      await t.pumpWidget(
        RepaintBoundary(
          key: const Key('foto'),
          child: MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark(), home: Scaffold(body: PantallaConciencia(j))),
        ),
      );
      Future<void> foto(String n, Duration d) async {
        for (var k = 0; k < d.inMilliseconds ~/ 50; k++) {
          await t.pump(const Duration(milliseconds: 50));
        }
        await t.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await t.pump(const Duration(milliseconds: 100));
        final o = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('foto')));
        await t.runAsync(() async {
          final im = await o.toImage(pixelRatio: 1);
          final b = await im.toByteData(format: ui.ImageByteFormat.png);
          File('build/capturas/c_${n}_${tam.width.round()}.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(b!.buffer.asUint8List());
        });
      }

      await foto('1_entrando', const Duration(milliseconds: 900));
      await foto('2_pagina1', const Duration(seconds: 3));
      expect(find.text('Siguiente'), findsOneWidget);
      await t.tap(find.text('Siguiente'));
      await t.pump(const Duration(milliseconds: 600));
      await foto('3_pagina2', const Duration(seconds: 3));
      expect(find.text('¡Entendido!'), findsOneWidget);
      // Solo el paisaje.
      await t.pumpWidget(const RepaintBoundary(key: Key('foto'), child: Amazonas()));
      await foto('4_paisaje', const Duration(seconds: 2));
      await foto('5_paisaje', const Duration(seconds: 4));
      expect(t.takeException(), isNull);
    });
  }
}
