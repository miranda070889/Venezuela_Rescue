import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_margarita.dart' show dibujarGarita, dibujarMuralla, ondearBandera;

/// El Lago de Maracaibo (mundo 7): la moto de agua, los tiburones, Barrilón y sus barriles,
/// los palafitos, el puente, los balancines petroleros, el castillo de San Carlos y los
/// relámpagos del Catatumbo. Dibujos originales; el agua (y = 0) va abajo de cada pieza.

const _concreto = 0xf0ead8, _madera = 0x8a5a32, _maderaOsc = 0x5a3820, _piedra = 0xd2b47e, _cal = 0xf2e6c8;

// ------------------------------------------------------------------ La moto de agua

/// Moto de agua mirando hacia +x, con la línea del agua en y = 0. El asiento queda en y = -58
/// (de x = -62 a 14) y el manubrio en (22, -72).
void dibujarMoto(Pincel p, {double t = 0}) {
  final c = p.c;
  // Casco de abajo, oscuro.
  p.poli(const [Offset(-104, -30), Offset(-98, 6), Offset(40, 8), Offset(96, -6), Offset(120, -30), Offset(40, -34)], 0x1c2c40, vert: true, a: 1.3, z: .6);
  // Cuerpo turquesa con la nariz levantada.
  final cuerpo = Path()
    ..moveTo(-106, -30)
    ..lineTo(-92, -46)
    ..lineTo(-20, -48)
    ..quadraticBezierTo(20, -50, 44, -60)
    ..quadraticBezierTo(84, -56, 122, -32)
    ..quadraticBezierTo(110, -20, 92, -20)
    ..lineTo(-102, -22)
    ..close();
  p.camino(cuerpo, 0x14c6d8, vert: true, a: 1.35, z: .7);
  // Franjas: blanca a lo largo y naranja de carreras.
  p.linea(const Offset(-98, -28), const Offset(108, -27), 5, p.tono(0xf4fbff));
  c.drawPath(
    Path()
      ..moveTo(-80, -40)
      ..lineTo(30, -42)
      ..lineTo(70, -50)
      ..lineTo(76, -45)
      ..lineTo(32, -36)
      ..lineTo(-80, -35)
      ..close(),
    Paint()..color = p.tono(0xff7a1c),
  );
  // Brillo de la pintura.
  p.linea(const Offset(-86, -45), const Offset(10, -47), 2.5, const Color(0x88ffffff));
  p.linea(const Offset(50, -57), const Offset(96, -44), 2.5, const Color(0x77ffffff));
  // Parabrisas ahumado.
  p.poli(const [Offset(38, -58), Offset(56, -78), Offset(70, -58)], 0x284860, a: 1.6, z: .8);
  p.linea(const Offset(44, -62), const Offset(54, -74), 2, const Color(0x99ffffff));
  // Asiento negro, acolchado.
  p.caja(-64, -62, 80, 16, 0x22222c, vert: true, a: 1.8, z: .7, rad: 8);
  p.linea(const Offset(-58, -59), const Offset(8, -59), 2, const Color(0x44ffffff));
  // Columna del manubrio y el manubrio.
  p.linea(const Offset(32, -54), const Offset(24, -72), 8, p.tono(0x2a3038));
  p.linea(const Offset(14, -73), const Offset(32, -71), 6, p.tono(0x30343c));
  // Faro y luz de cola.
  p.bola(110, -34, 6, 5, 0xfff6c0);
  p.bola(-100, -36, 4, 4, 0xff3a2a);
  // Tobera del chorro.
  p.caja(-114, -20, 12, 10, 0x40464e, vert: true, rad: 3);
}

// ------------------------------------------------------------------ Tiburones

/// Tiburón de perfil mirando hacia +x. La panza toca y = 0 y la aleta sube hasta y = -118.
/// [cola]: -1..1, cómo bate la cola; [boca]: 0..1, qué tanto la abre.
void dibujarTiburon(Pincel p, {double cola = 0, double boca = 0}) {
  final c = p.c;
  const lomo = 0x5a7488, panza = 0xeef2f2;
  // Cola en media luna.
  c.save();
  c.translate(-92, -38);
  c.rotate(cola * .25);
  p.poli(const [Offset(6, -6), Offset(-40, -48), Offset(-30, -6), Offset(-36, 30), Offset(6, 8)], lomo, a: 1.15, z: .7);
  c.restore();
  // Aleta de arriba y aleta de abajo.
  p.poli(const [Offset(-14, -70), Offset(-34, -118), Offset(24, -72)], lomo, a: 1.25, z: .72);
  p.poli(const [Offset(10, -18), Offset(-14, 14), Offset(34, -16)], 0x4a6274, a: 1.1, z: .7);
  // Cuerpo: lomo gris azulado y panza blanca.
  final cuerpo = Path()
    ..moveTo(-96, -40)
    ..quadraticBezierTo(-40, -80, 40, -74)
    ..quadraticBezierTo(96, -66, 112, -40)
    ..quadraticBezierTo(96, -8, 40, -4)
    ..quadraticBezierTo(-40, 0, -96, -36)
    ..close();
  p.camino(cuerpo, lomo, vert: true, a: 1.3, z: .7);
  final abajo = Path()
    ..moveTo(-80, -30)
    ..quadraticBezierTo(-20, -30, 50, -32)
    ..quadraticBezierTo(96, -32, 108, -34)
    ..quadraticBezierTo(96, -8, 40, -4)
    ..quadraticBezierTo(-30, 0, -80, -30)
    ..close();
  p.camino(abajo, panza, vert: true, a: 1.05, z: .85);
  // Agallas.
  for (var k = 0; k < 3; k++) {
    p.linea(Offset(30 - k * 9, -52), Offset(26 - k * 9, -34), 2, const Color(0x55203040));
  }
  // Boca con dientes.
  c.save();
  c.translate(86, -30);
  final ab = 4 + 16 * boca;
  final b = Path()
    ..moveTo(-26, 0)
    ..quadraticBezierTo(0, -4, 24, -4)
    ..lineTo(18, ab)
    ..quadraticBezierTo(0, ab + 4, -26, 2)
    ..close();
  c.drawPath(b, Paint()..color = p.tono(0x7a1a28));
  for (var k = 0; k < 5; k++) {
    final x = -18.0 + k * 8;
    p.poli([Offset(x, -3), Offset(x + 4, -3), Offset(x + 2, 3)], 0xffffff);
    if (boca > .2) p.poli([Offset(x, ab + 1), Offset(x + 4, ab + 1), Offset(x + 2, ab - 5)], 0xffffff);
  }
  c.restore();
  // Ojo con mala cara.
  p.bola(80, -52, 5, 5, 0x101418);
  c.drawCircle(const Offset(81.5, -53.5), 1.6, Paint()..color = const Color(0xffffffff));
  p.linea(const Offset(70, -62), const Offset(88, -57), 3, p.tono(0x2a3a48));
}

