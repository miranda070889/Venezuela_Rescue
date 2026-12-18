import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// El Fénix: un ave de fuego adulta, de cuello largo, penacho de llamas, pico de oro, alas en
/// abanico con tres filas de plumas y una cola larga de plumas que ondean. Siempre vuela, mirando
/// a la derecha: la punta de la cola queda en y = 0 y el pecho cerca de (24,-118).
///
/// [aleteo] es la vuelta del ala (0 a 1) y [accion] de 1 a 0 mientras usa su poder (abre el pico
/// y se enciende). El aura y las brasas van en [dibujarAuraFenix], en vivo.

const _brasa = 0x6e0c14, _rojo = 0xd4201a, _naranja = 0xff7a18, _oro = 0xffce3c, _palido = 0xfff2b0;
const _linea = Color(0xff4a0810);

/// Lo que ocupa de lado y de espaldas (para preparar sus imágenes).
const cajaFenix = Rect.fromLTRB(-168, -304, 116, 16), cajaFenixEspalda = Rect.fromLTRB(-172, -268, 172, 18);

/// De dónde salen las bolas de fuego: el centro del cuerpo.
const pechoFenix = Offset(20, -118);

Offset _hacia(double a, double d) => Offset(cos(a) * d, sin(a) * d);

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

int _mezcla(int a, int b, double f) {
  int c(int s) => (((a >> s) & 255) * (1 - f) + ((b >> s) & 255) * f).round();
  return c(16) << 16 | c(8) << 8 | c(0);
}

/// Una pluma que nace en [a] y apunta hacia [ang]: oscura en la raíz y encendida en la punta, con
/// su nervio y sus barbas. [curva]: cuánto se dobla la punta. [sombra]: 0 a 1, la oscurece.
void _pluma(Pincel p, Offset a, double ang, double largo, double ancho, {double curva = 0, double sombra = 0, bool fina = false}) {
  final c = p.c;
  Color k(int v) => p.tono(_mezcla(v, _brasa, sombra));
  c.save();
  c.translate(a.dx, a.dy);
  c.rotate(ang);
  final f = Path()
    ..moveTo(0, -ancho * .24)
    ..cubicTo(largo * .3, -ancho * .6 + curva * .08, largo * .74, -ancho * .52 + curva * .5, largo, curva)
    ..cubicTo(largo * .8, ancho * .3 + curva * .74, largo * .36, ancho * .58 + curva * .16, 0, ancho * .24)
    ..close();
  c.drawPath(f, Paint()..shader = Gradient.linear(Offset.zero, Offset(largo, curva), [k(0x9a1418), k(_rojo), k(_naranja), k(_oro)], const [0, .34, .72, 1]));
  if (!fina) {
    // Medio lado más claro, como si la luz le diera de canto.
    c.save();
    c.clipPath(f);
    final luz = Path()
      ..moveTo(largo * .12, 0)
      ..quadraticBezierTo(largo * .6, curva * .3, largo, curva)
      ..lineTo(largo * .9, -ancho)
      ..lineTo(largo * .2, -ancho)
      ..close();
    c.drawPath(luz, Paint()..shader = Gradient.linear(Offset.zero, Offset(largo, curva), [const Color(0x00ffe080), k(_palido).withValues(alpha: .5 * (1 - sombra))]));
    final barba = _trazo(k(_brasa).withValues(alpha: .28), .7);
    for (var i = 2; i < 8; i++) {
      final u = i / 8, o = Offset(largo * u, curva * u * u);
      c
        ..drawLine(o, o + Offset(largo * .09, -ancho * .42), barba)
        ..drawLine(o, o + Offset(largo * .09, ancho * .42), barba);
    }
    c.restore();
  }
  c.drawPath(f, _trazo(p.tono(_brasa).withValues(alpha: .75), fina ? .7 : 1));
  c.drawPath(
    Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(largo * .5, curva * .16, largo * .9, curva * .82),
    _trazo(k(_palido).withValues(alpha: .65), fina ? .7 : 1.1),
  );
  c.restore();
}

