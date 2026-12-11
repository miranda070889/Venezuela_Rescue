import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Lugares del mundo del sismo: la ciudad del teleférico, el cerro, el puerto, la playa
/// y los edificios (vacíos) que se vinieron abajo. Solo la torre de bienvenida lleva un nombre. Suelo en y = 0.

const rosa = 0xff5fa8;

/// Cruz rosada de las medicinas, centrada.
void cruzRosada(Canvas c, double x, double y, double t, [Color k = const Color(0xffff4f9c)]) {
  final q = Paint()..color = k;
  c
    ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: t, height: t * .34), Radius.circular(t * .06)), q)
    ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: t * .34, height: t), Radius.circular(t * .06)), q);
}

/// Edificio de apartamentos con balcones.
void _torre(Pincel p, double x, double w, double h, int col, {double base = 0, int balcon = 0xffffff, double piso = 24}) {
  p.caja(x, base - h, w, h, col, a: 1.16, z: .84);
  final n = max(2, (w / 26).floor()), paso = w / n;
  for (var y = base - h + 9; y < base - 14; y += piso) {
    for (var k = 0; k < n; k++) {
      final r = Rect.fromLTWH(x + k * paso + paso * .18, y, paso * .64, piso * .5);
      p.c.drawRect(r, Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xff9cc8e4), Color(0xff44688c)]));
    }
    p.caja(x - 2, y + piso * .55, w + 4, piso * .2, balcon, vert: true, a: 1.1, z: .75);
  }
  p.c.drawRect(Rect.fromLTWH(x + w * .78, base - h, w * .22, h), Paint()..color = const Color(0x26203050));
  p.caja(x - 3, base - h - 5, w + 6, 7, col, vert: true, a: 1.3, z: .8);
  p.caja(x + w * .3, base - h - 16, w * .3, 13, col, a: .95, z: .7);
}

void _arboles(Pincel p, double x0, double x1, {double y = 0, double r = 34}) {
  for (var x = x0; x < x1; x += r * 1.3) {
    p.copa(x + p.r.nextDouble() * 12, y - r * .55, r, r * .8, p.r.nextBool() ? 0x3f8a3c : 0x58a040, 90);
  }
}

/// Montón de escombros con forma de loma.
void _cascote(Pincel p, double x, double w, double h, {int n = 90, List<int> col = const [0xc8c0b4, 0xa8a098, 0xd8d0c0, 0xb07860, 0xe0c890], double base = 2}) {
  final q = p.r;
  p.camino(
    Path()
      ..moveTo(x, base)
      ..quadraticBezierTo(x + w * .18, base - h * .95, x + w * .5, base - h * .95)
      ..quadraticBezierTo(x + w * .82, base - h * .95, x + w, base)
      ..close(),
    0x8c857c,
    vert: true,
    a: 1,
    z: .6,
  );
  for (var i = 0; i < n; i++) {
    final u = .04 + .92 * q.nextDouble(), tope = h * pow(sin(pi * u), .7), y = base - tope * (1 - pow(i / n, 1.4) * .95) + 4;
    final s = min(w, h * 2.4) * (.05 + q.nextDouble() * .1), a = q.nextDouble() * pi, d = .35 + q.nextDouble() * .4;
    final o = Offset(x + w * u, min(y, base - 2));
    Offset e(double ex, double ey) => o + Offset(cos(a) * ex - sin(a) * ey, sin(a) * ex + cos(a) * ey);
    p.poli([e(-s, -s * d), e(s * .8, -s * d), e(s, s * d * .7), e(-s * .7, s * d)], col[q.nextInt(col.length)], vert: true, a: 1.2, z: .6);
  }
  // Cabillas dobladas.
  for (var i = 0; i < w / 55; i++) {
    final u = .15 + .7 * q.nextDouble(), o = Offset(x + w * u, base - h * .75 * sin(pi * u));
    p.c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy)
        ..quadraticBezierTo(o.dx + 4, o.dy - h * .25, o.dx + (q.nextDouble() - .5) * 40, o.dy - h * (.2 + q.nextDouble() * .15)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = p.tono(0x6a4434),
    );
  }
}

// ---------------- La montaña

void _cerro(Pincel p, double w, double alto, double Function(double) h, {required int n, bool vuelta = false, required Color cima, required Color pie}) {
  final o = [const Offset(0, 4)];
  for (var x = 0.0; x <= w; x += 10) {
    o.add(Offset(x, -h(x)));
  }
  o.add(Offset(w, 4));
  final f = Path()..addPolygon(o, true);
  p.c.drawPath(f, Paint()..shader = Gradient.linear(Offset(0, -alto), Offset.zero, [cima, pie]));
  p.c.save();
  p.c.clipPath(f);
  for (var k = 0; k < n; k++) {
    final x = w * (k + p.r.nextDouble()) / n, baja = p.r.nextDouble() * .5, l = alto * (.4 + p.r.nextDouble() * .4), lado = (p.r.nextDouble() - .5) * l;
    final dorado = p.r.nextDouble() < .5;
    for (final d in vuelta ? [-w, 0.0, w] : [0.0]) {
      final t = Offset(x + d, -h(x) * (1 - baja) - 6), b = Offset(x + d + lado, 6), m = Offset(x + d + lado * .2, t.dy * .5);
      p.c.drawPath(
        Path()
          ..moveTo(t.dx, t.dy)
          ..quadraticBezierTo(m.dx, m.dy, b.dx, b.dy)
          ..lineTo(b.dx - l, b.dy)
          ..quadraticBezierTo(m.dx - l * .25, m.dy, t.dx, t.dy),
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9)
          ..shader = Gradient.linear(t, Offset(t.dx, 0), const [Color(0x60103c28), Color(0x10103c28)]),
      );
      p.c.drawPath(
        Path()
          ..moveTo(t.dx, t.dy)
          ..quadraticBezierTo(m.dx, m.dy, b.dx, b.dy)
          ..lineTo(b.dx + l, b.dy)
          ..quadraticBezierTo(m.dx + l * .3, m.dy, t.dx, t.dy),
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9)
          ..shader = Gradient.linear(t, Offset(t.dx, 0), [Color(dorado ? 0x50e0b858 : 0x50c8d860), Color(dorado ? 0x10d08840 : 0x10a0c050)]),
      );
    }
  }
  p.c.restore();
}

