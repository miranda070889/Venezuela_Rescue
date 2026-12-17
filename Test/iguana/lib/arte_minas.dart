import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart' show aclarar;
import 'arte_base.dart';
import 'arte_personajes.dart';

/// Lo del mundo 12 (las minas del sur de Bolívar): las ratas armadas, los hermanos Ratazo, las
/// grúas, el carrito de la mina, los vagones de carga, los campamentos de lona, la excavadora,
/// los faroles del túnel, los derrumbes y las pepitas de oro. Todo mira a la derecha con los
/// pies (o las ruedas) en y = 0, salvo la grúa, que viene de frente (mira a la izquierda).

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

// ---------------------------------------------------------------- La rata armada

/// Una rata minera de pie, con gorra de estrella, pañuelo rojo, chaleco roto, canana de balas,
/// correa con bolsillos y fusil. Mide unos 105 de alto.
/// [paso]: fase de la caminata (con [corre] de 0 a 1); [apunta]: de 0 (fusil terciado) a 1
/// (al hombro, apuntando al frente); [fogonazo]: el disparo; [jefe]: uno de los hermanos
/// Ratazo (pelo más oscuro, ojos rojos, diente de oro y una cicatriz).
void dibujarRataMinera(Pincel p, {double paso = 0, double corre = 0, double apunta = 0, double fogonazo = 0, double boca = 0, bool jefe = false, bool muerta = false, double t = 0}) {
  final c = p.c;
  final pelo = jefe ? 0x3a3236 : 0x5e544c, peloOsc = jefe ? 0x221c20 : 0x3a322e, panza = jefe ? 0x6a5e5a : 0x948676;
  const rosa = 0xe8a49c, chaleco = 0x7c7a4a, chalecoOsc = 0x54532e, cuero = 0x6a4428;
  final respira = sin(t * 3) * 1.2;
  // Cola: larga, rosada, en curva, con anillos.
  final cola = Path()
    ..moveTo(-18, -30)
    ..cubicTo(-52, -26, -60, -2 + sin(t * 2.4) * 4, -96, -10 + sin(t * 2.4 + 1) * 8);
  c.drawPath(cola, _trazo(p.tono(Pincelito.oscuro(rosa, .7)), 7.5));
  c.drawPath(cola, _trazo(p.tono(rosa), 5));
  for (final m in cola.computeMetrics()) {
    for (var d = 10.0; d < m.length - 6; d += 7) {
      final o = m.getTangentForOffset(d)!;
      final n = Offset(-o.vector.dy, o.vector.dx) * (2.6 * (1 - d / m.length) + .6);
      c.drawLine(o.position - n, o.position + n, _trazo(p.tono(0xb87068).withValues(alpha: .6), .8));
    }
  }
  // Piernas: la de atrás más oscura. Patas rosadas y largas, con dedos.
  for (final (k, d) in [(0, pi), (1, 0.0)]) {
    final f = paso + d, atras = k == 0;
    final cad = Offset(atras ? -8 : 4, -30);
    final rod = cad + Offset(sin(f) * 9 * corre + 6, 15);
    final pie = Offset(rod.dx - 4 + sin(f) * 6 * corre, -4 - max(0.0, sin(f + 1.2)) * 9 * corre);
    miembro(p, cad, rod, 11, 8, atras ? peloOsc : pelo);
    miembro(p, rod, pie, 6, 4.4, atras ? Pincelito.oscuro(rosa, .7) : Pincelito.oscuro(rosa, .85));
    p.bola(pie.dx + 9, pie.dy + 1.4, 13, 4, atras ? Pincelito.oscuro(rosa, .72) : rosa);
    for (var q = 0; q < 3; q++) {
      c.drawLine(Offset(pie.dx + 14 + q * 2.4, pie.dy + 1), Offset(pie.dx + 21 + q * 1.8, pie.dy + 3.6), _trazo(p.tono(0x6a3a36), 1.1));
    }
  }
  // El cuerpo, inclinado hacia adelante.
  c.save();
  c.translate(0, -30);
  c.rotate(muerta ? 0 : .12 + corre * .1);
  c.translate(0, 30);
  final cuerpo = Rect.fromCenter(center: Offset(2, -52 + respira * .3), width: 46, height: 60);
  c.drawOval(cuerpo, Paint()..shader = Gradient.radial(cuerpo.center + const Offset(-6, -10), 40, [p.tono(aclarar(pelo, .18)), p.tono(pelo), p.tono(peloOsc)], const [0, .55, 1]));
  // Panza más clara y peluda.
  c.drawOval(Rect.fromCenter(center: const Offset(12, -44), width: 22, height: 34), Paint()..color = p.tono(panza));
  for (var q = 0; q < 9; q++) {
    final y = -64 + q * 5.0, x = 4 + sin(q * 2.1) * 6;
    c.drawLine(Offset(x, y), Offset(x + 3, y + 5), _trazo(p.tono(peloOsc).withValues(alpha: .5), .9));
  }
  // Pelos sueltos en la espalda.
  for (var q = 0; q < 8; q++) {
    final a = -2.6 + q * .26, o = cuerpo.center + Offset(cos(a) * 22, sin(a) * 29);
    c.drawLine(o, o + Offset(cos(a) * 5 - 2, sin(a) * 5), _trazo(p.tono(peloOsc), 1.2));
  }
  // El chaleco: abierto adelante, con el borde de abajo deshilachado.
  final ch = Path()
    ..moveTo(-20, -74)
    ..quadraticBezierTo(-4, -82, 10, -76)
    ..lineTo(8, -60)
    ..lineTo(14, -34)
    ..lineTo(10, -27)
    ..lineTo(6, -31)
    ..lineTo(1, -25)
    ..lineTo(-4, -30)
    ..lineTo(-10, -24)
    ..lineTo(-15, -29)
    ..lineTo(-22, -26)
    ..quadraticBezierTo(-27, -50, -20, -74)
    ..close();
  c.drawPath(ch, Paint()..shader = Gradient.linear(const Offset(-24, 0), const Offset(14, 0), [p.tono(chalecoOsc), p.tono(chaleco), p.tono(aclarar(chaleco, .15))], const [0, .5, 1]));
  c.drawPath(ch, _trazo(p.tono(0x2e2c18).withValues(alpha: .8), 1));
  // Roturas, costuras y un bolsillo.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-17, -54, 12, 11), const Radius.circular(2)), Paint()..color = p.tono(chalecoOsc));
  c.drawLine(const Offset(-17, -50), const Offset(-5, -50), _trazo(p.tono(0x2e2c18), .8));
  c.drawCircle(const Offset(-6, -40), 2.4, Paint()..color = p.tono(peloOsc));
  c.drawLine(const Offset(-20, -64), const Offset(-12, -62), _trazo(p.tono(0x2e2c18).withValues(alpha: .6), .8));
  // La canana: una banda cruzada llena de balas.
  final can = Path()
    ..moveTo(-16, -76)
    ..quadraticBezierTo(4, -58, 14, -30);
  c.drawPath(can, _trazo(p.tono(0x4a3a22), 8));
  for (final m in can.computeMetrics()) {
    for (var d = 3.0; d < m.length - 2; d += 4.2) {
      final o = m.getTangentForOffset(d)!, n = Offset(-o.vector.dy, o.vector.dx);
      final a = o.position + n * 4.4, b = o.position - n * 1.6;
      c.drawLine(a, b, _trazo(p.tono(0xe0a83a), 2.6));
      c.drawCircle(a, 1.2, Paint()..color = p.tono(0xfff0b0));
    }
  }
  // Correa con bolsillos.
  c.drawRect(const Rect.fromLTWH(-24, -31, 40, 6), Paint()..color = p.tono(cuero));
  c.drawRect(const Rect.fromLTWH(4, -32, 6, 8), Paint()..color = p.tono(0xb0a070));
  for (final x in [-20.0, -9.0]) {
    p.caja(x, -30, 9, 10, chalecoOsc);
    c.drawLine(Offset(x, -27), Offset(x + 9, -27), _trazo(p.tono(0x2e2c18), .8));
  }
  c.restore();

  // La cabeza: hocico largo, nariz rosada, ojo negro y brillante, oreja redonda.
  c.save();
  c.translate(12, -82);
  if (!muerta) c.rotate(-.06 - apunta * .06 + sin(t * 2) * .02);
  final craneo = Rect.fromCenter(center: const Offset(-2, -2), width: 34, height: 28);
  c.drawOval(craneo, Paint()..shader = Gradient.radial(craneo.center + const Offset(-4, -6), 26, [p.tono(aclarar(pelo, .2)), p.tono(pelo), p.tono(peloOsc)], const [0, .6, 1]));
  final hocico = Path()
    ..moveTo(4, -12)
    ..quadraticBezierTo(22, -10, 34, 1)
    ..quadraticBezierTo(30, 8, 18, 8)
    ..quadraticBezierTo(6, 10, 0, 8)
    ..close();
  c.drawPath(hocico, Paint()..shader = Gradient.linear(const Offset(0, -12), const Offset(0, 9), [p.tono(aclarar(pelo, .15)), p.tono(pelo), p.tono(panza)], const [0, .5, 1]));
  // Boca: con [boca] enseña los dientes.
  if (boca > .1) {
    c.drawPath(
      Path()
        ..moveTo(14, 5)
        ..quadraticBezierTo(24, 9 + boca * 4, 31, 4)
        ..quadraticBezierTo(24, 6, 14, 5)
        ..close(),
      Paint()..color = p.tono(0x5a1a1a),
    );
    c.drawRect(const Rect.fromLTWH(27, 3, 3, 5), Paint()..color = p.tono(jefe ? 0xffd040 : 0xfff4d8));
  } else {
    c.drawLine(const Offset(16, 5.5), const Offset(30, 4), _trazo(p.tono(0x3a2422), 1));
    c.drawRect(const Rect.fromLTWH(27, 4.4, 2.6, 3.6), Paint()..color = p.tono(jefe ? 0xffd040 : 0xfff4d8));
  }
  p.bola(35, 0, 4.2, 3.6, 0xe07a86);
  c.drawCircle(const Offset(34, -1.2), 1.1, Paint()..color = const Color(0xaaffffff));
  // Bigotes.
  for (var q = 0; q < 4; q++) {
    c.drawLine(Offset(28, 2 + q * .8), Offset(46 + q * 2, -6 + q * 4.0), _trazo(const Color(0xbbe8e0d8), .6));
  }
  // El ojo.
  if (muerta) {
    for (final s in [1.0, -1.0]) {
      c.drawLine(Offset(10, -6 + s * 3), Offset(16, -6 - s * 3), _trazo(p.tono(0x1a1010), 1.6));
    }
  } else {
    c.drawCircle(const Offset(12, -6), 4.8, Paint()..color = p.tono(jefe ? 0x9a1010 : 0x0c0808));
    if (jefe) p.resplandor(12, -6, 9, const Color(0x66ff3020));
    c.drawCircle(const Offset(13.4, -7.6), 1.6, Paint()..color = const Color(0xffffffff));
    // Ceja de pelo, fruncida: se ve agresiva.
    c.drawLine(const Offset(5, -12.5), const Offset(17, -10), _trazo(p.tono(peloOsc), 2.4));
  }
  if (jefe) {
    // La cicatriz sobre el ojo.
    c.drawLine(const Offset(7, -17), const Offset(18, -1), _trazo(p.tono(0xc07070), 1.4));
  }
  // La oreja.
  p.bola(-12, -14, 9.5, 10, pelo);
  p.bola(-11, -13.4, 6, 6.6, rosa);
  // El pañuelo rojo en el cuello, con las puntas al viento.
  c.restore();
  final nudo = Path()
    ..moveTo(-12, -74)
    ..quadraticBezierTo(4, -64, 20, -72)
    ..lineTo(18, -62)
    ..quadraticBezierTo(8, -52, -2, -60)
    ..quadraticBezierTo(-10, -64, -14, -68)
    ..close();
  c.drawPath(nudo, Paint()..shader = Gradient.linear(const Offset(0, -74), const Offset(0, -54), [p.tono(0xe84a4a), p.tono(0xa82a2e)]));
  for (final (dy, l) in [(0.0, 1.0), (5.0, .8)]) {
    c.drawPath(
      Path()
        ..moveTo(-12, -72 + dy)
        ..quadraticBezierTo(-22, -74 + dy + sin(t * 6 + dy) * 3, -30 * l, -68 + dy + sin(t * 6 + dy) * 4)
        ..lineTo(-14, -66 + dy)
        ..close(),
      Paint()..color = p.tono(0xc83a3e),
    );
  }
  // La gorra con su estrella.
  c.save();
  c.translate(12, -82);
  if (!muerta) c.rotate(-.06 - apunta * .06);
  final gorra = Path()
    ..moveTo(-20, -8)
    ..quadraticBezierTo(-20, -26, 2, -27)
    ..quadraticBezierTo(18, -27, 20, -14)
    ..quadraticBezierTo(28, -12, 30, -8)
    ..quadraticBezierTo(6, -8, -20, -8)
    ..close();
  c.drawPath(gorra, Paint()..shader = Gradient.linear(const Offset(0, -27), const Offset(0, -8), [p.tono(aclarar(chaleco, .2)), p.tono(chaleco), p.tono(chalecoOsc)], const [0, .5, 1]));
  c.drawPath(gorra, _trazo(p.tono(0x2e2c18), .9));
  final estrella = Path();
  for (var q = 0; q < 10; q++) {
    final r = q.isEven ? 4.6 : 2, a = -pi / 2 + q * pi / 5;
    final o = Offset(6 + cos(a) * r, -18 + sin(a) * r);
    q == 0 ? estrella.moveTo(o.dx, o.dy) : estrella.lineTo(o.dx, o.dy);
  }
  c.drawPath(estrella..close(), Paint()..color = p.tono(jefe ? 0xffd040 : 0xd83030));
  c.restore();

  // Los brazos y el fusil: terciado (apunta = 0) o al hombro (apunta = 1).
  final hombro = const Offset(6, -66), giro = -.55 * (1 - apunta) - .04 * apunta;
  final cacha = Offset.lerp(const Offset(6, -46), const Offset(4, -64), apunta)!;
  Offset enFusil(Offset q) => cacha + Offset(q.dx * cos(giro) - q.dy * sin(giro), q.dx * sin(giro) + q.dy * cos(giro));
  // El brazo de atrás sostiene la punta.
  final mano2 = enFusil(const Offset(26, 1));
  miembro(p, const Offset(-6, -66), Offset.lerp(const Offset(-6, -66), mano2, .5)! + const Offset(0, 6), 6, 5, peloOsc);
  miembro(p, Offset.lerp(const Offset(-6, -66), mano2, .5)! + const Offset(0, 6), mano2, 5, 3.6, peloOsc);
  c.save();
  c.translate(cacha.dx, cacha.dy);
  c.rotate(giro);
  // Culata de madera, cajón, cargador y cañón largo.
  c.drawPath(
    Path()
      ..moveTo(-30, 2)
      ..lineTo(-28, 9)
      ..lineTo(-4, 4)
      ..lineTo(-2, -3)
      ..lineTo(-26, -3)
      ..close(),
    Paint()..shader = Gradient.linear(const Offset(0, -3), const Offset(0, 9), [p.tono(0xb07840), p.tono(0x7a4a22)]),
  );
  p.caja(-4, -4.4, 22, 7.4, 0x3a3a40);
  c.drawRect(const Rect.fromLTWH(4, 3, 6, 8), Paint()..color = p.tono(0x2a2a30));
  c.drawRect(const Rect.fromLTWH(14, -2.6, 22, 5), Paint()..color = p.tono(0x8a5a2a));
  c.drawRect(const Rect.fromLTWH(16, -2.2, 46, 2.8), Paint()..color = p.tono(0x2c2c32));
  c.drawRect(const Rect.fromLTWH(58, -3.6, 4, 4.6), Paint()..color = p.tono(0x2c2c32));
  // La correa del fusil, colgando.
  c.drawPath(
    Path()
      ..moveTo(-24, 6)
      ..quadraticBezierTo(0, 24, 24, 2),
    _trazo(p.tono(0x5a3a1c), 1.6),
  );
  if (fogonazo > 0) {
    final f = fogonazo;
    p.resplandor(66, -1, 26 * f, Color.fromRGBO(255, 210, 90, .8 * f));
    final rayo = Path()..moveTo(62, -1);
    for (var q = 0; q < 8; q++) {
      final a = (q - 3.5) * .28, r = q.isEven ? 22 * f : 10 * f;
      rayo.lineTo(64 + cos(a) * r, -1 + sin(a) * r);
    }
    c.drawPath(rayo..close(), Paint()..color = Color.fromRGBO(255, 240, 160, f));
  }
  c.restore();
  // El brazo de adelante, en la empuñadura.
  final mano1 = enFusil(const Offset(0, 3));
  miembro(p, hombro, Offset.lerp(hombro, mano1, .5)! + const Offset(2, 5), 6.4, 5.4, pelo);
  miembro(p, Offset.lerp(hombro, mano1, .5)! + const Offset(2, 5), mano1, 5.4, 4, pelo);
  p.bola(mano1.dx + 2, mano1.dy, 4.4, 3.8, rosa);
  p.bola(mano2.dx + 1, mano2.dy, 4, 3.4, Pincelito.oscuro(rosa, .8));
}