/// Un ala abierta, que nace en (0,0) y se levanta hacia atrás (arriba a la izquierda). Tres filas
/// de plumas: las largas de la punta, las del brazo y las coberteras; y el filo del ala delante.
void _ala(Pincel p, double fase, {bool lejos = false}) {
  final c = p.c, u = .5 + .5 * sin(fase), som = lejos ? .42 : 0.0;
  // Arriba está casi parada; abajo queda tendida hacia atrás. La punta llega tarde: se dobla.
  final a = -3.16 + 1.2 * u, tarde = sin(fase - .9) * .16;
  final codo = _hacia(a + .75, 24), mano = codo + _hacia(a + .22, 34);
  Offset brazo(double f) => f < .5 ? Offset.lerp(Offset.zero, codo, f * 2)! : Offset.lerp(codo, mano, f * 2 - 1)!;

  // Las del brazo, de adentro hacia afuera.
  for (var i = 0; i < 7; i++) {
    final f = i / 6;
    _pluma(p, brazo(f * .86), a - .92 + f * .5 + tarde * .5, 58 + 28 * f, 17, curva: -9, sombra: som + .1);
  }
  // Las largas de la punta: el abanico.
  for (var i = 0; i < 9; i++) {
    final f = i / 8;
    _pluma(p, Offset.lerp(brazo(.84), mano, min(1, f * 1.6))!, a - .4 + f * 1.06 + tarde, 92 + 22 * sin(f * pi * .8 + .3), 16.5 - 3 * f, curva: -15 + 9 * f, sombra: som);
  }
  // Las coberteras, en dos filas que tapan las raíces.
  for (final (fila, largo, ancho, giro) in const [(8, 42.0, 14.0, 0.0), (8, 25.0, 12.0, .12)]) {
    for (var i = 0; i < fila; i++) {
      final f = i / (fila - 1);
      _pluma(p, brazo(f), a - .8 + f * 1.2 + giro + tarde * .4, largo * (.8 + .35 * f), ancho, curva: -3, sombra: som + .16 - .1 * giro, fina: true);
    }
  }
  // El filo: hombro, codo y mano, con plumón.
  final n = mano / mano.distance, lado = Offset(-n.dy, n.dx);
  final filo = Path()
    ..moveTo(-9, 5)
    ..quadraticBezierTo(codo.dx - 3, codo.dy + 10, mano.dx - lado.dx * 3, mano.dy - lado.dy * 3)
    ..quadraticBezierTo(mano.dx + n.dx * 9, mano.dy + n.dy * 9, mano.dx + lado.dx * 5, mano.dy + lado.dy * 5)
    ..quadraticBezierTo(codo.dx + 11, codo.dy - 5, 11, 3)
    ..close();
  Color k(int v) => p.tono(_mezcla(v, _brasa, som));
  c.drawPath(filo, Paint()..shader = Gradient.linear(Offset.zero, mano, [k(_rojo), k(_naranja), k(_oro)], const [0, .6, 1]));
  _plumon(p, filo, filo.getBounds(), 6.5, sombra: som);
  c.drawPath(filo, _trazo(p.tono(_brasa), 1.1));
}

/// Plumón: filas de medias lunas recortadas a [zona], con su filo de luz.
void _plumon(Pincel p, Path zona, Rect r, double tam, {double sombra = 0}) {
  final c = p.c;
  c.save();
  c.clipPath(zona);
  final osc = _trazo(p.tono(_brasa).withValues(alpha: .38), 1), luz = _trazo(p.tono(_mezcla(_palido, _brasa, sombra)).withValues(alpha: .5), .9);
  var fila = 0;
  for (var y = r.top; y < r.bottom + tam; y += tam * .68, fila++) {
    for (var x = r.left + (fila.isOdd ? tam * .5 : 0); x < r.right + tam; x += tam) {
      final a = Rect.fromCenter(center: Offset(x, y), width: tam, height: tam * 1.15);
      c.drawArc(a, .3, pi - .6, false, osc);
      c.drawArc(a.deflate(1), .7, pi - 1.4, false, luz);
    }
  }
  c.restore();
}

