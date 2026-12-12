import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';

const dt = 1 / 60;

/// El botón de saltar se suelta y se vuelve a presionar (el salto sale al presionarlo).
var _salto = false;

void pasos(Mundo m, int n) {
  for (var i = 0; i < n; i++) {
    m.actualizar(dt);
  }
}

/// Ya bajo el agua, sin enemigos (salvo la sirena).
Mundo buceando([double x = 10600, double y = -300]) {
  final m = Mundo(nivel: nivel6)
    ..buceo = true
    ..x = x
    ..y = y
    ..suelo = false
    ..puntoX = x
    ..puntoY = y;
  m.iguanas.removeWhere((i) => i.tipo != Tipo.jefe);
  return m;
}

/// Jugador automático: camina por la playa saltando cañones y balas, bucea hasta cada pez y pelea con la sirena.
void jugar(Mundo m, {required bool novato}) {
  final e = m.entrada
    ..luz = true
    ..izq = false
    ..der = false
    ..arriba = false
    ..abajo = false
    ..salto = false
    ..escudo = false
    ..angulo = null;
  if (!m.buceo) {
    e.der = true;
    // Salta los cañones del suelo y las balas que vienen bajitas.
    for (final c in m.nivel.canones) {
      if (c.y == 0 && c.x - m.x > 20 && c.x - m.x < 130) e.salto = true;
    }
    for (final p in m.proyectiles) {
      if (p.mia || p.tipo != TipoProy.bala || p.y < -130) continue;
      final d = (p.x - m.x) * -p.vx.sign;
      if (d > 0 && d < (novato ? 150 : 230)) e.salto = true;
    }
    if (m.suelo && m.vx.abs() < 5 && m.tiempo > 1) e.salto = true;
    // En el suelo se presiona de nuevo; en el aire se mantiene para saltar alto.
    e.salto = m.suelo ? e.salto && !_salto : _salto;
    _salto = e.salto;
    // Le dispara a los ratones.
    Iguana? r;
    for (final i in m.iguanas) {
      if (i.viva && i.tipo == Tipo.raton && i.x > m.x && i.x - m.x < 500 && (r == null || i.x < r.x)) r = i;
    }
    if (r != null) e.angulo = atan2(-16 - (m.y - 72), r.x - m.x);
    if (!novato && m.proyectiles.any((p) => !p.mia && p.tipo == TipoProy.bala && (p.x - m.x).abs() < 110 && (p.y - m.y + 60).abs() < 70)) e.escudo = true;
    return;
  }
  var metaX = m.x + 400, metaY = -300.0;
  if (m.enJefe) {
    final j = m.jefe!, dx = j.x - m.x;
    metaY = (j.y - 50).clamp(-500.0, -60.0);
    metaX = j.x - dx.sign * 380;
    if (j.estado == 'hechizo') metaX = j.x - dx.sign * 900;
    e.angulo = atan2(j.y - 70 - (m.y - 30), j.x - m.x);
    if (!novato) {
      if (j.estado == 'embiste' && j.reloj < .6) metaY = j.metaY > -280 ? -500 : -60;
      if (m.proyectiles.any((p) => !p.mia && (p.x - m.x).abs() < 150 && (p.y - m.y + 28).abs() < 110)) e.escudo = true;
    }
  } else {
    final f = m.postes.where((p) => !p.listo).firstOrNull;
    if (f != null) {
      metaX = f.x;
      metaY = m.yPoste(f) + altoNado / 2;
    } else {
      metaX = m.inicioJefe + 400;
    }
    // Rodea las medusas: por arriba o por abajo, donde haya más espacio.
    for (final i in m.iguanas) {
      if (!i.viva || i.tipo != Tipo.medusa) continue;
      final dx = i.x - m.x;
      if (dx * (metaX - m.x).sign < -60 || dx.abs() > 260) continue;
      final cy = i.y - 48;
      if ((cy - (metaY - 28)).abs() < 200 || (cy - (m.y - 28)).abs() < 170) {
        final arriba = cy - 230, abajo = cy + 230;
        metaY = (arriba > techoMar + 40 && (abajo > pisoMar - 10 || (m.y - 28 - arriba).abs() < (m.y - 28 - abajo).abs()) ? arriba : abajo) + 28;
      }
    }
    // Apunta al enemigo más cercano.
    Iguana? b;
    var mejor = novato ? 300.0 : 560.0;
    for (final i in m.iguanas) {
      if (!i.viva || i.tipo == Tipo.jefe) continue;
      final d = sqrt(pow(i.x - m.x, 2) + pow(i.y - 15 - m.y, 2));
      if (d < mejor) {
        mejor = d;
        b = i;
      }
    }
    if (b != null) e.angulo = atan2(b.y - (b.tipo == Tipo.medusa ? 60 : 15) - (m.y - 30), b.x - m.x);
    if (!novato && m.iguanas.any((i) => i.viva && i.tipo == Tipo.sardina && i.estado == 'carga' && (i.x - m.x).abs() < 220 && (i.y - m.y).abs() < 120)) e.escudo = true;
  }
  e.der = metaX > m.x + 25;
  e.izq = metaX < m.x - 25;
  e.arriba = m.y > metaY + 14;
  e.abajo = m.y < metaY - 14;
}

