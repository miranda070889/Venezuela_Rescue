part of 'pintar_calle.dart';

/// Las calles de La Casa (fotos de "calle 1b"). Lo que se tiñe va casi blanco: el color lo pone cada pared.
final Map<String, void Function(Canvas, double, double)> _barrio = {
  'bRepello': _bRepello,
  'bViejo': _bViejo,
  'bBloque': _bBloque,
  'bLadrillo': _bLadrillo,
  'bPiedra': _bPiedra,
  'bGrama': _bGrama,
  'bTierra': _bTierra,
  'bRojaLoza': _bRojaLoza,
  'bVentana': (c, w, h) => _bVentana(c, w, h, .10, 3),
  'bCuadros': (c, w, h) => _bVentana(c, w, h, .16, 5),
  'bPuerta': _bPuerta,
  'bPuertaReja': _bPuertaReja,
  'bPortonB': _bPortonB,
  'bCorrugado': _bCorrugado,
  'bReja': (c, w, h) {
    _barrotes(c, _b(0, 0, w, h), .125, 0xffffffff, .026, travesanos: 0);
    for (final y in [.03, h * .34, h * .68, h - .03]) {
      c
        ..drawLine(Offset(0, y), Offset(w, y), _raya(0xffa0a0a0, .042))
        ..drawLine(Offset(0, y - .006), Offset(w, y - .006), _raya(0xfff8f8f8, .022));
    }
  },
  'bRizos': _bRizos,
  'bCelosia': (c, w, h) {
    for (var x = .0; x <= w + .01; x += .15) {
      _bHierro(c, Offset(x, 0), Offset(x, h), .026);
    }
    for (var y = .0; y <= h + .01; y += .15) {
      _bHierro(c, Offset(0, y), Offset(w, y), .026);
    }
  },
  'bListones': (c, w, h) {
    for (var y = .055; y < h; y += .111) {
      final z = _b(0, y - .030, w, y + .030);
      c.drawRect(z, _baja(z, const [0xffffffff, 0xffe8e8e8, 0xff9c9c9c]));
    }
    for (final x in [.02, w / 2, w - .02]) {
      c.drawRect(_b(x - .02, 0, x + .02, h), _p(0xffd8d8d8));
    }
  },
  'bBalaustre': _bBalaustre,
  'bFlor': _bFlor,
  'bMural': _bMural,
  'bRueda': _bRueda,
  'bTejaCanto': (c, w, h) {
    for (var i = 0; i < 10; i++) {
      final x = i * .2;
      c
        ..drawOval(_b(x + .008, .0, x + .192, h * 1.7), _p(0xff3c2018))
        ..drawArc(_b(x + .014, .012, x + .186, h * 1.7), pi, pi, false, _raya(_tono(0xffc4785c, _r(.85, 1.15)), .034))
        ..drawRect(_b(x + .008, h * .72, x + .192, h), _p(0xff2c1812));
    }
  },
  'bMataRoja': (c, w, h) => _bMata(c, w, h, 0xff3c6c2c, const [0xffe0502c, 0xfff07838, 0xffc83c24]),
  'bMorada': (c, w, h) => _bMata(c, w, h, 0xff4c7038, const [0xffb050b0, 0xffd080c8, 0xff8c3c94]),
  'bPapaya': _bPapaya,
  'bPlanta': _bPlanta,
  'bPalma': _bPalma,
  'bBanco': _bBanco,
  'bMalla': _bMalla,
  'bTanque': (c, w, h) {
    final z = _b(0, 0, w, h);
    c.drawRect(z, _p(0xff3c90c8));
    for (var y = .08; y < h; y += .17) {
      c
        ..drawRect(_b(0, y, w, y + .04), _p(0xff58a8dc))
        ..drawRect(_b(0, y + .04, w, y + .06), _p(0xff2c6c9c));
    }
    _manchas(c, z, 10, 0xffe0e8ec, .2, alfa: .2);
    _manchas(c, z, 8, 0xff204868, .2, alfa: .25);
  },
};

