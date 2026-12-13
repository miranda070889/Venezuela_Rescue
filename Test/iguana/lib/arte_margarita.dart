import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Mundo 6: la isla de Margarita. Castillos de piedra coralina, la Basílica del Valle,
/// el fortín, el faro, la playa y, bajo el agua, los arrecifes.
/// Suelo en y = 0, hacia arriba negativo.

const _piedra = 0xd6bd8a, _piedraOsc = 0xa88c5c, _roca = 0x6c6258, _cal = 0xf2e8d0, _teja = 0xb04a2c;
const _rosa = 0xe9a7a2, _blancoB = 0xfaf4ec;

// ---------------------------------------------------------------- Ayudas

/// Hiladas de sillares dentro de una forma: dan textura de piedra a la muralla.
void _sillares(Pincel p, Path forma, {double alto = 15, double largo = 34}) {
  final b = forma.getBounds();
  p.c.save();
  p.c.clipPath(forma);
  final q = Paint()
    ..color = const Color(0x2c000000)
    ..strokeWidth = 1.3;
  final luz = Paint()
    ..color = const Color(0x1effffff)
    ..strokeWidth = 1;
  var fila = 0;
  for (var y = b.bottom; y > b.top; y -= alto, fila++) {
    p.c.drawLine(Offset(b.left, y), Offset(b.right, y), q);
    p.c.drawLine(Offset(b.left, y - 1.6), Offset(b.right, y - 1.6), luz);
    for (var x = b.left + (fila.isOdd ? largo / 2 : 0) + p.r.nextDouble() * 6; x < b.right; x += largo + p.r.nextDouble() * 12) {
      p.c.drawLine(Offset(x, y), Offset(x, y - alto), q);
    }
  }
  p.desgaste(b, f: .5);
  p.c.restore();
}

/// Muralla en talud (más ancha abajo), con sus sillares y el cordón de piedra arriba.
void _talud(Pincel p, double x, double y, double w, double h, {int col = _piedra, double t = .14, bool cordon = true}) {
  final forma = Path()
    ..addPolygon([Offset(x, y), Offset(x + w, y), Offset(x + w + h * t, y + h), Offset(x - h * t, y + h)], true);
  p.c.drawPath(
    forma,
    Paint()..shader = Gradient.linear(Offset(x, y), Offset(x, y + h), [p.tono(col, 1.12), p.tono(col, .82)]),
  );
  _sillares(p, forma);
  if (cordon) {
    // Cordón: moldura redonda típica de los castillos españoles.
    p.caja(x - 6, y + 10, w + 12, 7, col, vert: true, a: 1.35, z: .6, rad: 3.5);
  }
}

/// Almenas sobre un muro, desde y hacia arriba.
void _almenas(Pincel p, double x, double y, double w, {double ancho = 18, double hueco = 12, double h = 16, int col = _piedra}) {
  for (var a = x; a + ancho <= x + w + .5; a += ancho + hueco) {
    p.caja(a, y - h, ancho, h, col, a: 1.15, z: .75);
    p.caja(a, y - h, ancho, 3, col, vert: true, a: 1.4, z: 1);
  }
}

/// Parapeto con troneras: por cada hueco asoma la boca de un cañón.
void _parapeto(Pincel p, double x, double y, double w, {int canones = 3, int dir = 1, int col = _piedra}) {
  p.caja(x, y - 20, w, 20, col, vert: true, a: 1.2, z: .8);
  for (var k = 0; k < canones; k++) {
    final cx = x + w * (k + .5) / canones;
    p.caja(cx - 9, y - 20, 18, 12, 0x2e261c);
    _bocaCanon(p, cx, y - 12, dir, .8);
  }
  p.caja(x - 2, y - 22, w + 4, 4, _cal, vert: true);
}

/// Boca de cañón que asoma de la muralla.
void _bocaCanon(Pincel p, double x, double y, int dir, [double s = 1]) {
  p.rama(Offset(x, y), Offset(x + dir * 26 * s, y - 3 * s), 6 * s, 4.6 * s, 0x34343a);
  p.bola(x + dir * 26 * s, y - 3 * s, 5 * s, 5.4 * s, 0x2a2a30);
  p.c.drawCircle(Offset(x + dir * 27 * s, y - 3 * s), 2.4 * s, Paint()..color = const Color(0xff0a0a0c));
}

/// Garita: el puesto redondo del centinela, con su cúpula, sobre una ménsula.
void _garita(Pincel p, double cx, double top, [double s = 1, int col = _piedra]) {
  p.poli([Offset(cx - 15 * s, top), Offset(cx + 15 * s, top), Offset(cx + 6 * s, top + 24 * s), Offset(cx, top + 30 * s), Offset(cx - 6 * s, top + 24 * s)], col, a: 1.2, z: .6);
  for (var k = 0; k < 3; k++) {
    p.linea(Offset(cx - (13 - k * 4) * s, top + (5 + k * 7) * s), Offset(cx + (13 - k * 4) * s, top + (5 + k * 7) * s), 1.2, const Color(0x33000000));
  }
  p.caja(cx - 15 * s, top - 40 * s, 30 * s, 40 * s, col, a: 1.3, z: .62);
  p.caja(cx - 2.5 * s, top - 31 * s, 5 * s, 15 * s, 0x2a2018, rad: 2 * s);
  p.caja(cx - 17 * s, top - 43 * s, 34 * s, 5 * s, _cal, vert: true, rad: 2);
  p.cupula(cx, top - 43 * s, 15 * s, 15 * s, col);
  p.bola(cx, top - 60 * s, 4 * s, 5 * s, col);
}

/// Bandera de Venezuela en su asta.
void _banderaFija(Pincel p, double x, double base, double h, [double s = 1, double t = 0]) {
  p.linea(Offset(x, base), Offset(x, base - h), 3 * s, p.tono(0xd8d4cc));
  p.bola(x, base - h - 3 * s, 3.4 * s, 3.4 * s, 0xe8c040);
  ondearBandera(p, x + 1.5 * s, base - h + 2 * s, 62 * s, 40 * s, t);
}

/// Tricolor ondeando: amarillo, azul con las estrellas y rojo.
void ondearBandera(Pincel p, double x, double y, double w, double h, double t) {
  Offset q(double u, double v) => Offset(x + u * w, y + v * h + sin(u * 5.5 - t * 6) * h * .12 * u);
  for (final (k, col) in const [(0, 0xf6d02a), (1, 0x1e3ea0), (2, 0xd8202a)].indexed) {
    final v0 = k / 3, v1 = (k + 1) / 3;
    final o = <Offset>[for (var u = 0.0; u <= 1.001; u += .1) q(u, v0), for (var u = 1.0; u >= -.001; u -= .1) q(u, v1)];
    p.c.drawPath(Path()..addPolygon(o, true), Paint()..color = p.tono(col.$2, 1.05));
  }
  for (var k = 0; k < 8; k++) {
    final a = pi * (.18 + .64 * k / 7);
    final o = q(.5 - cos(a) * .2, .5 - sin(a) * .1 + .03);
    p.c.drawCircle(o, max(1, h * .035), Paint()..color = const Color(0xffffffff));
  }
}

/// Rocas de la costa con espuma de las olas al pie.
void _rocas(Pincel p, double x0, double x1, double h, {int col = _roca, bool espuma = true}) {
  final o = <Offset>[Offset(x0, 4)];
  for (var x = x0; x <= x1; x += 18) {
    final u = (x - x0) / (x1 - x0);
    o.add(Offset(x, -h * sin(u * pi).clamp(.15, 1) * (.75 + p.r.nextDouble() * .35)));
  }
  o.add(Offset(x1, 4));
  final forma = Path()..addPolygon(o, true);
  p.c.drawPath(forma, Paint()..shader = Gradient.linear(Offset(0, -h), const Offset(0, 4), [p.tono(col, 1.2), p.tono(col, .6)]));
  p.c.save();
  p.c.clipPath(forma);
  for (var i = 0; i < (x1 - x0) / 9; i++) {
    final x = x0 + p.r.nextDouble() * (x1 - x0), y = -p.r.nextDouble() * h;
    p.c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 10 + p.r.nextDouble() * 26, height: 5 + p.r.nextDouble() * 10),
        Paint()..color = (p.r.nextBool() ? const Color(0x22ffffff) : const Color(0x30000000)));
  }
  p.c.restore();
  if (!espuma) return;
  for (var x = x0; x < x1; x += 11) {
    p.c.drawOval(Rect.fromCenter(center: Offset(x + p.r.nextDouble() * 8, -2 - p.r.nextDouble() * 6), width: 14 + p.r.nextDouble() * 16, height: 6 + p.r.nextDouble() * 6),
        Paint()..color = Color.fromRGBO(255, 255, 255, .55 + p.r.nextDouble() * .4));
  }
}

/// Arco apuntado (gótico).
Path _ojiva(double x, double y, double w, double h) => Path()
  ..moveTo(x, y + h)
  ..lineTo(x, y + w * .55)
  ..quadraticBezierTo(x, y + w * .08, x + w / 2, y)
  ..quadraticBezierTo(x + w, y + w * .08, x + w, y + w * .55)
  ..lineTo(x + w, y + h)
  ..close();

