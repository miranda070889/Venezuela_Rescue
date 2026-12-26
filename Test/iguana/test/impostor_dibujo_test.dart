// El dibujo rápido del Impostor da lo mismo que el de siempre: la casa, lo que tapa a cada quien, y los cuerpos ligeros.
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iguana/boxeo/atuendo.dart';
import 'package:iguana/boxeo/calle.dart';
import 'package:iguana/boxeo/casa_mapa.dart';
import 'package:iguana/boxeo/cuerpo.dart';
import 'package:iguana/boxeo/impostor/cuerpos.dart';
import 'package:iguana/boxeo/motor3d.dart';
import 'package:iguana/boxeo/peleadores.dart';

void main() {
  testWidgets('la casa sale igual por el camino corto, desde cualquier sitio', (t) async {
    await t.runAsync(() async {
      final a = await Calle.abrir(planoCasa), b = await Calle.abrir(planoCasa)..aprisa = true;
      final azar = Random(3);
      const pantalla = Size(800, 360);
      var caras = 0;
      for (var i = 0; i < 90; i++) {
        final s = sitiosCasa[i % sitiosCasa.length], cam = Camara()
          ..o = s + V3(0, 1.3 + .4 * azar.nextDouble(), 0)
          ..giro = azar.nextDouble() * 2 * pi
          ..baja = -.1 + .4 * azar.nextDouble()
          ..foco = 360
          ..cx = 400
          ..cy = 200
          ..lista();
        final gente = [
          for (var k = 0; k < 5; k++)
            () {
              final o = cam.o + cam.marco.ez * (1 + 5 * azar.nextDouble()) + cam.marco.ex * (azar.nextDouble() * 3 - 1.5);
              return (o, Rect.fromCenter(center: Offset(800 * azar.nextDouble(), 200), width: 120, height: 260));
            }(),
        ];
        for (final c in [a, b]) {
          c.hojas = [for (final _ in puertasCasa) i.isEven ? pasosHoja - 1 : 0];
          final rec = PictureRecorder();
          c.pintar(Canvas(rec), pantalla, cam, 0);
          rec.endRecording().dispose();
        }
        final (xy, uv, col) = a.ultimo;
        final (xy2, uv2, col2) = b.ultimo;
        expect(b.vertices, a.vertices, reason: 'sitio $i');
        expect(col2, col, reason: 'sitio $i');
        for (final (l, m) in [(xy, xy2), (uv, uv2)]) {
          for (var k = 0; k < l.length; k++) {
            if ((l[k] - m[k]).abs() > .02) fail('sitio $i, número $k: ${l[k]} y ${m[k]}');
          }
        }
        final todos = b.tapanTodos(gente);
        for (final (k, (o, caja)) in gente.indexed) {
          final uno = b.tapan(o, caja);
          expect(todos[k].igual(uno), isTrue, reason: 'sitio $i, persona $k');
          if (!uno.nada) caras++;
        }
      }
      expect(caras, greaterThan(20));
      a.soltar();
      b.soltar();
    });
  });

  test('los cuerpos ligeros: menos puntos, sin huecos grandes, y la correa le da la vuelta a todos', () {
    final azar = Random(9);
    for (final (i, p) in peleadores.indexed) {
      final b = CuerpoBoxeador(p, i % 3, Atuendo.alAzar(azar).deCalle), l = CuerpoLigero(b);
      int suma(int n) => l.cuerpo[n].fold(0, (s, m) => s + m.vertices);
      expect(suma(1), lessThan(9500), reason: p.id);
      expect(suma(2), lessThan(5200), reason: p.id);
      // Lo que abarca el cuerpo no cambia.
      double alto(int n) {
        var k = 0.0;
        for (final j in l.cuerpo[n].first.usa) {
          if (b.viva.malla.marco[j] == mCabeza) k = max(k, b.viva.malla.pos[j * 3 + 1]);
        }
        return k;
      }

      expect(alto(2), closeTo(alto(1), .02), reason: p.id);
      // El koala: rodea el torso, y el bolsito queda atrás.
      final m = esqueleto(b, Postura()
        ..torsion = 0
        ..cintura = 0
        ..frente = 0), k = l.koala, x = k.malla;
      final puntos = [for (var j = 0; j < 176; j++) m[x.de.marco[j]].punto(V3(x.de.pos[j * 3], x.de.pos[j * 3 + 1], x.de.pos[j * 3 + 2]))];
      expect(puntos.map((q) => q.z).reduce(max), greaterThan(.05), reason: p.id);
      expect(puntos.map((q) => q.z).reduce(min), lessThan(-.05), reason: p.id);
      expect(m[k.fila].punto(k.centroBolso).z, lessThan(-.08), reason: p.id);
    }
  });
}
