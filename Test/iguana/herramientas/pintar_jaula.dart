// Pinta los dibujos de La Jaula (ver lib/boxeo/jaula.dart): los galpones, la gente, la malla y la lona.
part of 'pintar_calle.dart';

Future<Image> pintarJaula() {
  _azar = Random(29);
  return _pintar(planoJaula, planoJaula.zonas.values, {
    'jLona': _jLona,
    'jPiso': _jPiso,
    'jMuroA': (c, w, h) => _jGalpon(c, w, h, 0),
    'jMuroB': (c, w, h) => _jGalpon(c, w, h, 1),
    'jMuroC': (c, w, h) => _jGalpon(c, w, h, 2),
    'jMuroD': (c, w, h) => _jGalpon(c, w, h, 3),
    'jMalla': (c, w, h) => _jMalla(c, w, h, false),
    'jPuerta': (c, w, h) => _jMalla(c, w, h, true),
    'jCartel': _jCartel,
    'jGenteA': _jGente,
    'jGenteB': _jGente,
    'jGenteC': _jGente,
    'jCarro': _jCarro,
    'jBarril': _jBarril,
    'jCauchos': _jCauchos,
    'jTorre': _jTorre,
    'jCielo': _jCielo,
  });
}

/// Unas letras centradas en [o], de [alto] m. [borde]: un contorno de otro color, como en los grafitis.
void _letras(Canvas c, String s, Offset o, double alto, int color, {double giro = 0, int? borde, String letra = 'Spray', BlendMode? modo, double estira = 1}) {
  const pt = 60.0;
  Paragraph arma(Paint p) =>
      (ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: pt))
            ..pushStyle(TextStyle(foreground: p, fontFamily: letra, fontWeight: FontWeight.w900))
            ..addText(s))
          .build()
        ..layout(const ParagraphConstraints(width: 4000));
  final k = alto / pt;
  c
    ..save()
    ..translate(o.dx, o.dy)
    ..rotate(giro)
    ..scale(k * estira, k);
  for (final p in [
    if (borde != null)
      Paint()
        ..color = Color(borde)
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 11,
    Paint()
      ..color = Color(color)
      ..blendMode = modo ?? BlendMode.srcOver,
  ]) {
    final q = arma(p);
    c.drawParagraph(q, Offset(-2000, -q.height / 2));
    q.dispose();
  }
  c.restore();
}

/// Un charco de luz sobre lo ya pintado.
void _luzEn(Canvas c, Offset o, double r, int color, double alfa, {double alto = 1}) {
  c
    ..save()
    ..translate(o.dx, o.dy)
    ..scale(1, alto)
    ..drawCircle(
      Offset.zero,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(Offset.zero, r, [Color(color).withValues(alpha: alfa), Color(color).withValues(alpha: alfa * .35), Color(color).withValues(alpha: 0)], const [0, .5, 1]),
    )
    ..restore();
}

// --- El piso y la lona ------------------------------------------------------------------------------

void _jPiso(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff3b3a3d));
  _manchas(c, z, 60, 0xff1a1a1e, 1.1, alfa: .30);
  _manchas(c, z, 40, 0xff66605a, .9, alfa: .16);
  _grano(c, z, 22000, .016, .22);
  // Las juntas de las placas de concreto, y las grietas.
  for (final k in const [2.0, 6.0]) {
    c
      ..drawLine(Offset(k, 0), Offset(k, h), _raya(0xcc161518, .035))
      ..drawLine(Offset(0, k), Offset(w, k), _raya(0xcc161518, .035));
  }
  for (final (x, y, a, l) in const [(.4, 3.1, .3, 4.0), (5.0, .6, 1.5, 4.5), (6.8, 6.9, 3.6, 4.0)]) {
    _grieta(c, Offset(x, y), a, l, .024, 0xdd141316, ramas: 3);
  }
  // Charcos con el reflejo de las luces.
  for (final (x, y, r) in const [(1.1, 6.6, .8), (6.7, 2.6, 1.0), (4.0, 4.6, .5)]) {
    final o = Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r * 1.1);
    c
      ..drawOval(o, _p(0xff17191f, .03))
      ..drawOval(o.deflate(r * .28).shift(Offset(r * .15, 0)), _p(0x44a08860, .10));
  }
}

Path _octagono(Offset o, double lado) => Path()..addPolygon([for (var i = 0; i < 8; i++) o + Offset(sin((i + .5) * pi / 4), cos((i + .5) * pi / 4)) * (lado / cos(pi / 8))], true);

