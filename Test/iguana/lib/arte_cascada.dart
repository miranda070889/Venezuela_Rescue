import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Centro comercial La Cascada: la entrada con el arco y la laguna.
const _negro = Color(0xff000000);

/// Funde los bordes de lo dibujado con los lugares vecinos.
void _fundido(Pincel p, Rect todo, double borde, void Function() f) {
  p.c.saveLayer(todo, Paint());
  f();
  p.c.drawRect(
    todo,
    Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = Gradient.linear(todo.centerLeft, todo.centerRight, const [Color(0x00000000), _negro, _negro, Color(0x00000000)], [0, borde, 1 - borde, 1]),
  );
  p.c.restore();
}

void _carro(Pincel p, double x, double y, double s, int col, {bool espejo = false}) {
  p.c.save();
  p.c.translate(x, y);
  p.c.scale(espejo ? -s : s, s);
  p.c.drawOval(const Rect.fromLTWH(-52, -5, 104, 12), Paint()..color = const Color(0x77000000));
  final techo = Path()
    ..moveTo(-34, -24)
    ..quadraticBezierTo(-26, -45, -10, -46)
    ..lineTo(10, -46)
    ..quadraticBezierTo(22, -44, 34, -24)
    ..close();
  p.camino(techo, col, vert: true, a: 1.2, z: .8);
  p.poli(const [Offset(-27, -25), Offset(-20, -41), Offset(-3, -42), Offset(-3, -25)], 0x1c2838, a: 1.6, z: .8);
  p.poli(const [Offset(1, -25), Offset(1, -42), Offset(12, -41), Offset(26, -25)], 0x1c2838, a: 1.6, z: .8);
  p.caja(-50, -27, 100, 20, col, vert: true, a: 1.25, z: .6, rad: 8);
  for (final w in [-29.0, 29.0]) {
    p.bola(w, -6, 9, 9, 0x202024);
    p.bola(w, -6, 4, 4, 0xa8a8b0);
  }
  p.bola(47, -19, 3, 3, 0xfff0c0);
  p.caja(-50, -22, 5, 6, 0xd02020);
  p.c.restore();
}

void _farola(Pincel p, double x, double y, double s) {
  const n = 0x26282e;
  p.caja(x - 8 * s, y - 14 * s, 16 * s, 14 * s, 0x8a4030, rad: 2);
  p.rama(Offset(x, y - 12 * s), Offset(x, y - 150 * s), 3.4 * s, 2.2 * s, n);
  p.linea(Offset(x - 22 * s, y - 136 * s), Offset(x + 22 * s, y - 136 * s), 3 * s, p.tono(n));
  for (final (dx, dy) in const [(-22.0, -136.0), (22.0, -136.0), (0.0, -150.0)]) {
    final o = Offset(x + dx * s, y + (dy - 11) * s);
    p.c.drawOval(Rect.fromCenter(center: o, width: 14 * s, height: 22 * s), Paint()..color = Color.lerp(const Color(0xff39435c), const Color(0xfffff2c8), p.l)!);
    if (p.l > 0) p.resplandor(o.dx, o.dy, 42 * s, const Color(0x99ffe0a0));
  }
}

