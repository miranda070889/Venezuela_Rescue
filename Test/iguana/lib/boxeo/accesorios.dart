/// Lo que se pone encima del cuerpo y no es boxeo clásico: los guantes de kickboxing y de muay thai
/// (con los dedos al aire) y los cabezales. Va en su propia malla, que solo existe si se lleva
/// puesto: quien pelea sin nada de esto no gasta nada. Son solo de adorno: no cambian la pelea.
library;

import 'dart:math';
import 'dart:ui';

import 'atuendo.dart';
import 'cuerpo.dart';
import 'motor3d.dart';

/// La malla de lo que lleva [b] (null: nada). Con [todo] en false, solo las manos (primera persona).
Malla? armarAccesorios(CuerpoBoxeador b, {bool todo = true}) {
  final a = b.atuendo, m = ConstructorMalla();
  if (a.tipo != TipoGuante.boxeo) {
    for (final l in const [0, 1]) {
      _mano(m, b, a.tipo, l);
    }
  }
  if (todo && a.cabezal > 0) _cabezal(m, b, a.cabezal);
  return m.cuantos == 0 ? null : m.lista();
}

/// Una superficie de [filas] x [cols] cuadros. [fuera]: hacia dónde mira cada punto.
void _tela(ConstructorMalla m, int filas, int cols, V3 Function(double u, double v) f, V3 Function(double u, double v) fuera, {required int Function(int fila) marco, required Tono Function(double u, double v) color, Offset Function(double u, double v)? uv, double brillo = .2}) {
  final desde = m.cuantos;
  V3 cruz(double u, double v) {
    final u0 = max(0.0, u - .01), u1 = min(1.0, u + .01), v0 = max(0.0, v - .01), v1 = min(1.0, v + .01);
    return (f(u1, v) - f(u0, v)).cruz(f(u, v1) - f(u, v0));
  }

  for (var i = 0; i < filas; i++) {
    for (var k = 0; k <= cols; k++) {
      final u = k / cols, v = i / (filas - 1), o = fuera(u, v);
      // En las puntas cerradas todo se junta: se mira un poco más adentro.
      var n = cruz(u, v.clamp(.03, .97));
      if (n.punto(o) < 0) n = n * -1;
      m.vertice(f(u, v), n.largo < 1e-12 ? o.unidad : n.unidad, marco: marco(i), uv: uv?.call(u, v) ?? ConstructorMalla.blanco, color: color(u, v), brillo: brillo);
    }
  }
  // Hacia qué lado van las caras: lo dice la mayoría, porque en un doblez cerrado un punto suelto engaña.
  var lado = 0;
  for (final u in const [.1, .35, .6, .85]) {
    for (final v in const [.2, .5, .8]) {
      lado += cruz(u, v).punto(fuera(u, v)) < 0 ? -1 : 1;
    }
  }
  m.rejilla(desde, filas, cols + 1, alReves: lado < 0);
}

Tono _por(Tono t, double k) => (min(1.0, t.$1 * k), min(1.0, t.$2 * k), min(1.0, t.$3 * k));
Tono _deColor(Color c) => (c.r, c.g, c.b);

// --- Las manos ------------------------------------------------------------------------------------