/// Aleta que corta el agua (el tiburón nadando debajo).
void dibujarAleta(Pincel p) {
  p.poli(const [Offset(-26, 4), Offset(-8, -52), Offset(26, 4)], 0x4e6880, a: 1.25, z: .7);
  p.linea(const Offset(-6, -46), const Offset(14, 0), 2, const Color(0x44ffffff));
}

/// Barrilón: el tiburón jefe, sacando medio cuerpo del agua (y = 0) mirando hacia +x. La
/// quijada de abajo gira sobre su bisagra con [boca]; con [furia] los ojos brillan rojos. Lo
/// demás queda bajo el agua.
void dibujarBarrilon(Pincel p, {double boca = 0, bool furia = false}) {
  final c = p.c;
  const lomo = 0x3e4c5a, panza = 0xdcdfd8;
  const bisagra = Offset(70, -168);
  final ang = .6 * boca, ca = cos(ang), sa = sin(ang);
  Offset gira(Offset o) {
    final d = o - bisagra;
    return bisagra + Offset(d.dx * ca - d.dy * sa, d.dx * sa + d.dy * ca);
  }

  // Borde de la quijada de arriba (de la punta a la bisagra) y la de abajo, cerrada.
  const filo = [Offset(254, -212), Offset(216, -200), Offset(170, -190), Offset(120, -180), bisagra];
  const quijada = [Offset(66, -166), Offset(120, -176), Offset(170, -185), Offset(224, -196), Offset(240, -188), Offset(226, -166), Offset(176, -146), Offset(116, -128), Offset(62, -124)];
  // Aleta del lomo, grande y mellada.
  p.poli(const [Offset(-150, -214), Offset(-236, -384), Offset(-200, -334), Offset(-56, -246)], lomo, a: 1.2, z: .7);
  // Adentro de la boca: garganta oscura y lengua.
  final dentro = Path()..addPolygon([...filo.reversed, for (final o in quijada.sublist(0, 4).reversed) gira(o)], true);
  c.drawPath(dentro, Paint()..shader = Gradient.linear(bisagra, const Offset(250, -200), [p.tono(0x2a0408), p.tono(0x9a1c2c)]));
  if (boca > .2) c.drawOval(Rect.fromCenter(center: gira(const Offset(150, -184)), width: 90, height: 18 + 20 * boca), Paint()..color = p.tono(0xc84a5a));
  // Cuerpo: del agua hasta la punta del hocico, y por el filo de la boca hasta la garganta.
  final cuerpo = Path()
    ..moveTo(-370, 30)
    ..quadraticBezierTo(-280, -150, -110, -252)
    ..quadraticBezierTo(40, -322, 172, -276)
    ..quadraticBezierTo(244, -252, 258, -214);
  for (final o in filo) {
    cuerpo.lineTo(o.dx, o.dy);
  }
  cuerpo
    ..quadraticBezierTo(56, -80, 104, 30)
    ..close();
  p.camino(cuerpo, lomo, vert: true, a: 1.35, z: .62);
  // Garganta y pecho claros.
  final pecho = Path()
    ..moveTo(-34, 30)
    ..quadraticBezierTo(-20, -96, 64, -132)
    ..quadraticBezierTo(58, -70, 104, 30)
    ..close();
  p.camino(pecho, panza, vert: true, a: 1.05, z: .8);
  // Manchas de petróleo pegadas a la piel.
  final r = Random(9);
  for (var k = 0; k < 14; k++) {
    final o = Offset(-210 + r.nextDouble() * 320, -250 + r.nextDouble() * 220);
    if (!cuerpo.contains(o) || pecho.contains(o)) continue;
    c.drawOval(Rect.fromCenter(center: o, width: 18 + r.nextDouble() * 30, height: 10 + r.nextDouble() * 16), Paint()..color = const Color(0xcc0c0a08));
    c.drawOval(Rect.fromCenter(center: o.translate(-3, -3), width: 6, height: 3), Paint()..color = const Color(0x55a0e0ff));
  }
  // Cicatriz y agallas.
  p.linea(const Offset(-40, -252), const Offset(10, -204), 4, p.tono(0x8a9aa4));
  for (final x in const [-30.0, -15.0, 0.0]) {
    p.linea(Offset(x - 8, -230 + x * .3), Offset(x + 8, -238 + x * .3), 3, p.tono(0x8a9aa4));
  }
  for (var k = 0; k < 4; k++) {
    p.linea(Offset(30 - k * 18, -226 + k * 6), Offset(18 - k * 18, -150 + k * 10), 4, const Color(0x66101820));
  }
  // La quijada de abajo, clara por debajo y con la encía arriba.
  final mandibula = Path()..addPolygon([for (final o in quijada) gira(o)], true);
  c.drawPath(mandibula, Paint()..shader = Gradient.linear(gira(const Offset(150, -190)), gira(const Offset(150, -128)), [p.tono(0x8a96a0), p.tono(panza)]));
  c.drawPath(Path()..addPolygon([for (final o in quijada.sublist(0, 5)) gira(o)], false), Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7
    ..strokeJoin = StrokeJoin.round
    ..color = p.tono(0xb83a4a));
  // Dientes de abajo, clavados en la encía.
  for (var k = 0; k < 7; k++) {
    final u = k / 6, o = Offset(96 + u * 120, -177 - u * 17);
    c.drawPath(Path()..addPolygon([gira(o + const Offset(-7, 3)), gira(o + const Offset(7, 1)), gira(o + const Offset(0, -17))], true), Paint()..color = p.tono(0xfffff2));
  }
  // Dientes de arriba, colgando del filo.
  for (var k = 0; k < 8; k++) {
    final u = k / 7, x = 244 - u * 160, y = -209 + u * 34;
    p.poli([Offset(x - 8, y - 2), Offset(x + 7, y - 4), Offset(x - 1, y + 19)], 0xfffff2);
  }
  // Petróleo que le chorrea por la comisura.
  final comisura = gira(const Offset(226, -170));
  p.linea(comisura, comisura + Offset(-4, 26 + 20 * boca), 6, const Color(0xee0c0a08));
  // Ojo: pequeño y malvado; rojo con furia.
  final ojo = furia ? 0xff3020 : 0xf0d040;
  p.bola(158, -238, 12, 11, 0x0c0e10);
  p.bola(160, -240, 7, 7, ojo);
  c.drawCircle(const Offset(161, -241), 3, Paint()..color = const Color(0xff000000));
  if (furia) c.drawCircle(const Offset(160, -240), 22, Paint()..color = const Color(0x55ff2010));
  p.linea(const Offset(130, -264), const Offset(186, -248), 8, p.tono(0x24303a));
  // Agua que chorrea del cuerpo.
  for (var k = 0; k < 6; k++) {
    final x = -200.0 + k * 52;
    p.linea(Offset(x, -40 - k * 9), Offset(x - 4, 10), 3, const Color(0x44e8f6ff));
  }
}

