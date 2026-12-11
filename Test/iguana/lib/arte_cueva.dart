import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Lugares del mundo de la cueva: la plaza del Guácharo, el bosque, el letrero del parque,
/// la boca de la cueva y todo lo de adentro. Suelo en y = 0.

const _caliza = 0x98a0a4, _monte = 0x3f7c38;

void _forma(Pincel p, List<Offset> o, Color arriba, Color abajo) {
  final f = Path()..addPolygon(o, true);
  final b = f.getBounds();
  p.c.drawPath(f, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [arriba, abajo]));
}

/// Muro de piedras de laja, como los de la plaza y los del parque.
void _laja(Pincel p, Rect r, int col, {int semilla = 3}) {
  p.c.save();
  p.c.clipRect(r);
  p.c.drawRect(r, Paint()..color = p.tono(0x6e685e));
  final q = Random(semilla);
  var fila = 0;
  for (var y = r.top - 4; y < r.bottom + 10; y += 15) {
    for (var x = r.left - 20 - (fila % 2) * 14; x < r.right + 20;) {
      final w = 18 + q.nextDouble() * 22;
      final o = [
        for (final (u, v) in const [(.04, .15), (.5, .0), (.95, .12), (1.0, .6), (.85, .95), (.4, 1.0), (.03, .8)])
          Offset(x + u * w + (q.nextDouble() - .5) * 4, y + v * 14 + (q.nextDouble() - .5) * 3),
      ];
      p.poli(o, col, vert: true, a: .75 + q.nextDouble() * .5, z: .6 + q.nextDouble() * .25);
      x += w + 2;
    }
    fila++;
  }
  p.c.restore();
}

/// Planta de ixora: hojas verdes y pompones rojos.
void _ixora(Pincel p, double x, double y, double s) {
  for (var k = 0; k < 14; k++) {
    final a = -pi * p.r.nextDouble(), l = (12 + p.r.nextDouble() * 20) * s;
    _hoja(p, Offset(x, y), Offset(x + cos(a) * l, y + sin(a) * l * 1.1), 7 * s, 0x5a9a34, .7 + p.r.nextDouble() * .6);
  }
  for (var k = 0; k < 2; k++) {
    final o = Offset(x + (p.r.nextDouble() - .5) * 26 * s, y - (18 + p.r.nextDouble() * 16) * s);
    for (var i = 0; i < 6; i++) {
      p.bola(o.dx + cos(i * 1.05) * 4 * s, o.dy + sin(i * 1.05) * 3.4 * s, 3.4 * s, 3 * s, 0xe8342c);
    }
  }
}

/// Hoja (o pluma) ancha de [a] a [b].
void _hoja(Pincel p, Offset a, Offset b, double g, int col, double f) {
  final d = b - a;
  if (d.distance < 1) return;
  final n = Offset(-d.dy, d.dx) / d.distance * g, m = (a + b) / 2;
  p.c.drawPath(
    Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(m.dx + n.dx, m.dy + n.dy, b.dx, b.dy)
      ..quadraticBezierTo(m.dx - n.dx, m.dy - n.dy, a.dx, a.dy),
    Paint()..color = p.tono(col, f),
  );
}

void _helecho(Pincel p, double x, double y, double l, {int col = 0x3f8a34}) {
  for (var k = 0; k < 9; k++) {
    final a = -pi * (.08 + .84 * k / 8), punta = Offset(x + cos(a) * l, y + sin(a) * l * .8);
    final ct = Offset(x + cos(a) * l * .55, y + sin(a) * l * 1.1);
    Offset b(double t) => Offset(x, y) * ((1 - t) * (1 - t)) + ct * (2 * t * (1 - t)) + punta * (t * t);
    for (var t = .1; t < 1; t += .07) {
      final o = b(t), u = b(min(1, t + .05)) - o;
      if (u.distance < .1) continue;
      final n = Offset(-u.dy, u.dx) / u.distance * (l * .2 * (1.05 - t));
      p.linea(o - n, o + n, 2.4, p.tono(col, .7 + (k % 3) * .2));
    }
  }
}

/// Montañas verdes que se ven a lo lejos, de día. Se repite cada 1600.
void montes(Pincel p) {
  void cerro(double alto, Color arriba, Color abajo, double f, double fase) {
    final o = [const Offset(0, 0)];
    for (var x = 0.0; x <= 1600; x += 16) {
      final u = x / 1600 * 2 * pi;
      o.add(Offset(x, -alto - sin(u * f + fase) * 46 - sin(u * f * 3 + fase) * 16 - sin(u * f * 8) * 4));
    }
    o.add(const Offset(1600, 0));
    _forma(p, o, arriba, abajo);
  }

  cerro(255, const Color(0xff9cc4d4), const Color(0xffb8d8d8), 2, .6);
  cerro(195, const Color(0xff6ea88c), const Color(0xff9ccaa8), 3, 2);
  cerro(125, const Color(0xff4c8a52), const Color(0xff78b070), 2, 4);
  for (var i = 0; i < 260; i++) {
    final x = 14 + p.r.nextDouble() * 1572, y = -p.r.nextDouble() * 90;
    p.c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 26, height: 16), Paint()..color = Color(p.r.nextBool() ? 0x30245c30 : 0x30a8d080));
  }
}

