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

import 'nivel_test.dart' show jugarAgua, jugarSolo;
import 'carrera_test.dart' show manejar;
import 'huida_test.dart' show bot;
import 'medanos_test.dart' show jugarMedanos;
import 'basurero_test.dart' show jugarBasurero;
import 'minas_test.dart' show jugarMinas;
import 'zoo_test.dart' show jugarZoo;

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

  test('unirse a una sala: el primer intento de Firebase llega vacío y no se abandona', () {
    final vacio = unirseASala(null, beto);
    expect((vacio.cambio.aborted, vacio.rival), (false, null));
    final sala = {'estado': 'espera', 'a': ana.aMapa()};
    final entra = unirseASala(sala, beto);
    expect((entra.cambio.aborted, entra.rival?.uid), (false, 'a'));
    expect((entra.cambio.value as Map)['estado'], 'lista');
    expect(unirseASala(sala, ana).cambio.aborted, isTrue, reason: 'su propia sala');
    expect(unirseASala(entra.cambio.value, beto).cambio.aborted, isTrue, reason: 'ya está llena');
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

    test('anfitrión hay uno solo: el mismo en los dos teléfonos', () {
      expect((da.anfitrion, db.anfitrion), (true, false));
      expect((ma.enemigosRemotos, mb.enemigosRemotos), (false, true));
    });

    test('los disparos del rival se ven salir, pero no hacen daño', () async {
      ma
        ..x = 1000
        ..dir = 1
        ..entrada.luz = true;
      ma.actualizar(.016);
      final mio = ma.proyectiles.singleWhere((p) => p.tipo == TipoProy.luz);
      da.cuadro(ma, .016);
      expect(ma.tiros, isEmpty);
      // Sale cuando el dibujo del rival llega a ese momento (un poco atrás).
      db.cuadro(mb, 0);
      expect(mb.proyectiles.where((p) => p.ajeno), isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 250));
      db.cuadro(mb, 0);
      final suyo = mb.proyectiles.singleWhere((p) => p.ajeno);
      expect(suyo.vx, closeTo(mio.vx, 1));
      expect(suyo.vy, closeTo(mio.vy, 1));
      expect(suyo.poder, mio.poder);
      expect(suyo.y, closeTo(mio.y, 2));
      expect(suyo.x, inInclusiveRange(mio.x - 2, mio.x + 150), reason: 'adelantado lo que se atrasó');
      // Choca con un enemigo y se apaga, sin hacerle nada.
      final i = mb.iguanas.firstWhere((i) => i.tipo == Tipo.murcielago);
      final vida = i.vida;
      suyo
        ..x = i.x
        ..y = i.y - 10
        ..vx = 0
        ..vy = 0;
      mb.actualizar(.016);
      expect((suyo.muerto, i.vida, i.viva, mb.golpes.length), (true, vida, true, 0));
    });

    test('los enemigos van por el jugador que tengan más cerca', () {
      // Un mono a casi 2000 del jugador: solo, no le tira nada.
      Mundo sola() => Mundo(nivel: nivel1)..invul = 99;
      final m = sola(), mono = m.iguanas.firstWhere((i) => i.tipo == Tipo.mono);
      for (var k = 0; k < 300; k++) {
        m.actualizar(1 / 60);
      }
      expect(m.proyectiles.where((p) => p.tipo == TipoProy.piedra), isEmpty);
      // Con el rival al lado del mono, se la tira al rival (hacia su lado, no hacia este jugador).
      final d = sola()..rival = (x: mono.x + 300, y: 0, vx: 0);
      for (var k = 0; k < 300; k++) {
        d.actualizar(1 / 60);
      }
      final piedras = d.proyectiles.where((p) => p.tipo == TipoProy.piedra || p.tipo == TipoProy.lanzada).toList();
      // El primer mono le tira hacia la derecha (el jugador está a la izquierda) y los demás
      // monos también van por el rival, que les queda más cerca.
      expect(piedras.where((p) => p.vx > 0), isNotEmpty);
      expect(d.iguanas.where((i) => i.tipo == Tipo.mono).every((i) => i.alRival), isTrue);
      expect(d.sonidos, isEmpty, reason: 'pasa lejos de este jugador: no se oye');
      // Este jugador más cerca que el rival: va por él.
      final c = sola()
        ..x = mono.x - 250
        ..rival = (x: mono.x + 900, y: 0, vx: 0);
      for (var k = 0; k < 300; k++) {
        c.actualizar(1 / 60);
      }
      expect(c.iguanas.firstWhere((i) => i.tipo == Tipo.mono).alRival, isFalse);
      expect(c.proyectiles.where((p) => p.tipo == TipoProy.piedra && p.vx < 0), isNotEmpty);
    });

    test('los murciélagos de la cueva atacan al rival aunque este jugador siga afuera', () {
      final m = Mundo(nivel: nivel1)..invul = 99;
      final bat = m.iguanas.firstWhere((i) => i.tipo == Tipo.murcielago);
      m.rival = (x: bat.x + 150, y: 0, vx: 0);
      final estados = <String>{};
      for (var k = 0; k < 600; k++) {
        m.actualizar(1 / 60);
        estados.add(bat.estado);
      }
      expect(estados, containsAll(['mira']));
      expect(m.dentro, isFalse, reason: 'el jugador sigue afuera');
    });

    test('el invitado ve a los enemigos donde los tiene el anfitrión', () async {
      final ia = ma.iguanas.firstWhere((i) => i.tipo == Tipo.murcielago), ib = mb.iguanas.firstWhere((i) => i.id == ia.id);
      ma.x = ia.x - 200;
      ia
        ..x += 333
        ..y = -150
        ..estado = 'grita'
        ..dir = 1;
      da.cuadro(ma, pasoPose);
      await Future<void>.delayed(const Duration(milliseconds: 250));
      db.cuadro(mb, 0);
      expect((ib.x, ib.y, ib.estado, ib.dir), (ia.x.roundToDouble(), -150, 'grita', 1));
      // Lo que el anfitrión no mueve, en el invitado no se mueve solo.
      final antes = ib.x;
      mb.actualizar(.5);
      expect(ib.x, antes);
    });

    test('el golpe del invitado se ve al momento; lo cuenta el anfitrión y se le anota a él', () {
      final ib = mb.iguanas.firstWhere((i) => i.tipo == Tipo.murcielago), ia = ma.iguanas.firstWhere((i) => i.id == ib.id);
      mb.proyectiles.add(Proyectil(TipoProy.luz, ib.x, ib.y - 10, 0, 0, poder: poderes.first));
      mb.actualizar(.016);
      expect(ib.viva, isFalse, reason: 'el invitado no espera a la red para verlo caer');
      expect(mb.golpes, [(ib.id, 1)]);
      expect(mb.reclamos, isEmpty, reason: 'quién lo venció lo anota el anfitrión');
      db.cuadro(mb, 0);
      expect(ia.viva, isFalse);
      expect(ma.vencidos, 0);
      da.cuadro(ma, 0);
      expect(db.mios, {'e${ib.id}'});
      expect(da.suyos, {'e${ib.id}'});
      expect(da.mios, isEmpty);
      expect(db.misPuntos, xpDueloEnemigo);
    });

    test('el jefe tiene una sola vida, la del anfitrión; el que lo remata se lo lleva', () async {
      final ja = ma.jefe!, jb = mb.jefe!;
      final vida = ja.vida;
      mb.golpes.add((jb.id, 2));
      db.cuadro(mb, 0);
      expect(ja.vida, vida - 2);
      // La foto del anfitrión trae la vida que queda.
      ma.x = ja.x - 300;
      da.cuadro(ma, pasoPose);
      await Future<void>.delayed(const Duration(milliseconds: 250));
      db.cuadro(mb, 0);
      expect(jb.vida, vida - 2);
      // El invitado lo remata.
      ma.golpeDelRival(ja.id, ja.vida);
      expect((ja.viva, ma.gano, ma.reclamos.length), (false, true, 0));
      da.cuadro(ma, 0);
      expect((jb.viva, mb.gano), (false, true), reason: 'termina la misión para los dos');
      expect(db.mios, {'jefe'});
      expect(da.puntosRival, xpDueloJefe);
    });

    test('las balas de los enemigos le llegan al invitado y vuelan por su cuenta', () async {
      ma.proyectiles.add(Proyectil(TipoProy.sonido, 400, -100, -240, 0));
      da.cuadro(ma, 0);
      da.cuadro(ma, 0);
      await Future<void>.delayed(const Duration(milliseconds: 250));
      db.cuadro(mb, 0);
      final b = mb.proyectiles.singleWhere((p) => p.tipo == TipoProy.sonido);
      expect((b.vx, b.y), (-240, -100));
      expect(b.x, inInclusiveRange(400 - 240 * .2, 400), reason: 'adelantada lo que se atrasó');
    });

    test('si el anfitrión se va, el invitado sigue moviendo a los enemigos', () async {
      await da.cerrar();
      db.cuadro(mb, 0);
      expect(mb.enemigosRemotos, isFalse);
    });

    test('las cornetas que apaga el rival quedan apagadas', () {
      ma.reclamos.add('c1');
      da.cuadro(ma, .016);
      expect(mb.postes[1].listo, isTrue);
      expect(db.puntosRival, xpDueloObjetivo);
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

    test('la salida es pareja: nadie arranca hasta que los dos cargaron, y arrancan a la vez', () async {
      expect((da.falta, db.falta), (null, null));
      da.preparado();
      da.cuadro(ma, pasoPose);
      db.cuadro(mb, pasoPose);
      expect((da.falta, db.falta), (null, null), reason: 'Beto todavía está cargando');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      db.preparado();
      db.cuadro(mb, pasoPose);
      final (fa, fb) = (da.falta!, db.falta!);
      expect(fa, inInclusiveRange(2, cuentaSalida / 1000));
      expect((fa - fb).abs(), lessThan(.05));
    });

    test('si el rival se va mientras se le espera, se arranca igual', () async {
      da.preparado();
      expect(da.falta, isNull);
      await db.cerrar();
      expect(da.falta, lessThanOrEqualTo(0));
    });

    test('si el rival se va, el duelo queda decidido al terminar', () async {
      await db.cerrar();
      expect(da.estadoRival, EstadoRival.seFue);
      da.terminar(gano: false);
      expect(da.decidido, isTrue);
    });
  });

  group('mundo 2', () {
    test('está abierto en línea', () => expect(misionesEnLinea, containsAll([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])));

    test('los ataques de la Iguanota viajan en la foto', () {
      for (final e in ['espera', 'roca', 'lanza', 'salto', 'aire', 'embiste', 'escupe', 'rueda', 'pisoteo', 'mareada', 'vuela']) {
        expect(estadosEnemigo, contains(e));
      }
    });

    test('la planeadora que aterrizó camina también en el invitado', () async {
      final s = ServidorLocal();
      final ma = Mundo(nivel: nivel2)..enLinea = true, mb = Mundo(nivel: nivel2)..enLinea = true;
      final da = Duelo(partida: RedLocal(s, 'a').partida('x', 'b'), yo: ana, rival: beto);
      final db = Duelo(partida: RedLocal(s, 'b').partida('x', 'a'), yo: beto, rival: ana);
      da.cuadro(ma, 0);
      db.cuadro(mb, 0);
      final ia = ma.iguanas.firstWhere((i) => i.tipo == Tipo.planea), ib = mb.iguanas.firstWhere((i) => i.id == ia.id);
      // El invitado dibuja un poco atrás: la foto se manda varias veces, como en el juego.
      Future<void> foto() async {
        for (var k = 0; k < 3; k++) {
          da.cuadro(ma, pasoPose);
          await Future<void>.delayed(const Duration(milliseconds: 120));
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
        db.cuadro(mb, 0);
      }

      ma.x = ia.x - 300;
      ia
        ..estado = 'vuela'
        ..y = -120;
      await foto();
      expect((ib.estado, ib.bajo), ('vuela', false), reason: 'todavía planea');
      ia
        ..y = 0
        ..bajo = true;
      await foto();
      expect((ib.y, ib.bajo), (0, true));
    });

    test('dos jugadores automáticos lo juegan completo en línea', () => simularDuelo(nivel2, jugarSolo));
  });

  group('mundo 3', () {
    test('el desagüe que abre el rival también baja el agua aquí', () {
      final m = Mundo(nivel: nivel3)..enLinea = true;
      m.agua = 150;
      m.tomadoPorRival('c0');
      for (var k = 0; k < 120; k++) {
        m.actualizar(1 / 60);
      }
      expect(m.agua, lessThan(150 - aguaBaja * .5));
      expect(m.reparados, 0, reason: 'el punto es del rival');
    });

    test('dos jugadores automáticos lo juegan completo en línea', () => simularDuelo(nivel3, jugarAgua));
  });

  group('mundo 8', () {
    test('el animal que duerme el rival se duerme aquí y vuela a su jaula', () {
      final m = Mundo(nivel: nivel8)..enLinea = true;
      final i = m.iguanas.firstWhere((i) => i.residente);
      m.tomadoPorRival('e${i.id}');
      expect(i.viva, isFalse);
      for (var k = 0; k < 60 * 3; k++) {
        m.actualizar(1 / 60);
      }
      expect(m.postes[i.poste].dormidos, contains(i.especie));
      expect(m.vencidos, 0, reason: 'el punto es del rival');
    });

    test('dos jugadores automáticos lo juegan completo en línea', () => simularDuelo(nivel8, jugarZoo));
  });

  group('mundo 9', () {
    test('la calle que asfalta el rival queda por asfaltar aquí (cada uno asfalta la suya)', () {
      final m = Mundo(nivel: nivel9)..enLinea = true;
      m.tomadoPorRival('c0');
      expect(m.postes[0].listo, isFalse);
    });

    test('los mangos y las calles suman para los dos, aunque uno vaya detrás', () => cadaUnoSuma(nivel9));

    test('dos jugadores automáticos lo juegan completo en línea', () => simularDuelo(nivel9, manejar, conJefe: false));
  });

  group('mundo 10', () {
    test('el aro que cruzó el rival también lo cruza este jugador (corazón y punto de control)', () {
      final m = Mundo(nivel: nivel10)..enLinea = true;
      m.tomadoPorRival('c0');
      expect(m.postes[0].listo, isFalse);
      for (var k = 0; k < 60 * 60 && m.huida!.aroSig < 1; k++) {
        bot(m);
        m.actualizar(1 / 60);
      }
      expect(m.postes[0].listo, isTrue);
      expect(m.huida!.fallados, isEmpty);
    });

    test('los mangos y los aros suman para los dos, aunque uno vaya detrás', () => cadaUnoSuma(nivel10));

    test('dos jugadores automáticos lo juegan completo en línea', () => simularDuelo(nivel10, (m, _) => bot(m), conJefe: false));
  });

  group('mundo 11', () {
    test('el letrero que clava el rival queda clavado aquí', () {
      final m = Mundo(nivel: nivel11)..enLinea = true;
      m.tomadoPorRival('c0');
      expect(m.postes[0].listo, isTrue);
      expect(m.reparados, 0, reason: 'el punto es del rival');
    });

    test('dos jugadores automáticos lo juegan completo en línea', () => simularDuelo(nivel11, jugarMedanos));
  });

  group('mundo 12', () {
    test('la pepita que saca el rival queda sacada aquí', () {
      final m = Mundo(nivel: nivel12)..enLinea = true;
      m.tomadoPorRival('c0');
      expect(m.postes[0].listo, isTrue);
      expect(m.reparados, 0, reason: 'el punto es del rival');
    });

    test('los dos Ratazos: en línea los dos con el doble de vida', () {
      final m = Mundo(nivel: nivel12)..enLinea = true;
      final js = m.iguanas.where((i) => i.tipo == Tipo.jefe).toList();
      expect([for (final j in js) j.vida], [nivel12.vidaJefe * 2, nivel12.vidaJefe * 2]);
    });

    test('el primer Ratazo que cae no termina la misión; el último sí, para los dos', () async {
      final s = ServidorLocal();
      final ma = Mundo(nivel: nivel12)..enLinea = true, mb = Mundo(nivel: nivel12)..enLinea = true;
      final da = Duelo(partida: RedLocal(s, 'a').partida('x', 'b'), yo: ana, rival: beto);
      final db = Duelo(partida: RedLocal(s, 'b').partida('x', 'a'), yo: beto, rival: ana);
      final (anf, inv, dAnf, dInv) = da.anfitrion ? (ma, mb, da, db) : (mb, ma, db, da);
      dAnf.cuadro(anf, 0);
      dInv.cuadro(inv, 0);
      final ja = anf.iguanas.where((i) => i.tipo == Tipo.jefe).toList(), jb = inv.iguanas.where((i) => i.tipo == Tipo.jefe).toList();
      Future<void> red() async {
        for (var k = 0; k < 3; k++) {
          dAnf.cuadro(anf, 0);
          dInv.cuadro(inv, 0);
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      }

      // El anfitrión vence al primero.
      ja.first.vida = 1;
      anf.golpeDelRival(ja.first.id, 1);
      await red();
      expect((ja.first.viva, anf.gano), (false, false));
      expect((jb.first.viva, jb.last.viva, inv.gano), (false, true, false), reason: 'falta el otro');
      // Y luego al segundo.
      ja.last.vida = 1;
      anf.golpeDelRival(ja.last.id, 1);
      await red();
      expect((anf.gano, inv.gano), (true, true));
      expect(dAnf.mios.union(dAnf.suyos).contains('jefe'), isTrue);
    });

    test('dos jugadores automáticos lo juegan completo en línea', () => simularDuelo(nivel12, jugarMinas));
  });

  group('mundo 13', () {
    test('el punto que limpia el rival queda limpio aquí y sus bolsas desaparecen', () {
      final m = Mundo(nivel: nivel13)..enLinea = true;
      m.tomadoPorRival('c0');
      m.actualizar(1 / 60);
      expect(m.postes[0].listo, isTrue);
      expect(m.bolsas.where((b) => b.punto == 0 && b.donde != DondeBolsa.dentro), isEmpty);
      expect(m.reparados, 0, reason: 'el punto es del rival');
    });

    test('dos jugadores automáticos lo juegan completo en línea', () => simularDuelo(nivel13, jugarBasurero));
  });

  test('en línea los jefes tienen el doble de vida', () {
    for (final n in niveles) {
      final m = Mundo(nivel: n);
      if (m.jefe == null) continue; // La carrera no tiene jefe.
      final antes = m.jefe!.vida;
      m.enLinea = true;
      expect((m.jefe!.vida, m.vidaMaxJefe), (antes * 2, n.vidaJefe * 2), reason: n.nombre);
    }
  });

  testWidgets('salas: busca rival, cuenta 3, juegan y al final suma la XP del duelo', (t) async {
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
    // Beto ya está esperando.
    final rb = RedLocal(s, 'b');
    final sb = await rb.buscarSala(1, beto);

    await t.tap(find.text('Duelo en línea'));
    await espera(3);
    expect(find.byType(PantallaSalas), findsOneWidget);
    // Primero, en grande: PVP o Campaña.
    expect(find.text('¿Cómo quieres jugar?'), findsOneWidget);
    expect(find.text('Buscar rival'), findsNothing);
    await t.tap(find.text('PVP'));
    await t.tap(find.text('Continuar'));
    await espera(2);
    expect(find.text('¿Cómo quieres jugar?'), findsNothing);
    expect(find.text('Modo PVP'), findsOneWidget);
    expect(find.textContaining('· pronto'), findsNothing, reason: 'todas las misiones se juegan en línea');
    expect(find.text('Misión 10'), findsOneWidget);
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
    // Beto todavía carga: Ana lo espera sin moverse.
    b.cuadro(mb, pasoPose);
    await espera(3);
    expect(j.salida.value, 'Esperando a Beto…');
    expect(j.mundo.tiempo, 0);
    b.preparado();
    b.cuadro(mb, pasoPose);
    await espera(3);
    expect(j.salida.value, anyOf('3', '2'));
    for (var i = 0; i < 60 && j.salida.value != null; i++) {
      await espera(5);
    }
    expect(j.salida.value, isNull);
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
    expect(j.progreso.xp, xpAntes + xpDueloObjetivo);
    await t.ensureVisible(find.text('Menú principal'));
    await t.pump();
    await t.tap(find.text('Menú principal'));
    await espera(3);
    expect(j.duelo, isNull);
    expect(j.progreso.xp, xpAntes + xpDueloObjetivo, reason: 'se suma una sola vez');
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

/// En las carreras, lo que toma uno no se lo quita al otro.
void cadaUnoSuma(Nivel nivel) {
  final s = ServidorLocal();
  final ma = Mundo(nivel: nivel)..enLinea = true, mb = Mundo(nivel: nivel)..enLinea = true;
  final da = Duelo(partida: RedLocal(s, 'a').partida('x', 'b'), yo: ana, rival: beto);
  final db = Duelo(partida: RedLocal(s, 'b').partida('x', 'a'), yo: beto, rival: ana);
  final dorado = ma.mangos.indexWhere((g) => g.dorado);
  for (final (m, d) in [(ma, da), (mb, db)]) {
    m.reclamos.addAll(['c0', 'e1', 'm$dorado']);
    d.cuadro(m, 0);
  }
  const todo = xpDueloObjetivo + xpDueloEnemigo + xpDueloDorado;
  expect((da.misPuntos, da.puntosRival, db.misPuntos, db.puntosRival), (todo, todo, todo, todo));
  expect((ma.mangos[dorado].tomado, mb.mangos[dorado].tomado, mb.enemigosRemotos), (false, false, false));
}

/// Dos jugadores automáticos juegan [nivel] completo, unidos por la red en memoria.
/// Sin [conJefe] (la huida y la carrera) no hay jefe que rematar ni enemigos que persigan.
Future<void> simularDuelo(Nivel nivel, void Function(Mundo, double) jugar, {bool conJefe = true}) async {
    final s = ServidorLocal();
    final ma = Mundo(nivel: nivel)..enLinea = true, mb = Mundo(nivel: nivel)..enLinea = true;
    final da = Duelo(partida: RedLocal(s, 'a').partida('x', 'b'), yo: ana, rival: beto);
    final db = Duelo(partida: RedLocal(s, 'b').partida('x', 'a'), yo: beto, rival: ana);
    final (anf, inv, dAnf, dInv) = da.anfitrion ? (ma, mb, da, db) : (mb, ma, db, da);
    for (final m in [ma, mb]) {
      m.vidas = 99;
    }
    dAnf.cuadro(anf, 0);
    dInv.cuadro(inv, 0);
    final vistos = <String>{}, raros = <String>{};
    var t = 0.0, alRival = 0;
    const paso = 1 / 60;
    while (t < 600 && !(ma.gano && mb.gano)) {
      for (final (m, d) in [(ma, da), (mb, db)]) {
        if (m.gano) continue;
        jugar(m, t);
        m.actualizar(paso);
        m.sonidos.clear();
        d.cuadro(m, paso);
      }
      for (final i in anf.iguanas) {
        if (!i.viva) continue;
        (estadosEnemigo.contains(i.estado) ? vistos : raros).add('${i.tipo.name}:${i.estado}');
        if (i.alRival) alRival++;
      }
      t += paso;
      // Que la red en memoria entregue lo de este cuadro.
      await Future<void>.delayed(Duration.zero);
    }
    // Lo último (quién remató al jefe) termina de llegar por la red.
    for (var k = 0; k < 5; k++) {
      da.cuadro(ma, 0);
      db.cuadro(mb, 0);
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    // ignore: avoid_print
    print('t=${t.round()} anfitrión x=${anf.x.round()} postes=${anf.listos} · invitado x=${inv.x.round()} postes=${inv.listos} · '
        'XP ${dAnf.misPuntos}/${dInv.misPuntos} · vistos=$vistos');
    expect(raros, isEmpty, reason: 'estados que no viajan en la foto');
    expect(ma.gano && mb.gano, isTrue, reason: 'vencido el jefe, termina para los dos');
    expect(anf.listos, anf.postes.length);
    expect(inv.listos, inv.postes.length, reason: 'los postes que repara el rival quedan reparados');
    expect(dAnf.mios.intersection(dAnf.suyos), isEmpty, reason: 'nada se lo quedan los dos');
    if (!conJefe) {
      expect(dAnf.misPuntos, greaterThan(0));
      expect(dInv.misPuntos, greaterThan(0), reason: 'el invitado también suma');
      return;
    }
    expect(alRival, greaterThan(0), reason: 'los enemigos también van por el invitado');
    expect(dAnf.mios.contains('jefe') != dAnf.suyos.contains('jefe'), isTrue, reason: 'el jefe se lo lleva uno solo');
    expect(dAnf.misPuntos + dInv.misPuntos, greaterThan(xpDueloJefe));
}
