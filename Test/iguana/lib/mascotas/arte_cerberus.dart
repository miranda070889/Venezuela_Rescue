/// Cerberus, el perro del inframundo: tres cabezas que grunen (la del medio, delante y más grande),
/// pelo negro con marcas de óxido, cuernitos de hueso, collares de púas con cadenas rotas, ojos de
/// brasa y fuego que se le escapa de las bocas y de la punta de la cola. Parado en cuatro patas con
/// el suelo en y = 0, mirando a la derecha.
///
/// El calor que lo rodea va en [dibujarAuraCerberus] y su ataque en [dibujarLlamaradaCerberus].
library;

import 'dart:math';
import 'dart:ui';

import 'pincel.dart';

const _negro = 0x231c20, _oxido = 0xb4501c, _hueso = 0xe8d6a8, _cuero = 0x44281a, _metal = 0x8c8a96;
const _linea = Color(0xff120a0c);

/// Lo que ocupa parado, con el suelo en y = 0.
const cajaCerberus = Rect.fromLTRB(-96, -166, 92, 0);

/// Las tres cabezas: dónde está cada una, su tamaño, cuánto la oscurece estar detrás y su fase.
/// En orden: la de atrás a la izquierda, la del medio y la de atrás a la derecha.
const _cabezas = [(Offset(-8, -100), .92, .34, 1.9), (Offset(44, -78), 1.2, 0.0, 0.0), (Offset(40, -122), .92, .24, 3.7)];

/// Dónde tiene cada boca (de ahí sale el fuego), en el orden de las cabezas.
const bocasCerberus = [Offset(20, -98), Offset(80, -76), Offset(68, -120)];


double _suave(double a, double b, double x) {
  final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

Offset _hacia(double a, double d) => Offset(cos(a) * d, sin(a) * d);

/// Un óvalo peludo: el borde hecho de mechones que se van hacia atrás (a la izquierda).
Path _peludo(Offset o, double rx, double ry, {int n = 26, double tufo = 4, int semilla = 1}) {
  final a = Random(semilla), f = Path();
  Offset en(double ang, double extra) => o + Offset(cos(ang) * (rx + extra), sin(ang) * (ry + extra));
  for (var i = 0; i <= n; i++) {
    final g = i / n * 2 * pi;
    final p = en(g, 0);
    if (i == 0) {
      f.moveTo(p.dx, p.dy);
      continue;
    }
    final m = (i - .5) / n * 2 * pi, largo = tufo * (.6 + .8 * a.nextDouble());
    // La punta del mechón se va hacia atrás y un poco hacia abajo.
    final punta = en(m, largo) + Offset(-largo * .7, largo * .2);
    final antes = en(m - .4 / n * 2 * pi, 0);
    f.quadraticBezierTo(antes.dx, antes.dy, punta.dx, punta.dy);
    f.quadraticBezierTo(en(m + .25 / n * 2 * pi, -1).dx, en(m + .25 / n * 2 * pi, -1).dy, p.dx, p.dy);
  }
  return f..close();
}

/// Pelo: trazos cortos y curvos, claros y oscuros, recortados a [zona].
void _pelaje(Pincel p, Path zona, Rect r, {int semilla = 1, int col = _negro, double densidad = 1, double sombra = 0}) {
  final c = p.c, a = Random(semilla);
  c.save();
  c.clipPath(zona);
  final n = (r.width * r.height / 38 * densidad).clamp(6, 220).round();
  final luz = trazo(p.tono(mezcla(aclara(col, .42), 0, sombra)).withValues(alpha: .26), 1.0);
  final osc = trazo(const Color(0xff050304).withValues(alpha: .45), 1.1);
  for (var i = 0; i < n; i++) {
    final o = Offset(r.left + a.nextDouble() * r.width, r.top + a.nextDouble() * r.height);
    final l = 4 + a.nextDouble() * 4, g = pi * .92 + (a.nextDouble() - .5) * .6;
    final z = o + _hacia(g, l);
    final arriba = (o.dy - r.top) / r.height < .45;
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy)
        ..quadraticBezierTo(o.dx - l * .4, o.dy + l * .3, z.dx, z.dy + 1.5),
      arriba && a.nextDouble() < .7 ? luz : osc,
    );
  }
  c.restore();
}

