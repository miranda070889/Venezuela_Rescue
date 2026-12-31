/// El dibujo de la pista por trozos de 48 metros: se arma el que viene cuando hace falta y se reusa el lugar del que ya
/// pasó. Así una pista larga ocupa lo mismo que una corta.
library;

import 'dart:math';
import 'dart:typed_data';

import 'ciudad.dart';
import 'mallas.dart';
import 'pista.dart';
import 'reglas.dart';

/// La luz, la niebla y el cielo de un lugar.
class Ambiente {
  const Ambiente(this.v);

  /// Sol (rojo, verde, azul), cielo que alumbra (3), suelo que alumbra (3), niebla (3), densidad, cielo arriba (3), rayos.
  final List<double> v;
  static const _de = {
    Bioma.bosque: Ambiente([1.45, 1.22, .86, .40, .47, .50, .19, .18, .12, .66, .72, .66, .0052, .30, .47, .68, 1]),
    Bioma.desierto: Ambiente([1.95, 1.45, .92, .42, .45, .55, .36, .27, .18, .90, .74, .56, .0030, .22, .42, .74, 0]),
    Bioma.montana: Ambiente([1.05, 1.02, .98, .48, .53, .60, .22, .22, .22, .70, .75, .80, .0080, .46, .55, .66, .15]),
    Bioma.nieve: Ambiente([1.10, 1.06, 1.02, .50, .57, .68, .36, .40, .47, .78, .84, .91, .0060, .46, .58, .74, 0]),
    Bioma.sabana: Ambiente([1.80, 1.26, .74, .42, .42, .46, .30, .22, .13, .88, .72, .52, .0036, .34, .46, .66, 0]),
    Bioma.playa: Ambiente([1.85, 1.50, 1.08, .42, .52, .66, .34, .30, .24, .74, .84, .92, .0024, .16, .44, .84, 0]),
    // Las seis de la tarde: el sol naranja casi en el suelo, el horizonte encendido y el cielo morado.
    Bioma.ciudad: Ambiente([2.70, 1.16, .46, .60, .48, .72, .33, .24, .26, 1.02, .46, .25, .0040, .23, .115, .42, .6]),
    Bioma.rio: Ambiente([1.60, 1.40, 1.10, .42, .50, .58, .22, .24, .18, .72, .80, .86, .0040, .24, .48, .80, .25]),
  };
  static const _lluvia = Ambiente([.42, .44, .48, .46, .50, .55, .17, .18, .18, .47, .52, .56, .0092, .36, .41, .47, 0]);

  /// Lloviendo al atardecer: más gris, pero todavía morado y con el horizonte naranja.
  static const _lluviaTarde = Ambiente([1.20, .58, .36, .54, .45, .64, .27, .21, .24, .80, .41, .36, .0058, .22, .135, .37, 0]);

  static const _niebla = Ambiente([.50, .50, .50, .56, .60, .64, .24, .25, .26, .72, .76, .79, .0165, .62, .67, .72, 0]);

  static const _noche = Ambiente([.11, .13, .19, .045, .055, .085, .022, .025, .034, .020, .027, .046, .0052, .006, .010, .026, 0]);

  /// El amanecer, según qué parte del camino va: la noche que se acaba, la franja rosada, el sol naranja y el día.
  static const _alba = [
    (.22, Ambiente([.42, .47, .68, .27, .33, .50, .12, .13, .165, .12, .155, .26, .0044, .035, .06, .16, 0])),
    (.38, Ambiente([1.10, .68, .60, .46, .43, .55, .22, .19, .20, .68, .44, .45, .0050, .15, .21, .45, .3])),
    (.50, Ambiente([2.30, 1.34, .66, .54, .49, .52, .28, .23, .16, .98, .66, .40, .0046, .24, .38, .68, 1.3])),
    (.70, Ambiente([2.75, 2.20, 1.42, .60, .66, .70, .35, .32, .20, .88, .84, .74, .0034, .17, .42, .84, 1.1])),
  ];
  static List<double> _amanecer(double f) {
    if (f <= _alba.first.$1) return [..._alba.first.$2.v];
    for (var k = 1; k < _alba.length; k++) {
      final (a, va) = _alba[k - 1];
      final (b, vb) = _alba[k];
      if (f < b) return _mezcla(va.v, vb.v, (f - a) / (b - a));
    }
    return [..._alba.last.$2.v];
  }

  static List<double> _mezcla(List<double> a, List<double> b, double f) => [for (var i = 0; i < a.length; i++) a[i] + (b[i] - a[i]) * f];

  /// Cómo se ve en [s]: cambia poco a poco de un lugar a otro.
  static List<double> en(Pista p, double s) {
    if (p.etapa.amanece) {
      // Lloviendo, el alba se ve más gris, pero sigue aclarando.
      final f = (s - Pista.salida) / (p.meta - Pista.salida), alba = _amanecer(f);
      return _mezcla(alba, _lluvia.v, p.en(p.lluvia, s).clamp(0.0, 1.0) * (.12 + .5 * f.clamp(0.0, 1.0)));
    }
    if (p.etapa.atardece) return _mezcla(_de[Bioma.ciudad]!.v, _lluviaTarde.v, p.en(p.lluvia, s).clamp(0.0, 1.0));
    final o = List.filled(17, 0.0);
    for (var k = 0; k < 9; k++) {
      final a = _de[Bioma.values[p.bioma[p.muestra(s + (k - 3) * 22)]]]!.v;
      for (var i = 0; i < o.length; i++) {
        o[i] += a[i] / 9;
      }
    }
    final dia = _mezcla(_mezcla(o, _lluvia.v, p.en(p.lluvia, s).clamp(0.0, 1.0)), _niebla.v, p.en(p.niebla, s).clamp(0.0, 1.0));
    return p.etapa.noche ? ([..._noche.v]..[12] = max(_noche.v[12], dia[12] * .8)) : dia;
  }
}

const filasTrozo = pasosTrozo + 1;
const _lados = 11, columnasTrozo = _lados * 2 - 1;
const maxMatas = 150, maxCosas = 110;

/// Los índices de todos los trozos: son iguales.
Uint16List indicesTrozo() {
  final l = <int>[];
  for (var i = 0; i < filasTrozo - 1; i++) {
    for (var j = 0; j < columnasTrozo - 1; j++) {
      final a = i * columnasTrozo + j, b = a + 1, c = a + columnasTrozo, d = c + 1;
      l.addAll([a, b, d, a, d, c]);
    }
  }
  return Uint16List.fromList(l);
}

class Trozo {
  Trozo(this.mensaje, this.rayos);

  /// Listo para el motor (ver MotorRally.kt).
  final Uint8List mensaje;

  /// Dónde caen rayos de luz.
  final List<P3> rayos;
}

class Mundo {
  Mundo(this.p, {this.limpio = false});
  final Pista p;

  /// El Ultra light: sin hierba en las orillas ni público. Lo demás queda en el mismo sitio.
  final bool limpio;

  static double _azarEn(int x, int z) {
    var h = x * 374761393 + z * 668265263;
    h = (h ^ (h >> 13)) * 1274126177 & 0x7fffffff;
    return ((h ^ (h >> 16)) & 0xffff) / 65535;
  }

  static double ruido(double x, double z) {
    final i = x.floor(), j = z.floor();
    double s(double t) => t * t * (3 - 2 * t);
    final u = s(x - i), v = s(z - j);
    final a = _azarEn(i, j), b = _azarEn(i + 1, j), c = _azarEn(i, j + 1), d = _azarEn(i + 1, j + 1);
    return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
  }

  static const _lejos = [0.0, 1.7, 7.0, 18.0, 42.0, 95.0];

  /// Hasta dónde llega el suelo a ese lado sin meterse en otra parte del camino que pase cerca.
  /// El segundo número es la muestra de esa otra parte (-1: no hay).
  (double, int) _hasta(int i, double lado) {
    var cual = -1;
    final cx = p.x[i], cz = p.z[i], rx = cos(p.rumbo[i]) * lado, rz = sin(p.rumbo[i]) * lado;
    var m = lado > 0 && p.playa[i] > .3 ? 460.0 : 100.0;
    for (final j in _cerca) {
      if ((j - i).abs() < 5) continue;
      // El punto a la misma distancia de los dos centros, yendo por este lado.
      final dx = p.x[j] - cx, dz = p.z[j] - cz, q = dx * rx + dz * rz;
      if (q <= .01) continue;
      final e = (dx * dx + dz * dz) / (2 * q);
      if (e < m) {
        m = e;
        cual = j;
      }
    }
    // Con calles largas al lado, los dos suelos se montan un poco: que no quede una rendija por donde se vea el cielo.
    return (m * (p.abiertas ? 1.012 : .985), cual);
  }

