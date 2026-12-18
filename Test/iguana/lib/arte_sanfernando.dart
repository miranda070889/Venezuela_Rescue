import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_personajes.dart' show Pincelito;

/// Lugares de San Fernando de Apure (mundo 13). Suelo en y = 0. Son fachadas planas: el pintor
/// las para en la ciudad en tres dimensiones (ver pintor_basurero.dart), de frente o de lado.

/// Letras planas, sin resplandor, centradas en (x, y).
void rotulo(Canvas c, String t, double x, double y, double tam, Color k, {double espacio = 1}) {
  final p = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: tam, height: 1.05))
    ..pushStyle(TextStyle(color: k, fontFamily: 'Segoe UI', fontSize: tam, fontWeight: FontWeight.w900, letterSpacing: espacio))
    ..addText(t);
  final g = p.build()..layout(const ParagraphConstraints(width: 900));
  c.drawParagraph(g, Offset(x - 450, y - g.height / 2));
}

Paint _raya(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

/// El puente María Nieves de lado: tablero sobre pilas y, en el medio, las dos torres de hierro
/// del tramo que se levantaba. 1500 de ancho.
void puenteMariaNieves(Pincel p) {
  final c = p.c;
  const gris = 0x8a929c, fierro = 0x4a5664;
  // Pilas en el agua.
  for (var x = 40.0; x < 1500; x += 170) {
    if (x > 560 && x < 950) continue;
    for (final d in [0.0, 22.0]) {
      p.caja(x + d, -92, 13, 96, gris, a: 1.25, z: .55);
    }
    p.caja(x - 8, -98, 52, 12, gris, vert: true, a: 1.3, z: .7);
  }
  // Las pilas grandes de las torres.
  for (final x in [560.0, 866.0]) {
    for (var k = 0; k < 4; k++) {
      p.caja(x + k * 19, -70, 13, 74, 0x7a828c, a: 1.2, z: .5);
    }
    p.caja(x - 10, -82, 94, 18, 0x9aa2aa, vert: true, a: 1.3, z: .6, rad: 3);
  }
  // El tablero y su baranda.
  p.caja(0, -112, 1500, 18, 0xa8b0b6, vert: true, a: 1.3, z: .55);
  c.drawRect(const Rect.fromLTWH(0, -96, 1500, 4), Paint()..color = const Color(0x66000000));
  for (var x = 4.0; x < 1500; x += 13) {
    c.drawLine(Offset(x, -112), Offset(x, -124), _raya(p.tono(0xd8dce0), 1.6));
  }
  c.drawLine(const Offset(0, -124), const Offset(1500, -124), _raya(p.tono(0xe8ecf0), 2.6));
  for (var x = 60.0; x < 1500; x += 140) {
    c.drawLine(Offset(x, -120), Offset(x, -158), _raya(p.tono(0x6a7480), 2.4));
    c.drawLine(Offset(x, -158), Offset(x + 12, -162), _raya(p.tono(0x6a7480), 2));
  }
  // Las torres de celosía.
  for (final x in [572.0, 878.0]) {
    for (final d in [0.0, 44.0]) {
      p.caja(x + d, -384, 8, 300, fierro, a: 1.5, z: .7);
    }
    for (var y = -380.0; y < -90; y += 24) {
      c
        ..drawLine(Offset(x + 5, y), Offset(x + 47, y + 24), _raya(p.tono(fierro, 1.25), 2.6))
        ..drawLine(Offset(x + 47, y), Offset(x + 5, y + 24), _raya(p.tono(fierro, .85), 2.6))
        ..drawLine(Offset(x + 5, y), Offset(x + 47, y), _raya(p.tono(fierro), 3));
    }
    p.caja(x - 6, -394, 64, 12, fierro, vert: true, a: 1.5, z: .7);
    // La rueda del cable.
    c.drawCircle(Offset(x + 26, -398), 11, _raya(p.tono(0x38424e), 4));
  }
  // La viga de arriba, también de celosía, y la de abajo (el tramo que sube).
  for (final (y, h) in const [(-366.0, 26.0), (-146.0, 30.0)]) {
    p.caja(624, y, 254, 5, fierro, a: 1.3, z: .8);
    p.caja(624, y + h, 254, 5, fierro, a: 1.3, z: .8);
    for (var x = 626.0; x < 876; x += 25) {
      c
        ..drawLine(Offset(x, y + 3), Offset(x + 12.5, y + h), _raya(p.tono(fierro, 1.2), 2.4))
        ..drawLine(Offset(x + 12.5, y + h), Offset(x + 25, y + 3), _raya(p.tono(fierro), 2.4));
    }
  }
  // Cabina del operador y carritos que pasan.
  p.caja(930, -262, 34, 30, 0xb8bec6, a: 1.2, z: .7);
  p.ventana(936, -256, 20, 14, marco: false, vid: 0x9fd0f0);
  for (final (x, k) in const [(180.0, 0xd83a2a), (420.0, 0xf0f0f0), (1120.0, 0x2a6ac8), (1330.0, 0xf0b820)]) {
    p.caja(x, -128, 34, 11, k, vert: true, rad: 3);
    p.caja(x + 7, -137, 18, 10, k, vert: true, a: 1.3, rad: 3);
  }
}

/// La otra orilla del río: monte tupido y palmas, lejos.
void riberaApure(Pincel p) {
  p.caja(0, -26, 1600, 30, 0x8a7a50, vert: true, a: 1.1, z: .8);
  for (var k = 0; k < 46; k++) {
    final x = k * 36.0 + p.r.nextDouble() * 18 - 20, h = 34 + p.r.nextDouble() * 44;
    p.copa(x, -h, 34, 28, [0x3f7a33, 0x4e8a3c, 0x356a35][k % 3], 90);
  }
  for (final x in [150.0, 480.0, 910.0, 1290.0]) {
    p.palma(x, 130, .5);
  }
}

/// Baranda de concreto del malecón. 400 de ancho (se repite).
void barandaMalecon(Pincel p) {
  for (var x = 4.0; x < 400; x += 20) {
    p.camino(
      Path()
        ..moveTo(x, -8)
        ..quadraticBezierTo(x - 4, -24, x + 3, -34)
        ..quadraticBezierTo(x - 1, -44, x + 1, -54)
        ..lineTo(x + 11, -54)
        ..quadraticBezierTo(x + 13, -44, x + 9, -34)
        ..quadraticBezierTo(x + 16, -24, x + 12, -8)
        ..close(),
      0xf0e8d8,
      a: 1.15,
      z: .68,
    );
  }
  p.caja(0, -64, 400, 12, 0xf6efe0, vert: true, a: 1.15, z: .75);
  p.caja(0, -10, 400, 12, 0xd8ccb4, vert: true, a: 1.1, z: .7);
}

/// Un caimán de la fuente: rosado y verde, echado, con la boca abierta hacia el agua.
void _caimanFuente(Pincel p, double x, double y, double e, {bool izq = false}) {
  final c = p.c;
  c
    ..save()
    ..translate(x, y)
    ..scale(izq ? -e : e, e);
  p.camino(
    Path()
      ..moveTo(-78, 0)
      ..quadraticBezierTo(-70, -34, -24, -40)
      ..quadraticBezierTo(24, -44, 46, -30)
      ..lineTo(96, -18)
      ..lineTo(96, -10)
      ..lineTo(50, -8)
      ..quadraticBezierTo(0, 4, -78, 0)
      ..close(),
    0x58a890,
    vert: true,
    a: 1.35,
    z: .6,
  );
  p.camino(
    Path()
      ..moveTo(48, -12)
      ..lineTo(92, 2)
      ..lineTo(88, 8)
      ..lineTo(40, 2)
      ..close(),
    0xe89aa0,
    vert: true,
  );
  for (var k = 0; k < 8; k++) {
    final u = k / 7, yy = -38 + (u - .5) * (u - .5) * 60;
    p.poli([Offset(-58 + k * 14, yy + 4), Offset(-52 + k * 14, yy - 9), Offset(-45 + k * 14, yy + 4)], 0x3a8874);
  }
  for (var k = 0; k < 5; k++) {
    p.poli([Offset(54 + k * 8, -13), Offset(57 + k * 8, -6), Offset(60 + k * 8, -13)], 0xffffff);
  }
  p.bola(46, -33, 8, 8, 0x58a890);
  c.drawCircle(const Offset(48, -35), 3.4, Paint()..color = const Color(0xfffff0a0));
  c.drawCircle(const Offset(49, -35), 1.6, Paint()..color = const Color(0xff101010));
  c.restore();
}

/// La fuente de los caimanes: pila redonda con el agua quieta, los caimanes alrededor, el plato
/// grande con su mosaico y la estatua arriba. 1000 de ancho.
void fuenteCaimanes(Pincel p) {
  final c = p.c;
  // La pila, en perspectiva.
  final pila = Rect.fromCenter(center: const Offset(500, -34), width: 980, height: 104);
  c.drawOval(pila.shift(const Offset(0, 22)), Paint()..color = p.tono(0xa85a4a, .8));
  c.drawRect(Rect.fromLTRB(pila.left, -34, pila.right, -12), Paint()..color = p.tono(0xb8685a, .8));
  for (var k = 0; k < 40; k++) {
    final a = pi * k / 39, x = 500 - cos(a) * 486, y = -16 + sin(a) * 50;
    p.caja(x - 9, y - 9, 18, 14, [0x3aa0a0, 0xe8c050, 0xd85a48, 0xf0ece0][k % 4], a: 1.1, z: .85);
  }
  c.drawOval(pila, Paint()..color = p.tono(0xe0d4c4, 1.05));
  final agua = pila.deflate(16);
  c.drawOval(agua, Paint()..shader = Gradient.linear(agua.topCenter, agua.bottomCenter, const [Color(0xff8cc4d0), Color(0xff4a94a8), Color(0xff2e6c84)], const [0, .5, 1]));
  c.save();
  c.clipPath(Path()..addOval(agua));
  // El reflejo del plato en el agua.
  c.drawOval(Rect.fromCenter(center: const Offset(500, -22), width: 560, height: 44), Paint()..color = const Color(0x55402838));
  for (var k = 0; k < 24; k++) {
    final x = 40 + p.r.nextDouble() * 900, y = -80 + p.r.nextDouble() * 86;
    c.drawLine(Offset(x, y), Offset(x + 30 + p.r.nextDouble() * 40, y), _raya(const Color(0x66ffffff), 1.6));
  }
  c.restore();
  // El cuerpo del centro y los caimanes de atrás hacia adelante.
  p.caja(330, -190, 340, 140, 0x8a7a70, a: 1.2, z: .6);
  for (var k = 0; k < 11; k++) {
    p.caja(336 + k * 31, -186, 12, 136, 0xb8a494, a: 1.2, z: .6);
  }
  _caimanFuente(p, 300, -62, 1.15, izq: true);
  _caimanFuente(p, 700, -62, 1.15);
  _caimanFuente(p, 430, -40, 1.35, izq: true);
  _caimanFuente(p, 590, -36, 1.35);
  // El plato grande, con su borde de mosaico.
  p.camino(
    Path()
      ..moveTo(170, -244)
      ..quadraticBezierTo(210, -182, 380, -172)
      ..lineTo(620, -172)
      ..quadraticBezierTo(790, -182, 830, -244)
      ..close(),
    0x9a8478,
    vert: true,
    a: 1.1,
    z: .55,
  );
  p.caja(160, -278, 680, 38, 0xd8c4ac, vert: true, a: 1.15, z: .8, rad: 8);
  for (var k = 0; k < 32; k++) {
    p.poli([Offset(168 + k * 21, -244), Offset(178.5 + k * 21, -272), Offset(189 + k * 21, -244)], [0x3a6ea8, 0xc84a3a, 0x3a9a6a][k % 3], vert: true);
  }
  c.drawOval(Rect.fromCenter(center: const Offset(500, -279), width: 676, height: 26), Paint()..color = p.tono(0x7ab0b8, 1.1));
  // Hilos de agua que caen del plato.
  for (var k = 0; k < 22; k++) {
    final x = 186 + k * 30.0;
    c.drawLine(Offset(x, -242), Offset(x + (k.isEven ? 2 : -2), -80 + (k * 37 % 30)), _raya(const Color(0x77e8f8ff), 2.6));
  }
  // La estatua: un llanero de bronce con su lanza en alto.
  const bronce = 0x3a3a38;
  p.poli(const [Offset(462, -282), Offset(538, -282), Offset(522, -330), Offset(478, -330)], 0x6a625a, a: 1.2, z: .6);
  p.rama(const Offset(490, -328), const Offset(488, -368), 8, 9, bronce);
  p.rama(const Offset(512, -328), const Offset(508, -368), 8, 9, bronce);
  p.rama(const Offset(499, -362), const Offset(500, -410), 15, 17, bronce);
  p.rama(const Offset(512, -404), const Offset(534, -440), 6, 5, bronce);
  p.rama(const Offset(488, -404), const Offset(470, -378), 6, 5, bronce);
  p.bola(500, -426, 10, 12, bronce);
  p.linea(const Offset(528, -380), const Offset(540, -500), 3.4, p.tono(0x2c2c2a));
}

/// Obelisco blanco de la redoma. 160 de ancho.
void obeliscoApure(Pincel p) {
  p.caja(10, -24, 140, 26, 0xd8d0c4, vert: true);
  p.caja(34, -48, 92, 26, 0xe8e2d6, vert: true);
  for (final (a, b, f) in const [(52.0, 80.0, 1.15), (80.0, 108.0, .72)]) {
    p.poli([Offset(a, -46), Offset(b, -46), Offset(a < 60 ? 80 : 86, -560), Offset(a < 60 ? 74 : 80, -560)], 0xf2eee6, a: f, z: f * .9);
  }
  p.linea(const Offset(80, -560), const Offset(80, -600), 2.4, p.tono(0xd0d4d8));
}

/// Edificio de oficinas de los años cincuenta, con su letrero. 900 de ancho.
void edificioFederal(Pincel p) {
  p.muro(0, -330, 900, 332, 0xc8ccc8);
  p.caja(0, -344, 900, 18, 0xe8eae6, vert: true, a: 1.2);
  for (var f = 0; f < 3; f++) {
    final y = -306.0 + f * 96;
    p.caja(0, y + 72, 900, 10, 0x8ab0a8, vert: true);
    for (var k = 0; k < 11; k++) {
      p.ventana(22 + k * 80, y, 56, 60, vid: 0x9fd4ea, col: 0xf0f0ec);
    }
  }
  p.caja(330, -60, 240, 62, 0x3a4a54, a: .9);
  for (var k = 0; k < 4; k++) {
    p.ventana(340 + k * 57, -54, 48, 56, marco: false, vid: 0x86b8cc);
  }
  p.caja(300, -76, 300, 16, 0xe8eae6, vert: true);
  rotulo(p.c, 'EDIFICIO FEDERAL', 450, -334, 17, const Color(0xff2a4a5c), espacio: 3);
}

/// El monumento al Negro Primero: el lancero en su caballo encabritado, sobre el pedestal de
/// cuadros verdes. 620 de ancho.
void negroPrimero(Pincel p) {
  final c = p.c;
  // Gradas blancas.
  for (final (x, y, w) in const [(40.0, -18.0, 540.0), (80.0, -36.0, 460.0), (120.0, -54.0, 380.0)]) {
    p.caja(x, y, w, 20, 0xe8e6e0, vert: true, a: 1.12, z: .74);
  }
  // Pedestal a cuadros.
  for (var f = 0; f < 4; f++) {
    for (var k = 0; k < 4; k++) {
      final col = (f + k).isEven ? 0x3a9a6a : 0x98b8a0;
      p.caja(200 + k * 46, -262 + f * 52, 46, 52, col, a: k == 3 ? .92 : 1.15, z: k == 3 ? .7 : .92);
    }
  }
  p.caja(384, -262, 34, 208, 0x2a6a4c, a: .8, z: .5);
  p.caja(192, -274, 234, 14, 0xd8e0d8, vert: true);
  const b = 0x35403e;
  Path forma(List<double> q) {
    final o = Path()..moveTo(q[0], q[1]);
    for (var i = 2; i + 3 < q.length; i += 4) {
      o.quadraticBezierTo(q[i], q[i + 1], q[i + 2], q[i + 3]);
    }
    return o..close();
  }

  // Caballo encabritado, hacia la izquierda: cola, patas de atrás, cuerpo, cuello y manos.
  p.camino(forma([392, -352, 440, -356, 446, -300, 452, -276, 484, -286, 440, -262, 424, -300, 414, -330, 388, -332]), b, a: 1.3, z: .6);
  for (final (dx, f) in const [(26.0, .7), (0.0, 1.0)]) {
    final t = f < 1 ? 0x252e2c : b;
    p.rama(Offset(372 + dx * .4, -350), Offset(386 + dx, -312), 25, 13, t);
    p.rama(Offset(386 + dx, -312), Offset(352 + dx, -292), 12, 8, t);
    p.rama(Offset(352 + dx, -292), Offset(344 + dx, -274), 8, 7, t);
    p.poli([Offset(334 + dx, -272), Offset(340 + dx, -282), Offset(354 + dx, -282), Offset(356 + dx, -272)], t);
  }
  p.camino(forma([400, -370, 406, -330, 372, -326, 320, -330, 276, -376, 250, -402, 262, -436, 290, -456, 322, -426, 372, -412, 400, -370]), b, vert: true, a: 1.7, z: .55);
  for (final (dy, f) in const [(16.0, .7), (0.0, 1.0)]) {
    final t = f < 1 ? 0x252e2c : b;
    p.rama(Offset(272, -398 + dy), Offset(214, -400 + dy * 1.6), 14, 9, t);
    p.rama(Offset(214, -400 + dy * 1.6), Offset(196, -366 + dy * 1.6), 8, 6, t);
    p.poli([Offset(186, -360 + dy * 1.6), Offset(194, -372 + dy * 1.6), Offset(204, -368 + dy * 1.6), Offset(200, -354 + dy * 1.6)], t);
  }
  p.camino(forma([258, -408, 236, -450, 252, -492, 262, -508, 276, -506, 300, -470, 312, -430]), b, a: 1.6, z: .7);
  p.camino(forma([276, -512, 262, -520, 246, -508, 214, -488, 204, -474, 204, -462, 218, -460, 246, -466, 262, -478, 282, -490, 276, -512]), b, vert: true, a: 1.7, z: .7);
  p.poli(const [Offset(262, -512), Offset(268, -530), Offset(276, -510)], b);
  for (var k = 0; k < 8; k++) {
    final o = Offset(276 + k * 4.5, -508 + k * 9.5);
    p.linea(o, o + Offset(22, 4.0 + (k % 3) * 4), 5, p.tono(0x1e2624));
  }
  // El jinete, con la lanza en alto hacia atrás.
  p.rama(const Offset(330, -428), const Offset(308, -374), 13, 9, 0x2c3634);
  p.rama(const Offset(308, -374), const Offset(322, -346), 8, 7, 0x2c3634);
  p.rama(const Offset(334, -430), const Offset(322, -488), 18, 19, b);
  p.rama(const Offset(318, -486), const Offset(286, -462), 8, 6, b);
  p.rama(const Offset(330, -488), const Offset(364, -506), 8, 6, b);
  p.bola(318, -518, 13, 15, b);
  p.camino(forma([304, -522, 318, -546, 336, -522, 344, -510, 332, -508]), 0x1e2624);
  p.linea(const Offset(452, -452), const Offset(236, -596), 5, p.tono(0x2a2420));
  p.poli(const [Offset(240, -600), Offset(212, -612), Offset(232, -588)], 0x9aa4a0);
  // Filo de luz sobre el lomo y el cuello.
  c.drawPath(
    Path()
      ..moveTo(268, -506)
      ..quadraticBezierTo(250, -480, 246, -456)
      ..moveTo(292, -452)
      ..quadraticBezierTo(340, -424, 394, -380),
    _raya(const Color(0x66d8f0e8), 3),
  );
}

/// Farol rojo del paseo, con sus tres lámparas. 160 de ancho.
void farolRojo(Pincel p) {
  p.caja(72, -14, 18, 16, 0x9a2420);
  p.rama(const Offset(80, 0), const Offset(80, -330), 6, 4, 0xd83a34);
  for (final (y, l) in const [(-262.0, 46.0), (-306.0, 34.0)]) {
    for (final s in [-1.0, 1.0]) {
      p.c.drawPath(
        Path()
          ..moveTo(80, y)
          ..quadraticBezierTo(80 + s * l * .5, y + 12, 80 + s * l, y - 10),
        _raya(p.tono(0xd83a34), 5),
      );
      p.bola(80 + s * l, y - 18, 13, 10, 0xe8ecd8);
      p.caja(80 + s * l - 12, y - 30, 24, 5, 0xa82a26, rad: 2);
    }
  }
  p.bola(80, -338, 12, 12, 0xe8ecd8);
}

/// Un palacio de dos pisos con corredor de arcos. Sirve para el Palacio Barbarito y para la
/// casona de la plaza: cambian los colores, las ventanas y el remate.
void _palacio(Pincel p, double w, int n, {required int muro, required int arco, required int postigo, bool balaustrada = false, double h1 = 220, double h2 = 200}) {
  final c = p.c;
  final b = w / n, techo = -(h1 + h2);
  // Arriba.
  p.muro(0, techo, w, h2, muro, a: 1.06, z: .96);
  // El corredor, en sombra: la pared del fondo, sus puertas y el piso.
  final fondo = Rect.fromLTWH(0, -h1, w, h1);
  c.drawRect(fondo, Paint()..shader = Gradient.linear(fondo.topCenter, fondo.bottomCenter, [p.tono(arco, .26), p.tono(arco, .5)]));
  for (var k = 0; k < n; k++) {
    final x = k * b;
    p.caja(x + b * .34, -h1 * .66, b * .34, h1 * .58, 0x5a3c28, a: .9, z: .6);
    p.linea(Offset(x + b * .51, -h1 * .66), Offset(x + b * .51, -h1 * .09), 2, const Color(0x66000000));
  }
  c.drawRect(Rect.fromLTWH(0, -h1 * .09, w, h1 * .09), Paint()..color = p.tono(0xb89a78, .75));
  // La arcada con sus vanos recortados.
  final frente = Path()..addRect(fondo);
  for (var k = 0; k < n; k++) {
    frente.addPath(p.arco(k * b + b * .16, -h1 * .86, b * .68, h1 * .86), Offset.zero);
  }
  frente.fillType = PathFillType.evenOdd;
  c.drawPath(frente, Paint()..shader = Gradient.linear(fondo.topCenter, fondo.bottomCenter, [p.tono(arco, 1.12), p.tono(arco, .92)]));
  for (var k = 0; k < n; k++) {
    final x = k * b + b * .16, aw = b * .68;
    // Grueso del arco (a la sombra) y las dovelas.
    c.drawArc(Rect.fromLTWH(x + 4, -h1 * .86 + 4, aw, aw), pi * 1.05, pi * .8, false, _raya(p.tono(arco, .62), 7));
    for (var q = 0; q <= 10; q++) {
      final a = pi + pi * q / 10, o = Offset(x + aw / 2, -h1 * .86 + aw / 2), d = Offset(cos(a), sin(a));
      c.drawLine(o + d * (aw / 2 + 1), o + d * (aw / 2 + 13), _raya(p.tono(arco, .66), 1.6));
    }
    c.drawArc(Rect.fromLTWH(x - 12, -h1 * .86 - 12, aw + 24, aw + 24), pi, pi, false, _raya(p.tono(muro, 1.2), 4));
    p.poli([Offset(x + aw / 2 - 8, -h1 * .86 - 18), Offset(x + aw / 2 + 8, -h1 * .86 - 18), Offset(x + aw / 2 + 5, -h1 * .86 + 2), Offset(x + aw / 2 - 5, -h1 * .86 + 2)], muro, vert: true, a: 1.2);
  }
  // Pilastras de sillares, de abajo hasta la cornisa.
  for (var k = 0; k <= n; k++) {
    final x = (k * b - b * .09).clamp(0.0, w - b * .18);
    for (var y = -h1; y < -2; y += 18) {
      p.caja(x, y, b * .18, 16.5, muro, vert: true, a: 1.16, z: .84);
    }
    p.caja(x + b * .03, techo + 16, b * .12, h2 - 20, muro, a: 1.2, z: .84);
    p.caja(x + b * .01, techo + 14, b * .16, 10, muro, vert: true, a: 1.3, z: .8);
  }
  p.cornisa(0, -h1 - 8, w, muro, 14);
  // Ventanas altas con su remate curvo.
  for (var k = 0; k < n; k++) {
    final x = k * b + b * .29, vw = b * .42, y = -h1 - h2 * .70;
    p.caja(x - 9, y - 4, vw + 18, h2 * .56, muro, a: 1.22, z: .9);
    p.caja(x, y + 4, vw, h2 * .46, postigo, a: 1.15, z: .75);
    for (var q = y + 10; q < y + h2 * .44; q += 7) {
      p.linea(Offset(x + 4, q), Offset(x + vw - 4, q), 1.3, const Color(0x55000000));
    }
    p.linea(Offset(x + vw / 2, y + 4), Offset(x + vw / 2, y + h2 * .5), 3, p.tono(muro, .9));
    c.drawPath(
      Path()
        ..moveTo(x - 14, y - 4)
        ..quadraticBezierTo(x + vw / 2, y - 34, x + vw + 14, y - 4)
        ..close(),
      Paint()..color = p.tono(muro, 1.24),
    );
    c.drawPath(
      Path()
        ..moveTo(x - 14, y - 4)
        ..quadraticBezierTo(x + vw / 2, y - 34, x + vw + 14, y - 4),
      _raya(p.tono(muro, .66), 2.4),
    );
    if (balaustrada && k % 3 == 1) {
      p.caja(x - 22, -h1 - 14, vw + 44, 9, muro, vert: true, a: 1.2);
      for (var q = x - 18; q < x + vw + 20; q += 8) {
        p.caja(q, -h1 - 44, 4, 30, muro, a: 1.2, z: .7);
      }
      p.caja(x - 22, -h1 - 50, vw + 44, 8, muro, vert: true, a: 1.3);
    }
  }
  // Cornisa y pretil.
  p.cornisa(0, techo - 8, w, muro, 18);
  p.caja(0, techo - 40, w, 34, muro, vert: true, a: 1.16, z: .9);
  for (var x = 8.0; x < w; x += 22) {
    p.caja(x, techo - 33, 12, 18, muro, a: .9, z: .72);
  }
  p.cornisa(0, techo - 50, w, muro, 11);
  p.desgaste(Rect.fromLTWH(0, techo - 50, w, h1 + h2 + 50), f: .5);
}

/// El Palacio Barbarito: blanco, con arcos amarillos y ventanas verdes. 980 de ancho.
void palacioBarbarito(Pincel p) {
  _palacio(p, 980, 7, muro: 0xf4eee0, arco: 0xe8c070, postigo: 0x2e6a50);
  // El remate curvo en el centro.
  p.camino(
    Path()
      ..moveTo(420, -468)
      ..quadraticBezierTo(430, -512, 490, -520)
      ..quadraticBezierTo(550, -512, 560, -468)
      ..close(),
    0xf4eee0,
    vert: true,
    a: 1.15,
    z: .85,
  );
  p.bola(490, -492, 15, 15, 0xe8c070);
}

/// La casona de piedra de la plaza, con balcón y corredor. 1200 de ancho.
void casonaPlaza(Pincel p) => _palacio(p, 1200, 8, muro: 0xe2d2aa, arco: 0xd0b888, postigo: 0x4a3a30, balaustrada: true, h1: 205, h2: 190);

/// Busto dorado sobre su columna verde. 120 de ancho.
void bustoPlaza(Pincel p) {
  p.caja(14, -16, 92, 18, 0xd84a38, vert: true);
  p.caja(26, -32, 68, 18, 0x3a9a6a, vert: true);
  p.caja(40, -176, 40, 146, 0x3aa872, a: 1.25, z: .6);
  for (final x in [48.0, 58.0, 68.0]) {
    p.linea(Offset(x, -170), Offset(x, -36), 2, const Color(0x44103820));
  }
  p.caja(28, -190, 64, 16, 0x4ab884, vert: true, a: 1.3);
  p.camino(
    Path()
      ..moveTo(34, -190)
      ..quadraticBezierTo(36, -220, 54, -224)
      ..lineTo(66, -224)
      ..quadraticBezierTo(84, -220, 86, -190)
      ..close(),
    0xe8b83a,
    a: 1.3,
    z: .7,
  );
  p.bola(60, -240, 14, 18, 0xf0c448);
}

/// El monumento a la música llanera: el cuatro gigante con su escalera y las dos maracas.
/// 900 de ancho.
void monumentoMusica(Pincel p) {
  final c = p.c;
  // La tarima de gradas.
  for (final (x, y, w) in const [(0.0, -22.0, 900.0), (24.0, -44.0, 852.0), (48.0, -66.0, 804.0)]) {
    p.caja(x, y, w, 24, 0xc4bcae, vert: true, a: 1.15, z: .7);
  }
  Path cuerpo(double s) => Path()
    ..moveTo(0, -86 * s)
    ..cubicTo(70 * s, -100 * s, 84 * s, -54 * s, 112 * s, -58 * s)
    ..cubicTo(150 * s, -66 * s, 196 * s, -84 * s, 214 * s, -40 * s)
    ..cubicTo(226 * s, -6 * s, 226 * s, 26 * s, 210 * s, 56 * s)
    ..cubicTo(186 * s, 94 * s, 148 * s, 66 * s, 112 * s, 62 * s)
    ..cubicTo(82 * s, 60 * s, 66 * s, 104 * s, 0, 92 * s)
    ..cubicTo(-80 * s, 74 * s, -80 * s, -70 * s, 0, -86 * s)
    ..close();
  // El cuatro de atrás (naranja), y sobre él el de adelante.
  void cuatro(Offset o, double giro, double e, int tapa, int borde, int mastil) {
    c
      ..save()
      ..translate(o.dx, o.dy)
      ..rotate(giro)
      ..scale(e);
    // Canto: le da grosor.
    c.save();
    c.translate(10, 16);
    p.camino(cuerpo(1), Pincelito.oscuro(borde, .7));
    c.restore();
    p.caja(200, -19, 310, 38, mastil, vert: true, a: 1.25, z: .7);
    for (var k = 0; k < 9; k++) {
      p.linea(Offset(236 + k * 29, -18), Offset(236 + k * 29, 18), 3, p.tono(0x3ab0b0));
    }
    p.poli(const [Offset(506, -34), Offset(590, -42), Offset(604, 0), Offset(590, 42), Offset(506, 34)], mastil, vert: true, a: 1.3, z: .7);
    for (final (x, y) in const [(530.0, -44.0), (566.0, -48.0), (530.0, 44.0), (566.0, 48.0)]) {
      p.caja(x - 7, y - 9, 14, 18, 0xe8a838, rad: 4);
    }
    p.camino(cuerpo(1), tapa, vert: true, a: 1.25, z: .82);
    c.drawPath(cuerpo(1), _raya(p.tono(borde), 8));
    c.drawCircle(const Offset(118, 2), 37, Paint()..color = p.tono(0x3ab0b0));
    c.drawCircle(const Offset(118, 2), 29, Paint()..color = const Color(0xff30180c));
    p.caja(-14, -32, 16, 66, 0x7a2c1c, rad: 3);
    for (final y in [-15.0, -5.0, 5.0, 15.0]) {
      p.linea(Offset(-6, y), Offset(560, y * .8), 2.4, p.tono(0x38c0c0, 1.3));
    }
    c.restore();
  }

  cuatro(const Offset(300, -150), -.40, .98, 0xe89a34, 0xc86a20, 0xc8502c);
  cuatro(const Offset(150, -164), -.26, 1.0, 0xf0b03c, 0xc84a30, 0xb8402a);
  // La escalera que sube por la caja.
  for (var k = 0; k < 9; k++) {
    final x = 250 + k * 25.0, y = -78 - k * 15.0;
    p.poli([Offset(x, y), Offset(x + 92, y - 8), Offset(x + 104, y + 2), Offset(x + 10, y + 12)], k.isEven ? 0xf0c060 : 0xd85a48, vert: true);
  }
  for (final d in [const Offset(0, 0), const Offset(98, -8)]) {
    c.drawLine(const Offset(254, -122) + d, const Offset(462, -248) + d, _raya(p.tono(0x8ce0e4), 5));
    for (var k = 0; k < 6; k++) {
      final o = Offset(256 + k * 41.0, -78 - k * 24.6) + d;
      c.drawLine(o, o + const Offset(0, -46), _raya(p.tono(0x8ce0e4), 4));
    }
  }
  // Las maracas.
  for (final (x, h, r) in const [(742.0, 420.0, 84.0), (640.0, 396.0, 92.0)]) {
    for (var y = 0.0; y < h; y += 44) {
      p.caja(x - 17, -66 - y - 44, 34, 45, [0xf0a838, 0xd8385a, 0x3ab0b0, 0xf0c448][(y ~/ 44) % 4], a: 1.25, z: .62);
    }
    final o = Offset(x, -66 - h - r * .72);
    p.bola(o.dx, o.dy, r * .92, r, 0xf0b048);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCenter(center: o, width: r * 1.84, height: r * 2)));
    c
      ..translate(o.dx, o.dy)
      ..rotate(-.28);
    for (final (y, g, k) in [(0.0, 26.0, 0x3ab0a8), (-21.0, 6.0, 0xf8e8c0), (21.0, 6.0, 0xf8e8c0)]) {
      c.drawArc(Rect.fromCenter(center: Offset(0, y - 26), width: r * 2.1, height: 60), 0, pi, false, _raya(p.tono(k).withValues(alpha: .92), g)..strokeCap = StrokeCap.butt);
    }
    c.restore();
  }
}

