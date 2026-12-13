import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_personajes.dart' show miembro;

/// El Parque Zoológico La Guaricha (mundo 8): lugares de fondo, piso, jaulas y animales.
/// Colores vivos de cuento: verdes de selva, dorados de araguaney, naranjas, turquesas y el
/// verde de las casetas del parque. Suelo en y = 0, hacia arriba negativo.

const verdeParque = 0x2f9a52, verdeOscuro = 0x1f6a3a, terracota = 0xc8643c, piedra = 0xb8b0a0;

// ------------------------------------------------------------------ Árboles y plantas

/// Árbol de fondo con copa redonda; [flor] cambia el color de la copa (araguaney, bucare…).
void _arbolFondo(Pincel p, double x, double h, double ancho, int copa, {int tronco = 0x6e5642}) {
  h *= .88;
  p.rama(Offset(x, 4), Offset(x + 6, -h * .55), ancho * .08 + 6, ancho * .05 + 3, tronco);
  p.rama(Offset(x + 4, -h * .45), Offset(x - ancho * .32, -h * .75), ancho * .04 + 2, 2, tronco);
  p.rama(Offset(x + 4, -h * .5), Offset(x + ancho * .34, -h * .78), ancho * .04 + 2, 2, tronco);
  p.copa(x - ancho * .3, -h * .78, ancho * .42, ancho * .3, copa, (ancho * 1.6).round());
  p.copa(x + ancho * .32, -h * .8, ancho * .42, ancho * .3, copa, (ancho * 1.6).round());
  p.copa(x, -h, ancho * .55, ancho * .38, copa, (ancho * 2.2).round());
}

/// Matojo de hojas largas y puntiagudas (como las de la entrada del parque).
void _matojo(Pincel p, double x, double y, double s) {
  for (var k = 0; k < 11; k++) {
    final a = -pi / 2 + (k - 5) * .22 + (p.r.nextDouble() - .5) * .1, l = (60 + p.r.nextDouble() * 40) * s;
    final o = Offset(x, y), e = o + Offset(cos(a), sin(a)) * l, n = Offset(-sin(a), cos(a)) * 6 * s, m = Offset.lerp(o, e, .45)!;
    p.camino(
      Path()
        ..moveTo(o.dx - n.dx, o.dy - n.dy)
        ..quadraticBezierTo(m.dx + n.dx * 1.4, m.dy + n.dy * 1.4, e.dx, e.dy)
        ..quadraticBezierTo(m.dx - n.dx * .4, m.dy - n.dy * .4, o.dx + n.dx, o.dy + n.dy)
        ..close(),
      k.isEven ? 0x3f9a3a : 0x5ab044,
      vert: true,
      a: 1.25,
      z: .7,
    );
  }
}

/// Farol negro de la plaza, con tres globos blancos.
void _farolZoo(Pincel p, double x, [double h = 250]) {
  p.caja(x - 6, -h, 12, h, 0x1c1e24, a: 1.6, z: .7, rad: 3);
  p.caja(x - 14, -18, 28, 18, 0x1c1e24, rad: 3);
  for (final dx in const [-34.0, 0.0, 34.0]) {
    p.linea(Offset(x, -h + 26), Offset(x + dx, -h + 14), 3, p.tono(0x1c1e24));
    p.caja(x + dx - 13, -h - 26, 26, 34, 0xf4f4ec, vert: true, a: 1.2, z: .85, rad: 8);
    p.poli([Offset(x + dx - 16, -h - 26), Offset(x + dx, -h - 40), Offset(x + dx + 16, -h - 26)], 0x1c1e24);
  }
}

/// Matero redondo de concreto (verde con borde blanco) lleno de flores.
void _materoFlores(Pincel p, double x, double rad, int flor) {
  p.caja(x - rad, -34, rad * 2, 34, 0x3aa05a, vert: true, a: 1.15, z: .7, rad: 6);
  p.caja(x - rad - 4, -40, rad * 2 + 8, 10, 0xf2f0e8, vert: true, rad: 5);
  p.copa(x, -58, rad * .8, 22, 0x3f8a36, (rad * 3).round());
  for (var i = 0; i < rad / 4; i++) {
    final o = Offset(x + (p.r.nextDouble() - .5) * rad * 1.5, -52 - p.r.nextDouble() * 30);
    p.bola(o.dx, o.dy, 6, 5.5, flor);
    p.c.drawCircle(o, 2, Paint()..color = p.tono(0xfff4a0));
  }
}

/// Banca de parque.
void _banca(Pincel p, double x) {
  for (final d in const [10.0, 96.0]) {
    p.caja(x + d, -40, 10, 40, 0x3a3e46);
  }
  for (var i = 0; i < 3; i++) {
    p.caja(x, -44 - i * 11, 116, 8, 0xc07a3c, vert: true, rad: 3);
  }
}

/// Personita paseando, sencilla y de colores alegres.
void _visitante(Pincel p, double x, int camisa, int pantalon, {double s = 1, int piel = 0xb07850}) {
  final c = p.c;
  c.save();
  c.translate(x, 0);
  c.scale(s);
  p.caja(-9, -58, 8, 58, pantalon, rad: 3);
  p.caja(2, -58, 8, 58, pantalon, rad: 3);
  p.caja(-12, -104, 24, 50, camisa, rad: 8);
  p.bola(0, -118, 12, 13, piel);
  c.drawArc(const Rect.fromLTWH(-13, -133, 26, 24), pi, pi, true, Paint()..color = p.tono(0x2a1c14));
  c.restore();
}

// ------------------------------------------------------------------ Lugares de fondo

