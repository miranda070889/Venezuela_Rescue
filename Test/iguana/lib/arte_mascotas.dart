import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_drago.dart';
import 'arte_fenix.dart';
import 'arte_kody.dart';
import 'arte_personajes.dart' show miembro;

/// Las mascotas que acompañan al jugador: Michu el gato y Tsunami el perro rescatista.
/// Las dos miran a la derecha, con las patas en y = 0.
///
/// [fase] avanza con lo que caminan, [correr] va de 0 (quieta) a 1 (a toda carrera) y
/// [accion] de 0 a 1 cuando usan su habilidad (el zarpazo de Michu, el ladrido de Tsunami).
void dibujarMascota(String id, Pincel p, {required double t, double fase = 0, double correr = 0, double accion = 0}) =>
    id == 'fenix'
    ? _fenixConAura(p, t, accion)
    : id == 'drago'
    ? _dragoConAura(p, t, accion)
    : id == 'kody'
    ? dibujarKody(p, aleteo: t * 1.8 % 1, accion: accion, pico: picoKody(t))
    : id == 'tsunami' ? dibujarTsunami(p, t: t, fase: fase, correr: correr, accion: accion) : dibujarMichu(p, t: t, fase: fase, correr: correr, accion: accion);

/// Cuánto mide cada una (para la sombra y el encuadre): ancho y alto.
(double, double) medidaMascota(String id) => switch (id) { 'tsunami' => (104, 92), 'kody' => (96, 70), 'drago' => (180, 130), 'fenix' => (270, 290), _ => (78, 74) };

/// Drago en la tienda: con su aura y, al atacar, su aliento.
void _dragoConAura(Pincel p, double t, double accion) {
  dibujarAuraDrago(p.c, t, fuerza: 1 + accion * .8);
  dibujarDrago(p, aleteo: t * 2.4 % 1, accion: accion, t: t);
  dibujarAlientoDrago(p.c, t, accion > 0 ? 1 - accion : (t % 3.2) / 1.1, fuerte: accion);
}

/// El Fénix en la tienda: con su aura y, al mostrar su poder, más encendido.
void _fenixConAura(Pincel p, double t, double accion) {
  dibujarAuraFenix(p.c, t, fuerza: 1 + accion * .8);
  dibujarFenix(p, aleteo: t * 1.25 % 1, accion: accion);
}

/// Pata que va y viene: [x] donde nace, [largo] hasta el piso, [u] de -1 a 1.
void _pata(Pincel p, double x, double arriba, double u, double sube, int col, int punta, {double g = 5.5, int? manga}) {
  final pie = Offset(x + u * 11, -3 - max(0, sube) * 7);
  final a = Offset(x, arriba);
  miembro(p, a, pie, g, g * .8, col);
  if (manga != null) miembro(p, a, Offset.lerp(a, pie, .55)!, g + 1, g + .4, manga);
  p.bola(pie.dx + 2, pie.dy, g + 1.5, 4, punta);
}

