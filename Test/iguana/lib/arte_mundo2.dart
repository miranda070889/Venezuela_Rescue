import 'dart:ui';

import 'arte_base.dart';

/// Lugares del mundo 2: las letras de Maturín, la farmacia, la Plaza del Indio y el distribuidor.

/// Rótulo con varias partes de distinto color.
void _rotulo(Pincel p, List<(String, int)> partes, double x, double y, double tam, {bool cursiva = false}) {
  final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center));
  for (final (t, col) in partes) {
    b
      ..pushStyle(TextStyle(
        color: p.tono(col, 1.1),
        fontFamily: 'Segoe UI',
        fontSize: tam,
        fontWeight: FontWeight.w900,
        fontStyle: cursiva ? FontStyle.italic : FontStyle.normal,
        shadows: const [Shadow(color: Color(0xaa000000), offset: Offset(3, 4))],
      ))
      ..addText(t)
      ..pop();
  }
  final g = b.build()..layout(const ParagraphConstraints(width: 900));
  p.c.drawParagraph(g, Offset(x - 450, y - g.height / 2));
}

/// Las letras de Maturín con el gran 7.
void letrasMaturin(Pincel p) {
  for (final (x, h) in [(110.0, 340.0), (450.0, 420.0), (690.0, 360.0), (800.0, 300.0)]) {
    p.rama(Offset(x, 0), Offset(x + 10, -h + 70), 12, 6, 0x5a4a3c);
    p.copa(x + 10, -h, 110, 85, 0x35652f, 360);
  }
  // Cerca del fondo.
  for (var x = 30.0; x < 870; x += 14) {
    p.caja(x, -170, 5, 70, 0x8a5a44);
  }
  p.caja(30, -160, 840, 5, 0x8a5a44);
  // El 7.
  final siete = Path()
    ..addPolygon(const [
      Offset(150, -452), Offset(318, -470), Offset(322, -410), Offset(262, -330), Offset(240, -96), //
      Offset(178, -96), Offset(196, -338), Offset(236, -398), Offset(152, -392),
    ], true);
  p.camino(siete, 0xb8babc, a: 1.25, z: .7);
  p.c.save();
  p.c.clipPath(siete);
  p.desgaste(const Rect.fromLTRB(150, -470, 322, -96));
  p.c.restore();
  // Muro con las letras encima.
  p.muro(70, -104, 780, 104, 0xa8aaa6);
  p.cornisa(62, -112, 796, 0xc8cac6, 9);
  // Dibujitos de colores dentro de la M.
  _rotulo(p, const [('M', 0xe8b820), ('ATURÍN', 0x1c4c9c)], 500, -168, 104);
  for (final (x, y, k) in const [(248.0, -150.0, 0xd83a3a), (262.0, -176.0, 0x2a8a4a), (292.0, -146.0, 0x2a70c8)]) {
    p.bola(x, y, 7, 7, k);
  }
  _rotulo(p, const [('Corazón de oriente', 0xe8502c)], 520, -56, 50, cursiva: true);
  for (final x in [110.0, 780.0]) {
    p.arbusto(x, 4, 34, flores: true);
  }
  for (final x in [300.0, 520.0, 720.0]) {
    p.reflector(x, -90, 170, .38);
  }
  p.reflector(236, -300, 150, .3);
}