/// La gran montaña verde que acompaña toda la primera mitad. Se repite cada 1600 sin que se note.
void macizo(Pincel p) {
  double h(double x) {
    final u = x / 1600 * 2 * pi;
    return 318 + 66 * sin(u + .4) + 34 * sin(2 * u + 2) + 12 * sin(5 * u) + 6 * sin(11 * u + 1);
  }

  _cerro(p, 1600, 420, h, n: 26, vuelta: true, cima: const Color(0xff6c9c74), pie: const Color(0xff4c9450));
  p.c.drawRect(const Rect.fromLTWH(0, -200, 1600, 204), Paint()..shader = Gradient.linear(const Offset(0, -200), Offset.zero, const [Color(0x00c8e8f0), Color(0x55c8e8f0)]));
  // La ciudad al pie, pequeñita.
  for (var i = 0; i < 120; i++) {
    final x = 4 + i * 13.1, t = 16 + p.r.nextDouble() * 46, w = 9 + p.r.nextDouble() * 12;
    p.caja(min(x, 1600 - w), -t - 8, w, t, const [0xfff8ec, 0xe8dcc8, 0xf0d8c0, 0xd8e0e8][i % 4], a: 1.1, z: .85);
  }
  for (var i = 0; i < 150; i++) {
    p.c.drawOval(Rect.fromCenter(center: Offset(16 + p.r.nextDouble() * 1568, -p.r.nextDouble() * 18), width: 28, height: 16), Paint()..color = Color(i.isEven ? 0xff3c8040 : 0xff5c9c48));
  }
}

/// Ladera cercana del cerro, llena de vegetación. Se enlazan varias para que sea bien larga.
void ladera(Pincel p) {
  double h(double x) {
    final u = x / 1700, s = max(0.0, sin(pi * u));
    return 6 + 400 * pow(s, .62) + (26 * sin(u * 13) + 12 * sin(u * 31)) * s;
  }

  _cerro(p, 1700, 470, h, n: 22, cima: const Color(0xff4c8c48), pie: const Color(0xff2f7038));
  for (var i = 0; i < 900; i++) {
    final x = 20 + p.r.nextDouble() * 1660, v = pow(p.r.nextDouble(), 1.5).toDouble(), y = -h(x) * v;
    final t = 9 + p.r.nextDouble() * 18 * (1.2 - v);
    p.c.drawOval(Rect.fromCenter(center: Offset(x, y), width: t * 1.6, height: t), Paint()..color = [const Color(0x50184c28), const Color(0x4078b848), const Color(0x38c8c850)][i % 3]);
  }
  for (var i = 0; i < 16; i++) {
    final x = 180 + i * 88 + p.r.nextDouble() * 40, r = 30 + p.r.nextDouble() * 22;
    p.copa(x, -h(x) * (.05 + p.r.nextDouble() * .35) - 10, r, r * .7, i.isEven ? 0x4c9440 : 0x2f7438, 110);
  }
}

// ---------------- La ciudad

void urbe(Pincel p) {
  _arboles(p, 30, 1470, y: -8, r: 40);
  const torres = [
    (60.0, 92.0, 250.0, 0xf4ead8), (190.0, 70.0, 180.0, 0xe0b890), (300.0, 100.0, 300.0, 0xdfe6ec), (450.0, 130.0, 150.0, 0xf2d8b8), //
    (640.0, 84.0, 270.0, 0xfff4e4), (740.0, 110.0, 200.0, 0xc8d4dc), (930.0, 76.0, 310.0, 0xf0e0c8), (1030.0, 120.0, 170.0, 0xd89878), (1210.0, 90.0, 240.0, 0xfaf0e0), (1330.0, 100.0, 190.0, 0xd4dce4),
  ];
  for (final (x, w, h, k) in torres) {
    _torre(p, x, w, h, k, balcon: k == 0xd89878 ? 0xf4e4d0 : 0xffffff);
  }
  _arboles(p, 20, 1450, r: 32);
  p.caja(0, -12, 1500, 18, 0x6cae4c, vert: true);
}

/// Cabina del teleférico, colgada de (80, 0). Blanca, con la franja tricolor.
void cabina(Pincel p) {
  p.caja(62, 0, 36, 10, 0x40444c, rad: 4);
  for (final x in [66.0, 94.0]) {
    p.bola(x, 2, 6, 6, 0x24262c);
  }
  p.c.drawPath(
    Path()
      ..moveTo(80, 8)
      ..cubicTo(96, 30, 92, 50, 80, 78),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = p.tono(0x30343c),
  );
  p.caja(52, 76, 56, 8, 0x50545c, rad: 3);
  final cuerpo = RRect.fromRectAndCorners(const Rect.fromLTWH(14, 82, 132, 118),
      topLeft: const Radius.circular(40), topRight: const Radius.circular(40), bottomLeft: const Radius.circular(24), bottomRight: const Radius.circular(24));
  p.camino(Path()..addRRect(cuerpo), 0xf4f6f8, a: 1.1, z: .78);
  p.c.save();
  p.c.clipRRect(cuerpo);
  for (final (x, w) in const [(22.0, 54.0), (84.0, 54.0)]) {
    final r = Rect.fromLTWH(x, 94, w, 56);
    p.c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(12)), Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, const [Color(0xff6c98bc), Color(0xff1c3048)]));
    p.c.drawPath(Path()..addPolygon([Offset(x + 12, 94), Offset(x + 26, 94), Offset(x + 14, 150), Offset(x + 2, 150)], true), Paint()..color = const Color(0x44ffffff));
  }
  for (final (k, col) in const [0xffd020, 0x2450a8, 0xd82838].indexed) {
    p.caja(10, 152 + k * 11, 140, 11, col, a: 1.05, z: .85);
  }
  for (var k = 0; k < 7; k++) {
    final a = pi * (.15 + .7 * k / 6);
    p.c.drawCircle(Offset(80 - cos(a) * 20, 172 - sin(a) * 6), 1.8, Paint()..color = const Color(0xffffffff));
  }
  p.linea(const Offset(80, 84), const Offset(80, 200), 2, const Color(0x66405060));
  p.c.restore();
  p.caja(24, 196, 112, 4, 0x40444c, rad: 2);
}