// ---------------------------------------------------------------- La grúa

/// La grúa de oruga que baja por la carretera: viene de frente (mira a la izquierda). Ocupa de
/// x = -118 a 118 y de y = -104 a 0. El brazo va plegado adelante, con el balde abajo; arriba
/// gira el faro de alarma.
void dibujarGrua(Pincel p, {required double t}) {
  final c = p.c;
  const amarillo = 0xf2b21c, osc = 0x2c2a2a;
  // Las orugas.
  final oruga = RRect.fromRectAndRadius(const Rect.fromLTRB(-104, -30, 112, 0), const Radius.circular(15));
  c.drawRRect(oruga, Paint()..color = p.tono(osc));
  for (var x = -100.0; x < 110; x += 12) {
    final dx = (x + t * 95) % 216 - 104;
    c.drawRect(Rect.fromLTWH(dx, -31, 5, 4), Paint()..color = p.tono(0x4a4646));
    c.drawRect(Rect.fromLTWH(dx, -3, 5, 4), Paint()..color = p.tono(0x4a4646));
  }
  for (final x in [-86.0, -50.0, -14.0, 22.0, 58.0, 94.0]) {
    p.bola(x, -15, 11, 11, 0x5a5656);
    c.drawCircle(Offset(x, -15), 4, Paint()..color = p.tono(0x2a2828));
  }
  // Barro en las orugas.
  for (var q = 0; q < 7; q++) {
    c.drawOval(Rect.fromCenter(center: Offset(-96 + q * 32.0, -4 + q % 2 * 3), width: 22, height: 7), Paint()..color = p.tono(0x8a4a24).withValues(alpha: .7));
  }
  // La carrocería y el contrapeso con franjas.
  p.poli(const [Offset(-62, -32), Offset(96, -32), Offset(104, -50), Offset(100, -72), Offset(-50, -72)], amarillo);
  c.save();
  c.clipRect(const Rect.fromLTRB(70, -70, 104, -34));
  for (var x = 50.0; x < 110; x += 12) {
    c.drawPath(Path()..addPolygon([Offset(x, -34), Offset(x + 6, -34), Offset(x + 26, -70), Offset(x + 20, -70)], true), Paint()..color = p.tono(0x1e1c1c));
  }
  c.restore();
  // La cabina con su vidrio y el operador.
  p.poli(const [Offset(-46, -72), Offset(14, -72), Offset(10, -104), Offset(-40, -104)], 0xe0a010);
  c.drawPath(
    Path()..addPolygon(const [Offset(-38, -76), Offset(6, -76), Offset(3, -100), Offset(-33, -100)], true),
    Paint()..shader = Gradient.linear(const Offset(-38, -100), const Offset(6, -76), [p.tono(0x9ad8ff), p.tono(0x3a6a90)]),
  );
  p.bola(-16, -88, 6, 6.6, 0xe8b898);
  p.bola(-16, -93, 7, 4, 0xffd020);
  c.drawLine(const Offset(-34, -98), const Offset(-24, -80), _trazo(const Color(0x66ffffff), 2));
  // El tubo de escape con humo.
  p.caja(30, -96, 6, 26, 0x3a3838);
  for (var q = 0; q < 3; q++) {
    final u = (t * .9 + q / 3) % 1;
    c.drawCircle(Offset(33 + u * 30, -100 - u * 30), 4 + u * 9, Paint()..color = Color.fromRGBO(90, 84, 80, .45 * (1 - u)));
  }
  // El faro de alarma que gira.
  final g = sin(t * 9);
  p.bola(-14, -106, 6, 4, 0xff7a10);
  p.resplandor(-14, -106, 18 + g.abs() * 10, Color.fromRGBO(255, 150, 30, .55 + .3 * g.abs()));
  // El brazo plegado hacia adelante y el balde con tierra.
  miembro(p, const Offset(-44, -58), const Offset(-92, -96), 9, 7, amarillo);
  miembro(p, const Offset(-92, -96), const Offset(-112, -46), 7, 6, amarillo);
  c.drawLine(const Offset(-50, -66), const Offset(-84, -92), _trazo(p.tono(0x8a8a90), 3));
  p.poli(const [Offset(-128, -48), Offset(-100, -50), Offset(-96, -28), Offset(-104, -14), Offset(-126, -16)], 0x5a5450);
  for (var q = 0; q < 4; q++) {
    c.drawLine(Offset(-126 + q * 7.0, -16), Offset(-128 + q * 7.0, -8), _trazo(p.tono(0x8a8a90), 2.6));
  }
  p.bola(-112, -50, 14, 6, 0xa85a2a);
  // Letrero de peligro en la cabina.
  c.drawPath(Path()..addPolygon(const [Offset(30, -66), Offset(44, -40), Offset(16, -40)], true), Paint()..color = p.tono(0xfff040));
  c.drawLine(const Offset(30, -60), const Offset(30, -48), _trazo(p.tono(0x1a1a1a), 2.4));
  c.drawCircle(const Offset(30, -44), 1.4, Paint()..color = p.tono(0x1a1a1a));
}

