// Mundo 14: la persecución por Barquisimeto.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mascotas.dart';
import 'package:iguana/mundo.dart';

const c = barquisimeto;
const dt = 1 / 60;

Mundo nuevo({String? mascota, Poder? poder}) => Mundo(nivel: nivel14, mascota: mascota, poder: poder);

/// Deja la ciudad sola: sin tráfico, sin huecos y con las motos lejos y quietas (ya presas no: libres
/// pero fuera del camino).
Mundo vacio({String? mascota}) {
  final m = nuevo(mascota: mascota);
  final k = m.persecucion!;
  k.vecinos.clear();
  k.huecos.clear();
  avanzar(m, duraRobo + .1);
  m.enemigosRemotos = true; // Nadie mueve las motos: quedan donde las ponga la prueba.
  for (final o in k.motos) {
    o
      ..estado = 'corre'
      ..velo = 0
      ..enganchar(c, 105000, 32000, 0);
  }
  return m;
}

void avanzar(Mundo m, double s, [void Function()? cada]) {
  for (var t = 0.0; t < s; t += dt) {
    cada?.call();
    m.actualizar(dt);
    m.sonidos.clear();
  }
}

void poner(Mundo m, int i, int j, int d, double s, [double lado = 0]) {
  final yo = m.persecucion!.yo;
  yo
    ..i = i
    ..j = j
    ..d = d
    ..s = s
    ..lado = lado
    ..giro = -1
    ..vuelta = -1
    ..decidido = false
    ..ubicar(c);
  m
    ..x = yo.x
    ..y = yo.z;
}

/// Maneja como un jugador sencillo: va hacia donde dice la flecha y le apunta a la moto que ve.
/// [torpe]: de qué tan seguido se equivoca (0 a 1) y sin turbo: reacciona cada medio segundo.
void manejarTorpe(Mundo m, Random rnd, int cuadro) {
  if (cuadro % 30 != 0) {
    m.entrada.salto = false;
    return;
  }
  manejar(m);
  if (rnd.nextInt(3) > 0) m.entrada.arriba = false;
  if (rnd.nextInt(5) == 0) m.entrada.izq = m.entrada.der = false;
}

void manejar(Mundo m) {
  final k = m.persecucion!, yo = k.yo, e = m.entrada;
  e
    ..izq = false
    ..der = false
    ..arriba = false
    ..abajo = false
    ..salto = false
    ..luz = true;
  final b = k.cerca;
  if (b == null || yo.vuelta >= 0) return;
  final dx = b.x - yo.x, dz = b.z - yo.z, f = sin(yo.rumbo), g = cos(yo.rumbo);
  final da = dx * f + dz * g, dl = dx * g - dz * f;
  var quiere = 0.0;
  if (da > 0 && dl.abs() < 1300 && da < k.faltaCruce + 1500) {
    quiere = yo.lado + dl;
    e.arriba = true;
  } else {
    if (da < -1500 && dl.abs() < 1300) e.salto = !m.persecucion!.botonAntes;
    e.arriba = k.faltaCruce > 5000;
    final medio = c.medio(yo.i, yo.j, yo.d);
    quiere = k.faltaCruce < 6000 ? (k.sugiere - 1) * medio * .6 : 0;
    if (k.faltaCruce < 2600 && k.sugiere != 1) {
      k.sugiere == 0 ? e.izq = true : e.der = true;
      return;
    }
  }
  if (quiere > yo.lado + 60) e.der = true;
  if (quiere < yo.lado - 60) e.izq = true;
}