/// Casita colonial de pueblo: paredes de cal, techo de teja y puerta de color.
void _casita(Pincel p, double x, double w, double h, int pared, int puerta) {
  p.muro(x, -h, w, h, pared, a: 1.1, z: .82);
  p.poli([Offset(x - 8, -h + 2), Offset(x + w * .25, -h - 24), Offset(x + w * .75, -h - 24), Offset(x + w + 8, -h + 2)], _teja, vert: true, a: 1.2, z: .65);
  for (var i = 0; i < w / 9; i++) {
    p.linea(Offset(x - 4 + i * 9, -h), Offset(x + w * .25 + i * 4.6, -h - 23), 1, p.tono(_teja, .5));
  }
  p.caja(x + w * .5 - 11, -44, 22, 44, puerta, a: 1.1, z: .7, rad: 2);
  for (final wx in [x + 10.0, x + w - 30]) {
    if (wx + 20 > x + w * .5 - 14 && wx < x + w * .5 + 14) continue;
    p.caja(wx, -h + 26, 20, 30, puerta, a: 1, z: .7);
    p.caja(wx - 3, -h + 54, 26, 4, 0xffffff);
  }
  p.caja(x, -8, w, 8, 0x8a7a68, vert: true);
}

/// Peñero: lancha de pescador, de colores, varada en la arena.
void _penero(Pincel p, double x, double y, double s, int col) {
  p.poli([Offset(x - 60 * s, y - 22 * s), Offset(x + 70 * s, y - 26 * s), Offset(x + 52 * s, y), Offset(x - 48 * s, y)], col, vert: true, a: 1.2, z: .7);
  p.caja(x - 58 * s, y - 25 * s, 126 * s, 6 * s, 0xffffff, vert: true);
  p.caja(x - 50 * s, y - 10 * s, 98 * s, 4 * s, 0xf0d040);
  p.caja(x + 30 * s, y - 40 * s, 22 * s, 16 * s, 0x3a3a40, rad: 3);
}

// ---------------------------------------------------------------- Fondo en tierra

/// Pampatar: el pueblo frente a la bahía, con la iglesia del Cristo y los peñeros en la arena.
void pampatar(Pincel p) {
  // Cerros verdes detrás del pueblo.
  // Bajan hasta el suelo por los dos lados: así no quedan cortados ni en el aire.
  final cerro = Path()..moveTo(0, 0);
  for (var x = 0.0; x <= 1150; x += 25) {
    final falda = pow(sin(x / 1150 * pi), .5);
    cerro.lineTo(x, -(150 + 70 * sin(x / 1150 * pi * 1.4 + .4).abs() + 16 * sin(x / 60)) * falda);
  }
  cerro
    ..lineTo(1150, 0)
    ..close();
  p.c.drawPath(cerro, Paint()..shader = Gradient.linear(const Offset(0, -240), Offset.zero, [p.tono(0x7a9a5c), p.tono(0x4c7a40)]));
  p.c.save();
  p.c.clipPath(cerro);
  for (var i = 0; i < 90; i++) {
    final x = p.r.nextDouble() * 1150, y = -20 - p.r.nextDouble() * 160;
    p.bola(x, y, 9 + p.r.nextDouble() * 10, 7 + p.r.nextDouble() * 6, 0x4a7a3c);
  }
  p.c.restore();
  // Casas.
  const paredes = [0xf2e8d0, 0xf4d880, 0x9ad0d8, 0xf2b8a0, 0xf6f0e4, 0xb8d890];
  const puertas = [0x2e7ab8, 0x2a8a5a, 0xb83a2c, 0x7a3aa0, 0x1c6a9a, 0xd07020];
  var x = 30.0;
  for (var k = 0; x < 640; k++) {
    final w = 80 + p.r.nextDouble() * 50, h = 70 + p.r.nextDouble() * 30;
    _casita(p, x, w, h, paredes[k % paredes.length], puertas[k % puertas.length]);
    x += w + 10;
  }
  // Iglesia del Santísimo Cristo del Buen Viaje: blanca, con su torre.
  const ix = 690.0;
  p.muro(ix, -170, 200, 170, _cal, a: 1.15, z: .85);
  p.poli(const [Offset(ix - 8, -170), Offset(ix + 100, -228), Offset(ix + 208, -170)], _cal, a: 1.25, z: .85);
  p.cornisa(ix - 8, -174, 216, 0xffffff);
  p.camino(p.arco(ix + 76, -96, 48, 96), 0x6a3a22);
  p.c.drawCircle(const Offset(ix + 100, -136), 13, Paint()..color = p.tono(0x3a5a8a));
  p.cruz(ix + 100, -226, 26);
  p.muro(ix + 200, -260, 70, 260, _cal, a: 1.2, z: .8);
  for (final y in [-150.0, -258.0]) {
    p.cornisa(ix + 195, y, 80, 0xffffff);
  }
  p.camino(p.arco(ix + 218, -238, 34, 56), 0x3a3028);
  p.bola(ix + 235, -206, 9, 11, 0xc8a040);
  p.cupula(ix + 235, -262, 32, 30, _cal);
  p.cruz(ix + 235, -292, 24);
  // Peñeros en la arena y palmeras.
  _penero(p, 170, 0, .9, 0x2e8ac8);
  _penero(p, 420, 0, .8, 0xe05a3a);
  _penero(p, 1010, 0, .95, 0x38a868);
  p.palma(600, 240, .75);
  p.palma(965, 270, .85);
  p.palma(1110, 220, .7);
  p.caja(0, -12, 1150, 12, 0xecd6a4, vert: true, a: 1.1, z: .85);
}

/// Castillo de San Carlos de Borromeo: fortaleza baja, cuadrada, con baluartes y garitas.
void castilloSanCarlos(Pincel p) {
  _rocas(p, 20, 1280, 40, espuma: false);
  // Edificios del patio, que asoman por encima de la muralla.
  p.muro(440, -232, 420, 100, _cal, a: 1.1, z: .8);
  p.caja(432, -238, 436, 8, 0xffffff, vert: true);
  for (var i = 0; i < 7; i++) {
    p.camino(p.arco(462 + i * 56, -214, 26, 44), 0x4a3a2a);
  }
  // Espadaña: campanario de pared.
  p.muro(620, -300, 60, 68, _cal);
  p.camino(p.arco(636, -292, 28, 40), 0x2a2420);
  p.bola(650, -262, 8, 10, 0xc8a040);
  p.poli(const [Offset(612, -300), Offset(650, -326), Offset(688, -300)], _cal, a: 1.25, z: .85);
  p.cruz(650, -324, 20);
  // Cortina central, un poco más atrás.
  _talud(p, 330, -150, 640, 120, col: _piedraOsc);
  _parapeto(p, 330, -150, 640, canones: 5, col: _piedraOsc);
  // Portada de la entrada, con su escudo.
  p.caja(588, -128, 124, 98, _cal, a: 1.15, z: .8);
  p.camino(p.arco(612, -110, 76, 82), 0x2a2018);
  p.caja(620, -72, 60, 44, 0x6a4024, a: 1.1, z: .7);
  for (var k = 0; k < 4; k++) {
    p.linea(Offset(624 + k * 15, -72), Offset(624 + k * 15, -28), 1.4, const Color(0x55000000));
  }
  p.caja(626, -150, 48, 24, 0xd8c8a8, rad: 4);
  p.bola(650, -138, 10, 9, 0xc89a3a);
  p.cornisa(582, -132, 136, 0xffffff, 6);
  // Puente sobre el foso.
  p.poli(const [Offset(600, -28), Offset(700, -28), Offset(720, 0), Offset(580, 0)], 0x8a6a48, vert: true);
  // Baluartes con sus garitas.
  for (final (x, d) in [(150.0, -1), (970.0, 1)]) {
    _talud(p, x, -168, 180, 138);
    _parapeto(p, x, -168, 180, canones: 2, dir: d);
    _garita(p, d < 0 ? x + 8 : x + 172, -168, 1.05);
  }
  _banderaFija(p, 650, -326, 120, 1.1, .7);
  p.palma(70, 230, .75);
  p.palma(1230, 250, .8);
}

