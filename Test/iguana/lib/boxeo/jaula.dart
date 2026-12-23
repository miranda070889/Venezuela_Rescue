/// La Jaula: un octágono de malla en el patio de unos galpones abandonados, de noche, con la gente alrededor.
/// Los dibujos los pinta herramientas/pintar_jaula.dart; al cambiar algo hay que volver a hornear.
part of 'calle.dart';

final _zonasJaula = _acomodar([
  Zona('jLona', 7.4, 7.4, 124),
  Zona('jPiso', 8, 8, 60),
  Zona('jMuroA', 11, 6.4, 78),
  Zona('jMuroB', 11, 6.4, 78),
  Zona('jMuroC', 11, 6.4, 78),
  Zona('jMuroD', 11, 6.4, 78),
  Zona('jMalla', 2.72, altoMallaJaula, 132),
  Zona('jPuerta', 2.72, altoMallaJaula, 132),
  Zona('jCartel', 1.36, .64, 150),
  Zona('jGenteA', 4.4, 2.35, 128),
  Zona('jGenteB', 4.4, 2.35, 128),
  Zona('jGenteC', 4.4, 2.35, 128),
  Zona('jCarro', 2.1, 1.6, 140),
  Zona('jBarril', .8, 1.05, 150),
  Zona('jCauchos', 1.3, 1.15, 120),
  Zona('jTorre', 1.9, 6.8, 54),
  Zona('jCielo', 100, 18, 10),
]);

/// La malla: lo mismo que las reglas dicen en combate_malla.dart (aquí no se sabe de reglas; una prueba
/// revisa que sean iguales).
const altoMallaJaula = 3.5, lejosMallaJaula = 3.28;

const _patio = 11.0;

final _fondoJaula = [
  // Cuatro galpones, dos dibujos en cada lado.
  _Cara('jMuroA', const V3(-_patio, 0, _patio), const V3(0, 0, _patio), const V3(-_patio, 6.4, _patio)),
  _Cara('jMuroB', const V3(0, 0, _patio), const V3(_patio, 0, _patio), const V3(0, 6.4, _patio)),
  _Cara('jMuroC', const V3(_patio, 0, _patio), const V3(_patio, 0, 0), const V3(_patio, 6.4, _patio)),
  _Cara('jMuroD', const V3(_patio, 0, 0), const V3(_patio, 0, -_patio), const V3(_patio, 6.4, 0)),
  _Cara('jMuroB', const V3(_patio, 0, -_patio), const V3(0, 0, -_patio), const V3(_patio, 6.4, -_patio)),
  _Cara('jMuroA', const V3(0, 0, -_patio), const V3(-_patio, 0, -_patio), const V3(0, 6.4, -_patio)),
  _Cara('jMuroD', const V3(-_patio, 0, -_patio), const V3(-_patio, 0, 0), const V3(-_patio, 6.4, -_patio)),
  _Cara('jMuroC', const V3(-_patio, 0, 0), const V3(-_patio, 0, _patio), const V3(-_patio, 6.4, 0)),
];

final _sueloJaula = [
  for (var i = -2; i < 2; i++)
    for (var j = -2; j < 2; j++) _piso('jPiso', i * 8.0, i * 8.0 + 8, j * 8.0, j * 8.0 + 8, 0, espejo: i.isEven, espejoZ: j.isEven),
  _piso('jLona', -3.7, 3.7, -3.7, 3.7, 0),
];

/// Algo alrededor de la jaula, a [r] m del centro, hacia [a] grados, mirándola.
_Suelto _alrededor(String z, double r, double a, {double y = 0, double gira = .5}) {
  final g = a * pi / 180;
  return (z: z, x: r * sin(g), z0: r * cos(g), y: y, mira: g + pi, gira: gira);
}

const _barriles = [(4.55, 22.5), (4.55, 112.5), (4.55, 202.5), (4.55, 292.5)];
const _torres = [(9.4, 45.0), (9.4, 135.0), (9.4, 225.0), (9.4, 315.0)];
const _carros = [(9.0, 8.0), (9.0, 172.0), (9.2, 262.0)];