/// El monumento al guácharo, en la entrada de Caripe. Mide 900 de ancho.
void monumento(Pincel p) {
  // Árboles y faroles detrás.
  for (final (x, y, r) in const [(120.0, -190.0, 115.0), (790.0, -190.0, 115.0), (290.0, -230.0, 115.0), (630.0, -230.0, 115.0)]) {
    p.rama(Offset(x, 0), Offset(x + 4, y + 30), 12, 8, 0x6a5040);
    p.copa(x, y, r, r * .75, _monte, 480);
  }
  for (final x in [225.0, 690.0]) {
    p.rama(Offset(x, 0), Offset(x, -200), 4, 3, 0x2c4034);
    p.poli([Offset(x - 12, -222), Offset(x + 12, -222), Offset(x + 7, -200), Offset(x - 7, -200)], 0xfff0c0, vert: true);
    p.poli([Offset(x - 15, -221), Offset(x, -236), Offset(x + 15, -221)], 0x2c4034);
    p.resplandor(x, -211, 34, const Color(0x88ffc860));
  }
  // Bases redondas de piedra.
  for (final (w, y, h) in const [(400.0, -50.0, 50.0), (320.0, -84.0, 36.0), (250.0, -114.0, 32.0)]) {
    final r = Rect.fromLTWH(450 - w / 2, y, w, h);
    _laja(p, r, 0xb4b0a6, semilla: w.round());
    p.c.drawRect(r, Paint()..shader = Gradient.linear(r.centerLeft, r.centerRight, const [Color(0x66000000), Color(0x22ffffff), Color(0x00000000), Color(0x88000000)], const [0, .3, .6, 1]));
    p.c.drawOval(Rect.fromCenter(center: Offset(450, y), width: w, height: 18), Paint()..color = p.tono(0xd0c8b8));
  }
  // Roca clara que sostiene al ave.
  p.poli(const [
    Offset(366, -114), Offset(382, -190), Offset(400, -220), Offset(408, -262), Offset(430, -286), Offset(446, -318), //
    Offset(470, -316), Offset(486, -280), Offset(502, -250), Offset(508, -206), Offset(528, -176), Offset(534, -114),
  ], 0xe4d8be, a: 1.12, z: .72);
  for (final (a, b) in const [(Offset(408, -262), Offset(420, -190)), (Offset(446, -300), Offset(452, -210)), (Offset(486, -280), Offset(478, -180)), (Offset(400, -220), Offset(392, -140))]) {
    p.linea(a, b, 3, const Color(0x33403020));
  }
  for (final (x, y) in const [(440.0, -240.0), (452.0, -236.0), (446.0, -228.0), (462.0, -232.0)]) {
    p.bola(x, y, 8, 7, 0x7a6470);
  }
  // Puntas de piedra alrededor.
  for (var k = 0; k < 14; k++) {
    final x = 345.0 + k * 16.2, h = 34 + 10 * sin(k * 1.9);
    p.poli([Offset(x - 8, -112), Offset(x - 3, -112 - h), Offset(x + 3, -114 - h), Offset(x + 8, -112)], 0xd8ccb0, a: 1.15, z: .7);
  }
  p.caja(432, -82, 36, 24, 0xe8e8e4, rad: 2);
  for (var k = 0; k < 3; k++) {
    p.linea(Offset(437, -76 + k * 6), Offset(463, -76 + k * 6), 1.4, const Color(0x88404040));
  }
  _guacharoMonumento(p);
  // Jardinera con ixoras.
  p.poli(const [Offset(300, -34), Offset(600, -34), Offset(700, 6), Offset(200, 6)], 0x4c3828);
  for (var f = 0; f < 4; f++) {
    for (var k = 0; k < 9 + f; k++) {
      final u = (k + .5) / (9 + f) - .5;
      _ixora(p, 450 + u * (290 + f * 46), -24 + f * 8, .75 + f * .12);
    }
  }
  _laja(p, const Rect.fromLTWH(190, -6, 520, 26), 0xc4beb0);
}

