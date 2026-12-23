/// El Vacío: un disco de concreto arrancado que flota sobre una ciudad de playa, al atardecer. El mar queda
/// hacia +z, y la ciudad y los cerros, hacia -z. Los dibujos los pinta herramientas/pintar_vacio.dart; al
/// cambiar algo hay que volver a hornear.
part of 'calle.dart';

final _zonasVacio = _acomodar([
  Zona('eCielo', 200, 18, 10),
  Zona('eDisco', 6.6, 6.6, 150),
  Zona('eCanto', 2.0, .55, 110),
  Zona('eRoca', 2.4, 2.4, 80),
  Zona('eMar', 40, 40, 10),
  Zona('ePlaya', 80, 40, 12),
  Zona('eCuadraA', 40, 40, 13),
  Zona('eCuadraB', 40, 40, 13),
  Zona('eLejos', 160, 160, 3),
  Zona('eTorreA', 16, 44, 11),
  Zona('eTorreB', 16, 44, 11),
  Zona('eTorreC', 16, 44, 11),
  Zona('eTorreD', 16, 44, 11),
  Zona('eAzotea', 16, 16, 11),
  Zona('ePalma', 8, 11, 17),
  Zona('eNube', 26, 9, 13),
  Zona('eBarco', 18, 9, 14),
  Zona('eNoria', 34, 38, 7),
  Zona('eGaviota', 1.6, .8, 60),
]);

/// El borde del disco: lo mismo que las reglas dicen en combate_vacio.dart (una prueba revisa que cuadren).
const radioDisco = 3.2;

/// Qué tan abajo queda la ciudad.
const _abajo = -48.0;

/// Una caja con cuatro paredes y azotea: un edificio.
_Volumen _torre(double x, double z, double ancho, double fondo, double alto, String cara) {
  const y = _abajo;
  final x0 = x - ancho / 2, x1 = x + ancho / 2, z0 = z - fondo / 2, z1 = z + fondo / 2, t = y + alto;
  return _Volumen(Rect.fromLTRB(x0, z0, x1, z1), [
    // La que mira al mar recibe el sol.
    _Cara(cara, V3(x1, y, z1), V3(x0, y, z1), V3(x1, t, z1)),
    _Cara(cara, V3(x0, y, z0), V3(x1, y, z0), V3(x0, t, z0), luz: .56),
    _Cara(cara, V3(x1, y, z0), V3(x1, y, z1), V3(x1, t, z0), luz: .80),
    _Cara(cara, V3(x0, y, z1), V3(x0, y, z0), V3(x0, t, z1), luz: .72),
    _Cara('eAzotea', V3(x0, t, z0), V3(x1, t, z0), V3(x0, t, z1), luz: .92),
  ]);
}

/// Los edificios: x, z, ancho, fondo, alto y cuál fachada. Ninguno queda debajo del disco ni pegado a él.
const _edificios = [
  // La primera línea, frente a la playa.
  (-118.0, 4.0, 18.0, 14.0, 38.0, 'eTorreB'), (-92.0, 2.0, 16.0, 16.0, 62.0, 'eTorreA'), (-66.0, 5.0, 20.0, 14.0, 44.0, 'eTorreC'), (-42.0, 2.0, 15.0, 15.0, 54.0, 'eTorreD'),
  (42.0, 3.0, 16.0, 14.0, 47.0, 'eTorreA'), (64.0, 5.0, 14.0, 14.0, 66.0, 'eTorreC'), (90.0, 2.0, 22.0, 15.0, 40.0, 'eTorreB'), (118.0, 4.0, 16.0, 16.0, 57.0, 'eTorreD'),
  // Las de atrás, cada vez más altas.
  (-104.0, -34.0, 16.0, 16.0, 50.0, 'eTorreC'), (-74.0, -36.0, 18.0, 16.0, 70.0, 'eTorreD'), (-46.0, -32.0, 14.0, 14.0, 40.0, 'eTorreB'), (-20.0, -46.0, 16.0, 16.0, 58.0, 'eTorreA'),
  (12.0, -42.0, 18.0, 14.0, 43.0, 'eTorreC'), (40.0, -38.0, 15.0, 15.0, 72.0, 'eTorreB'), (72.0, -34.0, 16.0, 16.0, 52.0, 'eTorreD'), (102.0, -38.0, 18.0, 18.0, 64.0, 'eTorreA'),
  (-90.0, -76.0, 18.0, 18.0, 60.0, 'eTorreA'), (-52.0, -78.0, 20.0, 16.0, 80.0, 'eTorreC'), (-14.0, -86.0, 16.0, 16.0, 66.0, 'eTorreD'), (22.0, -80.0, 18.0, 18.0, 84.0, 'eTorreA'),
  (58.0, -78.0, 16.0, 16.0, 56.0, 'eTorreC'), (94.0, -82.0, 20.0, 16.0, 74.0, 'eTorreB'),
];

