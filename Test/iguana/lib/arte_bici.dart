import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_costa.dart' show cruzRosada;
import 'arte_personajes.dart' show miembro;

/// La bicicleta y los animales del mundo del sismo. Dibujos originales.

/// Cuánto sube el niño al ir montado.
const altoSillin = 18.0;
const _eje = Offset(4, -16);

/// Dónde va el pie, según el giro de los pedales.
Offset pedalEn(double giro) => _eje + Offset(cos(giro), sin(giro)) * 9 + const Offset(-3, -6);

/// Bicicleta con su caja de medicinas, en las coordenadas del niño: la calle queda en y = [altoSillin].
/// [carga]: qué tan llena va la caja.
void dibujarBici(Pincel p, {required double rueda, required double pedal, required double carga}) {
  final c = p.c;
  const tras = Offset(-40, -8), frente = Offset(44, -8), sillin = Offset(-7, -45), cuello = Offset(31, -50);
  for (final o in [tras, frente]) {
    c.drawCircle(o, 23.5, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.5
      ..color = p.tono(0x26262c));
    c.drawCircle(o, 20, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = p.tono(0xd8dce4));
    for (var k = 0; k < 5; k++) {
      final d = Offset(cos(rueda + k * pi / 5), sin(rueda + k * pi / 5)) * 20;
      c.drawLine(o - d, o + d, Paint()
        ..strokeWidth = 1.2
        ..color = const Color(0xb0e8ecf4));
    }
    p.bola(o.dx, o.dy, 4, 4, 0x9098a4);
  }
  // Parrilla y caja.
  miembro(p, const Offset(-70, -30), const Offset(-12, -30), 2, 2, 0x50545c);
  miembro(p, const Offset(-60, -30), tras, 1.8, 1.8, 0x50545c);
  const b = Rect.fromLTWH(-74, -68, 44, 37);
  final n = (carga * 4).ceil();
  for (var k = 0; k < n; k++) {
    p.caja(b.left + 4 + k * 9.5, b.top - 9 - (k.isEven ? 3 : 0), 8.5, 16, const [0x58c0e8, 0xffd060, 0xff80b8, 0x70d090][k], rad: 1.5);
  }
  p.caja(b.left, b.top, b.width, b.height, 0xfcfcfc, vert: true, a: 1.1, z: .84, rad: 4);
  p.caja(b.left - 1, b.top - 1, b.width + 2, 6, 0xffc0dc, rad: 3);
  cruzRosada(c, b.center.dx, b.center.dy + 2, 23);
  // Cuadro.
  const k = 0x18a0c0;
  for (final (a, z) in const [(tras, _eje), (tras, sillin), (_eje, sillin), (Offset(-6, -38), cuello), (_eje, cuello), (cuello, frente)]) {
    miembro(p, a, z, 3, 2.8, k);
  }
  miembro(p, sillin, const Offset(-7, -49), 2, 2, 0x404448);
  miembro(p, const Offset(-17, -50), const Offset(4, -50), 4, 2.6, 0x2a2a30);
  // Manubrio.
  miembro(p, cuello, const Offset(27, -65), 2.4, 2.4, 0x404448);
  miembro(p, const Offset(29, -66), const Offset(18, -65), 2.6, 3.2, 0x2a2a30);
  p.bola(33, -60, 5, 5, 0xffe890);
  // Pedales.
  c.drawCircle(_eje, 7, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = p.tono(0xc0c4cc));
  final d = Offset(cos(pedal), sin(pedal)) * 9;
  p.linea(_eje - d, _eje + d, 3, p.tono(0x70747c));
}