/// La entrada: el letrero blanco de bienvenida, la caseta de techo verde con su festón,
/// matojos de hojas largas y materos.
void guarichaEntrada(Pincel p) {
  for (final (x, h, w, k) in const [(230.0, 470.0, 300.0, 0x3f8a3a), (560.0, 500.0, 340.0, 0x4a9640), (1000.0, 480.0, 320.0, 0x3a8434), (1290.0, 450.0, 300.0, 0x4c9a42)]) {
    _arbolFondo(p, x, h, w, k);
  }
  p.palma(840, 380, .85);
  // La caseta: columnas verdes, rejas oscuras y el techo verde con festón.
  const x0 = 620.0, x1 = 1320.0;
  p.caja(x0, -210, x1 - x0, 210, 0xd8a870, vert: true, a: 1.05, z: .8);
  for (var x = x0 + 120; x < x1 - 120; x += 16) {
    p.linea(Offset(x, -190), Offset(x, -30), 3, p.tono(0x2a2c30));
  }
  for (final x in [x0, x0 + 130, x1 - 160, x1 - 30]) {
    p.caja(x, -210, 30, 210, verdeParque, a: 1.25, z: .7);
  }
  p.caja(x0 + 30, -200, 100, 170, terracota, vert: true);
  for (var y = -196.0; y < -36; y += 14) {
    for (var x = x0 + 34; x < x0 + 126; x += 14) {
      p.c.drawRect(Rect.fromLTWH(x, y, 9, 9), Paint()..color = p.tono(0x8a3a20));
    }
  }
  p.poli(const [Offset(x0 - 60, -205), Offset(x0 + 120, -330), Offset(x1 - 120, -330), Offset(x1 + 60, -205)], 0x3aa860, vert: true, a: 1.25, z: .75);
  for (var k = 0; k < 24; k++) {
    final y = -330 + k * 5.2;
    p.linea(Offset(x0 - 60 + (330 + y) / 125 * 180 + 6, y), Offset(x1 + 60 - (330 + y) / 125 * 180 - 6, y), 1, p.tono(0x2a8048));
  }
  for (var x = x0 - 60; x < x1 + 60; x += 24) {
    p.c.drawArc(Rect.fromLTWH(x, -214, 24, 22), 0, pi, true, Paint()..color = p.tono(0x2a8a48));
  }
  p.caja(x0 - 64, -210, x1 - x0 + 128, 8, 0x1f6a3a);
  // Matero redondo con matojos delante de la caseta.
  p.caja(560, -44, 760, 44, 0x8a8a80, vert: true, a: 1.2, z: .7, rad: 22);
  p.caja(570, -36, 740, 30, 0x4a7a3a, vert: true, rad: 18);
  for (var x = 600.0; x < 1300; x += 70) {
    _matojo(p, x + p.r.nextDouble() * 20, -30, .9 + p.r.nextDouble() * .3);
  }
  // Matero de barro con palmita.
  p.poli(const [Offset(1350, -70), Offset(1410, -70), Offset(1400, -4), Offset(1360, -4)], 0xc0703c, vert: true);
  _matojo(p, 1380, -68, .9);
  // El letrero de bienvenida.
  for (final x in [110.0, 470.0]) {
    p.caja(x, -330, 18, 330, verdeOscuro, a: 1.3, z: .7);
  }
  p.caja(60, -360, 470, 230, verdeParque, vert: true, a: 1.1, z: .85, rad: 8);
  p.caja(72, -348, 446, 206, 0xfafaf4, vert: true, a: 1.05, z: .9, rad: 4);
  p.bola(150, -238, 52, 52, 0x1f4aa8);
  p.bola(150, -238, 45, 45, 0xffd23a);
  p.bola(150, -262, 12, 12, 0x1f4aa8);
  p.poli(const [Offset(126, -205), Offset(132, -244), Offset(168, -244), Offset(174, -205)], 0x1f4aa8);
  p.letrero('BIENVENIDOS AL', 360, -320, 24, 0x1f7a3a);
  p.letrero('PARQUE ZOOLÓGICO', 360, -282, 26, 0x1f7a3a);
  p.letrero('LA', 300, -228, 40, 0x1f7a3a);
  p.letrero('GUARICHA', 360, -178, 46, 0x1f7a3a);
  for (var x = 40.0; x < 560; x += 80) {
    _matojo(p, x, 0, .7 + p.r.nextDouble() * .3);
  }
}

/// La plaza: el gran letrero pintado, materos redondos con flores, faroles y bancas.
void guarichaPlaza(Pincel p) {
  for (final (x, h, w, k) in const [(230.0, 460.0, 300.0, 0x3f8a3a), (520.0, 430.0, 280.0, 0x56a040), (900.0, 470.0, 320.0, 0x3a8434), (1150.0, 440.0, 300.0, 0xe8b820), (1380.0, 470.0, 300.0, 0x4a9640)]) {
    _arbolFondo(p, x, h, w, k);
  }
  // El letrero pintado, sobre dos postes.
  for (final x in [300.0, 590.0]) {
    p.caja(x, -380, 14, 380, 0x2a6a3a, a: 1.3, z: .7);
  }
  final c = p.c;
  final r = const Rect.fromLTWH(180, -470, 540, 200);
  c.drawRRect(RRect.fromRectAndRadius(r.inflate(8), const Radius.circular(10)), Paint()..color = p.tono(0x1f6a3a));
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)));
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [p.tono(0x7cd0ff), p.tono(0xc8f0ff)]));
  p.bola(640, -440, 26, 26, 0xffd23a);
  c.drawPath(
    Path()
      ..moveTo(180, -300)
      ..quadraticBezierTo(330, -360, 470, -310)
      ..quadraticBezierTo(600, -360, 720, -320)
      ..lineTo(720, -270)
      ..lineTo(180, -270)
      ..close(),
    Paint()..color = p.tono(0x5ac040),
  );
  for (final (x, k) in const [(230.0, 0x3a8a34), (690.0, 0x3a8a34)]) {
    p.rama(Offset(x, -270), Offset(x, -330), 6, 4, 0x8a5a30);
    p.copa(x, -350, 34, 30, k, 70);
  }
  c.restore();
  p.letrero('Bienvenidos', 450, -440, 26, 0xffffff);
  p.letrero('al Parque Zoológico', 450, -406, 24, 0xffe060);
  p.letrero('La Guaricha', 450, -350, 46, 0xe03028);
  // Materos de flores, faroles y bancas.
  _materoFlores(p, 920, 70, 0xffc81e);
  _materoFlores(p, 1260, 60, 0xe02c30);
  _materoFlores(p, 120, 50, 0xff8a1e);
  for (final x in [760.0, 1120.0, 1460.0]) {
    _farolZoo(p, x);
  }
  _banca(p, 980);
  _banca(p, 1300);
  _visitante(p, 1080, 0xffd23a, 0x2a3a6a);
  _visitante(p, 1110, 0x1e8fe0, 0x3a2a1a, s: .7, piel: 0xd8a070);
}

