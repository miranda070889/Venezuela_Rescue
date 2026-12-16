/// Dibujos de los Médanos de Coro (mundo 11): dunas, árboles secos, cardones, el letrero de
/// zona protegida, los peces de mosaico, el rústico, las flores y los animales del desierto.
/// Todo de día: la noche y la luna se ponen encima (pintor_medanos.dart).
library;

import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Colores de la arena: cresta con sol, ladera y sombra rojiza.
const arenaLuz = 0xffd896, arenaMedia = 0xf0a868, arenaSombra = 0xc46a48;

/// Una duna (plataforma): la cresta plana va de 0 a [w] a la altura [alto] (hacia arriba es
/// negativo) y las laderas bajan [falda] hacia cada lado hasta el piso.
const faldaDuna = 120.0;

void dibujarDuna(Pincel p, double w, double alto, int semilla) {
  final c = p.c, r = Random(semilla), f = faldaDuna, h = -alto;
  final cuerpo = Path()
    ..moveTo(-f, 2)
    ..cubicTo(-f * .45, 2, -f * .5, h, 0, h)
    ..lineTo(w, h)
    ..cubicTo(w + f * .5, h, w + f * .45, 2, w + f, 2)
    ..close();
  final b = cuerpo.getBounds();
  c.drawPath(cuerpo, Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, [p.tono(arenaLuz, 1.08), p.tono(arenaMedia), p.tono(arenaSombra, .95)], const [0, .45, 1]));
  // La ladera de la izquierda queda en sombra (el sol se pone a la derecha).
  final sombra = Path()
    ..moveTo(-f, 2)
    ..cubicTo(-f * .45, 2, -f * .5, h, 0, h)
    ..cubicTo(w * .12, h + alto * .4, w * .02, h + alto * .8, w * .2, 2)
    ..close();
  c.drawPath(sombra, Paint()..shader = Gradient.linear(Offset(-f, 0), Offset(w * .2, 0), [p.tono(arenaSombra, .75), p.tono(arenaSombra, 1.02)]));
  c.drawPath(
    Path()
      ..moveTo(0, h)
      ..cubicTo(w * .12, h + alto * .4, w * .02, h + alto * .8, w * .2, 2),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0x667a2a1a),
  );
  // Ondas que deja el viento.
  final onda = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round;
  for (var k = 0; k < (w / 18).ceil() + 6; k++) {
    final x = -f * .5 + r.nextDouble() * (w + f), y = h + 10 + r.nextDouble() * (alto - 18);
    final l = 18 + r.nextDouble() * 26;
    onda.color = Color.fromRGBO(120, 50, 40, .16 + r.nextDouble() * .1);
    c.drawPath(Path()
      ..moveTo(x - l, y + 3)
      ..quadraticBezierTo(x, y - 4, x + l, y + 2), onda);
    onda.color = Color.fromRGBO(255, 240, 210, .35);
    c.drawPath(Path()
      ..moveTo(x - l, y + 1)
      ..quadraticBezierTo(x, y - 6, x + l, y), onda);
  }
  // Brillo en la cresta.
  c.drawLine(Offset(4, h + 1.5), Offset(w - 4, h + 1.5), Paint()
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xaafff4d8));
}

/// Árbol seco del desierto, retorcido y sin hojas. La rama de la izquierda llega a (-100, -205),
/// donde se cuelga la serpiente.
void dibujarArbolSeco(Pincel p, int semilla) {
  final r = Random(semilla);
  const madera = 0x8a6a58;
  void rama(Offset a, double ang, double largo, double grueso, int nivel) {
    final b = a + Offset(cos(ang), sin(ang)) * largo;
    final md = Offset.lerp(a, b, .5)! + Offset((r.nextDouble() - .5) * largo * .25, (r.nextDouble() - .5) * largo * .2);
    p.rama(a, md, grueso, grueso * .85, madera);
    p.rama(md, b, grueso * .85, grueso * .6, madera);
    if (nivel <= 0 || grueso < 2) return;
    final n = 2 + r.nextInt(2);
    for (var k = 0; k < n; k++) {
      rama(b, ang + (k - (n - 1) / 2) * .62 + (r.nextDouble() - .5) * .3, largo * (.55 + r.nextDouble() * .2), grueso * .6, nivel - 1);
    }
  }

  // Raíces que asoman de la arena.
  for (final d in [-1.0, 1.0]) {
    p.rama(const Offset(0, -6), Offset(d * 46, 4), 9, 3, madera);
  }
  p.rama(const Offset(0, 4), const Offset(-8, -120), 17, 13, madera);
  p.rama(const Offset(-8, -120), const Offset(6, -170), 13, 10, madera);
  // La rama de la serpiente, hacia la izquierda.
  p.rama(const Offset(-6, -140), const Offset(-60, -190), 9, 7, madera);
  p.rama(const Offset(-60, -190), const Offset(-112, -205), 7, 4, madera);
  rama(const Offset(-112, -205), pi + .4, 50, 4, 1);
  rama(const Offset(-60, -190), -pi / 2 - .5, 60, 5, 2);
  // La copa seca, hacia arriba y a la derecha.
  rama(const Offset(6, -170), -pi / 2 + .5, 90, 9, 3);
  rama(const Offset(6, -170), -pi / 2 - .3, 80, 8, 3);
  rama(const Offset(-4, -110), -.35, 90, 8, 2);
  // Vetas claras del tronco.
  for (var k = 0; k < 5; k++) {
    final y = -20.0 - k * 24;
    p.linea(Offset(-6 + k % 2 * 4, y), Offset(-2 + k % 2 * 4, y - 18), 1.4, const Color(0x55fff0d8));
  }
}