/// Un miembro (pata, cuello o cola) que pasa por [pts], con el grosor [anchos] en cada punto.
Path _miembro(List<Offset> pts, List<double> anchos) {
  final izq = <Offset>[], der = <Offset>[];
  for (var i = 0; i < pts.length; i++) {
    final d = (i + 1 < pts.length ? pts[i + 1] : pts[i]) - (i > 0 ? pts[i - 1] : pts[i]);
    final n = Offset(-d.dy, d.dx) / max(d.distance, .01) * anchos[i];
    izq.add(pts[i] + n);
    der.add(pts[i] - n);
  }
  final f = Path()..moveTo(izq.first.dx, izq.first.dy);
  void curva(List<Offset> l) {
    for (var i = 1; i < l.length; i++) {
      final m = Offset.lerp(l[i - 1], l[i], .5)!;
      f.quadraticBezierTo(l[i - 1].dx, l[i - 1].dy, m.dx, m.dy);
    }
    f.lineTo(l.last.dx, l.last.dy);
  }

  curva(izq);
  // La punta, redondeada.
  final fin = pts.last + (pts.last - pts[pts.length - 2]) / max((pts.last - pts[pts.length - 2]).distance, .01) * anchos.last;
  f.quadraticBezierTo(fin.dx, fin.dy, der.last.dx, der.last.dy);
  curva(der.reversed.toList());
  return f..close();
}

/// Una llama que nace en [o] y sube hacia [giro] (0: hacia arriba). [alto] y [ancho] en unidades
/// del dibujo; [t] la hace titilar; [a] es lo encendida que está (0 a 1).
void _llama(Canvas c, Offset o, double alto, double ancho, double t, {double giro = 0, double a = 1, int semilla = 0}) {
  if (a <= 0) return;
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(giro);
  for (final (k, colores) in const [
    (1.0, [Color(0xffd01a10), Color(0xffff5a14), Color(0x00ff8a1e)]),
    (.68, [Color(0xffff8a1e), Color(0xffffc040), Color(0x00ffd060)]),
    (.36, [Color(0xfffff6c8), Color(0xffffe070), Color(0x00ffe070)]),
  ]) {
    final h = alto * k * (.85 + .15 * sin(t * 13 + semilla * 1.7 + k * 4)), w = ancho * k;
    final vaiven = sin(t * 9 + semilla + k * 3) * w * .45;
    final f = Path()
      ..moveTo(-w, 0)
      ..cubicTo(-w * 1.1, -h * .45, vaiven - w * .3, -h * .7, vaiven, -h)
      ..cubicTo(vaiven + w * .5, -h * .62, w * 1.15, -h * .4, w, 0)
      ..quadraticBezierTo(0, w * .7, -w, 0)
      ..close();
    c.drawPath(f, Paint()..shader = Gradient.linear(Offset(0, w * .5), Offset(0, -h), [for (final k in colores) k.withValues(alpha: k.a * a)], const [0, .55, 1]));
  }
  c.restore();
}

