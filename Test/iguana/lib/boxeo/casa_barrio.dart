/// Las calles alrededor de La Casa, según las fotos de "calle 1b": la cuadra de la casa, el callejón ciego (hacia -x), la
/// calle de la derecha (la A, la que baja entre la casa azul y verde y la de las celosías) y la de la izquierda (la B,
/// entre el porche de las columnas y la casa de las rejas negras). Sin carros y sin gente.
///
/// "Derecha" e "izquierda", como las dice el dueño: parado en su puerta, mirando hacia afuera. Ejes y unidades, los de
/// casa_mapa.dart. Por ahora las dos calles terminan en su esquina ([bzFin]); la que las une ([bzCruce0] a [bzCruce1])
/// ya está puesta, para el día que se pueda dar la vuelta completa.
library;

import 'dart:math';

import 'casa_dentro.dart';
import 'motor3d.dart';
import 'obra.dart';

/// El asfalto de cada calle, de lado a lado, y el borde de afuera de sus aceras (donde empiezan las casas).
const axCalle0 = -21.8, axCalle1 = -15.4, axCasas0 = -23.2, axCasas1 = -13.6;
const bxCalle0 = 11.6, bxCalle1 = 17.8, bxCasas0 = 10.4, bxCasas1 = 19.2;

/// Hasta dónde se camina: el muro del callejón, el final de la cuadra, y las esquinas de las dos calles.
const bxFondo = -42.0, bxFinal = 31.5, bzEsquina = -54.6, bzFin = -56.6, bzCruce0 = -62.5, bzCruce1 = -56.0;

/// Lo alto de las aceras, y lo que se camina de este lado de la plaza.
const byAcera = .14, axPlaza = -33.4, azPlaza = -41.0;

/// La escalera de la casa naranja: abajo, el descanso, donde empieza y termina el tramo largo, y su altura arriba.
const ezBajo0 = 6.95, ezDescanso0 = 8.35, ezTramo0 = 9.35, ezTramo1 = 12.35, ezFin = 13.55, eyDescanso = 1.04, eyArriba = 3.20, exPared = -11.0, exTramo = -9.90, exBajo = -9.15;

const _a = byAcera, _s = Rumbo.s, _n = Rumbo.n, _e = Rumbo.e, _o = Rumbo.o;

/// Los colores de las fotos.
const _blanco = 0xf4f2ec, _crema = 0xefe4c6, _turquesa = 0x86d4cc, _gris = 0xb4b8bc, _cemento = 0xb0aca4, _teja = 0xffffff;

final barrio = _levanta();

Obra _levanta() {
  final b = Obra();
  _pisos(b);
  _naranja(b);
  _menta(b);
  _turquesaAlta(b);
  _cremaJardin(b);
  _callejon(b);
  _celosias(b);
  _calleAOeste(b);
  _plaza(b);
  _calleAEste(b);
  _azulYVerde(b);
  _portonAzul(b);
  _porcheColumnas(b);
  _calleBOeste(b);
  _rejasNegras(b);
  _calleBEste(b);
  _cuadraEste(b);
  _cruce(b);
  _postes(b);
  return b;
}

void _pisos(Obra b) {
  // El asfalto.
  b
    ..piso('hvAsfalto', bxFondo, 55, -4.3, 4.3, 0)
    ..piso('hvAsfalto', axCalle0, axCalle1, bzCruce1, -4.3, 0, desde: _e)
    ..piso('hvAsfalto', bxCalle0, bxCalle1, bzCruce1, -4.3, 0, desde: _e)
    ..piso('hvAsfalto', -58, 48, bzCruce0, bzCruce1, 0);
  // Las aceras, cada una con su borde hacia la calle.
  void acera(double x0, double x1, double z0, double z1, Rumbo desde, {int borde = 0xffffff, String q = 'hvBordillo'}) {
    b.piso('hvAcera', x0, x1, z0, z1, _a, desde: desde);
    switch (desde) {
      case _s:
        b.plano(q, _s, z0, x0, x1, 0, _a, tinte: borde);
      case _n:
        b.plano(q, _n, z1, x0, x1, 0, _a, tinte: borde);
      case _e:
        b.plano(q, _e, x1, z0, z1, 0, _a, tinte: borde);
      case _o:
        b.plano(q, _o, x0, z0, z1, 0, _a, tinte: borde);
    }
  }

  acera(bxFondo, -.62, 4.3, 6.3, _s);
  acera(2.60, 55, 4.3, 6.3, _s);
  acera(bxFondo, axCalle0, -6.3, -4.3, _n);
  acera(axCalle1, -4.2, -6.3, -4.3, _n, q: 'hvBordilloAzul');
  acera(-4.2, bxCalle0, -6.3, -4.3, _n);
  acera(bxCalle1, 55, -6.3, -4.3, _n);
  acera(axCasas0, axCalle0, bzCruce1, -6.3, _e);
  acera(axCalle1, axCasas1, bzCruce1, -6.3, _o);
  acera(bxCasas0, bxCalle0, bzCruce1, -6.3, _e);
  acera(bxCalle1, bxCasas1, bzCruce1, -6.3, _o);
  for (final (x, r) in const [(axCalle0, _e), (axCalle1, _o), (bxCalle0, _e), (bxCalle1, _o)]) {
    b.plano('hvBordillo', r, x, -6.3, -4.3, 0, _a);
  }
  for (final (x0, x1) in const [(-58.0, axCalle0), (axCalle1, bxCalle0), (bxCalle1, 48.0)]) {
    b.plano('hvBordillo', _s, bzCruce1, x0, x1, 0, _a);
  }
  b
    ..piso('hvAcera', axCasas1, bxCasas0, bzCruce1, bzEsquina, _a)
    ..piso('hvAcera', -58, axPlaza, bzCruce1, bzEsquina, _a)
    ..piso('hvAcera', bxCasas1, 48, bzCruce1, bzEsquina, _a)
    ..piso('hvAcera', -58, 48, -64.2, bzCruce0, _a, desde: _n)
    ..plano('hvBordillo', _n, bzCruce0, -58, 48, 0, _a);
  // Lo que se pisa al sur: las aceras y todo lo que hay detrás.
  double alto(double x, double z) => _a;
  b.suelos.addAll([(-60, axCalle0, bzCruce1, -4.3, alto), (axCalle1, bxCalle0, bzCruce1, -4.3, alto), (bxCalle1, 60, bzCruce1, -4.3, alto)]);
  // Hasta dónde se camina.
  b
    ..solido(bxFinal, bxFinal + 1, -1, 9, -9, 12, nada: true)
    ..solido(-60, 60, -1, 9, bzFin - 1, bzFin, nada: true);
  // La maleza que sale en las orillas.
  for (final (x, z) in const [(-6.8, -4.2), (-2.6, -4.2), (.9, -4.2), (5.9, 4.24), (8.0, 4.24), (-7.4, 4.24), (10.2, -4.2), (-14.8, -4.6), (-19.0, 4.24), (-29.0, 4.24), (21.0, -4.2), (24.6, 4.24)]) {
    b.plano('hvMonte', _s, z, x - .45, x + .45, 0, .32, siempre: true, estira: true, lejos: 26);
  }
  for (final (x, z) in const [(-15.3, -9.0), (-21.9, -14.0), (-15.3, -20.0), (-21.9, -27.5), (-21.9, -47.0), (11.5, -20.5), (17.9, -26.0), (11.5, -45.0), (17.9, -14.0)]) {
    b.plano('hvMonte', _e, x, z - .45, z + .45, 0, .32, siempre: true, estira: true, lejos: 26);
  }
}

// --- La cuadra, de este lado -------------------------------------------------------------------------------------

/// La casa naranja y su escalera (fotos 21, 31 y 32): cinco escalones anchos hasta el descanso, y de ahí un tramo derecho,
/// pegado a la pared blanca, hasta el piso de arriba.
void _naranja(Obra b) {
  const x1 = -4.15, z = 10.4;
  b
    ..piso('hvPatio', exPared, x1, 6.3, z, _a)
    ..plano('hvNaranja', _s, z, exTramo, x1, _a, 3.24, estira: true)
    ..caja('dBlanco', -4.95, x1 - .01, _a, 1.25, 6.35, 6.62, tinte: 0xd8b49c)
    ..plano('hvMedidor', _s, 6.34, -4.95, x1 - .01, _a, 1.25, estira: true)
    ..solido(exTramo, x1, -1, 3.4, z, dzAncho)
    ..solido(exTramo, dxIzq, -1, 2.75, dzAncho, 23.4)
    ..solido(exTramo, x1, 2.75, 3.4, dzAncho, 14);
  // El techo de lámina, con sus tubos y sus dos postes.
  b
    ..agua('hpPlateado', const V3(exTramo + .1, 2.72, 6.45), const V3(x1, 2.72, 6.45), const V3(exTramo + .1, 3.05, z), abajo: 'hpLamina', tinteAbajo: 0xa8a49c, grueso: .04, canto: 0xb8b4ac)
    ..solido(exTramo + .1, x1, 2.72, 3.05, 6.5, z);
  for (final z0 in const [6.55, 8.4, 10.2]) {
    b.viga('dBlanco', V3(exTramo + .1, 2.64 + (z0 - 6.45) * .083, z0), V3(x1, 2.64 + (z0 - 6.45) * .083, z0), .07, tinte: 0x9c9890);
  }
  for (final x in const [exTramo + .16, -7.2]) {
    b
      ..viga('dBlanco', V3(x, _a, 6.62), V3(x, 2.66, 6.62), .07, tinte: 0xc4c4c0)
      ..solido(x - .04, x + .04, -1, 2.7, 6.58, 6.66);
  }
  b.torno('dBlanco', -6.4, 8.0, const [(.002, 2.42), (.04, 2.45), (.05, 2.50), (.025, 2.58), (.02, 2.72)], n: 8);
  // La pared blanca de la escalera y los bloques de arriba son de la casa de al lado (ver [_menta]).
  // Los escalones de abajo: losas de concreto con el canto blanco.
  const n = 5, sube = (eyDescanso - _a) / n, huella = (ezDescanso0 - ezBajo0) / n;
  for (var i = 0; i < n; i++) {
    final y = _a + (i + 1) * sube, z0 = ezBajo0 + i * huella;
    b
      ..piso('hvAcera', exPared, exBajo, z0 - .03, z0 + huella, y, luz: .98, cuadro: const (1.85, .45))
      ..plano('dBlanco', _s, z0 - .03, exPared, exBajo, y - .07, y, tinte: 0xd4d0c8)
      ..plano('bRepello', _s, z0, exPared, exBajo, y - sube, y - .07, tinte: 0x8c8880)
      ..plano('bRepello', _e, exBajo, z0, z0 + huella, _a, y, tinte: 0xc0bcb4)
      ..solido(exPared, exBajo, -1, y - .10, z0, z0 + huella);
  }
  b.solido(exPared, exBajo, -1, eyDescanso - .05, ezDescanso0, ezTramo0);
  // El descanso: una losa gruesa, hueca por debajo.
  b
    ..caja('dBlanco', exPared, exBajo, eyDescanso - .15, eyDescanso, ezDescanso0, ezTramo0, tinte: 0xe0dcd2, solida: false, base: true, lados: 'ne')
    ..piso('hvAcera', exPared, exBajo, ezDescanso0 - .01, ezTramo0, eyDescanso + .004, cuadro: const (1.85, 1.0))
    ..caja('bBloque', exBajo - .22, exBajo - .02, _a, eyDescanso - .15, ezTramo0 - .24, ezTramo0 - .04, tinte: 0xa8a49c, solida: false, tapa: false)
    ..plano('hNegro', _e, exPared + .5, ezDescanso0, ezTramo0, _a, eyDescanso - .15, luz: 1.4);
  // El tramo largo: cada escalón es una losa que sale de la pared, y por debajo se ve la zanca.
  const m = 12, s2 = (eyArriba - eyDescanso) / m, h2 = (ezTramo1 - ezTramo0) / m;
  for (var i = 0; i < m; i++) {
    final y = eyDescanso + (i + 1) * s2, z0 = ezTramo0 + i * h2;
    b
      ..solido(exPared, exTramo, -1, y - .1, z0, z0 + h2)
      ..piso('hvAcera', exPared, exTramo, z0 - .03, z0 + h2, y, luz: .98, cuadro: const (1.1, .30))
      ..plano('dBlanco', _s, z0 - .03, exPared, exTramo, y - .06, y, tinte: 0xd4d0c8)
      ..plano('bRepello', _s, z0, exPared, exTramo, y - s2, y - .06, tinte: 0x8c8880)
      ..plano('dBlanco', _e, exTramo, z0 - .03, z0 + h2, y - .06, y, tinte: 0xe4e0d8)
      ..silueta('bRepello', _e, exTramo - .02, [(z0, max(_a, y - .06 - s2 * 1.6)), (z0 + h2, max(_a, y - .06 - s2 * .6)), (z0 + h2, y - .06), (z0, y - .06)], tinte: 0xa4a098);
  }
  // Debajo del tramo, el rincón oscuro con su ventana de barrotes.
  b
    ..silueta('bRepello', _e, exTramo - .30, const [(ezTramo0, _a), (z, _a), (z, eyDescanso + .55), (ezTramo0, eyDescanso - .2)], tinte: 0x6c6864, luz: .8)
    ..solido(exPared, exTramo, -1, eyArriba - .1, ezTramo1, ezFin);
  // Arriba: el pasillo, con la pared de la casa naranja de un lado y una puerta de hierro cerrada al fondo.
  b
    ..plano('bBloque', _o, exTramo, z, ezFin, 1.2, 4.35, tinte: 0xe8d4a8)
    ..plano('bBloque', _e, exTramo + .15, z, ezFin, 3.0, 4.35, tinte: 0xe8d4a8)
    ..plano('bBloque', _s, z, exTramo, exTramo + .15, 3.2, 4.35, tinte: 0xe8d4a8)
    ..piso('hGrisPlano', exTramo, exTramo + .15, z, ezFin, 4.35)
    ..piso('hvPatio', exPared, exTramo, ezTramo1, ezFin, eyArriba)
    ..plano('bBloque', _s, ezFin, exPared, exTramo + .15, 3.2, 5.6, tinte: 0xe8d4a8)
    ..vano('bPuerta', _s, ezFin, -10.90, -10.02, eyArriba, eyArriba + 2.05, tinte: 0x8494a0)
    ..solido(exTramo, exTramo + .15, 1.2, 4.6, z, ezFin)
    ..solido(exPared, exTramo + .15, -1, 6, ezFin, ezFin + .3)
    ..aire(_s, z, -9.3, 3.35)
    ..torno('dBlanco', -10.85, 10.3, const [(.002, 3.55), (.07, 3.58), (.08, 3.68), (.03, 3.74)], n: 8, tinte: 0x48a0c8);
  b.suelos
    ..add((exPared, exBajo, ezBajo0, ezDescanso0, (_, z) => _a + (z - ezBajo0) / (ezDescanso0 - ezBajo0) * (eyDescanso - _a)))
    ..add((exPared, exBajo, ezDescanso0, ezTramo0, (_, _) => eyDescanso))
    ..add((exPared, exTramo, ezTramo0, ezTramo1, (_, z) => eyDescanso + (z - ezTramo0) / (ezTramo1 - ezTramo0) * (eyArriba - eyDescanso)))
    ..add((exPared, exTramo, ezTramo1, ezFin, (_, _) => eyArriba));
  // El techo de la casa, que se ve desde la placa.
  b
    ..agua('hpPlateado', const V3(exTramo + .15, 3.20, z), const V3(x1, 3.20, z), const V3(exTramo + .15, 3.42, 14), canto: 0xb8b4ac)
    ..agua('hpTeja', const V3(exPared, 2.6, 22), const V3(x1, 2.6, 22), const V3(exPared, 3.42, 14), luz: .9);
}

