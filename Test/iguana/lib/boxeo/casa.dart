/// La Casa: cómo se ve. Las medidas salen de casa_mapa.dart; aquí van los dibujos, qué cara lleva cada uno y el
/// árbol que las ordena: como se camina por dentro y por fuera, no hay un orden fijo de atrás hacia adelante.
part of 'calle.dart';

/// Al cambiar algo hay que volver a hornear. Las que empiezan por hv y hp son las de Vista Hermosa y La Placa,
/// con menos detalle.
final _zonasCasa = _acomodar([
  // La fachada.
  Zona('hFachada', cxDerF - cxIzqF, 3.71, 92),
  Zona('hVidrio', cxDerF - cxIzqF, 1.25, 80),
  Zona('hMarcos', cxDerF - cxIzqF, 1.25, 70),
  Zona('hBarriga', cxDerF - cxIzqF, 1.62, 92),
  Zona('hRejaPorche', 2.55, 1.0, 100),
  Zona('hPanel', .99, 1.98, 100),
  // El garage.
  Zona('hEstuco', 2.4, 2.6, 80),
  Zona('hFondoG', cxDer - cxPuerta, 2.6, 100),
  Zona('hPorche', cxPuerta - cxIzq, 2.6, 80),
  Zona('hBaldosa', 2.4, 2.4, 100),
  Zona('hMosaico', 1.3, 1.3, 110),
  Zona('hMadera', 2.4, 2.4, 80),
  Zona('hPuerta', 1.0, 2.15, 130),
  Zona('hAire', .86, .73, 170),
  Zona('hManguera', 2.0, .95, 110),
  Zona('hBombillo', .16, .26, 120),
  // La escalera.
  Zona('hMuroEsc', czEsc1 - czDentro, 5.2, 74),
  Zona('hEscalon', 1.23, .31, 110),
  Zona('hBaranda', 2.6, 2.13, 110),
  Zona('hPuertaEsc', .95, 2.0, 120),
  Zona('hNegro', .5, .5, 40),
  // El primer piso.
  Zona('hTurquesa', cxMed0 - cxIzq, 2.4, 110),
  Zona('hMarmol', czTurq0 - czDentro, 2.4, 100),
  Zona('hAmarillo', 3.2, .9, 80),
  Zona('hRosa', 2.4, 2.2, 74),
  Zona('hMagenta', czEsc1 - czDentro, .9, 80),
  Zona('hCemento', 3.2, 3.2, 84),
  Zona('hSol', 1.5, 1.1, 60),
  Zona('hTechoS', 3.2, 2.2, 90),
  Zona('hTechoP', 1.23, 1.6, 90),
  Zona('hRejaP', 2.05, 1.17, 90),
  Zona('hPorton', .92, 2.05, 100),
  Zona('hRosaBajo', 2.05, .9, 74),
  Zona('hRojo', .4, .4, 40),
  // El patio.
  Zona('hPatio', czAtras0 - czTurq1, cxMed0 - cxIzq, 84),
  Zona('hTras', cxMed0 - cxIzq, 2.75, 84),
  Zona('hMuroPlaca', 3.25, 2.3, 100),
  Zona('hMuroNegro', 2.05, 1.05, 80),
  Zona('hBeige', 4.7, 3.5, 70),
  Zona('hBorde', 2.7, .20, 90),
  Zona('hGrisPlano', 1, 1, 40),
  // El lavadero, por ahora solo a través de la reja.
  Zona('hLavadero', cxDer + .75, 2.1, 84),
  Zona('hCeleste', 2, 2.1, 50),
  // La placa y los techos.
  Zona('hpTecho', 8.2, 8.6, 70),
  Zona('hpLamina', 7.7, 8.8, 44),
  Zona('hpPlateado', 4.4, 6.6, 36),
  Zona('hpTeja', 5.4, 4.6, 44),
  Zona('hpTejaGris', 4.8, 3.8, 40),
  Zona('hpAire', 1.25, 1.0, 120),
  Zona('hpChimenea', .76, .60, 110),
  Zona('hpCabillas', .5, .6, 90),
  Zona('hpTubo', .5, .62, 90),
  // Lo de lejos.
  Zona('hpPuebloA', 23, 4.8, 36),
  Zona('hpPuebloB', 23, 4.8, 36),
  Zona('hpPinos', 27, 12, 26),
  Zona('hpMango', 9, 11, 46),
  Zona('hpMangoMata', 9, 8.6, 44),
  Zona('hpMangoFondo', 11, 12, 26),
  Zona('hpLejos', 40, 7, 16),
  Zona('hpTierra', 14, 14, 16),
  Zona('hpCielo', 100, 18, 10),
  // La calle.
  Zona('hvNaranja', cxIzqF - cxCalle0, 3.1, 72),
  Zona('hvMedidor', .8, 1.11, 76),
  Zona('hvLetrero', .80, 1.12, 150),
  Zona('hvLadrillo', 8, 3.1, 36),
  Zona('hvMenta', 5.5, 5.8, 44),
  Zona('hvAmarilla', 8.5, 3.5, 36),
  Zona('hvFinIzq', 24, 5.4, 22),
  Zona('hvFinDer', 24, 5.4, 22),
  Zona('hvBlanca', 6.1, 3.9, 76),
  Zona('hvMuroBlanco', 3.2, 2.9, 50),
  Zona('hvCarport', 5, 3, 60),
  Zona('hvHileraA', 22, 3.4, 34),
  Zona('hvPorton', 7.6, 3.1, 84),
  Zona('hvAzulFondo', 7.6, 2.9, 40),
  Zona('hvAzul', 9.4, 3.7, 60),
  Zona('hvCrema', 4.6, 2.75, 72),
  Zona('hvCremaFondo', 4.6, 2.75, 44),
  Zona('hvEsquina', 6.5, 2.7, 54),
  Zona('hvEsquinaLado', 4.5, 3.9, 50),
  Zona('hvTecho', 6.9, 4.4, 38),
  Zona('hvTurquesa', 6, 3.3, 46),
  Zona('hvHileraB', 23, 3.4, 34),
  Zona('hvRejas', 8, 3.4, 44),
  Zona('hvAsfalto', 8.6, 8.6, 60),
  Zona('hvAcera', 4.3, 2, 80),
  Zona('hvPatio', 6, 3.2, 60),
  Zona('hvBordillo', 4.3, .16, 90),
  Zona('hvBordilloAzul', 4.3, .16, 80),
  Zona('hvAlero', 7.5, .6, 60),
  Zona('hvGrisLado', 8, 4.3, 34),
  Zona('hvPoste', 1.5, 8, 40),
  Zona('hvPosteDoble', 2, 8.6, 50),
  Zona('hvMonte', .9, .32, 80),
  ..._zonasDentro,
]);

// --- Las caras -------------------------------------------------------------------------------------------

/// Una pared a lo ancho de la casa, en [z]: se ve desde la calle hacia adentro; con [atras], al revés.
_Cara _frenteEn(String q, double x0, double x1, double z, double y0, double y1, {bool atras = false, double luz = 1, bool siempre = false}) =>
    atras ? _Cara(q, V3(x1, y0, z), V3(x0, y0, z), V3(x1, y1, z), luz: luz, siempre: siempre) : _Cara(q, V3(x0, y0, z), V3(x1, y0, z), V3(x0, y1, z), luz: luz, siempre: siempre);

