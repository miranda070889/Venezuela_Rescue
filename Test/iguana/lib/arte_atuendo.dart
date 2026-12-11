import 'dart:math';
import 'dart:ui';

import 'arte_base.dart';
import 'arte_nina.dart';
import 'arte_personajes.dart';
import 'poderes.dart';

/// Cómo va vestido el héroe. Sin cambios es su ropa de siempre; cada artículo de la
/// tienda modifica una parte (ver catalogo.dart).
class Atuendo {
  Atuendo();

  /// La ropa de siempre de la niña: vestido rosado, lazo y baletas.
  Atuendo.nina()
    : nina = true,
      torso = 'vestido',
      tela = 0xff7ab4,
      adorno = 0xffffff,
      cinto = 0xffffff,
      pantalon = 0xf4cfae,
      corte = 'piel',
      falda = 0xff7ab4,
      faldaCorte = 'vuelo',
      zapato = 0xff4a8a,
      baleta = true,
      cabeza = 'lazo',
      cabezaCol = 0xff3a86,
      cabezaCol2 = 0xffffff,
      bufanda = null;

  /// Es la niña: cabello largo amarillo y su propia ropa.
  bool nina = false;

  /// Color de la falda (o de la parte de abajo del vestido); null = sin falda.
  int? falda;

  /// Ruedo de la falda (y cuadros).
  int ruedo = 0xffffff;

  /// Falda: vuelo, pliegues, cuadros, jean, flores, tricolor, tutu o princesa.
  String faldaCorte = 'vuelo';

  /// Collar (perlas o corazon); null = sin collar.
  int? collar;
  String collarTipo = 'perlas';
  int collarDije = 0xff3a6a;

  /// Zapato bajo de niña.
  bool baleta = false;

  /// Torso: sueter, camisa, policia, bombero, electricista, doctor, estudiante, bata, samurai o armadura.
  String torso = 'sueter';

  /// Dibujo de la tela: rayas, flores, tricolor, camo o vinotinto.
  String estampa = '';
  int tela = 0x2f7fe0, adorno = 0xf6f4ee, cinto = 0x5a3a20;

  /// Manga larga: cubre el antebrazo. Ancha: como de bata.
  bool mangaLarga = false, mangaAncha = false;
  int? hombrera, capa;

  int pantalon = 0x3f68b8;

  /// Pantalón: jean, liso, raya, camo, corto, reflectivo o armadura.
  String corte = 'jean';
  int zapato = 0xe23a34;
  bool bota = false;

  String cabeza = 'gorra';
  int cabezaCol = 0x7a1230, cabezaCol2 = 0xffd24a;

  /// Color de la bufanda (y de su segunda punta); null = sin bufanda.
  int? bufanda = 0xe8343a;
  int bufanda2 = 0xb8242c;
  String bolso = '';
  int bolsoCol = 0;
  Elemento elemento = Elemento.rayo;
}

int aclarar(int h, double f) {
  int m(int s) {
    final v = (h >> s) & 255;
    return (v + (255 - v) * f).round() << s;
  }

  return m(16) | m(8) | m(0);
}

Paint _trazo(Color k, double g) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = g
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = k;

Path _estrella(Offset o, double r) => Path()
  ..addPolygon([
    for (var k = 0; k < 10; k++) o + Offset(sin(k * pi / 5), -cos(k * pi / 5)) * (k.isEven ? r : r * .45),
  ], true);

void _manchas(Pincel p, int col, List<(double, double)> donde, [double r = 6]) {
  for (final (i, (x, y)) in donde.indexed) {
    p.c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: r * (1.6 + i % 2 * .5), height: r * (1 + i % 3 * .25)),
      Paint()..color = p.tono(i.isEven ? Pincelito.oscuro(col, .55) : aclarar(col, .25)),
    );
  }
}

// ---------------------------------------------------------------- Espalda

