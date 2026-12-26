/// Con qué se levantan las calles de La Casa (ver casa_barrio.dart): cada pared, techo o columna queda anotada una sola
/// vez, como algo que no se atraviesa ([Obra.macizos]) y como lo que se ve ([Obra.retazos]). No dibuja nada.
library;

import 'dart:math';

import 'macizo.dart';
import 'motor3d.dart';

/// Hacia dónde da una pared: s, hacia -z (la que ve quien mira hacia adentro de la casa principal); n, hacia +z; e,
/// hacia +x; o, hacia -x.
enum Rumbo { s, n, e, o }

/// Un pedazo plano con su dibujo repetido (o, con [cuadro], estirado a ese tamaño). [p]: sus puntas; [o], [der] y [arr]:
/// dónde empieza el dibujo y hacia dónde van su derecha y su arriba, para quien lo mira de frente.
class Retazo {
  const Retazo(this.q, this.p, this.o, this.der, this.arr, {this.cuadro, this.tinte = 0xffffff, this.luz = 1, this.siempre = false, this.lejos = double.infinity});
  final String q;
  final List<V3> p;
  final V3 o, der, arr;
  final (double, double)? cuadro;

  /// El color por el que se multiplica el dibujo: con el mismo friso salen paredes de todos los colores.
  final int tinte;
  final double luz;

  /// Se ve por los dos lados.
  final bool siempre;

  /// Los detalles chiquitos no se dibujan más allá de esto (m).
  final double lejos;
}

class Obra {
  final macizos = <Macizo>[], retazos = <Retazo>[];

  /// Los pisos que no están al ras: x0, x1, z0, z1 y su altura en cada punto.
  final suelos = <(double, double, double, double, double Function(double x, double z))>[];

