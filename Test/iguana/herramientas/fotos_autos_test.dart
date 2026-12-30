// Los autos (del 0 al 7), vistos de cerca con el dibujante de verdad (herramientas/banco_rally).
// flutter test herramientas/fotos_autos_test.dart        (AUTOS=0,2 para ver solo esos; FRENA=1, frenando; LIGHT=1, en modo light; HORA=.4, otro momento de las luces de la patrulla)
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/rally/escena.dart';
import 'package:iguana/rally/fisica.dart';
import 'package:iguana/rally/motor.dart';
import 'package:iguana/rally/pista.dart';
import 'package:iguana/rally/reglas.dart';

import 'fotos_rally_test.dart' show MotorArchivo;

/// Pone la cámara donde se le diga, mirando al primer auto.
class _Estudio extends MotorArchivo {
  _Estudio(super.s);
  late Auto a;
  double giro = 0, lejos = 6, alto = 1.6, abre = .62, mira = .72, corre = 0;
  @override
  void cuadro(Cuadro c) {
    final g = a.rumbo + giro;
    c.f
      ..[0] = a.x + sin(g) * lejos
      ..[1] = a.y + alto
      ..[2] = a.z - cos(g) * lejos
      ..[3] = a.x + cos(g) * corre
      ..[4] = a.y + mira
      ..[5] = a.z + sin(g) * corre
      ..[6] = abre
      ..[7] = 0
      ..[29] = 0
      ..[40] = 0;
    super.cuadro(c);
  }
}

void main() => testWidgets('autos', (t) async {
  await t.runAsync(() async {
    final fuente = File('C:/Windows/Fonts/arialbd.ttf').readAsBytesSync();
    await (FontLoader('x')..addFont(Future.value(ByteData.sublistView(fuente)))).load();
    Directory('build/rally').createSync(recursive: true);
    final m = _Estudio(File('build/rally/autos.bin').openWrite());
    mensajesDeMallas().forEach(m.poner);
    m
      ..poner(await mensajeDeRecurso(0, 'assets/rally/suelo.webp'))
      ..poner(await mensajeDeRecurso(1, 'assets/rally/plantas.webp'));
    final cuales = Platform.environment['AUTOS']?.split(',').map(int.parse).toList() ?? [for (final c in Color4.values) c.index];
    // (giro alrededor del auto, distancia, altura, apertura)
    final vistas = [(.62, 6.2, 1.55, .62), (pi - .60, 6.2, 1.75, .62), (0.0, 6.0, 1.3, .50), (pi / 2, 7.5, 1.2, .56), (.30, 5.0, 3.6, .72), (pi, 5.45, 2.04, .90), (.66, 6.2, 1.5, .37)];
    final p = Pista(vueltaCompleta);
    for (final k in cuales) {
      final q = Color4.values[k], a = Auto(0, p)..ponerEn(330, 0);
      m
        ..a = a
        ..poner(await mensajeDePlaca(0, 'jose', q.placa, letra: 'x', negra: q.placaNegra));
      m.poner(await mensajeDePintura(0, q.modelo));
      final e = Escena(p, m, [a], [q], light: Platform.environment['LIGHT'] == '1')..hora = double.parse(Platform.environment['HORA'] ?? '0')..olvidar();
      e.prepararPista(330, cuantos: 20);
      for (final (g, l, h, w) in vistas) {
        m
          ..giro = g
          ..lejos = l
          ..alto = h
          ..abre = w
          ..guarda = false;
        // Con DANO=3, chocado por todos lados.
        a.dano.fillRange(0, 4, int.parse(Platform.environment['DANO'] ?? '0'));
        a.volante = g < 1 ? -.5 : 0;
        a.frenando = Platform.environment['FRENA'] == '1';
        e
          ..recordar()
          ..pintar(1, pasoFisica);
        m.guarda = true;
        e.pintar(1, pasoFisica);
      }
    }
    // La portada: los cuatro en carrera, vistos de frente.
    final desde = double.tryParse(Platform.environment['PORTADA'] ?? '');
    if (desde != null) {
      final autos = [for (var i = 0; i < 4; i++) Auto(i, p)], ch = [for (final a in autos) Chofer(a, 1, a.id)];
      for (final (i, a) in autos.indexed) {
        a.ponerEn(desde - const [0.0, 6.5, 11.0, 18.0][i], const [-1.2, 2.4, -2.6, 1.0][i]);
        a
          ..vx = 17 * sin(a.rumbo)
          ..vz = -17 * cos(a.rumbo)
          ..avance = a.s;
        final q = Color4.values[i];
        m
          ..poner(await mensajeDePlaca(i, const ['jose', 'Yovanny', 'Dariana', 'Arnaldo'][i], q.valor, letra: 'x'))
          ..poner(await mensajeDePintura(i, q.modelo));
      }
      m
        ..a = autos[0]
        ..guarda = false;
      final e = Escena(p, m, autos, Color4.values.take(4).toList())..olvidar();
      e.prepararPista(desde, cuantos: 20);
      for (var k = 0; k < 83; k++) {
        e.recordar();
        for (final (i, a) in autos.indexed) {
          ch[i].pensar(autos);
          a.paso(ch[i].mandos);
          a.sucesos.clear();
        }
        e.prepararPista(autos[0].s, cuantos: 3);
        // Ya con su polvo, se acomodan para que se vean los cuatro.
        final s = autos[0].s;
        for (final (h, (g, l, y, w, c, lados)) in const [
          (.45, 7.4, 1.45, .74, -.7, [-2.3, -1.6, -.1, 2.5]),
          (.52, 7.0, 1.80, .78, -.5, [-2.4, -1.9, -.6, 1.6]),
          (.38, 7.0, 1.30, .80, -.9, [-2.4, -1.0, .8, 2.8]),
        ].indexed) {
          m
            ..giro = g
            ..lejos = l
            ..alto = y
            ..abre = w
            ..corre = c
            ..guarda = k == 80 + h;
          if (m.guarda) {
            for (final (i, a) in autos.indexed) {
              a.ponerEn(s - const [0.0, 5.6, 10.4, 15.6][i], lados[i]);
              a.volante = const [.4, -.3, .5, .2][i];
            }
            e.recordar();
          }
          if (h == 0 || m.guarda) e.pintar(1, pasoFisica);
        }
      }
    }
    await m.s.close();
  });
}, timeout: const Timeout(Duration(minutes: 3)));
