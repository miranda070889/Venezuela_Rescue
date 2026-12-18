import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';

/// Drago, el bebé dragón radiactivo: regordete, verde, con la panza crema en placas, ojos
/// grandes y brillantes, cuernitos, crestas en la espalda, alas de murciélago y cola con aleta.
/// Siempre vuela, mirando a la derecha; el cuerpo queda centrado cerca de (0,-44).
///
/// [aleteo] es la vuelta del ala (0 a 1) y [accion] de 1 a 0 mientras echa su aliento.
/// Lo que brilla (el aura, las motas y el aliento) va en [dibujarAuraDrago] y
/// [dibujarAlientoDrago], que se dibujan en vivo encima de los cuadros ya hechos.

const _verde = 0x5cbf3a, _oscuro = 0x2c7420, _claro = 0xa8e870, _panza = 0xf2ecbc, _hueso = 0xe0c89a;
const _linea = Color(0xff163010);

/// Dónde tiene la boca (para que el aliento y las ráfagas salgan de ahí).
const bocaDrago = Offset(47, -60);

int _mezcla(int a, int b, double f) {
  int c(int s) => (((a >> s) & 255) * (1 - f) + ((b >> s) & 255) * f).round();
  return c(16) << 16 | c(8) << 8 | c(0);
}

int _luz(int k, double f) => _mezcla(k, 0xffffff, f);
int _som(int k, double f) => _mezcla(k, 0x000000, f);

Paint _borde([double g = 1.6]) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = _linea;

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

/// Relleno con volumen: luz arriba a la izquierda, sombra abajo, y su borde.
void _bulto(Pincel p, Path f, int col, {Offset? luz, double radio = 1, bool borde = true}) {
  final b = f.getBounds();
  final o = luz ?? Offset(b.left + b.width * .35, b.top + b.height * .28);
  p.c.drawPath(
    f,
    Paint()..shader = Gradient.radial(o, max(b.width, b.height) * .85 * radio, [p.tono(_luz(col, .35)), p.tono(col), p.tono(_som(col, .42))], const [0, .45, 1]),
  );
  if (borde) p.c.drawPath(f, _borde());
}

/// Escamas: medias lunas en filas, más claras arriba, recortadas a [zona].
void _escamas(Pincel p, Path zona, Rect r, {double tam = 5.2, double alfa = 1}) {
  final c = p.c;
  c.save();
  c.clipPath(zona);
  final osc = _trazo(p.tono(_som(_verde, .45)).withValues(alpha: .42 * alfa), 1.05);
  final luz = _trazo(p.tono(_luz(_verde, .55)).withValues(alpha: .35 * alfa), .9);
  var fila = 0;
  for (var y = r.top; y < r.bottom + tam; y += tam * .62, fila++) {
    for (var x = r.left + (fila.isOdd ? tam * .5 : 0); x < r.right + tam; x += tam) {
      final a = Rect.fromCenter(center: Offset(x, y), width: tam, height: tam * .9);
      c.drawArc(a, .25, pi - .5, false, osc);
      c.drawArc(a.shift(const Offset(-.4, -.6)), pi + .6, 1.2, false, luz);
    }
  }
  c.restore();
}

