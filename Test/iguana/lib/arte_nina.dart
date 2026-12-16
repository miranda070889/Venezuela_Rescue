import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_objetos.dart';
import 'arte_personajes.dart';

/// La niña: su cabello, falda y sus accesorios. Mismas medidas que el niño.

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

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
      if (dibujarObjeto(p, nombreBolso(a), en: bolsoLado)) {
        if (a.bolso == 'dorada') {
          for (final (x, y) in const [(-21.0, -46.0), (-7.0, -50.0)]) {
            p.resplandor(x, y, 4.5, const Color(0xccfffbe0));
          }
        }
        return true;
      }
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
      if (dibujarObjeto(p, nombreBolso(a), en: bolsoLado)) return true;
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