/// Un collar de cuero con púas de hueso y una cadena rota que cuelga. Centrado en [o], cruzado sobre
/// un cuello que va en la dirección [dir]; [alto] es lo ancho del cuello.
void _collar(Pincel p, Offset o, double dir, double alto, double t, double fase, {double sombra = 0}) {
  final c = p.c;
  int k(int v) => mezcla(v, 0x0a0608, sombra);
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(dir);
  // La cadena cuelga de la argolla de abajo y se mece (en vertical, sin girar con el cuello).
  c.save();
  c.translate(0, alto);
  c.rotate(-dir);
  final mece = sin(t * 2.3 + fase) * .22;
  var q = Offset.zero;
  for (var i = 0; i < 4; i++) {
    final ang = pi / 2 + mece * (1 + i * .4), sig = q + _hacia(ang, 7.5);
    final m = Offset.lerp(q, sig, .5)!;
    c.save();
    c.translate(m.dx, m.dy);
    c.rotate(ang);
    final esl = Rect.fromCenter(center: Offset.zero, width: 10, height: i.isOdd ? 3.2 : 6);
    c.drawOval(esl, trazo(p.tono(k(0x3a3a44)), 3.4));
    c.drawOval(esl, trazo(p.tono(k(_metal)), 2));
    c.drawArc(esl, pi + .4, 1.2, false, trazo(const Color(0x99ffffff), .8));
    c.restore();
    q = sig;
    // El último eslabón está roto: abierto.
    if (i == 3) {
      c.drawLine(q, q + _hacia(ang + .6, 4), trazo(p.tono(k(_metal)), 2));
    }
  }
  c.restore();
  // La banda.
  final banda = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 11, height: alto * 2 + 6), const Radius.circular(4));
  c.drawRRect(banda, Paint()..shader = Gradient.linear(Offset(-6, -alto), Offset(6, alto), [p.tono(k(aclara(_cuero, .3))), p.tono(k(_cuero)), p.tono(k(oscurece(_cuero, .5)))], const [0, .5, 1]));
  c.drawRRect(banda.deflate(2), trazo(p.tono(k(0xc89a60)).withValues(alpha: .5), .7));
  c.drawRRect(banda, trazo(_linea, 1.3));
  // Púas: hacia afuera por arriba y por abajo, y dos remaches con punta en la cara.
  for (final s in const [-1.0, 1.0]) {
    for (final dx in const [-3.0, 3.0]) {
      final base = Offset(dx, s * (alto + 3));
      final f = Path()
        ..moveTo(base.dx - 2.6, base.dy)
        ..lineTo(base.dx + dx * .4, base.dy + s * 8)
        ..lineTo(base.dx + 2.6, base.dy)
        ..close();
      c.drawPath(f, Paint()..shader = Gradient.linear(base, base + Offset(0, s * 8), [p.tono(k(0xa08a60)), p.tono(k(_hueso))]));
      c.drawPath(f, trazo(_linea, .9));
    }
  }
  for (final y in [-alto * .45, alto * .35]) {
    final f = Path()..addPolygon([Offset(-3.4, y + 2.6), Offset(3.6, y), Offset(-3.4, y - 2.6)], true);
    c.drawPath(f, Paint()..shader = Gradient.linear(Offset(-3, y), Offset(4, y), [p.tono(k(0xb09a70)), p.tono(k(_hueso))]));
    c.drawPath(f, trazo(_linea, .9));
  }
  c.restore();
}

/// Una pata: muslo, pierna y la mano de color óxido con sus garras. [pts] de arriba abajo; el último
/// es donde apoya.
void _pata(Pincel p, List<Offset> pts, List<double> anchos, {double sombra = 0, int semilla = 1}) {
  final c = p.c;
  int k(int v) => mezcla(v, 0x0a0608, sombra);
  final f = _miembro(pts, anchos);
  bulto(p, f, k(_negro), _linea, grosor: 1.4);
  // Lo de abajo es de color óxido, como en los rottweiler.
  final b = f.getBounds();
  c.save();
  c.clipPath(f);
  c.drawRect(Rect.fromLTRB(b.left - 4, b.bottom - b.height * .38, b.right + 4, b.bottom + 4), Paint()..shader = Gradient.linear(Offset(0, b.bottom - b.height * .42), Offset(0, b.bottom), [p.tono(k(_oxido)).withValues(alpha: 0), p.tono(k(_oxido)), p.tono(k(oscurece(_oxido, .3)))], const [0, .3, 1]));
  c.restore();
  _pelaje(p, f, b, semilla: semilla, densidad: .7, sombra: sombra);
  c.drawPath(f, trazo(_linea, 1.4));
  // La mano: ancha, con tres dedos y garras oscuras.
  final pie = pts.last, w = anchos.last;
  final mano = Path()
    ..moveTo(pie.dx - w * 1.1, 0)
    ..quadraticBezierTo(pie.dx - w * 1.2, -w * 1.3, pie.dx, -w * 1.25)
    ..quadraticBezierTo(pie.dx + w * 1.6, -w * 1.1, pie.dx + w * 1.7, 0)
    ..close();
  bulto(p, mano, k(_oxido), _linea, grosor: 1.3);
  for (var i = 0; i < 3; i++) {
    final x = pie.dx - w * .4 + i * w * .7;
    c.drawLine(Offset(x, -w * .9), Offset(x + 1, -1), trazo(_linea.withValues(alpha: .7), 1));
    final g = Path()
      ..moveTo(x + 1.5, -2.6)
      ..quadraticBezierTo(x + 5.5, -2.4, x + 6, 1)
      ..lineTo(x + 2, .2)
      ..close();
    c.drawPath(g, Paint()..color = p.tono(k(0x2a2024)));
    c.drawPath(g, trazo(const Color(0x55ffffff), .5));
  }
}

