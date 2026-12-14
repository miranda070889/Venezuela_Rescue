// Duelo en línea: dos jugadores unidos por la red en memoria (sin Firebase).
import 'dart:io';
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart';
import 'package:iguana/main.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pantalla_salas.dart';
import 'package:iguana/pintor.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ana = Jugador(uid: 'a', nombre: 'Ana', sexo: 'f', puesto: ['policia']);
const beto = Jugador(uid: 'b', nombre: 'Beto', sexo: 'm', puesto: []);

void main() {
  test('sin códigos: el segundo que busca entra a la sala del primero', () async {
    final s = ServidorLocal();
    final ra = RedLocal(s, 'a'), rb = RedLocal(s, 'b'), rc = RedLocal(s, 'c');
    final a = await ra.buscarSala(1, ana);
    expect(a.rival, isNull);
    final llega = ra.esperarRival(1, a.sala).first;
    final b = await rb.buscarSala(1, beto);
    expect((b.sala, b.rival?.uid), (a.sala, 'a'));
    expect((await llega).nombre, 'Beto');
    // Ya están los dos: el tercero no entra ahí, abre otra sala.
    final c = await rc.buscarSala(1, const Jugador(uid: 'c', nombre: 'Caro', sexo: 'f', puesto: []));
    expect(c.rival, isNull);
    expect(c.sala, isNot(a.sala));
    // Cancelar la quita.
    await rc.cancelarSala(1, c.sala);
    expect(s.salas, isEmpty);
  });

  group('en la partida', () {
    late Mundo ma, mb;
    late Duelo da, db;

    setUp(() {
      final s = ServidorLocal();
      ma = Mundo(nivel: nivel1)..enLinea = true;
      mb = Mundo(nivel: nivel1)..enLinea = true;
      da = Duelo(partida: RedLocal(s, 'a').partida('x', 'b'), yo: ana, rival: beto);
      db = Duelo(partida: RedLocal(s, 'b').partida('x', 'a'), yo: beto, rival: ana);
      da.cuadro(ma, 0);
      db.cuadro(mb, 0);
    });

    test('los dos ven el mismo nivel', () {
      expect([for (final g in ma.mangos) (g.x, g.y)], [for (final g in mb.mangos) (g.x, g.y)]);
      expect([for (final i in ma.iguanas) (i.id, i.tipo, i.x)], [for (final i in mb.iguanas) (i.id, i.tipo, i.x)]);
      expect(ma.iguanas.every((i) => i.id >= 0), isTrue);
    });

    test('el primero que toma un mango se lo queda; al otro le desaparece', () {
      final k = ma.mangos.indexWhere((g) => !g.dorado);
      final g = ma.mangos[k];
      ma
        ..x = g.x
        ..y = g.y + 20
        ..invul = 99;
      ma.actualizar(.016);
      expect(ma.reclamos, contains('m$k'));
      da.cuadro(ma, .016);
      expect(ma.reclamos, isEmpty);
      expect(da.mios, {'m$k'});
      expect(db.suyos, {'m$k'});
      expect(mb.mangos[k].tomado, isTrue);
      expect((da.misPuntos, db.puntosRival), (xpDueloMango, xpDueloMango));
      // Si el otro lo pide después (le llegó tarde), no cuenta.
      db.partida.reclamar('m$k');
      expect(db.mios, isEmpty);
    });

    test('vencer a un enemigo: lo pierde el rival y da XP', () {
      final i = mb.iguanas.firstWhere((i) => i.tipo != Tipo.jefe);
      ma.reclamos.add('e${i.id}');
      da.cuadro(ma, .016);
      expect(i.viva, isFalse);
      expect(da.misPuntos, xpDueloEnemigo);
      // Fuera del duelo también da XP.
      final m = Mundo(nivel: nivel1)
        ..gano = true
        ..reparados = minObjetivos
        ..vencidos = 4;
      expect(m.xpEnemigos, 4 * xpEnemigo);
      expect(m.xp, xpMundo + m.xpObjetivos + m.xpTiempo + 4 * xpEnemigo);
    });

    test('comparten la vida del jefe; el último golpe se lo lleva quien lo dio', () {
      final ja = ma.iguanas.firstWhere((i) => i.tipo == Tipo.jefe), jb = mb.iguanas.firstWhere((i) => i.tipo == Tipo.jefe);
      final vida = jb.vida;
      ma.golpesJefe.add(2);
      da.cuadro(ma, .016);
      expect(jb.vida, vida - 2);
      expect(ja.vida, vida, reason: 'el propio golpe ya se descontó al darlo');
      mb.golpeRivalAlJefe(jb.vida); // Como si lo hubiera rematado Ana.
      expect((jb.viva, mb.gano), (false, true));
      expect(mb.reclamos, isEmpty, reason: 'el último golpe fue del rival: aquí no se reclama');
    });

    test('las cornetas que apaga el rival quedan apagadas', () {
      ma.reclamos.add('c1');
      da.cuadro(ma, .016);
      expect(mb.postes[1].listo, isTrue);
      expect(db.puntosRival, xpDueloCorneta);
    });

    test('el rival se mueve suave entre las muestras', () async {
      for (var k = 0; k < 6; k++) {
        ma
          ..x = 1000.0 + k * 30
          ..dir = 1;
        da.cuadro(ma, pasoPose);
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      final p = db.poseRival()!;
      expect(p.x, inInclusiveRange(1000, 1150));
      expect(p.izq, isFalse);
      expect(p.vx, greaterThan(40), reason: 'se ve corriendo');
    });

    test('terminan los dos: se sabe quién ganó', () async {
      ma.reclamos.add('c0');
      da.cuadro(ma, 0);
      da.terminar(gano: true);
      expect(da.decidido, isFalse);
      db.terminar(gano: false);
      expect((da.decidido, da.estadoRival, da.misPuntos > da.puntosRival), (true, EstadoRival.perdio, true));
      await db.cerrar();
    });

    test('si el rival se va, el duelo queda decidido al terminar', () async {
      await db.cerrar();
      expect(da.estadoRival, EstadoRival.seFue);
      da.terminar(gano: false);
      expect(da.decidido, isTrue);
    });
  });

  testWidgets('salas: busca rival, cuenta 3, juegan y al final suma la XP del duelo', (t) async {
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
    // Beto ya está esperando.
    final rb = RedLocal(s, 'b');
    final sb = await rb.buscarSala(1, beto);

    await t.tap(find.text('Duelo en línea'));
    await espera(3);
    expect(find.byType(PantallaSalas), findsOneWidget);
    expect(find.text('Misión 2 · pronto'), findsOneWidget);
    await t.tap(find.text('Buscar rival'));
    await espera(2);
    expect(find.text('¡Rival: Beto!'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await espera(70);
    expect(j.jugando, isTrue);
    expect(j.duelo?.rival.nombre, 'Beto');
    expect(j.mundo.enLinea, isTrue);
    expect(j.pintor.fantasma, isNull);
    expect(find.textContaining('Tú 0'), findsOneWidget);

    // Beto juega: se mueve al lado de Ana y toma un mango.
    final b = Duelo(partida: rb.partida(sb.sala, 'a'), yo: beto, rival: ana);
    final mb = Mundo(nivel: nivel1)..enLinea = true;
    for (var k = 0; k < 4; k++) {
      mb
        ..x = j.mundo.x + 160
        ..dir = -1;
      b.cuadro(mb, pasoPose);
      await espera(2);
    }
    expect(j.duelo!.poseRival(), isNotNull);
    mb.reclamos.add('m0');
    b.cuadro(mb, 0);
    await espera(1);
    expect(j.mundo.mangos[0].tomado, isTrue);
    expect(find.textContaining('Beto 1'), findsOneWidget);
    expect(t.takeException(), isNull);

    // Ana apaga una corneta y se queda sin vidas; Beto termina después.
    j.mundo.reclamos.add('c0');
    await espera(1);
    final xpAntes = j.progreso.xp;
    j.mundo.perdio = true;
    await espera(3);
    expect(j.overlays.isActive('finDuelo'), isTrue);
    expect(find.text('Esperando a Beto'), findsOneWidget);
    expect(j.progreso.xp, xpAntes);
    b.terminar(gano: true);
    await espera(1);
    expect(find.text('¡Ganaste el duelo!'), findsOneWidget);
    expect(j.progreso.xp, xpAntes + xpDueloCorneta);
    await t.ensureVisible(find.text('Menú principal'));
    await t.pump();
    await t.tap(find.text('Menú principal'));
    await espera(3);
    expect(j.duelo, isNull);
    expect(j.progreso.xp, xpAntes + xpDueloCorneta, reason: 'se suma una sola vez');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });

  testWidgets('foto: el rival con sus colores al lado del jugador', (tester) async {
    await tester.runAsync(() async {
      final f = File('C:/Windows/Fonts/seguibl.ttf');
      if (f.existsSync()) {
        await (FontLoader('Segoe UI')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())))).load();
      }
      final dir = Directory('build/capturas')..createSync(recursive: true);
      final pintor = Pintor();
      await pintor.cargar();
      final s = ServidorLocal();
      final yo = Duelo(partida: RedLocal(s, 'a').partida('x', 'b'), yo: ana, rival: beto);
      final el = Duelo(partida: RedLocal(s, 'b').partida('x', 'a'), yo: beto, rival: ana);
      pintor.ponerRival(yo);
      final m = Mundo(nivel: nivel1)
        ..x = 300
        ..avisoT = 0;
      final mb = Mundo(nivel: nivel1)
        ..x = 480
        ..dir = -1;
      for (var k = 0; k < 4; k++) {
        el.cuadro(mb, pasoPose);
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
      pintor.pintar(Canvas(PictureRecorder()), const Size(1280, 720), m, .016);
      final rec = PictureRecorder();
      pintor.pintar(Canvas(rec), const Size(1280, 720), m, .9);
      final im = await rec.endRecording().toImage(1280, 720);
      File('${dir.path}/duelo_rival.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
    });
  });
}
