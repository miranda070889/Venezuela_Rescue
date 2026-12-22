// Genera build/capturas/bp0_inicio.png, bp1_boxeo.png, pet0_inicio.png y pet1_mascotas.png: la entrada de la app,
// la pantalla del boxeo y la de las mascotas.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo/pantalla_inicio.dart';
import 'package:iguana/main.dart' show modoMascotas;
import 'package:iguana/mascotas/pantalla_mascotas.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final (n, w) in [('bp0_inicio', const PantallaInicio(sonido: false)), ('bp0_cargando', const PantallaInicio(sonido: false)), ('bp1_boxeo', const PantallaBoxeo(modalidad: Modalidad.boxeo, sonido: false)), ('pet0_inicio', PantallaInicio(sonido: false, extras: [modoMascotas(sonido: false)])), ('pet1_mascotas', const PantallaMascotas(sonido: false))]) {
    testWidgets(n, (t) async {
      final raiz = File(Platform.resolvedExecutable).parent.path;
      await t.runAsync(() async {
        for (final (f, l) in [('C:/Windows/Fonts/segoeuib.ttf', 'Segoe UI'), ('$raiz/../../../../cache/artifacts/material_fonts/MaterialIcons-Regular.otf', 'MaterialIcons')]) {
          if (File(f).existsSync()) await (FontLoader(l)..addFont(File(f).readAsBytes().then((b) => b.buffer.asByteData()))).load();
        }
      });
      t.view
        ..physicalSize = const Size(1600, 720)
        ..devicePixelRatio = 2;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      final borde = GlobalKey();
      await t.pumpWidget(RepaintBoundary(key: borde, child: MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Segoe UI'), home: w)));
      for (var i = 0; i < 100 && (i < 10 || find.byType(CircularProgressIndicator).evaluate().isNotEmpty); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(CircularProgressIndicator), findsNothing);
      if (n == 'bp0_cargando') {
        await t.tap(find.byKey(const Key('modo_calle')));
        await t.pump();
        await t.pump(const Duration(milliseconds: 500));
      }
      await t.runAsync(() async {
        final im = await (borde.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
        Directory('build/capturas').createSync(recursive: true);
        File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      });
      await t.pumpWidget(const SizedBox());
    });
  }
}
