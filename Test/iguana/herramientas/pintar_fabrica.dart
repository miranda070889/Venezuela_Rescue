// Pinta los dibujos de La Fábrica (ver lib/boxeo/fabrica.dart): acero azul, tubos blancos, columnas rojas de
// celosía y franjas de peligro.
part of 'pintar_calle.dart';

Future<Image> pintarFabrica() {
  _azar = Random(57);
  return _pintar(planoFabrica, planoFabrica.zonas.values, {
    'fCielo': (c, w, h) => c.drawRect(_b(0, 0, w, h), _p(0xff0b1118)),
    'fMuroA': (c, w, h) => _fMuro(c, w, h, 0),
    'fMuroB': (c, w, h) => _fMuro(c, w, h, 1),
    'fMuroC': (c, w, h) => _fMuro(c, w, h, 2),
    'fTecho': _fTecho,
    'fPiso': _fPiso,
    'fRing': _fRing,
    'fPlat': _fPlat,
    'fBajo': _fBajo,
    'fCanto': (c, w, h) => _fFranjas(c, _b(0, 0, w, h), .16),
    'fPeldano': _fPeldano,
    'fContra': _fContra,
    'fZanca': _fZanca,
    'fBaranda': _fBaranda,
    'fCelosia': (c, w, h) => _fCelosia(c, w, h, .05, .36),
    'fColumna': (c, w, h) => _fCelosia(c, w, h, .085, .8),
    'fTubo': _fTuboLargo,
    'fViga': _fViga,
    'fRegla': _fRegla,
    'fBarriles': _fBarriles,
  });
}

/// Amarillo y negro, en diagonal, con uso.
void _fFranjas(Canvas c, Rect z, double paso) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, _p(0xfff0a01c));
  for (var x = z.left - z.height - paso; x < z.right + paso; x += paso * 2) {
    c.drawPath(
      Path()
        ..moveTo(x, z.bottom)
        ..lineTo(x + z.height, z.top)
        ..lineTo(x + z.height + paso, z.top)
        ..lineTo(x + paso, z.bottom)
        ..close(),
      _p(0xff1c1c20),
    );
  }
  _manchas(c, z, 14, 0xff3a2410, z.height * .4, alfa: .35);
  _grano(c, z, (z.width * z.height * 1400).round().clamp(60, 3000), .008, .35);
  c
    ..drawRect(_b(z.left, z.top, z.right, z.top + z.height * .10), _p(0x55fff0c0))
    ..drawRect(_b(z.left, z.bottom - z.height * .12, z.right, z.bottom), _p(0x66000000))
    ..restore();
}

/// Un tubo, a lo largo o a lo alto, con sus anillos.
void _fTubo(Canvas c, Rect z, List<int> k, {double anillo = 1.6}) {
  final alto = z.height > z.width;
  c.drawRect(z.inflate(.05).shift(const Offset(.06, .08)), _p(0x66060a10, .06));
  c.drawRect(z, alto ? _cruza(z, k, const [0, .28, .62, 1]) : _baja(z, k, const [0, .28, .62, 1]));
  final g = alto ? z.width : z.height;
  for (var q = _r(.2, anillo); q < (alto ? z.height : z.width); q += anillo) {
    final r = alto ? _b(z.left - g * .14, z.top + q, z.right + g * .14, z.top + q + g * .30) : _b(z.left + q, z.top - g * .14, z.left + q + g * .30, z.bottom + g * .14);
    c
      ..drawRect(r.shift(const Offset(.02, .04)), _p(0x77060a10, .02))
      ..drawRect(r, alto ? _cruza(r, [for (final x in k) _tono(x, .82)], const [0, .28, .62, 1]) : _baja(r, [for (final x in k) _tono(x, .82)], const [0, .28, .62, 1]));
  }
}

