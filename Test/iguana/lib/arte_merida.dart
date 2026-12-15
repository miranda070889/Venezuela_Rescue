// Mundo 10: la Sierra Nevada de Mérida. El cóndor, el Pico Espejo y su teleférico, el páramo,
// Mucuchíes y la Laguna Negra. Todo se dibuja con el piso en y = 0 y mirando a la derecha.
import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

// --- El cóndor -------------------------------------------------------------------------------------

/// El gran cóndor andino: negro, con la franja blanca en las alas, el collar blanco, la cabeza
/// calva gris rosada, el ojo rojo y el pico ganchudo. Mira a la derecha; [ala] de -1 (abajo) a 1
/// (arriba). Mide unos 420 de punta a punta con las alas abiertas.
void dibujarCondor(Pincel p, {required double ala, bool picada = false, double golpe = 0}) {
  const negro = 0x1c1c22, gris = 0x3a3a44, blanco = 0xeceae4, cabeza = 0xb88a80, pico = 0xe8c860;
  final c = p.c;

  // Un ala: [lejos] es la de atrás (más oscura y algo más corta).
  void unAla(bool lejos) {
    final s = lejos ? .86 : 1.0, sube = ala * (lejos ? .8 : 1);
    final hombro = Offset(lejos ? 14 : -6, lejos ? -14 : -6);
    final codo = hombro + Offset(-46 * s, -70 * s * (.35 + sube * .65));
    final punta = codo + Offset(-150 * s, (-60 * sube - 6) * s);
    c.save();
    if (lejos) c.translate(0, -4);
    // Plumas primarias: dedos separados en la punta, como el cóndor de verdad.
    for (var k = 0; k < 7; k++) {
      final u = k / 6;
      final base = Offset.lerp(codo, punta, .45 + u * .5)!;
      final dir = Offset(-cos(.35 + u * .7 - sube * .3), -sin(-.25 + u * .9 - sube * .5)) * (60 + u * 30) * s;
      p.rama(base, base + dir, 9 * s, 3 * s, lejos ? 0x101014 : negro);
    }
    // Cobertoras negras.
    p.poli([hombro + const Offset(10, 6), codo, punta + Offset(30 * s, 10 * s), Offset.lerp(codo, punta, .5)! + Offset(10, 44 * s), hombro + const Offset(18, 22)],
        lejos ? 0x121216 : negro, a: 1.5, z: .7);
    if (!lejos) {
      // La gran franja blanca de las secundarias, con sus plumas marcadas.
      final a = Offset.lerp(hombro, codo, .3)! + const Offset(4, 8), b = Offset.lerp(codo, punta, .55)!;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(codo.dx + 4, codo.dy + 6)
        ..lineTo(b.dx, b.dy + 6)
        ..lineTo(b.dx + 18, b.dy + 42 * s)
        ..quadraticBezierTo(codo.dx - 10, codo.dy + 74 * s, a.dx + 4, a.dy + 30);
      c.drawPath(path, Paint()..color = p.tono(blanco, .95));
      for (var k = 0; k < 6; k++) {
        final o = Offset.lerp(Offset(a.dx + 4, a.dy + 30), Offset(b.dx + 18, b.dy + 42 * s), k / 5)!;
        c.drawArc(Rect.fromCenter(center: o + const Offset(0, -6), width: 26, height: 18), .2, 2.4, false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..color = p.tono(0x9a9a9a));
      }
    }
    c.restore();
  }

  c.save();
  if (picada) c.rotate(.55);
  unAla(true);
  // Cola en abanico.
  p.poli(const [Offset(-40, 4), Offset(-112, 2), Offset(-118, 18), Offset(-108, 30), Offset(-40, 22)], negro, a: 1.3, z: .6);
  for (var k = 0; k < 4; k++) {
    p.linea(Offset(-46, 10.0 + k * 4), Offset(-112, 6.0 + k * 7), 1.2, p.tono(gris));
  }
  // Cuerpo.
  p.bola(0, 8, 56, 28, negro);
  p.bola(-6, 2, 40, 16, gris);
  // Patas amarillentas con garras (colgando; en la picada, adelante).
  for (final dx in [-6.0, 8.0]) {
    final pie = picada ? Offset(dx + 36, 52) : Offset(dx - 8, 46);
    p.linea(Offset(dx, 26), pie, 7, p.tono(0xcfb070));
    for (final g in [-1.0, 0.0, 1.0]) {
      p.linea(pie, pie + Offset(10 + g * 3, 6 + g * 4), 3, p.tono(0x3a3020));
    }
  }
  // Collar blanco esponjoso.
  for (var k = 0; k < 11; k++) {
    final a = -1.4 + k * .28;
    p.bola(48 + cos(a) * 12, -8 + sin(a) * 14, 9, 8, blanco);
  }
  // Cuello y cabeza calva (gris rosada), con la cresta oscura.
  p.poli(const [Offset(50, -14), Offset(76, -30), Offset(84, -18), Offset(58, 0)], cabeza, a: 1.2, z: .7);
  p.bola(84, -32, 19, 15, cabeza);
  p.poli(const [Offset(70, -42), Offset(82, -52), Offset(96, -48), Offset(94, -40), Offset(76, -38)], 0x5a4844, a: 1.1, z: .7);
  // Arrugas.
  for (var k = 0; k < 3; k++) {
    p.linea(Offset(72.0 + k * 5, -26), Offset(76.0 + k * 5, -18), 1.2, p.tono(0x7a5a52));
  }
  // Pico ganchudo amarillo.
  c.drawPath(
    Path()
      ..moveTo(98, -38)
      ..quadraticBezierTo(116, -40, 118, -26)
      ..quadraticBezierTo(116, -20, 112, -22)
      ..quadraticBezierTo(112, -28, 98, -26)
      ..close(),
    Paint()..color = p.tono(pico, 1.1),
  );
  p.linea(const Offset(99, -32), const Offset(110, -30), 1.2, p.tono(0x8a6a28));
  // Ojo rojo furioso, con la ceja fruncida.
  c.drawCircle(const Offset(90, -36), 4.2, Paint()..color = const Color(0xfff0e8d8));
  c.drawCircle(const Offset(91, -36), 2.8, Paint()..color = const Color(0xffd01818));
  c.drawCircle(const Offset(91.5, -36.5), 1.1, Paint()..color = const Color(0xff000000));
  p.linea(const Offset(84, -43), const Offset(97, -39), 2.6, p.tono(0x2a1c18));
  unAla(false);
  if (golpe > 0) p.resplandor(20, -10, 90, Color.fromRGBO(255, 246, 208, .6 * golpe));
  c.restore();
}