/// Basílica de Nuestra Señora del Valle: neogótica, rosada y blanca, con dos torres de agujas.
void basilica(Pincel p) {
  // Plaza con su piso y sus faroles.
  p.caja(0, -16, 1000, 16, 0xc8c0b4, vert: true, a: 1.15, z: .8);
  for (var i = 0; i < 25; i++) {
    p.linea(Offset(i * 40.0, -16), Offset(i * 40.0 - 6, 0), 1.4, const Color(0x33000000));
  }
  // Nave lateral, hacia la derecha, con contrafuertes y pináculos.
  p.muro(700, -250, 250, 250, _rosa, a: .95, z: .7);
  p.poli(const [Offset(690, -248), Offset(730, -318), Offset(945, -318), Offset(960, -248)], 0x5a5a64, vert: true, a: 1.2, z: .7);
  p.cornisa(690, -252, 270, _blancoB, 7);
  for (var i = 0; i < 4; i++) {
    final x = 724.0 + i * 60;
    p.camino(_ojiva(x, -210, 26, 120), _blancoB);
    p.c.drawPath(_ojiva(x + 4, -204, 18, 112), Paint()..shader = Gradient.linear(Offset(x, -210), Offset(x, -90), const [Color(0xff6a90c8), Color(0xff2a3a6a)]));
    p.caja(x + 38, -262, 12, 262, _blancoB, a: 1.1, z: .7);
    p.poli([Offset(x + 36, -262), Offset(x + 44, -296), Offset(x + 52, -262)], _blancoB);
  }
  // Fachada central.
  const cx = 470.0;
  p.muro(cx - 140, -340, 280, 340, _rosa);
  p.poli(const [Offset(cx - 150, -338), Offset(cx, -440), Offset(cx + 150, -338)], _blancoB, a: 1.2, z: .85);
  p.poli(const [Offset(cx - 124, -342), Offset(cx, -426), Offset(cx + 124, -342)], _rosa, a: 1.1, z: .8);
  p.cruz(cx, -438, 40);
  // Galería de arquillos bajo el hastial.
  for (var i = 0; i < 7; i++) {
    p.camino(_ojiva(cx - 110 + i * 32, -370, 20, 26), _blancoB);
  }
  p.cornisa(cx - 146, -344, 292, _blancoB, 9);
  // Rosetón.
  p.bola(cx, -258, 54, 54, _blancoB);
  p.c.drawCircle(const Offset(cx, -258), 45, Paint()..color = p.tono(0x2e3e74));
  const vitral = [0xff5a6c, 0x4aa8ff, 0xffd84a, 0x7ad07a];
  for (var k = 0; k < 16; k++) {
    final a = k * pi / 8;
    p.c.drawCircle(Offset(cx + cos(a) * 30, -258 + sin(a) * 30), 9, Paint()..color = p.tono(vitral[k % 4]));
    p.linea(const Offset(cx, -258), Offset(cx + cos(a) * 46, -258 + sin(a) * 46), 2.2, p.tono(_blancoB));
  }
  p.bola(cx, -258, 11, 11, _blancoB);
  // Tres portadas apuntadas.
  for (final (x, w, h) in [(cx - 118, 56.0, 126.0), (cx - 40, 80.0, 168.0), (cx + 62, 56.0, 126.0)]) {
    p.camino(_ojiva(x - 9, -h - 12, w + 18, h + 12), _blancoB);
    p.camino(_ojiva(x, -h, w, h), 0x5a3420);
    p.c.drawPath(_ojiva(x + 6, -h + 6, w - 12, w * .55), Paint()..color = p.tono(0x4a78b8));
    p.linea(Offset(x + w / 2, -h + w * .62), Offset(x + w / 2, 0), 2, const Color(0x88000000));
  }
  // Escalinata.
  for (var i = 0; i < 4; i++) {
    p.caja(cx - 150 - i * 10, -18 + i * 4.5, 300 + i * 20, 5, _blancoB, vert: true);
  }
  // Dos torres con campanario y aguja.
  for (final x in [cx - 262, cx + 140]) {
    p.muro(x, -480, 122, 480, _rosa, a: 1.15, z: .66);
    p.caja(x - 4, -480, 14, 480, _blancoB, a: 1.1, z: .75);
    p.caja(x + 112, -480, 14, 480, _blancoB, a: 1.1, z: .75);
    for (final y in [-150.0, -330.0, -482.0]) {
      p.cornisa(x - 10, y, 142, _blancoB, 9);
    }
    p.camino(_ojiva(x + 40, -126, 42, 90), _blancoB);
    p.c.drawPath(_ojiva(x + 45, -120, 32, 82), Paint()..color = p.tono(0x3a5a96));
    p.camino(_ojiva(x + 34, -300, 54, 130), _blancoB);
    p.c.drawPath(_ojiva(x + 40, -294, 42, 122), Paint()..color = p.tono(0x2e3a60));
    // Campanario.
    p.muro(x + 10, -560, 102, 80, _rosa, a: 1.2, z: .7);
    for (var k = 0; k < 2; k++) {
      p.camino(_ojiva(x + 22 + k * 44, -548, 34, 64), _blancoB);
      p.c.drawPath(_ojiva(x + 27 + k * 44, -542, 24, 58), Paint()..color = const Color(0xff1c2238));
    }
    p.bola(x + 61, -508, 8, 10, 0xc8a040);
    // Aguja con sus pináculos.
    p.poli([Offset(x + 14, -562), Offset(x + 61, -720), Offset(x + 108, -562)], _blancoB, a: 1.25, z: .7);
    for (var k = 1; k < 6; k++) {
      final y = -562 - k * 27.0, w = 47 * (1 - k * 27 / 158);
      p.linea(Offset(x + 61 - w, y), Offset(x + 61 + w, y), 1.4, const Color(0x30000000));
    }
    for (final px in [x + 4, x + 118]) {
      p.poli([Offset(px - 8, -562), Offset(px, -604), Offset(px + 8, -562)], _blancoB, a: 1.2, z: .75);
    }
    p.cruz(x + 61, -718, 26);
    p.reflector(x + 61, -300, 150, .25);
  }
  p.reflector(cx, -150, 220, .3);
  // Faroles y árboles de la plaza.
  for (final x in [60.0, 280.0, 660.0, 980.0]) {
    p.linea(Offset(x, -14), Offset(x, -110), 4, p.tono(0x2a2a30));
    p.bola(x, -116, 9, 11, 0xfff0c0);
  }
  for (final x in [140.0, 880.0]) {
    p.arbusto(x, -6, 56, flores: x > 500);
  }
}

/// Castillo de Santa Rosa: arriba del cerro de La Asunción, erizado de cañones, con la montaña detrás.
void castilloSantaRosa(Pincel p) {
  // La montaña de fondo.
  // Sus faldas bajan hasta el suelo: no queda cortada a los lados.
  final monte = Path()..moveTo(0, 0);
  for (var x = 0.0; x <= 1150; x += 20) {
    final u = x / 1150;
    monte.lineTo(x, -(230 + 250 * pow(sin(u * pi), 1.4) + 26 * sin(x / 70) + 14 * sin(x / 23)) * pow(sin(u * pi), .45));
  }
  monte
    ..lineTo(1150, 0)
    ..close();
  p.c.drawPath(monte, Paint()..shader = Gradient.linear(const Offset(0, -500), Offset.zero, [p.tono(0x7aa0b0), p.tono(0x5e8a68)]));
  p.c.save();
  p.c.clipPath(monte);
  for (var i = 0; i < 150; i++) {
    final x = 30 + p.r.nextDouble() * 1090, y = -20 - p.r.nextDouble() * 380;
    p.bola(x, y, 8 + p.r.nextDouble() * 9, 6 + p.r.nextDouble() * 5, 0x5a8a50);
  }
  p.c.restore();
  // El cerro del castillo.
  final cerro = Path()
    ..moveTo(40, 0)
    ..quadraticBezierTo(260, -150, 380, -178)
    ..lineTo(860, -178)
    ..quadraticBezierTo(1000, -140, 1120, 0)
    ..close();
  p.c.drawPath(cerro, Paint()..shader = Gradient.linear(const Offset(0, -180), Offset.zero, [p.tono(0x8aa05a), p.tono(0x5c7a3a)]));
  for (var i = 0; i < 90; i++) {
    final u = p.r.nextDouble(), x = 80 + u * 1000, y = -p.r.nextDouble() * 150 * sin(u * pi);
    p.bola(x, y, 7 + p.r.nextDouble() * 8, 5 + p.r.nextDouble() * 4, 0x4c7034);
  }
  // Camino en zigzag que sube.
  final camino = Path()
    ..moveTo(200, -6)
    ..lineTo(460, -60)
    ..lineTo(260, -110)
    ..lineTo(470, -176);
  p.c.drawPath(camino, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 9
    ..color = p.tono(0xd8c090));
  // Fortaleza.
  _talud(p, 380, -300, 480, 124, t: .18);
  _parapeto(p, 380, -300, 480, canones: 6, dir: -1);
  _talud(p, 500, -372, 240, 72, t: .1, col: _piedraOsc);
  _parapeto(p, 500, -372, 240, canones: 3, dir: 1, col: _piedraOsc);
  p.caja(590, -250, 60, 74, _cal, a: 1.1, z: .8);
  p.camino(p.arco(600, -240, 40, 64), 0x2a2018);
  _garita(p, 386, -300, 1.1);
  _garita(p, 856, -300, 1.1);
  _banderaFija(p, 620, -394, 110, 1, 2.1);
  // Casas de La Asunción al pie del cerro.
  const paredes = [0xf2e8d0, 0xf4d880, 0xf2b8a0, 0x9ad0d8];
  for (var k = 0; k < 5; k++) {
    _casita(p, 20 + k * 230.0 + (k > 2 ? 60 : 0), 90, 60, paredes[k % 4], const [0x2e7ab8, 0xb83a2c, 0x2a8a5a][k % 3]);
  }
}