const _blancoTubo = [0xff8fa3b4, 0xfff2f7fa, 0xffb4c4d0, 0xff556878], _azulTubo = [0xff1d4a78, 0xff5fa2d8, 0xff2f6ba4, 0xff123252], _naranjaTubo = [0xff8a3a0c, 0xffff9a3c, 0xffd2601a, 0xff6a2806];

void _fMuro(Canvas c, double w, double h, int cual) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff16222e, 0xff2c4356, 0xff3c5a70, 0xff34505f], const [0, .35, .75, 1]));
  // Láminas remachadas.
  for (var x = 0.0; x < w; x += 2) {
    for (var y = 0.0; y < h; y += 2) {
      final r = _b(x + .03, y + .03, x + 1.97, y + 1.97), t = _r(-.10, .10);
      c
        ..drawRect(r, _p(t > 0 ? Color.fromRGBO(170, 210, 235, t).toARGB32() : Color.fromRGBO(4, 10, 18, -t * 1.6).toARGB32()))
        ..drawRect(_b(x, y, x + 2, y + .035), _p(0x99091018))
        ..drawRect(_b(x, y, x + .035, y + 2), _p(0x99091018))
        ..drawRect(_b(x + .035, y + .035, x + 2, y + .06), _p(0x30cfe6f5));
      for (var i = 0; i < 6; i++) {
        for (final (a, b) in [(x + .2 + i * .32, y + .13), (x + .2 + i * .32, y + 1.87)]) {
          c
            ..drawCircle(Offset(a + .01, b + .015), .028, _p(0x88060a10))
            ..drawCircle(Offset(a, b), .022, _p(0xff7d9ab0));
        }
      }
    }
  }
  _manchas(c, z, 40, 0xff0c1620, .9, alfa: .32);
  _chorreras(c, 0, w, h * .25, 3.2, 34, 0xff5a3418);
  _chorreras(c, 0, w, h * .05, 2.6, 30, 0xff0a121a);
  // Los tubos: los delgados detrás, los gruesos delante.
  if (cual == 0) {
    _fTubo(c, _b(0, 2.0, w, 2.32), _azulTubo);
    _fTubo(c, _b(0, 2.6, w, 2.8), _naranjaTubo, anillo: 2.1);
    _fTubo(c, _b(1.1, 0, 1.7, h), _blancoTubo);
    _fTubo(c, _b(2.05, 0, 2.35, h), _blancoTubo);
    _fTubo(c, _b(6.1, 0, 6.8, h), _blancoTubo, anillo: 2.0);
    _fTubo(c, _b(8.7, 0, 8.95, h), _azulTubo);
    _fVentilador(c, const Offset(4.2, 4.3), .95);
    _fTablero(c, _b(7.3, 4.3, 8.3, 5.7));
  } else if (cual == 1) {
    _fTubo(c, _b(0, 2.0, w, 2.32), _azulTubo);
    _fTubo(c, _b(0, 2.6, w, 2.8), _naranjaTubo, anillo: 2.1);
    _fTubo(c, _b(.7, 2.0, 1.0, h), _azulTubo);
    _fTubo(c, _b(8.2, 0, 8.9, h), _blancoTubo, anillo: 2.0);
    _fTubo(c, _b(7.5, 0, 7.8, h), _blancoTubo);
    // El tanque.
    final t = _b(2.4, 3.3, 5.8, 7.6);
    c
      ..drawRRect(RRect.fromRectAndRadius(t.shift(const Offset(.12, .14)), const Radius.circular(.5)), _p(0x88060a10, .10))
      ..drawRRect(RRect.fromRectAndRadius(t, const Radius.circular(.5)), _cruza(t, const [0xff5c2410, 0xffd8622a, 0xffb8481a, 0xff48180a], const [0, .26, .6, 1]));
    for (final y in const [4.1, 5.4, 6.8]) {
      c.drawRect(_b(2.4, y, 5.8, y + .09), _p(0x88300e06));
    }
    _fFranjas(c, _b(2.4, 5.55, 5.8, 5.85), .22);
    _letras(c, 'AGUA', const Offset(4.1, 4.75), .72, 0xf0fff0dc, letra: 'Segoe UI');
    _manchas(c, t, 16, 0xff2a0e06, .5, alfa: .4);
  } else {
    // El portón cerrado, y un ducto arriba.
    _fTubo(c, _b(0, .9, w, 1.7), _blancoTubo, anillo: 2.4);
    final p = _b(2.0, 3.4, 6.0, h);
    c
      ..drawRect(p.inflate(.16), _p(0xff141c24))
      ..drawRect(p, _cruza(p, const [0xff27506e, 0xff3f7da6, 0xff2d5f82, 0xff1c3d56]));
    for (var y = 3.4; y < h; y += .22) {
      c
        ..drawRect(_b(2.0, y, 6.0, y + .05), _p(0x77081018))
        ..drawRect(_b(2.0, y + .05, 6.0, y + .08), _p(0x3cd8f0ff));
    }
    _fFranjas(c, _b(1.84, 3.16, 6.16, 3.42), .20);
    _letras(c, 'NAVE 3', const Offset(4, 5.0), .80, 0xd8e8f2f8, letra: 'Segoe UI');
    _fTubo(c, _b(.8, 1.7, 1.2, h), _naranjaTubo);
    _fTubo(c, _b(6.9, 1.7, 7.4, h), _blancoTubo);
  }
  // Las lámparas y el charco de luz que dejan en la pared.
  for (final x in cual == 2 ? const <double>[] : (cual == 0 ? const [3.0, 8.0] : const [3.0, 8.0])) {
    _luzEn(c, Offset(x, 2.9), 2.4, 0xffffd890, .34);
    c
      ..drawRect(_b(x - .32, 2.24, x + .32, 2.36), _p(0xff10161c))
      ..drawRect(_b(x - .26, 2.36, x + .26, 2.46), _p(0xfffff4d8, .02));
  }
  // El pie de la pared, con la franja y la marca de agua vieja.
  _fFranjas(c, _b(0, h - 2.62, w, h - 2.42), .20);
  c
    ..drawRect(_b(0, h - 1.5, w, h), _baja(_b(0, h - 1.5, w, h), const [0x00081a1c, 0x90081a1c]))
    ..drawRect(_b(0, h - 1.52, w, h - 1.46), _p(0x50a0c0a0, .02));
  _grano(c, z, 9000, .012, .16);
}