// ---------------------------------------------------------------- Carritos y vagones

/// El carrito de la mina donde va el jugador: caja de hierro oxidado con remaches, faro al
/// frente y ruedas sobre el riel. Mide de x = -54 a 56 y de y = -80 a 0.
void dibujarCarrito(Pincel p, {required double rueda, bool faro = true}) {
  final c = p.c;
  const oxido = 0x9a4e26;
  final caja = Path()..addPolygon(const [Offset(-54, -80), Offset(56, -80), Offset(46, -18), Offset(-44, -18)], true);
  c.drawPath(caja, Paint()..shader = Gradient.linear(const Offset(0, -80), const Offset(0, -18), [p.tono(aclarar(oxido, .2)), p.tono(oxido), p.tono(Pincelito.oscuro(oxido, .55))], const [0, .5, 1]));
  // Manchas de óxido y el borde de arriba reforzado.
  for (var q = 0; q < 6; q++) {
    c.drawOval(Rect.fromCenter(center: Offset(-38 + q * 15.0, -50 + sin(q * 2.3) * 16), width: 12, height: 7), Paint()..color = p.tono(0x5a2a14).withValues(alpha: .45));
  }
  p.caja(-58, -84, 118, 8, 0x6a6a70);
  for (final x in [-30.0, 0.0, 30.0]) {
    c.drawLine(Offset(x, -78), Offset(x * .86, -20), _trazo(p.tono(0x5a2a14), 3));
  }
  for (var x = -46.0; x <= 48; x += 11.5) {
    c.drawCircle(Offset(x, -80), 1.6, Paint()..color = p.tono(0xc8c8d0));
  }
  if (faro) {
    p.caja(48, -70, 10, 12, 0x3a3a40);
    c.drawCircle(const Offset(58, -64), 4.6, Paint()..color = p.tono(0xfff4b0));
    p.resplandor(58, -64, 16, const Color(0x99fff0a0));
  }
  // Las ruedas de hierro y el eje.
  p.caja(-40, -22, 80, 6, 0x2c2c30);
  for (final x in [-28.0, 28.0]) {
    c.drawCircle(Offset(x, -11), 11, Paint()..color = p.tono(0x3a3a40));
    c.drawCircle(Offset(x, -11), 11, _trazo(p.tono(0x8a8a90), 2));
    for (var q = 0; q < 4; q++) {
      final a = rueda + q * pi / 2;
      c.drawLine(Offset(x, -11), Offset(x + cos(a) * 9, -11 + sin(a) * 9), _trazo(p.tono(0x8a8a90), 2));
    }
    c.drawCircle(Offset(x, -11), 3, Paint()..color = p.tono(0xb0b0b8));
  }
}

