part of 'pintar_calle.dart';

/// La Casa por dentro y por fuera (ver lib/boxeo/casa.dart). Lo de la calle y lo de la placa son los mismos dibujos
/// de Vista Hermosa y La Placa, con menos detalle; aquí va lo propio, según las fotos de la carpeta "casa 3d".
Future<Image> pintarCasa() {
  _azar = Random(41);
  return _pintar(planoCasa, planoCasa.zonas.values, {
    'hFachada': _hFachada,
    'hVidrio': _hVidrio,
    'hMarcos': _hMarcos,
    'hBarriga': _hBarriga,
    'hRejaPorche': (c, w, h) => _hRecta(c, w, h, 0xff17181b, .16),
    'hPanel': _hPanel,
    'hEstuco': (c, w, h) => _hEstuco(c, _b(0, 0, w, h)),
    'hFondoG': _hFondoG,
    'hPorche': _hPorche,
    'hBaldosa': _hBaldosa,
    'hMosaico': _hMosaico,
    'hMadera': _hMadera,
    'hPuerta': _hPuerta,
    'hAire': _hAire,
    'hManguera': _hManguera,
    'hBombillo': _hBombillo,
    'hMuroEsc': _hMuroEsc,
    'hEscalon': _hEscalon,
    'hBaranda': _hBaranda,
    'hPuertaEsc': _hPuertaEsc,
    'hNegro': (c, w, h) => _hPlano(c, w, h, 0xff1d1a1b),
    'hTurquesa': _hTurquesa,
    'hMarmol': _hMarmol,
    'hAmarillo': _hAmarillo,
    'hRosa': (c, w, h) => _hRosa(c, w, h, 0xffc27aa8),
    'hMagenta': _hMagenta,
    'hCemento': _hCemento,
    'hSol': _hSol,
    'hTechoS': _hTechoS,
    'hTechoP': _hTechoP,
    'hRejaP': _hRejaP,
    'hPorton': _hPorton,
    'hRosaBajo': (c, w, h) => _hRosa(c, w, h, 0xffc0669c),
    'hRojo': (c, w, h) => _hPlano(c, w, h, 0xff74261d),
    'hPatio': _hPatio,
    'hTras': _hTras,
    'hMuroPlaca': _hMuroPlaca,
    'hMuroNegro': _hMuroNegro,
    'hBeige': (c, w, h) => _pMuro(c, w, h, false),
    'hBorde': _hBorde,
    'hGrisPlano': (c, w, h) => _hPlano(c, w, h, 0xffa7a69e),
    'hLavadero': _hLavadero,
    'hCeleste': (c, w, h) => _hRosa(c, w, h, 0xff54aeb0),
    'hpTecho': _pTecho,
    'hpLamina': _pLamina,
    'hpPlateado': _pPlateado,
    'hpTeja': (c, w, h) => _pTejas(c, _b(0, 0, w, h), 0xffa8583c),
    'hpTejaGris': (c, w, h) => _pTejas(c, _b(0, 0, w, h), 0xff8c7a70),
    'hpAire': _hAirePlaca,
    'hpChimenea': _pChimenea,
    'hpCabillas': _pCabillas,
    'hpTubo': _pTubo,
    'hpPuebloA': (c, w, h) => _pPueblo(c, w, h, 5),
    'hpPuebloB': (c, w, h) => _pPueblo(c, w, h, 9),
    'hpPinos': _pPinos,
    'hpMango': _pMango,
    'hpMangoMata': _pMangoMata,
    'hpMangoFondo': _pMangoFondo,
    'hpLejos': _pLejos,
    'hpTierra': _pTierra,
    'hpCielo': _pCielo,
    'hvLadrillo': _vLadrillo,
    'hvMenta': _vMenta,
    'hvAmarilla': _vAmarilla,
    'hvFinIzq': _vFinIzq,
    'hvFinDer': _vFinDer,
    'hvBlanca': _vBlanca,
    'hvMuroBlanco': _vMuroBlanco,
    'hvCarport': _vCarport,
    'hvHileraA': _vHileraA,
    'hvPorton': _vPorton,
    'hvAzulFondo': _vAzulFondo,
    'hvAzul': _vAzul,
    'hvCrema': _vCrema,
    'hvCremaFondo': _vCremaFondo,
    'hvEsquina': _vEsquina,
    'hvEsquinaLado': _vEsquinaLado,
    'hvTecho': _vTecho,
    'hvTurquesa': _vTurquesa,
    'hvHileraB': _vHileraB,
    'hvRejas': _vRejas,
    'hvAsfalto': _vAsfalto,
    'hvAcera': _vAcera,
    'hvPatio': _vPatio,
    'hvBordillo': (c, w, h) => _vBordillo(c, w, h, 0xff8d8478),
    'hvBordilloAzul': (c, w, h) => _vBordillo(c, w, h, 0xff3f92b4),
    'hvAlero': _vAlero,
    'hvGrisLado': _vGrisLado,
    'hvPoste': _vPoste,
    'hvPosteDoble': _vPosteDoble,
    'hvMonte': _vMonte,
    ..._dentro,
  });
}

void _hPlano(Canvas c, double w, double h, int color) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(color));
  _manchas(c, z, 8, 0xff000000, w * .3, alfa: .14);
  _manchas(c, z, 8, 0xffffffff, w * .3, alfa: .07);
}

// --- La fachada (foto 36) ----------------------------------------------------------------------------------

