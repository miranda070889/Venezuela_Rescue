import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_personajes.dart';

/// La niña: cabello largo amarillo, falda y sus accesorios. Mismas medidas que el niño.

const rubio = 0xf8d458, rubioOscuro = 0xd8a434;

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

/// Melena larga, detrás de la cabeza y la espalda; se mueve con el viento al correr.
void dibujarMelena(Pincel p, {required double correr, required double t}) {
  final viento = .3 + .7 * correr, onda = sin(t * 7) * 4 * viento;
  final pelo = Path()
    ..moveTo(-10, -150)
    ..cubicTo(-36, -148, -40 - 6 * viento, -118, -36 - 12 * viento, -92 + onda)
    ..cubicTo(-34 - 16 * viento, -74 + onda, -40 - 24 * viento, -58 + onda, -30 - 28 * viento, -46 + onda - 8 * correr)
    ..quadraticBezierTo(-22 - 16 * viento, -52 - onda * .5, -18 - 10 * viento, -54)
    ..quadraticBezierTo(-10 - 6 * viento, -62, -12, -70)
    ..lineTo(-4, -96)
    ..lineTo(14, -128)
    ..close();
  p.camino(pelo, rubio, a: 1.2, z: .72);
  // Mechones: líneas suaves a lo largo.
  for (final (k, d) in const [(0, 0.0), (1, 9.0), (2, 17.0)]) {
    p.c.drawPath(
      Path()
        ..moveTo(-16 - d * .4, -138 + d)
        ..cubicTo(-28 - d * .5, -120 + d * .3, -26 - d * .3 - 10 * viento, -88 + onda, -22 - d * .6 - 18 * viento, -60 + onda),
      _trazo(p.tono(k.isEven ? rubioOscuro : 0xfff0a0, k.isEven ? .9 : 1.05).withValues(alpha: .7), 1.6),
    );
  }
}

/// Flequillo redondeado sobre la frente (va debajo de lo que lleve en la cabeza).
void dibujarFlequillo(Pincel p) {
  final f = Path()
    ..moveTo(-18, -128)
    ..quadraticBezierTo(-16, -146, 4, -147)
    ..quadraticBezierTo(26, -147, 31, -128)
    // Puntas redondas, de atrás hacia la cara.
    ..quadraticBezierTo(27, -120, 22, -126)
    ..quadraticBezierTo(18, -118, 13, -125)
    ..quadraticBezierTo(8, -117, 3, -125)
    ..quadraticBezierTo(-2, -119, -6, -127)
    ..quadraticBezierTo(-12, -121, -18, -128)
    ..close();
  p.camino(f, rubio, vert: true, a: 1.25, z: .8);
  for (final x in [4.0, 13.0, 22.0]) {
    p.c.drawPath(
      Path()
        ..moveTo(x - 2, -144)
        ..quadraticBezierTo(x - 1, -134, x + 1, -127),
      _trazo(p.tono(rubioOscuro).withValues(alpha: .55), 1.2),
    );
  }
}

/// Mechón del lado: tapa la oreja y cae hasta el hombro.
void dibujarMechonLado(Pincel p) {
  p.camino(
    Path()
      ..moveTo(-19, -132)
      ..quadraticBezierTo(-24, -108, -16, -86)
      ..quadraticBezierTo(-12, -80, -6, -84)
      ..quadraticBezierTo(-10, -100, -4, -128)
      ..close(),
    rubio,
    a: 1.15,
    z: .75,
  );
  p.linea(const Offset(-13, -122), const Offset(-12, -92), 1.3, p.tono(rubioOscuro).withValues(alpha: .6));
}

/// Pestañas largas.
void dibujarPestanas(Pincel p) {
  for (final (x, r) in const [(13.0, 6.6), (24.5, 5.4)]) {
    // Dos pestañas en la esquina de afuera.
    for (final (dx, dy, ang) in const [(.35, .1, -1.15), (.72, .45, -.6)]) {
      final o = Offset(x + dx * r, -112 - r * 1.2 + dy * r);
      p.linea(o, o + Offset(cos(ang), sin(ang)) * 3.4, 1.3, p.tono(0x2a1a10));
    }
  }
}

/// La falda va encima del torso (blusa metida, o vestido); con los uniformes va debajo de la bata.
bool faldaEncima(Atuendo a) => a.nina && a.falda != null && (a.torso == 'vestido' || a.torso == 'camisa');