/// El nido del cóndor: ramitas sobre la roca, con un huevo blanco y un pichón gris.
void dibujarNido(Pincel p) {
  final c = p.c;
  p.poli(const [Offset(-90, 0), Offset(-70, -26), Offset(-20, -40), Offset(50, -36), Offset(96, -14), Offset(100, 0)], 0x55525a, a: 1.4, z: .6);
  for (var k = 0; k < 40; k++) {
    final a = p.r.nextDouble() * pi, l = 30 + p.r.nextDouble() * 40;
    final o = Offset(-60 + p.r.nextDouble() * 120, -48 + p.r.nextDouble() * 18);
    p.linea(o, o + Offset(cos(a) * l, sin(a) * 6 - 3), 3, p.tono(0x6a4a2a, .7 + p.r.nextDouble() * .6));
  }
  p.bola(-10, -58, 16, 20, 0xf4f0e4);
  // El pichón: pelusa gris.
  p.bola(26, -62, 20, 18, 0x8a8890);
  p.bola(40, -78, 11, 10, 0x9a9098);
  p.poli(const [Offset(48, -82), Offset(58, -78), Offset(48, -74)], 0x40383a);
  c.drawCircle(const Offset(43, -81), 2, Paint()..color = const Color(0xff101010));
}

// --- El Pico Espejo ----------------------------------------------------------------------------------

/// La Virgen de las Nieves sobre su roca oscura, mirando al valle: una figura esbelta y
/// abstracta de manto blanco, sin rostro ni manos, que apenas insinúa la cabeza y el velo.
void dibujarVirgen(Pincel p) {
  final c = p.c;
  p.poli(const [Offset(-90, 0), Offset(-80, -70), Offset(-40, -120), Offset(30, -128), Offset(80, -80), Offset(96, 0)], 0x3a3634, a: 1.4, z: .55);
  for (var k = 0; k < 12; k++) {
    final o = Offset(-70 + p.r.nextDouble() * 140, -110 + p.r.nextDouble() * 100);
    p.linea(o, o + Offset(16 + p.r.nextDouble() * 14, 6), 2, p.tono(0x5a5452));
  }
  // Nieve sobre la roca.
  p.poli(const [Offset(-46, -118), Offset(28, -128), Offset(56, -104), Offset(20, -110), Offset(-30, -108)], 0xf4f8ff, a: 1.1, z: .9);
  c.save();
  c.translate(-4, -126);
  // El manto: una sola forma que sube desde la base ancha, se afina en los hombros y se cierra
  // en el velo.
  final manto = Path()
    ..moveTo(-38, 0)
    ..cubicTo(-30, -52, -24, -96, -15, -124)
    ..cubicTo(-14, -140, -12, -150, 0, -176)
    ..cubicTo(12, -150, 14, -140, 15, -124)
    ..cubicTo(24, -96, 30, -52, 38, 0)
    ..close();
  p.camino(manto, 0xf2f2ee, a: 1.2, z: .72);
  c.save();
  c.clipPath(manto);
  // Un lado en sombra suave y un reflejo claro: apenas volumen.
  c.drawRect(const Rect.fromLTWH(4, -180, 40, 182), Paint()..color = const Color(0x1a303a50));
  c.drawRect(const Rect.fromLTWH(-30, -180, 9, 182), Paint()..color = const Color(0x55ffffff));
  c.restore();
  p.resplandor(0, -110, 90, const Color(0x33fff4d0));
  c.restore();
}

