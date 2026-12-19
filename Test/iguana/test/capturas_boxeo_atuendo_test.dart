// Genera build/capturas/ba*.png: lo que se pone el boxeador (guantes, tatuajes, vendas, zapatos y
// medias) y el poder de los golpes especiales, para revisar cómo se ve.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pieles.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas del atuendo', (tester) async {
    await tester.runAsync(() async {
      final letra = File('C:/Windows/Fonts/segoeuib.ttf');
      if (letra.existsSync()) await (FontLoader('Segoe UI')..addFont(letra.readAsBytes().then((b) => b.buffer.asByteData()))).load();
      Directory('build/capturas').createSync(recursive: true);
      Future<void> guardar(String n, int w, int h, void Function(Canvas) f) async {
        final rec = PictureRecorder();
        f(Canvas(rec));
        final im = await rec.endRecording().toImage(w, h);
        File('build/capturas/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      // Todas las figuras de los tatuajes y todos los guantes.
      await guardar('ba0_tatuajes', 1600, 420, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 1600, 420), Paint()..color = const Color(0xffd8a47e));
        for (var i = 1; i < tatuajes.length; i++) {
          c
            ..save()
            ..translate(i * 200 - 100, 210)
            ..scale(92);
          pintarTatuaje(c, i);
          c.restore();
        }
      });
      await guardar('ba0_guantes', 256 * 5, 512, (c) {
        for (var i = 0; i < disenosGuante.length; i++) {
          c
            ..save()
            ..translate(i % 5 * 256, i ~/ 5 * 256);
          pintarGuante(c, Atuendo(0, i, diseno: i));
          c.restore();
        }
      });
      await guardar('ba0_shorts', 2048, 768, (c) {
        for (var i = 13; i < shorts.length; i++) {
          c
            ..save()
            ..translate((i - 13) % 4 * 512, (i - 13) ~/ 4 * 256)
            ..scale(.5);
          pintarShort(c, shorts[i], 'Yovanny');
          c.restore();
        }
      });

      const ropas = [
        Atuendo(13, 0, diseno: 3, tatuaje: 1, lugar: 0, vendas: 15, zapato: 1, colorZapato: 2, medias: 1),
        Atuendo(16, 3, diseno: 4, tatuaje: 2, lugar: 2, vendas: 3, zapato: 2, colorZapato: 1, medias: 4),
        Atuendo(17, 5, diseno: 7, tatuaje: 5, lugar: 5, vendas: 12, zapato: 3, colorZapato: 3, medias: 0),
        Atuendo(19, 7, diseno: 6, tatuaje: 3, lugar: 3, vendas: 0, zapato: 0, colorZapato: 4, medias: 7),
      ];
      // Las fichas, con cada enfoque.
      final fichas = await PintorBoxeo.crear(peleadores[1], peleadores[0], miRopa: ropas[0], suRopa: ropas[1], soloRetrato: true);
      for (final (k, r) in ropas.indexed) {
        await fichas.vestir(0, r);
        await fichas.vestir(1, ropas[(k + 1) % 4]);
        final vistas = <Picture>[];
        for (final e in Enfoque.values) {
          for (var n = 0; n < 2; n++) {
            fichas.enfocar(n, e);
          }
          for (var i = 0; i < 90; i++) {
            fichas.pasarRetratos(1 / 30);
          }
          for (var n = 0; n < 2; n++) {
            final rec = PictureRecorder();
            fichas.retrato(Canvas(rec), const Size(300, 440), n);
            vistas.add(rec.endRecording());
          }
        }
        await guardar('ba1_fichas_$k', 300 * 8, 880, (c) {
          c.drawRect(const Rect.fromLTWH(0, 0, 2400, 880), Paint()..color = const Color(0xff2a3350));
          for (final (i, v) in vistas.indexed) {
            c
              ..save()
              ..translate(i ~/ 2 * 300, i % 2 * 440)
              ..drawPicture(v)
              ..restore();
          }
        });
      }
      fichas.soltar();

      // En la pelea: el atlas, la guardia y el poder de los golpes.
      final pintor = await PintorBoxeo.crear(peleadores[1], peleadores[3], miRopa: ropas[0], suRopa: ropas[2]);
      final atlas = await (await Pieles.armar([pintor.yo, pintor.rival], escala: .5)).imagen();
      await guardar('ba2_atlas', atlas.width, atlas.height, (c) => c.drawImage(atlas, Offset.zero, Paint()));
      atlas.dispose();
      void corre(Combate c, double s) {
        for (var t = 0.0; t < s; t += 1 / 60) {
          c.paso(1 / 60);
          c.sucesos
            ..forEach(pintor.suceso)
            ..clear();
          pintor.cuadro(c, 1 / 60);
        }
      }

      Future<void> foto(String n, Combate c) => guardar(n, 1600, 720, (k) => pintor.pintar(k, const Size(1600, 720), c));
      Combate nuevo([double d = .95]) {
        final c = Combate(mio: peleadores[1], suyo: peleadores[3]);
        corre(c, segundosPresentacion + .4);
        c.yo.x = -d / 2;
        c.rival.x = d / 2;
        corre(c, .8);
        return c;
      }

      await foto('ba3_guardia', nuevo());
      // La guardia baja, y las heridas de los dos.
      for (final baja in [false, true]) {
        final c = nuevo();
        for (final b in [c.yo, c.rival]) {
          c.bloquear(b, true, abajo: baja);
          b.heridas = baja ? 3 : 0;
        }
        corre(c, .5);
        await foto('ba3_bloqueo_${baja ? 'bajo' : 'alto'}', c);
      }
      for (final (i, h) in const [heridaFrente, heridaOjo, 3].indexed) {
        for (var n = 0; n < 2; n++) {
          pintor.heridasDeFicha(n, h);
        }
        final vistas = <Picture>[];
        for (final giro in const [0.0, -1.0, 1.0]) {
          for (var n = 0; n < 2; n++) {
            final rec = PictureRecorder();
            pintor.retrato(Canvas(rec), const Size(400, 400), n, 1, giro);
            vistas.add(rec.endRecording());
          }
        }
        await guardar('ba7_heridas_$i', 2400, 400, (c) {
          c.drawRect(const Rect.fromLTWH(0, 0, 2400, 400), Paint()..color = const Color(0xff2a3350));
          for (final (k, v) in vistas.indexed) {
            c
              ..save()
              ..translate(k * 400, 0)
              ..drawPicture(v)
              ..restore();
          }
        });
      }
      // El volado, paso a paso, del jugador y del rival.
      for (final mio in [true, false]) {
        final c = nuevo(.86), b = mio ? c.yo : c.rival;
        c.lanzar(b, b.suVolado);
        var antes = 0.0;
        for (final (i, t) in const [.15, .28, .36, .41, .46, .56].indexed) {
          corre(c, t - antes);
          antes = t;
          await foto('ba4_volado_${mio ? 'yo' : 'rival'}_$i', c);
        }
      }
      // Cada combo: el último golpe, a medio camino y al llegar.
      for (final k in Combo.values) {
        final c = nuevo(.80);
        for (final (i, g) in k.golpes.indexed) {
          final ultimo = i == k.golpes.length - 1;
          c.lanzar(c.yo, g, cuerpo: k.alCuerpo);
          if (ultimo) {
            expect(c.yo.combo, k);
            corre(c, g.impacto * .72);
            await foto('ba5_${k.name}_a', c);
            corre(c, g.impacto * .28 + .05);
            await foto('ba5_${k.name}_b', c);
          } else {
            corre(c, g.total + .02);
          }
        }
      }
      // Con los ojos del jugador.
      pintor.cambiarVista();
      final c = nuevo(.86);
      c.lanzar(c.yo, c.yo.suVolado);
      corre(c, .37);
      await foto('ba6_ojos_volado', c);
      pintor.soltar();
    });
  }, timeout: const Timeout(Duration(minutes: 5)));
}
