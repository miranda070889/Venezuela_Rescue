// Dibuja la portada del Impostor: flutter test herramientas/portada_impostor_test.dart
// Deja build/capturas/portada_impostor.png; después, python herramientas/portadas_inicio.py la pasa a assets.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('portada', (t) async {
    await t.runAsync(() async {
      const ancho = 760.0, alto = 880.0;
      Peleador de(String id) => peleadores.firstWhere((p) => p.id == id);
      final gente = [de('yovanny'), de('dariana'), de('arnaldo'), de('joseluis')], ropas = Atuendo.variosDistintos([const Atuendo(3, 2).deCalle, const Atuendo(24, 6).deCalle, const Atuendo(13, 3).deCalle, const Atuendo(5, 4).deCalle], 3);
      final k = CombateImpostor(mio: gente.first, rivales: gente.sublist(1), semillaPartida: 5), p = await PintorImpostor.crear([for (final (i, g) in gente.indexed) (g, ropas[i])], const ['', '', '', '']);
      k
        ..cambiarFase(Fase.pelea, 1, 80)
        ..sucesos.clear();
      k.gemas[0].enElBolso(0);
      k.gemas[1].enElBolso(2);
      for (final (i, (x, z)) in const [(-.55, 1.9), (.62, 2.0), (.05, 2.7)].indexed) {
        k.gemas[2 + i].enElPiso(x, z, 0);
      }
      void pon(Boxeador b, double x, double z, double giro) => b
        ..x = x
        ..z = z
        ..alto = alturaDePiso(x, z, 0)
        ..giro = giro
        ..vx = 0
        ..vz = 0;
      for (var i = 0; i < 40; i++) {
        pon(k.todos[0], -.50, .55, .35);
        pon(k.todos[1], .30, 3.7, pi - .1);
        pon(k.todos[2], .75, .95, -.45);
        pon(k.todos[3], -.95, 4.2, pi + .2);
        p.cuadro(k, 1 / 60);
      }
      p.camara
        ..o = const V3(.10, 1.62, -1.55)
        ..giro = 0
        ..baja = .27
        ..lado = 0;
      final rec = PictureRecorder();
      p.pintar(Canvas(rec), const Size(ancho, alto), k);
      final im = await rec.endRecording().toImage(ancho.toInt(), alto.toInt());
      Directory('build/capturas').createSync(recursive: true);
      File('build/capturas/portada_impostor.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      p.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