// ---------------- El puerto

void _contenedores(Pincel p, double x, double base, int cols, int filas, {double w = 64, double h = 27}) {
  const k = [0xe04838, 0x2878c0, 0x38a060, 0xf0a028, 0x8c98a4, 0x20a0a8];
  for (var f = 0; f < filas; f++) {
    for (var c = 0; c < cols; c++) {
      if (f > 0 && p.r.nextDouble() < .16 * f) continue;
      _contenedor(p, x + c * (w + 2), base - (f + 1) * (h + 1), w, h, k[p.r.nextInt(6)]);
    }
  }
}

void _contenedor(Pincel p, double x, double y, double w, double h, int k) {
  p.caja(x, y, w, h, k, vert: true, a: 1.15, z: .7);
  for (var q = x + w * .06; q < x + w - 3; q += w * .075) {
    p.linea(Offset(q, y + 3), Offset(q, y + h - 3), max(1.2, w * .018), const Color(0x2c000000));
  }
  p.caja(x, y, w, h * .09, k, a: 1.3, z: 1);
}

void _grua(Pincel p, double x, int col, [double s = 1]) {
  p.c.save();
  p.c.translate(x, 0);
  p.c.scale(s);
  for (final (a, b, g) in const [(Offset(0, 0), Offset(14, -270), 6.0), (Offset(110, 0), Offset(96, -270), 6.0), (Offset(6, -120), Offset(104, -120), 4.0), (Offset(4, -60), Offset(104, -120), 2.5), (Offset(106, -60), Offset(6, -120), 2.5)]) {
    p.rama(a, b, g, g, col);
  }
  p.caja(-190, -286, 410, 16, col, vert: true);
  p.rama(const Offset(55, -286), const Offset(55, -390), 6, 5, col);
  for (final b in const [Offset(-180, -286), Offset(-60, -286), Offset(210, -286)]) {
    p.linea(const Offset(55, -386), b, 2.4, p.tono(0x40484c));
  }
  for (var q = -180.0; q < 205; q += 26) {
    p.linea(Offset(q, -284), Offset(q + 13, -272), 2, const Color(0x44000000));
  }
  p.caja(20, -270, 40, 28, 0xe8eef2, rad: 4);
  p.caja(24, -264, 32, 13, 0x4880a8);
  for (final q in [-140.0, -96.0]) {
    p.linea(Offset(q, -270), Offset(q, -196), 1.6, p.tono(0x303438));
  }
  _contenedor(p, -152, -196, 68, 28, 0xf0a028);
  p.c.restore();
}

void puerto(Pincel p) {
  // Barco de carga.
  _contenedores(p, 330, -104, 8, 4);
  p.caja(880, -250, 96, 150, 0xf4f6f8, a: 1.1, z: .85);
  for (var f = 0; f < 4; f++) {
    for (var k = 0; k < 4; k++) {
      p.caja(888 + k * 22, -240 + f * 28, 15, 13, 0x3c6c94);
    }
  }
  p.caja(905, -290, 30, 42, 0xe04838, vert: true);
  p.poli(const [Offset(230, -118), Offset(1010, -104), Offset(1000, -20), Offset(300, -20)], 0x2460a0, vert: true, a: 1.15, z: .7);
  p.poli(const [Offset(288, -38), Offset(1003, -38), Offset(1000, -14), Offset(306, -14)], 0xc03830, vert: true);
  p.linea(const Offset(236, -116), const Offset(1008, -102), 4, p.tono(0xffffff));
  p.bola(300, -84, 10, 10, 0xe8e8e8);
  _grua(p, 470, 0xe8542c);
  _grua(p, 1180, 0x2c7cc0, 1.12);
  // Muelle.
  p.caja(0, -26, 1500, 32, 0xb8b4ac, vert: true, a: 1.15, z: .75);
  for (var x = 20.0; x < 1460; x += 70) {
    p.caja(x, -22, 34, 8, 0xf0c030, a: 1.1, z: .9);
  }
  _contenedores(p, 30, -24, 3, 3);
  _contenedores(p, 760, -24, 4, 2);
  _contenedores(p, 1290, -24, 3, 4);
}

// ---------------- La playa

void _sombrilla(Pincel p, double x, double y, double s, int col) {
  p.linea(Offset(x, y), Offset(x + 2 * s, y - 34 * s), 2 * s, p.tono(0xf0f0f0));
  final r = Rect.fromCenter(center: Offset(x + 2 * s, y - 32 * s), width: 54 * s, height: 34 * s);
  for (var k = 0; k < 6; k++) {
    p.c.drawArc(r, pi + k * pi / 6, pi / 6, true, Paint()..color = p.tono(k.isEven ? col : 0xffffff));
  }
  p.caja(x + 8 * s, y - 9 * s, 24 * s, 4 * s, 0xfff4e0, rad: 2);
  p.caja(x + 8 * s, y - 6 * s, 3 * s, 7 * s, 0xc8b89c);
}