/// La lona vieja de la jaula: remendada, con el logo gastado y manchas de peleas de antes.
void _jLona(Canvas c, double w, double h) {
  final o = Offset(w / 2, h / 2), todo = _octagono(o, 3.62), z = _b(0, 0, w, h);
  c
    ..drawPath(todo, _p(0xff17171a))
    ..save()
    ..clipPath(_octagono(o, 3.30))
    ..drawRect(z, Paint()..shader = Gradient.radial(o, 3.7, const [Color(0xffb2a994), Color(0xff968d7b), Color(0xff6b6458)], const [0, .55, 1]));
  _manchas(c, z, 70, 0xff4c4234, .7, alfa: .20);
  _manchas(c, z, 40, 0xffd8d0bc, .6, alfa: .16);
  // Los paños cosidos y los remiendos de cinta.
  for (final x in const [1.25, 3.7, 6.15]) {
    c
      ..drawLine(Offset(x, 0), Offset(x, h), _raya(0x553a3228, .03))
      ..drawLine(Offset(x + .03, 0), Offset(x + .03, h), _raya(0x33fff6e0, .012));
  }
  for (final (x, y, l, a) in const [(1.9, 2.1, .7, .4), (5.5, 4.9, .9, -.3), (3.2, 6.1, .6, 1.2), (5.2, 1.6, .5, 2.0)]) {
    c
      ..save()
      ..translate(x, y)
      ..rotate(a)
      ..drawRect(Rect.fromCenter(center: Offset.zero, width: l, height: .13), _p(0xdd55565a))
      ..drawRect(Rect.fromCenter(center: const Offset(.02, .05), width: l, height: .13), _p(0xcc6a6b70))
      ..restore();
  }
  // El logo y el aro, pintados con aerosol y gastados.
  c.saveLayer(z, Paint());
  c.drawCircle(o, 1.32, _raya(0xd0941a1a, .10));
  _letras(c, 'TOTAL', o + const Offset(0, -.36), .62, 0xd8221c1a, letra: 'Segoe UI');
  _letras(c, 'BOXING', o + const Offset(0, .30), .62, 0xd8221c1a, letra: 'Segoe UI');
  _letras(c, 'SIN REGLAS', o + const Offset(0, 2.05), .40, 0xc8941a1a, giro: -.05);
  _letras(c, 'SIN REGLAS', o + const Offset(0, -2.05), .40, 0xc8941a1a, giro: pi - .05);
  for (var i = 0; i < 6500; i++) {
    c.drawCircle(o + Offset(_r(-2.4, 2.4), _r(-2.5, 2.5)), _r(.006, .026), Paint()..blendMode = BlendMode.clear);
  }
  for (var i = 0; i < 90; i++) {
    final q = o + Offset(_r(-2, 2), _r(-2.2, 2.2)), a = _r(0, pi);
    c.drawLine(
      q,
      q + Offset(cos(a), sin(a)) * _r(.1, .7),
      Paint()
        ..blendMode = BlendMode.clear
        ..strokeWidth = _r(.006, .022),
    );
  }
  c.restore();
  // Sangre vieja, ya marrón: gotas y arrastres.
  for (final (x, y, r) in const [(2.5, 3.0, .20), (4.9, 3.4, .15), (3.9, 5.2, .24), (2.0, 5.0, .12), (5.6, 2.6, .13)]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r * 1.4), _p(0x885a1512, .025));
    for (var i = 0; i < 14; i++) {
      final a = _r(0, 2 * pi), l = r * _r(1, 3.4);
      c.drawCircle(Offset(x, y) + Offset(cos(a), sin(a)) * l, _r(.008, .034), _p(0x995a1512));
    }
    c.drawLine(Offset(x, y), Offset(x, y) + Offset(_r(-.6, .6), _r(-.6, .6)), _raya(0x445a1512, r * .7));
  }
  for (var i = 0; i < 220; i++) {
    final q = Offset(_r(.5, w - .5), _r(.5, h - .5)), a = _r(0, pi);
    c.drawLine(q, q + Offset(cos(a), sin(a)) * _r(.08, .5), _raya(_azar.nextBool() ? 0x22000000 : 0x22fff4e0, _r(.01, .035)));
  }
  c.restore();
  // El borde acolchado, al pie de la malla.
  c
    ..drawPath(_octagono(o, 3.30), _raya(0xff0d0d0f, .05))
    ..drawPath(_octagono(o, 3.46), _raya(0xff3a1214, .20))
    ..drawPath(_octagono(o, 3.42), _raya(0x557a2a2a, .05));
}

