/// La Casa por dentro (planta baja): los dibujos y las caras de la sala, la cocina y los cuartos, y las tres puertas. Las
/// medidas salen de casa_dentro.dart. Las fotos: "casa 3d/segunda parte".
part of 'calle.dart';

final _zonasDentro = [
  Zona('dPiso', 2.4, 2.4, 84),
  Zona('dCrema', 3.2, 2.6, 36),
  Zona('dVerde', 3.2, 2.6, 30),
  Zona('dAzul', 3.2, 2.6, 30),
  Zona('dTecho', 3.0, 3.0, 34),
  Zona('dLed', 4.0, 4.2, 44),
  Zona('dBlanco', .3, .3, 40),
  Zona('dRojo', .2, .2, 40),
  Zona('dAmarillo', .2, .2, 40),
  Zona('dOscura', .5, .5, 40),
  Zona('dAcero', .5, .5, 40),
  Zona('dTablas', 1.2, .6, 100),
  // El comedor y la sala.
  Zona('dVentana', 2.95, 2.6, 74),
  Zona('dGris', 3.2, 2.6, 36),
  Zona('dCuadritos', .9, .55, 96),
  Zona('dCiudadA', .44, .64, 120),
  Zona('dCiudadB', .44, .64, 120),
  Zona('dReloj', .36, .70, 120),
  Zona('dTele', dxPared0 - dxIzq, 2.6, 100),
  Zona('dNichos', dzNicho - dzSala, 2.6, 110),
  Zona('dMantel', 1.0, 1.6, 100),
  Zona('dMantelLado', 1.6, .34, 80),
  Zona('dAlfombra', 1.8, 2.5, 60),
  Zona('dAlfombraR', 1.9, 1.9, 64),
  Zona('dCorneta', .42, .80, 130),
  Zona('dMata', .55, .70, 90),
  Zona('dMeson', mesonX1 - mesonX0, mesonY - cyGarage, 140),
  Zona('dMadera', 1.0, .5, 100),
  Zona('dFondoSala', dxDer - dxPared1, 2.6, 64),
  Zona('dAire', .94, .62, 110),
  Zona('dEnfriador', .37, .98, 120),
  Zona('dBotellon', .90, .42, 90),
  Zona('dPorron', .60, .40, 90),
  Zona('dFlores', .5, .40, 110),
  Zona('dAsiento', .36, .36, 110),
  Zona('dSofa', 2.4, 2.3, 110),
  Zona('dSofaLado', .87, .90, 110),
  Zona('dSofaBrazo', .27, .50, 120),
  Zona('dCuero', .6, .9, 90),
  Zona('dPaisaje', 2.2, .85, 110),
  Zona('dSepia', 1.35, .85, 110),
  // La cocina y el pasillito.
  Zona('dGabArriba', dxDer - 1.90, .70, 84),
  Zona('dGabAbajo', 2.35, .90, 90),
  Zona('dGabLado', 2.25, .90, 104),
  Zona('dHornillas', .60, .65, 90),
  Zona('dNevera', .75, 1.74, 116),
  Zona('dEspejo', .94, .94, 130),
  Zona('dPapelera', .5, .60, 90),
  // Las puertas y los cuartos.
  Zona('dPuertaLazo', .95, altoPuerta - cyGarage, 104),
  Zona('dPuertaOsc', .95, altoPuerta - cyGarage, 100),
  Zona('dPuertaLisa', .95, altoPuerta - cyGarage, 76),
  Zona('dPuertaBano', .85, altoPuerta - cyGarage, 84),
  Zona('dColchaA', 2.40, 2.05, 76),
  Zona('dColchaB', 2.50, 2.10, 76),
  Zona('dColchon', 2.4, .53, 60),
  Zona('dEstante', .95, 1.80, 96),
  Zona('dGavetero', .52, 1.10, 100),
  Zona('dTv', 1.50, .86, 60),
  Zona('dHojaCloset', .62, 2.2, 100),
  Zona('dVino', .6, 1.1, 70),
  Zona('dRopa', 1.2, 1.1, 130),
  Zona('dGorras', .5, .5, 40),
  // El baño.
  Zona('dAzulejo', 1.0, 1.32, 110),
  Zona('dPisoBano', 1.2, 1.2, 84),
  Zona('dVidrioR', .60, 1.9, 90),
  Zona('dRosado', .5, .5, 60),
  Zona('dOvalo', .36, .54, 120),
  Zona('dGabinete', .34, .44, 130),
  Zona('dAspas', .58, .58, 130),
  Zona('dRejilla', .26, .16, 100),
  Zona('dSillaEsp', .44, .56, 110),
  Zona('dSillaAsi', .46, .46, 80),
  Zona('dMonitor', .50, .32, 130),
  Zona('dLaptop', .34, .22, 130),
  Zona('dTeclado', .34, .22, 110),
];

/// De qué puerta es una hoja y en qué paso de su giro va.
final _hojaDe = Expando<(int, int)>(), _deAdentro = Expando<bool>();

/// Los cantos y el dintel de la puerta principal: se ven de los dos lados, aunque esté cerrada.
final _delVano = Expando<bool>();

