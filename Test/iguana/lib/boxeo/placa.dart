/// La Placa: el techo de una casa, con el barrio alrededor. Qué dibujos lleva y dónde va cada cosa.
///
/// Las fotos dan la vuelta completa. Midiendo las cosas que se repiten de una a otra salió el rumbo de cada una:
/// 0° es el techo de lámina (+z), y se cuenta hacia la derecha: 31° el poste, 73° la esquina de la casa vecina,
/// 111° donde empieza el muro, 204° donde termina, 228° el tronco del mango, 281° donde se abre el potrero y
/// 298° la chimenea de ladrillo. El piso de la placa es y = 0; el suelo del barrio queda abajo.
part of 'calle.dart';

/// Al cambiar algo hay que volver a hornear.
final _zonasPlaca = _acomodar([
  Zona('pTecho', 8.2, 8.6, 88),
  Zona('pTiza', 6.6, 6.6, 84),
  Zona('pBajo', 5.4, 6.9, 60),
  Zona('pLamina', 7.7, 8.8, 66),
  Zona('pPlateado', 4.4, 6.6, 46),
  Zona('pTira', 5.6, 2.4, 66),
  Zona('pMuroBajo', 6.9, 2.2, 80),
  Zona('pMuroAlto', 6.3, 1.1, 104),
  Zona('pVecino', 6.8, 2.1, 90),
  Zona('pNegro', 5.6, 2.4, 46),
  Zona('pAzotea', 4.2, 8.4, 40),
  Zona('pPretil', 7.7, .38, 90),
  Zona('pPretilTope', 7.7, .36, 90),
  Zona('pTeja', 5.4, 4.6, 60),
  Zona('pTejaGris', 4.8, 3.8, 56),
  Zona('pCasaAzul', 5.6, 2.4, 66),
  Zona('pRosada', 9.4, 4.2, 62),
  Zona('pVerde', 7.4, 3.6, 56),
  Zona('pAzulBlanca', 5.6, 3.6, 50),
  Zona('pBloqueBeige', 4.4, 3.4, 44),
  Zona('pApartamentos', 7, 3.4, 40),
  Zona('pCobertizo', 6.4, 3.4, 46),
  Zona('pPuebloA', 23, 4.8, 40),
  Zona('pPuebloB', 23, 4.8, 40),
  Zona('pLejos', 40, 7, 18),
  Zona('pPinos', 27, 12, 30),
  Zona('pMango', 9, 11, 62),
  Zona('pMangoMata', 9, 8.6, 62),
  Zona('pMangoFondo', 11, 12, 34),
  Zona('pRetono', 2.6, 2.8, 80),
  Zona('pArbol', 6.4, 6, 42),
  Zona('pBloques', 12.6, 2.2, 56),
  Zona('pPotrero', 18, 18, 28),
  Zona('pTierra', 14, 14, 22),
  Zona('pMata', 2.6, 2.2, 52),
  Zona('pArbolito', 3, 3, 46),
  Zona('pTorre', 4, 9, 28),
  Zona('pPoste', 2, 8.6, 62),
  Zona('pCielo', 100, 18, 10),
  Zona('pChimenea', .76, .60, 130),
  Zona('pBloque', .50, .25, 130),
  Zona('pBloqueTope', .50, .22, 60),
  Zona('pChimeneaTope', .76, .76, 60),
  Zona('pTubo', .5, .62, 120),
  Zona('pAire', 1.25, 1.0, 130),
  Zona('pMarco', 1.2, .95, 90),
  Zona('pSaco', 1.7, .55, 100),
  Zona('pReja', 3.4, 1.05, 90),
  Zona('pCabillas', .5, .6, 90),
  Zona('pBolsa', .5, .36, 110),
  Zona('pListones', 2.4, .7, 80),
  Zona('pAzoteaCosas', 3.4, 1.15, 84),
  Zona('pPerro', .95, .72, 100),
  Zona('pCarro', 3.4, 1.4, 50),
]);

/// El punto que está a [r] m del centro hacia el rumbo [g] (grados, hacia la derecha del techo de lámina).
V3 _rumbo(double g, double r, double y) => V3(sin(g * pi / 180) * r, y, cos(g * pi / 180) * r);