/// Friso liso, con sus manchas y lo sucio del pie.
void _bRepello(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xfff4f3f0));
  _manchas(c, z, 34, 0xff8c8478, .55, alfa: .10);
  _manchas(c, z, 30, 0xffffffff, .5, alfa: .22);
  _chorreras(c, 0, w, .0, .9, 12, 0x807868);
  _grano(c, z, 2600, .010, .10);
  _grieta(c, Offset(_r(.4, 2.6), 1.0), 1.4, 1.1, .008, 0x55605850);
  for (var i = 0; i < 46; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), h - _r(0, .22)), width: _r(.1, .5), height: _r(.04, .16)), _p(const [0x30706050, 0x28907c60][i % 2], .03));
  }
  _pie(c, w, h, .14);
}

/// Friso viejo: descascarado, con moho abajo y chorreras negras arriba.
void _bViejo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffeeece6));
  _manchas(c, z, 50, 0xff8c8070, .6, alfa: .20);
  _manchas(c, z, 40, 0xffffffff, .5, alfa: .30);
  _chorreras(c, 0, w, 0, 1.6, 40, 0x504c44);
  for (var i = 0; i < 16; i++) {
    final o = Offset(_r(0, w), _r(h * .35, h)), t = _r(.06, .24);
    final r = Path()..addPolygon([for (var k = 0; k < 9; k++) o + Offset(cos(k * .7) * t * _r(.5, 1.3), sin(k * .7) * t * _r(.4, .9))], true);
    c
      ..drawPath(r.shift(const Offset(-.008, -.008)), _p(0x55403830))
      ..drawPath(r, _p(_tono(0xffc4b8a4, _r(.9, 1.08))));
  }
  _grano(c, z, 3600, .012, .16);
  for (var i = 0; i < 3; i++) {
    _grieta(c, Offset(_r(.2, 3), _r(.2, 1.4)), _r(.8, 2.2), 1.6, .010, 0x88504840);
  }
  for (var i = 0; i < 110; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), h - _r(0, .5) * _r(.2, 1)), width: _r(.08, .45), height: _r(.05, .22)), _p(const [0x44403c30, 0x33586048, 0x3a2c2824][i % 3], .03));
  }
  _pie(c, w, h, .22);
}

/// Bloques de cemento de 40 × 20, con la junta hundida: el canto de arriba con luz y el de abajo con sombra.
void _bBloque(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffa09a90));
  _grano(c, z, 1800, .010, .2);
  for (var f = 0; f < 16; f++) {
    for (var x = f.isOdd ? -.2 : .0; x < w; x += .4) {
      final q = _b(x + .009, f * .2 + .009, x + .391, f * .2 + .191), k = _tono(0xffe6e0d4, _r(.86, 1.06));
      c
        ..drawRect(q, _p(k))
        ..drawRect(_b(q.left, q.top, q.right, q.top + .012), _p(0x66ffffff))
        ..drawRect(_b(q.left, q.bottom - .014, q.right, q.bottom), _p(0x55403830))
        ..drawRect(_b(q.right - .010, q.top, q.right, q.bottom), _p(0x33403830));
    }
  }
  _grano(c, z, 6000, .010, .22);
  _manchas(c, z, 26, 0xff605850, .4, alfa: .16);
  _chorreras(c, 0, w, 0, 1.0, 14, 0x5c564c);
  _pie(c, w, h, .16);
}

/// Ladrillo rosado con la junta blanca, gruesa, y cada pieza con su relieve (fotos 46 y 48).
void _bLadrillo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffece0d4));
  _manchas(c, z, 20, 0xff8c7868, .3, alfa: .2);
  const l = .22, a = .10;
  for (var f = 0; f < 16; f++) {
    for (var x = f.isOdd ? -l / 2 : .0; x < w; x += l) {
      final q = _b(x + .013, f * a + .013, x + l - .013, (f + 1) * a - .013), k = _tono(const [0xffc0705c, 0xffb86450, 0xffcc8068, 0xffa85848][_azar.nextInt(4)], _r(.92, 1.08));
      c
        ..drawRect(q.shift(const Offset(.005, .006)), _p(0x88604840))
        ..drawRect(q, _p(k))
        ..drawRect(_b(q.left, q.top, q.right, q.top + .012), _p(_tono(k, 1.22)))
        ..drawRect(_b(q.left, q.bottom - .010, q.right, q.bottom), _p(_tono(k, .72)));
    }
  }
  _grano(c, z, 2600, .007, .22);
}

