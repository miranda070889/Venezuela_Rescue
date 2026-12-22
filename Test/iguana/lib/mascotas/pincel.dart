/// Lo que comparten los dibujos de las mascotas: el pincel, las mezclas de color y los rellenos con volumen.
library;

import 'dart:math';
import 'dart:ui';

class Pincel {
  Pincel(this.c);
  final Canvas c;

  /// El color [hex] con la luz del día: un poco más cálido que el puro. [f] lo aclara o lo oscurece.
  Color tono(int hex, [double f = 1]) {
    final k = Color(hex | 0xff000000);
    return Color.from(alpha: 1, red: (k.r * f + .008).clamp(0, 1), green: (k.g * .9 * f + .012).clamp(0, 1), blue: (k.b * .78 * f + .028).clamp(0, 1));
  }

  /// Una bola con la luz arriba a la izquierda.
  void bola(double x, double y, double rx, double ry, int col) {
    c.save();
    c.translate(x, y);
    c.scale(rx, ry);
    c.drawCircle(Offset.zero, 1, Paint()..shader = Gradient.radial(const Offset(-.35, -.45), 1.5, [tono(col, 1.3), tono(col, .95), tono(col, .5)], [0, .45, 1]));
    c.restore();
  }
}

int mezcla(int a, int b, double f) {
  int c(int s) => (((a >> s) & 255) * (1 - f) + ((b >> s) & 255) * f).round();
  return c(16) << 16 | c(8) << 8 | c(0);
}

int aclara(int k, double f) => mezcla(k, 0xffffff, f);
int oscurece(int k, double f) => mezcla(k, 0x000000, f);

Paint trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

/// Relleno con volumen: luz arriba a la izquierda, sombra abajo, y su borde de color [linea].
void bulto(Pincel p, Path f, int col, Color linea, {Offset? luz, double radio = 1, bool borde = true, double grosor = 1.6}) {
  final b = f.getBounds();
  final o = luz ?? Offset(b.left + b.width * .35, b.top + b.height * .28);
  p.c.drawPath(
    f,
    Paint()..shader = Gradient.radial(o, max(b.width, b.height) * .85 * radio, [p.tono(aclara(col, .35)), p.tono(col), p.tono(oscurece(col, .42))], const [0, .45, 1]),
  );
  if (borde) p.c.drawPath(f, trazo(linea, grosor));
}

/// Una franja de luz que recorre la piel dentro de [zona]: [u] va de 0 a 1 de un lado al otro de [r].
void destelloPiel(Canvas c, Path zona, Rect r, double u, Color k, {double ancho = 16}) {
  final x = r.left - ancho + (r.width + ancho * 2) * u;
  c.save();
  c.clipPath(zona);
  c.drawRect(
    r.inflate(ancho),
    Paint()
      ..blendMode = BlendMode.plus
      ..shader = Gradient.linear(Offset(x - ancho, r.top), Offset(x + ancho, r.bottom), [k.withValues(alpha: 0), k, k.withValues(alpha: 0)], const [.3, .5, .7]),
  );
  c.restore();
}
