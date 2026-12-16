// El zoológico La Guaricha (mundo 8): recorrerlo entero y pelear con el Mandril Escurridizo,
// pintando cada pocos cuadros. No debe lanzar errores, ni atascarse, ni volverse lento.
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/mundo.dart';
import 'package:iguana/pintor.dart';

void main() {
  test('el zoológico tiene una jaula por tramo y animales de todas las especies', () {
    final m = Mundo(nivel: nivel8);
    expect(nivel8.zoo, isTrue);
    expect(m.postes.length, nivel8.jaulas.length);
    final especies = {for (final i in m.iguanas) i.tipo};
    expect(especies, containsAll([Tipo.felino, Tipo.caiman, Tipo.guacamaya, Tipo.tortuga, Tipo.jefe]));
    // Los otros mundos no son zoológico.
    for (final n in niveles) {
      if (n != nivel8) expect(n.zoo, isFalse, reason: n.nombre);
    }
  });

  test('cuando el mandril brinca de rama en rama caen ramas que hacen daño', () {
    final m = Mundo(nivel: nivel8)..x = nivel8.inicioJefe - 200;
    for (final p in m.postes) {
      p.listo = true;
    }
    var ramas = 0, golpes = 0;
    for (var i = 0; i < 60 * 30; i++) {
      // Entra a la arena y se queda quieto disparando de vez en cuando: el mandril brinca y caen ramas.
      m.entrada
        ..der = i < 90
        ..luz = i % 90 < 3;
      final antes = m.proyectiles.where((p) => p.tipo == TipoProy.rama).toList();
      final cerca = antes.any((p) => p.espera <= 0 && (p.x - m.x).abs() < 70 && p.y > -260);
      final c = m.corazones;
      m.actualizar(1 / 60);
      ramas += m.proyectiles.where((p) => p.tipo == TipoProy.rama && !antes.contains(p)).length;
      if (cerca && m.corazones < c) golpes++;
      if (m.vidas < 2) m.vidas = 3;
    }
    expect(ramas, greaterThan(3), reason: 'deben caer ramas');
    expect(golpes, greaterThan(0), reason: 'quedarse quieto debajo hace daño');
  });

  test('un jugador que duerme a los animales cierra las ocho jaulas y llega al mandril', () {
    for (var semilla = 0; semilla < 3; semilla++) {
      final r = Random(semilla);
      final m = Mundo(nivel: nivel8);
      var t = 0.0, golpes = 0, dano = 0.0;
      double? meta;
      for (var i = 0; i < 60 * 600 && m.x < nivel8.inicioJefe; i++) {
        final k = m.postes.indexWhere((p) => !p.listo);
        // El animal suelto más cercano; si no hay ninguno cerca, la jaula que falta o seguir.
        final cerca = m.iguanas.where((a) => a.viva && a.tipo != Tipo.jefe && (a.x - m.x).abs() < 650).toList()
          ..sort((a, b) => (a.x - m.x).abs().compareTo((b.x - m.x).abs()));
        final a = cerca.firstOrNull;
        final (tx, ty) = a != null ? (a.x, a.y - a.alto * .5) : k >= 0 && m.postes[k].x < m.x + 700 ? (m.postes[k].x, -150.0) : (m.x + 500, -60.0);
        // En la orilla del agua salta hacia lo siguiente firme (un tronco, un caparazón o la otra
        // orilla) y en el aire se acomoda para caer encima, como haría una persona.
        final borde = m.suelo && m.huecoEn(m.x + 30) != null;
        if (borde) {
          final h = m.huecoEn(m.x + 30)!;
          final firmes = [
            for (final p in nivel8.plataformas)
              if (p.x > m.x + 40 && p.x < h.b) p.x + p.w / 2,
            h.b + 60,
          ]..sort();
          meta = firmes.first;
        }
        if (m.suelo && !borde) meta = null;
        final agua = meta != null;
        final e = m.entrada
          ..luz = r.nextDouble() < .75
          ..salto = r.nextDouble() < .03 || borde || (!m.suelo && m.vy < 0)
          ..der = agua ? m.x < meta - 8 : tx > m.x + (a == null ? 20 : 260)
          ..izq = agua ? m.x > meta + 8 : tx < m.x - (a == null ? 20 : 260)
          ..escudo = false;
        e.angulo = atan2(ty - (m.y - 60), tx - m.x) + (r.nextDouble() - .5) * .2;
        if (m.vidas < 3) {
          m.vidas = 3;
          golpes++;
        }
        final antes = m.corazones;
        m.actualizar(1 / 60);
        if (m.corazones < antes) dano += antes - m.corazones;
        t += 1 / 60;
      }
      final cerradas = m.postes.where((p) => p.listo).length;
      // ignore: avoid_print
      print('jugador $semilla: ${t.toStringAsFixed(0)} s, x=${m.x.toStringAsFixed(0)}, jaulas cerradas=$cerradas, vidas repuestas=$golpes, corazones perdidos=$dano');
      expect(cerradas, nivel8.jaulas.length, reason: 'semilla $semilla');
      expect(m.x, greaterThan(nivel8.inicioJefe));
    }
  });

  testWidgets('recorrido y pelea con el mandril sin errores', (tester) async {
    await tester.runAsync(() async {
      final pintor = Pintor();
      await pintor.cargar();
      await pintor.prepararNivel(nivel8);
      // Recorrido: el jugador avanza disparando y saltando.
      for (var semilla = 0; semilla < 2; semilla++) {
        final r = Random(semilla);
        final m = Mundo(nivel: nivel8, mascota: semilla.isEven ? 'michu' : 'tsunami');
        var peor = 0;
        for (var i = 0; i < 60 * 240 && !m.gano && m.x < nivel8.inicioJefe; i++) {
          final e = m.entrada
            ..luz = r.nextDouble() < .8
            ..izq = r.nextDouble() < .08
            ..der = r.nextDouble() < .7
            ..salto = r.nextDouble() < .04;
          e.angulo = r.nextDouble() < .5 ? null : r.nextDouble() * -pi;
          if (m.vidas < 2) m.vidas = 3;
          final antes = DateTime.now();
          m.actualizar(1 / 60);
          if (i % 4 == 0) {
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), const Size(1280, 720), m, 1 / 15);
            rec.endRecording().dispose();
          }
          peor = max(peor, DateTime.now().difference(antes).inMilliseconds);
        }
        final cerradas = m.postes.where((p) => p.listo).length;
        // ignore: avoid_print
        print('recorrido $semilla: x=${m.x.toStringAsFixed(0)} jaulas cerradas=$cerradas peor cuadro=$peor ms');
      }
      // Pelea: con las jaulas ya cerradas, el mandril debe poder vencerse.
      var ganadas = 0;
      for (var semilla = 0; semilla < 4; semilla++) {
        final r = Random(semilla);
        final m = Mundo(nivel: nivel8)..x = nivel8.inicioJefe - 200;
        for (final p in m.postes) {
          p.listo = true;
        }
        var t = 0.0;
        for (var i = 0; i < 60 * 300 && !m.gano; i++) {
          // Un jugador que apunta al mandril (con algo de puntería imperfecta) y se mueve.
          final j = m.jefe!;
          final e = m.entrada
            ..luz = r.nextDouble() < .7
            ..izq = j.x < m.x - 380 || r.nextDouble() < .15
            ..der = j.x > m.x + 380 || r.nextDouble() < .15
            ..salto = r.nextDouble() < .04
            ..escudo = r.nextDouble() < .01;
          e.angulo = atan2(j.y - j.alto * .5 - (m.y - 60), j.x - m.x) + (r.nextDouble() - .5) * .3;
          if (m.vidas < 2) m.vidas = 3;
          m.actualizar(1 / 60);
          t += 1 / 60;
          if (i % 5 == 0) {
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), const Size(1280, 720), m, 1 / 12);
            rec.endRecording().dispose();
          }
        }
        if (m.gano) ganadas++;
        // ignore: avoid_print
        print('mandril $semilla: gano=${m.gano} en ${t.toStringAsFixed(0)} s, vida=${m.jefe!.vida.toStringAsFixed(0)} estado=${m.jefe!.estado}');
      }
      expect(ganadas, greaterThan(0), reason: 'el mandril debe poder vencerse');
    });
  });
}

