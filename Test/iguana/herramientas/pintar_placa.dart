// Pinta los dibujos de La Placa (ver lib/boxeo/placa.dart): el techo, las casas del barrio, los mangos
// y el potrero. Las fotos solo sirven para mirar; todo está hecho a mano.
part of 'pintar_calle.dart';

Future<Image> pintarPlaca() {
  _azar = Random(47);
  final como = <String, void Function(Canvas, double, double)>{
    'pTecho': _pTecho,
    'pTiza': _tiza,
    'pBajo': _pBajo,
    'pLamina': _pLamina,
    'pPlateado': _pPlateado,
    'pTira': _pTira,
    'pMuroBajo': (c, w, h) => _pMuro(c, w, h, false),
    'pMuroAlto': (c, w, h) => _pMuro(c, w, h, true),
    'pVecino': _pVecino,
    'pNegro': _pNegro,
    'pAzotea': _pAzotea,
    'pPretil': _pPretil,
    'pPretilTope': _pPretilTope,
    'pTeja': (c, w, h) => _pTejas(c, _b(0, 0, w, h), 0xff8a4434),
    'pTejaGris': (c, w, h) => _pTejas(c, _b(0, 0, w, h), 0xff9a9ca2),
    'pCasaAzul': _pCasaAzul,
    'pRosada': _pRosada,
    'pVerde': _pVerde,
    'pAzulBlanca': _pAzulBlanca,
    'pBloqueBeige': _pBloqueBeige,
    'pApartamentos': _pApartamentos,
    'pCobertizo': _pCobertizo,
    'pPuebloA': (c, w, h) => _pPueblo(c, w, h, 5),
    'pPuebloB': (c, w, h) => _pPueblo(c, w, h, 23),
    'pLejos': _pLejos,
    'pPinos': _pPinos,
    'pMango': _pMango,
    'pMangoMata': _pMangoMata,
    'pMangoFondo': _pMangoFondo,
    'pRetono': (c, w, h) => _pHojas(c, Offset(w / 2, h * .55), w * .9, h * .88, 150, .42, 0xff6c9a2c, claro: true),
    'pArbol': _pArbol,
    'pBloques': _pBloques,
    'pPotrero': _pPotrero,
    'pTierra': _pTierra,
    'pMata': (c, w, h) => _follaje(c, Offset(w / 2, h * .55), w * .92, h * .86, 0xff5c7030, 900, .09),
    'pArbolito': _pArbolito,
    'pTorre': _vTorre,
    'pPoste': _vPosteDoble,
    'pCielo': _pCielo,
    'pChimenea': _pChimenea,
    'pChimeneaTope': (c, w, h) {
      c.drawRect(_b(0, 0, w, h), _p(0xff2a2624));
      _manchas(c, _b(0, 0, w, h), 14, 0xff7a736a, .2, alfa: .4);
    },
    'pBloque': _pBloque,
    'pBloqueTope': (c, w, h) => _concretoGris(c, w, h),
    'pTubo': _pTubo,
    'pAire': _pAire,
    'pMarco': _pMarco,
    'pSaco': _pSaco,
    'pReja': _pReja,
    'pCabillas': _pCabillas,
    'pBolsa': _pBolsa,
    'pListones': _pListones,
    'pAzoteaCosas': _pAzoteaCosas,
    'pPerro': _pPerro,
    'pCarro': _pCarro,
  };
  return _pintar(planoPlaca, planoPlaca.zonas.values, como);
}

// --- El techo ----------------------------------------------------------------------------------------------

/// El manto asfáltico: casi negro, con sus solapas, el polvo que arrastra el agua y los remiendos.
void _pManto(Canvas c, Rect z, int color, double paso, {bool cruzado = false}) {
  c.drawRect(z, _p(color));
  _manchas(c, z, (z.width * z.height * 1.1).round(), 0xff17110f, .9, alfa: .30);
  _manchas(c, z, (z.width * z.height * .7).round(), 0xff8a7a70, .8, alfa: .14);
  // Barridos de polvo claro, todos hacia el mismo lado.
  for (var i = 0; i < z.width * z.height * 2.2; i++) {
    final o = Offset(_r(z.left, z.right), _r(z.top, z.bottom)), l = _r(.2, 1.1);
    c.drawLine(o, o + Offset(l, _r(-.05, .09)), _raya((_r(.05, .20) * 255).round() << 24 | 0xb8aca2, _r(.008, .03))..maskFilter = const MaskFilter.blur(BlurStyle.normal, .012));
  }
  for (var y = z.top + paso * .6; y < z.bottom; y += paso) {
    final r = Path()..moveTo(z.left, y);
    for (var x = z.left; x <= z.right; x += .3) {
      r.lineTo(x, y + _r(-.012, .012));
    }
    c
      ..drawPath(r, _raya(0x5514100f, .075))
      ..drawPath(r.shift(const Offset(0, -.03)), _raya(0x66a0948c, .014));
  }
  if (cruzado) {
    for (var x = z.left + paso * .7; x < z.right; x += paso) {
      c
        ..drawLine(Offset(x, z.top), Offset(x + .06, z.bottom), _raya(0x5514100f, .05))
        ..drawLine(Offset(x - .025, z.top), Offset(x + .035, z.bottom), _raya(0x4fa0948c, .012));
    }
  }
  for (var i = 0; i < z.width * z.height * 420; i++) {
    c.drawCircle(Offset(_r(z.left, z.right), _r(z.top, z.bottom)), _r(.004, .011), _p(const [0x30ffffff, 0x50000000, 0x28c8b4a4][_azar.nextInt(3)]));
  }
}

void _pTecho(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _pManto(c, z, 0xff4a413e, 1.05);
  // El remiendo grande junto al tubo, con su borde de cemento.
  for (final (x, y, a, l) in const [(.5, 3.2, 1.7, 1.5), (5.4, 6.4, 2.0, 1.2), (6.2, 1.0, 1.4, 1.5)]) {
    final q = _b(x, y, x + a, y + l);
    c
      ..drawRect(q.inflate(.05), _p(0x907c746e, .03))
      ..drawRect(q, _p(0xff40332f));
    _manchas(c, q, 6, 0xff6a5a50, .5, alfa: .4);
  }
  // Goterones secos y piedritas claras.
  for (var i = 0; i < 80; i++) {
    c.drawCircle(Offset(_r(0, w), _r(0, h)), _r(.008, .03), _p(0x88d8ccb8));
  }
  for (final (x, y, a, l) in const [(2.6, 1.1, .5, 2.2), (6.6, 5.1, 2.4, 2.0), (1.0, 7.4, -.4, 2.4)]) {
    _grieta(c, Offset(x, y), a, l, .012, 0x99908278, ramas: 1);
  }
  // Lo negro de las orillas, donde se empoza.
  for (final q in [_b(0, 0, w, .5), _b(0, h - .4, w, h)]) {
    c.drawRect(q, _p(0x66100c0b, .16));
  }
}

/// El techo hundido: lo mismo, en cuadros, con la sombra de la tira gris y lo verdoso del fondo.
void _pBajo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _pManto(c, z, 0xff4c4643, 1.15, cruzado: true);
  for (var i = 0; i < 60; i++) {
    c.drawCircle(Offset(_r(0, w), _r(0, h)), _r(.015, .04), _p(0x99c8a468));
  }
  // La sombra cruza en diagonal, como en la foto.
  c.drawPath(_poli([(0, 0), (w, 0), (w, h * .13), (w * .52, h * .30), (w * .36, h * .62), (0, h * .74)]), _p(0xb80b0a0c, .06));
  c.drawRect(_b(0, 0, w, .7), _p(0x80060606, .2));
}

