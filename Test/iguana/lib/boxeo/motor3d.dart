/// Motor 3D pequeño del boxeo: mallas hechas con código, marcos (huesos) que las mueven, luz por
/// vértice y dibujo con Canvas.drawVertices. No depende de nada más del proyecto.
///
/// Ejes: x a la derecha, y hacia arriba, z hacia el frente (metros). En un marco, los ejes X, Y, Z
/// siguen ese mismo orden.
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

part 'impostor/escena_aprisa.dart';

class V3 {
  const V3(this.x, this.y, this.z);
  final double x, y, z;
  static const cero = V3(0, 0, 0), arriba = V3(0, 1, 0);

  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 operator *(double k) => V3(x * k, y * k, z * k);
  double punto(V3 o) => x * o.x + y * o.y + z * o.z;
  V3 cruz(V3 o) => V3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get largo => sqrt(x * x + y * y + z * z);
  V3 get unidad {
    final l = largo;
    return l < 1e-9 ? const V3(0, 0, 1) : V3(x / l, y / l, z / l);
  }

  static V3 mezcla(V3 a, V3 b, double f) => V3(a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f, a.z + (b.z - a.z) * f);
}

/// Un hueso: tres ejes y un origen.
class Marco {
  const Marco(this.ex, this.ey, this.ez, this.o);
  final V3 ex, ey, ez, o;
  static const base = Marco(V3(1, 0, 0), V3(0, 1, 0), V3(0, 0, 1), V3.cero);

  /// Mira hacia [giro] (0: +z; positivo hacia +x), se inclina [frente] hacia adelante y [lado]
  /// hacia su derecha.
  factory Marco.giro(V3 o, double giro, [double frente = 0, double lado = 0]) {
    final cg = cos(giro), sg = sin(giro), cf = cos(frente), sf = sin(frente), cl = cos(lado), sl = sin(lado);
    final d = V3(cg, 0, -sg), f = V3(sg, 0, cg);
    final y1 = V3(f.x * sf, cf, f.z * sf), z1 = V3(f.x * cf, -sf, f.z * cf);
    return Marco(d * cl - y1 * sl, y1 * cl + d * sl, z1, o);
  }

  /// Con el eje Z por [z] y el Y lo más cerca posible de [y].
  factory Marco.eje(V3 o, V3 z, V3 y) {
    final ez = z.unidad;
    var ex = y.cruz(ez);
    if (ex.largo < 1e-5) ex = const V3(1, 0, 0);
    ex = ex.unidad;
    return Marco(ex, ez.cruz(ex), ez, o);
  }

  V3 punto(V3 l) => o + vector(l);
  V3 vector(V3 l) => ex * l.x + ey * l.y + ez * l.z;

  /// Este marco, visto como hijo de [p].
  Marco dentroDe(Marco p) => Marco(p.vector(ex), p.vector(ey), p.vector(ez), p.punto(o));
}

