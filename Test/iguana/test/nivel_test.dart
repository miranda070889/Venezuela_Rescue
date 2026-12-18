import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';

const dt = 1 / 60;

void pasos(Mundo m, int n) {
  for (var i = 0; i < n; i++) {
    m.actualizar(dt);
  }
}

Mundo enArena() => Mundo(nivel: nivel2)
  ..x = inicioJefe + 300
  ..enJefe = true
  ..vidas = 99
  ..iguanas.removeWhere((i) => i.tipo != Tipo.jefe);

/// Un "jugador automático" recorre el nivel para comprobar que se puede ganar.
void main() {
  test('el nivel se puede terminar', () {
    final m = Mundo(nivel: nivel2)..vidas = 99;
    var t = 0.0;
    while (t < 500 && !m.gano && !m.perdio) {
      final v = m.vidas, px = m.x;
      jugarSolo(m, t);
      m.actualizar(dt);
      m.sonidos.clear();
      t += dt;
      // ignore: avoid_print
      if (m.vidas < v) print('murio en x=${px.round()} t=${t.round()}');
    }
    // ignore: avoid_print
    print('t=$t x=${m.x} postes=${m.listos} vidas=${m.vidas} mangos=${m.cuentaMangos}/${m.mangos.length} jefe=${m.jefe?.vida}');
    expect(m.gano, isTrue);
    expect(m.listos, m.postes.length);
  });

  test('el mundo 3 se puede terminar', () {
    final m = Mundo(nivel: nivel3)..vidas = 99;
    var t = 0.0, alta = 0.0;
    while (t < 500 && !m.gano && !m.perdio) {
      final v = m.vidas, px = m.x, n = m.listos;
      jugarAgua(m, t);
      m.actualizar(dt);
      m.sonidos.clear();
      t += dt;
      if (!m.enJefe) alta = max(alta, m.agua);
      // ignore: avoid_print
      if (m.vidas < v) print('murio en x=${px.round()} y=${m.y.round()} t=${t.round()} agua=${m.agua.round()}');
      // ignore: avoid_print
      if (m.listos > n) print('desague $n t=${t.round()} agua=${m.agua.round()} cuenta=${m.cuenta.round()}');
    }
    // ignore: avoid_print
    print('t=$t x=${m.x} desagues=${m.listos} vidas=${m.vidas} agua max=${alta.round()} jefe=${m.jefe?.vida} inundada=${m.inundada}');
    expect(m.gano, isTrue);
    expect(m.listos, m.postes.length);
  });

  test('mundo 3: se alterna nublado y sol, sin cambios bruscos', () {
    final m = Mundo(nivel: nivel3);
    var antes = 0.0;
    for (var t = 0.0; t < 120; t += dt) {
      m.tiempo = t;
      expect((m.sol - antes).abs(), lessThan(.02));
      antes = m.sol;
    }
    for (final (t, sol) in [(10.0, 0), (24.9, 0), (32.0, 1), (45.0, 1), (50.0, 0), (74.9, 0), (82.0, 1)]) {
      m.tiempo = t;
      expect(m.sol, sol);
    }
    expect((Mundo(nivel: nivel2)..tiempo = 32).sol, 0);
  });

  test('mundo 3: la sardina solo hace daño saltando y quita media vida', () {
    final m = Mundo(nivel: nivel3);
    pasos(m, 5);
    m.iguanas.clear();
    final s = Iguana(Tipo.sardina, m.x, m.y - 40);
    m.iguanas.add(s);
    pasos(m, 1);
    expect(m.corazones, 3, reason: 'nadando no hace daño');
    s
      ..estado = 'salta'
      ..x = m.x
      ..y = m.y - 40
      ..vy = -100;
    pasos(m, 1);
    expect(m.corazones, 1.5);
    expect(m.vidas, 3);
  });

  test('mundo 3: el agua no ahoga: con poca se camina por la calle y con mucha se nada', () {
    final m = Mundo(nivel: nivel3)
      ..x = 560
      ..y = 0;
    m.iguanas.clear();
    m.agua = 70;
    m.entrada.der = true;
    pasos(m, 60);
    expect(m.vidas, 3);
    expect(m.nada, isFalse);
    expect(m.y, 0);
    expect(m.x, greaterThan(600));
    // Agua honda: flota hasta la superficie sin perder vida.
    m
      ..agua = 160
      ..entrada.der = false;
    pasos(m, 240);
    expect(m.vidas, 3);
    expect(m.corazones, 3);
    expect(m.nada, isTrue);
    expect(m.y + m.agua, closeTo(flote, 3));
    // Bucea hacia abajo y dispara dentro del agua.
    m.entrada
      ..abajo = true
      ..luz = true;
    pasos(m, 60);
    expect(m.y + m.agua, greaterThan(100));
    expect(m.proyectiles.where((p) => p.tipo == TipoProy.luz), isNotEmpty);
    // De vuelta en la superficie, el salto lo saca del agua.
    m.entrada
      ..abajo = false
      ..luz = false;
    pasos(m, 200);
    m.entrada.salto = true;
    var arriba = 0.0;
    for (var k = 0; k < 40; k++) {
      pasos(m, 1);
      arriba = min(arriba, m.y + m.agua);
    }
    expect(arriba, lessThan(-80));
    expect(m.vidas, 3);
  });

  test('mundo 3: el desagüe baja el agua, pero cada vez menos', () {
    final m = Mundo(nivel: nivel3);
    m.iguanas.clear();
    var antes = 0.0;
    for (final (k, v) in m.postes.indexed) {
      m
        ..x = v.x
        ..y = yValvula
        ..vy = 0
        ..agua = 150;
      pasos(m, 90);
      expect(v.listo, isTrue);
      pasos(m, 120);
      // Baja, pero nunca del todo, y el mínimo va subiendo.
      expect(m.agua, lessThan(128));
      expect(m.agua, greaterThanOrEqualTo(m.pisoAgua));
      expect(m.agua, greaterThan(antes));
      if (k == 0) expect(m.agua, lessThan(70));
      antes = m.pisoAgua;
    }
    expect(m.bombillos, m.postes.length - 1 + 5);
  });

  test('mundo 3: desde el agua no se abre la válvula', () {
    final m = Mundo(nivel: nivel3)
      ..x = 1500
      ..y = 0;
    m.iguanas.clear();
    pasos(m, 120);
    expect(m.listos, 0);
  });

  test('mundo 3: si el agua llega arriba se pierde', () {
    final m = Mundo(nivel: nivel3);
    m.iguanas.clear();
    final c = m.cuenta;
    expect(c, greaterThan(60));
    pasos(m, 600);
    expect(m.cuenta, closeTo(c - 10, .5));
    m.agua = aguaMax - .01;
    m.y = -400;
    pasos(m, 1);
    expect(m.perdio, isTrue);
    expect(m.inundada, isTrue);
  });

  test('mundo 3: la balsa sube con el agua y lleva al jugador', () {
    final m = Mundo(nivel: nivel3);
    m.iguanas.clear();
    final b = m.plataformas.firstWhere((p) => p.flota);
    m
      ..x = b.x + 70
      ..y = m.yDe(b) - 5;
    pasos(m, 20);
    expect(m.suelo, isTrue);
    m.agua = 90;
    pasos(m, 2);
    expect(m.y, closeTo(m.yDe(b), 1));
    expect(m.vidas, 3);
  });

  test('mundo 3: el bagre usa todos sus ataques y la ola se salta', () {
    final m = Mundo(nivel: nivel3)
      ..x = nivel3.inicioJefe + 200
      ..y = -172
      ..vidas = 999;
    pasos(m, 600);
    expect(m.enJefe, isTrue);
    expect(m.agua, closeTo(aguaJefe, 30));
    final vistos = <String>{};
    for (var i = 0; i < 60 * 90; i++) {
      pasos(m, 1);
      vistos.add(m.jefe!.estado);
    }
    expect(vistos, containsAll(['salto', 'aire', 'escupe', 'ola', 'cardumen']));
    // Las sardinas que llama no se acumulan.
    expect(m.iguanas.where((i) => i.tipo == Tipo.sardina && i.x > nivel3.inicioJefe).length, lessThan(8));

    final o = Mundo(nivel: nivel3)
      ..x = nivel3.inicioJefe + 200
      ..y = -172
      ..enJefe = true
      ..agua = aguaJefe;
    o.jefe!.reloj = 99;
    pasos(o, 3);
    o.proyectiles.add(Proyectil(TipoProy.ola, o.x + 60, -aguaJefe, -330, 0));
    pasos(o, 30);
    expect(o.corazones, lessThan(3), reason: 'la ola alcanza el techo del autobús');
    final s = Mundo(nivel: nivel3)
      ..x = nivel3.inicioJefe + 200
      ..y = -172
      ..enJefe = true
      ..agua = aguaJefe;
    s.jefe!.reloj = 99;
    pasos(s, 3);
    s.proyectiles.add(Proyectil(TipoProy.ola, s.x + 110, -aguaJefe, -330, 0));
    s.entrada.salto = true;
    pasos(s, 40);
    expect(s.corazones, 3, reason: 'saltando se esquiva');
  });

  test('una piedra quita media vida; la segunda mata', () {
    final m = Mundo(nivel: nivel2);
    m.iguanas.clear();
    void piedra() {
      m.invul = 0;
      m.proyectiles.add(Proyectil(TipoProy.piedra, m.x, m.y - 60, 0, 0));
      pasos(m, 1);
    }

    piedra();
    expect(m.vidas, 3);
    expect(m.corazones, 1.5);
    piedra();
    expect(m.vidas, 2);
  });

  test('cada 40 mangos dan una vida, hasta 5; los acumulados no cuentan', () {
    final m = Mundo(nivel: nivel2, mangosPrevios: 39);
    m.iguanas.clear();
    m.mangos
      ..clear()
      ..addAll([for (var i = 0; i < 39; i++) Mango(m.x, m.y - 40)]);
    expect(m.vidas, 3);
    pasos(m, 1);
    expect(m.vidas, 3);
    m.mangos.add(Mango(m.x, m.y - 40));
    pasos(m, 1);
    expect(m.vidas, 4);
    m.mangos.addAll([for (var i = 0; i < 120; i++) Mango(m.x, m.y - 40), Mango(m.x, m.y - 40, dorado: true)]);
    pasos(m, 1);
    expect(m.vidas, 5, reason: 'nunca más de 5');
    expect(m.cuentaMangos, 160, reason: 'pero los mangos se siguen acumulando');
  });

  test('cada mundo tiene un solo mango dorado, y se puede ver', () {
    for (final n in niveles) {
      final d = Mundo(nivel: n).mangos.where((g) => g.dorado).toList();
      expect(d, hasLength(1), reason: n.nombre);
      expect(d.single.x, inInclusiveRange(n.inicio.$1, n.largo), reason: n.nombre);
    }
  });

  test('cada poder dispara lo que dice: ráfaga, líneas y alcance', () {
    for (final p in poderes) {
      final m = Mundo(nivel: nivel2, poder: p);
      m.iguanas.clear();
      m.entrada.luz = true;
      pasos(m, 1);
      expect(m.proyectiles, hasLength(p.lineas), reason: p.nombre);
      // En abanico salen en diagonal: cuenta la distancia recorrida, no solo la horizontal.
      final x0 = m.proyectiles.first.x, y0 = m.proyectiles.first.y;
      m.entrada.luz = false;
      pasos(m, 15);
      expect(m.proyectiles, hasLength(p.lineas * p.rafaga), reason: p.nombre);
      var lejos = 0.0;
      for (var i = 0; i < 120 && m.proyectiles.isNotEmpty; i++) {
        final q = m.proyectiles.first;
        lejos = max(lejos, sqrt(pow(q.x - x0, 2) + pow(q.y - y0, 2)));
        pasos(m, 1);
      }
      expect(m.proyectiles, isEmpty);
      expect(lejos, closeTo(p.alcance, p.velocidad / 25), reason: p.nombre);
    }
    // Se tiene que notar la diferencia entre uno y otro.
    expect(medio, greaterThan(corto * 1.5));
    expect(largo, greaterThan(medio * 1.5));
    for (final p in poderes.skip(1)) {
      expect(p.precio, greaterThan(0));
    }
  });

  test('más objetivos y menos tiempo dan más XP; sin completar no hay XP', () {
    int xp(int hechos, double t, {bool gano = true}) => (Mundo(nivel: nivel2)
          ..gano = gano
          ..reparados = hechos
          ..tiempo = t)
        .xp;
    expect(xp(11, 100), greaterThan(xp(11, 200)));
    expect(xp(11, 100), greaterThan(xp(5, 100)));
    expect(xp(3, 9999), xpMundo + 3 * xpObjetivo);
    for (final n in niveles) {
      for (final (hechos, gana) in [(0, false), (2, false), (3, true)]) {
        final m = Mundo(nivel: n)
          ..gano = true
          ..reparados = hechos;
        // En la persecución son tres en total (y en línea se reparten): basta con una.
        expect(m.xp > 0, gana || n.ciudad != null && hechos > 0, reason: '${n.nombre} con $hechos');
      }
    }
    expect(xp(11, 100, gano: false), 0);
  });

  test('reparar un poste da un bombillo', () {
    final m = Mundo(nivel: nivel2)..x = 760;
    m.iguanas.clear();
    pasos(m, 90);
    expect(m.bombillos, 1);
    expect(m.reparados, 1);
  });

  test('las mejoras del taller funcionan', () {
    final m = Mundo(nivel: nivel2, mejoras: {'corazon'});
    expect(m.vidas, 3);
    expect(m.corazones, 4);
  });

  test('la grieta avisa, se traga al que se queda y se esquiva moviéndose', () {
    for (final huye in [true, false]) {
      final m = enArena();
      m.jefe!
        ..reloj = 0
        ..estado = 'pisoteo';
      pasos(m, 2);
      expect(m.grietas, hasLength(1));
      m.jefe!.reloj = 999;
      pasos(m, 30);
      expect(m.y, 0, reason: 'durante el aviso no se cae');
      m.entrada.izq = huye;
      pasos(m, 30);
      m.entrada.izq = false;
      pasos(m, 60);
      expect(m.vidas, huye ? 99 : 98);
    }
  });

  test('los escalones de la jefa pasan por encima, duran 2 segundos y vuelven', () {
    final m = enArena();
    final j = m.jefe!..reloj = 999;
    final bajo = nivel2.escalones[0], alto = nivel2.escalones[1];
    // Se alcanzan saltando: del piso al primero y de ahí al segundo.
    expect(-bajo.y, lessThan(190));
    expect(bajo.y - alto.y, lessThan(190));
    m
      ..x = alto.x + 40
      ..y = alto.y - 10
      ..vy = 0;
    pasos(m, 10);
    expect(m.y, alto.y);
    // La embestida pasa por debajo sin hacer daño.
    j
      ..x = m.x + 100
      ..dir = -1
      ..estado = 'embiste'
      ..reloj = 0;
    pasos(m, 50);
    expect(j.x, lessThan(m.x));
    expect(m.corazones, 3);
    j
      ..x = finArena - 120
      ..estado = 'espera'
      ..reloj = 999;
    pasos(m, 90);
    expect(m.hayEscalon(1), isFalse);
    for (final k in [0, 2, 3, 4, 5]) {
      expect(m.hayEscalon(k), isTrue, reason: 'el que no se pisa no desaparece');
    }
    expect(m.y, 0, reason: 'se cayó al desvanecerse');
    pasos(m, 300);
    expect(m.hayEscalon(1), isTrue);
  });

  test('agachado se esquiva la piedra alta; de pie no', () {
    for (final agachado in [true, false]) {
      final m = enArena();
      m.jefe!.reloj = 99;
      m.entrada.abajo = agachado;
      pasos(m, 5);
      m.proyectiles.add(Proyectil(TipoProy.lanzada, m.x + 200, -118, -430, 0));
      pasos(m, 60);
      expect(m.corazones, agachado ? 3.0 : 2.0);
    }
  });

  test('se pasa por debajo de la barrera solo agachado', () {
    final p = nivel2.plataformas.firstWhere((p) => p.tipo == 'barra');
    for (final agachado in [true, false]) {
      final m = Mundo(nivel: nivel2)..x = p.x - 60;
      m.iguanas.clear();
      m.entrada
        ..der = true
        ..abajo = agachado;
      pasos(m, 120);
      expect(m.x > p.x + p.w, agachado);
    }
    // Debajo no se puede parar ni saltar a través.
    final m = Mundo(nivel: nivel2)..x = p.x - 60;
    m.iguanas.clear();
    m.entrada
      ..der = true
      ..abajo = true;
    while (m.x < p.x + 40) {
      pasos(m, 1);
    }
    m.entrada
      ..der = false
      ..abajo = false
      ..salto = true;
    pasos(m, 30);
    expect(m.agachado, isTrue);
    expect(m.x, inInclusiveRange(p.x, p.x + p.w));
  });

  test('la linterna va a donde se apunta', () {
    (double, double) disparo(void Function(Entrada) f) {
      final m = Mundo(nivel: nivel2);
      m.iguanas.clear();
      f(m.entrada..luz = true);
      pasos(m, 1);
      final p = m.proyectiles.first;
      return (p.vx.roundToDouble(), p.vy.roundToDouble());
    }

    final v = poderes.first.velocidad;
    expect(disparo((e) {}), (v, 0));
    expect(disparo((e) => e.arriba = true), (0, -v));
    expect(disparo((e) => e
      ..arriba = true
      ..izq = true).$1, lessThan(-600));
    expect(disparo((e) => e.angulo = pi), (-v, 0));
  });

  test('el escudo cubre por completo 3 segundos y tarda 7 en volver', () {
    final m = Mundo(nivel: nivel2);
    m.iguanas.clear();
    m.entrada.escudo = true; // Un solo toque.
    pasos(m, 30);
    for (final lado in [-60.0, 60.0]) {
      m.proyectiles.add(Proyectil(TipoProy.piedra, m.x + lado, m.y - 60, -lado * 5, 0));
      pasos(m, 20);
    }
    m.proyectiles.add(Proyectil(TipoProy.roca, m.x, m.y - 120, 0, 0));
    pasos(m, 20);
    expect(m.corazones, 3);
    expect(m.escudo, isTrue);
    pasos(m, 120);
    expect(m.escudo, isFalse);
    m.entrada.escudo = true;
    pasos(m, 60);
    expect(m.escudo, isFalse, reason: 'todavía no está listo');
    pasos(m, 60 * 7);
    expect(m.escudo, isFalse, reason: 'el toque anterior no se guarda');
    m.entrada.escudo = true;
    pasos(m, 2);
    expect(m.escudo, isTrue);
  });

  test('quedarse cubierto contra la jefa no sirve', () {
    final m = enArena();
    for (var i = 0; i < 60 * 90; i++) {
      m.entrada.escudo = true;
      pasos(m, 1);
    }
    expect(m.gano, isFalse);
    expect(m.vidas, lessThan(99));
  });

  test('escudo a tiempo devuelve la piedra y golpea a la jefa', () {
    final m = enArena();
    final j = m.jefe!..reloj = 99;
    m.dir = 1;
    m.proyectiles.add(Proyectil(TipoProy.lanzada, m.x + 60, -90, -430, 0));
    m.entrada.escudo = true;
    pasos(m, 120);
    expect(m.corazones, 3);
    expect(j.vida, vidaJefe - 4);
  });

  test('la jefa usa todos sus ataques y nunca llueven muchas rocas', () {
    final m = enArena();
    final vistos = <String>{};
    var maxRocas = 0;
    for (var i = 0; i < 60 * 150; i++) {
      m
        ..corazones = 3
        ..vidas = 99;
      if (i > 60 * 75) m.jefe!.vida = 10;
      m.actualizar(dt);
      vistos.add(m.jefe!.estado);
      maxRocas = max(maxRocas, m.proyectiles.where((p) => p.tipo == TipoProy.roca).length);
    }
    expect(vistos, containsAll(['roca', 'lanza', 'salto', 'aire', 'embiste', 'escupe', 'rueda', 'pisoteo', 'mareada']));
    expect(maxRocas, lessThanOrEqualTo(2));
    expect(m.jefe!.y, lessThanOrEqualTo(0));
  });

  test('la roca se esquiva moviéndose', () {
    final m = enArena();
    m.jefe!.reloj = 99;
    m.proyectiles.add(Proyectil(TipoProy.roca, m.x, -780, 0, 0, espera: .5));
    pasos(m, 30); // medio segundo de reacción
    m.entrada.izq = true;
    pasos(m, 90);
    expect(m.muerto, lessThan(0));
    expect(m.vidas, greaterThanOrEqualTo(99));
  });

  test('mangos dispersos y alcanzables', () {
    final l = Mundo(nivel: nivel2).mangos.toList()..sort((a, b) => a.x.compareTo(b.x));
    for (var i = 0; i + 2 < l.length; i++) {
      expect(l[i + 2].x - l[i].x, greaterThan(90), reason: 'grupo en ${l[i].x}');
    }
    for (final m in l) {
      // Salto (unos 200) + altura del jugador, desde el piso o desde una tarima.
      var base = 0.0;
      for (final p in nivel2.plataformas) {
        if (m.x > p.x - 60 && m.x < p.x + p.w + 60) base = min(base, p.y);
      }
      expect(m.y, greaterThan(base - 315), reason: 'mango en ${m.x}');
    }
  });
}