/// De pie, de un rumbo a otro, mirando hacia el centro.
_Cara _arco(String z, double g0, double g1, double r, double y0, double y1, {bool espejo = false, double luz = 1}) {
  final a = _rumbo(g0, r, y0);
  return _Cara(z, a, _rumbo(g1, r, y0), a + V3(0, y1 - y0, 0), u0: espejo ? 1 : 0, u1: espejo ? 0 : 1, luz: luz);
}

_Cara _enRumbo(String z, double g, double r, double y, {double escala = 1, double luz = 1}) {
  final p = _rumbo(g, r, 0);
  return _deCara(z, p.x, p.z, y, escala: escala, luz: luz);
}

const _suelo0 = -3.3;

/// Los bordes de la placa, y hasta dónde llega el techo hundido de al lado.
const _oeste = -4.5, _este = 3.7, _norte = 4.2, _sur = -4.4, _vecinoX = 9.1, _tiraZ = 2.4;

/// De lejos a cerca: aquí nada se ordena solo, y la cámara nunca pasa de lo primero que rodea a la placa.
final _fondoPlaca = <_Cara>[
  // El suelo del barrio, de tierra, y el potrero, que sube un poco hasta los pinos.
  for (var i = -4; i < 4; i++)
    for (var j = -4; j < 4; j++) _piso('pTierra', i * 14.0, i * 14.0 + 14, j * 14.0, j * 14.0 + 14, _suelo0 - .02, espejo: i.isOdd, espejoZ: j.isOdd, luz: .92),
  for (var i = 0; i < 3; i++)
    for (var j = -3; j < (i == 0 ? 1 : 2); j++)
      () {
        const l = 18.0, k = .7071;
        V3 en(double f, double d) => V3(-k * f + k * d, _suelo0 + .064 * f, k * f + k * d);
        final f = i * l - 4, d = j * l - 5, e = i.isOdd != j.isOdd ? 1.0 : 0.0;
        return _Cara('pPotrero', en(f, d), en(f, d + l), en(f + l, d), u0: e, u1: 1 - e);
      }(),
  // Las matas del horizonte.
  for (var i = 0; i < 8; i++) _arco('pLejos', -22.5 + i * 45.0, 22.5 + i * 45.0, 52, _suelo0, 3.7, espejo: i.isOdd),
  _arco('pPinos', 248, 285, 48, -.4, 12.4, luz: .92),
  _arco('pPinos', 279, 316, 47, -.4, 11.6, espejo: true),
  _arco('pPinos', 310, 342, 48, -.4, 9.8),
  for (final (g, r, e) in const [(292.0, 36.0, 1.0), (304.0, 31.0, .9), (318.0, 34.0, 1.1), (333.0, 28.0, 1.0), (343.0, 24.0, 1.2)]) _enRumbo('pArbolito', g, r, _suelo0 + .064 * r, escala: e),
  for (final (g, r) in const [(297.0, 20.0), (312.0, 24.0), (327.0, 18.0)]) _enRumbo('pMata', g, r, _suelo0 + .064 * r - .1, escala: .8),
  _enRumbo('pTorre', 16.7, 45, -2.6, escala: 1.05),
  // El barrio: dos filas de techos, cada una más cerca.
  _arco('pPuebloA', -11, 23, 40, _suelo0, 1.7, luz: .94),
  _arco('pPuebloB', 23, 57, 40, _suelo0, 1.7, luz: .94),
  _arco('pPuebloA', 57, 91, 40, _suelo0, 1.8, espejo: true, luz: .97),
  _arco('pPuebloB', 91, 125, 40, _suelo0, 1.8, espejo: true),
  _arco('pPuebloA', 125, 159, 40, _suelo0, 1.7),
  _enRumbo('pApartamentos', 79, 34, -2.2, escala: 1.05),
  _arco('pPuebloB', -4, 40, 29, _suelo0 - .6, .75, espejo: true),
  _arco('pPuebloA', 40, 84, 29, _suelo0 - .6, .6),
  _arco('pPuebloB', 84, 128, 29, _suelo0 - .6, .75),
  _enRumbo('pBloqueBeige', 91.5, 27, -2.6),
  _enRumbo('pAzulBlanca', 21.5, 27, -2.9),
  _enRumbo('pArbol', 130, 23, -1.8, escala: 1.05),
  _enRumbo('pCobertizo', 2, 21, -2.3),
  _enRumbo('pVerde', 25, 19.5, -3.2),
  _enRumbo('pRosada', 44, 19, -3.25),
  _enRumbo('pPoste', 30.6, 15.5, -4.6),
  _enRumbo('pCarro', 58, 15, _suelo0),
  // Los techos de la casa vecina.
  _Cara('pTeja', const V3(20, -.5, 9.4), const V3(20, -.5, 4.6), const V3(23.4, .5, 9.4), luz: 1.0),
  _enRumbo('pCasaAzul', 103, 17.5, -2.6),
  _Cara('pTeja', const V3(13.0, -1.15, 9.8), const V3(13.0, -1.15, 4.0), const V3(17.6, .10, 9.8)),
  _Cara('pTejaGris', const V3(13.8, -.85, 4.0), const V3(13.8, -.85, -.9), const V3(17.6, .0, 4.0)),
  // Detrás del muro: la casa a medio hacer, de bloques naranja.
  _pared('pBloques', -.9, 11.7, 8.6, -.62, 1.58, false),
  // Los mangos, de atrás hacia adelante.
  _arco('pMangoFondo', 176, 216, 16, _suelo0 - .4, 8.4, luz: .72),
  _arco('pMangoFondo', 212, 250, 15, _suelo0 - .4, 8.6, espejo: true, luz: .62),
  _arco('pMangoFondo', 246, 276, 15, _suelo0 - .4, 7.4, luz: .80),
  _enRumbo('pMangoMata', 193, 11.5, -2.6, luz: .74),
  _enRumbo('pMangoMata', 263, 10.4, _suelo0 - .5),
  _enRumbo('pMango', 229, 9.4, _suelo0 - .2),
  _enRumbo('pRetono', 242, 7.4, _suelo0 + 1.5),
];

