/// La Fábrica: una nave industrial de dos pisos que se va llenando de agua. Hacia +z, la pared de los tubos; a
/// la izquierda (-x) la escalera y el rellano; a la derecha (+x), la plataforma. Las cadenas y el agua, que se
/// mueven, las dibuja pintor_fabrica.dart. Los dibujos los pinta herramientas/pintar_fabrica.dart; al cambiar
/// algo hay que volver a hornear.
part of 'calle.dart';

final _zonasFabrica = _acomodar([
  Zona('fCielo', 40, 18, 5),
  Zona('fMuroA', 10, 8, 68),
  Zona('fMuroB', 10, 8, 68),
  Zona('fMuroC', 8, 8, 68),
  Zona('fTecho', 10, 8, 44),
  Zona('fPiso', 5, 4, 80),
  Zona('fRing', 5.8, 5.8, 122),
  Zona('fPlat', 2 * medioPlatFabrica, 2 * medioPlatFabrica, 170),
  Zona('fBajo', 2 * medioPlatFabrica, 2 * medioPlatFabrica, 70),
  Zona('fCanto', 2 * medioPlatFabrica, .24, 150),
  Zona('fPeldano', .8, .32, 150),
  Zona('fContra', .8, .26, 150),
  Zona('fZanca', 4.1, .30, 100),
  Zona('fBaranda', 1.6, 1.0, 140),
  Zona('fCelosia', .36, 2.4, 130),
  Zona('fColumna', .8, 8, 74),
  Zona('fTubo', 8, .42, 74),
  Zona('fViga', 7, .34, 80),
  Zona('fRegla', .6, 2.5, 160),
  Zona('fBarriles', 1.9, 1.35, 120),
]);

/// Lo mismo que las reglas dicen en combate_fabrica.dart (una prueba revisa que cuadren).
const altoFabrica = 2.6, xPlatFabrica = 4.35, zPlatFabrica = 2.2, medioPlatFabrica = 1.60;
const xRellanoFabrica = -3.35, medioRellanoFabrica = .60, xEscaleraFabrica = -3.3, z0EscaleraFabrica = -1.7, z1EscaleraFabrica = 1.5;

/// La nave por dentro (m).
const naveX0 = -8.0, naveX1 = 12.0, naveZ0 = -8.0, naveZ1 = 8.0, naveAlto = 8.0;

/// De dónde cuelgan las cadenas.
const altoVigaFabrica = 6.6;

/// Las piezas que pueden quedar delante o detrás de un peleador (ver [Calle.pieza]).
const piezaPlataforma = 0, piezaRellano = 1, piezaEscalera = 2, piezaPatas = 3; // 4: las del rellano.

/// Una caja: qué dibujo lleva a los lados, arriba y abajo (null: esa cara no se ve nunca).
List<_Cara> _cajon(double x0, double x1, double y0, double y1, double z0, double z1, String lado, {String? techo, String? bajo, double luz = 1, bool siempre = false}) => [
  if (bajo != null) _Cara(bajo, V3(x1, y0, z0), V3(x0, y0, z0), V3(x1, y0, z1), luz: luz),
  if (techo != null) _Cara(techo, V3(x0, y1, z0), V3(x1, y1, z0), V3(x0, y1, z1), luz: luz),
  _Cara(lado, V3(x0, y0, z0), V3(x1, y0, z0), V3(x0, y1, z0), luz: luz, siempre: siempre),
  _Cara(lado, V3(x1, y0, z1), V3(x0, y0, z1), V3(x1, y1, z1), luz: luz * .92, siempre: siempre),
  _Cara(lado, V3(x0, y0, z1), V3(x0, y0, z0), V3(x0, y1, z1), luz: luz * .80, siempre: siempre),
  _Cara(lado, V3(x1, y0, z0), V3(x1, y0, z1), V3(x1, y1, z0), luz: luz * .86, siempre: siempre),
];