/// La farmacia azul de la esquina.
void farmatodo(Pincel p) {
  const azul = 0x1c3f9c;
  // Cuerpo alto de vidrio.
  p.caja(120, -410, 760, 160, 0x9cc4e8, vert: true, a: 1.15, z: .8);
  for (var x = 120.0; x <= 880; x += 95) {
    p.linea(Offset(x, -410), Offset(x, -250), 1.6, const Color(0x55ffffff));
  }
  p.linea(const Offset(120, -330), const Offset(880, -330), 1.6, const Color(0x55ffffff));
  p.cornisa(112, -418, 776, 0xe8eef4, 8);
  // Planta baja: vitrinas con estantes.
  p.caja(120, -200, 760, 200, 0xf2f4f6);
  const cajas = [0xe04848, 0x3aa0e0, 0xf0c030, 0x50b060, 0xf08030, 0x8a50b8];
  for (var i = 0; i < 4; i++) {
    final x = 150.0 + i * 182;
    p.caja(x, -178, 150, 158, 0xfff2cc, vert: true, a: .3 + .8 * p.l, z: .22 + .7 * p.l);
    if (i == 1) {
      // Puerta de vidrio.
      p.linea(Offset(x + 75, -178), Offset(x + 75, -20), 3, p.tono(0x8a9098));
      p.caja(x + 60, -110, 6, 30, 0x70767e);
      p.caja(x + 84, -110, 6, 30, 0x70767e);
      continue;
    }
    for (var f = 0; f < 3; f++) {
      p.caja(x + 6, -134 + f * 44, 138, 4, 0xd8dce0);
      for (var k = 0; k < 9; k++) {
        final h = 16 + (k * 7 + f * 5 + i * 3) % 14;
        p.caja(x + 10 + k * 15, -134.0 + f * 44 - h, 11, h.toDouble(), cajas[(k + f + i) % 6], a: .5 + .6 * p.l, z: .4 + .5 * p.l);
      }
    }
  }
  // Zócalo de mosaico azul.
  p.caja(120, -22, 760, 22, 0x2a58b8);
  for (var i = 0; i < 76; i++) {
    if (i % 2 == 0) p.caja(120 + i * 10.0, -22 + (i % 4) * 3, 8, 8, 0x8cc0f0);
  }
  // Columnas blancas y la franja azul con el nombre.
  for (final x in [120.0, 316.0, 498.0, 680.0, 862.0]) {
    p.caja(x - 9, -250, 22, 250, 0xfafafa, z: .7);
  }
  p.caja(96, -272, 808, 82, azul, vert: true, a: 1.25, z: .85);
  p.caja(96, -196, 808, 6, 0xe8eef4);
  p.caja(124, -262, 62, 62, 0xffffff, rad: 10);
  for (final (x, y) in const [(146.0, -243.0), (166.0, -237.0), (152.0, -220.0)]) {
    p.bola(x, y, 10, 12, azul);
  }
  p.letrero('FARMATODO', 520, -231, 54, 0xffffff);
  p.reflector(520, -230, 300, .3);
  p.reflector(500, -90, 330, .3);
  p.palma(150, 230, .78);
  p.palma(860, 250, .78);
  for (final x in [60.0, 940.0]) {
    p.arbusto(x, 4, 36, flores: true);
  }
}

/// La Plaza del Indio: la estatua en su pedestal y los postes de colores.
void plazaIndio(Pincel p) {
  for (final (x, h) in [(70.0, 430.0), (250.0, 480.0), (420.0, 410.0), (860.0, 470.0), (1060.0, 420.0), (1220.0, 450.0)]) {
    p.rama(Offset(x, 0), Offset(x + 14, -h + 60), 8, 4, 0x8a8478);
    p.rama(Offset(x + 10, -h + 150), Offset(x + 60, -h + 80), 4, 2, 0x8a8478);
    p.copa(x + 14, -h, 115, 80, 0x3a6c32, 380);
  }
  // Muro de triángulos de colores.
  p.caja(10, -130, 1280, 130, 0x2a5cb0, vert: true, a: 1.1, z: .8);
  for (var i = 0; i < 44; i++) {
    final x = 10.0 + i * 29;
    p.poli(i.isEven ? [Offset(x, -74), Offset(x + 29, -74), Offset(x + 14.5, -124)] : [Offset(x, -124), Offset(x + 29, -124), Offset(x + 14.5, -74)],
        const [0xe8882c, 0xe8e0d0, 0xe8b830, 0x5c8cd0][i % 4]);
  }
  // Gradas y pedestal.
  p.caja(390, -22, 640, 22, 0x9c9a94, vert: true);
  p.caja(430, -42, 560, 22, 0xaaa8a2, vert: true);
  p.poli(const [Offset(468, -42), Offset(500, -152), Offset(600, -152), Offset(632, -42)], 0x9a9890, a: 1.2, z: .65);
  p.muro(486, -180, 128, 30, 0xa4a29a);
  // La estatua.
  const g = 0x8e8e8a;
  for (final x in [530.0, 570.0]) {
    p.bola(x + (x < 550 ? -4 : 4), -182, 15, 6, g);
    p.rama(Offset(x, -182), Offset(x + (x < 550 ? 4 : -4), -268), 11, 14, g);
  }
  p.poli(const [Offset(516, -270), Offset(584, -270), Offset(576, -232), Offset(550, -216), Offset(524, -232)], 0x7a7a76);
  p.camino(
    Path()
      ..moveTo(520, -266)
      ..lineTo(512, -344)
      ..quadraticBezierTo(550, -362, 588, -344)
      ..lineTo(580, -266)
      ..close(),
    g,
    a: 1.3,
    z: .6,
  );
  // Brazos cruzados.
  p.rama(const Offset(512, -340), const Offset(520, -298), 11, 9, g);
  p.rama(const Offset(588, -340), const Offset(580, -298), 11, 9, g);
  p.rama(const Offset(520, -298), const Offset(574, -310), 9, 8, g);
  p.rama(const Offset(580, -298), const Offset(526, -314), 9, 8, g);
  p.rama(const Offset(550, -350), const Offset(550, -364), 8, 8, g);
  p.bola(550, -390, 21, 17, 0x787874);
  p.poli(const [Offset(530, -392), Offset(570, -392), Offset(574, -352), Offset(562, -360), Offset(538, -360), Offset(526, -352)], 0x787874);
  p.bola(550, -382, 16, 19, g);
  p.linea(const Offset(543, -385), const Offset(548, -385), 1.6, const Color(0x88000000));
  p.linea(const Offset(553, -385), const Offset(558, -385), 1.6, const Color(0x88000000));
  p.linea(const Offset(546, -373), const Offset(555, -373), 1.4, const Color(0x77000000));
  // Postes de colores.
  for (final (i, (x, h)) in const [(690.0, 300.0), (722.0, 215.0), (754.0, 270.0), (800.0, 330.0), (834.0, 190.0), (868.0, 255.0), (910.0, 290.0), (950.0, 170.0)].indexed) {
    p.caja(x, -h - 22, 13, h, const [0xe89a3c, 0x2a5cb0, 0xe88aa0][i % 3], a: 1.25, z: .7);
  }
  // Bancos.
  for (final x in [170.0, 1090.0]) {
    p.caja(x, -34, 150, 34, 0xd8a85c, vert: true, rad: 5);
    p.caja(x + 8, -52, 134, 20, 0xe0b46c, vert: true, rad: 5);
  }
  p.reflector(550, -250, 200, .42);
  p.reflector(820, -150, 200, .32);
  for (final x in [200.0, 1100.0]) {
    p.reflector(x, -60, 170, .3);
  }
}