/// El fortín: torre redonda de piedra sobre el morro, como el de La Galera.
void fortin(Pincel p) {
  _rocas(p, 20, 500, 150);
  const cx = 260.0;
  // Cuerpo cilíndrico: degradado de izquierda a derecha para que se vea redondo.
  final cuerpo = Rect.fromLTRB(cx - 84, -330, cx + 84, -120);
  p.c.drawRect(
    cuerpo,
    Paint()..shader = Gradient.linear(cuerpo.centerLeft, cuerpo.centerRight, [p.tono(_piedra, .75), p.tono(_piedra, 1.2), p.tono(_piedra, 1.05), p.tono(_piedra, .55)], const [0, .3, .6, 1]),
  );
  final hileras = Path()..addRect(cuerpo);
  _sillares(p, hileras, alto: 16, largo: 30);
  p.c.drawOval(Rect.fromCenter(center: const Offset(cx, -120), width: 168, height: 22), Paint()..color = p.tono(_piedra, .6));
  p.caja(cx - 90, -282, 180, 8, _piedra, vert: true, a: 1.35, z: .6, rad: 4);
  // Almenas en redondo: más angostas hacia los lados.
  for (var k = 0; k < 7; k++) {
    final a = -pi / 2 + (k - 3) / 3.2 * pi / 2, w = 22 * cos(a + pi / 2).abs().clamp(.35, 1.0);
    final x = cx + sin(a + pi / 2) * 78;
    p.caja(x - w / 2, -354, w, 26, _piedra, a: 1.2, z: .7);
  }
  p.caja(cx - 88, -332, 176, 6, _cal, vert: true);
  p.camino(p.arco(cx - 22, -186, 44, 66), 0x2a2018);
  for (final x in [cx - 46, cx + 40]) {
    p.caja(x, -256, 7, 22, 0x2a2018, rad: 3);
  }
  _bocaCanon(p, cx + 80, -296, 1, 1);
  _bocaCanon(p, cx - 80, -296, -1, 1);
  _banderaFija(p, cx, -354, 90, .9, 1.3);
}

/// Faro de ladrillo con dos balcones y la linterna arriba.
void faro(Pincel p) {
  _rocas(p, 10, 410, 60);
  // Casita del farero.
  p.muro(40, -110, 120, 60, _cal, a: 1.15, z: .85);
  p.poli(const [Offset(32, -108), Offset(100, -140), Offset(168, -108)], _teja, vert: true);
  p.caja(88, -92, 22, 42, 0x2e7ab8);
  const cx = 250.0;
  Offset borde(double y, int lado) {
    final u = (y + 60) / -350, w = 58 - 20 * u;
    return Offset(cx + lado * w, y);
  }

  final torre = Path()..addPolygon([borde(-60, -1), borde(-410, -1), borde(-410, 1), borde(-60, 1)], true);
  p.c.drawPath(
    torre,
    Paint()..shader = Gradient.linear(Offset(cx - 58, 0), Offset(cx + 58, 0), [p.tono(0xb4502e, .75), p.tono(0xc8603a, 1.2), p.tono(0xb4502e, .55)], const [0, .35, 1]),
  );
  p.c.save();
  p.c.clipPath(torre);
  var fila = 0;
  for (var y = -60.0; y > -412; y -= 9, fila++) {
    p.c.drawLine(Offset(cx - 70, y), Offset(cx + 70, y), Paint()
      ..strokeWidth = 1.4
      ..color = const Color(0x55f0d8c0));
    for (var x = cx - 70 + (fila.isOdd ? 9 : 0); x < cx + 70; x += 18) {
      p.c.drawLine(Offset(x, y), Offset(x, y - 9), Paint()
        ..strokeWidth = 1
        ..color = const Color(0x40f0d8c0));
    }
  }
  p.c.restore();
  for (final y in [-150.0, -260.0, -360.0]) {
    p.caja(cx - 7, y, 14, 24, 0x2a2a36, rad: 7);
  }
  p.caja(cx - 14, -100, 28, 40, 0x5a3a22, rad: 3);
  // Balcones con baranda.
  for (final (y, w) in [(-240.0, 74.0), (-412.0, 64.0)]) {
    p.caja(cx - w, y, w * 2, 8, 0xe8e4dc, vert: true);
    p.c.drawPath(
      Path()
        ..moveTo(cx - w + 8, y + 8)
        ..lineTo(cx - 30, y + 26)
        ..lineTo(cx + 30, y + 26)
        ..lineTo(cx + w - 8, y + 8)
        ..close(),
      Paint()..color = p.tono(0xd8d0c4, .7),
    );
    for (var x = cx - w + 4; x <= cx + w - 4; x += 9) {
      p.linea(Offset(x, y), Offset(x, y - 24), 1.8, p.tono(0x30343c));
    }
    p.linea(Offset(cx - w, y - 24), Offset(cx + w, y - 24), 2.6, p.tono(0x30343c));
  }
  // Linterna: vidrio con la luz, techo verde y veleta.
  final vidrio = Rect.fromLTRB(cx - 34, -486, cx + 34, -414);
  p.caja(vidrio.left - 4, vidrio.top - 2, vidrio.width + 8, vidrio.height + 2, 0x30343c);
  p.c.drawRect(vidrio, Paint()..shader = Gradient.linear(vidrio.topLeft, vidrio.bottomRight, const [Color(0xffe8f8ff), Color(0xff9ad0e8), Color(0xfff8f0c0)], const [0, .5, 1]));
  for (var k = 1; k < 4; k++) {
    p.linea(Offset(vidrio.left + k * 17, vidrio.top), Offset(vidrio.left + k * 17, vidrio.bottom), 2, p.tono(0x30343c));
  }
  p.bola(cx, -450, 14, 14, 0xfff4b0);
  p.resplandor(cx, -450, 90, const Color(0x88fff0b0));
  p.cupula(cx, -486, 42, 34, 0x2e7a62);
  p.linea(Offset(cx, -520), Offset(cx, -548), 2.4, p.tono(0x30343c));
  p.bola(cx, -520, 5, 5, 0x2e7a62);
}

/// Letrero de bienvenida, de letras grandes y de colores, en la arena.
void bienvenidos(Pincel p) {
  // Base de piedra con matas.
  p.muro(20, -62, 520, 62, 0xd8c8a8, a: 1.2, z: .8);
  p.caja(14, -68, 532, 8, 0xfff4e0, vert: true, rad: 3);
  for (final x in [44.0, 190.0, 340.0, 500.0]) {
    p.arbusto(x, -60, 24, flores: true);
  }
  void palabra(String t, double cx, double y, double tam, List<int> colores, {double paso = 0}) {
    Paragraph letra(int k) {
      final pb = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.left))
        ..pushStyle(TextStyle(
          fontFamily: 'Segoe UI',
          fontSize: tam,
          fontWeight: FontWeight.w900,
          color: p.tono(colores[k % colores.length], 1.08),
          shadows: const [Shadow(color: Color(0xff1a2a40), offset: Offset(3, 4)), Shadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(2, 6))],
        ))
        ..addText(t[k]);
      return pb.build()..layout(ParagraphConstraints(width: tam * 2));
    }

    final letras = [for (var k = 0; k < t.length; k++) letra(k)];
    final total = letras.fold(0.0, (a, g) => a + g.maxIntrinsicWidth) + paso * (t.length - 1);
    var x = cx - total / 2;
    for (final g in letras) {
      p.c.drawParagraph(g, Offset(x, y - g.height / 2));
      x += g.maxIntrinsicWidth + paso;
    }
  }

  palabra('BIENVENIDOS', 280, -205, 32, const [0xffffff], paso: 4);
  palabra('MARGARITA', 280, -128, 76, const [0xf8c828, 0x2ec4d0, 0xf06040, 0x3a7ae0, 0x48c060, 0xf08ac0, 0xf8a028, 0x2ec4d0, 0xf06040]);
  // Sol y gaviota sobre el letrero.
  p.bola(500, -250, 24, 24, 0xffd040);
  p.resplandor(500, -250, 60, const Color(0x66fff0a0));
  final gav = Path()
    ..moveTo(70, -246)
    ..quadraticBezierTo(84, -262, 98, -248)
    ..quadraticBezierTo(112, -262, 126, -246);
  p.c.drawPath(gav, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.4
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xffffffff));
}

// ---------------------------------------------------------------- Bajo el agua

/// Tinte azul del agua sobre todo lo dibujado: lo de más atrás se ve más azul.
void _alAgua(Pincel p, double w, double h, double f) {
  p.c.drawRect(Rect.fromLTWH(-10, -h - 10, w + 20, h + 30), Paint()
    ..blendMode = BlendMode.srcATop
    ..shader = Gradient.linear(Offset(0, -h), Offset.zero, [Color.fromRGBO(30, 110, 160, f * 1.2), Color.fromRGBO(20, 90, 130, f * .7)]));
}

/// Coral de ramas (cuerno de ciervo).
void _coralRamas(Pincel p, Offset o, double largo, double ang, int col, int nivel) {
  final f = o + Offset(cos(ang), sin(ang)) * largo;
  p.rama(o, f, largo * .12 + 2, largo * .09 + 1.5, col);
  if (nivel <= 0) {
    p.bola(f.dx, f.dy, largo * .1 + 2, largo * .1 + 2, col);
    return;
  }
  for (final d in [-.45, .42]) {
    _coralRamas(p, f, largo * (.62 + p.r.nextDouble() * .2), ang + d + (p.r.nextDouble() - .5) * .3, col, nivel - 1);
  }
}

/// Coral cerebro: una bola con surcos.
void _coralCerebro(Pincel p, double x, double r, int col) {
  p.bola(x, -r * .7, r * 1.2, r * .85, col);
  p.c.save();
  p.c.clipPath(Path()..addOval(Rect.fromCenter(center: Offset(x, -r * .7), width: r * 2.4, height: r * 1.7)));
  for (var k = 0; k < 7; k++) {
    final y = -r * 1.4 + k * r * .24;
    final o = Path()..moveTo(x - r * 1.3, y);
    for (var u = -1.3; u <= 1.3; u += .1) {
      o.lineTo(x + u * r, y + sin(u * 9 + k) * r * .07);
    }
    p.c.drawPath(o, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = p.tono(col, .6));
  }
  p.c.restore();
}