/// Casa esquinera amarilla, con sus arcos blancos de rejas y techo de tejas. 900 de ancho.
void casaAmarilla(Pincel p) {
  final c = p.c;
  p.muro(0, -262, 900, 264, 0xf0b830, a: 1.08, z: .94);
  p.caja(0, -22, 900, 24, 0xf6f2e6, vert: true);
  for (var k = 0; k < 7; k++) {
    final x = 34 + k * 126.0;
    c.drawPath(p.arco(x - 13, -218, 94, 218), Paint()..color = p.tono(0xf8f4ea, 1.1));
    c.drawPath(p.arco(x, -204, 68, 204), Paint()..color = p.tono(0x4a3828, .7));
    // Rejas blancas con dibujo de rombos.
    c.save();
    c.clipPath(p.arco(x, -204, 68, 204));
    for (var y = -210.0; y < 0; y += 24) {
      c
        ..drawLine(Offset(x, y), Offset(x + 68, y + 48), _raya(p.tono(0xf4f0e6), 4))
        ..drawLine(Offset(x + 68, y), Offset(x, y + 48), _raya(p.tono(0xf4f0e6), 4));
    }
    p.caja(x + 31, -204, 6, 204, 0xf8f4ea);
    c.restore();
  }
  p.cornisa(0, -272, 900, 0xf8f4ea, 14);
  // Tejas.
  p.poli(const [Offset(-6, -270), Offset(906, -270), Offset(880, -344), Offset(20, -344)], 0xc86a3c, vert: true, a: .95, z: 1.2);
  for (var k = 0; k < 76; k++) {
    final x = k * 12.0;
    p.linea(Offset(x, -270), Offset(20 + x * .955, -343), 2, p.tono(0x8a3a1e).withValues(alpha: .7));
    p.bola(x + 6, -270, 5.5, 4, 0xd87a48);
  }
  for (var y = -282.0; y > -344; y -= 12) {
    p.linea(Offset(0, y), Offset(900, y), 1.2, const Color(0x44401808));
  }
}

