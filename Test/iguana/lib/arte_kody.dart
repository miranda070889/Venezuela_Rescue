import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Kody, el turpial sanador: cabeza, espalda y alas negras, pecho naranja, pico gris, audífonos
/// turquesa con aro naranja y micrófono, y collar turquesa con su gema. Siempre vuela.
///
/// [aleteo] es la vuelta del ala (0 a 1) y [accion] de 1 a 0 cuando acaba de sanar.

const _negro = 0x1c1c22, _naranja = 0xff9418, _turquesa = 0x2ab8c8, _gris = 0x9aa0aa;

Paint _borde([double g = 1.5]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = const Color(0xff120c08);

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

void _relleno(Pincel p, Path f, int col, {double a = 1.25, double z = .7}) {
  final b = f.getBounds();
  p.c.drawPath(f, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [p.tono(col, a), p.tono(col), p.tono(col, z)], const [0, .45, 1]));
  p.c.drawPath(f, _borde());
}

/// Corazón rojo con brillo, centrado en [o].
void dibujarCorazon(Canvas c, Offset o, double r, {double alfa = 1}) {
  final h = Path()
    ..moveTo(o.dx, o.dy + r * .95)
    ..cubicTo(o.dx - r * 1.5, o.dy - r * .1, o.dx - r * .75, o.dy - r * 1.15, o.dx, o.dy - r * .4)
    ..cubicTo(o.dx + r * .75, o.dy - r * 1.15, o.dx + r * 1.5, o.dy - r * .1, o.dx, o.dy + r * .95)
    ..close();
  c.drawPath(
    h,
    Paint()
      ..shader = Gradient.radial(o + Offset(-r * .35, -r * .45), r * 1.5, [
        Color.fromRGBO(255, 150, 150, alfa),
        Color.fromRGBO(236, 40, 52, alfa),
        Color.fromRGBO(150, 10, 24, alfa),
      ], const [0, .5, 1]),
  );
  c.drawPath(h, _trazo(Color.fromRGBO(90, 6, 14, alfa), max(1.2, r * .08)));
  c.drawOval(Rect.fromCenter(center: o + Offset(-r * .5, -r * .38), width: r * .42, height: r * .26), Paint()..color = Color.fromRGBO(255, 255, 255, .75 * alfa));
}

/// Cuánto abre el pico Kody en el instante [t] (0 cerrado, 1 abierto): canta en ráfagas de
/// tres piídos y luego descansa.
double picoKody(double t) {
  final u = t % 2.6;
  return u < .9 ? sin(u / .3 * pi).abs() : 0;
}

/// Un ala negra articulada (brazo y mano) con plumas en el borde y la franja blanca. Nace en
/// (0,0); [fase] es el ángulo del aleteo (0 a 2π). La mano va un poco atrasada respecto del
/// brazo, así el ala se dobla al subir y se estira al bajar, como un ala de verdad.
void _ala(Pincel p, double fase, {double oscuro = 1}) {
  final c = p.c;
  final a1 = .55 + .75 * sin(fase), a2 = a1 + .15 + .45 * sin(fase - 1.25);
  Offset dir(double a) => Offset(-cos(a), -sin(a));
  Offset nor(Offset d) => Offset(d.dy, -d.dx);
  const l1 = 14.0, l2 = 21.0;
  final d1 = dir(a1), d2 = dir(a2), n1 = nor(d1), n2 = nor(d2);
  final e = d1 * l1, tip = e + d2 * l2;
  // Borde de atrás: primarias en la mano (largas, barridas hacia la punta) y secundarias en el brazo.
  final plumas = <Offset>[
    tip,
    for (final u in const [.8, .6, .4, .2]) e + d2 * (l2 * u) + n2 * (7 + 7 * (1 - u)) - d2 * 2,
    e + n1 * 13 + d1 * .5,
    for (final v in const [.66, .33]) d1 * (l1 * v) + n1 * 12,
    n1 * 8 + d1 * -2,
  ];
  final ala = Path()
    ..moveTo(3, 1)
    ..quadraticBezierTo(e.dx * .5 - n1.dx * 3.5, e.dy * .5 - n1.dy * 3.5, e.dx - n1.dx * 1.5, e.dy - n1.dy * 1.5)
    ..quadraticBezierTo(e.dx + d2.dx * l2 * .55 - n2.dx * 2, e.dy + d2.dy * l2 * .55 - n2.dy * 2, tip.dx, tip.dy);
  for (var i = 1; i < plumas.length; i++) {
    final a = plumas[i - 1], b = plumas[i];
    // Muesca entre pluma y pluma: el control se mete hacia el borde de adelante.
    final m = (a + b) / 2, hacia = i <= 5 ? n2 : n1;
    ala.quadraticBezierTo(m.dx - hacia.dx * 1.6, m.dy - hacia.dy * 1.6, b.dx, b.dy);
  }
  ala.close();
  _relleno(p, ala, oscuro < 1 ? 0x101014 : _negro, a: 1.6);
  // Raquis de las plumas.
  final raya = _trazo(p.tono(0x3a3a44), 1);
  for (var i = 1; i <= 4; i++) {
    final u = 1 - i * .2;
    c.drawLine(e + d2 * (l2 * u) + n2 * 1.5, plumas[i] - n2 * 1.2, raya);
  }
  c.drawLine(e * .66 + n1 * 3, plumas[6] - n1 * 1.5, raya);
  // La franja blanca del turpial, a lo largo del brazo.
  c.drawLine(d1 * 2 + n1 * 5.5, e + n1 * 5.5 + d2 * 3, _trazo(p.tono(0xf4f4f0).withValues(alpha: oscuro), 2.4));
}