/// Un ala de murciélago: brazo y tres dedos con la membrana entre ellos, venas y garrita.
/// Nace en (0,0); [fase] es el aleteo (0 a 2π); [lejos] la oscurece (la del otro lado).
void _ala(Pincel p, double fase, {bool lejos = false}) {
  final c = p.c;
  final sube = sin(fase);
  // El ala abierta, de frente: brazo hacia arriba, mano, y tres dedos en abanico hacia atrás.
  // Al aletear se aplasta (se ve de canto) y se dobla un poco hacia atrás.
  final aplasta = .38 + .62 * (.5 + .5 * sube), dobla = .25 * (1 - sube);
  Offset q(double x, double y) {
    final ca = cos(dobla), sa = sin(dobla);
    final yy = y * aplasta;
    return Offset(x * ca - yy * sa, x * sa + yy * ca);
  }

  final codo = q(-4, -24), mano = q(6, -42);
  final dedos = [q(-6, -66), q(-34, -58), q(-52, -34)];
  final base = q(-30, 6);
  final m = Path()..moveTo(0, 0);
  m.lineTo(codo.dx, codo.dy);
  m.lineTo(mano.dx, mano.dy);
  m.lineTo(dedos[0].dx, dedos[0].dy);
  // Bordes festoneados entre los dedos (la membrana cuelga un poco).
  void feston(Offset a, Offset b) {
    final mid = (a + b) / 2, hacia = mano - mid;
    final k = mid + hacia / hacia.distance * 9;
    m.quadraticBezierTo(k.dx, k.dy, b.dx, b.dy);
  }

  feston(dedos[0], dedos[1]);
  feston(dedos[1], dedos[2]);
  feston(dedos[2], base);
  m.close();
  final col = lejos ? _som(_verde, .25) : _verde;
  final b = m.getBounds();
  c.drawPath(
    m,
    Paint()
      ..shader = Gradient.linear(mano, b.bottomLeft, [p.tono(_luz(col, .45)), p.tono(_luz(col, .12)), p.tono(_som(col, .15))], const [0, .5, 1]),
  );
  // Luz que atraviesa la membrana cerca de los dedos.
  c.save();
  c.clipPath(m);
  c.drawCircle(mano, 24, Paint()..shader = Gradient.radial(mano, 24, [Color.fromRGBO(240, 255, 200, lejos ? .12 : .3), const Color(0x00f0ffc8)]));
  c.restore();
  // Venas finas desde la mano hacia el borde.
  final vena = _trazo(p.tono(_som(col, .35)).withValues(alpha: .55), .9);
  for (var i = 0; i < 3; i++) {
    final a = dedos[i], q = i < 2 ? (dedos[i] + dedos[i + 1]) / 2 : (dedos[2] + base) / 2;
    c.drawPath(Path()
      ..moveTo(mano.dx, mano.dy)
      ..quadraticBezierTo((mano.dx + q.dx) / 2 + 2, (mano.dy + q.dy) / 2, q.dx, q.dy), vena);
    c.drawLine(Offset.lerp(mano, a, .3)!, Offset.lerp(mano, q, .7)!, vena..color = vena.color.withValues(alpha: .3));
  }
  c.drawPath(m, _borde(1.3));
  // Huesos: brazo y dedos, más gruesos y claros.
  final hueso = _trazo(p.tono(_luz(col, .2)), 3.2), filo = _trazo(p.tono(_som(col, .5)), 1);
  for (final (a, z) in [(Offset.zero, codo), (codo, mano), for (final d in dedos) (mano, d)]) {
    c.drawLine(a, z, hueso);
    c.drawLine(a + const Offset(.8, 1.2), z + const Offset(.6, .9), filo);
  }
  // La garrita del pulgar.
  c.drawPath(
    Path()
      ..moveTo(mano.dx - 1.5, mano.dy)
      ..quadraticBezierTo(mano.dx + 1, mano.dy - 6, mano.dx + 5, mano.dy - 6.5)
      ..quadraticBezierTo(mano.dx + 2.5, mano.dy - 3, mano.dx + 2, mano.dy + .5)
      ..close(),
    Paint()..color = p.tono(_hueso),
  );
}

/// Una garra con tres uñas, en [o], mirando hacia [ang].
void _garra(Pincel p, Offset o, double ang, double tam, int col) {
  final c = p.c;
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(ang);
  p.bola(0, 0, tam, tam * .78, col);
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: tam * 2, height: tam * 1.56), _borde(1.2));
  for (final d in [-.55, 0.0, .55]) {
    final u = Offset(tam * .8, d * tam);
    c.drawPath(
      Path()
        ..moveTo(u.dx, u.dy - 1.6)
        ..quadraticBezierTo(u.dx + 4.4, u.dy - 1, u.dx + 5, u.dy + 2.4)
        ..quadraticBezierTo(u.dx + 2.4, u.dy + 1, u.dx, u.dy + 1.6)
        ..close(),
      Paint()..color = p.tono(_hueso),
    );
  }
  c.restore();
}

