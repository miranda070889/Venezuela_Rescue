// Dibuja las dos portadas de la entrada: flutter test herramientas/portadas_inicio_test.dart
// Deja build/capturas/portada_*.png; después, python herramientas/portadas_inicio.py las pasa a assets.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

/// La forma de la tarjeta de la entrada.
const ancho = 760.0, alto = 880.0;

void main() {
  testWidgets('portadas', (t) async {
    await t.runAsync(() async {
      await (FontLoader('Segoe UI')..addFont(File('C:/Windows/Fonts/segoeuib.ttf').readAsBytes().then((b) => b.buffer.asByteData()))).load();
      Directory('build/capturas').createSync(recursive: true);
      Peleador de(String id) => peleadores.firstWhere((p) => p.id == id);
      for (final (n, a, b, ra, rb, sitio) in [
        ('boxeo', 'yovanny', 'joseluis', const Atuendo(0, 0), const Atuendo(1, 1), Escenario.estadio),
        ('calle', 'darianny', 'jesusdaniel', const Atuendo(24, 6, tipoGuante: 2, cabezal: 1, colorCabezal: 6), const Atuendo(13, 3, tipoGuante: 3, cabezal: 2, colorCabezal: 2), Escenario.calle),
      ]) {
        final p = await PintorBoxeo.crear(de(a), de(b), miRopa: ra, suRopa: rb, escenario: sitio);
        final c = Combate(mio: de(a), suyo: de(b));
        void corre(double s) {
          for (var t = 0.0; t < s; t += 1 / 60) {
            c.paso(1 / 60);
            c.sucesos.clear();
            p.cuadro(c, 1 / 60);
          }
        }

        corre(segundosPresentacion + .2);
        // Por dónde se mira: en la calle, a lo largo, con el cerro al fondo.
        final g = (sitio == Escenario.estadio ? 0.0 : 240) * pi / 180;
        final lejos = sitio == Escenario.estadio ? .47 : .52;
        c.yo
          ..x = -lejos * cos(g)
          ..z = -lejos * sin(g);
        c.rival
          ..x = lejos * cos(g)
          ..z = lejos * sin(g);
        corre(6);
        // Cada quien en lo suyo, sin que la cámara se mueva: en el ring, uno se tapa la cara y el otro
        // sube el upper; en la calle, ella en guardia y él con el volado encendido.
        final cam = p.camara, donde = cam.o, giro = cam.giro, baja = cam.baja;
        final golpe = sitio == Escenario.estadio ? Golpe.upper : Golpe.voladoDer;
        if (sitio == Escenario.estadio) {
          c.bloquear(c.yo, true);
          corre(.4);
        }
        c.lanzar(c.rival, golpe);
        while (c.rival.tGolpe < golpe.impacto * (sitio == Escenario.estadio ? .99 : .94)) {
          if (sitio == Escenario.estadio) c.bloquear(c.yo, true);
          c.paso(1 / 240);
          c.sucesos.clear();
          p.cuadro(c, 1 / 240);
        }
        cam
          ..o = donde
          ..giro = giro
          ..baja = baja
          ..lado = 0
          ..lista();
        final rec = PictureRecorder(), k = Canvas(rec);
        cam.o = cam.o - cam.marco.ez * .9 + const V3(0, -.38, 0);
        // Un poco más ancha y recortada por la derecha: así la pareja queda en el centro.
        p.pintar(k, const Size(ancho + 36, alto), c);
        final im = await rec.endRecording().toImage(ancho.toInt(), alto.toInt());
        File('build/capturas/portada_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        p.soltar();
      }
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