/// Lámina azul plateada: las ondas van de lado a lado, y brilla más hacia el sol.
void _pLamina(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff8fa3cc, 0xff8296c4, 0xff748ab8]));
  // Vista de lejos a cerca: las ondas son parejas, el brillo no.
  // Anchas y suaves: finas y duras, de lejos hacen aguas.
  const onda = .20;
  for (var y = 0.0; y < h; y += onda) {
    final k = .5 + .5 * sin(y * 5.3) * sin(y * 1.7 + 1), q = _b(0, y, w, y + onda), lejos = (1 - y / (h * .75)).clamp(0.0, 1.0);
    final claro = Color.lerp(const Color(0xffa8b8dc), const Color(0xffeaf0fc), k * .8)!, hondo = Color(_tono(0xff6a7cac, .86 + .18 * k)), medio = Color.lerp(claro, hondo, .5)!;
    final a = Color.lerp(claro, medio, lejos * .75)!.toARGB32(), b = Color.lerp(hondo, medio, lejos * .75)!.toARGB32();
    c.drawRect(q, _baja(q, [b, a, a, b], const [0, .40, .60, 1]));
  }
  // El reflejo del sol, a la izquierda.
  c.drawRect(z, Paint()..shader = Gradient.radial(Offset(w * .12, h * .62), w * .62, const [Color(0xb0fffaf4), Color(0x50f4ecff), Color(0x00ffffff)], const [0, .4, 1]));
  // Los empates de las láminas y sus tornillos.
  for (final (x0, x1) in [(w * .30, w * .36), (w * .70, w * .66)]) {
    c
      ..drawLine(Offset(x0, 0), Offset(x1, h), _raya(0x77303c60, .03))
      ..drawLine(Offset(x0 + .03, 0), Offset(x1 + .03, h), _raya(0x66f4f8ff, .015));
    for (var y = .3; y < h; y += .75) {
      c.drawCircle(Offset(x0 + (x1 - x0) * y / h, y), .035, _p(0xff2a3044));
    }
  }
  for (var i = 0; i < 26; i++) {
    c.drawCircle(Offset(_r(0, w), _r(0, h)), .024, _p(0xff343a50));
  }
  c
    ..drawOval(Rect.fromCenter(center: Offset(w * .55, h * .82), width: .24, height: .07), _p(0xff6a3a2a))
    ..drawOval(Rect.fromCenter(center: Offset(w * .16, h * .08), width: .3, height: .08), _p(0xff4a3a34));
  _manchas(c, z, 16, 0xff5a6488, 1.1, alfa: .16);
}

void _pPlateado(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xffa4aebc, 0xff98a2b0, 0xff868e9a]));
  _manchas(c, z, 40, 0xffc8d2de, .7, alfa: .25);
  _manchas(c, z, 30, 0xff646c78, .8, alfa: .22);
  for (var y = .8; y < h; y += 1.05) {
    c
      ..drawLine(Offset(0, y), Offset(w, y + .12), _raya(0x66606874, .05))
      ..drawLine(Offset(0, y - .03), Offset(w, y + .09), _raya(0x88dce4ee, .02));
  }
  c.drawLine(Offset(w * .45, 0), Offset(w * .5, h), _raya(0x55606874, .04));
  // Lo negro del agua que baja, en la parte de abajo.
  for (var i = 0; i < 160; i++) {
    final x = _r(w * .15, w), y = h - _r(0, 1) * _r(0, 2.3);
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: _r(.03, .3), height: _r(.05, .4)), _p(0x44141618, .04));
  }
}

/// La placa de cemento gris, rugosa, con la manguera negra encima.
void _pTira(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff7c7c74));
  _manchas(c, z, 40, 0xff50504a, .6, alfa: .26);
  _manchas(c, z, 34, 0xffa8a89c, .5, alfa: .24);
  for (var i = 0; i < 1500; i++) {
    final o = Offset(_r(0, w), _r(0, h));
    c.drawLine(o, o + Offset(_r(-.06, .12), _r(-.03, .03)), _raya(const [0x30202020, 0x30d8d8cc][_azar.nextInt(2)], .010));
  }
  c.drawPath(
    Path()
      ..moveTo(.1, h * .28)
      ..cubicTo(1.0, h * .20, 1.6, h * .42, 2.4, h * .34)
      ..cubicTo(3.1, h * .26, 3.1, h * .10, 2.7, .02),
    _raya(0xff1c1c1c, .045),
  );
  c
    ..drawRect(_b(0, h - .12, w, h), _p(0x66201e1c, .05))
    ..drawRect(_b(w - .5, 0, w, h), _p(0x55201e1c, .12));
}

/// El friso viejo del muro: crema, con lo negro que baja del borde y lo que se fue cayendo.
void _pMuro(Canvas c, double w, double h, bool alto) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xffb8a988, 0xffcbbb98, 0xffbfae8a, 0xffa3937a]));
  _manchas(c, z, 50, 0xff8a7a5c, .45, alfa: .34);
  _manchas(c, z, 44, 0xffe8dcbc, .40, alfa: .36);
  _manchas(c, z, 20, 0xff9c9c90, .5, alfa: .34);
  // La cuchara dejó rayas de lado a lado.
  for (var i = 0; i < 420; i++) {
    final o = Offset(_r(0, w), _r(0, h));
    c.drawLine(o, o + Offset(_r(.05, .4), _r(-.02, .02)), _raya(const [0x20604c30, 0x28fff4d8][_azar.nextInt(2)], _r(.006, .02)));
  }
  _grano(c, z, (w * h * 700).round(), .010, .22);
  // Donde se cayó el friso se ve más oscuro, con el borde levantado.
  for (var i = 0; i < 26; i++) {
    final o = Offset(_r(.2, w - .2), _r(.15, h - .1)), n = 11 + _azar.nextInt(5), t = _r(.03, .13);
    final r = Path()..addPolygon([for (var k = 0; k < n; k++) o + Offset(cos(k / n * 2 * pi) * t * _r(.6, 1.5), sin(k / n * 2 * pi) * t * _r(.4, 1))], true);
    c
      ..drawPath(r.shift(const Offset(.008, .010)), _p(0x55f8ecd0, .008))
      ..drawPath(r, _p(const [0x66857658, 0x778c8674, 0x66a08c68][_azar.nextInt(3)], .014));
  }
  _chorreras(c, 0, w, 0, alto ? .55 : .7, (w * 14).round(), 0x2c2a22);
  for (var x = 0.0; x < w; x += _r(.05, .16)) {
    c.drawOval(Rect.fromCenter(center: Offset(x, _r(0, .05)), width: _r(.1, .3), height: _r(.04, .16)), _p(0x8a2c2a24, .02));
  }
  if (alto) {
    // El remate de la punta, rajado, y el zócalo de cemento.
    _grieta(c, Offset(w - .28, .1), 1.6, .9, .016, 0xcc4a4234, ramas: 1);
    c
      ..drawRect(_b(w - .12, 0, w, h), _p(0x44fff4dc))
      ..drawRect(_b(3.6, h - .20, w, h), _p(0xcc77736c, .03));
  }
  c.drawRect(_b(0, h - .16, w, h), _baja(_b(0, h - .16, w, h), const [0x00241e1c, 0xb0241e1c]));
}

/// La pared mohosa de la casa vecina, con el aire de ventana en su jaula y el hueco tapado.
void _pVecino(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff6c6a62));
  _manchas(c, z, 70, 0xff16140f, .5, alfa: .55);
  _manchas(c, z, 34, 0xffb4ac98, .35, alfa: .5);
  _chorreras(c, 0, w, .2, 1.4, 150, 0x0c0b09);
  for (var i = 0; i < 260; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), _r(.1, h)), width: _r(.03, .28), height: _r(.03, .16)), _p(0x44100f0c, .02));
  }
  // Donde se peló, cerca del fondo.
  for (var i = 0; i < 20; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(w * .17 + _r(-.4, .4), h * .74 + _r(-.10, .10)), width: _r(.1, .4), height: _r(.04, .12)), _p(0x88a89a78, .02));
  }
  // El borde del techo y los tubos que corren por debajo.
  c
    ..drawRect(_b(0, 0, w, .14), _p(0xff57534c))
    ..drawRect(_b(0, .13, w, .20), _p(0xff5a2c20))
    ..drawLine(const Offset(0, .27), Offset(w, .30), _raya(0xffb8b4a8, .035))
    ..drawLine(const Offset(0, .33), Offset(w, .37), _raya(0xff7c786c, .03));
  // La sombra honda del rincón.
  c.drawPath(_poli([(0, 0), (w * .28, 0), (w * .56, h), (0, h)]), _p(0xa0060607, .10));
  final a = _b(1.75, .42, 2.47, .98);
  c
    ..drawRect(a.shift(const Offset(.22, .20)), _p(0x90060606, .05))
    ..drawRect(a, _p(0xffe4e2da))
    ..drawRect(_b(a.left + .08, a.top + .07, a.right - .20, a.bottom - .08), _p(0xff8e8e88));
  for (var y = a.top + .09; y < a.bottom - .08; y += .035) {
    c.drawLine(Offset(a.left + .08, y), Offset(a.right - .20, y), _raya(0xff55554f, .010));
  }
  c.drawRect(a.inflate(.07), _raya(0xff7a4630, .022));
  for (var i = 1; i < 5; i++) {
    c.drawLine(Offset(a.left - .07 + i * .17, a.top - .07), Offset(a.left - .07 + i * .17, a.bottom + .07), _raya(0xaa7a4630, .012));
  }
  c
    ..drawLine(Offset(a.left - .07, a.bottom + .07), Offset(a.right + .30, a.bottom + .02), _raya(0xff5c3424, .04))
    ..drawRect(_b(3.10, .40, 3.72, .74), _p(0xffa8947a))
    ..drawRect(_b(3.10, .40, 3.72, .74), _raya(0xff6a5844, .02))
    // La manguera blanca que baja del aparato de arriba.
    ..drawPath(
      Path()
        ..moveTo(4.25, 0)
        ..cubicTo(4.30, .3, 4.20, .4, 4.05, .52),
      _raya(0xffe8e6de, .06),
    )
    ..drawCircle(const Offset(4.05, .55), .05, _p(0xffd4d0c4));
}