/// Una pluma larga de la cola, como una cinta que ondea: nace en [a], pasa por [b] y [d] y acaba en
/// [z]. Con [ojo], la punta lleva su gota encendida.
void _cola(Pincel p, Offset a, Offset b, Offset d, Offset z, double ancho, {double sombra = 0, bool ojo = false}) {
  final c = p.c;
  Offset en(double u) {
    final v = 1 - u;
    return a * (v * v * v) + b * (3 * v * v * u) + d * (3 * v * u * u) + z * (u * u * u);
  }

  const n = 22;
  final izq = <Offset>[], der = <Offset>[], medio = <Offset>[];
  for (var i = 0; i <= n; i++) {
    final u = i / n, o = en(u), q = en(min(1, u + .02)) - en(max(0, u - .02)), l = max(.01, q.distance);
    final w = ancho * (.3 + .7 * sin(pi * pow(u, .75))) * (1 - .55 * u) * (i == n ? 0 : 1);
    final m = Offset(-q.dy, q.dx) / l * w;
    izq.add(o + m);
    der.add(o - m);
    medio.add(o);
  }
  Color k(int v) => p.tono(_mezcla(v, _brasa, sombra));
  final f = Path()..addPolygon([...izq, ...der.reversed], true);
  c.drawPath(f, Paint()..shader = Gradient.linear(a, z, [k(0x9a1418), k(_rojo), k(_naranja), k(_oro)], const [0, .38, .76, 1]));
  // Media cinta en sombra y el nervio claro.
  c.drawPath(Path()..addPolygon([...medio, ...der.reversed], true), Paint()..color = p.tono(_brasa).withValues(alpha: .22));
  c.drawPath(f, _trazo(p.tono(_brasa).withValues(alpha: .7), .9));
  c.drawPath(Path()..addPolygon(medio.sublist(0, n - 1), false), _trazo(k(_palido).withValues(alpha: .7), 1.1));
  // Barbas sueltas, como lenguas de fuego.
  for (var i = 6; i < n - 2; i += 4) {
    final o = i % 8 == 6 ? izq[i] : der[i], q = medio[i + 1] - medio[i];
    _pluma(p, o, q.direction + (i % 8 == 6 ? .42 : -.42), 17, 6, sombra: sombra, fina: true);
  }
  if (!ojo) return;
  final dir = (medio[n] - medio[n - 2]).direction;
  c.save();
  c.translate(z.dx, z.dy);
  c.rotate(dir);
  final gota = Path()
    ..moveTo(-12, 0)
    ..cubicTo(-4, -11, 9, -9, 19, 0)
    ..cubicTo(9, 9, -4, 11, -12, 0)
    ..close();
  c.drawPath(gota, Paint()..shader = Gradient.radial(const Offset(1, 0), 17, [k(_palido), k(_oro), k(_naranja), k(_rojo)], const [0, .3, .65, 1]));
  c.drawPath(gota, _trazo(p.tono(_brasa), 1));
  c.drawOval(Rect.fromCenter(center: const Offset(1, 0), width: 9, height: 6), Paint()..color = p.tono(0xa8101a));
  c.drawOval(Rect.fromCenter(center: const Offset(2, -.6), width: 4, height: 2.6), Paint()..color = p.tono(_palido));
  c.restore();
}

/// Una pata dorada con sus garras, recogida para el vuelo.
void _garra(Pincel p, Offset a, Offset b) {
  final c = p.c;
  c.drawLine(a, b, _trazo(p.tono(0x9a5a10), 5));
  c.drawLine(a, b, _trazo(p.tono(_oro), 3));
  for (final ang in const [-.25, .35, .95, 2.5]) {
    final u = b + _hacia(ang, 9), v = u + _hacia(ang + .9, 4.5);
    c.drawLine(b, u, _trazo(p.tono(0x9a5a10), 4));
    c.drawLine(b, u, _trazo(p.tono(0xf2b030), 2.4));
    c.drawLine(u, v, _trazo(p.tono(0x3a1a10), 2));
  }
}