/// La cola de Barrilón saliendo del agua, curvada hacia atrás (hacia +x) con su aleta en media
/// luna: de ahí arroja los barriles. [alza]: 0 bajo el agua, 1 toda afuera.
void dibujarColaJefe(Pincel p, {double alza = 1}) {
  final c = p.c;
  const lomo = 0x3e4c5a;
  c.save();
  c.translate(0, 320 * (1 - alza));
  // Pedúnculo: grueso abajo, se afina y se dobla al subir.
  final tallo = Path()
    ..moveTo(-44, 40)
    ..quadraticBezierTo(-50, -100, -14, -214)
    ..lineTo(18, -212)
    ..quadraticBezierTo(14, -96, 46, 40)
    ..close();
  p.camino(tallo, lomo, vert: false, a: 1.3, z: .62);
  // Quilla clara por un lado.
  p.linea(const Offset(26, 30), const Offset(12, -190), 5, const Color(0x40ffffff));
  // Aleta en media luna, el lóbulo de atrás más grande.
  final aleta = Path()
    ..moveTo(-12, -200)
    ..quadraticBezierTo(-70, -228, -128, -306)
    ..quadraticBezierTo(-58, -268, 6, -252)
    ..quadraticBezierTo(84, -284, 164, -344)
    ..quadraticBezierTo(96, -238, 18, -200)
    ..close();
  p.camino(aleta, lomo, vert: true, a: 1.3, z: .66);
  c.drawPath(aleta, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = const Color(0x55101820));
  // Manchas de crudo y agua que escurre de la aleta.
  for (final (o, w) in const [(Offset(-6, -120), 26.0), (Offset(14, -40), 18.0), (Offset(60, -280), 20.0)]) {
    c.drawOval(Rect.fromCenter(center: o, width: w, height: w * .6), Paint()..color = const Color(0xcc0c0a08));
  }
  for (final (x, l) in const [(-100.0, 60.0), (-40.0, 90.0), (120.0, 70.0), (150.0, 40.0)]) {
    p.linea(Offset(x, -280 + (x.abs() * .2)), Offset(x + 2, -280 + l + x.abs() * .2), 3, const Color(0x55e8f6ff));
  }
  c.restore();
}

/// Barril de petróleo negro con el símbolo de peligro, centrado en (0, 0).
void dibujarBarril(Pincel p) {
  final c = p.c;
  p.caja(-24, -32, 48, 64, 0x1a1c20, a: 1.6, z: .55, rad: 8);
  // Aros.
  for (final y in const [-20.0, 18.0]) {
    p.caja(-25, y, 50, 5, 0x3a3e46, vert: true, a: 1.6, z: .6, rad: 2);
  }
  // Brillo de metal.
  p.linea(const Offset(-14, -26), const Offset(-14, 26), 3, const Color(0x44ffffff));
  // Triángulo amarillo con la calavera de peligro.
  final tri = Path()
    ..moveTo(0, -15)
    ..lineTo(15, 12)
    ..lineTo(-15, 12)
    ..close();
  c.drawPath(tri, Paint()..color = const Color(0xffffd21a));
  c.drawPath(tri, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = const Color(0xff1a1408));
  c.drawCircle(const Offset(0, 2), 5, Paint()..color = const Color(0xff1a1408));
  c.drawRect(const Rect.fromLTWH(-2.5, 6, 5, 3), Paint()..color = const Color(0xff1a1408));
  c.drawCircle(const Offset(-2, 1.5), 1.4, Paint()..color = const Color(0xffffd21a));
  c.drawCircle(const Offset(2, 1.5), 1.4, Paint()..color = const Color(0xffffd21a));
  // Crudo chorreando de la tapa.
  p.linea(const Offset(10, -32), const Offset(12, -40), 5, const Color(0xff0c0a08));
  c.drawOval(const Rect.fromLTWH(6, -46, 10, 8), Paint()..color = const Color(0xff0c0a08));
}

// ------------------------------------------------------------------ Obstáculos del agua

