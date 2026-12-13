import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_lago.dart' show dibujarLetreroMaracaibo;

/// Lugares de Maracaibo para el paseo a pie del mundo 7, antes de subirse a la moto de agua.
/// Colores vivos y alegres, de cuento, para niños. Suelo en y = 0, hacia arriba negativo.

/// Gente que pasea: (x, color de la camisa, color del pantalón, alto, mira a la derecha).
void _paseante(Pincel p, double x, int camisa, int pantalon, {double alto = 1, bool der = true, bool nino = false, int piel = 0xb07850}) {
  final c = p.c, s = alto * (nino ? .68 : 1);
  c.save();
  c.translate(x, 0);
  c.scale(der ? s : -s, s);
  // Piernas dando un paso.
  p.poli(const [Offset(-9, -62), Offset(1, -62), Offset(6, 0), Offset(-3, 0)], pantalon, vert: true);
  p.poli(const [Offset(-2, -62), Offset(8, -62), Offset(-6, 0), Offset(-15, 0)], pantalon, vert: true, a: .9, z: .6);
  p.caja(3, -5, 14, 6, 0x2a2420, rad: 3);
  p.caja(-18, -5, 14, 6, 0x2a2420, rad: 3);
  // Cuerpo y brazos.
  p.caja(-13, -112, 26, 54, camisa, rad: 9);
  p.rama(const Offset(8, -104), const Offset(16, -70), 4.5, 4, camisa);
  p.rama(const Offset(-8, -104), const Offset(-15, -72), 4.5, 4, camisa);
  p.bola(16, -68, 5, 5, piel);
  // Cabeza con pelo.
  p.bola(0, -128, 13, 14, piel);
  c.drawArc(const Rect.fromLTWH(-14, -145, 28, 26), pi, pi, true, Paint()..color = p.tono(0x2a1c14));
  c.restore();
}

/// Farol de la plaza: poste verde oscuro con cinco globos blancos.
void _farol(Pincel p, double x, [double h = 230]) {
  p.caja(x - 7, -h, 14, h, 0x1f4a3a, a: 1.4, z: .6, rad: 4);
  p.caja(x - 16, -20, 32, 20, 0x1f4a3a, rad: 4);
  for (final (dx, dy) in const [(0.0, 0.0), (-34.0, 22.0), (34.0, 22.0), (-20.0, 40.0), (20.0, 40.0)]) {
    p.linea(Offset(x, -h + 30), Offset(x + dx, -h + 6 + dy), 3, p.tono(0x1f4a3a));
    p.bola(x + dx, -h - 4 + dy, 11, 13, 0xfdf8e8);
  }
}

/// Matero redondo con arbusto recortado.
void _matero(Pincel p, double x, double rad, {bool flores = true}) {
  p.caja(x - rad, -28, rad * 2, 28, 0xe8dcc0, vert: true, rad: 4);
  p.arbusto(x, -26, rad * .9, flores: flores);
}

// ------------------------------------------------------------------ El letrero

/// El letrero de MARACAIBO a la orilla de la avenida, con palmeras y flores.
void letreroMaracaiboPaseo(Pincel p) {
  final c = p.c;
  // Base de concreto con franja amarilla, como la del malecón.
  p.caja(40, -46, 1620, 46, 0x9a9ca4, vert: true, a: 1.3, z: .8);
  p.caja(40, -46, 1620, 14, 0xf2c418, vert: true);
  // Pedestal blanco donde se paran las letras.
  p.caja(250, -92, 1260, 46, 0xf4f2ec, vert: true, a: 1.1, z: .8);
  p.palma(110, 400, 1);
  p.palma(1600, 440, 1.05);
  c.save();
  c.translate(850, -92);
  c.scale(.92);
  dibujarLetreroMaracaibo(c);
  c.restore();
  // Flores delante del pedestal.
  for (var x = 280.0; x < 1500; x += 120) {
    p.arbusto(x, -44, 24, flores: true);
  }
}

// ------------------------------------------------------------------ Las casitas de colores

/// Paleta viva de fachadas: (pared, moldura, puerta). Nada de tonos apagados.
const _fachadas = [
  (0xf2c014, 0x1e6fd0, 0x7a4a22), // amarilla con azul
  (0xe0322c, 0xffd23a, 0x6a3a1c), // roja con amarillo
  (0x1e8fe0, 0xffffff, 0x8a5a2a), // azul con blanco
  (0x2fb84a, 0xffe14a, 0x7a4a22), // verde con amarillo
  (0xff8a1e, 0x2a5ac8, 0x6a3a1c), // naranja con azul
  (0x18b8b0, 0xff7a24, 0x8a5a2a), // turquesa con naranja
  (0x7a4ad8, 0xffd23a, 0x6a3a1c), // morada con amarillo
  (0xffd84a, 0xe0322c, 0x7a4a22), // amarillo claro con rojo
];

