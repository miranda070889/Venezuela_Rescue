import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_objetos.dart';
import 'arte_personajes.dart';
import 'objetos_datos.dart';

/// Los exploradores: la ropa de siempre del niño (casco de aviador, gafas, mono azul con
/// paneles mostaza y alas de cristal) y de la niña (moños rojos, gafas, chaleco, parches y
/// mochila con antena). Mismas medidas que el resto del héroe: pies en (0,0), mira a la derecha.

const _cian = Color(0xff5ff0ff), _cuero = 0x6a4424, _laton = 0xcc9a42;

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

/// Metal brillante (latón, plata) con su reflejo arriba.
Paint _metal(Pincel p, Offset o, double r, int col) =>
    Paint()..shader = Gradient.radial(o + Offset(-r * .35, -r * .45), r * 1.5, [p.tono(aclarar(col, .55), 1.1), p.tono(col), p.tono(Pincelito.oscuro(col, .55))], const [0, .45, 1]);

// ---------------------------------------------------------------- Manos y brazos

/// Mano con guante sin dedos (o sin guante): la punta de los dedos queda al aire.
/// Con [modelo], el guante es el modelo 3D girado [giro] (la dirección del antebrazo) y
/// oscurecido [sombra].
void dibujarMano(Pincel p, Offset o, double rx, double ry, int piel, int? guante, {String? modelo, double giro = 0, double sombra = 1}) {
  if (guante != null && dibujarObjeto(p, modelo, en: o, giro: giro, f: sombra)) return;
  if (guante == null) {
    p.bola(o.dx, o.dy, rx, ry, piel);
    return;
  }
  p.bola(o.dx + rx * .35, o.dy + ry * .1, rx * .62, ry * .7, piel);
  p.bola(o.dx, o.dy, rx * .95, ry * .95, guante);
  // Nudillos de latón.
  p.c.drawCircle(o + Offset(rx * .35, -ry * .35), rx * .2, Paint()..color = p.tono(_laton, 1.1));
}

/// Puño del guante y brazalete, en el antebrazo que va de [a] (codo) a [b] (muñeca).
void dibujarPunos(Pincel p, Atuendo at, Offset a, Offset b, double r) {
  final d = b - a;
  if (d.distance < 1) return;
  final u = d / d.distance;
  if (at.brazal != null) {
    miembro(p, b - u * 9, b - u * 3, r + 1.2, r + 1.2, at.brazal!);
    p.linea(b - u * 6 + Offset(-u.dy, u.dx) * (r + 1), b - u * 6 - Offset(-u.dy, u.dx) * (r + 1), 1.4, p.tono(0xc8384a));
  }
  if (at.guante != null) miembro(p, b - u * 2.5, b + u * .5, r + .8, r + .8, Pincelito.oscuro(at.guante!, 1.25));
}

// ---------------------------------------------------------------- Espalda

