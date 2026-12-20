/// La Calle Páez: qué dibujos lleva y dónde va cada cosa.
part of 'calle.dart';

/// Todos los dibujos, ya acomodados en el atlas, y el alto que ocupan. Al cambiar algo hay que
/// volver a hornear.
final _zonasPaez = _acomodar([
  Zona('casa', 6.9, 4.0, 130),
  Zona('muro', 9.0, 3.1, 112),
  Zona('patio', 9.4, 7.6, 62),
  Zona('rosa', 9.5, 5.4, 70),
  Zona('concreto', 8, 5.2, 36),
  Zona('turquesa', 6, 3.8, 80),
  Zona('murito', 6, 1.15, 80),
  Zona('crema', 9.55, 3.9, 88),
  Zona('blanco', 8.5, 3.6, 60),
  Zona('blancoPuerta', 8.5, 3.6, 80),
  Zona('naranja', 11.5, 2.9, 48),
  Zona('verdeLado', 8, 5.6, 52),
  Zona('verdeFrente', 8, 5.6, 52),
  Zona('hilera', 22, 4.5, 26),
  Zona('fondoIzq', 34, 5.6, 22),
  Zona('fondoDer', 26, 5, 22),
  Zona('cerroA', 110, 24, 8),
  Zona('cerroB', 110, 24, 8),
  Zona('cielo', 100, 18, 10),
  Zona('asfalto', 8.6, 8.6, 76),
  Zona('tiza', 6.6, 6.6, 84),
  Zona('acera', 4.3, 2.0, 100),
  Zona('bordillo', 4.3, .16, 100),
  Zona('teja', 2, .34, 100),
  Zona('tejaVieja', 2, .34, 100),
  Zona('moto', 2.1, 1.3, 150),
  Zona('camion', 2.5, 2.8, 46),
  Zona('carro', 1.9, 1.5, 50),
  Zona('poste', .34, 8, 40),
]);

/// Hacia +x la calle se abre a la derecha en una curva suave mientras baja apenas. Todo se arma como si fuera recta y plana, y esto
/// lo lleva a su sitio: desde [_inicioCurva], con radio [_radio] hasta doblar [_giroTotal].
const _inicioCurva = 9.0, _radio = 62.0, _giroTotal = .85, _bajada = .045, _suave = 20.0;

double _anguloEn(double x) => ((x - _inicioCurva) / _radio).clamp(0.0, _giroTotal);

V3 _dobla(V3 p) {
  final s = p.x - _inicioCurva;
  if (s <= 0) return p;
  final a = _anguloEn(p.x), recto = max(0.0, s - _radio * _giroTotal), ca = cos(a), sa = sin(a);
  // La pendiente entra poco a poco, a lo largo de [_suave] metros.
  final cae = s < _suave ? _bajada * s * s / (2 * _suave) : _bajada * (s - _suave / 2);
  return V3(_inicioCurva + _radio * sa + recto * ca + p.z * sa, p.y - cae, -_radio * (1 - ca) - recto * sa + p.z * ca);
}

/// Las casas de un dibujo largo, cada una derecha en su pedazo de la curva. [cortes]: dónde termina
/// cada una en el dibujo (m).
List<_Cara> _casas(String z, double x0, double alto, bool casa, List<double> cortes) => [
  for (var i = 1; i < cortes.length; i++)
    () {
      final w = _zona(z).ancho, a = cortes[i - 1], b = cortes[i];
      return casa ? _pared(z, x0 + a, x0 + b, _frente, _acera, alto, true, u0: a / w, u1: b / w).doblada : _pared(z, x0 + w - b, x0 + w - a, _frente, _acera, alto, false, u0: a / w, u1: b / w).doblada;
    }(),
];

/// Un alero de tejas que sale [sale] de la pared, a lo largo de la calle.
List<_Cara> _alero(String z, double x0, double x1, double y, double sale, bool casa) => [
  for (var i = 0; i < ((x1 - x0) / 2).ceil(); i++)
    if (casa)
      _Cara(z, V3(x0 + i * 2, y, _frente - sale), V3(min(x1, x0 + i * 2 + 2), y, _frente - sale), V3(x0 + i * 2, y + .26, _frente), u1: min(1, (x1 - x0 - i * 2) / 2))
    else
      _Cara(z, V3(x1 - i * 2, y, -_frente + sale), V3(max(x0, x1 - i * 2 - 2), y, -_frente + sale), V3(x1 - i * 2, y + .26, -_frente), u1: min(1, (x1 - x0 - i * 2) / 2)),
];

