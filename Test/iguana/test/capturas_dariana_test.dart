// Genera build/capturas/da*.png: Dariana de cerca, de cuerpo entero y peleando, para revisarla.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pieles.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';
import 'package:iguana/boxeo/rostro.dart';

void main() {
  testWidgets('capturas de Dariana', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      Future<void> guardar(String n, int w, int h, void Function(Canvas) f) async {
        final rec = PictureRecorder();
        f(Canvas(rec));
        final im = await rec.endRecording().toImage(w, h);
        File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      final ella = peleadorDe('dariana');
      final pintor = await PintorBoxeo.crear(ella, ella, miRopa: const Atuendo(3, 0, diseno: 1), suRopa: const Atuendo(25, 3, tatuaje: 1, lugar: 4, vendas: 1));
      final b = pintor.yo, atlas = await (await Pieles.armar([pintor.yo, pintor.rival])).imagen();
      final p = Paint()..shader = ImageShader(atlas, TileMode.clamp, TileMode.clamp, Float64List.fromList([1 / nitidez, 0, 0, 0, 0, 1 / nitidez, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);
      await guardar('da1_rostro', 2100, 760, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 2100, 760), Paint()..color = const Color(0xff39414d));
        for (var k = 0; k < 3; k++) {
          final m = ConstructorMalla();
          b.forma.armar(m, 0, origenCara(0, Gesto.normal), tono(b.p.piel));
          final cam = Camara()
            ..o = const V3(0, 0, -.9)
            ..foco = 2350
            ..cx = 350 + k * 700
            ..cy = 390
            ..lista();
          Escena()
            ..luz = const V3(-.45, .70, -.90).unidad
            ..agregar(m.lista(), [Marco.giro(V3.cero, 3.14159 + [0.0, .65, 1.5][k], .05)], cam)
            ..dibujar(c, p);
        }
      });
      await guardar('da2_cuerpo', 2100, 1000, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 2100, 1000), Paint()..color = const Color(0xff39414d));
        for (var k = 0; k < 3; k++) {
          final q = Postura()
            ..torsion = 0
            ..frente = .06
            ..agacha = .02
            ..manoI = const V3(-.30, .95, .12)
            ..manoD = const V3(.30, .95, .12)
            ..giro = 3.14159 + [0.0, 1.5, 2.5][k];
          final cam = Camara()
            ..o = const V3(0, 1.02, -3.2)
            ..foco = 1480
            ..cx = 350 + k * 700
            ..cy = 520
            ..lista();
          final m = esqueleto(b, q);
          b.estirarHombros(m);
          Escena()
            ..luz = const V3(-.45, .70, -.90).unidad
            ..agregar(b.viva.malla, m, cam, adelanto: adelantos, bultos: bultosDe(b, m, 0), grupos: grupos)
            ..dibujar(c, p);
        }
      });
      await guardar('da5_atras', 2100, 1000, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 2100, 1000), Paint()..color = const Color(0xff39414d));
        for (var k = 0; k < 4; k++) {
          final q = Postura()
            ..torsion = 0
            ..frente = .06
            ..agacha = k == 3 ? .10 : .02
            ..manoI = const V3(-.16, 1.35, .30)
            ..manoD = const V3(.16, 1.35, .30)
            ..giro = [0.0, .7, -1.5, 2.4][k];
          final cam = Camara()
            ..o = const V3(0, 1.15, -3.2)
            ..foco = 2400
            ..cx = 262 + k * 525
            ..cy = 500
            ..lista();
          final m = esqueleto(b, q);
          b.estirarHombros(m);
          Escena()
            ..luz = const V3(-.45, .70, -.90).unidad
            ..agregar(b.viva.malla, m, cam, adelanto: adelantos, bultos: bultosDe(b, m, 0), grupos: grupos)
            ..dibujar(c, p);
        }
      });
      final c = Combate(mio: ella, suyo: ella);
      void corre(double s) {
        for (var t = 0.0; t < s; t += 1 / 60) {
          c.paso(1 / 60);
          c.sucesos
            ..forEach(pintor.suceso)
            ..clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      corre(4);
      c.yo.x = -.47;
      c.rival.x = .47;
      corre(.8);
      await guardar('da3_guardia', 1600, 720, (k) => pintor.pintar(k, const Size(1600, 720), c));
      c.lanzar(c.yo, Golpe.recto);
      corre(Golpe.recto.impacto + .03);
      await guardar('da4_recto', 1600, 720, (k) => pintor.pintar(k, const Size(1600, 720), c));
      // Con dos cabelleras todo tiene que caber en la escena.
      expect(pintor.vertices, b.viva.malla.vertices + pintor.rival.viva.malla.vertices);
      final reloj = Stopwatch()..start();
      for (var i = 0; i < 200; i++) {
        pintor.cuadro(c, 1 / 60);
        pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), c);
      }
      // ignore: avoid_print
      print('cuadro: ${reloj.elapsedMicroseconds / 200000} ms, ${pintor.vertices} vértices');
      atlas.dispose();
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 2)));
}