double suave(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double campana(double x, double s) => exp(-x * x / (2 * s * s));

/// Interpola una tabla (x creciente, y) con una curva suave (Catmull-Rom).
double curva(List<(double, double)> t, double x) {
  if (x <= t.first.$1) return t.first.$2;
  if (x >= t.last.$1) return t.last.$2;
  var i = 0;
  while (t[i + 1].$1 < x) {
    i++;
  }
  final (x1, y1) = t[i];
  final (x2, y2) = t[i + 1];
  final (x0, y0) = i > 0 ? t[i - 1] : t[i];
  final (x3, y3) = i + 2 < t.length ? t[i + 2] : t[i + 1];
  final h = x2 - x1, u = (x - x1) / h;
  final m1 = (y2 - y0) / (x2 - x0) * h, m2 = (y3 - y1) / (x3 - x1) * h;
  final u2 = u * u, u3 = u2 * u;
  return (2 * u3 - 3 * u2 + 1) * y1 + (u3 - 2 * u2 + u) * m1 + (-2 * u3 + 3 * u2) * y2 + (u3 - u2) * m2;
}

typedef Tono = (double, double, double);
Tono tono(int hex) => ((hex >> 16 & 255) / 255, (hex >> 8 & 255) / 255, (hex & 255) / 255);

/// Malla lista para dibujar: cada vértice cuelga de un marco.
class Malla {
  Malla._(this.pos, this.nor, this.uv, this.col, this.brillo, this.marco, this.tri);
  final Float32List pos, nor, uv, col, brillo;
  final Uint8List marco;
  final Uint16List tri;
  int get vertices => marco.length;

  /// La misma malla (comparte los vértices), pero dibujando solo lo que cuelga de ciertos marcos.
  Malla solo(bool Function(int marco) cuales) => Malla._(pos, nor, uv, col, brillo, marco, Uint16List.fromList([
    for (var i = 0; i < tri.length; i += 3)
      if (cuales(marco[tri[i]]) && cuales(marco[tri[i + 1]]) && cuales(marco[tri[i + 2]])) ...[tri[i], tri[i + 1], tri[i + 2]],
  ]));
}

/// Una deformación de la malla: hacia dónde va cada vértice con el peso en 1, y cuánto se marca la
/// piel ahí (un moretón).
class Molde {
  final i = <int>[];
  final dp = <double>[], dn = <double>[], marca = <double>[];
}

/// Una malla que cambia de cuadro a cuadro: gestos, hinchazón y moretones sobre la de base.
class MallaViva {
  MallaViva(this._base, this._moldes, this._cara)
    : malla = Malla._(Float32List.fromList(_base.pos), Float32List.fromList(_base.nor), Float32List.fromList(_base.uv), Float32List.fromList(_base.col), _base.brillo, _base.marco, _base.tri),
      _toca = Int32List.fromList({for (final m in _moldes) ...m.i}.toList());
  final Malla _base, malla;
  Malla get base => _base;
  final List<Molde> _moldes;

  /// Los vértices que llevan la cara dibujada.
  final Int32List _cara;
  final Int32List _toca;
  ui.Offset _o = ui.Offset.zero;

  /// Lee la cara del atlas corrida en [o] (otro gesto).
  void cara(ui.Offset o) {
    if (o == _o) return;
    _o = o;
    for (final i in _cara) {
      malla.uv[i * 2] = _base.uv[i * 2] + o.dx;
      malla.uv[i * 2 + 1] = _base.uv[i * 2 + 1] + o.dy;
    }
  }

  void aplicar(List<double> pesos) {
    final p = malla.pos, n = malla.nor, c = malla.col;
    for (final i in _toca) {
      for (var k = i * 3; k < i * 3 + 3; k++) {
        p[k] = _base.pos[k];
        n[k] = _base.nor[k];
        c[k] = _base.col[k];
      }
    }
    for (var m = 0; m < _moldes.length; m++) {
      final w = m < pesos.length ? pesos[m] : 0.0, q = _moldes[m];
      if (w.abs() < .004) continue;
      for (var j = 0; j < q.i.length; j++) {
        final k = q.i[j] * 3, t = j * 3;
        for (var e = 0; e < 3; e++) {
          p[k + e] += q.dp[t + e] * w;
          n[k + e] += q.dn[t + e] * w;
        }
        final x = q.marca[j] * w;
        if (x > 0) {
          // De rojo a morado.
          c[k] *= 1 - .44 * x;
          c[k + 1] *= 1 - .58 * x;
          c[k + 2] *= 1 - .36 * x;
        }
      }
    }
    for (final i in _toca) {
      final k = i * 3, l = sqrt(n[k] * n[k] + n[k + 1] * n[k + 1] + n[k + 2] * n[k + 2]);
      if (l < 1e-6) continue;
      n[k] /= l;
      n[k + 1] /= l;
      n[k + 2] /= l;
    }
  }
}

/// Una bola que tapa la luz: la cabeza, los guantes y los brazos dejan sombra en lo demás.
class Bulto {
  const Bulto(this.o, this.r, this.quien, this.grupo);
  final V3 o;
  final double r;

  /// De quién es y qué parte (no se hace sombra a sí misma).
  final int quien, grupo;
}

class ConstructorMalla {
  final _pos = <double>[], _nor = <double>[], _uv = <double>[], _col = <double>[], _bri = <double>[];
  final _marco = <int>[], _tri = <int>[];
  final moldes = <int, Molde>{};
  int get cuantos => _marco.length;

  /// Anota que el vértice [i] se mueve con el molde [k].
  void moldea(int k, int i, V3 dp, V3 dn, [double marca = 0]) => (moldes[k] ??= Molde())
    ..i.add(i)
    ..dp.addAll([dp.x, dp.y, dp.z])
    ..dn.addAll([dn.x, dn.y, dn.z])
    ..marca.add(marca);

  int vertice(V3 p, V3 n, {required int marco, ui.Offset uv = blanco, Tono color = (1, 1, 1), double brillo = .15}) {
    _pos.addAll([p.x, p.y, p.z]);
    _nor.addAll([n.x, n.y, n.z]);
    _uv.addAll([uv.dx, uv.dy]);
    _col.addAll([color.$1, color.$2, color.$3]);
    _bri.add(brillo);
    _marco.add(marco);
    return _marco.length - 1;
  }

  /// El punto del atlas que es blanco puro (lo que no lleva dibujo).
  static const blanco = ui.Offset(4, 4);

  void cara(int a, int b, int c) => _tri.addAll([a, b, c]);

  /// Rejilla de [filas] x [cols] vértices ya puestos en orden. Con [cierra], la última columna se
  /// une con la primera.
  void rejilla(int desde, int filas, int cols, {bool cierra = false, bool alReves = false}) {
    for (var f = 0; f < filas - 1; f++) {
      for (var c = 0; c < (cierra ? cols : cols - 1); c++) {
        final a = desde + f * cols + c, b = desde + f * cols + (c + 1) % cols, d = a + cols, e = b + cols;
        if (alReves) {
          cara(a, d, b);
          cara(b, d, e);
        } else {
          cara(a, b, d);
          cara(b, e, d);
        }
      }
    }
  }

  /// Superficie cerrada [f](u, v) colgada de un solo marco; las normales salen de la propia
  /// superficie y miran hacia afuera de [centro].
  ///
  /// Con [costura], la primera columna va dos veces (al empezar y al cerrar): hace falta si lleva
  /// un dibujo que da la vuelta.
  void superficie(int filas, int cols, V3 Function(double u, double v) f, {required int marco, required Tono Function(double u, double v, V3 p) color, V3 centro = V3.cero, double brillo = .15, ui.Offset Function(double u, double v)? uv, bool costura = false}) {
    final desde = _marco.length;
    for (var i = 0; i < filas; i++) {
      for (var k = 0; k < (costura ? cols + 1 : cols); k++) {
        final u = k / cols, v = i / (filas - 1);
        final p = f(u, v);
        final vv = v.clamp(.004, .996);
        var n = (f(u + .004, vv) - f(u - .004, vv)).cruz(f(u, vv + .004) - f(u, vv - .004));
        n = n.largo < 1e-12 ? (p - centro).unidad : n.unidad;
        if (n.punto(p - centro) < 0) n = n * -1;
        vertice(p, n, marco: marco, color: color(u, v, p), brillo: brillo, uv: uv?.call(u, v) ?? blanco);
      }
    }
    _orientar(desde, filas, costura ? cols + 1 : cols, centro, f, cierra: !costura);
  }

  void _orientar(int desde, int filas, int cols, V3 centro, V3 Function(double, double) f, {bool cierra = true}) {
    // ¿La rejilla quedó mirando hacia afuera? Se prueba con un cuadro del medio.
    final p = f(.3, .5), q = f(.31, .5), r = f(.3, .52);
    final n = (q - p).cruz(r - p);
    rejilla(desde, filas, cols, cierra: cierra, alReves: n.punto(p - centro) < 0);
  }

  /// Una mecha: cinta que nace en [p], sigue [d] y se dobla hacia [cae]; termina en punta.
  void mecha(V3 p, V3 d, V3 cae, V3 normal, double largo, double ancho, {required int marco, required Tono raiz, required Tono punta}) {
    final l = d.cruz(normal).unidad * (ancho / 2), n = (normal + d * .35).unidad;
    final m = p + d * (largo * .5) + cae * (largo * .10), f = p + d * (largo * .86) + cae * (largo * .42);
    Tono mez(double t) => (raiz.$1 + (punta.$1 - raiz.$1) * t, raiz.$2 + (punta.$2 - raiz.$2) * t, raiz.$3 + (punta.$3 - raiz.$3) * t);
    final a = vertice(p - l * .8, n, marco: marco, color: raiz, brillo: .05), b = vertice(p + l * .8, n, marco: marco, color: raiz, brillo: .05);
    final c = vertice(m - l, (n - l.unidad * .5).unidad, marco: marco, color: mez(.55), brillo: .10), e = vertice(m + l, (n + l.unidad * .5).unidad, marco: marco, color: mez(.55), brillo: .10);
    final g = vertice(f, n, marco: marco, color: punta, brillo: .08);
    // Se ve por los dos lados.
    for (final (x, y, z) in [(a, b, c), (b, e, c), (c, e, g)]) {
      cara(x, y, z);
      cara(x, z, y);
    }
  }

  /// La malla que cambia: [n] moldes, y la cara dibujada en lo que cuelga de [marcoCara] y lee del
  /// atlas antes de [anchoCara] (el borde del cuello también cuelga de ahí, pero lee del torso).
  MallaViva viva(int n, int marcoCara, double anchoCara) => MallaViva(
    lista(),
    [for (var k = 0; k < n; k++) moldes[k] ?? Molde()],
    Int32List.fromList([
      for (var i = 0; i < _marco.length; i++)
        if (_marco[i] == marcoCara && _uv[i * 2] != blanco.dx && _uv[i * 2] <= anchoCara) i,
    ]),
  );

  Malla lista() => Malla._(
    Float32List.fromList(_pos),
    Float32List.fromList(_nor),
    Float32List.fromList(_uv),
    Float32List.fromList(_col),
    Float32List.fromList(_bri),
    Uint8List.fromList(_marco),
    Uint16List.fromList(_tri),
  );
}

class Camara {
  V3 o = V3.cero;
  double giro = 0, baja = 0, lado = 0;
  double foco = 600, cx = 0, cy = 0;
  late Marco marco;

  void lista() => marco = Marco.giro(o, giro, baja, lado);

  /// Un punto del mundo en la pantalla (null: detrás de la cámara). El tercer valor es la distancia.
  (double, double, double)? ver(V3 p) {
    final d = p - o, z = d.punto(marco.ez);
    if (z < .06) return null;
    return (cx + foco * d.punto(marco.ex) / z, cy - foco * d.punto(marco.ey) / z, z);
  }
}

/// Junta las mallas de un cuadro, las ilumina, las ordena de lejos a cerca y las dibuja de una vez.
class Escena {
  /// Los vértices que caben en un cuadro: lo que pase de ahí no se dibuja. Con tres boxeadores pasan de
  /// los que caben en un solo dibujo ([_porVez]): entonces va en varios, en el mismo orden.
  static const tope = 100000;
  static const _max = tope, _maxTri = 160000, _cubetas = 8192, _porVez = 65535;
  final _xy = Float32List(_max * 2), _uv = Float32List(_max * 2), _prof = Float32List(_max);
  final _col = Int32List(_max);
  final _idx = Uint32List(_maxTri * 3), _orden = Uint16List(_maxTri * 3);
  final _cab = Int32List(_cubetas), _sig = Int32List(_maxTri);
  int _nv = 0, _nt = 0;

  /// Cuánto se corre hacia la derecha lo que se lee del atlas (0, menos en el Impostor, que lleva dos atlas en una imagen).
  double corre = 0;
  int get vertices => _nv;

  /// Luz principal (del mundo, hacia la luz) y luz de atrás, que recorta la silueta.
  V3 luz = const V3(.3, .8, -.5).unidad, contra = const V3(-.4, .45, .8).unidad;

  void limpiar() {
    _nv = 0;
    _nt = 0;
  }

  /// [adelanto]: por marco, cuánto se acerca al ordenar (ver adelantos en cuerpo.dart).
  ///
  /// [bultos]: lo que le hace sombra; [quien] es el dueño de la malla y [grupos], la parte a la que
  /// pertenece cada marco. [alfa]: cuánto se ve.
  void agregar(Malla m, List<Marco> marcos, Camara cam, {Tono tinte = (1, 1, 1), List<double>? adelanto, List<Bulto> bultos = const [], int quien = 0, List<int>? grupos, double alfa = 1}) {
    final n = m.vertices;
    if (_nv + n > _max) return;
    final c = cam.marco, o = cam.o;
    final base = _nv;
    // Cada marco, ya visto desde la cámara.
    final k = Float64List(marcos.length * 21);
    for (var i = 0; i < marcos.length; i++) {
      final f = marcos[i], d = f.o - o, j = i * 21;
      k[j] = f.ex.punto(c.ex);
      k[j + 1] = f.ey.punto(c.ex);
      k[j + 2] = f.ez.punto(c.ex);
      k[j + 3] = d.punto(c.ex);
      k[j + 4] = f.ex.punto(c.ey);
      k[j + 5] = f.ey.punto(c.ey);
      k[j + 6] = f.ez.punto(c.ey);
      k[j + 7] = d.punto(c.ey);
      k[j + 8] = f.ex.punto(c.ez);
      k[j + 9] = f.ey.punto(c.ez);
      k[j + 10] = f.ez.punto(c.ez);
      k[j + 11] = d.punto(c.ez);
      k[j + 12] = f.ex.punto(luz);
      k[j + 13] = f.ey.punto(luz);
      k[j + 14] = f.ez.punto(luz);
      k[j + 15] = f.ex.punto(contra);
      k[j + 16] = f.ey.punto(contra);
      k[j + 17] = f.ez.punto(contra);
      k[j + 18] = f.ex.y;
      k[j + 19] = f.ey.y;
      k[j + 20] = f.ez.y;
    }
    // El brillo: medio camino entre la luz y el ojo.
    final lx = luz.punto(c.ex), ly = luz.punto(c.ey), lz = luz.punto(c.ez) - 1;
    // La luz y los bultos, vistos desde la cámara.
    final sx = luz.punto(c.ex), sy = luz.punto(c.ey), sz = luz.punto(c.ez), nb = bultos.length;
    final bu = Float64List(nb * 4);
    for (var i = 0; i < nb; i++) {
      final d = bultos[i].o - o;
      bu[i * 4] = d.punto(c.ex);
      bu[i * 4 + 1] = d.punto(c.ey);
      bu[i * 4 + 2] = d.punto(c.ez);
      bu[i * 4 + 3] = bultos[i].r * bultos[i].r * 1.9;
    }
    final il = 1 / sqrt(lx * lx + ly * ly + lz * lz);
    final (tr, tg, tb) = tinte;
    final pos = m.pos, nor = m.nor, uv = m.uv, col = m.col, bri = m.brillo, mar = m.marco;
    final foco = cam.foco, cx = cam.cx, cy = cam.cy, opaco = (255 * alfa).round() << 24;
    for (var i = 0; i < n; i++) {
      final j = mar[i] * 21, p = i * 3, s = base + i;
      final x = pos[p], y = pos[p + 1], z = pos[p + 2];
      final vz = k[j + 8] * x + k[j + 9] * y + k[j + 10] * z + k[j + 11];
      _prof[s] = vz;
      _uv[s * 2] = uv[i * 2] + corre;
      _uv[s * 2 + 1] = uv[i * 2 + 1];
      if (vz < .05) continue;
      final q = foco / vz;
      final vx = k[j] * x + k[j + 1] * y + k[j + 2] * z + k[j + 3], vy = k[j + 4] * x + k[j + 5] * y + k[j + 6] * z + k[j + 7];
      _xy[s * 2] = cx + q * vx;
      _xy[s * 2 + 1] = cy - q * vy;
      final nx = nor[p], ny = nor[p + 1], nz = nor[p + 2];
      final l = k[j + 12] * nx + k[j + 13] * ny + k[j + 14] * nz;
      final r = k[j + 15] * nx + k[j + 16] * ny + k[j + 17] * nz;
      final a = k[j + 18] * nx + k[j + 19] * ny + k[j + 20] * nz;
      final ojo = -(k[j + 8] * nx + k[j + 9] * ny + k[j + 10] * nz);
      // Difusa envolvente (la piel no se corta de golpe), cielo, contraluz y brillo del sudor.
      var dif = l > -.25 ? (l + .25) / 1.25 : 0.0, tapa = 1.0;
      if (dif > .05 && grupos != null) {
        final g = grupos[mar[i]];
        for (var b = 0; b < nb; b++) {
          final dx = bu[b * 4] - vx, dy = bu[b * 4 + 1] - vy, dz = bu[b * 4 + 2] - vz;
          final t = dx * sx + dy * sy + dz * sz;
          if (t < .03) continue;
          final e2 = dx * dx + dy * dy + dz * dz - t * t, r2 = bu[b * 4 + 3];
          if (e2 >= r2 || (bultos[b].quien == quien && bultos[b].grupo == g)) continue;
          tapa *= 1 - .72 * (1 - e2 / r2) / (1 + t * 1.2);
        }
        dif *= tapa;
      }
      final borde = r > 0 ? r * (1 - (ojo < 0 ? 0 : ojo)) : 0.0;
      var h = ((k[j] * nx + k[j + 1] * ny + k[j + 2] * nz) * lx + (k[j + 4] * nx + k[j + 5] * ny + k[j + 6] * nz) * ly + (k[j + 8] * nx + k[j + 9] * ny + k[j + 10] * nz) * lz) * il;
      if (h < 0) h = 0;
      h *= h;
      h *= h;
      h *= h;
      h *= h;
      final e = h * bri[i] * tapa;
      // Luz cálida de los focos y sombra fría del estadio: da volumen a las caras.
      final amb = .39 + .07 * a, foc = .63 * dif;
      final rr = col[p] * tr * (amb * .97 + foc * 1.03 + .24 * borde) + e;
      final gg = col[p + 1] * tg * (amb * .97 + foc * .985 + .27 * borde) + e;
      final bb = col[p + 2] * tb * (amb * 1.10 + foc * .93 + .35 * borde) + e;
      _col[s] =
          opaco |
          (rr >= 1 ? 255 : (rr * 255).toInt()) << 16 |
          (gg >= 1 ? 255 : (gg * 255).toInt()) << 8 |
          (bb >= 1 ? 255 : (bb * 255).toInt());
    }
    _nv += n;
    final tri = m.tri;
    for (var t = 0; t < tri.length && _nt < _maxTri; t += 3) {
      final a = base + tri[t], b = base + tri[t + 1], d = base + tri[t + 2];
      final za = _prof[a], zb = _prof[b], zd = _prof[d];
      if (za < .05 || zb < .05 || zd < .05) continue;
      final ax = _xy[a * 2], ay = _xy[a * 2 + 1];
      final area = (_xy[b * 2] - ax) * (_xy[d * 2 + 1] - ay) - (_xy[b * 2 + 1] - ay) * (_xy[d * 2] - ax);
      if (area <= 0) continue; // De espaldas.
      var q = (((za + zb + zd) / 3 - (adelanto == null ? 0 : adelanto[mar[tri[t]]])) * 1000).toInt();
      q = q < 0 ? 0 : (q >= _cubetas ? _cubetas - 1 : q);
      _idx[_nt * 3] = a;
      _idx[_nt * 3 + 1] = b;
      _idx[_nt * 3 + 2] = d;
      _cubetaDe[_nt] = q;
      _nt++;
    }
  }

  final _cubetaDe = Uint16List(_maxTri);

  void dibujar(ui.Canvas canvas, ui.Paint atlas) {
    if (_nt == 0) return;
    _cab.fillRange(0, _cubetas, -1);
    for (var t = 0; t < _nt; t++) {
      final q = _cubetaDe[t];
      _sig[t] = _cab[q];
      _cab[q] = t;
    }
    if (_nv > _porVez) return _dibujarPorPartes(canvas, atlas);
    var w = 0;
    for (var q = _cubetas - 1; q >= 0; q--) {
      for (var t = _cab[q]; t >= 0; t = _sig[t]) {
        _orden[w++] = _idx[t * 3];
        _orden[w++] = _idx[t * 3 + 1];
        _orden[w++] = _idx[t * 3 + 2];
      }
    }
    final v = ui.Vertices.raw(
      ui.VertexMode.triangles,
      Float32List.sublistView(_xy, 0, _nv * 2),
      textureCoordinates: Float32List.sublistView(_uv, 0, _nv * 2),
      colors: Int32List.sublistView(_col, 0, _nv),
      indices: Uint16List.sublistView(_orden, 0, w),
    );
    canvas.drawVertices(v, ui.BlendMode.modulate, atlas);
    v.dispose();
  }

  /// Lo de cada parte, con los vértices renumerados; y de cada vértice del cuadro, en qué parte se copió
  /// la última vez y con qué número.
  late final _pxy = Float32List(_porVez * 2), _puv = Float32List(_porVez * 2), _pcol = Int32List(_porVez);
  late final _parte = Int32List(_max), _nuevo = Int32List(_max);
  int _partes = 0;

  /// Como [dibujar], de lejos a cerca, pero en pedazos de hasta [_porVez] vértices: un vértice que usan
  /// dos pedazos va en los dos.
  void _dibujarPorPartes(ui.Canvas canvas, ui.Paint atlas) {
    var n = 0, w = 0;
    void suelta() {
      if (w == 0) return;
      final v = ui.Vertices.raw(
        ui.VertexMode.triangles,
        Float32List.sublistView(_pxy, 0, n * 2),
        textureCoordinates: Float32List.sublistView(_puv, 0, n * 2),
        colors: Int32List.sublistView(_pcol, 0, n),
        indices: Uint16List.sublistView(_orden, 0, w),
      );
      canvas.drawVertices(v, ui.BlendMode.modulate, atlas);
      v.dispose();
      n = w = 0;
      _partes++;
    }

    _partes++;
    for (var q = _cubetas - 1; q >= 0; q--) {
      for (var t = _cab[q]; t >= 0; t = _sig[t]) {
        if (n + 3 > _porVez) suelta();
        for (var k = 0; k < 3; k++) {
          final i = _idx[t * 3 + k];
          if (_parte[i] != _partes) {
            _parte[i] = _partes;
            _nuevo[i] = n;
            _pxy[n * 2] = _xy[i * 2];
            _pxy[n * 2 + 1] = _xy[i * 2 + 1];
            _puv[n * 2] = _uv[i * 2];
            _puv[n * 2 + 1] = _uv[i * 2 + 1];
            _pcol[n] = _col[i];
            n++;
          }
          _orden[w++] = _nuevo[i];
        }
      }
    }
    suelta();
  }
}
