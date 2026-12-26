part of 'pintar_calle.dart';

/// La casa por dentro, según las fotos de "casa 3d/segunda parte" (los números son el orden de las fotos). Sin gente, sin
/// ropa regada, sin bicicletas, sin la mesa azul ni el tobo; y en el espejo no se refleja nadie.
final Map<String, void Function(Canvas, double, double)> _dentro = {
  'hvNaranja': _vNaranja,
  'hvMedidor': _hMedidores,
  'hvLetrero': _vLetrero,
  'dPiso': _dPiso,
  'dCrema': (c, w, h) => _dPared(c, w, h, 0xffe6dfcd, cornisa: true),
  'dVerde': (c, w, h) => _dPared(c, w, h, 0xffbdb68e),
  'dAzul': (c, w, h) => _dPared(c, w, h, 0xff66757c),
  'dTecho': _dTecho,
  'dLed': _dLed,
  'dOscura': (c, w, h) => _dMadera(c, _b(0, 0, w, h), 0xff2e1c16),
  'dAcero': (c, w, h) => _hPlano(c, w, h, 0xff9a9ea2),
  'dBlanco': (c, w, h) => c.drawRect(_b(0, 0, w, h), _p(0xffeeece8)),
  'dRojo': (c, w, h) => c.drawRect(_b(0, 0, w, h), _p(0xffb83028)),
  'dAmarillo': (c, w, h) => c.drawRect(_b(0, 0, w, h), _p(0xffecbc20)),
  'dCiudadA': (c, w, h) => _dCuadro(c, _b(0, 0, w, h), 1),
  'dCiudadB': (c, w, h) => _dCuadro(c, _b(0, 0, w, h), 2),
  'dReloj': _dReloj,
  'dAire': _dAire,
  'dBotellon': _dBotellon,
  'dPorron': _dPorron,
  'dTablas': _dTablas,
  'dVentana': _dVentana,
  'dGris': (c, w, h) => _dPared(c, w, h, 0xff5c6b72, cornisa: true),
  'dCuadritos': (c, w, h) {
    _dCuadro(c, _b(.06, .02, .38, .42), 1);
    _dCuadro(c, _b(.50, .10, .82, .52), 2);
  },
  'dTele': _dTele,
  'dNichos': _dNichos,
  'dMantel': (c, w, h) => _dFlores(c, _b(0, 0, w, h)),
  'dMantelLado': _dMantelLado,
  'dAlfombra': _dAlfombra,
  'dAlfombraR': _dAlfombraR,
  'dCorneta': _dCorneta,
  'dMata': _dMata,
  'dMeson': _dMeson,
  'dMadera': _dMaderaLisa,
  'dFondoSala': _dFondoSala,
  'dEnfriador': _dEnfriador,
  'dFlores': _dFlorero,
  'dAsiento': _dAsiento,
  'dSofa': _dSofa,
  'dSofaLado': _dSofaLado,
  'dSofaBrazo': _dSofaBrazo,
  'dCuero': _dCuero,
  'dPaisaje': _dPaisaje,
  'dSepia': _dSepia,
  'dGabArriba': _dGabArriba,
  'dGabAbajo': _dGabAbajo,
  'dGabLado': _dGabLado,
  'dHornillas': _dHornillas,
  'dNevera': _dNevera,
  'dEspejo': _dEspejo,
  'dPapelera': _dPapelera,
  'dPuertaLazo': (c, w, h) {
    _dPuerta(c, w, h, 0xff34221c);
    _dLazo(c, Offset(w * .52, h * .30));
  },
  'dPuertaOsc': (c, w, h) => _dPuerta(c, w, h, 0xff34221c),
  'dPuertaLisa': _dPuertaLisa,
  'dPuertaBano': _dPuertaBano,
  'dColchaA': _dColchaA,
  'dColchaB': _dColchaB,
  'dColchon': _dColchon,
  'dEstante': _dEstante,
  'dGavetero': _dGavetero,
  'dTv': (c, w, h) => _dTv(c, _b(0, 0, w, h)),
  'dHojaCloset': _dHojaCloset,
  'dVino': (c, w, h) => _dMadera(c, _b(0, 0, w, h), 0xff4c1e1c, parada: true),
  'dRopa': _dRopa,
  'dGorras': (c, w, h) {
    c.drawRect(_b(0, 0, w, h), _p(0xff5c6068));
    for (var x = 0.0; x < w; x += w / 6) {
      c.drawLine(Offset(x, 0), Offset(x, h), _raya(0x66202428, .008));
    }
    _grano(c, _b(0, 0, w, h), 260, .005, .2);
  },
  'dAzulejo': _dAzulejo,
  'dPisoBano': _dPisoBano,
  'dVidrioR': _dVidrioR,
  'dRosado': (c, w, h) {
    c.drawRect(_b(0, 0, w, h), _p(0xffdda8a4));
    _manchas(c, _b(0, 0, w, h), 8, 0xffffffff, .16, alfa: .16);
  },
  'dOvalo': _dOvalo,
  'dGabinete': _dGabinete,
  'dAspas': _dAspas,
  'dRejilla': (c, w, h) {
    for (var x = .008; x < w; x += .032) {
      c.drawLine(Offset(x, 0), Offset(x, h), _raya(0xbb6c6e72, .006));
    }
    for (final y in [.01, h - .01]) {
      c.drawLine(Offset(0, y), Offset(w, y), _raya(0xff505256, .018));
    }
  },
  'dSillaEsp': _dSillaEsp,
  'dSillaAsi': (c, w, h) {
    c.drawRect(_b(0, 0, w, h), _p(0xff1f2c66));
    _manchas(c, _b(0, 0, w, h), 10, 0xff5068c0, .14, alfa: .3);
    _grano(c, _b(0, 0, w, h), 300, .005, .2);
  },
  'dMonitor': _dMonitor,
  'dLaptop': _dLaptop,
  'dTeclado': _dTeclado,
};

RRect _red(double x0, double y0, double x1, double y1, double r) => RRect.fromRectAndRadius(_b(x0, y0, x1, y1), Radius.circular(r));

/// Vetas de madera sobre un color, a lo largo ([parada]: de arriba abajo).
void _dMadera(Canvas c, Rect z, int color, {bool parada = false}) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, _p(color));
  for (var i = 0; i < z.width * z.height * 90 + 8; i++) {
    final x = _r(z.left, z.right), y = _r(z.top, z.bottom), l = _r(.1, .5), p = _raya(_azar.nextBool() ? 0x30000000 : 0x22ffc898, _r(.004, .010));
    parada ? c.drawLine(Offset(x, y), Offset(x + _r(-.006, .006), y + l), p) : c.drawLine(Offset(x, y), Offset(x + l, y + _r(-.006, .006)), p);
  }
  c.restore();
}

// --- Las casas de los lados (fotos 60 a 62) ------------------------------------------------------------------

void _vNaranja(Canvas c, double w, double h) {
  // Toda naranja (fotos 21 y 31): la ventana grande de la reja negra, la otra, y la puerta metida. La escalera va aparte,
  // de verdad (casa_barrio.dart).
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xffd97a2c, 0xffe07c28, 0xffc9661c]));
  _manchas(c, z, 60, 0xff8a3c0c, .45, alfa: .16);
  _manchas(c, z, 30, 0xfff4a860, .4, alfa: .16);
  _chorreras(c, 0, w - 1, 0, 1.1, 16, 0x7c3c10);
  _grano(c, z, 2600, .010, .16);
  _ventana(c, _b(1.05, h - 2.10, 2.45, h - .85), 0xffb4682c, 0xff20242c, reja: 0xff2c2e34);
  _ventana(c, _b(3.55, h - 2.05, 4.20, h - 1.05), 0xffd8d4c8, 0xff20242c, reja: 0xffd0d0ca);
  c
    ..drawRect(_b(w - .90, h - 2.15, w, h), _p(0xffb2540f))
    ..drawRect(_b(w - .75, h - 2.05, w - .02, h), _p(0xff6e6c70))
    ..drawRect(_b(w - .75, h - 2.05, w - .71, h), _p(0x66000000));
  // La matica de la entrada.
  _follaje(c, Offset(3.0, h - .45), .75, .55, 0xff3f8a3a, 60, .10);
  c.drawPath(_poli([(2.88, h - .24), (3.12, h - .24), (3.08, h), (2.92, h)]), _p(0xff1f6b46));
  _sombra(c, _b(0, 0, w, .9), .55);
  _pie(c, w, h, .18);
}

void _hMedidores(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xffa3aaa8))
    ..drawRect(_b(0, 0, w * .48, h), _p(0xffe8dcae));
  _manchas(c, z, 14, 0xff55584e, .3, alfa: .22);
  for (final x in [.06, .45]) {
    c
      ..drawRect(_b(x, .16, x + .28, .62), _p(0xffc9ccca))
      ..drawRect(_b(x, .16, x + .28, .62), _raya(0xff7d8280, .012))
      ..drawCircle(Offset(x + .14, .34), .06, _p(0xff4a4e50));
  }
  _pie(c, w, h, .2);
}

