import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Miembro redondeado (brazo, pierna): cápsula con volumen.
void _miembro(Pincel p, Offset a, Offset b, double ra, double rb, int col) {
  final d = b - a;
  if (d.distance < .1) return;
  var n = Offset(-d.dy, d.dx) / d.distance;
  if (n.dy > 0 || (n.dy == 0 && n.dx > 0)) n = -n;
  final m = (a + b) / 2, g = max(ra, rb);
  final pt = Paint()
    ..shader = Gradient.linear(m + n * g, m - n * g,
        [p.tono(col, 1.35), p.tono(col, 1), p.tono(col, .5)], [0, .4, 1]);
  p.c.drawPath(
    Path()
      ..addPolygon([a + n * ra, b + n * rb, b - n * rb, a - n * ra], true),
    pt,
  );
  p.c.drawCircle(a, ra, pt);
  p.c.drawCircle(b, rb, pt);
}

Offset _pol(Offset o, double ang, double l) => o + Offset(sin(ang), cos(ang)) * l;

/// El niño del rayo, con su gorra vinotinto. Pies en (0,0), mira a la derecha, mide unos 142 px.
void dibujarHeroe(Pincel p,
    {required double fase, required double correr, required bool suelo, required double vy, required double apunta, required double t, double fogonazo = 0, double agache = 0}) {
  const jean = 0x3f68b8, franela = 0xf6f4ee, sueter = 0x2f7fe0, piel = 0xffdcc0, zapato = 0xe23a34, gorra = 0x7a1230, pelo = 0x8a5428;
  final c = p.c;
  c.save();
  final rebote = suelo ? -(sin(fase * 2)).abs() * 5 * correr + sin(t * 2.4) * 1.2 * (1 - correr) : 0.0;
  c.scale(1 + .06 * agache, 1 - .18 * agache);
  c.translate(0, rebote * (1 - agache) + 34 * agache);
  if (correr > .2 && suelo && agache < .3) c.rotate(.09 * correr);

  void pierna(double f, double tono) {
    double muslo, rod;
    if (!suelo) {
      muslo = tono < 1 ? -.5 : .75;
      rod = vy < 0 ? (tono < 1 ? -.9 : -1.15) : (tono < 1 ? -.35 : -.6);
    } else {
      muslo = sin(f) * .95 * correr + (tono < 1 ? -.08 : .10) * (1 - correr);
      rod = -(max(0, sin(f + 2.1)) * 1.5 + .12) * correr;
    }
    final ag = sin(f) * .35 * correr;
    muslo += ((tono < 1 ? -1.0 : 1.35) + ag - muslo) * agache;
    rod += ((tono < 1 ? -.5 : -2.4) - ag - rod) * agache;
    final cad = Offset(tono < 1 ? -3 : 3, -50);
    final ro = _pol(cad, muslo, 23), pie = _pol(ro, muslo + rod, 21);
    final col = tono < 1 ? 0x2c4a88 : jean;
    _miembro(p, cad, ro, 10, 8, col);
    _miembro(p, ro, pie, 8, 7, col);
    // Ruedo doblado y media blanca.
    final d = (pie - ro) / 21;
    _miembro(p, ro + d * 14, ro + d * 16, 8.4, 8.4, tono < 1 ? 0x4a6aa8 : 0x7ea2e0);
    final an = muslo + rod;
    Offset q(double x, double y) => pie + Offset(cos(an) * x + sin(an) * y, -sin(an) * x + cos(an) * y);
    // Zapato deportivo: rojo, con punta y suela blancas.
    _miembro(p, q(-2, 1), q(11, 3), 8, 6.5, tono < 1 ? 0xa82824 : zapato);
    p.bola(q(15, 4).dx, q(15, 4).dy, 5, 5, 0xf4f2ee);
    _miembro(p, q(-6, 8.5), q(16, 8.5), 2.6, 2.6, 0xf8f6f0);
    p.linea(q(3, -3), q(8, -1), 1.8, p.tono(0xffffff));
  }

  // Bufanda roja al viento.
  final viento = .35 + .65 * correr, onda = sin(t * 9) * 5 * viento;
  for (final (dy, col) in const [(7.0, 0xb8242c), (0.0, 0xe8343a)]) {
    p.camino(
      Path()
        ..moveTo(-4, -92)
        ..cubicTo(-18, -92 + dy, -26, -84 + onda + dy, -32 - 22 * viento, -88 + onda * 1.4 + dy + 18 * (1 - viento))
        ..lineTo(-28 - 22 * viento, -75 + onda * 1.4 + dy + 18 * (1 - viento))
        ..cubicTo(-22, -74 + onda + dy, -14, -80 + dy, -2, -80)
        ..close(),
      col,
      vert: true,
      a: 1.15,
      z: .8,
    );
  }

  // Brazo de atrás.
  final br = -sin(fase) * .8 * correr + (suelo ? .1 : -1.1);
  const hombro = Offset(-5, -84);
  final codoA = _pol(hombro, -br, 16), manoA = _pol(codoA, -br + .7, 14);
  _miembro(p, hombro, codoA, 7, 6, 0x2058a8);
  _miembro(p, codoA, manoA, 5, 4.6, 0xe8bc9c);
  p.bola(manoA.dx, manoA.dy, 6, 6, piel);

  pierna(fase + pi, .7);
  pierna(fase, 1);

  // Franela con el relámpago y suéter abierto.
  _miembro(p, const Offset(0, -55), const Offset(2, -80), 13, 15.5, sueter);
  p.camino(
    Path()
      ..moveTo(4, -92)
      ..quadraticBezierTo(0, -70, 3, -44)
      ..quadraticBezierTo(14, -46, 14, -58)
      ..quadraticBezierTo(19, -80, 14, -90)
      ..close(),
    franela,
    vert: true,
    a: 1.1,
    z: .85,
  );
  c.drawPath(
    Path()..addPolygon(const [Offset(13, -84), Offset(6, -70), Offset(10, -70), Offset(7, -58), Offset(16, -74), Offset(11, -74)], true),
    Paint()..color = p.tono(0xffb818, 1.1),
  );
  p.linea(const Offset(3.5, -90), const Offset(2.5, -46), 1.6, p.tono(0x1c4c90));
  p.caja(-13, -50, 27, 6, 0x5a3a20, vert: true, rad: 3);
  // Nudo de la bufanda.
  _miembro(p, const Offset(-7, -90), const Offset(14, -89), 6, 5.5, 0xe8343a);

  // Cabeza grande de niño.
  for (final (x, y) in const [(-18.0, -112.0), (-19.0, -104.0), (-14.0, -98.0)]) {
    p.poli([Offset(x - 6, y + 5), Offset(x + 4, y - 9), Offset(x + 12, y + 3)], pelo);
  }
  // Sombra suave, para que la cara se vea clara.
  c.drawOval(
    Rect.fromCenter(center: const Offset(6, -112), width: 48, height: 46),
    Paint()..shader = Gradient.radial(const Offset(12, -114), 34, [p.tono(piel, 1.12), p.tono(piel, 1.06), p.tono(0xf0b896)], [0, .6, 1]),
  );
  // Pelo de los lados y oreja.
  p.camino(
    Path()
      ..moveTo(-17, -124)
      ..quadraticBezierTo(-21, -106, -13, -95)
      ..quadraticBezierTo(-9, -104, -5, -106)
      ..lineTo(-2, -126)
      ..close(),
    pelo,
  );
  p.bola(-4, -110, 5.5, 6.5, 0xf6c4a4);
  p.linea(const Offset(-5, -112), const Offset(-4, -108), 1.6, p.tono(0xd89878));
  // Ojos grandes.
  final parpadea = t % 3.4 > 3.28;
  for (final (x, r) in const [(13.0, 6.6), (24.5, 5.4)]) {
    if (parpadea) {
      p.linea(Offset(x - r * .7, -111), Offset(x + r * .7, -111), 2.2, p.tono(0x3a2416));
      continue;
    }
    c.drawOval(Rect.fromCenter(center: Offset(x, -112), width: r * 1.75, height: r * 2.4), Paint()..color = const Color(0xffffffff));
    c.drawOval(Rect.fromCenter(center: Offset(x + 1.6, -111), width: r * 1.15, height: r * 1.7), Paint()..color = const Color(0xff2c84d8));
    c.drawOval(Rect.fromCenter(center: Offset(x + 2, -111), width: r * .66, height: r * 1.1), Paint()..color = const Color(0xff10203c));
    c.drawCircle(Offset(x + 3, -114), r * .27, Paint()..color = const Color(0xffffffff));
  }
  p.linea(const Offset(7, -121), const Offset(17, -121.5), 2.6, p.tono(pelo, .8));
  p.linea(const Offset(22, -121), const Offset(28, -119), 2.4, p.tono(pelo, .8));
  // Cachetes, nariz, pecas y sonrisa.
  c.drawOval(const Rect.fromLTWH(3, -104, 10, 6), Paint()..color = const Color(0x55ff6a5a));
  c.drawOval(const Rect.fromLTWH(22, -104, 7, 5), Paint()..color = const Color(0x55ff6a5a));
  p.bola(29, -106, 3.6, 3.2, 0xffcdb0);
  for (final o in const [Offset(6, -104), Offset(10, -105), Offset(9, -101.5)]) {
    c.drawCircle(o, .9, Paint()..color = const Color(0x99b86a40));
  }
  final sonrisa = Path()
    ..moveTo(12, -99.5)
    ..quadraticBezierTo(20, -98, 26, -101)
    ..quadraticBezierTo(22, -91.5, 12, -99.5)
    ..close();
  c.drawPath(sonrisa, Paint()..color = const Color(0xff8a2a2a));
  p.linea(const Offset(14, -99), const Offset(24, -99.6), 1.8, const Color(0xffffffff));
  // Mechones que se salen de la gorra.
  for (final pts in const [
    [Offset(2, -128), Offset(6, -117), Offset(13, -128)],
    [Offset(10, -128), Offset(16, -119), Offset(21, -128)],
    [Offset(18, -128), Offset(26, -121), Offset(28, -128)],
  ]) {
    p.poli(pts, pelo, vert: true, a: .9, z: 1.25);
  }
  // Gorra vinotinto de béisbol, con la visera hacia adelante.
  final copa = Path()
    ..moveTo(-20, -123)
    ..quadraticBezierTo(-22, -152, 5, -152)
    ..quadraticBezierTo(28, -151, 30, -128)
    ..quadraticBezierTo(6, -134, -20, -123);
  c.drawPath(
    copa,
    Paint()
      ..shader = Gradient.radial(const Offset(0, -147), 42, [p.tono(gorra, 1.7), p.tono(gorra, 1), p.tono(gorra, .6)], [0, .45, 1]),
  );
  for (final (fin, ctrl) in const [(Offset(-13, -127), Offset(-12, -143)), (Offset(5, -134), Offset(4, -142))]) {
    c.drawPath(
      Path()
        ..moveTo(4, -152)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, fin.dx, fin.dy),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = p.tono(gorra, .5),
    );
  }
  p.bola(4, -152, 3.2, 2.4, 0xa01c44);
  p.camino(
    Path()
      ..moveTo(20, -132)
      ..quadraticBezierTo(42, -135, 52, -124)
      ..quadraticBezierTo(38, -121, 22, -124)
      ..close(),
    0x5c0c24,
    vert: true,
    a: 1.5,
    z: .8,
  );
  // La V dorada.
  final v = Path()
    ..addPolygon(const [Offset(9, -147), Offset(13.5, -147), Offset(17, -138), Offset(20.5, -147), Offset(25, -147), Offset(19, -131.5), Offset(15, -131.5)], true);
  c.drawPath(v, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..color = const Color(0xffffffff));
  c.drawPath(v, Paint()..color = p.tono(0xffd24a, 1.1));

  // Brazo con el lanzarrayos.
  c.save();
  const h2 = Offset(4, -84);
  c.translate(h2.dx, h2.dy);
  c.rotate(apunta - fogonazo * .8);
  _miembro(p, Offset.zero, const Offset(16, 12), 7.5, 6.8, sueter);
  _miembro(p, const Offset(16, 12), const Offset(30, 15), 5, 4.8, piel);
  _miembro(p, const Offset(28, 15), const Offset(44, 15), 8, 7, 0xe8ecf4);
  for (final x in [33.0, 39.0, 45.0]) {
    p.linea(Offset(x, 8), Offset(x, 22), 2.6, Color.lerp(const Color(0xff38c8ff), const Color(0xffffffff), .5 + .5 * sin(t * 8 - x))!);
  }
  p.poli(const [Offset(46, 9), Offset(55, 6), Offset(55, 24), Offset(46, 21)], 0xffc020, vert: true);
  c.drawOval(const Rect.fromLTWH(52, 6, 6, 18), Paint()..color = const Color(0xfffffbe0));
  p.resplandor(57, 15, 24 + fogonazo * 320, Color(fogonazo > 0 ? 0xfffff4c0 : 0x88ffeeb0));
  p.bola(31, 18, 5.5, 5, piel);
  c.restore();
  c.restore();
}