/// Mural de colores con animales pintados (sin arcoíris): sol, cerros, guacamaya y tortuga.
void _mural(Pincel p, double x, double w, double h) {
  final c = p.c, r = Rect.fromLTWH(x, -h, w, h);
  p.caja(x - 10, -h - 10, w + 20, h + 10, 0xf2efe4, vert: true);
  c.save();
  c.clipRect(r);
  c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [p.tono(0x8ad8ff), p.tono(0xe8fbff)]));
  p.bola(x + w * .8, -h * .75, 24, 24, 0xffcc22);
  c.drawPath(
    Path()
      ..moveTo(x, -h * .3)
      ..quadraticBezierTo(x + w * .3, -h * .7, x + w * .55, -h * .35)
      ..quadraticBezierTo(x + w * .8, -h * .6, x + w, -h * .3)
      ..lineTo(x + w, 0)
      ..lineTo(x, 0)
      ..close(),
    Paint()..color = p.tono(0x5cc040),
  );
  // Niños y animales pintados.
  for (final (dx, k) in const [(.18, 0xe03028), (.3, 0x1e6fd0), (.42, 0xffb020)]) {
    p.bola(x + w * dx, -h * .28, 9, 14, k);
    p.bola(x + w * dx, -h * .28 - 20, 8, 8, 0xd8a070);
  }
  p.bola(x + w * .64, -h * .22, 20, 12, 0x3a8a3a);
  p.bola(x + w * .66 + 20, -h * .24, 7, 6, 0x8ac058);
  p.bola(x + w * .55, -h * .72, 14, 8, 0xe02828);
  p.poli([Offset(x + w * .55 - 10, -h * .72), Offset(x + w * .55 - 34, -h * .64), Offset(x + w * .55 - 6, -h * .66)], 0x2060e0);
  c.restore();
}

/// La laguna grande con su isla de árboles, la barandilla verde y la bote de pedal.
/// La variante [b] lleva un puentecito de madera y garzas en vez del mural.
void guarichaLaguna(Pincel p, {bool b = false}) {
  final c = p.c;
  for (final (x, h, w, k) in b
      ? const [(230.0, 440.0, 280.0, 0x3f8a3a), (520.0, 480.0, 320.0, 0xff8a1e), (1100.0, 460.0, 300.0, 0x4a9640), (1480.0, 430.0, 300.0, 0x3a8434)]
      : const [(230.0, 470.0, 300.0, 0x3f8a3a), (1300.0, 470.0, 320.0, 0x56a040), (1480.0, 440.0, 280.0, 0x3a8434)]) {
    _arbolFondo(p, x, h, w, k);
  }
  if (!b) {
    p.palma(560, 420, .9);
    p.palma(700, 360, .8);
    _mural(p, 520, 420, 150);
    p.letrero('PARQUE GUARICHA', 730, -128, 20, 0x1f6a3a);
  }
  // Muro de piedra de la otra orilla.
  p.caja(60, -150, 1580, 30, 0xa89c88, vert: true, a: 1.2, z: .75, rad: 14);
  for (var x = 80.0; x < 1620; x += 34) {
    p.linea(Offset(x, -150), Offset(x + 6, -120), 1.4, const Color(0x44000000));
  }
  // El agua: verde esmeralda que refleja los árboles, con destellos.
  final agua = const Rect.fromLTWH(60, -120, 1580, 120);
  c.drawRRect(RRect.fromRectAndCorners(agua, topLeft: const Radius.circular(40), topRight: const Radius.circular(40)), Paint()..shader = Gradient.linear(agua.topCenter, agua.bottomCenter, [p.tono(0x5ab8a0), p.tono(0x2f8a78), p.tono(0x1f6a5a)], [0, .5, 1]));
  for (var k = 0; k < 70; k++) {
    final x = 90 + p.r.nextDouble() * 1500, y = -110 + p.r.nextDouble() * 100;
    p.linea(Offset(x, y), Offset(x + 14 + p.r.nextDouble() * 24, y), 1.6, Color.fromRGBO(220, 255, 240, .25 + p.r.nextDouble() * .4));
  }
  // Reflejos de los árboles.
  for (var x = 100.0; x < 1500; x += 170) {
    c.drawOval(Rect.fromLTWH(x, -100, 120, 26), Paint()..color = p.tono(0x2a7040).withValues(alpha: .35));
  }
  // La isla con su árbol y el bote de pedal.
  c.drawOval(const Rect.fromLTWH(1000, -96, 300, 40), Paint()..color = p.tono(0x5aa840));
  _arbolFondo(p, 1150, 300, 220, b ? 0xe8b820 : 0x3f8a3a);
  final bx = b ? 320.0 : 760.0;
  p.caja(bx, -58, 120, 26, 0x2a78e0, vert: true, rad: 8);
  p.caja(bx + 6, -66, 108, 10, 0xffd23a, rad: 4);
  _visitante(p, bx + 40, 0xe03028, 0x2a3a6a, s: .45);
  _visitante(p, bx + 76, 0xff8a1e, 0x2a3a6a, s: .45, piel: 0xd8a070);
  c.drawOval(Rect.fromLTWH(bx - 10, -38, 140, 10), Paint()..color = const Color(0x40ffffff));
  if (b) {
    // Puentecito de madera y garzas blancas.
    p.caja(700, -170, 380, 14, 0x9a6a3a, vert: true, rad: 4);
    for (var x = 710.0; x < 1080; x += 40) {
      p.caja(x, -210, 6, 44, 0x7a4a24);
    }
    p.caja(700, -214, 380, 6, 0x7a4a24, rad: 3);
    for (final (x, y) in const [(560.0, -60.0), (1480.0, -70.0)]) {
      p.linea(Offset(x, y), Offset(x - 4, y + 34), 2, p.tono(0x2a2a2a));
      p.bola(x, y - 10, 12, 16, 0xffffff);
      p.rama(Offset(x + 4, y - 22), Offset(x + 10, y - 50), 3, 2.4, 0xffffff);
      p.bola(x + 12, y - 54, 6, 5, 0xffffff);
      p.poli([Offset(x + 16, y - 56), Offset(x + 32, y - 52), Offset(x + 16, y - 50)], 0xf0b030);
    }
  }
  // Barandilla verde de la orilla de acá.
  p.caja(40, -36, 1620, 36, 0x8a8a80, vert: true, a: 1.2, z: .6, rad: 10);
  for (var x = 50.0; x < 1660; x += 60) {
    p.caja(x, -92, 6, 58, verdeParque);
  }
  p.caja(44, -94, 1622, 6, verdeParque, rad: 3);
  p.caja(44, -64, 1622, 4, verdeParque, rad: 2);
  for (var x = 30.0; x < 1700; x += 150) {
    _matojo(p, x + p.r.nextDouble() * 40, -30, .6);
  }
}

