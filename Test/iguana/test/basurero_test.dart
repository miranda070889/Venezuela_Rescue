// El basurero (mundo 13): el camión del aseo, las bolsas que se lanzan a la tolva, las iguanas de
// las guayas y el Zamurote. Recorrerlo entero pintando de vez en cuando: sin errores ni atascos.
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/duelo.dart' show misionesEnLinea;
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

/// Un mundo 13 sin enemigos, para probar una cosa a la vez.
Mundo vacio([double x = 1500]) => Mundo(nivel: nivel13)
  ..x = x
  ..y = 0
  ..iguanas.removeWhere((i) => i.tipo != Tipo.jefe);

void correr(Mundo m, double seg, [bool Function()? hasta]) {
  for (var k = 0; k < seg * 60 && !(hasta?.call() ?? false); k++) {
    m.actualizar(1 / 60);
  }
}

void main() {
  test('el mundo 13 es el último, se juega en línea y tiene sus enemigos', () {
    expect(niveles.last, nivel13);
    expect(misionesEnLinea, contains(13));
    final m = Mundo(nivel: nivel13);
    expect(m.basurero, isTrue);
    expect(nivel13.bolsas.length, m.postes.length);
    for (final t in [Tipo.zamuro, Tipo.raton, Tipo.cable]) {
      expect(m.iguanas.any((i) => i.tipo == t), isTrue, reason: '$t');
    }
    expect(m.iguanas.where((i) => i.tipo == Tipo.jefe).length, 1);
    for (final n in niveles) {
      if (n != nivel13) expect(n.basurero, isFalse, reason: n.nombre);
    }
  });

  test('ninguna bolsa nace en un hueco ni dentro de una caja', () {
    final m = vacio();
    for (final b in m.bolsas) {
      expect(m.huecoEn(b.x), isNull, reason: '${b.x}');
      expect(m.plataformas.any((p) => p.solida && b.x > p.x - 30 && b.x < p.x + p.w + 30), isFalse, reason: '${b.x}');
    }
  });

  test('el camión va a velocidad fija, no atropella y al final espera', () {
    final m = vacio();
    m.camion.x = 1000;
    correr(m, 3);
    expect(m.camion.x, closeTo(1000 + veloAseo * 3, 3));
    expect(m.x, 1500);
    expect(m.corazones, m.maxCorazones);
    m.camion.x = m.finCamion - 50;
    correr(m, 3);
    expect(m.camion.x, m.finCamion);
  });

  test('frente a un punto sin limpiar va a la mitad por 5 segundos; si ya está limpio, no', () {
    for (final listo in [false, true]) {
      final m = vacio();
      m.postes.first.listo = listo;
      m.camion.x = 1500 + antesLento - 1;
      correr(m, .1);
      expect(m.camion.v, listo ? veloAseo : veloAseo / 2);
      final x = m.camion.x;
      correr(m, 4.8);
      expect(m.camion.x - x, closeTo(4.8 * (listo ? veloAseo : veloAseo / 2), 4));
      correr(m, .3);
      expect(m.camion.v, veloAseo);
    }
  });

  test('ningún ratón nace en un hueco ni dentro de una caja', () {
    final m = Mundo(nivel: nivel13);
    final ratones = m.iguanas.where((i) => i.tipo == Tipo.raton).toList();
    expect(ratones.length, greaterThan(60));
    for (final i in ratones) {
      expect(m.huecoEn(i.x), isNull, reason: '${i.x}');
      expect(m.plataformas.any((p) => p.solida && i.y > p.y && i.x > p.x - 20 && i.x < p.x + p.w + 20), isFalse, reason: '${i.x}');
    }
  });

  test('se le salta por encima y se puede ir montado en el techo', () {
    final m = vacio(6000);
    m
      ..camion.x = 5990
      ..y = techoAseo - 40;
    correr(m, 1);
    expect((m.enTecho, m.suelo, m.y), (true, true, techoAseo));
    expect(m.x - 6000, closeTo(veloAseo, 45), reason: 'lo lleva el camión');
    // Desde la calle, un salto completo llega al techo.
    final n = vacio(6000);
    n.camion.x = 5990;
    n.entrada.salto = true;
    correr(n, 1.5, () => n.enTecho);
    expect(n.enTecho, isTrue);
  });

  test('la bolsa que cae afuera se vuelve a cargar; la que cae adentro cumple el punto', () {
    final m = vacio();
    final b = m.bolsas.first, p = m.postes.first;
    // Sin camión a la vista: cae en la calle.
    m.camion.x = 300;
    expect(m.accionBolsa, 1);
    m.entrada.agarra = true;
    correr(m, .1);
    expect((b.donde, m.accionBolsa), (DondeBolsa.mano, 2));
    expect(m.trayectoria().cae, isFalse);
    m.entrada.agarra = true;
    correr(m, 2);
    expect((b.donde, p.listo), (DondeBolsa.piso, false));
    // La busca, la carga y espera a que los puntos se pongan verdes.
    m.x = b.x;
    m.entrada.agarra = true;
    correr(m, .1);
    expect(b.donde, DondeBolsa.mano);
    correr(m, 20, () => m.trayectoria().cae);
    m.entrada.agarra = true;
    correr(m, 2);
    expect((b.donde, p.listo), (DondeBolsa.dentro, true), reason: 'lo que prometen los puntos verdes se cumple');
  });

  test('al morir suelta la bolsa en tierra firme, y el camión vuelve a venir', () {
    final m = vacio(3400);
    m
      ..puntoX = 3400
      ..camion.x = 6000
      ..entrada.agarra = true;
    correr(m, .1);
    final b = m.bolsaEnMano!;
    m
      ..x = 4220
      ..y = 5;
    correr(m, 6, () => m.muerto >= 0);
    expect(m.muerto, greaterThanOrEqualTo(0));
    correr(m, 6, () => m.muerto < 0);
    expect(b.donde, DondeBolsa.piso);
    expect(m.huecoEn(b.x), isNull);
    expect(m.camion.x, lessThan(m.x));
  });

  testWidgets('recorrido completo y pelea con el Zamurote sin errores', (tester) async {
    await tester.runAsync(() async {
      final pintor = Pintor();
      await pintor.cargar();
      await pintor.prepararNivel(nivel13);
      var ganadas = 0;
      for (var semilla = 0; semilla < 2; semilla++) {
        final m = Mundo(nivel: nivel13, mascota: semilla.isEven ? 'michu' : 'tsunami');
        final ataques = <String>{};
        var t = 0.0, llego = -1.0, muertes = 0, antesMuerto = false;
        for (var i = 0; i < 60 * 600 && !m.gano; i++) {
          jugarBasurero(m, t);
          m.actualizar(1 / 60);
          t += 1 / 60;
          if (m.muerto >= 0 && !antesMuerto) muertes++;
          antesMuerto = m.muerto >= 0;
          if (m.enJefe) {
            if (llego < 0) llego = t;
            ataques.add(m.jefe!.estado);
          }
          if (i % 20 == 0) {
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), const Size(1280, 720), m, 1 / 10);
            rec.endRecording().dispose();
          }
        }
        if (m.gano) ganadas++;
        // ignore: avoid_print
        print('basurero $semilla: puntos=${m.listos} muertes=$muertes llegó al jefe a los ${llego.round()} s, gano=${m.gano} a los ${t.round()} s, x=${m.x.round()} ataques=$ataques');
        expect(m.listos, m.postes.length, reason: 'semilla $semilla');
        expect(llego, greaterThan(0), reason: 'semilla $semilla');
      }
      expect(ganadas, greaterThan(0), reason: 'el Zamurote debe poder vencerse');
    });
  });
}