/// Edificio rosado y blanco de la calle del comercio. 700 de ancho.
void edificioRosado(Pincel p) {
  _palacio(p, 700, 5, muro: 0xf6f2ec, arco: 0xe0a8a0, postigo: 0x8a4a50, h1: 190, h2: 170);
}

/// La estatua de la mujer llanera, en bronce, sobre su pedestal. 220 de ancho.
void mujerLlanera(Pincel p) {
  final c = p.c;
  const b = 0x5c5348, o = 0x3e3830;
  p.caja(30, -20, 160, 22, 0xb8b0a4, vert: true);
  p.caja(52, -124, 116, 106, 0x7a9488, a: 1.15, z: .66);
  p.caja(64, -100, 92, 46, 0xc8a848, a: 1.15, z: .75);
  p.caja(44, -136, 132, 14, 0x9ab0a4, vert: true, a: 1.2);
  c
    ..save()
    ..translate(110, -136)
    ..scale(1.06);
  // Pies, falda larga de vuelo, cintura.
  p.bola(-12, -6, 13, 7, b);
  p.bola(14, -4, 14, 7, b);
  p.camino(
    Path()
      ..moveTo(-24, -232)
      ..cubicTo(-52, -190, -46, -120, -50, -18)
      ..quadraticBezierTo(0, 2, 48, -20)
      ..cubicTo(46, -120, 52, -190, 24, -232)
      ..close(),
    b,
    a: 1.35,
    z: .55,
  );
  for (var k = 0; k < 9; k++) {
    final x = -42 + k * 10.5;
    p.linea(Offset(x, -78), Offset(x * 1.06, -16), 3, p.tono(o));
    p.linea(Offset(x * .55, -226), Offset(x, -84), 1.4, p.tono(o).withValues(alpha: .6));
  }
  c.drawPath(
    Path()
      ..moveTo(-49, -82)
      ..quadraticBezierTo(0, -70, 48, -82),
    _raya(p.tono(0x80746a), 5),
  );
  // Brazos caídos, un poco abiertos.
  for (final s in [-1.0, 1.0]) {
    p.rama(Offset(s * 36, -304), Offset(s * 52, -246), 9, 7, b);
    p.rama(Offset(s * 52, -246), Offset(s * 60, -188), 7, 5, b);
    p.bola(s * 62, -180, 6, 9, b);
  }
  p.camino(
    Path()
      ..moveTo(-24, -230)
      ..quadraticBezierTo(-30, -262, -34, -300)
      ..lineTo(34, -300)
      ..quadraticBezierTo(30, -262, 24, -230)
      ..close(),
    b,
    a: 1.35,
    z: .6,
  );
  // El volante de la blusa, en los hombros.
  p.camino(
    Path()
      ..moveTo(-46, -314)
      ..quadraticBezierTo(0, -330, 46, -314)
      ..quadraticBezierTo(56, -296, 52, -284)
      ..quadraticBezierTo(0, -262, -52, -284)
      ..quadraticBezierTo(-56, -296, -46, -314)
      ..close(),
    0x6a6054,
    vert: true,
    a: 1.4,
    z: .6,
  );
  for (var k = 0; k < 11; k++) {
    p.linea(Offset(-44 + k * 8.8, -308), Offset(-48 + k * 9.6, -280 + sin(k / 10 * pi) * 8), 1.8, p.tono(o));
  }
  // Cuello, pelo al viento y la cara mirando a lo lejos.
  p.camino(
    Path()
      ..moveTo(12, -392)
      ..cubicTo(-14, -408, -38, -390, -34, -366)
      ..cubicTo(-52, -356, -38, -342, -48, -330)
      ..cubicTo(-30, -318, -14, -332, -8, -344)
      ..close(),
    o,
    a: 1.4,
    z: .7,
  );
  p.rama(const Offset(0, -318), const Offset(2, -346), 11, 10, b);
  p.bola(6, -364, 16, 21, b);
  p.poli(const [Offset(20, -370), Offset(27, -360), Offset(20, -357)], b);
  c.drawPath(
    Path()
      ..moveTo(18, -384)
      ..quadraticBezierTo(0, -398, -14, -374)
      ..quadraticBezierTo(-12, -356, -10, -346),
    _raya(p.tono(o), 12),
  );
  c.restore();
}