void _vLetrero(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xffa89c80))
    ..drawRect(z.deflate(.022), _baja(z, const [0xff14181a, 0xff1d2224]));
  _manchas(c, z, 12, 0xffffffff, .2, alfa: .05);
  // La carita feliz y las letras pintadas a mano.
  c
    ..drawCircle(const Offset(.15, .15), .075, _raya(0xfff4f4ee, .014))
    ..drawCircle(const Offset(.125, .135), .010, _p(0xfff4f4ee))
    ..drawCircle(const Offset(.175, .135), .010, _p(0xfff4f4ee))
    ..drawArc(Rect.fromCircle(center: const Offset(.15, .15), radius: .042), .3, pi - .6, false, _raya(0xfff4f4ee, .010));
  _letra(c, 'HAY', const Offset(.49, .15), .19, 0xffd8242c);
  _letra(c, 'CAFÉ', const Offset(.42, .35), .19, 0xfff4f4ee);
  _letra(c, 'CIGARROS', const Offset(.40, .55), .145, 0xfff4f4ee);
  _letra(c, 'Y', const Offset(.40, .69), .11, 0xfff4f4ee);
  _letra(c, 'ALGO', const Offset(.40, .82), .15, 0xfff4f4ee);
  _letra(c, 'MÁS...', const Offset(.38, .98), .15, 0xfff4f4ee);
  c
    ..drawLine(const Offset(.66, 1.02), const Offset(.68, .92), _raya(0xfff4f4ee, .010))
    ..drawLine(const Offset(.68, .92), const Offset(.73, .91), _raya(0xfff4f4ee, .012))
    ..drawCircle(const Offset(.65, 1.03), .015, _p(0xfff4f4ee));
}

// --- Lo de todos los cuartos ---------------------------------------------------------------------------------

/// La cerámica que imita madera: baldosas de 40, cada una con sus tablitas.
void _dPiso(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xffc58d58));
  const l = .40;
  for (var i = 0; i < 6; i++) {
    for (var j = 0; j < 6; j++) {
      final q = _b(i * l + .004, j * l + .004, (i + 1) * l - .004, (j + 1) * l - .004);
      for (var f = 0; f < 5; f++) {
        var x = q.left - _r(0, .1);
        while (x < q.right) {
          final a = _r(.13, .27), t = Rect.fromLTRB(max(q.left, x), q.top + f * q.height / 5, min(q.right, x + a), q.top + (f + 1) * q.height / 5);
          if (t.width > 0) c.drawRect(t, _p(_tono(const [0xffa9582a, 0xff9f5025, 0xffb2622f, 0xff964a21][_azar.nextInt(4)], _r(.95, 1.05))));
          x += a;
        }
      }
      for (var k = 0; k < 12; k++) {
        final o = Offset(_r(q.left, q.right - .08), _r(q.top, q.bottom));
        c.drawLine(o, o + Offset(_r(.03, .08), 0), _raya(0x28401004, .005));
      }
    }
  }
  _manchas(c, _b(0, 0, w, h), 8, 0xffffe8c8, .5, alfa: .16);
}

void _dPared(Canvas c, double w, double h, int color, {bool cornisa = false}) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, [_tono(color, 1.03), color, _tono(color, .90)]));
  _manchas(c, z, 16, 0xff000000, .5, alfa: .05);
  _manchas(c, z, 12, 0xffffffff, .5, alfa: .08);
  if (cornisa) _dCornisa(c, w);
  c.drawRect(_b(0, h - .03, w, h), _p(0x33402010, .01));
}

void _dCornisa(Canvas c, double w) {
  c
    ..drawRect(_b(0, 0, w, .11), _p(0xfff2ede0))
    ..drawRect(_b(0, .035, w, .045), _p(0x33605040))
    ..drawRect(_b(0, .075, w, .085), _p(0x33605040))
    ..drawRect(_b(0, .11, w, .13), _p(0x44504030, .008));
}

void _dTecho(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffe9e4d8));
  _manchas(c, z, 12, 0xff887860, .6, alfa: .08);
  for (final o in [Offset(w * .3, h * .3), Offset(w * .72, h * .74)]) {
    c
      ..drawCircle(o, .20, _p(0x99ffffff, .10))
      ..drawCircle(o, .05, _p(0xffffffff));
  }
}

/// El techo de la sala, hundido, con la luz azul alrededor.
void _dLed(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h), n = z.deflate(.42);
  c
    ..drawRect(z, _p(0xffe6e1d6))
    ..drawRect(n.inflate(.10), _p(0x883060ff, .10))
    ..drawRect(n, _p(0xffe9e6e4))
    ..drawRect(n, _raya(0xff2438ff, .13))
    ..drawRect(n.deflate(.05), _raya(0xff6e84ff, .04))
    ..drawRect(n.deflate(.10), _raya(0x5530489c, .16)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .06))
    ..drawRect(n.inflate(.07), _raya(0xfff4f0e6, .035));
  for (final o in [Offset(w * .5, h * .3), Offset(w * .5, h * .7), const Offset(.2, .2), Offset(w - .2, h - .2), Offset(w - .2, .2), Offset(.2, h - .2)]) {
    c
      ..drawCircle(o, .18, _p(0xaafff4dc, .09))
      ..drawCircle(o, .055, _p(0xffffffff));
  }
}

/// La ventana que queda detrás de la persiana (las tiras van aparte), con la luz de afuera colándose.
void _dVidriera(Canvas c, Rect z) {
  c
    ..drawRect(z.inflate(.05), _p(0xffcfc8b8))
    ..drawRect(z, _baja(z, const [0xffb8aca4, 0xffc6bab0, 0xffa89c94]));
  for (var x = z.left + .07; x < z.right; x += .12) {
    c.drawLine(Offset(x, z.top), Offset(x, z.bottom), _raya(0x44605048, .012));
  }
}

void _dTv(Canvas c, Rect z) {
  // Apagada: el vidrio negro, con el reflejo de la ventana cruzándola.
  final w = z.width, h = z.height;
  c
    ..save()
    ..clipRect(z)
    ..translate(z.left, z.top)
    ..drawRect(_b(0, 0, w, h), _baja(_b(0, 0, w, h), const [0xff39414f, 0xff1a1e27, 0xff0b0d12]))
    ..drawPath(_poli([(w * .10, 0), (w * .38, 0), (w * .16, h), (-w * .12, h)]), _p(0x2ec8d8f0))
    ..drawPath(_poli([(w * .43, 0), (w * .50, 0), (w * .28, h), (w * .21, h)]), _p(0x24c8d8f0))
    ..drawRect(_b(0, 0, w, h), _raya(0xff050608, .02))
    ..restore();
}

/// Un cuadrito de marco negro con una ciudad en blanco y negro.
void _dCuadro(Canvas c, Rect z, int cual) {
  final a = z.deflate(z.width * .10), f = a.deflate(z.width * .08);
  c
    ..drawRect(z.shift(const Offset(.012, .016)), _p(0x55000000, .012))
    ..drawRect(z, _p(0xff17171a))
    ..drawRect(a, _p(0xffeae6dc))
    ..drawRect(f, _baja(f, const [0xffd6d6d4, 0xffa8a8a8, 0xff6c6c6e]));
  if (cual.isOdd) {
    // Un edificio en esquina.
    c.drawPath(_poli([(f.left + f.width * .2, f.bottom), (f.left + f.width * .2, f.top + f.height * .3), (f.left + f.width * .5, f.top + f.height * .1), (f.right - f.width * .1, f.top + f.height * .32), (f.right - f.width * .1, f.bottom)]), _p(0xff505054));
    for (var i = 1; i < 7; i++) {
      final y = f.top + f.height * (.25 + i * .10);
      c.drawLine(Offset(f.left + f.width * .24, y), Offset(f.right - f.width * .14, y), _raya(0xffb8b8ba, f.height * .02));
    }
  } else {
    // El puente y la torre, con lo rojo.
    c
      ..drawRect(_b(f.left + f.width * .55, f.top + f.height * .18, f.left + f.width * .78, f.bottom - f.height * .2), _p(0xff8c4a48))
      ..drawPath(_poli([(f.left + f.width * .55, f.top + f.height * .18), (f.left + f.width * .665, f.top + f.height * .04), (f.left + f.width * .78, f.top + f.height * .18)]), _p(0xff7a3a3a))
      ..drawLine(Offset(f.left, f.top + f.height * .3), Offset(f.left + f.width * .55, f.top + f.height * .55), _raya(0xff3c3c40, f.width * .04))
      ..drawRect(_b(f.left, f.bottom - f.height * .3, f.right, f.bottom - f.height * .24), _p(0xff3c3c40))
      ..drawRect(_b(f.left + f.width * .08, f.bottom - f.height * .32, f.left + f.width * .24, f.bottom), _p(0xffc02a28));
  }
}

// --- El comedor y la sala (fotos 2 a 18) -----------------------------------------------------------------------

void _dVentana(Canvas c, double w, double h) {
  _dPared(c, w, h, 0xffe6dfcd, cornisa: true);
  _dVidriera(c, const Rect.fromLTRB(.90, .62, 2.10, 1.62));
  // Las llaves, al lado de la puerta.
  c.drawRect(_b(.26, .92, .48, .96), _p(0xff6a4a30));
  for (final x in const [.30, .37, .44]) {
    c
      ..drawLine(Offset(x, .96), Offset(x, _r(1.06, 1.18)), _raya(0xff3a3a3e, .012))
      ..drawCircle(Offset(x, 1.0), .012, _p(0xffb0a890));
  }
}

void _dReloj(Canvas c, double w, double h) {
  c.translate(w / 2 - 1.29, -.48);
  // El reloj de la torre.
  const x = 1.29;
  c
    ..drawPath(_poli([(x - .02, .50), (x + .02, .50), (x + .05, .74), (x - .05, .74)]), _p(0xff24282b))
    ..drawPath(_poli([(x - .06, .92), (x + .06, .92), (x + .15, 1.16), (x + .09, 1.16), (x, 1.02), (x - .09, 1.16), (x - .15, 1.16)]), _p(0xff24282b))
    ..drawCircle(const Offset(x, .85), .115, _p(0xff24282b))
    ..drawCircle(const Offset(x, .85), .092, _p(0xffe6dcc0))
    ..drawLine(const Offset(x, .85), const Offset(x + .02, .78), _raya(0xff202020, .010))
    ..drawLine(const Offset(x, .85), const Offset(x + .05, .88), _raya(0xff202020, .010));
  for (var i = 0; i < 12; i++) {
    c.drawCircle(Offset(x + .076 * cos(i * pi / 6), .85 + .076 * sin(i * pi / 6)), .005, _p(0xff404040));
  }
}