final List<_Cara> _sueloPlaca = () {
  // Dónde queda el techo hundido: baja hacia la tira gris.
  const hondoN = -2.5, hondoS = -1.25;
  return <_Cara>[
    // El techo plateado y el de lámina.
    _Cara('pPlateado', const V3(2.1, -.35, 5.4), const V3(5.9, -1.15, 6.0), const V3(2.4, .10, 12.2)),
    _Cara('pLamina', const V3(-5.4, .34, _norte + .34), const V3(2.3, .34, _norte + .34), const V3(-5.4, .22, _norte + 9.4)),
    // El patio hundido, con sus paredes.
    _Cara('pBajo', const V3(_este, hondoS, _sur), const V3(_vecinoX, hondoS, _sur), const V3(_este, hondoN, _tiraZ)),
    _Cara('pNegro', const V3(_este, hondoN, _tiraZ), const V3(_vecinoX, hondoN, _tiraZ), const V3(_este, -.12, _tiraZ)),
    _Cara('pVecino', const V3(_vecinoX, hondoN - .1, _tiraZ), const V3(_vecinoX, hondoN - .1, _sur), const V3(_vecinoX, -.5, _tiraZ)),
    _Cara('pAzotea', const V3(_vecinoX - .06, -.5, 3.9), const V3(_vecinoX - .06, -.5, _sur), const V3(_vecinoX + 4.2, -.42, 3.9)),
    _Cara('pTira', const V3(_este, -.10, _tiraZ), const V3(_vecinoX, -.52, _tiraZ), const V3(_este, -.10, 4.8)),
    // El borde de la placa, visto desde afuera.
    _Cara('pNegro', const V3(_este, hondoN, _sur), const V3(_este, hondoN, _tiraZ), const V3(_este, 0, _sur)),
    _Cara('pNegro', const V3(_oeste, _suelo0, _norte), const V3(_oeste, _suelo0, _sur), const V3(_oeste, 0, _norte), luz: 1.5),
    // El muro: más bajo hacia la casa vecina, donde llega hasta el techo hundido.
    _pared('pMuroBajo', 2.2, _vecinoX, -_sur, -1.27, .93, false),
    _pared('pMuroAlto', -4.1, 2.2, -_sur, 0, 1.12, false),
    _piso('pTecho', _oeste, _este, _sur, _norte, 0),
    _piso('pTiza', -3.3, 3.3, -3.3, 3.3, 0),
    // Lo que está tirado en el piso.
    _Cara('pReja', const V3(1.2, .012, _sur + .06), const V3(-2.2, .012, _sur + .06), const V3(1.2, .012, _sur + 1.02), u0: 0, u1: 1, v0: 1, v1: 0, siempre: true),
    _Cara('pListones', const V3(-4.3, .012, 1.1), const V3(-3.5, .012, 3.3), const V3(-4.9, .012, 1.32), siempre: true),
    _Cara('pListones', const V3(3.3, .012, -1.4), const V3(3.4, .012, -3.6), const V3(3.95, .012, -1.4), siempre: true),
    // El pretil de cemento que aguanta la lámina.
    _pared('pPretil', -4.5, 3.2, _norte, 0, .38, true),
    _Cara('pPretilTope', const V3(-4.5, .38, _norte), const V3(3.2, .38, _norte), const V3(-4.5, .38, _norte + .36)),
  ];
}();