  /// Las muestras del camino que pasan cerca del trozo que se arma: así no hay que mirar la pista entera en cada fila.
  final _cerca = <int>[];
  void _buscaCerca(int i) {
    _cerca.clear();
    final lejos = p.playa[i] > .1 || p.playa[min(p.n - 1, i + pasosTrozo)] > .1 ? 560.0 : 250.0;
    for (var j = 0; j < p.todas; j += 3) {
      final dx = p.x[j] - p.x[i], dz = p.z[j] - p.z[i];
      if (dx * dx + dz * dz < lejos * lejos) _cerca.add(j);
    }
  }

  /// El nivel del río de esa fila, o null.
  double? _agua(int i) {
    if (p.rio[i] == 0) return null;
    var a = i, b = i;
    while (p.rio[max(0, a - 1)] != 0 && a > 0) {
      a--;
    }
    while (p.rio[min(p.n - 1, b + 1)] != 0 && b < p.n - 1) {
      b++;
    }
    return p.y[(a + b) ~/ 2] + (p.rio[i] == 1 ? .13 : -4.5);
  }

  /// La altura del suelo en la muestra [i], del camino o de una calle cerrada.
  double _altura(int i, double d) => i < p.n ? p.altura(i * paso, d) : p.alturaCalle((i - p.n) ~/ p.muestrasCalle, (i - p.n) % p.muestrasCalle, d);

  /// Una fila: distancia al centro, altura, y cuánto hay de terreno, roca, lodo y agua.
  List<List<double>> _fila(int i) {
    final w = p.ancho[i], agua = _agua(i), s = i * paso;
    // Donde el camino empalma con otra calle no hay orilla: el borde se hunde, y el piso lo pone la otra.
    final cual = i < p.n ? p.bolsa[i] - 1 : -1, empalme = cual < 0 ? 0.0 : p.cruces[cual].lado.toDouble();
    var empalma = false;
    if (cual >= 0) {
      // En las calles abiertas se mira hasta donde [Pista.bolsa] las da por pegadas: que el pasto no se les meta encima.
      for (final mas in p.abiertas ? const [.9, 1.3, 1.7] : const [.9]) {
        final d = empalme * (w + mas);
        final (t, u) = p.enCalle(cual, p.x[i] + cos(p.rumbo[i]) * d, p.z[i] + sin(p.rumbo[i]) * d);
        empalma |= t > 0 && u.abs() < Cruce.medio;
      }
    }
    final hastaI = _hasta(i, -1), hastaD = _hasta(i, 1);
    final o = List.generate(columnasTrozo, (_) => List.filled(6, 0.0));
    for (var j = 0; j < columnasTrozo; j++) {
      final k = (j - (_lados - 1)).abs(), l = j < _lados - 1 ? -1.0 : 1.0, f = o[j];
      final borde = l > 0 ? p.bordeD[i] : p.bordeI[i], alto = l > 0 ? p.altoD[i] : p.altoI[i];
      if (k < 4) {
        final double d = l * w * const [0.0, .36, .70, 1.0][k];
        f[0] = d;
        f[1] = _altura(i, d);
        f[2] = k == 3 && !(empalma && l == empalme) ? .55 : 0;
        for (final q in p.zonas) {
          final a = (s - (q.s0 + q.s1) / 2) / ((q.s1 - q.s0) / 2), b = (d - (q.d0 + q.d1) / 2) / ((q.d1 - q.d0) / 2);
          final v = (1.45 - (a * a + b * b)).clamp(0.0, 1.0);
          if (v > 0) f[q.sup == Superficie.charco ? 5 : 4] = max(f[q.sup == Superficie.charco ? 5 : 4], v);
        }
        // En el camino de puro barro brilla lo hondo de las huellas, y a ratos queda el agua empozada.
        if (p.sup[i] == Superficie.lodo.index && k < 3) {
          final m = ruido(p.x[i] * .11 + d * .3, p.z[i] * .11);
          f[4] = max(f[4], .25 + m * .6);
          f[5] = max(f[5], ((m - .74) * 2.4).clamp(0.0, .55));
        }
        if (p.rio[i] == 1) {
          f[1] = agua ?? f[1];
          f[5] = 1;
        }
        continue;
      }
      if (empalma && l == empalme) {
        f[0] = l * (w + .12 + (k - 4) * .02);
        f[1] = _altura(i, l * w) - .4;
        continue;
      }
      if (k == 4) {
        final d = min(w + 1.0, borde - .1);
        f[0] = l * d;
        f[1] = _altura(i, l * d);
        f[2] = 1;
      } else {
        final (tope, otra) = l > 0 ? hastaD : hastaI;
        final cruza = i >= p.n || otra >= p.n;
        final q = _lejos[k - 5], hasta = max(tope, borde + (cruza ? .05 : .3)), mar = l > 0 ? p.playa[i] : 0.0, d = min(borde + (mar > .3 && k == columnasTrozo ~/ 2 ? 440 : q), hasta);
        final e = d - borde, x = p.x[i] + cos(p.rumbo[i]) * l * d, z = p.z[i] + sin(p.rumbo[i]) * l * d;
        final base = _altura(i, l * borde), sube = alto > 0;
        final r = sube ? (e < 1.7 ? e / 1.7 * (alto > 7 ? .52 : .5) : min(1.0, .5 + (e - 1.7) / 5.3 * .5)) : min(1.25, e / 14);
        final cresce = (e / 60).clamp(0.0, 1.0), montes = p.bioma[i] == Bioma.montana.index || p.bioma[i] == Bioma.nieve.index ? 34.0 : (p.bioma[i] == Bioma.desierto.index ? 16.0 : 13.0);
        f[0] = l * d;
        f[1] = base + alto * r + (ruido(x * .13, z * .13) - .5) * min(e, 6) * (alto.abs() > 7 ? .9 : .35) + (ruido(x * .018 + 9, z * .018) - .25) * montes * cresce;
        if (otra >= 0 && hasta < 99) {
          // Hasta la mitad del camino vecino: ahí los dos terrenos llegan a la misma altura, y no queda un corte.
          final q = (e / max(.5, hasta - borde)).clamp(0.0, 1.0);
          f[1] += ((p.y[i] + p.y[otra]) / 2 + (ruido(x * .09, z * .09) - .3) * 1.6 * min(1, (hasta - borde) / 12) - f[1]) * q * q * (3 - 2 * q);
        }
        if (p.abiertas && otra >= 0 && k > 5 && borde + _lejos[k - 6] >= hasta) {
          // Las columnas que sobran cuelgan del borde, como una falda, y tapan el escalón con el suelo vecino.
          f[0] = l * (hasta + .25);
          f[1] -= 1.6;
        }
        f[2] = 1;
        final piedra = ((alto.abs() - 4) / 6).clamp(0.0, 1.0);
        f[3] = max(piedra * (e < 12 ? 1.0 : .55), k > 6 ? (ruido(x * .05, z * .05 + 40) - .62) * 3 : 0.0).clamp(0.0, 1.0);
        if (k == 5) f[3] *= .4;
        if (mar > 0) {
          // La arena baja hasta el mar, que está casi dos metros por debajo del camino.
          f[1] += (base - min(1.9, e * .11) + (k == 6 ? (ruido(x * .2, z * .2) - .5) * .5 : 0) - f[1]) * mar;
          f[3] *= 1 - mar;
          if (k >= 8 && mar > .5) f[5] = 1;
        }
      }
      if (agua != null) {
        f[1] = agua;
        f[2] = 0;
        f[3] = 0;
        f[5] = 1;
      }
    }
    return o;
  }

  P3 _punto(int i, List<double> f) => (p.x[i] + cos(p.rumbo[i]) * f[0], f[1], p.z[i] + sin(p.rumbo[i]) * f[0]);

  static int _camino(int sup, Bioma b) => sup == Superficie.lodo.index ? 4 : b == Bioma.bosque && sup == Superficie.grava.index ? 6 : sup == Superficie.asfalto.index ? 7 : (b == Bioma.desierto || b == Bioma.playa ? 2 : (b == Bioma.montana ? 6 : (b == Bioma.nieve ? 10 : 0)));
  static int _terreno(Bioma b) => switch (b) { Bioma.desierto || Bioma.playa || Bioma.sabana => 2, Bioma.montana => 3, Bioma.nieve => 9, _ => 1 };

