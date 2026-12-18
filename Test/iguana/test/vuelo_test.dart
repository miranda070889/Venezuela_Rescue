import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';

const dt = 1 / 60;

void pasos(Mundo m, int n) {
  for (var i = 0; i < n; i++) {
    m.actualizar(dt);
  }
}

/// La avioneta ya en el aire, sin enemigos (salvo el jefe).
Mundo enElAire([double x = 3000, double y = -280]) => Mundo(nivel: nivel5)
  ..x = x
  ..y = y
  ..despegue = -1
  ..vx = veloCrucero
  ..iguanas.removeWhere((i) => i.tipo != Tipo.jefe);

/// Piloto automático: esquiva obstáculos, vuela sobre los incendios soltando agua y pelea con el águila.
void pilotar(Mundo m, {required bool novato}) {
  final e = m.entrada
    ..luz = true
    ..izq = false
    ..der = false
    ..arriba = false
    ..abajo = false
    ..salto = false
    ..escudo = false
    ..angulo = null;
  var meta = -270.0;
  if (m.enJefe) {
    final j = m.jefe!, dx = j.x - m.x;
    meta = (j.y - 110).clamp(-440.0, -120.0);
    if (dx.abs() < 300) {
      e.izq = dx > 0;
      e.der = dx < 0;
    } else if (dx.abs() > 560) {
      e.der = dx > 0;
      e.izq = dx < 0;
    }
    // Apunta al cuerpo del águila.
    e.angulo = atan2(j.y - 130 - (m.y - 24), j.x - m.x);
    if (!novato) {
      for (final p in m.proyectiles) {
        if (p.mia) continue;
        if (p.tipo == TipoProy.tornado && (p.x - m.x).abs() < 420) meta = p.y > -260 ? -440 : -120;
        if (p.tipo == TipoProy.llama && p.espera > 0 && (p.x - m.x).abs() < 90) e.der = true;
      }
      if (j.estado == 'picada' && j.reloj < .5) meta = j.metaY > -260 ? -430 : -110;
      if (m.proyectiles.any((p) => !p.mia && (p.x - m.x).abs() < 130 && (p.y - m.y + 30).abs() < 110)) e.escudo = true;
    }
  } else {
    // Sobre el próximo incendio: a buena altura y soltando agua.
    final f = m.postes.where((p) => !p.listo && p.x > m.x - 250 && p.x - m.x < 900).firstOrNull;
    if (f != null) {
      meta = -250;
      e.salto = m.incendioDebajo != null;
      // Si ya se pasó, frena para dar la vuelta sobre él.
      if (m.x > f.x + 60) e.izq = true;
    }
    // Obstáculo cerca: por el hueco más grande.
    for (final o in m.nivel.obstaculos) {
      if (o.x + o.w + 90 < m.x || o.x - m.x > 420 + m.vx * .3) continue;
      final arriba = o.arriba - techoVuelo, abajo = -o.abajo;
      meta = o.abajo < 0 && abajo > arriba ? min(-60.0, o.abajo + altoAvion + 45) : o.arriba - 45;
      if (f != null && (o.x - f.x).abs() < 300) e.salto = m.incendioDebajo != null;
      break; // Primero el que está más cerca.
    }
    if (!novato) {
      Iguana? b;
      var mejor = 520.0;
      for (final i in m.iguanas) {
        if (!i.viva || i.tipo == Tipo.jefe) continue;
        final d = sqrt(pow(i.x - m.x, 2) + pow(i.y - m.y + 30, 2));
        if (d < mejor && i.x > m.x - 60) {
          mejor = d;
          b = i;
        }
      }
      if (b != null) e.angulo = atan2(b.y - b.alto * .5 - (m.y - 24), b.x - m.x);
      if (m.proyectiles.any((p) => !p.mia && p.tipo != TipoProy.agua && (p.x - m.x).abs() < 120 && (p.y - m.y + 30).abs() < 120)) e.escudo = true;
    }
  }
  e.arriba = m.y > meta + 18;
  e.abajo = m.y < meta - 18;
}

(Mundo, double) partida({required bool novato, int vidas = 3}) {
  final m = Mundo(nivel: nivel5)..vidas = vidas;
  var t = 0.0;
  while (t < 700 && !m.gano && !m.perdio) {
    final v = m.vidas;
    pilotar(m, novato: novato);
    m.actualizar(dt);
    m.sonidos.clear();
    t += dt;
    // ignore: avoid_print
    if (m.vidas < v) print('cayó en x=${m.x.round()} y=${m.y.round()} t=${t.round()} jefe=${m.jefe?.vida} ${m.jefe?.estado}');
  }
  // ignore: avoid_print
  print('novato=$novato t=${t.round()} x=${m.x.round()} incendios=${m.reparados} vidas=${m.vidas} corazones=${m.corazones} mangos=${m.cuentaMangos} jefe=${m.jefe?.vida}');
  return (m, t);
}

