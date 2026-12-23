// Genera build/capturas/vc_botones*.png: El Vacío con sus botones, y revisa que CLINCH agarre y empuje.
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
  testWidgets('el botón de clinch', (t) async {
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
    // Caben dos lugares y se asoma otro: al último se llega con la flecha o con el dedo.
    await foto('vc_selector_antes');
    final ventana = t.getRect(find.byKey(const Key('lugares')));
    Rect tarjeta() => t.getRect(find.byKey(const Key('lugar_vacio')));
    expect(tarjeta().left, greaterThan(ventana.right));
    expect(tarjeta().width / tarjeta().height, greaterThan(.8), reason: 'casi cuadradas');
    await t.tap(find.byKey(const Key('lugares_despues')));
    await pasa(.5);
    await foto('vc_selector_medio');
    await t.drag(find.byKey(const Key('lugares')), const Offset(-500, 0));
    await pasa(.6);
    expect(tarjeta().right, lessThanOrEqualTo(ventana.right + 1));
    await t.tap(find.byKey(const Key('lugar_vacio')));
    await pasa(.5);
    await foto('vc_selector');
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    await hasta(() => find.byKey(const Key('golpe_jab')).evaluate().isNotEmpty);
    await pasa(9);
    final c = llave.currentState!.combate!;
    expect(c.vacio, isTrue);
    expect(find.byKey(const Key('correr')), findsNothing);
    // La máquina pelea al azar: se intenta hasta agarrarla.
    TestGesture? dedo;
    for (var i = 0; i < 50 && !(c.yo.agarra && c.yo.empuja); i++) {
      await dedo?.up();
      c
        ..restante = 90
        ..yo.energia = 100
        ..yo.agotado = 0
        ..yo.x = 1.0
        ..yo.z = 0
        ..yo.cabeza = 100
        ..yo.cuerpo = 100
        ..rival.x = 1.8
        ..rival.z = 0;
      dedo = await t.startGesture(t.getCenter(find.byKey(const Key('clinch'))), pointer: 80 + i);
      await pasa(.4);
    }
    expect(c.yo.agarra, isTrue, reason: '${c.fase.name} ${c.yo.accion.name} ${c.rival.accion.name}');
    expect(c.yo.empuja, isTrue);
    await pasa(.2);
    await foto('vc_botones');
    await dedo!.up();
    await pasa(.1);
    expect(c.yo.empuja, isFalse);
    c.caerAlVacio(c.rival);
    await pasa(.7);
    await foto('vc_botones_cae');
    await pasa(5.5);
    expect((c.fase, c.motivo), (Fase.fin, 'Cayó al vacío'));
    await foto('vc_botones_final');
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 3)));
}