/// Una columna de celosía, de [a] m de lado.
_Volumen _columnaRoja(double x, double z, [double a = .8]) => _Volumen(Rect.fromCenter(center: Offset(x, z), width: a, height: a), _cajon(x - a / 2, x + a / 2, 0, naveAlto, z - a / 2, z + a / 2, 'fColumna', siempre: true));

/// Una pata de la plataforma o del rellano: dos celosías cruzadas.
List<_Cara> _pata(double x, double z, double alto) => [
  _Cara('fCelosia', V3(x - .18, 0, z), V3(x + .18, 0, z), V3(x - .18, alto, z), siempre: true),
  _Cara('fCelosia', V3(x, 0, z - .18), V3(x, 0, z + .18), V3(x, alto, z - .18), siempre: true, luz: .8),
];

/// Una baranda entre dos puntos del piso, de un metro de alto.
_Cara _baranda(V3 a, V3 b, {double u1 = 1}) => _Cara('fBaranda', a, b, a + const V3(0, 1, 0), siempre: true, u1: u1);

const _px0 = xPlatFabrica - medioPlatFabrica, _px1 = xPlatFabrica + medioPlatFabrica, _pz0 = zPlatFabrica - medioPlatFabrica, _pz1 = zPlatFabrica + medioPlatFabrica;
const _rx0 = xRellanoFabrica - medioRellanoFabrica, _rx1 = xRellanoFabrica + medioRellanoFabrica, _rz1 = zPlatFabrica + medioRellanoFabrica;
const _ex0 = xEscaleraFabrica - .4, _ex1 = xEscaleraFabrica + .4, _escalones = 10;
const _huella = (z1EscaleraFabrica - z0EscaleraFabrica) / _escalones, _sube = altoFabrica / _escalones;