class PielIguana {
  const PielIguana(this.cuerpo, this.cabeza, this.puas, this.raya, this.panza);
  final int cuerpo, cabeza, puas, raya, panza;
}

const pielVerde = PielIguana(0x5c9c34, 0x6cae40, 0xf08a28, 0x2f5c24, 0xbcd27a);
const pielNaranja = PielIguana(0xb87a2c, 0xc98a38, 0x9a3a1c, 0x6a4018, 0xe8cc8c);
const pielVolcan = PielIguana(0x55565e, 0x2f93a8, 0x2a2a32, 0x303038, 0x94948c);

/// Iguana mirando a la derecha; patas en y = 0.
void dibujarIguana(Pincel p, PielIguana k,
    {required double t, double paso = 0, double boca = 0, double golpe = 0, bool mareada = false, bool planea = false, bool furia = false}) {
  final c = p.c;
  const n = 30;
  Offset centro(double s) {
    final sube = Curva.suave((s / .58).clamp(0, 1));
    return Offset(-128 + s * 186, -(9 + 25 * sube + (s > .72 ? (s - .72) * 34 : 0)) + sin(t * 5.5 - s * 7) * 9 * (1 - s) * (1 - s));
  }

  double radio(double s) => s < .52
      ? 2 + 12 * pow(s / .52, 1.3).toDouble()
      : s < .75
          ? 14 + 8.5 * Curva.suave((s - .52) / .23)
          : 22.5 - 9 * Curva.suave((s - .75) / .25);

  void pata(Offset cad, double f, bool lejos, bool tras) {
    final col = lejos ? Pincelito.oscuro(k.cuerpo, .6) : k.cuerpo;
    final mov = planea ? 0.0 : paso;
    final pie = planea
        ? cad + Offset(tras ? -22 : 24, 12)
        : Offset(cad.dx + (tras ? 4 : 8) + cos(f) * 15 * mov, -5 - max(0, sin(f)) * 11 * mov);
    final rod = Offset.lerp(cad, pie, .5)! + Offset(tras ? 11 : -11, -5);
    _miembro(p, cad, rod, tras ? 13 : 10, 7, col);
    _miembro(p, rod, pie, 7, 5, col);
    for (var i = -1; i <= 1; i++) {
      final d = pie + Offset(12.0 - i.abs() * 2, 3 + i * 2.0);
      _miembro(p, pie, d, 3.6, 2.2, col);
      p.linea(d, d + const Offset(5, 2), 1.8, p.tono(0x2c2620));
    }
  }

  final f = t * 11;
  pata(const Offset(-14, -30), f + pi, true, true);
  pata(const Offset(38, -32), f, true, false);

  // Púas (detrás del lomo).
  for (var i = 0; i < 26; i++) {
    final s = .2 + i * .031, o = centro(s), r = radio(s);
    final alto = (furia ? 1.4 : 1) * (5 + 15 * sin(pi * ((s - .15) / .95).clamp(0, 1)));
    p.poli([
      Offset(o.dx - 4, o.dy - r + 3),
      Offset(o.dx - 7 - alto * .45, o.dy - r - alto),
      Offset(o.dx + 5, o.dy - r + 3),
    ], k.puas, vert: true, a: 1.35, z: .7);
  }

  // Cuerpo y cola.
  final arriba = <Offset>[], abajo = <Offset>[];
  for (var i = 0; i <= n; i++) {
    final s = i / n, o = centro(s), r = radio(s);
    arriba.add(Offset(o.dx, o.dy - r));
    abajo.add(Offset(o.dx, o.dy + r));
  }
  final cuerpo = Path()..addPolygon([...arriba, ...abajo.reversed], true);
  c.drawPath(
    cuerpo,
    Paint()
      ..shader = Gradient.linear(const Offset(0, -64), const Offset(0, -6), [
        p.tono(k.cuerpo, 1.6),
        p.tono(k.cuerpo, 1.05),
        p.tono(k.cuerpo, .62),
        p.tono(k.panza, .72),
      ], [0, .32, .68, 1]),
  );
  c.save();
  c.clipPath(cuerpo);
  // Rayas de la cola y manchas del lomo.
  for (var i = 0; i < 9; i++) {
    final s = .04 + i * .065, o = centro(s);
    c.drawRect(Rect.fromCenter(center: o, width: 6, height: 60), Paint()..color = p.tono(k.raya).withValues(alpha: .75));
  }
  for (var i = 0; i < 4; i++) {
    c.drawPath(
      Path()
        ..moveTo(-12.0 + i * 16, -66)
        ..quadraticBezierTo(-4.0 + i * 16, -45, -14.0 + i * 16, -28)
        ..quadraticBezierTo(-12.0 + i * 16, -46, -18.0 + i * 16, -66),
      Paint()..color = p.tono(k.raya).withValues(alpha: .5),
    );
  }
  // Escamas.
  final esc = Paint()
    ..style = PaintingStyle.stroke
    ..color = const Color(0x2a000000);
  for (var y = -62.0; y < -4; y += 6) {
    for (var x = -66.0 + (y ~/ 6).isEven.hashCode % 2 * 4; x < 62; x += 8) {
      c.drawArc(Rect.fromLTWH(x, y, 8, 7), .3, 2.4, false, esc);
    }
  }
  c.restore();
  // Filo de luz en el lomo.
  c.drawPath(
    Path()..addPolygon(arriba.map((o) => o + const Offset(0, 1)).toList(), false),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = p.tono(k.cabeza, 1.9).withValues(alpha: .6),
  );

  pata(const Offset(-20, -28), f, false, true);
  pata(const Offset(32, -30), f + pi, false, false);

  // Cabeza.
  c.save();
  c.translate(58, -46);
  c.rotate(sin(t * 5.5) * .05 - boca * .22 + (mareada ? .35 : 0));
  // Papada.
  final pap = Path()
    ..moveTo(-12, 4)
    ..quadraticBezierTo(0, 40, 10, 30)
    ..quadraticBezierTo(18, 18, 18, 8)
    ..close();
  p.camino(pap, k.cabeza, vert: true, a: 1, z: .55);
  // Mandíbula.
  c.save();
  c.translate(-4, 3);
  c.rotate(boca * .5);
  if (boca > .05) {
    c.drawPath(Path()..addPolygon(const [Offset(0, 0), Offset(40, -2), Offset(40 * .98, -14), Offset(6, -12)], true), Paint()..color = const Color(0xff6a1420));
  }
  p.camino(
    Path()
      ..moveTo(-8, 0)
      ..lineTo(42, 1)
      ..quadraticBezierTo(43, 8, 30, 10)
      ..quadraticBezierTo(8, 15, -10, 8)
      ..close(),
    k.cabeza, vert: true, a: .95, z: .5,
  );
  if (boca > .05) {
    for (var i = 0; i < 5; i++) {
      p.poli([Offset(14.0 + i * 6, 1), Offset(16.5 + i * 6, -6), Offset(19.0 + i * 6, 1)], 0xfff4dc);
    }
  }
  c.restore();
  // Cráneo.
  final cr = Path()
    ..moveTo(-18, 4)
    ..quadraticBezierTo(-20, -20, 0, -22)
    ..quadraticBezierTo(18, -24, 30, -13)
    ..quadraticBezierTo(44, -9, 43, 0)
    ..quadraticBezierTo(42, 4, 34, 4)
    ..close();
  c.drawPath(
    cr,
    Paint()
      ..shader = Gradient.radial(const Offset(4, -20), 46,
          [p.tono(k.cabeza, 1.65), p.tono(k.cabeza, 1.05), p.tono(k.cabeza, .5)], [0, .45, 1]),
  );
  if (boca > .05) {
    for (var i = 0; i < 5; i++) {
      p.poli([Offset(12.0 + i * 6, 3), Offset(14.5 + i * 6, 10), Offset(17.0 + i * 6, 3)], 0xfff4dc);
    }
  }
  p.linea(const Offset(2, 4), const Offset(40, 3), 1.4, const Color(0x88000000));
  for (var i = 0; i < 9; i++) {
    c.drawCircle(Offset(6.0 + i * 3.8, -1 + (i % 2) * 1.5), 1.3, Paint()..color = const Color(0x30000000));
  }
  c.drawOval(const Rect.fromLTWH(36, -8, 3.5, 2.5), Paint()..color = const Color(0xaa000000));
  p.bola(-9, 0, 7.5, 7.5, k.panza);
  // Ojo.
  p.bola(10, -12, 8, 7.5, Pincelito.oscuro(k.cabeza, .75));
  final ojo = furia ? const Color(0xffff5a20) : const Color(0xffffc81e);
  c.drawCircle(const Offset(11, -12), 5.8, Paint()..shader = Gradient.radial(const Offset(11, -12), 6, [const Color(0xfffff6a0), ojo]));
  if (mareada) {
    p.linea(const Offset(7, -16), const Offset(15, -8), 2, const Color(0xff201008));
    p.linea(const Offset(15, -16), const Offset(7, -8), 2, const Color(0xff201008));
  } else {
    c.drawOval(const Rect.fromLTWH(10, -17, 3.4, 10), Paint()..color = const Color(0xff140c06));
    c.drawCircle(const Offset(10, -14.5), 1.3, Paint()..color = const Color(0xffffffff));
    _miembro(p, const Offset(2, -18), const Offset(19, -15), 2.6, 2.2, k.cabeza);
  }
  if (furia) p.resplandor(11, -12, 16, const Color(0x88ff6a20));
  c.restore();

  if (mareada) {
    for (var i = 0; i < 3; i++) {
      final a = t * 5 + i * 2.1;
      p.resplandor(62 + cos(a) * 26, -84 + sin(a) * 7, 8, const Color(0xfffff0a0));
    }
  }
  if (golpe > 0) p.resplandor(10, -36, 95, const Color(0xaafff6d0));
}

