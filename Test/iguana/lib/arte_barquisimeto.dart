/// Mundo 14 (Barquisimeto): las fachadas de los edificios (van en un atlas y se pegan a las cajas
/// de pintor_persecucion.dart) y los monumentos de la ciudad. Todo con la base en y = 0 y hacia
/// arriba negativo.
library;

import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

// ---------------------------------------------------------------- Fachadas

/// Dónde está cada fachada en el atlas. Las cuatro primeras son torres; las demás, de uno a tres
/// pisos.
const atlasLara = Size(2048, 2048);
const carasLara = <Rect>[
  Rect.fromLTWH(0, 0, 512, 1024), // 0 torre de ladrillo
  Rect.fromLTWH(512, 0, 512, 1024), // 1 torre blanca
  Rect.fromLTWH(1024, 0, 512, 1024), // 2 torre de vidrio
  Rect.fromLTWH(1536, 0, 512, 1024), // 3 torre crema
  Rect.fromLTWH(0, 1024, 512, 512), // 4 casa de techo rojo
  Rect.fromLTWH(512, 1024, 512, 512), // 5 panadería
  Rect.fromLTWH(1024, 1024, 512, 512), // 6 repuestos
  Rect.fromLTWH(1536, 1024, 512, 512), // 7 oficinas bajas
  Rect.fromLTWH(0, 1536, 512, 512), // 8 centro comercial
  Rect.fromLTWH(512, 1536, 512, 512), // 9 casa de colores
  Rect.fromLTWH(1024, 1536, 512, 512), // 10 arepera y farmacia
  Rect.fromLTWH(1536, 1536, 512, 512), // 11 concreto de la autopista
];

/// El color del techo de cada una.
const techosLara = [0xb06a48, 0xd8d8d4, 0x6a7884, 0xc8b898, 0xb84a30, 0xa8a49c, 0x9a9a9c, 0xb0b4b8, 0xf0f0ee, 0xb4543a, 0xa4a09a, 0x8e9094];

void dibujarCaraLara(Pincel p, int v) {
  switch (v) {
    case 0:
      _torreLadrillo(p);
    case 1:
      _torreBlanca(p);
    case 2:
      _torreVidrio(p);
    case 3:
      _torreCrema(p);
    case 4:
      _casaTeja(p, 0xf2e6cc, 0x2a7a6a);
    case 5:
      _local(p, 'PANADERÍA', 'LA LARENSE', 0xf2d8a0, 0xc8641c, 0xfff0c8);
    case 6:
      _local(p, 'REPUESTOS', 'LA 20', 0xd8dce0, 0x1c4aa0, 0xffe040);
    case 7:
      _oficinas(p);
    case 8:
      _mall(p);
    case 9:
      _casaTeja(p, 0x5ab0c8, 0xc8503a);
    case 10:
      _local(p, 'AREPERA', 'EL CUJÍ', 0xc8e0b8, 0xc02a2a, 0xffffff);
    default:
      _concreto(p);
  }
}

void _vidrio(Pincel p, double x, double y, double w, double h, [int col = 0x3a5670]) {
  p.caja(x, y, w, h, col, vert: true, a: 1.5, z: .7);
  p.c.drawPath(
    Path()..addPolygon([Offset(x + w * .15, y), Offset(x + w * .5, y), Offset(x + w * .25, y + h), Offset(x, y + h), Offset(x, y + h * .5)], true),
    Paint()..color = const Color(0x2effffff),
  );
}

/// Torre de apartamentos de ladrillo naranja, con las columnas y las losas de concreto a la vista.
void _torreLadrillo(Pincel p) {
  p.caja(0, -1024, 512, 1024, 0xc4683c, a: 1.1, z: .86);
  for (var y = -1020.0; y < 0; y += 12) {
    p.linea(Offset(0, y), Offset(512, y), 1, const Color(0x18000000));
  }
  for (var f = 0; f < 12; f++) {
    final y = -1000.0 + f * 80;
    for (final x in [36.0, 292.0]) {
      // Balcón con baranda y su ventana.
      p.caja(x, y, 184, 58, 0x5a3424, vert: true, a: .8, z: 1.1);
      _vidrio(p, x + 8, y + 6, 92, 44, p.r.nextDouble() < .25 ? 0xb89a68 : 0x44607a);
      p.caja(x + 108, y + 8, 64, 44, p.r.nextDouble() < .3 ? 0xe8dcc0 : 0x3a4a5a, vert: true);
      p.caja(x - 4, y + 38, 192, 24, 0xd8804e, vert: true, a: 1.15, z: .9);
      for (var q = 0; q < 9; q++) {
        p.linea(Offset(x + 6 + q * 22, y + 40), Offset(x + 6 + q * 22, y + 60), 2, const Color(0x33000000));
      }
      if (p.r.nextDouble() < .4) p.caja(x + 116, y + 24, 22, 15, 0xe4e6e8, rad: 2); // Aire acondicionado.
    }
    p.caja(0, y + 66, 512, 8, 0xb8aea0, vert: true);
  }
  for (final x in [0.0, 246.0, 492.0]) {
    p.caja(x, -1024, 20, 1024, 0xc8bcac, a: 1.15, z: .85);
  }
  p.caja(0, -44, 512, 44, 0x6a5a4c, vert: true);
  p.caja(212, -40, 88, 40, 0x2a3038, vert: true);
}