/// Drago de lado, volando hacia la derecha.
void dibujarDrago(Pincel p, {double aleteo = 0, double accion = 0, double t = 0}) {
  final c = p.c, fase = aleteo * 2 * pi, sube = sin(fase) * 2.2;
  c.save();
  c.translate(0, -sube);

  // ---- Ala de allá (detrás de todo).
  c.save();
  c.translate(6, -62);
  c.rotate(.1);
  c.scale(.82, .82);
  _ala(p, fase + .25, lejos: true);
  c.restore();

  // ---- Cola: gruesa, se afina con una curva en S y termina en una aleta en forma de hoja.
  final mece = sin(t * 2.2) * 3;
  final cola = Path()
    ..moveTo(-24, -50)
    ..cubicTo(-42, -52, -52, -30 + mece, -70, -36 + mece)
    ..cubicTo(-76, -38 + mece, -80, -44 + mece * 1.3, -82, -50 + mece * 1.4)
    ..cubicTo(-76, -40 + mece, -66, -28 + mece, -52, -24 + mece * .5)
    ..cubicTo(-40, -20, -28, -26, -20, -30)
    ..close();
  _bulto(p, cola, _verde, luz: const Offset(-48, -44));
  _escamas(p, cola, const Rect.fromLTRB(-84, -56, -18, -18), tam: 4.4);
  // La panza de la cola, crema.
  c.save();
  c.clipPath(cola);
  c.drawPath(
    Path()
      ..moveTo(-22, -27)
      ..cubicTo(-38, -20, -54, -22, -70, -33 + mece),
    _trazo(p.tono(_panza), 4.2),
  );
  c.restore();
  // Aleta de la punta: hoja con nervios.
  final punta = Offset(-80, -48 + mece * 1.4);
  final aleta = Path()
    ..moveTo(punta.dx + 4, punta.dy + 2)
    ..cubicTo(punta.dx - 4, punta.dy - 16, punta.dx - 18, punta.dy - 18, punta.dx - 22, punta.dy - 10)
    ..cubicTo(punta.dx - 18, punta.dy - 6, punta.dx - 20, punta.dy + 2, punta.dx - 16, punta.dy + 6)
    ..cubicTo(punta.dx - 10, punta.dy + 6, punta.dx - 4, punta.dy + 6, punta.dx + 4, punta.dy + 2)
    ..close();
  _bulto(p, aleta, _claro, luz: punta + const Offset(-10, -12));
  for (final k in [-.5, 0.0, .5]) {
    c.drawLine(punta + const Offset(2, 1), punta + Offset(-18, -6 + k * 14), _trazo(p.tono(_oscuro).withValues(alpha: .6), 1));
  }
  // Crestas de la cola.
  for (var i = 0; i < 4; i++) {
    final u = i / 4, o = Offset(-34 - u * 36, -50 + u * 6 + mece * u);
    _cresta(p, o, 5.5 - u * 2, -.3 - u * .2);
  }

  // ---- Patas de allá (más oscuras).
  _pata(p, const Offset(-12, -30), const Offset(-16, -14), _som(_verde, .22), t, .4);

  // ---- Cuerpo regordete.
  final cuerpo = Path()
    ..addOval(Rect.fromCenter(center: const Offset(-4, -42), width: 50, height: 42));
  _bulto(p, cuerpo, _verde, luz: const Offset(-14, -56));
  _escamas(p, cuerpo, const Rect.fromLTRB(-30, -64, 22, -20), tam: 5);
  // Panza crema en placas.
  final panza = Path()
    ..moveTo(4, -60)
    ..cubicTo(20, -56, 24, -36, 14, -24)
    ..cubicTo(6, -18, -10, -19, -18, -24)
    ..cubicTo(-8, -30, -2, -46, 4, -60)
    ..close();
  c.drawPath(panza, Paint()..shader = Gradient.radial(const Offset(10, -46), 30, [p.tono(0xfffbe0), p.tono(_panza), p.tono(0xc8c080)], const [0, .55, 1]));
  c.save();
  c.clipPath(panza);
  for (var i = 0; i < 7; i++) {
    final y = -58 + i * 5.6;
    c.drawPath(
      Path()
        ..moveTo(-20, y + 6)
        ..quadraticBezierTo(4, y + 1.4, 26, y - 4),
      _trazo(p.tono(0xb8a868).withValues(alpha: .7), 1.1),
    );
  }
  c.restore();
  c.drawPath(panza, _borde(1.1));
  // Crestas de la espalda.
  for (var i = 0; i < 3; i++) {
    _cresta(p, Offset(-22 + i * 9, -60 - i * 2.6 + (i == 2 ? 0 : 0)), 6.5 - i * .4, -.7 + i * .25);
  }

  // ---- Pata de atrás, de este lado.
  _pata(p, const Offset(-2, -28), const Offset(-4, -10), _verde, t, 0);

  // ---- Bracito de adelante, recogido (en el aliento se estira).
  final brazo = Offset.lerp(const Offset(22, -34), const Offset(30, -40), accion)!;
  c.drawLine(const Offset(10, -42), brazo, _trazo(p.tono(_som(_verde, .1)), 7.5));
  c.drawLine(const Offset(10, -42), brazo, _trazo(p.tono(_luz(_verde, .2)).withValues(alpha: .5), 2.5));
  _garra(p, brazo, .5 - accion * .6, 4.6, _verde);

  // ---- Ala de aquí, sobre el cuerpo.
  c.save();
  c.translate(-4, -58);
  c.scale(.95, .95);
  _ala(p, fase);
  c.restore();

  // ---- La cabeza (grande: es un bebé).
  _cabeza(p, accion, t);
  c.restore();
}