/// La casa de la rueda (fotos 28 y 30): portón de hierro, el adorno redondo, las columnas azules y el piso de arriba en
/// obra, con los bloques a la vista (foto 21).
void _menta(Obra b) {
  const x0 = -16.5, x1 = exPared, z = 6.3;
  b
    ..caja('bRepello', x0, x1, _a, 3.0, z, 13.9, tinte: 0xe6e6e0, lados: 'e', tapa: false)
    ..solido(x0, x1, 3.0, 5.75, 6.95, 30, hueco: true)
    ..solido(x0, x1, -1, 3.0, 13, 30)
    ..plano('bRepello', _s, z, x0, x1, _a, 3.0, tinte: 0xb8c4c8);
  // El portón: dos hojas, cada una con su reja arriba y abajo.
  b.vano('bPortonB', _s, z, x0 + .15, -14.25, _a, 2.55, tinte: 0x8c9ca8, canto: 0x74848c);
  for (final x in const [-16.15, -15.2]) {
    b
      ..vano('bVentana', _s, z - .05, x, x + .80, 1.45, 2.42, tinte: 0xa8b4c0, canto: 0x74848c, g: .03)
      ..vano('bVentana', _s, z - .05, x, x + .80, .35, 1.30, tinte: 0xa8b4c0, canto: 0x74848c, g: .03);
  }
  // El panel con la rueda, y debajo los balaustres oscuros.
  b
    ..caja('bRepello', -14.05, -11.95, 1.05, 2.62, z - .14, z, tinte: 0xdcd4b8, base: true, solida: false)
    ..plano('hNegro', _s, z - .01, -14.05, -11.95, .30, 1.05)
    ..balaustres(_s, z - .09, -14.05, -11.95, .28, 1.05, tinte: 0x5c5c58, solida: false)
    ..caja('dBlanco', -14.1, -11.9, _a, .28, z - .22, z, tinte: 0xb8b8b4);
  {
    const cx = -13.0, cy = 1.84, f = z - .14, g = .07;
    b.plano('bRueda', _s, f - g, cx - .62, cx + .62, cy - .62, cy + .62, tinte: 0x8c8c84, siempre: true, estira: true);
    V3 en(int k, double r, double z) => V3(cx + r * cos(k * pi / 10), cy + r * sin(k * pi / 10), z);
    for (var k = 0; k < 20; k++) {
      for (final r in const [.62, .47]) {
        b.retazos.add(Retazo('dBlanco', [en(k, r, f - g), en(k + 1, r, f - g), en(k + 1, r, f), en(k, r, f)], en(k, r, f - g), (en(k + 1, r, f) - en(k, r, f)).unidad, const V3(0, 0, 1), tinte: 0x6c6c66, siempre: true, cuadro: const (60, 60), lejos: 20, luz: .9 + .2 * sin(k * pi / 10)));
      }
    }
  }
  // Las columnas azules, con sus anillos blancos.
  for (final x in const [-11.65, -11.2]) {
    b.torno('dBlanco', x, z - .18, const [(.13, _a), (.13, 3.0)], n: 10, tinte: 0x5078b8);
    for (final y in const [.5, 1.1, 1.7, 2.3, 2.8]) {
      b.torno('dBlanco', x, z - .18, [(.14, y), (.155, y + .03), (.14, y + .06)], n: 10, tinte: 0xe8ecf0, lejos: 22);
    }
  }
  b.solido(-11.8, exPared, -1, 3, z - .32, z);
  // La placa que vuela, el tanque azul y los bloques de arriba.
  b
    ..caja('bRepello', x0 - .1, x1 + .1, 3.0, 3.18, 5.55, 6.95, tinte: _cemento, base: true)
    ..plano('bBloque', _s, 6.95, x0, x1, 3.18, 5.75, tinte: 0xe4c890)
    ..plano('bBloque', _e, x1, 6.95, 14.3, 3.0, 5.75, tinte: 0xf0d494)
    ..piso('hGrisPlano', x0, x1, 6.95, 14.3, 5.75)
    ..plano('bBloque', _o, x0, 6.95, 14.3, 3.18, 5.75, tinte: 0xc8b48c)
    ..ventana(_s, 6.95, -15.7, -14.3, 3.9, 4.95, tinte: 0x707478, canto: 0xb0aca4)
    ..vano('hNegro', _s, 6.95, -13.4, -12.4, 3.18, 5.15, g: .02, canto: 0x909088)
    ..torno('bTanque', -11.9, 6.25, const [(.50, 3.18), (.56, 4.10), (.58, 4.12), (.56, 4.16), (.30, 4.30), (.12, 4.36), (.002, 4.37)], n: 12);
  // Lo que le da cuerpo a los bloques: las columnas y las vigas de concreto, salidas.
  for (final z0 in const [6.95, 10.5, 14.05]) {
    b.caja('bRepello', x1, x1 + .07, 3.0, 5.75, z0, z0 + .25, tinte: _cemento, solida: false, lados: 'sne');
  }
  b
    ..caja('bRepello', x1, x1 + .09, 2.96, 3.16, z, 14.3, tinte: _cemento, solida: false, lados: 'se', base: true)
    ..caja('bRepello', x1, x1 + .09, 5.58, 5.78, 6.95, 14.3, tinte: _cemento, solida: false, lados: 'se', base: true);
  for (final x in const [x0, -13.9, x1 - .25]) {
    b.caja('bRepello', x, x + .25, 3.18, 5.75, 6.88, 6.95, tinte: _cemento, solida: false, lados: 'soe');
  }
  b.caja('bRepello', x0, x1, 5.58, 5.78, 6.86, 6.95, tinte: _cemento, solida: false, lados: 's', base: true);
  for (final (x, z0) in const [(x0 + .15, 7.05), (x1 - .15, 7.05), (x1 - .15, 13.9)]) {
    b.plano('hpCabillas', _s, z0, x - .25, x + .25, 5.75, 6.45, siempre: true, estira: true);
  }
}

/// La turquesa de dos pisos (fotos 67, 72, 80 y 81): se entra por el garage, entre las columnas.
void _turquesaAlta(Obra b) {
  const x0 = -25.0, x1 = -16.5, z = 6.3, fondo = 10.8, t = _turquesa;
  b
    ..piso('hvPatio', x0, x1, z, fondo, _a)
    ..caja('bRepello', x0 - .15, x0, _a, 3.0, z, fondo, tinte: _crema, luz: .82, lados: 'e', tapa: false)
    ..plano('bViejo', _o, x0 - .15, z, 12.5, _a, 3.0, tinte: 0x9ca49c)
    ..plano('bRepello', _s, fondo, x0, -18.4, _a, 2.95, tinte: _crema, luz: .84)
    ..solido(x0 - .15, x1, -1, 3.0, fondo, 30);
  for (final (a, c) in const [(x0, x0 + .35), (-21.8, -21.42), (-18.78, -18.4)]) {
    b.caja('bRepello', a, c, _a, 2.62, z, z + .36, tinte: t, tapa: false);
  }
  b
    ..caja('bRepello', x0 - .15, x1, 2.62, 3.0, z, z + .36, tinte: t, tapa: false, base: true)
    ..caja('bRepello', x0 - .25, x1, 3.0, 3.18, 5.6, 7.7, tinte: 0x9c9c90, base: true)
    ..cielo('bRepello', x0, -18.4, z + .36, fondo, 2.95, tinte: _crema)
    ..solido(x0 - .15, x1, 2.95, 3.18, 7.7, fondo)
    ..torno('dBlanco', -21.6, 8.4, const [(.002, 2.66), (.04, 2.69), (.05, 2.75), (.025, 2.82), (.05, 2.95)], n: 8);
  // La puerta de madera, plegable, y las ventanas con sus marcos turquesa.
  for (final x in const [-21.75, -20.98]) {
    b.vano('bPuerta', _s, fondo, x, x + .75, _a, 2.30, tinte: 0xc89c68, canto: 0x9c7848);
  }
  b
    ..caja('bRepello', -21.95, -20.0, 2.30, 2.45, fondo - .06, fondo, tinte: t, solida: false, base: true)
    ..ventana(_s, fondo, -24.1, -22.7, 1.05, 2.15, tinte: 0xb8c4c0, canto: t)
    ..ventana(_s, fondo, -19.7, -18.75, 1.05, 2.15, tinte: 0xb8c4c0, canto: t)
    ..plano('bRepello', _s, fondo - .012, x0, -18.4, _a, .40, tinte: t, luz: .84);
  // El cuartico del lado, con los balaustres blancos de espiral.
  b
    ..plano('bRepello', _o, -18.4, z + .36, fondo, _a, 2.95, tinte: t, luz: .85)
    ..plano('bRepello', _s, z + .02, -18.4, x1, _a, 1.28, tinte: t)
    ..plano('bRepello', _s, z + .02, -16.85, x1, 1.28, 2.62, tinte: t)
    ..plano('bRepello', _s, z + .02, -18.4, -18.2, 1.28, 2.62, tinte: t)
    ..plano('hNegro', _s, z + .55, -18.4, x1, 1.28, 2.62)
    ..piso('bRepello', -18.4, x1, z + .02, z + .55, 1.28, tinte: t)
    ..balaustres(_s, z + .12, -18.2, -16.85, 1.28, 2.62, tinte: _blanco, paso: .27, solida: false)
    ..solido(-18.4, x1, -1, 3.0, z, fondo);
  // Arriba: el balcón, los bloques y el techo.
  b
    ..balaustres(_s, 5.72, x0 - .15, x1, 3.18, 4.05, tinte: 0xd4d0c4, paso: .30)
    ..balaustres(_o, x0 - .16, 5.72, 7.7, 3.18, 4.05, tinte: 0xd4d0c4, paso: .30)
    ..plano('bBloque', _s, 7.7, x0 - .15, x1, 3.18, 5.85, tinte: 0xb0a898)
    ..plano('bBloque', _o, x0 - .15, 7.7, 14, 3.0, 5.85, tinte: 0x9c988c)
    ..solido(x0 - .15, x1, 3.18, 5.85, 7.7, 30, hueco: true)
    ..vano('bPuerta', _s, 7.7, -21.6, -20.7, 3.18, 5.2, tinte: 0x9c7c5c)
    ..ventana(_s, 7.7, -24.2, -22.8, 3.95, 4.95, tinte: 0x808488)
    ..ventana(_s, 7.7, -19.3, -17.9, 3.95, 4.95, tinte: 0x808488)
    ..ventana(_o, x0 - .15, 9.2, 10.5, 3.95, 4.95, q: 'bCuadros', tinte: 0xa0a098)
    ..agua('hpTejaGris', const V3(x0 - .5, 5.65, 5.45), const V3(x1 + .2, 5.65, 5.45), const V3(x0 - .5, 6.55, 14), canto: 0x6c5c50);
  for (final x in const [x0 + .0, -20.8, x1 - .15]) {
    b.caja('bRepello', x, x + .14, 4.05, 5.70, 5.65, 5.79, tinte: 0xc8c0a8, tapa: false, solida: false);
  }
}

