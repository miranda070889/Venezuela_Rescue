// Vista Hermosa: las casas de enfrente, lo lejano, el suelo y lo suelto (ver pintar_vista_hermosa.dart).
part of 'pintar_calle.dart';

// --- Al frente (fotos 8, 9, 11 y 12) ----------------------------------------------------------------

/// La fachada del portón blanco, en los puntos de la foto 12. Por los barrotes se ve la casa.
void _vPorton(Canvas c, double w, double h) {
  c
    ..scale(w / 1124, h / 452)
    ..translate(-102, -150);
  const blanco = 0xffd2d4da, marino = 0xff1c3268, hierro = 0xffc2beb8;
  // La viga de arriba, las columnas y las cabillas.
  for (final x in const [510.0, 518.0, 526.0, 534.0]) {
    c.drawLine(Offset(x, 154), Offset(x, 190), _raya(0xff5c4a44, 2));
  }
  c.drawPath(_poli([(102, 190), (486, 192), (486, 186), (535, 186), (535, 194), (1180, 196), (1180, 188), (1226, 188), (1226, 224), (102, 222)]), _baja(_b(102, 186, 1226, 224), const [0xffe8eaee, 0xffc2c6d0]));
  for (final (a, b) in const [(102.0, 174.0), (1176.0, 1226.0)]) {
    c.drawRect(_b(a, 220, b, 602), _cruza(_b(a, 220, b, 602), const [0xffb4b8c2, 0xffdcdee4, 0xffbcc0ca]));
  }
  // El paño azul marino con sus balaustres.
  c
    ..drawRect(_b(170, 222, 503, 292), _baja(_b(170, 222, 503, 292), const [0xff182a58, marino]))
    ..drawRect(_b(174, 442, 368, 602), _baja(_b(174, 442, 368, 602), const [marino, 0xff182a56]))
    ..drawRect(_b(168, 290, 503, 299), _p(blanco))
    ..drawRect(_b(364, 294, 382, 602), _p(blanco));
  _balaustres(c, _b(178, 298, 366, 443), 8, 0xffe4e6ea);
  // La puerta de hierro.
  void hoja(Rect z, double paso) {
    for (var x = z.left + paso / 2; x < z.right; x += paso) {
      c
        ..drawLine(Offset(x + 1.5, z.top), Offset(x + 1.5, z.bottom), _raya(0xff77736e, 7))
        ..drawLine(Offset(x, z.top), Offset(x, z.bottom), _raya(hierro, 5));
    }
  }

  c.drawRect(_b(384, 300, 503, 590), _p(0xff85827e));
  hoja(_b(390, 306, 498, 428), 10.5);
  hoja(_b(390, 468, 498, 580), 10.5);
  for (final y in const [434.0, 444.0, 454.0, 463.0]) {
    c.drawLine(Offset(398, y), Offset(498, y), _raya(hierro, 5));
  }
  c.drawRect(_b(386, 302, 502, 586), _raya(hierro, 8));
  // El portón corredizo: barrotes, la franja de los rectángulos y la plancha.
  hoja(_b(514, 230, 1174, 350), 12.6);
  hoja(_b(514, 484, 1168, 604), 12.6);
  c
    ..drawLine(const Offset(512, 230), const Offset(1176, 228), _raya(hierro, 7))
    ..drawRect(_b(512, 428, 1168, 484), _baja(_b(512, 428, 1168, 484), const [0xffcac7c2, 0xffaaa7a3]))
    ..drawLine(const Offset(512, 354), const Offset(1170, 354), _raya(hierro, 8))
    ..drawLine(const Offset(512, 598), const Offset(1168, 600), _raya(0xff9a9690, 7));
  for (var i = 0; i < 4; i++) {
    final x = 516 + i * 164.0;
    c
      ..drawLine(Offset(x, 350), Offset(x, 430), _raya(hierro, 9))
      ..drawLine(Offset(x + 154, 350), Offset(x + 154, 430), _raya(hierro, 9))
      ..drawRect(_b(x + 22, 379, x + 130, 409), _raya(0xff7c7874, 8))
      ..drawRect(_b(x + 21, 378, x + 129, 408), _raya(0xffd2cec8, 6))
      ..drawLine(Offset(x, 393), Offset(x + 20, 393), _raya(hierro, 7))
      ..drawLine(Offset(x + 132, 393), Offset(x + 154, 393), _raya(hierro, 7))
      ..drawRect(_b(x + 2, 386, x + 12, 401), _p(0xff8c6c54));
  }
  // El óxido.
  for (var i = 0; i < 70; i++) {
    final o = Offset(_r(514, 1120), _r(432, 482));
    c.drawLine(o, o + Offset(_r(6, 46), _r(-4, 4)), _raya(const [0x99885034, 0x66a86a44, 0x77644030][_azar.nextInt(3)], _r(.8, 2.4)));
  }
  c.drawLine(const Offset(853, 430), const Offset(853, 484), _raya(0x886c4a38, 2));
  // Contra el sol, la fachada queda en sombra; y lo sucio del pie. Solo sobre lo pintado.
  final pie = _b(102, 570, 1226, 602);
  c
    ..drawRect(
      _b(102, 150, 1226, 602),
      Paint()
        ..color = const Color(0x2c2c3450)
        ..blendMode = BlendMode.srcATop,
    )
    ..drawRect(pie, _baja(pie, const [0x00241e1c, 0xaa241e1c])..blendMode = BlendMode.srcATop);
}

void _vAzulFondo(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff0e1a38, 0xff182c5c, 0xff1b3062]));
  for (final x in const [3.1, 4.6, 5.9]) {
    _ventana(c, _b(x, y(2.1), x + .75, y(1.05)), 0xffc4c8d0, 0xff20242c, reja: 0xffc8ccd4, paso: .11);
  }
  c.drawRect(_b(1.8, y(2.1), 2.6, h), _p(0xffb8bcc6));
  _balaustres(c, _b(6.9, y(1.9), w, y(1.1)), 4, 0xffc8ccd4);
  _sombra(c, _b(0, 0, w, 1.0), .6);
}