/// El museo: casa colonial blanca con el portón rojo y techo de tejas. 1100 de ancho.
void museoColonial(Pincel p) {
  final c = p.c;
  const rojo = 0xa83a34;
  void tejas(double x, double y, double w, double h) {
    p.poli([Offset(x - 16, y), Offset(x + w + 16, y), Offset(x + w - 10, y - h), Offset(x + 10, y - h)], 0x8a5a40, vert: true, a: 1.2, z: .75);
    for (var q = x - 12; q < x + w + 14; q += 12) {
      p.linea(Offset(q, y - 1), Offset(x + 10 + (q - x + 16) / (w + 32) * (w - 20), y - h), 2, const Color(0x66301810));
      p.bola(q + 5, y, 5.5, 5, 0x9a6a4c);
    }
    c.drawRect(Rect.fromLTWH(x, y + 4, w, 12), Paint()..color = const Color(0x44000000));
  }

  // Las alas bajas, a los lados.
  for (final (x, w) in const [(0.0, 330.0), (770.0, 330.0)]) {
    p.muro(x, -236, w, 238, 0xf4f0ea, a: 1.06, z: .96);
    p.caja(x, -30, w, 32, rojo, vert: true);
    for (final d in [60.0, 200.0]) {
      p.caja(x + d - 8, -186, 76, 122, rojo, a: 1.1, z: .8);
      p.caja(x + d, -178, 60, 106, 0x4a2420, a: 1.1, z: .7);
      for (var q = 0; q < 5; q++) {
        p.linea(Offset(x + d + 6 + q * 12, -176), Offset(x + d + 6 + q * 12, -74), 2.4, p.tono(0x1e1a1a));
      }
    }
    tejas(x, -236, w, 44);
  }
  // El cuerpo del medio, de dos pisos.
  p.muro(330, -404, 440, 406, 0xf8f5f0, a: 1.08, z: .94);
  p.caja(330, -30, 440, 32, rojo, vert: true);
  p.caja(330, -226, 440, 20, rojo, vert: true, a: 1.15, z: .8);
  for (final x in [440.0, 636.0]) {
    p.caja(x, -404, 24, 404, rojo, a: 1.2, z: .72);
    p.caja(x - 7, -128, 38, 12, rojo, vert: true, a: 1.3);
  }
  // Portón de arco, con una hoja abierta.
  c.drawPath(p.arco(464, -206, 172, 206), Paint()..color = p.tono(0xf8f5f0, 1.15));
  c.drawPath(p.arco(476, -192, 148, 192), Paint()..shader = Gradient.linear(const Offset(476, 0), const Offset(624, 0), const [Color(0xff4a2c20), Color(0xffc8a078)]));
  c.save();
  c.clipPath(p.arco(476, -192, 148, 192));
  p.caja(476, -192, 84, 194, 0x9a2c28, a: 1.15, z: .75);
  for (var y = -170.0; y < 0; y += 24) {
    for (var x = 486.0; x < 556; x += 20) {
      p.bola(x, y, 2.6, 2.6, 0xd8b070);
    }
  }
  c.restore();
  p.bola(606, -26, 22, 26, 0x4a9a3c);
  p.caja(594, -14, 26, 16, 0xb8603a, rad: 2);
  // Ventana de arriba, faroles y el letrero.
  p.caja(518, -352, 62, 84, 0x7a2824, a: 1.2, z: .8);
  p.caja(526, -344, 46, 68, 0x3a2420);
  for (final x in [430.0, 660.0]) {
    p.linea(Offset(x + 6, -196), Offset(x + 6, -180), 3, p.tono(0x2a2624));
    p.caja(x, -182, 13, 26, 0xf0e0a8, rad: 3);
    p.caja(x - 3, -186, 19, 6, 0x2a2624);
  }
  rotulo(c, 'MUSEO', 716, -138, 25, const Color(0xff2a2220), espacio: 2);
  tejas(330, -404, 440, 52);
}