void _bPiedra(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _piedras(c, z, 0xffe4dcc8, 0xffa89c88, .34);
  _manchas(c, z, 30, 0xffb89c70, .3, alfa: .25);
  _manchas(c, z, 20, 0xff706c64, .3, alfa: .22);
  _grano(c, z, 3000, .010, .2);
}

void _bGrama(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff6c7c3c));
  _manchas(c, z, 40, 0xff94844c, .6, alfa: .45);
  _manchas(c, z, 40, 0xff3c5c24, .5, alfa: .4);
  for (var i = 0; i < 5200; i++) {
    final o = Offset(_r(0, w), _r(0, h));
    c.drawLine(o, o + Offset(_r(-.03, .03), -_r(.03, .09)), _raya(_tono(const [0xff7c9840, 0xff5c8030, 0xffa0a458, 0xff486c28][i % 4], _r(.8, 1.2)), .010));
  }
}

void _bTierra(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffd8b890));
  _manchas(c, z, 40, 0xff8c6844, .4, alfa: .3);
  _manchas(c, z, 40, 0xfff4dcb4, .4, alfa: .35);
  _grano(c, z, 7000, .013, .4);
}

void _bRojaLoza(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xffb49c88));
  for (var i = 0; i < 5; i++) {
    for (var j = 0; j < 5; j++) {
      final q = _b(i * .3 + .006, j * .3 + .006, i * .3 + .294, j * .3 + .294);
      c.drawRect(q, _p(_tono(0xffb85c40, _r(.86, 1.12))));
      _manchas(c, q, 3, 0xff6c3020, .1, alfa: .3);
      c.drawRect(_b(q.left, q.top, q.right, q.top + .010), _p(0x33ffffff));
    }
  }
  _grano(c, _b(0, 0, w, h), 1200, .008, .2);
}

/// Un hierro blanco, con su lado en sombra.
void _bHierro(Canvas c, Offset a, Offset b, double g) => c
  ..drawLine(a, b, _raya(0xff9c9c9c, g))
  ..drawLine(a - Offset(g * .16, g * .16), b - Offset(g * .16, g * .16), _raya(0xffffffff, g * .56));

/// Ventana de vidrio oscuro con su marco y su reja adelante.
void _bVentana(Canvas c, double w, double h, double paso, int filas) {
  final z = _b(0, 0, w, h), v = z.deflate(.05);
  c
    ..drawRect(z, _p(0xfff0f0ee))
    ..drawRect(v, _baja(v, const [0xff505c68, 0xff343c46, 0xff262c34]))
    ..drawPath(_poli([(w * .16, .05), (w * .34, .05), (w * .12, h - .05), (.05, h - .05), (.05, h * .4)]), _p(0x22e0f0ff))
    ..drawRect(_b(v.left, v.top, v.right, v.top + .06), _p(0x88000000, .015))
    ..drawRect(_b(v.left, v.top, v.left + .035, v.bottom), _p(0x66000000, .012));
  final n = (w / paso).round();
  for (var i = 1; i < n; i++) {
    _bHierro(c, Offset(w * i / n, .04), Offset(w * i / n, h - .04), .026);
  }
  for (var i = 1; i < filas + 1; i++) {
    _bHierro(c, Offset(.04, h * i / (filas + 1)), Offset(w - .04, h * i / (filas + 1)), .024);
  }
  c.drawRect(z.deflate(.022), _raya(0xffdcdcd8, .044));
  c.drawRect(z.deflate(.044), _raya(0xffa8a8a4, .008));
}

