/// Lo que el Impostor le prepara a cada peleador antes de empezar: sus mallas ligeras, para verlo de lejos, y su koala.
library;

import 'dart:math';

import '../cuerpo.dart';
import '../motor3d.dart';

/// Derecho, sin girar y con las manos a los lados: para medirlo.
List<Marco> _derecho(CuerpoBoxeador b) => esqueleto(b, Postura()
  ..torsion = 0
  ..cintura = 0
  ..frente = 0
  ..agacha = 0
  ..manoI = const V3(-.7, 1.0, .2)
  ..manoD = const V3(.7, 1.0, .2));

/// De cerca, a media distancia y de lejos: el cuerpo (y su pelo, aparte), y lo que lleva puesto (null: nada).
class CuerpoLigero {
  CuerpoLigero(CuerpoBoxeador b) {
    final m = _derecho(b);
    koala = Koala(b, m);
    bool sale(int k) => k == mSangre || k >= mVientre && k < mGluteo;
    final todo = MallaCorta.entera(b.viva.malla, sale), mechas = todo.mechas(sale);
    // De lejos se van también los dientes y lo de adentro de la boca, que se asomaban por los labios.
    final medio = todo.corta(4300, m, fijo: sale, mechas: mechas);
    cuerpo = [
      [todo],
      [medio, ?todo.pelo(mechas, cada: 2, filas: 6, ancho: 2.6)],
      [medio.corta(2900, m, fijo: sale, mechas: medio.pedazos((k, n) => k == mCabeza && n <= 65)), ?todo.pelo(mechas, cada: 4, filas: 4, ancho: 4.6)],
    ];
    if (b.accesorios case final a?) {
      final t = MallaCorta.entera(a, (_) => false), c = t.corta(1350, m, fijo: (_) => false);
      puesto = [t, c, c.corta(900, m, fijo: (_) => false)];
    }
  }
  late final List<List<MallaCorta>> cuerpo;
  List<MallaCorta>? puesto;
  late final Koala koala;
}