/// Kody de lado, volando hacia la derecha. El cuerpo queda centrado cerca de (0,-30).
void dibujarKody(Pincel p, {double aleteo = 0, double accion = 0, double pico = 0}) {
  // El cuerpo sube un poco con cada golpe de ala hacia abajo.
  final c = p.c, fase = aleteo * 2 * pi, sube = sin(fase) * 1.8;
  c.save();
  c.translate(0, sube);
  // Ala de atrás.
  c.save();
  c.translate(-8, -37);
  _ala(p, fase - .35, oscuro: .7);
  c.restore();
  // Cola larga.
  // Cola larga en abanico, con las puntas de las plumas.
  final cola = Path()
    ..moveTo(-14, -35)
    ..cubicTo(-26, -36, -38, -34, -48, -30)
    ..cubicTo(-51, -28, -51, -25.5, -48, -24.5)
    ..cubicTo(-51, -22.5, -50.5, -19.5, -47, -19)
    ..cubicTo(-49.5, -16.5, -48, -13.5, -44, -14)
    ..cubicTo(-34, -16, -24, -19, -12, -22)
    ..close();
  _relleno(p, cola, _negro, a: 1.8);
  for (final y in [-27.0, -21.5]) {
    c.drawLine(Offset(-20, y + (y + 24) * .2), Offset(-46, y), _trazo(p.tono(0x3e3e4a), 1));
  }
  // Patas recogidas, con sus aros naranja.
  for (final x in [-6.0, 1.0]) {
    c.drawLine(Offset(x, -17), Offset(x - 5, -10), _trazo(p.tono(_gris), 2.6));
    c.drawLine(Offset(x - 5, -10), Offset(x - 9, -9), _trazo(p.tono(_gris), 1.8));
    c.drawLine(Offset(x - 2, -15), Offset(x - 3.4, -13), _trazo(p.tono(_naranja, 1.1), 3));
  }
  // Pecho naranja y espalda negra.
  final cuerpo = Path()..addOval(Rect.fromCenter(center: const Offset(-1, -28), width: 38, height: 26));
  c.drawPath(cuerpo, Paint()..shader = Gradient.radial(const Offset(4, -24), 22, [p.tono(0xffc050, 1.1), p.tono(_naranja), p.tono(0xd86a08)], const [0, .55, 1]));
  c.drawPath(cuerpo, _borde());
  final espalda = Path()
    ..moveTo(-19, -31)
    ..cubicTo(-15, -42, 4, -44, 12, -37)
    ..lineTo(9, -31)
    ..cubicTo(0, -33, -10, -31, -19, -26)
    ..close();
  _relleno(p, espalda, _negro, a: 1.7);
  // Plumitas del pecho.
  for (final (x, y) in const [(4.0, -22.0), (-4.0, -20.0), (8.0, -28.0)]) {
    c.drawArc(Rect.fromCenter(center: Offset(x, y), width: 6, height: 4), .2, 2.6, false, _trazo(p.tono(0xd86a08).withValues(alpha: .8), 1));
  }
  // Cabeza negra con la pechera que baja al pecho.
  final babero = Path()
    ..moveTo(5, -36)
    ..cubicTo(6, -29, 9, -27, 11, -26)
    ..cubicTo(12, -28, 14, -27.5, 15, -26)
    ..cubicTo(16, -28, 18, -28, 19, -27)
    ..cubicTo(21, -30, 22, -33, 21, -37)
    ..close();
  _relleno(p, babero, _negro, a: 1.6);
  final cabeza = Rect.fromCircle(center: const Offset(13, -41), radius: 11.5);
  c.drawOval(cabeza, Paint()..shader = Gradient.radial(const Offset(10, -46), 13, [p.tono(0x4a4a56), p.tono(_negro), p.tono(0x08080c)], const [0, .55, 1]));
  c.drawOval(cabeza, _borde());
  // Collar turquesa con gema naranja.
  c.drawPath(
    Path()
      ..moveTo(3, -33)
      ..quadraticBezierTo(10, -28, 19, -31),
    _trazo(const Color(0xff120c08), 4.6),
  );
  c.drawPath(
    Path()
      ..moveTo(3, -33)
      ..quadraticBezierTo(10, -28, 19, -31),
    _trazo(p.tono(_turquesa, 1.1), 3),
  );
  final gema = Path()..addPolygon(const [Offset(11, -31.5), Offset(14, -29.5), Offset(11, -26.5), Offset(8, -29.5)], true);
  c.drawPath(gema, Paint()..color = p.tono(_naranja, 1.15));
  c.drawPath(gema, _borde(1));
  // Pico gris: la mandíbula de abajo gira en la comisura para abrir y cerrar el pico.
  const comisura = Offset(21.5, -40);
  c.save();
  c.translate(comisura.dx, comisura.dy);
  c.rotate(.42 * pico.clamp(0, 1));
  c.translate(-comisura.dx, -comisura.dy);
  final abajo = Path()
    ..moveTo(21.5, -40.6)
    ..lineTo(35.5, -40.4)
    ..quadraticBezierTo(29, -37, 22, -35.8)
    ..close();
  c.drawPath(abajo, Paint()..shader = Gradient.linear(const Offset(0, -41), const Offset(0, -36), [p.tono(0x8a909a), p.tono(0x4e545e)]));
  c.drawPath(abajo, _borde(1.2));
  c.restore();
  if (pico > .15) {
    // Por dentro de la boca.
    c.drawPath(
      Path()
        ..moveTo(22, -40.4)
        ..lineTo(22 + 11 * cos(.42 * pico), -40.4 + 11 * sin(.42 * pico))
        ..lineTo(32, -40.6)
        ..close(),
      Paint()..color = p.tono(0xc8485a),
    );
  }
  final arriba = Path()
    ..moveTo(22, -45)
    ..quadraticBezierTo(30, -44.4, 38, -40.6)
    ..quadraticBezierTo(37, -39.6, 35.5, -40.2)
    ..lineTo(21.5, -40.4)
    ..close();
  c.drawPath(arriba, Paint()..shader = Gradient.linear(const Offset(0, -45), const Offset(0, -40), [p.tono(0xe2e6ec), p.tono(_gris)]));
  c.drawPath(arriba, _borde(1.3));
  c.drawCircle(const Offset(26, -43), .8, Paint()..color = const Color(0xff4a4e56));
  // Ojo café con brillo.
  const ojo = Offset(17.5, -44);
  c.drawCircle(ojo, 4.2, Paint()..color = const Color(0xfff6f0e4));
  c.drawCircle(ojo + const Offset(.5, .2), 3.3, Paint()..shader = Gradient.radial(ojo + const Offset(.5, 1.2), 3.4, const [Color(0xffe0a050), Color(0xffa8601c), Color(0xff5a300c)], const [0, .5, 1]));
  c.drawCircle(ojo + const Offset(.8, .2), 1.9, Paint()..color = const Color(0xff0a0604));
  c.drawCircle(ojo + const Offset(-.4, -1.2), 1, Paint()..color = const Color(0xffffffff));
  c.drawCircle(ojo, 4.2, _borde(1));
  c.drawArc(Rect.fromCircle(center: ojo + const Offset(0, -1), radius: 5.6), pi * 1.15, pi * .55, false, _trazo(const Color(0xbbffffff), 1));
  // Audífonos: diadema, auricular con aro naranja y el micrófono.
  c.drawPath(
    Path()
      ..moveTo(5, -44)
      ..quadraticBezierTo(9, -57, 20, -51),
    _trazo(const Color(0xff120c08), 5),
  );
  c.drawPath(
    Path()
      ..moveTo(5, -44)
      ..quadraticBezierTo(9, -57, 20, -51),
    _trazo(p.tono(_turquesa, 1.1), 3.2),
  );
  c.drawPath(
    Path()
      ..moveTo(9, -36)
      ..quadraticBezierTo(14, -31, 21, -32),
    _trazo(const Color(0xff2a2e36), 1.8),
  );
  c.drawOval(Rect.fromCenter(center: const Offset(21.5, -32), width: 4, height: 3), Paint()..color = const Color(0xff1a1c22));
  const oido = Offset(7, -41);
  c.drawCircle(oido, 6.8, Paint()..shader = Gradient.radial(oido + const Offset(-2, -2), 8, [p.tono(0x8af0f8), p.tono(_turquesa), p.tono(0x14707c)], const [0, .5, 1]));
  c.drawCircle(oido, 6.8, _borde(1.3));
  c.drawCircle(oido, 4, Paint()..color = const Color(0xff1c2028));
  p.resplandor(oido.dx, oido.dy, 7, const Color(0x55ff9a30));
  c.drawCircle(oido, 2.8, _trazo(const Color(0xffffa030), 1.4));
  // Ala de adelante.
  c.save();
  c.translate(-4, -34);
  _ala(p, fase);
  c.restore();
  c.restore();
  // Acaba de sanar: un corazoncito que sube.
  if (accion > 0) dibujarCorazon(c, Offset(8, -66 - (1 - accion) * 14), 7, alfa: accion.clamp(0, 1));
}