/// Mochila con alas de cristal: un tanque de metal con bandas de latón y dos alas que
/// brillan y aletean un poco más al correr.
/// [sinTanque]: solo las alas (respaldo de las alas de ángel). Devuelve true.
bool dibujarAlas(Pincel p, Atuendo a, {required double correr, required double t, bool sinTanque = false}) {
  final c = p.c, aleteo = sin(t * 6) * (2 + 4 * correr);
  for (final (raiz, punta, borde, fin, f) in [
    (const Offset(-22, -92), Offset(-70, -122 + aleteo), Offset(-66, -100 + aleteo), const Offset(-30, -80), 1.0),
    (const Offset(-26, -80), Offset(-64, -84 + aleteo * .6), Offset(-56, -68 + aleteo * .6), const Offset(-30, -70), .8),
  ]) {
    final ala = Path()
      ..moveTo(raiz.dx, raiz.dy)
      ..quadraticBezierTo((raiz.dx + punta.dx) / 2, punta.dy - 2, punta.dx, punta.dy)
      ..lineTo(borde.dx, borde.dy)
      ..quadraticBezierTo((borde.dx + fin.dx) / 2, fin.dy + 4, fin.dx, fin.dy)
      ..close();
    p.resplandor((raiz.dx + punta.dx) / 2, (raiz.dy + borde.dy) / 2, 26 * f, const Color(0x3358e0ff));
    c.drawPath(
      ala,
      Paint()
        ..shader = Gradient.linear(raiz, punta, [
          p.tono(0xc8fbff).withValues(alpha: .85),
          p.tono(0x7ee4ff).withValues(alpha: .6),
          p.tono(0x38b8e8).withValues(alpha: .35),
        ], const [0, .5, 1]),
    );
    // Nervios y marco de latón.
    for (final k in [.35, .7]) {
      p.linea(raiz, Offset.lerp(punta, borde, k)!, 1.1, const Color(0xccffffff));
    }
    c.drawPath(ala, _trazo(p.tono(Pincelito.oscuro(_laton, f)), 2));
  }
  if (sinTanque) return true;
  // El tanque, en 3D; su mirilla late.
  if (dibujarObjeto(p, 'tanque_0', en: espaldaBolso, escala: escalaBolso)) {
    final o = espaldaBolso + Offset(mirillaTanque.$1, -mirillaTanque.$2) * escalaBolso;
    p.resplandor(o.dx, o.dy, 8 + 2.5 * sin(t * 4), _cian.withValues(alpha: .45));
    return true;
  }
  p.caja(-33, -98, 21, 42, 0x56606e, rad: 8);
  for (final y in [-92.0, -68.0]) {
    p.caja(-34, y, 23, 5, _laton, vert: true, a: 1.4, rad: 2);
  }
  c.drawCircle(const Offset(-22.5, -80), 4.2, Paint()..color = p.tono(0x1c2430));
  p.resplandor(-22.5, -80, 9, _cian.withValues(alpha: .5));
  c.drawCircle(const Offset(-22.5, -80), 2.6, Paint()..color = _cian);
  // Toberas abajo.
  for (final x in [-29.0, -19.0]) {
    p.caja(x - 3.5, -58, 7, 6, 0x3a404a, rad: 2);
  }
  return true;
}

/// Mochila de inventora de la niña: de cuero, con su bolsillo, una antena con luz y una
/// llave inglesa asomada.
void dibujarMochilaTecno(Pincel p, Atuendo a, {required double t}) {
  final c = p.c, k = a.bolsoCol;
  // En 3D: solo falta el foco de la antena, que parpadea.
  if (dibujarObjeto(p, nombreBolso(a), en: espaldaBolso, escala: escalaBolso)) {
    final o = espaldaBolso + Offset(focoTecno.$1, -focoTecno.$2) * escalaBolso;
    p.resplandor(o.dx, o.dy, 7 + 3 * sin(t * 6), const Color(0x77ff5a5a));
    return;
  }
  // Antena.
  p.linea(const Offset(-30, -94), const Offset(-34, -126), 2, p.tono(0x9aa4b0));
  p.resplandor(-34, -127, 8 + 2 * sin(t * 6), const Color(0x66ff5a5a));
  c.drawCircle(const Offset(-34, -127), 3, Paint()..color = p.tono(0xff4a4a, 1.2));
  // Llave inglesa.
  p.linea(const Offset(-17, -92), const Offset(-12, -112), 3.4, p.tono(0xa8b0bc));
  c.drawCircle(const Offset(-11.5, -114), 5, Paint()..color = p.tono(0xa8b0bc));
  // La boca de la llave.
  p.caja(-12.5, -121, 4, 6, 0x1c1c22, rad: 1);
  p.caja(-38, -98, 26, 44, k, rad: 9);
  p.caja(-39, -98, 28, 13, Pincelito.oscuro(k, .78), rad: 6);
  p.caja(-40, -78, 16, 18, Pincelito.oscuro(k, .85), rad: 4);
  p.caja(-34, -88, 6, 6, _laton, rad: 1.5);
  // Costuras.
  p.linea(const Offset(-38, -66), const Offset(-25, -66), 1.2, p.tono(aclarar(k, .45)).withValues(alpha: .7));
  // Un parche cian.
  p.bola(-22, -64, 3.4, 3.4, 0x4ed8e8);
}