/// Lo que va detrás del cuerpo: capa, morral y bufanda.
void dibujarEspalda(Pincel p, Atuendo a, {required double correr, required double t}) {
  final c = p.c, viento = .35 + .65 * correr, onda = sin(t * 9) * 5 * viento;
  if (a.capa != null) {
    p.camino(
      Path()
        ..moveTo(2, -93)
        ..cubicTo(-18, -88, -24 - 16 * viento, -60 + onda, -30 - 34 * viento, -16 + onda - 14 * correr)
        ..quadraticBezierTo(-18 - 20 * viento, -8 - onda - 8 * correr, -6 - 12 * viento, -14)
        ..lineTo(8, -60)
        ..close(),
      a.capa!,
      a: 1.2,
      z: .6,
    );
  }
  if (a.bolso == 'morral') {
    p.caja(-38, -92, 28, 42, a.bolsoCol, rad: 9);
    p.caja(-41, -72, 17, 20, Pincelito.oscuro(a.bolsoCol, .78), rad: 5);
    p.linea(const Offset(-39, -70), const Offset(-27, -70), 1.6, p.tono(aclarar(a.bolsoCol, .5)));
    p.linea(const Offset(-26, -92), const Offset(-22, -97), 3, p.tono(a.bolsoCol, .6));
  }
  if (a.bolso == 'cohete') {
    for (final (x, f) in const [(-34.0, .8), (-21.0, 1.0)]) {
      final l = (12 + 8 * sin(t * 30 + x).abs()) * (1 + correr * .6);
      c.drawPath(
        Path()
          ..moveTo(x - 5, -52)
          ..quadraticBezierTo(x - 3, -52 + l, x, -50 + l * 1.5)
          ..quadraticBezierTo(x + 3, -52 + l, x + 5, -52)
          ..close(),
        Paint()..shader = Gradient.linear(Offset(x, -52), Offset(x, -30), const [Color(0xfffff2a0), Color(0x00ff5a10)]),
      );
      p.caja(x - 6, -88, 13, 34, Pincelito.oscuro(0xd8dee8, f), rad: 5);
      p.poli([Offset(x - 6, -86), Offset(x + .5, -101), Offset(x + 7, -86)], Pincelito.oscuro(a.bolsoCol, f));
      p.caja(x - 7, -58, 15, 7, 0x40444e, rad: 2);
    }
  }
  if (a.bufanda == null) return;
  for (final (dy, col) in [(7.0, a.bufanda2), (0.0, a.bufanda!)]) {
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
}

// ---------------------------------------------------------------- Torso

final _silueta = Path()
  ..moveTo(-13, -46)
  ..lineTo(-14, -82)
  ..quadraticBezierTo(-12, -95, 2, -95)
  ..quadraticBezierTo(17, -94, 17.5, -80)
  ..lineTo(14, -46)
  ..close();

void dibujarTorso(Pincel p, Atuendo a) {
  final c = p.c;
  miembro(p, const Offset(0, -55), const Offset(2, -80), 13, 15.5, a.tela);
  if (a.nina) miembro(p, const Offset(-2, -88), const Offset(8, -89), 9, 9, a.tela);
  if (a.torso == 'sueter') {
    // Franela con el relámpago y suéter abierto.
    p.camino(
      Path()
        ..moveTo(4, -92)
        ..quadraticBezierTo(0, -70, 3, -44)
        ..quadraticBezierTo(14, -46, 14, -58)
        ..quadraticBezierTo(19, -80, 14, -90)
        ..close(),
      a.adorno,
      vert: true,
      a: 1.1,
      z: .85,
    );
    c.drawPath(
      Path()..addPolygon(const [Offset(13, -84), Offset(6, -70), Offset(10, -70), Offset(7, -58), Offset(16, -74), Offset(11, -74)], true),
      Paint()..color = p.tono(0xffb818, 1.1),
    );
    p.linea(const Offset(3.5, -90), const Offset(2.5, -46), 1.6, p.tono(0x1c4c90));
    _cinto(p, a);
    return;
  }
  final oscuro = p.tono(Pincelito.oscuro(a.tela, .6));
  p.camino(_silueta, a.tela, a: .8, z: 1.12);
  c.save();
  c.clipPath(_silueta);
  void banda(double y, double alto, int col) => c.drawRect(Rect.fromLTWH(-20, y, 44, alto), Paint()..color = p.tono(col));
  switch (a.estampa) {
    case 'rayas':
      for (var y = -90.0; y < -46; y += 10) {
        banda(y, 4.6, a.adorno);
      }
    case 'tricolor':
      banda(-96, 18, 0xffcf20);
      banda(-78, 15, 0x1c3fa8);
      banda(-63, 20, 0xd8202c);
      for (var k = 0; k < 5; k++) {
        c.drawPath(_estrella(Offset(-1.0 + k * 4.4, -69 - sin(k * pi / 4) * 4), 2.2), Paint()..color = p.tono(0xffffff));
      }
    case 'flores':
      for (final (i, (x, y)) in const [(-6.0, -84.0), (8.0, -78.0), (-4.0, -66.0), (10.0, -60.0), (0.0, -51.0)].indexed) {
        for (var k = 0; k < 5; k++) {
          final d = Offset(cos(k * 2 * pi / 5 + i), sin(k * 2 * pi / 5 + i)) * 3.4;
          c.drawCircle(Offset(x, y) + d, 2.7, Paint()..color = p.tono(i.isEven ? a.adorno : 0xffd84a));
        }
        c.drawCircle(Offset(x, y), 1.8, Paint()..color = p.tono(0xfff4c0));
      }
    case 'vinotinto':
      p.linea(const Offset(-14, -90), const Offset(-12, -46), 4, p.tono(a.adorno));
      c.drawPath(_estrella(const Offset(9, -74), 6), Paint()..color = p.tono(0xffd24a));
    case 'camo':
      _manchas(p, a.tela, const [(-8, -86), (6, -80), (-4, -70), (11, -66), (-8, -57), (5, -52), (13, -86)]);
  }
  switch (a.torso) {
    case 'policia':
      p.poli(const [Offset(8, -93), Offset(12, -93), Offset(15, -66), Offset(11, -60), Offset(8, -66)], 0x10141c);
      c.drawPath(_estrella(const Offset(0, -76), 6.5), Paint()..color = p.tono(0xffd24a, 1.1));
      c.drawCircle(const Offset(0, -76), 2, Paint()..color = p.tono(0xfff6d0));
    case 'bombero':
      for (final y in [-78.0, -60.0]) {
        banda(y - 1.6, 8.2, 0xd8e020);
        banda(y, 5, 0xf0f2f4);
      }
      p.linea(const Offset(9, -95), const Offset(9, -46), 2, oscuro);
    case 'electricista':
      // Chaleco reflectivo sobre la camisa.
      p.poli(const [Offset(-16, -96), Offset(0, -96), Offset(7, -70), Offset(7, -46), Offset(-16, -46)], a.adorno);
      p.poli(const [Offset(12, -96), Offset(22, -96), Offset(22, -46), Offset(12, -46), Offset(11, -70)], a.adorno);
      banda(-64, 5, 0xf0f4b0);
      p.linea(const Offset(-5, -95), const Offset(-5, -46), 4, p.tono(0xf0f4b0));
      c.drawPath(
        Path()..addPolygon(const [Offset(-8, -88), Offset(-13, -79), Offset(-9, -79), Offset(-12, -71), Offset(-3, -82), Offset(-7, -82)], true),
        Paint()..color = p.tono(0x303030),
      );
    case 'doctor':
      p.poli(const [Offset(4, -96), Offset(16, -96), Offset(13, -70)], a.adorno);
      p.linea(const Offset(13, -70), const Offset(11, -46), 1.6, p.tono(0x9aa8b8));
      p.caja(-9, -66, 11, 12, 0xe4eaf0, rad: 2);
      p.linea(const Offset(-6, -60), const Offset(0, -60), 2.4, p.tono(0xd83038));
      p.linea(const Offset(-3, -63), const Offset(-3, -57), 2.4, p.tono(0xd83038));
      // Estetoscopio.
      c.drawPath(
        Path()
          ..moveTo(0, -93)
          ..quadraticBezierTo(2, -74, 9, -74)
          ..quadraticBezierTo(16, -76, 16, -92),
        _trazo(p.tono(0x30343c), 2),
      );
      p.linea(const Offset(9, -74), const Offset(8, -66), 2, p.tono(0x30343c));
      p.bola(8, -64, 3.6, 3.6, 0xc8d0d8);
    case 'estudiante':
      p.poli(const [Offset(2, -96), Offset(10, -84), Offset(18, -96)], 0xf8f8f8);
      p.poli(const [Offset(-9, -80), Offset(0, -80), Offset(0, -72), Offset(-4.5, -68), Offset(-9, -72)], 0xd8202c);
      p.linea(const Offset(10, -84), const Offset(9, -48), 1.4, oscuro);
      for (final y in [-76.0, -66.0, -56.0]) {
        p.bola(9.5, y, 1.5, 1.5, 0xffffff);
      }
    case 'bata':
      p.poli(const [Offset(5, -96), Offset(17, -96), Offset(11, -74)], 0xe8e0d8);
      p.linea(const Offset(4, -95), const Offset(11, -74), 3.4, p.tono(a.adorno));
      p.linea(const Offset(17, -95), const Offset(9, -66), 3.4, p.tono(a.adorno));
      _nube(p, const Offset(-4, -66), .62, a);
    case 'vestido':
      // Cuello redondo blanco (el lacito va en la pretina de la falda).
      for (final x in [-3.0, 11.0]) {
        p.bola(x, -92, 7, 4.2, a.adorno);
      }
    case 'camisa' when a.nina:
      // Blusa: cuello redondo y botoncitos.
      for (final x in [-3.0, 11.0]) {
        p.bola(x, -92, 6.5, 4, aclarar(a.adorno == a.tela ? 0xffffff : a.adorno, .2));
      }
      for (final y in [-82.0, -72.0]) {
        p.bola(6, y, 1.8, 1.8, 0xffffff);
      }
    case 'samurai':
      for (var y = -86.0; y < -48; y += 8) {
        p.linea(Offset(-16, y), Offset(20, y), 2, oscuro);
        for (var x = -12.0; x < 18; x += 6) {
          p.linea(Offset(x, y + 2), Offset(x, y + 5), 2, p.tono(a.adorno));
        }
      }
      c.drawCircle(const Offset(7, -76), 6.5, Paint()..color = p.tono(a.adorno, 1.1));
      c.drawCircle(const Offset(7, -76), 4, Paint()..color = p.tono(a.tela));
    case 'armadura':
      c.drawPath(
        _silueta,
        Paint()..shader = Gradient.linear(const Offset(-14, -70), const Offset(18, -70), [p.tono(a.tela, .6), p.tono(aclarar(a.tela, .55), 1.1), p.tono(a.tela, .8)], [0, .55, 1]),
      );
      p.linea(const Offset(8, -95), const Offset(9, -48), 2, oscuro);
      c.drawPath(
        Path()
          ..moveTo(-14, -66)
          ..quadraticBezierTo(4, -56, 18, -68),
        _trazo(oscuro, 2),
      );
      p.poli(const [Offset(8, -86), Offset(14, -78), Offset(8, -68), Offset(2, -78)], a.adorno);
      for (final o in const [Offset(-8, -86), Offset(-9, -58), Offset(13, -58)]) {
        c.drawCircle(o, 1.6, Paint()..color = p.tono(a.adorno));
      }
  }
  c.restore();
  if (a.torso == 'policia') p.linea(const Offset(-11, -91), const Offset(-3, -94), 3.6, p.tono(0xffd24a));
  _cinto(p, a);
}

void _cinto(Pincel p, Atuendo a) {
  // Con falda encima, la pretina de la falda hace de cinto.
  if (faldaEncima(a)) return;
  p.caja(-13, -50, 27, 6, a.cinto, vert: true, rad: 3);
  if (a.torso == 'policia' || a.torso == 'bombero' || a.torso == 'armadura') p.caja(5, -51, 8, 8, 0xffd24a, rad: 2);
}

/// Nube de las batas: óvalos con borde claro.
void _nube(Pincel p, Offset o, double e, Atuendo a) {
  for (final (d, k) in [(2.2, aclarar(a.adorno, .85)), (0.0, a.adorno)]) {
    for (final (x, y, r) in const [(-8.0, 2.0, 6.0), (0.0, -2.0, 8.0), (8.0, 2.0, 6.0), (3.0, 4.0, 6.0)]) {
      p.c.drawOval(
        Rect.fromCenter(center: o + Offset(x, y) * e, width: (r * 2.1 + d * 2) * e, height: (r * 1.4 + d * 2) * e),
        Paint()..color = p.tono(k),
      );
    }
  }
}

/// Falda de la bata, del doctor, del samurái o del caballero. Va sobre las piernas.
void dibujarFalda(Pincel p, Atuendo a, {required double fase, required double correr, required double agache}) {
  if (!faldaEncima(a)) dibujarFaldaNina(p, a, fase: fase, correr: correr, agache: agache);
  final base = switch (a.torso) { 'bata' => 44.0, 'doctor' => 28.0, 'samurai' => 24.0, 'armadura' => 14.0, _ => 0.0 };
  if (base == 0) return;
  final c = p.c, vuelo = sin(fase * 2) * 4 * correr, largo = base * (1 - .45 * agache), bajo = -54 + largo;
  if (a.torso == 'bata' || a.torso == 'doctor') {
    final falda = Path()
      ..moveTo(-13, -58)
      ..lineTo(14, -58)
      ..quadraticBezierTo(17, (bajo - 58) / 2, 18 + 7 * correr - vuelo, bajo)
      ..quadraticBezierTo(0, bajo + 5, -17 - 15 * correr + vuelo, bajo - 3 * correr)
      ..quadraticBezierTo(-15, (bajo - 58) / 2, -13, -58)
      ..close();
    p.camino(falda, a.tela, a: .8, z: 1.12);
    c.save();
    c.clipPath(falda);
    if (a.torso == 'bata') {
      _nube(p, Offset(-6 - 6 * correr, bajo - 20), .8, a);
      _nube(p, Offset(12, bajo - 6), .6, a);
    }
    c.drawPath(falda, _trazo(p.tono(a.torso == 'bata' ? a.adorno : 0xb8c4d0), 3));
    c.restore();
    if (a.torso == 'bata') p.linea(const Offset(9, -56), Offset(13 + 4 * correr, bajo), 2, p.tono(a.adorno));
    return;
  }
  // Placas que cuelgan del cinto.
  for (final (x, giro) in [(-10.0, .25 + .3 * correr), (0.0, vuelo * .02), (10.0, -.22 - .25 * correr)]) {
    c.save();
    c.translate(x, -50);
    c.rotate(giro);
    p.caja(-6.5, 0, 13, largo, a.tela, vert: true, rad: 3);
    for (var y = 6.0; y < largo - 2; y += 7) {
      p.linea(Offset(-5, y), Offset(5, y), 1.8, p.tono(a.adorno));
    }
    c.restore();
  }
}

/// Correas y bolso tejido, sobre el torso.
void dibujarCorreas(Pincel p, Atuendo a) {
  if (a.bolso.isEmpty || dibujarCartera(p, a)) return;
  final c = p.c;
  if (a.bolso != 'tejido') {
    c.drawPath(
      Path()
        ..moveTo(-3, -94)
        ..quadraticBezierTo(8, -78, -8, -60),
      _trazo(p.tono(Pincelito.oscuro(a.bolso == 'cohete' ? 0x50545e : a.bolsoCol, .6)), 4.5),
    );
    return;
  }
  p.linea(const Offset(11, -90), const Offset(-10, -54), 4, p.tono(0xf2a03c));
  p.caja(-25, -60, 24, 22, a.bolsoCol, rad: 8);
  for (final (y, k) in const [(-53.0, 0xffd24a), (-46.0, 0x30b8a8)]) {
    c.drawPath(
      Path()..addPolygon([for (var q = 0; q < 8; q++) Offset(-24 + q * 3.2, y + (q.isEven ? 2.5 : -2.5))], false),
      _trazo(p.tono(k), 2.2),
    );
  }
  for (final x in [-17.0, -9.0]) {
    p.linea(Offset(x, -38), Offset(x - 1, -32), 2, p.tono(0xf2a03c));
  }
}

// ---------------------------------------------------------------- Cabeza

Path get _copa => Path()
  ..moveTo(-20, -123)
  ..quadraticBezierTo(-22, -152, 5, -152)
  ..quadraticBezierTo(28, -151, 30, -128)
  ..quadraticBezierTo(6, -134, -20, -123);

Paint _redondo(Pincel p, int col) => Paint()
  ..shader = Gradient.radial(const Offset(0, -147), 42, [p.tono(col, 1.7), p.tono(col, 1), p.tono(col, .6)], [0, .45, 1]);

void _visera(Pincel p, int col) => p.camino(
  Path()
    ..moveTo(20, -132)
    ..quadraticBezierTo(42, -135, 52, -124)
    ..quadraticBezierTo(38, -121, 22, -124)
    ..close(),
  col,
  vert: true,
  a: 1.5,
  z: .8,
);

/// Domo de casco, un poco más grande que la gorra.
void _domo(Pincel p, int col) => p.c.drawPath(
  Path()
    ..moveTo(-24, -121)
    ..cubicTo(-28, -158, -2, -158, 5, -158)
    ..cubicTo(26, -158, 36, -146, 34, -126)
    ..quadraticBezierTo(6, -133, -24, -121),
  _redondo(p, col),
);

void dibujarSombrero(Pincel p, Atuendo a, double t) {
  if (sombreroNina(p, a, t)) return;
  final c = p.c, k1 = a.cabezaCol, k2 = a.cabezaCol2;
  switch (a.cabeza) {
    case 'gorra':
      c.drawPath(_copa, _redondo(p, k1));
      for (final (fin, ctrl) in const [(Offset(-13, -127), Offset(-12, -143)), (Offset(5, -134), Offset(4, -142))]) {
        c.drawPath(
          Path()
            ..moveTo(4, -152)
            ..quadraticBezierTo(ctrl.dx, ctrl.dy, fin.dx, fin.dy),
          _trazo(p.tono(k1, .5), 1.1),
        );
      }
      p.bola(4, -152, 3.2, 2.4, aclarar(k1, .18));
      _visera(p, Pincelito.oscuro(k1, .75));
      // La V dorada.
      final v = Path()
        ..addPolygon(const [Offset(9, -147), Offset(13.5, -147), Offset(17, -138), Offset(20.5, -147), Offset(25, -147), Offset(19, -131.5), Offset(15, -131.5)], true);
      c.drawPath(v, _trazo(const Color(0xffffffff), 1.6));
      c.drawPath(v, Paint()..color = p.tono(k2, 1.1));
    case 'tricolor':
      c.save();
      c.clipPath(_copa);
      for (final (y, h, k) in const [(-154.0, 12.0, 0xffcf20), (-142.0, 8.0, 0x1c3fa8), (-134.0, 14.0, 0xd8202c)]) {
        c.drawRect(Rect.fromLTWH(-24, y, 58, h), Paint()..color = p.tono(k));
      }
      for (var k = 0; k < 5; k++) {
        c.drawPath(_estrella(Offset(2.0 + k * 5, -137.5 - sin(k * pi / 4) * 2), 2.3), Paint()..color = p.tono(0xffffff));
      }
      c.drawPath(_copa, Paint()..shader = Gradient.linear(const Offset(0, -152), const Offset(0, -124), const [Color(0x33ffffff), Color(0x44000000)]));
      c.restore();
      _visera(p, 0xd8202c);
    case 'pelo' || 'cinta':
      for (final (x, y) in const [(-16.0, -140.0), (-6.0, -149.0), (6.0, -151.0), (17.0, -147.0), (26.0, -138.0)]) {
        p.poli([Offset(x - 9, y + 12), Offset(x - 8, y - 10), Offset(x + 9, y + 8)], 0x8a5428, vert: true, a: 1.3, z: .9);
      }
      c.drawPath(_copa, _redondo(p, 0x8a5428));
      if (a.cabeza == 'cinta') {
        for (final d in [0.0, 6.0]) {
          final o = sin(t * 8 + d) * 3;
          p.poli([const Offset(-18, -126), Offset(-36, -128 + o + d), Offset(-38, -121 + o + d), const Offset(-17, -121)], k1);
        }
        c.drawPath(
          Path()
            ..moveTo(-18, -125)
            ..quadraticBezierTo(6, -135, 29, -129),
          _trazo(p.tono(k1, 1.1), 7),
        );
        p.caja(8, -137, 15, 9, k2, rad: 2);
      }
    case 'policia':
      p.camino(
        Path()
          ..moveTo(-21, -130)
          ..quadraticBezierTo(-40, -146, -10, -155)
          ..quadraticBezierTo(34, -164, 39, -142)
          ..quadraticBezierTo(36, -136, 30, -132)
          ..quadraticBezierTo(4, -138, -21, -130),
        k1,
        vert: true,
        a: 1.4,
        z: .8,
      );
      c.drawPath(
        Path()
          ..moveTo(-20, -126)
          ..quadraticBezierTo(6, -136, 30, -129),
        _trazo(p.tono(0x10141c), 7),
      );
      _visera(p, 0x10141c);
      c.drawPath(_estrella(const Offset(21, -144), 8), Paint()..color = p.tono(0xffd24a, 1.1));
    case 'bombero':
      _domo(p, k1);
      p.camino(
        Path()
          ..moveTo(-34, -116)
          ..quadraticBezierTo(-12, -134, 10, -132)
          ..quadraticBezierTo(36, -133, 48, -123)
          ..quadraticBezierTo(20, -127, 4, -125)
          ..quadraticBezierTo(-14, -122, -34, -116),
        Pincelito.oscuro(k1, .85),
        vert: true,
        a: 1.4,
        z: .7,
      );
      c.drawPath(
        Path()
          ..moveTo(-18, -138)
          ..quadraticBezierTo(0, -164, 24, -150),
        _trazo(p.tono(aclarar(k1, .25)), 4),
      );
      p.poli(const [Offset(15, -153), Offset(29, -151), Offset(30, -139), Offset(22, -132), Offset(14, -140)], 0xffd24a, vert: true);
    case 'casco':
      _domo(p, k1);
      c.drawPath(
        Path()
          ..moveTo(-12, -128)
          ..quadraticBezierTo(-10, -156, 6, -157)
          ..quadraticBezierTo(18, -152, 18, -132),
        _trazo(p.tono(k1, .72), 2.4),
      );
      _visera(p, Pincelito.oscuro(k1, .9));
    case 'militar':
      _domo(p, k1);
      _manchas(p, k1, const [(-12, -138), (2, -149), (14, -140), (-2, -135), (25, -145)], 7);
      c.drawPath(
        Path()
          ..moveTo(-25, -121)
          ..quadraticBezierTo(6, -134, 35, -126),
        _trazo(p.tono(k1, .6), 4),
      );
      p.linea(const Offset(-10, -122), const Offset(4, -90), 2.4, p.tono(0x3a3020));
    case 'cirujano':
      _domo(p, k1);
      c.drawPath(
        Path()
          ..moveTo(-22, -123)
          ..quadraticBezierTo(6, -134, 32, -127),
        _trazo(p.tono(k2), 5),
      );
    case 'llanero':
      p.camino(
        Path()
          ..moveTo(-15, -128)
          ..quadraticBezierTo(-14, -160, -4, -160)
          ..quadraticBezierTo(6, -153, 16, -160)
          ..quadraticBezierTo(26, -158, 27, -130)
          ..close(),
        k1,
        a: 1.25,
        z: .8,
      );
      p.camino(
        Path()
          ..moveTo(-46, -134)
          ..quadraticBezierTo(-20, -122, 6, -124)
          ..quadraticBezierTo(34, -122, 58, -136)
          ..quadraticBezierTo(34, -134, 6, -137)
          ..quadraticBezierTo(-20, -135, -46, -134),
        k1,
        vert: true,
        a: 1.3,
        z: .7,
      );
      c.drawPath(
        Path()
          ..moveTo(-14, -138)
          ..quadraticBezierTo(6, -142, 26, -139),
        _trazo(p.tono(k2), 5),
      );
    case 'turbante':
      final b = Path()
        ..moveTo(-23, -120)
        ..cubicTo(-36, -158, -6, -168, 6, -167)
        ..cubicTo(28, -166, 44, -146, 33, -125)
        ..quadraticBezierTo(6, -134, -23, -120);
      c.drawPath(b, _redondo(p, k1));
      c.save();
      c.clipPath(b);
      for (var k = 0; k < 5; k++) {
        c.drawPath(
          Path()
            ..moveTo(-34, -126.0 - k * 9)
            ..quadraticBezierTo(4, -136.0 - k * 8, 42, -150.0 - k * 7),
          _trazo(p.tono(k1, .6), 2),
        );
      }
      c.restore();
      p.camino(
        Path()
          ..moveTo(16, -150)
          ..quadraticBezierTo(10, -172, 22, -180)
          ..quadraticBezierTo(28, -164, 18, -150),
        aclarar(k2, .6),
      );
      p.poli(const [Offset(16, -152), Offset(22, -145), Offset(16, -134), Offset(10, -145)], k2, vert: true, a: 1.4);
    case 'vikingo':
      for (final s in [-1, 1]) {
        p.camino(
          Path()
            ..moveTo(6.0 + s * 22, -138)
            ..quadraticBezierTo(6.0 + s * 46, -140, 6.0 + s * 44, -172)
            ..quadraticBezierTo(6.0 + s * 36, -152, 6.0 + s * 20, -152)
            ..close(),
          0xf4ead0,
          vert: true,
          a: 1.15,
          z: .75,
        );
      }
      _domo(p, k1);
      c.drawPath(
        Path()
          ..moveTo(-23, -123)
          ..quadraticBezierTo(6, -134, 33, -128),
        _trazo(p.tono(k2), 7),
      );
      p.linea(const Offset(8, -157), const Offset(9, -132), 5, p.tono(k2));
      for (final (x, y) in const [(-16.0, -125.0), (-4.0, -128.0), (18.0, -130.0), (28.0, -129.0)]) {
        c.drawCircle(Offset(x, y), 1.7, Paint()..color = p.tono(Pincelito.oscuro(k2, .6)));
      }
    case 'kabuto':
      // Cubrenuca, domo, visera y medialuna dorada.
      for (var k = 0; k < 4; k++) {
        p.poli(
          [Offset(-18.0 - k * 4, -126.0 + k * 7), Offset(-6, -126.0 + k * 7), Offset(-6, -118.0 + k * 7), Offset(-22.0 - k * 4, -118.0 + k * 7)],
          k.isEven ? k1 : Pincelito.oscuro(k1, .75),
          vert: true,
        );
        p.linea(Offset(-21.0 - k * 4, -119.0 + k * 7), Offset(-7, -119.0 + k * 7), 1.2, p.tono(k2));
      }
      _domo(p, k1);
      for (final (x, y) in const [(-14.0, -126.0), (0.0, -131.0), (14.0, -132.0)]) {
        c.drawPath(
          Path()
            ..moveTo(5, -158)
            ..quadraticBezierTo(x - 1, -150, x, y),
          _trazo(p.tono(k2, .9), 1.4),
        );
      }
      _visera(p, Pincelito.oscuro(k1, .7));
      p.camino(
        Path()
          ..moveTo(20, -136)
          ..cubicTo(2, -146, 0, -164, 4, -178)
          ..cubicTo(8, -162, 14, -152, 21, -148)
          ..cubicTo(30, -154, 38, -164, 42, -178)
          ..cubicTo(46, -160, 38, -142, 20, -136),
        k2,
        vert: true,
        a: 1.35,
        z: .85,
      );
      p.bola(20, -141, 4, 4, 0xd8202c);
    case 'caballero':
      final o = sin(t * 7) * 4;
      p.camino(
        Path()
          ..moveTo(4, -156)
          ..cubicTo(-2, -180, -30, -178, -44, -152 + o)
          ..cubicTo(-30, -158, -18, -156, -8, -148)
          ..close(),
        k2,
        a: 1.25,
        z: .75,
      );
      // Protege la oreja y la nuca; la cara queda descubierta.
      p.camino(
        Path()
          ..moveTo(-23, -126)
          ..quadraticBezierTo(-27, -102, -12, -90)
          ..quadraticBezierTo(0, -90, 4, -96)
          ..quadraticBezierTo(-4, -108, 0, -126)
          ..close(),
        k1,
        a: .75,
        z: 1.2,
      );
      _domo(p, k1);
      p.camino(
        Path()
          ..moveTo(-8, -136)
          ..quadraticBezierTo(20, -150, 44, -136)
          ..quadraticBezierTo(40, -128, 32, -126)
          ..quadraticBezierTo(8, -133, -8, -136),
        aclarar(k1, .25),
        vert: true,
        a: 1.2,
        z: .7,
      );
      for (final x in [12.0, 20.0, 28.0]) {
        p.linea(Offset(x, -139), Offset(x + 1, -133), 2, p.tono(0x30343c));
      }
      c.drawCircle(const Offset(-6, -132), 4, Paint()..color = p.tono(Pincelito.oscuro(k1, .6)));
    case 'kasa':
      p.camino(
        Path()
          ..moveTo(-44, -122)
          ..quadraticBezierTo(-8, -150, 5, -168)
          ..quadraticBezierTo(18, -150, 56, -126)
          ..quadraticBezierTo(6, -136, -44, -122),
        k1,
        vert: true,
        a: 1.2,
        z: .75,
      );
      for (final x in [-26.0, -8.0, 10.0, 28.0, 42.0]) {
        p.linea(const Offset(5, -166), Offset(x, -129 + (x - 6).abs() * .08), 1.1, p.tono(k1, .62));
      }
      p.linea(const Offset(-30, -124), const Offset(-34, -106), 2.4, p.tono(k2));
  }
}

// ---------------------------------------------------------------- Poderes

/// Colores de cada elemento: centro, medio y brillo.
const coloresElemento = {
  Elemento.rayo: (Color(0xfffffce0), Color(0xffffc820), Color(0x66ffe080)),
  Elemento.fuego: (Color(0xfffff2a0), Color(0xffff7a18), Color(0x77ff6a20)),
  Elemento.agua: (Color(0xffe8faff), Color(0xff38a8f0), Color(0x6650b8ff)),
  Elemento.tierra: (Color(0xffe8d0a0), Color(0xff9a6a38), Color(0x44d0a060)),
};

/// Un disparo volando hacia la derecha, con la punta cerca de (0,0).
void dibujarDisparo(Canvas c, Elemento e, double t) {
  final (k0, k1, k2) = coloresElemento[e]!;
  switch (e) {
    case Elemento.rayo:
      // Relámpago corto y recto, como el del ícono.
      final rayo = Path()
        ..addPolygon(const [
          Offset(18, 0), Offset(-20, -11), Offset(-16, -3), Offset(-52, -8), Offset(-49, -2), Offset(-92, 0), //
          Offset(-40, 8), Offset(-43, 2), Offset(-6, 9), Offset(-9, 3),
        ], true);
      c.drawPath(rayo, _trazo(const Color(0x55ffd840), 8));
      c.drawPath(rayo, _trazo(k1, 3));
      c.drawPath(rayo, Paint()..color = k0);
    case Elemento.fuego:
      for (final (r, k) in [(1.0, k2), (.82, k1), (.5, const Color(0xffffc030)), (.28, k0)]) {
        final l = 74 * r + sin(t * 40 + r * 9) * 6, h = 19 * r;
        c.drawPath(
          Path()
            ..moveTo(18 * r, 0)
            ..quadraticBezierTo(14 * r, -h, -8, -h)
            ..quadraticBezierTo(-l * .5, -h * .9, -l, -4 + sin(t * 30) * 5 * r)
            ..quadraticBezierTo(-l * .6, 0, -l * .8, 7 * r)
            ..quadraticBezierTo(-l * .4, h * .9, -8, h)
            ..quadraticBezierTo(14 * r, h, 18 * r, 0),
          Paint()..color = k,
        );
      }
    case Elemento.agua:
      final gota = Path()
        ..moveTo(20, 0)
        ..cubicTo(18, -16, -8, -18, -24, -9)
        ..quadraticBezierTo(-44, -3 + sin(t * 24) * 3, -70, 0)
        ..quadraticBezierTo(-44, 5 + sin(t * 24 + 2) * 3, -24, 9)
        ..cubicTo(-8, 18, 18, 16, 20, 0);
      c.drawPath(gota, Paint()..shader = Gradient.linear(const Offset(20, 0), const Offset(-70, 0), [k0, k1, k1.withValues(alpha: .25)], const [0, .35, 1]));
      c.drawPath(gota, _trazo(const Color(0xccf0fbff), 1.8));
      c.drawOval(const Rect.fromLTWH(-6, -11, 15, 6), Paint()..color = const Color(0xddffffff));
      for (final (i, x) in const [(0, -50.0), (1, -62.0), (2, -80.0)]) {
        c.drawCircle(Offset(x, sin(t * 20 + i * 2) * 9), 3.4 - i * .7, Paint()..color = k1.withValues(alpha: .8));
      }
    case Elemento.tierra:
      for (var i = 0; i < 5; i++) {
        c.drawCircle(Offset(-18.0 - i * 13, sin(t * 18 + i * 2.2) * 6), 14 - i * 2.2, Paint()..color = k1.withValues(alpha: .6 - i * .1));
      }
      c.drawCircle(Offset.zero, 25, _trazo(k0, 3));
      dibujarPiedra(Pincel(c, 1), 24, t * 12);
  }
}