/// Michu: gatito atigrado, con lentes grandes y su morral verde agua.
void dibujarMichu(Pincel p, {required double t, double fase = 0, double correr = 0, double accion = 0}) {
  const pelo = 0xa8896c, raya = 0x5c4636, blanco = 0xfaf6ee, rosa = 0xf0a0a8, morral = 0x22a8a0;
  final c = p.c, a = fase * 2 * pi;
  final bote = correr * sin(a * 2).abs() * 3, m = sin(t * 3);
  c.save();
  c.translate(0, -bote);
  // Cola rayada que se menea.
  final cola = Path()
    ..moveTo(-22, -20)
    ..cubicTo(-44, -18, -46 + m * 4, -46, -34 + m * 7, -58);
  c.drawPath(cola, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 8
    ..strokeCap = StrokeCap.round
    ..color = p.tono(pelo, .95));
  for (final me in cola.computeMetrics()) {
    for (var d = 8.0; d < me.length; d += 11) {
      final tg = me.getTangentForOffset(d)!;
      final n = Offset(-tg.vector.dy, tg.vector.dx) * 3.2;
      p.linea(tg.position - n, tg.position + n, 3, p.tono(raya));
    }
  }
  // Patas de atrás (las del otro lado, más oscuras).
  final u = sin(a) * correr, v = sin(a + pi) * correr;
  _pata(p, -14, -16, v, cos(a + pi) * correr, 0x8a7058, blanco);
  _pata(p, 10, -16, u, cos(a) * correr, 0x8a7058, blanco);
  // Cuerpo con rayas.
  p.bola(-4, -22, 24, 16, pelo);
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-28, -38, 20, -6), const Radius.circular(16)));
  for (final x in [-18.0, -9.0, 0.0]) {
    c.drawPath(
      Path()
        ..moveTo(x, -40)
        ..quadraticBezierTo(x - 5, -28, x + 1, -20),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..color = p.tono(raya),
    );
  }
  c.restore();
  // Pecho blanco.
  p.bola(12, -19, 9, 12, blanco);
  // Morral con su correa.
  p.caja(-22, -47, 22, 20, morral, vert: true, rad: 7);
  p.caja(-19, -38, 16, 8, 0x188880, rad: 3);
  c.drawLine(const Offset(-11, -38), const Offset(-11, -34), Paint()
    ..strokeWidth = 2
    ..color = const Color(0xffe8f8f4));
  p.linea(const Offset(-2, -40), const Offset(12, -16), 4.5, p.tono(morral, .9));
  // Patas de adelante.
  _pata(p, -18, -16, u, cos(a) * correr, pelo, blanco);
  if (accion > 0) {
    // El zarpazo: la pata se levanta hacia adelante con las uñas afuera.
    final mano = Offset(26 + 10 * accion, -30 - 14 * accion);
    miembro(p, const Offset(12, -24), mano, 5.5, 4.5, pelo);
    p.bola(mano.dx + 2, mano.dy, 7.5, 6.5, blanco);
    for (final d in [-4.5, 0.0, 4.5]) {
      p.linea(mano + Offset(7, d), mano + Offset(16, d - 2), 2.4, const Color(0xffffffff));
    }
  } else {
    _pata(p, 14, -16, v, cos(a + pi) * correr, pelo, blanco);
  }
  // Cabeza grande.
  c.save();
  c.translate(17, -47 + m * .6);
  c.rotate(-.04 + accion * .1);
  for (final s in [-1.0, 1.0]) {
    p.poli([Offset(s * 17, -9), Offset(s * 15, -30), Offset(s * 2, -17)], pelo);
    p.poli([Offset(s * 14, -12), Offset(s * 13.5, -24), Offset(s * 6, -16)], rosa);
  }
  p.bola(0, 0, 21, 19, pelo);
  // Rayitas de la frente y los cachetes.
  for (final x in [-5.0, 0.0, 5.0]) {
    p.linea(Offset(x, -18), Offset(x * .8, -12), 2.4, p.tono(raya));
  }
  for (final s in [-1.0, 1.0]) {
    p.linea(Offset(s * 20, 0), Offset(s * 14, 2), 2, p.tono(raya));
    p.linea(Offset(s * 19, 6), Offset(s * 14, 7), 2, p.tono(raya));
  }
  // Hocico blanco, nariz y boca.
  p.bola(1, 8, 10, 8, blanco);
  p.poli(const [Offset(-2.6, 4), Offset(2.6, 4), Offset(0, 7.2)], rosa);
  final boca = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round
    ..color = const Color(0xff4a3428);
  if (accion > .2) {
    c.drawOval(Rect.fromCenter(center: const Offset(0, 11), width: 7, height: 3 + 5 * accion), Paint()..color = const Color(0xff7a2430));
  } else {
    c.drawPath(
      Path()
        ..moveTo(-4, 10)
        ..quadraticBezierTo(-2, 12, 0, 9)
        ..quadraticBezierTo(2, 12, 4, 10),
      boca,
    );
  }
  // Bigotes.
  for (final s in [-1.0, 1.0]) {
    for (final dy in [-1.0, 3.0]) {
      c.drawLine(Offset(s * 8, 8), Offset(s * 24, 7 + dy * 1.6), Paint()
        ..strokeWidth = .9
        ..color = const Color(0xccffffff));
    }
  }
  // Ojos enormes detrás de los lentes negros.
  final cierra = (t * .37 % 1) > .96;
  for (final x in [-9.5, 9.5]) {
    final o = Offset(x, -3);
    c.drawCircle(o, 7.6, Paint()..color = const Color(0xccf4fbff));
    if (cierra) {
      c.drawLine(o + const Offset(-5, 0), o + const Offset(5, 0), boca..strokeWidth = 2);
    } else {
      c.drawCircle(o + const Offset(.6, .4), 5.4, Paint()..color = const Color(0xff2c2420));
      c.drawCircle(o + const Offset(-1.2, -1.8), 1.9, Paint()..color = const Color(0xffffffff));
      c.drawCircle(o + const Offset(2, 2), .9, Paint()..color = const Color(0xccffffff));
    }
    c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: 18.5, height: 16), const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xff16161a),
    );
  }
  c.drawLine(const Offset(-1, -5), const Offset(1, -5), Paint()
    ..strokeWidth = 3
    ..color = const Color(0xff16161a));
  c.restore();
  c.restore();
}