/// Baranda de vidrio del mirador, de [w] de largo.
void dibujarBarandaVidrio(Pincel p, double w) {
  final c = p.c;
  c.drawRect(Rect.fromLTWH(0, -78, w, 76), Paint()..color = const Color(0x3398c8e8));
  c.drawRect(Rect.fromLTWH(0, -78, w, 6), Paint()..color = p.tono(0xb8c0c8));
  for (var x = 0.0; x <= w; x += 90) {
    p.caja(x - 3, -80, 6, 80, 0x8a9098);
    c.drawLine(Offset(x + 10, -70), Offset(x + 34, -12), Paint()
      ..color = const Color(0x55ffffff)
      ..strokeWidth = 3);
  }
}

/// La estación Pico Espejo: edificio gris de vidrio, el gran arco de acero con la rueda amarilla
/// de la guaya y las letras en lo alto. Ocupa de x = 0 a 780; las ruedas quedan en x = 690.
void dibujarEstacionEspejo(Pincel p) {
  final c = p.c;
  // Base de roca.
  p.poli(const [Offset(-20, 0), Offset(-10, -40), Offset(780, -40), Offset(790, 0)], 0x4a4644, a: 1.2, z: .6);
  // Cuerpo gris con techo plano y nieve.
  p.muro(0, -250, 560, 212, 0x8c9096);
  p.caja(-8, -262, 576, 14, 0x6a6e74, vert: true);
  p.caja(-6, -270, 572, 9, 0xf4f8ff, vert: true, rad: 4);
  // Ventanales.
  for (var k = 0; k < 6; k++) {
    final x = 26.0 + k * 88;
    c.drawRect(Rect.fromLTWH(x, -226, 70, 120), Paint()
      ..shader = Gradient.linear(Offset(x, -226), Offset(x + 70, -106), [p.tono(0x8ab0d0, 1.2), p.tono(0x2a3a52)]));
    p.linea(Offset(x + 35, -226), Offset(x + 35, -106), 2, p.tono(0x5a5e64));
    c.drawLine(Offset(x + 8, -220), Offset(x + 30, -150), Paint()
      ..color = const Color(0x44ffffff)
      ..strokeWidth = 4);
  }
  // Puerta.
  p.caja(240, -96, 80, 58, 0x3a4048);
  c.drawRect(const Rect.fromLTWH(246, -90, 68, 50), Paint()..color = const Color(0x5590b8d8));
  // Letras.
  p.letrero('PICO ESPEJO', 280, -292, 34, 0x30343a);
  // Torre de acero en V invertida, alta hasta la guaya de arriba.
  for (final s in [0.0, 1.0]) {
    final b = Offset(560 + s * 220, -40);
    p.linea(b, const Offset(690, -500), 14, p.tono(0x5a6068));
    p.linea(b + const Offset(0, -4), const Offset(690, -500), 5, p.tono(0x8a9098));
  }
  for (var k = 1; k < 7; k++) {
    final u = k / 7, y = -40 - 460 * u;
    p.linea(Offset(560 + 130 * u, y), Offset(780 - 90 * u, y), 4, p.tono(0x6a7078));
  }
  // Arco curvo encima.
  c.drawArc(const Rect.fromLTWH(540, -600, 300, 220), pi, pi * .9, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 12
    ..color = p.tono(0x6a7078));
  // Las dos ruedas amarillas: cada guaya pasa por encima de la suya (arriba en y = -470 y -250).
  for (final cy in [-424.0, -204.0]) {
    c.drawCircle(Offset(690, cy), 46, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..color = p.tono(0xf0c020, 1.1));
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      p.linea(Offset(690, cy), Offset(690 + cos(a) * 42, cy + sin(a) * 42), 4, p.tono(0xd8a818));
    }
    p.bola(690, cy, 12, 12, 0x5a5e64);
  }
}

/// La cabina amarilla del teleférico, colgando de su brazo gris: el gancho arriba en (0, 0) y
/// la cabina unos 190 más abajo. [venezuela]: con el letrero.
void dibujarCabina(Pincel p, {bool venezuela = true, int color = 0xf2c418}) {
  final c = p.c;
  // Carrito sobre la guaya.
  p.caja(-34, -10, 68, 18, 0x6a7078, rad: 6);
  for (final x in [-20.0, 20.0]) {
    c.drawCircle(Offset(x, -2), 8, Paint()..color = p.tono(0x2a2e34));
  }
  // Brazo.
  p.linea(const Offset(0, 8), const Offset(0, 74), 9, p.tono(0x8a9098));
  p.linea(const Offset(0, 74), const Offset(-40, 96), 7, p.tono(0x8a9098));
  p.linea(const Offset(0, 74), const Offset(40, 96), 7, p.tono(0x8a9098));
  // Techo y cuerpo.
  p.caja(-62, 92, 124, 14, 0x9a9ea4, vert: true, rad: 5);
  p.caja(-66, 104, 132, 96, color, vert: true, a: 1.25, z: .78, rad: 10);
  // Ventanas.
  for (var k = 0; k < 3; k++) {
    final x = -56.0 + k * 38;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 112, 32, 44), const Radius.circular(5)), Paint()
      ..shader = Gradient.linear(Offset(x, 112), Offset(x + 32, 156), [p.tono(0xa8c8e0, 1.2), p.tono(0x30405a)]));
  }
  if (venezuela) p.letrero('Venezuela', 0, 178, 15, 0x1a1a1a);
  p.caja(-66, 192, 132, 8, 0x2a2e34, rad: 3);
}