void _fVentilador(Canvas c, Offset o, double r) {
  c
    ..drawCircle(o + const Offset(.08, .10), r * 1.12, _p(0x88060a10, .08))
    ..drawCircle(o, r * 1.12, _p(0xff6d8798))
    ..drawCircle(o, r, _p(0xff0a1016));
  for (var i = 0; i < 6; i++) {
    final a = i * pi / 3 + .3;
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy)
        ..lineTo(o.dx + cos(a) * r * .92, o.dy + sin(a) * r * .92)
        ..lineTo(o.dx + cos(a + .62) * r * .92, o.dy + sin(a + .62) * r * .92)
        ..close(),
      _p(0xff3f5868),
    );
  }
  for (var k = 1; k < 5; k++) {
    c.drawCircle(o, r * k / 4.6, _raya(0xff8ea6b6, .025));
  }
  c
    ..drawLine(o - Offset(r, 0), o + Offset(r, 0), _raya(0xff8ea6b6, .04))
    ..drawLine(o - Offset(0, r), o + Offset(0, r), _raya(0xff8ea6b6, .04))
    ..drawCircle(o, r * .16, _p(0xffd2601a));
}

void _fTablero(Canvas c, Rect z) {
  c
    ..drawRect(z.shift(const Offset(.06, .08)), _p(0x88060a10, .05))
    ..drawRect(z, _baja(z, const [0xff8fa6b4, 0xff5d7684]))
    ..drawRect(z.deflate(.08), _raya(0x88182430, .02));
  for (var i = 0; i < 3; i++) {
    for (var j = 0; j < 2; j++) {
      final o = Offset(z.left + .25 + i * .25, z.top + .28 + j * .26);
      c
        ..drawCircle(o, .07, _p(0xff141c22))
        ..drawCircle(o, .05, _p(const [0xffff4a30, 0xff50e070, 0xffffc040][(i + j) % 3]));
    }
  }
  _fFranjas(c, _b(z.left + .1, z.bottom - .34, z.right - .1, z.bottom - .12), .12);
}