final _sueloVacio = [
  // Lo lejano, estirado: la bruma lo tapa casi todo.
  for (var i = -4; i < 4; i++) ...[
    for (var j = 0; j < 4; j++) _piso('eMar', i * 320.0, i * 320.0 + 320, 60 + j * 320.0, 380 + j * 320.0, _abajo, espejo: i.isEven, espejoZ: j.isEven, luz: .96),
    for (var j = 1; j < 5; j++) _piso('eLejos', i * 160.0, i * 160.0 + 160, 20 - j * 160.0, 180 - j * 160.0, _abajo, espejo: i.isEven, espejoZ: j.isEven, luz: .92),
  ],
  // El mar, la playa y las cuadras de cerca.
  for (var i = -5; i < 5; i++) ...[
    for (var j = 0; j < 4; j++) _piso('eMar', i * 40.0, i * 40.0 + 40, 60 + j * 40.0, 100 + j * 40.0, _abajo, espejo: i.isEven, espejoZ: j.isEven),
    for (var j = 1; j < 5; j++) _piso((i * 3 + j * 5) % 7 == 2 ? 'eCuadraB' : 'eCuadraA', i * 40.0, i * 40.0 + 40, 20 - j * 40.0, 60 - j * 40.0, _abajo, espejo: i.isEven, espejoZ: (i + j).isEven),
  ],
  for (var i = -5; i < 5; i++) _piso('ePlaya', i * 80.0, i * 80.0 + 80, 20, 60, _abajo, espejo: i.isEven),
];

_Suelto _enElAire(String z, double x, double z0, double y, {double gira = 9}) => (z: z, x: x, z0: z0, y: y, mira: atan2(-x, -z0), gira: gira);

final _sueltosVacio = <_Suelto>[
  for (var i = 0; i < 26; i++) _enElAire('ePalma', -130 + i * 10.4 + 3 * sin(i * 2.3), 25.5 + 1.2 * sin(i * 1.7), _abajo),
  for (var i = 0; i < 12; i++) _enElAire('ePalma', -100 + i * 18.0 + 5 * sin(i * 3.1), 33 + 3 * sin(i * 2.2), _abajo),
  _enElAire('eNoria', -26, 34, _abajo, gira: .5),
  _enElAire('eBarco', 46, 118, _abajo),
  _enElAire('eBarco', -70, 165, _abajo),
  _enElAire('eBarco', 8, 230, _abajo),
  for (final (x, z, y) in const [(-30.0, 26.0, -19.0), (38.0, -16.0, -15.0), (24.0, 44.0, -23.0), (-44.0, -30.0, -10.0), (6.0, -62.0, 6.0), (-68.0, 40.0, 13.0), (74.0, 30.0, 17.0), (60.0, -70.0, 20.0)]) _enElAire('eNube', x, z, y),
  for (var i = 0; i < 7; i++) _enElAire('eGaviota', 13 * sin(i * .9), 13 * cos(i * .9), -5.0 + 1.3 * (i % 4)),
];

/// Las nubes se corren despacio, y las gaviotas dan vueltas.
(double, double, double) _seMueve(_Suelto s, double t) {
  if (s.z == 'eNube') return (s.x + 7 * sin(t * .035 + s.z0), s.y, s.z0);
  if (s.z != 'eGaviota') return (s.x, s.y, s.z0);
  final a = atan2(s.x, s.z0) + t * .16, r = 13 + 4 * sin(t * .21 + s.x);
  return (r * sin(a), s.y + .5 * sin(t * .8 + s.x), r * cos(a));
}

V3 _anillo(int i, double r, double y) => V3(r * sin(i * pi / 12), y, r * cos(i * pi / 12));

/// El disco: el canto y, por debajo, la roca de donde lo arrancaron.
final _isla = [
  for (var i = 0; i < 24; i++) ...[
    for (final (r0, y0, r1, y1, luz) in const [(3.12, -.52, 2.55, -1.45, .74), (2.55, -1.45, 1.55, -2.75, .60), (1.55, -2.75, .06, -4.3, .48)])
      _Cara._en(_Cara('eRoca', V3.cero, const V3(1, 0, 0), const V3(0, 1, 0), luz: luz, u0: i.isEven ? 0 : 1, u1: i.isEven ? 1 : 0), _anillo(i + 1, r1, y1), _anillo(i, r1, y1), _anillo(i, r0, y0), _anillo(i + 1, r0, y0)),
    _Cara('eCanto', _anillo(i + 1, radioDisco, -.55), _anillo(i, radioDisco, -.55), _anillo(i + 1, radioDisco, 0), luz: .80 + .16 * cos(i * pi / 12)),
  ],
  _piso('eDisco', -3.3, 3.3, -3.3, 3.3, 0),
];

final planoVacio = Plano._(
  'vacio',
  _zonasVacio,
  cielo: 'eCielo',
  suelo: _sueloVacio,
  lados: const [],
  fondo: const [],
  sueltos: _sueltosVacio,
  tendidos: const [],
  volumenes: [for (final (x, z, a, f, h, cara) in _edificios) _torre(x, z, a, f, h, cara)],
  luces: const [(o: V3(60, 34, 560), r: 150, color: 0xffffa050, fuerza: .62)],
  isla: _isla,
  bruma: 0xffe8a98c,
);