/// Torre blanca con franjas de ventanas y balcones azules.
void _torreBlanca(Pincel p) {
  p.caja(0, -1024, 512, 1024, 0xf2f2ee, a: 1.05, z: .88);
  for (var f = 0; f < 12; f++) {
    final y = -1000.0 + f * 80;
    for (final x in [28.0, 378.0]) {
      _vidrio(p, x, y + 6, 106, 46, 0x4a6a84);
      p.linea(Offset(x + 53, y + 6), Offset(x + 53, y + 52), 3, p.tono(0xf4f4f0));
    }
    p.caja(156, y, 200, 60, 0x9aa8b4, vert: true, a: .75, z: 1);
    _vidrio(p, 170, y + 4, 76, 46, 0x3e5a72);
    _vidrio(p, 266, y + 4, 76, 46, 0x3e5a72);
    p.caja(150, y + 36, 212, 26, 0x7cb0d4, vert: true, a: 1.3, z: .9);
    p.linea(Offset(150, y + 36), Offset(362, y + 36), 3, p.tono(0xffffff));
    p.linea(Offset(0, y + 72), Offset(512, y + 72), 3, const Color(0x22304050));
  }
  p.caja(0, -44, 512, 44, 0xb0b8c0, vert: true);
  p.caja(206, -40, 100, 40, 0x24303c, vert: true);
}

/// Edificio de oficinas forrado en vidrio azul verdoso.
void _torreVidrio(Pincel p) {
  final b = const Rect.fromLTWH(0, -1024, 512, 1024);
  p.c.drawRect(b, Paint()..shader = Gradient.linear(b.topLeft, b.bottomRight, const [Color(0xff9cd0e4), Color(0xff4a88a8), Color(0xff2c5c7c)], const [0, .55, 1]));
  for (var f = 0; f < 16; f++) {
    for (var q = 0; q < 8; q++) {
      final k = p.r.nextDouble();
      p.c.drawRect(Rect.fromLTWH(q * 64 + 3, -1020 + f * 61 + 3, 58, 46), Paint()..color = k < .5 ? Color.fromRGBO(255, 255, 255, k * .34) : Color.fromRGBO(10, 40, 70, (k - .5) * .5));
    }
    p.caja(0, -1024 + f * 61 + 50, 512, 8, 0xd8e0e4, vert: true);
  }
  for (var q = 0; q <= 8; q++) {
    p.linea(Offset(q * 64, -1024), Offset(q * 64, -50), 3, p.tono(0xc0ccd4));
  }
  p.caja(0, -52, 512, 52, 0x3a444c, vert: true);
  p.caja(0, -1024, 512, 26, 0xe8ecee, vert: true);
  p.caja(190, -46, 132, 46, 0x8ab4c8, vert: true, a: 1.4, z: .7);
}

/// Torre crema de los años setenta, con quiebrasoles verticales.
void _torreCrema(Pincel p) {
  p.caja(0, -1024, 512, 1024, 0xe4d2aa, a: 1.08, z: .88);
  for (var f = 0; f < 12; f++) {
    final y = -996.0 + f * 80;
    for (var q = 0; q < 4; q++) {
      final x = 26.0 + q * 120;
      p.caja(x, y, 100, 50, 0x8a6a48, vert: true, a: .8, z: 1.1);
      _vidrio(p, x + 5, y + 4, 90, 42, p.r.nextDouble() < .2 ? 0xc0a470 : 0x4a5c68);
      p.linea(Offset(x + 50, y + 4), Offset(x + 50, y + 46), 3, p.tono(0xe8dcc0));
    }
    p.caja(0, y + 58, 512, 12, 0xa8502c, vert: true);
  }
  for (var q = 0; q <= 4; q++) {
    p.caja(6.0 + q * 120, -1024, 14, 980, 0xf4e6c4, a: 1.1, z: .8);
  }
  p.caja(0, -44, 512, 44, 0x7a6248, vert: true);
  p.caja(216, -40, 80, 40, 0x2c2a2a, vert: true);
}

