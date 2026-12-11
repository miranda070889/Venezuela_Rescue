import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Los peces del mundo 2. Dibujos originales.

/// Sardina: centrada en (0,0), mira a la derecha, mide unos 85 px.
void dibujarSardina(Pincel p, double t) {
  final c = p.c, cola = sin(t * 14) * 5;
  p.poli([const Offset(-30, 0), Offset(-47, -12 + cola), Offset(-41, cola * .6), Offset(-47, 12 + cola)], 0x5c7c9c, vert: true);
  p.poli(const [Offset(-4, -9), Offset(5, -20), Offset(13, -9)], 0x5c84ac, vert: true);
  p.poli(const [Offset(-12, 9), Offset(-16, 17), Offset(-4, 10)], 0x8ca4b8);
  final cuerpo = Path()
    ..moveTo(38, 1)
    ..quadraticBezierTo(18, -13, -8, -10)
    ..quadraticBezierTo(-26, -7, -34, 0)
    ..quadraticBezierTo(-24, 8, -6, 11)
    ..quadraticBezierTo(20, 12, 38, 1)
    ..close();
  c.drawPath(
    cuerpo,
    Paint()
      ..shader = Gradient.linear(const Offset(0, -11), const Offset(0, 12), [p.tono(0x2460b8), p.tono(0x66b4ec), p.tono(0xf0f4f6), p.tono(0xb4c0c8)], const [0, .32, .5, 1]),
  );
  c.save();
  c.clipPath(cuerpo);
  // Escamas.
  for (var x = -28.0; x < 16; x += 6) {
    for (var y = -2.0; y < 10; y += 5) {
      c.drawArc(Rect.fromCircle(center: Offset(x + (y > 0 ? 3 : 0), y), radius: 4), -1.2, 2.4, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7
        ..color = const Color(0x33405870));
    }
  }
  c.drawArc(const Rect.fromLTWH(10, -12, 14, 24), -1.2, 2.4, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..color = const Color(0x66304860));
  c.restore();
  p.linea(const Offset(-28, -2.5), const Offset(18, -3.5), 1.5, const Color(0xaaffffff));
  p.poli(const [Offset(12, 5), Offset(3, 15), Offset(17, 9)], 0x8ca4b8);
  c.drawCircle(const Offset(27, -2), 4.8, Paint()..color = const Color(0xfff8f8f0));
  c.drawCircle(const Offset(28, -2), 2.8, Paint()..color = const Color(0xff10141c));
  c.drawCircle(const Offset(29, -3), 1, Paint()..color = const Color(0xffffffff));
  p.linea(const Offset(33, 3), const Offset(37, 2), 1.2, const Color(0xff405060));
}