/// Falda: lisa, de pliegues, de cuadros, de jean, de flores, tricolor, tutú o de princesa.
void dibujarFaldaNina(Pincel p, Atuendo a, {required double fase, required double correr, required double agache}) {
  final k = a.falda;
  if (k == null) return;
  final c = p.c, larga = a.faldaCorte == 'princesa';
  final vuelo = sin(fase * 2) * 3 * correr, largo = (larga ? 40.0 : 30.0) * (1 - .45 * agache), bajo = -52 + largo;
  final ancho = a.faldaCorte == 'tutu' ? 10.0 : larga ? 8.0 : 4.0;
  final falda = Path()
    ..moveTo(-14, -60)
    ..lineTo(15, -60)
    ..quadraticBezierTo(18 + ancho * .5, (bajo - 58) / 2, 21 + ancho + 6 * correr - vuelo, bajo)
    ..quadraticBezierTo(2, bajo + 6, -19 - ancho - 10 * correr + vuelo, bajo - 2 * correr)
    ..quadraticBezierTo(-16 - ancho * .5, (bajo - 58) / 2, -14, -60)
    ..close();
  p.camino(falda, k, a: .9, z: 1.15);
  c.save();
  c.clipPath(falda);
  final oscuro = p.tono(Pincelito.oscuro(k, .7)), claro = p.tono(aclarar(k, .5));
  switch (a.faldaCorte) {
    case 'pliegues':
      for (var x = -16.0; x < 26; x += 6) {
        p.linea(Offset(x * .6 + 1, -56), Offset(x, bajo + 4), 1.4, oscuro);
      }
    case 'cuadros':
      for (var x = -24.0; x < 30; x += 8) {
        p.linea(Offset(x, -60), Offset(x + 3, bajo + 6), 2.2, p.tono(a.ruedo).withValues(alpha: .6));
      }
      for (var y = -54.0; y < bajo + 4; y += 8) {
        p.linea(Offset(-26, y), Offset(30, y), 2.2, p.tono(a.ruedo).withValues(alpha: .6));
      }
    case 'jean':
      p.linea(const Offset(1, -57), Offset(1, bajo + 4), 1.3, p.tono(0xf0c060));
      c.drawPath(
        Path()
          ..moveTo(-20, bajo - 4)
          ..quadraticBezierTo(2, bajo + 2, 24, bajo - 4),
        _trazo(p.tono(0xf0c060), 1.3),
      );
    case 'flores':
      for (final (i, (x, y)) in const [(-8.0, -50.0), (8.0, -46.0), (-2.0, -36.0), (14.0, -32.0), (-14.0, -30.0)].indexed) {
        for (var q = 0; q < 5; q++) {
          c.drawCircle(Offset(x, y) + Offset(cos(q * 2 * pi / 5 + i), sin(q * 2 * pi / 5 + i)) * 3, 2.4, Paint()..color = p.tono(i.isEven ? a.ruedo : 0xffd84a));
        }
        c.drawCircle(Offset(x, y), 1.6, Paint()..color = p.tono(0xfff4c0));
      }
    case 'tricolor':
      c.drawRect(Rect.fromLTRB(-30, -60, 34, -48), Paint()..color = p.tono(0xffcf20));
      c.drawRect(Rect.fromLTRB(-30, -48, 34, -38), Paint()..color = p.tono(0x1c3fa8));
      c.drawRect(Rect.fromLTRB(-30, -38, 34, bajo + 8), Paint()..color = p.tono(0xd8202c));
      for (var q = 0; q < 5; q++) {
        c.drawCircle(Offset(-6.0 + q * 4.4, -43 - sin(q * pi / 4) * 2), 1.4, Paint()..color = p.tono(0xffffff));
      }
    case 'tutu':
      for (var capa = 0; capa < 3; capa++) {
        final y = -54.0 + capa * 8;
        c.drawPath(
          Path()..addPolygon([for (var q = 0; q <= 12; q++) Offset(-24 + q * 4.2, y + (q.isEven ? 0 : 5))], false),
          _trazo(claro, 1.6),
        );
      }
    case 'princesa':
      for (final (x, y) in const [(-10.0, -48.0), (6.0, -40.0), (-4.0, -28.0), (14.0, -24.0), (-16.0, -20.0)]) {
        p.resplandor(x, y, 5, const Color(0xccfffbe0));
      }
  }
  // Ruedo de otro color.
  c.drawPath(
    Path()
      ..moveTo(-26 - ancho, bajo - 2)
      ..quadraticBezierTo(2, bajo + 6, 30 + ancho, bajo - 2),
    _trazo(p.tono(a.ruedo), 3),
  );
  c.restore();
  // Pretina en la cintura; el vestido lleva su lacito.
  final vestido = a.torso == 'vestido';
  p.caja(-15, -62, 31, 7, vestido ? a.cinto : Pincelito.oscuro(k, .78), vert: true, a: 1.2, z: .8, rad: 3);
  if (vestido) {
    for (final s in [-1.0, 1.0]) {
      p.poli([const Offset(5, -58.5), Offset(5 + s * 7, -63), Offset(5 + s * 7, -54)], a.cinto);
    }
    p.bola(5, -58.5, 2.4, 2.4, aclarar(a.cinto, .3));
  }
}

