import 'dart:ui';

import 'arte_base.dart';

/// Lugares de Maturín agregados al mundo 1. Suelo en y = 0.
const _crema = 0xe8d6b0, _blanco = 0xf2ece0, _ladrillo = 0xb0553a;

/// Posición del eje del balancín dentro de la pieza (el brazo se anima aparte).
const ejeBalancin = Offset(1010, -318);

void _ladrillos(Pincel p, double x, double y, double w, double h) {
  p.muro(x, y, w, h, _ladrillo);
  for (var q = y + 6; q < y + h; q += 7) {
    p.linea(Offset(x, q), Offset(x + w, q), .7, const Color(0x33000000));
  }
  for (var i = 0; i < w * h / 900; i++) {
    p.c.drawRect(
      Rect.fromLTWH(x + p.r.nextDouble() * (w - 12), y + (p.r.nextDouble() * h / 7).floor() * 7, 12, 6),
      Paint()..color = (p.r.nextBool() ? const Color(0xffffffff) : const Color(0xff000000)).withValues(alpha: .07),
    );
  }
}

/// Palma datilera del paseo: tronco grueso con escamas.
void datilera(Pincel p, double x, double h) {
  p.palma(x, h, 1.12);
  for (var i = 0; i < 26; i++) {
    final t = i / 26, cx = x + 24.6 * t * t, y = -h * t;
    for (var k = -1; k <= 1; k++) {
      p.poli([
        Offset(cx + k * 9.0 - 7, y),
        Offset(cx + k * 9.0 + (i.isEven ? 3 : -3), y - 13),
        Offset(cx + k * 9.0 + 7, y),
      ], 0x8a6a48, vert: true, a: 1.25, z: .5);
    }
  }
  // Jardinera ovalada.
  p.bola(x, 2, 46, 10, 0x55565c);
  p.bola(x, -2, 38, 7, 0xa89a50);
}

void _farol(Pincel p, double x, double h) {
  p.rama(Offset(x, 0), Offset(x, -h), 3, 2, 0xc8ccd0);
  for (final s in [-1.0, 1.0]) {
    p.rama(Offset(x, -h), Offset(x + s * 26, -h - 10), 2, 1.6, 0xc8ccd0);
    p.c.drawOval(Rect.fromCenter(center: Offset(x + s * 30, -h - 9), width: 20, height: 6),
        Paint()..color = Color.lerp(const Color(0xff39435c), const Color(0xfffff2c8), p.l)!);
    if (p.l > 0) p.resplandor(x + s * 30, -h - 6, 46, const Color(0x88ffe0a0));
  }
}