/// La casita crema del jardín (fotos 71, 76, 77 y 88): el frente en pico, metida hacia adentro, con su grama.
void _cremaJardin(Obra b) {
  const x0 = -35.5, x1 = -25.15, z = 9.3;
  b
    ..silueta('bRepello', _s, z, const [(x0, _a), (x1, _a), (x1, 3.0), (-28.8, 4.35), (x0, 2.55)], tinte: _crema)
    ..solido(x0, x1, -1, 3.4, z, 30, hueco: true)
    ..plano('bRepello', _o, x0, z, 16, _a, 2.55, tinte: _crema)
    ..agua('hpTeja', const V3(x0 - .3, 2.50, z - .35), const V3(x0 - .3, 2.50, 17), const V3(-28.8, 4.40, z - .35), abajo: 'hMadera')
    ..agua('hpTeja', const V3(x1, 2.98, z - .35), const V3(x1, 2.98, 17), const V3(-28.8, 4.40, z - .35), abajo: 'hMadera')
    ..tejitas(_s, z - .2, x0 - .3, 2.50, -28.8, 4.40)
    ..tejitas(_s, z - .2, -28.8, 4.40, x1, 2.98);
  // La grama, el caminito, la tierra amontonada y el medidor.
  b
    ..piso('bGrama', x0, -33.3, z - 1.6, z, _a + .004)
    ..piso('bGrama', -33.3, x1, 6.3, z, _a + .004)
    ..piso('hvPatio', x0, -33.3, 6.3, z - 1.6, _a + .004)
    ..monton(-30.4, 8.0, .75, .30, _a, tinte: 0xc8b090)
    ..caja('bRepello', -25.75, -25.3, _a, 1.12, 6.4, 6.72, tinte: 0xdcd8cc)
    ..vano('hvMedidor', _s, 6.4, -25.72, -25.33, .45, 1.05, g: .01);
  b
    ..vano('bPuerta', _s, z, -34.7, -33.8, _a, 2.22, tinte: _blanco)
    ..ventana(_s, z, -33.2, -32.3, 1.15, 2.05)
    ..ventana(_s, z, -31.6, -30.9, 1.05, 2.10, tinte: 0xa8a49c)
    ..vano('bPuertaReja', _s, z, -30.3, -29.4, _a, 2.25, tinte: 0xc8c4bc)
    ..ventana(_s, z, -28.4, -27.2, .75, 2.10, tinte: 0x9c948c)
    ..viga('dBlanco', const V3(-28.95, 2.40, z), const V3(-28.95, 2.40, z - .16), .03, tinte: 0x484440, lejos: 20)
    ..torno('dAmarillo', -28.95, z - .16, const [(.03, 2.14), (.06, 2.32), (.02, 2.38)], n: 6, tinte: 0xd8d4c8, lejos: 25);
}

/// El final del callejón: el terreno de la reja oxidada (foto 78), el muro ciego con el tanque azul (fotos 22, 71 y 73) y
/// las casas de enfrente (fotos 74, 75 y 82).
void _callejon(Obra b) {
  const x0 = bxFondo, z = 6.6;
  // El terreno.
  b
    ..piso('hvPatio', x0, -35.5, 6.3, 7.2, _a)
    ..piso('bTierra', x0, -35.5, 7.2, 16, _a - .01, tinte: 0xb8a888)
    ..caja('bBloque', x0, -39.5, _a, 2.45, z, z + .18, tinte: 0xb8b0a0)
    ..caja('bBloque', -35.78, -35.5, _a, 2.55, z, 16, tinte: 0xc0b498)
    ..caja('bRepello', -39.62, -39.35, _a, 2.7, z - .04, z + .22, tinte: 0xb8ac98)
    ..caja('bRepello', -35.86, -35.46, _a, 2.7, z - .05, z + .32, tinte: 0xd0b48c)
    ..plano('bMalla', _s, z + .08, -39.35, -35.86, _a + .04, 2.0, siempre: true, estira: true, tinte: 0xa86844)
    ..solido(-39.5, -35.7, -1, 3, z, z + .2, reja: true)
    ..plano('bBloque', _s, 16, x0, -35.5, _a, 2.5, tinte: 0x8c9088)
    ..plano('bBloque', _e, x0, z, 16, _a, 2.7, tinte: 0x8c9490)
    ..monton(-38.6, 10.4, 1.8, .95, _a, tinte: 0xe8c488)
    ..mata('hvMonte', -36.8, 9.0, _a, 1.1, .5)
    ..solido(x0, -35.5, -1, 3, 7.2, 16, hueco: true);
  for (final (x, z0, g) in const [(-37.9, 9.1, .0), (-38.9, 8.7, .3), (-37.6, 9.9, .4)]) {
    b.torno('dBlanco', x, z0, [(.34, _a), (.40, _a + .14), (.30, _a + .30), (.002, _a + .36)], n: 7, tinte: 0xe0ddd4, luz: 1 - g * .3);
  }
  // El muro del fondo, con sus machones, y las casas que asoman por detrás.
  b
    ..caja('bBloque', x0 - .2, x0, 0, 2.75, -6.3, z, tinte: 0xb0b8b8, lados: 'e')
    ..solido(x0 - 1, x0, -1, 9, -10, 10, nada: true);
  for (final z0 in const [-6.3, -2.2, 1.9, 6.0]) {
    b.caja('bRepello', x0, x0 + .07, 0, 2.75, z0, z0 + .28, tinte: 0xa0a4a0, solida: false, lados: 'sne', tapa: false);
  }
  b
    ..silueta('bRepello', _e, -47, const [(-6.5, 0), (3.6, 0), (3.6, 3.5), (-1.6, 5.0), (-6.5, 3.6)], tinte: 0xe8cc74)
    ..vano('bCuadros', _e, -47, -3.6, .6, 2.85, 3.95, tinte: 0x9c4438, canto: 0x84382c)
    ..agua('hpTejaGris', const V3(-46.6, 3.55, -6.9), const V3(-53, 3.55, -6.9), const V3(-46.6, 5.05, -1.6))
    ..agua('hpTejaGris', const V3(-46.6, 3.45, 4.0), const V3(-53, 3.45, 4.0), const V3(-46.6, 5.05, -1.6))
    ..caja('bRepello', -53, -46.5, 0, 3.6, 4.6, 12, tinte: _crema, solida: false, lados: 'es');
  // El tanque azul y la batea.
  b
    ..torno('bTanque', -40.9, -3.3, const [(.52, 0), (.60, 1.02), (.64, 1.05), (.62, 1.10), (.34, 1.26), (.14, 1.32), (.002, 1.33)], n: 14, solido: true)
    ..caja('dBlanco', -41.6, -40.5, .05, .50, -1.9, -.5, tinte: 0x58b0c8, tapa: false)
    ..piso('hNegro', -41.55, -40.55, -1.85, -.55, .42);
  // La blanca de la reja roja.
  const zf = -6.3;
  b
    ..plano('bViejo', _n, zf, -41.5, -37, _a, 3.1, tinte: _blanco)
    ..plano('bRepello', _n, zf, x0, -41.5, _a, 3.1, tinte: 0xc89c68)
    ..plano('bViejo', _e, -37, -12, zf, 2.4, 3.1, tinte: _blanco)
    ..caja('bRepello', x0, -36.8, 3.1, 3.30, -12, zf + .55, tinte: 0xb09468, base: true)
    ..vano('bCuadros', _n, zf, -40.5, -38.8, 1.30, 2.25, tinte: 0xb04c40, canto: 0x9c4438)
    ..ventana(_n, zf, -38.2, -37.75, 2.25, 2.7, tinte: 0x808080)
    ..solido(x0, -37, -1, 3.3, -14, zf);
  // La de bloques, con sus dos ventanas altas.
  b
    ..plano('bBloque', _n, zf, -37, -32.2, _a, 2.5, tinte: 0xe8d4ac)
    ..plano('bBloque', _e, -32.2, -12, zf, _a, 2.5, tinte: 0xd8c49c)
    ..caja('bRepello', -34.75, -34.55, _a, 2.5, zf, zf + .05, tinte: 0xc4b494, solida: false, lados: 'noe')
    ..caja('bRepello', -37, -32.2, _a, .42, zf, zf + .04, tinte: 0xa49c8c, solida: false, lados: 'n')
    ..ventana(_n, zf, -36.2, -35.1, 1.65, 2.22, tinte: 0x707070, canto: 0xb8a888)
    ..ventana(_n, zf, -34.2, -33.1, 1.65, 2.22, tinte: 0x707070, canto: 0xb8a888)
    ..agua('hpLamina', const V3(-37, 2.58, zf + .30), const V3(-32.1, 2.58, zf + .30), const V3(-37, 3.2, -13), tinte: 0x8c8480, canto: 0x5c544c)
    ..solido(-37, -32.2, -1, 2.8, -14, zf);
  // El portón blanco con su piso de loza roja, y la puertita.
  b
    ..piso('bRojaLoza', -31.2, -28.9, -7.3, zf + .7, _a + .006)
    ..vano('bPortonB', _n, -7.3, -31.2, -28.95, _a + .05, 2.0, tinte: _blanco, canto: 0xc8c4bc)
    ..reja('bReja', _n, -7.3, -31.2, -28.95, 2.0, 2.6, tinte: _blanco, solida: false)
    ..caja('bRepello', -32.2, -31.2, _a, 2.45, -7.4, zf, tinte: _blanco)
    ..vano('bPuerta', _n, zf, -32.05, -31.3, _a, 2.1, tinte: _blanco)
    ..caja('bRepello', -31.2, -28.9, 2.6, 2.8, -7.6, -7.2, tinte: 0xb89c74, base: true, solida: false)
    ..plano('hNegro', _n, -8.4, -31.2, -28.9, _a, 2.6)
    ..solido(-32.2, -28.9, -1, 2.8, -12, -7.2);
  // La arena de la orilla.
  b
    ..monton(-36.4, -3.7, .95, .30, 0)
    ..monton(-35.1, -4.0, .75, .20, 0)
    ..monton(-37.6, -3.9, .6, .16, 0);
}

/// La esquina de las celosías (fotos 23, 68, 88 y 94): la puerta de reja está abierta, y adentro se puede pelear.
void _celosias(Obra b) {
  const x0 = -28.9, x1 = axCasas0, z0 = -11.2, z1 = -6.3, y1 = 2.55, w = _blanco;
  b
    ..piso('bRojaLoza', x0, x1, z0, z1, _a + .006)
    ..plano('bRepello', _n, z0, x0, x1, _a, y1, tinte: w, luz: .86)
    ..plano('bRepello', _e, x0, z0, z1, _a, y1, tinte: w, luz: .84)
    ..plano('bRepello', _o, x0, -7.3, z1, _a, y1, tinte: w)
    ..solido(x0, x1, -1, 3, z0 - .2, z0)
    ..solido(x0 - .2, x0, -1, 3, z0, z1)
    ..vano('bPuerta', _n, z0, -27.9, -27.0, _a, 2.15, tinte: 0xd8c8b0)
    ..ventana(_n, z0, -26.2, -24.7, 1.05, 2.05)
    ..caja('bRepello', x0 - .35, x1 + .45, y1 + .22, y1 + .42, z0 - .1, z1 + .55, tinte: 0xb8a488, base: true)
    ..caja('bRepello', x0, x1, y1, y1 + .22, z1 - .18, z1, tinte: w, tapa: false, base: true)
    ..caja('bRepello', x1 - .18, x1, y1, y1 + .22, z0, z1 - .18, tinte: w, tapa: false, base: true)
    ..cielo('bRepello', x0, x1, z0, z1, y1 + .20, tinte: w);
  // Las columnas y las medias paredes.
  for (final (x, z) in const [(x0, z1 - .26), (-26.2, z1 - .26), (x1 - .26, z1 - .26), (x1 - .26, -8.15), (x1 - .26, z0)]) {
    b.caja('bRepello', x, x + .26, _a, y1, z, z + .26, tinte: w, tapa: false);
  }
  for (final (a, c) in const [(x0 + .26, -26.2), (-25.94, x1 - .26)]) {
    b
      ..caja('bRepello', a, c, _a, 1.0, z1 - .2, z1 - .04, tinte: w)
      ..reja('bListones', _n, z1 - .12, a, c, 1.0, y1, tinte: w);
  }
  b
    ..caja('bRepello', x1 - .2, x1 - .04, _a, 1.0, z0 + .26, -8.15, tinte: w)
    ..reja('bListones', _e, x1 - .12, z0 + .26, -8.15, 1.0, y1, tinte: w)
    // La hoja, abierta hacia adentro.
    ..plano('bReja', _n, -7.86, x1 - 1.12, x1 - .16, _a + .04, 2.2, tinte: w, siempre: true, estira: true)
    ..caja('bRojaLoza', x1, x1 + .35, _a, _a + .10, -7.85, -6.6, solida: false);
}

// --- La calle A: la de la derecha ---------------------------------------------------------------------------------

/// Un frente en pico que da a la calle A o B: [za] y [zb], los aleros; [zc], la cumbrera, que corre hacia adentro.
void _pico(Obra b, Rumbo r, double x, double hondo, double za, double ya, double zc, double yc, double zb, double yb, {required int tinte, String q = 'bRepello', String teja = 'hpTeja', int tinteTeja = _teja}) {
  final f = r == _e ? 1.0 : -1.0, x0 = x + f * .35, x1 = x - f * hondo;
  b
    ..silueta(q, r, x, [(za, _a), (zb, _a), (zb, yb), (zc, yc), (za, ya)], tinte: tinte)
    ..plano(q, _s, za, min(x, x1), max(x, x1), _a, ya, tinte: tinte)
    ..plano(q, _n, zb, min(x, x1), max(x, x1), _a, yb, tinte: tinte)
    ..solido(x, x1, -1, max(ya, yb) + .4, za, zb, hueco: true)
    ..agua(teja, V3(x0, ya - .04, za - .30), V3(x1, ya - .04, za - .30), V3(x0, yc + .05, zc), tinte: tinteTeja)
    ..agua(teja, V3(x0, yb - .04, zb + .30), V3(x1, yb - .04, zb + .30), V3(x0, yc + .05, zc), tinte: tinteTeja)
    ..tejitas(r, x + f * .2, za - .30, ya - .04, zc, yc + .05, tinte: tinteTeja)
    ..tejitas(r, x + f * .2, zc, yc + .05, zb + .30, yb - .04, tinte: tinteTeja);
}

