/// El plano del mundo 14: las calles de Barquisimeto por donde se persigue a los motorizados. Solo
/// datos: las reglas están en mundo_persecucion.dart y el dibujo en pintor_persecucion.dart.
///
/// Es una cuadrícula vista desde arriba: X crece hacia el este y Z hacia el norte, en las mismas
/// unidades del mundo 9 (1 m ≈ 224). Cada cruce es (columna, fila). Los rumbos son 0 norte,
/// 1 este, 2 sur y 3 oeste.
library;

import 'dart:math';

/// Ancho de la acera.
const aceraCiudad = 300.0;

/// Lo que hay en cada manzana.
enum Manzana {
  /// Torres de apartamentos de ladrillo, separadas y con jardines.
  torres,

  /// Casas y locales: panaderías, repuestos, areperas.
  casas,

  /// El centro: edificios de oficinas.
  oficinas,

  /// El centro comercial.
  mall,

  // Los sitios de Barquisimeto, cada uno en su plaza.
  obelisco,
  flor,
  catedral,
  sol,
  manto,
  letras,
  cuatro,
  domo,
  parque;

  /// Es una plaza abierta (se ve de lado a lado).
  bool get abierta => index >= obelisco.index;
}

class Ciudad {
  const Ciudad({
    required this.xs,
    required this.zs,
    required this.anchoX,
    required this.anchoZ,
    required this.manzanas,
    required this.sinCalleX,
    required this.sinCalleZ,
    required this.salida,
    required this.separan,
    required this.mangos,
    required this.dorados,
    required this.huecos,
  });

  /// Dónde pasa cada calle de norte a sur ([xs]) y de este a oeste ([zs]), y su medio ancho.
  final List<double> xs, zs, anchoX, anchoZ;

  /// Las manzanas, fila por fila de sur a norte: `manzanas[fila][columna]`.
  final List<List<Manzana>> manzanas;

  /// Cuadras que no tienen calle (ahí se dobla a juro): de (i, j) a (i + 1, j), y de (i, j) a
  /// (i, j + 1).
  final Set<(int, int)> sinCalleX, sinCalleZ;

  /// De dónde se sale: cruce y rumbo.
  final (int, int, int) salida;

  /// El cruce donde los motorizados, que salen juntos, se separan.
  final (int, int) separan;

  /// Filas de mangos: cruce, rumbo, lado y cuántos (uno cada 700, por la mitad de la cuadra).
  final List<(int, int, int, double, int)> mangos;

  /// Mangos dorados: cruce, rumbo y lado (al principio de la cuadra).
  final List<(int, int, int, double)> dorados;

  /// Los pocos huecos de la calle: cruce, rumbo, qué tan adelante (0 a 1) y lado.
  final List<(int, int, int, double, double)> huecos;

  int get columnas => xs.length;
  int get filas => zs.length;

  static const pasoI = [0, 1, 0, -1], pasoJ = [1, 0, -1, 0];

  /// ¿Sale una calle del cruce (i, j) hacia el rumbo [d]?
  bool calle(int i, int j, int d) {
    final a = i + pasoI[d], b = j + pasoJ[d];
    if (i < 0 || j < 0 || i >= columnas || j >= filas || a < 0 || b < 0 || a >= columnas || b >= filas) return false;
    return d.isOdd ? !sinCalleX.contains((min(i, a), j)) : !sinCalleZ.contains((i, min(j, b)));
  }

  /// Medio ancho de la calle que pasa por el cruce (i, j) con el rumbo [d].
  double medio(int i, int j, int d) => d.isOdd ? anchoZ[j] : anchoX[i];

  /// Largo de la cuadra que sale de (i, j) hacia [d].
  double largo(int i, int j, int d) => d.isOdd ? (xs[i + pasoI[d]] - xs[i]).abs() : (zs[j + pasoJ[d]] - zs[j]).abs();

  /// A qué distancia del centro del cruce se empieza (y se termina) de doblar.
  double radio(int i, int j) => max(anchoX[i], anchoZ[j]) + 750;

  /// Cuántas cuadras hay de cada cruce a (i, j): `[columna][fila]`.
  List<List<int>> cuadrasA(int i, int j) {
    final n = [for (var a = 0; a < columnas; a++) List<int>.filled(filas, 999)];
    n[i][j] = 0;
    final cola = [(i, j)];
    for (var k = 0; k < cola.length; k++) {
      final (a, b) = cola[k];
      for (var d = 0; d < 4; d++) {
        if (!calle(a, b, d)) continue;
        final p = a + pasoI[d], q = b + pasoJ[d];
        if (n[p][q] <= n[a][b] + 1) continue;
        n[p][q] = n[a][b] + 1;
        cola.add((p, q));
      }
    }
    return n;
  }
}

/// Barquisimeto. La avenida ancha del medio (fila 2) pasa frente a las letras y al Obelisco.
const barquisimeto = Ciudad(
  xs: [0, 17000, 35000, 53000, 71000, 88000, 105000],
  zs: [-32000, -16000, 0, 16000, 32000],
  anchoX: [1250, 1250, 1250, 1600, 1250, 1250, 1250],
  anchoZ: [1250, 1250, 1800, 1250, 1250],
  manzanas: [
    [Manzana.torres, Manzana.casas, Manzana.oficinas, Manzana.casas, Manzana.parque, Manzana.torres],
    [Manzana.casas, Manzana.sol, Manzana.cuatro, Manzana.domo, Manzana.mall, Manzana.casas],
    [Manzana.torres, Manzana.letras, Manzana.obelisco, Manzana.oficinas, Manzana.flor, Manzana.torres],
    [Manzana.manto, Manzana.casas, Manzana.catedral, Manzana.oficinas, Manzana.torres, Manzana.parque],
  ],
  sinCalleX: {(0, 1), (2, 3), (4, 3), (3, 1)},
  sinCalleZ: {(2, 2), (2, 1), (5, 0), (1, 3)},
  salida: (0, 2, 1),
  separan: (3, 2),
  mangos: [
    (0, 2, 1, 500, 5), (1, 2, 1, -500, 5), (2, 2, 1, 0, 6), (3, 2, 1, 500, 5), (4, 2, 1, -500, 5), (5, 2, 1, 0, 5), //
    (0, 3, 1, 350, 5), (1, 3, 1, -350, 5), (3, 3, 1, 350, 5), (5, 3, 1, 0, 5), (1, 1, 1, 350, 5), (2, 1, 1, -350, 5), //
    (4, 1, 1, 350, 5), (0, 4, 1, 0, 5), (3, 4, 1, 350, 5), (1, 0, 1, 350, 5), (3, 0, 1, -350, 5), (4, 0, 1, 350, 5), //
    (1, 2, 0, 350, 5), (3, 2, 0, -350, 5), (4, 1, 0, 350, 5), (3, 0, 0, 350, 5), (0, 0, 0, 0, 5), (6, 2, 0, 0, 5), //
  ],
  dorados: [(5, 4, 1, 0)],
  huecos: [
    (1, 2, 1, .7, -700), (3, 2, 1, .35, 900), (5, 2, 1, .6, -600), (0, 3, 1, .6, -600), (3, 3, 1, .5, -500), //
    (2, 1, 1, .6, 600), (4, 1, 1, .3, -550), (1, 0, 1, .7, -500), (4, 0, 1, .6, -600), (3, 2, 0, .6, 700), //
    (4, 1, 0, .65, -600), (6, 1, 0, .5, 500),
  ],
);