  /// Lo que se le suma al tono de una mata o de una cosa para que lleve nieve encima (ver MotorRally.kt).
  static const nevado = 5.0;

  /// Y esto, para que tenga las hojas de otoño.
  static const dorado = 10.0;

  /// Una fila de la ciudad: la calle, el bordillo, la acera hasta la pared, y lo que queda detrás: por dentro de las casas, o el
  /// río, el parque o la ladera. [verde]: el trozo trae pasto, y las aceras llevan el piso de la calle.
  List<List<double>> _filaCiudad(int i, bool verde) {
    final c = p.ciudad!, s = i * paso, cr = cos(p.rumbo[i]), sr = sin(p.rumbo[i]), suya = i >= p.n;
    final o = List.generate(columnasTrozo, (_) => List.filled(6, 0.0));
    for (var j = 0; j < columnasTrozo; j++) {
      final k = (j - (_lados - 1)).abs(), l = j < _lados - 1 ? -1.0 : 1.0, f = o[j];
      final borde = (l > 0 ? p.bordeD : p.bordeI)[i], w = (l > 0 ? p.calleD : p.calleI)[i], boca = borde - w < .1;
      double suelo(double d) => c.suelo(p.x[i] + cr * d, p.z[i] + sr * d) - (suya && c.enElCamino(p.x[i] + cr * d, p.z[i] + sr * d) ? .04 : 0);
      if (k < 4) {
        final d = l * w * const [0.0, .36, .70, 1.0][k];
        f[0] = d;
        f[1] = suelo(d);
        if (!suya) {
          for (final (q) in p.zonas) {
            final a = (s - (q.s0 + q.s1) / 2) / ((q.s1 - q.s0) / 2), b = (d - (q.d0 + q.d1) / 2) / ((q.d1 - q.d0) / 2);
            final v = (1.45 - (a * a + b * b)).clamp(0.0, 1.0), m = q.sup == Superficie.charco ? 5 : 4;
            if (v > 0) f[m] = max(f[m], v);
          }
        } else if (p.sup[i] == Superficie.lodo.index || p.sup[i] == Superficie.charco.index) {
          f[p.sup[i] == Superficie.lodo.index ? 4 : 5] = k == 3 ? .5 : .95;
        }
        // Lloviendo corre agua por las orillas.
        if (k == 3 && !boca) f[5] = max(f[5], p.lluvia[i] * .46);
        continue;
      }
      final que = suya ? Orilla.casas : (l > 0 ? c.ladoD : c.ladoI)[i];
      f[2] = verde && k < 6 ? 0 : 1;
      if (boca) {
        // Aquí se abre otra calle: el piso lo pone ella.
        f[0] = l * (borde + .02 + (k - 4) * .02);
        f[1] = suelo(l * borde) - .02 - (k - 4) * .25;
      } else if (k == 4) {
        f[0] = l * (w + .07);
        f[1] = suelo(l * w) + Ciudad.alto;
      } else if (que == Orilla.casas) {
        f[0] = l * (borde + (k == 5 ? .02 : 1.7 + (k - 6) * .05));
        f[1] = suelo(l * borde) + Ciudad.alto - (k > 6 ? 1.5 : 0);
      } else {
        final y = suelo(l * borde) + Ciudad.alto, hasta = c.fondo(i, l), rio = que == Orilla.rio, ancho = hasta > 61;
        final e = min(hasta, rio ? [.30, .50, .55, ancho ? hasta * .5 : hasta * .6, ancho && hasta < 63 ? 60.5 : hasta, ancho && hasta < 63 ? 60.7 : hasta + .1][k - 5] : const [.30, .70, 8.0, 20.0, 40.0, 62.0][k - 5]);
        f[0] = l * (borde + e);
        f[1] = c.detras(que, e, y);
        if (rio) {
          // El muro del muelle, el agua, y el muro del otro lado.
          final alla = k == 10 && ancho && hasta < 63;
          if (alla) f[1] = y;
          f[3] = k < 7 || alla ? 1 : 0;
          f[5] = k < 7 || alla ? 0 : 1;
        } else if (e > 6) {
          final x = p.x[i] + cr * f[0], z = p.z[i] + sr * f[0];
          f[1] += (ruido(x * .06, z * .06) - .5) * (que == Orilla.parque ? .8 : 2.2);
        }
      }
    }
    return o;
  }

  /// Lo que mide hacia atrás una casa de la ciudad (mallas.dart).
  static const fondoCasa = 4.6;

  P3 _paradaCiudad(double x, double z) {
    const e = 1.5;
    final c = p.ciudad!;
    return Taller.unidad((c.suelo(x - e, z) - c.suelo(x + e, z), 2 * e, c.suelo(x, z - e) - c.suelo(x, z + e)));
  }

  /// De dos en dos, cada casa: las de los bulevares, y las del barrio viejo.
  static const _altas = [Cosa.fachadaA, Cosa.fachadaB, Cosa.fachadaC, Cosa.fachadaD], _viejas = [Cosa.fachadaE, Cosa.fachadaF, Cosa.fachadaG, Cosa.fachadaH];