/// La casa azul de la puerta blanca y, pegada, la turquesa (foto 11).
void _vAzul(Canvas c, double w, double h) {
  double y(double a) => h - a;
  const azul = 0xff1c62ac, menta = 0xff54988c;
  final r = _poli([(.45, y(2.35)), (5.5, y(3.55)), (5.5, h), (.45, h)]), otra = _poli([(5.5, y(3.55)), (w, y(2.2)), (w, h), (5.5, h)]);
  // El portoncito blanco del pasillo.
  c
    ..drawRect(_b(0, y(2.2), .42, y(.02)), _p(0xffb8bcc4))
    ..drawRect(_b(.04, y(2.1), .38, y(1.85)), _p(0xff4a5058))
    ..drawPath(r, _baja(_b(0, 0, w, h), const [0xff1a5698, azul, 0xff2268b0, 0xff174e8c]))
    ..drawPath(otra, _baja(_b(0, 0, w, h), const [0xff4a8a80, menta, 0xff44807a]))
    ..save()
    ..clipPath(
      Path()
        ..addPath(r, Offset.zero)
        ..addPath(otra, Offset.zero),
    );
  _manchas(c, _b(0, 0, w, h), 40, 0xff0c2c50, .6);
  c.drawPath(
    Path()
      ..moveTo(.45, y(2.2))
      ..quadraticBezierTo(3.2, y(2.45), 5.5, y(3.1)),
    _raya(0x88101c30, .014),
  );
  for (final x in const [.95, 4.15]) {
    _ventana(c, _b(x, y(2.0), x + .58, y(.92)), 0xffc8ccd6, 0xff2c2422, reja: 0xffc8ccd6, paso: .11);
    for (final a in const [1.72, 1.46, 1.2]) {
      c.drawLine(Offset(x, y(a)), Offset(x + .58, y(a)), _raya(0xffb8bcc6, .022));
    }
  }
  // El aire en su jaula, con el tubo.
  final jaula = _b(4.82, y(2.16), 5.62, y(1.76));
  c
    ..drawRect(_b(2.05, y(1.95), 2.98, y(.06)), _p(0xffe0e2e6))
    ..drawRect(_b(2.11, y(1.89), 2.92, y(.06)), _p(0xffbcc0c8))
    ..drawLine(Offset(2.16, y(1.0)), Offset(2.28, y(1.0)), _raya(0xff6c7078, .03))
    ..drawCircle(Offset(1.85, y(2.08)), .05, _p(0xff123c6c))
    ..drawLine(Offset(5.4, y(1.76)), Offset(5.36, y(.1)), _raya(0xff154a86, .05))
    ..drawRect(jaula.translate(0, .06), _p(0x66081428, .04))
    ..drawRect(jaula, _p(0xff74787a))
    ..drawRect(_b(5.1, y(2.1), 5.5, y(1.82)), _p(0xff34302c));
  _reja(c, jaula, .09, 0xffd8dade, .018);
  c.drawRect(jaula, _raya(0xffdcdee2, .03));
  _ventana(c, _b(6.3, y(1.95), 6.95, y(.95)), 0xffc8d0cc, 0xff2c3230, reja: 0xffc8d0cc, paso: .11);
  _ventana(c, _b(8.0, y(1.8), 8.65, y(.95)), 0xffc8d0cc, 0xff2c3230, reja: 0xffc8d0cc, paso: .11);
  _pie(c, w, h, .12);
  _follaje(c, Offset(6.0, y(.15)), 1.0, .5, 0xff456a34, 220, .07);
  _follaje(c, Offset(7.4, y(.12)), .9, .4, 0xff3c5e2e, 180, .07);
  c.restore();
  _filo(c, Offset(.2, y(2.38)), Offset(5.5, y(3.60)), .10, 0xff55504e, paso: .24, viga: 0xffa8acb4);
  _filo(c, Offset(5.5, y(3.60)), Offset(w, y(2.25)), .10, 0xff55504e, paso: .24, viga: 0xff8ca49c);
}

/// El segundo piso a medio hacer que asoma detrás de la casa azul.
void _vObra(Canvas c, double w, double h) {
  _ladrillos(c, _caja(3.2, .35, 6.4, h), 0xff6c6456, 0xff585044, w: .4, h: .2);
  _ladrillos(c, _caja(6.4, 1.15, w, h), 0xff605a50, 0xff4c463e, w: .4, h: .2);
  _manchas(c, _b(3.2, 1.2, w, h), 20, 0xff24201c, .6, alfa: .3);
  c.drawRect(_b(3.05, .24, 6.5, .40), _p(0xff7c7264));
  for (final x in const [5.0, 7.4, 8.6]) {
    for (var i = 0; i < 3; i++) {
      c.drawLine(Offset(x + i * .07, x < 6.4 ? 0 : .6), Offset(x + i * .07, x < 6.4 ? .3 : 1.2), _raya(0xff4a3c34, .02));
    }
  }
}

/// El techito sin terminar de la casa crema: la del portón le queda a la derecha.
void _vCrema(Canvas c, double w, double h) {
  double y(double a) => h - a;
  void poste(double x, double a) {
    final z = _b(x, y(2.55), x + .26, h);
    c.drawRect(z, _cruza(z, const [0xff4e4a44, 0xff8c867a, 0xff55504a]));
    _manchas(c, z, 8, 0xff1c1a18, .2, alfa: .5);
    if (a > 0) _ladrillos(c, _caja(x - .06, y(a), x + .34, h), 0xff8a8478, 0xff5c564c, w: .4, h: .2);
  }

  _ladrillos(c, _poli([(2.4, y(.52)), (3.0, y(.50)), (3.1, y(.34)), (3.8, y(.36)), (3.9, y(.62)), (w, y(.95)), (w, h), (2.4, h)]), 0xff7c766a, 0xff4c463e, w: .4, h: .2);
  poste(.10, 0);
  poste(2.25, .95);
  poste(w - .28, 1.2);
  // Los escombros.
  for (var i = 0; i < 16; i++) {
    c
      ..save()
      ..translate(_r(.4, 1.1), y(_r(.03, .30)))
      ..rotate(_r(-.5, .5))
      ..drawRect(_b(-.12, -.06, .12, .06), _p(_tono(0xff6c665c, _r(.6, 1.2))))
      ..restore();
  }
  c
    ..drawRect(_b(0, y(2.75), w, y(2.45)), _p(0xff4c2c24))
    ..drawRect(_b(0, y(2.75), w, y(2.66)), _p(0xff6a5c52))
    ..drawRect(_b(0, y(2.47), w, y(2.45)), _p(0x88100808));
}