// --- La malla ---------------------------------------------------------------------------------------

/// Un lado de la jaula: el marco de tubos, la malla de alambre y el acolchado de abajo. [puerta]: la entrada,
/// con su cadena.
void _jMalla(Canvas c, double w, double h, bool puerta) {
  const paso = .15;
  final alambre = _b(.05, .10, w - .05, h - .02);
  c
    ..save()
    ..clipRect(alambre);
  for (var x = -h; x < w; x += paso) {
    for (final (dx, k, g) in const [(.007, 0x88101216, .013), (.0, 0xc08d939c, .0095)]) {
      c
        ..drawLine(Offset(x + dx, 0), Offset(x + dx + h, h), _raya(k, g))
        ..drawLine(Offset(x + dx + h, 0), Offset(x + dx, h), _raya(k, g));
    }
  }
  // Óxido, a trechos: solo sobre el alambre.
  for (var i = 0; i < 26; i++) {
    c.drawOval(
      Rect.fromCenter(center: Offset(_r(0, w), _r(0, h)), width: _r(.2, .8), height: _r(.2, 1)),
      Paint()
        ..blendMode = BlendMode.srcATop
        ..color = const Color(0xff7a4a2c).withValues(alpha: _r(.08, .38))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, .10),
    );
  }
  c.restore();
  void tubo(Rect z, {bool parado = false}) => c.drawRect(z, parado ? _cruza(z, const [0xff3c4048, 0xffb9bec8, 0xff4a4e56]) : _baja(z, const [0xffc2c7d0, 0xff7c818a, 0xff34373e]));
  // Los tubos: medio poste en cada orilla, uno a media altura y el de arriba, forrado.
  tubo(_b(0, 0, .055, h), parado: true);
  tubo(_b(w - .055, 0, w, h), parado: true);
  tubo(_b(0, 1.72, w, 1.765));
  final arriba = _b(0, 0, w, .15);
  c.drawRect(arriba, _baja(arriba, const [0xffc22a26, 0xff8c1616, 0xff4a0a0c]));
  for (var x = .18; x < w; x += .40) {
    c.drawRect(_b(x, 0, x + .05, .15), _p(0x99181012));
  }
  // El acolchado de abajo, con la cinta de peligro.
  final pie = _b(0, h - .30, w, h);
  c
    ..drawRect(pie, _baja(pie, const [0xff2e2f35, 0xff1b1c20, 0xff0e0e11]))
    ..save()
    ..clipRect(_b(0, h - .30, w, h - .235));
  for (var x = -.2; x < w + .2; x += .16) {
    c.drawPath(
      Path()..addPolygon([Offset(x, h - .23), Offset(x + .08, h - .23), Offset(x + .15, h - .31), Offset(x + .07, h - .31)], true),
      _p(0xffd2a21c),
    );
  }
  c.restore();
  if (puerta) {
    // La puerta: su propio marco, y la cadena con el candado.
    tubo(_b(.62, .55, .68, h - .3), parado: true);
    tubo(_b(w - .68, .55, w - .62, h - .3), parado: true);
    tubo(_b(.62, .55, w - .62, .61));
    for (var i = 0; i < 9; i++) {
      c.drawOval(Rect.fromCenter(center: Offset(w - .84 + i * .045, 1.95 + .05 * sin(i / 8 * pi)), width: .055, height: .034), _raya(0xffc6cad2, .012));
    }
    c
      ..drawRRect(RRect.fromRectAndRadius(_b(w - .71, 2.0, w - .60, 2.11), const Radius.circular(.015)), _p(0xffc09a3a))
      ..drawArc(_b(w - .69, 1.94, w - .62, 2.06), pi, pi, false, _raya(0xffd8dce2, .016));
  }
}

/// Un cartel de lata, para amarrarlo al alambre.
void _jCartel(Canvas c, double w, double h) {
  final z = _b(.05, .07, w - .05, h - .07);
  c
    ..translate(w / 2, h / 2)
    ..rotate(-.04)
    ..translate(-w / 2, -h / 2)
    ..drawRect(z, _baja(z, const [0xffc8a632, 0xff96701a]))
    ..drawRect(z.deflate(.03), _raya(0xff1a1612, .018));
  _letras(c, 'PELIGRO', z.center + const Offset(0, -.09), .22, 0xff1a1612, letra: 'Segoe UI');
  _letras(c, 'NO SALES HASTA QUE CAIGA UNO', z.center + const Offset(0, .12), .066, 0xff1a1612, letra: 'Segoe UI');
  _chorreras(c, z.left, z.right, z.top + .02, .3, 8, 0xff6a3a1c);
}