/// Lo que la niña lleva en la cabeza. false = no es de ella (lo dibuja el niño).
bool sombreroNina(Pincel p, Atuendo a, double t) {
  final c = p.c, k1 = a.cabezaCol, k2 = a.cabezaCol2;
  void coronilla() => c.drawPath(
    Path()
      ..moveTo(-20, -126)
      ..quadraticBezierTo(-22, -153, 5, -153)
      ..quadraticBezierTo(28, -152, 31, -129)
      ..quadraticBezierTo(18, -140, 4, -141)
      ..quadraticBezierTo(-10, -140, -20, -126),
    Paint()
      ..shader = Gradient.radial(const Offset(0, -148), 40, [p.tono(0xfff6b0), p.tono(rubio), p.tono(rubioOscuro)], [0, .45, 1]),
  );
  switch (a.cabeza) {
    case 'melena':
      coronilla();
    case 'lazo':
      coronilla();
      // Lazo grande arriba, hacia atrás.
      for (final s in [-1.0, 1.0]) {
        p.camino(
          Path()
            ..moveTo(-6, -150)
            ..quadraticBezierTo(-6 + s * 14, -170, -6 + s * 20, -156)
            ..quadraticBezierTo(-6 + s * 18, -146, -6, -150)
            ..close(),
          k1,
          vert: true,
          a: 1.35,
          z: .75,
        );
      }
      for (final s in [-1.0, 1.0]) {
        p.poli([const Offset(-6, -150), Offset(-6 + s * 8, -136), Offset(-6 + s * 13, -139)], Pincelito.oscuro(k1, .85));
      }
      p.bola(-6, -151, 5, 5, k2 == 0xffd24a ? k1 : k2);
    case 'cintillo':
      coronilla();
      c.drawPath(
        Path()
          ..moveTo(-19, -128)
          ..quadraticBezierTo(2, -164, 30, -133),
        _trazo(p.tono(k1, 1.1), 6),
      );
      for (var q = 0; q < 5; q++) {
        c.drawCircle(const Offset(-2, -150) + Offset(cos(q * 2 * pi / 5), sin(q * 2 * pi / 5)) * 4, 3.2, Paint()..color = p.tono(k2));
      }
      p.bola(-2, -150, 2.4, 2.4, 0xfff4c0);
    case 'corona':
      coronilla();
      final corona = Path()
        ..addPolygon(const [
          Offset(-8, -150), Offset(-10, -164), Offset(-3, -156), Offset(4, -170), //
          Offset(11, -156), Offset(18, -164), Offset(16, -150),
        ], true);
      c.drawPath(corona, Paint()..shader = Gradient.linear(const Offset(0, -170), const Offset(0, -150), [p.tono(0xfff6b0), p.tono(k1), p.tono(Pincelito.oscuro(k1, .7))], [0, .5, 1]));
      c.drawPath(corona, _trazo(p.tono(Pincelito.oscuro(k1, .6)), 1.2));
      for (final (x, y, r) in const [(4.0, -160.0, 3.4), (-6.0, -154.0, 2.2), (14.0, -154.0, 2.2)]) {
        c.drawCircle(Offset(x, y), r, Paint()..color = p.tono(k2));
        c.drawCircle(Offset(x - r * .3, y - r * .3), r * .35, Paint()..color = const Color(0xccffffff));
      }
      p.resplandor(4, -162, 14 + sin(t * 4) * 3, const Color(0x66fff4c0));
    case 'flor':
      coronilla();
      for (var q = 0; q < 5; q++) {
        final ang = q * 2 * pi / 5 + .3, o = const Offset(-10, -140) + Offset(cos(ang), sin(ang)) * 7;
        p.bola(o.dx, o.dy, 6.4, 6.4, k1);
      }
      p.bola(-10, -140, 3.6, 3.6, k2);
      for (var q = 0; q < 4; q++) {
        c.drawCircle(const Offset(-10, -140) + Offset(cos(q * 1.6), sin(q * 1.6)) * 2.2, .9, Paint()..color = p.tono(0xfff4c0));
      }
    case 'pamela':
      coronilla();
      // Sombrero de playa de ala ancha.
      p.camino(
        Path()
          ..moveTo(-12, -136)
          ..quadraticBezierTo(-12, -164, 7, -165)
          ..quadraticBezierTo(26, -164, 26, -138)
          ..close(),
        k1,
        a: 1.2,
        z: .8,
      );
      c.drawPath(
        Path()
          ..moveTo(-12, -142)
          ..quadraticBezierTo(7, -148, 26, -142),
        _trazo(p.tono(k2), 6),
      );
      p.camino(
        Path()
          ..moveTo(-46, -128)
          ..quadraticBezierTo(-20, -146, 7, -142)
          ..quadraticBezierTo(36, -144, 60, -132)
          ..quadraticBezierTo(34, -132, 7, -134)
          ..quadraticBezierTo(-20, -134, -46, -128),
        k1,
        vert: true,
        a: 1.3,
        z: .72,
      );
      for (var q = 0; q < 5; q++) {
        final ang = q * 2 * pi / 5, o = const Offset(-6, -144) + Offset(cos(ang), sin(ang)) * 4;
        p.bola(o.dx, o.dy, 3.4, 3.4, k2);
      }
    default:
      return false;
  }
  return true;
}