abstract final class Curva {
  static double suave(double v) => v * v * (3 - 2 * v);
}

abstract final class Pincelito {
  static int oscuro(int h, double f) =>
      (((h >> 16) & 255) * f).round() << 16 | (((h >> 8) & 255) * f).round() << 8 | ((h & 255) * f).round();
}

void dibujarPiedra(Pincel p, double r, double giro) {
  p.c.save();
  p.c.rotate(giro);
  final o = <Offset>[];
  for (var i = 0; i < 9; i++) {
    final a = i * 2 * pi / 9;
    o.add(Offset(cos(a), sin(a)) * r * (1 + .13 * sin(i * 2.7)));
  }
  p.c.drawPath(
    Path()..addPolygon(o, true),
    Paint()
      ..shader = Gradient.radial(Offset(-r * .4, -r * .4), r * 1.8,
          [p.tono(0xc4b8a8, 1.2), p.tono(0x8c8278), p.tono(0x4a4440, .8)], [0, .5, 1]),
  );
  p.linea(Offset(-r * .3, -r * .5), Offset(r * .1, r * .1), 1.6, const Color(0x55000000));
  p.linea(Offset(r * .1, r * .1), Offset(r * .5, r * .2), 1.6, const Color(0x55000000));
  p.bola(-r * .3, r * .4, r * .16, r * .12, 0x6a6058);
  p.c.restore();
}