/// Paseo El Balancín, con la Alcaldía de ladrillo al fondo.
void balancin(Pincel p) {
  for (var i = 0; i < 9; i++) {
    p.copa(150 + i * 150, -265 - p.r.nextDouble() * 50, 115, 85, 0x2f6130, 260);
  }
  // Alcaldía: volúmenes de ladrillo a distintas alturas.
  _ladrillos(p, 60, -235, 330, 235);
  for (var i = 0; i < 7; i++) {
    p.caja(80 + i * 46, -235, 14, 235, _ladrillo, a: 1.25, z: .55);
  }
  p.cornisa(54, -243, 342, 0xc86a4a, 9);
  _ladrillos(p, 640, -215, 780, 215);
  p.poli(const [Offset(632, -213), Offset(660, -246), Offset(1404, -246), Offset(1428, -213)], 0xb8c0c8, vert: true);
  p.cornisa(632, -218, 796, 0xc86a4a, 8);
  // Celosía: cientos de huequitos en el ladrillo.
  for (var x = 660.0; x < 1400; x += 15) {
    for (var y = -118.0; y < -22; y += 13) {
      p.c.drawRect(Rect.fromLTWH(x, y, 8, 8), Paint()..color = Color.lerp(const Color(0xff141626), const Color(0xffffc878), p.l * (p.r.nextDouble() < .75 ? .85 : .2))!);
    }
    if (((x - 660) / 15).round() % 8 == 0) p.caja(x - 8, -126, 7, 126, _ladrillo, a: 1.3, z: .6);
  }
  _ladrillos(p, 380, -330, 270, 330);
  p.poli(const [Offset(380, -330), Offset(440, -362), Offset(650, -362), Offset(650, -330)], _ladrillo, a: 1.25, z: .85);
  for (var i = 0; i < 3; i++) {
    p.caja(398 + i * 90, -312, 62, 200, 0x8c3f2c, a: .9, z: .55);
    p.ventana(408 + i * 90, -300, 42, 74, vid: 0xffdca0);
    p.ventana(408 + i * 90, -206, 42, 74, vid: 0xffdca0);
  }
  p.caja(470, -84, 92, 84, 0x3a2a24);
  p.ventana(478, -78, 34, 78, marco: false);
  p.ventana(520, -78, 34, 78, marco: false);
  p.cornisa(452, -96, 128, _blanco, 12);
  // Rótulo en la pared larga.
  p.letrero('ALCALDÍA', 766, -186, 42, 0xfff2d8);
  p.letrero('DE MATURÍN', 766, -146, 32, 0xfff2d8);
  // Mural de colores.
  p.caja(1300, -112, 92, 88, _blanco);
  const tintes = [0xe8b020, 0x2a70c8, 0xd83a3a, 0x3a9a4a, 0xe87a20];
  for (var i = 0; i < 16; i++) {
    p.bola(1312 + p.r.nextDouble() * 68, -100 + p.r.nextDouble() * 64, 7 + p.r.nextDouble() * 8, 6 + p.r.nextDouble() * 6, tintes[i % 5]);
  }
  // Quiosco de colores.
  p.caja(690, -98, 110, 98, 0xf0f0ea);
  for (var i = 0; i < 5; i++) {
    p.poli([Offset(694 + i * 21, -20), Offset(706 + i * 21, -96), Offset(718 + i * 21, -96), Offset(704 + i * 21, -20)], tintes[i]);
  }
  p.ventana(718, -70, 54, 34, vid: 0xfff0c0);
  p.cornisa(682, -106, 126, 0x2a4a8c, 10);
  // Grama, pedestal y la torre del balancín.
  p.bola(1010, 4, 300, 26, 0x4c8a3a);
  p.muro(880, -74, 270, 74, _crema, a: 1.15, z: .75);
  p.muro(915, -104, 205, 32, _crema, a: 1.2, z: .8);
  p.cornisa(874, -78, 282, _blanco, 6);
  p.caja(980, -56, 62, 32, 0x8a7a58, rad: 2);
  for (var i = 0; i < 4; i++) {
    p.linea(Offset(986, -50 + i * 7), Offset(1036 - (i % 2) * 12, -50 + i * 7), 1.4, const Color(0x99000000));
  }
  const m = 0x565b66;
  final e = ejeBalancin;
  p.rama(Offset(e.dx - 46, -104), e + const Offset(-4, 0), 8, 6, m);
  p.rama(Offset(e.dx + 46, -104), e + const Offset(4, 0), 8, 6, m);
  p.rama(Offset(e.dx - 4, -104), e, 5, 5, 0x40444e);
  for (final t in [.3, .58]) {
    final w = 46 * (1 - t), y = -104 + (e.dy + 104) * t;
    p.linea(Offset(e.dx - w, y), Offset(e.dx + w, y), 5, p.tono(m));
    p.linea(Offset(e.dx - w, y), Offset(e.dx + w * .6, y - 46), 3, p.tono(m, .8));
  }
  p.bola(e.dx, e.dy, 12, 12, 0x737986);
  p.caja(1082, -136, 34, 34, m, rad: 3);
  p.bola(1088, -146, 22, 22, 0x444852);
  p.rama(Offset(e.dx - 118, -104), Offset(e.dx - 118, -128), 6, 6, m);
  // Reja baja.
  for (var x = 820.0; x < 1240; x += 11) {
    p.poli([Offset(x, 0), Offset(x, -26), Offset(x + 2.5, -33), Offset(x + 5, -26), Offset(x + 5, 0)], 0x30333c);
  }
  p.linea(const Offset(818, -20), const Offset(1242, -20), 3, p.tono(0x30333c));
  datilera(p, 215, 250);
  datilera(p, 590, 270);
  datilera(p, 1285, 255);
  _farol(p, 345, 300);
  _farol(p, 1235, 290);
  for (final x in [160.0, 300.0, 660.0, 850.0, 1270.0, 1450.0]) {
    p.arbusto(x, 4, 34, flores: true);
  }
  for (final x in [120.0, 280.0, 430.0, 600.0, 1300.0]) {
    p.reflector(x, -20, 150, .38);
  }
  p.reflector(1010, -110, 210, .5);
  p.reflector(1030, -170, 150, .22);
}