final List<_Cara> _sueloPaez = () {
  const l = 8.6;
  // Debajo de todo, la tierra que se pierde hacia los cerros.
  // Del lado de la bajada va cuesta abajo con ella, llena de monte.
  const baja = _inicioCurva + _suave / 2;
  final s = <_Cara>[
    _Cara('asfalto', const V3(-90, -.05, -90), const V3(baja, -.05, -90), const V3(-90, -.05, 90), luz: .72),
    _Cara('cerroA', const V3(baja, -.05, 90), const V3(baja, -.05, -90), const V3(90, -.05 - _bajada * (90 - baja), 90), v0: .1, v1: .4, luz: .8, siempre: true),
  ];
  void baldosas(int i0, int i1, int j0, int j1) {
    for (var i = i0; i <= i1; i++) {
      for (var j = j0; j <= j1; j++) {
        s.add(_piso('asfalto', i * l - l / 2, i * l + l / 2, j * l - l / 2, j * l + l / 2, 0, espejo: i.isOdd, espejoZ: j.isOdd));
      }
    }
  }

  baldosas(-7, 0, 0, 0);
  // La bajada, en tajadas para que la curva salga redonda.
  for (var q = 0; q < 33; q++) {
    final x = l / 2 + q * l / 4, u = q % 4 / 4, e = (q ~/ 4).isEven;
    s.add(_Cara('asfalto', V3(x, 0, -l / 2), V3(x + l / 4, 0, -l / 2), V3(x, 0, l / 2), u0: e ? 1 - u : u, u1: e ? .75 - u : u + .25, siempre: true).doblada);
  }
  baldosas(-2, -2, -4, -1); // La calle que cruza.
  baldosas(-2, -2, 1, 4);
  void aceras(double x0, double x1, bool casa) {
    final n = ((x1 - x0) / 4.3).round(), p = (x1 - x0) / n;
    for (var i = 0; i < n; i++) {
      final a = x0 + i * p, b = a + p, e = i.isOdd;
      s
        ..add(casa ? _piso('acera', a, b, _borde, _frente, _acera, espejo: e) : _Cara('acera', V3(b, _acera, -_borde), V3(a, _acera, -_borde), V3(b, _acera, -_frente), u0: e ? 1 : 0, u1: e ? 0 : 1))
        ..add(_pared('bordillo', a, b, _borde, 0, _acera, casa));
    }
  }

  // En la bajada siguen por debajo de las casas: así no queda un hueco entre la curva y las paredes.
  for (var q = 0; q < 31; q++) {
    final x = l + q * l / 4, y = x + l / 4, u = q.isEven ? .5 : 1.0;
    s
      ..add(_Cara('acera', V3(x, _acera, _borde), V3(y, _acera, _borde), V3(x, _acera, _frente + .6), u0: u - .5, u1: u).doblada)
      ..add(_Cara('acera', V3(y, _acera, -_borde), V3(x, _acera, -_borde), V3(y, _acera, -_frente - .6), u0: u - .5, u1: u).doblada)
      ..add(_pared('bordillo', x, y, _borde, 0, _acera, true, u0: u - .5, u1: u).doblada)
      ..add(_pared('bordillo', x, y, _borde, 0, _acera, false, u0: u - .5, u1: u).doblada);
  }
  aceras(-12.9, l, true);
  aceras(-55.9, -21.5, true);
  aceras(-12.9, l, false);
  aceras(-55.9, -21.5, false);
  s
    ..add(_Cara('acera', const V3(4.5, _acera, -_frente), const V3(-4.5, _acera, -_frente), const V3(4.5, _acera, -10.2), luz: .86))
    ..add(_piso('acera', 3.45, 9.5, _frente, 8.2, _acera, luz: .9))
    ..add(_piso('tiza', -3.3, 3.3, -3.3, 3.3, 0));
  return s;
}();

final _ladoCasaPaez = [
  _Grupo(-55, -21.5, [_pared('hilera', -55, -33, _frente, _acera, 4.2, true, luz: .92), _pared('blanco', -33, -21.5, _frente, _acera, 3.6, true, luz: .95)]),
  _Grupo(-12.9, -3.45, [_pared('crema', -12.9, -3.45, _frente, _acera, 3.9, true), ..._alero('teja', -12.9, -3.45, 3.72, .34, true)]),
  _Grupo(-3.45, 3.45, [
    _traves('concreto', 3.45, _frente, 8.2, _acera, 4.0, false),
    _pared('casa', -3.45, 3.45, _frente, _acera, 4.0, true),
    // El escalón de la entrada y el alero viejo.
    _Cara('acera', const V3(-3.45, .30, _frente - .42), const V3(3.45, .30, _frente - .42), const V3(-3.45, .30, _frente), v0: .6, v1: .9),
    _Cara('bordillo', const V3(-3.45, _acera, _frente - .42), const V3(3.45, _acera, _frente - .42), const V3(-3.45, .30, _frente - .42)),
    ..._alero('tejaVieja', -3.50, 3.50, 2.90, .34, true),
  ]),
  _Grupo(3.45, 9.5, [_pared('turquesa', 3.45, 9.5, 8.2, _acera, 3.8, true), _pared('murito', 3.45, 9.5, _frente, _acera, 1.15, true)]),
  _Grupo(55, 77, _casas('hilera', 55, 4.5, true, const [0, 7, 14, 22]).reversed.toList()),
  _Grupo(21, 55, _casas('fondoIzq', 21, 5.6, true, const [0, 4, 8.75, 13.5, 20, 27, 34]).reversed.toList()),
  _Grupo(9.5, 21, [_traves('concreto', 9.5, _frente, 13, _acera, 2.9, true).doblada, ..._casas('naranja', 9.5, 2.9, true, const [0, 5.2, 11.5])]),
];