/// Palafito de ancho [w]: casa de colores sobre pilotes, con el piso en y = -170 y el techo hasta
/// y = -430. [v]: 0 amarillo y techo rojo, 1 naranja, 2 de madera y paja (Sinamaica), 3 azul.
void dibujarPalafito(Pincel p, double w, int v) {
  final c = p.c;
  final paja = v == 2;
  final pared = const [0xf2c43a, 0xf08a3a, 0xb07a48, 0x5aa8e0][v % 4], techo = paja ? 0xc8a050 : 0xc8322a;
  // Pilotes que se meten en el agua.
  for (var k = 0; k < 5; k++) {
    final x = 14 + k * (w - 28) / 4;
    p.caja(x - 6, -172, 12, 210, _maderaOsc, a: 1.3, z: .6, rad: 3);
  }
  // Riostras en cruz entre los pilotes.
  for (var k = 0; k < 4; k++) {
    final a = 14 + k * (w - 28) / 4, b = a + (w - 28) / 4;
    p.linea(Offset(a, -160), Offset(b, -40), 4, p.tono(_maderaOsc, .8));
    p.linea(Offset(b, -160), Offset(a, -40), 4, p.tono(_maderaOsc, .8));
  }
  // Piso de tablas y la baranda del corredor.
  p.caja(-12, -186, w + 24, 18, _madera, vert: true, a: 1.3, z: .7, rad: 2);
  for (var x = -6.0; x < w + 12; x += 18) {
    p.linea(Offset(x, -186), Offset(x, -170), 1.2, const Color(0x44000000));
  }
  // Casa.
  const pisoCasa = -186.0, altoCasa = 150.0;
  if (paja) {
    // Paredes de tablas verticales.
    for (var x = 10.0; x < w - 10; x += 14) {
      p.caja(x, pisoCasa - altoCasa, 14, altoCasa, x ~/ 14 % 2 == 0 ? 0xa8743c : 0x9a6a36, a: 1.2, z: .75);
    }
  } else {
    p.muro(10, pisoCasa - altoCasa, w - 20, altoCasa, pared, a: 1.15, z: .85);
    // Zócalo de otro color.
    p.caja(10, pisoCasa - 28, w - 20, 28, v == 3 ? 0x2a5a9a : 0xd86a2a, vert: true, a: 1.1, z: .8);
  }
  // Puerta y ventanas.
  p.caja(w * .42, pisoCasa - 96, 40, 96, paja ? 0x5a3418 : 0x2a6a8a, vert: true, a: 1.2, z: .7, rad: 2);
  p.bola(w * .42 + 33, pisoCasa - 48, 3, 3, 0xe0c060);
  for (final x in [w * .14, w * .72]) {
    p.caja(x - 4, pisoCasa - 112, 52, 50, 0xf4f0e8, rad: 3);
    p.caja(x, pisoCasa - 108, 44, 42, paja ? 0x3a2410 : 0x4a8ac8, vert: true, a: 1.4, z: .7);
    p.linea(Offset(x + 22, pisoCasa - 108), Offset(x + 22, pisoCasa - 66), 2.5, p.tono(0xf4f0e8));
    // Maticas en la ventana.
    for (var k = 0; k < 3; k++) {
      p.bola(x + 8 + k * 14, pisoCasa - 64, 7, 6, k.isEven ? 0x3aa848 : 0x58c050);
      p.bola(x + 8 + k * 14, pisoCasa - 70, 3, 3, k == 1 ? 0xff4a8a : 0xffe040);
    }
  }
  // Techo.
  final alero = 26.0, top = -430.0, base = pisoCasa - altoCasa;
  final t = Path()
    ..moveTo(-alero, base + 8)
    ..lineTo(w / 2, top)
    ..lineTo(w + alero, base + 8)
    ..close();
  p.camino(t, techo, vert: true, a: 1.3, z: .65);
  if (paja) {
    // Paja en capas.
    for (var k = 0; k < 7; k++) {
      final u = k / 7, y = top + (base - top) * u;
      p.linea(Offset(w / 2 - (w / 2 + alero) * u, y + 10), Offset(w / 2 + (w / 2 + alero) * u, y + 10), 3, const Color(0x55603a10));
    }
  } else {
    // Láminas de zinc acanaladas.
    for (var x = -alero + 12; x < w + alero; x += 16) {
      final u = (x - w / 2).abs() / (w / 2 + alero);
      p.linea(Offset(x, base + 6), Offset(x + (w / 2 - x) * (1 - u) * .0, top + (base - top) * u + 4), 1.6, const Color(0x33000000));
    }
    p.linea(Offset(-alero, base + 8), Offset(w + alero, base + 8), 5, p.tono(0x9a2018));
  }
  // Sombra del alero sobre la pared.
  c.drawRect(Rect.fromLTWH(10, base, w - 20, 16), Paint()..shader = Gradient.linear(Offset(0, base), Offset(0, base + 16), const [Color(0x66000000), Color(0x00000000)]));
}

/// Pasarela baja de tablas: se salta. Tablas en y = -58.
void dibujarPasarela(Pincel p, double w) {
  for (final x in [10.0, w / 2, w - 10]) {
    p.caja(x - 6, -52, 12, 90, _maderaOsc, a: 1.3, z: .6, rad: 2);
  }
  p.caja(-4, -60, w + 8, 14, _madera, vert: true, a: 1.4, z: .7, rad: 2);
  for (var x = 4.0; x < w; x += 16) {
    p.linea(Offset(x, -60), Offset(x, -46), 1.2, const Color(0x44000000));
  }
}

/// Peñero de pescadores: blanco con la borda naranja.
void dibujarLancha(Pincel p, double w) {
  final casco = Path()
    ..moveTo(-6, -60)
    ..lineTo(w + 10, -64)
    ..quadraticBezierTo(w - 6, -4, w - 40, 6)
    ..lineTo(20, 6)
    ..quadraticBezierTo(-2, -20, -6, -60)
    ..close();
  p.camino(casco, 0xf4f4ee, vert: true, a: 1.15, z: .75);
  p.poli([const Offset(-6, -60), Offset(w + 10, -64), Offset(w + 6, -52), const Offset(-4, -50)], 0xf07a2a, a: 1.2, z: .8);
  p.linea(const Offset(14, -30), Offset(w - 16, -32), 3, p.tono(0x2a6ab0));
}

/// Tubería oxidada flotando, con boyas y una gotera de crudo.
void dibujarTubo(Pincel p, double w) {
  p.caja(-4, -40, w + 8, 34, 0x8a4a28, vert: true, a: 1.5, z: .55, rad: 17);
  for (final x in [16.0, w - 30]) {
    p.caja(x, -44, 14, 42, 0x5a3a28, vert: true, a: 1.4, z: .6, rad: 4);
  }
  p.bola(w / 2, -6, 18, 12, 0xffc820);
  p.c.drawOval(Rect.fromLTWH(w * .3, -14, 50, 16), Paint()..color = const Color(0xee0c0a08));
}