/// La entrada: el gran arco, el paseo de ladrillo y los estacionamientos.
void entradaCascada(Pincel p) => _fundido(p, const Rect.fromLTRB(0, -560, 1000, 0), .09, () {
  const base = -122.0;
  // Techos curvos y la pared larga.
  for (final x in [0.0, 600.0]) {
    p.caja(x, -262, 400, 56, 0x6c8494, vert: true, a: 1.3, z: .6, rad: 10);
    for (var i = 0; i < 25; i++) {
      p.linea(Offset(x + 8 + i * 16, -258), Offset(x + 8 + i * 16, -208), 1.2, const Color(0x33000000));
    }
    p.muro(x, -214, 400, 214 + base, 0xc88a72);
    p.cornisa(x, -220, 400, 0xb06a54, 8);
    p.caja(x, base - 14, 400, 14, 0x8c4a38);
    for (var i = 0; i < 4; i++) {
      p.ventana(x + 18 + i * 102, -190, 22, 44, marco: false);
    }
  }
  // Afiches de colores.
  const tintes = [0xd84a5a, 0xe8882c, 0xc03a3a, 0xe8d02c, 0xe8eef4, 0x2c9cc0];
  for (final (i, x) in const [48.0, 150.0, 252.0, 652.0, 754.0, 856.0].indexed) {
    p.caja(x, -204, 62, 70, tintes[i], vert: true, a: 1.15, z: .8, rad: 2);
    p.bola(x + 31, -176, 15, 15, tintes[(i + 2) % 6]);
    p.caja(x + 10, -152, 42, 5, 0xffffff);
    p.caja(x + 16, -144, 30, 4, 0xffffff);
    p.reflector(x + 31, -170, 60, .25);
  }
  // Suelo del estacionamiento.
  p.caja(0, base, 1000, -base, 0x5e5a5c, vert: true, a: .9, z: .7);
  p.desgaste(const Rect.fromLTWH(0, base, 1000, -base));
  Offset q(double u, double t) => Offset(500 + u * (64 + 190 * t), base * (1 - t));
  p.poli([q(-1.28, 0), q(1.28, 0), q(1.28, 1), q(-1.28, 1)], 0x4c8a3a, vert: true, a: .9, z: .8);
  p.poli([q(-.92, 0), q(.92, 0), q(.92, 1), q(-.92, 1)], 0xb4785a, vert: true, a: .95, z: 1.05);
  for (var i = 1; i < 13; i++) {
    final t = pow(i / 13, 1.6).toDouble();
    p.linea(q(-.92, t), q(.92, t), .8 + t, const Color(0x2e000000));
  }
  for (var i = -4; i <= 4; i++) {
    p.linea(q(i * .2, 0), q(i * .2, 1), .9, const Color(0x24000000));
  }
  for (final u in [-1.3, 1.3]) {
    for (var i = 0; i < 7; i++) {
      p.linea(q(u, i / 7), q(u, (i + .55) / 7), 2 + i * .6, p.tono(0xe0b83c));
    }
  }
  // El arco: pilares rojizos y una rejilla dorada por dentro.
  const marco = Rect.fromLTRB(392, -505, 608, base);
  final vano = p.arco(445, -432, 110, 432 + base);
  final arco = Path.combine(PathOperation.difference, Path()..addRect(marco), vano);
  p.c.save();
  p.c.clipPath(vano);
  // Lo que se ve a través: el techo a dos aguas de adentro.
  p.caja(440, -262, 120, 140, 0x6a2c22, vert: true, a: 1, z: .7);
  p.poli(const [Offset(436, -262), Offset(500, -300), Offset(564, -262)], 0x2f5a44, vert: true, a: 1.3, z: .8);
  p.linea(const Offset(436, -262), const Offset(564, -262), 6, p.tono(0x9a3a2c));
  for (var i = 0; i < 5; i++) {
    p.ventana(448 + i * 22, -250, 16, 30, marco: false);
  }
  p.caja(452, -196, 96, 74, 0x2a1c18);
  p.caja(462, -188, 76, 66, 0xffb868, vert: true, a: .4 + .6 * p.l, z: .3 + .4 * p.l);
  if (p.l > 0) p.resplandor(500, -160, 100, Color.fromRGBO(255, 200, 110, .5 * p.l));
  p.c.restore();
  p.c.save();
  p.c.clipPath(arco);
  p.caja(392, -505, 216, 383, 0xa04c34, a: 1.25, z: .7);
  p.caja(424, -480, 152, 360, 0xd0a234, a: 1.15, z: .8);
  for (var x = 424.0; x <= 576; x += 8) {
    p.linea(Offset(x, -480), Offset(x, base), 1.2, const Color(0x55301c00));
  }
  for (var y = -480.0; y < base; y += 8) {
    p.linea(Offset(424, y), Offset(576, y), 1.2, const Color(0x55301c00));
  }
  for (final x in [398.0, 582.0]) {
    p.caja(x, -480, 20, 360, 0xb05a40, a: 1.2, z: .7);
  }
  p.desgaste(marco);
  p.c.restore();
  p.c.drawPath(vano, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6
    ..color = p.tono(0x8a3c28));
  p.cornisa(382, -514, 236, 0xc06a4c, 12);
  p.cornisa(388, -490, 224, 0xc06a4c, 6);
  for (final x in [408.0, 592.0]) {
    p.reflector(x, -150, 130, .55);
  }
  p.reflector(500, -400, 150, .35);
  // Matas contra la pared.
  for (final x in [330.0, 372.0, 628.0, 672.0]) {
    p.copa(x, -150, 34, 30, 0x35652f, 120);
  }
  // Carros estacionados a los dos lados.
  const pint = [0xd8dce0, 0x24282e, 0xb83030, 0x8a929a, 0x2c4c88, 0xe8e4d8];
  for (var f = 0; f < 3; f++) {
    final y = -100.0 + f * 38, s = .42 + f * .24;
    for (var i = 0; i < 4 - f; i++) {
      final d = 150 + f * 60 + i * 108 * s;
      _carro(p, 500 - d - 30 * s, y, s, pint[(f * 2 + i) % 6]);
      _carro(p, 500 + d + 30 * s, y, s, pint[(f + i * 2 + 3) % 6], espejo: true);
    }
  }
  for (final (t, s) in const [(.06, .5), (.32, .74), (.72, 1.1)]) {
    _farola(p, q(-1.1, t).dx, q(0, t).dy, s);
    _farola(p, q(1.1, t).dx, q(0, t).dy, s);
  }
});