void _guacharoMonumento(Pincel p) {
  const pluma = 0xa4522c;
  for (final s in [-1.0, 1.0]) {
    p.c.save();
    p.c.translate(456, -400);
    p.c.scale(s, 1);
    // Fondo del ala, para que no se vea el cielo entre las plumas.
    p.camino(
      Path()
        ..moveTo(10, 60)
        ..lineTo(30, -50)
        ..quadraticBezierTo(170, -110, 320, -60)
        ..quadraticBezierTo(330, 0, 270, 44)
        ..quadraticBezierTo(150, 92, 40, 74)
        ..close(),
      pluma,
      vert: true,
      a: .75,
      z: .5,
    );
    // Plumas largas, de la punta hacia el cuerpo.
    for (var k = 0; k < 17; k++) {
      final u = k / 16;
      final raiz = Offset(300 - 270 * u, -76 + 46 * u - sin(u * pi) * 18);
      final punta = Offset(372 - 320 * u - 8 * sin(u * 9), 12 + 92 * sin(u * pi * .62) - 4 * (k % 2));
      _hoja(p, raiz, punta, 26, pluma, 1.02 - (k % 3) * .16);
      p.linea(raiz, punta, 1.2, const Color(0x66301008));
    }
    // Segunda hilera y el borde del ala.
    for (var k = 0; k < 12; k++) {
      final u = k / 11;
      final raiz = Offset(280 - 250 * u, -84 + 46 * u - sin(u * pi) * 18);
      _hoja(p, raiz, raiz + Offset(26 - 30 * u, 58 + 16 * u), 24, pluma, 1.25 - (k % 2) * .18);
    }
    p.camino(
      Path()
        ..moveTo(6, -6)
        ..quadraticBezierTo(60, -104, 170, -116)
        ..quadraticBezierTo(270, -112, 378, -10)
        ..quadraticBezierTo(270, -84, 170, -84)
        ..quadraticBezierTo(80, -74, 22, 40)
        ..close(),
      pluma,
      vert: true,
      a: 1.45,
      z: .8,
    );
    for (var k = 0; k < 26; k++) {
      final u = p.r.nextDouble();
      p.bola(40 + 250 * u, -78 - sin(u * pi) * 22 + p.r.nextDouble() * 20, 2.4, 1.8, 0xe8c8a0);
    }
    p.c.restore();
  }
  // Cuerpo, cabeza y pico.
  p.camino(
    Path()
      ..moveTo(456, -300)
      ..cubicTo(418, -318, 414, -400, 436, -436)
      ..lineTo(480, -436)
      ..cubicTo(500, -400, 494, -318, 456, -300)
      ..close(),
    0xa85a34,
    a: 1.25,
    z: .6,
  );
  for (var k = 0; k < 46; k++) {
    final y = -424 + p.r.nextDouble() * 104;
    p.bola(456 + (p.r.nextDouble() - .5) * 52, y, 2.6, 3.4, 0xf0dcb8);
  }
  p.bola(456, -446, 27, 25, 0xa07048);
  p.poli(const [Offset(448, -462), Offset(414, -456), Offset(408, -440), Offset(414, -428), Offset(424, -440), Offset(446, -438)], 0x5c4838);
  p.linea(const Offset(416, -444), const Offset(446, -444), 1.4, const Color(0xaa201008));
  p.bola(452, -454, 6, 6, 0xf4ecd8);
  p.bola(451, -454, 3.2, 3.6, 0x181410);
}

/// Bosque tupido del fondo: troncos altos, lianas y helechos. Mide 900.
void selva(Pincel p) {
  const todo = Rect.fromLTRB(0, -588, 900, 10);
  p.c.saveLayer(todo, Paint());
  p.c.drawRect(todo, Paint()..shader = Gradient.linear(const Offset(0, -588), const Offset(0, 0), const [Color(0x00284c28), Color(0xaa4c8048), Color(0xff2c5a30)], const [.1, .5, 1]));
  // Árboles del fondo, pálidos por la bruma.
  for (var k = 0; k < 8; k++) {
    final x = 50.0 + k * 115, h = 330.0 + (k * 71 % 90);
    _forma(p, [Offset(x - 9, 0), Offset(x - 6, -h), Offset(x + 6, -h), Offset(x + 10, 0)], const Color(0xff7aa068), const Color(0xff588050));
    p.c.saveLayer(Rect.fromLTWH(x - 120, -h - 90, 240, 170), Paint()..color = const Color(0xaaffffff));
    p.copa(x, -h - 6, 95, 62, 0x7cac64, 200);
    p.c.restore();
  }
  for (final (x, g, h) in const [(120.0, 22.0, 430.0), (360.0, 16.0, 400.0), (575.0, 25.0, 450.0), (790.0, 18.0, 410.0)]) {
    p.poli([Offset(x - g * 2, 4), Offset(x - g, -60), Offset(x - g * .8, -h), Offset(x + g * .8, -h), Offset(x + g, -60), Offset(x + g * 2.2, 4)], 0x7c6a50, a: 1.2, z: .55);
    for (var k = 0; k < 16; k++) {
      final y = -20 - p.r.nextDouble() * (h - 40);
      p.linea(Offset(x + (p.r.nextDouble() - .5) * g * 1.4, y), Offset(x + (p.r.nextDouble() - .5) * g * 1.4, y - 24), 1.6, const Color(0x33201008));
    }
    p.bola(x + g * .3, -120, 8, 5, 0x6a9a50);
    p.copa(x, -h - 30, 165, 90, 0x3f7c38, 520);
  }
  // Lianas.
  for (final (x, l, w) in const [(210.0, 230.0, 60.0), (470.0, 270.0, -50.0), (690.0, 210.0, 70.0)]) {
    p.c.drawPath(
      Path()
        ..moveTo(x, -470)
        ..quadraticBezierTo(x + w * .2, -470 + l * 1.2, x + w * 2, -430),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = p.tono(0x4a6a30),
    );
  }
  for (var k = 0; k < 9; k++) {
    final x = 30.0 + k * 102;
    k.isEven ? p.arbusto(x, 6, 58) : _helecho(p, x, 2, 86);
  }
  // Los bordes se funden con el pedazo de bosque vecino.
  p.c.drawRect(
    todo,
    Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = Gradient.linear(Offset.zero, const Offset(900, 0), const [Color(0x00000000), Color(0xff000000), Color(0xff000000), Color(0x00000000)], const [0, .14, .86, 1]),
  );
  p.c.restore();
}