/// Carteras que cuelgan del hombro: rosada, dorada, de corazón o tejida.
bool dibujarCartera(Pincel p, Atuendo a) {
  final c = p.c, k = a.bolsoCol;
  switch (a.bolso) {
    case 'cartera' || 'dorada':
      c.drawPath(
        Path()
          ..moveTo(10, -92)
          ..quadraticBezierTo(-2, -76, -14, -62),
        _trazo(p.tono(Pincelito.oscuro(k, .7)), 2.6),
      );
      p.camino(
        Path()
          ..moveTo(-26, -62)
          ..lineTo(-4, -62)
          ..lineTo(-1, -40)
          ..quadraticBezierTo(-14, -37, -29, -40)
          ..close(),
        k,
        vert: true,
        a: 1.3,
        z: .75,
      );
      c.drawPath(
        Path()
          ..moveTo(-26, -62)
          ..lineTo(-4, -62)
          ..lineTo(-11, -52)
          ..lineTo(-19, -52)
          ..close(),
        Paint()..color = p.tono(Pincelito.oscuro(k, .85)),
      );
      p.bola(-15, -52, 2.6, 2.6, 0xffd24a);
      if (a.bolso == 'dorada') {
        for (final (x, y) in const [(-22.0, -46.0), (-8.0, -44.0)]) {
          p.resplandor(x, y, 5, const Color(0xccfffbe0));
        }
      }
    case 'corazon':
      p.linea(const Offset(10, -92), const Offset(-12, -60), 2.4, p.tono(Pincelito.oscuro(k, .7)));
      final h = Path()
        ..moveTo(-14, -38)
        ..cubicTo(-34, -50, -28, -68, -14, -58)
        ..cubicTo(0, -68, 6, -50, -14, -38)
        ..close();
      p.camino(h, k, a: 1.3, z: .75);
      c.drawOval(const Rect.fromLTWH(-24, -60, 6, 4), Paint()..color = const Color(0x88ffffff));
    default:
      return false;
  }
  return true;
}

/// Collar de perlas o con dije de corazón.
void dibujarCollar(Pincel p, Atuendo a) {
  final k = a.collar;
  if (k == null) return;
  final c = p.c;
  // Cae sobre el pecho, debajo de la barbilla.
  for (var q = 0; q <= 9; q++) {
    final u = q / 9, o = Offset(-13 + u * 22, -91 + sin(u * pi) * 12);
    c.drawCircle(o, a.collarTipo == 'perlas' ? 3.2 : 1.3, Paint()..color = p.tono(k));
    if (a.collarTipo == 'perlas') c.drawCircle(o - const Offset(.8, .8), .9, Paint()..color = const Color(0xeeffffff));
  }
  if (a.collarTipo == 'corazon') {
    final h = Path()
      ..moveTo(-3, -67)
      ..cubicTo(-13, -73, -12, -82, -3, -77)
      ..cubicTo(6, -82, 7, -73, -3, -67)
      ..close();
    c.drawPath(h, Paint()..color = p.tono(a.collarDije));
    c.drawPath(h, _trazo(p.tono(k), 1.2));
    p.resplandor(-5, -76, 7, const Color(0x88ffffff));
  }
}

/// Baleta: zapato bajo y redondo, con tirita.
void dibujarBaleta(Pincel p, Offset Function(double, double) q, int col) {
  miembro(p, q(-3, 2), q(12, 4), 7, 6, col);
  p.bola(q(13, 5).dx, q(13, 5).dy, 4.6, 4, col);
  p.linea(q(1, -3), q(6, 3), 1.6, p.tono(Pincelito.oscuro(col, .6)));
  p.bola(q(9, 2).dx, q(9, 2).dy, 1.8, 1.8, aclarar(col, .6));
}