void main() {
  test('el plano: todas las calles se conectan y no hay callejones sin salida', () {
    expect(c.anchoX.length, c.columnas);
    expect(c.anchoZ.length, c.filas);
    expect(c.manzanas.length, c.filas - 1);
    for (final f in c.manzanas) {
      expect(f.length, c.columnas - 1);
    }
    final n = c.cuadrasA(0, 0);
    for (var i = 0; i < c.columnas; i++) {
      for (var j = 0; j < c.filas; j++) {
        expect(n[i][j], lessThan(999), reason: 'el cruce $i,$j queda aislado');
        final salen = [for (var d = 0; d < 4; d++) if (c.calle(i, j, d)) d];
        expect(salen.length, greaterThanOrEqualTo(2), reason: 'el cruce $i,$j no tiene salida');
        for (var d = 0; d < 4; d++) {
          if (!c.calle(i, j, d)) continue;
          final l = c.largo(i, j, d);
          expect(l, greaterThan(c.radio(i, j) + c.radio(i + Ciudad.pasoI[d], j + Ciudad.pasoJ[d]) + 3000));
        }
      }
    }
    for (final (i, j, d, l, q) in c.mangos) {
      expect(c.calle(i, j, d), isTrue, reason: 'mangos sin calle en $i,$j,$d');
      expect(l.abs(), lessThan(c.medio(i, j, d) - 300));
      expect(q * 700, lessThan(c.largo(i, j, d) - 3000));
    }
    for (final (i, j, d, _) in c.dorados) {
      expect(c.calle(i, j, d), isTrue);
    }
    for (final (i, j, d, _, l) in c.huecos) {
      expect(c.calle(i, j, d), isTrue, reason: 'hueco sin calle en $i,$j,$d');
      expect(l.abs(), lessThan(c.medio(i, j, d)));
    }
    // Todos los sitios de Barquisimeto están.
    final hay = {for (final f in c.manzanas) ...f};
    expect(hay, containsAll(Manzana.values));
    expect(nuevo().mangos.length, greaterThan(mangosPersecucion + 20));
  });

  test('la patrulla dobla si va hacia ese lado y sigue derecho si no', () {
    final m = vacio(), yo = m.persecucion!.yo;
    poner(m, 0, 2, 1, 9000);
    avanzar(m, 2.4);
    expect((yo.i, yo.j, yo.d), (1, 2, 1), reason: 'sin tocar nada sigue derecho');
    poner(m, 0, 2, 1, 12000, 900);
    m.entrada.der = true;
    avanzar(m, 1.4);
    m.entrada.der = false;
    avanzar(m, .8);
    expect((yo.i, yo.j, yo.d), (1, 2, 2), reason: 'hacia la derecha dobla al sur');
    expect(yo.rumbo, closeTo(pi, .01));
    poner(m, 0, 2, 1, 12000, -900);
    m.entrada.izq = true;
    avanzar(m, 1.4);
    m.entrada.izq = false;
    avanzar(m, .8);
    expect((yo.i, yo.j, yo.d), (1, 2, 0), reason: 'hacia la izquierda dobla al norte');
  });

  test('si la calle se acaba dobla sola, y nunca se sale de la calle', () {
    final m = vacio(), yo = m.persecucion!.yo, rnd = Random(4);
    poner(m, 5, 2, 1, 9000);
    avanzar(m, 3);
    expect(yo.d, isNot(1));
    for (var n = 0; n < 400; n++) {
      m.entrada
        ..izq = rnd.nextInt(3) == 0
        ..der = rnd.nextInt(3) == 0
        ..arriba = rnd.nextBool()
        ..salto = rnd.nextInt(12) == 0;
      avanzar(m, .3, () {
        expect(c.calle(yo.i, yo.j, yo.d), isTrue);
        if (yo.giro < 0) expect(yo.lado.abs(), lessThan(c.medio(yo.i, yo.j, yo.d)));
      });
    }
  });

  test('moverse es continuo: no brinca al doblar ni al dar la vuelta', () {
    final m = vacio(), yo = m.persecucion!.yo, rnd = Random(9);
    poner(m, 3, 2, 1, 5000);
    var ax = yo.x, az = yo.z, ar = yo.rumbo;
    for (var n = 0; n < 7200; n++) {
      if (n % 25 == 0) {
        m.entrada
          ..izq = rnd.nextInt(3) == 0
          ..der = rnd.nextInt(3) == 0
          ..salto = rnd.nextInt(14) == 0;
      }
      m.actualizar(dt);
      m.sonidos.clear();
      final paso = sqrt(pow(yo.x - ax, 2) + pow(yo.z - az, 2)), gira = (cos(yo.rumbo) * cos(ar) + sin(yo.rumbo) * sin(ar)).clamp(-1.0, 1.0);
      expect(paso, lessThan(260), reason: 'brincó en el cuadro $n (${yo.i},${yo.j},${yo.d}) s=${yo.s} giro=${yo.giro}');
      expect(acos(gira), lessThan(.2), reason: 'giró de golpe en el cuadro $n');
      ax = yo.x;
      az = yo.z;
      ar = yo.rumbo;
    }
  });

  test('la media vuelta: con el botón y frenando', () {
    final m = vacio(), yo = m.persecucion!.yo;
    poner(m, 2, 2, 1, 8000);
    m.entrada.salto = true;
    avanzar(m, .1);
    m.entrada.salto = false;
    avanzar(m, 1);
    expect(yo.d, 3);
    m.entrada.abajo = true;
    avanzar(m, 2);
    m.entrada.abajo = false;
    avanzar(m, 1);
    expect(yo.d, 1);
  });

  test('cada motorizado cae al tercer choque; el poder solo lo frena', () {
    final m = vacio(), k = m.persecucion!, v = k.motos[1];
    poner(m, 2, 2, 1, 4000);
    void delante(double d) => v
      ..i = k.yo.i
      ..j = k.yo.j
      ..d = k.yo.d
      ..s = k.yo.s + d
      ..lado = k.yo.lado
      ..tambalea = 0
      ..escapa = 0
      ..ubicar(c);
    delante(5000);
    m.entrada.luz = true;
    avanzar(m, .1);
    m.entrada.luz = false;
    avanzar(m, .6);
    expect(v.vida, chocesParaCaer, reason: 'el disparo no le quita vida');
    expect(v.frenado, greaterThan(0));
    for (var n = 1; n <= chocesParaCaer; n++) {
      poner(m, 2, 2, 1, 4000);
      m.vx = 5000;
      delante(1400);
      avanzar(m, .3);
      expect(v.vida, chocesParaCaer - n);
    }
    expect(v.estado, 'preso');
    expect(m.postes[1].listo, isTrue);
    expect(m.reparados, 1);
    expect(m.gano, isFalse);
  });

  test('al caer se sigue en la misma calle; el Fénix la levanta sin gastar vida', () {
    final m = vacio(mascota: 'fenix'), k = m.persecucion!;
    for (final gasta in [false, true]) {
      final vidas = m.vidas;
      m
        ..invul = 0
        ..corazones = .5;
      poner(m, 2, 2, 1, 4000, 0);
      k.miguelitos.add(Miguelito(m.x + 2500, m.y));
      avanzar(m, 1);
      expect(m.muerto, greaterThanOrEqualTo(0));
      k.miguelitos.clear();
      avanzar(m, 3.2);
      expect(m.muerto, lessThan(0));
      expect(m.vidas, gasta ? vidas - 1 : vidas);
      expect((k.yo.j, k.yo.d), (2, 1));
      expect(m.corazones, greaterThanOrEqualTo(2));
    }
  });

  test('un jugador atrapa a los tres en un tiempo razonable, con cualquier mascota', () {
    final tiempos = <double>[];
    var ganaTorpe = 0;
    for (final (n, mascota) in [null, for (final p in mascotas) p.id, null, null, null, null, null, null].indexed) {
      final torpe = n > mascotas.length, rnd = Random(n);
      var cuadro = 0;
      final m = nuevo(mascota: mascota);
      final caen = <String>[];
      final presos = <int>{};
      while (!m.gano && !m.perdio && m.tiempo < 900) {
        torpe ? manejarTorpe(m, rnd, cuadro++) : manejar(m);
        m.actualizar(dt);
        m.sonidos.clear();
        for (final o in m.persecucion!.motos) {
          if (!o.libre && presos.add(o.n)) caen.add('${o.tipo.nombre} ${m.tiempo.round()}s');
          expect(c.calle(o.i, o.j, o.d), isTrue);
        }
      }
      // ignore: avoid_print
      print('$mascota${torpe ? ' (torpe)' : ''}: ${m.tiempo.round()} s, vidas ${m.vidas}, mangos ${m.cuentaMangos}, ${caen.join(', ')}');
      if (torpe) {
        if (m.gano) ganaTorpe++;
        continue;
      }
      expect(m.perdio, isFalse);
      expect(m.gano, isTrue, reason: 'no los atrapó en 900 s');
      expect(m.reparados, 3);
      tiempos.add(m.tiempo);
    }
    // El que se equivoca a cada rato también puede, aunque alguna vez pierda.
    expect(ganaTorpe, greaterThanOrEqualTo(4));
    tiempos.sort();
    expect(tiempos[tiempos.length ~/ 2], inInclusiveRange(45, 420));
  });
}