/// Zamuro volando: centrado, mira a la derecha; mide unos 150 con las alas abiertas.
void dibujarZamuro(Pincel p, {required double t, bool pica = false, bool ladrillo = false, bool muerto = false, double golpe = 0}) {
  const pluma = 0x2c2c34;
  final c = p.c, al = muerto ? .8 : pica ? -.5 : sin(t * 7);
  void ala(double s, double f) {
    final punta = Offset(s * 62 - 14, -30 * al - (pica ? 24 : 6)), codo = Offset(s * 30 - 2, -18 * al - 10);
    c.drawPath(
      Path()
        ..moveTo(s * 6 + 8, -6)
        ..quadraticBezierTo(codo.dx, codo.dy - 8, punta.dx, punta.dy)
        ..lineTo(punta.dx - s * 4 - 6, punta.dy + 16)
        ..lineTo(punta.dx - s * 16 - 4, punta.dy + 12)
        ..lineTo(punta.dx - s * 24 - 4, punta.dy + 22)
        ..quadraticBezierTo(codo.dx - 8, codo.dy + 26, s * 6 - 14, 6)
        ..close(),
      Paint()..shader = Gradient.linear(Offset.zero, punta, [p.tono(pluma, 1.3 * f), p.tono(pluma, f), p.tono(0xc8c8cc, f)], const [0, .72, 1]),
    );
  }

  ala(-1, .75);
  p.poli(const [Offset(-18, -8), Offset(-56, -10), Offset(-60, 2), Offset(-54, 8), Offset(-16, 8)], pluma, vert: true);
  p.camino(
    Path()
      ..moveTo(-28, 0)
      ..quadraticBezierTo(-4, -22, 28, -10)
      ..quadraticBezierTo(34, 6, 10, 14)
      ..quadraticBezierTo(-14, 16, -28, 0)
      ..close(),
    0x34343e,
    vert: true,
    a: 1.4,
    z: .6,
  );
  // Patas, con el ladrillo.
  for (final x in [-4.0, 6.0]) {
    p.linea(Offset(x, 12), Offset(x - 2, 21), 2.4, p.tono(0xb0a898));
  }
  if (ladrillo && !muerto) {
    c.save();
    c.translate(1, 32);
    c.scale(1.4);
    dibujarLadrillo(p);
    c.restore();
  }
  // Cabeza pelada.
  miembro(p, const Offset(24, -8), const Offset(38, -18), 7, 5.5, 0x5c5860);
  p.bola(42, -20, 9.5, 8.5, 0x6c6870);
  for (var k = 0; k < 3; k++) {
    p.linea(Offset(34.0 + k * 4, -16), Offset(36.0 + k * 4, -12), 1.2, const Color(0x66201c20));
  }
  p.poli(const [Offset(48, -24), Offset(62, -19), Offset(61, -12), Offset(57, -16), Offset(47, -15)], 0xe8d8a8, vert: true);
  if (muerto) {
    p.linea(const Offset(39, -26), const Offset(46, -20), 2, const Color(0xfffff0c0));
    p.linea(const Offset(46, -26), const Offset(39, -20), 2, const Color(0xfffff0c0));
  } else {
    c.drawCircle(const Offset(44, -23), 3.6, Paint()..color = Color(pica ? 0xffff5030 : 0xffffd840));
    c.drawCircle(const Offset(45, -23), 1.6, Paint()..color = const Color(0xff100c08));
    p.linea(const Offset(39, -29), const Offset(49, -25), 2.4, p.tono(0x3a363c));
  }
  ala(1, 1.1);
  if (golpe > 0) p.resplandor(0, 0, 70, const Color(0xaafff6d0));
}

void dibujarLadrillo(Pincel p) {
  p.caja(-17, -9, 34, 18, 0xc8583a, vert: true, a: 1.2, z: .7, rad: 2);
  for (final x in [-9.0, 0.0, 9.0]) {
    p.c.drawOval(Rect.fromCenter(center: Offset(x, -1), width: 6, height: 5), Paint()..color = const Color(0x88501c10));
  }
}