/// Brazo del balancín, centrado en su eje: cabeza de caballo a la izquierda.
void brazoBalancin(Pincel p) {
  p.c.translate(170, 0);
  const m = 0x565b66;
  p.linea(const Offset(-150, 30), const Offset(-118, 170), 2, p.tono(0x8a8e98));
  p.poli(const [Offset(-110, -10), Offset(104, -8), Offset(104, 8), Offset(-110, 10)], m, vert: true, a: 1.5, z: .6);
  p.linea(const Offset(-108, 0), const Offset(102, 0), 2, const Color(0x55000000));
  final cabeza = Path()
    ..moveTo(-104, -26)
    ..quadraticBezierTo(-138, -34, -152, -6)
    ..quadraticBezierTo(-162, 26, -146, 52)
    ..lineTo(-128, 48)
    ..quadraticBezierTo(-122, 22, -100, 18)
    ..close();
  p.camino(cabeza, 0x4a4e58, a: 1.6, z: .8);
  p.caja(92, -18, 40, 40, 0x6a6f7a, rad: 5);
  p.rama(const Offset(112, 10), const Offset(86, 168), 4, 4, m);
}

/// Redoma de Juana la Avanzadora: fuente, globo y la heroína con la espada.
void redoma(Pincel p) {
  const gris = 0xa8a198;
  for (final (x, y) in [(70.0, -220.0), (200.0, -270.0), (330.0, -215.0), (1080.0, -215.0), (1210.0, -275.0), (1340.0, -220.0)]) {
    p.rama(Offset(x, 0), Offset(x + 4, y + 30), 10, 6, 0x6a5242);
    p.rama(Offset(x + 2, y + 80), Offset(x + 48, y + 10), 6, 3, 0x6a5242);
    p.copa(x, y, 105, 78, 0x38702f, 330);
  }
  // Fuente escalonada.
  p.muro(300, -84, 800, 84, 0xd8ad6c, a: 1.15, z: .75);
  p.poli(const [Offset(540, -84), Offset(860, -84), Offset(880, 0), Offset(520, 0)], 0xe2ba7c, a: 1.15, z: .95);
  p.cornisa(292, -90, 816, _blanco, 8);
  for (final (x, w, y, h) in [(400.0, 600.0, -122.0, 34.0), (470.0, 460.0, -152.0, 32.0)]) {
    p.muro(x, y, w, h, _blanco, a: 1.15, z: .75);
    p.cornisa(x - 8, y - 4, w + 16, 0xe0bd88, 8);
  }
  const cx = 700.0;
  p.bola(cx, -154, 66, 9, 0xc89a50);
  // Globo.
  p.bola(cx, -206, 54, 54, gris);
  for (final k in [.35, .75]) {
    p.c.drawOval(Rect.fromCenter(center: const Offset(cx, -206), width: 108 * k, height: 108),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x22000000));
  }
  // La heroína.
  void brazo(List<Offset> o, double a, double b) {
    for (var i = 0; i + 1 < o.length; i++) {
      p.rama(o[i], o[i + 1], a, b, gris);
    }
  }

  // Espada en alto.
  p.poli(const [Offset(643, -468), Offset(639, -530), Offset(646, -572), Offset(653, -530), Offset(650, -468)], 0x7a7f88, a: 1.5, z: .8);
  p.linea(const Offset(634, -467), const Offset(660, -467), 4, p.tono(0x8a8274));
  brazo(const [Offset(680, -402), Offset(652, -430), Offset(646, -462)], 8, 6);
  brazo(const [Offset(722, -402), Offset(752, -428), Offset(746, -466)], 8, 6);
  for (var i = -2; i <= 2; i++) {
    p.linea(const Offset(746, -468), Offset(746 + i * 4.0, -484 + i.abs() * 2.0), 3, p.tono(gris, 1.1));
  }
  // Túnica.
  final tunica = Path()
    ..moveTo(680, -258)
    ..quadraticBezierTo(672, -310, 680, -352)
    ..quadraticBezierTo(668, -385, 676, -408)
    ..quadraticBezierTo(700, -420, 726, -408)
    ..quadraticBezierTo(734, -385, 724, -352)
    ..quadraticBezierTo(732, -310, 752, -268)
    ..quadraticBezierTo(736, -262, 728, -256)
    ..close();
  p.camino(tunica, gris, a: 1.4, z: .55);
  for (final (a, b) in const [
    (Offset(684, -350), Offset(690, -262)),
    (Offset(694, -352), Offset(703, -260)),
    (Offset(706, -356), Offset(717, -260)),
    (Offset(716, -352), Offset(734, -266)),
    (Offset(680, -404), Offset(722, -356)),
    (Offset(686, -410), Offset(724, -372)),
  ]) {
    p.linea(a, b, 2, p.tono(gris, .5));
    p.linea(a + const Offset(2.5, 0), b + const Offset(2.5, 0), 1, p.tono(gris, 1.5));
  }
  // Manto que cae por el costado.
  p.poli(const [Offset(676, -408), Offset(666, -330), Offset(670, -268), Offset(684, -264), Offset(682, -340)], gris, a: .9, z: .6);
  p.rama(const Offset(700, -408), const Offset(700, -426), 7, 6, gris);
  p.bola(700, -438, 14, 17, gris);
  p.bola(700, -448, 15, 10, 0x8a8478);
  for (final x in [695.0, 705.0]) {
    p.c.drawCircle(Offset(x, -438), 1.8, Paint()..color = const Color(0x88000000));
  }
  p.linea(const Offset(696, -429), const Offset(704, -429), 1.5, const Color(0x77000000));
  p.linea(const Offset(700, -437), const Offset(699, -433), 1.5, const Color(0x55000000));
  // Figura recostada con el caballo, a la derecha.
  brazo(const [Offset(945, -92), Offset(930, -148)], 15, 10);
  p.rama(const Offset(932, -152), const Offset(900, -138), 10, 6, gris);
  p.poli(const [Offset(926, -158), Offset(930, -172), Offset(936, -156)], gris);
  for (var i = 0; i < 5; i++) {
    p.bola(942 + i * 1.5, -158 + i * 13, 6, 8, 0x8a8478);
  }
  brazo(const [Offset(992, -100), Offset(972, -146)], 17, 14);
  p.bola(968, -166, 12, 14, gris);
  brazo(const [Offset(972, -142), Offset(944, -122), Offset(934, -140)], 7, 5);
  brazo(const [Offset(988, -100), Offset(1034, -112), Offset(1082, -96)], 12, 8);
  brazo(const [Offset(990, -98), Offset(1040, -98), Offset(1088, -92)], 11, 7);
  // Figura sentada, a la izquierda.
  brazo(const [Offset(398, -92), Offset(392, -146)], 20, 14);
  p.bola(392, -166, 13, 15, gris);
  brazo(const [Offset(398, -100), Offset(362, -98), Offset(354, -60)], 12, 8);
  brazo(const [Offset(390, -140), Offset(368, -124), Offset(376, -108)], 7, 6);
  p.bola(374, -116, 12, 10, 0x8a8478);
  // Estanque y chorros de agua.
  const est = Rect.fromLTWH(150, -44, 1100, 44);
  p.c.drawRect(est, Paint()..shader = Gradient.linear(est.topCenter, est.bottomCenter, [p.tono(0x58c8e8, 1.1), p.tono(0x1c6c9c)]));
  for (var i = 0; i < 40; i++) {
    final x = 160 + p.r.nextDouble() * 1030, y = -40 + p.r.nextDouble() * 36;
    p.linea(Offset(x, y), Offset(x + 14 + p.r.nextDouble() * 40, y), 1.4, const Color(0x55e8fbff));
  }
  for (final (x, d, alto) in [(250.0, 60.0, 150.0), (520.0, -46.0, 110.0), (880.0, 46.0, 110.0), (1150.0, -60.0, 150.0)]) {
    for (var k = 0; k < 9; k++) {
      final f = .7 + k * .06;
      p.c.drawPath(
        Path()
          ..moveTo(x, -26)
          ..quadraticBezierTo(x + d * .5 * f, -alto * 2 * f, x + d * (1 + k * .06), -22),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = Color.lerp(const Color(0x2890b8f0), const Color(0x55f0fcff), p.l)!,
      );
    }
    p.bola(x + d * 1.2, -20, 20, 4, 0xe8fbff);
  }
  p.caja(140, -10, 1120, 12, _blanco, vert: true, rad: 5);
  // Baranda de acero.
  for (var x = 100.0; x <= 1300; x += 100) {
    p.caja(x - 2.5, -62, 5, 64, 0xc0c6cc);
  }
  for (final y in [-62.0, -46.0, -30.0]) {
    p.linea(Offset(98, y), Offset(1302, y), y == -62 ? 5 : 2.4, p.tono(0xc8ced4, y == -62 ? 1.1 : .8));
  }
  for (var i = 0; i < 12; i++) {
    p.arbusto(40 + i * 120, 8, 30, flores: i.isEven);
  }
  p.reflector(cx, -150, 190, .5);
  p.reflector(cx, -330, 150, .32);
  for (final x in [380.0, 1000.0]) {
    p.reflector(x, -60, 170, .4);
  }
}

