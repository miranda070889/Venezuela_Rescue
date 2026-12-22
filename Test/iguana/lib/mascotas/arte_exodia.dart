/// Exodia, el coloso de piedra: un gigante de roca de hombros enormes y puños que casi rozan el suelo,
/// con grietas de ámbar que laten, un núcleo en el pecho y cristales en los hombros y la cabeza.
/// No vuela: está parado con los pies en y = 0, mirando a la derecha.
///
/// Las piedras que flotan a su alrededor y el temblor de su golpe van en [dibujarAuraExodia] y
/// [dibujarTemblorExodia], que se dibujan aparte.
library;

import 'dart:math';
import 'dart:ui';

import 'pincel.dart';

const _piedra = 0xa88660, _clara = 0xcfb088, _oscura = 0x6a5038, _ambar = 0xffb02a, _hueso = 0xeedcb4;
const _linea = Color(0xff2a1c10);

/// Lo que ocupa parado, con el suelo en y = 0.
const cajaExodia = Rect.fromLTRB(-84, -156, 84, 0);

/// Dónde cae su puño (de ahí sale el temblor).
const golpeExodia = Offset(44, 0);

double _suave(double a, double b, double x) {
  final u = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

/// Un bloque de piedra de esquinas gastadas que pasa por [pts].
Path _bloque(List<Offset> pts, [double r = 4]) {
  final f = Path();
  for (var i = 0; i < pts.length; i++) {
    final a = pts[i];
    Offset hacia(Offset o) {
      final d = o - a, l = d.distance;
      return a + d / l * min(r, l / 2);
    }

    final e = hacia(pts[(i - 1 + pts.length) % pts.length]), s = hacia(pts[(i + 1) % pts.length]);
    i == 0 ? f.moveTo(e.dx, e.dy) : f.lineTo(e.dx, e.dy);
    f.quadraticBezierTo(a.dx, a.dy, s.dx, s.dy);
  }
  return f..close();
}

/// Piedra: volumen, vetas, picaduras y los cantos tallados (luz arriba, sombra abajo).
void _roca(Pincel p, Path f, int col, {int semilla = 1, Offset? luz, double borde = 1.8}) {
  final c = p.c, b = f.getBounds(), a = Random(semilla);
  bulto(p, f, col, _linea, luz: luz, borde: false);
  c.save();
  c.clipPath(f);
  for (var i = 0; i < 3; i++) {
    final y = b.top + b.height * (.22 + .26 * i + .08 * a.nextDouble()), cae = (a.nextDouble() - .5) * b.height * .3;
    final veta = Path()
      ..moveTo(b.left, y)
      ..quadraticBezierTo(b.center.dx, y + cae, b.right, y + cae * .4);
    c.drawPath(veta, trazo(p.tono(oscurece(col, .45)).withValues(alpha: .42), 1.1));
    c.drawPath(veta.shift(const Offset(0, 1.3)), trazo(p.tono(aclara(col, .45)).withValues(alpha: .28), .8));
  }
  final n = (b.width * b.height / 55).clamp(4, 36);
  for (var i = 0; i < n; i++) {
    final o = Offset(b.left + a.nextDouble() * b.width, b.top + a.nextDouble() * b.height);
    c.drawOval(
      Rect.fromCenter(center: o, width: 1 + a.nextDouble() * 2.6, height: .8 + a.nextDouble() * 1.5),
      Paint()..color = (a.nextBool() ? const Color(0xff000000) : const Color(0xffffffff)).withValues(alpha: .08 + .12 * a.nextDouble()),
    );
  }
  c.drawPath(f.shift(const Offset(1.6, 2.2)), trazo(const Color(0x4dfff0d0), 2.2));
  c.drawPath(f.shift(const Offset(-1.6, -2.4)), trazo(const Color(0x47000000), 2.8));
  c.restore();
  c.drawPath(f, trazo(_linea, borde));
}

/// Una grieta por donde se ve el ámbar de adentro; [late] (0 a 1) la enciende.
void _grieta(Canvas c, List<Offset> pts, double late, {double g = 1}) {
  final f = Path()..addPolygon(pts, false);
  c.drawPath(f, trazo(const Color(0xff2a1408), 3.4 * g));
  c.drawPath(f, trazo(Color.fromRGBO(255, 140, 20, .22 + .3 * late), 5.5 * g)..blendMode = BlendMode.plus);
  c.drawPath(f, trazo(Color.fromRGBO(255, 180, 60, .75 + .25 * late), 1.9 * g));
  c.drawPath(f, trazo(Color.fromRGBO(255, 246, 205, .35 + .65 * late), .7 * g));
}

/// Un cristal de ámbar clavado en [o], inclinado [giro].
void _cristal(Pincel p, Offset o, double largo, double ancho, double giro, double late) {
  final c = p.c;
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(giro);
  final f = Path()
    ..moveTo(-ancho, 0)
    ..lineTo(-ancho * .75, -largo * .68)
    ..lineTo(0, -largo)
    ..lineTo(ancho * .8, -largo * .62)
    ..lineTo(ancho, 0)
    ..close();
  c.drawPath(f, Paint()..shader = Gradient.linear(Offset(-ancho, 0), Offset(ancho, -largo), [p.tono(0xa85a08), p.tono(_ambar), p.tono(0xfff2a8)], const [0, .5, 1]));
  // La cara que da a la luz.
  c.drawPath(
    Path()
      ..moveTo(0, -largo)
      ..lineTo(ancho * .1, 0)
      ..lineTo(ancho, 0)
      ..lineTo(ancho * .8, -largo * .62)
      ..close(),
    Paint()..color = Color.fromRGBO(255, 255, 225, .2 + .25 * late),
  );
  c.drawPath(f, trazo(_linea, 1.2));
  c.drawCircle(Offset(0, -largo * .5), largo * .7, Paint()..shader = Gradient.radial(Offset(0, -largo * .5), largo * .7, [Color.fromRGBO(255, 190, 60, .16 + .16 * late), const Color(0x00ffb02a)]));
  c.restore();
}

/// Un tramo del brazo, de [a] a [b], más ancho en [gb].
Path _tramo(Offset a, Offset b, double ga, double gb) {
  final d = b - a, n = Offset(-d.dy, d.dx) / max(d.distance, .01);
  return _bloque([a + n * ga, a - n * ga, b - n * gb, b + n * gb], 5);
}

void _brazo(Pincel p, Offset hombro, Offset puno, double r, int col, int semilla, double late, {double dobla = -9}) {
  final d = puno - hombro, n = Offset(-d.dy, d.dx) / max(d.distance, .01);
  final codo = hombro + d * .5 + n * dobla;
  _roca(p, _tramo(hombro, codo, r * .62, r * .58), oscurece(col, .12), semilla: semilla);
  _roca(p, _tramo(codo, puno, r * .66, r * .9), col, semilla: semilla + 1);
  // El puño: una roca con nudillos.
  final c = p.c;
  c.save();
  c.translate(puno.dx, puno.dy);
  final f = _bloque([Offset(-r, -r * .5), Offset(-r * .35, -r), Offset(r * .6, -r * .9), Offset(r, -r * .15), Offset(r * .9, r * .62), Offset(r * .15, r), Offset(-r * .75, r * .8)], r * .3);
  _roca(p, f, aclara(col, .06), semilla: semilla + 2, borde: 2);
  for (final x in [-.25, .2, .62]) {
    c.drawLine(Offset(r * x, r * .2), Offset(r * (x + .06), r * .86), trazo(_linea.withValues(alpha: .7), 1.3));
  }
  _grieta(c, [Offset(-r * .6, -r * .3), Offset(-r * .15, -r * .05), Offset(-r * .25, r * .4)], late, g: .8);
  c.restore();
}

/// Exodia de lado, mirando a la derecha. [accion] baja de 1 a 0 mientras golpea el suelo: levanta los
/// puños, los descarga y se endereza. [t] en segundos: respira, parpadea y le laten las grietas.
void dibujarExodia(Pincel p, {double accion = 0, double t = 0}) {
  final c = p.c;
  final k = accion > 0 ? 1 - accion : 0.0;
  final sube = accion > 0 ? _suave(0, .36, k) : 0.0, baja = _suave(.40, .52, k), vuelve = _suave(.72, 1, k);
  final respira = sin(t * 1.9), late = .5 + .5 * sin(t * 2.6) + baja * (1 - vuelve);
  final brillo = late.clamp(0.0, 1.0);

  // ---- Piernas: cortas y macizas. La de allá, más oscura.
  _roca(p, _bloque(const [Offset(6, -46), Offset(30, -44), Offset(32, -12), Offset(6, -12)]), oscurece(_piedra, .3), semilla: 11);
  _roca(p, _bloque(const [Offset(2, -15), Offset(34, -15), Offset(45, -6), Offset(45, 0), Offset(0, 0)], 3), oscurece(_piedra, .24), semilla: 12);
  _roca(p, _bloque(const [Offset(-32, -48), Offset(-6, -48), Offset(-3, -13), Offset(-34, -12)]), oscurece(_piedra, .08), semilla: 13);
  _roca(p, _bloque(const [Offset(-39, -15), Offset(-1, -17), Offset(10, -7), Offset(10, 0), Offset(-41, 0)], 3), _piedra, semilla: 14);

  // ---- De la cintura para arriba se inclina al golpear.
  c.save();
  c.translate(0, -42);
  c.rotate((-.10 * sube + .30 * baja) * (1 - vuelve));
  c.translate(0, 42 - respira * 1.1);

  // Brazo y hombro de allá.
  final punoLejos = Offset.lerp(Offset.lerp(Offset.lerp(const Offset(52, -24), const Offset(34, -138), sube), const Offset(60, -30), baja), const Offset(52, -24), vuelve)!;
  _cristal(p, const Offset(44, -106), 15, 4.5, .45, brillo);
  _brazo(p, const Offset(44, -92), punoLejos, 15, oscurece(_piedra, .3), 21, brillo, dobla: 7);
  _roca(p, _bloque(const [Offset(24, -108), Offset(44, -112), Offset(56, -100), Offset(52, -84), Offset(32, -80)], 6), oscurece(_piedra, .26), semilla: 24);

  // Cadera.
  _roca(p, _bloque(const [Offset(-36, -54), Offset(30, -54), Offset(33, -38), Offset(-37, -36)], 5), _oscura, semilla: 31);

  // Torso: ancho arriba, estrecho en la cintura.
  final torso = _bloque(const [Offset(-45, -98), Offset(-26, -115), Offset(20, -113), Offset(41, -96), Offset(38, -66), Offset(26, -45), Offset(-30, -43), Offset(-47, -64)], 8);
  _roca(p, torso, _piedra, semilla: 32, luz: const Offset(-18, -100), borde: 2.2);
  // Placa del pecho, más clara.
  _roca(p, _bloque(const [Offset(-18, -100), Offset(22, -100), Offset(30, -80), Offset(20, -56), Offset(-12, -56), Offset(-24, -78)], 6), _clara, semilla: 33, borde: 1.4);
  // Grietas que salen del núcleo.
  const nucleo = Offset(4, -78);
  for (final g in const [
    [nucleo, Offset(-8, -68), Offset(-6, -58), Offset(-17, -49)],
    [nucleo, Offset(17, -71), Offset(21, -60), Offset(30, -55)],
    [nucleo, Offset(-5, -91), Offset(-17, -96), Offset(-22, -106)],
    [nucleo, Offset(13, -90), Offset(25, -92), Offset(33, -100)],
  ]) {
    _grieta(c, g, brillo);
  }
  // El núcleo: una gema de ámbar que late.
  final r = 9.5 + respira * .5;
  c.drawCircle(nucleo, r * 2.6, Paint()..shader = Gradient.radial(nucleo, r * 2.6, [Color.fromRGBO(255, 180, 50, .30 + .3 * brillo), const Color(0x00ffb02a)]));
  final gema = Path()..addPolygon([for (var i = 0; i < 6; i++) nucleo + Offset(cos(i * pi / 3 + pi / 6), sin(i * pi / 3 + pi / 6)) * r], true);
  c.drawPath(gema, Paint()..shader = Gradient.radial(nucleo + const Offset(-2, -3), r * 1.3, [p.tono(0xfffbe0), p.tono(_ambar), p.tono(0xb04a00)], const [0, .5, 1]));
  for (var i = 0; i < 6; i += 2) {
    c.drawLine(nucleo, nucleo + Offset(cos(i * pi / 3 + pi / 6), sin(i * pi / 3 + pi / 6)) * r, trazo(const Color(0x66fff6c8), .8));
  }
  c.drawPath(gema, trazo(_linea, 1.5));
  c.drawCircle(nucleo + const Offset(-3, -3.5), 2.2, Paint()..color = const Color(0xddffffff));

  // ---- La cabeza, hundida entre los hombros.
  _cabeza(p, t, baja * (1 - vuelve), brillo);

  // ---- Hombro de acá con sus cristales, y el brazo.
  _cristal(p, const Offset(-44, -116), 20, 5, -.55, brillo);
  _cristal(p, const Offset(-31, -122), 27, 6.5, -.12, brillo);
  _cristal(p, const Offset(-18, -119), 17, 4.8, .38, brillo);
  final puno = Offset.lerp(Offset.lerp(Offset.lerp(const Offset(-26, -27), const Offset(-8, -142), sube), const Offset(42, -36), baja), const Offset(-26, -27), vuelve)!;
  _brazo(p, const Offset(-30, -96), puno, 19, _piedra, 41, brillo);
  final hombro = _bloque(const [Offset(-56, -103), Offset(-45, -121), Offset(-22, -125), Offset(-5, -113), Offset(-8, -93), Offset(-27, -83), Offset(-50, -88)], 7);
  _roca(p, hombro, aclara(_piedra, .08), semilla: 44, luz: const Offset(-38, -114), borde: 2.2);
  _grieta(c, const [Offset(-46, -108), Offset(-34, -102), Offset(-30, -92), Offset(-18, -90)], brillo, g: .9);
  c.restore();
}

void _cabeza(Pincel p, double t, double ruge, double late) {
  final c = p.c;
  c.save();
  c.translate(0, -sin(t * 1.9 - .5) * .8);
  // Cuernos de cristal.
  _cristal(p, const Offset(4, -132), 16, 4.5, -.5, late);
  _cristal(p, const Offset(16, -136), 12, 3.8, -.05, late);
  // La mandíbula: adelantada, con dos colmillos de piedra. Al golpear se abre y se ve el fuego de adentro.
  final cae = ruge * 6;
  if (ruge > 0) {
    final boca = _bloque(const [Offset(12, -112), Offset(40, -112), Offset(42, -98), Offset(14, -98)], 3);
    c.drawPath(boca, Paint()..shader = Gradient.radial(const Offset(30, -104), 16, [Color.fromRGBO(255, 240, 180, ruge), Color.fromRGBO(255, 130, 20, ruge), const Color(0xff3a1404)], const [0, .5, 1]));
  }
  c.save();
  c.translate(0, cae);
  for (final x in const [30.0, 38.5]) {
    final d = Path()
      ..moveTo(x - 3, -108)
      ..lineTo(x - 1.6, -116)
      ..lineTo(x + 1.8, -116.5)
      ..lineTo(x + 3, -108)
      ..close();
    c.drawPath(d, Paint()..color = p.tono(_hueso));
    c.drawPath(d, trazo(_linea, 1));
  }
  _roca(p, _bloque(const [Offset(7, -110), Offset(41, -111), Offset(46, -102), Offset(31, -95), Offset(9, -97)], 4), _clara, semilla: 52, borde: 1.6);
  c.restore();
  // El cráneo.
  _roca(p, _bloque(const [Offset(-3, -134), Offset(22, -139), Offset(39, -129), Offset(41, -113), Offset(6, -108), Offset(-7, -119)], 6), _piedra, semilla: 51, luz: const Offset(8, -132), borde: 2);
  // El ojo: una brasa de ámbar en su cuenca. Parpadea de vez en cuando.
  const ojo = Offset(29, -118);
  final abre = sin(t * .8 + 1).abs() > .988 ? .15 : 1.0;
  c.drawOval(Rect.fromCenter(center: ojo, width: 15, height: 10), Paint()..color = const Color(0xff1c0e06));
  c.drawCircle(ojo, 13, Paint()..shader = Gradient.radial(ojo, 13, [Color.fromRGBO(255, 170, 40, .35 + .25 * late), const Color(0x00ffb02a)]));
  c.save();
  c.translate(ojo.dx, ojo.dy);
  c.scale(1, abre);
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: 11, height: 7.5), Paint()..shader = Gradient.radial(const Offset(1, 0), 6, [const Color(0xfffffbe0), p.tono(0xffc030), p.tono(0xd05a00)], const [0, .5, 1]));
  c.drawOval(Rect.fromCenter(center: const Offset(1.5, 0), width: 2.6, height: 5.5), Paint()..color = const Color(0xff3a1602));
  c.drawCircle(const Offset(-1.6, -1.5), 1.1, Paint()..color = const Color(0xffffffff));
  c.restore();
  // La ceja: una losa caída hacia adelante, de pocos amigos.
  _roca(p, _bloque(const [Offset(13, -131), Offset(42, -125), Offset(44, -118), Offset(14, -123)], 2.5), _oscura, semilla: 53, borde: 1.5);
  _grieta(c, const [Offset(0, -127), Offset(8, -122), Offset(6, -114)], late, g: .7);
  c.restore();
}