void _fTecho(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff131c25));
  for (var x = 0.0; x < w; x += .5) {
    c.drawRect(_b(x, 0, x + .06, h), _p(0x40405a6c));
  }
  for (var y = 1.0; y < h; y += 2) {
    c
      ..drawRect(_b(0, y - .20, w, y + .20), _p(0xff6e2618))
      ..drawRect(_b(0, y - .20, w, y - .13), _p(0xffa84028))
      ..drawRect(_b(0, y + .13, w, y + .20), _p(0xff30100a));
  }
  _manchas(c, z, 24, 0xff000000, 1.2, alfa: .4);
}

void _fPiso(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff4a5a62));
  _manchas(c, z, 34, 0xff1c282e, .9, alfa: .35);
  _manchas(c, z, 16, 0xff8fa6ac, .7, alfa: .22);
  for (var x = 0.0; x < w; x += 1) {
    for (var y = 0.0; y < h; y += 1) {
      final r = _b(x, y, x + 1, y + 1);
      c
        ..drawRect(r.deflate(.02), _p(Color.fromRGBO(_azar.nextBool() ? 200 : 0, 20, 30, 0).toARGB32()))
        ..drawRect(r, _raya(0xaa151d22, .035))
        ..drawRect(_b(x + .02, y + .02, x + .98, y + .045), _p(0x38d8ecf4));
      // Lámina antirresbalante.
      for (var i = 0; i < 4; i++) {
        for (var j = 0; j < 4; j++) {
          final o = Offset(x + .16 + i * .23, y + .16 + j * .23), d = (i + j).isEven ? const Offset(.05, .05) : const Offset(.05, -.05);
          c.drawLine(o - d, o + d, _raya(0x5cb8ccd6, .022)..strokeCap = StrokeCap.round);
        }
      }
    }
  }
  _grano(c, z, 6000, .010, .20);
}

void _fRing(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff6d8089));
  _manchas(c, z, 50, 0xff2a383f, .8, alfa: .28);
  _manchas(c, z, 26, 0xffc0d4da, .7, alfa: .20);
  for (var x = 0.0; x < w - .1; x += w / 4) {
    for (var y = 0.0; y < h - .1; y += h / 4) {
      final r = _b(x, y, x + w / 4, y + h / 4);
      c
        ..drawRect(r, _raya(0xcc222c32, .035))
        ..drawRect(_b(x + .02, y + .02, r.right - .02, y + .045), _p(0x48f0fbff));
      for (final o in [r.topLeft + const Offset(.13, .13), r.topRight + const Offset(-.13, .13), r.bottomLeft + const Offset(.13, -.13), r.bottomRight - const Offset(.13, .13)]) {
        c
          ..drawCircle(o + const Offset(.01, .015), .036, _p(0x88101a20))
          ..drawCircle(o, .028, _p(0xffa8bcc6));
      }
    }
  }
  for (final r in [_b(0, 0, w, .26), _b(0, h - .26, w, h)]) {
    _fFranjas(c, r, .22);
  }
  c.save();
  c.translate(w, 0);
  c.rotate(pi / 2);
  _fFranjas(c, _b(.26, 0, h - .26, .26), .22);
  _fFranjas(c, _b(.26, w - .26, h - .26, w), .22);
  c.restore();
  final o = Offset(w / 2, h / 2);
  c
    ..saveLayer(z, Paint())
    ..drawCircle(o, 1.35, _raya(0xe0d2521c, .11));
  _letras(c, 'TOTAL', o + const Offset(0, -.36), .62, 0xe0f4f8fa, letra: 'Segoe UI');
  _letras(c, 'BOXING', o + const Offset(0, .30), .62, 0xe0f4f8fa, letra: 'Segoe UI');
  _letras(c, 'NO SE QUEDE ABAJO', o + const Offset(0, 1.92), .22, 0xe0ffb030);
  for (var i = 0; i < 3500; i++) {
    c.drawCircle(o + Offset(_r(-2, 2), _r(-2.2, 2.2)), _r(.005, .024), Paint()..blendMode = BlendMode.clear);
  }
  c.restore();
  // Rejillas por donde sale el agua.
  for (final q in const [Offset(.95, .95), Offset(4.85, .95), Offset(.95, 4.85), Offset(4.85, 4.85)]) {
    final r = Rect.fromCenter(center: q, width: .62, height: .62);
    c
      ..drawRect(r.inflate(.05), _p(0xff36444c))
      ..drawRect(r, _p(0xff0a1014));
    for (var i = 0; i < 6; i++) {
      c.drawRect(_b(r.left + .04 + i * .10, r.top, r.left + .08 + i * .10, r.bottom), _p(0xff8296a0));
    }
  }
  _grano(c, z, 9000, .010, .22);
}

