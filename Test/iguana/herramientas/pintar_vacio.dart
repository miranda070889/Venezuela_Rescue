// Pinta los dibujos de El Vacío (ver lib/boxeo/vacio.dart): el disco, la ciudad de playa y el atardecer.
part of 'pintar_calle.dart';

Future<Image> pintarVacio() {
  _azar = Random(41);
  return _pintar(planoVacio, planoVacio.zonas.values, {
    'eCielo': _eCielo,
    'eDisco': _eDisco,
    'eCanto': _eCanto,
    'eRoca': _eRoca,
    'eMar': _eMar,
    'ePlaya': _ePlaya,
    'eCuadraA': (c, w, h) => _eCuadra(c, w, h, false),
    'eCuadraB': (c, w, h) => _eCuadra(c, w, h, true),
    'eLejos': _eLejos,
    'eTorreA': (c, w, h) => _eTorre(c, w, h, 0),
    'eTorreB': (c, w, h) => _eTorre(c, w, h, 1),
    'eTorreC': (c, w, h) => _eTorre(c, w, h, 2),
    'eTorreD': (c, w, h) => _eTorre(c, w, h, 3),
    'eAzotea': _eAzotea,
    'ePalma': _ePalma,
    'eNube': _eNube,
    'eBarco': _eBarco,
    'eNoria': _eNoria,
    'eGaviota': _eGaviota,
  });
}

// --- El cielo ---------------------------------------------------------------------------------------

/// Todo alrededor de una vez: el sol en el medio (el mar) y, en las orillas, los cerros. El horizonte queda a
/// .19 del alto, contando desde abajo.
void _eCielo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h), hz = h * .808;
  c
    ..drawRect(z, _baja(z, const [0xff27386e, 0xff4a5a9c, 0xff9a7fb4, 0xffe79a90, 0xffffc48a, 0xffe8a98c, 0xffd99c8a], const [0, .22, .46, .64, .79, .83, 1]))
    // Del lado del sol, más dorado; al otro lado, más violeta.
    ..drawRect(z, _cruza(z, const [0x66504a90, 0x00504a90, 0x00ffb050, 0x44ffb050, 0x00ffb050, 0x00504a90, 0x66504a90], const [0, .26, .36, .53, .70, .78, 1]));
  _luzEn(c, Offset(w * .517, hz - 1.6), 30, 0xffff9a40, .62, alto: .34);
  _luzEn(c, Offset(w * .517, hz - 1.6), 8, 0xffffd890, .85, alto: .55);
  c.drawOval(Rect.fromCenter(center: Offset(w * .517, hz - 1.35), width: 6.4, height: 2.1), _p(0xfffff2cc, .12));
  // Nubes largas, encendidas por debajo.
  for (var i = 0; i < 70; i++) {
    final x = _r(0, w), y = _r(h * .10, h * .73), l = _r(6, 24), g = _r(.25, .85), sol = 1 - ((x / w - .517).abs() * 2.6).clamp(0.0, 1.0);
    for (var k = 0; k < 7; k++) {
      final o = Offset(x + _r(-.5, .5) * l, y + _r(-.6, .6) * g), r = Rect.fromCenter(center: o, width: l * _r(.25, .6), height: g * _r(.5, 1));
      for (final d in [-w, 0.0, w]) {
        c
          ..drawOval(r.shift(Offset(d, 0)), _p(Color.lerp(const Color(0x40584a80), const Color(0x60a05a70), sol)!.toARGB32(), .28))
          ..drawOval(r.shift(Offset(d, g * .30)).deflate(g * .1), _p(Color.lerp(const Color(0x30e0a0b0), const Color(0x90ffd080), sol)!.toARGB32(), .20));
      }
    }
  }
  // Los cerros, detrás de la ciudad: tres filas, cada una más oscura.
  for (final (alto, color, f0) in const [(3.0, 0xffa884a0, 1.3), (2.3, 0xff86708e, 4.1), (1.35, 0xff6c627c, 7.7)]) {
    for (final lado in const [0, 1]) {
      final s = Path()..moveTo(lado == 0 ? 0 : w, h);
      for (var x = 0.0; x <= w * .30; x += .4) {
        final f = 1 - x / (w * .30), y = hz + .15 - alto * pow(f, .55) * (.74 + .16 * sin(x * .23 + f0) + .10 * sin(x * .61 + f0 * 2) + .03 * sin(x * 1.9));
        s.lineTo(lado == 0 ? x : w - x, y);
      }
      s
        ..lineTo(lado == 0 ? w * .30 : w * .70, h)
        ..close();
      c.drawPath(s, _p(color, .05));
    }
  }
  // Debajo del horizonte, la bruma.
  final b = _b(0, hz - .25, w, h);
  c.drawRect(b, _baja(b, const [0x00e8a98c, 0xf0e8a98c, 0xffdba08c], const [0, .18, 1]));
}

