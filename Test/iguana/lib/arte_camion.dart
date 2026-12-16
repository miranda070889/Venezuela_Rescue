/// Mundo 9 (Carúpano): el camión de asfalto visto desde atrás (estacionado en cada zona de
/// asfaltado), el jugador de espaldas, los autobuses, los animales y las cosas de la calle. El
/// Malibú que maneja el jugador está en arte_malibu.dart.
/// Todo se dibuja con los pies (o las ruedas) en (0, 0) y hacia arriba negativo.
library;

import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_personajes.dart';
import 'arte_rostro.dart' show peinadosLargos;

int _osc(int k, double f) => Pincelito.oscuro(k, f);

// ---------------------------------------------------------------- El camión

/// Caja del dibujo del camión (sin la gente).
const cajaCamion = Rect.fromLTWH(-190, -440, 380, 445);

/// Dibuja [f] con un borde oscuro alrededor (se lee mejor de lejos y sobre cualquier fondo).
void conContorno(Canvas c, double g, void Function(Pincel) f, {int color = 0xff1c1418}) {
  c.saveLayer(null, Paint()..colorFilter = ColorFilter.mode(Color(color), BlendMode.srcIn));
  for (var k = 0; k < 8; k++) {
    final a = k * pi / 4;
    c.save();
    c.translate(cos(a) * g, sin(a) * g);
    f(Pincel(c, 1));
    c.restore();
  }
  c.restore();
  f(Pincel(c, 1));
}

/// El camión de asfalto por detrás y un poco desde arriba: la cabina al fondo, el tanque de acero
/// con su pasarela, la plataforma de atrás y el chasis con la barra regadora.
/// [freno] enciende las luces de freno; [rueda] (0 a 1) mueve el dibujo de las llantas.
void dibujarCamion(Pincel p, {bool freno = false, double rueda = 0}) {
  final c = p.c;
  // ---- La cabina, al fondo (se ve por encima del tanque).
  p.caja(-122, -366, 244, 90, 0xe8961a, vert: true, a: 1.2, z: .65, rad: 10);
  p.poli(const [Offset(-122, -358), Offset(122, -358), Offset(110, -376), Offset(-110, -376)], 0xffc848, vert: true, a: 1.2, z: .9);
  p.caja(-60, -354, 120, 22, 0x1a2230, vert: true, rad: 6);
  c.drawPath(Path()..addPolygon(const [Offset(-50, -353), Offset(-26, -353), Offset(-38, -333), Offset(-56, -333)], true), Paint()..color = const Color(0x33ffffff));
  // Licuadoras (luces giratorias) en el techo: el brillo se pinta aparte.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 88 - 13, -384, 26, 10, 0x2a2a30, rad: 3);
    p.bola(s * 88, -388, 11, 9, 0xff9418);
  }
  // Espejos de la cabina, afuera del ancho del tanque.
  for (final s in [-1.0, 1.0]) {
    p.linea(Offset(s * 120, -320), Offset(s * 160, -328), 4, p.tono(0x222226));
    p.caja(s * 164 - 9, -356, 18, 44, 0x1a1a1e, vert: true, rad: 4);
    p.caja(s * 164 - 6, -352, 12, 36, 0x5a6878, vert: true, a: 1.4, z: .8, rad: 3);
  }
  // ---- Chimenea del quemador, a la izquierda.
  p.caja(-150, -380, 14, 230, 0x9aa0a8, a: 1.4, z: .5, rad: 5);
  p.caja(-153, -384, 20, 10, 0x2a2a30, rad: 3);
  for (var y = -366.0; y < -160; y += 40) {
    p.linea(Offset(-150, y), Offset(-136, y), 2, p.tono(0x5a6068));
  }
  // ---- El tanque: un cilindro visto desde atrás y desde arriba.
  const lejos = Offset(0, -300), cerca = Offset(0, -196);
  const wl = 236.0, hl = 116.0, wc = 276.0, hc = 160.0;
  final cuerpo = Path()
    ..moveTo(-wc / 2, cerca.dy)
    ..lineTo(-wl / 2, lejos.dy)
    ..arcTo(Rect.fromCenter(center: lejos, width: wl, height: hl), pi, pi, false)
    ..lineTo(wc / 2, cerca.dy)
    ..close();
  c.drawPath(
    cuerpo,
    Paint()
      ..shader = Gradient.linear(
        const Offset(-140, 0),
        const Offset(140, 0),
        [p.tono(0x5a5e66), p.tono(0xd8dce2), p.tono(0xffffff), p.tono(0xa8aeb6), p.tono(0x4a4e56)],
        const [0, .3, .42, .7, 1],
      ),
  );
  // Anillos soldados a lo largo del tanque.
  for (final u in const [.33, .66]) {
    final ctr = Offset.lerp(cerca, lejos, u)!, w = wc + (wl - wc) * u, h = hc + (hl - hc) * u;
    c.drawArc(
      Rect.fromCenter(center: ctr, width: w, height: h),
      pi * 1.02,
      pi * .96,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = p.tono(0x6a7078),
    );
  }
  // Pasarela de rejilla encima del tanque, con sus barandas amarillas.
  p.poli(const [Offset(-30, -272), Offset(30, -272), Offset(24, -352), Offset(-24, -352)], 0x3a3e44, vert: true, a: .9, z: 1.2);
  for (var y = -350.0; y < -274; y += 8) {
    p.linea(Offset(-29 + (y + 350) * .07, y), Offset(29 - (y + 350) * .07, y), 1.2, p.tono(0x6a6e74));
  }
  for (final s in [-1.0, 1.0]) {
    for (final (y, alto) in const [(-300.0, 34.0), (-326.0, 28.0), (-350.0, 24.0)]) {
      p.linea(Offset(s * (34 - (y + 300) * -.05), y), Offset(s * (34 - (y + 300) * -.05), y - alto), 3, p.tono(0xf2c41e));
    }
    p.linea(Offset(s * 34, -334), Offset(s * 29, -374), 3, p.tono(0xf2c41e));
  }
  // Plataforma de atrás, donde va parada la gente: plancha antideslizante.
  p.poli(const [Offset(-124, -258), Offset(124, -258), Offset(110, -290), Offset(-110, -290)], 0x6a6e76, vert: true, a: .85, z: 1.2);
  for (var k = 0; k < 18; k++) {
    for (var j = 0; j < 3; j++) {
      final x = -110 + k * 13.0 + (j.isEven ? 0 : 6), y = -284 + j * 9.0;
      p.linea(Offset(x, y), Offset(x + 5, y - 2), 1.6, p.tono(0x8a8e96));
    }
  }
  p.caja(-126, -260, 252, 6, 0x3a3e44, vert: true);
  // Barandas de los lados de la plataforma.
  for (final s in [-1.0, 1.0]) {
    p.linea(Offset(s * 122, -260), Offset(s * 122, -318), 4, p.tono(0xf2c41e));
    p.linea(Offset(s * 108, -290), Offset(s * 108, -340), 3.4, p.tono(0xf2c41e));
    p.linea(Offset(s * 122, -318), Offset(s * 108, -340), 3.6, p.tono(0xf2c41e));
    p.linea(Offset(s * 122, -292), Offset(s * 108, -316), 2.6, p.tono(0xe0b018));
  }
  // ---- La tapa de atrás del tanque.
  final tapa = Rect.fromCenter(center: const Offset(0, -192), width: 272, height: 136);
  c.drawOval(tapa, Paint()..shader = Gradient.radial(const Offset(-50, -222), 180, [p.tono(0xffffff, 1.2), p.tono(0xc8ccd2), p.tono(0x8a9098), p.tono(0x50545c)], const [0, .3, .75, 1]));
  c.drawOval(
    tapa,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = p.tono(0x7a8088),
  );
  c.drawOval(
    tapa.deflate(13),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x66ffffff),
  );
  // Franja amarilla con el letrero, el termómetro y la tapa con pernos.
  c.save();
  c.clipPath(Path()..addOval(tapa));
  c.drawRect(const Rect.fromLTWH(-140, -238, 280, 24), Paint()..color = p.tono(0xf2c41e));
  for (var x = -140.0; x < 140; x += 28) {
    c.drawPath(Path()..addPolygon([Offset(x, -214), Offset(x + 12, -214), Offset(x + 20, -238), Offset(x + 8, -238)], true), Paint()..color = p.tono(0x222226));
  }
  c.restore();
  p.caja(-58, -236, 116, 20, 0xf4f2e8, rad: 4);
  p.letrero('ASFALTO', 0, -226, 14, 0x2a2e36);
  p.bola(0, -184, 30, 26, 0xb8bcc4);
  for (var k = 0; k < 10; k++) {
    final a = k * pi / 5;
    c.drawCircle(Offset(cos(a) * 25, -184 + sin(a) * 21), 2.8, Paint()..color = p.tono(0x5a5e66));
  }
  p.bola(0, -184, 9, 8, 0x8a9098);
  // Termómetro del asfalto caliente.
  c.drawCircle(const Offset(78, -186), 15, Paint()..color = p.tono(0x2a2a30));
  c.drawCircle(const Offset(78, -186), 12, Paint()..color = p.tono(0xf4f4f0));
  p.linea(const Offset(78, -186), const Offset(86, -194), 2, const Color(0xffd02a20));
  // Válvulas y tubos que bajan a la barra.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 46 - 7, -140, 14, 60, 0x2a2a30, a: 1.3, z: .6, rad: 4);
    p.bola(s * 46, -142, 12, 7, 0xd82a1e);
  }
  // ---- El chasis de atrás.
  // Ruedas dobles (debajo de todo).
  for (final s in [-1.0, 1.0]) {
    for (final k in [0.0, 1.0]) {
      final x = s * (112 + k * 36) - 17;
      p.caja(x, -86, 34, 86, 0x1a1a1e, a: 1.7, z: .6, rad: 10);
      for (var j = 0; j < 7; j++) {
        final y = -82 + ((j * 12 + rueda * 84) % 84);
        p.linea(Offset(x + 3, y), Offset(x + 31, y), 2.4, const Color(0x55000000));
      }
      p.linea(Offset(x + 17, -84), Offset(x + 17, -2), 1, const Color(0x22ffffff));
    }
    // Loderas con el reflectivo.
    p.caja(s * 130 - 34, -64, 68, 54, 0x1c1c20, vert: true, rad: 3);
    p.caja(s * 130 - 30, -26, 60, 6, 0xd8d8d8);
    // Guardafango.
    p.caja(s * 130 - 46, -108, 92, 24, 0x2a2a30, vert: true, rad: 8);
  }
  // Cajas de herramientas amarillas a los lados, con el triángulo de advertencia.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 118 - 40, -162, 80, 56, 0xf2c41e, vert: true, a: 1.25, z: .75, rad: 5);
    p.linea(Offset(s * 118 - 34, -148), Offset(s * 118 + 34, -148), 1.4, p.tono(0xb08a10));
    p.poli([Offset(s * 118 - 15, -116), Offset(s * 118 + 15, -116), Offset(s * 118, -142)], 0xd82a1e);
    p.poli([Offset(s * 118 - 8, -120), Offset(s * 118 + 8, -120), Offset(s * 118, -134)], 0xf2c41e);
  }
  // Viga y parachoques con franjas rojas y blancas.
  p.caja(-104, -112, 208, 44, 0x2c2c32, vert: true, rad: 4);
  final barra = Rect.fromLTWH(-150, -70, 300, 22);
  c.save();
  c.clipRRect(RRect.fromRectAndRadius(barra, const Radius.circular(4)));
  for (var x = -180.0; x < 160; x += 24) {
    c.drawPath(Path()..addPolygon([Offset(x, -48), Offset(x + 12, -48), Offset(x + 34, -70), Offset(x + 22, -70)], true), Paint()..color = p.tono(0xe02a26));
    c.drawPath(Path()..addPolygon([Offset(x + 12, -48), Offset(x + 24, -48), Offset(x + 46, -70), Offset(x + 34, -70)], true), Paint()..color = p.tono(0xf8f8f8));
  }
  c.restore();
  // Luces: freno, cruce y retroceso.
  for (final s in [-1.0, 1.0]) {
    final luz = freno ? const Color(0xffff3020) : p.tono(0x8a1a14);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s * 82 - 17, -104, 34, 18), const Radius.circular(5)), Paint()..color = luz);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s * 82 - 17 + s * 36, -104, 26, 18), const Radius.circular(5)), Paint()..color = p.tono(0xf29a20));
    c.drawCircle(Offset(s * 82, -95), 5, Paint()..color = const Color(0x55ffffff));
    if (freno) p.resplandor(s * 82, -95, 54, const Color(0x99ff2a10));
  }
  // Placa.
  p.caja(-30, -104, 60, 26, 0xf4f2e8, rad: 3);
  p.letrero('SUC-09', 0, -91, 12, 0x1a1a40);
  // Barra regadora: más ancha que el camión, con sus boquillas.
  p.caja(-168, -42, 336, 13, 0x1e1e22, vert: true, a: 1.6, z: .7, rad: 4);
  for (var x = -160.0; x <= 160; x += 13) {
    p.poli([Offset(x - 3.5, -29), Offset(x + 3.5, -29), Offset(x, -20)], 0x3a3a3e);
  }
}

