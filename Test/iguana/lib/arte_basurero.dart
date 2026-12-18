import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_personajes.dart' show Pincelito, miembro;
import 'arte_sanfernando.dart' show rotulo;

/// Lo del mundo 13 que no son lugares: el camión del aseo, las bolsas y pilas de basura, el
/// tapabocas y los guantes del jugador, y el Zamurote. Suelo en y = 0.

/// Azul de los guantes de látex, y del tapabocas.
const azulLatex = 0x4ab4f0, azulTapabocas = 0x8ad4f4;

Paint _raya(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

// ---------------------------------------------------------------- El equipo de aseo

/// El tapabocas, sobre la cara del héroe: tapa la nariz y la boca, con pliegues y su liga.
void dibujarTapabocas(Pincel p) {
  final c = p.c;
  final tela = Path()
    ..moveTo(-1.5, -106.5)
    ..quadraticBezierTo(11, -104.5, 19.6, -109.6)
    ..quadraticBezierTo(25.5, -108.4, 29.6, -105)
    ..lineTo(30, -97)
    ..quadraticBezierTo(26, -87.5, 16, -86.5)
    ..quadraticBezierTo(5, -87.5, -1, -96.5)
    ..close();
  // La liga, hasta la oreja.
  c
    ..drawLine(const Offset(-1, -105.5), const Offset(-7.5, -111), _raya(const Color(0xfff4fbff), 1.6))
    ..drawLine(const Offset(0, -96.5), const Offset(-7, -105), _raya(const Color(0xfff4fbff), 1.6));
  c.drawPath(tela, Paint()..shader = Gradient.linear(const Offset(26, -108), const Offset(2, -88), [p.tono(0xd4f2ff, 1.1), p.tono(azulTapabocas, 1.1), p.tono(azulTapabocas, .78)], const [0, .4, 1]));
  c.save();
  c.clipPath(tela);
  for (final y in [-101.6, -97.4, -93.2]) {
    c.drawPath(
      Path()
        ..moveTo(-2, y + 1)
        ..quadraticBezierTo(14, y + 3.6, 31, y - 1),
      _raya(const Color(0x66206c94), 1.2),
    );
    c.drawPath(
      Path()
        ..moveTo(-2, y + 2.2)
        ..quadraticBezierTo(14, y + 4.8, 31, y + .2),
      _raya(const Color(0x77ffffff), .9),
    );
  }
  c.restore();
  c.drawPath(tela, _raya(const Color(0x99ffffff), 1.3));
}

/// Guante de látex: cubre toda la mano y la muñeca.
void dibujarGuanteLatex(Pincel p, Offset o, double rx, double ry, double giro, double sombra) {
  final col = Pincelito.oscuro(azulLatex, sombra), u = Offset(cos(giro), sin(giro));
  miembro(p, o - u * 9, o - u * 4, rx * .98, rx * .9, Pincelito.oscuro(col, .88));
  p.bola(o.dx, o.dy, rx * 1.12, ry * 1.12, col);
  p.bola(o.dx + u.dx * rx * .7, o.dy + u.dy * rx * .7 + 1, rx * .62, ry * .6, col);
  p.c.drawCircle(o + Offset(-rx * .3, -ry * .45), rx * .2, Paint()..color = const Color(0xaaffffff));
}

// ---------------------------------------------------------------- La basura

const _plasticos = [0x2c2c34, 0xe8e8ec, 0x9a6a54, 0x3a78c8];

/// Una bolsa de basura amarrada, de unos 56 de ancho. [forma] 0 a 3 cambia el color.
void dibujarBolsa(Pincel p, int forma) {
  final c = p.c, col = _plasticos[forma % 4], r = Random(forma + 3);
  final cuerpo = Path()
    ..moveTo(-5, -42)
    ..cubicTo(-20, -40, -32, -22, -28, -8)
    ..cubicTo(-26, 2, -12, 1, 0, 1)
    ..cubicTo(14, 1, 27, 2, 28, -10)
    ..cubicTo(30, -26, 18, -40, 5, -42)
    ..close();
  c.drawPath(cuerpo, Paint()..shader = Gradient.radial(const Offset(-9, -30), 46, [p.tono(col, 1.6), p.tono(col, 1.02), p.tono(col, .5)], const [0, .45, 1]));
  c.save();
  c.clipPath(cuerpo);
  // Arrugas que salen del nudo, y bultos.
  for (var k = 0; k < 8; k++) {
    final a = .35 + k * .34, l = 20 + r.nextDouble() * 18;
    final e = Offset(cos(a) * l * 1.1, -40 + sin(a) * l);
    c.drawPath(
      Path()
        ..moveTo(0, -41)
        ..quadraticBezierTo(e.dx * .4 + 3, -40 + (e.dy + 40) * .6, e.dx, e.dy),
      _raya(Color(k.isEven ? 0x40ffffff : 0x50000000), 1.8),
    );
  }
  c.drawOval(const Rect.fromLTWH(-21, -28, 9, 13), Paint()..color = const Color(0x50ffffff));
  c.restore();
  // El nudo con sus dos orejas.
  for (final s in [-1.0, 1.0]) {
    p.poli([const Offset(0, -41), Offset(s * 13, -54), Offset(s * 5, -56), Offset(s * 1, -47)], col, vert: true, a: 1.5, z: .8);
  }
  p.bola(0, -42, 5, 4, Pincelito.oscuro(col, .8));
}

/// Un montón de basura suelta de [w] x [alto]: bolsas, cajas, botellas, conchas y cauchos.
/// [tupida]: no se ve la tierra de abajo (los cerros del basurero).
void dibujarMonton(Pincel p, double w, double alto, int semilla, {bool tupida = false}) {
  final c = p.c, r = Random(semilla);
  double tope(double u) => pow(sin(pi * u.clamp(0.0, 1.0)), .55).toDouble();
  final base = Path()..moveTo(0, 2);
  for (var k = 0; k <= 16; k++) {
    base.lineTo(w * k / 16, -alto * .82 * tope(k / 16) - r.nextDouble() * 5);
  }
  base
    ..lineTo(w, 2)
    ..close();
  c.drawPath(base, Paint()..shader = Gradient.linear(Offset(0, -alto), Offset.zero, [p.tono(0x7a6a50), p.tono(0x4a4034)]));
  final n = (w * alto / 620).round().clamp(10, tupida ? 420 : 130);
  for (var k = 0; k < n; k++) {
    // De arriba (atrás) hacia abajo (adelante).
    final u = .06 + r.nextDouble() * .88, f = k / n, y = -alto * tope(u) * (1 - f) * .86, e = .48 + r.nextDouble() * .34;
    c
      ..save()
      ..translate(w * u, min(0, y + 8))
      ..rotate((r.nextDouble() - .5) * .7)
      ..scale(e);
    switch (k % 9) {
      case 1 || 6:
        p.caja(-24, -32, 48, 33, 0xc89860, vert: true, a: 1.2, z: .72);
        p.poli(const [Offset(-24, -32), Offset(-32, -44), Offset(-2, -40), Offset(0, -32)], 0xe0b47c);
        c.drawRect(const Rect.fromLTWH(-4, -32, 8, 33), Paint()..color = const Color(0x55f4e4b8));
      case 3:
        p.caja(-6, -34, 12, 34, [0x58b8a0, 0xe8e8f0, 0x48a048][k % 3], rad: 4, a: 1.4);
        p.caja(-3, -42, 6, 9, 0xd83a3a, rad: 1);
      case 4:
        c.drawOval(const Rect.fromLTWH(-30, -22, 60, 24), _raya(p.tono(0x2c2a2c), 13));
        c.drawOval(const Rect.fromLTWH(-34, -25, 60, 24), _raya(const Color(0x40ffffff), 2));
      case 7:
        // Concha de cambur y papeles.
        for (final a in [-1.0, 0.0, 1.0]) {
          p.rama(const Offset(0, -10), Offset(a * 20, -1), 4, 2, 0xf0d040);
        }
        p.poli(const [Offset(14, -18), Offset(34, -22), Offset(36, -6), Offset(16, -4)], 0xf4f4f0);
      default:
        dibujarBolsa(p, r.nextInt(4));
    }
    c.restore();
  }
}

/// Caja de cartón llena de basura, de 62 x 62: se puede parar uno encima.
void dibujarCajaBasura(Pincel p) {
  final c = p.c;
  p.caja(0, -58, 62, 58, 0xcc9a5c, vert: true, a: 1.15, z: .7, rad: 2);
  c.drawRect(const Rect.fromLTWH(26, -58, 10, 58), Paint()..color = const Color(0x66f8ecc8));
  for (final y in [-42.0, -14.0]) {
    p.linea(Offset(4, y), Offset(58, y), 1.2, const Color(0x33402008));
  }
  // La basura que asoma, a ras de la tapa.
  p.bola(14, -58, 12, 7, 0x2c2c34);
  p.bola(44, -58, 13, 6, 0xe8e8ec);
  p.bola(30, -59, 8, 5, 0x58a848);
  p.poli(const [Offset(-7, -55), Offset(0, -62), Offset(20, -59), Offset(16, -52)], 0xe0b47c);
  p.poli(const [Offset(69, -55), Offset(62, -62), Offset(42, -59), Offset(46, -52)], 0xe0b47c);
  c.drawRect(const Rect.fromLTWH(0, -58, 62, 58), _raya(const Color(0x88502c10), 1.8));
}

/// El contenedor verde del aseo, rebosado, de 190 x 96.
void dibujarContenedor(Pincel p) {
  final c = p.c;
  // La basura que rebosa, detrás del borde.
  for (final (x, y, f) in const [(26.0, -80.0, 0), (62.0, -82.0, 2), (100.0, -80.0, 1), (136.0, -82.0, 0), (164.0, -79.0, 3)]) {
    c
      ..save()
      ..translate(x, y + 18)
      ..scale(.72);
    dibujarBolsa(p, f);
    c.restore();
  }
  p.poli(const [Offset(0, -84), Offset(190, -84), Offset(178, -10), Offset(12, -10)], 0x5aa83a, vert: true, a: 1.2, z: .6);
  for (final x in [34.0, 78.0, 122.0, 156.0]) {
    p.caja(x - 5, -80, 10, 68, 0x4c9432, a: 1.3, z: .7);
  }
  // Óxido y la pinta morada, como en la foto.
  for (var k = 0; k < 16; k++) {
    final o = Offset(14 + p.r.nextDouble() * 160, -22 - p.r.nextDouble() * 50);
    c.drawOval(Rect.fromCenter(center: o, width: 5 + p.r.nextDouble() * 14, height: 3 + p.r.nextDouble() * 12), Paint()..color = const Color(0x66783c18));
  }
  c.drawPath(
    Path()
      ..moveTo(52, -26)
      ..quadraticBezierTo(46, -66, 66, -60)
      ..quadraticBezierTo(76, -40, 58, -40)
      ..quadraticBezierTo(80, -20, 92, -58)
      ..quadraticBezierTo(100, -18, 112, -50),
    _raya(const Color(0xccb8a0f0), 5),
  );
  p.caja(-6, -92, 202, 11, 0x6cbc48, vert: true, a: 1.3, z: .7, rad: 3);
  for (final x in [26.0, 164.0]) {
    p.bola(x, -5, 9, 9, 0x2a2a2e);
    p.bola(x, -5, 4, 4, 0x9a9aa0);
  }
}

// ---------------------------------------------------------------- El camión

/// El camión del aseo, mirando a la derecha, centrado: de -232 a 232, techo en -172. Aquí va lo
/// que queda detrás de la bolsa que entra: el fondo de la tolva.
void dibujarTolvaFondo(Pincel p) {
  p.poli(const [Offset(-224, -112), Offset(-108, -150), Offset(-108, -34), Offset(-206, -34)], 0x2c3a30, a: .8, z: .55);
  p.caja(-118, -150, 12, 116, 0x1c2420);
}

/// La placa que empuja la basura hacia adentro. [u] de 0 (arriba) a 1 (abajo).
void dibujarPlacaTolva(Pincel p, double u) {
  p.c
    ..save()
    ..translate(-114, -146)
    ..rotate(.25 + u * .85);
  p.caja(-8, 0, 15, 84, 0x9aa4a0, a: 1.2, z: .6, rad: 2);
  for (var y = 10.0; y < 80; y += 14) {
    p.linea(Offset(-7, y), Offset(6, y), 2, const Color(0x55000000));
  }
  p.c.restore();
}

/// La carrocería, la cabina y el costado de la tolva (lo que va delante de la basura).
void dibujarCamionAseo(Pincel p) {
  final c = p.c;
  const verde = 0x4ab844, blanco = 0xf6f8f6;
  // Chasis y guardafangos.
  p.caja(-206, -42, 420, 16, 0x2e3236, vert: true);
  p.caja(30, -48, 66, 26, 0x4a5056, rad: 4);
  p.caja(38, -30, 50, 8, 0xc8b030);
  // El costado de la tolva, con franjas de seguridad.
  final costado = Path()
    ..moveTo(-230, -96)
    ..lineTo(-224, -112)
    ..lineTo(-196, -112)
    ..quadraticBezierTo(-168, -104, -150, -130)
    ..lineTo(-118, -172)
    ..lineTo(-104, -172)
    ..lineTo(-104, -32)
    ..lineTo(-204, -32)
    ..quadraticBezierTo(-228, -36, -230, -64)
    ..close();
  p.camino(costado, verde, vert: true, a: 1.3, z: .62);
  c.save();
  c.clipPath(costado);
  for (var k = 0; k < 9; k++) {
    final x = -240 + k * 22.0;
    c.drawPath(Path()..addPolygon([Offset(x, -50), Offset(x + 11, -50), Offset(x + 1, -32), Offset(x - 10, -32)], true), Paint()..color = Color(k.isEven ? 0xffd83028 : 0xfff4f4f0));
  }
  c.restore();
  c.drawPath(costado, _raya(p.tono(0x2c7a30), 3));
  c.drawLine(const Offset(-226, -110), const Offset(-196, -110), _raya(const Color(0xffe8f4e0), 4));
  // Pistón y el estribo donde se paran los del aseo.
  p.linea(const Offset(-184, -62), const Offset(-126, -142), 9, p.tono(0x3a4246));
  p.linea(const Offset(-168, -84), const Offset(-130, -137), 5, p.tono(0xd8e0e4));
  p.caja(-236, -30, 46, 7, 0x3a3e42);
  p.caja(-222, -78, 12, 17, 0xff3a28, rad: 3);
  // La caja compactadora, blanca, con su lema.
  p.caja(-106, -172, 214, 134, blanco, vert: true, a: 1.12, z: .84, rad: 5);
  c.save();
  c.clipRect(const Rect.fromLTWH(-106, -72, 214, 34));
  // Cuadros verdes, como los del camión de la foto.
  for (var f = 0; f < 3; f++) {
    for (var k = 0; k < 19; k++) {
      c.drawRect(Rect.fromLTWH(-106 + k * 11.5, -72 + f * 11.5, 11.5, 11.5), Paint()..color = p.tono((f + k).isEven ? 0x58c850 : 0x9ae07a));
    }
  }
  c.restore();
  for (final (t, y) in const [('Cuidemos', -150.0), ('nuestra ciudad,', -129.0), ('nuestro orgullo.', -108.0)]) {
    rotulo(c, t, 2, y, 19, const Color(0xff20282c), espacio: 0);
  }
  rotulo(c, 'ASEO URBANO', 2, -85, 12.5, const Color(0xff2c8a34), espacio: 2);
  c.drawLine(const Offset(-104, -170), const Offset(106, -170), _raya(const Color(0xffffffff), 4));
  p.caja(-106, -172, 8, 134, 0xd0d6d2);
  p.caja(100, -172, 8, 134, 0xd0d6d2);
  // La cabina.
  final cabina = Path()
    ..moveTo(114, -34)
    ..lineTo(114, -160)
    ..quadraticBezierTo(114, -171, 125, -171)
    ..lineTo(196, -171)
    ..quadraticBezierTo(208, -170, 213, -156)
    ..lineTo(226, -96)
    ..lineTo(228, -34)
    ..close();
  p.camino(cabina, blanco, vert: true, a: 1.12, z: .8);
  c.save();
  c.clipPath(cabina);
  for (var f = 0; f < 4; f++) {
    for (var k = 0; k < 10; k++) {
      c.drawRect(Rect.fromLTWH(114 + k * 11.5, -80 + f * 11.5, 11.5, 11.5), Paint()..color = p.tono((f + k).isEven ? 0x58c850 : 0x9ae07a));
    }
  }
  // Parabrisas visto de lado.
  c.drawPath(Path()..addPolygon(const [Offset(198, -164), Offset(232, -164), Offset(232, -100), Offset(212, -100)], true), Paint()..color = const Color(0xff24384a));
  c.restore();
  final vidrio = Path()..addPolygon(const [Offset(128, -158), Offset(188, -158), Offset(200, -104), Offset(128, -104)], true);
  c.drawPath(vidrio, Paint()..shader = Gradient.linear(const Offset(130, -158), const Offset(196, -104), const [Color(0xffb8e4f8), Color(0xff4a88a8), Color(0xff2c5068)], const [0, .5, 1]));
  // El chofer, con su gorra y tapabocas.
  c.save();
  c.clipPath(vidrio);
  p.bola(166, -100, 22, 18, 0x3a9a44);
  p.bola(168, -126, 12, 13, 0xc8906a);
  p.caja(168, -125, 13, 10, azulTapabocas, rad: 3);
  p.camino(
    Path()
      ..moveTo(155, -130)
      ..quadraticBezierTo(158, -146, 171, -143)
      ..lineTo(189, -132)
      ..close(),
    0x2c8a34,
  );
  c.drawCircle(const Offset(174, -129), 1.7, Paint()..color = const Color(0xff101010));
  c.restore();
  c.drawPath(vidrio, _raya(p.tono(0x30383c), 3));
  c.drawPath(Path()..addPolygon(const [Offset(134, -156), Offset(150, -156), Offset(138, -106), Offset(130, -106)], true), Paint()..color = const Color(0x44ffffff));
  p.linea(const Offset(120, -96), const Offset(120, -40), 1.6, const Color(0x55000000));
  p.linea(const Offset(204, -96), const Offset(207, -40), 1.6, const Color(0x55000000));
  p.caja(126, -90, 14, 5, 0x3a4044, rad: 2);
  // Retrovisor, parachoques y faros.
  p.caja(212, -142, 9, 30, 0x24282c, rad: 3);
  p.caja(196, -44, 36, 20, 0x3a4044, vert: true, rad: 4);
  p.caja(216, -62, 14, 15, 0xfff4b8, rad: 4);
  // Cocuyeras en el techo.
  for (final x in [140.0, 166.0]) {
    p.caja(x, -176, 16, 7, 0xf8a020, rad: 3);
  }
  // Huecos de las ruedas.
  for (final x in ejesAseo) {
    c.drawArc(Rect.fromCircle(center: Offset(x, -27), radius: 33), pi, pi, true, Paint()..color = const Color(0xff16181a));
  }
}

const ejesAseo = [-82.0, -18.0, 160.0];

/// Una rueda del camión, centrada en su eje, de radio 27.
void dibujarRuedaAseo(Pincel p) {
  p.bola(0, 0, 27, 27, 0x2a2a2c);
  p.c.drawCircle(Offset.zero, 24, _raya(const Color(0xff3c3c40), 3));
  p.bola(0, 0, 15, 15, 0xc8ccd0);
  for (var k = 0; k < 6; k++) {
    final a = k * pi / 3;
    p.c.drawCircle(Offset(cos(a), sin(a)) * 9.5, 2.4, Paint()..color = const Color(0xff4a4e54));
  }
  p.bola(0, 0, 5, 5, 0x8a9096);
}

// ---------------------------------------------------------------- El Zamurote

/// El jefe: un zamuro gigantesco, mirando a la derecha. Patas en y = 0, unos 180 de alto, alas
/// de casi 400. [ala] de -1 (abajo) a 1 (arriba). [plano]: vuela estirado, al embestir.
void dibujarZamurote(Pincel p, {required double ala, double boca = 0, bool plano = false, bool mareado = false, bool furia = false, bool garras = true}) {
  final c = p.c;
  const pluma = 0x2a2a38, pluma2 = 0x1c1c26, piel = 0x9a4a52, pico = 0xf0dca0;
  void alaDe(double s, double f) {
    final hombro = Offset(-6 + s * 14, -116), al = mareado ? -.75 : ala;
    final codo = hombro + Offset(s * 78 - 22, -52 * al - 8), punta = codo + Offset(s * 104 - 26, -46 * al + 18);
    // Plumas largas de la punta, separadas como dedos.
    for (var k = 0; k < 7; k++) {
      final u = k / 6, o = Offset.lerp(punta, codo, u * .95)!;
      final d = Offset(s * (34 - u * 44) - 16, 46 + u * 24 - 12 * al * (1 - u));
      p.poli([o + const Offset(-9, -5), o + d * .6 + Offset(s * 7, 0), o + d, o + d * .55 - Offset(s * 8, 0), o + const Offset(9, 5)], k.isEven ? pluma : 0x3a3a4a, vert: true, a: 1.4 * f, z: .75 * f);
      p.linea(o, o + d * .9, 1.4, const Color(0x44a8a8c0));
    }
    p.camino(
      Path()
        ..moveTo(hombro.dx - 10, hombro.dy + 34)
        ..quadraticBezierTo(codo.dx - s * 20, codo.dy + 54, punta.dx, punta.dy + 16)
        ..lineTo(punta.dx + s * 8, punta.dy - 6)
        ..quadraticBezierTo(codo.dx + s * 14, codo.dy - 26, codo.dx, codo.dy - 18)
        ..quadraticBezierTo(hombro.dx + s * 22, hombro.dy - 28, hombro.dx, hombro.dy - 18)
        ..close(),
      pluma,
      vert: true,
      a: 1.75 * f,
      z: .7 * f,
    );
    for (var k = 1; k < 6; k++) {
      final o = Offset.lerp(hombro, codo, k / 6)! + const Offset(0, 8);
      c.drawArc(Rect.fromCenter(center: o, width: 26, height: 24), .2, 2.6, false, _raya(const Color(0x40b0b0d0), 2));
    }
  }

  c.save();
  if (plano) {
    c
      ..translate(0, -8)
      ..rotate(.16);
  }
  alaDe(-1, .72);
  // Cola.
  for (var k = 0; k < 5; k++) {
    p.poli([const Offset(-44, -84), Offset(-112 + k * 5, -84 + k * 13), Offset(-100 + k * 8, -70 + k * 13), const Offset(-40, -62)], k.isEven ? pluma2 : pluma, vert: true, a: 1.3);
  }
  // Patas con garras.
  if (garras) {
    for (final (x, f) in const [(-12.0, .75), (14.0, 1.0)]) {
      final pie = plano ? Offset(x - 46, -34) : Offset(x + 4, -8);
      p.rama(Offset(x, -54), pie, 8, 6, Pincelito.oscuro(0xb8b0a4, f));
      for (final d in [-18.0, 0.0, 20.0]) {
        p.rama(pie, pie + Offset(d, 6), 5, 3, Pincelito.oscuro(0xb8b0a4, f));
        p.poli([pie + Offset(d - 3, 3), pie + Offset(d + 4, 3), pie + Offset(d + (d < 0 ? -5 : 7), 12)], 0x2a2420);
      }
    }
  }
  // Cuerpo.
  final cuerpo = Path()
    ..moveTo(-60, -84)
    ..cubicTo(-40, -138, 30, -148, 52, -118)
    ..cubicTo(64, -92, 46, -50, 8, -42)
    ..cubicTo(-20, -38, -50, -56, -60, -84)
    ..close();
  c.drawPath(cuerpo, Paint()..shader = Gradient.radial(const Offset(6, -122), 100, [p.tono(0x5a5a72, 1.1), p.tono(pluma), p.tono(pluma2, .8)], const [0, .5, 1]));
  c.save();
  c.clipPath(cuerpo);
  for (var f = 0; f < 5; f++) {
    for (var k = 0; k < 7; k++) {
      c.drawArc(Rect.fromLTWH(-56 + k * 18.0 + (f.isEven ? 0 : 9), -126 + f * 17.0, 18, 18), .3, 2.5, false, _raya(const Color(0x38c0c0e0), 1.8));
    }
  }
  c.restore();
  // El ala de este lado, antes del cuello: nunca le tapa la cara.
  alaDe(1, 1.06);
  // Collar de plumas blancas, sucio.
  for (var k = 0; k < 9; k++) {
    final a = -1.9 + k * .34;
    p.bola(46 + cos(a) * 20, -122 + sin(a) * 17 + 6, 11, 10, k.isEven ? 0xd8d4c8 : 0xb8b2a4);
  }
  // Cuello pelado y cabeza.
  miembro(p, const Offset(48, -124), const Offset(74, -150), 15, 13, piel);
  for (var k = 0; k < 4; k++) {
    p.linea(Offset(48 + k * 7, -128 - k * 6), Offset(62 + k * 6, -122 - k * 6), 2.4, const Color(0x66501820));
  }
  c
    ..save()
    ..translate(82, -158)
    ..rotate(mareado ? .5 : -boca * .12);
  p.bola(0, 0, 24, 21, piel);
  for (final (x, y, r) in const [(-12.0, -14.0, 7.0), (-2.0, -19.0, 8.0), (9.0, -16.0, 6.0)]) {
    p.bola(x, y, r, r * .9, 0xc05a5e);
  }
  // Pico ganchudo, que se abre.
  c
    ..save()
    ..translate(15, 4)
    ..rotate(boca * .5);
  p.camino(
    Path()
      ..moveTo(-4, 1)
      ..lineTo(34, 3)
      ..quadraticBezierTo(24, 14, -2, 11)
      ..close(),
    Pincelito.oscuro(pico, .78),
    vert: true,
  );
  c.restore();
  if (boca > .1) c.drawPath(Path()..addPolygon([const Offset(13, 3), const Offset(46, 1), Offset(40, 4 + boca * 14)], true), Paint()..color = const Color(0xff7a1420));
  p.camino(
    Path()
      ..moveTo(10, -12)
      ..quadraticBezierTo(36, -16, 52, -2)
      ..quadraticBezierTo(58, 8, 53, 17)
      ..quadraticBezierTo(47, 6, 38, 5)
      ..lineTo(11, 6)
      ..close(),
    pico,
    vert: true,
    a: 1.2,
    z: .7,
  );
  c.drawOval(const Rect.fromLTWH(22, -7, 8, 4), Paint()..color = const Color(0xff5a3a20));
  // Ojo bravo.
  if (mareado) {
    c
      ..drawLine(const Offset(0, -9), const Offset(11, 1), _raya(const Color(0xfffff0c0), 3))
      ..drawLine(const Offset(11, -9), const Offset(0, 1), _raya(const Color(0xfffff0c0), 3));
  } else {
    c.drawCircle(const Offset(6, -4), 7, Paint()..color = Color(furia ? 0xffff5a20 : 0xffffd830));
    c.drawCircle(const Offset(8, -4), 3.2, Paint()..color = const Color(0xff140808));
    c.drawCircle(const Offset(6.5, -6), 1.3, Paint()..color = const Color(0xffffffff));
    c.drawLine(const Offset(-5, -14), const Offset(15, -7), _raya(p.tono(0x5a2028), 5));
  }
  c.restore();
  c.restore();
}

/// Matriz para acostar o parar un plano en la ciudad (ver PintorBasurero._plano).
Float64List matriz(double a0, double a1, double a3, double b0, double b1, double b3, double d0, double d1, double d3) =>
    Float64List.fromList([a0, a1, 0, a3, b0, b1, 0, b3, 0, 0, 1, 0, d0, d1, 0, d3]);