// --- El disco ---------------------------------------------------------------------------------------

/// Concreto viejo pintado con aerosol, partido en el borde. La franja roja avisa dónde se acaba.
void _eDisco(Canvas c, double w, double h) {
  final o = Offset(w / 2, h / 2), z = _b(0, 0, w, h), borde = Path()..addOval(Rect.fromCircle(center: o, radius: 3.205));
  c
    ..save()
    ..clipPath(borde)
    ..drawRect(z, Paint()..shader = Gradient.radial(o, 3.3, const [Color(0xffc9b8a4), Color(0xffb3a08e), Color(0xff8a7a70)], const [0, .6, 1]));
  _manchas(c, z, 70, 0xff5a4a44, .7, alfa: .20);
  _manchas(c, z, 40, 0xffffe6c4, .7, alfa: .16);
  _grano(c, z, 24000, .013, .22);
  // Las placas, en ruedas y en gajos.
  for (final r in const [1.02, 2.02]) {
    c
      ..drawCircle(o, r, _raya(0x99402f2a, .022))
      ..drawCircle(o, r + .018, _raya(0x44fff0d8, .010));
  }
  for (var i = 0; i < 12; i++) {
    final a = i * pi / 6 + .13, d = Offset(cos(a), sin(a));
    c.drawLine(o + d * (i.isEven ? 1.02 : 2.02), o + d * 3.2, _raya(0x88402f2a, .020));
  }
  for (var i = 0; i < 13; i++) {
    final a = i * 2 * pi / 13 + _r(-.2, .2), d = Offset(cos(a), sin(a));
    _grieta(c, o + d * 3.2, a + pi + _r(-.4, .4), _r(.5, 1.5), .022, 0xcc2c211e, ramas: 2);
  }
  c.saveLayer(z, Paint());
  // La orilla: de aquí para afuera, cuidado.
  for (var i = 0; i < 48; i++) {
    c.drawArc(Rect.fromCircle(center: o, radius: 3.05), i * pi / 24, pi / 24 + .002, false, _raya(i.isEven ? 0xf0c8202a : 0xe8f0e6d8, .21)..strokeCap = StrokeCap.butt);
  }
  c.drawCircle(o, 1.30, _raya(0xe0e0862a, .09));
  _letras(c, 'TOTAL', o + const Offset(0, -.36), .62, 0xe024303e, letra: 'Segoe UI');
  _letras(c, 'BOXING', o + const Offset(0, .30), .62, 0xe024303e, letra: 'Segoe UI');
  _letras(c, 'EL QUE CAE, PIERDE', o + const Offset(0, 1.95), .30, 0xd8b82028, giro: -.04);
  _letras(c, 'EL QUE CAE, PIERDE', o + const Offset(0, -1.95), .30, 0xd8b82028, giro: pi - .04);
  for (var i = 0; i < 6500; i++) {
    c.drawCircle(o + Offset(_r(-3.2, 3.2), _r(-3.2, 3.2)), _r(.006, .028), Paint()..blendMode = BlendMode.clear);
  }
  for (var i = 0; i < 120; i++) {
    final q = o + Offset(_r(-3, 3), _r(-3, 3)), a = _r(0, pi);
    c.drawLine(
      q,
      q + Offset(cos(a), sin(a)) * _r(.1, .7),
      Paint()
        ..blendMode = BlendMode.clear
        ..strokeWidth = _r(.006, .020),
    );
  }
  c.restore();
  for (final (x, y, r) in const [(2.2, 2.6, .17), (4.3, 3.3, .13), (3.5, 4.9, .20), (1.7, 4.4, .11)]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: r * 2, height: r * 1.4), _p(0x70601814, .025));
    for (var i = 0; i < 12; i++) {
      final a = _r(0, 2 * pi), l = r * _r(1, 3.2);
      c.drawCircle(Offset(x, y) + Offset(cos(a), sin(a)) * l, _r(.008, .030), _p(0x80601814));
    }
  }
  // El sol rasante entra por el lado del mar.
  c
    ..drawRect(z, _baja(z, const [0x50ffb060, 0x00ffb060, 0x38302850], const [0, .5, 1]))
    ..drawCircle(o, 3.185, _raya(0x88fff0d8, .03))
    ..restore();
}

