/// Mundo 9 (Carúpano): el Chevrolet Malibú del 83 que maneja el jugador, visto desde atrás y un
/// poco desde arriba, con el chofer adentro (el poder sale por delante del carro) y la mascota corriendo a su lado (también de espaldas).
/// Todo se dibuja con las ruedas (o las patas) en (0, 0) y hacia arriba negativo.
library;

import 'dart:math';
import 'dart:ui';

import 'arte_atuendo.dart';
import 'arte_base.dart';
import 'arte_camion.dart' show dibujarDeEspaldas;
import 'arte_personajes.dart';

/// Rojo, como el del jugador.
const rojoMalibu = 0xb3161c;

/// Verde: el del rival en línea, para diferenciarlos.
const verdeMalibu = 0x1f8a3a;

/// Caja del dibujo del carro (con el brazo afuera cuando ataca).
const cajaMalibu = Rect.fromLTWH(-200, -250, 400, 255);

/// El vidrio de atrás: por ahí se ve al chofer.
const _vidrio = [Offset(-112, -131), Offset(112, -131), Offset(94, -181), Offset(-94, -181)];

/// Dónde se ve la cabeza del chofer dentro del vidrio (el puesto de la izquierda).
const xChofer = -46.0;

/// El Malibú por detrás. [freno] enciende las calaveras; [rueda] (0 a 1) mueve el dibujo de las
/// llantas; [chofer] dibuja a quien maneja (se recorta dentro del vidrio de atrás).
/// [carroceria]: el color del carro (el del rival en línea va verde).
void dibujarMalibu(Pincel p, {bool freno = false, double rueda = 0, void Function(Canvas)? chofer, int carroceria = rojoMalibu}) {
  final c = p.c;
  // ---- Llantas (debajo de todo), con el dibujo moviéndose.
  for (final s in [-1.0, 1.0]) {
    final x = s * 136 - 21;
    p.caja(x, -44, 42, 44, 0x16161a, a: 1.6, z: .6, rad: 9);
    for (var j = 0; j < 5; j++) {
      final y = -40 + ((j * 9 + rueda * 45) % 45);
      p.linea(Offset(x + 4, y), Offset(x + 38, y), 2, const Color(0x55000000));
    }
    // El borde de la cara blanca asoma por afuera.
    p.linea(Offset(x + (s < 0 ? 3 : 39), -36), Offset(x + (s < 0 ? 3 : 39), -8), 3, p.tono(0xe8e6e0));
  }
  // Faldón oscuro bajo el parachoques y el tubo de escape.
  p.caja(-150, -38, 300, 16, 0x262a32, vert: true);
  p.caja(-122, -30, 22, 10, 0x4a4c52, rad: 5);
  c.drawOval(const Rect.fromLTWH(-119, -28, 14, 6), Paint()..color = const Color(0xff141416));
  // ---- La carrocería de atrás: la plancha con las calaveras.
  p.caja(-168, -104, 336, 50, carroceria, vert: true, a: 1.1, z: .72, rad: 5);
  // Las calaveras rojas, largas, con su marco cromado y la luz de retroceso del lado de adentro.
  for (final s in [-1.0, 1.0]) {
    final afuera = s * 163, adentro = s * 44;
    final marco = Rect.fromLTRB(min(afuera, adentro), -99, max(afuera, adentro), -63);
    c.drawRRect(RRect.fromRectAndRadius(marco, const Radius.circular(3)), Paint()..color = p.tono(0xd8dce2));
    final roja = Rect.fromLTRB(min(afuera, s * 68), -96, max(afuera, s * 68), -66);
    final rojo = freno ? const Color(0xffff2a1c) : p.tono(0xa8141a);
    c.drawRect(roja, Paint()..color = rojo);
    // Las rayas del plástico.
    for (var y = -92.0; y < -66; y += 6) {
      p.linea(Offset(roja.left + 2, y), Offset(roja.right - 2, y), 1.2, freno ? const Color(0x66ffb0a0) : const Color(0x55400000));
    }
    final blanca = Rect.fromLTRB(min(s * 68, adentro) + 2, -96, max(s * 68, adentro) - 2, -66);
    c.drawRect(blanca, Paint()..color = p.tono(0xe8ecf0));
    p.linea(Offset(blanca.left, -81), Offset(blanca.right, -81), 1.4, p.tono(0xa0a8b0));
    if (freno) p.resplandor(s * 115, -81, 70, const Color(0x88ff2010));
  }
  // La placa entre las calaveras.
  p.caja(-38, -98, 76, 34, 0x3a4250, vert: true, rad: 3);
  p.caja(-34, -95, 68, 28, 0xf4f4ee, rad: 3);
  p.letrero('VENEZUELA', 0, -91, 6, 0x2a4a9a);
  p.letrero('BAC-913', 0, -79, 13, 0x1a1a2a);
  // ---- El parachoques cromado, ancho, con su goma negra.
  final barra = RRect.fromRectAndRadius(const Rect.fromLTWH(-172, -60, 344, 26), const Radius.circular(7));
  c.drawRRect(
    barra,
    Paint()
      ..shader = Gradient.linear(const Offset(0, -60), const Offset(0, -34), [
        p.tono(0xffffff),
        p.tono(0xc8ccd4),
        p.tono(0x7a808a),
        p.tono(0xe0e4ea),
        p.tono(0x8a9098),
      ], const [0, .3, .55, .75, 1]),
  );
  p.caja(-168, -50, 336, 5, 0x1e1e22, rad: 2);
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 62 - 8, -60, 16, 26, 0x26262a, vert: true, rad: 4);
  }
  // ---- La tapa de la maleta, vista desde arriba (le da la luz).
  p.poli(const [Offset(-168, -104), Offset(168, -104), Offset(152, -130), Offset(-152, -130)], carroceria, vert: true, a: 1.28, z: 1.02);
  p.linea(const Offset(-166, -104), const Offset(166, -104), 2.4, p.tono(0xe4e8ee));
  // Las letras de atrás: "Malibu Classic" a la izquierda y CHEVROLET a la derecha, y el corbatín.
  p.letrero('Malibu Classic', -112, -112, 8, 0xdde2ea);
  p.letrero('CHEVROLET', 116, -112, 8, 0xdde2ea);
  p.poli(const [Offset(-8, -116), Offset(8, -116), Offset(6, -112), Offset(-6, -112)], 0xd8b23a);
  // ---- Los parales de atrás (los lados del vidrio) y el techo.
  for (final s in [-1.0, 1.0]) {
    p.poli([Offset(s * 152, -130), Offset(s * 112, -131), Offset(s * 94, -181), Offset(s * 120, -184)], carroceria, vert: true, a: 1.05, z: .85);
  }
  p.poli(const [Offset(-120, -184), Offset(120, -184), Offset(108, -203), Offset(-108, -203)], carroceria, vert: true, a: 1.35, z: 1.1);
  // Los espejos, adelante, asoman a los lados.
  for (final s in [-1.0, 1.0]) {
    p.caja(s * 170 - 12, -150, 24, 16, 0x2a2e36, vert: true, rad: 4);
    p.linea(Offset(s * 158, -142), Offset(s * 150, -140), 3, p.tono(0x2a2e36));
  }
  // ---- El vidrio de atrás, con el chofer adentro.
  final vidrio = Path()..addPolygon(_vidrio, true);
  c.drawPath(vidrio, Paint()..shader = Gradient.linear(const Offset(0, -181), const Offset(0, -131), [p.tono(0x3a4656), p.tono(0x1a2028)]));
  c.save();
  c.clipPath(vidrio);
  // Los cabezales de los asientos de adelante (el del chofer queda tapado por su cabeza).
  for (final x in [xChofer, 46.0]) {
    p.caja(x - 17, -160, 34, 24, 0x3a3a40, vert: true, rad: 8);
    p.caja(x - 3, -138, 6, 10, 0x2a2a2e);
  }
  // El espaldar del asiento de atrás, abajo.
  p.caja(-120, -142, 240, 14, 0x4a4a52, vert: true, rad: 6);
  chofer?.call(c);
  // Reflejo del cielo.
  c.drawPath(Path()..addPolygon(const [Offset(-70, -181), Offset(-30, -181), Offset(-60, -131), Offset(-100, -131)], true), Paint()..color = const Color(0x2affffff));
  c.drawPath(Path()..addPolygon(const [Offset(20, -181), Offset(36, -181), Offset(6, -131), Offset(-10, -131)], true), Paint()..color = const Color(0x18ffffff));
  c.restore();
  // Marco cromado del vidrio.
  c.drawPath(
    vidrio,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = p.tono(0xd0d6de),
  );
}

