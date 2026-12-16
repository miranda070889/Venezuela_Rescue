// Los superpoderes de la tienda: cada uno hace lo suyo, una sola vez por partida.
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';

void pasos(Mundo m, double s) {
  for (var t = 0.0; t < s; t += 1 / 60) {
    m.actualizar(1 / 60);
  }
}

Mundo listo(String? sp, [Nivel n = nivel2]) {
  final m = Mundo(nivel: n, superpoder: sp);
  pasos(m, 1);
  return m;
}

/// Salta hacia adelante y devuelve (alto, lejos) del salto.
(double, double) saltar(Mundo m) {
  final x0 = m.x;
  m.entrada
    ..der = true
    ..salto = true;
  var alto = 0.0, t = 0.0;
  do {
    m.actualizar(1 / 60);
    t += 1 / 60;
    alto = max(alto, -m.y);
  } while ((!m.suelo || t < .1) && t < 3);
  return (alto, m.x - x0);
}

double max(double a, double b) => a > b ? a : b;

void main() {
  test('invisible: nada le hace daño durante 20 s', () {
    final m = listo('invisible');
    m.entrada.superpoder = true;
    pasos(m, .1);
    expect(m.invisible, isTrue);
    for (var k = 0; k < 6; k++) {
      m.iguanas.add(Iguana(Tipo.piso, m.x + 5, m.y));
      pasos(m, .5);
    }
    expect(m.corazones, m.maxCorazones);
    pasos(m, 17);
    expect(m.invisible, isFalse);
  });

  test('tormenta: vence a los enemigos que se ven, no a los lejanos, y se usa una vez', () {
    final m = listo('tormenta');
    final cerca = [for (var k = 0; k < 5; k++) Iguana(Tipo.piso, m.x + 300 + k * 120, 0)];
    final lejos = Iguana(Tipo.piso, m.x + 5000, 0);
    m.iguanas.addAll([...cerca, lejos]);
    m.entrada.superpoder = true;
    pasos(m, .3);
    expect(cerca.every((i) => !i.viva), isTrue);
    expect(lejos.viva, isTrue);
    pasos(m, 16);
    m.entrada.superpoder = true;
    pasos(m, .1);
    expect(m.superT, 0, reason: 'una sola vez por partida');
    expect(m.cargaSuper, 0);
  });

  test('tormenta: bloqueada contra el jefe (y si llega encendida, se apaga)', () {
    final m = listo('tormenta')..enJefe = true;
    expect(m.puedeSuper, isFalse);
    expect(m.cargaSuper, inExclusiveRange(0, 1), reason: 'el botón se ve bloqueado');
    final j = m.jefe!, vida = j.vida;
    m.entrada.superpoder = true;
    pasos(m, 1);
    expect((m.superT, m.superUsado, j.vida), (0, false, vida));
    final n = listo('tormenta');
    n.entrada.superpoder = true;
    pasos(n, .2);
    n.enJefe = true;
    pasos(n, .2);
    expect(n.superT, 0, reason: 'se apaga al llegar al jefe');
  });

  test('con la Supernova el jefe tiene el doble de vida; con otra arma, igual que antes', () {
    final normal = Mundo(nivel: nivel2), sn = Mundo(nivel: nivel2, poder: poderDe('fuego3'));
    expect(normal.jefe!.vida, nivel2.vidaJefe);
    expect(Mundo.vidaSupernova, 2);
    expect(sn.jefe!.vida, nivel2.vidaJefe * Mundo.vidaSupernova);
    expect(sn.vidaMaxJefe, nivel2.vidaJefe * Mundo.vidaSupernova);
    expect((sn..enLinea = true).jefe!.vida, nivel2.vidaJefe * Mundo.vidaSupernova * 2);
    final f = Mundo(nivel: nivel2, poder: poderDe('fuego2'));
    expect(f.jefe!.vida, nivel2.vidaJefe, reason: 'otra arma: igual que antes');
  });

  test('imán cósmico: los mangos de la pantalla vuelan hasta el jugador', () {
    final m = listo('iman');
    final g = Mango(m.x + 700, -250);
    m.mangos.add(g);
    m.entrada.superpoder = true;
    pasos(m, 2);
    expect(g.tomado, isTrue);
  });

  test('regeneración: llena los corazones 6 veces en 30 s, sin dar vidas', () {
    final m = listo('regenera');
    final vidas = m.vidas;
    m.entrada.superpoder = true;
    var llenos = 0;
    for (var s = 0; s < 34; s++) {
      m.corazones = 1;
      pasos(m, 1);
      if (m.corazones == m.maxCorazones) llenos++;
    }
    expect(llenos, 6);
    expect(m.vidas, vidas);
  });

  test('super salto: el doble de alto y de lejos', () {
    final (alto, lejos) = saltar(listo(null));
    final m = listo('salto')..entrada.superpoder = true;
    pasos(m, .1);
    final (alto2, lejos2) = saltar(m);
    expect(alto2 / alto, closeTo(2, .25));
    expect(lejos2 / lejos, greaterThan(1.8));
  });

  test('en el camión no hay superpoder, y el salto no sirve en la avioneta', () {
    expect(Mundo(nivel: nivel9, superpoder: 'tormenta').superpoder, isNull);
    final v = listo('salto', nivel5);
    expect(v.puedeSuper, isFalse);
  });
}