// --- Los galpones -----------------------------------------------------------------------------------

void _jGalpon(Canvas c, double w, double h, int cual) {
  final z = _b(0, 0, w, h);
  double y(double a) => h - a;
  if (cual.isEven) {
    // Ladrillo ennegrecido.
    _ladrillos(c, Path()..addRect(z), cual == 0 ? 0xff5c3a30 : 0xff54463e, 0xff241c1a, w: .30, h: .10);
  } else {
    // Láminas de zinc oxidadas.
    c.drawRect(z, _p(cual == 1 ? 0xff3f4a50 : 0xff4a423c));
    for (var x = 0.0; x < w; x += .16) {
      final r = _b(x, 0, x + .16, h);
      c.drawRect(r, _cruza(r, const [0x55000000, 0x2affffff, 0x44000000]));
    }
    _chorreras(c, 0, w, 0, 4.5, 60, 0xff7a4422);
  }
  _manchas(c, z, 40, 0xff0c0c12, 1.2, alfa: .40);
  _chorreras(c, 0, w, .2, 3, 40, 0xff0c0a0c);
  // El borde del techo.
  c
    ..drawRect(_b(0, 0, w, .22), _p(0xff17171c))
    ..drawRect(_b(0, .22, w, .27), _p(0x66808088));
  // Ventanas altas de vidrios rotos, alguna con luz adentro.
  for (var i = 0; i < 4; i++) {
    final v = _b(.7 + i * 2.6, y(5.7), 2.5 + i * 2.6, y(4.5)), prende = (i + cual) % 3 == 1;
    c.drawRect(v, _p(prende ? 0xffb8822e : 0xff0b0d14));
    if (prende) _luzEn(c, v.center, 1.5, 0xffd08a30, .35);
    for (var a = 0; a < 6; a++) {
      for (var b = 0; b < 4; b++) {
        final q = _b(v.left + a * .3, v.top + b * .3, v.left + a * .3 + .27, v.top + b * .3 + .27);
        if (_azar.nextDouble() < .35) {
          c.drawPath(Path()..addPolygon([q.topLeft, q.topRight, Offset(q.right - .1, q.center.dy), q.bottomLeft], true), _p(prende ? 0xff5c3c12 : 0xff04050a));
        } else {
          c.drawRect(q, _baja(q, prende ? const [0x55fff0c0, 0x22ffb040] : const [0x445a6a88, 0x222a3448]));
        }
      }
    }
    for (var a = 0; a <= 6; a++) {
      c.drawLine(Offset(v.left + a * .3, v.top), Offset(v.left + a * .3, v.bottom), _raya(0xff1a1a1e, .035));
    }
    for (var b = 0; b <= 4; b++) {
      c.drawLine(Offset(v.left, v.top + b * .3), Offset(v.right, v.top + b * .3), _raya(0xff1a1a1e, .035));
    }
  }
  // Un portón de enrollar, a medio abrir, con la luz saliendo por debajo.
  final p = cual.isEven ? _b(6.3, y(3.5), 9.9, h) : _b(1.0, y(3.6), 4.4, h);
  c
    ..drawRect(p.inflate(.12), _p(0xff121216))
    ..drawRect(p, _p(0xff43484e));
  for (var a = p.top; a < p.bottom; a += .15) {
    final r = _b(p.left, a, p.right, a + .15);
    c.drawRect(r, _baja(r, const [0x33ffffff, 0x00000000, 0x77000000]));
  }
  if (cual == 0 || cual == 3) {
    final hueco = _b(p.left, y(.75), p.right, h);
    c.drawRect(hueco, _baja(hueco, const [0xff3a1c08, 0xffd07a24]));
    _luzEn(c, Offset(p.center.dx, h), 2.6, 0xffff9a30, .45, alto: .5);
  }
  _manchas(c, p, 14, 0xff2a1a10, .7, alfa: .35);
  // Los grafitis.
  void raya(String s, Offset o, double alto, int color, int borde, double giro) {
    _letras(c, s, o + const Offset(.05, .06), alto, 0xaa000000, giro: giro);
    _letras(c, s, o, alto, color, giro: giro, borde: borde);
    for (var i = 0; i < 5; i++) {
      final x = o.dx + _r(-1, 1) * s.length * alto * .22, z = _b(x, o.dy + alto * .2, x + .03, o.dy + alto * _r(.5, 1));
      c.drawRect(z, _baja(z, [borde, borde & 0x00ffffff]));
    }
  }

  switch (cual) {
    case 0:
      raya('LA JAULA', Offset(3.1, y(2.55)), 1.15, 0xffe8402c, 0xff120c10, -.06);
      raya('nadie sale', Offset(2.9, y(1.45)), .5, 0xffe8e4d8, 0xff181418, .03);
      raya('X', Offset(p.center.dx, y(2.1)), 1.5, 0xccd8d4c8, 0x00000000, .1);
    case 1:
      raya('BARRIO', Offset(7.7, y(2.7)), 1.1, 0xff35c0c8, 0xff0a1418, .05);
      raya('KO', Offset(p.center.dx, y(2.0)), 1.5, 0xffe8b42c, 0xff14100a, -.08);
      raya('24-7', Offset(8.6, y(1.4)), .5, 0xffe85a9c, 0xff180c14, -.05);
    case 2:
      raya('REY', Offset(1.7, y(2.7)), 1.25, 0xff8ad03a, 0xff0c140a, -.10);
      raya('de la calle', Offset(3.6, y(1.6)), .62, 0xffeae6da, 0xff141214, .04);
      raya('VS', Offset(p.center.dx, y(2.2)), 1.4, 0xffd8342c, 0xff120a0a, .06);
    default:
      raya('PELEA', Offset(7.6, y(2.75)), 1.15, 0xffa45ae0, 0xff100a18, .04);
      raya('o corre', Offset(8.3, y(1.7)), .65, 0xffe8c23c, 0xff14100a, -.06);
      raya('TB', Offset(p.center.dx, y(2.4)), 1.3, 0xffe8e4d8, 0xff141214, -.05);
  }
  // Un tubo que baja y una lámpara sobre el portón, con su charco de luz.
  final tubo = _b(5.35, .27, 5.50, h);
  c
    ..drawRect(tubo.shift(const Offset(.06, 0)), _p(0x77000000, .03))
    ..drawRect(tubo, _cruza(tubo, const [0xff2a2c30, 0xff6c7078, 0xff24262a]));
  final foco = Offset(p.center.dx, p.top - .35);
  c.drawRect(Rect.fromCenter(center: foco, width: .5, height: .14), _p(0xff1c1c20));
  // De noche: todo más oscuro abajo de nada, y claro donde pega la lámpara.
  c.drawRect(
    z,
    Paint()
      ..blendMode = BlendMode.multiply
      ..shader = Gradient.linear(Offset.zero, Offset(0, h), const [Color(0xff4c4e68), Color(0xff8a8494), Color(0xffb0a498)], const [0, .5, 1]),
  );
  _luzEn(c, foco + const Offset(0, .1), 2.4, 0xffffc070, .42);
  c.drawRect(Rect.fromCenter(center: foco + const Offset(0, .08), width: .4, height: .06), _p(0xfffff0d0));
  final pie = _b(0, h - .5, w, h);
  c.drawRect(pie, _baja(pie, const [0x00000000, 0xbb060608]));
}