/// El grueso del disco, con las cabillas asomadas.
void _eCanto(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xffc0a894, 0xff8f7a6e, 0xff5c4d4c]));
  _manchas(c, z, 14, 0xff3a2c2a, .25, alfa: .35);
  _grano(c, z, 1400, .012, .3);
  for (var i = 0; i < 5; i++) {
    _grieta(c, Offset(_r(0, w), 0), pi / 2 + _r(-.4, .4), h * _r(.5, 1.2), .016, 0xcc2a1f1e, ramas: 1);
  }
  for (final x in const [.35, 1.05, 1.62]) {
    c
      ..drawLine(Offset(x, h * .62), Offset(x + .10, h * .66), _raya(0xff6e3a22, .035))
      ..drawCircle(Offset(x, h * .62), .03, _p(0xffa0643c));
  }
}

void _eRoca(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff8a7264, 0xff5e4c4a]));
  for (var i = 0; i < 90; i++) {
    final o = Offset(_r(0, w), _r(0, h)), r = _r(.10, .38), n = 5 + _azar.nextInt(3), a0 = _r(0, pi);
    final p = Path()..addPolygon([for (var k = 0; k < n; k++) o + Offset(cos(a0 + k * 2 * pi / n), sin(a0 + k * 2 * pi / n)) * r * _r(.7, 1.15)], true);
    c
      ..drawPath(p, _p(_tono(0xff8c7568, _r(.55, 1.2))))
      ..drawPath(p, _raya(0x66201616, .02));
  }
  _grano(c, z, 1500, .014, .3);
}

// --- Abajo ------------------------------------------------------------------------------------------

void _eMar(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff2f7f96));
  _manchas(c, z, 50, 0xff1c5a78, 5, alfa: .30);
  _manchas(c, z, 40, 0xff58a8b0, 4, alfa: .20);
  // Las olas y el brillo del sol.
  for (var i = 0; i < 900; i++) {
    final o = Offset(_r(0, w), _r(0, h)), l = _r(.4, 2.2);
    c.drawPath(
      Path()
        ..moveTo(o.dx - l, o.dy)
        ..quadraticBezierTo(o.dx, o.dy - _r(.1, .5), o.dx + l, o.dy),
      _raya(const [0x5096d0d0, 0x60ffd8a8, 0x40184868][i % 3], _r(.08, .22)),
    );
  }
}