void _hFachada(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xffa9aeaa, 0xff9fa5a1, 0xff949a96]));
  _manchas(c, z, 60, 0xffc4c9c2, .5, alfa: .22);
  _manchas(c, z, 50, 0xff6c726f, .45, alfa: .16);
  _grano(c, z, 5200, .008, .14);
  _chorreras(c, 0, w, .25, .9, 26, 0x565c5a);
  // La raya entre los dos pisos, y el canal negro sobre la entrada.
  c
    ..drawRect(_b(0, 1.02, w, 1.05), _p(0x55565c5a))
    ..drawRect(_b(0, .99, w, 1.02), _p(0x55d8dcd6))
    ..drawRect(_b(2.35, 1.09, w, 1.13), _p(0x55000000, .03))
    ..drawRect(_b(2.35, 1.03, w, 1.09), _p(0xff33383a))
    ..drawRect(_b(7.46, 1.06, 7.54, h), _p(0xff2b2f31));
  // Los tres reflectores.
  for (final x in const [1.85, 4.95, 6.7]) {
    c
      ..drawRect(_b(x - .10, .80, x + .12, .88), _p(0x66000000, .03))
      ..drawRRect(RRect.fromRectAndRadius(_b(x - .13, .74, x + .13, .83), const Radius.circular(.03)), _p(0xffd4d6d2))
      ..drawRect(_b(x - .11, .80, x + .11, .83), _p(0xff7e8280));
  }
  // La humedad del pie.
  for (var i = 0; i < 90; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, 3.6), h - _r(0, .4)), width: _r(.05, .4), height: _r(.03, .14)), _p(const [0x337a746a, 0x44c8c8c0, 0x33504c46][_azar.nextInt(3)], .02));
  }
  // La ventana del porche, con su marco claro.
  const x0 = .80, x1 = 3.35, a = 1.75, b = 2.75;
  c
    ..drawRect(_b(x0 - .06, a - .06, x1 + .06, b + .06), _p(0xffdcdcd2))
    ..drawRect(_b(x0 - .06, b + .06, x1 + .06, b + .09), _p(0x55000000, .02));
  _hueco(c, _caja(x0, a, x1, b));
  _pie(c, w, h, .22);
  _hueco(c, _caja(cxEntra0 - cxIzqF, 3.85 - cyEntra, 3.45 - cxIzqF, h));
}

/// Los vidrios oscuros de arriba, con sus marcos de aluminio; el del medio está abierto.
void _hVidrio(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xe6202733, 0xd82b3442, 0xe0363f4c]));
  for (var i = 0; i < 9; i++) {
    final x = _r(0, w);
    c.drawPath(_poli([(x, 0), (x + .3, 0), (x - .1, h), (x - .4, h)]), _p(0x18d8e8f8, .03));
  }
  _hueco(c, _caja(4.25, .05, 5.05, h - .05));
  _hMarcos(c, w, h);
}

void _hMarcos(Canvas c, double w, double h) {
  final p = _raya(0xff20232a, .05);
  c
    ..drawRect(_b(.03, .03, w - .03, h - .03), p)
    ..drawRect(_b(0, h - .07, w, h), _p(0xff2a2d34));
  for (final x in const [1.4, 2.85, 4.22, 5.08, 6.5]) {
    c.drawLine(Offset(x, 0), Offset(x, h), p);
  }
}

/// La reja de barriga: barrotes que salen hacia la calle, y abajo los rizos.
void _hBarriga(Canvas c, double w, double h) {
  const paso = .115;
  final n = (w / paso).floor();
  for (var i = 0; i <= n; i++) {
    final x = .03 + i * (w - .06) / n, k = i.isOdd ? .018 : -.018;
    final r = Path()
      ..moveTo(x, .02)
      ..cubicTo(x, h * .34, x + k, h * .52, x + k, h * .72)
      ..cubicTo(x + k, h * .84, x, h * .86, x, h * .88);
    c
      ..drawPath(r, _raya(0xff121316, .020))
      ..drawPath(r.shift(const Offset(-.004, 0)), _raya(0xff4a4d55, .006));
  }
  for (var i = 0; i < n; i++) {
    final x = .03 + (i + .5) * (w - .06) / n;
    c.drawArc(Rect.fromCenter(center: Offset(x, h * .88), width: paso * .95, height: .30), 0, pi, false, _raya(0xff15161a, .016));
  }
  for (final y in [.05, h * .46, h * .87]) {
    c
      ..drawLine(Offset(0, y), Offset(w, y), _raya(0xff121316, .030))
      ..drawLine(Offset(0, y - .008), Offset(w, y - .008), _raya(0xff4a4d55, .008));
  }
}

/// Una reja de barrotes derechos.
void _hRecta(Canvas c, double w, double h, int color, double paso) {
  _barrotes(c, _b(0, 0, w, h), paso, color, .020, travesanos: 0);
  for (final y in [.02, h - .02]) {
    c.drawLine(Offset(0, y), Offset(w, y), _raya(color, .035));
  }
}

/// Un U de hierro en cada par de barrotes, como los de la puerta de la escalera.
void _hArcos(Canvas c, double x0, double x1, double y, double paso) {
  for (var x = x0; x < x1 - paso * .6; x += paso) {
    c.drawArc(_b(x, y - .10, x + paso, y + .10), 0, pi, false, _raya(0xff1a1718, .026));
  }
}

void _hPanel(Canvas c, double w, double h) {
  _hRecta(c, w, h, 0xff1c191a, .14);
  c
    ..drawRect(_b(.02, .02, w - .02, h - .02), _raya(0xff1c191a, .05))
    ..drawLine(Offset(0, h * .46), Offset(w, h * .46), _raya(0xff1c191a, .03));
}

// --- El garage (fotos 37 a 48) -----------------------------------------------------------------------------