/// Tronco a la deriva.
void dibujarTroncoLago(Pincel p, double w) {
  p.caja(0, -42, w, 40, 0x6a4628, vert: true, a: 1.45, z: .55, rad: 20);
  p.c.drawOval(Rect.fromLTWH(w - 22, -40, 24, 36), Paint()..color = p.tono(0xc89a60));
  p.c.drawOval(Rect.fromLTWH(w - 16, -32, 12, 20), Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = p.tono(0x8a6038));
  p.linea(Offset(w * .3, -40), Offset(w * .3 - 14, -62), 5, p.tono(0x5a3a20));
  p.bola(w * .3 - 16, -64, 9, 6, 0x4a9a3a);
}

/// Rampa flotante (termina en x = 0, arriba en y = -46): amarilla con flechas negras.
void dibujarRampa(Pincel p) {
  final c = p.c;
  // Flotadores.
  for (final x in const [-150.0, -86.0, -24.0]) {
    p.caja(x, -12, 50, 22, 0xff6a20, vert: true, a: 1.4, z: .6, rad: 11);
  }
  final cara = Path()
    ..moveTo(-170, -2)
    ..lineTo(0, -46)
    ..lineTo(6, -38)
    ..lineTo(4, -4)
    ..close();
  p.camino(cara, 0xffd21a, vert: true, a: 1.2, z: .8);
  c.save();
  c.clipPath(cara);
  for (var k = 0; k < 6; k++) {
    final x = -150.0 + k * 28;
    c.drawPath(Path()..addPolygon([Offset(x, -50), Offset(x + 12, -50), Offset(x + 26, 0), Offset(x + 14, 0)], true), Paint()..color = const Color(0xff1a1a1a));
  }
  c.restore();
  // Banderitas.
  for (final x in const [-160.0, 0.0]) {
    p.linea(Offset(x, -10), Offset(x, -86), 3, p.tono(0xf0f0f0));
    p.poli([Offset(x, -86), Offset(x + 24, -78), Offset(x, -70)], 0xff3a2a);
  }
}

/// Plataforma petrolera de ancho [w]: patas en el agua, cubierta en y = -228 y equipos hasta
/// y = -360. Por debajo se pasa.
void dibujarPlataforma(Pincel p, double w) {
  final c = p.c;
  for (var k = 0; k < 4; k++) {
    final x = 20 + k * (w - 40) / 3;
    p.caja(x - 9, -230, 18, 270, 0x5a5048, a: 1.4, z: .6);
    p.caja(x - 11, -40, 22, 26, 0x3a2a20, vert: true, rad: 3);
  }
  for (var k = 0; k < 3; k++) {
    final a = 20 + k * (w - 40) / 3, b = a + (w - 40) / 3;
    p.linea(Offset(a, -210), Offset(b, -90), 4, p.tono(0x5a5048, .8));
    p.linea(Offset(b, -210), Offset(a, -90), 4, p.tono(0x5a5048, .8));
  }
  // Cubierta de acero.
  p.caja(-10, -240, w + 20, 22, 0x6a6a72, vert: true, a: 1.4, z: .6);
  for (var x = 0.0; x < w; x += 24) {
    p.linea(Offset(x, -258), Offset(x, -240), 2, p.tono(0xd8d8d0));
  }
  p.linea(const Offset(-10, -258), Offset(w + 10, -258), 3, p.tono(0xf0c020));
  // Tanques blancos y una caseta.
  p.caja(30, -330, 90, 90, 0xe8e8e2, a: 1.2, z: .7, rad: 8);
  p.cupula(75, -330, 45, 14, 0xe8e8e2);
  p.caja(140, -350, 70, 110, 0xd8d8d2, a: 1.2, z: .7, rad: 8);
  p.cupula(175, -350, 35, 12, 0xd8d8d2);
  p.caja(w - 140, -310, 110, 70, 0x2a7ab8, vert: true, a: 1.2, z: .7);
  p.caja(w - 128, -296, 30, 22, 0xbfe0f4);
  // Tubería que gotea crudo al agua.
  p.linea(Offset(w - 40, -240), Offset(w - 40, -200), 10, p.tono(0x8a4a28));
  c.drawRect(Rect.fromLTWH(w - 44, -200, 8, 200), Paint()..shader = Gradient.linear(Offset(0, -200), Offset.zero, const [Color(0xff0c0a08), Color(0x880c0a08)]));
}

/// Muralla del castillo metida en el agua: tope en y = 0, hasta [h] hacia abajo.
void dibujarMuroAgua(Pincel p, double w, double h) {
  dibujarMuralla(p, w, h);
  p.c.save();
  p.c.translate(w / 2, -34);
  dibujarGarita(p);
  p.c.restore();
}

/// Portón del castillo sobre el agua, de ancho [w]: muralla de y = -420 hasta el agua con un arco
/// que se abre desde y = -200 hacia abajo. Por el arco se pasa.
void dibujarArco(Pincel p, double w) {
  final c = p.c;
  final muro = Path()..addRect(Rect.fromLTWH(0, -420, w, 440));
  p.c.drawPath(muro, Paint()..shader = Gradient.linear(const Offset(0, -420), const Offset(0, 20), [p.tono(_piedra, 1.15), p.tono(_piedra, .78)]));
  p.desgaste(Rect.fromLTWH(0, -420, w, 440));
  // Sillares.
  for (var y = -410.0; y < 10; y += 26) {
    p.linea(Offset(0, y), Offset(w, y), 1.2, const Color(0x33000000));
    for (var x = (y ~/ 26).isEven ? 0.0 : 22.0; x < w; x += 44) {
      p.linea(Offset(x, y), Offset(x, y + 26), 1.2, const Color(0x2a000000));
    }
  }
  // El hueco del arco, oscuro como un túnel.
  const aw = 170.0;
  final ax = (w - aw) / 2;
  final hueco = Path()
    ..moveTo(ax, 20)
    ..lineTo(ax, -200 + aw / 2)
    ..arcTo(Rect.fromLTWH(ax, -200, aw, aw), pi, pi, false)
    ..lineTo(ax + aw, 20)
    ..close();
  c.drawPath(hueco, Paint()..shader = Gradient.linear(const Offset(0, -200), const Offset(0, 20), const [Color(0xff1a140c), Color(0xff3a5a40)]));
  // Dovelas del arco y clave.
  c.drawPath(
    Path()..addArc(Rect.fromLTWH(ax - 10, -210, aw + 20, aw + 20), pi, pi),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..color = p.tono(_cal, .95),
  );
  p.poli([Offset(w / 2 - 12, -224), Offset(w / 2 + 12, -224), Offset(w / 2 + 8, -196), Offset(w / 2 - 8, -196)], _cal, a: 1.25, z: .8);
  // Almenas.
  for (var x = 0.0; x < w; x += 36) {
    p.caja(x, -450, 22, 32, _piedra, a: 1.2, z: .7);
  }
  p.caja(-6, -422, w + 12, 10, _cal, vert: true, rad: 2);
  // Escudo sobre el arco.
  p.caja(w / 2 - 22, -300, 44, 50, _cal, rad: 6);
  p.bola(w / 2, -275, 12, 14, 0xc8a040);
}