/// Las jaulas de fondo: la gran jaula redonda del jaguar con base de piedra, cercados de malla
/// y casetas verdes. Todas con la puerta abierta. La variante [b] cambia el orden.
void guarichaJaulas(Pincel p, {bool b = false}) {
  final c = p.c;
  for (final (x, h, w, k) in const [(200.0, 470.0, 300.0, 0x3f8a3a), (760.0, 500.0, 320.0, 0x4a9640), (1300.0, 460.0, 300.0, 0x56a040)]) {
    _arbolFondo(p, b ? 1600 - x : x, h, w, k);
  }
  final jx = b ? 1000.0 : 120.0;
  // Caseta verde con su puerta de reja.
  final kx = b ? 180.0 : 1120.0;
  p.caja(kx, -200, 380, 200, 0x3aa860, vert: true, a: 1.1, z: .75);
  p.caja(kx - 14, -218, 408, 22, 0x2a3a30, rad: 3);
  p.caja(kx + 30, -170, 120, 170, 0x2a2c30);
  for (var x = kx + 36; x < kx + 146; x += 12) {
    p.linea(Offset(x, -166), Offset(x, -4), 2, p.tono(0x5a6068));
  }
  _mural(p, kx + 190, 160, 110);
  // La jaula redonda: base de piedra, malla y techo.
  p.caja(jx, -110, 520, 110, piedra, vert: true, a: 1.15, z: .7, rad: 6);
  for (var y = -100.0; y < 0; y += 24) {
    for (var x = jx + ((y / 24).round().isEven ? 0 : 20); x < jx + 520; x += 40) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 2, y, 36, 20), const Radius.circular(6)), Paint()..color = p.tono(0x9a8e7a, .85 + p.r.nextDouble() * .4));
    }
  }
  final malla = Rect.fromLTWH(jx + 10, -400, 500, 290);
  c.drawRect(malla, Paint()..color = p.tono(0x2a3a30).withValues(alpha: .25));
  for (var x = malla.left; x <= malla.right; x += 14) {
    p.linea(Offset(x, malla.top), Offset(x, malla.bottom), 1.6, p.tono(0x1c2420));
  }
  for (var y = malla.top; y <= malla.bottom; y += 14) {
    p.linea(Offset(malla.left, y), Offset(malla.right, y), 1, p.tono(0x1c2420).withValues(alpha: .6));
  }
  p.caja(jx, -412, 520, 14, 0x1c2420, rad: 4);
  // Puerta abierta (vacía) y el cartel del jaguar.
  p.caja(jx + 360, -300, 70, 190, 0x5a8a6a, vert: true);
  p.poli([Offset(jx + 430, -300), Offset(jx + 480, -312), Offset(jx + 480, -98), Offset(jx + 430, -110)], 0x1c2420);
  p.caja(jx + 120, -330, 110, 80, 0xfafaf4, rad: 4);
  p.letrero('JAGUAR', jx + 175, -312, 18, 0xe03028);
  p.bola(jx + 175, -278, 22, 14, 0xf0a030);
  for (final (dx, dy) in const [(-8.0, -3.0), (6.0, 4.0), (12.0, -5.0)]) {
    p.c.drawCircle(Offset(jx + 175 + dx, -278 + dy), 3, Paint()..color = p.tono(0x3a2010));
  }
  // Cercado de malla del otro lado.
  final fx = b ? 80.0 : 700.0;
  for (var x = fx; x < fx + 360; x += 60) {
    p.caja(x, -170, 8, 170, 0x5a6068);
  }
  for (var x = fx; x < fx + 360; x += 9) {
    p.linea(Offset(x, -160), Offset(x + 9, -8), .8, p.tono(0x6a7078).withValues(alpha: .7));
    p.linea(Offset(x + 9, -160), Offset(x, -8), .8, p.tono(0x6a7078).withValues(alpha: .7));
  }
  p.caja(fx, -16, 360, 16, verdeParque, vert: true);
  for (var x = 40.0; x < 1600; x += 130) {
    _matojo(p, x + p.r.nextDouble() * 30, 0, .55);
  }
}

/// El bosque mágico donde se esconde el mandril: árboles altos de copas doradas, naranjas y
/// verdes, bejucos colgando, flores y lucecitas.
void guarichaBosque(Pincel p) {
  final c = p.c;
  for (final (x, h, w, k) in const [
    (230.0, 520.0, 300.0, 0x3a8434), (420.0, 470.0, 280.0, 0xe8b820), (600.0, 540.0, 340.0, 0x2f7a3a), (880.0, 480.0, 300.0, 0xff8a1e), //
    (1150.0, 530.0, 320.0, 0x3f8a3a), (1420.0, 470.0, 300.0, 0xe8b820), (1580.0, 520.0, 300.0, 0x2f7a3a),
  ]) {
    _arbolFondo(p, x, h, w, k);
  }
  // Bejucos.
  for (var k = 0; k < 16; k++) {
    final x = 40 + k * 105.0 + p.r.nextDouble() * 40, top = -420 - p.r.nextDouble() * 60, l = 140 + p.r.nextDouble() * 160;
    final camino = Path()..moveTo(x, top);
    camino.quadraticBezierTo(x + 20, top + l * .5, x - 6, top + l);
    c.drawPath(camino, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = p.tono(0x3a7a2a));
    for (var q = 0; q < 6; q++) {
      final u = q / 6;
      p.bola(x + 10 * sin(u * pi) - 3 * u, top + l * u, 6, 4, 0x5ab044);
    }
  }
  // Helechos y flores al pie.
  for (var x = 20.0; x < 1700; x += 90) {
    _matojo(p, x + p.r.nextDouble() * 30, 0, .7 + p.r.nextDouble() * .4);
  }
  for (var k = 0; k < 40; k++) {
    final x = p.r.nextDouble() * 1700, y = -10 - p.r.nextDouble() * 40;
    final k2 = const [0xffd23a, 0xff8a1e, 0xffffff, 0xe02c30][k % 4];
    for (var q = 0; q < 5; q++) {
      final a = q * 2 * pi / 5;
      p.bola(x + cos(a) * 5, y + sin(a) * 5, 4.5, 4, k2);
    }
    c.drawCircle(Offset(x, y), 2.4, Paint()..color = p.tono(0xfff0a0));
  }
}

// ------------------------------------------------------------------ Piso

/// Caminería de la plaza: bordillo verde, adoquines terracota y losas de piedra gris.
void pisoZoo(Pincel p) {
  p.caja(0, 0, 400, 170, 0x8a8478, vert: true, a: 1, z: .45);
  for (var f = 0; f < 5; f++) {
    for (var i = -1; i < 6; i++) {
      final x = i * 80.0 + (f.isOdd ? 40 : 0);
      p.caja(x + 1, 52 + f * 24.0, 78, 22, const [0xa8a296, 0xb8b2a6, 0x9a948a][(i + f + 3) % 3], vert: true, rad: 3);
    }
  }
  for (var f = 0; f < 2; f++) {
    for (var i = -1; i < 14; i++) {
      final x = i * 32.0 + (f.isOdd ? 16 : 0);
      p.caja(x + 1, 14 + f * 18.0, 30, 16, const [0xd0703c, 0xc0603a, 0xe08048][(i + f * 2 + 6) % 3], vert: true, rad: 2);
    }
  }
  p.caja(0, 0, 400, 14, verdeParque, vert: true, a: 1.2, z: .7);
  p.linea(const Offset(0, 1), const Offset(400, 1), 2, p.tono(0xbaf0c0).withValues(alpha: .7));
}