/// Un vagón con carga: tierra roja, mineral negro o arena con oro que brilla. Mide [w] de largo.
void dibujarVagonCarga(Pincel p, double w, {int carga = 0, double t = 0}) {
  final c = p.c;
  final col = const [0x8a4a26, 0x2a2626, 0xc89a40][carga];
  p.poli([Offset(-w / 2, -64), Offset(w / 2, -64), Offset(w / 2 - 8, -16), Offset(-w / 2 + 8, -16)], 0x7a3a22);
  for (var x = -w / 2 + 14; x < w / 2 - 10; x += 22) {
    c.drawLine(Offset(x, -62), Offset(x + 2, -18), _trazo(p.tono(0x4a2010), 2.4));
  }
  // El montón que sobresale.
  final m = Path()..moveTo(-w / 2 + 4, -64);
  for (var x = -w / 2 + 4; x <= w / 2 - 4; x += 8) {
    m.lineTo(x, -64 - sin((x + w / 2) / w * pi) * 22 - sin(x * .5) * 2.5);
  }
  m.lineTo(w / 2 - 4, -64);
  c.drawPath(m..close(), Paint()..shader = Gradient.linear(const Offset(0, -88), const Offset(0, -64), [p.tono(aclarar(col, .25)), p.tono(col)]));
  if (carga == 2) {
    for (var q = 0; q < 10; q++) {
      final x = -w / 2 + 12 + (q * 37.3) % (w - 24), y = -66 - sin((x + w / 2) / w * pi) * 16 + (q % 3) * 3;
      final b = (.5 + .5 * sin(t * 5 + q * 1.7)).clamp(0.0, 1.0);
      c.drawCircle(Offset(x, y), 1.6 + b * 1.4, Paint()..color = Color.fromRGBO(255, 240, 160, .5 + b * .5));
    }
  }
  for (final x in [-w / 2 + 22, w / 2 - 22]) {
    c.drawCircle(Offset(x, -9), 9, Paint()..color = p.tono(0x34343a));
    c.drawCircle(Offset(x, -9), 3, Paint()..color = p.tono(0x9a9aa2));
  }
}