final _metaZoo = Expando<double>(), _rZoo = Random(7);

/// Jugador automático del mundo 8: duerme a los animales, cierra las jaulas y pelea con el mandril.
void jugarZoo(Mundo m, double t) {
  final r = _rZoo;
  final e = m.entrada;
  if (m.vidas < 3) m.vidas = 3;
  if (m.enJefe || m.x >= m.nivel.inicioJefe) {
    final j = m.jefe!;
    e
      ..luz = r.nextDouble() < .7
      ..izq = j.x < m.x - 380 || r.nextDouble() < .15
      ..der = j.x > m.x + 380 || m.x < m.nivel.inicioJefe + 120 || r.nextDouble() < .15
      ..salto = r.nextDouble() < .04
      ..abajo = false
      ..escudo = false;
    e.angulo = atan2(j.y - j.alto * .5 - (m.y - 60), j.x - m.x) + (r.nextDouble() - .5) * .3;
    return;
  }
  final k = m.postes.indexWhere((p) => !p.listo);
  final cerca = m.iguanas.where((a) => a.viva && a.tipo != Tipo.jefe && (a.x - m.x).abs() < 650).toList()
    ..sort((a, b) => (a.x - m.x).abs().compareTo((b.x - m.x).abs()));
  final a = cerca.firstOrNull;
  final (tx, ty) = a != null ? (a.x, a.y - a.alto * .5) : k >= 0 && m.postes[k].x < m.x + 700 ? (m.postes[k].x, -150.0) : (m.x + 500, -60.0);
  final borde = m.suelo && m.huecoEn(m.x + 30) != null;
  if (borde) {
    final h = m.huecoEn(m.x + 30)!;
    _metaZoo[m] = ([
      for (final p in m.nivel.plataformas)
        if (p.x > m.x + 40 && p.x < h.b) p.x + p.w / 2,
      h.b + 60,
    ]..sort()).first;
  }
  if (m.suelo && !borde) _metaZoo[m] = null;
  final meta = _metaZoo[m];
  e
    ..luz = r.nextDouble() < .75
    ..salto = r.nextDouble() < .03 || borde || (!m.suelo && m.vy < 0)
    ..der = meta != null ? m.x < meta - 8 : tx > m.x + (a == null ? 20 : 260)
    ..izq = meta != null ? m.x > meta + 8 : tx < m.x - (a == null ? 20 : 260)
    ..abajo = false
    ..escudo = false;
  e.angulo = atan2(ty - (m.y - 60), tx - m.x) + (r.nextDouble() - .5) * .2;
}