/// La pared negra que queda bajo la tira gris.
void _pNegro(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff3a3936, 0xff201f1f, 0xff141416]));
  _manchas(c, z, 30, 0xff000000, .6, alfa: .4);
  _manchas(c, z, 16, 0xff77756c, .3, alfa: .25);
  for (var x = .1; x < w; x += .16) {
    c.drawLine(Offset(x, .35), Offset(x, h * .72), _raya(0x66000000, .05));
  }
  for (var i = 0; i < 40; i++) {
    final x = _r(0, w), y = _r(h * .35, h * .7);
    c.drawLine(Offset(x, y), Offset(x + _r(-.02, .02), y + _r(.05, .3)), _raya(const [0x99c8c8c8, 0x889090a0, 0x88a06068][_azar.nextInt(3)], .016));
  }
}

void _pAzotea(Canvas c, double w, double h) {
  _pManto(c, _b(0, 0, w, h), 0xff6a6663, 1.0, cruzado: true);
  c.drawRect(_b(0, h - .16, w, h), _p(0xff3a3532));
}

void _pPretil(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff8a7c58, 0xff3c342c, 0xff17130f]));
  for (var i = 0; i < 260; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(0, w), _r(.02, h)), width: _r(.05, .4), height: _r(.02, .10)), _p(const [0x66100d0b, 0x55786a4c, 0x44302a24][_azar.nextInt(3)], .012));
  }
  // El tubito blanco que sale doblado, a la derecha, con su cable.
  c
    ..drawPath(
      Path()
        ..moveTo(w * .80, h)
        ..cubicTo(w * .80, h * .3, w * .81, .05, w * .85, .06),
      _raya(0xffd8dae0, .055),
    )
    ..drawPath(
      Path()
        ..moveTo(w * .85, .06)
        ..cubicTo(w * .90, .10, w * .92, h * .8, w, h * .55),
      _raya(0xff141414, .022),
    );
}

void _pPretilTope(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff9a8a62));
  _manchas(c, z, 60, 0xff4c4232, .22, alfa: .5);
  _manchas(c, z, 40, 0xffc8b888, .2, alfa: .45);
  _grano(c, z, 1600, .010, .3);
}

// --- Las casas ---------------------------------------------------------------------------------------------

/// Tejas vistas desde arriba: canales que bajan y las filas que se montan unas sobre otras.
void _pTejas(Canvas c, Rect z, int color, {double canal = .20, double fila = .34}) {
  c
    ..save()
    ..clipRect(z)
    ..drawRect(z, _p(color));
  for (var y = z.top; y < z.bottom; y += fila) {
    for (var x = z.left; x < z.right; x += canal) {
      final q = _b(x, y, x + canal, y + fila), k = _r(.80, 1.16);
      c
        ..drawRect(q, _cruza(q, [_tono(color, .55 * k), _tono(color, 1.22 * k), _tono(color, .95 * k), _tono(color, .50 * k)], const [0, .38, .66, 1]))
        ..drawRect(_b(x, y + fila * .86, x + canal, y + fila), _p(_tono(color, .42 * k) & 0xa0ffffff));
    }
  }
  _manchas(c, z, (z.width * z.height).round() + 6, 0xff241a18, .6, alfa: .30);
  _manchas(c, z, (z.width * z.height * .5).round() + 4, 0xffe0c0a8, .5, alfa: .12);
  c.restore();
}

/// Un techo que se ve inclinado en el dibujo: [a] y [b] son la cumbrera, y [d] y [e], el alero.
void _pTechoDe(Canvas c, (double, double) a, (double, double) b, (double, double) e, (double, double) d, int color, {double n = 26, bool teja = true}) {
  final r = _poli([a, b, e, d]);
  c.drawPath(r, _baja(r.getBounds(), [_tono(color, 1.12), _tono(color, .82)]));
  for (var i = 0; i <= n; i++) {
    final f = i / n;
    c.drawLine(Offset(a.$1 + (b.$1 - a.$1) * f, a.$2 + (b.$2 - a.$2) * f), Offset(d.$1 + (e.$1 - d.$1) * f, d.$2 + (e.$2 - d.$2) * f), _raya(_tono(color, .55) & 0x99ffffff, .03));
  }
  if (teja) {
    for (var k = 1; k < 7; k++) {
      final f = k / 7;
      c.drawLine(Offset(a.$1 + (d.$1 - a.$1) * f, a.$2 + (d.$2 - a.$2) * f), Offset(b.$1 + (e.$1 - b.$1) * f, b.$2 + (e.$2 - b.$2) * f), _raya(_tono(color, .5) & 0x88ffffff, .025));
    }
  }
  c.save();
  c.clipPath(r);
  _manchas(c, r.getBounds(), 26, 0xff1c1412, .5, alfa: .34);
  c.restore();
  c.drawLine(Offset(d.$1, d.$2), Offset(e.$1, e.$2), _raya(_tono(color, .4), .07));
}

/// La casa del techo pardo: el garaje con el carro, el porche y el muro de ladrillitos rosados.
void _pRosada(Canvas c, double w, double h) {
  // La casa vinotinto de atrás, a la derecha.
  c.drawRect(_b(7.6, 1.1, 9.3, 3.5), _p(0xff8c3a44));
  _pTechoDe(c, const (5.9, .35), const (8.3, .25), const (9.4, 1.25), const (6.2, 1.2), 0xff7c3630);
  c
    ..drawRect(_b(8.0, 1.7, 8.4, 2.3), _p(0xff2c1a1e))
    ..drawRect(_b(.5, 1.7, 5.9, h), _p(0xff24221f));
  // Adentro del garaje.
  c
    ..drawRect(_b(.7, 2.1, 3.2, h), _baja(_b(.7, 2.1, 3.2, h), const [0xff141312, 0xff3c3833]))
    ..drawRRect(RRect.fromRectAndRadius(_b(1.3, 2.95, 2.9, 3.6), const Radius.circular(.22)), _p(0xffb8bcc0))
    ..drawPath(_poli(const [(1.55, 2.98), (1.85, 2.62), (2.5, 2.62), (2.75, 2.98)]), _p(0xff5a646c))
    ..drawRect(_b(1.4, 3.18, 1.68, 3.30), _p(0xfff4f4ea))
    ..drawRect(_b(2.5, 3.18, 2.8, 3.30), _p(0xfff4f4ea))
    ..drawRect(_b(3.4, 2.1, 5.9, h), _p(0xff6e6a62))
    ..drawRect(_b(4.0, 2.4, 4.6, 3.2), _p(0xff1a1a1c));
  _barrotes(c, _b(.6, 2.1, 5.9, h - .5), .16, 0xff34363a, .022, travesanos: 1);
  for (final x in const [.6, 3.3, 5.8]) {
    c.drawLine(Offset(x, 2.0), Offset(x, h), _raya(0xff141414, .12));
  }
  // La lámina vieja, parda de óxido, con el parche blanco.
  _pTechoDe(c, const (.3, .95), const (5.4, .55), const (6.6, 1.75), const (.1, 2.05), 0xff6c5a50, n: 34, teja: false);
  c
    ..drawPath(_poli(const [(1.8, .92), (2.3, .88), (3.2, 1.75), (2.9, 1.80)]), _p(0xccdcd8d0, .03))
    ..drawPath(_poli(const [(.1, 1.75), (3.0, 1.88), (3.0, 2.06), (.1, 2.12)]), _p(0xffd4d2ca));
  _ladrillosRosa(c, _b(5.9, 1.95, 8.3, h - .3));
  _cana(c, _b(5.8, 1.80, 8.4, 1.98), .16, const [0xffa04a30, 0xffe08a5c, 0xff8a3c28]);
  c.drawRect(_b(5.9, h - .5, 8.3, h - .3), _p(0x55241a18, .05));
}