// ------------------------------------------------------------------ Jaulas del recorrido

/// Jaula del recorrido, centrada en x = 0 y de 300 de ancho. [frente] dibuja solo los barrotes
/// y la puerta (lo que queda delante de los animales dormidos); si no, el fondo y el techo.
void dibujarJaula(Pincel p, {required bool abierta, required bool frente}) {
  final c = p.c;
  if (!frente) {
    // Interior con sombra suave y paja en el piso.
    c.drawRect(const Rect.fromLTWH(-140, -250, 280, 200), Paint()..shader = Gradient.linear(const Offset(0, -250), const Offset(0, -50), [p.tono(0x2a4a36), p.tono(0x4a6a3a)]));
    for (var k = 0; k < 40; k++) {
      final x = -130 + p.r.nextDouble() * 260, y = -54 - p.r.nextDouble() * 10;
      p.linea(Offset(x, y), Offset(x + 10, y - 3), 2, p.tono(0xe8c860));
    }
    // Techo: cúpula verde con festón.
    p.camino(
      Path()
        ..moveTo(-165, -250)
        ..quadraticBezierTo(-150, -330, 0, -340)
        ..quadraticBezierTo(150, -330, 165, -250)
        ..close(),
      0x3aa860,
      vert: true,
      a: 1.3,
      z: .7,
    );
    for (var x = -165.0; x < 165; x += 22) {
      c.drawArc(Rect.fromLTWH(x, -260, 22, 20), 0, pi, true, Paint()..color = p.tono(0x2a8a48));
    }
    p.caja(-170, -256, 340, 8, verdeOscuro, rad: 3);
    p.bola(0, -346, 12, 12, 0xffd23a);
    return;
  }
  // Base de piedra.
  p.caja(-150, -54, 300, 54, piedra, vert: true, a: 1.15, z: .7, rad: 6);
  for (var y = -48.0; y < 0; y += 16) {
    for (var x = -146.0 + (y.round() ~/ 16).abs() % 2 * 14; x < 140; x += 28) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 25, 13), const Radius.circular(4)), Paint()..color = p.tono(0x9a8e7a, .85 + (x * 7 + y).abs() % 5 * .08));
    }
  }
  // Barrotes (sin los de la puerta).
  for (var x = -138.0; x <= 138; x += 23) {
    if (x > -48 && x < 48) continue;
    p.caja(x - 3, -250, 6, 196, 0x1f4a2a, a: 1.5, z: .6, rad: 2);
  }
  p.caja(-150, -158, 300, 6, 0x1f4a2a, rad: 2);
  // La puerta: cerrada con candado dorado, o abierta de par en par.
  final puerta = <Offset>[];
  if (abierta) {
    puerta.addAll(const [Offset(48, -250), Offset(118, -268), Offset(118, -40), Offset(48, -54)]);
  } else {
    puerta.addAll(const [Offset(-48, -250), Offset(48, -250), Offset(48, -54), Offset(-48, -54)]);
  }
  c.drawPath(Path()..addPolygon(puerta, true), Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7
    ..color = p.tono(0x2a6a3a));
  for (var k = 1; k < 4; k++) {
    final a = Offset.lerp(puerta[0], puerta[1], k / 4)!, b = Offset.lerp(puerta[3], puerta[2], k / 4)!;
    p.linea(a, b, 5, p.tono(0x2a6a3a));
  }
  if (!abierta) {
    p.caja(30, -160, 22, 18, 0xe8b020, rad: 4);
    c.drawArc(const Rect.fromLTWH(33, -172, 16, 20), pi, pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = p.tono(0x9a9aa4));
  }
}

/// Tortuga gigante que nada en la laguna: su caparazón es un escalón. El borde de arriba
/// queda en y = 0 y el centro en [w] / 2.
void dibujarCaparazon(Pincel p, double w, double t) {
  final c = p.c, cx = w / 2;
  for (final s in const [-1.0, 1.0]) {
    final a = sin(t * 4 + s) * .4;
    c.save();
    c.translate(cx + s * w * .42, 16);
    c.rotate(s * (.5 + a));
    p.bola(s * 14, 0, 18, 7, 0x7ab050);
    c.restore();
  }
  p.bola(cx + w / 2 + 18, 10 + sin(t * 2) * 2, 15, 12, 0x8ac058);
  c.drawCircle(Offset(cx + w / 2 + 24, 6 + sin(t * 2) * 2), 2.8, Paint()..color = const Color(0xff1a1008));
  final r = Rect.fromLTRB(-8, 0, w + 8, 46);
  c.drawArc(r.translate(0, -2), pi, pi, true, Paint()..color = p.tono(0x3a6a2a));
  c.drawArc(r.deflate(5), pi, pi, true, Paint()..shader = Gradient.linear(r.topCenter, r.center, [p.tono(0x8ac04a), p.tono(0x4a8a34)]));
  for (var k = 0; k < 4; k++) {
    final x = 10 + k * (w - 20) / 3;
    p.poli([Offset(x - 12, 18), Offset(x - 6, 6), Offset(x + 6, 6), Offset(x + 12, 18), Offset(x, 24)], 0x6aa040);
  }
  p.caja(-6, 18, w + 12, 7, 0xd8c060, rad: 3);
}

/// Tronco flotante: el borde de arriba en y = 0.
void dibujarTroncoFlota(Pincel p, double w) {
  final c = p.c;
  p.caja(0, 0, w, 26, 0x8a5a30, vert: true, a: 1.3, z: .55, rad: 13);
  for (var x = 14.0; x < w - 10; x += 22) {
    p.linea(Offset(x, 4), Offset(x + 12, 6), 2, p.tono(0x5a3a1c));
  }
  c.drawOval(Rect.fromLTWH(w - 12, 1, 16, 24), Paint()..color = p.tono(0xd8a060));
  c.drawOval(Rect.fromLTWH(w - 8, 7, 8, 12), Paint()..color = p.tono(0xa87040));
  p.bola(w * .3, -4, 8, 5, 0x5ab044);
  p.bola(w * .3 + 8, -7, 6, 4, 0x7acc50);
}

/// Cambur que lanza el mandril.
void dibujarCambur(Canvas c) {
  c.drawPath(
    Path()
      ..moveTo(-18, -4)
      ..quadraticBezierTo(0, 16, 18, -6)
      ..quadraticBezierTo(0, 6, -18, -4)
      ..close(),
    Paint()..color = const Color(0xffffd23a),
  );
  c.drawPath(
    Path()
      ..moveTo(-18, -4)
      ..quadraticBezierTo(0, 16, 18, -6),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xffc89a10),
  );
  c.drawCircle(const Offset(-18, -4), 2.6, Paint()..color = const Color(0xff5a3a10));
  c.drawCircle(const Offset(18, -6), 2.2, Paint()..color = const Color(0xff5a3a10));
}