/// Las caras de adentro. Van marcadas: desde afuera solo se dibujan si alguna puerta las deja ver.
final List<_Cara> _carasDentro = () {
  final l = <_Cara>[];
  const y0 = cyGarage, yG = cyTechoG;
  void t(String q, _Cara Function(String q) f) => l.addAll(_tapiz(f(q), q));

  /// Una caja con un dibujo distinto en cada lado (null: ese no se ve).
  void caja(double x0, double x1, double a, double b, double z0, double z1, {String? frente, String? atras, String? izq, String? der, String? tapa, double luz = 1}) {
    if (frente != null) t(frente, (q) => _frenteEn(q, x0, x1, z0, a, b, luz: luz));
    if (atras != null) t(atras, (q) => _frenteEn(q, x0, x1, z1, a, b, atras: true, luz: luz * .92));
    if (izq != null) t(izq, (q) => _costado(q, x0, z0, z1, a, b, true, luz: luz * .86));
    if (der != null) t(der, (q) => _costado(q, x1, z0, z1, a, b, false, luz: luz * .94));
    if (tapa != null) t(tapa, (q) => _piso(q, x0, x1, z0, z1, b, luz: luz));
  }

  // Una caja con todos sus lados del mismo dibujo.
  void bloque(String q, double x0, double x1, double a, double b, double z0, double z1, {double luz = 1, bool abajo = false}) {
    caja(x0, x1, a, b, z0, z1, frente: q, atras: q, izq: q, der: q, tapa: q, luz: luz);
    if (abajo) l.add(_cielorraso(q, x0, x1, z0, z1, a, luz: luz * .6));
  }

  // Una silueta ([p]: cuánto se mete hacia [hondo] y a qué altura) corrida a lo largo de [largo], con el dibujo envolviéndola.
  void corrido(String q, List<(double, double)> p, V3 o, V3 hondo, V3 largo, {double u1 = 1, double luz = 1}) {
    final m = estirado(p);
    V3 en(int i) => o + hondo * p[i].$1 + V3(0, p[i].$2, 0);
    for (var i = 0; i < p.length - 1; i++) {
      final a = en(i), d = en(i + 1), n = largo.cruz(d - a).unidad;
      // La luz viene del techo.
      l.add(_Cara(q, a, a + largo, d, u1: u1, v0: m[i] / m.last, v1: m[i + 1] / m.last, luz: luz * (.80 - .22 * n.y)));
    }
  }

  // Una cara de cuatro puntas cualesquiera (abajo a la izquierda, abajo a la derecha, arriba a la derecha, arriba a la izquierda).
  void cuatro(String q, V3 a, V3 b, V3 c, V3 d, {double u0 = 0, double u1 = 1, double v0 = 0, double v1 = 1, double luz = 1}) =>
      l.add(_Cara._en(_Cara(q, a, b, d, u0: u0, u1: u1, v0: v0, v1: v1, luz: luz), a, b, c, d));

  /// Algo redondo, hecho en un torno: [p], el radio a cada altura, de abajo hacia arriba. [adentro]: se ve por dentro.
  void torno(String q, double cx, double cz, double y, List<(double, double)> p, {int n = 12, double luz = 1, bool adentro = false}) {
    final m = estirado(p);
    V3 en(int k, int i) => V3(cx + p[i].$1 * sin(k * 2 * pi / n), y + p[i].$2, cz + p[i].$1 * cos(k * 2 * pi / n));
    for (var i = 0; i < p.length - 1; i++) {
      final sube = (p[i].$1 - p[i + 1].$1) / max(.001, m[i + 1] - m[i]);
      for (var k = 0; k < n; k++) {
        final a = (k + .5) * 2 * pi / n, brillo = luz * (adentro ? .55 : (.78 + .20 * cos(a - .7) + .18 * sube)), j = adentro ? k : k + 1, h = adentro ? k + 1 : k;
        cuatro(q, en(j, i), en(h, i), en(h, i + 1), en(j, i + 1), u0: 1 - j / n, u1: 1 - h / n, v0: m[i] / m.last, v1: m[i + 1] / m.last, luz: brillo);
      }
    }
  }

  /// Un palo de [a] a [b], con ese grueso.
  void viga(String q, V3 a, V3 b, double g, {double luz = 1}) {
    final d = (b - a).unidad, s = d.cruz(d.y.abs() > .9 ? const V3(1, 0, 0) : const V3(0, 1, 0)).unidad * (g / 2), t = s.cruz(d);
    final e = [s + t, s - t, s * -1.0 - t, t - s];
    for (var i = 0; i < 4; i++) {
      final p = e[i], r = e[(i + 1) % 4], fuera = p + r, k = _Cara(q, a + p, a + r, b + p);
      final brillo = luz * (.85 + .25 * fuera.unidad.y);
      l.add(k.n.punto(fuera) < 0 ? _Cara(q, a + p, a + r, b + p, luz: brillo) : _Cara(q, a + r, a + p, b + r, luz: brillo));
    }
  }

  /// Una almohada: abombada en el medio.
  void almohada(double x0, double x1, double z0, double z1, double y, {double luz = 1}) {
    const n = 6;
    double f(int i) => 1 - pow((2 * i / n - 1).abs(), 3).toDouble();
    V3 en(int i, int j) => V3(x0 + (x1 - x0) * i / n, y + .15 * sqrt(f(i) * f(j)), z0 + (z1 - z0) * j / n);
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final a = en(i, j), b = en(i + 1, j), c = en(i + 1, j + 1), d = en(i, j + 1), m = (b - a).cruz(d - a).unidad;
        final brillo = luz * (.62 - .38 * m.y + .12 * m.x);
        // En dos: así cada pedazo es plano.
        cuatro('dBlanco', a, b, d, d, luz: brillo);
        cuatro('dBlanco', b, c, d, d, luz: brillo);
      }
    }
  }

  /// Una persiana de tiras anchas en una pared que se mira hacia la calle: el tubo, las tiras echadas y el peso.
  void persiana(double x0, double x1, double a, double b, double z) {
    bloque('hNegro', x0 - .05, x1 + .05, b - .03, b + .05, z, z + .09, luz: 1.6, abajo: true);
    final n = ((b - a) / .115).round();
    for (var i = 1; i < n; i++) {
      final y = a + (b - a) * i / n;
      l
        ..add(_Cara('hNegro', V3(x1 + .02, y, z + .065), V3(x0 - .02, y, z + .065), V3(x1 + .02, y + .070, z + .03), luz: 2.1, siempre: true))
        ..add(_piso('hNegro', x0 - .02, x1 + .02, z + .055, z + .07, y, luz: 1.2));
    }
    bloque('hNegro', x0 - .03, x1 + .03, a - .02, a + .07, z + .02, z + .06, luz: 1.9, abajo: true);
  }

  /// Un televisor de pantalla plana, colgado de su brazo e inclinado hacia abajo: el marco, la pantalla hundida, la joroba
  /// de atrás y el soporte. [o]: el centro, en la pared; [fuera]: hacia dónde da; [cae]: lo que se inclina (rad).
  void tele(V3 o, V3 fuera, double w, double h, {double sale = .15, double cae = .10}) {
    final der = fuera.cruz(const V3(0, 1, 0)), u = V3(0, cos(cae), 0) + fuera * sin(cae), f = fuera * cos(cae) - V3(0, sin(cae), 0);
    void losa(V3 c, double w, double h, double g, double luz) {
      V3 en(double x, double y, double z) => c + der * (x * w / 2) + u * (y * h / 2) - f * (z * g);
      cuatro('dAcero', en(-1, -1, 0), en(1, -1, 0), en(1, 1, 0), en(-1, 1, 0), luz: luz);
      cuatro('dAcero', en(-1, 1, 0), en(1, 1, 0), en(1, 1, 1), en(-1, 1, 1), luz: luz * 1.5);
      cuatro('dAcero', en(-1, -1, 1), en(1, -1, 1), en(1, -1, 0), en(-1, -1, 0), luz: luz * .5);
      cuatro('dAcero', en(-1, -1, 1), en(-1, -1, 0), en(-1, 1, 0), en(-1, 1, 1), luz: luz * 1.15);
      cuatro('dAcero', en(1, -1, 0), en(1, -1, 1), en(1, 1, 1), en(1, 1, 0), luz: luz * .8);
    }

    final c = o + fuera * sale, medio = c - f * .045;
    losa(o + fuera * (sale - .05), .10, .18, sale - .05, .34);
    losa(medio, w * .62, h * .62, .04, .22);
    losa(c, w, h, .045, .34);
    // El marco de adelante, más angosto arriba y a los lados que abajo.
    V3 en(double x, double y) => c + der * x + u * y + f * .002;
    final x = w / 2 - .022, y0 = -h / 2 + .05, y1 = h / 2 - .022;
    cuatro('dTv', en(-x, y0), en(x, y0), en(x, y1), en(-x, y1));
    cuatro('dRojo', en(x - .06, y0 - .030), en(x - .035, y0 - .030), en(x - .035, y0 - .018), en(x - .06, y0 - .018));
  }

  /// Un cuadro colgado, con el canto del marco. En una pared a lo largo: [der], la que se ve mirando a la derecha.
  /// [partes]: si son varios en un mismo dibujo, dónde va cada uno (izquierda, arriba, derecha, abajo).
  void cuadro(String q, double pared, double z0, double z1, double a, double b, bool der, [List<(double, double, double, double)>? partes]) {
    const g = .04;
    final x0 = der ? pared - g : pared, x1 = der ? pared : pared + g;
    for (final (i, s, d, f) in partes ?? [(0.0, 0.0, z1 - z0, b - a)]) {
      final m = der ? z1 - d : z0 + i, n = der ? z1 - i : z0 + d;
      l.add(_cielorraso('hNegro', x0, x1, m, n, b - f));
      caja(x0, x1, b - f, b - s, m, n, frente: 'hNegro', atras: 'hNegro', tapa: 'hNegro', luz: 1.7);
    }
    l.add(_costado(q, der ? x0 : x1, z0, z1, a, b, der));
  }

  // --- Los pisos y los techos ---
  t('dPiso', (q) => _piso(q, cxIzq, dxPared1, dzCom, dzAncho, y0));
  t('dPiso', (q) => _piso(q, dxIzq, dxPared1, dzAncho, dzTele0, y0));
  t('dPiso', (q) => _piso(q, dxPared1, dxDer, dzSala, dzCocina, y0));
  t('dPiso', (q) => _piso(q, dxIzq, dxPared1, dzTele1, dzCocina, y0, luz: .9));
  t('dPiso', (q) => _piso(q, dxPared1, dxPasillo, dzCocina, dzEspejo, y0));
  t('dPiso', (q) => _piso(q, dxPasillo, dxDer, dzCuarto, dzFondo, y0, luz: .92));
  t('dPiso', (q) => _piso(q, dxPared1, dxPasillo, dzNicho0, dzFondo, y0, luz: .9));
  const lx0 = -.30, lx1 = 3.70, lz0 = 12.40, lz1 = 16.60;
  l.add(_cielorraso('dLed', lx0, lx1, lz0, lz1, yG));
  for (final (x0, x1, z0, z1) in const [
    (cxIzq, dxPared0, dzCom, dzAncho), (dxIzq, dxPared0, dzAncho, dzTele0), //
    (dxPared1, dxDer, dzSala, lz0), (dxPared1, lx0, lz0, lz1), (lx1, dxDer, lz0, lz1), (dxPared1, dxDer, lz1, dzCocina), //
    (dxPared0, dxPared1, dzNicho, dzMurito), (dxPared0, dxPared1, dzMurito, dzTele0), (dxIzq, dxPared0, dzTele1, dzCocina), (dxPared1, dxPasillo, dzCocina, dzEspejo), (dxOficina, dxDer, dzCuarto, dzFondo), (dxPared1, dxOficina, dzNicho0, dzFondo),
  ]) {
    t('dTecho', (q) => _cielorraso(q, x0, x1, z0, z1, yG, luz: .97));
  }

  // --- El comedor y la sala ---
  l
    ..add(_frenteEn('dVentana', cxIzq, dxPared0, dzCom, y0, yG, atras: true))
    ..add(_frenteEn('dTele', dxIzq, dxPared0, dzTele0, y0, yG))
    ..add(_piso('dAlfombra', -3.95, -2.15, 10.10, 12.60, y0 + .006))
    ..add(_piso('dAlfombraR', -4.45, -2.55, 12.75, 14.65, y0 + .006));
  persiana(-3.15, -1.95, 1.13, 2.13, dzCom);
  t('dGris', (q) => _costado(q, dxIzq, dzSala, dzTele0, y0, yG, false));
  cuadro('dCuadritos', cxIzq, 9.35, 10.25, 1.55, 2.10, false, const [(.06, .02, .38, .42), (.50, .10, .82, .52)]);
  cuadro('dCiudadA', dxIzq, 12.15, 12.59, 1.61, 2.25, false);
  cuadro('dCiudadB', dxIzq, 13.65, 14.09, 1.61, 2.25, false);
  l.add(_costado('dReloj', dxIzq + .04, 12.94, 13.30, 1.57, 2.27, false));
  // La mata del rincón, en su matero.
  torno('dPorron', mataX, mataZ, y0, const [(.10, 0), (.115, .10), (.13, .22), (.15, .36), (.155, .40), (.145, .41)], luz: 1.7);
  l.add(_piso('dOscura', mataX - .10, mataX + .10, mataZ - .10, mataZ + .10, y0 + .37, luz: .5));
  for (var k = 0; k < 3; k++) {
    final d = V3(cos(k * pi / 3), 0, sin(k * pi / 3)) * .275;
    l.add(_Cara('dMata', V3(mataX, y0 + .36, mataZ) - d, V3(mataX, y0 + .36, mataZ) + d, V3(mataX, y0 + 1.06, mataZ) - d, siempre: true, luz: 1 - .08 * k));
  }
  // El trípode de la corneta: el tubo, las tres patas y sus refuerzos.
  viga('hNegro', const V3(cornetaX, .30, cornetaZ), const V3(cornetaX, .98, cornetaZ), .045, luz: 1.6);
  bloque('hNegro', cornetaX - .035, cornetaX + .035, .58, .66, cornetaZ - .035, cornetaZ + .035, luz: 1.8);
  for (final a in const [.5, 2.6, 4.7]) {
    final d = V3(sin(a), 0, cos(a));
    viga('hNegro', V3(cornetaX, .62, cornetaZ) + d * .03, V3(cornetaX, y0 + .01, cornetaZ) + d * .31, .032, luz: 1.6);
    viga('hNegro', const V3(cornetaX, .34, cornetaZ), V3(cornetaX, .36, cornetaZ) + d * .19, .020, luz: 1.4);
  }
  // La corneta, con su fondo, y el televisor de la sala, despegado de la pared.
  caja(cornetaX - .21, cornetaX + .21, .97, 1.77, cornetaZ - .17, cornetaZ + .17, frente: 'hNegro', izq: 'hNegro', der: 'hNegro', tapa: 'hNegro', luz: 1.6);
  l.add(_frenteEn('dCorneta', cornetaX - .21, cornetaX + .21, cornetaZ + .17, .97, 1.77, atras: true));
  tele(const V3(dxIzq + .55 + 1.44, 2.33, dzTele0), const V3(0, 0, -1), .98, .58, sale: .12);
  // El banquito amarillo.
  {
    const cx = (-2.30 - 1.96) / 2, cz = 14.62;
    for (final (sx, sz) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
      viga('hNegro', V3(cx + sx * .15, y0, cz + sz * .15), V3(cx + sx * .09, .56, cz + sz * .09), .045, luz: 1.5);
    }
    torno('dAmarillo', cx, cz, .55, const [(.15, 0), (.17, .02), (.17, .06), (.15, .075), (.002, .078)]);
  }
  t('dCrema', (q) => _costado(q, cxIzq, dzCom, dzAncho, y0, yG, false));
  t('dCrema', (q) => _frenteEn(q, dxIzq, cxIzq, dzAncho, y0, yG, atras: true, luz: .93));
  t('dCrema', (q) => _costado(q, dxIzq, dzAncho, dzSala, y0, yG, false));
  t('dCrema', (q) => _costado(q, dxPared0, dzCom, 8.90, y0, yG, true));
  t('dCrema', (q) => _costado(q, dxPared0, 9.90, dzSala, y0, yG, true));
  // El mueble de los nichos: por los huecos se ve al otro lado.
  l
    ..add(_costado('dNichos', dxPared0, dzSala, dzNicho, y0, yG, true))
    ..add(_Cara('dNichos', const V3(dxPared1, y0, dzSala), const V3(dxPared1, y0, dzNicho), const V3(dxPared1, yG, dzSala), u0: 1, u1: 0, luz: .95));
  for (final (a, b) in const [(y0, 1.17), (1.75, yG)]) {
    l.add(_frenteEn('dCrema', dxPared0, dxPared1, dzNicho, a, b, atras: true, luz: .92));
  }
  for (final (y, z0, z1) in const [(.62, 11.55, 12.03), (1.17, 11.6, dzNicho), (1.83, 11.53, 12.03)]) {
    l.add(_piso('dCrema', dxPared0, dxPared1, z0, z1, y));
  }
  caja(dxPared0, dxPared1, y0, dyMurito, dzMurito, dzTele0, frente: 'dCrema', izq: 'dCrema', der: 'dCrema', tapa: 'dCrema');
  // La mesa: el tope, el mantel que cae en pliegues y las patas.
  l.add(_piso('dMantel', mesaCom.x0, mesaCom.x1, mesaCom.z0, mesaCom.z1, mesaCom.y));
  {
    const m = mesaCom, cae = .30;
    // El borde, de punta a punta por los cuatro lados: cada tanto, un pliegue que sale y otro que se mete.
    final borde = <(V3, V3)>[
      for (final (p, q, f, n) in [
        (V3(m.x0, 0, m.z0), V3(m.x1, 0, m.z0), V3(0, 0, -1), 8), (V3(m.x1, 0, m.z0), V3(m.x1, 0, m.z1), V3(1, 0, 0), 12), //
        (V3(m.x1, 0, m.z1), V3(m.x0, 0, m.z1), V3(0, 0, 1), 8), (V3(m.x0, 0, m.z1), V3(m.x0, 0, m.z0), V3(-1, 0, 0), 12), //
      ])
        for (var i = 0; i < n; i++) (p + (q - p) * (i / n), i == 0 ? (p - V3((m.x0 + m.x1) / 2, 0, (m.z0 + m.z1) / 2)).unidad * .11 : f * (i.isOdd ? .035 : .085)),
    ];
    var u = 0.0;
    for (final (i, (p, f)) in borde.indexed) {
      final (q, g) = borde[(i + 1) % borde.length];
      final largo = (q - p).largo / 1.6;
      if (u + largo > 1) u = 0;
      final arriba = V3(0, m.y, 0), abajo = V3(0, m.y - cae, 0);
      cuatro('dMantelLado', p + f + abajo, q + g + abajo, q + arriba, p + arriba, u0: u, u1: u + largo, luz: i.isOdd ? .98 : .80);
      u += largo;
    }
    for (final x in [m.x0 + .08, m.x1 - .18]) {
      for (final z in [m.z0 + .08, m.z1 - .18]) {
        bloque('dOscura', x, x + .10, y0, .80, z, z + .10, luz: 1.1);
      }
    }
  }
  // Cada silla, de palos: [ex], [ez] es hacia dónde queda el espaldar.
  void sillaCom(double cx, double cz, double ex, double ez) {
    void palo(double u0, double u1, double w0, double w1, double a, double b, {double luz = 1}) {
      final x0 = cx + ex * w0 + ez * u0, x1 = cx + ex * w1 + ez * u1, z0 = cz + ez * w0 + ex * u0, z1 = cz + ez * w1 + ex * u1;
      bloque('dOscura', min(x0, x1), max(x0, x1), a, b, min(z0, z1), max(z0, z1), luz: luz);
    }

    for (final u in const [-.20, .16]) {
      palo(u, u + .04, -.20, -.16, y0, .58);
      palo(u, u + .04, .16, .20, y0, 1.20);
    }
    palo(-.21, .21, -.21, .17, .58, .63, luz: 1.25);
    for (final (a, b) in const [(.74, .81), (.90, .97), (1.06, 1.15)]) {
      palo(-.16, .16, .17, .19, a, b, luz: 1.15);
    }
  }

  for (final z in [mesaCom.z0 + .46, mesaCom.z1 - .46]) {
    sillaCom(mesaCom.x0 + .06, z, -1, 0);
    sillaCom(mesaCom.x1 - .06, z, 1, 0);
  }
  sillaCom(-3.1, mesaCom.z0 + .06, 0, -1);
  sillaCom(-3.1, mesaCom.z1 - .06, 0, 1);

  // --- El mesón blanco y negro (el hoyo, por dentro) y los muebles de la sala ---
  caja(mesonX0, mesonX1, y0, mesonY, dzSala, mesonZ, izq: 'dCrema', der: 'dCrema');
  // El tope, de madera lisa, sobresale un poco.
  bloque('dMadera', mesonX0 - .03, mesonX1 + .03, mesonY - .035, mesonY + .005, dzSala, mesonZ + .04, abajo: true);
  l
    ..add(_frenteEn('dMeson', mesonX0, mesonX1, mesonZ, y0, mesonY, atras: true))
    ..add(_frenteEn('dFondoSala', dxPared1, dxDer, dzSala, y0, yG, atras: true))
    ..add(_frenteEn('dEnfriador', enfriador.x0, enfriador.x1, enfriador.z1, y0, 1.13, atras: true));
  // La ventana con su persiana y el aire, que sale de la pared.
  persiana(.72, 1.76, 1.51, 2.37, dzSala);
  {
    const x0 = -.41, x1 = .53, g = .22;
    corrido('dAire', const [(.21, 0), (.09, .005), (.03, .04), (.0, .10), (.0, .25), (.03, .30), (.22, .31)], const V3(x1, 2.13, dzSala + g), const V3(0, 0, -1), const V3(x0 - x1, 0, 0), luz: 1.12);
    for (final (x, der) in const [(x1, false), (x0, true)]) {
      l.add(_costado('dBlanco', x, dzSala, dzSala + g - .012, 2.15, 2.43, der, luz: .84));
    }
  }
  // El porrón, con sus flores.
  torno('dPorron', .60, 11.62, mesonY, const [(.07, 0), (.105, .05), (.13, .13), (.125, .20), (.085, .27), (.05, .31), (.048, .34), (.068, .37)], n: 14, luz: 1.25);
  for (var k = 0; k < 3; k++) {
    final d = V3(cos(k * pi / 3 + .2), 0, sin(k * pi / 3 + .2)) * .25;
    l.add(_Cara('dFlores', V3(.60, mesonY + .33, 11.62) - d, V3(.60, mesonY + .33, 11.62) + d, V3(.60, mesonY + .73, 11.62) - d, siempre: true));
  }
  // El filtro: el mueble de metal, sus dos llaves, la bandejita y el botellón volteado encima.
  {
    const f = enfriador;
    final cx = (f.x0 + f.x1) / 2, cz = (f.z0 + f.z1) / 2;
    caja(f.x0, f.x1, y0, 1.13, f.z0, f.z1, izq: 'dAcero', der: 'dAcero', tapa: 'dAcero', luz: 1.5);
    for (final (x, q) in [(cx - .08, 'dRojo'), (cx + .08, 'dBotellon')]) {
      bloque('dBlanco', x - .02, x + .02, .92, .95, f.z1, f.z1 + .06);
      bloque(q, x - .024, x + .024, .95, .975, f.z1 + .01, f.z1 + .07);
      bloque('dBlanco', x - .012, x + .012, .885, .92, f.z1 + .036, f.z1 + .06, luz: .9);
    }
    bloque('hNegro', cx - .14, cx + .14, .74, .765, f.z1, f.z1 + .08, luz: 1.8, abajo: true);
    torno('dBlanco', cx, cz, 1.13, const [(.13, 0), (.13, .03), (.08, .045)], n: 14);
    torno('dBotellon', cx, cz, 1.15, const [(.05, 0), (.055, .05), (.13, .10), (.145, .13), (.145, .20), (.135, .21), (.135, .225), (.145, .235), (.145, .29), (.135, .30), (.135, .315), (.145, .325), (.145, .39), (.125, .42), (.002, .425)], n: 14, luz: 1.08);
  }
  // El banquito redondo.
  {
    const cx = 3.62, cz = 11.66, r = .19;
    for (final (sx, sz) in const [(-1, -1), (1, -1), (-1, 1), (1, 1)]) {
      bloque('dMadera', cx + sx * .115 - .018, cx + sx * .115 + .018, y0, .83, cz + sz * .115 - .018, cz + sz * .115 + .018, luz: .75);
    }
    for (final z in const [cz - .115, cz + .115]) {
      bloque('dMadera', cx - .10, cx + .10, .42, .45, z - .010, z + .010, luz: .7);
    }
    V3 en(int k, double y) => V3(cx + r * sin(k * pi / 6), y, cz + r * cos(k * pi / 6));
    for (var k = 0; k < 12; k++) {
      l.add(_Cara('dMadera', en(k, .82), en(k + 1, .82), en(k, .87), u0: .1, u1: .2, v0: .3, v1: .4, luz: .72 + .1 * cos(k * pi / 6), siempre: true));
    }
    l.add(_piso('dAsiento', cx - .20, cx + .20, cz - .20, cz + .20, .871));
  }
  // El sofá en ele: de cuero acolchado, con el asiento redondo, el respaldo echado hacia atrás y un brazo en cada punta.
  corrido('dSofa', perfilSofa, V3(sofaA.x0 + .03, 0, sofaA.z0), const V3(0, 0, 1), V3(sofaA.x1 - sofaA.x0 - .03, 0, 0));
  corrido('dSofa', perfilSofa, V3(sofaB.x0, 0, sofaB.z1 + .06), const V3(.94, 0, 0), V3(0, 0, sofaB.z0 + .03 - sofaB.z1 - .06), u1: .625, luz: .95);
  bloque('hNegro', sofaA.x0 + .08, sofaA.x1, y0, .24, sofaA.z0 + .08, sofaA.z1 - .02);
  bloque('hNegro', sofaB.x0 + .08, sofaB.x1, y0, .24, sofaB.z0 + .08, sofaB.z1 + .06);
  l
    ..add(_costado('dSofaLado', sofaA.x0 + .03, sofaA.z0 - .01, sofaA.z1 + .01, .18, 1.08, true))
    ..add(_Cara('dSofaLado', V3(sofaB.x0 - .01, .18, sofaB.z0 + .03), V3(sofaB.x1, .18, sofaB.z0 + .03), V3(sofaB.x0 - .01, 1.08, sofaB.z0 + .03), u0: 1, u1: 0));
  corrido('dCuero', perfilBrazo, V3(sofaA.x0, 0, sofaA.z0 + .60), const V3(1, 0, 0), const V3(0, 0, -.60));
  corrido('dCuero', perfilBrazo, V3(sofaB.x0, 0, sofaB.z0), const V3(0, 0, 1), const V3(.56, 0, 0));
  l
    ..add(_frenteEn('dSofaBrazo', sofaA.x0 - .03, sofaA.x0 + .24, sofaA.z0, .22, .72))
    ..add(_Cara('dSofaBrazo', V3(sofaB.x0, .22, sofaB.z0 + .24), V3(sofaB.x0, .22, sofaB.z0 - .03), V3(sofaB.x0, .72, sofaB.z0 + .24), u0: 1, u1: 0));
  // Las paredes de la sala y la cocina.
  t('dCrema', (q) => _costado(q, dxDer, dzSala, mesonD.z0, y0, yG, true));
  t('dTablas', (q) => _costado(q, dxDer, mesonD.z0, dzCocina, mesonC.y, 2.45, true));
  t('dCrema', (q) => _costado(q, dxDer, mesonD.z0, dzCocina, 2.45, yG, true));
  cuadro('dPaisaje', dxDer, 12.05, 14.25, 1.50, 2.35, true, const [(.0, .05, .46, .80), (.50, .0, 1.70, .83), (1.74, .05, 2.20, .80)]);
  cuadro('dSepia', dxPared1, 16.60, 17.95, 1.35, 2.20, false, const [(.0, .0, .435, .82), (.455, .012, .89, .83), (.91, .024, 1.345, .84)]);
  // La barra y la columna.
  caja(barra.x0, barra.x1, y0, barra.y - .06, barra.z0 + .1, barra.z1 - .1, frente: 'dCrema', atras: 'dCrema', izq: 'dCrema', luz: .9);
  caja(barra.x0 - .05, barra.x1, barra.y - .06, barra.y, barra.z0, barra.z1, frente: 'dTablas', atras: 'dTablas', izq: 'dTablas', tapa: 'dTablas');
  caja(columna.x0, columna.x1, barra.y, yG, columna.z0, columna.z1, frente: 'dCrema', atras: 'dCrema', izq: 'dCrema', der: 'dCrema');

  // --- La cocina ---
  // El mueble de madera donde va metida la nevera; ella sale un poco, con sus dos puertas y sus agarraderas.
  {
    const n = nevera;
    final fz = n.z0 + .14, a = n.x0 + .07, b = n.x1 - .05, alto = 1.95, corte = 1.32;
    for (final (x0, x1) in [(n.x0, a - .02), (b + .02, n.x1)]) {
      caja(x0, x1, y0, n.y, fz, n.z1, frente: 'dTablas', izq: 'dTablas', der: 'dTablas', luz: .92);
    }
    caja(a - .02, b + .02, alto + .06, n.y, fz, n.z1, frente: 'dTablas', luz: .92);
    l
      ..add(_piso('dTablas', n.x0, n.x1, fz, n.z1, n.y))
      ..add(_cielorraso('dOscura', a - .02, b + .02, fz, n.z1, alto + .06, luz: .6))
      ..add(_frenteEn('hNegro', a - .02, b + .02, n.z1 - .05, y0, alto + .06));
    bloque('hNegro', a + .02, b - .02, y0, y0 + .06, n.z0 + .05, fz, luz: 1.2);
    bloque('dAcero', a, b, y0 + .05, alto, n.z0 + .075, n.z1 - .06, luz: .72);
    for (final (y1, y2, v0, v1) in [(y0 + .07, corte - .008, .0, .64), (corte + .008, alto, .66, 1.0)]) {
      caja(a, b, y1, y2, n.z0, n.z0 + .065, izq: 'dAcero', der: 'dAcero', tapa: 'dAcero', luz: .95);
      l
        ..add(_Cara('dNevera', V3(a, y1, n.z0), V3(b, y1, n.z0), V3(a, y2, n.z0), v0: v0, v1: v1))
        ..add(_cielorraso('dAcero', a, b, n.z0, n.z0 + .065, y1, luz: .5));
    }
    for (final (y1, y2) in const [(.78, 1.24), (1.40, 1.76)]) {
      bloque('dAcero', a + .045, a + .08, y1, y2, n.z0 - .055, n.z0 - .03, luz: 1.7, abajo: true);
      for (final y in [y1 + .02, y2 - .05]) {
        bloque('hNegro', a + .05, a + .075, y, y + .03, n.z0 - .03, n.z0, luz: 1.5);
      }
    }
  }
  l
    ..add(_frenteEn('dGabAbajo', mesonC.x0, mesonD.x0, mesonC.z0, y0, mesonC.y))
    ..add(_costado('dGabLado', mesonD.x0, mesonD.z0, mesonD.z1, y0, mesonD.y, true))
    ..add(_piso('dHornillas', mesonD.x0, mesonD.x1, cocinaZ0, cocinaZ1, mesonD.y + .012))
    ..add(_frenteEn('dGabArriba', mesonC.x0, dxDer, 18.25, 1.65, 2.35))
    ..add(_costado('dOscura', mesonC.x0, 18.25, dzCocina, 1.65, 2.35, true));
  // La cafetera, la licuadora y dos frascos.
  bloque('hNegro', 2.24, 2.44, mesonC.y, mesonC.y + .05, 18.22, 18.46, luz: 1.8);
  bloque('hNegro', 2.24, 2.44, mesonC.y + .05, mesonC.y + .32, 18.37, 18.46, luz: 1.8);
  bloque('hNegro', 2.24, 2.44, mesonC.y + .24, mesonC.y + .33, 18.22, 18.37, luz: 1.9, abajo: true);
  torno('dPorron', 2.34, 18.29, mesonC.y + .05, const [(.055, 0), (.065, .05), (.055, .12), (.045, .14)], luz: 1.6);
  torno('dBlanco', 2.66, 18.34, mesonC.y, const [(.075, 0), (.07, .10), (.055, .13), (.002, .131)], luz: 1.02);
  torno('dBotellon', 2.66, 18.34, mesonC.y + .13, const [(.05, 0), (.075, .20), (.078, .23)], luz: 1.25);
  torno('hNegro', 2.66, 18.34, mesonC.y + .36, const [(.078, 0), (.07, .03), (.002, .032)], luz: 2);
  for (final (x, q) in const [(2.92, 'dRojo'), (3.10, 'dOscura')]) {
    torno('dBlanco', x, 18.36, mesonC.y, const [(.045, 0), (.05, .02), (.05, .14), (.04, .16)], luz: .95);
    torno(q, x, 18.36, mesonC.y + .155, const [(.046, 0), (.046, .03), (.002, .032)], luz: 1.2);
  }
  // La olla, con su tapa y sus asas.
  {
    const x = 4.40, z = 16.82;
    final y = mesonD.y + .03;
    torno('dAcero', x, z, y, const [(.13, 0), (.135, .02), (.135, .17), (.142, .175), (.135, .18), (.09, .21), (.02, .22), (.002, .221)], n: 14, luz: 1.35);
    torno('hNegro', x, z, y + .22, const [(.02, 0), (.028, .025), (.002, .03)], n: 8, luz: 1.8);
    for (final s in const [-1, 1]) {
      bloque('hNegro', x - .035, x + .035, y + .12, y + .14, min(z + s * .13, z + s * .175), max(z + s * .13, z + s * .175), luz: 1.7, abajo: true);
    }
  }
  t('dTablas', (q) => _piso(q, mesonC.x0, mesonC.x1, mesonC.z0, mesonC.z1, mesonC.y));
  t('dTablas', (q) => _piso(q, mesonD.x0, mesonD.x1, mesonD.z0, mesonD.z1, mesonD.y));
  t('dTablas', (q) => _frenteEn(q, nevera.x1, dxDer, dzCocina, mesonC.y, 1.65, luz: .95));
  t('dCrema', (q) => _frenteEn(q, dxPasillo, dxDer, dzCocina, 2.35, yG));
  t('dOscura', (q) => _cielorraso(q, mesonC.x0, dxDer, 18.25, dzCocina, 1.65));
  t('dCrema', (q) => _frenteEn(q, dxPasillo, nevera.x0, dzCocina, y0, 2.35));
  // La campana.
  caja(4.43, dxDer, 1.80, 1.96, 16.60, 17.35, frente: 'dAcero', atras: 'dAcero', izq: 'dAcero', tapa: 'dAcero', luz: 1.3);
  l.add(_cielorraso('dAcero', 4.43, dxDer, 16.60, 17.35, 1.80, luz: .8));
  caja(4.66, dxDer, 1.96, 2.45, 16.85, 17.10, frente: 'dAcero', atras: 'dAcero', izq: 'dAcero', luz: 1.2);
  // La papelera verde, vacía.
  {
    const x = (.71 + .99) / 2, z = (18.26 + 18.54) / 2;
    torno('dPapelera', x, z, y0, const [(.105, .02), (.14, .57), (.15, .60)], n: 14);
    torno('dPapelera', x, z, y0, const [(.10, .03), (.135, .57), (.145, .60)], n: 14, adentro: true);
    l.add(_piso('dOscura', x - .075, x + .075, z - .075, z + .075, y0 + .035, luz: .5));
  }

  // --- La pared de los cuartos y el pasillito ---
  const lazo1 = dzCocina + 1.12;
  t('dCrema', (q) => _costado(q, dxPared1, dzTele0, 15.15, y0, yG, false));
  t('dCrema', (q) => _costado(q, dxPared1, 16.10, dzCocina + .22, y0, yG, false));
  t('dCrema', (q) => _costado(q, dxPared1, lazo1, dzEspejo, y0, yG, false));
  t('dCrema', (q) => _costado(q, dxPared1, dzCocina + .22, lazo1, altoPuerta, yG, false));
  t('dCrema', (q) => _costado(q, dxPasillo, dzCocina, 18.92, y0, yG, true));
  t('dCrema', (q) => _costado(q, dxPasillo, 19.85, dzEspejo, y0, yG, true));
  l
    ..add(_costado('dPuertaLazo', dxPared1 - .03, dzCocina + .22, lazo1, y0, altoPuerta, false))
    // Los cantos del vano, para que no se cuele lo de afuera por los bordes.
    ..add(_frenteEn('dCrema', dxPared1 - .05, dxPared1, lazo1, y0, altoPuerta, luz: .85))
    ..add(_frenteEn('dCrema', dxPared1 - .05, dxPared1, dzCocina + .22, y0, altoPuerta, atras: true, luz: .85))
    ..add(_cielorraso('dCrema', dxPared1 - .05, dxPared1, dzCocina + .22, lazo1, altoPuerta, luz: .7));
  t('dGris', (q) => _frenteEn(q, dxPared1, dxPasillo, dzEspejo, y0, yG));
  // El espejo redondo: el aro sale de la pared.
  {
    const cx = (dxPared1 + dxPasillo) / 2, y = 1.63, r = .47, z = dzEspejo - .06;
    l.add(_frenteEn('dEspejo', cx - r, cx + r, z, y - r, y + r));
    V3 en(int k, double z) => V3(cx + .458 * cos(k * pi / 10), y + .458 * sin(k * pi / 10), z);
    for (var k = 0; k < 20; k++) {
      l.add(_Cara('dMadera', en(k, z), en(k + 1, z), en(k, dzEspejo), u0: .1, u1: .3, v0: .3, v1: .5, luz: .45 + .2 * sin((k + .5) * pi / 10), siempre: true));
    }
  }
  // El canto de la pared de la tele, visto desde la cocina.
  t('dCrema', (q) => _frenteEn(q, dxPared0, dxPared1, dzTele0, dyMurito, yG, luz: .9));

  // --- El primer cuarto ---
  t('dVerde', (q) => _costado(q, dxIzq, dzTele1, dzCocina, y0, yG, false));
  t('dVerde', (q) => _frenteEn(q, dxIzq, dxPared0, dzTele1, y0, yG, atras: true));
  t('dVerde', (q) => _frenteEn(q, dxIzq, dxPared0, dzCocina, y0, yG, luz: .95));
  t('dAzul', (q) => _costado(q, dxPared0, dzTele1, 15.15, y0, yG, true));
  t('dAzul', (q) => _costado(q, dxPared0, 16.10, dzCocina, y0, yG, true));
  l
    ..add(_piso('dColchaA', camaA.x0, camaA.x1, camaA.z0, camaA.z1, dyCama))
    ..add(_costado('dEstante', estante.x0, estante.z0, estante.z1, y0, estante.y, true))
    ..add(_costado('dGavetero', gavetero.x1, gavetero.z0, gavetero.z1, y0, gavetero.y, false))
    ..add(_frenteEn('dGavetero', gavetero.x0, gavetero.x1, gavetero.z1, y0, gavetero.y, atras: true));
  tele(const V3(-4.0, 1.98, dzTele1), const V3(0, 0, 1), 1.52, .88, sale: .20, cae: .14);
  caja(camaA.x0, camaA.x1, y0, dyCama, camaA.z0, camaA.z1, frente: 'dColchon', der: 'dColchon');
  caja(estante.x0, estante.x1, y0, estante.y, estante.z0, estante.z1, frente: 'dOscura', atras: 'dOscura', tapa: 'dOscura');
  l.add(_piso('dOscura', gavetero.x0, gavetero.x1, gavetero.z0, gavetero.z1, gavetero.y));

  for (final z in [camaA.z0 + .16, camaA.z0 + 1.09]) {
    almohada(camaA.x0 + .06, camaA.x0 + .58, z, z + .80, dyCama);
  }
  bloque('dOscura', camaA.x0 - .04, camaA.x0 + .01, y0, 1.22, camaA.z0 - .03, camaA.z1, luz: 1.3);

  // --- La oficina ---
  t('dCrema', (q) => _frenteEn(q, dxOficina, dxDer, dzCuarto, y0, yG, atras: true));
  t('dCrema', (q) => _costado(q, dxDer, dzCuarto, dzFondo, y0, yG, true));
  t('dCrema', (q) => _frenteEn(q, dxPared1, banoPuerta0, dzFondo, y0, yG));
  t('dCrema', (q) => _frenteEn(q, banoPuerta1, dxDer, dzFondo, y0, yG));
  t('dCrema', (q) => _costado(q, dxOficina, dzCuarto, 18.92, y0, yG, false));
  t('dCrema', (q) => _costado(q, dxOficina, 19.85, dzNicho0, y0, yG, false));
  t('dCrema', (q) => _frenteEn(q, dxPared1, dxOficina, dzNicho0, y0, yG, atras: true));
  t('dCrema', (q) => _costado(q, dxPared1, dzNicho0, dzFondo, y0, yG, false));
  l
    ..add(_piso('dColchaB', camaB.x0, camaB.x1, camaB.z0, camaB.z1, dyCama))
    // El marco de la puerta del baño, que sale un poquito de la pared.
    ..add(_frenteEn('dBlanco', banoPuerta0 - .08, banoPuerta0, dzFondo - .012, y0, altoPuerta + .08, luz: .9))
    ..add(_frenteEn('dBlanco', banoPuerta1, banoPuerta1 + .08, dzFondo - .012, y0, altoPuerta + .08, luz: .9));
  tele(const V3(dxDer, 1.86, 21.10), const V3(-1, 0, 0), 1.60, .92, sale: .13, cae: .06);
  // El monitor, con su pata, y la laptop abierta.
  {
    const y = 0.90, z = 20.58, o = dxDer - 3.75;
    bloque('hNegro', o + 3.50, o + 3.68, y, y + .015, z - .12, z + .12, luz: 1.5);
    bloque('hNegro', o + 3.60, o + 3.63, y + .015, y + .25, z - .025, z + .025, luz: 1.5);
    l.add(_costado('dMonitor', o + 3.555, z - .25, z + .25, y + .12, y + .44, true));
    caja(o + 3.555, o + 3.60, y + .12, y + .44, z - .25, z + .25, frente: 'hNegro', atras: 'hNegro', der: 'hNegro', tapa: 'hNegro', luz: 1.7);
    const a = 21.02, b = 21.36;
    caja(o + 3.24, o + 3.47, y, y + .018, a, b, frente: 'dAcero', atras: 'dAcero', izq: 'dAcero');
    l
      ..add(_Cara('dTeclado', const V3(o + 3.24, y + .018, b), const V3(o + 3.24, y + .018, a), const V3(o + 3.47, y + .018, b)))
      ..add(_Cara('dLaptop', const V3(o + 3.46, y + .02, b), const V3(o + 3.46, y + .02, a), const V3(o + 3.54, y + .23, b)))
      ..add(_Cara('hNegro', const V3(o + 3.475, y + .018, a), const V3(o + 3.475, y + .018, b), const V3(o + 3.555, y + .23, a), luz: 1.6))
      ..add(_Cara('hNegro', const V3(o + 3.54, y + .23, b), const V3(o + 3.54, y + .23, a), const V3(o + 3.555, y + .23, b), luz: 1.8));
  }
  // La silla de ruedas del escritorio.
  {
    const x = 4.0, z = 20.95;
    // La estrella de cinco patas, con sus rueditas.
    for (var k = 0; k < 5; k++) {
      final d = V3(sin(k * 2 * pi / 5 + .3), 0, cos(k * 2 * pi / 5 + .3));
      viga('hNegro', V3(x, .27, z) + d * .02, V3(x, .225, z) + d * .27, .045, luz: 1.6);
      final r = V3(x, 0, z) + d * .27;
      bloque('hNegro', r.x - .024, r.x + .024, y0, .215, r.z - .024, r.z + .024);
    }
    torno('hNegro', x, z, .22, const [(.04, 0), (.045, .06), (.03, .08)], n: 8, luz: 1.6);
    bloque('dAcero', x - .022, x + .022, .22, .56, z - .022, z + .022);
    caja(x - .22, x + .22, .56, .64, z - .23, z + .23, frente: 'dSillaAsi', atras: 'dSillaAsi', izq: 'dSillaAsi', der: 'dSillaAsi', tapa: 'dSillaAsi');
    bloque('hNegro', x - .235, x - .215, .60, .76, z - .03, z + .03, luz: 1.6);
    // El espaldar, un poco echado hacia atrás.
    const p = V3(x - .19, .74, 0), q = V3(x - .27, 1.24, 0), g = V3(-.055, 0, 0), i = V3(0, 0, z - .21), d = V3(0, 0, z + .21);
    l
      ..add(_Cara('dSillaEsp', p + i, p + d, q + i))
      ..add(_Cara('dSillaEsp', p + g + d, p + g + i, q + g + d, luz: .8))
      ..add(_Cara('dSillaAsi', p + g + i, p + i, q + g + i, luz: .7))
      ..add(_Cara('dSillaAsi', p + d, p + g + d, q + d, luz: .7))
      ..add(_Cara('dSillaAsi', q + i, q + d, q + g + i));
    for (final s in const [-.25, .21]) {
      bloque('hNegro', x - .16, x + .14, .82, .85, z + s, z + s + .04, luz: 1.7, abajo: true);
      bloque('hNegro', x - .02, x + .02, .60, .82, z + s + .005, z + s + .035, luz: 1.4);
    }
  }
  // El ventilador: dos rejas redondas con las aspas adentro, el motor y la mesita de hierro.
  {
    const cx = 4.46, y = 1.17, r = .29, z0 = 22.71, z1 = 22.87;
    bloque('hNegro', ventilador.x0, ventilador.x1, .72, .75, ventilador.z0, ventilador.z1, luz: 1.5, abajo: true);
    for (final x in [ventilador.x0 + .02, ventilador.x1 - .045]) {
      for (final z in [ventilador.z0 + .02, ventilador.z1 - .045]) {
        bloque('hNegro', x, x + .025, y0, .72, z, z + .025, luz: 1.4);
      }
    }
    bloque('hNegro', cx - .13, cx + .13, .75, .78, 22.83, 23.05, luz: 1.8);
    bloque('hNegro', cx - .025, cx + .025, .78, 1.12, 22.93, 22.98, luz: 1.8);
    bloque('hNegro', cx - .07, cx + .07, y - .07, y + .07, z1, 23.03, luz: 1.8, abajo: true);
    l
      ..add(_frenteEn('dAspas', cx - r, cx + r, z0, y - r, y + r, siempre: true))
      ..add(_frenteEn('dAspas', cx - r, cx + r, z1, y - r, y + r, siempre: true, luz: .7));
    V3 en(int k, double z) => V3(cx + r * cos(k * pi / 8), y + r * sin(k * pi / 8), z);
    for (var k = 0; k < 16; k++) {
      l.add(_Cara('dRejilla', en(k, z0), en(k + 1, z0), en(k, z1), siempre: true));
    }
  }
  caja(camaB.x0, camaB.x1, y0, dyCama, camaB.z0, camaB.z1, frente: 'dColchon', der: 'dColchon', luz: .95);
  // El escaparate: el cajón, la puerta que no se abre con su gaveta, y por dentro la ropa colgada.
  {
    const e = escaparate, alto = closetAlto;
    caja(e.x0, e.x1, y0, e.y - .05, e.z0, e.z1, izq: 'dVino', der: 'dVino');
    bloque('dVino', e.x0 - .03, e.x1 + .03, e.y - .05, e.y, e.z0, e.z1 + .03, luz: .8, abajo: true);
    l
      ..add(_frenteEn('dVino', e.x0, e.x1, e.z1, alto, e.y - .05, atras: true, luz: .8))
      ..add(_frenteEn('dVino', closetX1, e.x1, e.z1, y0, alto, atras: true, luz: .8))
      ..add(_frenteEn('dVino', e.x0, closetX0, e.z1, y0, .42, atras: true, luz: 1.0))
      ..add(_frenteEn('hNegro', e.x0 + .01, closetX0 - .01, e.z1 + .002, .415, .425, atras: true))
      ..add(_Cara('dHojaCloset', V3(closetX0 - .005, .42, e.z1 + .012), V3(e.x0, .42, e.z1 + .012), V3(closetX0 - .005, alto, e.z1 + .012), v0: .12));
    torno('dAcero', (e.x0 + closetX0) / 2, e.z1 + .02, .28, const [(.0, 0), (.02, .008), (.02, .024), (.0, .03)], n: 8, luz: 1.8);
    // Por dentro.
    l
      ..add(_frenteEn('dVino', closetX0, closetX1, closetZ0, y0, alto, atras: true, luz: .62))
      ..add(_costado('dVino', closetX0, closetZ0, e.z1, y0, alto, false, luz: .70))
      ..add(_costado('dVino', closetX1, closetZ0, e.z1, y0, alto, true, luz: .58))
      ..add(_cielorraso('dVino', closetX0, closetX1, closetZ0, e.z1, alto, luz: .4))
      ..add(_piso('dVino', closetX0, closetX1, closetZ0, e.z1, y0 + .03, luz: .6))
      ..add(_frenteEn('dVino', closetX0, closetX1, e.z1, y0, y0 + .03, atras: true, luz: .8));
    viga('dAcero', const V3(closetX0, 2.10, 18.98), const V3(closetX1, 2.10, 18.98), .028, luz: 1.3);
    l
      ..add(_frenteEn('dRopa', closetX0 + .02, closetX1 - .02, 18.86, 1.0, 2.10, atras: true, siempre: true, luz: .78))
      ..add(_Cara('dRopa', const V3(closetX0 + .04, 1.04, 18.97), const V3(closetX1 - .04, 1.04, 18.97), const V3(closetX0 + .04, 2.11, 18.97), siempre: true, luz: .95));
    // Las gorras de arriba y una bolsa.
    for (final (x, z, r, tono) in const [(2.75, 19.15, .12, 1.0), (3.05, 19.22, .11, .55), (3.55, 19.12, .19, .8)]) {
      torno('dGorras', x, z, e.y, [(r, 0), (r * 1.02, r * .35), (r * .86, r * .72), (r * .5, r * .98), (.002, r * 1.06)], n: 10, luz: tono);
      l.add(_piso('dGorras', x - r * .8, x + r * .8, z + r * .6, z + r * 1.7, e.y + .02, luz: tono * .8));
    }
    bloque('dBlanco', 3.85, 4.20, e.y, e.y + .06, 19.0, 19.3, luz: .85);
  }

  // --- El baño ---
  {
    const a = dzBano, f = banoZ1, w = 'dAzulejo';
    t(w, (q) => _costado(q, banoX0, a, f, y0, yG, false, luz: .95));
    t(w, (q) => _costado(q, banoX1, a, f, y0, yG, true, luz: .90));
    t(w, (q) => _frenteEn(q, banoX0, banoX1, f, y0, yG));
    t(w, (q) => _frenteEn(q, banoX0, banoPuerta0, a, y0, yG, atras: true, luz: .86));
    t(w, (q) => _frenteEn(q, banoPuerta1, banoX1, a, y0, yG, atras: true, luz: .86));
    t('dPisoBano', (q) => _piso(q, banoX0, banoX1, a, f, y0));
    t('dTecho', (q) => _cielorraso(q, banoX0, banoX1, a, f, yG, luz: .95));
    // La cenefa marrón, que da toda la vuelta.
    bloque('dMadera', banoX0, banoX1, 2.24, 2.275, f - .02, f, luz: .55, abajo: true);
    bloque('dMadera', banoX0, banoX0 + .02, 2.24, 2.275, a, f, luz: .55, abajo: true);
    bloque('dMadera', banoX1 - .02, banoX1, 2.24, 2.275, a, f, luz: .55, abajo: true);
    // El desagüe, el bombillo y el suiche.
    l.add(_piso('hNegro', 2.86, 3.0, 23.93, 24.07, y0 + .004, luz: 1.8));
    torno('dBlanco', 2.95, 24.5, yG - .13, const [(.002, 0), (.035, .015), (.045, .05), (.03, .09), (.055, .10), (.055, .13)], n: 10);
    bloque('dCrema', 3.62, 3.70, 1.36, 1.49, a, a + .012, abajo: true);
    bloque('dBlanco', 3.65, 3.67, 1.40, 1.44, a + .012, a + .026, abajo: true);

    /// Algo ovalado: en cada altura, su medio ancho, su medio fondo y cuánto se corre hacia la puerta.
    void ovalo(double cx, double cz, List<(double, double, double, double)> p, {int n = 14, double luz = 1, bool adentro = false}) {
      V3 en(int k, int i) => V3(cx + p[i].$2 * sin(k * 2 * pi / n), p[i].$1, cz - p[i].$4 + p[i].$3 * cos(k * 2 * pi / n));
      for (var i = 0; i < p.length - 1; i++) {
        final sube = (p[i].$2 - p[i + 1].$2) / max(.02, (p[i + 1].$1 - p[i].$1).abs());
        for (var k = 0; k < n; k++) {
          final g = (k + .5) * 2 * pi / n, brillo = luz * (adentro ? .72 - .1 * cos(g) : (.78 - .16 * cos(g) + .08 * sin(g) + .10 * sube.clamp(-1.5, 1.5))), j = adentro ? k : k + 1, h = adentro ? k + 1 : k;
          // En dos: así cada pedazo es plano.
          cuatro('dRosado', en(j, i), en(h, i), en(h, i + 1), en(h, i + 1), luz: brillo);
          cuatro('dRosado', en(j, i), en(h, i + 1), en(j, i + 1), en(j, i + 1), luz: brillo);
        }
      }
    }

    // El lavamanos: la columna, la taza ovalada con su hueco y las llaves.
    {
      final cx = (lavamanos.x0 + lavamanos.x1) / 2;
      const cz = banoZ1 - .22;
      ovalo(cx, cz + .04, [(y0, .12, .10, 0), (.24, .09, .08, 0), (.66, .075, .07, 0), (.76, .10, .09, 0)], n: 10);
      ovalo(cx, cz, [(.74, .09, .08, 0), (.84, .22, .17, .02), (.93, .265, .215, .02), (.965, .27, .22, .02), (.975, .255, .205, .02), (.965, .235, .185, .02)]);
      ovalo(cx, cz, [(.85, .06, .05, .02), (.90, .17, .13, .02), (.968, .235, .185, .02)], adentro: true, luz: .95);
      l.add(_piso('dRosado', cx - .06, cx + .06, cz - .07, cz + .03, .852, luz: .6));
      bloque('dRosado', cx - .24, cx + .24, .88, .975, f - .11, f, luz: .97, abajo: true);
      bloque('dAcero', cx - .10, cx + .10, .975, .99, f - .09, f - .04, luz: 1.8);
      for (final x in [cx - .08, cx + .08]) {
        torno('dAcero', x, f - .065, .99, const [(.018, 0), (.03, .012), (.03, .035), (.012, .045), (.002, .046)], n: 8, luz: 2);
      }
      viga('dAcero', V3(cx, .99, f - .065), V3(cx, 1.05, f - .10), .028, luz: 1.9);
      viga('dAcero', V3(cx, 1.05, f - .10), V3(cx, 1.03, f - .20), .024, luz: 1.9);
      viga('dBlanco', V3(cx + .06, .62, cz + .06), V3(cx + .20, .56, f - .01), .025);
      l.add(_frenteEn('dOvalo', cx - .02, cx + .36, f - .012, 1.32, 1.86, siempre: true));
    }
    // La poceta: el pie, la taza, la tapa cerrada, el tanque y su papel.
    {
      final cx = (poceta.x0 + poceta.x1) / 2;
      const cz = banoZ1 - .43;
      ovalo(cx, cz, [(y0, .13, .24, .02), (.22, .12, .21, .02), (.34, .13, .20, .04), (.46, .19, .25, .06), (.53, .205, .28, .07)]);
      ovalo(cx, cz, [(.53, .215, .29, .07), (.565, .215, .29, .07), (.585, .19, .26, .07), (.59, .002, .002, .07)], luz: 1.05);
      bloque('dRosado', cx - .14, cx + .14, .42, .60, f - .26, f - .02, luz: .9);
      caja(cx - .20, cx + .20, .60, .95, f - .20, f, frente: 'dRosado', izq: 'dRosado', der: 'dRosado', luz: .97);
      l.add(_cielorraso('dRosado', cx - .20, cx + .20, f - .20, f, .60, luz: .5));
      bloque('dRosado', cx - .215, cx + .215, .95, .99, f - .215, f, abajo: true);
      torno('dAcero', cx + .04, f - .11, .99, const [(.025, 0), (.022, .008), (.002, .01)], n: 8, luz: 2);
      torno('dBlanco', cx - .08, f - .11, .99, const [(.055, 0), (.055, .10), (.018, .101)], n: 12);
      torno('dOscura', cx - .08, f - .11, 1.092, const [(.018, 0), (.002, .001)], n: 8);
      viga('dBlanco', V3(cx - .22, .30, f - .015), V3(cx - .16, .62, f - .06), .018);
    }
    // La papelera roja, con su tapa.
    torno('dRojo', 2.82, f - .17, y0, const [(.105, 0), (.115, .10), (.12, .27), (.128, .275), (.128, .30), (.09, .335), (.002, .345)], n: 14, luz: 1.35);
    bloque('dRojo', 2.79, 2.85, y0 + .01, y0 + .03, f - .33, f - .27, luz: 1.1);
    // El gabinetico rosado de la pared.
    caja(3.02, 3.36, 1.42, 1.86, f - .11, f, izq: 'dRosado', der: 'dRosado', tapa: 'dRosado', luz: .9);
    l
      ..add(_cielorraso('dRosado', 3.02, 3.36, f - .11, f, 1.42, luz: .55))
      ..add(_frenteEn('dGabinete', 3.02, 3.36, f - .112, 1.42, 1.86));
    // La división de la ducha: el riel de arriba, el de abajo, los parales y el vidrio fijo.
    const x0 = duchaX0 - .02, x1 = duchaX1 + .02;
    bloque('dBlanco', x0, x1, duchaAlto, duchaAlto + .10, a, f, luz: .98, abajo: true);
    bloque('dBlanco', x0, x1, y0, y0 + .045, a, f, luz: .9);
    for (final z in const [a, f - .04]) {
      bloque('dBlanco', x0, x1, y0, duchaAlto, z, z + .04, luz: .94);
    }
    void panel(double x, double z0, double z1) {
      l
        ..add(_Cara('dVidrioR', V3(x + .012, y0 + .045, z0), V3(x + .012, y0 + .045, z1), V3(x + .012, duchaAlto, z0), siempre: false))
        ..add(_costado('dVidrioR', x - .012, z0, z1, y0 + .045, duchaAlto, true));
    }

    panel(duchaX1 - .012, duchaMedio - .03, f - .04);
    // Los frascos que están encima del riel, la llave azul y el tubo.
    for (final (z, r, h, q) in const [(25.52, .028, .19, 'dAmarillo'), (25.44, .030, .22, 'dBlanco'), (25.35, .027, .20, 'dBlanco')]) {
      torno(q, 3.95, z, duchaAlto + .10, [(r, 0), (r, h * .72), (r * .4, h * .82), (r * .45, h), (.002, h + .001)], n: 8);
    }
    viga('dBlanco', const V3(4.55, 1.95, f - .02), const V3(4.55, 1.95, f - .13), .04);
    viga('dBlanco', const V3(4.55, 1.95, f - .13), const V3(4.55, 1.86, f - .15), .035);
    torno('dAzul', 4.55, f - .07, 1.97, const [(.012, 0), (.035, .015), (.035, .03), (.002, .032)], n: 8, luz: .8);
    l.add(_piso('hNegro', 4.45, 4.57, 24.5, 24.62, y0 + .004, luz: 1.8));
  }
  caja(escritorio.x0, escritorio.x1, escritorio.y - .05, escritorio.y, escritorio.z0, escritorio.z1, frente: 'dTablas', atras: 'dTablas', izq: 'dTablas', tapa: 'dTablas', luz: 1.15);
  for (final z in [escritorio.z0 + .02, escritorio.z1 - .06]) {
    caja(escritorio.x0 + .05, escritorio.x1, y0, escritorio.y - .05, z, z + .04, frente: 'dOscura', atras: 'dOscura', izq: 'dOscura');
  }

  for (final z in [camaB.z0 + .18, camaB.z0 + 1.12]) {
    almohada(camaB.x0 + .06, camaB.x0 + .58, z, z + .80, dyCama);
  }

  // --- Los huecos de las puertas: el canto de la pared y el dintel ---
  for (final (i, p) in puertasCasa.indexed) {
    // La de la ducha y las del closet llevan lo suyo aparte.
    if (p.alto != altoPuerta) continue;
    final desde = l.length;
    if (p.aLoAncho) {
      l
        ..add(_costado('dCrema', p.x0, p.z0, p.z1, y0, altoPuerta, false, luz: .85))
        ..add(_costado('dCrema', p.x1, p.z0, p.z1, y0, altoPuerta, true, luz: .85))
        ..add(_frenteEn('dCrema', p.x0, p.x1, p.z0, altoPuerta, yG))
        ..add(_frenteEn('dAzulejo', p.x0, p.x1, p.z1, altoPuerta, yG, atras: true, luz: .86));
    } else {
      l
        ..add(_frenteEn('dCrema', p.x0, p.x1, p.z1, y0, altoPuerta, luz: .85))
        ..add(_frenteEn('dCrema', p.x0, p.x1, p.z0, y0, altoPuerta, atras: true, luz: .85))
        ..add(_costado(i == 1 ? 'dAzul' : 'dCrema', p.x0, p.z0, p.z1, altoPuerta, yG, true))
        ..add(_costado(i == 0 ? 'hEstuco' : 'dCrema', p.x1, p.z0, p.z1, altoPuerta, yG, false));
    }
    l
      ..add(_cielorraso('dCrema', p.x0, p.x1, p.z0, p.z1, altoPuerta, luz: .75))
      // El umbral.
      ..add(_piso('dOscura', p.x0, p.x1, p.z0, p.z1, y0 + .004, luz: .9));
    if (i == 0) {
      for (final k in l.skip(desde)) {
        _delVano[k] = true;
      }
    }
  }
  return l;
}();