/// La estación de abajo: un techo blanco curvo sobre columnas, como una ola.
void dibujarEstacionBaja(Pincel p) {
  final c = p.c;
  p.caja(-20, -18, 640, 18, 0x9a9ea4, vert: true);
  for (var k = 0; k < 7; k++) {
    p.caja(10.0 + k * 96, -200, 14, 184, 0xe8eaec);
  }
  c.drawPath(
    Path()
      ..moveTo(-40, -196)
      ..cubicTo(120, -300, 380, -320, 640, -230)
      ..lineTo(640, -206)
      ..cubicTo(380, -290, 120, -272, -40, -176)
      ..close(),
    Paint()
      ..shader = Gradient.linear(const Offset(0, -300), const Offset(0, -180), [p.tono(0xffffff, 1.1), p.tono(0xb8bcc4)]),
  );
  // Vidrio al fondo.
  c.drawRect(const Rect.fromLTWH(60, -170, 500, 150), Paint()..color = const Color(0x4488a8c8));
  // La cabina roja y amarilla esperando.
  c.save();
  c.translate(420, -230);
  c.scale(.8);
  dibujarCabina(p, venezuela: false, color: 0xd83828);
  c.restore();
  p.caja(388, -76, 100, 10, 0xf2c418);
}

/// Torre de la guaya, de [alto], con sus dos brazos.
void dibujarTorreGuaya(Pincel p, double alto) {
  for (final s in [-1.0, 1.0]) {
    p.linea(Offset(s * 60, 0), Offset(s * 14, -alto), 9, p.tono(0x6a7078));
  }
  for (var y = 60.0; y < alto; y += 70) {
    final w = 60 - 46 * y / alto;
    p.linea(Offset(-w, -y), Offset(w, -y + 50), 3, p.tono(0x7a8088));
    p.linea(Offset(w, -y), Offset(-w, -y + 50), 3, p.tono(0x7a8088));
  }
  p.caja(-70, -alto - 10, 140, 14, 0x5a6068, rad: 3);
  for (final x in [-50.0, 0.0, 50.0]) {
    p.bola(x, -alto - 10, 8, 8, 0xf0c020);
  }
}

// --- La montaña --------------------------------------------------------------------------------------

/// Roca de [w] por [h], con nieve arriba si [nieve].
void dibujarRoca(Pincel p, double w, double h, {bool nieve = false, int col = 0x6a6670}) {
  final o = <Offset>[Offset(-w / 2, 4)];
  for (var k = 0; k <= 8; k++) {
    final a = pi + k * pi / 8;
    o.add(Offset(cos(a) * w / 2 * (.85 + p.r.nextDouble() * .2), sin(a) * h * (.8 + p.r.nextDouble() * .25)));
  }
  o.add(Offset(w / 2, 4));
  p.poli(o, col, a: 1.35, z: .55);
  for (var k = 0; k < 4; k++) {
    final x = (p.r.nextDouble() - .5) * w * .6;
    p.linea(Offset(x, -h * .7), Offset(x + 10, -h * .3), 2, p.tono(col, .6));
  }
  if (nieve) {
    p.poli([o[2] + const Offset(0, 4), for (var k = 3; k < 8; k++) o[k] + const Offset(0, -2), o[8] + const Offset(0, 4), Offset(w * .15, -h * .62), Offset(-w * .2, -h * .66)], 0xf4f8ff, a: 1.1, z: .88);
  }
}

/// Tronco caído de [w] de largo.
void dibujarTroncoCaido(Pincel p, double w, {bool nieve = false}) {
  p.caja(-w / 2, -46, w, 44, 0x6a4a2c, vert: true, a: 1.3, z: .6, rad: 20);
  p.c.drawOval(Rect.fromLTWH(w / 2 - 22, -46, 30, 44), Paint()..color = p.tono(0xc89a68));
  p.c.drawOval(Rect.fromLTWH(w / 2 - 14, -36, 14, 24), Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = p.tono(0x8a6a48));
  for (var k = 0; k < 5; k++) {
    final x = -w / 2 + 18 + k * (w - 40) / 5;
    p.linea(Offset(x, -38), Offset(x + 30, -36), 2, p.tono(0x4a321c));
  }
  if (nieve) p.caja(-w / 2 + 10, -52, w - 30, 10, 0xf4f8ff, rad: 5);
  // Una rama corta.
  p.rama(Offset(-w * .1, -40), Offset(-w * .1 + 20, -64), 7, 4, 0x5a3c22);
}