/// El chofer visto por el vidrio de atrás: de él solo se ven los hombros y la cabeza (con lo que
/// lleve puesto). [agacha] (0 a 1) lo encoge cuando le cae algo encima.
void dibujarChofer(Canvas c, Atuendo a, {double agacha = 0}) {
  c.save();
  c.translate(xChofer, -50 + agacha * 14);
  c.scale(.8);
  dibujarDeEspaldas(Pincel(c, 1), a);
  c.restore();
}

/// El brazo del chofer afuera de la ventana, levantado para lanzar el poder ([ataca] de 0 a 1).
void dibujarBrazoVentana(Pincel p, Atuendo a, {double ataca = 1, Color? brillo}) {
  const piel = 0xf2c8a0;
  final manga = a.mangaLarga ? a.tela : piel;
  const hombro = Offset(-160, -150);
  final codo = Offset.lerp(const Offset(-178, -150), const Offset(-186, -186), ataca)!;
  final mano = Offset.lerp(const Offset(-186, -142), const Offset(-178, -232), ataca)!;
  miembro(p, hombro, codo, 8, 7, a.tela);
  miembro(p, codo, mano, 7, 6.5, manga);
  p.bola(mano.dx, mano.dy, 7, 7, piel);
  if (brillo != null && ataca > .3) {
    p.resplandor(mano.dx, mano.dy - 6, 38 * ataca, brillo);
    p.c.drawCircle(Offset(mano.dx, mano.dy - 8), 8 * ataca, Paint()..color = const Color(0xffffffff));
  }
}