/// Una pared a lo largo, en [x]: se ve mirando hacia la derecha (+x) o, si no, hacia la izquierda.
_Cara _costado(String q, double x, double z0, double z1, double y0, double y1, bool haciaDer, {double luz = 1, bool siempre = false}) =>
    haciaDer ? _Cara(q, V3(x, y0, z1), V3(x, y0, z0), V3(x, y1, z1), luz: luz, siempre: siempre) : _Cara(q, V3(x, y0, z0), V3(x, y0, z1), V3(x, y1, z0), luz: luz, siempre: siempre);

/// Un techo, visto desde abajo.
_Cara _cielorraso(String q, double x0, double x1, double z0, double z1, double y, {double luz = 1}) => _Cara(q, V3(x1, y, z0), V3(x0, y, z0), V3(x1, y, z1), luz: luz);

/// Repite el dibujo a su tamaño hasta cubrir la cara, volteado uno sí y uno no: así no se notan las uniones.
List<_Cara> _tapiz(_Cara k, String q) {
  final z = _zona(q), l = k.b - k.a, m = k.d - k.a, ll = l.largo, lm = m.largo;
  return [
    for (var j = 0; j * z.alto < lm - .01; j++)
      for (var i = 0; i * z.ancho < ll - .01; i++)
        () {
          final u = min(1.0, (ll - i * z.ancho) / z.ancho), v = min(1.0, (lm - j * z.alto) / z.alto), eu = i.isOdd, ev = j.isOdd;
          final o = k.a + l * (i * z.ancho / ll) + m * (j * z.alto / lm);
          return _Cara(q, o, o + l * (u * z.ancho / ll), o + m * (v * z.alto / lm), luz: k.luz, siempre: k.siempre, u0: eu ? 1 : 0, u1: eu ? 1 - u : u, v0: ev ? 1 : 0, v1: ev ? 1 - v : v);
        }(),
  ];
}

/// Una caja: sus lados (menos el de abajo), todos con el mismo dibujo.
List<_Cara> _cajaDe(String q, double x0, double x1, double y0, double y1, double z0, double z1, {double luz = 1}) => [
  _frenteEn(q, x0, x1, z0, y0, y1, luz: luz),
  _frenteEn(q, x0, x1, z1, y0, y1, atras: true, luz: luz * .8),
  _costado(q, x0, z0, z1, y0, y1, true, luz: luz * .7),
  _costado(q, x1, z0, z1, y0, y1, false, luz: luz * .85),
  _piso(q, x0, x1, z0, z1, y1, luz: luz),
];