// ------------------------------------------------------------------ Animales

/// Ojos cerrados de dormir: un arquito.
void _ojoDormido(Pincel p, double x, double y, double r) => p.c.drawArc(Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r * 1.4), .2, pi - .4, false, Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2.4
  ..strokeCap = StrokeCap.round
  ..color = const Color(0xff1a1008));

void _ojo(Pincel p, double x, double y, double r, {bool dormido = false, int iris = 0xffc81e}) {
  if (dormido) return _ojoDormido(p, x, y, r);
  p.c.drawCircle(Offset(x, y), r, Paint()..color = const Color(0xffffffff));
  p.c.drawCircle(Offset(x + r * .2, y), r * .62, Paint()..color = Color(0xff000000 | iris));
  p.c.drawCircle(Offset(x + r * .25, y), r * .34, Paint()..color = const Color(0xff120a04));
  p.c.drawCircle(Offset(x, y - r * .35), r * .22, Paint()..color = const Color(0xffffffff));
}

/// Tigre (jaguar) o león caminando, mirando a la derecha, patas en y = 0. Mide ~190 x 120.
/// [paso] es la fase de la caminata, [agazapa] lo baja para saltar y [salto] estira las patas.
void dibujarFelino(Pincel p, {required bool leon, required double paso, double boca = 0, double agazapa = 0, double salto = 0, bool dormido = false}) {
  final c = p.c;
  final pelo = leon ? 0xe0a848 : 0xf0a030, panza = leon ? 0xf6dca0 : 0xfff0d0, oscuro = leon ? 0x8a5a20 : 0x3a2010;
  c.save();
  c.translate(0, agazapa * 14);
  final cuerpoY = -62.0 + agazapa * 6;
  // Cola.
  final cola = Path()
    ..moveTo(-66, cuerpoY - 6)
    ..cubicTo(-100, cuerpoY - 10, -112, cuerpoY - 50 - sin(paso) * 8, -96, cuerpoY - 62);
  c.drawPath(cola, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 10
    ..strokeCap = StrokeCap.round
    ..color = p.tono(pelo, .9));
  if (leon) {
    p.bola(-96, cuerpoY - 64, 9, 11, 0x8a4a18);
  } else {
    c.drawCircle(Offset(-96, cuerpoY - 62), 6, Paint()..color = p.tono(oscuro));
  }
  // Patas: las de atrás más oscuras.
  final alto = -cuerpoY - 12;
  for (final (hx, fase, lejos) in [(-44.0, paso + pi, true), (40.0, paso, true), (-50.0, paso, false), (46.0, paso + pi, false)]) {
    final col = lejos ? (leon ? 0xb88838 : 0xc8822a) : pelo;
    final sw = salto > 0 ? (hx < 0 ? -30.0 : 30.0) * salto : sin(fase) * 16;
    final pie = Offset(hx + sw, -4 - max(0.0, cos(fase)) * 8 * (1 - salto));
    final rod = Offset(hx + sw * .4 + (hx < 0 ? -6 : 6), cuerpoY + alto * .55);
    miembro(p, Offset(hx, cuerpoY + 4), rod, 13, 9, col);
    miembro(p, rod, pie, 9, 8, col);
    p.bola(pie.dx + 4, pie.dy - 2, 11, 7, col);
  }
  // Cuerpo y panza.
  p.bola(0, cuerpoY, 72, 30, pelo);
  p.bola(6, cuerpoY + 14, 52, 13, panza);
  if (!leon) {
    // Rosetas del jaguar.
    for (final (x, y) in const [(-46.0, -8.0), (-26.0, -18.0), (-6.0, -6.0), (14.0, -20.0), (34.0, -8.0), (-36.0, 8.0), (-12.0, 10.0), (22.0, 8.0), (50.0, -18.0)]) {
      c.drawCircle(Offset(x, cuerpoY + y), 6.5, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = p.tono(oscuro));
      c.drawCircle(Offset(x, cuerpoY + y), 2.2, Paint()..color = p.tono(0xa85a18));
    }
  }
  // Cabeza.
  c.save();
  c.translate(76, cuerpoY - 20);
  if (leon) {
    for (var k = 0; k < 14; k++) {
      final a = k / 14 * 2 * pi;
      p.bola(cos(a) * 34 - 4, sin(a) * 32, 16, 16, k.isEven ? 0xa8521c : 0xc0641e);
    }
    p.bola(-4, 0, 36, 34, 0xb85a1c);
  }
  for (final x in const [-14.0, 10.0]) {
    p.bola(x, -24, 10, 10, pelo);
    p.bola(x, -23, 5, 5, 0xf0b8a0);
  }
  p.bola(0, 0, 30, 26, pelo);
  p.bola(18, 10, 17, 12, panza);
  if (!leon) {
    for (final (x, y) in const [(-14.0, -10.0), (-6.0, -18.0), (-20.0, 4.0)]) {
      c.drawCircle(Offset(x, y), 3, Paint()..color = p.tono(oscuro));
    }
  }
  p.poli(const [Offset(26, 2), Offset(36, 2), Offset(31, 9)], 0x5a2a20);
  // Boca: abierta para rugir, con colmillos.
  if (boca > .1) {
    final ab = 12 * boca;
    c.drawOval(Rect.fromLTWH(14, 12, 22, 6 + ab), Paint()..color = const Color(0xff6a1018));
    for (final x in const [18.0, 30.0]) {
      p.poli([Offset(x - 2.5, 12), Offset(x + 2.5, 12), Offset(x, 19)], 0xffffff);
    }
  } else {
    p.linea(const Offset(31, 9), const Offset(31, 15), 2, p.tono(0x5a2a20));
    c.drawArc(const Rect.fromLTWH(22, 11, 18, 8), 0, pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = p.tono(0x5a2a20));
  }
  _ojo(p, 10, -6, 6, dormido: dormido, iris: leon ? 0xd8902a : 0x7ad040);
  if (!dormido) p.linea(const Offset(2, -15), const Offset(16, -13), 3, p.tono(oscuro));
  for (final s in const [-1.0, 1.0]) {
    p.linea(Offset(26, 12), Offset(48, 10 + s * 5), 1.2, const Color(0x88ffffff));
  }
  c.restore();
  c.restore();
}