// --- La gente ---------------------------------------------------------------------------------------

/// Una fila de gente apretada contra la jaula: brazos arriba, teléfonos grabando y billetes en la mano. La luz
/// les llega de la pelea; por detrás se pierden en lo oscuro.
void _jGente(Canvas c, double w, double h) {
  const pieles = [0xffc89070, 0xffa87050, 0xff7c4e36, 0xffd8a888, 0xff5e3a28];
  const ropas = [0xff7a2a2a, 0xff2c3c5c, 0xff3a3a40, 0xff56603a, 0xff8a7a5a, 0xff22242a, 0xff5a3060, 0xffa0a0a4, 0xff2a5a58, 0xff9a5a24];
  const pelos = [0xff15100e, 0xff1e1613, 0xff2c1c12, 0xff0e0c0c];
  void uno(double x, double alto, double luz) {
    int k(int color) => Color.lerp(const Color(0xff07070c), Color(color), luz)!.toARGB32();
    final piel = pieles[_azar.nextInt(pieles.length)], ropa = ropas[_azar.nextInt(ropas.length)], cy = h - alto, hombro = _r(.215, .27);
    final torso = Path()
      ..moveTo(x - hombro, h)
      ..lineTo(x - hombro, cy + .44)
      ..quadraticBezierTo(x - hombro, cy + .31, x - .09, cy + .27)
      ..lineTo(x + .09, cy + .27)
      ..quadraticBezierTo(x + hombro, cy + .31, x + hombro, cy + .44)
      ..lineTo(x + hombro, h)
      ..close();
    final z = _b(x - hombro, cy + .25, x + hombro, h);
    c
      ..drawPath(torso.shift(const Offset(.03, .01)), _p(0x99000000, .03))
      ..drawPath(torso, _baja(z, [k(ropa), k(_tono(ropa, .55)), k(_tono(ropa, .30))]));
    // Una franja, un número o la cremallera.
    switch (_azar.nextInt(5)) {
      case 0:
        c.drawRect(_b(x - hombro, cy + .58, x + hombro, cy + .68), _p(k(0xffc8c4ba)));
      case 1:
        _letras(c, '${_azar.nextInt(89) + 10}', Offset(x, cy + .62), .26, k(0xffd8d4c8), letra: 'Segoe UI');
      case 2:
        c.drawLine(Offset(x, cy + .30), Offset(x, h), _raya(k(0xff0c0c10), .016));
    }
    // Los brazos: abajo, arriba con el puño, grabando o con billetes.
    void brazo(double l, Offset codo, Offset mano, {bool manga = true}) {
      final desde = Offset(x + l * (hombro - .05), cy + .42);
      c
        ..drawPath(
          Path()
            ..moveTo(desde.dx, desde.dy)
            ..lineTo(codo.dx, codo.dy),
          _raya(k(manga ? _tono(ropa, .85) : piel), .125)..strokeCap = StrokeCap.round,
        )
        ..drawPath(
          Path()
            ..moveTo(codo.dx, codo.dy)
            ..lineTo(mano.dx, mano.dy),
          _raya(k(_tono(piel, .85)), .085)..strokeCap = StrokeCap.round,
        )
        ..drawCircle(mano, .058, _p(k(piel)));
    }

    // La cabeza.
    final cara = Rect.fromCenter(center: Offset(x + _r(-.02, .02), cy + .14), width: .185, height: .245), pelo = pelos[_azar.nextInt(pelos.length)];
    c
      ..drawRect(_b(x - .055, cy + .2, x + .055, cy + .32), _p(k(_tono(piel, .60))))
      ..drawOval(cara, _baja(cara, [k(piel), k(_tono(piel, .78))]));
    // Los ojos en sombra, la boca (muchos gritan).
    c.drawRect(Rect.fromCenter(center: cara.center + const Offset(0, -.012), width: .125, height: .026), _p(k(_tono(piel, .42)), .008));
    final grita = _azar.nextDouble() < .55;
    c.drawOval(Rect.fromCenter(center: cara.center + const Offset(0, .066), width: .055, height: grita ? .046 : .012), _p(k(0xff2a0e0c)));
    switch (_azar.nextInt(4)) {
      case 0:
        // Gorra.
        final g = k(ropas[_azar.nextInt(ropas.length)]);
        c
          ..drawArc(Rect.fromCenter(center: cara.center + const Offset(0, -.045), width: .215, height: .20), pi, pi, true, _p(g))
          ..drawOval(Rect.fromCenter(center: cara.center + const Offset(.03, -.045), width: .23, height: .036), _p(k(0xff101014)));
      case 1:
        // Capucha.
        c.drawArc(Rect.fromCenter(center: cara.center + const Offset(0, .01), width: .25, height: .31), pi * .88, pi * 1.24, false, _raya(k(_tono(ropa, .75)), .055));
      default:
        c.drawArc(Rect.fromCenter(center: cara.center + const Offset(0, -.025), width: .20, height: .22), pi, pi, true, _p(k(pelo)));
    }
    final q = _azar.nextDouble();
    if (q < .34) {
      final l = _azar.nextBool() ? 1.0 : -1.0, codo = Offset(x + l * (hombro + .05), cy + .20), mano = Offset(x + l * (hombro - _r(-.03, .06)), cy - _r(.12, .26));
      brazo(l, codo, mano);
      if (_azar.nextDouble() < .35) {
        for (var i = 0; i < 3; i++) {
          c
            ..save()
            ..translate(mano.dx, mano.dy - .04)
            ..rotate(-.5 + i * .5)
            ..drawRect(_b(-.026, -.13, .026, 0), _p(k(0xff7aa06a)))
            ..restore();
        }
      }
    } else if (q < .56) {
      // Grabando con el teléfono.
      final mano = Offset(x + _r(-.04, .06), cy + _r(-.10, -.02));
      brazo(1, Offset(x + hombro + .04, cy + .34), mano + const Offset(.05, .02));
      final t = Rect.fromCenter(center: mano, width: .17, height: .095);
      c.drawRRect(RRect.fromRectAndRadius(t, const Radius.circular(.015)), _p(0xff0c0d12));
      final luz = t.center + const Offset(-.055, -.02);
      c.drawCircle(luz, .15, Paint()..shader = Gradient.radial(luz, .15, const [Color(0xd0eaf2ff), Color(0x40dfeaff), Color(0x00dfeaff)], const [0, .35, 1]));
      c.drawCircle(t.center + const Offset(-.055, -.02), .013, _p(0xffffffff));
    } else if (q < .72) {
      brazo(1, Offset(x + hombro + .06, cy + .22), Offset(x + hombro - .02, cy - _r(.10, .22)));
      brazo(-1, Offset(x - hombro - .06, cy + .22), Offset(x - hombro + .02, cy - _r(.10, .22)));
    }
    // El filo de luz de las torres, de un lado.
    c.drawPath(
      Path()
        ..moveTo(x + hombro - .01, h)
        ..lineTo(x + hombro - .01, cy + .44)
        ..quadraticBezierTo(x + hombro - .02, cy + .33, x + .10, cy + .285),
      _raya(0x55ffd8a0, .016),
    );
  }

  // Dos filas: la de atrás, más oscura, tapando los huecos.
  for (var x = .1; x < w; x += _r(.40, .52)) {
    uno(x, _r(1.72, 1.95), .30);
  }
  for (var x = .30; x < w - .2; x += _r(.47, .60)) {
    uno(x, _r(1.55, 1.82), .74);
  }
  final pie = _b(0, h - 1.1, w, h);
  c.drawRect(
    pie,
    Paint()
      ..blendMode = BlendMode.srcATop
      ..shader = Gradient.linear(pie.topLeft, pie.bottomLeft, const [Color(0x00040408), Color(0xe6040408)]),
  );
}