void _vCremaFondo(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff6c6650, 0xffb0a888, 0xffa89e80]));
  _manchas(c, z, 24, 0xff6c5c40, .5);
  _ventana(c, _b(1.0, y(2.0), 2.0, y(.95)), 0xffd4d4cc, 0xff30383c);
  c
    ..drawLine(Offset(1.5, y(2.0)), Offset(1.5, y(.95)), _raya(0xffd4d4cc, .04))
    ..drawLine(Offset(1.0, y(1.7)), Offset(2.0, y(1.7)), _raya(0xffd4d4cc, .04))
    ..drawRect(_b(2.6, y(2.15), 3.5, h), _p(0xff5a5c50));
  _manchas(c, _b(0, y(.6), w, h), 22, 0xff7c5430, .3, alfa: .4);
  _sombra(c, _b(0, 0, w, .8), .6);
  _pie(c, w, h, .3);
}

void _rejasNegras(Canvas c, Rect z, List<double> cortes) {
  const n = 0xff18191b;
  _barrotes(c, z, .10, 0xff2a2c2e, .018, travesanos: 1);
  for (var i = 0; i + 1 < cortes.length; i++) {
    final p = _b(z.left + cortes[i], z.bottom - .72, z.left + cortes[i + 1], z.bottom);
    c
      ..drawRect(p, _p(0xff202224))
      ..drawRect(p.deflate(.06), _raya(0xff34373a, .02));
    _rizos(c, p.left + .1, p.right - .1, p.top + .25, .12, 0xff3c4044, .02);
  }
  for (final x in cortes) {
    c.drawLine(Offset(z.left + x, z.top), Offset(z.left + x, z.bottom), _raya(n, .11));
  }
  c
    ..drawLine(z.topLeft, z.topRight, _raya(n, .14))
    ..drawLine(Offset(z.left, z.bottom - .72), Offset(z.right, z.bottom - .72), _raya(n, .06));
}

/// La pared pintada de ladrillitos rosados con junta blanca.
void _ladrillosRosa(Canvas c, Rect z) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, _p(0xffd8c8c4));
  for (var f = 0; z.top + f * .115 < z.bottom; f++) {
    for (var x = z.left - (f.isOdd ? .14 : 0); x < z.right; x += .28) {
      c.drawRect(Rect.fromLTWH(x + .016, z.top + f * .115 + .016, .248, .083), _p(_tono(0xffa4574e, _r(.88, 1.12))));
    }
  }
  c.restore();
}

/// La casa de las rejas negras, por el frente. El callejón le queda a la derecha.
void _vEsquina(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final z = _b(0, 0, w, h);
  // La pared blanca del porche, en sombra.
  c.drawRect(z, _baja(z, const [0xff3a3a3a, 0xff8a8a84, 0xff6a6a64]));
  _ventana(c, _b(1.2, y(1.9), 2.0, y(1.05)), 0xff4a4a48, 0xff16181a);
  c.drawRect(_b(3.0, y(2.0), 3.8, h), _p(0xff1c1a1a));
  _follaje(c, Offset(4.8, y(.95)), 1.4, .7, 0xff2c3c28, 260, .08);
  _rejasNegras(c, _b(0, y(2.5), w, h), const [0, 1.8, 3.6, 4.9, 6.5]);
  _ladrillosRosa(c, _b(w - 1.55, y(.72), w - .06, h));
}

/// La misma casa por el callejón: la calle queda a la izquierda y el techo sube hacia adentro.
void _vEsquinaLado(Canvas c, double w, double h) {
  double y(double a) => h - a;
  c
    ..drawPath(_poli([(0, y(2.55)), (w, y(3.75)), (w, h), (0, h)]), _baja(_b(0, 0, w, h), const [0xffd8d8d4, 0xffa8a8a4]))
    ..drawRect(_b(0, y(2.5), w, h), _p(0xff77776f));
  _ventana(c, _b(1.2, y(1.9), 1.8, y(1.1)), 0xff5a5a58, 0xff16181a);
  _ventana(c, _b(3.2, y(1.9), 3.8, y(1.1)), 0xff5a5a58, 0xff16181a);
  c.drawRect(_b(2.2, y(2.0), 2.9, h), _p(0xff1c1a1a));
  _follaje(c, Offset(1.4, y(.95)), 1.6, .6, 0xff2c3c28, 260, .08);
  _rejasNegras(c, _b(0, y(2.5), w, h), const [0, 2.2, 4.5]);
  c
    ..drawLine(Offset(0, y(2.62)), Offset(w, y(3.80)), _raya(0xffe0dcd4, .12))
    ..drawLine(Offset(0, y(2.70)), Offset(w, y(3.87)), _raya(0xff5a3c34, .06));
}

void _vRosa(Canvas c, double w, double h) {
  _ladrillosRosa(c, _b(0, .12, w, h));
  _cana(c, _b(0, 0, w, .16), .16, const [0xff6c342c, 0xffb06858, 0xff5a2c26]);
  _sombra(c, _b(0, .16, w, .4), .4);
  _manchas(c, _b(0, .2, w, h), 24, 0xff4c3434, .5);
  _pie(c, w, h, .3);
}