/// Baluarte bajo de piedra donde va un cañón: base de ancho [w], tope en y = -70.
void dibujarBaluarte(Pincel p, double w) {
  p.poli([const Offset(-8, 20), const Offset(4, -70), Offset(w - 4, -70), Offset(w + 8, 20)], _piedra, vert: true, a: 1.2, z: .75);
  p.desgaste(Rect.fromLTWH(0, -70, w, 90));
  p.caja(-2, -76, w + 4, 10, _cal, vert: true, rad: 2);
  for (var y = -58.0; y < 10; y += 22) {
    p.linea(Offset(4, y), Offset(w - 4, y), 1.2, const Color(0x33000000));
  }
}

// ------------------------------------------------------------------ Lo de fondo

/// Pila del puente: dos columnas en V de concreto, con su viga. Base en y = 0, tope en y = -[h].
void dibujarPila(Pincel p, double h) {
  p.poli([Offset(-30, 0), Offset(-18, 0), Offset(-6, -h), Offset(-22, -h)], _concreto, a: 1.25, z: .75);
  p.poli([Offset(18, 0), Offset(30, 0), Offset(22, -h), Offset(6, -h)], _concreto, a: 1.05, z: .6);
  p.caja(-26, -h - 4, 52, 14, _concreto, vert: true, a: 1.2, z: .7);
  p.caja(-20, -h * .45, 40, 8, _concreto, vert: true, a: 1.05, z: .7);
  // Base mojada en el agua.
  p.caja(-34, -12, 68, 14, 0x9a9a8a, vert: true, a: 1, z: .6);
}

/// Torre del puente (atirantado): patas en A que se cruzan arriba. Base en y = 0, tope en y = -[h].
void dibujarTorre(Pincel p, double h) {
  final c = p.c;
  // Dos patas que suben inclinadas y se juntan arriba en una V.
  p.poli([Offset(-70, 0), Offset(-48, 0), Offset(-4, -h * .82), Offset(-22, -h)], _concreto, a: 1.25, z: .72);
  p.poli([Offset(48, 0), Offset(70, 0), Offset(22, -h), Offset(4, -h * .82)], _concreto, a: 1.05, z: .6);
  // Vigas que las amarran.
  p.caja(-52, -h * .38, 104, 16, _concreto, vert: true, a: 1.2, z: .7);
  p.caja(-30, -h * .7, 60, 12, _concreto, vert: true, a: 1.2, z: .7);
  // Puntas de la V.
  p.poli([Offset(-26, -h), Offset(-14, -h - 40), Offset(-6, -h * .96)], _concreto, a: 1.2, z: .8);
  p.poli([Offset(26, -h), Offset(14, -h - 40), Offset(6, -h * .96)], _concreto, a: 1.05, z: .7);
  c.drawRect(Rect.fromLTWH(-70, -14, 140, 16), Paint()..color = p.tono(0x8a8a7a));
}

/// Balancín petrolero: la base (sin el brazo, que se dibuja aparte y se mueve), sobre su
/// plataforma en el agua. El eje del brazo queda en (0, -150).
void dibujarBaseBalancin(Pincel p) {
  // Plataforma con patas.
  for (final x in const [-90.0, -30.0, 30.0, 90.0]) {
    p.caja(x - 6, -40, 12, 70, 0x4a4038, a: 1.3, z: .6);
  }
  p.caja(-110, -52, 220, 16, 0x6a6a70, vert: true, a: 1.3, z: .6);
  // Torre en A que sostiene el brazo.
  p.poli(const [Offset(-40, -52), Offset(-30, -52), Offset(-2, -150), Offset(-10, -150)], 0x2a2a30);
  p.poli(const [Offset(30, -52), Offset(40, -52), Offset(10, -150), Offset(2, -150)], 0x2a2a30);
  // Motor y manivela.
  p.caja(-96, -96, 50, 44, 0x3a3a42, a: 1.3, z: .6, rad: 4);
  // Cabezal del pozo y tanque.
  p.caja(64, -100, 14, 48, 0x5a5a60, a: 1.3, z: .6);
  p.caja(84, -110, 26, 58, 0xc8c8c2, a: 1.2, z: .7, rad: 6);
}

/// El brazo del balancín (cabeza de caballo y contrapeso), girando sobre su eje en (0, 0).
void dibujarBrazoBalancin(Pincel p) {
  p.caja(-110, -9, 200, 18, 0xe0b020, vert: true, a: 1.3, z: .65, rad: 3);
  // Cabeza de caballo.
  final cabeza = Path()
    ..moveTo(80, -24)
    ..quadraticBezierTo(116, -10, 112, 40)
    ..lineTo(92, 40)
    ..quadraticBezierTo(96, 4, 78, 10)
    ..close();
  p.camino(cabeza, 0xe0b020, a: 1.3, z: .7);
  p.linea(const Offset(102, 40), const Offset(102, 110), 2.5, p.tono(0x2a2a2a));
  // Contrapeso.
  p.caja(-130, -4, 40, 40, 0x3a3a42, a: 1.3, z: .6, rad: 4);
  p.bola(0, 0, 8, 8, 0x5a5a60);
}