/// Casas del pueblo: una cuadra de fachadas de colores con zaguanes y ventanas de reja. 1300.
void casasPueblo(Pincel p, [int v = 0]) {
  final c = p.c;
  const colores = [0x6ab8c8, 0xf0a868, 0xe8d078, 0x9ac888, 0xe88a8a, 0xb8a0d0, 0xf4e8d0];
  var x = 0.0, k = v * 3;
  while (x < 1300) {
    var w = 190.0 + (k * 67 % 5) * 26;
    if (1300 - x - w < 120) w = 1300 - x;
    final dos = k % 4 == 2, h = dos ? 352.0 : 222.0 + (k * 31 % 3) * 14;
    final col = colores[(k * 2 + v) % colores.length];
    p.muro(x, -h, w, h + 2, col, a: 1.08, z: .88);
    p.caja(x, -34, w, 36, Pincelito.oscuro(col, .7), vert: true);
    final pu = x + (k.isEven ? 26 : w - 88);
    p.caja(pu - 7, -166, 76, 168, 0xf4efe4, a: 1.1, z: .85);
    p.caja(pu, -158, 62, 160, [0x6a3c24, 0x2c5c50, 0x7a2c28][k % 3], a: 1.15, z: .7);
    p.linea(Offset(pu + 31, -158), Offset(pu + 31, 0), 2, const Color(0x66000000));
    final ve = k.isEven ? x + 116 : x + 22;
    for (var q = ve; q + 50 < (k.isEven ? x + w : pu - 10); q += 78) {
      p.caja(q - 6, -164, 56, 92, 0xf4efe4, a: 1.1, z: .85);
      p.caja(q, -158, 44, 80, 0x3a3430);
      for (var g = 0; g < 4; g++) {
        p.linea(Offset(q + 6 + g * 11, -158), Offset(q + 6 + g * 11, -78), 2.4, p.tono(0xe8e4d8));
      }
    }
    if (dos) {
      p.cornisa(x, -214, w, 0xf0ece0, 9);
      for (var q = x + 20; q + 46 < x + w; q += 70) {
        p.ventana(q, -316, 40, 74, vid: 0x9fd0e8);
      }
      p.caja(x, -h - 14, w, 16, 0xf0ece0, vert: true);
    } else {
      p.poli([Offset(x - 5, -h), Offset(x + w + 5, -h), Offset(x + w - 6, -h - 42), Offset(x + 6, -h - 42)], 0xb8603c, vert: true, a: 1.15, z: .8);
      for (var q = x; q < x + w; q += 11) {
        p.linea(Offset(q, -h), Offset(q + 4, -h - 41), 1.8, const Color(0x66501c0c));
      }
    }
    c.drawRect(Rect.fromLTWH(x + w - 4, -h, 4, h), Paint()..color = const Color(0x33000000));
    x += w;
    k++;
  }
}