/// La volqueta de la mina, de lado, mirando a [dir]. Para la carretera de atrás.
void dibujarVolqueta(Pincel p, {double t = 0}) {
  final c = p.c;
  p.poli(const [Offset(-70, -70), Offset(30, -70), Offset(36, -26), Offset(-66, -26)], 0xe8a020);
  p.bola(-18, -74, 46, 10, 0x9a5028);
  p.poli(const [Offset(36, -66), Offset(62, -66), Offset(72, -44), Offset(72, -26), Offset(36, -26)], 0xd89018);
  c.drawPath(Path()..addPolygon(const [Offset(42, -62), Offset(58, -62), Offset(64, -46), Offset(42, -46)], true), Paint()..color = p.tono(0x7ab8d8));
  for (final x in [-46.0, -18.0, 50.0]) {
    c.drawCircle(Offset(x, -14), 14, Paint()..color = p.tono(0x262628));
    c.drawCircle(Offset(x, -14), 5, Paint()..color = p.tono(0x8a8a8a));
  }
}

// ---------------------------------------------------------------- El campamento

/// Un campamento de mineros: palos, lona negra y azul de techo, ropa tendida, un tanque de
/// agua y unos barriles. [k] cambia los colores. Ocupa unos 380 de ancho.
void dibujarCampamento(Pincel p, int k, {double t = 0}) {
  final c = p.c;
  final r = Random(k * 7 + 3);
  const palo = 0x6a4a2c;
  final lona = const [0x2a3a5a, 0x1e2a3a, 0x24508a][k % 3];
  // Los palos.
  for (final x in [-150.0, -40.0, 70.0, 160.0]) {
    c.drawLine(Offset(x, 0), Offset(x + 2, -138 - (x == -40 || x == 70 ? 26 : 0)), _trazo(p.tono(palo), 6));
  }
  // El techo de lona, con su caída y las arrugas.
  final techo = Path()
    ..moveTo(-176, -110)
    ..lineTo(-40, -168)
    ..lineTo(72, -168)
    ..lineTo(186, -112)
    ..lineTo(180, -98)
    ..quadraticBezierTo(4, -126 + sin(t * 1.4) * 3, -170, -96)
    ..close();
  c.drawPath(techo, Paint()..shader = Gradient.linear(const Offset(0, -168), const Offset(0, -96), [p.tono(aclarar(lona, .25)), p.tono(lona), p.tono(Pincelito.oscuro(lona, .6))], const [0, .5, 1]));
  for (var q = 0; q < 6; q++) {
    final x = -150 + q * 60.0;
    c.drawLine(Offset(x, -100 - (q % 2) * 6), Offset(x + 30, -150), _trazo(const Color(0x22ffffff), 3));
  }
  // La pared de lona azul del fondo, rota en una esquina.
  c.drawPath(
    Path()..addPolygon(const [Offset(-150, -112), Offset(-40, -132), Offset(-40, 0), Offset(-150, 0)], true),
    Paint()..shader = Gradient.linear(const Offset(-150, 0), const Offset(-40, 0), [p.tono(0x1c5aa8), p.tono(0x2a78c8)]),
  );
  c.drawPath(Path()..addPolygon(const [Offset(-150, -30), Offset(-120, 0), Offset(-150, 0)], true), Paint()..color = p.tono(0x5a3a22));
  // La ropa tendida.
  c.drawLine(const Offset(-40, -108), const Offset(160, -100), _trazo(p.tono(0xd8d8d0), 1.2));
  for (var q = 0; q < 7; q++) {
    final x = -30 + q * 27.0, y = -106 + q * 1.1;
    final col = const [0xe83a3a, 0x3aa8e8, 0xf0d040, 0xffffff, 0x3ac870, 0xe870c0, 0x2a50c0][(q + k) % 7];
    final w = 14 + r.nextDouble() * 8, h = 16 + r.nextDouble() * 16;
    final mueve = sin(t * 2.2 + q) * 2;
    c.drawPath(
      Path()..addPolygon([Offset(x, y), Offset(x + w, y), Offset(x + w + mueve, y + h), Offset(x + mueve, y + h)], true),
      Paint()..color = p.tono(col),
    );
  }
  // Un tanque de agua, barriles y una carretilla.
  p.caja(96, -64, 48, 64, 0x2a4ab0);
  c.drawOval(const Rect.fromLTWH(96, -70, 48, 12), Paint()..color = p.tono(0x3a5ac8));
  for (final (x, col) in [(-128.0, 0xd83a2a), (-102.0, 0x2a8ad8)]) {
    p.caja(x, -40, 22, 40, col);
    c.drawLine(Offset(x, -28), Offset(x + 22, -28), _trazo(p.tono(Pincelito.oscuro(col, .6)), 1.6));
  }
  p.poli(const [Offset(20, -34), Offset(66, -34), Offset(60, -14), Offset(26, -14)], 0x6a6a70);
  c.drawCircle(const Offset(30, -8), 8, Paint()..color = p.tono(0x2a2a2a));
  c.drawLine(const Offset(60, -30), const Offset(84, -42), _trazo(p.tono(palo), 3));
}

