/// Vista Hermosa: qué dibujos lleva y dónde va cada cosa. La casa gris de dos pisos es la principal.
part of 'calle.dart';

/// Al cambiar algo hay que volver a hornear.
final _zonasVista = _acomodar([
  Zona('vGris', 7, 4.3, 135),
  Zona('vAlero', 7.5, .6, 80),
  Zona('vGrisLado', 8, 4.3, 36),
  Zona('vDentro', 6.9, 2.45, 90),
  Zona('vPisoRojo', 3.4, 2.8, 60),
  Zona('vJeep', 2, 1.8, 170),
  Zona('vJeepLado', 2.2, 1.7, 50),
  Zona('vBusLado', 7.6, 2.95, 92),
  Zona('vBusAtras', 2.2, 2.95, 120),
  Zona('vSombra', 8.4, 2.8, 16),
  Zona('vBajita', 7.5, 2.8, 70),
  Zona('vLadrillo', 8, 3.1, 56),
  Zona('vTanque', 1.5, 1.25, 90),
  Zona('vMenta', 5.5, 5.8, 60),
  Zona('vAmarilla', 8.5, 3.5, 46),
  Zona('vFinIzq', 24, 5.4, 28),
  Zona('vBlanca', 6.1, 3.9, 92),
  Zona('vAtras', 6, 2.4, 44),
  Zona('vMuroBlanco', 3.2, 2.9, 60),
  Zona('vCarport', 5, 3, 84),
  Zona('vHileraA', 22, 3.4, 42),
  Zona('vFinDer', 24, 5.4, 28),
  Zona('vPorton', 7.6, 3.1, 112),
  Zona('vAzulFondo', 7.6, 2.9, 56),
  Zona('vAzul', 9.4, 3.7, 80),
  Zona('vObra', 9, 2.6, 34),
  Zona('vCrema', 4.6, 2.75, 96),
  Zona('vCremaFondo', 4.6, 2.75, 64),
  Zona('vEsquina', 6.5, 2.7, 70),
  Zona('vEsquinaLado', 4.5, 3.9, 70),
  Zona('vRosa', 8.5, 2.65, 56),
  Zona('vTecho', 6.9, 4.4, 46),
  Zona('vTurquesa', 6, 3.3, 62),
  Zona('vHileraB', 23, 3.4, 42),
  Zona('vRejas', 8, 3.4, 62),
  Zona('vMangos', 22, 9, 23),
  Zona('vArboleda', 40, 7, 13),
  Zona('vTorre', 4, 9, 24),
  Zona('vSol', 60, 36, 4),
  Zona('vCielo', 100, 18, 10),
  Zona('vAsfalto', 8.6, 8.6, 70),
  Zona('vTiza', 6.6, 6.6, 84),
  Zona('vAcera', 4.3, 2, 100),
  Zona('vPatio', 6, 3.2, 70),
  Zona('vGrama', 5, 3.2, 50),
  Zona('vBordillo', 4.3, .16, 100),
  Zona('vBordilloAzul', 4.3, .16, 100),
  Zona('vCuneta', 4.3, .5, 80),
  Zona('vPoste', 1.5, 8, 44),
  Zona('vPosteDoble', 2, 8.6, 60),
  Zona('vCabilla', .34, 3.6, 80),
  Zona('vAviso', .95, 1.35, 150),
  Zona('vMedidor', .75, 1, 100),
  Zona('vBolardo', .34, 1, 90),
  Zona('vBalde', .34, .42, 80),
  Zona('vSedan', 1.9, 2, 64),
  Zona('vCarro', 1.9, 1.5, 50),
  Zona('vPerro', .8, .62, 90),
  Zona('vMonte', .9, .32, 90),
]);

/// Dónde terminan las cosas a lo largo de la calle.
const _finIzq = -27.0, _finDer = 48.0;

/// Las entradas de las casas que quedan más adentro.
const _hondo = 3.2, _callejon0 = 8.0, _callejon1 = 11.5;

/// De pie en el fondo y mirando hacia donde se pelea.
_Cara _deCara(String z, double x, double pz, double y, {double escala = 1, double luz = 1, bool siempre = false}) {
  final l = sqrt(x * x + pz * pz), t = _zona(z), d = V3(pz / l, 0, -x / l) * (t.ancho * escala / 2), o = V3(x, y, pz);
  return _Cara(z, o - d, o + d, o - d + V3(0, t.alto * escala, 0), luz: luz, siempre: siempre);
}