/// Lo que rodea a Exodia: el resplandor del suelo, el polvo que sube y las piedras que le dan vueltas.
/// Se llama dos veces: con [frente] en false antes de dibujarlo (lo que pasa por detrás) y en true después.
void dibujarAuraExodia(Pincel p, double t, {required bool frente, double fuerza = 1}) {
  final c = p.c;
  if (!frente) {
    c.save();
    c.translate(0, -2);
    c.scale(1, .18);
    c.drawCircle(Offset.zero, 95, Paint()..shader = Gradient.radial(Offset.zero, 95, [Color.fromRGBO(255, 170, 50, .22 * fuerza), const Color(0x00ffb02a)]));
    c.restore();
    // Polvo que sube.
    for (var i = 0; i < 8; i++) {
      final s = (t * .4 + i * .29) % 1, x = sin(i * 2.4) * 66;
      c.drawCircle(Offset(x + sin(t + i) * 4, -6 - s * 70), 1.4 + 1.6 * (1 - s), Paint()..color = Color.fromRGBO(255, 214, 140, .5 * sin(s * pi) * fuerza));
    }
  }
  for (var i = 0; i < 6; i++) {
    final a = t * .75 + i * pi / 3, fondo = sin(a);
    if ((fondo > 0) != frente) continue;
    final o = Offset(cos(a) * 76, -64 + fondo * 15 + sin(t * 2.1 + i * 1.7) * 5), tam = 4.5 + (i % 3) * 1.6 + fondo * 1.2;
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(t * (.6 + i * .13) + i);
    c.drawCircle(const Offset(0, 2), tam * 1.9, Paint()..shader = Gradient.radial(const Offset(0, 2), tam * 1.9, [Color.fromRGBO(255, 170, 50, .28 * fuerza), const Color(0x00ffb02a)]));
    final f = _bloque([Offset(-tam, -tam * .3), Offset(-tam * .2, -tam), Offset(tam, -tam * .4), Offset(tam * .7, tam * .8), Offset(-tam * .6, tam * .9)], tam * .3);
    bulto(p, f, frente ? _piedra : oscurece(_piedra, .25), _linea, grosor: 1.2);
    c.restore();
  }
}