/// Cardón (columna con brazos) o tuna (pencas redondas), del adorno. [flor]: florecido.
void dibujarCactus(Pincel p, int tipo, {bool flor = true}) {
  const verde = 0x4f9a70;
  final c = p.c;
  void columna(double x, double y0, double y1, double g) {
    final rr = RRect.fromRectAndRadius(Rect.fromLTRB(x - g, y1, x + g, y0), Radius.circular(g));
    c.drawRRect(rr, Paint()..shader = Gradient.linear(Offset(x - g, 0), Offset(x + g, 0), [p.tono(verde, .7), p.tono(verde, 1.25), p.tono(verde, .55)], const [0, .4, 1]));
    for (var k = -1; k <= 1; k++) {
      c.drawLine(Offset(x + k * g * .5, y1 + g), Offset(x + k * g * .5, y0), Paint()
        ..strokeWidth = 1.2
        ..color = const Color(0x44103020));
    }
    for (var y = y1 + 8; y < y0 - 4; y += 11) {
      c.drawCircle(Offset(x - g * .25, y), .9, Paint()..color = const Color(0xccfff8e0));
      c.drawCircle(Offset(x + g * .5, y + 5), .9, Paint()..color = const Color(0xccfff8e0));
    }
    if (flor) {
      for (var k = 0; k < 5; k++) {
        final a = k / 5 * 2 * pi;
        c.drawOval(Rect.fromCenter(center: Offset(x + cos(a) * 4, y1 - 2 + sin(a) * 2), width: 7, height: 5), Paint()..color = const Color(0xffff5ab0));
      }
      c.drawCircle(Offset(x, y1 - 2), 2.4, Paint()..color = const Color(0xffffe060));
    }
  }

  void brazo(double x, double y, double dx, double alto, double g) {
    final codo = Path()
      ..moveTo(x, y)
      ..quadraticBezierTo(x + dx, y, x + dx, y - g * 1.4);
    c.drawPath(codo, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = g * 2
      ..strokeCap = StrokeCap.round
      ..color = p.tono(verde, .85));
    columna(x + dx, y - g, y - alto, g);
  }

  switch (tipo) {
    case 0:
      columna(0, 0, -200, 13);
      brazo(0, -80, 34, 120, 10);
      brazo(0, -110, -30, 80, 9);
    case 1:
      columna(0, 0, -150, 12);
      brazo(0, -60, -32, 90, 9);
    default:
      // Tuna: pencas ovaladas unas sobre otras.
      for (final (x, y, a) in const [(0.0, -26.0, 0.0), (-22.0, -60.0, -.4), (20.0, -64.0, .35), (-4.0, -96.0, .1)]) {
        c.save();
        c.translate(x, y);
        c.rotate(a);
        p.bola(0, 0, 20, 27, verde);
        for (var k = 0; k < 6; k++) {
          c.drawCircle(Offset(-9 + k % 3 * 9.0, -12 + k ~/ 3 * 16.0), 1, Paint()..color = const Color(0xccfff8e0));
        }
        if (flor) c.drawCircle(const Offset(0, -27), 4, Paint()..color = const Color(0xffffc030));
        c.restore();
      }
  }
}