/// El alero de una pared del lado de la casa gris ([casa]) o del otro, visto desde abajo.
_Cara _volado(String z, double x0, double x1, double y, double yBorde, double sale, bool casa, {double luz = 1}) => casa
    ? _Cara(z, V3(x0, y, _frente), V3(x1, y, _frente), V3(x0, yBorde, _frente - sale), luz: luz)
    : _Cara(z, V3(x1, y, -_frente), V3(x0, y, -_frente), V3(x1, yBorde, -_frente + sale), luz: luz);

final List<_Cara> _sueloVista = () {
  const l = 8.6;
  final s = <_Cara>[_Cara('vAsfalto', const V3(-90, -.05, -90), const V3(90, -.05, -90), const V3(-90, -.05, 90), luz: .72)];
  for (var i = -3; i <= 5; i++) {
    s.add(_piso('vAsfalto', i * l - l / 2, i * l + l / 2, -l / 2, l / 2, 0, espejo: i.isOdd));
  }
  // El callejón del otro lado, de cemento.
  for (var i = 0; i < 4; i++) {
    final z1 = -_borde - .02 - i * 5.0;
    s.add(_Cara('vPatio', V3(_callejon1, .01, z1), V3(_callejon0, .01, z1), V3(_callejon1, .01, z1 - 5), u0: i.isOdd ? 1 : 0, u1: i.isOdd ? 0 : 1, luz: .95));
  }
  void aceras(double x0, double x1, bool casa, String bordillo, {bool agua = false}) {
    final n = ((x1 - x0) / 4.3).round(), p = (x1 - x0) / n;
    for (var i = 0; i < n; i++) {
      final a = x0 + i * p, b = a + p, e = i.isOdd, u = e ? 1.0 : 0.0;
      if (agua) s.add(casa ? _Cara('vCuneta', V3(a, .004, _borde - .5), V3(b, .004, _borde - .5), V3(a, .004, _borde), u0: u, u1: 1 - u) : _Cara('vCuneta', V3(b, .004, -_borde + .5), V3(a, .004, -_borde + .5), V3(b, .004, -_borde), u0: u, u1: 1 - u));
      s
        ..add(casa ? _piso('vAcera', a, b, _borde, _frente, _acera, espejo: e) : _Cara('vAcera', V3(b, _acera, -_borde), V3(a, _acera, -_borde), V3(b, _acera, -_frente), u0: u, u1: 1 - u))
        ..add(_pared(bordillo, a, b, _borde, 0, _acera, casa));
    }
  }

  aceras(_finIzq, -4.2, true, 'vBordillo');
  aceras(-4.2, 8.8, true, 'vBordillo');
  aceras(8.8, _finDer, true, 'vBordillo', agua: true);
  aceras(_finIzq, -4.2, false, 'vBordilloAzul', agua: true);
  aceras(-4.2, _callejon0, false, 'vBordillo');
  aceras(_callejon1, _finDer, false, 'vBordillo');
  s
    // Los patios de adelante.
    ..add(_piso('vPatio', 3.5, 9.6, _frente, _frente + _hondo, _acera))
    ..add(_Cara('vPatio', const V3(-4.2, _acera, -_frente), const V3(-9.7, _acera, -_frente), const V3(-4.2, _acera, -_frente - _hondo), luz: .95))
    ..add(_Cara('vGrama', const V3(-9.7, _acera, -_frente + .5), const V3(-15.4, _acera, -_frente + .5), const V3(-9.7, _acera, -_frente - _hondo)))
    ..add(_Cara('vPatio', const V3(-15.4, _acera, -_frente), const V3(_finIzq, _acera, -_frente), const V3(-15.4, _acera, -_frente - _hondo), luz: .95))
    ..add(_piso('vTiza', -3.3, 3.3, -3.3, 3.3, 0));
  return s;
}();