void dibujarMango(Pincel p, double t, bool dorado) {
  final f = dorado ? 1.4 : 1.0;
  final c = p.c;
  c.save();
  p.resplandor(0, 0, 36 * f, Color(dorado ? 0x99ffd84a : 0x33ffc050));
  c.rotate(.5);
  c.scale(f);
  // Forma de mango: hombro ancho arriba y piquito curvo abajo.
  final cuerpo = Path()
    ..moveTo(-1, -19)
    ..cubicTo(11, -22, 17, -9, 13, 4)
    ..cubicTo(10, 13, 1, 21, -8, 23)
    ..cubicTo(-12, 24, -11, 20, -11, 18)
    ..cubicTo(-16, 8, -16, -15, -1, -19)
    ..close();
  c.drawPath(
    cuerpo,
    Paint()
      ..shader = Gradient.linear(const Offset(14, -16), const Offset(-12, 20), dorado
          ? const [Color(0xfffff6b0), Color(0xffffd030), Color(0xffd08a10)]
          : const [Color(0xffd8322c), Color(0xfff6a52a), Color(0xff9cbc38)], const [0, .5, 1]),
  );
  c.save();
  c.clipPath(cuerpo);
  // Sombra del borde, pecas y brillo.
  c.drawPath(
    cuerpo,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = const Color(0x2a401000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  for (final o in const [Offset(4, 2), Offset(-4, 9), Offset(7, -6), Offset(0, 14), Offset(-7, 0), Offset(3, 9), Offset(-2, -4)]) {
    c.drawCircle(o, .9, Paint()..color = const Color(0x66fff0b0));
  }
  c.drawOval(const Rect.fromLTWH(-9, -13, 6, 14), Paint()..color = const Color(0x66ffffff));
  c.restore();
  // Tallo y hoja larga.
  p.linea(const Offset(-1, -18), const Offset(-2, -25), 2.6, const Color(0xff5a3a1c));
  c.drawPath(
    Path()
      ..moveTo(-2, -23)
      ..quadraticBezierTo(10, -36, 27, -28)
      ..quadraticBezierTo(13, -20, -2, -23),
    Paint()..shader = Gradient.linear(const Offset(0, -32), const Offset(16, -20), const [Color(0xff8ed058), Color(0xff2f7a30)]),
  );
  p.linea(const Offset(0, -24), const Offset(22, -28), 1, const Color(0x88d8f0a0));
  c.restore();
}
