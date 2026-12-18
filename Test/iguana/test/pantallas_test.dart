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
import 'package:iguana/fantasma.dart';
import 'package:iguana/mascotas.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/nube.dart';
import 'package:iguana/pantalla_conciencia.dart';
import 'package:iguana/pantalla_menu.dart';
import 'package:iguana/pantalla_perfil.dart';
import 'package:iguana/pantalla_tienda.dart';
import 'package:iguana/progreso.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// El récord de la 1 es de este jugador, el de la 2 de otro, el de la 9 no se pudo leer y las
/// demás no tienen.
class _NubeFalsa extends Nube {
  @override
  Future<({Fantasma? record, bool mio, bool fallo})> consultarRecord(int mision) async => (
    record: mision > 2 ? null : Fantasma(nombre: mision == 1 ? 'Pepe' : 'Rival', sexo: 'm', puesto: const [], estrellas: 3, tiempo: 200, datos: Grabacion().comprimir()),
    mio: mision == 1,
    fallo: mision == 9,
  );
}

/// Deja que termine de moverse el carrusel y llegue el récord.
Future<void> quieto(WidgetTester t) async {
  for (var k = 0; k < 4; k++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

Future<void> tocarPunto(WidgetTester t, int n) async {
  await t.tap(find.byKey(Key('punto_$n')));
  await quieto(t);
}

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
      'nombre': 'Pepe',
      'sexo': 'm',
      'articulos': ['policia', 'fuego1'],
      'records': ['2:2:251.0', '3:3:305.4'],
      'creditosTotales': 42,
      'puesto': ['policia', 'fuego1'],
      'sinIntro': true,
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
    for (var i = 0; i < 60 && find.text('Misiones').evaluate().isEmpty; i++) {
      await espera(5);
    }
    final j = t.widget<GameWidget<JuegoIguanas>>(find.byType(GameWidget<JuegoIguanas>)).game!;
    await t.tap(find.text('Tienda'));
    await espera(2);
    expect(find.byType(PantallaTienda), findsOneWidget);
    await t.tap(find.byTooltip('Volver'));
    await espera(2);
    expect(find.byType(PantallaTienda), findsNothing);
    await t.tap(find.text('Misiones'));
    await espera(2);
    expect(find.byType(PantallaConciencia), findsNothing, reason: 'la introducción es solo al abrir el juego');
    await t.tap(find.text('Comenzar'));
    await espera(3);
    expect(j.jugando, isTrue);
    expect(find.byType(PantallaMenu), findsNothing);
    expect(j.pintor.atuendo.torso, 'policia');
    expect(j.mundo.poder.id, 'fuego1');
    expect((j.mundo.vidas, j.mundo.mangosPrevios), (3, 7));
    j.mundo.cuentaMangos = 12;
    // Con la computadora ocupada puede tardar unos cuadros más.
    for (var i = 0; i < 40 && j.progreso.mangos != 19; i++) {
      await espera(1);
    }
    expect(j.progreso.mangos, 19);
    j.mundo
      ..reparados = 12
      ..invul = 999
      ..gano = true;
    await espera(90);
    expect(find.textContaining('XP: misión'), findsOneWidget);
    expect(find.text('Ir a la Misión 2'), findsOneWidget);
    expect(j.progreso.xp, j.mundo.xp);
    expect(j.progreso.abierto(2), isTrue);
    expect(find.text('¡Nuevo récord!'), findsOneWidget);
    await t.ensureVisible(find.text('Menú principal'));
    await t.pump();
    await t.tap(find.text('Menú principal'));
    await espera(2);
    expect(find.byType(PantallaMenu), findsOneWidget);
    expect(find.textContaining('créditos'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('perder o salir con los dedos en la palanca y en el poder no detiene el juego', (t) async {
    // Al soltar el dedo sobre un control que ya se quitó, antes había un setState sobre un
    // control desechado: en la compilación de depuración el depurador detenía todo el juego.
    SharedPreferences.setMockInitialValues({'nombre': 'Pepe', 'sexo': 'm', 'sinIntro': true});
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

    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global/events'), (_) async => null);
    await t.pumpWidget(const Aplicacion());
    for (var i = 0; i < 60 && find.text('Misiones').evaluate().isEmpty; i++) {
      await espera(5);
    }
    final j = t.widget<GameWidget<JuegoIguanas>>(find.byType(GameWidget<JuegoIguanas>)).game!;
    Future<(TestGesture, TestGesture)> dedos() async {
      final palanca = await t.startGesture(const Offset(110, 280));
      await palanca.moveBy(const Offset(30, -10));
      // El botón de abajo de la cruz (800 × 360): el poder.
      final poder = await t.startGesture(const Offset(679, 313));
      await poder.moveBy(const Offset(25, -20));
      await t.pump();
      return (palanca, poder);
    }

    // Pierde con los dos dedos puestos y los suelta ya en el resumen.
    j.empezar(nivel9);
    await espera(3);
    var (palanca, poder) = await dedos();
    j.mundo.perdio = true;
    await espera(3);
    expect(j.overlays.isActive('fin'), isTrue);
    await palanca.moveBy(const Offset(10, 0));
    await poder.moveBy(const Offset(0, 10));
    await palanca.up();
    await poder.up();
    await t.pump();
    expect(t.takeException(), isNull);
    await t.tap(find.text('Jugar otra vez'));
    await espera(3);
    expect(j.jugando, isTrue);

    // Pausa y reinicia: la misma misión desde el principio.
    await espera(2);
    j.pausar();
    await espera(1);
    final antes = j.mundo;
    await t.tap(find.text('Reiniciar misión'));
    await espera(2);
    expect((j.jugando, j.nivel, identical(j.mundo, antes), j.overlays.isActive('pausa')), (true, nivel9, false, false));

    // Pausa con los dedos puestos, sale al menú y recién ahí los suelta.
    (palanca, poder) = await dedos();
    j.pausar();
    await espera(2);
    await t.tap(find.text('Salir al menú'));
    await espera(3);
    expect(find.byType(PantallaMenu), findsOneWidget);
    await palanca.up();
    await poder.up();
    await t.pump();
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    // Que terminen los temporizadores que quedaron (avisos, sonidos, la nube).
    await t.pump(const Duration(seconds: 30));
  });

  final confirmar = find.byKey(const Key('confirmar'));

  testWidgets('el menú muestra el logo y lo acumulado', (t) async {
    final j = JuegoIguanas();
    j.progreso
      ..mangos = 137
      ..xp = 560
      ..bombillos = 42;
    await montar(t, PantallaMenu(j));
    expect(find.text('42 créditos'), findsOneWidget);
    expect(find.text('137'), findsOneWidget);
    expect(find.text('560 XP'), findsOneWidget);
    await foto(t, 'm1_menu');
    await montar(t, PantallaMenu(j), tam: const Size(1280, 720));
    await foto(t, 'm1_menu_grande');
    await montar(t, PantallaMenu(j), tam: const Size(400, 800));
  });

  testWidgets('cada mundo muestra su mejor récord de estrellas y su tiempo', (t) async {
    final j = JuegoIguanas();
    j.progreso
      ..superados.addAll([1, 2])
      ..records[1] = (estrellas: 3, tiempo: 305)
      ..records[2] = (estrellas: 1, tiempo: 251);
    await montar(t, PantallaMundos(j), tam: const Size(1280, 600));
    await foto(t, 'm2_mundos_estrellas');
    // Empieza en la próxima por cumplir (la 3); al tocar un punto del mapa sale su ficha.
    expect(find.text('Misión 3 · La inundación'), findsOneWidget);
    expect(find.text('Aún sin récord'), findsOneWidget);
    await tocarPunto(t, 1);
    expect(find.text('Mi récord: 5:05'), findsOneWidget);
    await tocarPunto(t, 2);
    expect(find.text('Mi récord: 4:11'), findsOneWidget);
  });

  testWidgets('misiones: el carrusel mueve el mapa, da la vuelta, y abajo sale el récord mundial', (t) async {
    final j = JuegoIguanas()..nube = _NubeFalsa();
    j.progreso.superados.addAll([for (final n in niveles) if (n.numero < 14) n.numero]);
    j.progreso.records[9] = (estrellas: 2, tiempo: 240);
    await montar(t, PantallaMundos(j));
    await quieto(t);
    bool escogida(int n) => t.widget<Semantics>(find.ancestor(of: find.byKey(Key('punto_$n')), matching: find.byType(Semantics)).first).properties.selected!;
    // Todas las misiones tienen su lugar en el mapa, y ningún punto queda encima de otro.
    final centros = [for (final n in niveles) t.getCenter(find.byKey(Key('punto_${n.numero}')))];
    final mapa = t.getRect(find.byKey(const Key('mapa')));
    for (final (k, a) in centros.indexed) {
      expect(mapa.contains(a), isTrue, reason: 'misión ${k + 1}');
      for (final b in centros.skip(k + 1)) {
        expect((a - b).distance, greaterThan(26), reason: 'misión ${k + 1}');
      }
    }
    expect(escogida(14), isTrue);
    expect(find.text('Nadie lo tiene todavía. ¡Sé el primero!'), findsOneWidget);
    // La que sigue a la última es la primera.
    await t.tap(find.byTooltip('Misión siguiente'));
    await quieto(t);
    expect((escogida(1), escogida(14)), (true, false));
    expect(find.text('Pepe (¡eres tú!)'), findsOneWidget);
    // Arrastrando la ficha también.
    await t.fling(find.byType(PageView), const Offset(-200, 0), 1200);
    await quieto(t);
    expect(escogida(2), isTrue);
    expect(find.text('Rival'), findsOneWidget);
    expect(find.text('3:20'), findsOneWidget);
    // Un punto lejano: no se queda a medio camino.
    await tocarPunto(t, 9);
    expect(escogida(9), isTrue);
    expect(find.text('Mi récord: 4:00'), findsOneWidget);
    expect(find.textContaining('Sin conexión'), findsOneWidget);
    await tocarPunto(t, 1);
    await foto(t, 'm2_mapa');
    await montar(t, PantallaMundos(j), tam: const Size(400, 800));
    await foto(t, 'm2_mapa_parado');
    expect(find.text('Misión 1 · La cueva ruidosa'), findsOneWidget, reason: 'al girar la pantalla sigue en la misma');
    await montar(t, PantallaMundos(j), tam: const Size(640, 320));
    await foto(t, 'm2_mapa_chico');
    expect(t.takeException(), isNull);
  });

  testWidgets('los mundos 2, 3 y 4 empiezan con candado y se abren al completar el anterior', (t) async {
    final j = JuegoIguanas();
    await montar(t, PantallaMundos(j));
    await foto(t, 'm2_mundos');
    expect(find.textContaining('llenó de cornetas'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('mapa')), matching: find.byIcon(Icons.lock)), findsNWidgets(niveles.length - 1));
    expect(find.text('Comenzar'), findsOneWidget);
    await tocarPunto(t, 2);
    expect(find.textContaining('iguanas salvajes'), findsOneWidget, reason: 'bloqueado también se describe');
    expect(find.text('Comenzar'), findsNothing);
    await foto(t, 'm2_mundos_candado');
    j.progreso.superar(1, 400);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Comenzar'), findsOneWidget);
    expect(j.progreso.xp, 400);
    expect(j.progreso.abierto(1), isTrue);
    expect(j.progreso.abierto(3), isFalse);
    await montar(t, PantallaMundos(j), tam: const Size(640, 320));
    await tocarPunto(t, 4);
    expect(find.textContaining('centros de acopio'), findsOneWidget);
    await foto(t, 'm2_mundo4');
    await montar(t, PantallaMundos(j), tam: const Size(400, 800));
    await montar(t, PantallaMundos(j), tam: const Size(1280, 720));
    await foto(t, 'm2_mundos_grande');
  });

  testWidgets('la tienda vende, pone y quita', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso
      ..mangos = 350
      ..xp = 1000;
    await montar(t, PantallaTienda(j));
    // Todas las secciones se leen sin correr la fila.
    for (final n in ['Ropa', 'Rostro', 'Accesorios', 'Armas', 'Power', 'Mascotas', 'Super']) {
      expect(t.getRect(find.text(n)).right, lessThanOrEqualTo(t.view.physicalSize.width / t.view.devicePixelRatio), reason: n);
    }
    await tocar(t, 'policia');
    await t.pump(const Duration(milliseconds: 300));
    await foto(t, 'm3_tienda_ropa');
    await t.tap(confirmar);
    await t.pump();
    expect(p.mangos, 140);
    expect(p.puesto[Ranura.traje], 'policia');
    // Lo premium se paga con XP: sin la XP que cuesta no se lo lleva, y no gasta mangos.
    await tocar(t, 'sam_rojo');
    await t.tap(confirmar);
    await t.pump();
    expect(p.puesto[Ranura.traje], 'policia');
    expect((p.mangos, p.xp), (140, 1000));
    expect(find.textContaining('Te faltan 1800 XP'), findsOneWidget);
    await foto(t, 'm3_tienda_faltan');
    await tocar(t, 'original');
    await t.tap(confirmar);
    await t.pump();
    expect(p.puesto, isEmpty);
    expect(p.tiene(articulo('policia')!), isTrue, reason: 'lo comprado se conserva');
    for (final n in ['Accesorios', 'Power']) {
      await t.tap(find.text(n), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      if (n == 'Power') {
        await tocar(t, 'rayo3');
        await t.pump(const Duration(milliseconds: 250));
      }
      await foto(t, 'm3_tienda_${n.split(' ').first.toLowerCase()}');
    }
    await montar(t, PantallaTienda(j), tam: const Size(640, 320));
    await montar(t, PantallaTienda(j), tam: const Size(400, 800));
    await montar(t, PantallaTienda(j), tam: const Size(1280, 720));
    await foto(t, 'm3_tienda_grande');
  });

  testWidgets('las mascotas se compran y se escogen en la tienda', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso
      ..mangos = 9000
      ..xp = 3500;
    await montar(t, PantallaTienda(j));
    await t.tap(find.text('Mascotas'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await foto(t, 'm3_tienda_mascotas');
    await t.tap(find.byKey(const Key('pet_michu')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(confirmar);
    await t.pump();
    expect(p.mascota, 'michu');
    expect((p.xp, p.mangos), (1400, 9000), reason: 'las mascotas se pagan con XP');
    await foto(t, 'm3_tienda_michu');
    // Sin mangos, Tsunami no se viene; Michu sigue de compañero.
    await t.tap(find.byKey(const Key('pet_tsunami')));
    await t.pump(const Duration(milliseconds: 3300));
    await foto(t, 'm3_tienda_tsunami');
    await t.tap(confirmar);
    await t.pump();
    expect(p.mascota, 'michu');
    expect(p.tieneMascota('tsunami'), isFalse);
    // Se puede dejar en casa, y sigue siendo del jugador.
    await t.tap(find.byKey(const Key('pet_michu')));
    await t.pump();
    await t.tap(confirmar);
    await t.pump();
    expect(p.mascota, '');
    expect(p.tieneMascota('michu'), isTrue);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('el rostro se personaliza en la tienda: peinado, ojos, nariz y boca', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso..mangos = 300;
    await montar(t, PantallaTienda(j));
    await t.tap(find.text('Rostro'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await foto(t, 'm3_tienda_rostro');
    for (final id in ['peinado_rizos', 'ojos_grandes_m', 'ojocol_verde_m', 'boca_riendo_m']) {
      await tocar(t, id);
      await t.tap(confirmar);
      await t.pump();
    }
    final a = vestir(p.puesto);
    expect((a.peinado, a.ojos, a.ojoColor, a.boca), ('rizos', 'grandes', 0x3f9a4a, 'riendo'));
    expect(p.mangos, 300 - 40 - 35 - 30 - 35);
    await foto(t, 'm3_tienda_rostro_listo');
    // La niña tiene sus propios peinados.
    expect(catalogo.where((a) => a.ranura == Ranura.peinado && a.para(true)).map((a) => a.id), containsAll(['peinado_cola', 'peinado_trenza']));
    expect(catalogo.where((a) => a.ranura == Ranura.peinado && a.para(false)).map((a) => a.id), isNot(contains('peinado_cola')));
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('los superpoderes se compran y se escogen en la tienda', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso
      ..mangos = 9000
      ..xp = 4500
      ..bombillos = 50;
    await montar(t, PantallaTienda(j));
    await t.tap(find.text('Super'), warnIfMissed: false);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    await foto(t, 'm3_tienda_super');
    await t.tap(find.byKey(const Key('super_invisible')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(confirmar);
    await t.pump();
    expect(p.superpoder, 'invisible');
    expect((p.bombillos, p.xp, p.mangos), (0, 4500, 9000), reason: 'los superpoderes se pagan con créditos');
    // Sin créditos, la tormenta no se compra; sigue llevando Invisible.
    await t.tap(find.byKey(const Key('super_tormenta')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(confirmar);
    await t.pump();
    expect(p.superpoder, 'invisible');
    expect(p.tieneSuper('tormenta'), isFalse);
    expect(find.textContaining('Te faltan 60 créditos'), findsOneWidget);
    // Se deja de llevar, y sigue siendo del jugador.
    await t.tap(find.byKey(const Key('super_invisible')));
    await t.pump();
    await t.tap(confirmar);
    await t.pump();
    expect(p.superpoder, '');
    expect(p.tieneSuper('invisible'), isTrue);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('la primera vez se crea el perfil: niño o niña, y un nombre solo de letras', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso;
    await montar(t, PantallaPerfil(j), tam: const Size(800, 400));
    await foto(t, 'm0_perfil');
    final listo = find.byKey(const Key('guardar_perfil'));
    expect(t.widget<ButtonStyleButton>(listo).onPressed, isNull, reason: 'sin nombre ni sexo no se puede');
    // Ni números ni símbolos, y como mucho 15.
    await t.enterText(find.byKey(const Key('nombre')), 'Ana123! María#');
    await t.pump();
    expect(find.text('Ana María'), findsNWidgets(3), reason: 'en el campo y debajo de cada personaje');
    await t.enterText(find.byKey(const Key('nombre')), 'Mariangelinasofi');
    await t.pump();
    expect(find.text('Mariangelinasof'), findsNWidgets(3));
    await t.enterText(find.byKey(const Key('nombre')), 'Ana María');
    await t.pump();
    await t.tap(find.byKey(const Key('sexo_f')));
    await t.pump(const Duration(milliseconds: 300));
    await foto(t, 'm0_perfil_nina');
    await t.tap(listo);
    await t.pump();
    expect((p.nombre, p.sexo, p.nina), ('Ana María', 'f', true));
    await montar(t, PantallaPerfil(j), tam: const Size(400, 800));
    await foto(t, 'm0_perfil_alto');
    await montar(t, PantallaMenu(j), tam: const Size(1280, 720));
    expect(find.text('Ana María'), findsOneWidget, reason: 'el menú muestra el personaje y su nombre');
    await foto(t, 'm1_menu_nina');
  });

  test('el nombre: solo letras y un espacio entre palabras, hasta 15', () {
    for (final n in ['Ana', 'José', 'Ana María', 'Ñandú', 'Mariangelinasof']) {
      expect(nombreValido(n), isTrue, reason: n);
    }
    for (final n in ['', ' Ana', 'Ana ', 'Ana  Luz', 'Ana1', 'R2D2', 'Ana!', 'Ana-Luz', 'Mariangelinasofi']) {
      expect(nombreValido(n), isFalse, reason: n);
    }
  });

  testWidgets('la niña solo ve y usa cosas de niña, y el niño solo de niño', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso
      ..mangos = 500
      ..xp = 2000;
    expect(p.guardarPerfil('Ana', 'f'), isTrue);
    expect(p.adquirir(articulo('policia')!), isFalse, reason: 'el uniforme de niño no es para ella');
    expect(p.adquirir(articulo('ves_amarillo')!), isTrue);
    expect(p.adquirir(articulo('car_rosa')!), isTrue);
    expect(p.adquirir(articulo('fuego1')!), isTrue, reason: 'los poderes son de los dos');
    expect(vestir(p.puesto, nina: true).falda, 0xffc830);
    await montar(t, PantallaTienda(j), tam: const Size(1280, 720));
    expect(find.byKey(const Key('art_ves_amarillo')), findsOneWidget);
    expect(find.byKey(const Key('art_policia')), findsNothing);
    expect(find.byKey(const Key('art_original')), findsNothing);
    expect(find.text('Ropa'), findsOneWidget);
    await tocar(t, 'ves_princesa');
    await t.pump(const Duration(milliseconds: 300));
    await foto(t, 'm3_tienda_nina');
    await t.tap(find.text('Accesorios'));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('art_car_dorada')), findsOneWidget);
    expect(find.byKey(const Key('art_cas_vikingo')), findsNothing);
    await foto(t, 'm3_tienda_nina_accesorios');
    // Pasa a niño: se quita lo de niña, pero lo comprado sigue siendo suyo.
    p.guardarPerfil('Ana', 'm');
    expect(p.puesto.values, ['fuego1']);
    expect(p.tiene(articulo('ves_amarillo')!), isTrue);
    expect(vestir({Ranura.traje: 'ves_amarillo'}).falda, isNull, reason: 'aunque se lo pongan, al niño no se le ve');
    for (final a in catalogo) {
      expect(a.sexo, anyOf('m', 'f', ''));
      if (a.seccion == Seccion.power) expect(a.sexo, '');
    }
    expect(catalogo.where((a) => a.sexo == 'f' && a.seccion == Seccion.ropa).length, greaterThan(15));
    expect(catalogo.where((a) => a.sexo == 'f' && a.seccion == Seccion.accesorios).length, greaterThan(15));
  });

  testWidgets('truco de pruebas: dejar presionado Confirmar 5 s lo regala; un toque no', (t) async {
    final j = JuegoIguanas();
    final p = j.progreso..mangos = 0;
    await montar(t, PantallaTienda(j));
    await tocar(t, 'sam_rojo');
    // Soltar antes de los 5 s: no se regala (y sin mangos no se compra).
    var g = await t.startGesture(t.getCenter(confirmar));
    await t.pump(const Duration(seconds: 4));
    await g.up();
    await t.pump();
    expect(p.tiene(articulo('sam_rojo')!), isFalse);
    g = await t.startGesture(t.getCenter(confirmar));
    await t.pump(const Duration(seconds: 6));
    await g.up();
    await t.pump();
    expect(p.tiene(articulo('sam_rojo')!), isTrue);
    expect(p.mangos, 0, reason: 'gratis');
    await t.pump(const Duration(seconds: 4));
  });

  test('lo especial se paga con XP, los superpoderes y la Supernova con créditos, y cuesta varias misiones', () {
    final p = Progreso()
      ..mangos = 100000
      ..xp = 0
      ..bombillos = 0;
    expect(articulo('fuego3')!.moneda, Moneda.creditos);
    expect(articulo('fuego3')!.precio, 150);
    for (final a in catalogo.where((a) => a.precio > 0)) {
      expect(a.conXp, !a.conCreditos && (a.premium || a.seccion == Seccion.power), reason: a.id);
      // Una misión da entre 80 y 160 mangos, unos 400 a 700 de XP y hasta unos 10 créditos.
      switch (a.moneda) {
        case Moneda.xp:
          // Los objetos de espalda premium bajaron un 70 %: el más barato (el cohete) cuesta 735.
          expect(a.precio, greaterThanOrEqualTo(700), reason: a.id);
          expect(p.adquirir(a), isFalse, reason: 'sin XP no se compra ${a.id}, aunque sobren mangos');
        case Moneda.creditos:
          expect(p.adquirir(a), isFalse, reason: 'sin créditos no se compra ${a.id}');
        case Moneda.mangos:
          expect(a.precio, inInclusiveRange(15, 700), reason: a.id);
      }
    }
    expect(p.adquirirMascota(mascotas.first), isFalse);
    expect(p.adquirirSuper(superpoderes.first), isFalse);
    expect(p.mangos, 100000);
    for (final m in mascotas) {
      expect(m.precio, greaterThanOrEqualTo(2000));
    }
    expect({for (final s in superpoderes) s.id: s.precio}, {'invisible': 50, 'tormenta': 60, 'iman': 10, 'regenera': 30, 'salto': 40});
    p.bombillos = 10;
    expect(p.adquirirSuper(superpoderes.firstWhere((s) => s.id == 'iman')), isTrue);
    expect(p.bombillos, 0);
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

  test('los artículos no se repiten, tienen precio y los premium cuestan más (en la misma moneda)', () {
    expect({for (final a in catalogo) a.id}, hasLength(catalogo.length));
    for (final r in Ranura.values) {
      // La Supernova va con créditos: no se compara con los precios en XP.
      final l = catalogo.where((a) => a.ranura == r && a.precio > 0 && !a.conCreditos);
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

  testWidgets('al abrir el juego: la introducción en dos páginas, y "No volver a mostrar"', (t) async {
    SharedPreferences.setMockInitialValues({'nombre': 'Pepe', 'sexo': 'm'});
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global/events'), (_) async => null);
    Future<void> espera(int cuadros) async {
      for (var i = 0; i < cuadros; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    await t.pumpWidget(const Aplicacion());
    for (var i = 0; i < 60 && find.byType(PantallaConciencia).evaluate().isEmpty; i++) {
      await espera(5);
    }
    final j = t.widget<GameWidget<JuegoIguanas>>(find.byType(GameWidget<JuegoIguanas>)).game!;
    expect(find.byType(PantallaConciencia), findsOneWidget);
    expect(j.sonido.pista, musicaConciencia);
    // Página 1: los problemas, sin deslizar (no hay nada que se desplace).
    expect(find.text('Minería ilegal'), findsOneWidget);
    expect(find.text('Mares contaminados'), findsOneWidget);
    final vertical = find.descendant(
      of: find.byType(PantallaConciencia),
      matching: find.byWidgetPredicate((w) => w is Scrollable && axisDirectionToAxis(w.axisDirection) == Axis.vertical),
    );
    expect(vertical, findsNothing);
    await t.tap(find.text('Siguiente'));
    await espera(15);
    // Página 2: el llamado; "¡Entendido!" va al menú.
    expect(find.text('Sé parte de la solución'), findsOneWidget);
    await t.tap(find.text('No volver a mostrar'));
    await espera(2);
    await t.tap(find.text('¡Entendido!'));
    await espera(4);
    expect(find.byType(PantallaConciencia), findsNothing);
    expect(j.overlays.isActive('menu'), isTrue);
    expect(j.sonido.pista, musicaMenu);
    expect(j.progreso.sinIntro, isTrue);
    expect((await SharedPreferences.getInstance()).getBool('sinIntro'), isTrue);
    // Sigue a mano desde "Cómo jugar"; y "Saltar intro" vuelve directo al menú.
    j.verIntro();
    await espera(4);
    expect(find.byType(PantallaConciencia), findsOneWidget);
    await t.tap(find.text('Saltar intro'));
    await espera(4);
    expect(find.byType(PantallaConciencia), findsNothing);
    await t.pumpWidget(const SizedBox());
    // Que terminen los temporizadores que quedaron (sonidos, la nube).
    await t.pump(const Duration(seconds: 30));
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
      ..sumarMangos(400)
      ..superar(1, 1800)
      ..adquirir(articulo('policia')!)
      ..adquirir(articulo('rayo2')!);
    expect(a.canjearXp(), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final b = JuegoIguanas().progreso;
    await b.cargar();
    // El uniforme se paga con mangos y el poder con XP.
    expect((b.mangos, b.xp, b.bombillos), (400 - 210 + 10, 1800 - 1050 - 100, 8));
    expect(b.puesto, {Ranura.traje: 'policia', Ranura.poder: 'rayo2'});
    expect(b.abierto(2), isTrue);
    expect(b.compras, {'iman'});
  });
}