/// El friso gris oscuro, chorreado.
void _hEstuco(Canvas c, Rect z) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, _p(0xff5a6165));
  _manchas(c, z, (z.width * z.height * 5).round(), 0xff3a4044, .5, alfa: .26);
  _manchas(c, z, (z.width * z.height * 4).round(), 0xff838b8e, .4, alfa: .16);
  for (var i = 0; i < z.width * z.height * 210; i++) {
    final o = Offset(_r(z.left, z.right), _r(z.top, z.bottom)), l = _r(.03, .12), d = _r(-.012, .012);
    c
      ..drawLine(o, o + Offset(d, l), _raya(0x40282c2f, _r(.006, .014)))
      ..drawLine(o + const Offset(.010, 0), o + Offset(.010 + d, l), _raya(0x2cb4bcc0, .006));
  }
  c.restore();
}

/// Al pie, la hilera de baldosa roja.
void _hZocalo(Canvas c, double x0, double x1, double h) {
  for (var x = x0; x < x1; x += .24) {
    c.drawRect(_b(x + .006, h - .10, min(x1, x + .234), h), _p(_tono(0xff96402c, _r(.8, 1.15))));
  }
}

void _hFondoG(Canvas c, double w, double h) {
  _hEstuco(c, _b(0, 0, w, h));
  // El hoyo de debajo de la ventana: se ve de verdad hacia adentro (sus caras están en casa.dart).
  final n = _b(hoyoX0 - cxPuerta, cyTechoG - hoyoY, hoyoX1 - cxPuerta, h);
  c.drawRect(n.inflate(.03), _p(0xff7c878c));
  _hueco(c, _caja(n.left, n.top, n.right, h + .1));
  // La ventana con reja, y lo oscuro de adentro.
  const v = Rect.fromLTRB(1.62, .38, 2.66, 1.22);
  c
    ..drawRect(v.inflate(.05), _p(0xffb8b8b0))
    ..drawRect(v, _baja(v, const [0xff10141c, 0xff232c3a]))
    ..drawRect(_b(v.left + .1, v.top + .3, v.right - .15, v.top + .36), _p(0xff3f5470))
    ..drawRect(_b(v.left + .3, v.top + .42, v.right - .3, v.top + .7), _p(0xff2e3a4c));
  _barrotes(c, v, .115, 0xffc4c4bc, .016, travesanos: 0);
  c
    ..drawPath(
      Path()
        ..moveTo(.3, 1.30)
        ..cubicTo(1.2, 1.46, 2.4, 1.36, 3.35, 1.12),
      _raya(0xff17181a, .014),
    )
    ..drawRect(_b(3.32, 1.02, 3.42, 1.16), _p(0xffb8ab8c));
  _sombra(c, _b(0, 0, w, .5), .45);
  _hZocalo(c, 0, hoyoX0 - cxPuerta - .03, h);
  _hZocalo(c, hoyoX1 - cxPuerta + .03, w, h);
}

void _hPorche(Canvas c, double w, double h) {
  _hEstuco(c, _b(0, 0, w, h));
  const v = Rect.fromLTRB(.85, .62, 2.05, 1.62);
  c
    ..drawRect(v.inflate(.05), _p(0xff9a9c98))
    ..drawRect(v, _baja(v, const [0xff0d1016, 0xff1c222c]));
  _barrotes(c, v, .12, 0xff90928e, .016, travesanos: 0);
  _sombra(c, _b(0, 0, w, .5), .45);
  _hZocalo(c, 0, w, h);
}

/// Baldosa roja de barro, con las juntas claras.
void _hBaldosa(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffb09a88));
  const l = .30;
  for (var i = 0; i < 8; i++) {
    for (var j = 0; j < 8; j++) {
      final q = _b(i * l + .012, j * l + .012, (i + 1) * l - .012, (j + 1) * l - .012), k = _r(.82, 1.14);
      c
        ..save()
        ..clipRect(q)
        ..drawRect(q, Paint()..shader = Gradient.linear(q.topLeft, q.bottomRight, [Color(_tono(0xffae4a32, k)), Color(_tono(0xff8c3524, k))]));
      for (var n = 0; n < 14; n++) {
        c.drawOval(Rect.fromCenter(center: Offset(_r(q.left, q.right), _r(q.top, q.bottom)), width: _r(.02, .12), height: _r(.01, .05)), _p(const [0x30f0a080, 0x38501810][_azar.nextInt(2)], .008));
      }
      c.restore();
    }
  }
  _manchas(c, z, 10, 0xffffe0c8, .5, alfa: .09);
}

/// El rosetón del medio.
void _hMosaico(Canvas c, double w, double h) {
  final o = Offset(w / 2, h / 2);
  c.drawCircle(o, .62, _p(0xffa88a74));
  for (var k = 0; k < 5; k++) {
    final r0 = k * .125, n = max(1, k * 8);
    for (var i = 0; i < n; i++) {
      final a = i / n * 2 * pi + k * .3, b = a + 2 * pi / n - .09 / (k + .4);
      final p = Path()
        ..addPolygon([for (final (r, t) in [(r0 + .012, a), (r0 + .012, b), (r0 + .112, b), (r0 + .112, a)]) o + Offset(cos(t), sin(t)) * r], true);
      c.drawPath(p, _p(_tono(const [0xff9c4a34, 0xffb87850, 0xff7c3426][(i + k) % 3], _r(.85, 1.15))));
    }
  }
}

/// El machihembrado barnizado.
void _hMadera(Canvas c, double w, double h) {
  for (var y = 0.0; y < h; y += .10) {
    final k = _r(.82, 1.12), q = _b(0, y, w, y + .10);
    c.drawRect(q, _p(_tono(0xffb4602c, k)));
    for (var i = 0; i < 9; i++) {
      final x = _r(0, w), a = y + _r(.01, .09);
      c.drawLine(Offset(x, a), Offset(x + _r(.2, .9), a + _r(-.006, .006)), _raya(const [0x4a642c10, 0x38ffc080][_azar.nextInt(2)], .006));
    }
    c.drawLine(Offset(0, y), Offset(w, y), _raya(0xaa3c1808, .010));
  }
  for (var i = 0; i < 9; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), _r(0, h)), width: .05, height: .025), _p(0xaa4a2010, .006));
  }
}