/// Puerta de tableros.
void _bPuerta(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xfff6f6f4));
  for (final (x0, y0, x1, y1) in [for (final (a, b) in const [(.12, .62), (.74, 1.24), (1.36, 1.96)]) ...[(.11, a, w / 2 - .045, b), (w / 2 + .045, a, w - .11, b)]]) {
    final q = _b(x0, y0, x1, y1);
    c
      ..drawRect(q, _p(0xffb4b4b0))
      ..drawRect(_b(x0 + .012, y0 + .014, x1, y1), _p(0xffffffff))
      ..drawRect(_b(x0 + .028, y0 + .030, x1 - .018, y1 - .018), _p(0xffeaeae6))
      ..drawRect(_b(x0 + .028, y1 - .026, x1 - .018, y1 - .018), _p(0xffc4c4c0));
  }
  _manchas(c, z, 8, 0xff807868, .3, alfa: .10);
  c
    ..drawRect(z, _raya(0xffa09c94, .022))
    ..drawCircle(Offset(w - .075, h * .53), .032, _p(0xff706c60))
    ..drawCircle(Offset(w - .078, h * .527), .024, _p(0xffd8d4c4));
  _pie(c, w, h, .08);
}

/// Puerta de barrotes, con la de adentro cerrada y oscura.
void _bPuertaReja(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff3c342e, 0xff2c2622]));
  _barrotes(c, z.deflate(.05), .105, 0xffffffff, .026, travesanos: 0);
  for (final y in [.05, h * .36, h * .50, h - .06]) {
    _bHierro(c, Offset(.03, y), Offset(w - .03, y), .036);
  }
  c
    ..drawRect(_b(.05, h * .36, w - .05, h * .50), _p(0xffe4e4e2))
    ..drawRect(z.deflate(.022), _raya(0xffd8d8d6, .046))
    ..drawCircle(Offset(w - .10, h * .43), .026, _p(0xff484440));
}

/// Portón de lámina de dos hojas, con sus paños y su marco.
void _bPortonB(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xfff2f2f0));
  for (var i = 0; i < 2; i++) {
    final x0 = i * w / 2 + .05, x1 = (i + 1) * w / 2 - .05;
    for (final (a, b) in const [(.06, .74), (.84, 1.52), (1.62, 2.34)]) {
      final q = _b(x0 + .03, a, x1 - .03, b);
      c
        ..drawRect(q, _p(0xffa8a8a6))
        ..drawRect(_b(q.left + .016, q.top + .018, q.right, q.bottom), _p(0xfffafaf8))
        ..drawRect(_b(q.left + .03, q.top + .034, q.right - .02, q.bottom - .02), _p(0xffe6e6e4));
    }
  }
  c
    ..drawRect(_b(w / 2 - .018, 0, w / 2 + .018, h), _p(0xff8c8c88))
    ..drawRect(_b(w / 2 + .03, h * .52, w / 2 + .12, h * .55), _p(0xff605c58));
  _manchas(c, z, 16, 0xff907c60, .3, alfa: .14);
  _chorreras(c, 0, w, .3, 1.2, 12, 0x906c48);
  _pie(c, w, h, .14);
}

/// Lámina acanalada.
void _bCorrugado(Canvas c, double w, double h) {
  const l = .12;
  for (var x = .0; x < w - .001; x += l) {
    final z = _b(x, 0, x + l, h);
    c.drawRect(z, _cruza(z, const [0xffb4b4b2, 0xfffcfcfa, 0xffe8e8e6, 0xff9c9c9a], const [0, .34, .62, 1]));
  }
  final z = _b(0, 0, w, h);
  _manchas(c, z, 14, 0xff906c48, .3, alfa: .14);
  for (final y in [.04, h - .04]) {
    c.drawLine(Offset(0, y), Offset(w, y), _raya(0xffc8c8c6, .05));
  }
  _pie(c, w, h, .12);
}

