// Genera build/capturas/fa_boton*.png: La Fábrica con sus botones, y revisa que SUBIR, SALTAR y AHOGAR hagan lo suyo.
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
  testWidgets('los botones de la fábrica', (t) async {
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
    await t.drag(find.byKey(const Key('lugares')), const Offset(-900, 0));
    await pasa(.6);
    await t.tap(find.byKey(const Key('lugar_fabrica')));
    await pasa(.5);
    await foto('fa_selector');
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    await hasta(() => find.byKey(const Key('golpe_jab')).evaluate().isNotEmpty);
    await pasa(9);
    final c = llave.currentState!.combate!;
    expect(c.fabrica, isTrue);
    expect((find.byKey(const Key('correr')).evaluate().length, find.byKey(const Key('clinch')).evaluate().length), (1, 0));
    expect(find.byKey(const Key('boxeo_agua')), findsOneWidget);
    // El otro, quieto y lejos (en la pantalla la máquina sigue pensando: se le devuelve a su sitio).
    void quieto() => c.rival
      ..accion = Accion.libre
      ..golpe = null
      ..lleva = null
      ..x = 2.3
      ..z = -2.3
      ..alto = 0;
    Future<void> sigue(double s) async {
      for (var i = 0.0; i < s; i += .05) {
        quieto();
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    c.yo
      ..accion = Accion.libre
      ..golpe = null
      ..cabeza = 100
      ..cuerpo = 100
      ..x = -2.4
      ..z = -1.8;
    await sigue(.3);
    expect(find.text('SUBIR'), findsOneWidget);
    await foto('fa_boton_subir');
    await t.tap(find.byKey(const Key('fabrica')));
    await sigue(3.6);
    expect(c.enRellano(c.yo), isTrue);
    expect((find.text('SALTAR').evaluate().length, find.text('BAJAR').evaluate().length), (1, 1));
    await foto('fa_boton_saltar');
    for (var i = 0; i < 4; i++) {
      for (var n = 0; n < 200 && !(c.puedeSaltar(c.yo) && c.buenMomento(c.sitioDe(c.yo), c.destinoDe(c.yo)) && c.buenMomento(c.sitioDe(c.yo), c.destinoDe(c.yo))); n++) {
        await sigue(.05);
      }
      await t.tap(find.byKey(const Key('fabrica')));
      await sigue(.25);
      if (i == 2) await foto('fa_boton_cadena');
      await sigue(.55);
    }
    expect(c.arriba(c.yo), isTrue);
    expect((find.byKey(const Key('correr')).evaluate().length, find.byKey(const Key('clinch')).evaluate().length), (0, 1));
    await foto('fa_boton_arriba');
    // Abajo otra vez: el otro mareado, y AHOGAR.
    c
      ..cambiarFase(Fase.pelea, 2, 60)
      ..yo.x = -.4
      ..yo.z = 0
      ..yo.alto = 0
      ..yo.accion = Accion.libre
      ..rival.x = .4
      ..rival.z = 0
      ..rival.alto = 0
      ..rival.golpe = null
      ..rival.accion = Accion.aturdido
      ..rival.tAccion = 0;
    await pasa(.15);
    expect(find.text('AHOGAR'), findsOneWidget);
    await foto('fa_boton_ahogar');
    await t.tap(find.byKey(const Key('fabrica')));
    await pasa(.8);
    expect(c.rival.accion, Accion.ahogado);
    await foto('fa_ahoga');
    await pasa(4);
    // Y al revés: tocando rápido se zafa.
    c
      ..yo.accion = Accion.libre
      ..yo.golpe = null
      ..yo.cabeza = 90
      ..yo.x = -.4
      ..yo.z = 0
      ..yo.intocable = 0
      ..rival.x = .4
      ..rival.z = 0
      ..rival.alto = 0
      ..rival.golpe = null
      ..rival.accion = Accion.ahoga
      ..rival.tAccion = 0
      ..rival.agarro = true;
    await pasa(.3);
    expect(find.byKey(const Key('zafate')), findsOneWidget);
    await foto('fa_zafate');
    for (var i = 0; i < 40 && c.yo.accion == Accion.ahogado; i++) {
      await t.tapAt(const Offset(400, 120));
      await pasa(.1);
    }
    expect(c.yo.accion, isNot(Accion.ahogado));
    expect(c.yo.cabeza, greaterThan(62));
    // El agua tapa.
    c
      ..rival.accion = Accion.libre
      ..rival.x = 4.4
      ..rival.z = 2.2
      ..rival.alto = pisoAlto
      ..cambiarFase(Fase.pelea, 2, 2 * segundosAsalto - segundoMortal + .5);
    await pasa(1.2);
    await foto('fa_inunda');
    await pasa(4);
    expect((c.fase, c.motivo), (Fase.fin, 'Se ahogó'));
    await foto('fa_final');
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 3)));
}