/// La puerta marrón de entrada a la casa: por ahora, cerrada.
void _hPuerta(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _cruza(z, const [0xff8c3a1c, 0xffa4482a, 0xff94401f]));
  for (var i = 0; i < 110; i++) {
    final x = _r(.02, w - .02), y = _r(0, h - .3);
    c.drawLine(Offset(x, y), Offset(x + _r(-.01, .01), y + _r(.1, .4)), _raya(const [0x30401404, 0x28e89868][_azar.nextInt(2)], .006));
  }
  // Los tres paneles en relieve, uno sobre otro.
  for (final q in [_b(.28, .22, .80, .95), _b(.28, 1.05, .80, 1.35), _b(.28, 1.45, .80, 1.85)]) {
    c
      ..drawRect(q, _raya(0x88401404, .016))
      ..drawRect(q.deflate(.05), _raya(0x99401404, .014))
      ..drawRect(q.deflate(.065), _baja(q, const [0xffa04a2a, 0xffb4583a]))
      ..drawLine(q.topLeft + const Offset(.02, .025), q.topRight + const Offset(-.02, .025), _raya(0x77f0b088, .010))
      ..drawLine(q.bottomLeft + const Offset(.06, -.06), q.bottomRight + const Offset(-.06, -.06), _raya(0x66f0b088, .010));
  }
  // La cerradura de arriba y la manilla negra.
  c
    ..drawCircle(const Offset(.11, .86), .026, _p(0xffb8b0a0))
    ..drawCircle(const Offset(.11, .86), .010, _p(0xff302820))
    ..drawRRect(_red(.075, 1.00, .150, 1.28, .01), _p(0xff17171a))
    ..drawRRect(_red(.095, 1.085, .235, 1.115, .012), _p(0xff2c2c30))
    ..drawCircle(const Offset(.112, 1.20), .014, _p(0xff9a9a9c))
    ..drawRect(z, _raya(0xaa381206, .024));
}

/// El aire del garage, visto de frente.
void _hAire(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _baja(z, const [0xfff0f1f0, 0xffdcdedd]))
    ..drawRect(_b(0, h - .05, w, h), _p(0xff8e9290))
    ..drawLine(Offset(w * .72, 0), Offset(w * .72, h), _raya(0x66808688, .008));
  final o = Offset(w * .37, h * .48);
  c
    ..drawCircle(o, .29, _p(0xff2e3234))
    ..drawCircle(o, .10, _p(0xff5a6062));
  for (var i = 0; i < 26; i++) {
    final a = i / 26 * 2 * pi;
    c.drawPath(
      Path()
        ..moveTo(o.dx + cos(a) * .06, o.dy + sin(a) * .06)
        ..quadraticBezierTo(o.dx + cos(a + .25) * .19, o.dy + sin(a + .25) * .19, o.dx + cos(a + .7) * .29, o.dy + sin(a + .7) * .29),
      _raya(0xffd8dad9, .009),
    );
  }
  for (final r in const [.29, .22, .15]) {
    c.drawCircle(o, r, _raya(0xffe4e6e5, .010));
  }
  for (var y = .30; y < .58; y += .05) {
    c.drawLine(Offset(w * .78, y), Offset(w * .94, y), _raya(0x66808688, .008));
  }
}

/// El de la placa, con su manguera al lado.
void _hAirePlaca(Canvas c, double w, double h) {
  c
    ..save()
    ..translate(.23, h - .75)
    ..scale(.80 / .86, .75 / .73);
  _hAire(c, .86, .73);
  c
    ..restore()
    ..drawPath(
      Path()
        ..moveTo(1.06, h * .62)
        ..cubicTo(1.10, .10, 1.24, .10, 1.20, .40)
        ..lineTo(1.18, h),
      _raya(0xffb4b4ac, .075),
    )
    ..drawPath(
      Path()
        ..moveTo(1.06, h * .62)
        ..cubicTo(1.10, .10, 1.24, .10, 1.20, .40)
        ..lineTo(1.18, h),
      _raya(0xffeeeee6, .050),
    );
}

/// La manguera verde, enrollada de cualquier manera.
void _hManguera(Canvas c, double w, double h) {
  final r = Path()..moveTo(.06, .72);
  for (var i = 0; i < 10; i++) {
    final x = .35 + i * .13, s = i.isEven ? -1 : 1;
    r.cubicTo(x - .22, h * .5 + s * .52, x + .42, h * .5 + s * .50, x + .10, h * .5 + _r(-.12, .12));
  }
  r.cubicTo(1.75, .5, 1.85, .2, w - .05, .10);
  c
    ..drawPath(r.shift(const Offset(.012, .018)), _p(0x00000000))
    ..drawPath(r.shift(const Offset(.012, .020)), _raya(0x66140806, .045))
    ..drawPath(r, _raya(0xff23523f, .036))
    ..drawPath(r.shift(const Offset(-.004, -.006)), _raya(0xff6aa488, .010));
}

void _hBombillo(Canvas c, double w, double h) => c
  ..drawRect(_b(.05, 0, .11, .10), _p(0xffe8e4d8))
  ..drawOval(_b(.02, .07, .14, .25), _p(0xfff6f2e4));

// --- La escalera -------------------------------------------------------------------------------------------