/// El distribuidor: la autopista elevada con sus torres de luz.
void distribuidor(Pincel p) {
  for (var i = 0; i < 12; i++) {
    p.copa(70 + i * 145, -110 - p.r.nextDouble() * 40, 100, 70, 0x2f5a2c, 160);
  }
  // Torres de luz.
  for (final x in [470.0, 1090.0]) {
    final k = p.tono(0x4c5058);
    for (final d in [-10.0, 10.0]) {
      p.linea(Offset(x + d, 0), Offset(x + d * .6, -570), 3.4, k);
    }
    for (var y = 0.0; y > -560; y -= 34) {
      p.linea(Offset(x - 10, y), Offset(x + 9, y - 34), 1.6, k);
      p.linea(Offset(x + 10, y), Offset(x - 9, y - 34), 1.6, k);
    }
    p.caja(x - 38, -584, 76, 12, 0x60646c, rad: 3);
    for (var i = 0; i < 5; i++) {
      final o = Offset(x - 32 + i * 16, -590);
      p.c.drawOval(Rect.fromCenter(center: o, width: 13, height: 9), Paint()..color = Color.lerp(const Color(0xff39435c), const Color(0xfffffbe8), p.l)!);
      if (p.l > 0) p.resplandor(o.dx, o.dy, 30, const Color(0x88fff0c8));
    }
    if (p.l > 0) p.resplandor(x, -590, 130, const Color(0x44fff0c8));
  }
  // Valla publicitaria.
  for (final x in [1500.0, 1620.0]) {
    p.caja(x, -400, 9, 400, 0x70747c);
  }
  p.caja(1456, -560, 216, 170, 0xb8bcc0, vert: true);
  p.caja(1466, -550, 196, 150, 0xe8ecf0, vert: true, a: 1.1, z: .85);
  p.bola(1564, -476, 46, 46, 0xf0a020);
  p.poli(const [Offset(1500, -420), Offset(1564, -500), Offset(1628, -420)], 0x3a9a4a);
  // Pilas.
  for (final x in [150.0, 560.0, 970.0, 1380.0]) {
    p.muro(x - 30, -262, 60, 262, 0x9a9c9e, a: 1.2, z: .65);
    p.poli([Offset(x - 84, -282), Offset(x + 84, -282), Offset(x + 34, -244), Offset(x - 34, -244)], 0xa8aaac, vert: true);
  }
  // Tablero, sombra de abajo y baranda.
  p.caja(0, -340, 1700, 60, 0xb4b6b4, vert: true, a: 1.2, z: .62);
  p.c.drawRect(const Rect.fromLTWH(0, -282, 1700, 26),
      Paint()..shader = Gradient.linear(const Offset(0, -282), const Offset(0, -256), const [Color(0x88000000), Color(0x00000000)]));
  for (var x = 0.0; x < 1700; x += 200) {
    p.linea(Offset(x, -340), Offset(x, -282), 1.2, const Color(0x33000000));
  }
  p.caja(0, -358, 1700, 7, 0xd8dadc);
  for (var x = 8.0; x < 1700; x += 34) {
    p.caja(x, -358, 4, 20, 0xc8cacc);
  }
  // Carros sobre el puente.
  p.caja(250, -392, 112, 40, 0x8a2428, vert: true, rad: 8);
  p.caja(258, -386, 96, 16, 0x1c1c22, rad: 3);
  for (final (x, k) in const [(420.0, 0xd8dce0), (1180.0, 0x2c4c88)]) {
    p.caja(x, -372, 66, 18, k, vert: true, rad: 7);
    p.caja(x + 14, -384, 36, 14, k, vert: true, rad: 6);
  }
  // Letreros verdes de la vía.
  // Bajo la altura de la barra de vida del jefe, para que se lean en la pelea.
  for (final (x, a, b) in const [(540.0, 'Av.', 'Cruz Peraza'), (830.0, 'Av. Alirio', 'Ugarte Pelayo')]) {
    p.caja(x + 38, -380, 9, 60, 0x70747c);
    p.caja(x + 172, -380, 9, 60, 0x70747c);
    p.caja(x, -462, 220, 96, 0xe8ecf0, rad: 5);
    p.caja(x + 4, -458, 212, 88, 0x1c7a4c, vert: true, rad: 4);
    p.caja(x + 4, -458, 212, 12, 0x8a2c3c, rad: 3);
    p.letrero(a, x + 92, -428, 21, 0xffffff);
    p.letrero(b, x + 94, -398, 20, 0xffffff);
    // Flecha hacia adelante.
    final k = p.tono(0xffffff);
    p.linea(Offset(x + 196, -384), Offset(x + 196, -432), 4, k);
    p.linea(Offset(x + 196, -434), Offset(x + 187, -421), 4, k);
    p.linea(Offset(x + 196, -434), Offset(x + 205, -421), 4, k);
  }
  for (final x in [150.0, 560.0, 970.0, 1380.0]) {
    p.reflector(x, -120, 200, .3);
  }
  for (var i = 0; i < 9; i++) {
    p.arbusto(60 + i * 200, 6, 40, flores: i.isOdd);
  }
}