/// Casa de dos pisos con techo de tejas rojas.
void _casaTeja(Pincel p, int pared, int puerta) {
  p.muro(0, -400, 512, 400, pared);
  p.caja(0, -44, 512, 44, 0x8a7a6a, vert: true);
  for (final x in [40.0, 206.0, 372.0]) {
    p.caja(x - 8, -366, 116, 100, 0xffffff, vert: true);
    _vidrio(p, x, -358, 100, 84);
    for (var q = 0; q < 6; q++) {
      p.linea(Offset(x + q * 20, -358), Offset(x + q * 20, -274), 2.5, p.tono(0xf8f8f4));
    }
  }
  // Balconcito con matas.
  p.caja(190, -272, 132, 26, 0xffffff, vert: true);
  for (var q = 0; q < 6; q++) {
    p.bola(202.0 + q * 22, -276, 14, 10, q.isEven ? 0x3a8a34 : 0xe03a6a);
  }
  p.caja(212, -196, 88, 196, puerta, vert: true, a: 1.2, z: .75);
  p.linea(const Offset(256, -192), const Offset(256, -4), 3, const Color(0x55000000));
  // Garaje con reja.
  p.caja(24, -180, 158, 180, 0x3a3e44, vert: true);
  for (var x = 30.0; x < 182; x += 13) {
    p.linea(Offset(x, -178), Offset(x, -2), 3.4, p.tono(0xe8e8e4));
  }
  p.caja(346, -190, 124, 106, 0xffffff, vert: true);
  _vidrio(p, 354, -182, 108, 90);
  // El alero de tejas.
  p.caja(0, -512, 512, 112, 0xc0502e, vert: true, a: 1.2, z: .8);
  for (var f = 0; f < 5; f++) {
    for (var x = -10.0 + (f.isOdd ? 12 : 0); x < 512; x += 24) {
      p.c.drawArc(Rect.fromLTWH(x, -512 + f * 22.0, 24, 26), 0, pi, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0x55401008));
    }
  }
  p.c.drawRect(const Rect.fromLTWH(0, -400, 512, 26), Paint()..color = const Color(0x44000000));
}

/// Local comercial con su aviso, vitrinas, santamaría y un piso de oficinas arriba.
void _local(Pincel p, String nombre, String apellido, int pared, int aviso, int letra) {
  p.muro(0, -512, 512, 512, pared);
  for (final x in [30.0, 190.0, 350.0]) {
    p.caja(x - 6, -476, 140, 124, 0xe8e8e4, vert: true);
    _vidrio(p, x, -470, 128, 112);
    p.linea(Offset(x + 64, -470), Offset(x + 64, -358), 4, p.tono(0xe8e8e4));
  }
  p.caja(0, -330, 512, 108, aviso, vert: true, a: 1.2, z: .85);
  p.letrero(nombre, 256, -292, 58, letra);
  p.letrero(apellido, 256, -246, 34, letra);
  // Toldo de rayas.
  for (var q = 0; q < 16; q++) {
    p.poli([Offset(q * 32, -222), Offset(q * 32 + 32, -222), Offset(q * 32 + 32, -186), Offset(q * 32, -186)], q.isEven ? 0xf8f8f4 : aviso, vert: true);
  }
  p.caja(20, -186, 220, 170, 0x2c3640, vert: true, a: 1.4);
  p.c.drawRect(const Rect.fromLTWH(26, -180, 208, 158), Paint()..color = const Color(0x55ffe0a0));
  for (var q = 0; q < 4; q++) {
    p.caja(40.0 + q * 48, -100, 36, 76, [0xd8a040, 0xc84a3a, 0x4a9a6a, 0x4a6ac8][q], vert: true, rad: 4);
  }
  p.caja(256, -186, 92, 186, 0x1e2a34, vert: true, a: 1.5);
  p.caja(366, -186, 130, 186, 0x9aa0a6, vert: true);
  for (var y = -180.0; y < 0; y += 12) {
    p.linea(Offset(368, y), Offset(494, y), 2, const Color(0x44000000));
  }
  p.cornisa(0, -512, 512, 0xd0ccc4, 10);
}

void _oficinas(Pincel p) {
  p.muro(0, -512, 512, 512, 0xd4d8da);
  for (var f = 0; f < 3; f++) {
    final y = -490.0 + f * 128;
    for (var q = 0; q < 5; q++) {
      _vidrio(p, 14.0 + q * 99, y, 88, 84, 0x3c6480);
    }
    p.caja(0, y + 94, 512, 16, 0x8a9298, vert: true);
  }
  p.caja(0, -112, 512, 112, 0x58626a, vert: true);
  for (final x in [20.0, 356.0]) {
    _vidrio(p, x, -100, 136, 92, 0x2c4450);
  }
  p.caja(190, -104, 132, 104, 0x1c262e, vert: true);
  p.caja(176, -120, 160, 20, 0x1c5aa8, vert: true);
  p.letrero('BANCO', 256, -110, 18, 0xffffff);
}