void main() {
  test('el mundo del vuelo se puede terminar apagando todos los incendios', () {
    final (m, t) = partida(novato: false);
    expect(m.gano, isTrue);
    expect(m.reparados, nivel5.postes.length);
    // Es un nivel largo.
    expect(t, inInclusiveRange(100, 260));
  });

  test('un novato también lo termina', () {
    final (m, _) = partida(novato: true, vidas: 7);
    expect(m.gano, isTrue);
  });

  test('despega solo desde la pista de Maiquetía y queda volando', () {
    final m = Mundo(nivel: nivel5);
    expect(m.despegue, 0);
    expect(m.y, 0);
    expect(m.nivel.suelo(m.x), 'pista');
    pasos(m, 60 * 6);
    expect(m.despegue, lessThan(0));
    expect(m.y, lessThan(-150));
    expect(m.nivel.suelo(m.x), 'pista'); // Despega antes de acabar la pista.
  });

  test('no se sale del cielo: ni por arriba ni contra el suelo', () {
    final m = enElAire()..entrada.arriba = true;
    pasos(m, 120);
    expect(m.y, techoVuelo);
    m.entrada
      ..arriba = false
      ..abajo = true;
    pasos(m, 180);
    expect(m.y, pisoVuelo);
  });

  test('sin tocar nada sigue de frente', () {
    final m = enElAire();
    final x0 = m.x;
    pasos(m, 60);
    expect(m.x - x0, closeTo(veloCrucero, 20));
  });

  test('los incendios solo están donde hay bosque o selva, nunca en sabana, agua, pista o lo quemado', () {
    for (final p in nivel5.postes) {
      for (final dx in [-anchoIncendio / 2, 0.0, anchoIncendio / 2]) {
        expect(['bosque', 'selva'], contains(nivel5.suelo(p + dx)), reason: 'incendio en $p (+$dx)');
      }
    }
  });

  test('no se suelta agua donde no hay incendio', () {
    final m = enElAire(3000)..entrada.salto = true;
    pasos(m, 300);
    expect(m.proyectiles.where((p) => p.tipo == TipoProy.agua), isEmpty);
  });

  test('el agua cae dentro del incendio, y tres descargas lo apagan y dan su crédito', () {
    final f = nivel5.postes.first;
    final m = enElAire(f - 420, -250);
    final b0 = m.bombillos;
    var cayo = <double>[];
    for (var i = 0; i < 60 * 12 && !m.postes.first.listo; i++) {
      m.entrada
        ..salto = m.incendioDebajo != null
        ..izq = m.x > f + 40
        ..der = false;
      final antes = m.proyectiles.where((p) => p.tipo == TipoProy.agua).toList();
      m.actualizar(dt);
      for (final p in antes.where((p) => p.muerto)) {
        cayo.add(p.x);
      }
    }
    expect(m.postes.first.listo, isTrue);
    expect(m.bombillos, greaterThan(b0));
    expect(cayo.length, greaterThanOrEqualTo(aguaPorIncendio));
    for (final x in cayo) {
      expect((x - f).abs(), lessThan(anchoIncendio / 2 + 1), reason: 'el agua cayó fuera del fuego');
    }
  });

  test('frenar sobre un incendio deja la avioneta quieta encima hasta apagarlo', () {
    final f = nivel5.postes.first;
    // Frenando un poco antes, encima, o ya casi pasado; a velocidad normal y a toda marcha.
    for (final desde in [-280.0, -100.0, 40.0, 220.0]) {
      for (final v in [veloCrucero, veloAvion]) {
        final m = enElAire(f + desde, -250)
          ..vx = v
          ..entrada.izq = true
          ..entrada.salto = true;
        var n = 0;
        while (!m.postes.first.listo && n < 60 * 5) {
          m.actualizar(dt);
          n++;
        }
        expect(m.postes.first.listo, isTrue, reason: 'desde $desde a $v');
        expect((m.x - f).abs(), lessThan(anchoIncendio / 2 + 60), reason: 'desde $desde a $v');
      }
    }
    // Lejos de los incendios frena en seco y luego retrocede, como antes.
    final m = enElAire(3000)..entrada.izq = true;
    pasos(m, 12);
    expect(m.vx, lessThanOrEqualTo(0));
    expect(m.x - 3000, lessThan(60));
    pasos(m, 60);
    expect(m.vx, -veloReversa);
  });

  test('cada obstáculo deja un hueco amplio para pasar', () {
    for (final o in nivel5.obstaculos) {
      final arriba = o.arriba - techoVuelo, abajo = o.abajo < 0 ? pisoVuelo - o.abajo : 0.0;
      expect(max(arriba, abajo), greaterThan(altoAvion + 110), reason: '${o.tipo} en ${o.x}');
    }
  });

  test('chocar con un obstáculo quita vida y aparta la avioneta', () {
    final o = nivel5.obstaculos.first;
    final m = enElAire(o.x - 40, o.arriba + 80);
    final c = m.corazones;
    pasos(m, 2);
    expect(m.corazones, lessThan(c));
    pasos(m, 30);
    final dentro = m.x + largoAvion * .8 > o.x + 12 && m.x - largoAvion * .8 < o.x + o.w - 12 && m.y >= o.arriba + 10;
    expect(dentro, isFalse);
  });

  test('ningún mango queda dentro de un obstáculo ni en las llamas', () {
    final m = Mundo(nivel: nivel5);
    for (final g in m.mangos) {
      for (final o in nivel5.obstaculos) {
        final dentro = g.x > o.x - 20 && g.x < o.x + o.w + 20 && g.y > o.arriba - 20 && g.y < o.abajo + 20;
        expect(dentro, isFalse, reason: 'mango en (${g.x.round()}, ${g.y.round()}) dentro de ${o.tipo} ${o.x}');
      }
      for (final p in m.postes) {
        if ((g.x - p.x).abs() < anchoIncendio / 2) expect(g.y, lessThan(-altoLlamas - 30));
      }
    }
  });

  test('los zamuros y murciélagos del cielo son más tranquilos que en la costa', () {
    final m = Mundo(nivel: nivel5)
      ..x = 6000
      ..y = -280
      ..despegue = -1
      ..vidas = 99;
    var ataques = 0;
    for (var i = 0; i < 60 * 30; i++) {
      m.entrada.der = false;
      final n = m.proyectiles.where((p) => !p.mia).length;
      m.actualizar(dt);
      ataques += max(0, m.proyectiles.where((p) => !p.mia).length - n);
      m.x = 6000; // Se queda cerca de los mismos zamuros.
    }
    expect(ataques, lessThan(14));
  });
}