/// El Fénix de lado, volando hacia la derecha.
void dibujarFenix(Pincel p, {double aleteo = 0, double accion = 0}) {
  final c = p.c, fase = aleteo * 2 * pi;
  c.save();
  // Con cada aletazo sube un poco.
  c.translate(0, sin(fase + .6) * 4);
  Offset o(double x, double y, double k, [double f = 5]) => Offset(x + cos(fase - k) * f * .6, y + sin(fase - k) * f);

  // ---- El ala de allá.
  c.save();
  c.translate(22, -138);
  c.rotate(.42);
  c.scale(.86);
  _ala(p, fase + .2, lejos: true);
  c.restore();

  // ---- La cola: primero las de atrás, más oscuras.
  const raiz = Offset(-12, -92);
  _cola(p, raiz, const Offset(-58, -112), o(-92, -84, 1), o(-122, -108, 2.2, 7), 7, sombra: .3);
  _cola(p, raiz, const Offset(4, -62), o(36, -40, 1.2), o(20, -12, 2.4), 7, sombra: .3);
  _cola(p, raiz, const Offset(-36, -58), o(-40, -20, 1.4), o(-76, -6, 2.6, 6), 8, sombra: .22);
  _cola(p, raiz, const Offset(-54, -92), o(-84, -46, 1.1), o(-124, -64, 2.3, 7), 9, ojo: true);
  _cola(p, raiz, const Offset(-12, -54), o(4, -24, 1.3), o(-26, -8, 2.5), 8, ojo: true);
  _cola(p, raiz, const Offset(-44, -74), o(-64, -26, 1.2), o(-108, -28, 2.4, 7), 9.5, ojo: true);

  // ---- Patas recogidas.
  _garra(p, const Offset(12, -88), const Offset(4, -70));
  _garra(p, const Offset(24, -92), const Offset(20, -72));

  // ---- El cuerpo y el cuello, en una sola S.
  final cuerpo = Path()
    ..moveTo(-24, -86)
    ..cubicTo(-26, -112, -10, -134, 6, -146)
    ..cubicTo(18, -156, 22, -168, 24, -180)
    ..cubicTo(26, -196, 42, -204, 54, -198)
    ..cubicTo(62, -192, 60, -180, 54, -172)
    ..cubicTo(48, -160, 50, -148, 54, -134)
    ..cubicTo(60, -108, 40, -84, 10, -82)
    ..cubicTo(-6, -80, -16, -78, -24, -86)
    ..close();
  c.drawPath(
    cuerpo,
    Paint()..shader = Gradient.radial(const Offset(44, -128), 92, [p.tono(_palido), p.tono(_oro), p.tono(_naranja), p.tono(_rojo), p.tono(0x8e1218)], const [0, .2, .45, .75, 1]),
  );
  _plumon(p, cuerpo, const Rect.fromLTRB(-28, -202, 62, -78), 8);
  // Sombra bajo el ala, para que se despegue del cuerpo.
  c.save();
  c.clipPath(cuerpo);
  c.drawCircle(const Offset(-6, -116), 34, Paint()..shader = Gradient.radial(const Offset(-6, -116), 34, const [Color(0x886e0c14), Color(0x006e0c14)]));
  c.restore();
  c.drawPath(cuerpo, _trazo(_linea, 1.5));
  // Gorguera: plumas que caen del cuello sobre el pecho.
  for (final (x, y, a, l) in const [(20.0, -162.0, 2.2, 21.0), (27.0, -160.0, 1.95, 22.0), (34.0, -159.0, 1.7, 23.0), (41.0, -160.0, 1.45, 22.0), (47.0, -163.0, 1.2, 18.0)]) {
    _pluma(p, Offset(x, y), a, l, 10, fina: true);
  }
  // Plumas que cubren la raíz de la cola.
  for (final (a, l) in const [(3.5, 30.0), (3.15, 34.0), (2.8, 36.0), (2.4, 34.0), (2.0, 28.0)]) {
    _pluma(p, const Offset(-6, -94), a, l, 12, sombra: .08, fina: true);
  }

  _cabeza(p, accion, fase);

  // ---- El ala de aquí, sobre el cuerpo.
  c.save();
  c.translate(4, -130);
  _ala(p, fase);
  c.restore();
  c.restore();
}

