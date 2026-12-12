import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';

const dt = 1 / 60;

void pasos(Mundo m, int n) {
  for (var i = 0; i < n; i++) {
    m.actualizar(dt);
  }
}

Mundo solo([double x = 300]) => Mundo(nivel: nivel4)
  ..x = x
  ..iguanas.removeWhere((i) => i.tipo != Tipo.jefe);

Mundo enGuarida() => solo(nivel4.inicioJefe + 300)
  ..enJefe = true
  ..vidas = 99;

/// Jugador automático. El novato solo dispara de frente y casi no esquiva.
void jugar(Mundo m, {required bool novato}) {
  final e = m.entrada..luz = true;
  e.izq = e.der = e.abajo = false;
  if (m.vy >= 0) e.salto = false;
  e.angulo = null;
  if (!novato) {
    Iguana? b;
    var mejor = 430.0;
    for (final i in m.iguanas) {
      if (!i.viva || (i.tipo == Tipo.jefe && !m.enJefe)) continue;
      final d = sqrt(pow(i.x - m.x, 2) + pow(i.y - m.y + 40, 2));
      if (d < mejor) {
        mejor = d;
        b = i;
      }
    }
    if (b != null) e.angulo = atan2(b.y - b.alto * .5 - (m.y - 72), b.x - m.x);
    if (m.proyectiles.any((p) => p.poder == null && (p.x - m.x).abs() < 110 && (p.y - m.y).abs() < 170)) e.escudo = true;
  }
  // Ratón u onda cerca: salta.
  final lejosDeHueco = !m.huecos.any((h) => h.a > m.x + 40 && h.a - m.x < 300);
  if (m.suelo && lejosDeHueco && m.iguanas.any((i) => i.viva && i.tipo == Tipo.raton && (i.y - m.y).abs() < 60 && (i.x - m.x).abs() < 130)) e.salto = true;
  if (!novato && m.suelo && m.proyectiles.any((p) => p.tipo == TipoProy.onda && (p.x - m.x).abs() < 130)) e.salto = true;
  final d = m.derrumbes.firstOrNull;
  if (m.enJefe) {
    final j = m.jefe!, dx = j.x - m.x;
    e.der = dx > 330 || (dx > 0 && m.dir < 0);
    e.izq = dx < -330 || (dx < 0 && m.dir > 0);
    final g = [...m.grietas.map((g) => g.x), ...m.derrumbes.map((d) => d.x)].where((gx) => (gx - m.x).abs() < 130).firstOrNull;
    if (g != null) {
      e.der = m.x >= g;
      e.izq = !e.der;
    }
    // Un hoyo cerca: lo cruza de un salto, sin frenar encima.
    final h = m.huecos.where((h) => h.a > m.x - 260 && h.b < m.x + 260 && (h.a > m.x || h.b < m.x)).firstOrNull;
    if (h != null && m.suelo) {
      final cruza = h.a > m.x ? h.a - m.x < 70 : m.x - h.b < 70;
      if (cruza) {
        e.der = h.a > m.x;
        e.izq = !e.der;
        e.salto = true;
      } else if (m.vx.abs() < 60) {
        // Lejos del borde y casi quieto: no se acerca sin necesidad.
        if (h.a > m.x && dx < 380) e.der = false;
        if (h.b < m.x && dx > -380) e.izq = false;
      }
    }
    // Arriba de una losa: dispara hacia abajo.
    if (novato && m.suelo && m.y < -30 && dx.abs() < 420) e.abajo = true;
    // En el aire sobre un hoyo: sigue de largo hasta el otro lado.
    if (!m.suelo && m.vx.abs() > 20 && (m.huecoEn(m.x) != null || m.huecoEn(m.x + m.vx.sign * 90) != null)) {
      e.der = m.vx > 0;
      e.izq = m.vx < 0;
    }
    if (!novato && j.estado == 'embiste' && dx.abs() < 300 && m.suelo) e.salto = true;
  } else {
    final pend = m.postes.where((p) => !p.listo && p.x - m.x < 170 && m.x - p.x < 100).firstOrNull;
    if (d != null && (d.x - m.x).abs() < sismoAncho / 2 + 50) {
      // Sale de la sombra por el lado más cercano.
      final adelante = m.x > d.x - 90 || m.vx > 250;
      e.der = adelante;
      e.izq = !adelante;
    } else if (d != null && d.x > m.x && d.x - m.x < 300) {
      e.izq = m.vx > 60; // Frena y espera.
    } else if (pend != null) {
      e.der = m.x < pend.x - 70;
      e.izq = m.x > pend.x + 70 || (!e.der && m.vx > 60);
    } else {
      e.der = true;
    }
  }
  final va = m.vx.abs() > 40 || e.der;
  final alcance = 60 + m.vx.abs() * .12;
  final pila = m.plataformas.any((p) => p.solida && p.y < m.y - 5 && (m.dir > 0 ? p.x > m.x - 10 && p.x - m.x < alcance : p.x + p.w < m.x + 10 && m.x - p.x - p.w < alcance));
  final hueco = m.y > -5 && m.huecoEn(m.x + m.dir * (30 + m.vx.abs() * .05)) != null;
  if (m.suelo && va && (pila || hueco)) e.salto = true;
  if (!m.suelo && m.vy < 0) e.salto = true;
}