/// El centro comercial: pared clara, entrada de vidrio y, arriba, las carpas blancas (lo demás de
/// arriba queda transparente).
void _mall(Pincel p) {
  for (var q = 0; q < 4; q++) {
    final x = q * 128.0;
    p.camino(
      Path()
        ..moveTo(x - 4, -330)
        ..quadraticBezierTo(x + 52, -370, x + 64, -500)
        ..quadraticBezierTo(x + 76, -370, x + 132, -330)
        ..close(),
      0xfafaf6,
      a: 1.15,
      z: .78,
    );
    p.linea(Offset(x + 64, -500), Offset(x + 64, -334), 2, const Color(0x33304050));
  }
  p.caja(0, -336, 512, 336, 0xe8e0d0, vert: true, a: 1.06, z: .86);
  p.caja(0, -336, 512, 26, 0xd85a1c, vert: true);
  _vidrio(p, 130, -290, 252, 290, 0x3a6a88);
  for (var q = 0; q <= 4; q++) {
    p.linea(Offset(130 + q * 63, -290), Offset(130 + q * 63, 0), 4, p.tono(0xf0f0f0));
  }
  for (final y in [-220.0, -150.0, -80.0]) {
    p.linea(Offset(130, y), Offset(382, y), 4, p.tono(0xf0f0f0));
  }
  p.caja(110, -306, 292, 50, 0x1a2c4c, vert: true);
  p.letrero('METRÓPOLIS', 256, -281, 36, 0xffd040);
  for (final (x, col) in const [(12.0, 0xc02a6a), (396.0, 0x2a8a5a)]) {
    p.caja(x, -280, 104, 130, col, vert: true);
    p.letrero(x < 100 ? 'CINE' : 'MODA', x + 52, -216, 28, 0xffffff);
    _vidrio(p, x, -130, 104, 110, 0x2a3c48);
  }
}

void _concreto(Pincel p) {
  p.muro(0, -512, 512, 512, 0xb4b4b0);
  for (var x = 0.0; x < 512; x += 128) {
    p.linea(Offset(x, -512), Offset(x, 0), 4, const Color(0x44000000));
  }
  p.caja(0, -512, 512, 70, 0xd8d8d2, vert: true);
  p.caja(0, -60, 512, 60, 0x8a8a88, vert: true);
  for (var x = 20.0; x < 512; x += 64) {
    p.caja(x, -490, 34, 14, 0xf0c020);
  }
}

// ---------------------------------------------------------------- Monumentos

/// El Obelisco: la torre blanca con su reloj, las letras rojas arriba y las patas inclinadas.
void dibujarObelisco(Pincel p) {
  final c = p.c;
  p.poli(const [Offset(-250, 0), Offset(250, 0), Offset(220, -26), Offset(-220, -26)], 0xc8c4b8, vert: true);
  for (final s in [-1.0, 1.0]) {
    // Los apoyos inclinados de la base.
    p.poli([Offset(s * 206, -24), Offset(s * 160, -24), Offset(s * 56, -330), Offset(s * 62, -372)], s < 0 ? 0xffffff : 0xd4d6d8, vert: true, a: 1.05, z: .85);
    p.poli([Offset(s * 128, -24), Offset(s * 100, -24), Offset(s * 50, -190), Offset(s * 56, -220)], s < 0 ? 0xf0f0ee : 0xc0c4c8, vert: true, a: 1.05, z: .8);
  }
  // La torre: la cara de frente y la de la sombra.
  p.poli(const [Offset(-62, -20), Offset(26, -20), Offset(26, -950), Offset(-62, -950)], 0xfafaf6, vert: true, a: 1.05, z: .9);
  p.poli(const [Offset(26, -20), Offset(62, -20), Offset(62, -950), Offset(26, -950)], 0xc4ccd4, vert: true, a: 1.05, z: .82);
  for (final x in [-44.0, -18.0, 8.0]) {
    p.linea(Offset(x, -30), Offset(x, -800), 3, const Color(0x30405060));
  }
  for (var y = -760.0; y < -60; y += 60) {
    p.caja(-28, y, 20, 34, 0x3a4c5c, vert: true);
    p.linea(Offset(-62, y + 46), Offset(62, y + 46), 1.6, const Color(0x33405060));
  }
  // El reloj.
  c.drawCircle(const Offset(-18, -872), 38, Paint()..color = p.tono(0x24508a));
  c.drawCircle(const Offset(-18, -872), 32, Paint()..color = const Color(0xffffffff));
  for (var k = 0; k < 12; k++) {
    final a = k * pi / 6;
    p.linea(Offset(-18 + cos(a) * 25, -872 + sin(a) * 25), Offset(-18 + cos(a) * 29, -872 + sin(a) * 29), 3, p.tono(0x1a2a4a));
  }
  p.linea(const Offset(-18, -872), const Offset(-18, -894), 4, p.tono(0x1a2a4a));
  p.linea(const Offset(-18, -872), const Offset(-3, -864), 4.6, p.tono(0x1a2a4a));
  // El mirador de vidrio y las letras de arriba.
  p.caja(-70, -964, 140, 16, 0xe8eaec, vert: true);
  _vidrio(p, -54, -990, 108, 26, 0x4a7a98);
  p.caja(-62, -998, 124, 9, 0xe8eaec, vert: true);
  p.letrero('BARQUISIMETO', 0, -1012, 21, 0xd8205a);
  p.linea(const Offset(0, -1022), const Offset(0, -1050), 3, p.tono(0x9aa0a8));
  p.bola(0, -1052, 5, 5, 0xff3a2a);
}