/// Lo que ocupa Drago de espaldas.
const cajaDragoEspalda = Rect.fromLTRB(-100, -160, 100, 30);

/// Drago de espaldas, volando sobre el carro (en el mundo de la carrera): las dos alas abiertas,
/// la nuca con los cuernitos, la fila de crestas y la cola que cuelga hacia quien mira.
void dibujarDragoEspalda(Pincel p, {double aleteo = 0}) {
  final c = p.c, fase = aleteo * 2 * pi;
  c.save();
  c.translate(0, -sin(fase) * 2.2);
  void aLosLados(void Function() f) {
    for (final lado in [-1.0, 1.0]) {
      c.save();
      c.scale(lado, 1);
      f();
      c.restore();
    }
  }

  // ---- La cabeza, vista por detrás: va más allá que el cuerpo.
  aLosLados(() {
    // Aletas de oreja.
    for (final (y, g) in const [(-76.0, .18), (-68.0, 0.0)]) {
      _bulto(
        p,
        Path()
          ..moveTo(-16, y - 4)
          ..quadraticBezierTo(-28, y - 15, -38, y - 11)
          ..quadraticBezierTo(-31, y - 5, -35, y + 2)
          ..quadraticBezierTo(-26, y + 2, -16, y + 5)
          ..close(),
        _som(_claro, g),
      );
    }
    // Cuernitos.
    final cuerno = Path()
      ..moveTo(-14, -87)
      ..quadraticBezierTo(-17, -98, -14, -106)
      ..quadraticBezierTo(-7, -99, -5, -90)
      ..close();
    c.drawPath(cuerno, Paint()..shader = Gradient.linear(const Offset(-12, -106), const Offset(-9, -88), [p.tono(0xfff4dc), p.tono(_hueso), p.tono(0xa08050)], const [0, .5, 1]));
    c.drawPath(cuerno, _borde(1.1));
  });
  final cabeza = Path()..addOval(Rect.fromCenter(center: const Offset(0, -73), width: 46, height: 42));
  _bulto(p, cabeza, _verde, luz: const Offset(-8, -85), radio: .9);
  _escamas(p, cabeza, const Rect.fromLTRB(-24, -95, 24, -52), tam: 4.6, alfa: .8);

  // ---- Patas que cuelgan a los lados.
  aLosLados(() => _pata(p, const Offset(-15, -30), const Offset(-18, -12), _som(_verde, .1), 0, 0));

  // ---- Cuerpo regordete.
  final cuerpo = Path()..addOval(Rect.fromCenter(center: const Offset(0, -41), width: 48, height: 44));
  _bulto(p, cuerpo, _verde, luz: const Offset(-10, -54));
  _escamas(p, cuerpo, const Rect.fromLTRB(-25, -64, 25, -18), tam: 5);

  // ---- Las alas nacen de la espalda y se abren a los dos lados.
  aLosLados(() {
    c.translate(-9, -54);
    c.rotate(-.5);
    _ala(p, fase);
  });

  // ---- La cola: gruesa en la espalda, baja y se mece; termina en su aleta.
  final mece = sin(fase) * 4, punta = Offset(12 + mece, 10);
  final aleta = Path()
    ..moveTo(punta.dx - 3, punta.dy - 6)
    ..cubicTo(punta.dx - 16, punta.dy - 2, punta.dx - 13, punta.dy + 10, punta.dx - 5, punta.dy + 12)
    ..quadraticBezierTo(punta.dx, punta.dy + 10, punta.dx + 3, punta.dy + 16)
    ..quadraticBezierTo(punta.dx + 7, punta.dy + 9, punta.dx + 13, punta.dy + 8)
    ..cubicTo(punta.dx + 17, punta.dy, punta.dx + 12, punta.dy - 7, punta.dx + 3, punta.dy - 6)
    ..close();
  _bulto(p, aleta, _claro, luz: punta + const Offset(-4, -2));
  for (final dx in const [-7.0, 2.0, 9.0]) {
    c.drawLine(punta + const Offset(0, -4), punta + Offset(dx, 7), _trazo(p.tono(_oscuro).withValues(alpha: .6), 1));
  }
  final cola = Path()
    ..moveTo(-12, -38)
    ..cubicTo(-14, -18, -9 + mece * .4, -6, punta.dx - 3, punta.dy - 2)
    ..quadraticBezierTo(punta.dx, punta.dy + 1, punta.dx + 3, punta.dy - 3)
    ..cubicTo(8 + mece * .4, -12, 14, -22, 12, -38)
    ..quadraticBezierTo(0, -46, -12, -38)
    ..close();
  _bulto(p, cola, _verde, luz: const Offset(-4, -34));
  _escamas(p, cola, const Rect.fromLTRB(-16, -44, 26, 14), tam: 4.4);

  // ---- La fila de crestas, de la nuca a la cola.
  for (final (x, y, tam) in [(0.0, -86.0, 6.0), (0.0, -72.0, 6.5), (0.0, -54.0, 7.5), (0.0, -42.0, 7.0), (0.0, -30.0, 6.0), (1.5 + mece * .2, -18.0, 5.0), (5 + mece * .5, -7.0, 4.0)]) {
    _cresta(p, Offset(x, y), tam, 0);
  }
  c.restore();
}