/// De arriba (el agua) hacia abajo (la avenida). En la imagen, lo de arriba es lo que queda hacia el mar.
void _ePlaya(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xffe8cc98));
  _manchas(c, _b(0, h * .3, w, h), 60, 0xffc8a470, 5, alfa: .22);
  _grano(c, _b(0, h * .3, w, h), 5000, .10, .20);
  double ola(double x, double f) => 1.3 * sin(x / w * 4 * pi + f) + .7 * sin(x / w * 10 * pi + f * 2);
  Path hasta(double y, double f) {
    final p = Path()..moveTo(0, 0);
    for (var x = 0.0; x <= w + .1; x += .5) {
      p.lineTo(x, y + ola(x, f));
    }
    return p
      ..lineTo(w, 0)
      ..close();
  }

  // La arena mojada, el agua bajita, cada vez más honda, y la espuma.
  c
    ..drawPath(hasta(17.5, .3), _p(0xffc09a6c, .5))
    ..drawPath(hasta(15.6, .8), _p(0xffb8dcc8, .2))
    ..drawPath(hasta(14.6, .8), _p(0xff7cc8bc, .5))
    ..drawPath(hasta(10.5, 1.6), _p(0xff4fa6ac, 1.2))
    ..drawPath(hasta(5.0, 2.4), _p(0xff2f7f96, 1.8));
  for (final (y, f, g) in const [(15.3, .8, .55), (12.6, 1.3, .34), (9.2, 2.0, .26)]) {
    final p = Path();
    for (var x = 0.0; x <= w + .1; x += .5) {
      final q = y + ola(x, f);
      x == 0 ? p.moveTo(x, q) : p.lineTo(x, q);
    }
    c.drawPath(p, _raya(0xccffffff, g)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .12));
  }
  // Sombrillas y toallas, vistas desde arriba.
  const colores = [0xffe04848, 0xfff0b030, 0xff3a8fd0, 0xfff4f0e8, 0xff48b878, 0xffe870a0];
  for (var i = 0; i < 46; i++) {
    final o = Offset(_r(1.5, w - 1.5), _r(20, 28.5)), k = colores[_azar.nextInt(6)], r = _r(.85, 1.25);
    c.drawOval(Rect.fromCenter(center: o + const Offset(.5, .9), width: r * 2, height: r * 1.7), _p(0x55503828, .2));
    for (var g = 0; g < 8; g++) {
      c.drawArc(Rect.fromCircle(center: o, radius: r), g * pi / 4, pi / 4, true, _p(g.isEven ? k : 0xfff8f4ec));
    }
    if (i % 2 == 0) c.drawRect(Rect.fromCenter(center: o + Offset(_r(-2, 2), 1.6), width: .8, height: 1.7), _p(colores[(i ~/ 2) % 6]));
  }
  for (var i = 0; i < 90; i++) {
    c.drawCircle(Offset(_r(0, w), _r(14, 29)), .20, _p(const [0xff8a5a40, 0xff5a3828, 0xffd09070][i % 3]));
  }
  // El paseo y la avenida.
  c
    ..drawRect(_b(0, 30.0, w, 33.0), _p(0xffd8c0a8))
    ..drawRect(_b(0, 30.0, w, 30.25), _p(0xfff4e8d8))
    ..drawRect(_b(0, 33.0, w, 40.0), _p(0xff57525c));
  for (var x = 0.0; x < w; x += 2) {
    c.drawPath(Path()..addPolygon([Offset(x, 30.3), Offset(x + 1, 30.3), Offset(x + 1.6, 33), Offset(x + .6, 33)], true), _p(0x66a07058));
  }
  for (var x = 1.0; x < w; x += 4) {
    c.drawRect(_b(x, 36.4, x + 2, 36.6), _p(0xffe8d8a0));
  }
  for (var i = 0; i < 16; i++) {
    _carrito(c, Offset(_r(2, w - 2), i.isEven ? 34.7 : 38.2), true);
  }
}

/// Un carro visto desde el cielo.
void _carrito(Canvas c, Offset o, bool acostado) {
  final k = const [0xffe8e6e2, 0xffc83a34, 0xff2f5f98, 0xff24262c, 0xffe0b030, 0xff9a9ea6][_azar.nextInt(6)];
  c
    ..save()
    ..translate(o.dx, o.dy);
  if (!acostado) c.rotate(pi / 2);
  c
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-1.7, -.5, 2.3, 1.3), const Radius.circular(.4)), _p(0x66100c14, .2))
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-2, -.9, 2, .9), const Radius.circular(.45)), _p(k))
    ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-1.2, -.72, .9, .72), const Radius.circular(.3)), _p(0xff2a3440))
    ..drawRect(const Rect.fromLTRB(-.8, -.66, .4, .66), _p(k))
    ..restore();
}

/// La copa de un árbol o de una palma, desde arriba.
void _copa(Canvas c, Offset o, double r, {bool palma = false}) {
  c.drawCircle(o + Offset(r * .35, r * .5), r, _p(0x55141c20, .3));
  if (palma) {
    for (var i = 0; i < 9; i++) {
      final a = i * 2 * pi / 9 + o.dx, d = Offset(cos(a), sin(a));
      c.drawLine(o, o + d * r, _raya(i.isEven ? 0xff4a8a3c : 0xff6aa84a, r * .24));
    }
    return;
  }
  for (var i = 0; i < 16; i++) {
    c.drawCircle(o + Offset(_r(-.6, .5), _r(-.6, .5)) * r, r * _r(.28, .5), _p(_tono(0xff4f8a40, _r(.7, 1.35))));
  }
}