/// El puño cerrado: el dorso con su guante, cuerda o venda, los cuatro dedos doblados y el pulgar
/// por delante. En el marco del guante: x a lo ancho, y hacia el dorso, z hacia los nudillos.
void _mano(ConstructorMalla m, CuerpoBoxeador b, TipoGuante tipo, int l) {
  final lado = l == 0 ? -1.0 : 1.0, marco = l == 0 ? mGuanteI : mGuanteD, pulgar = l == 0 ? mPulgarI : mPulgarD;
  final og = origenGuante(b.n), e = b.p.mujer ? 1.02 : 1.10, kick = tipo == TipoGuante.kickboxing, piel = b.pielTono;
  // A puño limpio: la misma mano, con el dorso de piel y sin nada en el antebrazo.
  final limpio = tipo == TipoGuante.ninguno;
  final flaco = kick ? 0.0 : (limpio ? .0040 : .0025);

  // El dorso y la palma, de la muñequera a los nudillos.
  const ancho = [(-.135, .0385), (-.100, .0378), (-.072, .0368), (-.045, .0415), (-.015, .0465), (.015, .0485), (.036, .0455), (.050, .0350), (.054, .0005)];
  const alto = [(-.135, .0360), (-.100, .0352), (-.072, .0335), (-.045, .0345), (-.015, .0360), (.015, .0355), (.036, .0320), (.050, .0220), (.054, .0005)];
  final muneca = (b.gruesoEn(1.80) + .0030) / e;
  // Por detrás queda abierto: lo tapa el brazo, que entra por ahí.
  double zDe(double v) => -.135 + v * .189;
  _tela(
    m,
    20,
    20,
    (u, v) {
      final a = u * 2 * pi, z = zDe(v), c = cos(a), q = sin(a), cierra = z > .052 ? 0.0 : 1.0;
      // El puño del guante tiene que abrazar la muñeca, por gruesa que sea.
      final abraza = cierra * muneca * (1 - suave(-.090, -.066, z));
      final rx = max(abraza, max(.0005, curva(ancho, z) - flaco * cierra)), ry = max(abraza, max(.0005, curva(alto, z) - flaco * cierra));
      // El acolchado del dorso, en tres gajos a lo ancho.
      final gajos = kick ? (.0050 + .0016 * cos((z + .012) * 190)) * suave(-.062, -.040, z) * (1 - suave(.034, .050, z)) * suave(.15, .80, q) : 0.0;
      return V3(c * rx, q * ry + gajos, z) * e;
    },
    (u, v) => V3(cos(u * 2 * pi), sin(u * 2 * pi), v > .97 ? 2 : 0),
    marco: (_) => marco,
    brillo: kick ? .50 : (limpio ? .20 : .05),
    uv: limpio ? null : (u, v) => og + Offset(3 + u * (ladoGuante - 6), yGuante(zDe(v))),
    color: (u, v) {
      final z = zDe(v), q = sin(u * 2 * pi);
      // La piel: un poco más oscura en la palma y entre los nudillos.
      if (limpio) return _por(piel, 1 - .10 * suave(0, 1, -q) - .10 * suave(.030, .052, z) * (.5 + .5 * cos(u * 2 * pi * 8)));
      final costura = kick ? 1 - .34 * suave(.1, .6, q) * max(campana(z + .029, .0035), campana(z - .004, .0035)) - .30 * campana(z + .066, .005) : 1 - .12 * suave(0, 1, -q);
      return (costura, costura, costura);
    },
  );

  /// Un dedo: un tubo por [eje], cerrado en las dos puntas. Hasta [cubre] (0..1) lo tapa el guante.
  void dedo(List<V3> eje, double radio, double cubre, int donde, Offset Function(double v, double u) dibujo) {
    V3 en(double v) {
      final t = v * (eje.length - 1), i = min(eje.length - 2, t.floor()), f = t - i, f2 = f * f, f3 = f2 * f;
      final p0 = eje[max(0, i - 1)], p1 = eje[i], p2 = eje[i + 1], p3 = eje[min(eje.length - 1, i + 2)];
      return (p1 * 2 + (p2 - p0) * f + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * f2 + (p1 * 3 - p0 - p2 * 3 + p3) * f3) * .5;
    }

    (V3, V3) ejes(double v) {
      final t = (en(min(1, v + .04)) - en(max(0, v - .04))).unidad, n = const V3(1, 0, 0).cruz(t).unidad;
      return (t.cruz(n).unidad, n);
    }

    V3 sale(double u, double v) {
      final (x, n) = ejes(v);
      return x * cos(u * 2 * pi) + n * sin(u * 2 * pi);
    }

    // El guante y la piel van aparte: cada uno lee su parte del atlas.
    for (final (filas, de, a, guante) in [if (cubre > 0) (7, 0.0, cubre, true), (cubre > 0 ? 8 : 13, cubre, 1.0, false)]) {
      V3 tubo(double u, double v) {
        final r = radio * pow(sin(pi * (v < .5 ? min(.5, v * 2.6) : 1 - min(.5, (1 - v) * 2.6))), .6) * (1 + .07 * campana(v - .50, .06) + (cubre <= 0 ? 0 : .17 * (1 - suave(cubre * .84, cubre, v))));
        return (en(v) + sale(u, v) * r) * e;
      }

      _tela(m, filas, 8, (u, v) => tubo(u, de + (a - de) * v), (u, v) => sale(u, de + (a - de) * v), marco: (_) => donde, brillo: guante ? .34 : .20, uv: guante ? (u, v) => dibujo(de + (a - de) * v, u) : null, color: (u, k) {
        final v = de + (a - de) * k;
        // El ribete, en el borde del guante.
        if (guante) return k > .85 ? const (.12, .12, .13) : const (1, 1, 1);
        // Los pliegues de los nudillos, más oscuros.
        final t = _por(piel, 1 - .16 * campana(v - .52, .035) - .22 * suave(.75, 1, v));
        return (t.$1, t.$2 * .97, t.$3 * .96);
      });
    }
  }

  for (var i = 0; i < 4; i++) {
    final x = (i - 1.5) * .0225, corto = i == (lado > 0 ? 3 : 0) ? .003 : 0.0;
    dedo(
      [V3(x * .94, .016, .038), V3(x, .006, .0625 - corto), V3(x, -.020, .0620 - corto), V3(x * .96, -.035, .042), V3(x * .92, -.026, .022)],
      .0122,
      kick ? .46 : 0,
      marco,
      (v, u) => og + Offset(3 + acos((x / .046).clamp(-1.0, 1.0)) / (2 * pi) * (ladoGuante - 6), yGuante(.050 + .028 * (v / .46).clamp(0.0, 1.0))),
    );
    if (tipo == TipoGuante.cuerda) {
      // Los nudos de la cuerda, uno sobre cada nudillo.
      final o = V3(x, .0215, .0470), hilo = _deColor(tonoCuerda(b.atuendo));
      V3 bola(double u, double v) => V3(cos(u * 2 * pi) * sin(v * pi), cos(v * pi), sin(u * 2 * pi) * sin(v * pi));
      _tela(m, 6, 7, (u, v) => (o + bola(u, v) * (.0098 + .0012 * sin(u * 4 * pi + v * 9))) * e, bola, marco: (_) => marco, brillo: .04, color: (u, v) => _por(hilo, .84 + .16 * sin(u * 4 * pi + v * 11)));
    }
  }
  dedo(
    [V3(-lado * .030, -.006, -.030), V3(-lado * .044, -.012, -.004), V3(-lado * .045, -.024, .024), V3(-lado * .033, -.037, .042), V3(-lado * .016, -.042, .048)],
    .0122,
    kick ? .50 : 0,
    pulgar,
    (v, u) => og + Offset(ladoGuante / 2, yGuante(-.036 + .06 * v)),
  );

  if (kick || limpio) return;
  // La cuerda y la venda siguen por el antebrazo. Va en el marco del guante (el antebrazo es su
  // prolongación): así se dibuja por encima de la piel y no se mezcla con ella.
  final cuerda = tipo == TipoGuante.cuerda, desde = cuerda ? 1.42 : 1.68;
  final (y0, y1) = cuerda ? (3.0, 150.0) : (100.0, 160.0);
  double t(double v) => desde + (1.90 - desde) * v;
  _tela(
    m,
    9,
    20,
    (u, v) {
      final r = b.gruesoEn(t(v)) + .0030 * suave(0, .08, v);
      return V3(cos(u * 2 * pi) * r, sin(u * 2 * pi) * r, -.100 - (2 - t(v)) * .250 * b.s);
    },
    (u, v) => V3(cos(u * 2 * pi), sin(u * 2 * pi), 0),
    marco: (_) => marco,
    brillo: .05,
    uv: (u, v) => og + Offset(3 + u * (ladoGuante - 6), y0 + (y1 - y0) * v),
    color: (u, v) => v == 0 ? const (.72, .72, .72) : const (1, 1, 1),
  );
}