/// Rama atravesada sobre el camino, de un tronco seco a la izquierda: se pasa agachado. Es
/// seca y gris, con musgo colgando, para que no se confunda con los árboles verdes del fondo.
/// Su parte de abajo queda en y = -92; [w] es lo que cruza.
void dibujarRamaBaja(Pincel p, double w, {bool nieve = false}) {
  // Tronco seco, detrás.
  p.caja(-40, -330, 36, 334, 0x6a5e52, a: 1.3, z: .55);
  p.linea(const Offset(-34, -300), const Offset(-30, -20), 2, p.tono(0x3a322a));
  p.rama(const Offset(-20, -124), Offset(w + 30, -112), 17, 6, 0x7a6c5c);
  for (var k = 0; k < 6; k++) {
    final x = 10 + k * w / 6;
    p.rama(Offset(x, -118), Offset(x + 26, -156 - (k % 2) * 18), 4.5, 1.5, 0x5a4e42);
    p.rama(Offset(x + 20, -140 - (k % 2) * 8), Offset(x + 40, -160 - (k % 3) * 8), 3, 1, 0x4a4036);
  }
  // Musgo y lianas que cuelgan hasta la altura del golpe.
  for (var k = 0; k < 7; k++) {
    final x = 4 + k * w / 7;
    p.linea(Offset(x, -110), Offset(x + 3, -92 + (k % 3) * 5), 3.4, p.tono(0x8a9a78, .85 + (k % 2) * .25));
  }
  if (nieve) {
    for (var k = 0; k < 4; k++) {
      p.bola(k * w / 4 + 10, -126, 26, 7, 0xf4f8ff);
    }
  }
}

/// Cornisa de roca que sobresale: también se pasa agachado.
void dibujarCornisaRoca(Pincel p, double w) {
  p.poli([const Offset(-60, 4), const Offset(-70, -340), Offset(w * .4, -330), Offset(w + 20, -170), Offset(w + 10, -120), Offset(w * .6, -94), const Offset(0, -96), const Offset(-10, 4)], 0x55525a, a: 1.4, z: .5);
  p.poli([const Offset(-70, -340), Offset(w * .4, -330), Offset(w + 20, -176), Offset(w * .3, -300)], 0xf4f8ff, a: 1.1, z: .85);
  for (var k = 0; k < 4; k++) {
    final x = 4 + k * w / 4;
    p.poli([Offset(x, -94), Offset(x + 8, -76 + (k % 2) * 6), Offset(x + 14, -95)], 0xdcecff, a: 1.3, z: .9);
  }
}

/// Pino andino, con nieve si [nieve].
void dibujarPino(Pincel p, double h, {bool nieve = false}) {
  p.caja(-7, -h * .25, 14, h * .25 + 2, 0x4a321c);
  for (var k = 0; k < 4; k++) {
    final y = -h * (.2 + k * .2), w = h * (.36 - k * .07);
    p.poli([Offset(-w, y), Offset(0, y - h * .34), Offset(w, y)], 0x284e36, a: 1.3, z: .6);
    if (nieve) p.poli([Offset(-w * .6, y - h * .12), Offset(0, y - h * .32), Offset(w * .5, y - h * .14), Offset(0, y - h * .2)], 0xf4f8ff, a: 1.1, z: .9);
  }
}

/// Frailejón del páramo: tallo lanudo y roseta de hojas plateadas, con flores amarillas.
void dibujarFrailejon(Pincel p, double h, {bool flores = true}) {
  final c = p.c;
  p.caja(-11, -h * .72, 22, h * .72 + 2, 0x7a6a50, a: 1.2, z: .6, rad: 8);
  for (var y = -h * .7; y < 0; y += 10) {
    p.linea(Offset(-10, y), Offset(10, y + 6), 2, p.tono(0x5a4a38));
  }
  for (var k = 0; k < 16; k++) {
    final a = -pi + k * pi / 15;
    final b = Offset(0, -h * .72);
    final t = b + Offset(cos(a) * 38, sin(a) * 30 - 4);
    c.drawPath(
      Path()
        ..moveTo(b.dx, b.dy)
        ..quadraticBezierTo((b.dx + t.dx) / 2 + 6, (b.dy + t.dy) / 2 - 8, t.dx, t.dy)
        ..quadraticBezierTo((b.dx + t.dx) / 2 - 6, (b.dy + t.dy) / 2 + 6, b.dx, b.dy),
      Paint()..color = p.tono(0xa8b49a, .85 + (k % 3) * .12),
    );
  }
  if (flores) {
    for (var k = 0; k < 3; k++) {
      final o = Offset(-18.0 + k * 18, -h * .72 - 40 - (k % 2) * 10);
      p.linea(Offset(0, -h * .72 - 10), o, 2, p.tono(0x6a7a4a));
      for (var q = 0; q < 6; q++) {
        final a = q * pi / 3;
        p.bola(o.dx + cos(a) * 5, o.dy + sin(a) * 5, 4, 4, 0xf8d020);
      }
    }
  }
}