void _calleAOeste(Obra b) {
  // La blanca del pico (foto 94), metida hacia adentro, con la arena y el muerito de bloques.
  b
    ..piso('hvPatio', -26.4, axCasas0, -19.3, -11.2, _a + .002)
    ..piso('bGrama', -34, axCasas0, -22, -19.3, _a + .002)
    ..plano('bRepello', _s, -11.2, x0Celosia, axCasas0, _a, 2.75, tinte: 0xdcd4c4);
  _pico(b, _e, -26.4, 8, -19.3, 2.65, -13.6, 4.05, -11.2, 3.35, tinte: _blanco);
  b
    ..vano('bPuerta', _e, -26.4, -18.3, -17.3, _a, 2.2, tinte: _blanco)
    ..ventana(_e, -26.4, -14.9, -13.9, 1.10, 2.0)
    ..torno('dBlanco', -26.25, -16.4, const [(.03, 2.25), (.07, 2.42), (.02, 2.48)], n: 6, tinte: 0x484440, lejos: 25)
    ..monton(-24.9, -13.3, 1.15, .42, _a)
    ..caja('bRepello', -23.7, -23.25, _a, 1.12, -19.2, -18.85, tinte: 0xdcd8cc)
    ..vano('hvMedidor', _e, -23.25, -19.17, -18.88, .45, 1.05, g: .01);
  for (var i = 0; i < 5; i++) {
    b.caja('bBloque', -23.46, -23.26, _a, _a + .20, -16.6 + i * .95, -15.85 + i * .95, tinte: 0xb8ac9c, solida: false);
  }
  // El paso de la grama, que termina en el muro de bloques.
  b
    ..plano('bBloque', _e, -33, -22, -19.3, _a, 2.5, tinte: 0x9c8c74)
    ..solido(-33.3, -33, -1, 3, -22.2, -19.1)
    ..mata('hvMonte', -30.6, -20.2, _a, 1.4, .6)
    ..mata('hvMonte', -28.2, -21.3, _a, 1.2, .5);
  // La gris rosada (foto 96).
  b.piso('bGrama', -26.8, axCasas0, -29, -22, _a + .002);
  _pico(b, _e, -26.8, 7, -29, 2.95, -26.9, 3.95, -22, 2.5, tinte: 0xd8ccd0);
  b
    ..vano('bPuerta', _e, -26.8, -28.2, -27.4, _a, 2.15, tinte: _blanco)
    ..ventana(_e, -26.8, -26.5, -25.6, 1.05, 2.15, tinte: 0xf8d8dc)
    ..ventana(_e, -26.8, -24.5, -23.4, 1.05, 2.15, tinte: 0xf8d8dc)
    ..caja('bBloque', -23.5, -23.3, _a, .44, -29, -25.2, tinte: 0xc8bca8)
    ..caja('bBloque', -23.5, -23.3, _a, .44, -23.9, -22.1, tinte: 0xc8bca8)
    ..caja('bRepello', -23.78, -23.36, _a, 1.1, -24.9, -24.5, tinte: 0xb4b0a8)
    ..vano('hvMedidor', _e, -23.36, -24.87, -24.53, .45, 1.03, g: .01);
  // La pared rústica y la casa verde (fotos 96, 97 y 103).
  const x = axCasas0;
  b
    ..plano('bViejo', _e, x, -32, -29, _a, 2.6, tinte: 0xd4bc88)
    ..plano('bBloque', _n, -29, -26.8, x, _a, 2.6, tinte: 0xc8b48c)
    ..piso('hGrisPlano', -34, x, -32, -29, 2.6)
    ..solido(-34, x, -1, 3, -41, -29)
    ..plano('bViejo', _e, x, -36.6, -32, _a, 2.72, tinte: 0xa4dcbc)
    ..plano('bViejo', _e, x, -41, -36.6, _a, 2.95, tinte: 0xe0d8a8)
    ..plano('bViejo', _s, -41, -34, x, _a, 2.95, tinte: 0x6c7074)
    ..plano('bViejo', _n, -36.6, -34, x, 2.72, 2.95, tinte: 0xe0d8a8)
    ..piso('hGrisPlano', -34, x, -41, -36.6, 2.95)
    ..agua('hpPlateado', const V3(x + .30, 2.72, -36.6), const V3(x + .30, 2.72, -32), const V3(-34, 3.1, -36.6), canto: 0x78a890)
    ..vano('hNegro', _e, x, -33.7, -32.8, _a, 2.2, canto: 0xb8dcc8)
    ..reja('bReja', _e, x + .06, -33.7, -32.8, _a, 2.2, tinte: 0x303438, solida: false);
  for (final z in const [-35.9, -35.4, -34.9]) {
    b.vano('hNegro', _e, x, z, z + .13, .95, 1.95, canto: 0xb8dcc8);
  }
  b
    ..plano('hNegro', _e, x - .02, -40.0, -37.2, _a, 2.5)
    ..caja('bCorrugado', x, x + .06, _a, .95, -40.0, -37.2, tinte: 0xb0a89c, solida: false)
    ..reja('bRizos', _e, x + .04, -40.0, -37.2, .95, 2.5, tinte: 0x3c3c40, solida: false);
}

const x0Celosia = -28.9;

/// La placita (fotos 84, 89, 90, 93, 103 y 105): la capilla de piedra, las matas, el banco y el muro largo.
void _plaza(Obra b) {
  const x0 = axPlaza, x1 = axCasas0, z0 = bzCruce1, z1 = azPlaza;
  b
    ..piso('hvPatio', x0, x1, z0, z1, _a + .002)
    ..piso('bGrama', -24.5, -23.5, -54.5, -50.6, _a + .008)
    ..piso('bGrama', -24.7, -23.6, -48.6, -45.4, _a + .008)
    ..caja('bPiedra', x0, x0 + .9, _a, .46, z0, z1, tinte: 0xd4d4cc)
    ..plano('bRepello', _e, x0, z0, z1, .4, 2.75, tinte: 0xd4d6d8)
    ..caja('bRepello', x0 - .3, x0 + .05, 2.75, 2.87, z0, z1, tinte: 0xa8aaac, solida: false, base: true)
    ..solido(x0 - 1, x0, -1, 4, z0, z1, hueco: true);
  b.suelos.add((x0, x0 + .9, z0, z1, (_, _) => .46));
  // La ventana larga de celosía blanca y la puerta negra.
  b
    ..caja('dBlanco', x0, x0 + .08, 2.75, 3.15, -55.6, -51.4, tinte: 0xe8e8e8, solida: false)
    ..vano('hNegro', _e, x0, -55.4, -51.6, 1.35, 2.55, canto: 0xf0f0f0, g: .03);
  for (final z in const [-55.4, -53.45]) {
    b.reja('bReja', _e, x0 + .07, z, z + 1.85, 1.35, 2.55, tinte: 0xf4f4f4, solida: false);
  }
  b
    ..vano('hNegro', _e, x0, -46.2, -45.2, .46, 2.45, canto: 0x505458)
    ..reja('bReja', _e, x0 + .07, -46.2, -45.2, .46, 2.45, tinte: 0x404448, solida: false);
  // La capilla: de piedra rojiza por delante, blanca por los lados, con el arco hueco y el techo empinado.
  {
    const a = -28.0, c = -26.4, zf = -44.6, zb = -43.2, alto = 1.85, pico = 2.75, m = (a + c) / 2, piedra = 0xb87c68;
    // El arco: dos jambas y las cuñas de arriba.
    b
      ..caja('bPiedra', a, a + .32, _a, 1.35, zf, zf + .35, tinte: piedra, tapa: false, solida: false)
      ..caja('bPiedra', c - .32, c, _a, 1.35, zf, zf + .35, tinte: piedra, tapa: false, solida: false)
      ..caja('bPiedra', a + .32, c - .32, _a, .42, zf + .02, zb, tinte: piedra, solida: false);
    const r = (c - a) / 2 - .32, n = 8;
    (double, double) arco(int k) => (m - r * cos(k * pi / n), 1.35 + r * sin(k * pi / n));
    for (var k = 0; k < n; k++) {
      final p = arco(k), q = arco(k + 1);
      double techo(double x) => alto + (pico - alto) * (1 - ((x - m) / (m - a)).abs());
      b.silueta('bPiedra', _s, zf, [p, q, (q.$1, techo(q.$1)), (p.$1, techo(p.$1))], tinte: piedra);
      final u = V3(p.$1, p.$2, zf), v = V3(q.$1, q.$2, zf);
      b.retazos.add(Retazo('bRepello', [u, v, v + const V3(0, 0, .9), u + const V3(0, 0, .9)], u, (v - u).unidad, const V3(0, 0, 1), tinte: 0xc8ccd0, luz: .7, siempre: true, cuadro: const (3, 3)));
    }
    for (final (x0, x1) in const [(a, a + .32), (c - .32, c)]) {
      final y0 = alto + (pico - alto) * (1 - ((x0 - m) / (m - a)).abs()), y1 = alto + (pico - alto) * (1 - ((x1 - m) / (m - a)).abs());
      b.silueta('bPiedra', _s, zf, [(x0, 1.35), (x1, 1.35), (x1, y1), (x0, y0)], tinte: piedra);
    }
    b
      ..plano('bRepello', _s, zb - .5, a + .32, c - .32, _a, 1.35 + r, tinte: 0x8ca0b0, luz: .75)
      ..plano('bRepello', _o, c - .32, zf + .35, zb - .5, .42, 1.35, tinte: 0xc8ccd0, luz: .8)
      ..plano('bRepello', _e, a + .32, zf + .35, zb - .5, .42, 1.35, tinte: 0xc8ccd0, luz: .8)
      ..torno('dBlanco', m, zb - .72, const [(.14, .42), (.15, .55), (.10, .60), (.12, .95), (.06, 1.10), (.075, 1.2), (.05, 1.3), (.002, 1.32)], n: 9, tinte: 0xd8e0e8)
      ..plano('bRepello', _e, c, zf + .35, zb, _a, alto, tinte: _blanco)
      ..plano('bRepello', _o, a, zf + .35, zb, _a, alto, tinte: _blanco)
      ..plano('bPiedra', _e, c, zf, zf + .35, 1.35, alto, tinte: piedra)
      ..plano('bPiedra', _o, a, zf, zf + .35, 1.35, alto, tinte: piedra)
      ..silueta('bRepello', _n, zb, const [(a, _a), (c, _a), (c, alto), (m, pico), (a, alto)], tinte: _blanco)
      ..agua('hpLamina', const V3(a - .28, alto - .28, zf - .30), const V3(a - .28, alto - .28, zb + .15), const V3(m, pico + .06, zf - .30), tinte: 0x7c5444, abajo: 'hMadera', tinteAbajo: 0xb09078, canto: 0x4c3830)
      ..agua('hpLamina', const V3(c + .28, alto - .28, zf - .30), const V3(c + .28, alto - .28, zb + .15), const V3(m, pico + .06, zf - .30), tinte: 0x7c5444, abajo: 'hMadera', tinteAbajo: 0xb09078, canto: 0x4c3830)
      ..solido(a, c, -1, pico, zf, zb, hueco: true);
  }
  b
    ..mata('bMataRoja', -25.2, -43.0, _a, 1.5, 1.25)
    ..mata('bPapaya', -24.1, -41.8, _a, 1.35, 1.5)
    ..mata('bMorada', -26.9, -41.8, _a, 1.4, .9)
    ..solido(-25.55, -24.85, -1, 1.1, -43.35, -42.65);
  // El banco de hierro: el espaldar, el asiento y las patas.
  {
    const x = -31.6, z = -53.0;
    b
      ..plano('bBanco', _e, x, z - .75, z + .75, .50, 1.20, siempre: true, estira: true)
      ..piso('hNegro', x, x + .46, z - .72, z + .72, .58, luz: 1.7)
      ..cielo('hNegro', x, x + .46, z - .72, z + .72, .56, luz: 1)
      ..solido(x, x + .46, -1, .62, z - .75, z + .75);
    for (final z0 in const [z - .70, z + .70]) {
      b
        ..viga('dBlanco', V3(x, _a, z0), V3(x, 1.0, z0), .035, tinte: 0x34343a)
        ..viga('dBlanco', V3(x + .44, _a, z0), V3(x + .44, .82, z0), .035, tinte: 0x34343a)
        ..viga('dBlanco', V3(x, .82, z0), V3(x + .46, .82, z0), .035, tinte: 0x34343a);
    }
  }
  // Detrás del muro, la estructura roja, los techos y el árbol grande.
  for (final z in const [-49.5, -46.5, -43.5, -40.5]) {
    b
      ..viga('dBlanco', V3(-41, 3.9, z), V3(-35, 3.9, z), .10, tinte: 0xa83c34)
      ..viga('dBlanco', V3(-35, 0, z), V3(-35, 3.9, z), .10, tinte: 0xa83c34);
  }
  b
    ..viga('dBlanco', const V3(-35, 3.9, -49.5), const V3(-35, 3.9, -40.5), .10, tinte: 0xa83c34)
    ..viga('dBlanco', const V3(-41, 3.9, -49.5), const V3(-41, 3.9, -40.5), .10, tinte: 0xa83c34)
    ..agua('hpTeja', const V3(-34.4, 2.9, -56), const V3(-34.4, 2.9, -51), const V3(-40, 4.2, -56));
}

