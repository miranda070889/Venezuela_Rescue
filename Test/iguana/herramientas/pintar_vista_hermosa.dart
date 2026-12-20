// Pinta los dibujos de Vista Hermosa (ver lib/boxeo/vista_hermosa.dart): la casa gris, el bus y las
// casas de los lados. Lo de enfrente, lo lejano, el suelo y lo suelto, en pintar_vista_resto.dart.
part of 'pintar_calle.dart';

Future<Image> pintarVista() {
  _azar = Random(23);
  return _pintar(planoVista, planoVista.zonas.values, {
    'vGris': _vGris,
    'vAlero': _vAlero,
    'vGrisLado': _vGrisLado,
    'vDentro': _vDentro,
    'vPisoRojo': _vPisoRojo,
    'vJeep': _vJeep,
    'vJeepLado': _vJeepLado,
    'vBusLado': _vBusLado,
    'vBusAtras': _vBusAtras,
    'vSombra': _vSombra,
    'vBajita': _vBajita,
    'vLadrillo': _vLadrillo,
    'vTanque': _vTanque,
    'vMenta': _vMenta,
    'vAmarilla': _vAmarilla,
    'vFinIzq': _vFinIzq,
    'vBlanca': _vBlanca,
    'vAtras': _vAtras,
    'vMuroBlanco': _vMuroBlanco,
    'vCarport': _vCarport,
    'vHileraA': _vHileraA,
    'vFinDer': _vFinDer,
    'vPorton': _vPorton,
    'vAzulFondo': _vAzulFondo,
    'vAzul': _vAzul,
    'vObra': _vObra,
    'vCrema': _vCrema,
    'vCremaFondo': _vCremaFondo,
    'vEsquina': _vEsquina,
    'vEsquinaLado': _vEsquinaLado,
    'vRosa': _vRosa,
    'vTecho': _vTecho,
    'vTurquesa': _vTurquesa,
    'vHileraB': _vHileraB,
    'vRejas': _vRejas,
    'vMangos': _vMangos,
    'vArboleda': _vArboleda,
    'vTorre': _vTorre,
    'vSol': _vSol,
    'vCielo': _vCielo,
    'vAsfalto': _vAsfalto,
    'vTiza': _tiza,
    'vAcera': _vAcera,
    'vPatio': _vPatio,
    'vGrama': _vGrama,
    'vBordillo': (c, w, h) => _vBordillo(c, w, h, 0xff8d8478),
    'vBordilloAzul': (c, w, h) => _vBordillo(c, w, h, 0xff3f92b4),
    'vCuneta': _vCuneta,
    'vPoste': _vPoste,
    'vPosteDoble': _vPosteDoble,
    'vCabilla': _vCabilla,
    'vAviso': _vAviso,
    'vMedidor': _vMedidor,
    'vBolardo': _vBolardo,
    'vBalde': _vBalde,
    'vSedan': _vSedan,
    'vCarro': _vCarro,
    'vPerro': _vPerro,
    'vMonte': _vMonte,
  });
}

// --- Ayudas ---------------------------------------------------------------------------------------

/// Deja un hueco: por ahí se ve lo que haya detrás.
void _hueco(Canvas c, Path r) => c.drawPath(r, Paint()..blendMode = BlendMode.clear);
Path _caja(double x0, double y0, double x1, double y1) => Path()..addRect(_b(x0, y0, x1, y1));
Path _poli(List<(double, double)> l) => Path()..addPolygon([for (final (x, y) in l) Offset(x, y)], true);

/// Una letra de [alto] metros centrada en [o].
void _letra(Canvas c, String s, Offset o, double alto, int color) {
  final p =
      (ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: 40, fontWeight: FontWeight.w900))
            ..pushStyle(TextStyle(color: Color(color), fontFamily: 'Segoe UI'))
            ..addText(s))
          .build()
        ..layout(const ParagraphConstraints(width: 800));
  c
    ..save()
    ..translate(o.dx, o.dy)
    ..scale(alto / 40)
    ..drawParagraph(p, Offset(-400, -p.height / 2))
    ..restore();
  p.dispose();
}

/// Balaustres de yeso.
void _balaustres(Canvas c, Rect z, int n, int color) {
  final l = z.width / n;
  for (var i = 0; i < n; i++) {
    final x = z.left + (i + .5) * l, h = z.height;
    for (final (a, b, g) in const [(0.0, .12, .34), (.12, .42, .20), (.36, .58, .30), (.56, .88, .20), (.88, 1.0, .34)]) {
      final r = _b(x - l * g, z.top + h * a, x + l * g, z.top + h * b);
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(l * .14)), _cruza(r, [_tono(color, .68), color, _tono(color, .78)]));
    }
  }
}

/// Lámina o tejas sobre una línea inclinada de [a] a [b], con las puntas de las vigas asomadas.
void _filo(Canvas c, Offset a, Offset b, double g, int color, {double paso = .28, int viga = 0xff5a3024}) {
  final d = b - a, l = d.distance, u = d / l;
  for (var s = paso / 2; s < l; s += paso) {
    c.drawRect(Rect.fromCenter(center: a + u * s + Offset(0, g * .9), width: .09, height: g * 1.1), _p(viga));
  }
  c
    ..drawLine(a + Offset(0, g * .35), b + Offset(0, g * .35), _raya(_tono(color, .45), g))
    ..drawLine(a, b, _raya(color, g * .6));
}

void _reja(Canvas c, Rect z, double paso, int color, double g) => _barrotes(c, z, paso, color, g, travesanos: 2);

// --- La casa gris de dos pisos (foto 1) ----------------------------------------------------------