/// Un árbol de la bajada (de copa redonda), de [h].
void dibujarArbolAndino(Pincel p, double h, {int col = 0x3f7a33}) {
  p.caja(-10, -h * .6, 20, h * .6 + 2, 0x5a3c22, a: 1.3, z: .55);
  p.rama(Offset(0, -h * .5), Offset(46, -h * .7), 7, 4, 0x5a3c22);
  p.rama(Offset(0, -h * .45), Offset(-40, -h * .66), 7, 4, 0x5a3c22);
  p.copa(0, -h * .78, h * .42, h * .3, col, (h * 2.2).round());
}

// --- El pueblo ----------------------------------------------------------------------------------------

/// Casa colonial andina: paredes blancas (o de color pastel gastado), techo de tejas rojas,
/// puerta y ventanas de madera con rejas. [w] de ancho, [h] de alto hasta el alero.
void dibujarCasaAndina(Pincel p, double w, double h, {int pared = 0xf0ece0, bool chimenea = false}) {
  final c = p.c;
  // Zócalo y pared.
  p.muro(0, -h, w, h, pared, a: 1.1, z: .82);
  p.caja(0, -26, w, 26, 0x8a5a3a, vert: true);
  // Techo de tejas, a dos aguas suave.
  final alto = h * .42;
  final techo = Path()..addPolygon([Offset(-18, -h + 6), Offset(w * .5, -h - alto), Offset(w + 18, -h + 6)], true);
  c.drawPath(techo, Paint()
    ..shader = Gradient.linear(Offset(0, -h - alto), Offset(0, -h), [p.tono(0xb84a2c, 1.1), p.tono(0x8a3018)]));
  c.save();
  c.clipPath(techo);
  for (var y = -h - alto; y < -h + 8; y += 9) {
    c.drawLine(Offset(-20, y), Offset(w + 20, y), Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 2);
  }
  for (var x = -20.0; x < w + 20; x += 12) {
    c.drawLine(Offset(x, -h - alto), Offset(x, -h + 8), Paint()
      ..color = const Color(0x18ffffff)
      ..strokeWidth = 1.5);
  }
  c.restore();
  p.caja(-18, -h + 2, w + 36, 8, 0x6a2814, vert: true);
  if (chimenea) p.caja(w * .7, -h - alto * .9, 22, alto * .7, 0xc8beb0);
  // Puerta de madera.
  p.caja(w * .5 - 22, -88, 44, 86, 0x6a3c1c, vert: true, a: 1.2, z: .6);
  p.linea(Offset(w * .5, -86), Offset(w * .5, -4), 2, p.tono(0x3a2010));
  // Ventanas con postigos y reja.
  for (final x in [w * .14, w * .72]) {
    if (x + 40 > w * .5 - 24 && x < w * .5 + 24) continue;
    final vy = -h * .62;
    p.caja(x - 4, vy - 4, 44, 58, 0x2a5a3a, vert: true);
    p.caja(x, vy, 36, 50, 0x2a2018);
    for (var k = 1; k < 4; k++) {
      p.linea(Offset(x + k * 9, vy), Offset(x + k * 9, vy + 50), 2, p.tono(0x1a1410));
    }
    p.cornisa(x - 6, vy + 52, 48, 0xd8d0c0, 4);
  }
  p.desgaste(Rect.fromLTWH(0, -h, w, h), f: .6);
}

/// La iglesia blanca de Mucuchíes, con su torre y la aguja azul.
void dibujarIglesiaBlanca(Pincel p) {
  final c = p.c;
  // Nave.
  p.muro(0, -230, 300, 230, 0xf4f2ea, a: 1.1, z: .84);
  p.poli(const [Offset(-12, -226), Offset(150, -300), Offset(312, -226)], 0xb84a2c, a: 1.2, z: .7);
  // Torre al centro, delante.
  p.muro(110, -420, 80, 420, 0xf8f6ee, a: 1.1, z: .84);
  p.cornisa(102, -300, 96, 0xe8e4d8, 8);
  p.cornisa(102, -420, 96, 0xe8e4d8, 8);
  // Campanario con arcos.
  for (final x in [122.0, 158.0]) {
    c.drawPath(p.arco(x, -400, 22, 56), Paint()..color = p.tono(0x2a2a3a));
  }
  p.bola(150, -362, 10, 10, 0xc8a040);
  // Aguja azul.
  p.poli(const [Offset(104, -428), Offset(150, -560), Offset(196, -428)], 0x2a6ac8, a: 1.3, z: .65);
  p.cruz(150, -560, 34);
  // Puerta en arco y rosetón.
  c.drawPath(p.arco(128, -110, 44, 108), Paint()..color = p.tono(0x5a341c));
  c.drawCircle(const Offset(150, -200), 16, Paint()..color = p.tono(0x4a6ab0));
  c.drawCircle(const Offset(150, -200), 16, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..color = p.tono(0xe0dccc));
}