/// Una manzana desde arriba: las calles por las orillas, y adentro techos (o un parque).
void _eCuadra(Canvas c, double w, double h, bool parque) {
  c.drawRect(_b(0, 0, w, h), _p(0xff57525c));
  _grano(c, _b(0, 0, w, h), 2500, .08, .2);
  final m = _b(3.4, 3.4, w - 3.4, h - 3.4);
  c.drawRect(m, _p(0xffc4b4a4));
  final a = m.deflate(1.1);
  c.drawRect(a, _p(parque ? 0xff6a9a48 : 0xff9a8c80));
  for (var i = 0.6; i < 40; i += 3.2) {
    for (final r in [_b(i, .02, i + 1.6, .16), _b(.02, i, .16, i + 1.6), _b(i, h - .16, i + 1.6, h - .02), _b(w - .16, i, w - .02, i + 1.6)]) {
      c.drawRect(r, _p(0xffe8d8a0));
    }
  }
  if (parque) {
    _manchas(c, a, 26, 0xff4c7a34, 4, alfa: .35);
    c
      ..drawLine(a.topLeft, a.bottomRight, _raya(0xffe0cca8, 1.4))
      ..drawLine(a.topRight, a.bottomLeft, _raya(0xffe0cca8, 1.4))
      ..drawCircle(a.center, 5, _p(0xffe0cca8))
      ..drawCircle(a.center, 3.2, _p(0xff4aa0b8))
      ..drawCircle(a.center, 1.1, _p(0xffe8f4f4, .3));
    for (var i = 0; i < 60; i++) {
      final o = Offset(_r(a.left + 1, a.right - 1), _r(a.top + 1, a.bottom - 1));
      if ((o - a.center).distance < 6.5) continue;
      _copa(c, o, _r(1, 1.9), palma: i % 3 == 0);
    }
  } else {
    // Casas y edificios bajos: techos de teja, de zinc y placas, con su sombra.
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 4; j++) {
        final q = _b(a.left + i * 7.75 + _r(.2, .8), a.top + j * 7.75 + _r(.2, .8), a.left + i * 7.75 + _r(6.2, 7.4), a.top + j * 7.75 + _r(6.0, 7.4));
        if (_azar.nextDouble() < .14) {
          c.drawRect(q, _p(0xff6c9450));
          final p = RRect.fromRectAndRadius(q.deflate(1.3), const Radius.circular(1));
          _azar.nextBool()
              ? (c
                  ..drawRRect(p.inflate(.35), _p(0xffe8dccc))
                  ..drawRRect(p, _p(0xff48b8cc)))
              : _copa(c, q.center, 2.2);
          continue;
        }
        final k = const [0xffc06a48, 0xffb45a40, 0xffd8d0c4, 0xffa8b0b4, 0xffe0c8a0, 0xff8898a4][_azar.nextInt(6)];
        c
          ..drawRect(q.shift(const Offset(.9, 1.1)), _p(0x77181420, .25))
          ..drawRect(q, _p(k))
          ..drawRect(_b(q.left, q.top, q.right, q.center.dy), _p(0x22ffffff))
          ..drawRect(q, _raya(0x66302428, .18));
        for (var y = q.top + .5; y < q.bottom; y += .55) {
          c.drawLine(Offset(q.left, y), Offset(q.right, y), _raya(0x22301c18, .09));
        }
        for (var n = 0; n < 2; n++) {
          c.drawRect(Rect.fromCenter(center: Offset(_r(q.left + 1, q.right - 1), _r(q.top + 1, q.bottom - 1)), width: _r(.6, 1.3), height: _r(.6, 1.3)), _p(const [0xff3868a0, 0xffe8e8e8, 0xff50545c][_azar.nextInt(3)]));
        }
      }
    }
  }
  for (var i = 0; i < 16; i++) {
    final v = _r(4.6, w - 4.6);
    _copa(c, i.isEven ? Offset(v, i % 4 == 0 ? 3.9 : h - 3.9) : Offset(i % 4 == 1 ? 3.9 : w - 3.9, v), _r(.8, 1.3), palma: i % 3 == 0);
  }
  for (var i = 0; i < 9; i++) {
    final v = _r(4, w - 4);
    i.isEven ? _carrito(c, Offset(v, i % 4 == 0 ? 1.7 : h - 1.7), true) : _carrito(c, Offset(i % 4 == 1 ? 1.7 : w - 1.7, v), false);
  }
}