void _vGris(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final todo = _b(0, 0, w, h);
  c.drawRect(todo, _baja(todo, const [0xff9a9c84, 0xffa4a68c, 0xff9b9e87, 0xff8d917e]));
  _manchas(c, todo, 60, 0xffc4c4a4, .7);
  _manchas(c, todo, 50, 0xff5c6256, .6);
  // La sombra de las casas de enfrente: cubre lo de abajo y sube en diagonal hacia la izquierda.
  c.drawPath(
    _poli([(-.2, y(2.83)), (2.9, y(2.86)), (3.35, y(2.83)), (4.12, y(2.16)), (6.35, y(2.10)), (6.36, y(1.75)), (w + .2, y(1.55)), (w + .2, h + .2), (-.2, h + .2)]),
    _p(0x7a3a4646, .035),
  );
  // El friso remendado.
  for (var i = 0; i < 26; i++) {
    final o = Offset(_r(0, w), _r(y(3.0), y(2.2)));
    c.drawOval(Rect.fromCenter(center: o, width: _r(.2, 1.2), height: _r(.04, .16)), _p(_azar.nextBool() ? 0x22e0e0c8 : 0x1c485048, .04));
  }
  c
    ..drawLine(Offset(0, y(2.20)), Offset(1.7, y(2.19)), _raya(0x55484e46, .02))
    ..drawLine(Offset(0, y(3.06)), Offset(w, y(3.06)), _raya(0x55e8e8d0, .02));

  // Arriba: las láminas que tapan el balcón, la cortina y la reja panzona.
  final izq = _b(.24, y(4.08), 3.34, y(3.12)), der = _b(4.18, y(4.08), w - .26, y(3.12));
  c
    ..drawRect(_b(.18, y(4.12), w - .18, y(3.10)), _p(0xff1c1a1a))
    ..drawRect(izq, _cruza(izq, const [0xffa08c78, 0xffc4ac92, 0xffb49c84, 0xff8c7a6c]))
    ..drawRect(der, _cruza(der, const [0xff6c7480, 0xff98a2ae, 0xffb8bcc0, 0xff8c94a0]));
  _manchas(c, izq, 26, 0xffe8d0b0, .3, alfa: .3);
  _manchas(c, der, 30, 0xfff0f2f4, .32, alfa: .5);
  _manchas(c, der, 16, 0xff4a5464, .3, alfa: .4);
  for (final z in [izq, der]) {
    for (final a in const [.22, .47, .72]) {
      c
        ..drawLine(Offset(z.left, z.top + z.height * a), Offset(z.right, z.top + z.height * a + .02), _raya(0xcc5c4034, .028))
        ..drawLine(Offset(z.left, z.top + z.height * a - .02), Offset(z.right, z.top + z.height * a), _raya(0x44ffffff, .01));
    }
    for (var x = z.left; x < z.right; x += .09) {
      c.drawLine(Offset(x, z.top), Offset(x, z.bottom), _raya(0x18000000, .02));
    }
  }
  final cortina = _b(3.62, y(4.06), 4.0, y(3.12));
  c
    ..drawRect(_b(3.34, y(4.14), 3.50, y(3.08)), _p(0xff8f917c))
    ..drawRect(cortina, _cruza(cortina, const [0xffb8aa94, 0xffefe4d0, 0xffc8baa2, 0xfff2e8d6, 0xffb4a690]));
  _sombra(c, _b(.18, y(4.12), w - .18, y(3.85)), .6);
  const hierro = 0xff1d1b1c;
  void reja(double dx, int color, double g) {
    const n = 62;
    for (var i = 0; i <= n; i++) {
      final x = .16 + (w - .32) * i / n + dx, f = (i / n - .5) * 2, p = .035 * f.sign * f.abs() + (i.isOdd ? .018 : -.018);
      c.drawPath(
        Path()
          ..moveTo(x, y(4.13))
          ..lineTo(x, y(3.76))
          ..cubicTo(x + p * .2, y(3.58), x + p * 2.2, y(3.42), x + p * 2.2, y(3.27))
          ..cubicTo(x + p * 2, y(3.16), x + p, y(3.10), x, y(3.07)),
        _raya(color, g),
      );
    }
  }

  reja(.035, 0x55100c0c, .018);
  reja(0, hierro, .020);
  for (final (a, g) in const [(4.12, .035), (3.68, .030), (3.08, .035)]) {
    c.drawLine(Offset(.10, y(a)), Offset(w - .10, y(a)), _raya(hierro, g));
  }
  for (final x in const [.12, 6.88]) {
    c.drawLine(Offset(x, y(4.12)), Offset(x, y(3.08)), _raya(hierro, .035));
  }
  // Lo alto, en la sombra del techo, y la teja roja de la punta.
  c
    ..drawRect(_b(0, 0, w, y(4.14)), _p(0xff3a322e))
    ..drawRect(_b(w - .18, y(4.17), w, y(4.10)), _p(0xffa8402c));
  _sombra(c, _b(0, y(4.14), w, y(3.98)), .55);

  // La viga oscura, los huecos de las lámparas y el bajante.
  c
    ..drawRect(_b(1.62, y(2.195), w, y(2.12)), _p(0xff3e3c3a))
    ..drawLine(Offset(1.62, y(2.195)), Offset(w, y(2.195)), _raya(0xff6c6862, .012));
  for (final x in const [2.75, 5.15]) {
    c.drawLine(Offset(x, y(2.20)), Offset(x, y(2.32)), _raya(0xff57594e, .014));
  }
  for (final (x, t) in const [(1.36, .0), (4.12, .5)]) {
    c
      ..save()
      ..translate(x, y(2.36))
      ..rotate(t)
      ..drawRect(_b(-.12, -.045, .12, .045), _p(0xffc6c4b4))
      ..drawRect(_b(-.10, -.005, .11, .035), _p(0xff6a685e))
      ..restore();
  }
  c
    ..drawLine(Offset(5.42, y(2.36)), Offset(5.54, y(2.44)), _raya(0xff6c6a54, .10))
    ..drawCircle(Offset(5.56, y(2.455)), .058, _p(0xffe6dc9c))
    ..drawCircle(Offset(5.565, y(2.455)), .036, _p(0xff8a8050));

  // La ventana, con su marco claro y los barrotes negros.
  final ven = _b(.74, y(1.80), 2.68, y(1.02));
  c.drawRect(_b(.66, y(1.83), 2.72, y(.965)), _p(0xffc2c0aa));
  _hueco(c, Path()..addRect(ven));
  for (var i = 0; i < 15; i++) {
    final x = ven.left + .06 + i * (ven.width - .12) / 14;
    c
      ..drawLine(Offset(x, ven.top), Offset(x, ven.bottom), _raya(0xff121212, .030))
      ..drawLine(Offset(x - .006, ven.top), Offset(x - .006, ven.bottom), _raya(0xff4a4a48, .008));
  }
  for (final a in const [1.79, 1.05]) {
    c.drawLine(Offset(ven.left, y(a)), Offset(ven.right, y(a)), _raya(0xff121212, .035));
  }

  // El portón: el hueco, la hoja de la derecha, la otra abierta hacia adentro y el paral.
  c
    ..drawRect(_b(2.84, y(2.01), 2.90, h), _p(0xffc8c6b0))
    ..drawRect(_b(2.84, y(2.02), 6.34, y(1.97)), _p(0xffb9b89f));
  _hueco(c, _caja(2.90, y(1.97), 6.34, y(.04)));
  for (var i = 0; i < 5; i++) {
    c.drawLine(Offset(6.0 + i * .075, y(1.94)), Offset(6.0 + i * .075, y(.10)), _raya(0xff26282a, .020));
  }
  for (var i = 0; i < 7; i++) {
    final x = 5.62 + i * .05;
    c.drawLine(Offset(x, y(1.86 + i * .012)), Offset(x, y(.36 - i * .035)), _raya(0xff1c1e20, .014));
  }
  c
    ..drawRect(_b(5.92, y(1.95), 5.97, y(.10)), _p(0xff3c3e40))
    ..drawLine(Offset(5.96, y(1.93)), Offset(6.32, y(1.93)), _raya(0xff26282a, .04))
    ..drawLine(Offset(5.96, y(.14)), Offset(6.32, y(.14)), _raya(0xff26282a, .04))
    ..drawRect(_b(6.33, y(2.12), 6.41, h), _p(0xff42423f))
    ..drawLine(Offset(6.335, y(2.12)), Offset(6.335, h), _raya(0xff77766e, .012));

  // La caja del medidor y lo mojado del pie.
  c
    ..drawRect(_b(.06, y(.92), .42, y(.30)), _p(0xff6e756c))
    ..drawRect(_b(.14, y(.86), .34, y(.50)), _p(0xffa4a69c))
    ..drawOval(_b(.19, y(.79), .28, y(.66)), _p(0xff40443f));
  for (final (x0, x1) in const [(.0, 2.84), (6.41, 7.0)]) {
    c.drawPath(
      Path()..addPolygon([Offset(x0, h), for (var x = x0; x <= x1 + .01; x += .07) Offset(min(x, x1), y(_r(.07, .17) + (x > 1.9 && x < 2.8 ? _r(0, .16) : 0))), Offset(x1, h)], true),
      _p(0xaa3c4442, .012),
    );
    for (var i = 0; i < 20; i++) {
      c.drawOval(Rect.fromCenter(center: Offset(_r(x0, x1), y(_r(.02, .12))), width: _r(.04, .18), height: _r(.02, .05)), _p(0x88c4c6b8, .008));
    }
  }
  _grieta(c, Offset(.8, y(2.9)), .2, 1.1, .010, 0x55484c44);
  _grieta(c, Offset(4.9, y(2.8)), 1.2, .5, .010, 0x55484c44);
}