void _calleAEste(Obra b) {
  const x = axCasas1, hondo = -4.2;
  // El costado de la casa azul y verde (fotos 82 y 83): friso verde, un parche blanco y los bloques.
  b
    ..plano('bRepello', _o, x, -10.5, -9.5, _a, 2.5, tinte: 0x86d4bc)
    ..plano('bViejo', _o, x, -11.6, -10.5, _a, 2.5, tinte: _blanco)
    ..plano('bBloque', _o, x, -17, -11.6, _a, 2.5, tinte: 0xe8d4ac)
    ..caja('bRepello', x - .04, x, _a, .40, -17, -11.6, tinte: 0x8c847c, solida: false, lados: 'on')
    ..solido(x, -10.4, -1, 3.2, bzEsquina, -11.1, hueco: true)
    ..solido(-10.4, 3.4, -1, 3.2, bzEsquina, -11.1);
  // El portoncito negro y la pared de bloques con la platabanda detrás.
  b
    ..plano('bBloque', _o, x + .6, -18.2, -17, _a, 2.4, tinte: 0x605c58)
    ..plano('bBloque', _s, -17, x, x + .6, _a, 2.5, tinte: 0xa89878)
    ..reja('bReja', _o, x + .10, -18.2, -17, _a, 2.2, tinte: 0x24282c, solida: false)
    ..caja('bBloque', x, x + .8, _a, 2.6, -21.5, -18.2, tinte: 0xdcc8a0, solida: false)
    ..vano('bPuerta', _o, x, -19.4, -18.5, _a, 2.1, tinte: 0xe4d4a4)
    ..ventana(_o, x, -21.0, -20.1, 1.2, 2.0, tinte: 0xc8c4bc)
    ..caja('bBloque', -12.6, -5, 2.4, 4.75, -25, -17.4, tinte: 0xd8bc94, solida: false)
    ..caja('bRepello', -12.67, -12.6, 2.4, 4.75, -21.3, -21.05, tinte: _cemento, solida: false, lados: 'sno')
    ..caja('bRepello', -12.70, -12.6, 4.57, 4.78, -25, -17.4, tinte: _cemento, solida: false, lados: 'sno', base: true)
    ..plano('hpCabillas', _s, -17.6, -12.7, -12.2, 4.75, 5.4, siempre: true, estira: true)
    ..plano('hpCabillas', _s, -24.7, -12.7, -12.2, 4.75, 5.4, siempre: true, estira: true);
  // La anaranjada (foto 97): el portón blanco con sus rizos y la ventana.
  const naranja = 0xf4ac3c;
  b
    ..plano('bRepello', _o, x, -28, -24.9, _a, 2.75, tinte: naranja)
    ..plano('bRepello', _o, x, -24.9, -21.5, 2.45, 2.75, tinte: naranja)
    ..caja('bRepello', x, x + .2, _a, 2.75, -21.75, -21.5, tinte: naranja, solida: false)
    ..vano('bPortonB', _o, x, -24.85, -21.8, _a + .06, 1.75, tinte: _blanco)
    ..plano('hNegro', _o, x + .05, -24.9, -21.75, 1.75, 2.45)
    ..reja('bFlor', _o, x - .02, -24.85, -21.8, 1.75, 2.45, tinte: 0xe8e8e4, solida: false, estira: true)
    ..ventana(_o, x, -27.5, -26.5, .95, 2.05, tinte: 0xd8d4cc, canto: 0xc88428)
    ..vano('bPuertaReja', _o, x, -26.1, -25.2, _a, 2.2, tinte: 0xd8d4cc, canto: 0xc88428)
    ..agua('hpTeja', const V3(x - .55, 2.72, -28), const V3(x - .55, 2.72, -21.5), const V3(-8, 3.7, -28), puntas: true);
  // La del enrejado blanco (foto 87): se ve el porche por detrás.
  b
    ..piso('hBaldosa', x, -10.6, -34, -28, _a + .01, luz: .8)
    ..plano('bRepello', _o, -10.6, -34, -28, _a, 2.6, tinte: _crema, luz: .75)
    ..vano('bPuerta', _o, -10.6, -32.4, -31.5, _a, 2.15, tinte: 0xa87c58, luz: .8)
    ..ventana(_o, -10.6, -30.8, -29.4, 1.0, 2.0, tinte: 0xc8c8c8, luz: .8)
    ..plano('bRepello', _s, -28, x, -10.6, _a, 2.75, tinte: naranja, luz: .7)
    ..plano('bRepello', _n, -34, x, -10.6, _a, 2.6, tinte: _blanco, luz: .7)
    ..caja('bRepello', x, x + .15, _a, .95, -31.3, -28.05, tinte: _blanco, solida: false)
    ..reja('bCelosia', _o, x + .06, -31.3, -28.05, .95, 2.45, tinte: 0xf4f4f0, solida: false)
    ..reja('bReja', _o, x + .06, -33.9, -31.4, _a, 2.45, tinte: 0xf4f4f0, solida: false);
  for (final z in const [-34.0, -31.42, -28.15]) {
    b.caja('dBlanco', x, x + .14, _a, 2.5, z, z + .12, tinte: 0xe4e4e0, solida: false);
  }
  b
    ..agua('hpPlateado', const V3(x - .35, 2.52, -34), const V3(x - .35, 2.52, -28), const V3(-9.5, 3.1, -34), canto: 0xd8d8d4)
    ..vano('bCorrugado', _o, x, -37.4, -34.1, _a, 2.4, tinte: 0xe8e8e4)
    ..plano('bRepello', _o, x, -37.5, -34, _a, 2.55, tinte: _blanco)
    ..piso('hGrisPlano', x, -6, -37.5, -34, 2.55);
  // La verde del mural (fotos 85, 86 y 99).
  const menta = 0x8ce0ac;
  b
    ..plano('bRepello', _o, x, -47, -37.5, _a, 2.55, tinte: menta)
    ..caja('bRepello', x - .05, x, _a, .55, -47, -37.5, tinte: 0xe8d8b4, solida: false, lados: 'on')
    ..vano('bMural', _o, x, -46.3, -42.4, .80, 2.12, canto: 0xf0f0ec)
    ..vano('bMural', _o, x, -42.3, -38.3, .80, 2.12, canto: 0xf0f0ec)
    ..viga('dBlanco', const V3(x - .12, 2.38, -44.6), const V3(x - .12, 2.38, -40.8), .06)
    ..agua('hpTeja', const V3(x - .30, 2.52, -47), const V3(x - .30, 2.52, -37.5), const V3(-8.5, 3.6, -47), puntas: true)
    ..caja('bRepello', -11.6, -9.8, 2.9, 3.3, -41.6, -39.8, tinte: _gris, solida: false)
    ..torno('bTanque', -10.7, -40.7, const [(.62, 3.3), (.72, 4.55), (.76, 4.60), (.74, 4.66), (.4, 4.86), (.16, 4.94), (.002, 4.95)], n: 12);
  // El portón de la flor (foto 102), en la esquina.
  b
    ..plano('hNegro', _o, x + .9, bzEsquina, -47, _a, 2.5, luz: 1.5)
    ..plano('bRepello', _s, -47, x, x + .9, _a, 2.5, tinte: menta, luz: .8)
    ..plano('bRepello', _n, bzEsquina + .02, x, x + .9, _a, 2.5, tinte: menta, luz: .8)
    ..piso('hGrisPlano', x, x + .9, bzEsquina, -47, _a + .01)
    ..caja('bPortonB', x, x + .06, _a + .06, 1.05, -54.1, -47.4, tinte: _blanco, solida: false)
    ..reja('bFlor', _o, x + .02, -54.05, -50.80, 1.05, 2.42, tinte: 0xf0f0ec, solida: false, estira: true)
    ..reja('bFlor', _o, x + .02, -50.70, -47.45, 1.05, 2.42, tinte: 0xf0f0ec, solida: false, estira: true)
    ..caja('bRepello', x - .06, x + .3, 2.42, 2.95, bzEsquina, -47, tinte: menta, solida: false, base: true)
    ..plano('bRepello', _s, bzEsquina, x, hondo, _a, 2.95, tinte: menta)
    ..vano('bMural', _s, bzEsquina, -12.9, -8.9, .80, 2.12, canto: 0xf0f0ec)
    ..ventana(_s, bzEsquina, -7.9, -6.6, .95, 2.05)
    ..piso('hGrisPlano', x, hondo, bzEsquina, -47, 2.95)
    ..solido(x, 3.4, -1, 3.2, bzEsquina, -47, hueco: true);
  for (final z in const [bzEsquina, -50.80, -47.4]) {
    b.caja('dBlanco', x - .06, x + .12, _a, 2.45, z, z + .16, tinte: 0xe8e8e4, solida: false);
  }
}

/// La casa azul con la verde al lado (fotos 26, 33 y 70): un solo techo en pico, y por delante el patio donde se pelea.
void _azulYVerde(Obra b) {
  const x0 = axCasas1, x1 = -4.2, xc = -8.9, z = -9.5, azul = 0x3c9ce0, verde = 0x8cdcc8;
  b
    ..piso('hvPatio', x0, x1, z, -6.3, _a + .002)
    ..silueta('bRepello', _n, z, const [(xc, _a), (x1, _a), (x1, 2.65), (xc, 4.15)], tinte: azul)
    ..silueta('bRepello', _n, z, const [(x0, _a), (xc, _a), (xc, 4.15), (x0, 2.5)], tinte: verde)
    ..caja('bRepello', x0, x1, _a, .32, z, z + .04, tinte: 0x8c9c98, solida: false, lados: 'n')
    ..agua('hpTeja', const V3(x0 - .35, 2.46, z + .40), const V3(x0 - .35, 2.46, -17), const V3(xc, 4.22, z + .40), tinte: 0x9c8478)
    ..agua('hpTeja', const V3(x1 + .1, 2.62, z + .40), const V3(x1 + .1, 2.62, -17), const V3(xc, 4.22, z + .40), tinte: 0x9c8478)
    ..tejitas(_n, z + .25, x0 - .35, 2.46, xc, 4.22, tinte: 0x8c7c70)
    ..tejitas(_n, z + .25, xc, 4.22, x1 + .1, 2.62, tinte: 0x8c7c70)
    ..solido(x0, x1, -1, 3.4, -17, z, hueco: true);
  b
    ..ventana(_n, z, -5.25, -4.7, 1.0, 2.05, tinte: 0xe8c8b0)
    ..vano('bPuerta', _n, z, -6.6, -5.65, _a, 2.22, tinte: _blanco)
    ..ventana(_n, z, -8.25, -7.45, .95, 2.1, tinte: 0xe8c8b0)
    ..aire(_n, z, -8.45, 2.35)
    ..ventana(_n, z, -10.15, -9.3, .95, 2.1, tinte: 0xd0a888)
    ..vano('bPuerta', _n, z, -11.7, -10.75, _a, 2.22, tinte: 0xf0dca4)
    ..ventana(_n, z, -13.0, -12.15, .95, 2.1, tinte: 0xd0a888);
  // La tierra roja con su mata, y el medidor azul.
  b
    ..piso('bTierra', -10.7, -8.3, -8.6, -6.9, _a + .006, tinte: 0xe8a878)
    ..mata('bPlanta', -9.1, -7.7, _a, 1.0, .9)
    ..caja('bRepello', -6.95, -6.5, _a, 1.15, -6.75, -6.4, tinte: 0x48a4dc)
    ..caja('bRepello', -6.99, -6.46, 1.15, 1.23, -6.79, -6.36, tinte: 0x3890c8, solida: false, base: true)
    ..vano('hvMedidor', _n, -6.4, -6.9, -6.55, .55, 1.08, g: .01);
}

/// El muro azul de los balaustres y los portones blancos (fotos 26, 33 y 35).
void _portonAzul(Obra b) {
  const z = -6.3, oscuro = 0x2456a8, x0 = -4.2, x1 = 3.4;
  // El muro azul, con el hueco de los balaustres cortado en curva.
  b
    ..caja('bRepello', x0, -1.9, _a, 1.45, z - .2, z, tinte: oscuro, solida: false, tapa: false)
    ..caja('bRepello', x0, -1.9, 2.42, 2.66, z - .2, z, tinte: oscuro, solida: false, base: true)
    ..plano('bRepello', _n, z, -2.05, -1.9, 1.45, 2.42, tinte: oscuro)
    ..plano('bRepello', _e, x0, -11, z, _a, 3.0, tinte: 0x5c84b8)
    ..plano('bRepello', _o, x0, -9.5, z, _a, 2.66, tinte: oscuro)
    ..piso('bRepello', x0, -1.9, z - .2, z, 1.45, tinte: oscuro)
    ..balaustres(_n, z - .1, -3.35, -2.05, 1.45, 2.42, tinte: _blanco, solida: false);
  // La curva: del borde de arriba baja hasta el de abajo.
  (double, double) curva(int k) => (-3.45 + .95 * (1 - cos(k * pi / 12)), 2.42 - .97 * sin(k * pi / 12));
  b.plano('bRepello', _n, z, x0, -3.45, 1.45, 2.42, tinte: oscuro);
  for (var k = 0; k < 6; k++) {
    final p = curva(k), q = curva(k + 1);
    b.silueta('bRepello', _n, z, [(p.$1, 1.45), (q.$1, 1.45), q, p], tinte: oscuro);
  }
  b.vano('bPuerta', _o, x0, -9.3, -8.45, _a, 2.15, tinte: 0xe8ecf0);
  // El portón grande, con sus cuatro aberturas arriba.
  b
    ..caja('bRepello', -1.9, -1.7, _a, 2.6, z - .22, z + .03, tinte: _blanco, solida: false)
    ..caja('bCorrugado', -1.7, .95, _a, 1.62, z - .10, z - .02, tinte: 0xd8e0e8, solida: false)
    ..caja('dBlanco', -1.7, .95, 2.12, 2.46, z - .10, z - .02, tinte: 0xe4e8ec, solida: false, base: true)
    ..balaustres(_n, z - .06, -1.7, .95, 1.60, 2.14, tinte: 0xe4e8ec, paso: .66, solida: false)
    ..caja('bRepello', .95, 1.2, _a, 2.6, z - .22, z + .03, tinte: _blanco, solida: false);
  // La reja de entrada y los balaustres sobre el muro azul claro.
  b
    ..reja('bReja', _n, z - .08, 1.2, 2.1, 1.2, 2.35, tinte: _blanco, solida: false)
    ..caja('bRepello', 1.2, 2.1, _a, 1.2, z - .10, z - .04, tinte: 0x2c74b4, solida: false)
    ..caja('bRepello', 2.1, 2.3, _a, 2.6, z - .22, z + .03, tinte: _blanco, solida: false)
    ..caja('bRepello', 2.3, x1, _a, 1.25, z - .2, z, tinte: 0x2c74b4, solida: false)
    ..balaustres(_n, z - .1, 2.3, x1, 1.25, 2.30, tinte: _blanco, solida: false)
    ..caja('bRepello', 1.2, x1, 2.30, 2.75, z - .2, z, tinte: 0x2c74b4, solida: false, base: true)
    ..solido(x0, x1, -1, 2.75, z - .22, z, hueco: true)
    ..solido(x0, x1, -1, 3.2, -11, z - .22, hueco: true);
  // El patio que se alcanza a ver por los huecos, y su techo.
  b
    ..piso('hvPatio', x0, x1, -11, z - .2, _a, luz: .8)
    ..plano('bRepello', _n, -11, x0, x1, _a, 3.0, tinte: 0xa8c0d4, luz: .8)
    ..vano('bPuerta', _n, -11, -1.0, -.1, _a, 2.15, tinte: 0x8c7458, luz: .8)
    ..ventana(_n, -11, .8, 2.0, 1.0, 2.0, luz: .8)
    ..agua('hpPlateado', const V3(-1.7, 2.72, -7.2), const V3(x1, 2.72, -7.2), const V3(-1.7, 3.3, -15), canto: 0xb0b4b8)
    ..piso('hvPatio', x0, x1, -17, -11, 3.0);
}