final List<_Cara> _carasCasa = () {
  final l = <_Cara>[];
  void t(String q, _Cara Function(String q) f) => l.addAll(_tapiz(f(q), q));
  const y0 = cyGarage, yG = cyTechoG, yA = cyAlto, ySalon = cyTechoS;

  // --- La calle ---
  for (var i = -2; i <= 3; i++) {
    l.add(_piso('hvAsfalto', i * 8.6 - 4.3, i * 8.6 + 4.3, -4.3, 4.3, 0, espejo: i.isOdd));
  }
  void aceras(double x0, double x1, bool casa, String borde) {
    final n = max(1, ((x1 - x0) / 4.3).round()), p = (x1 - x0) / n;
    for (var i = 0; i < n; i++) {
      final a = x0 + i * p, b = a + p, e = i.isOdd;
      l
        ..add(casa ? _piso('hvAcera', a, b, _borde, _frente, _acera, espejo: e) : _Cara('hvAcera', V3(b, _acera, -_borde), V3(a, _acera, -_borde), V3(b, _acera, -_frente), u0: e ? 1 : 0, u1: e ? 0 : 1))
        ..add(_pared(borde, a, b, _borde, 0, _acera, casa));
    }
  }

  aceras(-22, -.62, true, 'hvBordillo');
  aceras(2.60, 32, true, 'hvBordillo');
  aceras(-22, -4.2, false, 'hvBordilloAzul');
  aceras(-4.2, 32, false, 'hvBordillo');
  // La rampa del garage.
  l.add(_Cara('hvPatio', const V3(-.62, 0, _borde), const V3(2.60, 0, _borde), const V3(-.62, y0, _frente), u1: .55, v1: .65));

  // Las casas de este lado, con sus techos (desde la placa se ven por encima).
  void techo(String q, double x0, double x1, double za, double ya, double zb, double yb, {double luz = 1}) => t(q, (q) => za < zb ? _Cara(q, V3(x0, ya, za), V3(x1, ya, za), V3(x0, yb, zb), luz: luz) : _Cara(q, V3(x1, ya, za), V3(x0, ya, za), V3(x1, yb, zb), luz: luz));
  l
    ..add(_pared('hvAmarilla', -25, -16.5, _frente, _acera, 3.6, true))
    ..add(_pared('hvMenta', -16.5, -11, _frente, _acera, 5.9, true))
    ..add(_traves('hvLadrillo', -11, _frente, _frente + 8, 2.6, 5.7, false))
    // La casa naranja, metida hacia adentro, con su techo de lámina y la escalera al lado.
    ..add(_frenteEn('hvNaranja', cxCalle0, cxIzqF, czNaranja, _acera, 3.24))
    ..add(_piso('hvPatio', cxCalle0, cxIzqF, _frente, czNaranja, _acera + .005))
    ..add(_costado('hvMuroBlanco', cxCalle0, _frente, czNaranja, _acera, 2.6, false, luz: .82))
    ..add(_Cara('hpPlateado', const V3(-9.9, 2.66, 6.4), const V3(cxIzqF, 2.66, 6.4), const V3(-9.9, 3.0, czNaranja)))
    ..add(_Cara('hpPlateado', const V3(cxIzqF, 2.63, 6.4), const V3(-9.9, 2.63, 6.4), const V3(cxIzqF, 2.97, czNaranja), luz: .72))
    ..add(_frenteEn('hGrisPlano', -9.9, cxIzqF, 6.39, 2.57, 2.67, luz: .7, siempre: true))
    ..addAll(_cajaDe('hGrisPlano', -9.84, -9.76, _acera, 2.62, 6.6, 6.68, luz: 1.4))
    ..addAll([for (var i = 0; i < 4; i++) ..._cajaDe('hGrisPlano', -10.98, -10.1, _acera, _acera + .22 * (i + 1), 8.6 + .42 * i, czNaranja, luz: 1.05 - .04 * i)])
    ..addAll(_cajaDe('hGrisPlano', -4.95, cxIzqF - .01, _acera, 1.25, 6.35, 6.62, luz: 1.2))
    ..add(_frenteEn('hvMedidor', -4.95, cxIzqF - .01, 6.34, _acera, 1.25))
    // El letrero de la vecina, recostado de su murito.
    ..add(_Cara('hvLetrero', const V3(8.15, _acera, 6.52), const V3(8.95, _acera, 6.52), const V3(8.15, 1.22, 6.80)))
    ..add(_Cara('hNegro', const V3(8.95, _acera, 6.55), const V3(8.15, _acera, 6.55), const V3(8.95, 1.22, 6.83)))
    ..addAll(_cajaDe('dCrema', 9.02, 9.42, _acera, 1.15, 6.38, 6.72))
    ..add(_pared('hvBlanca', cxDerF, 9.6, czVecino, _acera, 4.04, true, u0: .066))
    ..add(_piso('hvPatio', cxDerF, 9.6, _frente, czVecino, _acera + .005))
    ..add(_traves('hvMuroBlanco', 9.6, _frente, czVecino, _acera, 2.95, true))
    ..add(_pared('hvCarport', 9.6, 14.6, _frente, _acera, 3.14, true))
    ..add(_frenteEn('hvMuroBlanco', 9.6, 14.6, _frente + 3, _acera, 2.9, luz: .6))
    ..add(_pared('hvHileraA', 14.6, 36.6, _frente, _acera, 3.54, true));
  techo('hpTeja', -25, -16.5, _frente, 3.5, _frente + 7, 4.4);
  techo('hpPlateado', -11, cxIzqF, czNaranja - .2, 3.05, 14, 3.35);
  techo('hpTeja', -11, cxIzqF, 14, 3.35, 22, 2.6, luz: .9);
  techo('hpTejaGris', cxDerF, 9.6, czVecino, 3.95, 15, 4.5);
  techo('hpPlateado', 9.6, 14.6, _frente, 3.0, 15, 3.5);
  techo('hpTeja', 14.6, 36.6, _frente, 3.4, _frente + 7, 4.3);
  // El techo de lámina, al lado de la placa.
  l
    ..add(_Cara('hpLamina', const V3(cxDerF, 5.36, 24.2), const V3(cxDerF, 5.36, 15.2), const V3(12.6, 5.20, 24.2)))
    ..add(_frenteEn('hvMuroBlanco', cxDerF, 12.6, 15.2, 3.2, 5.32));

  // Las de enfrente.
  l
    ..add(_pared('hvRejas', -24, -16, _frente + 2.4, _acera, 3.54, false))
    ..add(_pared('hvAzul', -13.6, -4.2, _frente + _hondo, _acera, 3.84, false))
    ..add(_Cara('hvPatio', const V3(-4.2, _acera + .004, -_frente), const V3(-24, _acera + .004, -_frente), const V3(-4.2, _acera + .004, -_frente - _hondo), luz: .95))
    ..add(_pared('hvAzulFondo', -4.2, 3.4, _frente + 3, _acera, 3.04, false))
    ..add(_traves('hvMuroBlanco', -4.2, -_frente - _hondo, -_frente, _acera, 3.04, true, luz: .85))
    ..add(_pared('hvPorton', -4.2, 3.4, _frente, _acera, 3.24, false))
    ..add(_pared('hvCremaFondo', 3.4, _callejon0, _frente + 2.6, _acera, 2.89, false))
    ..add(_pared('hvCrema', 3.4, _callejon0, _frente, _acera, 2.89, false))
    ..add(_volado('hvAlero', 3.4, _callejon0 + .3, 2.72, 2.66, .7, false, luz: .75))
    ..add(_pared('hvMuroBlanco', _callejon0, _callejon1, 13, 0, 2.6, false, luz: .75))
    ..add(_traves('hvEsquinaLado', _callejon1, -_frente - 4.5, -_frente, 0, 3.9, true))
    ..add(_pared('hvEsquina', _callejon1, 18, _frente, _acera, 2.84, false))
    ..add(_pared('hvTurquesa', 18, 24, _frente, _acera, 3.44, false))
    ..add(_pared('hvHileraB', 24, 47, _frente, _acera, 3.54, false));
  techo('hpTejaGris', -24, -13.7, -_frente - 2.4, 3.45, -16, 4.3);
  techo('hpTeja', -13.6, -4.2, -_frente - _hondo + .2, 3.70, -16.5, 4.75);
  techo('hpPlateado', -4.2, 3.4, -_frente, 3.12, -15, 3.7);
  techo('hpTeja', 3.4, _callejon0, -_frente, 2.80, -14, 3.8);
  techo('hvTecho', _callejon1 - .1, 18.2, -_frente + .3, 2.62, -_frente - 4.5, 3.9);
  techo('hpTeja', 18, 24, -_frente, 3.35, -13, 4.1);
  techo('hpTejaGris', 24, 47, -_frente, 3.45, -13, 4.2);
  l
    ..add(_traves('hvFinIzq', -26, -12, 12, 0, 5.4, false))
    ..add(_traves('hvFinDer', 40, -12, 12, 0, 5.4, true))
    ..add(_frenteEn('hvPosteDoble', 11.6, 13.6, 5.0, 0, 8.6, siempre: true))
    ..add(_costado('hvPosteDoble', 12.6, 4.0, 6.0, 0, 8.6, true, siempre: true))
    ..add(_frenteEn('hvPoste', -13.4, -11.9, 4.8, 0, 8, siempre: true))
    ..add(_costado('hvPoste', -12.65, 4.05, 5.55, 0, 8, true, siempre: true));
  for (final (x, z) in const [(-6.8, -4.2), (-2.6, -4.2), (.9, -4.2), (5.9, 4.24), (8.0, 4.24), (-7.4, 4.24), (10.2, -4.2)]) {
    l.add(_frenteEn('hvMonte', x - .45, x + .45, z, 0, .32, siempre: true));
  }

  // --- La fachada ---
  l
    ..add(_frenteEn('hFachada', cxIzqF, cxDerF, czFuera, _acera, 3.85))
    ..add(_frenteEn('hRejaPorche', -3.35, -.80, czFuera + .07, 1.10, 2.10, siempre: true))
    ..add(_frenteEn('hPanel', cxEntra1, 3.45, czFuera + .07, cyDescanso, cyEntra, siempre: true))
    ..add(_frenteEn('hNegro', cxEntra1, 3.45, czFuera + .02, y0 - .1, cyDescanso))
    ..add(_frenteEn('hVidrio', cxIzqF, cxDerF, czFuera + .06, 3.85, 5.10))
    ..add(_frenteEn('hMarcos', cxIzqF, cxDerF, czFuera + .10, 3.85, 5.10, atras: true))
    ..add(_frenteEn('hBarriga', cxIzqF, cxDerF, czFuera - .16, 3.55, 5.17, siempre: true))
    ..add(_frenteEn('hRojo', cxIzqF, cxDerF, czFuera, 5.10, cyAzotea))
    ..add(_volado('hvAlero', cxIzqF - .2, cxDerF + .2, 5.42, 5.56, .8, true))
    // Los cantos de la entrada y de la ventana.
    ..add(_piso('hGrisPlano', -3.35, -.80, czFuera, czDentro, 1.10))
    ..add(_costado('hGrisPlano', cxEntra0, czFuera, czDentro, y0, cyEntra, false, luz: .8))
    ..add(_cielorraso('hGrisPlano', cxEntra0, 3.45, czFuera, czDentro, cyEntra, luz: .6))
    ..add(_costado('hGrisPlano', 3.45, czFuera, czDentro, y0, cyEntra, true, luz: .7));
  // Por dentro.
  t('hEstuco', (q) => _frenteEn(q, cxIzq, -3.35, czDentro, y0, yG, atras: true, luz: .62));
  t('hEstuco', (q) => _frenteEn(q, -3.35, -.80, czDentro, y0, 1.10, atras: true, luz: .62));
  t('hEstuco', (q) => _frenteEn(q, -3.35, -.80, czDentro, 2.10, yG, atras: true, luz: .62));
  t('hEstuco', (q) => _frenteEn(q, -.80, cxEntra0, czDentro, y0, yG, atras: true, luz: .62));
  t('hEstuco', (q) => _frenteEn(q, cxEntra0, cxDer, czDentro, cyEntra, yG, atras: true, luz: .62));
  t('hEstuco', (q) => _frenteEn(q, 3.45, cxDer, czDentro, y0, cyEntra, atras: true, luz: .62));

  // --- El garage y el porche ---
  t('hBaldosa', (q) => _piso(q, cxIzq, cxPuerta, czFuera, czPorche, y0));
  t('hBaldosa', (q) => _piso(q, cxPuerta, cxDer, czFuera, czGarage, y0));
  l
    ..add(_piso('hMosaico', .25, 1.55, 8.55, 9.85, y0 + .004))
    ..add(_piso('hSol', -.3, 2.0, 6.5, 7.75, y0 + .005))
    ..add(_piso('hManguera', 1.35, 3.35, 9.95, 10.9, y0 + .006))
    ..add(_frenteEn('hFondoG', cxPuerta, cxDer, czGarage, y0, yG))
    ..add(_frenteEn('hPorche', cxIzq, cxPuerta, czPorche, y0, yG))
    ..addAll(_cajaDe('hGrisPlano', -.88, -.02, y0, .88, 10.72, czGarage - .02, luz: 1.25))
    ..add(_frenteEn('hAire', -.88, -.02, 10.71, y0, .88))
    ..add(_frenteEn('hBombillo', .82, .98, 8.6, yG - .26, yG, siempre: true));
  t('hEstuco', (q) => _costado(q, cxPuerta, czPorche, 8.90, y0, yG, false, luz: .92));
  t('hEstuco', (q) => _costado(q, cxPuerta, 9.90, czGarage, y0, yG, false, luz: .92));
  // El marco de la puerta.
  l
    ..add(_costado('hRojo', cxPuerta + .014, 8.81, 8.90, y0, 2.39, false, luz: 1.5))
    ..add(_costado('hRojo', cxPuerta + .014, 9.90, 9.99, y0, 2.39, false, luz: 1.5))
    ..add(_costado('hRojo', cxPuerta + .014, 8.90, 9.90, 2.30, 2.39, false, luz: 1.5))
    // El hoyo debajo de la ventana: se ve el fondo, los lados, el piso y lo de arriba.
    ..add(_piso('hBaldosa', hoyoX0, hoyoX1, czGarage, hoyoZ, y0 + .004, luz: .72))
    ..add(_piso('hGrisPlano', hoyoX0, hoyoX1, czGarage - .16, czGarage, y0 + .008, luz: .62))
    ..add(_frenteEn('dAzul', hoyoX0, hoyoX1, hoyoZ, y0, hoyoY, luz: .92))
    ..add(_costado('dAzul', hoyoX0, czGarage, hoyoZ, y0, hoyoY, false, luz: .62))
    ..add(_costado('dAzul', hoyoX1, czGarage, hoyoZ, y0, hoyoY, true, luz: .74))
    ..add(_cielorraso('hNegro', hoyoX0, hoyoX1, czGarage, hoyoZ, hoyoY));
  t('hEstuco', (q) => _costado(q, cxIzq, czDentro, czPorche, y0, yG, false, luz: .8));
  t('hEstuco', (q) => _costado(q, cxDer, czEsc1, czGarage, y0, yG, true, luz: .85));
  t('hMadera', (q) => _cielorraso(q, cxIzq, cxPuerta, czDentro, czPorche, yG, luz: .8));
  t('hMadera', (q) => _cielorraso(q, cxPuerta, cxMed1, czDentro, czGarage, yG, luz: .9));
  t('hMadera', (q) => _cielorraso(q, cxMed1, cxDer, czEsc1, czGarage, yG, luz: .7));
  // Las vigas rojas del techo.
  for (final (a, b) in const [(7.95, 8.10), (10.2, 10.35)]) {
    final x0 = a < czPorche ? cxIzq : cxPuerta;
    l
      ..add(_cielorraso('hRojo', x0, cxMed1, a, b, yG - .12))
      ..add(_frenteEn('hRojo', x0, cxMed1, a, yG - .12, yG, luz: .9))
      ..add(_frenteEn('hRojo', x0, cxMed1, b, yG - .12, yG, atras: true, luz: .7));
  }

  // --- La escalera ---
  l
    ..add(_costado('hMuroEsc', cxDer, czDentro, czEsc1, y0, ySalon, true))
    ..add(_piso('hEscalon', 1.98, cxMed0, 6.50, czBanco, cyBanco))
    ..add(_frenteEn('hNegro', 1.98, cxMed0, 6.50, cyBanco - .07, cyBanco))
    ..add(_costado('hNegro', 1.98, 6.50, czBanco, cyBanco - .07, cyBanco, true))
    ..add(_costado('hNegro', 2.1, 6.62, 6.70, y0, cyBanco - .07, true, siempre: true))
    ..add(_costado('hNegro', 2.1, 7.15, 7.23, y0, cyBanco - .07, true, siempre: true))
    ..add(_costado('hNegro', cxMed0, czDentro, czEsc0, cyDescanso - .12, cyDescanso, true))
    ..add(_cielorraso('hNegro', cxMed0, cxDer, czDentro, czEsc0, cyDescanso - .02))
    ..add(_costado('hNegro', cxMed0 + .02, 7.22, 7.30, y0, cyDescanso, true, siempre: true))
    ..add(_costado('hBaranda', cxMed1 - .05, czEsc0, czEsc1, cyDescanso, yG, true, siempre: true))
    ..add(_costado('hPuertaEsc', cxMed1 - .09, 7.36, 8.31, .66, 2.66, true, siempre: true));
  t('hBaldosa', (q) => _piso(q, cxMed0, cxDer, czDentro, czEsc0, cyDescanso));
  const paso = (czEsc1 - czEsc0) / escalonesCasa, sube = (cyAlto - cyDescanso) / escalonesCasa;
  for (var i = 0; i < escalonesCasa; i++) {
    final y = cyDescanso + (i + .5) * sube, z = czEsc0 + i * paso;
    l
      ..add(_piso('hEscalon', cxMed1, cxDer, z, z + paso + .03, y))
      ..add(_cielorraso('hNegro', cxMed1, cxDer, z, z + paso + .03, y - .03))
      ..add(_frenteEn('hNegro', cxMed1, cxDer, z, y - .04, y, siempre: true));
  }

  // --- El salón ---
  t('hCemento', (q) => _piso(q, cxIzq, cxMed0, czDentro, czTurq0, yA));
  t('hCemento', (q) => _piso(q, cxMed0, cxDer, czEsc1, czAtras0, yA, luz: .92));
  l
    ..add(_piso('hSol', -3.0, -1.5, 6.75, 7.85, yA + .004))
    ..add(_piso('hSol', -.4, 1.1, 6.75, 7.85, yA + .004))
    ..add(_frenteEn('hTurquesa', cxIzq, cxMed0, czTurq0, yA, ySalon))
    ..add(_costado('hMarmol', cxIzq, czDentro, czTurq0, yA, ySalon, false))
    ..add(_costado('hMagenta', cxMed0, czDentro, czEsc1, yA, 3.85, true))
    ..add(_costado('hMagenta', cxMed1, czDentro, czEsc1, yA, 3.85, false, luz: .8))
    ..add(_costado('hRojo', cxMed1, czDentro, czEsc1, yG, yA, false))
    ..add(_piso('hRojo', cxMed0, cxMed1, czDentro, czEsc1, 3.85))
    ..add(_frenteEn('hMagenta', cxMed0, cxMed1, czEsc1, yA, 3.85, atras: true))
    ..add(_frenteEn('hRojo', cxMed1, cxDer, czEsc1, yG, yA))
    ..add(_frenteEn('hRosa', cxMed0, cxMed1, czTurq0, yA, ySalon, luz: .9))
    ..add(_piso('hGrisPlano', cxIzqF, cxDerF, czFuera, czDentro, 3.85))
    ..add(_frenteEn('hRojo', cxIzq, cxDer, czDentro, 5.10, ySalon, atras: true, luz: .8));
  t('hAmarillo', (q) => _frenteEn(q, cxIzq, cxDer, czDentro, yA, 3.85, atras: true, luz: .9));
  // (Hasta el descanso de la escalera la pared baja más.)
  t('hRosa', (q) => _frenteEn(q, cxMed1, cxDer, czDentro, yG, yA, atras: true, luz: .8));
  t('hTechoS', (q) => _cielorraso(q, cxIzq, cxDer, czDentro, czTurq0, ySalon, luz: .95));

  // --- El pasillo ---
  t('hRosa', (q) => _costado(q, cxDer, czEsc1, czAtras0, yA, cyTechoP, true));
  l
    ..add(_frenteEn('hRosa', cxMed1, cxDer, czTurq0, cyTechoP, ySalon, luz: .8))
    ..add(_costado('hRojo', cxDer, czEsc1, czTurq0, cyTechoP, ySalon, true));
  t('hTechoP', (q) => _cielorraso(q, cxMed1, cxDer, czTurq0, czAtras0, cyTechoP));
  t('hRosaBajo', (q) => _costado(q, cxMed1, czTurq0, czPasa0, yA, 3.85, false));
  t('hMuroNegro', (q) => _costado(q, cxMed0, czTurq1, czPasa0, 2.80, 3.85, true));
  t('hRejaP', (q) => _costado(q, (cxMed0 + cxMed1) / 2, czTurq1, czPasa0, 3.85, cyTechoP, true, siempre: true));
  l
    ..add(_piso('hGrisPlano', cxMed0, cxMed1, czTurq0, czPasa0, 3.85))
    ..add(_costado('hRosa', cxMed1, czTurq0, czTurq1, 3.85, cyTechoP, false))
    ..add(_frenteEn('hRosa', cxMed0, cxMed1, czPasa0, yA, 3.85, atras: true, luz: .8))
    ..add(_frenteEn('hRosa', cxMed0, cxMed1, czPasa1, 2.80, cyPasa, luz: .8))
    ..add(_costado('hRosa', cxMed1, czPasa1, czAtras0, yA, cyTechoP, false, luz: .9))
    ..add(_costado('hMuroNegro', cxMed0, czPasa1, czAtras0, 2.80, cyTechoP, true))
    ..add(_costado('hRojo', cxMed0, czPasa0, czPasa1, cyPasa, cyTechoP, true, siempre: true))
    ..add(_piso('hGrisPlano', cxMed0, cxMed1, czPasa0, czPasa1, yA + .003, luz: .8))
    ..add(_costado('hPorton', cxMed0 - .05, 14.14, 15.06, 2.92, 4.97, true, siempre: true));

  // --- El patio ---
  l
    ..add(_Cara('hPatio', const V3(cxIzq, cyPatio1, czAtras0), const V3(cxIzq, cyPatio1, czTurq1), const V3(cxMed0, cyPatio0, czAtras0)))
    ..add(_frenteEn('hTras', cxIzq, cxMed0, czTurq1, 2.80, cyAzotea, atras: true))
    ..add(_frenteEn('hMuroPlaca', cxIzq, -.75, czAtras0, 2.80, cyTechoP + .02))
    ..add(_frenteEn('hMuroNegro', -.75, .85, czAtras0, 2.80, 3.85))
    ..add(_frenteEn('hMuroNegro', .85, cxMed0, czAtras0, 2.80, 3.85))
    ..add(_piso('hGrisPlano', -.75, cxMed0, czAtras0, czAtras1, 3.85))
    ..add(_frenteEn('hRejaP', -.75, .85, czAtras0 + .06, 3.85, cyTechoP, siempre: true))
    ..add(_frenteEn('hRejaP', .85, cxMed0, czAtras0 + .06, 3.85, cyTechoP, siempre: true))
    ..add(_frenteEn('hPorton', cxMed1 + .02, cxDer - .02, czAtras0 + .06, yA, cyTechoP, siempre: true));
  t('hBeige', (q) => _costado(q, cxIzq, czTurq1, czMuro, 2.85, cyMuro, false));
  t('hBeige', (q) => _costado(q, cxIzqF, czTurq1, czMuro, 2.85, cyMuro, true, luz: .8));
  l
    ..add(_piso('hGrisPlano', cxIzqF, cxIzq, czTurq1, czMuro, cyMuro))
    ..add(_frenteEn('hGrisPlano', cxIzqF, cxIzq, czTurq1, cyAzotea, cyMuro))
    ..add(_frenteEn('hGrisPlano', cxIzqF, cxIzq, czMuro, cyPlaca, cyMuro, atras: true));

  // --- El lavadero, detrás de la reja ---
  t('hCemento', (q) => _piso(q, -.75, cxDer, czAtras0, czLava, yA, luz: .8));
  l
    ..add(_frenteEn('hLavadero', -.75, cxDer, czLava, yA, cyTechoP))
    ..add(_costado('hCeleste', -.75, czAtras0, czLava, yA, cyTechoP, false, luz: .8))
    ..add(_costado('hCeleste', cxDer, czAtras0, czLava, yA, cyTechoP, true, luz: .9));
  t('hGrisPlano', (q) => _cielorraso(q, -.75, cxDer, czAtras0, czLava, cyTechoP, luz: .55));

  // --- La placa y los techos de la casa ---
  l
    // El dibujo de La Placa, girado: allá el patio queda a la derecha.
    ..add(_Cara('hpTecho', const V3(cxIzqF, cyPlaca, czFin), const V3(cxIzqF, cyPlaca, czAlero), const V3(cxDerF, cyPlaca, czFin)))
    ..add(_cielorraso('hGrisPlano', cxIzq, cxMed0, czAlero, czAtras0, cyTechoP, luz: .4))
    ..addAll(_cajaDe('hGrisPlano', -1.72, -.92, cyPlaca, 5.95, 16.05, 16.42, luz: 1.3))
    ..add(_frenteEn('hpAire', -1.95, -.70, 16.04, cyPlaca, 6.20))
    ..add(_frenteEn('hAire', -1.72, -.92, 16.43, cyPlaca, 5.95, atras: true, luz: .7))
    ..addAll(_cajaDe('hpChimenea', 2.52, 3.28, cyPlaca, 5.80, 22.50, 23.26))
    ..add(_frenteEn('hpCabillas', 1.75, 2.25, 16.15, cyPlaca, 5.80, siempre: true))
    ..add(_frenteEn('hpCabillas', -.35, .15, 16.12, cyPlaca, 5.70, siempre: true))
    ..add(_frenteEn('hpTubo', 1.0, 1.5, 23.1, cyPlaca, 5.82, siempre: true))
    ..add(_Cara('hpPlateado', const V3(cxDerF + .15, 5.62, 11.05), const V3(cxDerF + .15, 5.62, 6.0), const V3(cxIzqF - .15, 5.62, 11.05), u0: 0, u1: 1, v0: 0, v1: 1, siempre: true));
  t('hBorde', (q) => _frenteEn(q, cxIzqF, cxMed0, czAlero, cyTechoP, cyPlaca + .005));
  t('hGrisPlano', (q) => _piso(q, cxMed0 - .22, cxDerF, czTurq1, czAlero, cyPlaca, luz: 1.1));
  t('hBorde', (q) => _costado(q, cxMed0 - .22, czTurq1, czAlero, cyTechoP, cyPlaca, true));
  l.add(_cielorraso('hGrisPlano', cxMed0 - .22, cxMed0, czTurq1, czAlero, cyTechoP, luz: .5));
  t('hBorde', (q) => _frenteEn(q, cxIzqF, cxDerF, czFin, cyTechoP, cyPlaca, atras: true));
  t('hBeige', (q) => _frenteEn(q, cxIzqF, cxDerF, czFin, 0, cyTechoP, atras: true, luz: .8));
  // Lo que el techo del salón sube por encima del pasillo.
  l.add(_frenteEn('hGrisPlano', cxMed0, cxDerF, czTurq1, cyTechoP, cyAzotea, atras: true, luz: .8));
  // Los costados por fuera.
  // (Más atrás, por debajo del techo, la casa por dentro es más ancha: ahí no van.)
  t('hvGrisLado', (q) => _costado(q, cxDerF, czFuera, czGarage, 0, cyTechoG, false));
  t('hvGrisLado', (q) => _costado(q, cxDerF, czFuera, czFin, cyTechoG, cyPlaca, false));
  t('hvGrisLado', (q) => _costado(q, cxDerF, czFuera, czTurq1, cyPlaca, cyAzotea, false));
  t('hvGrisLado', (q) => _costado(q, cxIzqF, czFuera, dzAncho, 0, cyTechoG, true));
  t('hvGrisLado', (q) => _costado(q, cxIzqF, czFuera, czTurq1, cyTechoG, cyAzotea, true));
  return l;
}();