/// Una cabeza, con (0,0) en el centro del cráneo y el hocico hacia la derecha. [abre] (0 a 1) baja la
/// mandíbula; [fuego] (0 a 1) le enciende la boca; [ceno] es lo que parpadea (1 abierto).
void _cabeza(Pincel p, double t, {required double abre, required double fuego, required double sombra, required double fase, required double ojo}) {
  final c = p.c;
  int k(int v) => mezcla(v, 0x0a0608, sombra);

  // Cuerno y oreja de allá.
  _cuerno(p, const Offset(-12, -17), -.55, 13, sombra + .25);
  _oreja(p, const Offset(-16, -12), -.42, 26, sombra + .25);
  // La melena de atrás de la cabeza.
  final melena = _peludo(const Offset(-14, 2), 15, 15, n: 14, tufo: 6, semilla: 3);
  bulto(p, melena, k(oscurece(_negro, .2)), _linea, grosor: 1.2);

  // La boca abierta: el fondo rojo oscuro, que se enciende con el fuego.
  final mand = .12 + .55 * abre;
  final punta = const Offset(2, 6) + _hacia(mand + .1, 28);
  final hueco = Path()
    ..moveTo(4, 2)
    ..lineTo(33, 1)
    ..lineTo(punta.dx + 2, punta.dy)
    ..lineTo(4, 11)
    ..close();
  c.drawPath(hueco, Paint()..shader = Gradient.radial(const Offset(20, 6), 20, [Color.lerp(p.tono(k(0x6a0e10)), const Color(0xffffe080), fuego)!, Color.lerp(p.tono(k(0x3a0608)), const Color(0xffff6a14), fuego)!], const [0, 1]));
  // La lengua.
  c.drawOval(Rect.fromCenter(center: Offset.lerp(const Offset(14, 9), punta, .35)!, width: 18, height: 6), Paint()..color = p.tono(k(0xb83a40)));

  // La mandíbula de abajo, que gira en la bisagra.
  c.save();
  c.translate(2, 6);
  c.rotate(mand);
  final baja = Path()
    ..moveTo(-6, -2)
    ..lineTo(27, -2)
    ..quadraticBezierTo(30, 2, 26, 6)
    ..quadraticBezierTo(10, 10, -8, 8)
    ..close();
  bulto(p, baja, k(_oxido), _linea, grosor: 1.2);
  // Colmillos de abajo.
  for (final (x, h) in const [(23.0, 6.5), (16.0, 3.6), (11.0, 3.0)]) {
    final d = Path()
      ..moveTo(x - 1.8, -1.6)
      ..lineTo(x + .4, -1.6 - h)
      ..lineTo(x + 1.8, -1.6)
      ..close();
    c.drawPath(d, Paint()..color = p.tono(k(_hueso)));
    c.drawPath(d, trazo(_linea, .7));
  }
  c.restore();

  // El cráneo y el hocico, de una pieza.
  final cara = Path()
    ..moveTo(-22, 6)
    ..cubicTo(-26, -12, -12, -24, 2, -22)
    ..cubicTo(10, -21, 14, -16, 18, -11)
    ..cubicTo(24, -10, 32, -9, 36, -6)
    ..cubicTo(39, -4, 38, 1, 34, 2)
    ..lineTo(9, 3)
    ..cubicTo(4, 10, -6, 16, -14, 14)
    ..cubicTo(-20, 12, -22, 10, -22, 6)
    ..close();
  bulto(p, cara, k(_negro), _linea, luz: const Offset(-2, -18), borde: false);
  c.save();
  c.clipPath(cara);
  // Las marcas de óxido: el hocico, el cachete y la mancha sobre el ojo.
  final marca = Paint()..shader = Gradient.linear(const Offset(10, -8), const Offset(20, 6), [p.tono(k(aclara(_oxido, .15))), p.tono(k(oscurece(_oxido, .2)))]);
  c.drawPath(
    Path()
      ..moveTo(15, -5)
      ..cubicTo(22, -6.5, 30, -5, 36, -2)
      ..lineTo(36, 4)
      ..lineTo(8, 4)
      ..cubicTo(8, 0, 10, -3.5, 15, -5)
      ..close(),
    marca,
  );
  c.drawOval(Rect.fromCenter(center: const Offset(0, 7), width: 17, height: 10), marca);
  c.drawOval(Rect.fromCenter(center: const Offset(5, -16), width: 7, height: 4.4), marca);
  c.restore();
  _pelaje(p, cara, const Rect.fromLTRB(-24, -22, 18, 14), semilla: 7, densidad: .8, sombra: sombra);
  c.drawPath(cara, trazo(_linea, 1.5));
  // Arrugas del gruñido sobre el hocico.
  for (final x in const [19.0, 23.5, 28.0]) {
    c.drawPath(
      Path()
        ..moveTo(x - 1.5, -10)
        ..quadraticBezierTo(x + 1, -8, x + .5, -5.5),
      trazo(_linea.withValues(alpha: .8), 1.1),
    );
  }
  // Colmillos de arriba: el canino largo y dos chicos.
  for (final (x, h) in const [(30.0, 9.0), (24.0, 4.2), (18.0, 3.6), (12.0, 3.0)]) {
    final d = Path()
      ..moveTo(x - 2, 2.2)
      ..lineTo(x - .3, 2.2 + h)
      ..lineTo(x + 1.9, 2.2)
      ..close();
    c.drawPath(d, Paint()..shader = Gradient.linear(Offset(x, 2), Offset(x, 2 + h), [p.tono(k(_hueso)), p.tono(k(0xfff6e0))]));
    c.drawPath(d, trazo(_linea, .8));
  }
  // La nariz.
  c.drawOval(Rect.fromCenter(center: const Offset(35.5, -5), width: 7.5, height: 5.6), Paint()..color = const Color(0xff0c0808));
  c.drawOval(Rect.fromCenter(center: const Offset(34.6, -6.4), width: 3, height: 1.6), Paint()..color = const Color(0x88ffffff));

  // El ojo: una brasa de ámbar, rasgado y de pocos amigos.
  const o = Offset(9, -9);
  c.drawCircle(o, 10, Paint()..shader = Gradient.radial(o, 10, [Color.fromRGBO(255, 150, 30, (.45 + .3 * fuego) * (1 - sombra * .6)), const Color(0x00ff8a1e)]));
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(.22);
  c.scale(1.35, 1.35 * ojo);
  final almendra = Path()
    ..moveTo(-5.5, 0)
    ..quadraticBezierTo(0, -4.4, 5.5, -.6)
    ..quadraticBezierTo(0, 3.4, -5.5, 0)
    ..close();
  c.drawPath(almendra, Paint()..shader = Gradient.radial(const Offset(.5, -.4), 5.5, [const Color(0xfffff2b0), p.tono(k(0xffa418)), p.tono(k(0xc84a08))], const [0, .45, 1]));
  c.drawOval(Rect.fromCenter(center: const Offset(.8, -.4), width: 1.8, height: 3.8), Paint()..color = const Color(0xff1a0604));
  c.drawCircle(const Offset(-1.6, -1.4), .9, Paint()..color = const Color(0xffffffff));
  c.drawPath(almendra, trazo(_linea, .9));
  c.restore();
  // La ceja: baja hacia el hocico, enojada.
  c.drawPath(
    Path()
      ..moveTo(1, -15.5)
      ..quadraticBezierTo(9, -15, 17, -10.5),
    trazo(_linea, 2.6),
  );

  // Cuerno y oreja de acá.
  _oreja(p, const Offset(-6, -16), -.25, 28, sombra);
  _cuerno(p, const Offset(3, -19), .1, 15, sombra);

  // Lenguas de fuego que se escapan por la comisura.
  final llama = .35 + .65 * fuego;
  _llama(c, const Offset(31, 3), 10 + 16 * fuego, 3.2 + 2 * fuego, t, giro: -1.2 + sin(t * 5 + fase) * .15, a: llama * (1 - sombra * .5), semilla: fase.round());
}