void _fPlat(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff8a5a34));
  _manchas(c, z, 30, 0xff402008, .6, alfa: .30);
  _manchas(c, z, 16, 0xffffc890, .6, alfa: .22);
  for (var x = 0.0; x < w; x += .8) {
    for (var y = 0.0; y < h; y += .8) {
      c.drawRect(_b(x, y, x + .8, y + .8), _raya(0xbb2a1408, .03));
      for (var i = 0; i < 4; i++) {
        for (var j = 0; j < 4; j++) {
          final o = Offset(x + .12 + i * .19, y + .12 + j * .19), d = (i + j).isEven ? const Offset(.045, .045) : const Offset(.045, -.045);
          c.drawLine(o - d, o + d, _raya(0x80f0c090, .020)..strokeCap = StrokeCap.round);
        }
      }
    }
  }
  _fFranjas(c, _b(0, 0, w, .24), .20);
  _fFranjas(c, _b(0, h - .24, w, h), .20);
  c.save();
  c.translate(w, 0);
  c.rotate(pi / 2);
  _fFranjas(c, _b(.24, 0, h - .24, .24), .20);
  _fFranjas(c, _b(.24, w - .24, h - .24, w), .20);
  c.restore();
  _letras(c, 'PISO 2', Offset(w / 2, h / 2), .60, 0xb8fff0dc, letra: 'Segoe UI');
  _grano(c, z, 5000, .009, .24);
}

void _fBajo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff2c1a12));
  for (var i = 0; i < 5; i++) {
    final x = i * (w - .16) / 4;
    c
      ..drawRect(_b(x, 0, x + .16, h), _p(0xff8a2f1c))
      ..drawRect(_b(0, x, w, x + .16), _p(0xff74261a))
      ..drawRect(_b(x, 0, x + .04, h), _p(0xffc05038));
  }
  _manchas(c, z, 10, 0xff000000, .5, alfa: .4);
}

void _fPeldano(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff7f939d));
  for (var x = .04; x < w; x += .08) {
    c.drawRect(_b(x, .03, x + .035, h - .09), _p(0xff2a363c));
  }
  // El filo, que en el dibujo es lo de abajo.
  c.drawRect(_b(0, h - .07, w, h), _p(0xfff0a01c));
}

void _fContra(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _baja(z, const [0xff44565f, 0xff1f2a30]))
    ..drawRect(_b(0, 0, w, .05), _p(0xffd88a18));
}