/// El techo de lámina vieja, pardo de óxido, con sus remiendos blancos.
void _vTecho(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff6a5048, 0xff563e38, 0xff64483e]));
  _manchas(c, z, 70, 0xff2a1c1a, .6, alfa: .4);
  _manchas(c, z, 40, 0xff9a8478, .5, alfa: .35);
  for (var x = 0.0; x < w; x += .24) {
    c.drawLine(Offset(x, 0), Offset(x, h), _raya(0x44180c0c, .06));
  }
  c
    ..drawPath(_poli([(2.9, 0), (3.7, 0), (4.1, 2.2), (3.6, 2.4)]), _p(0xccd8d4cc, .05))
    ..drawRect(_b(w - .22, 0, w, h), _p(0xffd4d0c8))
    ..drawRect(_b(0, h - .10, w, h), _p(0xff8c8478))
    ..drawRect(_b(0, 0, w, .14), _p(0xffc4beb4));
}

void _vTurquesa(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final z = _b(0, y(2.95), w, h);
  c.drawRect(z, _baja(z, const [0xff3c8c80, 0xff58b8a4, 0xff3f9484]));
  _manchas(c, z, 26, 0xff184c44, .6);
  // De izquierda a derecha, desde lo lejos: reja verde, portón azul y balaustres.
  final a = _b(.3, y(2.35), 2.0, y(.1)), b = _b(2.5, y(2.45), 4.0, y(.06));
  c
    ..drawRect(a, _p(0xff22403a))
    ..drawRect(b, _p(0xff14222e));
  _reja(c, a, .14, 0xff6cb4a0, .03);
  _reja(c, b, .13, 0xff2c4c66, .035);
  _rizos(c, b.left, b.right, y(1.7), .16, 0xff2c4c66, .025);
  _rizos(c, b.left, b.right, y(.9), .16, 0xff2c4c66, .025);
  for (final t in const [2.35, 1.65]) {
    c.drawRect(_b(4.35, y(t + .04), 5.75, y(t - .64)), _p(0xff3c5c58));
    _balaustres(c, _b(4.4, y(t), 5.7, y(t - .62)), 8, 0xffe4e8e4);
  }
  c
    ..drawRect(_b(0, y(3.2), w, y(2.9)), _p(0xff3c3a3a))
    ..drawRect(_b(0, y(3.2), w, y(3.12)), _p(0xff807a74));
  _sombra(c, _b(0, y(2.9), w, y(2.45)), .5);
  _pie(c, w, h, .2);
}

void _vHileraB(Canvas c, double w, double h) {
  double y(double a) => h - a;
  const casas = [(.0, 5.0, 0xffd4ccb4, 2.8), (5.0, 10.5, 0xffc8c4bc, 2.95), (10.5, 14.5, 0xffa87c5c, 2.7), (14.5, 19.0, 0xffe0dcd2, 2.9), (19.0, 23.0, 0xff5caa98, 2.85)];
  for (final (i, (a, b, k, t)) in casas.indexed) {
    final z = _b(a, y(t), b, h);
    c.drawRect(z, _baja(z, [_tono(k, .8), k, _tono(k, .75)]));
    _manchas(c, z, 14, 0xff44403a, .5);
    if (i.isOdd) {
      // El porche con sus columnas blancas.
      final p = _b(a + .3, y(2.4), b - .3, y(.1));
      c.drawRect(p, _p(0xff2c2c2e));
      _reja(c, p, .14, 0xff4a4c4e, .025);
      for (var x = a + .2; x < b; x += 1.2) {
        final q = _b(x, y(2.5), x + .24, h);
        c.drawRect(q, _cruza(q, const [0xffa8a8a8, 0xfff0f0ee, 0xffa4a4a4]));
      }
    } else {
      final p = _b(b - 1.7, y(2.2), b - .5, y(.06));
      c.drawRect(p, _p(0xff34383a));
      _reja(c, p, .13, i == 0 ? 0xffe0dcd0 : 0xff7ca89c, .03);
      _ventana(c, _b(a + .5, y(2.0), b - 2.1, y(.95)), 0xffe4e0d4, 0xff30363a, reja: 0xffe0dcd0, paso: .14);
    }
    c
      ..drawRect(_b(a, y(t + .25), b, y(t - .05)), _p(i.isEven ? 0xff6a3c30 : 0xff55504e))
      ..drawRect(_b(a, y(t + .25), b, y(t + .19)), _p(0xff988c84));
    _sombra(c, _b(a, y(t - .05), b, y(t - .5)), .5);
  }
  _pie(c, w, h, .2);
}

/// La casa blanca del ventanal de rejas, al final del lado de enfrente (foto 3).
void _vRejas(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final z = _b(0, y(2.9), w, h), v = _b(.7, y(2.35), 3.9, y(1.05)), p = _b(4.5, y(2.3), 5.6, y(.1));
  c.drawRect(z, _baja(z, const [0xffc8c8c4, 0xffe2e2de, 0xffccccc6]));
  _manchas(c, z, 26, 0xff80807a, .5);
  c
    ..drawRect(v, _p(0xff34302e))
    ..drawRect(p, _p(0xff4a4642));
  for (var q = v.top; q <= v.bottom; q += .10) {
    c.drawLine(Offset(v.left, q), Offset(v.right, q), _raya(0xfff0f0ec, .03));
  }
  for (var i = 0; i < 4; i++) {
    final x = v.left + v.width * i / 3;
    c.drawLine(Offset(x, v.top), Offset(x, v.bottom), _raya(0xfff0f0ec, .05));
  }
  _reja(c, p, .12, 0xfff0f0ec, .03);
  _ventana(c, _b(6.2, y(2.1), 7.3, y(1.1)), 0xfff0f0ec, 0xff34383a, reja: 0xfff0f0ec, paso: .13);
  c
    ..drawRect(_b(0, y(3.12), w, y(2.80)), _p(0xff5c4c44))
    ..drawRect(_b(0, y(3.12), w, y(3.04)), _p(0xff8c8078))
    ..drawRect(_b(5.6, y(3.38), 6.5, y(3.10)), _p(0xffd8d8d4))
    ..drawCircle(Offset(5.85, y(3.24)), .10, _p(0xff55585a));
  _sombra(c, _b(0, y(2.80), w, y(2.4)), .5);
  _pie(c, w, h, .25);
}