/// Abanico de mar: red de varitas moradas.
void _abanico(Pincel p, double x, double h, int col) {
  for (var k = 0; k < 12; k++) {
    final a = -pi / 2 + (k - 5.5) / 6 * .9;
    final o = Offset(x, 0), f = o + Offset(cos(a), sin(a)) * h * (.75 + p.r.nextDouble() * .25);
    final m = Offset.lerp(o, f, .5)! + Offset((p.r.nextDouble() - .5) * 18, 0);
    p.c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy)
        ..quadraticBezierTo(m.dx, m.dy, f.dx, f.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = p.tono(col),
    );
  }
  for (var y = -h * .25; y > -h * .95; y -= h * .1) {
    final w = h * .5 * (-y / h + .15);
    p.c.drawLine(Offset(x - w, y), Offset(x + w, y - 4), Paint()
      ..strokeWidth = 1.2
      ..color = p.tono(col, .8));
  }
}

/// Esponja de tubos.
void _tubos(Pincel p, double x, int col) {
  for (var k = 0; k < 4; k++) {
    final h = 40 + p.r.nextDouble() * 50, tx = x + k * 15;
    p.caja(tx, -h, 13, h, col, a: 1.3, z: .7, rad: 6);
    p.c.drawOval(Rect.fromLTWH(tx + 1.5, -h - 2, 10, 6), Paint()..color = p.tono(col, .35));
  }
}

/// Algas largas.
void _algas(Pincel p, double x, double h, int col) {
  for (var k = 0; k < 3; k++) {
    final o = Path()..moveTo(x + k * 7, 0);
    for (var y = 0.0; y > -h; y -= 12) {
      o.lineTo(x + k * 7 + sin(y / 22 + k) * 9, y);
    }
    p.c.drawPath(o, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0 - k
      ..strokeCap = StrokeCap.round
      ..color = p.tono(col, .9 + k * .15));
  }
}

/// Arrecife de coral: rocas cubiertas de corales de colores, abanicos, esponjas y algas.
void arrecife(Pincel p, {bool b = false}) {
  const w = 1600.0;
  p.c.saveLayer(null, Paint());
  // Peñascos.
  for (final (x0, x1, h) in b ? const [(40.0, 520.0, 240.0), (700.0, 1000.0, 150.0), (1150.0, 1580.0, 300.0)] : const [(0.0, 420.0, 180.0), (520.0, 1060.0, 320.0), (1200.0, 1560.0, 200.0)]) {
    _rocas(p, x0, x1, h, col: 0x5a6a6a, espuma: false);
  }
  const colores = [0xf07a5a, 0xf0a040, 0xe868a8, 0xa070d8, 0xf8d050, 0x58c8b8];
  for (var i = 0; i < 26; i++) {
    final x = 20 + p.r.nextDouble() * (w - 40), base = -p.r.nextDouble() * 120;
    final col = colores[p.r.nextInt(colores.length)];
    p.c.save();
    p.c.translate(0, base);
    switch ((i + (b ? 2 : 0)) % 6) {
      case 0 || 3:
        _coralRamas(p, Offset(x, 0), 34 + p.r.nextDouble() * 22, -pi / 2 + (p.r.nextDouble() - .5) * .5, col, 3);
      case 1:
        _coralCerebro(p, x, 26 + p.r.nextDouble() * 20, col);
      case 2:
        _abanico(p, x, 90 + p.r.nextDouble() * 70, b ? 0xc050c0 : 0x9a4ad0);
      case 4:
        _tubos(p, x, col);
      default:
        _algas(p, x, 90 + p.r.nextDouble() * 120, 0x3a9a5a);
    }
    p.c.restore();
  }
  // Estrellas de mar y erizos en las rocas.
  for (var i = 0; i < 8; i++) {
    final x = 40 + p.r.nextDouble() * (w - 80), y = -10 - p.r.nextDouble() * 40;
    if (i.isEven) {
      final o = <Offset>[for (var k = 0; k < 10; k++) Offset(x + cos(k * pi / 5 - pi / 2) * (k.isEven ? 16 : 7), y + sin(k * pi / 5 - pi / 2) * (k.isEven ? 16 : 7))];
      p.poli(o, 0xf06a3a);
    } else {
      for (var k = 0; k < 14; k++) {
        final a = k * pi / 7;
        p.linea(Offset(x, y), Offset(x + cos(a) * 16, y + sin(a) * 16), 1.6, p.tono(0x2a1a3a));
      }
      p.bola(x, y, 8, 8, 0x3a2a4a);
    }
  }
  _alAgua(p, w, 430, b ? .32 : .26);
  p.c.restore();
}

/// Barco hundido, inclinado sobre la arena y cubierto de corales.
void naufragio(Pincel p) {
  p.c.saveLayer(null, Paint());
  _rocas(p, 0, 300, 120, col: 0x5a6a6a, espuma: false);
  _rocas(p, 1100, 1400, 160, col: 0x5a6a6a, espuma: false);
  p.c.save();
  p.c.translate(700, -10);
  p.c.rotate(-.12);
  // Casco de madera.
  final casco = Path()
    ..moveTo(-380, -170)
    ..lineTo(330, -200)
    ..quadraticBezierTo(420, -150, 360, -40)
    ..quadraticBezierTo(0, 30, -330, -20)
    ..quadraticBezierTo(-400, -90, -380, -170)
    ..close();
  p.c.drawPath(casco, Paint()..shader = Gradient.linear(const Offset(0, -200), const Offset(0, 20), [p.tono(0x7a5a3c), p.tono(0x3a2a1c)]));
  p.c.save();
  p.c.clipPath(casco);
  for (var y = -190.0; y < 20; y += 16) {
    p.c.drawLine(Offset(-420, y), Offset(420, y + 8), Paint()
      ..strokeWidth = 2
      ..color = const Color(0x55000000));
  }
  // Boquete del choque.
  p.c.drawPath(
    Path()..addPolygon(const [Offset(-60, -120), Offset(10, -150), Offset(60, -96), Offset(20, -40), Offset(-50, -56)], true),
    Paint()..color = const Color(0xff10181c),
  );
  p.c.restore();
  // Ojos de buey.
  for (var k = 0; k < 5; k++) {
    p.bola(-260 + k * 110, -140, 12, 12, 0x8a7a50);
    p.c.drawCircle(Offset(-260 + k * 110, -140), 7, Paint()..color = const Color(0xff10202a));
  }
  // Cubierta y mástil roto.
  p.caja(-380, -186, 720, 12, 0x5a4230, vert: true);
  p.rama(const Offset(-40, -186), const Offset(-10, -420), 12, 9, 0x5a4230);
  p.rama(const Offset(-80, -360), const Offset(70, -372), 5, 4, 0x5a4230);
  // Vela hecha jirones.
  p.c.drawPath(
    Path()
      ..moveTo(-74, -356)
      ..lineTo(60, -366)
      ..lineTo(40, -300)
      ..lineTo(10, -320)
      ..lineTo(-20, -270)
      ..lineTo(-50, -300)
      ..close(),
    Paint()..color = p.tono(0xc8c0a8, .8).withValues(alpha: .75),
  );
  // Corales creciendo en el casco.
  for (var i = 0; i < 8; i++) {
    final x = -320 + i * 85.0;
    _coralRamas(p, Offset(x, -190), 22 + p.r.nextDouble() * 12, -pi / 2, const [0xf07a5a, 0xe868a8, 0xf8d050][i % 3], 2);
  }
  p.c.restore();
  // Ancla en la arena.
  p.c.save();
  p.c.translate(1000, -8);
  p.c.rotate(.5);
  p.caja(-5, -110, 10, 110, 0x4a4a4e, rad: 4);
  p.c.drawCircle(const Offset(0, -118), 10, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..color = p.tono(0x4a4a4e));
  p.c.drawArc(const Rect.fromLTWH(-40, -40, 80, 60), .2, pi - .4, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 8
    ..color = p.tono(0x4a4a4e));
  p.c.restore();
  for (var i = 0; i < 10; i++) {
    final x = 40 + p.r.nextDouble() * 1320;
    if (x > 300 && x < 1080) continue;
    i.isEven ? _algas(p, x, 100 + p.r.nextDouble() * 80, 0x3a9a5a) : _coralCerebro(p, x, 22, 0xf0a040);
  }
  _alAgua(p, 1400, 430, .3);
  p.c.restore();
}

// ---------------------------------------------------------------- Suelos