void jugarSolo(Mundo m, double t) {
  final e = m.entrada;
  e.luz = true;
  e.izq = e.der = e.abajo = e.escudo = false;
  // Apunta como lo haría una persona: a la iguana viva más cercana.
  Iguana? blanco;
  var mejor = 660.0;
  for (final i in m.iguanas) {
    if (!i.viva || (i.tipo == Tipo.jefe && !m.enJefe)) continue;
    final d = sqrt(pow(i.x - m.x, 2) + pow(i.y - m.y + 40, 2));
    if (d < mejor) {
      mejor = d;
      blanco = i;
    }
  }
  e.angulo = blanco == null ? null : atan2(blanco.y - blanco.alto * .5 - (m.y - 72), blanco.x - m.x);
  if (m.enJefe) {
    final d = m.jefe!.x - m.x;
    e.der = d < 0 && d > -330 || m.x < inicioJefe + 120;
    e.izq = !e.der && d > 0 && d < 330;
    final r = m.proyectiles.where((p) => p.tipo == TipoProy.roca && (p.x - m.x).abs() < 90).firstOrNull;
    if (r != null) {
      e.der = r.x <= m.x;
      e.izq = !e.der;
    }
    final g = m.grietas.where((g) => (g.x - m.x).abs() < 95).firstOrNull;
    if (g != null) {
      e.der = m.x >= g.x;
      e.izq = !e.der;
    }
    bool viene(Proyectil p) => p.tipo != TipoProy.luz && !p.mia && (p.x - m.x).abs() < 150 && p.y > -220;
    final alta = m.proyectiles.any((p) => viene(p) && p.tipo == TipoProy.lanzada && p.y < -80);
    final baja = m.proyectiles.any((p) => viene(p) && p.y >= -80);
    e.abajo = alta && !baja;
    if (d.abs() < 360 && m.jefe!.estado == 'embiste') e.escudo = true;
    e.salto = baja && t % .9 < .5;
    return;
  }
  final pend = m.postes.where((p) => !p.listo && p.x <= m.x + 40).firstOrNull;
  if (pend != null) {
    final ocupado = m.iguanas.any((i) => i.viva && i.poste == m.postes.indexOf(pend));
    if (pend.x < m.x - 40 && !ocupado) {
      e.izq = true;
      _saltar(m, -1);
    } else {
      e.salto = false;
    }
    return;
  }
  final cerca = m.iguanas.any((i) => i.viva && i.tipo != Tipo.jefe && i.x > m.x && i.x - m.x < 300 && i.y > -100);
  e.der = !cerca || !m.suelo || m.huecoEn(m.x) != null;
  // En el aire, como lo haría una persona: frena si va a caer dentro de un hueco.
  if (!m.suelo && m.vy > 0 && m.y > -160 && m.huecoEn(m.x) == null && m.huecoEn(m.x + 70) != null) e.der = false;
  _saltar(m, 1);
}

