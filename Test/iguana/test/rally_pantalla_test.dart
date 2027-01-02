// Las pantallas del Rally: menú, sala y una carrera de práctica con sus controles. Guarda fotos en build/capturas/ra_*.png.
import 'dart:math';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/pantalla_inicio.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/rally/carrera.dart';
import 'package:iguana/rally/controles.dart';
import 'package:iguana/rally/motor.dart';
import 'package:iguana/rally/pantalla_rally.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/fantasma.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/records.dart';
import 'package:iguana/rally/reglas.dart';
import 'package:iguana/rally_conexion.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MotorMudo implements Motor {
  int mensajes = 0, cuadros = 0;
  bool cerrado = false, esBasico = false, aliviado = false;
  double fps = 60;
  bool? light;
  int alto = 0, conPolvo = 0, autos = 0;
  double sombra = 0;
  final tamanos = <int>[];
  @override
  Future<bool> basico() async => esBasico;
  @override
  void alivia() => aliviado = true;
  @override
  Future<int?> abrir(int an, int al, {bool liviano = false, bool light = false, bool ultra = false}) async {
    this.light = light;
    alto = al;
    return 1;
  }

  @override
  void poner(Uint8List m) => mensajes++;
  @override
  void cuadro(Cuadro c) {
    cuadros++;
    autos = c.f[31].toInt();
    sombra = c.f[41];
    if (c.particulas > 0) conPolvo++;
  }

  @override
  void tamano(int an, int al) => tamanos.add(al);
  @override
  void suena(String cual, double fuerza) {}
  @override
  void siguen(List<(String, double, double)> sonidos) {}
  final dicho = <String>[];
  @override
  void dice(String frase) => dicho.add(frase);
  @override
  Future<(double, double)> medir() async => (fps, 5.0);
  @override
  Future<void> cerrar() async => cerrado = true;
}

final _llave = GlobalKey();
Future<void> foto(WidgetTester t, String n) => t.runAsync(() async {
  final im = await (_llave.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.5);
  final d = await im.toByteData(format: ui.ImageByteFormat.png);
  Directory('build/capturas').createSync(recursive: true);
  File('build/capturas/ra_$n.png').writeAsBytesSync(d!.buffer.asUint8List());
});

Widget app(Widget w) => RepaintBoundary(key: _llave, child: MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(brightness: Brightness.dark, fontFamily: 'x'), home: w));

