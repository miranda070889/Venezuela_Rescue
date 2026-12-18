import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';

const dt = 1 / 60;

void pasos(Mundo m, int n) {
  for (var i = 0; i < n; i++) {
    m.actualizar(dt);
  }
}

/// Ya adentro de la cueva y sin enemigos, salvo el jefe.
Mundo adentro([double x = 6000]) => Mundo(nivel: nivel1)
  ..dentro = true
  ..x = x
  ..iguanas.removeWhere((i) => i.tipo != Tipo.jefe);

Mundo enGuarida() => adentro(nivel1.inicioJefe + 300)
  ..enJefe = true
  ..vidas = 99;

/// Jugador automático. El novato solo dispara de frente y no esquiva ni se cubre.
void jugarCueva(Mundo m, {required bool novato}) {
  final e = m.entrada..luz = true;
  e.izq = e.der = e.abajo = e.escudo = false;
  if (m.vy >= 0) e.salto = false;
  if (!novato) {
    Iguana? blanco;
    var mejor = 420.0;
    for (final i in m.iguanas) {
      if (!i.viva || (i.tipo == Tipo.jefe && !m.enJefe)) continue;
      final d = sqrt(pow(i.x - m.x, 2) + pow(i.y - m.y + 40, 2));
      if (d < mejor) {
        mejor = d;
        blanco = i;
      }
    }
    e.angulo = blanco == null ? null : atan2(blanco.y - blanco.alto * .5 - (m.y - 72), blanco.x - m.x);
  }
  if (m.enJefe) {
    final j = m.jefe!, d = j.x - m.x;
    e.der = d > 300 || (d > 0 && m.dir < 0);
    e.izq = d < -300 || (d < 0 && m.dir > 0);
    if (!novato) {
      if ((j.estado == 'picada' || j.estado == 'cae' || j.estado == 'arrastra') && d.abs() < 260) {
        e.izq = d > 0;
        e.der = !e.izq;
      }
      if (m.proyectiles.any((p) => p.tipo == TipoProy.onda && (p.x - m.x).abs() < 120)) e.salto = m.suelo || e.salto;
    }
    return;
  }
  final pend = m.postes.where((p) => !p.listo && (p.x - m.x).abs() < 130 && (m.y - m.yPoste(p)).abs() < 2).firstOrNull;
  if (pend != null) {
    e.der = pend.x > m.x + 50;
    e.izq = pend.x < m.x - 50;
    return;
  }
  e.der = true;
  // Brinca piedras y se sube a las repisas que tienen corneta.
  final piedra = m.plataformas.any((p) => p.solida && p.y < m.y - 5 && p.x > m.x && p.x - m.x < 70);
  final sube = m.plataformas.any((p) => p.tipo == 'repisa' && m.postes.any((q) => !q.listo && q.x > p.x && q.x < p.x + p.w) && p.y < m.y - 5 && p.x - m.x < 70 && p.x + 100 > m.x);
  // En el río salta al llegar al borde, y en el aire busca el centro del peldaño.
  bool firme(double x) => m.huecoEn(x) == null || m.plataformas.any((p) => p.tipo == 'peldano' && x > p.x - 10 && x < p.x + p.w + 10);
  final borde = m.enRio && m.suelo && !firme(m.x + 22);
  if (m.enRio && !m.suelo) {
    final c = m.plataformas.where((p) => p.tipo == 'peldano' && (p.x + 70 - m.x).abs() < 60 && p.y >= m.y - 5).firstOrNull;
    if (c != null && m.vy > 0) e.der = m.x < c.x + 60;
  }
  if (m.suelo && (piedra || sube || borde)) e.salto = true;
  if (!m.suelo && m.vy < 0) e.salto = true;
}

(Mundo, double) partida({required bool novato, int vidas = 3}) {
  final m = Mundo(nivel: nivel1)..vidas = vidas;
  var t = 0.0;
  while (t < 400 && !m.gano && !m.perdio) {
    final v = m.vidas;
    jugarCueva(m, novato: novato);
    m.actualizar(dt);
    m.sonidos.clear();
    t += dt;
    // ignore: avoid_print
    if (m.vidas < v) print('murio en x=${m.x.round()} t=${t.round()}');
  }
  // ignore: avoid_print
  print('novato=$novato t=${t.round()} x=${m.x.round()} cornetas=${m.listos} vidas=${m.vidas} corazones=${m.corazones} mangos=${m.cuentaMangos} jefe=${m.jefe?.vida} xp=${m.xp}');
  return (m, t);
}