/// El techo de lámina con sus vigas, visto desde abajo. Lo de arriba del dibujo es el borde de afuera.
void _vAlero(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff6a463a, 0xff46302a, 0xff241a18]));
  for (var x = .04; x < w; x += .10) {
    c.drawLine(Offset(x, 0), Offset(x, h), _raya(0x44100808, .035));
  }
  for (var x = .12; x < w; x += .72) {
    c
      ..drawRect(_b(x + .07, .06, x + .13, h), _p(0x88100808))
      ..drawRect(_b(x, .06, x + .08, h), _p(0xff7a3a2c));
  }
  c
    ..drawRect(_b(0, 0, w, .07), _p(0xff8a5a48))
    ..drawRect(_b(0, 0, w, .025), _p(0xffb8a898));
  _manchas(c, z, 18, 0xff100c0c, .3, alfa: .35);
}

void _vGrisLado(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff8e9180, 0xff7e8475, 0xff6c7368]));
  _manchas(c, z, 40, 0xff4a5048, .8);
  _manchas(c, z, 24, 0xffb4b69e, .8);
  _chorreras(c, 0, w, 0, 1.8, 24, 0xff34383a);
  c
    ..drawRect(_b(0, 0, w, .16), _p(0xff4a3630))
    ..drawRect(_b(0, h - 2.20, w, h - 2.12), _p(0xff45443f));
  _pie(c, w, h, .3);
}

/// Adentro: el cuarto de la ventana, con la moto guardada, y el fondo del garaje.
void _vDentro(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xff15181a, 0xff2c322f, 0xff353c38]));
  _manchas(c, z, 20, 0xff0c0e10, .7, alfa: .4);
  _ventana(c, _b(1.45, y(1.78), 2.25, y(1.16)), 0xffb0ae9c, 0xff26303c);
  c
    ..drawLine(Offset(1.85, y(1.78)), Offset(1.85, y(1.16)), _raya(0xff8c8a7c, .03))
    // La moto, que apenas se adivina.
    ..drawCircle(Offset(.92, y(.62)), .24, _raya(0xff0a0a0c, .08))
    ..drawPath(_poli([(.78, y(.82)), (1.06, y(1.02)), (1.22, y(.80)), (1.02, y(.62))]), _p(0xff5c1c20))
    ..drawLine(Offset(.80, y(1.22)), Offset(1.10, y(1.12)), _raya(0xff5a5e62, .03))
    ..drawOval(_b(.92, y(1.08), 1.10, y(.92)), _p(0xff8c949a))
    // El aire acondicionado y sus mangueras.
    ..drawPath(
      Path()
        ..moveTo(3.36, y(1.7))
        ..cubicTo(3.2, y(1.2), 3.3, y(.9), 3.62, y(1.02))
        ..cubicTo(3.86, y(1.2), 3.9, y(1.0), 3.82, y(.8)),
      _raya(0xff8c8f88, .05),
    );
  final aire = _b(3.16, y(.80), 4.0, y(.14));
  c
    ..drawRRect(RRect.fromRectAndRadius(aire, const Radius.circular(.03)), _p(0xffc9c6b4))
    ..drawRect(_b(aire.left, aire.top, aire.right, aire.top + .05), _p(0xffe4e0d0));
  final o = Offset(aire.left + .34, aire.center.dy + .02);
  for (var r = .06; r < .28; r += .05) {
    c.drawCircle(o, r, _raya(0xff4a4a44, .018));
  }
  for (var i = 0; i < 6; i++) {
    final a = i * pi / 3;
    c.drawLine(o, o + Offset(cos(a), sin(a)) * .25, _raya(0x884a4a44, .025));
  }
  // La escalera de hierro, al fondo a la derecha.
  for (var i = 0; i < 6; i++) {
    c
      ..drawRect(_b(6.5 - i * .16, y(.32 + i * .27), w, y(.26 + i * .27)), _p(0xff16130f))
      ..drawRect(_b(6.5 - i * .16, y(.32 + i * .27), w, y(.31 + i * .27)), _p(0xff4a3a2c));
  }
  _reja(c, _b(5.35, y(1.25), 5.85, y(.80)), .1, 0xff7c7450, .02);
  _sombra(c, _b(0, 0, w, .9), .75);
}

void _vPisoRojo(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _p(0xff3a1a14));
  for (var x = 0.0; x < w; x += .28) {
    for (var y = 0.0; y < h; y += .28) {
      c.drawRect(_b(x + .01, y + .01, x + .27, y + .27), _p(_tono(0xff84342a, _r(.8, 1.15))));
    }
  }
  // Adentro se pone oscuro.
  c.drawRect(z, _baja(z, const [0xcc0c0808, 0x330c0808]));
}

/// La camioneta verde, vista por detrás.
void _vJeep(Canvas c, double w, double h) {
  double y(double a) => h - a;
  const verde = 0xff5d6040;
  for (final x in const [.10, 1.60]) {
    c
      ..drawRRect(RRect.fromRectAndRadius(_b(x, y(.60), x + .30, y(.0)), const Radius.circular(.05)), _p(0xff141414))
      ..drawRect(_b(x + .05, y(.54), x + .07, y(.02)), _p(0xff2e2e2c))
      ..drawRect(_b(x + .22, y(.54), x + .24, y(.02)), _p(0xff2e2e2c));
  }
  c.drawRect(_b(.40, y(.42), 1.60, y(.22)), _p(0xff0c0d0d));
  final cuerpo = Path()
    ..moveTo(.06, y(.40))
    ..lineTo(.06, y(1.05))
    ..quadraticBezierTo(.08, y(1.22), .16, y(1.28))
    ..lineTo(.30, y(1.68))
    ..quadraticBezierTo(.34, y(1.75), .46, y(1.76))
    ..lineTo(1.54, y(1.76))
    ..quadraticBezierTo(1.66, y(1.75), 1.70, y(1.68))
    ..lineTo(1.84, y(1.28))
    ..quadraticBezierTo(1.92, y(1.22), 1.94, y(1.05))
    ..lineTo(1.94, y(.40))
    ..close();
  c.drawPath(cuerpo, _baja(_b(0, y(1.76), w, y(.40)), [_tono(verde, .9), _tono(verde, 1.25), verde, _tono(verde, .62)], const [0, .35, .6, 1]));
  // El vidrio, con el reflejo del cielo y los cables.
  final vidrio = Path()
    ..moveTo(.22, y(1.29))
    ..lineTo(.37, y(1.63))
    ..quadraticBezierTo(1.0, y(1.72), 1.63, y(1.63))
    ..lineTo(1.78, y(1.29))
    ..quadraticBezierTo(1.0, y(1.23), .22, y(1.29))
    ..close();
  c
    ..drawPath(vidrio, _p(0xff15191b))
    ..save()
    ..clipPath(vidrio)
    ..drawPath(_poli([(.2, y(1.36)), (1.0, y(1.56)), (1.8, y(1.42)), (1.8, y(1.28)), (.2, y(1.26))]), _p(0x664a6278, .03));
  for (var i = 0; i < 4; i++) {
    c.drawPath(
      Path()
        ..moveTo(.2, y(1.38 + i * .05))
        ..quadraticBezierTo(1.0, y(1.60 + i * .05), 1.8, y(1.36 + i * .05)),
      _raya(0x55a0b0bc, .010),
    );
  }
  c
    ..restore()
    ..drawPath(vidrio, _raya(0xff2a2c22, .025))
    ..drawLine(Offset(1.0, y(1.27)), Offset(1.52, y(1.25)), _raya(0xff0c0c0c, .030))
    ..drawOval(_b(.95, y(1.31), 1.07, y(1.23)), _p(0xff101010))
    // La luz de arriba y las bisagras.
    ..drawRRect(RRect.fromRectAndRadius(_b(.84, y(1.735), 1.16, y(1.695)), const Radius.circular(.02)), _p(0xffb02a22));
  for (final x in const [.42, 1.52]) {
    c.drawRect(_b(x, y(1.74), x + .05, y(1.62)), _p(0xff3a3c28));
  }
  // La compuerta: la moldura, la placa (inventada) y las marcas.
  c
    ..drawLine(Offset(.24, y(1.22)), Offset(.28, y(.72)), _raya(0x99242618, .014))
    ..drawLine(Offset(1.76, y(1.22)), Offset(1.72, y(.72)), _raya(0x99242618, .014))
    ..drawRRect(RRect.fromRectAndRadius(_b(.50, y(1.11), 1.50, y(1.03)), const Radius.circular(.03)), _p(0xff34361f))
    ..drawRRect(RRect.fromRectAndRadius(_b(.80, y(1.02), 1.20, y(.78)), const Radius.circular(.02)), _p(0xff24251a))
    ..drawRect(_b(.83, y(1.0), 1.17, y(.80)), _p(0xffc9b8ac))
    ..drawRect(_b(.83, y(.85), 1.17, y(.80)), _p(0xffa84a44));
  _letra(c, 'VISTA', Offset(1.0, y(.915)), .10, 0xff3a2a2a);
  _letra(c, 'JEEP', Offset(1.0, y(1.175)), .085, 0xffd8d8c8);
  _letra(c, '4x4', Offset(.42, y(.88)), .06, 0xffc8c8b4);
  // Los faros.
  for (final x in const [.07, 1.77]) {
    final f = _b(x, y(1.20), x + .16, y(.83)), b = x + (x < 1 ? .03 : .13);
    c
      ..drawRRect(RRect.fromRectAndRadius(f, const Radius.circular(.03)), _baja(f, const [0xffc8342a, 0xff8e1c1c]))
      ..drawRect(_b(x + .02, y(.98), x + .14, y(.88)), _p(0xffe0c8b8))
      ..drawLine(Offset(b, y(1.17)), Offset(b, y(1.02)), _raya(0x66ffffff, .014));
  }
  // El parachoques, con su raya cromada.
  final par = _b(.04, y(.72), 1.96, y(.40));
  c
    ..drawRRect(RRect.fromRectAndRadius(par, const Radius.circular(.05)), _baja(par, [verde, _tono(verde, .55), 0xff15160f]))
    ..drawRect(_b(.22, y(.67), 1.78, y(.62)), _p(0xffc4c8c4))
    ..drawRect(_b(.22, y(.645), 1.78, y(.62)), _p(0xff6c706c))
    ..drawRect(_b(.0, y(.06), w, h), _p(0x66000000, .03));
}