// --- Lo lejos -------------------------------------------------------------------------------------------

void _vMangos(Canvas c, double w, double h) {
  double y(double a) => h - a;
  for (final (x, t) in const [(4.0, 5.5), (10.5, 6.0), (17.0, 5.0)]) {
    c
      ..drawLine(Offset(x, h), Offset(x + .3, y(t)), _raya(0xff4a3c30, .45))
      ..drawLine(Offset(x + .1, y(t * .6)), Offset(x - 1.4, y(t)), _raya(0xff4a3c30, .25))
      ..drawLine(Offset(x + .15, y(t * .6)), Offset(x + 1.8, y(t)), _raya(0xff4a3c30, .25));
  }
  for (final (x, a, l, t, k) in const [(4.2, 5.4, 7.6, 4.8, 0xff41602e), (17.0, 5.0, 8.6, 5.0, 0xff4a6c32), (10.6, 6.2, 8.2, 5.2, 0xff567a38)]) {
    _follaje(c, Offset(x, y(a)), l, t, k, 2600, .26);
    // Los racimos claros, donde les da el sol.
    for (var i = 0; i < 9; i++) {
      _follaje(c, Offset(x + _r(-.36, .36) * l, y(a + _r(-.1, .34) * t)), _r(.9, 1.7), _r(.6, 1.1), _tono(k, 1.35), 90, .20);
    }
  }
}

void _vArboleda(Canvas c, double w, double h) {
  for (var i = 0; i < 26; i++) {
    final t = 2.6 + 1.5 * sin(i * 2.4).abs() + _r(0, .8);
    _follaje(c, Offset(i / 25 * w, h - t * .52), 3.6, t, const [0xff52683e, 0xff5e7646, 0xff465c38][i % 3], 220, .42);
  }
  c
    ..drawRect(_b(0, h - 1.6, w, h), _p(0xff44563a))
    ..drawRect(
      _b(0, 0, w, h),
      Paint()
        ..color = const Color(0x40b8c4cc)
        ..blendMode = BlendMode.srcATop,
    );
}

/// El tanque de agua del barrio, amarillo, sobre sus patas.
void _vTorre(Canvas c, double w, double h) {
  for (final x in const [.75, 1.55, 2.45, 3.25]) {
    c.drawLine(Offset(x, 2.7), Offset(x + (x < 2 ? -.2 : .2), h), _raya(0xff5a605c, .11));
  }
  for (final y in const [4.0, 5.8]) {
    c
      ..drawLine(Offset(.65, y), Offset(3.35, y), _raya(0xff5a605c, .07))
      ..drawLine(Offset(.65, y), Offset(3.35, y + 1.6), _raya(0xff5a605c, .04))
      ..drawLine(Offset(3.35, y), Offset(.65, y + 1.6), _raya(0xff5a605c, .04));
  }
  final t = _b(.6, .45, 3.4, 2.7);
  c
    ..drawRect(t, _cruza(t, const [0xff8c7a34, 0xffd8c468, 0xffcab452, 0xff7a6828]))
    ..drawOval(_b(.6, .25, 3.4, .65), _p(0xffe0d084))
    ..drawRect(_b(.3, 2.62, 3.7, 2.76), _p(0xff5a605c));
  for (final y in const [1.2, 1.95]) {
    c.drawLine(Offset(.6, y), Offset(3.4, y), _raya(0x55504418, .04));
  }
  _chorreras(c, .6, 3.3, .6, 1.8, 14, 0xff6c3c1c);
}

/// El resplandor del sol que se pone detrás de las casas de enfrente.
void _vSol(Canvas c, double w, double h) => c
  ..save()
  ..translate(w / 2, h * .60)
  ..scale(1, .62)
  ..drawCircle(
    Offset.zero,
    w / 2,
    Paint()..shader = Gradient.radial(Offset.zero, w / 2 - .5, const [Color(0xfffffaea), Color(0xe6fff0d0), Color(0x70ffe2b8), Color(0x00ffe2b8)], const [0, .24, .55, 1]),
  )
  ..restore();

void _vCielo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff5c92cc, 0xff84b2de, 0xffb4d0e8, 0xffe4e6e4, 0xfff0e6d8], const [0, .35, .62, .82, 1]));
  // Nubes de la tarde: la panza gris violeta y el borde con sol.
  for (var i = 0; i < 26; i++) {
    final o = Offset(_r(0, w), _r(h * .04, h * .78)), t = _r(.8, 2.4) * (1.1 - .5 * o.dy / h);
    for (final (dy, k, a) in const [(-.45, 0xfffff6ea, .20), (-.1, 0xfff2eef0, .16), (.45, 0xff8c94a8, .13)]) {
      for (var j = 0; j < 34; j++) {
        final x = (_r(-1, 1) + _r(-1, 1)) * 4.6 * t, alto = (1 - (x / (9.4 * t)).abs()).clamp(0.0, 1.0);
        final q = Rect.fromCenter(center: o + Offset(x, dy * t * .6 - _r(0, .7) * t * alto), width: _r(1.0, 3.2) * t, height: _r(.3, .9) * t * (.4 + alto * .7));
        final p = Paint()
          ..color = Color(k).withValues(alpha: a)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, .18 * t);
        for (final l in [-w, 0.0, w]) {
          c.drawOval(q.shift(Offset(l, 0)), p);
        }
      }
    }
  }
}

// --- El suelo ----------------------------------------------------------------------------------------------