void _cabeza(Pincel p, double accion, double fase) {
  final c = p.c, abre = accion.clamp(0.0, 1.0);
  c.save();
  c.translate(46, -188);
  c.rotate(-.04 - abre * .16);
  // El penacho: lenguas de fuego hacia atrás, que se mueven con el vuelo.
  for (final (k, (a, l, w)) in const [(3.0, 34.0, 9.0), (-2.95, 44.0, 10.0), (-2.6, 52.0, 10.0), (-2.25, 50.0, 10.0), (-1.9, 38.0, 9.0), (-1.55, 24.0, 8.0)].indexed) {
    _pluma(p, _hacia(a, 8), a + sin(fase - k * .8) * .07, l * (1 + abre * .18), w, curva: 8);
  }
  final cara = Path()
    ..moveTo(-14, 8)
    ..cubicTo(-18, -8, -6, -17, 6, -14)
    ..cubicTo(14, -12, 19, -6, 19, 0)
    ..cubicTo(18, 8, 8, 14, -2, 14)
    ..close();
  c.drawPath(cara, Paint()..shader = Gradient.radial(const Offset(6, -2), 24, [p.tono(_oro), p.tono(_naranja), p.tono(_rojo)], const [0, .5, 1]));
  _plumon(p, cara, const Rect.fromLTRB(-18, -16, 4, 16), 5.5);
  // Solo el perfil: por detrás la cara se funde con el cuello.
  c.drawPath(
    Path()
      ..moveTo(-12, -9)
      ..cubicTo(-8, -15, 0, -16, 6, -14)
      ..cubicTo(14, -12, 19, -6, 19, 0)
      ..cubicTo(18, 7, 11, 12, 3, 13.6),
    _trazo(_linea, 1.3),
  );
  // El antifaz oscuro, que afila la mirada.
  c.drawPath(
    Path()
      ..moveTo(17, -3)
      ..quadraticBezierTo(6, -13, -11, -12)
      ..quadraticBezierTo(-2, -6, -1, -1)
      ..quadraticBezierTo(8, 4, 17, 1)
      ..close(),
    Paint()..color = p.tono(0x8e1218),
  );
  // Pico de oro, curvo; al usar su poder lo abre y se le ve el fuego.
  if (abre > 0) c.drawCircle(const Offset(24, 5), 11, Paint()..shader = Gradient.radial(const Offset(24, 5), 11, [Color.fromRGBO(255, 250, 200, abre), Color.fromRGBO(255, 120, 20, .7 * abre), const Color(0x00ff4000)], const [0, .5, 1]));
  c.save();
  c.translate(14, 4);
  c.rotate(abre * .42);
  final bajo = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(9, 1, 14, 4)
    ..quadraticBezierTo(6, 7, 0, 5)
    ..close();
  c.drawPath(bajo, Paint()..color = p.tono(0xd08a1c));
  c.drawPath(bajo, _trazo(_linea, 1));
  c.restore();
  final pico = Path()
    ..moveTo(14, -6)
    ..cubicTo(24, -8, 33, -2, 32, 11)
    ..cubicTo(29, 5, 23, 4, 14, 5)
    ..close();
  c.drawPath(pico, Paint()..shader = Gradient.linear(const Offset(16, -7), const Offset(30, 10), [p.tono(_palido), p.tono(_oro), p.tono(0xb06a10)], const [0, .45, 1]));
  c.drawPath(pico, _trazo(_linea, 1.2));
  c.drawOval(const Rect.fromLTWH(19, -3.6, 4, 2), Paint()..color = p.tono(0x5a2a08));
  // El ojo de oro, con su ceja.
  const ojo = Offset(7, -4);
  c.drawCircle(ojo, 8, Paint()..shader = Gradient.radial(ojo, 8, const [Color(0x99ffe060), Color(0x00ffe060)]));
  c.drawOval(Rect.fromCenter(center: ojo, width: 10, height: 7.4), Paint()..color = const Color(0xfffff6c0));
  c.drawCircle(ojo + const Offset(.8, 0), 3.2, Paint()..color = const Color(0xffffb000));
  c.drawCircle(ojo + const Offset(1.1, 0), 1.7, Paint()..color = const Color(0xff200408));
  c.drawCircle(ojo + const Offset(-.2, -1.2), .9, Paint()..color = const Color(0xffffffff));
  c.drawPath(
    Path()
      ..moveTo(0, -9)
      ..quadraticBezierTo(8, -9.5, 14, -4),
    _trazo(_linea, 2.4),
  );
  c.restore();
}