/// Orillas de la laguna: galerías de ladrillo con vitrinas que se pierden hacia el pabellón.
void _orilla(Pincel p) {
  for (var i = 0; i < 12; i++) {
    p.copa(60 + i * 125, -85, 85, 46 + p.r.nextDouble() * 18, 0x2f5a2c, 120);
  }
  for (final der in [true, false]) {
    // u: 0 = cerca (borde de la pantalla), 1 = lejos (junto al pabellón).
    Offset q(double u, double y) => Offset(der ? 1500 - 620 * u : 620 * u, y * (1.5 - .75 * u));
    p.poli([q(0, 0), q(0, -112), q(1, -112), q(1, 0)], 0xa04a32, vert: true, a: 1.1, z: .75);
    p.poli([q(0, -108), q(0, -134), q(1, -134), q(1, -108)], 0x7c3020, vert: true, a: 1.2, z: .7);
    p.linea(q(0, -134), q(1, -134), 3, p.tono(0xc8785c));
    for (var i = 0; i < 12; i++) {
      final a = i / 12 + .012, b = (i + 1) / 12 - .02;
      const vit = [0xfff0c8, 0xffd890, 0xe8f2ff, 0xffe0b0];
      p.poli([q(a, -4), q(a, -82), q(b, -82), q(b, -4)], vit[i % 4], vert: true, a: .2 + .9 * p.l, z: .16 + .7 * p.l);
      // Maniquíes y mercancía en la vitrina.
      for (var k = 0; k < 3; k++) {
        final c = a + (b - a) * (.2 + k * .3), col = const [0xd04060, 0x3060b0, 0x40a060, 0xe0a030][(i + k) % 4];
        p.poli([q(c, -8), q(c, -44 - (k * 13 % 20)), q(c + .012, -44 - (k * 13 % 20)), q(c + .012, -8)], col, a: .5 + .6 * p.l, z: .4 + .5 * p.l);
      }
      p.poli([q(a - .02, 0), q(a - .02, -110), q(a, -110), q(a, 0)], 0x7c3424, a: 1.2, z: .7);
    }
    for (var i = 0; i < 5; i++) {
      final o = q(.1 + i * .2, -40);
      p.reflector(o.dx, o.dy, 110 - i * 12, .4);
    }
    // Torre dorada.
    final tx = der ? 900.0 : 530.0;
    p.muro(tx, -232, 70, 232, 0xe0a93c, a: 1.2, z: .6);
    p.caja(tx + 17, -212, 36, 52, 0x4a3320);
    for (var i = 0; i < 5; i++) {
      p.linea(Offset(tx + 17, -206 + i * 10), Offset(tx + 53, -206 + i * 10), 2, p.tono(0xe0a93c, .7));
    }
    p.cornisa(tx - 6, -242, 82, 0xe8bc5c, 10);
    p.reflector(tx + 35, -30, 120, .5);
  }
  // Pabellón con techo a dos aguas, al fondo.
  p.caja(600, -64, 300, 64, 0x8c4632, vert: true);
  p.caja(664, -118, 172, 118, 0x5c3024, vert: true);
  for (var i = 0; i < 7; i++) {
    p.caja(664 + i * 27.2, -118, 8, 118, 0xe8c890, z: .6);
  }
  p.poli(const [Offset(640, -116), Offset(690, -152), Offset(810, -152), Offset(860, -116)], 0x8a3524, vert: true, a: 1.3, z: .8);
  p.poli(const [Offset(704, -150), Offset(750, -184), Offset(796, -150)], 0xa04430, vert: true, a: 1.2, z: .8);
  p.linea(const Offset(640, -116), const Offset(860, -116), 5, p.tono(0xe8c890));
  p.reflector(750, -60, 150, .6);
}