/// La capilla de piedra (como la de San Rafael de Mucuchíes): fachada de piedras, arcos y una
/// espadaña con su campana y la cruz.
void dibujarCapillaPiedra(Pincel p) {
  final c = p.c;
  final fachada = Path()
    ..moveTo(0, 0)
    ..lineTo(0, -200)
    ..lineTo(70, -250)
    ..lineTo(70, -330)
    ..quadraticBezierTo(110, -360, 150, -330)
    ..lineTo(150, -250)
    ..lineTo(220, -200)
    ..lineTo(220, 0)
    ..close();
  c.drawPath(fachada, Paint()..color = p.tono(0x8a8070));
  c.save();
  c.clipPath(fachada);
  // Piedras.
  for (var y = -360.0; y < 0; y += 22) {
    for (var x = -10.0 + (y / 22).round() % 2 * 14; x < 230; x += 30) {
      final w = 24 + p.r.nextDouble() * 8;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y + 2, w, 18), const Radius.circular(7)),
          Paint()..color = p.tono(0xa89c88, .75 + p.r.nextDouble() * .45));
    }
  }
  c.restore();
  // Arcos de la espadaña con la campana.
  c.drawPath(p.arco(94, -320, 32, 52), Paint()..color = p.tono(0x1e1e28));
  p.bola(110, -290, 10, 11, 0xb88a30);
  p.cruz(110, -352, 36);
  // Puerta en arco, ventanitas.
  c.drawPath(p.arco(80, -120, 60, 120), Paint()..color = p.tono(0x2a1c14));
  for (final x in [30.0, 170.0]) {
    c.drawPath(p.arco(x, -170, 20, 34), Paint()..color = p.tono(0x1e1e28));
  }
}

/// La Plaza Bolívar: Bolívar a caballo sobre su pedestal escalonado.
void dibujarBolivarEcuestre(Pincel p) {
  final c = p.c;
  // Escalones y pedestal.
  p.caja(-110, -20, 220, 20, 0xd8d4c8, vert: true);
  p.caja(-90, -40, 180, 22, 0xe4e0d4, vert: true);
  p.muro(-60, -180, 120, 142, 0xece8dc);
  p.cornisa(-70, -190, 140, 0xd4d0c4, 12);
  p.caja(-36, -130, 72, 40, 0xb89a50, rad: 3);
  c.save();
  c.translate(0, -196);
  const bronce = 0x3a4a44;
  // Caballo encabritado.
  p.bola(0, -60, 62, 30, bronce);
  p.poli(const [Offset(38, -76), Offset(70, -128), Offset(92, -130), Offset(96, -114), Offset(66, -96), Offset(56, -58)], bronce, a: 1.3, z: .6);
  p.bola(88, -124, 16, 10, bronce);
  for (final (a, b) in [(const Offset(40, -50), const Offset(70, -10)), (const Offset(30, -60), const Offset(66, -40)), (const Offset(-44, -46), const Offset(-48, 0)), (const Offset(-30, -46), const Offset(-24, 0))]) {
    p.rama(a, b, 8, 5, bronce);
  }
  p.rama(const Offset(-58, -66), const Offset(-96, -20), 8, 4, bronce);
  // Bolívar con la espada en alto.
  p.caja(-12, -128, 26, 52, bronce, rad: 6);
  p.bola(2, -140, 11, 12, bronce);
  p.poli(const [Offset(-12, -150), Offset(16, -150), Offset(8, -160), Offset(-6, -160)], bronce);
  p.rama(const Offset(10, -120), const Offset(40, -168), 5, 4, bronce);
  p.linea(const Offset(40, -168), const Offset(62, -216), 3, p.tono(0x8aa098, 1.3));
  p.rama(const Offset(-6, -78), const Offset(14, -46), 6, 5, bronce);
  c.restore();
}