/// El riego de asfalto que sale de la barra (por debajo del camión).
void dibujarRiego(Canvas c, double t) {
  final r = Random((t * 30).floor());
  for (var i = 0; i < 28; i++) {
    final x = -160 + i * 11.8, l = 24 + r.nextDouble() * 34;
    c.drawLine(
      Offset(x, -22),
      Offset(x + (r.nextDouble() - .5) * 8, -22 + l),
      Paint()
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..color = Color.fromRGBO(30, 22, 18, .55 + r.nextDouble() * .4),
    );
  }
  final b = Rect.fromLTWH(-190, -40, 380, 70);
  c.drawOval(b, Paint()..shader = Gradient.radial(b.center, 190, const [Color(0x553a2a20), Color(0x003a2a20)]));
  // Vapor del asfalto caliente.
  for (var i = 0; i < 5; i++) {
    final u = (t * .7 + i / 5) % 1;
    c.drawCircle(Offset(-120 + i * 60 + sin(t * 2 + i) * 10, -10 - u * 90), 14 + u * 24, Paint()..color = Color.fromRGBO(230, 230, 236, .35 * (1 - u)));
  }
}

// ---------------------------------------------------------------- La gente de espaldas

/// El jugador de espaldas, vestido según [a]: mide unos 150 (en el Malibú se ve de él, por el
/// vidrio de atrás, de los hombros para arriba). [ataca] de 0 a 1 levanta el brazo derecho;
/// [agacha] de 0 a 1 lo encoge.
void dibujarDeEspaldas(Pincel p, Atuendo a, {double ataca = 0, double t = 0, double agacha = 0, Color? brillo}) {
  final c = p.c;
  const piel = 0xf2c8a0;
  final pelo = a.pelo;
  final balanceo = sin(t * 3) * 1.5;
  c.save();
  c.translate(0, 0);
  c.scale(1, 1 - agacha * .18);
  // Piernas separadas, firmes sobre la plataforma, y los zapatos con su suela.
  for (final s in [-1.0, 1.0]) {
    final x = s * 11 + balanceo * .3;
    final pierna = a.falda != null && a.corte == 'piel' ? piel : a.pantalon;
    miembro(p, Offset(x, -58), Offset(x + s * 3, -10), 11, 9.5, pierna);
    if (a.bota) miembro(p, Offset(x + s * 3, -28), Offset(x + s * 3, -8), 10.5, 10, a.zapato);
    p.bola(x + s * 3, -6, 12, 7.5, a.zapato);
    p.caja(x + s * 3 - 11, -2, 22, 3.5, 0xe8e4dc, rad: 2);
  }
  // Bolsillos de atrás del pantalón.
  if (a.falda == null) {
    for (final s in [-1.0, 1.0]) {
      p.caja(s * 10 - 6, -56, 12, 10, _osc(a.pantalon, .8), rad: 2);
    }
  } else {
    p.poli(const [Offset(-19, -70), Offset(19, -70), Offset(29, -36), Offset(-29, -36)], a.falda!, vert: true);
    p.linea(const Offset(-29, -37), const Offset(29, -37), 3, p.tono(a.ruedo));
  }
  // Capa.
  if (a.capa != null) {
    p.poli([const Offset(-22, -104), const Offset(22, -104), Offset(34 + balanceo * 2, -30), Offset(-34 + balanceo * 2, -30)], a.capa!, vert: true, a: 1.2, z: .7);
  }
  // Brazo izquierdo agarrado de la baranda; el derecho lanza el poder.
  final manga = a.mangaLarga ? a.tela : piel;
  miembro(p, const Offset(-21, -98), Offset(-30, -72 + balanceo), 8, 7, a.tela);
  miembro(p, Offset(-30, -72 + balanceo), const Offset(-34, -50), 7, 6.5, manga);
  p.bola(-34, -48, 6.5, 6.5, piel);
  final mano = Offset.lerp(const Offset(32, -52), const Offset(26, -170), ataca)!;
  final codo = Offset.lerp(const Offset(30, -74), const Offset(34, -128), ataca)!;
  // Torso con hombros, sombra del lado derecho y el cuello de la camisa.
  if (a.capa == null) {
    final torso = Path()
      ..moveTo(-24, -98)
      ..quadraticBezierTo(-20, -106, 0, -107)
      ..quadraticBezierTo(20, -106, 24, -98)
      ..lineTo(19, -56)
      ..lineTo(-19, -56)
      ..close();
    p.camino(torso, a.tela, vert: true, a: 1.15, z: .7);
    c.save();
    c.clipPath(torso);
    c.drawRect(const Rect.fromLTWH(6, -110, 30, 60), Paint()..color = const Color(0x22000000));
    c.restore();
    if (a.estampa == 'rayas') {
      for (var y = -98.0; y < -60; y += 8) {
        p.linea(Offset(-20, y), Offset(20, y), 2.4, p.tono(a.adorno));
      }
    }
    // Costura del medio y el cuello.
    p.linea(const Offset(0, -102), const Offset(0, -62), 1.2, p.tono(_osc(a.tela, .7)));
    c.drawArc(
      Rect.fromCenter(center: const Offset(0, -104), width: 22, height: 10),
      pi,
      pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = p.tono(_osc(a.tela, .75)),
    );
    p.caja(-20, -62, 40, 8, a.cinto, rad: 2);
  }
  // Alas de cristal a los lados del tanque.
  if (a.bolso == 'alas') {
    for (final s in [-1.0, 1.0]) {
      final o = sin(t * 6) * 3;
      p.c.drawPath(
        Path()..addPolygon([Offset(s * 10, -96), Offset(s * 52, -120 + o), Offset(s * 48, -100 + o), Offset(s * 12, -80)], true),
        Paint()..color = p.tono(0x8ee8ff).withValues(alpha: .6),
      );
      p.c.drawPath(
        Path()..addPolygon([Offset(s * 10, -96), Offset(s * 52, -120 + o), Offset(s * 48, -100 + o), Offset(s * 12, -80)], true),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = p.tono(0xcc9a42),
      );
    }
    p.caja(-12, -100, 24, 40, 0x56606e, vert: true, rad: 8);
    p.caja(-13, -94, 26, 5, 0xcc9a42, rad: 2);
    p.c.drawCircle(const Offset(0, -78), 3, Paint()..color = const Color(0xff5ff0ff));
  }
  // Morral con sus correas sobre los hombros.
  if (a.bolso == 'morral' || a.bolso == 'cohete' || a.bolso == 'tecno') {
    final col = a.bolsoCol == 0 ? 0x2a7ab0 : a.bolsoCol;
    for (final s in [-1.0, 1.0]) {
      p.linea(Offset(s * 13, -104), Offset(s * 14, -94), 4, p.tono(_osc(col, .7)));
    }
    p.caja(-17, -98, 34, 42, col, vert: true, a: 1.2, z: .7, rad: 9);
    p.caja(-12, -76, 24, 16, _osc(col, .78), rad: 4);
    p.linea(const Offset(-12, -90), const Offset(12, -90), 1.4, p.tono(0xd8d8d8));
    p.caja(-5, -102, 10, 5, _osc(col, .6), rad: 2);
  }
  miembro(p, const Offset(21, -98), codo, 8, 7, a.tela);
  miembro(p, codo, mano, 7, 6.5, manga);
  p.bola(mano.dx, mano.dy, 6.5, 6.5, piel);
  if (ataca > .3 && brillo != null) {
    p.resplandor(mano.dx, mano.dy - 6, 34 * ataca, brillo);
    c.drawCircle(Offset(mano.dx, mano.dy - 8), 7 * ataca, Paint()..color = const Color(0xffffffff));
  }
  // Bufanda con las puntas al viento.
  if (a.bufanda != null) {
    p.caja(-14, -110, 28, 10, a.bufanda!, rad: 4);
    p.poli([const Offset(-4, -106), Offset(-26 + balanceo * 2, -90), Offset(-19 + balanceo * 2, -84), const Offset(2, -102)], a.bufanda2);
  }
  // Cuello, orejas y la cabeza por detrás.
  miembro(p, const Offset(0, -104), const Offset(0, -116), 6.5, 6.5, piel);
  for (final sg in [-1.0, 1.0]) {
    p.bola(sg * 18.5, -128, 5, 7.5, piel);
    p.bola(sg * 19, -128, 2.4, 4, _osc(piel, .78));
  }
  final peloOsc = a.nina ? pelo : _osc(pelo, .75);
  p.bola(0, -132, 19, 20, peloOsc);
  // Mechones y la nuca (con moños, el pelo corto termina parejo).
  for (final (dx, dy) in a.peinado == 'monos' || a.peinado == 'bob' ? const <(double, double)>[] : const [(-10.0, -122.0), (-3.0, -119.0), (4.0, -119.0), (11.0, -122.0)]) {
    p.poli([Offset(dx - 4, dy - 6), Offset(dx + 4, dy - 6), Offset(dx, dy + 4)], peloOsc);
  }
  for (var k = 0; k < (a.peinado == 'monos' ? 0 : 4); k++) {
    c.drawArc(
      Rect.fromCenter(center: Offset(-6.0 + k * 4, -138), width: 22, height: 26),
      pi * .7,
      pi * .5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = p.tono(_osc(peloOsc, .7)),
    );
  }
  c.drawArc(
    Rect.fromCenter(center: const Offset(-5, -138), width: 22, height: 18),
    pi * 1.1,
    pi * .6,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = const Color(0x55ffffff),
  );
  if (a.peinado == 'monos') {
    // Dos moños.
    for (final s in [-1.0, 1.0]) {
      p.c.drawCircle(Offset(s * 13, -150), 10, Paint()..color = p.tono(pelo));
      p.c.drawArc(Rect.fromCircle(center: Offset(s * 13, -150), radius: 6), -.5, 4, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = p.tono(_osc(pelo, .6)));
    }
  } else if (a.peinado == 'melena' || a.peinado == 'largo' || peinadosLargos.contains(a.peinado)) {
    // Pelo largo suelto por la espalda.
    p.camino(
      Path()
        ..moveTo(-18, -134)
        ..quadraticBezierTo(-22 + balanceo * 2, -104, -16 + balanceo * 3, a.peinado == 'largo' ? -104 : a.peinado == 'melena' ? -88 : -74)
        ..lineTo(16 + balanceo * 3, a.peinado == 'largo' ? -104 : a.peinado == 'melena' ? -88 : -74)
        ..quadraticBezierTo(22 + balanceo * 2, -104, 18, -134)
        ..close(),
      pelo,
      vert: true,
    );
  } else if (a.peinado == 'cola' || a.peinado == 'trenza') {
    // Cola de caballo.
    p.camino(
      Path()
        ..moveTo(-8, -130)
        ..quadraticBezierTo(-14 + balanceo * 2, -100, -4 + balanceo * 3, -86)
        ..lineTo(6 + balanceo * 3, -86)
        ..quadraticBezierTo(14 + balanceo * 2, -100, 8, -130)
        ..close(),
      pelo,
      vert: true,
    );
    p.bola(0, -128, 6, 4, 0xe0408a);
  }
  // La correa de las gafas de la exploradora.
  if (a.cabeza == 'gafas') p.caja(-19, -143, 38, 3, a.cabezaCol, rad: 1.5);
  // Lo de la cabeza.
  switch (a.cabeza) {
    case 'aviador':
      // Casco de cuero por detrás: domo con costura, orejeras con luz y la correa de las gafas.
      p.c.drawArc(Rect.fromCenter(center: const Offset(0, -130), width: 46, height: 50), pi * .85, pi * 1.3, true, Paint()..color = p.tono(a.cabezaCol));
      p.c.drawArc(Rect.fromCenter(center: const Offset(0, -130), width: 46, height: 50), pi * 1.55, pi * .5, true, Paint()..color = const Color(0x22000000));
      p.linea(const Offset(0, -155), const Offset(0, -110), 1.6, p.tono(_osc(a.cabezaCol, .5)));
      p.caja(-23, -138, 46, 5, 0x3a2a20, rad: 2);
      for (final s in [-1.0, 1.0]) {
        p.bola(s * 21, -124, 6.5, 8, a.cabezaCol2);
        p.bola(s * 21.5, -124, 3, 4, 0x5ff0ff);
      }
    case 'gorra' || 'tricolor' || 'policia' || 'militar':
      // Gorra por detrás: la copa con sus costuras, el botón y la abertura de la correa.
      p.c.drawArc(Rect.fromCenter(center: const Offset(0, -133), width: 42, height: 42), pi, pi, true, Paint()..color = p.tono(a.cabezaCol));
      p.c.drawArc(Rect.fromCenter(center: const Offset(0, -133), width: 42, height: 42), pi * 1.55, pi * .45, true, Paint()..color = const Color(0x22000000));
      for (final dx in [-9.0, 9.0]) {
        p.linea(Offset(dx * .4, -153), Offset(dx * 1.8, -134), 1.2, p.tono(_osc(a.cabezaCol, .6)));
      }
      p.bola(0, -153, 3, 2.4, a.cabezaCol2);
      p.caja(-21, -136, 42, 4.5, _osc(a.cabezaCol, .75), rad: 2);
      // Las alas de la visera asoman a los lados.
      for (final s in [-1.0, 1.0]) {
        p.poli([Offset(s * 20, -137), Offset(s * 27, -134), Offset(s * 20, -132)], _osc(a.cabezaCol, .7));
      }
    case 'lazo':
      for (final s in [-1.0, 1.0]) {
        p.poli([const Offset(0, -146), Offset(s * 16, -155), Offset(s * 16, -137)], a.cabezaCol);
      }
      p.bola(0, -146, 4.5, 4.5, a.cabezaCol2);
    case 'llanero' || 'kasa' || 'bombero':
      p.caja(-33, -138, 66, 8, a.cabezaCol, rad: 4);
      p.c.drawArc(Rect.fromCenter(center: const Offset(0, -137), width: 40, height: 36), pi, pi, true, Paint()..color = p.tono(a.cabezaCol));
    case 'pelo' || 'cinta':
      p.caja(-19, -140, 38, 7, a.cabezaCol, rad: 3);
    case '':
      break;
    default:
      p.c.drawArc(Rect.fromCenter(center: const Offset(0, -133), width: 44, height: 46), pi, pi, true, Paint()..color = p.tono(a.cabezaCol));
  }
  c.restore();
}