void playa(Pincel p) {
  // Cerrito y hoteles blancos al fondo.
  p.camino(
    Path()
      ..moveTo(820, 0)
      ..cubicTo(1000, -60, 1120, -330, 1330, -300)
      ..cubicTo(1480, -260, 1520, -60, 1600, 0)
      ..close(),
    0x4c9450,
    vert: true,
    a: 1.15,
    z: .8,
  );
  for (var i = 0; i < 90; i++) {
    final x = 1060 + p.r.nextDouble() * 400, y = -p.r.nextDouble() * 160;
    p.c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 34, height: 20), Paint()..color = Color(i.isEven ? 0x40184c28 : 0x4098c850));
  }
  for (final (x, w, h) in const [(930.0, 80.0, 190.0), (1030.0, 110.0, 250.0), (1165.0, 80.0, 215.0), (1270.0, 130.0, 170.0)]) {
    _torre(p, x, w, h, 0xf8f6f0, base: -60, balcon: 0xd8e8f0, piso: 20);
  }
  // Espigón de piedras.
  for (var i = 0; i < 46; i++) {
    p.bola(190 + i * 8.5 + p.r.nextDouble() * 6, -112 - p.r.nextDouble() * 10, 9, 6, 0x9a948c);
  }
  // Arena con su orilla.
  final arena = Path()
    ..moveTo(0, 8)
    ..cubicTo(60, -50, 120, -84, 200, -88)
    ..cubicTo(320, -110, 560, -60, 820, -86)
    ..cubicTo(1050, -104, 1300, -70, 1420, -82)
    ..cubicTo(1500, -80, 1560, -40, 1600, 8)
    ..close();
  p.camino(arena.shift(const Offset(0, -6)), 0xffffff, vert: true, a: 1.2, z: 1);
  p.camino(arena, 0xf6dfa8, vert: true, a: 1.12, z: .92);
  const col = [0xff5050, 0x28a8e0, 0xffc428, 0x48c060, 0xff70b0, 0xff8c30];
  for (final (y, s, n) in const [(-66.0, .55, 28), (-42.0, .8, 20), (-14.0, 1.1, 13)]) {
    for (var i = 0; i < n; i++) {
      _sombrilla(p, 190 + i * 1230 / n + p.r.nextDouble() * 14, y + p.r.nextDouble() * 8, s, col[p.r.nextInt(6)]);
    }
  }
  for (final (x, h, s) in const [(210.0, 190.0, .8), (560.0, 150.0, .62), (700.0, 220.0, .9), (1440.0, 190.0, .8)]) {
    p.c.save();
    p.c.translate(x, -8);
    p.palma(0, h, s);
    p.c.restore();
  }
}

// ---------------- Lo que se derrumbó

/// Escombros a lo largo de la calle, con la maquinaria que ayuda.
void escombrera(Pincel p) {
  _cascote(p, 10, 560, 92, n: 130);
  _cascote(p, 430, 620, 120, n: 160);
  _cascote(p, 900, 480, 84, n: 110);
  for (final (x, w, h, a) in const [(250.0, 150.0, 16.0, -.3), (640.0, 190.0, 18.0, .3), (1060.0, 140.0, 15.0, -.3)]) {
    p.c.save();
    p.c.translate(x, -70);
    p.c.rotate(a);
    p.caja(0, 0, w, h, 0xd4ccbe, vert: true, a: 1.15, z: .65);
    p.c.restore();
  }
  p.c.save();
  p.c.translate(1010, 0);
  _cargador(p);
  p.c.restore();
}

/// Cargador amarillo.
void _cargador(Pincel p) {
  p.poli(const [Offset(0, -64), Offset(82, -70), Offset(100, -30), Offset(0, -26)], 0xf8b820, vert: true);
  p.caja(62, -112, 54, 52, 0xf8b820, rad: 5);
  p.caja(68, -106, 42, 34, 0x6ca0c0, rad: 3);
  p.caja(100, -60, 60, 34, 0xf8b820, rad: 4);
  p.rama(const Offset(120, -56), const Offset(196, -30), 6, 6, 0xd89818);
  p.poli(const [Offset(188, -48), Offset(206, -4), Offset(238, -4), Offset(232, -14), Offset(206, -44)], 0x5a5048);
  for (final x in [36.0, 136.0]) {
    p.bola(x, -27, 28, 28, 0x2a2a2e);
    p.bola(x, -27, 12, 12, 0xf8c840);
  }
}

/// Edificio partido por la mitad: lo que queda en pie, con el corte lleno de placas y cabillas.
void _partido(Pincel p, double w, double h, double alto, int col, int balcon, {double piso = 26}) {
  final bordes = [
    for (var k = 0; k <= 8; k++) Offset(-8 + (w + 16) * k / 8, -h - (alto - h) * (.5 + .5 * sin(k * 1.15 + .6)) * (1 - k / 11) + (k.isOdd ? 16 : -10)),
  ];
  final f = Path()..addPolygon([const Offset(-8, 6), ...bordes, Offset(w + 8, 6)], true);
  p.c.save();
  p.c.clipPath(f);
  _torre(p, 0, w, alto + 40, col, balcon: balcon, piso: piso);
  // Grietas en la fachada.
  for (var i = 0; i < 5; i++) {
    var o = Offset(w * (.1 + .8 * p.r.nextDouble()), -h * p.r.nextDouble());
    for (var k = 0; k < 6; k++) {
      final d = o + Offset((p.r.nextDouble() - .5) * 26, 12 + p.r.nextDouble() * 14);
      p.linea(o, d, 2, const Color(0x99302820));
      o = d;
    }
  }
  p.c.restore();
  // El borde roto: se ven las placas de cada piso y las cabillas.
  for (var k = 0; k < bordes.length - 1; k++) {
    p.linea(bordes[k], bordes[k + 1], 9, p.tono(0x7a7268));
    p.linea(bordes[k] + const Offset(0, -3), bordes[k + 1] + const Offset(0, -3), 3, p.tono(0xd8d0c4));
    final m = Offset.lerp(bordes[k], bordes[k + 1], .5)!;
    for (var q = 0; q < 3; q++) {
      p.linea(m + Offset(q * 7.0, 0), m + Offset(q * 10.0 - 8, -14 - p.r.nextDouble() * 16), 2, p.tono(0x70483a));
    }
    if (k.isEven) p.caja(m.dx - 18, m.dy - 8, 46, 8, 0xc4bcb0, vert: true);
  }
}