/// La Flor de Venezuela: los pétalos de acero blanco y azul abiertos sobre el edificio redondo.
void dibujarFlorVenezuela(Pincel p) {
  final c = p.c;
  void petalo(double a, double largo, double ancho, bool atras) {
    final punta = Offset(cos(a) * largo, -210 + sin(a) * largo * .62), base = Offset(cos(a) * 70, -206);
    final n = Offset(-(punta - base).dy, (punta - base).dx) / (punta - base).distance * ancho;
    final m = Offset.lerp(base, punta, .58)!;
    final f = Path()
      ..moveTo(base.dx, base.dy)
      ..quadraticBezierTo(m.dx + n.dx, m.dy + n.dy, punta.dx, punta.dy)
      ..quadraticBezierTo(m.dx - n.dx, m.dy - n.dy, base.dx, base.dy)
      ..close();
    p.camino(f, atras ? 0xb8ccdc : 0xf4f8fb, a: 1.12, z: .74);
    c.save();
    c.clipPath(f);
    // Los paneles azules y las costillas.
    for (var k = 1; k < 9; k++) {
      final o = Offset.lerp(base, punta, k / 9)!;
      p.linea(o + n, o - n, 3, atras ? const Color(0x554a7aa0) : const Color(0x665a94c0));
    }
    c.restore();
    p.linea(base, punta, 5, p.tono(0x4a8ac0));
    c.drawPath(f, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = p.tono(0x8098ac));
  }

  for (var k = 0; k < 7; k++) {
    petalo(-pi * (.1 + k * .8 / 6), 480, 74, true);
  }
  // El edificio redondo, de vidrio, con sus columnas.
  p.poli(const [Offset(-420, 0), Offset(420, 0), Offset(390, -24), Offset(-390, -24)], 0xd0d4d6, vert: true);
  p.caja(-240, -150, 480, 130, 0x3a7aa0, a: 1.5, z: .6, rad: 14);
  for (var k = 0; k <= 14; k++) {
    final x = -240 * cos(k * pi / 14);
    p.linea(Offset(x, -150), Offset(x, -22), 4, p.tono(0xf0f4f6));
  }
  p.caja(-262, -94, 524, 14, 0xf4f6f8, vert: true, rad: 6);
  p.caja(-276, -172, 552, 24, 0xffffff, vert: true, a: 1.05, z: .8, rad: 10);
  p.poli(const [Offset(-110, -206), Offset(110, -206), Offset(150, -170), Offset(-150, -170)], 0xe4ecf2, vert: true);
  // La rampa de la entrada.
  p.poli(const [Offset(-420, -4), Offset(-60, -64), Offset(-60, -44), Offset(-420, 0)], 0xfafafa, vert: true);
  p.caja(-40, -84, 80, 64, 0x1c3848, vert: true, a: 1.5);
  for (var k = 0; k < 8; k++) {
    petalo(-pi * (-.02 + k * 1.04 / 7), 390, 62, false);
  }
  p.bola(0, -214, 66, 26, 0xdfe8ee);
}