void _vAsfalto(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff625c5a));
  _manchas(c, z, 80, 0xff332e2e, .9, alfa: .14);
  _manchas(c, z, 40, 0xff8c8480, .8, alfa: .14);
  // La tierra rojiza que deja el agua.
  _manchas(c, z, 26, 0xff9a6a40, .7, alfa: .22);
  for (var i = 0; i < 46000; i++) {
    c.drawCircle(Offset(_r(0, w), _r(0, h)), _r(.006, .017), _p(const [0x44ffffff, 0x55141010, 0x3cc8a890][_azar.nextInt(3)]));
  }
  // Donde se peló el asfalto y asoma el cemento.
  for (var i = 0; i < 7; i++) {
    final o = Offset(_r(.8, w - .8), _r(.8, h - .8));
    for (var k = 0; k < 26; k++) {
      c.drawOval(Rect.fromCenter(center: o + Offset(_r(-.6, .6), _r(-.25, .25)), width: _r(.05, .35), height: _r(.03, .14)), _p(0x30b4aca0, .015));
    }
  }
  for (final (x, y, a, l) in const [(.0, 1.6, .1, 5.5), (5.2, .0, 1.5, 5.0), (8.5, 6.4, 3.3, 5.5), (2.2, 8.5, -1.2, 3.5)]) {
    _grieta(c, Offset(x, y), a, l, .016, 0x99242020);
  }
}

void _vAcera(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff8a7a6a));
  _manchas(c, z, 44, 0xff3e3028, .7, alfa: .22);
  _manchas(c, z, 26, 0xffbcaa94, .5, alfa: .22);
  _manchas(c, z, 14, 0xff8c5230, .5, alfa: .22);
  _grano(c, z, 5000, .012, .3);
  for (final x in const [1.43, 2.87]) {
    c
      ..drawLine(Offset(x, 0), Offset(x, h), _raya(0xaa3a3028, .03))
      ..drawLine(Offset(x + .02, 0), Offset(x + .02, h), _raya(0x33d8ccb8, .015));
    // El monte que sale por las juntas.
    _follaje(c, Offset(x, h - _r(.3, 1.2)), .10, .3, 0xff5c7438, 26, .04);
  }
  c
    ..drawRect(_b(0, h - .24, w, h), _p(0xff857868))
    ..drawLine(Offset(0, h - .24), Offset(w, h - .24), _raya(0xaa3a3028, .03));
  _grieta(c, const Offset(.2, .4), .5, 2.2, .016, 0x99342a24);
  _grieta(c, const Offset(3.2, 1.7), -1.2, 1.6, .016, 0x99342a24);
}

/// Cemento viejo de patio, manchado de agua y de aceite.
void _vPatio(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff8e8172));
  _manchas(c, z, 50, 0xff3c2e26, .8, alfa: .24);
  _manchas(c, z, 34, 0xffbcb4a4, .7, alfa: .26);
  _manchas(c, z, 12, 0xff8c5634, .7, alfa: .22);
  _grano(c, z, 6000, .013, .28);
  c
    ..drawLine(Offset(0, h * .5), Offset(w, h * .5), _raya(0x99362a22, .03))
    ..drawLine(Offset(w * .5, 0), Offset(w * .5, h), _raya(0x99362a22, .03));
  _grieta(c, Offset(.3, h * .8), -.3, 3.4, .022, 0xaa30261e);
  _grieta(c, Offset(w * .7, .1), 1.3, 2.4, .018, 0xaa30261e);
}

void _vGrama(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff6e6448));
  _manchas(c, z, 24, 0xff4a5c2c, .9, alfa: .5);
  for (var i = 0; i < 5200; i++) {
    final o = Offset(_r(0, w), _r(0, h));
    c.drawLine(o, o + Offset(_r(-.03, .03), -_r(.03, .10)), _raya(_tono(0xff5f8034, _r(.6, 1.35)), .014));
  }
}

void _vBordillo(Canvas c, double w, double h, int color) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, [_tono(color, 1.1), _tono(color, .72), _tono(color, .36)]));
  _manchas(c, z, 36, 0xff141210, .2, alfa: .4);
  for (var i = 0; i < 10; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), _r(0, h)), width: _r(.04, .2), height: _r(.02, .05)), _p(0x668a8074));
  }
  c.drawLine(const Offset(2.1, 0), Offset(2.1, h), _raya(0xff24211f, .02));
}

/// El agua que corre pegada a la acera (lo de arriba del dibujo), con el cielo reflejado.
void _vCuneta(Canvas c, double w, double h) {
  c.drawRect(_b(-.1, -.1, w + .1, h * .62), _p(0xff57504a, .03));
  final agua = Path()
    ..addPolygon([
      for (var x = 0.0; x <= w + .01; x += .1) Offset(x, .06 + .03 * sin(x / w * 2 * pi * 3)),
      for (var x = w; x >= -.01; x -= .1) Offset(x, .25 + .05 * sin(x / w * 2 * pi * 2) + .03 * sin(x / w * 2 * pi * 7)),
    ], true);
  c
    ..drawPath(agua, _p(0xff3c3c40))
    ..save()
    ..clipPath(agua);
  for (var i = 0; i < 34; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), _r(.05, .28)), width: _r(.1, .6), height: _r(.015, .05)), _p(const [0x99a8bccc, 0x99e4e8ea, 0x88607488][_azar.nextInt(3)], .010));
  }
  c.restore();
}

// --- Lo suelto -----------------------------------------------------------------------------------------

void _palo(Canvas c, double x, double g, double arriba, double h) {
  final z = _b(x - g / 2, arriba, x + g / 2, h);
  c.drawRect(z, _cruza(z, const [0xff8c8a84, 0xffdcd8cc, 0xffb4b0a4, 0xff66645e]));
  _chorreras(c, x - g / 2, x + g / 2 - .09, arriba + 1, 4, 8, 0xff5c4434);
}

