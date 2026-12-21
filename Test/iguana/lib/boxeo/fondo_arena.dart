/// El fondo de las pantallas de inicio y de escoger: una arena llena de gente, con luces que se pasean
/// y destellos de cámaras. El dibujo ya viene hecho (herramientas/pintar_fondos.py); aquí solo se mueve la luz.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import 'modalidad.dart';

class FondoArena extends StatefulWidget {
  const FondoArena({super.key, required this.modalidad, required this.child});

  /// El boxeo tiene su ring; la calle, su octágono.
  final Modalidad modalidad;
  final Widget child;
  @override
  State<FondoArena> createState() => _FondoArenaState();
}

class _FondoArenaState extends State<FondoArena> with SingleTickerProviderStateMixin {
  late final _reloj = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Quien pidió menos movimiento en su teléfono ve las luces quietas.
    MediaQuery.disableAnimationsOf(context) ? _reloj.stop() : _reloj.repeat();
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff0d1220),
    child: Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: Image.asset('assets/boxeo/fondo_${widget.modalidad.name}.webp', fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true),
        ),
        IgnorePointer(child: RepaintBoundary(child: CustomPaint(painter: _Luces(_reloj)))),
        widget.child,
      ],
    ),
  );
}

/// Tres haces de luz y los destellos de las cámaras del público: pocas figuras y sin desenfoque, para que no pese.
class _Luces extends CustomPainter {
  _Luces(this.reloj) : super(repaint: reloj);
  final Animation<double> reloj;

  /// Dónde brilla cada destello (partes del ancho y del alto) y cuándo.
  static final _brillos = () {
    final a = Random(3);
    return [for (var i = 0; i < 16; i++) (a.nextDouble(), .16 + .40 * a.nextDouble(), a.nextDouble(), .5 + .5 * a.nextDouble())];
  }();

  static const _colores = [Color(0xffff5a4a), Color(0xfffff0d0), Color(0xff4a8cff)];

  @override
  void paint(Canvas c, Size t) {
    final f = reloj.value * 2 * pi, p = Paint()..blendMode = BlendMode.plus;
    for (final (i, color) in _colores.indexed) {
      final o = Offset(t.width * (.16 + .34 * i), t.height * .08);
      final hacia = t.width * (.5 + .42 * sin(f * (i + 1) + i * 2.1)), ancho = t.width * .10;
      p.shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: .24), color.withValues(alpha: 0)]).createShader(Rect.fromLTWH(0, o.dy, t.width, t.height * .9));
      c.drawPath(
        Path()
          ..moveTo(o.dx - 5, o.dy)
          ..lineTo(o.dx + 5, o.dy)
          ..lineTo(hacia + ancho, t.height)
          ..lineTo(hacia - ancho, t.height)
          ..close(),
        p,
      );
    }
    p.shader = null;
    for (final (x, y, cuando, tam) in _brillos) {
      // Cada una se enciende tres veces por vuelta.
      final k = pow(max(0, sin((reloj.value * 3 + cuando) * 2 * pi)), 3).toDouble();
      if (k < .05) continue;
      final o = Offset(x * t.width, y * t.height), r = t.height * .030 * tam * (.5 + .5 * k), n = r * .16;
      p.color = Colors.white.withValues(alpha: .9 * k);
      c.drawPath(
        Path()
          ..moveTo(o.dx, o.dy - r)
          ..lineTo(o.dx + n, o.dy - n)
          ..lineTo(o.dx + r, o.dy)
          ..lineTo(o.dx + n, o.dy + n)
          ..lineTo(o.dx, o.dy + r)
          ..lineTo(o.dx - n, o.dy + n)
          ..lineTo(o.dx - r, o.dy)
          ..lineTo(o.dx - n, o.dy - n)
          ..close(),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Luces v) => false;
}
