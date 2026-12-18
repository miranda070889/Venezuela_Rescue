// Genera build/capturas/bc_*.png: la unión de la cabeza con el cuerpo de cada boxeador, en guardia y
// con la boca abierta, por todos lados. La piel se pinta en el momento (sin assets/boxeo/).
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
  for (final p in peleadores) {
    testWidgets('cuello de ${p.nombre}', (tester) async {
      await tester.runAsync(() async {
        Directory('build/capturas').createSync(recursive: true);
        final b = CuerpoBoxeador(p, 0, const Atuendo(1, 2)), at = await _atlas(b);
        final pincel = Paint()..shader = ImageShader(at, TileMode.clamp, TileMode.clamp, Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);
        final rec = PictureRecorder(), c = Canvas(rec);
        c.drawRect(const Rect.fromLTWH(0, 0, 2400, 1200), Paint()..color = const Color(0xff39414d));
        for (var k = 0; k < 8; k++) {
          // Arriba descansado; abajo, sin aire y con la boca abierta.
          final yo = Boxeador(p, 0, 0)..giro = const [3.14159, 2.3, 1.571, .5][k % 4], otro = Boxeador(p, 0, 0);
          if (k >= 4) {
            yo
              ..energia = 5
              ..cabeza = 20;
          }
          final a = Animador(b);
          for (var t = 0; t < 60; t++) {
            a.cuadro(yo, otro, 1 / 60);
          }
          b.viva
            ..cara(origenCara(0, a.q.gesto) - origenCara(0, Gesto.normal))
            ..aplicar(a.q.muecas);
          final m = esqueleto(b, a.q);
          b.estirarHombros(m);
          final cab = m[mCabeza].o;
          final cam = Camara()
            ..o = V3(cab.x, cab.y - .06, cab.z - 2.2)
            ..foco = 2300
            ..cx = 300 + (k % 4) * 600
            ..cy = 290 + (k ~/ 4) * 600
            ..lista();
          c
            ..save()
            ..clipRect(Rect.fromLTWH((k % 4) * 600, (k ~/ 4) * 600, 600, 600));
          Escena()
            ..luz = const V3(-.45, .70, -.90).unidad
            ..agregar(b.viva.malla, m, cam, adelanto: adelantos, bultos: bultosDe(b, m, 0), grupos: grupos)
            ..dibujar(c, pincel);
          c.restore();
        }
        final im = await rec.endRecording().toImage(2400, 1200);
        File('build/capturas/bc_${p.id}.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
        at.dispose();
      });
    }, timeout: const Timeout(Duration(minutes: 2)));
  }
}