final _r = Random(13);

/// Jugador automático del mundo 13: carga las bolsas, espera o alcanza al camión, lanza cuando
/// los puntos se ponen verdes, salta cajas y huecos, dispara al más cercano y vence al Zamurote.
void jugarBasurero(Mundo m, double t) {
  final e = m.entrada;
  if (m.vidas < 3) m.vidas = 3;
  e
    ..abajo = false
    ..arriba = false
    ..escudo = false
    ..izq = false
    ..der = false
    ..salto = !m.suelo && m.vy < 0;
  final a = (m.iguanas.where((a) => a.viva && (a.x - m.x).abs() < 620).toList()..sort((a, b) => (a.x - m.x).abs().compareTo((b.x - m.x).abs()))).firstOrNull;
  e
    ..luz = a != null && _r.nextDouble() < .85
    ..angulo = a == null ? null : atan2(a.y - a.alto * .5 - (m.y - 72), a.x - m.x);
  void ir(double x, [double margen = 10]) {
    e
      ..der = m.x < x - margen
      ..izq = m.x > x + margen;
    final s = e.der ? 1 : e.izq ? -1 : 0;
    if (s == 0 || !m.suelo) return;
    final hueco = m.huecoEn(m.x + s * 60) != null || m.huecoEn(m.x + s * 25) != null;
    final caja = m.plataformas.any((p) => p.solida && p.y < m.y - 4 && p.x < m.x + (s > 0 ? 95 : -20) && p.x + p.w > m.x + (s > 0 ? 20 : -95));
    if (hueco || caja) e.salto = true;
  }

  if (m.enJefe || m.listos == m.postes.length) {
    final j = m.jefe!;
    if (!m.enJefe) return ir(m.nivel.largo);
    if (j.estado == 'embiste') {
      e.abajo = j.reloj <= .1;
    } else if (j.estado == 'picada' || j.estado == 'cae') {
      ir(m.x < (m.nivel.inicioJefe + m.nivel.finArena) / 2 ? m.nivel.finArena - 150 : m.nivel.inicioJefe + 150);
    } else if (m.proyectiles.any((p) => p.tipo == TipoProy.rodante && (p.x - m.x).abs() < 170)) {
      e.salto = true;
    }
    return;
  }
  if (m.bolsaEnMano != null) {
    final cae = m.trayectoria().cae;
    if (cae) {
      e.agarra = true;
      return;
    }
    // Detrás del camión, a la distancia del tiro y mirando hacia él.
    final lugar = m.camion.x - (m.camion.v > 0 ? 415 : 590);
    if (m.x > lugar + 10 && m.camion.v > 0) {
      if (m.dir < 0) e.der = true;
    } else {
      ir(lugar);
      if (!e.izq && !e.der && m.dir < 0) e.der = true;
    }
    return;
  }
  if (m.bolsas.any((b) => b.donde == DondeBolsa.aire)) return;
  final b = (m.bolsas.where((b) => b.donde == DondeBolsa.piso).toList()..sort((a, b) => a.punto != b.punto ? a.punto - b.punto : a.x.compareTo(b.x))).firstOrNull;
  if (b == null) return;
  if (m.bolsaCerca != null) {
    e.agarra = true;
    return;
  }
  ir(b.x, 30);
}