/// Carro que viene de frente (por el carril contrario): 290 de ancho y unos 210 de alto, con los
/// faros prendidos y el chofer.
void dibujarCarroFrente(Pincel p, int color) {
  final c = p.c;
  // Llantas.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 112 - 18, -46, 36, 46, 0x1a1a1e, rad: 8);
  }
  // Carrocería y techo.
  p.poli(const [Offset(-140, -40), Offset(140, -40), Offset(136, -112), Offset(-136, -112)], color, vert: true, a: 1.15, z: .8);
  p.poli(const [Offset(-108, -112), Offset(108, -112), Offset(84, -196), Offset(-84, -196)], color, vert: true, a: 1.25, z: .9);
  // Parabrisas con el chofer y el reflejo.
  final vidrio = Path()..addPolygon(const [Offset(-98, -116), Offset(98, -116), Offset(78, -186), Offset(-78, -186)], true);
  p.camino(vidrio, 0x2a3442, vert: true, a: 1.3, z: .8);
  c.save();
  c.clipPath(vidrio);
  p.bola(-40, -146, 15, 17, 0x6a4a34);
  p.caja(-62, -130, 44, 20, 0x3a5a8a, rad: 6);
  p.linea(const Offset(-60, -132), const Offset(-10, -132), 4, p.tono(0x1a1a1e));
  c.drawPath(Path()..addPolygon(const [Offset(20, -186), Offset(52, -186), Offset(10, -116), Offset(-22, -116)], true), Paint()..color = const Color(0x33ffffff));
  c.restore();
  // Espejos.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 128 - 12, -128, 24, 16, color, rad: 4);
  }
  // Capó, parrilla y faros prendidos.
  p.caja(-136, -86, 272, 6, _osc(color, .8));
  p.caja(-56, -78, 112, 26, 0x1c1c20, rad: 5);
  for (var x = -50.0; x < 52; x += 10) {
    p.linea(Offset(x, -76), Offset(x, -54), 2, p.tono(0x5a5a60));
  }
  for (final s in [-1.0, 1.0]) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s * 98 - 28, -80, 56, 24), const Radius.circular(8)), Paint()..color = const Color(0xfffff8d8));
    p.resplandor(s * 98, -68, 46, const Color(0x99fff4c0));
    p.caja(s * 98 - 22, -52, 44, 8, 0xf29a20, rad: 3);
  }
  // Parachoques y placa.
  p.caja(-144, -44, 288, 16, 0x2a2a30, vert: true, rad: 5);
  p.caja(-30, -44, 60, 16, 0xf4f2e8, rad: 2);
}

// ---------------------------------------------------------------- Autobuses

/// Autobús por detrás: 290 de ancho y 340 de alto. El rojo es como los de la ciudad.
void dibujarBusAtras(Pincel p, {required bool blanco}) {
  final cuerpo = blanco ? 0xf4f4f0 : 0x7c2226;
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 108 - 18, -50, 36, 50, 0x1a1a1e, rad: 8);
  }
  p.caja(-145, -340, 290, 300, cuerpo, vert: true, a: 1.2, z: .75, rad: 16);
  // Vidrio de atrás.
  p.caja(-130, -320, 260, 110, 0x1c222c, vert: true, rad: 10);
  p.c.drawPath(Path()..addPolygon(const [Offset(-110, -320), Offset(-60, -320), Offset(-100, -210), Offset(-130, -210)], true), Paint()..color = const Color(0x22ffffff));
  if (blanco) {
    // Franjas azul y verde, y la ruta.
    p.caja(-145, -190, 290, 16, 0x2a5ab0, vert: true);
    p.caja(-145, -172, 290, 9, 0x3aa04a, vert: true);
    p.letrero('RUTA CARÚPANO', 0, -140, 13, 0x2a3a6a);
  } else {
    p.caja(-145, -200, 290, 30, 0x1c1c22, vert: true);
    for (final (i, k) in const [0xf0c020, 0x2850a8, 0xd02c34].indexed) {
      p.poli([Offset(-120 + i * 8.0, -150), Offset(-114 + i * 8.0, -150), Offset(-100 + i * 8.0, -120), Offset(-106 + i * 8.0, -120)], k);
    }
    p.letrero('9947', 60, -140, 16, 0xffffff);
  }
  // Luces y parachoques.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 118 - 12, -110, 24, 34, 0xc0201a, rad: 4);
    p.caja(s * 118 - 12, -74, 24, 12, 0xf29a20, rad: 3);
  }
  p.caja(-150, -56, 300, 18, 0x2a2a30, vert: true, rad: 4);
  p.caja(-30, -100, 60, 22, 0xf4f2e8, rad: 3);
}

// ---------------------------------------------------------------- Animales