/// Piedra arenisca (bloque sólido de 70 × 62 desde 0 hasta -62).
void dibujarPiedraArenisca(Pincel p) {
  final c = p.c;
  final o = Path()
    ..moveTo(-4, 2)
    ..lineTo(-2, -40)
    ..quadraticBezierTo(4, -64, 30, -64)
    ..quadraticBezierTo(66, -66, 72, -40)
    ..lineTo(74, 2)
    ..close();
  p.camino(o, 0xc87a52, vert: true, a: 1.25, z: .7);
  for (var k = 0; k < 4; k++) {
    c.drawLine(Offset(2, -14.0 - k * 12), Offset(68, -12.0 - k * 12 + (k.isEven ? 3 : -2)), Paint()
      ..strokeWidth = 1.6
      ..color = const Color(0x40602010));
  }
  c.drawPath(Path()
    ..moveTo(4, -44)
    ..quadraticBezierTo(10, -62, 32, -62), Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round
    ..color = const Color(0x88ffe8c8));
}

/// Tronco seco tirado en la arena: se pisa por arriba (a [w] de largo, tope en -44).
void dibujarTroncoSeco(Pincel p, double w) {
  final c = p.c;
  final rr = RRect.fromRectAndRadius(Rect.fromLTWH(0, -44, w, 40), const Radius.circular(20));
  c.drawRRect(rr, Paint()..shader = Gradient.linear(const Offset(0, -44), const Offset(0, -4), [p.tono(0xb89a80, 1.2), p.tono(0x8a6a58), p.tono(0x5a4234)], const [0, .5, 1]));
  for (var k = 0; k < 4; k++) {
    c.drawLine(Offset(18.0 + k * 9, -34.0 + k * 5), Offset(w - 30 - k * 7, -36.0 + k * 6), Paint()
      ..strokeWidth = 1.4
      ..color = const Color(0x553a2418));
  }
  c.drawOval(Rect.fromLTWH(w - 26, -44, 26, 40), Paint()..color = p.tono(0xd8b890));
  for (final rad in [12.0, 7.0, 3.0]) {
    c.drawOval(Rect.fromCenter(center: Offset(w - 13, -24), width: rad * 1.3, height: rad * 2.6), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x667a5030));
  }
  p.rama(Offset(w * .35, -40), Offset(w * .3, -70), 4, 2, 0x8a6a58);
}

/// Piedra plana dentro del agua (islote de [w] de largo, tope en -18).
void dibujarIslote(Pincel p, double w) {
  final o = Path()
    ..moveTo(-6, 12)
    ..quadraticBezierTo(-4, -18, w * .3, -18)
    ..lineTo(w * .7, -19)
    ..quadraticBezierTo(w + 6, -18, w + 6, 12)
    ..close();
  p.camino(o, 0x9a8070, vert: true, a: 1.3, z: .6);
  p.c.drawLine(Offset(w * .2, -16), Offset(w * .8, -17), Paint()
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round
    ..color = const Color(0x88fff0e0));
}

/// Colores de los peces de mosaico (cuerpo, segundo tono, aleta).
const coloresPez = [
  (0xff7a1e, 0xffc23a, 0x2a8ad8),
  (0x1e9ad8, 0x6ae0ff, 0xff5a8a),
  (0x2ab870, 0xa8f060, 0xffa020),
  (0xd83aa8, 0xff90d8, 0x40d8d0),
];

