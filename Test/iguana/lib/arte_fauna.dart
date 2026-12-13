import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_personajes.dart' show miembro;

/// Los animales del mundo de la cueva y las cornetas. Dibujos originales.

/// Murciélago: centrado en (0, 0), mira a la derecha. Con las alas abiertas mide unos 150.
/// También es el Murcielagón: con [furia] se le encienden los ojos y con [patas] se apoya en las alas.
void dibujarMurcielago(Pincel p, {required double t, double boca = 0, double golpe = 0, bool furia = false, bool mareado = false, bool muerto = false, bool patas = false, int piel = 0x5a3c48}) {
  final c = p.c;
  final aleteo = muerto || mareado ? -.15 : sin(t * 13);
  const ala = 0x6c3a48;
  for (final s in [-1.0, 1.0]) {
    c.save();
    c.scale(s, 1);
    final codo = patas ? Offset(34, -14 + sin(t * 10 + s) * 3) : Offset(34, -20 - 16 * aleteo), punta = patas ? const Offset(50, 26) : Offset(76, -12 - 42 * aleteo);
    final dedos = [
      Offset.lerp(codo, punta, .72)! + Offset(4, patas ? -4 : 22 - 4 * aleteo),
      Offset.lerp(codo, punta, .25)! + Offset(4, 34 - 4 * aleteo),
      const Offset(14, 16),
    ];
    final tela = Path()
      ..moveTo(6, -8)
      ..lineTo(codo.dx, codo.dy)
      ..lineTo(punta.dx, punta.dy);
    var antes = punta;
    for (final d in dedos) {
      final m = Offset.lerp(antes, d, .5)! + const Offset(-6, -8);
      tela.quadraticBezierTo(m.dx, m.dy, d.dx, d.dy);
      antes = d;
    }
    tela.close();
    p.camino(tela, ala, vert: true, a: s < 0 ? .95 : 1.3, z: .6);
    for (final d in dedos.take(2)) {
      p.linea(codo, d, 1.6, p.tono(piel, .7));
    }
    miembro(p, const Offset(8, -8), codo, 4, 3, piel);
    miembro(p, codo, punta, 3, 1.6, piel);
    p.linea(codo, codo + const Offset(3, -7), 2, p.tono(0xe8dcc8));
    // Orejas.
    p.poli(const [Offset(3, -16), Offset(17, -42), Offset(20, -14)], piel, a: 1.1, z: .7);
    p.poli(const [Offset(8, -18), Offset(15, -33), Offset(17, -16)], 0xd07c84, a: 1, z: .8);
    // Patas.
    miembro(p, const Offset(6, 15), Offset(8, patas ? 26 : 22), 2.4, 1.8, piel);
    c.restore();
  }
  p.bola(0, 4, 15, 18, piel);
  // Pecho peludo.
  for (var k = 0; k < 7; k++) {
    p.linea(Offset(-9.0 + k * 3, 4.0 + (k % 2) * 4), Offset(-8.0 + k * 3, 11.0 + (k % 2) * 4), 2, p.tono(piel, 1.35));
  }
  p.bola(2, -12, 18, 16, piel);
  // Hocico de herradura.
  p.bola(8, -5, 10, 7, 0x9a6c74);
  p.poli(const [Offset(5, -7), Offset(9, -15), Offset(13, -7)], 0xb47c84);
  for (final x in [7.0, 11.0]) {
    c.drawCircle(Offset(x, -6), 1.2, Paint()..color = const Color(0xff201014));
  }
  // Boca y colmillos.
  if (boca > .1) {
    c.drawOval(Rect.fromCenter(center: Offset(8, 2 + boca * 2), width: 15, height: 4 + 9 * boca), Paint()..color = const Color(0xff4a0c18));
    c.drawOval(Rect.fromCenter(center: Offset(8, 4 + boca * 4), width: 8, height: 4 * boca), Paint()..color = const Color(0xffe06878));
  } else {
    p.linea(const Offset(1, 0), const Offset(15, 0), 1.5, const Color(0xaa200810));
  }
  for (final x in [3.0, 12.0]) {
    p.poli([Offset(x - 1.6, 0), Offset(x + 2, 0), Offset(x + .2, 6)], 0xfff8ec, a: 1.2, z: 1);
  }
  // Ojos bravos.
  for (final x in [-6.0, 10.0]) {
    if (mareado || muerto) {
      p.linea(Offset(x - 4, -21), Offset(x + 4, -13), 2, const Color(0xfffff0c0));
      p.linea(Offset(x + 4, -21), Offset(x - 4, -13), 2, const Color(0xfffff0c0));
      continue;
    }
    c.drawOval(Rect.fromCenter(center: Offset(x, -17), width: 10, height: 9), Paint()..color = Color(furia ? 0xffff7030 : 0xffffe050));
    c.drawOval(Rect.fromCenter(center: Offset(x + 1.5, -17), width: 3.4, height: 7), Paint()..color = const Color(0xff18080c));
    p.linea(Offset(x - 5, x < 0 ? -24 : -19), Offset(x + 5, x < 0 ? -19 : -24), 3, p.tono(piel, .6));
  }
  if (mareado) {
    for (var i = 0; i < 3; i++) {
      final a = t * 5 + i * 2.1;
      p.resplandor(cos(a) * 24, -48 + sin(a) * 6, 8, const Color(0xfffff0a0));
    }
  }
  if (golpe > 0) p.resplandor(0, 0, 60, const Color(0xaafff6d0));
}