void laguna(Pincel p) => _fundido(p, const Rect.fromLTRB(0, -520, 1500, 0), .13, () {
  const agua = -165.0;
  final rec = PictureRecorder();
  _orilla(Pincel(Canvas(rec), p.l, 9));
  final img = rec.endRecording();
  // Agua con el reflejo partido en franjas onduladas.
  const b = Rect.fromLTWH(0, agua, 1500, -agua);
  p.c.drawRect(b, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [p.tono(0x4a8aa0), p.tono(0x123448)]));
  for (var y = agua; y < 0; y += 5) {
    final franja = Rect.fromLTWH(0, y, 1500, 5);
    p.c.save();
    p.c.clipRect(franja);
    p.c.saveLayer(franja, Paint()..color = _negro.withValues(alpha: (.62 * (1 - (y - agua) / 190)).clamp(0, 1)));
    p.c.translate(sin(y * .33) * (2 + (y - agua) * .05), agua);
    p.c.scale(1, -1);
    p.c.drawPicture(img);
    p.c.restore();
    p.c.restore();
  }
  for (var i = 0; i < 130; i++) {
    final y = agua + p.r.nextDouble() * -agua, x = p.r.nextDouble() * 1500;
    p.linea(Offset(x, y), Offset(x + 20 + p.r.nextDouble() * 70, y), 1.3, Color.lerp(const Color(0x309fc0ff), const Color(0x40ffdca0), p.l)!);
  }
  p.c.save();
  p.c.translate(0, agua);
  p.c.drawPicture(img);
  p.c.restore();
  // Grama de la orilla.
  p.c.drawRect(const Rect.fromLTWH(0, agua - 1, 1500, 6), Paint()..color = p.tono(0x3c6a30));
  for (var i = 0; i < 30; i++) {
    final x = p.r.nextDouble() * 1500, y = -70 * p.r.nextDouble() - 6;
    p.bola(x, y, 17, 4.5, 0x4a8a3c);
    if (i % 4 == 0) p.bola(x, y - 4, 6, 5, 0xf0a0c0);
  }
  for (var i = 0; i < 18; i++) {
    p.arbusto(10 + i * 86, 6, 44, flores: i.isEven);
  }
  p.palma(285, 330, 1.25);
});