// --- Lo suelto --------------------------------------------------------------------------------------

/// Un carro viejo con los faros prendidos hacia la jaula.
void _jCarro(Canvas c, double w, double h) {
  final caja = _b(.06, .62, w - .06, 1.32);
  c
    ..drawOval(_b(.0, h - .16, w, h), _p(0xaa000000, .05))
    ..drawPath(Path()..addPolygon([const Offset(.42, .10), Offset(w - .42, .10), Offset(w - .20, .66), const Offset(.20, .66)], true), _p(0xff3a1614))
    ..drawPath(Path()..addPolygon([const Offset(.49, .17), Offset(w - .49, .17), Offset(w - .31, .60), const Offset(.31, .60)], true), _p(0xff0e1218))
    ..drawPath(Path()..addPolygon([const Offset(.60, .17), const Offset(.86, .17), const Offset(.62, .60), const Offset(.40, .60)], true), _p(0x22c8d8ff))
    ..drawRRect(RRect.fromRectAndRadius(caja, const Radius.circular(.10)), _baja(caja, const [0xff7a2420, 0xff4a1412, 0xff240a0a]))
    ..drawRect(_b(.52, .82, w - .52, 1.04), _p(0xff101114));
  for (var y = .85; y < 1.03; y += .04) {
    c.drawLine(Offset(.54, y), Offset(w - .54, y), _raya(0xff55585e, .012));
  }
  final para = _b(.02, 1.12, w - .02, 1.28);
  c.drawRect(para, _baja(para, const [0xffa8acb2, 0xff5c6066, 0xff2a2c30]));
  _letras(c, 'TB 024', Offset(w / 2, 1.20), .11, 0xff1a1a1e, letra: 'Segoe UI');
  for (final l in const [-1, 1]) {
    c
      ..drawRect(Rect.fromCenter(center: Offset(w / 2 + l * .72, 1.42), width: .26, height: .30), _p(0xff0c0c0e))
      ..drawCircle(Offset(w / 2 + l * .72, .92), .14, _p(0xff8a8e94))
      ..drawCircle(Offset(w / 2 + l * .72, .92), .12, _p(0xfffff8e4));
  }
}

