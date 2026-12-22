// Genera build/capturas/ps_*.png: cómo caminan (adelante, atrás, de lado y girando), con y sin objetos,
// y mide que los pies no resbalen ni se crucen.
import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/animacion.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

const pasos = [('adelante', 1.0, .0), ('atras', -1.0, .0), ('izquierda', .0, -1.0), ('derecha', .0, 1.0), ('diagonal', .7, .7)];

void main() {
  test('los pies se apoyan: no resbalan ni se cruzan', () {
    for (final p in [peleadores[0], peleadores[1], peleadores[4]]) {
      final cuerpo = CuerpoBoxeador(p, 0, const Atuendo(0, 0));
      for (final (n, ade, lado) in pasos) {
        final c = Combate(mio: p, suyo: peleadores[2])..cambiarFase(Fase.pelea, 1, 100);
        c.yo.x = ade < 0 ? .3 : -2.2;
        c.rival.x = ade < 0 ? 1.4 : 2.2;
        final a = Animador(cuerpo);
        var resbala = 0.0, camina = 0.0, cruza = 0;
        ({double x, double y, double z})? antesI, antesD;
        for (var i = 0; i < 90; i++) {
          final x = c.yo.x, z = c.yo.z;
          c.mover(c.yo, ade, lado);
          c.paso(1 / 60);
          a.cuadro(c.yo, c.rival, 1 / 60);
          if (i < 20) continue;
          camina += sqrt(pow(c.yo.x - x, 2) + pow(c.yo.z - z, 2));
          final m = esqueleto(cuerpo, a.q);
          final fi = (x: m[mPieI].o.x, y: a.q.pieI.y, z: m[mPieI].o.z), fd = (x: m[mPieD].o.x, y: a.q.pieD.y, z: m[mPieD].o.z);
          for (final (antes, ya) in [(antesI, fi), (antesD, fd)]) {
            if (antes != null && antes.y < .004 && ya.y < .004) resbala += sqrt(pow(ya.x - antes.x, 2) + pow(ya.z - antes.z, 2));
          }
          antesI = fi;
          antesD = fd;
          // En los ejes del cuerpo, el izquierdo va siempre adelante o a la izquierda del derecho.
          if (a.q.pieI.x > a.q.pieD.x + .02 || a.q.pieI.z < a.q.pieD.z + .04) cruza++;
        }
        // ignore: avoid_print
        print('${p.id} $n: camina ${camina.toStringAsFixed(2)} m, resbala ${resbala.toStringAsFixed(2)}, cruces $cruza');
        expect(resbala, lessThan(max(.12, camina * .35)), reason: '${p.id} $n');
        expect(cruza, 0, reason: '${p.id} $n');
      }
    }
  });

  test('si la patada se corta a medias, el pie de apoyo vuelve a mirar al frente', () {
    final p = peleadores[4], cuerpo = CuerpoBoxeador(p, 0, const Atuendo(0, 0));
    for (final g in [Golpe.circular, Golpe.frontal, Golpe.salto]) {
      final c = Combate(mio: p, suyo: peleadores[1])..cambiarFase(Fase.pelea, 1, 100);
      c.yo.x = -.5;
      c.rival.x = .5;
      final a = Animador(cuerpo);
      a.cuadro(c.yo, c.rival, 1 / 60);
      final antes = esqueleto(cuerpo, a.q)[mPieI].ez;
      expect(c.lanzar(c.yo, g), isTrue);
      while (c.yo.tGolpe < g.impacto * .8) {
        c.paso(1 / 60);
        a.cuadro(c.yo, c.rival, 1 / 60);
      }
      // Se corta: lo tumban, lo empujan o suena la campana.
      c.yo.golpe = null;
      for (var i = 0; i < 30; i++) {
        c.paso(1 / 60);
        a.cuadro(c.yo, c.rival, 1 / 60);
      }
      expect(a.q.pivote, 0, reason: '$g');
      final ya = esqueleto(cuerpo, a.q)[mPieI].ez;
      expect(ya.x * antes.x + ya.y * antes.y + ya.z * antes.z, greaterThan(.95), reason: '$g: el pie de adelante sigue de lado');
    }
  });

  testWidgets('capturas de los pasos', (tester) async {
    await tester.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1], escenario: Escenario.calle);
      const w = 340.0, h = 420.0, cols = 9;
      for (final (n, que) in [('nada', null), ('bate', Arma.bate)]) {
        final rec = PictureRecorder(), k = Canvas(rec);
        for (final (fila, (_, ade, lado)) in pasos.indexed) {
          final c = Combate(mio: peleadores[0], suyo: peleadores[1], objetos: Objetos(3));
          void corre(int cuadros, bool anda) {
            for (var i = 0; i < cuadros; i++) {
              if (anda) c.mover(c.yo, ade, lado);
              c.paso(1 / 60);
              c.sucesos.clear();
              pintor.cuadro(c, 1 / 60);
            }
          }

          for (final o in c.objetos!.lista) {
            o.sitio = Sitio.guardado;
          }
          c.cambiarFase(Fase.pelea, 1, 100);
          c.yo.x = ade < 0 ? .2 : -2;
          c.rival.x = ade < 0 ? 1.2 : 1.6;
          if (que != null) c.yo.lleva = Objeto(900, que)..sitio = Sitio.mano;
          corre(30, false);
          corre(14, true);
          for (var i = 0; i < cols; i++) {
            corre(4, true);
            final cam = pintor.camara..lista();
            final o = cam.o, m = cam.marco, b = c.yo;
            // Encima del jugador, de cerca.
            final d = (b.x - o.x) * m.ex.x + (b.z - o.z) * m.ex.z;
            cam.o = o + m.ex * d + m.ez * .55 - m.ey * .25;
            k
              ..save()
              ..translate(i * w, fila * h);
            pintor.pintar(k, const Size(w, h), c);
            k.restore();
            cam.o = o;
          }
        }
        final im = await rec.endRecording().toImage((w * cols).toInt(), h.toInt() * pasos.length);
        File('build/capturas/ps_$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
