/// Mundo 14: lo dibujado a mano de la patrulla, que va pegado en su modelo (arte_vehiculos.dart): el
/// escudo y el chofer.
library;

import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_camion.dart' show dibujarDeEspaldas;

/// El escudo de la policía, en chiquito.
void escudoPolicia(Pincel p, double x, double y, double r) {
  final f = Path()
    ..moveTo(x - r, y - r)
    ..lineTo(x + r, y - r)
    ..quadraticBezierTo(x + r, y + r * .7, x, y + r * 1.25)
    ..quadraticBezierTo(x - r, y + r * .7, x - r, y - r)
    ..close();
  p.camino(f, 0x1c3a8a, vert: true, a: 1.3);
  p.c.drawPath(f, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r * .22
    ..color = p.tono(0xf4c430));
  final e = Path();
  for (var k = 0; k < 10; k++) {
    final a = -pi / 2 + k * pi / 5, q = r * (k.isEven ? .62 : .27);
    k == 0 ? e.moveTo(x + cos(a) * q, y + sin(a) * q) : e.lineTo(x + cos(a) * q, y + sin(a) * q);
  }
  p.c.drawPath(e..close(), Paint()..color = p.tono(0xf8d848));
}

/// Dónde va el chofer (el puesto de la izquierda).
const xChoferPatrulla = -52.0;

void dibujarChoferPatrulla(Canvas c, Atuendo a, {bool agacha = false}) {
  c.save();
  c.translate(xChoferPatrulla, -122 + (agacha ? 16 : 0));
  c.scale(.82);
  dibujarDeEspaldas(Pincel(c, 1), a);
  c.restore();
}
