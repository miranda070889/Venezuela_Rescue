import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_objetos.dart';
import 'arte_personajes.dart' show miembro;
import 'objetos_datos.dart';
import 'poderes.dart';

/// Las armas con las que el héroe lanza sus poderes. Se venden en la sección Armas de la
/// tienda; solo cambian cómo se ve el lanzador (el poder lo decide la sección Power).
class Arma {
  const Arma(this.id, this.nombre, this.precio, this.detalle, {this.premium = false});
  final String id, nombre, detalle;
  final int precio;
  final bool premium;
}

/// La primera es la de siempre.
const armas = [
  Arma('', 'Lanzador clásico', 0, 'El tubo de siempre: sencillo y confiable.'),
  Arma('chispa', 'Chispa-láser', 490, 'Pistola de bobinas de cobre con su manómetro y mira. ¡Echa chispas!'),
  Arma('burbujas', 'Lanza-burbujas Pegant-o-matic', 630, 'Esfera de vidrio con líquido morado y una corneta que suelta burbujas.'),
  Arma('bumeran', 'Disparador de búmeran sónico', 630, 'Ballesta de muñeca con un arco de búmeran dorado.'),
  Arma('guante', 'Guante magnético de energía', 490, 'Guantelete robótico con radar. ¡Los poderes salen del puño!'),
  Arma('semillas', 'Lanza-semillas de luz', 2450, 'Tolva de semillas, resorte y una flor que brilla en la boca.', premium: true),
  Arma('plasma', 'Linterna de plasma-cristal', 2450, 'Un cristal dentro de un tubo de vidrio y una lente que lanza un arcoíris.', premium: true),
];

Arma armaDe(String? id) => armas.firstWhere((a) => a.id == id, orElse: () => armas.first);

const _laton = 0xcc9a42, _madera = 0x8a4e2a;

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

/// Borde oscuro para que cada pieza se lea sobre cualquier fondo.
Paint _borde(Pincel p) => _trazo(p.tono(0x2a1810).withValues(alpha: .8), 1.4);

void _pieza(Pincel p, Path f, int col, {bool vert = true}) {
  p.camino(f, col, vert: vert, a: 1.3, z: .6);
  p.c.drawPath(f, _borde(p));
}

Path _rr(double x, double y, double w, double h, double r) => Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)));

Paint _vidrio(Rect b, List<Color> k) => Paint()..shader = Gradient.radial(b.center + Offset(-b.width * .2, -b.height * .25), b.longestSide * .7, k, const [0, .55, 1]);

/// Dibuja el arma [id] con la mano del héroe en [mano] y la boca hacia la derecha (+x).
/// El guante magnético va sobre la mano: se pinta con [encima] después del antebrazo.
void dibujarArma(Pincel p, String id, Elemento e, double t, {double fogonazo = 0, required Offset mano, bool encima = false, double escala = 1.3}) {
  if ((id == 'guante') != encima) return;
  final c = p.c;
  final (k0, k1, _) = coloresElemento[e]!;
  c.save();
  c.translate(mano.dx, mano.dy);
  // En la mano se ven un poco más grandes que el tubo de siempre.
  if (id.isNotEmpty) c.scale(escala);
  final boca = switch (id) {
    'chispa' => _chispa(p, t),
    'burbujas' => _burbujas(p, t),
    'bumeran' => _bumeran(p, t),
    'guante' => _guante(p, t),
    'semillas' => _semillas(p, t),
    'plasma' => _plasma(p, t),
    _ => _clasico(p, e, t),
  };
  p.resplandor(boca.dx, boca.dy, (18 + fogonazo * 320) / (id.isEmpty ? 1 : escala), (id.isEmpty ? k0 : k1).withValues(alpha: fogonazo > 0 ? 1 : .35));
  c.restore();
}

/// El arma sola, centrada en [centro], para la tarjeta de la tienda.
void dibujarArmaSola(Canvas c, String id, double t, Offset centro, double escala) {
  c.save();
  c.translate(centro.dx, centro.dy);
  c.scale(escala);
  c.translate(-8, 4);
  dibujarArma(Pincel(c, 1), id, Elemento.rayo, t, mano: Offset.zero, encima: id == 'guante', escala: 1);
  c.restore();
}

// ---------------------------------------------------------------- Cada arma