void _vPoste(Canvas c, double w, double h) {
  // Centrado, para que no camine al girar la cámara.
  const x = .75;
  _palo(c, x, .17, .1, h);
  c
    ..drawLine(const Offset(x - .42, .75), const Offset(x + .42, .75), _raya(0xff5a5650, .07))
    ..drawLine(const Offset(x - .32, 1.15), const Offset(x + .32, 1.15), _raya(0xff5a5650, .06))
    // La lámpara de la calle.
    ..drawPath(
      Path()
        ..moveTo(x, 1.9)
        ..quadraticBezierTo(.5, 1.5, .24, 1.42),
      _raya(0xffa8a498, .05),
    )
    ..drawOval(_b(.02, 1.32, .36, 1.50), _p(0xff8c8c84))
    ..drawOval(_b(.05, 1.42, .32, 1.52), _p(0xffe8e4cc))
    ..drawRect(_b(x - .12, 2.6, x + .14, 2.95), _p(0xff3c4046));
  for (final dx in const [-.38, -.18, .18, .38]) {
    c.drawOval(Rect.fromCenter(center: Offset(x + dx, .68), width: .07, height: .14), _p(0xffc4beb0));
  }
  // El enredo de cables.
  for (var i = 0; i < 7; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(x + _r(-.1, .1), 2.2 + _r(-.2, .3)), width: _r(.2, .5), height: _r(.2, .5)), _raya(0xff1c1c1e, .014));
  }
}

/// El poste doble con los dos transformadores (fotos 6 y 8).
void _vPosteDoble(Canvas c, double w, double h) {
  _palo(c, .88, .19, .2, h);
  _palo(c, 1.14, .17, .45, h);
  c
    ..drawRect(_b(.25, .42, 1.85, .54), _p(0xff6a665e))
    ..drawRect(_b(.40, 2.5, 1.60, 2.60), _p(0xff6a665e));
  for (final x in const [.32, .60, 1.45, 1.78]) {
    c
      ..drawRect(_b(x - .015, .18, x + .015, .44), _p(0xff55524c))
      ..drawOval(_b(x - .06, .20, x + .06, .34), _p(0xffc0b8a8));
  }
  for (final x in const [.34, 1.50]) {
    final t = _b(x - .26, 1.35, x + .26, 2.30);
    c
      ..drawRRect(RRect.fromRectAndRadius(t, const Radius.circular(.08)), _cruza(t, const [0xff8c8e8c, 0xffe4e4de, 0xffc4c4be, 0xff767874]))
      ..drawOval(_b(t.left, 1.27, t.right, 1.47), _p(0xffd8d8d2))
      ..drawLine(Offset(t.left, 1.62), Offset(t.right, 1.62), _raya(0x66505450, .02))
      ..drawLine(Offset(t.left, 2.1), Offset(t.right, 2.1), _raya(0x66505450, .02));
    for (final dx in const [-.10, .10]) {
      c
        ..drawOval(_b(x + dx - .05, 1.05, x + dx + .05, 1.34), _p(0xff6c4c40))
        ..drawLine(Offset(x + dx, 1.08), const Offset(1.0, .5), _raya(0xff202022, .016));
    }
    c.drawPath(
      Path()
        ..moveTo(x, 2.3)
        ..quadraticBezierTo(x, 2.9, 1.0, 2.85),
      _raya(0xff1c1c1e, .022),
    );
  }
  for (var i = 0; i < 12; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(1.0 + _r(-.12, .12), _r(2.5, 3.6)), width: _r(.25, .6), height: _r(.2, .7)), _raya(0xff1a1a1c, .016));
  }
  c
    ..drawLine(const Offset(1.2, 3.5), const Offset(1.75, 3.35), _raya(0xffa8a498, .04))
    ..drawOval(_b(1.66, 3.28, 1.96, 3.46), _p(0xffc8c4b4));
}

/// La columna de cabillas que quedó esperando el concreto.
void _vCabilla(Canvas c, double w, double h) {
  const oxido = 0xff6e4030;
  for (final x in const [.06, .14, .22, .29]) {
    c.drawLine(Offset(x + _r(-.02, .02), _r(0, .15)), Offset(x, h), _raya(_tono(oxido, _r(.7, 1.15)), .018));
  }
  for (var y = .55; y < h; y += .22) {
    final d = _r(-.02, .02);
    c
      ..drawLine(Offset(.03, y), Offset(.32, y + d), _raya(0xff7c4c38, .016))
      ..drawLine(Offset(.05, y + .03), Offset(.30, y + .03 + d), _raya(0xff4a2c22, .010));
  }
}

/// El pizarrón del cafecito, recostado.
void _vAviso(Canvas c, double w, double h) {
  c
    ..save()
    ..translate(w * .5, h * .5)
    ..rotate(.11)
    ..drawRect(_b(-.36, -.58, .38, .60), _p(0xff6c625a))
    ..drawRect(_b(-.35, -.57, .36, .58), _p(0xff16181a));
  _letra(c, 'HAY', const Offset(.08, -.42), .20, 0xffe03a34);
  _letra(c, 'CAFÉ', const Offset(0, -.18), .22, 0xfff0f0ea);
  _letra(c, 'y algo', const Offset(0, .10), .18, 0xfff0f0ea);
  _letra(c, 'más...', const Offset(-.02, .34), .18, 0xfff0f0ea);
  c
    ..drawCircle(const Offset(-.24, -.42), .065, _raya(0xfff0f0ea, .014))
    ..drawCircle(const Offset(-.262, -.435), .009, _p(0xfff0f0ea))
    ..drawCircle(const Offset(-.218, -.435), .009, _p(0xfff0f0ea))
    ..drawArc(Rect.fromCircle(center: const Offset(-.24, -.42), radius: .036), .3, pi - .6, false, _raya(0xfff0f0ea, .012))
    ..restore();
}

void _vMedidor(Canvas c, double w, double h) {
  for (final (a, b, k) in const [(.40, .74, 0xffc8c2b8), (.02, .44, 0xffece6dc)]) {
    final z = _b(a, .04, b, h), pie = _b(a, h - .2, b, h);
    c
      ..drawRect(z, _cruza(z, [k, _tono(k, .86)]))
      ..drawRect(_b(a, .04, b, .10), _p(_tono(k, 1.05)))
      ..drawRect(_b(a + .10, .24, b - .10, .48), _p(0xff8a8a84))
      ..drawOval(_b(a + .14, .28, b - .14, .42), _p(0xff3c4040))
      ..drawRect(pie, _baja(pie, const [0x00241e1c, 0xaa241e1c]));
  }
}