/// La pared derecha: abajo el friso oscuro; siguiendo la escalera, crema, y arriba, la rosada del salón.
/// Se mira hacia la derecha de la casa: la calle queda a la derecha del dibujo.
void _hMuroEsc(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  // De arriba (5.35) hacia abajo (.15).
  double y(double alto) => cyTechoS - alto;
  _hEstuco(c, z);
  final clara = _poli([(0, 0), (w, 0), (w, y(.62)), (w - .85, y(.62)), (0, y(cyAlto))]);
  c
    ..save()
    ..clipPath(clara)
    ..drawRect(z, _baja(z, const [0xffc286ac, 0xffcb94b0, 0xffe2bfa4, 0xffe8ceb0], [0, .42, .52, 1]));
  _manchas(c, z, 40, 0xffffffff, .5, alfa: .10);
  _manchas(c, z, 36, 0xff8a5a60, .5, alfa: .12);
  for (var i = 0; i < 700; i++) {
    final o = Offset(_r(0, w), _r(y(2.9), h)), l = _r(.03, .1);
    c.drawLine(o, o + Offset(_r(-.01, .01), l), _raya(const [0x28907058, 0x30fff4e0][_azar.nextInt(2)], .008));
  }
  c.restore();
  // La toma del agua y la bomba amarilla, abajo.
  c
    ..drawRect(_b(.55, y(1.35), .66, y(1.05)), _p(0xff17181a))
    ..drawLine(Offset(.8, y(.62)), Offset(.8, y(.16)), _raya(0xff2f6a50, .025))
    ..drawLine(Offset(1.05, y(.42)), Offset(1.6, y(.42)), _raya(0xff1a1b1d, .035))
    ..drawRect(_b(1.5, y(.42), 1.72, y(.26)), _p(0xffc89a28));
  _hZocalo(c, 0, w, h);
}

void _hEscalon(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xff1d1a1b));
  for (var i = 0; i < 4; i++) {
    final q = _b(.02 + i * (w - .04) / 4 + .006, .03, .02 + (i + 1) * (w - .04) / 4 - .006, h - .03);
    c.drawRect(q, _baja(q, [_tono(0xffa2452e, _r(.85, 1.1)), _tono(0xff8a3726, _r(.85, 1.1))]));
  }
}

/// La baranda, mirando hacia la derecha: la escalera sube de derecha a izquierda. Abajo la viga; encima, barras
/// inclinadas, paralelas a ella.
void _hBaranda(Canvas c, double w, double h) {
  // La viga va de abajo a la derecha hasta arriba a la izquierda.
  Offset en(double t, double sube) => Offset(w * (1 - t), h - .02 - t * (h - .02) - sube);
  void barra(double sube, double g) {
    c
      ..drawLine(en(0, sube), en(1, sube), _raya(0xff1d1a1b, g))
      ..drawLine(en(0, sube + g * .28), en(1, sube + g * .28), _raya(0xff4a4446, g * .22));
  }

  c
    ..save()
    ..clipRect(_b(0, 0, w, h));
  barra(.02, .10);
  for (var i = 1; i < 8; i++) {
    barra(.02 + i * .26, .030);
  }
  for (final x in [w - .04, w * .56]) {
    final t = 1 - x / w;
    c.drawLine(Offset(x, 0), Offset(x, en(t, 0).dy), _raya(0xff1d1a1b, .055));
  }
  c
    ..drawRect(_b(0, 0, w, .07), _p(0xff1d1a1b))
    ..restore();
}

/// La puerta de la escalera, abierta contra la baranda.
void _hPuertaEsc(Canvas c, double w, double h) {
  _barrotes(c, _b(.05, 0, w - .05, h), .115, 0xff2a2627, .022, travesanos: 0);
  _hArcos(c, .10, w - .08, h * .47, .115 * 2);
  c
    ..drawRect(_b(.03, .03, w - .03, h - .03), _raya(0xff1d1a1b, .06))
    ..drawRect(_b(w - .16, h * .48, w - .02, h * .56), _p(0xff3c3a3c))
    ..drawCircle(Offset(w - .09, h * .52), .02, _p(0xffb8b0a0));
}

// --- El primer piso (fotos 1 a 19) ---------------------------------------------------------------------------

/// Pintura lisa con años encima.
void _hPintura(Canvas c, Rect z, int color) {
  c.drawRect(z, _baja(z, [_tono(color, 1.04), color, _tono(color, .94)]));
  final n = z.width * z.height;
  _manchas(c, z, (n * 4).round(), 0xffffffff, .5, alfa: .10);
  _manchas(c, z, (n * 4).round(), 0xff102030, .45, alfa: .09);
  for (var i = 0; i < n * 3; i++) {
    c.drawCircle(Offset(_r(z.left, z.right), _r(z.top, z.bottom)), _r(.004, .012), _p(const [0x99f0f0e8, 0x77302828][_azar.nextInt(2)]));
  }
}

void _hRodapie(Canvas c, double w, double h) => c
  ..drawRect(_b(0, h - .09, w, h), _p(0xff7c2f28))
  ..drawRect(_b(0, h - .095, w, h - .085), _p(0x88c08070))
  ..drawRect(_b(0, h - .02, w, h), _p(0x66100808));