/// El Fénix de espaldas, volando sobre el carro (mundo de la carrera): las dos alas abiertas, la
/// nuca con su penacho y la cola que cuelga hacia quien mira.
void dibujarFenixEspalda(Pincel p, {double aleteo = 0}) {
  final c = p.c, fase = aleteo * 2 * pi;
  c.save();
  c.translate(0, sin(fase + .6) * 4);
  void aLosLados(void Function(double) f) {
    for (final lado in [-1.0, 1.0]) {
      c.save();
      c.scale(lado, 1);
      f(lado);
      c.restore();
    }
  }

  // La cabeza va más allá que el cuerpo.
  c.save();
  c.translate(0, -166);
  for (final (k, a) in const [-2.5, -.64, -2.2, -.94, -1.9, -1.24, -1.57].indexed) {
    _pluma(p, _hacia(a, 7), a + sin(fase - k) * .05, 30 + k * 3.0, 9);
  }
  final nuca = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 30, height: 32));
  c.drawPath(nuca, Paint()..shader = Gradient.radial(const Offset(-4, -8), 26, [p.tono(_oro), p.tono(_naranja), p.tono(_rojo)], const [0, .45, 1]));
  _plumon(p, nuca, const Rect.fromLTRB(-16, -17, 16, 17), 6);
  c.drawPath(nuca, _trazo(_linea, 1.3));
  c.restore();

  aLosLados((_) {
    c.translate(-13, -128);
    c.rotate(-.42);
    _ala(p, fase);
  });
  // La espalda.
  final espalda = Path()
    ..moveTo(-12, -160)
    ..cubicTo(-14, -146, -28, -136, -26, -112)
    ..cubicTo(-24, -94, -12, -82, 0, -80)
    ..cubicTo(12, -82, 24, -94, 26, -112)
    ..cubicTo(28, -136, 14, -146, 12, -160)
    ..close();
  c.drawPath(espalda, Paint()..shader = Gradient.linear(const Offset(0, -160), const Offset(0, -80), [p.tono(_naranja), p.tono(_rojo), p.tono(0x8e1218)], const [0, .5, 1]));
  _plumon(p, espalda, const Rect.fromLTRB(-28, -160, 28, -78), 8);
  c.drawPath(espalda, _trazo(_linea, 1.4));
  // La cola, abierta hacia abajo.
  final m = sin(fase - 1.6) * 6;
  aLosLados((lado) {
    final q = m * lado;
    _cola(p, const Offset(0, -94), const Offset(-14, -70), Offset(-58 + q, -52), Offset(-62 + q, -18), 7, sombra: .2);
    _cola(p, const Offset(0, -94), const Offset(-8, -62), Offset(-34 + q, -40), Offset(-30 + q, -8), 8, ojo: true);
  });
  _cola(p, const Offset(0, -94), const Offset(0, -64), Offset(6 + m, -38), Offset(m, -14), 9, ojo: true);
  for (final a in const [2.3, .84, 2.0, 1.14, 1.57]) {
    _pluma(p, const Offset(0, -96), a, 32, 12, fina: true);
  }
  c.restore();
}