/// Cuadra de locales con murales, distinta a la del centro.
void locales(Pincel p) {
  var x = 4.0;
  for (final (n, w, h, col, tira) in [
    ('ZAPATERÍA', 200.0, 225.0, 0x4a4650, 0xd8a020),
    ('HELADERÍA', 215.0, 250.0, 0xe8b8c8, 0xc03a6a),
    ('LIBRERÍA', 185.0, 200.0, 0x3a6ab8, 0xf0c030),
    ('FERRETERÍA', 235.0, 275.0, 0x9a8a78, 0xb03020),
  ]) {
    p.muro(x, -h, w, h, col);
    p.cornisa(x - 2, -h - 8, w + 4, 0xd8d0c0, 9);
    if (n == 'HELADERÍA') {
      const arco = [0xe04848, 0xf0a030, 0xf0e050, 0x50b060, 0x4080d8, 0x8a50b8];
      for (var i = 0; i < 12; i++) {
        p.caja(x + i * w / 12, -h + 2, w / 12, 84, arco[i % 6], vert: true, a: 1.1, z: .85);
      }
    } else {
      for (var k = 0; k < 2; k++) {
        p.ventana(x + w * (.14 + k * .46), -h + 22, w * .3, 38);
      }
    }
    p.caja(x + 6, -152, w - 12, 42, tira, vert: true, rad: 5);
    p.letrero(n, x + w / 2, -131, 24, 0xfffae8);
    p.ventana(x + 14, -94, w * .5, 74, vid: 0xfff0d0);
    p.caja(x + w * .66, -96, w * .26, 96, 0x4a3428);
    p.ventana(x + w * .69, -90, w * .2, 50, marco: false);
    p.poli([Offset(x + 4, -108), Offset(x + w - 4, -108), Offset(x + w + 4, -88), Offset(x - 4, -88)], tira, vert: true, a: 1.1, z: .6);
    p.reflector(x + w / 2, -50, 130, .42);
    x += w + 3;
  }
}