final _ladoGrisVista = [
  // Las dos puntas de la calle.
  _Grupo(_finIzq, _finIzq, [_traves('vFinIzq', _finIzq, -12, 12, 0, 5.4, false)]),
  _Grupo(_finDer, _finDer, [_traves('vFinDer', _finDer, -12, 12, 0, 5.4, true)]),
  _Grupo(-25.5, -16.5, [_pared('vAmarilla', -25, -16.5, _frente, _acera, 3.6, true)]),
  _Grupo(-16.5, -11, [_pared('vMenta', -16.5, -11, _frente, _acera, 5.9, true)]),
  _Grupo(-11, -3.5, [
    _traves('vLadrillo', -11, _frente, _frente + 8, 2.6, 5.7, false),
    _Cara('vTanque', const V3(-9.95, 2.85, _frente + .5), const V3(-8.89, 2.85, _frente + 1.56), const V3(-9.95, 4.1, _frente + .5)),
    _pared('vBajita', -11, -3.5, _frente, _acera, 2.94, true),
    _volado('vAlero', -7.6, -3.55, 2.62, 2.48, 1.1, true, luz: .8),
  ]),
  _Grupo(-3.5, 3.5, [
    // Por la ventana y el portón se ve hacia adentro: el cuarto, el piso rojo y la camioneta.
    _pared('vDentro', -3.45, 3.45, _frente + 2.8, _acera, 2.59, true),
    _traves('vDentro', -3.45, _frente, _frente + 2.8, _acera, 2.59, false, luz: .5),
    _traves('vDentro', 3.45, _frente, _frente + 2.8, _acera, 2.59, true, luz: .5),
    _piso('vPisoRojo', -3.45, 0, _frente, _frente + 2.8, _acera + .06, luz: .7),
    _piso('vPisoRojo', 0, 3.45, _frente, _frente + 2.8, _acera + .06),
    _traves('vJeepLado', .12, _frente + .55, _frente + 2.75, _acera + .06, 1.85, true),
    _traves('vJeepLado', 1.98, _frente + .55, _frente + 2.75, _acera + .06, 1.85, false),
    _pared('vJeep', .05, 2.05, _frente + .5, _acera + .04, 1.98, true),
    _traves('vGrisLado', -3.5, _frente, _frente + 8, _acera, 4.44, true),
    _traves('vGrisLado', 3.5, _frente, _frente + 8, _acera, 4.44, false),
    _Cara('vPatio', const V3(-.62, .02, _borde - .15), const V3(2.15, .02, _borde - .15), const V3(-.62, .22, _frente), u1: .6),
    _pared('vGris', -3.5, 3.5, _frente, _acera, 4.44, true),
    _volado('vAlero', -3.75, 3.75, 4.32, 4.50, .7, true),
  ]),
  _Grupo(3.5, 9.6, [
    _pared('vAtras', 3.5, 9.5, _frente + 11, 2.2, 4.6, true),
    _pared('vBlanca', 3.5, 9.6, _frente + _hondo, _acera, 4.04, true),
    _traves('vMuroBlanco', 9.6, _frente, _frente + _hondo, _acera, 2.95, true),
    // La rampa de la puerta.
    _Cara('vPatio', const V3(5.0, _acera, _frente + .7), const V3(7.3, _acera, _frente + .7), const V3(5.0, .30, _frente + _hondo), luz: .85),
  ]),
  _Grupo(9.6, 14.6, [
    _pared('vDentro', 9.6, 14.6, _frente + 3, _acera, 2.9, true, u0: 0, u1: .4),
    _traves('vMuroBlanco', 14.6, _frente, _frente + 3, _acera, 2.9, true, luz: .45),
    _pared('vCarport', 9.6, 14.6, _frente, _acera, 3.14, true),
    _volado('vAlero', 9.5, 15.2, 2.86, 2.78, 1.0, true, luz: .75),
  ]),
  _Grupo(14.6, 36.6, [_pared('vHileraA', 14.6, 36.6, _frente, _acera, 3.54, true)]),
  _Grupo(36.6, _finDer, [_pared('vHileraA', 36.6, _finDer, _frente, _acera, 3.54, true, u0: .12, u1: .64)]),
];