/// Kody de espaldas, volando sobre el carro (en el mundo de la carrera).
void dibujarKodyEspalda(Pincel p, {double aleteo = 0, double accion = 0}) {
  // Suave: la punta del ala va atrasada respecto del brazo.
  final c = p.c, s = sin(aleteo * 2 * pi), s2 = sin(aleteo * 2 * pi - 1.1);
  // Alas abiertas a los dos lados.
  for (final lado in [-1.0, 1.0]) {
    c.save();
    c.translate(lado * 6, -34);
    c.scale(lado, 1);
    final ala = Path()
      ..moveTo(0, -4)
      ..cubicTo(12, -8 - 12 * s, 30, -12 - 14 * s - 6 * s2, 42, -10 - 12 * s - 12 * s2)
      ..cubicTo(38, -6 - 10 * s - 7 * s2, 37, -3 - 9 * s - 5 * s2, 33, -1 - 8 * s - 3 * s2)
      ..cubicTo(28, 1 - 5 * s, 22, 3 - 3 * s, 16, 4)
      ..cubicTo(10, 6, 4, 6, 0, 4)
      ..close();
    _relleno(p, ala, _negro, a: 1.6);
    c.drawLine(Offset(8, 1), Offset(26, -4 - 7 * s - 2 * s2), _trazo(p.tono(0xf4f4f0), 2));
    c.restore();
  }
  // Cola hacia abajo.
  _relleno(
    p,
    Path()
      ..moveTo(-5, -22)
      ..lineTo(-7, -2)
      ..quadraticBezierTo(0, 2, 7, -2)
      ..lineTo(5, -22)
      ..close(),
    _negro,
    a: 1.8,
  );
  // Cuerpo: naranja a los lados, espalda negra.
  c.drawOval(Rect.fromCenter(center: const Offset(0, -30), width: 30, height: 26), Paint()..color = p.tono(_naranja));
  c.drawOval(Rect.fromCenter(center: const Offset(0, -30), width: 30, height: 26), _borde());
  _relleno(p, Path()..addOval(Rect.fromCenter(center: const Offset(0, -33), width: 22, height: 24)), _negro, a: 1.7);
  // Cabeza con la diadema de los audífonos.
  final cabeza = Rect.fromCircle(center: const Offset(0, -48), radius: 10);
  c.drawOval(cabeza, Paint()..shader = Gradient.radial(const Offset(-3, -52), 12, [p.tono(0x4a4a56), p.tono(_negro)], const [0, 1]));
  c.drawOval(cabeza, _borde());
  c.drawArc(Rect.fromCircle(center: const Offset(0, -48), radius: 11), pi * 1.05, pi * .9, false, _trazo(p.tono(_turquesa, 1.1), 3));
  for (final lado in [-1.0, 1.0]) {
    final o = Offset(lado * 11, -46);
    c.drawCircle(o, 4.6, Paint()..color = p.tono(_turquesa));
    c.drawCircle(o, 4.6, _borde(1.2));
    c.drawCircle(o, 2.2, _trazo(const Color(0xffffa030), 1.2));
  }
  if (accion > 0) dibujarCorazon(c, Offset(0, -70 - (1 - accion) * 14), 7, alfa: accion.clamp(0, 1));
}