/// Arena de la playa, el empedrado de los castillos, la orilla, el mar bajito y el fondo del mar.
void sueloMargarita(Pincel p, String t) {
  switch (t) {
    case 'empedrado':
      p.caja(0, 0, 400, 170, 0x9a8c74, vert: true, a: 1.05, z: .5);
      for (var f = 0; f < 6; f++) {
        for (var i = 0; i < 10; i++) {
          final x = i * 40.0 + (f.isOdd ? 20 : 0) + p.r.nextDouble() * 4, y = 4 + f * 15.0, rx = 16.5 + p.r.nextDouble() * 2.5;
          for (final d in [-400.0, 0.0, 400.0]) {
            p.bola(x + d, y + 6, rx, 6.5, const [0xb8a888, 0xa89878, 0xc8b898][(i + f) % 3]);
          }
        }
      }
      p.caja(0, 0, 400, 5, 0xe8dcc0, vert: true);
    case 'mar':
      // Arena mojada bajo el agua de la orilla (el agua la pone el pintor).
      p.caja(0, 0, 400, 170, 0xa88c62, vert: true, a: 1.1, z: .5);
    case 'lecho':
      p.caja(0, 0, 400, 170, 0x9aa89a, vert: true, a: 1, z: .4);
      for (var i = 0; i < 40; i++) {
        p.c.drawOval(Rect.fromCenter(center: Offset(p.r.nextDouble() * 400, 10 + p.r.nextDouble() * 150), width: 10 + p.r.nextDouble() * 30, height: 3 + p.r.nextDouble() * 4),
            Paint()..color = (i.isEven ? const Color(0x22ffffff) : const Color(0x22000000)));
      }
      // Ondas de arena.
      for (var k = 0; k < 3; k++) {
        final o = Path()..moveTo(0, 14 + k * 18);
        for (var x = 0.0; x <= 400; x += 10) {
          o.lineTo(x, 14 + k * 18 + sin(x / 400 * 2 * pi * 3 + k) * 2.5);
        }
        p.c.drawPath(o, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x33ffffff));
      }
      for (var i = 0; i < 6; i++) {
        final x = 20 + p.r.nextDouble() * 360;
        p.bola(x, 2, 10 + p.r.nextDouble() * 14, 6 + p.r.nextDouble() * 6, 0x6a7470);
      }
      for (var i = 0; i < 3; i++) {
        final x = 30 + p.r.nextDouble() * 340;
        for (var k = 0; k < 6; k++) {
          p.linea(Offset(x + k * 3, 2), Offset(x + k * 3 + sin(k * 1.0) * 6, -14 - k % 3 * 6), 2.4, p.tono(0x4a9a5a));
        }
      }
      p.caja(0, 0, 400, 4, 0xc8d4c0, vert: true);
    default:
      // Arena (y en la orilla, mojada y con espuma).
      p.caja(0, 0, 400, 170, 0xecd6a4, vert: true, a: 1.08, z: .6);
      for (var i = 0; i < 90; i++) {
        p.c.drawCircle(Offset(p.r.nextDouble() * 400, 6 + p.r.nextDouble() * 160), .8 + p.r.nextDouble() * 1.6,
            Paint()..color = (i.isEven ? const Color(0x44a07838) : const Color(0x66fff8e0)));
      }
      for (var k = 0; k < 3; k++) {
        final o = Path()..moveTo(0, 20 + k * 30);
        for (var x = 0.0; x <= 400; x += 10) {
          o.lineTo(x, 20 + k * 30 + sin(x / 400 * 2 * pi * 2 + k * 2) * 3);
        }
        p.c.drawPath(o, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0x22806040));
      }
        // Conchas y estrellitas en la arena.
        for (var i = 0; i < 4; i++) {
          final x = 20 + p.r.nextDouble() * 360, y = 16 + p.r.nextDouble() * 60;
          p.c.drawArc(Rect.fromCenter(center: Offset(x, y), width: 14, height: 12), pi, pi, true, Paint()..color = p.tono(i.isEven ? 0xf8e0d0 : 0xf0b8a0));
        }
        p.caja(0, 0, 400, 5, 0xf8ecc8, vert: true);
  }
}

// ---------------------------------------------------------------- Lo que se mueve

/// Tramo de muralla para caminar por encima: [w] de largo y [h] de alto (hasta el suelo).
/// El adarve queda en y = 0; detrás, el parapeto con almenas.
void dibujarMuralla(Pincel p, double w, double h) {
  // Parapeto de atrás, más oscuro (queda detrás del jugador).
  p.caja(0, -34, w, 34, _piedraOsc, vert: true, a: 1, z: .75);
  _almenas(p, 4, -34, w - 8, ancho: 22, hueco: 14, h: 20, col: _piedraOsc);
  // Frente de la muralla.
  final frente = Path()..addRect(Rect.fromLTWH(0, 0, w, h));
  p.c.drawPath(frente, Paint()..shader = Gradient.linear(Offset.zero, Offset(0, h), [p.tono(_piedra, 1.12), p.tono(_piedra, .8)]));
  _sillares(p, frente);
  // Arcadas: las bóvedas de los almacenes.
  final n = max(1, (w / 130).floor());
  for (var k = 0; k < n; k++) {
    final aw = min(64.0, w / n - 40), ax = (k + .5) * w / n - aw / 2, ah = min(h - 30, 110.0);
    if (ah < 40) break;
    p.camino(p.arco(ax - 8, h - ah - 8, aw + 16, ah + 8), _cal);
    p.c.drawPath(p.arco(ax, h - ah, aw, ah), Paint()..shader = Gradient.linear(Offset(0, h - ah), Offset(0, h), const [Color(0xff2a2218), Color(0xff4a3a28)]));
  }
  // Borde del adarve y cordón.
  p.caja(-6, -2, w + 12, 10, _cal, vert: true, a: 1.2, z: .75, rad: 2);
  p.caja(-4, 20, w + 8, 7, _piedra, vert: true, a: 1.35, z: .6, rad: 3.5);
  // Sombra de contacto con la arena.
  p.c.drawRect(Rect.fromLTWH(0, h - 14, w, 14), Paint()..shader = Gradient.linear(Offset(0, h - 14), Offset(0, h), const [Color(0x00000000), Color(0x55000000)]));
}

/// Garita al extremo de una muralla (se dibuja en el borde del adarve).
void dibujarGarita(Pincel p) => _garita(p, 0, 8, 1.25);

/// Cañón sobre su cureña, mirando hacia +x. Base en y = 0; la boca queda en (58, -34).
/// [mecha]: 0..1 mientras se enciende; [fuego]: segundos desde el disparo (retroceso).
void dibujarCanon(Pincel p, {double mecha = 0, double fuego = 9, double t = 0}) {
  final atras = fuego < .45 ? -24 * (1 - fuego / .45) : 0.0;
  p.c.save();
  p.c.translate(atras, 0);
  // Cureña de madera.
  p.poli(const [Offset(-40, -6), Offset(-30, -34), Offset(22, -40), Offset(34, -24), Offset(30, -6)], 0x7a4e2c, vert: true, a: 1.2, z: .6);
  p.linea(const Offset(-34, -22), const Offset(28, -26), 2, const Color(0x55000000));
  for (final x in [-20.0, 18.0]) {
    p.bola(x, -12, 13, 13, 0x5a3a20);
    p.c.drawCircle(Offset(x, -12), 8, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = p.tono(0x2a1a10));
    p.bola(x, -12, 4, 4, 0x2a2a2e);
  }
  // Tubo de hierro con sus anillos.
  p.c.save();
  p.c.translate(-6, -38);
  p.c.rotate(-.12);
  p.caja(-30, -11, 86, 22, 0x34343a, vert: true, a: 1.6, z: .55, rad: 9);
  for (final x in [-24.0, 6.0, 40.0]) {
    p.caja(x, -12.5, 6, 25, 0x2a2a30, vert: true, a: 1.4, z: .5, rad: 2);
  }
  p.bola(-31, 0, 8, 9, 0x2a2a30);
  p.caja(54, -13, 10, 26, 0x2a2a30, vert: true, a: 1.5, z: .5, rad: 3);
  p.c.drawOval(const Rect.fromLTWH(60, -8, 6, 16), Paint()..color = const Color(0xff060608));
  p.c.restore();
  p.c.restore();
  // Mecha encendida: chispas en el oído del cañón.
  if (mecha > 0) {
    final o = Offset(-22 + atras, -54);
    p.resplandor(o.dx, o.dy, 18 + 10 * mecha + sin(t * 40) * 4, Color.fromRGBO(255, 180, 60, .7));
    for (var k = 0; k < 5; k++) {
      final a = t * 13 + k * 1.3;
      p.linea(o, o + Offset(cos(a), sin(a) - .6) * (8 + 8 * mecha), 1.8, const Color(0xffffe080));
    }
  }
  // Fogonazo del disparo.
  if (fuego < .26) {
    final u = fuego / .26, o = Offset(66 + atras, -44);
    p.resplandor(o.dx + 30, o.dy, 120 * (1 - u * .5), Color.fromRGBO(255, 190, 80, 1 - u));
    // Llamarada en estrella: una lengua larga al frente y dos más cortas a los lados.
    for (final (a, largo, ancho) in const [(0.0, 110.0, 20.0), (-.5, 58.0, 12.0), (.5, 58.0, 12.0)]) {
      p.c.save();
      p.c.translate(o.dx, o.dy);
      p.c.rotate(a);
      p.c.drawPath(
        Path()
          ..moveTo(0, -ancho)
          ..lineTo(largo * (1 - u * .4), 0)
          ..lineTo(0, ancho)
          ..close(),
        Paint()..color = Color.fromRGBO(255, a == 0 ? 244 : 170, a == 0 ? 190 : 60, 1 - u),
      );
      p.c.restore();
    }
  }
}

/// Bala de cañón: hierro negro con brillo.
void dibujarBala(Pincel p, double r) {
  p.c.drawCircle(Offset.zero, r, Paint()..shader = Gradient.radial(Offset(-r * .35, -r * .4), r * 1.4, const [Color(0xff8a8a94), Color(0xff2a2a30), Color(0xff050508)], const [0, .45, 1]));
}