/// La casa verde agua del portón, con el aguilón amarillo.
void _pVerde(Canvas c, double w, double h) {
  c.drawPath(_poli(const [(.8, 1.6), (2.4, .7), (4.4, 1.5), (4.4, 2.2), (.8, 2.2)]), _p(0xffd2b254));
  _pTechoDe(c, const (2.4, .65), const (6.6, .60), const (7.3, 1.55), const (3.6, 1.55), 0xff7a3a30);
  // El corredor de tubos verdes.
  c.drawRect(_b(.1, 1.9, 3.9, h), _p(0xff34403a));
  for (var x = .1; x < 4; x += .75) {
    c.drawLine(Offset(x, 1.75), Offset(x, h), _raya(0xff3cae7c, .10));
  }
  for (final y in const [1.75, 2.45]) {
    c.drawLine(Offset(.05, y), Offset(3.9, y), _raya(0xff44c08a, .09));
  }
  c
    ..drawRect(_b(3.9, 1.7, w, h), _p(0xff7cb4a0))
    ..drawRect(_b(3.7, 1.55, w, 1.78), _p(0xff8a8478))
    ..drawRect(_b(4.2, 2.1, 6.9, h), _p(0xff3a6458));
  _barrotes(c, _b(4.2, 2.1, 6.9, h), .20, 0xffbfe4d6, .07, travesanos: 2);
  _manchas(c, _b(3.9, 1.7, w, h), 10, 0xff20403a, .5);
}

void _pAzulBlanca(Canvas c, double w, double h) {
  c
    ..drawRect(_b(.5, 1.0, 3.0, h), _p(0xffb09468))
    ..drawRect(_b(3.0, 1.0, 5.2, h), _p(0xff3a7ab8))
    ..drawRect(_b(3.4, 1.4, 4.0, 2.6), _p(0xffdfe6ea))
    ..drawRect(_b(4.3, 1.4, 4.9, 2.0), _p(0xff1c2c40))
    ..drawRect(_b(1.0, 1.4, 1.7, 2.0), _p(0xff2c241c))
    ..drawPath(_poli(const [(.2, .55), (4.8, .45), (5.5, 1.0), (.3, 1.12)]), _p(0xfff0f0ec))
    ..drawLine(const Offset(.3, 1.12), const Offset(5.5, 1.02), _raya(0xffa8a8a4, .06))
    ..drawRect(_b(.4, 2.6, 5.2, h), _p(0xff8a7a6c));
  _manchas(c, _b(.5, 1.1, 5.2, h), 12, 0xff2c2420, .5, alfa: .25);
}

/// El edificio ciego, de friso amarillento.
void _pBloqueBeige(Canvas c, double w, double h) {
  c
    ..drawRect(_b(0, .1, 1.1, h), _baja(_b(0, .1, 1.1, h), const [0xffd8c69a, 0xffbca880]))
    ..drawRect(_b(1.1, .1, w, h), _baja(_b(1.1, .1, w, h), const [0xffc6b488, 0xffa8956c]))
    ..drawRect(_b(0, 0, w, .12), _p(0xff8e8468))
    ..drawRect(_b(.35, .8, .75, 1.3), _p(0xff4c4434));
  _manchas(c, _b(0, .1, w, h), 24, 0xff6a5a3c, .5, alfa: .22);
  for (var y = .4; y < h; y += .4) {
    c.drawLine(Offset(1.1, y), Offset(w, y), _raya(0x22403420, .02));
  }
}

void _pApartamentos(Canvas c, double w, double h) {
  c
    ..drawRect(_b(0, .5, 3.4, h), _p(0xffd08c5c))
    ..drawRect(_b(3.4, .55, w, h), _p(0xffa4c4c8))
    ..drawRect(_b(0, .32, 3.6, .52), _p(0xff8c7a6c))
    ..drawRect(_b(3.3, .38, w, .58), _p(0xffd8dcdc));
  for (var i = 0; i < 6; i++) {
    final x = .4 + i * 1.1;
    c
      ..drawRect(_b(x, .95, x + .6, 1.5), _p(0xff2c3238))
      ..drawRect(_b(x, .95, x + .6, 1.5), _raya(0xffece8e0, .05));
  }
  _pTechoDe(c, const (.2, 1.75), const (6.6, 1.7), const (7, 2.35), const (0, 2.4), 0xff8a4638);
  c.drawRect(_b(0, 2.4, w, h), _p(0xffcfc8bc));
}

/// Los techos que asoman detrás de la lámina: el cuarto de cemento y dos aguas de teja.
void _pCobertizo(Canvas c, double w, double h) {
  c
    ..drawRect(_b(0, .35, 2.2, h), _baja(_b(0, .35, 2.2, h), const [0xff6c6c64, 0xff50524e]))
    ..drawRect(_b(0, .25, 2.3, .40), _p(0xff403e3a))
    ..drawRect(_b(.0, 1.7, 2.0, h), _p(0xff8496a8));
  _manchas(c, _b(0, .4, 2.2, h), 12, 0xff1c1c1a, .5, alfa: .35);
  _pTechoDe(c, const (2.0, .75), const (4.6, .70), const (5.0, 1.45), const (1.9, 1.5), 0xff6a3228);
  _pTechoDe(c, const (2.2, 1.35), const (5.7, 1.30), const (6.4, 2.6), const (2.3, 2.5), 0xff8a4030, n: 30);
  c
    ..drawRect(_b(2.3, 2.5, 6.4, h), _p(0xff5a5048))
    ..drawRect(_b(5.6, 1.0, 5.85, 1.5), _p(0xff7a4a38));
}

/// La casita azul celeste de techo de teja, vista por la punta.
void _pCasaAzul(Canvas c, double w, double h) {
  c
    ..drawPath(_poli([(2.2, 1.15), (4.0, .45), (w, 1.1), (w, h), (2.2, h)]), _p(0xff3c9ccc))
    ..drawRect(_b(4.2, 1.1, w, h), _p(0xff54b8b4));
  _pTechoDe(c, const (1.2, .35), const (4.0, .25), const (2.9, 1.25), const (0, 1.45), 0xff8c4c3a, n: 22);
  for (var x = 2.3; x < 4.1; x += .3) {
    c.drawRect(_b(x, 1.0 - (x - 2.3) * .32, x + .12, 1.12 - (x - 2.3) * .32), _p(0xffd8ecf4));
  }
  c
    ..drawLine(const Offset(2.4, 1.18), const Offset(4.0, .40), _raya(0xff6a3428, .09))
    ..drawLine(const Offset(4.0, .40), Offset(w, 1.05), _raya(0xff7a4434, .09))
    ..drawRect(_b(3.3, 1.35, 3.8, 1.9), _p(0xff1c3444));
  _manchas(c, _b(2.2, 1.1, w, h), 10, 0xff10405a, .4, alfa: .25);
}