/// Letrero del parque: ladera con grama, muro de piedra y la estatua de Humboldt. Mide 520.
void letreroCueva(Pincel p) {
  final loma = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(120, -118, 300, -120)
    ..quadraticBezierTo(440, -118, 520, 0)
    ..close();
  p.camino(loma, 0x6cae48, vert: true, a: 1.15, z: .7);
  p.c.save();
  p.c.clipPath(loma);
  for (var i = 0; i < 300; i++) {
    final x = p.r.nextDouble() * 520, y = -p.r.nextDouble() * 118;
    p.linea(Offset(x, y), Offset(x + 2, y - 7), 1.6, p.tono(0x7cc050, .7 + p.r.nextDouble() * .6));
  }
  p.c.restore();
  // Estatua.
  p.caja(62, -96, 62, 50, 0xa8a294, rad: 3);
  p.poli(const [Offset(74, -96), Offset(80, -150), Offset(86, -182), Offset(102, -182), Offset(108, -150), Offset(114, -96)], 0x34343c, a: 1.5, z: .6);
  p.poli(const [Offset(84, -176), Offset(70, -140), Offset(76, -134), Offset(90, -160)], 0x3c3c44);
  p.bola(94, -192, 10, 12, 0x3c3c44);
  // Muro de piedra del frente.
  _laja(p, const Rect.fromLTWH(0, -46, 520, 46), 0x9a938a);
  _laja(p, const Rect.fromLTWH(0, -56, 520, 14), 0xc8c2b6, semilla: 8);
  // Tablero.
  for (final x in [196.0, 398.0]) {
    p.caja(x, -232, 16, 180, 0x7a4c28);
  }
  for (final (k, t) in const ['INSTITUTO NACIONAL DE PARQUES', 'MONUMENTO NATURAL', 'ALEJANDRO DE HUMBOLDT', 'CUEVA DEL GUÁCHARO'].indexed) {
    final ancho = k == 0 || k == 3 ? 272.0 : 290.0, x = 305 - ancho / 2, y = -240.0 + k * 31;
    p.caja(x, y, ancho, 29, 0x8a5428, vert: true, a: 1.2, z: .75, rad: 2);
    for (var i = 0; i < 4; i++) {
      p.linea(Offset(x + 8 + p.r.nextDouble() * 60, y + 5 + i * 6), Offset(x + 160 + p.r.nextDouble() * 90, y + 5 + i * 6), .8, const Color(0x33200c04));
    }
    _rotulo(p, t, k == 0 ? 316 : 305, y + 14, k == 0 ? 13 : 18);
  }
  // Emblema del parque.
  p.bola(184, -226, 9, 9, 0xf4f4ec);
  p.bola(184, -226, 5.5, 5.5, 0x3c8a44);
}

void _rotulo(Pincel p, String t, double x, double y, double tam) {
  final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center))
    ..pushStyle(TextStyle(color: const Color(0xfffaf6ec), fontFamily: 'Segoe UI', fontSize: tam, fontWeight: FontWeight.w900, shadows: const [Shadow(color: Color(0x99200c04), offset: Offset(1, 1.5))]))
    ..addText(t);
  final g = b.build()..layout(const ParagraphConstraints(width: 400));
  p.c.drawParagraph(g, Offset(x - 200, y - g.height / 2));
}

/// Dónde queda la boca dentro de su dibujo, y desde dónde se empieza a entrar.
const bocaCentro = Offset(735, -110), bocaInicio = Offset(500, 0);

/// Punto del camino empedrado: u de 0 (la calle) a 1 (adentro). Devuelve el sitio y el tamaño del jugador.
(Offset, double) caminoBoca(double u) {
  const a = bocaInicio, m = Offset(690, 0), b = bocaCentro;
  final o = a * ((1 - u) * (1 - u)) + m * (2 * u * (1 - u)) + b * (u * u);
  return (o, 1 - .58 * u);
}