// ---------------------------------------------------------------- La mascota corriendo

/// Tsunami corriendo de espaldas: las patas de atrás se turnan, el cuerpo rebota, las orejas
/// caídas (una negra y otra gris) se sacuden, la capa tricolor ondea y la cola va feliz.
/// [paso] avanza con lo que corre (1 = una zancada); [accion] lo hace brillar al protegerte.
void dibujarTsunamiCorre(Pincel p, {double paso = 0, double accion = 0}) {
  final c = p.c;
  const blanco = 0xf8f6f0, gris = 0xcac6be, negro = 0x2a2a30;
  final a = paso * 2 * pi, rebote = sin(a * 2).abs() * 6, cola = sin(a * 2) * 10;
  // Patas: la de atrás que apoya va estirada; la otra, doblada en el aire.
  for (final (s, fase) in [(-1.0, 0.0), (1.0, pi)]) {
    final u = sin(a + fase);
    final alto = max(0.0, u) * 16;
    miembro(p, Offset(s * 14, -34 - rebote), Offset(s * 15, -8 - alto), 9, 7, gris);
    p.bola(s * 15, -5 - alto, 8, 5, 0xe8e2d8);
    // Las de adelante asoman por debajo del pecho, al revés.
    final v = max(0.0, -u) * 10;
    miembro(p, Offset(s * 8, -36 - rebote), Offset(s * 8, -12 - v), 6, 5, blanco);
  }
  c.save();
  c.translate(0, -rebote);
  // Cola alta.
  c.drawPath(
    Path()
      ..moveTo(4, -40)
      ..quadraticBezierTo(18 + cola * .5, -52, 14 + cola, -74),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = p.tono(blanco),
  );
  p.bola(14 + cola, -76, 7, 8, blanco);
  // Cuerpo, la mancha negra y el chaleco rojo con el arnés.
  p.bola(0, -42, 24, 20, blanco);
  p.bola(-10, -36, 8, 6, negro);
  final chaleco = RRect.fromRectAndRadius(const Rect.fromLTWH(-21, -60, 42, 24), const Radius.circular(10));
  c.drawRRect(chaleco, Paint()..shader = Gradient.linear(const Offset(0, -60), const Offset(0, -36), [p.tono(0xf03a2a), p.tono(0xb81e16)]));
  for (final x in [-15.0, 10.0]) {
    p.caja(x, -60, 5, 24, 0xeef2f4);
  }
  // Capa al viento: amarillo, azul con estrellas y rojo.
  final v = sin(a * 2) * 4;
  for (final (k, col) in const [0xffd21e, 0x1c4aa8, 0xd8241e].indexed) {
    final y0 = -64 + k * 7.0;
    p.poli([Offset(-12 - k * 2.0, y0), Offset(12 + k * 2.0, y0), Offset(15 + k * 2.0 + v, y0 + 7), Offset(-15 - k * 2.0 + v, y0 + 7)], col);
  }
  for (var k = 0; k < 7; k++) {
    c.drawCircle(Offset(-9 + k * 3.0 + v * .5, -53 - sin(k / 6 * pi) * 2), 1, Paint()..color = const Color(0xffffffff));
  }
  // Cabeza por detrás, con las orejas que rebotan.
  final oreja = sin(a * 2) * 4;
  p.bola(0, -78, 16, 15, blanco);
  p.poli([const Offset(-10, -88), const Offset(-23, -84), Offset(-26, -62 + oreja), Offset(-15, -64 + oreja)], negro, vert: true);
  p.poli([const Offset(10, -88), const Offset(23, -84), Offset(26, -62 - oreja), Offset(15, -64 - oreja)], gris, vert: true);
  p.caja(-12, -66, 24, 5, 0x2a6ad8, rad: 2);
  if (accion > 0) p.resplandor(0, -76, 40 * accion, const Color(0x99ffe050));
  c.restore();
}