/// Muchas cuadras, para lo que queda lejos.
void _eLejos(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xff7c7078));
  for (var i = 0; i < 8; i++) {
    for (var j = 0; j < 8; j++) {
      final m = _b(i * 20 + 1.4, j * 20 + 1.4, i * 20 + 18.6, j * 20 + 18.6), verde = _azar.nextDouble() < .22;
      c.drawRect(m, _p(verde ? 0xff66884c : 0xffa09088));
      for (var k = 0; k < 16; k++) {
        final o = Offset(m.left + 2.2 + (k % 4) * 4.2, m.top + 2.2 + (k ~/ 4) * 4.2);
        verde
            ? c.drawCircle(o, _r(1.2, 2.4), _p(_tono(0xff4f7a40, _r(.8, 1.2))))
            : c.drawRect(Rect.fromCenter(center: o, width: _r(2.4, 3.8), height: _r(2.4, 3.8)), _p(const [0xffc06a48, 0xffd8d0c4, 0xffb0b4b8, 0xffe0c8a0, 0xffa05a48][_azar.nextInt(5)]));
      }
    }
  }
}

// --- Los edificios ----------------------------------------------------------------------------------

void _eTorre(Canvas c, double w, double h, int cual) {
  final z = _b(0, 0, w, h);
  final muro = const [0xffe8dcd0, 0xff5c7c98, 0xffd89a78, 0xffc8ccd4][cual], vidrio = const [0xff48607c, 0xff8ab4cc, 0xff50586c, 0xff3c5470][cual];
  c.drawRect(z, _p(muro));
  _manchas(c, z, 30, _tono(muro, .7), 3, alfa: .18);
  const piso = 2.75;
  for (var y = 1.0, n = 0; y < h - 3.6; y += piso, n++) {
    if (cual == 1) {
      // Todo de vidrio, con el cielo reflejado.
      for (var x = 0.0; x < w; x += 1.6) {
        final q = _b(x + .06, y, x + 1.54, y + piso - .22), k = 1.25 - .5 * y / h + _r(-.08, .08);
        c.drawRect(q, _baja(q, [_tono(vidrio, k), _tono(0xffd8a898, k * .85)]));
      }
      continue;
    }
    for (var i = 0; i < 5; i++) {
      final x = .7 + i * 2.98, q = _b(x, y + .35, x + 2.5, y + 2.2), prende = _azar.nextDouble() < .22;
      c
        ..drawRect(q, prende ? _p(0xffffd890) : _baja(q, [_tono(vidrio, _r(.8, 1.3)), _tono(vidrio, .6)]))
        ..drawRect(_b(q.center.dx - .05, q.top, q.center.dx + .05, q.bottom), _p(muro));
      if (cual == 0 || cual == 2) {
        // El balcón y su sombra.
        c
          ..drawRect(_b(x - .15, y + 1.55, x + 2.65, y + 2.45), _p(cual == 0 ? 0xfff8f0e6 : 0xffb87858))
          ..drawRect(_b(x - .15, y + 2.45, x + 2.65, y + 2.75), _p(0x55201820, .06));
        if (_azar.nextDouble() < .3) c.drawCircle(Offset(x + _r(.3, 2.2), y + 1.5), .32, _p(0xff5a8a48));
      }
    }
    if (cual == 3) c.drawRect(_b(0, y + 2.4, w, y + 2.62), _p(0xffa8acb8));
  }
  // La planta baja: vitrinas y toldos.
  c.drawRect(_b(0, h - 3.4, w, h), _p(0xff38323c));
  for (var i = 0; i < 4; i++) {
    final q = _b(.5 + i * 3.9, h - 2.6, 3.9 + i * 3.9, h);
    c
      ..drawRect(q, _baja(q, const [0xffffdc98, 0xffc88848]))
      ..drawRect(_b(q.left - .2, h - 3.3, q.right + .2, h - 2.5), _p(const [0xffc83a3a, 0xff2f7f8f, 0xffe0a030, 0xff487a48][(i + cual) % 4]));
  }
  c
    ..drawRect(_b(0, 0, w, .8), _p(_tono(muro, .82)))
    ..drawRect(z, _cruza(z, const [0x22000000, 0x00000000, 0x22000000]));
}