void _dTele(Canvas c, double w, double h) {
  _dPared(c, w, h, 0xff66737a);
  // De lado a lado, lo de siempre; lo que sobra es pared: lisa a la izquierda, crema a la derecha.
  c
    ..drawRect(_b(0, 0, .56, h), _p(0xffe4dcc8))
    ..drawRect(_b(w - .56, 0, w, h), _p(0xffe9e2d0))
    ..save()
    ..translate(.55, 0);
  // Los paneles en relieve.
  var y = .10;
  while (y < h) {
    var x = .5;
    final a = _r(.10, .22);
    while (x < 2.1) {
      final l = _r(.18, .42), q = _b(x + .004, y + .004, min(2.1, x + l) - .004, y + a - .004);
      c
        ..drawRect(q, _p(_tono(0xff64737b, _r(.88, 1.10))))
        ..drawLine(q.topLeft, q.topRight, _raya(0x55c8d8e0, .007))
        ..drawLine(q.bottomLeft, q.bottomRight, _raya(0x77202a30, .010))
        ..drawLine(q.topRight, q.bottomRight, _raya(0x55202a30, .007));
      x += l;
    }
    y += a;
  }
  // La ola crema, con sus dos huecos redondos.
  final ola = Path()
    ..moveTo(0, 0)
    ..lineTo(.86, 0)
    ..cubicTo(.40, .55, .62, .85, .84, 1.20)
    ..cubicTo(1.02, 1.60, .62, 1.95, .60, 2.15)
    ..cubicTo(.58, 2.35, .70, 2.5, .80, h)
    ..lineTo(0, h)
    ..close();
  c
    ..drawPath(ola.shift(const Offset(.035, .01)), _p(0x66101820, .03))
    ..drawPath(ola, _cruza(_b(0, 0, .95, h), const [0xffe4dcc8, 0xffeee7d6]))
    ..drawPath(ola, _raya(0xfff8f3e6, .012));
  for (final o in const [Offset(.40, 1.18), Offset(.40, 1.62)]) {
    c
      ..drawCircle(o, .155, _p(0xfff6f0e0))
      ..drawCircle(o, .125, _p(0xff4a565c))
      ..drawArc(Rect.fromCircle(center: o, radius: .125), pi * .9, pi * .9, false, _raya(0x88101418, .03));
  }
  c
    ..drawRect(_b(1.10, .59, 1.78, .605), _p(0xffc8c8cc))
    ..drawPath(
      Path()
        ..moveTo(1.44, .66)
        ..cubicTo(1.42, 1.1, 1.50, 1.4, 1.52, 1.72),
      _raya(0xff14161a, .010),
    )
    ..drawRect(_b(1.47, 1.70, 1.62, 1.77), _p(0xffe8e4da));
  // Los tres nichos de la derecha, y la columna.
  c.drawRect(_b(2.06, 0, 2.96, h), _p(0xffe9e2d0));
  for (final (a, b) in const [(.10, .80), (.92, 1.56), (1.68, h26)]) {
    final q = _b(2.15, a, 2.70, b);
    c
      ..drawRect(q, _baja(q, const [0xff46535a, 0xff5c6a72]))
      ..drawRect(_b(q.left, q.top, q.left + .05, q.bottom), _p(0x55101418))
      ..drawRect(_b(q.left, q.top, q.right, q.top + .04), _p(0x55101418));
  }
  c
    // Los adornos: el letrerito, la muñeca de cerámica, el portarretrato y el banco amarillo.
    ..drawRect(_b(2.22, .70, 2.46, .80), _p(0xff7890b8))
    ..drawPath(_poli([(2.54, .80), (2.58, .58), (2.64, .58), (2.67, .80)]), _p(0xff6a80c0))
    ..drawPath(_poli([(2.33, 1.56), (2.40, 1.28), (2.44, 1.28), (2.51, 1.56)]), _p(0xffb84a8c))
    ..drawCircle(const Offset(2.42, 1.25), .035, _p(0xffe0b090))
    ..drawRect(_b(2.54, 1.34, 2.68, 1.56), _p(0xffd8c8a0))
    ..drawRect(_b(2.56, 1.36, 2.66, 1.54), _p(0xffa89878));
  c.restore();
  _dCornisa(c, w);
}

const h26 = 2.6;

void _dNichos(Canvas c, double w, double h) {
  _dPared(c, w, h, 0xffe9e3d2, cornisa: true);
  // Aquí la izquierda es la punta de afuera.
  for (final (z, abierto) in const [(Rect.fromLTRB(.12, .40, .62, .92), false), (Rect.fromLTRB(0, 1.0, .55, 1.58), true), (Rect.fromLTRB(.12, 1.70, .60, 2.13), false)]) {
    _hueco(c, _caja(z.left, z.top, z.right, z.bottom));
    c.drawRect(z, _raya(0x66a89c84, .018));
    if (abierto) _hueco(c, _caja(0, z.top + .01, .02, z.bottom - .01));
  }
  void matica(double x, double y, double t, int hoja, int pote) {
    c.drawPath(_poli([(x - t * .4, y - t), (x + t * .4, y - t), (x + t * .28, y), (x - t * .28, y)]), _p(pote));
    _follaje(c, Offset(x, y - t * 1.4), t * 1.6, t * 1.1, hoja, 26, t * .35);
  }

  matica(.24, 2.13, .11, 0xff4fae3c, 0xffece8e0);
  matica(.46, 2.13, .11, 0xff4fae3c, 0xff1d1d20);
  matica(.25, 1.58, .13, 0xffe48aa8, 0xffeee6ea);
  c
    ..drawRect(_b(.20, .68, .26, .92), _p(0xffc8c8d0))
    ..drawOval(_b(.30, .72, .42, .92), _p(0xffd6dce4))
    ..drawOval(_b(.46, .74, .57, .92), _p(0xff2a2a30));
}

/// Las flores del mantel: rojo, rosado y azul, muy menudas.
void _dFlores(Canvas c, Rect z) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, _p(0xffc06a80));
  const l = .085;
  for (var j = 0; j < z.height / l + 1; j++) {
    for (var i = 0; i < z.width / l + 1; i++) {
      final o = z.topLeft + Offset((i + (j.isOdd ? .5 : 0)) * l, j * l), k = const [0xffb42838, 0xffe8b8c4, 0xff34569c, 0xffe8dcc8, 0xffa83a68][_azar.nextInt(5)];
      c
        ..drawPath(_poli([(o.dx, o.dy - l * .52), (o.dx + l * .5, o.dy), (o.dx, o.dy + l * .52), (o.dx - l * .5, o.dy)]), _p(k))
        ..drawCircle(o, l * .20, _p(const [0xffe8c848, 0xff2a3c78, 0xfff0e8e0][_azar.nextInt(3)]));
    }
  }
  c.restore();
}

void _dMantelLado(Canvas c, double w, double h) {
  _dFlores(c, _b(0, 0, w, h * .55));
  c
    ..drawRect(_b(0, h * .52, w, h * .57), _p(0xfff0e8dc))
    ..drawRect(_b(0, h * .57, w, h * .86), _p(0xff2f8a3c))
    ..drawRect(_b(0, h * .86, w, h), _p(0xffa8283a));
  for (var x = .1; x < w; x += _r(.12, .25)) {
    c.drawRect(_b(x, 0, x + .05, h), _p(0x2a000000, .02));
  }
}

void _dAlfombra(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff1c4a3c));
  for (final (p, k) in [
    ([(0.0, .3), (1.1, 1.3), (.2, 2.5), (0.0, 2.5)], 0xff24352f),
    ([(w, 0.0), (w, 1.4), (.9, .9), (1.2, 0.0)], 0xff2c6a4c),
    ([(1.0, 1.4), (w, 1.7), (w, 2.5), (.7, 2.5)], 0xff183a34),
  ]) {
    c.drawPath(_poli(p), _p(k));
  }
  for (final (a, b) in [(const Offset(0, .3), const Offset(1.3, 1.5)), (Offset(w, .2), const Offset(.5, h26 - .2)), (const Offset(.1, 1.7), Offset(w, 1.5))]) {
    c.drawLine(a, b, _raya(0xffb09a48, .035));
  }
  _grano(c, z, 1400, .010, .16);
  c.drawRect(z.deflate(.015), _raya(0xff12241f, .03));
}

void _dAlfombraR(Canvas c, double w, double h) {
  final o = Offset(w / 2, h / 2);
  c.drawCircle(o, w / 2 - .02, _p(0xff8e8c88));
  for (var i = 0; i < 2600; i++) {
    final a = _r(0, 2 * pi), r = sqrt(_r()) * (w / 2 - .03), q = o + Offset(cos(a), sin(a)) * r;
    c.drawLine(q, q + Offset(_r(-.03, .03), _r(-.03, .03)), _raya(const [0x88c4c2bc, 0x885e5c5a, 0x88a8a6a2][_azar.nextInt(3)], .010));
  }
}

void _dMata(Canvas c, double w, double h) {
  final x = w / 2;
  for (var i = 0; i < 46; i++) {
    final d = _r(-.24, .24);
    c.drawPath(
      Path()
        ..moveTo(x + d * .2, h - .02)
        ..quadraticBezierTo(x + d * .4, h * .5, x + d, _r(.0, .35)),
      _raya(const [0xff8c4a44, 0xffa8685a, 0xff6c3430, 0xffc08c70][_azar.nextInt(4)], .009),
    );
  }
}

