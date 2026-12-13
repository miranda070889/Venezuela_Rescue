part of 'pintor.dart';

/// Toques de fantasía para los niños: arcoíris, chispitas mágicas que flotan, destellos en los
/// mangos y mariposas. Todo sale de imágenes preparadas una sola vez, y en un teléfono lento
/// (modo ligero) casi nada de esto se dibuja.
extension PintorFantasia on Pintor {
  /// Color más saturado: el cielo se ve más vivo sin cambiar de tono.
  static Color saturar(Color k, double f) {
    final l = .3 * k.r + .59 * k.g + .11 * k.b;
    double s(double v) => (l + (v - l) * f).clamp(0.0, 1.0);
    return Color.from(alpha: k.a, red: s(k.r), green: s(k.g), blue: s(k.b));
  }

  /// Estrellita de cuatro puntas con su halo (blanca: se tiñe al pegarla).
  Image get _estrellita => _sprite('estrellita', const Rect.fromLTWH(-32, -32, 64, 64), 1, (c) {
    c.drawCircle(Offset.zero, 30, Paint()..shader = Gradient.radial(Offset.zero, 30, const [Color(0x99ffffff), Color(0x00ffffff)]));
    c.drawPath(
      Path()
        ..moveTo(0, -30)
        ..quadraticBezierTo(3, -3, 30, 0)
        ..quadraticBezierTo(3, 3, 0, 30)
        ..quadraticBezierTo(-3, 3, -30, 0)
        ..quadraticBezierTo(-3, -3, 0, -30)
        ..close(),
      Paint()..color = const Color(0xffffffff),
    );
  });

  /// Arcoíris suave en el cielo de los mundos de día (y en la inundación cuando sale el sol).
  void _arcoiris(Mundo m) {
    if (m.buceo || m.dentro) return;
    final f = m.inundado ? m.sol : (m.cueva || m.sismo || m.vuelo || m.margarita ? 1.0 : 0.0);
    if (f <= .01) return;
    const r = 760.0, b = Rect.fromLTRB(-r - 24, -r - 24, r + 24, 30);
    final im = _sprite('arcoiris', b, .35, (c) {
      const colores = [0xffff4040, 0xffff9a2a, 0xffffe23a, 0xff52d64a, 0xff2fb4ff, 0xff4a5cff, 0xffb04aff];
      for (var k = 0; k < colores.length; k++) {
        c.drawCircle(Offset.zero, r - k * 14.0, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 15
          ..color = Color(colores[k])
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      }
    });
    _pegar(im, b.shift(Offset(_w * .4 - camX * .015, ySuelo + 140)), Paint()..color = Color.fromRGBO(255, 255, 255, .24 * f));
  }

  /// Chispitas mágicas de colores que suben despacio y titilan, delante de todo.
  void _chispitas(Mundo m) {
    if (ligero) return;
    const colores = [0xffffd860, 0xff9afcff, 0xfffff07a, 0xff80d0ff, 0xffa0ffb0];
    final im = _estrellita;
    for (var k = 0; k < 12; k++) {
      final vel = 16.0 + k * 37 % 23;
      final x = (k * 271.3 - camX * (.25 + k % 3 * .1)) % (_w + 100) - 50 + sin(_t * .7 + k) * 24;
      final y = altoVista + 30 - (_t * vel + k * 157) % (altoVista + 60);
      final f = .3 + .7 * pow(sin(_t * (1.5 + k % 4 * .4) + k).abs(), 3).toDouble();
      _pegar(
        im,
        Rect.fromCircle(center: Offset(x, y), radius: 6 + 8 * f),
        Paint()
          ..blendMode = BlendMode.plus
          ..colorFilter = ColorFilter.mode(Color(colores[k % colores.length]).withValues(alpha: .7 * f), BlendMode.modulate),
      );
    }
  }

  /// Destello que pasa de vez en cuando por un mango.
  void _destelloMango(double x, double y) {
    if (ligero) return;
    final f = pow(max(0.0, sin(_t * 2.2 + x * .013)), 14).toDouble();
    if (f < .05) return;
    _pegar(_estrellita, Rect.fromCircle(center: Offset(x + 9, y - 12), radius: 22 * f), Paint()..blendMode = BlendMode.plus);
  }

  /// Mariposas de colores revoloteando cerca del suelo en los mundos de día.
  void _mariposas(Mundo m, double x0, double x1) {
    if (ligero || m.inundado || m.vuelo || m.buceo || m.dentro || !(m.cueva || m.sismo || m.margarita || m.zoo)) return;
    // Pocas: una de vez en cuando, en colores de selva. En el zoológico, muchas más.
    const colores = [(0xff3ab8ff, 0xff0a5cd8), (0xffffa21f, 0xffd84a0a), (0xffffe040, 0xffd09a00)];
    final cada = m.zoo ? 640.0 : 2500.0;
    for (var i = (x0 / cada).floor(); i < x1 / cada; i++) {
      final a = _t * (.55 + i % 3 * .15) + i;
      final o = Offset(i * cada + (m.zoo ? 300 : 900) + cos(a) * 90, -110 - i * 53 % (m.zoo ? 200 : 90) + sin(a * 1.7) * 36);
      final (luz, sombra) = colores[i % colores.length];
      final ala = sin(_t * 13 + i * 3).abs() * .8 + .2;
      _c.save();
      _c.translate(o.dx, o.dy);
      _c.rotate(sin(a) * .3);
      for (final s in [-1.0, 1.0]) {
        _c.save();
        _c.scale(s * ala, 1);
        _c.drawOval(const Rect.fromLTWH(0, -15, 17, 15), Paint()..color = Color(luz));
        _c.drawOval(const Rect.fromLTWH(0, -2, 11, 11), Paint()..color = Color(sombra));
        _c.drawCircle(const Offset(9, -8), 2.4, Paint()..color = const Color(0xccffffff));
        _c.restore();
      }
      _c.drawLine(const Offset(0, -10), const Offset(0, 8), Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xff2a1c18));
      _c.restore();
    }
  }
}