/// El barrio a lo lejos: filas de casas pequeñas, techos de teja y de zinc, tanques, matas y postes.
void _pPueblo(Canvas c, double w, double h, int semilla) {
  final antes = _azar;
  _azar = Random(semilla);
  const paredes = [0xffd8cfc0, 0xffe6e2da, 0xffb8a88c, 0xff9c948a, 0xffb4907c, 0xffa4bcb8, 0xffcdb88c, 0xffa8a49c, 0xffc8c0b2];
  const techos = [0xff7c3c32, 0xff8c4638, 0xff6c342c, 0xff94523e, 0xff7a4436, 0xff9a9a9a, 0xff7a726c, 0xff5c4c44, 0xffc8c8c4];
  for (var f = 0; f < 4; f++) {
    final base = 1.05 + f * 1.02, t = .80 + .24 * f, luz = .82 + .06 * f;
    // Las matas que se asoman entre las casas.
    for (var i = 0; i < 11 - f; i++) {
      _follaje(c, Offset(_r(0, w), base - t * .72), _r(1.0, 2.3) * t, _r(.7, 1.25) * t, _tono(const [0xff48602e, 0xff56702f, 0xff3c5028][_azar.nextInt(3)], luz), 170, .11);
    }
    for (var x = -_r(0, 1.4); x < w;) {
      final a = _r(1.7, 4.4) * t, alto = _r(.45, .85) * t, y = base + _r(-.10, .12), p = _tono(paredes[_azar.nextInt(paredes.length)], luz * _r(.82, 1.05)), k = _tono(techos[_azar.nextInt(techos.length)], luz * _r(.85, 1.15));
      final z = _b(x, y - alto, x + a, y + .9);
      c.drawRect(z, _baja(z, [p, _tono(p, .72)]));
      for (var q = x + .15 * t; q < x + a - .3 * t; q += _r(.45, .8) * t) {
        final v = _b(q, y - alto * .62, q + .24 * t, y - alto * .62 + (_azar.nextDouble() < .3 ? .55 : .26) * t);
        c.drawRect(v, _p(const [0xff26262a, 0xff3a3430, 0xff44525c][_azar.nextInt(3)]));
      }
      if (_azar.nextDouble() < .84) {
        final s = _r(-.45, .45) * t, r = _r(.36, .72) * t;
        _pTechoDe(c, (x + .3 * t + s, y - alto - r), (x + a - .3 * t + s, y - alto - r * _r(.85, 1)), (x + a + .12, y - alto + .05), (x - .12, y - alto + .05), k, n: 11, teja: k & 0xff < 0x60);
      } else {
        c.drawRect(_b(x - .05, y - alto - .06, x + a + .05, y - alto + .03), _p(_tono(p, .62)));
        if (_azar.nextBool()) {
          final o = x + a * _r(.3, .7), q = _b(o, y - alto - .36 * t, o + .3 * t, y - alto);
          c.drawRect(q, _cruza(q, const [0xff1c5088, 0xff3c90d0, 0xff1c4c80]));
        }
      }
      x += a + _r(-.1, .5) * t;
    }
    if (f < 4) {
      for (var i = 0; i < 4; i++) {
        final x = _r(0, w);
        c.drawLine(Offset(x, base - 1.5 * t), Offset(x, base), _raya(0xffa8a8a0, .045));
      }
    }
  }
  // El aire que hay en el medio: lo de más atrás, más pálido.
  c.drawRect(
    _b(0, 0, w, h),
    _baja(_b(0, 0, w, h), const [0x50c4ccd0, 0x1cc4ccd0, 0x00c4ccd0])..blendMode = BlendMode.srcATop,
  );
  _azar = antes;
}

/// La casa sin frisar de detrás del muro: la placa gris y los bloques naranja entre las columnas.
void _pBloques(Canvas c, double w, double h) {
  final losa = _b(0, .06, w, .36);
  c.drawPath(_poli([(.0, .36), (.55, .06), (w - 2.6, .09), (w, .36)]), _baja(losa, const [0xff77756e, 0xff8c897f, 0xff9a968a]));
  c
    ..save()
    ..clipPath(_poli([(.0, .36), (.55, .06), (w - 2.6, .09), (w, .36)]));
  _manchas(c, losa, 60, 0xff3c3a35, .5, alfa: .35);
  _manchas(c, losa, 40, 0xffc4beb0, .4, alfa: .3);
  c.restore();
  final canto = _b(0, .34, w, .60);
  c.drawRect(canto, _baja(canto, const [0xffa8a498, 0xff7e7a70]));
  _chorreras(c, 0, w, .34, .26, 120, 0x2a2822);
  final f = _b(.0, .60, w, h);
  _ladrillos(c, Path()..addRect(f), 0xffe07a40, 0xffb8683c, w: .40, h: .20);
  _sombra(c, _b(0, .60, w, .78), .35);
  for (final x in const [.0, 2.9, 6.0, 9.2, 12.3]) {
    c.drawRect(_b(x, .58, x + .28, h), _baja(_b(x, .58, x + .28, h), const [0xff9a968c, 0xffb4b0a4]));
  }
  // La antena y el domo.
  c
    ..drawOval(_b(3.1, .02, 3.8, .20), _p(0xff5a5450))
    ..drawLine(const Offset(4.4, .18), const Offset(4.4, .04), _raya(0xff8c8c88, .04));
}

// --- Lo verde ----------------------------------------------------------------------------------------------

/// Hojas de mango: racimos de hojas largas que cuelgan alrededor de la punta de cada ramita.
void _pHojas(Canvas c, Offset o, double w, double h, int n, double hoja, int color, {bool claro = false, double sombra = 1}) {
  final l = <(double, double, double)>[];
  for (var i = 0; i < n * 2; i++) {
    final a = _r(0, 2 * pi), k = sqrt(_azar.nextDouble()) * (.84 + .16 * sin(a * 5 + o.dx)), q = o + Offset(cos(a) * w / 2 * k, sin(a) * h / 2 * k);
    l.add((q.dx, q.dy, _azar.nextDouble()));
  }
  // De abajo hacia arriba, revueltos: los de encima reciben el sol.
  l.sort((a, b) => (b.$2 + b.$3 * h * .5).compareTo(a.$2 + a.$3 * h * .5));
  for (final (i, (x, y, _)) in l.indexed) {
    final alto = 1 - (y - (o.dy - h / 2)) / h, luz = (.24 + .50 * alto + .46 * i / l.length * (.35 + alto * .65) + _r(-.16, .16)) * sombra, m = 9 + _azar.nextInt(5), t = hoja * _r(.55, .95), lado = _r(-.35, .35);
    for (var k = 0; k < m; k++) {
      // Salen hacia los lados y se doblan por su peso: las del medio cuelgan.
      final a = lado + pi / 2 + (k / (m - 1) - .5) * _r(2.1, 3.2), g = t * _r(.6, 1.1), f = luz * _r(.66, 1.3), cae = cos(a).abs() * g * .42;
      final punta = Offset(x + cos(a) * g, y + sin(a) * g + cae), medio = Offset(x + cos(a) * g * .55, y + sin(a) * g * .5), n = Offset(-sin(a), cos(a)) * g * .115;
      final r = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(medio.dx + n.dx, medio.dy + n.dy, punta.dx, punta.dy)
        ..quadraticBezierTo(medio.dx - n.dx, medio.dy - n.dy, x, y);
      final brillo = _azar.nextDouble() < .14 && alto > .3;
      c.drawPath(r, _p(brillo ? Color.lerp(Color(_tono(color, f.clamp(.2, 1.5))), const Color(0xffdfe8d4), .42)!.toARGB32() : _tono(color, f.clamp(.14, 1.55))));
    }
    // Los retoños: amarillentos.
    if (claro ? _azar.nextDouble() < .16 : (alto > .55 && _azar.nextDouble() < .035)) {
      for (var k = 0; k < 6; k++) {
        final a = .4 + k * .46;
        c.drawLine(Offset(x, y), Offset(x + cos(a) * t * .5, y + sin(a) * t * .5), _raya(const [0xffb8a448, 0xffa88440, 0xff9cb050][_azar.nextInt(3)], t * .07));
      }
    }
  }
}

/// Una copa tupida: lo oscuro de adentro y encima las hojas, por bultos.
void _pCopa(Canvas c, List<(double, double, double, double)> bultos, double hoja, int color, {double tupido = 7.5, double sombra = 1}) {
  for (final (x, y, a, l) in bultos) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y + l * .06), width: a * .74, height: l * .74), _p(_tono(0xff16220f, sombra), .12));
  }
  for (final (x, y, a, l) in bultos) {
    _pHojas(c, Offset(x, y), a, l, (a * l * tupido).round(), hoja, color, sombra: sombra);
  }
}

/// Un tronco que se afina, con su corteza.
void _pTronco(Canvas c, List<Offset> l, double g0, double g1, int color) {
  // Una curva que pasa por todos los puntos, y su grueso a cada lado.
  final p = <Offset>[];
  for (var i = 0; i + 1 < l.length; i++) {
    final a = l[max(0, i - 1)], b = l[i], d = l[i + 1], e = l[min(l.length - 1, i + 2)];
    for (var k = 0; k < 12; k++) {
      final t = k / 12, t2 = t * t, t3 = t2 * t;
      p.add((b * 2 + (d - a) * t + (a * 2 - b * 5 + d * 4 - e) * t2 + (b * 3 - a - d * 3 + e) * t3) * .5);
    }
  }
  p.add(l.last);
  Path franja(double de, double a) {
    final izq = <Offset>[], der = <Offset>[];
    for (var i = 0; i < p.length; i++) {
      final v = p[min(i + 1, p.length - 1)] - p[max(i - 1, 0)], n = Offset(-v.dy, v.dx) / v.distance * (v.dy > 0 ? -1 : 1), g = (g0 + (g1 - g0) * i / (p.length - 1)) / 2;
      izq.add(p[i] + n * g * de);
      der.add(p[i] + n * g * a);
    }
    return Path()..addPolygon([...izq, ...der.reversed], true);
  }

  c.drawPath(franja(-1, 1), _p(_tono(color, .52)));
  for (final (de, a, k) in const [(-.7, 1.0, .74), (-.35, .92, .95), (.0, .78, 1.12), (.25, .6, 1.24)]) {
    c.drawPath(franja(de, a), _p(_tono(color, k) & 0xb0ffffff, g0 * .07));
  }
  // La corteza: rajaduras a lo largo.
  c
    ..save()
    ..clipPath(franja(-1, 1));
  for (var i = 0; i < 150; i++) {
    final k = _azar.nextInt(p.length - 1), g = (g0 + (g1 - g0) * k / p.length) * .5, o = p[k] + Offset(_r(-1, 1) * g, 0), v = (p[k + 1] - p[k]) / (p[k + 1] - p[k]).distance;
    c.drawLine(o, o + v * _r(.05, .22), _raya(const [0x77302820, 0x55f0e4d0][_azar.nextInt(2)], .012));
  }
  c.restore();
}