/// Guácharo posado: patas en y = 0, mide unos 78. [sueno]: 0 despierto y aturdido, 1 dormido.
void dibujarGuacharo(Pincel p, {required double t, required double sueno}) {
  final c = p.c, d = 1 - sueno;
  // Cornisa de piedra.
  p.camino(
    Path()
      ..moveTo(-52, -2)
      ..quadraticBezierTo(0, -8, 52, -2)
      ..quadraticBezierTo(46, 14, 10, 22)
      ..quadraticBezierTo(-40, 20, -52, -2)
      ..close(),
    0x9a7040,
    vert: true,
    a: 1.3,
    z: .5,
  );
  const pluma = 0x9c5c34;
  c.save();
  c.translate(sin(t * 26) * 1.2 * d, sueno * sin(t * 1.8) * 1.2);
  for (final x in [-7.0, 8.0]) {
    p.linea(Offset(x, -8), Offset(x, -2), 3, p.tono(0xd8a080));
  }
  // Cola y cuerpo.
  p.poli(const [Offset(-20, -24), Offset(-44, 12), Offset(-30, 14), Offset(-8, -10)], pluma, a: .9, z: .6);
  p.bola(0, -34, 25, 30, pluma);
  // Ala: se la lleva a la cabeza cuando hay bulla.
  final codo = Offset(-22 - 8 * d, -40 - 4 * d), mano = Offset.lerp(const Offset(-22, -8), Offset(-20, -76 + sin(t * 9) * 2), d)!;
  p.camino(
    Path()
      ..moveTo(-8, -52)
      ..quadraticBezierTo(codo.dx - 8, codo.dy - 8, mano.dx, mano.dy)
      ..quadraticBezierTo(codo.dx + 14, codo.dy + 14, 0, -24)
      ..close(),
    0x7c4424,
    a: 1.2,
    z: .7,
  );
  // Pecas blancas.
  for (final (x, y) in const [(-8.0, -20.0), (4.0, -16.0), (13.0, -26.0), (-2.0, -32.0), (10.0, -40.0), (16.0, -34.0), (-14.0, -30.0), (2.0, -46.0)]) {
    p.bola(x, y, 2.2, 2.8, 0xfff4e0);
  }
  // Cabeza: la mueve de un lado a otro; dormido, se le cae sobre el pecho.
  c.translate(6, -62 + 10 * sueno);
  c.rotate(sin(t * 7) * .34 * d + .38 * sueno);
  p.bola(0, 0, 20, 18, 0xa86a3e);
  // Pico ganchudo y bigotes.
  for (final y in [-2.0, 2.0, 6.0]) {
    p.linea(Offset(10, 4 + y * .3), Offset(27, 8 + y * 1.6), 1, p.tono(0x4a3020));
  }
  final abre = (sin(t * 11) > .2 ? 5.0 : 1.0) * d;
  if (abre > 2) p.poli([const Offset(14, 2), const Offset(30, 5), Offset(24, 9 + abre), Offset(14, 8 + abre)], 0x8a2430);
  p.poli([Offset(13, 5 + abre), Offset(26, 8 + abre), Offset(16, 10 + abre)], 0xb89468);
  p.camino(
    Path()
      ..moveTo(12, -6)
      ..quadraticBezierTo(32, -6, 33, 10)
      ..quadraticBezierTo(28, 5, 12, 6)
      ..close(),
    0xd8b888,
    vert: true,
  );
  for (final (x, y) in const [(-10.0, -8.0), (-4.0, -13.0), (-13.0, 2.0)]) {
    p.bola(x, y, 1.8, 2, 0xfff4e0);
  }
  if (sueno > .5) {
    c.drawArc(const Rect.fromLTWH(-2, -8, 14, 9), .2, pi - .4, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xff2a160c));
  } else {
    final f = 1 - sueno * 1.6;
    c.drawOval(Rect.fromCenter(center: const Offset(5, -4), width: 15, height: 15 * f), Paint()..color = const Color(0xfffff8e0));
    c.drawOval(Rect.fromCenter(center: Offset(6 + sin(t * 9) * 1.6, -4), width: 6, height: 8 * f), Paint()..color = const Color(0xff1c0c08));
    p.linea(Offset(-4, -10 - sin(t * 8)), const Offset(8, -14), 2.6, p.tono(0x5c3018));
  }
  c.restore();
}

