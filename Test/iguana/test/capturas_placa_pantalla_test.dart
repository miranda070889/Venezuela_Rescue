// Genera build/capturas/pp_*.png: Dariana y La Placa en la pantalla de escoger, y la pelea con sus botones.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_boxeo.dart';

void main() {
  testWidgets('La Placa y Dariana en pantalla', (t) async {
    await t.runAsync(() async {
      Future<void> letra(String f, String n) async {
        if (File(f).existsSync()) await (FontLoader(n)..addFont(File(f).readAsBytes().then((b) => b.buffer.asByteData()))).load();
      }

      await letra('C:/Windows/Fonts/segoeuib.ttf', 'Segoe UI');
      final raiz = File(Platform.resolvedExecutable).parent.path;
      await letra('$raiz/../../../../cache/artifacts/material_fonts/MaterialIcons-Regular.otf', 'MaterialIcons');
      await letra('$raiz/../../material_fonts/MaterialIcons-Regular.otf', 'MaterialIcons');
    });
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'boxeo_ganadas': 12, 'boxeo_perdidas': 3, 'boxeo_apodo': 'Manos de acero'});
    final llave = GlobalKey<PantallaBoxeoState>(), borde = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: borde,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Segoe UI'),
          home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false, conexion: ConexionDuelo(RedLocal(ServidorLocal(), 'a'), nombre: 'Ana')),
        ),
      ),
    );
    Future<void> foto(String n) async {
      final r = borde.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final im = await r.toImage(pixelRatio: 2);
        Directory('build/capturas').createSync(recursive: true);
        File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      });
    }

    Future<void> pasa(double s) async {
      for (var i = 0.0; i < s; i += .05) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> hasta(bool Function() f) async {
      for (var i = 0; i < 100 && !f(); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 16));
      }
    }

    await hasta(() => find.byType(CircularProgressIndicator).evaluate().isEmpty);
    await pasa(.5);
    await irA(t, 'dariana');
    Future<void> espera() async {
      for (var k = 0; k < 20; k++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await pasa(.1);
      }
    }

    await espera();
    await foto('pp_dariana');
    for (final (g, k) in const [(7, 'cabezal_2'), (9, 'mono_1'), (10, 'camisa_2')]) {
      await verGrupo(t, g);
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await espera();
      await foto('pp_$k');
    }
    await verGrupo(t, 8);
    await t.ensureVisible(find.byKey(const Key('lugar_placa')));
    await pasa(.3);
    await t.tap(find.byKey(const Key('lugar_placa')));
    await pasa(.5);
    await foto('pp_selector');
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    await t.pump(const Duration(milliseconds: 400));
    await hasta(() => llave.currentState!.combate?.fase == Fase.pelea);
    expect(llave.currentState!.lugar.name, 'placa');
    await pasa(1);
    await foto('pp_pelea');
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 2)));
}