/// Una oreja puntiaguda que nace en [o], inclinada [giro] y de [largo].
void _oreja(Pincel p, Offset o, double giro, double largo, double sombra) {
  final c = p.c;
  int k(int v) => mezcla(v, 0x0a0608, sombra.clamp(0, .8));
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(giro);
  final f = Path()
    ..moveTo(-7, 2)
    ..quadraticBezierTo(-8, -largo * .6, -1, -largo)
    ..quadraticBezierTo(8, -largo * .55, 8, 2)
    ..close();
  bulto(p, f, k(_negro), _linea, grosor: 1.3);
  final dentro = Path()
    ..moveTo(-2, 0)
    ..quadraticBezierTo(-3, -largo * .5, 0, -largo * .8)
    ..quadraticBezierTo(5, -largo * .45, 5, 0)
    ..close();
  c.drawPath(dentro, Paint()..shader = Gradient.linear(Offset(0, -largo), Offset.zero, [p.tono(k(0x8a2a18)), p.tono(k(_oxido))]));
  c.restore();
}

/// Un cuernito de hueso, curvo hacia adelante, con sus anillos.
void _cuerno(Pincel p, Offset o, double giro, double largo, double sombra) {
  final c = p.c;
  int k(int v) => mezcla(v, 0x0a0608, sombra.clamp(0, .8));
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(giro);
  final f = Path()
    ..moveTo(-3.6, 1)
    ..quadraticBezierTo(-3, -largo * .7, largo * .55, -largo)
    ..quadraticBezierTo(2, -largo * .5, 3.6, 1)
    ..close();
  c.drawPath(f, Paint()..shader = Gradient.linear(Offset.zero, Offset(largo * .5, -largo), [p.tono(k(0x9a8460)), p.tono(k(_hueso)), p.tono(k(0xfff8e4))], const [0, .55, 1]));
  for (var i = 1; i < 4; i++) {
    final y = -largo * i * .2;
    c.drawLine(Offset(-3.2 + i * .9, y), Offset(2.6 + i * .7, y + 1), trazo(_linea.withValues(alpha: .45), .8));
  }
  c.drawPath(f, trazo(_linea, 1.1));
  c.restore();
}