/// El lanzador de siempre: un tubo blanco con anillos del color del poder.
Offset _clasico(Pincel p, Elemento e, double t) {
  final c = p.c;
  final (tubo0, tubo1, _) = coloresElemento[e]!;
  c.translate(-31, -18);
  miembro(p, const Offset(28, 15), const Offset(44, 15), 8, 7, 0xe8ecf4);
  for (final x in [33.0, 39.0, 45.0]) {
    p.linea(Offset(x, 8), Offset(x, 22), 2.6, Color.lerp(e == Elemento.rayo ? const Color(0xff38c8ff) : tubo1, const Color(0xffffffff), .5 + .5 * sin(t * 8 - x))!);
  }
  p.poli(const [Offset(46, 9), Offset(55, 6), Offset(55, 24), Offset(46, 21)], e == Elemento.rayo ? 0xffc020 : tubo1.toARGB32() & 0xffffff, vert: true);
  c.drawOval(const Rect.fromLTWH(52, 6, 6, 18), Paint()..color = tubo0);
  c.translate(31, 18);
  return const Offset(26, -3);
}

/// Chispa-láser: cuerpo turquesa, bobinas de cobre, manómetro, mira y corneta de latón.
Offset _chispa(Pincel p, double t) {
  final c = p.c;
  _pieza(p, Path()..addPolygon(const [Offset(-5, -3), Offset(4, -3), Offset(2, 11), Offset(-7, 10)], true), _madera);
  // Mira.
  _pieza(p, _rr(-2, -19, 16, 5, 2.5), _laton);
  c.drawCircle(const Offset(14, -16.5), 2.4, Paint()..color = p.tono(0x58e0f0, 1.2));
  p.linea(const Offset(3, -14), const Offset(3, -10), 2, p.tono(_laton));
  // Cuerpo.
  _pieza(p, _rr(-10, -11, 24, 14, 5), 0x2a8a9a);
  // Bobinas.
  final bob = Rect.fromLTWH(13, -9, 12, 10);
  c.drawRect(bob, _vidrio(bob, [const Color(0xffc8fbff), const Color(0xff58d8f0), const Color(0xff2a7a9a)]));
  for (var x = 14.0; x < 25; x += 2.6) {
    c.drawOval(Rect.fromCenter(center: Offset(x, -4), width: 2.6, height: 12), _trazo(p.tono(0xd87a3a, 1.1), 1.4));
  }
  // Manómetro.
  c.drawCircle(const Offset(-2, -4), 5.4, Paint()..color = p.tono(0x2a1810));
  c.drawCircle(const Offset(-2, -4), 4.6, Paint()..color = p.tono(_laton, 1.1));
  c.drawCircle(const Offset(-2, -4), 3.4, Paint()..color = p.tono(0xf4eedc));
  final ag = -2.2 + sin(t * 3) * .6;
  p.linea(const Offset(-2, -4), Offset(-2 + cos(ag) * 3, -4 + sin(ag) * 3), 1, p.tono(0xd8283a));
  // Corneta.
  _pieza(p, Path()..addPolygon(const [Offset(24, -7), Offset(31, -12), Offset(31, 6), Offset(24, 1)], true), _laton, vert: false);
  c.drawOval(const Rect.fromLTWH(29, -12, 4, 18), Paint()..color = p.tono(0x1a5a68));
  // Chispas.
  final r = Random((t * 14).floor());
  for (var i = 0; i < 4; i++) {
    final a = (r.nextDouble() - .5) * 1.6, l = 6 + r.nextDouble() * 8;
    final m = Offset(33 + cos(a) * l * .5, -3 + sin(a) * l * .5 + (r.nextDouble() - .5) * 3);
    c.drawPath(
      Path()
        ..moveTo(33, -3)
        ..lineTo(m.dx, m.dy)
        ..lineTo(33 + cos(a) * l, -3 + sin(a) * l),
      _trazo(const Color(0xffa8f4ff), 1.3),
    );
  }
  return const Offset(32, -3);
}

