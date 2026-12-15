// Campaña en línea: los mismos dos jugadores, misión tras misión, sumando la XP.
import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/main.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pantalla_campana.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ana = Jugador(uid: 'a', nombre: 'Ana', sexo: 'f', puesto: ['policia']);
const beto = Jugador(uid: 'b', nombre: 'Beto', sexo: 'm', puesto: []);
const caro = Jugador(uid: 'c', nombre: 'Caro', sexo: 'f', puesto: []);

void main() {
  test('el código: 6 letras y números que no se confunden', () {
    final r = Random(1);
    for (var k = 0; k < 200; k++) {
      final c = codigoCampana(r);
      expect(c.length, largoCodigo);
      expect(c.split('').every(letrasCodigo.contains), isTrue);
    }
    expect(limpiarCodigo(' k7q-4m2 '), 'K7Q4M2');
  });

  test('las misiones de la campaña son las abiertas en línea, en orden', () {
    expect(misionesCampana, [1, 2, 3, 4, 5, 6, 7]);
    expect(siguienteMision(1), 2);
    expect(siguienteMision(5), 6);
    expect(siguienteMision(7), 0);
  });

  test('unirse: el segundo entra, el que ya estaba vuelve a entrar, un tercero no', () {
    final v = nuevaCampana(ana);
    expect(unirseACampana(v, ana), isNotNull, reason: 'el anfitrión vuelve a entrar');
    final conBeto = unirseACampana(v, beto)!;
    final c = Campana.deMapa('X', conBeto)!;
    expect((c.a.uid, c.b?.uid, c.mision), ('a', 'b', 1));
    expect(Campana.deMapa('X', unirseACampana(conBeto, beto))!.b?.uid, 'b', reason: 'Beto vuelve a entrar');
    expect(unirseACampana(conBeto, caro), isNull, reason: 'ya son dos');
  });

  test('anotar: cada uno una sola vez; el primero que termina pasa a la siguiente misión', () {
    var v = unirseACampana(nuevaCampana(ana), beto)!;
    v = anotarEnCampana(v, 'a', 1, 120);
    var c = Campana.deMapa('X', v)!;
    expect((c.mision, c.puntos('a', 1), c.puntos('b', 1)), (2, 120, null));
    // Beto termina después: se anota en la misión 1 y la campaña sigue en la 2.
    v = anotarEnCampana(v, 'b', 1, 80);
    v = anotarEnCampana(v, 'b', 1, 999);
    c = Campana.deMapa('X', v)!;
    expect((c.mision, c.puntos('b', 1), c.total('b')), (2, 80, 80));
    v = anotarEnCampana(v, 'b', 2, 50);
    v = anotarEnCampana(v, 'a', 2, 30);
    v = anotarEnCampana(v, 'a', 3, 10);
    c = Campana.deMapa('X', v)!;
    expect((c.terminada, c.mision), (false, 4));
    v = anotarEnCampana(v, 'a', 4, 20);
    v = anotarEnCampana(v, 'b', 5, 40);
    v = anotarEnCampana(v, 'a', 6, 5);
    c = Campana.deMapa('X', v)!;
    expect((c.terminada, c.mision), (false, 7));
    v = anotarEnCampana(v, 'b', 7, 15);
    c = Campana.deMapa('X', v)!;
    expect((c.terminada, c.total('a'), c.total('b')), (true, 185, 185));
  });

  test('por la red: crear, unirse con el código, listos y empieza', () async {
    final s = ServidorLocal();
    final ra = RedLocal(s, 'a'), rb = RedLocal(s, 'b'), rc = RedLocal(s, 'c');
    final codigo = await ra.crearCampana(ana);
    final vistas = <Campana>[];
    final sub = ra.verCampana(codigo).listen(vistas.add);
    expect(await rb.unirseCampana('ZZZZZZ', beto), isNull);
    expect((await rb.unirseCampana(codigo, beto))?.a.nombre, 'Ana');
    expect(await rc.unirseCampana(codigo, caro), isNull);
    await ra.listoCampana(codigo, 'a', 1);
    expect(vistas.last.arrancan, isFalse);
    await rb.listoCampana(codigo, 'b', 1);
    expect((vistas.last.b?.nombre, vistas.last.arrancan), ('Beto', true));
    await ra.anotarCampana(codigo, 'a', 1, 40);
    expect((vistas.last.mision, vistas.last.arrancan), (2, false));
    await sub.cancel();
  });

  testWidgets('campaña: ventana grande, el rival entra con el código y siguen de misión en misión sumando XP', (t) async {
    SharedPreferences.setMockInitialValues({'nombre': 'Ana', 'sexo': 'f', 'puesto': ['policia']});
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
    final s = ServidorLocal();
    j.red = RedLocal(s, 'a');
    final rb = RedLocal(s, 'b');

    await t.tap(find.text('Duelo en línea'));
    await espera(3);
    expect(find.byType(VentanaModo), findsOneWidget);
    await t.tap(find.text('Campaña'));
    await t.tap(find.text('Continuar'));
    await espera(2);
    expect(find.text('Tengo un código'), findsOneWidget);

    // Un código que no existe.
    await t.enterText(find.byType(TextField), 'abc123');
    await t.tap(find.text('Unirse'));
    await espera(3);
    expect(find.textContaining('No hay una campaña con el código ABC123'), findsOneWidget);

    // Ana crea la campaña: su código, en grande. Al confirmar se cierra la ventana.
    await t.tap(find.text('Crear'));
    await espera(3);
    final codigo = s.campanas.keys.single;
    expect(find.text('Tu campaña está lista'), findsOneWidget);
    expect(find.text(codigo), findsOneWidget);
    await t.tap(find.text('Listo'));
    await espera(2);
    expect(find.byType(VentanaModo), findsNothing);
    expect(find.text('Esperando a que tu amigo se una…'), findsOneWidget);
    expect(find.text('Campaña $codigo'), findsOneWidget);

    // Beto entra con el código: abajo, los dos marcadores.
    expect(await t.runAsync(() => rb.unirseCampana(codigo, beto)), isNotNull);
    await espera(2);
    expect(find.text('Campaña $codigo · contra Beto'), findsOneWidget);
    expect(find.byType(TarjetaPuntos), findsNWidgets(2));
    expect(find.text('Misión 1 · ¡ahora!'), findsOneWidget);
    await t.tap(find.text('Jugar Misión 1'));
    await espera(2);
    expect(find.text('Misión 1: esperando a que Beto esté listo…'), findsOneWidget);

    var puntosBeto = 0;
    for (final mision in misionesCampana) {
      await t.runAsync(() => rb.listoCampana(codigo, 'b', mision));
      await espera(70);
      expect(j.jugando, isTrue, reason: 'misión $mision');
      expect((j.nivel.numero, j.enCampana, j.duelo?.rival.nombre), (mision, true, 'Beto'));
      expect(j.mundo.jefe!.vida, j.mundo.nivel.vidaJefe * 2, reason: 'en línea el jefe tiene el doble de vida');

      // Beto juega su duelo en la misma sala: toma un mango y termina.
      final b = Duelo(partida: rb.partida(salaCampana(codigo, mision), 'a'), yo: beto, rival: ana);
      final mb = Mundo(nivel: niveles[mision - 1])..enLinea = true;
      b.cuadro(mb, pasoPose);
      final k = mb.mangos.indexWhere((g) => !g.dorado);
      mb.reclamos.add('m$k');
      b.cuadro(mb, 0);
      await espera(2);
      // Ana cumple dos objetivos y se queda sin vidas; Beto termina.
      j.mundo.reclamos.addAll(['c0', 'c1']);
      await espera(1);
      j.mundo.perdio = true;
      await espera(3);
      b.terminar(gano: true);
      await espera(2);
      expect(find.text('¡Ganaste el duelo!'), findsOneWidget);
      expect(find.byType(ResumenFinCampana), findsOneWidget);
      expect(find.widgetWithText(TarjetaPuntos, '${2 * xpDueloObjetivo * mision} XP'), findsOneWidget, reason: 'el total de la campaña, con esta misión');
      await t.runAsync(() => rb.anotarCampana(codigo, 'b', mision, b.misPuntos));
      puntosBeto += b.misPuntos;
      await t.runAsync(b.cerrar);
      final boton = mision < 7 ? 'Continuar a la Misión ${mision + 1}' : 'Ver la campaña';
      if (mision < 7) {
        // Beto ya pidió seguir: se le avisa a Ana.
        await t.runAsync(() => rb.listoCampana(codigo, 'b', mision + 1));
        await espera(2);
        expect(find.text('¡Beto ya quiere jugar la Misión ${mision + 1}!'), findsOneWidget);
        await t.runAsync(() => rb.listoCampana(codigo, 'b', 0));
      }
      await t.ensureVisible(find.text(boton));
      await t.pump();
      await t.tap(find.text(boton));
      await espera(4);
      expect(j.duelo, isNull);
      expect(find.byType(VentanaModo), findsNothing, reason: 'vuelve directo a su campaña');
      expect(find.text('Tú ${2 * xpDueloObjetivo}  ·  Beto $xpDueloMango'), findsNWidgets(mision), reason: 'los puntos en las tarjetas de las misiones jugadas');
      if (mision < 7) {
        expect(find.text('Misión ${mision + 1}: esperando a que Beto esté listo…'), findsOneWidget, reason: 'ya dijo listo solo');
      }
    }
    final c = Campana.deMapa(codigo, s.campanas[codigo])!;
    expect((c.terminada, c.total('a'), c.total('b')), (true, 14 * xpDueloObjetivo, puntosBeto));
    expect(find.widgetWithText(TarjetaPuntos, '${14 * xpDueloObjetivo} XP'), findsOneWidget);
    expect(find.widgetWithText(TarjetaPuntos, '$puntosBeto XP'), findsOneWidget);
    expect(find.text('¡Ganaste la campaña!'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });
}