/// La pared del fondo del garage vista desde la sala: la ventana con persiana, el aire y el cuadrito azul.
void _dFondoSala(Canvas c, double w, double h) {
  _dPared(c, w, h, 0xffe6dfcd, cornisa: true);
  final o = w - 4.65;
  _dVidriera(c, _b(o + 1.99, .38, o + 3.03, 1.24));
  c
    ..translate(o, 0)
    ..drawRect(_b(3.24, .34, 4.18, .64), _p(0x44000000, .02))
    ..drawRect(_b(.62, .52, 1.02, .88), _p(0xff27305e))
    ..drawRect(_b(.70, .60, .81, .80), _p(0xffc8a848))
    ..drawRect(_b(.84, .60, .94, .80), _p(0xff9aa0c8));
}

void _dEnfriador(Canvas c, double w, double h) {
  c
    ..drawRect(_b(0, 0, w, h), _cruza(_b(0, 0, w, 1), const [0xffb8babe, 0xffd2d4d8, 0xffa4a6aa]))
    ..drawRect(_b(.03, .13, w - .03, .38), _baja(_b(0, .13, w, .38), const [0xff5c6066, 0xff888c92]))
    ..drawRect(_b(.03, .42, w - .03, h - .04), _p(0xffc4c6ca))
    ..drawRect(_b(.03, .42, w - .03, h - .04), _raya(0xff808488, .008))
    ..drawRect(_b(.10, .50, w - .10, .72), _p(0xff3a4a9c))
    ..drawCircle(Offset(w / 2, .06), .012, _p(0xff40c060));
}

/// El aire, desplegado: de arriba abajo, la tapa, el frente, la aleta por donde sopla y la barriga.
void _dAire(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _baja(z, const [0xfff2f2f0, 0xfffafaf8, 0xfff0f0ee, 0xffdcdcda]))
    ..drawRect(_b(0, h * .32, w, h * .325), _p(0x33000000))
    ..drawRect(_b(.05, h * .665, w - .05, h * .755), _p(0xff5c6064))
    ..drawRect(_b(.05, h * .69, w - .05, h * .735), _p(0xffe6e6e4))
    ..drawRect(_b(.05, h * .735, w - .05, h * .745), _p(0xff303438))
    ..drawRect(_b(w - .22, h * .54, w - .10, h * .575), _p(0xff9aa4b4))
    ..drawRect(_b(.08, h * .54, .20, h * .565), _p(0xff7a8088));
}

void _dBotellon(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _baja(_b(0, 0, w, h), const [0xff5c86d0, 0xff3a66b8, 0xff4a78c8, 0xff2c549c]));
  for (final x in const [.12, .34, .58, .80]) {
    c.drawRect(_b(x * w, 0, x * w + .035, h), _p(0x55dceaff, .012));
  }
}

void _dPorron(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff6c6460, 0xff4a4442, 0xff5c5450, 0xff383230]));
  for (var y = h * .25; y < h * .8; y += .035) {
    c.drawLine(Offset(0, y), Offset(w, y + .01), _raya(0x33d0b8a0, .008));
  }
}

void _dFlorero(Canvas c, double w, double h) {
  final x = w / 2;
  _follaje(c, Offset(x, .24), .34, .20, 0xff3c6c34, 24, .06);
  for (var i = 0; i < 26; i++) {
    c.drawCircle(Offset(x + _r(-.20, .20), _r(.04, .24)), _r(.018, .034), _p(const [0xffe0506c, 0xffc83050, 0xfff08c9c][_azar.nextInt(3)]));
  }
}

/// El tríptico del bosque al atardecer.
void _dPaisaje(Canvas c, double w, double h) {
  void cuadro(Rect z) {
    c
      ..drawRect(z.shift(const Offset(.012, .016)), _p(0x55000000, .015))
      ..drawRect(z, _p(0xff221814))
      ..save()
      ..clipRect(z.deflate(.028));
    final f = _b(0, 0, w, h);
    c.drawRect(f, _baja(f, const [0xffc83a18, 0xffe8782c, 0xfff0b048, 0xff6c7c34, 0xff34602c], const [0, .28, .46, .56, 1]));
    c.drawCircle(const Offset(1.12, .30), .10, _p(0xffffe490, .03));
    for (final (x, g) in const [(.10, .05), (.72, .035), (.86, .03), (.98, .03), (1.86, .04), (2.10, .05)]) {
      c.drawLine(Offset(x, .02), Offset(x + .02, .62), _raya(0xff3c2c20, g));
      _follaje(c, Offset(x, .12), .42, .26, 0xff2c5a28, 46, .05);
    }
    for (final (x, y, t) in const [(.22, .50, .16), (1.30, .46, .12), (1.50, .48, .13), (1.95, .50, .14)]) {
      c
        ..drawRect(_b(x, y, x + t, y + t * .6), _p(0xffe0d2b4))
        ..drawPath(_poli([(x - .02, y), (x + t / 2, y - t * .5), (x + t + .02, y)]), _p(0xff5c4030));
    }
    for (var i = 0; i < 70; i++) {
      c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), _r(.58, h)), width: _r(.05, .20), height: _r(.02, .05)), _p(const [0xaa6ca03c, 0xaa28542a, 0xaac8b440, 0xaa4c8468][_azar.nextInt(4)]));
    }
    c.restore();
  }

  cuadro(_b(0, .05, .46, h - .05));
  cuadro(_b(.50, .0, 1.70, h - .02));
  cuadro(_b(1.74, .05, w, h - .05));
}

/// El del pueblo colonial, en sepia, en tres pedazos.
void _dSepia(Canvas c, double w, double h) {
  for (var i = 0; i < 3; i++) {
    final z = _b(i * .455, i * .012, i * .455 + .435, h - .03 + i * .010);
    c
      ..drawRect(z.shift(const Offset(.012, .018)), _p(0x55000000, .015))
      ..drawRect(z, _p(0xff33231a))
      ..save()
      ..clipRect(z.deflate(.03));
    c
      ..drawRect(z, _baja(z, const [0xffe6d8b0, 0xffd8c898, 0xffb09060, 0xff80603c]))
      ..drawPath(_poli([(-.1, .55), (.3, .28), (.55, .42), (.85, .22), (1.1, .40), (1.5, .30), (1.5, .6), (-.1, .6)]), _p(0xff8c94a4))
      ..drawPath(_poli([(0, .62), (.0, .40), (.42, .52), (.42, .72)]), _p(0xffc88c4c))
      ..drawPath(_poli([(0, .40), (.0, .30), (.48, .47), (.42, .54)]), _p(0xff9c4c28))
      ..drawPath(_poli([(w, .10), (w, h), (1.06, .70), (1.06, .34)]), _p(0xff6c4a30))
      ..drawPath(_poli([(w, .04), (w, .20), (1.0, .42), (1.02, .30)]), _p(0xff8c4426))
      ..drawRect(_b(.55, .44, .95, .66), _p(0xffb48850))
      ..drawArc(_b(.66, .48, .84, .80), pi, pi, true, _p(0xff4c3420))
      ..drawPath(_poli([(.5, h), (.70, .64), (.82, .64), (1.05, h)]), _p(0xffdcc490));
    _follaje(c, const Offset(.42, .16), .34, .22, 0xff5c4c28, 34, .05);
    _follaje(c, const Offset(.95, .12), .30, .24, 0xff4c3c20, 34, .05);
    c.restore();
  }
}

// --- La cocina y el pasillito (fotos 27 a 59) ------------------------------------------------------------------

void _dPanelito(Canvas c, Rect q, {int color = 0xff6a3a26, bool derecha = true}) {
  _dMadera(c, q, color, parada: true);
  c
    ..drawRect(q, _raya(0xff2c1610, .012))
    ..drawRect(q.deflate(.035), _raya(0x55d09870, .006));
  final x = derecha ? q.right - .05 : q.left + .05;
  c.drawLine(Offset(x, q.center.dy - .05), Offset(x, q.center.dy + .05), _raya(0xffc8c4bc, .014));
}

void _dGabArriba(Canvas c, double w, double h) {
  _dMadera(c, _b(0, 0, w, h), 0xffb07850);
  for (var i = 0; i < 5; i++) {
    final a = (w - .08) / 5;
    final q = _b(.04 + i * a + .012, .05, .04 + (i + 1) * a - .012, h - .06);
    if (i == 3) {
      c.drawRect(q, _baja(q, const [0xff2c1c16, 0xff46302a]));
      for (final x in const [.06, .16, .27]) {
        c.drawRRect(_red(q.left + x, q.bottom - .16, q.left + x + .08, q.bottom, .01), _p(const [0xffe0e4e8, 0xffb8c8d8, 0xffd8c8b8][(x * 10).round() % 3]));
      }
    } else {
      _dPanelito(c, q, derecha: i.isEven);
    }
  }
}

void _dGabAbajo(Canvas c, double w, double h) {
  _dMadera(c, _b(0, 0, w, h), 0xff8c5638);
  c.drawRect(_b(0, h - .08, w, h), _p(0xff2a1812));
  for (var i = 0; i < 4; i++) {
    final a = w / 4;
    _dPanelito(c, _b(i * a + .012, .06, (i + 1) * a - .012, h - .10), derecha: i.isEven, color: 0xff7a4630);
  }
}