/// Lanza-burbujas: mango rosado, esfera de vidrio con líquido morado, manivela y corneta.
Offset _burbujas(Pincel p, double t) {
  final c = p.c;
  _pieza(p, Path()..addPolygon(const [Offset(-5, -3), Offset(4, -3), Offset(1, 11), Offset(-7, 10)], true), 0xd84a8a);
  // Manivela.
  p.linea(const Offset(-8, -6), const Offset(-13, -6), 2.2, p.tono(_laton));
  p.linea(const Offset(-13, -6), const Offset(-13, -1), 2.6, p.tono(0x8a2a5a));
  // Corneta de latón.
  _pieza(
    p,
    Path()
      ..moveTo(14, -9)
      ..lineTo(23, -8)
      ..quadraticBezierTo(28, -9, 32, -15)
      ..lineTo(32, 7)
      ..quadraticBezierTo(28, 1, 23, 0)
      ..lineTo(14, 1)
      ..close(),
    _laton,
    vert: false,
  );
  c.drawOval(const Rect.fromLTWH(30, -15, 4.5, 22), Paint()..color = p.tono(0x5a3a1a));
  // Aros y la esfera.
  for (final x in [-6.0, 14.0]) {
    _pieza(p, _rr(x - 2, -12, 4, 16, 1.5), _laton);
  }
  final esfera = Rect.fromCircle(center: const Offset(4, -4), radius: 10);
  c.drawOval(esfera, _vidrio(esfera, [const Color(0xfff0c0ff), const Color(0xffc050f0), const Color(0xff6a1a9a)]));
  c.drawOval(esfera, _borde(p));
  for (var i = 0; i < 3; i++) {
    final y = -4 + 7 - ((t * 9 + i * 4) % 14);
    c.drawCircle(Offset(1.0 + i * 3, y), 1.3, Paint()..color = const Color(0x99ffffff));
  }
  c.drawArc(Rect.fromCircle(center: const Offset(4, -4), radius: 7), pi * 1.1, pi * .45, false, _trazo(const Color(0xddffffff), 1.8));
  // Burbujas que salen.
  for (var i = 0; i < 4; i++) {
    final u = (t * .9 + i * .25) % 1, o = Offset(36 + u * 26, -4 - u * 14 + sin(t * 5 + i) * 4);
    final r = 2.4 + i % 2 * 1.6;
    c.drawCircle(o, r, Paint()..color = Color.fromRGBO(240, 200, 255, .25 * (1 - u)));
    c.drawCircle(o, r, _trazo(Color.fromRGBO(255, 255, 255, .8 * (1 - u)), 1));
  }
  return const Offset(33, -4);
}

/// Búmeran sónico: ballesta de muñeca con un arco de búmeran dorado y un virote de luz.
Offset _bumeran(Pincel p, double t) {
  final c = p.c;
  _pieza(p, _rr(-12, -7, 30, 7, 3), _madera);
  p.linea(const Offset(-10, -5.5), const Offset(16, -5.5), 1.2, p.tono(0xffd870));
  // La cuerda tensa.
  const tira = Offset(0, -3.5);
  for (final y in [-22.0, 15.0]) {
    p.linea(Offset(12, y), tira, 1.3, const Color(0xffffe890));
  }
  // El arco: un búmeran.
  final arco = Path()
    ..moveTo(10, -23)
    ..quadraticBezierTo(24, -12, 20, -3.5)
    ..quadraticBezierTo(24, 6, 10, 16)
    ..lineTo(13, 17)
    ..quadraticBezierTo(29, 6, 24, -3.5)
    ..quadraticBezierTo(29, -13, 13, -24)
    ..close();
  _pieza(p, arco, 0xb8742e, vert: false);
  c.drawPath(arco, _trazo(p.tono(0xffd24a, 1.1), 1));
  for (final y in [-23.5, 16.5]) {
    c.drawCircle(Offset(11.5, y), 2.2, Paint()..color = p.tono(0xffd24a, 1.2));
  }
  // Virote de luz.
  p.resplandor(20, -3.5, 12, const Color(0x55ffd040));
  p.linea(tira, const Offset(30, -3.5), 2.4, const Color(0xffffe060));
  p.poli(const [Offset(29, -7.5), Offset(37, -3.5), Offset(29, .5)], 0xffd24a);
  // Gema del gatillo.
  c.drawCircle(const Offset(4, -3.5), 3, Paint()..color = p.tono(0xff9a20, 1.2));
  c.drawCircle(const Offset(3.2, -4.4), 1, Paint()..color = const Color(0xffffffff));
  return const Offset(36, -3.5);
}