/// Zamuro de frente, con las alas abiertas: 260 de ancho. [ala] de -1 a 1 es el aleteo.
void dibujarZamuroFrente(Pincel p, {double ala = 0, bool pica = false, bool muerto = false}) {
  const pluma = 0x2c2c34;
  for (final s in [-1.0, 1.0]) {
    final punta = Offset(s * 128, -40 - ala * 40 + (pica ? 30 : 0)), codo = Offset(s * 60, -50 - ala * 22);
    p.c.drawPath(
      Path()
        ..moveTo(s * 14, -46)
        ..quadraticBezierTo(codo.dx, codo.dy - 12, punta.dx, punta.dy)
        ..lineTo(punta.dx - s * 12, punta.dy + 22)
        ..lineTo(punta.dx - s * 28, punta.dy + 16)
        ..lineTo(punta.dx - s * 40, punta.dy + 28)
        ..quadraticBezierTo(codo.dx, codo.dy + 30, s * 12, -24)
        ..close(),
      Paint()..shader = Gradient.linear(Offset.zero, punta, [p.tono(pluma, 1.3), p.tono(pluma), p.tono(0xc8c8cc)], const [0, .75, 1]),
    );
  }
  p.bola(0, -36, 22, 26, 0x34343e);
  for (final s in [-1.0, 1.0]) {
    p.linea(Offset(s * 7, -12), Offset(s * 9, 4), 3, p.tono(0xb0a898));
  }
  // Cabeza pelada con el pico hacia el frente.
  p.bola(0, -66, 13, 12, 0x6c6870);
  p.poli(const [Offset(-5, -62), Offset(5, -62), Offset(0, -48)], 0xe8d8a8);
  if (muerto) {
    for (final s in [-1.0, 1.0]) {
      p.linea(Offset(s * 9 - 3, -73), Offset(s * 9 + 3, -67), 2, const Color(0xfffff0c0));
      p.linea(Offset(s * 9 + 3, -73), Offset(s * 9 - 3, -67), 2, const Color(0xfffff0c0));
    }
  } else {
    for (final s in [-1.0, 1.0]) {
      p.c.drawCircle(Offset(s * 6, -69), 3.4, Paint()..color = Color(pica ? 0xffff5030 : 0xffffd840));
      p.c.drawCircle(Offset(s * 6, -69), 1.5, Paint()..color = const Color(0xff100c08));
    }
  }
}

/// Serpiente cruzando la calle, vista desde atrás y un poco arriba: 220 de ancho.
void dibujarSerpienteCruza(Pincel p, {required double t}) {
  final o = <Offset>[];
  for (var i = 0; i <= 24; i++) {
    final u = i / 24;
    o.add(Offset(-100 + u * 200, -10 - sin(u * 3 * pi + t * 9) * 10 * (.4 + u)));
  }
  final cuerpo = Path()..moveTo(o.first.dx, o.first.dy);
  for (final q in o.skip(1)) {
    cuerpo.lineTo(q.dx, q.dy);
  }
  p.c.drawPath(
    cuerpo,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = p.tono(0x3a7a2a),
  );
  for (var i = 1; i < 24; i += 2) {
    p.c.drawCircle(o[i], 3.5, Paint()..color = p.tono(0xf0d030));
  }
  final cab = o.last;
  p.bola(cab.dx + 6, cab.dy, 13, 9, 0x3a7a2a);
  p.c.drawCircle(cab + const Offset(10, -4), 2.4, Paint()..color = const Color(0xffffe040));
  p.linea(cab + const Offset(18, 0), cab + Offset(30, sin(t * 20) * 3), 2, const Color(0xffd02030));
}

/// Roca grande del derrumbe: radio 150, con el centro en (0, -150).
void dibujarRocaGrande(Pincel p, double giro) {
  p.c.save();
  p.c.translate(0, -150);
  p.c.rotate(giro);
  final o = <Offset>[];
  for (var i = 0; i < 12; i++) {
    final a = i * 2 * pi / 12;
    o.add(Offset(cos(a), sin(a)) * 150 * (1 + .09 * sin(i * 2.3)));
  }
  p.c.drawPath(Path()..addPolygon(o, true), Paint()..shader = Gradient.radial(const Offset(-50, -60), 230, [p.tono(0xb8a68c), p.tono(0x8a7a64), p.tono(0x4a4034)], const [0, .5, 1]));
  for (var i = 0; i < 7; i++) {
    final a = i * 1.7, r = 40.0 + i * 13;
    p.linea(Offset(cos(a) * r * .3, sin(a) * r * .3), Offset(cos(a + .4) * r, sin(a + .4) * r), 3, const Color(0x88302820));
  }
  for (var i = 0; i < 4; i++) {
    final a = i * 1.6 + .5;
    p.bola(cos(a) * 80, sin(a) * 80, 18, 12, 0xa8967c);
  }
  p.c.restore();
}

/// Variantes del dibujo del hueco (cada hueco de la calle usa una).
const variantesHueco = 4;

/// Hueco del asfalto visto desde atrás y arriba: 200 × 200, centrado en (0, -100); el hueco en sí
/// mide unos 140 de ancho y lo demás es el borde roto y las grietas. Se aplasta al pintarlo. El borde es irregular (el asfalto se partió a pedazos); se ve la pared del fondo,
/// iluminada, con la capa de asfalto y debajo la base de tierra y piedra; el fondo es oscuro, a
/// veces con agua; alrededor quedan grietas y gravilla suelta. [variante]: 0 a [variantesHueco]-1.
void dibujarHueco(Pincel p, {int variante = 0}) {
  final c = p.c;
  final r = Random(97 + variante * 31);
  double azar(double a, double b) => a + r.nextDouble() * (b - a);
  // El contorno: varias ondas mezcladas y saltos bruscos, nunca un círculo.
  const n = 30;
  final f1 = azar(0, 6.3), f2 = azar(0, 6.3), f3 = azar(0, 6.3);
  final a1 = azar(.10, .20), a2 = azar(.08, .16), a3 = azar(.04, .09);
  final ancho = azar(.95, 1.08), alto = azar(.82, 1.0);
  final o = <Offset>[];
  for (var i = 0; i < n; i++) {
    final a = i * 2 * pi / n + azar(-.06, .06);
    var k = 1 + a1 * sin(2 * a + f1) + a2 * sin(3 * a + f2) + a3 * sin(5 * a + f3) + azar(-.07, .07);
    // De vez en cuando un pedazo de asfalto que se desprendió hacia afuera.
    if (r.nextDouble() < .14) k += azar(.08, .16);
    k = k.clamp(.68, 1.25);
    o.add(Offset(cos(a) * 66 * k * ancho, -100 + sin(a) * 66 * k * alto));
  }
  Offset hacia(Offset q, double f, double baja) => Offset(q.dx * f, -100 + (q.dy + 100) * f + baja);
  Path forma(List<Offset> l) => Path()..addPolygon(l, true);

  // Borde roto alrededor: el asfalto agrietado y empolvado, más claro.
  final roto = [for (final q in o) hacia(q, 1.12 + azar(-.03, .05), 0)];
  c.drawPath(forma(roto), Paint()..color = p.tono(0x7a7670));
  // Pedacitos sueltos del borde.
  for (var i = 0; i < 9; i++) {
    final q = o[r.nextInt(n)], d = hacia(q, azar(1.05, 1.22), 0);
    final s = azar(4, 9);
    p.poli([d + Offset(-s, -s * .5), d + Offset(s * .8, -s * .7), d + Offset(s, s * .4), d + Offset(-s * .6, s * .6)], 0x6a6560, vert: true, a: 1.25, z: .7);
  }

  // El hueco: primero la pared del fondo (se ve, iluminada) y después el piso, corrido hacia abajo.
  final boca = forma(o);
  c.drawPath(
    boca,
    Paint()
      ..shader = Gradient.linear(const Offset(0, -190), const Offset(0, -60), [
        p.tono(0x2a2826), // La capa de asfalto, arriba.
        p.tono(0x6e5a44), // La base de tierra y piedra.
        p.tono(0x4a3c2e),
        p.tono(0x1e1a16),
      ], const [0, .22, .5, 1]),
  );
  c.save();
  c.clipPath(boca);
  // La línea donde termina el asfalto y empieza la base, siguiendo el borde de arriba.
  final capa = Path();
  for (var i = 0; i < n; i++) {
    final q = hacia(o[i], .97, 14);
    i == 0 ? capa.moveTo(q.dx, q.dy) : capa.lineTo(q.dx, q.dy);
  }
  capa.close();
  c.drawPath(
    capa,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = p.tono(0x8a7a64).withValues(alpha: .55),
  );
  // Piedritas de la base en la pared.
  for (var i = 0; i < 10; i++) {
    final q = hacia(o[r.nextInt(n)], azar(.78, .92), azar(6, 18));
    if (q.dy > -100) continue;
    p.bola(q.dx, q.dy, azar(3, 6), azar(2, 4), 0x9a8a74);
  }
  // El piso: más chico, corrido hacia la cámara (la pared de adelante lo tapa) y muy oscuro.
  final piso = [for (final q in o) hacia(q, .74, 22)];
  c.drawPath(forma(piso), Paint()..shader = Gradient.radial(const Offset(-10, -70), 80, [p.tono(0x2e2822), p.tono(0x15120f)]));
  // Agua empozada en algunos.
  if (variante.isEven) {
    final charco = [for (final q in piso) hacia(Offset(q.dx * .7 + 8, q.dy), .9, 6)];
    c.drawPath(forma(charco), Paint()..color = const Color(0x7a3e5a74));
    p.linea(Offset(charco[n ~/ 2].dx * .5, charco[n ~/ 2].dy - 8), Offset(charco[n ~/ 2].dx * .5 + 22, charco[n ~/ 2].dy - 9), 2, const Color(0x55c8dcf0));
  }
  // Escombro en el fondo.
  for (var i = 0; i < 7; i++) {
    final q = hacia(piso[r.nextInt(n)], azar(.2, .8), 0);
    p.bola(q.dx, q.dy, azar(4, 8), azar(3, 5), 0x5a5048);
  }
  // Sombra que echa el borde de adelante sobre el piso.
  c.drawPath(
    boca,
    Paint()
      ..shader = Gradient.linear(const Offset(0, -40), const Offset(0, -10), [const Color(0x00000000), const Color(0x99000000)]),
  );
  c.restore();

  // El filo de adelante, de canto, le da la luz: una línea clara por el borde de abajo.
  final filo = Path();
  var abierto = false;
  for (var i = 0; i <= n; i++) {
    final q = o[i % n];
    if (q.dy < -100 + 20) {
      abierto = false;
      continue;
    }
    abierto ? filo.lineTo(q.dx, q.dy) : filo.moveTo(q.dx, q.dy);
    abierto = true;
  }
  c.drawPath(
    filo,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round
      ..color = p.tono(0xa8a49c),
  );

  // Grietas que salen del hueco hacia afuera, quebradas.
  final grieta = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..strokeCap = StrokeCap.round
    ..color = p.tono(0x2e2c2a);
  for (var g = 0; g < 4 + variante % 3; g++) {
    final q = o[r.nextInt(n)], dir = q - const Offset(0, -100), u = dir / max(1, dir.distance);
    var pt = hacia(q, 1.1, 0);
    final camino = Path()..moveTo(pt.dx, pt.dy);
    for (var s = 0; s < 3; s++) {
      final giro = azar(-.7, .7), l = azar(6, 13);
      pt += Offset(u.dx * cos(giro) - u.dy * sin(giro), u.dx * sin(giro) + u.dy * cos(giro)) * l;
      if (pt.dx.abs() > 103 || pt.dy < -203 || pt.dy > 3) break;
      camino.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(camino, grieta);
  }
}

// ---------------------------------------------------------------- Cosas de la calle

/// Poste de luz de concreto con su travesaño y un transformador: 120 × 720.
void dibujarPosteCalle(Pincel p) {
  p.caja(-9, -720, 18, 720, 0xb8b4ac, a: 1.3, z: .7);
  p.caja(-60, -680, 120, 10, 0x6a6660, vert: true);
  for (final x in [-52.0, -20.0, 20.0, 52.0]) {
    p.caja(x - 3, -694, 6, 14, 0xe8e8e0);
  }
  p.caja(10, -600, 26, 46, 0x8a9096, rad: 5);
  p.caja(-36, -560, 24, 40, 0x8a9096, rad: 5);
  // Rollos de cable, como en las fotos.
  for (var k = 0; k < 3; k++) {
    p.c.drawOval(
      Rect.fromCenter(center: Offset(-16, -470.0 + k * 12), width: 40, height: 18),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0xff1a1a1e),
    );
  }
}