void _vJeepLado(Canvas c, double w, double h) {
  final z = _b(0, .5, w, h - .35);
  c
    ..drawPath(_poli([(0, .5), (.12, .06), (w, .02), (w, .5)]), _p(0xff171a1a))
    ..drawRect(z, _baja(z, const [0xff5a5e3e, 0xff44482e, 0xff23241a]))
    ..drawCircle(Offset(.62, h - .32), .31, _p(0xff101010))
    ..drawCircle(Offset(.62, h - .32), .16, _p(0xff6a6c68));
}

// --- El bus ------------------------------------------------------------------------------------------

const _morado = 0xff9c2a6a, _violeta = 0xff3c2474, _blancoBus = 0xffece9e6;

/// El costado: la trompa queda a la izquierda.
void _vBusLado(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final cuerpo = Path()
    ..moveTo(.06, y(.55))
    ..lineTo(.10, y(1.45))
    ..lineTo(.42, y(2.50))
    ..quadraticBezierTo(.50, y(2.72), .80, y(2.76))
    ..lineTo(w - .16, y(2.84))
    ..quadraticBezierTo(w - .02, y(2.82), w - .01, y(2.60))
    ..lineTo(w, y(.42))
    ..lineTo(1.9, y(.40))
    ..lineTo(.12, y(.46))
    ..close();
  // Lo de abajo, en sombra.
  c
    ..drawRect(_b(.5, y(.5), w - .3, y(.22)), _p(0xff141214))
    ..save()
    ..clipPath(cuerpo)
    ..drawRect(_b(0, 0, w, h), _baja(_b(0, y(2.85), w, y(1.0)), const [_blancoBus, 0xfff7f5f2, 0xffd6d2d0]));
  // La ola: el vino tinto de abajo y la cinta violeta con su cresta.
  final ola = Path()
    ..moveTo(0, y(1.02))
    ..cubicTo(.9, y(1.22), 1.6, y(1.26), 2.1, y(.96))
    ..cubicTo(2.5, y(.72), 2.9, y(.66), 3.2, y(.95))
    ..cubicTo(3.45, y(1.25), 3.55, y(1.45), 3.25, y(1.62))
    ..cubicTo(3.7, y(1.66), 3.95, y(1.45), 4.25, y(1.12))
    ..cubicTo(4.8, y(.62), 5.8, y(.62), 6.5, y(.96))
    ..cubicTo(6.9, y(1.16), 7.3, y(1.28), w, y(1.30));
  final tinto = Path.from(ola)
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..close();
  c
    ..drawPath(tinto, _baja(_b(0, y(1.6), w, y(.4)), const [0xffb23a80, _morado, 0xff6a1a48]))
    ..drawPath(ola.shift(const Offset(0, -.03)), _raya(0xffa8a4b0, .16))
    ..drawPath(ola, _raya(_violeta, .15))
    // Lo grueso de la cresta.
    ..drawPath(
      Path()
        ..moveTo(2.55, y(.74))
        ..cubicTo(3.1, y(.70), 3.45, y(1.2), 3.2, y(1.63))
        ..cubicTo(3.75, y(1.62), 4.05, y(1.35), 4.4, y(.96))
        ..cubicTo(4.0, y(1.02), 3.9, y(.82), 3.5, y(.62))
        ..close(),
      _p(_violeta),
    )
    ..drawPath(
      Path()
        ..moveTo(3.62, y(1.42))
        ..cubicTo(3.75, y(1.1), 4.1, y(.98), 4.4, y(.58)),
      _raya(0xffc04a90, .05),
    );
  // Las ventanas: una sola faja negra con los vidrios.
  final faja = Path()
    ..moveTo(.22, y(1.62))
    ..lineTo(.52, y(2.44))
    ..lineTo(w - .42, y(2.58))
    ..quadraticBezierTo(w - .36, y(2.50), w - .40, y(2.10))
    ..lineTo(w - .66, y(1.66))
    ..close();
  c
    ..drawPath(faja, _p(0xff17181b))
    ..save()
    ..clipPath(faja);
  const cortes = [.30, 1.12, 2.12, 3.12, 4.14, 5.18, 6.22, 7.20];
  for (var i = 0; i + 1 < cortes.length; i++) {
    final a = cortes[i] + .06, b = cortes[i + 1] - .02, alta = y(2.50), media = y(1.98);
    final arriba = _b(a, alta, b, media - .03), abajo = _b(a, media + .02, b, y(1.68));
    c
      ..drawRect(arriba, _baja(arriba, const [0xff7890a8, 0xff566676, 0xff3c4450]))
      ..drawRect(abajo, _baja(abajo, const [0xff4c5660, 0xff2a3036]))
      ..drawLine(Offset((a + b) / 2, alta), Offset((a + b) / 2, media), _raya(0xff141518, .035))
      // Lo que se refleja: nubes arriba y matas abajo.
      ..save()
      ..clipRect(arriba);
    for (var k = 0; k < 4; k++) {
      c.drawOval(Rect.fromCenter(center: Offset(_r(a, b), _r(alta, media)), width: _r(.2, .7), height: _r(.08, .2)), _p(0x55c8d4e0, .05));
    }
    c
      ..drawPath(_poli([(a, alta), (a + .2, alta), (a + .02, media), (a, media)]), _p(0x28ffffff))
      ..restore()
      ..save()
      ..clipRect(abajo);
    for (var k = 0; k < 12; k++) {
      c.drawCircle(Offset(_r(a, b), abajo.bottom - _r(0, .12)), _r(.03, .08), _p(0x77202a20));
    }
    c.restore();
  }
  // Las uniones de la carrocería y el brillo del techo.
  final canto = _b(w - .10, 0, w, h);
  c
    ..restore()
    ..drawLine(Offset(.3, y(1.50)), Offset(w, y(1.52)), _raya(0x33504a50, .012))
    ..drawLine(Offset(.8, y(2.70)), Offset(w - .2, y(2.77)), _raya(0x88ffffff, .05))
    ..drawRect(canto, _cruza(canto, const [0x00303040, 0x44303040]))
    ..drawPath(_poli([(.44, y(2.60)), (1.15, y(2.66)), (1.0, y(2.42)), (.5, y(2.42))]), _p(0xffb23a80))
    ..restore();
  for (final (x, t) in const [(1.02, .40), (5.28, .43)]) {
    final o = Offset(x, y(.42));
    // El arco, la llanta y el rin crema.
    c
      ..drawArc(Rect.fromCircle(center: o, radius: t + .12), pi, pi, true, _p(0xff120e12))
      ..drawArc(Rect.fromCircle(center: o, radius: t + .14), pi, pi, false, _raya(0xffc0508e, .07))
      ..drawCircle(o, t, _p(0xff18181a))
      ..drawCircle(o, t - .05, _raya(0xff3a3a3c, .02))
      ..drawCircle(o, t * .56, _p(0xffd6cebc))
      ..drawCircle(o, t * .56, _raya(0xff8a8272, .025))
      ..drawCircle(o, t * .22, _p(0xff57524a));
    for (var i = 0; i < 8; i++) {
      final a = i * pi / 4;
      c.drawCircle(o + Offset(cos(a), sin(a)) * t * .40, .022, _p(0xff6c665a));
    }
    c.drawRect(_b(x + t + .04, y(.48), x + t + .50, y(.10)), _p(0xff1a1a1c));
    _letra(c, 'SIEMPRE', Offset(x + t + .27, y(.33)), .085, 0xffc8c8c8);
    _letra(c, 'CONTIGO', Offset(x + t + .27, y(.22)), .085, 0xffc8c8c8);
  }
  // El espejo y las luces del techo.
  c
    ..drawLine(Offset(.36, y(2.42)), Offset(.10, y(2.30)), _raya(0xff1a1a1c, .04))
    ..drawRRect(RRect.fromRectAndRadius(_b(.02, y(2.34), .16, y(1.92)), const Radius.circular(.04)), _p(0xff1a1a1c));
  for (final x in [w - .5, w - .2]) {
    c.drawRRect(RRect.fromRectAndRadius(_b(x, y(2.92), x + .12, y(2.82)), const Radius.circular(.04)), _p(0xffb8322c));
  }
}