/// Guante magnético: guantelete naranja con radar en el antebrazo y rayos en el puño.
Offset _guante(Pincel p, double t) {
  final c = p.c;
  // En 3D: encima, el barrido del radar, el núcleo que late y los rayos del puño.
  if (dibujarObjeto(p, 'guantelete_0')) {
    final rad = Offset(radarGuante.$1, -radarGuante.$2), ag = t * 4;
    c.drawLine(rad, rad + Offset(cos(ag), sin(ag)) * 2.6, _trazo(const Color(0xff9affb0), .8));
    c.drawCircle(rad + Offset(cos(ag - .5), sin(ag - .5)) * 1.8, .7, Paint()..color = const Color(0xaa9affb0));
    final nu = Offset(nucleoGuante.$1, -nucleoGuante.$2);
    p.resplandor(nu.dx, nu.dy, 4.5 + 1.5 * sin(t * 9), const Color(0x88ffe860));
    final r = Random((t * 12).floor());
    for (var i = 0; i < 3; i++) {
      final a0 = r.nextDouble() * 2 * pi, o = const Offset(6, -2.6);
      final m = o + Offset(cos(a0), sin(a0)) * 11, f = o + Offset(cos(a0 + .4), sin(a0 + .4)) * 16;
      c.drawPath(Path()
        ..moveTo(o.dx + cos(a0) * 7, o.dy + sin(a0) * 7)
        ..lineTo(m.dx + 2, m.dy - 2)
        ..lineTo(f.dx, f.dy), _trazo(const Color(0xffffe860), 1.3));
    }
    return const Offset(14, -2.5);
  }
  // Antebrazo.
  _pieza(p, _rr(-18, -10, 20, 15, 5), 0xe07a2a);
  p.linea(const Offset(-10, -10), const Offset(-10, 5), 1.2, p.tono(0x6a3010));
  // Radar.
  final pantalla = Rect.fromLTWH(-16, -8.5, 9, 9);
  c.drawRRect(RRect.fromRectAndRadius(pantalla, const Radius.circular(2)), Paint()..color = p.tono(0x0c2a1a));
  for (final r in [1.5, 3.2]) {
    c.drawCircle(pantalla.center, r, _trazo(const Color(0xaa58ff8a), .7));
  }
  final ag = t * 4;
  c.drawLine(pantalla.center, pantalla.center + Offset(cos(ag), sin(ag)) * 4, _trazo(const Color(0xff7aff9a), .9));
  c.drawRRect(RRect.fromRectAndRadius(pantalla, const Radius.circular(2)), _trazo(p.tono(_laton), 1));
  // Puño acorazado.
  _pieza(p, _rr(-1, -9, 13, 13, 5), 0xe8862e);
  for (final y in [-6.0, -2.5, 1.0]) {
    p.linea(Offset(4, y), Offset(11, y), 1, p.tono(0x6a3010));
  }
  for (final y in [-6.5, -2.5, 1.5]) {
    p.c.drawCircle(Offset(11.5, y), 1.4, Paint()..color = p.tono(_laton, 1.2));
  }
  _pieza(p, _rr(-2, -3, 5, 8, 2), 0xc8661a);
  // Rayos alrededor del puño.
  final r = Random((t * 12).floor());
  for (var i = 0; i < 3; i++) {
    final a0 = r.nextDouble() * 2 * pi, o = const Offset(5, -2.5);
    final m = o + Offset(cos(a0), sin(a0)) * 11, f = o + Offset(cos(a0 + .4), sin(a0 + .4)) * 16;
    c.drawPath(Path()
      ..moveTo(o.dx + cos(a0) * 7, o.dy + sin(a0) * 7)
      ..lineTo(m.dx + 2, m.dy - 2)
      ..lineTo(f.dx, f.dy), _trazo(const Color(0xffffe860), 1.3));
  }
  return const Offset(14, -2.5);
}

/// Lanza-semillas de luz: tolva de vidrio con semillas, resorte, enredadera y flor en la boca.
Offset _semillas(Pincel p, double t) {
  final c = p.c;
  _pieza(p, Path()..addPolygon(const [Offset(-5, -3), Offset(4, -3), Offset(2, 11), Offset(-7, 10)], true), _madera);
  // Tolva.
  final globo = Rect.fromCircle(center: const Offset(2, -18), radius: 7.5);
  c.drawOval(globo, _vidrio(globo, [const Color(0xffe8fff0), const Color(0xffa8f0c0), const Color(0xff58a878)]));
  for (final (x, y) in const [(-1.0, -16.0), (3.0, -14.0), (5.0, -18.0), (0.0, -20.0), (4.0, -21.5)]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 3, height: 2.2), Paint()..color = p.tono(0x8a5a2a));
  }
  c.drawOval(globo, _borde(p));
  _pieza(p, _rr(-3, -27, 10, 3.5, 1.5), _laton);
  p.linea(const Offset(7, -25.5), const Offset(11, -27), 1.6, p.tono(_laton));
  _pieza(p, _rr(-1, -12, 6, 4, 1), _laton);
  // Cuerpo verde.
  _pieza(p, _rr(-9, -9, 22, 12, 4), 0x3a9a3a);
  c.drawCircle(const Offset(-3, -3), 2.6, Paint()..color = p.tono(0x8aff7a, 1.2));
  // Resorte.
  c.drawPath(
    Path()..addPolygon([for (var i = 0; i < 9; i++) Offset(13 + i * 1.1, i.isEven ? -8 : 1)], false),
    _trazo(p.tono(0xa8b0bc), 1.4),
  );
  // Enredadera con hojas.
  c.drawPath(
    Path()
      ..moveTo(-8, 3)
      ..cubicTo(-2, 8, 8, -2, 14, 4)
      ..cubicTo(18, 7, 22, 2, 24, 4),
    _trazo(p.tono(0x2a7a2a), 1.3),
  );
  for (final (x, y, a) in const [(2.0, 4.0, .6), (14.0, 5.0, -.5)]) {
    c.save();
    c.translate(x, y);
    c.rotate(a);
    c.drawOval(const Rect.fromLTWH(0, -1.6, 5.5, 3.2), Paint()..color = p.tono(0x58c048));
    c.restore();
  }
  // Flor.
  final brilla = .8 + .2 * sin(t * 6);
  p.resplandor(27, -3.5, 14 * brilla, const Color(0x66b8ff60));
  for (var i = 0; i < 6; i++) {
    final a = i * pi / 3 + t * .5;
    c.save();
    c.translate(27, -3.5);
    c.rotate(a);
    c.drawOval(const Rect.fromLTWH(1, -2.6, 9, 5.2), Paint()..color = p.tono(i.isEven ? 0xffd030 : 0xffb020, 1.1));
    c.restore();
  }
  c.drawCircle(const Offset(27, -3.5), 3.4, Paint()..color = Color.lerp(const Color(0xff9aff60), const Color(0xffffffff), .3 * brilla)!);
  return const Offset(28, -3.5);
}