void _dGabLado(Canvas c, double w, double h) {
  _dMadera(c, _b(0, 0, w, h), 0xff8c5638);
  c.drawRect(_b(0, h - .08, w, h), _p(0xff2a1812));
  // Las gavetas, la cocina de acero y lo que queda hasta la barra.
  for (var i = 0; i < 4; i++) {
    final q = _b(.34, .05 + i * .19, .68, .22 + i * .19);
    _dMadera(c, q, 0xff7a4630);
    c
      ..drawRect(q, _raya(0xff2c1610, .010))
      ..drawLine(Offset(.46, q.center.dy), Offset(.56, q.center.dy), _raya(0xffc8c4bc, .014));
  }
  _dPanelito(c, _b(.02, .05, .32, h - .10), color: 0xff7a4630);
  final z = _b(.70, 0, 1.35, h - .02);
  c
    ..drawRect(z, _baja(z, const [0xffb4b6b8, 0xff8c8e92]))
    ..drawRect(_b(.70, 0, 1.35, .15), _p(0xffc4c6c8))
    ..drawRect(_b(.75, .22, 1.30, .70), _p(0xff17181b))
    ..drawRect(_b(.80, .28, 1.25, .64), _baja(_b(0, .28, 1, .64), const [0xff2c2e34, 0xff141518]))
    ..drawLine(const Offset(.78, .19), const Offset(1.27, .19), _raya(0xffe4e6e8, .022));
  for (var i = 0; i < 5; i++) {
    c
      ..drawCircle(Offset(.78 + i * .12, .08), .026, _p(0xff505256))
      ..drawCircle(Offset(.78 + i * .12, .08), .020, _p(0xfff0f0ee));
  }
  _dPanelito(c, _b(1.38, .05, w - .02, h - .10), color: 0xff7a4630);
}

void _dHornillas(Canvas c, double w, double h) {
  c
    ..drawRect(_b(0, 0, w, h), _p(0xff85888c))
    ..drawRect(_b(.03, .03, w - .03, h - .03), _p(0xff1d1e21));
  for (final o in [Offset(w * .28, h * .27), Offset(w * .28, h * .73), Offset(w * .72, h * .27), Offset(w * .72, h * .73)]) {
    c
      ..drawCircle(o, .055, _p(0xff4c4e52))
      ..drawCircle(o, .030, _p(0xff0c0c0e))
      ..drawLine(o - const Offset(.11, 0), o + const Offset(.11, 0), _raya(0xff3a3c40, .012))
      ..drawLine(o - const Offset(0, .11), o + const Offset(0, .11), _raya(0xff3a3c40, .012));
  }
}

void _dNevera(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xff1c1212))
    ..drawRect(_b(.02, .02, w - .02, h - .02), _cruza(z, const [0xff5c6066, 0xff8a8e94, 0xff6c7076, 0xff54585e]));
  // Los imanes.
  c
    ..drawPath(_poli([(.40, .20), (.46, .14), (.52, .20), (.46, .30)]), _p(0xffd05058))
    ..drawRect(_b(.18, .38, .24, .46), _p(0xffe0d8d0))
    ..drawRect(_b(.30, .46, .40, .53), _p(0xffc8b8b0))
    ..drawOval(_b(.48, .42, .62, .52), _p(0xffe060a0));
}

/// El espejo redondo del fondo: refleja la sala, y a nadie más.
void _dEspejo(Canvas c, double w, double h) {
  final o = Offset(w / 2, h / 2);
  c
    ..drawCircle(o, .46, _p(0xff4c2216))
    ..drawCircle(o, .44, _raya(0xff8c4a30, .018))
    ..drawCircle(o, .395, _raya(0xff2c120c, .014))
    ..save()
    ..clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: .385)));
  final z = Rect.fromCircle(center: o, radius: .385);
  c
    ..drawRect(z, _p(0xffd8d2c2))
    ..drawRect(_b(z.left, z.top, z.right, z.top + .17), _p(0xffe8e4da))
    ..drawLine(Offset(z.left, z.top + .10), Offset(z.right, z.top + .06), _raya(0xff3448f0, .022))
    ..drawRect(_b(z.left, o.dy + .16, z.right, z.bottom), _baja(_b(0, o.dy + .16, 1, z.bottom), const [0xffa85a2c, 0xffc07038]));
  _dVidriera(c, _b(o.dx + .06, o.dy - .20, o.dx + .24, o.dy - .06));
  c.drawRRect(_red(o.dx - .18, o.dy - .21, o.dx - .02, o.dy - .15, .01), _p(0xfff4f4f2));
  for (var i = 0; i < 5; i++) {
    for (var j = 0; j < 2; j++) {
      c.drawRect(Rect.fromLTWH(o.dx - .10 + i * .085, o.dy + .01 + j * .08, .085, .08), _p((i + j).isEven ? 0xff222226 : 0xffe6e0d2));
    }
  }
  c
    ..drawPath(_poli([(z.left, z.top), (z.left + .16, z.top + .1), (z.left + .16, z.bottom - .1), (z.left, z.bottom)]), _p(0xffeae5d8))
    ..drawPath(_poli([(z.left + .05, o.dy - .16), (z.left + .13, o.dy - .12), (z.left + .13, o.dy + .10), (z.left + .05, o.dy + .14)]), _p(0xff8c6a48))
    ..drawPath(_poli([(z.left, o.dy + .1), (o.dx + .1, z.top), (o.dx + .22, z.top), (z.left, o.dy + .26)]), _p(0x22ffffff))
    ..restore();
}

/// La papelera verde, vacía: se ve la malla y nada adentro.
void _dPapelera(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xff155034));
  for (var y = .09; y < h; y += .05) {
    c.drawLine(Offset(0, y), Offset(w, y), _raya(0xff35a062, .014));
  }
  for (var x = .025; x < w; x += .05) {
    c.drawLine(Offset(x, 0), Offset(x, h), _raya(0xff35a062, .014));
  }
  c.drawRect(_b(0, 0, w, .06), _p(0xff3cb06c));
}

// --- Las puertas y los cuartos (fotos 44 a 79) -----------------------------------------------------------------

void _dPuerta(Canvas c, double w, double h, int color, {bool lisa = false}) {
  final z = _b(0, 0, w, h);
  _dMadera(c, z, color, parada: true);
  if (!lisa) {
    for (final q in [_b(.13, .12, w - .13, h * .56), _b(.13, h * .64, w - .13, h - .12)]) {
      c
        ..drawRect(q, _p(0x55000000))
        ..drawRect(q, _raya(0x66906858, .010));
      for (var x = q.left; x < q.right; x += (q.width) / 5) {
        c.drawLine(Offset(x, q.top), Offset(x, q.bottom), _raya(0x66000000, .008));
      }
    }
  }
  c
    ..drawRect(z, _raya(0xaa120a08, .024))
    ..drawRect(_b(.045, h * .50, .085, h * .56), _p(0xff8c8474))
    ..drawCircle(Offset(.075, h * .53), .030, _p(0xffd8d0b8));
}

void _dPuertaLisa(Canvas c, double w, double h) {
  _dMadera(c, _b(0, 0, w, h), 0xff3a2018, parada: true);
  c
    ..drawRect(_b(0, 0, w, h), _raya(0xffb8a890, .014))
    ..drawCircle(Offset(.08, h * .53), .030, _p(0xffc8c0b0));
}

/// El lazo rosado.
void _dLazo(Canvas c, Offset o) {
  for (final s in const [-1.0, 1.0]) {
    c
      ..drawPath(_poli([(o.dx, o.dy), (o.dx + s * .17, o.dy - .11), (o.dx + s * .19, o.dy + .06)]), _p(0xffd05c94))
      ..drawPath(_poli([(o.dx, o.dy), (o.dx + s * .12, o.dy - .06), (o.dx + s * .13, o.dy + .03)]), _p(0xffe884b0))
      ..drawPath(_poli([(o.dx, o.dy), (o.dx + s * .03, o.dy + .30), (o.dx + s * .09, o.dy + .28)]), _p(0xffb44c84));
  }
  c.drawCircle(o, .035, _p(0xfff098c0));
}

/// Verde azulada con lunares dorados, tendida.
void _dColchaA(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff133c3e));
  for (var i = 0; i < 14; i++) {
    final x = _r(0, w), y = _r(0, h);
    c.drawPath(
      Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + _r(-.4, .4), y + _r(-.3, .3), x + _r(-.6, .6), y + _r(-.4, .4)),
      _raya(0x55a8a468, .006),
    );
  }
  for (var j = 0; j < 5; j++) {
    for (var i = 0; i < 5; i++) {
      final o = Offset(.24 + i * .48 + (j.isOdd ? .22 : 0), .22 + j * .39);
      c
        ..drawOval(Rect.fromCenter(center: o, width: .22, height: .17), _p(0xffa89a62))
        ..drawOval(Rect.fromCenter(center: o, width: .15, height: .11), _p(0x55e8dca0));
    }
  }
  _manchas(c, z, 10, 0xff000000, .3, alfa: .22);
  c.drawRect(z, _raya(0xff0a2426, .03));
}

/// Negra, gris y verde, tendida.
void _dColchaB(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff20232a));
  for (var y = .10; y < h; y += .58) {
    c
      ..drawRect(_b(0, y, w, y + .20), _p(0xff6c7076))
      ..drawRect(_b(0, y + .20, w, y + .23), _p(0xfff0f0ee))
      ..drawRect(_b(0, y + .26, w, y + .29), _p(0xff58b830))
      ..drawRect(_b(0, y + .32, w, y + .34), _p(0xff58b830));
  }
  for (var x = .55; x < w; x += .75) {
    c
      ..drawRect(_b(x, 0, x + .05, h), _p(0xffe8e8e6))
      ..drawRect(_b(x + .08, 0, x + .24, h), _p(0x6690949a));
  }
  _manchas(c, z, 10, 0xff000000, .3, alfa: .16);
  c.drawRect(z, _raya(0xff0c0e12, .03));
}

void _dColchon(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xffa8987c))
    ..drawRect(_b(0, 0, w, .15), _p(0xff1c3438))
    ..drawRect(_b(0, .15, w, .17), _p(0x66000000))
    ..drawRect(_b(0, h - .10, w, h), _p(0xff2c1c14));
  for (var x = 0.0; x < w; x += .16) {
    c
      ..drawLine(Offset(x, .18), Offset(x + .16, h - .10), _raya(0x55685840, .008))
      ..drawLine(Offset(x + .16, .18), Offset(x, h - .10), _raya(0x55685840, .008));
  }
}