/// Michu corriendo de espaldas: rayas, orejas en punta, su morralito y la cola parada.
void dibujarMichuCorre(Pincel p, {double paso = 0, double accion = 0}) {
  final c = p.c;
  const pelo = 0xb0906e, raya = 0x5c4636;
  final a = paso * 2 * pi, rebote = sin(a * 2).abs() * 5, cola = sin(a * 2) * 8;
  for (final (s, fase) in [(-1.0, 0.0), (1.0, pi)]) {
    final u = sin(a + fase), alto = max(0.0, u) * 12;
    miembro(p, Offset(s * 10, -24 - rebote), Offset(s * 11, -6 - alto), 7, 5.5, 0xa8896c);
    p.bola(s * 11, -4 - alto, 6, 4, 0xa8896c);
  }
  c.save();
  c.translate(0, -rebote);
  c.drawPath(
    Path()
      ..moveTo(4, -26)
      ..quadraticBezierTo(16 + cola, -34, 14 + cola, -62)
      ..quadraticBezierTo(12 + cola, -70, 6 + cola, -66),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = p.tono(pelo),
  );
  p.bola(0, -30, 18, 15, pelo);
  for (var y = -40.0; y < -18; y += 6) {
    p.linea(Offset(-13, y), Offset(13, y + 2), 2.4, p.tono(raya));
  }
  p.caja(-10, -46, 20, 18, 0x22a8a0, vert: true, rad: 6);
  p.linea(const Offset(-10, -44), const Offset(-14, -52), 2.4, p.tono(0x168078));
  p.linea(const Offset(10, -44), const Offset(14, -52), 2.4, p.tono(0x168078));
  p.bola(0, -56, 13, 12, pelo);
  for (final s in [-1.0, 1.0]) {
    p.poli([Offset(s * 4, -65), Offset(s * 13, -77), Offset(s * 13, -58)], pelo);
    p.poli([Offset(s * 7, -64), Offset(s * 11, -72), Offset(s * 11, -61)], raya);
  }
  for (var k = 0; k < 3; k++) {
    p.linea(Offset(-6.0 + k * 6, -67), Offset(-6.0 + k * 6, -60), 2, p.tono(raya));
  }
  if (accion > 0) p.resplandor(0, -54, 32 * accion, const Color(0x99c0f0ff));
  c.restore();
}