/// El barrio: casas de bloque rojo sin frisar, la pared gris y el portón. 1300 de ancho.
void barrioBloque(Pincel p) {
  final c = p.c;
  void bloques(double x, double y, double w, double h) {
    p.muro(x, y, w, h, 0xc06a48, a: 1.06, z: .9);
    for (var q = y + 14; q < y + h; q += 15) {
      p.linea(Offset(x, q), Offset(x + w, q), 1.8, const Color(0x55e8d8c8));
      for (var g = x + ((q ~/ 15).isEven ? 8 : 24); g < x + w; g += 32) {
        p.linea(Offset(g, q), Offset(g, q + 14), 1.5, const Color(0x44e8d8c8));
      }
    }
  }

  for (final (x, w, h) in const [(0.0, 430.0, 470.0), (520.0, 320.0, 400.0), (900.0, 400.0, 500.0)]) {
    bloques(x, -h, w, h);
    // Losas y columnas de concreto a la vista, cabillas arriba y el techo de zinc.
    for (final y in [-h, -h + 150, -h + 300]) {
      if (y > -60) continue;
      p.caja(x - 8, y - 6, w + 16, 15, 0xb0aca4, vert: true);
    }
    for (final q in [x, x + w / 2, x + w - 16]) {
      p.caja(q, -h, 16, h, 0xa8a49c, a: 1.15, z: .75);
      for (final d in [3.0, 9.0]) {
        p.linea(Offset(q + d, -h - 6), Offset(q + d + 1, -h - 34), 2, p.tono(0x7a4a34));
      }
    }
    for (var q = x + 44; q + 70 < x + w; q += 112) {
      for (final y in [-h + 46, -h + 196]) {
        if (y > -190) continue;
        p.caja(q, y, 66, 64, 0x2a2624);
        for (var g = 0; g < 5; g++) {
          p.linea(Offset(q + 6 + g * 13, y), Offset(q + 6 + g * 13, y + 64), 2.6, p.tono(0xd8d4cc));
        }
      }
    }
    // Ropa tendida.
    final ty = -h + 168;
    c.drawLine(Offset(x + 10, ty), Offset(x + w - 10, ty + 4), _raya(const Color(0xffe8e8e8), 1.6));
    for (var k = 0; k < 6; k++) {
      final q = x + 24 + k * 34.0;
      p.poli([Offset(q, ty), Offset(q + 22, ty + 1), Offset(q + 21, ty + 30), Offset(q + 1, ty + 28)], [0xe84a4a, 0x4a8ae8, 0xf0d040, 0xf4f4f4, 0x58b868, 0xd878c0][k], vert: true);
    }
  }
  // La pared de bloque gris con el portón, al frente.
  p.muro(0, -176, 1300, 178, 0xb8b4aa, a: 1.05, z: .9);
  for (var q = -162.0; q < 0; q += 18) {
    p.linea(Offset(0, q), Offset(1300, q), 1.4, const Color(0x33000000));
  }
  p.caja(0, -184, 1300, 12, 0xd0ccc2, vert: true);
  for (final x in [160.0, 980.0]) {
    p.caja(x, -160, 190, 162, 0x2e4a44, a: 1.2, z: .7);
    for (var g = 0; g < 9; g++) {
      p.linea(Offset(x + 10 + g * 21, -156), Offset(x + 10 + g * 21, -4), 3, p.tono(0x4a6a62));
    }
    p.caja(x + 36, -100, 118, 34, 0xf0ece0);
    rotulo(c, 'NO PARE', x + 95, -83, 22, const Color(0xff8a2018));
  }
  // Pintas en la pared.
  for (final (x, k) in const [(470.0, 0x8a5ae0), (760.0, 0xe85a8a)]) {
    final g = Path()..moveTo(x, -60);
    for (var q = 0; q < 7; q++) {
      g.quadraticBezierTo(x + q * 22 + 6, q.isEven ? -120 : -34, x + q * 22 + 22, q.isEven ? -54 : -104);
    }
    c.drawPath(g, _raya(Color(k | 0xff000000).withValues(alpha: .8), 7));
  }
}