/// Medusa: campana traslúcida y tentáculos. [carga]: 0..1 se va llenando de electricidad.
void dibujarMedusa(Pincel p, {required double t, double carga = 0, bool descarga = false}) {
  final late = .5 + .5 * sin(t * 3);
  final rosa = Color.lerp(const Color(0xffe890d8), const Color(0xffb8f4ff), max(carga, descarga ? 1 : 0))!;
  // Tentáculos.
  for (var k = 0; k < 7; k++) {
    final x0 = -26 + k * 8.6;
    final o = Path()..moveTo(x0, -54);
    for (var y = -54.0; y < 6; y += 6) {
      o.lineTo(x0 + sin(y / 10 + t * 4 + k) * (4 + (y + 54) * .12), y);
    }
    p.c.drawPath(o, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = k.isEven ? 2.6 : 1.6
      ..strokeCap = StrokeCap.round
      ..color = rosa.withValues(alpha: .75));
  }
  // Brazos orales, más gruesos.
  for (var k = 0; k < 2; k++) {
    final o = Path()..moveTo(-6 + k * 12, -54);
    for (var y = -54.0; y < -12; y += 5) {
      o.lineTo(-6 + k * 12 + sin(y / 8 + t * 3 + k * 2) * 6, y);
    }
    p.c.drawPath(o, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..color = rosa.withValues(alpha: .55));
  }
  // Campana: se contrae al nadar.
  final w = 66 + late * 8, h = 48 - late * 6;
  final campana = Rect.fromCenter(center: const Offset(0, -56), width: w, height: h * 2);
  final forma = Path()
    ..addArc(campana, pi, pi)
    ..quadraticBezierTo(w * .25, -50, 0, -54)
    ..quadraticBezierTo(-w * .25, -50, -w / 2, -56)
    ..close();
  p.c.drawPath(forma, Paint()..shader = Gradient.radial(Offset(-w * .15, -56 - h * .6), w * .8, [const Color(0xeeffffff), rosa.withValues(alpha: .8), rosa.withValues(alpha: .35)], const [0, .4, 1]));
  p.c.drawPath(forma, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = rosa);
  // Dibujito interno (las gónadas).
  for (var k = 0; k < 4; k++) {
    p.c.drawCircle(Offset(-15 + k * 10.0, -66), 4.5, Paint()..color = rosa.withValues(alpha: .9));
  }
  if (carga > 0 || descarga) {
    p.resplandor(0, -60, 60 + 40 * (descarga ? 1 : carga), Color.fromRGBO(160, 240, 255, descarga ? .9 : .5 * carga));
  }
}

/// Pez tropical atrapado en los anillos de plástico. [libre] = ya se soltó y sonríe.
void dibujarPezAtrapado(Pincel p, {required double t, bool libre = false, int especie = 0}) {
  final cuerpo = const [0xf8c828, 0x3a8ae0, 0xf07a30, 0xe85a9a, 0x38c0a0, 0xa070e0][especie % 6];
  final raya = const [0x1a2a6a, 0xf8e040, 0xffffff, 0xf8e040, 0x1a2a6a, 0xf8d040][especie % 6];
  final cola = sin(t * (libre ? 14 : 22)) * (libre ? .25 : .12);
  // El plástico de un paquete de latas: seis aros unidos, blandos y transparentes.
  void aro(Rect r, {double desde = 0, double barrido = 2 * pi, double g = 5}) {
    for (final (ancho, k) in [(g + 3, const Color(0x8a2c5468)), (g, const Color(0xeadff4fa))]) {
      p.c.drawArc(r, desde, barrido, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ancho
        ..strokeCap = StrokeCap.round
        ..color = k);
    }
    p.c.drawArc(r.deflate(g * .2), desde + barrido * .1, barrido * .3, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xffffffff));
  }

  // Dos aros le aprietan el cuerpo y la cola; los otros cuatro cuelgan, con una lata todavía puesta.
  const fajas = [Rect.fromLTRB(-10, -31, 8, 31), Rect.fromLTRB(-33, -19, -21, 19)];
  final mece = sin(t * 2.2) * .12;
  if (!libre) {
    for (final f in fajas) {
      aro(f);
    }
    p.c.save();
    p.c.translate(-12, 30);
    p.c.rotate(mece);
    // Lata aplastada, colgando del último aro.
    p.c.save();
    p.c.translate(13, 52);
    p.c.rotate(.3);
    p.caja(-10, -4, 20, 30, 0xd83a30, a: 1.3, z: .6, rad: 3);
    p.caja(-10, 6, 20, 7, 0xf4f4f4);
    p.caja(-10, -7, 20, 5, 0xc8ccd4, vert: true, rad: 2);
    p.caja(-10, 25, 20, 4, 0xc8ccd4, vert: true, rad: 2);
    p.linea(const Offset(-6, 0), const Offset(4, 22), 1.6, const Color(0x66000000));
    p.c.restore();
    for (final (ax, ay) in const [(-13.0, 14.0), (13.0, 14.0), (-13.0, 40.0), (13.0, 40.0)]) {
      aro(Rect.fromCircle(center: Offset(ax, ay), radius: 12.5));
    }
    // Las uniones entre aro y aro.
    for (final o in const [Offset(0, 14), Offset(0, 40), Offset(-13, 27), Offset(13, 27), Offset(-11, 0), Offset(10, 0)]) {
      p.c.drawCircle(o, 3.4, Paint()..color = const Color(0xeadff4fa));
    }
    p.c.restore();
  }
  // Cola.
  p.c.save();
  p.c.translate(-28, 0);
  p.c.rotate(cola);
  p.poli(const [Offset(0, 0), Offset(-24, -20), Offset(-18, 0), Offset(-24, 20)], cuerpo, a: 1.2, z: .7);
  p.c.restore();
  // Aletas.
  p.poli(const [Offset(-14, -20), Offset(4, -40), Offset(16, -20)], raya);
  p.poli(const [Offset(-10, 18), Offset(4, 34), Offset(12, 18)], raya);
  p.bola(0, 0, 34, 24, cuerpo);
  for (final x in [-8.0, 8.0]) {
    p.c.drawPath(
      Path()
        ..moveTo(x - 3, -22)
        ..quadraticBezierTo(x + 5, 0, x - 3, 22),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = p.tono(raya),
    );
  }
  // Ojo y boca.
  p.c.drawCircle(const Offset(18, -6), 7, Paint()..color = const Color(0xffffffff));
  p.c.drawCircle(const Offset(20, -6), 4, Paint()..color = const Color(0xff101820));
  if (libre) {
    p.c.drawArc(const Rect.fromLTWH(20, 2, 12, 9), .1, pi - .2, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = const Color(0xff6a1a1a));
    return;
  }
  // Ceja triste y boca de susto.
  p.linea(const Offset(12, -15), const Offset(24, -12), 2.4, const Color(0xff101820));
  p.c.drawOval(const Rect.fromLTWH(26, 4, 7, 8), Paint()..color = const Color(0xff6a1a1a));
  // Por delante, la mitad de cada aro que le pasa por encima: se ve que lo tienen apretado.
  for (final f in fajas) {
    aro(f, desde: -pi / 2, barrido: pi);
    // El cuerpo se abulta a los lados del aro.
    p.c.drawArc(f.inflate(3).shift(const Offset(5, 0)), -1.0, 2.0, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x33000000));
  }
}