/// Una casa colonial de la calle Carabobo: fachada alta, puerta de madera con tableros,
/// ventanas con rejas y un pretil con molduras arriba.
void _casaColonial(Pincel p, double x, double w, double h, int v) {
  final (pared, moldura, puerta) = _fachadas[v % _fachadas.length];
  final c = p.c;
  // Pared y zócalo.
  p.muro(x, -h, w, h, pared, a: 1.12, z: .86);
  p.caja(x, -34, w, 34, moldura, vert: true, a: 1.1, z: .7);
  // Pilastras en las esquinas.
  p.caja(x, -h, 16, h, moldura, a: 1.25, z: .75);
  p.caja(x + w - 16, -h, 16, h, moldura, a: 1.25, z: .75);
  // Pretil: cornisa, friso y remate.
  p.cornisa(x - 8, -h - 6, w + 16, moldura, 12);
  p.caja(x + 6, -h - 42, w - 12, 36, pared, vert: true, a: 1.2, z: .9);
  p.cornisa(x - 4, -h - 50, w + 8, moldura, 10);
  for (var k = 0; k < 3; k++) {
    final cx = x + w * (.25 + k * .25);
    p.poli([Offset(cx - 12, -h - 50), Offset(cx, -h - 74), Offset(cx + 12, -h - 50)], moldura, vert: true);
  }
  // Puerta alta de madera con tableros y marco.
  final pw = w * .3, ph = h * .62, px = x + (v.isEven ? w * .14 : w - w * .14 - pw);
  p.caja(px - 10, -34 - ph - 10, pw + 20, ph + 10, moldura, a: 1.25, z: .8);
  p.caja(px, -34 - ph, pw, ph, puerta, vert: true, a: 1.25, z: .75);
  for (var i = 0; i < 2; i++) {
    for (var j = 0; j < 3; j++) {
      final r = Rect.fromLTWH(px + 8 + i * (pw / 2 - 4), -34 - ph + 10 + j * (ph - 20) / 3, pw / 2 - 16, (ph - 20) / 3 - 8);
      c.drawRect(r, Paint()..color = p.tono(puerta, .7));
      c.drawRect(r.deflate(4), Paint()..color = p.tono(puerta, 1.15));
    }
  }
  p.linea(Offset(px + pw / 2, -34 - ph), Offset(px + pw / 2, -34), 2.5, p.tono(puerta, .5));
  p.bola(px + pw / 2 - 8, -34 - ph * .45, 4, 4, 0xf4c84a);
  // Ventana con reja, alero y matero de flores.
  final vw = w * .3, vh = h * .4, vx = v.isEven ? x + w - w * .14 - vw : x + w * .14, vy = -34 - ph + 6;
  p.caja(vx - 12, vy - 22, vw + 24, 16, moldura, vert: true, a: 1.3, z: .8);
  p.caja(vx - 8, vy - 6, vw + 16, vh + 12, moldura, a: 1.2, z: .8);
  p.caja(vx, vy, vw, vh, 0x2a3450, vert: true, a: 1.4, z: .8);
  p.caja(vx + vw * .08, vy + 4, vw * .38, vh - 8, puerta, a: 1.2, z: .8);
  for (var k = 1; k < 7; k++) {
    p.linea(Offset(vx + k * vw / 7, vy), Offset(vx + k * vw / 7, vy + vh), 3, p.tono(0x1a1a22));
  }
  p.linea(Offset(vx, vy + vh * .35), Offset(vx + vw, vy + vh * .35), 3, p.tono(0x1a1a22));
  p.linea(Offset(vx, vy + vh * .7), Offset(vx + vw, vy + vh * .7), 3, p.tono(0x1a1a22));
  p.caja(vx - 10, vy + vh + 6, vw + 20, 12, moldura, vert: true);
  for (var k = 0; k < 4; k++) {
    p.bola(vx + 8 + k * (vw - 16) / 3, vy + vh + 2, 9, 8, k.isEven ? 0xe0322c : 0xffd23a);
  }
}

