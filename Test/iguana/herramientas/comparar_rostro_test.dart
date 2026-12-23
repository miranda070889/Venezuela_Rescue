// Dibuja la cabeza de un boxeador recién pintada (sin hornear) para compararla con sus fotos:
//   ROSTRO=joseluis flutter test herramientas/comparar_rostro_test.dart
// Escribe build/rostro/<id>_vistas.png (todos los ángulos y gestos). Si existe build/rostro/<id>.json
// (puntos a medir y cámaras, calculados aparte con las fotos), también los puntos en 3D y la cabeza vista
// desde cada cámara. Las fotos nunca van en el proyecto.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';
import 'package:iguana/boxeo/rostro.dart';

void main() {
  testWidgets('comparar rostro', (t) async {
    await t.runAsync(() async {
      final id = Platform.environment['ROSTRO'] ?? 'joseluis';
      Directory('build/rostro').createSync(recursive: true);
      Future<Image> dibujo(int w, int h, void Function(Canvas) f) async {
        final rec = PictureRecorder();
        f(Canvas(rec));
        return rec.endRecording().toImage(w, h);
      }

      Future<void> guardar(String n, int w, int h, void Function(Canvas) f) async {
        final im = await dibujo(w, h, f);
        File('build/rostro/$n.png').writeAsBytesSync((await im.toByteData(format: ImageByteFormat.png))!.buffer.asUint8List());
        im.dispose();
      }

      final b = CuerpoBoxeador(peleadorDe(id), 0, const Atuendo(0, 0)), piel = await pintarPiel(b);
      final atlas = await dibujo(piel.width, piel.height + 16, (c) {
        c
          ..drawRect(Rect.fromLTWH(0, 0, piel.width.toDouble(), 16), Paint()..color = const Color(0xffffffff))
          ..drawImage(piel, const Offset(0, 16), Paint());
      });
      final p = Paint()..shader = ImageShader(atlas, TileMode.clamp, TileMode.clamp, Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]), filterQuality: FilterQuality.medium);
      void cabeza(Canvas c, Camara cam, Marco donde, [Gesto g = Gesto.normal, Map<Mueca, double> w = const {}]) {
        final m = ConstructorMalla();
        b.forma.armar(m, 0, origenCara(0, Gesto.normal), tono(b.p.piel), oreja: 1);
        final v = m.viva(totalMuecas, 0, anchoCara)
          ..cara(origenCara(0, g) - origenCara(0, Gesto.normal))
          ..aplicar([for (final x in Mueca.values) w[x] ?? 0, 0, 0, 0]);
        cam.lista();
        Escena()
          ..luz = const V3(-.35, .70, -.80).unidad
          ..agregar(v.malla, [donde, donde], cam, adelanto: const [.02, .032])
          ..dibujar(c, p);
      }

      const vistas = [
        (0.0, Gesto.normal, <Mueca, double>{}), (.6, Gesto.normal, <Mueca, double>{}), (1.5, Gesto.normal, <Mueca, double>{}), (-1.5, Gesto.normal, <Mueca, double>{}), //
        (0.0, Gesto.parpadeo, <Mueca, double>{}), (.4, Gesto.cansado, {Mueca.boca: .75, Mueca.dolor: .2}), (-.3, Gesto.dolor, {Mueca.boca: .6, Mueca.dolor: 1.0, Mueca.hundeD: 1.0}), (3.14, Gesto.normal, <Mueca, double>{}),
      ];
      await guardar('${id}_vistas', 2000, 1100, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 2000, 1100), Paint()..color = const Color(0xff39414d));
        for (final (i, (giro, g, w)) in vistas.indexed) {
          cabeza(c, Camara()
            ..o = const V3(0, 0, -1.4)
            ..foco = 2700
            ..cx = 250 + i % 4 * 500
            ..cy = 270 + i ~/ 4 * 550, Marco.giro(V3.cero, pi + giro), g, w);
        }
      });

      // La cara sola, grande.
      await guardar('${id}_cerca', 2000, 1000, (c) {
        c.drawRect(const Rect.fromLTWH(0, 0, 2000, 1000), Paint()..color = const Color(0xff39414d));
        for (final (i, giro) in const [.0, .75].indexed) {
          cabeza(c, Camara()
            ..o = const V3(0, 0, -.8)
            ..foco = 2700
            ..cx = 500 + i * 1000
            ..cy = 430, Marco.giro(V3.cero, pi + giro));
        }
      });

      final datos = File('build/rostro/$id.json');
      if (!datos.existsSync()) return;
      final j = jsonDecode(datos.readAsStringSync()) as Map<String, dynamic>;
      double n(Object? v) => (v! as num).toDouble();
      final f = b.forma, r = f.r;
      File('build/rostro/${id}_puntos.json').writeAsStringSync(jsonEncode({
        for (final MapEntry(:key, :value) in (j['puntos'] as Map<String, dynamic>).entries)
          key: () {
            final [x, y] = [for (final v in value as List) n(v)];
            final yy = y * r.alto, q = f.punto(asin((x * r.ancho / f.w(yy)).clamp(-1.0, 1.0)), yy);
            return [q.x, q.y, q.z];
          }(),
      }));
      // Puntos marcados en una foto: a qué ángulo (grados) y altura de la cabeza caen.
      final salen = <String, Object>{};
      for (final MapEntry(:key, :value) in ((j['rayos'] ?? <String, dynamic>{}) as Map<String, dynamic>).entries) {
        final v = [for (final k in (j['camaras'] as Map)[key] as List) n(k)];
        V3 eje(int i) => V3(v[i], v[i + 1], v[i + 2]);
        final mm = Marco(eje(0), eje(3), eje(6), eje(9)), cam = Camara()
          ..foco = v[12]
          ..cx = 600
          ..cy = 800
          ..lista();
        salen[key] = [
          for (final q in value as List)
            () {
              final [px, py] = [for (final k in q as List) n(k)];
              var mejor = 1e9, ga = .0, gy = .0;
              for (var g = -180.0; g < 180; g += 1) {
                for (var y = -.115; y < .115; y += .001) {
                  final a = g * pi / 180, p3 = mm.punto(f.punto(a, y * r.alto));
                  if (mm.vector(f.normal(a, y * r.alto)).punto(p3) > 0) continue;
                  final (sx, sy, _) = cam.ver(p3)!;
                  final d = (sx - px) * (sx - px) + (sy - py) * (sy - py);
                  if (d < mejor) (mejor, ga, gy) = (d, g, y);
                }
              }
              return [px, py, ga, gy, sqrt(mejor)];
            }(),
        ];
      }
      File('build/rostro/${id}_rayos.json').writeAsStringSync(jsonEncode(salen));
      for (final MapEntry(:key, :value) in ((j['camaras'] ?? <String, dynamic>{}) as Map<String, dynamic>).entries) {
        final v = [for (final k in value as List) n(k)];
        V3 eje(int i) => V3(v[i], v[i + 1], v[i + 2]);
        await guardar('${id}_$key', 1200, 1600, (c) {
          cabeza(c, Camara()
            ..foco = v[12]
            ..cx = 600
            ..cy = 800, Marco(eje(0), eje(3), eje(6), eje(9)));
        });
      }
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