(Mundo, double) partida({required bool novato, int vidas = 3}) {
  final m = Mundo(nivel: nivel4)..vidas = vidas;
  var t = 0.0;
  while (t < 500 && !m.gano && !m.perdio) {
    final v = m.vidas;
    jugar(m, novato: novato);
    m.actualizar(dt);
    m.sonidos.clear();
    t += dt;
    // ignore: avoid_print
    if (m.vidas < v) print('murio [${m.jefe?.vida}] [${m.jefe?.estado}] en x=${m.x.round()} y=${m.y.round()} t=${t.round()} h=${m.huecos.where((h) => h.a > 21000).map((h) => h.a.round())} punto=${m.puntoX.round()}');
  }
  // ignore: avoid_print
  print('novato=$novato t=${t.round()} x=${m.x.round()} centros=${m.reparados} vidas=${m.vidas} corazones=${m.corazones} mangos=${m.cuentaMangos} jefe=${m.jefe?.vida} xp=${m.xp}');
  return (m, t);
}

void main() {
  test('el mundo del sismo se puede terminar con todas las entregas', () {
    final (m, t) = partida(novato: false);
    expect(m.gano, isTrue);
    expect(m.reparados, 10);
    expect(t, inInclusiveRange(60, 300));
  });

  test('un novato también lo termina', () {
    // Con un hoyo del sismo dentro de la arena de la rata al novato le cuesta bastante más: va con vidas de sobra.
    final (m, _) = partida(novato: true, vidas: 12);
    expect(m.gano, isTrue);
  });

  test('tiembla cada 15 segundos, la tierra se raja y a los 2 se abre un hoyo', () {
    // Un lugar despejado, donde sí cabe un hoyo.
    late Mundo m;
    for (final x in const <double>[1200, 12000, 13700, 16200]) {
      m = solo(x)..sismoT = sismoCada - .01;
      pasos(m, 2);
      if (m.derrumbes.isNotEmpty) break;
    }
    final x0 = m.derrumbes.first.x;
    m = solo(x0);
    final antes = m.huecos.length;
    pasos(m, (14.9 * 60).round());
    expect(m.derrumbes, isEmpty);
    pasos(m, 12);
    expect(m.derrumbes, hasLength(1));
    expect(m.temblor, greaterThan(1));
    expect(m.proyectiles.where((p) => p.tipo == TipoProy.roca), isNotEmpty, reason: 'caen rocas');
    final g = m.derrumbes.first.x;
    expect((g - m.x).abs(), lessThan(400), reason: 'quieto: se raja cerca');
    m.proyectiles.clear();
    m.x = g;
    pasos(m, (1.6 * 60).round());
    expect(m.huecos.length, antes, reason: 'todavía no se abre');
    expect(m.y, 0);
    pasos(m, 60);
    expect(m.huecos.length, antes + 1);
    expect(m.vidas, 2, reason: 'estaba parado encima: se cayó');
  });

  test('el hoyo del sismo no se cierra nunca, y la próxima partida empieza sin él', () {
    final m = solo(1100);
    final antes = m.huecos.length;
    m.derrumbes.add(Derrumbe(1700));
    pasos(m, 60 * 30);
    expect(m.huecos.length, greaterThanOrEqualTo(antes + 1));
    expect(m.huecos.where((h) => h.grieta).first.a, 1700 - sismoAncho / 2);
    expect(m.vidas, 3);
    expect(Mundo(nivel: nivel4).huecos.length, antes);
    for (var k = 1; k < m.huecos.length; k++) {
      expect(m.huecos[k].a, greaterThan(m.huecos[k - 1].b), reason: 'en orden y sin juntarse');
    }
  });

  test('las grietas no se abren sobre centros de acopio, escombros ni otros huecos', () {
    for (final x in [nivel4.postes[2] + 60, nivel4.huecos[1].a - 60, nivel4.plataformas.firstWhere((p) => p.solida).x]) {
      final m = solo(700);
      final antes = m.huecos.length;
      m.sismoT = sismoCada - .01;
      m
        ..x = x
        ..vx = 0;
      pasos(m, 2);
      for (final d in m.derrumbes) {
        expect((d.x - x).abs(), greaterThan(150));
      }
      pasos(m, 140);
      expect(m.huecos.length, lessThanOrEqualTo(antes + 1));
    }
  });

  test('en la pelea con la rata no hay sismos sueltos', () {
    final m = enGuarida();
    m.jefe!.reloj = 9999;
    for (var i = 0; i < 60 * 40; i++) {
      m.corazones = 3;
      pasos(m, 1);
      expect(m.derrumbes, isEmpty);
    }
  });

  test('la bicicleta acelera y frena poco a poco', () {
    final m = solo(300);
    m.entrada.der = true;
    pasos(m, 12);
    expect(m.vx, inInclusiveRange(80, 200));
    pasos(m, 50);
    expect(m.vx, veloBici);
    m.entrada.der = false;
    pasos(m, 12);
    expect(m.vx, greaterThan(200));
    m.entrada.izq = true;
    pasos(m, 80);
    expect(m.vx, greaterThanOrEqualTo(-veloAtras));
  });

  test('se pasa por arriba y por abajo de las losas', () {
    final l = nivel4.plataformas.firstWhere((p) => p.tipo == 'losa');
    final abajo = solo(l.x + 60);
    pasos(abajo, 30);
    expect(abajo.y, 0);
    final arriba = solo(l.x - 60)
      ..entrada.der = true
      ..entrada.salto = true;
    var subio = false;
    for (var i = 0; i < 80; i++) {
      pasos(arriba, 1);
      subio |= arriba.suelo && arriba.y == l.y;
    }
    expect(subio, isTrue);
  });

  test('todos los huecos se saltan con comodidad', () {
    for (final h in nivel4.huecos) {
      expect(h.b - h.a, lessThan(230));
    }
    expect(sismoAncho, lessThan(230));
  });

  test('los zamuros van en pareja, separados, y no atacan a la vez', () {
    final m = Mundo(nivel: nivel4)
      ..x = nivel4.zamuros[1]
      ..vidas = 99
      ..sismoT = -999;
    final par = m.iguanas.where((i) => i.tipo == Tipo.zamuro && (i.x0 - nivel4.zamuros[1]).abs() < 400).toList();
    expect(par, hasLength(2));
    expect(par[0].par, par[1]);
    var tiros = 0, picadas = 0, antes = 0.0;
    for (var i = 0; i < 60 * 30; i++) {
      m
        ..corazones = 3
        ..x = nivel4.zamuros[1]
        ..y = 0;
      pasos(m, 1);
      final hay = par[0].reloj;
      if (hay > antes + 1) {
        tiros++;
        expect(par[1].estado, isNot('pica'));
      }
      antes = hay;
      if (par[1].estado == 'pica') picadas++;
      expect(par[1].y, greaterThan(par[0].y - 5), reason: 'cada uno por su altura');
    }
    expect(tiros, greaterThan(3));
    expect(picadas, greaterThan(20));
  });

  test('el ratón quita medio corazón, se puede saltar y se puede espantar', () {
    final m = solo(700);
    m.iguanas.add(Iguana(Tipo.raton, 700, 0));
    pasos(m, 1);
    expect(m.corazones, 2.5);
    final s = solo(700)..y = -90;
    s.iguanas.add(Iguana(Tipo.raton, 700, 0));
    pasos(s, 1);
    expect(s.corazones, 3);
    final t = solo(700);
    t.iguanas.add(Iguana(Tipo.raton, 1000, 0));
    t.entrada.luz = true;
    pasos(t, 40);
    expect(t.iguanas.any((i) => i.tipo == Tipo.raton && i.viva), isFalse, reason: 'disparando de frente también');
  });

  test('el zamuro de arriba patrulla su zona sin perseguir, y ataca de vez en cuando y al azar', () {
    final m = Mundo(nivel: nivel4)
      ..x = nivel4.zamuros[1]
      ..vidas = 99
      ..sismoT = -999;
    final alto = m.iguanas.firstWhere((i) => i.tipo == Tipo.zamuro && i.alta && (i.x0 - nivel4.zamuros[1]).abs() < 400);
    alto.par!.vida = 0; // Solo, para contar sus ataques.
    var lejos = 0.0, ataques = 0, sueltos = 0, arco = 0;
    final vistos = <Proyectil>{}, caen = <double>[];
    for (var k = 0; k < 60 * 40; k++) {
      // El jugador se queda quieto a un lado de su zona.
      m
        ..corazones = 3
        ..invul = 1
        ..x = alto.x0 + 300
        ..y = 0;
      pasos(m, 1);
      lejos = max(lejos, (alto.x - alto.x0).abs());
      for (final p in m.proyectiles) {
        if (p.tipo != TipoProy.ladrillo || !vistos.add(p)) continue;
        ataques++;
        if (p.vx.abs() <= 81) {
          sueltos++;
        } else {
          arco++;
          caen.add(p.x - p.vx * p.t + p.vx * 1.0); // El arco tarda un segundo en caer.
        }
      }
    }
    expect(lejos, lessThan(400), reason: 'no persigue: se queda en su zona');
    expect(ataques, inInclusiveRange(4, 16), reason: 'un ataque cada 2,6 a 5 segundos, no seguidos');
    expect(sueltos, greaterThan(0), reason: 'a veces lo suelta donde va');
    expect(arco, greaterThan(0), reason: 'a veces lo arroja en arco');
    // Los que arroja caen regados alrededor del jugador, no siempre encima.
    expect(caen.where((c) => (c - m.x).abs() > 60), isNotEmpty);
    expect(caen.every((c) => (c - m.x).abs() < 280), isTrue);
  });

  test('el ratón recorre un buen tramo y salta hacia el jugador si está arriba', () {
    final m = solo(2300)..vidas = 99;
    final r = Iguana(Tipo.raton, 3300, 0);
    m.iguanas.add(r);
    var minX = r.x, maxX = r.x;
    for (var k = 0; k < 60 * 12; k++) {
      m.x = 2300;
      pasos(m, 1);
      minX = min(minX, r.x);
      maxX = max(maxX, r.x);
    }
    expect(maxX - minX, greaterThan(600), reason: 'no se queda en un sitio');

    // El jugador en una losa, el ratón abajo: brinca hacia él.
    final l = nivel4.plataformas.firstWhere((p) => p.tipo == 'losa');
    final s = solo(l.x + l.w / 2)
      ..y = l.y
      ..vidas = 99;
    final q = Iguana(Tipo.raton, l.x + l.w / 2 + 160, 0)..reloj = 0;
    s.iguanas.add(q);
    var arriba = 0.0;
    for (var k = 0; k < 60 * 3; k++) {
      s.y = l.y;
      s.vy = 0;
      pasos(s, 1);
      arriba = min(arriba, q.y);
    }
    expect(arriba, lessThan(l.y + 20), reason: 'llega a la altura de la losa');
  });

  test('en cada sismo caen tres rocas, alrededor de donde va el jugador', () {
    var cerca = 0;
    for (var k = 0; k < 20; k++) {
      final m = solo(1200)..sismoT = sismoCada - .01;
      pasos(m, 2);
      final rocas = m.proyectiles.where((p) => p.tipo == TipoProy.roca).toList();
      expect(rocas, hasLength(3));
      if (rocas.any((p) => (p.x - m.x).abs() < 130)) cerca++;
    }
    expect(cerca, greaterThan(15), reason: 'casi siempre una cae justo donde está');
  });

  test('la rata usa todos sus ataques; tras pisar fuerte tiembla y queda cansada', () {
    final m = enGuarida();
    final vistos = <String>{};
    for (var i = 0; i < 60 * 150; i++) {
      m
        ..corazones = 3
        ..vidas = 99;
      if (i == 60 * 80) m.jefe!.vida = 10;
      pasos(m, 1);
      vistos.add(m.jefe!.estado);
    }
    expect(vistos, containsAll(['espera', 'pisoton', 'escombro', 'roca', 'embiste', 'ratones', 'mareada']));

    final q = enGuarida();
    q.jefe!
      ..estado = 'pisoton'
      ..reloj = .01;
    pasos(q, 2);
    expect(q.jefe!.estado, 'mareada');
    expect(q.temblor, greaterThan(1));
    expect(q.derrumbes, isNotEmpty, reason: 'raja el piso');
    final v = q.jefe!.vida;
    q.proyectiles.add(Proyectil(TipoProy.luz, q.jefe!.x, -80, 10, 0, poder: poderes.first));
    pasos(q, 1);
    expect(q.jefe!.vida, v - 2 * poderes.first.fuerza);
    pasos(q, 90);
    expect(q.huecos.where((h) => h.grieta && h.a > nivel4.inicioJefe), isNotEmpty, reason: 'y el hoyo queda');
  });

  test('no se nombra ningún sitio', () {
    for (final t in [nivel4.nombre, nivel4.mision, nivel4.reto, nivel4.exito, nivel4.avisoInicio!]) {
      for (final s in ['Guaira', 'Caraballeda', 'Caracas', 'Ávila', 'Avila', 'Vargas']) {
        expect(t.contains(s), isFalse);
      }
    }
  });
}
