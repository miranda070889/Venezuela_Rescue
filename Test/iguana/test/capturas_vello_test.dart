// Genera build/capturas/ve_piernas.png: el vello de las piernas de José Luis y Yovanny, de cerca y en la pelea; y le_morado.png, el morado de
// una lesión.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/pintor_boxeo.dart';

void main() {
  testWidgets('capturas del vello', (t) async {
    await t.runAsync(() async {
      Directory('build/capturas').createSync(recursive: true);
      final a = peleadores.firstWhere((p) => p.id == 'joseluis'), b = peleadores.firstWhere((p) => p.id == 'yovanny');
      final rec = PictureRecorder(), c = Canvas(rec)..drawRect(const Rect.fromLTWH(0, 0, 2000, 2000), Paint()..color = const Color(0xff2a3350));
      final rec2 = PictureRecorder(), k2 = Canvas(rec2)..drawRect(const Rect.fromLTWH(0, 0, 2000, 1100), Paint()..color = const Color(0xff2a3350));
      final fichas = await PintorBoxeo.crear(a, b, miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), soloRetrato: true);
      var x = 0.0;
      for (final e in const [Enfoque.cuerpo, Enfoque.piernas, Enfoque.piernaIzq, Enfoque.piernaDer]) {
        for (var n = 0; n < 2; n++) {
          fichas.enfocar(n, e);
        }
        for (var i = 0; i < 90; i++) {
          fichas.pasarRetratos(1 / 30);
        }
        for (var n = 0; n < 2; n++) {
          c
            ..save()
            ..translate(x, n * 550);
          fichas.retrato(c, const Size(500, 550), n);
          c.restore();
        }
        x += 500;
      }
      // Lo mismo con la pierna y con el brazo lastimados.
      x = 0;
      for (final (l, e) in const [(Lesion.pierna, Enfoque.piernas), (Lesion.pierna, Enfoque.piernaIzq), (Lesion.brazo, Enfoque.cuerpo), (Lesion.brazo, Enfoque.brazoDer)]) {
        for (var n = 0; n < 2; n++) {
          fichas
            ..enfocar(n, e)
            ..lesionDeFicha(n, l);
        }
        for (var i = 0; i < 90; i++) {
          fichas.pasarRetratos(1 / 30);
        }
        for (var n = 0; n < 2; n++) {
          k2
            ..save()
            ..translate(x, n * 550);
          fichas.retrato(k2, const Size(500, 550), n);
          k2.restore();
        }
        x += 500;
      }
      fichas.soltar();
      final im2 = await rec2.endRecording().toImage(2000, 1100);
      File('build/capturas/le_morado.png').writeAsBytesSync((await im2.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
      final pintor = await PintorBoxeo.crear(a, b, miRopa: const Atuendo(4, 2), suRopa: const Atuendo(7, 3), escenario: Escenario.calle);
      final k = Combate(mio: a, suyo: b, correr: true, patadas: true)..cambiarFase(Fase.pelea, 1, 80);
      void corre(int n) {
        for (var i = 0; i < n; i++) {
          k.paso(1 / 60);
          k.sucesos.clear();
          pintor.cuadro(k, 1 / 60);
        }
      }

      void foto(double x) {
        c
          ..save()
          ..translate(x, 1100)
          ..clipRect(const Rect.fromLTWH(0, 0, 1000, 450));
        pintor.pintar(c, const Size(1000, 450), k);
        c.restore();
      }

      corre(60);
      foto(0);
      k.lanzar(k.yo, Golpe.circular);
      corre(20);
      foto(1000);
      final im = await rec.endRecording().toImage(2000, 1550);
      File('build/capturas/ve_piernas.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