/// El temblor de su golpe: una grieta que corre hacia la derecha desde [golpeExodia] y púas de roca
/// que brotan una tras otra. [u] va de 0 (el puño toca el suelo) a 1.
void dibujarTemblorExodia(Pincel p, double t, double u, {double alcance = 150, double fuerza = 1}) {
  if (u <= 0 || u >= 1) return;
  final c = p.c, o = golpeExodia, apaga = 1 - _suave(.75, 1, u);
  // El anillo del impacto.
  final anillo = _suave(0, .45, u);
  c.drawOval(Rect.fromCenter(center: o, width: 150 * anillo, height: 26 * anillo), trazo(Color.fromRGBO(255, 210, 120, .8 * (1 - anillo)), 3)..blendMode = BlendMode.plus);
  // La grieta encendida.
  final paso = (alcance - o.dx - 16) / 4.4, largo = (alcance - o.dx) * _suave(0, .55, u);
  _grieta(c, [for (var i = 0; i <= 6; i++) o + Offset(largo * i / 6, i.isOdd ? -2.5 : 2.0)], apaga, g: 1.3 * apaga + .2);
  // Las púas.
  for (var i = 0; i < 5; i++) {
    final x = o.dx + 16 + i * paso, h = (30 + i * 5) * fuerza * _suave(i * .1, i * .1 + .16, u) * apaga;
    if (h < 1) continue;
    final f = _bloque([Offset(x - 9, 1), Offset(x - 4, -h * .55), Offset(x + 2, -h), Offset(x + 6, -h * .5), Offset(x + 10, 1)], 2);
    c.drawCircle(Offset(x, 0), 16, Paint()..shader = Gradient.radial(Offset(x, 0), 16, [Color.fromRGBO(255, 170, 50, .45 * apaga), const Color(0x00ffb02a)]));
    _roca(p, f, i.isEven ? _piedra : _clara, semilla: 60 + i, borde: 1.4);
    // Polvo y cascotes que saltan con cada púa.
    final s = _suave(i * .1, i * .1 + .5, u);
    for (var j = 0; j < 4; j++) {
      final a = -pi / 2 + (j - 1.5) * .55, d = 14 + 34 * s;
      final q = Offset(x + cos(a) * d, -h * .4 + sin(a) * d + 30 * s * s);
      c.drawCircle(q, 2.4 * (1 - s) + .8, Paint()..color = p.tono(j.isEven ? _oscura : _clara).withValues(alpha: 1 - s));
    }
    c.drawCircle(Offset(x, -4), 10 + 16 * s, Paint()..color = Color.fromRGBO(214, 184, 140, .30 * (1 - s)));
  }
}