/// Una cresta (espina blanda) de la espalda o de la cola, con su punta que brilla un poco.
void _cresta(Pincel p, Offset o, double tam, double giro) {
  final c = p.c;
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(giro);
  final f = Path()
    ..moveTo(-tam * .7, 1)
    ..quadraticBezierTo(-tam * .2, -tam * 1.1, tam * .25, -tam * 1.25)
    ..quadraticBezierTo(tam * .15, -tam * .5, tam * .7, 1)
    ..close();
  _bulto(p, f, _claro, luz: Offset(0, -tam));
  c.restore();
}

void _pata(Pincel p, Offset cadera, Offset pie, int col, double t, double fase) {
  final c = p.c;
  final cuelga = pie + Offset(sin(t * 2 + fase) * 1.2, 0);
  c.drawOval(Rect.fromCenter(center: cadera, width: 20, height: 18), Paint()..color = p.tono(col));
  c.drawLine(cadera, cuelga, _trazo(p.tono(col), 9));
  c.drawLine(cadera + const Offset(-3, 2), cuelga + const Offset(-3, 0), _trazo(p.tono(_som(col, .3)).withValues(alpha: .5), 2));
  _garra(p, cuelga + const Offset(2, 2), .9, 5, col);
}

void _cabeza(Pincel p, double accion, double t) {
  final c = p.c;
  const o = Offset(24, -70);
  final abre = accion > 0 ? (accion < .85 ? 1.0 : (1 - accion) / .15) : 0.0;
  c.save();
  c.translate(o.dx, o.dy);
  c.rotate(-.06 - abre * .08);

  // Aletas de oreja (atrás), con nervios.
  for (final (dx, dy, g, osc) in const [(-12.0, -8.0, -.5, .18), (-16.0, 0.0, -.1, 0.0)]) {
    final f = Path()
      ..moveTo(dx + 6, dy - 2)
      ..quadraticBezierTo(dx - 6, dy - 14 + g * 6, dx - 16, dy - 10 + g * 8)
      ..quadraticBezierTo(dx - 9, dy - 4, dx - 13, dy + 3)
      ..quadraticBezierTo(dx - 4, dy + 2, dx + 6, dy + 4)
      ..close();
    _bulto(p, f, _som(_claro, osc));
    c.drawLine(Offset(dx + 4, dy + 1), Offset(dx - 12, dy - 7), _trazo(p.tono(_oscuro).withValues(alpha: .5), 1));
  }
  // Cuernitos.
  for (final (x, y, l, g) in const [(-4.0, -19.0, 11.0, -.55), (8.0, -21.0, 12.0, -.2)]) {
    c.save();
    c.translate(x, y);
    c.rotate(g);
    final f = Path()
      ..moveTo(-4, 2)
      ..quadraticBezierTo(-3, -l * .6, 1.5, -l)
      ..quadraticBezierTo(2.6, -l * .5, 4, 2)
      ..close();
    c.drawPath(f, Paint()..shader = Gradient.linear(Offset(0, -l), const Offset(0, 2), [p.tono(0xfff4dc), p.tono(_hueso), p.tono(0xa08050)], const [0, .5, 1]));
    c.drawPath(f, _borde(1.1));
    for (var k = 1; k < 3; k++) {
      c.drawLine(Offset(-3.2 + k * .6, -l * k / 3.2), Offset(3.2 - k * .5, -l * k / 3.2 + .8), _trazo(p.tono(0x9a7850).withValues(alpha: .6), .8));
    }
    c.restore();
  }

  // El cráneo redondo y el hocico.
  final cabeza = Path()
    ..addOval(Rect.fromCenter(center: Offset.zero, width: 46, height: 42))
    ..addOval(Rect.fromCenter(center: const Offset(17, 8), width: 30, height: 24));
  final forma = Path.combine(PathOperation.union, cabeza, Path());
  _bulto(p, forma, _verde, luz: const Offset(-6, -12), radio: .9);
  _escamas(p, forma, const Rect.fromLTRB(-24, -22, 10, 4), tam: 4.6, alfa: .8);
  // Bultitos sobre la frente.
  for (final (x, y, r) in const [(-10.0, -16.0, 3.6), (0.0, -18.5, 3.2), (-17.0, -8.0, 3.0)]) {
    p.bola(x, y, r, r * .8, _luz(_verde, .12));
  }
  // Cachete y la mejilla clara.
  c.drawOval(Rect.fromCenter(center: const Offset(14, 8), width: 16, height: 10), Paint()..shader = Gradient.radial(const Offset(14, 8), 9, const [Color(0x40ffb8a0), Color(0x00ffb8a0)]));

  // Boca: sonrisa; al echar el aliento, abierta con lengua y dientecitos.
  if (abre > 0) {
    final boca = Path()
      ..moveTo(10, 8)
      ..quadraticBezierTo(22, 6 - abre * 2, 33, 4)
      ..quadraticBezierTo(30, 12 + abre * 8, 18, 15 + abre * 6)
      ..quadraticBezierTo(12, 13, 10, 8)
      ..close();
    c.drawPath(boca, Paint()..color = p.tono(0x5a1a20));
    c.save();
    c.clipPath(boca);
    p.bola(20, 15 + abre * 5, 8, 4.5, 0xe8607a);
    // El brillo radiactivo dentro de la boca.
    c.drawCircle(const Offset(26, 9), 9, Paint()..shader = Gradient.radial(const Offset(26, 9), 9, [Color.fromRGBO(200, 255, 120, .9 * abre), const Color(0x0040ff40)]));
    c.restore();
    for (final x in [16.0, 27.0]) {
      c.drawPath(Path()
        ..moveTo(x, 7)
        ..lineTo(x + 1.6, 10.5)
        ..lineTo(x + 3.2, 6.6)
        ..close(), Paint()..color = const Color(0xfffffcf0));
    }
    c.drawPath(boca, _borde(1.2));
  } else {
    final sonrisa = Path()
      ..moveTo(11, 9)
      ..quadraticBezierTo(20, 14.5, 31, 6.5);
    c.drawPath(sonrisa, _borde(1.5));
    // Colmillito que asoma.
    c.drawPath(Path()
      ..moveTo(24, 11.6)
      ..lineTo(25.4, 14.8)
      ..lineTo(26.8, 10.8)
      ..close(), Paint()..color = const Color(0xfffffcf0));
    c.drawArc(Rect.fromCenter(center: const Offset(10.5, 8.5), width: 4, height: 4), -.6, 2, false, _borde(1.1));
  }
  // Fosas nasales.
  for (final (x, y) in const [(29.0, -1.0), (24.5, -2.5)]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 3, height: 2), Paint()..color = p.tono(_oscuro));
  }

  // El ojo grande: blanco, iris verde con anillo, pupila enorme y dos brillos.
  const ojo = Offset(6, -3);
  final parpado = sin(t * .9).abs() > .985 ? .25 : 1.0; // Parpadea de vez en cuando.
  c.save();
  c.translate(ojo.dx, ojo.dy);
  c.scale(1, parpado);
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: 19, height: 21), Paint()..color = const Color(0xfffdfff6));
  c.drawCircle(const Offset(1.8, .6), 8.2, Paint()..shader = Gradient.radial(const Offset(1.8, 2.5), 9, [p.tono(0xc8ff70), p.tono(0x3fae2a), p.tono(0x14501a)], const [0, .55, 1]));
  c.drawCircle(const Offset(1.8, .6), 8.2, _trazo(const Color(0xff0e3410), 1.1));
  c.drawCircle(const Offset(2.2, .8), 5, Paint()..color = const Color(0xff0a1208));
  c.drawCircle(const Offset(-.8, -2.8), 2.6, Paint()..color = const Color(0xffffffff));
  c.drawCircle(const Offset(4.6, 3.6), 1.2, Paint()..color = const Color(0xddffffff));
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: 19, height: 21), _borde(1.5));
  c.restore();
  // Ceja: un arco grueso.
  c.drawArc(Rect.fromCenter(center: ojo + const Offset(0, -1), width: 22, height: 24), -2.5, 1.5, false, _trazo(p.tono(_oscuro), 2.2));
  c.restore();
}

