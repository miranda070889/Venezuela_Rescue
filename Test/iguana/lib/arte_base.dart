import 'dart:math';
import 'dart:ui';

/// Pincel con luz: [l] va de 0 (apagón, luz de luna) a 1 (volvió la luz).
class Pincel {
  Pincel(this.c, this.l, [int semilla = 5]) : r = Random(semilla);
  final Canvas c;
  final double l;
  final Random r;

  Color tono(int hex, [double f = 1]) {
    final k = Color(hex | 0xff000000);
    double m(double v, double noche, double dia, double base) =>
        (v * (noche + (dia - noche) * l) * f + base * (1 - l * .6)).clamp(0.0, 1.0);
    // De noche se tiñe de azul, pero nunca queda negro.
    return Color.from(
      alpha: 1,
      red: m(k.r, .30, 1.0, .02),
      green: m(k.g, .36, .90, .03),
      blue: m(k.b, .56, .78, .07),
    );
  }

  Paint _grad(Rect b, int col, bool vert, double a, double z) => Paint()
    ..shader = Gradient.linear(
      vert ? b.topCenter : b.centerLeft,
      vert ? b.bottomCenter : b.centerRight,
      [tono(col, a), tono(col, z)],
    );

  void camino(Path p, int col, {bool vert = false, double a = 1.14, double z = .66}) =>
      c.drawPath(p, _grad(p.getBounds(), col, vert, a, z));

  void caja(double x, double y, double w, double h, int col,
      {bool vert = false, double a = 1.14, double z = .66, double rad = 0}) {
    final b = Rect.fromLTWH(x, y, w, h);
    c.drawRRect(RRect.fromRectAndRadius(b, Radius.circular(rad)), _grad(b, col, vert, a, z));
  }

  void poli(List<Offset> o, int col, {bool vert = false, double a = 1.1, double z = .75}) =>
      camino(Path()..addPolygon(o, true), col, vert: vert, a: a, z: z);