/// Lo de lejos, del más lejano al más cercano. [g]: el rumbo de La Placa (allá el patio queda a 90°; aquí, a 180°).
_Cara _lejosEn(String q, double g0, double g1, double r, double y0, double y1, {bool espejo = false, double luz = 1}) {
  V3 en(double g, double y) => V3(sin((g + 90) * pi / 180) * r, y, 11 + cos((g + 90) * pi / 180) * r);
  final a = en(g0, y0);
  return _Cara(q, a, en(g1, y0), a + V3(0, y1 - y0, 0), u0: espejo ? 1 : 0, u1: espejo ? 0 : 1, luz: luz, siempre: true);
}

_Cara _mata(String q, double x, double z, double y, {double escala = 1, double luz = 1}) {
  final t = _zona(q), d = V3(x, 0, z - 13).unidad, l = V3(d.z, 0, -d.x) * (t.ancho * escala / 2), o = V3(x, y, z);
  return _Cara(q, o - l, o + l, o - l + V3(0, t.alto * escala, 0), luz: luz, siempre: true);
}

final _fondoCasa = <_Cara>[
  for (var i = -4; i < 4; i++)
    for (var j = -3; j < 5; j++) _piso('hpTierra', i * 14.0, i * 14.0 + 14, j * 14.0, j * 14.0 + 14, -.04, espejo: i.isOdd, espejoZ: j.isOdd, luz: .92),
  for (var i = 0; i < 8; i++) _lejosEn('hpLejos', -22.5 + i * 45.0, 22.5 + i * 45.0, 55, 0, 9.2, espejo: i.isOdd),
  _lejosEn('hpPinos', 248, 285, 49, 0, 17.5, luz: .92),
  _lejosEn('hpPinos', 279, 316, 48, 0, 16.6, espejo: true),
  _lejosEn('hpPinos', 310, 342, 49, 0, 14.8),
  for (var i = 0; i < 6; i++) _lejosEn(i.isEven ? 'hpPuebloA' : 'hpPuebloB', -15 + i * 32.0, 17 + i * 32.0, 43, 1.2, 7.1, espejo: i % 3 == 1, luz: .95),
  for (var i = 0; i < 5; i++) _lejosEn(i.isEven ? 'hpPuebloB' : 'hpPuebloA', 2 + i * 32.0, 34 + i * 32.0, 35, .4, 6.0, espejo: i.isOdd),
  _lejosEn('hpMangoFondo', 176, 216, 27, 0, 13.4, luz: .72),
  _lejosEn('hpMangoFondo', 212, 250, 26, 0, 13.6, espejo: true, luz: .62),
  _mata('hpMangoMata', -12.5, 22, .4, luz: .74),
  _mata('hpMangoMata', -2.6, 32.5, 1.2, escala: 1.1),
  _mata('hpMango', -8.2, 28.5, 1.4, escala: 1.05),
];

