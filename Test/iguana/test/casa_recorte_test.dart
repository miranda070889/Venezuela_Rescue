// Peleando y caminando por el patio y la placa: a nadie se le borra un pedazo del cuerpo por algo que tiene detrás, y la
// media pared no se atraviesa entre la cámara y el jugador.
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('nada de atrás le borra el cuerpo a nadie', (t) async {
    await t.runAsync(() async {
      const tam = Size(1600, 720);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], otro: peleadores[4], escenario: Escenario.casa);
      final azar = Random(7), falsos = <String, int>{}, ciertos = <String, int>{}, fotos = <String>[];
      var cuadros = 0;
      const zonas = [(-3.8, 2.2, 11.3, 15.7, 1), (-3.8, 3.3, 16.2, 23.0, 2), (-3.8, -2.6, 16.2, 23.0, 2), (-3.8, -2.6, 11.3, 15.7, 1), (-4.8, 4.6, 11.6, 18.2, 0)];
      for (final modo in ['solo', 'pelea', 'cerca']) {
        for (final (x0, x1, z0, z1, piso) in zonas) {
          final c = Combate(mio: peleadores[0], suyo: peleadores[1], mas: [peleadores[4]], casa: true, correr: true, semilla: 5, objetos: Objetos(5))..cambiarFase(Fase.pelea, 1, 90);
          final yo = c.yo, el = c.rival;
          c.otros[1]
            ..x = 12
            ..z = -4
            ..alto = 0;
          var a = 0.0, b = 0.0;
          for (var i = 0; i < 1500; i++) {
            c.restante = 80;
            if (i % 300 == 0) {
              final x = x0 + azar.nextDouble() * (x1 - x0), z = z0 + azar.nextDouble() * (z1 - z0), h = alturaDePiso(x, z, piso);
              final (px, pz) = fueraDeParedes(x, z, h);
              yo
                ..x = px
                ..z = pz
                ..alto = h;
            }
            if (i % 50 == 0) {
              a = azar.nextDouble() * 2 * pi;
              b = azar.nextDouble() * 2 * pi;
            }
            if (yo.x < x0 || yo.x > x1 || yo.z < z0 || yo.z > z1) a = atan2((x0 + x1) / 2 - yo.x, (z0 + z1) / 2 - yo.z);
            final paso = modo == 'cerca' ? .35 : 1.0;
            c.moverHacia(yo, sin(a) * paso, cos(a) * paso);
            if (modo == 'solo') {
              el
                ..x = 12
                ..z = 0
                ..alto = 0;
            } else {
              final d = sqrt(pow(el.x - yo.x, 2) + pow(el.z - yo.z, 2));
              if (i % 300 == 0 || d > 2.4) {
                final (x, z) = fueraDeParedes(yo.x + .8 * sin(b), yo.z + .8 * cos(b), yo.alto);
                el
                  ..x = x
                  ..z = z
                  ..alto = sueloCasa(x, z, yo.alto + .4);
              }
              c.moverHacia(el, sin(b) * .4, cos(b) * .4);
            }
            c.paso(1 / 60);
            c.sucesos.clear();
            pintor.cuadro(c, 1 / 60);
            if (i % 300 < 40 || i % 8 != 0) continue;
            cuadros++;
            final rec = PictureRecorder();
            pintor.pintar(Canvas(rec), tam, c);
            rec.endRecording().dispose();
            for (final (parte, zona, cierto) in pintor.loQueMeTapa(tam)) {
              if (zona.contains('eja') || zona == 'hBaranda' || zona == 'hPorton' || zona == 'hPuertaEsc') continue;
              (cierto ? ciertos : falsos).update('$piso $zona', (n) => n + 1, ifAbsent: () => 1);
              if (fotos.length < 12 && (zona == 'hGrisPlano' || zona == 'hBeige') && azar.nextInt(20) == 0) {
                final o = pintor.camara.o;
                fotos.add('$modo ${cierto ? "delante" : "DETRÁS"} $zona parte $parte: yo (${yo.x.toStringAsFixed(2)}, ${yo.alto.toStringAsFixed(2)}, ${yo.z.toStringAsFixed(2)}) cámara (${o.x.toStringAsFixed(2)}, ${o.y.toStringAsFixed(2)}, ${o.z.toStringAsFixed(2)})');
              }
            }
          }
        }
      }
      // ignore: avoid_print
      print('$cuadros cuadros\nde atrás: $falsos\nde adelante: $ciertos\n${fotos.join('\n')}');
      // De unos veinte mil puntos: alguno suelto sale de un guante que queda más cerca que el tronco. Eran más de cien.
      expect(falsos.values.fold(0, (a, b) => a + b), lessThan(6));
      expect((ciertos['2 hBeige'] ?? 0) + (ciertos['2 hGrisPlano'] ?? 0), lessThan(6), reason: 'la cámara se salió por encima de la media pared');
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 2)));
}