/// Palma real, alta y de tronco liso.
void dibujarPalmaReal(Pincel p, double h) {
  p.caja(-9, -h, 18, h + 2, 0xb8b0a0, a: 1.3, z: .6, rad: 8);
  p.caja(-8, -h - 50, 16, 52, 0x6a8a4a);
  for (var k = 0; k < 10; k++) {
    final a = -pi + k * pi / 9;
    final b = Offset(0, -h - 50), t = b + Offset(cos(a) * 110, sin(a) * 40 + 50);
    p.c.drawPath(
      Path()
        ..moveTo(b.dx, b.dy)
        ..quadraticBezierTo(b.dx + cos(a) * 60, b.dy - 40, t.dx, t.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = p.tono(0x4c8a38, .8 + (k % 3) * .15),
    );
  }
}

/// Carreta de madera con sacos de papas.
void dibujarCarreta(Pincel p) {
  p.caja(-70, -64, 140, 36, 0x8a5a2c, vert: true, a: 1.2, z: .6);
  for (var k = 0; k < 3; k++) {
    p.bola(-40.0 + k * 38, -78, 20, 16, 0xc8b088);
  }
  p.linea(const Offset(70, -40), const Offset(116, -26), 5, p.tono(0x6a4422));
  for (final x in [-40.0, 40.0]) {
    p.c.drawCircle(Offset(x, -22), 22, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = p.tono(0x4a2e14));
    for (var k = 0; k < 4; k++) {
      final a = k * pi / 4;
      p.linea(Offset(x, -22) + Offset(cos(a), sin(a)) * 20, Offset(x, -22) - Offset(cos(a), sin(a)) * 20, 2, p.tono(0x5a3a1c));
    }
  }
}

/// Matera de barro con geranios.
void dibujarMatera(Pincel p) {
  p.poli(const [Offset(-30, -40), Offset(30, -40), Offset(22, 0), Offset(-22, 0)], 0xb85a30, a: 1.2, z: .6);
  p.arbusto(0, -38, 28, flores: true);
}

/// Banco de madera de la plaza.
void dibujarBancoMadera(Pincel p) {
  p.caja(-72, -36, 144, 10, 0x8a5a2c, vert: true);
  p.caja(-72, -60, 144, 8, 0x8a5a2c, vert: true);
  for (final x in [-62.0, 56.0]) {
    p.caja(x, -60, 6, 60, 0x2a2a2a);
  }
}

/// Cerca de palos con alambre.
void dibujarCerca(Pincel p) {
  for (final x in [-24.0, 0.0, 24.0]) {
    p.caja(x - 5, -84, 10, 84, 0x7a5a3a, rad: 3);
  }
  for (final y in [-70.0, -44.0, -20.0]) {
    p.linea(Offset(-40, y), Offset(40, y + 4), 3, p.tono(0x6a4a2a));
  }
}

/// Casita del páramo con su chimenea humeando (el humo lo pone el pintor).
void dibujarCasaParamo(Pincel p) {
  dibujarCasaAndina(p, 220, 120, pared: 0xe8dcc4, chimenea: true);
}

// --- Los aros --------------------------------------------------------------------------------------

/// Medio aro (el de atrás o el de adelante), centrado en (0, 0), de radio [r]. [estado]:
/// 0 por pasar (dorado), 1 pasado (verde), 2 fallado (gris).
void dibujarMedioAro(Canvas c, double r, {required bool frente, int estado = 0, double t = 0}) {
  final (luz, base) = switch (estado) {
    1 => (const Color(0xffb8ff9a), const Color(0xff2a9a3c)),
    2 => (const Color(0xffb8b8c0), const Color(0xff5a5a66)),
    _ => (const Color(0xfffff0a0), const Color(0xffe0a020)),
  };
  final b = Rect.fromCenter(center: Offset.zero, width: r * .5, height: r * 2);
  final ini = frente ? -pi / 2 : pi / 2;
  c.drawArc(b.inflate(8), ini, pi, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 18
    ..color = base.withValues(alpha: .25)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
  c.drawArc(b, ini, pi, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 13
    ..shader = Gradient.linear(b.topCenter, b.bottomCenter, [luz, base, luz], const [0, .5, 1]));
  c.drawArc(b.deflate(3), ini, pi, false, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = const Color(0xffffffff).withValues(alpha: frente ? .7 : .35));
  if (estado == 0 && frente) {
    // Destellos que giran.
    for (var k = 0; k < 3; k++) {
      final a = t * 2.4 + k * 2 * pi / 3;
      final o = Offset(cos(a) * r * .25, sin(a) * r);
      if (cos(a) > 0) c.drawCircle(o, 5, Paint()..color = const Color(0xeeffffff));
    }
  }
}

// --- La Laguna Negra -------------------------------------------------------------------------------

/// Tortuga asoleándose sobre una piedra.
void dibujarPiedraLaguna(Pincel p, double w) {
  p.poli([Offset(-w / 2, 6), Offset(-w * .4, -18), Offset(-w * .1, -28), Offset(w * .3, -24), Offset(w / 2, 6)], 0x4a5048, a: 1.3, z: .55);
}

/// Pato de la laguna (el pato de torrente, blanco y negro).
void dibujarPato(Pincel p, double t) {
  final y = sin(t * 2) * 2;
  p.bola(0, -10 + y, 26, 12, 0x5a5048);
  p.bola(4, -14 + y, 16, 7, 0x8a8078);
  p.bola(24, -28 + y, 9, 9, 0xf0f0ec);
  p.linea(Offset(22, -32 + y), Offset(28, -34 + y), 2, p.tono(0x101010));
  p.poli([Offset(32, -28 + y), Offset(44, -26 + y), Offset(32, -24 + y)], 0xd83020);
}