  void bola(double x, double y, double rx, double ry, int col) {
    c.save();
    c.translate(x, y);
    c.scale(rx, ry);
    c.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = Gradient.radial(const Offset(-.35, -.45), 1.5,
            [tono(col, 1.3), tono(col, .95), tono(col, .5)], [0, .45, 1]),
    );
    c.restore();
  }

  void linea(Offset a, Offset b, double g, Color k) => c.drawLine(
      a,
      b,
      Paint()
        ..color = k
        ..strokeWidth = g
        ..strokeCap = StrokeCap.round);

  /// Manchas, chorreados y grano para que la pared no se vea plana.
  void desgaste(Rect b, {double f = 1}) {
    c.save();
    c.clipRect(b);
    final n = (b.width * b.height / 900 * f).round().clamp(10, 700);
    for (var i = 0; i < n; i++) {
      final o = Offset(b.left + r.nextDouble() * b.width, b.top + r.nextDouble() * b.height);
      final k = r.nextBool() ? const Color(0xffffffff) : const Color(0xff000000);
      c.drawOval(
        Rect.fromCenter(center: o, width: 1 + r.nextDouble() * 5, height: 1 + r.nextDouble() * 3),
        Paint()..color = k.withValues(alpha: .03 + r.nextDouble() * .05),
      );
    }
    for (var i = 0; i < b.width / 22 * f; i++) {
      final x = b.left + r.nextDouble() * b.width;
      final w = 2 + r.nextDouble() * 7, h = b.height * (.1 + r.nextDouble() * .35);
      c.drawRect(
        Rect.fromLTWH(x, b.top, w, h),
        Paint()
          ..shader = Gradient.linear(Offset(0, b.top), Offset(0, b.top + h),
              [const Color(0x2a000000), const Color(0x00000000)]),
      );
    }
    // Sombra de contacto abajo.
    c.drawRect(
      b,
      Paint()
        ..shader = Gradient.linear(b.bottomCenter, b.topCenter,
            [const Color(0x55000000), const Color(0x00000000)], [0, .3]),
    );
    c.restore();
  }

  void muro(double x, double y, double w, double h, int col, {double a = 1.1, double z = .78}) {
    caja(x, y, w, h, col, a: a, z: z);
    desgaste(Rect.fromLTWH(x, y, w, h));
  }

  void cornisa(double x, double y, double w, int col, [double h = 8]) {
    caja(x, y, w, h, col, vert: true, a: 1.3, z: .7);
    c.drawRect(
      Rect.fromLTWH(x + 2, y + h, w - 4, 7),
      Paint()
        ..shader = Gradient.linear(Offset(0, y + h), Offset(0, y + h + 7),
            [const Color(0x77000000), const Color(0x00000000)]),
    );
  }

  Path arco(double x, double y, double w, double h) => Path()
    ..moveTo(x, y + h)
    ..lineTo(x, y + w / 2)
    ..arcTo(Rect.fromLTWH(x, y, w, w), pi, pi, false)
    ..lineTo(x + w, y + h)
    ..close();

  void ventana(double x, double y, double w, double h,
      {bool ar = false, bool marco = true, int col = 0xd8ccb4, int vid = 0xffc46a}) {
    Path f(double m) => ar
        ? arco(x - m, y - m, w + 2 * m, h + m * 2)
        : (Path()..addRect(Rect.fromLTWH(x - m, y - m, w + 2 * m, h + 2 * m)));
    if (marco) camino(f(3), col);
    final on = r.nextDouble() < .82;
    final apag = Color.lerp(const Color(0xff16203c), const Color(0xff2d3c62), r.nextDouble())!;
    final k = Color(vid | 0xff000000);
    final p = f(0), b = p.getBounds();
    final luz = on ? l : l * .12;
    c.drawPath(
      p,
      Paint()
        ..shader = Gradient.linear(b.topLeft, b.bottomRight, [
          Color.lerp(apag, Color.lerp(k, const Color(0xffffffff), .45), luz)!,
          Color.lerp(apag, k, luz * .9)!,
        ]),
    );
    c.save();
    c.clipPath(p);
    // Reflejo del vidrio.
    c.drawPath(
      Path()
        ..addPolygon([
          b.topLeft,
          b.topLeft + Offset(w * .5, 0),
          b.bottomLeft + Offset(w * .1, -h * .2),
          b.centerLeft,
        ], true),
      Paint()..color = const Color(0x18ffffff),
    );
    c.drawRect(Rect.fromLTWH(x, y, w, 3), Paint()..color = const Color(0x55000000));
    c.restore();
    linea(Offset(x + w / 2, b.top), Offset(x + w / 2, b.bottom), 1.6, tono(col, .7));
    linea(Offset(x, y + h * .5), Offset(x + w, y + h * .5), 1.6, tono(col, .7));
    if (marco) cornisa(x - 5, y + h + 2, w + 10, col, 4);
    if (luz > .5) resplandor(x + w / 2, y + h / 2, max(w, h) * 1.25, k.withValues(alpha: .20));
  }

  void resplandor(double x, double y, double rad, Color k) => c.drawCircle(
      Offset(x, y),
      rad,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(Offset(x, y), rad,
            [k, k.withValues(alpha: k.a * .35), k.withValues(alpha: 0)], [0, .4, 1]));

  /// Foco cálido que baña la fachada, solo con luz.
  void reflector(double x, double y, double rad, [double f = .42]) {
    if (l > 0) resplandor(x, y, rad, const Color(0xffffb45a).withValues(alpha: f * l));
  }

  void cupula(double x, double y, double rx, double ry, int col) {
    final p = Path()
      ..addArc(Rect.fromLTWH(x - rx, y - ry, rx * 2, ry * 2), pi, pi)
      ..close();
    c.drawPath(
      p,
      Paint()
        ..shader = Gradient.radial(Offset(x - rx * .4, y - ry * .65), rx * 1.7,
            [tono(col, 1.7), tono(col, 1), tono(col, .42)], [0, .4, 1]),
    );
    c.save();
    c.clipPath(p);
    for (final k in [.22, .55, .83]) {
      final o = Rect.fromLTWH(x - rx * k, y - ry, rx * 2 * k, ry * 2);
      c.drawArc(o, pi, pi, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(2, rx * .045)
        ..color = tono(col, .55));
      c.drawArc(o.shift(const Offset(-1.5, 0)), pi, pi, false, Paint()
        ..style = PaintingStyle.stroke
        ..color = tono(col, 1.8).withValues(alpha: .6));
    }
    for (var i = 1; i < ry / 8; i++) {
      c.drawLine(Offset(x - rx, y - i * 8), Offset(x + rx, y - i * 8),
          Paint()..color = const Color(0x1c000000));
    }
    c.restore();
  }

  void cruz(double x, double y, double h) {
    final k = tono(0xf4e8c8, 1.2);
    linea(Offset(x, y), Offset(x, y - h), 3.4, k);
    linea(Offset(x - h * .3, y - h * .65), Offset(x + h * .3, y - h * .65), 3.4, k);
  }

  void letrero(String t, double x, double y, double tam, int col) {
    final p = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: tam))
      ..pushStyle(TextStyle(
        color: Color.lerp(tono(col), Color(col | 0xff000000), l),
        fontFamily: 'Segoe UI',
        fontSize: tam,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
        shadows: [
          if (l > .5) const Shadow(color: Color(0xccffd080), blurRadius: 14),
          const Shadow(color: Color(0xaa000000), offset: Offset(1.5, 2)),
        ],
      ))
      ..addText(t);
    final g = p.build()..layout(const ParagraphConstraints(width: 900));
    c.drawParagraph(g, Offset(x - 450, y - g.height / 2));
  }

  /// Copa de hojas: capas de sombra, medio y brillo de luna.
  void copa(double x, double y, double rx, double ry, int col, [int n = 420]) {
    final hoja = Path()
      ..moveTo(-1, 0)
      ..quadraticBezierTo(0, -.55, 1, 0)
      ..quadraticBezierTo(0, .55, -1, 0);
    final nubes = [
      for (var i = 0; i < 9; i++)
        Offset(x + (r.nextDouble() - .5) * rx * 1.35, y + (r.nextDouble() - .5) * ry * 1.1),
    ];
    for (final b in nubes) {
      c.drawOval(Rect.fromCenter(center: b, width: rx * .95, height: ry * .95),
          Paint()..color = tono(col, .38));
    }
    for (var i = 0; i < n; i++) {
      final b = nubes[r.nextInt(nubes.length)];
      final a = r.nextDouble() * 2 * pi, d = sqrt(r.nextDouble());
      final o = b + Offset(cos(a) * rx * .52 * d, sin(a) * ry * .52 * d);
      final alto = ((y + ry - o.dy) / (2 * ry)).clamp(0.0, 1.0);
      final izq = ((x + rx - o.dx) / (2 * rx)).clamp(0.0, 1.0);
      final f = .42 + (alto * .7 + izq * .25) * (i / n) * 1.25 + r.nextDouble() * .14;
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(r.nextDouble() * pi * 2);
      c.scale(5 + r.nextDouble() * 6);
      c.drawPath(hoja, Paint()..color = tono(col, f));
      c.restore();
    }
  }

  void rama(Offset a, Offset b, double g1, double g2, int col) {
    final d = b - a, n = Offset(-d.dy, d.dx) / d.distance;
    poli([a + n * g1, b + n * g2, b - n * g2, a - n * g1], col, a: 1.4, z: .45);
    c.drawCircle(b, g2 * .95, Paint()..color = tono(col, .85));
  }

  void palma(double x, double h, [double s = 1]) {
    var p = Offset(x, 0);
    for (var i = 0; i < 12; i++) {
      final q = Offset(x + 22 * s * pow((i + 1) / 12, 2), -h * (i + 1) / 12);
      rama(p, q, (11 - i * .35) * s, (10.5 - i * .35) * s, 0x7a624a);
      linea(q + Offset(-9 * s, 1), q + Offset(9 * s, 1), 1.6, tono(0x33261a));
      p = q;
    }
    for (var k = 0; k < 13; k++) {
      final a = -pi * (k + .2) / 12 + r.nextDouble() * .1, L = (120 + r.nextDouble() * 30) * s;
      final punta = p + Offset(cos(a) * L * 1.15, sin(a) * L * .55 + L * .42);
      final ctrl = p + Offset(cos(a) * L * .6, sin(a) * L * .95);
      Offset b(double t) => p * ((1 - t) * (1 - t)) + ctrl * (2 * t * (1 - t)) + punta * (t * t);
      for (var t = .06; t < 1; t += .035) {
        final o = b(t), g = b(min(1, t + .03)) - o, u = g / max(.01, g.distance);
        final largo = 34 * s * sin(pi * (.12 + t * .85));
        for (final sg in [-1.0, 1.0]) {
          final nn = Offset(-u.dy, u.dx) * sg;
          linea(o, o + nn * largo * .7 + u * largo * .7 + Offset(0, largo * .25), 2.3 * s,
              tono(0x4c8a38, (sg < 0 ? 1.05 : .62) + r.nextDouble() * .2));
        }
      }
      c.drawPath(
        Path()
          ..moveTo(p.dx, p.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy, punta.dx, punta.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 * s
          ..color = tono(0x7da24e),
      );
    }
    for (var k = 0; k < 4; k++) {
      bola(p.dx - 14 * s + k * 9 * s, p.dy + 10 * s + (k % 2) * 6, 8 * s, 9 * s, 0x7c6a2c);
    }
  }

  void arbusto(double x, double y, double rad, {bool flores = false}) {
    copa(x, y - rad * .55, rad, rad * .75, 0x3f7a33, (rad * 4).round());
    if (!flores) return;
    for (var i = 0; i < rad / 7; i++) {
      final o = Offset(x + (r.nextDouble() - .5) * rad * 1.6, y - rad * (.2 + r.nextDouble() * .85));
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * pi / 5 + i;
        bola(o.dx + cos(a) * 5, o.dy + sin(a) * 5, 5, 4.4, 0xe02c30);
      }
      linea(o, o + const Offset(4, 5), 1.6, tono(0xffd94a));
    }
  }
}