/// La pared turquesa: de izquierda a derecha, el aire partido, el hueco tapado, y el de ventana.
void _hTurquesa(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _hPintura(c, z, 0xff34a9b8);
  for (var i = 0; i < 26; i++) {
    final x = _r(0, w), y = _r(.3, h - .3);
    c.drawPath(_poli([(x, y), (x + _r(.02, .09), y + _r(-.02, .02)), (x + _r(.01, .06), y + _r(.02, .06))]), _p(0x99bfe4e4));
  }
  c.drawRect(_b(0, 0, w, .12), _p(0xff702a20));
  _sombra(c, _b(0, .12, w, .42), .34);
  // El hueco tapado con cemento.
  final g = _b(1.72, .30, 2.30, .92);
  c
    ..drawRect(g, _p(0xff83868a))
    ..drawRect(g, _raya(0xff6a5a50, .02));
  _manchas(c, g, 14, 0xff50545a, .2, alfa: .4);
  // El aire partido.
  final a = _b(.62, .24, 1.66, .57);
  c
    ..drawRect(a.shift(const Offset(.03, .06)), _p(0x66062028, .04))
    ..drawRRect(RRect.fromRectAndRadius(a, const Radius.circular(.04)), _baja(a, const [0xfffafaf8, 0xffe8e9e6, 0xffc8cac8]))
    ..drawRect(_b(a.left + .05, a.bottom - .06, a.right - .05, a.bottom - .03), _p(0xff6a6e70))
    ..drawRect(_b(a.left + .10, a.top + .07, a.left + .32, a.top + .19), _p(0xff17191c))
    ..drawPath(
      Path()
        ..moveTo(1.60, .57)
        ..cubicTo(1.62, .75, 1.52, .72, 1.55, .92),
      _raya(0xff2a2c2e, .014),
    );
  // El de ventana, con el cemento a la vista y lo que chorrea.
  final v = _b(3.62, .50, 4.12, .96);
  c
    ..drawRect(v.inflate(.07), _p(0xff7e7466))
    ..drawRect(v, _p(0xffe6e4dc))
    ..drawRect(_b(v.left + .05, v.top + .14, v.right - .13, v.bottom - .05), _p(0xffa8a8a2));
  for (var y = v.top + .16; y < v.bottom - .05; y += .03) {
    c.drawLine(Offset(v.left + .05, y), Offset(v.right - .13, y), _raya(0xff6c6c68, .009));
  }
  _chorreras(c, v.left - .05, v.right + .15, v.bottom + .05, .9, 20, 0x5a4a38);
  c.drawPath(
    Path()
      ..moveTo(v.left + .1, v.bottom)
      ..cubicTo(v.left + .06, 1.4, v.left + .14, 1.5, v.left + .10, 1.62)
      ..cubicTo(v.left, 1.75, v.left + .25, 1.75, v.left + .14, 1.62),
    _raya(0xff202224, .013),
  );
  // Suiches y tomas.
  for (final (x, y) in const [(1.62, .98), (1.62, 1.28), (1.68, 2.0), (4.35, 1.88), (5.9, 1.10)]) {
    c
      ..drawRect(_b(x, y, x + .09, y + .12), _p(0xfff0eedc))
      ..drawRect(_b(x + .03, y + .04, x + .06, y + .08), _p(0xffb0a890));
  }
  _hRodapie(c, w, h);
}

/// La pared del fondo a la izquierda: láminas de mármol, el listón de madera con triángulos y el cuadro.
/// Se mira hacia la izquierda de la casa: la calle queda a la izquierda del dibujo.
void _hMarmol(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffe2ddd4));
  _manchas(c, z, 40, 0xffc0b6a8, .5, alfa: .22);
  for (var i = 0; i < 46; i++) {
    var o = Offset(_r(-.3, w), _r(-.2, h));
    final r = Path()..moveTo(o.dx, o.dy);
    for (var k = 0; k < 6; k++) {
      o += Offset(_r(.03, .20), _r(.02, .20));
      r.lineTo(o.dx, o.dy);
    }
    final g = _r(.006, .03);
    c
      ..drawPath(r, _raya(0x40907c68, g * 2)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .02))
      ..drawPath(r, _raya(0x807a6a5c, g * .3));
  }
  for (var y = .8; y < h; y += .8) {
    c.drawLine(Offset(0, y), Offset(w, y), _raya(0x55887c70, .008));
  }
  // La madera, junto a la pared turquesa.
  final m = _b(3.22, 0, w, h);
  c.drawRect(m, _p(0xff4a2417));
  for (var y = 0.0; y < h; y += .11) {
    c
      ..drawRect(_b(m.left, y, w, y + .11), _p(_tono(0xff542a1b, _r(.82, 1.14))))
      ..drawLine(Offset(m.left, y), Offset(w, y), _raya(0x88200c06, .010));
  }
  for (final l in const [[(3.24, .75), (3.60, .45), (3.60, 1.05)], [(3.64, .30), (4.2, .75), (3.64, .75)], [(3.24, 1.25), (3.60, 1.6), (3.24, 1.6)], [(3.7, 1.2), (4.3, 1.2), (4.3, 1.7)]]) {
    c.drawPath(_poli(l), _p(0x66a4887c));
  }
  c.drawLine(Offset(3.62, 0), Offset(3.62, h), _raya(0x88200c06, .016));
  // El cuadro del caballero y su lanza, al atardecer.
  final q = _b(2.42, .72, 2.86, 1.86);
  c
    ..drawRect(q.shift(const Offset(.03, .04)), _p(0x55302010, .03))
    ..drawRect(q, _p(0xff7a2c14))
    ..drawRect(q.deflate(.045), _baja(q, const [0xffe0962a, 0xffd0781e, 0xff8e4a18]));
  final o = Offset(q.center.dx, q.top);
  c
    ..drawCircle(o + const Offset(-.09, .20), .065, _p(0xfff6d468))
    ..drawLine(o + const Offset(-.10, .10), o + const Offset(-.13, .98), _raya(0xff2c1408, .014))
    ..drawOval(_b(o.dx - .13, o.dy + .56, o.dx + .13, o.dy + .74), _p(0xffc8a878))
    ..drawOval(_b(o.dx - .19, o.dy + .46, o.dx - .06, o.dy + .60), _p(0xffc8a878))
    ..drawRRect(RRect.fromRectAndRadius(_b(o.dx - .05, o.dy + .32, o.dx + .06, o.dy + .60), const Radius.circular(.03)), _p(0xff3c1c0c))
    ..drawCircle(o + const Offset(.005, .28), .04, _p(0xff3c1c0c))
    ..drawLine(o + const Offset(-.05, .25), o + const Offset(.07, .25), _raya(0xff2c1408, .016));
  for (final x in const [-.10, -.05, .06, .11]) {
    c.drawLine(o + Offset(x, .70), o + Offset(x + .01, .96), _raya(0xffb89868, .022));
  }
  c.drawRect(_b(1.35, 2.0, 1.44, 2.1), _p(0xffb8a888));
  _sombra(c, _b(0, 0, w, .35), .35);
}