/// Serpiente colgada: la cabeza en (0, 0) y el cuerpo hasta [alto] más arriba.
void dibujarSerpiente(Pincel p, {required double t, required double alto, double boca = 0, int dir = 1, bool muerta = false, bool dormida = false}) {
  final c = p.c, l = max(60.0, alto), n = (l / 7).round();
  Offset cu(double u) => Offset(sin(u * 7 + t * 3) * 13 * sin(u * pi) - dir * 10 * (1 - u), -18 - (l - 18) * u);
  for (var pasada = 0; pasada < 3; pasada++) {
    for (var k = 0; k <= n; k++) {
      final u = k / n, r = 5.5 + 5 * sin(pi * (.15 + u * .8)), o = cu(u);
      switch (pasada) {
        case 0:
          c.drawCircle(o, r + 1.8, Paint()..color = p.tono(0x24401c));
        case 1:
          c.drawCircle(o, r, Paint()..color = p.tono(0x5ca03c));
        default:
          if (k % 4 == 0) c.drawOval(Rect.fromCenter(center: o, width: r * 1.5, height: 8), Paint()..color = p.tono(0xe8c83c));
          c.drawCircle(o + Offset(-r * .35, 0), r * .3, Paint()..color = const Color(0x33ffffff));
      }
    }
  }
  c.save();
  c.scale(dir.toDouble(), 1);
  c.translate(0, -18);
  final ab = boca * 11;
  if (boca > .1) {
    p.poli([const Offset(2, 2), const Offset(27, 2), Offset(24, 8 + ab), Offset(2, 6 + ab)], 0xb02c40);
    for (final (a, b) in [(Offset(14, 6 + ab * .5), Offset(34, 10 + ab * .6)), (Offset(34, 10 + ab * .6), Offset(40, 6 + ab * .6)), (Offset(34, 10 + ab * .6), Offset(40, 14 + ab * .6))]) {
      p.linea(a, b, 1.6, const Color(0xffe02040));
    }
  }
  p.camino(
    Path()
      ..moveTo(-8, 4 + ab)
      ..quadraticBezierTo(14, 14 + ab, 26, 5 + ab)
      ..quadraticBezierTo(14, 6 + ab, -4, -2)
      ..close(),
    0x8cc45c,
  );
  p.camino(
    Path()
      ..moveTo(-12, 4)
      ..quadraticBezierTo(-12, -16, 8, -15)
      ..quadraticBezierTo(28, -12, 32, 0)
      ..quadraticBezierTo(28, 5, -4, 6)
      ..close(),
    0x6cb444,
    vert: true,
    a: 1.35,
    z: .7,
  );
  if (boca > .1) {
    for (final x in [20.0, 27.0]) {
      p.poli([Offset(x - 2, 2), Offset(x + 2, 2), Offset(x - 1, 10)], 0xfffaf0, a: 1.2, z: 1);
    }
  }
  if (dormida) {
    c.drawArc(const Rect.fromLTWH(5, -11, 10, 6), .2, pi - .4, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xff201008));
  } else if (muerta) {
    p.linea(const Offset(6, -12), const Offset(14, -4), 2, const Color(0xff201008));
    p.linea(const Offset(14, -12), const Offset(6, -4), 2, const Color(0xff201008));
  } else {
    c.drawCircle(const Offset(10, -8), 5, Paint()..color = const Color(0xffffd830));
    c.drawOval(const Rect.fromLTWH(9.4, -12.5, 2.8, 9), Paint()..color = const Color(0xff180c04));
    p.linea(const Offset(2, -14), const Offset(16, -11), 2.6, p.tono(0x2c5020));
  }
  c.restore();
}