/// Cerberus de lado, mirando a la derecha. [accion] baja de 1 a 0 mientras ataca: las tres cabezas se
/// echan atrás, se lanzan con las bocas abiertas y vuelven. [t] en segundos: respira, las cabezas se
/// mueven cada una a su ritmo, parpadean y grunen, y la cola se mece.
void dibujarCerberus(Pincel p, {double accion = 0, double t = 0}) {
  final c = p.c;
  final k = accion > 0 ? 1 - accion : 0.0;
  final atras = accion > 0 ? _suave(0, .3, k) * (1 - _suave(.3, .42, k)) : 0.0;
  final lanza = accion > 0 ? _suave(.3, .45, k) * (1 - _suave(.78, 1, k)) : 0.0;
  final respira = sin(t * 2.2);

  // ---- La cola: sale de la grupa, sube en curva y acaba en fuego.
  final mece = sin(t * 3.1);
  final cola = [const Offset(-54, -68), Offset(-72, -78 + mece), Offset(-84 + mece * 3, -98), Offset(-80 + mece * 6, -116)];
  final fc = _miembro(cola, const [7, 6, 4.5, 2.8]);
  bulto(p, fc, _negro, _linea, grosor: 1.3);
  _pelaje(p, fc, fc.getBounds(), semilla: 5, densidad: .6);
  _llama(c, cola.last + const Offset(0, 2), 26, 7, t, giro: mece * .25 - .1, semilla: 2);

  // ---- Las patas de allá, más oscuras.
  _pata(p, [const Offset(-44, -48), const Offset(-36, -26), const Offset(-46, -12), const Offset(-44, -3)], const [17, 9, 7, 6.8], sombra: .4, semilla: 11);
  _pata(p, [const Offset(18, -48), const Offset(20, -24), const Offset(18, -3)], const [13, 8, 7.2], sombra: .4, semilla: 12);

  // ---- Cuerpo: macizo, con la panza y el pecho color óxido. Respira.
  c.save();
  c.translate(0, -respira * .8);
  final cuerpo = _peludo(const Offset(-12, -60), 48, 27, n: 30, tufo: 4.5, semilla: 21);
  bulto(p, cuerpo, _negro, _linea, luz: const Offset(-24, -90), borde: false);
  c.save();
  c.clipPath(cuerpo);
  c.drawOval(Rect.fromCenter(center: const Offset(-6, -32), width: 112, height: 26), Paint()..shader = Gradient.linear(const Offset(0, -46), const Offset(0, -30), [p.tono(_oxido).withValues(alpha: 0), p.tono(_oxido), p.tono(oscurece(_oxido, .35))], const [0, .45, 1]));
  c.restore();
  _pelaje(p, cuerpo, const Rect.fromLTRB(-66, -90, 40, -30), semilla: 22);
  c.drawPath(cuerpo, trazo(_linea, 1.6));
  // Un brillo de piel que recorre el lomo.
  destelloPiel(c, cuerpo, const Rect.fromLTRB(-66, -90, 40, -30), (t * .23) % 1.6 / 1.6, const Color(0x40ffa060), ancho: 22);
  // El pecho, con su mechón.
  final pecho = _peludo(const Offset(24, -56), 21, 24, n: 16, tufo: 5, semilla: 23);
  bulto(p, pecho, _negro, _linea, luz: const Offset(16, -78), grosor: 1.4);
  c.save();
  c.clipPath(pecho);
  c.drawOval(Rect.fromCenter(center: const Offset(28, -44), width: 26, height: 30), Paint()..color = p.tono(_oxido).withValues(alpha: .85));
  c.restore();
  _pelaje(p, pecho, const Rect.fromLTRB(0, -82, 48, -30), semilla: 24);
  c.restore();

  // ---- Los cuellos y las cabezas: primero las de atrás.
  void cabeza(int i) {
    final (o, esc, sombra, fase) = _cabezas[i];
    // Cada una se mece a su ritmo y de vez en cuando lanza un mordisco al aire.
    final mordisco = pow(max(0.0, sin(t * 1.1 + fase * 1.7)), 12).toDouble();
    final giro = sin(t * 1.5 + fase) * .05 - mordisco * .06 - atras * .32 + lanza * .14;
    final mueve = Offset(sin(t * 1.5 + fase) * 1.2 - atras * 9 + lanza * 7 + mordisco * 3, cos(t * 1.8 + fase) * 1.2 - respira * .8 - atras * 4);
    final centro = o + mueve * esc;
    // El cuello, del lomo a la nuca, con su collar.
    final base = i == 1 ? const Offset(18, -66) : Offset(o.dx - 6, -74);
    final nuca = centro + Offset(-8, 8) * esc;
    final cuello = _miembro([base, Offset.lerp(base, nuca, .5)!, nuca], [16 * esc + 2, 14 * esc, 12 * esc]);
    bulto(p, cuello, mezcla(_negro, 0x0a0608, sombra), _linea, grosor: 1.3);
    _pelaje(p, cuello, cuello.getBounds(), semilla: 30 + i, sombra: sombra);
    final dir = (nuca - base).direction;
    _collar(p, Offset.lerp(base, nuca, .62)!, dir + pi / 2, 11 * esc + 1, t, fase, sombra: sombra);
    c.save();
    c.translate(centro.dx, centro.dy);
    c.rotate(giro);
    c.scale(esc);
    final grune = .18 + .1 * sin(t * 3 + fase * 2) + mordisco * .5;
    final parpadea = sin(t * .7 + fase * 2.3).abs() > .992 ? .15 : 1.0;
    _cabeza(p, t, abre: max(grune, lanza * 1.1).clamp(0, 1), fuego: max(lanza, atras * .5), sombra: sombra, fase: fase, ojo: parpadea);
    c.restore();
  }

  cabeza(2);
  cabeza(0);

  // ---- Las patas de acá.
  _pata(p, [const Offset(-36, -52), const Offset(-26, -28), const Offset(-38, -13), const Offset(-36, -3)], const [20, 10, 7.8, 7.6], semilla: 13);
  _pata(p, [const Offset(32, -50), const Offset(35, -24), const Offset(34, -3)], const [15, 9, 8], semilla: 14);

  // ---- La cabeza del medio, delante de todo.
  cabeza(1);
}