/// Farol del malecón: 140 × 640.
void dibujarFarol(Pincel p) {
  p.caja(-7, -620, 14, 620, 0xe8ecf0, a: 1.3, z: .7);
  p.linea(const Offset(0, -610), const Offset(50, -630), 5, p.tono(0xe8ecf0));
  p.caja(34, -640, 46, 16, 0x5a6066, rad: 5);
  p.c.drawOval(const Rect.fromLTWH(38, -626, 38, 8), Paint()..color = const Color(0xfffff4c0));
}

/// Árbol frondoso (mango o samán): 600 × 700.
void dibujarArbolCalle(Pincel p) {
  p.rama(const Offset(0, 0), const Offset(-10, -300), 22, 16, 0x6a4a2a);
  p.rama(const Offset(-10, -260), const Offset(-120, -380), 12, 7, 0x6a4a2a);
  p.rama(const Offset(-8, -280), const Offset(120, -400), 12, 7, 0x6a4a2a);
  p.copa(0, -470, 290, 210, 0x3f7a33, 700);
}

void dibujarMata(Pincel p) => p.arbusto(0, 0, 90);

/// Puesto de buhonero: toldo de playa y cajas de frutas. 300 × 330.
void dibujarToldo(Pincel p, int color) {
  p.linea(const Offset(0, 0), const Offset(0, -300), 5, p.tono(0xd8d8d0));
  final toldo = Path()
    ..moveTo(-150, -230)
    ..quadraticBezierTo(0, -330, 150, -230)
    ..close();
  p.camino(toldo, color, vert: true, a: 1.3, z: .8);
  for (var k = -2; k <= 2; k++) {
    p.linea(Offset(0, -300), Offset(k * 70.0, -232), 2, const Color(0x55ffffff));
  }
  for (var k = 0; k < 3; k++) {
    final x = -110 + k * 75.0;
    p.caja(x, -60, 66, 60, 0xb08a54, vert: true);
    for (var j = 0; j < 6; j++) {
      p.bola(x + 10 + (j % 3) * 22, -64 - (j ~/ 3) * 12, 11, 10, [0xf0a020, 0xe8c030, 0x8ac040][k]);
    }
  }
}

/// Carro estacionado, visto por detrás: 260 × 190.
void dibujarCarroAtras(Pincel p, int color) {
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 100 - 16, -40, 32, 40, 0x1a1a1e, rad: 7);
  }
  p.caja(-130, -130, 260, 96, color, vert: true, a: 1.25, z: .7, rad: 18);
  p.caja(-100, -190, 200, 70, color, vert: true, a: 1.3, z: .8, rad: 20);
  p.caja(-86, -180, 172, 50, 0x1c222c, vert: true, rad: 10);
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 104 - 16, -112, 32, 20, 0xc0201a, rad: 4);
  }
  p.caja(-26, -80, 52, 18, 0xf4f2e8, rad: 3);
  p.caja(-134, -46, 268, 14, 0x2a2a30, rad: 5);
}

/// Cuánto se estira hacia arriba el dibujo del deportivo (así no se ve aplastado).
const altoDeportivo = 1.35;

/// El deportivo que corre contra el jugador, visto desde atrás: ancho, amarillo con dos franjas
/// negras, alerón, cuatro calaveras redondas y doble escape. Caja: (-160, -150·[altoDeportivo]) a
/// (160, 5). [freno] enciende las calaveras.
void dibujarDeportivoAtras(Pincel p, {bool freno = false}) {
  const color = 0xf2b818;
  final c = p.c;
  c.save();
  c.scale(1, altoDeportivo);
  // Llantas anchas.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 118 - 22, -40, 44, 40, 0x141418, a: 1.5, z: .6, rad: 8);
  }
  // Difusor negro y los dos escapes.
  p.caja(-136, -40, 272, 20, 0x1c1c22, vert: true, rad: 6);
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 34 - 13, -34, 26, 14, 0x9a9ca4, rad: 7);
    c.drawOval(Rect.fromCenter(center: Offset(s * 34, -27), width: 18, height: 8), Paint()..color = const Color(0xff101012));
  }
  // La carrocería, baja y redondeada.
  p.caja(-150, -100, 300, 66, color, vert: true, a: 1.2, z: .72, rad: 22);
  // La cabina, pequeña, con el vidrio oscuro.
  p.poli(const [Offset(-92, -100), Offset(92, -100), Offset(70, -146), Offset(-70, -146)], color, vert: true, a: 1.3, z: .9);
  p.poli(const [Offset(-78, -104), Offset(78, -104), Offset(60, -140), Offset(-60, -140)], 0x161a22, vert: true, a: 1.2, z: .8);
  // Franjas de carreras por el centro.
  for (final s in [-1.0, 1.0]) {
    p.poli([Offset(s * 10, -34), Offset(s * 30, -34), Offset(s * 24, -146), Offset(s * 8, -146)], 0x1a1a1e);
  }
  // Calaveras redondas, dos de cada lado.
  for (final s in [-1.0, 1.0]) {
    for (final dx in [96.0, 126.0]) {
      final centro = Offset(s * dx, -76);
      c.drawCircle(centro, 13, Paint()..color = p.tono(0x2a2a30));
      c.drawCircle(centro, 10, Paint()..color = freno ? const Color(0xffff2a1c) : p.tono(0xb0141a));
    }
    if (freno) p.resplandor(s * 111, -76, 50, const Color(0x88ff2010));
  }
  // La placa.
  p.caja(-30, -62, 60, 20, 0xf4f4ee, rad: 3);
  p.letrero('RAYO-1', 0, -53, 11, 0x1a1a2a);
  // El alerón: dos patas y el ala.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 100 - 5, -122, 10, 24, 0x1a1a1e);
  }
  p.caja(-150, -132, 300, 14, 0x1a1a1e, vert: true, a: 1.4, z: .8, rad: 4);
  p.linea(const Offset(-146, -131), const Offset(146, -131), 2, p.tono(0x6a6a72));
  c.restore();
}

/// Gente en la acera: 60 × 175.
void dibujarPersona(Pincel p, int camisa, int pantalon, {bool mujer = false}) {
  const piel = 0xc8946a;
  for (final s in [-1.0, 1.0]) {
    miembro(p, Offset(s * 8, -80), Offset(s * 9, -6), 8, 7, mujer ? piel : pantalon);
    p.bola(s * 9, -4, 8, 5, 0x2a2a2e);
  }
  if (mujer) p.poli(const [Offset(-16, -100), Offset(16, -100), Offset(22, -62), Offset(-22, -62)], pantalon, vert: true);
  p.camino(
    Path()
      ..moveTo(-18, -146)
      ..quadraticBezierTo(0, -152, 18, -146)
      ..lineTo(15, -86)
      ..lineTo(-15, -86)
      ..close(),
    camisa,
    vert: true,
  );
  for (final s in [-1.0, 1.0]) {
    miembro(p, Offset(s * 17, -142), Offset(s * 21, -96), 6, 5, piel);
  }
  p.bola(0, -162, 14, 15, piel);
  p.bola(0, -168, 14, 11, 0x2a1e18);
}

/// Señal de curva peligrosa (flechas negras sobre amarillo): 160 × 260. [der] = curva a la derecha.
void dibujarChevron(Pincel p, bool der) {
  p.caja(-6, -150, 12, 150, 0x8a9096);
  p.caja(-80, -260, 160, 120, 0xf2c41e, rad: 6);
  final s = der ? 1.0 : -1.0;
  for (final dx in [-36.0, 14.0]) {
    p.poli([Offset(s * (dx - 14), -250), Offset(s * (dx + 4), -250), Offset(s * (dx + 30), -200), Offset(s * (dx + 4), -150), Offset(s * (dx - 14), -150), Offset(s * (dx + 12), -200)], 0x1a1a1e);
  }
}

/// Cono de tránsito: 60 × 90.
void dibujarCono(Pincel p) {
  p.caja(-30, -8, 60, 8, 0x1a1a1e, rad: 2);
  p.poli(const [Offset(-22, -8), Offset(22, -8), Offset(5, -90), Offset(-5, -90)], 0xff6a10, vert: true);
  p.poli(const [Offset(-15, -40), Offset(15, -40), Offset(11, -58), Offset(-11, -58)], 0xf8f8f8);
}

/// Aviso de obra: rombo naranja con el trabajador y el texto. 200 × 300.
void dibujarAvisoAsfalto(Pincel p) {
  p.caja(-6, -150, 12, 150, 0x8a9096);
  p.poli(const [Offset(0, -300), Offset(80, -220), Offset(0, -140), Offset(-80, -220)], 0xff8a10);
  p.c.drawPath(
    Path()..addPolygon(const [Offset(0, -292), Offset(72, -220), Offset(0, -148), Offset(-72, -220)], true),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = const Color(0xff1a1a1e),
  );
  // El trabajador con la pala.
  p.c.drawCircle(const Offset(-6, -250), 8, Paint()..color = const Color(0xff1a1a1e));
  p.linea(const Offset(-6, -242), const Offset(-2, -214), 7, const Color(0xff1a1a1e));
  p.linea(const Offset(-2, -214), const Offset(-14, -190), 5, const Color(0xff1a1a1e));
  p.linea(const Offset(-2, -214), const Offset(8, -190), 5, const Color(0xff1a1a1e));
  p.linea(const Offset(-6, -234), const Offset(22, -216), 4, const Color(0xff1a1a1e));
  p.poli(const [Offset(20, -220), Offset(34, -200), Offset(26, -196)], 0x1a1a1e);
  p.c.drawOval(const Rect.fromLTWH(14, -196, 34, 10), Paint()..color = const Color(0xff1a1a1e));
}