/// Torre de oficinas con vidrios.
void torre(Pincel p) {
  p.muro(14, -520, 250, 520, 0x8c98a4);
  p.caja(80, -560, 110, 42, 0x707a86);
  p.linea(const Offset(135, -560), const Offset(135, -598), 2.5, p.tono(0xc0c0c8));
  if (p.l > 0) p.resplandor(135, -598, 14, const Color(0xffff5040));
  for (var f = 0; f < 12; f++) {
    for (var k = 0; k < 5; k++) {
      p.ventana(26 + k * 46, -506 + f * 37, 38, 25, marco: false, vid: (f * 3 + k) % 4 == 0 ? 0xd8ecff : 0xffd080);
    }
    p.caja(10, -476 + f * 37, 258, 6, 0xb8c2cc, vert: true);
  }
  for (final x in [10.0, 260.0]) {
    p.caja(x, -520, 12, 520, 0xb8c2cc);
  }
  p.caja(96, -58, 86, 58, 0x2c3440);
  p.ventana(102, -52, 74, 52, marco: false);
  p.reflector(138, -20, 150, .4);
}

void cartelBalancin(Pincel p) {
  p.caja(95, -130, 12, 130, 0x2a2c32);
  p.caja(6, -350, 188, 222, 0xe8ecf0, rad: 8);
  p.caja(10, -346, 180, 176, 0x1c56b4, vert: true, a: 1.15, z: .85, rad: 6);
  p.caja(24, -336, 152, 88, 0xf4f6f8, vert: true, a: 1.1, z: .9, rad: 8);
  // Dibujo: farol, banco y árbol.
  const n = 0x1c1e24;
  p.linea(const Offset(48, -262), const Offset(48, -316), 3, p.tono(n));
  p.caja(43, -328, 10, 13, n, rad: 2);
  p.linea(const Offset(150, -262), const Offset(150, -290), 4, p.tono(n));
  p.bola(150, -304, 12, 24, n);
  for (final y in [-296.0, -288.0, -278.0]) {
    p.caja(72, y, 58, 5, n);
  }
  for (final x in [76.0, 121.0]) {
    p.caja(x, -294, 4, 32, n);
  }
  p.c.drawOval(const Rect.fromLTWH(32, -264, 136, 9), Paint()..color = p.tono(n));
  p.letrero('PASEO', 100, -226, 26, 0xffffff);
  p.letrero('EL BALANCÍN', 100, -195, 22, 0xffffff);
  p.letrero('MATURÍN', 100, -149, 27, 0xf0a020);
}