/// Mono araguato sentado en una rama: base en y = 0, mira a la derecha, mide unos 80.
/// [lanza] de 0 a 1 levanta el brazo con la piedra.
void dibujarMono(Pincel p, {required double t, double lanza = 0, bool muerto = false, bool piedra = true, bool dormido = false}) {
  const pelo = 0x9c5428, cara = 0xe0b088;
  final c = p.c, m = sin(t * 4) * 2;
  // Cola enroscada.
  c.drawPath(
    Path()
      ..moveTo(-14, -12)
      ..cubicTo(-46, -4, -46, 36 + m, -24, 34 + m)
      ..cubicTo(-12, 32 + m, -16, 18 + m, -26, 22 + m),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = p.tono(pelo, .8),
  );
  // Patas, cuerpo y brazo de atrás.
  miembro(p, const Offset(-8, -18), const Offset(-18, -2), 9, 6, pelo);
  miembro(p, const Offset(8, -18), const Offset(20, -4), 9, 6, pelo);
  p.bola(22, -3, 8, 5, cara);
  p.bola(-18, -1, 8, 5, cara);
  miembro(p, const Offset(-10, -40), const Offset(-26, -22), 6, 5, pelo);
  p.bola(0, -28, 20, 24, pelo);
  p.bola(5, -25, 12, 15, 0xc88450);
  // Cabeza.
  c.save();
  c.translate(5, -60 + m * .4);
  for (final x in [-18.0, 17.0]) {
    p.bola(x, -1, 7, 8, pelo);
    p.bola(x, 0, 4, 5, cara);
  }
  p.bola(0, 0, 19, 18, pelo);
  p.poli(const [Offset(-8, -15), Offset(0, -27), Offset(8, -15)], pelo);
  p.bola(-4, -2, 8, 8, cara);
  p.bola(8, -2, 8, 8, cara);
  p.bola(4, 7, 12, 8, cara);
  for (final x in [-3.0, 9.0]) {
    if (dormido) {
      c.drawArc(Rect.fromLTWH(x - 4, -6, 8, 5), .2, pi - .4, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xff201008));
      continue;
    }
    if (muerto) {
      p.linea(Offset(x - 3, -6), Offset(x + 3, 0), 1.8, const Color(0xff201008));
      p.linea(Offset(x + 3, -6), Offset(x - 3, 0), 1.8, const Color(0xff201008));
      continue;
    }
    c.drawCircle(Offset(x, -3), 4.4, Paint()..color = const Color(0xffffffff));
    c.drawCircle(Offset(x + 1, -2.6), 2.3, Paint()..color = const Color(0xff20100a));
    p.linea(Offset(x - 4, x < 0 ? -10 : -7), Offset(x + 4, x < 0 ? -7 : -10), 2.6, p.tono(0x4c2410));
  }
  c.drawOval(const Rect.fromLTWH(3, 2, 5, 3), Paint()..color = const Color(0xff6a3820));
  c.drawArc(Rect.fromCenter(center: Offset(5, 8 + lanza), width: 13, height: 6 + 6 * lanza), 0, pi, true, Paint()..color = const Color(0xff7a1c20));
  c.restore();
  // Brazo que lanza.
  final mano = Offset.lerp(const Offset(24, -26), const Offset(20, -92), lanza)!;
  final codo = Offset.lerp(const Offset(22, -34), const Offset(30, -62), lanza)!;
  miembro(p, const Offset(12, -42), codo, 6.5, 5.5, pelo);
  miembro(p, codo, mano, 5.5, 4.5, pelo);
  if (!muerto && piedra) p.bola(mano.dx, mano.dy - 6, 11, 10, 0x9a9084);
  p.bola(mano.dx, mano.dy, 5.5, 5, cara);
}