  static const _der = [V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, 1), V3(0, 0, -1)], _fuera = [V3(0, 0, -1), V3(0, 0, 1), V3(1, 0, 0), V3(-1, 0, 0)];
  static const _sol = [1.0, .95, .88, .80], _alto = V3(0, 1, 0);

  /// Los de un solo color: van enteros, sin repetirse.
  static const _planos = {'dBlanco', 'hNegro', 'dRojo'};

  static V3 _en(Rumbo r, double pared, double a, double y) => r.index < 2 ? V3(a, y, pared) : V3(pared, y, a);

  void solido(double x0, double x1, double y0, double y1, double z0, double z1, {bool reja = false, bool nada = false, bool hueco = false}) => macizos.add(Macizo(min(x0, x1), max(x0, x1), y0 < .6 ? -1 : y0, y1, min(z0, z1), max(z0, z1), reja: reja, nada: nada, hueco: hueco));

  /// Una pared de cualquier silueta en el plano [pared]: sus puntas van por (x o z, altura).
  void silueta(String q, Rumbo r, double pared, List<(double, double)> l, {int tinte = 0xffffff, double luz = 1, bool siempre = false, double lejos = double.infinity, (double, double)? cuadro}) {
    final d = _der[r.index], a = d.x + d.z > 0 ? l.map((p) => p.$1).reduce(min) : l.map((p) => p.$1).reduce(max), y = l.map((p) => p.$2).reduce(min);
    retazos.add(Retazo(q, [for (final (a, y) in l) _en(r, pared, a, y)], _en(r, pared, a, y), d, _alto, tinte: tinte, luz: luz * _sol[r.index], siempre: siempre, lejos: lejos, cuadro: cuadro ?? (_planos.contains(q) ? (60, 60) : null)));
  }

  void plano(String q, Rumbo r, double pared, double a0, double a1, double y0, double y1, {int tinte = 0xffffff, double luz = 1, bool siempre = false, double lejos = double.infinity, bool estira = false}) =>
      silueta(q, r, pared, [(a0, y0), (a1, y0), (a1, y1), (a0, y1)], tinte: tinte, luz: luz, siempre: siempre, lejos: lejos, cuadro: estira ? ((a1 - a0).abs(), y1 - y0) : null);

  /// El piso. [desde]: de qué lado queda la calle, para lo que tiene un borde pintado.
  void piso(String q, double x0, double x1, double z0, double z1, double y, {Rumbo desde = Rumbo.s, int tinte = 0xffffff, double luz = 1, double lejos = double.infinity, (double, double)? cuadro}) {
    final (o, d, a) = switch (desde) {
      Rumbo.s => (V3(x0, y, z0), const V3(1, 0, 0), const V3(0, 0, 1)),
      Rumbo.n => (V3(x1, y, z1), const V3(-1, 0, 0), const V3(0, 0, -1)),
      Rumbo.e => (V3(x1, y, z0), const V3(0, 0, 1), const V3(-1, 0, 0)),
      Rumbo.o => (V3(x0, y, z1), const V3(0, 0, -1), const V3(1, 0, 0)),
    };
    retazos.add(Retazo(q, [V3(x0, y, z0), V3(x1, y, z0), V3(x1, y, z1), V3(x0, y, z1)], o, d, a, tinte: tinte, luz: luz, lejos: lejos, cuadro: cuadro ?? (_planos.contains(q) ? (60, 60) : null)));
  }

  void cielo(String q, double x0, double x1, double z0, double z1, double y, {int tinte = 0xffffff, double luz = .62}) =>
      retazos.add(Retazo(q, [V3(x0, y, z0), V3(x1, y, z0), V3(x1, y, z1), V3(x0, y, z1)], V3(x1, y, z0), const V3(-1, 0, 0), const V3(0, 0, 1), tinte: tinte, luz: luz, cuadro: _planos.contains(q) ? (60, 60) : null));

  /// Una caja. [lados]: cuáles se dibujan.
  void caja(String q, double x0, double x1, double y0, double y1, double z0, double z1, {int tinte = 0xffffff, double luz = 1, String lados = 'snoe', bool tapa = true, bool base = false, bool solida = true, double lejos = double.infinity}) {
    for (final (r, l, pared, a, b) in [(Rumbo.s, 's', z0, x0, x1), (Rumbo.n, 'n', z1, x0, x1), (Rumbo.o, 'o', x0, z0, z1), (Rumbo.e, 'e', x1, z0, z1)]) {
      if (lados.contains(l)) plano(q, r, pared, a, b, y0, y1, tinte: tinte, luz: luz, lejos: lejos);
    }
    if (tapa) piso(q, x0, x1, z0, z1, y1, tinte: tinte, luz: luz, lejos: lejos);
    if (base) cielo(q, x0, x1, z0, z1, y0, tinte: tinte, luz: luz * .6);
    if (solida) solido(x0, x1, y0, y1, z0, z1);
  }

  /// Algo que sobresale [g] m de una pared, como una ventana con su marco o una puerta: el dibujo y sus cantos.
  void vano(String q, Rumbo r, double pared, double a0, double a1, double y0, double y1, {double g = .05, int tinte = 0xffffff, int canto = 0xd8d4cc, double luz = 1, double lejos = 60}) {
    final f = _fuera[r.index], p = pared + (f.x + f.z) * g;
    plano(q, r, p, a0, a1, y0, y1, tinte: tinte, luz: luz, lejos: lejos, estira: true);
    final (x0, x1, z0, z1) = r.index < 2 ? (a0, a1, min(pared, p), max(pared, p)) : (min(pared, p), max(pared, p), a0, a1);
    piso('dBlanco', x0, x1, z0, z1, y1, tinte: canto, luz: luz, lejos: 16);
    if (y0 > .3) cielo('dBlanco', x0, x1, z0, z1, y0, tinte: canto, luz: luz * .55);
    if (r.index < 2) {
      plano('dBlanco', Rumbo.o, x0, z0, z1, y0, y1, tinte: canto, luz: luz, lejos: 16);
      plano('dBlanco', Rumbo.e, x1, z0, z1, y0, y1, tinte: canto, luz: luz, lejos: 16);
    } else {
      plano('dBlanco', Rumbo.s, z0, x0, x1, y0, y1, tinte: canto, luz: luz, lejos: 16);
      plano('dBlanco', Rumbo.n, z1, x0, x1, y0, y1, tinte: canto, luz: luz, lejos: 16);
    }
  }

  /// Una ventana con su reja, su marco y su alféizar.
  void ventana(Rumbo r, double pared, double a0, double a1, double y0, double y1, {String q = 'bVentana', int tinte = 0xffffff, int canto = 0xe4e0d8, double luz = 1}) {
    vano(q, r, pared, a0, a1, y0, y1, tinte: tinte, canto: canto, luz: luz, g: .06);
    final f = _fuera[r.index], p = pared + (f.x + f.z) * .13;
    if (r.index < 2) {
      caja('dBlanco', a0 - .06, a1 + .06, y0 - .06, y0, min(pared, p), max(pared, p), tinte: canto, luz: luz * .95, solida: false, base: true, lejos: 22);
    } else {
      caja('dBlanco', min(pared, p), max(pared, p), y0 - .06, y0, a0 - .06, a1 + .06, tinte: canto, luz: luz * .95, solida: false, base: true, lejos: 22);
    }
  }

  /// Un aire de ventana, que sale de la pared.
  void aire(Rumbo r, double pared, double a, double y, {double w = .66, double h = .44, double g = .34}) {
    final f = _fuera[r.index], p = pared + (f.x + f.z) * g;
    plano('hAire', r, p + (f.x + f.z) * .004, a - w / 2, a + w / 2, y, y + h, estira: true);
    final (x0, x1, z0, z1) = r.index < 2 ? (a - w / 2, a + w / 2, min(pared, p), max(pared, p)) : (min(pared, p), max(pared, p), a - w / 2, a + w / 2);
    caja('dBlanco', x0, x1, y, y + h, z0, z1, tinte: 0xd0cec4, solida: false, base: true);
  }

  /// Barrotes o celosía: se ve por los dos lados y no se pasa.
  void reja(String q, Rumbo r, double pared, double a0, double a1, double y0, double y1, {int tinte = 0xffffff, bool solida = true, bool estira = false, double luz = 1}) {
    plano(q, r, pared, a0, a1, y0, y1, tinte: tinte, siempre: true, estira: estira, luz: luz);
    if (!solida) return;
    r.index < 2 ? solido(a0, a1, y0, y1, pared - .04, pared + .04, reja: true) : solido(pared - .04, pared + .04, y0, y1, a0, a1, reja: true);
  }

  /// Balaustres: cada uno en cruz, para que tengan cuerpo, entre su pasamanos y su base.
  void balaustres(Rumbo r, double pared, double a0, double a1, double y0, double y1, {int tinte = 0xffffff, double paso = .24, bool solida = true}) {
    final n = max(1, ((a1 - a0) / paso).round()), l = (a1 - a0) / n, w = min(.20, l * .84);
    void barra(double y, double h) => r.index < 2 ? caja('dBlanco', a0, a1, y, y + h, pared - .07, pared + .07, tinte: tinte, solida: false, base: true) : caja('dBlanco', pared - .07, pared + .07, y, y + h, a0, a1, tinte: tinte, solida: false, base: true);
    barra(y0, .06);
    barra(y1 - .08, .08);
    for (var i = 0; i < n; i++) {
      final a = a0 + (i + .5) * l;
      plano('bBalaustre', r, pared, a - w / 2, a + w / 2, y0 + .06, y1 - .08, tinte: tinte, siempre: true, estira: true);
      plano('bBalaustre', r.index < 2 ? Rumbo.e : Rumbo.s, a, pared - w / 2, pared + w / 2, y0 + .06, y1 - .08, tinte: tinte, siempre: true, estira: true, lejos: 18);
    }
    if (solida) r.index < 2 ? solido(a0, a1, y0, y1, pared - .07, pared + .07, reja: true) : solido(pared - .07, pared + .07, y0, y1, a0, a1, reja: true);
  }

  /// Algo redondo, parado en ([x], [z]): [p] es el radio a cada altura, de abajo hacia arriba.
  void torno(String q, double x, double z, List<(double, double)> p, {int n = 10, int tinte = 0xffffff, double luz = 1, double lejos = double.infinity, bool solido = false}) {
    V3 en(int k, int i) => V3(x + p[i].$1 * sin(k * 2 * pi / n), p[i].$2, z + p[i].$1 * cos(k * 2 * pi / n));
    for (var i = 0; i < p.length - 1; i++) {
      for (var k = 0; k < n; k++) {
        final a = en(k, i), b = en(k + 1, i), c = en(k + 1, i + 1), d = en(k, i + 1), m = (k + .5) * 2 * pi / n, medio = p[i].$1 > .001 ? (a, b) : (d, c);
        final der = (medio.$1 - medio.$2).unidad, arr = ((c + d) * .5 - (a + b) * .5).unidad, w = (medio.$2 - medio.$1).largo, h = ((c + d) * .5 - (a + b) * .5).largo, o = (a + b) * .5 - der * (w / 2);
        retazos.add(Retazo(q, [a, b, c, d], o, der, arr, tinte: tinte, luz: luz * (.80 - .16 * cos(m) + .06 * sin(m) + .12 * arr.unidad.punto(V3(sin(m), 0, cos(m))) * -1), lejos: lejos, cuadro: (max(w, .01) * 1.001, max(h, .01) * 1.001)));
      }
    }
    if (solido) {
      final r = p.map((q) => q.$1).reduce(max) * .82;
      this.solido(x - r, x + r, p.first.$2, p.last.$2, z - r, z + r);
    }
  }

  /// Un pedazo de techo: [a] y [b], las puntas del alero; [d], la que queda encima de [a]. Lleva su grueso, lo de abajo y,
  /// si es de tejas, la hilera de sus puntas.
  void agua(String q, V3 a, V3 b, V3 d, {int tinte = 0xffffff, double luz = 1, String abajo = 'hMadera', int tinteAbajo = 0xffffff, double grueso = .08, int canto = 0x8a7464, bool puntas = false}) {
    if ((b - a).cruz(d - a).y > 0) (a, b, d) = (b, a, b + d - a);
    final c = b + d - a, der = (b - a).unidad, arr = (d - a).unidad, baja = V3(0, -grueso, 0);
    retazos
      ..add(Retazo(q, [a, b, c, d], a, der, arr, tinte: tinte, luz: luz))
      ..add(Retazo(abajo, [b + baja, a + baja, d + baja, c + baja], b + baja, der * -1.0, arr, tinte: tinteAbajo, luz: .6));
    for (final (i, (p, r)) in [(a, b), (b, c), (c, d), (d, a)].indexed) {
      final e = (r - p).unidad, l = V3(e.x, 0, e.z).unidad;
      if (l.largo < .5) continue;
      retazos.add(Retazo('dBlanco', [p + baja, r + baja, r, p], p + baja, l, _alto, tinte: canto, luz: i == 0 ? .95 : .85, siempre: true, cuadro: const (60, 60)));
    }
    if (puntas) retazos.add(Retazo('bTejaCanto', [a + baja * 1.4, b + baja * 1.4, b - baja * .6, a - baja * .6], a + baja * 1.4, der, _alto, tinte: tinte, cuadro: (2.0, grueso * 2), siempre: true, lejos: 45));
  }

  /// La hilera de tejas que asoma en el borde inclinado de una fachada.
  void tejitas(Rumbo r, double pared, double a0, double y0, double a1, double y1, {int tinte = 0xffffff}) {
    final f = _fuera[r.index], p = pared + (f.x + f.z) * .16, u = _en(r, p, a0, y0 - .10), v = _en(r, p, a1, y1 - .10), e = (v - u).unidad;
    final der = (e.punto(_der[r.index]) > 0) ? e : e * -1.0, o = der == e ? u : v;
    retazos.add(Retazo('bTejaCanto', [u, v, v + const V3(0, .18, 0), u + const V3(0, .18, 0)], o, der, _alto, tinte: tinte, cuadro: const (2.0, .20), siempre: true));
  }

  /// Un palo redondo o cuadrado, de [a] a [b].
  void viga(String q, V3 a, V3 b, double g, {int tinte = 0xffffff, double luz = 1, double lejos = double.infinity}) {
    final d = (b - a).unidad, s = d.cruz(d.y.abs() > .9 ? const V3(1, 0, 0) : _alto).unidad * (g / 2), t = s.cruz(d), e = [s + t, s - t, s * -1.0 - t, t - s];
    for (var i = 0; i < 4; i++) {
      final p = e[i], r = e[(i + 1) % 4], f = (p + r).unidad;
      retazos.add(Retazo(q, [a + p, a + r, b + r, b + p], a + p, (r - p).unidad, d, tinte: tinte, luz: luz * (.80 + .20 * f.y), siempre: true, lejos: lejos, cuadro: const (60, 60)));
    }
  }

  /// Una mata: tres dibujos en cruz.
  void mata(String q, double x, double z, double y, double w, double h, {int tinte = 0xffffff}) {
    for (var k = 0; k < 3; k++) {
      final d = V3(cos(k * pi / 3 + .3), 0, sin(k * pi / 3 + .3)), o = V3(x, y, z) - d * (w / 2);
      retazos.add(Retazo(q, [o, o + d * w, o + d * w + _alto * h, o + _alto * h], o, d, _alto, tinte: tinte, luz: 1 - .09 * k, siempre: true, cuadro: (w, h)));
    }
  }

  /// Un montón de arena o de tierra: se camina por encima.
  void monton(double x, double z, double r, double h, double y, {int tinte = 0xffffff}) {
    torno('bTierra', x, z, [(r, y), (r * .78, y + h * .30), (r * .42, y + h * .78), (r * .12, y + h), (.002, y + h * 1.01)], n: 9, tinte: tinte);
    if (h < .5) suelos.add((x - r, x + r, z - r, z + r, (a, b) => y + h * max(0.0, 1 - sqrt((a - x) * (a - x) + (b - z) * (b - z)) / r)));
  }
}