/// Torre de perforación (de celosía) sobre el agua, como las del lago.
void dibujarTorreta(Pincel p) {
  const h = 300.0;
  for (final x in const [-40.0, -12.0, 12.0, 40.0]) {
    p.caja(x - 4, -60, 8, 90, 0x4a4038, a: 1.3, z: .6);
  }
  p.caja(-56, -70, 112, 14, 0x6a6a70, vert: true, a: 1.3, z: .6);
  final k = p.tono(0x4a4a50);
  p.linea(const Offset(-40, -70), const Offset(-8, -h), 5, k);
  p.linea(const Offset(40, -70), const Offset(8, -h), 5, k);
  for (var y = -70.0; y > -h; y -= 30) {
    final u = (y + 70) / (70 - h), a = 40 - 32 * u, b = 40 - 32 * ((y - 30 + 70) / (70 - h)).clamp(0.0, 1.0);
    p.linea(Offset(-a, y), Offset(a, y), 2, k);
    p.linea(Offset(-a, y), Offset(b, y - 30), 1.6, k);
    p.linea(Offset(a, y), Offset(-b, y - 30), 1.6, k);
  }
  p.caja(-12, -h - 10, 24, 12, 0x6a6a70, vert: true);
}

/// La isla de San Carlos de fondo: médano, pueblito, palmas y el castillo en la punta.
/// Agua en y = 0; mide unos 1400 de ancho.
void dibujarIslaSanCarlos(Pincel p) {
  final c = p.c;
  // Arena y monte.
  final isla = Path()..moveTo(-40, 4);
  for (var x = -40.0; x <= 1440; x += 20) {
    final u = x / 1400;
    isla.lineTo(x, -18 - 30 * sin(u * pi) - 8 * sin(u * 9));
  }
  isla
    ..lineTo(1440, 4)
    ..close();
  p.camino(isla, 0xeadab0, vert: true, a: 1.1, z: .85);
  final r = Random(12);
  // Monte verde detrás del pueblo.
  for (var k = 0; k < 26; k++) {
    final x = 20.0 + r.nextDouble() * 700;
    p.bola(x, -40 - r.nextDouble() * 10, 30 + r.nextDouble() * 20, 16 + r.nextDouble() * 10, k.isEven ? 0x4a8a3a : 0x5a9a40);
  }
  // Casitas de colores.
  for (var k = 0; k < 16; k++) {
    final x = 60.0 + k * 42 + r.nextDouble() * 10, h = 22 + r.nextDouble() * 14;
    p.caja(x, -30 - h, 34, h, const [0xf6f0e0, 0xf0c060, 0x7ac0e8, 0xf08a8a, 0xb8e0a0][k % 5], a: 1.1, z: .85);
    p.poli([Offset(x - 3, -30 - h), Offset(x + 17, -42 - h), Offset(x + 37, -30 - h)], 0xc84a30);
  }
  // Palmas.
  for (var k = 0; k < 7; k++) {
    p.palma(80.0 + k * 110 + r.nextDouble() * 30, 70 + r.nextDouble() * 30, .45);
  }
  // El castillo en la punta: muralla baja en estrella y sus garitas.
  const cx = 1060.0;
  p.poli(const [Offset(cx - 220, -24), Offset(cx - 190, -96), Offset(cx + 190, -96), Offset(cx + 230, -24)], _piedra, vert: true, a: 1.2, z: .75);
  p.desgaste(const Rect.fromLTWH(cx - 220, -96, 450, 72));
  p.caja(cx - 196, -104, 392, 10, _cal, vert: true, rad: 2);
  for (final x in [cx - 190, cx + 190]) {
    c.save();
    c.translate(x, -96);
    c.scale(.8);
    dibujarGarita(p);
    c.restore();
  }
  // Techos rojos de adentro y la bandera.
  p.caja(cx - 120, -138, 140, 36, 0xe8dcc0, a: 1.15, z: .8);
  p.poli(const [Offset(cx - 126, -136), Offset(cx - 50, -162), Offset(cx + 26, -136)], 0xc8582a);
  p.caja(cx + 40, -126, 90, 24, 0xe8dcc0, a: 1.15, z: .8);
  p.poli(const [Offset(cx + 34, -124), Offset(cx + 85, -140), Offset(cx + 136, -124)], 0xc8582a);
  p.linea(const Offset(cx + 150, -104), const Offset(cx + 150, -190), 3, p.tono(0xe0e0e0));
  ondearBandera(p, cx + 151, -190, 50, 32, 0);
}

/// Relámpago que baja en zigzag desde y = 0 hasta y = [largo], con ramitas. Blanco: se tiñe al pegarlo.
void dibujarRayo(Canvas c, double largo, int semilla) {
  final r = Random(semilla);
  Path zigzag(Offset a, double l, double ancho, int pasos) {
    final camino = Path()..moveTo(a.dx, a.dy);
    var o = a;
    for (var k = 0; k < pasos; k++) {
      o = o + Offset((r.nextDouble() - .5) * ancho, l / pasos);
      camino.lineTo(o.dx, o.dy);
    }
    return camino;
  }

  final tronco = zigzag(Offset.zero, largo, 70, 14);
  final ramas = <Path>[];
  for (var k = 0; k < 4; k++) {
    final y = largo * (.15 + r.nextDouble() * .5);
    ramas.add(zigzag(Offset((r.nextDouble() - .5) * 40, y), largo * (.2 + r.nextDouble() * .2), 60, 6));
  }
  for (final (ancho, k, blur) in const [(26.0, 0x55b07aff, 14.0), (9.0, 0xccd8c0ff, 4.0), (3.5, 0xffffffff, 0.0)]) {
    final q = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ancho
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = Color(k);
    if (blur > 0) q.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
    c.drawPath(tronco, q);
    q.strokeWidth = ancho * .55;
    for (final rama in ramas) {
      c.drawPath(rama, q);
    }
  }
}