/// El estante del cuarto, ordenado: unos libros, dos cajitas y un peluche.
void _dEstante(Canvas c, double w, double h) {
  _dMadera(c, _b(0, 0, w, h), 0xff3a1c14, parada: true);
  for (var i = 0; i < 5; i++) {
    final q = _b(.06, .05 + i * .345, w - .06, .345 + i * .345);
    c
      ..drawRect(q, _baja(q, const [0xff140a08, 0xff28140e]))
      ..drawRect(_b(.04, q.bottom, w - .04, q.bottom + .045), _p(0xff54281c));
    if (i == 0 || i == 2) {
      var x = q.left + .06;
      while (x < q.left + (i == 0 ? .52 : .36)) {
        final a = _r(.025, .05);
        c.drawRect(_b(x, q.bottom - _r(.16, .24), x + a - .004, q.bottom), _p(const [0xff8c3c38, 0xff3c5c84, 0xffc8b890, 0xff4c7c54, 0xff7a5c8c][_azar.nextInt(5)]));
        x += a;
      }
    }
    if (i == 1) c.drawRRect(_red(.50, q.bottom - .15, .78, q.bottom, .02), _p(0xffb8a8c8));
    if (i == 2) c.drawOval(_b(.60, q.bottom - .17, .76, q.bottom), _p(0xffd05c88));
    if (i == 3) c.drawRRect(_red(.14, q.bottom - .18, .42, q.bottom, .02), _p(0xff5c7c9c));
  }
}

/// Las gavetas plásticas verdes y amarillas.
void _dGavetero(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xff17684c));
  for (var i = 0; i < 5; i++) {
    final q = _b(.03, .03 + i * .212, w - .03, .222 + i * .212);
    c
      ..drawRRect(RRect.fromRectAndRadius(q, const Radius.circular(.015)), _p(i.isEven ? 0xff2c8a5c : 0xffd8b43c))
      ..drawRRect(_red(w * .32, q.top + .04, w * .68, q.top + .075, .015), _p(0x88103828));
    for (var x = q.left + .03; x < q.right; x += .05) {
      c.drawLine(Offset(x, q.top + .10), Offset(x, q.bottom - .02), _raya(0x33082818, .010));
    }
  }
}

/// Una puerta del escaparate (foto 18): madera color vino y su agarradera curva.
void _dHojaCloset(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _dMadera(c, z, 0xff4c1e1c, parada: true);
  c
    ..drawRect(z, _cruza(z, const [0x2affc0b0, 0x00000000, 0x33100404]))
    ..drawRect(z, _raya(0xaa1c0a0a, .014));
  for (final (g, k) in const [(.030, 0xff5a5652), (.018, 0xffe8e6e2)]) {
    c.drawArc(Rect.fromCenter(center: Offset(.075, h * .54), width: .06, height: .24), pi / 2, pi, false, _raya(k, g));
  }
  // Dos o tres calcomanías viejas.
  for (final (x, y, k) in const [(.36, .52, 0xffd8d4cc), (.44, .60, 0xffd8c060), (.40, .82, 0xffc8c4c0)]) {
    c.drawCircle(Offset(x, y), .011, _p(k));
  }
}

/// La ropa colgada (foto 18): camisas y chaquetas en sus ganchos, una al lado de la otra.
void _dRopa(Canvas c, double w, double h) {
  const tela = [0xffeef0ec, 0xffb8ccd0, 0xff2c2f5e, 0xff74745c, 0xff7894b4, 0xffd8dce0, 0xff2a2e48, 0xffe8b4c0, 0xff8ea8b8];
  final n = tela.length, paso = (w - .16) / (n - 1);
  for (var i = 0; i < n; i++) {
    final x = .08 + i * paso, largo = h * const [.86, .92, .88, .96, .80, .84, .90, .97, .82][i], a = .085 + .012 * (i % 3), k = tela[i];
    // El gancho.
    c.drawPath(
      Path()
        ..moveTo(x, .10)
        ..lineTo(x, .045)
        ..arcToPoint(Offset(x + .02, .02), radius: const Radius.circular(.022)),
      _raya(0xffa8acb0, .009),
    );
    final cuerpo = Path()
      ..moveTo(x - .022, .10)
      ..quadraticBezierTo(x - a, .13, x - a, .24)
      ..lineTo(x - a * .96, largo)
      ..quadraticBezierTo(x, largo + .02, x + a * .9, largo - .01)
      ..lineTo(x + a, .23)
      ..quadraticBezierTo(x + a * .9, .13, x + .022, .10)
      ..close();
    final z = _b(x - a, .1, x + a, largo);
    c
      ..drawPath(cuerpo, _cruza(z, [_tono(k, .62), _tono(k, 1.06), _tono(k, .9), _tono(k, .55)], const [0, .35, .7, 1]))
      ..save()
      ..clipPath(cuerpo);
    if (i == 6) {
      for (var y = .30; y < largo; y += .07) {
        c.drawRect(_b(x - a, y, x + a, y + .03), _p(0xffe4e6e8));
      }
    }
    for (var q = 0; q < 5; q++) {
      final px = _r(x - a * .8, x + a * .8);
      c.drawLine(Offset(px, _r(.25, .5)), Offset(px + _r(-.02, .02), largo), _raya(0x44000000, .010));
    }
    c
      ..drawLine(Offset(x, .12), Offset(x, largo), _raya(0x55000000, .006))
      ..restore()
      // La manga que cuelga por delante.
      ..drawLine(Offset(x + a * .75, .22), Offset(x + a * .82, largo * .82), _raya(_tono(k, .74), .052))
      ..drawLine(Offset(x + a * .68, .23), Offset(x + a * .74, largo * .80), _raya(_tono(k, .98), .026));
  }
}

/// La puerta del baño (fotos 8 y 13): tabla lisa barnizada, con el pie astillado y su pomo.
void _dPuertaBano(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _dMadera(c, z, 0xff4e2a18, parada: true);
  c.drawRect(z, _baja(z, const [0x55b07838, 0x33804c20, 0x00000000, 0x33180804], const [0, .25, .55, 1]));
  for (var i = 0; i < 26; i++) {
    final x = _r(0, w);
    c.drawPath(
      Path()
        ..moveTo(x, 0)
        ..cubicTo(x + _r(-.05, .05), h * .3, x + _r(-.05, .05), h * .6, x + _r(-.04, .04), h),
      _raya(const [0x33180804, 0x22d09850][i % 2], _r(.004, .014)),
    );
  }
  c.drawPath(_poli([(w * .42, h), (w * .46, h - .10), (w * .49, h - .03), (w * .53, h - .15), (w * .56, h - .04), (w * .60, h)]), _p(0xffc09a68));
  c
    ..drawRect(z, _raya(0xaa180c08, .016))
    ..drawCircle(Offset(.075, h * .53), .042, _p(0xff6c6a68))
    ..drawCircle(Offset(.072, h * .528), .033, _p(0xffd4d4d2))
    ..drawCircle(Offset(.064, h * .522), .012, _p(0xffffffff));
}

/// Los azulejos (foto 3): beige con vetas marrones, y la junta clara.
void _dAzulejo(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xffe0cdb4));
  final a = w / 4, b = h / 4;
  for (var i = 0; i < 4; i++) {
    for (var j = 0; j < 4; j++) {
      final z = _b(i * a + .004, j * b + .004, (i + 1) * a - .004, (j + 1) * b - .004);
      c
        ..save()
        ..clipRect(z)
        ..drawRect(z, _p(_tono(0xffc8a888, _r(.95, 1.05))));
      _manchas(c, z, 7, 0xffe4d0b4, .09, alfa: .6);
      _manchas(c, z, 7, 0xff966c4a, .07, alfa: .5);
      for (var k = 0; k < 4; k++) {
        _grieta(c, Offset(_r(z.left, z.right), _r(z.top, z.bottom)), _r(0, 6.3), _r(.08, .22), .004, 0x66805a3c, ramas: 1);
      }
      c
        ..drawRect(z, Paint()..shader = Gradient.linear(z.topLeft, z.bottomRight, const [Color(0x30ffffff), Color(0x00ffffff), Color(0x18000000)], const [0, .5, 1]))
        ..restore();
    }
  }
}

void _dPisoBano(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xffd8c69a))
    ..save()
    ..clipRect(z);
  _manchas(c, z, 40, 0xfff0e4c0, .12, alfa: .5);
  _manchas(c, z, 40, 0xffa88c58, .10, alfa: .35);
  // En diagonal.
  for (var i = -4; i < 8; i++) {
    c
      ..drawLine(Offset(i * .30, 0), Offset(i * .30 + h, h), _raya(0xff9c8660, .009))
      ..drawLine(Offset(i * .30, 0), Offset(i * .30 - h, h), _raya(0xff9c8660, .009));
  }
  c.restore();
}

/// El vidrio rosado de la ducha (fotos 10 y 14): granulado, con su marco de aluminio blanco.
void _dVidrioR(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _cruza(z, const [0xffb07878, 0xffc89090, 0xffb87e80, 0xffa87072], const [0, .3, .65, 1]));
  for (var i = 0; i < 5200; i++) {
    c.drawCircle(Offset(_r(0, w), _r(0, h)), _r(.002, .005), _p(i.isEven ? 0x38ffffff : 0x30582c30));
  }
  c
    ..drawRect(_b(w * .22, 0, w * .34, h), _p(0x30ffffff, .03))
    ..drawRect(z.deflate(.02), _raya(0xffc4c4c2, .046))
    ..drawRect(z.deflate(.017), _raya(0xffeeeeec, .034));
}