void _vBusAtras(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final cuerpo = Path()
    ..moveTo(.0, y(.34))
    ..lineTo(.0, y(2.55))
    ..quadraticBezierTo(.02, y(2.80), .24, y(2.82))
    ..quadraticBezierTo(w / 2, y(2.90), w - .24, y(2.82))
    ..quadraticBezierTo(w - .02, y(2.80), w, y(2.55))
    ..lineTo(w, y(.34))
    ..quadraticBezierTo(w / 2, y(.26), .0, y(.34))
    ..close();
  for (final x in const [.14, 1.72]) {
    c.drawRRect(RRect.fromRectAndRadius(_b(x, y(.6), x + .34, h), const Radius.circular(.05)), _p(0xff141416));
  }
  for (final (x, k) in const [(.36, 0xffc03028), (.72, 0xffc03028), (1.08, 0xffd8d4cc), (1.44, 0xffc03028), (1.78, 0xffc03028)]) {
    final z = _b(x, y(2.94), x + .10, y(2.83));
    c.drawRRect(RRect.fromRectAndRadius(z, const Radius.circular(.04)), _cruza(z, [_tono(k, 1.2), _tono(k, .7)]));
  }
  c
    ..save()
    ..clipPath(cuerpo)
    ..drawRect(_b(0, 0, w, h), _baja(_b(0, y(2.9), w, y(1.2)), const [0xfff6f4f1, _blancoBus, 0xffd0cccb]));
  // La ola de atrás.
  final ola = Path()
    ..moveTo(-.1, y(1.28))
    ..cubicTo(.45, y(1.30), .62, y(1.60), w / 2, y(1.62))
    ..cubicTo(w - .62, y(1.60), w - .45, y(1.28), w + .1, y(1.18));
  final tinto = Path.from(ola)
    ..lineTo(w + .1, h)
    ..lineTo(-.1, h)
    ..close();
  c
    ..drawPath(tinto, _baja(_b(0, y(1.6), w, y(.3)), const [0xffa63276, _morado, 0xff7c2054, 0xff5c163e]))
    ..drawPath(ola.shift(const Offset(0, -.04)), _raya(0xffa8a4b0, .15))
    ..drawPath(ola, _raya(_violeta, .14));
  // El vidrio, con el cielo reflejado.
  final vidrio = RRect.fromRectAndRadius(_b(.24, y(2.62), w - .24, y(1.80)), const Radius.circular(.10));
  c
    ..drawRRect(vidrio.inflate(.03), _p(0xff121315))
    ..drawRRect(vidrio, _baja(vidrio.outerRect, const [0xff343e4c, 0xff46505c, 0xff23282e]))
    ..save()
    ..clipRRect(vidrio);
  for (var i = 0; i < 26; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(_r(.2, w - .2), _r(y(2.6), y(1.95))), width: _r(.2, .8), height: _r(.05, .2)), _p(_azar.nextBool() ? 0x44a8b4c0 : 0x44202830, .05));
  }
  c
    ..restore()
    ..drawLine(Offset(.10, y(.78)), Offset(w - .10, y(.78)), _raya(0x55300c20, .02))
    ..drawLine(Offset(.10, y(.62)), Offset(w - .10, y(.62)), _raya(0x66d880b0, .02))
    ..drawRect(_b(0, y(.60), w, y(.28)), _p(0x22200818));
  // El emblema del pájaro, en relieve.
  final ave = _poli([(.84, y(1.36)), (1.04, y(1.42)), (1.16, y(1.42)), (1.36, y(1.36)), (1.16, y(1.35)), (1.22, y(1.22)), (1.10, y(1.29)), (.98, y(1.22)), (1.04, y(1.35))]);
  c
    ..drawPath(ave.shift(const Offset(.012, .014)), _raya(0x88400c28, .016))
    ..drawPath(ave, _raya(0xffc45a96, .014));
  for (final x in const [.12, 1.72]) {
    final z = _b(x, y(1.02), x + .36, y(.86));
    c.drawRect(z.inflate(.02), _p(0xff8a8488));
    for (final (i, k) in (x < 1 ? const [0xffc8c8c8, 0xffc8281e, 0xffe08a28] : const [0xffe08a28, 0xffc8281e, 0xffc8c8c8]).indexed) {
      c.drawRect(_b(x + i * .12 + .008, z.top, x + (i + 1) * .12 - .008, z.bottom), _p(k));
      for (var p = 0; p < 12; p++) {
        c.drawCircle(Offset(x + i * .12 + .022 + (p % 4) * .025, z.top + .03 + (p ~/ 4) * .05), .007, _p(0x66ffffff));
      }
    }
  }
  // La placa es inventada.
  c
    ..drawRect(_b(.84, y(1.04), 1.36, y(.80)), _p(0xff701c4c))
    ..drawRect(_b(.92, y(1.01), 1.28, y(.83)), _p(0xffc8ccca));
  _letra(c, 'RIVAS', Offset(1.10, y(.92)), .11, 0xff2c3440);
  final a = _b(0, 0, .12, h), b = _b(w - .12, 0, w, h);
  c
    ..drawRect(a, _cruza(a, const [0x44302838, 0x00302838]))
    ..drawRect(b, _cruza(b, const [0x00302838, 0x44302838]))
    ..restore();
}

