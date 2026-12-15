/// Mundo 10: la huida del cóndor, del Pico Bolívar a la Laguna Negra (Mérida).
///
/// El recorrido va de izquierda a derecha en tramos. Las reglas trabajan en un "espacio plano":
/// el piso está siempre en y = 0 y la montaña solo existe en el dibujo, que baja (o sube) cada
/// cosa según [Montana.desnivel]. Así correr, saltar, los disparos y los enemigos funcionan como
/// en los demás mundos, y en pantalla todo va montaña abajo.
library;

/// Los tramos del recorrido, en orden.
enum Tramo {
  /// El mirador del Pico Espejo: baranda de vidrio, la Virgen de las Nieves y el nido.
  cumbre,

  /// La bajada nevada: niebla, nieve cayendo, rocas y grietas.
  nevada,

  /// La estación Pico Espejo del teleférico: de aquí se agarra la guaya.
  estacion,

  /// Bajando colgado de las guayas del teleférico, saltando de una a otra.
  guayas,

  /// La estación de abajo: se suelta la guaya y se sigue corriendo.
  llegada,

  /// Mucuchíes: casitas coloniales, la Plaza Bolívar y la capilla de piedra.
  pueblo,

  /// La subida por el páramo mágico: frailejones, arcoíris y mariposas.
  paramo,

  /// La segunda bajada, por el bosque: el cóndor se acerca más.
  bajada,

  /// La Laguna Negra: el final, lanzándose al agua.
  laguna,
}

/// Alto de cada aro (el centro, sobre el piso): abajo se pasa corriendo, en el medio con un
/// salto y arriba con un salto largo.
const altoAro = [-58.0, -165.0, -270.0];

/// Radio del aro: pasando con el centro del cuerpo a menos de esto, cuenta.
const radioAro = 82.0;

/// Las dos guayas en que se baja colgado (la de arriba y la de abajo), sobre la línea de la
/// montaña, y lo que cuelga el jugador por debajo de ellas (de la mano a los pies).
const yGuaya = [-470.0, -250.0], cuelga = 168.0;

class Montana {
  const Montana({
    required this.tramos,
    required this.aros,
    required this.orilla,
    required this.nido,
    required this.monos,
    this.semilla = 10,
  });

  /// Dónde termina cada tramo, en orden.
  final List<(double, Tramo)> tramos;

  /// Los aros (los objetivos): dónde están y a qué alto (0 abajo, 1 en el medio, 2 arriba).
  final List<(double, int)> aros;

  /// Donde termina la tierra y empieza la laguna: ahí se lanza al agua.
  final double orilla;

  /// Dónde está el nido (en la cumbre, detrás del punto de partida).
  final double nido;

  /// Árboles con un mono en la rama.
  final List<double> monos;

  /// Para repartir los obstáculos siempre igual.
  final int semilla;

  double get largo => tramos.last.$1;

  Tramo tramo(double x) => tramos.firstWhere((t) => x < t.$1, orElse: () => tramos.last).$2;

  /// Dónde empieza el tramo [t].
  double inicio(Tramo t) {
    final i = tramos.indexWhere((e) => e.$2 == t);
    return i <= 0 ? 0 : tramos[i - 1].$1;
  }

  double fin(Tramo t) => tramos.firstWhere((e) => e.$2 == t).$1;
}

/// Pendiente de cada tramo (lo que baja por cada unidad que avanza; negativa = sube).
double pendiente(Tramo t) => switch (t) {
  Tramo.cumbre => .05,
  Tramo.nevada => .25,
  Tramo.estacion => 0,
  Tramo.guayas => .32,
  Tramo.llegada => 0,
  Tramo.pueblo => .07,
  Tramo.paramo => -.11,
  Tramo.bajada => .27,
  Tramo.laguna => .02,
};