/// El koala: la correa cruzada por el pecho, de un hombro a la cintura del otro lado, y el bolsito atrás. Va pegado al
/// torso fila por fila, así que se dobla con él. En blanco: el color se lo pone quien lo dibuja.
class Koala {
  Koala(CuerpoBoxeador b, List<Marco> m) {
    final piel = b.viva.base, s = b.s, caras = <(V3, V3, V3, int)>[];
    V3 en(int i) => m[piel.marco[i]].punto(V3(piel.pos[i * 3], piel.pos[i * 3 + 1], piel.pos[i * 3 + 2]));
    for (var t = 0; t < piel.tri.length; t += 3) {
      final a = piel.tri[t], c = piel.tri[t + 1], d = piel.tri[t + 2], k = piel.marco[a];
      if (k >= mBrazoI || piel.marco[c] >= mBrazoI || piel.marco[d] >= mBrazoI) continue;
      caras.add((en(a), en(c), en(d), min(k, filasTorso - 1)));
    }

    /// Dónde sale del cuerpo el rayo que nace en [o] hacia [d], y en qué fila.
    (V3, int)? toca(V3 o, V3 d) {
      var lejos = 0.0, fila = -1;
      for (final (a, c, e, k) in caras) {
        final u = c - a, v = e - a, p = d.cruz(v), det = u.punto(p);
        if (det.abs() < 1e-12) continue;
        final w = o - a, x = w.punto(p) / det;
        if (x < -.001 || x > 1.001) continue;
        final q = w.cruz(u), y = d.punto(q) / det;
        if (y < -.001 || x + y > 1.001) continue;
        final l = v.punto(q) / det;
        if (l > lejos && l < .5) {
          lejos = l;
          fila = k;
        }
      }
      return fila < 0 ? null : (o + d * lejos, fila);
    }

    // El plano de la correa: sube hacia el hombro izquierdo y baja hacia la cintura derecha.
    final centro = m[mBarriga].o + V3(.012 * s, .085 * s, 0), sube = const V3(-.56, .83, 0).unidad, canto = V3(sube.y, -sube.x, 0);
    final c = ConstructorMalla();
    const n = 44;
    final aros = <List<(V3, int)>>[];
    for (final l in const [-1.0, -.62, .62, 1.0]) {
      final aro = <(V3, int)>[];
      for (var i = 0; i < n; i++) {
        final a = i / n * 2 * pi, d = sube * cos(a) + const V3(0, 0, 1) * sin(a);
        final q = toca(centro + canto * (l * .017 * s), d);
        // Los cantos, pegados a la piel; el medio, un poco levantado.
        aro.add(q == null ? (aro.isEmpty ? (centro, mPecho) : aro.last) : (q.$1 + d * (l.abs() == 1 ? .002 : .009), q.$2));
      }
      aros.add(aro);
    }
    void pone(ConstructorMalla c, V3 p, V3 nor, int k, Tono color, double brillo) {
      final f = m[k], d = p - f.o;
      V3 adentro(V3 v) => V3(v.punto(f.ex), v.punto(f.ey), v.punto(f.ez));
      c.vertice(adentro(d), adentro(nor), marco: k, color: color, brillo: brillo);
    }

    for (final (j, aro) in aros.indexed) {
      for (var i = 0; i < n; i++) {
        final a = i / n * 2 * pi, d = sube * cos(a) + const V3(0, 0, 1) * sin(a);
        pone(c, aro[i].$1, (d + canto * const [-.8, -.15, .15, .8][j]).unidad, aro[i].$2, const (.42, .42, .42), .15);
      }
    }
    // Hacia afuera: se prueba con un cuadro del pecho.
    const i0 = n ~/ 4;
    final p = aros[1][i0].$1, q = aros[1][i0 + 1].$1, r = aros[2][i0].$1;
    c.rejilla(0, 4, n, cierra: true, alReves: (q - p).cruz(r - p).z < 0);

    // El bolsito, atrás, a lo largo de la correa.
    final atras = toca(centro, const V3(0, 0, -1)) ?? (centro + const V3(0, 0, -.12), mBarriga);
    fila = atras.$2;
    final f = m[fila], o = atras.$1 + V3(0, 0, -.034 * s);
    // Largo por la correa, alto a través, hondo hacia atrás.
    void bulto(V3 medio, V3 corre, Tono color, {double redondo = .5, double brillo = .25, int filas = 9, int cols = 18, double cae = 0}) {
      double pot(double v) => v.sign * pow(v.abs(), redondo);
      final x = canto.cruz(const V3(0, 0, -1)), t = ConstructorMalla();
      t.superficie(filas, cols, (u, v) {
        final a = u * 2 * pi, b = (v - .5) * pi;
        final e = V3(medio.x * pot(cos(b)) * pot(cos(a)), medio.y * pot(sin(b)), medio.z * pot(cos(b)) * pot(sin(a)));
        // Abajo, más angosto.
        return V3(e.x * (1 - cae * (e.y / medio.y + 1) / 2), e.y, e.z) + corre;
      }, marco: 0, centro: corre, color: (_, _, _) => color, brillo: brillo);
      final l = t.lista(), base = c.cuantos;
      V3 mundo(V3 v) => x * v.x + canto * v.y + const V3(0, 0, -1) * v.z;
      for (var i = 0; i < l.vertices; i++) {
        pone(c, o + mundo(V3(l.pos[i * 3], l.pos[i * 3 + 1], l.pos[i * 3 + 2]) * s), mundo(V3(l.nor[i * 3], l.nor[i * 3 + 1], l.nor[i * 3 + 2])), fila, color, brillo);
      }
      // Los tres ejes de arriba pueden quedar al revés de los de siempre: entonces las caras también.
      final zurdo = x.cruz(canto).punto(const V3(0, 0, -1)) < 0;
      for (var i = 0; i < l.tri.length; i += 3) {
        zurdo ? c.cara(base + l.tri[i], base + l.tri[i + 2], base + l.tri[i + 1]) : c.cara(base + l.tri[i], base + l.tri[i + 1], base + l.tri[i + 2]);
      }
    }

    bulto(const V3(.118, .058, .036), V3.cero, (1, 1, 1), cae: .22);
    // El bolsillo de adelante, el cierre y el tirador.
    bulto(const V3(.074, .030, .010), const V3(0, .014, .037), (.80, .80, .80), cae: .18);
    bulto(const V3(.092, .0045, .006), const V3(0, -.034, .034), (.28, .28, .28), filas: 5, cols: 12);
    bulto(const V3(.006, .012, .005), const V3(.070, -.026, .040), (1.5, 1.4, 1.1), brillo: .7, filas: 5, cols: 8);
    malla = MallaCorta.entera(c.lista(), (_) => false);
    centroBolso = V3((o - f.o).punto(f.ex), (o - f.o).punto(f.ey), (o - f.o).punto(f.ez));
  }

  late final MallaCorta malla;

  /// De qué fila del torso cuelga el bolsito, y dónde queda su centro desde ella.
  late final int fila;
  late final V3 centroBolso;
}

/// Encima de la ropa, pero por debajo de los brazos.
final adelantoKoala = List<double>.filled(totalMarcos, .026);
