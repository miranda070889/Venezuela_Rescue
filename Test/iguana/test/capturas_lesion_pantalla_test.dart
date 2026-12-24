// Genera build/capturas/le_boton*.png: los botones que apaga una lesión, el aviso y la marca junto a las barras.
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
  testWidgets('los botones con una lesión', (t) async {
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
    await irA(t, 'joseluis');
    await verGrupo(t, 8);
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    await hasta(() => find.byKey(const Key('golpe_jab')).evaluate().isNotEmpty);
    final c = llave.currentState!.combate!;
    // El otro, lejos y mareado: así la máquina no hace nada que tape el aviso.
    Future<void> sigue(double s) async {
      for (var i = 0.0; i < s; i += .05) {
        c.rival
          ..accion = Accion.aturdido
          ..tAccion = 0
          ..golpe = null
          ..x = 0
          ..z = 1.8;
        c.rival.lleva = null;
        c.yo
          ..intocable = 1
          ..x = 0
          ..z = -.6;
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    // La presentación, y desde el primer segundo sin que la máquina pueda pegar ni lanzar nada.
    await sigue(9);
    expect(c.peleando, isTrue);
    c.yo
      ..accion = Accion.libre
      ..golpe = null
      ..lleva = null
      ..energia = 100;
    // Que se quite cualquier aviso de antes.
    await sigue(2);
    c.lesionar(c.yo, Lesion.brazo);
    await sigue(.4);
    expect(find.text('Brazo'), findsOneWidget);
    await foto('le_boton_brazo');
    await sigue(2.4);
    final antes = c.yo.serie;
    await t.tap(find.byKey(const Key('golpe_jab')));
    // Los avisos se redibujan cada tres cuadros.
    await sigue(.25);
    expect(c.yo.serie, antes);
    expect(find.textContaining('usa las patadas'), findsOneWidget);
    await t.tap(find.byKey(const Key('golpe_frontal')));
    await sigue(.1);
    expect(c.yo.serie, antes + 1);
    await sigue(2);
    // Los dos lastimados: el otro, de la pierna.
    c
      ..lesionar(c.yo, Lesion.ninguna)
      ..lesionar(c.yo, Lesion.pierna)
      ..lesionar(c.rival, Lesion.pierna);
    await sigue(1.5);
    expect(find.text('Pierna'), findsNWidgets(2));
    await foto('le_boton_pierna');
    final van = c.yo.serie;
    await t.tap(find.byKey(const Key('golpe_circular')));
    await sigue(.1);
    expect(c.yo.serie, van);
    await t.tap(find.byKey(const Key('golpe_jab')));
    await sigue(.1);
    expect(c.yo.serie, van + 1);
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 3)));
}