/// Torre blanca a la que se le cayó la mitad.
void ruinaTorre(Pincel p) {
  p.c.save();
  p.c.translate(90, 0);
  _partido(p, 210, 250, 470, 0xf4efe4, 0xe0d8cc);
  p.c.restore();
  p.c.save();
  p.c.translate(330, 0);
  _partido(p, 130, 120, 220, 0xe8c8a0, 0xfff4e4);
  p.c.restore();
  _cascote(p, 20, 560, 96, n: 130);
}

/// Edificio amarillo hundido y ladeado.
void ruinaLado(Pincel p) {
  p.c.save();
  p.c.translate(150, 22);
  p.c.rotate(-.1);
  _partido(p, 300, 170, 270, 0xf4b838, 0xc87828);
  p.c.restore();
  p.c.save();
  p.c.translate(470, 16);
  p.c.rotate(.16);
  _partido(p, 170, 120, 200, 0xf0c050, 0xc87828);
  p.c.restore();
  _cascote(p, 30, 420, 70, n: 90, col: const [0xe8b850, 0xd8d0c0, 0xb8b0a4, 0xc88c40]);
  _cascote(p, 360, 380, 92, n: 100, col: const [0xe8b850, 0xd8d0c0, 0xb8b0a4, 0xc88c40]);
}

/// Edificio que se sentó piso sobre piso, con los balcones de ladrillo.
void ruinaLosas(Pincel p) {
  for (var k = 0; k < 9; k++) {
    final y = -24.0 - k * 33, dx = 60 + k * 17 + sin(k * 1.9) * 22, w = 470.0 - k * 31, a = -.06 - k * .022 + sin(k * 2.3) * .04;
    p.c.save();
    p.c.translate(dx + w / 2, y);
    p.c.rotate(a);
    p.caja(-w / 2 + 14, -4, w - 28, 26, 0x3c3632, vert: true, a: 1, z: .7);
    for (var q = -w / 2 + 24; q < w / 2 - 40; q += 74) {
      p.caja(q, -2, 20, 24, 0xb0a898);
    }
    p.caja(-w / 2, -14, w, 13, 0xdcd4c6, vert: true, a: 1.15, z: .7);
    for (final q in [-w / 2 - 12, w / 2 - 40]) {
      p.poli([Offset(q, -26), Offset(q + 52, -26), Offset(q + 48, 4), Offset(q + 4, 4)], 0xb4603c, vert: true, a: 1.2, z: .7);
      p.caja(q - 2, -30, 56, 5, 0xf0e4d0);
    }
    p.c.restore();
  }
  _cascote(p, 10, 660, 74, n: 130);
  p.c.save();
  p.c.translate(600, 0);
  _cargador(p);
  p.c.restore();
}

/// Muelle partido que entra al mar, con su faro al final.
void muelleRoto(Pincel p) {
  // Rocas de la orilla y espuma.
  for (var i = 0; i < 40; i++) {
    p.bola(i * 23.0 + p.r.nextDouble() * 10, -6 - p.r.nextDouble() * 18, 16, 11, i.isEven ? 0x8c847c : 0xa8a098);
  }
  // Pilotes.
  for (var x = 40.0; x < 640; x += 52) {
    final baja = x > 330 ? (x - 330) * .12 : 0.0;
    p.caja(x, -118 + baja, 12, 118 - baja, 0x6c5c4c, a: 1.2, z: .6);
    p.c.drawOval(Rect.fromCenter(center: Offset(x + 6, -14), width: 30, height: 7), Paint()..color = const Color(0x99ffffff));
  }
  // La plataforma: entera hasta la mitad, después se quebró y se hundió.
  p.poli(const [Offset(0, -130), Offset(330, -130), Offset(334, -114), Offset(0, -114)], 0xd8d0c4, vert: true, a: 1.15, z: .7);
  p.poli(const [Offset(350, -128), Offset(520, -100), Offset(522, -86), Offset(348, -112)], 0xc8c0b4, vert: true, a: 1.1, z: .7);
  p.poli(const [Offset(538, -92), Offset(660, -40), Offset(658, -26), Offset(534, -78)], 0xb8b0a4, vert: true, a: 1.05, z: .7);
  for (var x = 10.0; x < 330; x += 36) {
    p.linea(Offset(x, -130), Offset(x, -150), 2.4, p.tono(0xf0f0f0));
  }
  p.linea(const Offset(0, -150), const Offset(330, -150), 3, p.tono(0xf0f0f0));
  for (final (a, b) in const [(Offset(332, -130), Offset(352, -150)), (Offset(340, -118), Offset(354, -96)), (Offset(522, -96), Offset(540, -112))]) {
    p.linea(a, b, 2, p.tono(0x70483a));
  }
  // Rocas y faro.
  for (var i = 0; i < 9; i++) {
    p.bola(720 + i * 18.0, -20 - (i % 3) * 14, 22, 16, 0x8c847c);
  }
  for (var k = 0; k < 6; k++) {
    final y0 = -54.0 - k * 38, w0 = 46 - k * 3.0, w1 = 46 - (k + 1) * 3.0;
    p.poli([Offset(800 - w0 / 2, y0), Offset(800 + w0 / 2, y0), Offset(800 + w1 / 2, y0 - 38), Offset(800 - w1 / 2, y0 - 38)], k.isEven ? 0xf4f4f4 : 0xe03c3c, a: 1.15, z: .7);
  }
  p.caja(782, -314, 36, 26, 0x5c6c7c, rad: 3);
  p.resplandor(800, -300, 40, const Color(0x88fff0a0));
  p.poli(const [Offset(778, -314), Offset(800, -332), Offset(822, -314)], 0xe03c3c);
}