(Mundo, double) partida({required bool novato, int vidas = 3}) {
  final m = Mundo(nivel: nivel6)..vidas = vidas;
  var t = 0.0;
  while (t < 700 && !m.gano && !m.perdio) {
    final v = m.vidas;
    jugar(m, novato: novato);
    m.actualizar(dt);
    m.sonidos.clear();
    t += dt;
    // ignore: avoid_print
    if (m.vidas < v) print('cayó en x=${m.x.round()} y=${m.y.round()} t=${t.round()} buceo=${m.buceo} jefe=${m.jefe?.vida} ${m.jefe?.estado}');
  }
  // ignore: avoid_print
  print('novato=$novato t=${t.round()} x=${m.x.round()} peces=${m.reparados} vidas=${m.vidas} corazones=${m.corazones} mangos=${m.cuentaMangos} jefe=${m.jefe?.vida}');
  return (m, t);
}

void main() {
  test('Margarita se puede terminar liberando todos los peces', () {
    final (m, t) = partida(novato: false);
    expect(m.gano, isTrue);
    expect(m.reparados, nivel6.postes.length);
    expect(t, inInclusiveRange(90, 280));
  });

  test('un novato también lo termina', () {
    final (m, _) = partida(novato: true, vidas: 7);
    expect(m.gano, isTrue);
  });

  /// Balas que dispara un cañón con el jugador quieto en [x] durante [seg] segundos, y avisos de mecha.
  (int, int) disparos(Canon c, double x, double seg) {
    final m = Mundo(nivel: nivel6)
      ..x = x
      ..invul = 1e9;
    m.iguanas.clear();
    var balas = 0, mecha = 0;
    final vistas = <Proyectil>{};
    for (var i = 0; i < 60 * seg; i++) {
      m.actualizar(dt);
      m.x = x;
      if (m.sonidos.contains('mecha')) mecha++;
      m.sonidos.clear();
      for (final p in m.proyectiles) {
        if (p.tipo == TipoProy.bala && vistas.add(p) && (p.x - p.vx * p.t - (c.x + c.dir * 58 * escCanon)).abs() < 2 && (p.y - (c.y - 34 * escCanon)).abs() < 2) balas++;
      }
    }
    return (balas, mecha);
  }

  test('los cañones disparan cada cierto tiempo cuando el jugador está al frente', () {
    final c = nivel6.canones[2]; // Mira a la izquierda, en el suelo.
    final (balas, mecha) = disparos(c, c.x - 500, 12);
    // Uno cada ~3 segundos, siempre avisando con la mecha.
    expect(balas, inInclusiveRange(3, 5));
    expect(mecha, greaterThanOrEqualTo(balas));
    // Por detrás no dispara.
    expect(disparos(c, c.x + 400, 8).$1, 0);
  });

  test('la bala del cañón quita un corazón, y un disparo la revienta', () {
    final m = Mundo(nivel: nivel6)..x = 1000;
    m.iguanas.clear();
    m.proyectiles.add(Proyectil(TipoProy.bala, 1150, -34, -320, 0));
    final c = m.corazones;
    pasos(m, 40);
    expect(m.corazones, c - 1);
    final n = Mundo(nivel: nivel6)..x = 1000;
    n.iguanas.clear();
    n.proyectiles.add(Proyectil(TipoProy.bala, 1400, -72, -320, 0));
    n.entrada.luz = true;
    pasos(n, 60);
    expect(n.corazones, n.maxCorazones);
    expect(n.proyectiles.where((p) => p.tipo == TipoProy.bala), isEmpty);
  });

  test('las murallas se pueden subir y caminar por encima', () {
    final p = nivel6.plataformas.first;
    final m = Mundo(nivel: nivel6)..x = p.x + 40;
    m.iguanas.clear();
    m.entrada.salto = true;
    pasos(m, 30);
    m.entrada.salto = false;
    pasos(m, 60);
    expect(m.y, p.y);
    expect(m.suelo, isTrue);
  });

  test('al llegar a la orilla entra caminando al mar y aparece buceando', () {
    final m = Mundo(nivel: nivel6)..x = nivel6.orilla! - 200;
    m.iguanas.clear();
    m.entrada.der = true;
    var vio = false;
    for (var i = 0; i < 60 * 5 && !m.buceo; i++) {
      m.actualizar(dt);
      if (m.zambullida >= 0) vio = true;
    }
    expect(vio, isTrue);
    expect(m.buceo, isTrue);
    expect(m.x, nivel6.fondoMar);
    pasos(m, 60);
    expect(m.zambullida, lessThan(0));
    expect(m.pista, 'mar');
  });

  test('bajo el agua se nada en todas las direcciones sin salirse del agua', () {
    final m = buceando()..entrada.arriba = true;
    pasos(m, 180);
    expect(m.y, techoMar);
    m.entrada
      ..arriba = false
      ..abajo = true
      ..der = true;
    final x0 = m.x;
    pasos(m, 180);
    expect(m.y, pisoMar);
    expect(m.x - x0, greaterThan(veloNado * 2.5));
    // Sin tocar nada se hunde despacito.
    m.entrada
      ..abajo = false
      ..der = false;
    m.y = -300;
    pasos(m, 60);
    expect(m.y, inInclusiveRange(-290.0, -240.0));
  });

  test('quedarse junto a un pez atrapado lo libera, y da su crédito', () {
    final f = nivel6.postes.first, fy = nivel6.pecesY.first;
    final m = buceando(f - 30, fy + altoNado / 2);
    final b0 = m.bombillos;
    for (var i = 0; i < 90 && !m.postes.first.listo; i++) {
      m.entrada.abajo = m.y < fy + altoNado / 2 - 5;
      m.entrada.arriba = m.y > fy + altoNado / 2 + 5;
      m.actualizar(dt);
    }
    expect(m.postes.first.listo, isTrue);
    expect(m.bombillos, greaterThan(b0));
    expect(m.puntoX, f);
  });

  test('las medusas dan corrientazo', () {
    final (mx, my) = nivel6.medusas.first;
    final m = buceando(mx - 300, my);
    m.iguanas.add(Iguana(Tipo.medusa, mx, my));
    final c = m.corazones;
    m.x = mx;
    m.y = my - 20;
    pasos(m, 3);
    expect(m.corazones, lessThan(c));
    expect(m.sonidos, contains('corrientazo'));
  });

  test('las sardinas avisan antes de embestir', () {
    final m = buceando(12900, -260);
    m.iguanas.add(Iguana(Tipo.sardina, 13250, -240)..reloj = 0);
    var aviso = -1.0, carga = -1.0;
    for (var i = 0; i < 120; i++) {
      m.actualizar(dt);
      m.x = 12900;
      final s = m.iguanas.firstWhere((i) => i.tipo == Tipo.sardina);
      if (s.estado == 'avisa' && aviso < 0) aviso = i * dt;
      if (s.estado == 'carga' && carga < 0) carga = i * dt;
    }
    expect(aviso, greaterThanOrEqualTo(0));
    expect(carga - aviso, closeTo(.6, .05));
  });

  test('la sirena se puede vencer y se va nadando', () {
    final m = buceando(nivel6.inicioJefe + 100, -300)..vidas = 99;
    var t = 0.0;
    while (t < 200 && !m.gano) {
      jugar(m, novato: false);
      m.actualizar(dt);
      m.sonidos.clear();
      t += dt;
    }
    expect(m.gano, isTrue);
    final y0 = m.jefe!.y;
    pasos(m, 60);
    expect(m.jefe!.y, lessThan(y0));
  });

  test('ningún mango del mar queda encima de un pez o de una medusa', () {
    final m = Mundo(nivel: nivel6);
    for (final g in m.mangos.where((g) => g.x > nivel6.fondoMar)) {
      expect(g.y, inInclusiveRange(techoMar, pisoMar));
      for (final (k, p) in nivel6.postes.indexed) {
        final dentro = (g.x - p).abs() < 100 && (g.y - nivel6.pecesY[k]).abs() < 60;
        expect(dentro, isFalse, reason: 'mango en (${g.x.round()}, ${g.y.round()})');
      }
    }
    expect(m.mangos.where((g) => g.x > nivel6.orilla! - 250 && g.x < nivel6.fondoMar), isEmpty);
  });
}