final _ladoPortonVista = [
  _Grupo(_finIzq, -15.4, [
    _pared('vMuroBlanco', _finIzq, -24, _frente + 2.4, _acera, 2.6, false, luz: .72),
    _traves('vMuroBlanco', -16, -_frente - 8, -_frente - 2.4, _acera, 3.1, false, luz: .85),
    _pared('vRejas', -24, -16, _frente + 2.4, _acera, 3.54, false),
  ]),
  _Grupo(-13.6, -4.2, [_pared('vAzul', -13.6, -4.2, _frente + _hondo, _acera, 3.84, false)]),
  _Grupo(-4.2, 3.4, [
    // Detrás de los barrotes del portón está la casa azul marino.
    _pared('vAzulFondo', -4.2, 3.4, _frente + 3, _acera, 3.04, false),
    _traves('vAzulFondo', -4.15, -_frente - 3, -_frente, _acera, 3.04, false, luz: .7),
    _traves('vAzulFondo', 3.35, -_frente - 3, -_frente, _acera, 3.04, true, luz: .7),
    _piso('vPatio', -4.2, 3.4, -_frente - 3, -_frente, _acera + .01, luz: .7),
    _traves('vMuroBlanco', -4.2, -_frente - _hondo, -_frente, _acera, 3.04, true, luz: .85),
    _pared('vPorton', -4.2, 3.4, _frente, _acera, 3.24, false),
  ]),
  _Grupo(3.4, _callejon0, [
    _piso('vPatio', 3.4, _callejon0, -_frente - 2.6, -_frente, _acera + .01, luz: .8),
    _pared('vCremaFondo', 3.4, _callejon0, _frente + 2.6, _acera, 2.89, false),
    _traves('vMuroBlanco', 3.42, -_frente - 2.6, -_frente, _acera, 2.89, false, luz: .5),
    _traves('vMuroBlanco', _callejon0, -_frente - 9, -_frente - 2.6, _acera, 2.89, false, luz: .7),
    _pared('vCrema', 3.4, _callejon0, _frente, _acera, 2.89, false),
    _volado('vAlero', 3.4, _callejon0 + .3, 2.72, 2.66, .7, false, luz: .75),
  ]),
  _Grupo(_callejon0, _callejon1, [_pared('vMuroBlanco', _callejon0 - 3, _callejon1 + 3, 24, 0, 2.6, false, luz: .7)]),
  _Grupo(_callejon1, 18, [
    // El hastial, de ida y vuelta; lo de abajo lo tapa la pared rosada.
    _Cara('vEsquinaLado', const V3(_callejon1, 0, -_frente - 4.5), const V3(_callejon1, 0, -_frente - 9), const V3(_callejon1, 3.9, -_frente - 4.5), u0: 1, u1: 0),
    _traves('vRosa', _callejon1, -_frente - 13, -_frente - 4.5, 0, 2.65, true),
    // El techo pardo, que baja hacia la calle.
    _Cara('vTecho', const V3(18.2, 2.56, -_frente + .5), const V3(_callejon1 - .1, 2.56, -_frente + .5), const V3(18.2, 3.90, -_frente - 4.5)),
    _traves('vEsquinaLado', _callejon1, -_frente - 4.5, -_frente, 0, 3.9, true),
    _pared('vEsquina', _callejon1, 18, _frente, _acera, 2.84, false),
  ]),
  _Grupo(18, 24, [_pared('vTurquesa', 18, 24, _frente, _acera, 3.44, false)]),
  _Grupo(24, _finDer, [_pared('vHileraB', 24, 47, _frente, _acera, 3.54, false)]),
];

final _fondoVista = [
  // El sol, que se está poniendo detrás del portón blanco.
  _deCara('vSol', -8, -56, -5, siempre: true),
  // Matas a lo lejos, todo alrededor.
  for (var i = 0; i < 12; i++)
    () {
      V3 en(int k) => V3(sin(k / 12 * 2 * pi) * 74, -1, cos(k / 12 * 2 * pi) * 74);
      final a = en(i), e = i.isOdd ? 1.0 : 0.0;
      return _Cara('vArboleda', a, en(i + 1), a + const V3(0, 8, 0), u0: e, u1: 1 - e, siempre: true);
    }(),
  _deCara('vMangos', 23, 34, 0, escala: .9, luz: .9),
  _deCara('vMangos', -11, 19, 0, escala: 1.05),
  _deCara('vTorre', 25, -27, 0),
  _pared('vObra', -8.6, .4, _frente + 9, 2.9, 5.5, false),
];