/// Escultura de pez de mosaico sobre su pedestal, mirando a la derecha. El lomo (donde se
/// pisa) va de 0 a [w] en y = 0; el pedestal baja [alto] hasta el piso.
void dibujarPezMosaico(Pincel p, double w, double alto, int k) {
  final c = p.c;
  final (k1, k2, k3) = coloresPez[k % coloresPez.length];
  // Pedestal de concreto con mosaico azul.
  final ped = Rect.fromLTRB(w * .32, 60, w * .68, alto);
  p.caja(ped.left, ped.top, ped.width, ped.height, 0xd8d0c8, a: 1.2, z: .7);
  for (var y = ped.top + 8; y < ped.bottom - 6; y += 12) {
    for (var x = ped.left + 4; x < ped.right - 6; x += 12) {
      c.drawRect(Rect.fromLTWH(x, y, 9, 9), Paint()..color = p.tono((x + y).round() % 3 == 0 ? 0x3a7ad8 : 0x5aa8e8, .9));
    }
  }
  p.caja(ped.left - 10, alto - 14, ped.width + 20, 14, 0xb8b0a8);
  // El pez, arqueado, como saltando.
  final cuerpo = Path()
    ..moveTo(-8, 34)
    ..cubicTo(w * .1, -6, w * .7, -14, w * .92, 30)
    ..cubicTo(w * .78, 76, w * .2, 82, -8, 34)
    ..close();
  final cola = Path()
    ..moveTo(4, 36)
    ..lineTo(-58, -4)
    ..quadraticBezierTo(-44, 36, -60, 78)
    ..close();
  final aleta = Path()
    ..moveTo(w * .35, 4)
    ..quadraticBezierTo(w * .45, -40, w * .7, -18)
    ..lineTo(w * .62, 10)
    ..close();
  void mosaico(Path forma, int a, int b, double t) {
    c.save();
    c.clipPath(forma);
    final bb = forma.getBounds();
    c.drawRect(bb, Paint()..color = const Color(0xfff2eee4));
    final r = Random(k * 7 + a);
    for (var y = bb.top; y < bb.bottom; y += t) {
      for (var x = bb.left + (y ~/ t).isEven.hashCode % 2 * t * .5; x < bb.right; x += t) {
        final u = r.nextDouble();
        final col = u < .55 ? a : u < .85 ? b : 0xfff4d8;
        c.drawRect(Rect.fromLTWH(x + .8, y + .8, t - 1.6, t - 1.6), Paint()..color = p.tono(col, .85 + r.nextDouble() * .3));
      }
    }
    // Volumen: luz arriba, sombra abajo.
    c.drawRect(bb, Paint()..shader = Gradient.linear(bb.topCenter, bb.bottomCenter, const [Color(0x40ffffff), Color(0x00ffffff), Color(0x50200810)], const [0, .45, 1]));
    c.restore();
  }

  mosaico(cola, k3, k2, 9);
  mosaico(aleta, k3, k1, 8);
  mosaico(cuerpo, k1, k2, 8);
  // Escamas grandes y el ojo.
  for (var n = 0; n < 4; n++) {
    c.drawArc(Rect.fromCenter(center: Offset(w * (.3 + n * .13), 36), width: 30, height: 40), -pi / 2, pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = p.tono(k2, .7));
  }
  c.drawCircle(Offset(w * .78, 24), 10, Paint()..color = const Color(0xfffffff4));
  c.drawCircle(Offset(w * .8, 24), 5.5, Paint()..color = const Color(0xff10141c));
  c.drawCircle(Offset(w * .81, 22), 2, Paint()..color = const Color(0xffffffff));
  c.drawPath(cuerpo, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = const Color(0x66301810));
}

/// El rústico (todoterreno) visto de frente, como viene por la carretera. Mide ~150 de ancho y
/// ~120 de alto con las ruedas en y = 0. [faros]: qué tanto alumbran (de noche, más).
void dibujarRustico(Pincel p, {double faros = 1}) {
  final c = p.c;
  // Ruedas.
  for (final x in [-58.0, 58.0]) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, -16), width: 30, height: 36), const Radius.circular(8)), Paint()..color = const Color(0xff16161a));
  }
  // Carrocería.
  p.caja(-74, -78, 148, 54, 0xd84a2a, vert: true, a: 1.2, z: .7, rad: 8);
  // Cabina y parabrisas.
  final cab = Path()
    ..moveTo(-62, -78)
    ..lineTo(-52, -122)
    ..lineTo(52, -122)
    ..lineTo(62, -78)
    ..close();
  p.camino(cab, 0xd84a2a, vert: true, a: 1.1, z: .85);
  final vidrio = Path()
    ..moveTo(-52, -82)
    ..lineTo(-45, -116)
    ..lineTo(45, -116)
    ..lineTo(52, -82)
    ..close();
  c.drawPath(vidrio, Paint()..shader = Gradient.linear(const Offset(0, -116), const Offset(0, -82), const [Color(0xff9ad8ff), Color(0xff2a4a78)]));
  c.drawLine(const Offset(-30, -112), const Offset(-14, -86), Paint()
    ..strokeWidth = 5
    ..color = const Color(0x55ffffff));
  // Parrilla de techo con equipaje.
  p.caja(-50, -132, 100, 8, 0x3a3a40);
  p.caja(-34, -146, 44, 14, 0x8a6a3a, rad: 3);
  // Parrilla, defensa y faros.
  p.caja(-34, -70, 68, 30, 0x2a2a30, rad: 4);
  for (var k = 0; k < 5; k++) {
    c.drawLine(Offset(-28.0 + k * 14, -66), Offset(-28.0 + k * 14, -44), Paint()
      ..strokeWidth = 3
      ..color = const Color(0xff8a8a94));
  }
  p.caja(-80, -34, 160, 12, 0x9a9aa4, rad: 4);
  for (final x in [-54.0, 54.0]) {
    c.drawCircle(Offset(x, -56), 14, Paint()..color = const Color(0xffc8c8d0));
    c.drawCircle(Offset(x, -56), 10, Paint()..color = Color.lerp(const Color(0xfffff0c0), const Color(0xffffffff), faros)!);
  }
}