/// La reja de rizos de la esquina (foto 41): barrotes, y entre ellos las volutas de hierro.
void _bRizos(Canvas c, double w, double h) {
  for (var x = .0; x <= w + .01; x += .25) {
    _bHierro(c, Offset(x, 0), Offset(x, h), .030);
  }
  for (final y in [.03, h * .30, h * .72, h - .03]) {
    _bHierro(c, Offset(0, y), Offset(w, y), .034);
  }
  for (final (y, t) in [(h * .06, .085), (h * .78, .075)]) {
    _rizos(c, 0, w, y, t, 0xfff0f0f0, .020);
  }
  for (var x = .125; x < w; x += .25) {
    _bHierro(c, Offset(x, h * .30), Offset(x, h * .72), .018);
    for (final s in const [-1.0, 1.0]) {
      for (final v in const [-1.0, 1.0]) {
        c.drawPath(
          Path()
            ..moveTo(x, h * .51)
            ..cubicTo(x + s * .02, h * .51 + v * .16, x + s * .11, h * .51 + v * .20, x + s * .09, h * .51 + v * .30)
            ..cubicTo(x + s * .07, h * .51 + v * .36, x + s * .02, h * .51 + v * .33, x + s * .045, h * .51 + v * .27),
          _raya(0xffe4e4e4, .017),
        );
      }
    }
    c.drawCircle(Offset(x, h * .51), .034, _p(0xfff4f4f4));
  }
}

void _bBalaustre(Canvas c, double w, double h) {
  const p = [(.46, .0), (.46, .05), (.30, .08), (.24, .13), (.38, .22), (.44, .32), (.34, .46), (.20, .58), (.17, .72), (.26, .80), (.20, .85), (.44, .92), (.46, 1.0)];
  final r = Path();
  for (final (i, (a, y)) in p.reversed.indexed) {
    i == 0 ? r.moveTo(w / 2 - a * w, (1 - y) * h) : r.lineTo(w / 2 - a * w, (1 - y) * h);
  }
  for (final (a, y) in p) {
    r.lineTo(w / 2 + a * w, (1 - y) * h);
  }
  c.drawPath(r..close(), _cruza(_b(0, 0, w, h), const [0xff94949a, 0xffffffff, 0xfff4f4f2, 0xff88888c], const [.05, .36, .6, .95]));
}

/// La reja de la flor (foto 102): barrotes cruzados y los tallos curvos con sus capullos.
void _bFlor(Canvas c, double w, double h) {
  for (var x = .0; x <= w + .01; x += .16) {
    _bHierro(c, Offset(x, 0), Offset(x, h), .018);
  }
  for (var y = .0; y <= h + .01; y += .28) {
    _bHierro(c, Offset(0, y), Offset(w, y), .018);
  }
  for (final (x, s) in [(w * .22, 1.0), (w * .36, 1.0), (w * .78, -1.0), (w * .64, -1.0)]) {
    final punta = Offset(x + s * .05, h * .30);
    c.drawPath(
      Path()
        ..moveTo(x + s * .75, h - .03)
        ..cubicTo(x + s * .25, h * .95, x - s * .10, h * .70, punta.dx, punta.dy),
      _raya(0xffffffff, .034),
    );
    c.drawPath(_poli([(punta.dx, punta.dy - .17), (punta.dx + .055, punta.dy - .05), (punta.dx, punta.dy + .02), (punta.dx - .055, punta.dy - .05)]), _p(0xffffffff));
  }
  c.drawRect(_b(0, 0, w, h).deflate(.03), _raya(0xffececec, .062));
}

/// Los paños del mural (fotos 85 y 99): piedrita beige con la franja gris quebrada.
void _bMural(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xfff0f0ec))
    ..drawRect(z.deflate(.06), _p(0xffc8b49c));
  _grano(c, z.deflate(.06), 5200, .012, .32);
  _manchas(c, z.deflate(.06), 14, 0xff8c7458, .3, alfa: .2);
  for (final (g, k) in const [(.17, 0xffe8e8e4), (.12, 0xff70747c)]) {
    c.drawPath(
      Path()
        ..moveTo(.06, h * .40)
        ..lineTo(w * .40, h * .40)
        ..lineTo(w * .54, h * .60)
        ..lineTo(w - .06, h * .60),
      Paint()
        ..color = Color(k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = g,
    );
  }
}