/// Una cuadra de casitas de colores, grandes, con farolas en la acera.
void casasCarabobo(Pincel p, {int v = 0}) {
  var x = 10.0;
  for (var k = 0; x < 1560; k++) {
    var w = 230.0 + (k * 53 + v * 31) % 70;
    // La última llega justo al borde: nunca queda una casa flaquita.
    if (1590 - (x + w) < 200) w = 1590 - x;
    final h = 330.0 + (k * 71 + v * 17) % 90;
    _casaColonial(p, x, w, h, k + v * 3);
    x += w;
  }
  for (var x = 120.0; x < 1600; x += 520) {
    p.caja(x - 5, -250, 10, 250, 0x2a2a30, a: 1.4, z: .6);
    p.caja(x - 5, -250, 60, 8, 0x2a2a30);
    p.bola(x + 52, -236, 14, 10, 0xfff3c0);
  }
}

// ------------------------------------------------------------------ Paseo de la Chinita

/// Estatua blanca de la Virgen de Chiquinquirá con el niño, sobre un pedestal con ángeles.
void _virgen(Pincel p, double x, double s) {
  final c = p.c;
  c.save();
  c.translate(x, 0);
  c.scale(s);
  const blanco = 0xf6f4ee, sombra = 0xd8d6d0;
  // Pedestal escalonado.
  p.caja(-150, -40, 300, 40, sombra, vert: true, a: 1.2, z: .8);
  p.caja(-118, -90, 236, 52, blanco, vert: true, a: 1.15, z: .78);
  // Ángeles y nubes alrededor de la base.
  for (final (dx, dy, r) in const [(-92.0, -112.0, 34.0), (92.0, -112.0, 34.0), (-56.0, -150.0, 30.0), (56.0, -150.0, 30.0), (0.0, -128.0, 40.0)]) {
    p.bola(dx, dy, r, r * .8, blanco);
  }
  for (final sg in const [-1.0, 1.0]) {
    c.save();
    c.translate(sg * 110, -150);
    c.scale(sg, 1);
    p.poli(const [Offset(0, 0), Offset(46, -40), Offset(62, -10), Offset(30, 10)], blanco, vert: true);
    p.bola(-6, -16, 14, 15, blanco);
    c.restore();
  }
  // Manto en forma de campana.
  p.camino(Path()
    ..moveTo(-38, -330)
    ..quadraticBezierTo(-62, -230, -80, -150)
    ..lineTo(80, -150)
    ..quadraticBezierTo(62, -230, 38, -330)
    ..close(), blanco, vert: false, a: 1.15, z: .78);
  for (var k = -2; k <= 2; k++) {
    p.linea(Offset(k * 12.0, -320), Offset(k * 26.0, -156), 2, p.tono(sombra, .9));
  }
  // El niño en brazos y la cabeza con corona dorada.
  // Velo que cae desde la cabeza sobre los hombros.
  p.camino(Path()
    ..moveTo(6, -384)
    ..quadraticBezierTo(-30, -372, -44, -318)
    ..lineTo(52, -318)
    ..quadraticBezierTo(42, -372, 6, -384)
    ..close(), sombra, a: 1.25, z: .8);
  p.bola(6, -352, 16, 19, blanco);
  // El niño en brazos.
  p.bola(-20, -296, 16, 20, blanco);
  p.bola(-20, -322, 9, 10, blanco);
  p.camino(Path()
    ..moveTo(-8, -372)
    ..lineTo(-6, -394)
    ..lineTo(0, -384)
    ..lineTo(6, -398)
    ..lineTo(12, -384)
    ..lineTo(18, -394)
    ..lineTo(20, -372)
    ..close(), 0xf2b820, vert: true, a: 1.4, z: .8);
  c.restore();
}

/// Fuente con chorros de agua y estanque azul.
void _fuente(Pincel p, double x, double w, int chorros) {
  final c = p.c;
  p.caja(x, -26, w, 26, 0xe8e2d4, vert: true, a: 1.2, z: .8);
  c.drawRect(Rect.fromLTWH(x + 8, -22, w - 16, 10), Paint()..color = p.tono(0x2ac0e8, 1.1));
  for (var k = 0; k < chorros; k++) {
    final cx = x + w * (k + .5) / chorros, h = 90.0 + (k * 37 % 3) * 40 + (k == chorros ~/ 2 ? 60 : 0);
    final chorro = Path()
      ..moveTo(cx - 6, -24)
      ..quadraticBezierTo(cx - 2, -h * .6, cx, -h)
      ..quadraticBezierTo(cx + 2, -h * .6, cx + 6, -24)
      ..close();
    c.drawPath(chorro, Paint()..shader = Gradient.linear(Offset(cx, -h), Offset(cx, -20), [const Color(0xffffffff), const Color(0xcc9ee8ff), const Color(0x669ee8ff)], [0, .5, 1]));
    for (var g = 0; g < 7; g++) {
      final a = -pi / 2 + (g - 3) * .45;
      c.drawCircle(Offset(cx + cos(a) * 18, -h + 10 + (sin(a) + 1) * 14), 3, Paint()..color = const Color(0xbbe8f8ff));
    }
  }
}