/// El cerro de caliza con la boca de la cueva, al final del bosque. Mide 1100 y llega hasta el borde de la pantalla.
void boca(Pincel p) {
  final k = p.c;
  // Cerro: se pierde en la copa de los árboles por la izquierda.
  final cerro = Path()
    ..addPolygon(const [
      Offset(360, 10), Offset(330, -120), Offset(300, -220), Offset(330, -300), Offset(345, -400), Offset(420, -470), //
      Offset(470, -560), Offset(560, -600), Offset(1100, -600), Offset(1100, 10),
    ], true);
  k.drawPath(cerro, Paint()..shader = Gradient.linear(const Offset(300, -600), const Offset(1000, 0), [p.tono(_caliza, 1.2), p.tono(_caliza, .8), p.tono(0x5c5c50, .8)], const [0, .5, 1]));
  k.save();
  k.clipPath(cerro);
  // Vetas, chorreados y sombras de la piedra.
  for (var i = 0; i < 150; i++) {
    final x = 260 + p.r.nextDouble() * 840, y = -600 + p.r.nextDouble() * 520, h = 30 + p.r.nextDouble() * 110, w = 4 + p.r.nextDouble() * 18;
    final claro = p.r.nextDouble() < .45;
    k.drawPath(
      Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + w, y + h * .5, x + w * .3, y + h)
        ..quadraticBezierTo(x - w * .4, y + h * .5, x, y),
      Paint()..color = claro ? const Color(0x2effffff) : const Color(0x38282820),
    );
  }
  // Grietas y matas en la piedra.
  for (var i = 0; i < 26; i++) {
    var o = Offset(330 + p.r.nextDouble() * 760, -580 + p.r.nextDouble() * 400);
    final grieta = Path()..moveTo(o.dx, o.dy);
    for (var q = 0; q < 4; q++) {
      o += Offset((p.r.nextDouble() - .5) * 40, 14 + p.r.nextDouble() * 22);
      grieta.lineTo(o.dx, o.dy);
    }
    k.drawPath(grieta, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0x66201c14));
  }
  for (final (x, y) in const [(392.0, -380.0), (520.0, -440.0), (430.0, -250.0), (900.0, -500.0), (1010.0, -540.0)]) {
    _helecho(p, x, y, 42);
  }
  k.restore();
  // La boca: piedra cada vez más oscura hacia adentro, para que se sienta la profundidad.
  List<Offset> hueco(double f, double baja) => [
    for (final (x, y) in const [
      (-195.0, 78.0), (-190.0, -60.0), (-176.0, -170.0), (-140.0, -268.0), (-84.0, -338.0), (-10.0, -366.0), //
      (70.0, -340.0), (130.0, -272.0), (166.0, -180.0), (180.0, -70.0), (188.0, 78.0),
    ])
      // Contorno irregular, como roca de verdad.
      Offset(bocaCentro.dx + x * f + sin(x * .9 + y) * 17, bocaCentro.dy + baja + y * f + cos(x + y * .7) * 15),
  ];
  Path suave(List<Offset> o) {
    final r = Path()..moveTo(o.first.dx, o.first.dy);
    for (var i = 1; i < o.length - 1; i++) {
      final m = (o[i] + o[i + 1]) / 2;
      r.quadraticBezierTo(o[i].dx, o[i].dy, m.dx, m.dy);
    }
    return r
      ..lineTo(o.last.dx, o.last.dy)
      ..close();
  }

  for (final (f, baja, col) in const [(1.1, 6.0, Color(0xcc504c44)), (1.0, 4.0, Color(0xff3c3a32)), (.86, 0.0, Color(0xff211e1a)), (.68, -8.0, Color(0xff110f0e)), (.5, -14.0, Color(0xff060506))]) {
    k.drawPath(suave(hueco(f, baja)), Paint()
      ..color = col
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, f > 1.05 ? 14 : 9));
  }
  // Estalactitas del borde de arriba.
  for (var i = 0; i < 15; i++) {
    final u = i / 14, x = bocaCentro.dx - 165 + u * 320, y = bocaCentro.dy - 60 - 300 * sin(pi * (.12 + u * .76));
    estalactita(p, x + sin(i * 2.4) * 9, y - 30, 14.0 + (i * 37 % 22), 40.0 + (i * 53 % 79), const [0x6c6c64, 0x54544e, 0x7c7c74][i % 3]);
  }
  // Piso de tierra y camino de piedra que se mete en la cueva.
  p.camino(
    Path()
      ..moveTo(170, 6)
      ..quadraticBezierTo(420, -46, 600, -56)
      ..quadraticBezierTo(760, -62, 1100, -70)
      ..lineTo(1100, 60)
      ..lineTo(470, 60)
      ..quadraticBezierTo(300, 54, 170, 6)
      ..close(),
    0x4c8038,
    vert: true,
    a: 1.1,
    z: .7,
  );
  final camino = Path()
    ..moveTo(240, 18)
    ..cubicTo(470, 8, 600, -10, 668, -66)
    ..quadraticBezierTo(690, -92, 700, -118)
    ..lineTo(764, -118)
    ..quadraticBezierTo(770, -84, 752, -54)
    ..cubicTo(710, 10, 650, 40, 560, 60)
    ..lineTo(470, 60)
    ..quadraticBezierTo(330, 50, 240, 18)
    ..close();
  p.camino(camino, 0xb09c84, vert: true, a: .55, z: 1.1);
  k.save();
  k.clipPath(camino);
  for (var i = 0; i < 120; i++) {
    final y = -118 + pow(p.r.nextDouble(), .6).toDouble() * 178, s = .4 + (y + 118) / 178;
    k.drawOval(
      Rect.fromCenter(center: Offset(300 + p.r.nextDouble() * 480, y), width: 30 * s, height: 13 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0x553c3020),
    );
  }
  k.drawRect(const Rect.fromLTRB(600, -125, 800, -30), Paint()..shader = Gradient.linear(const Offset(0, -125), const Offset(0, -30), const [Color(0xee060506), Color(0x00060506)]));
  k.restore();
  // Escalones a la izquierda de la boca.
  for (var i = 0; i < 6; i++) {
    p.caja(590.0 + i * 13, -36.0 - i * 13, 78.0 - i * 7, 12, 0x9a9080, vert: true, a: 1.2 - i * .12, z: .6, rad: 3);
  }
  // Vegetación que enmarca la entrada.
  for (final (x, y, r) in const [(330.0, -60.0, 90.0), (420.0, -30.0, 70.0), (515.0, -56.0, 62.0), (960.0, -60.0, 120.0), (880.0, -34.0, 80.0), (1050.0, -120.0, 110.0)]) {
    p.arbusto(x, y + 30, r);
  }
  for (final (x, y, l) in const [(470.0, -30.0, 80.0), (560.0, -60.0, 64.0), (842.0, -36.0, 90.0), (905.0, 0.0, 100.0), (380.0, 4.0, 84.0)]) {
    _helecho(p, x, y, l);
  }
  for (final (x, y) in const [(590.0, -22.0), (606.0, -14.0), (574.0, -12.0), (820.0, -6.0), (836.0, 2.0)]) {
    _ixora(p, x, y, .8);
  }
  // Árboles a los lados y arriba del cerro.
  p.rama(const Offset(300, 0), const Offset(330, -360), 18, 9, 0x8a7c64);
  p.copa(320, -390, 150, 100, _monte, 560);
  p.copa(230, -300, 95, 70, 0x3a7434, 360);
  p.rama(const Offset(985, 10), const Offset(960, -330), 15, 8, 0xa49880);
  p.copa(985, -385, 130, 95, 0x4a8c40, 520);
  p.copa(1060, -280, 100, 80, 0x3a7434, 380);
  for (final (x, y) in const [(520.0, -570.0), (660.0, -585.0), (800.0, -585.0)]) {
    p.copa(x, y, 100, 44, 0x3f7c38, 260);
  }
  // Bejucos colgando sobre la boca.
  for (final (x, l) in const [(640.0, 120.0), (812.0, 190.0), (850.0, 110.0)]) {
    p.linea(Offset(x, -450), Offset(x + 4, -450 + l), 2.6, p.tono(0x4a5a30, .8));
    for (var y = 20.0; y < l; y += 18) {
      _hoja(p, Offset(x + 2, -450 + y), Offset(x + ((y ~/ 18).isEven ? 14 : -12), -442 + y), 4, 0x4c8a38, .9);
    }
  }
}

