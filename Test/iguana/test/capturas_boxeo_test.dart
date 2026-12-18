// Genera build/capturas/b*.png: el boxeo, para revisar cómo se ve.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show FontLoader;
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
  testWidgets('capturas del boxeo', (tester) async {
    await tester.runAsync(() async {
      final letra = File('C:/Windows/Fonts/segoeuib.ttf');
      if (letra.existsSync()) {
        final f = FontLoader('Segoe UI')..addFont(letra.readAsBytes().then((b) => b.buffer.asByteData()));
        await f.load();
      }
      Directory('build/capturas').createSync(recursive: true);
      Future<void> guardar(String n, int w, int h, void Function(Canvas) f) async {
        final rec = PictureRecorder();
        f(Canvas(rec));
        final im = await rec.endRecording().toImage(w, h);
        File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      final pintor = await PintorBoxeo.crear(peleadores[0], peleadores[1]);
      // Las dos cabezas, de frente, tres cuartos y perfil.
      final dos = [pintor.yo, pintor.rival];
      final atlas = await (await Pieles.armar(dos)).imagen();
      await guardar('b0_atlas', atlas.width, atlas.height, (c) => c.drawImage(atlas, Offset.zero, Paint()));
      final p = Paint()..shader = ImageShader(atlas, TileMode.clamp, TileMode.clamp, Float64List.fromList([1 / nitidez, 0, 0, 0, 0, 1 / nitidez, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);
      await guardar('b1_rostros', 1500, 1000, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 1500, 1000), Paint()..color = const Color(0xff39414d));
        for (var f = 0; f < 2; f++) {
          for (var k = 0; k < 3; k++) {
            final e = Escena(), cam = Camara()
              ..o = const V3(0, 0, -.9)
              ..foco = 1500
              ..cx = 250 + k * 500
              ..cy = 270 + f * 500;
            final m = ConstructorMalla();
            dos[f].forma.armar(m, 0, origenCara(f, [Gesto.normal, Gesto.esfuerzo, Gesto.normal][k]), tono(dos[f].p.piel));
            cam.lista();
            e
              ..agregar(m.lista(), [Marco.giro(V3.cero, 3.14159 + [0.0, .6, 1.5][k])], cam)
              ..dibujar(c, p);
          }
        }
      });

      // Las expresiones: cada gesto con su mueca, y golpeado.
      await guardar('b1_gestos', 2000, 1000, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 2000, 1000), Paint()..color = const Color(0xff39414d));
        const casos = [
          (Gesto.normal, {Mueca.boca: .1}, 0.0),
          (Gesto.cansado, {Mueca.boca: .75, Mueca.dolor: .2}, .4),
          (Gesto.dolor, {Mueca.boca: .6, Mueca.dolor: 1.0, Mueca.hundeD: 1.0}, 0.0),
          (Gesto.ido, {Mueca.boca: .5, Mueca.hinchaD: 1.0, Mueca.hinchaBoca: 1.0}, -.4),
        ];
        for (var f = 0; f < 2; f++) {
          for (var k = 0; k < 4; k++) {
            final (g, w, giro) = casos[k];
            final e = Escena(), cam = Camara()
              ..o = const V3(0, 0, -.9)
              ..foco = 1500
              ..cx = 250 + k * 500
              ..cy = 270 + f * 500;
            final m = ConstructorMalla();
            dos[f].forma.armar(m, 0, origenCara(f, Gesto.normal), tono(dos[f].p.piel));
            final v = m.viva(totalMuecas, 0, anchoCara)
              ..cara(origenCara(f, g) - origenCara(f, Gesto.normal))
              ..aplicar([for (final x in Mueca.values) w[x] ?? 0, 0, 0, 0]);
            cam.lista();
            e
              ..agregar(v.malla, [Marco.giro(V3.cero, 3.14159 + giro)], cam)
              ..dibujar(c, p);
          }
        }
      });

      // Los cuerpos con los brazos arriba: abdomen, pecho y contextura.
      // Todos los shorts.
      await guardar('b1_shorts', 2048, 1792, (c) {
        for (final (i, s) in shorts.indexed) {
          c
            ..save()
            ..translate(i % 4 * 512, i ~/ 4 * 448)
            ..scale(.5);
          pintarShort(c, s, i.isEven ? 'José Luis' : 'Yovanny');
          c.restore();
        }
      });
      await guardar('b1_cuerpos', 2000, 900, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 2000, 900), Paint()..color = const Color(0xff39414d));
        for (var k = 0; k < 4; k++) {
          final b = dos[k ~/ 2], s = b.s;
          final q = Postura()
            ..torsion = 0
            ..frente = 0
            ..cabezaBaja = 0
            ..manoI = V3(-.42 * s, 1.62 * s, .15)
            ..manoD = V3(.42 * s, 1.62 * s, .15)
            ..codoI = const V3(-1, -.3, 0)
            ..codoD = const V3(1, -.3, 0)
            ..giro = 3.14159 + (k.isOdd ? .8 : 0);
          final cam = Camara()
            ..o = V3(0, 1.30 * s, -2.2)
            ..foco = 1750
            ..cx = 250 + k * 500
            ..cy = 420
            ..lista();
          final m = esqueleto(b, q);
          Escena()
            ..luz = const V3(-.45, .70, -.90).unidad
            ..agregar((b..estirarHombros(m)).viva.malla, m, cam, adelanto: adelantos, bultos: bultosDe(b, m, 0), grupos: grupos)
            ..dibujar(c, p);
        }
      });

      void corre(Combate c, double s, [void Function()? f]) {
        for (var t = 0.0; t < s; t += 1 / 60) {
          f?.call();
          c.paso(1 / 60);
          c.sucesos
            ..forEach(pintor.suceso)
            ..clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      const w = 1600, h = 720;
      Future<void> foto(String n, Combate c) => guardar(n, w, h, (k) => pintor.pintar(k, const Size(1600, 720), c));
      Combate nuevo([double d = .95]) {
        final c = Combate(mio: peleadores[0], suyo: peleadores[1]);
        corre(c, segundosPresentacion + .4);
        c.yo.x = -d / 2;
        c.rival.x = d / 2;
        corre(c, .8);
        return c;
      }

      await foto('b2_guardia', nuevo());
      for (final g in Golpe.values) {
        final c = nuevo(g == Golpe.upper || g.gancho ? .76 : .92);
        c.lanzar(c.yo, g);
        corre(c, g.impacto * .62);
        await foto('b3_${g.name}_a', c);
        corre(c, g.impacto * .42);
        await foto('b3_${g.name}_b', c);
      }
      // El abrazo del que está agotado.
      for (final mio in [true, false]) {
        final c = nuevo(1.1), b = mio ? c.yo : c.rival;
        b.energia = 0;
        corre(c, .1);
        c.lanzar(b, Golpe.recto);
        var antes = 0.0;
        for (final (i, t) in const [.22, .70, 1.2].indexed) {
          corre(c, t - antes);
          antes = t;
          await foto('bh_${mio ? 'yo' : 'rival'}_$i', c);
        }
      }
      // El volado, paso a paso: cada uno con su mano.
      for (final mio in [true, false]) {
        final c = nuevo(.86), b = mio ? c.yo : c.rival;
        c.lanzar(b, b.suVolado);
        var antes = 0.0;
        for (final (i, t) in const [.22, .34, .42, .52, .70, .85].indexed) {
          corre(c, t - antes);
          antes = t;
          await foto('bv_${mio ? 'der' : 'izq'}_$i', c);
        }
      }
      var c = nuevo();
      c.bloquear(c.rival, true);
      corre(c, .3);
      c.lanzar(c.yo, Golpe.jab);
      corre(c, .2);
      await foto('b4_bloqueo', c);
      for (final e in Esquiva.values) {
        c = nuevo();
        c.esquivar(c.rival, e);
        corre(c, .25);
        await foto('b5_${e.name}', c);
      }
      c = nuevo();
      // Al cuerpo, y castigado y sin aire.
      c = nuevo(.76);
      c.lanzar(c.yo, Golpe.ganchoIzq, cuerpo: true);
      corre(c, Golpe.ganchoIzq.impacto + .06);
      await foto('b5_cuerpo', c);
      c = nuevo();
      for (final b in [c.yo, c.rival]) {
        b
          ..energia = 8
          ..fondo = 20
          ..cabeza = 25;
        b.marcas.setAll(0, const [.9, .4, .8, .9, .8, .8]);
      }
      corre(c, .5);
      await foto('b5_castigado', c);
      c = nuevo();
      c.derribar(c.rival);
      corre(c, .45);
      await foto('b6_cae', c);
      corre(c, 1.2);
      await foto('b7_lona', c);
      pintor.cambiarVista();
      c = nuevo();
      await foto('b8_ojos', c);
      c.lanzar(c.yo, Golpe.recto);
      corre(c, .25);
      await foto('b9_ojos_recto', c);
      c = nuevo();
      c.lanzar(c.rival, Golpe.ganchoIzq);
      corre(c, .25);
      await foto('b9_ojos_gancho', c);
      pintor.cambiarVista();

      // Cuánto cuesta un cuadro.
      c = nuevo();
      final reloj = Stopwatch()..start();
      for (var i = 0; i < 200; i++) {
        pintor.cuadro(c, 1 / 60);
        pintor.pintar(Canvas(PictureRecorder()), const Size(1600, 720), c);
      }
      // ignore: avoid_print
      print('cuadro: ${reloj.elapsedMicroseconds / 200 / 1000} ms, ${pintor.vertices} vértices');
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 4)));
}