/// Tsunami: perro rescatista blanco, con una oreja negra, chaleco rojo y capa tricolor.
void dibujarTsunami(Pincel p, {required double t, double fase = 0, double correr = 0, double accion = 0}) {
  const blanco = 0xf8f6f0, gris = 0xd4d0c8, negro = 0x24242a, rojo = 0xd8281e;
  final c = p.c, a = fase * 2 * pi;
  final bote = correr * sin(a * 2).abs() * 3.5, m = sin(t * 3);
  c.save();
  c.translate(0, -bote);
  // Capa tricolor al viento: amarillo, azul con estrellas y rojo.
  final onda = 3 + correr * 4;
  Offset cp(double u, double v) {
    // u: del cuello (0) a la punta (1); v: de arriba (0) a abajo (1).
    final w = sin(t * 6 - u * 4.2) * onda * u;
    return Offset(4 - u * (62 + correr * 8), -60 + u * (14 - correr * 10) + v * (10 + u * 30) + w);
  }

  const bandas = [0xffd21e, 0x1c4aa8, 0xd8241e];
  for (var k = 0; k < 3; k++) {
    final o = Path()..moveTo(cp(0, k / 3).dx, cp(0, k / 3).dy);
    for (var u = .125; u <= 1.001; u += .125) {
      final q = cp(u, k / 3);
      o.lineTo(q.dx, q.dy);
    }
    for (var u = 1.0; u >= -.001; u -= .125) {
      final q = cp(u, (k + 1) / 3);
      o.lineTo(q.dx, q.dy);
    }
    c.drawPath(o..close(), Paint()..color = p.tono(bandas[k], 1.05));
  }
  for (var k = 0; k < 5; k++) {
    final q = cp(.34 + k * .12, .5 - sin(k / 4 * pi) * .09);
    c.drawCircle(q, 1.7, Paint()..color = const Color(0xffffffff));
  }
  // Cola peluda que se mueve de alegría.
  final cola = Offset(-48 - m * 3, -52 + m.abs() * 3);
  miembro(p, const Offset(-32, -36), cola, 7, 5, blanco);
  p.bola(cola.dx, cola.dy, 7, 7, blanco);
  // Patas del otro lado.
  final u = sin(a) * correr, v = sin(a + pi) * correr;
  _pata(p, -24, -22, v, cos(a + pi) * correr, gris, gris, g: 6.5);
  _pata(p, 16, -22, u, cos(a) * correr, gris, gris, g: 6.5, manga: 0xa81c16);
  // Cuerpo y chaleco de rescatista.
  p.bola(-6, -32, 31, 19, blanco);
  final chaleco = RRect.fromRectAndRadius(const Rect.fromLTRB(-26, -51, 22, -17), const Radius.circular(13));
  c.drawRRect(chaleco, Paint()..shader = Gradient.linear(const Offset(0, -51), const Offset(0, -17), [p.tono(0xf04a38), p.tono(rojo), p.tono(0x9a1812)], const [0, .5, 1]));
  c.save();
  c.clipRRect(chaleco);
  // Arnés negro y cintas que brillan.
  c.drawRect(const Rect.fromLTRB(-10, -52, 6, -16), Paint()..color = p.tono(negro));
  for (final x in [-20.0, 12.0]) {
    c.drawRect(Rect.fromLTWH(x, -52, 5, 40), Paint()..color = p.tono(0xe8ecf0, 1.1));
    c.drawRect(Rect.fromLTWH(x + 1.5, -52, 2, 40), Paint()..color = p.tono(0xffe030, 1.1));
  }
  c.restore();
  // Insignia con la huella.
  c.drawCircle(const Offset(-2, -36), 6.5, Paint()..color = const Color(0xffffffff));
  c.drawCircle(const Offset(-2, -34.6), 2.4, Paint()..color = p.tono(rojo));
  for (final d in [-3.0, 0.0, 3.0]) {
    c.drawCircle(Offset(-2 + d, -38.6 + d.abs() * .35), 1.15, Paint()..color = p.tono(rojo));
  }
  // Patas de este lado, con las mangas rojas.
  _pata(p, -28, -22, u, cos(a) * correr, blanco, blanco, g: 6.5);
  _pata(p, 20, -22, v, cos(a + pi) * correr, blanco, blanco, g: 6.5, manga: rojo);
  // Pecho peludo y nudo amarillo de la capa.
  p.bola(22, -38, 12, 14, blanco);
  p.poli(const [Offset(8, -58), Offset(26, -52), Offset(20, -42), Offset(10, -48)], 0xffd21e);
  p.bola(17, -50, 4, 4, 0xe8b810);
  // Cabeza.
  c.save();
  c.translate(27, -66 + m * .7);
  c.rotate(-.06 - accion * .18);
  // Oreja blanca (la de atrás) y la negra, caídas.
  p.poli(const [Offset(3, -15), Offset(11, -30), Offset(15, -12)], gris);
  p.bola(0, 0, 19, 18, blanco);
  // Mechones del cachete.
  p.poli(const [Offset(-17, 2), Offset(-24, 12), Offset(-12, 12), Offset(-10, 18), Offset(-2, 12)], blanco);
  // Hocico.
  p.bola(15, 5, 12, 9, blanco);
  p.bola(25.5, 1.5, 4.6, 3.8, 0x1c1c20);
  c.drawCircle(const Offset(24.4, .2), 1.2, Paint()..color = const Color(0x88ffffff));
  final abre = max(accion, .25 + .2 * sin(t * 7).abs() * (correr > .3 ? 1 : .4));
  // Boca abierta con la lengua (ladra al usar su habilidad).
  c.drawPath(
    Path()
      ..moveTo(6, 9)
      ..quadraticBezierTo(16, 11 + abre * 2, 25, 7)
      ..quadraticBezierTo(18, 12 + abre * 14, 8, 11 + abre * 6)
      ..close(),
    Paint()..color = const Color(0xff5a1c24),
  );
  c.drawOval(Rect.fromLTWH(12, 9.5 + abre * 3, 8, 3 + abre * 7), Paint()..color = const Color(0xffff8a9a));
  p.poli(const [Offset(-15, -9), Offset(-11, -32), Offset(3, -16)], negro);
  // Un ojo azul y el otro café, como el Tsunami de verdad.
  for (final (x, col) in const [(4.0, 0xff5a3a20), (13.0, 0xff58b8f0)]) {
    c.drawCircle(Offset(x, -5), 3.6, Paint()..color = const Color(0xffffffff));
    c.drawCircle(Offset(x + .5, -4.8), 2.6, Paint()..color = Color(col));
    c.drawCircle(Offset(x + .6, -4.8), 1.3, Paint()..color = const Color(0xff101014));
    c.drawCircle(Offset(x - .4, -5.9), .9, Paint()..color = const Color(0xffffffff));
  }
  c.restore();
  // El ladrido protector: ondas que salen del hocico.
  if (accion > 0) {
    for (var k = 0; k < 3; k++) {
      c.drawArc(
        Rect.fromCircle(center: const Offset(50, -62), radius: 12.0 + k * 9 + (1 - accion) * 14),
        -.7,
        1.4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = Color.fromRGBO(255, 224, 80, accion * (.9 - k * .25)),
      );
    }
  }
  c.restore();
}