void _eAzotea(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xffe0d4c4))
    ..drawRect(z.deflate(.7), _p(0xffa89c94));
  _manchas(c, z.deflate(.7), 18, 0xff6c605c, 2, alfa: .25);
  final p = RRect.fromRectAndRadius(_b(2, 8.6, 8.4, 13.6), const Radius.circular(1.4));
  c
    ..drawRRect(p.inflate(.5), _p(0xfff0e6d8))
    ..drawRRect(p, _p(0xff3cb4cc))
    ..drawRect(_b(9.6, 2.4, 13.8, 6.8).shift(const Offset(.6, .6)), _p(0x66201820, .2))
    ..drawRect(_b(9.6, 2.4, 13.8, 6.8), _p(0xffd0c4b8))
    ..drawCircle(const Offset(11.7, 10.8), 2.3, _p(0xff8a8e96))
    ..drawCircle(const Offset(11.7, 10.8), 1.9, _raya(0xffe8c040, .22));
  _letras(c, 'H', const Offset(11.7, 10.8), 2.2, 0xffe8c040, letra: 'Segoe UI');
  for (var i = 0; i < 4; i++) {
    c.drawRect(_b(2 + i * 1.7, 2.6, 3.2 + i * 1.7, 4.4), _p(0xff50545e));
  }
}

// --- Lo suelto --------------------------------------------------------------------------------------

void _ePalma(Canvas c, double w, double h) {
  final pie = Offset(w * .46, h), copa = Offset(w * .53, h * .34);
  Offset en(double f) => Offset(pie.dx + (copa.dx - pie.dx) * f + .35 * sin(f * pi), pie.dy + (copa.dy - pie.dy) * f);
  for (var i = 0; i < 26; i++) {
    final f = i / 26, a = en(f), b = en(f + 1 / 26), g = .46 - .20 * f;
    c
      ..drawLine(a, b, _raya(i.isEven ? 0xff8a6a50 : 0xff755843, g)..strokeCap = StrokeCap.butt)
      ..drawLine(a + Offset(g * .22, 0), b + Offset(g * .22, 0), _raya(0x88e8b080, g * .3)..strokeCap = StrokeCap.butt);
  }
  // Las hojas: un nervio que cae y las tiras a los lados.
  for (final (i, a) in const [-2.9, -.25, -2.55, -.60, .25, 2.85, -2.05, -1.10, -1.60, .62, 2.5].indexed) {
    final largo = 3.0 + .5 * sin(i * 2.0), d = Offset(cos(a), sin(a));
    Offset p(double f) => copa + d * (largo * f) + Offset(0, 1.5 * f * f);
    final verde = _tono(0xff4f8c3e, .72 + .5 * ((i * 5 % 11) / 11));
    for (var k = 1; k < 24; k++) {
      final f = k / 24, o = p(f), t = p(f + .03) - o, n = Offset(-t.dy, t.dx) / t.distance, l = 1.05 * sin(pi * (.12 + .80 * f));
      for (final s in const [-1.0, 1.0]) {
        c.drawLine(o, o + (n * s + t / t.distance * .75 + const Offset(0, .35)) * l * .72, _raya(k % 3 == 0 ? _tono(verde, 1.25) : verde, .085));
      }
    }
    final r = Path()..moveTo(copa.dx, copa.dy);
    for (var k = 1; k <= 12; k++) {
      r.lineTo(p(k / 12).dx, p(k / 12).dy);
    }
    c.drawPath(r, _raya(0xffa8b060, .07));
  }
  for (final o in const [Offset(-.25, .18), Offset(.22, .22), Offset(0, .34)]) {
    c.drawCircle(copa + o, .20, _p(0xff7a5430));
  }
}