/// Tarima de concreto de la válvula; arriba (y = -150) se para el jugador.
void valvula(Pincel p) {
  p.muro(14, -140, 122, 140, 0xa2a4a0, a: 1.15, z: .7);
  // Regla para medir el agua.
  p.caja(102, -132, 22, 132, 0xf4f2ea);
  for (var y = -10.0; y > -130; y -= 10) {
    final largo = (y / 10).round() % 5 == 0;
    p.linea(Offset(102, y), Offset(largo ? 118 : 111, y), largo ? 2.2 : 1.4, Color(largo ? 0xffd02020 : 0xff303030));
  }
  // Boca del desagüe.
  p.caja(30, -56, 56, 56, 0x16181c, rad: 6);
  for (var i = 0; i < 4; i++) {
    p.caja(36 + i * 13, -52, 5, 52, 0x5c6068);
  }
  p.letrero('DESAGÜE', 58, -76, 14, 0x303438);
  // Franja de peligro y losa.
  p.c.save();
  p.c.clipRect(const Rect.fromLTWH(8, -140, 134, 12));
  p.caja(8, -140, 134, 12, 0xf0c020);
  for (var i = -1; i < 10; i++) {
    p.poli([Offset(8 + i * 16, -128), Offset(16 + i * 16, -128), Offset(24 + i * 16, -140), Offset(16 + i * 16, -140)], 0x1e1e22);
  }
  p.c.restore();
  p.caja(4, -150, 142, 12, 0xc8cac6, vert: true, rad: 2);
  p.linea(const Offset(6, -150), const Offset(144, -150), 2, p.tono(0xffffff));
}

/// Balsa de tablas sobre dos tambores azules. La cubierta está en y = 0.
void balsa(Pincel p) {
  for (final x in [12.0, 104.0]) {
    p.caja(x, 6, 64, 24, 0x2a6ab8, vert: true, a: 1.3, z: .6, rad: 11);
    for (final d in [14.0, 46.0]) {
      p.linea(Offset(x + d, 7), Offset(x + d, 29), 2, const Color(0x55000000));
    }
  }
  for (var i = 0; i < 3; i++) {
    p.caja(2 + i * 59, 0, 57, 10, 0xb8844a, vert: true, a: 1.3, z: .65, rad: 3);
    p.linea(Offset(10 + i * 59, 5), Offset(50 + i * 59, 4), .8, const Color(0x44301808));
  }
  for (final x in [44.0, 136.0]) {
    p.linea(Offset(x, 0), Offset(x, 12), 3, p.tono(0xe8dcb8));
  }
  p.linea(const Offset(2, 0), const Offset(178, 0), 1.6, p.tono(0xffffff, .9).withValues(alpha: .6));
}
