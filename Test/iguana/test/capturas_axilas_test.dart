// Genera build/capturas/bx_*.png: las axilas con los brazos en alto y la barba corta de cerca.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/animacion.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/combate.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/rostro.dart';

Future<Image> _atlas(CuerpoBoxeador b) async {
  final piel = await pintarPiel(b), rec = PictureRecorder();
  Canvas(rec)
    ..drawColor(const Color(0xffffffff), BlendMode.src)
    ..drawImage(piel, const Offset(0, 16), Paint());
  final im = await rec.endRecording().toImage(piel.width, piel.height + 16);
  piel.dispose();
  return im;
}

void main() {
  for (final p in peleadores.where((p) => p.axilas)) {
    testWidgets('axilas de ${p.nombre}', (tester) async {
      await tester.runAsync(() async {
        Directory('build/capturas').createSync(recursive: true);
        final b = CuerpoBoxeador(p, 0, const Atuendo(1, 2)), at = await _atlas(b);
        final pincel = Paint()..shader = ImageShader(at, TileMode.clamp, TileMode.clamp, Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);
        final rec = PictureRecorder(), c = Canvas(rec);
        c.drawRect(const Rect.fromLTWH(0, 0, 2400, 700), Paint()..color = const Color(0xff39414d));
        for (var k = 0; k < 4; k++) {
          // Celebrando, de frente y de lado; en guardia; y la cara.
          final yo = Boxeador(p, 0, 0)..giro = const [3.14159, 2.3, 2.3, 2.75][k], otro = Boxeador(p, 0, 0);
          final a = Animador(b);
          for (var t = 0; t < 90; t++) {
            a.cuadro(yo, otro, 1 / 60, festeja: k < 2);
          }
          b.viva
            ..cara(origenCara(0, a.q.gesto) - origenCara(0, Gesto.normal))
            ..aplicar(a.q.muecas);
          final m = esqueleto(b, a.q);
          b.estirarHombros(m);
          final cab = m[mCabeza].o;
          final cam = Camara()
            ..o = V3(cab.x, cab.y - (k == 3 ? .04 : .18), cab.z - 2.2)
            ..foco = k == 3 ? 5200 : 1500
            ..cx = 300 + k * 600
            ..cy = 350
            ..lista();
          c
            ..save()
            ..clipRect(Rect.fromLTWH(k * 600, 0, 600, 700));
          Escena()
            ..luz = const V3(-.45, .70, -.90).unidad
            ..agregar(b.viva.malla, m, cam, adelanto: adelantos, bultos: bultosDe(b, m, 0), grupos: grupos)
            ..dibujar(c, pincel);
          c.restore();
        }
        final im = await rec.endRecording().toImage(2400, 700);
        File('build/capturas/bx_${p.id}.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        at.dispose();
      });
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test('caben los dos en un cuadro, sean quienes sean', () {
    final n = [for (final p in peleadores) CuerpoBoxeador(p, 0, const Atuendo(1, 2)).viva.malla.vertices];
    printOnFailure('$n');
    // ignore: avoid_print
    print('vértices: $n');
    for (final v in n) {
      expect(v * 2, lessThan(Escena.tope));
    }
  });
}
