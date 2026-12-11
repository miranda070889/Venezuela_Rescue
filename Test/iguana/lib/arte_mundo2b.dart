import 'dart:ui';

import 'arte_base.dart';
import 'arte_cascada.dart' show carro;

/// Más lugares del mundo 2: el avión, EPA y Monagas Plaza.

/// El monumento del avión: la colina con su escalera, el pilar y la avioneta roja y blanca.
void avion(Pincel p) {
  final c = p.c;
  // Edificio de ladrillo en lo alto y las casas de al lado.
  p.muro(0, -400, 110, 260, 0xe0a030);
  p.muro(0, -300, 110, 40, 0xc82c28);
  p.caja(620, -270, 250, 140, 0xd8c890, vert: true);
  p.cornisa(612, -278, 266, 0xb8a878);
  p.muro(80, -480, 400, 350, 0x8e3028, a: 1.15, z: .7);
  for (var y = -470.0; y < -150; y += 9) {
    p.linea(Offset(82, y), Offset(478, y), .8, const Color(0x2affc8b0));
  }
  p.cornisa(74, -488, 412, 0x6a221e);
  for (final y in [-430.0, -320.0]) {
    for (final x in [130.0, 205.0, 310.0, 385.0]) {
      p.ventana(x, y, 56, 58, vid: 0xffe0a0, col: 0xf0ece4);
    }
    for (final x in [122.0, 302.0]) {
      p.poli([Offset(x, y - 14), Offset(x + 146, y - 14), Offset(x + 156, y + 8), Offset(x - 10, y + 8)], 0xb0a898, vert: true);
    }
  }
  // Poste eléctrico.
  p.caja(560, -520, 9, 380, 0x5a5048);
  p.caja(528, -505, 74, 6, 0x5a5048);
  for (final y in [-508.0, -496.0]) {
    p.linea(Offset(0, y - 34), Offset(564, y), 1.4, const Color(0xaa101218));
    p.linea(Offset(564, y), Offset(1000, y - 20), 1.4, const Color(0xaa101218));
  }
  p.copa(880, -290, 90, 95, 0x3c7a30, 420);
  p.rama(const Offset(880, 0), const Offset(882, -250), 12, 8, 0x5a4636);
  // La colina.
  final colina = Path()
    ..moveTo(0, 2)
    ..lineTo(0, -168)
    ..quadraticBezierTo(300, -172, 560, -156)
    ..quadraticBezierTo(820, -146, 1000, -96)
    ..lineTo(1000, 2)
    ..close();
  p.camino(colina, 0x6f9440, vert: true, a: 1.2, z: .7);
  c.save();
  c.clipPath(colina);
  for (var i = 0; i < 260; i++) {
    final o = Offset(p.r.nextDouble() * 1000, -p.r.nextDouble() * 170);
    p.linea(o, o + Offset(p.r.nextDouble() * 6 - 3, -6 - p.r.nextDouble() * 8), 1.6, p.tono(const [0x587c30, 0x9aa850, 0xb89a50][i % 3], 1.05));
  }
  c.restore();
  // Descanso de arriba con su baranda.
  for (final x in [150.0, 190.0, 230.0, 270.0]) {
    p.caja(x, -196, 5, 40, 0xd8d6cc);
  }
  p.caja(140, -200, 150, 7, 0xe8e6dc);
  // Escalera: dos tramos que bajan hacia la calle.
  void tramo(Offset a, Offset b, int n) {
    final dx = (b.dx - a.dx) / n, dy = (b.dy - a.dy) / n;
    for (var k = 0; k < n; k++) {
      p.caja(a.dx + dx * k, a.dy + dy * k, dx.abs() + 62, dy + 3, k.isEven ? 0xb4b2a8 : 0x9a988e, vert: true);
    }
    for (final d in [-6.0, 60.0]) {
      p.poli([a + Offset(d, -32), a + Offset(d + 10, -32), b + Offset(d + 10, -32), b + Offset(d, -32)], 0xf0eee6, vert: true);
      p.poli([a + Offset(d, -27), b + Offset(d, -27), b + Offset(d, 0), a + Offset(d, 0)], 0xd4d2c8, a: 1.05, z: .85);
      p.caja(b.dx + d - 3, b.dy - 38, 14, 40, 0xe8e6dc);
    }
  }

  tramo(const Offset(210, -164), const Offset(330, -76), 9);
  p.muro(300, -80, 330, 82, 0xdcdad0, a: 1.1, z: .75);
  p.cornisa(292, -88, 346, 0xf0eee6);
  for (var x = 420.0; x < 630; x += 26) {
    p.caja(x, -118, 5, 32, 0xc8c6bc);
  }
  p.caja(414, -122, 222, 6, 0xe8e6dc);
  tramo(const Offset(340, -70), const Offset(250, 0), 6);
  // Balcón y pilar.
  p.caja(508, -236, 224, 16, 0xd8d6cc, vert: true);
  for (var x = 512.0; x < 730; x += 18) {
    p.caja(x, -272, 4, 38, 0x40444c);
  }
  p.caja(506, -278, 228, 6, 0xe0ded4);
  p.poli(const [Offset(540, -220), Offset(660, -220), Offset(640, -204), Offset(600, -204)], 0xa8a69c);
  p.muro(616, -412, 46, 414, 0xe6e4da, a: 1.15, z: .65);
  for (final (x, k) in const [(612.0, 0xf0d020), (664.0, 0xf0d020)]) {
    p.linea(Offset(x, -270), Offset(x + 4, -190), 3, p.tono(k));
  }

  // La avioneta, con la nariz hacia la derecha.
  const rojo = 0xc81c3c, blanco = 0xf2ece4;
  // Ala y motor del otro lado.
  p.poli(const [Offset(730, -446), Offset(800, -448), Offset(985, -476), Offset(980, -468), Offset(820, -428)], rojo, vert: true);
  p.bola(850, -452, 40, 13, rojo);
  p.bola(886, -453, 7, 9, 0xe8e4dc);
  // Cola.
  p.poli(const [Offset(400, -462), Offset(372, -548), Offset(404, -548), Offset(470, -470)], blanco, a: 1.15, z: .75);
  p.poli(const [Offset(384, -512), Offset(375, -540), Offset(402, -540), Offset(424, -512)], rojo);
  // Fuselaje.
  final fus = Path()
    ..moveTo(388, -464)
    ..quadraticBezierTo(520, -490, 620, -492)
    ..cubicTo(680, -520, 740, -508, 768, -480)
    ..quadraticBezierTo(850, -466, 900, -436)
    ..quadraticBezierTo(800, -404, 660, -406)
    ..quadraticBezierTo(500, -420, 388, -452)
    ..close();
  p.camino(fus, blanco, vert: true, a: 1.12, z: .7);
  c.save();
  c.clipPath(fus);
  p.poli(const [Offset(380, -448), Offset(640, -428), Offset(910, -436), Offset(910, -398), Offset(380, -398)], rojo, vert: true, a: 1.1, z: .7);
  p.linea(const Offset(388, -458), const Offset(905, -442), 3, p.tono(rojo));
  p.desgaste(const Rect.fromLTRB(388, -515, 905, -400));
  c.restore();
  // Vidrios de la cabina.
  for (final w in const [
    [Offset(628, -484), Offset(656, -500), Offset(668, -500), Offset(668, -474), Offset(630, -472)],
    [Offset(674, -502), Offset(710, -503), Offset(716, -474), Offset(674, -474)],
    [Offset(718, -500), Offset(740, -492), Offset(760, -476), Offset(722, -474)],
  ]) {
    p.poli(w, 0x3c4e62, vert: true, a: 1.8, z: .8);
  }
  // Estabilizador y ala de este lado, con su tanque en la punta.
  p.poli(const [Offset(400, -456), Offset(462, -452), Offset(372, -424), Offset(338, -430)], rojo, vert: true);
  p.poli(const [Offset(600, -420), Offset(742, -418), Offset(738, -404), Offset(470, -394), Offset(330, -404), Offset(332, -414)], rojo, vert: true, a: 1.3, z: .75);
  p.bola(350, -412, 60, 15, rojo);
  p.linea(const Offset(310, -414), const Offset(396, -412), 2, p.tono(0xff8898));
  p.bola(712, -410, 56, 19, rojo);
  p.bola(764, -410, 9, 13, blanco);
  c.drawOval(Rect.fromCenter(center: const Offset(770, -410), width: 10, height: 74), Paint()..color = const Color(0x30303840));
  p.linea(const Offset(772, -444), const Offset(772, -376), 4, p.tono(0x585c64));
  p.reflector(650, -440, 260, .3);
  p.reflector(300, -300, 240, .25);
  for (final x in [40.0, 720.0, 840.0]) {
    p.arbusto(x, 4, 36, flores: x > 700);
  }
}