/// El porche de las columnas rústicas (fotos 35, 43, 47 y 49), sin las camionetas: por ahí se entra a pelear.
void _porcheColumnas(Obra b) {
  const x0 = 3.4, x1 = bxCasas0, z0 = -10.6, z1 = -6.3, rustico = 0xc4beb4;
  b
    ..piso('hvPatio', x0, x1, z0, z1, _a + .002)
    ..plano('bViejo', _n, z0, x0, x1, _a, 3.3, tinte: _crema, luz: .92)
    ..solido(x0, x1, -1, 3.4, -18, z0, hueco: true)
    ..plano('bRepello', _e, x0, z0, z1, _a, 1.2, tinte: 0x5890c0)
    ..plano('bRepello', _e, x0, z0, -8.4, 1.2, 2.9, tinte: _crema)
    ..balaustres(_e, x0 + .02, -8.4, -6.6, 1.2, 2.3, tinte: _blanco, solida: false)
    ..solido(x0 - .2, x0 + .05, -1, 3, z0, z1, hueco: true);
  for (final (x, z) in const [(x0, z1 - .32), (6.75, z1 - .32), (x1 - .34, z1 - .32), (x1 - .34, z0)]) {
    b.caja('bViejo', x, x + .34, _a, 2.62, z, z + .32, tinte: rustico, tapa: false);
  }
  // El murito y los bloques amontonados.
  b.caja('bViejo', x0 + .34, 6.75, _a, .92, z1 - .26, z1 - .06, tinte: rustico);
  for (final (x, z, y, g) in const [(9.05, -6.62, .0, .0), (9.50, -6.60, .0, .0), (9.25, -6.60, .20, .06), (9.62, -6.9, .0, .1)]) {
    b.caja('bBloque', x, x + .40, _a + y, _a + y + .20, z - g, z - g + .20, tinte: 0xb4aca0, solida: false);
  }
  b.solido(9.05, 10.06, -1, .54, -6.92, -6.40);
  // El techo de madera, con sus viguetas.
  b
    ..agua('hpTeja', const V3(x0, 2.74, z1 + .55), const V3(x1 + .30, 2.74, z1 + .55), const V3(x0, 3.40, z0), abajo: 'hMadera', tinteAbajo: 0xd0a888, canto: 0x5c4030, tinte: 0xb09890)
    ..solido(x0, x1, 2.62, 3.4, z0, z1);
  for (var i = 0; i < 6; i++) {
    final x = x0 + .3 + i * 1.32;
    b.viga('dBlanco', V3(x, 2.62, z1 + .45), V3(x, 3.27, z0), .11, tinte: 0x7c5440, luz: .85);
  }
  b
    ..viga('dBlanco', const V3(x0, 2.62, z1 - .16), const V3(x1 + .2, 2.62, z1 - .16), .16, tinte: 0x6c4838, luz: .85)
    ..viga('dBlanco', const V3(x1 - .17, 2.62, z1 + .2), const V3(x1 - .17, 2.62, z0), .16, tinte: 0x6c4838, luz: .85);
  // La pared de atrás.
  b
    ..ventana(_n, z0, 4.0, 5.1, 1.35, 2.15, tinte: 0xa8a49c, luz: .9)
    ..aire(_n, z0, 5.75, 1.75)
    ..vano('bPuerta', _n, z0, 6.4, 7.3, _a, 2.2, tinte: 0x9c7858, luz: .9)
    ..ventana(_n, z0, 7.9, 9.4, 1.35, 2.15, tinte: 0xa8a49c, luz: .9);
}

// --- La calle B: la de la izquierda -------------------------------------------------------------------------------

void _calleBOeste(Obra b) {
  const x = bxCasas0, adentro = 3.4;
  b.solido(adentro, x, -1, 3.2, bzEsquina, -32, hueco: true);
  // La crema manchada, con el techo que baja hacia la esquina (foto 58).
  b
    ..silueta('bViejo', _e, x, const [(-18, _a), (z0Porche, _a), (z0Porche, 3.30), (-18, 4.35)], tinte: 0xf0e4c4)
    ..plano('bBloque', _s, -18, adentro, x, 2.4, 4.35, tinte: 0xd8c49c)
    ..solido(adentro, x, -1, 4.35, -23.5, z0Porche, hueco: true)
    ..agua('hpTeja', const V3(x + .35, 3.30, z0Porche), const V3(adentro, 3.30, z0Porche), const V3(x + .35, 4.42, -18), tinte: 0xb8a098)
    ..tejitas(_e, x + .2, -18, 4.42, z0Porche, 3.30, tinte: 0x9c8478)
    ..ventana(_e, x, -15.6, -14.2, 1.15, 2.25, canto: 0xf4f4f0)
    ..aire(_e, x, -12.2, 1.75, w: .75, h: .5, g: .42);
  // La pared de bloques con su puerta (foto 51).
  b
    ..caja('bBloque', x - .2, x, _a, 2.55, -23.5, -18, tinte: 0xecdcb8, solida: false)
    ..vano('bPuerta', _e, x, -23.2, -22.3, _a, 2.15, tinte: 0xe8e0b8, canto: 0xb8a888)
    ..caja('bRepello', x, x + .05, _a, 2.55, -20.9, -20.7, tinte: 0xc8b898, solida: false, lados: 'sne')
    ..piso('bTierra', adentro, x - .2, -23.5, -18, _a);
  _porcheVerde(b);
  // La celeste de las rejas blancas (foto 55).
  const celeste = 0xc4e4f4;
  b
    ..plano('bRepello', _e, x, -38, -32, _a, 2.7, tinte: 0xe8f2f8)
    ..caja('bRepello', x, x + .06, _a, 2.7, -33.0, -32.4, tinte: 0x6cb0dc, solida: false, tapa: false)
    ..vano('hNegro', _e, x, -34.9, -33.2, _a, 2.3, canto: celeste)
    ..reja('bCelosia', _e, x + .08, -34.9, -33.2, _a, 2.3, solida: false)
    ..vano('hNegro', _e, x, -37.6, -35.3, .75, 2.3, canto: celeste)
    ..reja('bCelosia', _e, x + .08, -37.6, -35.3, .75, 2.3, solida: false)
    ..agua('hpPlateado', const V3(x + .55, 2.68, -38), const V3(x + .55, 2.68, -32), const V3(adentro, 3.3, -38), canto: 0x7ca0b8);
  // El portón rojo.
  const rojo = 0xd85448;
  b
    ..plano('bRepello', _e, x, -43, -38, _a, 2.62, tinte: rojo)
    ..caja('bRepello', x, x + .10, _a, 2.62, -43, -42.75, tinte: rojo, solida: false)
    ..caja('bRepello', x, x + .10, _a, 2.62, -38.25, -38, tinte: rojo, solida: false)
    ..vano('bPortonB', _e, x, -42.7, -38.3, _a + .05, 1.2, tinte: rojo, canto: 0xb04038)
    ..vano('bCorrugado', _e, x, -42.7, -38.3, 1.24, 2.45, tinte: rojo, canto: 0xb04038)
    ..agua('hpTeja', const V3(x + .22, 2.60, -43), const V3(x + .22, 2.60, -38), const V3(x - .5, 2.9, -43), puntas: true)
    ..piso('hvPatio', adentro, x - .4, -54.6, -38, 2.6);
  // La pared de piedra y la esquina anaranjada (fotos 56, 57 y 61).
  b
    ..plano('bPiedra', _e, x, -49, -43, _a, 2.62, tinte: 0xf4e8c8)
    ..vano('hNegro', _e, x, -46.9, -45.5, 1.55, 2.30, canto: _blanco, g: .02)
    ..balaustres(_e, x + .06, -46.9, -45.5, 1.52, 2.33, tinte: _blanco, paso: .28, solida: false)
    ..agua('hpTeja', const V3(x + .22, 2.60, -49), const V3(x + .22, 2.60, -43), const V3(x - .5, 2.9, -49), puntas: true)
    ..plano('bRepello', _e, x, bzEsquina, -49, .95, 2.75, tinte: 0xf09450)
    ..caja('bPiedra', x - .1, x + .06, _a, .95, bzEsquina, -49, tinte: 0xd8d0b8, solida: false, lados: 'sne')
    ..vano('hNegro', _e, x, -53.6, -50.4, 1.60, 2.35, canto: 0x8cc4dc, g: .02)
    ..balaustres(_e, x + .06, -53.6, -50.4, 1.57, 2.38, tinte: 0xa4d4e8, paso: .30, solida: false)
    ..agua('hpTeja', const V3(x + .22, 2.73, bzEsquina - .2), const V3(x + .22, 2.73, -49), const V3(x - .5, 3.05, bzEsquina - .2), puntas: true)
    ..plano('bRepello', _s, bzEsquina, adentro, x, .95, 2.75, tinte: 0xf09450)
    ..plano('bPiedra', _s, bzEsquina, adentro, x, _a, .95, tinte: 0xd8d0b8)
    ..ventana(_s, bzEsquina, 6.0, 7.4, 1.2, 2.2);
}

const z0Porche = -10.6;

/// El porche verde (foto 66): columnas blancas, el murito verde agua y las matas.
void _porcheVerde(Obra b) {
  const x0 = 6.9, x1 = bxCasas0, z0 = -32.0, z1 = -23.5, verde = 0x2c9c7c, agua = 0xa8e8d0;
  b
    ..piso('hvPatio', x0, x1, z0, z1, _a + .004, tinte: 0xf0dcc0)
    ..plano('bRepello', _e, x0, z0, z1, _a, 3.1, tinte: verde)
    ..plano('bRepello', _n, z0, x0, x1, _a, 3.0, tinte: verde)
    ..plano('bRepello', _s, z1, x0, x1, _a, 3.0, tinte: verde)
    ..solido(3.4, x0, -1, 3.4, z0, z1)
    ..solido(x0, x1, -1, 3.2, z0 - .2, z0, hueco: true)
    ..solido(x0, x1, -1, 3.2, z1, z1 + .2);
  for (final z in const [z0 + .24, -27.6, z1 - .24]) {
    b
      ..caja('dBlanco', x1 - .42, x1 - .02, _a, .42, z - .20, z + .20, tinte: _blanco, solida: false)
      ..torno('dBlanco', x1 - .22, z, const [(.19, .42), (.15, .50), (.19, 1.1), (.16, 1.9), (.12, 2.32), (.17, 2.40), (.20, 2.50), (.20, 2.58)], n: 12, tinte: _blanco)
      ..solido(x1 - .40, x1 - .04, -1, 2.7, z - .18, z + .18);
  }
  b
    ..caja('bRepello', x1 - .28, x1 - .10, _a, 1.0, z0 + .44, -27.8, tinte: agua)
    ..caja('dBlanco', x1 - .34, x1 - .04, 1.0, 1.07, z0 + .44, -27.8, tinte: _blanco, solida: false, base: true)
    ..agua('hpTeja', const V3(x1 + .55, 2.62, z0), const V3(x1 + .55, 2.62, z1), const V3(x0, 3.30, z0), abajo: 'hMadera', tinteAbajo: 0xc89c80, puntas: true)
    ..agua('hpTeja', const V3(3.0, 2.9, z0), const V3(3.0, 2.9, z1), const V3(x0, 3.30, z0))
    ..solido(x0, x1, 2.62, 3.2, z0, z1)
    ..viga('dBlanco', const V3(x1 - .22, 2.64, z0), const V3(x1 - .22, 2.64, z1), .16, tinte: 0x7c4838, luz: .9);
  for (final z in const [-31.2, -29.8, -28.4, -27.0, -25.6, -24.2]) {
    b.viga('dBlanco', V3(x1 + .45, 2.55, z), V3(x0, 3.19, z), .09, tinte: 0x7c4838, luz: .8);
  }
  b
    ..vano('bPuerta', _e, x0, -31.1, -30.2, _a, 2.2, tinte: 0xb88058, canto: _blanco)
    ..ventana(_e, x0, -29.5, -28.4, 1.0, 2.05, tinte: 0xd89888, canto: _blanco)
    ..vano('bPuerta', _e, x0, -26.6, -25.7, _a, 2.2, tinte: _blanco)
    ..torno('dRojo', 7.35, -24.1, const [(.14, _a), (.20, .48), (.21, .50)], n: 9, tinte: 0xe89878)
    ..mata('bPlanta', 7.35, -24.1, .45, 1.0, 1.0)
    ..torno('dRojo', 9.75, -24.35, const [(.14, _a), (.20, .48), (.21, .50)], n: 9, tinte: 0xe89878)
    ..mata('bMataRoja', 9.75, -24.35, .45, .9, .9)
    ..solido(7.15, 7.55, -1, 1.2, -24.3, -23.9)
    ..solido(9.57, 9.93, -1, 1.2, -24.53, -24.17);
}