void main() {
  test('la cueva se puede terminar apagando todas las cornetas', () {
    final (m, _) = partida(novato: false);
    expect(m.gano, isTrue);
    expect(m.reparados, m.postes.length);
    expect(m.guacharos.every((g) => g.corneta.listo), isTrue);
  });

  test('un novato que solo camina y dispara de frente también la termina con 3 vidas', () {
    final (m, t) = partida(novato: true);
    expect(m.gano, isTrue);
    expect(t, inInclusiveRange(60, 300), reason: 'ni muy corto ni eterno');
  });

  test('el bosque se cruza rápido y al final se entra caminando a la cueva', () {
    final m = Mundo(nivel: nivel1);
    var t = 0.0;
    while (!m.dentro && t < 60) {
      m.entrada.der = true;
      m.actualizar(dt);
      t += dt;
      expect(m.x <= nivel1.boca! || m.dentro, isTrue);
    }
    expect(m.dentro, isTrue);
    expect(t, lessThan(25));
    expect(m.x, closeTo(nivel1.dentro, 10));
    // Ya no se puede salir.
    m.entrada
      ..der = false
      ..izq = true;
    pasos(m, 200);
    expect(m.x, greaterThan(nivel1.dentro - 130));
    expect(m.vidas, 3);
  });

  test('mientras entra nada le hace daño', () {
    final m = Mundo(nivel: nivel1)..x = nivel1.boca! - 5;
    m.entrada.der = true;
    pasos(m, 10);
    expect(m.entrando, greaterThan(0));
    m.proyectiles.add(Proyectil(TipoProy.piedra, m.x, m.y - 60, 0, 0));
    pasos(m, 5);
    expect(m.corazones, 3);
  });

  test('al apagar una corneta solo se duermen los guácharos de su zona', () {
    final m = adentro(nivel1.postes[0]);
    expect(m.guacharos, hasLength(nivel1.postes.length * 3));
    pasos(m, 300);
    expect(m.listos, 1);
    expect(m.bombillos, 1);
    for (final g in m.guacharos) {
      expect(g.sueno, g.corneta == m.postes[0] ? 1 : 0);
    }
  });

  test('caer al río cuesta una vida y se revive en la última corneta', () {
    final m = adentro(nivel1.postes[9]);
    pasos(m, 90);
    m.x = nivel1.huecos.first.a + 60;
    pasos(m, 60);
    expect(m.vidas, 2);
    pasos(m, 90);
    expect(m.x, nivel1.postes[9]);
  });

  test('los peldaños del río se alcanzan con un salto cómodo', () {
    for (final h in nivel1.huecos) {
      final ps = [for (final p in nivel1.plataformas) if (p.x > h.a && p.x < h.b) p];
      var x = h.a, y = 0.0;
      for (final p in ps) {
        expect(p.x - x, lessThan(150));
        expect(y - p.y, lessThan(130));
        x = p.x + p.w;
        y = p.y;
      }
      expect(h.b - x, lessThan(150));
    }
  });

  test('en el río los murciélagos no atacan', () {
    final m = Mundo(nivel: nivel1)
      ..dentro = true
      ..x = nivel1.huecos.first.a - 60;
    for (final b in m.iguanas.where((i) => i.tipo == Tipo.murcielago)) {
      b
        ..x = m.x + 200
        ..y = -100
        ..estado = 'grita'
        ..reloj = 0;
    }
    for (var i = 0; i < 600; i++) {
      pasos(m, 1);
      expect(m.proyectiles.where((p) => p.tipo == TipoProy.sonido), isEmpty);
    }
    expect(m.corazones, 3);
  });

  test('a los guácharos no se les puede hacer daño ni ellos lo hacen', () {
    final m = adentro();
    final g = m.guacharos.first;
    m
      ..x = g.x
      ..y = g.y;
    m.entrada.luz = true;
    pasos(m, 60);
    expect(m.corazones, 3);
    expect(m.guacharos, hasLength(nivel1.postes.length * 3));
  });

  test('la corneta de la repisa no se apaga desde el piso', () {
    final k = nivel1.postes.indexWhere((x) => Mundo(nivel: nivel1).yPoste(Poste(x)) < 0);
    final m = adentro(nivel1.postes[k]);
    pasos(m, 120);
    expect(m.listos, 0);
    m
      ..y = -155
      ..vy = 0;
    pasos(m, 90);
    expect(m.listos, 1);
    expect(m.puntoY, -150, reason: 'se revive arriba');
  });

  test('la bulla baja al alejarse y se acaba al apagar todo', () {
    final m = adentro(nivel1.postes[0] - 80);
    final cerca = m.bulla;
    m.x = nivel1.dentro;
    expect(m.bulla, lessThan(cerca));
    expect(m.pista, 'bulla');
    for (final p in m.postes) {
      p.listo = true;
    }
    expect(m.pista, 'cueva');
  });

  test('el charco moja pero no ahoga, y se sale caminando', () {
    final h = nivel1.pozos.first, m = adentro(h.a - 40);
    m.entrada.der = true;
    var hondo = 0.0;
    for (var i = 0; i < 160; i++) {
      pasos(m, 1);
      hondo = max(hondo, m.y);
    }
    expect(hondo, closeTo(hondoPozo, .5));
    expect(m.x, greaterThan(h.b));
    expect((m.y, m.vidas), (0, 3));
  });

  test('la serpiente avisa antes de atacar; agachado o corriendo no alcanza', () {
    for (final (agachado, corre) in [(true, false), (false, true), (false, false)]) {
      final m = Mundo(nivel: nivel1);
      final s = m.iguanas.firstWhere((i) => i.tipo == Tipo.serpiente);
      m.iguanas
        ..clear()
        ..add(s);
      m.x = s.x - (corre ? 260 : 0);
      s.reloj = 0;
      m.entrada
        ..abajo = agachado
        ..der = corre;
      pasos(m, 20);
      if (!corre) expect(s.estado, 'avisa');
      pasos(m, 80);
      expect(m.corazones, agachado || corre ? 3 : 2.5);
    }
  });

  test('los murciélagos atacan por turnos, gritan y mueren de un disparo', () {
    final m = Mundo(nivel: nivel1)
      ..dentro = true
      ..x = 10800
      ..vidas = 99;
    final vistos = <String>{};
    for (var i = 0; i < 60 * 60; i++) {
      pasos(m, 1);
      vistos.addAll([for (final g in m.iguanas) if (g.tipo == Tipo.murcielago) g.estado]);
      expect(m.iguanas.where((g) => g.tipo == Tipo.murcielago && g.estado != 'espera' && g.estado != 'sube').length, lessThanOrEqualTo(2));
    }
    expect(vistos, containsAll(['mira', 'pica', 'baja', 'grita', 'sube']));
    final b = m.iguanas.firstWhere((g) => g.tipo == Tipo.murcielago);
    m.proyectiles.add(Proyectil(TipoProy.luz, b.x, b.y - 20, 10, 0, poder: poderes.first));
    pasos(m, 2);
    expect(b.viva, isFalse);
  });

  test('cada golpe quita medio corazón', () {
    final m = adentro();
    m.proyectiles.add(Proyectil(TipoProy.sonido, m.x, m.y - 60, 0, 0));
    pasos(m, 1);
    expect(m.corazones, 2.5);
  });

  test('el Murcielagón ataca por aire y por tierra, y mareado no hace daño', () {
    final m = enGuarida();
    final vistos = <String>{};
    for (var i = 0; i < 60 * 120; i++) {
      m
        ..corazones = 3
        ..vidas = 99;
      if (i == 60 * 60) m.jefe!.vida = 10;
      pasos(m, 1);
      vistos.add(m.jefe!.estado);
      expect(m.jefe!.y, inInclusiveRange(-420, 0));
    }
    expect(vistos, containsAll(['espera', 'sonido', 'picada', 'cae', 'mareada', 'tierra', 'arrastra', 'llama']));
    expect(m.iguanas.where((i) => i.tipo == Tipo.murcielago).length, lessThanOrEqualTo(4));

    final q = enGuarida();
    q.jefe!
      ..x = q.x
      ..y = 0
      ..estado = 'mareada'
      ..reloj = 9;
    pasos(q, 60);
    expect(q.corazones, 3);
  });

  test('los otros mundos quedaron igual: postes, válvulas y su orden', () {
    expect([for (final n in niveles) n.nombre], ['La cueva ruidosa', 'El apagón', 'La inundación', 'El gran sismo', 'El incendio', 'Isla contaminada', 'El derrame', 'La gran fuga', 'El asfaltado', 'El descenso', 'Los médanos', 'La mina', 'El basurero', 'La persecución']);
    expect([for (final n in niveles) n.numero], [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14]);
    expect(nivel2.guayas, isTrue);
    expect(nivel3.inundado, isTrue);
    expect(Mundo(nivel: nivel2).guacharos, isEmpty);
  });
}
