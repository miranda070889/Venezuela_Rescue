// Genera build/capturas/bp*.png: las pantallas del boxeo con sus botones, para revisarlas.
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
  testWidgets('pantallas del boxeo', (t) async {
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
    await foto('bp1_escoger');
    await t.tap(find.byKey(const Key('boxeo_combos')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await foto('bp1_combos');
    await t.tap(find.text('Cerrar'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    // El ropero: cada grupo, con algo puesto.
    // Al final, la ropa de la calle: el mono y la camisa (grupos 9 y 10), y luego los dos juntos.
    for (final (i, (g, toca)) in const [
      (0, ['short_16']),
      (1, ['tipoguante_4']),
      (2, ['tatuaje_1', 'lugar_2']),
      (3, ['venda_1', 'venda_2', 'venda_4']),
      (4, ['zapato_1', 'colorzapato_2']),
      (5, ['media_3']),
      (6, ['poder_letal']),
      (7, ['cabezal_4', 'colorcabezal_4', 'cabezal_2']),
      (9, ['mono_1']),
      (10, ['camisa_6']),
      (10, ['camisa_2']),
      (9, ['mono_5']),
      (10, ['camisa_8']),
    ].indexed) {
      await verGrupo(t, g);
      await t.pump();
      for (final k in toca) {
        await t.ensureVisible(find.byKey(Key(k)));
        await t.tap(find.byKey(Key(k)));
        await t.pump();
      }
      for (var k = 0; k < (g >= 7 ? 25 : 10); k++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await pasa(.1);
      }
      await foto('bp1_ropero_$i');
    }
    for (final q in ['joseluis', 'yovanny', 'arnaldo', 'jesusdaniel', 'darianny']) {
      await irA(t, q);
      await t.tap(find.byKey(Key('boxeador_$q')));
      await t.pump();
      for (var k = 0; k < 8; k++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await pasa(.1);
      }
      await foto('bp1_cerca_$q');
    }
    await t.tap(find.byKey(const Key('boxeador_darianny')));
    for (var k = 0; k < 8; k++) {
      await pasa(.1);
    }
    await foto('bp1_menu_fin');
    // Darianny con la ropa de la calle: guardacamisa (los brazos al aire) y mono.
    for (final (g, k) in const [(10, 'camisa_1'), (9, 'mono_9')]) {
      await verGrupo(t, g);
      await t.pump();
      await t.ensureVisible(find.byKey(Key(k)));
      await t.tap(find.byKey(Key(k)));
      await t.pump();
    }
    for (var k = 0; k < 25; k++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await pasa(.1);
    }
    await foto('bp1_ropa_darianny');
    await irA(t, 'joseluis');
    await verGrupo(t, 8);
    await t.tap(find.byKey(const Key('lugar_vistaHermosa')));
    await pasa(.5);
    await foto('bp1_escenario');
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await foto('bp7_practicar');
    await t.tap(find.byKey(const Key('practica_1v1')));
    await hasta(() => find.byKey(const Key('golpe_jab')).evaluate().isNotEmpty);
    await pasa(1.6);
    await foto('bp5_presenta');
    await pasa(7.2);
    await foto('bp2_pelea');
    for (final chica in [true, false]) {
      t.view.physicalSize = chica ? const Size(1136, 640) : const Size(1600, 720);
      await t.pump();
      await t.tap(find.byKey(const Key('dejar')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      await foto('bp7_dejar${chica ? '_chica' : ''}');
      await t.tap(find.text('Seguir peleando'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
    }
    final c = llave.currentState!.combate!;
    // Con una caja al alcance, cargándola, y con un arma apuntando al cuerpo; también en pantalla chica.
    for (final chica in [false, true]) {
      if (chica) t.view.physicalSize = const Size(1136, 640);
      final m = c.objetos!, o = m.lista.first;
      c.restante = 90;
      c.yo
        ..lleva = null
        ..x = o.casaX * .8
        ..z = o.casaZ * .8;
      o
        ..sitio = Sitio.piso
        ..x = o.casaX
        ..z = o.casaZ;
      m.lista.where((k) => k.nivel > 0).forEach((k) => k.sitio = Sitio.guardado);
      await pasa(.4);
      await foto('bp6_agarrar${chica ? '_chica' : ''}');
      final arma = Objeto(901, Arma.bate)..sitio = Sitio.mano;
      c.yo
        ..lleva = arma
        ..ultimaArma = Arma.bate;
      final d = await t.startGesture(t.getCenter(find.byKey(const Key('palanca'))));
      await d.moveBy(const Offset(20, 40));
      c.rival.ponerSangre(true, false);
      await pasa(.3);
      await foto('bp6_arma${chica ? '_chica' : ''}');
      await d.up();
      c.yo.lleva = null;
      arma.sitio = Sitio.roto;
    }
    t.view.physicalSize = const Size(1600, 720);
    await pasa(.2);
    // El botón de correr sostenido con la palanca, y suelto.
    c.yo
      ..x = -2.4
      ..energia = 100
      ..agotado = 0
      ..golpe = null
      ..accion = Accion.libre;
    c.rival.x = 2.4;
    final manda = await t.startGesture(t.getCenter(find.byKey(const Key('palanca'))));
    await manda.moveBy(const Offset(60, 0));
    final dedo = await t.startGesture(t.getCenter(find.byKey(const Key('correr'))), pointer: 77);
    // El rival pelea al azar: un golpe, una caja en el camino o la campana cortan la carrera.
    final porQue = <String>{};
    for (var i = 0; i < 60 && !c.yo.corriendo; i++) {
      porQue.add('${c.fase.name} ${c.yo.accion.name} golpe ${c.yo.golpe?.name} energía ${c.yo.energia.round()} en ${c.yo.x.toStringAsFixed(1)}, ${c.yo.z.toStringAsFixed(1)} quiere ${c.yo.quiereCorrer}');
      if (i % 15 == 14) {
        c
          ..yo.x = -2.4
          ..yo.z = i / 30 - 1
          ..yo.energia = 100
          ..rival.x = 2.4;
      }
      await pasa(.05);
    }
    expect(c.yo.corriendo, isTrue, reason: porQue.join('\n'));
    await pasa(.2);
    await foto('bp2_correr');
    await dedo.up();
    await manda.up();
    await pasa(.2);
    expect(c.yo.corriendo, isFalse);
    c.yo
      ..habilidad = Habilidad.resurreccion
      ..habilidadLista = true;
    c.derribar(c.yo);
    await pasa(2.6);
    await foto('bp3_caido');
    c.terminar(Final.gana, 'Nocaut');
    await pasa(3);
    await foto('bp4_final');
    await t.pumpWidget(const SizedBox());
  }, timeout: const Timeout(Duration(minutes: 5)));
}