/// La rueda de adorno (foto 28): el aro, los ocho rayos y el centro.
void _bRueda(Canvas c, double w, double h) {
  final o = Offset(w / 2, h / 2), r = w / 2 - .01;
  c.drawCircle(o, r - .06, _p(0xff484844));
  for (var k = 0; k < 8; k++) {
    final a = k * pi / 4, d = Offset(cos(a), sin(a));
    c
      ..drawLine(o + d * .12, o + d * (r - .10), _raya(0xff707068, .115))
      ..drawLine(o + d * .12 - const Offset(.012, .014), o + d * (r - .10) - const Offset(.012, .014), _raya(0xffe8e8e0, .078));
  }
  c
    ..drawCircle(o, r - .075, _raya(0xff84847c, .15))
    ..drawCircle(o - const Offset(.008, .010), r - .075, _raya(0xffecece4, .110))
    ..drawCircle(o, .155, _p(0xff84847c))
    ..drawCircle(o - const Offset(.010, .012), .130, _p(0xfff0f0e8))
    ..drawCircle(o, .055, _p(0xff8c8c84));
}

void _bMata(Canvas c, double w, double h, int verde, List<int> flores) {
  _follaje(c, Offset(w / 2, h * .55), w * .92, h * .86, verde, 520, .10);
  for (var i = 0; i < 74; i++) {
    final a = _r(0, 2 * pi), k = sqrt(_azar.nextDouble()) * .9, o = Offset(w / 2 + cos(a) * w * .44 * k, h * .50 + sin(a) * h * .40 * k), f = flores[i % flores.length];
    for (var p = 0; p < 7; p++) {
      c.drawCircle(o + Offset(_r(-.035, .035), _r(-.03, .03)), _r(.010, .022), _p(_tono(f, _r(.8, 1.2))));
    }
  }
  c.drawRect(_b(w * .46, h * .86, w * .54, h), _p(0xff4c3c28));
}

/// La mata de lechosa: hojas grandes y partidas, y las frutas en el tallo.
void _bPapaya(Canvas c, double w, double h) {
  c.drawPath(_poli([(w / 2 - .035, h), (w / 2 - .022, h * .34), (w / 2 + .022, h * .34), (w / 2 + .035, h)]), _p(0xff9c9478));
  for (var i = 0; i < 6; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(w / 2 + _r(-.08, .08), h * _r(.46, .62)), width: .10, height: .15), _p(_tono(const [0xff6c8c34, 0xffd0a034][i % 2], _r(.85, 1.1))));
  }
  for (var i = 0; i < 13; i++) {
    final a = -pi / 2 + (i - 6) * .34, o = Offset(w / 2, h * .36), l = _r(.36, .52), p = o + Offset(cos(a) * l, sin(a) * l * .72 + (i - 6).abs() * .035);
    c.drawLine(o, p, _raya(0xffa8b468, .016));
    for (var k = 0; k < 7; k++) {
      final g = a + (k - 3) * .52, q = p + Offset(cos(g), sin(g)) * .19, n = Offset(-sin(g), cos(g)) * .034, m = p + Offset(cos(g), sin(g)) * .10;
      c.drawPath(_poli([(p.dx, p.dy), ((m + n).dx, (m + n).dy), (q.dx, q.dy), ((m - n).dx, (m - n).dy)]), _p(_tono(0xff7cb03c, _r(.7, 1.2))));
    }
  }
}

/// Una mata de hojas anchas.
void _bPlanta(Canvas c, double w, double h) {
  for (var i = 0; i < 34; i++) {
    final a = -pi / 2 + _r(-1.35, 1.35), l = _r(.30, .52) * h, o = Offset(w / 2 + _r(-.05, .05), h - .01), p = o + Offset(cos(a) * l * .9, sin(a) * l * 1.6 + a.abs() * .02), m = Offset.lerp(o, p, .55)!, n = Offset(-(p - o).dy, (p - o).dx) / (p - o).distance * _r(.04, .075);
    final k = _tono(const [0xff3c7c34, 0xff5c9c3c, 0xff2c6430][i % 3], .6 + .7 * i / 34);
    c
      ..drawPath(
        Path()
          ..moveTo(o.dx, o.dy)
          ..quadraticBezierTo(m.dx + n.dx, m.dy + n.dy, p.dx, p.dy)
          ..quadraticBezierTo(m.dx - n.dx, m.dy - n.dy, o.dx, o.dy),
        _p(k),
      )
      ..drawLine(o, p, _raya(_tono(k, 1.35), .008));
  }
}