/// Campamento de ayuda: carpas con la cruz rosada, tanque de agua y camión.
void campamento(Pincel p) {
  for (final (x, s) in const [(60.0, 1.0), (240.0, .85), (560.0, 1.0)]) {
    final w = 150 * s, h = 92 * s;
    p.poli([Offset(x, 0), Offset(x + w * .12, -h * .8), Offset(x + w / 2, -h), Offset(x + w * .88, -h * .8), Offset(x + w, 0)], 0xf4f2f0, vert: true, a: 1.12, z: .82);
    p.poli([Offset(x + w * .4, 0), Offset(x + w / 2, -h * .6), Offset(x + w * .6, 0)], 0x6c6464);
    p.c.drawCircle(Offset(x + w / 2, -h * .78), 13 * s, Paint()..color = const Color(0xffffffff));
    cruzRosada(p.c, x + w / 2, -h * .78, 18 * s);
  }
  // Tanque de agua.
  p.caja(420, -96, 70, 76, 0x3c8cd8, vert: true, a: 1.15, z: .75, rad: 8);
  for (final x in [428.0, 476.0]) {
    p.caja(x, -22, 6, 22, 0x707880);
  }
  // Camión con la carga.
  p.caja(720, -86, 120, 64, 0xffffff, a: 1.1, z: .85, rad: 4);
  cruzRosada(p.c, 780, -54, 34);
  p.caja(840, -66, 46, 44, 0xff70b0, rad: 6);
  p.caja(856, -60, 24, 18, 0x6ca0c0, rad: 3);
  for (final x in [748.0, 862.0]) {
    p.bola(x, -18, 17, 17, 0x2a2a2e);
    p.bola(x, -18, 7, 7, 0xc0c4cc);
  }
  // Cajas apiladas.
  for (final (x, y) in const [(620.0, 0.0), (650.0, 0.0), (635.0, -26.0)]) {
    p.caja(x, y - 26, 28, 25, 0xc8a070, vert: true, rad: 2);
  }
}

/// Gran hotel a la orilla, con un ala partida y la otra sentada piso sobre piso.
void hotelRoto(Pincel p) {
  p.c.save();
  p.c.translate(60, 0);
  _partido(p, 260, 300, 520, 0xe8f0f4, 0x58b0d8, piso: 28);
  p.c.restore();
  for (var k = 0; k < 7; k++) {
    final y = -20.0 - k * 30, dx = 370 + k * 10 + sin(k * 2.1) * 14, w = 330.0 - k * 24, a = .05 + k * .02 * (k.isEven ? 1 : -1);
    p.c.save();
    p.c.translate(dx + w / 2, y);
    p.c.rotate(a);
    p.caja(-w / 2 + 10, -4, w - 20, 24, 0x3c3632, vert: true, a: 1, z: .7);
    p.caja(-w / 2, -12, w, 12, 0xe4ecf0, vert: true, a: 1.15, z: .7);
    for (var q = -w / 2 + 16; q < w / 2 - 30; q += 46) {
      p.caja(q, -1, 26, 20, 0x58b0d8, vert: true);
    }
    p.c.restore();
  }
  _cascote(p, 10, 800, 86, n: 150, col: const [0xd8e0e4, 0xc8c0b4, 0x8cbcd8, 0xb8b0a4]);
}

// ---------------- Sobre la calle

/// Centro de acopio: toldo blanco con rayas rosadas, mesa y cajas. Centro en x = 130.
void acopio(Pincel p) {
  for (final x in [26.0, 226.0]) {
    p.caja(x, -150, 8, 150, 0xd8dce0);
  }
  p.caja(34, -150, 192, 148, 0xfff0f4, a: 1.05, z: .86);
  // Repisa con cajas de medicinas.
  for (final (x, y, w, h, k) in const [(52.0, -72.0, 34.0, 26.0, 0xf8f8f8), (90.0, -66.0, 28.0, 20.0, 0x70c8e8), (160.0, -74.0, 36.0, 28.0, 0xf8f8f8), (122.0, -62.0, 34.0, 16.0, 0xffd070)]) {
    p.caja(x, y, w, h, k, vert: true, a: 1.1, z: .8, rad: 2);
    if (k == 0xf8f8f8) cruzRosada(p.c, x + w / 2, y + h / 2, h * .6);
  }
  p.caja(40, -46, 180, 12, 0xffffff, vert: true, rad: 3);
  p.caja(44, -34, 172, 34, rosa, vert: true, a: 1.1, z: .85);
  p.caja(44, -24, 172, 7, 0xffffff);
  // Techo a rayas.
  for (var k = 0; k < 10; k++) {
    final a = 12 + k * 23.6, b = 48 + k * 16.4;
    p.poli([Offset(b, -206), Offset(b + 16.4, -206), Offset(a + 23.6, -150), Offset(a, -150)], k.isEven ? 0xffffff : rosa, vert: true, a: 1.12, z: .9);
    p.c.drawArc(Rect.fromLTWH(a, -161, 23.6, 22), 0, pi, true, Paint()..color = p.tono(k.isEven ? 0xffffff : rosa));
  }
  p.linea(const Offset(130, -206), const Offset(130, -246), 4, p.tono(0xc0c8d0));
  p.bola(130, -236, 25, 25, 0xffffff);
  cruzRosada(p.c, 130, -236, 32);
}

void escombro(Pincel p) {
  _cascote(p, -8, 136, 66, n: 46, base: 66);
  p.poli(const [Offset(8, 8), Offset(64, -2), Offset(112, 10), Offset(108, 22), Offset(60, 12), Offset(10, 22)], 0xd8d0c0, vert: true, a: 1.15, z: .75);
}

void derrumbeTierra(Pincel p) {
  _cascote(p, -8, 136, 66, n: 12, base: 66, col: const [0x8c6c4c, 0x7a5c40]);
  for (final (x, y, r) in const [(24.0, 44.0, 22.0), (60.0, 32.0, 32.0), (98.0, 42.0, 24.0), (44.0, 54.0, 14.0), (82.0, 56.0, 13.0)]) {
    p.bola(x, y, r, r * .9, 0x9a7c5c);
    p.linea(Offset(x - r * .4, y - r * .2), Offset(x + r * .1, y + r * .3), 2, const Color(0x44000000));
  }
  p.copa(58, 6, 34, 9, 0x58a040, 40);
}