  /// Un trozo de la ciudad: las casas pegadas a lo largo de cada pared, lo que hay en la calle, y lo que se ve detrás de las barandas.
  Trozo _armarCiudad(int t, int lugar) {
    final c = p.ciudad!, suya = t < p.trozos ? -1 : (t - p.trozos) ~/ p.trozosCalle;
    final ini = suya < 0 ? 0 : p.inicioCalle(suya), fin = suya < 0 ? p.n - 1 : ini + p.muestrasCalle - 1;
    final i0 = suya < 0 ? t * pasosTrozo : ini + (t - p.trozos) % p.trozosCalle * pasosTrozo, ultimo = min(fin, i0 + pasosTrozo);
    bool pasto(int i) => suya < 0 && [c.ladoI[i], c.ladoD[i]].any((q) => q == Orilla.parque || q == Orilla.mirador);
    final verde = suya < 0 && [for (var i = i0; i <= ultimo; i++) i].any(pasto);
    final filas = [for (var i = -1; i <= filasTrozo; i++) _filaCiudad((i0 + i).clamp(ini, fin), verde)];
    final pts = [for (final (k, f) in filas.indexed) [for (final c in f) _punto((i0 + k - 1).clamp(ini, fin), c)]];
    final cosas = [for (final _ in Cosa.values) <double>[]], matas = <double>[], hierba = <double>[];
    var van = 0;
    void pon(Cosa c, double x, double y, double z, double giro, double sx, double sz, double cabeceo, double tono) {
      if (van++ < maxCosas) cosas[c.index].addAll([x, y, z, giro, sx, sz, cabeceo, tono]);
    }

    final azar = Random(p.etapa.semilla * 7919 + t);
    bool aqui(int i) => suya < 0 && i >= i0 && i < i0 + pasosTrozo;
    // Primero lo que dice por dónde es (y nunca se queda por fuera): flechas en lo que queda al frente de cada curva cerrada.
    for (final (k, q) in c.plano.indexed) {
      if (suya >= 0 || q.giro.abs() < 35) continue;
      final a0 = c.rectas[k].$2, curva = (k + 1 < c.rectas.length ? c.rectas[k + 1].$1 : p.n - 1) - a0, g = q.giro.sign.toDouble();
      for (final parte in q.giro.abs() < 55 ? const [0.0] : const [0.0, .34]) {
        final a = a0 + (curva * parte).round();
        if (!aqui(a)) continue;
        final sr = sin(p.rumbo[a]), cr = cos(p.rumbo[a]);
        for (final d in [0.0, g * q.medio * .5, -g * q.medio * .5]) {
          final x = p.x[a] + cr * d, z = p.z[a] + sr * d;
          final (h, m) = c.pared(x, z, sr, -cr, 44);
          if (m == null || h > q.radio + q.medio * 2 + 12) continue;
          final lejos = m.que == Orilla.casas ? .5 + .9 * (1 - (m.nx * -sr + m.nz * cr).abs()) : -.35, fx = x + sr * (h - lejos), fz = z - cr * (h - lejos);
          pon(Cosa.flecha, fx, c.suelo(fx, fz) + .05, fz, p.rumbo[a], g * 1.5, 1.2, 0, 1);
          break;
        }
      }
    }
    // Las calles que no son: una señal en cada acera, antes de llegar. De los callejones no se dice nada.
    for (final q in suya < 0 ? p.cruces : const <Cruce>[]) {
      if (q.atajo) continue;
      for (final antes in const [22, 9]) {
        final i = q.i - antes;
        if (!aqui(i)) continue;
        for (final l in const [-1.0, 1.0]) {
          final d = l * ((l > 0 ? p.bordeD : p.bordeI)[i] - .35), x = p.x[i] + cos(p.rumbo[i]) * d, z = p.z[i] + sin(p.rumbo[i]) * d;
          pon(q.recta ? Cosa.senalDerecho : Cosa.senalGira, x, c.suelo(x, z), z, p.rumbo[i] - l * .10, q.recta ? 1 : -q.lado.toDouble(), 1, 0, 1);
        }
      }
    }
    if (suya >= 0 && !p.cruces[suya].atajo) {
      // Lo que tapa el final.
      final l = c.laterales[suya], e = l.x.length - 1;
      if (l.ultima >= i0 - ini && l.ultima < i0 - ini + pasosTrozo || l.ultima ~/ pasosTrozo * pasosTrozo == i0 - ini) {
        final sr = sin(l.rumbo[e]), cr = cos(l.rumbo[e]);
        void cruza(Cosa que, double lejos, double d, double vuelta, double sx, double sz) {
          final x = l.x[e] + sr * lejos + cr * d, z = l.z[e] - cr * lejos + sr * d;
          pon(que, x, c.suelo(x, z), z, l.rumbo[e] + vuelta, sx, sz, 0, 1);
        }

        for (final d in const [-2.7, 0.0, 2.7]) {
          cruza(Cosa.desvio, -3.2, d, 0, p.cruces[suya].lado.toDouble(), 1);
        }
        cruza(Cosa.pancarta, -2.8, 4.1, -pi / 2, 1, 1);
        cruza(Cosa.pancarta2, -2.8, 0, -pi / 2, 1, 1);
      }
    }
    for (final s in [Pista.salida + 4, p.meta]) {
      if (suya < 0 && s ~/ (pasosTrozo * paso) == t) {
        final (x, y, z) = p.lugar(s, 0);
        pon(Cosa.arco, x, y, z, p.en(p.rumbo, s), 1.12, 1, 0, 1);
      }
    }
    for (final (k, r) in c.rotondas.indexed) {
      if (aqui(r.i)) pon(const [Cosa.arcoTriunfo, Cosa.fuente, Cosa.obelisco][k % 3], r.x, c.suelo(r.x, r.z), r.z, p.rumbo[r.i], 1, 1, 0, 1);
    }

    /// Algo puesto a lo largo de la calle desde la muestra [i] hasta [j], a [d] del centro y mirando hacia ella ([afuera]: al revés).
    void alLargo(Cosa que, int i, int j, double Function(int) d, double l, double Function(int, double, double) y, double largo, double sx, double tono, {bool afuera = false}) {
      final (a, b) = (l < 0) != afuera ? (i, j) : (j, i);
      final ax = p.x[a] + cos(p.rumbo[a]) * d(a) * l, az = p.z[a] + sin(p.rumbo[a]) * d(a) * l, bx = p.x[b] + cos(p.rumbo[b]) * d(b) * l, bz = p.z[b] + sin(p.rumbo[b]) * d(b) * l, h = sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
      if (h < 1) return;
      final ya = y(a, ax, az);
      pon(que, ax, ya, az, atan2(bx - ax, -(bz - az)), sx, h / largo, (y(b, bx, bz) - ya) / h, tono);
    }

    if (suya < 0) {
      for (final (k, q) in c.plano.indexed) {
        final (a, b) = c.rectas[k];
        final m = (a + b) ~/ 2;
        if (q.puerta && aqui(m)) pon(Cosa.puerta, p.x[m], p.y[m], p.z[m], p.rumbo[m], q.medio / 5.4, 1, 0, 1);
        // La iglesia, al fondo de la plaza.
        if ((q.medioD ?? 0) > 15 && aqui(m)) {
          final d = p.bordeD[m] - .25, x = p.x[m] + cos(p.rumbo[m]) * d, z = p.z[m] + sin(p.rumbo[m]) * d;
          pon(Cosa.iglesia, x, c.suelo(x, z) - .1, z, p.rumbo[m] + pi, 1, 1, 0, 1);
        }
      }
      // El agua, hasta donde se ve: cada dos trozos alcanza.
      final rio = [for (var i = i0; i < ultimo; i += 4) if (c.ladoI[i] == Orilla.rio || c.ladoD[i] == Orilla.rio) i];
      if (rio.isNotEmpty && (t.isEven || rio.length < 6)) {
        final i = rio[rio.length ~/ 2], l = c.ladoI[i] == Orilla.rio ? -1.0 : 1.0, d = c.ladoI[i] == c.ladoD[i] ? 0.0 : l * 72;
        pon(Cosa.lamina, p.x[i] + cos(p.rumbo[i]) * d, c.nivelRio + .05, p.z[i] + sin(p.rumbo[i]) * d, p.rumbo[i], c.ladoI[i] == c.ladoD[i] ? 2.4 : 1, 1, 0, 1);
      }
      // Los ojos de los puentes, por fuera de las barandas.
      for (var i = i0; i < ultimo; i += 4) {
        final q = c.plano[c.cuadraDe[i + 1]];
        final (a, b) = c.rectas[c.cuadraDe[i + 1]];
        if (q.izq == Orilla.casas || q.der == Orilla.casas || i < a || i + 4 > b) continue;
        for (final l in const [-1.0, 1.0]) {
          alLargo(Cosa.tajamar, i, i + 4, (k) => (l < 0 ? p.bordeI : p.bordeD)[k] + .62, l, (k, x, z) => p.y[k], 8, 1, 1, afuera: true);
        }
      }
    }
    // Las paredes: casas de varias puertas, cada una con su frente, o la baranda de piedra.
    final cuadra = suya < 0 ? null : c.plano[c.cuadraDe[p.cruces[suya].i]];
    for (final (k, m) in c.muros.indexed) {
      if (m.trozo != t || !m.casa) continue;
      final n = max(1, (m.largo / 4).round()), a = Random(k * 131 + 7), corta = m.largo < 7;
      (double, double) en(double f) => (m.ax + (m.bx - m.ax) * f, m.az + (m.bz - m.az) * f);
      final giro = atan2(m.bx - m.ax, -(m.bz - m.az));
      if (m.que != Orilla.casas) {
        for (var q = 0; q < n; q++) {
          final (ax, az) = en(q / n);
          final (bx, bz) = en((q + 1) / n);
          final y = c.suelo(ax, az);
          pon(Cosa.baranda, ax, y + Ciudad.alto, az, giro, 1, m.largo / n / 4, (c.suelo(bx, bz) - y) / (m.largo / n), 1);
        }
        continue;
      }
      // En las curvas las paredes son pedacitos: los que quedan cerca son de la misma casa.
      final z = corta ? Random((m.ax / 19).floor() * 7919 + (m.az / 19).floor() * 104729 & 0xfffffff) : a;
      final vieja = cuadra != null || c.plano[c.cuadraDe[min(p.n - 1, i0 + pasosTrozo ~/ 2)]].medio < 5.5, tipos = vieja ? _viejas : _altas;
      for (var q = 0; q < n;) {
        final van = corta ? n : min(n - q, 2 + z.nextInt(3)), cual = z.nextInt(tipos.length ~/ 2) * 2, sx = vieja ? .88 + z.nextDouble() * .22 : .95 + z.nextDouble() * .10, tono = .90 + z.nextDouble() * .16;
        final (mx, mz) = en((q + van / 2) / n);
        final y = c.suelo(mx, mz);
        for (var w = 0; w < van; w++) {
          final (ax, az) = en((q + w) / n);
          // El fondo va en el tono, por miles: décimas de lo que mide la casa entera.
          final hondo = (c.hondo(m, (q + w) / n, (q + w + 1) / n, Mundo.fondoCasa * sx) / (Mundo.fondoCasa * sx) * 10).floor().clamp(1, 10);
          pon(tipos[cual + ((w + (van > 2 ? 1 : 0)) % 2)], ax, y, az, giro, sx, m.largo / n / 4, 0, tono + (hondo < 10 ? hondo * 1000 : 0));
        }
        q += van;
      }
    }
    if (suya < 0) {
      // Lo que se ve detrás de las barandas.
      for (final l in const [-1.0, 1.0]) {
        final lados = l < 0 ? c.ladoI : c.ladoD, bordes = l < 0 ? p.bordeI : p.bordeD;
        double terreno(int i, double e) => c.detras(lados[i], e, c.suelo(p.x[i] + cos(p.rumbo[i]) * bordes[i] * l, p.z[i] + sin(p.rumbo[i]) * bordes[i] * l) + Ciudad.alto);
        for (var i = i0; i < ultimo; i += 2) {
          final j = min(p.n - 1, i + 2), que = lados[i];
          if (que == Orilla.casas || lados[j] != que || c.fondo(i, l) < 61 || c.fondo(i, l) > 63 || c.fondo(j, l) < 61) continue;
          for (final e in que == Orilla.rio ? const [61.2] : que == Orilla.parque ? const [56.0] : const [30.0, 54.0]) {
            // Las de la ladera, una sí y una no: se ven los techos y, entre ellos, los árboles.
            if (que == Orilla.mirador && (i ~/ 6 + e ~/ 20) % 3 == 0) continue;
            final d = bordes[i] + e;
            if (c.lejos(p.x[i] + cos(p.rumbo[i]) * d * l, p.z[i] + sin(p.rumbo[i]) * d * l) < 9 || c.lejos(p.x[j] + cos(p.rumbo[j]) * d * l, p.z[j] + sin(p.rumbo[j]) * d * l) < 9) continue;
            final z = Random((i ~/ 8) * 31 + e.toInt()), tipos = que == Orilla.mirador ? _viejas : _altas, y = (que == Orilla.rio ? terreno(i ~/ 8 * 8, 0) : terreno(i ~/ 8 * 8, e)) - .4;
            alLargo(tipos[z.nextInt(2) * 2 + i ~/ 2 % 2], i, j, (k) => bordes[k] + e, l, (_, _, _) => y, 4, .9 + z.nextDouble() * .2, .86 + z.nextDouble() * .18);
          }
        }
        void planta(double e, int cual, double an, double al, List<double> donde) {
          final i = i0 + azar.nextInt(pasosTrozo), que = lados[i], tono = .8 + azar.nextDouble() * .4 + (cual == 2 && azar.nextInt(4) == 0 ? dorado : 0), voltea = azar.nextBool() ? 1.0 : -1.0;
          if (que != Orilla.parque && que != Orilla.mirador || e > c.fondo(i, l) - 2) return;
          final d = (bordes[i] + e) * l, x = p.x[i] + cos(p.rumbo[i]) * d, z = p.z[i] + sin(p.rumbo[i]) * d;
          if (c.lejos(x, z) < (al > 4 ? 2.5 : .3)) return;
          donde.addAll([x, terreno(i, e) - al * .04 - (que == Orilla.mirador ? .8 : 0), z, an, al, cual.toDouble(), tono, voltea]);
        }

        for (var k = 0; k < 17; k++) {
          final g = .8 + azar.nextDouble() * .5, r = azar.nextDouble();
          planta(3.5 + azar.nextDouble() * (k < 6 ? 12 : 46), r < .72 ? 2 : r < .86 ? 1 : 3, (r < .72 ? 8.5 : r < .86 ? 4.5 : 3.4) * g, (r < .72 ? 9.5 : r < .86 ? 10 : 2.8) * g, matas);
        }
        for (var k = 0; k < 14; k++) {
          planta(.8 + azar.nextDouble() * 5, k % 4 == 0 ? 3 : 4, k % 4 == 0 ? 1.8 : 1.1, k % 4 == 0 ? 1.3 : .8, hierba);
        }
      }
      // Los árboles de las aceras. Van de primeras: son sólidos y se tienen que ver en todos los modos.
      final acera = <double>[
        for (final (k, a) in c.arboles.indexed)
          if (a.i >= i0 && a.i < ultimo) ...[a.x, c.suelo(a.x, a.z) + Ciudad.alto - .1, a.z, 5.4 + k * 7 % 5 * .22, 7.4 + k * 3 % 4 * .3, 2, .86 + k * 13 % 7 * .04 + (k % 5 == 0 ? dorado : 0), k.isEven ? 1 : -1],
      ];
      matas.insertAll(0, acera);
    }
    // En los modos livianos solo se dibuja la primera mitad de la lista: los árboles caben completos, y la hierba va detrás.
    if (!limpio) {
      final arboles = matas.length;
      matas.addAll(hierba);
      while (matas.length < arboles * 2) {
        matas.addAll([p.x[i0], -999, p.z[i0], .01, .01, 4, 1, 1]);
      }
    }
    if (matas.length > maxMatas * 8) matas.length = maxMatas * 8;
    // La luz: faroles en las paredes del barrio viejo, y de pie en lo demás.
    for (var i = i0 + 3; i < ultimo; i += 7) {
      if (suya >= 0 && i - ini > p.cruces[suya].ultima - 2 || suya < 0 && c.rotonda(i * paso, 6) != null) continue;
      final l = i ~/ 7 % 2 == 0 ? 1.0 : -1.0, b = (l > 0 ? p.bordeD : p.bordeI)[i], cr = cos(p.rumbo[i]) * l, sr = sin(p.rumbo[i]) * l;
      if (b - (l > 0 ? p.calleD : p.calleI)[i] < .1 || b > 12) continue;
      final abierta = suya < 0 && (l > 0 ? c.ladoD : c.ladoI)[i] != Orilla.casas;
      if (b < 5.3 && !abierta) {
        pon(Cosa.farola, p.x[i] + cr * b, p.y[i], p.z[i] + sr * b, p.rumbo[i] + (l > 0 ? pi : 0), 1, 1, 0, 1);
      } else if (!limpio || abierta) {
        final d = abierta ? b + .45 : b - .3, x = p.x[i] + cr * d, z = p.z[i] + sr * d;
        pon(Cosa.farolPie, x, c.suelo(x, z) + Ciudad.alto - .05, z, p.rumbo[i] + (l > 0 ? pi : 0), 1, 1, 0, 1);
      }
    }
    int piso(int i) => p.adoquin[i] > 0 ? 11 : 7;
    int orilla(int i) => verde && (pasto(i) || pasto(min(ultimo, i + 1)) || pasto(max(i0, i - 1))) ? 1 : 12;
    return Trozo(_escribir(t, lugar, i0, fin, filas, pts, matas, cosas, [piso(min(fin, i0 + 1)), verde ? orilla(i0) : 12, piso(ultimo), verde ? orilla(ultimo) : 12], (i) => p.adoquin[i] > 0 || suya >= 0 ? 1 : 0, 0, normal: _paradaCiudad), const []);
  }