void _bPalma(Canvas c, double w, double h) {
  c.drawPath(_poli([(w / 2 - .20, h), (w / 2 - .10, h * .36), (w / 2 + .10, h * .36), (w / 2 + .16, h)]), _p(0xff8c8070));
  for (var y = h * .38; y < h; y += .22) {
    c.drawLine(Offset(w / 2 - .16, y), Offset(w / 2 + .14, y), _raya(0x88504438, .03));
  }
  for (var i = 0; i < 16; i++) {
    final a = i / 16 * 2 * pi + .1, o = Offset(w / 2, h * .34), p = o + Offset(cos(a) * w * .47, sin(a) * h * .22 + .7 * cos(a).abs());
    final m = Offset.lerp(o, p, .5)! + const Offset(0, -.55);
    for (var k = 0; k <= 26; k++) {
      final t = k / 26, q = Offset.lerp(Offset.lerp(o, m, t), Offset.lerp(m, p, t), t)!, l = .62 * sin(pi * (.15 + .8 * t));
      for (final s in const [-1.0, 1.0]) {
        c.drawLine(q, q + Offset(s * l * .45, l), _raya(_tono(const [0xff6c8c34, 0xffa0a040, 0xff4c7030][(i + k) % 3], _r(.75, 1.15)), .05));
      }
    }
  }
}

/// El espaldar del banco de la placita (foto 89): hierro negro con sus corazones.
void _bBanco(Canvas c, double w, double h) {
  const k = 0xff34363c;
  c
    ..drawPath(
      Path()
        ..moveTo(.03, h)
        ..lineTo(.03, h * .28)
        ..quadraticBezierTo(w * .25, h * .02, w * .5, h * .06)
        ..quadraticBezierTo(w * .75, h * .02, w - .03, h * .28)
        ..lineTo(w - .03, h),
      _raya(k, .036),
    )
    ..drawLine(Offset(.03, h - .04), Offset(w - .03, h - .04), _raya(k, .03))
    ..drawLine(Offset(.03, h * .36), Offset(w - .03, h * .36), _raya(k, .026));
  for (var x = .14; x < w - .05; x += .11) {
    c.drawLine(Offset(x, h * .36), Offset(x, h - .04), _raya(k, .016));
  }
  for (final x in [w * .22, w * .5, w * .78]) {
    for (final s in const [-1.0, 1.0]) {
      c.drawPath(
        Path()
          ..moveTo(x, h * .34)
          ..cubicTo(x + s * .15, h * .24, x + s * .10, h * .12, x, h * .20),
        _raya(k, .02),
      );
    }
  }
}

/// La reja oxidada del terreno (foto 78).
void _bMalla(Canvas c, double w, double h) {
  for (var x = .0; x <= w + .01; x += .125) {
    c.drawLine(Offset(x, 0), Offset(x, h), _raya(_tono(0xffd8d0c8, _r(.7, 1.1)), .014));
  }
  for (var y = .0; y <= h + .01; y += .19) {
    c.drawLine(Offset(0, y), Offset(w, y), _raya(_tono(0xffd8d0c8, _r(.7, 1.1)), .014));
  }
  for (final x in [.03, w * .44, w * .80, w - .03]) {
    c.drawLine(Offset(x, 0), Offset(x, h), _raya(0xffe8e0d8, .05));
  }
  for (final y in [.03, h - .03]) {
    c.drawLine(Offset(0, y), Offset(w, y), _raya(0xffe8e0d8, .05));
  }
}