// ---------------------------------------------------------------- La excavadora

/// La excavadora grande de oruga (anaranjada), abriendo camino: el brazo sube y baja cavando.
/// Mira a la izquierda. Ocupa unos 420 de ancho y 260 de alto.
void dibujarExcavadora(Pincel p, {required double t}) {
  final c = p.c;
  const nar = 0xe0581c;
  final cava = (sin(t * .9) + 1) / 2;
  // Orugas.
  c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-130, -44, 170, 0), const Radius.circular(22)), Paint()..color = p.tono(0x2a2828));
  for (var x = -110.0; x < 160; x += 40) {
    p.bola(x, -22, 14, 14, 0x4a4646);
  }
  // Cuerpo, contrapeso y cabina.
  p.poli(const [Offset(-90, -48), Offset(190, -48), Offset(196, -110), Offset(-70, -118)], nar);
  p.caja(120, -128, 78, 82, Pincelito.oscuro(nar, .8));
  p.poli(const [Offset(-92, -118), Offset(-20, -118), Offset(-26, -180), Offset(-86, -180)], nar);
  c.drawPath(Path()..addPolygon(const [Offset(-84, -124), Offset(-30, -124), Offset(-34, -172), Offset(-80, -172)], true), Paint()..color = p.tono(0x3a5a78));
  c.drawLine(const Offset(-80, -170), const Offset(-60, -130), _trazo(const Color(0x55ffffff), 3));
  // Baranda y escalera.
  c.drawLine(const Offset(0, -128), const Offset(110, -128), _trazo(p.tono(0xd8d8d8), 2));
  for (var x = 0.0; x <= 110; x += 22) {
    c.drawLine(Offset(x, -128), Offset(x, -112), _trazo(p.tono(0xd8d8d8), 1.6));
  }
  // El brazo: pluma, balancín y balde, que cava.
  final codo = Offset(-170 - cava * 20, -230 + cava * 40), punta = codo + Offset(-30 + cava * 10, 120 + cava * 30);
  miembro(p, const Offset(-60, -110), codo, 20, 15, nar);
  miembro(p, codo, punta, 13, 10, nar);
  c.drawLine(const Offset(-50, -126), codo + const Offset(8, 14), _trazo(p.tono(0x9a9aa0), 6));
  c.save();
  c.translate(punta.dx, punta.dy);
  c.rotate(-.4 + cava * .8);
  p.poli(const [Offset(-34, -10), Offset(24, -16), Offset(30, 18), Offset(-10, 34), Offset(-38, 24)], 0x5a5450);
  p.bola(-4, -10, 30, 10, 0x9a4a22);
  for (var q = 0; q < 5; q++) {
    c.drawLine(Offset(-30 + q * 13.0, 28), Offset(-34 + q * 13.0, 40), _trazo(p.tono(0x9a9aa0), 4));
  }
  c.restore();
  // Tierra que cae del balde.
  for (var q = 0; q < 6; q++) {
    final u = (t * .8 + q / 6) % 1;
    c.drawCircle(punta + Offset(-6 + q * 4.0, 30 + u * 70), 3 + q % 3 * 1.5, Paint()..color = p.tono(0x8a4a24).withValues(alpha: 1 - u));
  }
}