/// Mancha de petróleo vista sobre el agua, aplanada por la perspectiva: negra con el brillo
/// tornasol del crudo. Centrada en (0, 0), de 300 x 60.
void dibujarMancha(Canvas c, int semilla) {
  final r = Random(semilla);
  final o = Path();
  final pts = <Offset>[];
  for (var k = 0; k < 14; k++) {
    final a = k / 14 * 2 * pi, f = .7 + r.nextDouble() * .3;
    pts.add(Offset(cos(a) * 150 * f, sin(a) * 30 * f));
  }
  // Borde redondeado: curvas entre los puntos medios.
  Offset medio(int k) => (pts[k % pts.length] + pts[(k + 1) % pts.length]) / 2;
  o.moveTo(medio(0).dx, medio(0).dy);
  for (var k = 1; k <= pts.length; k++) {
    final q = pts[k % pts.length], m = medio(k);
    o.quadraticBezierTo(q.dx, q.dy, m.dx, m.dy);
  }
  o.close();
  c.drawPath(o, Paint()
    ..color = const Color(0xee0a0806)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
  // Brillo tornasol en el borde.
  c.drawPath(o, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..shader = Gradient.linear(const Offset(-150, 0), const Offset(150, 0), const [Color(0x66ff40c0), Color(0x6640c0ff), Color(0x6640ff80), Color(0x66ffe040)], const [0, .35, .7, 1])
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
  c.drawOval(Rect.fromCenter(center: const Offset(-30, -8), width: 90, height: 8), Paint()..color = const Color(0x33c8e8ff));
}

/// Letrero gigante de MARACAIBO con el sol en lugar de la O, como el del malecón. Letras blancas
/// con volumen; la base queda en y = 0 y mide unos 1150 de ancho, centrado en x = 0.
void dibujarLetreroMaracaibo(Canvas c) {
  Paragraph letras(Color k) {
    final b = ParagraphBuilder(ParagraphStyle(fontFamily: 'Segoe UI', fontSize: 190, fontWeight: FontWeight.w900, height: 1))
      ..pushStyle(TextStyle(color: k, fontFamily: 'Segoe UI', fontSize: 190, fontWeight: FontWeight.w900, letterSpacing: 14))
      ..addText('MARACAIB');
    return b.build()..layout(const ParagraphConstraints(width: 2000));
  }

  final blanco = letras(const Color(0xffffffff)), w = blanco.maxIntrinsicWidth, h = blanco.height;
  const sol = 86.0;
  final x0 = -(w + sol * 2 + 40) / 2, y0 = -h + 18;
  // Volumen: copias grises corridas hacia atrás.
  for (var k = 12; k > 0; k--) {
    c.drawParagraph(letras(Color.lerp(const Color(0xff8a8f98), const Color(0xffc8ccd4), k / 12)!), Offset(x0 + k * 1.1, y0 - k * .7));
  }
  c.drawParagraph(blanco, Offset(x0, y0));
  // El sol que hace de O.
  final o = Offset(x0 + w + sol + 34, -sol - 8);
  final rayos = Path();
  for (var k = 0; k < 18; k++) {
    final a = k / 18 * 2 * pi;
    rayos.addPolygon([o + Offset(cos(a - .09), sin(a - .09)) * sol * .92, o + Offset(cos(a), sin(a)) * sol * 1.45, o + Offset(cos(a + .09), sin(a + .09)) * sol * .92], true);
  }
  c.drawPath(rayos, Paint()..color = const Color(0xfff6b812));
  c.drawCircle(o, sol, Paint()..shader = Gradient.radial(o - const Offset(24, 24), sol * 1.3, const [Color(0xffffe46a), Color(0xfff6b812), Color(0xffe89a08)], const [0, .6, 1]));
}

/// Árbol frondoso del malecón, con el tronco en (0, 0).
void dibujarArbolMalecon(Pincel p) {
  p.caja(-9, -150, 18, 152, 0x6a4a30, a: 1.3, z: .6, rad: 6);
  final r = Random(5);
  for (var k = 0; k < 16; k++) {
    final a = r.nextDouble() * 2 * pi, d = r.nextDouble() * 70;
    p.bola(cos(a) * d * 1.3, -190 + sin(a) * d * .7, 46 + r.nextDouble() * 20, 40 + r.nextDouble() * 16, k.isEven ? 0x3f8a3a : 0x2f7432);
  }
}

/// Tanque de crudo sobre una gabarra, de ancho [w]: casco en el agua y el tanque hasta y = -[h].
/// Manchado de petróleo que chorrea. Se salta con una rampa.
void dibujarTanque(Pincel p, double w, double h) {
  final c = p.c;
  p.poli([Offset(-30, -26), Offset(w + 30, -26), Offset(w + 18, 10), Offset(-18, 10)], 0x3a3a40, vert: true, a: 1.3, z: .6);
  p.caja(-30, -30, w + 60, 8, 0xd85a2a, vert: true);
  p.caja(0, -h + 20, w, h - 50, 0x8a8e96, a: 1.35, z: .55, rad: 10);
  c.drawOval(Rect.fromLTWH(0, -h + 6, w, 30), Paint()..color = p.tono(0xa8acb4));
  for (var y = -h + 60.0; y < -40; y += 60) {
    p.linea(Offset(0, y), Offset(w, y), 2, const Color(0x33000000));
  }
  // Crudo chorreando desde arriba.
  final r = Random(w.round());
  for (var k = 0; k < 6; k++) {
    final x = 10 + r.nextDouble() * (w - 20), l = 40 + r.nextDouble() * (h - 120);
    p.caja(x - 5, -h + 18, 10 + r.nextDouble() * 8, l, 0x141010, rad: 5);
  }
  // Rombo de peligro.
  final o = Offset(w / 2, -h * .45);
  final rombo = Path()..addPolygon([o + const Offset(0, -34), o + const Offset(34, 0), o + const Offset(0, 34), o + const Offset(-34, 0)], true);
  c.drawPath(rombo, Paint()..color = const Color(0xffe8382c));
  c.drawPath(rombo, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..color = const Color(0xffffffff));
  p.poli([o + const Offset(0, -18), o + const Offset(10, 4), o + const Offset(-10, 4)], 0xffffff);
}