// ---------------------------------------------------------------- Torsos

/// Mono del explorador: canesú mostaza, cremallera, arnés de cuero y el cinturón con brújula.
void torsoExplorador(Pincel p, Atuendo a) {
  final c = p.c, oscuro = p.tono(Pincelito.oscuro(a.tela, .55));
  // Canesú en V.
  p.poli(const [Offset(-18, -98), Offset(22, -98), Offset(22, -84), Offset(12, -80), Offset(7, -73), Offset(2, -80), Offset(-18, -86)], a.adorno, vert: true, a: 1.2);
  c.drawPath(
    Path()..addPolygon(const [Offset(-18, -86), Offset(2, -80), Offset(7, -73), Offset(12, -80), Offset(22, -84)], false),
    _trazo(p.tono(Pincelito.oscuro(a.adorno, .6)), 1.6),
  );
  // Franja mostaza del costado.
  p.poli(const [Offset(-14, -80), Offset(-9, -80), Offset(-8, -46), Offset(-14, -46)], a.adorno, vert: true);
  // Cremallera.
  p.linea(const Offset(7, -73), const Offset(7, -48), 2.2, p.tono(0xd8dce4));
  for (var y = -71.0; y < -49; y += 3) {
    p.linea(Offset(5.6, y), Offset(8.4, y), .9, oscuro);
  }
  p.caja(5, -76, 4, 6, 0xd8dce4, rad: 1);
  // Arnés: dos tirantes y una correa de pecho con hebilla.
  for (final (x0, x1) in const [(14.0, 14.5), (-4.0, -6.0)]) {
    p.linea(Offset(x0, -97), Offset(x1, -50), 4, p.tono(_cuero));
    p.linea(Offset(x0 + .9, -97), Offset(x1 + .9, -50), 1, p.tono(aclarar(_cuero, .35)).withValues(alpha: .6));
  }
  p.linea(const Offset(-14, -68), const Offset(18, -66), 3.6, p.tono(_cuero));
  for (final o in const [Offset(14.2, -67), Offset(14.1, -86)]) {
    c.drawRect(Rect.fromCenter(center: o, width: 6, height: 6), _trazo(p.tono(_laton, 1.1), 1.8));
  }
}

/// Cinturón ancho de cuero con la brújula de latón, un bolsito y una llave.
void cintoExplorador(Pincel p, Atuendo a) {
  final c = p.c;
  p.caja(-15, -53, 31, 8, a.cinto, vert: true, rad: 3);
  p.caja(-16, -53, 9, 13, Pincelito.oscuro(a.cinto, .85), rad: 2.5);
  p.linea(const Offset(-16, -48), const Offset(-7, -48), 1, p.tono(aclarar(a.cinto, .4)));
  // Brújula.
  const o = Offset(8, -49);
  c.drawCircle(o, 6.4, Paint()..color = p.tono(0x2a1a10));
  c.drawCircle(o, 5.6, _metal(p, o, 5.6, _laton));
  c.drawCircle(o, 3.8, Paint()..color = p.tono(0xf4eedc));
  p.linea(o + const Offset(-1.6, 2.2), o + const Offset(1.6, -2.2), 1.4, p.tono(0xd8283a));
  c.drawCircle(o, .9, Paint()..color = p.tono(0x2a2a2a));
}