void _vSombra(Canvas c, double w, double h) => c.drawRRect(RRect.fromRectAndRadius(_b(.35, .35, w - .35, h - .25), const Radius.circular(.2)), _p(0xd0080809, .16));

// --- A la izquierda de la casa gris (fotos 2, 3 y 10) ------------------------------------------------

/// La casita con su techo de tejas y, más allá, el techo plano con el tanque azul.
void _vBajita(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final plana = _b(0, y(2.75), 3.1, h), casa = _b(3.1, y(2.55), w, h);
  c
    ..drawRect(plana, _baja(plana, const [0xffb8ccc2, 0xffe4e6de, 0xffc4ccc4]))
    ..drawRect(_b(0, y(2.78), 3.2, y(2.48)), _p(0xff707a7c));
  _manchas(c, _b(0, y(2.78), 3.2, y(2.4)), 16, 0xff20282c, .3, alfa: .4);
  // La reja blanca con su cenefa.
  final reja = _b(.4, y(2.1), 2.7, y(.35));
  c.drawRect(reja, _p(0xff3c4644));
  _reja(c, reja, .13, 0xffe6e8e4, .03);
  for (var x = reja.left; x < reja.right - .1; x += .23) {
    c.drawOval(_b(x, y(1.35), x + .23, y(1.05)), _raya(0xffe6e8e4, .02));
  }
  c.drawRect(casa, _baja(casa, const [0xffc0762c, 0xffd08838, 0xffb4663c]));
  _manchas(c, casa, 26, 0xff5c3418, .5);
  _cana(c, _b(3.0, 0, w, .30), .17, const [0xff7a3c28, 0xffc87c50, 0xff642e20]);
  _sombra(c, _b(3.1, .30, w, .75), .6);
  _ventana(c, _b(4.9, y(1.95), 6.0, y(1.0)), 0xffd8c4a0, 0xff2c3034, reja: 0xff23211f);
  c
    ..drawRect(_b(3.6, y(2.0), 4.4, h), _p(0xff4c2c20))
    ..drawRect(_b(3.68, y(1.92), 4.32, y(1.1)), _raya(0xff6c4230, .03))
    // El murito del medidor.
    ..drawRect(_b(6.75, y(.95), w, h), _p(0xffb8684a))
    ..drawRect(_b(6.75, y(.97), w, y(.92)), _p(0xffd08c68))
    ..drawRect(_b(6.95, y(.82), 7.25, y(.40)), _p(0xff9a9c98))
    ..drawOval(_b(7.02, y(.75), 7.18, y(.58)), _p(0xff40443f))
    // El tubo crema que recorre el techo.
    ..drawLine(const Offset(3.2, .10), Offset(w, .24), _raya(0xff8c8468, .10))
    ..drawLine(const Offset(3.2, .085), Offset(w, .225), _raya(0xffdcd4b0, .05));
  _pie(c, w, h, .22);
}

/// La pared de bloques del segundo piso, con las columnas de concreto.
void _vLadrillo(Canvas c, double w, double h) {
  _ladrillos(c, _caja(0, 1.2, w, h), 0xff8a7c6c, 0xff6c6054, w: .42, h: .2);
  _ladrillos(c, _caja(0, .3, w, 1.5), 0xffc2532e, 0xff8c4a34, w: .34, h: .2);
  _manchas(c, _b(0, 0, w, h), 40, 0xff3c2c28, .6);
  for (final x in const [.0, 2.6, 5.3, 7.75]) {
    c.drawRect(_b(x, .1, x + .25, h), _p(0xff8a8274));
  }
  c.drawRect(_b(0, .08, w, .36), _p(0xff6c675e));
  _chorreras(c, 0, w, .1, .9, 30, 0xff24211f);
}

void _vTanque(Canvas c, double w, double h) {
  final z = _b(.10, .22, w - .10, h);
  c
    ..drawPath(_poli([(.06, .20), (w - .06, .20), (w - .18, h), (.18, h)]), _cruza(z, const [0xff1c5c96, 0xff3f90cc, 0xff64aee0, 0xff2b74b0, 0xff174a7c]))
    ..drawOval(_b(.03, .02, w - .03, .38), _p(0xff2a6ca4))
    ..drawOval(_b(.16, .0, w - .16, .24), _p(0xff5a9cd0));
  for (final y in const [.50, .78, 1.02]) {
    c.drawLine(Offset(.14, y), Offset(w - .14, y), _raya(0x66103c64, .03));
  }
}

/// El edificio sin terminar: abajo verde menta con el carro guardado; arriba, columnas y balaustres.
void _vMenta(Canvas c, double w, double h) {
  double y(double a) => h - a;
  // Arriba: el techo en tres saltos, y el fondo de bloques en sombra.
  c
    ..save()
    ..clipPath(_poli([(0, y(4.75)), (1.8, y(5.05)), (1.8, y(5.25)), (3.7, y(5.45)), (3.7, y(5.62)), (w, y(5.75)), (w, y(2.8)), (0, y(2.8))]));
  _ladrillos(c, _caja(0, 0, w, y(2.8)), 0xff80705e, 0xff645848, w: .40, h: .2);
  c
    ..drawRect(_b(0, 0, w, y(2.8)), _p(0x55302418))
    ..drawRect(_b(.5, y(4.3), 1.5, y(2.8)), _p(0xff241e1a))
    ..drawRect(_b(2.4, y(4.5), 3.3, y(2.8)), _p(0xff2c2420))
    ..drawRect(_b(4.2, y(4.6), 5.0, y(3.5)), _p(0xff2c2420))
    ..restore();
  for (final (a, b, ya, yb) in const [(-.1, 1.95, 4.75, 5.05), (1.7, 3.85, 5.25, 5.45), (3.6, 5.6, 5.62, 5.75)]) {
    c
      ..drawLine(Offset(a, y(ya - .12)), Offset(b, y(yb - .12)), _raya(0xffa8905c, .16))
      ..drawLine(Offset(a, y(ya)), Offset(b, y(yb)), _raya(0xff4c443c, .10));
  }
  for (final (x, t) in const [(.05, 4.65), (1.72, 5.0), (3.62, 5.35), (5.2, 5.6)]) {
    final z = _b(x, y(t), x + .22, y(2.8));
    c.drawRect(z, _cruza(z, const [0xff8a7a58, 0xffc4ae78, 0xff8c7c5c]));
  }
  _balaustres(c, _b(.28, y(3.55), 1.70, y(2.95)), 8, 0xffd8c894);
  c
    ..drawRect(_b(.2, y(3.64), 1.75, y(3.54)), _p(0xffc8b684))
    // La losa, con su humedad, y la planta baja.
    ..drawRect(_b(0, y(2.95), w, y(2.55)), _p(0xff8a8878));
  _chorreras(c, 0, w, y(2.95), .45, 40, 0xff202420);
  final bajo = _b(0, y(2.55), w, h), garaje = _b(.7, y(2.25), 3.5, h), reja = _b(3.8, y(2.2), w - .2, y(.15));
  c
    ..drawRect(bajo, _baja(bajo, const [0xff9cc8b4, 0xffb4dcc8, 0xff90b8a6]))
    ..drawRect(garaje, _baja(garaje, const [0xff3c3a30, 0xff6c6650, 0xff4a4438]))
    // El carro oscuro, de frente, detrás de la columna.
    ..drawRRect(RRect.fromRectAndRadius(_b(.8, y(.95), 3.2, y(.25)), const Radius.circular(.2)), _p(0xff14211f))
    ..drawPath(_poli([(1.15, y(.92)), (1.45, y(1.4)), (2.7, y(1.4)), (2.95, y(.92))]), _p(0xff1e2c2c))
    ..drawRect(_b(1.95, y(2.3), 2.2, h), _p(0xffa8d2be))
    ..drawRect(reja, _p(0xff55605a));
  _reja(c, reja, .13, 0xfff0f0ea, .035);
  _pie(c, w, h, .2);
}

