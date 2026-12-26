// El Impostor en la pantalla de verdad: la entrada, escoger, la práctica completa por fuera y una sala. Genera
// build/capturas/im_*.png.
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/impostor/reglas.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:iguana/boxeo/pantalla_inicio.dart';
import 'package:iguana/boxeo_conexion.dart';
import 'package:iguana/duelo.dart';
import 'package:shared_preferences/shared_preferences.dart';

final borde = GlobalKey();

Future<void> prepara(WidgetTester t) async {
  await t.runAsync(() async {
    final raiz = File(Platform.resolvedExecutable).parent.path;
    for (final (f, l) in [('C:/Windows/Fonts/segoeuib.ttf', 'Segoe UI'), ('C:/Windows/Fonts/segoeuib.ttf', 'Roboto'), ('$raiz/../../../../cache/artifacts/material_fonts/MaterialIcons-Regular.otf', 'MaterialIcons'), ('$raiz/../../material_fonts/MaterialIcons-Regular.otf', 'MaterialIcons')]) {
      if (File(f).existsSync()) await (FontLoader(l)..addFont(File(f).readAsBytes().then((b) => b.buffer.asByteData()))).load();
    }
  });
  t.view
    ..physicalSize = const Size(1600, 720)
    ..devicePixelRatio = 2;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({'boxeo_apodo': 'Manos de acero'});
}

Widget app(Widget w) => RepaintBoundary(key: borde, child: MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(fontFamily: 'Segoe UI', brightness: Brightness.dark), home: w));