/// El mango del tronco claro, que se abre en horqueta.
void _pMango(Canvas c, double w, double h) {
  // Lo oscuro de debajo de la copa.
  c.drawOval(_b(.6, h * .42, w - .4, h * .98), _p(0xf0121a0e, .35));
  _follaje(c, Offset(w * .5, h * .80), w * .8, 2.6, 0xff20301a, 1100, .16);
  _pTronco(c, [Offset(w * .20, h - .4), Offset(w * .27, h * .82), Offset(w * .33, h * .70)], .42, .26, 0xff4c3c30);
  _pTronco(c, [Offset(w * .93, h * .72), Offset(w * .78, h * .70), Offset(w * .64, h * .80)], .24, .36, 0xff5a4436);
  _pCopa(c, [(w * .20, h * .30, 3.6, 4.6), (w * .78, h * .30, 4.4, 5.4), (w * .5, h * .14, 6.4, 2.6), (w * .88, h * .58, 2.4, 3.4)], .40, 0xff4c7a2c);
  final base = Offset(w * .56, h - .3), horqueta = Offset(w * .46, h * .69);
  _pTronco(c, [horqueta, Offset(w * .36, h * .62), Offset(w * .27, h * .55), Offset(w * .16, h * .42)], .26, .10, 0xffa89a84);
  _pTronco(c, [base, Offset(w * .50, h * .80), horqueta, Offset(w * .44, h * .56), Offset(w * .46, h * .40), Offset(w * .43, h * .24)], .52, .20, 0xffb4a68e);
  _pTronco(c, [Offset(w * .45, h * .42), Offset(w * .58, h * .35), Offset(w * .72, h * .33)], .13, .05, 0xff8c7a64);
  // Las ramas secas.
  for (var i = 0; i < 26; i++) {
    final o = Offset(w * _r(.50, .72), h * _r(.50, .68)), d = Offset(_r(-.3, .9), _r(-.9, -.2));
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy)
        ..quadraticBezierTo(o.dx + d.dx * .6, o.dy + d.dy * .3, o.dx + d.dx, o.dy + d.dy),
      _raya(0x8a7a5c44, _r(.008, .018)),
    );
  }
  _pHojas(c, Offset(w * .22, h * .52), 2.8, 2.3, 95, .40, 0xff5e922e);
  _pHojas(c, Offset(w * .50, h * .20), 2.2, 2.4, 70, .40, 0xff629630);
  _pHojas(c, Offset(w * .10, h * .30), 1.9, 2.0, 60, .38, 0xff568a2c);
}

/// La mata redonda que cae hasta el suelo, con el sol por la derecha.
void _pMangoMata(Canvas c, double w, double h) {
  _pCopa(c, [(w * .36, h * .32, 6.0, 5.0), (w * .20, h * .68, 3.5, 5.0), (w * .70, h * .48, 4.8, 5.4), (w * .50, h * .74, 5.6, 4.2), (w * .84, h * .72, 2.7, 4.2)], .40, 0xff578a30, tupido: 7);
  // Los bultos de encima, los más claros.
  for (final (x, y, a) in [(w * .38, h * .20, 3.4), (w * .66, h * .34, 3.0), (w * .30, h * .50, 2.6), (w * .78, h * .56, 2.2), (w * .55, h * .62, 2.6)]) {
    _pHojas(c, Offset(x, y), a, a * .62, (a * a * 6).round(), .38, 0xff74a838);
  }
}

void _pMangoFondo(Canvas c, double w, double h) {
  for (var i = 0; i < 9; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(w * (.12 + .095 * i), h * _r(.68, .8)), width: 2.6, height: h * .62), _p(0xff141d0e, .15));
  }
  for (final x in const [.18, .52, .83]) {
    _pTronco(c, [Offset(w * x, h), Offset(w * (x + .03), h * .7), Offset(w * (x - .02), h * .45)], .5, .3, 0xff4a3c30);
  }
  _pCopa(c, [(w * .2, h * .32, 5.0, 6.0), (w * .54, h * .24, 5.6, 5.4), (w * .77, h * .36, 4.0, 6.2), (w * .38, h * .58, 5.0, 3.6), (w * .72, h * .60, 4.6, 3.4)], .52, 0xff4e7a2e, tupido: 4.2);
}

void _pArbol(Canvas c, double w, double h) {
  _pTronco(c, [Offset(w * .5, h), Offset(w * .5, h * .6), Offset(w * .46, h * .4)], .34, .2, 0xff6a5a48);
  for (final (x, y, a, l) in [(w * .30, h * .42, 3.2, 2.6), (w * .70, h * .40, 3.4, 2.8), (w * .5, h * .24, 3.8, 2.4), (w * .5, h * .58, 4.4, 2.0)]) {
    _follaje(c, Offset(x, y), a, l, 0xff57703a, 900, .15);
  }
}

void _pArbolito(Canvas c, double w, double h) {
  for (final x in const [-.35, .0, .4]) {
    c.drawLine(Offset(w * .5, h), Offset(w * .5 + x * 1.6, h * .4), _raya(0xff5a4c38, .05));
  }
  _follaje(c, Offset(w * .36, h * .42), 1.7, 1.2, 0xff7a8a3a, 300, .10);
  _follaje(c, Offset(w * .68, h * .36), 1.6, 1.3, 0xff8a963c, 300, .10);
}

/// La fila de matas que cierra el horizonte, con alguna palma.
void _pLejos(Canvas c, double w, double h) {
  for (var f = 0; f < 2; f++) {
    for (var i = 0; i < 34; i++) {
      final t = 2.0 + 1.5 * sin(i * 2.7 + f).abs() + _r(0, .8);
      _follaje(c, Offset(i / 33 * w + _r(-.4, .4), h - 2.6 - t * .42 + f * .8), _r(2.4, 3.6), t, [0xff50663a, 0xff5c7440, 0xff485c34][(i + f) % 3], 260, .30);
    }
  }
  // Lo de abajo: más matas, cada vez más cerca.
  for (var i = 0; i < 90; i++) {
    _follaje(c, Offset(_r(0, w), h - 2.9 + 2.6 * i / 90), _r(1.6, 3.2), _r(.8, 1.5), const [0xff4a6034, 0xff586e38, 0xff42562f, 0xff6a7840][i % 4], 110, .2);
  }
  for (final (x, t) in const [(6.5, 1.0), (15.2, 1.15), (27.4, .95), (34.0, 1.1)]) {
    final o = Offset(x + .1, h - 5.3 * t);
    c.drawLine(Offset(x, h - 2.4), o, _raya(0xff6c6450, .11));
    for (var k = 0; k < 15; k++) {
      final a = -pi * 1.12 + pi * 1.24 * k / 14, g = _r(.8, 1.1);
      for (var q = .1; q < 1; q += .07) {
        final b = o + Offset(cos(a) * g * q, sin(a) * g * q + g * q * q * .75);
        c.drawLine(b, b + Offset(cos(a) * .10, .20 * sin(q * pi) + .05), _raya(k.isEven ? 0xff4c6630 : 0xff62803a, .035));
      }
    }
  }
  c
    ..drawRect(
      _b(0, 0, w, h),
      Paint()
        ..color = const Color(0x30b4c4cc)
        ..blendMode = BlendMode.srcATop,
    );
}