void _vAmarilla(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final r = _poli([(0, y(2.3)), (w * .55, y(3.3)), (w, y(2.5)), (w, h), (0, h)]);
  c
    ..drawPath(r, _baja(_b(0, 0, w, h), const [0xffe8dca4, 0xfff0e6b8, 0xffc8bc90]))
    ..save()
    ..clipPath(r);
  _manchas(c, _b(0, 0, w, h), 30, 0xff8c8054, .6);
  for (final x in const [1.0, 5.8]) {
    _ventana(c, _b(x, y(1.9), x + 1.1, y(.95)), 0xfff4f0dc, 0xff48504c, reja: 0xfff0ecd8, paso: .16);
  }
  c.drawRect(_b(3.5, y(2.05), 4.4, h), _p(0xffb8b4a0));
  _pie(c, w, h, .25);
  c.restore();
  _filo(c, Offset(0, y(2.32)), Offset(w * .55, y(3.32)), .10, 0xffa8583c);
  _filo(c, Offset(w * .55, y(3.32)), Offset(w, y(2.5)), .10, 0xffa8583c);
}

/// El final de la calle por el lado del bus: el paredón de bloques y el galpón.
void _vFinIzq(Canvas c, double w, double h) {
  double y(double a) => h - a;
  _follaje(c, Offset(17.5, y(3.4)), 5, 3.6, 0xff4c6a38, 900, .32);
  c
    ..save()
    ..clipPath(_poli([(2.5, y(3.9)), (9.5, y(5.0)), (16, y(3.9)), (16, h), (2.5, h)]));
  _ladrillos(c, _caja(2, 0, 17, h), 0xff9a8c74, 0xff7c705c, w: .42, h: .21);
  c
    ..drawRect(_b(3.2, y(4.1), 7.4, y(2.9)), _p(0xff1e1b1a))
    ..restore();
  _barrotes(c, _b(3.2, y(3.5), 7.4, y(2.9)), .2, 0xff6c5a50, .03);
  c
    ..drawLine(Offset(2.2, y(3.9)), Offset(9.5, y(5.05)), _raya(0xff6c5044, .16))
    ..drawLine(Offset(9.5, y(5.05)), Offset(16.4, y(3.9)), _raya(0xff6c5044, .16));
  _ladrillos(c, _caja(0, y(2.6), 17, h), 0xffa8a69c, 0xff77756c, w: .42, h: .21);
  c.drawRect(_b(17, y(2.5), w, h), _p(0xffa09680));
  final muro = _b(0, y(2.6), w, h);
  _manchas(c, muro, 60, 0xff2c2a24, .9, alfa: .35);
  _manchas(c, muro, 30, 0xffd8d6cc, .7, alfa: .3);
  _chorreras(c, 0, w, y(2.6), 1.6, 70, 0xff24221e);
  // Un tanque, arena y monte.
  c
    ..drawOval(_b(5.4, y(.8), 7.4, y(-.1)), _p(0xff2c6490))
    ..drawOval(_b(5.4, y(.95), 7.4, y(.55)), _p(0xff4888b4))
    ..drawOval(_b(7.0, y(.45), 9.6, y(-.4)), _p(0xffa88858, .08));
  _follaje(c, Offset(17, y(.2)), 6, .9, 0xff5c7c3c, 500, .18);
  _follaje(c, Offset(2, y(.2)), 4, .9, 0xff547438, 300, .18);
  _pie(c, w, h, .4);
}

// --- A la derecha (fotos 5 y 6) -----------------------------------------------------------------------

void _vBlanca(Canvas c, double w, double h) {
  double y(double a) => h - a;
  c
    ..save()
    ..clipPath(_poli([(0, y(2.35)), (4.75, y(3.72)), (w, y(3.2)), (w, h), (0, h)]))
    ..drawRect(_b(0, 0, w, h), _baja(_b(0, 0, w, h), const [0xfff4e8d0, 0xfff2ead8, 0xffe4dac8]));
  _manchas(c, _b(0, 0, w, h), 34, 0xffc0aa8a, .6);
  // La parte de la sombra de enfrente.
  c
    ..drawPath(_poli([(0, y(1.25)), (w, y(.85)), (w, h), (0, h)]), _p(0x2a404860, .05))
    ..drawLine(Offset(4.75, y(3.7)), Offset(4.75, y(2.4)), _raya(0x44887860, .02));
  // El aire acondicionado en su jaula amarilla y los avisos.
  _ventana(c, _b(.12, y(1.75), 1.05, y(1.0)), 0xffe8dcb0, 0xff70683c);
  c
    ..drawRect(_b(.2, y(1.72), .75, y(1.30)), _p(0xffa89858))
    ..drawRect(_b(.2, y(1.72), .75, y(1.66)), _p(0xff6c6040));
  _reja(c, _b(.10, y(1.78), 1.08, y(.95)), .10, 0xffe4d48c, .022);
  c
    ..drawRect(_b(1.18, y(1.58), 1.36, y(1.30)), _p(0xffd84a40))
    ..drawRect(_b(1.18, y(1.48), 1.36, y(1.40)), _p(0xfff4ece4))
    ..drawRect(_b(1.18, y(1.28), 1.36, y(1.10)), _p(0xfff0d42c));
  _letra(c, 'AQUÍ', Offset(1.27, y(1.17)), .07, 0xff2a2a20);
  // La lámpara, la puerta blanca y la de reja con su corona.
  c
    ..drawLine(Offset(1.24, y(2.16)), Offset(1.34, y(2.22)), _raya(0xffa8a494, .05))
    ..drawOval(_b(1.30, y(2.30), 1.46, y(2.18)), _p(0xffc8c4b4))
    ..drawRect(_b(1.50, y(1.96), 2.36, y(.12)), _p(0xffd0c8b4))
    ..drawRect(_b(1.55, y(1.92), 2.32, y(.12)), _p(0xfff6f2e8));
  for (final (a, b) in const [(1.80, 1.48), (1.38, .82), (.72, .24)]) {
    for (final x in const [1.64, 1.98]) {
      c.drawRRect(RRect.fromRectAndRadius(_b(x, y(a), x + .26, y(b)), const Radius.circular(.02)), _raya(0xffc8c0ac, .018));
    }
  }
  c.drawCircle(Offset(1.62, y(.98)), .03, _p(0xffa89050));
  final rp = _b(2.40, y(1.94), 3.28, y(.12));
  c.drawRect(rp, _p(0xffc8bfae));
  _reja(c, rp.deflate(.05), .10, 0xfffaf8f2, .026);
  c
    ..drawRect(rp, _raya(0xfff4f0e8, .06))
    ..drawRect(_b(2.44, y(1.06), 3.24, y(.96)), _p(0xfff4f0e8))
    ..drawCircle(Offset(2.84, y(1.46)), .15, _raya(0xff5a1c1c, .09))
    ..drawCircle(Offset(2.84, y(1.32)), .07, _p(0xffa02c28))
    ..drawCircle(Offset(2.78, y(1.58)), .03, _p(0xffe8e0d0));
  _ventana(c, _b(3.42, y(1.78), 4.42, y(1.02)), 0xfff0e8d8, 0xff5c4c48, reja: 0xfff0ebe0, paso: .12);
  _pie(c, w, h, .14);
  c.restore();
  _filo(c, Offset(0, y(2.40)), Offset(4.75, y(3.76)), .11, 0xff9aa4b0);
  c
    ..drawLine(Offset(4.75, y(3.76)), Offset(w, y(3.22)), _raya(0xffe8dcc4, .16))
    ..drawLine(Offset(4.70, y(3.83)), Offset(w, y(3.30)), _raya(0xff8c8478, .05));
}