/// Caimán, mirando a la derecha, panza en y = 0. Mide ~220 x 50. [boca] abre la mandíbula.
void dibujarCaiman(Pincel p, {required double t, double boca = 0, double paso = 0, bool dormido = false}) {
  final c = p.c;
  const piel = 0x4a8a3a, panza = 0xd8d890;
  // Patas cortas.
  for (final (x, f) in [(-40.0, paso), (36.0, paso + pi)]) {
    final o = Offset(x + sin(f) * 8, -2);
    miembro(p, Offset(x, -16), o, 9, 7, 0x3a7030);
    p.bola(o.dx + 4, o.dy, 8, 4, 0x3a7030);
  }
  // Cola que se mece.
  final m = sin(t * 3) * 6;
  p.camino(
    Path()
      ..moveTo(-50, -34)
      ..quadraticBezierTo(-110, -30 + m, -150, -12 + m)
      ..quadraticBezierTo(-110, -6 + m, -50, -4)
      ..close(),
    piel,
    vert: true,
    a: 1.25,
    z: .65,
  );
  // Cuerpo con placas.
  p.bola(0, -20, 62, 20, piel);
  p.bola(4, -8, 50, 8, panza);
  for (var k = 0; k < 9; k++) {
    final x = -120 + k * 22.0;
    final y = x < -50 ? -26 + (x + 50) * -.15 + m * (-x - 50) / 100 : -38.0;
    p.poli([Offset(x - 6, y + 4), Offset(x, y - 6), Offset(x + 6, y + 4)], 0x2f6a28);
  }
  // Cabeza: mandíbula de abajo y hocico de arriba, que se abre.
  c.save();
  c.translate(48, -22);
  p.camino(
    Path()
      ..moveTo(0, 8)
      ..lineTo(80, 12)
      ..quadraticBezierTo(90, 16, 80, 20)
      ..lineTo(0, 20)
      ..close(),
    0x5a9a44,
  );
  c.drawRect(const Rect.fromLTWH(8, 10, 70, 4), Paint()..color = const Color(0xffd86a70));
  c.save();
  c.rotate(-boca * .45);
  p.camino(
    Path()
      ..moveTo(-4, -16)
      ..quadraticBezierTo(30, -20, 86, 2)
      ..quadraticBezierTo(92, 10, 80, 12)
      ..lineTo(0, 12)
      ..close(),
    piel,
    vert: true,
    a: 1.3,
    z: .7,
  );
  for (var x = 14.0; x < 80; x += 10) {
    p.poli([Offset(x, 11), Offset(x + 4, 11), Offset(x + 2, 17)], 0xffffff);
  }
  p.bola(80, -1, 5, 4, 0x3a7030);
  // Ojo saltón.
  p.bola(14, -16, 11, 9, piel);
  if (dormido) {
    _ojoDormido(p, 15, -17, 6);
  } else {
    c.drawCircle(const Offset(15, -17), 6, Paint()..color = const Color(0xffffd830));
    c.drawOval(const Rect.fromLTWH(13.6, -22, 3, 10), Paint()..color = const Color(0xff120a04));
  }
  c.restore();
  c.restore();
}

/// Guacamaya bandera volando, mirando a la derecha, centrada en (0, 0). [ala] de -1 a 1.
void dibujarGuacamayaZoo(Pincel p, {required double ala, bool dormida = false}) {
  final c = p.c;
  // Cola larga roja y azul.
  p.poli(const [Offset(-14, 2), Offset(-70, 18), Offset(-74, 12), Offset(-16, -6)], 0xd82020, vert: true);
  p.poli(const [Offset(-14, 4), Offset(-64, 26), Offset(-66, 20), Offset(-16, -2)], 0x2a5ae0, vert: true);
  void unAla(double f, bool atras) {
    c.save();
    c.translate(-2, -6);
    c.rotate(-ala * .9 * f);
    final s = atras ? .85 : 1.0;
    p.poli([const Offset(0, 0), Offset(-8 * s, -34 * s), Offset(-30 * s, -50 * s), Offset(-34 * s, -40 * s), Offset(-20 * s, -6 * s)], atras ? 0xa81818 : 0xe02828);
    p.poli([Offset(-8 * s, -34 * s), Offset(-30 * s, -50 * s), Offset(-28 * s, -38 * s), Offset(-12 * s, -24 * s)], 0xffd020);
    p.poli([Offset(-30 * s, -50 * s), Offset(-40 * s, -60 * s), Offset(-44 * s, -48 * s), Offset(-34 * s, -40 * s)], 0x2060e0);
    c.restore();
  }

  unAla(1, true);
  p.bola(0, 0, 22, 13, 0xe02828);
  p.bola(20, -8, 13, 12, 0xe02828);
  c.drawOval(const Rect.fromLTWH(20, -14, 12, 11), Paint()..color = p.tono(0xfaf4ec));
  // Pico curvo.
  p.camino(
    Path()
      ..moveTo(30, -14)
      ..quadraticBezierTo(46, -16, 42, 2)
      ..quadraticBezierTo(38, -6, 30, -2)
      ..close(),
    0xf2ece0,
  );
  p.poli(const [Offset(30, -2), Offset(38, -2), Offset(32, 4)], 0x2a2420);
  if (dormida) {
    _ojoDormido(p, 26, -10, 3);
  } else {
    c.drawCircle(const Offset(26, -10), 3, Paint()..color = const Color(0xffffe060));
    c.drawCircle(const Offset(26.5, -10), 1.7, Paint()..color = const Color(0xff120a04));
  }
  unAla(1, false);
}

/// Tortuga caminando, mirando a la derecha, patas en y = 0. Mide ~110 x 56.
/// [concha] esconde la cabeza y las patas.
void dibujarTortuga(Pincel p, {required double paso, double concha = 0, bool dormida = false}) {
  final c = p.c;
  final fuera = 1 - concha;
  if (fuera > .05) {
    for (final (x, f) in [(-26.0, paso), (22.0, paso + pi)]) {
      p.bola(x + sin(f) * 5 * fuera, -8 + 6 * concha, 11, 10 * fuera + 2, 0x8ac058);
    }
    p.poli([Offset(-40, -16), Offset(-54 * fuera - 40 * concha, -10), Offset(-40, -8)], 0x8ac058);
    c.save();
    c.translate(-14 * concha, 6 * concha);
    p.rama(const Offset(30, -22), const Offset(46, -34), 9, 8, 0x8ac058);
    p.bola(52, -38, 15, 12, 0x8ac058);
    if (dormida) {
      _ojoDormido(p, 58, -42, 3.5);
    } else {
      c.drawCircle(const Offset(58, -42), 4, Paint()..color = const Color(0xff1a1008));
      c.drawCircle(const Offset(59, -43.5), 1.3, Paint()..color = const Color(0xffffffff));
    }
    c.drawArc(const Rect.fromLTWH(52, -36, 12, 7), 0, pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xff3a5a20));
    c.restore();
  }
  final r = const Rect.fromLTRB(-48, -58, 48, 2);
  c.drawArc(r.inflate(3), pi, pi, true, Paint()..color = p.tono(0x3a5a24));
  c.drawArc(r, pi, pi, true, Paint()..shader = Gradient.linear(r.topCenter, r.center, [p.tono(0xa8c858), p.tono(0x5a8a34)]));
  for (final (x, y) in const [(-26.0, -18.0), (0.0, -24.0), (26.0, -18.0), (-12.0, -42.0), (12.0, -42.0)]) {
    p.poli([Offset(x - 11, y), Offset(x - 6, y - 9), Offset(x + 6, y - 9), Offset(x + 11, y), Offset(x + 6, y + 8), Offset(x - 6, y + 8)], 0x7aa848, vert: true, a: 1.25, z: .8);
  }
  p.caja(-50, -10, 100, 8, 0xd8b058, rad: 4);
}

