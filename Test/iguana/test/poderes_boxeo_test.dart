// Los cuatro poderes en la pantalla de verdad: el dedo se queda en el botón mientras este desaparece,
// y la pelea sigue dibujándose, con las dos cámaras. En depuración, cualquier excepción aquí congela el juego.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/modalidad.dart';
import 'package:iguana/boxeo/pantalla_boxeo.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<(GlobalKey<PantallaBoxeoState>, Combate)> pelear(WidgetTester t) async {
    t.view
      ..physicalSize = const Size(1600, 720)
      ..devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    final llave = GlobalKey<PantallaBoxeoState>();
    await t.pumpWidget(MaterialApp(home: PantallaBoxeo(key: llave, modalidad: Modalidad.calle, sonido: false)));
    Future<void> hasta(String k) async {
      for (var i = 0; i < 150 && find.byKey(Key(k)).evaluate().isEmpty; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
        await t.pump(const Duration(milliseconds: 16));
      }
    }

    await hasta('boxeo_practicar');
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('boxeo_practicar')));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.byKey(const Key('practica_1v1')));
    await hasta('golpe_jab');
    return (llave, llave.currentState!.combate!);
  }

  for (final h in Habilidad.values) {
    testWidgets('${h.nombre}: se suelta el botón cuando ya no está, y la pelea sigue', (t) async {
      final (_, c) = await pelear(t);
      for (final camara in [0, 1]) {
        if (camara == 1) await t.tap(find.byKey(const Key('camara')));
        c
          ..fase = Fase.pelea
          ..restante = 60;
        for (final b in [c.yo, c.rival]) {
          b
            ..habilidad = h
            ..habilidadLista = true
            ..accion = Accion.libre
            ..golpe = null
            ..cuerpo = 90
            ..cabeza = h == Habilidad.recuperacion ? 10 : 90;
        }
        c.yo
          ..x = -.4
          ..z = 0;
        c.rival
          ..x = .4
          ..z = 0;
        if (h == Habilidad.resurreccion) c.derribar(c.yo, conConteo: true);
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 16));
        }
        final boton = find.byKey(Key(h == Habilidad.resurreccion ? 'resucitar' : 'habilidad'));
        expect(boton, findsOneWidget);
        final dedo = await t.startGesture(t.getCenter(boton));
        for (var i = 0; i < 12; i++) {
          await t.pump(const Duration(milliseconds: 16));
        }
        expect(c.yo.habilidadLista, isFalse);
        if (h != Habilidad.resurreccion) expect(boton, findsNothing);
        await dedo.up();
        expect(t.takeException(), isNull);
        // El rival usa el suyo, y se ve todo lo que pasa después.
        if (h == Habilidad.resurreccion && c.rival.enPie) c.derribar(c.rival, conConteo: true);
        c.usarHabilidad(c.rival);
        for (var i = 0; i < 200; i++) {
          await t.pump(const Duration(milliseconds: 16));
          expect(t.takeException(), isNull);
        }
      }
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('dejar la pelea con los dedos en la palanca y en un botón no rompe nada', (t) async {
    final (_, c) = await pelear(t);
    c
      ..fase = Fase.pelea
      ..restante = 60;
    await t.pump(const Duration(milliseconds: 16));
    final a = await t.startGesture(t.getCenter(find.byKey(const Key('palanca')))), b = await t.startGesture(t.getCenter(find.byKey(const Key('golpe_jab'))));
    await a.moveBy(const Offset(20, 0));
    await t.pump(const Duration(milliseconds: 16));
    await t.pumpWidget(const SizedBox());
    await a.moveBy(const Offset(20, 0));
    await a.up();
    await b.up();
    expect(t.takeException(), isNull);
  });
}