/// Una florecita del desierto: [k] elige el color. Tallo de [alto] hasta la flor.
const coloresFlor = [0xff3aa0, 0xffd23a, 0x3ae0ff, 0xb05aff, 0xff7a30, 0xff5a6a];

void dibujarFlor(Canvas c, int k, double alto) {
  final col = Color(coloresFlor[k % coloresFlor.length] | 0xff000000);
  c.drawLine(Offset.zero, Offset(0, -alto), Paint()
    ..strokeWidth = 2
    ..color = const Color(0xff3a9a3a));
  c.drawOval(Rect.fromCenter(center: Offset(-5, -alto * .45), width: 10, height: 5), Paint()..color = const Color(0xff4ab84a));
  for (var n = 0; n < 5; n++) {
    final a = n / 5 * 2 * pi + k;
    c.drawOval(Rect.fromCenter(center: Offset(cos(a) * 5, -alto + sin(a) * 5), width: 8, height: 8), Paint()..color = col);
  }
  c.drawCircle(Offset(0, -alto), 3, Paint()..color = const Color(0xfffff2a0));
}

/// El letrero de zona protegida, ya clavado: dos postes y el tablero (tope en ~-250).
void dibujarLetrero(Pincel p) {
  final c = p.c;
  for (final x in [-70.0, 70.0]) {
    p.caja(x - 6, -170, 12, 172, 0x8a5a30, a: 1.3, z: .6);
  }
  const tab = Rect.fromLTRB(-108, -262, 108, -128);
  c.drawRRect(RRect.fromRectAndRadius(tab.inflate(6), const Radius.circular(8)), Paint()..color = const Color(0xff1e6a3a));
  c.drawRRect(RRect.fromRectAndRadius(tab, const Radius.circular(5)), Paint()..color = const Color(0xfffcfaf0));
  c.drawRect(Rect.fromLTRB(tab.left, tab.top, tab.right, tab.top + 46), Paint()..color = const Color(0xff2a8a4a));
  void linea(String t, double y, double tam, Color k, {FontWeight peso = FontWeight.w900}) {
    final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: tam))
      ..pushStyle(TextStyle(color: k, fontFamily: 'Segoe UI', fontSize: tam, fontWeight: peso))
      ..addText(t);
    final g = b.build()..layout(const ParagraphConstraints(width: 210));
    c.drawParagraph(g, Offset(-105, y));
  }

  linea('ÁREA BAJO RÉGIMEN DE', -259, 13, const Color(0xffffffff));
  linea('PROTECCIÓN ESPECIAL', -241, 15, const Color(0xffffe860));
  linea('Se prohíbe:', -209, 14, const Color(0xffc02a2a));
  linea('• Botar basura', -191, 13, const Color(0xff203028), peso: FontWeight.w700);
  linea('• Encender fogatas', -174, 13, const Color(0xff203028), peso: FontWeight.w700);
  linea('• Vehículos rústicos', -157, 13, const Color(0xff203028), peso: FontWeight.w700);
  // Un cactus pintado en la esquina.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-100, -150, 7, 18), const Radius.circular(3)), Paint()..color = const Color(0xff2a8a4a));
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-106, -146, 5, 9), const Radius.circular(2)), Paint()..color = const Color(0xff2a8a4a));
}

/// Cardenal (el cardenalito coriano), mirando a la derecha, de ~70 de largo. [ala] de 0 a 1.
void dibujarCardenal(Pincel p, double ala, {bool pica = false}) {
  final c = p.c;
  const rojo = 0xe8282a;
  // Cola.
  p.poli(const [Offset(-14, -4), Offset(-44, 6), Offset(-40, -4), Offset(-46, -12)], 0xa81820);
  // Cuerpo y cabeza con su copete.
  p.bola(0, 0, 22, 15, rojo);
  p.bola(18, -10, 12, 11, rojo);
  p.poli(const [Offset(12, -18), Offset(8, -34), Offset(20, -20)], 0xff3a30);
  p.poli(const [Offset(16, -19), Offset(16, -32), Offset(24, -20)], 0xe8282a);
  // Antifaz negro y pico.
  c.drawOval(const Rect.fromLTWH(20, -15, 12, 9), Paint()..color = const Color(0xff1a1010));
  p.poli(const [Offset(28, -12), Offset(40, -8), Offset(28, -4)], 0xffa030);
  c.drawCircle(const Offset(24, -12), 1.8, Paint()..color = const Color(0xffffffff));
  // Ala que bate.
  final e = pica ? .25 : ala;
  c.save();
  c.translate(-2, -6);
  c.scale(1, -1 + 2 * e);
  p.poli(const [Offset(-4, 0), Offset(-26, -24), Offset(-6, -26), Offset(12, -2)], 0xc01e24);
  c.restore();
  if (pica) c.drawCircle(const Offset(0, -2), 26, Paint()..color = const Color(0x22ff4040));
}