/// La Catedral: el techo blanco que sube en punta como una vela, con vitrales azules entre los
/// nervios.
void dibujarCatedralBarquisimeto(Pincel p) {
  final c = p.c;
  p.poli(const [Offset(-620, 0), Offset(620, 0), Offset(560, -30), Offset(-560, -30)], 0xa87a58, vert: true);
  final techo = Path()
    ..moveTo(-540, -40)
    ..cubicTo(-330, -110, -70, -250, -22, -780)
    ..lineTo(22, -780)
    ..cubicTo(70, -250, 330, -110, 540, -40)
    ..close();
  p.camino(techo, 0x2a6ab4, a: 1.3, z: .7);
  c.save();
  c.clipPath(techo);
  // Los vitrales: cuadritos de varios azules.
  const azules = [0xff4a94d8, 0xff2a62a8, 0xff78bce8, 0xff1c4a88, 0xff3a80c4];
  for (var y = -700.0; y < -20; y += 26) {
    for (var x = -540.0; x < 540; x += 26) {
      c.drawRect(Rect.fromLTWH(x + 1.5, y + 1.5, 23, 23), Paint()..color = Color(azules[p.r.nextInt(5)]).withValues(alpha: .8));
    }
  }
  c.restore();
  // Los nervios de concreto, de la punta al piso.
  final nervio = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  for (final f in [-1.0, -.56, -.2, .2, .56, 1.0]) {
    final cinta = Path()
      ..moveTo(f * 540, -40)
      ..cubicTo(f * 330, -110 - (1 - f.abs()) * 60, f * 76, -250 - (1 - f.abs()) * 60, f * 22, -780);
    c.drawPath(cinta, nervio..strokeWidth = f.abs() == 1 ? 30 : 20..color = p.tono(0xd8ceb0));
    c.drawPath(cinta, nervio..strokeWidth = f.abs() == 1 ? 20 : 12..color = p.tono(0xfffaea));
  }
  p.poli(const [Offset(-30, -600), Offset(30, -600), Offset(10, -850), Offset(-10, -850)], 0xfffdf4, a: 1.05, z: .85);
  p.cruz(0, -850, 60);
  // La entrada.
  p.camino(p.arco(-86, -190, 172, 162), 0xf4ecd8, vert: true);
  p.camino(p.arco(-66, -168, 132, 140), 0x5a3420, vert: true, a: 1.3);
  p.linea(const Offset(0, -166), const Offset(0, -30), 4, p.tono(0x2a1810));
  for (final s in [-1.0, 1.0]) {
    p.arbusto(s * 430, -14, 50, flores: true);
    p.caja(s * 250 - 70, -64, 140, 36, 0xeee6d2, vert: true);
  }
}

/// El Monumento al Sol Naciente: las láminas inclinadas de rayas marrones y naranja.
void dibujarSolNaciente(Pincel p) {
  final c = p.c;
  p.poli(const [Offset(-860, 0), Offset(860, 0), Offset(780, -34), Offset(-780, -34)], 0x78a848, vert: true);
  for (final fila in [0, 1]) {
    final n = fila == 0 ? 11 : 10;
    for (var k = 0; k < n; k++) {
      final u = (k + (fila == 0 ? 0 : .5)) / 10 - .5;
      c.save();
      c.translate(u * 1380, -18 - (fila == 0 ? 26 : 0));
      c.rotate(u * 1.15);
      final alto = (fila == 0 ? 440.0 : 330.0) * (1 - u.abs() * .5);
      p.poli([const Offset(-34, 0), const Offset(34, 0), Offset(34, -alto), Offset(-34, -alto + 46)], 0xd87a2c, a: 1.15, z: .78);
      // Las rayas.
      for (var y = -alto + 60; y < -14; y += 34) {
        p.poli([Offset(-34, y), Offset(34, y - 22), Offset(34, y - 6), Offset(-34, y + 16)], 0x6a3018);
      }
      p.poli([const Offset(34, 0), const Offset(48, -8), Offset(48, -alto + 6), Offset(34, -alto)], 0x8a4420, vert: true);
      c.restore();
    }
  }
  for (var k = 0; k < 9; k++) {
    p.arbusto(-720.0 + k * 180, -2, 34, flores: k.isEven);
  }
}