/// La casa amarillenta que asoma por detrás, con su techo de lámina.
void _vAtras(Canvas c, double w, double h) {
  final r = _b(.2, .35, w - .6, h);
  c.drawRect(r, _baja(r, const [0xffb89a60, 0xffd0b478]));
  _manchas(c, r, 20, 0xff604828, .5);
  c
    ..drawRect(_b(.8, .75, 3.8, 1.35), _p(0xff4a2c24))
    ..drawPath(_poli([(0, .16), (w - .2, .26), (w, .42), (0, .38)]), _p(0xff66686a));
  _barrotes(c, _b(.8, .75, 3.8, 1.35), .16, 0xff8a5a44, .03);
}

void _vMuroBlanco(Canvas c, double w, double h) {
  final z = _b(0, 0, w, h);
  c.drawRect(z, _baja(z, const [0xffe6dfd6, 0xfff0e9e0, 0xffd8d0c6]));
  _manchas(c, z, 26, 0xffa89c90, .5);
  _grieta(c, Offset(_r(.4, 1.2), 0), 1.5, 1.4, .010, 0x66948a80);
  c.drawRect(_b(0, 0, w, .06), _p(0xff3c3a3a));
  _chorreras(c, 0, w, .05, .5, 14, 0xff6c645c);
  _pie(c, w, h, .25);
}

void _vCarport(Canvas c, double w, double h) {
  double y(double a) => h - a;
  final z = _b(0, y(2.85), w, h);
  c.drawRect(z, _baja(z, const [0xffd8cdb8, 0xffe8dfcc, 0xffcabfaa]));
  _manchas(c, z, 26, 0xff8c8068, .5);
  _sombra(c, _b(0, y(2.80), w, y(2.45)), .5);
  _pie(c, w, h, .2);
  _hueco(c, _caja(.28, y(2.45), 2.75, h));
  _hueco(c, _caja(3.20, y(2.45), 4.70, y(1.0)));
  // La ropa tendida adentro.
  for (var i = 0; i < 6; i++) {
    final x = .5 + i * .36;
    c.drawPath(_poli([(x, y(1.95)), (x + .26, y(1.95)), (x + .24, y(1.25)), (x + .14, y(1.5)), (x + .03, y(1.25))]), _p(_tono(0xff303844, _r(.7, 1.5))));
  }
  c
    ..drawLine(Offset(.28, y(1.96)), Offset(2.75, y(1.98)), _raya(0xff8a8478, .012))
    ..drawRect(_b(0, 0, w, y(2.80)), _p(0xff3c3836));
}

/// La cuadra que sigue hacia +x: rejas oscuras, celosías y casas de colores apagados.
void _vHileraA(Canvas c, double w, double h) {
  double y(double a) => h - a;
  const casas = [(.0, 4.4, 0xffcfc6b2, 2.9), (4.4, 8.0, 0xffbcae90, 2.8), (8.0, 12.2, 0xff4c9c90, 2.75), (12.2, 17.2, 0xffe0dace, 3.0), (17.2, 22.0, 0xffc4a27c, 2.85)];
  for (final (i, (a, b, k, t)) in casas.indexed) {
    final z = _b(a, y(t), b, h), p = _b(a + .35, y(2.3), a + 1.9, y(.06)), v = _b(a + 2.35, y(2.05), b - .4, y(.95));
    c.drawRect(z, _baja(z, [_tono(k, .85), k, _tono(k, .8)]));
    _manchas(c, z, 16, 0xff4c4438, .5);
    c.drawRect(p, _p(0xff2a2e32));
    _reja(c, p, .12, i.isEven ? 0xff50565a : 0xffd8d4c8, .03);
    if (i.isEven) c.drawRect(_b(p.left, y(.95), p.right, p.bottom), _p(0xff565e64));
    if (i == 1) {
      // La celosía.
      c
        ..drawRect(v, _p(0xff5c564a))
        ..save()
        ..clipRect(v);
      for (var x = v.left; x < v.right; x += .18) {
        for (var q = v.top; q < v.bottom; q += .18) {
          c.drawCircle(Offset(x + .09, q + .09), .075, _raya(0xfff0ece0, .03));
        }
      }
      c.restore();
    } else {
      _ventana(c, v, 0xffe8e4d8, 0xff30363a, reja: i == 2 ? 0xff20282a : 0xffe0dcd0, paso: .13);
    }
    _ceramica(c, _caja(a + 2.2, y(.8), b - .25, h), .2, i.isEven ? 0xffa08468 : _tono(k, .9), 0xff6c5c48);
    c
      ..drawRect(_b(a - .05, y(t + .14), b + .05, y(t - .04)), _p(i.isOdd ? 0xff6e4a3c : 0xff55585c))
      ..drawRect(_b(a - .05, y(t + .14), b + .05, y(t + .10)), _p(0xffb4aca0));
    _sombra(c, _b(a, y(t - .04), b, y(t - .5)), .5);
  }
  _pie(c, w, h, .2);
}

/// La otra punta: el paredón con techo de zinc rojo y la casa de bloques rojos.
void _vFinDer(Canvas c, double w, double h) {
  double y(double a) => h - a;
  _follaje(c, Offset(7, y(3.6)), 7, 2.6, 0xff48683a, 900, .3);
  _follaje(c, Offset(20, y(3.4)), 6, 2.6, 0xff547440, 800, .3);
  // La palma.
  final o = Offset(11.5, y(4.3));
  c.drawLine(Offset(11.4, y(2.8)), o, _raya(0xff6c5c48, .16));
  for (var i = 0; i < 12; i++) {
    final a = i / 12 * 2 * pi;
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy)
        ..quadraticBezierTo(o.dx + cos(a) * .7, o.dy + sin(a) * .5 - .35, o.dx + cos(a) * 1.25, o.dy + sin(a) * .7 + .12),
      _raya(i.isEven ? 0xff4a6a38 : 0xff688648, .10),
    );
  }
  _ladrillos(c, _caja(12.6, y(4.2), 16.2, y(2.6)), 0xffc8542c, 0xff8c4830, w: .34, h: .2);
  c.drawRect(_b(12.6, y(4.28), 16.2, y(4.1)), _p(0xff9a9084));
  final zinc = _b(3.5, y(3.4), 15.5, y(2.35));
  c.drawRect(zinc, _baja(zinc, const [0xff6c342c, 0xff8c4438, 0xff5c2c26]));
  for (var x = zinc.left; x < zinc.right; x += .22) {
    c.drawLine(Offset(x, zinc.top), Offset(x, zinc.bottom), _raya(0x55301410, .05));
  }
  _ladrillos(c, _caja(0, y(2.4), w, h), 0xffb09c78, 0xff8c7c60, w: .42, h: .21);
  _manchas(c, _b(0, y(2.4), w, h), 50, 0xff54442c, .8, alfa: .3);
  for (var x = 0.0; x < w; x += 4) {
    c.drawRect(_b(x, y(2.45), x + .25, h), _p(0xff988868));
  }
  _pie(c, w, h, .4);
}
