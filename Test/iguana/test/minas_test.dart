// Las minas de oro (mundo 12): colinas, pozos dorados con la pepita en el fondo, el carrito de
// la mina, las grúas de la carretera y los dos hermanos Ratazo. Recorrerlo entero pintando de
// vez en cuando: sin errores ni atascos.
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart' show misionesEnLinea;
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  test('el mundo 12 es el último, se juega en línea y tiene sus ratas y animales', () {
    expect(niveles.last, nivel12);
    expect(misionesEnLinea, contains(12));
    final m = Mundo(nivel: nivel12);
    expect(m.minas, isTrue);
    expect(m.medanos, isFalse);
    for (final e in ['rata', 'rataArbol', 'rataMina']) {
      expect(m.iguanas.any((i) => i.especie == e), isTrue, reason: e);
    }
    expect(m.iguanas.where((i) => i.tipo == Tipo.jefe).length, 2);
    expect(m.iguanas.any((i) => i.tipo == Tipo.mono), isTrue);
    expect(m.iguanas.any((i) => i.tipo == Tipo.guacamaya), isTrue);
    expect(m.postes.length, nivel12.canales.length);
    for (final n in niveles) {
      if (n != nivel12) expect(n.minas, isFalse, reason: n.nombre);
    }
  });

  test('las colinas suben el piso y se camina por encima', () {
    final (a, b, h) = nivel12.colinas.first;
    final m = Mundo(nivel: nivel12)
      ..x = a + 40
      ..y = 0;
    expect(m.pisoEn((a + b) / 2), closeTo(-h, .01));
    m.entrada.der = true;
    for (var k = 0; k < 60 * 2; k++) {
      m.actualizar(1 / 60);
      if (m.suelo) expect(m.y, closeTo(m.pisoEn(m.x), 2));
    }
    expect(m.x, greaterThan((a + b) / 2));
  });

  test('se bucea en el pozo dorado, se toca la pepita y se sale de un brinco', () {
    final c = nivel12.canales.first;
    final m = Mundo(nivel: nivel12)
      ..x = c.a + 60
      ..y = 0;
    final p = m.postes.first;
    expect(p.x, greaterThan(c.a));
    expect(p.x, lessThan(c.b));
    m.entrada.abajo = true;
    for (var k = 0; k < 60 * 4 && !p.listo; k++) {
      m.entrada
        ..der = m.x < p.x - 10
        ..izq = m.x > p.x + 10;
      m.actualizar(1 / 60);
    }
    expect(p.listo, isTrue);
    expect(m.listos, 1);
    // Sube y sale.
    m.entrada
      ..abajo = false
      ..arriba = true
      ..izq = false
      ..der = true;
    var salio = false;
    for (var k = 0; k < 60 * 6 && !salio; k++) {
      m.entrada.salto = k.isEven;
      m.actualizar(1 / 60);
      salio = !m.nada && m.x > c.b && m.suelo;
    }
    expect(salio, isTrue);
  });

  test('en la mina va en carrito: avanza solo, el riel roto mata y el derrumbe golpea', () {
    final (a, _) = nivel12.mina!;
    final m = Mundo(nivel: nivel12)
      ..x = a + 10
      ..y = 0;
    m.iguanas.removeWhere((i) => i.especie == 'rataMina');
    m.actualizar(1 / 60);
    expect(m.enVagon, isTrue);
    final x0 = m.x;
    for (var k = 0; k < 30; k++) {
      m.actualizar(1 / 60);
    }
    expect(m.x - x0, greaterThan(100), reason: 'el carrito avanza sin tocar nada');
    // Sin brincar, el primer obstáculo (derrumbe o riel roto) le hace daño o lo mata.
    final vidas = m.vidas, corazones = m.corazones;
    for (var k = 0; k < 60 * 6 && m.muerto < 0 && m.corazones == corazones; k++) {
      m.actualizar(1 / 60);
    }
    expect(m.muerto >= 0 || m.corazones < corazones || m.vidas < vidas, isTrue);
  });

  test('las grúas vienen por la carretera: pegan si no se saltan', () {
    final (a, _) = nivel12.gruas.first;
    final m = Mundo(nivel: nivel12)
      ..x = a + 100
      ..y = 0;
    m.iguanas.removeWhere((i) => i.tipo != Tipo.jefe);
    final corazones = m.corazones;
    var vio = false;
    for (var k = 0; k < 60 * 8 && m.corazones == corazones; k++) {
      m.actualizar(1 / 60);
      vio |= m.gruas.isNotEmpty;
    }
    expect(vio, isTrue);
    expect(m.corazones, lessThan(corazones));
  });

  test('hay que vencer a los dos Ratazos para ganar', () {
    final m = Mundo(nivel: nivel12)
      ..x = nivel12.inicioJefe + 300
      ..enJefe = true;
    final js = m.iguanas.where((i) => i.tipo == Tipo.jefe).toList();
    expect(js, hasLength(2));
    // Uno con poca vida: al caer, el otro sigue y no se gana todavía.
    js.first.vida = 1;
    js.last.vida = 1000000;
    void pelear(Iguana j) {
      for (var k = 0; k < 60 * 40 && j.viva; k++) {
        if (m.vidas < 3) m.vidas = 3;
        m.entrada
          ..luz = true
          ..angulo = atan2(j.y - j.alto * .5 - (m.y - 72), j.x - m.x);
        m.actualizar(1 / 60);
      }
    }

    pelear(js.first);
    expect(js.first.viva, isFalse);
    expect(m.gano, isFalse, reason: 'falta el otro');
    js.last.vida = 1;
    pelear(js.last);
    expect(js.last.viva, isFalse);
    expect(m.gano, isTrue);
  });

  testWidgets('recorrido completo y pelea con los Ratazos sin errores', (tester) async {
    await tester.runAsync(() async {
      final pintor = Pintor();
      await pintor.cargar();
      await pintor.prepararNivel(nivel12);
      var ganadas = 0;
      for (var semilla = 0; semilla < 2; semilla++) {
        final m = Mundo(nivel: nivel12, mascota: semilla.isEven ? 'michu' : 'tsunami');
        var peor = 0, t = 0.0, llego = -1.0, muertes = 0, antesMuerto = false;
        for (var i = 0; i < 60 * 700 && !m.gano; i++) {
          jugarMinas(m, t);
          final antes = DateTime.now();
          m.actualizar(1 / 60);
          t += 1 / 60;
          if (m.muerto >= 0 && !antesMuerto) muertes++;
          antesMuerto = m.muerto >= 0;
          if (m.enJefe && llego < 0) llego = t;
          if (i % 6 == 0) {
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), const Size(1280, 720), m, 1 / 10);
            rec.endRecording().dispose();
          }
          peor = max(peor, DateTime.now().difference(antes).inMilliseconds);
        }
        if (m.gano) ganadas++;
        // ignore: avoid_print
        print('minas $semilla: pepitas=${m.listos} muertes=$muertes llegó al jefe a los ${llego.round()} s, gano=${m.gano} a los ${t.round()} s, x=${m.x.round()} peor cuadro=$peor ms');
        expect(m.listos, m.postes.length, reason: 'semilla $semilla');
        expect(llego, greaterThan(0), reason: 'semilla $semilla');
      }
      expect(ganadas, greaterThan(0), reason: 'los Ratazos deben poder vencerse');
    });
  });
}