/// El aura del Fénix: un resplandor rojo radiactivo que late y titila, anillos de chakra que se
/// abren y brasas que suben girando. En vivo: [t] en segundos. [fuerza]: 1 normal, más al usar su poder.
void dibujarAuraFenix(Canvas c, double t, {double fuerza = 1}) {
  const o = Offset(0, -122);
  // Titila: dos latidos a destiempo y un parpadeo rápido, como una brasa.
  final late = .5 + .5 * sin(t * 4.6), titila = .82 + .12 * sin(t * 17) + .06 * sin(t * 29 + 1);
  final r = (112 + 16 * late) * (1 + (fuerza - 1) * .25), a = fuerza * titila;
  int al(double v) => (v.clamp(0.0, 1.0) * 255).round();
  c.drawCircle(
    o,
    r * 1.12,
    Paint()..shader = Gradient.radial(o, r * 1.12, [Color.fromARGB(al(.62 * a), 255, 60, 30), Color.fromARGB(al(.46 * a), 250, 14, 26), Color.fromARGB(al(.2 * a), 235, 0, 40), const Color(0x00d00030)], const [0, .42, .74, 1]),
  );
  // El borde del aura: lenguas de energía que ondean y apuntan hacia arriba.
  for (var i = 0; i < 22; i++) {
    final g = i / 22 * 2 * pi + sin(t * .7) * .12, sube = .5 - .5 * sin(g), f = .5 + .5 * sin(t * 8 + i * 2.4);
    final q = o + _hacia(g, r * .74), l = (14 + 26 * sube) * (.6 + .6 * f), z = q + _hacia(g, l * .55) + Offset(4 * sin(t * 5 + i), -l * .8);
    final n = _hacia(g + pi / 2, 7);
    c.drawPath(
      Path()
        ..moveTo(q.dx - n.dx, q.dy - n.dy)
        ..quadraticBezierTo(q.dx - n.dx * .6, q.dy - l * .5, z.dx, z.dy)
        ..quadraticBezierTo(q.dx + n.dx * 1.4, q.dy - l * .3, q.dx + n.dx, q.dy + n.dy)
        ..quadraticBezierTo(q.dx - cos(g) * 12, q.dy - sin(g) * 12, q.dx - n.dx, q.dy - n.dy)
        ..close(),
      Paint()..color = Color.fromARGB(al((.16 + .3 * f * late) * a), 255, 40 + (60 * f).round(), 40),
    );
  }
  // Anillos de chakra: nacen en el pecho y se abren.
  for (var i = 0; i < 2; i++) {
    final u = (t * .55 + i / 2) % 1;
    c.drawCircle(o, r * (.25 + .75 * u), _trazo(Color.fromARGB(al(.6 * sin(u * pi) * a), 255, 70, 60), 4 * (1 - u) + 1));
  }
  // Brasas que suben.
  for (var i = 0; i < 14; i++) {
    final s = (t * (.32 + i % 3 * .09) + i * .381) % 1, g = i * 2.399 + t * .5;
    final q = o + Offset(cos(g) * (40 + 46 * s), sin(g) * 30 + 46 - s * 130), v = sin(s * pi);
    c.save();
    c.translate(q.dx, q.dy);
    c.rotate(g + t * 2);
    final tam = (5.5 + i % 3 * 1.6) * (1 - s * .5);
    final hoja = Path()
      ..moveTo(-tam, 0)
      ..quadraticBezierTo(0, -tam * .7, tam, 0)
      ..quadraticBezierTo(0, tam * .5, -tam, 0)
      ..close();
    c.drawCircle(Offset.zero, tam * 1.5, Paint()..color = Color.fromARGB(al(.16 * v * a), 255, 50, 30));
    c.drawPath(hoja, Paint()..color = i.isEven ? Color.fromARGB(al(.95 * v), 255, 180, 50) : Color.fromARGB(al(.95 * v), 240, 50, 30));
    c.restore();
  }
}

