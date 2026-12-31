// Agrega el BMW a la portada del Rally sin tocar lo demás: repite la misma toma con él y sin él (portada_bmw.py pega la diferencia).
// TOMA=1 BMW="-1.1:0.5:.3" flutter test herramientas/portada_bmw_test.dart   (adelante:lado:volante; varios sitios, con comas)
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

class _Estudio extends MotorArchivo {
  _Estudio(super.s);
  late Auto a;
  double giro = 0, lejos = 6, alto = 1.6, abre = .62, corre = 0;
  @override
  void cuadro(Cuadro c) {
    final g = a.rumbo + giro;
    c.f
      ..[0] = a.x + sin(g) * lejos
      ..[1] = a.y + alto
      ..[2] = a.z - cos(g) * lejos
      ..[3] = a.x + cos(g) * corre
      ..[4] = a.y + .72
      ..[5] = a.z + sin(g) * corre
      ..[6] = abre
      ..[7] = 0
      ..[29] = 0
      ..[40] = 0
      ..[42] = 0;
    super.cuadro(c);
  }
}

void main() => testWidgets('portada', (t) async {
  await t.runAsync(() async {
    final fuente = File('C:/Windows/Fonts/arialbd.ttf').readAsBytesSync();
    await (FontLoader('x')..addFont(Future.value(ByteData.sublistView(fuente)))).load();
    Directory('build/rally').createSync(recursive: true);
    final m = _Estudio(File('build/rally/portada.bin').openWrite());
    mensajesDeMallas().forEach(m.poner);
    m
      ..poner(await mensajeDeRecurso(0, 'assets/rally/suelo.webp'))
      ..poner(await mensajeDeRecurso(1, 'assets/rally/plantas.webp'));
    final p = Pista(vueltaCompleta), autos = [for (var i = 0; i < 4; i++) Auto(i, p)], ch = [for (final a in autos) Chofer(a, 1, a.id)];
    final desde = double.parse(Platform.environment['PORTADA'] ?? '900');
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
    m.a = autos[0];
    final colores = Color4.values.take(4).toList(), e = Escena(p, m, autos, colores)..olvidar();
    e.prepararPista(desde, cuantos: 20);
    // Las tres tomas de fotos_autos_test.dart: la de la portada es una de ellas.
    const tomas = [
      (.45, 7.4, 1.45, .74, -.7, [-2.3, -1.6, -.1, 2.5]),
      (.52, 7.0, 1.80, .78, -.5, [-2.4, -1.9, -.6, 1.6]),
      (.38, 7.0, 1.30, .80, -.9, [-2.4, -1.0, .8, 2.8]),
    ];
    final cual = int.parse(Platform.environment['TOMA'] ?? '-1');
    for (var k = 0; k < 83; k++) {
      e.recordar();
      for (final (i, a) in autos.indexed) {
        ch[i].pensar(autos);
        a.paso(ch[i].mandos);
        a.sucesos.clear();
      }
      e.prepararPista(autos[0].s, cuantos: 3);
      final s = autos[0].s;
      for (final (h, (g, l, y, w, c, lados)) in tomas.indexed) {
        m
          ..giro = g
          ..lejos = l
          ..alto = y
          ..abre = w
          ..corre = c
          ..guarda = k == 80 + h && (cual < 0 || cual == h);
        final esta = k == 80 + h;
        if (esta) {
          for (final (i, a) in autos.indexed) {
            a.ponerEn(s - const [0.0, 5.6, 10.4, 15.6][i], lados[i]);
            a.volante = const [.4, -.3, .5, .2][i];
          }
          e.recordar();
        }
        if (h == 0 || esta) e.pintar(1, pasoFisica);
        if (!esta || cual != h) continue;
        // El mismo instante sin el cuarto auto, y con el BMW en su puesto en cada sitio que se quiera probar.
        colores[3] = Color4.bmw;
        m
          ..poner(await mensajeDePlaca(3, 'jose', Color4.bmw.placa, letra: 'x', negra: Color4.bmw.placaNegra))
          ..poner(await mensajeDePintura(3, Color4.bmw.modelo));
        final b = autos[3];
        b.ponerEn(60, 0);
        // HORA=.072, destella la luz roja; .432, la azul.
        e
          ..hora = double.parse(Platform.environment['HORA'] ?? '.072')
          ..recordar()
          ..pintar(1, 0)
          ..pintar(1, 0);
        for (final sitio in (Platform.environment['BMW'] ?? '4:2:0').split(',')) {
          final [ad, la, vo] = [for (final x in sitio.split(':')) double.parse(x)];
          b
            ..ponerEn(s + ad, la)
            ..volante = vo;
          e
            ..recordar()
            ..pintar(1, 0);
        }
        await m.s.close();
        return;
      }
    }
    await m.s.close();
  });
}, timeout: const Timeout(Duration(minutes: 2)));