/// Estalactita (o estalagmita, con alto negativo): ancha en la base y con vetas de agua.
void estalactita(Pincel p, double x, double y, double w, double h, int col) {
  final f = Path()
    ..moveTo(x - w / 2, y)
    ..cubicTo(x - w * .34, y + h * .3, x - w * .1, y + h * .55, x - w * .03, y + h)
    ..lineTo(x + w * .03, y + h)
    ..cubicTo(x + w * .1, y + h * .6, x + w * .3, y + h * .35, x + w / 2, y)
    ..close();
  final b = Rect.fromLTRB(x - w / 2, min(y, y + h), x + w / 2, max(y, y + h));
  p.c.drawPath(f, Paint()..shader = Gradient.linear(b.centerLeft, b.centerRight, [p.tono(col, .75), p.tono(col, 1.25), p.tono(col, .8), p.tono(col, .4)], const [0, .35, .6, 1]));
  for (final k in const [.22, .5, .78]) {
    p.linea(Offset(x, y + h * k), Offset(x + w * .3 * (1 - k), y + h * (k - .05)), 1.3, const Color(0x33100804));
  }
  if (w > 10) p.linea(Offset(x - w * .12, y + h * .05), Offset(x - w * .02, y + h * .7), 1.6, const Color(0x30fff0d8));
}