/// Corneta de fiesta: base en y = 0, mide 84 x 128. [golpe] hace saltar los conos.
void dibujarCorneta(Pincel p, {required double golpe, required bool encendida, required double t}) {
  final c = p.c;
  c.save();
  if (encendida) c.scale(1 + golpe * .03, 1 - golpe * .02);
  p.caja(-42, -128, 84, 126, 0x30323c, rad: 8, a: 1.5, z: .7);
  p.caja(-37, -123, 74, 116, 0x1c1c24, rad: 6, a: 1.3, z: .9);
  for (final x in [-30.0, 18.0]) {
    p.caja(x, -5, 12, 5, 0x101014, rad: 2);
  }
  final luz = encendida ? colorVivo(t * 160) : const Color(0xff3a4050);
  for (final (y, r) in const [(-42.0, 31.0), (-96.0, 19.0)]) {
    c.drawCircle(Offset(0, y), r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = luz);
    p.bola(0, y, r - 3, r - 3, 0x50525c);
    final g = (r - 8) * (1 + golpe * .1), n = r * .36 * (1 + golpe * .35);
    p.bola(0, y, g, g, 0x26262e);
    p.bola(0, y, n, n, encendida ? 0xd8d8e0 : 0x787c88);
  }
  for (final (x, y) in const [(-32.0, -118.0), (32.0, -118.0), (-32.0, -12.0), (32.0, -12.0)]) {
    p.bola(x, y, 2.6, 2.6, 0xb0b0b8);
  }
  // Luz de encendido.
  c.drawCircle(const Offset(27, -74), 4, Paint()..color = encendida ? const Color(0xffff3030) : const Color(0xff40e070));
  p.resplandor(27, -74, 14, encendida ? const Color(0xaaff4030) : const Color(0x8840e070));
  c.restore();
}

/// Color vivo según el ángulo, en grados.
Color colorVivo(double h) {
  double f(double n) {
    final k = (n + h / 60) % 6;
    return 1 - .8 * max(0, min(min(k, 4 - k), 1));
  }

  return Color.from(alpha: 1, red: f(5), green: f(3), blue: f(1));
}