const _tendidosCasa = [
  (V3(-12.6, 5.6, 4.8), V3(12.6, 5.8, 5.0), .75),
  (V3(-12.6, 5.95, 4.86), V3(12.6, 6.15, 5.06), .90),
  (V3(-12.6, 6.5, 4.92), V3(12.6, 6.7, 5.12), .80),
  (V3(12.6, 5.8, 5.0), V3(30, 5.6, 4.8), .6),
  (V3(12.6, 6.15, 5.0), V3(30, 6.0, 4.8), .6),
  (V3(-12.6, 5.6, 4.8), V3(-25, 5.6, 4.8), .5),
];

final planoCasa = Plano._('casa', _zonasCasa, cielo: 'hpCielo', suelo: const [], lados: const [], fondo: _fondoCasa, sueltos: const [], tendidos: _tendidosCasa, arbol: () {
  for (final k in _carasDentro) {
    _deAdentro[k] = true;
  }
  return Arbol([..._carasCasa, ..._carasDentro, ..._carasHojas]);
});

// --- El árbol --------------------------------------------------------------------------------------------

/// Un pedazo de una cara: cada punto lleva x, y, z, u, v.
class _Trozo {
  _Trozo(this.p, this.k) {
    var o = V3.cero;
    for (final q in p) {
      o = o + V3(q[0], q[1], q[2]) * (1 / p.length);
    }
    centro = o;
    radio = p.map((q) => (V3(q[0], q[1], q[2]) - o).largo).reduce(max);
  }
  _Trozo.de(_Cara k) : this([_v(k.a, k.uA, k.vA), _v(k.b, k.uB, k.vA), _v(k.c, k.uB, k.vD), _v(k.d, k.uA, k.vD)], k);
  static Float64List _v(V3 p, double u, double v) => Float64List.fromList([p.x, p.y, p.z, u, v]);
  final List<Float64List> p;
  final _Cara k;
  late final V3 centro;
  late final double radio;
  late final (int, int)? hoja = _hojaDe[k];
  late final bool dentro = _deAdentro[k] ?? false, vano = _delVano[k] ?? false;