// ---------------------------------------------------------------- La mina por dentro

/// Un farol de la pared del túnel: el soporte de madera y el bombillo en su jaula.
void dibujarFarolMina(Pincel p, {double t = 0}) {
  final c = p.c;
  p.caja(-4, -30, 8, 34, 0x5a3a20);
  c.drawLine(const Offset(0, -26), const Offset(22, -26), _trazo(p.tono(0x3a3a3a), 3));
  c.drawLine(const Offset(20, -26), const Offset(20, -16), _trazo(p.tono(0x3a3a3a), 1.6));
  final f = .85 + .15 * sin(t * 11) * sin(t * 7.3);
  p.resplandor(20, -6, 34 * f, Color.fromRGBO(255, 190, 90, .55 * f));
  c.drawOval(const Rect.fromLTWH(13, -16, 14, 18), Paint()..color = p.tono(0xfff0a0));
  for (var q = 0; q < 3; q++) {
    c.drawLine(Offset(14 + q * 6.0, -16), Offset(14 + q * 6.0, 2), _trazo(p.tono(0x2a2a2a), 1.2));
  }
  c.drawLine(const Offset(12, -8), const Offset(28, -8), _trazo(p.tono(0x2a2a2a), 1.2));
}

/// Un arco de madera del túnel (los marcos que sostienen el techo), de [alto] de alto.
void dibujarArcoMina(Pincel p, double alto) {
  final c = p.c;
  const madera = 0x8a5a2c;
  for (final x in [-130.0, 118.0]) {
    p.caja(x, -alto + 20, 14, alto - 20, madera);
    c.drawLine(Offset(x + 4, -alto + 30), Offset(x + 4, -10), _trazo(p.tono(0x5a3418), 1.2));
  }
  final arco = Path()
    ..moveTo(-136, -alto + 28)
    ..quadraticBezierTo(0, -alto - 30, 138, -alto + 28)
    ..lineTo(138, -alto + 44)
    ..quadraticBezierTo(0, -alto - 14, -136, -alto + 44)
    ..close();
  c.drawPath(arco, Paint()..shader = Gradient.linear(Offset(0, -alto - 20), Offset(0, -alto + 44), [p.tono(aclarar(madera, .2)), p.tono(madera), p.tono(Pincelito.oscuro(madera, .6))], const [0, .5, 1]));
  // Tablas entre los arcos.
  for (var q = 0; q < 5; q++) {
    final x = -110 + q * 50.0;
    c.drawLine(Offset(x, -alto - 4 + (x * x) / 2600), Offset(x + 30, -alto - 6 + ((x + 30) * (x + 30)) / 2600), _trazo(p.tono(0x4a2c14), 1));
  }
}