/// La esquina de las rejas negras (fotos 34, 38 y 41): la casa de ladrillo. El portón está abierto y se entra al porche.
void _rejasNegras(Obra b) {
  const x0 = bxCasas1, x1 = 26.0, z0 = -11.5, z1 = -6.3, negro = 0x2c2c32, y = 2.55;
  b
    ..piso('hBaldosa', x0, x1, z0, z1, _a + .006)
    ..plano('bRepello', _n, z0, x0, x1, _a, 3.7, tinte: _blanco, luz: .9)
    ..plano('bRepello', _o, x1, z0, z1, _a, 3.0, tinte: _blanco, luz: .9)
    ..solido(x0, x1, -1, 3.8, -13, z0, hueco: true)
    ..solido(x1, x1 + .2, -1, 3.2, z0, z1)
    ..ventana(_n, z0, 20.2, 21.5, 1.0, 2.1, tinte: 0x9c9c9c, luz: .9)
    ..vano('bPuerta', _n, z0, 22.4, 23.3, _a, 2.2, tinte: 0x94684c, luz: .9)
    ..ventana(_n, z0, 24.0, 25.3, 1.0, 2.1, tinte: 0x9c9c9c, luz: .9);
  // El murito de ladrillo, con su tope de concreto y la reja de rizos.
  b
    ..caja('bLadrillo', x0, 22.6, _a, .90, z1 - .22, z1)
    ..caja('bRepello', x0 - .03, 22.63, .90, .96, z1 - .25, z1 + .03, tinte: 0xd4ccc0, solida: false, base: true)
    ..reja('bRizos', _n, z1 - .11, x0 + .12, 22.55, .96, y, tinte: negro)
    // Del lado de la otra calle: abajo, lámina negra.
    ..caja('bCorrugado', x0 + .02, x0 + .08, _a, .98, z0, z1 - .22, tinte: 0x34343a)
    ..reja('bRizos', _o, x0 + .05, z0 + .1, z1 - .3, .98, y, tinte: negro);
  // Las dos hojas del portón: una cerrada y la otra recogida hacia adentro.
  b
    ..caja('bCorrugado', 24.35, 25.85, _a + .06, .98, z1 - .14, z1 - .08, tinte: 0x34343a)
    ..reja('bRizos', _n, z1 - .11, 24.35, 25.85, .98, y, tinte: negro)
    ..plano('bRizos', _o, 22.78, z1 - 1.6, z1 - .15, _a + .06, y, tinte: negro, siempre: true, estira: true);
  for (final (x, z) in const [(x0, z1 - .12), (22.62, z1 - .12), (24.25, z1 - .12), (x1 - .14, z1 - .12), (x0, -9.0), (x0, z0)]) {
    b.caja('dBlanco', x, x + .10, _a, y + .05, z, z + .10, tinte: negro);
  }
  b
    ..viga('dBlanco', const V3(x0, y + .04, z1 - .07), const V3(x1, y + .04, z1 - .07), .12, tinte: negro)
    ..viga('dBlanco', const V3(x0 + .05, y + .04, z1), const V3(x0 + .05, y + .04, z0), .12, tinte: negro);
  // El techo: el frente blanco y la lámina oscura.
  b
    ..agua('hpTejaGris', const V3(x0 - .35, 2.72, z1 + .45), const V3(x1 + .1, 2.72, z1 + .45), const V3(x0 - .35, 3.80, z0), tinte: 0xa8a4a0, abajo: 'hMadera', tinteAbajo: 0xe8dcd0, canto: 0xf0eee8, grueso: .16)
    ..agua('hpTejaGris', const V3(x0 - .1, 3.80, z0), const V3(x1 + .1, 3.80, z0), const V3(x0 - .1, 3.2, -18), tinte: 0xa8a4a0)
    ..silueta('bRepello', _o, x0, const [(z0, y + .1), (z1, y + .1), (z0, 3.62)], tinte: _blanco)
    ..silueta('bRepello', _e, x0 + .02, const [(z0, y + .1), (z1, y + .1), (z0, 3.62)], tinte: _blanco, luz: .8)
    ..solido(x0, x1, 2.62, 3.8, z0, z1);
}

void _calleBEste(Obra b) {
  const x = bxCasas1;
  // La pared larga de ladrillo rosado, con las juntas blancas y su hilera de tejas (fotos 46 y 48).
  b
    ..caja('bLadrillo', x, x + .22, _a, 2.45, -19, -11.5, solida: false, tapa: false)
    ..caja('bRepello', x - .04, x, _a, .34, -19, -11.5, tinte: 0x8c746c, solida: false, lados: 'so')
    ..agua('hpTeja', const V3(x - .18, 2.42, -19), const V3(x - .18, 2.42, -11.5), const V3(x + .42, 2.72, -19), puntas: true)
    ..agua('hpTeja', const V3(x + 1.0, 2.42, -19), const V3(x + 1.0, 2.42, -11.5), const V3(x + .42, 2.72, -19))
    ..solido(x, 26, -1, 2.7, -19, -11.5)
    ..piso('bTierra', x + .22, 26, -19, -11.5, .1);
  // La vinotinto de techo plano (fotos 52 y 54).
  const vino = 0xb84c54;
  b
    ..caja('bViejo', x, 24.6, _a, 2.8, -25, -19, tinte: vino, lados: 'sno')
    ..caja('bRepello', x - .12, 24.7, 2.8, 2.98, -25.12, -18.9, tinte: 0x8c4448, solida: false, base: true)
    ..ventana(_o, x, -23.7, -22.6, 1.25, 2.3, tinte: 0x484c50, canto: 0x883840)
    ..aire(_o, x, -20.6, 1.75, w: .72, h: .5, g: .40)
    ..vano('bPuertaReja', _o, x, -21.9, -21.1, _a, 2.1, tinte: 0x505458, canto: 0x883840);
  for (final (x0, z) in const [(19.6, -19.4), (24.1, -19.4), (19.6, -24.7), (24.1, -24.7)]) {
    b.plano('hpCabillas', _s, z, x0 - .25, x0 + .25, 2.95, 3.75, siempre: true, estira: true);
  }
  _terraza(b);
  // La blanca alta (fotos 53, 60 y 62): la platabanda enrejada, el aire y la hilera de tejas.
  b
    ..plano('bViejo', _o, x, -47, -33, _a, 3.0, tinte: _blanco)
    ..plano('bViejo', _n, -33, x, 26, _a, 3.0, tinte: _blanco)
    ..solido(x, 26, -1, 3.2, -47, -33)
    ..caja('bRepello', x - .22, x, 3.0, 3.12, -40.2, -33, tinte: 0x7c7870, solida: false, base: true)
    ..caja('bViejo', x, x + .18, 3.0, 3.85, -40, -33, tinte: _blanco, solida: false)
    ..caja('bViejo', x, 24, 3.0, 3.85, -33.18, -33, tinte: _blanco, solida: false)
    ..piso('hvPatio', x, 26, -47, -33, 3.0)
    ..reja('bReja', _o, x + .09, -40, -33.1, 3.85, 5.0, tinte: 0x3c3c40, solida: false)
    ..reja('bReja', _n, -33.09, x + .1, 23.9, 3.85, 5.0, tinte: 0x3c3c40, solida: false)
    ..caja('bViejo', x, 24, 3.0, 5.1, -43.2, -40, tinte: _blanco, solida: false)
    ..aire(_o, x, -41.6, 3.9, w: .85, h: .6, g: .35)
    ..agua('hpTejaGris', const V3(x - .5, 5.05, -43.5), const V3(x - .5, 5.05, -32.6), const V3(24.5, 5.9, -43.5), abajo: 'hMadera')
    ..agua('hpTeja', const V3(x - .18, 2.98, -47), const V3(x - .18, 2.98, -43.2), const V3(22.5, 3.6, -47), puntas: true);
  // El garage de las rejas negras, en la esquina (fotos 59 y 65).
  const negro = 0x303036;
  b
    ..piso('bRojaLoza', bxCalle1 + .1, x, -54.2, -47.6, _a + .006)
    ..piso('hBaldosa', x, 25, bzEsquina, -47, _a, luz: .8)
    ..plano('bRepello', _o, 25, bzEsquina, -47, _a, 3.0, tinte: _blanco, luz: .7)
    ..vano('bPuerta', _o, 25, -51.6, -50.7, _a, 2.2, tinte: 0x8c6450, luz: .75)
    ..plano('bRepello', _s, -47, x, 25, _a, 3.0, tinte: _blanco, luz: .75)
    ..caja('bRepello', x, x + .32, _a, 2.75, -47.32, -47, tinte: _blanco, solida: false, tapa: false)
    ..caja('bRepello', x, x + .32, _a, 2.75, bzEsquina, bzEsquina + .32, tinte: _blanco, solida: false, tapa: false)
    ..caja('bRepello', x - .05, 25.2, 2.75, 3.08, bzEsquina - .1, -47, tinte: _blanco, solida: false, base: true)
    ..caja('bPortonB', x + .10, x + .16, _a + .05, 1.15, bzEsquina + .32, -47.32, tinte: negro, solida: false)
    ..reja('bReja', _o, x + .13, bzEsquina + .32, -47.32, 1.15, 2.72, tinte: negro, solida: false)
    ..plano('bRepello', _s, bzEsquina, x, 26, _a, 2.75, tinte: _blanco)
    ..ventana(_s, bzEsquina, 21.2, 22.8, 1.0, 2.1)
    ..solido(x, 26, -1, 3.2, bzEsquina, -47, hueco: true);
}

/// La casa rosada (foto 63): la terraza de cemento, más alta que la acera, con sus dos escalones.
void _terraza(Obra b) {
  const x0 = 19.9, x1 = 24.2, z0 = -33.0, z1 = -25.0, y = .48, rosa = 0xf07c88;
  b
    ..piso('bGrama', bxCasas1, x0, z0, z1, _a + .004)
    ..caja('hvPatio', x0, x1, _a, y, z0, z1, solida: false, tapa: false, tinte: 0xb0aca4)
    ..piso('hvPatio', x0, x1, z0, z1, y, luz: .92)
    ..caja('hvPatio', bxCasas1 + .05, x0, _a, .31, -28.9, -27.5, solida: false, tinte: 0xd0ccc4);
  b.suelos
    ..add((x0, x1, z0, z1, (_, _) => y))
    ..add((bxCasas1 + .05, x0, -28.9, -27.5, (_, _) => .31));
  _pico(b, _o, x1, 6, z0, 2.95, -30.4, 4.1, z1, 2.9, tinte: rosa);
  b
    ..ventana(_o, x1, -26.7, -25.6, 1.15, 2.4, canto: 0xf4f4f0)
    ..vano('bPuerta', _o, x1, -28.5, -27.5, y, 2.55, tinte: _blanco)
    ..ventana(_o, x1, -30.9, -30.0, 1.25, 2.3, canto: 0xf4f4f0)
    ..aire(_o, x1, -31.9, 1.8)
    ..caja('bBloque', 21.4, x1, y, 1.95, z0 + .02, z0 + .20, tinte: 0xb49c84);
  // Las matas y el medidor del borde.
  for (final (z, q) in const [(-32.5, 'bPlanta'), (-31.7, 'bMorada')]) {
    b
      ..torno('dBlanco', 20.4, z, const [(.15, y), (.21, y + .34), (.22, y + .36)], n: 9, tinte: 0xb0b4b4)
      ..mata(q, 20.4, z, y + .3, .95, .85)
      ..solido(20.22, 20.58, -1, 1.2, z - .18, z + .18);
  }
  b
    ..caja('bRepello', 19.25, 19.7, _a, 1.1, -32.7, -32.2, tinte: 0xd4ccc4)
    ..vano('hvMedidor', _o, 19.25, -32.65, -32.25, .45, 1.03, g: .01);
}