/// Pancarta que cruza la calle en cada zona de asfaltado: [ancho] entre poste y poste, 420 de alto.
void dibujarPancarta(Pincel p, double ancho) {
  for (final s in [-1.0, 1.0]) {
    p.caja(s * ancho / 2 - 8, -420, 16, 420, 0x8a9096, a: 1.3, z: .7);
  }
  final b = Rect.fromLTWH(-ancho / 2 + 10, -410, ancho - 20, 110);
  p.caja(b.left, b.top, b.width, b.height, 0xf2c41e, vert: true, rad: 6);
  final c = p.c;
  c.save();
  c.clipRect(Rect.fromLTWH(b.left, b.bottom - 16, b.width, 16));
  for (var x = b.left; x < b.right; x += 30) {
    c.drawPath(Path()..addPolygon([Offset(x, b.bottom), Offset(x + 15, b.bottom), Offset(x + 31, b.bottom - 16), Offset(x + 16, b.bottom - 16)], true), Paint()..color = const Color(0xff1a1a1e));
  }
  c.restore();
  p.letrero('ZONA DE ASFALTADO', 0, b.top + 34, 44, 0x1a1a1e);
  p.letrero('FRENE AQUÍ', 0, b.top + 72, 26, 0xc82a1e);
}

/// Arco de bienvenida de El Pilar: [ancho] de pilar a pilar, 900 de alto.
void dibujarArcoPilar(Pincel p, double ancho) {
  for (final s in [-1.0, 1.0]) {
    p.caja(s * ancho / 2 - 50, -760, 100, 760, 0xf4ecd8, a: 1.2, z: .75);
    p.caja(s * ancho / 2 - 60, -790, 120, 40, 0xc87a3a, vert: true);
    p.caja(s * ancho / 2 - 60, -40, 120, 40, 0xc87a3a, vert: true);
  }
  final arco = Path()
    ..moveTo(-ancho / 2, -700)
    ..quadraticBezierTo(0, -900, ancho / 2, -700)
    ..lineTo(ancho / 2, -620)
    ..quadraticBezierTo(0, -790, -ancho / 2, -620)
    ..close();
  p.camino(arco, 0xf4ecd8, vert: true);
  p.caja(-ancho * .36, -760, ancho * .72, 96, 0x2a6ab0, rad: 8);
  p.letrero('¡CALLES NUEVAS!', 0, -738, 34, 0xffffff);
  p.letrero('BUEN VIAJE', 0, -692, 48, 0xffe060);
}

/// La concha acústica del malecón de Carúpano: 1400 × 560.
void dibujarConcha(Pincel p) {
  final c = p.c;
  final domo = Path()
    ..moveTo(-620, 0)
    ..cubicTo(-600, -520, 600, -520, 620, 0)
    ..close();
  c.drawPath(domo, Paint()..shader = Gradient.linear(const Offset(-600, -400), const Offset(600, 0), [p.tono(0xffffff, 1.1), p.tono(0xd8dce4), p.tono(0x9aa4b4)], const [0, .5, 1]));
  // El arco de celosía del frente.
  final m = Path()
    ..moveTo(-680, 0)
    ..cubicTo(-660, -600, 660, -600, 680, 0);
  final paso = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 16
    ..color = p.tono(0xf4f6f8);
  c.drawPath(m, paso);
  final m2 = Path()
    ..moveTo(-620, 0)
    ..cubicTo(-600, -520, 600, -520, 620, 0);
  c.drawPath(m2, paso..strokeWidth = 10);
  for (final me in m.computeMetrics()) {
    for (var d = 0.0; d < me.length; d += 40) {
      final a = me.getTangentForOffset(d)!.position, b = me.getTangentForOffset(min(me.length, d + 40))!.position;
      p.linea(a, Offset.lerp(a, b, .5)! + const Offset(0, 50), 3, p.tono(0xe8eaee));
    }
  }
  // Escenario oscuro debajo.
  p.caja(-420, -120, 840, 120, 0x4a5466, vert: true);
  p.caja(-460, -20, 920, 20, 0xe8e4dc);
}

void dibujarPalmaCalle(Pincel p) => p.palma(0, 520, .9);

// ---------------------------------------------------------------- Esquinas, plazas y malecón

/// Semáforo en la esquina: poste gris con el brazo hacia la calle y las tres luces.
void dibujarSemaforo(Pincel p) {
  p.caja(-7, -460, 14, 460, 0x6a6e74, a: 1.3, z: .6, rad: 4);
  p.caja(-7, -440, 110, 10, 0x6a6e74, vert: true, rad: 3);
  p.caja(70, -440, 40, 104, 0x2a2a30, vert: true, rad: 6);
  for (final (k, col) in const [0xe82a20, 0xf2b81e, 0x2ac850].indexed) {
    final on = k == 2;
    p.c.drawCircle(Offset(90, -420 + k * 32.0), 12, Paint()..color = on ? Color(0xff000000 | col) : p.tono(col, .35));
    if (on) p.resplandor(90, -420 + k * 32.0, 26, const Color(0x6650ff80));
  }
  p.caja(-18, -6, 36, 8, 0x4a4e54, rad: 2);
}

/// Farol alto de dos brazos, como los del malecón.
void dibujarFarolDoble(Pincel p) {
  p.caja(-9, -720, 18, 720, 0xb8bcc2, a: 1.3, z: .6, rad: 5);
  p.caja(-16, -60, 32, 60, 0x8a8e96, vert: true, rad: 4);
  for (final s in [-1.0, 1.0]) {
    p.c.drawPath(
      Path()
        ..moveTo(0, -700)
        ..quadraticBezierTo(s * 70, -760, s * 130, -730),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = p.tono(0xb8bcc2),
    );
    p.caja(s * 130 - 22, -736, 44, 14, 0x4a4e54, rad: 5);
    p.caja(s * 130 - 16, -724, 32, 6, 0xfff4d0, rad: 3);
  }
}

/// Farol colonial negro de las plazas.
void dibujarFaroColonial(Pincel p) {
  p.caja(-14, -26, 28, 26, 0x2a2a30, vert: true, rad: 3);
  p.caja(-6, -300, 12, 280, 0x2a2a30, a: 1.3, z: .6, rad: 3);
  p.poli(const [Offset(-26, -300), Offset(26, -300), Offset(18, -350), Offset(-18, -350)], 0xfff0c0, vert: true, a: 1.2, z: .9);
  for (final x in [-22.0, 0.0, 22.0]) {
    p.linea(Offset(x, -300), Offset(x * .7, -350), 2.4, p.tono(0x2a2a30));
  }
  p.poli(const [Offset(-30, -350), Offset(30, -350), Offset(0, -362)], 0x2a2a30);
}

/// Banco de hierro y madera de las plazas.
void dibujarBancoPlaza(Pincel p) {
  for (final x in [-70.0, 70.0]) {
    p.caja(x - 5, -40, 10, 40, 0x2a2a30, rad: 2);
  }
  p.caja(-84, -44, 168, 12, 0x8a5a32, vert: true, rad: 3);
  for (final y in [-66.0, -56.0]) {
    p.caja(-84, y, 168, 7, 0x9a6a3a, vert: true, rad: 2);
  }
}

/// Banco de mosaico del malecón: pirámide baja forrada de cerámica de colores.
void dibujarBancoMosaico(Pincel p, int v) {
  const bases = [0x6aa8d8, 0xe8c878, 0x8ac8b0];
  final c = p.c;
  final cara = Path()..addPolygon(const [Offset(-130, 0), Offset(130, 0), Offset(70, -120), Offset(-70, -120)], true);
  p.camino(cara, bases[v], vert: true, a: 1.1, z: .8);
  c.save();
  c.clipPath(cara);
  final r = Random(v + 3);
  for (var i = 0; i < 70; i++) {
    final x = -130 + r.nextDouble() * 260, y = -r.nextDouble() * 120;
    const cols = [0x2a5ab0, 0xf2f2ea, 0xd84a3a, 0xf2c030, 0x3a9a5a, 0x1a3a7a];
    c.drawRect(Rect.fromLTWH(x, y, 10 + r.nextDouble() * 14, 8 + r.nextDouble() * 10), Paint()..color = p.tono(cols[r.nextInt(cols.length)]).withValues(alpha: .8));
  }
  // Las juntas blancas entre las piezas.
  for (var y = -110.0; y < 0; y += 18) {
    p.linea(Offset(-140, y), Offset(140, y), 1.2, const Color(0x66ffffff));
  }
  c.restore();
  p.poli(const [Offset(-70, -120), Offset(70, -120), Offset(60, -128), Offset(-60, -128)], 0xf4f0e8);
  c.drawPath(
    cara,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = p.tono(0x5a5a60),
  );
}