/// Un derrumbe sobre el riel: un montón de piedras (unos 100 de ancho y 72 de alto).
void dibujarDerrumbe(Pincel p) {
  for (final (x, y, r) in const [(-30.0, -18.0, 22.0), (22.0, -20.0, 24.0), (-4.0, -44.0, 22.0), (34.0, -46.0, 14.0), (-38.0, -42.0, 12.0), (6.0, -66.0, 12.0)]) {
    p.c.save();
    p.c.translate(x, y);
    dibujarPiedra(p, r, x * .1);
    p.c.restore();
  }
  // Unas tablas rotas atravesadas.
  p.c.drawLine(const Offset(-50, -30), const Offset(44, -60), _trazo(p.tono(0x8a5a2c), 6));
}

/// Una pepita de oro: un terrón brillante y abultado, con destellos. Mide unos 40 de ancho.
void dibujarPepita(Pincel p, {double t = 0}) {
  final c = p.c;
  final f = Path();
  for (var q = 0; q < 12; q++) {
    final a = q * pi / 6, r = 17 + sin(q * 2.7) * 3.5;
    final o = Offset(cos(a) * r * 1.25, sin(a) * r * .8);
    q == 0 ? f.moveTo(o.dx, o.dy) : f.lineTo(o.dx, o.dy);
  }
  f.close();
  p.resplandor(0, 0, 44 + sin(t * 3) * 4, const Color(0x88ffd040));
  c.drawPath(f, Paint()..shader = Gradient.radial(const Offset(-6, -6), 30, [p.tono(0xfff6b0), p.tono(0xf0c030), p.tono(0xa87010)], const [0, .5, 1]));
  for (final (x, y, r) in const [(-8.0, -2.0, 5.0), (7.0, 3.0, 6.0), (2.0, -7.0, 4.0)]) {
    c.drawCircle(Offset(x, y), r, Paint()..color = p.tono(0xc89018).withValues(alpha: .5));
    c.drawCircle(Offset(x - r * .3, y - r * .3), r * .4, Paint()..color = const Color(0xaafffff0));
  }
  c.drawPath(f, _trazo(p.tono(0x8a5a08), 1.2));
  // Destellos en cruz.
  for (final (k, o) in const [Offset(12, -10), Offset(-14, 6)].indexed) {
    final b = max(0.0, sin(t * 4 + k * 2.4));
    if (b <= 0) continue;
    final paint = _trazo(Color.fromRGBO(255, 255, 230, b), 1.6);
    c.drawLine(o - Offset(8 * b, 0), o + Offset(8 * b, 0), paint);
    c.drawLine(o - Offset(0, 8 * b), o + Offset(0, 8 * b), paint);
  }
}