/// Un tambor de aceite con candela adentro (las llamas se dibujan en vivo).
void _jBarril(Canvas c, double w, double h) {
  final z = _b(.08, .10, w - .08, h - .06);
  c
    ..drawOval(_b(0, h - .16, w, h), _p(0xaa000000, .03))
    ..drawRect(z, _cruza(z, const [0xff20140e, 0xff7a4a2a, 0xff9a6236, 0xff4a2a18, 0xff1c100c]))
    ..drawOval(_b(.08, h - .14, w - .08, h - .01), _p(0xff24160f));
  _manchas(c, z, 22, 0xff1a0e08, .18, alfa: .55);
  for (final y in const [.36, .66]) {
    c
      ..drawLine(Offset(.07, y), Offset(w - .07, y), _raya(0xff2a180e, .035))
      ..drawLine(Offset(.07, y - .018), Offset(w - .07, y - .018), _raya(0x66e0a070, .012));
  }
  // Los huecos por donde respira, al rojo.
  for (final (x, y) in const [(.24, .50), (.42, .54), (.58, .49), (.32, .80), (.52, .82)]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: .05, height: .065), _p(0xffffa030));
    _luzEn(c, Offset(x, y), .09, 0xffff6a10, .6);
  }
  c
    ..drawOval(_b(.08, .03, w - .08, .18), _p(0xff3a2014))
    ..drawOval(_b(.12, .05, w - .12, .16), _p(0xffffb040));
}

