// Menú, mundos y tienda. También deja fotos en build/capturas.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/catalogo.dart';
import 'package:iguana/main.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pantalla_menu.dart';
import 'package:iguana/pantalla_tienda.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  Future<void> montar(WidgetTester t, Widget w, {Size tam = const Size(800, 360)}) async {
    t.view
      ..physicalSize = tam * 2
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      RepaintBoundary(
        key: const Key('foto'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark(),
          home: Scaffold(body: w),
        ),
      ),
    );
    await t.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> foto(WidgetTester t, String n) async {
    final o = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('foto')));
    await t.runAsync(() async {
      final im = await o.toImage(pixelRatio: 2);
      final d = await im.toByteData(format: ui.ImageByteFormat.png);
      File('build/capturas/$n.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(d!.buffer.asUint8List());
    });
  }

  Future<void> tocar(WidgetTester t, String id) async {
    final f = find.byKey(Key('art_$id'));
    final lista = find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable));
    t.state<ScrollableState>(lista).position.jumpTo(0);
    await t.pump();
    await t.scrollUntilVisible(f, 120, scrollable: lista);
    await t.ensureVisible(f);
    await t.pump();
    await t.tap(f);
    await t.pump();
  }

  testWidgets('recorrido completo: menú, mundo, ganar, XP y desbloqueo', (t) async {
    SharedPreferences.setMockInitialValues({
      'mangos': 7,
      'articulos': ['policia', 'fuego1'],
      'puesto': ['policia', 'fuego1'],
    });
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    Future<void> espera(int cuadros) async {
      for (var i = 0; i < cuadros; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    // Sin sonido en las pruebas.
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global/events'), (_) async => null);
    await t.pumpWidget(const Aplicacion());
    for (var i = 0; i < 60 && find.text('Mundos').evaluate().isEmpty; i++) {
      await espera(5);
    }
    final j = t.widget<GameWidget<JuegoIguanas>>(find.byType(GameWidget<JuegoIguanas>)).game!;
    await t.tap(find.text('Tienda'));
    await espera(2);
    expect(find.byType(PantallaTienda), findsOneWidget);
    await t.tap(find.byTooltip('Volver'));
    await espera(2);
    expect(find.byType(PantallaTienda), findsNothing);
    await t.tap(find.text('Mundos'));
    await espera(2);
    await t.tap(find.text('Aceptar misión'));
    await espera(3);
    expect(j.jugando, isTrue);
    expect(find.byType(PantallaMenu), findsNothing);
    expect(j.pintor.atuendo.torso, 'policia');
    expect(j.mundo.poder.id, 'fuego1');
    expect((j.mundo.vidas, j.mundo.mangosPrevios), (3, 7));
    j.mundo.cuentaMangos = 12;
    await espera(2);
    expect(j.progreso.mangos, 19);
    j.mundo
      ..reparados = 12
      ..invul = 999
      ..gano = true;
    await espera(90);
    expect(find.textContaining('XP: misión'), findsOneWidget);
    expect(find.text('Ir al Mundo 2'), findsOneWidget);
    expect(j.progreso.xp, j.mundo.xp);
    expect(j.progreso.abierto(2), isTrue);
    await t.tap(find.text('Menú principal'));
    await espera(2);
    expect(find.byType(PantallaMenu), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  final confirmar = find.byKey(const Key('confirmar'));

  testWidgets('el menú muestra el logo y lo acumulado', (t) async {
    final j = JuegoIguanas();
    j.progreso
      ..mangos = 137
      ..xp = 560;
    await montar(t, PantallaMenu(j));
    expect(find.text('137'), findsOneWidget);
    expect(find.text('560 XP'), findsOneWidget);
    await foto(t, 'm1_menu');
    await montar(t, PantallaMenu(j), tam: const Size(1280, 720));
    await foto(t, 'm1_menu_grande');
    await montar(t, PantallaMenu(j), tam: const Size(400, 800));
  });

  testWidgets('los mundos 2, 3 y 4 empiezan con candado y se abren al completar el anterior', (t) async {
    final j = JuegoIguanas();
    await montar(t, PantallaMundos(j));
    await foto(t, 'm2_mundos');
    expect(find.textContaining('llenó de cornetas'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNWidgets(3));
    expect(find.text('Aceptar misión'), findsOneWidget);
    await t.tap(find.byIcon(Icons.lock).first);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('iguanas salvajes'), findsOneWidget, reason: 'bloqueado también se describe');
    expect(find.text('Aceptar misión'), findsNothing);
    await foto(t, 'm2_mundos_candado');
    j.progreso.superar(1, 400);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Aceptar misión'), findsOneWidget);
    expect(j.progreso.xp, 400);
    expect(j.progreso.abierto(1), isTrue);
    expect(j.progreso.abierto(3), isFalse);
    await montar(t, PantallaMundos(j), tam: const Size(640, 320));
    await t.drag(find.byType(ListView), const Offset(-900, 0));
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.textContaining('El gran sismo'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('centros de acopio'), findsOneWidget);
    await foto(t, 'm2_mundo4');
    await montar(t, PantallaMundos(j), tam: const Size(400, 800));
    await montar(t, PantallaMundos(j), tam: const Size(1280, 720));
    await foto(t, 'm2_mundos_grande');
  });

  testWidgets('la tienda vende, pone y quita', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso..mangos = 50;
    await montar(t, PantallaTienda(j));
    await tocar(t, 'policia');
    await t.pump(const Duration(milliseconds: 300));
    await foto(t, 'm3_tienda_ropa');
    await t.tap(confirmar);
    await t.pump();
    expect(p.mangos, 5);
    expect(p.puesto[Ranura.traje], 'policia');
    // Sin mangos no se lo lleva.
    await tocar(t, 'sam_rojo');
    await t.tap(confirmar);
    await t.pump();
    expect(p.puesto[Ranura.traje], 'policia');
    expect(p.mangos, 5);
    expect(find.textContaining('Te faltan 155'), findsOneWidget);
    await foto(t, 'm3_tienda_faltan');
    await tocar(t, 'original');
    await t.tap(confirmar);
    await t.pump();
    expect(p.puesto, isEmpty);
    expect(p.tiene(articulo('policia')!), isTrue, reason: 'lo comprado se conserva');
    for (final n in ['Accesorios', 'Power', 'Mejoras']) {
      await t.tap(find.text(n), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      if (n == 'Power') {
        await tocar(t, 'rayo3');
        await t.pump(const Duration(milliseconds: 250));
      }
      await foto(t, 'm3_tienda_${n.toLowerCase()}');
    }
    await montar(t, PantallaTienda(j), tam: const Size(640, 320));
    await montar(t, PantallaTienda(j), tam: const Size(400, 800));
    await montar(t, PantallaTienda(j), tam: const Size(1280, 720));
    await foto(t, 'm3_tienda_grande');
  });

  testWidgets('truco: 5 segundos presionando Confirmar lo da gratis', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso;
    await montar(t, PantallaTienda(j));
    await tocar(t, 'sam_rojo');
    var g = await t.startGesture(t.getCenter(confirmar));
    await t.pump(const Duration(milliseconds: 4500));
    await g.up();
    await t.pump();
    expect(p.puesto, isEmpty, reason: 'a los 4,5 segundos todavía no');
    g = await t.startGesture(t.getCenter(confirmar));
    await t.pump(const Duration(milliseconds: 5100));
    expect(p.puesto[Ranura.traje], 'sam_rojo');
    await g.up();
    await t.pump();
    expect(p.puesto[Ranura.traje], 'sam_rojo', reason: 'al soltar no se lo quita');
    expect(p.mangos, 0);
    await t.tap(confirmar);
    await t.pump();
    expect(p.puesto, isEmpty, reason: 'el siguiente toque sí lo quita');
  });

  test('traje y camisa se reemplazan; los accesorios se combinan', () {
    var m = ponerse({}, articulo('policia')!);
    m = ponerse(m, articulo('bot_agua')!);
    m = ponerse(m, articulo('cas_vikingo')!);
    expect(vestir(m).torso, 'policia');
    expect(vestir(m).cabeza, 'vikingo');
    expect(vestir(m).zapato, 0xffc820);
    m = ponerse(m, articulo('cam_rayas')!);
    expect(m.containsKey(Ranura.traje), isFalse);
    expect(m[Ranura.pies], 'bot_agua');
    m = ponerse(m, articulo('fuego1')!);
    expect(vestir(m).elemento, Elemento.fuego);
    expect(ponerse(m, articulo('rayo1')!).containsKey(Ranura.poder), isFalse);
  });

  test('los artículos no se repiten, tienen precio y los premium cuestan más', () {
    expect({for (final a in catalogo) a.id}, hasLength(catalogo.length));
    for (final r in Ranura.values) {
      final l = catalogo.where((a) => a.ranura == r && a.precio > 0);
      final normal = [
            for (final a in l)
              if (!a.premium) a.precio,
          ],
          premium = [
            for (final a in l)
              if (a.premium) a.precio,
          ];
      for (final p in premium) {
        for (final n in normal) {
          expect(p, greaterThan(n), reason: '$r');
        }
      }
    }
  });

  test('lo que ya se había superado se corre un puesto, una sola vez', () async {
    SharedPreferences.setMockInitialValues({
      'superados': ['1', '2'],
    });
    for (var k = 0; k < 2; k++) {
      final p = JuegoIguanas().progreso;
      await p.cargar();
      expect(p.superados, {2, 3});
      expect([p.abierto(1), p.abierto(2), p.abierto(3)], [true, true, true]);
    }
  });

  test('lo guardado se recupera, y la vida extra vieja se devuelve', () async {
    SharedPreferences.setMockInitialValues({
      'bombillos': 2,
      'compras': ['vida', 'iman'],
    });
    final a = JuegoIguanas().progreso;
    await a.cargar();
    expect(a.bombillos, 8);
    a
      ..sumarMangos(100)
      ..superar(1, 250)
      ..adquirir(articulo('policia')!)
      ..adquirir(articulo('rayo2')!);
    expect(a.canjearXp(), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final b = JuegoIguanas().progreso;
    await b.cargar();
    expect((b.mangos, b.xp, b.bombillos), (100 - 45 - 40 + 10, 150, 8));
    expect(b.puesto, {Ranura.traje: 'policia', Ranura.poder: 'rayo2'});
    expect(b.abierto(2), isTrue);
    expect(b.compras, {'iman'});
  });
}