/// Serena la Sirena, nadando de lado (mira hacia +x). Base en y = 0, de -125 a 125 de largo.
/// Pelo de llamas verdes, ojos que brillan, bata carmesí con ribetes dorados y mangas anchas,
/// y cola roja brillante con la aleta naranja. Con [furia] la cola se pone morada y las llamas arden más.
void dibujarSirena(Pincel p, {required double t, double boca = 0, double golpe = 0, bool furia = false, bool mareada = false, bool canta = false}) {
  final c = p.c;
  final cola = furia ? 0x9a1658 : 0xd8262c, escama = furia ? 0xff6a2a : 0xff9a38;
  const piel = 0xf6d8c0, bata = 0xb01c2c, bataOsc = 0x7a1420, oro = 0xf2c440;
  final llama1 = furia ? 0xc8ff40 : 0x48e038, llama2 = furia ? 0xf4ff90 : 0xb4ff50;
  // La cola ondula.
  Offset eje(double u) => Offset(20 - u * 140, -52 + sin(u * 3.2 - t * 5) * 14 * u);
  final bordes = <Offset>[], abajo = <Offset>[];
  for (var u = 0.0; u <= 1.001; u += .1) {
    final o = eje(u), g = 22 * (1 - u * .72);
    bordes.add(o + Offset(0, -g));
    abajo.add(o + Offset(0, g * .9));
  }
  final forma = Path()..addPolygon([...bordes, ...abajo.reversed], true);
  c.drawPath(forma, Paint()..shader = Gradient.linear(const Offset(0, -80), const Offset(0, -20), [p.tono(cola, 1.3), p.tono(cola, .62)]));
  c.save();
  c.clipPath(forma);
  for (var u = .05; u < 1; u += .07) {
    for (var v = -1.0; v <= 1; v += .5) {
      final o = eje(u) + Offset(0, v * 16 * (1 - u * .7));
      c.drawArc(Rect.fromCenter(center: o, width: 12, height: 10), -pi / 2, pi, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = p.tono(0xffb878, .95).withValues(alpha: .6));
    }
  }
  // Brillitos de la cola, que titilan.
  for (var k = 0; k < 14; k++) {
    final u = .06 + k * .066, o = eje(u) + Offset(0, ((k * 7) % 5 - 2) * 6.5 * (1 - u * .7));
    final b = .35 + .65 * sin(t * 5 + k * 1.9).abs();
    c.drawCircle(o, 1.7, Paint()..color = Color.fromRGBO(255, 244, 214, b));
  }
  c.restore();
  // Aleta de la cola, naranja y con sus rayos.
  final fin = eje(1), a = sin(1 * 3.2 - t * 5) * .4;
  c.save();
  c.translate(fin.dx, fin.dy);
  c.rotate(a);
  p.camino(
    Path()
      ..moveTo(4, 0)
      ..quadraticBezierTo(-20, -30, -44, -40)
      ..quadraticBezierTo(-30, -8, -36, 0)
      ..quadraticBezierTo(-30, 8, -44, 40)
      ..quadraticBezierTo(-20, 30, 4, 0)
      ..close(),
    escama,
  );
  for (final y in [-28.0, -14.0, 14.0, 28.0]) {
    c.drawLine(const Offset(-2, 0), Offset(-34, y), Paint()
      ..strokeWidth = 1.4
      ..color = const Color(0x66a83a10));
  }
  c.restore();
  // Pelo de llamas verdes: flota hacia atrás y hacia arriba, con su resplandor.
  p.resplandor(70, -128, furia ? 84 : 66, Color(0x44000000 | llama1));
  for (var k = 0; k < 6; k++) {
    final o = Path()..moveTo(96, -112 + k * 2);
    for (var u = 0.1; u <= 1.001; u += .1) {
      o.lineTo(96 - u * (124 - k * 10), -112 + k * 4 - u * (40 - k * 7) + sin(u * 5 - t * 6 + k * 1.3) * (9 + k) * u);
    }
    c.drawPath(o, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20.0 - k * 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Color.lerp(Color(0xff000000 | llama1), Color(0xff000000 | llama2), k / 5)!);
  }
  // Manga ancha y brazo de atrás.
  final s = sin(t * 3) * 6;
  p.poli([const Offset(66, -80), Offset(34, -56 + s), Offset(26, -42 + s), Offset(40, -16 + s * .5), const Offset(60, -44)], bataOsc);
  p.rama(Offset(40, -52 + s * .8), Offset(28, -46 + s), 5, 4.5, 0xe4c0a4);
  // Torso, recostado.
  p.camino(
    Path()
      ..moveTo(8, -72)
      ..quadraticBezierTo(50, -96, 88, -86)
      ..quadraticBezierTo(92, -62, 70, -56)
      ..quadraticBezierTo(40, -46, 10, -36)
      ..close(),
    piel,
  );
  // Cintura de aletas: une el torso con la cola.
  for (var k = 0; k < 4; k++) {
    p.poli([Offset(4 + k * 7, -76 + k * 9), Offset(-14 + k * 7, -70 + k * 9), Offset(6 + k * 7, -64 + k * 9)], escama, a: 1.3, z: .7);
  }
  // Top dorado.
  for (final x in [56.0, 74.0]) {
    p.bola(x, -70, 9, 8, oro);
  }
  // La bata sobre los hombros, con su ribete dorado.
  final cuello = Path()
    ..moveTo(36, -88)
    ..quadraticBezierTo(64, -102, 90, -88)
    ..lineTo(86, -78)
    ..quadraticBezierTo(64, -88, 42, -78)
    ..close();
  p.camino(cuello, bata, vert: true);
  c.drawPath(
    Path()
      ..moveTo(42, -78)
      ..quadraticBezierTo(64, -88, 86, -78),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = p.tono(oro, 1.1),
  );
  // Cabeza.
  p.bola(98, -98, 24, 23, piel);
  // Llamas de arriba: tres lenguas que bailan.
  for (var k = 0; k < 3; k++) {
    final x = 82.0 + k * 13, h = 26 + 8 * sin(t * 7 + k * 2.1) + (furia ? 10 : 0), m = sin(t * 5 + k) * 5;
    c.drawPath(
      Path()
        ..moveTo(x - 10, -110)
        ..quadraticBezierTo(x - 12 + m, -122 - h * .5, x - 2 + m * 1.6, -118 - h)
        ..quadraticBezierTo(x + 4 + m, -122 - h * .4, x + 10, -108)
        ..close(),
      Paint()..color = Color(0xff000000 | (k == 1 ? llama2 : llama1)),
    );
  }
  p.camino(
    Path()
      ..moveTo(74, -104)
      ..quadraticBezierTo(84, -128, 108, -122)
      ..quadraticBezierTo(122, -116, 116, -108)
      ..quadraticBezierTo(98, -116, 86, -100)
      ..close(),
    llama1,
  );
  // Ojo que brilla (o en espiral si está mareada).
  if (mareada) {
    final o = Path();
    for (var u = 0.0; u < 4 * pi; u += .3) {
      final r = u * .5;
      u == 0 ? o.moveTo(108 + cos(u + t * 6) * r, -100 + sin(u + t * 6) * r) : o.lineTo(108 + cos(u + t * 6) * r, -100 + sin(u + t * 6) * r);
    }
    c.drawPath(o, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = const Color(0xff203018));
  } else {
    p.resplandor(109, -100, 15, Color(furia ? 0x88ff4030 : 0x8870ff40));
    c.drawOval(const Rect.fromLTWH(102, -106, 13, 11), Paint()..color = const Color(0xfff4ffe8));
    c.drawCircle(const Offset(110, -100), 4.3, Paint()..color = Color(furia ? 0xffe02a20 : 0xff58f030));
    c.drawCircle(const Offset(111, -101), 1.5, Paint()..color = const Color(0xff0c2008));
    p.linea(const Offset(98, -112), const Offset(116, -106), 3.2, p.tono(0x1c3a14));
  }
  // Boca roja: se abre para cantar o gritar.
  final ab = max(boca, canta ? .5 : 0.0);
  c.drawOval(Rect.fromCenter(center: const Offset(114, -86), width: 10 + 4 * ab, height: 3 + 12 * ab), Paint()..color = const Color(0xff9a1424));
  // Brazo de adelante, estirado, con su manga ancha de ribete dorado.
  final w = sin(t * 2.4) * 8;
  final manga = [const Offset(70, -80), Offset(106, -70 + w * .8), Offset(110, -56 + w), Offset(92, -22 + w * .5), const Offset(74, -40)];
  p.poli(manga, bata);
  c.drawPath(
    Path()..addPolygon([manga[1], manga[2], manga[3], manga[4]], false),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..color = p.tono(oro, 1.1),
  );
  p.rama(Offset(104, -64 + w * .9), Offset(120, -62 + w), 5.5, 5, piel);
  p.bola(122, -62 + w, 6, 6, piel);
  // Llamita verde sobre la mano.
  final f = sin(t * 9) * 2.5;
  p.resplandor(126, -80 + w, 20, Color(0x66000000 | llama1));
  for (final (g, col) in [(1.0, llama1), (.55, llama2)]) {
    c.drawPath(
      Path()
        ..moveTo(126 - 6 * g, -70 + w)
        ..quadraticBezierTo(126 - 8 * g + f, -80 + w, 127 + f, -74 - 18 * g + w)
        ..quadraticBezierTo(126 + 8 * g, -80 + w, 126 + 6 * g, -70 + w)
        ..quadraticBezierTo(126, -66 + w, 126 - 6 * g, -70 + w)
        ..close(),
      Paint()..color = Color(0xff000000 | col),
    );
  }
  if (golpe > 0) p.resplandor(40, -70, 120, const Color(0xaafff6d0));
}

/// Nota del canto de la sirena.
void dibujarNota(Pincel p, double t) {
  final k = Color.lerp(const Color(0xffff70c0), const Color(0xffc080ff), .5 + .5 * sin(t * 6))!;
  p.resplandor(0, 0, 30, k.withValues(alpha: .6));
  p.c.save();
  p.c.rotate(-.3);
  p.c.drawOval(const Rect.fromLTWH(-10, 0, 16, 11), Paint()..color = k);
  p.c.restore();
  p.linea(const Offset(5, 2), const Offset(5, -22), 3, k);
  p.c.drawPath(
    Path()
      ..moveTo(5, -22)
      ..quadraticBezierTo(16, -16, 14, -6),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..color = k,
  );
}

/// Grupito de corales para el primer plano del fondo del mar (cada semilla, uno distinto).
void dibujarCoralito(Pincel p, int semilla) {
  const colores = [0xf07a5a, 0xf0a040, 0xe868a8, 0xa070d8, 0xf8d050, 0x58c8b8];
  _rocas(p, -90, 90, 30 + semilla % 3 * 14.0, col: 0x4e5c5e, espuma: false);
  for (var k = 0; k < 4; k++) {
    final x = -60 + k * 40 + p.r.nextDouble() * 14, col = colores[(semilla + k * 2) % colores.length];
    switch ((semilla + k) % 4) {
      case 0:
        _coralRamas(p, Offset(x, -10), 26 + p.r.nextDouble() * 12, -pi / 2 + (p.r.nextDouble() - .5) * .4, col, 3);
      case 1:
        _coralCerebro(p, x, 18 + p.r.nextDouble() * 8, col);
      case 2:
        _algas(p, x, 80 + p.r.nextDouble() * 60, 0x3aa060);
      default:
        _tubos(p, x - 20, col);
    }
  }
}