/// El Manto de María: el arco cuadrado de concreto con la Divina Pastora, en lo alto del cerro.
void dibujarMantoMaria(Pincel p) {
  final c = p.c;
  for (var k = 0; k < 4; k++) {
    final y = -k * 66.0, w = 430.0 - k * 62;
    p.camino(
      Path()
        ..moveTo(-w, y)
        ..quadraticBezierTo(-w * .86, y - 70, -w * .5, y - 76)
        ..lineTo(w * .5, y - 76)
        ..quadraticBezierTo(w * .86, y - 70, w, y)
        ..close(),
      k.isEven ? 0x5c9a3c : 0x6cac48,
      vert: true,
      a: 1.15,
      z: .8,
    );
    p.linea(Offset(-w * .62, y - 74), Offset(w * .62, y - 74), 6, p.tono(0xd8ccb0));
  }
  // La escalinata.
  p.poli(const [Offset(-46, 0), Offset(46, 0), Offset(28, -270), Offset(-28, -270)], 0xd8d0c0, vert: true);
  for (var y = -8.0; y > -266; y -= 14) {
    p.linea(Offset(-44 - y * -.06, y), Offset(44 + y * .06, y), 2, const Color(0x44000000));
  }
  // El marco: las dos columnas y la viga, con su canto.
  p.poli(const [Offset(-190, -262), Offset(190, -262), Offset(176, -284), Offset(-176, -284)], 0xb8b4aa, vert: true);
  for (final x in [-176.0, 112.0]) {
    p.caja(x, -860, 64, 580, 0xc8c4ba, a: 1.12, z: .82);
    p.poli([Offset(x + 64, -280), Offset(x + 80, -290), Offset(x + 80, -868), Offset(x + 64, -860)], 0x8a867c);
  }
  p.caja(-176, -890, 352, 84, 0xd0ccc2, vert: true, a: 1.15, z: .85);
  p.poli(const [Offset(176, -806), Offset(192, -816), Offset(192, -900), Offset(176, -890)], 0x8a867c);
  // La figura del manto: oscura, en punta, con su corona.
  final manto = Path()
    ..moveTo(-96, -284)
    ..quadraticBezierTo(-74, -520, -22, -670)
    ..quadraticBezierTo(0, -730, 22, -670)
    ..quadraticBezierTo(74, -520, 96, -284)
    ..close();
  p.camino(manto, 0x34445e, a: 1.4, z: .7);
  c.save();
  c.clipPath(manto);
  for (var k = -3; k <= 3; k++) {
    p.linea(Offset(k * 8.0, -660), Offset(k * 34.0, -284), 4, const Color(0x338ab0e0));
  }
  c.restore();
  p.poli(const [Offset(-40, -284), Offset(40, -284), Offset(14, -600), Offset(-14, -600)], 0xe8d8b8, vert: true);
  p.bola(0, -638, 19, 23, 0xe4b890);
  for (var k = -2; k <= 2; k++) {
    p.poli([Offset(k * 9.0 - 5, -694), Offset(k * 9.0 + 5, -694), Offset(k * 11.0, -722 + k.abs() * 5.0)], 0xf0c030);
  }
}

/// El cuatro gigante, parado sobre su caja, con el Obelisco pintado en la tapa.
void dibujarCuatroGigante(Pincel p) {
  final c = p.c;
  p.caja(-250, -60, 500, 60, 0xb8b0a4, vert: true);
  p.caja(-200, -92, 400, 34, 0xd0c8bc, vert: true);
  final cuerpo = Path()
    ..moveTo(0, -92)
    ..cubicTo(-230, -92, -250, -330, -120, -372)
    ..cubicTo(-190, -430, -150, -560, 0, -560)
    ..cubicTo(150, -560, 190, -430, 120, -372)
    ..cubicTo(250, -330, 230, -92, 0, -92)
    ..close();
  c.drawPath(
    cuerpo.shift(const Offset(20, 4)),
    Paint()..color = p.tono(0x5a2414),
  );
  c.drawPath(
    cuerpo,
    Paint()..shader = Gradient.linear(const Offset(0, -560), const Offset(0, -92), [p.tono(0xffd23a), p.tono(0xf47a1c), p.tono(0xd42a1e)], const [0, .5, 1]),
  );
  c.save();
  c.clipPath(cuerpo);
  // Rayos de atardecer y el Obelisco blanco.
  for (var k = 0; k < 14; k++) {
    final a = pi + k * pi / 13;
    p.poli([const Offset(-60, -130), Offset(-60 + cos(a) * 520, -130 + sin(a) * 520), Offset(-60 + cos(a + .09) * 520, -130 + sin(a + .09) * 520)], k.isEven ? 0xffe070 : 0xc83a1c);
  }
  p.poli(const [Offset(-138, -92), Offset(-84, -92), Offset(-92, -330), Offset(-130, -330)], 0xfafaf4);
  c.drawCircle(const Offset(-111, -300), 12, Paint()..color = p.tono(0x24508a));
  c.restore();
  c.drawPath(cuerpo, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 9
    ..color = p.tono(0xf8ecd0));
  // Boca, puente, brazo y clavijero.
  c.drawCircle(const Offset(0, -372), 58, Paint()..color = p.tono(0xf8ecd0));
  c.drawCircle(const Offset(0, -372), 47, Paint()..color = const Color(0xff1a100c));
  p.caja(-58, -190, 116, 20, 0x3a1e12, rad: 5);
  p.caja(-26, -850, 52, 440, 0x3c2014, a: 1.4, z: .8);
  for (var y = -830.0; y < -430; y += 32) {
    p.linea(Offset(-26, y), Offset(26, y), 3, p.tono(0xd8c890));
  }
  p.poli(const [Offset(-30, -846), Offset(30, -846), Offset(44, -960), Offset(-44, -960)], 0x5a2e1a, vert: true);
  for (final s in [-1.0, 1.0]) {
    for (final y in [-880.0, -928.0]) {
      p.bola(s * 54, y, 12, 9, 0xf0e4c8);
    }
  }
  for (final x in [-15.0, -5.0, 5.0, 15.0]) {
    p.linea(Offset(x, -900), Offset(x, -180), 2, const Color(0xfff4f0e0));
  }
}