const _sueltosPlaca = <_Suelto>[
  (z: 'pTubo', x: -4.0, z0: .4, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'pAire', x: 2.75, z0: -3.95, y: 0.0, mira: -.25, gira: .7),
  (z: 'pMarco', x: 1.85, z0: -4.15, y: 0.0, mira: 0.0, gira: .5),
  (z: 'pSaco', x: .9, z0: -3.92, y: 0.0, mira: 0.0, gira: .5),
  (z: 'pCabillas', x: 3.45, z0: 1.75, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'pCabillas', x: 3.45, z0: -2.7, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'pCabillas', x: -4.2, z0: 3.85, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'pBolsa', x: -3.85, z0: -1.9, y: 0.0, mira: 0.0, gira: 9.0),
  (z: 'pPerro', x: 6.6, z0: -2.9, y: -1.55, mira: -pi / 2, gira: 1.0),
  (z: 'pAzoteaCosas', x: 9.5, z0: -2.7, y: -.5, mira: -pi / 2, gira: .3),
];

/// La chimenea de ladrillo con su bloque encima.
final _chimenea = _Volumen(const Rect.fromLTRB(-4.18, 2.62, -3.42, 3.38), [
  _traves('pChimenea', -4.18, 2.62, 3.38, 0, .60, false, luz: .62),
  _pared('pChimenea', -4.18, -3.42, -3.38, 0, .60, false, luz: .7),
  _piso('pChimeneaTope', -4.18, -3.42, 2.62, 3.38, .60),
  // Vista desde la placa: la de adelante y la del lado de la pelea.
  _pared('pChimenea', -4.18, -3.42, 2.62, 0, .60, true, luz: .85),
  _Cara('pChimenea', const V3(-3.42, 0, 2.62), const V3(-3.42, 0, 3.38), const V3(-3.42, .60, 2.62)),
  _traves('pBloqueTope', -4.03, 2.88, 3.12, .60, .85, false, luz: .62),
  _pared('pBloque', -4.03, -3.53, -3.12, .60, .85, false, luz: .7),
  _piso('pBloqueTope', -4.03, -3.53, 2.88, 3.12, .85),
  _pared('pBloque', -4.03, -3.53, 2.88, .60, .85, true, luz: .9),
  _Cara('pBloqueTope', const V3(-3.53, .60, 2.88), const V3(-3.53, .60, 3.12), const V3(-3.53, .85, 2.88), luz: .8),
]);

final List<(V3, V3, double)> _tendidosPlaca = () {
  final p = _rumbo(30.6, 15.5, 0);
  return [
    for (final (i, y) in const [2.7, 2.95, 3.5].indexed) ...[
      (V3(p.x - .5 + i * .3, y, p.z), _rumbo(-2.0 + i, 44, y + .3), .9),
      (V3(p.x - .5 + i * .3, y, p.z), _rumbo(62.0 + i, 36, y - .6), 1.1),
    ],
    (V3(p.x, 2.4, p.z), const V3(10.4, -.3, 3.4), .4),
  ];
}();

final planoPlaca = Plano._('placa', _zonasPlaca, cielo: 'pCielo', suelo: _sueloPlaca, lados: const [], fondo: _fondoPlaca, sueltos: _sueltosPlaca, volumenes: [_chimenea], tendidos: _tendidosPlaca);