void _fZanca(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _baja(z, const [0xffc84a30, 0xffa83420, 0xff5c180e]))
    ..drawRect(_b(0, 0, w, .04), _p(0xffef8060));
  _manchas(c, z, 16, 0xff300c06, .2, alfa: .4);
}

void _fBaranda(Canvas c, double w, double h) {
  for (var x = .03; x <= w; x += (w - .06) / 3) {
    final r = _b(x - .025, .03, x + .025, h);
    c.drawRect(r, _cruza(r, const [0xffb07010, 0xffffd060, 0xff9a5a08]));
  }
  for (final (y, g) in const [(.02, .055), (.46, .035)]) {
    final r = _b(0, y, w, y + g);
    c.drawRect(r, _baja(r, const [0xffffe080, 0xfff0a01c, 0xff8a5008]));
  }
}

/// Dos perfiles rojos y las diagonales entre ellos.
void _fCelosia(Canvas c, double w, double h, double g, double paso) {
  for (var y = 0.0; y < h; y += paso) {
    for (final (a, b) in [(Offset(g / 2, y), Offset(w - g / 2, y + paso)), (Offset(w - g / 2, y), Offset(g / 2, y + paso))]) {
      c
        ..drawLine(a, b, _raya(0xff5c180e, g * .72))
        ..drawLine(a, b, _raya(0xffb23a24, g * .42));
    }
    final r = _b(0, y, w, y + g * .7);
    c.drawRect(r, _baja(r, const [0xffe06a48, 0xff8a2816]));
  }
  for (final x in [0.0, w - g]) {
    final r = _b(x, 0, x + g, h);
    c.drawRect(r, _cruza(r, const [0xff8a2816, 0xfff07850, 0xffb03620, 0xff5c180e]));
    for (var y = paso / 2; y < h; y += paso / 2) {
      c.drawCircle(Offset(x + g / 2, y), g * .13, _p(0xffffb090));
    }
  }
}

void _fTuboLargo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, _blancoTubo, const [0, .28, .62, 1]));
  for (var x = .6; x < w; x += 2) {
    final r = _b(x, 0, x + .16, h);
    c.drawRect(r, _baja(r, _azulTubo, const [0, .28, .62, 1]));
  }
}

void _fViga(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xfff07850, 0xffa83420, 0xff8a2816, 0xffd05a3a], const [0, .16, .84, 1]));
  for (var x = .2; x < w; x += .4) {
    c.drawCircle(Offset(x, h / 2), .035, _p(0xff4a1208));
  }
}

/// La regla que dice hasta dónde va el agua.
void _fRegla(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xfff4f0e4))
    ..drawRect(_b(0, 0, w, .5), _p(0xffd02a20));
  for (var i = 1; i <= 20; i++) {
    final y = h - i * .1, largo = i % 5 == 0;
    c.drawRect(_b(0, y - .012, largo ? w * .55 : w * .28, y + .012), _p(0xff20242a));
    if (largo && i < 20) _letras(c, (i / 10).toStringAsFixed(1), Offset(w * .76, y), .17, 0xff20242a, letra: 'Segoe UI');
  }
  _letras(c, '!', Offset(w / 2, .25), .42, 0xffffffff, letra: 'Segoe UI');
  _manchas(c, z, 8, 0xff6a5a30, .3, alfa: .3);
}

void _fBarriles(Canvas c, double w, double h) {
  for (final (x, y, k) in const [(.0, .28, _azulTubo), (1.02, .30, _naranjaTubo), (.52, .36, _azulTubo)]) {
    final r = _b(x + .04, y, x + .80, h - .03 + (x == .52 ? .02 : 0));
    c
      ..drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(.06)), _cruza(r, k, const [0, .28, .62, 1]))
      ..drawOval(_b(r.left, r.top - .07, r.right, r.top + .09), _p(_tono(k[1], .72)));
    for (final f in const [.30, .64]) {
      c.drawRect(_b(r.left, r.top + r.height * f, r.right, r.top + r.height * f + .035), _p(0x66000000));
    }
  }
}