  /// Una pared o un techo sin nada pintado: no se nota si se estira un poco.
  late final bool liso = _lisas.any((z) => Arbol._dibujo(z).contains(Offset((k.uA + k.uB) / 2, (k.vA + k.vD) / 2)));
  static const _lisas = ['dCrema', 'dTecho', 'dVerde', 'dAzul', 'dGris', 'dBlanco', 'dOscura', 'dAcero', 'hNegro', 'hEstuco'];
}

/// Las caras repartidas por planos: en cada nudo, lo de un lado y lo del otro. Recorriéndolo primero por el lado
/// donde no está la cámara, sale todo de atrás hacia adelante, esté ella donde esté.
class Arbol {
  // ignore: library_private_types_in_public_api
  Arbol(List<_Cara> l) : caras = [for (final k in l) _Trozo.de(k)] {
    _raiz = _arma(caras);
  }

  /// Enteras, para saber cuáles tapan a alguien.
  // ignore: library_private_types_in_public_api
  final List<_Trozo> caras;
  // ignore: library_private_types_in_public_api
  late final List<_Trozo> rejas = [for (final t in caras) if (t.k.siempre && CasaDibujada._conBarrotes.any((z) => _dibujo(z).contains(Offset(t.k.uA, t.k.vA)))) t];
  static Rect _dibujo(String z) => _zona(z).origen & Size(_zona(z).w.toDouble(), _zona(z).h.toDouble());
  late final _Nudo? _raiz;
  int trozos = 0;