/// La cuadra hacia la izquierda de la casa: la blanca, el porche gris (fotos 39 y 40) y las que siguen.
void _cuadraEste(Obra b) {
  // La blanca y el letrero de la vecina.
  b
    ..plano('hvBlanca', _s, 9.5, 3.9, 9.6, _a, 4.04, estira: true)
    ..piso('hvPatio', 3.9, 9.6, 6.3, 9.5, _a)
    ..retazos.add(const Retazo('hvLetrero', [V3(8.15, _a, 6.52), V3(8.95, _a, 6.52), V3(8.95, 1.22, 6.80), V3(8.15, 1.22, 6.80)], V3(8.15, _a, 6.52), V3(1, 0, 0), V3(0, .968, .251), cuadro: (.80, 1.116)))
    ..retazos.add(const Retazo('hNegro', [V3(8.15, _a, 6.55), V3(8.95, _a, 6.55), V3(8.95, 1.22, 6.83), V3(8.15, 1.22, 6.83)], V3(8.95, _a, 6.55), V3(-1, 0, 0), V3(0, .968, .251), cuadro: (60, 60)))
    ..solido(8.15, 8.95, -1, 1.2, 6.55, 6.85)
    ..caja('bRepello', 9.02, 9.42, _a, 1.15, 6.38, 6.72, tinte: _crema)
    ..agua('hpTejaGris', const V3(3.9, 3.95, 9.4), const V3(9.6, 3.95, 9.4), const V3(3.9, 4.5, 15))
    ..solido(3.9, 9.6, -1, 4, 9.5, dzSala, hueco: true)
    ..solido(dxDer, 9.6, -1, 2.75, dzSala, 26)
    ..solido(3.9, 9.6, 2.75, 4, dzSala, 18);
  // El porche gris: se entra entre las dos columnas.
  const x0 = 9.6, x1 = 14.8, z0 = 6.3, z1 = 10.6, g = 0xa8acb8, claro = 0xe4e6ec;
  b
    ..piso('hvPatio', x0, x1, z0, z1, _a + .002)
    ..caja('bRepello', x0 - .1, x0 + .1, _a, 2.95, z0, z1, tinte: claro, lados: 'soe')
    ..plano('bRepello', _s, z1, x0, x1, _a, 2.95, tinte: g, luz: .92)
    ..plano('bRepello', _o, x1, z0, z1, _a, 2.95, tinte: 0xd0ccc8, luz: .95)
    ..solido(x0, x1, -1, 3.4, z1, 30)
    ..solido(x1, x1 + .2, -1, 3.4, z0, z1, hueco: true)
    ..caja('bRepello', x0 + .1, x0 + .45, _a, 2.62, z0, z0 + .30, tinte: claro, tapa: false)
    ..caja('bRepello', 13.9, 14.2, _a, 2.62, z0, z0 + .30, tinte: claro, tapa: false)
    ..caja('bRepello', 14.2, x1, _a, 1.10, z0 + .06, z0 + .22, tinte: claro)
    ..caja('bRepello', x0 - .1, x1, 2.62, 2.95, z0 - .02, z0 + .28, tinte: claro, tapa: false, base: true)
    ..caja('bRepello', x0 - .1, x1 + .1, 2.95, 3.12, z0 - .7, z0 + .3, tinte: claro, base: true)
    ..caja('bRepello', 12.0, 12.2, _a, 2.95, z1 - .10, z1, tinte: claro, solida: false, lados: 'soe')
    ..agua('hpPlateado', const V3(x0, 3.0, z0 + .3), const V3(x1, 3.0, z0 + .3), const V3(x0, 3.4, 15), abajo: 'hpLamina', tinteAbajo: 0xc8c8cc)
    ..solido(x0, x1, 2.9, 3.4, z0, 15);
  for (final z in const [7.3, 8.4, 9.5]) {
    b.viga('dBlanco', V3(x0, 2.88 + (z - z0) * .045, z), V3(x1, 2.88 + (z - z0) * .045, z), .13, tinte: 0x44444c);
  }
  b
    ..aire(_s, z1, 10.35, 1.95, w: .6)
    ..ventana(_s, z1, 10.75, 11.75, 1.05, 2.2, canto: 0xf0e8b8, tinte: 0xf4ecc8)
    ..vano('bPuerta', _s, z1, 12.45, 13.35, _a, 2.25, tinte: 0xf8f8f4)
    ..ventana(_s, z1, 13.65, 14.55, 1.05, 2.2, canto: 0xf0e8b8, tinte: 0xf4ecc8)
    ..piso('dRojo', 12.55, 13.25, z1 - .55, z1 - .12, _a + .012)
    ..torno('dBlanco', 12.3, 9.1, const [(.002, 2.62), (.04, 2.65), (.05, 2.71), (.025, 2.78), (.03, 2.95)], n: 8);
  // El corazón de madera de la pared y las matas del rincón.
  for (final (dz, dy) in const [(-.18, .20), (.0, .12), (.18, .20), (-.09, .28), (.09, .28), (-.09, .06), (.09, .06), (.0, -.06)]) {
    b.caja('dBlanco', x1 - .04, x1, 1.65 + dy, 1.74 + dy, 8.6 + dz - .045, 8.6 + dz + .045, tinte: 0xb06c44, solida: false, lejos: 24);
  }
  b
    ..torno('dRojo', 14.45, 10.25, const [(.10, _a), (.15, .42), (.16, .44)], n: 8, tinte: 0xd89070)
    ..mata('bPlanta', 14.45, 10.25, .40, .7, .7)
    ..solido(14.3, 14.6, -1, 1, 10.1, 10.4);
  // La blanca de ventanas negras y el portón gris azulado (foto 50).
  b
    ..plano('bRepello', _s, z0, 15.0, 18.2, _a, 2.85, tinte: 0xe0e4e8)
    ..ventana(_s, z0, 15.5, 16.6, 1.15, 2.1, tinte: 0x505458)
    ..ventana(_s, z0, 16.9, 17.9, 1.15, 2.1, tinte: 0x505458)
    ..caja('bRepello', 15.0, 18.3, 2.85, 3.02, z0 - .4, 13, tinte: 0xd8dce0, solida: false, base: true)
    ..plano('bRepello', _s, 10.2, 18.2, 21.6, _a, 3.0, tinte: 0xe8d088, luz: .85)
    ..vano('bPuerta', _s, 10.2, 20.0, 20.9, _a, 2.2, tinte: 0x9c5c40, luz: .85)
    ..ventana(_s, 10.2, 18.7, 19.6, 1.0, 2.0, luz: .85)
    ..piso('hvPatio', 18.2, 21.6, z0, 10.2, _a, luz: .85)
    ..plano('bRepello', _e, 18.2, z0, 10.2, _a, 2.85, tinte: 0xe0e4e8, luz: .85)
    ..caja('bCorrugado', 18.25, 21.55, _a + .05, 1.05, z0, z0 + .06, tinte: 0x586c88, solida: false)
    ..reja('bReja', _s, z0 + .03, 18.25, 21.55, 1.05, 2.45, tinte: 0x3c4450, solida: false)
    ..viga('dBlanco', const V3(18.2, 2.5, z0 + .03), const V3(21.6, 2.5, z0 + .03), .09, tinte: 0x3c4450);
  // Las dos que siguen.
  b
    ..plano('bRepello', _s, z0, 21.6, 27, _a, 2.9, tinte: 0xb4bcc4)
    ..plano('bRepello', _o, 21.6, z0, 10.2, _a, 2.9, tinte: 0xb4bcc4)
    ..vano('bPortonB', _s, z0, 21.9, 24.4, _a + .05, 2.35, tinte: 0x5c6c74)
    ..ventana(_s, z0, 25.0, 26.4, 1.0, 2.15, tinte: 0x707478)
    ..caja('bRepello', 21.5, 27, 2.9, 3.08, z0 - .55, 13, tinte: 0xc8ccd0, solida: false, base: true)
    ..plano('bRepello', _s, z0, 27, 33, _a, 2.8, tinte: 0xf0d8a0)
    ..vano('bPuerta', _s, z0, 27.6, 28.5, _a, 2.2, tinte: 0x8c5c44)
    ..ventana(_s, z0, 29.1, 30.4, 1.0, 2.1)
    ..ventana(_s, z0, 31.2, 32.4, 1.0, 2.1)
    ..agua('hpTeja', const V3(27, 2.72, z0 - .6), const V3(33, 2.72, z0 - .6), const V3(27, 3.9, 13), puntas: true)
    ..solido(x1 + .2, 60, -1, 3.1, z0, 14, hueco: true)
    ..plano('hvHileraA', _s, z0, 33, 55, _a, 3.54, estira: true)
    ..agua('hpTeja', const V3(33, 3.4, z0), const V3(55, 3.4, z0), const V3(33, 4.3, 13));
  // Enfrente: la verde agua, y las de más allá.
  const s = -6.3;
  b
    ..plano('bRepello', _n, s, 26.2, 33, _a, 2.8, tinte: 0xdcece4)
    ..vano('bPuertaReja', _n, s, 26.8, 27.8, _a, 2.25, tinte: 0x5cac88)
    ..vano('hNegro', _n, s, 28.3, 30.7, _a, 2.35, canto: 0x5cac88)
    ..reja('bReja', _n, s + .08, 28.3, 30.7, _a, 2.35, tinte: 0x4c9c78, solida: false)
    ..ventana(_n, s, 31.3, 32.5, 1.0, 2.1)
    ..agua('hpTejaGris', const V3(26.2, 2.72, s + .5), const V3(33, 2.72, s + .5), const V3(26.2, 3.9, -13), puntas: true)
    ..solido(26.2, 60, -1, 3.5, -13, s)
    ..plano('hvHileraB', _n, s, 33, 55, _a, 3.54, estira: true)
    ..agua('hpTejaGris', const V3(33, 3.45, s), const V3(55, 3.45, s), const V3(33, 4.2, -13))
    ..plano('hvFinDer', _o, 55, -12, 12, 0, 5.4, estira: true);
}

/// La calle que une las dos, que por ahora solo se ve: lo que queda enfrente de cada esquina (fotos 59, 61, 91, 100 y 101).
void _cruce(Obra b) {
  const z = -64.2;
  // Lo que falta entre las dos esquinas, de este lado (de aquí todavía no hay fotos).
  b
    ..plano('bBloque', _s, bzEsquina, -4.2, 3.4, _a, 2.6, tinte: 0xdccca8)
    ..vano('bPortonB', _s, bzEsquina, -2.0, 1.2, _a, 2.3, tinte: 0x9cb0b8)
    ..plano('bViejo', _s, bzEsquina, 26, 48, _a, 2.7, tinte: _crema)
    ..plano('bViejo', _s, bzEsquina, -58, axPlaza, _a, 2.7, tinte: 0xe0dcd0);
  void casa(double x0, double x1, int t, {double alto = 2.75, double pico = 3.9, String teja = 'hpTeja', bool dosPisos = false}) {
    final m = (x0 + x1) / 2;
    b
      ..silueta('bRepello', _n, z, [(x0, _a), (x1, _a), (x1, alto), (m, dosPisos ? alto : pico), (x0, alto)], tinte: t)
      ..plano('bRepello', _e, x1, z - 7, z, _a, alto, tinte: t)
      ..plano('bRepello', _o, x0, z - 7, z, _a, alto, tinte: t);
    if (dosPisos) {
      b.agua(teja, V3(x0 - .3, alto - .05, z + .6), V3(x1 + .3, alto - .05, z + .6), V3(x0 - .3, alto + .9, z - 7));
    } else {
      b
        ..agua(teja, V3(x0 - .2, alto - .06, z + .35), V3(x0 - .2, alto - .06, z - 7), V3(m, pico + .05, z + .35))
        ..agua(teja, V3(x1 + .2, alto - .06, z + .35), V3(x1 + .2, alto - .06, z - 7), V3(m, pico + .05, z + .35));
    }
  }

  // Frente a la calle A: la amarilla del porche, la rosada, la gris de las ventanas redondas y la roja.
  casa(-13.4, -7.2, 0xf4cc54);
  for (final x in const [-13.0, -10.6, -8.2]) {
    b.torno('dBlanco', x, z + 1.1, const [(.20, _a), (.16, .4), (.13, 2.2), (.2, 2.4), (.2, 2.5)], n: 8, tinte: _blanco);
  }
  b
    ..agua('hpTeja', const V3(-13.6, 2.55, z + 1.6), const V3(-7.0, 2.55, z + 1.6), const V3(-13.6, 2.95, z))
    ..vano('bPuerta', _n, z, -10.9, -10.0, _a, 2.2, tinte: 0x6c4030)
    ..ventana(_n, z, -9.4, -8.3, 1.0, 2.1)
    ..ventana(_n, z, -12.8, -11.7, 1.0, 2.1, tinte: 0x707478);
  casa(-20.4, -13.6, 0xf4c0c4);
  b
    ..ventana(_n, z, -15.4, -14.2, 1.0, 2.1)
    ..vano('bPuertaReja', _n, z, -17.4, -16.5, _a, 2.2)
    ..ventana(_n, z, -19.7, -18.4, 1.0, 2.1);
  casa(-27.6, -20.6, 0xa4acb4);
  b
    ..ventana(_n, z, -22.6, -21.5, 1.0, 2.2)
    ..vano('bPuerta', _n, z, -24.6, -23.6, _a, 2.3, tinte: _blanco)
    ..ventana(_n, z, -26.8, -25.7, 1.0, 2.2);
  casa(-33.6, -27.8, 0xe06058);
  b
    ..vano('bPortonB', _n, z, -31.6, -28.6, _a, 2.3, tinte: _blanco)
    ..plano('bViejo', _n, z, -58, -33.6, _a, 2.7, tinte: 0xd8dade);
  // Entre una y otra, y frente a la calle B: la anaranjada de dos pisos, la de las columnas amarillas y la del jardín.
  casa(-7.0, -.2, 0xd8e0d0);
  casa(.0, 5.6, 0xe8d8c0, teja: 'hpTejaGris');
  casa(5.8, 11.2, 0xf09c5c, alto: 5.2, dosPisos: true);
  casa(11.4, 19.0, _blanco, dosPisos: true, teja: 'hpTejaGris');
  casa(19.2, 27.0, _crema);
  b
    ..ventana(_n, z, -6.0, -4.8, 1.0, 2.1)
    ..vano('bPuerta', _n, z, -3.2, -2.3, _a, 2.2, tinte: 0x94684c)
    ..vano('bPortonB', _n, z, 1.2, 4.2, _a, 2.3, tinte: 0xc8ccd0)
    ..ventana(_n, z, 6.6, 7.9, 1.0, 2.1)
    ..vano('bPuertaReja', _n, z, 8.8, 9.7, _a, 2.2, tinte: 0x707478)
    ..ventana(_n, z, 6.6, 7.9, 3.4, 4.5)
    ..ventana(_n, z, 9.0, 10.3, 3.4, 4.5)
    ..plano('bViejo', _n, z, 27, 48, _a, 2.6, tinte: 0xe8e0d0);
  for (final (x0, x1) in const [(11.7, 14.6), (15.1, 18.7)]) {
    b
      ..vano('hNegro', _n, z, x0, x1, .9, 2.35, canto: _blanco)
      ..reja('bListones', _n, z + .08, x0, x1, .9, 2.35, solida: false);
  }
  for (final x in const [11.4, 14.6, 18.7]) {
    b.caja('bRepello', x, x + .45, _a, 2.7, z, z + .15, tinte: 0xf0b830, solida: false, tapa: false);
  }
  b
    ..mata('bPlanta', 21.0, z + .9, _a, 2.0, 1.9)
    ..mata('bPlanta', 23.2, z + .8, _a, 1.7, 1.5)
    ..vano('bPuerta', _n, z, 24.4, 25.3, _a, 2.2, tinte: 0x94684c)
    ..mata('bPalma', -30.5, -68.5, 0, 5.4, 7.6);
}

void _postes(Obra b) {
  void poste(String q, double x, double z, double w, double h) {
    b
      ..plano(q, _s, z, x - w / 2, x + w / 2, 0, h, siempre: true, estira: true)
      ..plano(q, _e, x, z - w / 2, z + w / 2, 0, h, siempre: true, estira: true)
      ..solido(x - .11, x + .11, -1, 8, z - .11, z + .11);
  }

  poste('hvPosteDoble', 12.6, 5.0, 2, 8.6);
  poste('hvPoste', -12.65, 4.8, 1.5, 8);
  poste('hvPoste', -27.2, 4.8, 1.5, 8);
  poste('hvPoste', -22.3, -33.4, 1.5, 8);
  poste('hvPoste', 18.3, -34.0, 1.5, 8);
  poste('hvPosteDoble', -21.5, -63.4, 2, 8.6);
  poste('hvPosteDoble', 10.6, -63.4, 2, 8.6);
}