/// El murito de las ventanas, con el marco de aluminio encima.
void _hAmarillo(Canvas c, double w, double h) {
  _hPintura(c, _b(0, 0, w, h), 0xffb48c42);
  c
    ..drawRect(_b(0, 0, w, .05), _p(0xffcac4b4))
    ..drawRect(_b(0, .05, w, .075), _p(0x66402c10))
    ..drawRect(_b(1.9, h - .38, 1.99, h - .26), _p(0xffe8e0c4))
    ..drawRect(_b(0, h - .03, w, h), _p(0x88302010));
}

void _hRosa(Canvas c, double w, double h, int color) {
  _hPintura(c, _b(0, 0, w, h), color);
  _hRodapie(c, w, h);
}

void _hMagenta(Canvas c, double w, double h) {
  _hPintura(c, _b(0, 0, w, h), 0xffa8267c);
  c.drawRect(_b(0, 0, w, .035), _p(0xffb8a094));
  for (var i = 0; i < 26; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), _r(.02, .08)), width: _r(.03, .16), height: _r(.01, .04)), _p(0x99b8a094));
  }
  _hRodapie(c, w, h);
}

/// El cemento pulido, manchado de tantos años.
void _hCemento(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff64615a));
  _manchas(c, z, 50, 0xff37393a, .6, alfa: .36);
  _manchas(c, z, 36, 0xff94866a, .5, alfa: .26);
  _manchas(c, z, 24, 0xff4c5c60, .5, alfa: .28);
  _manchas(c, z, 16, 0xffc4beb0, .3, alfa: .20);
  for (var i = 0; i < 60; i++) {
    final o = Offset(_r(0, w), _r(0, h)), a = _r(0, 2 * pi);
    c.drawLine(o, o + Offset(cos(a), sin(a)) * _r(.05, .4), _raya(0x38dcd8cc, .006));
  }
  for (var i = 0; i < 4; i++) {
    _grieta(c, Offset(_r(.3, w - .3), _r(.3, h - .3)), _r(0, 6), _r(.5, 1.4), .008, 0x66201e1c, ramas: 1);
  }
}

/// El sol que entra por la reja: un paño claro con las sombras de los barrotes.
void _hSol(Canvas c, double w, double h) {
  c.drawPath(_poli([(.10, .05), (w - .30, .05), (w - .05, h - .05), (.32, h - .05)]), _p(0x9affe9b8, .025));
  for (var x = .16; x < w; x += .14) {
    c.drawLine(Offset(x, 0), Offset(x + .24, h), _raya(0x00000000, .03)..blendMode = BlendMode.clear);
  }
  c.drawLine(Offset(0, h * .5), Offset(w, h * .5), _raya(0x00000000, .05)..blendMode = BlendMode.clear);
}

/// El techo del salón: madera oscura entre vigas rojas de hierro.
void _hTechoS(Canvas c, double w, double h) {
  for (var x = 0.0; x < w; x += .10) {
    c
      ..drawRect(_b(x, 0, x + .10, h), _p(_tono(0xff7e4a26, _r(.72, 1.15))))
      ..drawLine(Offset(x, 0), Offset(x, h), _raya(0xbb2c1408, .012));
  }
  _manchas(c, _b(0, 0, w, h), 26, 0xff1c0c06, .4, alfa: .3);
  void viga(Rect z, bool larga) {
    c
      ..drawRect(z.shift(const Offset(.03, .05)), _p(0x99100604, .04))
      ..drawRect(z, larga ? _baja(z, const [0xff8a3024, 0xff6a221a, 0xff461410]) : _cruza(z, const [0xff8a3024, 0xff6a221a, 0xff461410]));
  }

  viga(_b(0, .50, w, .62), true);
  viga(_b(0, 1.60, w, 1.72), true);
  viga(_b(1.52, 0, 1.68, h), false);
}

/// El del pasillo: blanco, con las vigas atravesadas.
void _hTechoP(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffc9b9b4));
  _manchas(c, z, 16, 0xff8a7470, .3, alfa: .22);
  for (final y in const [.32, 1.12]) {
    final q = _b(0, y, w, y + .13);
    c
      ..drawRect(q.shift(const Offset(0, .05)), _p(0x77301410, .03))
      ..drawRect(q, _baja(q, const [0xff8a3024, 0xff5c1c16]));
  }
}

/// La reja blanca del pasillo, con dos travesaños.
void _hRejaP(Canvas c, double w, double h) {
  _barrotes(c, _b(0, 0, w, h), w / 16, 0xffd8d2c8, .018, travesanos: 0);
  for (final y in [.02, h * .32, h * .78, h - .02]) {
    c
      ..drawLine(Offset(0, y), Offset(w, y), _raya(0xff9a9288, .036))
      ..drawLine(Offset(0, y - .006), Offset(w, y - .006), _raya(0xffe4ded4, .020));
  }
}