  static const _roce = .002;

  static double _lado(V3 n, double w, Float64List q) => n.x * q[0] + n.y * q[1] + n.z * q[2] - w;

  _Nudo? _arma(List<_Trozo> l) {
    if (l.isEmpty) return null;
    // El plano que menos caras parta y mejor reparta, entre unos cuantos.
    _Trozo? mejor;
    var nota = double.infinity;
    final salto = max(1, l.length ~/ 24);
    // Una puerta no parte nada si queda otra cosa: ella se mueve y lo demás no.
    final fijas = l.any((t) => t.hoja == null);
    for (var i = 0; i < l.length; i += salto) {
      if (fijas && l[i].hoja != null) continue;
      final n = l[i].k.n.unidad, w = n.punto(l[i].centro);
      var parte = 0, a = 0, b = 0;
      for (final t in l) {
        final d = n.punto(t.centro) - w;
        if (d > t.radio) {
          a++;
        } else if (d < -t.radio) {
          b++;
        } else {
          var mas = false, menos = false;
          for (final q in t.p) {
            final e = _lado(n, w, q);
            if (e > _roce) mas = true;
            if (e < -_roce) menos = true;
          }
          if (mas && menos) {
            parte++;
          } else if (mas) {
            a++;
          } else if (menos) {
            b++;
          }
        }
      }
      final v = parte * 6.0 + (a - b).abs();
      if (v < nota) {
        nota = v;
        mejor = l[i];
      }
    }
    mejor ??= l.firstWhere((t) => t.hoja == null, orElse: () => l.first);
    final n = mejor.k.n.unidad, w = n.punto(mejor.centro);
    final aqui = <_Trozo>[], mas = <_Trozo>[], menos = <_Trozo>[];
    for (final t in l) {
      final e = [for (final q in t.p) _lado(n, w, q)];
      final hayMas = e.any((x) => x > _roce), hayMenos = e.any((x) => x < -_roce);
      // (La que da el plano va siempre aquí, aunque esté un poquito alabeada, como los pliegues del mantel.)
      if (identical(t, mejor) || !hayMas && !hayMenos) {
        aqui.add(t);
      } else if (!hayMenos) {
        mas.add(t);
      } else if (!hayMas) {
        menos.add(t);
      } else {
        for (final (s, d) in [(1.0, mas), (-1.0, menos)]) {
          final p = Calle._corta(t.p, (q) => s * _lado(n, w, q));
          if (p.length >= 3) d.add(_Trozo(p, t.k));
        }
      }
    }
    trozos += aqui.length;
    return _Nudo(n, w, aqui, _arma(mas), _arma(menos));
  }
}

class _Nudo {
  _Nudo(this.n, this.w, this.aqui, this.mas, this.menos);
  final V3 n;
  final double w;
  final List<_Trozo> aqui;
  final _Nudo? mas, menos;
}

/// Lo que tapa a un cuerpo.
class Tapan {
  // ignore: library_private_types_in_public_api
  Tapan._(this._l, this._hondo);
  final List<_Trozo> _l;

  /// Qué tan lejos de la cámara queda el cuerpo: de esas caras solo tapa lo que está más acá.
  final double _hondo;
  bool get nada => _l.isEmpty;
  bool igual(Tapan o) => _l.length == o._l.length && [for (final (i, t) in _l.indexed) identical(t, o._l[i])].every((x) => x);
}

extension CasaDibujada on Calle {
  void _pintarCasa(Canvas c, Arbol a) {
    _fino = .014;
    _queSeVe();
    // Encerrado no hay cielo: entre cara y cara se asomaría en puntitos.
    if (!_afuera) c.drawColor(const Color(0xffc9c2b2), BlendMode.src);
    final o = _cam.o;
    const lados = 16, r = 90.0;
    V3 en(int k, double y) => V3(o.x + sin(k / lados * 2 * pi) * r, y, o.z + cos(k / lados * 2 * pi) * r);
    for (var i = 0; _afuera && i < lados; i++) {
      final u0 = i % (lados ~/ 2) / (lados ~/ 2), u1 = u0 + 2 / lados;
      _poner(_Cara('hpCielo', en(i, o.y - 12), en(i + 1, o.y - 12), en(i, o.y + 62), u0: u0, u1: u1, siempre: true));
      _poner(_Cara('hpCielo', en(i, o.y + 150), en(i + 1, o.y + 150), en(i, o.y + 62), u0: u0, u1: u1, v0: .88, siempre: true));
    }
    // Si el cuadro anterior salió muy cargado (en la puerta se ve adentro y afuera a la vez), este se parte menos menudo.
    _apuro = (_llevadosAntes > 21000 ? _apuro * 1.12 : (_llevadosAntes < 16000 ? _apuro * .96 : _apuro)).clamp(1.0, 2.3);
    _velar(a);
    if (_afuera) _plano._fondo.forEach(_poner);
    _soltarVertices(c);
    _n = 0;
    if (_afuera) _cables(c);
    _lienzo = c;
    _recorre(a._raiz);
    _lienzo = null;
    _soltarVertices(c);
    _llevadosAntes = _llevados;
  }

  void _recorre(_Nudo? k) {
    if (k == null) return;
    final d = k.n.punto(_cam.o) - k.w;
    _recorre(d > 0 ? k.menos : k.mas);
    for (final t in k.aqui) {
      // Nunca se queda nada sin dibujar por falta de sitio: lo que hay sale y se sigue.
      if (_n > Calle._tope - 5000) {
        _soltarVertices(_lienzo!);
        _n = 0;
      }
      _trozo(t);
    }
    _recorre(d > 0 ? k.mas : k.menos);
  }

  // --- De un lado de la pared se ve lo del otro solo por la puerta ------------------------------------------

  /// Prepara qué hace falta dibujar: con la cámara afuera, lo de adentro que se alcance a ver por la puerta abierta, y al
  /// revés. Con la puerta cerrada, nada del otro lado.
  void _queSeVe() {
    final o = _cam.o, p = puertasCasa.first;
    _adentro = dentroDeCasa(o);
    _porPuerta = const [];
    _cruza = hojas[0] > 0;
    if (!_cruza) return;
    // Pegada al hueco se ve para todos lados.
    if ((o.x - p.cx).abs() < .55 && o.z > p.z0 - .5 && o.z < p.z1 + .5 && o.y < 2.8) return;
    if (!_adentro && (o.x < p.x1 || o.y > 2.8 || o.z > dzSala)) {
      _cruza = false;
      return;
    }
    final x = _adentro ? p.x0 : p.x1, medio = V3(x, 1.2, p.cz);
    final e = [V3(x, 0, p.z0), V3(x, 0, p.z1), V3(x, altoPuerta, p.z1), V3(x, altoPuerta, p.z0)];
    _porPuerta = [
      for (var i = 0; i < 4; i++)
        () {
          final n = (e[i] - o).cruz(e[(i + 1) % 4] - o).unidad;
          return n.punto(medio - o) < 0 ? n * -1.0 : n;
        }(),
    ];
  }