/// La arcada blanca del paseo: arcos con columnas ocre, balaustrada y dos pabellones con estatuas.
void _arcada(Pincel p, double x0, double x1, double h) {
  const blanco = 0xf8f4ea, ocre = 0xd8a858;
  p.caja(x0, -h, x1 - x0, h, blanco, vert: true, a: 1.1, z: .85);
  final n = ((x1 - x0) / 120).floor(), paso = (x1 - x0) / n;
  for (var k = 0; k < n; k++) {
    final ax = x0 + k * paso;
    p.camino(p.arco(ax + 22, -h + 46, paso - 44, h - 46), 0x8a7a68, vert: true, a: 1.3, z: .7);
    p.caja(ax + 8, -h + 50, 16, h - 50, ocre, a: 1.3, z: .7);
    p.bola(ax + paso / 2, -h + 30, 12, 12, 0xe6c47a);
  }
  p.caja(x1 - 24, -h + 50, 16, h - 50, ocre, a: 1.3, z: .7);
  // Balaustrada.
  p.cornisa(x0 - 6, -h - 8, x1 - x0 + 12, blanco, 10);
  for (var x = x0 + 6; x < x1 - 6; x += 16) {
    p.caja(x, -h - 34, 8, 26, blanco, a: 1.3, z: .7, rad: 3);
  }
  p.cornisa(x0 - 6, -h - 42, x1 - x0 + 12, blanco, 8);
}

void _pabellon(Pincel p, double x, double h) {
  const crema = 0xf2dcae, blanco = 0xf8f4ea;
  p.muro(x - 70, -h, 140, h, crema);
  p.caja(x - 70, -h, 18, h, blanco, a: 1.3, z: .75);
  p.caja(x + 52, -h, 18, h, blanco, a: 1.3, z: .75);
  p.camino(p.arco(x - 36, -h + 70, 72, h - 70), 0x8a7a68, vert: true, a: 1.3, z: .7);
  p.c.drawCircle(Offset(x, -h + 40), 18, Paint()..color = p.tono(blanco));
  p.c.drawCircle(Offset(x, -h + 40), 12, Paint()..color = p.tono(0xd8a858));
  p.cornisa(x - 82, -h - 10, 164, blanco, 14);
  p.caja(x - 60, -h - 60, 120, 50, crema, vert: true);
  p.cornisa(x - 70, -h - 70, 140, blanco, 10);
  // Estatua de un santo encima.
  p.caja(x - 22, -h - 100, 44, 30, blanco);
  p.camino(Path()
    ..moveTo(x - 16, -h - 100)
    ..lineTo(x - 24, -h - 180)
    ..quadraticBezierTo(x, -h - 200, x + 24, -h - 180)
    ..lineTo(x + 16, -h - 100)
    ..close(), blanco, a: 1.2, z: .75);
  p.bola(x, -h - 196, 13, 15, blanco);
  p.rama(Offset(x + 14, -h - 170), Offset(x + 40, -h - 208), 5, 4, blanco);
}

/// La iglesia azul con su aguja, al fondo a la izquierda.
void _iglesiaAzul(Pincel p, double x) {
  const azul = 0x2a6ad8, blanco = 0xf8f4ea;
  p.muro(x, -330, 220, 330, azul);
  p.cornisa(x - 6, -336, 232, blanco, 10);
  p.poli([Offset(x + 10, -336), Offset(x + 110, -560), Offset(x + 210, -336)], azul, a: 1.3, z: .6);
  p.linea(Offset(x + 110, -560), Offset(x + 110, -610), 4, p.tono(blanco));
  p.cruz(x + 110, -600, 30);
  for (var k = 0; k < 3; k++) {
    p.ventana(x + 30 + k * 62, -270, 36, 110, ar: true, col: blanco, vid: 0x9ad8ff);
  }
  p.camino(p.arco(x + 80, -120, 60, 120), 0x5a3a20, vert: true);
}