final planoFabrica = Plano._(
  'fabrica',
  _zonasFabrica,
  cielo: 'fCielo',
  suelo: [
    for (var i = 0; i < 4; i++)
      for (var j = 0; j < 4; j++) _piso('fPiso', naveX0 + i * 5.0, naveX0 + i * 5.0 + 5, naveZ0 + j * 4.0, naveZ0 + j * 4.0 + 4, 0, espejo: i.isEven, espejoZ: j.isEven),
    _piso('fRing', -2.9, 2.9, -2.9, 2.9, 0),
  ],
  lados: const [],
  fondo: [
    for (var i = 0; i < 2; i++) ...[
      // El techo, visto desde abajo.
      for (var j = 0; j < 2; j++)
        _Cara('fTecho', V3(naveX0 + i * 10 + 10, naveAlto, naveZ0 + j * 8), V3(naveX0 + i * 10, naveAlto, naveZ0 + j * 8), V3(naveX0 + i * 10 + 10, naveAlto, naveZ0 + j * 8 + 8)),
      _Cara(i == 0 ? 'fMuroA' : 'fMuroB', V3(naveX0 + i * 10, 0, naveZ1), V3(naveX0 + i * 10 + 10, 0, naveZ1), V3(naveX0 + i * 10, naveAlto, naveZ1)),
      _Cara(i == 0 ? 'fMuroA' : 'fMuroB', V3(naveX1 - i * 10, 0, naveZ0), V3(naveX1 - i * 10 - 10, 0, naveZ0), V3(naveX1 - i * 10, naveAlto, naveZ0), luz: .86),
      _Cara('fMuroC', V3(naveX0, 0, naveZ0 + i * 8), V3(naveX0, 0, naveZ0 + i * 8 + 8), V3(naveX0, naveAlto, naveZ0 + i * 8), luz: .92),
      _Cara('fMuroC', V3(naveX1, 0, naveZ1 - i * 8), V3(naveX1, 0, naveZ1 - i * 8 - 8), V3(naveX1, naveAlto, naveZ1 - i * 8), luz: .92),
    ],
    // La regla del agua, en la pared del fondo.
    _Cara('fRegla', const V3(-.3, 0, naveZ1 - .04), const V3(.3, 0, naveZ1 - .04), const V3(-.3, 2.5, naveZ1 - .04)),
    // La viga de las cadenas y dos tubos que cruzan la nave.
    ..._cajon(naveX0, naveX1, 7.2, 7.62, 5.2, 5.62, 'fTubo', bajo: 'fTubo'),
    ..._cajon(naveX0, naveX1, 6.9, 7.32, -5.6, -5.18, 'fTubo', bajo: 'fTubo', luz: .9),
    ..._cajon(-3.5, 3.5, altoVigaFabrica, altoVigaFabrica + .34, zPlatFabrica - .14, zPlatFabrica + .14, 'fViga', bajo: 'fViga'),
  ],
  sueltos: [
    for (final (x, z, m) in const [(-6.6, 6.3, 2.6), (9.6, 5.4, -2.4), (6.6, -6.4, -.4), (-5.8, -6.2, .7)]) (z: 'fBarriles', x: x, z0: z, y: 0.0, mira: m, gira: .5),
  ],
  tendidos: const [],
  volumenes: [
    for (final (x, z) in const [(-6.2, 3.9), (-1.9, 6.4), (2.0, 6.4), (8.4, 5.6), (-4.0, -6.2), (2.4, -6.4), (8.6, -4.6)]) _columnaRoja(x, z),
  ],
  luces: [
    for (final (x, z) in const [(-5.0, 7.7), (0.0, 7.7), (5.0, 7.7), (10.0, 7.7), (-4.0, -7.7), (2.0, -7.7), (8.0, -7.7)]) (o: V3(x, 5.6, z), r: 1.5, color: 0xffffe2b0, fuerza: .70),
  ],
  piezas: [
    [
      ..._cajon(_px0, _px1, altoFabrica - .24, altoFabrica, _pz0, _pz1, 'fCanto', techo: 'fPlat', bajo: 'fBajo'),
    ],
    [
      ..._cajon(_rx0, _rx1, altoFabrica - .18, altoFabrica, z1EscaleraFabrica, _rz1, 'fCanto', techo: 'fPlat', bajo: 'fBajo'),
      _baranda(const V3(_rx0, altoFabrica, _rz1), const V3(_rx1, altoFabrica, _rz1), u1: .75),
      _baranda(const V3(_rx0, altoFabrica, z1EscaleraFabrica), const V3(_rx0, altoFabrica, _rz1), u1: .8),
    ],
    [
      for (var i = 0; i < _escalones; i++) ...[
        _Cara('fContra', V3(_ex0, i * _sube, z0EscaleraFabrica + i * _huella), V3(_ex1, i * _sube, z0EscaleraFabrica + i * _huella), V3(_ex0, (i + 1) * _sube, z0EscaleraFabrica + i * _huella), siempre: true, luz: .82),
        _Cara('fPeldano', V3(_ex0, (i + 1) * _sube, z0EscaleraFabrica + i * _huella), V3(_ex1, (i + 1) * _sube, z0EscaleraFabrica + i * _huella), V3(_ex0, (i + 1) * _sube, z0EscaleraFabrica + (i + 1) * _huella), siempre: true),
      ],
      for (final x in const [_ex0, _ex1]) ...[
        _Cara('fZanca', V3(x, -.06, z0EscaleraFabrica), V3(x, altoFabrica - .06, z1EscaleraFabrica), V3(x, .24, z0EscaleraFabrica), siempre: true),
        for (var i = 0; i < 2; i++)
          _baranda(V3(x, .24 + i * altoFabrica / 2, z0EscaleraFabrica + i * (z1EscaleraFabrica - z0EscaleraFabrica) / 2), V3(x, .24 + (i + 1) * altoFabrica / 2, z0EscaleraFabrica + (i + 1) * (z1EscaleraFabrica - z0EscaleraFabrica) / 2)),
      ],
    ],
    [
      for (final x in const [_px0 + .2, _px1 - .2])
        for (final z in const [_pz0 + .2, _pz1 - .2]) ..._pata(x, z, altoFabrica - .24),
    ],
    [
      for (final x in const [_rx0 + .2, _rx1 - .2]) ..._pata(x, _rz1 - .2, altoFabrica - .18),
    ],
  ],
);