  // --- Los barrotes pegados a la cámara ---------------------------------------------------------------------

  static const _conBarrotes = {'hBaranda', 'hPuertaEsc', 'hRejaP', 'hPorton', 'hRejaPorche'};

  /// Las rejas que quedan entre la cámara y el jugador se aclaran cuanto más cerca las tiene: si no, son rayas negras que
  /// cruzan la pantalla.
  void _velar(Arbol a) {
    _velos.clear();
    final m = mira, o = _cam.o;
    if (m == null) return;
    for (final t in a.rejas) {
      final k = t.k, n = k.n.unidad, d = n.punto(o - k.a), e = n.punto(m - k.a);
      if (d * e >= 0 || d.abs() > 2) continue;
      // Por dónde la cruza la mirada, y a cuánto queda eso de la reja.
      final p = o + (m - o) * (d / (d - e)) - k.a, u = k.b - k.a, v = k.c - k.a;
      double sobra(V3 q) {
        final l = q.largo, x = p.punto(q) / l;
        return max(0, max(-x, x - l));
      }

      final cerca = 1 - max(sobra(u), sobra(v)) / 1.2;
      if (cerca <= 0) continue;
      final f = ((d.abs() - .5) / 1.5).clamp(0.0, 1.0);
      _velos[k] = 1 - cerca * .9 * (1 - f * f * (3 - 2 * f));
    }
  }

  bool get _afuera => !_adentro || _cruza;

  /// Hace falta dibujarlo.
  bool _toca(_Trozo t) {
    if (t.hoja case (final i, final paso)?) {
      if (hojas[i] != paso) return false;
      return i == 0 || _adentro || _cruza;
    }
    if (t.dentro == _adentro || t.vano) return true;
    if (!_cruza) return false;
    final d = t.centro - _cam.o;
    return _porPuerta.every((n) => n.punto(d) > -t.radio);
  }

  /// Queda en la vista (a ojo: por la bola que lo encierra).
  bool _aLaVista(V3 o, double r) {
    final m = _cam.marco, d = o - _cam.o, z = d.punto(m.ez), x = d.punto(m.ex), y = d.punto(m.ey);
    return z > -r && x > -_izq * z - r * 1.8 && x < _der * z + r * 1.8 && y < _arr * z + r * 1.8 && y > -_aba * z - r * 1.8;
  }

  void _trozo(_Trozo t) {
    final k = t.k;
    if (!k.siempre && k.n.punto(_cam.o - k.a) >= 0) return;
    if (!_aLaVista(t.centro, t.radio) || (!_todoTapa && !_toca(t))) return;
    var p = [for (final q in t.p) _punto(V3(q[0], q[1], q[2]), q[3], q[4])];
    for (final f in _bordes) {
      p = Calle._corta(p, f);
      if (p.length < 3) return;
    }
    if (_todoTapa) {
      p = Calle._corta(p, (q) => _hasta - q[2]);
      if (p.length < 3) return;
    }
    // Adentro todo queda muy cerca: lo que tiene dibujo, si no se parte más menudo, parece derretirse al caminar.
    _fino = _adentro && !t.liso ? .006 * _apuro : .014;
    final l = (255 * k.luz).clamp(0, 255).toInt(), alfa = (255 * (_velos[k] ?? 1)).round(), color = alfa << 24 | l << 16 | l << 8 | l;
    for (var i = 1; i < p.length - 1; i++) {
      _triangulo(p[0], p[i], p[i + 1], color, 0);
    }
  }

  /// Las caras que quedan entre la cámara y lo que está en [cuerpo] (ocupa [caja] en la pantalla): las que lo
  /// dejan del otro lado de su plano. Va después de [pintar].
  Tapan tapan(V3 cuerpo, Rect caja) {
    final l = <_Trozo>[], hondo = (cuerpo - _cam.o).punto(_cam.marco.ez) + .04;
    for (final t in _arbol!.caras) {
      if (t.hoja case (final i, final paso)? when hojas[i] != paso) continue;
      final k = t.k, a = k.n.punto(_cam.o - k.a);
      if (!k.siempre && a >= 0) continue;
      if (a * k.n.punto(cuerpo - k.a) >= 0 || !_aLaVista(t.centro, t.radio)) continue;
      var p = [for (final q in t.p) _punto(V3(q[0], q[1], q[2]), q[3], q[4])];
      p = Calle._corta(p, _bordes.first);
      // Lo que está más lejos que el cuerpo no lo tapa, aunque su plano pase entre los dos: el borde de arriba de una
      // media pared larga le salía cruzado por el cuerpo a quien estaba delante de ella.
      if (p.length >= 3) p = Calle._corta(p, (q) => hondo - q[2]);
      if (p.length < 3) continue;
      var x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
      for (final q in p) {
        final f = _cam.foco / q[2], x = _cam.cx + q[0] * f, y = _cam.cy - q[1] * f;
        x0 = min(x0, x);
        x1 = max(x1, x);
        y0 = min(y0, y);
        y1 = max(y1, y);
      }
      if (x1 > caja.left && x0 < caja.right && y1 > caja.top && y0 < caja.bottom) l.add(t);
    }
    return Tapan._(l, hondo);
  }

  /// Para las pruebas: qué dibujos le borran al cuerpo el punto [p], y si de verdad quedan entre él y la cámara.
  List<(String, bool)> borran(Tapan q, V3 p) {
    final o = _cam.o, l = <(String, bool)>[];
    for (final t in q._l) {
      final k = t.k, s = k.n.punto(k.a - o) / k.n.punto(p - o), h = o + (p - o) * s - k.a, u = k.b - k.a, v = k.d - k.a;
      if (s <= 0 || (p - o).punto(_cam.marco.ez) * s > q._hondo) continue;
      final a = h.punto(u) / u.punto(u), b = h.punto(v) / v.punto(v);
      if (a < 0 || a > 1 || b < 0 || b > 1) continue;
      l.add((_zonasCasa.$1.keys.firstWhere((z) => Arbol._dibujo(z).contains(Offset((k.uA + k.uB) / 2, (k.vA + k.vD) / 2))), s < 1.03));
    }
    return l;
  }

  /// Le quita a lo que se acaba de dibujar (en su propia capa) lo que tapan esas caras.
  void recortar(Canvas c, Tapan q) {
    _n = 0;
    _todoTapa = true;
    _hasta = q._hondo;
    q._l.forEach(_trozo);
    _todoTapa = false;
    if (_n == 0) return;
    final v = Vertices.raw(VertexMode.triangles, Float32List.sublistView(_xy, 0, _n * 2), textureCoordinates: Float32List.sublistView(_uv, 0, _n * 2), colors: Int32List.sublistView(_col, 0, _n));
    _llevados += _n;
    c.drawVertices(v, BlendMode.modulate, _borra);
    v.dispose();
    _n = 0;
  }
}