/// El calor que lo rodea: un resplandor que titila, el suelo agrietado con brasas y chispas que suben.
/// [fuerza]: 1 normal, más al atacar.
void dibujarAuraCerberus(Canvas c, double t, {double fuerza = 1}) {
  final titila = .85 + .1 * sin(t * 11) + .05 * sin(t * 23 + 1);
  final a = (fuerza * titila).clamp(0.0, 2.0);
  const o = Offset(0, -76);
  c.drawCircle(o, 118, Paint()..shader = Gradient.radial(o, 118, [Color.fromRGBO(255, 90, 20, .26 * a), Color.fromRGBO(210, 30, 10, .12 * a), const Color(0x00a01008)], const [0, .55, 1]));
  // El suelo encendido bajo sus patas.
  c.save();
  c.scale(1, .2);
  c.drawCircle(Offset.zero, 100, Paint()..shader = Gradient.radial(Offset.zero, 100, [Color.fromRGBO(255, 120, 30, .4 * a), const Color(0x00ff5010)]));
  c.restore();
  // Grietas con lava.
  for (final g in const [
    [Offset(-70, 1), Offset(-52, -1), Offset(-44, 2), Offset(-26, 0)],
    [Offset(4, 1), Offset(22, 3), Offset(40, 0), Offset(64, 2), Offset(80, 0)],
    [Offset(40, 0), Offset(50, -2), Offset(58, -3)],
  ]) {
    final f = Path()..addPolygon(g, false);
    c.drawPath(f, trazo(Color.fromRGBO(255, 90, 20, .35 * a), 4)..blendMode = BlendMode.plus);
    c.drawPath(f, trazo(Color.fromRGBO(255, 200, 90, (.55 + .25 * sin(t * 3)) * min(1, a)), 1.2));
  }
  // Chispas que suben girando.
  for (var i = 0; i < 14; i++) {
    final s = (t * (.35 + i % 3 * .1) + i * .41) % 1, g = i * 2.399;
    final q = Offset(cos(g) * (30 + 50 * s) + sin(t * 2 + i) * 6, -10 - s * 150 + sin(g) * 10);
    final v = sin(s * pi) * min(1.0, a);
    c.drawCircle(q, 4.5 * (1 - s) + 1.5, Paint()..color = Color.fromRGBO(255, 90, 20, .22 * v));
    c.drawCircle(q, 1.4 * (1 - s) + .7, Paint()..color = Color.fromRGBO(255, 210, 120, .95 * v));
  }
  // Humo que sale de entre las patas.
  for (var i = 0; i < 5; i++) {
    final s = (t * .25 + i * .2) % 1, x = -70 + i * 36.0 + sin(t + i) * 6;
    final q = Offset(x - s * 20, -6 - s * 30), r = 10 + 18 * s;
    c.drawCircle(q, r, Paint()..shader = Gradient.radial(q, r, [Color.fromRGBO(120, 100, 100, .14 * sin(s * pi)), const Color(0x00786464)]));
  }
}