/// Los pinos altos del fondo del potrero: troncos pelados, copas ralas y el cielo que se cuela.
void _pPinos(Canvas c, double w, double h) {
  for (var f = 0; f < 2; f++) {
    for (var i = 0; i < 17; i++) {
      final x = 1.9 + (i + _r(-.1, 1.1)) / 17 * (w - 3.8), t = (i % 6 == 2 ? _r(9.4, 11) : _r(4.8, 8.8)) - f * .6, k = f == 0 ? 0xff50604c : 0xff33432c, dobla = _r(-.5, .5), desde = _r(.40, .58), ancho = _r(.7, 1.25);
      c.drawPath(
        Path()
          ..moveTo(x, h)
          ..quadraticBezierTo(x + dobla * .2, h - t * .5, x + dobla, h - t * .95),
        _raya(f == 0 ? 0xff56564a : 0xff3c332a, _r(.10, .20)),
      );
      // Cada rama lleva su mota en la punta; entre ellas se cuela el cielo.
      for (var j = 0; j < 17; j++) {
        final q = j / 16, y = h - t * (desde + (1 - desde) * q), a = _r(-1, 1) * ancho * (1.75 * sqrt(1 - q * .92)), x0 = x + dobla * (desde + (1 - desde) * q);
        c.drawLine(Offset(x0, y + a.abs() * .22), Offset(x0 + a, y), _raya(f == 0 ? 0xff4c5044 : 0xff352f26, .045));
        _follaje(c, Offset(x0 + a, y - .1), _r(1.0, 1.9), _r(.5, .95), _tono(k, _r(.8, 1.2)), 75, .13);
      }
    }
  }
  // La maleza al pie, y la cerca.
  for (var i = 0; i < 30; i++) {
    _follaje(c, Offset(_r(0, w), h - _r(.2, .8)), _r(1.2, 2.6), _r(.6, 1.3), const [0xff55682c, 0xff3c4c28, 0xff6c7a34][i % 3], 110, .14);
  }
  c.drawRect(_b(0, h - .5, w, h), _p(0xff5c6c30, .1));
}

/// El monte del potrero: verde amarillento, con espigas secas y manchones.
void _pPotrero(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff8a9638));
  _manchas(c, z, 90, 0xff4c6424, 1.7, alfa: .40);
  _manchas(c, z, 70, 0xffa8a44c, 1.6, alfa: .36);
  _manchas(c, z, 34, 0xffb09a62, 1.4, alfa: .30);
  for (var i = 0; i < 30000; i++) {
    final o = Offset(_r(0, w), _r(0, h));
    c.drawLine(o, o + Offset(_r(-.05, .05), -_r(.08, .28)), _raya(const [0x885c7426, 0x88a4b048, 0x77c0b46c, 0x88445a20][_azar.nextInt(4)], .03));
  }
}

void _pTierra(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xffa48c6a));
  _manchas(c, z, 60, 0xff7a6650, 1.4, alfa: .3);
  _manchas(c, z, 50, 0xffc8b088, 1.2, alfa: .3);
  _grano(c, z, 6000, .04, .18);
}

// --- El cielo ----------------------------------------------------------------------------------------------

/// Azul arriba, un techo de nubes grises y blancas, y el resplandor cerca del horizonte.
void _pCielo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h), luz = _r();
  c.drawRect(z, _baja(z, const [0xff4f86c8, 0xff78a8dc, 0xffa8c8e6, 0xffe4e8e8, 0xffeeece4], const [0, .35, .58, .78, 1]));
  // Da la vuelta sin costura: lo que se sale por un lado entra por el otro.
  void nube(double x, double y, double a, double l, int color, double alfa) {
    for (final d in [-w, 0.0, w]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x + d, y), width: a, height: l),
        Paint()
          ..color = Color(color).withValues(alpha: alfa)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, l * .32),
      );
    }
  }

  for (var i = 0; i < 46; i++) {
    final x = _r(0, w), y = h * (.14 + .62 * _azar.nextDouble()), t = _r(3, 9) * (.55 + luz * .1 + (1 - y / h) * .8);
    // El vientre gris y los copos blancos por encima.
    nube(x, y + t * .06, t * 1.5, t * .22, 0xff9aa6b4, .42);
    for (var k = 0; k < 9; k++) {
      nube(x + _r(-.7, .7) * t, y - _r(0, .14) * t, t * _r(.28, .6), t * _r(.08, .17), 0xffffffff, _r(.35, .7));
    }
  }
  for (var i = 0; i < 30; i++) {
    nube(_r(0, w), h * _r(.74, .84), _r(3, 9), _r(.18, .4), i.isEven ? 0xffffffff : 0xffb8c0c8, .45);
  }
}

// --- Lo suelto ---------------------------------------------------------------------------------------------

/// Una cara de la chimenea.
void _pChimenea(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  _ladrillos(c, Path()..addRect(z), 0xffa8613c, 0xff6a5c50, w: .25, h: .094);
  _manchas(c, z, 16, 0xff14100e, .22, alfa: .5);
  c
    ..drawRect(_b(0, 0, w, .12), _p(0xff1c1816))
    ..drawRect(_b(0, h - .06, w, h), _p(0xff141110));
}

/// El bloque de cemento que la tapa, de lado.
void _pBloque(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c
    ..drawRect(z, _baja(z, const [0xff98948a, 0xff625e57]))
    ..drawRect(_b(.05, .05, .22, h - .04), _p(0xff141414))
    ..drawRect(_b(.28, .05, .45, h - .04), _p(0xff141414));
  _grano(c, z, 300, .006, .3);
}

void _concretoGris(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xffa09c92));
  _grano(c, _b(0, 0, w, h), 300, .006, .3);
}

void _pTubo(Canvas c, double w, double h) {
  final t = _b(.24, .05, .37, h);
  c
    ..drawLine(Offset(.04, h - .20), Offset(.24, h - .27), _raya(0xff6c6c68, .06))
    ..drawRect(t, _cruza(t, const [0xffc8c8c4, 0xfffafaf6, 0xffb4b4ae]))
    ..drawOval(_b(.24, .01, .37, .09), _p(0xffe0d2ac))
    ..drawOval(_b(.18, h - .06, .43, h), _p(0xff3a322e));
}

/// El aparato del aire acondicionado, con la manguera enrollada.
void _pAire(Canvas c, double w, double h) {
  final f = _b(.48, .12, 1.0, .96);
  c
    ..drawPath(_poli(const [(.48, .12), (.72, .02), (1.22, .04), (1.0, .12)]), _p(0xfff2f2ec))
    ..drawPath(_poli(const [(1.0, .12), (1.22, .04), (1.22, .86), (1.0, .96)]), _p(0xffb0a890))
    ..drawRect(f, _cruza(f, const [0xffeceae2, 0xffdcd8cc]))
    ..drawRect(_b(.54, .22, .70, .32), _p(0xffc4c0b4));
  for (var y = .16; y < .90; y += .035) {
    c.drawLine(Offset(1.02, y), Offset(1.20, y - .07), _raya(0x99686250, .012));
  }
  c.drawRect(_b(.48, .93, 1.0, .98), _p(0xff8a4830));
  for (var k = 0; k < 4; k++) {
    c
      ..drawOval(_b(.10 + k * .022, .18 + k * .018, .68 - k * .012, .74 - k * .012), _raya(0xffb8b6ae, .062))
      ..drawOval(_b(.10 + k * .022, .18 + k * .018, .68 - k * .012, .74 - k * .012), _raya(0xfff6f5f0, .040));
  }
  c.drawPath(
    Path()
      ..moveTo(.14, .40)
      ..cubicTo(.04, .60, .07, .80, .05, .97),
    _raya(0xffecebe4, .06),
  );
}

void _pMarco(Canvas c, double w, double h) {
  final p = _raya(0xff7c3c26, .04), q = _raya(0xffa45a38, .016);
  for (final (a, b) in const [((.08, .10), (1.10, .16)), ((.08, .10), (.06, .92)), ((1.10, .16), (1.12, .90)), ((.30, .12), (.28, .90)), ((.86, .15), (.88, .90)), ((.06, .60), (1.12, .56)), ((.10, .90), (.95, .30)), ((.22, .92), (1.0, .42)), ((.16, .70), (.80, .24))]) {
    c
      ..drawLine(Offset(a.$1, a.$2), Offset(b.$1, b.$2), p)
      ..drawLine(Offset(a.$1, a.$2 - .01), Offset(b.$1, b.$2 - .01), q);
  }
}