void _vBolardo(Canvas c, double w, double h) {
  final z = _b(.03, .05, w - .03, h), pie = _b(.03, h - .2, w - .03, h);
  c
    ..drawRect(z, _cruza(z, const [0xff2a78b0, 0xff4aa4d8, 0xff246a9c]))
    ..drawOval(_b(.03, .0, w - .03, .12), _p(0xff66b4e0));
  _manchas(c, z, 8, 0xff8c8478, .12, alfa: .5);
  c.drawRect(pie, _baja(pie, const [0x00241e1c, 0xaa241e1c]));
}

void _vBalde(Canvas c, double w, double h) {
  final z = _b(.02, .06, w - .02, h);
  c
    ..drawPath(_poli([(.02, .06), (w - .02, .06), (w - .06, h), (.06, h)]), _cruza(z, const [0xffc0bcb0, 0xfff2eee4, 0xffaca89c]))
    ..drawOval(_b(.01, .0, w - .01, .12), _p(0xffd0ccc0))
    ..drawOval(_b(.04, .02, w - .04, .10), _p(0xff6c6a62));
}

/// El carro plateado con la maleta abierta.
void _vSedan(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final caja = _b(.06, y(1.02), w - .06, y(.36));
  c
    ..drawOval(_b(.0, y(.12), w, h), _p(0x99000000, .05))
    ..drawRect(_b(.14, y(.46), .42, y(.03)), _p(0xff131315))
    ..drawRect(_b(w - .42, y(.46), w - .14, y(.03)), _p(0xff131315))
    ..drawPath(_poli([(.30, y(1.45)), (w - .30, y(1.45)), (w - .10, y(.98)), (.10, y(.98))]), _p(0xff23282c))
    ..drawPath(_poli([(.26, y(1.82)), (w - .26, y(1.82)), (w - .16, y(1.50)), (.16, y(1.50))]), _baja(_b(0, y(1.82), w, y(1.5)), const [0xffb4b8bc, 0xff747a80]))
    ..drawRRect(RRect.fromRectAndRadius(caja, const Radius.circular(.10)), _baja(caja, const [0xffb0b6bc, 0xff8a9096, 0xff4c5054]))
    ..drawPath(_poli([(.30, y(1.22)), (w - .30, y(1.22)), (w - .40, y(.78)), (.40, y(.78))]), _p(0xff101214))
    ..drawRect(_b(.72, y(.64), w - .72, y(.52)), _p(0xffd4d4cc))
    ..drawRect(_b(.06, y(.46), w - .06, y(.36)), _p(0xff5c6064));
  for (final l in const [-1, 1]) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(w / 2 + l * .74, y(.86)), width: .24, height: .20), const Radius.circular(.03)), _p(0xffa82c28));
  }
}

void _vCarro(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final caja = _b(.08, y(.95), w - .08, y(.28));
  c
    ..drawOval(_b(.0, y(.12), w, h), _p(0x99000000, .05))
    ..drawRect(_b(.16, y(.36), .42, y(.02)), _p(0xff0e0e10))
    ..drawRect(_b(w - .42, y(.36), w - .16, y(.02)), _p(0xff0e0e10))
    ..drawPath(_poli([(.36, y(1.46)), (w - .36, y(1.46)), (w - .12, y(.90)), (.12, y(.90))]), _p(0xff1a1c20))
    ..drawPath(_poli([(.44, y(1.40)), (w - .44, y(1.40)), (w - .28, y(.98)), (.28, y(.98))]), _p(0xff4c5a66))
    ..drawRRect(RRect.fromRectAndRadius(caja, const Radius.circular(.10)), _baja(caja, const [0xff383c44, 0xff1a1c20]))
    ..drawRect(_b(.72, y(.62), w - .72, y(.48)), _p(0xffd0d0c8));
  for (final l in const [-1, 1]) {
    c.drawRect(Rect.fromCenter(center: Offset(w / 2 + l * .72, y(.76)), width: .18, height: .24), _p(0xffa02824));
  }
}

/// El perro de la cuadra, marrón, de perfil.
void _vPerro(Canvas c, double w, double h) {
  const k = 0xff6a4430;
  double y(double a) => h - a;
  c.drawOval(_b(.08, y(.05), .70, h), _p(0x77000000, .02));
  for (final (x, d) in const [(.18, .02), (.25, -.02), (.50, .02), (.57, -.01)]) {
    c.drawLine(Offset(x, y(.28)), Offset(x + d, y(.02)), _raya(_tono(k, d > 0 ? .75 : 1), .045));
  }
  c
    ..drawRRect(RRect.fromRectAndRadius(_b(.13, y(.42), .62, y(.24)), const Radius.circular(.08)), _baja(_b(0, y(.42), w, y(.24)), [_tono(k, 1.25), _tono(k, .75)]))
    ..drawPath(
      Path()
        ..moveTo(.15, y(.38))
        ..quadraticBezierTo(.04, y(.44), .06, y(.56)),
      _raya(k, .03),
    )
    ..drawLine(Offset(.58, y(.36)), Offset(.64, y(.48)), _raya(k, .10))
    ..drawOval(_b(.57, y(.58), .74, y(.44)), _p(_tono(k, 1.1)))
    ..drawOval(_b(.68, y(.53), .79, y(.45)), _p(_tono(k, .9)))
    ..drawPath(_poli([(.58, y(.55)), (.60, y(.62)), (.65, y(.57))]), _p(_tono(k, .7)))
    ..drawCircle(Offset(.78, y(.50)), .012, _p(0xff141010))
    ..drawCircle(Offset(.68, y(.53)), .010, _p(0xff141010));
}

void _vMonte(Canvas c, double w, double h) {
  for (var i = 0; i < 150; i++) {
    final x = w / 2 + (_r(-1, 1) + _r(-1, 1)) * w * .22, l = _r(.06, h - .04) * (1 - (x - w / 2).abs() / w), d = _r(-.10, .10);
    c.drawPath(
      Path()
        ..moveTo(x, h)
        ..quadraticBezierTo(x + d * .3, h - l * .6, x + d, h - l),
      _raya(_tono(0xff5f7c36, _r(.55, 1.35)), .012),
    );
  }
}