/// Las hojas de las puertas, en cada paso de su giro: solo se dibuja el que toca.
final List<_Cara> _carasHojas = () {
  final l = <_Cara>[];
  for (final (i, p) in puertasCasa.indexed) {
    final q = const ['hPuerta', 'dPuertaLisa', 'dPuertaOsc', 'dPuertaBano', 'dVidrioR', 'dHojaCloset'][i];
    final largo = p.aLoAncho ? p.x1 - p.x0 : p.z1 - p.z0;
    for (var k = 0; k < pasosHoja; k++) {
      void pon(_Cara c) {
        _hojaDe[c] = (i, k);
        l.add(c);
      }

      final va = k / (pasosHoja - 1);
      if (p.corre) {
        // Rueda hacia el fondo, por delante del vidrio fijo.
        final z0 = p.z0 + .04 + va * (largo - .10), z1 = z0 + largo - .04, x = p.x0 + .012;
        pon(_costado(q, x - .010, z0, z1, cyGarage + .045, p.alto, true));
        pon(_Cara(q, V3(x + .010, cyGarage + .045, z0), V3(x + .010, cyGarage + .045, z1), V3(x + .010, p.alto, z0)));
        pon(_frenteEn('dBlanco', x - .010, x + .010, z0, cyGarage + .045, p.alto));
        // La agarradera: la barra que sale del vidrio.
        pon(_costado('dBlanco', x - .035, z0 + .02, z1 - .04, 1.02, 1.09, true));
        pon(_piso('dBlanco', x - .035, x - .010, z0 + .02, z1 - .04, 1.09, luz: 1));
        continue;
      }
      for (final fin in p.doble ? const [false, true] : [p.bisagraFin]) {
        final ancho = (p.doble ? largo / 2 : largo) - (p.doble ? .006 : .02), s = fin ? -1.0 : 1.0, m = p.haciaMas ? 1.0 : -1.0;
        final V3 h, cierra, abre;
        if (p.aLoAncho) {
          h = V3(fin ? p.x1 - .01 : p.x0 + .01, cyGarage + .01, p.haciaMas ? p.z1 - .025 : p.z0 + .025);
          cierra = V3(s, 0, 0);
          abre = V3(0, 0, m);
        } else {
          h = V3(p.haciaMas ? p.x1 - .03 : p.x0 + .03, cyGarage + .01, fin ? p.z1 - .01 : p.z0 + .01);
          cierra = V3(0, 0, s);
          abre = V3(m, 0, 0);
        }
        final a = p.abre * va, d = cierra * cos(a) + abre * sin(a), punta = h + d * ancho, alto = V3(0, p.alto - cyGarage - .02, 0);
        // El lado desde donde se ve una cara que va de la punta a las bisagras, y el otro.
        final t = d * -1.0, lado = V3(t.z, 0, -t.x) * .02;
        pon(_Cara(q, punta + lado, h + lado, punta + lado + alto));
        pon(_Cara(q, h - lado, punta - lado, h - lado + alto, u0: 1, u1: 0, luz: .92));
        pon(_Cara(i == puertaCloset ? 'dVino' : 'dOscura', punta - lado, punta + lado, punta - lado + alto, siempre: true, luz: .8));
      }
    }
  }
  return l;
}();
