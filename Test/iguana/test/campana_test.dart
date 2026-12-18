// Campaña en línea: los mismos dos jugadores, ronda tras ronda (en la misión que escojan),
// sumando la XP y arrastrando las vidas.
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

  test('las misiones de la campaña son las abiertas en línea; después de la última se propone la primera', () {
    expect(misionesCampana, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]);
    expect(siguienteMision(1), 2);
    expect(siguienteMision(7), 8);
    expect(siguienteMision(10), 11);
    expect(siguienteMision(11), 12);
    expect(siguienteMision(12), 13);
    expect(siguienteMision(13), 14);
    expect(siguienteMision(14), 1);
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

  test('anotar: cada uno una vez por ronda; el primero que termina pasa a la siguiente ronda', () {
    var v = unirseACampana(nuevaCampana(ana), beto)!;
    var c = Campana.deMapa('X', v)!;
    expect((c.ronda, c.mision, c.vidasDe('a'), c.vidasDe('b')), (1, 1, vidasCampana, vidasCampana));
    v = anotarEnCampana(v, 'a', 1, 1, 120, 2);
    c = Campana.deMapa('X', v)!;
    expect((c.ronda, c.mision, c.puntos('a', 1), c.puntos('b', 1), c.vidasDe('a')), (2, 2, 120, null, 2));
    // Beto termina después: se anota en la ronda 1 (una sola vez) y la campaña sigue en la 2.
    v = anotarEnCampana(v, 'b', 1, 1, 80, 3);
    v = anotarEnCampana(v, 'b', 1, 1, 999, 5);
    c = Campana.deMapa('X', v)!;
    expect((c.ronda, c.puntos('b', 1), c.total('b'), c.vidasDe('b')), (2, 80, 80, 3));
  });

  test('elegir: cualquier misión, también una ya jugada; al cambiarla, los dos vuelven a decir listo', () {
    var v = unirseACampana(nuevaCampana(ana), beto)!;
    v = anotarEnCampana(v, 'a', 1, 1, 50, 3);
    v = anotarEnCampana(v, 'b', 1, 1, 30, 3);
    v = {...v, 'listos': {'a': 2, 'b': 2}};
    expect(Campana.deMapa('X', v)!.arrancan, isTrue);
    v = elegirEnCampana(v, 2, 1);
    var c = Campana.deMapa('X', v)!;
    expect((c.ronda, c.mision, c.arrancan, c.listos.isEmpty), (2, 1, false, true));
    expect(Campana.deMapa('X', elegirEnCampana(v, 1, 7))!.mision, 1, reason: 'una ronda que ya pasó no cambia');
    expect(Campana.deMapa('X', elegirEnCampana(v, 2, 99))!.mision, 1, reason: 'una misión que no existe');
    // Juegan otra vez la misión 1: los puntos de esa misión se suman.
    v = anotarEnCampana(v, 'a', 2, 1, 20, 1);
    v = anotarEnCampana(v, 'b', 2, 1, 10, 3);
    c = Campana.deMapa('X', v)!;
    expect((c.puntos('a', 1), c.vecesJugada(1), c.total('a'), c.ronda, c.mision), (70, 2, 70, 3, 2));
  });

  test('el que se queda sin vidas pierde la campaña', () {
    var v = unirseACampana(nuevaCampana(ana), beto)!;
    v = anotarEnCampana(v, 'a', 1, 1, 500, 0);
    var c = Campana.deMapa('X', v)!;
    expect((c.terminada, c.ganador?.uid, c.arrancan), (true, 'b', false), reason: 'aunque Ana sumó más XP');
    v = anotarEnCampana(v, 'b', 1, 1, 20, 0);
    c = Campana.deMapa('X', v)!;
    expect(c.ganador?.uid, 'a', reason: 'los dos sin vidas: gana el que sumó más XP');
  });

  test('una campaña de antes (misión tras misión) sigue: la ronda N fue la misión N', () {
    final v = {
      ...unirseACampana(nuevaCampana(ana), beto)!,
      'mision': 3,
      'xp': {
        'a': {'m1': 10, 'm2': 20},
        'b': {'m1': 5},
      },
    }..remove('ronda');
    final c = Campana.deMapa('X', v)!;
    expect((c.ronda, c.mision, c.total('a'), c.puntos('a', 2), c.rondas[2]), (3, 3, 30, 20, 2));
    final n = Campana.deMapa('X', anotarEnCampana(v, 'b', 2, 2, 7, 2))!;
    expect((n.ronda, n.puntos('b', 2), n.total('a')), (3, 7, 30));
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
    await ra.anotarCampana(codigo, 'a', 1, 1, 40, 2);
    expect((vistas.last.ronda, vistas.last.mision, vistas.last.arrancan, vistas.last.vidasDe('a')), (2, 2, false, 2));
    await rb.elegirMisionCampana(codigo, 2, 9);
    expect(vistas.last.mision, 9);
    await sub.cancel();
  });

  testWidgets('campaña: ventana grande, el rival entra con el código y eligen la misión, suman XP y arrastran las vidas', (t) async {
    SharedPreferences.setMockInitialValues({'nombre': 'Ana', 'sexo': 'f', 'puesto': ['policia'], 'sinIntro': true});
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

    // Juega una ronda: Beto toma un mango y termina; Ana cumple dos objetivos y termina con
    // [vidas] (0: se quedó sin vidas).
    Future<void> ronda(int r, int mision, {required int vidasAntes, required int vidas}) async {
      await t.runAsync(() => rb.listoCampana(codigo, 'b', r));
      await espera(70);
      expect(j.jugando, isTrue, reason: 'ronda $r');
      expect((j.nivel.numero, j.enCampana, j.duelo?.rival.nombre, j.rondaCampana), (mision, true, 'Beto', r));
      expect(j.mundo.vidas, vidasAntes, reason: 'empieza con las vidas de la ronda anterior');
      if (j.mundo.jefe != null) expect(j.mundo.jefe!.vida, j.mundo.nivel.vidaJefe * 2, reason: 'en línea el jefe tiene el doble de vida');
      final b = Duelo(partida: rb.partida(salaCampana(codigo, r), 'a'), yo: beto, rival: ana);
      final mb = Mundo(nivel: niveles[mision - 1])..enLinea = true;
      b.cuadro(mb, pasoPose);
      mb.reclamos.add('m${mb.mangos.indexWhere((g) => !g.dorado)}');
      b.cuadro(mb, 0);
      await espera(2);
      j.mundo.reclamos.addAll(['c0', 'c1']);
      await espera(1);
      if (vidas == 0) {
        j.mundo.perdio = true;
      } else {
        j.mundo
          ..vidas = vidas
          ..gano = true
          ..ganoT = 10;
      }
      await espera(3);
      b.terminar(gano: true);
      await espera(2);
      expect(find.byType(ResumenFinCampana), findsOneWidget);
      await t.runAsync(() => rb.anotarCampana(codigo, 'b', r, mision, b.misPuntos, 3));
      await t.runAsync(b.cerrar);
      await espera(2);
    }

    // Ronda 1, Misión 1: Ana termina con 2 vidas.
    await ronda(1, 1, vidasAntes: vidasCampana, vidas: 2);
    expect(find.text('¡Ganaste el duelo!'), findsOneWidget);
    expect(find.widgetWithText(TarjetaPuntos, '${2 * xpDueloObjetivo} XP'), findsOneWidget);
    expect(find.widgetWithText(TarjetaPuntos, '2'), findsOneWidget, reason: 'las vidas que se lleva');
    // Beto ya escogió la Misión 5 y está listo: se le avisa a Ana.
    await t.runAsync(() => rb.elegirMisionCampana(codigo, 2, 5));
    await t.runAsync(() => rb.listoCampana(codigo, 'b', 2));
    await espera(2);
    expect(find.text('¡Beto ya quiere jugar la Misión 5!'), findsOneWidget);
    await t.ensureVisible(find.text('Elegir la próxima misión'));
    await t.pump();
    await t.tap(find.text('Elegir la próxima misión'));
    await espera(4);
    expect(j.duelo, isNull);
    expect(find.byType(VentanaModo), findsNothing, reason: 'vuelve directo a su campaña');
    expect(find.text('Misión 5 · ¡ahora!'), findsOneWidget);
    expect(find.text('Tú ${2 * xpDueloObjetivo}  ·  Beto $xpDueloMango'), findsOneWidget, reason: 'los puntos en la tarjeta de la misión jugada');
    expect(find.widgetWithText(TarjetaPuntos, '2'), findsOneWidget);

    // Al azar: otra misión (y Beto tiene que volver a decir listo).
    await t.tap(find.text('Al azar'));
    await espera(2);
    final azar = Campana.deMapa(codigo, s.campanas[codigo])!;
    expect((azar.ronda, azar.mision == 5, azar.listos['b']), (2, false, null));

    // Ana prefiere repetir la Misión 1: toca su tarjeta y luego juega.
    await t.tap(find.text('Misión 1'));
    await espera(2);
    expect(find.text('Misión 1 · ¡ahora!'), findsOneWidget);
    await t.tap(find.text('Jugar Misión 1'));
    await espera(2);

    // Ronda 2, otra vez la Misión 1: empieza con 2 vidas y se queda sin ninguna.
    await ronda(2, 1, vidasAntes: 2, vidas: 0);
    expect(find.text('Ganó Beto la campaña'), findsOneWidget);
    await t.ensureVisible(find.text('Ver la campaña'));
    await t.pump();
    await t.tap(find.text('Ver la campaña'));
    await espera(4);
    final c = Campana.deMapa(codigo, s.campanas[codigo])!;
    expect((c.terminada, c.ganador?.uid, c.total('a'), c.vecesJugada(1)), (true, 'b', 4 * xpDueloObjetivo, 2));
    expect(find.text('Ganó Beto'), findsOneWidget);
    expect(find.text('Te quedaste sin vidas.'), findsOneWidget);
    expect(find.text('×2  Tú ${4 * xpDueloObjetivo}  ·  Beto ${2 * xpDueloMango}'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });
}