void _eNube(Canvas c, double w, double h) {
  c.saveLayer(_b(0, 0, w, h), Paint()..color = const Color(0xb8ffffff));
  for (final (dy, color, k) in const [(.7, 0xffb08ca8, 1.0), (0.0, 0xfff0c8bc, .94), (-.5, 0xfffff0e0, .72)]) {
    final azar = Random(5);
    for (var i = 0; i < 34; i++) {
      final f = azar.nextDouble(), x = w * (.16 + .68 * f), alto = sin(f * pi), y = h * .60 - alto * h * .26 * azar.nextDouble();
      c.drawCircle(Offset(x, y + dy), (.5 + 1.35 * alto * (.6 + .4 * azar.nextDouble())) * k, _p(color, .55));
    }
  }
  c.restore();
}

void _eBarco(Canvas c, double w, double h) {
  // Un velero: el casco, las dos velas y la estela.
  c
    ..drawOval(_b(1, h - .8, w - 1, h), _p(0x99e8f0f0, .25))
    ..drawPath(Path()..addPolygon([Offset(3, h - 2.0), Offset(15.4, h - 2.2), Offset(13.6, h - .5), Offset(4.6, h - .5)], true), _p(0xfff4ece2))
    ..drawPath(Path()..addPolygon([Offset(4.0, h - 1.05), Offset(14.2, h - 1.05), Offset(13.6, h - .5), Offset(4.6, h - .5)], true), _p(0xffb83038))
    ..drawLine(Offset(8.6, h - 2), const Offset(8.6, .2), _raya(0xff6a4a38, .16))
    ..drawPath(Path()..addPolygon([const Offset(8.4, .4), Offset(8.4, h - 2.6), Offset(3.6, h - 2.6)], true), _cruza(_b(3.6, 0, 8.4, h), const [0xffe8c8a8, 0xfffff6e8]))
    ..drawPath(Path()..addPolygon([const Offset(8.9, .9), Offset(8.9, h - 2.6), Offset(14.6, h - 2.6)], true), _cruza(_b(8.9, 0, 14.6, h), const [0xfffff6e8, 0xffe0b898]));
}

/// La rueda de la feria, en la playa.
void _eNoria(Canvas c, double w, double h) {
  final o = Offset(w / 2, w / 2 - .4), r = w / 2 - 2.2;
  c
    ..drawLine(o, Offset(w * .26, h), _raya(0xffe8e0d8, .75))
    ..drawLine(o, Offset(w * .74, h), _raya(0xffc8bcb8, .75));
  for (var i = 0; i < 16; i++) {
    final d = Offset(cos(i * pi / 8), sin(i * pi / 8));
    c.drawLine(o, o + d * r, _raya(0xccf4ece4, .20));
  }
  c
    ..drawCircle(o, r, _raya(0xfff4f0ea, .55))
    ..drawCircle(o, r * .86, _raya(0xffd84850, .34))
    ..drawCircle(o, 1.4, _p(0xffd84850));
  for (var i = 0; i < 16; i++) {
    final p = o + Offset(cos(i * pi / 8 + .1), sin(i * pi / 8 + .1)) * r;
    c
      ..drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: p + const Offset(0, .9), width: 2.2, height: 2.0), const Radius.circular(.6)), _p(const [0xffe04848, 0xfff0b030, 0xff3a8fd0, 0xff48b878][i % 4]))
      ..drawRect(Rect.fromCenter(center: p + const Offset(0, .7), width: 1.6, height: .7), _p(0xffffe8b0));
  }
}

void _eGaviota(Canvas c, double w, double h) {
  final o = Offset(w / 2, h * .55);
  for (final s in const [-1.0, 1.0]) {
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy + .03)
        ..quadraticBezierTo(o.dx + s * .30, o.dy - .34, o.dx + s * .74, o.dy - .10)
        ..quadraticBezierTo(o.dx + s * .34, o.dy - .16, o.dx, o.dy + .10)
        ..close(),
      _p(0xfff8f4f0),
    );
    c.drawLine(Offset(o.dx + s * .60, o.dy - .17), Offset(o.dx + s * .74, o.dy - .10), _raya(0xff30303a, .05));
  }
  c
    ..drawOval(Rect.fromCenter(center: o + const Offset(0, .06), width: .17, height: .26), _p(0xffffffff))
    ..drawCircle(o + const Offset(0, .20), .035, _p(0xffe8a030));
}
