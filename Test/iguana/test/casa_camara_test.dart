// La cámara, estando abajo en los cuartos, se queda adentro: nunca por encima del techo ni del otro lado de una pared, y
// de lo de arriba no se dibuja nada. Subiendo y bajando de las camas, peleando y caminando.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('abajo no se ve el segundo piso', (t) async {
    await t.runAsync(() async {
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], otro: peleadores[4], escenario: Escenario.casa);
      final azar = Random(4), malas = <String>[];
      // Alrededor de cada cama, la sala y la cocina.
      const zonas = [(-4.9, -1.2, 15.2, 18.5), (-.7, 4.7, 19.0, 23.1), (-.7, 3.8, 12.3, 18.2), (-4.9, -1.2, 10.8, 14.6)];
      for (final modo in ['solo', 'pelea', 'ojos']) {
        for (final (x0, x1, z0, z1) in zonas) {
          final c = Combate(mio: peleadores[0], suyo: peleadores[1], mas: [peleadores[4]], casa: true, correr: true, semilla: 5, objetos: Objetos(5))..cambiarFase(Fase.pelea, 1, 90);
          final yo = c.yo, el = c.rival;
          yo
            ..x = (x0 + x1) / 2
            ..z = (z0 + z1) / 2
            ..alto = alturaDePiso((x0 + x1) / 2, (z0 + z1) / 2, 0);
          c.otros[1]
            ..x = 12
            ..z = -4
            ..alto = 0;
          if ((pintor.vista == Vista.ojos) != (modo == 'ojos')) pintor.cambiarVista();
          var a = 0.0, b = 0.0;
          for (var i = 0; i < 1500; i++) {
            // Que no pelee ni se acabe el asalto: solo se mira la cámara.
            c.restante = 80;
            if (i % 45 == 0) {
              a = azar.nextDouble() * 2 * pi;
              b = azar.nextDouble() * 2 * pi;
            }
            if (yo.x < x0 || yo.x > x1 || yo.z < z0 || yo.z > z1) a = atan2((x0 + x1) / 2 - yo.x, (z0 + z1) / 2 - yo.z);
            c.moverHacia(yo, sin(a), cos(a));
            if (modo == 'solo') {
              el
                ..x = 12
                ..z = 0
                ..alto = 0;
            } else {
              if (i == 0 || (V3(el.x, 0, el.z) - V3(yo.x, 0, yo.z)).largo > 2.4) {
                final (x, z) = fueraDeParedes(yo.x + .8 * sin(b), yo.z + .8 * cos(b), yo.alto);
                el
                  ..x = x
                  ..z = z
                  ..alto = sueloCasa(x, z, yo.alto + .6);
              }
              c.moverHacia(el, sin(b) * .5, cos(b) * .5);
            }
            c.paso(1 / 60);
            c.sucesos.clear();
            pintor.cuadro(c, 1 / 60);
            final o = pintor.camara.o;
            if (i > 5 && dentroDeCasa(V3(yo.x, yo.alto + 1, yo.z)) && (o.y > cyTechoG - .02 || !dentroDeCasa(o))) {
              malas.add('$modo $i: jugador (${yo.x.toStringAsFixed(2)}, ${yo.alto.toStringAsFixed(2)}, ${yo.z.toStringAsFixed(2)}) cámara (${o.x.toStringAsFixed(2)}, ${o.y.toStringAsFixed(2)}, ${o.z.toStringAsFixed(2)})');
            }
          }
        }
      }
      // ignore: avoid_print
      print('malas ${malas.length}\n${[for (var i = 0; i < malas.length; i += max(1, malas.length ~/ 12)) malas[i]].join('\n')}');
      expect(malas, isEmpty);
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 2)));
}