final _r = Random(12);

/// Jugador automático del mundo 12: bucea por las pepitas, salta las grúas, los pozos ya
/// hechos, el riel roto y los derrumbes; dispara a la rata más cercana y pelea con los Ratazos.
void jugarMinas(Mundo m, double t) {
  final e = m.entrada;
  if (m.vidas < 3) m.vidas = 3;
  e
    ..abajo = false
    ..arriba = false
    ..escudo = false
    ..izq = false;
  final vivas = m.iguanas.where((a) => a.viva && a.tipo != Tipo.guacamaya && a.tipo != Tipo.mono && (a.x - m.x).abs() < 700).toList()
    ..sort((a, b) => (a.x - m.x).abs().compareTo((b.x - m.x).abs()));
  final a = vivas.firstOrNull;
  e
    ..luz = a != null && _r.nextDouble() < .85
    ..angulo = a == null ? null : atan2(a.y - a.alto * .5 - (m.y - 72), a.x - m.x);
  if (m.enJefe || m.x >= m.nivel.inicioJefe) {
    final j = a != null && a.tipo == Tipo.jefe ? a : null;
    final d = j == null ? 300.0 : j.x - m.x;
    e
      ..der = m.x < m.nivel.inicioJefe + 150 || (j != null && d > 300)
      ..izq = j != null && d < -300
      ..salto = j != null && d.abs() < 260 && j.y > -60 && _r.nextDouble() < .5;
    return;
  }
  if (m.enVagon) {
    final roto = m.huecoEn(m.x + 70) != null || m.huecoEn(m.x + 110) != null;
    final roca = m.nivel.rocasMina.any((r) => r - m.x > 40 && r - m.x < 130);
    e
      ..der = true
      ..salto = roto || roca || (!m.suelo && m.vy < 0);
    return;
  }
  final k = m.postes.indexWhere((p) => !p.listo);
  final poste = k >= 0 && m.postes[k].x < m.x + 700 ? m.postes[k] : null;
  if (m.nada) {
    if (poste != null && m.canalEn(m.x) == m.canalEn(poste.x)) {
      e
        ..abajo = true
        ..der = m.x < poste.x - 10
        ..izq = m.x > poste.x + 10
        ..salto = false;
    } else {
      e
        ..arriba = true
        ..der = true
        ..salto = (t * 60).round().isEven;
    }
    return;
  }
  // Delante: un pozo ya hecho (se salta), una grúa que viene (se salta).
  final pozo = m.huecoEn(m.x + 60) != null && (poste == null || m.huecoEn(m.x + 60) != m.huecoEn(poste.x));
  final grua = m.gruas.any((g) => g.x - m.x > 100 && g.x - m.x < 330);
  e
    ..der = poste == null || m.x < poste.x
    ..salto = (m.suelo && (pozo || grua)) || (!m.suelo && m.vy < 0) || _r.nextDouble() < .01;
}