Future<void> preparar(WidgetTester t, Size s) async {
  SharedPreferences.setMockInitialValues({'boxeo_apodo': 'José'});
  t.view
    ..physicalSize = s
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.runAsync(() async {
    final f = File('C:/Windows/Fonts/arialbd.ttf').readAsBytesSync();
    await (FontLoader('x')..addFont(Future.value(ByteData.sublistView(f)))).load();
    await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
}

Future<void> imagenes(WidgetTester t) async {
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await t.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final (n, s) in [('ancho', const Size(915, 412)), ('chico', const Size(720, 360))]) {
    testWidgets('menú principal y menú del Rally ($n)', (t) async {
      await preparar(t, s);
      await t.pumpWidget(app(PantallaInicio(sonido: false, rally: (_) => const PantallaRally(sonido: false))));
      await imagenes(t);
      await foto(t, 'inicio_$n');
      await t.tap(find.byKey(const Key('modo_rally')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await imagenes(t);
      // Solo se desliza la fila de autos, y de lado.
      expect(t.widget<SingleChildScrollView>(find.descendant(of: find.byType(PantallaRally), matching: find.byType(SingleChildScrollView))).scrollDirection, Axis.horizontal);
      // Solo en este menú el primer auto se llama Rayo FX.
      expect(find.text('Rayo FX'), findsOneWidget);
      expect(find.text('El Chucho'), findsNothing);
      await foto(t, 'practica_$n');
      for (var i = 0; i < 5; i++) {
        await t.tap(find.byKey(const Key('Empezar en+')));
        await t.pump();
      }
      expect(find.textContaining('Niza'), findsOneWidget);
      await t.tap(find.byKey(const Key('Etapas-')));
      await t.tap(find.byKey(const Key('rally_en_linea')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('CREAR SALA'), findsOneWidget);
      // Todo cabe en la pantalla.
      for (final x in ['CREAR SALA', 'BUSCAR', 'CÓDIGO']) {
        final r = t.getRect(find.text(x));
        expect(Offset.zero & s, predicate<Rect>((p) => p.contains(r.topLeft) && p.contains(r.bottomRight)), reason: x);
      }
      await foto(t, 'menu_$n');
      // Con varias etapas salen al azar; con una sola se escoge cuál.
      expect(find.byKey(const Key('Pista+')), findsNothing);
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byKey(const Key('Etapas-')));
        await t.pump();
      }
      expect(find.byKey(const Key('Pista+')), findsOneWidget);
      expect(find.textContaining('Niza'), findsOneWidget);
      for (final x in ['CREAR SALA', 'BUSCAR', 'CÓDIGO']) {
        final r = t.getRect(find.text(x));
        expect(Offset.zero & s, predicate<Rect>((p) => p.contains(r.topLeft) && p.contains(r.bottomRight)), reason: x);
      }
      await foto(t, 'menu_una_$n');
      await t.tap(find.byKey(const Key('Etapas-')));
      await t.pump();
      expect(find.text('$maxEtapas'), findsOneWidget);
      // Sin conexión lo dice, y no se cae.
      await t.ensureVisible(find.text('BUSCAR'));
      await t.tap(find.text('BUSCAR'));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Puedes practicar sin internet'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.tap(find.byKey(const Key('rally_volver')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('modo_rally')), findsOneWidget);
    });
  }

  testWidgets('la sala: código, colores y empezar', (t) async {
    await preparar(t, const Size(800, 360));
    final sv = ServidorLocal(), motores = <MotorMudo>[];
    await t.pumpWidget(app(PantallaRally(red: ConexionRallyDuelo(RedLocal(sv, 'yo')), sonido: false, motor: () => (motores..add(MotorMudo())).last)));
    await t.pump();
    await t.tap(find.byKey(const Key('rally_en_linea')));
    await t.pump();
    await t.tap(find.text('CREAR SALA'));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    final cod = t.widget<Text>(find.byKey(const Key('rally_codigo'))).data!;
    expect(find.text('FALTA UN JUGADOR'), findsOneWidget);
    expect(find.text('El Chucho'), findsOneWidget);
    expect(find.text('Rayo FX'), findsNothing);
    final otro = await ConexionRallyDuelo(RedLocal(sv, 'otro')).entrar(cod, (apodo: 'Darianny', color: Color4.impreza));
    await t.pump(const Duration(milliseconds: 50));
    await t.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('Darianny'), findsOneWidget);
    await imagenes(t);
    await t.pump(const Duration(milliseconds: 300));
    await foto(t, 'sala');
    await t.ensureVisible(find.text('EMPEZAR CON 2'));
    await t.tap(find.text('EMPEZAR CON 2'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 60));
    }
    expect((await otro.empieza)!.corredores.length, 2);
    expect(find.byType(PantallaCarrera), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
    expect(motores.single.cerrado, true);
  });

  for (final si in [true, false]) {
    testWidgets('sala ${si ? 'solo con botones: el que tiene volante corre con botones, y conserva su volante' : 'normal: cada uno con su control'}', (t) async {
      await preparar(t, const Size(720, 360));
      SharedPreferences.setMockInitialValues({'rally_control': 'volante'});
      final sv = ServidorLocal();
      await t.pumpWidget(app(PantallaRally(red: ConexionRallyDuelo(RedLocal(sv, 'yo')), sonido: false, motor: MotorMudo.new)));
      await t.pump();
      expect(find.byKey(const Key('rally_solo_botones')), findsNothing);
      await t.tap(find.byKey(const Key('rally_en_linea')));
      await t.pump(const Duration(milliseconds: 300));
      if (si) await t.tap(find.byKey(const Key('rally_solo_botones')));
      await t.pump(const Duration(milliseconds: 300));
      if (si) await foto(t, 'menu_solo_botones');
      await t.tap(find.text('CREAR SALA'));
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await ConexionRallyDuelo(RedLocal(sv, 'otro')).entrar(t.widget<Text>(find.byKey(const Key('rally_codigo'))).data!, (apodo: 'Ana', color: Color4.impreza));
      await t.pump(const Duration(milliseconds: 50));
      await t.pump(const Duration(milliseconds: 50));
      if (si) await foto(t, 'sala_solo_botones');
      await t.tap(find.text('EMPEZAR CON 2'));
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 60));
      }
      expect(t.widget<PantallaCarrera>(find.byType(PantallaCarrera)).control, si ? Control.botones : Control.volante);
      expect((await SharedPreferences.getInstance()).getString('rally_control'), 'volante');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 20));
    });
  }

  testWidgets('los controles se escogen en el menú y quedan guardados', (t) async {
    await preparar(t, const Size(720, 360));
    await t.pumpWidget(app(const PantallaRally(sonido: false)));
    await t.pump();
    await t.tap(find.byKey(const Key('rally_controles')));
    await t.pump(const Duration(milliseconds: 400));
    for (final c in Control.values) {
      expect(find.byKey(Key('control_${c.name}')), findsOneWidget);
    }
    await foto(t, 'controles');
    await t.tap(find.byKey(const Key('control_volante')));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Control: Volante'), findsOneWidget);
    expect((await SharedPreferences.getInstance()).getString('rally_control'), 'volante');
    // El botón no tapa el menú.
    expect(t.getRect(find.byKey(const Key('rally_controles'))).overlaps(t.getRect(find.text('¡A CORRER!'))), false);
    await foto(t, 'menu_controles');
  });

  testWidgets('las notificaciones se ocultan solo mientras se corre, y piden permiso la primera vez', (t) async {
    await preparar(t, const Size(720, 360));
    var permitido = false;
    final pedidos = <String>[];
    const canal = MethodChannel('rally/silencio');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(canal, (c) async {
      if (c.method == 'permitido') return permitido;
      pedidos.add(c.method == 'pon' ? 'pon ${c.arguments}' : c.method);
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(canal, null));
    await t.pumpWidget(app(PantallaRally(sonido: false, motor: MotorMudo.new)));
    await t.pump();
    expect(find.text('Recibir mensajes: Sí'), findsOneWidget);
    await t.tap(find.byKey(const Key('rally_silencio')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Abrir ajustes'));
    await t.pump(const Duration(milliseconds: 400));
    expect(pedidos, ['ajustes']);
    // Se dio el permiso y se volvió al juego.
    permitido = true;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(find.text('Recibir mensajes: No'), findsOneWidget);
    await foto(t, 'menu_notificaciones');
    await t.tap(find.text('¡A CORRER!'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(pedidos.last, 'pon true');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    expect(pedidos.last, 'pon false');
  });

  for (final control in [Control.volante, Control.inclinar]) {
    testWidgets('en carrera se gira con ${control.nombre}', (t) async {
      await preparar(t, const Size(915, 412));
      var ms = 0;
      // De varios oyentes: cerrar uno de un solo oyente que nadie escuchó no termina nunca.
      final sensor = StreamController<double>.broadcast();
      addTearDown(sensor.close);
      final c = Carrera(corredores: const [Corredor('José', Color4.impreza)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms);
      await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: MotorMudo(), sonido: false, control: control, inclinacion: () => sensor.stream)));
      for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      Future<void> corre(double seg) async {
        for (var i = 0; i < seg * 30; i++) {
          ms += 33;
          await t.pump(const Duration(milliseconds: 33));
        }
      }

      await corre(4.5);
      expect(find.byKey(const Key('pedal_Derecha')), findsNothing);
      final gas = await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))), pointer: 50);
      if (control == Control.volante) {
        final dedo = await t.startGesture(const Offset(100, 330), pointer: 51);
        await corre(.3);
        expect(c.mandos.giro, 0);
        // Deslizar poco gira poco.
        await dedo.moveBy(const Offset(30, 0));
        await corre(.3);
        expect(c.mandos.giro, inInclusiveRange(.2, .6));
        // Fuera de su zona el dedo sigue mandando.
        await dedo.moveTo(const Offset(700, 40));
        await corre(.3);
        expect(c.mandos.giro, closeTo(1, .02));
        expect(c.mio.volante, greaterThan(.9));
        await foto(t, 'volante');
        // Para el otro lado basta devolverse un poco más que el tope.
        await dedo.moveBy(const Offset(-150, 0));
        await corre(.3);
        expect(c.mandos.giro, closeTo(-1, .02));
        await dedo.up();
      } else {
        sensor.add(2);
        await corre(.2);
        expect(c.mandos.giro, 0);
        sensor.add(14);
        await corre(.3);
        expect(c.mandos.giro, closeTo(.5, .01));
        await foto(t, 'inclinar');
        sensor.add(-60);
        await corre(.3);
        expect(c.mandos.giro, -1);
        sensor.add(0);
      }
      await corre(.3);
      expect(c.mandos.giro, closeTo(0, .02));
      expect(c.mandos.acelera, true);
      await gas.up();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('un teléfono lento corre igual que uno rápido', (t) async {
    Future<double> avanza(int ms) async {
      var hora = 0;
      final c = Carrera(corredores: const [Corredor('José', Color4.impreza)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => hora);
      await t.pumpWidget(app(PantallaCarrera(key: UniqueKey(), carrera: c, motor: MotorMudo(), sonido: false)));
      for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      Future<void> corre(int total) async {
        for (var i = 0; i < total ~/ ms; i++) {
          hora += ms;
          await t.pump(Duration(milliseconds: ms));
        }
      }

      await corre(4000);
      final gas = await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
      await corre(5000);
      final s = c.mio.s;
      await gas.up();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      return s;
    }

    await preparar(t, const Size(915, 412));
    // A 25 cuadros por segundo y a 4: el mismo camino recorrido.
    final rapido = await avanza(40), lento = await avanza(250);
    expect(rapido, greaterThan(Pista.salida + 50));
    expect(lento, closeTo(rapido, 4));
  });

  testWidgets('volver queda encima del freno, los pedales van separados, el turbo va a la izquierda sin pegarse a las flechas, y nada se tapa en una pantalla baja', (t) async {
    await preparar(t, const Size(720, 360));
    var ms = 0;
    final c = Carrera(corredores: const [Corredor('José', Color4.impreza)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms);
    await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: MotorMudo(), sonido: false)));
    for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    final volver = t.getRect(find.byKey(const Key('rally_reponer'))), turbo = t.getRect(find.byKey(const Key('pedal_Turbo')));
    final freno = t.getRect(find.byKey(const Key('pedal_Frenar'))), acelera = t.getRect(find.byKey(const Key('pedal_Acelerar')));
    expect(freno.top - volver.bottom, greaterThanOrEqualTo(18));
    expect(volver.center.dx, closeTo(freno.center.dx, 1));
    expect(acelera.left - freno.right, greaterThanOrEqualTo(30));
    // El turbo se alcanza con el pulgar izquierdo: centrado sobre las dos flechas, con un espacio de por medio.
    final der = t.getRect(find.byKey(const Key('pedal_Derecha'))), izq = t.getRect(find.byKey(const Key('pedal_Izquierda')));
    expect(turbo.right, lessThan(t.view.physicalSize.width * .5));
    expect(turbo.center.dx, closeTo((izq.center.dx + der.center.dx) / 2, 1));
    expect(der.top - turbo.bottom, inInclusiveRange(4, 30));
    expect(turbo.overlaps(izq), false);
    // Tocar el turbo no gira, y la flecha no enciende el turbo.
    final toque = await t.startGesture(turbo.center);
    await t.pump(const Duration(milliseconds: 33));
    expect(c.mandos.giro, 0);
    await toque.up();
    expect(volver.overlaps(t.getRect(find.byKey(const Key('rally_salir')))), false);
    expect(volver.top, greaterThan(0));
    for (var i = 0; i < 200; i++) {
      ms += 33;
      await t.pump(const Duration(milliseconds: 33));
    }
    // Un toque corto, medio segundo antes de que esté listo y en la orilla de su zona: sale igual, apenas se puede.
    Future<void> corre(int n) async {
      for (var i = 0; i < n; i++) {
        ms += 33;
        await t.pump(const Duration(milliseconds: 33));
      }
    }

    c.mio.recarga = .5;
    await t.tapAt(turbo.topLeft + const Offset(4, 4));
    await corre(3);
    expect(c.mio.turbo, 0);
    await corre(20);
    expect(c.mio.turbo, greaterThan(9));
    // Y uno mucho antes no se queda guardado.
    c.mio
      ..turbo = 0
      ..recarga = 3;
    await t.tapAt(turbo.center);
    await corre(110);
    expect((c.mio.turbo, c.mio.recarga), (0, 0));
    c.mio.ponerEn(c.mio.s + 30, 3);
    await t.tap(find.byKey(const Key('rally_reponer')));
    expect(c.mio.fantasma, greaterThan(0));
    await foto(t, 'volver');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  for (final (n, tam, letra) in [('chico', const Size(640, 360), 1.0), ('bajo', const Size(640, 320), 1.0), ('letra grande', const Size(806, 360), 1.35)]) {
    testWidgets('el turbo no tapa los nombres ($n)', (t) async {
      await preparar(t, tam);
      t.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      var ms = 0;
      final c = Carrera(corredores: const [Corredor('José Luis Mirand', Color4.impreza), Corredor('Yovanny', Color4.citroen, maquina: true), Corredor('Arnaldo Miranda', Color4.toyota, maquina: true), Corredor('Relámpago', Color4.chucho, maquina: true)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms);
      await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: MotorMudo(), sonido: false)));
      for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      for (var i = 0; i < 260; i++) {
        ms += 33;
        await t.pump(const Duration(milliseconds: 33));
      }
      final lista = t.getRect(find.byKey(const Key('rally_lista'))), turbo = t.getRect(find.byKey(const Key('pedal_Turbo')));
      expect(find.textContaining(' seg'), findsWidgets);
      expect(turbo.top - lista.bottom, greaterThanOrEqualTo(0));
      await foto(t, 'nombres_${n.replaceAll(' ', '_')}');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('en un teléfono que no alcanza: primero los efectos, luego el modo liviano, y la imagen nunca baja de 500 líneas', (t) async {
    await preparar(t, const Size(1640, 720));
    var ms = 0;
    final m = MotorMudo()..fps = 40;
    final c = Carrera(corredores: const [Corredor('José', Color4.impreza)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms);
    await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: m, sonido: false)));
    for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    Future<void> corre(double seg) async {
      for (var i = 0; i < seg * 30; i++) {
        ms += 33;
        await t.pump(const Duration(milliseconds: 33));
      }
    }

    await corre(16);
    expect(m.aliviado, true);
    // Con cuarenta cuadros ya no hace falta quitarle nitidez.
    expect(m.tamanos, isEmpty);
    m.fps = 15;
    await corre(30);
    expect(m.tamanos, isNotEmpty);
    expect(m.tamanos.last, greaterThanOrEqualTo(500));
    expect((await SharedPreferences.getInstance()).getBool('rally_liviano'), true);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('modo light: apagado al principio, se recuerda, y corre sin efectos y con menos puntos', (t) async {
    await preparar(t, const Size(1612, 720));
    t.view.devicePixelRatio = 2;
    Future<MotorMudo> corre(bool light) async {
      var ms = 0;
      final m = MotorMudo();
      final c = Carrera(corredores: const [Corredor('José', Color4.impreza)], yo: 0, etapasTotal: 1, semilla: 3, primera: 12, hora: () => ms);
      await t.pumpWidget(app(PantallaCarrera(key: UniqueKey(), carrera: c, motor: m, sonido: false, light: light)));
      for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      TestGesture? gas;
      for (var i = 0; i < 400; i++) {
        ms += 33;
        await t.pump(const Duration(milliseconds: 33));
        if (c.momento == Momento.corre) gas ??= await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
      }
      expect(c.mio.s, greaterThan(20));
      await gas?.up();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      return m;
    }

    await t.pumpWidget(app(const PantallaRally(sonido: false)));
    await imagenes(t);
    bool prendido() => t.widget<Switch>(find.byKey(const Key('rally_light'))).value;
    expect(prendido(), false);
    await foto(t, 'light_no');
    await t.tap(find.byKey(const Key('rally_light')));
    await t.pump(const Duration(milliseconds: 400));
    expect(prendido(), true);
    await foto(t, 'light_si');
    expect((await SharedPreferences.getInstance()).getBool('rally_light'), true);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app(const PantallaRally(sonido: false)));
    await t.pump(const Duration(milliseconds: 400));
    expect(prendido(), true);

    final normal = await corre(false), light = await corre(true);
    expect((normal.light, normal.alto), (false, 720));
    expect(normal.conPolvo, greaterThan(0));
    // Del polvo queda la nube espesa del camino.
    expect((light.light, light.alto), (true, 480));
    expect(light.conPolvo, greaterThan(0));
    // Apagarlo después lo deja todo como estaba: no se guarda nada más.
    expect((await SharedPreferences.getInstance()).getBool('rally_liviano'), null);
  });

  for (final (n, s) in [('ancho', const Size(915, 412)), ('chico', const Size(720, 360)), ('mini', const Size(640, 360))]) {
    testWidgets('Ultra light ($n): se recuerda, reemplaza al modo light, y se corre sin ver rivales ni notas', (t) async {
      await preparar(t, s);
      final motores = <MotorMudo>[];
      Widget menu() => app(PantallaRally(key: UniqueKey(), sonido: false, motor: () => (motores..add(MotorMudo())).last));
      bool va(String k) => t.widget<Switch>(find.byKey(Key(k))).value;
      Future<void> toca(String k) async {
        await t.tap(find.byKey(Key(k)));
        await t.pump(const Duration(milliseconds: 400));
      }

      await t.pumpWidget(menu());
      await imagenes(t);
      expect((va('rally_ultra'), va('rally_light')), (false, false));
      await toca('rally_light');
      // Sin el código secreto no se prende.
      Future<void> codigo(String? c) async {
        await toca('rally_ultra');
        expect(find.byKey(const Key('rally_codigo_ultra')), findsOneWidget);
        if (c == null) {
          await t.tap(find.text('Cancelar'));
        } else {
          await t.enterText(find.byKey(const Key('rally_codigo_ultra')), c);
          if (c == 'Arnaldo') await foto(t, 'codigo_ultra_$n');
          await t.tap(find.byKey(const Key('rally_codigo_ok')));
        }
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('rally_codigo_ultra')), findsNothing);
      }

      for (final malo in [null, '', 'otro', 'arnald']) {
        await codigo(malo);
        expect((va('rally_ultra'), va('rally_light')), (false, true), reason: '$malo');
      }
      await codigo('Arnaldo');
      expect((va('rally_ultra'), va('rally_light')), (true, false));
      await toca('rally_light');
      expect((va('rally_ultra'), va('rally_light')), (false, true));
      await codigo(' ARNALDO ');
      // Espera a que se quite el aviso de abajo.
      await t.pump(const Duration(seconds: 4));
      await t.pump(const Duration(seconds: 1));
      final r = t.getRect(find.byKey(const Key('rally_ultra')));
      expect(r.overlaps(t.getRect(find.text('¡A CORRER!'))), false);
      await t.pump(const Duration(milliseconds: 400));
      await foto(t, 'ultra_$n');
      await t.pumpWidget(menu());
      await t.pump(const Duration(milliseconds: 400));
      expect((va('rally_ultra'), va('rally_light')), (true, false));
      await t.tap(find.text('¡A CORRER!'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      final p = t.widget<PantallaCarrera>(find.byType(PantallaCarrera));
      expect((p.light, p.carrera.solo, p.copiloto), (true, true, true));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));

      for (final solo in [true, false]) {
        var ms = 0, notas = 0;
        final m = MotorMudo();
        final c = Carrera(corredores: const [Corredor('José', Color4.impreza), Corredor('Turbo', Color4.citroen, maquina: true)], yo: 0, etapasTotal: 1, semilla: 3, solo: solo, hora: () => ms);
        await t.pumpWidget(app(PantallaCarrera(key: UniqueKey(), carrera: c, motor: m, light: true)));
        for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
          await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await t.pump();
        }
        TestGesture? gas;
        for (var i = 0; i < 400; i++) {
          ms += 33;
          await t.pump(const Duration(milliseconds: 33));
          if (c.momento == Momento.corre) gas ??= await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
          notas += find.byKey(const Key('rally_nota')).evaluate().length;
        }
        await gas?.up();
        expect(c.mio.s, greaterThan(20));
        expect(c.autos[1].s, greaterThan(20));
        expect(m.autos, solo ? 1 : 2);
        expect(notas, solo ? 0 : greaterThan(20));
        // La voz se queda, y la lista de puestos también.
        expect(m.dicho, isNotEmpty);
        expect(find.textContaining('Turbo'), findsWidgets);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 1));
      }
    });
  }

  testWidgets('los autos van en una sola fila que se desliza, todos con foto y nombre', (t) async {
    await preparar(t, const Size(720, 360));
    await t.pumpWidget(app(const PantallaRally(sonido: false)));
    await imagenes(t);
    final fila = t.getRect(find.byKey(const Key('rally_autos')));
    bool seVe(Color4 c) {
      final r = t.getRect(find.byKey(Key('auto_${c.name}')));
      return r.left >= fila.left - 1 && r.right <= fila.right + 1;
    }

    expect({for (final c in Color4.values) t.getRect(find.byKey(Key('auto_${c.name}'))).top}.length, 1);
    expect({for (final c in Color4.values) c.nombre}.length, Color4.values.length);
    for (final n in ['Hyundai i20', 'BMW', 'Ford Focus']) {
      expect(find.text(n), findsOneWidget);
    }
    expect((seVe(Color4.chucho), seVe(Color4.ford)), (true, false));
    await foto(t, 'autos_1');
    await t.drag(find.byKey(const Key('rally_autos')), const Offset(-900, 0));
    await t.pumpAndSettle();
    expect(seVe(Color4.ford), true);
    await foto(t, 'autos_2');
    await t.tap(find.byKey(const Key('auto_ford')));
    await t.pumpAndSettle();
    // Al volver, el escogido queda a la vista.
    await t.pumpWidget(const SizedBox());
    SharedPreferences.setMockInitialValues({'rally_color': 'ford'});
    await t.pumpWidget(app(const PantallaRally(sonido: false)));
    await t.pumpAndSettle();
    expect(seVe(Color4.ford), true);
    // Los nombres cortos de las pistas.
    expect([for (final e in etapas) if (e.nombre.contains('Usa')) e.nombre], ['Salt Lake City, Usa']);
    for (var i = 0; i < etapas.length; i++) {
      await t.tap(find.byKey(const Key('Empezar en+')));
      await t.pump();
    }
    expect(find.text(etapas.last.nombre), findsOneWidget);
  });

  for (final solo in [false, true]) {
    testWidgets('en la práctica sale el fantasma del récord con su nombre, y al superarlo lo dice${solo ? ' (ultra light: sin dibujarlo)' : ''}', (t) async {
      await preparar(t, const Size(720, 360));
      final d = Directory.systemTemp.createTempSync('fantasma'), r = Records(null, () async => d), p = Pista(sabana), a = Auto(0, p)..aLaParrilla(0), g = Grabador();
      addTearDown(() => d.deleteSync(recursive: true));
      final ch = Chofer(a, .3, 2);
      while (a.s < p.meta) {
        ch.pensar([a]);
        a.paso(ch.mandos);
        g.paso(a, ch.mandos);
      }
      await t.runAsync(() => r.anotar(sabana, g.cierra(330000, a, nombre: 'Yovanny', color: Color4.ford), linea: false));
      var ms = 0;
      final m = MotorMudo(), c = Carrera(corredores: const [Corredor('José', Color4.impreza), Corredor('Turbo', Color4.lancer, maquina: true), Corredor('Ceniza', Color4.bmw, maquina: true), Corredor('Relámpago', Color4.toyota, maquina: true)], yo: 0, etapasTotal: 2, semilla: 3, primera: etapas.indexOf(sabana), hora: () => ms, records: r, solo: solo);
      await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: m, sonido: false, light: solo)));
      for (var i = 0; i < 80 && c.momento == Momento.espera; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(c.momento, Momento.cuenta);
      expect(c.fantasma!.nombre, 'Yovanny');
      final gas = await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
      var visto = 0.0;
      for (var i = 0; i < 160; i++) {
        ms += 50;
        await t.pump(const Duration(milliseconds: 50));
        visto = max(visto, m.sombra);
      }
      expect(find.text('Récord: Yovanny'), findsOneWidget);
      // Se lee entero: ningún botón lo tapa.
      final donde = t.getRect(find.byKey(const Key('rally_fantasma')));
      for (final b in ['pedal_Turbo', 'pedal_Frenar', 'pedal_Acelerar', 'rally_salir']) {
        expect(donde.overlaps(t.getRect(find.byKey(Key(b)))), false, reason: b);
      }
      expect(find.textContaining('5:30.00'), findsOneWidget);
      expect(visto, solo ? 0 : greaterThan(.2));
      expect(m.autos, solo ? 1 : 4);
      await foto(t, 'fantasma_${solo ? 'ultra' : 'normal'}');
      await gas.up();
      // De un salto a la meta: hizo menos tiempo.
      c.mio.ponerEn(p.meta - 12, 0);
      c.mio
        ..avance = c.mio.s
        ..vx = sin(c.mio.rumbo) * 30
        ..vz = -cos(c.mio.rumbo) * 30;
      ms = c.inicio! + 200000;
      for (var i = 0; i < 1400 && c.momento != Momento.tabla; i++) {
        ms += 50;
        await t.pump(const Duration(milliseconds: 50));
      }
      for (var i = 0; i < 300 && !c.esRecord; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump(const Duration(milliseconds: 16));
      }
      await t.pump(const Duration(milliseconds: 200));
      expect(c.esRecord, true);
      expect(find.byKey(const Key('rally_record')), findsOneWidget);
      expect(t.takeException(), null);
      await foto(t, 'record_${solo ? 'ultra' : 'normal'}');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('las flechas también giran con el pulgar en la orilla de la pantalla', (t) async {
    await preparar(t, const Size(800, 360));
    // Una cámara a la izquierda: los botones se corren, pero la orilla sigue sirviendo.
    t.view.padding = const FakeViewPadding(left: 40);
    var ms = 0;
    final c = Carrera(corredores: const [Corredor('José', Color4.impreza)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms);
    await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: MotorMudo(), sonido: false)));
    for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    final izq = t.getRect(find.byKey(const Key('pedal_Izquierda'))), der = t.getRect(find.byKey(const Key('pedal_Derecha')));
    expect((izq.left, izq.bottom), (40, 350));
    for (final (punto, giro) in [(const Offset(3, 300), -1.0), (const Offset(60, 358), -1.0), (Offset(der.center.dx, 358), 1.0), (Offset(izq.center.dx, 120), -1.0), (Offset(der.right + 50, 200), 1.0), (izq.center, -1.0), (der.center, 1.0)]) {
      final d = await t.startGesture(punto);
      ms += 50;
      await t.pump(const Duration(milliseconds: 50));
      expect(c.mandos.giro, giro, reason: '$punto');
      await d.up();
      ms += 200;
      await t.pump(const Duration(milliseconds: 200));
      expect(c.mandos.giro, 0);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('en una pantalla chica la nota del copiloto no tapa los controles, y se oye', (t) async {
    await preparar(t, const Size(640, 360));
    var ms = 0;
    final m = MotorMudo();
    final c = Carrera(corredores: const [Corredor('Maximiliano', Color4.chucho), Corredor('Relámpago', Color4.lancer, maquina: true)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms);
    await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: m)));
    for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    var vistas = 0;
    TestGesture? gas;
    for (var i = 0; i < 400; i++) {
      ms += 33;
      await t.pump(const Duration(milliseconds: 33));
      if (c.momento == Momento.corre) gas ??= await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
      final n = find.byKey(const Key('rally_nota'));
      if (n.evaluate().isEmpty) continue;
      vistas++;
      expect(find.text('¡YA!'), findsNothing);
      final r = t.getRect(n);
      for (final k in ['pedal_Acelerar', 'pedal_Turbo', 'pedal_Derecha', 'pedal_Izquierda', 'rally_salir', 'rally_reponer']) {
        expect(r.overlaps(t.getRect(find.byKey(Key(k)))), false, reason: k);
      }
      for (final x in find.textContaining('Maximiliano').evaluate()) {
        expect(r.overlaps(t.getRect(find.byWidget(x.widget))), false);
      }
      for (final x in [0, 1]) {
        final q = find.byKey(Key('rally_atraso_$x'));
        if (q.evaluate().isNotEmpty) expect(r.overlaps(t.getRect(q)), false, reason: 'atraso');
      }
    }
    await gas?.up();
    expect(vistas, greaterThan(20));
    expect(m.dicho, isNotEmpty);
    await foto(t, 'nota_chica');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('sin asistente: apagado al principio, se recuerda, y la carrera va sin voz pero con sus notas', (t) async {
    await preparar(t, const Size(720, 360));
    final motores = <MotorMudo>[];
    Widget menu() => app(PantallaRally(key: UniqueKey(), motor: () => (motores..add(MotorMudo())).last));
    bool prendido() => t.widget<Switch>(find.byKey(const Key('rally_sin_asistente'))).value;
    await t.pumpWidget(menu());
    await imagenes(t);
    expect(find.text('Sin asistente'), findsOneWidget);
    expect(prendido(), false);
    await t.tap(find.byKey(const Key('rally_sin_asistente')));
    await t.pump(const Duration(milliseconds: 400));
    expect(prendido(), true);
    expect(t.widget<Switch>(find.byKey(const Key('rally_light'))).value, false);
    final r = t.getRect(find.text('Sin asistente'));
    expect(r.overlaps(t.getRect(find.text('¡A CORRER!'))), false);
    await foto(t, 'sin_asistente');
    await t.pumpWidget(menu());
    await t.pump(const Duration(milliseconds: 400));
    expect(prendido(), true);
    await t.tap(find.text('¡A CORRER!'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(t.widget<PantallaCarrera>(find.byType(PantallaCarrera)).copiloto, false);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));

    for (final copiloto in [true, false]) {
      var ms = 0, notas = 0;
      final m = MotorMudo();
      final c = Carrera(corredores: const [Corredor('José', Color4.impreza)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms);
      await t.pumpWidget(app(PantallaCarrera(key: UniqueKey(), carrera: c, motor: m, copiloto: copiloto)));
      for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      TestGesture? gas;
      for (var i = 0; i < 400; i++) {
        ms += 33;
        await t.pump(const Duration(milliseconds: 33));
        if (c.momento == Momento.corre) gas ??= await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
        if (find.byKey(const Key('rally_nota')).evaluate().isNotEmpty) notas++;
      }
      expect(notas, greaterThan(20));
      expect(m.dicho, copiloto ? isNotEmpty : isEmpty);
      await gas?.up();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('los botones de girar: mantenido no se suelta, se desliza de uno a otro, manda el último y no se pierde un toque corto', (t) async {
    await preparar(t, const Size(720, 360));
    var ms = 0;
    final c = Carrera(corredores: const [Corredor('José', Color4.impreza)], yo: 0, etapasTotal: 1, semilla: 3, hora: () => ms);
    await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: MotorMudo(), sonido: false)));
    for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    Future<void> cuadros(int n, [int cada = 33]) async {
      for (var i = 0; i < n; i++) {
        ms += cada;
        await t.pump(Duration(milliseconds: cada));
      }
    }

    await cuadros(140);
    expect(c.momento, Momento.corre);
    final izq = t.getCenter(find.byKey(const Key('pedal_Izquierda'))), der = t.getCenter(find.byKey(const Key('pedal_Derecha')));
    // Mantenido: ni el dedo que tiembla ni el que se sale por arriba lo sueltan.
    final a = await t.startGesture(der, pointer: 31);
    for (var i = 0; i < 90; i++) {
      await a.moveTo(der + Offset((i % 5) * 9.0 - 18, -i * 2.0));
      await cuadros(1);
      expect(c.mandos.giro, 1);
    }
    // Sin levantarlo, al otro lado, y nunca pasa por derecho.
    for (var x = der.dx; x > izq.dx; x -= 12) {
      await a.moveTo(Offset(x, izq.dy));
      await cuadros(1);
      expect(c.mandos.giro, isNot(0));
    }
    expect(c.mandos.giro, -1);
    // Con dos dedos manda el último; al soltarlo vuelve el primero.
    final b = await t.startGesture(der, pointer: 32);
    await cuadros(3);
    expect(c.mandos.giro, 1);
    await b.up();
    await cuadros(4);
    expect(c.mandos.giro, -1);
    await a.up();
    await cuadros(4);
    expect(c.mandos.giro, 0);
    // Pero un roce lejos de los botones (la palma) no le quita el mando al pulgar; solo, sí gira.
    final pulgar = await t.startGesture(izq, pointer: 35), palma = await t.startGesture(Offset(der.dx, 90), pointer: 36);
    await cuadros(4);
    expect(c.mandos.giro, -1);
    await pulgar.up();
    await cuadros(4);
    expect(c.mandos.giro, 1);
    await palma.up();
    await cuadros(4);
    // Andando: apretado gira todo; al soltar se acomoda apenas, nunca en contra, y al rato nada.
    c.mio.ponerEn(c.mio.s, 0);
    c.mio
      ..vx = sin(c.mio.rumbo) * 20
      ..vz = -cos(c.mio.rumbo) * 20;
    final toque = await t.startGesture(der, pointer: 37);
    await cuadros(4);
    expect(c.mandos.giro, 1);
    await toque.up();
    await cuadros(3);
    expect(c.mandos.giro, inInclusiveRange(0, .15));
    await cuadros(20);
    expect(c.mandos.giro, 0);
    // El hueco entre los dos también sirve.
    final h = await t.startGesture(Offset((izq.dx + der.dx) / 2 + 2, der.dy), pointer: 33);
    await cuadros(2);
    expect(c.mandos.giro, 1);
    await h.up();
    await cuadros(20);
    // Un toque que empieza y acaba entre dos cuadros de un teléfono lento.
    expect(c.mio.volante.abs(), lessThan(.05));
    final corto = await t.startGesture(der, pointer: 34);
    await corto.up();
    await cuadros(1, 60);
    expect(c.mio.volante, greaterThan(.3));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('por una calle que no es, el juego dice que hay que dar la vuelta', (t) async {
    await preparar(t, const Size(640, 360));
    var ms = 0;
    final m = MotorMudo();
    final c = Carrera(corredores: const [Corredor('Jose', Color4.chucho)], yo: 0, etapasTotal: 1, semilla: 3, primera: etapas.indexOf(bosqueDelAlba), hora: () => ms);
    await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: m)));
    for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    Future<void> corre(double seg) async {
      for (var i = 0; i < seg * 30; i++) {
        ms += 33;
        await t.pump(const Duration(milliseconds: 33));
      }
    }

    await corre(5);
    expect(c.momento, Momento.corre);
    final p = c.pista, q = p.inicioCalle(0) + 58, a = c.mio;
    a.ponerEn(p.cruces[0].i * paso, 0);
    final (s, d) = p.ubicar(p.x[q], p.z[q], a.s + 50);
    a
      ..avance = a.s
      ..s = s
      ..d = d
      ..x = p.x[q]
      ..z = p.z[q]
      ..rumbo = p.rumbo[q]
      ..calle = 0
      ..situar();
    a.y = p.altura(a.ds, a.dd);
    await corre(.5);
    expect(find.byKey(const Key('rally_perdido')), findsOneWidget);
    expect(find.byKey(const Key('rally_nota')), findsNothing);
    await corre(1);
    expect(m.dicho.where((x) => x.contains('da la vuelta')).length, 1);
    final r = t.getRect(find.byKey(const Key('rally_perdido')));
    for (final k in ['pedal_Acelerar', 'pedal_Turbo', 'pedal_Derecha', 'pedal_Izquierda', 'rally_salir', 'rally_reponer']) {
      expect(r.overlaps(t.getRect(find.byKey(Key(k)))), false, reason: k);
    }
    await foto(t, 'perdido');
    a.rumbo += 3.14;
    await corre(.3);
    expect(find.byKey(const Key('rally_perdido')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('una práctica: sale, acelera con el dedo, dobla y muestra la tabla', (t) async {
    await preparar(t, const Size(915, 412));
    var ms = 0;
    final m = MotorMudo();
    final c = Carrera(corredores: const [Corredor('José', Color4.impreza), Corredor('Turbo', Color4.citroen, maquina: true), Corredor('Ceniza', Color4.toyota, maquina: true), Corredor('Rayo', Color4.chucho, maquina: true)], yo: 0, etapasTotal: 2, semilla: 3, primera: 12, hora: () => ms);
    await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: m, sonido: false)));
    for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump();
    }
    expect(find.byType(Texture), findsOneWidget);
    Future<void> corre(double seg) async {
      for (var i = 0; i < seg * 30; i++) {
        ms += 33;
        await t.pump(const Duration(milliseconds: 33));
      }
    }

    await corre(1.5);
    await foto(t, 'cuenta');
    await corre(3);
    expect(c.momento, Momento.corre);
    final gas = await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Acelerar'))));
    await corre(5);
    expect(c.mio.rapidez, greaterThan(20));
    final antes = c.mio.rumbo, der = await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Derecha'))), pointer: 99);
    await corre(.4);
    expect(c.mio.volante, greaterThan(.5));
    expect(c.mio.rumbo, isNot(antes));
    await foto(t, 'carrera');
    await der.up();
    // Apenas salió: el turbo todavía no se puede, y tocarlo no lo gasta.
    await t.tapAt(t.getCenter(find.byKey(const Key('pedal_Turbo'))));
    await corre(2);
    expect(c.mio.turbo, 0);
    expect(c.mio.recarga, inInclusiveRange(5, 15));
    c.mio.recarga = 0;
    final tu = await t.startGesture(t.getCenter(find.byKey(const Key('pedal_Turbo'))), pointer: 98);
    await corre(.5);
    await tu.up();
    expect(c.mio.turbo, greaterThan(9));
    await foto(t, 'turbo');
    await corre(10);
    expect(c.mio.turbo, 0);
    await foto(t, 'recarga');
    await gas.up();
    // Cerca del final: el primero llega y corre el minuto.
    c.autos[1]
      ..ponerEn(c.pista.meta - 60, 0)
      ..avance = c.pista.meta - 60;
    await corre(8);
    expect(c.llegadas.containsKey(1), true);
    expect(c.quedan, inInclusiveRange(50, 60));
    await foto(t, 'cierre');
    await corre(61);
    expect(c.momento, Momento.tabla);
    final primero = c.llegadas[1]!;
    expect(primero, greaterThan(0));
    expect([for (var i = 0; i < 4; i++) c.campeonato.puntos(i)], [0, 10, 0, 0]);
    expect(find.text('10 pts'), findsOneWidget);
    await foto(t, 'tabla');
    // Quince segundos para verla, y sin el botón de los detalles: ese es solo del final.
    expect(find.byKey(const Key('rally_ver_detalles')), findsNothing);
    await corre(3);
    expect(c.momento, Momento.tabla);
    await corre(13);
    expect(c.etapa, 1);
    expect(m.cuadros, greaterThan(500));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  for (final (n, tam) in [('honor', const Size(806, 360)), ('ancho', const Size(915, 412)), ('chico', const Size(640, 360))]) {
    testWidgets('el resumen final trae los detalles de cada pista ($n)', (t) async {
      await preparar(t, tam);
      var ms = 0;
      final c = Carrera(
        corredores: const [Corredor('José Luis', Color4.impreza), Corredor('Yovanny', Color4.citroen, maquina: true), Corredor('Dariana', Color4.lancer, maquina: true), Corredor('Arnaldo', Color4.ford, maquina: true)],
        yo: 0, etapasTotal: 2, semilla: 3, hora: () => ms, //
      );
      final m = MotorMudo()..fps = 41;
      await t.pumpWidget(app(PantallaCarrera(carrera: c, motor: m)));
      for (var i = 0; i < 40 && find.byType(Texture).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      Future<void> corre(double seg) async {
        for (var i = 0; i < seg * 30; i++) {
          ms += 33;
          await t.pump(const Duration(milliseconds: 33));
        }
      }

      for (var e = 0; e < 2; e++) {
        await corre(9);
        expect(c.momento, Momento.corre);
        // Todos cerca de la meta, para no correrla entera.
        for (final a in c.autos) {
          a
            ..ponerEn(c.pista.meta - 90, (a.id - 1.5) * 1.5)
            ..avance = c.pista.meta - 90;
        }
        await corre(8);
        for (var i = 0; i < 70 && c.momento == Momento.corre; i++) {
          await corre(1);
        }
        expect(c.momento, Momento.tabla);
        await corre(15.5);
      }
      expect(c.momento, Momento.podio);
      final boton = find.byKey(const Key('rally_ver_detalles'));
      expect(boton, findsOneWidget);
      await foto(t, 'final_$n');
      // Exportar: un solo texto con todas las pistas y todos los pilotos, copiado y mandado a la lista de apps.
      String? copiado, mandado;
      final mensajero = t.binding.defaultBinaryMessenger;
      mensajero.setMockMethodCallHandler(SystemChannels.platform, (l) async {
        if (l.method == 'Clipboard.setData') copiado = (l.arguments as Map)['text'] as String;
        return null;
      });
      mensajero.setMockMethodCallHandler(const MethodChannel('rally/compartir'), (l) async {
        mandado = l.arguments as String;
        return null;
      });
      await t.tap(find.byKey(const Key('rally_exportar')));
      await corre(.2);
      expect(find.text('Copiado'), findsOneWidget);
      expect(mandado, isNotNull);
      expect(copiado, mandado);
      for (var e = 0; e < 2; e++) {
        expect(mandado, contains('*Pista ${e + 1}: ${c.pistaDe(e).nombre}*'));
      }
      for (final x in c.corredores) {
        // Una vez por pista, además del campeonato.
        expect(RegExp('^${x.apodo}: ', multiLine: true).allMatches(mandado!).length, 2);
      }
      expect(mandado, isNot(contains('sin datos')));
      Directory('build/rally').createSync(recursive: true);
      File('build/rally/informe.txt').writeAsStringSync(mandado!);
      mensajero.setMockMethodCallHandler(const MethodChannel('rally/compartir'), null);
      await t.tap(boton);
      await corre(.2);
      expect(find.byKey(const Key('rally_detalles')), findsOneWidget);
      expect(find.text('Frenadas'), findsOneWidget);
      expect(find.textContaining('peor 41'), findsOneWidget);
      await foto(t, 'detalles_$n');
      final ultima = find.textContaining('Curva ${c.informes[0]![0]!.curvas.length} ');
      await t.ensureVisible(ultima);
      await corre(.2);
      expect(ultima.hitTestable(), findsOneWidget);
      await foto(t, 'detalles_abajo_$n');
      await t.tap(find.byKey(const Key('rally_detalle_1')));
      await corre(.2);
      await foto(t, 'detalles2_$n');
      // Sin límite de tiempo, y se vuelve a la tabla.
      await corre(40);
      expect(find.byKey(const Key('rally_detalles')), findsOneWidget);
      await t.tap(find.byKey(const Key('rally_detalles_cerrar')));
      await corre(.2);
      expect(find.text('Volver al menú'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