Future<void> foto(WidgetTester t, String n) => t.runAsync(() async {
  final im = await (borde.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
  Directory('build/capturas').createSync(recursive: true);
  File('build/capturas/im_$n.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  im.dispose();
});

Future<void> hasta(WidgetTester t, bool Function() f) async {
  for (var i = 0; i < 200 && !f(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump(const Duration(milliseconds: 16));
  }
  expect(f(), isTrue);
}

Future<void> pasa(WidgetTester t, double s) async {
  for (var i = 0.0; i < s; i += .05) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void pon(Boxeador b, double x, double z, int piso, [double giro = 0]) => b
  ..x = x
  ..z = z
  ..giro = giro
  ..vx = 0
  ..vz = 0
  ..accion = Accion.libre
  ..alto = alturaDePiso(x, z, piso);

void main() {
  testWidgets('la entrada tiene las tres, y se abre el Impostor', (t) async {
    await prepara(t);
    await t.pumpWidget(app(PantallaInicio(sonido: false, impostor: ConexionDuelo(RedLocal(ServidorLocal(), 'a'), nombre: 'x').impostor)));
    for (var i = 0; i < 12; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await foto(t, '0_entrada');
    await t.tap(find.byKey(const Key('modo_impostor')));
    await t.pump();
    await hasta(t, () => find.byType(PantallaImpostor).evaluate().isNotEmpty);
    await t.pump(const Duration(seconds: 1));
    await hasta(t, () => find.byType(CircularProgressIndicator).evaluate().isEmpty);
    expect(find.byKey(const Key('impostor_practicar')), findsOneWidget);
    expect(find.byKey(const Key('boxeo_practicar')), findsNothing);
    await foto(t, '1_escoger');
    await t.tap(find.byKey(const Key('impostor_codigo')));
    await pasa(t, .5);
    await foto(t, '2_codigo');
    await t.tap(find.byKey(const Key('sala_crear')));
    await pasa(t, .5);
    await hasta(t, () => find.byKey(const Key('sala_codigo')).evaluate().isNotEmpty);
    await pasa(t, .2);
    expect(find.textContaining('(tú)'), findsOneWidget);
    await foto(t, '3_sala');
    // Solo no se puede; con otro, se completa con máquinas.
    expect(find.text('Completar con 5 máquinas'), findsOneWidget);
    await t.tap(find.byKey(const Key('sala_salir')));
    await pasa(t, .5);
    expect(find.byKey(const Key('impostor_practicar')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    expect(t.takeException(), isNull);
  });

  for (final malo in const [false, true]) {
    testWidgets('una partida de práctica, de ${malo ? 'impostor' : 'vecino'}', (t) async {
      final q = malo ? 'i' : 'v';
      await prepara(t);
      final llave = GlobalKey<PantallaImpostorState>();
      await t.pumpWidget(app(PantallaImpostor(key: llave, sonido: false)));
      await hasta(t, () => find.byType(CircularProgressIndicator).evaluate().isEmpty);
      final s = List.generate(99, (i) => i).firstWhere((s) => (impostorDe(6, s) == 0) == malo);
      await t.runAsync(() async => llave.currentState!.practicar(semilla: s));
      await hasta(t, () => find.byKey(const Key('palanca')).evaluate().isNotEmpty);
      final k = llave.currentState!.combate! as CombateImpostor, yo = k.yo;
      expect(k.todos.length, 6);
      expect(k.soyImpostor, malo);
      await pasa(t, .6);
      expect(find.text(malo ? 'Eres el impostor' : 'Eres un vecino'), findsOneWidget);
      await foto(t, '${q}0_papel');
      k.cambiarFase(Fase.pelea, 1, 70);
      await pasa(t, .3);
      // Todos en la calle, de espaldas a la cámara, con bolsos llenos y vacíos.
      void calle() {
        pon(yo, .2, 1.6, 0, 0);
        for (final (i, b) in k.otros.indexed) {
          pon(b, -2.0 + 1.05 * i, 3.9 + .5 * (i % 2), 0, i.isEven ? 0 : 2.6);
        }
      }

      k.gemas[0].enElBolso(k.otros[0].puesto);
      k.gemas[1].enElBolso(k.otros[2].puesto);
      k.gemas[2].enElBolso(yo.puesto);
      k.gemas[3].enElPiso(1.2, 2.6, 0);
      k.gemas[4].enElPiso(-.9, 2.8, 0);
      k.gemas[5].enElPiso(2.2, 3.4, 0);
      for (var i = 0; i < 14; i++) {
        calle();
        await t.pump(const Duration(milliseconds: 40));
      }
      await foto(t, '${q}1_calle');
      // El cofre, en el garage.
      for (var i = 0; i < 20; i++) {
        calle();
        pon(yo, 2.9, 10.75, 0, pi - .1);
        await t.pump(const Duration(milliseconds: 40));
      }
      await foto(t, '${q}2_cofre');
      for (var i = 0; i < 12; i++) {
        calle();
        pon(yo, 3.05, 9.9, 0, pi);
        await t.pump(const Duration(milliseconds: 40));
      }
      expect(find.text('GUARDAR'), findsOneWidget);
      await foto(t, '${q}3_guardar');
      await t.tap(find.byKey(const Key('fabrica')));
      await t.pump(const Duration(milliseconds: 100));
      expect(k.enElCofre, greaterThan(0));
      expect(find.byKey(const Key('especial')), malo ? findsOneWidget : findsNothing);
      // El de la misión, en la esquina de arriba a la derecha.
      final esquina = t.getCenter(find.byKey(const Key('papel')));
      expect(esquina.dx, greaterThan(740));
      expect(esquina.dy, lessThan(90));
      await t.tap(find.byKey(const Key('papel')));
      await pasa(t, .2);
      expect(find.byKey(const Key('mi_papel')), findsOneWidget);
      await t.tapAt(const Offset(400, 180));
      await pasa(t, .2);
      expect(find.byKey(const Key('mi_papel')), findsNothing);
      if (malo) {
        k.restante = 60;
        final v = k.otros[1];
        for (final b in k.otros) {
          pon(b, -25, -1, 0);
        }
        pon(yo, .2, 1.6, 0, pi / 2);
        pon(v, 1.1, 1.6, 0, -pi / 2);
        await t.pump(const Duration(milliseconds: 120));
        await foto(t, 'i4_especial');
        await t.tap(find.byKey(const Key('especial')));
        await t.pump(const Duration(milliseconds: 100));
        expect(k.faltaEspecial, greaterThan(55));
      }
      if (!malo) {
        // Tumbado: con la barra llena, se le dice cuánto falta.
        k.derribar(yo, conConteo: true);
        for (var i = 0; i < 60 && yo.levanta < 1 && yo.accion == Accion.caido; i++) {
          k.empujon(yo);
          await t.pump(const Duration(milliseconds: 50));
        }
        await pasa(t, .2);
        expect(find.textContaining('te paras en'), findsOneWidget);
        await foto(t, 'v4_piso');
        yo.accion = Accion.libre;
      }
      // La votación.
      k.restante = .02;
      await pasa(t, .3);
      expect(k.votando, isTrue);
      expect(find.byKey(const Key('votacion')), findsOneWidget);
      final o = k.otros.lastWhere((b) => !b.fuera);
      await t.tap(find.byKey(Key('voto_${o.puesto}')));
      await t.pump(const Duration(milliseconds: 50));
      await t.tap(find.byKey(const Key('frase_0')));
      await pasa(t, 1);
      await foto(t, '${q}5_votacion');
      await t.tap(find.byKey(const Key('votar')));
      await pasa(t, .2);
      expect(k.votos[yo.puesto], o.puesto);
      for (var i = 0; i < 400 && k.veredicto == null; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.pump(const Duration(milliseconds: 200));
      await foto(t, '${q}6_veredicto');
      if (k.fase != Fase.fin && !yo.fuera) {
        for (var i = 0; i < 200 && k.fase == Fase.descanso; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
      }
      for (var i = 0; i < 40000 && k.fase != Fase.fin; i++) {
        if (k.fase == Fase.pelea && k.restante > 1) k.restante = 1;
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(k.fin, isNotNull);
      await pasa(t, 2.2);
      await foto(t, '${q}8_final');
      expect(find.textContaining('El impostor era'), findsOneWidget);
      await t.tap(find.byKey(const Key('boxeo_otra')));
      await pasa(t, .5);
      expect(find.byKey(const Key('impostor_practicar')), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  testWidgets('al que matan sigue mirando a los demás', (t) async {
    await prepara(t);
    final llave = GlobalKey<PantallaImpostorState>();
    await t.pumpWidget(app(PantallaImpostor(key: llave, sonido: false)));
    await hasta(t, () => find.byType(CircularProgressIndicator).evaluate().isEmpty);
    await t.runAsync(() async => llave.currentState!.practicar(semilla: List.generate(99, (i) => i).firstWhere((s) => impostorDe(6, s) != 0)));
    await hasta(t, () => find.byKey(const Key('palanca')).evaluate().isNotEmpty);
    final k = llave.currentState!.combate! as CombateImpostor;
    k.cambiarFase(Fase.pelea, 1, 90);
    await pasa(t, .3);
    k.noquear(k.yo);
    await pasa(t, 5);
    expect(k.fase, Fase.pelea);
    expect(find.byKey(const Key('mirando')), findsOneWidget);
    expect(find.byKey(const Key('palanca')), findsNothing);
    final antes = (find.byKey(const Key('mirando')).evaluate().single.widget as Text).data;
    await t.tap(find.byKey(const Key('mira_despues')));
    await pasa(t, .8);
    expect((find.byKey(const Key('mirando')).evaluate().single.widget as Text).data, isNot(antes));
    await foto(t, 'm7_mirando');
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