  Trozo armar(int t, int lugar) {
    if (p.ciudad != null) return _armarCiudad(t, lugar);
    // Los trozos que siguen a los del camino son los de las otras calles.
    final suya = t < p.trozos ? -1 : (t - p.trozos) ~/ p.trozosCalle;
    final ini = suya < 0 ? 0 : p.inicioCalle(suya), fin = suya < 0 ? p.n - 1 : ini + p.muestrasCalle - 1;
    final i0 = suya < 0 ? t * pasosTrozo : ini + (t - p.trozos) % p.trozosCalle * pasosTrozo;
    _buscaCerca(i0 + pasosTrozo ~/ 2);
    final aqui = [
      for (final (k, c) in p.cruces.indexed)
        if (k == suya || suya < 0 && i0 < c.i + (c.abierto ? 130 : 90) && i0 + pasosTrozo > c.i - 30) k,
    ];
    // Que nada quede plantado en la otra calle, ni lo de la otra calle en el camino.
    bool pisa(double x, double z, [double margen = 1]) {
      for (final k in aqui) {
        if (k == suya) {
          final (s, d) = p.ubicar(x, z, (p.cruces[k].i + min(i0 - ini + pasosTrozo ~/ 2, 24)) * paso);
          if (d.abs() < p.en(p.ancho, s) + margen + 1) return true;
        } else {
          final (s, d) = p.enCalle(k, x, z);
          if (s > -4 && s < p.muestrasCalle * paso && d.abs() < Cruce.medio + margen) return true;
        }
      }
      return false;
    }

    final filas = [for (var i = -1; i <= filasTrozo; i++) _fila((i0 + i).clamp(ini, fin))];
    final pts = [for (final (k, f) in filas.indexed) [for (final c in f) _punto((i0 + k - 1).clamp(ini, fin), c)]];
    final azar = Random(p.etapa.semilla * 7919 + t);
    final b0 = Bioma.values[p.bioma[i0]], ultimo = min(fin, i0 + pasosTrozo), b1 = Bioma.values[p.bioma[ultimo]];

    final matas = <double>[], cosas = [for (final _ in Cosa.values) <double>[]];
    double? suelo(int fila, double d) {
      final f = filas[fila + 1];
      for (var j = 0; j < columnasTrozo - 1; j++) {
        if (d < f[j][0] || d > f[j + 1][0]) continue;
        if (f[j][5] > .2 || f[j + 1][5] > .2) return null;
        final q = (d - f[j][0]) / max(.001, f[j + 1][0] - f[j][0]);
        return f[j][1] + (f[j + 1][1] - f[j][1]) * q;
      }
      return null;
    }

    void mata(int fila, double d, int cual, double an, double al, {double hunde = .1}) {
      final y = suelo(fila, d), i = min(fin, i0 + fila);
      if (y == null || matas.length >= maxMatas * 8) return;
      final s = azar.nextDouble() * paso;
      if (aqui.isNotEmpty && pisa(p.x[i] + cos(p.rumbo[i]) * d, p.z[i] + sin(p.rumbo[i]) * d, al > 3 ? 1.6 : .8)) return;
      matas.addAll([p.x[i] + cos(p.rumbo[i]) * d + sin(p.rumbo[i]) * s, y - al * hunde * .5, p.z[i] + sin(p.rumbo[i]) * d - cos(p.rumbo[i]) * s, an, al, cual.toDouble(), (p.bioma[i] == Bioma.nieve.index ? nevado : 0) + .78 + azar.nextDouble() * .44 + (p.etapa.amanece && (cual == 2 || cual == 3) && (s * 7).floor().isEven ? dorado : 0), azar.nextBool() ? 1 : -1]);
    }

    int cualquiera() => azar.nextInt(pasosTrozo);
    double lado() => azar.nextBool() ? 1 : -1;
    double orilla(int fila, double l) => l > 0 ? p.bordeD[min(fin, i0 + fila)] : p.bordeI[min(fin, i0 + fila)];
    double altura(int fila, double l) => l > 0 ? p.altoD[min(fin, i0 + fila)] : p.altoI[min(fin, i0 + fila)];
    // Las copas de los árboles sólidos van de primeras: en los modos livianos solo se dibujan las primeras de la lista.
    final solidos = [if (suya < 0 && p.etapa.arboles) for (final o in p.obstaculos(t)) if (o.tipo == TipoObstaculo.arbol) o];
    void copa(double x, double y, double z, double escala, double tono) {
      final abedul = escala >= 1.4, e = abedul ? escala - 1 : escala;
      abedul ? matas.addAll([x, y + 2.9 * e, z, 6.0 * e, 7.6 * e, 2, tono + .12, 1]) : matas.addAll([x, y + 4.4 * e, z, 5.2 * e, 9.4 * e, 1, tono, 1]);
    }

    for (final o in solidos) {
      copa(o.x, o.y, o.z, o.escala, .80 + (o.id * 37 % 23) / 23 * .35);
    }
    for (var k = 0; k < 64; k++) {
      final f = cualquiera(), l = lado(), b = Bioma.values[p.bioma[min(fin, i0 + f)]], u = azar.nextDouble(), alto = altura(f, l);
      // Uno de cada tres, pegado al camino: el bosque se cierra sobre la pista. Entre viñedos, solo a lo lejos.
      final vina = p.vinas[min(fin, i0 + f)] > 0;
      final d = l * (orilla(f, l) + (vina ? 17 : alto.abs() > 7 ? 8 : 1.3) + (k % 3 == 0 && !vina ? u * 6 : u * u * 58)), r = azar.nextDouble(), e = .75 + azar.nextDouble() * .6;
      switch (b) {
        case Bioma.bosque:
          r < .72 ? mata(f, d, r < .38 ? 0 : 1, 7.0 * e, 14.0 * e) : (r < .86 ? mata(f, d, 2, 7.5 * e, 8.5 * e) : mata(f, d, 3, 3 * e, 2.6 * e));
        case Bioma.rio:
          if (r < .8) r < .42 ? mata(f, d, 2, 8 * e, 9 * e) : (r < .6 ? mata(f, d, 0, 6 * e, 11 * e) : mata(f, d, 3, 3.2 * e, 2.8 * e));
        case Bioma.nieve:
          if (r < .74) r < .62 ? mata(f, d, r < .34 ? 0 : 1, 6.4 * e, 12.5 * e) : mata(f, d, 7, 4.5 * e, 5 * e);
        case Bioma.sabana || Bioma.ciudad:
          if (r < .5) r < .22 ? mata(f, d, 2, 10 * e, 7 * e) : (r < .30 ? mata(f, d, 7, 5 * e, 5.5 * e) : mata(f, d, 6, 2.2 * e, 1.9 * e));
        case Bioma.playa:
          if (l < 0) r < .3 ? mata(f, d, 3, 3 * e, 2.6 * e) : (r < .5 ? mata(f, d, 2, 7 * e, 7.5 * e) : (r < .7 ? mata(f, d, 6, 1.9 * e, 1.7 * e) : null));
        case Bioma.montana:
          if (r < .5) r < .32 ? mata(f, d, 1, 4.6 * e, 9.5 * e) : (r < .4 ? mata(f, d, 7, 4.5 * e, 5 * e) : mata(f, d, 6, 2 * e, 1.8 * e));
        case Bioma.desierto:
          if (r < .42) r < .13 ? mata(f, d, 5, 2.7 * e, 4.0 * e) : (r < .17 ? mata(f, d, 7, 4 * e, 4.5 * e) : mata(f, d, 6, 1.9 * e, 1.7 * e));
      }
    }
    final arboles = matas.length;
    // Hierba en las orillas: pasa muy cerca, y es lo que más hace sentir la velocidad.
    for (var k = 0; k < 64; k++) {
      final f = cualquiera(), l = lado(), i = min(fin, i0 + f), b = Bioma.values[p.bioma[i]], e = .7 + azar.nextDouble() * .7;
      if (p.tunel[i] > 0) continue;
      final d = l * (p.ancho[i] + .7 + azar.nextDouble() * (orilla(f, l) - p.ancho[i] + 1.2));
      if (b == Bioma.desierto || b == Bioma.montana || b == Bioma.nieve || b == Bioma.playa) {
        if (k % 4 == 0) mata(f, d, 6, .9 * e, .8 * e);
      } else {
        mata(f, d, k % 9 == 0 ? 3 : 4, .95 * e, .62 * e);
      }
    }

    if (limpio) {
      // Los árboles que ya dibujaba el modo light (la primera mitad de la lista), sin la hierba que venía detrás.
      matas.length = min(arboles, (matas.length ~/ 8 + 1) ~/ 2 * 8);
    }

    void pon(Cosa c, double x, double y, double z, double giro, double sx, double sy, double cabeceo, double tono) {
      if (limpio && c == Cosa.publico) return;
      if (aqui.isNotEmpty && c != Cosa.desvio && c != Cosa.mojon && pisa(x, z, c == Cosa.casa || c == Cosa.molino ? 7 : c == Cosa.roca ? 1 + sx : .9)) return;
      if (cosas.fold(0, (a, l) => a + l.length) < maxCosas * 8) cosas[c.index].addAll([x, y, z, giro, sx, sy, cabeceo, tono]);
    }

    // --- Lo del rally: portones, piedras de la orilla, telas y gente. Va primero, para que siempre haya lugar. ---
    void tronco(double x, double y, double z, double giro, double escala, double tono) => pon(escala >= 1.4 ? Cosa.abedul : Cosa.pino, x, y - .05, z, giro, escala >= 1.4 ? escala - 1 : escala, escala >= 1.4 ? escala - 1 : escala, 0, tono);
    for (final o in solidos) {
      tronco(o.x, o.y, o.z, o.giro, o.escala, .85 + (o.id * 53 % 19) / 19 * .3);
    }
    for (final o in suya < 0 ? p.obstaculos(t) : const <Obstaculo>[]) {
      if (o.tipo == TipoObstaculo.mojon) pon(Cosa.mojon, o.x, o.y - .04, o.z, o.giro, 1, 1, 0, 1);
      // Cada lado del portón tiene dos postes: se dibuja con el de adentro.
      if (o.tipo == TipoObstaculo.poste && o.radio < .4) pon(Cosa.porton, o.x, o.y - .05, o.z, o.giro, o.d.sign, 1, 0, 1);
    }
    if (suya >= 0) {
      // Lo que cierra la calle: tres vallas con la flecha hacia donde sí es, y las telas detrás.
      final q = p.cruces[suya], l = q.lado.toDouble();
      void cruza(Cosa c, int j, double d, double vuelta, double sx, double largo) {
        final a = ini + j;
        if (a < i0 || a >= i0 + pasosTrozo) return;
        final x = p.x[a] + cos(p.rumbo[a]) * d, z = p.z[a] + sin(p.rumbo[a]) * d;
        cosas[c.index].addAll([x, p.alturaCalle(suya, j, d), z, p.rumbo[a] + vuelta, sx, largo, 0, 1]);
      }

      for (final d in const [-2.5, 0.0, 2.5]) {
        cruza(Cosa.desvio, q.fin, d, 0, l, 1);
      }
      for (final (k, d) in const [-4.1, 0.0].indexed) {
        // La tela va a lo largo de -z y mira a +x: girada, mira a quien llega.
        cruza(k.isEven ? Cosa.pancarta : Cosa.pancarta2, q.fin + 1, -d, -pi / 2, 1, 1);
      }
    }
    // Los avisos de los cruces: dos señales a cada lado, bastante antes y ya llegando. Por fuera de donde llega el auto.
    for (final q in suya < 0 ? p.cruces : const <Cruce>[]) {
      if (!q.avisa) continue;
      for (final antes in const [44, 20]) {
        final i = q.i - antes;
        if (i < i0 || i >= i0 + pasosTrozo) continue;
        for (final l in const [-1.0, 1.0]) {
          final d = l * ((l > 0 ? p.bordeD : p.bordeI)[i] + 1.05);
          pon(q.recta ? Cosa.senalDerecho : Cosa.senalGira, p.x[i] + cos(p.rumbo[i]) * d, _altura(i, d), p.z[i] + sin(p.rumbo[i]) * d, p.rumbo[i] - l * .10, q.recta ? 1 : -q.lado.toDouble(), 1, 0, 1);
        }
      }
    }
    // Algo de [largo] metros puesto a lo largo de la orilla, mirando al camino.
    void alLado(Cosa c, int f, double l, double lejos, double largo, {double tono = 1}) {
      final i = min(fin, i0 + f), j = min(fin, i + (largo / paso).round());
      if (j <= i || p.techo[i] > 0 || p.techo[j] > 0 || p.rio[i] > 0 || p.rio[j] > 0) return;
      final (ka, kb) = l < 0 ? (i, j) : (j, i);
      (double, double, double)? en(int k) {
        final d = l * ((l > 0 ? p.bordeD : p.bordeI)[k] + lejos);
        final y = lejos < .5 ? _altura(k, d) : (k <= i0 + pasosTrozo ? suelo(k - i0, d) : null);
        return y == null ? null : (p.x[k] + cos(p.rumbo[k]) * d, y, p.z[k] + sin(p.rumbo[k]) * d);
      }

      final a = en(ka), b = en(kb);
      if (a == null || b == null || aqui.isNotEmpty && (pisa(b.$1, b.$3) || pisa((a.$1 + b.$1) / 2, (a.$3 + b.$3) / 2))) return;
      final dx = b.$1 - a.$1, dz = b.$3 - a.$3, h = sqrt(dx * dx + dz * dz);
      if (h < 1) return;
      pon(c, a.$1, a.$2, a.$3, atan2(dx, -dz), 1, h / largo, (b.$2 - a.$2) / h, tono + (p.bioma[i] == Bioma.nieve.index && c == Cosa.lenos ? nevado : 0));
    }

    for (final l in const [-1.0, 1.0]) {
      final altos = l > 0 ? p.altoD : p.altoI;
      for (var f = 0; f < pasosTrozo - 3; f += 4) {
        final i = min(fin, i0 + f);
        if (altos[i].abs() > 5 || (l > 0 && p.playa[i] > .3)) continue;
        // La gente, del lado de afuera de la curva y en los saltos.
        final afuera = p.curva[i].abs() < .004 || p.curva[i] * l < 0;
        if (p.publico[i] > 0 && afuera && azar.nextDouble() < .62) {
          alLado(Cosa.publico, f, l, 1.1, 5.6);
        } else if (p.etapa.lenos && f % 8 == 0 && azar.nextDouble() < .11) {
          alLado(Cosa.lenos, f, l, 2.6, 3.4, tono: .85 + azar.nextDouble() * .3);
        }
        if (p.vinas[i] > 0) {
          for (var q = 0; q < 4; q++) {
            if (_hasta(i, l).$1 > (l > 0 ? p.bordeD : p.bordeI)[i] + 5 + q * 2.6) alLado(Cosa.vina, f, l, 2.6 + q * 2.6, 8, tono: .8 + azar.nextDouble() * .35);
          }
        }
      }
      // Las telas, amarradas por dentro de las vallas de las curvas y de donde hay gente.
      for (var f = 0; f < pasosTrozo - 1; f += 2) {
        final i = min(fin, i0 + f);
        if (p.valla[i] & (l < 0 ? 1 : 2) == 0 || p.publico[i] == 0 && !(p.casas[i] > 0 && i % 5 < 2)) continue;
        if (azar.nextDouble() < .72) alLado(i % 4 < 2 ? Cosa.pancarta : Cosa.pancarta2, f, l, .0, 4);
      }
    }
    for (final l in const [-1.0, 1.0]) {
      for (var f = 0; f < pasosTrozo; f += 2) {
        final i = min(fin - 2, i0 + f), j = i + 2;
        if (p.valla[i] & (l < 0 ? 1 : 2) == 0) continue;
        final di = l * ((l > 0 ? p.bordeD : p.bordeI)[i] + .08), dj = l * ((l > 0 ? p.bordeD : p.bordeI)[j] + .08);
        final ax = p.x[i] + cos(p.rumbo[i]) * di, az = p.z[i] + sin(p.rumbo[i]) * di, bx = p.x[j] + cos(p.rumbo[j]) * dj, bz = p.z[j] + sin(p.rumbo[j]) * dj;
        final ay = _altura(i, di), by = _altura(j, dj), h = sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
        final alto = (l > 0 ? p.altoD : p.altoI)[i], metal = alto < -3 || p.rio[i] >= 2 || p.sup[i] == Superficie.asfalto.index || p.bioma[i] == Bioma.montana.index || p.bioma[i] == Bioma.nieve.index;
        // El perfil mira hacia el camino: a la derecha va volteado, desde la otra punta.
        final que = p.rio[i] == 3 || p.rio[j] == 3 ? Cosa.pretil : metal ? Cosa.riel : Cosa.cerca;
        l < 0 ? pon(que, ax, ay, az, atan2(bx - ax, -(bz - az)), 1, h / 4, (by - ay) / h, 1) : pon(que, bx, by, bz, atan2(ax - bx, -(az - bz)), 1, h / 4, (ay - by) / h, 1);
      }
      // Palmeras en la arena, y casas donde hay pueblo.
      for (var f = 2; f < pasosTrozo; f += 5) {
        final i = min(fin, i0 + f), b = Bioma.values[p.bioma[i]], mar = l > 0 && p.playa[i] > .6;
        if (p.techo[i] > 0 || p.rio[i] > 0 || altura(f, l).abs() > 4) continue;
        if (b == Bioma.playa && azar.nextDouble() < .55 || b == Bioma.desierto && p.casas[i] > 0 && azar.nextDouble() < .3) {
          final d = l * (orilla(f, l) + 1.5 + azar.nextDouble() * 5), y = suelo(f, d), e = .85 + azar.nextDouble() * .45;
          if (y != null) pon(Cosa.palmera, p.x[i] + cos(p.rumbo[i]) * d, y, p.z[i] + sin(p.rumbo[i]) * d, azar.nextDouble() * 6, e, e, 0, .8 + azar.nextDouble() * .4);
        }
        if (p.etapa.molinos && f == 12 && azar.nextDouble() < .28) {
          final d = l * (orilla(f, l) + 16 + azar.nextDouble() * 14), y = suelo(f, d);
          if (y != null && _hasta(i, l).$1 > d.abs() + 9) pon(Cosa.molino, p.x[i] + cos(p.rumbo[i]) * d, y - .5, p.z[i] + sin(p.rumbo[i]) * d, p.rumbo[i] - l * .7, 1, 1, 0, 1);
          continue;
        }
        if (p.casas[i] == 0 || mar || f % 2 != 0 || azar.nextDouble() > .75) continue;
        final d = l * (orilla(f, l) + 9 + azar.nextDouble() * 7), y = suelo(f, d);
        if (y != null && _hasta(i, l).$1 > d.abs() + 8) pon(Cosa.casa, p.x[i] + cos(p.rumbo[i]) * d, y - .5, p.z[i] + sin(p.rumbo[i]) * d, p.rumbo[i] - l * pi / 2, 1, 1, 0, .82 + azar.nextDouble() * .25);
      }
      // Rocas de adorno en lo alto de la orilla.
      for (var k = 0; k < 4; k++) {
        final f = cualquiera(), i = min(fin, i0 + f), b = Bioma.values[p.bioma[i]];
        if (p.techo[i] > 0 || azar.nextDouble() > (b == Bioma.montana || b == Bioma.nieve ? .36 : b == Bioma.desierto ? .28 : .12)) continue;
        final e = .5 + azar.nextDouble() * azar.nextDouble() * 3.4, d = l * (orilla(f, l) + e + .6 + azar.nextDouble() * 12), y = suelo(f, d);
        if (y != null) pon(Cosa.roca, p.x[i] + cos(p.rumbo[i]) * d, y - e * .2, p.z[i] + sin(p.rumbo[i]) * d, azar.nextDouble() * 6, e, e, 0, b == Bioma.desierto ? 1.35 : b == Bioma.nieve ? nevado + 1 : .95);
      }
    }
    // El túnel: pedazos de ocho metros, con lámpara uno sí y uno no, y su frente de piedra en cada punta.
    for (var f = 0; f < pasosTrozo; f++) {
      final i = min(fin - 4, i0 + f);
      if (i < 1 || p.tunel[i] == 0) continue;
      void punta(int i, double vuelta) => pon(Cosa.boca, p.x[i], p.y[i], p.z[i], p.rumbo[i] + vuelta, 1, 1, 0, Bioma.values[p.bioma[i]] == Bioma.desierto ? 1.3 : 1);
      if (p.tunel[i - 1] == 0) punta(i, 0);
      if (p.tunel[i + 1] == 0) punta(i, pi);
      if (f % 4 != 0 && p.tunel[i - 1] != 0) continue;
      // Empieza donde empieza el túnel, y acaba donde acaba.
      var j = i + 1;
      while (j - i0 < f ~/ 4 * 4 + 4 && p.tunel[j] != 0) {
        j++;
      }
      final bx = p.x[j] - p.x[i], bz = p.z[j] - p.z[i], h = sqrt(bx * bx + bz * bz);
      pon(Cosa.tunel, p.x[i], p.y[i], p.z[i], atan2(bx, -bz), 1, h / 8 * 1.03, (p.y[j] - p.y[i]) / h, f ~/ 4 % 2 == 0 ? 3 : 4);
    }
    for (var f = 0; f < pasosTrozo; f += 6) {
      // Flechas afuera de las curvas cerradas.
      final i = min(fin, i0 + f), c = p.curva[i];
      if (c.abs() < .0135 || p.techo[i] > 0 || (suya < 0 ? p.cruces.any((q) => q.borra(i - q.i) > 0) : p.cruces[suya].avisa)) continue;
      final l = c > 0 ? -1.0 : 1.0, d = l * ((l > 0 ? p.bordeD : p.bordeI)[i] + .7);
      final (x, z) = (p.x[i] + cos(p.rumbo[i]) * d, p.z[i] + sin(p.rumbo[i]) * d);
      pon(Cosa.flecha, x, _altura(i, d) + .1, z, p.rumbo[i] + (c > 0 ? -.5 : .5), c > 0 ? 1 : -1, 1, 0, 1);
    }
    for (final s in [Pista.salida + 4, p.meta]) {
      if (s ~/ (pasosTrozo * paso) == t) {
        final (x, y, z) = p.lugar(s, 0);
        pon(Cosa.arco, x, y, z, p.en(p.rumbo, s), 1, 1, 0, 1);
      }
    }
    // Estacas cada seis metros en las orillas sin valla: pasan pegadas y parejas, y dicen a qué velocidad vas. Son solo
    // adorno: van justo donde el auto ya no llega. De últimas, para que nunca le quiten el lugar a otra cosa.
    for (var f = 0; f < pasosTrozo && !p.etapa.arboles; f += 3) {
      final i = min(fin, i0 + f);
      if (p.techo[i] > 0 || p.rio[i] > 0) continue;
      for (final l in const [-1.0, 1.0]) {
        if (p.valla[i] & (l < 0 ? 1 : 2) != 0) continue;
        final d = l * ((l > 0 ? p.bordeD : p.bordeI)[i] + .12);
        pon(Cosa.baliza, p.x[i] + cos(p.rumbo[i]) * d, _altura(i, d), p.z[i] + sin(p.rumbo[i]) * d, p.rumbo[i], 1, 1, 0, 1);
      }
    }
    final rayos = <P3>[
      if (b0 == Bioma.bosque)
        for (var k = 0; k < 3; k++)
          () {
            final i = min(fin, i0 + cualquiera()), d = lado() * (2 + azar.nextDouble() * 9);
            return (p.x[i] + cos(p.rumbo[i]) * d, p.y[i], p.z[i] + sin(p.rumbo[i]) * d);
          }(),
    ];

    // --- El mensaje. ---
    // En Finlandia el camino es de tierra clara, de la que levanta polvo.
    final piso0 = p.etapa.arboles ? Bioma.desierto : b0, piso1 = p.etapa.arboles ? Bioma.desierto : b1;
    double borra(int k) => !(p.etapa.receta?.avisa ?? false) ? 0.0 : suya >= 0 ? p.cruces[suya].borra(k - ini) : p.cruces.fold(0.0, (a, q) => max(a, q.borra(k - q.i)));
    // Sombra de los árboles sobre el camino.
    final sombra = b0 == Bioma.bosque ? .55 : (b0 == Bioma.rio ? .3 : 0.0);
    return Trozo(_escribir(t, lugar, i0, fin, filas, pts, matas, cosas, [_camino(p.sup[i0], piso0), _terreno(b0), _camino(p.sup[ultimo], piso1), _terreno(b1)], borra, sombra), rayos);
  }