/// Ratoncito corriendo: patas en y = 0, mira a la derecha.
void dibujarRaton(Pincel p, {required double t, bool muerto = false}) {
  const pelo = 0x8c8890;
  final c = p.c;
  c.drawPath(
    Path()
      ..moveTo(-22, -10)
      ..cubicTo(-38, -14, -38, -28 + sin(t * 18) * 4, -56, -20 + sin(t * 18) * 5),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = p.tono(0xf0a0a8),
  );
  for (final (x, f) in const [(-14.0, 0.0), (10.0, 1.6), (-8.0, 3.1), (16.0, 4.6)]) {
    miembro(p, Offset(x, -8), Offset(x + cos(t * 26 + f) * 9, -2 - max(0, sin(t * 26 + f)) * 5), 4, 2.6, f > 2 ? pelo : 0x6c6870);
  }
  p.bola(-4, -14, 22, 13, pelo);
  p.bola(19, -18, 13, 11, pelo);
  p.poli(const [Offset(22, -24), Offset(38, -14), Offset(22, -10)], pelo, a: 1.1, z: .9);
  p.bola(37, -14, 3.4, 3, 0xff8090);
  for (final x in [10.0, 19.0]) {
    p.bola(x, -29, 7.5, 8, pelo);
    p.bola(x + .5, -28, 4.6, 5.2, 0xf0a0a8);
  }
  if (muerto) {
    p.linea(const Offset(22, -23), const Offset(28, -17), 2, const Color(0xff201818));
    p.linea(const Offset(28, -23), const Offset(22, -17), 2, const Color(0xff201818));
  } else {
    c.drawCircle(const Offset(25, -20), 3.4, Paint()..color = const Color(0xff1c1018));
    c.drawCircle(const Offset(26, -21), 1.1, Paint()..color = const Color(0xffffffff));
  }
  for (final d in [-3.0, 2.0]) {
    p.linea(const Offset(33, -13), Offset(45, -14 + d), 1, const Color(0xaa504848));
  }
}

