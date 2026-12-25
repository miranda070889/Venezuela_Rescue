// La Casa en la pantalla de verdad: se escoge, se camina con la palanca y sale el botón de trepar solo junto al
// murito. Genera build/capturas/pc_*.png.
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda_boxeo.dart';

void main() {
  for (final modo in const ['1v1', '1v2']) {
    testWidgets('La Casa en pantalla, $modo', (t) async {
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
            home: PantallaBoxeo(
              key: llave,
              modalidad: Modalidad.calle,
              sonido: false,
              conexion: ConexionDuelo(RedLocal(ServidorLocal(), 'a'), nombre: 'Ana'),
            ),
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
      await verGrupo(t, 8);
      await t.ensureVisible(find.byKey(const Key('lugar_casa')));
      await pasa(.3);
      await t.tap(find.byKey(const Key('lugar_casa')));
      await pasa(.5);
      await foto('pc_${modo}_selector');
      await t.tap(find.byKey(const Key('boxeo_practicar')));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.byKey(Key('practica_$modo')));
      await t.pump(const Duration(milliseconds: 400));
      await hasta(() => llave.currentState!.combate != null && find.byKey(const Key('palanca')).evaluate().isNotEmpty);
      expect(llave.currentState!.lugar.name, 'casa');
      final c = llave.currentState!.combate!..cambiarFase(Fase.pelea, 1, 90), yo = c.yo;
      final trio = modo == '1v2';
      expect(c.otros.length, trio ? 2 : 1);
      void pon(Boxeador b, double x, double z, int piso) => b
        ..x = x
        ..z = z
        ..giro = 0
        ..alto = alturaDePiso(x, z, piso);
      void lejos() {
        pon(c.rival, -10, -5, 0);
        if (trio) pon(c.otros[1], -9, -5, 0);
      }

      final trepar = find.byKey(const Key('fabrica'));
      // El rival, lejos; la palanca hacia arriba camina hacia donde mira la cámara: entra al garage.
      pon(yo, .9, 2, 0);
      lejos();
      await pasa(.4);
      final dedo = await t.startGesture(t.getCenter(find.byKey(const Key('palanca'))));
      await dedo.moveBy(const Offset(0, -60));
      for (var i = 0; i < 60 && yo.z < 7.5; i++) {
        lejos();
        await pasa(.05);
      }
      await dedo.up();
      expect(yo.z, greaterThan(7));
      expect(trepar, findsNothing);
      await foto('pc_${modo}_garage');
      // Frente a la puerta marrón: el mismo botón la abre, se entra, y por dentro la cierra.
      pon(yo, -.35, 9.4, 0);
      yo.giro = -pi / 2;
      lejos();
      await pasa(.4);
      expect(c.puertaCerrada(0), isTrue);
      expect(find.text('ABRIR'), findsOneWidget);
      await foto('pc_${modo}_puerta');
      await t.tap(trepar);
      await pasa(.6);
      expect(c.puertaCerrada(0), isFalse);
      expect(find.text('CERRAR'), findsOneWidget);
      pon(yo, -1.65, 9.3, 0);
      yo.giro = 0;
      lejos();
      await pasa(.8);
      await foto('pc_${modo}_comedor');
      await t.tap(trepar);
      await pasa(.6);
      expect(c.puertaCerrada(0), isTrue);
      await t.tap(trepar);
      await pasa(.2);
      expect(c.puertaCerrada(0), isFalse);
      // En medio de la sala no hay nada que abrir.
      pon(yo, .6, 13.4, 0);
      lejos();
      await pasa(.5);
      expect(trepar, findsNothing);
      await foto('pc_${modo}_sala');
      // Junto al murito.
      pon(yo, -2.9, 15.45, 1);
      lejos();
      await pasa(.4);
      expect(find.text('TREPAR'), findsOneWidget);
      await foto('pc_${modo}_muro');
      await t.tap(trepar);
      await pasa(1.2);
      expect(yo.alto, cyPlaca);
      expect(trepar, findsNothing);
      await foto('pc_${modo}_placa');
      await t.pumpWidget(const SizedBox());
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