// ---------------------------------------------------------------- Pisos, vistos desde arriba

/// Un pedazo de piso de 400 x 400 que se repite (y va de 0 a 400): el pintor lo acuesta.
void pisoApure(Pincel p, String tipo) {
  final c = p.c, r = p.r;
  const caja = Rect.fromLTWH(0, 0, 400, 400);
  c.save();
  c.clipRect(caja);
  // Manchas que siguen del otro lado: el azulejo no se nota.
  void mancha(double rad, Color k, int n, [double alto = .6]) {
    for (var i = 0; i < n; i++) {
      final o = Offset(r.nextDouble() * 400, r.nextDouble() * 400), w = rad * (.5 + r.nextDouble());
      for (final dx in [-400.0, 0.0, 400.0]) {
        for (final dy in [-400.0, 0.0, 400.0]) {
          final q = o + Offset(dx, dy);
          if (!caja.inflate(w).contains(q)) continue;
          c.drawOval(Rect.fromCenter(center: q, width: w * 2, height: w * 2 * alto), Paint()..color = k);
        }
      }
    }
  }

  switch (tipo) {
    case 'calle':
      c.drawRect(caja, Paint()..color = p.tono(0x8a8884));
      mancha(60, const Color(0x0e000000), 24);
      mancha(44, const Color(0x10ffffff), 18);
      mancha(1.6, const Color(0x40000000), 500, 1);
      mancha(1.4, const Color(0x38ffffff), 420, 1);
      for (var k = 0; k < 4; k++) {
        var o = Offset(r.nextDouble() * 320 + 20, r.nextDouble() * 320 + 20);
        final g = Path()..moveTo(o.dx, o.dy);
        for (var q = 0; q < 6; q++) {
          o += Offset(r.nextDouble() * 24 - 6, r.nextDouble() * 22 - 11);
          g.lineTo(o.dx, o.dy);
        }
        c.drawPath(g, _raya(const Color(0x55201c1a), 1.8));
      }
    case 'acera':
      c.drawRect(caja, Paint()..color = p.tono(0xcfc6b6));
      for (var x = 0.0; x < 400; x += 80) {
        for (var y = 0.0; y < 400; y += 80) {
          c.drawRect(Rect.fromLTWH(x + 1.5, y + 1.5, 77, 77), Paint()..color = p.tono(0xcfc6b6, .95 + r.nextDouble() * .12));
        }
      }
      mancha(1.6, const Color(0x2a000000), 260, 1);
    case 'ladrillo':
      // Ladrillo rojo mojado: cada baldosa con su tono, y charcos que reflejan el cielo.
      c.drawRect(caja, Paint()..color = p.tono(0x5c3630));
      for (var f = 0; f < 10; f++) {
        for (var k = -1; k < 5; k++) {
          final col = [0xb85a42, 0xc46a4c, 0xa84e3a, 0xb06048][r.nextInt(4)];
          for (final dx in k == -1 ? const [0.0, 400.0] : const [0.0]) {
            c.drawRect(Rect.fromLTWH(k * 80.0 + (f.isEven ? 0 : 40) + 2 + dx, f * 40.0 + 2, 76, 36), Paint()..color = p.tono(col));
          }
        }
      }
      mancha(52, const Color(0x55a8cce0), 5, .5);
      mancha(34, const Color(0x66d8ecf4), 5, .45);
      mancha(5, const Color(0x883a5a28), 22);
    case 'losas':
      for (var x = 0; x < 4; x++) {
        for (var y = 0; y < 4; y++) {
          c.drawRect(Rect.fromLTWH(x * 100.0, y * 100.0, 100, 100), Paint()..color = p.tono((x + y).isEven ? 0xe4d8c4 : 0xc8a890, .96 + r.nextDouble() * .08));
          c.drawRect(Rect.fromLTWH(x * 100.0, y * 100.0, 100, 100), _raya(const Color(0x30402818), 2.4));
        }
      }
      mancha(2, const Color(0x22000000), 200, 1);
    case 'grama':
      c.drawRect(caja, Paint()..color = p.tono(0x64a83c));
      mancha(40, const Color(0x1a204808), 30);
      mancha(34, const Color(0x20e0ff80), 22);
      for (var k = 0; k < 900; k++) {
        final o = Offset(r.nextDouble() * 400, r.nextDouble() * 400);
        c.drawLine(o, o + Offset(r.nextDouble() * 5 - 2.5, -6 - r.nextDouble() * 6), _raya(p.tono(0x6cb444, .7 + r.nextDouble() * .7), 1.8));
      }
    default:
      // Tierra del basurero, con papeles y plásticos pisados.
      c.drawRect(caja, Paint()..color = p.tono(0xa88a60));
      mancha(50, const Color(0x20402808), 26);
      mancha(30, const Color(0x22fff0c8), 16);
      for (var k = 0; k < 70; k++) {
        final o = Offset(12 + r.nextDouble() * 370, 12 + r.nextDouble() * 370), w = 5 + r.nextDouble() * 11;
        c
          ..save()
          ..translate(o.dx, o.dy)
          ..rotate(r.nextDouble() * 6);
        c.drawRect(Rect.fromLTWH(-w / 2, -w / 3, w, w * .6), Paint()..color = p.tono([0xf0f0ec, 0xd84a3a, 0x3a80d0, 0xe8c840, 0x58a868, 0x4a4a50][k % 6]));
        c.restore();
      }
      mancha(1.8, const Color(0x44000000), 260, 1);
  }
  c.restore();
}