/// Franela turquesa, chaleco azul con ribete mostaza y la correa roja cruzada.
void torsoExploradora(Pincel p, Atuendo a) {
  final c = p.c, ribete = p.tono(0xdca23a);
  final atras = [const Offset(-18, -98), const Offset(1, -98), const Offset(-1, -80), const Offset(-3, -46), const Offset(-18, -46)];
  final frente = [const Offset(12, -98), const Offset(22, -98), const Offset(22, -46), const Offset(11, -46), const Offset(14, -72)];
  for (final l in [atras, frente]) {
    p.poli(l, a.adorno, vert: true, a: 1.15);
    c.drawPath(Path()..addPolygon(l.sublist(1, 4), false), _trazo(ribete, 2.2));
  }
  // Cuello del chaleco.
  p.poli(const [Offset(0, -97), Offset(5, -88), Offset(9, -97)], 0xdca23a);
  // Correa cruzada con su hebilla.
  p.linea(const Offset(15, -96), const Offset(-12, -52), 4.6, p.tono(0xc8384a));
  p.linea(const Offset(16, -95), const Offset(-11, -51), 1, p.tono(0xf07080).withValues(alpha: .7));
  c.drawRect(Rect.fromCenter(center: const Offset(4, -77), width: 6.4, height: 5.6), _trazo(p.tono(0xd8dce4, 1.1), 1.8));
}

/// Cinturón de la niña: hebilla plateada, la cinta roja que cuelga y un bolsito.
void cintoExploradora(Pincel p, Atuendo a) {
  p.caja(-15, -52, 31, 7, a.cinto, vert: true, rad: 3);
  p.caja(3, -53.5, 9, 9, 0xc8ced8, rad: 1.5);
  p.caja(5, -51.5, 5, 5, a.cinto, rad: 1);
  p.poli(const [Offset(13, -48), Offset(17, -48), Offset(16, -36), Offset(14.5, -39), Offset(13, -36)], 0xc8384a);
  p.caja(-17, -52, 10, 13, Pincelito.oscuro(a.cinto, .85), rad: 2.5);
  p.bola(-12, -46, 1.6, 1.6, _laton);
}

// ---------------------------------------------------------------- Piernas

/// Rodillera de metal con su remache.
void dibujarRodillera(Pincel p, Offset rodilla, int Function(int) sombra) {
  p.bola(rodilla.dx + 3, rodilla.dy, 7.4, 8.4, sombra(0x7e8692));
  p.c.drawCircle(rodilla + const Offset(4, 0), 1.8, Paint()..color = p.tono(sombra(0xd8dce4)));
}

/// Parches cosidos del pantalón de la niña y el ruedo rojo.
void dibujarParches(Pincel p, Offset cad, Offset ro, Offset pie, int Function(int) sombra) {
  final u = (ro - cad) / max(1, (ro - cad).distance), d = (pie - ro) / max(1, (pie - ro).distance);
  for (final (o, col) in [(cad + u * 12 + const Offset(2, 0), 0x5a8a3a), (ro + d * 4 + const Offset(1, 0), 0xc84a3a)]) {
    p.c.save();
    p.c.translate(o.dx, o.dy);
    p.c.rotate(.2);
    p.caja(-4.5, -4, 9, 8, sombra(col), rad: 1.5);
    p.c.drawRect(const Rect.fromLTWH(-3.2, -2.8, 6.4, 5.6), _trazo(p.tono(sombra(0xf4e8c8)).withValues(alpha: .7), .8)..strokeCap = StrokeCap.butt);
    p.c.restore();
  }
  miembro(p, ro + d * 8, ro + d * 10.5, 8.6, 8.4, sombra(0xd8506a));
}

/// Correas con hebilla de las botas y, en las de la niña, la franja de luz de la suela.
void dibujarBota(Pincel p, Atuendo a, Offset Function(double, double) q, Offset ro, Offset pie, int Function(int) sombra) {
  final d = (pie - ro) / max(1, (pie - ro).distance);
  for (final k in [11.0, 16.0]) {
    final o = ro + d * k, n = Offset(-d.dy, d.dx) * 9;
    p.linea(o + n, o - n, 2.4, p.tono(sombra(Pincelito.oscuro(a.zapato, .5))));
    p.c.drawCircle(o + n * .4, 1.5, Paint()..color = p.tono(sombra(_laton)));
  }
  if (a.botaLuz) {
    p.linea(q(-5, 7), q(16, 7), 2.2, _cian);
    p.resplandor(q(6, 7).dx, q(6, 7).dy, 10, _cian.withValues(alpha: .35));
  }
}