/// El ataque: tres chorros de fuego, uno por boca, que vuelan hasta el rival (en x = [alcance], con el
/// cuerpo cerca de y = -60). [u] va de 0 a 1: salen, pegan y se apagan. [fuerza] los agranda.
void dibujarLlamaradaCerberus(Canvas c, double t, double u, {double alcance = 190, double fuerza = 1}) {
  if (u <= 0 || u >= 1) return;
  final sale = _suave(0, .38, u), apaga = 1 - _suave(.72, 1, u), pega = _suave(.3, .42, u);
  final blanco = Offset(alcance, -62);
  for (final (i, b) in bocasCerberus.indexed) {
    final destino = blanco + Offset(-6, (i - 1) * 14.0);
    final cola = _suave(.55, .95, u);
    // La curva del chorro: sale recto y cae sobre el rival.
    final medio = Offset.lerp(b, destino, .5)! + Offset(0, -18 + i * 6);
    Offset en(double s) {
      final v = 1 - s;
      return b * (v * v) + medio * (2 * v * s) + destino * (s * s);
    }

    const n = 40;
    for (var j = n; j >= 0; j--) {
      final s = j / n;
      if (s > sale || s < cola) continue;
      final q = en(s) + Offset(0, sin(t * 22 + j * 1.3 + i) * 2.5 * s);
      final r = (4 + 8 * s) * fuerza * (.85 + .15 * sin(t * 30 + j)) * apaga;
      c.drawCircle(q, r * 1.7, Paint()..shader = Gradient.radial(q, r * 1.7, [Color.fromRGBO(255, 80, 20, .35 * apaga), const Color(0x00c01008)]));
      c.drawCircle(q, r, Paint()..shader = Gradient.radial(q, r, [Color.fromRGBO(255, 248, 210, .95 * apaga), Color.fromRGBO(255, 170, 40, .85 * apaga), Color.fromRGBO(230, 50, 10, 0)], const [0, .45, 1]));
    }
    // El fogonazo de la boca.
    if (u < .8) c.drawCircle(b, 12 * fuerza, Paint()..shader = Gradient.radial(b, 12 * fuerza, [Color.fromRGBO(255, 240, 180, .9 * apaga), const Color(0x00ff8a1e)]));
  }
  // El estallido sobre el rival.
  if (pega > 0) {
    final r = (26 + 30 * pega) * fuerza;
    c.drawCircle(blanco, r, Paint()..shader = Gradient.radial(blanco, r, [Color.fromRGBO(255, 250, 220, .8 * apaga), Color.fromRGBO(255, 120, 20, .5 * apaga), const Color(0x00d02008)], const [0, .4, 1]));
    for (var i = 0; i < 7; i++) {
      final g = -pi / 2 + (i - 3) * .42;
      _llama(c, blanco + Offset(cos(g) * 10, 14), (24 + 14 * sin(t * 9 + i)) * fuerza * pega, 7 * fuerza, t, giro: g + pi / 2, a: apaga, semilla: i);
    }
  }
}