final _sueltosJaula = <_Suelto>[
  for (var i = 0; i < 8; i++) ...[
    _alrededor(const ['jGenteA', 'jGenteB', 'jGenteC'][i % 3], 5.05, i * 45.0, gira: .25),
    _alrededor(const ['jGenteC', 'jGenteA', 'jGenteB'][i % 3], 6.3, i * 45.0 + 22.5, y: .12, gira: .25),
    _alrededor(const ['jGenteB', 'jGenteC', 'jGenteA'][i % 3], 7.5, i * 45.0 + 4, y: .32, gira: .25),
  ],
  for (final (r, a) in _barriles) _alrededor('jBarril', r, a, gira: 9),
  for (final (r, a) in _torres) _alrededor('jTorre', r, a),
  for (final (r, a) in _carros) _alrededor('jCarro', r, a),
  _alrededor('jCauchos', 4.6, 67.5, gira: 9),
  _alrededor('jCauchos', 4.6, 247.5, gira: 9),
];

V3 _en(double r, double a, double y) => V3(r * sin(a * pi / 180), y, r * cos(a * pi / 180));

/// Lo que alumbra: los reflectores de las torres, los faros y los bombillos de las guirnaldas.
final _lucesJaula = <_Luz>[
  for (final (r, a) in _torres) (o: _en(r - .1, a, 6.2), r: 1.9, color: 0xfffff0cc, fuerza: .95),
  for (final (r, a) in _carros)
    for (final l in const [-.66, .66]) (o: _en(r - .1, a, .78) + V3(cos(a * pi / 180), 0, -sin(a * pi / 180)) * l, r: .75, color: 0xffeaf2ff, fuerza: .80),
  for (final (i, (r, a)) in _torres.indexed)
    for (var k = 1; k < 10; k++) (o: _cuelgaEn(_en(r, a, 5.6), _en(_torres[(i + 1) % 4].$1, _torres[(i + 1) % 4].$2, 5.6), .9, k / 10) - const V3(0, .1, 0), r: .30, color: k % 3 == 0 ? 0xffff8a50 : 0xffffd890, fuerza: .85),
];

final _tendidosJaula = [
  for (var i = 0; i < 4; i++) (_en(_torres[i].$1, _torres[i].$2, 5.6), _en(_torres[(i + 1) % 4].$1, _torres[(i + 1) % 4].$2, 5.6), .9),
];

final planoJaula = Plano._(
  'jaula',
  _zonasJaula,
  cielo: 'jCielo',
  suelo: _sueloJaula,
  lados: const [],
  fondo: _fondoJaula,
  sueltos: _sueltosJaula,
  tendidos: _tendidosJaula,
  luces: _lucesJaula,
  fuegos: [for (final (r, a) in _barriles) _en(r, a, .92)],
  malla: [for (var i = 0; i < 8; i++) _panel(i)],
  carteles: [_cartel(6)],
);

/// Un cartel amarrado por dentro al lado [i].
_Cara _cartel(int i) {
  final a = i * pi / 4, n = V3(sin(a), 0, cos(a)), l = V3(cos(a), 0, -sin(a)) * .68, o = n * (lejosMallaJaula - .01) + const V3(0, 1.0, 0) + l * .35;
  return _Cara('jCartel', o - l, o + l, o - l + const V3(0, .64, 0));
}

/// Un lado de la jaula, visto desde adentro.
_Cara _panel(int i) {
  final a = i * pi / 4, n = V3(sin(a), 0, cos(a)), l = V3(cos(a), 0, -sin(a)) * (lejosMallaJaula * tan(pi / 8) + .005), o = n * lejosMallaJaula;
  return _Cara(i == 5 ? 'jPuerta' : 'jMalla', o - l, o + l, o - l + const V3(0, altoMallaJaula, 0), siempre: true);
}