/// El paseo de la Basílica: iglesia azul, arcada blanca con pabellones, la Virgen en el centro,
/// fuentes, faroles, arbustos y gente paseando.
void plazaChinita(Pincel p) {
  _iglesiaAzul(p, 40);
  _arcada(p, 180, 1540, 210);
  _pabellon(p, 260, 290);
  _pabellon(p, 1460, 290);
  for (final x in const [330.0, 1390.0]) {
    p.copa(x, -170, 90, 80, 0x3f9a3a, 300);
    p.caja(x - 8, -100, 16, 100, 0x6a4a30);
  }
  _fuente(p, 200, 300, 5);
  _fuente(p, 1220, 300, 5);
  _virgen(p, 850, 1.25);
  for (final x in const [120.0, 560.0, 1140.0, 1600.0]) {
    _farol(p, x);
  }
  for (final x in const [460.0, 640.0, 1060.0, 1250.0]) {
    _matero(p, x, 34);
  }
  _paseante(p, 520, 0xe0322c, 0x2a3a6a);
  _paseante(p, 556, 0xffd23a, 0x2a3a6a, nino: true);
  _paseante(p, 700, 0x1e8fe0, 0x3a2a1a, der: false);
  _paseante(p, 1010, 0x2fb84a, 0x2a2a30, piel: 0x8a5a3a);
  _paseante(p, 1300, 0xff8a1e, 0x2a3a6a, der: false, piel: 0xd8a070);
  _paseante(p, 1330, 0x18b8b0, 0x2a2a30, der: false, nino: true, piel: 0xd8a070);
}

// ------------------------------------------------------------------ San Sebastián

/// El monumento a San Sebastián: un árbol blanco de tronco y ramas peladas con el santo atado,
/// sobre un jardín redondo con reja negra y adornos dorados.
void sanSebastian(Pincel p) {
  final c = p.c;
  const blanco = 0xf6f4ee;
  // Reja negra con alas doradas y el seto.
  p.caja(20, -70, 660, 70, 0x1a1c22, vert: true, a: 1.4, z: .8);
  for (var x = 60.0; x < 660; x += 120) {
    for (final sg in const [-1.0, 1.0]) {
      c.save();
      c.translate(x, -36);
      c.scale(sg, 1);
      p.poli(const [Offset(2, 0), Offset(34, -14), Offset(28, -4), Offset(40, -2), Offset(24, 6)], 0xd8a020, a: 1.5, z: .7);
      c.restore();
    }
  }
  for (var x = 50.0; x < 660; x += 44) {
    p.arbusto(x, -66, 34);
  }
  // Tronco y ramas.
  p.rama(const Offset(330, -90), const Offset(310, -330), 34, 24, blanco);
  p.rama(const Offset(310, -330), const Offset(270, -470), 22, 14, blanco);
  p.rama(const Offset(306, -350), const Offset(400, -460), 16, 10, blanco);
  p.rama(const Offset(270, -470), const Offset(220, -500), 10, 6, blanco);
  p.rama(const Offset(270, -470), const Offset(300, -540), 10, 6, blanco);
  p.rama(const Offset(400, -460), const Offset(450, -470), 9, 5, blanco);
  p.rama(const Offset(400, -460), const Offset(420, -520), 9, 5, blanco);
  p.rama(const Offset(318, -250), const Offset(410, -280), 12, 7, blanco);
  p.rama(const Offset(410, -280), const Offset(470, -260), 8, 5, blanco);
  p.rama(const Offset(296, -230), const Offset(230, -290), 12, 7, blanco);
  // El santo, atado al tronco, con las flechas.
  p.camino(Path()
    ..moveTo(300, -110)
    ..lineTo(286, -200)
    ..quadraticBezierTo(296, -290, 330, -300)
    ..quadraticBezierTo(352, -280, 350, -200)
    ..lineTo(342, -110)
    ..close(), blanco, a: 1.25, z: .72);
  p.bola(330, -320, 18, 21, blanco);
  p.rama(const Offset(344, -290), const Offset(364, -350), 7, 6, blanco);
  p.rama(const Offset(306, -280), const Offset(286, -342), 7, 6, blanco);
  p.camino(Path()
    ..moveTo(296, -200)
    ..quadraticBezierTo(320, -186, 348, -196)
    ..lineTo(346, -176)
    ..quadraticBezierTo(320, -168, 298, -180)
    ..close(), 0xe8e4dc, vert: true);
  for (final (a, b) in const [((300.0, -240.0), (250.0, -250.0)), ((340.0, -230.0), (392.0, -220.0)), ((320.0, -170.0), (372.0, -150.0))]) {
    p.linea(Offset(a.$1, a.$2), Offset(b.$1, b.$2), 3, p.tono(0xc89a40));
    p.poli([Offset(b.$1, b.$2 - 5), Offset(b.$1 + (b.$1 > a.$1 ? 10 : -10), b.$2), Offset(b.$1, b.$2 + 5)], 0xc89a40);
  }
  _farol(p, 640, 210);
  _paseante(p, 110, 0x1e8fe0, 0x2a2a30);
  _paseante(p, 150, 0xffd23a, 0x3a2a1a, nino: true);
}