/// Una pila de cauchos.
void _jCauchos(Canvas c, double w, double h) {
  c.drawOval(_b(0, h - .16, w, h), _p(0xaa000000, .03));
  for (var i = 0; i < 4; i++) {
    final z = _b(.10 + _r(-.05, .05), h - .30 - i * .25, w - .10 + _r(-.05, .05), h - .03 - i * .25);
    c.drawRRect(RRect.fromRectAndRadius(z, const Radius.circular(.10)), _baja(z, const [0xff3c3c42, 0xff1c1c20, 0xff0a0a0c]));
    for (var x = z.left + .08; x < z.right - .05; x += .075) {
      c.drawLine(Offset(x, z.top + .07), Offset(x + .03, z.bottom - .07), _raya(0xff08080a, .018));
    }
    if (i == 3) c.drawOval(_b(z.left + .25, z.top + .01, z.right - .25, z.top + .09), _p(0xff060608));
  }
}

/// Una torre de reflectores, armada con tubos.
void _jTorre(Canvas c, double w, double h) {
  for (final x in const [.72, 1.18]) {
    c.drawLine(Offset(x, .9), Offset(x, h), _raya(0xff4a4d54, .07));
  }
  for (var y = 1.1; y < h - .4; y += .55) {
    c
      ..drawLine(Offset(.72, y), Offset(1.18, y + .55), _raya(0xff3a3c42, .04))
      ..drawLine(Offset(.72, y), Offset(1.18, y), _raya(0xff3a3c42, .04));
  }
  c.drawRect(_b(.06, .08, w - .06, 1.0), _p(0xff1c1d22));
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 2; j++) {
      final z = _b(.13 + i * .56, .14 + j * .42, .63 + i * .56, .52 + j * .42);
      c.drawRect(z, Paint()..shader = Gradient.radial(z.center, .34, const [Color(0xffffffff), Color(0xffffe8b0), Color(0xffa88a50)], const [0, .55, 1]));
    }
  }
}

/// La noche: el resplandor de la ciudad abajo, nubes bajas y pocas estrellas.
void _jCielo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff05070f, 0xff0a0e1c, 0xff181a2a, 0xff3a2c30], const [0, .45, .75, 1]));
  for (var i = 0; i < 130; i++) {
    c.drawCircle(Offset(_r(0, w), _r(h * .14, h * .75)), _r(.03, .09), _p(0xffffffff)..color = const Color(0xffdfe6ff).withValues(alpha: _r(.15, .8)));
  }
  for (var i = 0; i < 26; i++) {
    final o = Offset(_r(0, w), _r(h * .35, h * .95)), r = Rect.fromCenter(center: o, width: _r(9, 24), height: _r(.8, 2.2));
    for (final l in [-w, 0.0, w]) {
      c.drawOval(r.shift(Offset(l, 0)), _p(_azar.nextBool() ? 0x2a4a4048 : 0x33101420, .7));
    }
  }
}