/// EPA: la torre con el letrero vertical y la tienda amarilla detrás.
void epa(Pincel p) {
  const azul = 0x1c2c86, amarillo = 0xf0bc1c;
  // La tienda.
  p.muro(210, -250, 560, 250, amarillo, a: 1.12, z: .82);
  p.cornisa(202, -260, 576, 0xf8d860, 10);
  p.caja(210, -62, 560, 62, azul, vert: true);
  p.poli(const [Offset(400, -250), Offset(490, -318), Offset(580, -250)], 0x30a8e0, vert: true);
  p.letrero('EPA', 490, -196, 88, azul);
  p.letrero('Ferretería y hogar', 490, -134, 22, azul);
  // Entrada de vidrio.
  p.caja(420, -106, 140, 106, 0xfff2cc, vert: true, a: .4 + .7 * p.l, z: .3 + .6 * p.l);
  for (final x in [420.0, 466.0, 490.0, 514.0, 556.0]) {
    p.caja(x - 2, -106, 4, 106, 0x8a9098);
  }
  p.caja(404, -118, 172, 14, 0xf4f4f4, vert: true);
  // Materiales apilados.
  for (final (x, k) in const [(620.0, 0xb06a3c), (668.0, 0x9aa0a8), (716.0, 0xb06a3c)]) {
    for (var f = 0; f < 4; f++) {
      p.caja(x, -16.0 - f * 15, 42, 14, k, vert: true, rad: 2);
    }
  }
  // Torre de celosía, como una antena.
  const t0 = 60.0, t1 = 190.0;
  final k = p.tono(0xe8eaee);
  p.muro(t0 - 14, -62, 158, 62, 0xd8d8d4);
  for (var x = t0 - 8; x < t1 + 10; x += 14) {
    p.linea(Offset(x, -58), Offset(x, -4), 1.6, const Color(0x44000000));
  }
  for (final x in [t0, t0 + 44, t1 - 44, t1]) {
    p.caja(x - 3, -280, 6, 222, 0xe8eaee);
  }
  for (var y = -62.0; y > -260; y -= 50) {
    p.linea(Offset(t0, y), Offset(t1, y - 50), 2.6, k);
    p.linea(Offset(t1, y), Offset(t0, y - 50), 2.6, k);
    p.linea(Offset(t0, y - 50), Offset(t1, y - 50), 3.4, k);
  }
  // El letrero: amarillo, con las letras de abajo hacia arriba.
  p.caja(t0 - 14, -580, 158, 320, 0x9a9ca0, vert: true);
  p.caja(t0 - 8, -574, 146, 308, 0xd8aa24, a: 1.2, z: .85);
  for (var y = -560.0; y < -270; y += 26) {
    p.linea(Offset(t0 - 8, y), Offset(t1 + 8, y), .9, const Color(0x22000000));
  }
  p.poli(const [Offset(72, -276), Offset(125, -334), Offset(178, -276)], 0x30a8e0, vert: true);
  p.c.save();
  p.c.translate(124, -448);
  p.c.rotate(-1.5708);
  p.letrero('EPA', 0, 0, 108, azul);
  p.c.restore();
  for (var i = 0; i < 9; i++) {
    p.caja(t0 - 8 + i * 17, -594, 3, 14, 0x6a6e76);
  }
  p.caja(t0 - 14, -597, 158, 4, 0x6a6e76);
  p.reflector(125, -430, 220, .4);
  p.reflector(490, -170, 260, .35);
  p.palma(300, 220, .7);
  p.copa(20, -90, 80, 60, 0x35702f, 160);
  carro(p, 640, 0, 1, 0xf0f2f4);
  p.arbusto(250, 4, 36, flores: true);
}