/// El domo: la cúpula blanca sobre su anillo de vidrio.
void dibujarDomo(Pincel p) {
  final c = p.c;
  p.poli(const [Offset(-620, 0), Offset(620, 0), Offset(570, -26), Offset(-570, -26)], 0xb8b4ac, vert: true);
  p.caja(-470, -150, 940, 128, 0x3a6c8c, a: 1.5, z: .65);
  for (var k = 0; k <= 22; k++) {
    final x = -470 * cos(k * pi / 22);
    p.linea(Offset(x, -150), Offset(x, -24), 6, p.tono(0xf0f0ea));
  }
  p.caja(-500, -172, 1000, 28, 0xf4f2ea, vert: true, rad: 8);
  final domo = Path()
    ..moveTo(-480, -168)
    ..cubicTo(-400, -470, 400, -470, 480, -168)
    ..close();
  p.camino(domo, 0xf4f4ee, a: 1.12, z: .72);
  c.save();
  c.clipPath(domo);
  for (var k = -5; k <= 5; k++) {
    c.drawPath(
      Path()
        ..moveTo(k * 96, -168)
        ..quadraticBezierTo(k * 80, -340, 0, -400),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0x3a304860),
    );
  }
  c.drawOval(const Rect.fromLTWH(-330, -380, 260, 90), Paint()..color = const Color(0x44ffffff));
  c.restore();
  p.caja(-40, -416, 80, 26, 0xe8e6de, vert: true, rad: 8);
  p.caja(-110, -120, 220, 100, 0x14242e, vert: true, a: 1.6);
  p.caja(-150, -138, 300, 26, 0xd85a1c, vert: true, rad: 4);
  p.letrero('DOMO', 0, -125, 22, 0xffffff);
}

/// Una de las letras gigantes de BARQUISIMETO: naranja abajo y amarilla arriba, en su base azul.
void dibujarLetraGigante(Pincel p, String l) {
  final c = p.c;
  p.caja(-58, -20, 116, 20, 0x1c4aa0, vert: true, a: 1.3, z: .8, rad: 3);
  Paragraph letra(Paint pinta) {
    final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: 150))
      ..pushStyle(TextStyle(foreground: pinta, fontFamily: 'Segoe UI', fontSize: 150, fontWeight: FontWeight.w900))
      ..addText(l);
    return b.build()..layout(const ParagraphConstraints(width: 200));
  }

  final canto = letra(Paint()..color = p.tono(0x9a4a10));
  final y = -20 - canto.alphabeticBaseline;
  for (var k = 6; k > 0; k -= 2) {
    c.drawParagraph(canto, Offset(-100.0 + k, y + k * .3));
  }
  c.drawParagraph(letra(Paint()..shader = Gradient.linear(Offset(0, y + 50), const Offset(0, -20), const [Color(0xffffe23a), Color(0xfff4761c)])), Offset(-100, y));
}

/// Un módulo del muro bajo de ladrillo y reja de los conjuntos de apartamentos.
void dibujarCercaConjunto(Pincel p) {
  p.caja(-200, -60, 400, 60, 0xb8623c, vert: true);
  p.caja(-200, -66, 400, 8, 0xd8ccb8);
  for (var x = -192.0; x < 200; x += 16) {
    p.linea(Offset(x, -150), Offset(x, -66), 4, p.tono(0xe8e8e4));
  }
  p.linea(const Offset(-200, -140), const Offset(200, -140), 5, p.tono(0xe8e8e4));
  p.arbusto(-110, -2, 34);
  p.arbusto(90, -2, 30, flores: true);
}

/// El cují, el árbol de Lara: tronco torcido y copa ancha y plana.
void dibujarCuji(Pincel p) {
  p.rama(const Offset(0, 0), const Offset(-26, -150), 20, 15, 0x6a5038);
  p.rama(const Offset(-26, -150), const Offset(-120, -290), 13, 7, 0x6a5038);
  p.rama(const Offset(-26, -150), const Offset(70, -300), 13, 7, 0x6a5038);
  p.copa(-110, -330, 170, 74, 0x5c9440, 300);
  p.copa(100, -340, 180, 80, 0x6aa048, 320);
  p.copa(0, -390, 190, 70, 0x78ac50, 300);
}