final _ladoMuroPaez = [
  _Grupo(-57, -21.5, [
    _pared('hilera', -51.5, -29.5, _frente, _acera, 4.5, false),
    _traves('verdeLado', -21.5, -14.3, -_frente, 0, 5.6, false),
    _pared('verdeFrente', -29.5, -21.5, _frente, _acera, 5.6, false),
  ]),
  _Grupo(-12.9, -4.5, [_pared('blancoPuerta', -12.9, -4.5, _frente, _acera, 3.6, false)]),
  _Grupo(-4.5, 4.5, [_pared('patio', -4.7, 4.7, 10.2, 0, 7.6, false), _traves('concreto', 4.5, -14.3, -_frente, _acera, 5.2, true), _traves('concreto', -4.5, -14.3, -_frente, _acera, 3.6, false, luz: .95), _pared('muro', -4.5, 4.5, _frente, _acera, 3.2, false), ..._alero('teja', -4.6, 4.6, 3.02, .22, false)]),
  _Grupo(4.5, 14, [_pared('rosa', 4.5, 14, _frente, _acera, 5.4, false).doblada]),
  _Grupo(14, 43, [..._casas('hilera', 21, 4.5, false, const [0, 7, 14, 22]), _pared('blanco', 14, 21, _frente, _acera, 3.4, false, luz: .85).doblada]),
];

V3 _enCerro(double centro, int k, double y) {
  final a = centro + (k / 12 - .5) * 1.75;
  return V3(sin(a) * 75, y, cos(a) * 75);
}

final _fondoPaez = [
  // Los cerros, a los dos lados de la calle.
  for (final (z, centro) in const [('cerroA', pi / 2), ('cerroB', -pi / 2)])
    for (var i = 0; i < 12; i++) _Cara(z, _enCerro(centro, i, centro > 0 ? -4 : -2), _enCerro(centro, i + 1, centro > 0 ? -4 : -2), _enCerro(centro, i, 25), u0: i / 12, u1: (i + 1) / 12, siempre: true),
  _Cara('fondoDer', const V3(-58, 0, -13), const V3(-58, 0, 13), const V3(-58, 5, -13)),
];

/// Lo suelto: de pie y más o menos de cara a la cámara. [gira]: cuánto puede voltearse a mirarla.
const _sueltosPaez = <_Suelto>[
  (z: 'carro', x: 31.5, z0: 3.3, y: 0.0, mira: -pi / 2, gira: .4),
  (z: 'camion', x: 26.0, z0: 2.9, y: 0.0, mira: -pi / 2, gira: .4),
  (z: 'carro', x: -33.0, z0: 2.9, y: 0.0, mira: pi / 2, gira: .4),
  (z: 'poste', x: -12.2, z0: 4.75, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'poste', x: 9.9, z0: 4.75, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'poste', x: -5.0, z0: -4.85, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'poste', x: -23.0, z0: -4.9, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'poste', x: 27.0, z0: -4.9, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'moto', x: -2.45, z0: 5.05, y: _acera, mira: pi, gira: .55),
];

/// Los cables de la luz (desde, hasta y cuánto cuelgan): van de poste a poste y algunos cruzan.
final _tendidosPaez = [
  for (final (i, y) in const [5.05, 5.25, 5.42, 5.9, 6.1].indexed) ...[
    (V3(-12.2, y, 4.75 + i * .06), V3(9.9, y + .1, 4.75 + i * .06), .95 + .08 * (i * 7 % 3)),
    (V3(9.9, y + .1, 4.75 + i * .06), V3(27, y + 1.4, -4.9), .8),
    (V3(-12.2, y, 4.75), V3(-40, y, 5.2 + i * .05), 1.1),
  ],
  (const V3(-5.0, 6.6, -4.85), const V3(9.9, 6.0, 4.75), .5),
  (const V3(-5.0, 6.9, -4.85), const V3(-12.2, 6.3, 4.75), .5),
  (const V3(-5.0, 6.7, -4.85), const V3(27, 7.4, -4.9), .7),
  (const V3(-5.0, 6.7, -4.85), const V3(-23, 6.5, -4.9), .7),
  (const V3(-12.2, 6.0, 4.75), const V3(-23, 6.2, -4.9), .5),
  (const V3(-12.2, 6.2, 4.75), const V3(-23, 6.8, -4.9), .4),
];

final planoPaez = Plano._('calle', _zonasPaez, suelo: _sueloPaez, lados: [_ladoCasaPaez, _ladoMuroPaez], fondo: _fondoPaez, sueltos: _sueltosPaez, tendidos: _tendidosPaez, dobla: _dobla, angulo: _anguloEn);