/// La Rata Terremoto: patas en y = 0, mira a la derecha, mide unos 230 de alto.
/// [pisa] de 0 a 1 se alza antes de pisar.
void dibujarRata(Pincel p, {required double t, double paso = 0, double boca = 0, double golpe = 0, double pisa = 0, bool furia = false, bool cansada = false, bool brazo = false}) {
  const pelo = 0x7c6c68, piel = 0xe8a0a0;
  final c = p.c, f = t * 9, respira = sin(t * (cansada ? 7 : 3)) * 3;
  c.save();
  c.translate(0, -34 * pisa);
  // Cola.
  c.drawPath(
    Path()
      ..moveTo(-78, -40)
      ..cubicTo(-140, -20, -150, -90 + sin(t * 3) * 14, -205, -60 + sin(t * 3) * 20),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13
      ..strokeCap = StrokeCap.round
      ..color = p.tono(piel, .85),
  );
  // Pies enormes.
  for (final (x, d, k) in [(-46.0, f + pi, .75), (34.0, f, 1.0)]) {
    final y = -max(0.0, sin(d)) * 18 * paso - (k == 1 ? 26 * pisa : 0), dx = cos(d) * 16 * paso;
    miembro(p, Offset(x, -62), Offset(x + dx, -18 + y), 30, 20, k < 1 ? 0x5c504c : pelo);
    p.bola(x + dx + 18, -12 + y, 42, 14, k < 1 ? 0xb87c7c : piel);
    for (var q = 0; q < 3; q++) {
      p.poli([Offset(x + dx + 40 + q * 8, -16 + y), Offset(x + dx + 58 + q * 7, -4 + y), Offset(x + dx + 38 + q * 8, -5 + y)], 0xfff0d8);
    }
  }
  // Brazo de atrás.
  miembro(p, const Offset(26, -122), const Offset(70, -96), 14, 11, 0x5c504c);
  // Cuerpo y panza.
  p.bola(-10, -92 + respira * .4, 84, 74 + respira, pelo);
  p.bola(22, -84 + respira * .4, 48, 56 + respira, 0xb0a09a);
  // Pelo parado del lomo.
  for (var k = 0; k < 16; k++) {
    final a = pi * (.95 + .62 * k / 15), o = Offset(-10 + cos(a) * 80, -92 + sin(a) * 70);
    p.linea(o, o + Offset(cos(a) * 13, sin(a) * 13 + 5), 4, p.tono(pelo, .75 + (k % 3) * .15));
  }
  // Brazo que golpea o lanza.
  final alza = brazo ? 1.0 : pisa * .7;
  final mano = Offset.lerp(const Offset(86, -92), const Offset(30, -226), alza)!, codo = Offset.lerp(const Offset(62, -118), const Offset(72, -172), alza)!;
  miembro(p, const Offset(34, -126), codo, 17, 13, pelo);
  miembro(p, codo, mano, 13, 10, pelo);
  // Cabeza.
  c.save();
  c.translate(58, -164 + (cansada ? 16 : 0));
  c.rotate(sin(t * 4) * .03 + (cansada ? .22 : 0) - boca * .1);
  for (final (x, k) in const [(-44.0, .8), (4.0, 1.0)]) {
    p.bola(x, -52, 27, 30, k < 1 ? 0x5c504c : pelo);
    p.bola(x + 2, -50, 17, 20, k < 1 ? 0xb87c7c : piel);
  }
  // Mandíbula.
  final ab = boca * 26;
  c.drawPath(Path()..addPolygon([const Offset(14, 14), const Offset(84, 8), Offset(70, 24 + ab), Offset(16, 30 + ab)], true), Paint()..color = const Color(0xff5c1420));
  p.camino(
    Path()
      ..moveTo(-8, 18)
      ..lineTo(66, 22 + ab)
      ..quadraticBezierTo(50, 40 + ab, 4, 36 + ab * .6)
      ..close(),
    0xb0a09a,
  );
  p.bola(-6, -8, 54, 46, pelo);
  p.camino(
    Path()
      ..moveTo(10, -38)
      ..quadraticBezierTo(60, -34, 92, -4)
      ..quadraticBezierTo(94, 12, 78, 14)
      ..quadraticBezierTo(36, 24, 4, 20)
      ..close(),
    pelo,
    vert: true,
    a: 1.35,
    z: .75,
  );
  p.bola(90, -2, 11, 9.5, 0xff7088);
  for (final x in [72.0, 81.0]) {
    p.caja(x, 11, 8, 19, 0xfff6dc, rad: 2);
  }
  for (final (a, b) in const [(-8.0, -14.0), (0.0, 0.0), (8.0, 12.0)]) {
    p.linea(Offset(70, 2 + a * .4), Offset(126, b + sin(t * 8) * 2), 1.6, const Color(0xcc30241e));
  }
  // Ojos.
  for (final (x, r) in const [(18.0, 12.0), (46.0, 9.5)]) {
    if (cansada) {
      p.linea(Offset(x - 8, -28), Offset(x + 8, -14), 4, const Color(0xff1c1010));
      p.linea(Offset(x + 8, -28), Offset(x - 8, -14), 4, const Color(0xff1c1010));
      continue;
    }
    c.drawOval(Rect.fromCenter(center: Offset(x, -21), width: r * 2, height: r * 1.7), Paint()..color = Color(furia ? 0xffff6038 : 0xfffff0a0));
    c.drawCircle(Offset(x + 3, -20), r * .42, Paint()..color = const Color(0xff1c0c08));
    p.linea(Offset(x - r - 2, x < 30 ? -38 : -28), Offset(x + r, x < 30 ? -29 : -36), 6, p.tono(0x40302c));
  }
  // Casco de obra.
  p.camino(
    Path()
      ..moveTo(-50, -34)
      ..quadraticBezierTo(-46, -84, 2, -82)
      ..quadraticBezierTo(42, -78, 46, -40)
      ..close(),
    0xffc020,
    a: 1.25,
    z: .75,
  );
  p.caja(-58, -42, 120, 11, 0xf0a818, rad: 5);
  p.caja(-10, -86, 16, 46, 0xffd860, rad: 5);
  c.restore();
  p.bola(mano.dx, mano.dy, 15, 13, piel);
  if (brazo) {
    c.save();
    c.translate(mano.dx, mano.dy - 24);
    c.scale(1.7);
    dibujarLadrillo(p);
    c.restore();
  }
  c.restore();
  if (cansada) {
    for (var i = 0; i < 4; i++) {
      final a = t * 5 + i * pi / 2;
      p.resplandor(60 + cos(a) * 56, -262 + sin(a) * 12, 13, const Color(0xfffff0a0));
    }
  }
  if (golpe > 0) p.resplandor(10, -110, 170, const Color(0x99fff6d0));
}