/// La estatua del general José Francisco Bermúdez como está en su plaza: la figura de mármol
/// blanco, de pie con la espada, sobre un pedestal alto de granito negro; abajo la base de piedra
/// con su relieve de bronce y la pancarta con el retrato, todo en medio de una fuente redonda (seca)
/// de brocal bajo con sus postecitos. 860 × 900.
void dibujarEstatuaBermudez(Pincel p) {
  final c = p.c;
  // La fuente: el brocal de atrás y el fondo.
  final pileta = Rect.fromCenter(center: const Offset(0, -46), width: 820, height: 150);
  c.drawOval(pileta, Paint()..color = p.tono(0xa6a29a));
  c.drawOval(pileta.deflate(20), Paint()..shader = Gradient.linear(pileta.topCenter, pileta.bottomCenter, [p.tono(0x6e6c68), p.tono(0x8a8780)]));
  // Base oscura escalonada, con la pancarta de colores y el retrato.
  p.caja(-150, -70, 300, 40, 0x3a3a3e, vert: true, a: 1.2, z: .7);
  p.caja(-120, -200, 240, 134, 0x2a2a2e, vert: true, a: 1.15, z: .7);
  p.caja(-96, -190, 192, 112, 0x2a4aa8, rad: 3);
  for (final (k, col) in const [0xf2c41e, 0x2a4aa8, 0xd82a26].indexed) {
    p.caja(-96, -190 + k * 37.0, 60, 37, col);
  }
  p.caja(-30, -186, 120, 104, 0xd85a2a, rad: 2);
  p.bola(30, -146, 24, 30, 0xc8905a);
  p.bola(30, -168, 26, 14, 0x2a1e18);
  p.caja(6, -118, 48, 34, 0x1a2a4a, rad: 4);
  p.letrero('BERMÚDEZ', 0, -88, 13, 0xffffff);
  // El bloque de piedra con el relieve de bronce.
  p.caja(-104, -278, 208, 80, 0xb8a88c, vert: true, a: 1.2, z: .75);
  p.caja(-110, -284, 220, 12, 0xc8baa0, vert: true);
  p.caja(-50, -266, 100, 56, 0x9a7430, vert: true, a: 1.3, z: .65, rad: 4);
  for (var k = 0; k < 4; k++) {
    p.bola(-30 + k * 20.0, -240, 7, 12, 0xb8924a);
  }
  // El pedestal alto de granito negro, brillante.
  p.caja(-62, -610, 124, 330, 0x1c1c20, a: 1.6, z: .55);
  c.drawRect(const Rect.fromLTWH(-44, -604, 10, 318), Paint()..color = const Color(0x22ffffff));
  p.caja(-74, -634, 148, 26, 0x2a2a2e, vert: true, a: 1.4, z: .7);
  p.caja(-70, -296, 140, 16, 0x2a2a2e, vert: true);
  // El general en mármol blanco: levita larga, una mano en el pecho y la espada hacia un lado.
  const marmol = 0xeeece4;
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 13 - 10, -728, 20, 96, marmol, a: 1.15, z: .7, rad: 6);
    p.bola(s * 14, -636, 13, 6, 0xd8d6ce);
  }
  p.poli(const [Offset(-34, -812), Offset(34, -812), Offset(46, -700), Offset(-46, -700)], marmol, vert: true, a: 1.15, z: .78);
  p.caja(-30, -818, 60, 16, 0xf6f4ee, rad: 5);
  p.linea(const Offset(-28, -800), const Offset(-12, -768), 11, p.tono(0xdcdad2));
  p.linea(const Offset(30, -804), const Offset(64, -756), 11, p.tono(0xe6e4dc));
  p.linea(const Offset(64, -756), const Offset(150, -700), 4.5, p.tono(0xd0d0cc));
  p.bola(0, -842, 20, 22, marmol);
  p.bola(-4, -856, 18, 10, 0xdedcd4);
  // El brocal de adelante (tapa la parte de abajo) con sus postecitos.
  final frente = Path()
    ..addArc(pileta, 0, pi)
    ..arcTo(pileta.inflate(1).translate(0, 26), pi, -pi, false)
    ..close();
  p.camino(frente, 0xb4b0a8, vert: true, a: 1.15, z: .8);
  for (var k = 0; k <= 8; k++) {
    final a = pi * (.06 + k * .11), x = cos(a) * 410, y = -46 + sin(a) * 75;
    p.caja(x - 9, y - 30, 18, 30, 0xc4c0b8, vert: true, a: 1.2, z: .7, rad: 2);
  }
}

/// Árbol de la plaza con su banco redondo de concreto alrededor (granito gris con pintas). [amarillo]
/// es un araguaney florecido. 640 × 760.
void dibujarArbolBanco(Pincel p, {bool amarillo = false}) {
  final c = p.c;
  p.rama(const Offset(0, -60), const Offset(-8, -360), 22, 15, 0x6a5038);
  p.rama(const Offset(-8, -300), const Offset(-130, -430), 11, 6, 0x6a5038);
  p.rama(const Offset(-6, -320), const Offset(140, -450), 11, 6, 0x6a5038);
  if (amarillo) {
    p.copa(0, -520, 300, 200, 0x6a8a2a, 300);
    final r = Random(7);
    for (var i = 0; i < 260; i++) {
      final a = r.nextDouble() * 2 * pi, d = sqrt(r.nextDouble());
      c.drawCircle(Offset(cos(a) * 280 * d, -520 + sin(a) * 180 * d), 5 + r.nextDouble() * 6, Paint()..color = p.tono(r.nextBool() ? 0xf2c818 : 0xe8b010));
    }
  } else {
    p.copa(0, -520, 300, 210, 0x3f7a33, 650);
  }
  // El banco: el asiento redondo visto un poco desde arriba, su cara de adelante y sus patas.
  final asiento = Rect.fromCenter(center: const Offset(0, -78), width: 380, height: 74);
  for (final x in [-150.0, -50.0, 50.0, 150.0]) {
    p.caja(x - 14, -60, 28, 60, 0x8a8880, vert: true);
  }
  final cara = Path()
    ..addArc(asiento, 0, pi)
    ..arcTo(asiento.translate(0, 26), pi, -pi, false)
    ..close();
  p.camino(cara, 0x9a9890, vert: true, a: 1.1, z: .75);
  c.drawOval(asiento, Paint()..color = p.tono(0xb8b6ae));
  c.drawOval(asiento.deflate(26), Paint()..color = p.tono(0x6a6458));
  final r = Random(3);
  for (var i = 0; i < 90; i++) {
    final a = r.nextDouble() * 2 * pi;
    c.drawCircle(Offset(cos(a) * (165 + r.nextDouble() * 14), -78 + sin(a) * 32), 1.6, Paint()..color = const Color(0x553a3a40));
  }
  // El tronco sale del medio.
  p.caja(-20, -120, 40, 46, 0x6a5038, a: 1.3, z: .6);
}

/// El pórtico de la plaza Bermúdez: el dintel azul, rojo y verde con marco blanco sobre columnas
/// grises de base morada, y al lado la pérgola de techitos azules. 1500 × 520.
void dibujarPorticoBermudez(Pincel p) {
  void columna(double x, double alto, double ancho) {
    p.caja(x - ancho / 2, -alto, ancho, alto, 0x8a9098, a: 1.25, z: .65);
    p.caja(x - ancho / 2 - 6, -46, ancho + 12, 46, 0x6a48b0, vert: true, a: 1.2, z: .7, rad: 4);
    p.caja(x - ancho / 2 - 6, -alto - 12, ancho + 12, 14, 0xa8b0b8, vert: true);
  }

  // La pérgola, a la izquierda, más baja.
  for (final x in [-700.0, -560.0, -420.0]) {
    columna(x, 300, 26);
  }
  for (final x in [-630.0, -490.0]) {
    p.camino(p.arco(x - 82, -380, 164, 70), 0x5aa8e0, vert: true, a: 1.2, z: .8);
    p.caja(x - 86, -318, 172, 10, 0x3a88c8, vert: true);
  }
  // El pórtico grande.
  for (final x in [-300.0, 300.0]) {
    columna(x, 440, 40);
  }
  p.caja(-360, -500, 720, 66, 0xf4f4f0, vert: true, a: 1.1, z: .8, rad: 4);
  for (final (k, col) in const [0x2a5ad0, 0xd8302a, 0x2aa060].indexed) {
    p.caja(-350 + k * 233.3, -492, 233.3, 50, col, vert: true, a: 1.2, z: .8);
  }
}

/// Jardinera de la plaza: cajón pintado de amarillo con franja gris y sus matas. 180 × 150.
void dibujarJardinera(Pincel p) {
  p.caja(-86, -60, 172, 60, 0xe8c030, vert: true, a: 1.15, z: .75, rad: 3);
  p.caja(-86, -34, 172, 12, 0x8a9098);
  p.caja(-90, -64, 180, 8, 0x9aa0a6, rad: 2);
  p.arbusto(-36, -60, 44);
  p.arbusto(34, -60, 40, flores: true);
}