/// Torre con techo de tejas en pirámide. [x] es el centro y [w] el ancho.
void _torreTejas(Pincel p, double x, double w, double base, double alto) {
  const amarillo = 0xe8c23c, rosa = 0xd83a7c;
  final m = w / 2;
  p.muro(x - m, -base, w, base, 0xb08070, a: 1.15, z: .75);
  p.caja(x - m - 4, -base - 14, w + 8, 14, rosa);
  // El mirador: cuatro columnas y arcos.
  p.caja(x - m, -base - alto, w, alto - 14, amarillo, a: 1.15, z: .8);
  for (final d in [-.27, .27]) {
    final a = w * .3, ax = x + w * d - a / 2, ay = -base - alto + 14;
    p.camino(p.arco(ax - 5, ay - 5, a + 10, alto - 40), rosa);
    p.c.drawPath(p.arco(ax, ay, a, alto - 46), Paint()..color = Color.lerp(const Color(0xff2a2030), const Color(0xffffd890), p.l * .55)!);
  }
  final ty = -base - alto, al = w * .62, ala = m + w * .26;
  p.poli([Offset(x - ala, ty + 8), Offset(x + ala, ty + 8), Offset(x, ty - al)], 0xc8602c, a: 1.3, z: .6);
  for (var i = 1; i < 9; i++) {
    final q = i / 9;
    p.linea(Offset(x - ala * q, ty + 8 - al * (1 - q)), Offset(x + ala * q, ty + 8 - al * (1 - q)), 1.6, const Color(0x44401000));
  }
  for (final q in [-.6, -.2, .2, .6]) {
    p.linea(Offset(x, ty - al), Offset(x + ala * q, ty + 8), 1.2, const Color(0x55ffb080));
  }
  p.caja(x - ala, ty + 4, ala * 2, 7, 0x8a3c1c, vert: true);
  p.linea(Offset(x, ty - al), Offset(x, ty - al - 16), 2.4, p.tono(0x40444c));
}

