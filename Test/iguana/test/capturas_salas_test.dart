// Fotos de la pantalla en línea (build/capturas): la ventana de modo, PVP y la campaña.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/main.dart';
import 'package:iguana/pantalla_salas.dart';

const beto = Jugador(uid: 'b', nombre: 'Beto', sexo: 'm', puesto: []);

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

  for (final tam in [const Size(800, 360), const Size(1280, 720)]) {
    testWidgets('pantalla en línea ${tam.width.round()}', (t) async {
      t.view
        ..physicalSize = tam * 2
        ..devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final j = JuegoIguanas();
      j.progreso
        ..nombre = 'Ana'
        ..sexo = 'f';
      final s = ServidorLocal();
      j.red = RedLocal(s, 'a');
      await t.pumpWidget(
        RepaintBoundary(
          key: const Key('foto'),
          child: MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData.dark(), home: Scaffold(body: PantallaSalas(j))),
        ),
      );
      Future<void> espera() async {
        await t.runAsync(() async {
          for (final e in find.byType(Image).evaluate()) {
            await precacheImage((e.widget as Image).image, e);
          }
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await t.pump(const Duration(milliseconds: 300));
      }

      Future<void> foto(String n) async {
        await espera();
        final o = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('foto')));
        await t.runAsync(() async {
          final im = await o.toImage(pixelRatio: 1);
          final d = await im.toByteData(format: ui.ImageByteFormat.png);
          File('build/capturas/s_${n}_${tam.width.round()}.png')
            ..parent.createSync(recursive: true)
            ..writeAsBytesSync(d!.buffer.asUint8List());
        });
      }

      await foto('1_ventana');
      await t.tap(find.text('Continuar'));
      await foto('2_pvp');
      await t.tap(find.text('Cambiar'));
      await espera();
      await t.tap(find.text('Campaña'));
      await t.tap(find.text('Continuar'));
      await foto('3_crear_o_unirse');
      await t.tap(find.text('Crear'));
      await espera();
      await foto('4_codigo');
      await t.tap(find.text('Listo'));
      await foto('5_esperando');
      final codigo = s.campanas.keys.single;
      await t.runAsync(() async {
        await j.red.unirseCampana(codigo, const Jugador(uid: 'a', nombre: 'Ana', sexo: 'f', puesto: []));
        await RedLocal(s, 'b').unirseCampana(codigo, beto);
        await j.red.anotarCampana(codigo, 'a', 1, 1, 141, 2);
        await j.red.anotarCampana(codigo, 'b', 1, 1, 96, 3);
        await RedLocal(s, 'b').listoCampana(codigo, 'b', 2);
      });
      await foto('6_marcador');
      expect(t.takeException(), isNull);
    });
  }
}