/// La catedral Santa Rosa de Lima: fachada blanca con su portón, rosetón y las dos torres.
void dibujarCatedralSantaRosa(Pincel p) {
  // Como la de Carúpano: paredes amarillo pálido con molduras blancas, cúpulas verdes (la
  // grande sobre su tambor de ventanitas), el campanario alto con reloj a la izquierda, rosetones,
  // la nave baja con techo de tejas y la cerca de pilares y rejas negras.
  const muro = 0xf0dc9a, moldura = 0xfaf6ea, verde = 0x3f8a5c, teja = 0xb8583a, vidrio = 0x2a3248;

  void pilastras(double x0, double x1, double y0, double y1, int n) {
    for (var k = 0; k <= n; k++) {
      final x = x0 + (x1 - x0) * k / n;
      p.caja(x - 9, y0, 18, y1 - y0, moldura, a: 1.1, z: .8);
    }
  }

  void roseton(double x, double y, double r) {
    p.c.drawCircle(Offset(x, y), r + 8, Paint()..color = p.tono(moldura));
    p.c.drawCircle(Offset(x, y), r, Paint()..color = p.tono(0x4a5a7a));
    for (var k = 0; k < 8; k++) {
      final a = k * pi / 4;
      p.linea(Offset(x, y), Offset(x + cos(a) * r, y + sin(a) * r), r * .09, p.tono(moldura));
    }
    p.c.drawCircle(Offset(x, y), r * .3, Paint()..color = p.tono(moldura));
  }

  /// Linterna: torrecita con ventanitas, su cupulita verde y la cruz.
  void linterna(double x, double y, double w, double h) {
    p.caja(x - w / 2, y - h, w, h, muro, vert: true, a: 1.15, z: .85);
    pilastras(x - w / 2 + 6, x + w / 2 - 6, y - h, y, 2);
    for (final d in [-w / 4, w / 4]) {
      p.ventana(x + d - w * .09, y - h * .78, w * .18, h * .5, ar: true, marco: false, vid: vidrio);
    }
    p.cornisa(x - w / 2 - 8, y - h - 10, w + 16, moldura, 10);
    p.cupula(x, y - h - 10, w * .5, w * .55, verde);
    p.cruz(x, y - h - 10 - w * .55, w * .45);
  }

  // La gran cúpula del centro, detrás de todo: tambor con columnitas y ventanas.
  p.caja(-200, -860, 400, 190, muro, vert: true, a: 1.15, z: .8);
  for (var k = 0; k < 7; k++) {
    final x = -170.0 + k * 56;
    p.ventana(x, -830, 30, 70, ar: true, marco: false, vid: vidrio);
    p.caja(x + 38, -850, 10, 170, moldura);
  }
  p.cornisa(-215, -878, 430, moldura, 16);
  p.cupula(0, -878, 215, 230, verde);
  linterna(0, -1100, 64, 70);

  // El crucero de la derecha, con su cúpula más baja.
  p.caja(250, -650, 200, 650, muro, vert: true, a: 1.05, z: .8);
  p.caja(275, -760, 150, 110, muro, vert: true, a: 1.15, z: .85);
  for (var k = 0; k < 3; k++) {
    p.ventana(292.0 + k * 44, -740, 24, 56, ar: true, marco: false, vid: vidrio);
  }
  p.cornisa(265, -772, 170, moldura, 12);
  p.cupula(350, -772, 98, 120, verde);
  linterna(350, -880, 40, 48);
  pilastras(250, 450, -640, -300, 2);
  p.cornisa(244, -660, 212, moldura, 14);
  for (final x in [290.0, 390.0]) {
    p.ventana(x - 22, -600, 44, 110, ar: true, col: moldura, vid: vidrio);
  }
  roseton(350, -420, 52);

  // La nave: fachada con frontón y balaustrada.
  p.caja(-450, -660, 700, 660, muro, vert: true, a: 1.1, z: .8);
  p.desgaste(const Rect.fromLTWH(-450, -660, 700, 660), f: .35);
  pilastras(-440, 240, -650, -300, 4);
  p.cornisa(-460, -676, 720, moldura, 16);
  // Balaustrada sobre la cornisa.
  p.caja(-450, -716, 700, 10, moldura, vert: true);
  for (var x = -440.0; x < 240; x += 22) {
    p.caja(x, -706, 10, 30, moldura, a: 1.2, z: .8);
  }
  // Frontón con su rosetón y la cruz.
  p.poli(const [Offset(-260, -716), Offset(140, -716), Offset(-60, -840)], muro, vert: true);
  p.c.drawPath(
    Path()..addPolygon(const [Offset(-275, -716), Offset(155, -716), Offset(-60, -848)], true),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..color = p.tono(moldura),
  );
  p.cruz(-60, -848, 54);
  roseton(-60, -560, 66);
  for (final x in [-330.0, 150.0]) {
    p.ventana(x - 24, -620, 48, 120, ar: true, col: moldura, vid: vidrio);
  }
  // Torrecita sobre la esquina del frontón.
  linterna(-330, -716, 76, 90);

  // La nave baja de adelante, con techo de tejas, ventanas de arco y su portón.
  p.caja(-450, -300, 900, 300, muro, vert: true, a: 1.12, z: .82);
  p.desgaste(const Rect.fromLTWH(-450, -300, 900, 300), f: .4);
  p.poli(const [Offset(-470, -300), Offset(470, -300), Offset(440, -350), Offset(-440, -350)], teja, vert: true, a: 1.2, z: .8);
  for (var x = -430.0; x < 440; x += 26) {
    p.linea(Offset(x, -348), Offset(x - 6, -302), 2.5, p.tono(teja, .65));
  }
  p.cornisa(-460, -302, 920, moldura, 10);
  for (var k = 0; k < 6; k++) {
    final x = -380.0 + k * 140;
    if (k == 2) continue;
    p.ventana(x, -250, 56, 130, ar: true, col: moldura, vid: vidrio);
    roseton(x + 28, -282, 0); // sin vidrio: solo el botón de la clave
  }
  final porton = p.arco(-140, -260, 150, 260);
  p.camino(porton, moldura, vert: true);
  p.camino(p.arco(-126, -246, 122, 246), 0x6a3a20, vert: true, a: 1.15, z: .7);
  p.linea(const Offset(-65, -190), const Offset(-65, 0), 3, p.tono(0x3a2010));

  // El campanario alto de la izquierda, por pisos, con el reloj y su cúpula verde.
  const tx = -560.0, tw = 190.0;
  p.caja(tx - tw / 2, -900, tw, 900, muro, vert: true, a: 1.15, z: .8);
  p.desgaste(const Rect.fromLTWH(tx - tw / 2, -900, tw, 900), f: .4);
  for (final y in [-300.0, -560.0, -760.0, -900.0]) {
    p.cornisa(tx - tw / 2 - 12, y - 14, tw + 24, moldura, 14);
  }
  pilastras(tx - tw / 2 + 4, tx + tw / 2 - 4, -890, 0, 1);
  p.ventana(tx - 22, -250, 44, 110, ar: true, col: moldura, vid: vidrio);
  p.ventana(tx - 26, -500, 52, 130, ar: true, col: moldura, vid: vidrio);
  // El reloj.
  p.c.drawCircle(const Offset(tx, -655), 54, Paint()..color = p.tono(moldura, .9));
  p.c.drawCircle(const Offset(tx, -655), 44, Paint()..color = p.tono(0xfffdf4));
  for (var k = 0; k < 12; k++) {
    final a = k * pi / 6;
    p.linea(Offset(tx + cos(a) * 36, -655 + sin(a) * 36), Offset(tx + cos(a) * 42, -655 + sin(a) * 42), 3, p.tono(0x2a2a30));
  }
  p.linea(const Offset(tx, -655), const Offset(tx, -690), 5, p.tono(0x2a2a30));
  p.linea(const Offset(tx, -655), const Offset(tx + 24, -648), 5, p.tono(0x2a2a30));
  // El campanario abierto, con su campana.
  p.caja(tx - 75, -900, 150, 120, muro, vert: true, a: 1.15, z: .9);
  for (final d in [-34.0, 34.0]) {
    p.camino(p.arco(tx + d - 24, -890, 48, 100), 0x1c1a22, vert: true);
  }
  p.bola(tx, -830, 20, 18, 0xc89a3a);
  // Remate: torrecita octogonal, cupulita verde y cruz.
  p.caja(tx - 62, -1000, 124, 86, muro, vert: true, a: 1.2, z: .85);
  for (final d in [-30.0, 0.0, 30.0]) {
    p.camino(p.arco(tx + d - 10, -985, 20, 52), 0x1c1a22, vert: true);
  }
  p.cornisa(tx - 72, -1010, 144, moldura, 10);
  p.cupula(tx, -1010, 70, 92, verde);
  p.cruz(tx, -1102, 60);

  // La cerca de adelante: muro bajo, pilares con remate y rejas negras.
  final reja = p.tono(0x1c1c22);
  for (var x = -690.0; x < 690; x += 6) {
    if ((x + 690) % 18 < 6) p.linea(Offset(x, -128), Offset(x, -46), 3, reja);
  }
  p.linea(const Offset(-690, -120), const Offset(690, -120), 4, reja);
  p.linea(const Offset(-690, -70), const Offset(690, -70), 3, reja);
  p.caja(-700, -48, 1400, 48, muro, vert: true, a: 1.05, z: .75);
  p.caja(-704, -52, 1408, 8, moldura, vert: true);
  for (var x = -690.0; x <= 690; x += 172.5) {
    p.caja(x - 22, -170, 44, 170, 0xd8a878, vert: true, a: 1.1, z: .75);
    p.caja(x - 28, -182, 56, 14, moldura, vert: true);
  }
  // Matas y una palmerita detrás de la cerca.
  for (final x in [-380.0, 120.0, 520.0]) {
    p.arbusto(x, -60, 70, flores: x < 0);
  }
}

/// Placa con el nombre de la plaza, sobre dos postes.
void dibujarPlacaPlaza(Pincel p, String nombre) {
  for (final x in [-120.0, 120.0]) {
    p.caja(x - 7, -230, 14, 230, 0x2a2a30, rad: 3);
  }
  p.caja(-150, -250, 300, 70, 0x1c5a3a, vert: true, a: 1.2, z: .8, rad: 8);
  p.caja(-142, -242, 284, 54, 0x2a7a4a, vert: true, rad: 5);
  p.letrero(nombre, 0, -215, 22, 0xffffff);
}

/// Zamuro posado, de lado y mirando a la derecha (unos 150 de alto). [pose]: 0 parado, 1
/// picoteando el suelo, 2 con las alas abiertas al sol (de frente), como se les ve en los techos.
void dibujarZamuroPosado(Pincel p, int pose) {
  const pluma = 0x26262e, piel = 0x4a4a52, pico = 0xd8d0b8, pata = 0xb8b4ac;
  final c = p.c;
  // Patas.
  for (final x in [-8.0, 8.0]) {
    p.linea(Offset(x, -34), Offset(x + 2, 0), 5, p.tono(pata));
    p.linea(Offset(x - 6, 0), Offset(x + 12, 0), 4, p.tono(pata));
  }
  if (pose == 2) {
    // Alas abiertas, de frente: grandes, con las puntas de las plumas claras.
    for (final s in [-1.0, 1.0]) {
      final ala = Path()
        ..moveTo(s * 14, -110)
        ..quadraticBezierTo(s * 60, -150, s * 96, -120)
        ..lineTo(s * 92, -96)
        ..lineTo(s * 100, -84)
        ..lineTo(s * 88, -70)
        ..lineTo(s * 92, -56)
        ..quadraticBezierTo(s * 50, -62, s * 16, -50)
        ..close();
      p.camino(ala, pluma, vert: true, a: 1.5, z: .8);
      for (var k = 0; k < 4; k++) {
        p.linea(Offset(s * (58 + k * 9), -106 + k * 13), Offset(s * (88 + k * 3), -104 + k * 13), 3, p.tono(0x8a8a90));
      }
    }
    p.bola(0, -72, 26, 42, pluma);
    p.linea(const Offset(0, -110), const Offset(0, -124), 12, p.tono(piel));
    p.bola(0, -132, 13, 12, piel);
    p.poli(const [Offset(-5, -128), Offset(5, -128), Offset(0, -112)], pico);
    c.drawCircle(const Offset(-5, -135), 2.4, Paint()..color = const Color(0xff101014));
    c.drawCircle(const Offset(5, -135), 2.4, Paint()..color = const Color(0xff101014));
    return;
  }
  final agacha = pose == 1;
  // Cola.
  p.poli([const Offset(-20, -36), Offset(agacha ? -52 : -42, agacha ? -40 : -12), const Offset(-24, -18)], pluma);
  // Cuerpo y el ala doblada con su mancha clara.
  c.save();
  c.translate(0, -62);
  c.rotate(agacha ? .55 : -.25);
  p.bola(0, 0, 30, 44, pluma);
  p.bola(-8, 4, 24, 36, 0x1c1c24);
  p.bola(-20, 28, 8, 10, 0x8a8a90);
  c.restore();
  // Cuello, cabeza pelada y arrugada, y el pico ganchudo.
  final cabeza = agacha ? const Offset(38, -22) : const Offset(16, -118);
  final cuello = agacha ? const Offset(22, -52) : const Offset(8, -96);
  p.linea(cuello, cabeza, 12, p.tono(piel));
  p.bola(cabeza.dx, cabeza.dy, 13, 11, piel);
  for (final d in [-5.0, 2.0]) {
    p.linea(Offset(cabeza.dx + d - 3, cabeza.dy - 6), Offset(cabeza.dx + d + 3, cabeza.dy + 4), 1.5, p.tono(piel, .6));
  }
  final f = agacha ? 1.0 : 0.0;
  p.poli([
    Offset(cabeza.dx + 10, cabeza.dy - 5 + f * 4),
    Offset(cabeza.dx + 24, cabeza.dy + 1 + f * 10),
    Offset(cabeza.dx + 20, cabeza.dy + 8 + f * 10),
    Offset(cabeza.dx + 10, cabeza.dy + 4),
  ], pico);
  c.drawCircle(Offset(cabeza.dx + 3, cabeza.dy - 3), 2.6, Paint()..color = const Color(0xff101014));
}