/// El centro comercial Monagas Plaza.
void monagasPlaza(Pincel p) {
  const amarillo = 0xe8c23c, rosa = 0xd83a7c, verde = 0x2c9a9c;
  // Galpones del fondo y la pared rosada.
  p.muro(80, -236, 1240, 236, rosa, a: 1.1, z: .85);
  p.caja(840, -262, 240, 40, 0xd8b030, vert: true);
  _torreTejas(p, 150, 110, 210, 84);
  // Fachadas amarillas con el borde curvo.
  Path curva(double x, double w, double h, double sube) => Path()
    ..moveTo(x, 0)
    ..lineTo(x, -h)
    ..lineTo(x + w * .22, -h)
    ..cubicTo(x + w * .24, -h - sube, x + w * .76, -h - sube, x + w * .78, -h)
    ..lineTo(x + w, -h)
    ..lineTo(x + w, 0)
    ..close();
  for (final (x, w, h, s) in const [(240.0, 180.0, 200.0, 52.0), (420.0, 130.0, 240.0, 64.0), (740.0, 210.0, 210.0, 60.0)]) {
    p.camino(curva(x, w, h, s), amarillo, vert: true, a: 1.15, z: .85);
    p.c.drawPath(
      curva(x, w, h, s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = p.tono(0xf4e0a0),
    );
  }
  // Paneles rosados con rejas verdes.
  for (final (x, w) in const [(262.0, 136.0), (770.0, 150.0)]) {
    p.camino(p.arco(x, -176, w, 176), rosa, vert: true);
    for (final d in [.1, .58]) {
      p.caja(x + w * d, -82, w * .32, 54, verde, vert: true);
      for (var y = -76.0; y < -30; y += 9) {
        p.linea(Offset(x + w * d + 3, y), Offset(x + w * (d + .32) - 3, y), 1.4, const Color(0x55003030));
      }
    }
  }
  // Entrada principal.
  p.caja(430, -226, 310, 226, 0xdcb43a, vert: true);
  p.caja(470, -118, 230, 118, 0xfff0c8, vert: true, a: .35 + .75 * p.l, z: .25 + .65 * p.l);
  for (var x = 470.0; x <= 700; x += 38) {
    p.caja(x - 2, -118, 4, 118, 0x50545c);
  }
  p.caja(416, -146, 338, 24, 0xf0d880, vert: true);
  for (final x in [426.0, 506.0, 660.0, 738.0]) {
    p.caja(x - 7, -122, 15, 122, verde);
  }
  p.letrero('MONAGAS PLAZA', 586, -186, 34, rosa);
  // Torre grande con su valla.
  p.poli(const [Offset(950, -140), Offset(1060, -176), Offset(1060, -130), Offset(950, -118)], 0xc8602c, vert: true);
  for (final x in [958.0, 1010.0]) {
    p.caja(x, -122, 13, 122, verde);
  }
  _torreTejas(p, 1140, 170, 280, 112);
  p.caja(1080, -270, 116, 190, 0xf4cc20, vert: true);
  p.bola(1138, -216, 40, 40, 0xf8f4e8);
  p.bola(1138, -216, 16, 16, 0xe8a020);
  p.letrero('CINE', 1138, -150, 30, rosa);
  p.letrero('y feria de comida', 1138, -116, 11, 0x50301c);
  // Pared curva de la derecha.
  p.camino(
    Path()
      ..moveTo(1225, 0)
      ..lineTo(1225, -276)
      ..quadraticBezierTo(1300, -206, 1400, -200)
      ..lineTo(1400, 0)
      ..close(),
    rosa,
    vert: true,
    a: 1.1,
    z: .85,
  );
  // Faroles verdes.
  for (final x in [230.0, 712.0, 1250.0]) {
    p.caja(x - 5, -150, 11, 150, verde);
    p.poli([Offset(x - 18, -168), Offset(x + 18, -168), Offset(x + 9, -148), Offset(x - 9, -148)], 0xf0f0e8, vert: true);
    if (p.l > 0) p.resplandor(x, -168, 70, const Color(0x66fff0c8));
  }
  p.reflector(586, -110, 260, .35);
  p.reflector(1140, -330, 190, .35);
  p.reflector(150, -230, 140, .3);
  p.palma(215, 200, .72);
  p.palma(960, 240, .85);
  for (final x in [330.0, 1330.0]) {
    p.arbusto(x, 4, 38, flores: true);
  }
  // Estacionamiento.
  for (final (x, k) in const [(300.0, 0xc8b890), (800.0, 0xe8ecf0), (1240.0, 0x24262c)]) {
    carro(p, x, 0, 1, k);
  }
  for (var x = 70.0; x < 1380; x += 92) {
    p.caja(x, -6, 66, 8, 0xf0c81c, vert: true, rad: 3);
  }
}