void cartelRedoma(Pincel p) {
  p.poli(const [Offset(20, 0), Offset(36, -150), Offset(324, -150), Offset(340, 0)], 0xb8b0a4, a: 1.15, z: .7);
  p.desgaste(const Rect.fromLTWH(36, -150, 288, 150));
  p.cornisa(28, -158, 304, _blanco, 10);
  p.letrero('REDOMA', 180, -124, 24, 0xfff0c8);
  p.letrero('JUANA LA', 180, -86, 37, 0xfff6e0);
  p.letrero('AVANZADORA', 180, -44, 37, 0xfff6e0);
  p.reflector(180, -60, 170, .3);
  p.arbusto(24, 6, 34, flores: true);
  p.arbusto(336, 6, 34, flores: true);
}

/// Barrera colgante: la franja rayada va de -150 a -88.
void barrera(Pincel p) {
  for (final x in [14.0, 128.0]) {
    p.caja(x, -150, 8, 150, 0x8a8e96);
    p.caja(x - 8, -6, 24, 7, 0x5c6068, rad: 2);
  }
  const b = Rect.fromLTWH(26, -150, 98, 62);
  p.caja(b.left, b.top, b.width, b.height, 0xf0c020, vert: true, a: 1.15, z: .8, rad: 4);
  p.c.save();
  p.c.clipRRect(RRect.fromRectAndRadius(b, const Radius.circular(4)));
  for (var i = -2; i < 6; i++) {
    p.poli([Offset(26 + i * 30, -88), Offset(41 + i * 30, -88), Offset(73 + i * 30, -150), Offset(58 + i * 30, -150)], 0x1e1e22);
  }
  p.c.restore();
  p.caja(32, -134, 86, 30, 0xf4f0e4, rad: 4);
  p.letrero('PELIGRO', 75, -119, 18, 0xc02020);
  p.linea(const Offset(26, -88), const Offset(124, -88), 2.5, const Color(0x88000000));
  p.linea(Offset(26, b.top), Offset(124, b.top), 3, p.tono(0xffffff));
  // Flecha que invita a agacharse.
  for (var i = 0; i < 2; i++) {
    p.linea(Offset(65, -66 + i * 12), Offset(75, -58 + i * 12), 3, p.tono(0xffe060, 1.2));
    p.linea(Offset(85, -66 + i * 12), Offset(75, -58 + i * 12), 3, p.tono(0xffe060, 1.2));
  }
}