/// Lagarto del oasis, mirando a la derecha, patas en y = 0, ~160 de largo. [paso]: fase de
/// la caminata; [boca] abierta de 0 a 1.
void dibujarLagarto(Pincel p, double paso, double boca) {
  final c = p.c;
  const piel = 0x3aa878;
  // Cola larga que se mece.
  final cola = Path()
    ..moveTo(-30, -16)
    ..quadraticBezierTo(-70, -10 + sin(paso) * 6, -100, -4 + sin(paso + 1) * 10)
    ..lineTo(-98, 0 + sin(paso + 1) * 10)
    ..quadraticBezierTo(-66, -2, -30, -6)
    ..close();
  p.camino(cola, piel, vert: true);
  // Patas.
  for (final (x, f) in const [(-22.0, 0.0), (22.0, pi)]) {
    final s = sin(paso + f) * 8;
    p.linea(Offset(x, -12), Offset(x + s, 0), 6, p.tono(piel, .7));
    p.linea(Offset(x + 4, -12), Offset(x + 4 - s, 0), 6, p.tono(piel, .9));
  }
  // Cuerpo con manchas doradas mágicas.
  p.bola(0, -16, 36, 12, piel);
  for (var k = 0; k < 6; k++) {
    c.drawCircle(Offset(-26.0 + k * 10, -22.0 + (k % 2) * 6), 2.6, Paint()..color = const Color(0xffffd84a));
  }
  // Cabeza y mandíbula.
  c.save();
  c.translate(34, -18);
  p.bola(10, 0, 18, 9, piel);
  c.save();
  c.rotate(boca * .5);
  p.poli(const [Offset(0, 2), Offset(26, 3), Offset(0, 8)], 0x2a8860);
  c.restore();
  if (boca > .2) c.drawCircle(const Offset(10, 4), 3 * boca, Paint()..color = const Color(0xffff6a7a));
  c.drawCircle(const Offset(14, -4), 3.4, Paint()..color = const Color(0xffffe860));
  c.drawCircle(const Offset(15, -4), 1.8, Paint()..color = const Color(0xff101010));
  c.restore();
}

/// Serpiente que sale de la arena: [u] de 0 (enterrada) a 1 (afuera del todo), mirando a la
/// derecha. Coral de anillos rojos, negros y amarillos.
void dibujarCulebra(Pincel p, double u, double t, double boca) {
  final c = p.c;
  final alto = 82 * u;
  if (alto < 2) return;
  final puntos = <Offset>[
    for (var k = 0; k <= 12; k++)
      Offset(sin(k / 12 * pi * 1.6 + t * 4) * 10 * (1 - k / 12) + k / 12 * 16, -alto * k / 12),
  ];
  for (var k = 0; k < puntos.length - 1; k++) {
    final col = const [0xe83a2a, 0x1a1418, 0xffd040, 0x1a1418][k % 4];
    p.linea(puntos[k], puntos[k + 1], 14 - k * .35, p.tono(col));
  }
  // Cabeza.
  final h = puntos.last;
  c.save();
  c.translate(h.dx, h.dy);
  p.bola(8, 0, 13, 9, 0xe83a2a);
  c.save();
  c.translate(8, 3);
  c.rotate(boca * .6);
  p.poli(const [Offset(0, 0), Offset(14, 2), Offset(0, 6)], 0xc02a20);
  c.restore();
  if (boca > .5) p.linea(const Offset(20, 2), const Offset(30, 6), 1.6, const Color(0xffff3a6a));
  c.drawCircle(const Offset(12, -3), 2.6, Paint()..color = const Color(0xffffe860));
  c.drawCircle(const Offset(12.6, -3), 1.3, Paint()..color = const Color(0xff101010));
  c.restore();
}