  /// El trozo, como lo lee el motor. [pisos]: el del camino y el de al lado, al empezar y al acabar.
  Uint8List _escribir(int t, int lugar, int i0, int fin, List<List<List<double>>> filas, List<List<P3>> pts, List<double> matas, List<List<double>> cosas, List<int> pisos, double Function(int i) borrado, double sombra, {P3 Function(double x, double z)? normal}) {
    final cab = 12 + cosas.length;
    final total = cosas.fold(0, (a, l) => a + l.length) + matas.length;
    final b = ByteData(cab * 4 + filasTrozo * columnasTrozo * 32 + total * 4);
    final centro = pts[1 + pasosTrozo ~/ 2][_lados - 1];
    for (final (k, v) in [1, lugar, t, matas.length ~/ 8, for (final l in cosas) l.length ~/ 8, ...pisos].indexed) {
      b.setInt32(k * 4, v, Endian.little);
    }
    for (final (k, v) in [centro.$1, centro.$2, centro.$3, 110.0].indexed) {
      b.setFloat32((8 + cosas.length + k) * 4, v, Endian.little);
    }
    var o = cab * 4;
    for (var i = 1; i <= filasTrozo; i++) {
      final k = min(fin, i0 + i - 1);
      final borra = borrado(k);
      for (var j = 0; j < columnasTrozo; j++, o += 32) {
        final q = pts[i][j], f = filas[i][j];
        final a = Taller.resta(pts[i + 1][j], pts[i - 1][j]), c = Taller.resta(pts[i][min(columnasTrozo - 1, j + 1)], pts[i][max(0, j - 1)]);
        final n = normal != null ? normal(q.$1, q.$3) : f[5] > .5 ? (0.0, 1.0, 0.0) : Taller.unidad(Taller.cruz(c, a));
        b
          ..setFloat32(o, q.$1, Endian.little)
          ..setFloat32(o + 4, q.$2, Endian.little)
          ..setFloat32(o + 8, q.$3, Endian.little)
          ..setInt8(o + 12, (n.$1 * 127).round())
          ..setInt8(o + 13, (n.$2 * 127).round())
          ..setInt8(o + 14, (n.$3 * 127).round())
          ..setInt8(o + 15, (borra * 127).round())
          ..setFloat32(o + 16, f[0], Endian.little)
          ..setFloat32(o + 20, (i - 1) * paso, Endian.little);
        for (var m = 0; m < 4; m++) {
          b.setUint8(o + 24 + m, (f[2 + m] * 255).round().clamp(0, 255));
        }
        // La sombra, media anchura y por dónde va el cambio de un lugar a otro.
        b
          ..setUint8(o + 28, (sombra * 255).round())
          ..setUint8(o + 29, (p.ancho[k] * 16).round().clamp(0, 255))
          ..setUint8(o + 30, (p.techo[k] * 255).round().clamp(0, 255))
          ..setUint8(o + 31, ((i - 1) / pasosTrozo * 255).round());
      }
    }
    for (final l in [matas, ...cosas]) {
      for (final v in l) {
        b.setFloat32(o, v, Endian.little);
        o += 4;
      }
    }
    return b.buffer.asUint8List();
  }
}