/// El espejo ovalado, sin marco: solo refleja los azulejos.
void _dOvalo(Canvas c, double w, double h) {
  final z = _b(.012, .012, w - .012, h - .012);
  c
    ..drawOval(z.shift(const Offset(.006, .008)), _p(0x66403020, .006))
    ..drawOval(z, _p(0xffe8eeee))
    ..drawOval(z.deflate(.007), Paint()..shader = Gradient.linear(z.topLeft, z.bottomRight, const [Color(0xffc8ccc8), Color(0xff9ca4a8), Color(0xffb8a894), Color(0xffd8dcd8)], const [0, .4, .7, 1]))
    ..save()
    ..clipPath(Path()..addOval(z.deflate(.01)))
    ..drawPath(_poli([(w * .2, 0), (w * .45, 0), (w * .1, h), (-.1, h)]), _p(0x44ffffff, .01))
    ..restore();
}

/// El gabinetico: marco rosado, tapa transparente y los cepillos adentro.
void _dGabinete(Canvas c, double w, double h) {
  c
    ..drawRect(_b(0, 0, w, h), _p(0xffd89a98))
    ..drawRRect(_red(.012, .012, w - .012, h - .012, .06), _p(0xffe0a8a4))
    ..drawRRect(_red(.035, .035, w - .035, h - .075, .045), _p(0xff9c6c70))
    ..drawRRect(_red(.045, .045, w - .045, h - .085, .04), _p(0xffb88890))
    ..drawRect(_b(.05, .17, w - .12, .185), _p(0xffd8a0a0))
    ..drawRect(_b(w - .13, .06, w - .12, .19), _p(0xffd8a0a0));
  for (final (x, k) in const [(.07, 0xff3868b0), (.11, 0xfff0f0f0), (.15, 0xff2c5490), (.20, 0xffe8e8ec)]) {
    c.drawLine(Offset(x, h - .10), Offset(x + .08, h - .115), _raya(k, .014));
  }
  c
    ..drawPath(_poli([(.06, .05), (.15, .05), (.09, h - .10), (.05, h - .10)]), _p(0x40ffffff))
    ..drawRRect(_red(w / 2 - .03, h - .055, w / 2 + .03, h - .035, .01), _p(0xff7c4c50));
}


// --- Los muebles, de cerca ---------------------------------------------------------------------------------------

/// Las tablas del mesón, la barra y la pared de la cocina: listones de largos distintos, cada uno con su veta y su canto.
void _dTablas(Canvas c, double w, double h) {
  const tonos = [0xff7c4833, 0xff9c6748, 0xff875038, 0xffab7852, 0xff74402e, 0xff93604a];
  const n = 9;
  for (var i = 0; i < n; i++) {
    var x = -_r(0, .5);
    while (x < w) {
      final l = _r(.45, .85), q = _b(max(0, x), i * h / n, min(w, x + l), (i + 1) * h / n);
      if (q.width > 0) {
        _dMadera(c, q, _tono(tonos[_azar.nextInt(6)], _r(.95, 1.05)));
        c
          ..drawRect(q, _baja(q, const [0x22ffe0c0, 0x00000000, 0x28200800]))
          ..drawLine(q.topLeft, q.bottomLeft, _raya(0x55281006, .005))
          ..drawLine(q.bottomLeft, q.bottomRight, _raya(0x44281006, .004));
      }
      x += l;
    }
  }
  // El barniz.
  _manchas(c, _b(0, 0, w, h), 8, 0xffffe8d0, .4, alfa: .10);
}

void _dMaderaLisa(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _dMadera(c, z, 0xff8a5636);
  for (var i = 0; i < 9; i++) {
    final y = _r(0, h);
    c.drawPath(
      Path()
        ..moveTo(0, y)
        ..cubicTo(w * .3, y + _r(-.05, .05), w * .6, y + _r(-.05, .05), w, y + _r(-.03, .03)),
      _raya(0x3a3c1a0a, _r(.006, .016)),
    );
  }
  _manchas(c, z, 8, 0xffffdcb0, .3, alfa: .14);
}

/// Lo redondo del banquito, visto desde arriba.
void _dAsiento(Canvas c, double w, double h) {
  final o = Offset(w / 2, h / 2);
  c
    ..save()
    ..clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: w / 2 - .005)));
  _dMadera(c, _b(0, 0, w, h), 0xff7c4426);
  c
    ..drawCircle(o - const Offset(.03, .04), .10, _p(0x44ffd8a8, .05))
    ..drawCircle(o, w / 2 - .012, _raya(0x88401c0c, .014))
    ..restore();
}

/// Los paneles en relieve: cada cuadro son dos por dos, y cada uno tiene picos que cogen la luz de arriba a la izquierda.
void _dMeson(Canvas c, double w, double h) {
  final a = w / 7, b = (h - .02) / 2;
  for (var i = 0; i < 7; i++) {
    for (var j = 0; j < 2; j++) {
      final negro = (i + j).isEven;
      for (var u = 0; u < 4; u++) {
        final z = Rect.fromLTWH(i * a + u % 2 * a / 2, j * b + u ~/ 2 * b / 2, a / 2, b / 2);
        // Los puntos de la red, con su altura; los de adentro se corren un poco.
        const n = 4;
        final p = [
          for (var y = 0; y <= n; y++)
            for (var x = 0; x <= n; x++)
              (
                Offset(z.left + (x + (x == 0 || x == n ? 0 : _r(-.22, .22))) * z.width / n, z.top + (y + (y == 0 || y == n ? 0 : _r(-.22, .22))) * z.height / n),
                x == 0 || y == 0 || x == n || y == n ? _r(0, .010) : ((x + y).isEven ? _r(.030, .050) : _r(.004, .018)),
              ),
        ];
        void cara((Offset, double) q, (Offset, double) r, (Offset, double) s) {
          final e = r.$1 - q.$1, f = s.$1 - q.$1, eh = r.$2 - q.$2, fh = s.$2 - q.$2;
          var nx = e.dy * fh - eh * f.dy, ny = eh * f.dx - e.dx * fh, nz = e.dx * f.dy - e.dy * f.dx;
          if (nz < 0) {
            nx = -nx;
            ny = -ny;
            nz = -nz;
          }
          final l = sqrt(nx * nx + ny * ny + nz * nz), luz = max(0.0, (-.45 * nx - .62 * ny + .64 * nz) / l);
          final k = negro ? Color.lerp(const Color(0xff0c0b0d), const Color(0xff8c8a92), pow(luz, 5) * .85)! : Color.lerp(const Color(0xff8f887c), const Color(0xfffaf7ee), min(1, luz * 1.12))!;
          final t = Path()..addPolygon([q.$1, r.$1, s.$1], true);
          c
            ..drawPath(t, Paint()..color = k)
            ..drawPath(t, _raya(k.toARGB32(), .0025));
        }

        for (var y = 0; y < n; y++) {
          for (var x = 0; x < n; x++) {
            final q = p[y * (n + 1) + x], r = p[y * (n + 1) + x + 1], s = p[(y + 1) * (n + 1) + x], t = p[(y + 1) * (n + 1) + x + 1];
            if ((x + y).isEven) {
              cara(q, r, t);
              cara(q, t, s);
            } else {
              cara(q, r, s);
              cara(r, t, s);
            }
          }
        }
      }
      c.drawRect(Rect.fromLTWH(i * a, j * b, a, b), _raya(negro ? 0xaa000000 : 0x55605848, .006));
    }
  }
  c
    ..drawRect(_b(0, 0, w, .06), _p(0x44000000, .03))
    ..drawRect(_b(0, h - .02, w, h), _p(0xffd8d2c4));
}

// El cuero negro: hondo en las costuras, con brillos azulados en lo que sobresale.
const _cueroNegro = 0xff1b1c21;

/// Un cojín: abombado, con el brillo hacia arriba.
void _dCojin(Canvas c, Rect z, {double brillo = 1}) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, _p(_cueroNegro));
  final o = z.center - Offset(0, z.height * .16);
  c
    ..drawOval(Rect.fromCenter(center: z.center, width: z.width * .95, height: z.height * .92), _p(0xff2b2d34, z.shortestSide * .12))
    ..drawOval(Rect.fromCenter(center: o, width: z.width * .72, height: z.height * .42), _p(Color.fromRGBO(120, 130, 150, .42 * brillo).toARGB32(), z.shortestSide * .13))
    ..drawOval(Rect.fromCenter(center: o - Offset(z.width * .10, z.height * .05), width: z.width * .32, height: z.height * .12), _p(Color.fromRGBO(200, 208, 225, .30 * brillo).toARGB32(), z.shortestSide * .06));
  // Las arruguitas que salen de las costuras.
  for (var i = 0; i < 7; i++) {
    final x = _r(z.left, z.right), arriba = _azar.nextBool(), y = arriba ? z.top : z.bottom, s = arriba ? 1 : -1;
    c.drawPath(
      Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + _r(-.02, .02), y + s * .03, x + _r(-.04, .04), y + s * _r(.04, .08)),
      _raya(0x66000000, .006)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .003),
    );
  }
  c.restore();
}