/// El Escorpión Fantasma, mirando a la derecha, patas en y = 0, ~130 de largo. Su caparazón
/// brilla como los escorpiones bajo la luna. [paso]: fase de las patas; [cola] de 0 (curvada
/// sobre el lomo) a 1 (estirada para escupir); [furia]: brilla en rojo.
void dibujarEscorpion(Pincel p, {double paso = 0, double cola = 0, double pinzas = 0, bool furia = false, double brillo = 1}) {
  final c = p.c;
  final caparazon = furia ? 0x8a2a6a : 0x3a4ab8, luz = furia ? const Color(0xffff60c0) : const Color(0xff60fff0);
  // Patas (cuatro de cada lado, la de atrás más oscura).
  for (final lejos in [true, false]) {
    for (var k = 0; k < 4; k++) {
      final x = -24.0 + k * 13, f = paso + k * 1.3 + (lejos ? pi : 0);
      final pie = Offset(x - 10 + sin(f) * 8, 0), rod = Offset(x - 4 + sin(f) * 4, -22 - cos(f).abs() * 4);
      final k1 = p.tono(caparazon, lejos ? .5 : .8);
      p.linea(Offset(x, -14), rod, 4, k1);
      p.linea(rod, pie, 3, k1);
    }
  }
  // Cola: seis segmentos que se arquean sobre el lomo y el aguijón.
  var o = const Offset(-30, -18);
  var a = pi + .9 - cola * .7;
  final segs = <Offset>[o];
  for (var k = 0; k < 6; k++) {
    a += .55 - cola * .3;
    o += Offset(cos(a), sin(a)) * (14 - k * .6);
    segs.add(o);
  }
  for (var k = 0; k < segs.length - 1; k++) {
    p.bola((segs[k].dx + segs[k + 1].dx) / 2, (segs[k].dy + segs[k + 1].dy) / 2, 8.5 - k * .5, 7.5 - k * .4, caparazon);
  }
  final punta = segs.last, dir = segs.last - segs[segs.length - 2];
  final u = dir / dir.distance;
  p.poli([punta + Offset(-u.dy, u.dx) * 6, punta + u * 18, punta - Offset(-u.dy, u.dx) * 6], 0xffd040);
  c.drawCircle(punta + u * 16, 6 * brillo, Paint()
    ..color = luz.withValues(alpha: .7)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
  // Cuerpo segmentado.
  p.bola(0, -16, 34, 13, caparazon);
  for (var k = 0; k < 4; k++) {
    c.drawArc(Rect.fromCenter(center: Offset(-18.0 + k * 11, -16), width: 14, height: 26), -pi / 2, pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = luz.withValues(alpha: .55 * brillo));
  }
  // Pinzas.
  for (final lejos in [true, false]) {
    final dy = lejos ? -4.0 : 4.0, ab = pinzas * .5 + (lejos ? .2 : 0);
    final k1 = lejos ? .6 : 1.0;
    p.linea(Offset(26, -16 + dy), Offset(44, -26 + dy), 6, p.tono(caparazon, .8 * k1));
    c.save();
    c.translate(48, -28 + dy);
    p.bola(4, 0, 10, 7, caparazon);
    c.save();
    c.rotate(-.3 - ab);
    p.poli(const [Offset(8, -2), Offset(24, -6), Offset(10, 2)], 0x2a3aa0);
    c.restore();
    c.save();
    c.rotate(.3 + ab);
    p.poli(const [Offset(8, 2), Offset(22, 6), Offset(10, -2)], 0x2a3aa0);
    c.restore();
    c.restore();
  }
  // Ojos que brillan.
  for (final x in [18.0, 23.0]) {
    c.drawCircle(Offset(x, -26), 2.4, Paint()..color = luz);
  }
}

/// Colores de una cordillera de dunas: cara con sol, ladera, sombra y bruma de la lejanía.
class TonosDuna {
  const TonosDuna(this.luz, this.media, this.sombra, this.honda, this.bruma, this.niebla);
  final int luz, media, sombra, honda, bruma;

  /// Cuánto se mezcla con la bruma (0 = nítida y cerca, 1 = perdida a lo lejos).
  final double niebla;
}

/// Una cordillera de dunas en relieve, de [ancho] (se repite sin costura) y hasta [alto] sobre
/// la base (y = 0). Cada duna tiene su cara al sol (a la derecha, donde se pone), la ladera de
/// sombra con su borde marcado, la cresta encendida y las ondas del viento. Va en dos filas:
/// la de atrás más pequeña y brumosa, para que tenga fondo.
void dibujarCordillera(Canvas c, double ancho, double alto, int semilla, TonosDuna t, {int dunas = 7}) {
  final r = Random(semilla);
  Color k(int v, double f) {
    final base = Color(v | 0xff000000), b = Color(t.bruma | 0xff000000);
    final con = f <= 1 ? Color.lerp(const Color(0xff000000), base, f)! : Color.lerp(base, const Color(0xffffffff), f - 1)!;
    return Color.lerp(con, b, t.niebla)!;
  }

  void duna(double cx, double h, double wl, double wr, double niebla) {
    final pico = Offset(cx, -h);
    final izq = cx - wl, der = cx + wr;
    final silueta = Path()
      ..moveTo(izq, 2)
      ..cubicTo(izq + wl * .55, 2, cx - wl * .35, -h * .98, pico.dx, pico.dy)
      ..cubicTo(cx + wr * .25, -h * .9, der - wr * .5, 2, der, 2)
      ..close();
    final bb = silueta.getBounds();
    Color m(int v, double f) => Color.lerp(k(v, f), Color(t.bruma | 0xff000000), niebla)!;
    // La cara al sol: degradado de la cresta a la base.
    c.drawPath(silueta, Paint()..shader = Gradient.linear(Offset(0, -h), const Offset(0, 2), [m(t.luz, 1.05), m(t.media, 1), m(t.sombra, .95)], const [0, .55, 1]));
    // La ladera de sombra: del pico baja curvándose hasta la base, a la izquierda.
    final sombra = Path()
      ..moveTo(izq, 2)
      ..cubicTo(izq + wl * .55, 2, cx - wl * .35, -h * .98, pico.dx, pico.dy)
      ..cubicTo(cx - wl * .05, -h * .55, cx - wl * .32, -h * .12, cx - wl * .2, 2)
      ..close();
    c.drawPath(sombra, Paint()..shader = Gradient.linear(Offset(izq, 0), Offset(cx, 0), [m(t.honda, .9), m(t.sombra, 1)]));
    // Borde de la sombra: una línea oscura fina que marca el filo.
    c.drawPath(
      Path()
        ..moveTo(pico.dx, pico.dy)
        ..cubicTo(cx - wl * .05, -h * .55, cx - wl * .32, -h * .12, cx - wl * .2, 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = m(t.honda, .7).withValues(alpha: .6),
    );
    // Ondas del viento en la cara al sol.
    final onda = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    for (var q = 0; q < (wr / 22).round() + 3; q++) {
      final u = r.nextDouble(), v = .15 + r.nextDouble() * .8;
      final x = cx - wl * .1 + u * wr * .9, y = -h * (1 - v) * (1 - u * .7);
      final l = 10 + r.nextDouble() * 20 * (1 - niebla);
      onda.color = m(t.sombra, .8).withValues(alpha: .35);
      c.drawPath(Path()
        ..moveTo(x - l, y + 2)
        ..quadraticBezierTo(x, y - 3, x + l, y + 3), onda);
      onda.color = m(t.luz, 1.15).withValues(alpha: .4);
      c.drawPath(Path()
        ..moveTo(x - l, y)
        ..quadraticBezierTo(x, y - 5, x + l, y + 1), onda);
    }
    // La cresta encendida por el sol, del pico hacia la derecha.
    c.drawPath(
      Path()
        ..moveTo(pico.dx - 2, pico.dy + 1)
        ..cubicTo(cx + wr * .25, -h * .9, der - wr * .55, -h * .25, der - wr * .35, -h * .1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = Color.lerp(const Color(0xfffff0c8), Color(t.bruma | 0xff000000), t.niebla + niebla * .6)!.withValues(alpha: .75),
    );
    // Bruma al pie: separa una duna de la que tiene delante.
    c.drawRect(Rect.fromLTRB(bb.left, -h * .35, bb.right, 2), Paint()..shader = Gradient.linear(Offset(0, -h * .35), const Offset(0, 2), [Color(t.bruma).withValues(alpha: 0), Color(t.bruma | 0xff000000).withValues(alpha: .28 + niebla * .3)]));
  }

  final fila = <(double, double, double, double, double)>[];
  // Fila de atrás: más baja, más brumosa.
  for (var q = 0; q < dunas + 2; q++) {
    final cx = (q + r.nextDouble() * .6) * ancho / (dunas + 2), h = alto * (.45 + r.nextDouble() * .3);
    fila.add((cx, h, h * (1.6 + r.nextDouble()), h * (2.4 + r.nextDouble() * 1.4), .42));
  }
  // Fila de adelante: grandes, nítidas, con sus caras bien marcadas.
  final delante = <(double, double, double, double, double)>[];
  for (var q = 0; q < dunas; q++) {
    final cx = (q + .3 + r.nextDouble() * .5) * ancho / dunas, h = alto * (.62 + r.nextDouble() * .38);
    delante.add((cx, h, h * (1.4 + r.nextDouble() * .8), h * (2.2 + r.nextDouble() * 1.6), 0));
  }
  for (final grupo in [fila, delante]) {
    for (final (cx, h, wl, wr, n) in grupo) {
      for (final d in [-ancho, 0.0, ancho]) {
        if (cx + d + wr < -10 || cx + d - wl > ancho + 10) continue;
        duna(cx + d, h, wl, wr, n);
      }
    }
  }
}