const _sueltosVista = <_Suelto>[
  (z: 'vPoste', x: -23.0, z0: 4.8, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vPoste', x: -12.6, z0: 4.8, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vPosteDoble', x: 12.6, z0: 5.0, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vPoste', x: 27.0, z0: 4.8, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vPoste', x: 40.0, z0: 4.8, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vCabilla', x: 3.85, z0: 6.0, y: _acera, mira: 0.0, gira: 9.0),
  (z: 'vCabilla', x: 8.3, z0: 6.0, y: _acera, mira: 0.0, gira: 9.0),
  (z: 'vAviso', x: 8.95, z0: 6.2, y: _acera, mira: pi + .35, gira: .5),
  (z: 'vMedidor', x: 9.6, z0: 6.0, y: _acera, mira: pi + .2, gira: .6),
  (z: 'vBalde', x: 4.2, z0: 8.7, y: _acera, mira: 0.0, gira: 9.0),
  (z: 'vBolardo', x: -11.2, z0: -5.4, y: _acera, mira: 0.0, gira: 9.0),
  (z: 'vSedan', x: 24.0, z0: -3.0, y: 0.0, mira: -pi / 2, gira: .4),
  (z: 'vCarro', x: 37.0, z0: -3.0, y: 0.0, mira: -pi / 2, gira: .4),
  (z: 'vPerro', x: 16.5, z0: 1.2, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vMonte', x: -2.6, z0: -4.2, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vMonte', x: .9, z0: -4.2, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vMonte', x: 2.3, z0: -4.2, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vMonte', x: -6.8, z0: -4.2, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vMonte', x: 13.0, z0: -4.2, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vMonte', x: 5.6, z0: 4.2, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vMonte', x: 8.0, z0: 4.2, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'vMonte', x: -20.0, z0: 4.4, y: 0.0, mira: 0.0, gira: 9.0),
];

/// El bus, parado frente a la casa de al lado.
final _bus = _Volumen(const Rect.fromLTRB(-11.8, 1.95, -4.2, 4.15), [
  _piso('vSombra', -12.2, -3.8, 1.65, 4.28, .01),
  // El techo por dentro, que asoma en las esquinas redondeadas.
  _Cara('vMuroBlanco', const V3(-11, 2.78, 2.0), const V3(-4.25, 2.78, 2.0), const V3(-11, 2.78, 4.1), v0: .4, v1: .6, siempre: true),
  _pared('vBusLado', -11.8, -4.2, -4.15, 0, 2.95, false, u0: 1, u1: 0, luz: .85),
  _pared('vBusLado', -11.8, -4.2, 1.95, 0, 2.95, true),
  _traves('vBusAtras', -4.2, 1.95, 4.15, 0, 2.95, false),
]);

final _tendidosVista = [
  for (final (i, y) in const [5.5, 5.75, 6.0, 6.5, 6.8, 7.1].indexed) ...[
    (V3(-12.6, y, 4.8 + i * .06), V3(12.6, y + .2, 5.0 + i * .06), .75 + .10 * (i * 7 % 3)),
    (V3(12.6, y + .2, 5.0 + i * .06), V3(27, y, 4.8 + i * .06), .6),
    (V3(27, y, 4.8 + i * .06), V3(40, y, 4.8 + i * .06), .6),
    (V3(-12.6, y, 4.8 + i * .06), V3(-23, y, 4.8 + i * .06), .5),
  ],
  // Las acometidas de las casas.
  (const V3(12.6, 5.9, 5.0), const V3(3.6, 4.3, 6.2), .35),
  (const V3(12.6, 5.8, 5.0), const V3(9.6, 3.0, 6.4), .2),
  (const V3(12.6, 6.1, 5.0), const V3(3.4, 3.2, -6.6), .5),
  (const V3(12.6, 6.2, 5.0), const V3(14.5, 4.0, -9.5), .5),
  (const V3(12.6, 6.4, 5.0), const V3(-6.4, 3.6, -9.4), .7),
  (const V3(-12.6, 6.0, 4.8), const V3(-3.4, 4.3, 6.2), .3),
  (const V3(-12.6, 6.2, 4.8), const V3(-17, 3.4, -8.6), .5),
];

final planoVista = Plano._('vista_hermosa', _zonasVista, cielo: 'vCielo', suelo: _sueloVista, lados: [_ladoGrisVista, _ladoPortonVista], fondo: _fondoVista, sueltos: _sueltosVista, volumenes: [_bus], tendidos: _tendidosVista);