/// El aura radiactiva alrededor de Drago y motas verdes que suben. En vivo: [t] en segundos.
void dibujarAuraDrago(Canvas c, double t, {double fuerza = 1}) {
  final late = .75 + .25 * sin(t * 4.2);
  c.drawCircle(
    const Offset(-6, -50),
    70 * late,
    Paint()..shader = Gradient.radial(const Offset(-6, -50), 70 * late, [Color.fromRGBO(120, 255, 80, .22 * fuerza), Color.fromRGBO(60, 220, 60, .08 * fuerza), const Color(0x0040ff40)], const [0, .55, 1]),
  );
  // Motas que suben y se apagan, como polvo radiactivo.
  for (var i = 0; i < 9; i++) {
    final s = (t * .55 + i * .37) % 1, ang = i * 2.399;
    final o = Offset(cos(ang) * (26 + 18 * s) - 8, -44 + sin(ang) * 18 - s * 40);
    final a = sin(s * pi) * fuerza;
    c.drawCircle(o, 6 * (1 - s) + 2, Paint()..color = Color.fromRGBO(140, 255, 90, .16 * a));
    c.drawCircle(o, 1.6 * (1 - s) + .8, Paint()..color = Color.fromRGBO(230, 255, 180, .85 * a));
  }
}

/// El aliento: una bocanada de gas verde que sale de la boca. [u] va de 0 (recién sale) a 1;
/// [fuerte] lo agranda (al atacar). Mira hacia la derecha.
void dibujarAlientoDrago(Canvas c, double t, double u, {double fuerte = 0}) {
  if (u < 0 || u >= 1) return;
  final o = bocaDrago;
  final largo = 30 + 70 * fuerte;
  for (var i = 0; i < 10; i++) {
    final k = i / 9, d = k * largo * (.4 + .6 * u);
    final r = 4 + 14 * k * (.6 + fuerte * .8) + 2 * sin(t * 9 + i);
    final y = sin(t * 6 + i * 1.3) * 4 * k - k * 4;
    final a = (1 - k) * (1 - u * .7) * (.5 + .5 * fuerte);
    final q = o + Offset(d + 4, y);
    c.drawCircle(q, r, Paint()..shader = Gradient.radial(q, r, [Color.fromRGBO(220, 255, 140, .55 * a), Color.fromRGBO(70, 230, 60, .35 * a), const Color(0x0020c020)], const [0, .5, 1]));
  }
  if (fuerte > 0) {
    c.drawCircle(o + const Offset(6, 0), 16 * fuerte, Paint()..shader = Gradient.radial(o + const Offset(6, 0), 16 * fuerte, [Color.fromRGBO(250, 255, 210, .9 * fuerte), const Color(0x0060ff40)]));
  }
}

