/// El dibujo de la pista por trozos de 48 metros: se arma el que viene cuando hace falta y se reusa el lugar del que ya
/// pasó. Así una pista larga ocupa lo mismo que una corta.
library;

import 'dart:math';
import 'dart:typed_data';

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
    Bioma.rio: Ambiente([1.60, 1.40, 1.10, .42, .50, .58, .22, .24, .18, .72, .80, .86, .0040, .24, .48, .80, .25]),
  };
  static const _lluvia = Ambiente([.42, .44, .48, .46, .50, .55, .17, .18, .18, .47, .52, .56, .0092, .36, .41, .47, 0]);

  static const _niebla = Ambiente([.50, .50, .50, .56, .60, .64, .24, .25, .26, .72, .76, .79, .0165, .62, .67, .72, 0]);

  static const _noche = Ambiente([.11, .13, .19, .045, .055, .085, .022, .025, .034, .020, .027, .046, .0052, .006, .010, .026, 0]);

  static List<double> _mezcla(List<double> a, List<double> b, double f) => [for (var i = 0; i < a.length; i++) a[i] + (b[i] - a[i]) * f];

  /// Cómo se ve en [s]: cambia poco a poco de un lugar a otro.
  static List<double> en(Pista p, double s) {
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
const maxMatas = 150, maxCosas = 70;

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
  Mundo(this.p);
  final Pista p;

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
  double _hasta(int i, double lado) {
    final cx = p.x[i], cz = p.z[i], rx = cos(p.rumbo[i]) * lado, rz = sin(p.rumbo[i]) * lado;
    var m = lado > 0 && p.playa[i] > .3 ? 460.0 : 100.0;
    for (var j = max(0, i - 260); j < min(p.n, i + 260); j += 3) {
      if ((j - i).abs() < 5) continue;
      // El punto a la misma distancia de los dos centros, yendo por este lado.
      final dx = p.x[j] - cx, dz = p.z[j] - cz, q = dx * rx + dz * rz;
      if (q <= .01) continue;
      m = min(m, (dx * dx + dz * dz) / (2 * q));
    }
    return m * .97;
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

  /// Una fila: distancia al centro, altura, y cuánto hay de terreno, roca, lodo y agua.
  List<List<double>> _fila(int i) {
    final w = p.ancho[i], agua = _agua(i), s = i * paso;
    final o = List.generate(columnasTrozo, (_) => List.filled(6, 0.0));
    for (var j = 0; j < columnasTrozo; j++) {
      final k = (j - (_lados - 1)).abs(), l = j < _lados - 1 ? -1.0 : 1.0, f = o[j];
      final borde = l > 0 ? p.bordeD[i] : p.bordeI[i], alto = l > 0 ? p.altoD[i] : p.altoI[i];
      if (k < 4) {
        final double d = l * w * const [0.0, .36, .70, 1.0][k];
        f[0] = d;
        f[1] = p.altura(s, d);
        f[2] = k == 3 ? .55 : 0;
        for (final q in p.zonas) {
          final a = (s - (q.s0 + q.s1) / 2) / ((q.s1 - q.s0) / 2), b = (d - (q.d0 + q.d1) / 2) / ((q.d1 - q.d0) / 2);
          final v = (1.45 - (a * a + b * b)).clamp(0.0, 1.0);
          if (v > 0) f[q.sup == Superficie.lodo ? 4 : 5] = max(f[q.sup == Superficie.lodo ? 4 : 5], v);
        }
        if (p.rio[i] == 1) {
          f[1] = agua ?? f[1];
          f[5] = 1;
        }
        continue;
      }
      if (k == 4) {
        final d = min(w + 1.0, borde - .1);
        f[0] = l * d;
        f[1] = p.altura(s, l * d);
        f[2] = 1;
      } else {
        final q = _lejos[k - 5], hasta = max(_hasta(i, l), borde + .3), mar = l > 0 ? p.playa[i] : 0.0, d = min(borde + (mar > .3 && k == columnasTrozo ~/ 2 ? 440 : q), hasta);
        final e = d - borde, x = p.x[i] + cos(p.rumbo[i]) * l * d, z = p.z[i] + sin(p.rumbo[i]) * l * d;
        final base = p.altura(s, l * borde), sube = alto > 0;
        final r = sube ? (e < 1.7 ? e / 1.7 * (alto > 7 ? .52 : .5) : min(1.0, .5 + (e - 1.7) / 5.3 * .5)) : min(1.25, e / 14);
        final cresce = (e / 60).clamp(0.0, 1.0), montes = p.bioma[i] == Bioma.montana.index || p.bioma[i] == Bioma.nieve.index ? 34.0 : (p.bioma[i] == Bioma.desierto.index ? 16.0 : 13.0);
        f[0] = l * d;
        f[1] = base + alto * r + (ruido(x * .13, z * .13) - .5) * min(e, 6) * (alto.abs() > 7 ? .9 : .35) + (ruido(x * .018 + 9, z * .018) - .25) * montes * cresce;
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

  static int _camino(int sup, Bioma b) => sup == Superficie.asfalto.index ? 7 : (b == Bioma.desierto || b == Bioma.playa ? 2 : (b == Bioma.montana ? 6 : (b == Bioma.nieve ? 10 : 0)));
  static int _terreno(Bioma b) => switch (b) { Bioma.desierto || Bioma.playa || Bioma.sabana => 2, Bioma.montana => 3, Bioma.nieve => 9, _ => 1 };

  /// Lo que se le suma al tono de una mata o de una cosa para que lleve nieve encima (ver MotorRally.kt).
  static const nevado = 5.0;

  Trozo armar(int t, int lugar) {
    final i0 = t * pasosTrozo, filas = [for (var i = -1; i <= filasTrozo; i++) _fila((i0 + i).clamp(0, p.n - 1))];
    final pts = [for (final (k, f) in filas.indexed) [for (final c in f) _punto((i0 + k - 1).clamp(0, p.n - 1), c)]];
    final azar = Random(p.etapa.semilla * 7919 + t);
    final b0 = Bioma.values[p.bioma[i0]], ultimo = min(p.n - 1, i0 + pasosTrozo), b1 = Bioma.values[p.bioma[ultimo]];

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
      final y = suelo(fila, d), i = min(p.n - 1, i0 + fila);
      if (y == null || matas.length >= maxMatas * 8) return;
      final s = azar.nextDouble() * paso;
      matas.addAll([p.x[i] + cos(p.rumbo[i]) * d + sin(p.rumbo[i]) * s, y - al * hunde * .5, p.z[i] + sin(p.rumbo[i]) * d - cos(p.rumbo[i]) * s, an, al, cual.toDouble(), (p.bioma[i] == Bioma.nieve.index ? nevado : 0) + .78 + azar.nextDouble() * .44, azar.nextBool() ? 1 : -1]);
    }

    int cualquiera() => azar.nextInt(pasosTrozo);
    double lado() => azar.nextBool() ? 1 : -1;
    double orilla(int fila, double l) => l > 0 ? p.bordeD[min(p.n - 1, i0 + fila)] : p.bordeI[min(p.n - 1, i0 + fila)];
    double altura(int fila, double l) => l > 0 ? p.altoD[min(p.n - 1, i0 + fila)] : p.altoI[min(p.n - 1, i0 + fila)];
    for (var k = 0; k < 64; k++) {
      final f = cualquiera(), l = lado(), b = Bioma.values[p.bioma[min(p.n - 1, i0 + f)]], u = azar.nextDouble(), alto = altura(f, l);
      final d = l * (orilla(f, l) + (alto.abs() > 7 ? 8 : 1.6) + u * u * 62), r = azar.nextDouble(), e = .75 + azar.nextDouble() * .6;
      switch (b) {
        case Bioma.bosque:
          r < .72 ? mata(f, d, r < .38 ? 0 : 1, 7.0 * e, 14.0 * e) : (r < .86 ? mata(f, d, 2, 7.5 * e, 8.5 * e) : mata(f, d, 3, 3 * e, 2.6 * e));
        case Bioma.rio:
          if (r < .8) r < .42 ? mata(f, d, 2, 8 * e, 9 * e) : (r < .6 ? mata(f, d, 0, 6 * e, 11 * e) : mata(f, d, 3, 3.2 * e, 2.8 * e));
        case Bioma.nieve:
          if (r < .74) r < .62 ? mata(f, d, r < .34 ? 0 : 1, 6.4 * e, 12.5 * e) : mata(f, d, 7, 4.5 * e, 5 * e);
        case Bioma.sabana:
          if (r < .5) r < .22 ? mata(f, d, 2, 10 * e, 7 * e) : (r < .30 ? mata(f, d, 7, 5 * e, 5.5 * e) : mata(f, d, 6, 2.2 * e, 1.9 * e));
        case Bioma.playa:
          if (l < 0) r < .3 ? mata(f, d, 3, 3 * e, 2.6 * e) : (r < .5 ? mata(f, d, 2, 7 * e, 7.5 * e) : (r < .7 ? mata(f, d, 6, 1.9 * e, 1.7 * e) : null));
        case Bioma.montana:
          if (r < .5) r < .32 ? mata(f, d, 1, 4.6 * e, 9.5 * e) : (r < .4 ? mata(f, d, 7, 4.5 * e, 5 * e) : mata(f, d, 6, 2 * e, 1.8 * e));
        case Bioma.desierto:
          if (r < .42) r < .13 ? mata(f, d, 5, 2.7 * e, 4.0 * e) : (r < .17 ? mata(f, d, 7, 4 * e, 4.5 * e) : mata(f, d, 6, 1.9 * e, 1.7 * e));
      }
    }
    // Hierba en las orillas: pasa muy cerca, y es lo que más hace sentir la velocidad.
    for (var k = 0; k < 64; k++) {
      final f = cualquiera(), l = lado(), i = min(p.n - 1, i0 + f), b = Bioma.values[p.bioma[i]], e = .7 + azar.nextDouble() * .7;
      if (p.tunel[i] > 0) continue;
      final d = l * (p.ancho[i] + .7 + azar.nextDouble() * (orilla(f, l) - p.ancho[i] + 1.2));
      if (b == Bioma.desierto || b == Bioma.montana || b == Bioma.nieve || b == Bioma.playa) {
        if (k % 4 == 0) mata(f, d, 6, .9 * e, .8 * e);
      } else {
        mata(f, d, k % 9 == 0 ? 3 : 4, .95 * e, .62 * e);
      }
    }

    void pon(Cosa c, double x, double y, double z, double giro, double sx, double sy, double cabeceo, double tono) {
      if (cosas.fold(0, (a, l) => a + l.length) < maxCosas * 8) cosas[c.index].addAll([x, y, z, giro, sx, sy, cabeceo, tono]);
    }

    for (final l in const [-1.0, 1.0]) {
      for (var f = 0; f < pasosTrozo; f += 2) {
        final i = min(p.n - 3, i0 + f), j = i + 2;
        if (p.valla[i] & (l < 0 ? 1 : 2) == 0) continue;
        final di = l * ((l > 0 ? p.bordeD : p.bordeI)[i] + .08), dj = l * ((l > 0 ? p.bordeD : p.bordeI)[j] + .08);
        final ax = p.x[i] + cos(p.rumbo[i]) * di, az = p.z[i] + sin(p.rumbo[i]) * di, bx = p.x[j] + cos(p.rumbo[j]) * dj, bz = p.z[j] + sin(p.rumbo[j]) * dj;
        final ay = p.altura(i * paso, di), by = p.altura(j * paso, dj), h = sqrt((bx - ax) * (bx - ax) + (bz - az) * (bz - az));
        final alto = (l > 0 ? p.altoD : p.altoI)[i], metal = alto < -3 || p.rio[i] == 2 || p.sup[i] == Superficie.asfalto.index || p.bioma[i] == Bioma.montana.index || p.bioma[i] == Bioma.nieve.index;
        // El perfil mira hacia el camino: a la derecha va volteado, desde la otra punta.
        l < 0 ? pon(metal ? Cosa.riel : Cosa.cerca, ax, ay, az, atan2(bx - ax, -(bz - az)), 1, h / 4, (by - ay) / h, 1) : pon(metal ? Cosa.riel : Cosa.cerca, bx, by, bz, atan2(ax - bx, -(az - bz)), 1, h / 4, (ay - by) / h, 1);
      }
      // Palmeras en la arena, y casas donde hay pueblo.
      for (var f = 2; f < pasosTrozo; f += 5) {
        final i = min(p.n - 1, i0 + f), b = Bioma.values[p.bioma[i]], mar = l > 0 && p.playa[i] > .6;
        if (p.techo[i] > 0 || p.rio[i] > 0 || altura(f, l).abs() > 4) continue;
        if (b == Bioma.playa && azar.nextDouble() < .55 || b == Bioma.desierto && p.casas[i] > 0 && azar.nextDouble() < .3) {
          final d = l * (orilla(f, l) + 1.5 + azar.nextDouble() * 5), y = suelo(f, d), e = .85 + azar.nextDouble() * .45;
          if (y != null) pon(Cosa.palmera, p.x[i] + cos(p.rumbo[i]) * d, y, p.z[i] + sin(p.rumbo[i]) * d, azar.nextDouble() * 6, e, e, 0, .8 + azar.nextDouble() * .4);
        }
        if (p.etapa.molinos && f == 12 && azar.nextDouble() < .28) {
          final d = l * (orilla(f, l) + 16 + azar.nextDouble() * 14), y = suelo(f, d);
          if (y != null && _hasta(i, l) > d.abs() + 9) pon(Cosa.molino, p.x[i] + cos(p.rumbo[i]) * d, y - .5, p.z[i] + sin(p.rumbo[i]) * d, p.rumbo[i] - l * .7, 1, 1, 0, 1);
          continue;
        }
        if (p.casas[i] == 0 || mar || f % 2 != 0 || azar.nextDouble() > .75) continue;
        final d = l * (orilla(f, l) + 9 + azar.nextDouble() * 7), y = suelo(f, d);
        if (y != null && _hasta(i, l) > d.abs() + 8) pon(Cosa.casa, p.x[i] + cos(p.rumbo[i]) * d, y - .5, p.z[i] + sin(p.rumbo[i]) * d, p.rumbo[i] - l * pi / 2, 1, 1, 0, .82 + azar.nextDouble() * .25);
      }
      // Rocas de adorno en lo alto de la orilla.
      for (var k = 0; k < 4; k++) {
        final f = cualquiera(), i = min(p.n - 1, i0 + f), b = Bioma.values[p.bioma[i]];
        if (p.techo[i] > 0 || azar.nextDouble() > (b == Bioma.montana || b == Bioma.nieve ? .9 : b == Bioma.desierto ? .7 : .3)) continue;
        final e = .5 + azar.nextDouble() * azar.nextDouble() * 3.4, d = l * (orilla(f, l) + e + .6 + azar.nextDouble() * 12), y = suelo(f, d);
        if (y != null) pon(Cosa.roca, p.x[i] + cos(p.rumbo[i]) * d, y - e * .2, p.z[i] + sin(p.rumbo[i]) * d, azar.nextDouble() * 6, e, e, 0, b == Bioma.desierto ? 1.35 : b == Bioma.nieve ? nevado + 1 : .95);
      }
    }
    // El túnel: pedazos de ocho metros, con lámpara uno sí y uno no, y su frente de piedra en cada punta.
    for (var f = 0; f < pasosTrozo; f++) {
      final i = min(p.n - 5, i0 + f);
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
      final i = min(p.n - 1, i0 + f), c = p.curva[i];
      if (c.abs() < .0135 || p.techo[i] > 0) continue;
      final l = c > 0 ? -1.0 : 1.0, d = l * ((l > 0 ? p.bordeD : p.bordeI)[i] + .7);
      final (x, z) = (p.x[i] + cos(p.rumbo[i]) * d, p.z[i] + sin(p.rumbo[i]) * d);
      pon(Cosa.flecha, x, p.altura(i * paso, d) + .1, z, p.rumbo[i] + (c > 0 ? -.5 : .5), c > 0 ? 1 : -1, 1, 0, 1);
    }
    for (final s in [Pista.salida + 4, p.meta]) {
      if (s ~/ (pasosTrozo * paso) == t) {
        final (x, y, z) = p.lugar(s, 0);
        pon(Cosa.arco, x, y, z, p.en(p.rumbo, s), 1, 1, 0, 1);
      }
    }
    // Estacas cada seis metros en las orillas sin valla: pasan pegadas y parejas, y dicen a qué velocidad vas. Son solo
    // adorno: van justo donde el auto ya no llega. De últimas, para que nunca le quiten el lugar a otra cosa.
    for (var f = 0; f < pasosTrozo; f += 3) {
      final i = min(p.n - 1, i0 + f);
      if (p.techo[i] > 0 || p.rio[i] > 0) continue;
      for (final l in const [-1.0, 1.0]) {
        if (p.valla[i] & (l < 0 ? 1 : 2) != 0) continue;
        final d = l * ((l > 0 ? p.bordeD : p.bordeI)[i] + .12);
        pon(Cosa.baliza, p.x[i] + cos(p.rumbo[i]) * d, p.altura(i * paso, d), p.z[i] + sin(p.rumbo[i]) * d, p.rumbo[i], 1, 1, 0, 1);
      }
    }
    final rayos = <P3>[
      if (b0 == Bioma.bosque)
        for (var k = 0; k < 3; k++)
          () {
            final i = min(p.n - 1, i0 + cualquiera()), d = lado() * (2 + azar.nextDouble() * 9);
            return (p.x[i] + cos(p.rumbo[i]) * d, p.y[i], p.z[i] + sin(p.rumbo[i]) * d);
          }(),
    ];

    // --- El mensaje. ---
    const cab = 26;
    final total = cosas.fold(0, (a, l) => a + l.length) + matas.length;
    final b = ByteData(cab * 4 + filasTrozo * columnasTrozo * 32 + total * 4);
    final centro = pts[1 + pasosTrozo ~/ 2][_lados - 1];
    for (final (k, v) in [1, lugar, t, matas.length ~/ 8, for (var k = 0; k < 14; k++) k < cosas.length ? cosas[k].length ~/ 8 : 0, _camino(p.sup[i0], b0), _terreno(b0), _camino(p.sup[ultimo], b1), _terreno(b1)].indexed) {
      b.setInt32(k * 4, v, Endian.little);
    }
    for (final (k, v) in [centro.$1, centro.$2, centro.$3, 110.0].indexed) {
      b.setFloat32((22 + k) * 4, v, Endian.little);
    }
    var o = cab * 4;
    for (var i = 1; i <= filasTrozo; i++) {
      final k = min(p.n - 1, i0 + i - 1);
      for (var j = 0; j < columnasTrozo; j++, o += 32) {
        final q = pts[i][j], f = filas[i][j];
        final a = Taller.resta(pts[i + 1][j], pts[i - 1][j]), c = Taller.resta(pts[i][min(columnasTrozo - 1, j + 1)], pts[i][max(0, j - 1)]);
        final n = f[5] > .5 ? (0.0, 1.0, 0.0) : Taller.unidad(Taller.cruz(c, a));
        b
          ..setFloat32(o, q.$1, Endian.little)
          ..setFloat32(o + 4, q.$2, Endian.little)
          ..setFloat32(o + 8, q.$3, Endian.little)
          ..setInt8(o + 12, (n.$1 * 127).round())
          ..setInt8(o + 13, (n.$2 * 127).round())
          ..setInt8(o + 14, (n.$3 * 127).round())
          ..setFloat32(o + 16, f[0], Endian.little)
          ..setFloat32(o + 20, (i - 1) * paso, Endian.little);
        for (var m = 0; m < 4; m++) {
          b.setUint8(o + 24 + m, (f[2 + m] * 255).round().clamp(0, 255));
        }
        // Sombra de los árboles sobre el camino, media anchura y por dónde va el cambio de un lugar a otro.
        final sombra = b0 == Bioma.bosque ? .55 : (b0 == Bioma.rio ? .3 : 0.0);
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
    return Trozo(b.buffer.asUint8List(), rayos);
  }
}