/// El saco abierto que tapa la reja.
void _pSaco(Canvas c, double w, double h) {
  final r = Path()
    ..moveTo(.02, h - .04)
    ..cubicTo(.18, .36, .28, .20, .44, .04)
    ..cubicTo(.56, .20, .74, .26, .92, .20)
    ..cubicTo(1.16, .14, 1.36, .22, 1.52, .22)
    ..cubicTo(1.60, .32, 1.62, .40, 1.68, .48)
    ..cubicTo(1.3, .54, .9, .40, .6, .48)
    ..cubicTo(.4, .54, .2, .50, .02, h - .04)
    ..close();
  c
    ..drawPath(r.shift(const Offset(.03, .03)), _p(0x88100c0a, .03))
    ..drawPath(r, _cruza(r.getBounds(), const [0xffa89c84, 0xffe0d6c0, 0xffb8ac94, 0xffd8ceb8, 0xffc4b8a0]))
    ..save()
    ..clipPath(r);
  for (var x = .1; x < w; x += .13) {
    c.drawLine(Offset(x, 0), Offset(x + .2, h), _raya(0x33685c48, .02));
  }
  c
    ..drawLine(const Offset(.46, .10), const Offset(.62, .46), _raya(0x66564a38, .03))
    ..restore();
}

/// La reja negra acostada sobre el tragaluz, con sus travesaños de hierro.
void _pReja(Canvas c, double w, double h) {
  c.drawRect(_b(0, 0, w, h), _p(0xd0100d0c));
  for (var y = .05; y < h; y += .085) {
    c
      ..drawLine(Offset(0, y), Offset(w, y), _raya(0xff2e2a28, .034))
      ..drawLine(Offset(0, y - .010), Offset(w, y - .010), _raya(0xff6a625c, .010));
  }
  for (final x in const [.08, 1.35, 2.45, 3.32]) {
    c
      ..drawLine(Offset(x, 0), Offset(x, h), _raya(x > 3 ? 0xff7a4430 : 0xff3a3430, .10))
      ..drawLine(Offset(x - .03, 0), Offset(x - .03, h), _raya(0x88a09488, .014));
  }
  for (final (x, y) in const [(2.42, .5), (2.6, .7), (1.9, .3)]) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: .12, height: .05), _p(0xffe4e2da));
  }
}

void _pCabillas(Canvas c, double w, double h) {
  for (final (x, y, d) in const [(.18, .04, .02), (.25, .10, -.01), (.34, .22, .05)]) {
    c
      ..drawLine(Offset(x + d, y), Offset(x, h - .03), _raya(0xff54301f, .020))
      ..drawLine(Offset(x + d - .006, y), Offset(x - .006, h - .03), _raya(0xffa0603c, .007));
  }
  for (var k = 0; k < 4; k++) {
    c.drawOval(_b(.10 + k * .01, h - .09 + k * .014, .42, h - .04 + k * .010), _raya(0xff8c8478, .006));
  }
}

void _pBolsa(Canvas c, double w, double h) {
  final r = Path()
    ..moveTo(.03, h * .86)
    ..cubicTo(.02, h * .35, .16, .05, .30, .07)
    ..cubicTo(.36, .10, .42, .02, .47, .04)
    ..cubicTo(.42, .12, .44, h * .6, .42, h * .88)
    ..cubicTo(.3, h, .1, h, .03, h * .86)
    ..close();
  c
    ..drawPath(r, _cruza(r.getBounds(), const [0xffc4c8d4, 0xfff6f7fa, 0xffd4d8e2]))
    ..drawOval(_b(.12, .14, .30, .24), _p(0x774c6cb0, .02));
  for (var k = 0; k < 7; k++) {
    c.drawLine(Offset(.34, .08), Offset(_r(.06, .40), _r(.18, .32)), _raya(0x558890a4, .008));
  }
}

/// Listones viejos de madera tirados en el piso (visto desde arriba).
void _pListones(Canvas c, double w, double h) {
  for (final (x0, y0, x1, y1, g, k) in const [(.05, .52, 2.35, .16, .085, 0xffb8ac9c), (.40, .62, 1.9, .50, .06, 0xff8a7c70)]) {
    c
      ..drawLine(Offset(x0 + .04, y0 + .06), Offset(x1 + .04, y1 + .06), _raya(0x99080606, g)..maskFilter = const MaskFilter.blur(BlurStyle.normal, .02))
      ..drawLine(Offset(x0, y0), Offset(x1, y1), _raya(k, g)..strokeCap = StrokeCap.butt)
      ..drawLine(Offset(x0, y0 - g * .3), Offset(x1, y1 - g * .3), _raya(_tono(k, 1.2), g * .2)..strokeCap = StrokeCap.butt)
      ..drawLine(Offset(x0, y0 + g * .3), Offset(x1, y1 + g * .3), _raya(_tono(k, .6), g * .3)..strokeCap = StrokeCap.butt);
  }
}

/// Lo que hay al borde del techo vecino: el aparato del aire, la caja naranja, el botellón y la baranda.
void _pAzoteaCosas(Canvas c, double w, double h) {
  final a = _b(.15, .30, 1.15, 1.05);
  c
    ..drawRect(a, _p(0xffd8d6ce))
    ..drawRect(_b(.62, .36, 1.09, .99), _p(0xff3c3a34));
  for (var y = .40; y < .98; y += .05) {
    c.drawLine(Offset(.62, y), Offset(1.09, y), _raya(0xff6c6858, .014));
  }
  for (var k = 0; k < 3; k++) {
    c.drawOval(_b(.24 + k * .02, .50 + k * .02, .70 - k * .01, .95 - k * .01), _raya(0xfff2f1ec, .05));
  }
  final o = _b(1.20, .58, 1.85, 1.05), v = _b(1.62, .52, 1.98, 1.06);
  c
    ..drawRect(o, _baja(o, const [0xffc4602c, 0xff96421c]))
    ..drawRRect(RRect.fromRectAndRadius(v, const Radius.circular(.08)), _cruza(v, const [0xaa9cb4bc, 0xccdce8ec, 0xaa8ca4ac]))
    ..drawRect(_b(1.74, .42, 1.86, .53), _p(0xccb8ccd4));
  _barrotes(c, _b(2.05, .16, 3.35, 1.10), .15, 0xff6a4636, .026, travesanos: 2);
}

/// La perra gris de patas blancas, mirando hacia la placa.
void _pPerro(Canvas c, double w, double h) {
  const pelo = 0xff5a524e, blanco = 0xffe8e2d8;
  c.drawOval(_b(.10, h - .07, .86, h), _p(0x66000000, .03));
  for (final (x, k) in const [(.30, .8), (.70, .8), (.24, 1.0), (.64, 1.0)]) {
    c
      ..drawLine(Offset(x, .42), Offset(x - .01, h - .04), _raya(_tono(pelo, k), .085))
      ..drawLine(Offset(x - .01, h - .17), Offset(x - .01, h - .04), _raya(_tono(blanco, k), .070));
  }
  final t = _b(.20, .24, .76, .50);
  c
    ..drawRRect(RRect.fromRectAndRadius(t, const Radius.circular(.13)), _baja(t, const [0xff6e6560, 0xff4a4340]))
    ..drawPath(
      Path()
        ..moveTo(.73, .32)
        ..quadraticBezierTo(.88, .30, .90, .16),
      _raya(pelo, .035),
    )
    ..drawLine(const Offset(.27, .34), const Offset(.17, .22), _raya(pelo, .15))
    ..drawOval(_b(.17, .34, .34, .50), _p(blanco))
    ..drawOval(_b(.05, .08, .27, .28), _p(pelo))
    ..drawOval(_b(.02, .15, .14, .27), _p(blanco))
    ..drawPath(_poli(const [(.17, .10), (.27, .05), (.27, .19)]), _p(_tono(pelo, .7)))
    ..drawPath(_poli(const [(.08, .10), (.10, .02), (.16, .09)]), _p(_tono(pelo, .8)))
    ..drawCircle(const Offset(.045, .195), .018, _p(0xff141010))
    ..drawCircle(const Offset(.12, .155), .013, _p(0xff141010));
}

void _pCarro(Canvas c, double w, double h) {
  c
    ..drawOval(_b(.1, h - .22, w - .1, h), _p(0x77000000, .06))
    ..drawPath(_poli(const [(.75, .52), (1.15, .08), (2.45, .06), (3.05, .52)]), _p(0xffe6e8ea))
    ..drawPath(_poli(const [(.92, .52), (1.24, .16), (1.75, .15), (1.75, .52)]), _p(0xff2c3640))
    ..drawPath(_poli(const [(1.85, .52), (1.85, .15), (2.38, .15), (2.82, .52)]), _p(0xff34404a));
  final z = _b(.08, .48, w - .08, 1.12);
  c.drawRRect(RRect.fromRectAndRadius(z, const Radius.circular(.18)), _baja(z, const [0xfff4f5f6, 0xffb4b8bc]));
  for (final x in const [.75, 2.65]) {
    c
      ..drawCircle(Offset(x, 1.10), .27, _p(0xff16171a))
      ..drawCircle(Offset(x, 1.10), .14, _p(0xffa8acb0));
  }
}