void _saltar(Mundo m, int d) {
  final barra = m.plataformas.any((p) => p.tipo == 'barra' && m.y > -100 && (p.x + p.w / 2 - m.x).abs() < 120);
  m.entrada.abajo = barra;
  final hueco = m.huecoEn(m.x + d * 55) != null && m.suelo;
  final caja = m.plataformas.any((p) => p.solida && p.y < m.y - 5 && (p.x + p.w / 2 - m.x) * d > 0 && (p.x + p.w / 2 - m.x).abs() < 110);
  if (!barra && (hueco || (caja && m.suelo))) {
    m.entrada.salto = !m.entrada.salto; // soltar y volver a pulsar
  } else if (m.suelo || m.vy > 100) {
    m.entrada.salto = false;
  }
}

/// Jugador automático del mundo 3: va de tarima en tarima sin tocar el fondo.
void jugarAgua(Mundo m, double t) {
  final e = m.entrada;
  e.luz = true;
  e.izq = e.der = e.abajo = e.escudo = false;
  Iguana? blanco;
  var mejor = 620.0;
  for (final i in m.iguanas) {
    if (!i.viva || (i.tipo == Tipo.jefe && !m.enJefe)) continue;
    final d = sqrt(pow(i.x - m.x, 2) + pow(i.y - m.y + 40, 2));
    if (d < mejor) {
      mejor = d;
      blanco = i;
    }
  }
  e.angulo = blanco == null ? null : atan2(blanco.y - blanco.alto * .5 - (m.y - 72), blanco.x - m.x);
  if (m.vy >= 0) e.salto = false;
  if (m.enJefe) {
    final j = m.jefe!, bus = m.plataformas.lastWhere((p) => p.tipo == 'bus' && p.x < m.x + 100);
    // Se queda en el techo del autobús y se aparta de donde va a salir el bagre.
    final centro = bus.x + bus.w / 2;
    var meta = centro;
    if (j.estado == 'salto' || j.estado == 'aire') meta = j.x < m.x ? bus.x + bus.w - 30 : bus.x + 30;
    if ((j.x - m.x).abs() > 230 && j.estado == 'aire') meta = m.x;
    e.der = m.x < meta - 12;
    e.izq = m.x > meta + 12;
    final ola = m.proyectiles.any((p) => p.tipo == TipoProy.ola && (p.x - m.x) * p.vx < 0 && (p.x - m.x).abs() < 130);
    final gota = m.proyectiles.any((p) => p.tipo == TipoProy.gota && (p.x - m.x).abs() < 170);
    final sardina = m.iguanas.any((i) => i.tipo == Tipo.sardina && i.estado == 'salta' && (i.x - m.x).abs() < 150);
    if (ola && m.suelo) e.salto = true;
    // Si cayó al agua: nada hasta la superficie y salta para volver al techo.
    if (m.nada && m.y + m.agua < flote + 5) e.salto = true;
    e.escudo = gota || sardina;
    return;
  }
  if (m.nada) {
    // En el agua honda: nada hacia adelante y, en la superficie, salta para subirse a lo que haya.
    e.der = true;
    if (m.y + m.agua < flote + 5) e.salto = true;
    return;
  }
  bool tapada(Plataforma p) => m.plataformas.any((q) => q != p && q.x == p.x && q.y < p.y && q.y > p.y - 130);
  bool sirve(Plataforma p) => p.tipo != 'barra' && !tapada(p) && -m.yDe(p) > m.agua - 30;
  final sobre = m.suelo
      ? m.plataformas.where((p) => (m.y - m.yDe(p)).abs() < 2 && m.x > p.x - 17 && m.x < p.x + p.w + 17).lastOrNull
      : null;
  if (sobre != null && sobre.tipo == 'valvula') {
    final v = m.postes.firstWhere((p) => (p.x - sobre.x - 65).abs() < 5);
    if (!v.listo) {
      e.der = m.x < v.x - 30;
      e.izq = m.x > v.x + 30;
      return;
    }
  }
  final desde = sobre == null ? m.x : sobre.x + sobre.w, base = sobre == null ? m.y : m.yDe(sobre);
  final sig = m.plataformas
      .where((p) => sirve(p) && (sobre == null ? p.x + p.w > m.x + 20 : p.x > sobre.x) && base - m.yDe(p) < 188 && p.x - desde < 255)
      .firstOrNull;
  if (sig == null) {
    e.der = true;
    return;
  }
  if (m.suelo) {
    e.der = true;
    final pegada = sig.x - desde < 18 && m.yDe(sig) >= base - 1;
    var borde = desde + 4;
    if (sig.solida && m.yDe(sig) < base) borde = min(borde, sig.x - 48);
    if (sobre == null) borde = sig.x - 150;
    if (!pegada && m.x >= borde) e.salto = true;
  } else {
    // En el aire apunta al centro de la tarima que sigue.
    final c = sig.x + min(sig.w / 2, 60);
    e.der = m.x < c - 8;
    e.izq = m.x > c + 22;
  }
}