/// Columna de roca derretida, de techo a piso.
void _columna(Pincel p, double x, double w, int col, Random q) {
  final fases = [for (var i = 0; i < 4; i++) q.nextDouble() * 6];
  double an(double y) => w * (.5 + .11 * sin(y * .02 + fases[0]) + .05 * sin(y * .06 + fases[1]) + .3 * pow((y + 300).abs() / 300, 3));
  final iz = <Offset>[], de = <Offset>[];
  for (var y = -590.0; y <= 10; y += 10) {
    iz.add(Offset(x - an(y), y));
    de.add(Offset(x + an(y + 70), y));
  }
  final f = Path()..addPolygon([...iz, ...de.reversed], true);
  p.c.drawPath(f, Paint()..shader = Gradient.linear(Offset(x - w, 0), Offset(x + w, 0), [p.tono(col, .6), p.tono(col, 1.25), p.tono(col, .85), p.tono(col, .35)], const [0, .35, .6, 1]));
  p.c.save();
  p.c.clipPath(f);
  // Pliegues verticales y faldones.
  for (var i = 0; i < 9; i++) {
    final px = x - w + i * w * .25;
    p.c.drawPath(
      Path()
        ..moveTo(px, -590)
        ..cubicTo(px + 14 * sin(fases[2] + i), -400, px - 14 * sin(fases[3] + i), -200, px + 6, 10),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + (i % 3) * 2
        ..color = i.isEven ? const Color(0x38180a04) : const Color(0x20ffe8c8),
    );
  }
  for (var i = 0; i < 5; i++) {
    final y = -480.0 + i * 105 + q.nextDouble() * 40;
    for (var px = x - w; px < x + w; px += 13) {
      estalactita(p, px, y, 15, 24 + q.nextDouble() * 26, col);
    }
  }
  p.c.restore();
}

/// Lo que se sale por un lado vuelve a entrar por el otro: así el dibujo se repite sin corte.
void _sinCorte(double ancho, double x, double r, void Function(double) f) {
  f(x);
  if (x - r < 0) f(x + ancho);
  if (x + r > ancho) f(x - ancho);
}

/// Pared del fondo de la cueva. Mide 1400 y se repite.
void paredCueva(Pincel p) {
  const w = 1400.0;
  final k = p.c, q = Random(21);
  void env(double x, double r, void Function(double) f) => _sinCorte(w, x, r, f);
  k.drawRect(
    const Rect.fromLTRB(0, -600, w, 10),
    Paint()..shader = Gradient.linear(const Offset(0, -600), const Offset(0, 10), [p.tono(0x2c1c14), p.tono(0x6e4a2c), p.tono(0x7c5430), p.tono(0x2c1c14)], const [0, .35, .65, 1]),
  );
  for (var i = 0; i < 260; i++) {
    final x = q.nextDouble() * w, y = -590 + q.nextDouble() * 590, rx = 12 + q.nextDouble() * 60, ry = 6 + q.nextDouble() * 26, claro = q.nextBool();
    env(x, rx, (x) => k.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), Paint()..color = claro ? const Color(0x18ffc890) : const Color(0x28140804)));
  }
  // Galerías oscuras.
  for (final (x, y, rx, ry) in const [(260.0, -190.0, 150.0, 120.0), (760.0, -230.0, 110.0, 150.0), (1180.0, -160.0, 150.0, 110.0)]) {
    env(x, rx + 60, (x) => k.drawOval(Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2), Paint()
      ..color = const Color(0xee120a08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22)));
  }
  // Cortinas de estalactitas, de las más lejanas a las más cercanas.
  for (final (n, col, l0, l1, an) in const [(40, 0x4c321e, 180.0, 170.0, 30.0), (46, 0x8a5c34, 110.0, 190.0, 24.0), (54, 0xb8803e, 50.0, 170.0, 18.0)]) {
    for (var i = 0; i < n; i++) {
      final x = (i + q.nextDouble()) * w / n, l = l0 + q.nextDouble() * l1 * (.5 + .5 * sin(i * .5)), a = an * (.7 + q.nextDouble() * .8);
      env(x, a, (x) => estalactita(p, x, -604, a, l + 20, col));
    }
  }
  for (final (x, an, col) in const [(70.0, 62.0, 0xa06c38), (545.0, 80.0, 0xb07c44), (960.0, 54.0, 0x94622f)]) {
    env(x, an * 1.6, (y) => _columna(p, y, an, col, Random(x.round())));
  }
  for (var i = 0; i < 34; i++) {
    final x = q.nextDouble() * w, a = 18 + q.nextDouble() * 26, h = 30 + q.nextDouble() * 100;
    env(x, a, (x) => estalactita(p, x, 10, a, -h, i.isEven ? 0x7c5230 : 0x5c3c24));
  }
}

/// Techo cercano: roca y estalactitas oscuras. Mide 900 y se repite.
void techoCueva(Pincel p) {
  const w = 900.0;
  final q = Random(9);
  for (var i = 0; i < 34; i++) {
    final x = (i + q.nextDouble() * .8) * w / 34, l = 40 + q.nextDouble() * 60 + (i % 5 == 0 ? 100 : 0), a = 24 + q.nextDouble() * 26;
    _sinCorte(w, x, a, (x) => estalactita(p, x, -214, a, l, 0x6c4c30));
  }
  final o = [const Offset(0, -240)];
  for (var x = 0.0; x <= w; x += 12) {
    final u = x / w * 2 * pi;
    o.add(Offset(x, -200 + sin(u * 3) * 9 + sin(u * 7 + 1) * 6));
  }
  o.add(const Offset(w, -240));
  _forma(p, o, p.tono(0x1c120c), p.tono(0x5c4028));
}