/// El Bagre: panza en y = 0, centrado en x, mira a la derecha. Mide 127 x 50 (se dibuja ampliado).
void dibujarBagre(Pincel p, {required double t, double boca = 0, double golpe = 0, bool furia = false, bool muerto = false}) {
  final c = p.c, col = muerto ? 0.0 : sin(t * 5) * 6;
  const lomo = 0x66783c, panza = 0xdcd8b8, aleta = 0xa07c50;
  // Cola en abanico.
  final cola = Path()
    ..moveTo(-42, -26)
    ..quadraticBezierTo(-58, -46 + col, -72, -48 + col)
    ..quadraticBezierTo(-64, -24 + col, -72, 0 + col)
    ..quadraticBezierTo(-58, -6 + col, -42, -16)
    ..close();
  p.camino(cola, aleta, a: .8, z: 1.3);
  for (var k = -2; k <= 2; k++) {
    p.linea(const Offset(-46, -21), Offset(-68, -24 + k * 10 + col), .7, const Color(0x55301c10));
  }
  // Aleta del lomo.
  p.poli(const [Offset(-10, -46), Offset(-4, -67), Offset(12, -62), Offset(18, -50)], aleta, vert: true, a: 1.2, z: .8);
  p.poli(const [Offset(-34, -32), Offset(-28, -41), Offset(-20, -38)], aleta);
  final cuerpo = Path()
    ..moveTo(-48, -22)
    ..cubicTo(-22, -46, 18, -55, 44, -45)
    ..cubicTo(62, -39, 67, -24, 61, -13)
    ..cubicTo(50, -1, 10, 2, -20, -6)
    ..cubicTo(-34, -10, -44, -16, -48, -22)
    ..close();
  c.drawPath(
    cuerpo,
    Paint()..shader = Gradient.linear(const Offset(0, -54), const Offset(0, 0), [p.tono(lomo, 1.3), p.tono(lomo), p.tono(panza)], const [0, .5, .92]),
  );
  c.save();
  c.clipPath(cuerpo);
  for (var i = 0; i < 26; i++) {
    final o = Offset(-44 + p.r.nextDouble() * 96, -50 + p.r.nextDouble() * 26);
    c.drawOval(Rect.fromCenter(center: o, width: 4 + p.r.nextDouble() * 7, height: 3 + p.r.nextDouble() * 4), Paint()..color = const Color(0x44283010));
  }
  // Brillo del lomo mojado y agalla.
  c.drawOval(const Rect.fromLTWH(-20, -52, 60, 8), Paint()..color = const Color(0x40ffffff));
  c.drawArc(const Rect.fromLTWH(14, -44, 20, 40), -1.3, 2.6, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..color = const Color(0x77202810));
  if (golpe > 0) c.drawPaint(Paint()..color = const Color(0x99ffffff));
  c.restore();
  // Aleta del pecho y de la panza.
  final bate = muerto ? 0.0 : sin(t * 4) * 3;
  p.poli([const Offset(22, -12), Offset(2, 8 + bate), Offset(-8, 2 + bate), const Offset(10, -14)], aleta, a: 1.3, z: .8);
  p.poli([const Offset(-16, -7), Offset(-30, 6 + bate), Offset(-34, -4)], aleta);
  // Boca ancha de labios gruesos.
  final ab = boca * 9;
  if (boca > 0) {
    p.poli([const Offset(40, -22), Offset(65, -25 - ab * .2), Offset(64, -12 + ab), Offset(42, -14 + ab * .6)], 0x5a1420);
  }
  for (final (a, b) in [(const Offset(40, -22), Offset(66, -25 - ab * .2)), (Offset(42, -14 + ab * .6), Offset(64, -13 + ab))]) {
    p.linea(a, b, 4.4, p.tono(0xe0c8b0));
  }
  // Bigotes.
  void bigote(Offset o, Offset m, Offset f, double g) => c.drawPath(
    Path()
      ..moveTo(o.dx, o.dy)
      ..quadraticBezierTo(m.dx, m.dy, f.dx, f.dy),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = g
      ..strokeCap = StrokeCap.round
      ..color = p.tono(0x4a3c24),
  );
  final w = muerto ? 0.0 : sin(t * 3) * 5, w2 = muerto ? 0.0 : cos(t * 3.4) * 5;
  bigote(const Offset(60, -25), Offset(78, -44 + w), Offset(98, -30 + w2), 2);
  bigote(const Offset(60, -12), Offset(82, -4 + w2), Offset(92, 14 + w), 2);
  bigote(const Offset(52, -9), Offset(60, 6 + w), Offset(52, 16 + w2), 1.4);
  bigote(const Offset(46, -8), Offset(48, 6 + w2), Offset(38, 13 + w), 1.4);
  // Ojo.
  if (furia && !muerto) p.resplandor(48, -37, 12, const Color(0xaaff3020));
  c.drawCircle(const Offset(48, -37), 5, Paint()..color = Color(furia ? 0xffff8a50 : 0xffe8d858));
  if (muerto) {
    for (final d in const [Offset(3, 3), Offset(3, -3)]) {
      p.linea(const Offset(48, -37) - d, const Offset(48, -37) + d, 1.6, const Color(0xff201810));
    }
  } else {
    c.drawOval(const Rect.fromLTWH(47, -40.5, 3.4, 7), Paint()..color = const Color(0xff14100c));
    c.drawCircle(const Offset(49.5, -39), 1, Paint()..color = const Color(0xffffffff));
    // Ceja de mal genio.
    p.linea(const Offset(41, -43), const Offset(54, -40), 2, p.tono(lomo, .6));
  }
}