/// El mandril, mirando a la derecha, pies en y = 0, ~120 de alto.
/// [pose]: 0 sentado, 1 brincando (brazos y patas estirados), 2 corriendo en cuatro patas,
/// 3 cansado. [lanza] de 0 a 1 levanta el brazo con el cambur.
void dibujarMandril(Pincel p, {required double t, int pose = 0, double boca = 0, double lanza = 0, bool dormido = false, bool furia = false}) {
  final c = p.c;
  // Mandril blanco: pelaje claro con sombra gris perla, manos oscuras y el trasero rojo.
  const pelo = 0xf4f1ea, pecho = 0xffffff, cara = 0x4a3c3a, sombra = 0x8a8478;
  final res = pose == 3 ? sin(t * 8) * 2 : 0.0;
  // Cola cortita.
  p.rama(const Offset(-20, -40), Offset(-34, -30 + sin(t * 3) * 4), 5, 4, pelo);
  // Patas.
  final List<(Offset, Offset, Offset)> patas = switch (pose) {
    1 => [(const Offset(-8, -34), const Offset(-30, -18), const Offset(-44, -8)), (const Offset(8, -34), const Offset(26, -16), const Offset(40, -6))],
    2 => [(const Offset(-14, -40), Offset(-22, -20 + sin(t * 14) * 6), Offset(-18 + sin(t * 14) * 10, 0)), (const Offset(14, -40), Offset(20, -20 - sin(t * 14) * 6), Offset(22 - sin(t * 14) * 10, 0))],
    _ => [(const Offset(-8, -30), const Offset(-22, -14), const Offset(-10, 0)), (const Offset(8, -30), const Offset(24, -14), const Offset(16, 0))],
  };
  for (final (a, b, d) in patas) {
    miembro(p, a, b, 9, 7, pelo);
    miembro(p, b, d, 7, 6, pelo);
    p.bola(d.dx + 4, d.dy - 2, 8, 4, cara);
  }
  // Cuerpo.
  c.save();
  if (pose == 2) {
    c.translate(0, 10);
    c.rotate(.5);
  }
  // Contorno suave para que el pelaje blanco no se pierda contra el cielo.
  c.drawOval(Rect.fromCenter(center: Offset(0, -54 + res), width: 52, height: 60), Paint()..color = p.tono(sombra).withValues(alpha: .55));
  p.bola(0, -54 + res, 24, 28, pelo);
  p.bola(8, -50 + res, 13, 18, pecho);
  // Brazo de atrás.
  miembro(p, const Offset(-6, -66), Offset(pose == 1 ? -40 : -18, pose == 1 ? -98 : -34), 7, 6, pelo);
  // El trasero rojo, bien visible atrás (encima del brazo de atrás).
  p.bola(-21, -34 + res, 14, 16, 0xe8203a);
  p.bola(-24, -38 + res, 6, 8, 0xff7070);
  p.linea(Offset(-15, -46 + res), Offset(-14, -22 + res), 1.8, p.tono(0xa01020));
  // Cabeza.
  c.save();
  c.translate(10, -92 + res);
  p.poli(const [Offset(-16, -8), Offset(-6, -30), Offset(4, -12)], 0xd2cec2);
  c.drawOval(const Rect.fromLTWH(-21.5, -18.5, 39, 37), Paint()..color = p.tono(sombra).withValues(alpha: .55));
  p.bola(-2, 0, 18, 17, pelo);
  // Barba blanca.
  p.bola(10, 16, 12, 9, 0xfff6e0);
  // Hocico largo: mejillas azules con surcos y la raya roja de la nariz.
  final hocico = Path()
    ..moveTo(4, -10)
    ..quadraticBezierTo(30, -8, 36, 6)
    ..quadraticBezierTo(30, 16, 6, 14)
    ..close();
  p.camino(hocico, 0x3a6ad8, vert: true, a: 1.3, z: .75);
  for (var k = 0; k < 3; k++) {
    p.linea(Offset(10 + k * 6.0, -2 + k * 1.0), Offset(14 + k * 6.0, 12), 1.6, p.tono(0x8ab0ff));
  }
  p.caja(6, -12, 30, 7, furia ? 0xff2020 : 0xe02828, rad: 3);
  p.bola(36, -6, 5, 4.5, 0xff3a30);
  if (boca > .1) {
    c.drawOval(Rect.fromLTWH(12, 10, 18, 4 + 8 * boca), Paint()..color = const Color(0xff5a1018));
    for (final x in const [16.0, 25.0]) {
      p.poli([Offset(x - 2, 10), Offset(x + 2, 10), Offset(x, 17)], 0xffffff);
    }
  }
  _ojo(p, 2, -8, 4.2, dormido: dormido, iris: furia ? 0xff6020 : 0xf0a020);
  if (!dormido) p.linea(const Offset(-6, -14), const Offset(10, -13), 3, p.tono(0x2a1a10));
  if (pose == 3 && !dormido) {
    // Cansado: la lengua afuera.
    p.bola(22, 16, 5, 6, 0xff7080);
  }
  c.restore();
  // Brazo de adelante (el que lanza).
  final mano = pose == 1 ? const Offset(38, -104) : Offset.lerp(const Offset(22, -30), const Offset(18, -118), lanza)!;
  final codo = pose == 1 ? const Offset(26, -84) : Offset.lerp(const Offset(22, -48), const Offset(30, -92), lanza)!;
  miembro(p, const Offset(10, -68), codo, 7, 6, pelo);
  miembro(p, codo, mano, 6, 5, pelo);
  if (lanza > .2 && !dormido) {
    c.save();
    c.translate(mano.dx, mano.dy - 10);
    dibujarCambur(c);
    c.restore();
  }
  p.bola(mano.dx, mano.dy, 6, 5, cara);
  c.restore();
}