/// Piso de la cueva: roca mojada. Mide 400 y se repite.
void sueloCueva(Pincel p) {
  p.caja(0, 0, 400, 170, 0x6a4c34, vert: true, a: .95, z: .25);
  for (var i = 0; i < 70; i++) {
    final x = 18 + p.r.nextDouble() * 364, y = 26 + p.r.nextDouble() * 138;
    p.bola(x, y, 5 + p.r.nextDouble() * 12, 3 + p.r.nextDouble() * 6, p.r.nextBool() ? 0x5c4430 : 0x46321f);
  }
  // Borde de arriba, irregular y brillante.
  for (var i = 0; i < 20; i++) {
    p.bola(10 + i * 20.0, 7, 13, 8.0 + (i * 7 % 4), i.isEven ? 0x9a7448 : 0x8a663e);
  }
  for (var i = 0; i < 26; i++) {
    final x = 8 + p.r.nextDouble() * 365, y = 1 + p.r.nextDouble() * 18;
    p.linea(Offset(x, y), Offset(x + 6 + p.r.nextDouble() * 18, y), 1.8, const Color(0x44ffe8c0));
  }
}

/// Repisa de roca a 150 de altura, sobre una columna. Mide 220.
void repisa(Pincel p) {
  p.poli(const [Offset(70, -132), Offset(84, -70), Offset(76, 0), Offset(150, 0), Offset(138, -70), Offset(152, -132)], 0x8a6238, a: 1.2, z: .5);
  for (final (x, h) in const [(24.0, 46.0), (48.0, 70.0), (168.0, 64.0), (194.0, 40.0)]) {
    estalactita(p, x, -134, 22, h, 0x9a7040);
  }
  for (final x in [86.0, 106.0, 128.0]) {
    estalactita(p, x, -134, 20, 90, 0xa87c48);
  }
  p.camino(
    Path()
      ..moveTo(4, -146)
      ..quadraticBezierTo(30, -152, 110, -151)
      ..quadraticBezierTo(190, -152, 216, -146)
      ..quadraticBezierTo(218, -130, 180, -124)
      ..quadraticBezierTo(110, -116, 40, -124)
      ..quadraticBezierTo(2, -130, 4, -146)
      ..close(),
    0xb48850,
    vert: true,
    a: 1.35,
    z: .6,
  );
  p.linea(const Offset(14, -149), const Offset(206, -149), 2.4, const Color(0x88ffe8c0));
}

/// Piedra redonda para brincar. Mide 62.
void roca(Pincel p) {
  p.camino(
    Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(-1, -40, 8, -58)
      ..quadraticBezierTo(30, -64, 54, -59)
      ..quadraticBezierTo(64, -40, 62, 0)
      ..close(),
    0x9a7448,
    a: 1.35,
    z: .5,
  );
  p.linea(const Offset(14, -50), const Offset(24, -26), 2, const Color(0x55180c04));
  p.linea(const Offset(24, -26), const Offset(18, -6), 2, const Color(0x55180c04));
  p.linea(const Offset(44, -52), const Offset(48, -30), 2, const Color(0x44180c04));
  p.linea(const Offset(10, -58), const Offset(52, -59), 2.4, const Color(0x88ffe8c0));
}

/// Peldaño del río: columna de roca con el tope plano en y = 0, que baja hasta el agua. Mide 180.
void peldano(Pincel p) {
  final pilar = [
    for (var k = 0; k <= 9; k++) Offset(44 + 9 * sin(k * 1.7) - k * 1.5, 14 + k * 38.0),
    for (var k = 9; k >= 0; k--) Offset(136 + 9 * sin(k * 2.1 + 1) + k * 1.5, 14 + k * 38.0),
  ];
  p.poli(pilar, 0x8a6238, a: 1.2, z: .5);
  for (final (x, h) in const [(58.0, 120.0), (90.0, 170.0), (118.0, 100.0)]) {
    estalactita(p, x, 14, 26, h, 0xa07444);
  }
  for (final (x, h) in const [(28.0, 34.0), (154.0, 40.0)]) {
    estalactita(p, x, 14, 20, h, 0x9a7040);
  }
  p.camino(
    Path()
      ..moveTo(14, 4)
      ..quadraticBezierTo(40, -1, 90, 0)
      ..quadraticBezierTo(140, -1, 166, 4)
      ..quadraticBezierTo(168, 20, 130, 26)
      ..quadraticBezierTo(90, 30, 50, 26)
      ..quadraticBezierTo(12, 20, 14, 4)
      ..close(),
    0xc09458,
    vert: true,
    a: 1.4,
    z: .6,
  );
  p.linea(const Offset(22, 2), const Offset(158, 2), 2.6, const Color(0xaaffecc8));
}