/// Todo el sofá estirado: de abajo hacia arriba, el faldón, el asiento, el respaldo con sus botones y la espalda.
void _dSofa(Canvas c, double w, double h) {
  final m = estirado(perfilSofa), z = _b(0, 0, w, h);
  double y(int i) => h * (1 - m[i] / m.last);
  c.drawRect(z, _p(_cueroNegro));
  const n = 6;
  final a = w / n;
  // El faldón y el asiento, en cojines largos partidos a la mitad.
  final frente = y(3), medio = (y(3) + y(6)) / 2, junta = y(6), arriba = y(11), copete = y(12);
  for (var i = 0; i < n; i++) {
    _dCojin(c, _b(i * a, frente, (i + 1) * a, h), brillo: .55);
    _dCojin(c, _b(i * a, medio, (i + 1) * a, frente));
    _dCojin(c, _b(i * a, junta, (i + 1) * a, medio));
    // El respaldo: tres filas.
    for (var j = 0; j < 3; j++) {
      final t = (junta - arriba) / 3;
      _dCojin(c, _b(i * a, arriba + j * t, (i + 1) * a, arriba + (j + 1) * t), brillo: 1.1 - .25 * j);
    }
    _dCojin(c, _b(i * a, copete, (i + 1) * a, arriba), brillo: 1.2);
  }
  // Las costuras: una sombra blanda y el hilo.
  void costura(Offset p, Offset q, {double g = 1}) => c
    ..drawLine(p, q, _raya(0xaa000000, .020 * g)..maskFilter = MaskFilter.blur(BlurStyle.normal, .008 * g))
    ..drawLine(p, q, _raya(0xff060607, .006 * g))
    ..drawLine(p + const Offset(.005, .006), q + const Offset(.005, .006), _raya(0x33a8b0c0, .003));
  for (var i = 0; i <= n; i++) {
    costura(Offset(i * a, copete), Offset(i * a, h));
  }
  for (final k in [frente, medio, arriba]) {
    costura(Offset(0, k), Offset(w, k));
  }
  for (var j = 1; j < 3; j++) {
    final k = arriba + (junta - arriba) * j / 3;
    costura(Offset(0, k), Offset(w, k), g: .8);
    for (var i = 0; i <= n; i++) {
      c
        ..drawCircle(Offset(i * a, k), .026, _p(0xcc000000, .010))
        ..drawCircle(Offset(i * a, k), .012, _p(0xff26282e))
        ..drawCircle(Offset(i * a - .003, k - .004), .005, _p(0xaaa8b0c0));
    }
  }
  // Donde el asiento se mete debajo del respaldo; y la espalda, lisa.
  c
    ..drawRect(_b(0, junta - .03, w, junta + .03), _p(0xdd000000, .022))
    ..drawRect(_b(0, 0, w, copete), _baja(_b(0, 0, w, copete), const [0xff141418, 0xff202228, 0xff2a2c33]))
    ..drawRect(_b(0, h - .08, w, h), _p(0x99000000, .03));
}

/// El costado: la misma silueta. Visto con el respaldo a la izquierda.
void _dSofaLado(Canvas c, double w, double h) {
  Offset en((double, double) q) => Offset(w - .01 - q.$1, h - (q.$2 - .18));
  final f = Path()..addPolygon([for (final q in perfilSofa) en(q)], true);
  c
    ..save()
    ..clipPath(f)
    ..drawRect(_b(0, 0, w, h), _baja(_b(0, 0, w, h), const [0xff34363e, 0xff202127, 0xff131316]))
    ..drawOval(_b(.05, .06, .20, .60), _p(0x4488909f, .05))
    ..drawOval(_b(.30, .50, .80, .62), _p(0x4488909f, .04))
    ..drawPath(f, _raya(0xcc050506, .035)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .010))
    ..drawLine(en((.56, .55)), en((.60, .22)), _raya(0xff08080a, .008))
    ..restore();
}

/// El frente del brazo, redondeado, con su vivo alrededor.
void _dSofaBrazo(Canvas c, double w, double h) {
  Offset en((double, double) q) => Offset(q.$1 + .03, h - (q.$2 - .22));
  final f = Path()..addPolygon([for (final q in perfilBrazo) en(q), en((.23, .22)), en((.02, .22))], true);
  c
    ..save()
    ..clipPath(f)
    ..drawRect(_b(0, 0, w, h), _baja(_b(0, 0, w, h), const [0xff3a3d46, 0xff24262c, 0xff141417]))
    ..drawOval(_b(.05, .07, .18, .18), _p(0x77a0a8b8, .025))
    ..drawPath(f, _raya(0xff08080a, .022))
    ..drawPath(f, _raya(0x66707886, .008))
    ..restore();
}

void _dCuero(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  // De la parte de afuera (abajo) a la de adentro (arriba): el brillo va por el lomo.
  c
    ..drawRect(z, _baja(z, const [0xff121215, 0xff24262c, 0xff3c404a, 0xff2a2c33, 0xff1c1d22, 0xff101013], const [0, .15, .36, .5, .7, 1]))
    ..drawOval(_b(.05, h * .28, w - .05, h * .40), _p(0x55b8c0d0, .035));
  for (var i = 0; i < 14; i++) {
    final x = _r(0, w), y = _r(0, h);
    c.drawPath(
      Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + _r(-.03, .03), y + .05, x + _r(-.05, .05), y + _r(.06, .14)),
      _raya(0x55000000, .006)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .004),
    );
  }
}

void _dCorneta(Canvas c, double w, double h) {
  final x = w / 2, z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xff1c1c1f))
    ..drawRRect(_red(.02, .02, w - .02, h - .02, .04), _baja(z, const [0xff34343a, 0xff232327, 0xff1a1a1d]))
    ..drawRRect(_red(.09, .06, w - .09, .24, .03), _p(0xff0e0e10))
    ..drawOval(_b(x - .07, .10, x + .07, .20), _p(0xff2c2c32))
    ..drawCircle(Offset(x, .50), .172, _p(0xff0b0b0d))
    ..drawCircle(Offset(x, .50), .150, Paint()..shader = Gradient.radial(Offset(x - .04, .45), .2, const [Color(0xff54555c), Color(0xff26262b), Color(0xff131316)], const [0, .5, 1]))
    ..drawCircle(Offset(x, .50), .052, _p(0xff17171a))
    ..drawCircle(Offset(x - .015, .485), .020, _p(0x66b0b4c0, .010))
    ..drawCircle(Offset(x, .50), .172, _raya(0xff505058, .010));
}

/// La reja del ventilador, con las tres aspas detrás. Alrededor, transparente.
void _dAspas(Canvas c, double w, double h) {
  final o = Offset(w / 2, h / 2), r = w / 2 - .008;
  for (var i = 0; i < 3; i++) {
    final a = i * 2 * pi / 3 + .4;
    c
      ..save()
      ..translate(o.dx, o.dy)
      ..rotate(a)
      ..drawPath(
        Path()
          ..moveTo(.03, -.03)
          ..cubicTo(.10, -.13, .22, -.12, .245, -.02)
          ..cubicTo(.24, .06, .12, .06, .03, .03)
          ..close(),
        Paint()..shader = Gradient.linear(const Offset(.05, -.1), const Offset(.2, .06), const [Color(0xff7c8086), Color(0xff44474c)]),
      )
      ..restore();
  }
  for (var i = 0; i < 44; i++) {
    final a = i * pi / 22;
    c.drawLine(o + Offset(cos(a), sin(a)) * .055, o + Offset(cos(a + .12), sin(a + .12)) * r, _raya(0xccb0b4ba, .0045));
  }
  c
    ..drawCircle(o, r * .62, _raya(0xccb0b4ba, .005))
    ..drawCircle(o, r, _raya(0xff5c5f64, .016))
    ..drawCircle(o, .060, _p(0xff2c2e32))
    ..drawCircle(o - const Offset(.012, .015), .022, _p(0x66d0d4dc, .010));
}

void _dSillaEsp(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _p(0xff1f2c66))
    ..drawRRect(_red(.04, .04, w - .04, h - .04, .06), _baja(z, const [0xff34363e, 0xff232429, 0xff18181c]))
    ..drawOval(_b(.10, .08, w - .10, .20), _p(0x44a0a8b8, .035))
    ..drawRRect(_red(.04, .04, w - .04, h - .04, .06), _raya(0xff101528, .010));
  for (final y in [h * .38, h * .68]) {
    c
      ..drawLine(Offset(.06, y), Offset(w - .06, y), _raya(0xaa000000, .012))
      ..drawLine(Offset(.06, y + .012), Offset(w - .06, y + .012), _raya(0x33a0a8b8, .006));
  }
}

void _dMonitor(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h), p = _b(.012, .012, w - .012, h - .032);
  c
    ..drawRect(z, _p(0xff16161a))
    ..drawRect(p, Paint()..shader = Gradient.linear(p.topLeft, p.bottomRight, const [Color(0xff3c6ca8), Color(0xff78a8d0), Color(0xffd8c8b0)], const [0, .55, 1]))
    ..drawPath(_poli([(.012, h - .10), (.14, h - .17), (.24, h - .11), (.36, h - .18), (w - .012, h - .09), (w - .012, h - .032), (.012, h - .032)]), _p(0xff28445c))
    ..drawRect(_b(p.left, p.bottom - .018, p.right, p.bottom), _p(0xcc14202c))
    ..drawPath(_poli([(.012, .012), (.20, .012), (.06, h - .032), (.012, h - .032)]), _p(0x18ffffff))
    ..drawCircle(Offset(w - .03, h - .015), .004, _p(0xff50d070));
}

void _dLaptop(Canvas c, double w, double h) {
  final p = _b(.010, .010, w - .010, h - .018);
  c
    ..drawRect(_b(0, 0, w, h), _p(0xff18181c))
    ..drawRect(p, _baja(p, const [0xff243064, 0xff1a2248]))
    ..drawRect(_b(p.left, p.top, p.right, p.top + .014), _p(0xff3c4a88));
  for (var i = 0; i < 7; i++) {
    final x = .03 + (i % 3) * .015, y = .045 + i * .020;
    c.drawLine(Offset(x, y), Offset(x + _r(.08, .22), y), _raya(const [0xaa90b0f0, 0xaaa0e0b0, 0xaae0c890][i % 3], .005));
  }
}

void _dTeclado(Canvas c, double w, double h) {
  c
    ..drawRect(_b(0, 0, w, h), _p(0xff34363c))
    ..drawRRect(_red(w * .34, h * .64, w * .66, h * .94, .006), _p(0xff44474e));
  for (var j = 0; j < 5; j++) {
    for (var i = 0; i < 13; i++) {
      c.drawRect(Rect.fromLTWH(.018 + i * .0235, .014 + j * .0235, .020, .019), _p(0xff141519));
    }
  }
}
