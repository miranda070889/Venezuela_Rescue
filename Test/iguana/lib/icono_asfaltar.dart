import 'package:flutter/material.dart';

/// El dibujo del botón de asfaltar: un camión de volteo amarillo que riega asfalto negro y
/// deja detrás la calle nueva con su raya.
class IconoAsfaltar extends StatelessWidget {
  const IconoAsfaltar({super.key, required this.tam});
  final double tam;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(tam), painter: const _PintaAsfaltar());
}

class _PintaAsfaltar extends CustomPainter {
  const _PintaAsfaltar();

  static const _linea = Color(0xff1c2230), _amarillo = Color(0xffffc21f), _negro = Color(0xff2c2e36);

  @override
  void paint(Canvas canvas, Size size) {
    // Se dibuja en una caja de 100 × 100.
    final c = canvas
      ..save()
      ..scale(size.width / 100, size.height / 100);
    final borde = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeJoin = StrokeJoin.round
      ..color = _linea;
    void forma(Path f, Color k) => c
      ..drawPath(f, Paint()..color = k)
      ..drawPath(f, borde);

    // La calle: adelante la tierra rota; detrás, el asfalto nuevo, más alto y con su raya.
    forma(Path()..addRRect(RRect.fromLTRBR(46, 80, 98, 92, const Radius.circular(3))), const Color(0xffc9a06a));
    forma(Path()..addRRect(RRect.fromLTRBR(2, 76, 56, 93, const Radius.circular(4))), _negro);
    for (final x in [8.0, 25.0, 42.0]) {
      c.drawRect(Rect.fromLTWH(x, 83, 10, 3.6), Paint()..color = Colors.white);
    }
    // El asfalto que cae del volteo.
    forma(
      Path()
        ..moveTo(16, 51)
        ..quadraticBezierTo(7, 62, 5, 77)
        ..lineTo(27, 77)
        ..quadraticBezierTo(25, 64, 27, 55)
        ..close(),
      _negro,
    );
    // El chasis y el volteo levantado, con el asfalto asomado.
    c.drawRect(const Rect.fromLTRB(30, 62, 90, 69), Paint()..color = _linea);
    forma(
      Path()
        ..moveTo(21, 44)
        ..quadraticBezierTo(34, 22, 55, 20)
        ..lineTo(58, 30)
        ..lineTo(24, 50)
        ..close(),
      _negro,
    );
    forma(
      Path()
        ..moveTo(14, 46)
        ..lineTo(60, 23)
        ..lineTo(62, 47)
        ..lineTo(30, 63)
        ..close(),
      _amarillo,
    );
    for (final x in [33.0, 46.0]) {
      c.drawLine(Offset(x, 39 - (x - 33) * .5), Offset(x + 6, 56 - (x - 33) * .5), borde);
    }
    // La cabina con su vidrio.
    forma(
      Path()
        ..moveTo(65, 36)
        ..lineTo(82, 36)
        ..lineTo(90, 51)
        ..lineTo(95, 54)
        ..lineTo(95, 70)
        ..lineTo(65, 70)
        ..close(),
      const Color(0xffff8a1a),
    );
    forma(
      Path()
        ..moveTo(71, 41)
        ..lineTo(79, 41)
        ..lineTo(84, 52)
        ..lineTo(71, 52)
        ..close(),
      const Color(0xffbfeaff),
    );
    // Las ruedas.
    for (final x in [42.0, 79.0]) {
      c
        ..drawCircle(Offset(x, 72), 9.5, Paint()..color = _linea)
        ..drawCircle(Offset(x, 72), 4.2, Paint()..color = const Color(0xffe8edf2));
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_PintaAsfaltar old) => false;
}