/// Linterna de plasma-cristal: tubo de vidrio con un cristal adentro, dos bombillos y una
/// lente grande que suelta un arcoíris.
Offset _plasma(Pincel p, double t) {
  final c = p.c;
  _pieza(p, Path()..addPolygon(const [Offset(-5, -3), Offset(4, -3), Offset(2, 11), Offset(-7, 10)], true), 0x5a6478);
  // Bombillos.
  for (final x in [0.0, 8.0]) {
    final b = Rect.fromLTWH(x - 2.6, -22, 5.2, 9);
    c.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(2.6)), Paint()..color = const Color(0x88fff0d0));
    c.drawLine(Offset(x, -20), Offset(x, -15), _trazo(Color.lerp(const Color(0xffff9a30), const Color(0xffffffff), .5 + .5 * sin(t * 9 + x))!, 1.2));
    c.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(2.6)), _trazo(p.tono(0x2a1810).withValues(alpha: .6), 1));
    _pieza(p, _rr(x - 3, -14, 6, 3, 1), _laton);
  }
  // Tubo de vidrio con el cristal.
  final tubo = Rect.fromLTWH(-8, -12, 24, 15);
  c.drawRRect(RRect.fromRectAndRadius(tubo, const Radius.circular(4)), Paint()..color = const Color(0x55c8e8ff));
  final cristal = Path()..addPolygon(const [Offset(-2, -4.5), Offset(4, -10.5), Offset(12, -6), Offset(10, 1), Offset(2, 1.5)], true);
  c.drawPath(
    cristal,
    Paint()
      ..shader = Gradient.sweep(const Offset(5, -4.5), [
        const Color(0xffff6ad8), const Color(0xff6ad8ff), const Color(0xff8aff9a), const Color(0xffffe060), const Color(0xffff6ad8), //
      ], const [0, .25, .5, .75, 1], TileMode.clamp, t * 2, t * 2 + 2 * pi),
  );
  c.drawPath(cristal, _trazo(const Color(0xccffffff), .9));
  c.drawRRect(RRect.fromRectAndRadius(tubo, const Radius.circular(4)), _borde(p));
  c.drawLine(const Offset(-6, -9.5), const Offset(14, -9.5), _trazo(const Color(0xaaffffff), 1.4));
  // Tapas de latón y la lente.
  _pieza(p, _rr(-11, -13, 4, 17, 1.5), _laton);
  _pieza(p, _rr(15, -14, 5, 19, 1.5), _laton);
  _pieza(p, _rr(19, -17, 5, 25, 2), _laton, vert: false);
  final lente = Rect.fromLTWH(22, -16, 4.5, 23);
  c.drawOval(
    lente,
    Paint()..shader = Gradient.linear(lente.topCenter, lente.bottomCenter, const [Color(0xffff8ad8), Color(0xff8ae8ff), Color(0xffaaff9a), Color(0xffffe880)], const [0, .33, .66, 1]),
  );
  p.resplandor(30, -4.5, 16 + 3 * sin(t * 7), const Color(0x55e8c8ff));
  return const Offset(28, -4.5);
}