/// La puerta blanca de reja del patio.
void _hPorton(Canvas c, double w, double h) {
  _barrotes(c, _b(.04, 0, w - .04, h), .14, 0xffdcd8d0, .016, travesanos: 0);
  for (final y in [h * .16, h * .32, h * .62, h * .74, h * .86]) {
    c.drawLine(Offset(.04, y), Offset(w - .04, y), _raya(0xffc8c4bc, .018));
  }
  c
    ..drawRect(_b(.03, h * .52, w - .03, h * .55), _p(0xffe4e0d8))
    ..drawRect(_b(.03, .03, w - .03, h - .03), _raya(0xffa09a90, .055))
    ..drawRect(_b(.03, .03, w - .03, h - .03), _raya(0xffeae6de, .036));
}

// --- El patio (fotos 20 a 35) ----------------------------------------------------------------------------------

/// El piso inclinado: el manto en cuadros, y el agua empozada en lo más bajo (arriba en el dibujo).
void _hPatio(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _pManto(c, z, 0xff5a534f, 1.05, cruzado: true);
  for (var i = 0; i < 70; i++) {
    c.drawCircle(Offset(_r(0, w), _r(0, h)), _r(.012, .035), _p(0x99c8a468));
  }
  // La sombra de la pared turquesa (a la derecha del dibujo).
  c.drawPath(_poli([(w * .70, 0), (w, 0), (w, h), (w * .86, h)]), _p(0x960b0a0c, .05));
  // La media caña de cemento al pie de las paredes, y el pozo de la canal.
  c
    ..drawRect(_b(0, 0, w, .34), _p(0x66100f0f, .08))
    ..drawRect(_b(0, 0, .22, h), _p(0x66878078, .05))
    ..drawRect(_b(0, h - .22, w, h), _p(0x77a08c68, .05));
  final p = Path()..moveTo(.5, .30);
  for (var x = .5; x < w - .6; x += .25) {
    p.lineTo(x, .34 + _r(0, .16));
  }
  for (var x = w - .6; x > .5; x -= .25) {
    p.lineTo(x, .14 + _r(-.05, .06));
  }
  c
    ..drawPath(p..close(), _p(0xf00a0c10, .015))
    ..drawPath(p, _raya(0x446a7888, .012));
}

/// La pared turquesa por detrás: mohosa, con el aire de ventana (es la misma que se ve desde La Placa).
void _hTras(Canvas c, double w, double h) => _pVecino(c, w, h);

/// Debajo de la placa: el friso viejo, negro por arriba, y el parche claro junto a la reja.
void _hMuroPlaca(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff77736a));
  _manchas(c, z, 40, 0xff1c1a18, .45, alfa: .55);
  _manchas(c, z, 30, 0xffbcb4a4, .35, alfa: .42);
  _chorreras(c, 0, w, 0, 1.0, 90, 0x0e0d0c);
  final q = Path()..addPolygon(const [Offset(2.10, .22), Offset(3.10, .16), Offset(3.16, 1.7), Offset(2.6, 1.55), Offset(2.16, 1.1)], true);
  c.drawPath(q, _p(0xffc4baa2, .02));
  _manchas(c, _b(2.1, .2, 3.15, 1.6), 14, 0xff8a8070, .25, alfa: .35);
  c
    ..drawPath(
      Path()
        ..moveTo(2.36, 0)
        ..cubicTo(2.44, .5, 2.40, 1.0, 2.62, 1.5)
        ..cubicTo(2.75, 1.75, 3.0, 1.85, w, 1.9),
      _raya(0xffdcdad0, .045),
    )
    ..drawPath(
      Path()
        ..moveTo(1.1, .20)
        ..cubicTo(1.6, .34, 2.0, .12, 2.36, .24),
      _raya(0xff8c8c86, .018),
    );
  _sombra(c, _b(0, 0, w, .5), .55);
}

void _hMuroNegro(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff45423d));
  _manchas(c, z, 30, 0xff0e0d0c, .35, alfa: .55);
  _manchas(c, z, 18, 0xffa49a86, .25, alfa: .35);
  c.drawRect(_b(0, 0, w, .05), _p(0xffb0aca0));
}

/// El canto de la placa, con el manto que se asoma.
void _hBorde(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff3a3532, 0xff8a7f6c, 0xff6a6050]));
  _manchas(c, z, 20, 0xff1c1816, .12, alfa: .5);
}

/// El fondo del lavadero: la parrilla de ladrillo, el mesón y la lavadora.
void _hLavadero(Canvas c, double w, double h) {
  _hPintura(c, _b(0, 0, w, h), 0xff4fa8aa);
  _ladrillos(c, _caja(1.5, .15, 3.4, 1.0), 0xff6a4030, 0xff3a2a24, w: .22, h: .075);
  _ladrillos(c, _poli([(2.35, 0), (2.65, 0), (2.95, .62), (2.05, .62)]), 0xffb07a4c, 0xff7a5a40, w: .16, h: .06);
  c
    ..drawRect(_b(2.02, .62, 2.98, 1.0), _p(0xff18120e))
    ..drawRect(_b(1.4, 1.0, 3.5, 1.10), _p(0xff8a5a40))
    ..drawRect(_b(1.5, 1.10, 3.4, h), _p(0xff23201e))
    ..drawRRect(RRect.fromRectAndRadius(_b(2.65, 1.18, 3.45, h - .03), const Radius.circular(.05)), _p(0xffe0e2e2))
    ..drawRect(_b(2.75, 1.26, 3.0, 1.32), _p(0xff3a86b0));
  _sombra(c, _b(0, 0, w, .6), .5);
}