/// El trébol de la radiactividad, de radio [r].
void _trebol(Canvas c, double r, Color k, double giro) {
  c.save();
  c.rotate(giro);
  final p = Paint()..color = k;
  for (var i = 0; i < 3; i++) {
    final a = -pi / 2 + i * 2 * pi / 3;
    c.drawArc(Rect.fromCircle(center: Offset.zero, radius: r), a - .5, 1.0, true, p);
  }
  c.drawCircle(Offset.zero, r * .34, Paint()..color = const Color(0xffe8ff90));
  c.drawCircle(Offset.zero, r * .22, p);
  c.restore();
}

/// Una bocanada del ataque de Drago: gas de fuego verde radiactivo que avanza hacia la
/// derecha (girado según su vuelo). [t]: segundos que lleva volando.
void dibujarGasDrago(Canvas c, double t) {
  // La estela: humo verde que se queda atrás y se deshace.
  for (var i = 7; i >= 1; i--) {
    final k = i / 7;
    final q = Offset(-i * 9.0, sin(t * 14 + i * 1.7) * 4 * k);
    final r = 10 + 8 * k;
    c.drawCircle(q, r, Paint()..shader = Gradient.radial(q, r, [Color.fromRGBO(120, 255, 70, .32 * (1 - k * .8)), Color.fromRGBO(30, 170, 40, .18 * (1 - k)), const Color(0x00108010)], const [0, .55, 1]));
  }
  // Las llamas: lenguas verdes que se retuercen hacia atrás.
  for (var i = 0; i < 6; i++) {
    final a = i / 6 * 2 * pi + t * 7;
    final l = 20 + 7 * sin(t * 17 + i * 2.1);
    final lengua = Path()
      ..moveTo(6 * cos(a), 8 * sin(a))
      ..quadraticBezierTo(-l * .5, 9 * sin(a) + 6 * sin(t * 20 + i), -l, 3 * sin(a * 1.3));
    c.drawPath(lengua, _trazo(Color.fromRGBO(110, 245, 60, .28), 7 - i * .5)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    c.drawPath(lengua, _trazo(const Color(0x66dcff90), 1.4));
  }
  // El cuerpo del gas: bolas que hierven.
  for (var i = 0; i < 5; i++) {
    final a = i * 1.256 + t * 5;
    final q = Offset(cos(a) * 5, sin(a) * 6);
    final r = 11 + 2.5 * sin(t * 13 + i * 1.9);
    c.drawCircle(q, r, Paint()..shader = Gradient.radial(q - const Offset(3, 3), r, [const Color(0xffcfff70), const Color(0xff52e03a), const Color(0x0030a020)], const [0, .55, 1]));
  }
  // El núcleo: casi blanco, con el trébol radiactivo que gira.
  c.drawCircle(Offset.zero, 9, Paint()..shader = Gradient.radial(Offset.zero, 9, const [Color(0xfffcffe8), Color(0xffd8ff70), Color(0x0090ff40)], [0, .6, 1]));
  _trebol(c, 6.4, const Color(0xff1f5a14), t * 6);
  // Chispas que saltan.
  for (var i = 0; i < 5; i++) {
    final s = (t * 3 + i * .21) % 1, a = i * 2.2 + 1;
    final q = Offset(-s * 26 + cos(a) * 8, sin(a) * (10 + s * 10));
    c.drawCircle(q, 1.8 * (1 - s) + .6, Paint()..color = Color.fromRGBO(240, 255, 190, 1 - s));
  }
}