void contenedor(Pincel p) => _contenedor(p, 0, 0, 150, 63, 0x2890c8);

/// Placa de un edificio caído que quedó como puente.
void losa(Pincel p) {
  for (final x in [34.0, 336.0]) {
    p.poli([Offset(x, 18), Offset(x + 26, 18), Offset(x + 20, 190), Offset(x + 2, 190)], 0xa8a094, a: 1.1, z: .6);
    p.linea(Offset(x + 10, 40), Offset(x + 16, 90), 2, const Color(0x66302820));
  }
  p.poli(const [Offset(0, 0), Offset(400, 0), Offset(392, 12), Offset(398, 22), Offset(300, 24), Offset(210, 21), Offset(90, 25), Offset(4, 21), Offset(9, 11)], 0xd0c8ba, vert: true, a: 1.15, z: .7);
  for (var x = 12.0; x < 390; x += 22) {
    p.linea(Offset(x, 22), Offset(x + 5, 33 + p.r.nextDouble() * 8), 2, p.tono(0x70483a));
  }
  p.linea(const Offset(2, 1), const Offset(398, 1), 2.4, const Color(0x88ffffff));
  p.poli(const [Offset(60, -1), Offset(84, -1), Offset(78, 16)], 0x8c8478);
}

/// Pasarela de madera.
void pasarela(Pincel p) {
  for (final x in [26.0, 200.0, 362.0]) {
    p.caja(x - 6, 16, 12, 294, 0x8a5c34);
  }
  for (final (a, b) in const [(26.0, 80.0), (362.0, 308.0)]) {
    p.linea(Offset(a, 80), Offset(b, 20), 7, p.tono(0x8a5c34));
  }
  p.caja(0, 12, 400, 10, 0x7a4c28, vert: true);
  for (var k = 0; k < 16; k++) {
    p.caja(k * 25.0, 0, 24, 15, 0xc88c50, vert: true, a: 1.2, z: .75, rad: 2);
  }
}

/// Contenedor colgado de la grúa.
void colgante(Pincel p) {
  for (final x in [30.0, 370.0]) {
    p.linea(Offset(x, 0), const Offset(200, -110), 3, p.tono(0x383c40));
  }
  p.linea(const Offset(200, -110), const Offset(200, -480), 5, p.tono(0x383c40));
  p.caja(180, -122, 40, 20, 0xf0b020, rad: 4);
  _contenedor(p, 0, 0, 400, 56, 0xe86038);
}

// ---------------- El piso

void carretera(Pincel p) {
  p.caja(0, 0, 400, 170, 0x585a60, vert: true, a: 1, z: .5);
  for (final x in [30.0, 230.0]) {
    p.caja(x, 70, 130, 9, 0xfff0d0);
  }
  p.caja(0, 10, 400, 5, 0xf0c030, a: 1, z: 1);
  for (var i = 0; i < 120; i++) {
    final x = 4 + p.r.nextDouble() * 392;
    p.linea(Offset(x, 6), Offset(x + (p.r.nextDouble() - .5) * 8, -4 - p.r.nextDouble() * 9), 2, p.tono(0x5ca844, .7 + p.r.nextDouble() * .5));
  }
}

void muelle(Pincel p) {
  p.caja(0, 26, 400, 144, 0x8c8c90, vert: true, a: 1, z: .5);
  for (var k = 0; k < 4; k++) {
    p.caja(k * 100.0 + 1, 44, 98, 124, 0x7c8088, vert: true, a: 1, z: .55);
  }
  p.caja(0, 0, 400, 28, 0xc8c8c8, vert: true, a: 1.12, z: .8);
  for (var k = 0; k < 10; k++) {
    p.poli([Offset(k * 40.0, 24), Offset(k * 40.0 + 20, 24), Offset(k * 40.0 + 28, 34), Offset(k * 40.0 + 8, 34)], 0xf8c828);
  }
}

void malecon(Pincel p) {
  p.caja(0, 30, 400, 140, 0xe8cc90, vert: true, a: 1.05, z: .6);
  for (var i = 0; i < 70; i++) {
    p.c.drawCircle(Offset(4 + p.r.nextDouble() * 392, 46 + p.r.nextDouble() * 110), 1 + p.r.nextDouble() * 2, Paint()..color = Color(i.isEven ? 0x44a07838 : 0x55fff4d0));
  }
  for (var k = 0; k < 10; k++) {
    p.caja(k * 40.0, 0, 39, 32, const [0x58c0d8, 0xfff4e0][k % 2], vert: true, a: 1.1, z: .85, rad: 3);
  }
  p.caja(0, 0, 400, 6, 0xffffff);
}

/// Calle rajada por el sismo.
void rota(Pincel p) {
  p.caja(0, 0, 400, 170, 0x6c6864, vert: true, a: 1.1, z: .5);
  for (var i = 0; i < 6; i++) {
    var o = Offset(30 + i * 62.0, 0);
    for (var k = 0; k < 5; k++) {
      final d = o + Offset((p.r.nextDouble() - .5) * 34, 10 + p.r.nextDouble() * 18);
      p.linea(o, d, 4 - k * .6, const Color(0xcc241c1c));
      o = d;
    }
  }
  for (final x in [40.0, 250.0]) {
    p.caja(x, 74, 110, 9, 0xe0c060);
  }
  p.linea(Offset.zero, const Offset(400, 0), 3, const Color(0x88e0d8cc));
  for (var i = 0; i < 16; i++) {
    final x = 14 + p.r.nextDouble() * 372, s = 3 + p.r.nextDouble() * 5;
    p.poli([Offset(x - s, 4), Offset(x - s * .4, -s * .6), Offset(x + s * .8, -s * .3), Offset(x + s, 5)], i.isEven ? 0xc8c0b4 : 0xa86c50);
  }
}