// --- El cabezal -----------------------------------------------------------------------------------

/// El cabezal [cual] de [cabezales]: piezas acolchadas que siguen la forma de su cabeza. El rostro
/// queda a la vista, con sus golpes y su sangre.
void _cabezal(ConstructorMalla m, CuerpoBoxeador b, int cual) {
  final forma = b.forma, alto = b.p.rostro.alto, e = b.escalaCabeza, o = origenCabezal(b.n), cuero = _deColor(Color(b.atuendo.colorDelCabezal));
  double lomo(double t, int k) => pow(max(0.0, 1 - pow((2 * t - 1).abs(), k)), .5).toDouble();
  V3 sale(double a, double yy) {
    final p = forma.casco(a, yy * alto);
    return V3(p.x, suave(.055, .12, yy) * .10, p.z).unidad;
  }

  /// Una pieza acolchada: [donde] da el ángulo y la altura de cada punto.
  void pieza(int filas, int cols, (double, double) Function(double u, double v) donde, double grosor, double separa, {int marco = mCabezal, Offset Function(double u, double v, double a, double y)? uv, double tono = 1, bool pegada = false}) {
    _tela(
      m,
      filas,
      cols,
      (u, v) {
        final (a, y) = donde(u, v);
        final p = pegada ? forma.punto(a, y * alto, conPelo: false) : forma.casco(a, y * alto);
        return (p + sale(a, y) * (separa + grosor * lomo(u, 8) * lomo(v, 4))) * e;
      },
      (u, v) {
        final (a, y) = donde(u, v);
        return sale(a, y);
      },
      marco: (_) => marco,
      brillo: .42,
      uv: uv == null
          ? null
          : (u, v) {
              final (a, y) = donde(u, v);
              return uv(u, v, a, y);
            },
      color: (u, v) {
        final k = tono * (.66 + .34 * min(1, 1.25 * lomo(u, 8) * lomo(v, 4)));
        return uv == null ? _por(cuero, k) : (k, k, k);
      },
    );
  }

  final lleno = cual >= 2, barra = cual >= 3;
  // Atrás y arriba primero; después los lados y, encima, la frente.
  pieza(9, 22, (u, v) => (1.17 + u * (2 * pi - 2.34), .076 - .054 * v), .0090, .0100, marco: mBanda, tono: .94);
  for (final cruza in const [false, true]) {
    _tela(
      m,
      13,
      4,
      (u, v) {
        // De un borde de la banda al otro, por encima de la coronilla.
        final y = .070 + .0462 * pow(max(0.0, sin(v * pi)), .7), a = cruza ? (v < .5 ? pi / 2 : -pi / 2) : (v < .5 ? 0.0 : pi), x = (u - .5) * .036;
        // Sale apretada de debajo de la banda y después va sobre el pelo.
        final p = V3.mezcla(forma.casco(a, y * alto), forma.punto(a, y * alto), suave(.074, .096, y));
        return (p + V3(cruza ? 0 : x, .0015 * sin(v * pi) - x * x * 5 + .004 * lomo(u, 4), cruza ? x : 0) + sale(a, y) * .004) * e;
      },
      (u, v) => V3(cruza ? cos(v * pi) : 0, sin(v * pi) + .2, cruza ? 0 : cos(v * pi)),
      marco: (_) => mCabezal,
      brillo: .30,
      color: (u, v) => _por(cuero, cruza ? .80 : .88),
    );
  }
  // Los lados: de la sien a la quijada, tapando la oreja.
  final adelante = lleno ? const [(-.096, 1.02), (-.072, .93), (-.048, .88), (-.024, .93), (.002, 1.06), (.045, 1.02)] : const [(-.070, 1.26), (-.045, 1.18), (-.020, 1.13), (.002, 1.12), (.045, 1.05)];
  final atras = lleno ? const [(-.096, 1.62), (-.060, 1.95), (-.030, 2.14), (.045, 2.14)] : const [(-.070, 1.58), (-.045, 1.90), (-.020, 2.10), (.045, 2.10)];
  final fondo = lleno ? -.096 : -.070;
  for (final l in const [-1.0, 1.0]) {
    pieza(13, 11, (u, v) {
      final y = .045 + (fondo - .045) * v, f = curva(adelante, y), t = curva(atras, y);
      return (l * (f + (t - f) * u), y);
    }, lleno ? .0135 : .0105, .0045, uv: (u, v, a, y) => o + Offset(4 + u * (anchoCabezal - 8), 68 + v * 120));
  }
  // La frente, con su letrero: se lee de frente, al revés que el ángulo.
  pieza(9, 20, (u, v) => ((u - .5) * 2.36, .081 - .046 * v), .0115, .0050, marco: mBanda, uv: (u, v, a, y) => o + Offset(4 + (1 - u) * (anchoCabezal - 8), 4 + v * 56));
  if (barra) {
    pieza(8, 18, (u, v) => ((u - .5) * 2.30, -.084 - .025 * v), .0100, .0150, marco: mMentonera);
  } else {
    // La correa, por debajo del labio y sobre el filo del mentón.
    pieza(4, 22, (u, v) {
      final t = (u * 2 - 1).abs();
      return ((u - .5) * (lleno ? 2.3 : 2.7), -.1085 + (lleno ? .022 : .044) * pow(t, 1.8) + .011 * (.5 - v));
    }, .0022, .0022, marco: mMentonera, tono: .70, pegada: true);
  }
}