/// La resurrección: una columna de fuego y alas de luz que envuelven al jugador. (0,0) es el
/// centro del jugador; [u] va de 0 (acaba de caer) a 1 (vuelve a la vida).
void dibujarRenacer(Canvas c, double t, double u) {
  final v = sin(min(1, u * 1.25) * pi / 2), fin = ((u - .8) / .2).clamp(0.0, 1.0), r = 70 + 50 * v;
  c.drawCircle(Offset.zero, r * 1.5, Paint()..shader = Gradient.radial(Offset.zero, r * 1.5, [Color.fromRGBO(255, 240, 170, .75 * v), Color.fromRGBO(255, 110, 20, .5 * v), Color.fromRGBO(230, 20, 30, .25 * v), const Color(0x00d00020)], const [0, .35, .7, 1]));
  // Lenguas de fuego que giran y suben.
  for (var i = 0; i < 16; i++) {
    final g = i / 16 * 2 * pi + t * 1.6, l = (52 + 24 * sin(t * 13 + i * 2.3)) * v;
    final q = Offset(cos(g) * r * .55, sin(g) * r * .38 + 30);
    final lengua = Path()
      ..moveTo(q.dx, q.dy + 16)
      ..cubicTo(q.dx - 22, q.dy + 4, q.dx - 10, q.dy - l * .6, q.dx + 6 * sin(t * 9 + i), q.dy - l * 1.5)
      ..cubicTo(q.dx + 8, q.dy - l * .7, q.dx + 22, q.dy + 4, q.dx, q.dy + 16)
      ..close();
    c.drawPath(lengua, Paint()..shader = Gradient.linear(q, q - Offset(0, l * 1.5), [Color.fromRGBO(255, 235, 140, .8 * v), Color.fromRGBO(255, 110, 20, .6 * v), const Color(0x00e01020)], const [0, .45, 1]));
  }
  for (var i = 0; i < 3; i++) {
    final s = (t * .9 + i / 3) % 1;
    c.drawCircle(Offset.zero, r * (1.6 - 1.3 * s), _trazo(Color.fromRGBO(255, 90, 50, .5 * s * v), 2 + 3 * s));
  }
  if (fin > 0) c.drawCircle(Offset.zero, 60 + 110 * fin, Paint()..shader = Gradient.radial(Offset.zero, 60 + 110 * fin, [Color.fromRGBO(255, 255, 230, .9 * sin(fin * pi)), const Color(0x00ffb040)]));
}

/// Una bola de fuego del Fénix, volando hacia la derecha. [t]: segundos que lleva en el aire.
void dibujarFuegoFenix(Canvas c, double t) {
  // La estela roja que deja atrás.
  for (var i = 7; i >= 1; i--) {
    final k = i / 7, q = Offset(-i * 8.5, sin(t * 15 + i * 1.6) * 3.5 * k), r = 15 - 7 * k;
    c.drawCircle(q, r + 5, Paint()..shader = Gradient.radial(q, r + 5, [Color.fromRGBO(255, 120, 30, .5 * (1 - k * .7)), Color.fromRGBO(220, 20, 30, .3 * (1 - k * .7)), const Color(0x00b00020)], const [0, .55, 1]));
  }
  // Dos alitas de fuego y la cola: cada bola parece un fénix pequeño.
  for (final s in [-1.0, 1.0]) {
    final bate = 13 + 6 * sin(t * 24);
    final ala = Path()
      ..moveTo(8, 0)
      ..quadraticBezierTo(-4, s * bate * 1.6, -26, s * bate * 1.5)
      ..quadraticBezierTo(-12, s * bate * .7, -14, 0)
      ..close();
    c.drawPath(ala, Paint()..shader = Gradient.linear(const Offset(8, 0), Offset(-26, s * bate * 1.5), const [Color(0xffffe070), Color(0xffff6a18), Color(0x66d01420)], const [0, .5, 1]));
  }
  c.drawCircle(Offset.zero, 14, Paint()..shader = Gradient.radial(const Offset(3, -2), 15, const [Color(0xfffffbe0), Color(0xffffd040), Color(0xffff5a14), Color(0x00d01020)], const [0, .35, .72, 1]));
  for (var i = 0; i < 4; i++) {
    final s = (t * 3.2 + i * .25) % 1, a = i * 2.2 + 1;
    c.drawCircle(Offset(-s * 34, sin(a) * (6 + s * 13)), 2.2 * (1 - s) + .6, Paint()..color = Color.fromRGBO(255, 220, 130, 1 - s));
  }
}