/// Rótulo blanco, centrado en x.
void _texto(Pincel p, String t, double x, double y, double tam, {int col = 0xffffff, double ancho = 300, double espacio = 0}) {
  final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center))
    ..pushStyle(TextStyle(
      color: Color(0xff000000 | col),
      fontFamily: 'Segoe UI',
      fontSize: tam,
      fontWeight: FontWeight.w900,
      letterSpacing: espacio,
      height: 1,
      shadows: const [Shadow(color: Color(0x88000000), offset: Offset(1, 1.5))],
    ))
    ..addText(t);
  final g = b.build()..layout(ParagraphConstraints(width: ancho));
  p.c.drawParagraph(g, Offset(x - ancho / 2, y - g.height / 2));
}

/// Torre de bienvenida a la entrada de la costa, como la de la carretera: caja azul arriba,
/// jinete, bandera ondeando y el emblema del bicentenario.
void letreroGuaira(Pincel p) {
  final c = p.c;
  // Base de concreto y matas.
  p.caja(14, -34, 142, 34, 0xb8b4aa, vert: true, a: 1.15, z: .75, rad: 3);
  p.caja(8, -10, 154, 10, 0xd8d4ca, rad: 2);
  for (final (x, k) in const [(6.0, 0x4c9a3c), (150.0, 0x3c8a34), (24.0, 0x5aa844)]) {
    p.copa(x, -14, 22, 14, k, 60);
  }
  // Columna: un poco más ancha abajo, con su lado en sombra.
  final frente = Path()..addPolygon(const [Offset(30, -34), Offset(42, -412), Offset(124, -412), Offset(132, -34)], true);
  final lado = Path()..addPolygon(const [Offset(132, -34), Offset(124, -412), Offset(138, -408), Offset(148, -38)], true);
  c.drawPath(lado, Paint()..color = p.tono(0x8a1418));
  c.drawPath(
    frente,
    Paint()..shader = Gradient.linear(const Offset(30, 0), const Offset(132, 0), [p.tono(0xc41e24), p.tono(0xe8343a, 1.1), p.tono(0xc41e24)], [0, .45, 1]),
  );
  c.save();
  c.clipPath(frente);
  // Bandera ondeando en diagonal: amarillo, azul con estrellas y rojo.
  Path franja(double y0, double alto) => Path()
    ..moveTo(20, y0 + 40)
    ..cubicTo(55, y0 + 10, 95, y0 + 34, 140, y0 - 10)
    ..lineTo(140, y0 - 10 + alto)
    ..cubicTo(95, y0 + 34 + alto, 55, y0 + 10 + alto, 20, y0 + 40 + alto)
    ..close();
  c.drawPath(franja(-320, 40), Paint()..color = p.tono(0xffcf20, 1.05));
  c.drawPath(franja(-280, 44), Paint()..color = p.tono(0x1c3fa8));
  c.drawPath(franja(-236, 40), Paint()..color = p.tono(0xd8202c, .9));
  for (var k = 0; k < 8; k++) {
    final a = pi * (.15 + .7 * k / 7);
    final o = Offset(82 - cos(a) * 30, -246 - sin(a) * 18 + sin(k * .9) * 4);
    c.drawPath(
      Path()..addPolygon([for (var q = 0; q < 10; q++) o + Offset(sin(q * pi / 5), -cos(q * pi / 5)) * (q.isEven ? 4.6 : 2)], true),
      Paint()..color = p.tono(0xffffff),
    );
  }
  // Jinete con la espada en alto, dibujado en líneas claras.
  final linea = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = p.tono(0xfff0e8).withValues(alpha: .85);
  c.drawPath(
    Path()
      // Caballo encabritado.
      ..moveTo(52, -330)
      ..quadraticBezierTo(60, -352, 82, -352)
      ..quadraticBezierTo(98, -356, 104, -376)
      ..lineTo(112, -372)
      ..quadraticBezierTo(108, -356, 100, -346)
      ..moveTo(60, -342)
      ..lineTo(54, -322)
      ..moveTo(92, -350)
      ..lineTo(104, -334)
      ..moveTo(52, -332)
      ..quadraticBezierTo(42, -334, 40, -322)
      // Jinete y espada.
      ..moveTo(78, -354)
      ..lineTo(80, -376)
      ..moveTo(80, -376)
      ..lineTo(96, -398)
      ..moveTo(80, -368)
      ..lineTo(66, -362),
    linea,
  );
  c.drawCircle(const Offset(79, -382), 4.5, linea);
  // Emblema: el arco del monumento y el 200.
  final arco = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..color = p.tono(0xf4f4f0);
  c.drawPath(
    Path()
      ..moveTo(52, -122)
      ..lineTo(52, -158)
      ..quadraticBezierTo(81, -190, 110, -158)
      ..lineTo(110, -122)
      ..moveTo(64, -122)
      ..lineTo(64, -152)
      ..quadraticBezierTo(81, -172, 98, -152)
      ..lineTo(98, -122)
      ..moveTo(46, -158)
      ..lineTo(116, -158),
    arco,
  );
  for (final x in [56.0, 70.0, 92.0, 106.0]) {
    c.drawLine(Offset(x, -186 + (x - 81).abs() * .5), Offset(x, -176 + (x - 81).abs() * .5), arco);
  }
  _texto(p, '200', 81, -106, 38, col: 0x2c5cc8, espacio: -1);
  _texto(p, '200', 80, -107.5, 38, col: 0xffffff, espacio: -1);
  _texto(p, 'BATALLA DE', 81, -80, 11, espacio: .5);
  _texto(p, 'CARABOBO', 81, -66, 13, espacio: .5);
  c.restore();
  // Caja de arriba: azul, con franja tricolor y la bienvenida.
  p.caja(12, -484, 146, 76, 0x1c3a8a, vert: true, a: 1.2, z: .8, rad: 3);
  p.caja(12, -490, 146, 8, 0xffcf20, rad: 2);
  p.caja(12, -484, 146, 4, 0xd8202c);
  p.caja(16, -412, 138, 6, 0x10204c);
  _texto(p, 'Bienvenidos a', 85, -460, 15);
  _texto(p, 'LA GUAIRA', 85, -434, 25, espacio: .5);
}
